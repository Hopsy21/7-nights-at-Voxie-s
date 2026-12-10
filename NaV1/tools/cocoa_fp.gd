extends SceneTree
## Cocoa pro pohled z první osoby (easter egg B v NaV1 – hraješ za Cocou, uvnitř Ema):
## bez hlavy (kamera je v ní), ruce svěšené podél těla. Uloží postavy/cocoa_fp_telo.glb
func _init():
	var root = Node3D.new()
	root.name = "Cocoa_FP_telo"
	get_root().add_child(root)
	var coc: Node3D = load("res://models/cocoa.glb").instantiate()
	root.add_child(coc)
	var a = AABB()
	var fst = true
	for mi in coc.find_children("*", "MeshInstance3D", true, false):
		var b = mi.global_transform * mi.get_aabb()
		a = b if fst else a.merge(b)
		fst = false
	var s = 1.85 / a.size.y
	coc.scale = Vector3.ONE * s
	coc.position = Vector3(-(a.position.x + a.size.x / 2) * s, -a.position.y * s, -(a.position.z + a.size.z / 2) * s)
	for mi in coc.find_children("Object_11", "MeshInstance3D", true, false):
		mi.free()
	var sk: Skeleton3D = coc.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		var n = sk.get_bone_name(i)
		var base = 0.0
		if n.begins_with("Bone_009_r"):
			base = 1.15
		elif n.begins_with("Bone_009_l"):
			base = -1.15
		if base != 0.0:
			var r: Transform3D = sk.get_bone_rest(i)
			r.basis = r.basis * Basis(Vector3(0, 0, 1), base)
			sk.set_bone_rest(i, r)
			sk.set_bone_pose_rotation(i, r.basis.get_rotation_quaternion())
	await process_frame
	var doc = GLTFDocument.new()
	var st = GLTFState.new()
	doc.append_from_scene(root, st)
	var out = ProjectSettings.globalize_path("res://").path_join("../postavy/cocoa_fp_telo.glb").simplify_path()
	print(out, " ", doc.write_to_filesystem(st, out))
	quit()
