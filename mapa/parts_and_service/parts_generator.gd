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
const F = {"A":["010","101","111","101","101"],"B":["110","101","110","101","110"],"M":["101","111","111","101","101"],"F":["111","100","110","100","100"],"C":["111","100","100","100","111"],"D":["110","101","101","101","110"],"E":["111","100","110","100","111"],"G":["111","100","101","101","111"],"H":["101","101","111","101","101"],"I":["111","010","010","010","111"],"K":["101","110","100","110","101"],"L":["100","100","100","100","111"],"N":["101","111","111","111","101"],"O":["111","101","101","101","111"],"P":["111","101","111","100","100"],"R":["110","101","110","101","101"],"S":["111","100","111","001","111"],"T":["111","010","010","010","010"],"U":["101","101","101","101","111"],"V":["101","101","101","101","010"],"X":["101","101","010","101","101"],"Y":["101","101","010","010","010"],"W":["101","101","111","111","101"],"&":["010","101","010","101","011"],"!":["010","010","010","000","010"],"8":["111","101","111","101","111"],"4":["101","101","111","001","001"],"-":["000","000","111","000","000"]," ":["000","000","000","000","000"]}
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
func build():
	var r = Node3D.new(); r.name = "PartsAndService"
	var W = 12.0; var D = 8.0; var H = 3.4
	# betonová podlaha s olejovými skvrnami a žlutou bezpečnostní čárou
	box(r, Vector3(W, 0.1, D), mat(Color(0.36, 0.36, 0.38), 0.85), Vector3(0, -0.05, 0), Vector3.ZERO, "Floor")
	for i in 6: cyl(r, randf_range(0.12, 0.28), 0.004, mat(Color(0.18, 0.17, 0.16), 0.3), Vector3(randf_range(-5, 5), 0.002, randf_range(-3, 3)), Vector3.ZERO, "OilStain")
	box(r, Vector3(W - 1.0, 0.006, 0.1), mat(Color(1, 0.8, 0.05)), Vector3(0, 0.004, -D / 2 + 1.4), Vector3.ZERO, "SafetyLine")
	box(r, Vector3(W, 0.1, D), mat(Color(0.2, 0.2, 0.22), 0.9), Vector3(0, H + 0.05, 0), Vector3.ZERO, "Ceiling")
	# zdi: cihlový spodek (tmavě šedý blok), nahoře plech, vchod ze severu
	var blk = mat(Color(0.42, 0.42, 0.45), 0.9); var tin = mat(Color(0.55, 0.57, 0.55), 0.5, 0.5)
	var walls = [[Vector3(0, 0, D / 2), Vector3(W, 0, 0.2)], [Vector3(-W / 2, 0, 0), Vector3(0.2, 0, D)], [Vector3(W / 2, 0, 0), Vector3(0.2, 0, D)], [Vector3(-W / 4 - 1.0, 0, -D / 2), Vector3(W / 2 - 2.0, 0, 0.2)], [Vector3(W / 4 + 1.0, 0, -D / 2), Vector3(W / 2 - 2.0, 0, 0.2)]]
	for w in walls:
		var sz = Vector3(max(w[1].x, 0.2), 0, max(w[1].z, 0.2))
		box(r, Vector3(sz.x, 1.6, sz.z), blk, w[0] + Vector3(0, 0.8, 0), Vector3.ZERO, "WallBlock")
		box(r, Vector3(sz.x, H - 1.6, sz.z), tin, w[0] + Vector3(0, 1.6 + (H - 1.6) / 2, 0), Vector3.ZERO, "WallTin")
	box(r, Vector3(4.0, 0.9, 0.2), tin, Vector3(0, H - 0.45, -D / 2), Vector3.ZERO, "DoorHeader")
	box(r, Vector3(4.0, 0.12, 0.22), mat(Color.WHITE, 0.5, 0, 0, stripe_tex()), Vector3(0, H - 0.95, -D / 2), Vector3.ZERO, "DoorStripe")
	# nápis PARTS & SERVICE nad vchodem (zevnitř i zvenku)
	for sgn in [-1, 1]:
		quad(r, Vector2(2.6, 0.45), mat(Color.WHITE, 0.5, 0, 0, label_tex("PARTS & SERVICE", Color(0.1, 0.2, 0.5), Color(1, 1, 1))), Vector3(0, H - 0.45, -D / 2 + sgn * 0.11), Vector3(0, 0 if sgn > 0 else PI, 0), "PartsSign")
	# --- opravna: místo opravy Cocoy (zvedací plošina se značkou), pracovní stůl s nářadím, děrovaná deska ---
	var rp = Node3D.new(); rp.name = "RepairBay"; r.add_child(rp); rp.position = Vector3(1.5, 0, 0.8)
	box(rp, Vector3(2.4, 0.15, 2.0), mat(Color(0.25, 0.27, 0.3), 0.4, 0.7), Vector3(0, 0.075, 0), Vector3.ZERO, "Platform")
	box(rp, Vector3(2.5, 0.02, 2.1), mat(Color.WHITE, 0.5, 0, 0, stripe_tex()), Vector3(0, 0.005, 0), Vector3.ZERO, "PlatformStripe")
	box(rp, Vector3(1.0, 0.45, 0.6), mat(Color(0.3, 0.3, 0.32), 0.5, 0.6), Vector3(0, 0.37, 0.4), Vector3.ZERO, "RepairSeat")  # kde sedí rozbitá Cocoa
	cyl(rp, 0.05, 2.6, mat(Color(1, 0.8, 0.05), 0.4, 0.5), Vector3(-1.3, 1.3, 0.9), Vector3.ZERO, "CranePost")
	box(rp, Vector3(1.6, 0.1, 0.1), mat(Color(1, 0.8, 0.05), 0.4, 0.5), Vector3(-0.55, 2.55, 0.9), Vector3.ZERO, "CraneArm")
	for k in 8: box(rp, Vector3(0.03, 0.06, 0.02), mat(Color(0.5, 0.5, 0.5), 0.3, 0.9), Vector3(0.2, 2.45 - k * 0.07, 0.9), Vector3(0, 0, (k % 2) * 0.8), "ChainLink")
	box(rp, Vector3(0.12, 0.06, 0.12), mat(Color(0.5, 0.5, 0.5), 0.3, 0.9), Vector3(0.2, 1.88, 0.9), Vector3.ZERO, "Hook")
	quad(rp, Vector2(1.6, 0.28), mat(Color.WHITE, 0.5, 0, 0, label_tex("REPAIR BAY", Color(1, 0.8, 0.05), Color(0.05, 0.05, 0.05))), Vector3(0, 0.16, -1.01), Vector3(0, PI, 0), "BayLabel")
	# diagnostický vozík s monitorem a kabely
	var cart = Node3D.new(); cart.name = "DiagCart"; r.add_child(cart); cart.position = Vector3(3.4, 0, 0.3); cart.rotation.y = -0.5
	box(cart, Vector3(0.7, 0.05, 0.5), mat(Color(0.75, 0.15, 0.12), 0.4, 0.4), Vector3(0, 0.9, 0), Vector3.ZERO, "CartTop")
	box(cart, Vector3(0.7, 0.05, 0.5), mat(Color(0.75, 0.15, 0.12), 0.4, 0.4), Vector3(0, 0.35, 0), Vector3.ZERO, "CartShelf")
	for sx in [-0.32, 0.32]:
		for sz in [-0.22, 0.22]: cyl(cart, 0.015, 0.9, mat(Color(0.7, 0.7, 0.7), 0.3, 0.9), Vector3(sx, 0.45, sz), Vector3.ZERO, "CartLeg")
	box(cart, Vector3(0.36, 0.3, 0.32), mat(Color(0.82, 0.79, 0.7), 0.6), Vector3(0, 1.08, 0.02), Vector3.ZERO, "DiagMonitor")
	box(cart, Vector3(0.28, 0.2, 0.01), mat(Color(0.1, 0.9, 0.3), 0.3, 0, 1.6), Vector3(0, 1.1, 0.185), Vector3.ZERO, "DiagScreen")
	for k in 3: cyl(cart, 0.008, 1.2, mat([Color(0.9, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.9, 0.8, 0.1)][k], 0.5), Vector3(-0.3 - k * 0.05, 0.6, 0.2), Vector3(0.6, 0, 0.9), "Cable")
	# pracovní stůl + děrovaná deska s nářadím u východní zdi
	var wb = Node3D.new(); wb.name = "Workbench"; r.add_child(wb); wb.position = Vector3(W / 2 - 0.5, 0, 1.0); wb.rotation.y = -PI / 2
	box(wb, Vector3(3.0, 0.08, 0.8), mat(Color(0.5, 0.35, 0.2), 0.7), Vector3(0, 0.92, 0), Vector3.ZERO, "BenchTop")
	box(wb, Vector3(3.0, 0.05, 0.75), mat(Color(0.3, 0.32, 0.3), 0.5, 0.6), Vector3(0, 0.25, 0), Vector3.ZERO, "BenchShelf")
	for sx in [-1.4, 1.4]:
		for sz in [-0.33, 0.33]: box(wb, Vector3(0.06, 0.92, 0.06), mat(Color(0.3, 0.32, 0.3), 0.5, 0.6), Vector3(sx, 0.46, sz), Vector3.ZERO, "BenchLeg")
	box(wb, Vector3(3.0, 1.2, 0.03), mat(Color(0.75, 0.6, 0.4), 0.8), Vector3(0, 1.75, 0.42), Vector3.ZERO, "Pegboard")
	for k in 9:  # nářadí
		var x = -1.3 + k * 0.32
		if k % 3 == 0:
			box(wb, Vector3(0.04, 0.3, 0.02), mat(Color(0.6, 0.6, 0.62), 0.3, 0.9), Vector3(x, 1.75, 0.39), Vector3(0, 0, 0.2), "Wrench")
		elif k % 3 == 1:
			box(wb, Vector3(0.03, 0.12, 0.03), mat(Color(0.85, 0.1, 0.1), 0.4), Vector3(x, 1.85, 0.39), Vector3.ZERO, "ScrewdriverGrip")
			cyl(wb, 0.006, 0.14, mat(Color(0.7, 0.7, 0.72), 0.3, 0.9), Vector3(x, 1.72, 0.39), Vector3.ZERO, "ScrewdriverShaft")
		else:
			box(wb, Vector3(0.08, 0.2, 0.03), mat(Color(0.2, 0.3, 0.7), 0.4), Vector3(x, 1.7, 0.39), Vector3.ZERO, "Pliers")
	box(wb, Vector3(0.45, 0.25, 0.25), mat(Color(0.8, 0.12, 0.1), 0.4, 0.4), Vector3(-0.9, 1.085, -0.1), Vector3.ZERO, "Toolbox")
	box(wb, Vector3(0.3, 0.15, 0.3), mat(Color(0.25, 0.25, 0.28), 0.4, 0.6), Vector3(0.8, 1.035, 0.0), Vector3.ZERO, "Vise")
	box(wb, Vector3(0.3, 0.1, 0.2), mat(Color(0.95, 0.85, 0.2), 0.4), Vector3(0.2, 1.01, -0.15), Vector3.ZERO, "SolderStation")
	# náhradní díly animatroniků na stole: ruka Voxieho, ucho Cocoy, oko
	box(wb, Vector3(0.5, 0.12, 0.12), mat(Color(0.5, 0.36, 0.6), 0.5, 0.25), Vector3(-0.3, 1.02, 0.15), Vector3(0, 0.4, 0), "SpareVoxieArm")
	box(wb, Vector3(0.1, 0.4, 0.06), mat(Color(0.55, 0.32, 0.18), 0.6), Vector3(0.5, 1.0, 0.15), Vector3(0, 0, PI / 2 - 0.2), "SpareCocoaEar")
	sph(wb, 0.05, mat(Color(0.2, 1, 0.4), 0.3, 0, 2), Vector3(0.0, 1.0, -0.2), "SpareEye")
	# --- sklad: regály s bednami (VX84 je v jedné z nich), přikrytý prototyp Glitch, sekera na zdi ---
	for k in 3:
		var sh = Node3D.new(); sh.name = "Shelving"; r.add_child(sh); sh.position = Vector3(-W / 2 + 0.5, 0, -2.4 + k * 2.0); sh.rotation.y = PI / 2
		for lv in 4: box(sh, Vector3(1.8, 0.04, 0.6), mat(Color(0.3, 0.45, 0.75), 0.5, 0.6), Vector3(0, 0.1 + lv * 0.6, 0), Vector3.ZERO, "ShelfBoard")
		for sx in [-0.88, 0.88]:
			for sz in [-0.28, 0.28]: box(sh, Vector3(0.05, 2.0, 0.05), mat(Color(1, 0.55, 0.1), 0.5, 0.5), Vector3(sx, 1.0, sz), Vector3.ZERO, "Upright")
		for lv in 3:
			for b in 3:
				var bc = [Color(0.6, 0.45, 0.25), Color(0.55, 0.4, 0.22), Color(0.3, 0.5, 0.75)][(k + lv + b) % 3]
				box(sh, Vector3(0.5, 0.35, 0.45), mat(bc, 0.85), Vector3(-0.6 + b * 0.6, 0.3 + lv * 0.6, 0), Vector3(0, randf_range(-0.1, 0.1), 0), "StockBox")
				quad(sh, Vector2(0.3, 0.07), mat(Color.WHITE, 0.5, 0, 0, label_tex(["VX84", "SERVO", "FUR"][(lv + b) % 3], Color(1, 1, 1), Color(0.05, 0.05, 0.05))), Vector3(-0.6 + b * 0.6, 0.3 + lv * 0.6, 0.226), Vector3.ZERO, "BoxLabel")
	# bedny z noci 4 (malá, střední, otevřená) u dveří
	var bx = [["box_small", 0.4, Vector3(-1.2, 0, -2.9)], ["box_medium", 0.55, Vector3(-2.0, 0, -3.0)], ["box_open", 0.5, Vector3(-2.9, 0, -2.6)]]
	for b in bx: place_glb(r, "nove/%s.glb" % b[0], b[1], b[2], randf() * 0.5, "N4_" + b[0])
	# přikrytý prototyp Glitch v rohu
	var gl = Node3D.new(); gl.name = "GlitchPrototype"; r.add_child(gl); gl.position = Vector3(-4.6, 0, 3.0)
	cyl(gl, 0.5, 1.8, mat(Color(0.75, 0.72, 0.62), 0.95), Vector3(0, 0.9, 0), Vector3.ZERO, "Cloth", 0.32)
	sph(gl, 0.42, mat(Color(0.75, 0.72, 0.62), 0.95), Vector3(0, 1.95, 0), "ClothHead")
	for sx in [-1, 1]: cyl(gl, 0.1, 0.25, mat(Color(0.75, 0.72, 0.62), 0.95), Vector3(sx * 0.25, 2.35, 0), Vector3(0, 0, sx * 0.2), "ClothEar", 0.05)
	cyl(gl, 0.65, 0.05, mat(Color(0.75, 0.72, 0.62), 0.95), Vector3(0, 0.025, 0), Vector3.ZERO, "ClothHem")
	box(gl, Vector3(0.6, 0.3, 0.02), mat(Color.WHITE, 0.5, 0, 0, label_tex("DO NOT TOUCH", Color(0.9, 0.1, 0.1), Color(1, 1, 1))), Vector3(0, 1.1, -0.48), Vector3.ZERO, "Sign")
	# hasičská sekera ve skříňce na zdi (noc 7)
	var ax = Node3D.new(); ax.name = "AxeCabinet"; r.add_child(ax); ax.position = Vector3(-2.5, 1.4, D / 2 - 0.12); ax.rotation.y = PI
	box(ax, Vector3(0.6, 1.1, 0.12), mat(Color(0.85, 0.1, 0.1), 0.4, 0.3), Vector3(0, 0, 0), Vector3.ZERO, "Cabinet")
	box(ax, Vector3(0.5, 1.0, 0.01), mat(Color(0.7, 0.85, 0.95), 0.05, 0.3), Vector3(0, 0, -0.065), Vector3.ZERO, "Glass")
	quad(ax, Vector2(0.5, 0.1), mat(Color.WHITE, 0.5, 0, 0, label_tex("BREAK GLASS", Color(0.85, 0.1, 0.1), Color(1, 1, 1))), Vector3(0, 0.62, -0.07), Vector3(0, PI, 0), "AxeLabel")
	var axe = place_glb(ax, "nove/axe.glb", 0.85, Vector3(0, -0.45, -0.01), 0, "FireAxe"); axe.rotation = Vector3(0, PI / 2, 0.1)
	# sudy s olejem, kompresor
	for k in 3: cyl(r, 0.3, 0.9, mat([Color(0.15, 0.35, 0.6), Color(0.6, 0.15, 0.12), Color(0.2, 0.45, 0.2)][k], 0.5, 0.5), Vector3(W / 2 - 0.7 - k * 0.65, 0.45, -2.55), Vector3.ZERO, "OilDrum")
	# --- starý hnědý Voxie (původní oblek z roku 1993): rozpadlý, sedí opřený v rohu, nefunkční ---
	var d1 = GLTFDocument.new(); var s1 = GLTFState.new(); d1.append_from_file("out/old_voxie_1979.glb", s1)
	var ov = d1.generate_scene(s1); ov.name = "OldVoxie1979"; r.add_child(ov)
	ov.scale = Vector3.ONE * 1.45; ov.position = Vector3(W / 2 - 1.05, 0, 2.6); ov.rotation.y = 0.35
	# Voxieho stará čapka (cylindr) leží na zemi vedle něj
	var hat = Node3D.new(); hat.name = "OldVoxieHat"; r.add_child(hat); hat.position = Vector3(W / 2 - 2.0, 0, 2.2); hat.rotation = Vector3(0, 0.6, 0.12)
	cyl(hat, 0.28, 0.025, mat(Color(0.1, 0.08, 0.07), 0.9), Vector3(0, 0.0125, 0), Vector3.ZERO, "Brim")
	cyl(hat, 0.17, 0.32, mat(Color(0.12, 0.09, 0.08), 0.9), Vector3(0, 0.18, 0), Vector3.ZERO, "Crown")
	cyl(hat, 0.175, 0.06, mat(Color(0.5, 0.2, 0.32), 0.8), Vector3(0, 0.06, 0), Vector3.ZERO, "Band")
	# --- skrytá socha Hollow Bunny: kamenná, napůl přikrytá plachtou, schovaná za sudy ---
	var hb = place_glb(r, "nove/hollow_bunny.glb", 1.95, Vector3(3.55, 0, 3.4), -PI / 2, "HollowBunnyHidden")
	# přikrývka přes Hollow Bunny: plachta přes celé tělo podle jeho rozměrů, zespodu kouknou nohy
	var cv = Node3D.new(); cv.name = "HollowBunnyCover"; r.add_child(cv); cv.position = Vector3(3.55, 0, 3.4)
	var cloth = mat(Color(0.62, 0.6, 0.52), 0.97)
	var rx = 0.6; var rz = 0.5; var top = 2.05
	var body = cyl(cv, 1.0, top * 0.72, cloth, Vector3(0, top * 0.25 + top * 0.36, 0), Vector3.ZERO, "DrapeBody", 0.78)
	body.scale = Vector3(rx, 1, rz)
	var hd = sph(cv, 1.0, cloth, Vector3(0, top * 0.93, 0), "DrapeTop"); hd.scale = Vector3(rx * 0.85, top * 0.12, rz * 0.85)
	for sz in [-1, 1]: cyl(cv, 0.1, 0.45, cloth, Vector3(0, top * 1.0 + 0.15, sz * 0.18), Vector3(sz * 0.2, 0, 0), "DrapeEar", 0.05)
	for k in 10:
		var a2 = k * TAU / 10
		box(cv, Vector3(0.07, top * 0.3, 0.1), cloth, Vector3(cos(a2) * rx * 1.02, top * 0.38, sin(a2) * rz * 1.02), Vector3(0, -a2, 0.1), "DrapeFold")
	# sudy s olejem, kompresor
	for k in 3: cyl(r, 0.3, 0.9, mat([Color(0.15, 0.35, 0.6), Color(0.6, 0.15, 0.12), Color(0.2, 0.45, 0.2)][k], 0.5, 0.5), Vector3(W / 2 - 0.7 - k * 0.65, 0.45, -2.55), Vector3.ZERO, "OilDrum")
	# sudy s olejem, kompresor
	for k in 3: cyl(r, 0.3, 0.9, mat([Color(0.15, 0.35, 0.6), Color(0.6, 0.15, 0.12), Color(0.2, 0.45, 0.2)][k], 0.5, 0.5), Vector3(W / 2 - 0.7 - k * 0.65, 0.45, -2.55), Vector3.ZERO, "OilDrum")
	# staré automaty ze staré herny (remaster_world), uklizené sem
	var dw = GLTFDocument.new(); var sw = GLTFState.new(); dw.append_from_file("/home/user/7-nights-at-voxie-s/NaV1/models/remaster_world.glb", sw)
	var world = dw.generate_scene(sw)
	var spots = [[Vector3(-2.7, 0, 3.45), 0.0, 0.0], [Vector3(-1.7, 0, 3.4), 0.12, 0.0], [Vector3(-0.6, 0, 3.45), -0.08, 0.0], [Vector3(0.4, 0, 3.0), 0.3, -0.25]]
	for i in spots.size():
		var src = world.find_child("Arcade_Cabinet_Fixed" + ("" if i == 0 else str(i + 1)), true, false)
		var cab = src.duplicate(); var hold = Node3D.new(); hold.name = "OldArcade%d" % (i + 1); r.add_child(hold); hold.add_child(cab)
		var a = aabb_of(cab); cab.position = Vector3(-(a.position.x + a.size.x / 2), -a.position.y, -(a.position.z + a.size.z / 2))
		hold.position = spots[i][0]; hold.rotation = Vector3(spots[i][2], spots[i][1], 0)
		if spots[i][2] != 0.0: hold.position.y = 0.25
	world.free()
	# starý míčkový bazének (z původní herny) – položený nahoře na automatech, opřený o zeď
	var bp = Node3D.new(); bp.name = "OldBallPit"; r.add_child(bp); bp.position = Vector3(-1.7, 2.32, 3.25); bp.rotation = Vector3(-0.22, 0.05, 0.04)
	var pads = [mat(Color(0.75, 0.12, 0.12), 0.8), mat(Color(0.12, 0.3, 0.75), 0.8), mat(Color(0.9, 0.75, 0.1), 0.8), mat(Color(0.15, 0.6, 0.2), 0.8)]
	box(bp, Vector3(2.6, 0.05, 1.1), mat(Color(0.3, 0.32, 0.4), 0.9), Vector3(0, 0.0, 0), Vector3.ZERO, "PitFloor")
	box(bp, Vector3(2.6, 0.35, 0.14), pads[0], Vector3(0, 0.17, -0.55), Vector3.ZERO, "PitPad")
	box(bp, Vector3(2.6, 0.35, 0.14), pads[1], Vector3(0, 0.17, 0.55), Vector3.ZERO, "PitPad")
	box(bp, Vector3(0.14, 0.35, 1.1), pads[2], Vector3(-1.3, 0.17, 0), Vector3.ZERO, "PitPad")
	box(bp, Vector3(0.14, 0.35, 1.1), pads[3], Vector3(1.3, 0.17, 0), Vector3.ZERO, "PitPad")
	for k in 4: cyl(bp, 0.03, 0.5, mat(Color(0.8, 0.8, 0.8), 0.3, 0.8), Vector3([-1.3, 1.3, -1.3, 1.3][k], 0.45, [-0.55, -0.55, 0.55, 0.55][k]), Vector3.ZERO, "NetPole")
	box(bp, Vector3(2.6, 0.3, 0.01), mat(Color(0.1, 0.1, 0.1, 0.5), 0.9), Vector3(0, 0.55, -0.55), Vector3(0.15, 0, 0), "TornNet")
	var bcol = [Color(0.9, 0.1, 0.1), Color(0.1, 0.4, 0.9), Color(1, 0.85, 0.1), Color(0.1, 0.75, 0.3), Color(0.9, 0.4, 0.8), Color(1, 0.5, 0.1)]
	for k in 46:
		var bm = mat(bcol[k % 6] * Color(0.75, 0.75, 0.75), 0.5)
		sph(bp, 0.07, bm, Vector3(randf_range(-1.15, 1.15), 0.08 + randf() * 0.08, randf_range(-0.42, 0.42)), "Ball")
	for k in 6: sph(r, 0.07, mat(bcol[k] * Color(0.75, 0.75, 0.75), 0.5), Vector3(-2.6 + k * 0.45, 0.07, 2.7 + randf() * 0.4), "FallenBall")
	quad(r, Vector2(1.4, 0.28), mat(Color.WHITE, 0.5, 0, 0, label_tex("BALL PIT - CLOSED", Color(0.9, 0.1, 0.1), Color(1, 1, 1))), Vector3(-1.7, 3.05, 3.88), Vector3(0, PI, 0), "PitSign")
	place_glb(r, "nove/trezor.glb", 0.95, Vector3(1.9, 0, 3.4), PI, "PartsSafe")
	# zářivky
	for x in [-3.5, 0.0, 3.5]:
		for z in [-1.5, 1.8]:
			box(r, Vector3(1.3, 0.06, 0.25), mat(Color(0.7, 0.7, 0.7), 0.4, 0.5), Vector3(x, H - 0.03, z), Vector3.ZERO, "FluoHousing")
			box(r, Vector3(1.2, 0.03, 0.16), mat(Color(0.9, 1, 0.95), 0.2, 0, 2.0), Vector3(x, H - 0.07, z), Vector3.ZERO, "FluoTube")
	return r
func _init():
	seed(84)
	var p = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(p, st); doc.write_to_filesystem(st, "out/mistnost_parts_and_service.glb")
	root.add_child(p)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.02, 0.03); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.58, 0.6); e.ambient_light_energy = 0.55; e.glow_enabled = true; e.glow_intensity = 0.25
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	for x in [-3.5, 0.0, 3.5]:
		var l = OmniLight3D.new(); l.position = Vector3(x, 3.0, 0.2); l.omni_range = 6; l.light_energy = 1.1; l.light_color = Color(0.9, 1, 0.95); root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 72
	var shots = [[Vector3(-0.5, 1.8, -3.6), Vector3(2.0, 0.8, 1.5), "a"], [Vector3(3.5, 1.8, -2.5), Vector3(-3.5, 1.0, 1.5), "b"], [Vector3(0.5, 1.9, -0.5), Vector3(-1.7, 2.0, 3.4), "c"], [Vector3(1.6, 1.7, 0.6), Vector3(5.0, 0.8, 2.6), "d"], [Vector3(2.6, 2.0, -0.8), Vector3(5.2, 0.9, 3.0), "e"]]
	for s in shots:
		cam.look_at_from_position(s[0], s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/parts_nahled_%s.png" % s[2])
	quit()
