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
func _init():
	seed(2)
	var r = Node3D.new(); root.add_child(r)
	box(r, Vector3(14, 0.1, 14), mat(Color(0.12, 0.1, 0.09), 0.95), Vector3(0, -0.05, 0), Vector3.ZERO, "Floor")
	box(r, Vector3(14, 4, 0.2), mat(Color(0.1, 0.08, 0.07), 0.95), Vector3(0, 2, -3), Vector3.ZERO, "Wall")
	box(r, Vector3(14, 1.1, 0.22), mat(Color(0.14, 0.06, 0.16), 0.9), Vector3(0, 0.55, -2.95), Vector3.ZERO, "WallLow")
	for i in 60:
		var s = randf_range(0.3, 1.4)
		box(r, Vector3(s, 0.02, s * randf_range(0.5, 1.2)), mat(Color(0.03, 0.03, 0.03), 1.0), Vector3(randf_range(-4, 4), 0.01, randf_range(-2.8, 3)), Vector3(0, randf() * PI, 0), "Soot")
	for i in 18:
		box(r, Vector3(randf_range(0.1, 0.9), randf_range(0.04, 0.12), randf_range(0.1, 0.4)), mat(Color(0.08, 0.06, 0.05), 0.9), Vector3(randf_range(-3.5, 3.5), 0.05, randf_range(-2.5, 2.5)), Vector3(randf() * 0.3, randf() * PI, randf() * 0.3), "Debris")
	for i in 14:
		sph(r, 0.015, mat(Color(1, 0.35, 0.05), 0.5, 0, 2.0), Vector3(randf_range(-2, 2), 0.03, randf_range(-1.5, 1.5)), "Ember")
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_file("out/znicen_voxie.glb", st)
	var v = d.generate_scene(st)
	var holder = Node3D.new(); r.add_child(holder); holder.add_child(v)
	var a = aabb_of(v); var sc = 1.9 / a.size.y
	v.scale = Vector3.ONE * sc
	v.position = Vector3(-(a.position.x + a.size.x / 2) * sc, -a.position.y * sc, -(a.position.z + a.size.z / 2) * sc)
	# leží na zádech, trochu natočený, hlava na stranu
	holder.rotation = Vector3(-PI / 2 + 0.05, 0.4, 0.15)
	holder.position = Vector3(0, 0.42, 0.6)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.3, 0.28, 0.35); e.ambient_light_energy = 0.6; e.glow_enabled = true; e.glow_intensity = 0.5
	e.fog_enabled = true; e.fog_light_color = Color(0.04, 0.03, 0.03); e.fog_density = 0.04
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var fl = SpotLight3D.new(); fl.light_color = Color(1, 0.95, 0.8); fl.spot_range = 10; fl.spot_angle = 24; fl.light_energy = 12; fl.shadow_enabled = true; root.add_child(fl)
	var em = OmniLight3D.new(); em.light_color = Color(1, 0.4, 0.1); em.omni_range = 3; em.light_energy = 0.8; em.position = Vector3(-1.5, 0.3, 1.5); root.add_child(em)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 55
	var shots = [[Vector3(1.3, 1.3, 2.6), Vector3(-0.1, 0.25, 0.3), "a"], [Vector3(-0.3, 3.6, 0.9), Vector3(0, 0, 0.5), "b"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1]); fl.look_at_from_position(s[0] + Vector3(0.2, 0.1, 0), s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/ohoreny_voxie_lezi_%s.png" % s[2])
	quit()
