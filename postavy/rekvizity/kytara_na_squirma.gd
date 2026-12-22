extends "res://guitar.gd"
func load_glb(f) -> Node3D:
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path(f), s); return d.generate_scene(s)
func bake_to_bone(sqr: Node3D, src: Node3D, bone_name: String, place: Transform3D, nm: String):
	var sk: Skeleton3D = sqr.find_children("*", "Skeleton3D", true, false)[0]
	var bone = sk.find_bone(bone_name)
	var skinref: MeshInstance3D = null
	for mi in sk.get_children(): if mi is MeshInstance3D and mi.skin: skinref = mi; break
	var bind = -1; var bindxf = Transform3D.IDENTITY
	for b in skinref.skin.get_bind_count():
		if skinref.skin.get_bind_bone(b) == bone: bind = b; bindxf = skinref.skin.get_bind_pose(b)
	var inv = (sk.get_bone_global_rest(bone) * bindxf).affine_inverse()
	var am = ArrayMesh.new()
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var xf = inv * place * (src.global_transform.affine_inverse() * mi.global_transform if src.is_inside_tree() else _rel(src, mi))
		var mesh: Mesh = mi.mesh
		for si in mesh.get_surface_count():
			var a = mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for k in vs.size(): vs[k] = xf * vs[k]; ns[k] = (xf.basis * ns[k]).normalized()
			a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; a[Mesh.ARRAY_TANGENT] = null
			var bo = PackedInt32Array(); var we = PackedFloat32Array()
			for k in vs.size(): bo.append_array([bind, 0, 0, 0]); we.append_array([1.0, 0, 0, 0])
			a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = we
			var fmt = 0
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var m = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(si))
			if m == null and mesh is PrimitiveMesh: m = mesh.material
			am.surface_set_material(am.get_surface_count() - 1, m)
	var t = MeshInstance3D.new(); t.name = nm; t.mesh = am; t.skin = skinref.skin
	sk.add_child(t); t.owner = sqr; t.skeleton = NodePath("..")
func _rel(src: Node3D, mi: Node3D) -> Transform3D:
	var x = Transform3D.IDENTITY; var n = mi
	while n != src and n != null: x = n.transform * x; n = n.get_parent()
	return x
func strap(center: Vector3, rx: float, rz: float, tilt: float, w: float) -> Node3D:
	var n = Node3D.new(); root = n
	var main = mat(Color(0.05, 0.85, 0.6), 0.5, 0.05); var edge_m = mat(Color(0.55, 0.95, 0.3), 0.4, 0.05)
	for part in [[0.0, w, main], [w * 0.42, w * 0.16, edge_m], [-w * 0.42, w * 0.16, edge_m]]:
		var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(part[2])
		var N = 96
		var basis = Basis(Vector3.BACK, tilt)
		for i in N + 1:
			var a = float(i) / N * TAU
			var p = Vector3(cos(a) * rx, 0, sin(a) * rz)
			var nrm = Vector3(cos(a) / rx, 0, sin(a) / rz).normalized()
			var up = Vector3.UP
			var off = (0.02 if part[0] != 0.0 else 0.0)
			for sgn in [-0.5, 0.5]:
				var q = p + nrm * off + up * (part[0] + sgn * part[1])
				st.set_normal(basis * nrm); st.add_vertex(center + basis * q)
		for i in N:
			var a0 = i * 2
			for q in [a0, a0 + 1, a0 + 2, a0 + 1, a0 + 3, a0 + 2]: st.add_index(q)
		var mi = MeshInstance3D.new(); mi.mesh = st.commit(); n.add_child(mi)
	return n
func _ready():
	var P = OS.get_environment("GP").split_floats(",")   # x,y,z,rotz,scale, strapcy,strap rx,rz,tilt
	var outs = []
	for f in [["sqhat.glb", "squirm_ukazka.glb"], ["sqahat.glb", "squirm_animace.glb"]]:
		var sqr = load_glb("res://" + f[0])
		var g = build()
		var place = Transform3D(Basis(Vector3.BACK, P[3]) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * P[4]), Vector3(P[0], P[1], P[2]))
		bake_to_bone(sqr, g, "chest_jnt_35", place, "Guitar")
		var sp = strap(Vector3(0, P[5], -0.3), P[6], P[7], P[8], 0.24)
		bake_to_bone(sqr, sp, "chest_jnt_35", Transform3D.IDENTITY, "GuitarStrap")
		var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_scene(sqr, s); d.write_to_filesystem(s, OUT + f[1])
		outs.append(sqr)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.1, 0.08, 0.14); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.55, 0.55, 0.65); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.5, 0.4, 0)
	var ys = [0.0, 0.6, -0.7, 2.8]
	for k in 4:
		var c = outs[0].duplicate() if k > 0 else outs[0]
		add_child(c); c.position.x = (k - 1.5) * 6.5; c.rotation.y = ys[k]
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(0, 3.0, 22); cam.look_at(Vector3(0, 2.4, 0)); cam.fov = 30
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT + "squirm_kytara.png"); get_tree().quit()
