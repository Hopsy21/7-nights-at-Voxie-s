extends SceneTree
## Old Voxie – jen endoskeleton (7NaV2). Stejné klouby jako old_voxie.glb, takže jde animovat ov.gd.
var metal; var dark; var rust; var cable; var eyeM; var pupilM
func mat(c, r = 0.5, m = 0.8, e = 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r; x.metallic = m
	if e > 0: x.emission_enabled = true; x.emission = c; x.emission_energy_multiplier = e
	return x
func box(p, s, m, pos, rot = Vector3.ZERO, n = "Part"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, n = "Joint"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.radial_segments = 14; s.rings = 8; s.material = m; mi.mesh = s; mi.position = pos; mi.name = n; p.add_child(mi); return mi
func rod(p, a: Vector3, b: Vector3, r, m, n = "Rod"):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 10; c.material = m; mi.mesh = c; mi.name = n
	p.add_child(mi); mi.position = (a + b) / 2
	var d = (b - a).normalized(); var ax = Vector3.UP.cross(d)
	if ax.length() > 0.001: mi.basis = Basis(ax.normalized(), Vector3.UP.angle_to(d))
	elif d.y < 0: mi.basis = Basis(Vector3.RIGHT, PI)
	return mi
func strip(n: Node):
	for c in n.get_children():
		if c is MeshInstance3D: n.remove_child(c); c.free()
		else: strip(c)
func _init():
	metal = mat(Color(0.42, 0.4, 0.38), 0.45, 0.85); dark = mat(Color(0.16, 0.15, 0.15), 0.6, 0.7); rust = mat(Color(0.35, 0.2, 0.1), 0.9, 0.4)
	cable = [mat(Color(0.05, 0.05, 0.05), 0.7, 0), mat(Color(0.5, 0.07, 0.05), 0.7, 0), mat(Color(0.6, 0.5, 0.1), 0.7, 0)]
	eyeM = mat(Color(0.9, 0.88, 0.8), 0.3, 0); pupilM = mat(Color(1, 0.9, 0.6), 0.3, 0, 4.0)
	var m: Node3D = load("res://models/old_voxie.glb").instantiate(); root.add_child(m); await process_frame
	m.name = "OldVoxieEndo"
	for k in ["BowTie", "Tag", "ThighTear", "ThighEndo"]:
		var x = m.find_child(k, true, false); if x: x.get_parent().remove_child(x); x.free()
	strip(m)
	var hips = m.find_child("hips", true, false); var chest = m.find_child("chest", true, false); var head = m.find_child("head", true, false)
	# pánev
	box(hips, Vector3(0.46, 0.06, 0.26), metal, Vector3(0, 0.14, 0), Vector3.ZERO, "PelvisPlate")
	rod(hips, Vector3(-0.22, -0.05, -0.1), Vector3(0.22, -0.05, -0.1), 0.035, dark, "HipBar")
	rod(hips, Vector3(0, 0.14, 0), Vector3(0, -0.04, -0.1), 0.04, metal, "HipStrut")
	# nohy (vpřed po -Z)
	for side in ["legL", "legR"]:
		var L = hips.find_child(side, false, false)
		sph(L, 0.07, dark, Vector3.ZERO, "HipJoint")
		rod(L, Vector3.ZERO, Vector3(0, 0, -0.48), 0.04, metal, "Femur")
		rod(L, Vector3(0.05, 0, -0.05), Vector3(0.05, 0, -0.43), 0.015, metal, "FemurPiston")
		sph(L, 0.065, dark, Vector3(0, 0, -0.5), "Knee")
		rod(L, Vector3(0, 0, -0.5), Vector3(0, -0.02, -0.93), 0.035, metal, "Tibia")
		rod(L, Vector3(-0.045, 0, -0.55), Vector3(-0.045, -0.02, -0.88), 0.013, metal, "TibiaPiston")
		sph(L, 0.05, dark, Vector3(0, -0.02, -0.95), "Ankle")
		box(L, Vector3(0.22, 0.32, 0.04), metal, Vector3(0, 0.12, -0.99), Vector3.ZERO, "FootPlate")
		for t in 3: rod(L, Vector3(-0.07 + t * 0.07, 0.28, -0.99), Vector3(-0.07 + t * 0.07, 0.4, -0.97), 0.015, dark, "Toe")
	# hrudník: páteř, žebra, ramena, springlocky
	for i in 7: box(chest, Vector3(0.07, 0.07, 0.07), dark if i % 2 else metal, Vector3(0, 0.05 + i * 0.12, 0.08), Vector3.ZERO, "Vertebra")
	rod(chest, Vector3(0, 0, 0.08), Vector3(0, 0.8, 0.05), 0.025, metal, "Spine")
	for i in 4:
		var y = 0.3 + i * 0.12; var w = 0.34 - abs(i - 1.5) * 0.03
		rod(chest, Vector3(-w, y, -0.08), Vector3(w, y, -0.08), 0.014, metal, "RibFront")
		for sx in [-1, 1]: rod(chest, Vector3(sx * w, y, -0.08), Vector3(sx * 0.04, y, 0.08), 0.014, metal, "RibSide")
	rod(chest, Vector3(0, 0.3, -0.08), Vector3(0, 0.7, -0.08), 0.02, metal, "Sternum")
	rod(chest, Vector3(-0.44, 0.65, 0), Vector3(0.44, 0.65, 0), 0.035, metal, "ShoulderBar")
	box(chest, Vector3(0.3, 0.2, 0.12), rust, Vector3(0, 0.45, 0.0), Vector3.ZERO, "Battery")
	for sx in [-1, 1]: for y in [0.15, 0.3, 0.45]: box(chest, Vector3(0.05, 0.05, 0.08), dark, Vector3(sx * 0.14, y, -0.08), Vector3(0, 0, 0.785), "Springlock")
	rod(chest, Vector3(0, 0.75, 0.04), Vector3(0, 0.82, 0.02), 0.03, metal, "NeckBase")
	for i in 6:
		var a = Vector3(randf_range(-0.2, 0.2), randf_range(0.2, 0.6), -0.05)
		rod(chest, a, a + Vector3(randf_range(-0.1, 0.1), -randf_range(0.2, 0.45), randf_range(-0.05, 0.02)), 0.008, cable[i % 3], "Cable")
	# ruce (dolů po -Y); pravá bez předloktí
	for side in ["armL", "armR"]:
		var A = chest.find_child(side, false, false)
		sph(A, 0.065, dark, Vector3.ZERO, "Shoulder")
		rod(A, Vector3.ZERO, Vector3(0, -0.4, 0), 0.035, metal, "Humerus")
		rod(A, Vector3(0.045, -0.04, 0), Vector3(0.045, -0.36, 0), 0.013, metal, "HumerusPiston")
		sph(A, 0.055, dark, Vector3(0, -0.42, 0), "Elbow")
		if side == "armL":
			rod(A, Vector3(0, -0.42, 0), Vector3(0, -0.72, -0.04), 0.03, metal, "Forearm")
			box(A, Vector3(0.12, 0.1, 0.04), metal, Vector3(0, -0.78, -0.05), Vector3.ZERO, "Palm")
			for f in 4: rod(A, Vector3(-0.045 + f * 0.03, -0.83, -0.05), Vector3(-0.045 + f * 0.03, -0.93, -0.08), 0.01, dark, "Finger")
		else:
			for i in 4: rod(A, Vector3(-0.03 + i * 0.02, -0.45, 0), Vector3(-0.04 + i * 0.03, -0.62 - i * 0.03, 0.02), 0.008, cable[i % 3], "Cable")
			rod(A, Vector3(0, -0.42, 0), Vector3(0.01, -0.5, -0.01), 0.03, rust, "BrokenStub")
	# hlava
	rod(head, Vector3.ZERO, Vector3(0, 0.18, 0), 0.03, metal, "Neck")
	sph(head, 0.045, dark, Vector3(0, 0.02, 0), "NeckJoint")
	box(head, Vector3(0.36, 0.26, 0.32), metal, Vector3(0, 0.42, -0.02), Vector3.ZERO, "Cranium")
	box(head, Vector3(0.3, 0.06, 0.28), dark, Vector3(0, 0.27, -0.05), Vector3.ZERO, "SkullBase")
	box(head, Vector3(0.22, 0.1, 0.16), metal, Vector3(0, 0.25, -0.24), Vector3.ZERO, "Snout")
	box(head, Vector3(0.2, 0.05, 0.16), metal, Vector3(0, 0.13, -0.22), Vector3(0.25, 0, 0), "Jaw")
	for t in 6:
		box(head, Vector3(0.022, 0.035, 0.02), eyeM, Vector3(-0.07 + t * 0.028, 0.2, -0.31), Vector3.ZERO, "ToothTop")
		box(head, Vector3(0.022, 0.035, 0.02), eyeM, Vector3(-0.07 + t * 0.028, 0.155, -0.29), Vector3(0.25, 0, 0), "ToothBottom")
	for sx in [-1, 1]:
		box(head, Vector3(0.12, 0.1, 0.06), dark, Vector3(sx * 0.11, 0.42, -0.2), Vector3.ZERO, "EyeHousing")
		sph(head, 0.045, eyeM, Vector3(sx * 0.11, 0.42, -0.23), "Eye")
		sph(head, 0.013, pupilM, Vector3(sx * 0.11 + 0.005, 0.42, -0.272), "Pupil")
		rod(head, Vector3(sx * 0.18, 0.3, -0.12), Vector3(sx * 0.18, 0.2, -0.22), 0.012, metal, "JawPiston")
	var ear = head.find_child("earR", false, false)
	if ear:
		rod(ear, Vector3(0, -0.05, 0), Vector3(0, 0.25, 0), 0.02, metal, "EarStrut")
		box(ear, Vector3(0.14, 0.12, 0.02), metal, Vector3(0, 0.27, 0), Vector3.ZERO, "EarPlate")
	rod(head, Vector3(-0.2, 0.55, 0.02), Vector3(-0.21, 0.63, 0.02), 0.02, rust, "EarStub")
	for i in 3: rod(head, Vector3(-0.2, 0.6, 0.02), Vector3(-0.24 - i * 0.03, 0.66 + i * 0.04, 0.03), 0.006, cable[i], "EarCable")
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/old_voxie_endo.glb")
	# náhledy: sedí + stojí (ov.gd)
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.03, 0.02, 0.03)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.6, 0.6, 0.7); e.environment.ambient_light_energy = 0.35; e.environment.glow_enabled = true; root.add_child(e)
	var key = DirectionalLight3D.new(); key.rotation = Vector3(-0.7, 0.6, 0); key.light_energy = 1.6; root.add_child(key)
	var rim = OmniLight3D.new(); rim.position = Vector3(-1.5, 2, 1.5); rim.light_color = Color(1, 0.3, 0.2); rim.light_energy = 3; rim.omni_range = 5; root.add_child(rim)
	var cam = Camera3D.new(); cam.fov = 38; root.add_child(cam)
	m.rotation.y = PI
	cam.look_at_from_position(Vector3(1.4, 1.4, 2.6), Vector3(0, 0.7, 0))
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/endo_sedi.png")
	# stoj přes ov.gd
	var own = func(n, f): pass
	_own(m, m)
	var ps = PackedScene.new(); ps.pack(m)
	m.visible = false
	var ov = load("res://scripts/ov.gd").new(); var w = ov.setup(ps); root.add_child(w)
	ov.pose("walk", 0.35)
	cam.look_at_from_position(Vector3(1.6, 1.6, 3.4), Vector3(0, 1.0, 0))
	for k in 5: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/user/Project/endo_chuze.png")
	quit()
func _own(n, o):
	for c in n.get_children(): c.owner = o; _own(c, o)
