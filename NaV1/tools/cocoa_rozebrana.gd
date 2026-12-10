extends SceneTree
## NaV5, 4. noc: současný model Cocoy rozebraný ve Skladišti – ruce, nohy, tělo, utržená hlava (hurt face)
## na pracovním stole a vedle ní řídicí čipy VoxieWorks.
## godot --path NaV1 -s tools/cocoa_rozebrana.gd → ../postavy/nav5/cocoa_rozebrana.glb
var OUT := ""

func m(c: String, rough := 0.7, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new()
	x.albedo_color = Color(c)
	x.roughness = rough
	x.metallic = metal
	if emit > 0:
		x.emission_enabled = true
		x.emission = Color(c)
		x.emission_energy_multiplier = emit
	return x
func sph(p: Node3D, r: float, pos: Vector3, mat: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var sm = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	mi.material_override = mat
	p.add_child(mi)
	return mi
func box(p: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	p.add_child(mi)
	return mi

## kopie Cocoy, ve které je vidět jen jedna část; umístí střed té části na `at`
func part(p: Node3D, mesh_name: String, at: Vector3, rot: Vector3, hurt := false, anchor := "") -> Node3D:
	var holder = Node3D.new()
	p.add_child(holder)
	var c: Node3D = load("res://models/cocoa.glb").instantiate()
	holder.add_child(c)
	var all := AABB()
	var first = true
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var bb = mi.global_transform * mi.get_aabb()
		all = bb if first else all.merge(bb)
		first = false
	c.scale = Vector3.ONE * 1.85 / all.size.y
	var center := Vector3.ZERO
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		if anchor != "" and mi.name == anchor:
			center = mi.global_transform * mi.get_aabb().get_center()
		if mi.name != mesh_name:
			mi.visible = false
			continue
		if anchor == "":
			center = mi.global_transform * mi.get_aabb().get_center()
		for si in mi.mesh.get_surface_count():
			var src0 = mi.get_active_material(si)
			if src0 is StandardMaterial3D:
				var worn: StandardMaterial3D = src0.duplicate()
				worn.albedo_texture = load("res://models/cocoa_0_torn.png")
				worn.roughness = 0.95
				worn.metallic = 0.0
				worn.emission_enabled = false
				mi.set_surface_override_material(si, worn)
		if hurt:
			for si in mi.mesh.get_surface_count():
				var src = mi.get_active_material(si)
				if src is StandardMaterial3D:
					var own: StandardMaterial3D = src.duplicate()
					own.albedo_texture = load("res://models/cocoa_hurt.png")
					own.emission_enabled = false
					mi.set_surface_override_material(si, own)
	holder.rotation = rot
	holder.position = at - holder.basis * center
	holder.set_meta("sk", c.find_children("*", "Skeleton3D", true, false)[0])
	return holder

## odstraní část (kost zmenšená na nulu) a z pahýlu nechá trčet kabely a kovovou kost
func rip_off(p: Node3D, holder: Node3D, bone: int) -> void:
	var sk: Skeleton3D = holder.get_meta("sk")
	var gp: Vector3 = sk.global_transform * sk.get_bone_global_pose(bone).origin
	sk.set_bone_pose_scale(bone, Vector3.ONE * 0.001)
	if holder.has_meta("stumps"):
		for sp in holder.get_meta("stumps"):
			stump(p, sp)
		holder.remove_meta("stumps")

func stump(p: Node3D, at: Vector3) -> void:
	sph(p, 0.045, at, m("#120806", 1.0))
	box(p, Vector3(0.025, 0.025, 0.12), at + Vector3(0, 0.03, 0), m("#8c8e96", 0.35, 0.9), Vector3(randf(), randf(), 0))
	for i in 6:
		box(p, Vector3(0.008, randf_range(0.1, 0.2), 0.008), at + Vector3(randf_range(-0.03, 0.03), 0.06, randf_range(-0.03, 0.03)), m(["#a01010", "#1a3a90", "#d0a020", "#111111", "#20a040"][i % 5], 0.4), Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)))

func hole(p: Node3D, at: Vector3, r: float) -> void:
	sph(p, r, at, m("#0c0605", 1.0), Vector3(1, 0.35, 1))
	sph(p, r * 0.6, at + Vector3(0, 0.01, 0), m("#3a3a40", 0.4, 0.8), Vector3(1, 0.3, 1))   # kov pod látkou
	for i in 3:
		box(p, Vector3(0.007, randf_range(0.06, 0.12), 0.007), at + Vector3(randf_range(-r, r) * 0.5, 0.03, randf_range(-r, r) * 0.5), m(["#a01010", "#1a3a90", "#d0a020"][i], 0.4), Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))

func torn_head(p: Node3D, at: Vector3, rot: Vector3) -> Node3D:
	var doc = GLTFDocument.new()
	var gs = GLTFState.new()
	doc.append_from_file(ProjectSettings.globalize_path("res://../NaV2/models/cocoa_torn_head.glb"), gs)
	var h: Node3D = doc.generate_scene(gs)
	var holder = Node3D.new()
	p.add_child(holder)
	holder.add_child(h)
	var all := AABB()
	var first = true
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var bb = mi.global_transform * mi.get_aabb()
		all = bb if first else all.merge(bb)
		first = false
	var sc = 0.6 / maxf(all.size.x, all.size.z)
	h.scale = Vector3.ONE * sc
	h.position = -Vector3(all.get_center().x, all.position.y, all.get_center().z) * sc
	holder.position = at
	holder.rotation = rot
	return holder

func damage(p: Node3D, c: Vector3, r: float) -> void:
	var rip = m("#140a08", 1.0)
	var steel = m("#8c8e96", 0.35, 0.9)
	for i in 2:
		box(p, Vector3(randf_range(0.05, 0.12), 0.02, randf_range(0.04, 0.1)), c + Vector3(randf_range(-r, r) * 0.5, 0.02, randf_range(-0.05, 0.05)), rip, Vector3(0, randf() * 3, 0))
	for i in 4:
		box(p, Vector3(0.01, randf_range(0.08, 0.18), 0.01), c + Vector3(randf_range(-r, r) * 0.5, 0.05, randf_range(-0.05, 0.05)), m(["#a01010", "#1a3a90", "#d0a020", "#111111"][i % 4], 0.4), Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)))
	for i in 0:
		var mi = box(p, Vector3(0.025, 0.025, randf_range(0.12, 0.2)), c + Vector3(randf_range(-r, r), 0.08, 0.15), steel, Vector3(0, randf_range(-0.5, 0.5), 0))

func chip(p: Node3D, pos: Vector3, ry: float) -> void:
	var g = Node3D.new()
	g.position = pos
	g.rotation.y = ry
	p.add_child(g)
	box(g, Vector3(0.16, 0.015, 0.11), Vector3.ZERO, m("#1f6a3a", 0.5))
	box(g, Vector3(0.07, 0.02, 0.07), Vector3(0, 0.015, 0), m("#111114", 0.3, 0.5))
	for i in 6:
		for s in [-1, 1]:
			box(g, Vector3(0.006, 0.01, 0.015), Vector3(-0.03 + i * 0.012, 0.01, 0.042 * s), m("#d8b040", 0.3, 0.9))
	box(g, Vector3(0.012, 0.012, 0.012), Vector3(0.06, 0.016, 0.035), m("#b040ff", 0.3, 0.0, 4.0))
	var l = Label3D.new()
	l.text = "VW"
	l.font_size = 24
	l.pixel_size = 0.0012
	l.modulate = Color("#d080ff")
	l.rotation.x = -PI / 2
	l.position = Vector3(0, 0.027, 0)
	g.add_child(l)

func build_in(W: Node3D) -> Node3D:
	seed(4)
	W.name = "CocoaRozebrana"
	var st = m("#5a5a62", 0.5, 0.6)
	# pracovní stůl
	box(W, Vector3(2.6, 0.06, 1.1), Vector3(0, 0.85, 0), st)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(W, Vector3(0.06, 0.85, 0.06), Vector3(1.25 * sx, 0.42, 0.5 * sz), st)
	box(W, Vector3(2.6, 0.04, 1.0), Vector3(0, 0.25, 0), st)
	# díly Cocoy na stole a pod ním
	# díly naležato podél stolu (hlava směrem k torn head), mírně od sebe
	var R = Vector3(-PI / 2, PI / 2, 0)
	var body = part(W, "Object_9", Vector3(-0.05, 1.16, 0.0), R, false, "Object_9")      # tělo
	var legs = part(W, "Object_13", Vector3(0.17, 1.16, 0.0), R, false, "Object_9")      # nohy – kousek od těla
	var arms = part(W, "Object_7", Vector3(-0.05, 1.16, 0.0), R, false, "Object_9")      # ruce
	arms.set_meta("stumps", [Vector3(-0.38, 1.24, 0.24), Vector3(-0.38, 1.12, -0.2)])
	rip_off(W, arms, 8)     # pravá ruka chybí
	rip_off(W, arms, 23)    # levé předloktí chybí
	legs.set_meta("stumps", [Vector3(0.45, 1.12, 0.12)])
	rip_off(W, legs, 4)     # pravé chodidlo chybí
	# díry v těle a nohách
	var bb := AABB()
	for mi in body.find_children("Object_9", "MeshInstance3D", true, false):
		bb = mi.global_transform * mi.get_aabb()
	var lb := AABB()
	for mi in legs.find_children("Object_13", "MeshInstance3D", true, false):
		lb = mi.global_transform * mi.get_aabb()
	var hps = [Vector3(-0.3, 1.43, 0.05), Vector3(-0.12, 1.36, 0.02), Vector3(0.0, 1.38, 0.15), Vector3(0.25, 1.3, 0.1), Vector3(0.32, 1.2, -0.02)]
	for hp in hps:
		hole(W, hp, 0.07)
	var head = torn_head(W, Vector3(-0.95, 0.88, 0.0), Vector3(0, 1.2, 0.0))   # torn head z NaV2
	# poškození zbytku těla: díry v látce, kabely, kovové kosti v kloubech
	damage(W, Vector3(-0.55, 1.3, 0.0), 0.08)   # krk
	damage(W, Vector3(0.35, 1.25, 0.0), 0.1)    # boky
	head.position.y += 0.0
	# vytržené kabely z krku a z trupu
	for i in 7:
		box(W, Vector3(0.012, randf_range(0.12, 0.3), 0.012), Vector3(-0.45 + randf_range(-0.05, 0.05), 1.05, -0.05 + randf_range(-0.05, 0.05)), m(["#a01010", "#1a3a90", "#d0a020", "#111111"][i % 4], 0.4), Vector3(randf_range(-1.4, -0.6), 0, randf_range(-0.6, 0.6)))
	# řídicí čipy vedle ní + krabička
	box(W, Vector3(0.5, 0.1, 0.35), Vector3(0.95, 0.93, -0.32), m("#202028", 0.4, 0.5))
	for i in 6:
		chip(W, Vector3(0.78 + (i % 3) * 0.17, 0.99, -0.4 + (i / 3) * 0.14), randf_range(-0.2, 0.2))
	for i in 3:
		chip(W, Vector3(0.3 + i * 0.2, 0.89, -0.38), randf_range(-0.6, 0.6))
	var lbl = Label3D.new()
	lbl.text = "ŘÍDICÍ ČIPY – DONÉST DO ANIMATRONIKŮ"
	lbl.font_size = 32
	lbl.pixel_size = 0.0025
	lbl.modulate = Color("#ffd080")
	lbl.position = Vector3(0.95, 1.15, -0.5)
	W.add_child(lbl)
	# lampa nad stolem
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.0, 0.2)
	lamp.light_color = Color("#ffe0b0")
	lamp.light_energy = 1.6
	lamp.omni_range = 5
	lamp.shadow_enabled = true
	W.add_child(lamp)
	return W

func _init() -> void:
	OUT = ProjectSettings.globalize_path("res://").path_join("../postavy/nav5").simplify_path()
	var W0 = Node3D.new()
	get_root().add_child(W0)
	var W = build_in(W0)
	var doc = GLTFDocument.new()
	var gs = GLTFState.new()
	doc.append_from_scene(W, gs)
	print("COC ", doc.write_to_filesystem(gs, OUT.path_join("cocoa_rozebrana.glb")))
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a0a10")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8080a0")
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	var we = WorldEnvironment.new()
	we.environment = env
	W.add_child(we)
	var fl = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(12, 12)
	fl.mesh = pm
	fl.material_override = m("#3e3e42", 0.95)
	W.add_child(fl)
	var cam = Camera3D.new()
	cam.fov = 45
	W.add_child(cam)
	cam.current = true
	for s in [["cocoa_rozebrana", Vector3(0.6, 3.0, 3.2), Vector3(0.0, 0.95, 0)], ["cocoa_rozebrana_cipy", Vector3(1.2, 1.6, 0.6), Vector3(0.9, 0.9, -0.3)]]:
		cam.look_at_from_position(s[1], s[2])
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png(OUT.path_join("nahledy/" + s[0] + ".png"))
	quit()
