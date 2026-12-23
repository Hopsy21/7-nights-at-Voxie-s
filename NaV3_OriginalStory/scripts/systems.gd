extends Node
## NaV3 – systémy noci: chůze po budově, úkoly (krabice, vytírání, exponáty, kanystr),
## energie, stíny (Shadow Voxie, Shadow D.), duše Vojtěcha v Broken Voxiem a požár 7. noci.

var game
var shadow_vox: Node3D
var shadow_d: Node3D
var flash: SpotLight3D
var task_nodes := []
var fire_root: Node3D
var fire_lights := []
var debris := []
var vox_node: Node3D
var vox_base := Vector3.ZERO
var hare_fire: CPUParticles3D
var canister: Node3D
var flash_blink := 0.0

const CHECKS := [["Burnt Voxie", Vector3(-0.3, 0, 0.4)], ["Hlava Cocoy", Vector3(6.9, 0, 3.6)], ["Kresba", Vector3(-1.6, 0, -12.9)], ["Automaty", Vector3(-10, 0, -5.4)], ["Stoly z pizzerie", Vector3(6.2, 0, -3.6)], ["Hollow Hare", Vector3(0, 0, -16.0)]]
const BOXES := [Vector3(-1.5, 0, -17), Vector3(1.4, 0, -16.4), Vector3(-1.6, 0, -18.4), Vector3(1.2, 0, -20.9)]
const STACK := Vector3(1.6, 0, -17.6)
const MUD := [Vector3(0.4, 0, -1), Vector3(-4.5, 0, 4), Vector3(-10, 0, 5), Vector3(-10.5, 0, -3.5), Vector3(6, 0, -3), Vector3(0.5, 0, -10.5)]
const BLOCKS := []   # pevné exponáty dodá budova (world.solids)

func _mat(c, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	return game._mat(c, rough, metal)
func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	return game._box(p, sz, pos, m)

func build() -> void:
	shadow_vox = load("res://models/shadow_voxie_nav3os.glb").instantiate()
	shadow_vox.name = "ShadowVoxie"
	game.add_child(shadow_vox)
	shadow_vox.visible = false
	shadow_d = Node3D.new()
	shadow_d.name = "ShadowD"
	shadow_d.add_child(load("res://models/shadow_D_nav3os.glb").instantiate())
	game.add_child(shadow_d)
	shadow_d.visible = false
	# baterka při chůzi
	flash = SpotLight3D.new()
	flash.light_color = Color("#fff4d8")
	flash.light_energy = 0
	flash.spot_range = 14
	flash.spot_angle = 28
	flash.shadow_enabled = false
	game.cam.add_child(flash)
	_collect_solids()
	vox_node = game.world.find_child("znicen_voxie", true, false)
	if vox_node:
		vox_base = vox_node.rotation
	# hořící zajíc
	hare_fire = _fire(Vector3(0.7, 1.4, 0.5), 70)
	hare_fire.position = Vector3(0, 1.3, 0)
	game.hare.add_child(hare_fire)
	hare_fire.emitting = false
	fire_root = Node3D.new()
	game.world.impact.connect(_impact)
	game.add_child(fire_root)

func _glow(c: String, e: float) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = e
	return m
func _shadowify(n: Node3D) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_override
		if m is StandardMaterial3D and m.emission_enabled:
			mi.material_override = _glow("#ffffff", 3.0)
		else:
			var b = StandardMaterial3D.new()
			b.albedo_color = Color("#050407")
			b.roughness = 1.0
			b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			b.albedo_color.a = 0.92
			mi.material_override = b

func _fire(ext: Vector3, n := 60) -> CPUParticles3D:
	var p = CPUParticles3D.new()
	p.amount = n
	p.lifetime = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = ext
	p.direction = Vector3.UP
	p.spread = 15
	p.gravity = Vector3(0, 2.5, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.3
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.6
	var q = QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _flame_tex()
	q.material = m
	p.mesh = q
	var g = Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.4, 1))
	g.add_point(0.4, Color(1, 0.4, 0.05, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.2, 0.05, 0.02, 0))
	p.color_ramp = g
	return p
var _ftex: Texture2D
func _flame_tex() -> Texture2D:
	if _ftex:
		return _ftex
	var t = GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var g = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	t.gradient = g
	_ftex = t
	return t

# ------------------------------------------------------------------ noc: příprava
func setup(n: int) -> void:
	for t in task_nodes:
		t.queue_free()
	task_nodes = []
	for d in debris:
		d.queue_free()
	debris = []
	for c in fire_root.get_children():
		c.queue_free()
	fire_lights = []
	hare_fire.emitting = false
	if canister:
		canister.queue_free()
		canister = null
	shadow_vox.visible = false
	shadow_d.visible = false
	var G = game.G
	G.task = {"kind": "", "items": [], "done": 0, "need": 0}
	match n:
		3:
			G.task.kind = "boxes"
			for p in BOXES:
				var b = Node3D.new()
				b.position = p
				game.add_child(b)
				var sz = Vector3(randf_range(0.5, 0.7), randf_range(0.4, 0.55), randf_range(0.5, 0.65))
				_box(b, sz, Vector3(0, sz.y / 2, 0), _mat("#8a6a40", 0.95))
				_box(b, Vector3(sz.x + 0.01, 0.04, 0.08), Vector3(0, sz.y - 0.01, 0), _mat("#c8b088", 0.9))
				b.rotation.y = randf() * 3
				task_nodes.append(b)
				G.task.items.append({"pos": p, "done": false, "node": b, "h": sz.y})
			G.task.need = BOXES.size()
		4:
			G.task.kind = "mop"
			for p in MUD:
				var m = MeshInstance3D.new()
				var c = CylinderMesh.new()
				c.top_radius = randf_range(0.5, 0.8)
				c.bottom_radius = c.top_radius
				c.height = 0.01
				m.mesh = c
				var mm = StandardMaterial3D.new()
				mm.albedo_color = Color("#2a1a0e")
				mm.roughness = 0.15
				mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.material_override = mm
				m.position = p + Vector3(0, 0.012, 0)
				m.scale = Vector3(1, 1, randf_range(0.6, 1.0))
				game.add_child(m)
				task_nodes.append(m)
				G.task.items.append({"pos": p, "done": false, "node": m, "k": 1.0})
			G.task.need = MUD.size()
		6:
			G.task.kind = "check"
			for c in CHECKS:
				G.task.items.append({"pos": c[1], "done": false, "name": c[0]})
			G.task.need = CHECKS.size()
		7:
			G.task.kind = "fire"
			G.task.need = 2

func task_label() -> String:
	var T = game.G.task
	match T.kind:
		"boxes": return "📦 Poskládej krabice v zákulisí (%d/%d)" % [T.done, T.need]
		"mop": return "🧹 Vytři bláto z podlahy (%d/%d)" % [T.done, T.need]
		"check": return "🔍 Zkontroluj exponáty (%d/%d)" % [T.done, T.need]
		"fire":
			if game.G.t < game.HOUR * 4:
				return "⏳ Ve 4:00 to skončí."
			if T.done == 0:
				return "⛽ Vezmi kanystr benzínu v zákulisí"
			if T.done == 1:
				return "🔥 Polij exponáty u Burnt Voxieho a zapal to"
			return "🔥 Přežij do 6:00"
	return ""
func task_done() -> bool:
	var T = game.G.task
	return T.kind == "" or T.done >= T.need

# ------------------------------------------------------------------ chůze
var solid := []
func _collect_solids() -> void:
	solid = BLOCKS + game.world.solids
func walkable(x: float, z: float, hare := false) -> bool:
	var G = game.G
	for b in solid:
		if x > b[0] and x < b[2] and z > b[1] and z < b[3]:
			return false
	if not hare and G.task.kind == "boxes":
		for it in G.task.items:
			var p: Vector3 = it.node.position
			if Vector2(x - p.x, z - p.z).length() < 0.45:
				return false
	var m = 0.25
	for id in game.MAP.rooms:
		var r = game.MAP.rooms[id]
		if x > r.x0 + m and x < r.x1 - m and z > r.z0 + m and z < r.z1 - m:
			return true
	for id in game.MAP.rooms:
		var r = game.MAP.rooms[id]
		for side in r.doors:
			var f = r.z0 if side == "n" else (r.z1 if side == "s" else (r.x0 if side == "w" else r.x1))
			for g in r.doors[side]:
				if id == "OFF" and side == "w" and G.door:
					continue
				if side == "n" or side == "s":
					if absf(z - f) < 0.5 and x > g[0] + 0.25 and x < g[1] - 0.25:
						return true
				elif absf(x - f) < 0.5 and z > g[0] + 0.25 and z < g[1] - 0.25:
					if id == "WC" and side == "e" and g[0] > 6.0 and G.door:
						continue
					return true
	for w in game.world.open_passages():     # zeď, kterou prolomil požár
		if absf(x - w[2].x) < 0.6 and absf(z - w[2].z) < 0.5:
			return true
	return false

func stand_up() -> void:
	var G = game.G
	if G.door:
		game.say("P", "Nejdřív musím otevřít dveře.")
		return
	G.roam = true
	G.mon = false
	G.rp = {"x": 0.0, "z": 9.2, "yaw": PI / 2 + 0.2, "pitch": 0.0, "bob": 0.0}
	game.audio.sfx("step", 0.4)
func sit_down() -> void:
	game.G.roam = false
	game.G.look = 0.0
	game.audio.sfx("step", 0.3)
func near_chair() -> bool:
	var p = game.G.rp
	return Vector2(p.x, p.z).distance_to(Vector2(0, 8.8)) < 1.4

func roam_tick(dt: float) -> void:
	var G = game.G
	var p = G.rp
	var mx = 0.0
	var mz = 0.0
	var joy = game.hud.joy
	if joy:
		mx = joy.dx
		mz = joy.dy
	var k = game.keys
	if k.get("w") or k.get("up"):
		mz -= 1
	if k.get("s") or k.get("down"):
		mz += 1
	if k.get("a"):
		mx -= 1
	if k.get("d"):
		mx += 1
	if k.get("left"):
		p.yaw += dt * 2
	if k.get("right"):
		p.yaw -= dt * 2
	var m = Vector2(mx, mz).length()
	if m > 0.05:
		var sp = 2.4 * dt * minf(1, m) / m * (0.7 if G.get("fire", false) else 1.0) * (0.75 + 0.25 * G.san / 100.0)
		var sn = sin(p.yaw)
		var cs = cos(p.yaw)
		var dx = (mx * cs + mz * sn) * sp
		var dz = (-mx * sn + mz * cs) * sp
		if walkable(p.x + dx, p.z):
			p.x += dx
		if walkable(p.x, p.z + dz):
			p.z += dz
		var pb = p.bob
		p.bob += dt * 8
		if floor(pb / PI) != floor(p.bob / PI):
			game.audio.sfx("step", 0.12)
	flash_blink = maxf(0, flash_blink - dt)
	flash.light_energy = 9.0 if flash_blink > 0 else 3.0
	# zajíc tě chytil
	var hp = game.hare.position
	if Vector2(hp.x, hp.z).distance_to(Vector2(p.x, p.z)) < 1.25 and absf(hp.y) < 0.5 and not game.G.hare.get("dead", false) and not game.DEV.god and game.G.hare.get("flee", 0.0) <= 0:
		game.jumpscare()

const OC := preload("res://scripts/oc.gd")
var oc: Dictionary
var oc_bob := 0.0
func roam_cam(dt: float) -> void:
	var p = game.G.rp
	if oc.is_empty():
		oc = OC.build(game.cam, game)
	var s: float = game.G.nausea
	game.cam.position = Vector3(p.x, 1.6 + sin(p.bob * 2) * 0.03, p.z)
	game.cam.rotation = Vector3(p.pitch + sin(game.t_now * 0.6) * 0.03 * s, p.yaw, sin(game.t_now * 0.7) * 0.08 * s * s)
	OC.tick(oc, game.cam.position, p.yaw, game.cam.position.y, p.bob, p.bob != oc_bob, true, true)
	oc_bob = p.bob
func oc_hide() -> void:
	if not oc.is_empty():
		OC.tick(oc, Vector3.ZERO, 0, 1.6, 0, false, false, false)

## co je v dosahu k akci
func target():
	var G = game.G
	var p = Vector3(G.rp.x, 0, G.rp.z)
	var T = G.task
	match T.kind:
		"boxes", "mop", "check":
			for it in T.items:
				if not it.done and p.distance_to(it.pos) < 1.5:
					return it
		"fire":
			if G.t >= game.HOUR * 4:
				if T.done == 0 and canister and p.distance_to(canister.position) < 1.5:
					return {"fire": 0}
				if T.done == 1 and p.distance_to(Vector3(-0.3, 0, 0.4)) < 1.6:
					return {"fire": 1}
	return null
func act_label() -> String:
	var t = target()
	if t == null:
		return ""
	if t.has("fire"):
		return "⛽ VZÍT KANYSTR" if t.fire == 0 else "🔥 POLÍT A ZAPÁLIT"
	match game.G.task.kind:
		"boxes": return "📦 ODNÉST KRABICI"
		"mop": return "🧹 VYTŘÍT"
		"check": return "🔍 ZKONTROLOVAT"
	return ""
func act() -> void:
	var G = game.G
	var t = target()
	if t == null:
		return
	var T = G.task
	if t.has("fire"):
		if t.fire == 0:
			canister.visible = false
			T.done = 1
			game.audio.sfx("pick", 0.8)
			game.say("P", "Mám ho.")
		else:
			T.done = 2
			start_fire()
		return
	t.done = true
	T.done += 1
	match T.kind:
		"boxes":
			var h = 0.0
			for it in T.items:
				if it.done and it != t:
					h += it.h
			var tw = game.create_tween()
			tw.tween_property(t.node, "position", STACK + Vector3(randf_range(-0.05, 0.05), h, randf_range(-0.05, 0.05)), 0.5)
			game.audio.sfx("clunk", 0.4)
		"mop":
			var tw = game.create_tween()
			tw.tween_property(t.node, "scale", Vector3(0.01, 1, 0.01), 1.2)
			game.audio.sfx("drain", 0.4)
		"check":
			game.audio.sfx("task", 0.5)
			if t.name == "Hollow Hare":
				game.say("P", "Zajíc. Zase se dívá jinam.")
	if T.done >= T.need:
		game.audio.sfx("fixed", 0.8)

# ------------------------------------------------------------------ energie
func power_tick(dt: float) -> void:
	var G = game.G
	if G.blackout:
		G.blackT += dt
		return
	var d = 0.05
	if G.door:
		d += 0.22
	if G.vent:
		d += 0.18
	if G.dl and not G.door:
		d += 0.12
	if G.vl and not G.vent:
		d += 0.1
	if G.mon:
		d += 0.06
	if G.get("fire", false):
		d *= 1.6
	G.pow = maxf(0, G.pow - d * dt)
	if G.pow <= 0:
		blackout()
func on_bang() -> void:
	var G = game.G
	G.bangs += 1
	if G.bangs % 3 == 0:
		G.pow = maxf(0, G.pow - 5.0)
		G.powFlash = 1.2
		game.audio.sfx("powerdown", 0.35)
func blackout() -> void:
	var G = game.G
	G.blackout = true
	G.blackT = 0.0
	G.door = false
	G.vent = false
	G.dl = false
	G.vl = false
	G.mon = false
	game.desk_lamp.visible = false
	game.screen_mat.emission_energy_multiplier = 0.0
	game.audio.sfx("powerdown", 1.0)
	if G.hare.node != "DOOR":
		game.hare_go("DOOR")

# ------------------------------------------------------------------ stíny
func shadows_tick(dt: float) -> void:
	var G = game.G
	var n: int = G.night
	var lv_v = game.CUST.sv if n == 8 else (0 if n < 3 else 4 + n * 2)
	var lv_d = game.CUST.sd if n == 8 else (0 if n < 5 else 3 + n * 2)
	for sh in G.shadows:
		sh.t -= dt
		var node: Node3D = shadow_vox if sh.who == "vox" else shadow_d
		var seen = false
		if sh.where == "office":
			seen = not G.mon and not G.roam and absf(G.look - sh.ang) < 0.45
		elif sh.where == "cam":
			seen = G.mon and G.app == "cam" and G.cam == sh.cam and G.staticT <= 0
		if seen:
			sh.seen += dt
			if sh.seen > 1.5:
				G.scareFace = {"who": sh.who, "t": 0.9}
				G.san = maxf(0, G.san - 25)
				game.audio.sfx("scare_v", 0.9)
				if sh.who == "vox":
					game.say("S", "Já nejsem Vojtěch.")
				sh.t = 0.0
		if sh.t <= 0:
			node.visible = false
	G.shadows = G.shadows.filter(func(s): return s.t > 0)
	for who in ["vox", "d"]:
		var lv = lv_v if who == "vox" else lv_d
		if lv <= 0 or G.kroupa or G.get("fire", false):
			continue
		var key = "sh_" + who
		G[key] = G.get(key, randf_range(30, 50)) - dt * (0.4 + lv / 10.0)
		if G[key] <= 0:
			G[key] = randf_range(45, 80)
			var busy = false
			for s in G.shadows:
				busy = busy or s.who == who
			if busy:
				continue
			var node: Node3D = shadow_vox if who == "vox" else shadow_d
			node.visible = true
			if randf() < 0.5 and not G.roam:
				var a = 0.55 if who == "d" else -0.6
				var pos = game.EYE + Vector3(-sin(a) * 2.6, -1.3, -cos(a) * 2.6)
				pos.z = clampf(pos.z, 6.45, 9.6)
				node.position = pos
				node.rotation.y = atan2(game.EYE.x - pos.x, game.EYE.z - pos.z)
				G.shadows.append({"who": who, "where": "office", "ang": a, "t": 7.0, "seen": 0.0})
			else:
				var cid = game.pick(["01", "02", "03", "05", "06", "07", "10", "11", "12"])
				var c = game.MAP.cams[cid]
				var cp = Vector3(c.pos[0], 0, c.pos[2])
				var lk = Vector3(c.look[0], 0, c.look[2])
				var pos = cp.lerp(lk, 0.45)
				node.position = pos
				node.rotation.y = atan2(cp.x - pos.x, cp.z - pos.z)
				G.shadows.append({"who": who, "where": "cam", "cam": cid, "t": 9.0, "seen": 0.0})
			game.audio.sfx("whisper", 0.35, randf_range(-1, 1))
	if G.scareFace:
		G.scareFace.t -= dt
		if G.scareFace.t <= 0:
			G.scareFace = null

# ------------------------------------------------------------------ Broken Voxie a duše Vojtěcha (jen 7. noc)
func vox_tick(dt: float) -> void:
	var G = game.G
	var V = G.vox
	var lv = game.CUST.vx if G.night == 8 else (8 if G.night == 7 else 0)
	if lv <= 0 or G.get("fire", false) or G.kroupa:
		return
	V.callT -= dt * (0.5 + lv / 10.0)
	if V.callT <= 0 and not V.called:
		V.callT = randf_range(45, 75)
		V.called = true
		V.twitch = 1.6
		game.say("V", game.pick(game.L.voxie))
		game.audio.sfx("servo", 0.5, -0.1)
		var H = G.hare
		if H.node not in ["DOOR", "VENTDOOR"]:
			game.hare_go("VOXIE")
	if V.twitch > 0 and vox_node:
		V.twitch -= dt
		vox_node.rotation = vox_base + Vector3(randf_range(-0.06, 0.06), randf_range(-0.15, 0.15), randf_range(-0.06, 0.06))
		if V.twitch <= 0:
			vox_node.rotation = vox_base
	var H = G.hare
	if H.node == "VOXIE" and H.path.is_empty() and V.called:
		V.beat = true
		if vox_watched():
			# když se díváš na CAM 04, zajíc nemlátí – jen zírá do kamery; po chvíli odejde
			V.watch += dt
			if V.watch > 7.0:
				V.watch = 0.0
				V.called = false
				V.beat = false
				game.hare_go(game.pick(["BACK", "ARCH", "PIZ"]))
			return
		V.hp -= dt * (5.0 + lv * 0.3)
		V.hitT -= dt
		if V.hitT <= 0:
			V.hitT = 0.55
			game.audio.sfx("clunk", 0.35, -0.1)
			if vox_node:
				vox_node.rotation = vox_base + Vector3(randf_range(-0.1, 0.1), 0, randf_range(-0.1, 0.1))
		if V.hp <= 0:
			G.dead_by = "voxie"
			game.S = "dead"
			game.scene_t = 0.0
			game.audio.sfx("scare", 0.8)
	else:
		if V.beat and H.node != "VOXIE":
			V.beat = false
			V.called = false

func vox_watched() -> bool:
	var G = game.G
	return G.mon and G.app == "cam" and G.cam == "04" and G.staticT <= 0

# ------------------------------------------------------------------ 7. noc: kanystr a požár
func fire_tick(dt: float) -> void:
	var G = game.G
	if G.task.kind != "fire":
		return
	if G.t >= game.HOUR * 4 and canister == null and G.task.done == 0:
		canister = Node3D.new()
		canister.position = Vector3(1.2, 0, -21.4)
		game.add_child(canister)
		_box(canister, Vector3(0.36, 0.48, 0.18), Vector3(0, 0.24, 0), _mat("#b01010", 0.5))
		_box(canister, Vector3(0.24, 0.06, 0.08), Vector3(0, 0.52, 0), _mat("#202020", 0.5))
		game.say("P", "Tady to někde musí být. Kanystr.")
	if not G.get("fire", false):
		return
	G.fireT += dt
	# budova hoří a rozpadá se sama (budova.gd), dopady trámů slyšíš a cítíš
	G.shake = maxf(0, G.get("shake", 0.0) - dt)
	# kouř ničí příčetnost, venku z kanceláře víc
	G.san -= dt * (1.2 if G.roam else 0.35)
	# hořící zajíc
	var H = G.hare
	if not H.get("dead", false):
		hare_fire.emitting = true
		if G.t > game.HOUR * 5.5:
			H.dead = true
			H.path = []
			game.say("H", "Hoří to! Ne! Ne!")
			var tw = game.create_tween()
			tw.tween_property(game.hare, "rotation:x", -PI / 2, 1.4).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(game.hare, "position:y", 0.3, 1.4)
			game.audio.sfx("powerdown", 0.6)
func restore_building() -> void:
	game.world.reset()
	game.restore_voxie()
func _impact(pos: Vector3, w: float) -> void:
	var c: Vector3 = game.cam.global_position
	var d = pos.distance_to(c)
	if d > 14 or game.G == null:
		return
	game.G.shake = maxf(game.G.get("shake", 0.0), w * 0.7 / (1.0 + d * 0.3))
	if w > 0.35 or randf() < 0.3:
		game.audio.sfx("clunk", clampf(w * 1.1 - d * 0.06, 0.05, 0.9), clampf((pos.x - c.x) / 6, -1, 1))
	# padající trám tě může zranit
	if game.G.get("roam", false) and w > 0.45 and d < 1.9 and not game.DEV.god:
		game.G.san = maxf(0, game.G.san - 14)
		game.audio.sfx("hurt", 0.8)

func start_fire() -> void:
	var G = game.G
	G.fire = true
	G.fireT = 0.0
	game.world.start_fire()
	game.audio.sfx("burnlong", 0.9)
	game.audio.sfx("whoosh", 0.8)
	game.say("P", "Shoř. Shoř i s ním.")
	game.env.ambient_light_color = Color("#5a2a14")

func tick(dt: float) -> void:
	var G = game.G
	power_tick(dt)
	shadows_tick(dt)
	vox_tick(dt)
	fire_tick(dt)
	G.powFlash = maxf(0, G.powFlash - dt)
