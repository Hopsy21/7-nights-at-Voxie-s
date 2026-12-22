extends SceneTree
# Old Voxie (1979): hnědý kostičkový medvěd, rozpadlý a nefunkční. Sedí na zemi opřený o zeď (záda k +Z... origin = pod pánví).
func mat(c, rough=0.9, met=0.0, e=0.0):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl"):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = 10; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func node(p, n, pos, rot=Vector3.ZERO):
	var x = Node3D.new(); x.name = n; x.position = pos; x.rotation = rot; p.add_child(x); return x
func build():
	var fur = mat(Color(0.36, 0.22, 0.11)); var fur2 = mat(Color(0.3, 0.18, 0.09)); var belly = mat(Color(0.55, 0.38, 0.22))
	var dirty = mat(Color(0.22, 0.15, 0.09)); var endo = mat(Color(0.45, 0.43, 0.4), 0.45, 0.8); var rust = mat(Color(0.45, 0.25, 0.12), 0.8, 0.4)
	var bow = mat(Color(0.65, 0.3, 0.45)); var wires = [mat(Color(0.7, 0.1, 0.1), 0.5), mat(Color(0.1, 0.1, 0.1), 0.5), mat(Color(0.8, 0.7, 0.1), 0.5), mat(Color(0.2, 0.35, 0.8), 0.5)]
	var r = Node3D.new(); r.name = "OldVoxie1979"
	# pánev na zemi, trup zakloněný o zeď
	var hips = node(r, "hips", Vector3(0, 0.2, 0))
	box(hips, Vector3(0.62, 0.3, 0.45), fur, Vector3(0, 0, 0), Vector3.ZERO, "Pelvis")
	# nohy natažené dopředu (-Z), jedna vytočená do strany
	for sx in [-1, 1]:
		var lg = node(hips, "leg" + ("L" if sx < 0 else "R"), Vector3(sx * 0.18, -0.05, -0.1), Vector3(0, sx * 0.25, 0))
		box(lg, Vector3(0.24, 0.24, 0.5), fur, Vector3(0, 0, -0.25), Vector3.ZERO, "Thigh")
		box(lg, Vector3(0.22, 0.22, 0.45), fur2, Vector3(0, -0.02, -0.72), Vector3.ZERO, "Shin")
		box(lg, Vector3(0.28, 0.32, 0.14), dirty, Vector3(0, 0.06, -0.98), Vector3(-0.3 if sx > 0 else 0.25, 0, sx * 0.6), "Foot")
	# díra v pravém stehně – vykukuje endoskelet
	box(hips, Vector3(0.12, 0.05, 0.3), mat(Color(0.05, 0.03, 0.02)), Vector3(0.18, 0.13, -0.4), Vector3.ZERO, "ThighTear")
	cyl(hips, 0.03, 0.4, endo, Vector3(0.18, 0.12, -0.4), Vector3(PI / 2, 0, 0), "ThighEndo")
	var chest = node(hips, "chest", Vector3(0, 0.15, 0.05), Vector3(-0.38, 0.05, 0.1))
	# trup jako dutá skořápka – přední stěna břicha chybí
	box(chest, Vector3(0.7, 0.75, 0.2), fur, Vector3(0, 0.38, 0.14), Vector3.ZERO, "TorsoBack")
	for sx in [-1, 1]: box(chest, Vector3(0.1, 0.75, 0.48), fur, Vector3(sx * 0.3, 0.38, 0), Vector3.ZERO, "TorsoSide")
	box(chest, Vector3(0.7, 0.2, 0.48), fur, Vector3(0, 0.655, 0), Vector3.ZERO, "TorsoTop")
	box(chest, Vector3(0.7, 0.08, 0.48), fur, Vector3(0, 0.04, 0), Vector3.ZERO, "TorsoBottom")
	# břicho chybí: otevřená dutina, uvnitř pružinové zámky (springlocks)
	box(chest, Vector3(0.5, 0.5, 0.02), mat(Color(0.03, 0.02, 0.015)), Vector3(0, 0.33, 0.035), Vector3.ZERO, "BellyCavity")
	for sx in [-1, 1]: box(chest, Vector3(0.04, 0.54, 0.06), mat(Color(0.25, 0.15, 0.08)), Vector3(sx * 0.27, 0.36, -0.235), Vector3.ZERO, "TornEdge")
	box(chest, Vector3(0.5, 0.04, 0.06), mat(Color(0.25, 0.15, 0.08)), Vector3(0, 0.1, -0.235), Vector3.ZERO, "TornEdge")
	cyl(chest, 0.025, 0.5, endo, Vector3(0, 0.33, 0.0), Vector3.ZERO, "Spine")
	for row in 3:
		for sx in [-1, 1]:
			var lk = node(chest, "Springlock", Vector3(sx * 0.14, 0.15 + row * 0.15, -0.08))
			for k in 6:  # vinutá pružina
				var t = MeshInstance3D.new(); var tm = TorusMesh.new(); tm.inner_radius = 0.022; tm.outer_radius = 0.032; tm.rings = 12; tm.ring_segments = 6; tm.material = rust
				t.mesh = tm; t.position = Vector3(-sx * 0.015 * k, 0, 0); t.rotation = Vector3(0, 0, PI / 2 + 0.25); t.name = "Coil"; lk.add_child(t)
			box(lk, Vector3(0.05, 0.06, 0.05), endo, Vector3(sx * 0.03, 0, 0), Vector3.ZERO, "LockBlock")
			box(lk, Vector3(0.02, 0.09, 0.02), mat(Color(0.7, 0.6, 0.2), 0.4, 0.8), Vector3(sx * 0.03, 0.06, -0.02), Vector3(0, 0, sx * 0.5), "LockLatch")
			box(lk, Vector3(0.1, 0.012, 0.012), endo, Vector3(-sx * 0.08, 0, 0), Vector3.ZERO, "LockRod")
	# kabeláž: svazky drátů z páteře k zámkům a ven z dutiny
	var rr = RandomNumberGenerator.new(); rr.seed = 79
	for k in 16:
		var y = rr.randf_range(0.1, 0.58); var x0 = rr.randf_range(-0.2, 0.2)
		cyl(chest, 0.009, rr.randf_range(0.18, 0.4), wires[k % 4], Vector3(x0, y, rr.randf_range(-0.12, -0.02)), Vector3(rr.randf_range(-1.2, 1.2), 0, rr.randf_range(-1.4, 1.4)), "CavityWire")
	for k in 6:  # visící dráty z dutiny
		cyl(chest, 0.009, 0.3, wires[k % 4], Vector3(-0.15 + k * 0.06, 0.02, -0.2), Vector3(0.5 + k * 0.1, 0, 0.2 * (k - 3)), "HangingWire")
	box(chest, Vector3(0.12, 0.08, 0.04), mat(Color(0.15, 0.3, 0.15), 0.5), Vector3(0, 0.55, -0.02), Vector3.ZERO, "CircuitBoard")
	# vybledlý motýlek visí nakřivo
	var bt = node(chest, "BowTie", Vector3(0.05, 0.72, -0.25), Vector3(0, 0, -0.45))
	for sx in [-1, 1]: box(bt, Vector3(0.12, 0.1, 0.04), bow, Vector3(sx * 0.07, 0, 0), Vector3.ZERO, "Wing")
	box(bt, Vector3(0.05, 0.06, 0.05), mat(Color(0.5, 0.22, 0.35)), Vector3.ZERO, Vector3.ZERO, "Knot")
	# levá ruka visí podél těla, pravá chybí od lokte (odpadlé předloktí leží vedle)
	var aL = node(chest, "armL", Vector3(-0.44, 0.65, 0), Vector3(0.2, 0, -0.15))
	box(aL, Vector3(0.2, 0.38, 0.2), fur, Vector3(0, -0.19, 0), Vector3.ZERO, "UpperArm")
	box(aL, Vector3(0.18, 0.36, 0.18), fur2, Vector3(0, -0.55, -0.02), Vector3(0.15, 0, 0), "ForeArm")
	box(aL, Vector3(0.22, 0.16, 0.22), dirty, Vector3(0, -0.78, -0.05), Vector3.ZERO, "Paw")
	var aR = node(chest, "armR", Vector3(0.44, 0.65, 0), Vector3(-0.1, 0, 0.35))
	box(aR, Vector3(0.2, 0.38, 0.2), fur, Vector3(0, -0.19, 0), Vector3.ZERO, "UpperArm")
	cyl(aR, 0.035, 0.22, endo, Vector3(0, -0.47, 0), Vector3.ZERO, "ElbowEndo")
	sph_like(aR, endo, Vector3(0, -0.58, 0))
	for k in 4: cyl(aR, 0.01, 0.25, wires[k], Vector3(-0.04 + k * 0.025, -0.48, 0.02), Vector3(0.2 * k, 0, 0.3 - k * 0.2), "ArmWire")
	var lost = node(r, "LostForearm", Vector3(0.75, 0.1, -0.35), Vector3(PI / 2, 0.9, 0))
	box(lost, Vector3(0.18, 0.36, 0.18), fur2, Vector3.ZERO, Vector3.ZERO, "ForeArm")
	box(lost, Vector3(0.22, 0.16, 0.22), dirty, Vector3(0, -0.24, 0), Vector3.ZERO, "Paw")
	cyl(lost, 0.03, 0.12, endo, Vector3(0, 0.22, 0), Vector3.ZERO, "Stub")
	# hlava svěšená na stranu, chybí levé ucho a pravé oko, čelist pootevřená
	var head = node(chest, "head", Vector3(0, 0.8, 0.02), Vector3(0.45, 0.2, 0.42))
	cyl(head, 0.05, 0.12, endo, Vector3(0, 0.04, 0), Vector3.ZERO, "Neck")
	box(head, Vector3(0.58, 0.5, 0.52), fur, Vector3(0, 0.32, 0), Vector3.ZERO, "Skull")
	box(head, Vector3(0.3, 0.12, 0.14), belly, Vector3(0, 0.22, -0.3), Vector3.ZERO, "Muzzle")
	box(head, Vector3(0.28, 0.07, 0.14), belly, Vector3(0, 0.1, -0.29), Vector3(0.35, 0, 0), "Jaw")
	box(head, Vector3(0.1, 0.06, 0.04), mat(Color(0.08, 0.05, 0.03)), Vector3(0, 0.28, -0.375), Vector3.ZERO, "Nose")
	box(head, Vector3(0.12, 0.12, 0.02), mat(Color(0.82, 0.8, 0.72)), Vector3(-0.13, 0.4, -0.265), Vector3.ZERO, "EyeWhite")
	box(head, Vector3(0.05, 0.05, 0.02), mat(Color(0.03, 0.03, 0.03)), Vector3(-0.12, 0.38, -0.275), Vector3.ZERO, "Pupil")
	box(head, Vector3(0.13, 0.13, 0.03), mat(Color(0.02, 0.01, 0.01)), Vector3(0.13, 0.4, -0.262), Vector3.ZERO, "EyeSocket")
	sph_like(head, mat(Color(0.6, 0.6, 0.55), 0.3, 0.8), Vector3(0.13, 0.4, -0.25), 0.03)  # holá kamera v důlku
	var ear = node(head, "earR", Vector3(0.2, 0.6, 0.02), Vector3(0, 0, -0.3))
	box(ear, Vector3(0.15, 0.15, 0.1), fur, Vector3.ZERO, Vector3.ZERO, "Ear")
	box(ear, Vector3(0.09, 0.09, 0.02), mat(Color(0.55, 0.35, 0.35)), Vector3(0, 0, -0.06), Vector3.ZERO, "EarInner")
	cyl(head, 0.025, 0.1, endo, Vector3(-0.2, 0.6, 0.02), Vector3(0, 0, 0.4), "EarStub")
	box(head, Vector3(0.08, 0.2, 0.04), mat(Color(0.05, 0.03, 0.02)), Vector3(0.22, 0.22, -0.265), Vector3(0, 0, 0.3), "Crack")
	# ztracené ucho na zemi
	var le = node(r, "LostEar", Vector3(-0.7, 0.05, -0.6), Vector3(PI / 2, 0, 0.7))
	box(le, Vector3(0.15, 0.15, 0.1), fur, Vector3.ZERO, Vector3.ZERO, "Ear")
	# cedulka 1979 na krku
	var tag = node(chest, "Tag", Vector3(-0.1, 0.6, -0.26), Vector3(0, 0, 0.1))
	box(tag, Vector3(0.16, 0.08, 0.005), mat(Color(0.75, 0.65, 0.35), 0.4, 0.7), Vector3.ZERO, Vector3.ZERO, "Plate")
	return r
func sph_like(p, m, pos, rr=0.05):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = rr; s.height = rr * 2; s.material = m; mi.mesh = s; mi.position = pos; mi.name = "Joint"; p.add_child(mi)
func _init():
	var v = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(v, st); doc.write_to_filesystem(st, "out/old_voxie_1979.glb")
	root.add_child(v)
	box(root, Vector3(4, 0.02, 4), mat(Color(0.36, 0.36, 0.38)), Vector3(0, -0.01, 0))
	box(root, Vector3(4, 3, 0.1), mat(Color(0.42, 0.42, 0.45)), Vector3(0, 1.5, 0.45))
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.03, 0.04); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.55, 0.6); e.ambient_light_energy = 0.6
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 2.6, 0); l.light_energy = 1.0; root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.look_at_from_position(Vector3(1.0, 1.3, -2.4), Vector3(0, 0.6, -0.2))
	for f in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/old_voxie_1979_nahled.png")
	quit()
