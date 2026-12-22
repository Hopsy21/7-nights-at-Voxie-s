extends SceneTree
## 7NaV2: zabarikádovaná kancelář pana Vojtěcha (OwnerOffice) – prkna, překližka, řetěz se zámkem, páska, cedule, zátaras.
var rng = RandomNumberGenerator.new()
func mat(c: Color, r := 0.9, met := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = met; return m
func wood_tex(seed: int, base: Color) -> StandardMaterial3D:
	var im = Image.create(128, 512, false, Image.FORMAT_RGBA8); var n = FastNoiseLite.new(); n.seed = seed; n.frequency = 0.02
	for y in 512:
		for x in 128:
			var g = sin((x + n.get_noise_2d(x, y * 0.1) * 40.0) * 0.35) * 0.5 + 0.5
			var c = base * lerpf(0.7, 1.1, g) * lerpf(0.85, 1.05, (n.get_noise_2d(x * 3, y) + 1) * 0.5)
			im.set_pixel(x, y, Color(c.r, c.g, c.b, 1))
	var m = StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.roughness = 0.95; return m
func box(p: Node3D, name: String, pos: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = size; mi.mesh = b; mi.material_override = m; mi.name = name; p.add_child(mi); mi.transform = Transform3D(Basis.from_euler(rot), pos); return mi
func label(p: Node3D, txt: String, pos: Vector3, size: Vector2, bg: Color, fg: Color, rot := Vector3.ZERO, fs := 64):
	var vp = SubViewport.new(); vp.size = Vector2i(int(size.x * 256), int(size.y * 256)); vp.transparent_bg = false; vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cr = ColorRect.new(); cr.color = bg; cr.size = Vector2(vp.size); vp.add_child(cr)
	var l = Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", fs); l.add_theme_color_override("font_color", fg); l.size = Vector2(vp.size); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; vp.add_child(l)
	root.add_child(vp)
	return [vp, p, pos, size, rot]
func _init():
	rng.seed = 1406
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/mapa/mapa_7nav2_ruined.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	var B = Node3D.new(); B.name = "OwnerOfficeBarricade"; m.add_child(B)
	var signs = [label(B, "DO NOT ENTER", Vector3(-24.0, 1.55, -8.2), Vector2(1.1, 0.38), Color(0.75, 0.62, 0.1), Color(0.08, 0.05, 0.02), Vector3(0, 0, 0.06), 30),
		label(B, "OWNER'S OFFICE\nCLOSED BY POLICE 1997", Vector3(-24.0, 2.05, -8.22), Vector2(1.0, 0.3), Color(0.82, 0.8, 0.72), Color(0.25, 0.05, 0.05), Vector3(0, 0, -0.04), 19),
		label(B, "KEEP OUT", Vector3(-25.9, 1.4, -8.38), Vector2(0.7, 0.5), Color(0.06, 0.05, 0.04), Color(0.75, 0.08, 0.05), Vector3(0, 0, 0.1), 36)]
	await process_frame; await process_frame
	for sg in signs:
		var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = sg[3]; mi.mesh = q
		var mt = StandardMaterial3D.new(); mt.albedo_texture = ImageTexture.create_from_image(sg[0].get_texture().get_image()); mt.roughness = 0.9; mi.material_override = mt
		mi.name = "Sign"; B.add_child(mi); mi.transform = Transform3D(Basis.from_euler(sg[4]), sg[2])
	var z = -8.32
	# překližka přes celé dveře (natlučená, roh odštípnutý)
	var ply = wood_tex(3, Color(0.42, 0.33, 0.22))
	box(B, "Plywood", Vector3(-24.0, 1.1, z - 0.03), Vector3(2.3, 2.2, 0.03), ply, Vector3(0, 0, 0.015))
	# prkna křížem + vodorovná
	var planks = [wood_tex(5, Color(0.35, 0.24, 0.14)), wood_tex(7, Color(0.28, 0.19, 0.11)), wood_tex(9, Color(0.4, 0.3, 0.18))]
	box(B, "PlankX1", Vector3(-24.0, 1.15, z + 0.02), Vector3(0.18, 2.9, 0.045), planks[0], Vector3(0, 0, 0.72))
	box(B, "PlankX2", Vector3(-24.0, 1.15, z + 0.05), Vector3(0.18, 2.9, 0.045), planks[1], Vector3(0, 0, -0.7))
	for i in 5:
		var y = 0.3 + i * 0.45 + rng.randf_range(-0.05, 0.05)
		box(B, "Plank", Vector3(-24.0 + rng.randf_range(-0.1, 0.1), y, z + 0.09), Vector3(2.8 + rng.randf_range(-0.15, 0.2), 0.17, 0.04), planks[i % 3], Vector3(0, 0, rng.randf_range(-0.07, 0.07)))
		for sx in [-1.3, 1.3]:
			box(B, "Nail", Vector3(-24.0 + sx, y, z + 0.115), Vector3(0.025, 0.025, 0.015), mat(Color(0.25, 0.22, 0.2), 0.5, 0.9))
	# řetěz se zámkem
	var steel = mat(Color(0.32, 0.3, 0.28), 0.45, 0.9)
	var pts = []
	for i in 22:
		var t = float(i) / 21; pts.append(Vector3(lerpf(-25.15, -22.85, t), 1.05 - sin(t * PI) * 0.22, z + 0.15))
	for i in 21:
		var a = pts[i]; var b = pts[i + 1]; var link = MeshInstance3D.new(); var tor = TorusMesh.new(); tor.inner_radius = 0.022; tor.outer_radius = 0.04; tor.rings = 8; tor.ring_segments = 6; link.mesh = tor; link.material_override = steel; link.name = "ChainLink"; B.add_child(link)
		var dir = (b - a).normalized(); var bs = Basis(dir, Vector3.UP.cross(dir).normalized() if i % 2 == 0 else Vector3.BACK, Vector3.ZERO)
		link.transform = Transform3D(Basis.looking_at(Vector3.BACK if i % 2 == 0 else Vector3.UP, dir).rotated(dir, 0), (a + b) / 2)
		link.scale = Vector3(1, 1.6, 1)
	box(B, "Padlock", Vector3(-24.0, 0.74, z + 0.17), Vector3(0.12, 0.14, 0.05), mat(Color(0.45, 0.36, 0.1), 0.4, 0.9))
	var sh = MeshInstance3D.new(); var st = TorusMesh.new(); st.inner_radius = 0.03; st.outer_radius = 0.045; sh.mesh = st; sh.material_override = steel; B.add_child(sh); sh.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-24.0, 0.83, z + 0.17)); sh.name = "PadlockShackle"
	# policejní páska křížem
	var tape = mat(Color(0.85, 0.7, 0.05), 0.7)
	box(B, "Tape", Vector3(-24.0, 1.4, z + 0.2), Vector3(3.2, 0.07, 0.005), tape, Vector3(0, 0, 0.5))
	box(B, "Tape", Vector3(-24.0, 1.3, z + 0.21), Vector3(3.2, 0.07, 0.005), tape, Vector3(0, 0, -0.42))
	for i in 6: box(B, "TapeStripe", Vector3(-24.0 + (i - 2.5) * 0.45 * cos(0.5), 1.4 + (i - 2.5) * 0.45 * sin(0.5), z + 0.205), Vector3(0.12, 0.072, 0.003), mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, 0.5))
	# zátaras před dveřmi: převrácený stůl, židle, krabice, prkna
	var dk = wood_tex(11, Color(0.3, 0.2, 0.12))
	box(B, "TableTop", Vector3(-24.1, 0.42, z + 0.45), Vector3(1.6, 0.8, 0.06), dk, Vector3(0, 0.08, 0))
	for lx in [-0.7, 0.7]:
		for ly in [0.1, 0.72]:
			box(B, "TableLeg", Vector3(-24.1 + lx, ly, z + 0.75), Vector3(0.06, 0.06, 0.6), dk)
	for i in 4:
		box(B, "Crate", Vector3(-25.3 + i * 0.75 + rng.randf_range(-0.1, 0.1), 0.22 + (0.44 if i == 1 else 0.0), z + 1.0 + rng.randf_range(-0.15, 0.15)), Vector3(0.5, 0.44, 0.5), wood_tex(20 + i, Color(0.45, 0.35, 0.2)), Vector3(0, rng.randf_range(-0.4, 0.4), 0))
	box(B, "ChairSeat", Vector3(-22.7, 0.55, z + 0.6), Vector3(0.45, 0.05, 0.45), mat(Color(0.12, 0.1, 0.1), 0.6, 0.4), Vector3(0.9, 0.3, 0.2))
	box(B, "ChairBack", Vector3(-22.6, 0.85, z + 0.45), Vector3(0.45, 0.5, 0.04), mat(Color(0.12, 0.1, 0.1), 0.6, 0.4), Vector3(0.3, 0.3, 0.2))
	for i in 4: box(B, "LoosePlank", Vector3(-24.0 + rng.randf_range(-1.2, 1.2), 0.03 + i * 0.04, z + 1.5 + rng.randf_range(-0.2, 0.4)), Vector3(1.6, 0.04, 0.17), planks[i % 3], Vector3(0, rng.randf_range(-0.8, 0.8), 0))
	# ventilace kanceláře také zatlučená
	for i in 3: box(B, "VentPlank", Vector3(-24.0, 0.45 + i * 0.35, -14.15), Vector3(1.7, 0.14, 0.04), planks[i % 3], Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/mapa/mapa_7nav2_ruined.glb")
	print("saved")
	# náhled: z chodby, s baterkou
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.6, 0.6, 0.7); e.environment.ambient_light_energy = 0.12; root.add_child(e)
	var cam = Camera3D.new(); cam.fov = 60; root.add_child(cam)
	var fl = SpotLight3D.new(); fl.spot_range = 12; fl.spot_angle = 32; fl.light_energy = 6; fl.light_color = Color(1, 0.95, 0.85); fl.shadow_enabled = true; cam.add_child(fl)
	var i = 0
	for v in [[Vector3(-23.4, 1.6, -5.9), Vector3(-24.0, 1.1, -8.3)], [Vector3(-21.0, 1.6, -6.6), Vector3(-24.2, 1.0, -8.3)]]:
		cam.look_at_from_position(v[0], v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/nav2_vojtech_barikada_%d.png" % i); i += 1
	quit()
