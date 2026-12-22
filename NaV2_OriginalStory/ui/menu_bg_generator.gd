extends SceneTree
## 7NaV #2 – pozadí menu: zničené pódium, vpravo Shadow Cocoa, Burnt Voxie (uprostřed), Broken Squirm (kouká na nás).
func ld(p: String) -> Node3D:
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s)
func place(n: Node3D, x: float, z: float, h: float, yaw: float):
	root.add_child(n)
	var bb = AABB(); var f = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b = mi.global_transform * mi.get_aabb(); bb = b if f else bb.merge(b); f = false
	var k = h / bb.size.y
	n.scale = Vector3.ONE * k
	n.rotation.y = yaw
	var c = bb.get_center() * k
	n.position = Vector3(x, 1.0, z) - Vector3(c.x, bb.position.y * k, c.z).rotated(Vector3.UP, yaw)
func _init():
	var B = "/home/user/7-nights-at-voxie-s/"
	var _x = 0
	var m = ld(B + "NaV2_OriginalStory/mapa/mapa_7nav2_ruined.glb"); root.add_child(m)
	await process_frame
	var cam_p = Vector3(-1.0, 2.1, -19.6)
	var coc: Node3D = load("res://models/cocoa.glb").instantiate(); place(coc, 0.0, -24.7, 1.9, 0.3)
	var cm = ShaderMaterial.new(); cm.shader = load("res://scripts/shadow.gdshader"); cm.set_shader_parameter("eyeMask", load("res://models/shadow_cocoa_eyes.png")); cm.set_shader_parameter("uEye", 1.0)
	for mi in coc.find_children("*", "MeshInstance3D", true, false):
		if not String(mi.name).begins_with("cocEye"): mi.material_override = cm
	var ca = coc.find_children("*", "AnimationPlayer", true, false)
	if ca.size():
		for n in ["Idle", "Float"]:
			if ca[0].has_animation(n): ca[0].play(n); ca[0].seek(0.6, true); break
	await process_frame
	var sks = coc.find_children("*", "Skeleton3D", true, false)
	if sks.size():
		var sk: Skeleton3D = sks[0]
		for r in [["Bone_009_r", 1.15], ["Bone_009_l", -1.15]]:
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).replace(".", "_").begins_with(r[0]):
					sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3(0, 0, 1), r[1]))
		if ca.size(): ca[0].pause()
	var vox = ld(B + "NaV2_OriginalStory/models/burnt_voxie.glb"); place(vox, 1.4, -25.6, 2.45, -0.05)
	var sq = ld(B + "NaV2_OriginalStory/models/broken_squirm.glb")
	var sq_yaw = atan2(cam_p.x - 3.2, cam_p.z - (-24.8)) * 0.85
	place(sq, 3.2, -24.8, 2.3, sq_yaw)
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.55, 0.5, 0.6); e.environment.ambient_light_energy = 0.1
	e.environment.glow_enabled = true; e.environment.glow_intensity = 0.7; e.environment.fog_enabled = true; e.environment.fog_light_color = Color(0.12, 0.04, 0.04); e.environment.fog_density = 0.02; root.add_child(e)
	var spot = SpotLight3D.new(); spot.light_color = Color(1, 0.18, 0.12); spot.spot_range = 12; spot.spot_angle = 34; spot.light_energy = 7; spot.shadow_enabled = true; root.add_child(spot)
	spot.look_at_from_position(Vector3(1.4, 6.5, -21.5), Vector3(1.4, 1.5, -25.2))
	var fill = SpotLight3D.new(); fill.light_color = Color(0.9, 0.9, 1.0); fill.spot_range = 14; fill.spot_angle = 22; fill.light_energy = 2.2; fill.shadow_enabled = true; root.add_child(fill)
	fill.look_at_from_position(cam_p + Vector3(0.3, -0.3, 0), Vector3(1.6, 1.9, -25))
	var cam = Camera3D.new(); cam.fov = 48; root.add_child(cam)
	cam.look_at_from_position(cam_p, Vector3(0.2, 2.0, -25))
	var frames = [[7.0, 2.2, 1.0], [5.5, 1.6, 1.0], [7.5, 0.0, 1.0], [2.0, 2.4, 0.2]]
	for i in frames.size():
		spot.light_energy = frames[i][0]; fill.light_energy = frames[i][1]
		for q in 6: await process_frame
		root.get_viewport().get_texture().get_image().save_png(B + "NaV2_OriginalStory/ui/menu_bg_%d.png" % i)
	quit()
