extends Node3D
## Animovaná scéna (MP4): VoxieWorks po 7. noci. Hlavní OC přivázaný k židli, Kroupa uprostřed,
## po straně Endo-Voxel Voxie a Endo-Voxel Hollow Bunny.
## godot --path NaV3 --write-movie out.avi --fixed-fps 30 -- --voxieworks
const P := preload("res://scripts/people.gd")
const OCS := preload("res://scripts/oc.gd")

var O: Dictionary
var K: Dictionary
var EV: Node3D
var EB: Node3D
var cam: Camera3D
var t := 0.0
var steps := []
var si := -1
var st := 0.0
var cur := {}
var sub: Label
var who_l: Label
var card: Label
var black: ColorRect
var spot: SpotLight3D
var neon: Array = []
var mv := {}
var shot_key := ""
var lights_on := false

func snd(n: String, v := 1.0) -> void:
	if not ResourceLoader.exists("res://sfx/%s.wav" % n):
		return
	var p = AudioStreamPlayer.new()
	p.stream = load("res://sfx/%s.wav" % n)
	p.volume_db = linear_to_db(v)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func mat(c: String, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var x = StandardMaterial3D.new()
	x.albedo_color = Color(c)
	x.roughness = rough
	x.metallic = metal
	if emit > 0:
		x.emission_enabled = true
		x.emission = Color(c)
		x.emission_energy_multiplier = emit
	return x
func box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi

func load_glb(name: String) -> Node3D:
	var path = ProjectSettings.globalize_path("res://").path_join("../postavy/nav5/" + name + ".glb").simplify_path()
	var doc = GLTFDocument.new()
	var gs = GLTFState.new()
	doc.append_from_file(path, gs)
	return doc.generate_scene(gs)

func _room() -> void:
	var floor_m = mat("#2a2a30", 0.6, 0.3)
	var wall = mat("#1c1c24", 0.8, 0.2)
	box(self, Vector3(16, 0.1, 12), Vector3(0, -0.05, 0), floor_m)
	for i in 8:   # pruhy na podlaze
		box(self, Vector3(0.3, 0.012, 12), Vector3(-7 + i * 2, 0.006, 0), mat("#c8a020", 0.7))
	box(self, Vector3(16, 6, 0.2), Vector3(0, 3, -5), wall)
	box(self, Vector3(16, 6, 0.2), Vector3(0, 3, 6), wall)
	box(self, Vector3(0.2, 6, 12), Vector3(-8, 3, 0), wall)
	box(self, Vector3(0.2, 6, 12), Vector3(8, 3, 0), wall)
	box(self, Vector3(16, 0.2, 12), Vector3(0, 6, 0), mat("#101014"))
	# neonový nápis VOXIEWORKS na zadní stěně
	var nm = mat("#b040ff", 0.3, 0.0, 5.0)
	neon.append(nm)
	box(self, Vector3(5.2, 1.0, 0.08), Vector3(0, 4.0, -4.86), mat("#0a0a0e"))
	var font = load("res://fonts/mono.ttf")
	var lbl = Label3D.new()
	lbl.text = "VOXIEWORKS"
	lbl.font = font
	lbl.font_size = 120
	lbl.modulate = Color("#d080ff")
	lbl.outline_size = 0
	lbl.position = Vector3(0, 4.0, -4.8)
	lbl.pixel_size = 0.006
	add_child(lbl)
	box(self, Vector3(5.2, 0.05, 0.05), Vector3(0, 3.45, -4.8), nm)
	box(self, Vector3(5.2, 0.05, 0.05), Vector3(0, 4.55, -4.8), nm)
	# servery vpravo (zdroj viru)
	for i in 5:
		var x = 3.2 + i * 0.9
		box(self, Vector3(0.8, 2.2, 0.8), Vector3(x, 1.1, -3.6), mat("#141418", 0.4, 0.6))
		for r in 8:
			var lm = mat(["#40ff80", "#b040ff", "#ff2030"][(i + r) % 3], 0.3, 0.0, 4.0)
			neon.append(lm)
			box(self, Vector3(0.05, 0.03, 0.02), Vector3(x - 0.25 + (r % 3) * 0.12, 0.4 + r * 0.22, -3.19), lm)
	# montážní stojany a stůl s díly vlevo vzadu
	for i in 3:
		var x = -6.0 + i * 1.3
		box(self, Vector3(0.7, 0.05, 0.7), Vector3(x, 0.03, -3.8), mat("#3a3a40", 0.5, 0.8))
		box(self, Vector3(0.06, 2.2, 0.06), Vector3(x, 1.1, -4.1), mat("#3a3a40", 0.5, 0.8))
	box(self, Vector3(2.4, 0.06, 1.0), Vector3(5.2, 0.85, 2.6), mat("#4a4a52", 0.5, 0.6))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(self, Vector3(0.06, 0.85, 0.06), Vector3(5.2 + 1.1 * sx, 0.42, 2.6 + 0.45 * sz), mat("#4a4a52", 0.5, 0.6))
	for i in 8:
		box(self, Vector3(0.08, 0.06, 0.08), Vector3(4.3 + randf() * 1.8, 0.91, 2.3 + randf() * 0.6), mat("#9a9aa2", 0.3, 0.9))
	# kabely na zemi
	for i in 6:
		box(self, Vector3(0.04, 0.03, randf_range(2, 5)), Vector3(randf_range(-5, 6), 0.02, randf_range(-3, 3)), mat("#0c0c0e"), Vector3(0, randf_range(-1, 1), 0))
	# židle
	var ch = Node3D.new()
	ch.position = Vector3(0, 0, 2.2)
	add_child(ch)
	var cm = mat("#3a3a42", 0.4, 0.8)
	box(ch, Vector3(0.55, 0.06, 0.5), Vector3(0, 0.5, 0), cm)
	box(ch, Vector3(0.55, 0.7, 0.06), Vector3(0, 0.85, 0.25), cm)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(ch, Vector3(0.05, 0.5, 0.05), Vector3(0.24 * sx, 0.25, 0.22 * sz), cm)

func _ready() -> void:
	seed(5)
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8070a0")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_hdr_threshold = 1.4
	env.environment = e
	add_child(env)
	_room()
	spot = SpotLight3D.new()
	spot.position = Vector3(0, 4.5, 2.2)
	spot.rotation.x = -PI / 2
	spot.spot_angle = 28
	spot.spot_range = 8
	spot.light_energy = 0.0
	spot.shadow_enabled = true
	add_child(spot)
	for p in [Vector3(-4, 3, -2), Vector3(4, 3, -2), Vector3(0, 4, -3.5)]:
		var l = OmniLight3D.new()
		l.position = p
		l.light_color = Color("#b060ff") if p.x <= 0 else Color("#40ff90")
		l.light_energy = 1.4
		l.omni_range = 9
		l.name = "neon_l"
		add_child(l)
	# OC na židli
	O = P.person("OC", OCS.SHIRT, OCS.PANTS, OCS.SKIN, Color("#3a2614"), 1.8, false)
	add_child(O.root)
	O.root.position = Vector3(0, -0.36, 2.15)
	O.root.rotation.y = PI
	# provazy
	var rope = mat("#a08050", 1.0)
	for y in [1.05, 1.25]:
		box(O.parts.body, Vector3(0.52, 0.05, 0.34), Vector3(0, y, 0), rope)
	# Kroupa
	var g = load("res://scripts/game.gd").new()
	K = g.make_kroupa()
	g.free()
	add_child(K.root)
	_vw_suit()
	K.root.position = Vector3(0.6, 0, -3.6)
	# Endo-Voxel Voxie a Hollow Bunny – na jedné straně
	EV = load_glb("voxie_novy")
	EB = load_glb("hollow_bunny_novy")
	add_child(EV)
	add_child(EB)
	EV.position = Vector3(-1.7, 0, 0.2)
	EB.position = Vector3(-2.9, 0, -0.4)
	for n in [EV, EB]:
		n.look_at(Vector3(0, 0, 2.2) * Vector3(1, 0, 1) + Vector3(0, n.position.y, 0), Vector3.UP, true)
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	_ui()
	steps = JSON.parse_string(FileAccess.get_file_as_string("res://cut/vw_steps.json"))

## Kroupův oblek VoxieWorks: antracitové sako, fialové svítící lemy, odznak VW, zelená kravata
func _vw_suit() -> void:
	for mi in K.root.find_children("*", "MeshInstance3D", true, false):
		var m0 = mi.material_override as StandardMaterial3D
		if m0 == null:
			continue
		var c = m0.albedo_color
		if c.r > 0.25 and c.g < 0.15 and c.b > 0.2:      # fialové sako → antracit
			var nm = m0.duplicate()
			nm.albedo_color = Color("#1c1c26") if c.v > 0.3 else Color("#121218")
			nm.roughness = 0.5
			mi.material_override = nm
	var b: Node3D = K.parts.body
	var glow = mat("#b040ff", 0.3, 0.0, 1.6)
	for sx in [-1, 1]:
		box(b, Vector3(0.025, 0.42, 0.02), Vector3(0.09 * sx, 1.28, 0.165), glow, Vector3(0, 0, 0.25 * sx))
		box(b, Vector3(0.02, 0.5, 0.02), Vector3(0.27 * sx, 1.25, 0.15), glow)
	box(b, Vector3(0.06, 0.3, 0.02), Vector3(0, 1.3, 0.17), mat("#40ff80", 0.3, 0.0, 0.8))
	box(b, Vector3(0.1, 0.07, 0.02), Vector3(-0.17, 1.42, 0.17), mat("#0a0a0e", 0.3, 0.8))
	var lbl = Label3D.new()
	lbl.text = "VW"
	lbl.font = load("res://fonts/mono.ttf")
	lbl.font_size = 40
	lbl.pixel_size = 0.0015
	lbl.modulate = Color("#d080ff")
	lbl.position = Vector3(-0.17, 1.42, 0.182)
	b.add_child(lbl)

func _ui() -> void:
	var cl = CanvasLayer.new()
	add_child(cl)
	var f = load("res://fonts/mono.ttf")
	black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(black)
	who_l = Label.new()
	who_l.add_theme_font_override("font", f)
	who_l.add_theme_font_size_override("font_size", 22)
	who_l.position = Vector2(0, 590)
	who_l.size = Vector2(1280, 30)
	who_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_child(who_l)
	sub = Label.new()
	sub.add_theme_font_override("font", f)
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_constant_override("outline_size", 8)
	sub.position = Vector2(60, 618)
	sub.size = Vector2(1160, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_child(sub)
	card = Label.new()
	card.add_theme_font_override("font", f)
	card.add_theme_font_size_override("font_size", 34)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.autowrap_mode = TextServer.AUTOWRAP_WORD
	cl.add_child(card)

const NAMES = {"O": "Ty", "K": "Kroupa", "V": "Endo-Voxel Voxie", "B": "Endo-Voxel Hollow Bunny"}
const COLS = {"O": "#8fb0ff", "K": "#e090d0", "V": "#ff6060", "B": "#ffe070"}

func _next() -> void:
	si += 1
	st = 0.0
	if si >= steps.size():
		get_tree().quit()
		return
	var s = steps[si]
	var dur = maxf(s[3], clampf(s[1].length() * 0.065, 2.4, 5.5) + 0.6 if s[1] != "" else 0.0)
	cur = {"who": s[0], "text": s[1], "act": s[2], "dur": dur}
	sub.text = s[1]
	if s[1] != "" and ResourceLoader.exists("res://sfx/vw_%d.wav" % si):
		var vs: AudioStream = load("res://sfx/vw_%d.wav" % si)
		cur.dur = maxf(cur.dur, vs.get_length() + 0.7)
		snd("vw_%d" % si, 0.9)
	who_l.text = NAMES.get(s[0], "")
	who_l.add_theme_color_override("font_color", Color(COLS.get(s[0], "#ffffff")))
	card.text = ""
	var a: String = s[2]
	if a.begins_with("card:"):
		card.text = a.substr(5)
		black.color.a = 1.0
		return
	black.color.a = 0.0
	match a:
		"lights":
			lights_on = true
			snd("clunk", 0.8)
		"kwalk":
			mv["K"] = {"to": Vector3(0.2, 0, 0.6), "sp": 0.9}
		"close":
			mv["K"] = {"to": Vector3(0.1, 0, 1.4), "sp": 0.6}
		"step":
			if cur.who == "V":
				EV.position = EV.position.move_toward(Vector3(-0.9, 0, 1.4), 0.5)
			else:
				EB.position = EB.position.move_toward(Vector3(-1.6, 0, 1.6), 0.6)
			snd("clunk", 0.4)
		"leave":
			mv["K"] = {"to": Vector3(1.2, 0, -4.2), "sp": 1.0}
		"dark":
			lights_on = false

func _process(dt: float) -> void:
	t += dt
	st += dt
	if si < 0 or st >= cur.get("dur", 0.0):
		_next()
		if si >= steps.size():
			return
	# Kroupa
	var moving = false
	if mv.has("K"):
		var d: Vector3 = mv.K.to - K.root.position
		d.y = 0
		if d.length() > 0.04:
			K.root.position += d.normalized() * minf(d.length(), mv.K.sp * dt)
			K.root.rotation.y = lerp_angle(K.root.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 8))
			moving = true
			if fmod(t, 0.5) < dt:
				snd("step", 0.2)
		else:
			mv.erase("K")
	if not moving:
		var look = O.root.position
		if cur.act in ["turn", "voxie"]:
			look = EV.position
		elif cur.act == "bunny":
			look = EB.position
		var d2 = look - K.root.position
		K.root.rotation.y = lerp_angle(K.root.rotation.y, atan2(d2.x, d2.z), 0.08)
	P.animate(K, t, dt, moving, cur.who == "K" and st < cur.dur - 0.5, "")
	# OC přivázaný: sedí, ruce za zády, při "struggle" sebou škube
	P.animate(O, t, dt, false, cur.who == "O" and st < cur.dur - 0.5, "")
	for lg in [O.parts["leg-1"], O.parts["leg1"]]:
		lg.rotation.x = -PI / 2
	for ak in ["arm-1", "arm1"]:
		O.parts[ak].rotation.x = 0.55
	var shake = 0.08 * sin(t * 30) if cur.act == "struggle" else 0.0
	O.parts.body.rotation.z = shake
	if cur.act == "wake":
		O.parts.head.rotation.x = lerpf(0.5, 0.0, minf(1.0, st / 1.5))
	# endoskeletony: drobné cukání hlavy (virus), oči svítí
	for n in [EV, EB]:
		var hd = n.find_child("head", true, false)
		if hd:
			hd.rotation.z = (randf() - 0.5) * 0.08 if randf() < 0.15 else hd.rotation.z * 0.9
			var target_y = 0.0
			hd.rotation.y = target_y
		var tgt = Vector3(O.root.position.x, n.position.y, O.root.position.z)
		var d3 = tgt - n.position
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d3.x, d3.z), 0.05)
	# světla
	var on_k = 1.0 if lights_on else 0.0
	spot.light_energy = lerpf(spot.light_energy, 4.0 * on_k, dt * 3)
	if lights_on and randf() < 0.02:
		spot.light_energy = 0.5
	for c in get_children():
		if c is OmniLight3D:
			c.light_energy = (1.4 if lights_on else 0.35) * (0.85 + randf() * 0.3)
	_camera(dt)
	if OS.has_environment("VW_SHOT") and st >= 1.2 and st - dt < 1.2:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("VW_SHOT") + "/s_%02d.png" % si)

func _camera(dt: float) -> void:
	var oh = O.parts.head.global_position + Vector3(0, 0.15, 0)
	var kh = K.parts.head.global_position + Vector3(0, 0.15, 0)
	var pos: Vector3
	var look: Vector3
	var w = cur.who
	match cur.act:
		"intro":
			pos = Vector3(-3.5 + st * 0.5, 2.4, 5.2)
			look = Vector3(0, 1.0, 0.6)
		"lights", "dark":
			pos = Vector3(0, 2.6, 5.4)
			look = Vector3(-0.6, 1.0, 0.0)
		"voxie", "bunny", "turn", "step":
			var n = EV if (cur.act == "voxie" or (cur.act == "step" and w == "V") or cur.act == "turn") else EB
			var hp = n.position + Vector3(0, 1.9, 0)
			pos = hp + Vector3(1.5, -0.3, 2.4)
			look = hp - Vector3(0, 0.15, 0)
			if cur.act == "turn":
				pos = Vector3(1.6, 1.7, 3.6)
				look = Vector3(-1.6, 1.3, 0.0)
		"leave":
			pos = Vector3(1.8, 1.9, 4.2)
			look = K.root.position + Vector3(0, 1.4, 0)
		_:
			if w == "K":
				# přes rameno OC na Kroupu
				pos = oh + Vector3(0.95, 0.25, 0.9)
				look = kh
			elif w == "O":
				pos = oh + Vector3(-0.35, 0.05, -1.4)
				look = oh
			else:
				pos = Vector3(1.8, 1.8, 4.4)
				look = Vector3(-0.5, 1.0, 0.8)
	var key = cur.act + w
	if key != shot_key:
		shot_key = key
		cam.position = pos
	else:
		cam.position = cam.position.lerp(pos, minf(1.0, dt * 2.5))
	cam.look_at(look)
