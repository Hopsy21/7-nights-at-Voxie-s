extends SceneTree
# Kompletní mapa Voxie's 1997: hlídací místnost + chodby + všechny místnosti spojené do jedné.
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
var cam_list = []
const M = "/home/user/7-nights-at-voxie-s/mapa/"
func vent_grate(r, n, pos, nrm):
	var g = Node3D.new(); g.name = n; r.add_child(g); g.position = pos; g.rotation.y = atan2(nrm.x, nrm.z)
	var gr = mat(Color(0.42, 0.43, 0.45), 0.4, 0.7); var dk = mat(Color(0.02, 0.02, 0.025), 0.9)
	box(g, Vector3(1.2, 0.85, 0.04), dk, Vector3(0, 0.75, 0.0), Vector3.ZERO, "VentHole")
	for sx in [-1, 1]: box(g, Vector3(0.07, 0.95, 0.08), gr, Vector3(sx * 0.62, 0.75, 0.03), Vector3.ZERO, "VentFrame")
	for sy in [-1, 1]: box(g, Vector3(1.31, 0.07, 0.08), gr, Vector3(0, 0.75 + sy * 0.46, 0.03), Vector3.ZERO, "VentFrame")
	for i in 9: box(g, Vector3(0.025, 0.85, 0.025), gr, Vector3(-0.52 + i * 0.13, 0.75, 0.05), Vector3.ZERO, "VentBar")
	box(g, Vector3(0.9, 0.06, 0.01), mat(Color(0.9, 0.75, 0.1), 0.5), Vector3(0, 1.26, 0.03), Vector3.ZERO, "VentStripe")

func room(p, path, pos, yaw, n):
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_file(M + path, st); var s = d.generate_scene(st)
	s.name = n; s.position = pos; s.rotation.y = yaw; p.add_child(s); return s
# zeď podél osy X (z konstantní) s otvory [a,b]
func wall_x(p, z, x0, x1, holes, H, m, n):
	var cuts = [x0]
	for h in holes: cuts += [h[0], h[1]]
	cuts.append(x1)
	for k in range(0, cuts.size(), 2):
		var a = cuts[k]; var b = cuts[k + 1]
		if k == 0: a -= 0.12
		if k + 2 >= cuts.size(): b += 0.12
		if b - a > 0.01: styled(p, Vector3(b - a, H, 0.2), Vector3((a + b) / 2, 0, z), m, n)
func wall_z(p, x, z0, z1, holes, H, m, n):
	var cuts = [z0]
	for h in holes: cuts += [h[0], h[1]]
	cuts.append(z1)
	for k in range(0, cuts.size(), 2):
		var a = cuts[k]; var b = cuts[k + 1]
		if k == 0: a -= 0.12
		if k + 2 >= cuts.size(): b += 0.12
		if b - a > 0.01: styled(p, Vector3(0.2, H, b - a), Vector3(x, 0, (a + b) / 2), m, n)
var WALL_LOW; var WALL_STRIPE; var WALL_UP
func styled(p, sz, base, m, n):
	if m != WALL_LOW:
		box(p, sz, m, base + Vector3(0, sz.y / 2, 0), Vector3.ZERO, n); return
	var g = Vector3(0.02, 0, 0.02)
	box(p, Vector3(sz.x, 1.1, sz.z), WALL_LOW, base + Vector3(0, 0.55, 0), Vector3.ZERO, n + "Low")
	box(p, Vector3(sz.x, 0.12, sz.z) + g, WALL_STRIPE, base + Vector3(0, 1.16, 0), Vector3.ZERO, n + "Stripe")
	box(p, Vector3(sz.x, sz.y - 1.22, sz.z), WALL_UP, base + Vector3(0, 1.22 + (sz.y - 1.22) / 2, 0), Vector3.ZERO, n + "Up")
func floor_tiles(p, x0, x1, z0, z1, n):
	var f = Node3D.new(); f.name = n; p.add_child(f)
	for ix in int(x1 - x0):
		for iz in int(z1 - z0):
			box(f, Vector3(1, 0.1, 1), mat(Color(0.1, 0.1, 0.12) if (ix + iz) % 2 == 0 else Color(0.9, 0.9, 0.88), 0.5), Vector3(x0 + 0.5 + ix, -0.05, z0 + 0.5 + iz), Vector3.ZERO, "Tile")
func security_office(p):
	var o = Node3D.new(); o.name = "SecurityOffice"; p.add_child(o)
	var X0 = -3.0; var X1 = 3.0; var Z0 = 16.0; var Z1 = 21.0; var H = 3.0
	var wl = mat(Color(0.32, 0.34, 0.4), 0.8); var trim = mat(Color(0.1, 0.75, 0.75), 0.5)
	box(o, Vector3(6, 0.1, 5), mat(Color(0.25, 0.27, 0.3), 0.7), Vector3(0, -0.05, 18.5), Vector3.ZERO, "OfficeFloor")
	box(o, Vector3(6, 0.1, 5), mat(Color(0.2, 0.2, 0.22), 0.9), Vector3(0, H + 0.05, 18.5), Vector3.ZERO, "OfficeCeiling")
	# místo okna ventilace (chodí jí jen Old Voxie), posunutá doprava mezi monitor a větrák
	var VX = 0.75
	wall_x(o, Z0, X0, X1, [[VX - 0.65, VX + 0.65]], H, wl, "OfficeWallN")
	box(o, Vector3(1.3, 0.35, 0.2), wl, Vector3(VX, 0.175, Z0), Vector3.ZERO, "VentBelow")
	box(o, Vector3(1.3, H - 1.3, 0.2), wl, Vector3(VX, 1.3 + (H - 1.3) / 2, Z0), Vector3.ZERO, "VentAbove")
	var vm = mat(Color(0.42, 0.43, 0.45), 0.4, 0.7); var vd = mat(Color(0.03, 0.03, 0.035), 0.9)
	for sx in [-1, 1]: box(o, Vector3(0.08, 1.07, 0.3), vm, Vector3(VX + sx * 0.62, 0.825, Z0 + 0.05), Vector3.ZERO, "VentFrame")
	box(o, Vector3(1.32, 0.08, 0.3), vm, Vector3(VX, 1.32, Z0 + 0.05), Vector3.ZERO, "VentFrameTop")
	box(o, Vector3(1.32, 0.08, 0.3), vm, Vector3(VX, 0.33, Z0 + 0.05), Vector3.ZERO, "VentFrameBottom")
	# šachta: tmavý výklenek za mřížkou + plechové potrubí na straně chodby (vede ke stropu)
	var VD = 0.5
	box(o, Vector3(1.3, 0.05, VD), vd, Vector3(VX, 0.33, Z0 - VD / 2), Vector3.ZERO, "VentDuctFloor")
	box(o, Vector3(1.3, 0.05, VD), vd, Vector3(VX, 1.32, Z0 - VD / 2), Vector3.ZERO, "VentDuctTop")
	for sx in [-1, 1]: box(o, Vector3(0.05, 1.0, VD), vd, Vector3(VX + sx * 0.65, 0.83, Z0 - VD / 2), Vector3.ZERO, "VentDuctSide")
	box(o, Vector3(1.3, 1.0, 0.05), vd, Vector3(VX, 0.83, Z0 - VD), Vector3.ZERO, "VentDuctEnd")
	var duct = wl
	box(o, Vector3(1.5, H - 0.25, 0.08), duct, Vector3(VX, 0.25 + (H - 0.25) / 2, Z0 - VD - 0.06), Vector3.ZERO, "VentDuctCasing")
	for sx in [-1, 1]: box(o, Vector3(0.08, H - 0.25, VD), duct, Vector3(VX + sx * 0.73, 0.25 + (H - 0.25) / 2, Z0 - 0.1 - VD / 2 + 0.05), Vector3.ZERO, "VentDuctCasingSide")
	# uzávěr ventilace (nahoře = otevřeno), lamely jako u vrat
	var vs = Node3D.new(); vs.name = "VentShut"; o.add_child(vs); vs.position = Vector3(VX, 1.0, Z0)
	box(vs, Vector3(1.2, 0.95, 0.04), mat(Color(0.36, 0.37, 0.39), 0.5, 0.6), Vector3(0, -0.2, 0), Vector3.ZERO, "VentShutMesh")
	for i in 7: box(vs, Vector3(1.2, 0.05, 0.07), mat(Color(0.5, 0.51, 0.53), 0.35, 0.7), Vector3(0, -0.62 + i * 0.13, 0), Vector3.ZERO, "VentShutRib")
	# mřížka ventilace (vždy) – tenké svislé tyčky
	for i in 9: box(o, Vector3(0.025, 0.95, 0.025), vm, Vector3(VX - 0.52 + i * 0.13, 0.825, Z0 + 0.1), Vector3.ZERO, "VentGrate")
	wall_x(o, Z1, X0, X1, [], H, wl, "OfficeWallS")
	for sx in [-1, 1]:
		var side = "L" if sx < 0 else "R"
		wall_z(o, sx * 3.0, Z0, Z1, [[17.7, 19.3]], H, wl, "OfficeWall" + side)
		box(o, Vector3(0.2, H - 2.3, 1.6), wl, Vector3(sx * 3.0, 2.3 + (H - 2.3) / 2, 18.5), Vector3.ZERO, "DoorTop" + side)
		# ocelová roleta dveří (nahoře = otevřeno), světlo do chodby, tlačítka
		var sh = Node3D.new(); sh.name = "Shut" + side; o.add_child(sh); sh.position = Vector3(sx * 2.92, 2.5, 18.5)
		box(sh, Vector3(0.08, 2.3, 1.6), mat(Color(0.36, 0.37, 0.39), 0.5, 0.6), Vector3(0, 1.15, 0), Vector3.ZERO, "ShutterMesh")
		# rolovací vrata jako v původní mapě: vodorovné lamely + žlutočerný výstražný pruh dole
		var rib = mat(Color(0.5, 0.51, 0.53), 0.35, 0.7); var rib_d = mat(Color(0.2, 0.2, 0.22), 0.6, 0.5)
		for i in 15:
			var y = 0.3 + i * 0.135
			box(sh, Vector3(0.12, 0.07, 1.6), rib, Vector3(0, y, 0), Vector3.ZERO, "ShutterRib")
			box(sh, Vector3(0.1, 0.02, 1.6), rib_d, Vector3(0, y + 0.055, 0), Vector3.ZERO, "ShutterGroove")
		box(sh, Vector3(0.14, 0.06, 1.62), mat(Color(0.12, 0.12, 0.13), 0.5, 0.6), Vector3(0, 0.03, 0), Vector3.ZERO, "ShutterEdge")
		# výstražný pruh: plochý pás s šikmými žlutočernými pruhy (textura)
		var hz = Image.create(128, 16, false, Image.FORMAT_RGB8)
		for xx in 128:
			for yy in 16:
				hz.set_pixel(xx, yy, Color(0.95, 0.75, 0.05) if ((xx + yy) / 8) % 2 == 0 else Color(0.06, 0.06, 0.06))
		var hm = mat(Color(1, 1, 1), 0.5, 0.0, 0.0, ImageTexture.create_from_image(hz))
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		hm.uv1_scale = Vector3(3, 1, 1)
		box(sh, Vector3(0.13, 0.2, 1.6), hm, Vector3(0, 0.14, 0), Vector3.ZERO, "ShutterHazard")
		var pan = Node3D.new(); pan.name = "Panel" + side; o.add_child(pan); pan.position = Vector3(sx * 2.88, 1.3, 17.3)
		box(pan, Vector3(0.05, 0.5, 0.22), mat(Color(0.2, 0.2, 0.22), 0.5), Vector3.ZERO, Vector3.ZERO, "Panel")
		box(pan, Vector3(0.06, 0.12, 0.12), mat(Color(0.9, 0.1, 0.1), 0.4, 0, 1.5), Vector3(0, 0.12, 0), Vector3.ZERO, "Pan" + side + "D")
		box(pan, Vector3(0.06, 0.12, 0.12), mat(Color(0.95, 0.95, 0.9), 0.4, 0, 1.5), Vector3(0, -0.12, 0), Vector3.ZERO, "Pan" + side + "L")
		box(o, Vector3(0.25, 0.08, 0.25), mat(Color(1, 0.95, 0.8), 0.3, 0, 2.0), Vector3(sx * 4.1, 2.85, 18.5), Vector3.ZERO, "HallLight" + side)
		box(o, Vector3(2.1, 0.012, 0.05), trim, Vector3(sx * 3.0, 1.15, 16.8), Vector3(0, PI / 2, 0), "Trim")
	# nábytek: stůl hlídače, počítač 1997, větrák, telefon je na stole
	var dk = room(o, "rekvizity/stul_hlidace.glb", Vector3(0, 0, 18.9), 0, "GuardDesk")
	for n in dk.find_children("*", "", true, false):  # bez zadní desky a skříněk: hráč vidí pod stůl
		if n.name.begins_with("Modesty") or n.name.begins_with("Pedestal") or n.name.begins_with("Drawer") or n.name.begins_with("Handle"): n.queue_free()
	var lamp = dk.find_child("Lamp", true, false)
	if lamp:  # stínidlo svítí na stůl, ne do očí
		lamp.rotation.y = PI + 0.5; lamp.position.z = 0.25
	var phone = dk.find_child("Phone", true, false)
	if phone:  # tlačítka k hráči, sluchátko položené ve vidlici
		phone.rotation.y = PI + 0.35; phone.position.z = -0.05
		var hs = phone.find_child("Handset", true, false)
		if hs: hs.position = Vector3(0, 0.085, 0.07); hs.scale = Vector3(1, 1.4, 1.6)
		for c in phone.find_children("Cord*", "", true, false): c.position.y = 0.02
	for sx in [-0.85, 0.85]:
		for sz in [-0.38, 0.38]: box(o, Vector3(0.05, 0.76, 0.05), mat(Color(0.32, 0.36, 0.34), 0.45, 0.6), Vector3(sx, 0.38, 18.9 + sz), Vector3.ZERO, "DeskLeg")
	var pc = room(o, "pocitac/pocitac_1997.glb", Vector3(-0.15, 0.78, 18.9), 0, "CRT")
	var fn = room(o, "rekvizity/vetrak_1997.glb", Vector3(0.65, 0.78, 18.75), -0.4, "Fan")
	# plakáty na zdech kanceláře
	for k in 3:
		quad(o, Vector2(1.0, 0.25), mat(Color.WHITE, 0.5, 0, 0, label_tex(["CELEBRATE!", "SAFETY FIRST", "NIGHT SHIFT"][k], [Color(0.9, 0.1, 0.4), Color(0.9, 0.7, 0.1), Color(0.2, 0.3, 0.7)][k], Color(1, 1, 1))), Vector3(-1.6 + k * 1.6, 2.1, Z1 - 0.11), Vector3(0, PI, 0), "OfficePoster")
	box(o, Vector3(1.2, 0.04, 0.15), mat(Color(1, 0.97, 0.9), 0.2, 0, 2.0), Vector3(0, H - 0.03, 18.5), Vector3.ZERO, "OfficeLamp")
	var eye = Node3D.new(); eye.name = "PlayerEye"; o.add_child(eye); eye.position = Vector3(0, 1.25, 18.0)
	return o
func build():
	var r = Node3D.new(); r.name = "VoxiesMap1997"
	# --- místnosti ---
	room(r, "hlavni_hala/mistnost_hlavni_hala.glb", Vector3(0, 0, 0), 0, "MainHall")            # x -9..9, z -10..10, vchod na jihu
	room(r, "toalety/mistnost_toalety.glb", Vector3(-14, 0, 5.5), PI, "Restrooms")             # vlevo
	room(r, "herna/mistnost_herna.glb", Vector3(20, 0, 5), PI, "Arcade")                       # vpravo
	room(r, "kancelar_vojtecha/mistnost_kancelar_vojtecha.glb", Vector3(-24, 0, 7), PI, "OwnerOffice")
	room(r, "parts_and_service/mistnost_parts_and_service.glb", Vector3(-14, 0, 17), 0, "PartsAndService")
	room(r, "kuchyne_jidelna/mistnost_kuchyne_jidelna.glb", Vector3(15, 0, 18), 0, "KitchenDining")
	security_office(r)
	# --- hlavní chodba (z 10..13) a dvě boční chodby k hlídací místnosti ---
	WALL_LOW = mat(Color(0.35, 0.15, 0.45), 0.7); WALL_STRIPE = mat(Color(0.1, 0.75, 0.75), 0.5); WALL_UP = mat(Color(0.93, 0.88, 0.75), 0.9)
	var cw = WALL_LOW; var cs = WALL_STRIPE; var H = 3.0
	floor_tiles(r, -28, 30, 10, 13, "CorridorFloor")
	box(r, Vector3(58, 0.1, 3), mat(Color(0.2, 0.18, 0.22), 0.9), Vector3(1, H + 0.05, 11.5), Vector3.ZERO, "CorridorCeiling")
	wall_x(r, 10.13, -28, 30, [[-24.7, -23.3], [-14.7, -13.3], [-1.2, 1.2], [19.3, 20.7]], H, cw, "CorridorWallN")
	wall_x(r, 12.87, -28, 30, [[-16.0, -12.0], [-5.2, -3.0], [3.0, 5.2], [14.3, 15.7]], H, cw, "CorridorWallS")
	box(r, Vector3(5.2, 0.7, 0.2), cw, Vector3(0, H + 0.35, 10.13), Vector3.ZERO, "HallGapCover")
	# rámy dveří
	var fr = mat(Color(0.15, 0.1, 0.2), 0.6)
	for d in [[-24.0, 10.13, 1.4], [-14.0, 10.13, 1.4], [0.0, 10.13, 2.4], [20.0, 10.13, 1.4], [-14.0, 12.87, 4.0], [15.0, 12.87, 1.4]]:
		for sx in [-1, 1]: box(r, Vector3(0.1, 2.4, 0.3), fr, Vector3(d[0] + sx * d[2] / 2, 1.2, d[1]), Vector3.ZERO, "DoorFrame")
		box(r, Vector3(d[2] + 0.2, 0.12, 0.3), fr, Vector3(d[0], 2.4, d[1]), Vector3.ZERO, "DoorFrameTop")
		box(r, Vector3(d[2], H - 2.46, 0.2), WALL_UP, Vector3(d[0], 2.46 + (H - 2.46) / 2, d[1]), Vector3.ZERO, "DoorHeaderC")
	# mezi Parts a kuchyní: stěna chodby se otvory k místnostem a bočním chodbám
	wall_z(r, -28.0, 10, 13, [], H, cw, "CorridorEndW"); wall_z(r, 30.0, 10, 13, [], H, cw, "CorridorEndE")
	for sx in [-1, 1]:
		var side = "West" if sx < 0 else "East"
		var x0 = 3.0 if sx > 0 else -5.2; var x1 = 5.2 if sx > 0 else -3.0
		floor_tiles(r, min(x0, x1) - 0.0 if sx < 0 else x0, (x1 if sx < 0 else x1), 13, 20, side + "HallFloor")
		box(r, Vector3(2.2, 0.1, 7), mat(Color(0.2, 0.18, 0.22), 0.9), Vector3(sx * 4.1, H + 0.05, 16.5), Vector3.ZERO, side + "HallCeiling")
		wall_z(r, sx * 5.2, 13, 20, [], H, cw, side + "HallOuter")
		wall_z(r, sx * 3.0, 13, 16, [], H, cw, side + "HallInner")
		wall_x(r, 20.0, -5.2 if sx < 0 else 3.0, -3.0 if sx < 0 else 5.2, [], H, cw, side + "HallEnd")
		quad(r, Vector2(1.4, 0.3), mat(Color.WHITE, 0.5, 0, 0, label_tex("SECURITY", Color(0.1, 0.1, 0.12), Color(1, 0.85, 0.2))), Vector3(sx * 4.1, 2.6, 13.12), Vector3.ZERO, side + "Sign")
	# --- ventilační systém: potrubí je mimo mapu, v každé místnosti jen mřížka ---
	for v in [["VentMainHall", Vector3(-8.85, 0, -4), Vector3(1, 0, 0)], ["VentRestrooms", Vector3(-17.8, 0, 5), Vector3(1, 0, 0)], ["VentArcade", Vector3(29.8, 0, 3), Vector3(-1, 0, 0)], ["VentOwnerOffice", Vector3(-24, 0, 4.2), Vector3(0, 0, 1)], ["VentParts", Vector3(-11, 0, 13.2), Vector3(0, 0, 1)], ["VentKitchen", Vector3(18, 0, 13.2), Vector3(0, 0, 1)]]:
		vent_grate(r, v[0], v[1], v[2])
	# --- bezpečnostní kamery (pro obraz na počítači) ---
	# [jméno, bod na zdi, normála zdi do místnosti, kam kamera míří]
	var cams = [
		["Cam1A_Stage", Vector3(7.5, 5.0, 9.85), Vector3(0, 0, -1), Vector3(0, 1, -7)],
		["Cam1B_Hall", Vector3(-8.85, 5.0, 6.0), Vector3(1, 0, 0), Vector3(0, 1, -6)],
		["Cam2_Restrooms", Vector3(-17.0, 2.6, 1.1), Vector3(0, 0, 1), Vector3(-14, 0, 8)],
		["Cam3_Arcade", Vector3(29.0, 3.0, 0.12), Vector3(0, 0, 1), Vector3(20, 0, 6)],
		["Cam4_Owner", Vector3(-27.0, 2.6, 4.1), Vector3(0, 0, 1), Vector3(-24, 0, 8.5)],
		["Cam5_Parts", Vector3(-19.88, 3.0, 14.5), Vector3(1, 0, 0), Vector3(-12, 0, 18.5)],
		["Cam6_Kitchen", Vector3(21.0, 3.0, 22.88), Vector3(0, 0, -1), Vector3(12, 0, 17)],
		["Cam7_Corridor", Vector3(-27.88, 2.6, 11.5), Vector3(1, 0, 0), Vector3(0, 0, 11.5)],
		["Cam8_WestHall", Vector3(-4.1, 2.6, 19.88), Vector3(0, 0, -1), Vector3(-4.1, 0, 12)],
		["Cam9_EastHall", Vector3(4.1, 2.6, 19.88), Vector3(0, 0, -1), Vector3(4.1, 0, 12)]]
	var cg = Node3D.new(); cg.name = "Cameras"; r.add_child(cg)
	for c in cams:
		var hold = Node3D.new(); hold.name = c[0]; cg.add_child(hold); hold.position = c[1]
		var cm = room(hold, "kamera/bezpecnostni_kamera.glb", Vector3.ZERO, atan2(c[2].x, c[2].z), "CameraModel")
		var head = cm.find_child("Pivot", true, false)
		var eye = c[1] + c[2] * 0.55 + Vector3(0, -0.2, 0)
		if head:  # hlava kamery se natočí tam, kam se dívá
			var dir = (c[3] - eye).normalized(); var loc = dir.rotated(Vector3.UP, -atan2(c[2].x, c[2].z))
			head.rotation = Vector3(-asin(clamp(loc.y, -1, 1)) * 0.0 + asin(-loc.y) * 0.0, atan2(loc.x, loc.z), 0)
		var v = Camera3D.new(); v.name = "View"; v.fov = 70; hold.add_child(v)
		v.position = eye - c[1]; v.look_at_from_position(eye - c[1], c[3] - c[1])
	cam_list = cams
	# --- body pro postavy ---
	var marks = [["RepairSpot_Cocoa", Vector3(-12.5, 0.45, 18.2)], ["WestDoorSpot", Vector3(-4.1, 0, 18.5)], ["EastDoorSpot", Vector3(4.1, 0, 18.5)], ["CorridorWest", Vector3(-10, 0, 11.5)], ["CorridorEast", Vector3(10, 0, 11.5)]]
	for m in marks:
		var k = Node3D.new(); k.name = m[0]; k.position = m[1]; r.add_child(k)
	return r
func _init():
	var p = build()
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(p, st); doc.write_to_filesystem(st, "out/mapa_voxies_1997.glb")
	var gw = Node3D.new(); gw.name = "VoxiesMap1997Game"; var gp = p.duplicate(); gw.add_child(gp); gp.position = Vector3(0, 0, -18.5)
	for v in gp.find_children("View", "Camera3D", true, false): v.free()
	var d2 = GLTFDocument.new(); var s2 = GLTFState.new(); d2.append_from_scene(gw, s2); d2.write_to_filesystem(s2, "out/mapa_voxies_1997_game.glb")
	root.add_child(p)
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.02, 0.02, 0.03); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.62); e.ambient_light_energy = 0.7
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun = DirectionalLight3D.new(); sun.rotation = Vector3(-1.2, 0.4, 0); root.add_child(sun)
	for lp in [Vector3(0, 2.7, 18.5), Vector3(-4.1, 2.6, 16), Vector3(4.1, 2.6, 16), Vector3(0, 2.6, 11.5), Vector3(-14, 2.6, 11.5), Vector3(14, 2.6, 11.5)]:
		var l = OmniLight3D.new(); l.position = lp; l.omni_range = 7; l.light_energy = 1.2; root.add_child(l)
	var cam = Camera3D.new(); root.add_child(cam)
	# pohled shora bez stropů
	for n in p.find_children("*Ceiling*", "", true, false): n.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 62; cam.look_at_from_position(Vector3(1, 60, 6), Vector3(1, 0, 6), Vector3(0, 0, -1))
	for f in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/mapa_shora.png")
	for n in p.find_children("*Ceiling*", "", true, false): n.visible = true
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 75
	for c in cam_list:
		var v = p.find_child(c[0], true, false).get_node("View"); v.current = true
		for f in 6: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/kamera_%s.png" % c[0])
	cam.current = true
	for s in [[Vector3(0, 1.25, 18.6), Vector3(0, 1.1, 14.0), "kancelar"], [Vector3(-14, 1.7, 11.5), Vector3(10, 1.0, 11.5), "chodba"], [Vector3(-4.1, 1.6, 19.5), Vector3(-4.1, 1.2, 11.0), "levachodba"]]:
		cam.look_at_from_position(s[0], s[1])
		for f in 8: await process_frame
		root.get_viewport().get_texture().get_image().save_png("out/mapa_%s.png" % s[2])
	quit()
