extends "res://sqguitar.gd"
const OUT2 = "/tmp/claude-0/s/828822512574/sq2/hracka/"
func felt(c: Color) -> StandardMaterial3D:
	var m = mat(c, 0.85, 0.0); m.cull_mode = BaseMaterial3D.CULL_BACK; m.rim_enabled = true; m.rim = 0.35; m.rim_tint = 0.6; return m
func sph(r, h, m) -> SphereMesh:
	var s = SphereMesh.new(); s.radius = r; s.height = h; s.radial_segments = 32; s.rings = 16; s.material = m; return s
func toy() -> Node3D:
	root = Node3D.new(); root.name = "CarrotPlush"
	var org = felt(Color(1.0, 0.5, 0.12)); var org2 = felt(Color(0.92, 0.4, 0.08))
	var grn = felt(Color(0.35, 0.78, 0.3)); var grn2 = felt(Color(0.22, 0.6, 0.22))
	var white = felt(Color(0.98, 0.96, 0.92)); var black = mat(Color(0.04, 0.03, 0.03), 0.15, 0.0, true)
	# body: lathe, round top, pointed bottom, soft bulges
	var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(org)
	var NY = 40; var S = 48
	var prof = []
	for i in NY + 1:
		var t = float(i) / NY   # 0 bottom tip -> 1 top
		var r = 0.13 * pow(sin(t * PI * 0.5), 0.8) * (1.0 - 0.25 * pow(t, 6.0))
		if t > 0.96: r *= sqrt(max(0.0, 1.0 - pow((t - 0.96) / 0.04, 2.0))) * 0.9 + 0.1 * r
		prof.append([r, -0.33 + t * 0.6])
	for i in prof.size():
		for j in S + 1:
			var a = float(j) / S * TAU
			var r = prof[i][0] * (1.0 + 0.03 * sin(a * 3.0 + i * 0.2))
			st.add_vertex(Vector3(cos(a) * r, prof[i][1], sin(a) * r))
	for i in prof.size() - 1:
		for j in S:
			var a0 = i * (S + 1) + j; var b0 = a0 + S + 1
			for q in [a0, a0 + 1, b0, a0 + 1, b0 + 1, b0]: st.add_index(q)
	st.generate_normals(); add(st.commit(), "body")
	add(sph(0.11, 0.06, org), "top_cap", Transform3D(Basis(), Vector3(0, 0.255, 0)))
	# ridge lines (darker felt grooves)
	for k in 6:
		var y = -0.2 + k * 0.075
		var t = (y + 0.33) / 0.6; var r = 0.13 * pow(sin(t * PI * 0.5), 0.8) * (1.0 - 0.25 * pow(t, 6.0))
		var tr = TorusMesh.new(); tr.inner_radius = r - 0.004; tr.outer_radius = r + 0.006; tr.rings = 32; tr.ring_segments = 6; tr.material = org2
		var tilt = 0.18 * (1 if k % 2 == 0 else -1)
		add(tr, "ridge", Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0, y, 0)))
	# leaves: 5 felt leaves fanning out
	for k in 5:
		var a = float(k) / 5 * TAU + 0.3
		var lf = sph(0.04, 0.22, grn if k % 2 == 0 else grn2)
		var b = Basis(Vector3(cos(a + PI / 2), 0, sin(a + PI / 2)), 0.65)
		add(lf, "leaf", Transform3D(b * Basis.from_scale(Vector3(1, 1, 0.45)) * Basis(Vector3.UP, -a), Vector3(0, 0.36, 0) + b * Vector3(0, 0.02, 0)))
	add(cyl(0.035, 0.05, 0.05, grn2, 16), "leaf_base", Transform3D(Basis(), Vector3(0, 0.285, 0)))
	# face (+z): button eyes, smile, blush
	var fz = func(y): var t = (y + 0.33) / 0.6; return 0.13 * pow(sin(t * PI * 0.5), 0.8) * (1.0 - 0.25 * pow(t, 6.0))
	for sx in [-1, 1]:
		var z = fz.call(0.1) - 0.004
		add(sph(0.02, 0.016, black), "eye", Transform3D(Basis(Vector3.UP, sx * 0.4), Vector3(sx * 0.045, 0.1, z)))
		add(sph(0.006, 0.005, white), "eye_shine", Transform3D(Basis(), Vector3(sx * 0.045 + 0.006, 0.107, z + 0.008)))
		add(sph(0.018, 0.007, felt(Color(1, 0.55, 0.6))), "blush", Transform3D(Basis(Vector3.UP, sx * 0.7), Vector3(sx * 0.08, 0.06, fz.call(0.06) - 0.025)))
	for i in 9:
		var a = lerp(-1.0, 1.0, i / 8.0); var y = 0.065 - cos(a) * 0.018
		add(sph(0.005, 0.01, black), "smile", Transform3D(Basis(), Vector3(sin(a) * 0.026, y, fz.call(y) + 0.001)))
	# stitches down the side seam
	for i in 12:
		var y = -0.25 + i * 0.042; var r = fz.call(y)
		add(cyl(0.003, 0.003, 0.016, white, 6), "stitch", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(r, y, 0)))
	# tag
	add(BoxMesh.new(), "tag", Transform3D(Basis.from_scale(Vector3(0.004, 0.035, 0.05)), Vector3(fz.call(-0.12) + 0.004, -0.12, -0.05))).mesh.material = white
	return root
func _ready():
	var P = OS.get_environment("TP").split_floats(",")  # x,y,z,scale,rotx
	var t = toy()
	var dd = GLTFDocument.new(); var ss = GLTFState.new(); dd.append_from_scene(t, ss); dd.write_to_filesystem(ss, OUT2 + "hracka.glb")
	var outs = []
	var ref = load_glb("res://cok.glb")
	var refsk: Skeleton3D = ref.find_children("*", "Skeleton3D", true, false)[0]
	for f in [["cok.glb", "cocoa_klasicka.glb"], ["coa.glb", "cocoa_animace.glb"]]:
		var c = load_glb("res://" + f[0])
		if f[0] == "coa.glb":
			var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]
			var skin0 = null
			for mi in sk.get_children():
				if mi is MeshInstance3D:
					skin0 = mi.skin
					var rm = refsk.get_node_or_null(NodePath(mi.name))
					if rm:
						for si in mi.mesh.get_surface_count(): mi.set_surface_override_material(si, rm.mesh.surface_get_material(si))
			for rm in refsk.get_children():
				if rm is MeshInstance3D and String(rm.name).begins_with("BowTie"):
					var nm = rm.duplicate(); sk.add_child(nm); nm.owner = c; nm.skin = skin0; nm.skeleton = NodePath("..")
		var place = Transform3D(Basis(Vector3.RIGHT, P[4]) * Basis(Vector3.UP, P[5]) * Basis.from_scale(Vector3.ONE * P[3]), Vector3(P[0], P[1], P[2]))
		bake_to_bone(c, toy(), "Bone_012_r_4", place, "Toy")
		var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_scene(c, s); d.write_to_filesystem(s, OUT2 + f[1])
		outs.append(c)
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.1, 0.08, 0.14); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.55, 0.55, 0.65); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.5, 0.4, 0)
	var c0 = outs[0]; add_child(c0)
	print("ok"); c0.position.x = -3.5
	var c1 = load_glb(OUT2 + "cocoa_animace.glb"); add_child(c1); c1.position.x = 2.5; c1.rotation.y = -0.5
	var ap: AnimationPlayer = c1.find_children("*", "AnimationPlayer", true, false)[0]; ap.play("Idle"); ap.seek(0.5, true); ap.pause()
	var t2 = toy(); add_child(t2); t2.position = Vector3(7, 0, 2); t2.scale = Vector3.ONE * 3.5; t2.rotation = Vector3(0, -0.3, -0.25)
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(1.5, 1.5, 15); cam.look_at(Vector3(1.5, 0.3, 0)); cam.fov = 45
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT2 + "hracka_nahled.png")
	cam.position = Vector3(-6.6, 0.6, 3.6); cam.look_at(Vector3(-5.2, 0.0, 0.6)); cam.fov = 40
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OUT2 + "hracka_ruka.png"); get_tree().quit()
