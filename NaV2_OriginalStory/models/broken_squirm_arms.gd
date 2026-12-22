extends SceneTree
var rng = RandomNumberGenerator.new()
func cut_half(mi: MeshInstance3D, xcut: float, keep_inner_sign: float) -> void:
	var xf = mi.global_transform; var am = ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var a = mi.mesh.surface_get_arrays(i); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I = a[Mesh.ARRAY_INDEX]
		var tri = I if I != null and I.size() > 0 else PackedInt32Array(range(V.size()))
		var ni = PackedInt32Array()
		for t in range(0, tri.size(), 3):
			var c = (xf * V[tri[t]] + xf * V[tri[t + 1]] + xf * V[tri[t + 2]]) / 3.0
			if (c.x - xcut) * keep_inner_sign <= 0: ni.append_array([tri[t], tri[t + 1], tri[t + 2]])
		a[Mesh.ARRAY_INDEX] = ni
		if ni.size() == 0: continue
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(am.get_surface_count() - 1, mi.mesh.surface_get_material(i))
	mi.mesh = am
func cables(m: Node3D, at: Vector3, dirx: float):
	var cols = [Color(0.5, 0.06, 0.04), Color(0.04, 0.04, 0.04), Color(0.6, 0.5, 0.1), Color(0.12, 0.2, 0.5), Color(0.35, 0.35, 0.35)]
	var endo = StandardMaterial3D.new(); endo.albedo_color = Color(0.3, 0.29, 0.28); endo.metallic = 0.8; endo.roughness = 0.5
	var j = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = 0.13; s.height = 0.26; s.material = endo; j.mesh = s; j.name = "ShoulderJoint"; m.add_child(j); j.global_position = at
	for k in 9:
		var mt = StandardMaterial3D.new(); mt.albedo_color = cols[k % 5]; mt.roughness = 0.7
		var w = MeshInstance3D.new(); var c = CylinderMesh.new(); var L = rng.randf_range(0.35, 0.9)
		c.top_radius = 0.022; c.bottom_radius = 0.022; c.height = L; c.radial_segments = 6; c.material = mt; w.mesh = c; w.name = "Cable"; m.add_child(w)
		w.global_position = at + Vector3(dirx * (0.08 + L * 0.25), -L * 0.4, rng.randf_range(-0.12, 0.12)); w.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, dirx * rng.randf_range(0.2, 0.7))
func _init():
	rng.seed = 4
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	await process_frame
	var black = StandardMaterial3D.new(); black.albedo_color = Color(0.03, 0.025, 0.02); black.roughness = 0.95
	var rm = 0; var half = 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var b = mi.global_transform * mi.get_aabb(); var nm = String(mi.name)
		# bílé části -> černé
		if nm.ends_with("_vnitrek"):
			for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, black)
		else:
			for i in mi.mesh.get_surface_count():
				var mt = mi.mesh.surface_get_material(i)
				if nm.begins_with("Ruda") and mt is BaseMaterial3D:
					mt.emission_energy_multiplier = 3.0; mt.albedo_color = Color(0.8, 0.02, 0.0); mt.emission = Color(0.9, 0.03, 0.0)
				elif mt is BaseMaterial3D and mt.emission_enabled:
					var n3: StandardMaterial3D = mt.duplicate(); n3.emission_enabled = false; mi.set_surface_override_material(i, n3)
				if false:
					var im: Image = mt.albedo_texture.get_image()
					if im.is_compressed(): im.decompress()
					im.convert(Image.FORMAT_RGBA8); var ch = false
					for y in im.get_height():
						for x in im.get_width():
							var c = im.get_pixel(x, y)
							if c.r > 0.75 and c.g > 0.75 and c.b > 0.75: im.set_pixel(x, y, Color(0.04, 0.03, 0.025, c.a)); ch = true
					if ch:
						var n2: StandardMaterial3D = mt.duplicate(); n2.albedo_texture = ImageTexture.create_from_image(im); mi.set_surface_override_material(i, n2)
		# ruce: y 2.2..3.0, mimo tělo
		if b.position.y > 2.1 and b.end.y < 3.1 and b.size.x > 1.5 and b.size.y < 0.9:
			if b.get_center().x > 0: mi.get_parent().remove_child(mi); mi.free(); rm += 1
			else: cut_half(mi, (b.position.x + b.end.x) / 2.0, -1.0); half += 1
	print("removed arm ", rm, " halved ", half)
	cables(m, Vector3(1.15, 2.65, 0.3), 1.0)
	cables(m, Vector3(-2.25, 2.65, 0.4), -1.0)
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb")
	root.size = Vector2i(1280, 720)
	var e2 = WorldEnvironment.new(); e2.environment = Environment.new(); e2.environment.background_mode = Environment.BG_COLOR; e2.environment.background_color = Color(0.03, 0.015, 0.02)
	e2.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e2.environment.ambient_light_color = Color(0.7, 0.6, 0.6); e2.environment.ambient_light_energy = 0.45; e2.environment.glow_enabled = true; root.add_child(e2)
	var k2 = SpotLight3D.new(); k2.spot_range = 30; k2.spot_angle = 35; k2.light_energy = 7; root.add_child(k2)
	var cam = Camera3D.new(); cam.fov = 40; root.add_child(cam)
	var i = 0
	for v in [[Vector3(3, 4.5, 10), Vector3(0, 3.4, 0), 42], [Vector3(1.0, 5.0, 6.5), Vector3(0, 4.4, 1), 30]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1]); k2.look_at_from_position(v[0] + Vector3(2, 3, 0), v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_finale_%d.png" % i); i += 1
	quit()
