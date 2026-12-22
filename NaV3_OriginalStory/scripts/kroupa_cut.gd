extends Node3D
## Animovaná scéna (MP4): rok 1997, noc po incidentu. Mladý Kroupa (Tomáš) a jeho otec D. se hádají.
## godot --path NaV3 --write-movie out.avi --fixed-fps 30 -- --kroupa
const P := preload("res://scripts/people.gd")
const DUM := preload("res://scripts/dum_d.gd")

var T: Dictionary
var D: Dictionary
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
var door_pivot: Node3D
var door_k := 0.0
var door_target := 0.0
var sitting := true
var mv := {}
var bolt: DirectionalLight3D
var bolt_t := 0.0
var tv: OmniLight3D
var rain: AudioStreamPlayer
var shot := "wide"
var shot_t := 0.0
var shot_key := ""

const TH := 1.0  # výška hlavy Tomáše
const DH := 1.72

func snd(n: String, v := 1.0) -> void:
	var p = AudioStreamPlayer.new()
	p.stream = load("res://sfx/%s.wav" % n)
	p.volume_db = linear_to_db(v)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _ready() -> void:
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#c8c0b8")
	e.ambient_light_energy = 0.45
	e.tonemap_exposure = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	add_child(DUM.build())
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(0.55, 1.5, 1.6)
	lamp.light_color = Color("#ffc880")
	lamp.light_energy = 1.5
	lamp.omni_range = 6.5
	lamp.shadow_enabled = true
	add_child(lamp)
	var top = OmniLight3D.new()
	top.position = Vector3(0, 2.3, 0)
	top.light_color = Color("#fff0d8")
	top.light_energy = 1.1
	top.omni_range = 7.0
	top.shadow_enabled = true
	add_child(top)
	tv = OmniLight3D.new()
	tv.position = Vector3(1.37, 0.85, -1.9)
	tv.light_color = Color("#7ab0ff")
	tv.omni_range = 4.5
	add_child(tv)
	bolt = DirectionalLight3D.new()
	bolt.rotation_degrees = Vector3(-25, 180, 0)
	bolt.light_color = Color("#c8d8ff")
	bolt.light_energy = 0
	add_child(bolt)
	# dveře do Tomášova pokoje: pant
	var house = get_child(1)
	var dv: Node3D = house.find_child("dvere", true, false)
	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-3.42, 0, -1.33)
	house.add_child(door_pivot)
	for n in ["dvere", "dvere_klika", "cedulka_TOMAS", "plakat"]:
		var m: Node3D = house.find_child(n, true, false)
		var gp = m.position
		house.remove_child(m)
		door_pivot.add_child(m)
		m.position = gp - door_pivot.position
	T = P.person("Tomáš", Color("#3a8ad0"), Color("#2a3a6a"), Color("#f0c8a0"), Color("#3a2416"), 1.35, false)
	DUM.B(T.parts.body, "pruh", Vector3(0.51, 0.08, 0.29), Color("#f0f0f0"), Vector3(0, 1.22, 0))
	for lg in [T.parts["leg-1"], T.parts["leg1"]]:
		DUM.B(lg, "teniska", Vector3(0.2, 0.1, 0.28), Color("#f0f0f0"), Vector3(0, -0.8, 0.04))
	T.parts.head.scale = Vector3.ONE * 1.12
	D = P.person("D.", Color("#77777d"), Color("#26262a"), Color("#ecc4a0"), Color("#222226"), 1.82, false)
	add_child(T.root)
	add_child(D.root)
	T.root.position = Vector3(-0.6, -0.1, 1.22)
	T.root.rotation.y = PI
	D.root.position = Vector3(2.5, 0, 3.4)
	D.root.visible = false
	cam = Camera3D.new()
	cam.fov = 50
	add_child(cam)
	cam.current = true
	rain = AudioStreamPlayer.new()
	var rs: AudioStreamWAV = load("res://sfx/rain.wav").duplicate()
	rs.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rs.loop_end = int(rs.get_length() * rs.mix_rate)
	rain.stream = rs
	rain.volume_db = -12
	add_child(rain)
	rain.play()
	_ui()
	_script()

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
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_outline_color", Color.BLACK)
	sub.add_theme_constant_override("outline_size", 8)
	sub.position = Vector2(80, 618)
	sub.size = Vector2(1120, 40)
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

## krok: [kdo, text, akce, minimální délka]
func _script() -> void:
	steps = [
		["", "", "card:1997\nnoc po zhasnutí světel v herně Voxie's", 5.0],
		["", "", "intro", 5.0],
		["", "", "enter", 4.5],
		["T", "Tati? Kde jsi byl? Je skoro jedna.", "", 0],
		["D", "V práci. Běž spát, Tomáši.", "", 0],
		["T", "V práci? Herna přece zavírá v deset.", "", 0],
		["D", "Byla tam porucha. Zhasla světla. Musel jsem to opravit.", "", 0],
		["T", "Já vím, že zhasla. Byl jsem tam.", "stand", 0],
		["D", "...Cože?", "", 2.6],
		["T", "Čekal jsem na tebe venku u zadních dveří. Chtěl jsem jet domů s tebou.", "", 0],
		["T", "A pak jsem slyšel pana Vojtěcha. Křičel, tati. Strašně křičel.", "", 0],
		["D", "To se ti zdálo. Venku pršelo, hřmělo, automaty...", "", 0],
		["T", "Automaty byly vypnutý! Všechno bylo potmě!", "approach", 0],
		["T", "A pak to přestalo. Úplně. A ty jsi vyšel ven až o hodinu později.", "", 0],
		["D", "Tomáši. Dost.", "", 2.6],
		["T", "Proč jsi byl tak dlouho v práci, tati? Co jsi tam dělal?", "", 0],
		["D", "Pan Vojtěch šel domů. Rozumíš? Šel domů.", "", 0],
		["T", "Tak proč se ten žlutý zajíc hýbal v okně, když tam nikdo nebyl?", "", 0],
		["D", "Nikomu o tom neřekneš. Ani mámě. Ani policii.", "loom", 0],
		["T", "Tati... ty jsi mu něco udělal?", "", 0],
		["D", "DO POKOJE! HNED!", "shout", 2.8],
		["", "", "toroom", 4.6],
		["T", "Pan Vojtěch už nepřijde, že ne?", "atdoor", 0],
		["", "", "silence", 2.6],
		["D", "...Jdi spát, Tomáši.", "window", 0],
		["", "", "enterroom", 4.0],
		["", "", "alone", 4.5],
		["", "", "card:Za pár týdnů D. zmizel.\nTomášovi řekli, že otec utekl.", 5.0],
		["", "", "card:Pravdu se dozvěděl až o mnoho let později.\n\n7 NIGHT'S AT VOXIE'S", 5.5],
		["", "", "end", 1.0],
	]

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
	if s[1] != "" and ResourceLoader.exists("res://sfx/kc_%d.wav" % si):
		var vs: AudioStream = load("res://sfx/kc_%d.wav" % si)
		cur.dur = maxf(cur.dur, vs.get_length() + 0.7)
		snd("kc_%d" % si, 0.9)
	who_l.text = {"T": "Tomáš", "D": "D."}.get(s[0], "")
	who_l.add_theme_color_override("font_color", Color("#7fc0ff") if s[0] == "T" else Color("#c0c0c0"))
	card.text = ""
	var a: String = s[2]
	if a.begins_with("card:"):
		card.text = a.substr(5)
		black.color.a = 1.0
		return
	black.color.a = 0.0
	if a == "" and s[1] != "":
		shot = "talk"
	match a:
		"intro":
			shot = "intro"
			snd("thunder", 0.5)
			bolt_t = 0.3
		"enter":
			shot = "door"
			snd("doorcreak", 0.6)
			D.root.visible = true
			mv["D"] = {"to": Vector3(1.1, 0, 0.55), "sp": 1.0}
		"stand":
			sitting = false
			T.root.position = Vector3(-0.5, 0, 0.78)
			snd("step", 0.3)
		"approach":
			mv["T"] = {"to": Vector3(-0.05, 0, 0.6), "sp": 1.2}
		"loom":
			mv["D"] = {"to": Vector3(0.5, 0, 0.5), "sp": 0.8}
		"shout":
			snd("thunder", 1.0)
			bolt_t = 0.45
			D.pose = "point"
			shot = "shout"
		"toroom":
			D.pose = ""
			shot = "room"
			mv["T"] = {"to": Vector3(-2.95, 0, -0.85), "sp": 1.1}
		"atdoor":
			shot = "atdoor"
			door_target = 1.0
			snd("doorcreak", 0.5)
		"silence":
			shot = "dface"
		"window":
			mv["D"] = {"to": Vector3(-1.6, 0, -1.7), "sp": 0.7}
			shot = "window"
		"enterroom":
			shot = "room"
			mv["T"] = {"to": Vector3(-4.2, 0, -0.85), "sp": 1.1}
		"alone":
			door_target = 0.0
			snd("clunk", 0.6)
			shot = "alone"
			bolt_t = 0.35
			snd("thunder", 0.7)

func _face(N: Dictionary, p: Vector3) -> void:
	var d = p - N.root.position
	if Vector2(d.x, d.z).length() > 0.05:
		N.root.rotation.y = lerp_angle(N.root.rotation.y, atan2(d.x, d.z), 0.12)

func _head(N: Dictionary) -> Vector3:
	return N.parts.head.global_position + Vector3(0, 0.2 * (0.74 if N == T else 1.0), 0)

func _process(dt: float) -> void:
	t += dt
	st += dt
	if si < 0 or st >= cur.get("dur", 0.0):
		_next()
		if si >= steps.size():
			return
	# pohyb postav
	for N in [T, D]:
		var nk = "T" if N == T else "D"
		var moving = false
		if mv.has(nk):
			var m = mv[nk]
			var d: Vector3 = m.to - N.root.position
			d.y = 0
			if d.length() > 0.04:
				N.root.position += d.normalized() * minf(d.length(), m.sp * dt)
				N.root.rotation.y = lerp_angle(N.root.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 8))
				moving = true
				if fmod(t, 0.45) < dt:
					snd("step", 0.18)
			else:
				mv.erase(nk)
		var talking = cur.who == ("T" if N == T else "D") and st < cur.dur - 0.5
		P.animate(N, t, dt, moving, talking, N.pose)
		if not moving and not mv.has(nk):
			var other = D if N == T else T
			if not (N == T and sitting) and not (N == D and cur.act == "window" or N == D and cur.act in ["enterroom", "alone"]) and not (N == T and cur.act in ["enterroom"]):
				_face(N, other.root.position)
	if sitting:
		for lg in [T.parts["leg-1"], T.parts["leg1"]]:
			lg.rotation.x = -PI / 2
	if cur.act in ["window", "enterroom", "alone"] and not mv.has("D"):
		D.root.rotation.y = lerp_angle(D.root.rotation.y, PI, 0.05)
	if cur.act == "atdoor":
		T.root.rotation.y = lerp_angle(T.root.rotation.y, atan2(D.root.position.x - T.root.position.x, D.root.position.z - T.root.position.z), 0.1)
	if cur.act == "enterroom" and T.root.position.x < -3.6:
		T.root.visible = false
	# dveře
	door_k = move_toward(door_k, door_target, dt * 1.2)
	door_pivot.rotation.y = -door_k * 1.4
	# světla
	tv.light_energy = 0.9 + randf() * 0.5
	bolt_t = maxf(0, bolt_t - dt)
	bolt.light_energy = (2.5 if fmod(bolt_t, 0.12) > 0.05 else 0.3) if bolt_t > 0 else 0.0
	if randf() < dt * 0.04:
		bolt_t = 0.25
		snd("thunder", 0.35)
	_camera(dt)
	if OS.has_environment("KC_SHOT") and st >= 1.2 and st - dt < 1.2:
		get_viewport().get_texture().get_image().save_png(OS.get_environment("KC_SHOT") + "/s_%02d.png" % si)

func _camera(dt: float) -> void:
	var tp = _head(T)
	var dp = _head(D)
	var pos: Vector3
	var look: Vector3
	var drift = st * 0.03
	match shot:
		"intro":
			pos = Vector3(3.1, 1.9, 1.0 + st * 0.05)
			look = Vector3(-0.6, 0.7, 1.0)
		"door":
			pos = Vector3(-2.6, 1.5, -1.6)
			look = D.root.position + Vector3(0, 1.3, 0)
		"room", "alone":
			pos = Vector3(1.4 - drift, 1.8, 2.4)
			look = Vector3(-1.6, 1.0, -0.8) if shot == "room" else D.root.position + Vector3(0, 1.3, 0)
		"atdoor":
			pos = Vector3(-1.6, 1.15, 0.6)
			look = tp
		"window":
			pos = Vector3(-1.2, 1.5, 0.6)
			look = Vector3(-1.6, 1.5, -2.7)
		"shout":
			var dir = (dp - tp).normalized()
			pos = tp - dir * 1.2 + dir.cross(Vector3.UP) * 0.5 + Vector3(0, -0.1, 0)
			look = dp
		_:
			# střídání záběrů přes rameno podle toho, kdo mluví
			var speaker = cur.who
			if speaker == "D" or (speaker == "" and shot == "dface"):
				var dir = (dp - tp)
				dir.y = 0
				dir = dir.normalized()
				pos = tp - dir * 1.5 + dir.cross(Vector3.UP) * 0.6 + Vector3(0, 0.25, 0)
				look = dp - Vector3(0, 0.1, 0)
			elif speaker == "T":
				var dir = (tp - dp)
				dir.y = 0
				dir = dir.normalized()
				pos = dp - dir * 1.3 + dir.cross(Vector3.UP) * -1.0 + Vector3(0, -0.35, 0)
				look = tp - Vector3(0, 0.1, 0)
			else:
				pos = Vector3(1.2, 1.6, 2.4)
				look = Vector3(-0.3, 1, 0.5)
	pos.x = clampf(pos.x, -3.25, 3.25)
	pos.z = clampf(pos.z, -2.55, 2.55)
	pos.y = clampf(pos.y, 0.4, 2.4)
	var key = shot + cur.who
	if key != shot_key:
		shot_key = key
		cam.position = pos
	else:
		cam.position = cam.position.lerp(pos, minf(1.0, dt * 3))
	cam.look_at(look)
