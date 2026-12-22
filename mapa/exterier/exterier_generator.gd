extends SceneTree
# Parts and Service 1997: 12 x 8 m dílna + sklad. Vchod ze severu (x -2..2). Obsahuje staré modely ze složky "nove" (kromě pece a pizzy).
func mat(c, rough=0.6, met=0.0, e=0.0, tex=null):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	if tex: m.albedo_texture = tex; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = 20; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.material = m; mi.mesh = s; mi.position = pos; mi.name = n; p.add_child(mi); return mi
func quad(p, s, m, pos, rot=Vector3.ZERO, n="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func aabb_of(n):
	var out = AABB(); var first = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var t = Transform3D(); var q = mi
		while q != null and q != n:
			t = q.transform * t; q = q.get_parent()
		var a = t * mi.get_aabb()
		if first: out = a; first = false
		else: out = out.merge(a)
	return out
func place_glb(p, path, h, pos, yaw, n):
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_file(path, st); var m = d.generate_scene(st)
	var holder = Node3D.new(); holder.name = n; p.add_child(holder); holder.add_child(m)
	var a = aabb_of(m); var k = h / max(a.size.y, 0.001); m.scale = Vector3.ONE * k
	m.position = Vector3(-(a.position.x + a.size.x / 2) * k, -a.position.y * k, -(a.position.z + a.size.z / 2) * k)
	holder.position = pos; holder.rotation.y = yaw; return holder
const F = {"A":["010","101","111","101","101"],"B":["110","101","110","101","110"],"M":["101","111","111","101","101"],"F":["111","100","110","100","100"],"C":["111","100","100","100","111"],"D":["110","101","101","101","110"],"E":["111","100","110","100","111"],"G":["111","100","101","101","111"],"H":["101","101","111","101","101"],"I":["111","010","010","010","111"],"K":["101","110","100","110","101"],"L":["100","100","100","100","111"],"N":["101","111","111","111","101"],"O":["111","101","101","101","111"],"P":["111","101","111","100","100"],"R":["110","101","110","101","101"],"S":["111","100","111","001","111"],"T":["111","010","010","010","010"],"U":["101","101","101","101","111"],"V":["101","101","101","101","010"],"X":["101","101","010","101","101"],"Y":["101","101","010","010","010"],"W":["101","101","111","111","101"],"&":["010","101","010","101","011"],"!":["010","010","010","000","010"],"8":["111","101","111","101","111"],"4":["101","101","111","001","001"],"-":["000","000","111","000","000"],"Z":["111","001","010","100","111"],"'":["010","010","000","000","000"],"1":["010","110","010","010","111"],"2":["111","001","111","100","111"],"3":["111","001","111","001","111"],"9":["111","101","111","001","111"],"7":["111","001","010","010","010"],"0":["111","101","101","101","111"]," ":["000","000","000","000","000"]}
func label_tex(s, bg, fg):
	var im = Image.create(s.length() * 4 + 3, 9, false, Image.FORMAT_RGBA8); im.fill(bg)
	for i in s.length():
		var g = F.get(s[i], F[" "])
		for gy in 5:
			for gx in 3:
				if g[gy][gx] == "1": im.set_pixel(2 + i * 4 + gx, 2 + gy, fg)
	return ImageTexture.create_from_image(im)
func stripe_tex():
	var im = Image.create(32, 4, false, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 4: im.set_pixel(x, y, Color(1, 0.8, 0.05) if ((x + y) / 4) % 2 == 0 else Color(0.08, 0.08, 0.08))
	return ImageTexture.create_from_image(im)
func check_tex():
	var im = Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for x in 8:
		for y in 8: im.set_pixel(x, y, Color(0.85, 0.1, 0.1) if (x + y) % 2 == 0 else Color(0.95, 0.95, 0.92))
	return ImageTexture.create_from_image(im)
func pizza(p, pos, rr, slices_missing=0, n="Pizza"):
	var z0 = place_glb(p, "nove/pizza_cela.glb", 0.06, pos, randf() * TAU, n); z0.scale = Vector3.ONE * (rr / 0.22)
	for k in slices_missing: place_glb(p, "nove/pizza_kousek.glb", 0.04, pos + Vector3(rr * 1.2 + k * 0.15, 0, k * 0.12 - 0.1), randf() * TAU, "PizzaSlice")
	return z0
func pizza_old(p, pos, rr, slices_missing=0, n="Pizza"):
	var z = Node3D.new(); z.name = n; p.add_child(z); z.position = pos
	cyl(z, rr, 0.03, mat(Color(0.85, 0.6, 0.3), 0.8), Vector3(0, 0.015, 0), Vector3.ZERO, "Crust")
	cyl(z, rr * 0.88, 0.01, mat(Color(0.85, 0.2, 0.1), 0.7), Vector3(0, 0.032, 0), Vector3.ZERO, "Sauce")
	cyl(z, rr * 0.84, 0.01, mat(Color(1, 0.85, 0.4), 0.6), Vector3(0, 0.038, 0), Vector3.ZERO, "Cheese")
	for k in 9:
		var a = k * TAU / 9 + 0.3; var d = rr * (0.35 + (k % 3) * 0.17)
		cyl(z, rr * 0.11, 0.012, mat(Color(0.65, 0.12, 0.08), 0.6), Vector3(cos(a) * d, 0.045, sin(a) * d), Vector3.ZERO, "Pepperoni")
	for k in slices_missing:  # vykrojené dílky = tmavý klín talíře přes pizzu
		box(z, Vector3(rr, 0.06, rr * 0.5), mat(Color(0.92, 0.92, 0.9), 0.5), Vector3(cos(k * 0.8) * rr * 0.5, 0.03, sin(k * 0.8) * rr * 0.5), Vector3(0, -k * 0.8, 0), "MissingSlice")
	return z
func neon_sign(p, s, size, bg, fg, pos, rot=Vector3.ZERO, n="Sign"):
	return quad(p, size, mat(Color.WHITE, 0.5, 0, 2.2, label_tex(s, bg, fg)), pos, rot, n)
func build():
	var r = Node3D.new(); r.name = "VoxiesFunFactory1997"
	var W = 40.0; var D = 22.0; var H = 6.0
	var purple = mat(Color(0.32, 0.12, 0.45), 0.7); var teal = mat(Color(0.1, 0.65, 0.62), 0.5); var cream = mat(Color(0.93, 0.88, 0.74), 0.8)
	# terén + parkoviště
	box(r, Vector3(140, 0.2, 120), mat(Color(0.18, 0.3, 0.14), 0.95), Vector3(0, -0.1, 10), Vector3.ZERO, "Grass")
	box(r, Vector3(70, 0.05, 30), mat(Color(0.13, 0.13, 0.14), 0.9), Vector3(0, 0.02, D / 2 + 16), Vector3.ZERO, "Parking")
	for i in 14:
		box(r, Vector3(0.15, 0.06, 5), mat(Color(0.95, 0.95, 0.9)), Vector3(-26 + i * 4, 0.04, D / 2 + 9), Vector3.ZERO, "ParkLine")
		box(r, Vector3(0.15, 0.06, 5), mat(Color(0.95, 0.95, 0.9)), Vector3(-26 + i * 4, 0.04, D / 2 + 23), Vector3.ZERO, "ParkLine")
	box(r, Vector3(8, 0.05, 40), mat(Color(0.13, 0.13, 0.14), 0.9), Vector3(0, 0.03, D / 2 + 40), Vector3.ZERO, "Road")
	box(r, Vector3(10, 0.06, 3), mat(Color(0.55, 0.55, 0.55), 0.9), Vector3(0, 0.05, D / 2 + 1.5), Vector3.ZERO, "Sidewalk")
	# hlavní budova: fialový sokl, tyrkysový pruh, krémová horní část
	box(r, Vector3(W, 2.0, D), purple, Vector3(0, 1.0, 0), Vector3.ZERO, "WallLow")
	box(r, Vector3(W + 0.1, 0.5, D + 0.1), teal, Vector3(0, 2.25, 0), Vector3.ZERO, "WallStripe")
	box(r, Vector3(W, H - 2.5, D), cream, Vector3(0, 2.5 + (H - 2.5) / 2, 0), Vector3.ZERO, "WallUp")
	box(r, Vector3(W + 0.6, 0.4, D + 0.6), purple, Vector3(0, H + 0.2, 0), Vector3.ZERO, "Roof")
	# vstupní blok s věží
	box(r, Vector3(12, 9, 4), mat(Color(0.95, 0.2, 0.7), 0.5), Vector3(0, 4.5, D / 2 + 1.0), Vector3.ZERO, "EntranceTower")
	box(r, Vector3(12.4, 0.6, 4.4), teal, Vector3(0, 9.3, D / 2 + 1.0), Vector3.ZERO, "TowerCap")
	for i in 6:
		box(r, Vector3(1.6, 0.6, 0.3), mat([Color(1, 0.85, 0.2), Color(0.1, 0.7, 0.9)][i % 2], 0.5, 0, 0.8), Vector3(-5 + i * 2, 9.9, D / 2 + 3.1), Vector3.ZERO, "Crenel")
	neon_sign(r, "VOXIE'S", Vector2(10, 2.4), Color(0.25, 0.05, 0.35), Color(1, 0.9, 0.3), Vector3(0, 7.4, D / 2 + 3.02), Vector3.ZERO, "MainSign")
	neon_sign(r, "FUN FACTORY", Vector2(10, 1.2), Color(0.25, 0.05, 0.35), Color(0.4, 1, 0.95), Vector3(0, 5.4, D / 2 + 3.02), Vector3.ZERO, "SubSign")
	# vchod: dveře a stříška
	box(r, Vector3(5, 3, 0.2), mat(Color(0.6, 0.85, 1.0), 0.1, 0.2, 0.6), Vector3(0, 1.5, D / 2 + 3.0), Vector3.ZERO, "GlassDoors")
	box(r, Vector3(0.15, 3, 0.25), mat(Color(0.8, 0.8, 0.8), 0.3, 0.8), Vector3(0, 1.5, D / 2 + 3.05), Vector3.ZERO, "DoorBar")
	for i in 7:
		box(r, Vector3(1.0, 0.15, 3), mat([Color(0.95, 0.2, 0.7), Color(1, 1, 1)][i % 2], 0.6), Vector3(-3 + i, 3.5, D / 2 + 4.4), Vector3(0.15, 0, 0), "Awning")
	neon_sign(r, "OPEN", Vector2(1.6, 0.5), Color(0.1, 0.0, 0.0), Color(1, 0.2, 0.2), Vector3(3.4, 2.4, D / 2 + 3.05), Vector3.ZERO, "OpenSign")
	# obří kostičková hlava Voxieho na střeše
	var hd = Node3D.new(); hd.name = "VoxieHead"; r.add_child(hd); hd.position = Vector3(0, 10.2, D / 2 + 0.5)
	var brown = mat(Color(0.55, 0.32, 0.18), 0.7)
	box(hd, Vector3(4, 3.4, 3.4), brown, Vector3(0, 1.7, 0), Vector3.ZERO, "Head")
	for sx in [-1.5, 1.5]:
		box(hd, Vector3(1.1, 1.1, 0.8), brown, Vector3(sx, 3.7, 0), Vector3.ZERO, "Ear")
		box(hd, Vector3(0.6, 0.6, 0.82), mat(Color(1, 0.6, 0.75)), Vector3(sx, 3.7, 0.02), Vector3.ZERO, "EarIn")
		box(hd, Vector3(0.8, 0.8, 0.1), mat(Color(0.95, 0.95, 0.95)), Vector3(sx * 0.6, 2.2, 1.72), Vector3.ZERO, "Eye")
		box(hd, Vector3(0.4, 0.4, 0.12), mat(Color(0.2, 1, 0.4), 0.3, 0, 3.0), Vector3(sx * 0.6, 2.2, 1.75), Vector3.ZERO, "Pupil")
	box(hd, Vector3(1.8, 1.0, 0.5), mat(Color(0.85, 0.65, 0.45)), Vector3(0, 1.1, 1.9), Vector3.ZERO, "Snout")
	box(hd, Vector3(0.6, 0.4, 0.2), mat(Color(0.1, 0.05, 0.05)), Vector3(0, 1.4, 2.15), Vector3.ZERO, "Nose")
	box(hd, Vector3(1.6, 0.7, 0.3), mat(Color(1, 0.3, 0.7), 0.5), Vector3(0, -0.1, 1.6), Vector3.ZERO, "BowTie")
	# okna s pruhy světla a výlohy
	for i in 8:
		var x = -18 + i * 4.2
		if absf(x) < 6.5: continue
		box(r, Vector3(2.6, 1.6, 0.1), mat(Color(1, 0.8, 0.45), 0.3, 0, 1.4), Vector3(x, 3.8, D / 2 + 0.05), Vector3.ZERO, "Window")
		box(r, Vector3(2.8, 0.15, 0.2), purple, Vector3(x, 2.95, D / 2 + 0.1), Vector3.ZERO, "Sill")
	neon_sign(r, "PIZZA", Vector2(3.6, 0.9), Color(0.6, 0.05, 0.05), Color(1, 1, 1), Vector3(-15, 5.3, D / 2 + 0.06), Vector3.ZERO, "PizzaSign")
	neon_sign(r, "ARCADE", Vector2(3.8, 0.9), Color(0.05, 0.1, 0.4), Color(0.4, 1, 0.95), Vector3(15, 5.3, D / 2 + 0.06), Vector3.ZERO, "ArcadeSign")
	# hvězdičky a kostičky na fasádě
	for i in 18:
		box(r, Vector3(0.5, 0.5, 0.1), mat(Color.from_hsv(randf(), 0.7, 1.0), 0.5, 0, 0.6), Vector3(randf_range(-19, 19), randf_range(0.4, 1.6), D / 2 + 0.06), Vector3(0, 0, randf() * PI), "Confetti")
	# pylon u silnice
	box(r, Vector3(0.6, 7, 0.6), mat(Color(0.7, 0.7, 0.72), 0.4, 0.7), Vector3(-12, 3.5, D / 2 + 30), Vector3.ZERO, "Pylon")
	box(r, Vector3(5.6, 2.6, 0.6), mat(Color(0.25, 0.05, 0.35), 0.5), Vector3(-12, 7.6, D / 2 + 30), Vector3.ZERO, "PylonBox")
	neon_sign(r, "VOXIE'S", Vector2(5, 1.1), Color(0.25, 0.05, 0.35), Color(1, 0.9, 0.3), Vector3(-12, 8.1, D / 2 + 30.32), Vector3.ZERO, "PylonSign")
	neon_sign(r, "SINCE 1993", Vector2(5, 0.8), Color(0.25, 0.05, 0.35), Color(1, 0.5, 0.85), Vector3(-12, 7.0, D / 2 + 30.32), Vector3.ZERO, "PylonSign2")
	# lampy a auta z 90. let
	for x in [-22.0, -8.0, 8.0, 22.0]:
		cyl(r, 0.12, 6, mat(Color(0.3, 0.3, 0.32), 0.4, 0.7), Vector3(x, 3, D / 2 + 16), Vector3.ZERO, "LampPost")
		box(r, Vector3(1.0, 0.25, 0.5), mat(Color(1, 0.9, 0.7), 0.3, 0, 3.0), Vector3(x, 6.0, D / 2 + 16), Vector3.ZERO, "LampHead")
	for c in [[-18.0, 9.0, Color(0.7, 0.1, 0.1)], [-6.0, 9.0, Color(0.1, 0.3, 0.7)], [10.0, 23.0, Color(0.9, 0.85, 0.75)], [18.0, 9.0, Color(0.2, 0.5, 0.25)]]:
		var car = Node3D.new(); car.name = "Car"; r.add_child(car); car.position = Vector3(c[0], 0, D / 2 + c[1])
		box(car, Vector3(1.9, 0.8, 4.4), mat(c[2], 0.3, 0.5), Vector3(0, 0.65, 0), Vector3.ZERO, "Body")
		box(car, Vector3(1.7, 0.6, 2.2), mat(Color(0.3, 0.4, 0.5), 0.1, 0.3), Vector3(0, 1.35, -0.2), Vector3.ZERO, "Cabin")
		for wx in [-0.95, 0.95]:
			for wz in [-1.4, 1.4]:
				cyl(car, 0.35, 0.3, mat(Color(0.05, 0.05, 0.05)), Vector3(wx, 0.35, wz), Vector3(0, 0, PI / 2), "Wheel")
	# balónky u vchodu
	for sx in [-4.6, 4.6]:
		for b in 4:
			sph(r, 0.4, mat(Color.from_hsv(b * 0.23 + (0.1 if sx > 0 else 0.5), 0.75, 1.0), 0.3, 0, 0.3), Vector3(sx + randf_range(-0.4, 0.4), 4.2 + b * 0.3, D / 2 + 3.4), "Balloon")
	return r
func _init():
	seed(1993)
	var p = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(p, st); doc.write_to_filesystem(st, "out/voxies_fun_factory_exterier.glb")
	root.add_child(p)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03, 0.02, 0.08); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.35, 0.32, 0.55); e.ambient_light_energy = 0.7; e.glow_enabled = true; e.glow_intensity = 0.6; e.glow_bloom = 0.15
	e.fog_enabled = true; e.fog_light_color = Color(0.05, 0.03, 0.1); e.fog_density = 0.006
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var moon = DirectionalLight3D.new(); moon.rotation = Vector3(-0.7, 0.5, 0); moon.light_color = Color(0.6, 0.65, 1.0); moon.light_energy = 0.35; moon.shadow_enabled = true; root.add_child(moon)
	for x in [-22.0, -8.0, 8.0, 22.0]:
		var l = OmniLight3D.new(); l.position = Vector3(x, 5.6, 27); l.omni_range = 12; l.light_energy = 1.4; l.light_color = Color(1, 0.88, 0.65); root.add_child(l)
	for c in [[Vector3(0, 6, 17), Color(1, 0.4, 0.9)], [Vector3(-15, 4, 13), Color(1, 0.3, 0.2)], [Vector3(15, 4, 13), Color(0.3, 0.9, 1)], [Vector3(0, 12, 15), Color(0.3, 1, 0.5)]]:
		var l = OmniLight3D.new(); l.position = c[0]; l.omni_range = 12; l.light_energy = 2.0; l.light_color = c[1]; root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 60
	var shots = [[Vector3(14, 6, 58), Vector3(0, 5, 8), "a"], [Vector3(-34, 22, 52), Vector3(0, 4, 4), "b"], [Vector3(4, 2.2, 24), Vector3(0, 5, 12), "c"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/fabrika_nahled_%s.png" % s[2])
	quit()
