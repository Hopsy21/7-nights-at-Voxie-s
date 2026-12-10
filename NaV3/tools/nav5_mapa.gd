extends SceneTree
## NaV5 – obří mapa továrny VoxieWorks (přes den stavíme Endo-Voxel Voxieho a Hollow Bunnyho, v noci hlídáme).
## Recepce, kanceláře, bezpečnostní kancelář, serverovna, montážní hala, kostymérna, zkušebna, Skladiště (stavba/ničení).
## godot --path NaV3 -s tools/nav5_mapa.gd  → ../postavy/nav5/mapa_voxieworks.glb + náhledy
var OUT := ""
var MATS := {}

func m(c: String, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var k = "%s_%s_%s_%s" % [c, rough, metal, emit]
	if MATS.has(k):
		return MATS[k]
	var x = StandardMaterial3D.new()
	x.albedo_color = Color(c)
	x.roughness = rough
	x.metallic = metal
	if emit > 0:
		x.emission_enabled = true
		x.emission = Color(c)
		x.emission_energy_multiplier = emit
	MATS[k] = x
	return x
func box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	p.add_child(mi)
	return mi
func cyl(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var c = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	mi.mesh = c
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	p.add_child(mi)
	return mi
func grp(p: Node3D, nm: String, pos := Vector3.ZERO) -> Node3D:
	var n = Node3D.new()
	n.name = nm
	n.position = pos
	p.add_child(n)
	return n
func lamp(p: Node3D, pos: Vector3, c := "#fff0d8", e := 1.2, r := 12.0) -> void:
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = Color(c)
	l.light_energy = e
	l.omni_range = r
	p.add_child(l)
	box(p, Vector3(1.2, 0.08, 0.3), pos + Vector3(0, 0.3, 0), m(c, 0.3, 0.0, 2.0))
func cedule(p: Node3D, txt: String, pos: Vector3, rot_y := 0.0, c := "#d080ff", size := 64) -> void:
	var l = Label3D.new()
	l.text = txt
	l.font = load("res://fonts/mono.ttf")
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = Color(c)
	l.position = pos
	l.rotation.y = rot_y
	p.add_child(l)

## stěna podél osy X (z konstantní) s otvory [střed_x, šířka]
func wall_x(p: Node3D, z: float, x1: float, x2: float, h: float, gaps := [], mat: Material = null) -> void:
	mat = mat if mat else m("#2a2a34", 0.85)
	var cuts = [x1]
	for g in gaps:
		cuts.append(g[0] - g[1] * 0.5)
		cuts.append(g[0] + g[1] * 0.5)
	cuts.append(x2)
	for i in range(0, cuts.size(), 2):
		var a = cuts[i]
		var b = cuts[i + 1]
		if b - a > 0.01:
			box(p, Vector3(b - a, h, 0.3), Vector3((a + b) * 0.5, h * 0.5, z), mat)
	for g in gaps:   # nadpraží
		box(p, Vector3(g[1], h - 2.6, 0.3), Vector3(g[0], 2.6 + (h - 2.6) * 0.5, z), mat)
func wall_z(p: Node3D, x: float, z1: float, z2: float, h: float, gaps := [], mat: Material = null) -> void:
	mat = mat if mat else m("#2a2a34", 0.85)
	var cuts = [z1]
	for g in gaps:
		cuts.append(g[0] - g[1] * 0.5)
		cuts.append(g[0] + g[1] * 0.5)
	cuts.append(z2)
	for i in range(0, cuts.size(), 2):
		var a = cuts[i]
		var b = cuts[i + 1]
		if b - a > 0.01:
			box(p, Vector3(0.3, h, b - a), Vector3(x, h * 0.5, (a + b) * 0.5), mat)
	for g in gaps:
		box(p, Vector3(0.3, h - 2.6, g[1]), Vector3(x, 2.6 + (h - 2.6) * 0.5, g[0]), mat)
func floor_(p: Node3D, x1: float, z1: float, x2: float, z2: float, mat: Material) -> void:
	box(p, Vector3(x2 - x1, 0.1, z2 - z1), Vector3((x1 + x2) * 0.5, -0.05, (z1 + z2) * 0.5), mat)
func roof(p: Node3D, x1: float, z1: float, x2: float, z2: float, h: float) -> void:
	box(p, Vector3(x2 - x1, 0.3, z2 - z1), Vector3((x1 + x2) * 0.5, h + 0.15, (z1 + z2) * 0.5), m("#18181e"))
func desk(p: Node3D, pos: Vector3, ry := 0.0, monitors := 1) -> void:
	var d = grp(p, "stul", pos)
	d.rotation.y = ry
	box(d, Vector3(1.6, 0.06, 0.8), Vector3(0, 0.75, 0), m("#4a3a2a", 0.7))
	for sx in [-1, 1]:
		box(d, Vector3(0.06, 0.75, 0.7), Vector3(0.75 * sx, 0.37, 0), m("#3a2a1e", 0.7))
	for i in monitors:
		var x = (i - (monitors - 1) * 0.5) * 0.5
		box(d, Vector3(0.45, 0.3, 0.04), Vector3(x, 1.0, -0.2), m("#111114", 0.3, 0.5))
		box(d, Vector3(0.4, 0.25, 0.01), Vector3(x, 1.0, -0.175), m(["#40c0ff", "#40ff80", "#b040ff"][i % 3], 0.3, 0.0, 1.5))
	box(d, Vector3(0.5, 0.45, 0.5), Vector3(0, 0.45, 0.7), m("#202028", 0.6))
func shelf(p: Node3D, pos: Vector3, length: float, h: float, ry := 0.0) -> Node3D:
	var s = grp(p, "regal", pos)
	s.rotation.y = ry
	var st = m("#c06020", 0.6, 0.6)
	var bl = m("#2050a0", 0.6, 0.6)
	var n = int(length / 2.7)
	for i in n + 1:
		for z in [-0.5, 0.5]:
			box(s, Vector3(0.1, h, 0.1), Vector3(-length * 0.5 + i * length / n, h * 0.5, z), bl)
	for lv in int(h / 1.8) + 1:
		box(s, Vector3(length, 0.1, 1.1), Vector3(0, 0.2 + lv * 1.8, 0), st)
		for i in n * 2:
			if randf() < 0.75:
				var x = -length * 0.5 + 0.7 + i * length / (n * 2)
				var k = randi() % 4
				if k == 0:   # hlava animatronika
					box(s, Vector3(0.55, 0.5, 0.55), Vector3(x, 0.5 + lv * 1.8, 0), m(["#7a4a24", "#e0b838", "#3a3a42"][randi() % 3], 0.5))
					box(s, Vector3(0.1, 0.1, 0.02), Vector3(x - 0.12, 0.55 + lv * 1.8, 0.28), m("#f4f4f0"))
					box(s, Vector3(0.1, 0.1, 0.02), Vector3(x + 0.12, 0.55 + lv * 1.8, 0.28), m("#f4f4f0"))
				elif k == 1:   # kartony
					box(s, Vector3(0.8, 0.6, 0.8), Vector3(x, 0.55 + lv * 1.8, 0), m("#8a6a40"))
				elif k == 2:   # bedna s díly
					box(s, Vector3(0.9, 0.4, 0.7), Vector3(x, 0.45 + lv * 1.8, 0), m("#3a5a3a", 0.6))
					for j in 3:
						cyl(s, 0.03, 0.5, Vector3(x - 0.2 + j * 0.2, 0.75 + lv * 1.8, 0), m("#8c8e96", 0.35, 0.9), Vector3(0.3, 0, 0.4))
				else:
					box(s, Vector3(0.7, 0.7, 0.7), Vector3(x, 0.6 + lv * 1.8, 0), m("#5a5a62", 0.5, 0.5))
	return s
## stojan s endoskeletonem (zjednodušený, z dálky čitelný)
func endo_stand(p: Node3D, pos: Vector3, kind := 0, stage := 0) -> void:
	var g = grp(p, "endo_stojan", pos)
	var st = m("#3a3a40", 0.5, 0.8)
	var steel = m("#8c8e96", 0.35, 0.9) if kind == 0 else m("#9a8a5a", 0.5, 0.75)
	box(g, Vector3(0.9, 0.06, 0.9), Vector3(0, 0.03, 0), st)
	box(g, Vector3(0.08, 2.1, 0.08), Vector3(0, 1.05, -0.4), st)
	for s in [-1, 1]:
		box(g, Vector3(0.06, 0.8, 0.06), Vector3(0.15 * s, 0.45, 0), steel)
		box(g, Vector3(0.05, 0.7, 0.05), Vector3(0.45 * s, 1.15, 0), steel)
	box(g, Vector3(0.7, 0.75, 0.25), Vector3(0, 1.22, 0), steel if stage == 0 else m("#7a4a24" if kind == 0 else "#e0b838", 0.3))
	box(g, Vector3(0.15, 0.15, 0.03), Vector3(0, 1.25, 0.14), m("#b040ff", 0.3, 0.0, 3.0))
	box(g, Vector3(0.5, 0.45, 0.45), Vector3(0, 1.9, 0), steel if stage < 2 else m("#7a4a24" if kind == 0 else "#e0b838", 0.3))
	for s in [-1, 1]:
		box(g, Vector3(0.12, 0.12, 0.04), Vector3(0.12 * s, 1.95, 0.23), m("#f4f4f0", 0.3, 0.0, 0.6))
	if kind == 1:
		for s in [-1, 1]:
			box(g, Vector3(0.05, 0.6, 0.05), Vector3(0.15 * s, 2.4, 0), steel)
	else:
		for s in [-1, 1]:
			box(g, Vector3(0.18, 0.18, 0.05), Vector3(0.25 * s, 2.2, 0), steel)
func robot_arm(p: Node3D, pos: Vector3, ry := 0.0) -> void:
	var g = grp(p, "robot_rameno", pos)
	g.rotation.y = ry
	var y = m("#e0a020", 0.5, 0.4)
	cyl(g, 0.35, 0.4, Vector3(0, 0.2, 0), m("#2a2a30", 0.5, 0.7))
	box(g, Vector3(0.3, 1.6, 0.3), Vector3(0, 1.1, 0), y, Vector3(0, 0, 0.3))
	box(g, Vector3(0.25, 1.3, 0.25), Vector3(-0.6, 2.1, 0), y, Vector3(0, 0, -1.1))
	box(g, Vector3(0.2, 0.3, 0.2), Vector3(-1.2, 1.9, 0), m("#3a3a40", 0.4, 0.8))
func conveyor(p: Node3D, pos: Vector3, length: float) -> void:
	var g = grp(p, "pas", pos)
	box(g, Vector3(1.4, 0.15, length), Vector3(0, 0.9, 0), m("#151518", 0.6))
	for s in [-1, 1]:
		box(g, Vector3(0.1, 0.25, length), Vector3(0.75 * s, 0.9, 0), m("#e0c020", 0.5, 0.3))
	for i in int(length / 2):
		box(g, Vector3(1.2, 0.85, 0.12), Vector3(0, 0.42, -length * 0.5 + 1 + i * 2), m("#3a3a40", 0.5, 0.7))
	for i in int(length / 3):   # díly na pásu
		if randf() < 0.7:
			box(g, Vector3(0.5, 0.35, 0.5), Vector3(randf_range(-0.3, 0.3), 1.15, -length * 0.5 + 1.5 + i * 3), m(["#8c8e96", "#7a4a24", "#e0b838", "#9a8a5a"][randi() % 4], 0.4, 0.5))
func crate_pile(p: Node3D, pos: Vector3, n: int) -> void:
	for i in n:
		var s = randf_range(0.6, 1.2)
		box(p, Vector3(s, s, s), pos + Vector3(randf_range(-1.5, 1.5), s * 0.5 + (i / 4) * 0.9, randf_range(-1.5, 1.5)), m(["#8a6a40", "#6a5030", "#3a5a3a"][i % 3]), Vector3(0, randf(), 0))
func scrap_pile(p: Node3D, pos: Vector3, r: float) -> void:
	for i in int(r * 22):
		var a = randf() * TAU
		var d = randf() * r
		var hgt = (1.0 - d / r) * r * 0.6
		box(p, Vector3(randf_range(0.2, 0.7), randf_range(0.1, 0.4), randf_range(0.2, 0.7)), pos + Vector3(cos(a) * d, randf() * hgt, sin(a) * d), m(["#5a3a20", "#3a3a40", "#7a4a24", "#e0b838", "#8c8e96", "#2a2a30"][randi() % 6], 0.7, 0.5), Vector3(randf() * 3, randf() * 3, randf() * 3))

func build() -> Node3D:
	seed(2025)
	var W = Node3D.new()
	W.name = "VoxieWorks"
	var roofs = grp(W, "strechy")
	var tile = m("#3a3a44", 0.6, 0.2)
	var conc = m("#4a4a50", 0.9)
	var carpet = m("#3a2050", 0.95)
	# ---------------- venku: parkoviště a plot
	floor_(W, -60, -45, 60, 50, m("#1e2420", 1.0))
	floor_(W, -40, 30, 20, 46, m("#2a2a2e", 0.95))
	for i in 12:
		box(W, Vector3(0.15, 0.01, 5), Vector3(-36 + i * 4.5, 0.01, 40), m("#e0e0e0"))
	cedule(W, "VOXIEWORKS", Vector3(-25, 9.5, 30.2), 0.0, "#d080ff", 220)
	box(W, Vector3(24, 3.0, 0.3), Vector3(-25, 9.5, 30.0), m("#0a0a0e"))
	# =============== ZÁPADNÍ KŘÍDLO (x -40..-10, výška 4) ===============
	var west = grp(W, "zapadni_kridlo")
	floor_(west, -40, -30, -10, 30, tile)
	wall_x(west, 30, -40, -10, 4, [[-25, 3.0]])                  # hlavní vchod
	wall_x(west, -30, -40, -10, 4)
	wall_z(west, -40, -30, 30, 4)
	roof(roofs, -40, -30, -10, 30, 4)
	# --- Recepce (z 15..30)
	var rec = grp(west, "recepce")
	floor_(rec, -39.8, 15, -10.2, 29.8, carpet)
	wall_x(west, 15, -40, -10, 4, [[-25, 2.4], [-14, 2.0]])
	box(rec, Vector3(5, 1.1, 1.0), Vector3(-25, 0.55, 20), m("#d0c8b8", 0.5))
	box(rec, Vector3(5.2, 0.08, 1.2), Vector3(-25, 1.12, 20), m("#b040ff", 0.3, 0.0, 1.0))
	cedule(rec, "VOXIEWORKS – STAVÍME ZÁBAVU", Vector3(-25, 3.0, 15.2), 0.0, "#d080ff", 70)
	for i in 4:
		box(rec, Vector3(2.4, 0.5, 0.7), Vector3(-37 + i * 0.0, 0.25, 18 + i * 3), m("#5a1a4a", 0.8))
	for i in 3:   # plakáty nových animatroniků
		box(rec, Vector3(1.2, 1.7, 0.05), Vector3(-15 + i * 0.0, 2.0, 16 + i * 4) + Vector3(4.8, 0, 0), m(["#7a4a24", "#e0b838", "#b040ff"][i], 0.6))
	box(rec, Vector3(1.8, 2.6, 0.4), Vector3(-34, 1.3, 15.4), m("#202028", 0.5, 0.5))   # automat
	box(rec, Vector3(1.4, 1.6, 0.05), Vector3(-34, 1.6, 15.62), m("#40c0ff", 0.3, 0.0, 1.0))
	lamp(rec, Vector3(-25, 3.6, 22), "#fff0d8", 1.4)
	lamp(rec, Vector3(-34, 3.6, 24), "#fff0d8", 1.0)
	# --- Kanceláře (z 0..15)
	var off = grp(west, "kancelare")
	wall_x(west, 0, -40, -10, 4, [[-25, 2.0], [-14, 2.0]])
	wall_z(west, -25, 0, 15, 4, [[7.5, 1.6]])
	for i in 3:
		for j in 2:
			desk(off, Vector3(-37 + i * 4.0, 0, 4 + j * 5), 0.0, 2)
	desk(off, Vector3(-17, 0, 9), PI, 3)       # kancelář vedoucího (Kroupa)
	cedule(off, "KANCELÁŘ – T. KROUPA", Vector3(-17.5, 3.0, 14.8), PI, "#ffd080", 50)
	box(off, Vector3(3, 2.0, 0.5), Vector3(-12, 1.0, 1), m("#3a3a42", 0.6, 0.4))     # skříně se spisy
	lamp(off, Vector3(-33, 3.6, 7.5))
	lamp(off, Vector3(-17, 3.6, 7.5), "#ffe0b0", 1.0)
	# --- Bezpečnostní kancelář (z -14..0) – noční hlídání
	var sec = grp(west, "bezpecnostni_kancelar")
	wall_x(west, -14, -40, -10, 4, [[-25, 2.0]])
	wall_z(west, -20, -14, 0, 4, [[-7, 2.2]])
	box(sec, Vector3(5.5, 0.9, 1.2), Vector3(-15, 0.45, -11.5), m("#3a3a42", 0.6, 0.3))
	for i in 6:
		box(sec, Vector3(0.8, 0.6, 0.1), Vector3(-17.4 + i * 0.95, 1.5 + (i % 2) * 0.65, -12.6), m("#111114", 0.3, 0.5))
		box(sec, Vector3(0.7, 0.5, 0.02), Vector3(-17.4 + i * 0.95, 1.5 + (i % 2) * 0.65, -12.54), m("#40ff80" if i != 3 else "#ff2030", 0.3, 0.0, 1.4))
	box(sec, Vector3(0.6, 0.5, 0.6), Vector3(-15, 0.45, -9.8), m("#202028", 0.6))      # židle hlídače
	for d in [[-20, -7.0], [-10, -7.0]]:   # těžké bezpečnostní dveře (vrata)
		box(sec, Vector3(0.15, 2.5, 2.1), Vector3(d[0] + (0.25 if d[0] < -15 else -0.25), 3.85, d[1]), m("#5a5a62", 0.4, 0.8))
		box(sec, Vector3(0.1, 0.3, 0.3), Vector3(d[0] + (0.4 if d[0] < -15 else -0.4), 1.3, d[1] - 1.4), m("#ff2030", 0.3, 0.0, 2.0))
	cedule(sec, "OCHRANKA", Vector3(-15, 3.2, -0.2), PI, "#40ff80", 60)
	var sl = SpotLight3D.new()
	sl.position = Vector3(-15, 3.8, -9)
	sl.rotation.x = -PI / 2
	sl.light_energy = 2.5
	sl.spot_angle = 50
	sec.add_child(sl)
	# --- Serverovna (z -30..-14) – zdroj viru
	var srv = grp(west, "serverovna")
	floor_(srv, -39.8, -29.8, -20.2, -14.2, m("#1a1a22", 0.5, 0.3))
	wall_z(west, -20, -30, -14, 4, [[-22, 2.0]])
	# --- Šatna a dílna údržby (x -20..-10, z -30..-14) – dřív uzavřená prázdná místnost
	var sat = grp(west, "satna")
	floor_(sat, -19.8, -29.8, -10.2, -14.2, tile)
	for i in 8:
		box(sat, Vector3(0.9, 2.1, 0.6), Vector3(-19 + i * 1.0, 1.05, -29.4), m(["#3a5a7a", "#34506e"][i % 2], 0.5, 0.6))
		box(sat, Vector3(0.5, 0.06, 0.02), Vector3(-19 + i * 1.0, 1.8, -29.09), m("#101014"))
	box(sat, Vector3(4, 0.45, 0.4), Vector3(-15, 0.25, -26.5), m("#6a4a2a", 0.8))
	box(sat, Vector3(3, 0.9, 1.0), Vector3(-11, 0.45, -18), m("#4a4a52", 0.6, 0.5))   # ponk
	box(sat, Vector3(2.6, 1.4, 0.05), Vector3(-10.25, 1.8, -18), m("#2a2a30", 0.8), Vector3(0, PI / 2, 0))
	cedule(sat, "ŠATNA / ÚDRŽBA", Vector3(-19.75, 3.0, -22), PI / 2, "#ffd080", 44)
	lamp(sat, Vector3(-15, 3.6, -22), "#fff0d8", 1.2)
	for r in 4:
		for i in 7:
			var x = -38 + i * 2.4
			box(srv, Vector3(1.0, 2.4, 1.0), Vector3(x, 1.2, -27 + r * 3.2), m("#141418", 0.4, 0.6))
			for k in 6:
				box(srv, Vector3(0.06, 0.04, 0.02), Vector3(x - 0.3 + (k % 3) * 0.15, 0.5 + k * 0.3, -26.48 + r * 3.2), m(["#40ff80", "#b040ff", "#ff2030"][(i + k + r) % 3], 0.3, 0.0, 4.0))
	box(srv, Vector3(2.0, 3.2, 2.0), Vector3(-23, 1.6, -18), m("#0c0a10", 0.3, 0.7))      # jádro systému VoxieWorks
	box(srv, Vector3(1.4, 1.4, 0.05), Vector3(-23, 2.2, -16.97), m("#b040ff", 0.3, 0.0, 4.0))
	cedule(srv, "V.W. CORE", Vector3(-23, 3.5, -16.95), 0.0, "#ff60ff", 50)
	lamp(srv, Vector3(-30, 3.6, -22), "#b060ff", 1.6)
	lamp(srv, Vector3(-23, 3.6, -18), "#40ff90", 1.2)
	# chodba západ ↔ hala
	floor_(west, -20, -14, -10, 0, tile)
	# --- Chodba (x -40..-20, z -14..0) – dřív úplně prázdná
	var ch = grp(west, "chodba")
	for i in 6:
		box(ch, Vector3(0.6, 2.0, 2.6), Vector3(-39.6, 1.0, -12 + i * 2.0), m("#4a4a54", 0.5, 0.5))   # kartotéky
	for i in 3:
		box(ch, Vector3(1.4, 1.0, 0.04), Vector3(-34 + i * 4.5, 2.0, -0.06), m(["#e0b838", "#b040ff", "#7a4a24"][i], 0.6), Vector3(0, PI, 0))
	box(ch, Vector3(1.2, 1.9, 0.8), Vector3(-22, 0.95, -1.0), m("#202028", 0.5, 0.5))   # automat na kávu
	box(ch, Vector3(0.8, 0.6, 0.04), Vector3(-22, 1.4, -1.42), m("#ff8030", 0.3, 0.0, 1.2))
	cedule(ch, "CHODBA B – OCHRANKA >", Vector3(-30, 3.0, -0.2), PI, "#40ff80", 44)
	for x in [-36, -28, -22]:
		lamp(ch, Vector3(x, 3.6, -7), "#fff0d8", 1.1, 10.0)
	lamp(off, Vector3(-37, 3.6, 12), "#fff0d8", 0.9)
	lamp(rec, Vector3(-15, 3.6, 22), "#fff0d8", 1.0)
	lamp(sec, Vector3(-15, 3.6, -3), "#ffe0b0", 0.8, 8.0)
	# =============== MONTÁŽNÍ HALA (x -10..22, výška 10) ===============
	var hall = grp(W, "montazni_hala")
	floor_(hall, -10, -30, 22, 30, conc)
	wall_z(hall, -10, -30, 30, 10, [[-7, 2.2], [7.5, 2.0], [22, 2.0]], m("#2e2e38", 0.85))
	wall_x(hall, 30, -10, 22, 10, [[6, 4.0]])
	wall_x(hall, -30, -10, 22, 10)
	roof(roofs, -10, -30, 22, 30, 10)
	# stěna hala ↔ skladiště s velkými vraty (dřív tu stěna chyběla a jediná cesta vedla přes kostymérnu)
	wall_z(hall, 22, -30, 30, 10, [[-12, 4.0], [2, 6.0]], m("#2e2e38", 0.85))
	for gz in [2.0, -12.0]:
		var gw = 6.0 if gz == 2.0 else 4.0
		box(hall, Vector3(0.4, 0.3, gw + 0.6), Vector3(22, 2.75, gz), m("#e8b820", 0.5, 0.3))
		box(hall, Vector3(0.4, 2.6, 0.3), Vector3(22, 1.3, gz - gw * 0.5 - 0.15), m("#e8b820", 0.5, 0.3))
		box(hall, Vector3(0.4, 2.6, 0.3), Vector3(22, 1.3, gz + gw * 0.5 + 0.15), m("#e8b820", 0.5, 0.3))
		box(hall, Vector3(0.05, 0.3, 1.0), Vector3(21.75, 3.4, gz), m("#ff9020", 0.3, 0.0, 3.0))
	cedule(hall, "SKLADIŠTĚ >", Vector3(21.8, 3.8, 2), -PI / 2, "#ffd040", 60)
	cedule(hall, "MONTÁŽNÍ HALA", Vector3(6, 8.5, -29.8), 0.0, "#ffd040", 120)
	# žluté pruhy, dvě linky
	for x in [-1.5, 13.5]:
		box(hall, Vector3(0.2, 0.012, 56), Vector3(x - 2.0, 0.006, 0), m("#e0c020", 0.7))
		box(hall, Vector3(0.2, 0.012, 56), Vector3(x + 2.0, 0.006, 0), m("#e0c020", 0.7))
		conveyor(hall, Vector3(x, 0, -2), 30)     # kratší pás – průchody na obou koncích
		for i in 4:
			robot_arm(hall, Vector3(x - 2.6, 0, -14 + i * 8), 0.0)
			robot_arm(hall, Vector3(x + 2.6, 0, -11 + i * 8), PI)
	cedule(hall, "LINKA A – VOXIE", Vector3(-1.5, 5.0, 21), 0.0, "#ffb060", 70)
	cedule(hall, "LINKA B – HOLLOW BUNNY", Vector3(13.5, 5.0, 21), 0.0, "#ffe070", 70)
	# stavební stanoviště: dva rozestavění Endo-Voxeli uprostřed (denní úkol)
	var bay = grp(hall, "stavebni_misto")
	box(bay, Vector3(6, 0.15, 6), Vector3(6, 0.07, 6), m("#3a3a44", 0.5, 0.6))
	endo_stand(bay, Vector3(4.6, 0.15, 6), 0, 1)
	endo_stand(bay, Vector3(7.4, 0.15, 6), 1, 0)
	for i in 4:
		box(bay, Vector3(1.6, 0.85, 0.8), Vector3(3 + i * 2, 0.42, 9.6), m("#5a5a62", 0.5, 0.6))
		box(bay, Vector3(0.3, 0.2, 0.3), Vector3(3 + i * 2, 0.95, 9.6), m(["#7a4a24", "#e0b838", "#8c8e96"][i % 3], 0.4, 0.4))
	cedule(bay, "PROJEKT ENDO-VOXEL", Vector3(6, 3.3, 3.0), 0.0, "#b040ff", 60)
	# řada endoskeletonů na stojanech podél stěny
	for i in 10:
		endo_stand(hall, Vector3(-8.5, 0, -26 + i * 2.2), i % 2, 0)
	# jeřábová dráha s visícími endoskeletony
	for z in [-20.0, 0.0, 20.0]:
		box(hall, Vector3(32, 0.4, 0.4), Vector3(6, 9.0, z), m("#e0a020", 0.5, 0.4))
	for i in 8:
		var x = -6.0 + i * 3.8
		cyl(hall, 0.02, 3.0, Vector3(x, 7.5, 0), m("#202024", 0.5, 0.8))
		box(hall, Vector3(0.6, 1.5, 0.3), Vector3(x, 5.5, 0), m("#8c8e96", 0.35, 0.9))
		box(hall, Vector3(0.45, 0.4, 0.4), Vector3(x, 6.5, 0), m("#8c8e96", 0.35, 0.9))
	# kostymérna (v rohu haly, stěny jen 4 m)
	var cos_ = grp(hall, "kostymerna")
	wall_x(cos_, 20, 14, 22, 4, [[16, 2.0]])
	wall_z(cos_, 14, 20, 30, 4)
	for i in 6:
		box(cos_, Vector3(0.05, 0.05, 1.4), Vector3(15 + i * 1.1, 2.4, 25), m("#8c8e96", 0.3, 0.9))
		box(cos_, Vector3(0.7, 1.4, 0.35), Vector3(15 + i * 1.1, 1.6, 25), m(["#7a4a24", "#e0b838"][i % 2], 0.6))
		box(cos_, Vector3(0.55, 0.5, 0.5), Vector3(15 + i * 1.1, 2.75, 25), m(["#7a4a24", "#e0b838"][i % 2], 0.6))
	cedule(cos_, "KOSTYMÉRNA", Vector3(18, 3.2, 19.8), PI, "#ffd080", 50)
	lamp(cos_, Vector3(18, 3.6, 25), "#ffe0b0", 1.0)
	# zkušebna: malé pódium pro testování hotových animatroniků
	var tst = grp(hall, "zkusebna")
	wall_x(tst, -20, 14, 22, 4, [[16, 2.0]])
	wall_z(tst, 14, -30, -20, 4)
	box(tst, Vector3(7, 0.5, 3), Vector3(18, 0.25, -28), m("#3a1a30", 0.7))
	box(tst, Vector3(7, 3.5, 0.1), Vector3(18, 2.25, -29.6), m("#6a1020", 0.9))
	cedule(tst, "ZKUŠEBNA", Vector3(18, 3.2, -19.8), PI, "#ff8080", 50)
	lamp(tst, Vector3(18, 3.6, -26), "#ffd0e0", 1.2)
	for i in 6:
		for j in 2:
			lamp(hall, Vector3(-4 + i * 4.5, 9.4, -15 + j * 30), "#f0f4ff", 1.6, 18)
	# =============== SKLADIŠTĚ (x 22..60, výška 12) ===============
	var sk = grp(W, "skladiste")
	floor_(sk, 22, -40, 60, 30, m("#3e3e42", 0.95))
	wall_z(sk, 60, -40, 30, 12, [], m("#3a3a40", 0.7, 0.4))
	wall_x(sk, 30, 22, 60, 12, [[50, 6.0]], m("#3a3a40", 0.7, 0.4))   # nakládací rampa
	wall_x(sk, -40, 22, 60, 12, [], m("#3a3a40", 0.7, 0.4))
	wall_z(sk, 22, -40, -30, 12, [], m("#3a3a40", 0.7, 0.4))
	roof(roofs, 22, -40, 60, 30, 12)
	cedule(sk, "SKLADIŠTĚ", Vector3(41, 10, -39.8), 0.0, "#ffd040", 160)
	# vysoké regály
	for r in 5:
		shelf(sk, Vector3(34, 0, -34 + r * 5.0), 20, 7.2)
	# zóna stavby (kontejnery s díly) a zóna ničení (lis, šrot)
	cedule(sk, "ZÓNA STAVBY", Vector3(30, 5, -10), PI / 2, "#40ff80", 80)
	for i in 6:
		var c = grp(sk, "kontejner", Vector3(26 + (i % 3) * 3.2, 0, -6 + (i / 3) * 4.5))
		box(c, Vector3(2.6, 1.2, 2.0), Vector3(0, 0.6, 0), m(["#2050a0", "#c06020", "#3a5a3a"][i % 3], 0.6, 0.5))
		scrap_pile(c, Vector3(0, 1.0, 0), 0.8)
	cedule(sk, "ZÓNA NIČENÍ", Vector3(50, 6, -4), -PI / 2, "#ff4040", 90)
	var lis = grp(sk, "hydraulicky_lis", Vector3(52, 0, 4))
	box(lis, Vector3(5, 0.8, 4), Vector3(0, 0.4, 0), m("#2a2a30", 0.5, 0.7))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(lis, Vector3(0.5, 7, 0.5), Vector3(2.2 * sx, 3.5, 1.7 * sz), m("#e0a020", 0.5, 0.4))
	box(lis, Vector3(5, 1.2, 4), Vector3(0, 5.2, 0), m("#3a3a40", 0.4, 0.8))
	box(lis, Vector3(5.2, 0.6, 4.2), Vector3(0, 7.2, 0), m("#e0a020", 0.5, 0.4))
	box(lis, Vector3(1.2, 0.5, 1.0), Vector3(0, 1.05, 0), m("#7a4a24", 0.7))     # rozmačkaná hlava
	for i in 12:
		box(lis, Vector3(0.6, 0.2, 0.05), Vector3(-2.4 + (i % 6) * 0.95, 0.85, 2.05 * (1 if i < 6 else -1)), m("#e0c020" if i % 2 else "#101010", 0.6))
	scrap_pile(sk, Vector3(46, 0, 14), 4.0)
	scrap_pile(sk, Vector3(54, 0, 18), 3.0)
	scrap_pile(sk, Vector3(40, 0, 22), 3.5)
	# pec na tavení kovu
	var pec = grp(sk, "pec", Vector3(56, 0, -10))
	box(pec, Vector3(3.2, 4, 3.2), Vector3(0, 2, 0), m("#3a2a24", 0.9, 0.2))
	box(pec, Vector3(1.6, 1.4, 0.1), Vector3(-1.62, 1.2, 0), m("#ff6020", 0.3, 0.0, 4.0), Vector3(0, PI / 2, 0))
	cyl(pec, 0.6, 6, Vector3(0, 7, 0), m("#2a2a2e", 0.8, 0.3))
	var fire = OmniLight3D.new()
	fire.position = Vector3(-2.5, 1.5, 0)
	fire.light_color = Color("#ff7020")
	fire.light_energy = 2.5
	fire.omni_range = 9
	pec.add_child(fire)
	# klece s vadnými animatroniky
	for i in 3:
		var cg = grp(sk, "klec", Vector3(27 + i * 4, 0, 12))
		for k in 7:
			box(cg, Vector3(0.06, 2.6, 0.06), Vector3(-1.2 + k * 0.4, 1.3, 1.2), m("#5a5a62", 0.4, 0.8))
			box(cg, Vector3(0.06, 2.6, 0.06), Vector3(-1.2 + k * 0.4, 1.3, -1.2), m("#5a5a62", 0.4, 0.8))
			box(cg, Vector3(0.06, 2.6, 0.06), Vector3(1.2, 1.3, -1.2 + k * 0.4), m("#5a5a62", 0.4, 0.8))
			box(cg, Vector3(0.06, 2.6, 0.06), Vector3(-1.2, 1.3, -1.2 + k * 0.4), m("#5a5a62", 0.4, 0.8))
		box(cg, Vector3(2.5, 0.08, 2.5), Vector3(0, 2.6, 0), m("#5a5a62", 0.4, 0.8))
		endo_stand(cg, Vector3(0, 0, 0), i % 2, 0)
	cedule(sk, "VADNÉ KUSY – NEOTVÍRAT", Vector3(31, 3.2, 10.5), 0.0, "#ff4040", 50)
	# vysokozdvižný vozík
	var fork = grp(sk, "vysokozdvizny_vozik", Vector3(40, 0, 6))
	box(fork, Vector3(1.3, 1.0, 2.2), Vector3(0, 0.7, 0), m("#e0a020", 0.5, 0.3))
	box(fork, Vector3(1.2, 1.2, 0.08), Vector3(0, 1.8, -0.2), m("#202024"))
	box(fork, Vector3(0.1, 3, 0.1), Vector3(-0.5, 1.5, 1.2), m("#202024"))
	box(fork, Vector3(0.1, 3, 0.1), Vector3(0.5, 1.5, 1.2), m("#202024"))
	for sx in [-1, 1]:
		box(fork, Vector3(0.12, 0.06, 1.2), Vector3(0.3 * sx, 0.2, 1.8), m("#202024"))
		for sz in [-1, 1]:
			cyl(fork, 0.3, 0.25, Vector3(0.65 * sx, 0.3, 0.7 * sz), m("#101010"), Vector3(0, 0, PI / 2))
	crate_pile(sk, Vector3(30, 0, 24), 14)
	crate_pile(sk, Vector3(56, 0, 26), 10)
	for i in 4:
		for j in 3:
			lamp(sk, Vector3(28 + i * 9, 11.4, -30 + j * 22), "#e8f0ff", 1.5, 20)
	lamp(sk, Vector3(52, 8, 4), "#ff4040", 1.5, 10)
	# ---------------- VENKU: fasáda, vjezd, plot, kamiony
	var ven = grp(W, "venku")
	var glass = m("#203048", 0.15, 0.6, 0.35)
	for i in 10:   # okna západního křídla
		box(ven, Vector3(1.8, 1.2, 0.08), Vector3(-38 + i * 3.0, 2.2, 30.2), glass)
		box(ven, Vector3(2.0, 0.1, 0.2), Vector3(-38 + i * 3.0, 1.55, 30.25), m("#8c8e96", 0.4, 0.8))
	for i in 8:    # pás oken haly
		box(ven, Vector3(3.0, 1.0, 0.08), Vector3(-8 + i * 4.0, 7.5, 30.2), glass)
	box(ven, Vector3(8, 0.3, 4), Vector3(-25, 3.4, 32), m("#2b2e33", 0.5, 0.6))     # stříška nad vchodem
	for sx in [-1, 1]:
		cyl(ven, 0.12, 3.4, Vector3(-25 + 3.6 * sx, 1.7, 33.7), m("#8c8e96", 0.4, 0.8))
	box(ven, Vector3(8, 0.08, 0.1), Vector3(-25, 3.2, 34.0), m("#e8b820", 0.4, 0.0, 1.5))
	box(ven, Vector3(5, 0.05, 2.5), Vector3(-25, 0.03, 31.6), m("#1a1a1e", 0.9))    # rohožka
	for i in 26:   # žluto-černý pruh po fasádě
		box(ven, Vector3(1.0, 0.25, 0.06), Vector3(-39.5 + i * 2.4, 0.4, 30.2), m("#e8b820" if i % 2 == 0 else "#101010", 0.6))
	# plot kolem pozemku
	for i in 30:
		cyl(ven, 0.05, 2.2, Vector3(-58 + i * 4.0, 1.1, 49.5), m("#5a5a62", 0.4, 0.8))
	box(ven, Vector3(118, 1.8, 0.04), Vector3(1, 1.1, 49.5), m("#3a3a40", 0.6, 0.7, 0.0))
	for i in 22:
		cyl(ven, 0.05, 2.2, Vector3(-59.5, 1.1, -44 + i * 4.3), m("#5a5a62", 0.4, 0.8))
	box(ven, Vector3(0.04, 1.8, 94), Vector3(-59.5, 1.1, 3), m("#3a3a40", 0.6, 0.7))
	# závora a vrátnice
	box(ven, Vector3(2.4, 2.8, 2.4), Vector3(-48, 1.4, 44), m("#d0c8b8", 0.6))
	box(ven, Vector3(2.0, 0.9, 0.08), Vector3(-48, 1.9, 45.22), glass)
	box(ven, Vector3(6, 0.15, 0.15), Vector3(-44, 1.1, 46), m("#e02020", 0.5))
	# kamion u nakládací rampy
	for t in [[46.0, 40.0], [55.0, 41.0]]:
		var tr = grp(ven, "kamion", Vector3(t[0], 0, t[1]))
		box(tr, Vector3(3.0, 3.4, 10), Vector3(0, 2.3, 0), m("#e0e0e4", 0.6))
		cedule(tr, "VOXIEWORKS", Vector3(1.52, 2.6, 0), PI / 2, "#b040ff", 60)
		box(tr, Vector3(2.8, 2.6, 2.6), Vector3(0, 1.8, 6.4), m("#2050a0", 0.5, 0.4))
		box(tr, Vector3(2.4, 1.0, 0.05), Vector3(0, 2.4, 7.72), glass)
		for z in [-3.5, -2.2, 5.8]:
			for sx in [-1, 1]:
				cyl(tr, 0.5, 0.4, Vector3(1.35 * sx, 0.5, z), m("#101010"), Vector3(0, 0, PI / 2))
	box(ven, Vector3(12, 1.2, 4), Vector3(50, 0.6, 32), m("#4a4a50", 0.9))   # rampa
	# zaparkovaná auta
	for i in 6:
		var cx = -36 + i * 9.0
		var col = ["#802020", "#202060", "#606060", "#e0e0e0", "#204020", "#101010"][i]
		box(ven, Vector3(1.9, 0.8, 4.2), Vector3(cx, 0.6, 40), m(col, 0.4, 0.5))
		box(ven, Vector3(1.7, 0.6, 2.2), Vector3(cx, 1.3, 39.8), glass)
	# stožárová světla
	for i in 6:
		var lx = -50 + i * 18.0
		cyl(ven, 0.12, 7, Vector3(lx, 3.5, 46), m("#5a5a62", 0.4, 0.8))
		box(ven, Vector3(1.2, 0.2, 0.6), Vector3(lx, 7.0, 45.6), m("#fff0c0", 0.3, 0.0, 3.0))
		lamp(ven, Vector3(lx, 6.5, 45), "#ffd8a0", 1.4, 16)
	for i in 4:
		lamp(W, Vector3(-36 + i * 10, 6, 36), "#ffd8a0", 1.0, 14)
	return W

func save(n: Node3D, nm: String) -> void:
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print("MAPA ", nm, " ", doc.write_to_filesystem(st, OUT.path_join(nm + ".glb")))

func _init() -> void:
	OUT = ProjectSettings.globalize_path("res://").path_join("../postavy/nav5").simplify_path()
	DirAccess.make_dir_recursive_absolute(OUT.path_join("nahledy"))
	var W = build()
	save(W, "mapa_voxieworks")
	get_root().add_child(W)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#06060a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a0a0c0")
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we = WorldEnvironment.new()
	we.environment = env
	W.add_child(we)
	var cam = Camera3D.new()
	W.add_child(cam)
	cam.current = true
	cam.far = 400
	var sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-1.0, 0.6, 0)
	sun.light_energy = 0.0
	W.add_child(sun)
	var roofs: Node3D = W.get_node("strechy")
	# 1) půdorys shora bez střech
	roofs.visible = false
	sun.light_energy = 0.8
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 105
	cam.look_at_from_position(Vector3(0, 120, 3), Vector3(0, 0, 3), Vector3.FORWARD)
	await _snap("mapa_pudorys")
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 55
	cam.look_at_from_position(Vector3(-55, 60, 75), Vector3(5, 0, 0))
	await _snap("mapa_3d")
	roofs.visible = true
	sun.light_energy = 0.0
	cam.fov = 70
	var shots = [
		["hala", Vector3(-6, 6.5, 26), Vector3(8, 1.5, 0)],
		["stavebni_misto", Vector3(6, 2.4, 14), Vector3(6, 1.4, 6)],
		["skladiste", Vector3(24, 5, 27), Vector3(48, 1.5, 0)],
		["lis_a_pec", Vector3(42, 3.5, -2), Vector3(54, 2, 2)],
		["ochranka", Vector3(-15, 1.6, -4), Vector3(-15, 1.6, -13)],
		["serverovna", Vector3(-21.5, 2.2, -14.6), Vector3(-34, 1.2, -24)],
		["recepce", Vector3(-25, 1.8, 28), Vector3(-25, 1.3, 16)],
		["venku", Vector3(-10, 3, 48), Vector3(-15, 4, 25)],
	]
	for s in shots:
		cam.look_at_from_position(s[1], s[2])
		await _snap("mapa_" + s[0])
	quit()

func _snap(n: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT.path_join("nahledy/" + n + ".png"))
