extends SceneTree
## 7NaV2 – zničená pizzerie: post-process mapy 1997.
var rng = RandomNumberGenerator.new()
var mcache = {}
func mat(c, r = 0.9, m = 0.0, e = 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r; x.metallic = m
	if e > 0: x.emission_enabled = true; x.emission = c; x.emission_energy_multiplier = e
	return x
func box(p, s, m, pos, rot = Vector3.ZERO, n = "Box"):
	var mi = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = s; b.material = m; mi.mesh = b; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func cyl(p, r, h, m, pos, rot = Vector3.ZERO, n = "Cyl", seg = 12):
	var mi = MeshInstance3D.new(); var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.radial_segments = seg; c.material = m; mi.mesh = c; mi.position = pos; mi.rotation = rot; mi.name = n; p.add_child(mi); return mi
func ruin_mat(o: Material) -> Material:
	if not (o is BaseMaterial3D): return o
	if mcache.has(o): return mcache[o]
	var n: StandardMaterial3D = o.duplicate()
	n.albedo_color = n.albedo_color * Color(0.5, 0.45, 0.4)
	n.roughness = 1.0; n.metallic *= 0.4
	if n.emission_enabled:
		n.emission_energy_multiplier *= 0.08 if rng.randf() < 0.8 else 0.4
	mcache[o] = n; return n
func wbox(mi: MeshInstance3D) -> AABB: return mi.global_transform * mi.get_aabb()

func _init():
	rng.seed = 1997
	var m: Node3D = load("res://models/mapa1997/mapa_voxies_1997_game.glb").instantiate(); root.add_child(m)
	await process_frame
	var all = m.find_children("*", "MeshInstance3D", true, false)
	var SH = Vector3(0, 0, -18.5)  # generator -> herní souřadnice
	# 1) zašpinit/ztmavit všechno, zhasnout světla
	for mi in all:
		for i in mi.mesh.get_surface_count():
			var o = mi.get_surface_override_material(i); if o == null: o = mi.mesh.surface_get_material(i)
			if o: mi.set_surface_override_material(i, ruin_mat(o))
	# 2) převrhnout/posunout menší předměty v místnostech
	var zones = {"Restrooms": 1.0, "Arcade": 0.85, "KitchenDining": 0.9, "MainHall": 0.6}
	for mi in all:
		var path = String(mi.get_path())
		var z = ""
		for k in zones: if k in path: z = k
		if z == "": continue
		var bb = wbox(mi); var sz = bb.size
		if max(sz.x, max(sz.y, sz.z)) > 2.8 or sz.y < 0.03: continue
		if rng.randf() > zones[z]: continue
		var g = mi.global_transform
		var fall = rng.randf() < 0.45
		var piv = bb.get_center() - Vector3(0, sz.y / 2, 0)
		var rot = Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.8, 0.8), rng.randf_range(-0.25, 0.25)))
		if fall: rot = Basis.from_euler(Vector3((PI / 2 - 0.1) * (1 if rng.randf() < .5 else -1), rng.randf_range(-1, 1), 0))
		var t = Transform3D(rot, Vector3.ZERO)
		var ng = Transform3D(Basis(), piv) * t * Transform3D(Basis(), -piv) * g
		if fall: ng.origin.y += sz.z / 2 - sz.y / 2 * 0.0
		ng.origin += Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		mi.global_transform = ng
	# 3) hlídací místnost: stůl natočený k levým dveřím, pravé dveře rozbité, levé zaseknuté
	var desk = m.find_child("GuardDesk", true, false)
	for n in ["GuardDesk", "CRT", "Fan"]:
		var d = m.find_child(n, true, false)
		if d: d.rotate_y(0.75); d.position.x -= 0.25
	var sr = m.find_child("ShutR", true, false)
	if sr: sr.position.y = 0.9; sr.rotation = Vector3(0.35, 0, 0.5)
	var sl = m.find_child("ShutL", true, false)
	if sl: sl.position.y = 2.35
	var R = Node3D.new(); R.name = "Ruins"; m.add_child(R)
	# 4) kabely ze stropu všude
	var wires = [mat(Color(0.5, 0.06, 0.04)), mat(Color(0.05, 0.05, 0.05)), mat(Color(0.6, 0.5, 0.08)), mat(Color(0.12, 0.2, 0.5)), mat(Color(0.3, 0.3, 0.3), 0.5, 0.8)]
	var areas = [[-9, 9, -10, 10], [-18, -10, 1, 10], [10, 30, 0, 10], [-28, 30, 10, 13], [8, 22, 13, 23], [-5.2, 5.2, 13, 20.5], [-18, -10, 13, 21]]
	for a in areas:
		var cnt = int((a[1] - a[0]) * (a[3] - a[2]) * 0.18) + 6
		for i in cnt:
			var len = rng.randf_range(0.3, 1.9)
			var p = Vector3(rng.randf_range(a[0], a[1]), 3.0 - len / 2, rng.randf_range(a[2], a[3])) + SH
			var c = cyl(R, rng.randf_range(0.01, 0.025), len, wires[rng.randi() % 5], p, Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)), "Cable", 5)
			if rng.randf() < 0.3: box(R, Vector3(0.05, 0.03, 0.05), wires[4], p - Vector3(0, len / 2, 0), Vector3.ZERO, "CableEnd")
	# 5) papíry, střepy, suť po zemi
	var papers = [mat(Color(0.75, 0.72, 0.62)), mat(Color(0.62, 0.58, 0.45)), mat(Color(0.8, 0.78, 0.74)), mat(Color(0.55, 0.45, 0.35))]
	var deb = [mat(Color(0.25, 0.22, 0.2)), mat(Color(0.35, 0.3, 0.28)), mat(Color(0.18, 0.12, 0.2))]
	for a in areas:
		var cnt = int((a[1] - a[0]) * (a[3] - a[2]) * 1.1) + 20
		for i in cnt:
			var p = Vector3(rng.randf_range(a[0], a[1]), 0.006 + rng.randf() * 0.01, rng.randf_range(a[2], a[3])) + SH
			box(R, Vector3(0.21, 0.002, 0.29), papers[rng.randi() % 4], p, Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08)), "Paper")
		for i in cnt / 3:
			var s = rng.randf_range(0.04, 0.3)
			box(R, Vector3(s, s * rng.randf_range(0.2, 0.7), s * rng.randf_range(0.5, 1.2)), deb[rng.randi() % 3], Vector3(rng.randf_range(a[0], a[1]), s * 0.15, rng.randf_range(a[2], a[3])) + SH, Vector3(rng.randf(), rng.randf() * TAU, rng.randf()), "Debris")
	# stropní panely spadlé
	for i in 26:
		var a = areas[rng.randi() % areas.size()]
		box(R, Vector3(0.6, 0.02, 0.6), mat(Color(0.45, 0.43, 0.4)), Vector3(rng.randf_range(a[0], a[1]), 0.15, rng.randf_range(a[2], a[3])) + SH, Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)), "CeilingTile")
	# 6) toalety: louže a díry ve zdech, rozbité kabinky
	var water = mat(Color(0.05, 0.07, 0.08), 0.05, 0.2)
	for i in 6: cyl(R, rng.randf_range(0.4, 1.0), 0.004, water, Vector3(rng.randf_range(-17, -11), 0.004, rng.randf_range(2, 9)) + SH, Vector3.ZERO, "Puddle", 18)
	var hole = mat(Color(0.01, 0.01, 0.01))
	for p in [Vector3(-17.85, 1.4, 3), Vector3(-17.85, 0.7, 7.5)]: box(R, Vector3(0.05, rng.randf_range(0.5, 1.1), rng.randf_range(0.6, 1.2)), hole, p + SH, Vector3(rng.randf_range(-.3, .3), 0, 0), "WallHole")
	# 7) pódium: propadlé prkna
	for i in 8:
		box(R, Vector3(rng.randf_range(0.6, 1.6), 0.05, 0.18), mat(Color(0.25, 0.14, 0.08)), Vector3(rng.randf_range(-4, 4), 0.5 + rng.randf() * 0.3, rng.randf_range(-9, -6)) + SH, Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)), "BrokenPlank")
	# 8) kanystr + zapalovač (detail) v kuchyni
	var K = Node3D.new(); K.name = "CanisterSpot"; R.add_child(K); K.position = Vector3(9.0, 0, 11.3) + SH
	var red = mat(Color(0.55, 0.05, 0.03), 0.45, 0.3); var blk = mat(Color(0.05, 0.05, 0.05), 0.6)
	var can = Node3D.new(); can.name = "Canister"; K.add_child(can); can.position = Vector3(0, 0.17, 0); can.rotation = Vector3(PI / 2, 0.6, 0)
	box(can, Vector3(0.34, 0.45, 0.16), red, Vector3.ZERO, Vector3.ZERO, "CanBody")
	for sx in [-1, 1]: box(can, Vector3(0.02, 0.38, 0.17), mat(Color(0.45, 0.04, 0.02), 0.5, 0.3), Vector3(sx * 0.06, 0, 0), Vector3.ZERO, "CanRib")
	box(can, Vector3(0.3, 0.02, 0.165), mat(Color(0.45, 0.04, 0.02), 0.5, 0.3), Vector3(0, 0.05, 0), Vector3(0, 0, 0.9), "CanX")
	box(can, Vector3(0.3, 0.02, 0.165), mat(Color(0.45, 0.04, 0.02), 0.5, 0.3), Vector3(0, 0.05, 0), Vector3(0, 0, -0.9), "CanX")
	box(can, Vector3(0.18, 0.035, 0.04), red, Vector3(-0.05, 0.27, 0), Vector3.ZERO, "Handle")
	for sx in [-1, 0, 1]: box(can, Vector3(0.03, 0.05, 0.04), red, Vector3(-0.05 + sx * 0.075, 0.245, 0), Vector3.ZERO, "HandleLeg")
	cyl(can, 0.035, 0.07, blk, Vector3(0.12, 0.255, 0), Vector3.ZERO, "Spout")
	cyl(can, 0.04, 0.025, mat(Color(0.7, 0.6, 0.1), 0.4, 0.6), Vector3(0.12, 0.295, 0), Vector3.ZERO, "Cap")
	cyl(K, 0.55, 0.003, mat(Color(0.12, 0.1, 0.03), 0.02, 0.3), Vector3(0.35, 0.003, 0.15), Vector3.ZERO, "FuelPuddle", 20)
	var lt = Node3D.new(); lt.name = "Lighter"; K.add_child(lt); lt.position = Vector3(0.55, 0.012, -0.25); lt.rotation = Vector3(0, 0.9, PI / 2)
	var chrome = mat(Color(0.75, 0.75, 0.78), 0.2, 1.0)
	box(lt, Vector3(0.022, 0.038, 0.012), chrome, Vector3.ZERO, Vector3.ZERO, "LighterCase")
	box(lt, Vector3(0.022, 0.016, 0.012), chrome, Vector3(0.016, 0.03, 0), Vector3(0, 0, -1.3), "LighterLid")
	box(lt, Vector3(0.016, 0.012, 0.01), mat(Color(0.5, 0.5, 0.52), 0.4, 1.0), Vector3(0, 0.025, 0), Vector3.ZERO, "Chimney")
	cyl(lt, 0.004, 0.008, mat(Color(0.3, 0.3, 0.3), 0.5, 0.9), Vector3(-0.006, 0.028, 0), Vector3(PI / 2, 0, 0), "Wheel", 8)
	# 8b) Old Voxie: zbyl jen endoskeleton (ulomené díly leží dál)
	var ovn = m.find_child("OldVoxie1979", true, false)
	if ovn:
		var d2 = GLTFDocument.new(); var s2 = GLTFState.new(); d2.append_from_file("/home/user/7-nights-at-voxie-s/NaV2_OriginalStory/models/old_voxie_endo.glb", s2)
		var en: Node3D = d2.generate_scene(s2); en.name = "OldVoxieEndo"; ovn.get_parent().add_child(en); en.global_transform = ovn.global_transform
		for c in ovn.get_children(): if not String(c.name).begins_with("Lost"): c.queue_free()
	# 8c) Hollow Bunny: bez plachty, stojí v jiné části dílny
	var cov = m.find_child("HollowBunnyCover", true, false); if cov: cov.queue_free()
	var hb = m.find_child("HollowBunnyHidden", true, false)
	if hb:
		var g = hb.global_transform; g.origin = Vector3(-16.9, 0, 19.6) + SH; g.basis = Basis(Vector3.UP, PI * 0.75) * Basis().scaled(g.basis.get_scale())
		hb.global_transform = g
	await process_frame
	# 9) uložit
	var doc = GLTFDocument.new(); var gs = GLTFState.new()
	doc.append_from_scene(m, gs)
	doc.write_to_filesystem(gs, "/tmp/claude-0/s/828822512574/ruin/mapa_7nav2_ruined.glb")
	# 10) náhledy – tma + baterka
	root.size = Vector2i(1280, 720)
	var e = WorldEnvironment.new(); e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.35, 0.33, 0.4); e.environment.ambient_light_energy = 0.12
	e.environment.fog_enabled = true; e.environment.fog_density = 0.03; e.environment.fog_light_color = Color(0.05, 0.04, 0.05)
	root.add_child(e)
	var cam = Camera3D.new(); cam.fov = 65; root.add_child(cam)
	var fl = SpotLight3D.new(); fl.spot_angle = 26; fl.spot_range = 22; fl.light_energy = 6; fl.light_color = Color(1, 0.93, 0.8); fl.shadow_enabled = true; cam.add_child(fl); fl.position = Vector3(0.15, -0.1, 0)
	var shots = [["toalety", Vector3(-11.5, 1.6, 9), Vector3(-15.5, 0.6, 3)], ["herna", Vector3(13, 1.7, 8), Vector3(24, 0.7, 2)], ["podium", Vector3(0, 1.7, 3), Vector3(0, 0.9, -8)], ["kuchyne", Vector3(10.5, 1.7, 15), Vector3(17, 0.4, 20)], ["kanystr", Vector3(15.5, 0.85, 15.3), Vector3(14.7, 0.08, 14.5)], ["kancelar", Vector3(0.6, 1.25, 18.4), Vector3(-3, 1.0, 18.6)], ["chodba", Vector3(-25, 1.6, 11.5), Vector3(28, 1.0, 11.5)], ["dilna", Vector3(-11, 1.7, 15), Vector3(-16.5, 0.8, 19.5)], ["dilna_endo", Vector3(-12, 1.5, 15.5), Vector3(-14, 0.5, 18.5)]]
	for s in shots:
		if s[0] == "kanystr":
			print("K ", K.global_position)
			cam.look_at_from_position(K.global_position + Vector3(0.9, 0.8, 0.9), K.global_position + Vector3(0.2, 0.05, 0))
		else: cam.look_at_from_position(s[1] + SH, s[2] + SH)
		for k in 6: await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/828822512574/ruin/%s.png" % s[0])
	quit()
