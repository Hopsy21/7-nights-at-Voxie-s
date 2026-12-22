extends SceneTree
func mat(c, rough=0.6, metal=0.0, e=0.0):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0, seg=24):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = seg; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, scl=Vector3.ONE, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r*2; s.material = m; s.radial_segments = 24; s.rings = 16; mi.mesh = s; mi.position = pos; mi.scale = scl; mi.name = n; p.add_child(mi); return mi
func torus(p, ri, ro, m, pos, rot=Vector3.ZERO, n="Ring"):
	var mi = MeshInstance3D.new(); var t = TorusMesh.new(); t.inner_radius = ri; t.outer_radius = ro; t.rings = 32; t.ring_segments = 8; t.material = m; mi.mesh = t; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
# --- stolní větrák 1997 (lopatky v uzlu FanBlades, aby se ve hře točily) ---
func fan():
	var r = Node3D.new(); r.name = "Vetrak97"
	var cream = mat(Color(0.86,0.83,0.74), 0.5); var chrome = mat(Color(0.8,0.8,0.82), 0.2, 0.9); var blue = mat(Color(0.3,0.55,0.75), 0.4)
	cyl(r, 0.13, 0.04, cream, Vector3(0, 0.02, 0), Vector3.ZERO, "Base")
	for i in 3: box(r, Vector3(0.025, 0.012, 0.012), mat(Color(0.3,0.3,0.3)), Vector3(-0.04 + i*0.04, 0.043, 0.09), Vector3.ZERO, "SpeedBtn")
	cyl(r, 0.014, 0.28, chrome, Vector3(0, 0.18, 0), Vector3.ZERO, "Pole")
	var head = Node3D.new(); head.name = "Head"; r.add_child(head); head.position = Vector3(0, 0.33, 0); head.rotation.x = -0.12
	sph(head, 0.06, cream, Vector3(0, 0, -0.06), Vector3(1, 1, 1.3), "Motor")
	var bl = Node3D.new(); bl.name = "FanBlades"; head.add_child(bl); bl.position = Vector3(0, 0, 0.03)
	sph(bl, 0.025, chrome, Vector3.ZERO, Vector3(1,1,0.6), "Hub")
	for i in 4:
		var b = Node3D.new(); bl.add_child(b); b.rotation.z = i * PI / 2
		box(b, Vector3(0.08, 0.13, 0.004), blue, Vector3(0, 0.08, 0), Vector3(0, 0.3, 0), "Blade")
	# klec: kruhy + paprsky
	for z in [-0.01, 0.07]:
		torus(head, 0.155, 0.165, chrome, Vector3(0, 0, z), Vector3(PI/2, 0, 0), "CageRing")
	torus(head, 0.08, 0.087, chrome, Vector3(0, 0, 0.075), Vector3(PI/2, 0, 0), "CageRing")
	for i in 16:
		var a = i * TAU / 16
		var sp = Node3D.new(); head.add_child(sp); sp.rotation.z = a
		box(sp, Vector3(0.004, 0.16, 0.004), chrome, Vector3(0, 0.08, 0.075), Vector3.ZERO, "Spoke")
		box(sp, Vector3(0.004, 0.004, 0.08), chrome, Vector3(0, 0.16, 0.03), Vector3.ZERO, "Rib")
	sph(head, 0.02, blue, Vector3(0, 0, 0.08), Vector3(1,1,0.5), "Badge")
	return r
# --- stůl hlídače: kovový stůl s dřevěnou deskou, zásuvky, lampa, telefon, hrnek, papíry, kalendář ---
func desk():
	var r = Node3D.new(); r.name = "StulHlidace"
	var top = mat(Color(0.42,0.27,0.15), 0.55); var steel = mat(Color(0.32,0.36,0.34), 0.45, 0.6); var dark = mat(Color(0.08,0.08,0.08), 0.4)
	var W = 1.8; var D = 0.85; var H = 0.78
	box(r, Vector3(W, 0.04, D), top, Vector3(0, H - 0.02, 0), Vector3.ZERO, "Top")
	box(r, Vector3(W + 0.01, 0.012, D + 0.01), mat(Color(0.2,0.12,0.06)), Vector3(0, H - 0.04, 0), Vector3.ZERO, "Edge")
	for sx in [-1, 1]:  # skříňky se zásuvkami
		var x = sx * (W/2 - 0.22)
		box(r, Vector3(0.42, H - 0.06, D - 0.05), steel, Vector3(x, (H - 0.06)/2, 0), Vector3.ZERO, "Pedestal")
		for k in 3:
			var y = 0.12 + k * 0.22
			box(r, Vector3(0.38, 0.19, 0.01), mat(Color(0.38,0.42,0.4), 0.4, 0.6), Vector3(x, y, D/2 - 0.02), Vector3.ZERO, "Drawer")
			box(r, Vector3(0.12, 0.015, 0.02), mat(Color(0.75,0.75,0.75), 0.2, 0.9), Vector3(x, y + 0.05, D/2 - 0.005), Vector3.ZERO, "Handle")
			box(r, Vector3(0.05, 0.025, 0.004), mat(Color(0.95,0.93,0.85)), Vector3(x, y, D/2 - 0.013), Vector3.ZERO, "LabelCard")
	box(r, Vector3(W - 0.9, 0.5, 0.02), steel, Vector3(0, H - 0.3, -D/2 + 0.04), Vector3.ZERO, "Modesty")
	# lampa
	var lp = Node3D.new(); lp.name = "Lamp"; r.add_child(lp); lp.position = Vector3(-0.7, H, -0.2)
	cyl(lp, 0.08, 0.025, mat(Color(0.15,0.35,0.2), 0.4, 0.3), Vector3(0, 0.012, 0), Vector3.ZERO, "LampBase")
	cyl(lp, 0.01, 0.35, mat(Color(0.7,0.6,0.3), 0.3, 0.8), Vector3(0, 0.19, 0), Vector3(0, 0, 0.2), "LampArm")
	cyl(lp, 0.09, 0.12, mat(Color(0.15,0.35,0.2), 0.4, 0.3), Vector3(0.08, 0.36, 0.06), Vector3(0.9, 0, 0), "Shade", 0.04)
	sph(lp, 0.03, mat(Color(1,0.85,0.55), 0.3, 0, 3.0), Vector3(0.08, 0.33, 0.1), Vector3.ONE, "Bulb")
	# telefon s kroucenou šňůrou
	var ph = Node3D.new(); ph.name = "Phone"; r.add_child(ph); ph.position = Vector3(0.62, H, 0.05); ph.rotation.y = -0.4
	box(ph, Vector3(0.2, 0.07, 0.22), mat(Color(0.75,0.12,0.1), 0.35), Vector3(0, 0.035, 0), Vector3(-0.15,0,0), "PhoneBody")
	box(ph, Vector3(0.22, 0.04, 0.05), mat(Color(0.75,0.12,0.1), 0.35), Vector3(0, 0.1, -0.05), Vector3.ZERO, "Handset")
	for i in 12: box(ph, Vector3(0.025, 0.006, 0.02), mat(Color(0.95,0.95,0.9)), Vector3(-0.05 + (i%3)*0.05, 0.075, 0.0 + (i/3)*0.03), Vector3(-0.15,0,0), "Key")
	sph(ph, 0.012, mat(Color(1,0.1,0.1), 0.3, 0, 3), Vector3(0.08, 0.075, 0.08), Vector3.ONE, "PhoneLed")
	for i in 10: torus(ph, 0.008, 0.012, mat(Color(0.75,0.12,0.1)), Vector3(-0.12 - i*0.012, 0.04, -0.05), Vector3(0, 0, PI/2), "Cord")
	# hrnek, papíry, kalendář, šanon, hodiny
	cyl(r, 0.04, 0.09, mat(Color(0.95,0.95,0.92), 0.3), Vector3(0.35, H + 0.045, 0.22), Vector3.ZERO, "Mug")
	torus(r, 0.02, 0.028, mat(Color(0.95,0.95,0.92)), Vector3(0.39, H + 0.05, 0.22), Vector3(PI/2, 0, PI/2), "MugHandle")
	cyl(r, 0.035, 0.005, mat(Color(0.25,0.12,0.05)), Vector3(0.35, H + 0.088, 0.22), Vector3.ZERO, "Coffee")
	for i in 4: box(r, Vector3(0.21, 0.003, 0.297), mat(Color(0.95,0.94,0.88)), Vector3(-0.35 + i*0.01, H + 0.002 + i*0.003, 0.2), Vector3(0, 0.1*i - 0.15, 0), "Paper")
	box(r, Vector3(0.18, 0.12, 0.08), mat(Color(0.9,0.9,0.85)), Vector3(0.75, H + 0.06, -0.28), Vector3(0, -0.3, 0), "Calendar")
	box(r, Vector3(0.16, 0.06, 0.003), mat(Color(0.85,0.15,0.15)), Vector3(0.75, H + 0.1, -0.238), Vector3(0, -0.3, 0), "CalendarTop")
	box(r, Vector3(0.07, 0.3, 0.26), mat(Color(0.15,0.25,0.55)), Vector3(-0.85, H + 0.15, -0.3), Vector3.ZERO, "Binder")
	box(r, Vector3(0.07, 0.3, 0.26), mat(Color(0.55,0.15,0.2)), Vector3(-0.77, H + 0.15, -0.3), Vector3.ZERO, "Binder")
	cyl(r, 0.05, 0.03, dark, Vector3(0.5, H + 0.05, -0.3), Vector3(PI/2 - 0.2, 0, 0), "Clock")
	cyl(r, 0.042, 0.032, mat(Color(0.95,0.95,0.9)), Vector3(0.5, H + 0.05, -0.3), Vector3(PI/2 - 0.2, 0, 0), "ClockFace")
	return r
# --- balónek s provázkem (latex, uzlík, zakroucený provázek) ---
func balloon(col, hgt, seed_):
	var r = Node3D.new(); r.name = "Balonek"
	var rng = RandomNumberGenerator.new(); rng.seed = seed_
	var latex = mat(col, 0.15); latex.clearcoat_enabled = true; latex.clearcoat = 1.0; latex.rim_enabled = true; latex.rim = 0.4
	var top = Vector3(0, hgt, 0)
	sph(r, 0.14, latex, top + Vector3(0, 0.17, 0), Vector3(1, 1.18, 1), "Latex")
	cyl(r, 0.012, 0.03, latex, top + Vector3(0, 0.015, 0), Vector3.ZERO, "Neck", 0.03)
	sph(r, 0.016, latex, top + Vector3(0, -0.005, 0), Vector3(1, 0.7, 1), "Knot")
	# provázek: lomená křivka s vlnkou
	var s = mat(Color(0.95,0.95,0.95), 0.8); var prev = top + Vector3(0, -0.015, 0); var N = 24
	for i in range(1, N + 1):
		var t = float(i) / N
		var p = Vector3(sin(t * 9.0 + seed_) * 0.03 * (1 - t) + rng.randf_range(-0.004, 0.004), hgt * (1 - t) - 0.015 * (1 - t), cos(t * 7.0 + seed_) * 0.02 * (1 - t))
		var mid = (prev + p) / 2; var d = p - prev
		var seg = cyl(r, 0.0025, d.length(), s, mid, Vector3.ZERO, "String", -1, 6)
		seg.look_at_from_position(mid, mid + d, Vector3.FORWARD if abs(d.normalized().y) < 0.99 else Vector3.RIGHT); seg.rotate_object_local(Vector3.RIGHT, PI/2)
		prev = p
	# kroužek zakroucených konců nahoře
	for i in 3: torus(r, 0.006, 0.009, s, top + Vector3(0.008*i, -0.025 - i*0.012, 0), Vector3(0.3*i, 0, PI/2), "Curl")
	# závaží na zemi
	cyl(r, 0.035, 0.04, mat(Color(0.9,0.8,0.2), 0.3, 0.7), Vector3(0, 0.02, 0), Vector3.ZERO, "Weight", 0.025)
	return r
func save(n, path):
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(n, st); doc.write_to_filesystem(st, path)
func _init():
	var f = fan(); save(f, "out/vetrak_1997.glb")
	var d = desk(); save(d, "out/stul_hlidace.glb")
	var cols = [Color(0.95,0.15,0.5), Color(0.2,0.6,1), Color(1,0.85,0.1), Color(0.3,0.9,0.4), Color(0.7,0.3,0.95), Color(1,0.5,0.15)]
	var names = ["ruzovy","modry","zluty","zeleny","fialovy","oranzovy"]
	var bs = []
	for i in 6:
		var b = balloon(cols[i], 1.1 + (i%3)*0.15, i*3 + 1); b.name = "Balonek_" + names[i]; save(b, "out/balonek_%s.glb" % names[i]); bs.append(b)
	root.add_child(d); f.position = Vector3(-0.35, 0.78, -0.25); f.rotation.y = 0.5; root.add_child(f)
	for i in 6: bs[i].position = Vector3(1.35 + (i%3)*0.3, 0, -0.2 + (i/3)*0.35); root.add_child(bs[i])
	box(root, Vector3(6, 0.02, 4), mat(Color(0.14,0.12,0.16)), Vector3(0, -0.01, 0))
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.look_at_from_position(Vector3(0.6, 1.7, 2.9), Vector3(0.6, 0.85, 0))
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03,0.02,0.05); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5,0.45,0.6); e.ambient_light_energy = 0.55
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun = DirectionalLight3D.new(); root.add_child(sun); sun.rotation = Vector3(-0.8, 0.4, 0); sun.light_energy = 1.0
	for k in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/rekvizity_nahled.png")
	quit()
