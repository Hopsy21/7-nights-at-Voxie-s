extends SceneTree
func mat(c, r = 0.9, m = 0.0, e = 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r; x.metallic = m
	if e > 0: x.emission_enabled = true; x.emission = c; x.emission_energy_multiplier = e
	return x
func box(p, s, m, pos, rot = Vector3.ZERO):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; p.add_child(mi); return mi
func sph(p, r, m, pos, sc = Vector3.ONE):
	var mi = MeshInstance3D.new(); var b = SphereMesh.new(); b.radius = r; b.height = r * 2; b.material = m; mi.mesh = b; mi.position = pos; mi.scale = sc; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; p.add_child(mi); return mi
func _init():
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.02, 0.008, 0.012)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.5, 0.42, 0.45); e.environment.ambient_light_energy = 0.25
	e.environment.glow_enabled = true; e.environment.glow_intensity = 1.2; e.environment.glow_bloom = 0.2
	root.add_child(e)
	var fl = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(40, 40); pm.material = mat(Color(0.08, 0.07, 0.07)); fl.mesh = pm; root.add_child(fl)
	var m: Node3D = load("res://models/squirm.glb").instantiate(); root.add_child(m)
	await process_frame
	var rng = RandomNumberGenerator.new(); rng.seed = 7
	# ohořelá textura: ztmavit, zhnědnout, zmatnit
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var o = mi.mesh.surface_get_material(i)
			if not (o is BaseMaterial3D): continue
			var n: StandardMaterial3D = o.duplicate()
			var burn = 0.26 if mi.name != "Cream" else 0.22
			n.albedo_color = n.albedo_color * Color(burn * 1.1, burn * 0.9, burn * 0.8)
			n.roughness = 1.0; n.metallic = 0.0
			mi.set_surface_override_material(i, n)
	var hat = m.find_child("PartyHat", true, false)
	if hat: hat.rotation = Vector3(0.12, 0.0, -0.22); hat.position += Vector3(0.9, -0.25, 0)
	var soot = mat(Color(0.03, 0.025, 0.02)); var ash = mat(Color(0.18, 0.16, 0.15))
	var endo = mat(Color(0.38, 0.36, 0.34), 0.5, 0.8); var red = mat(Color(1, 0.05, 0.02), 0.3, 0.0, 9.0)
	var wires = [mat(Color(0.6, 0.08, 0.05), 0.6), mat(Color(0.08, 0.08, 0.08), 0.6), mat(Color(0.7, 0.6, 0.1), 0.6), mat(Color(0.15, 0.25, 0.6), 0.6)]
	var F = Node3D.new(); root.add_child(F)
	# saze po těle
	for i in 70:
		var p = Vector3(rng.randf_range(-1.2, 1.2), rng.randf_range(0.4, 6.0), rng.randf_range(0.2, 1.75))
		sph(F, rng.randf_range(0.06, 0.18), soot, p, Vector3(1, rng.randf_range(0.4, 1), 0.12))
	# rozmlácený obličej: proražená část, odhalený endoskelet
	var fz = 1.62
	box(F, Vector3(1.0, 0.75, 0.25), soot, Vector3(0.25, 3.85, fz - 0.05), Vector3(0.1, 0.15, 0.35))
	box(F, Vector3(0.7, 0.5, 0.2), endo, Vector3(0.25, 3.8, fz - 0.12), Vector3(0, 0.1, 0.2))
	for k in 6: cyl(F, 0.035, 0.6, endo, Vector3(0.05 + k * 0.08, 3.8, fz + 0.0), Vector3(PI / 2, 0, 0.3 * (k - 3)))
	for k in 5:
		box(F, Vector3(rng.randf_range(0.2, 0.45), rng.randf_range(0.12, 0.3), 0.08), soot, Vector3(rng.randf_range(-0.7, 0.8), rng.randf_range(3.6, 4.9), fz + 0.06), Vector3(0, 0, rng.randf_range(-1, 1)))
	# vyrvané oči: černé díry + rudě svítící "zornice" + visící dráty
	for sx in [-1, 1]:
		var ep = Vector3(sx * 0.53, 4.55, fz - 0.02)
		sph(F, 0.46, mat(Color(0.01, 0.005, 0.005), 1.0), ep, Vector3(0.98, 1.3, 0.38))
		sph(F, 0.085, red, ep + Vector3(sx * 0.03, -0.04, 0.2))
		var l = OmniLight3D.new(); l.light_color = Color(1, 0.08, 0.03); l.light_energy = 1.2; l.omni_range = 0.9; l.position = ep + Vector3(0, -0.1, 0.45); F.add_child(l)
		for w in 4:
			var len = rng.randf_range(0.35, 1.0)
			cyl(F, 0.02, len, wires[w], ep + Vector3(rng.randf_range(-0.15, 0.15), -len / 2 - 0.15, 0.12), Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.35, 0.35)))
	# utržená část čelisti
	box(F, Vector3(0.6, 0.18, 0.3), endo, Vector3(-0.2, 3.35, fz - 0.05), Vector3(0.3, 0, -0.25))
	var key = SpotLight3D.new(); key.spot_range = 20; key.spot_angle = 30; key.light_energy = 5; key.light_color = Color(1, 0.85, 0.7); root.add_child(key)
	var rim = OmniLight3D.new(); rim.light_color = Color(0.9, 0.15, 0.1); rim.light_energy = 4; rim.omni_range = 9; rim.position = Vector3(-2.5, 6, -2.5); root.add_child(rim)
	var cam = Camera3D.new(); root.add_child(cam)
	cam.fov = 40
	cam.look_at_from_position(Vector3(4.5, 4.2, 9.5), Vector3(0, 3.0, 0))
	key.look_at_from_position(Vector3(3, 8, 7), Vector3(0, 3, 0))
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_cele.png")
	cam.fov = 30
	cam.look_at_from_position(Vector3(1.0, 4.3, 5.2), Vector3(0, 4.15, 0.8))
	key.look_at_from_position(Vector3(1.5, 6.5, 5), Vector3(0, 4.2, 1))
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_oblicej.png")
	quit()
