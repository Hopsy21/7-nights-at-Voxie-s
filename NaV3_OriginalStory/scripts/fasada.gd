extends Node3D
## Moderní průčelí Frights & Hides: černé obklady, velká skla, betonová římsa a neon.
## Skládá se z panelů, které se při požáru utrhnou, spadnou a zůstanou ležet na zemi.
signal hit(pos: Vector3, w: float)
const Z := 10.25
var P := []            # [uzel, výchozí poloha, čas pádu, rychlost ven, otáčení, poloha na zemi]
var t := -1.0
var signs := []
var mat := StandardMaterial3D.new()
var gmat := StandardMaterial3D.new()
var rng := RandomNumberGenerator.new()
func build() -> Node3D:
	rng.seed = 2024
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.62
	gmat.vertex_color_use_as_albedo = true
	gmat.vertex_color_is_srgb = true
	gmat.roughness = 0.08
	gmat.metallic = 0.45
	var x = -22.4
	var i = 0
	while x < 19.4:
		var w = 2.1
		var door = x < -10.9 and x + w > -10.9 or x < -9.1 and x + w > -9.1
		if absf(x + w / 2 + 10.0) < 1.2:      # vchod uprostřed panelu
			_panel(x, w, 2.55, 3.35, [["#17161c", 0], ["#c03028", 1]], i)
		else:
			_glass(x, w, 0.0, 3.35, i, not door)
		_panel(x, w, 3.35, 4.45, [["#2b2a33" if i % 2 else "#24232b", 0]], i)
		_panel(x, w, 4.45, 5.35, [["#8d8a92", 2]], i)
		x += w
		i += 1
	# stříška nad vchodem
	var c = _piece(Vector3(-10, 2.72, Z + 0.85), [[Vector3.ZERO, Vector3(4.4, 0.16, 1.9), "#1a1a20"], [Vector3(0, -0.09, 0.9), Vector3(4.4, 0.05, 0.08), "#ff4038"]], false)
	P.append([c, c.position, 5.2, 0.5, Vector3(0.8, 0.1, 0.4), 0.1])
	for s in [-1, 1]:
		var k = _piece(Vector3(-10 + s * 2.0, 1.32, Z + 1.6), [[Vector3.ZERO, Vector3(0.12, 2.64, 0.12), "#3a3a42"]], false)
		P.append([k, k.position, 5.0, 0.7, Vector3(1.1, 0, 0.5 * s), 0.08])
	# hlavní neon na rámu: padá poslední
	var sg = _piece(Vector3(-6.4, 6.15, Z - 0.05), [[Vector3(0, -0.62, 0), Vector3(9.8, 0.1, 0.12), "#33333b"], [Vector3(-4.2, -0.85, 0), Vector3(0.1, 0.5, 0.1), "#33333b"], [Vector3(0, -0.85, 0), Vector3(0.1, 0.5, 0.1), "#33333b"], [Vector3(4.2, -0.85, 0), Vector3(0.1, 0.5, 0.1), "#33333b"]], false)
	for q in [["FRIGHTS & HIDES", 210, "#ff3a30", 0.12, "#4a0400"], ["RELICS OF VOXIE'S  ·  WALK-THROUGH HORROR", 46, "#7dff8a", -0.42, "#06200a"]]:
		var l = Label3D.new()
		l.text = q[0]
		l.font_size = q[1]
		l.pixel_size = 0.005
		l.outline_size = 14
		l.modulate = Color(q[2])
		l.outline_modulate = Color(q[4])
		l.position = Vector3(0, q[3], 0.09)
		sg.add_child(l)
		signs.append([l, Color(q[2])])
	P.append([sg, sg.position, 7.4, 1.5, Vector3(0.9, 0.05, 0.16), 0.5])
	return self
func _glass(x: float, w: float, y0: float, y1: float, i: int, lit: bool) -> void:
	var c = Vector3(x + w / 2, (y0 + y1) / 2, Z)
	var h = y1 - y0
	var warm = lit and i % 3 == 1
	var n = _piece(c, [[Vector3(0, -h / 2 + 0.22, 0), Vector3(w - 0.02, 0.44, 0.26), "#1c1b21"], [Vector3(-w / 2 + 0.05, 0, 0.02), Vector3(0.1, h, 0.3), "#101014"], [Vector3(0, h / 2 - 0.05, 0.02), Vector3(w, 0.1, 0.3), "#101014"], [Vector3(0, 0.28, 0.02), Vector3(w, 0.05, 0.22), "#101014"]], false)
	var g = _piece(Vector3(0, 0.2, 0), [[Vector3.ZERO, Vector3(w - 0.12, h - 0.5, 0.06), "#3a2440" if warm else "#121c26"]], true)
	n.add_child(g)
	if warm:        # plakáty ve výloze
		var l = Label3D.new()
		l.text = ["DARE TO ENTER", "OPEN 10 PM", "HE IS WATCHING"][i / 3 % 3]
		l.font_size = 44
		l.modulate = Color("#ff7a50")
		l.position = Vector3(0, 0.75, 0.06)
		n.add_child(l)
		signs.append([l, l.modulate])
	P.append([n, c, rng.randf_range(2.2, 6.2), rng.randf_range(0.4, 1.5), Vector3(rng.randf_range(0.7, 1.4), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.5, 0.5)), 0.13])
func _panel(x: float, w: float, y0: float, y1: float, st: Array, i: int) -> void:
	var h = y1 - y0
	var c = Vector3(x + w / 2, (y0 + y1) / 2, Z)
	var b = [[Vector3.ZERO, Vector3(w - 0.03, h - 0.03, 0.26 if st[0][1] < 2 else 0.5), st[0][0]]]
	if st[0][1] == 2:
		b.append([Vector3(0, -h / 2 + 0.06, 0.26), Vector3(w, 0.05, 0.04), "#e0382e"])
		b.append([Vector3(0, h / 2, 0), Vector3(w + 0.01, 0.1, 0.62), "#5d5b63"])
	else:
		for k in 3:
			b.append([Vector3(0, -h / 2 + h * (k + 1) / 4.0, 0.135), Vector3(w - 0.05, 0.02, 0.012), "#0d0d11"])
	var n = _piece(c, b, false)
	P.append([n, c, rng.randf_range(2.6, 5.4) + (1.2 if y0 > 4 else 0.4), rng.randf_range(0.6, 2.6), Vector3(rng.randf_range(0.6, 2.2), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.8, 0.8)), 0.15])
func _piece(pos: Vector3, boxes: Array, glass: bool) -> MeshInstance3D:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in boxes:
		var bm = BoxMesh.new()
		bm.size = q[1]
		var a = bm.get_mesh_arrays()
		var col = Color(q[2])
		for k in a[Mesh.ARRAY_INDEX]:
			st.set_color(col)
			st.set_normal(a[Mesh.ARRAY_NORMAL][k])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][k] + q[0])
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = gmat if glass else mat
	mi.position = pos
	if not glass:
		add_child(mi)
	return mi
func reset() -> void:
	t = -1.0
	for q in P:
		q[0].position = q[1]
		q[0].rotation = Vector3.ZERO
	for s in signs:
		s[0].modulate = s[1]
	mat.albedo_color = Color.WHITE
func set_t(v: float) -> void:
	var old = t
	t = v
	mat.albedo_color = Color.WHITE.lerp(Color("#5a5048"), clampf(v / 6.0, 0, 1))
	for q in P:
		var u = v - q[2]
		var n: Node3D = q[0]
		if u <= 0:
			n.position = q[1]
			n.rotation = Vector3(0.05 * clampf(1.0 + u, 0, 1), 0, 0)       # před pádem se vyboulí
			continue
		var tl = sqrt(maxf(0.0, q[1].y - q[5]) / 4.9)
		var s = minf(u, tl)
		n.position = Vector3(q[1].x, maxf(q[5], q[1].y - 4.9 * s * s), q[1].z + q[3] * s)
		var k = clampf((u - tl) / 0.22, 0, 1)
		var spin = q[4] * s * 1.6 + Vector3(0.05, 0, 0)
		var flat_ = Vector3(PI / 2 - 0.05 * q[3], q[4].y, q[4].z * 0.15) if n.position.y < 1.0 and q[5] < 0.4 else Vector3(0.5, q[4].y, 0.1)
		n.rotation = spin.lerp(flat_, k)
		if old - q[2] < tl and u >= tl:
			hit.emit(n.position, 1.0 if q[5] > 0.4 else 0.55)
	for s in signs:
		s[0].modulate = s[1] * (1.0 if v < 1.0 or (v < 7.3 and randf() > 0.35) else 0.12)
		s[0].modulate.a = 1.0
