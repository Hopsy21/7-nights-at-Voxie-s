extends SceneTree
func smooth(mi: MeshInstance3D):
	var am = ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var a = mi.mesh.surface_get_arrays(i)
		a[Mesh.ARRAY_NORMAL] = null; a[Mesh.ARRAY_TANGENT] = null
		var st = SurfaceTool.new(); st.create_from_arrays(a)
		st.index(); st.generate_normals()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		am.surface_set_material(i, mi.mesh.surface_get_material(i))
	mi.mesh = am
func _init():
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("res://models/_user.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	await process_frame
	var rm = 0; var sm = 0; var eyes = []
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var b = mi.global_transform * mi.get_aabb()
		if String(mi.name).ends_with("_vnitrek") and (max(b.size.x, max(b.size.y, b.size.z)) < 1.2 or String(mi.name).begins_with("mesh_14")):
			mi.get_parent().remove_child(mi); mi.free(); rm += 1; continue
		if String(mi.name).begins_with("Bulva"):
			eyes.append(mi); var g = mi.get_parent(); g.scale = Vector3.ONE * 0.72; continue
		if String(mi.name).begins_with("RudaZornice"):
			var pm = StandardMaterial3D.new(); pm.albedo_color = Color(1, 0.05, 0.02); pm.emission_enabled = true; pm.emission = Color(1, 0.05, 0.02); pm.emission_energy_multiplier = 9
			mi.mesh.surface_set_material(0, pm); mi.scale = Vector3.ONE * 1.5; continue
		var vc = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
		if vc > 300: smooth(mi); sm += 1
		for i in mi.mesh.get_surface_count():
			var mt = mi.mesh.surface_get_material(i)
			if mt is BaseMaterial3D: mt.roughness = max(mt.roughness, 0.85); mt.metallic = min(mt.metallic, 0.1)
	print("removed ", rm, " smoothed ", sm, " eyes ", eyes.size())
	# dráty z očních důlků + saze kolem
	var rng = RandomNumberGenerator.new(); rng.seed = 2
	var cols = [Color(0.5, 0.06, 0.04), Color(0.05, 0.05, 0.05), Color(0.6, 0.5, 0.1), Color(0.12, 0.2, 0.5)]
	for e in eyes:
		var c = (e.global_transform * e.get_aabb()).get_center(); var r = (e.global_transform * e.get_aabb()).size.x * 0.5
		for k in 5:
			var mt = StandardMaterial3D.new(); mt.albedo_color = cols[k % 4]; mt.roughness = 0.7
			var w = MeshInstance3D.new(); var cy = CylinderMesh.new(); var L = rng.randf_range(0.4, 1.0) * r * 2.2
			cy.top_radius = r * 0.03; cy.bottom_radius = r * 0.03; cy.height = L; cy.radial_segments = 6; cy.material = mt; w.mesh = cy; w.name = "EyeWire"
			m.add_child(w); w.global_position = c + Vector3(rng.randf_range(-0.5, 0.5) * r, -r * 0.9 - L * 0.4, r * 0.6); w.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.35, 0.35))
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb")
	root.size = Vector2i(1280, 720)
	var e2 = WorldEnvironment.new(); e2.environment = Environment.new(); e2.environment.background_mode = Environment.BG_COLOR; e2.environment.background_color = Color(0.03, 0.015, 0.02)
	e2.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e2.environment.ambient_light_color = Color(0.7, 0.6, 0.6); e2.environment.ambient_light_energy = 0.35; e2.environment.glow_enabled = true; root.add_child(e2)
	var k2 = SpotLight3D.new(); k2.spot_range = 30; k2.spot_angle = 30; k2.light_energy = 6; root.add_child(k2)
	var rim = OmniLight3D.new(); rim.light_color = Color(1, 0.2, 0.1); rim.light_energy = 4; rim.omni_range = 10; rim.position = Vector3(-3, 6, -3); root.add_child(rim)
	var cam = Camera3D.new(); cam.fov = 40; root.add_child(cam)
	var i = 0
	for v in [[Vector3(3, 4.5, 10), Vector3(0, 3.6, 0), 40], [Vector3(1.0, 5.0, 6.5), Vector3(0, 4.6, 1), 28]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1]); k2.look_at_from_position(v[0] + Vector3(2, 3, 0), v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_finale_%d.png" % i); i += 1
	quit()
