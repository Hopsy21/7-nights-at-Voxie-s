extends Node
const GS := preload("res://scripts/game.gd")
## Easter egg „Po zavíračce" (po konci 7. noci):
##  A) hraješ za Voxieho (uvnitř pan Vojtěch) – D. lije v kanceláři benzín, zkusíš ho zastavit → ERROR + BSOD
##  B) hraješ za Cocou (uvnitř Ema) – Voxie leží na zemi, za tebou stojí D. → utrhne hlavu → ERROR + BSOD
##  C) požár herny a to, jak tě D. podvedl

const Rig := preload("res://scripts/rig.gd")
var game
var day
var E = {}
var can: Node3D
var puddle: MeshInstance3D
var ghost: Node3D
var head_obj: Node3D
var ghost_mats := []

func setup() -> void:
	can = Node3D.new()
	var b = day._box(Vector3(0.22, 0.3, 0.12), Color("#c01818"))
	can.add_child(b)
	var sp = day._box(Vector3(0.04, 0.12, 0.04), Color("#222222"))
	sp.position = Vector3(0.08, 0.2, 0)
	sp.rotation.z = -0.6
	can.add_child(sp)
	can.visible = false
	game.add_child(can)
	puddle = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = Vector2(1, 1)
	puddle.mesh = pm
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.3, 0.12, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.6
	m.roughness = 0.05
	puddle.material_override = m
	puddle.visible = false
	game.add_child(puddle)
	# duch pana Vojtěcha u mrtvého Voxieho (část za Cocou)
	ghost = load("res://models/duch_vojtecha.glb").instantiate()
	ghost.visible = false
	game.add_child(ghost)
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var gm0 = mi.get_active_material(si)
			if gm0 is StandardMaterial3D:
				var own: StandardMaterial3D = gm0.duplicate()
				own.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mi.set_surface_override_material(si, own)
				ghost_mats.append([own, own.albedo_color.a])

func active() -> bool:
	return game.G != null and game.G.get("egg", "") != ""

# ---------------------------------------------------------------- start částí
func _base(part: String) -> void:
	game.audio.stop_menu_song()
	game.new_game(7)
	var G = game.G
	G.egg = part
	G.rep = null
	game.rep_apply_visuals()
	G.task = null
	G.sys = null
	G.call.on = false
	G.pzTimes = []
	G.vox.off = true
	G.coc.off = true
	G.coc.broken = false
	G.dinter = []
	G.out = false
	game.axe_mesh.visible = false
	for nm in day.npcs:
		day.npcs[nm].rig.root.visible = false
	day.clear_props()
	day._hold("")
	game.scene_ = "play"
	game.scene_t = 0.0
	game.audio.start_ambient()
	game.roam.on = false
	game.toggle_roam()
	game.roam.flash = true
	game.speech = null
	E = {"part": part, "t": 0.0, "ph": "walk", "phT": 0.0, "lines": [], "lt": 0.0, "fall": 0.0}
	puddle.visible = false
	can.visible = false

func start() -> void:
	game.st_set("voxies_egg", true)
	_base("voxie")
	var G = game.G
	game.roam.eye = 1.9
	game.roam.pos = GS.RM(Vector3(0, 1.6, -21.0))
	game.roam.yaw = PI
	game.COC.root.visible = true
	game.set_spot(game.COC, "m1A")
	day._place("D.", Vector3(2.4, 0, -1.6), -PI / 2)
	day.npcs["D."].pose = "pour"
	can.visible = true
	puddle.visible = true
	puddle.position = Vector3(1.4, 0.02, -1.4)
	puddle.scale = Vector3.ONE * 0.4
	game.hint("You are Mr. Vojtěch – inside Voxie. The office smells of gasoline… Go there through the west hall.")
	G.dinter = [{"id": "e_stop", "x": 2.0, "z": -1.2, "r": 2.6, "label": "✋ ZASTAVIT D."}]
	game.WORK["e_stop"] = {"need": 0, "x": 2.0, "z": -1.2, "label": "Stop D."}

func start_cocoa() -> void:
	_base("cocoa")
	game.roam.eye = 1.55
	game.roam.pos = GS.RM(Vector3(0, 1.6, -14.6))
	game.roam.yaw = 0.0
	game.VOX.root.visible = true
	game.hint("Now you are Ema – inside Cocoa. Voxie lies on the floor, not moving…")
	day._place("D.", GS.RM(Vector3(0.2, 0, -12.9)), PI)
	day.npcs["D."].rig.root.visible = false
	E.ph = "look"
	E.ghost = 0.0
	ghost.visible = false

# ---------------------------------------------------------------- akce
func on_inter(i: Dictionary) -> void:
	if i.id == "e_stop" and E.ph == "walk":
		game.G.dinter = []
		E.ph = "slam"
		E.phT = 0.0
		day.npcs["D."].pose = "grab"
		can.visible = false
		_say("D.", "Well, well, Mr. Vojtěch. You're not running away this time.")
		game.audio.sfx("sting")

func _say(who: String, text: String) -> void:
	var dur = clampf(text.length() * 0.065 + 1.6, 3.0, 9.0)
	game.speech = {"who": who, "text": text, "t": 0.0, "dur": dur, "col": Color("#9fd0ff") if who == "D." else Color("#ffc9a0"), "heard": true}
	game.audio.sfx("click")

func _say_ghost(text: String, dur := 3.2) -> void:
	game.speech = {"who": "Mr. Vojtěch's ghost", "text": text, "t": 0.0, "dur": dur, "col": Color("#9fd0ff"), "heard": true}
	game.audio.sfx("click")

func _bsod(kind: String) -> void:
	game.speech = null
	game.audio.stop_ambient()
	game.audio.sfx("sl_glitch")
	game.hud.bsod = {"kind": kind, "t": 0.0}
	game.scene_ = "bsod"
	game.scene_t = 0.0
	game.roam.eye = 1.6

func after_bsod(kind: String) -> void:
	if kind == "voxie":
		start_cocoa()
	else:
		_end_day()

func _end_day() -> void:
	game.G = null
	for nm in day.npcs:
		day.npcs[nm].rig.root.visible = false
	game.roam_reset()
	game.audio.sfx("powerdown")
	game.hud.news_secret = "egg"
	game.scene_ = "eggend"
	game.scene_t = 0.0

# ---------------------------------------------------------------- update
func update(dt: float) -> void:
	var G = game.G
	E.t += dt
	E.phT += dt
	G.t += dt
	G.power = 100.0
	if game.speech:
		game.speech.t += 0.0
	if E.part == "voxie":
		_upd_voxie(dt)
	else:
		_upd_cocoa(dt)
	if E.ph in ["walk", "look"]:
		game.roam_update(dt)
	day._npc_update(dt)

func _upd_voxie(dt: float) -> void:
	var D: Dictionary = day.npcs["D."]
	var dr: Node3D = D.rig.root
	if E.ph == "walk":
		# kanystr v ruce D., kaluž roste
		can.global_position = dr.global_position + dr.global_transform.basis.z * 0.45 + Vector3(0, 1.0, 0)
		can.rotation = Vector3(0, dr.rotation.y, 1.2 + sin(E.t * 2) * 0.1)
		puddle.scale = Vector3.ONE * minf(3.2, 0.4 + E.t * 0.05)
		var near = Vector2(game.roam.pos.x - 2.0, game.roam.pos.z + 1.2).length()
		if near < 9 and not E.get("said1", false):
			E.said1 = true
			_say("D.", "Mr. Vojtěch… still in that suit, huh? This place is done tomorrow. The insurance will pay.")
			game.say_later(6.0, func(): if E.ph == "walk": _say("D.", "And the new guard takes the blame. That nice kid who comes in during the day."))
	elif E.ph == "slam":
		# D. přiskočí, chytí tě a praští s tebou o zem
		var to = Vector3(game.roam.pos.x, 0, game.roam.pos.z) - dr.position
		if to.length() > 0.9:
			dr.position += to.normalized() * minf(to.length() - 0.9, dt * 4.5)
			dr.rotation.y = atan2(to.x, to.z)
		if E.phT > 1.6 and E.fall == 0.0:
			E.fall = 0.001
			game.audio.sfx("hit")
			game.audio.sfx("clank")
			game.glitch_flash(1.0)
			Input.vibrate_handheld(400)
		if E.fall > 0:
			E.fall = minf(1.0, E.fall + dt * 2.2)
		if E.phT > 3.4:
			_bsod("voxie")

func _upd_cocoa(dt: float) -> void:
	var D: Dictionary = day.npcs["D."]
	var dr: Node3D = D.rig.root
	if E.ph == "look":
		# duch pana Vojtěcha se zjeví u mrtvého Voxieho a varuje Emu
		if E.phT > 0.6 and not E.get("gsaid", false):
			E.gsaid = true
			ghost.visible = true
			game.audio.sfx("sl_glitch")
			_say_ghost("Watch out, Ema! D. is right behind you!")
		if E.phT > 2.2 and not E.get("gsaid2", false):
			E.gsaid2 = true
			game.say_later(1.6, func(): if E.ph == "look": _say_ghost("Turn around… and run.", 2.6))
		if ghost.visible:
			E.ghost = minf(1.0, E.ghost + dt * 1.5)
			var gp = Vector3(0.3, sin(E.t * 2.0) * 0.05 + 0.05, -17.9)
			ghost.position = gp
			var to_p = Vector3(game.roam.pos.x, 0, game.roam.pos.z) - gp
			ghost.rotation.y = atan2(to_p.x, to_p.z)
			var fl = E.ghost * (0.75 + 0.25 * sin(E.t * 17.0) * sin(E.t * 5.0))
			if dr.visible:
				fl *= maxf(0.0, 1.0 - E.get("gfade", 0.0))
				E.gfade = E.get("gfade", 0.0) + dt * 0.7
				if E.gfade >= 1.0:
					ghost.visible = false
			for gm in ghost_mats:
				gm[0].albedo_color.a = gm[1] * fl
		# hráč se otočí (nebo po chvíli) → za zády stojí D.
		var fwd = -game.roam_cam.global_transform.basis.z
		var to = (dr.global_position + Vector3(0, 1.5, 0)) - game.roam_cam.global_position
		if E.phT > 6.5 and not dr.visible:
			dr.visible = true
			D.pose = ""
		if dr.visible and (fwd.dot(to.normalized()) > 0.75 or E.phT > 18):
			E.ph = "talk"
			E.phT = 0.0
			E.lines = ["Ema. So this is where you were hiding. In that rabbit the whole time.", "You should have stayed quiet. Back then and today.", "Mr. Vojtěch can't help anyone anymore. And neither can you."]
			E.lt = 0.01
			game.audio.sfx("sting")
	elif E.ph == "talk":
		var to = Vector3(game.roam.pos.x, 0, game.roam.pos.z) - dr.position
		if to.length() > 0.85:
			dr.position += to.normalized() * minf(to.length() - 0.85, dt * 0.6)
		E.lt -= dt
		if E.lt <= 0:
			if E.lines.is_empty():
				E.ph = "rip"
				E.phT = 0.0
				D.pose = "grab"
				game.speech = null
			else:
				var l: String = E.lines.pop_front()
				_say("D.", l)
				E.lt = game.speech.dur
	elif E.ph == "rip":
		# D. trhá Cocoe hlavu – bolí to Emu (uvnitř) i Cocou; pohled z třetí osoby + glitch
		if E.phT > 0.6 and D.pose != "rip":
			D.pose = "rip"
			E.tp = true
			game.audio.sfx("zkrat")
			game.audio.sfx("hit")
			_show_head(game.COC)
			for m in game.coco_heads:
				m.albedo_texture = game.COCO_TEX.hurt
				m.emission_enabled = false
			Input.vibrate_handheld(600)
			game.say_later(0.01, func(): if E.ph == "rip": _say_pain("Ema", "AAAH! It hurts! Let me go!", Color("#ffb0d8"), 0.45))
			game.say_later(0.46, func(): if E.ph == "rip": _say_pain("Ema", "Ow! Ow! My head!", Color("#ffb0d8"), 0.45))
			game.say_later(0.91, func(): if E.ph == "rip": _say_pain("Cocoa", "Ema… I feel it too… it hurts…", Color("#ff9a7a"), 0.45))
			game.say_later(1.31, func(): if E.ph == "rip": _say_pain("Ema", "No, no, NO! Please, stop!", Color("#ffb0d8"), 0.45))
			game.say_later(1.71, func(): if E.ph == "rip": _say_pain("Ema", "Mom! Dad! Help!", Color("#ffb0d8"), 0.45))
			game.say_later(2.0599999999999996, func(): if E.ph == "rip": _say_pain("Cocoa", "Hold on… please, hold on…", Color("#ff9a7a"), 0.45))
			game.say_later(2.4099999999999997, func(): if E.ph == "rip": _say_pain("Ema", "I don't want to die! Let me go!", Color("#ffb0d8"), 0.45))
			game.say_later(2.76, func(): if E.ph == "rip": _say_pain("Ema", "AAAAAAAH!", Color("#ffb0d8"), 0.45))
		if E.get("tp", false):
			E.gl = E.get("gl", 0.0) - dt
			if E.gl <= 0:
				E.gl = randf_range(0.15, 0.4)
				game.glitch_flash(randf_range(0.3, 0.8))
				if randf() < 0.5:
					game.audio.sfx("sl_glitch", 0.5)
				game.spark_burst(_neck(), 8, 0.5)
			var pull = clampf((E.phT - 0.8) / 2.2, 0.0, 1.0)
			var off = Vector3(0, pull * 0.25 + randf_range(-0.02, 0.02) * pull, 0)
			var rot = Vector3(randf_range(-0.1, 0.1), randf_range(-0.15, 0.15), 0) * pull
			if E.phT > 3.0:
				if not E.get("popped", false):
					E.popped = true
					game.audio.sfx("hit")
					game.audio.sfx("zkrat")
					game.glitch_flash(1.0)
					game.spark_burst(_neck(), 50, 1.2)
					Input.vibrate_handheld(800)
					_spawn_head()
				var k = minf(1.0, (E.phT - 3.0) / 0.9)
				var dr2: Node3D = D.rig.root
				var away = (game.COC.root.global_position - dr2.global_position)
				away.y = 0
				away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
				head_obj.global_transform = E.head_xf
				head_obj.global_position = E.head_xf.origin + away * 1.3 * k + Vector3(0, sin(k * PI) * 0.9 - 0.95 * k * k, 0)
				head_obj.rotate_object_local(Vector3(1, 0, 0), 2.6 * k)
				head_obj.rotate_object_local(Vector3(0, 0, 1), 1.1 * k)
			else:
				_head_pose(off, rot)
		if E.phT > 4.6:
			_head_pose(Vector3.ZERO, Vector3.ZERO, true)
			if head_obj:
				head_obj.visible = false
			_show_head(game.COC)
			for m in game.coco_heads:
				m.albedo_texture = game.COCO_TEX.open
			E.tp = false
			_bsod("cocoa")

## utržená hlava: samostatná kopie hlavy Cocoy s bolestným výrazem
func _spawn_head() -> void:
	if head_obj == null:
		head_obj = Node3D.new()
		game.add_child(head_obj)
		var m: Node3D = load("res://models/cocoa.glb").instantiate()
		head_obj.add_child(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if mi.name != "Object_11":
				mi.visible = false
			else:
				for si in mi.mesh.get_surface_count():
					var src = mi.get_active_material(si)
					if src is StandardMaterial3D:
						var own: StandardMaterial3D = src.duplicate()
						own.albedo_texture = game.COCO_TEX.hurt
						own.metallic = 0.0
						own.roughness = 0.75
						mi.set_surface_override_material(si, own)
	var cm: Node3D = game.COC.model
	head_obj.get_child(0).transform = Transform3D(Basis().scaled(cm.scale), cm.position)
	E.head_xf = game.COC.root.global_transform
	head_obj.global_transform = E.head_xf
	head_obj.visible = true
	for mi in game.COC.model.find_children("Object_11", "MeshInstance3D", true, false):
		mi.visible = false

func _say_pain(who: String, text: String, col: Color, dur: float) -> void:
	game.speech = {"who": who, "text": text, "t": 0.0, "dur": dur, "col": col, "heard": true}

func _neck() -> Vector3:
	return game.COC.root.global_position + Vector3(0, 1.0, 0)

## posun/otočení kosti hlavy Cocoy (v prostoru kostry)
func _head_pose(off: Vector3, rot: Vector3, reset := false) -> void:
	var h = game.COC.joints.get("head")
	if h == null or h.has("n"):
		return
	var sk: Skeleton3D = h.sk
	if reset:
		sk.reset_bone_pose(h.i)
		return
	var sc: float = game.COC.model.scale.x
	var g: Transform3D = sk.get_bone_global_rest(h.i)
	var par = sk.get_bone_parent(h.i)
	var pg: Transform3D = sk.get_bone_global_pose(par) if par >= 0 else Transform3D()
	g.origin += off / sc
	g.basis = Basis.from_euler(rot) * g.basis
	var loc = pg.affine_inverse() * g
	sk.set_bone_pose_position(h.i, loc.origin)
	sk.set_bone_pose_rotation(h.i, loc.basis.get_rotation_quaternion())
	sk.set_bone_pose_scale(h.i, Vector3.ONE)

## tělo hráče (Voxie/Cocoa) a pohled kamery – volá game.render po nastavení kamer
func render_extra(t: float) -> void:
	if not active():
		return
	var R: Dictionary = game.roam
	var me: Rig = game.VOX if E.part == "voxie" else game.COC
	var moving: bool = R.joy != null or R.keys.values().has(true)
	if E.ph in ["walk", "look"]:
		# vlastní tělo pod kamerou: když se podíváš dolů, vidíš ho
		me.root.visible = true
		me.root.position = Vector3(R.pos.x, 0, R.pos.z) + Vector3(sin(R.yaw), 0, cos(R.yaw)) * (0.25 if E.part == "voxie" else 0.6)
		me.root.rotation = Vector3(0, R.yaw + PI, 0)
		me.C.look = 0.0
		me.pose(t, "walk" if moving else "idle", 0.0)
		_hide_head(me)
		if E.part == "cocoa":
			# Cocoa: hlava (s obřími ušima) je skrytá, při pohledu dolů je vidět límeček, ruce, nohy a chůze
			me.root.position = Vector3(R.pos.x, 0, R.pos.z) + Vector3(sin(R.yaw), 0, cos(R.yaw)) * 0.12
			for mi in me.model.find_children("Object_11", "MeshInstance3D", true, false):
				mi.visible = false
	if E.part == "cocoa":
		# Voxie leží mrtvý na zemi
		game.VOX.root.visible = true
		game.VOX.root.position = GS.RM(Vector3(0.3, 0.25, -17.2))
		game.VOX.root.rotation = Vector3(-PI / 2, 0.4, 0)
		game.VOX.pose(t, "broken", 0.0)
		for m in game.vox_eyes:
			m.albedo_color = Color("#111111")
		game.eye_light.light_energy = 0.0
	if E.fall > 0 or E.get("tp", false):
		var k = E.fall * E.fall * (3 - 2 * E.fall)
		var cam: Camera3D = game.roam_cam
		var base = Vector3(R.pos.x, R.get("eye", 1.6), R.pos.z)
		if E.part == "voxie":
			# pád na zem
			cam.position = base.lerp(Vector3(R.pos.x, 0.25, R.pos.z), k) + Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.08 * (1 - k)
			cam.rotation = Vector3(R.pitch + 0.9 * k, R.yaw, 1.3 * k)
		elif E.get("tp", false):
			# pohled z třetí osoby: Cocoa (s hlavou a bolestným výrazem) a D. za ní
			me.root.visible = true
			var side = Vector3(cos(R.yaw), 0, -sin(R.yaw))
			var fwd = Vector3(-sin(R.yaw), 0, -cos(R.yaw))
			var c = me.root.global_position + Vector3(0, 1.05, 0)
			cam.position = c - fwd * 2.2 + side * 1.1 + Vector3(0, 0.3, 0) + Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.04
			cam.look_at(c + Vector3(0, 0.1, 0))

func _hide_head(me: Rig) -> void:
	var h = me.joints.get("head")
	if h == null:
		return
	if h.has("n"):
		(h.n as Node3D).visible = false
	else:
		(h.sk as Skeleton3D).set_bone_pose_scale(h.i, Vector3.ONE * 0.001)

func _show_head(me: Rig) -> void:
	if me == game.COC:
		for mi in me.model.find_children("Object_11", "MeshInstance3D", true, false):
			mi.visible = true
	var h = me.joints.get("head")
	if h != null and h.has("n"):
		(h.n as Node3D).visible = true

func reset_bodies() -> void:
	if head_obj:
		head_obj.visible = false
	if ghost:
		ghost.visible = false
	_show_head(game.COC)
	var h = game.VOX.joints.get("head")
	if h != null and h.has("n"):
		(h.n as Node3D).visible = true
	game.VOX.root.rotation = Vector3.ZERO
	puddle.visible = false
	can.visible = false
