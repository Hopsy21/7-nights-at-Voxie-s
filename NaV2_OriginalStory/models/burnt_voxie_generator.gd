extends SceneTree
## Burnt Voxie (7NaV2) – ze starého znicen_voxie.glb: ohořelý, roztavený, praskliny se žhavými uhlíky, loupající se materiál.
var rng = RandomNumberGenerator.new()
func char_tex() -> Array:
	var S = 512; var al = Image.create(S, S, false, Image.FORMAT_RGBA8); var em = Image.create(S, S, false, Image.FORMAT_RGBA8)
	var n1 = FastNoiseLite.new(); n1.seed = 3; n1.frequency = 0.008
	var n2 = FastNoiseLite.new(); n2.seed = 8; n2.frequency = 0.04
	var cr = FastNoiseLite.new(); cr.seed = 12; cr.noise_type = FastNoiseLite.TYPE_CELLULAR; cr.frequency = 0.018; cr.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for y in S:
		for x in S:
			var a = (n1.get_noise_2d(x, y) + 1) * 0.5; var g = (n2.get_noise_2d(x, y) + 1) * 0.5
			var crack = 1.0 - clampf(cr.get_noise_2d(x, y) * 6.0 + 0.5, 0, 1)   # 1 = v prasklině
			var fur = Color(0.36, 0.2, 0.1); var charc = Color(0.04, 0.035, 0.03); var ash = Color(0.32, 0.3, 0.28)
			var c = charc.lerp(fur, clampf((a - 0.7) * 4.0, 0, 1) * 0.35)
			c = c.lerp(ash, clampf((g - 0.72) * 3.5, 0, 1) * 0.6)
			c = c * lerpf(0.75, 1.15, g)
			var ember = Color(0, 0, 0)
			if crack > 0.82:
				c = Color(0.02, 0.01, 0.005); var h = clampf((crack - 0.82) * 6.0, 0, 1) * clampf((a - 0.45) * 2.5, 0, 1)
				ember = Color(1.0, 0.32, 0.05) * h
				c = c.lerp(Color(0.9, 0.3, 0.04), h * 0.9)
			al.set_pixel(x, y, Color(c.r, c.g, c.b, 1)); em.set_pixel(x, y, Color(ember.r, ember.g, ember.b, 1))
	return [ImageTexture.create_from_image(al), ImageTexture.create_from_image(em)]
func subdiv(a: Array) -> Array:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I = a[Mesh.ARRAY_INDEX]
	var tri = I if I != null and I.size() > 0 else PackedInt32Array(range(V.size()))
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, tri.size(), 3):
		var p = [V[tri[t]], V[tri[t + 1]], V[tri[t + 2]]]; var mp = [(p[0] + p[1]) / 2, (p[1] + p[2]) / 2, (p[2] + p[0]) / 2]
		for q in [[p[0], mp[0], mp[2]], [mp[0], p[1], mp[1]], [mp[2], mp[1], p[2]], [mp[0], mp[1], mp[2]]]:
			for v in q: st.add_vertex(v)
	st.index(); return st.commit_to_arrays()
func melt(mi: MeshInstance3D, mat: Material, levels: int, amp: float):
	var xf = mi.global_transform; var inv = xf.affine_inverse(); var am = ArrayMesh.new()
	var nz = FastNoiseLite.new(); nz.seed = rng.randi(); nz.frequency = 6.0; var dr = FastNoiseLite.new(); dr.seed = rng.randi(); dr.frequency = 9.0
	for si in mi.mesh.get_surface_count():
		var a = mi.mesh.surface_get_arrays(si); var b = []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]; b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		for k in levels: b = subdiv(b)
		var st = SurfaceTool.new(); st.create_from_arrays(b); st.generate_normals(); b = st.commit_to_arrays()
		var V: PackedVector3Array = b[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
		var aabb = AABB(V[0], Vector3.ZERO); for v in V: aabb = aabb.expand(v)
		var top = aabb.end.y; var hgt = max(aabb.size.y, 0.001)
		for i in V.size():
			var w = xf * V[i]; var n = (xf.basis * N[i]).normalized()
			var d = nz.get_noise_3dv(w) * amp
			w += n * d
			# tání: spodní plochy kapou dolů, boky se prověšují
			if n.y < -0.5: w.y -= max(0.0, dr.get_noise_3dv(w)) * amp * 3.0
			var sag = (1.0 - (V[i].y - aabb.position.y) / hgt)
			w.y -= abs(n.x + n.z) * sag * amp * 0.6 * (dr.get_noise_3dv(w * 0.5) + 1.0)
			V[i] = inv * w
		b[Mesh.ARRAY_VERTEX] = V; b[Mesh.ARRAY_NORMAL] = null
		var st2 = SurfaceTool.new(); st2.create_from_arrays(b); st2.generate_normals()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st2.commit_to_arrays()); am.surface_set_material(si, mat)
	mi.mesh = am
func flakes(p: Node3D, src: MeshInstance3D, count: int):
	var xf = src.global_transform; var a = src.mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var outm = StandardMaterial3D.new(); outm.albedo_color = Color(0.05, 0.04, 0.035); outm.roughness = 1.0
	var inm = StandardMaterial3D.new(); inm.albedo_color = Color(0.3, 0.17, 0.08); inm.roughness = 1.0
	var sz = (xf * src.get_aabb()).size.length()
	for c in count:
		var i = rng.randi() % V.size(); var w = xf * V[i]; var n = (xf.basis * N[i]).normalized()
		var f = Node3D.new(); f.name = "PeelFlake"; p.add_child(f)
		var t = n.cross(Vector3.UP); if t.length() < 0.1: t = n.cross(Vector3.RIGHT)
		t = t.normalized().rotated(n, rng.randf() * TAU); f.global_transform = Transform3D(Basis(t, n, n.cross(t).normalized()), w)
		var L = sz * rng.randf_range(0.06, 0.14); var W = L * rng.randf_range(0.5, 0.8); var curl = rng.randf_range(1.0, 2.2); var segs = 5
		var z = 0.0; var y = 0.0
		for k in segs:
			var ang = curl * float(k) / segs
			var sl = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(W * (1.0 - 0.12 * k), L * 0.02, L / segs); sl.mesh = bm; sl.material_override = outm if k < 3 else inm
			f.add_child(sl); sl.position = Vector3(0, y + 0.003, z + L / segs * 0.5); sl.rotation = Vector3(-ang, 0, 0)
			z += cos(ang) * L / segs; y += sin(ang) * L / segs

func cut_hole(mi: MeshInstance3D, c: Vector3, r: float) -> int:
	var am = ArrayMesh.new(); var removed = 0
	for si in mi.mesh.get_surface_count():
		var a = mi.mesh.surface_get_arrays(si); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var xf = mi.global_transform; var nI = PackedInt32Array()
		for t in range(0, I.size(), 3):
			var cen = xf * ((V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3)
			if cen.distance_to(c) < r * (1.0 + sin(cen.x * 90) * 0.15 + cos(cen.y * 70) * 0.15): removed += 1; continue
			nI.append_array([I[t], I[t + 1], I[t + 2]])
		a[Mesh.ARRAY_INDEX] = nI; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(si, mi.mesh.surface_get_material(si))
	mi.mesh = am; return removed
func add_n(p: Node3D, mi: MeshInstance3D, mesh: Mesh, m: Material, pos: Vector3, bs := Basis()) -> MeshInstance3D:
	mi.mesh = mesh; mi.material_override = m; p.add_child(mi); mi.global_transform = Transform3D(bs, pos); return mi
func rod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material):
	var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 8
	var d = (b - a).normalized(); var ax = Vector3.UP.cross(d)
	add_n(p, MeshInstance3D.new(), c, m, (a + b) / 2, Basis(ax.normalized(), Vector3.UP.angle_to(d)) if ax.length() > 0.001 else Basis()).name = "Endo"
func hole_detail(p: Node3D, c: Vector3, n: Vector3, r: float):
	var bs = Basis(Vector3.UP.cross(n).normalized(), Vector3.UP.angle_to(n)) if Vector3.UP.cross(n).length() > 0.01 else Basis()
	var dark = StandardMaterial3D.new(); dark.albedo_color = Color(0.01, 0.007, 0.005); dark.roughness = 1
	var torn = StandardMaterial3D.new(); torn.albedo_color = Color(0.05, 0.035, 0.025); torn.roughness = 1
	var endo = StandardMaterial3D.new(); endo.albedo_color = Color(0.3, 0.28, 0.26); endo.metallic = 0.85; endo.roughness = 0.45
	var cm = CylinderMesh.new(); cm.top_radius = r * 0.95; cm.bottom_radius = r * 0.95; cm.height = 0.005
	add_n(p, MeshInstance3D.new(), cm, dark, c - n * r * 0.8, bs).name = "HoleBack"
	for i in 14:
		var an = TAU * i / 14.0 + rng.randf_range(-0.1, 0.1)
		var bm = BoxMesh.new(); bm.size = Vector3(r * rng.randf_range(0.3, 0.45), 0.006, r * rng.randf_range(0.2, 0.35))
		add_n(p, MeshInstance3D.new(), bm, torn, c + bs * (Vector3(cos(an), 0, sin(an)) * r) - n * 0.005, bs * Basis(Vector3.UP, -an) * Basis(Vector3.FORWARD, rng.randf_range(-0.8, -0.3))).name = "TornEdge"
	var t = bs * Vector3(1, 0, 0)
	rod(p, c - n * r * 0.5 - t * r * 0.8, c - n * r * 0.4 + t * r * 0.8 + Vector3(0, r * 0.3, 0), r * 0.13, endo)
	var cols = [Color(0.6, 0.05, 0.03), Color(0.05, 0.05, 0.05), Color(0.7, 0.55, 0.08), Color(0.1, 0.2, 0.6)]
	for k in 4:
		var cmat = StandardMaterial3D.new(); cmat.albedo_color = cols[k]; cmat.roughness = 0.6
		var a0 = c - n * r * 0.3 + t * rng.randf_range(-r, r) * 0.5; var prev = a0; var L = rng.randf_range(r * 1.5, r * 3.5)
		for s in 6:
			var tt = float(s + 1) / 6; var nx = a0 + n * L * 0.35 * tt + Vector3(sin(tt * 4 + k) * r * 0.2, -L * tt * tt, 0)
			rod(p, prev, nx, 0.005, cmat); prev = nx

func spring(p: Node3D, a: Vector3, b: Vector3, r: float, turns: int):
	var m = StandardMaterial3D.new(); m.albedo_color = Color(0.22, 0.2, 0.18); m.metallic = 0.9; m.roughness = 0.5
	var d = b - a; var up = d.normalized(); var t = up.cross(Vector3.FORWARD); if t.length() < 0.1: t = up.cross(Vector3.RIGHT)
	t = t.normalized(); var u = up.cross(t)
	var steps = turns * 12; var prev = a + t * r
	for i in range(1, steps + 1):
		var f = float(i) / steps; var an = f * turns * TAU
		var q = a + d * f + (t * cos(an) + u * sin(an)) * r * (1.0 + rng.randf_range(-0.12, 0.12))
		rod(p, prev, q, r * 0.09, m); prev = q
	var lock = BoxMesh.new(); lock.size = Vector3(r * 1.2, r * 0.5, r * 0.5)
	add_n(p, MeshInstance3D.new(), lock, m, a + d * 0.5 + t * r * 1.3).name = "SpringLock"
func cables_at(p: Node3D, c: Vector3, out: Vector3, n: int, r: float):
	var cols = [Color(0.6, 0.05, 0.03), Color(0.05, 0.05, 0.05), Color(0.7, 0.55, 0.08), Color(0.1, 0.2, 0.6), Color(0.1, 0.4, 0.12)]
	for k in n:
		var cmat = StandardMaterial3D.new(); cmat.albedo_color = cols[k % 5]; cmat.roughness = 0.6
		var a0 = c + Vector3(rng.randf_range(-r, r), rng.randf_range(-r, r), rng.randf_range(-r, r)) * 0.5; var prev = a0; var L = rng.randf_range(r * 2, r * 5)
		var o = (out + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))).normalized()
		for s in 7:
			var tt = float(s + 1) / 7; var nx = a0 + o * L * 0.4 * tt + Vector3(sin(tt * 5 + k) * r * 0.15, -L * tt * tt, 0)
			rod(p, prev, nx, rng.randf_range(0.004, 0.008), cmat); prev = nx
		var tip = SphereMesh.new(); tip.radius = 0.008; tip.height = 0.016
		var tm = StandardMaterial3D.new(); tm.albedo_color = Color(0.75, 0.5, 0.25); tm.metallic = 0.9
		add_n(p, MeshInstance3D.new(), tip, tm, prev).name = "CableTip"
func _init():
	rng.seed = 1987
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("/home/user/7-nights-at-voxie-s/NaV2/models/znicen_voxie.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	m.name = "BurntVoxie"
	await process_frame
	var tx = char_tex()
	var suit = StandardMaterial3D.new(); suit.albedo_texture = tx[0]; suit.uv1_triplanar = true; suit.uv1_scale = Vector3(1.6, 1.6, 1.6); suit.roughness = 1.0
	
	tx[0].get_image().save_png("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/burnt_voxie_char.png")
	var teeth = StandardMaterial3D.new(); teeth.albedo_color = Color(0.42, 0.36, 0.22); teeth.roughness = 0.9
	var suits = []
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mt = mi.mesh.surface_get_material(0)
		if not (mt is BaseMaterial3D): continue
		var b = mi.global_transform * mi.get_aabb()
		if mt.albedo_texture != null:
			var lv = 2 if b.size.length() > 0.25 else 1
			melt(mi, suit, lv, b.size.length() * 0.035); suits.append(mi)
		elif mt.albedo_color.v > 0.8 and mt.albedo_color.s < 0.3 and b.size.length() < 0.35:
			mi.material_override = teeth   # zuby/oko -> zažloutlé, očouzené
	print("suit parts ", suits.size())
	for mi in suits:
		var b = mi.global_transform * mi.get_aabb()
		if b.size.length() > 0.35: flakes(m, mi, int(b.size.length() * 10))
	# kouř/uhlíky: pár žhavých bodů
	var emb = StandardMaterial3D.new(); emb.albedo_color = Color(1, 0.35, 0.05); emb.emission_enabled = true; emb.emission = Color(1, 0.3, 0.05); emb.emission_energy_multiplier = 3
	for i in 12:
		var tgt = suits[rng.randi() % suits.size()]; var bb = tgt.global_transform * tgt.get_aabb()
		var e = MeshInstance3D.new(); var sp = SphereMesh.new(); sp.radius = 0.008; sp.height = 0.016; sp.radial_segments = 6; sp.rings = 3; sp.material = emb; e.mesh = sp; e.name = "Ember"; m.add_child(e)
		e.global_position = Vector3(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y), bb.end.z + 0.002)
	# ---------- DETAILY v1.1 ----------
	var big = suits.duplicate(); big.sort_custom(func(a, b): return (a.global_transform * a.get_aabb()).size.length() > (b.global_transform * b.get_aabb()).size.length())
	var nh = 0
	for mi in big.slice(0, 6):
		var bb = mi.global_transform * mi.get_aabb()
		var c = Vector3(bb.get_center().x + rng.randf_range(-0.25, 0.25) * bb.size.x, bb.get_center().y + rng.randf_range(-0.2, 0.2) * bb.size.y, bb.end.z - 0.01)
		var r = min(bb.size.x, bb.size.y) * 0.15
		if cut_hole(mi, c, r) > 0: hole_detail(m, c, Vector3(0, 0, 1), r); nh += 1
	# zuby: očazené, jeden vyražený
	var tc = 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == teeth:
			tc += 1
			if tc == 3: mi.visible = false
			elif tc % 2 == 0: var t2 = teeth.duplicate(); t2.albedo_color = Color(0.12, 0.1, 0.07); mi.material_override = t2
	# rudé oko svítí
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mt = mi.mesh.surface_get_material(0)
		if mt is BaseMaterial3D and mt.albedo_color.r > 0.8 and mt.albedo_color.g < 0.2 and mt.albedo_color.b < 0.2 and mt.albedo_texture == null and (mi.global_transform * mi.get_aabb()).size.y < 0.12 and (mi.global_transform * mi.get_aabb()).size.x > 0.04:
			var rm = StandardMaterial3D.new(); rm.albedo_color = Color(0.7, 0, 0); rm.emission_enabled = true; rm.emission = Color(1, 0.03, 0); rm.emission_energy_multiplier = 1.5; mi.material_override = rm
			var gl = OmniLight3D.new(); gl.light_color = Color(1, 0.05, 0); gl.light_energy = 0.5; gl.omni_range = 0.5; m.add_child(gl); gl.global_position = mi.global_position + Vector3(0, 0, 0.15); gl.name = "EyeGlow"
	# ---------- springlocky, ukousnuté kusy, kabeláž ----------
	var nb = 0
	for mi in big.slice(0, 10):
		var bb = mi.global_transform * mi.get_aabb()
		var corner = Vector3(bb.position.x if rng.randf() < 0.5 else bb.end.x, lerpf(bb.position.y, bb.end.y, rng.randf_range(0.6, 1.0)), bb.end.z)
		var r = min(bb.size.x, bb.size.y) * rng.randf_range(0.3, 0.42)
		if cut_hole(mi, corner, r) > 0:
			nb += 1
			var c = corner.lerp(bb.get_center(), 0.35)
			spring(m, c + Vector3(0, -r * 0.6, -r * 0.2), c + Vector3(0, r * 0.6, -r * 0.2), r * 0.28, 5)
			cables_at(m, c, (corner - bb.get_center()).normalized(), 5, r * 0.6)
			var dk = StandardMaterial3D.new(); dk.albedo_color = Color(0.012, 0.008, 0.006); dk.roughness = 1
			var bk = SphereMesh.new(); bk.radius = r * 0.45; bk.height = r * 0.9
			add_n(m, MeshInstance3D.new(), bk, dk, c + Vector3(0, 0, -r * 0.6)).name = "BiteInside"
	# springlocky ve dírách, které už byly
	for hb in m.find_children("HoleBack*", "MeshInstance3D", true, false):
		var c = hb.global_position; spring(m, c + Vector3(-0.05, -0.06, 0.02), c + Vector3(-0.05, 0.08, 0.02), 0.03, 4); cables_at(m, c + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 3, 0.06)
	# vykukující oko: pomačkat geometrii
	var ne = 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null: continue
		var bb = mi.global_transform * mi.get_aabb(); var sz = bb.size
		var mt = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
		if String(mi.name) == "eye_white_hanging" and sz.x > 0.06 and sz.x < 0.3 and abs(sz.x - sz.y) < sz.x * 0.25 and abs(sz.x - sz.z) < sz.x * 0.35 and mt is BaseMaterial3D and mt.albedo_texture == null and not String(mi.name).begins_with("Ember"):
			var cen = mi.get_aabb().get_center(); var am = ArrayMesh.new(); var nzz = FastNoiseLite.new(); nzz.seed = 77; nzz.frequency = 18.0
			for si in mi.mesh.get_surface_count():
				var a = mi.mesh.surface_get_arrays(si); a[Mesh.ARRAY_NORMAL] = null; a[Mesh.ARRAY_TANGENT] = null
				var st = SurfaceTool.new(); st.create_from_arrays(a); st.index(); a = st.commit_to_arrays()
				for k in 2: a = subdiv(a)
				var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var rr = sz.x * 0.5
				for i in V.size():
					var dir = (V[i] - cen).normalized()
					V[i] = cen + dir * rr * (1.0 + nzz.get_noise_3dv(V[i]) * 0.28 - max(0.0, dir.dot(Vector3(0.5, 0.6, 0.6).normalized())) * 0.3)
				a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = null
				var st2 = SurfaceTool.new(); st2.create_from_arrays(a); st2.generate_normals()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st2.commit_to_arrays()); am.surface_set_material(si, mi.mesh.surface_get_material(si))
			mi.mesh = am; ne += 1
			var em = StandardMaterial3D.new(); em.albedo_color = Color(0.42, 0.38, 0.3); em.roughness = 0.55; mi.material_override = em
			var pm = StandardMaterial3D.new(); pm.albedo_color = Color(0.6, 0, 0); pm.emission_enabled = true; pm.emission = Color(1, 0.03, 0); pm.emission_energy_multiplier = 1.5
			var pp = SphereMesh.new(); pp.radius = sz.x * 0.17; pp.height = sz.x * 0.3
			add_n(m, MeshInstance3D.new(), pp, pm, bb.get_center() + Vector3(0, 0, sz.z * 0.47)).name = "EyePupil"
	print("bites ", nb, " eyes ", ne)
	print("holes ", nh, " teeth ", tc)
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/burnt_voxie.glb")
	root.size = Vector2i(1280, 720)
	var env = WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.03, 0.02, 0.02)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.8, 0.7, 0.65); env.environment.ambient_light_energy = 0.5; env.environment.glow_enabled = true; env.environment.glow_intensity = 0.8; root.add_child(env)
	var k = DirectionalLight3D.new(); k.rotation = Vector3(-0.45, 0.5, 0); k.light_energy = 1.3; k.shadow_enabled = true; root.add_child(k)
	var rim = OmniLight3D.new(); rim.light_color = Color(1, 0.4, 0.15); rim.light_energy = 2.5; rim.omni_range = 5; rim.position = Vector3(-1.2, 2.2, -1.2); root.add_child(rim)
	var cam = Camera3D.new(); root.add_child(cam)
	var i = 0
	for v in [[Vector3(0.4, 1.5, 3.4), Vector3(0, 1.2, 0), 42], [Vector3(2.4, 1.6, 2.2), Vector3(0, 1.2, 0), 42], [Vector3(0.25, 2.4, 1.3), Vector3(0, 2.3, 0), 36], [Vector3(0, 1.5, -3.4), Vector3(0, 1.2, 0), 42]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/burnt_voxie_%d.png" % i); i += 1
	quit()
