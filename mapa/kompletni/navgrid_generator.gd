extends SceneTree
func _init():
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file("out/mapa_voxies_1997_game.glb", s)
	var w = d.generate_scene(s); root.add_child(w)
	await process_frame
	var skipped = {}
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var nm = String(mi.name) + "|" + String(mi.get_parent().name)
		var low = String(mi.name).to_lower()
		if low.contains("floor") or low.contains("ceil") or low.contains("check") or low.contains("stage") or low.contains("step") or low.contains("rug") or low.contains("carpet"):
			skipped[nm] = 1
			continue
		var bb = mi.global_transform * mi.get_aabb()
		if bb.position.y > 2.2: continue   # stropní věci
		if bb.size.y < 0.06: continue      # nálepky, pruhy na zemi
		mi.create_trimesh_collision()
	await physics_frame
	await physics_frame
	var sp = root.get_world_3d().direct_space_state
	var sh = BoxShape3D.new(); sh.size = Vector3(0.42, 1.1, 0.42)
	var q = PhysicsShapeQueryParameters3D.new(); q.shape = sh
	var X0 = -28.5; var Z0 = -29.0; var C = 0.25; var NX = 236; var NZ = 132
	var rows = []
	for j in NZ:
		var row = ""
		for i in NX:
			q.transform = Transform3D(Basis(), Vector3(X0 + (i + 0.5) * C, 0.85, Z0 + (j + 0.5) * C))
			row += "#" if sp.intersect_shape(q, 1).size() > 0 else "."
		rows.append(row)
	var f = FileAccess.open("out/navgrid.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"x0": X0, "z0": Z0, "c": C, "nx": NX, "nz": NZ, "rows": rows}))
	print("skipped:", skipped.keys().slice(0, 30))
	quit()
