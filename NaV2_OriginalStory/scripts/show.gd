extends Node3D
const Rig := preload("res://scripts/rig.gd")
## Pódium Voxie's ve dvou podobách (po požáru / před požárem) pro animaci poslední noci,
## detailní vězeňská cela a části pro springlock failure.
var burnt: Node3D
var clean: Node3D
var pre := {}
var bulbs := []
var spot_b := []
var embers: CPUParticles3D

static func box(p: Node3D, sz: Vector3, pos: Vector3, c: String, emit := false, rough := 0.85, metal := 0.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = 1.6
	mi.material_override = m
	p.add_child(mi)
	return mi
static func cyl(p: Node3D, r: float, h: float, pos: Vector3, c: String, r2 := -1.0, metal := 0.0, rough := 0.7) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = CylinderMesh.new()
	b.bottom_radius = r
	b.top_radius = r if r2 < 0 else r2
	b.height = h
	b.radial_segments = 14
	b.rings = 1
	mi.mesh = b
	mi.position = pos
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.metallic = metal
	m.roughness = rough
	mi.material_override = m
	p.add_child(mi)
	return mi
static func ball(p: Node3D, r: float, pos: Vector3, c: String, emit := false) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = SphereMesh.new()
	b.radius = r
	b.height = r * 2
	b.radial_segments = 14
	b.rings = 8
	mi.mesh = b
	mi.position = pos
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.35
	if emit:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = 1.5
	mi.material_override = m
	p.add_child(mi)
	return mi
static func label(p: Node3D, s: String, size: int, pos: Vector3, c: String, ry := 0.0) -> Label3D:
	var l = Label3D.new()
	l.text = s
	l.font_size = size
	l.pixel_size = 0.005
	l.position = pos
	l.rotation.y = ry
	l.modulate = Color(c)
	l.outline_size = 10
	p.add_child(l)
	return l
static func light(p: Node3D, pos: Vector3, c: String, e: float, r: float) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = Color(c)
	l.light_energy = e
	l.omni_range = r
	p.add_child(l)
	return l

const XS := {"C": -2.0, "V": 0.0, "S": 2.15}
const TOP := 0.6
func build_stage() -> void:
	seed(1997)
	burnt = Node3D.new()
	clean = Node3D.new()
	add_child(burnt)
	add_child(clean)
	for k in 2:
		var B: bool = k == 0
		var r: Node3D = burnt if B else clean
		# podlaha sálu: kostkované lino
		for i in 14:
			for j in 16:
				var alt := (i + j) % 2 == 0
				var c = ("#15100e" if alt else "#0d0a09") if B else ("#7a1f2a" if alt else "#e9d9b8")
				var y = randf_range(-0.03, 0.01) if B else 0.0
				box(r, Vector3(0.98, 0.06, 0.98), Vector3(i - 6.5, y - 0.03, j - 1.0), c, false, 0.6)
		# stěny a strop
		var wall = "#17100e" if B else "#4a2a6a"
		box(r, Vector3(14, 5, 0.2), Vector3(0, 2.5, -4.2), wall)
		for s in [-1, 1]:
			box(r, Vector3(0.2, 5, 18), Vector3(7 * s, 2.5, 5), wall)
			if not B:
				box(r, Vector3(0.05, 0.25, 18), Vector3(6.88 * s, 1.4, 5), "#ffcf3a")
		box(r, Vector3(14, 0.2, 18), Vector3(0, 5, 5), "#0a0808" if B else "#2a1a3a")
		# pódium z prken, hrana a schody
		for i in 24:
			var c = ["#1c1512", "#120e0c", "#231913"][i % 3] if B else ["#8a5a30", "#7a4e28", "#946236"][i % 3]
			var y = randf_range(-0.03, 0.015) if B else 0.0
			var pl = box(r, Vector3(0.34, 0.08, 3.2), Vector3(-4.1 + i * 0.355, TOP - 0.04 + y, -2.4), c)
			if B and i in [6, 17, 21]:
				pl.rotation.x = 0.12
		box(r, Vector3(8.6, TOP, 3.1), Vector3(0, TOP / 2 - 0.09, -2.45), "#0c0908" if B else "#3a1a50")
		for i in 3:
			box(r, Vector3(1.8, 0.2 * (3 - i), 0.32), Vector3(0, 0.1 * (3 - i), -0.62 + i * 0.32), "#1c1512" if B else "#8a5a30")
		# opona po stranách a v pozadí, záhyby
		for i in 34:
			var x = -4.6 + i * 0.28
			var h = 3.6
			if B:
				if randf() < 0.45: continue
				h = randf_range(0.5, 3.0)
			cyl(r, 0.15, h, Vector3(x, 4.4 - h / 2, -3.95), ("#2a0c0c" if i % 2 else "#1a0808") if B else ("#c01828" if i % 2 else "#a01020"))
		for s in [-1, 1]:
			for i in 5:
				var h = 3.9
				if B: h = randf_range(0.8, 3.2)
				cyl(r, 0.17, h, Vector3((4.5 + i * 0.28) * s, 4.5 - h / 2, -0.85), "#260a0a" if B else "#d01c2c")
		# horní rampa se žárovkami
		var beam = box(r, Vector3(11.4, 0.5, 0.35), Vector3(0, 4.55, -0.8), "#120c0a" if B else "#ffcf3a")
		if B: beam.rotation.z = -0.05
		for i in 23:
			var x = -5.5 + i * 0.5
			if B:
				if i % 3 == 0: ball(r, 0.06, Vector3(x, 4.55 - x * 0.05, -0.58), "#2a2420")
			else:
				bulbs.append(ball(r, 0.075, Vector3(x, 4.55, -0.58), ["#fff0a0", "#ff6070", "#70c0ff"][i % 3], true))
		if B:
			var sg = label(r, "V XI 'S", 200, Vector3(0.4, 3.65, -0.72), "#5a1c14")
			sg.rotation.z = -0.14
		else:
			label(r, "VOXIE'S", 260, Vector3(0, 3.75, -0.6), "#ffe23a")
	# po požáru: spadlé trámy, kabely, suť, mrtvý reflektor
	for a in [[Vector3(-3.4, 1.6, -1.6), 0.9], [Vector3(3.8, 1.5, -3.0), -0.75], [Vector3(5.6, 1.6, 3.0), -0.8], [Vector3(-5.9, 1.3, 4.4), 0.5]]:
		var tr = box(burnt, Vector3(0.24, 4.4, 0.24), a[0], "#0e0a08")
		tr.rotation.z = a[1]
	for i in 60:
		var q = box(burnt, Vector3(randf_range(0.08, 0.5), randf_range(0.04, 0.2), randf_range(0.08, 0.5)), Vector3(randf_range(1.4, 6.4) * (1 if i % 2 else -1), 0.06, randf_range(0.0, 9.0)), ["#1a1412", "#26201c", "#0e0b0a"][i % 3])
		q.rotation.y = randf() * 3
	for i in 9:
		var h = randf_range(0.8, 2.4)
		var cb = cyl(burnt, 0.02, h, Vector3(randf_range(-5, 5), 4.9 - h / 2, randf_range(-1, 5)), ["#101010", "#3a0c0c", "#0c1c3a"][i % 3])
		cb.rotation.z = randf_range(-0.12, 0.12)
	embers = CPUParticles3D.new()
	embers.amount = 60
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(6, 2.4, 5)
	embers.position = Vector3(0, 2.2, 1)
	embers.gravity = Vector3(0.02, -0.06, 0)
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.3
	var qm = BoxMesh.new()
	qm.size = Vector3.ONE * 0.018
	var em = StandardMaterial3D.new()
	em.albedo_color = Color("#6a5a52")
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = em
	embers.mesh = qm
	burnt.add_child(embers)
	for k in ["C", "V", "S"]:
		var sp = SpotLight3D.new()
		sp.position = Vector3(XS[k] * 1.1, 4.3, 1.2)
		sp.light_color = Color("#ffd9b8")
		sp.spot_range = 9
		sp.spot_angle = 17
		sp.light_energy = 0
		burnt.add_child(sp)
		sp.look_at_from_position(to_global(sp.position), to_global(Vector3(XS[k], 1.4, -2.1)))
		spot_b.append(sp)
	light(burnt, Vector3(0, 3.6, 3.5), "#90a0d0", 2.2, 13)
	light(burnt, Vector3(0, 3.2, -3.4), "#ff5030", 1.6, 7)
	# před požárem: balónky, dorty, stoly, girlandy
	for i in 14:
		var s = 1 if i % 2 else -1
		var p = Vector3(randf_range(3.6, 6.2) * s, randf_range(2.2, 4.0), randf_range(-0.4, 6.0))
		ball(clean, 0.26, p, ["#ff3a4a", "#ffd23a", "#3aa0ff", "#5ae070", "#c060ff"][i % 5])
		cyl(clean, 0.006, 1.4, p - Vector3(0, 0.95, 0), "#e0e0e0")
	for s in [-1, 1]:
		for z in [2.6, 5.6]:
			box(clean, Vector3(1.8, 0.08, 2.0), Vector3(4.6 * s, 0.78, z), "#fff6e6")
			box(clean, Vector3(0.2, 0.76, 0.2), Vector3(4.6 * s, 0.38, z), "#606070")
			for i in 3:
				cyl(clean, 0.13, 0.32, Vector3(4.6 * s + (i - 1) * 0.5, 0.98, z), ["#ff3a4a", "#3aa0ff", "#ffd23a"][i], 0.0)
			cyl(clean, 0.24, 0.18, Vector3(4.6 * s, 0.91, z + 0.6), "#ffb0c8")
	for i in 40:
		var f = i / 39.0
		var fl = box(clean, Vector3(0.18, 0.22, 0.01), Vector3(-6.8 + f * 13.6, 4.4 - sin(f * PI * 4) * sin(f * PI * 4) * 0.55, 1.2), ["#ff3a4a", "#ffd23a", "#3aa0ff", "#5ae070"][i % 4])
		fl.rotation.z = PI / 4
	light(clean, Vector3(0, 4.2, 1.6), "#fff0d0", 2.6, 13)
	light(clean, Vector3(-4, 3.6, 3), "#ff80a0", 1.3, 9)
	light(clean, Vector3(4, 3.6, 3), "#80b0ff", 1.3, 9)
	for e in [["V", "pre_voxie", 1.95], ["C", "pre_cocoa", 1.75], ["S", "pre_squirm", 1.95]]:
		var n = Node3D.new()
		clean.add_child(n)
		var m: Node3D = load("res://models/%s.glb" % e[1]).instantiate()
		var rg = Rig.new(m, e[1])
		Rig.fit(m, e[2])
		n.add_child(m)
		n.position = Vector3(XS[e[0]], TOP, -2.2)
		pre[e[0]] = [n, rg, e[2]]
	clean.visible = false
	# co zbylo ze skutečné Cocoy: tělo a hlava leží na pódiu vedle její duše
	remains = make_remains()
	remains.position = Vector3(-3.05, TOP, -1.75)
	remains.rotation.y = 0.5
	burnt.add_child(remains)
var remains: Node3D

static func make_remains() -> Node3D:
	var r = Node3D.new()
	var b = load("res://models/cocoa_burnt_body.glb").instantiate()
	b.name = "body"
	b.scale = Vector3.ONE * 0.3
	b.position = Vector3(0, 0.5, 0)
	r.add_child(b)
	var h = load("res://models/cocoa_burnt_head.glb").instantiate()
	h.name = "head"
	h.scale = Vector3.ONE * 0.25
	h.position = Vector3(0.05, 1.2, 0.05)
	h.rotation = Vector3(0.12, 0.1, 0.2)
	r.add_child(h)
	return r

# ------------------------------------------------------------------ cela
static func build_cell(cell: Node3D) -> Dictionary:
	seed(303)
	var R := {}
	# podlaha a zdi z tvárnic
	for i in 5:
		for j in 9:
			box(cell, Vector3(0.97, 0.06, 0.97), Vector3(-2 + i, randf_range(-0.035, -0.028), -2 + j), ["#3b3d3c", "#363837", "#404241"][randi() % 3], false, 0.55)
	for row in 10:
		for c in 11:
			var o = 0.25 if row % 2 else 0.0
			var col = ["#5c6660", "#566059", "#626c65"][randi() % 3] if row < 5 else ["#8d8f84", "#868880", "#94968b"][randi() % 3]
			var x = -2.5 + c * 0.5 + o
			if not (row in [6, 7, 8] and x > -0.6 and x < 0.7):
				box(cell, Vector3(0.485, 0.285, 0.2), Vector3(x, 0.15 + row * 0.3, -2.6), col)
			for s in [-1, 1]:
				if -2.4 + c * 0.5 + o < 2.7:
					box(cell, Vector3(0.2, 0.285, 0.485), Vector3(2.1 * s, 0.15 + row * 0.3, -2.4 + c * 0.5 + o), col)
	for s in [-1, 1]:
		box(cell, Vector3(0.1, 3, 5.3), Vector3(2.16 * s, 1.5, 0), "#2c302d")
	box(cell, Vector3(5, 0.12, 5.4), Vector3(0, 3.05, 0), "#2b2c2b")
	# okno s mříží a měsíční svit
	box(cell, Vector3(1.4, 1.0, 0.05), Vector3(0.05, 2.25, -2.95), "#16233f", true)
	ball(cell, 0.14, Vector3(0.35, 2.42, -2.9), "#dfe8ff", true)
	for i in 6:
		cyl(cell, 0.022, 1.0, Vector3(-0.5 + i * 0.22, 2.25, -2.6), "#3c4046", -1, 0.8, 0.4)
	box(cell, Vector3(1.5, 0.1, 0.34), Vector3(0.05, 1.77, -2.55), "#4a4d4a")
	var moon = SpotLight3D.new()
	moon.light_color = Color("#8fb0ff")
	moon.light_energy = 3.0
	moon.spot_range = 8
	moon.spot_angle = 24
	moon.shadow_enabled = true
	cell.add_child(moon)
	moon.look_at_from_position(cell.global_position + Vector3(0.1, 3.4, -4.6), cell.global_position + Vector3(0.2, 0, 0.4))
	# palanda
	for y in [0.45, 1.6]:
		box(cell, Vector3(0.95, 0.06, 2.1), Vector3(-1.5, y, -1.4), "#4a4f55", false, 0.5, 0.6)
		box(cell, Vector3(0.88, 0.14, 2.0), Vector3(-1.5, y + 0.1, -1.4), "#7d7a68")
		box(cell, Vector3(0.9, 0.05, 1.3), Vector3(-1.48, y + 0.19, -1.05), "#3d4a3a").rotation.y = 0.04
		box(cell, Vector3(0.6, 0.12, 0.36), Vector3(-1.5, y + 0.22, -2.15), "#b9b5a4").rotation.z = 0.06
	for z in [-2.42, -0.38]:
		for x in [-1.95, -1.05]:
			cyl(cell, 0.03, 2.1, Vector3(x, 1.05, z), "#3c4046", -1, 0.7, 0.4)
	# ocelový záchod s umyvadlem, zrcadlo
	box(cell, Vector3(0.5, 1.05, 0.34), Vector3(1.55, 0.52, -2.3), "#8b9096", false, 0.3, 0.85)
	cyl(cell, 0.2, 0.1, Vector3(1.55, 1.08, -2.2), "#a5abb1", 0.24, 0.85, 0.25)
	cyl(cell, 0.17, 0.42, Vector3(1.55, 0.21, -1.92), "#8b9096", 0.22, 0.85, 0.3)
	cyl(cell, 0.17, 0.03, Vector3(1.55, 0.43, -1.92), "#15181a")
	cyl(cell, 0.015, 0.16, Vector3(1.55, 1.2, -2.32), "#c0c4c8", -1, 0.9, 0.2)
	box(cell, Vector3(0.42, 0.5, 0.02), Vector3(1.55, 1.72, -2.49), "#aebcc4", false, 0.08, 0.95)
	# stolek, tác, hrnek, noviny o zatčení
	box(cell, Vector3(0.55, 0.05, 0.8), Vector3(1.68, 0.76, -0.4), "#5a5f64", false, 0.5, 0.5)
	box(cell, Vector3(0.36, 0.03, 0.26), Vector3(1.66, 0.8, -0.24), "#a9703a")
	box(cell, Vector3(0.1, 0.05, 0.14), Vector3(1.6, 0.83, -0.24), "#c9b48a")
	cyl(cell, 0.04, 0.1, Vector3(1.78, 0.86, -0.22), "#c8ccd0", -1, 0.8, 0.3)
	var np = box(cell, Vector3(0.34, 0.01, 0.42), Vector3(1.62, 0.79, -0.64), "#cfc8b4")
	np.rotation.y = 0.25
	var nl = label(cell, "GUARD\nARRESTED", 26, Vector3(1.62, 0.805, -0.68), "#1a1410")
	nl.outline_size = 0
	nl.rotation = Vector3(-PI / 2, 0.25, 0)
	cyl(cell, 0.17, 0.06, Vector3(1.2, 0.45, -0.4), "#4a4f55", -1, 0.6, 0.5)
	cyl(cell, 0.03, 0.45, Vector3(1.2, 0.22, -0.4), "#3c4046", -1, 0.6, 0.5)
	# čárky dnů a vyškrábaný nápis
	for i in 3:
		box(cell, Vector3(0.01, 0.2, 0.012), Vector3(1.99, 1.55, -1.35 + i * 0.06), "#d8dcd2")
	label(cell, "IT WASN'T ME", 38, Vector3(1.985, 1.95, -1.1), "#cdd2c6", -PI / 2).outline_size = 0
	# mříž s posuvnými dveřmi
	for i in 23:
		var x = -2.0 + i * 0.182
		if x < -0.65 or x > 0.75:
			cyl(cell, 0.024, 2.9, Vector3(x, 1.45, 2.5), "#4d525a", -1, 0.8, 0.35)
	for y in [0.08, 1.05, 2.15, 2.88]:
		for s in [[-1.35, 1.4], [1.4, 1.3]]:
			box(cell, Vector3(s[1], 0.07, 0.07), Vector3(s[0], y, 2.5), "#41464e", false, 0.4, 0.8)
	box(cell, Vector3(4.2, 0.14, 0.12), Vector3(0, 2.95, 2.5), "#363a40", false, 0.4, 0.8)
	var door = Node3D.new()
	cell.add_child(door)
	door.position = Vector3(0.05, 0, 2.6)
	for i in 8:
		cyl(door, 0.024, 2.8, Vector3(-0.64 + i * 0.183, 1.42, 0), "#5a606a", -1, 0.8, 0.35)
	for y in [0.08, 1.05, 2.15, 2.8]:
		box(door, Vector3(1.4, 0.07, 0.06), Vector3(0, y, 0), "#4a5058", false, 0.4, 0.8)
	box(door, Vector3(0.18, 0.26, 0.12), Vector3(-0.58, 1.2, 0), "#30343a", false, 0.35, 0.85)
	box(door, Vector3(0.03, 0.06, 0.13), Vector3(-0.58, 1.2, 0.01), "#c9a03a", false, 0.3, 0.9)
	R.door = door
	# chodba a protější cely
	box(cell, Vector3(12, 0.2, 0.2), Vector3(0, 3.1, 4.2), "#24262a")
	for i in 3:
		var x = -4.4 + i * 4.4
		box(cell, Vector3(0.5, 3.1, 0.3), Vector3(x - 2.2, 1.55, 5.8), "#5a635c")
		box(cell, Vector3(3.9, 0.3, 0.3), Vector3(x, 2.95, 5.8), "#5a635c")
		box(cell, Vector3(4.2, 3.2, 0.1), Vector3(x, 1.5, 8.4), "#141618")
		for k in 18:
			cyl(cell, 0.022, 2.8, Vector3(x - 1.85 + k * 0.215, 1.4, 5.8), "#454a52", -1, 0.8, 0.4)
		label(cell, str(4 + i), 90, Vector3(x, 2.94, 5.63), "#c8c8b0", PI)
	box(cell, Vector3(12, 0.06, 3.4), Vector3(0, -0.03, 4.3), "#34393a", false, 0.35)
	box(cell, Vector3(12, 0.008, 0.08), Vector3(0, 0.004, 3.2), "#c9a03a")
	box(cell, Vector3(12, 0.1, 3.6), Vector3(0, 3.1, 4.3), "#1e2022")
	R.tubes = []
	for x in [-3.2, 0.4, 4.0]:
		var tb = box(cell, Vector3(1.1, 0.05, 0.12), Vector3(x, 3.0, 4.2), "#dff0ff", true)
		R.tubes.append([tb, light(cell, Vector3(x, 2.75, 4.2), "#cfe4ff", 1.1, 6.5)])
	R.bulb = light(cell, Vector3(0, 2.7, 0.2), "#ffe2a8", 0.55, 6)
	cyl(cell, 0.09, 0.08, Vector3(0, 2.95, 0.2), "#fff0c0")
	return R

# ------------------------------------------------------------------ springlock: trny, krev na látce, oči uvnitř
static func rig_suit(suit: Node3D) -> Dictionary:
	seed(83)
	var R := {"rods": [], "stains": [], "eyes": []}
	var ch: Node3D = suit.get_node("chest")
	var hd: Node3D = suit.get_node("head")
	var L := [[ch, Vector3(-0.22, 0.6, 0.28), Vector3(0.1, -0.1, 1)], [ch, Vector3(0.22, 0.6, 0.28), Vector3(-0.1, -0.1, 1)], [ch, Vector3(-0.38, 0.42, 0.05), Vector3(-1, 0, 0.1)], [ch, Vector3(0.38, 0.42, 0.05), Vector3(1, 0, 0.1)], [ch, Vector3(-0.14, 0.26, 0.29), Vector3(0, 0.1, 1)], [ch, Vector3(0.16, 0.18, 0.29), Vector3(0, 0.1, 1)],
		[hd, Vector3(-0.34, 0.14, 0.05), Vector3(-1, 0, 0)], [hd, Vector3(0.34, 0.14, 0.05), Vector3(1, 0, 0)], [hd, Vector3(0.1, 0.56, 0.0), Vector3(0, 1, 0.1)],
		[suit.get_node("leg_L"), Vector3(0, -0.2, 0.15), Vector3(0, 0, 1)], [suit.get_node("leg_R"), Vector3(0, -0.2, 0.15), Vector3(0, 0, 1)],
		[ch.get_node("arm_L"), Vector3(-0.1, -0.2, 0), Vector3(-1, 0, 0)], [ch.get_node("arm_R"), Vector3(0.1, -0.2, 0), Vector3(1, 0, 0)]]
	for e in L:
		var d: Vector3 = e[2].normalized()
		var n = Node3D.new()
		e[0].add_child(n)
		n.position = e[1]
		n.quaternion = Quaternion(Vector3.UP, d)
		cyl(n, 0.055, 0.03, Vector3(0, 0, 0), "#5a5c62", -1, 0.9, 0.3)        # objímka zámku
		var rod = Node3D.new()
		n.add_child(rod)
		cyl(rod, 0.016, 0.42, Vector3(0, 0.21, 0), "#b8bcc4", -1, 0.95, 0.2)
		cyl(rod, 0.045, 0.05, Vector3(0, 0.43, 0), "#8a6a2a", -1, 0.9, 0.3)     # hlavice pružiny
		for k in 5:
			cyl(rod, 0.032, 0.012, Vector3(0, 0.08 + k * 0.06, 0), "#7a7e86", -1, 0.9, 0.3)
		rod.visible = false
		R.rods.append(rod)
		# krvavá skvrna kolem trnu + stružky dolů
		for k in 6:
			var st = box(e[0], Vector3.ONE, e[1] + d * 0.012, ["#5a0206", "#7a0408", "#3a0104"][k % 3], false, 0.18)
			var side: Vector3 = d.cross(Vector3.UP).normalized() if absf(d.y) < 0.9 else Vector3.RIGHT
			st.position += side * randf_range(-0.09, 0.09) + Vector3(0, -randf_range(0.0, 0.16), 0)
			var sx = absf(d.x) > 0.7
			var sz = Vector3(0.012 if sx else randf_range(0.03, 0.1), randf_range(0.08, 0.3), randf_range(0.03, 0.1) if sx else 0.012)
			st.set_meta("sz", sz)
			st.set_meta("y", st.position.y)
			st.visible = false
			R.stains.append(st)
	# D. uvnitř: oči v důlcích, krev z očí a tlamy
	for s in [-1, 1]:
		var ey = ball(hd, 0.05, Vector3(0.15 * s, 0.31, 0.305), "#e8e0d8")
		ball(ey, 0.02, Vector3(0, 0, 0.043), "#10181a")
		ey.visible = false
		R.eyes.append(ey)
		var tear = box(hd, Vector3.ONE, Vector3(0.15 * s, 0.2, 0.332), "#7a0408", false, 0.15)
		tear.set_meta("sz", Vector3(0.05, 0.34, 0.012))
		tear.set_meta("y", 0.24)
		tear.visible = false
		R.stains.append(tear)
	var mo = box(hd, Vector3.ONE, Vector3(0, 0.02, 0.4), "#6a0306", false, 0.15)
	mo.set_meta("sz", Vector3(0.2, 0.2, 0.014))
	mo.set_meta("y", 0.02)
	mo.visible = false
	R.stains.append(mo)
	return R
