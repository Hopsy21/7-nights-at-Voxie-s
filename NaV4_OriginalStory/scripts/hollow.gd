extends RefCounted
## Hollow Bunny – žlutý springlock animatronik (odstaven 1980 kvůli nestabilním zámkům).
## Model hollow_bunny.glb (generátor NaV3_OriginalStory/tools/hollow_bunny_generator.py).
## make(false) = původní kostým, make(true) = ohořelý po požáru.
## Uzly: leg_L/R → shin, chest → arm_L/R → forearm, head → jaw, ear_L/R.

static func make(burnt := false) -> Node3D:
	var scn: Node3D = load("res://models/hollow_bunny.glb").instantiate()
	var g: Node3D = scn.find_child("hips", true, false).get_parent()
	if g != scn:
		scn.remove_child(g)
		scn.free()
		g.owner = null
	g.name = "HollowBunny"
	var head: Node3D = g.get_node("chest/head")
	var chest: Node3D = g.get_node("chest")
	chest.remove_child(head)
	head.owner = null
	g.add_child(head)
	head.position += chest.position
	for s in ["L", "R"]:
		g.get_node("leg_" + s + "/shin_" + s).name = "shin"
		g.get_node("chest/arm_" + s + "/forearm_" + s).name = "forearm"
	head.rotation = Vector3(0.1, 0, 0.05)
	if burnt:
		var done := {}
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var src: Material = mi.get_active_material(i)
				if not (src is StandardMaterial3D) or src.emission_enabled:
					continue
				if not done.has(src):
					var m: StandardMaterial3D = src.duplicate()
					m.albedo_color = Color(0.36, 0.30, 0.25)
					m.roughness = 1.0
					done[src] = m
				mi.set_surface_override_material(i, done[src])
		seed(80)
		var dark := StandardMaterial3D.new()     # spáleniny
		dark.albedo_color = Color("#0d0806")
		dark.roughness = 1.0
		for spot in [[chest, 0.27, 0.34, 0.05, 0.72], [head, 0.316, 0.30, 0.10, 0.52]]:
			for i in 9:
				var b := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(randf_range(0.04, 0.12), randf_range(0.04, 0.12), 0.012)
				b.mesh = bm
				b.material_override = dark
				var x := randf_range(0.27, spot[2]) * (1 if i % 2 == 0 else -1)
				b.position = Vector3(x, randf_range(spot[3], spot[4]), spot[1] - 0.008)
				spot[0].add_child(b)
	return g
