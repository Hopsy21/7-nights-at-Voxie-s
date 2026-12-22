extends SceneTree
var rng = RandomNumberGenerator.new()
var SUBDIV = 0
func subdiv(a: Array) -> Array:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var I = a[Mesh.ARRAY_INDEX]
	var tri = I if I != null and I.size() > 0 else PackedInt32Array(range(V.size()))
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, tri.size(), 3):
		var p = [V[tri[t]], V[tri[t + 1]], V[tri[t + 2]]]; var u = [U[tri[t]], U[tri[t + 1]], U[tri[t + 2]]]
		var mp = [(p[0] + p[1]) / 2, (p[1] + p[2]) / 2, (p[2] + p[0]) / 2]; var mu = [(u[0] + u[1]) / 2, (u[1] + u[2]) / 2, (u[2] + u[0]) / 2]
		for q in [[p[0], u[0], mp[0], mu[0], mp[2], mu[2]], [mp[0], mu[0], p[1], u[1], mp[1], mu[1]], [mp[2], mu[2], mp[1], mu[1], p[2], u[2]], [mp[0], mu[0], mp[1], mu[1], mp[2], mu[2]]]:
			for k in 3: st.set_uv(q[k * 2 + 1]); st.add_vertex(q[k * 2])
	st.index(); return st.commit_to_arrays()
func smooth_arrays(mi: MeshInstance3D, si: int) -> Array:
	var a = mi.mesh.surface_get_arrays(si)
	var b = []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]; b[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]; b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	for k in SUBDIV: b = subdiv(b)
	var st = SurfaceTool.new(); st.create_from_arrays(b); st.index(); st.generate_normals(); return st.commit_to_arrays()
func crumple(mi: MeshInstance3D, amp: float, dents: Array):
	var xf = mi.global_transform; var inv = xf.affine_inverse(); var am = ArrayMesh.new()
	var nz = FastNoiseLite.new(); nz.seed = 31; nz.frequency = 1.6; var nz2 = FastNoiseLite.new(); nz2.seed = 5; nz2.frequency = 5.0
	for si in mi.mesh.get_surface_count():
		var a = smooth_arrays(mi, si); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in V.size():
			var w = xf * V[i]; var n = (xf.basis * N[i]).normalized()
			var d = nz.get_noise_3dv(w) * amp + nz2.get_noise_3dv(w) * amp * 0.35
			for dc in dents:
				var t = w.distance_to(dc[0]) / dc[1]
				if t < 1.0: d -= (1.0 - t * t) * dc[2]
			V[i] = inv * (w + n * d)
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = null
		var st = SurfaceTool.new(); st.create_from_arrays(a); st.generate_normals()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); am.surface_set_material(si, mi.get_surface_override_material(si) if mi.get_surface_override_material(si) else mi.mesh.surface_get_material(si))
	mi.mesh = am
func flakes(p: Node3D, src: MeshInstance3D, count: int, front_only: bool):
	var xf = src.global_transform; var a = src.mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var outm = StandardMaterial3D.new(); outm.albedo_color = Color(0.09, 0.09, 0.07); outm.roughness = 1.0
	var inm = StandardMaterial3D.new(); inm.albedo_color = Color(0.22, 0.14, 0.08); inm.roughness = 1.0
	var placed = 0; var tries = 0
	while placed < count and tries < count * 20:
		tries += 1
		var i = rng.randi() % V.size(); var w = xf * V[i]; var n = (xf.basis * N[i]).normalized()
		if front_only and n.z < 0.1: continue
		var f = Node3D.new(); f.name = "PeelFlake"; p.add_child(f)
		var t = n.cross(Vector3.UP); if t.length() < 0.1: t = n.cross(Vector3.RIGHT)
		t = t.normalized().rotated(n, rng.randf() * TAU); var b = n.cross(t).normalized()
		f.global_transform = Transform3D(Basis(t, n, b), w)
		var L = rng.randf_range(0.2, 0.45); var W = L * rng.randf_range(0.5, 0.9); var segs = 4; var curl = rng.randf_range(1.0, 2.2)
		for k in segs:
			var ang = curl * float(k) / segs
			var sl = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = Vector3(W * (1.0 - 0.15 * k), 0.012, L / segs); sl.mesh = bm
			sl.material_override = outm if k % 2 == 0 or rng.randf() < 0.5 else inm
			f.add_child(sl)
			var z = 0.0; var y = 0.0
			for q in k: z += cos(curl * float(q) / segs) * L / segs; y += sin(curl * float(q) / segs) * L / segs
			sl.position = Vector3(0, 0.01 + y + sin(ang) * L / segs * 0.5, z + cos(ang) * L / segs * 0.5); sl.rotation = Vector3(-ang, 0, 0)
		var under = MeshInstance3D.new(); var um = BoxMesh.new(); um.size = Vector3(W * 1.05, 0.004, L * 0.9); under.mesh = um; under.material_override = inm; f.add_child(under); under.position = Vector3(0, 0.003, L * 0.45)
		placed += 1
	return placed
func _init():
	rng.seed = 21
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb", s); var m: Node3D = d.generate_scene(s); root.add_child(m)
	await process_frame
	var body: MeshInstance3D = m.find_child("Body", true, false)
	var head: MeshInstance3D = null
	for n in m.find_children("Object_15*", "MeshInstance3D", true, false): if not String(n.name).ends_with("vnitrek"): head = n
	SUBDIV = 2
	crumple(body, 0.11, [[Vector3(0.45, 2.3, 1.6), 0.55, 0.38], [Vector3(-0.6, 1.5, 1.6), 0.5, 0.32], [Vector3(0.9, 2.9, 0.9), 0.45, 0.3], [Vector3(-0.2, 0.9, 1.5), 0.4, 0.25], [Vector3(-1.0, 2.5, 0.2), 0.45, 0.28]])
	SUBDIV = 1
	for nm in ["Object_19", "Object_21", "Object_25", "Object_27"]:
		var leg = m.find_child(nm, true, false); if leg: crumple(leg, 0.05, [])
	# větší roztrhané okraje
	var fl = 0
	for f in m.find_children("TornFlap*", "MeshInstance3D", true, false):
		var c = f.global_position; f.scale = Vector3(2.4, 2.6, 1.6); f.rotate_object_local(Vector3.RIGHT, rng.randf_range(0.2, 0.6)); fl += 1
	for h in m.find_children("StumpHole*", "MeshInstance3D", true, false): h.scale = Vector3(1.25, 1, 1.25)
	for n in m.find_children("Ruda*", "MeshInstance3D", true, false):
		var x = StandardMaterial3D.new(); x.albedo_color = Color(0.6, 0, 0); x.emission_enabled = true; x.emission = Color(1, 0.02, 0); x.emission_energy_multiplier = 1.4; n.material_override = x
	var bmt = body.mesh.surface_get_material(0)
	if bmt is BaseMaterial3D: bmt.albedo_color = Color(0.42, 0.36, 0.3)
	var pb = flakes(m, body, 45, false)
	var ph = flakes(m, head, 18, true) if head else 0
	print("flaps ", fl, " flakes ", pb, "+", ph)
	var doc = GLTFDocument.new(); var gs = GLTFState.new(); doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/broken_squirm.glb")
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.05, 0.03, 0.04)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.8, 0.75, 0.75); e.environment.ambient_light_energy = 0.55; e.environment.glow_enabled = true; e.environment.glow_intensity = 0.5; root.add_child(e)
	var k = DirectionalLight3D.new(); k.rotation = Vector3(-0.5, 0.35, 0); k.light_energy = 1.4; k.shadow_enabled = true; root.add_child(k)
	var rim = OmniLight3D.new(); rim.light_color = Color(1, 0.25, 0.15); rim.light_energy = 3; rim.omni_range = 10; rim.position = Vector3(-3, 5, -3); root.add_child(rim)
	var cam = Camera3D.new(); root.add_child(cam)
	var i = 0
	for v in [[Vector3(3, 4.2, 10.5), Vector3(0, 3.4, 0), 40], [Vector3(1.5, 2.6, 5.5), Vector3(0, 2.0, 1), 38], [Vector3(3.6, 3.3, 3.6), Vector3(1.3, 2.5, 0.3), 35], [Vector3(-4.6, 3.3, 3.4), Vector3(-2.1, 2.5, 0.3), 35]]:
		cam.fov = v[2]; cam.look_at_from_position(v[0], v[1])
		for q in 5: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/home/user/Project/broken_squirm_finale_%d.png" % i); i += 1
	quit()
