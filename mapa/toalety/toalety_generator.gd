extends SceneTree
# Toalety 1997 (místnost 6): 8 x 9 m, vchod na severu (-Z) šířky 4 m. Origin = střed podlahy.
var MATS = {}
func mat(c, rough=0.6, metal=0.0, e=0.0, tex=null, uv=Vector3.ONE):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if tex: m.albedo_texture = tex; m.uv1_scale = uv; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = 20; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, scl=Vector3.ONE, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r*2; s.material = m; mi.mesh = s; mi.position = pos; mi.scale = scl; mi.name = n; p.add_child(mi); return mi
func tile_tex(a, b, n=2, grout=Color(0.2,0.2,0.22)):
	var im = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			var c = a if ((x / (32/n)) + (y / (32/n))) % 2 == 0 else b
			if x % (32/n) == 0 or y % (32/n) == 0: c = grout
			im.set_pixel(x, y, c)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func stripe_tex():
	var im = Image.create(64, 16, false, Image.FORMAT_RGBA8)
	var cols = [Color(0.95,0.2,0.6), Color(0.2,0.85,0.95), Color(1,0.85,0.15), Color(0.5,0.25,0.9)]
	for x in 64:
		for y in 16:
			var k = int((x + y * 2) / 8) % 4
			im.set_pixel(x, y, cols[k] if (y > 2 and y < 13) else Color(0.1,0.05,0.15))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func poster_tex(kind):
	var im = Image.create(32, 48, false, Image.FORMAT_RGBA8)
	if kind == 0:  # "WASH YOUR HANDS" – modrá s kapkou a rukou
		im.fill(Color(0.2,0.5,0.9)); im.fill_rect(Rect2i(2,2,28,8), Color.WHITE)
		for i in 6: im.fill_rect(Rect2i(4 + i*4, 4, 2, 4), Color(0.1,0.2,0.6))
		im.fill_rect(Rect2i(10,16,12,16), Color(1,0.85,0.7)); im.fill_rect(Rect2i(14,36,4,6), Color(0.6,0.9,1))
	elif kind == 1:  # Cocoa plakát
		im.fill(Color(1,0.75,0.55)); im.fill_rect(Rect2i(8,8,16,16), Color(0.55,0.32,0.18)); im.fill_rect(Rect2i(9,2,4,10), Color(0.55,0.32,0.18)); im.fill_rect(Rect2i(19,2,4,10), Color(0.55,0.32,0.18))
		im.fill_rect(Rect2i(12,13,2,2), Color(0.1,0.6,1)); im.fill_rect(Rect2i(18,13,2,2), Color(0.1,0.6,1)); im.fill_rect(Rect2i(13,26,6,3), Color(0.9,0.1,0.4))
		im.fill_rect(Rect2i(2,34,28,10), Color(0.9,0.1,0.4)); for i in 6: im.fill_rect(Rect2i(4 + i*4, 37, 2, 4), Color.WHITE)
	else:  # Voxie plakát
		im.fill(Color(0.3,0.1,0.4)); im.fill_rect(Rect2i(8,8,16,18), Color(0.5,0.35,0.6)); im.fill_rect(Rect2i(8,4,5,5), Color(0.5,0.35,0.6)); im.fill_rect(Rect2i(19,4,5,5), Color(0.5,0.35,0.6))
		im.fill_rect(Rect2i(11,13,3,3), Color(0.2,1,0.4)); im.fill_rect(Rect2i(18,13,3,3), Color(0.2,1,0.4)); im.fill_rect(Rect2i(12,27,8,3), Color(1,0.5,0.9))
		im.fill_rect(Rect2i(2,34,28,10), Color(1,0.85,0.15)); for i in 5: im.fill_rect(Rect2i(5 + i*5, 37, 3, 4), Color(0.3,0.1,0.4))
	return ImageTexture.create_from_image(im)
func quad(p, s, m, pos, rot=Vector3.ZERO, n="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func build():
	var r = Node3D.new(); r.name = "Toalety97"
	var W = 8.0; var D = 9.0; var H = 3.0
	var floor_m = mat(Color.WHITE, 0.35, 0, 0, tile_tex(Color(0.95,0.95,0.92), Color(0.12,0.12,0.14), 2), Vector3(W*1.5, D*1.5, 1))
	var wall_lo = mat(Color.WHITE, 0.3, 0, 0, tile_tex(Color(0.55,0.82,0.85), Color(0.5,0.78,0.82), 4, Color(0.85,0.9,0.9)), Vector3(8, 2, 1))
	var wall_hi = mat(Color(0.9,0.88,0.82), 0.8); var stripe = mat(Color.WHITE, 0.4, 0, 0, stripe_tex(), Vector3(12, 1, 1))
	var ceil_m = mat(Color(0.82,0.82,0.78), 0.9, 0, 0, tile_tex(Color(0.85,0.85,0.8), Color(0.8,0.8,0.76), 1, Color(0.6,0.6,0.58)), Vector3(W/1.2, D/1.2, 1))
	var steel = mat(Color(0.78,0.78,0.8), 0.25, 0.9); var porcelain = mat(Color(0.97,0.97,0.95), 0.15)
	var stall_m = mat(Color(0.9,0.25,0.55), 0.45)
	box(r, Vector3(W, 0.1, D), floor_m, Vector3(0, -0.05, 0), Vector3.ZERO, "Floor")
	box(r, Vector3(W, 0.1, D), ceil_m, Vector3(0, H + 0.05, 0), Vector3.ZERO, "Ceiling")
	# zdi: spodní obklad 1.3 m, barevný pruh, horní omítka; sever s otvorem pro vchod
	var walls = [[Vector3(0, 0, D/2), Vector3(W, 0, 0.15)], [Vector3(-W/2, 0, 0), Vector3(0.15, 0, D)], [Vector3(W/2, 0, 0), Vector3(0.15, 0, D)],
		[Vector3(-W/2 + 1.0, 0, -D/2), Vector3(2.0, 0, 0.15)], [Vector3(W/2 - 1.0, 0, -D/2), Vector3(2.0, 0, 0.15)]]
	for w in walls:
		var s = w[1]; var p = w[0]
		box(r, Vector3(max(s.x, 0.15), 1.3, max(s.z, 0.15)), wall_lo, p + Vector3(0, 0.65, 0), Vector3.ZERO, "WallTile")
		box(r, Vector3(max(s.x, 0.15) + 0.02, 0.16, max(s.z, 0.15) + 0.02), stripe, p + Vector3(0, 1.38, 0), Vector3.ZERO, "WallStripe")
		box(r, Vector3(max(s.x, 0.15), H - 1.46, max(s.z, 0.15)), wall_hi, p + Vector3(0, 1.46 + (H - 1.46)/2, 0), Vector3.ZERO, "WallUpper")
	box(r, Vector3(4.0, 0.6, 0.15), wall_hi, Vector3(0, H - 0.3, -D/2), Vector3.ZERO, "DoorHeader")
	# nápis RESTROOMS nad vchodem (neon)
	box(r, Vector3(1.6, 0.32, 0.06), mat(Color(0.08,0.05,0.12)), Vector3(0, H - 0.32, -D/2 + 0.11), Vector3.ZERO, "SignBoard")
	box(r, Vector3(1.4, 0.06, 0.02), mat(Color(0.2,0.9,1), 0.3, 0, 3), Vector3(0, H - 0.25, -D/2 + 0.15), Vector3.ZERO, "SignNeon")
	box(r, Vector3(1.4, 0.06, 0.02), mat(Color(1,0.3,0.7), 0.3, 0, 3), Vector3(0, H - 0.39, -D/2 + 0.15), Vector3.ZERO, "SignNeon")
	# kabinky na východní straně (4 ks), dveře mírně pootevřené
	for i in 4:
		var z = -2.2 + i * 1.5
		box(r, Vector3(1.5, 2.0, 0.04), stall_m, Vector3(W/2 - 0.75, 1.15, z - 0.75), Vector3.ZERO, "StallWall")
		box(r, Vector3(0.06, 2.2, 0.06), steel, Vector3(W/2 - 1.5, 1.1, z - 0.75), Vector3.ZERO, "StallPost")
		var door = Node3D.new(); door.name = "StallDoor"; r.add_child(door); door.position = Vector3(W/2 - 1.5, 0, z - 0.72); door.rotation.y = -0.15 - (i % 2) * 0.5
		box(door, Vector3(0.04, 1.9, 1.38), stall_m, Vector3(0, 1.15, 0.69), Vector3.ZERO, "DoorPanel")
		box(door, Vector3(0.05, 0.08, 0.12), steel, Vector3(0, 1.1, 1.25), Vector3.ZERO, "Latch")
		# záchod
		var t = Node3D.new(); t.name = "Toilet"; r.add_child(t); t.position = Vector3(W/2 - 0.1, 0, z)
		box(t, Vector3(0.2, 0.42, 0.42), porcelain, Vector3(-0.1, 0.75, 0), Vector3.ZERO, "Tank")
		cyl(t, 0.17, 0.38, porcelain, Vector3(-0.42, 0.19, 0), Vector3.ZERO, "Bowl", 0.21)
		cyl(t, 0.22, 0.04, mat(Color(0.12,0.12,0.12), 0.4), Vector3(-0.44, 0.4, 0), Vector3.ZERO, "Seat")
		box(t, Vector3(0.06, 0.03, 0.08), steel, Vector3(-0.21, 0.92, 0.12), Vector3.ZERO, "Flush")
		cyl(t, 0.06, 0.1, mat(Color(0.98,0.98,0.96)), Vector3(-0.05, 0.75, 0.55), Vector3(PI/2, 0, 0), "ToiletPaper")
	box(r, Vector3(1.5, 2.0, 0.04), stall_m, Vector3(W/2 - 0.75, 1.15, -2.2 + 4*1.5 - 0.75), Vector3.ZERO, "StallWall")
	# umyvadla a zrcadla na západní straně
	for i in 3:
		var z = -2.6 + i * 1.3
		var s = Node3D.new(); s.name = "Sink"; r.add_child(s); s.position = Vector3(-W/2 + 0.08, 0, z)
		box(s, Vector3(0.5, 0.12, 0.6), porcelain, Vector3(0.25, 0.85, 0), Vector3.ZERO, "Basin")
		cyl(s, 0.18, 0.05, mat(Color(0.7,0.7,0.72), 0.3, 0.5), Vector3(0.27, 0.9, 0), Vector3.ZERO, "Drain")
		cyl(s, 0.05, 0.75, porcelain, Vector3(0.25, 0.4, 0), Vector3.ZERO, "Pedestal", 0.07)
		cyl(s, 0.015, 0.18, steel, Vector3(0.06, 0.97, 0), Vector3.ZERO, "Faucet")
		cyl(s, 0.012, 0.1, steel, Vector3(0.1, 1.05, 0), Vector3(0, 0, PI/2), "Spout")
		for dz in [-0.1, 0.1]: sph(s, 0.025, mat(Color(0.9,0.2,0.2) if dz < 0 else Color(0.2,0.4,0.9), 0.3), Vector3(0.06, 0.98, dz), Vector3.ONE, "Knob")
		box(s, Vector3(0.03, 0.8, 0.7), mat(Color(0.62,0.72,0.78), 0.05, 0.2), Vector3(0.02, 1.75, 0), Vector3.ZERO, "Mirror")
		box(s, Vector3(0.04, 0.86, 0.76), steel, Vector3(0.0, 1.75, 0), Vector3.ZERO, "MirrorFrame")
	# sušák rukou, zásobník ručníků, mýdlo, koš
	box(r, Vector3(0.18, 0.3, 0.28), mat(Color(0.85,0.85,0.82), 0.3, 0.4), Vector3(-W/2 + 0.16, 1.2, 1.5), Vector3.ZERO, "HandDryer")
	cyl(r, 0.04, 0.1, steel, Vector3(-W/2 + 0.2, 1.03, 1.5), Vector3.ZERO, "DryerNozzle")
	box(r, Vector3(0.14, 0.4, 0.3), steel, Vector3(-W/2 + 0.14, 1.4, -3.5), Vector3.ZERO, "TowelDispenser")
	cyl(r, 0.2, 0.6, steel, Vector3(-W/2 + 0.35, 0.3, -3.5), Vector3.ZERO, "TrashCan", 0.22)
	# plakáty
	var pm = [poster_tex(0), poster_tex(1), poster_tex(2)]
	quad(r, Vector2(0.5, 0.75), mat(Color.WHITE, 0.8, 0, 0, pm[0]), Vector3(-W/2 + 0.09, 2.15, 1.5), Vector3(0, PI/2, 0), "PosterWash")
	quad(r, Vector2(0.6, 0.9), mat(Color.WHITE, 0.8, 0, 0, pm[1]), Vector3(-1.0, 2.0, D/2 - 0.09), Vector3(0, PI, 0), "PosterCocoa")
	quad(r, Vector2(0.6, 0.9), mat(Color.WHITE, 0.8, 0, 0, pm[2]), Vector3(1.0, 2.0, D/2 - 0.09), Vector3(0, PI, 0), "PosterVoxie")
	# kbelík s mopem a cedule mokrá podlaha
	cyl(r, 0.18, 0.32, mat(Color(1,0.8,0.1), 0.4), Vector3(-1.4, 0.16, 3.6), Vector3.ZERO, "MopBucket", 0.2)
	cyl(r, 0.015, 1.3, mat(Color(0.55,0.4,0.25)), Vector3(-1.35, 0.75, 3.55), Vector3(0, 0, 0.18), "MopStick")
	var ws = Node3D.new(); ws.name = "WetFloorSign"; r.add_child(ws); ws.position = Vector3(0.2, 0, -2.5); ws.rotation.y = 0.5
	for sgn in [-1, 1]:
		box(ws, Vector3(0.32, 0.62, 0.015), mat(Color(1,0.85,0.05), 0.4), Vector3(0, 0.297, sgn * 0.09), Vector3(-sgn * 0.3, 0, 0), "SignSide")
		box(ws, Vector3(0.26, 0.05, 0.004), mat(Color(0.05,0.05,0.05)), Vector3(0, 0.38, sgn * 0.075 + sgn * 0.018), Vector3(-sgn * 0.3, 0, 0), "SignText")
		box(ws, Vector3(0.1, 0.1, 0.004), mat(Color(0.05,0.05,0.05)), Vector3(0, 0.22, sgn * 0.123 + sgn * 0.009), Vector3(-sgn * 0.3, 0, 0), "SignIcon")
	# stropní zářivky (HallFlicker-kompatibilní jména FluoTube)
	for z in [-2.5, 0.5, 3.0]:
		box(r, Vector3(1.3, 0.06, 0.3), mat(Color(0.85,0.85,0.85), 0.4, 0.5), Vector3(0, H - 0.03, z), Vector3.ZERO, "FluoHousing")
		box(r, Vector3(1.2, 0.03, 0.2), mat(Color(0.9,1,0.95), 0.2, 0, 2.2), Vector3(0, H - 0.07, z), Vector3.ZERO, "FluoTube")
	# ventilační mřížka a odpad v podlaze
	box(r, Vector3(0.5, 0.02, 0.3), mat(Color(0.3,0.3,0.32), 0.4, 0.6), Vector3(-2.0, H - 0.01, 3.8), Vector3.ZERO, "Vent")
	cyl(r, 0.08, 0.012, mat(Color(0.4,0.4,0.42), 0.3, 0.8), Vector3(0, 0.002, 1.0), Vector3.ZERO, "FloorDrain")
	return r
func _init():
	var t = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(t, st); doc.write_to_filesystem(st, "out/mistnost_toalety.glb")
	root.add_child(t)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03,0.02,0.05); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6,0.6,0.65); e.ambient_light_energy = 0.45; e.glow_enabled = true; e.glow_intensity = 0.3
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	for z in [-2.5, 0.5, 3.0]:
		var l = OmniLight3D.new(); l.position = Vector3(0, 2.7, z); l.omni_range = 6; l.light_energy = 1.3; l.light_color = Color(0.9,1,0.95); root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 70
	var shots = [[Vector3(-1.5, 1.75, -4.2), Vector3(1.5, 1.0, 2.5), "a"], [Vector3(2.0, 1.7, -3.8), Vector3(-3.5, 1.1, 0.5), "b"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for k in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/toalety_nahled_%s.png" % s[2])
	quit()
