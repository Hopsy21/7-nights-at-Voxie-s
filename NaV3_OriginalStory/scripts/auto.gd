extends RefCounted
## Auto hlídače: stejný americký sedan, kterým se jelo v předchozích dílech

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
