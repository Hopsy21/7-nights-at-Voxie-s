extends SceneTree
# Automat ve stylu 1997: skříň s bočnicemi, svítící marquee, CRT obrazovka, ovládací panel, mincovník
func mat(c, e=0.0, rough=0.6, tex=null):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough
	if tex: m.albedo_texture = tex; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if e > 0: m.emission_enabled = true; m.emission = c if tex == null else Color.WHITE; m.emission_energy_multiplier = e
	if tex and e > 0:
		m.emission_enabled = false; m.albedo_color = Color.WHITE; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, name="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b
	mi.position = pos; mi.rotation = rot; mi.name = name; p.add_child(mi); return mi
func quad(p, s, m, pos, rot=Vector3.ZERO, name="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q
	mi.position = pos; mi.rotation = rot; mi.name = name; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, name="Cyl", top=-1.0):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = 16; c.material = m; mi.mesh = c
	mi.position = pos; mi.rotation = rot; mi.name = name; p.add_child(mi); return mi
func sph(p, r, m, pos, name="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r*2; s.material = m; mi.mesh = s; mi.position = pos; mi.name = name; p.add_child(mi)
func screen_tex(seed_, col):
	var im = Image.create(64, 48, false, Image.FORMAT_RGBA8); im.fill(Color(0.02,0.02,0.06))
	var r = RandomNumberGenerator.new(); r.seed = seed_
	for i in 40: im.set_pixel(r.randi()%64, r.randi()%48, Color(1,1,1,1) * r.randf_range(0.3,1))
	for x in 64:  # zem
		for y in range(40,48): im.set_pixel(x, y, col.darkened(0.5) if (x/4+y/4)%2 else col.darkened(0.7))
	for k in 5:   # nepřátelé
		var ex = 6 + k*12; var ey = 8 + (k%2)*6
		for dx in 6:
			for dy in 4:
				if (dx+dy)%3 != 0: im.set_pixel(ex+dx, ey+dy, col)
	for dx in 7:  # hráč
		for dy in 4: if dy > 0 or dx == 3: im.set_pixel(29+dx, 34+dy, Color(1,1,0.3))
	for y in 48:  # scanlines
		if y % 2: for x in 64: im.set_pixel(x, y, im.get_pixel(x,y).darkened(0.35))
	return ImageTexture.create_from_image(im)
func marquee_tex(title, col):
	var im = Image.create(128, 24, false, Image.FORMAT_RGBA8); im.fill(col.darkened(0.6))
	for x in 128:
		for y in 24:
			if y < 2 or y > 21: im.set_pixel(x,y,Color(1,0.9,0.3))
			elif (x*3+y*5)%23 < 3: im.set_pixel(x,y,col.lightened(0.2))
	# jednoduchý blokový nápis
	var F = {"V":["101","101","101","101","010"],"O":["111","101","101","101","111"],"X":["101","101","010","101","101"],"I":["111","010","010","010","111"],"E":["111","100","110","100","111"],"S":["111","100","111","001","111"],"T":["111","010","010","010","010"],"A":["010","101","111","101","101"],"R":["110","101","110","101","101"],"C":["111","100","100","100","111"],"P":["111","101","111","100","100"],"K":["101","110","100","110","101"],"N":["101","111","111","111","101"],"Y":["101","101","010","010","010"],"B":["110","101","110","101","110"],"U":["101","101","101","101","111"],"L":["100","100","100","100","111"],"G":["111","100","101","101","111"],"H":["101","101","111","101","101"],"M":["101","111","111","101","101"]," ":["000","000","000","000","000"],"9":["111","101","111","001","111"],"7":["111","001","010","010","010"]}
	var w = title.length()*4*3; var x0 = (128 - w)/2
	for i in title.length():
		var g = F.get(title[i], F[" "])
		for gy in 5:
			for gx in 3:
				if g[gy][gx] == "1":
					for sx in 3:
						for sy in 3: im.set_pixel(x0 + i*12 + gx*3 + sx, 4 + gy*3 + sy, Color(1,1,1))
	return ImageTexture.create_from_image(im)
func build(name, col, col2, title, seed_):
	var root = Node3D.new(); root.name = name
	var wood = mat(Color(0.08,0.06,0.07), 0, 0.8)
	var side = mat(col, 0, 0.5); var trim = mat(Color(0.05,0.05,0.05), 0, 0.3)
	var W = 0.72; var D = 0.78; var H = 1.82
	# bočnice s profilem (spodek, panel, obrazovka, hlava)
	for sx in [-1, 1]:
		var x = sx * (W/2 + 0.015)
		box(root, Vector3(0.03, 0.95, D), side, Vector3(x, 0.475, 0), Vector3.ZERO, "Side")
		box(root, Vector3(0.03, 0.55, D*0.72), side, Vector3(x, 1.22, -D*0.14), Vector3.ZERO, "Side")
		box(root, Vector3(0.03, 0.34, D*0.85), side, Vector3(x, 1.65, -D*0.075), Vector3.ZERO, "Side")
		box(root, Vector3(0.034, 0.08, D*0.9), mat(col2,0.6), Vector3(x, 0.98, 0.0), Vector3(-0.35,0,0), "Stripe")
		box(root, Vector3(0.036, 0.9, 0.02), trim, Vector3(x, 0.47, D/2), Vector3.ZERO, "TMold")
	box(root, Vector3(W, 0.06, D), trim, Vector3(0, 0.03, 0), Vector3.ZERO, "Kick")
	box(root, Vector3(W, 0.88, 0.04), wood, Vector3(0, 0.5, D/2 - 0.04), Vector3.ZERO, "Front")
	box(root, Vector3(W, H, 0.03), wood, Vector3(0, H/2, -D/2 + 0.015), Vector3.ZERO, "Back")
	# mincovník
	box(root, Vector3(0.34, 0.3, 0.02), mat(Color(0.25,0.25,0.27),0,0.25), Vector3(0, 0.55, D/2 - 0.01), Vector3.ZERO, "CoinDoor")
	for sx in [-0.07, 0.07]:
		box(root, Vector3(0.05, 0.08, 0.012), mat(Color(1,0.25,0.1),2.5), Vector3(sx, 0.6, D/2 + 0.004), Vector3.ZERO, "CoinLight")
	box(root, Vector3(0.08, 0.04, 0.012), mat(Color(0.9,0.9,0.85),0,0.2), Vector3(0, 0.47, D/2 + 0.004), Vector3.ZERO, "Return")
	# ovládací panel
	var cp = Node3D.new(); cp.name = "ControlPanel"; root.add_child(cp); cp.position = Vector3(0, 0.98, D/2 - 0.12); cp.rotation.x = 0.28
	box(cp, Vector3(W + 0.06, 0.05, 0.3), mat(Color(0.06,0.06,0.07),0,0.4), Vector3.ZERO, Vector3.ZERO, "Panel")
	box(cp, Vector3(W + 0.04, 0.006, 0.27), mat(col2.darkened(0.2),0,0.4), Vector3(0, 0.028, 0), Vector3.ZERO, "Overlay")
	for pl in [-1, 1]:
		var px = pl * 0.18
		cyl(cp, 0.012, 0.1, trim, Vector3(px - 0.06, 0.08, 0), Vector3.ZERO, "Stick")
		sph(cp, 0.03, mat(Color(0.9,0.1,0.1),0,0.2), Vector3(px - 0.06, 0.14, 0), "StickBall")
		var bc = [Color(1,0.85,0.1), Color(0.1,0.5,1), Color(0.1,0.9,0.3)]
		for b in 3:
			cyl(cp, 0.018, 0.02, mat(bc[b],0.3,0.2), Vector3(px + 0.02 + b*0.045, 0.035, -0.02 + (b%2)*0.03), Vector3.ZERO, "Button")
	cyl(cp, 0.014, 0.02, mat(Color(1,1,1),1.0,0.2), Vector3(0, 0.035, -0.09), Vector3.ZERO, "Start")
	# obrazovka v rámu (skloněná), bezel
	var sc = Node3D.new(); sc.name = "Screen"; root.add_child(sc); sc.position = Vector3(0, 1.3, 0.06); sc.rotation.x = -0.22
	box(sc, Vector3(W, 0.5, 0.04), mat(Color(0.02,0.02,0.02),0,0.2), Vector3.ZERO, Vector3.ZERO, "Bezel")
	quad(sc, Vector2(0.5, 0.38), mat(Color.WHITE, 0.8, 0.1, screen_tex(seed_, col.lightened(0.3))), Vector3(0, 0, 0.021), Vector3.ZERO, "CRT")
	box(sc, Vector3(0.52, 0.4, 0.004), mat(Color(0.6,0.8,1,1),0,0.05), Vector3(0, 0, 0.03), Vector3.ZERO, "GlassEdge").visible = false
	# speaker panel + marquee
	box(root, Vector3(W, 0.08, 0.2), wood, Vector3(0, 1.58, 0.06), Vector3.ZERO, "SpeakerShelf")
	for sx in [-0.2, 0.2]:
		for i in 4: box(root, Vector3(0.12, 0.006, 0.01), trim, Vector3(sx, 1.565 + i*0.012, 0.165), Vector3.ZERO, "Grill")
	box(root, Vector3(W, 0.22, 0.03), trim, Vector3(0, 1.72, 0.1), Vector3(0.12,0,0), "MarqueeBox")
	quad(root, Vector2(W-0.02, 0.2), mat(Color.WHITE, 0.7, 0.3, marquee_tex(title, col)), Vector3(0, 1.72, 0.117), Vector3(0.12,0,0), "Marquee")
	box(root, Vector3(W + 0.04, 0.04, D*0.86), side, Vector3(0, H - 0.02, -0.04), Vector3.ZERO, "Top")
	return root
func _init():
	var list = [["automat_voxie", Color(0.85,0.2,0.65), Color(0.2,0.9,1), "VOXIE"],
		["automat_cocoa", Color(0.9,0.55,0.25), Color(1,0.9,0.5), "COCOA"],
		["automat_space", Color(0.15,0.25,0.75), Color(1,0.3,0.2), "STAR 97"],
		["automat_ticket", Color(0.95,0.8,0.1), Color(0.9,0.1,0.2), "TICKET"]]
	var all = Node3D.new(); all.name = "Automaty"; root.add_child(all)
	var i = 0
	for l in list:
		var a = build(l[0], l[1], l[2], l[3], i + 7)
		var doc = GLTFDocument.new(); var st = GLTFState.new()
		doc.append_from_scene(a, st); doc.write_to_filesystem(st, "out/%s.glb" % l[0])
		a.position.x = (i - 1.5) * 1.0; all.add_child(a); i += 1
	# náhled
	var cam = Camera3D.new(); root.add_child(cam); cam.look_at_from_position(Vector3(0.9, 1.5, 2.6), Vector3(0, 1.05, 0))
	var env = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03,0.02,0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45,0.4,0.6); e.ambient_light_energy = 0.6
	e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_hdr_threshold = 1.2; env.environment = e; root.add_child(env)
	var sun = DirectionalLight3D.new(); root.add_child(sun); sun.rotation = Vector3(-0.7, 0.5, 0); sun.light_energy = 0.8
	var fl = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(8,8); pm.material = mat(Color(0.12,0.1,0.14)); fl.mesh = pm; root.add_child(fl)
	for f in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/automaty_nahled.png")
	quit()
