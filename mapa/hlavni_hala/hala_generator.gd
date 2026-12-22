extends SceneTree
# Hlavní hala: pódium z videa (VOXIE'S PARTY) v měřítku 0.4 + řady dětských židlí a děti. Hala 18 x 20 m, výška 8 m.
var rng = RandomNumberGenerator.new()
func mat(c, rough=0.5, met=0.0, emis=0.0, tex=null):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met
	if emis > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emis
	if tex: m.albedo_texture = tex; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	return m
func box(size, m, pos, parent, n="Box"):
	var b = BoxMesh.new(); b.size = size; b.material = m
	var mi = MeshInstance3D.new(); mi.mesh = b; mi.position = pos; mi.name = n; parent.add_child(mi); return mi
func cylm(r, h, m, pos, parent, seg=32, n="Cyl", top=-1.0):
	var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.material = m; c.radial_segments = seg
	var mi = MeshInstance3D.new(); mi.mesh = c; mi.position = pos; mi.name = n; parent.add_child(mi); return mi
func sph(r, m, pos, parent, n="Ball"):
	var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.material = m; s.radial_segments = 16; s.rings = 10
	var mi = MeshInstance3D.new(); mi.mesh = s; mi.position = pos; mi.name = n; parent.add_child(mi); return mi
func quad(size, m, pos, parent, n="Quad"):
	var q = QuadMesh.new(); q.size = size; q.material = m
	var mi = MeshInstance3D.new(); mi.mesh = q; mi.position = pos; mi.name = n; parent.add_child(mi); return mi
const F7 = {"V":["10001","10001","10001","10001","01010","01010","00100"],"O":["01110","10001","10001","10001","10001","10001","01110"],"X":["10001","01010","00100","00100","00100","01010","10001"],"I":["11111","00100","00100","00100","00100","00100","11111"],"E":["11111","10000","10000","11110","10000","10000","11111"],"'":["00100","00100","00100","00000","00000","00000","00000"],"S":["01111","10000","10000","01110","00001","00001","11110"],"P":["11110","10001","10001","11110","10000","10000","10000"],"A":["01110","10001","10001","11111","10001","10001","10001"],"R":["11110","10001","10001","11110","10100","10010","10001"],"T":["11111","00100","00100","00100","00100","00100","00100"],"Y":["10001","10001","01010","00100","00100","00100","00100"]," ":["00000","00000","00000","00000","00000","00000","00000"]}
const F = {"V":["101","101","101","101","010"],"O":["111","101","101","101","111"],"X":["101","101","010","101","101"],"I":["111","010","010","010","111"],"E":["111","100","110","100","111"],"'":["010","010","000","000","000"],"S":["111","100","111","001","111"],"P":["111","101","111","100","100"],"A":["010","101","111","101","101"],"R":["110","101","110","101","101"],"T":["111","010","010","010","010"],"Y":["101","101","010","010","010"]," ":["000","000","000","000","000"]}
func sign_tex(txt, fg, outline):
	# čitelná cedule: tmavý podklad, zlaté okraje, velká písmena 5x7 s obrysem a stínem
	var cw = 6; var px = 6; var w = (txt.length() * cw + 4) * px; var h = 13 * px
	var im = Image.create(w, h, false, Image.FORMAT_RGBA8); im.fill(Color(0.12, 0.02, 0.1))
	im.fill_rect(Rect2i(0, 0, w, px), Color(1, 0.8, 0.25)); im.fill_rect(Rect2i(0, h - px, w, px), Color(1, 0.8, 0.25))
	im.fill_rect(Rect2i(0, 0, px, h), Color(1, 0.8, 0.25)); im.fill_rect(Rect2i(w - px, 0, px, h), Color(1, 0.8, 0.25))
	for pass_ in 3:
		for i in txt.length():
			var g = F7.get(txt[i], F7[" "])
			for gy in 7:
				for gx in 5:
					if g[gy][gx] == "1":
						var x = (2 + i * cw + gx) * px; var y = (3 + gy) * px
						if pass_ == 0: im.fill_rect(Rect2i(x + 4, y + 4, px, px), Color(0, 0, 0))
						elif pass_ == 1: im.fill_rect(Rect2i(x - 2, y - 2, px + 4, px + 4), outline)
						else: im.fill_rect(Rect2i(x, y, px, px), fg)
	return ImageTexture.create_from_image(im)
func star_tex(c):
	var im = Image.create(16, 16, false, Image.FORMAT_RGBA8); im.fill(Color(0,0,0,0))
	for y in 16:
		for x in 16:
			var dx = abs(x - 7.5); var dy = abs(y - 7.5)
			if dx * dy < 6 and dx + dy < 9: im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)
func build_stage(st):
	# stejné pódium jako ve videu (souřadnice videa, uzel je zmenšen na 0.4)
	var wood = mat(Color(0.45, 0.27, 0.14), 0.55); var wood2 = mat(Color(0.36, 0.2, 0.1), 0.6)
	box(Vector3(30, 2.4, 13), wood, Vector3(0, 1.2, 0), st, "StageDeck")
	for i in 15: box(Vector3(0.05, 0.02, 13), wood2, Vector3(-14 + i * 2, 2.405, 0), st, "Plank")
	box(Vector3(30.4, 0.3, 0.4), mat(Color(1, 0.8, 0.25), 0.3, 0.7), Vector3(0, 2.25, 6.5), st, "GoldEdge")
	for i in 13: cylm(0.18, 0.12, mat(Color(1, 0.9, 0.6), 0.3, 0.0, 3.0), Vector3(-12 + i * 2, 2.46, 6.1), st, 16, "FootLight")
	for i in 3: box(Vector3(8, 0.6, 1.0), wood, Vector3(0, 0.3 + i * 0.6, 7.0 + (2 - i) * 1.0), st, "Steps")
	var red = mat(Color(0.55, 0.05, 0.12), 0.75); var red2 = mat(Color(0.42, 0.03, 0.09), 0.8)
	for i in 40: cylm(0.42, 20, red if i % 2 == 0 else red2, Vector3(-16 + i * 0.8, 12.4, -6.3), st, 12, "Curtain")
	for sx in [-1, 1]:
		for i in 6: cylm(0.5, 20, red if i % 2 == 0 else red2, Vector3(sx * (15.5 + i * 0.25), 12.4, -4 + i * 1.6), st, 12, "SideCurtain")
	box(Vector3(34, 2.2, 0.6), red2, Vector3(0, 20.6, -5.5), st, "Valance")
	for i in 17:
		var sc = cylm(0.9, 0.5, red, Vector3(-16 + i * 2, 19.4, -5.2), st, 16, "Swag"); sc.rotation.x = PI / 2
	box(Vector3(19.2, 4.6, 0.3), mat(Color(0.12, 0.02, 0.1)), Vector3(0, 16.6, -5.95), st, "SignBoard")
	quad(Vector2(18.4, 3.8), mat(Color.WHITE, 0.5, 0, 0, sign_tex("VOXIE'S PARTY", Color(1, 0.88, 0.3), Color(0.85, 0.1, 0.45))), Vector3(0, 16.6, -5.78), st, "PartySign")
	for i in 26:  # žárovky jen po obvodu cedule
		var t = float(i) / 26.0; var per = 2 * (19.0 + 4.4); var d = t * per; var pp
		if d < 19.0: pp = Vector2(-9.5 + d, 18.8)
		elif d < 23.4: pp = Vector2(9.5, 18.8 - (d - 19.0))
		elif d < 42.4: pp = Vector2(9.5 - (d - 23.4), 14.4)
		else: pp = Vector2(-9.5, 14.4 + (d - 42.4))
		sph(0.2, mat(Color(1, 0.9, 0.5), 0.3, 0.0, 4.0), Vector3(pp.x, pp.y, -5.7), st, "SignBulb")
	var scol = [Color(1, 0.85, 0.3), Color(0.4, 1, 0.8), Color(1, 0.45, 0.8)]
	for i in 14:
		quad(Vector2(1.4, 1.4), mat(Color.WHITE, 0.5, 0, 0, star_tex(scol[i % 3])), Vector3(rng.randf_range(-14, 14), rng.randf_range(6.4, 13.4), -5.7), st, "Star")
	var cols = [Color(1, 0.3, 0.6), Color(0.3, 0.9, 0.7), Color(1, 0.85, 0.2), Color(0.4, 0.6, 1)]
	for row in 2:
		for i in 26:
			var x = -15 + i * 1.2; var y = 20.8 - row * 0.9 - 0.4 * sin(float(i) / 25 * PI)
			var pm = PrismMesh.new(); pm.size = Vector3(0.9, 1.0, 0.04); pm.material = mat(cols[(i + row) % 4], 0.6)
			var mi = MeshInstance3D.new(); mi.mesh = pm; mi.position = Vector3(x, y, -4.5 + row * 2); mi.rotation.z = PI; mi.name = "Bunting"; st.add_child(mi)
	for sx in [-1, 1]:
		var sp = Node3D.new(); sp.name = "Speaker"; sp.position = Vector3(sx * 13, 2.4, 3); st.add_child(sp)
		box(Vector3(2.6, 4.2, 2.0), mat(Color(0.08, 0.08, 0.1), 0.6), Vector3(0, 2.1, 0), sp, "Cabinet")
		for k in 2:
			var c = cylm(0.85 - k * 0.35, 0.1, mat(Color(0.2, 0.2, 0.22), 0.4, 0.5), Vector3(0, 1.3 + k * 1.9, 1.02), sp, 24, "Cone"); c.rotation.x = PI / 2
	for i in 10:
		var sx = -1 if i < 5 else 1
		var b = sph(0.6, mat(cols[i % 4], 0.25, 0.1), Vector3(sx * (11 + (i % 5) * 0.7), 9.9 + (i % 3) * 0.9, -3.5 + (i % 5) * 0.5), st, "StageBalloon"); b.scale = Vector3(1, 1.15, 1)
	for i in 5: box(Vector3(0.6, 0.8, 0.6), mat(Color(0.1, 0.1, 0.1)), Vector3(-12 + i * 6, 22.8, 8), st, "SpotCan")
	box(Vector3(32, 0.3, 0.3), mat(Color(0.15, 0.15, 0.17), 0.4, 0.7), Vector3(0, 23.6, 8), st, "LightTruss")
	# značky, kde stojí animatronici (Voxie uprostřed, Cocoa vlevo, Squirm vpravo)
	for p in [[Vector3(0, 2.42, 0.5), "MarkVoxie"], [Vector3(-6, 2.42, 1.0), "MarkCocoa"], [Vector3(6, 2.42, 1.0), "MarkSquirm"]]:
		var mk = Node3D.new(); mk.name = p[1]; mk.position = p[0]; st.add_child(mk)
func chair(p, pos, yaw, col):
	var c = Node3D.new(); c.name = "KidChair"; c.position = pos; c.rotation.y = yaw; p.add_child(c)
	var m = mat(col, 0.45); var steel = mat(Color(0.7, 0.7, 0.72), 0.3, 0.8)
	box(Vector3(0.38, 0.04, 0.36), m, Vector3(0, 0.36, 0), c, "Seat")
	box(Vector3(0.38, 0.3, 0.04), m, Vector3(0, 0.56, -0.17), c, "Back")
	for sx in [-0.17, 0.17]:
		for sz in [-0.15, 0.15]: box(Vector3(0.025, 0.36, 0.025), steel, Vector3(sx, 0.18, sz), c, "Leg")
	return c
func kid(p, pos, yaw, sitting, seed_):
	var r = RandomNumberGenerator.new(); r.seed = seed_
	var k = Node3D.new(); k.name = "Kid"; k.position = pos; k.rotation.y = yaw; p.add_child(k)
	var shirt = mat(Color.from_hsv(r.randf(), 0.7, 0.9), 0.7); var pants = mat(Color.from_hsv(0.6 + r.randf() * 0.1, 0.5, r.randf_range(0.3, 0.6)), 0.8)
	var skin = mat([Color(1, 0.85, 0.7), Color(0.85, 0.65, 0.5), Color(0.6, 0.42, 0.3)][r.randi() % 3], 0.6)
	var hair = mat([Color(0.2, 0.12, 0.06), Color(0.9, 0.75, 0.4), Color(0.05, 0.05, 0.05), Color(0.6, 0.3, 0.1)][r.randi() % 4], 0.8)
	var h = r.randf_range(0.95, 1.2); var y0 = 0.38 if sitting else 0.0
	if sitting:
		for sx in [-0.07, 0.07]:
			box(Vector3(0.1, 0.1, 0.3), pants, Vector3(sx, y0 + 0.05, 0.1), k, "Thigh")
			box(Vector3(0.09, 0.36, 0.1), pants, Vector3(sx, 0.18, 0.24), k, "Shin")
	else:
		for sx in [-0.07, 0.07]: box(Vector3(0.1, 0.48 * h, 0.11), pants, Vector3(sx, 0.24 * h, 0), k, "Leg")
		y0 = 0.48 * h
	var torso = box(Vector3(0.3, 0.36 * h, 0.17), shirt, Vector3(0, y0 + 0.18 * h, 0), k, "Torso")
	var arm_up = (not sitting) and r.randf() < 0.5  # stojící děti mávají / tleskají
	for sx in [-1, 1]:
		var a = box(Vector3(0.08, 0.32 * h, 0.08), shirt, Vector3(sx * 0.19, y0 + 0.2 * h, 0), k, "Arm")
		if arm_up and sx == 1: a.rotation.z = 2.6; a.position += Vector3(0.05, 0.24 * h, 0)
	var head_y = y0 + 0.36 * h + 0.13
	sph(0.13, skin, Vector3(0, head_y, 0), k, "Head")
	var hr = sph(0.135, hair, Vector3(0, head_y + 0.035, -0.02), k, "Hair"); hr.scale = Vector3(1, 0.75, 1)
	if r.randf() < 0.45:  # party klobouček
		cylm(0.07, 0.2, mat(Color.from_hsv(r.randf(), 0.8, 1), 0.5), Vector3(0, head_y + 0.2, 0), k, 12, "PartyHat", 0.0)
	for sx in [-0.045, 0.045]: sph(0.016, mat(Color(0.05, 0.05, 0.05)), Vector3(sx, head_y + 0.02, 0.12), k, "Eye")
func build():
	rng.seed = 1997
	var r = Node3D.new(); r.name = "HlavniHala"
	var W = 18.0; var D = 20.0; var H = 10.0
	# podlaha: tmavě fialový koberec v hledišti, parket u pódia
	box(Vector3(W, 0.1, D), mat(Color(0.12, 0.06, 0.16), 0.95), Vector3(0, -0.05, 0), r, "Floor")
	box(Vector3(W, 0.1, D), mat(Color(0.05, 0.04, 0.08), 0.9), Vector3(0, H + 0.05, 0), r, "Ceiling")
	var wall = mat(Color(0.2, 0.08, 0.22), 0.85); var trim = mat(Color(1, 0.8, 0.25), 0.3, 0.7)
	box(Vector3(W, H, 0.3), wall, Vector3(0, H / 2, -D / 2), r, "WallBack")
	for sx in [-1, 1]:
		box(Vector3(0.3, H, D), wall, Vector3(sx * W / 2, H / 2, 0), r, "WallSide")
		box(Vector3(0.32, 0.12, D), trim, Vector3(sx * W / 2, 1.1, 0), r, "WallTrim")
		for i in 4:  # nástěnná světla
			box(Vector3(0.15, 0.45, 0.3), mat(Color(1, 0.75, 0.45), 0.3, 0, 2.0), Vector3(sx * (W / 2 - 0.18), 3.2, -6 + i * 4.5), r, "Sconce")
	for sx in [-1, 1]: box(Vector3(W / 2 - 2.5, H, 0.3), wall, Vector3(sx * (W / 4 + 1.25), H / 2, D / 2), r, "WallFront")  # vchod uprostřed (5 m)
	box(Vector3(5, H - 3.5, 0.3), wall, Vector3(0, 3.5 + (H - 3.5) / 2, D / 2), r, "DoorHeader")
	# pódium z videa
	var st = Node3D.new(); st.name = "PartyStage"; r.add_child(st); st.scale = Vector3.ONE * 0.4; st.position = Vector3(0, 0, -D / 2 + 2.8)
	build_stage(st)
	# židle: 6 řad × 10 v hledišti s uličkou uprostřed, děti sedí, pár jich stojí v uličce a u pódia
	var ccols = [Color(1, 0.3, 0.55), Color(0.25, 0.7, 1), Color(1, 0.85, 0.2), Color(0.45, 0.9, 0.4)]
	var n = 0
	for row in 6:
		for col in 10:
			var x = -4.6 + col * 0.95 + (0.8 if col >= 5 else 0.0) - 0.4
			var z = 1.2 + row * 1.15
			chair(r, Vector3(x, 0, z), PI, ccols[(row + col) % 4])
			if rng.randf() < 0.72: kid(r, Vector3(x, 0, z - 0.02), PI, true, n)
			n += 1
	for i in 9:  # stojící děti v uličce, u schodů a po stranách
		var pos = [Vector3(-0.2, 0, 2.0), Vector3(0.3, 0, 4.4), Vector3(-1.2, 0, 0.0), Vector3(1.3, 0, 0.1), Vector3(0.1, 0, -0.2), Vector3(-6.8, 0, 3.5), Vector3(6.9, 0, 5.0), Vector3(-6.5, 0, 7.2), Vector3(7.0, 0, 1.5)][i]
		kid(r, pos, PI + rng.randf_range(-0.4, 0.4), false, 200 + i)
	# balónky z rekvizit u stěn a u konců řad
	var bal = ["ruzovy", "modry", "zluty", "zeleny", "fialovy", "oranzovy"]
	var spots = [Vector3(-7.8, 0, 0.5), Vector3(7.8, 0, 0.5), Vector3(-7.8, 0, 8.5), Vector3(7.8, 0, 8.5), Vector3(-2.4, 0, -0.5), Vector3(2.4, 0, -0.5)]
	var b = 0
	for s in spots:
		for k in 3:
			var d = GLTFDocument.new(); var gs = GLTFState.new(); d.append_from_file("out/balonek_%s.glb" % bal[b % 6], gs)
			var g = d.generate_scene(gs); g.position = s + Vector3((k - 1) * 0.2, 0, (k % 2) * 0.15); g.rotation.y = b; r.add_child(g); b += 1
	# kamera 1A na boční zdi (stejný model jako jinde)
	var dc = GLTFDocument.new(); var cs = GLTFState.new(); dc.append_from_file("out/bezpecnostni_kamera.glb", cs)
	var cam = dc.generate_scene(cs); cam.name = "Cam1A"; cam.position = Vector3(W / 2 - 0.15, 5.0, 6.0); cam.rotation.y = -PI / 2 - 0.6; r.add_child(cam)
	return r
func _init():
	var h = build()
	var doc = GLTFDocument.new(); var stt = GLTFState.new(); doc.append_from_scene(h, stt); doc.write_to_filesystem(stt, "out/mistnost_hlavni_hala.glb")
	root.add_child(h)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.01, 0.04); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.42, 0.65); e.ambient_light_energy = 0.5; e.glow_enabled = true; e.glow_intensity = 0.35
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var front = OmniLight3D.new(); front.position = Vector3(0, 6, 3); front.omni_range = 20; front.light_energy = 1.4; front.light_color = Color(1, 0.9, 0.8); root.add_child(front)
	var cols = [Color(1, 0.3, 0.7), Color(0.3, 1, 0.8), Color(1, 0.9, 0.5), Color(0.5, 0.5, 1), Color(1, 0.5, 0.2)]
	for i in 5:
		var s = SpotLight3D.new(); s.spot_range = 18; s.spot_angle = 18; s.light_energy = 6; s.light_color = cols[i]
		s.position = Vector3(-4.8 + i * 2.4, 9.2, -4.0); root.add_child(s); s.look_at(Vector3(-4.8 + i * 2.4, 1.0, -7.0))
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 70
	var shots = [[Vector3(0, 3.0, 9.6), Vector3(0, 2.6, -6.0), "a"], [Vector3(-7.5, 2.2, 8.0), Vector3(1.5, 1.2, 0.0), "b"], [Vector3(3.5, 2.6, -3.0), Vector3(-1.0, 0.6, 5.0), "c"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for k in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/hala_nahled_%s.png" % s[2])
	quit()
