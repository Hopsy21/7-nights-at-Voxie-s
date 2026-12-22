extends SceneTree
const OUT := "/tmp/claude-0/s/828822512574/art/"
func _init():
	root.size = Vector2i(1280, 720)
	var g = load("res://main.tscn").instantiate(); root.add_child(g)
	for i in 30: await process_frame
	g.scenes.start_stage()
	for i in 3: await process_frame
	g.set_process(false)
	for c in root.get_children() + g.get_children():
		if c is CanvasLayer: c.visible = false
	g.hud.visible = false
	var sh = g.scenes.show_n; var X = Vector3(1000, 0, 0)
	for l in g.find_children("*", "Light3D", true, false): l.visible = false
	for l in sh.burnt.find_children("*", "Light3D", true, false): l.visible = true
	g.env.ambient_light_energy = 0.8; g.env.fog_depth_end = 30.0
	var key = SpotLight3D.new(); key.spot_range = 14; key.spot_angle = 40; key.shadow_enabled = true; g.add_child(key)
	var rim = OmniLight3D.new(); rim.light_color = Color("#ff2a18"); rim.omni_range = 7; g.add_child(rim)
	var cam = Camera3D.new(); g.add_child(cam); cam.current = true
	var V = g.VOX; var C = g.COC; var Q = g.SQN; var R = sh.remains
	V.visible = true; C.visible = true; Q.visible = true
	g.coc_mat.set_shader_parameter("uOp", 1.0); g.coc_mat.set_shader_parameter("uT", 1.0)
	g.vox_pose_anim("Idle", 0.4); g.coc_pose("Idle", 0.5); g.coc_bones_tick(0.5)
	for v in [[C, -0.8], [V, 0.5], [Q, 2.0]]: v[0].position = X + Vector3(v[1], 0.6, -1.3 if v[0] == Q else -2.0)
	C.rotation = Vector3(0, 0.25, 0); V.rotation = Vector3(0, -0.05, 0.02); Q.rotation = Vector3(0, -0.45, 0)
	g.sq_rig.pose("idle", 0.7)
	var snap = func(n, p, l, fov, kc, ke, re, crop):
		cam.global_position = X + p; cam.look_at(X + l); cam.fov = fov
		key.light_color = Color(kc); key.light_energy = ke; key.global_position = X + p + Vector3(1.2, 1.6, 0.4); key.look_at(X + l)
		rim.light_energy = re; rim.global_position = X + l + Vector3(-0.4, 1.2, -1.3)
		for i in 5: await process_frame
		var im = root.get_texture().get_image()
		if crop: im = im.get_region(Rect2i(280, 0, 720, 720)); im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		if n.begins_with("load"): im.save_jpg(OUT + n + ".jpg", 0.9)
		else: im.save_png(OUT + n + ".png")
	var mp = Vector3(-0.3, 1.65, 3.5); var ml = Vector3(-0.3, 1.6, -2.0)
	await snap.call("menu_bg_0", mp, ml, 46.0, "#ffd8c0", 16.0, 4.0, false)
	await snap.call("menu_bg_1", mp, ml, 46.0, "#ffd8c0", 10.0, 3.0, false)
	await snap.call("menu_bg_2", mp, ml, 46.0, "#ff2010", 14.0, 6.0, false)
	Q.rotation.y = -0.25; g.sq_rig.pose("scare", 0.5)
	await snap.call("menu_bg_3", mp, ml, 46.0, "#fff0e0", 5.0, 1.0, false)
	g.sq_rig.pose("idle", 0.7)
	var only = func(k):
		C.visible = k == 0; V.visible = k == 1; Q.visible = k == 2; R.visible = k == 0
	for e in [[1, "voxie", V, 1.7, 1.55], [2, "squirm", Q, 1.75, 1.35], [0, "cocoa", C, 1.6, 1.15]]:
		only.call(e[0]); e[2].rotation = Vector3(0, 0.12, 0.03); e[2].position = X + Vector3(0, 0.6, -1.6); R.position = Vector3(-0.95, 0.6, -1.5)
		var l = Vector3(0 if e[0] else -0.25, 0.6 + e[4], -1.6)
		if e[0] == 2: l.y += 0.15
		await snap.call("dead_" + e[1], l + Vector3(0.1, -0.1, 2.7), l, 42.0, "#ff9a80", 5.0, 3.0, true)
		if e[0] == 2: g.sq_rig.pose("scare", 0.4)
		if e[0] == 0: g.coc_pose("Lunge", 0.35)
		e[2].rotation = Vector3(0.12, 0.0, -0.1)
		await snap.call("dead_" + e[1] + "_b", l + Vector3(0.0, -0.2, 1.9), l + Vector3(0, 0.05, 0), 44.0, "#ffe8e0", 9.0, 6.0, true)
		if e[0] == 2: g.sq_rig.pose("idle", 0.7)
		if e[0] == 0: g.coc_pose("Idle", 0.5)
		e[2].rotation = Vector3(0, -0.3, 0.02)
		await snap.call("load_%d" % [1, 0, 2][e[0]], l + Vector3(-0.95, 0.0, 2.1), l + Vector3(-0.62, 0.05, 0), 40.0, "#ffc8a8", 3.4, 4.0, false)
	only.call(-1); R.visible = false; sh.burnt.visible = true
	for k in 3:
		var en = g.ex_endo[k]; en.visible = true; en.position = X + Vector3([0.0, -1.7, 1.75][k], 0.6, -2.0); en.rotation.y = [0.1, 0.35, -0.3][k]; g.ex_rigs[k].pose("idle", 1.0 + k)
	await snap.call("load_3", Vector3(-1.1, 1.7, 2.6), Vector3(-0.9, 1.6, -2.0), 44.0, "#d8e8ff", 9.0, 3.0, false)
	quit()
