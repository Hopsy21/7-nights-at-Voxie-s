extends RefCounted
## Dílna herny Voxie's (jaro 1997): místnost, kde D. sestavil Cocou. Souřadnice: stojan je v počátku, kamera kouká od +z.
## Kvádry se skládají do jedné sítě na materiál, aby to utáhl i telefon.
var root := Node3D.new()
var st := {}
var mats := {}
var tube_m: StandardMaterial3D
var bunny: Node3D
var fan: Node3D

func col(n: String, c: String, rough := 0.85, metal := 0.0, emit := 0.0) -> void:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if emit > 0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = emit
	mats[n] = m
func tex(n: String, sc: float, f: Callable, rough := 0.95) -> void:
	var img = Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, f.call(x, y))
	img.generate_mipmaps()
	var m = StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * sc
	m.roughness = rough
	mats[n] = m
func add(mesh: Mesh, m: String, x: Transform3D) -> void:
	if not st.has(m):
		st[m] = SurfaceTool.new()
		st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
	st[m].append_from(mesh, 0, x)
func b(p: Vector3, sz: Vector3, m: String, rot := Vector3.ZERO) -> void:
	var q = BoxMesh.new()
	q.size = sz
	add(q, m, Transform3D(Basis.from_euler(rot), p))
func cyl(p: Vector3, r: float, h: float, m: String, rot := Vector3.ZERO, r2 := -1.0) -> void:
	var q = CylinderMesh.new()
	q.bottom_radius = r
	q.top_radius = r if r2 < 0 else r2
	q.height = h
	q.radial_segments = 12
	q.rings = 1
	add(q, m, Transform3D(Basis.from_euler(rot), p))
func label(t: String, p: Vector3, size: int, c: String, rot := Vector3.ZERO) -> void:
	var l = Label3D.new()
	l.text = t
	l.font_size = size
	l.pixel_size = 0.002
	l.outline_size = 0
	l.modulate = Color(c)
	l.shaded = true
	l.position = p
	l.rotation = rot
	root.add_child(l)

func build() -> Node3D:
	root.name = "Dilna"
	seed(97)
	tex("brick", 0.8, func(x, y):
		var row = y / 8
		var edge = y % 8 == 0 or (x + (8 if row % 2 else 0)) % 16 == 0
		var c = Color("#4a3a3a") if edge else Color("#7a4c42").lerp(Color("#5c3630"), fposmod(sin(row * 12.9 + ((x + (8 if row % 2 else 0)) / 16) * 78.2) * 43758.5, 1.0))
		return c * randf_range(0.9, 1.08))
	tex("concrete", 0.5, func(x, y):
		return Color("#5a5a60") * (0.72 if x % 32 == 0 or y % 32 == 0 else randf_range(0.88, 1.06)))
	tex("wood", 1.1, func(x, y):
		return Color("#8a5c34") * (0.6 if y % 16 == 0 else randf_range(0.92, 1.0) - 0.1 * absf(sin(x * 0.2 + (y / 16) * 2.1))))
	tex("ceil", 0.5, func(x, y): return Color("#3c3a40") * (0.6 if y % 16 < 2 else randf_range(0.92, 1.05)))
	for q in [["dark", "#222228", 0.6, 0.4], ["steel", "#8c9098", 0.35, 0.85], ["green", "#2f6a50", 0.6, 0.1], ["red", "#b02a2a", 0.45, 0.2], ["yellow", "#e0b020", 0.5, 0.1], ["blue", "#2a5aa0", 0.5, 0.1], ["card", "#b08a58", 0.95, 0.0], ["card2", "#94704a", 0.95, 0.0], ["white", "#e8e4d8", 0.8, 0.0], ["peg", "#a07c50", 0.95, 0.0], ["black", "#0c0c10", 0.9, 0.0], ["fur", "#a8582e", 0.95, 0.0], ["pink", "#f08ac0", 0.8, 0.0], ["brass", "#b08a3a", 0.35, 0.8], ["purple", "#5a3a90", 0.8, 0.0]]:
		col(q[0], q[1], q[2], q[3])
	col("night", "#1c2c58", 0.3, 0.0, 0.35)
	col("led", "#40ff70", 0.4, 0.0, 2.0)
	col("ledr", "#ff3020", 0.4, 0.0, 2.0)
	col("tube", "#fff0d0", 0.4, 0.0, 2.4)
	tube_m = mats.tube
	# ---- místnost 8,4 × 6,4 × 3,1
	b(Vector3(0, -0.05, 0.6), Vector3(8.4, 0.1, 6.6), "concrete")
	b(Vector3(0, 3.15, 0.6), Vector3(8.4, 0.1, 6.6), "ceil")
	b(Vector3(0, 1.55, -2.65), Vector3(8.4, 3.2, 0.1), "brick")
	b(Vector3(0, 1.55, 3.9), Vector3(8.4, 3.2, 0.1), "brick")
	b(Vector3(-4.2, 1.55, 0.6), Vector3(0.1, 3.2, 6.6), "brick")
	b(Vector3(4.2, 1.55, 0.6), Vector3(0.1, 3.2, 6.6), "brick")
	for z in [-2.58, 3.83]:
		b(Vector3(0, 0.09, z), Vector3(8.3, 0.18, 0.05), "dark")
	for x in [-4.13, 4.13]:
		b(Vector3(x, 0.09, 0.6), Vector3(0.05, 0.18, 6.5), "dark")
	for x in [-2.9, 0.0, 2.9]:                       # stropní nosníky a trubky
		b(Vector3(x, 3.0, 0.6), Vector3(0.14, 0.22, 6.5), "dark")
	for i in 3:
		cyl(Vector3(0, 2.92 - i * 0.02, -2.35 + i * 0.13), 0.035 + 0.012 * i, 8.3, ["steel", "red", "brass"][i], Vector3(0, 0, PI / 2))
	cyl(Vector3(-3.95, 1.5, -2.4), 0.06, 3.0, "steel")
	cyl(Vector3(-3.95, 1.4, -2.28), 0.12, 0.04, "red", Vector3(PI / 2, 0, 0))
	# ---- stojan s jeřábkem
	cyl(Vector3(0, 0.04, 0), 0.72, 0.08, "dark")
	cyl(Vector3(0, 0.10, 0), 0.60, 0.04, "steel")
	for i in 12:
		var a = i * TAU / 12
		b(Vector3(cos(a) * 0.66, 0.085, sin(a) * 0.66), Vector3(0.12, 0.012, 0.07), "yellow" if i % 2 else "black", Vector3(0, -a, 0))
	b(Vector3(0, 1.15, -0.62), Vector3(0.09, 2.1, 0.09), "yellow")
	b(Vector3(0, 0.12, -0.55), Vector3(0.4, 0.08, 0.3), "yellow")
	b(Vector3(0, 0.98, -0.36), Vector3(0.05, 0.05, 0.5), "steel")
	b(Vector3(0, 2.86, 0.3), Vector3(0.10, 0.10, 4.0), "yellow")          # kolejnice jeřábku
	b(Vector3(0, 2.72, 0), Vector3(0.22, 0.2, 0.26), "red")
	for i in 5:
		b(Vector3(0, 2.58 - i * 0.07, 0), Vector3(0.018, 0.06, 0.04) if i % 2 else Vector3(0.04, 0.06, 0.018), "steel")
	cyl(Vector3(0, 2.18, 0), 0.05, 0.03, "brass", Vector3(PI / 2, 0, 0))
	# ---- vozíky s díly (levý, pravý): police ve výšce 0,42 / 1,00 / 1,58
	for s in [-1, 1]:
		for y in [0.42, 1.00, 1.58]:
			b(Vector3(1.55 * s, y - 0.02, 0.15), Vector3(0.95, 0.035, 0.56), "steel")
			b(Vector3(1.55 * s, y + 0.02, 0.43), Vector3(0.97, 0.05, 0.02), "blue")
			b(Vector3(1.55 * s, y + 0.02, -0.13), Vector3(0.97, 0.05, 0.02), "blue")
		for x in [-0.47, 0.47]:
			for z in [-0.12, 0.42]:
				b(Vector3(1.55 * s + x, 1.08, z), Vector3(0.035, 1.95, 0.035), "blue")
				cyl(Vector3(1.55 * s + x, 0.05, z), 0.05, 0.035, "black", Vector3(0, 0, PI / 2))
	# ---- zadní stěna: ponk, nástěnka s nářadím, plán, police
	b(Vector3(-2.2, 0.86, -2.2), Vector3(2.6, 0.07, 0.75), "wood")
	for x in [-3.4, -1.0]:
		b(Vector3(x, 0.42, -2.2), Vector3(0.09, 0.84, 0.66), "wood")
	b(Vector3(-2.2, 0.25, -2.2), Vector3(2.4, 0.04, 0.6), "wood")
	for i in 4:                                   # šuplíky
		b(Vector3(-1.45, 0.72 - i * 0.155, -1.86), Vector3(0.62, 0.14, 0.04), "green")
		b(Vector3(-1.45, 0.72 - i * 0.155, -1.835), Vector3(0.18, 0.02, 0.02), "steel")
	b(Vector3(-2.2, 1.72, -2.57), Vector3(2.5, 1.15, 0.03), "peg")
	for i in 12:                                   # klíče, kladiva, šroubováky
		var x = -3.3 + i * 0.2
		var k = i % 4
		var h = 0.22 + 0.04 * (i % 3)
		if k == 0:
			b(Vector3(x, 1.92, -2.53), Vector3(0.028, h, 0.018), "steel")
			b(Vector3(x, 1.92 + h / 2, -2.53), Vector3(0.075, 0.05, 0.02), "steel")
		elif k == 1:
			b(Vector3(x, 1.90, -2.53), Vector3(0.026, h, 0.022), "wood")
			b(Vector3(x, 1.90 + h / 2, -2.53), Vector3(0.13, 0.05, 0.045), "steel")
		elif k == 2:
			cyl(Vector3(x, 1.96, -2.53), 0.022, 0.12, ["red", "yellow", "blue"][i % 3])
			cyl(Vector3(x, 1.84, -2.53), 0.007, 0.16, "steel")
		else:
			b(Vector3(x - 0.02, 1.90, -2.53), Vector3(0.018, h, 0.02), "red", Vector3(0, 0, 0.16))
			b(Vector3(x + 0.02, 1.90, -2.53), Vector3(0.018, h, 0.02), "red", Vector3(0, 0, -0.16))
	for i in 5:                                    # cívky drátů
		cyl(Vector3(-3.2 + i * 0.22, 1.42, -2.49), 0.075, 0.08, ["red", "yellow", "blue", "green", "white"][i], Vector3(PI / 2, 0, 0))
		cyl(Vector3(-3.2 + i * 0.22, 1.42, -2.48), 0.03, 0.10, "black", Vector3(PI / 2, 0, 0))
	# na ponku: svěrák, plechovka se štětci, rádio, hrnek, plyšový vzor, šroubky
	b(Vector3(-3.1, 0.97, -2.05), Vector3(0.16, 0.14, 0.24), "green")
	b(Vector3(-3.1, 1.05, -1.90), Vector3(0.20, 0.09, 0.05), "steel")
	b(Vector3(-3.1, 1.05, -2.0), Vector3(0.20, 0.09, 0.05), "steel")
	cyl(Vector3(-2.72, 0.96, -2.3), 0.055, 0.14, "steel")
	for i in 3:
		cyl(Vector3(-2.74 + i * 0.025, 1.08, -2.3), 0.007, 0.2, ["wood", "red", "blue"][i], Vector3(0.1 * i, 0, 0.15 * (i - 1)))
	b(Vector3(-2.3, 1.00, -2.35), Vector3(0.36, 0.2, 0.12), "dark")
	cyl(Vector3(-2.39, 1.0, -2.285), 0.065, 0.02, "steel", Vector3(PI / 2, 0, 0))
	b(Vector3(-2.2, 1.03, -2.285), Vector3(0.10, 0.03, 0.02), "led")
	cyl(Vector3(-2.14, 1.22, -2.36), 0.004, 0.3, "steel", Vector3(0, 0, -0.4))
	cyl(Vector3(-1.95, 0.94, -2.05), 0.04, 0.09, "white")
	for i in 14:
		cyl(Vector3(-1.6 + randf() * 0.5, 0.905, -2.0 + randf() * 0.2), 0.012, 0.02, "brass", Vector3(randf() * 3, 0, randf() * 3))
	b(Vector3(-1.25, 0.99, -2.3), Vector3(0.3, 0.2, 0.2), "red")
	b(Vector3(-1.25, 1.12, -2.3), Vector3(0.16, 0.03, 0.03), "steel")
	# plán Cocoy
	var plan = MeshInstance3D.new()
	var qm = QuadMesh.new()
	qm.size = Vector2(1.72, 1.18)
	plan.mesh = qm
	var pm = StandardMaterial3D.new()
	pm.albedo_texture = load("res://ui/cocoa_plan.jpg")
	pm.roughness = 1.0
	plan.material_override = pm
	plan.position = Vector3(0.62, 1.95, -2.585)
	plan.rotation.z = -0.015
	root.add_child(plan)
	for q in [Vector2(-0.8, 0.54), Vector2(0.8, 0.54), Vector2(-0.8, -0.54), Vector2(0.8, -0.54)]:
		b(Vector3(0.62 + q.x, 1.95 + q.y, -2.57), Vector3(0.04, 0.04, 0.02), "red")
	# police s krabicemi a hlavami
	for y in [0.35, 1.0, 1.65, 2.3]:
		b(Vector3(3.0, y, -2.32), Vector3(1.9, 0.045, 0.5), "steel")
	for x in [2.06, 3.94]:
		for z in [-2.55, -2.09]:
			b(Vector3(x, 1.25, z), Vector3(0.04, 2.4, 0.04), "steel")
	for i in 11:
		var y = [0.35, 1.0, 1.65][i % 3]
		var h = randf_range(0.26, 0.44)
		b(Vector3(2.32 + (i / 3) * 0.44, y + 0.02 + h / 2, -2.32), Vector3(0.36, h, 0.36), "card" if i % 2 else "card2", Vector3(0, randf_range(-0.15, 0.15), 0))
		b(Vector3(2.32 + (i / 3) * 0.44, y + 0.02 + h / 2, -2.13), Vector3(0.14, 0.09, 0.02), "white")
	for i in 4:                                    # ucho, tlapky a látka na horní polici
		b(Vector3(2.4 + i * 0.4, 2.42, -2.32), Vector3(0.3, 0.18, 0.34), ["fur", "pink", "purple", "fur"][i], Vector3(0, 0.1 * i, 0))
	# okno (levá stěna), za ním noc a déšť
	b(Vector3(-4.12, 1.85, 0.9), Vector3(0.06, 1.0, 1.3), "white")
	b(Vector3(-4.10, 1.85, 0.9), Vector3(0.06, 0.88, 1.18), "night")
	b(Vector3(-4.08, 1.85, 0.9), Vector3(0.06, 0.88, 0.04), "white")
	b(Vector3(-4.08, 1.85, 0.9), Vector3(0.06, 0.04, 1.18), "white")
	# dveře (pravá stěna)
	b(Vector3(4.12, 1.07, 0.9), Vector3(0.08, 2.14, 1.06), "white")
	b(Vector3(4.09, 1.04, 0.9), Vector3(0.08, 2.05, 0.92), "green")
	b(Vector3(4.04, 1.02, 0.56), Vector3(0.05, 0.05, 0.14), "brass")
	b(Vector3(4.05, 1.62, 0.9), Vector3(0.04, 0.34, 0.5), "night")
	# rozvaděč s pákou u dveří
	b(Vector3(4.05, 1.55, -0.55), Vector3(0.16, 0.8, 0.6), "dark")
	b(Vector3(3.96, 1.55, -0.55), Vector3(0.02, 0.7, 0.5), "steel")
	for i in 3:
		b(Vector3(3.94, 1.76, -0.72 + i * 0.17), Vector3(0.02, 0.04, 0.04), "led" if i else "ledr")
	b(Vector3(3.90, 1.50, -0.55), Vector3(0.05, 0.26, 0.05), "red", Vector3(0, 0, 0.4))
	# nápisy a drobnosti na zemi
	label("SAFETY FIRST", Vector3(-2.2, 2.45, -2.58), 90, "#f0c040")
	label("DAYS WITHOUT ACCIDENT:  0", Vector3(-2.2, 2.27, -2.58), 46, "#e8e4d8")
	b(Vector3(-3.6, 0.2, 2.6), Vector3(0.6, 0.4, 0.5), "card", Vector3(0, 0.3, 0))
	b(Vector3(-3.55, 0.55, 2.65), Vector3(0.45, 0.3, 0.4), "card2", Vector3(0, -0.2, 0))
	cyl(Vector3(3.5, 0.32, 2.7), 0.26, 0.64, "blue")
	for i in 9:                                    # zbytky drátů na podlaze
		b(Vector3(randf_range(-2.4, 2.4), 0.006, randf_range(0.7, 1.9)), Vector3(randf_range(0.08, 0.3), 0.012, 0.012), ["red", "yellow", "blue", "green"][i % 4], Vector3(0, randf() * 3, 0))
	for i in 3:                                    # olej
		cyl(Vector3([-0.9, 1.1, 0.4][i], 0.004, [1.1, 0.9, 1.7][i]), 0.16 + 0.05 * i, 0.006, "black")
	for q in [[Vector3(0, 2.93, 0.9), 1.5]]:       # zářivka nad stojanem
		b(q[0] + Vector3(0, 0.05, 0), Vector3(q[1] + 0.1, 0.06, 0.24), "dark")
		b(q[0] + Vector3(0, 0, 0.05), Vector3(q[1], 0.04, 0.04), "tube")
		b(q[0] + Vector3(0, 0, -0.05), Vector3(q[1], 0.04, 0.04), "tube")
	# Hollow Bunny odložený v rohu, plachta kolem nohou
	bunny = preload("res://scripts/hollow.gd").make(false)
	bunny.position = Vector3(-3.35, 0, -0.9)
	bunny.rotation = Vector3(0, 0.9, 0)
	bunny.scale = Vector3.ONE * 0.92
	bunny.get_node("head").rotation = Vector3(0.35, 0.1, 0.12)
	root.add_child(bunny)
	b(Vector3(-3.35, 0.14, -0.85), Vector3(0.95, 0.28, 0.8), "white", Vector3(0, 0.9, 0))
	label("OUT OF ORDER", Vector3(-3.05, 1.12, -0.66), 60, "#c02020", Vector3(0, 0.9, 0.06))
	b(Vector3(-3.07, 1.12, -0.675), Vector3(0.62, 0.2, 0.01), "white", Vector3(0, 0.9, 0.06))
	fan = Node3D.new()
	for k in st:
		var mi = MeshInstance3D.new()
		mi.name = "m_" + k
		mi.mesh = st[k].commit()
		mi.material_override = mats[k]
		root.add_child(mi)
	st.clear()
	return root
