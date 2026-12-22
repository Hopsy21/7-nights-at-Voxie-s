extends SceneTree
# Kancelář pana Vojtěcha (místnost X): 8 x 6 m, vchod ze severu. Kalendář červen 1997 se zakroužkovaným 14.
func mat(c, rough=0.6, met=0.0, e=0.0, tex=null):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met
	if e > 0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	if tex: m.albedo_texture = tex; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot=Vector3.ZERO, n="Cyl", top=-1.0):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r if top < 0 else top; c.bottom_radius = r; c.height = h; c.radial_segments = 20; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func sph(p, r, m, pos, n="Ball"):
	var mi = MeshInstance3D.new(); var s = SphereMesh.new(); s.radius = r; s.height = r * 2; s.material = m; mi.mesh = s; mi.position = pos; mi.name = n; p.add_child(mi); return mi
func quad(p, s, m, pos, rot=Vector3.ZERO, n="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
const F = {"A":["010","101","111","101","101"],"B":["110","101","110","101","110"],"C":["111","100","100","100","111"],"D":["110","101","101","101","110"],"E":["111","100","110","100","111"],"F":["111","100","110","100","100"],"H":["101","101","111","101","101"],"I":["111","010","010","010","111"],"J":["001","001","001","101","111"],"K":["101","110","100","110","101"],"L":["100","100","100","100","111"],"M":["101","111","111","101","101"],"N":["101","111","111","111","101"],"O":["111","101","101","101","111"],"P":["111","101","111","100","100"],"R":["110","101","110","101","101"],"S":["111","100","111","001","111"],"T":["111","010","010","010","010"],"U":["101","101","101","101","111"],"V":["101","101","101","101","010"],"W":["101","101","111","111","101"],"X":["101","101","010","101","101"],"Y":["101","101","010","010","010"],"Z":["111","001","010","100","111"],"Ě":["111","100","110","100","111"],"Ř":["110","101","110","101","101"],"'":["010","010","000","000","000"],"!":["010","010","010","000","010"],"0":["111","101","101","101","111"],"1":["010","110","010","010","111"],"2":["111","001","111","100","111"],"3":["111","001","111","001","111"],"4":["101","101","111","001","001"],"5":["111","100","111","001","111"],"6":["111","100","111","101","111"],"7":["111","001","010","010","010"],"8":["111","101","111","101","111"],"9":["111","101","111","001","111"],"-":["000","000","111","000","000"]," ":["000","000","000","000","000"]}
func txt(im, s, x, y, c, k=1):
	for i in s.length():
		var g = F.get(s[i], F[" "])
		for gy in 5:
			for gx in 3:
				if g[gy][gx] == "1": im.fill_rect(Rect2i(x + i * 4 * k + gx * k, y + gy * k, k, k), c)
func calendar_tex():
	# Červen 1997 (1. června = neděle). 14. je zakroužkované červeně, dny po 14. jsou prázdné / přeškrtnuté nejsou – kalendář se zastavil.
	var im = Image.create(120, 150, false, Image.FORMAT_RGBA8); im.fill(Color(0.96, 0.94, 0.86))
	# horní obrázek: Voxie a dort
	im.fill_rect(Rect2i(0, 0, 120, 52), Color(0.35, 0.12, 0.45))
	im.fill_rect(Rect2i(46, 10, 28, 30), Color(0.55, 0.38, 0.62)); im.fill_rect(Rect2i(46, 5, 8, 8), Color(0.55, 0.38, 0.62)); im.fill_rect(Rect2i(66, 5, 8, 8), Color(0.55, 0.38, 0.62))
	im.fill_rect(Rect2i(52, 18, 4, 4), Color(0.2, 1, 0.4)); im.fill_rect(Rect2i(64, 18, 4, 4), Color(0.2, 1, 0.4)); im.fill_rect(Rect2i(54, 30, 12, 3), Color(1, 0.5, 0.85))
	im.fill_rect(Rect2i(82, 30, 22, 14), Color(1, 0.85, 0.9)); for k in 4: im.fill_rect(Rect2i(85 + k * 5, 24, 1, 6), Color(1, 1, 0.5))
	txt(im, "VOXIE'S FUN FACTORY", 22, 44, Color(1, 0.85, 0.3))
	txt(im, "JUNE 1997", 42, 56, Color(0.7, 0.1, 0.2), 1)
	var days = ["S", "M", "T", "W", "T", "F", "S"]
	for d in 7: txt(im, days[d], 8 + d * 16, 66, Color(0.2, 0.2, 0.2))
	for day in range(1, 31):
		var idx = day - 1; var col = idx % 7; var row = idx / 7
		var x = 4 + col * 16; var y = 74 + row * 14
		im.fill_rect(Rect2i(x, y, 15, 13), Color(0.85, 0.83, 0.76)); im.fill_rect(Rect2i(x + 1, y + 1, 13, 11), Color(0.98, 0.97, 0.92))
		txt(im, str(day), x + 2, y + 2, Color(0.15, 0.15, 0.15) if col != 0 else Color(0.75, 0.1, 0.1))
		if day == 14:
			for a in 40:  # červený kroužek fixou
				var t = a / 40.0 * TAU
				for w in 2: im.set_pixel(x + 7 + int(cos(t) * (7 + w)), y + 6 + int(sin(t) * (6 + w)), Color(0.85, 0.05, 0.05))
			txt(im, "PARTY", x - 2, y + 9, Color(0.85, 0.05, 0.05))
		if day < 14:  # odškrtnuté dny
			for k in 9: im.set_pixel(x + 3 + k, y + 2 + k, Color(0.2, 0.2, 0.6)); im.set_pixel(x + 11 - k, y + 2 + k, Color(0.2, 0.2, 0.6))
	txt(im, "FIX THE LOCKS!", 32, 143, Color(0.85, 0.05, 0.05))
	return ImageTexture.create_from_image(im)
func photo_tex():
	var im = Image.create(40, 30, false, Image.FORMAT_RGBA8); im.fill(Color(0.85, 0.8, 0.65))
	im.fill_rect(Rect2i(2, 2, 36, 26), Color(0.55, 0.45, 0.35))
	im.fill_rect(Rect2i(8, 8, 8, 18), Color(0.25, 0.25, 0.3)); im.fill_rect(Rect2i(9, 4, 6, 6), Color(0.9, 0.75, 0.6))  # Vojtěch
	im.fill_rect(Rect2i(20, 6, 12, 20), Color(0.55, 0.38, 0.62)); im.fill_rect(Rect2i(20, 3, 3, 4), Color(0.55, 0.38, 0.62)); im.fill_rect(Rect2i(29, 3, 3, 4), Color(0.55, 0.38, 0.62))  # Voxie
	im.set_pixel(23, 10, Color(0.2, 1, 0.4)); im.set_pixel(28, 10, Color(0.2, 1, 0.4))
	return ImageTexture.create_from_image(im)
func blueprint_tex():
	var im = Image.create(64, 48, false, Image.FORMAT_RGBA8); im.fill(Color(0.1, 0.25, 0.55))
	var w = Color(0.8, 0.9, 1)
	for x in range(0, 64, 8): for y in 48: im.set_pixel(x, y, Color(0.15, 0.32, 0.62))
	for y in range(0, 48, 8): for x in 64: im.set_pixel(x, y, Color(0.15, 0.32, 0.62))
	im.fill_rect(Rect2i(24, 6, 16, 14), w); im.fill_rect(Rect2i(25, 7, 14, 12), Color(0.1, 0.25, 0.55))
	im.fill_rect(Rect2i(22, 20, 20, 18), w); im.fill_rect(Rect2i(23, 21, 18, 16), Color(0.1, 0.25, 0.55))
	for k in 4: im.fill_rect(Rect2i(26 + k * 4, 24, 2, 2), Color(1, 0.4, 0.3))  # pružinové zámky
	txt(im, "SPRINGLOCK", 12, 40, w)
	return ImageTexture.create_from_image(im)
func label_tex(s, bg, fg):
	var im = Image.create(s.length() * 4 + 3, 9, false, Image.FORMAT_RGBA8); im.fill(bg); txt(im, s, 2, 2, fg); return ImageTexture.create_from_image(im)
func build():
	var r = Node3D.new(); r.name = "KancelarVojtecha"
	var W = 8.0; var D = 6.0; var H = 3.0
	# parkety + tmavě zelené tapety s lištou, dřevěný obklad dole
	var floor_m = mat(Color(0.42, 0.26, 0.14), 0.7); box(r, Vector3(W, 0.1, D), floor_m, Vector3(0, -0.05, 0), Vector3.ZERO, "Floor")
	for i in 16: box(r, Vector3(0.01, 0.005, D), mat(Color(0.3, 0.18, 0.09)), Vector3(-W / 2 + i * 0.5, 0.002, 0), Vector3.ZERO, "FloorGap")
	box(r, Vector3(W, 0.1, D), mat(Color(0.75, 0.72, 0.66), 0.9), Vector3(0, H + 0.05, 0), Vector3.ZERO, "Ceiling")
	var paper = mat(Color(0.12, 0.25, 0.18), 0.85); var panel = mat(Color(0.32, 0.18, 0.09), 0.6)
	var walls = [[Vector3(0, 0, D / 2), Vector3(W, 0, 0.15)], [Vector3(-W / 2, 0, 0), Vector3(0.15, 0, D)], [Vector3(W / 2, 0, 0), Vector3(0.15, 0, D)], [Vector3(-W / 4 - 0.6, 0, -D / 2), Vector3(W / 2 - 1.2, 0, 0.15)], [Vector3(W / 4 + 0.6, 0, -D / 2), Vector3(W / 2 - 1.2, 0, 0.15)]]
	for w in walls:
		var sz = Vector3(max(w[1].x, 0.15), 0, max(w[1].z, 0.15))
		box(r, Vector3(sz.x, 1.0, sz.z), panel, w[0] + Vector3(0, 0.5, 0), Vector3.ZERO, "WallPanel")
		box(r, Vector3(sz.x + 0.03, 0.06, sz.z + 0.03), mat(Color(0.25, 0.13, 0.06)), w[0] + Vector3(0, 1.02, 0), Vector3.ZERO, "ChairRail")
		box(r, Vector3(sz.x, H - 1.0, sz.z), paper, w[0] + Vector3(0, 1.0 + (H - 1.0) / 2, 0), Vector3.ZERO, "WallPaper")
	box(r, Vector3(2.4, 0.8, 0.15), paper, Vector3(0, H - 0.4, -D / 2), Vector3.ZERO, "DoorHeader")
	# dveře (pootevřené dovnitř) se jmenovkou
	var dr = Node3D.new(); dr.name = "OfficeDoor"; r.add_child(dr); dr.position = Vector3(-1.2, 0, -D / 2 + 0.08); dr.rotation.y = -1.1
	box(dr, Vector3(1.1, 2.15, 0.05), mat(Color(0.35, 0.2, 0.1), 0.5), Vector3(0.55, 1.08, 0), Vector3.ZERO, "DoorLeaf")
	sph(dr, 0.035, mat(Color(0.85, 0.7, 0.3), 0.2, 0.9), Vector3(0.98, 1.0, -0.05), "DoorKnob")
	quad(dr, Vector2(0.5, 0.11), mat(Color.WHITE, 0.4, 0, 0, label_tex("V. MAJITEL", Color(0.85, 0.7, 0.3), Color(0.1, 0.05, 0.02))), Vector3(0.55, 1.6, -0.03), Vector3(0, PI, 0), "NamePlate")
	# koberec
	box(r, Vector3(3.6, 0.01, 2.6), mat(Color(0.5, 0.1, 0.12), 0.95), Vector3(0, 0.005, 0.9), Vector3.ZERO, "Rug")
	box(r, Vector3(3.3, 0.012, 2.3), mat(Color(0.75, 0.55, 0.2), 0.95), Vector3(0, 0.006, 0.9), Vector3.ZERO, "RugBorder")
	box(r, Vector3(3.1, 0.014, 2.1), mat(Color(0.5, 0.1, 0.12), 0.95), Vector3(0, 0.007, 0.9), Vector3.ZERO, "RugInner")
	# psací stůl majitele (masivní dřevo) + kožené křeslo
	var wood = mat(Color(0.3, 0.16, 0.07), 0.45); var dk = mat(Color(0.2, 0.1, 0.04), 0.5)
	box(r, Vector3(2.0, 0.06, 0.95), wood, Vector3(0, 0.78, 1.2), Vector3.ZERO, "DeskTop")
	box(r, Vector3(1.9, 0.02, 0.85), mat(Color(0.15, 0.3, 0.18), 0.8), Vector3(0, 0.815, 1.2), Vector3.ZERO, "DeskLeather")
	for sx in [-1, 1]:
		box(r, Vector3(0.55, 0.75, 0.9), dk, Vector3(sx * 0.7, 0.375, 1.2), Vector3.ZERO, "DeskPedestal")
		for k in 3: box(r, Vector3(0.45, 0.18, 0.02), wood, Vector3(sx * 0.7, 0.15 + k * 0.22, 0.745), Vector3.ZERO, "Drawer")
	box(r, Vector3(0.9, 0.6, 0.03), dk, Vector3(0, 0.45, 1.6), Vector3.ZERO, "DeskModesty")
	var ch = Node3D.new(); ch.name = "OwnerChair"; r.add_child(ch); ch.position = Vector3(0.1, 0, 2.05); ch.rotation.y = PI + 0.25
	var leather = mat(Color(0.25, 0.08, 0.05), 0.35)
	box(ch, Vector3(0.6, 0.12, 0.55), leather, Vector3(0, 0.5, 0), Vector3.ZERO, "Seat")
	box(ch, Vector3(0.6, 0.8, 0.12), leather, Vector3(0, 0.95, 0.26), Vector3(-0.1, 0, 0), "Back")
	for sx in [-1, 1]: box(ch, Vector3(0.08, 0.2, 0.5), leather, Vector3(sx * 0.32, 0.65, 0), Vector3.ZERO, "Arm")
	cyl(ch, 0.04, 0.4, mat(Color(0.6, 0.6, 0.62), 0.3, 0.8), Vector3(0, 0.25, 0), Vector3.ZERO, "Post")
	for k in 5: box(ch, Vector3(0.32, 0.04, 0.05), mat(Color(0.15, 0.15, 0.15)), Vector3(cos(k * TAU / 5) * 0.16, 0.04, sin(k * TAU / 5) * 0.16), Vector3(0, -k * TAU / 5, 0), "BaseLeg")
	# věci na stole: psací stroj, lampa, telefon, fotka, papíry s plánem obleku, popelník, hrnek, klíč na šňůrce chybí (jen háček)
	var tw = Node3D.new(); tw.name = "Typewriter"; r.add_child(tw); tw.position = Vector3(-0.35, 0.82, 1.15)
	box(tw, Vector3(0.42, 0.12, 0.32), mat(Color(0.1, 0.12, 0.1), 0.35, 0.3), Vector3(0, 0.06, 0), Vector3.ZERO, "Body")
	cyl(tw, 0.035, 0.46, mat(Color(0.08, 0.08, 0.08)), Vector3(0, 0.15, 0.1), Vector3(0, 0, PI / 2), "Platen")
	box(tw, Vector3(0.22, 0.2, 0.003), mat(Color(0.97, 0.96, 0.9)), Vector3(0, 0.25, 0.12), Vector3(-0.2, 0, 0), "PaperSheet")
	for k in 12: cyl(tw, 0.012, 0.01, mat(Color(0.9, 0.9, 0.85)), Vector3(-0.15 + (k % 6) * 0.06, 0.125, -0.06 - (k / 6) * 0.05), Vector3.ZERO, "Key")
	var lp = Node3D.new(); lp.name = "BankerLamp"; r.add_child(lp); lp.position = Vector3(0.75, 0.82, 1.4)
	cyl(lp, 0.08, 0.02, mat(Color(0.8, 0.65, 0.3), 0.2, 0.9), Vector3(0, 0.01, 0), Vector3.ZERO, "Base")
	cyl(lp, 0.012, 0.32, mat(Color(0.8, 0.65, 0.3), 0.2, 0.9), Vector3(0, 0.17, 0), Vector3.ZERO, "Stem")
	var sh = cyl(lp, 0.07, 0.3, mat(Color(0.05, 0.4, 0.15), 0.2), Vector3(0, 0.34, -0.05), Vector3(0, 0, PI / 2), "Shade"); sh.scale = Vector3(1, 1, 0.55)
	box(lp, Vector3(0.26, 0.02, 0.06), mat(Color(1, 0.85, 0.55), 0.3, 0, 2.5), Vector3(0, 0.3, -0.05), Vector3.ZERO, "Glow")
	box(r, Vector3(0.2, 0.07, 0.2), mat(Color(0.08, 0.08, 0.08), 0.3), Vector3(0.45, 0.855, 0.95), Vector3(0, 0.3, 0), "Phone")
	box(r, Vector3(0.22, 0.035, 0.05), mat(Color(0.08, 0.08, 0.08), 0.3), Vector3(0.45, 0.905, 0.9), Vector3(0, 0.3, 0), "Handset")
	var fr = Node3D.new(); fr.name = "PhotoFrame"; r.add_child(fr); fr.position = Vector3(0.75, 0.82, 1.0); fr.rotation.y = PI + 0.5
	box(fr, Vector3(0.22, 0.17, 0.02), mat(Color(0.8, 0.65, 0.3), 0.2, 0.9), Vector3(0, 0.1, 0), Vector3(-0.2, 0, 0), "Frame")
	quad(fr, Vector2(0.19, 0.14), mat(Color.WHITE, 0.6, 0, 0, photo_tex()), Vector3(0, 0.1, 0.012), Vector3(-0.2, 0, 0), "Photo")
	quad(r, Vector2(0.55, 0.42), mat(Color.WHITE, 0.8, 0, 0, blueprint_tex()), Vector3(0.1, 0.83, 1.35), Vector3(-PI / 2, 0, 0.15), "SuitBlueprint")
	cyl(r, 0.07, 0.025, mat(Color(0.5, 0.5, 0.55), 0.2, 0.8), Vector3(-0.75, 0.835, 1.45), Vector3.ZERO, "Ashtray")
	cyl(r, 0.04, 0.09, mat(Color(0.9, 0.9, 0.88), 0.3), Vector3(-0.8, 0.865, 1.0), Vector3.ZERO, "Mug")
	# kalendář na zdi za stolem (jih), velký a čitelný
	box(r, Vector3(0.96, 1.2, 0.02), mat(Color(0.3, 0.15, 0.08)), Vector3(0, 1.85, D / 2 - 0.085), Vector3.ZERO, "CalendarBoard")
	quad(r, Vector2(0.9, 1.125), mat(Color.WHITE, 0.8, 0, 0, calendar_tex()), Vector3(0, 1.85, D / 2 - 0.1), Vector3(0, PI, 0), "Calendar")
	cyl(r, 0.01, 0.04, mat(Color(0.7, 0.7, 0.7), 0.3, 0.9), Vector3(0, 2.45, D / 2 - 0.1), Vector3(PI / 2, 0, 0), "CalendarNail")
	# vypínač obleku na východní zdi (velká červená páka) – zatím ve stavu ON
	var sw = Node3D.new(); sw.name = "SuitSwitch"; r.add_child(sw); sw.position = Vector3(W / 2 - 0.09, 1.4, 1.6); sw.rotation.y = -PI / 2
	box(sw, Vector3(0.5, 0.7, 0.12), mat(Color(0.35, 0.37, 0.35), 0.4, 0.7), Vector3(0, 0, 0.06), Vector3.ZERO, "SwitchBox")
	box(sw, Vector3(0.42, 0.09, 0.005), mat(Color(1, 0.85, 0.05)), Vector3(0, 0.28, 0.123), Vector3.ZERO, "Warning")
	quad(sw, Vector2(0.4, 0.08), mat(Color.WHITE, 0.4, 0, 0, label_tex("SUIT POWER", Color(1, 0.85, 0.05), Color(0.05, 0.05, 0.05))), Vector3(0, 0.28, 0.127), Vector3.ZERO, "SwitchLabel")
	var lever = Node3D.new(); lever.name = "Lever"; sw.add_child(lever); lever.position = Vector3(0, -0.05, 0.13); lever.rotation.x = -0.6
	box(lever, Vector3(0.04, 0.3, 0.04), mat(Color(0.6, 0.6, 0.6), 0.3, 0.8), Vector3(0, 0.15, 0), Vector3.ZERO, "LeverArm")
	sph(lever, 0.05, mat(Color(0.85, 0.05, 0.05), 0.3), Vector3(0, 0.3, 0), "LeverKnob")
	sph(sw, 0.025, mat(Color(0.2, 1, 0.3), 0.3, 0, 4), Vector3(0.17, -0.25, 0.13), "OnLed")
	# knihovna, kartotéky, trezor, věšák s Voxieho hlavou (náhradní), plakát
	var bk = Node3D.new(); bk.name = "Bookshelf"; r.add_child(bk); bk.position = Vector3(-W / 2 + 0.22, 0, 1.2)
	box(bk, Vector3(0.38, 2.2, 1.6), dk, Vector3(0, 1.1, 0), Vector3.ZERO, "Case")
	var bc = [Color(0.5, 0.1, 0.1), Color(0.1, 0.25, 0.45), Color(0.15, 0.35, 0.15), Color(0.6, 0.5, 0.25), Color(0.25, 0.1, 0.3)]
	for sh_ in 4:
		var y = 0.15 + sh_ * 0.52
		box(bk, Vector3(0.34, 0.03, 1.5), wood, Vector3(0.02, y, 0), Vector3.ZERO, "Shelf")
		var z = -0.68
		while z < 0.66:
			var t = randf_range(0.04, 0.08); var hh = randf_range(0.28, 0.4)
			box(bk, Vector3(0.26, hh, t), mat(bc[randi() % 5], 0.7), Vector3(0.04, y + 0.015 + hh / 2, z + t / 2), Vector3.ZERO, "Book")
			z += t + 0.005
	for k in 2:
		var fc = Node3D.new(); fc.name = "FileCabinet"; r.add_child(fc); fc.position = Vector3(-W / 2 + 0.3, 0, -1.3 + k * 0.55)
		box(fc, Vector3(0.6, 1.35, 0.5), mat(Color(0.4, 0.42, 0.38), 0.4, 0.6), Vector3(0, 0.675, 0), Vector3.ZERO, "Cabinet")
		for d in 4:
			box(fc, Vector3(0.01, 0.28, 0.44), mat(Color(0.46, 0.48, 0.44), 0.4, 0.6), Vector3(0.305, 0.18 + d * 0.32, 0), Vector3.ZERO, "Drawer")
			box(fc, Vector3(0.03, 0.03, 0.12), mat(Color(0.75, 0.75, 0.75), 0.2, 0.9), Vector3(0.32, 0.26 + d * 0.32, 0), Vector3.ZERO, "Handle")
	var sf = Node3D.new(); sf.name = "Safe"; r.add_child(sf); sf.position = Vector3(W / 2 - 0.45, 0, -1.6); sf.rotation.y = -PI / 2
	box(sf, Vector3(0.7, 0.85, 0.65), mat(Color(0.18, 0.2, 0.22), 0.35, 0.8), Vector3(0, 0.425, 0), Vector3.ZERO, "SafeBody")
	cyl(sf, 0.09, 0.04, mat(Color(0.75, 0.7, 0.5), 0.2, 0.9), Vector3(0.1, 0.5, 0.34), Vector3(PI / 2, 0, 0), "Dial")
	box(sf, Vector3(0.04, 0.2, 0.04), mat(Color(0.75, 0.7, 0.5), 0.2, 0.9), Vector3(-0.15, 0.45, 0.34), Vector3.ZERO, "SafeHandle")
	# věšák s náhradní hlavou Voxieho na skříňce
	box(r, Vector3(0.9, 0.9, 0.5), dk, Vector3(W / 2 - 0.35, 0.45, 0.0), Vector3.ZERO, "Sideboard")
	var hd = Node3D.new(); hd.name = "SpareVoxieHead"; r.add_child(hd); hd.position = Vector3(W / 2 - 0.4, 0.9, 0.0); hd.rotation.y = -PI / 2 - 0.4
	box(hd, Vector3(0.4, 0.38, 0.4), mat(Color(0.5, 0.36, 0.6), 0.5, 0.25), Vector3(0, 0.19, 0), Vector3.ZERO, "Head")
	for sx in [-1, 1]: box(hd, Vector3(0.12, 0.12, 0.08), mat(Color(0.5, 0.36, 0.6), 0.5, 0.25), Vector3(sx * 0.15, 0.42, 0), Vector3.ZERO, "Ear")
	for sx in [-1, 1]: box(hd, Vector3(0.07, 0.07, 0.02), mat(Color(0.05, 0.05, 0.05)), Vector3(sx * 0.09, 0.24, 0.205), Vector3.ZERO, "EyeHole")  # oči nesvítí – prázdná hlava
	box(hd, Vector3(0.18, 0.05, 0.02), mat(Color(1, 0.5, 0.85)), Vector3(0, 0.09, 0.205), Vector3.ZERO, "BowTie")
	# zarámovaný plakát „Grand Opening 1993“ a hodiny zastavené ve 20:00
	box(r, Vector3(0.02, 0.9, 0.65), mat(Color(0.8, 0.65, 0.3), 0.2, 0.9), Vector3(-W / 2 + 0.085, 1.9, -1.0), Vector3.ZERO, "PosterFrame")
	quad(r, Vector2(0.6, 0.85), mat(Color.WHITE, 0.8, 0, 0, label_tex("OPEN 1993", Color(0.35, 0.12, 0.45), Color(1, 0.85, 0.3))), Vector3(-W / 2 + 0.1, 1.9, -1.0), Vector3(0, PI / 2, 0), "Poster")
	var clk = Node3D.new(); clk.name = "WallClock"; r.add_child(clk); clk.position = Vector3(1.6, 2.2, D / 2 - 0.09)
	cyl(clk, 0.18, 0.04, mat(Color(0.3, 0.15, 0.08)), Vector3.ZERO, Vector3(PI / 2, 0, 0), "Rim")
	cyl(clk, 0.16, 0.045, mat(Color(0.95, 0.93, 0.85)), Vector3(0, 0, -0.003), Vector3(PI / 2, 0, 0), "Face")
	box(clk, Vector3(0.015, 0.12, 0.005), mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0.06, -0.03), Vector3.ZERO, "MinuteHand")
	box(clk, Vector3(0.08, 0.015, 0.005), mat(Color(0.05, 0.05, 0.05)), Vector3(-0.04, 0, -0.03), Vector3.ZERO, "HourHand")
	# stropní lampa
	cyl(r, 0.25, 0.15, mat(Color(0.9, 0.8, 0.6), 0.3, 0, 1.2), Vector3(0, H - 0.2, 0.6), Vector3.ZERO, "CeilingLamp", 0.12)
	cyl(r, 0.01, 0.15, mat(Color(0.3, 0.3, 0.3)), Vector3(0, H - 0.06, 0.6), Vector3.ZERO, "LampChain")
	return r
func _init():
	seed(1997)
	var k = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(k, st); doc.write_to_filesystem(st, "out/mistnost_kancelar_vojtecha.glb")
	root.add_child(k)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.01, 0.03); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.5, 0.45); e.ambient_light_energy = 0.5; e.glow_enabled = true; e.glow_intensity = 0.25
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var l = OmniLight3D.new(); l.position = Vector3(0, 2.6, 0.6); l.omni_range = 8; l.light_energy = 1.3; l.light_color = Color(1, 0.85, 0.65); root.add_child(l)
	var l2 = OmniLight3D.new(); l2.position = Vector3(0.75, 1.15, 1.35); l2.omni_range = 2.5; l2.light_energy = 1.5; l2.light_color = Color(1, 0.85, 0.55); root.add_child(l2)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 70
	var shots = [[Vector3(-1.2, 1.7, -2.6), Vector3(0.4, 1.0, 2.2), "a"], [Vector3(0.0, 1.6, 0.4), Vector3(0.0, 1.8, 3.0), "b"], [Vector3(-3.0, 1.8, 2.6), Vector3(3.0, 1.0, -0.5), "c"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/kancelar_nahled_%s.png" % s[2])
	quit()
