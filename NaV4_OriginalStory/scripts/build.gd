extends Node
## Po 7. noci: hrajeme za D. v dílně herny Voxie's, jaro 1997. Remaster: Cocou skutečně sestavíme.
##   1 FRAME   – přetahování dílů kostry (endoskeleton_cocoa.glb) z vozíků na stojan
##   2 BOLTS   – držet klíč na šroubu a pustit v zeleném poli
##   3 WIRES   – propojit kabely stejné barvy
##   4 SUIT    – nasadit srst: nohy, tělo, ruce, hlava
##   5 POWER   – držet ručičku v zeleném poli, dokud se nenabije
## Pak pan Vojtěch odejde, D. zůstane sám… a uvnitř Cocoy se probudí Ema (pohled jejíma očima).

var game
var root: Node3D
var set_: RefCounted
var mode := ""             # intro, frame, bolts, wires, suit, leave, power, alone, inside, dark, card
var mt := 0.0              # čas v režimu
var done := false
var from_extras := false
var hold := 0              # (šipky z HUD, tady se nepoužívají)
var ph := 0                # pro VHS efekty: 0 práce, 2 uvnitř Cocoy, 3 konec
var dman: Dictionary
var voj: Dictionary
var parts := []            # {n uzel, c střed v místních souřadnicích, k měřítko na vozíku, slot, done, ghost, name}
var held = null
var held_p := Vector3.ZERO
var bolts := []            # {p, v 0..1, ok, bad}
var bolt_i := -1
var wires := []            # {c barva, a index vlevo, b index vpravo, ok}
var wire_i := -1
var finger := Vector2.ZERO
var pressing := false
var volt := 0.0
var charge := 0.0
var volt_bad := 0.0
var struggles := 0
var kick := 0.0
var shake := 0.0
var hint := 0.0
var endo: Node3D
var shell := []
var ghost_m: StandardMaterial3D
var hand: Node3D
var wrench: Node3D
var spark: CPUParticles3D
var key_l: SpotLight3D
var fill_l: OmniLight3D
var back_l: OmniLight3D
var eye_l: OmniLight3D
var spark_l: OmniLight3D
var cocoa_eyes := []
var flick := 0.0
var old := {}
var said := {}
var walking := false

const O := Vector3(60, 0, 0)          # dílna stojí daleko od Emina pokoje
const K := 0.3                        # měřítko Cocoy
const Y0 := 0.945
const STEPS := ["frame", "bolts", "wires", "suit", "power"]
const TITLES := {"frame": "FRAME", "bolts": "BOLTS", "wires": "WIRING", "suit": "SUIT", "power": "POWER"}
const GOALS := {"frame": "Drag the metal parts onto the stand", "bolts": "Hold a bolt, let go in the green", "wires": "Connect the wires, colour to colour", "suit": "Dress her: legs, body, arms, head", "power": "Hold to give her power. Keep the needle in the green"}
const WC := ["#ff4a3a", "#ffd23a", "#4a9aff", "#50e070", "#ff8ad0"]
const WN := ["EYES", "EARS", "VOICE", "HANDS", "HEART"]
const LV := ["R", "Y", "B", "G", "P"]

func _mat(c: String, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	if emit > 0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = emit
	return m
func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi
## materiály dodaného modelu jsou průhledné (alpha blend) → uděláme je neprůhledné
static func solid_mats(c: Node3D) -> void:
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.get_active_material(i)
			if m is StandardMaterial3D:
				var d: StandardMaterial3D = m.duplicate()
				d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				d.alpha_scissor_threshold = 0.5
				d.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
				mi.set_surface_override_material(i, d)
## dodaný model je v T-póze: ruce spustit podél těla
static func pose_cocoa(c: Node3D) -> void:
	for s in c.find_children("*", "Skeleton3D", true, false):
		for nm in [["Bone.009_r", 1.25], ["Bone.009_l", -1.25]]:
			var b = s.find_bone(nm[0])
			if b < 0:
				for i in s.get_bone_count():
					if s.get_bone_name(i).replace(".", "_").begins_with(nm[0].replace(".", "_")):
						b = i
						break
			if b < 0:
				continue
			var gr = s.get_bone_global_rest(b)
			var pg = s.get_bone_global_rest(s.get_bone_parent(b))
			var ng = Basis(Vector3(0, 0, 1), nm[1]) * gr.basis
			var lb = pg.basis.inverse() * ng
			s.set_bone_pose_rotation(b, lb.get_rotation_quaternion())

# ------------------------------------------------------------------ příprava
func start(extras := false) -> void:
	from_extras = extras
	done = false
	said = {}
	held = null
	pressing = false
	struggles = 0
	kick = 0.0
	shake = 0.0
	flick = 0.0
	charge = 0.0
	volt = 0.0
	volt_bad = 0.0
	if root:
		root.queue_free()
	root = Node3D.new()
	root.position = O
	game.add_child(root)
	set_ = preload("res://scripts/dilna.gd").new()
	root.add_child(set_.build())
	var e: Environment = game.env
	if old.is_empty():
		old = {"fog": e.fog_density, "ac": e.ambient_light_color, "ae": e.ambient_light_energy, "fov": game.cam.fov}
	e.fog_density = 0.012
	e.ambient_light_color = Color("#8a86a8")
	key_l = SpotLight3D.new()
	key_l.light_color = Color("#ffe6bc")
	key_l.spot_range = 7
	key_l.spot_angle = 52
	key_l.spot_attenuation = 0.8
	key_l.shadow_enabled = true
	key_l.position = Vector3(0.3, 2.85, 1.5)
	key_l.rotation = Vector3(-1.05, 0.12, 0)
	root.add_child(key_l)
	fill_l = _omni("#8aa0e0", 6.5, Vector3(-2.4, 2.2, 1.9))
	back_l = _omni("#ffb060", 4.5, Vector3(-1.6, 2.5, -1.7))
	eye_l = _omni("#ffd890", 2.2, Vector3(0, 1.35, 0.75))
	spark_l = _omni("#9ad0ff", 3.0, Vector3(0, 1.0, 0.7))
	_lights(1.0)
	# --- kostra rozebraná na díly
	endo = load("res://models/endoskeleton_cocoa.glb").instantiate()
	endo.position = Vector3(0, Y0, 0)
	endo.scale = Vector3.ONE * K
	root.add_child(endo)
	ghost_m = StandardMaterial3D.new()
	ghost_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_m.albedo_color = Color(0.4, 0.9, 1.0, 0.2)
	parts = []
	var i := 0
	for q in [["body", "TORSO"], ["legUL", "LEG"], ["legUR", "LEG"], ["armUL", "ARM"], ["armUR", "ARM"], ["head", "HEAD"]]:
		var n: Node3D = endo.find_child(q[0], true, false)
		var gt: Transform3D = _rel(n, endo)
		n.get_parent().remove_child(n)
		endo.add_child(n)
		n.owner = null
		n.transform = gt
		parts.append(_part(n, "frame", q[1], [4, 0, 3, 1, 5, 2][i]))
		i += 1
	# --- obal: čtyři kopie modelu, z každé je vidět jen jeden díl
	shell = []
	i = 0
	for q in [["Legs", "LEGS", Vector3(0, -1.85, 0.4), 1.9], ["Body", "BODY", Vector3(0, -0.7, 0.2), 1.9], ["Arms", "ARMS", Vector3(0, -0.95, 0.4), 2.6], ["Head", "HEAD", Vector3(0, 0.75, -0.3), 4.4]]:
		var h = Node3D.new()
		h.name = "shell_" + q[0]
		root.add_child(h)
		h.position = Vector3(0, Y0, 0)
		h.scale = Vector3.ONE * K
		var m = load("res://models/cocoa_dw.glb").instantiate()
		h.add_child(m)
		pose_cocoa(m)
		solid_mats(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.visible = mi.name == q[0]
		var p = _part(h, "suit", q[1], [0, 4, 3, 5][i], q[2], q[3])
		shell.append(p)
		parts.append(p)
		i += 1
	# --- ruka D. s rukavicí a klíč
	hand = Node3D.new()
	root.add_child(hand)
	var skin = _mat("#e0b890", 0.7)
	var glove = _mat("#4a4038", 0.95)
	var sleeve = _mat("#5a6a8a", 0.9)
	_box(hand, Vector3(0.13, 0.16, 0.10), Vector3(0, -0.02, 0.05), glove)
	for f in 4:
		_box(hand, Vector3(0.028, 0.10, 0.035), Vector3(-0.05 + f * 0.033, 0.10, 0.03), glove, Vector3(-0.35, 0, 0))
	_box(hand, Vector3(0.03, 0.09, 0.035), Vector3(-0.085, 0.01, 0.04), glove, Vector3(0, 0, 0.5))
	_box(hand, Vector3(0.10, 0.06, 0.09), Vector3(0, -0.13, 0.07), skin)
	_box(hand, Vector3(0.15, 0.50, 0.14), Vector3(0, -0.40, 0.16), sleeve, Vector3(0.35, 0, 0))
	hand.visible = false
	wrench = Node3D.new()
	root.add_child(wrench)
	var steel = _mat("#b8bcc6", 0.3, 0.85)
	_box(wrench, Vector3(0.035, 0.30, 0.02), Vector3(0, -0.18, 0), steel)
	for s in [-1, 1]:
		_box(wrench, Vector3(0.03, 0.08, 0.022), Vector3(0.032 * s, 0.01, 0), steel)
	_box(wrench, Vector3(0.09, 0.035, 0.022), Vector3(0, -0.04, 0), steel)
	wrench.visible = false
	spark = CPUParticles3D.new()
	spark.amount = 26
	spark.lifetime = 0.55
	spark.one_shot = true
	spark.emitting = false
	spark.explosiveness = 0.95
	spark.direction = Vector3(0, 0.6, 1)
	spark.spread = 65
	spark.initial_velocity_min = 0.8
	spark.initial_velocity_max = 2.6
	spark.gravity = Vector3(0, -6, 0)
	var sm = BoxMesh.new()
	sm.size = Vector3.ONE * 0.016
	sm.material = _mat("#ffd070", 0.4, 0.0, 3.0)
	spark.mesh = sm
	root.add_child(spark)
	# světýlka v očích hotové Cocoy
	cocoa_eyes = []
	for s in [-1, 1]:
		var b = _box(root, Vector3(0.03, 0.03, 0.01), Vector3(0.20 * s, 1.44, 0.63), _mat("#fff0b0", 0.4, 0.0, 3.0))
		b.visible = false
		cocoa_eyes.append(b)
	# --- D. a pan Vojtěch
	var P = preload("res://scripts/people.gd")
	dman = P.modern("D_nav3os", "D.")
	root.add_child(dman.root)
	voj = P.modern("pan_vojtech_nav4os", "Vojtěch")
	root.add_child(voj.root)
	_place(voj, Vector3(-0.95, 0, -1.15), 0.55)
	_place(dman, Vector3(1.0, 0, 0.75), -2.2)
	# šrouby a kabely
	bolts = []
	for p in [Vector3(0, 0.20, 0.45), Vector3(-0.62, 0.0, 0.25), Vector3(0.62, 0.0, 0.25), Vector3(0, -0.45, 0.55), Vector3(-0.42, -1.25, 0.25), Vector3(0.42, -1.25, 0.25)]:
		bolts.append({"p": Vector3(0, Y0, 0) + p * K, "v": 0.0, "ok": false, "bad": 0.0})
	var ord = [0, 1, 2, 3, 4]
	seed(int(Time.get_ticks_usec()))
	ord.shuffle()
	if ord == [0, 1, 2, 3, 4]:
		ord = [2, 0, 4, 1, 3]
	wires = []
	for w in 5:
		wires.append({"b": ord[w], "ok": false})
	game.Q.clear()
	game.line = null
	_go("intro")

func _omni(c: String, r: float, p: Vector3) -> OmniLight3D:
	var l = OmniLight3D.new()
	l.light_color = Color(c)
	l.omni_range = r
	l.position = p
	l.light_energy = 0
	root.add_child(l)
	return l
func _lights(k: float) -> void:
	key_l.light_energy = 6.5 * k
	fill_l.light_energy = 1.5 * (0.25 + 0.75 * k)
	back_l.light_energy = 1.6 * k
	game.env.ambient_light_energy = 0.15 + 0.40 * k
	set_.tube_m.emission_energy_multiplier = 2.4 * k
func _rel(n: Node3D, to: Node3D) -> Transform3D:
	var t = n.transform
	var p = n.get_parent()
	while p != null and p != to:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t
func _place(N: Dictionary, p: Vector3, yaw: float) -> void:
	N.root.position = p
	N.root.rotation.y = yaw
func _slot(i: int) -> Vector3:
	return Vector3(-1.55 if i < 3 else 1.55, [0.64, 1.22, 1.82][i % 3], 0.18)
func _part(n: Node3D, grp: String, nm: String, slot: int, c = null, ext := 0.0) -> Dictionary:
	if c == null:
		var bb = AABB()
		var first = true
		for mi in n.find_children("*", "MeshInstance3D", true, false) + [n]:
			if mi is MeshInstance3D:
				var a: AABB = (Transform3D.IDENTITY if mi == n else _rel(mi, n)) * mi.get_aabb()
				bb = a if first else bb.merge(a)
				first = false
		c = bb.get_center()
		ext = maxf(bb.size.y, maxf(bb.size.x, bb.size.z * 0.7))
	var base = K if grp == "suit" else 1.0
	var k = minf(1.0, 0.50 / (ext * K))
	var d = {"n": n, "c": c, "k": k, "slot": _slot(slot), "grp": grp, "name": nm, "ok": false, "home": n.transform, "base": base, "ghost": null, "t": 0.0}
	var g = n.duplicate(0)
	for mi in g.find_children("*", "MeshInstance3D", true, false) + [g]:
		if mi is MeshInstance3D:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, ghost_m)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.get_parent().add_child(g)
	g.transform = n.transform
	g.visible = false
	d.ghost = g
	n.visible = false
	return d
## posadí střed dílu do bodu p (souřadnice dílny)
func _put(d: Dictionary, p: Vector3, k: float, yaw := 0.0) -> void:
	var par = Vector3(0, Y0, 0)
	var hb: Basis = d.home.basis
	var b = Basis(Vector3.UP, yaw) * hb * k
	if d.grp == "frame":        # rodič je endo (měřítko K)
		d.n.transform = Transform3D(b, (p - par) / K - b * d.c)
	else:
		d.n.transform = Transform3D(b, p - b * d.c)
func _home_c(d: Dictionary) -> Vector3:
	var v: Vector3 = d.home * d.c
	return Vector3(0, Y0, 0) + v * K if d.grp == "frame" else v

# ------------------------------------------------------------------ průběh
func _once(k: String) -> bool:
	if said.has(k):
		return false
	said[k] = true
	return true
func _at(t: float, dt: float) -> bool:
	return mt >= t and mt - dt < t
func quiet() -> bool:
	return game.line == null and game.Q.is_empty()
func _go(m: String) -> void:
	mode = m
	mt = 0.0
	hint = 0.0
	held = null
	hand.visible = false
	wrench.visible = false
	bolt_i = -1
	wire_i = -1
	pressing = false
	ph = 2 if m in ["inside", "dark"] else (3 if m == "card" else 0)
	for d in parts:
		if d.grp == m:
			d.n.visible = true
	match m:
		"frame", "suit":
			game.audio.sfx("task", 0.5)
			dman.root.visible = false
		"bolts", "wires", "power":
			game.audio.sfx("task", 0.5)
			dman.root.visible = false
		"leave":
			dman.root.visible = true
			_place(dman, Vector3(1.0, 0, 0.35), -1.9)
			_place(voj, Vector3(-0.95, 0, 0.35), 1.7)
			game.say("F", "Ema by ji milovala. Kdyby tu byla.")
		"alone":
			dman.root.visible = true
			voj.root.visible = false
			_place(dman, Vector3(0.25, 0, 1.25), PI + 0.15)
		"inside":
			_place(dman, Vector3(-0.30, 0, 1.20), PI + 0.2)
			game.audio.sfx("powerdown", 0.6)
		"card":
			game.audio.sfx("chime", 0.5)
func step_i() -> int:
	return STEPS.find(mode)
func goal() -> String:
	return GOALS.get(mode, "")
func left() -> Array:
	return parts.filter(func(d): return d.grp == mode and not d.ok)
func burst(p: Vector3, big := 1.0) -> void:
	spark.position = p
	spark.restart()
	spark.emitting = true
	spark_l.position = p + Vector3(0, 0.1, 0.3)
	spark_l.light_energy = 4.0 * big
	shake = maxf(shake, 0.25 * big)

func tick(dt: float) -> void:
	mt += dt
	hint += dt
	kick = maxf(0, kick - dt * 1.6)
	shake = maxf(0, shake - dt)
	spark_l.light_energy = maxf(0, spark_l.light_energy - dt * 14)
	game.tick_lines(dt)
	var P = preload("res://scripts/people.gd")
	var t: float = game.t_now
	var vw := false
	var dw := false
	var L := 1.0 + 0.03 * sin(t * 17)
	if randf() < dt * 0.05:
		flick = 0.18
	flick = maxf(0, flick - dt)
	if flick > 0 and fmod(t, 0.08) < 0.04:
		L *= 0.45
	var cp := Vector3(0, 1.32, 2.55)
	var ct := Vector3(0, 1.08, 0)
	var fov := 56.0
	match mode:
		"intro":       # plán na zdi → Hollow Bunny v rohu → celá dílna
			var u = mt
			if _at(0.05, dt):
				game.audio.sfx("servo", 0.3)
			if u < 3.6:
				cp = Vector3(1.35 - u * 0.10, 1.85, -0.75 + u * 0.05)
				ct = Vector3(0.62, 1.92, -2.6)
				fov = 52
			elif u < 7.0:
				cp = Vector3(-1.75, 1.45 + (u - 3.6) * 0.03, -0.55 - (u - 3.6) * 0.05)
				ct = Vector3(-3.3, 1.22, -0.9)
				fov = 66
			else:
				var e = game.ease_io(clampf((u - 7.0) / 5.0, 0, 1))
				cp = Vector3(1.9, 1.75, 3.3).lerp(Vector3(0.3, 1.5, 2.9), e)
				ct = Vector3(0, 1.05, -0.2)
				fov = 58
			if _at(7.2, dt):
				game.say("G", "Bude to nejlepší maskotka, pane Vojtěchu.")
			if u > 9.0 and quiet():
				_go("frame")
		"frame", "suit":
			_drag_tick(dt)
			if left().is_empty() and mt > 0.8:
				if mode == "frame":
					if _once("f1"):
						game.say("F", "Tak tohle bude Cocoa?")
						mt = 1.0
					if mt > 2.0:
						_go("bolts")
				elif mt > 1.6:
					_go("leave")
		"bolts":
			cp = Vector3(0.12 * sin(t * 0.3), 1.18, 1.75)
			ct = Vector3(0, 0.84, 0)
			fov = 48
			_bolt_tick(dt)
		"wires":
			cp = Vector3(0, 0.98, 1.25)
			ct = Vector3(0, 0.88, 0)
			fov = 46
			for w in wires:
				if not w.ok:
					hint = minf(hint, 60.0)
			if wires.all(func(q): return q.ok) and _once("w_ok"):
				mt = 0.0
				burst(Vector3(0, 0.92, 0.3), 1.2)
				game.audio.sfx("fixed", 0.8)
			if said.has("w_ok") and mt > 1.3:
				_go("suit")
		"leave":       # pan Vojtěch se podívá na hotovou Cocou a odejde
			var go = said.has("go")
			cp = Vector3(0.0, 1.5, 3.35)
			ct = Vector3(0, 1.0, 0)
			fov = 50
			if mt > 1.5 and quiet() and _once("go"):
				mt = 100.0
			if go:
				var to = Vector3(-0.95, 0, 1.6) if voj.root.position.z < 1.5 and voj.root.position.x < -0.9 else Vector3(3.4, 0, 1.75)
				vw = _walk(voj, to, 1.35, dt)
				if fmod(mt, 0.48) < dt:
					game.audio.sfx("step", 0.25, 0.3)
				if voj.root.position.x > 3.3:
					voj.root.visible = false
					game.audio.sfx("doorcreak", 0.6, 0.8)
					_go("power")
			_look_at(dman, voj.root.position, dt)
		"power":
			cp = Vector3(-0.25, 1.35, 2.35)
			ct = Vector3(-0.15, 1.05, 0)
			fov = 52
			L *= _power_tick(dt)
		"alone":       # D. sám s Cocoou; ona pomalu zvedne hlavu
			cp = Vector3(-0.72 - mt * 0.02, 1.62, -0.05)
			ct = Vector3(0.18, 1.52, 1.25)
			fov = 50
			L *= 0.55
			if mt < 2.6:
				cp = Vector3(-0.85, 1.45, 1.75)
				ct = Vector3(0.05, 1.32, 0.2)
				fov = 46
			if _at(3.0, dt):
				game.say("G", "Tak. Teď už tu budeš navždy.")
			if mt > 4.5 and quiet():
				_go("inside")
		"inside":      # Eminýma očima: D. zhasne a odejde
			var out = clampf((mt - 6.5) / 2.5, 0, 1)
			L *= 0.8 if mt < 5.6 else (0.06 if mt > 6.0 else 0.4)
			cp = Vector3(0, 1.46, 0.34)
			ct = Vector3(0.0 + sin(t * 0.5) * 0.05, 1.50 + sin(t * 0.8) * 0.02, 1.6)
			ct += Vector3(sin(t * 40) * 0.10, sin(t * 33) * 0.06, 0) * kick
			fov = 72
			if mt > 1.0 and _once("e1"):
				game.audio.sfx("whisper", 0.6)
				game.say("E", "Tati? Kde to jsem?")
			if mt > 3.6 and dman.root.visible:
				dw = _walk(dman, Vector3(2.9, 0, 2.3), 1.3, dt)
				if fmod(mt, 0.5) < dt:
					game.audio.sfx("step", 0.3, 0.5)
				if not dw:
					dman.root.visible = false
			if _at(5.6, dt):
				game.audio.sfx("clunk", 0.8, 0.5)
			if out >= 1.0 and struggles >= 4 and _once("e2"):
				mt = 20.0
				game.say("E", "Je tu tma. Nemůžu se hýbat.")
			if out >= 1.0 and struggles < 4 and mt > 17.0:      # kdo neťuká, scéna jde dál sama
				struggles = 4
			if said.has("e2") and mt > 21.5 and quiet():
				_go("dark")
		"dark":        # prázdná dílna, svítí jen její oči
			cp = Vector3(0.0, 1.35, 3.0 - mt * 0.16)
			ct = Vector3(0, 1.3, 0)
			fov = 44
			L *= 0.10 if mt < 3.6 else (0.5 if fmod(mt, 0.12) < 0.05 and mt < 4.0 else 0.03)
			if _at(3.6, dt):
				game.audio.sfx("spark", 0.7)
				game.audio.sfx("servo", 0.7)
			if mt > 5.4:
				_go("card")
		"card":
			L *= 0.0
			if mt > 5.0:
				done = true
	_lights(L)
	_cocoa_pose(dt)
	P.animate(dman, t, dt, dw, game.talking("G"), "")
	P.animate(voj, t, dt, vw, game.talking("F"), "")
	if mode in ["frame", "bolts", "wires", "suit"]:
		_look_at(voj, Vector3(0, 0, 0.4), dt)
	set_.bunny.get_node("head").rotation.y = 0.1 + (0.35 if ph == 0 and mode in ["suit", "power"] else 0.0)      # nenápadně kouká jinam
	var c: Camera3D = game.cam
	c.fov = fov
	var sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.05
	c.look_at_from_position(O + cp + sh, O + ct + sh * 0.5)

func _walk(N: Dictionary, to: Vector3, sp: float, dt: float) -> bool:
	var r: Node3D = N.root
	var d = to - r.position
	if d.length() < 0.03:
		return false
	r.position = r.position.move_toward(to, sp * dt)
	r.rotation.y = lerp_angle(r.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 7))
	return true
func _look_at(N: Dictionary, p: Vector3, dt: float) -> void:
	var d = p - N.root.position
	if Vector2(d.x, d.z).length() > 0.05:
		N.root.rotation.y = lerp_angle(N.root.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 4))

## hlava hotové Cocoy: visí, dokud nedostane proud; pak se zvedne a sleduje
func _cocoa_pose(_dt: float) -> void:
	if shell.size() < 4 or not shell[3].ok:
		return
	var up := 0.0
	var yaw := 0.0
	match mode:
		"power": up = clampf(charge, 0, 1) * 0.5 + (sin(game.t_now * 31) * 0.05 if charge > 0.2 and pressing else 0.0)
		"alone":
			up = 0.5 + 0.5 * game.ease_io(clampf((mt - 0.6) / 1.4, 0, 1))
			yaw = 0.12 * game.ease_io(clampf((mt - 1.2) / 1.0, 0, 1))
		"inside", "card": up = 1.0
		"dark":
			up = 1.0
			yaw = 0.0 if mt < 3.6 else 0.45
	var h: Dictionary = shell[3]
	var piv = Vector3(0, -0.45, 0.1)                      # krk
	var rot = Basis.from_euler(Vector3(0.22 * (1.0 - up), yaw, 0.08 * (1.0 - up)))
	var b = rot * Basis.IDENTITY.scaled(Vector3.ONE * K)
	h.n.transform = Transform3D(b, Vector3(0, Y0, 0) + piv * K - b * piv)
	h.n.visible = mode != "inside"
	for q in shell:
		if q != h:
			q.n.visible = q.ok and mode != "inside"
	endo.visible = not shell.all(func(q): return q.ok)
	for q in [[0, 1], [0, 2], [1, 0], [2, 3], [2, 4], [3, 5]]:      # co je oblečené, z toho kostra nečouhá
		if shell[q[0]].ok and shell[q[0]].t >= 1.0:
			parts[q[1]].n.visible = false
	var on = (mode == "alone" and mt > 0.6) or mode == "dark"
	eye_l.light_energy = 0.9 if mode == "dark" else (0.5 if on else 0.0)
	for i in 2:
		cocoa_eyes[i].visible = on
		var e = Vector3([-0.52, 0.72][i], 1.62, 1.86)
		cocoa_eyes[i].position = h.n.transform * e

# ------------------------------------------------------------------ 1 + 4: přetahování dílů
func scr(p: Vector3) -> Vector2:
	return game.cam.unproject_position(O + p) / game.hud.HK
func _on_plane(p: Vector2, z := 0.55) -> Vector3:
	var q = p * game.hud.HK
	var o: Vector3 = game.cam.project_ray_origin(q) - O
	var n: Vector3 = game.cam.project_ray_normal(q)
	return o + n * ((z - o.z) / minf(-0.001, n.z))
func _drag_tick(dt: float) -> void:
	for d in parts:
		if d.grp != mode:
			continue
		d.ghost.visible = false
		if d.ok:
			d.t = minf(1.0, d.t + dt * 5)
			if d.t < 1.0:
				_put(d, held_p.lerp(_home_c(d), game.ease_io(d.t)) if d.has("from") else _home_c(d), 1.0)
			else:
				d.n.transform = d.home
		elif d == held:
			held_p = held_p.lerp(_on_plane(finger), minf(1.0, dt * 18))
			_put(d, held_p, 1.0)
			d.ghost.visible = true
		else:
			var hv = 0.02 * sin(game.t_now * 2.0 + d.slot.y * 5)
			_put(d, d.slot + Vector3(0, hv if hint > 4.0 else 0.0, 0), d.k, 0.35 * sin(game.t_now * 0.6 + d.slot.y) * (1.0 if d.slot.x > 0 else -1.0))
	ghost_m.albedo_color.a = 0.16 + 0.10 * sin(game.t_now * 6)
	hand.visible = held != null
	if held != null:
		hand.position = held_p + Vector3(0.03, -0.16, 0.12)
func press(p: Vector2) -> void:
	finger = p
	pressing = true
	match mode:
		"frame", "suit":
			var best = null
			var bd := 120.0
			for d in left():
				var q = scr(d.slot).distance_to(p)
				if q < bd:
					bd = q
					best = d
			if best != null:
				held = best
				held_p = best.slot
				hint = 0.0
				game.audio.sfx("pick", 0.6)
		"bolts":
			bolt_i = -1
			for i in bolts.size():
				if not bolts[i].ok and scr(bolts[i].p).distance_to(p) < 70:
					bolt_i = i
					bolts[i].v = 0.0
					hint = 0.0
					break
		"wires":
			for i in 5:
				if not wires[i].ok and wire_l(i).distance_to(p) < 62:
					wire_i = i
					hint = 0.0
					game.audio.sfx("click", 0.5)
		"inside":
			if mt > 9.0 and struggles < 4:
				struggles += 1
				kick = 1.0
				game.audio.sfx("servo", 0.7)
				game.audio.sfx("clunk", 0.4)
func move(p: Vector2) -> void:
	finger = p
func release(p: Vector2) -> void:
	finger = p
	pressing = false
	match mode:
		"frame", "suit":
			if held != null:
				var h = scr(_home_c(held))
				if h.distance_to(p) < 125 or scr(held_p).distance_to(h) < 105:
					held.ok = true
					held.t = 0.0
					held["from"] = true
					if held.grp == "suit":
						game.audio.sfx("whoosh", 0.6)
						shake = 0.08
					else:
						burst(_home_c(held) + Vector3(0, 0, 0.15), 0.6)
					game.audio.sfx("clunk", 0.8)
					game.audio.sfx("servo", 0.35)
					if left().is_empty():
						mt = 0.0
				else:
					game.audio.sfx("click", 0.4)
				held = null
				hint = 0.0
		"bolts":
			if bolt_i >= 0:
				var b = bolts[bolt_i]
				if b.v >= 0.68 and b.v <= 0.92:
					b.ok = true
					game.audio.sfx("clunk", 0.9)
					game.audio.sfx("fixed", 0.35)
					burst(b.p + Vector3(0, 0, 0.1), 0.35)
				else:
					b.v = 0.0
				bolt_i = -1
		"wires":
			if wire_i >= 0:
				var hit := -1
				for j in 5:
					if wire_r(j).distance_to(p) < 62:
						hit = j
				if hit == wires[wire_i].b:
					wires[wire_i].ok = true
					game.audio.sfx("spark", 0.45)
					game.audio.sfx("clunk", 0.4)
					spark_l.position = Vector3(0, 0.95, 0.6)
					spark_l.light_energy = 3.0
				elif hit >= 0:
					game.audio.sfx("spark", 0.9)
					shake = 0.3
					flick = 0.4
				wire_i = -1

# ------------------------------------------------------------------ 2: šrouby
func _bolt_tick(dt: float) -> void:
	wrench.visible = bolt_i >= 0
	for i in bolts.size():
		var b = bolts[i]
		b.bad = maxf(0, b.bad - dt)
		if i == bolt_i:
			b.v += dt / 1.5
			wrench.position = b.p + Vector3(0, 0, 0.13)
			wrench.rotation.z = -b.v * 5.0
			if fmod(b.v, 0.11) < dt / 1.5:
				game.audio.sfx("click", 0.35)
			if b.v > 1.0:             # přetaženo
				b.v = 0.0
				b.bad = 0.6
				bolt_i = -1
				game.audio.sfx("spark", 0.9)
				burst(b.p + Vector3(0, 0, 0.1), 1.0)
				flick = 0.3
	if bolts.all(func(q): return q.ok):
		if _once("b_ok"):
			mt = 0.0
		if mt > 0.9:
			_go("wires")

# ------------------------------------------------------------------ 3: kabely (souřadnice HUD)
func board() -> Rect2:
	var w = 720.0
	return Rect2(game.hud.HW / 2 - w / 2, 120, w, 480)
func wire_l(i: int) -> Vector2:
	var b = board()
	return Vector2(b.position.x + 120, b.position.y + 74 + i * 84)
func wire_r(i: int) -> Vector2:
	var b = board()
	return Vector2(b.end.x - 120, b.position.y + 74 + i * 84)

# ------------------------------------------------------------------ 5: proud
func _power_tick(dt: float) -> float:
	if charge >= 1.0:
		if _once("p_ok"):
			mt = 0.0
			game.audio.sfx("powerdown", 0.9)
			burst(Vector3(0, 1.3, 0.5), 1.6)
		if mt > 1.4:
			_go("alone")
		return 0.02
	var hot = 0.35 * charge
	volt = clampf(volt + (dt * (0.62 + hot) if pressing else -dt * 0.75) + sin(game.t_now * 7.0) * 0.0022, 0, 1)
	volt_bad = maxf(0, volt_bad - dt)
	if volt > 0.55 and volt < 0.82:
		charge = minf(1.0, charge + dt * 0.20)
		if fmod(game.t_now, 0.7) < dt:
			game.audio.sfx("servo", 0.18 + 0.3 * charge)
	elif volt >= 0.985 and volt_bad <= 0:
		volt = 0.30
		volt_bad = 0.8
		charge = maxf(0, charge - 0.12)
		pressing = false
		game.audio.sfx("spark", 1.0)
		burst(Vector3(0.05, 1.0, 0.5), 1.3)
		flick = 0.5
	if charge > 0.45 and _once("p1"):
		game.audio.sfx("whisper", 0.5)
		flick = 0.6
	if charge > 0.8 and _once("p2"):
		game.audio.sfx("whisper", 0.7)
		flick = 0.6
	return 1.0 - 0.45 * volt - (0.3 if volt_bad > 0.4 and randf() < 0.5 else 0.0)

func act() -> void:            # mezerník na počítači
	if mode == "inside":
		press(Vector2.ZERO)
func skip() -> void:           # nejdřív přeskočí na Emin pohled, podruhé celou scénu
	if mode in ["inside", "dark", "card"]:
		done = true
		return
	game.Q.clear()
	game.line = null
	for d in parts:
		d.ok = true
		d.t = 1.0
		d.ghost.visible = false
		d.n.transform = d.home
	voj.root.visible = false
	dman.root.visible = true
	_go("inside")

func finish() -> void:
	var e: Environment = game.env
	if not old.is_empty():
		e.fog_density = old.fog
		e.ambient_light_color = old.ac
		e.ambient_light_energy = old.ae
		game.cam.fov = old.fov
		old = {}
	if root:
		root.queue_free()
		root = null
