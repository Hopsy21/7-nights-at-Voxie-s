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
func build():
	var r = Node3D.new(); r.name = "KitchenDining"
	var W = 14.0; var D = 10.0; var H = 3.4; var KX = -2.0  # dělicí zeď kuchyně
	# podlaha: kuchyně dlaždice, jídelna šachovnice
	box(r, Vector3(W / 2 + KX, 0.1, D), mat(Color(0.7, 0.72, 0.7), 0.5), Vector3((-W / 2 + KX) / 2, -0.05, 0), Vector3.ZERO, "KitchenFloor")
	var fl = Node3D.new(); fl.name = "DiningFloor"; r.add_child(fl)
	for ix in int(W / 2 - KX):
		for iz in int(D):
			box(fl, Vector3(1, 0.1, 1), mat(Color(0.1, 0.1, 0.12) if (ix + iz) % 2 == 0 else Color(0.92, 0.92, 0.9), 0.4), Vector3(KX + 0.5 + ix, -0.05, -D / 2 + 0.5 + iz), Vector3.ZERO, "Tile")
	box(r, Vector3(W, 0.1, D), mat(Color(0.85, 0.83, 0.78), 0.9), Vector3(0, H + 0.05, 0), Vector3.ZERO, "Ceiling")
	# zdi: spodní obklad fialový, nahoře krémová, pruh 90s
	var low = mat(Color(0.35, 0.15, 0.45), 0.7); var up = mat(Color(0.93, 0.88, 0.75), 0.9); var strip = mat(Color(0.1, 0.75, 0.75), 0.5)
	var walls = [[Vector3(0, 0, D / 2), Vector3(W, 0, 0.2)], [Vector3(-W / 2, 0, 0), Vector3(0.2, 0, D)], [Vector3(W / 2, 0, 0), Vector3(0.2, 0, D)], [Vector3(-W / 4 - 1.0, 0, -D / 2), Vector3(W / 2 - 2.0, 0, 0.2)], [Vector3(W / 4 + 1.0, 0, -D / 2), Vector3(W / 2 - 2.0, 0, 0.2)]]
	for w in walls:
		var sz = Vector3(max(w[1].x, 0.2), 0, max(w[1].z, 0.2))
		box(r, Vector3(sz.x, 1.1, sz.z), low, w[0] + Vector3(0, 0.55, 0), Vector3.ZERO, "WallLow")
		box(r, Vector3(sz.x + 0.01, 0.12, sz.z + 0.01), strip, w[0] + Vector3(0, 1.16, 0), Vector3.ZERO, "WallStripe")
		box(r, Vector3(sz.x, H - 1.22, sz.z), up, w[0] + Vector3(0, 1.22 + (H - 1.22) / 2, 0), Vector3.ZERO, "WallUp")
	box(r, Vector3(4.0, 0.9, 0.2), up, Vector3(0, H - 0.45, -D / 2), Vector3.ZERO, "DoorHeader")
	# dělicí zeď kuchyně s výdejním okénkem a dveřmi (lítačky)
	box(r, Vector3(0.2, H, 3.0), up, Vector3(KX, H / 2, -3.5), Vector3.ZERO, "KitchenWallN")
	box(r, Vector3(0.2, H, 2.6), up, Vector3(KX, H / 2, 3.7), Vector3.ZERO, "KitchenWallS")
	box(r, Vector3(0.2, 1.0, 4.4), up, Vector3(KX, 0.5, 0.2), Vector3.ZERO, "PassWallLow")
	box(r, Vector3(0.2, 1.2, 4.4), up, Vector3(KX, H - 0.6, 0.2), Vector3.ZERO, "PassWallTop")
	box(r, Vector3(0.6, 0.06, 4.4), mat(Color(0.75, 0.76, 0.78), 0.3, 0.8), Vector3(KX, 1.03, 0.2), Vector3.ZERO, "PassShelf")
	for k in 2: box(r, Vector3(0.05, 1.9, 0.7), mat(Color(0.7, 0.72, 0.75), 0.3, 0.8), Vector3(KX, 0.95, -1.65 + k * 0.72), Vector3(0, 0.15 - k * 0.3, 0), "SwingDoor")
	box(r, Vector3(0.2, 0.3, 1.3), up, Vector3(KX, H - 0.15, -1.3), Vector3.ZERO, "DoorTop")
	quad(r, Vector2(1.3, 0.26), mat(Color.WHITE, 0.5, 0, 0, label_tex("STAFF ONLY", Color(0.8, 0.1, 0.1), Color(1, 1, 1))), Vector3(KX + 0.11, 2.95, -1.3), Vector3(0, PI / 2, 0), "StaffSign")
	quad(r, Vector2(3.2, 0.5), mat(Color.WHITE, 0.5, 0, 0, label_tex("PIZZA PICK-UP", Color(0.1, 0.1, 0.3), Color(1, 0.85, 0.2))), Vector3(KX + 0.11, 2.5, 0.2), Vector3(0, PI / 2, 0), "PickupSign")
	# --- KUCHYŇ ---
	var steel = mat(Color(0.78, 0.79, 0.8), 0.35, 0.3)
	# pec na pizzu: cihlová kopule
	var ov = Node3D.new(); ov.name = "PizzaOven"; r.add_child(ov); ov.position = Vector3(-W / 2 + 1.3, 0, 0.5); ov.rotation.y = -PI / 2
	box(ov, Vector3(1.9, 0.9, 1.7), mat(Color(0.55, 0.25, 0.15), 0.9), Vector3(0, 0.45, 0), Vector3.ZERO, "OvenBase")
	var dome = sph(ov, 0.85, mat(Color(0.6, 0.28, 0.16), 0.9), Vector3(0, 0.9, 0), "OvenDome"); dome.scale = Vector3(1.05, 0.75, 0.95)
	for k in 7: box(ov, Vector3(0.2, 0.08, 0.06), mat(Color(0.45, 0.2, 0.12), 0.9), Vector3(cos(k * PI / 6) * 0.42, 0.95 + sin(k * PI / 6) * 0.35, -0.8), Vector3(0, 0, k * PI / 6 - PI / 2), "ArchBrick")
	box(ov, Vector3(0.7, 0.38, 0.1), mat(Color(0.05, 0.03, 0.02), 0.9), Vector3(0, 1.08, -0.78), Vector3.ZERO, "OvenMouth")
	box(ov, Vector3(0.55, 0.12, 0.05), mat(Color(1, 0.45, 0.1), 0.5, 0, 3.0), Vector3(0, 0.96, -0.74), Vector3.ZERO, "OvenFire")
	cyl(ov, 0.14, 1.6, mat(Color(0.3, 0.3, 0.3), 0.5, 0.7), Vector3(0, 2.2, 0.2), Vector3.ZERO, "Chimney")
	box(ov, Vector3(0.12, 0.02, 1.2), mat(Color(0.7, 0.5, 0.3), 0.8), Vector3(0.75, 0.92, -1.2), Vector3(0, 0, 0), "PeelHandle")
	box(ov, Vector3(0.4, 0.02, 0.4), mat(Color(0.75, 0.75, 0.75), 0.3, 0.8), Vector3(0.75, 0.92, -1.95), Vector3.ZERO, "PeelBlade")
	pizza(ov, Vector3(0.75, 0.93, -1.95), 0.17, 0, "PizzaOnPeel")
	quad(ov, Vector2(1.2, 0.24), mat(Color.WHITE, 0.5, 0, 0, label_tex("PIZZA OVEN", Color(0.15, 0.08, 0.05), Color(1, 0.8, 0.3))), Vector3(0, 2.1, 0.05), Vector3(0, PI, 0), "OvenSign")
	# pracovní pulty z nerezu podél jižní a severní zdi
	for c in [[Vector3(-4.2, 0, 4.4), 4.0, 0.0], [Vector3(-4.2, 0, -4.4), 4.0, 0.0], [Vector3(-3.2, 0, 1.0), 1.6, PI / 2]]:
		var ct = Node3D.new(); ct.name = "Counter"; r.add_child(ct); ct.position = c[0]; ct.rotation.y = c[2]
		box(ct, Vector3(c[1], 0.06, 0.8), steel, Vector3(0, 0.92, 0), Vector3.ZERO, "Top")
		box(ct, Vector3(c[1], 0.85, 0.75), mat(Color(0.66, 0.67, 0.69), 0.4, 0.25), Vector3(0, 0.45, 0), Vector3.ZERO, "Cabinet")
	pizza(r, Vector3(-3.2, 0.95, 0.6), 0.22, 0, "PizzaRaw")
	pizza(r, Vector3(-3.2, 0.95, 1.4), 0.22, 2, "PizzaCut")
	cyl(r, 0.04, 0.5, mat(Color(0.75, 0.75, 0.75), 0.3, 0.9), Vector3(-3.4, 0.97, 1.0), Vector3(0, 0, PI / 2), "RollingPin")
	for k in 4:  # krabice od pizzy na sobě
		box(r, Vector3(0.42, 0.06, 0.42), mat(Color(0.85, 0.72, 0.5), 0.9), Vector3(-2.6, 0.98 + k * 0.065, 4.3), Vector3(0, k * 0.08, 0), "PizzaBox")
	quad(r, Vector2(0.35, 0.1), mat(Color.WHITE, 0.5, 0, 0, label_tex("VOXIE'S", Color(0.9, 0.1, 0.1), Color(1, 1, 1))), Vector3(-2.6, 1.22, 4.3), Vector3(-PI / 2, 0, 0), "BoxLogo")
	# sporák s hrnci, odsavač, dřez, lednice, mrazák
	box(r, Vector3(1.2, 0.9, 0.8), mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), Vector3(-5.2, 0.45, -4.4), Vector3.ZERO, "Stove")
	for k in 2: cyl(r, 0.18, 0.25, steel, Vector3(-5.5 + k * 0.6, 1.03, -4.4), Vector3.ZERO, "Pot")
	box(r, Vector3(1.6, 0.4, 0.9), steel, Vector3(-5.2, 2.5, -4.45), Vector3.ZERO, "Hood")
	box(r, Vector3(0.7, 0.2, 0.55), mat(Color(0.5, 0.52, 0.55), 0.2, 0.9), Vector3(-3.3, 0.86, -4.4), Vector3.ZERO, "Sink")
	cyl(r, 0.02, 0.3, steel, Vector3(-3.3, 1.1, -4.65), Vector3(0.6, 0, 0), "Faucet")
	box(r, Vector3(1.0, 2.1, 0.8), mat(Color(0.85, 0.86, 0.88), 0.3, 0.6), Vector3(-6.4, 1.05, 3.6), Vector3(0, PI / 2, 0), "Fridge")
	box(r, Vector3(0.04, 0.7, 0.05), steel, Vector3(-5.98, 1.3, 3.3), Vector3.ZERO, "FridgeHandle")
	box(r, Vector3(1.0, 2.1, 0.8), mat(Color(0.85, 0.86, 0.88), 0.3, 0.6), Vector3(-6.4, 1.05, -2.4), Vector3(0, PI / 2, 0), "Freezer")
	quad(r, Vector2(0.6, 0.14), mat(Color.WHITE, 0.5, 0, 0, label_tex("FREEZER", Color(0.1, 0.3, 0.7), Color(1, 1, 1))), Vector3(-5.99, 1.8, -2.4), Vector3(0, PI / 2, 0), "FreezerSign")
	# police s ingrediencemi
	box(r, Vector3(2.4, 0.04, 0.35), steel, Vector3(-4.2, 2.0, 4.75), Vector3.ZERO, "Shelf")
	for k in 8: cyl(r, 0.08, 0.22, mat([Color(0.85, 0.2, 0.1), Color(0.95, 0.9, 0.7), Color(0.3, 0.6, 0.2), Color(0.9, 0.8, 0.3)][k % 4], 0.6), Vector3(-5.2 + k * 0.28, 2.13, 4.75), Vector3.ZERO, "Jar")
	# --- JÍDELNA ---
	var cloth = mat(Color.WHITE, 0.8); cloth.albedo_texture = check_tex(); cloth.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; cloth.uv1_scale = Vector3(3, 2, 1)
	var chair_cols = [Color(0.85, 0.15, 0.15), Color(0.15, 0.35, 0.85), Color(1, 0.8, 0.1), Color(0.6, 0.2, 0.75)]
	var ti = 0
	for tx in [0.5, 3.2, 5.9]:
		for tz in [-2.6, 0.4, 3.2]:
			var t = Node3D.new(); t.name = "DiningTable%d" % ti; r.add_child(t); t.position = Vector3(tx, 0, tz)
			box(t, Vector3(1.6, 0.04, 0.9), cloth, Vector3(0, 0.76, 0), Vector3.ZERO, "TableCloth")
			for sx in [-0.7, 0.7]:
				for sz in [-0.35, 0.35]: cyl(t, 0.03, 0.74, mat(Color(0.3, 0.3, 0.3), 0.4, 0.7), Vector3(sx, 0.37, sz), Vector3.ZERO, "TableLeg")
			for sx in [-0.45, 0.45]:
				for sz in [-1, 1]:
					var cm = mat(chair_cols[(ti + int(sx > 0) + sz) % 4], 0.5)
					var ch = Node3D.new(); ch.name = "Chair"; t.add_child(ch); ch.position = Vector3(sx, 0, sz * 0.72)
					box(ch, Vector3(0.42, 0.05, 0.42), cm, Vector3(0, 0.45, 0), Vector3.ZERO, "Seat")
					box(ch, Vector3(0.42, 0.45, 0.05), cm, Vector3(0, 0.7, sz * 0.2), Vector3.ZERO, "Back")
					for lx in [-0.18, 0.18]:
						for lz in [-0.18, 0.18]: cyl(ch, 0.015, 0.45, mat(Color(0.7, 0.7, 0.7), 0.3, 0.8), Vector3(lx, 0.22, lz), Vector3.ZERO, "Leg")
			if ti % 2 == 0: pizza(t, Vector3(0, 0.78, 0), 0.25, ti % 4, "TablePizza")
			for k in 2: cyl(t, 0.04, 0.14, mat(chair_cols[(ti + k) % 4], 0.4), Vector3(-0.5 + k, 0.85, 0.15), Vector3.ZERO, "Cup")
			cyl(t, 0.12, 0.3, mat(Color(1, 1, 1), 0.5), Vector3(0.55, 0.93, -0.2), Vector3.ZERO, "PartyHat", 0.0)
			ti += 1
	# menu tabule nad výdejem a plakáty
	quad(r, Vector2(2.2, 0.9), mat(Color.WHITE, 0.5, 0, 0, label_tex("MENU", Color(0.1, 0.1, 0.1), Color(1, 1, 1))), Vector3(W / 2 - 0.11, 2.4, 0.4), Vector3(0, -PI / 2, 0), "MenuBoard")
	for k in 3:
		quad(r, Vector2(0.9, 0.3), mat(Color.WHITE, 0.5, 0, 0, label_tex(["PIZZA 4", "SODA 1", "CAKE 2"][k], Color(0.15, 0.1, 0.25), Color(1, 0.85, 0.2))), Vector3(W / 2 - 0.12, 1.75 - k * 0.38, 0.4), Vector3(0, -PI / 2, 0), "MenuItem")
	for k in 3:
		quad(r, Vector2(1.6, 0.36), mat(Color.WHITE, 0.5, 0, 0, label_tex(["VOXIE'S PIZZA", "EAT & PLAY", "SINCE 1993"][k], [Color(0.9, 0.1, 0.1), Color(0.1, 0.5, 0.8), Color(0.5, 0.2, 0.6)][k], Color(1, 1, 1))), Vector3(0.5 + k * 2.7, 2.3, D / 2 - 0.11), Vector3(0, PI, 0), "Poster")
	quad(r, Vector2(2.6, 0.45), mat(Color.WHITE, 0.5, 0, 0, label_tex("DINING HALL", Color(0.1, 0.5, 0.5), Color(1, 1, 1))), Vector3(0, H - 0.45, -D / 2 + 0.11), Vector3.ZERO, "DiningSign")
	# automat na pití
	box(r, Vector3(1.0, 1.9, 0.7), mat(Color(0.8, 0.1, 0.1), 0.4, 0.3), Vector3(W / 2 - 0.5, 0.95, -4.2), Vector3.ZERO, "SodaMachine")
	quad(r, Vector2(0.8, 0.22), mat(Color.WHITE, 0.5, 0, 0, label_tex("SODA", Color(1, 1, 1), Color(0.8, 0.1, 0.1))), Vector3(W / 2 - 0.5, 1.6, -3.84), Vector3.ZERO, "SodaSign")
	# odpadkový koš, světla
	cyl(r, 0.25, 0.8, mat(Color(0.2, 0.5, 0.3), 0.6), Vector3(KX + 0.5, 0.4, -4.3), Vector3.ZERO, "TrashCan")
	for x in [-4.5, 1.0, 4.5]:
		for z in [-2.5, 2.5]:
			box(r, Vector3(1.2, 0.03, 0.4), mat(Color(1, 0.97, 0.85), 0.2, 0, 2.0), Vector3(x, H - 0.03, z), Vector3.ZERO, "Light")
	var m1 = Node3D.new(); m1.name = "Cam_Kitchen"; r.add_child(m1); m1.position = Vector3(-W / 2 + 0.3, 2.9, -D / 2 + 0.3)
	var m2 = Node3D.new(); m2.name = "Cam_Dining"; r.add_child(m2); m2.position = Vector3(W / 2 - 0.3, 2.9, D / 2 - 0.3)
	return r
func _init():
	seed(97)
	var p = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(p, st); doc.write_to_filesystem(st, "out/mistnost_kuchyne_jidelna.glb")
	root.add_child(p)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.02, 0.03); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.58, 0.55); e.ambient_light_energy = 0.6; e.glow_enabled = true; e.glow_intensity = 0.25
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	for x in [-4.5, 1.0, 4.5]:
		var l = OmniLight3D.new(); l.position = Vector3(x, 3.0, 0); l.omni_range = 7; l.light_energy = 1.0; l.light_color = Color(1, 0.96, 0.88); root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 72
	var shots = [[Vector3(6.3, 2.4, -4.5), Vector3(0, 0.6, 1.5), "a"], [Vector3(-2.6, 1.8, -3.0), Vector3(-6.0, 0.9, 1.5), "b"], [Vector3(-3.8, 1.7, 3.6), Vector3(-5.6, 1.0, -1.0), "c"], [Vector3(2.0, 1.4, -0.6), Vector3(3.2, 0.7, 0.4), "d"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/kuchyne_nahled_%s.png" % s[2])
	quit()
