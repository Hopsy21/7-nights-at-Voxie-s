extends Node3D
## Vzpomínka před 3. nocí: rok 1997, noc po oslavě. Malý Tomáš (pan Kroupa) se ptá otce D., proč byl tak dlouho v práci.
const P := preload("res://scripts/people.gd")
const DUM := preload("res://scripts/dum_d.gd")

var game
var done := false
var card_txt := ""
var old_env := {}
var T: Dictionary
var D: Dictionary
var cam: Camera3D
var t := 0.0
var steps := []
var si := -1
var st := 0.0
var cur := {}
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
	var e: Environment = game.env
	old_env = {"fog": e.fog_density, "ac": e.ambient_light_color, "ae": e.ambient_light_energy, "bg": e.background_color}
	e.fog_density = 0.0
	e.background_color = Color.BLACK
	e.ambient_light_color = Color("#c8c0b8")
	e.ambient_light_energy = 0.32
	add_child(DUM.build())
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(0.55, 1.5, 1.6)
	lamp.light_color = Color("#ffc880")
	lamp.light_energy = 0.8
	lamp.omni_range = 6.5
	lamp.shadow_enabled = true
	add_child(lamp)
	var top = OmniLight3D.new()
	top.position = Vector3(0, 2.3, 0)
	top.light_color = Color("#fff0d8")
	top.light_energy = 0.45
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
	var house = get_child(0)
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
	T = P.modern("tomas_nav3os", "Tomas")
	T.root.scale = Vector3.ONE * 0.68
	T.parts.head.scale = Vector3.ONE * 1.22
	D = P.modern("D_nav3os", "D")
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
	_script()

func finish() -> void:
	var e: Environment = game.env
	e.fog_density = old_env.fog
	e.background_color = old_env.bg
	e.ambient_light_color = old_env.ac
	e.ambient_light_energy = old_env.ae
	game.cam.current = true
	queue_free()

## krok: [kdo, text, akce, minimální délka]
func _script() -> void:
	steps = [
		["", "", "card:1997\nThe night after the lights went out at Voxie's.", 4.5],
		["", "", "intro", 4.0],
		["", "", "enter", 4.5],
		["T", "Dad? Where have you been? It's almost one.", "", 0, 3],
		["D", "At work. Go to bed, Tomas.", "", 0, 4],
		["T", "At work? But Voxie's closes at ten.", "", 0, 5],
		["D", "Something broke. The lights went out. I had to fix it.", "", 0, 6],
		["T", "I know they went out. I was there.", "stand", 0, 7],
		["D", "...What?", "", 2.6, 8],
		["T", "I waited for you outside, by the back door. I wanted to ride home with you.", "", 0, 9],
		["T", "What happened at that party, Dad? Where is the birthday girl? Where is Ema?", "", 0],
		["D", "There was... an accident. The lights went out and I...", "hesitate", 3.8],
		["T", "And you what?", "", 2.2],
		["D", "And nothing. Forget it. It's grown-up stuff.", "", 0],
		["T", "And then I heard Mr. Vojtech. He was screaming, Dad. So loud.", "", 0, 10],
		["D", "You were dreaming. It was raining, thunder, the arcade machines...", "", 0, 11],
		["T", "The machines were off! Everything was dark!", "approach", 0, 12],
		["T", "And then it stopped. Just like that. And you came out an hour later.", "", 0, 13],
		["D", "Tomas. That's enough.", "", 2.6, 14],
		["T", "Why were you at work so long, Dad? What were you doing there?", "", 0, 15],
		["D", "Mr. Vojtech went home. Do you understand? He went home.", "", 0, 16],
		["T", "Then why was the yellow rabbit moving in the window, when nobody was there?", "", 0, 17],
		["D", "You will tell no one. Not Mom. Not the police.", "loom", 0, 18],
		["T", "Dad... did you do something to him?", "", 0, 19],
		["D", "TO YOUR ROOM! NOW!", "shout", 2.8, 20],
		["", "", "toroom", 4.6],
		["T", "Mr. Vojtech isn't coming back, is he?", "atdoor", 0, 22],
		["", "", "silence", 2.6],
		["D", "...Go to sleep, Tomas.", "window", 0, 24],
		["", "", "enterroom", 3.6],
		["", "", "alone", 4.0],
		["", "", "card:A few weeks later D. disappeared.\nThey told Tomas that his father ran away.\n\nTomas Kroupa never believed it.", 6.0],
		["", "", "end", 0.5],
	]

func _next() -> void:
	si += 1
	st = 0.0
	if si >= steps.size():
		done = true
		return
	var s = steps[si]
	var dur = maxf(s[3], clampf(s[1].length() * 0.065, 2.4, 5.5) + 0.6 if s[1] != "" else 0.0)
	cur = {"who": s[0], "text": s[1], "act": s[2], "dur": dur}
	if s[1] != "":
		var en: float = game.audio.voice_en({"T": "T", "D": "G"}[s[0]], s[1], 0.9)
		if en > 0.0:
			cur.dur = maxf(cur.dur, en + 0.7)
		elif s.size() > 4:
			var vs: AudioStream = load("res://sfx/kc_%d.wav" % s[4])
			cur.dur = maxf(cur.dur, vs.get_length() + 0.7)
			snd("kc_%d" % s[4], 0.9)
		game.line = {"who": {"T": "T", "D": "G"}[s[0]], "t": s[1], "dur": cur.dur - 0.1, "age": 0.0}
	card_txt = ""
	var a: String = s[2]
	if a.begins_with("card:"):
		card_txt = a.substr(5)
		return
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
		"hesitate":
			shot = "dface"
		"stand":
			sitting = false
			T.root.position = Vector3(-0.5, 0, 0.78)
			for lg in ["leg-1", "leg1", "shin-1", "shin1"]:
				T.parts[lg].rotation.x = 0.0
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
			shot = "room"
			mv["D"] = {"to": Vector3(-1.6, 0, -1.7), "sp": 1.25}
		"window":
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

func tick(_t: float, dt: float) -> void:
	if done:
		return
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
			if not (N == T and sitting) and not (N == D and cur.act == "window" or N == D and cur.act in ["silence", "enterroom", "alone"]) and not (N == T and cur.act in ["enterroom"]):
				_face(N, other.root.position)
	if sitting:
		for lg in [T.parts["leg-1"], T.parts["leg1"]]:
			lg.rotation.x = -PI / 2
		for lg in [T.parts["shin-1"], T.parts.shin1]:
			lg.rotation.x = PI / 2
	if cur.act in ["silence", "window", "enterroom", "alone"] and not mv.has("D"):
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
			pos = Vector3(2.7 - drift, 1.75, -0.5)
			look = Vector3(-1.6, 1.0, -0.8) if shot == "room" else D.root.position + Vector3(0, 1.3, 0)
		"atdoor":
			pos = Vector3(-1.6, 1.15, 0.6)
			look = tp
		"window":
			pos = Vector3(-1.2, 1.5, 0.6)
			look = Vector3(-1.6, 1.5, -2.7)
		"shout":
			var dir = (dp - tp).normalized()
			pos = tp - dir * 0.55 - dir.cross(Vector3.UP) * 0.85 + Vector3(0, 0.05, 0)
			look = dp
		_:
			# střídání záběrů přes rameno podle toho, kdo mluví
			var speaker = cur.who
			if speaker == "D" or (speaker == "" and shot == "dface"):
				var dir = (dp - tp)
				dir.y = 0
				dir = dir.normalized()
				pos = tp - dir * 1.35 + dir.cross(Vector3.UP) * 1.05 + Vector3(0, 0.3, 0)
				look = dp - Vector3(0, 0.1, 0)
			elif speaker == "T":
				var dir = (tp - dp)
				dir.y = 0
				dir = dir.normalized()
				pos = dp - dir * 1.3 + dir.cross(Vector3.UP) * -1.0 + Vector3(0, -0.35, 0)
				look = tp - Vector3(0, 0.1, 0)
				if Vector2(tp.x - dp.x, tp.z - dp.z).length() < 1.1:      # stojí těsně u sebe: záběr z boku, ať otec syna nezakryje
					var mid = (tp + dp) * 0.5
					pos = Vector3(mid.x - 0.5, 1.2, mid.z - 1.9)
					look = Vector3(mid.x, 1.2, mid.z)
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
