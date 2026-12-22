extends SceneTree
# Herna 1997: 20 x 10 m. Automaty podél zdí, Cocoino malé pódium s koberečkem pro děti, dětské stolky, balónky.
func mat(c, rough=0.6, metal=0.0, e=0.0, tex=null, uv=Vector3.ONE):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if tex:
		m.albedo_texture = tex; m.uv1_scale = uv; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if tex.get_height() == 9: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0, seg=24):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = seg; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r*2; s.radial_segments = 12; s.rings = 8; s.material = m; mi.mesh = s; mi.position = pos; mi.name = n; p.add_child(mi); return mi
func quad(p, s, m, pos, rot=Vector3.ZERO, n="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func glb(path, p, pos, yaw=0.0):
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_file(path, st); var n = d.generate_scene(st)
	n.position = pos; n.rotation.y = yaw; p.add_child(n); return n
func carpet_tex():
	# typický "arcade" koberec 90. let: tmavý podklad, neonové klikyháky, trojúhelníky, hvězdičky
	var im = Image.create(128, 128, false, Image.FORMAT_RGBA8); im.fill(Color(0.06,0.03,0.12))
	var r = RandomNumberGenerator.new(); r.seed = 97
	var cols = [Color(1,0.2,0.65), Color(0.2,0.9,1), Color(1,0.85,0.15), Color(0.5,1,0.3), Color(0.6,0.3,1)]
	for i in 40:
		var c = cols[r.randi() % 5]; var x = r.randi() % 128; var y = r.randi() % 128; var k = r.randi() % 3
		if k == 0:
			for t in 14: im.set_pixel((x + t) % 128, (y + int(sin(t * 0.8) * 3) + 128) % 128, c); im.set_pixel((x + t) % 128, (y + 1 + int(sin(t * 0.8) * 3) + 128) % 128, c)
		elif k == 1:
			for t in 7:
				for u in t: im.set_pixel((x + u) % 128, (y + t) % 128, c)
		else:
			for t in 5: im.set_pixel((x + t) % 128, (y + 2) % 128, c); im.set_pixel((x + 2) % 128, (y + t) % 128, c)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func check_tex(a, b):
	var im = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for x in 16:
		for y in 16: im.set_pixel(x, y, a if ((x / 8) + (y / 8)) % 2 == 0 else b)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func sign_tex(txt, bg, fg):
	var F = {"A":["010","101","111","101","101"],"C":["111","100","100","100","111"],"O":["111","101","101","101","111"],"S":["111","100","111","001","111"],"P":["111","101","111","100","100"],"L":["100","100","100","100","111"],"Y":["101","101","010","010","010"],"T":["111","010","010","010","010"],"I":["111","010","010","010","111"],"M":["101","111","111","101","101"],"E":["111","100","110","100","111"],"R":["110","101","110","101","101"],"D":["110","101","101","101","110"],"N":["101","111","111","111","101"],"'":["010","010","000","000","000"],"K":["101","110","100","110","101"],"G":["111","100","101","101","111"],"Z":["111","001","010","100","111"],"U":["101","101","101","101","111"],"V":["101","101","101","101","010"],"X":["101","101","010","101","101"],"9":["111","101","111","001","111"],"7":["111","001","010","010","010"],"1":["010","110","010","010","111"]," ":["000","000","000","000","000"]}
	var w = txt.length() * 4 + 2; var im = Image.create(w, 9, false, Image.FORMAT_RGBA8); im.fill(bg)
	for i in txt.length():
		var g = F.get(txt[i], F[" "])
		for gy in 5:
			for gx in 3:
				if g[gy][gx] == "1": im.set_pixel(2 + i * 4 + gx, 2 + gy, fg)
	return ImageTexture.create_from_image(im)
func cocoa_stage(r):
	var st = Node3D.new(); st.name = "CocoaStage"; r.add_child(st); st.position = Vector3(5.5, 0, 2.4)
	var wood = mat(Color(0.95,0.6,0.35), 0.5); var trim = mat(Color(1,0.9,0.6), 0.4)
	cyl(st, 1.8, 0.35, wood, Vector3(0, 0.175, 0), Vector3.ZERO, "StageDisc", -1, 40)
	cyl(st, 1.85, 0.06, trim, Vector3(0, 0.35, 0), Vector3.ZERO, "StageRim", -1, 40)
	for i in 24:  # žárovičky kolem okraje
		var a = i * TAU / 24
		sph(st, 0.035, mat(Color(1,0.85,0.4), 0.3, 0, 3.5), Vector3(cos(a) * 1.83, 0.3, sin(a) * 1.83), "RimBulb")
	cyl(st, 0.55, 0.1, mat(Color(0.95,0.95,0.9)), Vector3(0, 0.4, 0.4), Vector3.ZERO, "StandSpot")  # místo, kde Cocoa stojí
	# zadní stěna s mrkvemi a nápisem COCOA'S PLAYTIME
	box(st, Vector3(3.6, 2.4, 0.12), mat(Color(0.98,0.75,0.55)), Vector3(0, 1.55, 1.55), Vector3.ZERO, "Backdrop")
	quad(st, Vector2(3.2, 0.5), mat(Color.WHITE, 0.6, 0, 0, sign_tex("COCOA'S PLAYTIME", Color(0.9,0.15,0.45), Color(1,1,1))), Vector3(0, 2.45, 1.48), Vector3(0, PI, 0), "StageSign")
	for i in 5:
		var x = -1.4 + i * 0.7
		var c = Node3D.new(); c.name = "CarrotDeco"; st.add_child(c); c.position = Vector3(x, 1.3 + (i % 2) * 0.3, 1.48); c.rotation.z = 0.3 - (i % 2) * 0.6
		cyl(c, 0.09, 0.42, mat(Color(1,0.5,0.1), 0.5), Vector3.ZERO, Vector3(0, 0, PI), "Carrot", 0.0)
		for k in 3: box(c, Vector3(0.03, 0.15, 0.02), mat(Color(0.2,0.75,0.25)), Vector3(-0.04 + k * 0.04, 0.27, 0), Vector3(0, 0, -0.4 + k * 0.4), "Leaf")
	# závěsy po stranách
	for sx in [-1, 1]:
		box(st, Vector3(0.5, 2.8, 0.08), mat(Color(0.85,0.2,0.45), 0.9), Vector3(sx * 1.95, 1.4, 1.45), Vector3.ZERO, "Curtain")
	# reproduktor a malý mikrofon
	box(st, Vector3(0.35, 0.55, 0.3), mat(Color(0.1,0.1,0.1)), Vector3(-1.5, 0.63, 0.9), Vector3.ZERO, "Speaker")
	cyl(st, 0.1, 0.02, mat(Color(0.3,0.3,0.3)), Vector3(-1.5, 0.75, 0.74), Vector3(PI/2, 0, 0), "SpeakerCone")
	# kulatý dětský koberec před pódiem (polštářky na sezení)
	var rug = cyl(r, 2.4, 0.02, mat(Color.WHITE, 0.95, 0, 0, check_tex(Color(1,0.8,0.3), Color(0.4,0.8,1))), Vector3(5.5, 0.01, 0.0), Vector3.ZERO, "KidsRug", -1, 40)
	var pc = [Color(1,0.3,0.5), Color(0.3,0.7,1), Color(0.4,0.9,0.4), Color(1,0.85,0.2), Color(0.7,0.4,1), Color(1,0.55,0.2)]
	for i in 6:
		var a = PI + 0.35 + i * 0.45
		cyl(r, 0.25, 0.12, mat(pc[i], 0.9), Vector3(5.5 + cos(a) * 1.6, 0.07, 0.6 + sin(a) * 1.6), Vector3.ZERO, "Cushion", 0.22)
func kids_table(r, pos, col):
	var t = Node3D.new(); t.name = "KidsTable"; r.add_child(t); t.position = pos
	cyl(t, 0.6, 0.05, mat(col, 0.4), Vector3(0, 0.55, 0), Vector3.ZERO, "TableTop")
	cyl(t, 0.06, 0.53, mat(Color(0.8,0.8,0.82), 0.3, 0.8), Vector3(0, 0.27, 0), Vector3.ZERO, "TableLeg")
	cyl(t, 0.3, 0.03, mat(Color(0.8,0.8,0.82), 0.3, 0.8), Vector3(0, 0.015, 0), Vector3.ZERO, "TableFoot")
	box(t, Vector3(1.0, 0.003, 0.6), mat(Color(1,1,1), 0.9), Vector3(0, 0.578, 0), Vector3(0, 0.3, 0), "PaperCloth")
	for i in 4:
		var a = i * PI / 2 + 0.4
		var cp = Vector3(cos(a) * 0.95, 0, sin(a) * 0.95)
		cyl(t, 0.2, 0.04, mat(Color(1,0.9 - i*0.15,0.3 + i*0.15), 0.5), cp + Vector3(0, 0.35, 0), Vector3.ZERO, "StoolSeat")
		cyl(t, 0.03, 0.33, mat(Color(0.8,0.8,0.82), 0.3, 0.8), cp + Vector3(0, 0.165, 0), Vector3.ZERO, "StoolLeg")
		cyl(t, 0.07, 0.18, mat([Color(1,0.3,0.5), Color(0.3,0.8,1), Color(1,0.85,0.2), Color(0.5,1,0.4)][i], 0.5), Vector3(cos(a) * 0.35, 0.67, sin(a) * 0.35), Vector3.ZERO, "PartyHat", 0.0)
		cyl(t, 0.08, 0.01, mat(Color(1,1,1)), Vector3(cos(a + 0.5) * 0.3, 0.585, sin(a + 0.5) * 0.3), Vector3.ZERO, "Plate")
	# dort uprostřed
	cyl(t, 0.16, 0.12, mat(Color(1,0.85,0.9), 0.6), Vector3(0, 0.64, 0), Vector3.ZERO, "Cake")
	for k in 5: cyl(t, 0.008, 0.06, mat(Color(1,1,0.6), 0.5, 0, 1.5), Vector3(cos(k) * 0.08, 0.73, sin(k) * 0.08), Vector3.ZERO, "Candle")
func build():
	var r = Node3D.new(); r.name = "Herna97"
	var W = 20.0; var D = 10.0; var H = 3.4
	box(r, Vector3(W, 0.1, D), mat(Color.WHITE, 0.95, 0, 0, carpet_tex(), Vector3(W / 2.5, D / 2.5, 1)), Vector3(0, -0.05, 0), Vector3.ZERO, "Floor")
	box(r, Vector3(W, 0.1, D), mat(Color(0.08,0.06,0.14), 0.9), Vector3(0, H + 0.05, 0), Vector3.ZERO, "Ceiling")
	var wall = mat(Color(0.16,0.12,0.36), 0.8); var stripe = mat(Color(1,0.25,0.7), 0.4, 0, 1.2); var stripe2 = mat(Color(0.2,0.9,1), 0.4, 0, 1.2)
	# zdi: jih otevřený do chodeb (3 otvory), sever s průchodem na pódium (-4..4), západ/východ s průchody (z -2..2)
	var segs = [[Vector3(0, 0, -D/2), W, 0, [-4.0, 4.0]], [Vector3(0, 0, D/2), W, 0, [-6.0, -4.0, -2.0, 2.0, 4.0, 6.0]], [Vector3(-W/2, 0, 0), D, 1, [-2.0, 2.0]], [Vector3(W/2, 0, 0), D, 1, [-2.0, 2.0]]]
	for s in segs:
		var cuts = [ -s[1] / 2 ] + s[3] + [ s[1] / 2 ]
		for k in range(0, cuts.size() - 1, 2):
			var a = cuts[k]; var b = cuts[k + 1]; var L = b - a; var c = (a + b) / 2
			if L <= 0.01: continue
			var pos = s[0] + (Vector3(c, 0, 0) if s[2] == 0 else Vector3(0, 0, c))
			var sz = Vector3(L, H, 0.2) if s[2] == 0 else Vector3(0.2, H, L)
			box(r, sz, wall, pos + Vector3(0, H/2, 0), Vector3.ZERO, "Wall")
			var st = sz + Vector3(0.02, 0, 0.02); st.y = 0.08
			box(r, st, stripe, pos + Vector3(0, 1.1, 0), Vector3.ZERO, "NeonStripe")
			box(r, st, stripe2, pos + Vector3(0, 1.25, 0), Vector3.ZERO, "NeonStripe")
	# automaty: řada podél západní zdi a ostrůvek uprostřed
	var cabs = ["automat_voxie", "automat_cocoa", "automat_space", "automat_ticket"]
	var i = 0
	for z in [-4.2, -3.2, 3.0, 4.0]:
		glb("out/%s.glb" % cabs[i % 4], r, Vector3(-W/2 + 0.55, 0, z), PI/2); i += 1
	for x in [-8.4, -7.4, -6.4, -5.4]:
		glb("out/%s.glb" % cabs[i % 4], r, Vector3(x, 0, -D/2 + 0.55), 0); i += 1
	for k in 4:  # ostrůvek zády k sobě
		glb("out/%s.glb" % cabs[(i + k) % 4], r, Vector3(-4.8 + (k % 2) * 1.0, 0, -0.45 if k < 2 else 0.45), PI if k < 2 else 0.0)
	box(r, Vector3(2.0, 0.1, 0.2), mat(Color(0.05,0.05,0.05)), Vector3(-4.3, 1.8, 0), Vector3.ZERO, "IslandTopBar")
	# výdej cen / prize counter u východní zdi vedle pódia
	var pcnt = Node3D.new(); pcnt.name = "PrizeCounter"; r.add_child(pcnt); pcnt.position = Vector3(W/2 - 0.8, 0, -3.5)
	box(pcnt, Vector3(0.9, 1.05, 2.4), mat(Color(0.95,0.8,0.1), 0.4), Vector3(0, 0.525, 0), Vector3.ZERO, "Counter")
	box(pcnt, Vector3(0.95, 0.05, 2.45), mat(Color(0.9,0.1,0.25), 0.3), Vector3(0, 1.07, 0), Vector3.ZERO, "CounterTop")
	box(pcnt, Vector3(0.5, 0.6, 2.2), mat(Color(0.7,0.85,0.95,0.35), 0.05), Vector3(0, 1.4, 0), Vector3.ZERO, "Glass")
	for k in 6: sph(pcnt, 0.09, mat([Color(1,0.3,0.5), Color(0.3,0.7,1), Color(1,0.85,0.2)][k % 3], 0.8), Vector3(0, 1.25, -0.9 + k * 0.36), "PrizePlush")
	quad(pcnt, Vector2(2.2, 0.4), mat(Color.WHITE, 0.6, 0, 0, sign_tex("PRIZES", Color(0.1,0.05,0.2), Color(1,0.85,0.15))), Vector3(-0.1, 2.5, 0), Vector3(0, -PI/2, 0), "PrizeSign")
	box(r, Vector3(0.2, 0.6, 2.4), mat(Color(0.1,0.05,0.2)), Vector3(W/2 - 0.12, 2.5, -3.5), Vector3.ZERO, "PrizeSignBoard")
	# Cocoino pódium + koberec pro děti, dětské stolky s dortem
	cocoa_stage(r)
	kids_table(r, Vector3(1.0, 0, -2.6), Color(1,0.4,0.6))
	kids_table(r, Vector3(1.4, 0, 2.6), Color(0.35,0.75,1))
	# balónky: trsy u pódia, u stolků a u ostrůvku
	var bal = ["ruzovy","modry","zluty","zeleny","fialovy","oranzovy"]; var b = 0
	for spot in [Vector3(3.3, 0, 3.6), Vector3(7.7, 0, 3.6), Vector3(1.0, 0.58, -2.6), Vector3(1.4, 0.58, 2.6), Vector3(-2.8, 0, 0), Vector3(W/2 - 0.8, 1.1, -4.4)]:
		for k in 3:
			glb("out/balonek_%s.glb" % bal[b % 6], r, spot + Vector3((k - 1) * 0.18, 0, (k % 2) * 0.15), b * 0.7); b += 1
	# závěsné girlandy (vlaječky) přes místnost
	var fc = [Color(1,0.25,0.6), Color(0.2,0.85,1), Color(1,0.85,0.15), Color(0.5,1,0.3)]
	for line in 3:
		var x0 = -8.0 + line * 6.0
		for k in 18:
			var t = k / 17.0; var z = lerp(-D/2 + 0.3, D/2 - 0.3, t); var y = H - 0.15 - sin(t * PI) * 0.35
			box(r, Vector3(0.14, 0.16, 0.01), mat(fc[k % 4], 0.7), Vector3(x0, y - 0.08, z), Vector3(0, PI/2, 0.0), "Pennant")
		box(r, Vector3(0.01, 0.01, D - 0.6), mat(Color(0.9,0.9,0.9)), Vector3(x0, H - 0.3, 0), Vector3.ZERO, "PennantLine")
	# stropní světla: barevné bodovky
	for x in [-7.0, -2.0, 3.0, 7.5]:
		for z in [-2.5, 2.5]:
			cyl(r, 0.18, 0.12, mat(Color(0.1,0.1,0.1), 0.4, 0.5), Vector3(x, H - 0.06, z), Vector3.ZERO, "CeilingCan")
			cyl(r, 0.13, 0.02, mat(Color(1,0.9,0.75), 0.3, 0, 2.5), Vector3(x, H - 0.13, z), Vector3.ZERO, "CanLight")
	# neonový nápis FUN ZONE na severní zdi
	quad(r, Vector2(3.0, 0.6), mat(Color.WHITE, 0.5, 0, 0, sign_tex("FUN ZONE 1997", Color(0.05,0.02,0.1), Color(0.3,1,1))), Vector3(-7.0, 2.6, -D/2 + 0.11), Vector3.ZERO, "FunZoneSign")
	# odpadkový koš a lavička
	cyl(r, 0.25, 0.8, mat(Color(0.2,0.6,0.9), 0.5), Vector3(-0.5, 0.4, D/2 - 0.5), Vector3.ZERO, "TrashCan")
	box(r, Vector3(1.8, 0.45, 0.45), mat(Color(0.85,0.2,0.45), 0.6), Vector3(-7.0, 0.225, D/2 - 0.5), Vector3.ZERO, "Bench")
	return r
func _init():
	var h = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(h, st); doc.write_to_filesystem(st, "out/mistnost_herna.glb")
	root.add_child(h)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02,0.01,0.04); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55,0.45,0.7); e.ambient_light_energy = 0.5; e.glow_enabled = true; e.glow_intensity = 0.35
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	for x in [-7.0, -2.0, 3.0, 7.5]:
		for z in [-2.5, 2.5]:
			var l = OmniLight3D.new(); l.position = Vector3(x, 3.1, z); l.omni_range = 6; l.light_energy = 0.9; l.light_color = Color(1,0.9,0.8); root.add_child(l)
	var sp = SpotLight3D.new(); sp.position = Vector3(5.5, 3.2, -0.5); sp.look_at_from_position(sp.position, Vector3(5.5, 0.5, 2.8)); sp.spot_range = 8; sp.spot_angle = 35; sp.light_energy = 3; sp.light_color = Color(1,0.7,0.8); root.add_child(sp)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 72
	var shots = [[Vector3(-9.0, 2.4, 4.2), Vector3(3.0, 0.8, 0.0), "a"], [Vector3(4.0, 1.9, -3.8), Vector3(5.5, 0.9, 2.8), "b"], [Vector3(8.5, 2.3, -4.2), Vector3(-6.0, 0.8, 1.5), "c"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for k in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/herna_nahled_%s.png" % s[2])
	quit()
