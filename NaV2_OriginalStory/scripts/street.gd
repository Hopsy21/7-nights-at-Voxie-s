extends RefCounted
## Americká ulička na předměstí + detailní auta (prolog 7NaV2)

static var MC := {}

static func mat(c: String, rough := 0.8, metal := 0.0, emit := false, alpha := 1.0) -> StandardMaterial3D:
	var k = c + str(rough) + str(metal) + str(emit) + str(alpha)
	if MC.has(k):
		return MC[k]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.albedo_color.a = alpha
	m.roughness = rough
	m.metallic = metal
	if emit:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = 2.0
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	MC[k] = m
	return m

static func box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func cyl(p: Node3D, r: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, r2 := -1.0, seg := 16) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var c = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0 else r2
	c.height = h
	c.radial_segments = seg
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func sph(p: Node3D, r: float, pos: Vector3, m: Material, sy := 1.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.material_override = m
	mi.position = pos
	mi.scale = Vector3(1, sy, 1)
	p.add_child(mi)
	return mi

static func label(p: Node3D, t: String, sz: int, col: String, pos: Vector3, rot := Vector3.ZERO) -> Label3D:
	var l = Label3D.new()
	l.text = t
	l.font_size = sz
	l.pixel_size = 0.002
	l.modulate = Color(col)
	l.outline_size = 0
	l.position = pos
	l.rotation = rot
	l.shaded = true
	p.add_child(l)
	return l

## Americký sedan z 80. let (Ford LTD / Crown Vic styl). Předek = -z, řidič vlevo (x < 0).
## police = true: černobílý policejní vůz s majákem
static func car(police := false, col := "#5a0f14") -> Dictionary:
	var R = Node3D.new()
	var body = mat("#f2f2f2" if police else col, 0.35, 0.4)
	var body2 = mat("#101010" if police else col, 0.35, 0.4)
	var chrome = mat("#d8d8dc", 0.15, 1.0)
	var rubber = mat("#0c0c0c", 0.9)
	var glass = mat("#1a2430", 0.05, 0.3, false, 0.45)
	var trim = mat("#1a1a1a", 0.6)
	# spodní karoserie s ostrými hranami (typické 80s)
	box(R, Vector3(1.98, 0.5, 5.3), Vector3(0, 0.6, 0), body2 if police else body)
	if police:
		box(R, Vector3(2.0, 0.42, 1.9), Vector3(0, 0.62, 0.15), body)   # bílé dveře
	box(R, Vector3(1.96, 0.1, 1.55), Vector3(0, 0.9, -1.85), body2 if police else body)   # kapota
	box(R, Vector3(0.05, 0.02, 1.5), Vector3(0, 0.96, -1.85), trim)   # rýha kapoty
	box(R, Vector3(1.96, 0.1, 1.15), Vector3(0, 0.9, 2.05), body2 if police else body)    # kufr
	# kabina: sloupky + střecha + skla
	box(R, Vector3(1.78, 0.07, 2.05), Vector3(0, 1.48, 0.3), body if police else body)
	for sx in [-0.86, 0.86]:
		box(R, Vector3(0.07, 0.62, 0.08), Vector3(sx, 1.17, -0.95), body, Vector3(-0.62, 0, 0))   # A sloupek
		box(R, Vector3(0.07, 0.55, 0.1), Vector3(sx, 1.2, 0.3), body)                            # B sloupek
		box(R, Vector3(0.07, 0.6, 0.08), Vector3(sx, 1.18, 1.45), body, Vector3(0.55, 0, 0))     # C sloupek
		box(R, Vector3(0.02, 0.5, 2.3), Vector3(sx, 1.18, 0.25), glass)                          # boční skla
	box(R, Vector3(1.72, 0.02, 0.75), Vector3(0, 1.18, -0.98), glass, Vector3(-0.95, 0, 0))     # čelní sklo
	box(R, Vector3(1.72, 0.02, 0.7), Vector3(0, 1.18, 1.5), glass, Vector3(0.9, 0, 0))          # zadní sklo
	# chromované nárazníky, maska, světla
	for z in [-2.7, 2.7]:
		box(R, Vector3(2.04, 0.16, 0.16), Vector3(0, 0.45, z), chrome)
		box(R, Vector3(0.25, 0.12, 0.08), Vector3(-0.6, 0.45, z + sign(z) * 0.1), rubber)
		box(R, Vector3(0.25, 0.12, 0.08), Vector3(0.6, 0.45, z + sign(z) * 0.1), rubber)
	box(R, Vector3(1.0, 0.26, 0.04), Vector3(0, 0.68, -2.66), chrome)
	for i in 7:
		box(R, Vector3(0.9, 0.018, 0.05), Vector3(0, 0.58 + i * 0.033, -2.67), trim)
	var hl_m = mat("#fff6d8", 0.2, 0.0, true)
	for sx in [-0.78, -0.58, 0.58, 0.78]:
		box(R, Vector3(0.17, 0.14, 0.04), Vector3(sx, 0.7, -2.665), hl_m)    # čtyři hranatá světla
		box(R, Vector3(0.2, 0.17, 0.03), Vector3(sx, 0.7, -2.655), chrome)
	for sx in [-0.88, 0.88]:
		box(R, Vector3(0.12, 0.1, 0.04), Vector3(sx, 0.52, -2.665), mat("#ff9a20", 0.3, 0.0, true))   # blinkry
	var tl_m = mat("#d01010", 0.3, 0.0, true)
	box(R, Vector3(0.6, 0.18, 0.04), Vector3(-0.62, 0.72, 2.665), tl_m)
	box(R, Vector3(0.6, 0.18, 0.04), Vector3(0.62, 0.72, 2.665), tl_m)
	box(R, Vector3(0.5, 0.12, 0.04), Vector3(0, 0.72, 2.66), trim)
	var plate = box(R, Vector3(0.52, 0.16, 0.02), Vector3(0, 0.62, 2.68), mat("#f0f0e0"))
	label(R, "POLICE 07" if police else "VOX 1997", 30, "#1030a0", Vector3(0, 0.62, 2.695), Vector3(0, 0, 0))
	# boční lišty, kliky, zrcátka, rýhy dveří
	for sx in [-1.0, 1.0]:
		box(R, Vector3(0.02, 0.05, 5.0), Vector3(sx * 0.995, 0.72, 0), chrome)
		box(R, Vector3(0.015, 0.45, 0.015), Vector3(sx * 0.995, 0.65, -0.75), trim)
		box(R, Vector3(0.015, 0.45, 0.015), Vector3(sx * 0.995, 0.65, 0.35), trim)
		box(R, Vector3(0.015, 0.45, 0.015), Vector3(sx * 0.995, 0.65, 1.35), trim)
		box(R, Vector3(0.03, 0.04, 0.16), Vector3(sx * 1.0, 0.8, -0.3), chrome)
		box(R, Vector3(0.03, 0.04, 0.16), Vector3(sx * 1.0, 0.8, 0.8), chrome)
		box(R, Vector3(0.14, 0.1, 0.06), Vector3(sx * 1.05, 0.98, -0.85), chrome)
		# podběhy + kola s chromovými poklicemi
		for z in [-1.65, 1.65]:
			box(R, Vector3(0.04, 0.2, 0.95), Vector3(sx * 0.99, 0.82, z), trim)
			cyl(R, 0.36, 0.26, Vector3(sx * 0.86, 0.36, z), rubber, Vector3(0, 0, PI / 2), -1.0, 20)
			cyl(R, 0.22, 0.02, Vector3(sx * 1.0, 0.36, z), chrome, Vector3(0, 0, PI / 2), -1.0, 16)
			cyl(R, 0.06, 0.03, Vector3(sx * 1.01, 0.36, z), trim, Vector3(0, 0, PI / 2), -1.0, 10)
	# interiér: palubka s budíky, volant (vlevo), sedačky
	box(R, Vector3(1.8, 0.22, 0.45), Vector3(0, 1.0, -0.7), mat("#2a1e18", 0.7))
	for gx in [-0.56, -0.34]:
		cyl(R, 0.05, 0.01, Vector3(gx, 1.05, -0.475), mat("#0a3a20", 0.5), Vector3(PI / 2, 0, 0), -1.0, 12)
	box(R, Vector3(0.24, 0.05, 0.08), Vector3(0, 1.22, -0.62), mat("#202020", 0.4))   # zpětné zrcátko
	var sw = MeshInstance3D.new()
	var tor = TorusMesh.new()
	tor.inner_radius = 0.16
	tor.outer_radius = 0.19
	sw.mesh = tor
	sw.material_override = trim
	sw.position = Vector3(-0.45, 1.0, -0.38)
	sw.rotation = Vector3(PI / 2 - 0.45, 0, 0)
	R.add_child(sw)
	for sx in [-0.45, 0.45]:
		box(R, Vector3(0.6, 0.15, 0.6), Vector3(sx, 0.75, 0.05), mat("#4a3020", 0.9))
		box(R, Vector3(0.6, 0.6, 0.12), Vector3(sx, 1.05, 0.38), mat("#4a3020", 0.9))
	box(R, Vector3(1.6, 0.15, 0.6), Vector3(0, 0.75, 1.05), mat("#4a3020", 0.9))
	box(R, Vector3(1.6, 0.55, 0.12), Vector3(0, 1.0, 1.38), mat("#4a3020", 0.9))
	var d = {"root": R, "lights": []}
	if police:
		label(R, "POLICE", 60, "#101010", Vector3(1.012, 0.65, 0.15), Vector3(0, PI / 2, 0))
		label(R, "POLICE", 60, "#101010", Vector3(-1.012, 0.65, 0.15), Vector3(0, -PI / 2, 0))
		box(R, Vector3(1.3, 0.1, 0.3), Vector3(0, 1.56, 0.25), trim)
		var lr = box(R, Vector3(0.6, 0.14, 0.28), Vector3(-0.33, 1.65, 0.25), mat("#ff1818", 0.3, 0.0, true))
		var lb = box(R, Vector3(0.6, 0.14, 0.28), Vector3(0.33, 1.65, 0.25), mat("#2040ff", 0.3, 0.0, true))
		box(R, Vector3(0.1, 0.06, 0.06), Vector3(1.05, 1.0, -0.7), chrome)   # bodové světlo
		d["bar"] = [lr, lb]
	# přední reflektory (světlo)
	for sx in [-0.65, 0.65]:
		var s = SpotLight3D.new()
		s.light_color = Color("#fff0c8")
		s.light_energy = 3.0
		s.spot_range = 28
		s.spot_angle = 28
		s.position = Vector3(sx, 0.7, -2.75)
		s.rotation = Vector3(-0.08, 0, 0)
		R.add_child(s)
		d.lights.append(s)
	return d

## dům čelem k +z (ulice), na pozemku ~14 x 16
static func house(p: Node3D, pos: Vector3, rot_y: float, seed_: int) -> Node3D:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_
	var H = Node3D.new()
	H.position = pos
	H.rotation.y = rot_y
	p.add_child(H)
	var siding = ["#7a8a9a", "#9a8a6a", "#6a7a6a", "#a07a6a", "#8a8a8a", "#6a6a8a", "#b0a080"][rng.randi() % 7]
	var trimc = "#e8e4d8"
	var sm = mat(siding, 0.9)
	var sline = mat(Color(siding).darkened(0.25).to_html(false), 0.9)
	var tm = mat(trimc, 0.7)
	var roof_m = mat(["#2a2420", "#3a2a24", "#24282e", "#3a1e1a"][rng.randi() % 4], 0.95)
	var two := rng.randf() < 0.55
	var W := rng.randf_range(7.5, 9.5)
	var Dp := 7.0
	var h1 := 3.0
	var hh := h1 * (2.0 if two else 1.0)
	# trávník, chodník k domu, příjezdovka
	box(H, Vector3(14, 0.06, 16), Vector3(0, 0.03, 1.5), mat("#1e3018", 1.0))
	box(H, Vector3(1.2, 0.08, 5.2), Vector3(0, 0.04, 6.4), mat("#6a6660", 0.95))
	box(H, Vector3(3.2, 0.07, 7.0), Vector3(W / 2 + 2.2, 0.04, 5.8), mat("#3a3836", 0.95))
	# základ + stěny
	box(H, Vector3(W + 0.2, 0.5, Dp + 0.2), Vector3(0, 0.25, 0), mat("#5a5550", 0.95))
	box(H, Vector3(W, hh, Dp), Vector3(0, 0.5 + hh / 2, 0), sm)
	# vodorovné obložení (siding) vpředu
	var n_lines := int(hh / 0.28)
	for i in n_lines:
		box(H, Vector3(W + 0.02, 0.025, 0.02), Vector3(0, 0.6 + i * 0.28, Dp / 2 + 0.01), sline)
	# rohové lišty
	for sx in [-1, 1]:
		box(H, Vector3(0.14, hh, 0.14), Vector3(sx * W / 2, 0.5 + hh / 2, Dp / 2), tm)
	# střecha (sedlová, štít do ulice nebo bokem)
	var gable_front := rng.randf() < 0.5
	var pr = MeshInstance3D.new()
	var pm = PrismMesh.new()
	var rh := rng.randf_range(2.0, 2.8)
	pm.size = Vector3((W + 0.8) if not gable_front else (Dp + 0.8), rh, (Dp + 0.9) if not gable_front else (W + 0.9))
	pr.mesh = pm
	pr.material_override = roof_m
	pr.position = Vector3(0, 0.5 + hh + rh / 2, 0)
	pr.rotation.y = 0.0 if not gable_front else PI / 2
	if not gable_front:
		pr.rotation.y = PI / 2
		pm.size = Vector3(Dp + 0.9, rh, W + 0.8)
	else:
		pr.rotation.y = 0.0
		pm.size = Vector3(W + 0.8, rh, Dp + 0.9)
	H.add_child(pr)
	if gable_front:
		# trojúhelníkový štít se siding barvou + okénko
		var gm = MeshInstance3D.new()
		var gp = PrismMesh.new()
		gp.size = Vector3(W, rh * 0.95, 0.1)
		gm.mesh = gp
		gm.material_override = sm
		gm.position = Vector3(0, 0.5 + hh + rh * 0.47, Dp / 2 + 0.05)
		H.add_child(gm)
		_window(H, Vector3(0, 0.5 + hh + rh * 0.35, Dp / 2 + 0.1), Vector2(0.7, 0.6), rng, tm, false)
	# komín z cihel
	var chx = rng.randf_range(-W / 3, W / 3)
	box(H, Vector3(0.7, rh + 1.5, 0.7), Vector3(chx, 0.5 + hh + (rh + 1.5) / 2 - 0.3, -1.5), mat("#6a2a1e", 0.95))
	box(H, Vector3(0.8, 0.12, 0.8), Vector3(chx, 0.5 + hh + rh + 0.95, -1.5), mat("#4a4a48", 0.9))
	# vchodové dveře + veranda
	var dx := rng.randf_range(-1.2, 1.2) if two else 0.0
	box(H, Vector3(1.1, 2.15, 0.08), Vector3(dx, 1.58, Dp / 2 + 0.04), tm)
	box(H, Vector3(0.9, 2.0, 0.06), Vector3(dx, 1.52, Dp / 2 + 0.08), mat(["#6a1010", "#102a4a", "#1a3a1a", "#2a1a10"][rng.randi() % 4], 0.6))
	box(H, Vector3(0.06, 0.06, 0.06), Vector3(dx + 0.32, 1.45, Dp / 2 + 0.13), mat("#d0b040", 0.3, 1.0))
	box(H, Vector3(0.5, 0.25, 0.03), Vector3(dx, 2.3, Dp / 2 + 0.1), mat("#ffe0a0", 0.3, 0.0, rng.randf() < 0.5))
	var porch_w := minf(W - 0.4, rng.randf_range(4.0, 7.0))
	box(H, Vector3(porch_w, 0.15, 2.2), Vector3(dx * 0.5, 0.55, Dp / 2 + 1.1), mat("#5a4a3a", 0.9))
	for i in 3:
		box(H, Vector3(1.4, 0.15, 0.3), Vector3(dx, 0.42 - i * 0.15, Dp / 2 + 2.35 + i * 0.3), mat("#6a6660", 0.95))
	box(H, Vector3(porch_w + 0.3, 0.12, 2.5), Vector3(dx * 0.5, 3.2, Dp / 2 + 1.15), roof_m)
	for i in 4:
		var px = dx * 0.5 - porch_w / 2 + 0.15 + i * (porch_w - 0.3) / 3.0
		box(H, Vector3(0.14, 2.6, 0.14), Vector3(px, 1.9, Dp / 2 + 2.1), tm)
	# zábradlí verandy
	for sx in [-1, 1]:
		var rx = dx * 0.5 + sx * (porch_w / 2 - (porch_w / 2 - 0.9) / 2 - 0.0)
		var rw = porch_w / 2 - 0.9
		if rw > 0.4:
			box(H, Vector3(rw, 0.06, 0.06), Vector3(dx * 0.5 + sx * (0.9 + rw / 2), 1.5, Dp / 2 + 2.1), tm)
			for j in int(rw / 0.18):
				box(H, Vector3(0.03, 0.85, 0.03), Vector3(dx * 0.5 + sx * (0.95 + j * 0.18), 1.05, Dp / 2 + 2.1), tm)
	# okna v přízemí a patře
	for fl in (2 if two else 1):
		var y = 0.5 + fl * h1 + 1.55
		for wx in [-W / 2 + 1.4, W / 2 - 1.4] + ([dx] if fl == 1 else []):
			if fl == 0 and absf(wx - dx) < 1.4:
				continue
			_window(H, Vector3(wx, y, Dp / 2 + 0.06), Vector2(1.1, 1.3), rng, tm, true)
	# boční okno
	_window(H, Vector3(W / 2 + 0.06, 2.05, 0.5), Vector2(1.0, 1.2), rng, tm, false, PI / 2)
	# garáž
	if rng.randf() < 0.6:
		var gx = W / 2 + 2.2
		box(H, Vector3(3.6, 2.8, 6), Vector3(gx, 1.4, -0.5), sm)
		box(H, Vector3(3.9, 0.2, 6.4), Vector3(gx, 2.9, -0.5), roof_m)
		box(H, Vector3(2.8, 2.2, 0.06), Vector3(gx, 1.1, 2.53), mat("#d8d4c8", 0.7))
		for i in 4:
			box(H, Vector3(2.8, 0.03, 0.03), Vector3(gx, 0.3 + i * 0.55, 2.57), mat("#a8a498", 0.7))
	# plot, schránka, keře, strom
	for i in 24:
		var fx = -7 + i * 0.58
		if absf(fx) < 0.8 or (fx > W / 2 + 0.6 and fx < W / 2 + 3.8):
			continue
		box(H, Vector3(0.09, 0.9, 0.04), Vector3(fx, 0.45, 9.2), tm)
		box(H, Vector3(0.05, 0.05, 0.05), Vector3(fx, 0.92, 9.2), tm)
	box(H, Vector3(14, 0.06, 0.04), Vector3(0, 0.7, 9.21), tm)
	box(H, Vector3(14, 0.06, 0.04), Vector3(0, 0.25, 9.21), tm)
	box(H, Vector3(0.08, 1.1, 0.08), Vector3(1.3, 0.55, 9.6), mat("#3a2a1a"))
	var mb = box(H, Vector3(0.22, 0.24, 0.48), Vector3(1.3, 1.2, 9.6), mat(["#202428", "#5a1010", "#1a3a5a"][rng.randi() % 3], 0.4, 0.5))
	box(H, Vector3(0.02, 0.18, 0.05), Vector3(1.42, 1.32, 9.5), mat("#c01010"))
	for i in rng.randi_range(2, 4):
		sph(H, rng.randf_range(0.45, 0.7), Vector3(rng.randf_range(-W / 2, W / 2), 0.45, Dp / 2 + 0.6), mat("#16280e", 1.0), 0.8)
	if rng.randf() < 0.75:
		var tx = rng.randf_range(-5.5, -3.5)
		var tz = rng.randf_range(6.0, 8.0)
		cyl(H, 0.18, 3.2, Vector3(tx, 1.6, tz), mat("#2a1c12", 1.0), Vector3.ZERO, 0.26)
		for k in 4:
			sph(H, rng.randf_range(1.1, 1.6), Vector3(tx + rng.randf_range(-0.7, 0.7), rng.randf_range(3.4, 4.6), tz + rng.randf_range(-0.7, 0.7)), mat(["#13240c", "#1a2e10", "#0f1e0a"][k % 3], 1.0), 0.85)
	# světlo na verandě
	if rng.randf() < 0.5:
		var l = OmniLight3D.new()
		l.light_color = Color("#ffc880")
		l.light_energy = 1.2
		l.omni_range = 5.5
		l.position = Vector3(dx, 2.6, Dp / 2 + 1.0)
		H.add_child(l)
	return H

static func _window(H: Node3D, c: Vector3, sz: Vector2, rng, tm: Material, shutters: bool, ry := 0.0) -> void:
	var W = Node3D.new()
	W.position = c
	W.rotation.y = ry
	H.add_child(W)
	var lit: bool = rng.randf() < 0.3
	var gl = mat(["#ffd890", "#ffc070", "#a0c0ff"][rng.randi() % 3], 0.3, 0.0, true) if lit else mat("#0c1018", 0.1, 0.4)
	box(W, Vector3(sz.x + 0.2, sz.y + 0.2, 0.06), Vector3.ZERO, tm)
	box(W, Vector3(sz.x, sz.y, 0.04), Vector3(0, 0, 0.02), gl)
	box(W, Vector3(0.05, sz.y, 0.03), Vector3(0, 0, 0.05), tm)
	box(W, Vector3(sz.x, 0.05, 0.03), Vector3(0, 0, 0.05), tm)
	box(W, Vector3(sz.x + 0.35, 0.08, 0.16), Vector3(0, -sz.y / 2 - 0.12, 0.06), tm)
	if shutters:
		var sc = mat(["#1a2a1a", "#2a1414", "#14202e", "#1a1a1a"][rng.randi() % 4], 0.8)
		for sx in [-1, 1]:
			box(W, Vector3(0.38, sz.y + 0.1, 0.04), Vector3(sx * (sz.x / 2 + 0.32), 0, 0.03), sc)
			for i in 6:
				box(W, Vector3(0.32, 0.02, 0.02), Vector3(sx * (sz.x / 2 + 0.32), -sz.y / 2 + 0.15 + i * sz.y / 6.0, 0.06), mat("#0a0a0a"))

## celá ulice: silnice podél osy z (jede se do -z), domy po obou stranách
static func build_street(p: Node3D, length := 220.0) -> void:
	var asphalt = mat("#1a1a1c", 0.95)
	box(p, Vector3(8, 0.04, length), Vector3(0, 0, -length / 2 + 20), asphalt)
	for i in int(length / 6):
		box(p, Vector3(0.12, 0.05, 2.5), Vector3(-0.1, 0.01, 18 - i * 6), mat("#d8b020", 0.6))
		box(p, Vector3(0.12, 0.05, 2.5), Vector3(0.1, 0.01, 18 - i * 6), mat("#d8b020", 0.6))
	for s in [-1, 1]:
		box(p, Vector3(0.3, 0.18, length), Vector3(s * 4.15, 0.09, -length / 2 + 20), mat("#8a8680", 0.9))   # obrubník
		box(p, Vector3(1.0, 0.04, length), Vector3(s * 4.8, 0.02, -length / 2 + 20), mat("#1e3018", 1.0))     # pruh trávy
		box(p, Vector3(1.6, 0.12, length), Vector3(s * 6.1, 0.06, -length / 2 + 20), mat("#6a6662", 0.95))   # chodník
		for i in int(length / 2):
			box(p, Vector3(1.6, 0.13, 0.03), Vector3(s * 6.1, 0.06, 18 - i * 2), mat("#4a4644", 0.95))
		# pouliční lampy
		for i in int(length / 24):
			var z = 12 - i * 24 - (12 if s > 0 else 0)
			cyl(p, 0.07, 5.5, Vector3(s * 4.7, 2.75, z), mat("#2a2c2e", 0.5, 0.6), Vector3.ZERO, 0.1, 8)
			box(p, Vector3(1.4, 0.07, 0.07), Vector3(s * 4.1, 5.45, z), mat("#2a2c2e", 0.5, 0.6))
			box(p, Vector3(0.5, 0.16, 0.3), Vector3(s * 3.5, 5.35, z), mat("#2a2c2e", 0.5, 0.6))
			box(p, Vector3(0.4, 0.04, 0.24), Vector3(s * 3.5, 5.26, z), mat("#ffc070", 0.2, 0.0, true))
			var L = OmniLight3D.new()
			L.light_color = Color("#ffb860")
			L.light_energy = 2.2
			L.omni_range = 13
			L.position = Vector3(s * 3.5, 5.0, z)
			p.add_child(L)
		# hydranty
		for i in int(length / 40):
			var hz = 4 - i * 40 + s * 7
			cyl(p, 0.14, 0.6, Vector3(s * 4.6, 0.3, hz), mat("#c01810", 0.5), Vector3.ZERO, -1.0, 10)
			sph(p, 0.15, Vector3(s * 4.6, 0.62, hz), mat("#c01810", 0.5))
		# domy
		var n = int(length / 16)
		for i in n:
			house(p, Vector3(s * 15.0, 0, 14 - i * 16), -s * PI / 2, 1000 + i * 2 + (1 if s > 0 else 0))
	# zaparkovaná auta u krajnice
	for i in 4:
		var c = car(false, ["#1a3a5a", "#d0c8a0", "#2a2a2a", "#4a5a3a"][i])
		c.root.position = Vector3(3.0 * (1 if i % 2 else -1), 0, -20 - i * 42)
		for l in c.lights:
			l.visible = false
		p.add_child(c.root)
	# značka ulice
	cyl(p, 0.04, 2.8, Vector3(-4.7, 1.4, 16), mat("#5a5a5a", 0.4, 0.8), Vector3.ZERO, -1.0, 6)
	box(p, Vector3(1.4, 0.24, 0.03), Vector3(-4.7, 2.7, 16), mat("#10602a", 0.5))
	label(p, "ELM ST", 60, "#ffffff", Vector3(-4.7, 2.7, 16.02))
	box(p, Vector3(0.6, 0.6, 0.03), Vector3(-4.7, 2.1, 16), mat("#e0e0e0", 0.5))
	label(p, "SPEED\nLIMIT\n25", 40, "#101010", Vector3(-4.7, 2.1, 16.02))
