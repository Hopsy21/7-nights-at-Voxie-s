extends SceneTree
## Modely pro scénu "Mladý Kroupa a D." (rok 1997): Tomáš (mladý Kroupa), D. a jejich dům.
## godot --path NaV3 -s tools/kroupa_scene_models.gd -- <out_dir>
const P := preload("res://scripts/people.gd")

const DUM := preload("res://scripts/dum_d.gd")

func strip_lids(n: Node) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if not c.visible:
			c.queue_free()

func export_glb(n: Node, path: String) -> void:
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(n, st)
	print(path, " ", doc.write_to_filesystem(st, path))

func _init():
	var out = OS.get_cmdline_user_args()[0]
	var root = Node3D.new()
	get_root().add_child(root)
	var tom = P.person("Tomas_mlady_Kroupa", Color("#3a8ad0"), Color("#2a3a6a"), Color("#f0c8a0"), Color("#3a2416"), 1.35, false)
	var dman = P.person("D.", Color("#77777d"), Color("#26262a"), Color("#ecc4a0"), Color("#222226"), 1.82, false)
	for n in [tom.root, dman.root]:
		root.add_child(n)
		strip_lids(n)
	# Tomáš: modré tričko s bílým pruhem
	var hd: Node3D = tom.parts.head
	var tb: Node3D = tom.parts.body
	DUM.B(tb, "pruh", Vector3(0.51, 0.08, 0.29), Color("#f0f0f0"), Vector3(0, 1.22, 0))
	# kluk: normální proporce, jen menší; o kousek větší hlava a tenisky
	for lg in [tom.parts["leg-1"], tom.parts["leg1"]]:
		DUM.B(lg, "teniska", Vector3(0.2, 0.1, 0.28), Color("#f0f0f0"), Vector3(0, -0.8, 0.04))
		DUM.B(lg, "teniska_pruh", Vector3(0.205, 0.03, 0.2), Color("#d03030"), Vector3(0, -0.78, 0.02))
	hd.scale = Vector3.ONE * 1.12
	var hs = DUM.build()
	root.add_child(hs)
	await process_frame
	await process_frame
	export_glb(tom.root, out + "/kroupa_mlady_tomas.glb")
	export_glb(dman.root, out + "/D_1997.glb")
	export_glb(hs, out + "/dum_D_1997.glb")
	quit()
