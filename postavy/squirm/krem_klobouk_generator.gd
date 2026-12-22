extends Node3D
const OUT = "/tmp/claude-0/s/828822512574/sq2/tie/"
func load_glb(f) -> Node3D:
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path(f), s); return d.generate_scene(s)
func attach_hat(root: Node3D, cp: Vector3, sc: float, tilt: float, src: Node3D = null, nm := "PartyHat"):
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	var head = sk.find_bone("head_jnt_34")
	var skinref: MeshInstance3D = null
	for mi in sk.get_children(): if mi is MeshInstance3D and mi.skin: skinref = mi; break
	var bind = -1; var bindxf = Transform3D.IDENTITY
	for b in skinref.skin.get_bind_count():
		if skinref.skin.get_bind_bone(b) == head: bind = b; bindxf = skinref.skin.get_bind_pose(b)
	var inv = (sk.get_bone_global_rest(head) * bindxf).affine_inverse()
	var hat = src if src else load_glb("res://hat.glb"); var am = ArrayMesh.new()
	for mi in hat.find_children("*", "MeshInstance3D", true, false):
		var xf = inv * Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3.ONE * sc), cp) * mi.transform
		for si in mi.mesh.get_surface_count():
			var a = mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for k in vs.size(): vs[k] = xf * vs[k]; ns[k] = (xf.basis * ns[k]).normalized()
			a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_TANGENT] = null
			var bo = PackedInt32Array(); var we = PackedFloat32Array()
			for k in vs.size(): bo.append_array([bind, 0, 0, 0]); we.append_array([1.0, 0, 0, 0])
			a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = we
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			am.surface_set_material(am.get_surface_count() - 1, mi.mesh.surface_get_material(si))
	var t = MeshInstance3D.new(); t.name = nm; t.mesh = am; t.skin = skinref.skin
	sk.add_child(t); t.owner = root; t.skeleton = NodePath("..")
var HV = PackedVector3Array()
var bins = {}
func surf_r(C: Vector3, dir: Vector3) -> float:
	var th = acos(clamp(dir.y, -1.0, 1.0)); var ph = atan2(dir.z, dir.x)
	var k = Vector2i(int(th / 0.06), int(wrapf(ph, 0, TAU) / 0.06))
	var best = 0.0
	for di in [-2, -1, 0, 1, 2]:
		for dj in [-2, -1, 0, 1, 2]:
			var kk = Vector2i(k.x + di, posmod(k.y + dj, int(TAU / 0.06) + 1))
			if bins.has(kk): best = max(best, bins[kk])
	return best if best > 0 else 1.3
func build_bins(C: Vector3):
	for v in HV:
		var d = v - C; var L = d.length()
		if L > 1.75 or L < 0.5: continue
		var dir = d / L
		var th = acos(clamp(dir.y, -1.0, 1.0)); var ph = atan2(dir.z, dir.x)
		var k = Vector2i(int(th / 0.06), int(wrapf(ph, 0, TAU) / 0.06))
		bins[k] = max(bins.get(k, 0.0), L)
var rad_grid = []; var rad_nu = 0; var rad_nv = 0; var rad_edge
func gr(u, a) -> float:
	return rad_grid[clamp(int(round(u * rad_nu)), 0, rad_nu)][posmod(int(round(a / TAU * rad_nv)), rad_nv)]
var ST = {}
func rosette(C: Vector3, dir: Vector3, base: float, size: float, m: Material) -> MeshInstance3D:
	var f = func(u, v):
		var ph = v * TAU; var h = u
		var r = size * 0.5 * pow(1.0 - h, 0.7) * (1.0 + 0.22 * cos(ph * 8.0 + h * 5.0))
		return Vector3(cos(ph) * r, h * size * 0.9, sin(ph) * r)
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NU = 16; var NV = 64
	for i in NU + 1:
		for j in NV + 1: st.add_vertex(f.call(float(i) / NU, float(j) / NV))
	for i in NU:
		for j in NV:
			var a0 = i * (NV + 1) + j; var b0 = a0 + NV + 1
			st.add_index(a0); st.add_index(b0); st.add_index(a0 + 1); st.add_index(a0 + 1); st.add_index(b0); st.add_index(b0 + 1)
	st.generate_normals(true); st.set_material(m)
	var mi = MeshInstance3D.new(); mi.mesh = st.commit()
	var t = dir.cross(Vector3(0.3, 0.1, 1)).normalized()
	mi.transform = Transform3D(Basis(t, dir, t.cross(dir) * -1).orthonormalized(), C + dir * (base - 0.02))
	return mi
func cream() -> Node3D:
	var n = Node3D.new()
	var sty = OS.get_environment("STY")
	ST = {"A": {"e": 0.95, "dh": [0.15, 0.35], "nd": 14, "th": 0.11, "bump": 0.0, "ros": 0, "rods": 70, "balls": 0, "stars": 0, "glit": 160, "col": Color(1, 0.98, 0.95)},
		"B": {"e": 0.72, "dh": [0.03, 0.08], "nd": 10, "th": 0.09, "bump": 0.0, "ros": 13, "rods": 30, "balls": 60, "stars": 0, "glit": 120, "col": Color(1, 0.99, 0.97)},
		"C": {"e": 0.7, "dh": [0.55, 0.95], "nd": 11, "th": 0.05, "bump": 0.0, "ros": 0, "rods": 0, "balls": 0, "stars": 0, "glit": 0, "col": Color(1, 1, 1), "bigrods": 45},
		"E": {"e": 0.95, "dh": [0.15, 0.35], "nd": 14, "th": 0.11, "bump": 0.0, "ros": 0, "rods": 0, "balls": 0, "stars": 0, "glit": 160, "col": Color(1, 0.98, 0.95), "bigrods": 55, "front": 0.25},
		"D": {"e": 0.9, "dh": [0.05, 0.12], "nd": 12, "th": 0.2, "bump": 0.13, "ros": 0, "rods": 20, "balls": 90, "stars": 14, "glit": 200, "col": Color(1, 0.98, 0.96)}}[sty]
	var C = Vector3(0, float(OS.get_environment("CC")), -0.4); var R = 0.0
	var rng = RandomNumberGenerator.new(); rng.seed = 3
	var drips = []
	for i in 14: drips.append([rng.randf() * TAU, rng.randf_range(0.10, 0.28), rng.randf_range(0.18, 0.28)])
	var edge = func(a):
		var fr = max(0.0, -sin(a))
		var e = ST.e + 0.05 * sin(a * 9.0) * (1.0 - fr * 0.9)
		e *= 1.0 - ST.get("front", 0.45) * max(0.0, -sin(a))
		for d in drips:
			var da = wrapf(a - d[0], -PI, PI)
			if d[2] < 0:
				var x = da / -d[2]
				if abs(x) < 1.0: e += d[1] * pow(1.0 - x * x, 0.35)   # round rounded drip
			else:
				e += d[1] * exp(-pow(da / d[2], 2.0) * 4.0) * (1.0 - fr)
		return e
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NU = 48; var NV = 220
	var RG = []
	for i in NU + 1:
		var row = []
		for j in NV + 1:
			var u = float(i) / NU; var a = float(j) / NV * TAU; var th = u * edge.call(a)
			row.append(surf_r(C, Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))))
		RG.append(row)
	var RG0 = RG.duplicate(true)
	for pass_i in 30:
		var NR = []
		for i in NU + 1:
			var row = []
			for j in NV + 1:
				var acc = 0.0; var n2 = 0
				for di in [-1, 0, 1]:
					for dj in [-4, -3, -2, -1, 0, 1, 2, 3, 4]:
						var ii = clamp(i + di, 0, NU); var jj = posmod(j + dj, NV)
						acc += RG[ii][jj]; n2 += 1
				row.append(max(acc / n2, RG0[i][j]))
			NR.append(row)
		RG = NR
	rad_grid = RG; rad_nu = NU; rad_nv = NV; rad_edge = edge
	for i in NU + 1:
		for j in NV + 1:
			var u = float(i) / NU; var a = float(j) / NV * TAU
			var th = u * edge.call(a)
			var thick = ST.th * (1.0 - pow(u, 3.0)) + 0.035 * (1.0 - u * 0.6) + 0.006 * sin(a * 7.0 + u * 6.0) * u
			thick += ST.bump * (1.0 - u * 0.6) * (0.5 + 0.5 * sin(a * 11.0 + u * 13.0) * sin(u * 17.0 - a * 5.0))
			var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
			st.add_vertex(C + dir * (RG[i][j] + thick))
	for i in NU:
		for j in NV:
			var a0 = i * (NV + 1) + j; var b0 = a0 + NV + 1
			st.add_index(a0); st.add_index(a0 + 1); st.add_index(b0)
			st.add_index(a0 + 1); st.add_index(b0 + 1); st.add_index(b0)
	st.generate_normals()
	var m = StandardMaterial3D.new(); m.albedo_color = ST.col; m.roughness = 0.12 if OS.get_environment("STY") == "C" else 0.35; m.metallic = 0.0; m.metallic_specular = 0.6
	m.clearcoat_enabled = true; m.clearcoat = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mi = MeshInstance3D.new(); mi.mesh = st.commit(); n.add_child(mi)
	# sprinkles (trpytky)
	var cols = [Color(1, 0.3, 0.6), Color(1, 0.85, 0.2), Color(0.3, 0.85, 1), Color(0.5, 1, 0.4), Color(0.8, 0.5, 1), Color(1, 0.55, 0.2)]
	var cap = CapsuleMesh.new(); cap.radius = 0.028; cap.height = 0.16; cap.radial_segments = 8; cap.rings = 2
	var rodsN = ST.rods + ST.get("bigrods", 0)
	if ST.has("bigrods"): cap.radius = 0.04; cap.height = 0.24
	for i in rodsN:
		var a = rng.randf() * TAU; var u = sqrt(rng.randf()) * 0.92
		var uu = u * 0.85; var th = uu * edge.call(a)
		var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
		var thick = 0.11 * (1.0 - pow(u, 6.0)) + 0.025
		var p = C + dir * (gr(uu, a) + ST.th * (1.0 - pow(uu, 6.0)) + 0.025 + 0.012 + ST.bump * 0.5)
		var s = MeshInstance3D.new(); var cm = cap.duplicate(); var mm = StandardMaterial3D.new()
		mm.albedo_color = cols[i % cols.size()]; mm.roughness = 0.3; mm.emission_enabled = true; mm.emission = cols[i % cols.size()]; mm.emission_energy_multiplier = 0.25
		cm.material = mm; s.mesh = cm
		var tang = dir.cross(Vector3(cos(a * 3.7 + i), 0.3, sin(i * 1.3))).normalized()
		s.transform = Transform3D(Basis(tang.cross(dir).normalized(), tang, dir), p)
		n.add_child(s)
	# glitter flecks
	var fl = SphereMesh.new(); fl.radius = 0.012; fl.height = 0.024; fl.radial_segments = 6; fl.rings = 3
	var gm = StandardMaterial3D.new(); gm.albedo_color = Color(1, 0.95, 0.7); gm.metallic = 0.9; gm.roughness = 0.15; gm.emission_enabled = true; gm.emission = Color(1, 0.9, 0.6); gm.emission_energy_multiplier = 0.8; fl.material = gm
	var ball = SphereMesh.new(); ball.radius = 0.035; ball.height = 0.07; ball.radial_segments = 10; ball.rings = 5
	for i in ST.balls:
		var a = rng.randf() * TAU; var uu = sqrt(rng.randf()) * 0.85; var th = uu * edge.call(a)
		var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
		var bm = StandardMaterial3D.new(); bm.albedo_color = cols[i % cols.size()]; bm.roughness = 0.2; bm.clearcoat_enabled = true; bm.emission_enabled = true; bm.emission = cols[i % cols.size()]; bm.emission_energy_multiplier = 0.2
		var b2 = ball.duplicate(); b2.material = bm
		var g = MeshInstance3D.new(); g.mesh = b2; g.position = C + dir * (gr(uu, a) + ST.th * (1.0 - pow(uu, 6.0)) + 0.045 + ST.bump * 0.5); n.add_child(g)
	for i in ST.stars:
		var a = rng.randf() * TAU; var uu = sqrt(rng.randf()) * 0.8; var th = uu * edge.call(a)
		var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
		var sm = PrismMesh.new(); sm.size = Vector3(0.22, 0.2, 0.05)
		var smm = StandardMaterial3D.new(); smm.albedo_color = Color(1, 0.85, 0.2); smm.metallic = 0.8; smm.roughness = 0.2; smm.emission_enabled = true; smm.emission = Color(1, 0.8, 0.2); smm.emission_energy_multiplier = 0.6; sm.material = smm
		var t = dir.cross(Vector3.UP + Vector3(0.1, 0, 0.2)).normalized()
		for k in 2:
			var g = MeshInstance3D.new(); g.mesh = sm
			g.transform = Transform3D(Basis(dir, PI * k).orthonormalized() * Basis(t, dir.cross(t), dir).orthonormalized() * Basis(Vector3.RIGHT, PI / 2), C + dir * (gr(uu, a) + ST.th * (1.0 - pow(uu, 6.0)) + 0.06 + ST.bump * 0.5))
			n.add_child(g)
	for i in ST.ros:
		var a = float(i) / ST.ros * TAU + 0.2; var uu = 0.8; var th = uu * edge.call(a)
		var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
		n.add_child(rosette(C, dir, gr(uu, a) + ST.th * (1.0 - pow(uu, 6.0)), 0.36, m))
	for i in ST.glit:
		var a = rng.randf() * TAU; var u = sqrt(rng.randf()) * 0.95
		var uu = u * 0.9; var th = uu * edge.call(a)
		var dir = Vector3(sin(th) * cos(a), cos(th), sin(th) * sin(a))
		var p = C + dir * (gr(uu, a) + ST.th * (1.0 - pow(uu, 6.0)) + 0.03 + ST.bump * 0.5)
		var g = MeshInstance3D.new(); g.mesh = fl; g.position = p; n.add_child(g)
	return n

func _ready():
	var P = OS.get_environment("HP").split_floats(",")
	var outs = []
	for f in [["squirm.glb", "squirm_ukazka.glb"], ["sqa.glb", "squirm_animace.glb"]]:
		var r = load_glb("res://" + f[0])
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			var mt = mi.mesh.surface_get_material(0)
			if mt and not String(mt.resource_name).begins_with("book"): HV.append_array(mi.mesh.surface_get_arrays(0)[0])
		var Cc = Vector3(0, float(OS.get_environment("CC")), -0.4); build_bins(Cc)
		var top = Cc + Vector3.UP * surf_r(Cc, Vector3.UP); print("head top ", top)
		attach_hat(r, Vector3(0, P[0], P[1]), P[2], P[3])
		attach_hat(r, Vector3.ZERO, 1.0, 0.0, cream(), "Cream")
		var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_scene(r, st); d.write_to_filesystem(st, OUT + f[1])
		outs.append(r)
	var r = outs[0]; add_child(r); r.rotation.y = float(OS.get_environment("RY"))
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.1, 0.08, 0.14); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.6, 0.6, 0.7); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.6, 0.4, 0)
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(0, 4.5, 12); cam.look_at(Vector3(0, 3.3, 0)); cam.fov = 45
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "squirm_krem_" + OS.get_environment("STY") + OS.get_environment("RY") + ".png"); get_tree().quit()
