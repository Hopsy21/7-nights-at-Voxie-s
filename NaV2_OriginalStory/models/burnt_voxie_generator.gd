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
			var c = charc.lerp(fur, clampf((a - 0.68) * 4.0, 0, 1) * 0.6)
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
