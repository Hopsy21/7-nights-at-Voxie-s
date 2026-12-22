extends SceneTree
## NaV5 – endoskeletony Voxieho a Hollow Bunnyho, jejich posedlé verze (virus VoxieWorks),
## posedlý Voxie a posedlý Hollow Hare, kostra D. uvnitř Hollow Hare + rozebírací fáze.
## godot --path NaV3 -s tools/nav5_modely.gd   → ../postavy/nav5/*.glb
const H := preload("res://scripts/hollow.gd")
const HR := preload("res://scripts/hare.gd")
var OUT := ""

func m(c: String, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new()
	x.albedo_color = Color(c)
	x.roughness = rough
	x.metallic = metal
	if emit > 0:
		x.emission_enabled = true
		x.emission = Color(c)
		x.emission_energy_multiplier = emit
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
	c.radial_segments = 10
	mi.mesh = c
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	p.add_child(mi)
	return mi
func sph(p: Node3D, r: float, pos: Vector3, mat: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 12
	s.rings = 8
	mi.mesh = s
	mi.position = pos
	mi.scale = sc
	mi.material_override = mat
	p.add_child(mi)
	return mi
## tyč mezi dvěma body
func rod(p: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi = cyl(p, r, a.distance_to(b), (a + b) * 0.5, mat)
	var d = (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, d)) * Basis.IDENTITY
	return mi
func j(p: Node3D, pos: Vector3, nm: String, rot := Vector3.ZERO) -> Node3D:
	var n = Node3D.new()
	n.name = nm
	n.position = pos
	n.rotation = rot
	p.add_child(n)
	return n
func spring(p: Node3D, pos: Vector3, h: float, mat: Material, rot := Vector3.ZERO) -> void:
	var n = j(p, pos, "spring", rot)
	for i in 6:
		var t = MeshInstance3D.new()
		var tm = TorusMesh.new()
		tm.inner_radius = 0.025
		tm.outer_radius = 0.035
		t.mesh = tm
		t.position = Vector3(0, -h * 0.5 + i * h / 5.0, 0)
		t.material_override = mat
		n.add_child(t)

# ---------------------------------------------------------------- ENDOSKELETON
## kind: "voxie" / "bunny"; posedly = napadený virem VoxieWorks
func endo(kind: String, posedly: bool, chaos := true) -> Node3D:
	seed(77 if kind == "voxie" else 88)
	var g = Node3D.new()
	g.name = ("Posedly" if posedly else "") + "Endo" + kind.capitalize()
	var steel: StandardMaterial3D
	var dark = m("#1c1c20", 0.6, 0.7)
	if kind == "voxie":
		steel = m("#8c8e96", 0.35, 0.9)
	else:
		steel = m("#9a8a5a", 0.55, 0.75)   # starší, mosazně zažloutlý
	var rust = m("#5a3a20", 0.9, 0.3)
	var servo = m("#3a3a42", 0.4, 0.8)
	var wire_r = m("#a01818", 0.5)
	var wire_b = m("#1a3a90", 0.5)
	var eye_w = m("#f4f4f0", 0.3)
	var pupil = m("#ffffff", 0.3, 0.0, 2.5)
	var tooth = m("#d8d4c8", 0.4, 0.4)
	var vir = m("#b040ff", 0.4, 0.0, 4.0)
	var vir2 = m("#40ff80", 0.4, 0.0, 4.0)
	if posedly:
		steel = m("#2c2a34", 0.45, 0.85)
		servo = m("#18161c", 0.4, 0.8)
		pupil = m("#ff2030", 0.3, 0.0, 5.0)
	var lock = m("#d8b020", 0.4, 0.7)
	# pánev a páteř
	var hips = j(g, Vector3(0, 0.84, 0), "hips")
	box(hips, Vector3(0.46, 0.08, 0.18), Vector3.ZERO, steel)
	box(hips, Vector3(0.16, 0.12, 0.14), Vector3(0, 0.06, -0.02), servo)
	var chest = j(g, Vector3(0, 0.84, 0), "chest")
	for i in 7:
		cyl(chest, 0.05, 0.06, Vector3(0, 0.1 + i * 0.09, -0.06), servo)
		cyl(chest, 0.035, 0.04, Vector3(0, 0.145 + i * 0.09, -0.06), steel)
	# hrudní rám + jádro (baterie)
	box(chest, Vector3(0.92, 0.06, 0.1), Vector3(0, 0.68, -0.04), steel)        # ramenní tyč
	for y in [0.3, 0.46]:
		box(chest, Vector3(0.5, 0.04, 0.04), Vector3(0, y, 0.12), steel)
		for s in [-1, 1]:
			box(chest, Vector3(0.04, 0.04, 0.22), Vector3(0.25 * s, y, 0.02), steel)
	for s in [-1, 1]:
		rod(chest, Vector3(0.25 * s, 0.22, 0.12), Vector3(0.38 * s, 0.66, -0.02), 0.022, steel)
	var core = box(chest, Vector3(0.2, 0.22, 0.12), Vector3(0, 0.4, 0.02), servo)
	box(chest, Vector3(0.12, 0.08, 0.02), Vector3(0, 0.42, 0.09), vir if posedly else m("#40c0ff", 0.3, 0.0, 3.0))
	core.name = "core"
	# kabely
	for i in 5:
		rod(chest, Vector3(randf_range(-0.1, 0.1), 0.3, 0.06), Vector3(randf_range(-0.3, 0.3), randf_range(0.5, 0.66), 0.0), 0.012, [wire_r, wire_b][i % 2])
	# ruce
	for s in [-1, 1]:
		var arm = j(chest, Vector3(0.48 * s, 0.68, 0), "arm_" + ("L" if s < 0 else "R"), Vector3(0.05, 0, 0.08 * s))
		sph(arm, 0.07, Vector3.ZERO, servo)
		rod(arm, Vector3(0.0, -0.02, 0.025), Vector3(0, -0.36, 0.025), 0.022, steel)
		rod(arm, Vector3(0.0, -0.02, -0.025), Vector3(0, -0.36, -0.025), 0.022, steel)
		cyl(arm, 0.012, 0.26, Vector3(0.05 * s, -0.2, 0), dark)             # píst
		var fa = j(arm, Vector3(0, -0.38, 0), "forearm", Vector3(-0.15, 0, 0))
		sph(fa, 0.055, Vector3.ZERO, servo)
		rod(fa, Vector3(0, 0, 0), Vector3(0, -0.32, 0), 0.026, steel)
		cyl(fa, 0.01, 0.22, Vector3(-0.04 * s, -0.16, 0.02), dark)
		var hand = j(fa, Vector3(0, -0.34, 0), "hand")
		box(hand, Vector3(0.12, 0.1, 0.04), Vector3(0, -0.04, 0), steel)
		for f in 4:
			var fx = -0.045 + f * 0.03
			rod(hand, Vector3(fx, -0.09, 0), Vector3(fx, -0.15, 0.01), 0.009, steel)
			rod(hand, Vector3(fx, -0.15, 0.01), Vector3(fx, -0.2, 0.03), 0.008, steel)
		rod(hand, Vector3(0.06 * -s, -0.04, 0.02), Vector3(0.09 * -s, -0.1, 0.05), 0.009, steel)
		if kind == "bunny":
			spring(arm, Vector3(0.06 * s, -0.1, 0.04), 0.12, lock)
			spring(fa, Vector3(0.05 * s, -0.08, 0.04), 0.1, lock)
	# nohy
	for s in [-1, 1]:
		var leg = j(g, Vector3(0.17 * s, 0.82, 0), "leg_" + ("L" if s < 0 else "R"))
		sph(leg, 0.065, Vector3.ZERO, servo)
		rod(leg, Vector3(0.03, 0, 0), Vector3(0.03, -0.44, 0), 0.026, steel)
		rod(leg, Vector3(-0.03, 0, 0), Vector3(-0.03, -0.44, 0), 0.026, steel)
		cyl(leg, 0.014, 0.3, Vector3(0, -0.22, 0.05), dark)
		var sh = j(leg, Vector3(0, -0.44, 0), "shin")
		sph(sh, 0.06, Vector3.ZERO, servo)
		rod(sh, Vector3(0, 0, 0), Vector3(0, -0.32, 0), 0.03, steel)
		cyl(sh, 0.012, 0.22, Vector3(0, -0.15, -0.05), dark)
		box(sh, Vector3(0.18, 0.04, 0.34), Vector3(0, -0.34, 0.07), steel)
		for t in 3:
			box(sh, Vector3(0.045, 0.03, 0.08), Vector3(-0.06 + t * 0.06, -0.345, 0.27), steel)
		if kind == "bunny":
			spring(leg, Vector3(0.07 * s, -0.2, 0.0), 0.16, lock)
			spring(sh, Vector3(0.06 * s, -0.12, 0.0), 0.12, lock)
	# krk + hlava
	cyl(g, 0.03, 0.14, Vector3(0, 1.62, -0.04), steel)
	var head = j(g, Vector3(0, 1.66, 0), "head")
	box(head, Vector3(0.5, 0.05, 0.42), Vector3(0, 0.46, 0), steel)            # temeno
	box(head, Vector3(0.5, 0.05, 0.42), Vector3(0, 0.06, 0), steel)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(head, Vector3(0.04, 0.42, 0.04), Vector3(0.23 * sx, 0.26, 0.19 * sz), steel)
	box(head, Vector3(0.2, 0.2, 0.18), Vector3(0, 0.26, -0.06), servo)        # mozek/řídicí deska
	box(head, Vector3(0.14, 0.1, 0.02), Vector3(0, 0.3, 0.035), m("#205020", 0.6))
	for s in [-1, 1]:
		sph(head, 0.075, Vector3(0.13 * s, 0.32, 0.2), eye_w)
		sph(head, 0.028, Vector3(0.13 * s, 0.32, 0.27), pupil)
		box(head, Vector3(0.16, 0.025, 0.05), Vector3(0.13 * s, 0.41, 0.2), dark)   # víčko
	# horní zuby + čelist
	for i in 7:
		box(head, Vector3(0.04, 0.05, 0.03), Vector3(-0.12 + i * 0.04, 0.12, 0.22), tooth)
	var jaw = j(head, Vector3(0, 0.08, -0.05), "jaw", Vector3(0.12, 0, 0))
	box(jaw, Vector3(0.36, 0.04, 0.3), Vector3(0, -0.04, 0.12), steel)
	for i in 7:
		box(jaw, Vector3(0.04, 0.05, 0.03), Vector3(-0.12 + i * 0.04, 0.0, 0.26), tooth)
	for s in [-1, 1]:
		cyl(jaw, 0.02, 0.06, Vector3(0.2 * s, -0.02, -0.0), servo, Vector3(0, 0, PI / 2))
	# uši
	if kind == "voxie":
		for s in [-1, 1]:
			rod(head, Vector3(0.18 * s, 0.48, -0.02), Vector3(0.26 * s, 0.6, -0.02), 0.018, steel)
			cyl(head, 0.08, 0.03, Vector3(0.27 * s, 0.64, -0.02), steel, Vector3(PI / 2, 0, 0))
			cyl(head, 0.04, 0.035, Vector3(0.27 * s, 0.64, -0.02), servo, Vector3(PI / 2, 0, 0))
	else:
		for s in [-1, 1]:
			var ear = j(head, Vector3(0.16 * s, 0.48, -0.04), "ear_" + ("L" if s < 0 else "R"), Vector3(0, 0, -0.1 * s))
			rod(ear, Vector3.ZERO, Vector3(0, 0.36, 0), 0.02, steel)
			sph(ear, 0.03, Vector3(0, 0.36, 0), servo)
			var tip = j(ear, Vector3(0, 0.36, 0), "tip", Vector3(0.9 if s > 0 else 0.0, 0, 0))
			rod(tip, Vector3.ZERO, Vector3(0, 0.26, 0), 0.016, steel)
			spring(ear, Vector3(0.0, 0.15, 0.03), 0.1, lock)
		# springlocky na hlavě
		for s in [-1, 1]:
			box(head, Vector3(0.05, 0.05, 0.3), Vector3(0.27 * s, 0.1, 0), lock)
	if not posedly or not chaos:
		return g
	# ---- VIRUS VoxieWorks: svítící žíly, zkroucení, kabely, pixelové střepy, obrazovky místo očí
	head.rotation = Vector3(0.25, 0.3, 0.35)
	jaw.rotation.x = 0.55
	chest.rotation = Vector3(0.12, -0.1, 0.05)
	chest.get_node("arm_R").rotation = Vector3(-1.2, 0, 0.5)
	chest.get_node("arm_L").get_node("forearm").rotation.x = -1.3
	for i in 22:
		var par: Node3D = [chest, head, g.get_node("leg_L"), g.get_node("leg_R"), chest.get_node("arm_L"), chest.get_node("arm_R")][i % 6]
		box(par, Vector3(0.012, randf_range(0.08, 0.22), 0.012), Vector3(randf_range(-0.2, 0.2), randf_range(-0.3, 0.5), randf_range(0.0, 0.12)), vir if i % 3 else vir2, Vector3(0, 0, randf_range(-0.8, 0.8)))
	# „VW“ čip na hrudi
	box(chest, Vector3(0.18, 0.12, 0.03), Vector3(0.0, 0.6, 0.12), m("#101014", 0.3, 0.8))
	var vw = m("#b040ff", 0.3, 0.0, 6.0)
	for px in [[-0.06, 0.63], [-0.045, 0.6], [-0.03, 0.57], [-0.015, 0.6], [0.0, 0.63], [0.015, 0.6], [0.03, 0.57], [0.045, 0.6], [0.06, 0.63]]:
		box(chest, Vector3(0.016, 0.016, 0.01), Vector3(px[0], px[1], 0.14), vw)
	# kabely visící ze zad, vrostlé do páteře
	for i in 6:
		var a = Vector3(randf_range(-0.15, 0.15), randf_range(0.2, 0.7), -0.1)
		rod(chest, a, a + Vector3(randf_range(-0.3, 0.3), -randf_range(0.5, 0.9), -randf_range(0.2, 0.4)), 0.014, [m("#111114", 0.5), vir][i % 2])
	# ostny a odtržené plechy
	for i in 8:
		box(chest, Vector3(0.02, 0.02, randf_range(0.12, 0.22)), Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.7), -0.14), steel, Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), 0))
	# pixelové glitch střepy kolem těla
	for i in 18:
		box(g, Vector3.ONE * randf_range(0.03, 0.07), Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 2.3), randf_range(-0.4, 0.4)), [vir, vir2, m("#ff2030", 0.3, 0, 4)][i % 3])
	return g

# ---------------------------------------------------------------- LIDSKÁ KOSTRA (D.)
func kostra(laying := false) -> Node3D:
	var g = Node3D.new()
	g.name = "KostraD"
	var bone = m("#d8ccaa", 0.85)
	var old = m("#b8a47c", 0.95)
	var hole = m("#140c08", 1.0)
	var tooth = m("#e8e0c4", 0.5)
	# lebka
	var head = j(g, Vector3(0, 1.62, 0), "head")
	sph(head, 0.1, Vector3(0, 0.1, -0.01), bone, Vector3(0.95, 1.05, 1.15))
	box(head, Vector3(0.15, 0.08, 0.12), Vector3(0, 0.02, 0.04), bone)
	for s in [-1, 1]:
		sph(head, 0.028, Vector3(0.04 * s, 0.08, 0.09), hole, Vector3(1.1, 0.9, 0.6))
		box(head, Vector3(0.025, 0.05, 0.07), Vector3(0.075 * s, 0.03, 0.03), old)   # lícní kost
	box(head, Vector3(0.02, 0.03, 0.02), Vector3(0, 0.04, 0.115), hole)
	for i in 6:
		box(head, Vector3(0.012, 0.018, 0.01), Vector3(-0.03 + i * 0.012, 0.0, 0.1), tooth)
	var jaw = j(head, Vector3(0, -0.01, 0.0), "jaw", Vector3(0.25, 0, 0))
	box(jaw, Vector3(0.11, 0.025, 0.09), Vector3(0, -0.02, 0.05), bone)
	for s in [-1, 1]:
		box(jaw, Vector3(0.015, 0.06, 0.03), Vector3(0.055 * s, 0.01, 0.0), bone)
	for i in 6:
		box(jaw, Vector3(0.012, 0.016, 0.01), Vector3(-0.03 + i * 0.012, 0.0, 0.09), tooth)
	# krční a hrudní obratle
	for i in 18:
		var y = 1.6 - i * 0.034
		cyl(g, 0.02, 0.018, Vector3(0, y, -0.06 - sin(i * 0.2) * 0.02), bone)
		box(g, Vector3(0.012, 0.014, 0.03), Vector3(0, y, -0.09 - sin(i * 0.2) * 0.02), old)
	# hrudní koš: žebra jako oblouky
	box(g, Vector3(0.035, 0.2, 0.015), Vector3(0, 1.3, 0.1), bone)            # hrudní kost
	for r in 10:
		var y = 1.44 - r * 0.035
		var w = 0.1 + sin(minf(r, 7) / 7.0 * PI * 0.5) * 0.06
		var segs = 7 if r < 7 else 4
		for s in [-1, 1]:
			var prev = Vector3(0, y, -0.08)
			for k in range(1, segs + 1):
				var a = k / 7.0 * PI
				var p = Vector3(sin(a) * w * s, y - k * 0.006, -cos(a) * 0.1 + 0.005)
				rod(g, prev, p, 0.007, bone)
				prev = p
	# klíční kosti + lopatky
	for s in [-1, 1]:
		rod(g, Vector3(0.02 * s, 1.47, 0.07), Vector3(0.18 * s, 1.49, 0.0), 0.012, bone)
		box(g, Vector3(0.1, 0.12, 0.015), Vector3(0.1 * s, 1.38, -0.11), old, Vector3(0, 0.3 * s, 0))
	# bederní páteř + pánev
	for i in 5:
		cyl(g, 0.026, 0.03, Vector3(0, 1.0 - i * 0.04, -0.04), bone)
	var pel = j(g, Vector3(0, 0.88, -0.02), "pelvis")
	for s in [-1, 1]:
		sph(pel, 0.08, Vector3(0.09 * s, 0.03, 0), bone, Vector3(0.9, 0.9, 0.35))
		rod(pel, Vector3(0.03 * s, -0.05, 0.06), Vector3(0.09 * s, 0.03, 0.02), 0.014, bone)
	box(pel, Vector3(0.06, 0.1, 0.04), Vector3(0, 0.0, -0.05), old)
	# ruce
	for s in [-1, 1]:
		var arm = j(g, Vector3(0.19 * s, 1.47, 0), "arm_" + ("L" if s < 0 else "R"), Vector3(0, 0, 0.08 * s))
		sph(arm, 0.028, Vector3.ZERO, bone)
		rod(arm, Vector3.ZERO, Vector3(0, -0.3, 0), 0.016, bone)
		var fa = j(arm, Vector3(0, -0.3, 0), "forearm", Vector3(-0.15, 0, 0))
		sph(fa, 0.022, Vector3.ZERO, bone)
		rod(fa, Vector3(0.012, 0, 0), Vector3(0.012, -0.26, 0), 0.01, bone)
		rod(fa, Vector3(-0.012, 0, 0), Vector3(-0.012, -0.26, 0), 0.009, old)
		var hand = j(fa, Vector3(0, -0.27, 0), "hand")
		box(hand, Vector3(0.06, 0.06, 0.015), Vector3(0, -0.03, 0), bone)
		for f in 4:
			var fx = -0.022 + f * 0.015
			rod(hand, Vector3(fx, -0.06, 0), Vector3(fx, -0.1, 0.005), 0.005, bone)
			rod(hand, Vector3(fx, -0.1, 0.005), Vector3(fx, -0.13, 0.015), 0.0045, bone)
		rod(hand, Vector3(0.03 * -s, -0.02, 0.01), Vector3(0.05 * -s, -0.07, 0.03), 0.006, bone)
	# nohy
	for s in [-1, 1]:
		var leg = j(g, Vector3(0.1 * s, 0.84, 0), "leg_" + ("L" if s < 0 else "R"))
		sph(leg, 0.03, Vector3.ZERO, bone)
		rod(leg, Vector3.ZERO, Vector3(-0.02 * s, -0.42, 0), 0.02, bone)
		var sh = j(leg, Vector3(-0.02 * s, -0.42, 0), "shin")
		sph(sh, 0.028, Vector3(0, 0, 0.01), old)
		rod(sh, Vector3(0.01, 0, 0), Vector3(0.01, -0.36, 0), 0.016, bone)
		rod(sh, Vector3(-0.025 * s, 0, -0.01), Vector3(-0.025 * s, -0.36, -0.01), 0.008, old)
		box(sh, Vector3(0.07, 0.03, 0.08), Vector3(0, -0.38, 0.0), bone)
		for t in 5:
			rod(sh, Vector3(-0.025 + t * 0.012, -0.385, 0.04), Vector3(-0.03 + t * 0.014, -0.39, 0.12), 0.006, bone)
	if laying:
		g.rotation.x = -PI / 2
		g.position.y = 0.12
	return g

# ---------------------------------------------------------------- POSEDLÉ KOSTÝMY
func infect(g: Node3D, eye_c := "#ff2030") -> void:
	seed(999)
	var vir = m("#b040ff", 0.4, 0.0, 4.0)
	var vir2 = m("#40ff80", 0.4, 0.0, 4.0)
	var steel = m("#2c2a34", 0.45, 0.85)
	var scr = m("#08060c", 0.2, 0.5)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var mm: StandardMaterial3D = mi.material_override
		if mm and not mm.emission_enabled:
			var nm = mm.duplicate()
			nm.albedo_color = mm.albedo_color.lerp(Color("#2a1840"), 0.35).darkened(0.12)
			mi.material_override = nm
	var head: Node3D = g.get_node("head")
	var chest: Node3D = g.get_node("chest")
	head.rotation = Vector3(0.2, -0.25, 0.3)
	# levé oko = displej s červenou chybou
	box(head, Vector3(0.2, 0.18, 0.04), Vector3(-0.15, 0.33, 0.33), scr)
	var e = m(eye_c, 0.3, 0.0, 6.0)
	for px in [[-0.04, 0.04], [-0.02, 0.02], [0, 0], [0.02, -0.02], [0.04, -0.04], [0.04, 0.04], [0.02, 0.02], [-0.02, -0.02], [-0.04, -0.04]]:
		box(head, Vector3(0.02, 0.02, 0.01), Vector3(-0.15 + px[0], 0.33 + px[1], 0.355), e)
	box(head, Vector3(0.04, 0.04, 0.02), Vector3(0.15, 0.34, 0.33), e)
	# svítící žíly, roztrhaná látka s kovem pod ní
	for par in [head, chest]:
		for i in 12:
			box(par, Vector3(randf_range(0.015, 0.03), randf_range(0.1, 0.28), 0.015), Vector3(randf_range(-0.3, 0.3), randf_range(0.05, 0.6), 0.27 if par == chest else 0.31), vir if i % 3 else vir2, Vector3(0, 0, randf_range(-1, 1)))
	for i in 4:
		var p = Vector3(randf_range(-0.25, 0.25), randf_range(0.1, 0.6), 0.27)
		box(chest, Vector3(0.14, 0.12, 0.02), p, m("#100810", 1.0))
		box(chest, Vector3(0.1, 0.02, 0.03), p, steel)
		box(chest, Vector3(0.02, 0.08, 0.03), p, steel)
	# VW čip
	box(chest, Vector3(0.18, 0.12, 0.03), Vector3(0.0, 0.56, 0.28), steel)
	var vw = m("#b040ff", 0.3, 0.0, 6.0)
	for px in [[-0.06, 0.03], [-0.045, 0.0], [-0.03, -0.03], [-0.015, 0.0], [0.0, 0.03], [0.015, 0.0], [0.03, -0.03], [0.045, 0.0], [0.06, 0.03]]:
		box(chest, Vector3(0.016, 0.016, 0.01), Vector3(px[0], 0.56 + px[1], 0.3), vw)
	# kabely ze zad
	for i in 7:
		var a = Vector3(randf_range(-0.25, 0.25), randf_range(0.2, 0.7), -0.26)
		rod(chest, a, a + Vector3(randf_range(-0.4, 0.4), -randf_range(0.6, 1.1), -randf_range(0.2, 0.5)), 0.016, [m("#111114", 0.5), vir][i % 2])
	for i in 16:
		box(g, Vector3.ONE * randf_range(0.03, 0.07), Vector3(randf_range(-0.7, 0.7), randf_range(0.3, 2.5), randf_range(-0.5, 0.5)), [vir, vir2, e][i % 3])

func voxie_suit() -> Node3D:
	var g = H.make(false)
	g.name = "Voxie"
	var head: Node3D = g.get_node("head")
	for e in ["ear_L", "ear_R"]:
		var ear = head.get_node(e)
		head.remove_child(ear)
		ear.free()
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var mm: StandardMaterial3D = mi.material_override
		var c = mm.albedo_color
		if c.r > 0.7 and c.g > 0.5 and c.b < 0.5:
			var nm = mm.duplicate()
			nm.albedo_color = Color("#8a5a2c") if c.v < 0.85 else Color("#a06a34")
			mi.material_override = nm
	var br = m("#7a4a20")
	for s in [-1, 1]:
		box(head, Vector3(0.2, 0.18, 0.12), Vector3(0.24 * s, 0.6, -0.02), br)
		box(head, Vector3(0.1, 0.09, 0.03), Vector3(0.24 * s, 0.6, 0.05), m("#e8c8a0"))
	box(head, Vector3(0.36, 0.05, 0.36), Vector3(0, 0.58, 0), m("#151218"))   # cylindr
	box(head, Vector3(0.24, 0.24, 0.24), Vector3(0, 0.72, 0), m("#151218"))
	return g

# ---------------------------------------------------------------- ROZEBÍRÁNÍ
func stand(g: Node3D) -> void:
	var st = m("#3a3a40", 0.5, 0.8)
	box(g, Vector3(0.8, 0.05, 0.8), Vector3(0, 0.025, 0), st)
	box(g, Vector3(0.06, 1.75, 0.06), Vector3(0, 0.9, -0.35), st)
	box(g, Vector3(0.06, 0.06, 0.4), Vector3(0, 1.75, -0.17), st)

func table(g: Node3D, pos: Vector3) -> Node3D:
	var t = j(g, pos, "stul")
	var wd = m("#5a5a62", 0.6, 0.6)
	box(t, Vector3(1.4, 0.05, 0.8), Vector3(0, 0.8, 0), wd)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(t, Vector3(0.05, 0.8, 0.05), Vector3(0.65 * sx, 0.4, 0.35 * sz), wd)
	return t

func move_to(n: Node3D, newp: Node3D, xf: Transform3D) -> void:
	n.get_parent().remove_child(n)
	newp.add_child(n)
	n.transform = xf

## Hollow Hare: 1 celý, 2 bez hlavy (lebka D.), 3 bez hrudi, 4 bez rukou/nohou (kostra na stojanu), 5 kostra vyjmutá na stole
func hare_stage(n: int) -> Node3D:
	var g = Node3D.new()
	g.name = "HollowHare_rozebrani_%d" % n
	var hare = HR.make_hare()
	g.add_child(hare)
	if n == 1:
		return g
	stand(g)
	var k = kostra(n == 5)
	if n < 5:
		k.scale = Vector3.ONE * 1.05
		g.add_child(k)
	var floor_ = j(g, Vector3(1.2, 0, 0.4), "dily")
	if n >= 2:
		move_to(hare.get_node("head"), floor_, Transform3D(Basis.from_euler(Vector3(0.3, 0.8, 1.4)), Vector3(0.2, 0.3, 0.2)))
	if n >= 3:
		move_to(hare.get_node("chest"), floor_, Transform3D(Basis.from_euler(Vector3(-1.5, 0.3, 0)), Vector3(-0.2, 0.26, 0.9)))
		# torzo kostry obalené zbytky šedého trička D. a springlocky
		var sl = m("#7a7a82", 0.35, 0.85)
		for y in [1.1, 1.25, 1.4]:
			for s in [-1, 1]:
				box(k, Vector3(0.04, 0.04, 0.04), Vector3(0.16 * s, y, 0.08), sl)
		box(k, Vector3(0.22, 0.12, 0.02), Vector3(0.06, 1.18, 0.11), m("#5a5a60"), Vector3(0, 0, 0.2))
	if n >= 4:
		for nm in ["leg_L", "leg_R"]:
			move_to(hare.get_node(nm), floor_, Transform3D(Basis.from_euler(Vector3(0, randf(), PI / 2)), Vector3(randf_range(0.6, 1.2), 0.15, randf_range(-0.2, 0.6))))
		for c in hare.get_children():
			if c is MeshInstance3D:
				c.free()
	if n == 5:
		hare.free()
		var t = table(g, Vector3(-0.6, 0, 0))
		t.rotation.y = PI / 2
		t.scale.x = 1.4
		k.position = Vector3(0, 0.84, 0.9)
		k.rotation = Vector3(-PI / 2, 0, 0)
		k.scale = Vector3(1.0 / 1.4, 1, 1)
		t.add_child(k)
	return g

## Rozebírací prototyp endoskeletonu Voxieho: 1 celý na stojanu, 2 bez hlavy, 3 bez rukou, 4 jen trup + díly na stole
func endo_stage(n: int) -> Node3D:
	var g = Node3D.new()
	g.name = "EndoVoxie_rozebrani_%d" % n
	stand(g)
	var e = endo("voxie", false)
	g.add_child(e)
	var t = table(g, Vector3(1.4, 0, 0))
	var chest: Node3D = e.get_node("chest")
	if n >= 2:
		move_to(e.get_node("head"), t, Transform3D(Basis.from_euler(Vector3(0, -0.5, 0)), Vector3(-0.3, 0.82, 0)))
	if n >= 3:
		move_to(chest.get_node("arm_L"), t, Transform3D(Basis.from_euler(Vector3(0, 0.2, PI / 2)), Vector3(0.1, 0.9, 0.25)))
		move_to(chest.get_node("arm_R"), t, Transform3D(Basis.from_euler(Vector3(0, -0.3, PI / 2)), Vector3(0.2, 0.9, -0.2)))
	if n >= 4:
		for nm in ["leg_L", "leg_R"]:
			move_to(e.get_node(nm), g, Transform3D(Basis.from_euler(Vector3(0, randf(), PI / 2)), Vector3(randf_range(-1.2, -0.6), 0.08, randf_range(-0.2, 0.6))))
		# šroubky a čipy na stole
		for i in 10:
			box(t, Vector3(0.03, 0.03, 0.03), Vector3(randf_range(-0.6, 0.6), 0.84, randf_range(-0.35, 0.35)), m("#9a9aa2", 0.3, 0.9))
	return g

# ---------------------------------------------------------------- NOVÁ VERZE (po 6. noci dokončená)
## posedlý endoskeleton oblečený do nového lesklého kostýmu VoxieWorks; stage 1 = půlka (nohy + trup), 2 = hotový
func novy(kind: String, stage: int) -> Node3D:
	var e = endo(kind, true, false)
	e.name = ("Voxie" if kind == "voxie" else "HollowBunny") + ("Novy" if stage == 2 else "Stavba")
	var main = m("#7a4a24" if kind == "voxie" else "#e0b838", 0.25, 0.2)
	var side = m("#5e381a" if kind == "voxie" else "#b8922a", 0.3, 0.2)
	var light = m("#e8d0b0" if kind == "voxie" else "#f4ead0", 0.25, 0.1)
	var seam = m("#b040ff", 0.4, 0.0, 3.5)
	var chest: Node3D = e.get_node("chest")
	var head: Node3D = e.get_node("head")
	for s in ["L", "R"]:
		var leg: Node3D = e.get_node("leg_" + s)
		box(leg, Vector3(0.22, 0.34, 0.22), Vector3(0, -0.22, 0), main)
		box(leg, Vector3(0.225, 0.015, 0.225), Vector3(0, -0.06, 0), seam)
		var sh: Node3D = leg.get_node("shin")
		box(sh, Vector3(0.2, 0.24, 0.2), Vector3(0, -0.15, 0), side)
		box(sh, Vector3(0.24, 0.09, 0.4), Vector3(0, -0.33, 0.08), light)
	# trup: okno na svítící jádro uprostřed
	box(chest, Vector3(0.66, 0.2, 0.08), Vector3(0, 0.62, 0.14), main)
	box(chest, Vector3(0.66, 0.16, 0.08), Vector3(0, 0.16, 0.14), main)
	for sx in [-1, 1]:
		box(chest, Vector3(0.2, 0.3, 0.08), Vector3(0.23 * sx, 0.39, 0.14), light)
		box(chest, Vector3(0.06, 0.62, 0.34), Vector3(0.33 * sx, 0.4, 0.0), side)
	box(chest, Vector3(0.66, 0.66, 0.06), Vector3(0, 0.4, -0.15), main)
	for y in [0.52, 0.24]:
		box(chest, Vector3(0.67, 0.012, 0.012), Vector3(0, y, 0.185), seam)
	if stage == 1:
		return e
	for s in ["L", "R"]:
		var arm: Node3D = chest.get_node("arm_" + s)
		box(arm, Vector3(0.17, 0.3, 0.18), Vector3(0, -0.19, 0), main)
		var fa: Node3D = arm.get_node("forearm")
		box(fa, Vector3(0.16, 0.26, 0.17), Vector3(0, -0.16, 0), side)
		box(fa, Vector3(0.165, 0.012, 0.175), Vector3(0, -0.04, 0), seam)
		box(fa.get_node("hand"), Vector3(0.14, 0.09, 0.07), Vector3(0, -0.04, 0), light)
	# hlava: skořepina, oči a zuby endoskeletonu zůstávají vidět
	box(head, Vector3(0.58, 0.08, 0.5), Vector3(0, 0.5, 0), main)
	box(head, Vector3(0.58, 0.44, 0.06), Vector3(0, 0.28, -0.24), main)
	for sx in [-1, 1]:
		box(head, Vector3(0.06, 0.44, 0.5), Vector3(0.28 * sx, 0.28, 0), side)
	box(head, Vector3(0.5, 0.06, 0.08), Vector3(0, 0.44, 0.24), main)      # obočí
	box(head, Vector3(0.34, 0.1, 0.1), Vector3(0, 0.2, 0.27), light)       # čumák
	box(head, Vector3(0.1, 0.06, 0.05), Vector3(0, 0.26, 0.33), m("#1a1014" if kind == "voxie" else "#f0a0b8", 0.3))
	box(head, Vector3(0.59, 0.012, 0.51), Vector3(0, 0.4, 0), seam)
	if kind == "voxie":
		for sx in [-1, 1]:
			box(head, Vector3(0.2, 0.18, 0.08), Vector3(0.27 * sx, 0.64, -0.02), main)
			box(head, Vector3(0.1, 0.09, 0.02), Vector3(0.27 * sx, 0.64, 0.03), light)
		box(head, Vector3(0.34, 0.04, 0.34), Vector3(0, 0.56, 0), m("#151218", 0.3))
		box(head, Vector3(0.22, 0.22, 0.22), Vector3(0, 0.69, 0), m("#151218", 0.3))
		box(head, Vector3(0.23, 0.03, 0.23), Vector3(0, 0.62, 0), seam)
	else:
		for s in ["L", "R"]:
			var ear: Node3D = head.get_node("ear_" + s)
			box(ear, Vector3(0.14, 0.34, 0.08), Vector3(0, 0.18, 0), main)
			box(ear, Vector3(0.07, 0.28, 0.02), Vector3(0, 0.18, 0.045), m("#f0a0b8", 0.3))
			box(ear.get_node("tip"), Vector3(0.13, 0.24, 0.08), Vector3(0, 0.13, 0), main)
	# motýlek
	for sx in [-1, 1]:
		box(chest, Vector3(0.12, 0.1, 0.05), Vector3(0.08 * sx, 0.72, 0.19), m("#101014" if kind == "voxie" else "#c0202a", 0.3))
	return e

# ----------------------------------------------------------------
func save(n: Node3D, nm: String) -> void:
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print("NAV5 ", nm, " ", doc.write_to_filesystem(st, OUT.path_join(nm + ".glb")))

func shoot(root3: Node3D, items: Array, fname: String, cam_pos: Vector3, look: Vector3) -> void:
	var holder = Node3D.new()
	root3.add_child(holder)
	var gap = 2.6 if items.size() > 3 or fname.begins_with("posed") or fname.begins_with("endosk") else 3.6
	var x = -(items.size() - 1) * gap * 0.5
	for it in items:
		holder.add_child(it)
		it.position.x += x
		x += gap
	var cam: Camera3D = root3.get_node("cam")
	cam.look_at_from_position(cam_pos, look)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT.path_join("nahledy/" + fname + ".png"))
	holder.free()

func _init() -> void:
	OUT = ProjectSettings.globalize_path("res://").path_join("../postavy/nav5").simplify_path()
	DirAccess.make_dir_recursive_absolute(OUT.path_join("nahledy"))
	var M = {
		"endo_voxie": endo("voxie", false), "endo_hollow_bunny": endo("bunny", false),
		"endo_voxie_posedly": endo("voxie", true), "endo_hollow_bunny_posedly": endo("bunny", true),
		"kostra_D": kostra(),
	}
	for k in ["voxie", "bunny"]:
		var nm = "voxie" if k == "voxie" else "hollow_bunny"
		M[nm + "_stavba"] = novy(k, 1)
		M[nm + "_novy"] = novy(k, 2)
	for i in range(1, 6):
		M["hollow_hare_rozebrani_%d" % i] = hare_stage(i)
	for i in range(1, 5):
		M["endo_voxie_rozebrani_%d" % i] = endo_stage(i)
	for k in M:
		save(M[k], k)
	# scéna pro náhledy
	var root3 = Node3D.new()
	get_root().add_child(root3)
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a0a10")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8080a0")
	env.ambient_light_energy = 0.7
	env.glow_enabled = true
	var we = WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	var sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root3.add_child(sun)
	var fm = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(30, 30)
	fm.mesh = pm
	fm.material_override = m("#2a2a30")
	root3.add_child(fm)
	var cam = Camera3D.new()
	cam.name = "cam"
	cam.fov = 40
	root3.add_child(cam)
	cam.current = true
	await shoot(root3, [M.endo_voxie.duplicate(), M.endo_hollow_bunny.duplicate(), M.endo_voxie_posedly.duplicate(), M.endo_hollow_bunny_posedly.duplicate()], "endoskeletony", Vector3(0, 1.6, 9.5), Vector3(0, 1.2, 0))
	await shoot(root3, [M.endo_voxie_posedly, M.voxie_stavba, M.voxie_novy], "novy_voxie", Vector3(0, 1.7, 7.5), Vector3(0, 1.2, 0))
	await shoot(root3, [M.endo_hollow_bunny_posedly, M.hollow_bunny_stavba, M.hollow_bunny_novy], "novy_hollow_bunny", Vector3(0, 1.7, 7.5), Vector3(0, 1.2, 0))
	await shoot(root3, [M.hollow_hare_rozebrani_1, M.hollow_hare_rozebrani_2, M.hollow_hare_rozebrani_3], "hare_rozebrani_1-3", Vector3(0, 2.4, 8.5), Vector3(0, 1.0, 0))
	await shoot(root3, [M.hollow_hare_rozebrani_4, M.hollow_hare_rozebrani_5], "hare_rozebrani_4-5", Vector3(0, 2.4, 6.5), Vector3(0, 0.9, 0))
	await shoot(root3, [M.endo_voxie_rozebrani_1, M.endo_voxie_rozebrani_2, M.endo_voxie_rozebrani_3, M.endo_voxie_rozebrani_4], "endo_rozebrani", Vector3(0, 2.6, 10.5), Vector3(0, 1.0, 0))
	await shoot(root3, [M.voxie_novy, M.hollow_bunny_novy], "detail_novi", Vector3(0, 1.9, 4.6), Vector3(0, 1.5, 0))
	quit()
