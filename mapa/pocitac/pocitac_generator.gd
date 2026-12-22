extends SceneTree
# Počítač 1997: béžový CRT monitor, desktop skříň s disketou a CD, klávesnice, myš; plocha "VOXIE OS 97"
const F = {"A":["010","101","111","101","101"],"B":["110","101","110","101","110"],"C":["111","100","100","100","111"],"D":["110","101","101","101","110"],"E":["111","100","110","100","111"],"F":["111","100","110","100","100"],"G":["111","100","101","101","111"],"H":["101","101","111","101","101"],"I":["111","010","010","010","111"],"K":["101","110","100","110","101"],"L":["100","100","100","100","111"],"M":["101","111","111","101","101"],"N":["101","111","111","111","101"],"O":["111","101","101","101","111"],"P":["111","101","111","100","100"],"R":["110","101","110","101","101"],"S":["111","100","111","001","111"],"T":["111","010","010","010","010"],"U":["101","101","101","101","111"],"V":["101","101","101","101","010"],"X":["101","101","010","101","101"],"Y":["101","101","010","010","010"],"Z":["111","001","010","100","111"],"Ě":["111","100","110","100","111"],"Ř":["110","101","110","101","101"],"0":["111","101","101","101","111"],"1":["010","110","010","010","111"],"2":["111","001","111","100","111"],"3":["111","001","111","001","111"],"4":["101","101","111","001","001"],"6":["111","100","111","101","111"],"7":["111","001","010","010","010"],"9":["111","101","111","001","111"],":":["000","010","000","010","000"],".":["000","000","000","000","010"],"'":["010","010","000","000","000"]," ":["000","000","000","000","000"],"W":["101","101","111","111","101"],"J":["001","001","001","101","111"],"Q":["111","101","101","111","001"],"5":["111","100","111","001","111"],"8":["111","101","111","101","111"],"%":["101","001","010","100","101"],"-":["000","000","111","000","000"]}
func txt(im, s, x, y, c, k=1):
	for i in s.length():
		var g = F.get(s[i], F[" "])
		for gy in 5:
			for gx in 3:
				if g[gy][gx] == "1": im.fill_rect(Rect2i(x + i*4*k + gx*k, y + gy*k, k, k), c)
func rect3d(im, r, up=true):
	im.fill_rect(r, Color(0.75,0.75,0.75))
	var hi = Color.WHITE if up else Color(0.3,0.3,0.3); var lo = Color(0.3,0.3,0.3) if up else Color.WHITE
	im.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x, 1), hi); im.fill_rect(Rect2i(r.position.x, r.position.y, 1, r.size.y), hi)
	im.fill_rect(Rect2i(r.position.x, r.end.y-1, r.size.x, 1), lo); im.fill_rect(Rect2i(r.end.x-1, r.position.y, 1, r.size.y), lo)
func desktop():
	var im = Image.create(320, 240, false, Image.FORMAT_RGBA8); im.fill(Color(0.0, 0.42, 0.45))
	# ikony vlevo
	var icons = [["CAMERAS", Color(0.2,0.2,0.2)], ["DOORS", Color(0.6,0.4,0.2)], ["LIGHTS", Color(1,0.9,0.3)], ["SERVER", Color(0.3,0.5,0.9)], ["TAPES", Color(0.9,0.9,0.85)], ["TRASH", Color(0.6,0.6,0.6)]]
	for i in icons.size():
		var y = 6 + i*34
		im.fill_rect(Rect2i(14, y, 18, 16), icons[i][1]); im.fill_rect(Rect2i(14, y, 18, 2), Color.WHITE)
		txt(im, icons[i][0], 23 - icons[i][0].length()*2, y + 19, Color.WHITE)
	# okno Kamery
	rect3d(im, Rect2i(70, 18, 236, 176))
	im.fill_rect(Rect2i(73, 21, 230, 12), Color(0.0, 0.0, 0.5))
	txt(im, "VOXIE CAM 97 - CAM 1A STAGE", 76, 24, Color.WHITE)
	for b in 3: rect3d(im, Rect2i(268 + b*11, 22, 10, 10))
	txt(im, "X", 291, 25, Color.BLACK)
	im.fill_rect(Rect2i(76, 36, 158, 118), Color(0.05,0.06,0.05))
	var r = RandomNumberGenerator.new(); r.seed = 3
	for i in 900: im.set_pixel(76 + r.randi()%158, 36 + r.randi()%118, Color(1,1,1) * r.randf_range(0.05, 0.3))
	im.fill_rect(Rect2i(110, 110, 90, 10), Color(0.25,0.12,0.3))  # pódium
	im.fill_rect(Rect2i(147, 78, 16, 32), Color(0.45,0.3,0.5)); im.fill_rect(Rect2i(150, 70, 10, 10), Color(0.5,0.35,0.55))
	im.set_pixel(152, 74, Color(0.2,1,0.3)); im.set_pixel(157, 74, Color(0.2,1,0.3))
	im.fill_rect(Rect2i(80, 40, 5, 5), Color(1,0,0)); txt(im, "REC", 88, 40, Color(1,0.2,0.2))
	txt(im, "06-14-97 00:12", 160, 145, Color.WHITE)
	# mapa kamer vpravo
	im.fill_rect(Rect2i(238, 36, 64, 118), Color(0.1,0.1,0.12))
	var cams = ["1A","1B","2","3","4","5","6","7","8","9"]
	for i in cams.size():
		var cx = 242 + (i%2)*30; var cy = 40 + (i/2)*22
		rect3d(im, Rect2i(cx, cy, 26, 18), i != 0)
		txt(im, cams[i], cx + 6, cy + 6, Color.BLACK if i else Color(0,0,0.6))
	# stavový řádek okna
	rect3d(im, Rect2i(76, 158, 226, 14), false); txt(im, "POWER 87%   USAGE 2   NIGHT 1", 80, 162, Color.BLACK)
	rect3d(im, Rect2i(76, 175, 70, 14)); txt(im, "DOOR L", 84, 179, Color.BLACK)
	rect3d(im, Rect2i(150, 175, 70, 14)); txt(im, "DOOR R", 158, 179, Color.BLACK)
	rect3d(im, Rect2i(224, 175, 78, 14)); txt(im, "RESTART", 238, 179, Color.BLACK)
	# hlavní lišta
	rect3d(im, Rect2i(0, 222, 320, 18))
	rect3d(im, Rect2i(2, 224, 44, 14)); im.fill_rect(Rect2i(5, 227, 8, 8), Color(0.85,0.2,0.65)); txt(im, "VOXIE", 16, 229, Color.BLACK)
	rect3d(im, Rect2i(50, 224, 90, 14), false); txt(im, "VOXIE CAM 97", 54, 229, Color.BLACK)
	rect3d(im, Rect2i(274, 224, 44, 14), false); txt(im, "00:12", 284, 229, Color.BLACK)
	for y in 240:
		if y % 2: for x in 320: im.set_pixel(x, y, im.get_pixel(x, y).darkened(0.18))
	return im
func mat(c, rough=0.6, unshaded_tex=null):
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough
	if unshaded_tex: m.albedo_texture = unshaded_tex; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m
func emis(c, e):
	var m = mat(c); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; return m
func box(p, s, m, pos, rot=Vector3.ZERO, n="Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func quad(p, s, m, pos, rot=Vector3.ZERO, n="Quad"):
	var mi = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = s; q.material = m; mi.mesh = q; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func build(tex):
	var r = Node3D.new(); r.name = "Pocitac97"
	var beige = mat(Color(0.84,0.81,0.72), 0.7); var beige2 = mat(Color(0.74,0.71,0.62), 0.7); var dark = mat(Color(0.1,0.1,0.1), 0.5)
	# desktop skříň
	box(r, Vector3(0.44, 0.13, 0.42), beige, Vector3(0, 0.065, 0), Vector3.ZERO, "Case")
	box(r, Vector3(0.15, 0.03, 0.005), beige2, Vector3(-0.12, 0.09, 0.211), Vector3.ZERO, "CDDrive")
	box(r, Vector3(0.1, 0.006, 0.006), dark, Vector3(0.08, 0.095, 0.211), Vector3.ZERO, "FloppySlot")
	box(r, Vector3(0.012, 0.012, 0.006), emis(Color(0.2,1,0.3), 3), Vector3(0.17, 0.04, 0.211), Vector3.ZERO, "PowerLed")
	box(r, Vector3(0.012, 0.012, 0.006), emis(Color(1,0.6,0.1), 2), Vector3(0.19, 0.04, 0.211), Vector3.ZERO, "HddLed")
	box(r, Vector3(0.03, 0.03, 0.008), beige2, Vector3(0.18, 0.08, 0.212), Vector3.ZERO, "PowerBtn")
	box(r, Vector3(0.1, 0.012, 0.003), emis(Color(0.85,0.2,0.65), 0.8), Vector3(-0.12, 0.035, 0.211), Vector3.ZERO, "Badge")
	# CRT monitor
	var mon = Node3D.new(); mon.name = "Monitor"; r.add_child(mon); mon.position = Vector3(0, 0.13, 0.0)
	box(mon, Vector3(0.22, 0.02, 0.2), beige2, Vector3(0, 0.01, 0), Vector3.ZERO, "Stand")
	box(mon, Vector3(0.4, 0.34, 0.06), beige, Vector3(0, 0.21, 0.13), Vector3.ZERO, "Front")
	box(mon, Vector3(0.34, 0.28, 0.3), beige2, Vector3(0, 0.205, -0.04), Vector3.ZERO, "Tube")
	box(mon, Vector3(0.22, 0.18, 0.08), beige2, Vector3(0, 0.2, -0.22), Vector3.ZERO, "TubeBack")
	box(mon, Vector3(0.33, 0.25, 0.01), mat(Color(0.05,0.05,0.05)), Vector3(0, 0.225, 0.162), Vector3.ZERO, "Bezel")
	quad(mon, Vector2(0.31, 0.232), mat(Color.WHITE, 0.1, tex), Vector3(0, 0.225, 0.168), Vector3.ZERO, "Screen")
	box(mon, Vector3(0.012, 0.012, 0.006), emis(Color(0.2,1,0.3), 3), Vector3(0.17, 0.065, 0.162), Vector3.ZERO, "MonLed")
	for i in 3: box(mon, Vector3(0.015, 0.008, 0.006), beige2, Vector3(0.08 + i*0.025, 0.065, 0.162), Vector3.ZERO, "Knob")
	# klávesnice + myš
	var kb = Node3D.new(); kb.name = "Keyboard"; r.add_child(kb); kb.position = Vector3(0, 0.0, 0.42); kb.rotation.x = 0.06
	box(kb, Vector3(0.46, 0.03, 0.17), beige, Vector3(0, 0.015, 0), Vector3.ZERO, "KbBase")
	for row in 5:
		for col in 15:
			box(kb, Vector3(0.022, 0.012, 0.022), beige2 if (row + col) % 7 else dark, Vector3(-0.2 + col*0.027 - 0.03, 0.035, -0.06 + row*0.028), Vector3.ZERO, "Key")
	box(kb, Vector3(0.15, 0.012, 0.022), beige2, Vector3(-0.06, 0.035, 0.08), Vector3.ZERO, "Space")
	box(r, Vector3(0.06, 0.03, 0.1), beige, Vector3(0.33, 0.015, 0.43), Vector3.ZERO, "Mouse")
	box(r, Vector3(0.002, 0.004, 0.04), dark, Vector3(0.33, 0.031, 0.405), Vector3.ZERO, "MouseSplit")
	return r
func _init():
	var im = desktop(); im.save_png("out/pocitac_obrazovka.png")
	var pc = build(ImageTexture.create_from_image(im))
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_scene(pc, st); doc.write_to_filesystem(st, "out/pocitac_1997.glb")
	root.add_child(pc)
	var desk = box(root, Vector3(1.4, 0.04, 0.9), mat(Color(0.35,0.22,0.12)), Vector3(0, -0.02, 0.15))
	var cam = Camera3D.new(); root.add_child(cam); cam.fov = 45; cam.look_at_from_position(Vector3(0.55, 0.55, 1.25), Vector3(0, 0.25, 0.1))
	var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.03,0.02,0.05); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5,0.45,0.6); e.ambient_light_energy = 0.5
	var we = WorldEnvironment.new(); we.environment = e; root.add_child(we)
	var sun = DirectionalLight3D.new(); root.add_child(sun); sun.rotation = Vector3(-0.8, 0.5, 0); sun.light_energy = 0.9
	for f in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("out/pocitac_nahled.png")
	quit()
