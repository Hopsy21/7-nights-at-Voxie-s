extends SceneTree
func _init():
	print("START")
	root.size = Vector2i(960, 540)
	var e = WorldEnvironment.new(); e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.02, 0.01, 0.03)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.45, 0.4, 0.55); e.environment.ambient_light_energy = 0.4
	root.add_child(e)
	var fl = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm
	var fm = StandardMaterial3D.new(); fm.albedo_color = Color(0.15, 0.13, 0.17); pm.material = fm; root.add_child(fl)
	var lt = SpotLight3D.new(); lt.light_energy = 6; lt.spot_range = 14; lt.spot_angle = 40; root.add_child(lt)
	var cam = Camera3D.new(); cam.fov = 50; root.add_child(cam)
	var OV = load("res://scripts/ov.gd").new()
	var r: Node3D = OV.setup(load("res://models/old_voxie.glb"))
	root.add_child(r)
	# duct for crawl
	var duct = Node3D.new(); root.add_child(duct); duct.visible = false
	var dm = StandardMaterial3D.new(); dm.albedo_color = Color(0.45, 0.47, 0.5); dm.metallic = 0.7; dm.roughness = 0.35
	for b in [[Vector3(1.6, 0.05, 12), Vector3(0, 0, 0)], [Vector3(1.6, 0.05, 12), Vector3(0, 1.3, 0)], [Vector3(0.05, 1.3, 12), Vector3(-0.8, 0.65, 0)], [Vector3(0.05, 1.3, 12), Vector3(0.8, 0.65, 0)]]:
		var mi = MeshInstance3D.new(); var bm = BoxMesh.new(); bm.size = b[0]; bm.material = dm; mi.mesh = bm; mi.position = b[1]; duct.add_child(mi)
	print("SETUP OK")
	var f = 0
	var FPS = 30.0
	# 1) chůze 6 s (kamera obíhá), 2) lezení 5 s v potrubí, 3) jumpscare 2.5 s
	for i in int(6 * FPS):
		var t = i / FPS
		r.position = Vector3(0, 0, 3.0 - t * 0.9)
		r.rotation.y = 0
		OV.pose("walk", t)
		var a = -0.6 + t * 0.25
		cam.look_at_from_position(r.position + Vector3(sin(a) * 3.6, 1.6, -cos(a) * 3.6), r.position + Vector3(0, 1.1, 0))
		lt.look_at_from_position(r.position + Vector3(1.5, 4, -2), r.position)
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/828822512574/ovf/%04d.png" % f); f += 1
	print("WALK DONE")
	duct.visible = true; fl.visible = false
	for i in int(5 * FPS):
		var t = i / FPS
		r.position = Vector3(0, 0.03, 4.0 - t * 0.7)
		r.rotation.y = 0
		OV.pose("crawl", t)
		cam.look_at_from_position(Vector3(0.3, 0.95, -3.2), r.position + Vector3(0, 0.55, 0))
		lt.look_at_from_position(Vector3(0, 1.2, -3.0), r.position)
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/828822512574/ovf/%04d.png" % f); f += 1
	duct.visible = false; fl.visible = true
	var red = OmniLight3D.new(); red.light_color = Color(1, 0.15, 0.1); red.light_energy = 5; red.omni_range = 5; root.add_child(red)
	for i in int(2.5 * FPS):
		var t = i / FPS
		var d = [3.0, 2.0, 1.25][0 if t < 0.12 else (1 if t < 0.26 else 2)]
		r.position = Vector3(randf_range(-0.03, 0.03), -0.35, -d)
		r.rotation = Vector3(0, PI, randf_range(-0.06, 0.06))
		OV.pose("scare", t)
		cam.look_at_from_position(Vector3(0, 1.4, 0), Vector3(0, 1.3, -2))
		red.position = Vector3(0, 0.6, -d + 0.8)
		lt.look_at_from_position(Vector3(0, 0.3, 0.3), r.position + Vector3(0, 1.4, 0))
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/828822512574/ovf/%04d.png" % f); f += 1
	quit()
