extends SceneTree
## Uloží všechny postavy série jako samostatné GLB do složky postavy/ v kořeni repozitáře.
## Spuštění: godot --path NaV3 -s tools/export_postavy.gd
var OUT := ""

func save(n: Node3D, name: String) -> void:
	get_root().add_child(n)
	n.visible = true
	for c in n.find_children("*", "Node3D", true, false):
		c.visible = true
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print("POSTAVA ", name, " ", doc.write_to_filesystem(st, OUT.path_join(name + ".glb")))
	n.queue_free()

func glow(c: String) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = 3.0
	return m
func blacken(n: Node3D) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var em = false
		var m0 = mi.get_active_material(0) if mi.mesh else null
		if m0 is StandardMaterial3D and (m0 as StandardMaterial3D).emission_enabled:
			em = true
		if em:
			mi.material_override = glow("#ffffff")
		else:
			var b = StandardMaterial3D.new()
			b.albedo_color = Color("#050407")
			b.roughness = 1.0
			mi.material_override = b
func box(p: Node3D, sz: Vector3, pos: Vector3, m: Material) -> void:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.material_override = m
	p.add_child(mi)

func _init() -> void:
	OUT = ProjectSettings.globalize_path("res://").path_join("../postavy").simplify_path()
	DirAccess.make_dir_recursive_absolute(OUT)
	var P = preload("res://scripts/people.gd")
	var H = preload("res://scripts/hollow.gd")
	# pan Kroupa (vylepšený model z NaV3)
	var g = load("res://scripts/game.gd").new()
	save(g.make_kroupa().root, "pan_kroupa")
	g.free()
	# lidé
	save(P.person("D.", Color("#77777d"), Color("#26262a"), Color("#ecc4a0"), Color("#222226"), 1.82, false).root, "D")
	save(P.person("Vojtěch", Color("#3a5aa0"), Color("#2a3050"), Color("#f0c8a0"), Color("#4a3020"), 1.8, false).root, "pan_vojtech")
	for k in [["Anicka", Color("#ff6b6b")], ["Tomas", Color("#6bb2ff")], ["Ella", Color("#7cff6b")]]:
		save(P.person(k[0], k[1], Color("#333344"), Color("#f0c8a0"), Color("#6a4020"), 1.15, false).root, "dite_" + k[0].to_lower())
	# Hollow Bunny a Hollow Hare
	save(H.make(false), "hollow_bunny")
	save(preload("res://scripts/hare.gd").make_hare(), "hollow_hare")
	# Shadow Voxie: černý klasický Voxie, medvědí uši, bílé oči
	var sv = H.make(false)
	blacken(sv)
	var head: Node3D = sv.get_node("head")
	for e in ["ear_L", "ear_R"]:
		var ear = head.get_node(e)
		head.remove_child(ear)
		ear.free()
	var bk = StandardMaterial3D.new()
	bk.albedo_color = Color("#050407")
	for s in [-1, 1]:
		box(head, Vector3(0.2, 0.18, 0.12), Vector3(0.24 * s, 0.6, -0.02), bk)
	save(sv, "shadow_voxie")
	# Shadow D.
	var sd = P.person("D.", Color("#050407"), Color("#050407"), Color("#050407"), Color("#050407"), 1.82, false)
	for s in [-1, 1]:
		box(sd.parts.head, Vector3(0.05, 0.05, 0.02), Vector3(0.08 * s, 0.24, 0.17), glow("#ffffff"))
	save(sd.root, "shadow_D")
	# Shadow Cocoa: Cocoa z NaV1 celá černá s bílýma očima
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	if doc.append_from_file(OUT.path_join("cocoa_klasicka.glb"), st) == OK:
		var sc = doc.generate_scene(st)
		blacken(sc)
		save(sc, "shadow_cocoa")
	quit()
