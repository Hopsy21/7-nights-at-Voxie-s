extends SceneTree
## Modely pro scénu "Mladý Kroupa a D." (rok 1997): Tomáš (mladý Kroupa), D. a jejich dům.
## godot --path NaV3 -s tools/kroupa_scene_models.gd -- <out_dir>
const P := preload("res://scripts/people.gd")

func B(par: Node3D, nm: String, sz: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO, emit := 0.0) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.name = nm
	var b = BoxMesh.new()
	b.size = sz
	m.mesh = b
	var mt = StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = 0.8
	if emit > 0:
		mt.emission_enabled = true
		mt.emission = c
		mt.emission_energy_multiplier = emit
	m.material_override = mt
	m.position = pos
	m.rotation = rot
	par.add_child(m)
	return m

func strip_lids(n: Node) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if not c.visible:
			c.queue_free()

func house() -> Node3D:
	var h = Node3D.new()
	h.name = "dum_D_1997"
	var W := 7.0
	var D := 5.5
	var H := 2.6
	var wall = Color("#8a9070")
	var wood = Color("#6a4a30")
	B(h, "podlaha", Vector3(W, 0.05, D), Color("#7a5634"), Vector3(0, -0.025, 0))
	for i in 12:
		B(h, "prkno%d" % i, Vector3(0.01, 0.052, D), Color("#5a3e24"), Vector3(-W / 2 + 0.55 * (i + 0.6), -0.02, 0))
	B(h, "koberec", Vector3(2.6, 0.02, 1.8), Color("#7a2a2a"), Vector3(-0.8, 0.01, 0.2))
	B(h, "koberec_lem", Vector3(2.3, 0.022, 1.5), Color("#a04a3a"), Vector3(-0.8, 0.012, 0.2))
	B(h, "zed_zadni", Vector3(W, H, 0.1), wall, Vector3(0, H / 2, -D / 2))
	B(h, "zed_leva", Vector3(0.1, H, D), wall, Vector3(-W / 2, H / 2, 0))
	B(h, "zed_prava", Vector3(0.1, H, D), wall, Vector3(W / 2, H / 2, 0))
	B(h, "strop", Vector3(W, 0.05, D), Color("#d8d4c4"), Vector3(0, H, 0))
	for nm in ["zadni", "leva", "prava"]:
		pass
	B(h, "lista_z", Vector3(W, 0.1, 0.03), wood, Vector3(0, 0.05, -D / 2 + 0.06))
	B(h, "lista_l", Vector3(0.03, 0.1, D), wood, Vector3(-W / 2 + 0.06, 0.05, 0))
	B(h, "lista_p", Vector3(0.03, 0.1, D), wood, Vector3(W / 2 - 0.06, 0.05, 0))
	# pruhovaná tapeta
	for i in 14:
		B(h, "tapeta%d" % i, Vector3(0.06, H - 0.1, 0.01), Color("#7a8262"), Vector3(-W / 2 + 0.5 * i + 0.25, H / 2, -D / 2 + 0.056))
	# okno s noční bouřkou
	B(h, "okno_ram", Vector3(1.5, 1.2, 0.08), Color("#e8e4d8"), Vector3(-1.6, 1.5, -D / 2 + 0.06))
	B(h, "okno_noc", Vector3(1.36, 1.06, 0.06), Color("#141c34"), Vector3(-1.6, 1.5, -D / 2 + 0.08), Vector3.ZERO, 0.4)
	B(h, "okno_kriz_v", Vector3(0.05, 1.06, 0.08), Color("#e8e4d8"), Vector3(-1.6, 1.5, -D / 2 + 0.1))
	B(h, "okno_kriz_h", Vector3(1.36, 0.05, 0.08), Color("#e8e4d8"), Vector3(-1.6, 1.5, -D / 2 + 0.1))
	B(h, "zaves_l", Vector3(0.4, 1.6, 0.05), Color("#6a2a3a"), Vector3(-2.55, 1.4, -D / 2 + 0.14))
	B(h, "zaves_p", Vector3(0.4, 1.6, 0.05), Color("#6a2a3a"), Vector3(-0.65, 1.4, -D / 2 + 0.14))
	B(h, "garnyz", Vector3(2.2, 0.04, 0.04), Color("#3a2a1a"), Vector3(-1.6, 2.22, -D / 2 + 0.16))
	# obývák: televize CRT na skříňce, gauč, křeslo, stolek
	B(h, "tv_skrinka", Vector3(1.2, 0.5, 0.45), wood, Vector3(1.4, 0.25, -D / 2 + 0.3))
	B(h, "tv", Vector3(0.7, 0.55, 0.55), Color("#2a2a2c"), Vector3(1.4, 0.78, -D / 2 + 0.35))
	B(h, "tv_obrazovka", Vector3(0.56, 0.42, 0.02), Color("#4a7aa0"), Vector3(1.37, 0.8, -D / 2 + 0.63), Vector3.ZERO, 1.2)
	B(h, "tv_antena1", Vector3(0.02, 0.4, 0.02), Color("#aaaaaa"), Vector3(1.3, 1.2, -D / 2 + 0.35), Vector3(0, 0, 0.4))
	B(h, "tv_antena2", Vector3(0.02, 0.4, 0.02), Color("#aaaaaa"), Vector3(1.5, 1.2, -D / 2 + 0.35), Vector3(0, 0, -0.4))
	B(h, "video", Vector3(0.5, 0.09, 0.32), Color("#1a1a1c"), Vector3(1.4, 0.07 + 0.5 - 0.05, -D / 2 + 0.33))
	var sofa = Color("#5a4a3a")
	B(h, "gauc_sedak", Vector3(2.0, 0.42, 0.85), sofa, Vector3(-0.8, 0.21, 1.3))
	B(h, "gauc_operadlo", Vector3(2.0, 0.55, 0.22), sofa.darkened(0.1), Vector3(-0.8, 0.65, 1.66))
	B(h, "gauc_l", Vector3(0.22, 0.6, 0.85), sofa.darkened(0.15), Vector3(-1.9, 0.3, 1.3))
	B(h, "gauc_p", Vector3(0.22, 0.6, 0.85), sofa.darkened(0.15), Vector3(0.3, 0.3, 1.3))
	for i in 2:
		B(h, "polstar%d" % i, Vector3(0.9, 0.12, 0.7), sofa.lightened(0.1), Vector3(-1.3 + i, 0.47, 1.28))
	B(h, "kreslo", Vector3(0.85, 0.42, 0.8), Color("#4a5a3a"), Vector3(1.9, 0.21, 0.6))
	B(h, "kreslo_op", Vector3(0.22, 0.6, 0.8), Color("#3a4a2a"), Vector3(2.32, 0.6, 0.6))
	B(h, "stolek", Vector3(1.1, 0.06, 0.6), wood, Vector3(-0.8, 0.42, 0.3))
	for x in [-1.3, -0.3]:
		for z in [0.05, 0.55]:
			B(h, "stolek_noha", Vector3(0.05, 0.4, 0.05), wood.darkened(0.2), Vector3(x, 0.2, z))
	B(h, "plechovka1", Vector3(0.07, 0.12, 0.07), Color("#c0302a"), Vector3(-0.6, 0.51, 0.25))
	B(h, "plechovka2", Vector3(0.07, 0.12, 0.07), Color("#c0302a"), Vector3(-0.45, 0.51, 0.4), Vector3(PI / 2, 0, 0.4))
	B(h, "popelnik", Vector3(0.14, 0.03, 0.14), Color("#6a6a70"), Vector3(-1.1, 0.46, 0.3))
	B(h, "noviny", Vector3(0.4, 0.01, 0.3), Color("#d8d4c8"), Vector3(-0.9, 0.455, 0.35), Vector3(0, 0.2, 0))
	B(h, "noviny_titulek", Vector3(0.3, 0.012, 0.05), Color("#202020"), Vector3(-0.9, 0.46, 0.27), Vector3(0, 0.2, 0))
	# stojací lampa
	B(h, "lampa_noha", Vector3(0.04, 1.5, 0.04), Color("#2a2a2a"), Vector3(0.55, 0.75, 1.75))
	B(h, "lampa_stinidlo", Vector3(0.38, 0.3, 0.38), Color("#f0d8a0"), Vector3(0.55, 1.55, 1.75), Vector3.ZERO, 0.8)
	# kuchyňský kout vpravo
	B(h, "linka", Vector3(0.6, 0.9, 2.2), Color("#c8c0a8"), Vector3(W / 2 - 0.35, 0.45, -1.0))
	B(h, "linka_deska", Vector3(0.64, 0.04, 2.24), Color("#5a5a5a"), Vector3(W / 2 - 0.35, 0.92, -1.0))
	B(h, "lednice", Vector3(0.65, 1.7, 0.65), Color("#e8e8e0"), Vector3(W / 2 - 0.38, 0.85, 0.5))
	B(h, "lednice_klika", Vector3(0.03, 0.4, 0.04), Color("#888888"), Vector3(W / 2 - 0.7, 1.1, 0.75))
	B(h, "skrinky", Vector3(0.4, 0.7, 2.2), Color("#b8b098"), Vector3(W / 2 - 0.25, 1.85, -1.0))
	B(h, "stul", Vector3(1.0, 0.05, 0.8), wood, Vector3(2.2, 0.75, -1.3))
	for x in [1.75, 2.65]:
		for z in [-1.65, -0.95]:
			B(h, "stul_noha", Vector3(0.05, 0.73, 0.05), wood.darkened(0.2), Vector3(x, 0.37, z))
	for zz in [-1.9, -0.7]:
		B(h, "zidle_sedak", Vector3(0.42, 0.05, 0.42), wood, Vector3(2.2, 0.45, zz))
		B(h, "zidle_op", Vector3(0.42, 0.5, 0.05), wood, Vector3(2.2, 0.7, zz + (-0.2 if zz < -1 else 0.2)))
	B(h, "talir", Vector3(0.22, 0.015, 0.22), Color("#f0f0f0"), Vector3(2.1, 0.785, -1.4))
	B(h, "hrnek", Vector3(0.08, 0.1, 0.08), Color("#c84a2a"), Vector3(2.4, 0.83, -1.2))
	# chodba / dveře do Tomášova pokoje v levé zdi
	B(h, "dvere_ram", Vector3(0.12, 2.1, 1.0), Color("#e8e4d8"), Vector3(-W / 2 + 0.06, 1.05, -0.9))
	B(h, "dvere", Vector3(0.06, 2.0, 0.86), Color("#a07850"), Vector3(-W / 2 + 0.08, 1.0, -0.9))
	B(h, "dvere_klika", Vector3(0.06, 0.04, 0.12), Color("#d0b040"), Vector3(-W / 2 + 0.14, 1.0, -0.6))
	B(h, "cedulka_TOMAS", Vector3(0.02, 0.16, 0.42), Color("#3a8ad0"), Vector3(-W / 2 + 0.12, 1.55, -0.9), Vector3.ZERO, 0.3)
	B(h, "plakat", Vector3(0.02, 0.4, 0.3), Color("#e0a020"), Vector3(-W / 2 + 0.12, 1.15, -1.05))
	# věšák s pracovní bundou z herny Voxie's (D. tam ještě pracuje)
	B(h, "vesak", Vector3(0.05, 1.8, 0.05), Color("#3a2a1a"), Vector3(-W / 2 + 0.25, 0.9, 1.6))
	B(h, "bunda", Vector3(0.12, 0.7, 0.45), Color("#5a1a6a"), Vector3(-W / 2 + 0.3, 1.35, 1.6))
	B(h, "bunda_logo", Vector3(0.01, 0.12, 0.2), Color("#ffd040"), Vector3(-W / 2 + 0.365, 1.5, 1.6), Vector3.ZERO, 0.5)
	B(h, "klicky", Vector3(0.02, 0.08, 0.06), Color("#d0d0d0"), Vector3(-W / 2 + 0.07, 1.4, 1.9))
	# hodiny (00:40) a fotky na zdi
	B(h, "hodiny", Vector3(0.36, 0.36, 0.04), Color("#e8e0c8"), Vector3(0.2, 2.0, -D / 2 + 0.08))
	B(h, "hodiny_rucka1", Vector3(0.02, 0.13, 0.01), Color("#111111"), Vector3(0.2, 2.06, -D / 2 + 0.105))
	B(h, "hodiny_rucka2", Vector3(0.015, 0.16, 0.01), Color("#111111"), Vector3(0.15, 1.95, -D / 2 + 0.11), Vector3(0, 0, -0.7))
	B(h, "foto1", Vector3(0.3, 0.38, 0.03), Color("#3a2a1a"), Vector3(-0.2, 1.6, -D / 2 + 0.08))
	B(h, "foto1_in", Vector3(0.24, 0.32, 0.01), Color("#c0a070"), Vector3(-0.2, 1.6, -D / 2 + 0.1))
	B(h, "foto2_herna", Vector3(0.5, 0.32, 0.03), Color("#3a2a1a"), Vector3(0.4, 1.45, -D / 2 + 0.08))
	B(h, "foto2_in", Vector3(0.44, 0.26, 0.01), Color("#b04080"), Vector3(0.4, 1.45, -D / 2 + 0.1))
	B(h, "krabice_plys", Vector3(0.45, 0.35, 0.35), Color("#a08050"), Vector3(-2.9, 0.18, -2.3))
	B(h, "plys_voxie", Vector3(0.18, 0.22, 0.14), Color("#8a5a2a"), Vector3(-2.9, 0.44, -2.3))
	B(h, "plys_masle", Vector3(0.1, 0.04, 0.02), Color("#ff40c0"), Vector3(-2.9, 0.4, -2.22))
	return h

func export_glb(n: Node, path: String) -> void:
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print(path, " ", doc.write_to_filesystem(st, path))

func _init():
	var out = OS.get_cmdline_user_args()[0]
	var root = Node3D.new()
	get_root().add_child(root)
	var tom = P.person("Tomas_mlady_Kroupa", Color("#6a2a60"), Color("#2a2a34"), Color("#f0c8a0"), Color("#2e2620"), 1.55, false)
	var dman = P.person("D.", Color("#77777d"), Color("#26262a"), Color("#ecc4a0"), Color("#222226"), 1.82, false)
	for n in [tom.root, dman.root]:
		root.add_child(n)
		strip_lids(n)
	# Tomáš: dětská verze Kroupy z Remastered – brýle, stejný účes, fialový svetr s bílým límečkem
	var hd: Node3D = tom.parts.head
	var blk = Color("#151515")
	for sd in [-1, 1]:
		var cx = 0.08 * sd
		B(hd, "bryle_h", Vector3(0.1, 0.014, 0.012), blk, Vector3(cx, 0.285, 0.178))
		B(hd, "bryle_d", Vector3(0.1, 0.014, 0.012), blk, Vector3(cx, 0.195, 0.178))
		B(hd, "bryle_v1", Vector3(0.014, 0.1, 0.012), blk, Vector3(cx - 0.045, 0.24, 0.178))
		B(hd, "bryle_v2", Vector3(0.014, 0.1, 0.012), blk, Vector3(cx + 0.045, 0.24, 0.178))
		B(hd, "bryle_straz", Vector3(0.012, 0.014, 0.2), blk, Vector3(0.172 * sd, 0.27, 0.08))
		B(hd, "tvar", Vector3(0.05, 0.03, 0.01), Color("#f0a0a0"), Vector3(0.11 * sd, 0.15, 0.163))
		B(hd, "vlasy_bok", Vector3(0.02, 0.14, 0.2), Color("#2e2620"), Vector3(0.175 * sd, 0.33, -0.04))
	B(hd, "bryle_most", Vector3(0.04, 0.012, 0.012), blk, Vector3(0, 0.26, 0.178))
	B(hd, "vlasy_vrch", Vector3(0.37, 0.09, 0.3), Color("#2e2620"), Vector3(0, 0.44, -0.01))
	B(hd, "vlasy_ofina", Vector3(0.36, 0.06, 0.05), Color("#3a3028"), Vector3(0, 0.39, 0.15))
	var tb: Node3D = tom.parts.body
	B(tb, "limecek", Vector3(0.3, 0.05, 0.29), Color("#f4f4f0"), Vector3(0, 1.47, 0.0))
	B(tb, "limec_l", Vector3(0.08, 0.1, 0.02), Color("#f4f4f0"), Vector3(-0.06, 1.42, 0.145), Vector3(0, 0, 0.4))
	B(tb, "limec_p", Vector3(0.08, 0.1, 0.02), Color("#f4f4f0"), Vector3(0.06, 1.42, 0.145), Vector3(0, 0, -0.4))
	B(tb, "svetr_lem", Vector3(0.51, 0.06, 0.29), Color("#4a1a44"), Vector3(0, 0.89, 0))
	# dětské proporce: kratší nohy, užší tělo, větší hlava, tenisky
	for c in tb.get_children():
		if String(c.name).begins_with("leg") or c == tom.parts["leg-1"] or c == tom.parts["leg1"]:
			continue
		c.position.y -= 0.24
	for lg in [tom.parts["leg-1"], tom.parts["leg1"]]:
		lg.scale = Vector3(1.0, 0.72, 1.0)
		B(lg, "teniska", Vector3(0.2, 0.1, 0.28), Color("#f0f0f0"), Vector3(0, -0.82, 0.04))
		B(lg, "teniska_pruh", Vector3(0.205, 0.03, 0.2), Color("#d03030"), Vector3(0, -0.8, 0.02))
	hd.scale = Vector3.ONE * 1.3
	tb.scale.x *= 0.9
	for sd in ["arm-1", "arm1"]:
		B(tom.parts[sd], "manzeta", Vector3(0.15, 0.05, 0.17), Color("#f4f4f0"), Vector3(0, -0.58, 0))
	var hs = house()
	root.add_child(hs)
	await process_frame
	await process_frame
	export_glb(tom.root, out + "/kroupa_mlady_tomas.glb")
	export_glb(dman.root, out + "/D_1997.glb")
	export_glb(hs, out + "/dum_D_1997.glb")
	quit()
