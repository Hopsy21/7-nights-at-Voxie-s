extends SceneTree
## Duchové: Duch Vojtěcha (NaV1) a Duch Emy (NaV5) – průsvitní, svítící oči, nohy se rozplývají.
## godot --path NaV3 -s tools/duchove.gd
const P := preload("res://scripts/people.gd")

func ghost_mat(c: Color, a: float) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.9
	m.roughness = 1.0
	return m

func glow(c: Color) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 4.0
	return m

func ghostify(N: Dictionary, c: Color) -> void:
	var body = ghost_mat(c, 0.5)
	var low = ghost_mat(c, 0.28)
	var faint = ghost_mat(c, 0.12)
	for mi in N.root.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			mi.free()
			continue
		var m0 = mi.material_override as StandardMaterial3D
		var col: Color = m0.albedo_color if m0 else Color.WHITE
		# oči (černé kostičky) a pusa svítí
		if col.v < 0.1 and mi.mesh is BoxMesh and (mi.mesh as BoxMesh).size.x < 0.07:
			mi.material_override = glow(Color("#ffffff"))
		elif col.r > 0.15 and col.g < 0.12 and col.b < 0.12:
			mi.material_override = glow(c.lightened(0.5))
		else:
			mi.material_override = body
	# nohy se směrem dolů rozplývají
	for lg in [N.parts["leg-1"], N.parts["leg1"]]:
		for mi in lg.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = low
			var tail = MeshInstance3D.new()
			var b = BoxMesh.new()
			b.size = Vector3(0.16, 0.3, 0.18)
			tail.mesh = b
			tail.position = Vector3(0, -0.7, 0)
			tail.material_override = faint
			lg.add_child(tail)
			mi.scale.y = 0.75
			mi.position.y = -0.32

func save(n: Node3D, path: String) -> void:
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print(path, " ", doc.write_to_filesystem(st, path))

func _init():
	var out = ProjectSettings.globalize_path("res://").path_join("../postavy").simplify_path()
	var V = P.person("Duch_Vojtecha", Color("#3a5aa0"), Color("#2a3050"), Color("#f0c8a0"), Color("#4a3020"), 1.8, false)
	get_root().add_child(V.root)
	ghostify(V, Color("#9fd0ff"))
	var E = P.person("Duch_Emy", Color("#f080b8"), Color("#c03a88"), Color("#f0c8a0"), Color("#5a3420"), 1.15, false)
	get_root().add_child(E.root)
	# copánky
	for sd in [-1, 1]:
		var pig = MeshInstance3D.new()
		var b = BoxMesh.new()
		b.size = Vector3(0.08, 0.22, 0.08)
		pig.mesh = b
		pig.position = Vector3(0.21 * sd, 0.24, -0.04)
		E.parts.head.add_child(pig)
		var bow = MeshInstance3D.new()
		var bb = BoxMesh.new()
		bb.size = Vector3(0.1, 0.05, 0.05)
		bow.mesh = bb
		bow.position = Vector3(0.21 * sd, 0.36, -0.04)
		E.parts.head.add_child(bow)
	# šatová sukně
	var sk = MeshInstance3D.new()
	var sb = BoxMesh.new()
	sb.size = Vector3(0.56, 0.22, 0.32)
	sk.mesh = sb
	sk.position = Vector3(0, 0.82, 0)
	E.parts.body.add_child(sk)
	ghostify(E, Color("#c8a0ff"))
	await process_frame
	save(V.root, out + "/duch_vojtecha.glb")
	save(E.root, out + "/duch_emy.glb")
	quit()
