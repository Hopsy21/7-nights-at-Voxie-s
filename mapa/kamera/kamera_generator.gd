extends SceneTree
# Bezpečnostní kamera 1997: držák na zeď, kloub, béžové tělo, sluneční clona, objektiv, červená LED, kabel
func mat(c, e=0.0, rough=0.6, metal=0.0):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = 20; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r*2; s.material = m; mi.mesh = s; mi.position = pos; mi.name = n; p.add_child(mi); return mi
func build():
	var r = Node3D.new(); r.name = "SecurityCamera"
	var beige = mat(Color(0.82,0.78,0.68), 0, 0.55); var dark = mat(Color(0.12,0.12,0.13), 0, 0.4, 0.3)
	var steel = mat(Color(0.5,0.5,0.52), 0, 0.35, 0.8)
	# nástěnná deska + rameno (origin = zeď, kamera míří do +Z)
	box(r, Vector3(0.14, 0.2, 0.02), steel, Vector3(0, 0, 0.01), Vector3.ZERO, "WallPlate")
	for p in [Vector2(-0.05,0.07), Vector2(0.05,0.07), Vector2(-0.05,-0.07), Vector2(0.05,-0.07)]:
		cyl(r, 0.008, 0.01, dark, Vector3(p.x, p.y, 0.024), Vector3(PI/2,0,0), "Screw")
	cyl(r, 0.018, 0.2, steel, Vector3(0, 0, 0.11), Vector3(PI/2,0,0), "Arm")
	sph(r, 0.03, dark, Vector3(0, 0, 0.21), "Joint")
	# hlava kamery (Pivot pro otáčení ve hře)
	var head = Node3D.new(); head.name = "Pivot"; r.add_child(head); head.position = Vector3(0, -0.035, 0.21); head.rotation = Vector3(-0.35, 0, 0)
	box(head, Vector3(0.11, 0.1, 0.3), beige, Vector3(0, -0.04, 0.12), Vector3.ZERO, "Body")
	box(head, Vector3(0.13, 0.012, 0.36), beige, Vector3(0, 0.017, 0.15), Vector3.ZERO, "SunShield")
	for sx in [-1, 1]:
		box(head, Vector3(0.006, 0.05, 0.34), beige, Vector3(sx*0.062, -0.005, 0.15), Vector3.ZERO, "ShieldSide")
	box(head, Vector3(0.115, 0.02, 0.02), dark, Vector3(0, -0.04, -0.03), Vector3.ZERO, "BackCap")
	cyl(head, 0.038, 0.06, dark, Vector3(0, -0.04, 0.3), Vector3(PI/2,0,0), "LensBarrel")
	cyl(head, 0.03, 0.006, mat(Color(0.05,0.08,0.15),0,0.05,0.5), Vector3(0, -0.04, 0.332), Vector3(PI/2,0,0), "Glass")
	sph(head, 0.012, mat(Color(1,0.05,0.05),4.0), Vector3(0.035, -0.04, -0.045), "RecLed")
	box(head, Vector3(0.05, 0.02, 0.003), mat(Color(0.15,0.15,0.6)), Vector3(0, -0.04, 0.0), Vector3.ZERO, "Label")
	# kabel
	for i in 6:
		var t = i / 5.0
		cyl(r, 0.007, 0.06, dark, Vector3(0.0, -0.11 - t*0.05, 0.16 - t*0.14), Vector3(0.6 + t*0.4, 0, 0), "Cable")
	return r
func _init():
	var c = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(c, st); doc.write_to_filesystem(st, "out/bezpecnostni_kamera.glb")
	root.add_child(c)
	var wall = box(root, Vector3(2, 2, 0.05), mat(Color(0.18,0.14,0.22)), Vector3(0, 0, -0.025))
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 40; cam.look_at_from_position(Vector3(0.8, 0.2, 0.75), Vector3(0, -0.05, 0.17))
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03,0.02,0.05); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5,0.45,0.6); e.ambient_light_energy = 0.5; e.glow_enabled = true
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun = DirectionalLight3D.new(); root.add_child(sun); sun.rotation = Vector3(-0.6, 0.7, 0); sun.light_energy = 1.0
	for f in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/kamera_nahled.png")
	quit()
