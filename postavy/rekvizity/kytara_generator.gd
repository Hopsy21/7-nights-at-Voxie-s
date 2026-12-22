extends Node3D
const OUT = "/tmp/claude-0/s/828822512574/sq2/kytara/"
var root: Node3D
func mat(c: Color, rough := 0.35, met := 0.12, cc := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met; m.metallic_specular = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cc: m.clearcoat_enabled = true; m.clearcoat = 1.0; m.clearcoat_roughness = 0.08
	return m
func add(mesh: Mesh, n: String, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi = MeshInstance3D.new(); mi.name = n; mi.mesh = mesh; mi.transform = xf; root.add_child(mi); mi.owner = root; return mi
func box(s: Vector3, m) -> BoxMesh:
	var b = BoxMesh.new(); b.size = s; b.material = m; return b
func cyl(r1: float, r2: float, h: float, m, seg := 24) -> CylinderMesh:
	var c = CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = seg; c.material = m; return c
# extrude a 2D outline with rounded edge (bevel) -> front face at +z
func extrude(poly: PackedVector2Array, depth: float, bev: float, m: Material) -> ArrayMesh:
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(m)
	var n = poly.size()
	# inset rings for bevel
	var rings = []
	var steps = 5
	for k in steps + 1:
		var t = float(k) / steps; var ang = t * PI / 2
		var ins = bev * (1.0 - cos(ang)); var z = depth / 2 - bev + bev * sin(ang)
		rings.append([offset(poly, -ins), z])
	var all = []
	for k in range(steps, -1, -1): all.append([rings[k][0], -rings[k][1]])
	for k in steps + 1: all.append(rings[k])
	for r in all.size() - 1:
		var A = all[r]; var B = all[r + 1]
		for i in n:
			var j = (i + 1) % n
			var a0 = Vector3(A[0][i].x, A[0][i].y, A[1]); var a1 = Vector3(A[0][j].x, A[0][j].y, A[1])
			var b0 = Vector3(B[0][i].x, B[0][i].y, B[1]); var b1 = Vector3(B[0][j].x, B[0][j].y, B[1])
			for p in [a0, b0, a1, a1, b0, b1]: st.add_vertex(p)
	for side in [1, -1]:
		var top = rings[steps][0]
		var tri = Geometry2D.triangulate_polygon(top)
		for t in range(0, tri.size(), 3):
			var idx = [tri[t], tri[t + 1], tri[t + 2]] if side > 0 else [tri[t], tri[t + 2], tri[t + 1]]
			for q in idx: st.add_vertex(Vector3(top[q].x, top[q].y, side * depth / 2))
	st.generate_normals()
	return st.commit()
func offset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	if abs(d) < 1e-5: return poly
	var c = Vector2.ZERO
	for v in poly: c += v
	c /= poly.size()
	var out = PackedVector2Array()
	for v in poly: out.append(v + (v - c).normalized() * d)
	return out
func _unused_offset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var r = Geometry2D.offset_polygon(poly, d, Geometry2D.JOIN_ROUND)
	if r.size() == 0: return poly
	return resample(r[0], poly.size())
func resample(p: PackedVector2Array, n: int) -> PackedVector2Array:
	# resample closed polyline to n points, aligned by angle from centroid
	var c = Vector2.ZERO
	for v in p: c += v
	c /= p.size()
	var out = PackedVector2Array()
	for i in n:
		var a = float(i) / n * TAU
		var best = p[0]; var bd = 1e9
		for v in p:
			var dd = abs(wrapf((v - c).angle() - a, -PI, PI))
			if dd < bd: bd = dd; best = v
		out.append(best)
	return out
func body_outline() -> PackedVector2Array:
	var cp = [Vector2(0, -0.25), Vector2(0.17, -0.225), Vector2(0.25, -0.11), Vector2(0.23, 0.01), Vector2(0.175, 0.075), Vector2(0.19, 0.16), Vector2(0.16, 0.25), Vector2(0.105, 0.245), Vector2(0.065, 0.15), Vector2(0.0, 0.125),
		Vector2(-0.065, 0.15), Vector2(-0.11, 0.27), Vector2(-0.175, 0.295), Vector2(-0.215, 0.2), Vector2(-0.185, 0.08), Vector2(-0.235, 0.0), Vector2(-0.25, -0.11), Vector2(-0.17, -0.225)]
	var pts = PackedVector2Array(); var n = cp.size()
	for i in n:
		var p0 = cp[(i - 1 + n) % n]; var p1 = cp[i]; var p2 = cp[(i + 1) % n]; var p3 = cp[(i + 2) % n]
		for k in 8:
			var t = k / 8.0; var t2 = t * t; var t3 = t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	pts.reverse()
	return pts
func build() -> Node3D:
	root = Node3D.new(); root.name = "Guitar"
	var body_m = mat(Color(0.07, 0.42, 0.85), 0.18, 0.12, true)
	var mint_m = mat(Color(0.05, 0.85, 0.6), 0.25, 0.12, true)
	var lime_m = mat(Color(0.55, 0.95, 0.3), 0.3, 0.12)
	var D = 0.055
	var bo = body_outline()
	add(extrude(bo, D, 0.014, body_m), "body")
	# pickguard (cream, glittery look) and racing stripes
	var pgp = PackedVector2Array()
	for i in 60:
		var a = float(i) / 60 * TAU
		pgp.append(Vector2(-0.03 + cos(a) * 0.12 * (1.0 + 0.12 * sin(a * 2.0)), -0.03 + sin(a) * 0.15))
	pgp.reverse()
	var pgc = [pgp]
	add(extrude(pgp, 0.004, 0.0015, lime_m), "pickguard", Transform3D(Basis(), Vector3(0, 0, D / 2 + 0.002)))
	# polka dots on body
	var dots_m = mat(Color(0.05, 0.85, 0.6), 0.25, 0.12)
	var rng = RandomNumberGenerator.new(); rng.seed = 11
	for cpos in [Vector2(-0.19, -0.08), Vector2(-0.17, 0.2), Vector2(0.06, -0.2), Vector2(0.2, -0.02), Vector2(0.15, 0.2), Vector2(-0.12, -0.2)]:
		for k in 3:
			var p = cpos + Vector2([-0.015, 0.016, -0.002][k], [0.01, 0.006, -0.018][k])
			add(cyl(0.011, 0.011, 0.002, dots_m, 16), "dot", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(p.x, p.y, D / 2 + 0.001)))
	# pickups
	var chrome = mat(Color(0.85, 0.86, 0.9), 0.15, 0.95)
	var blk = mat(Color(0.08, 0.08, 0.1), 0.4, 0.1)
	for py in [0.02, -0.09]:
		add(box(Vector3(0.09, 0.03, 0.012), blk), "pickup", Transform3D(Basis(), Vector3(0, py, D / 2 + 0.008)))
		for k in 6: add(cyl(0.0035, 0.0035, 0.004, chrome, 8), "pole", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.035 + k * 0.014, py, D / 2 + 0.0145)))
	# bridge + tailpiece
	add(box(Vector3(0.1, 0.022, 0.012), chrome), "bridge", Transform3D(Basis(), Vector3(0, -0.16, D / 2 + 0.008)))
	for k in 6: add(box(Vector3(0.008, 0.012, 0.006), chrome), "saddle", Transform3D(Basis(), Vector3(-0.035 + k * 0.014, -0.16, D / 2 + 0.016)))
	# knobs + switch
	var knob_m = lime_m
	for kp in [Vector2(0.15, -0.09), Vector2(0.17, -0.15), Vector2(0.12, -0.19)]:
		add(cyl(0.016, 0.018, 0.018, knob_m), "knob", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(kp.x, kp.y, D / 2 + 0.009)))
	add(cyl(0.003, 0.003, 0.03, chrome, 8), "switch", Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.4), Vector3(-0.15, 0.17, D / 2 + 0.012)))
	add(cyl(0.008, 0.008, 0.008, lime_m, 12), "switch_tip", Transform3D(Basis(), Vector3(-0.155, 0.163, D / 2 + 0.027)))
	# neck
	var neck_m = mat(Color(0.82, 0.6, 0.38), 0.45, 0.0)
	var fb_m = mat(Color(0.22, 0.12, 0.08), 0.5, 0.0)
	var NL = 0.52; var n0 = 0.12
	add(box(Vector3(0.05, NL, 0.026), neck_m), "neck", Transform3D(Basis(), Vector3(0, n0 + NL / 2, D / 2 - 0.006)))
	add(box(Vector3(0.052, NL - 0.02, 0.008), fb_m), "fretboard", Transform3D(Basis(), Vector3(0, n0 + NL / 2 + 0.01, D / 2 + 0.011)))
	var fret_m = mat(Color(0.9, 0.9, 0.92), 0.2, 0.9)
	var fy = n0 + NL
	for k in 20:
		fy -= (NL - 0.02) * 0.075 * pow(0.955, k) * 1.05
		if fy < n0 + 0.03: break
		add(cyl(0.0018, 0.0018, 0.052, fret_m, 6), "fret", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, fy, D / 2 + 0.016)))
		if k in [2, 4, 6, 8, 11]:
			var cnt = 2 if k == 11 else 1
			for c in cnt: add(cyl(0.005, 0.005, 0.002, mat(Color(0.3, 1.0, 0.75), 0.2, 0.2), 12), "inlay", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3((c - 0.5) * 0.02 if cnt == 2 else 0.0, fy + 0.012, D / 2 + 0.0155)))
	# headstock (star-ish party shape)
	var hs = PackedVector2Array()
	for i in 40:
		var a = float(i) / 40 * TAU
		hs.append(Vector2(cos(a) * 0.055 * (1.0 + 0.15 * cos(a * 5.0)), sin(a) * 0.085))
	var hy = n0 + NL + 0.075
	add(extrude(hs, 0.02, 0.006, mint_m), "headstock", Transform3D(Basis(), Vector3(0, hy, D / 2 - 0.006)))
	for k in 6:
		var sx = -1 if k < 3 else 1; var yy = hy - 0.045 + (k % 3) * 0.035
		add(cyl(0.006, 0.006, 0.03, chrome, 10), "post", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx * 0.03, yy, D / 2 + 0.008)))
		add(cyl(0.004, 0.004, 0.03, chrome, 8), "peg_shaft", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(sx * 0.07, yy, D / 2 - 0.006)))
		add(box(Vector3(0.016, 0.022, 0.006), lime_m), "peg_key", Transform3D(Basis(), Vector3(sx * 0.09, yy, D / 2 - 0.006)))
	# strings
	var str_m = mat(Color(0.95, 0.95, 0.97), 0.15, 1.0)
	for k in 6:
		var x0 = -0.035 + k * 0.014; var x1 = (-1 if k < 3 else 1) * 0.03
		var p0 = Vector3(x0, -0.16, D / 2 + 0.021); var p1 = Vector3(x0 * 0.75, n0 + NL, D / 2 + 0.02); var p2 = Vector3(x1, hy - 0.045 + (k % 3) * 0.035, D / 2 + 0.02)
		for seg in [[p0, p1], [p1, p2]]:
			var L = seg[0].distance_to(seg[1]); var c = cyl(0.0011 + k * 0.0002, 0.0011 + k * 0.0002, L, str_m, 6)
			var dir = (seg[1] - seg[0]).normalized(); var side = dir.cross(Vector3.BACK).normalized()
			add(c, "string", Transform3D(Basis(side, dir, side.cross(dir)), (seg[0] + seg[1]) / 2))
	# strap buttons
	add(cyl(0.008, 0.01, 0.014, chrome, 12), "strap_button_bottom", Transform3D(Basis(), Vector3(0, -0.245, 0)))
	add(cyl(0.008, 0.01, 0.014, chrome, 12), "strap_button_horn", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.18, 0.285, 0)))
	return root

func _ready():
	var g = build()
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_scene(g, s); d.write_to_filesystem(s, OUT + "kytara.glb")
	add_child(g)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.1, 0.08, 0.14); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.55, 0.55, 0.65); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.5, 0.5, 0)
	var l2 = OmniLight3D.new(); add_child(l2); l2.position = Vector3(-0.6, 0.5, 0.8); l2.light_energy = 0.8; l2.omni_range = 4
	var g2 = g.duplicate(); add_child(g2); g2.position = Vector3(0.55, 0, 0); g2.rotation = Vector3(0, -2.5, 0)
	g.position = Vector3(-0.25, 0, 0); g.rotation = Vector3(0, 0.35, -0.35)
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(0.12, 0.25, 1.9); cam.look_at(Vector3(0.12, 0.22, 0)); cam.fov = 40
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "kytara_nahled.png"); get_tree().quit()
