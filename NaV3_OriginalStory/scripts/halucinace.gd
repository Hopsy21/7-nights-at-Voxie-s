extends Node3D
## Halucinace podle příčetnosti: čím méně sanity, tím častěji a tím horší věci hráč vidí. Nic z toho nezabíjí.
var game
var fake: Node3D         # druhý zajíc, který není skutečný
var fp := {}
var fb := {}
var ema: Node3D
var kind := ""
var t := 0.0
var dur := 0.0
var cd := 12.0
var seen := 0.0
var word := ""
var word_p := Vector2.ZERO
var clock := ""          # špatný čas na hodinách
var lids := 0.0          # zavírající se oči
var lid_cd := 9.0
var last := ""
const WORDS := ["HE IS BEHIND YOU", "OPEN THE DOOR", "TOMAS", "IT IS STILL 1997", "WHO LIT THE MATCH?", "YOU NEVER LEFT VOXIE'S", "LET ME OUT", "THE LOCKS ARE CLICKING", "DON'T LOOK AT HIM", "WHERE IS EMA?"]
const CLOCKS := ["3:97 AM", "14:06 AM", "0:97 AM", "6:01 AM", "-1:00 AM", "HE:RE AM"]

func _ready() -> void:
	fake = load("res://models/hollow_hare_nav3os.glb").instantiate()
	add_child(fake)
	for k in ["head", "jaw", "arm_L", "arm_R", "chest"]:
		fp[k] = fake.find_child(k, true, false)
		fb[k] = fp[k].rotation
	fake.visible = false
	ema = preload("res://scripts/duse.gd").new()
	add_child(ema)
	ema.ghost("res://models/duch_emy.glb", Color(1.0, 0.72, 0.9))
	ema.visible = false

func stop() -> void:
	kind = ""
	fake.visible = false
	ema.visible = false
	word = ""
	clock = ""
func reset() -> void:
	stop()
	cd = 12.0
	lids = 0.0
	lid_cd = 9.0
func start(k: String) -> void:
	stop()
	kind = k
	last = k
	t = 0.0
	seen = 0.0
	var A = game.audio
	for q in fb: fp[q].rotation = fb[q]
	match k:
		"door":          # zajíc ve dveřích, zmizí, když se na něj podíváš
			dur = 6.0
			fake.visible = true
			fake.position = Vector3(-3.7, 0, 7.8)
			fake.rotation = Vector3(0, PI / 2 + 0.25, 0)
			A.sfx("servo", 0.45, -0.8)
		"ema":
			dur = 2.6
			ema.visible = true
			A.sfx("lure", 0.22, -0.6)
		"word":
			dur = 2.2
			word = WORDS[randi() % WORDS.size()]
			word_p = Vector2(randf_range(0.25, 0.75), randf_range(0.28, 0.6))
			A.sfx("whisper", 0.5, randf_range(-1, 1))
		"clock":
			dur = 5.0
			clock = CLOCKS[randi() % CLOCKS.size()]
		"cam":           # kamera ukáže tvoji kancelář a zajíce za tvojí židlí
			dur = 1.7
			fake.visible = true
			fake.position = Vector3(0.05, 0, 9.35)
			fake.rotation = Vector3(0, PI, 0)
			fp.head.rotation = fb.head + Vector3(0.25, 0, 0)
			A.sfx("spark", 0.5)
			A.sfx("heart", 0.8)
		"flash":         # falešný útok
			dur = 0.24
			fake.visible = true
			fp.jaw.rotation = fb.jaw + Vector3(0.6, 0, 0)
			fp.arm_L.rotation = fb.arm_L + Vector3(-1.8, 0, 0)
			fp.arm_R.rotation = fb.arm_R + Vector3(-1.8, 0, 0)
			A.sfx("scare", 0.45)
			game.G.shake = 0.4

func _pick() -> String:
	var G = game.G
	var o = ["word", "clock"]
	if G.san < 60 and not G.roam and not G.door and not G.mon and G.hare.node != "DOOR" : o += ["door", "door"]
	if G.san < 65 and not G.mon and (G.roam or not G.door): o += ["ema"]
	if G.san < 50 and G.mon and G.app == "cam": o += ["cam", "cam", "cam"]
	if G.san < 28 and not G.mon and randf() < 0.6: o += ["flash"]
	o = o.filter(func(x): return x != last)
	return o[randi() % o.size()]

func tick(dt: float) -> void:
	var G = game.G
	if G.kroupa or G.get("fire", false):
		if kind != "": stop()
		return
	if kind == "":
		if G.san < 72:
			cd -= dt * (1.0 + (72.0 - G.san) / 30.0)
			if cd <= 0:
				cd = randf_range(13, 22)
				start(_pick())
	else:
		t += dt
		match kind:
			"door":
				if G.mon: seen = 0.0
				elif absf(G.look - game.LOOK_DOOR) < 0.75: seen += dt
				fake.rotation.z = randf_range(-0.02, 0.02)
				if seen > 0.45 or G.door or G.roam or G.hare.node == "DOOR":
					G.hall = 0.5
					G.san = maxf(1, G.san - 3)
					game.audio.sfx("whisper", 0.6, -0.6)
					stop()
			"ema":
				var k := t / dur
				if G.roam:
					var a: float = G.rp.yaw
					var f := Vector3(-sin(a), 0, -cos(a))
					var r := Vector3(cos(a), 0, -sin(a))
					if t <= dt * 1.5: ema.set_meta("o", [Vector3(G.rp.x, 0, G.rp.z) + f * 4.5, r])
					var o = ema.get_meta("o", [Vector3.ZERO, Vector3.RIGHT])
					ema.position = o[0] + o[1] * lerpf(-3.2, 3.2, k) + Vector3(0, absf(sin(t * 9)) * 0.06, 0)
					ema.rotation.y = atan2(o[1].x, o[1].z)
				else:
					ema.position = Vector3(-4.4, absf(sin(t * 9)) * 0.06, lerpf(5.0, 10.2, k))
					ema.rotation.y = 0.0
				ema.show_a(minf(1.0, minf(k, 1.0 - k) * 6.0))
			"cam":
				if not G.mon or G.app != "cam": stop()
			"flash":
				var c: Camera3D = game.cam
				var f := -c.global_basis.z
				fake.global_position = c.global_position + f * 0.95 - Vector3(0, 1.85, 0)
				fake.rotation = Vector3(0, atan2(-f.x, -f.z), 0)
		if kind != "" and t >= dur:
			if kind in ["cam", "flash"]: G.hall = 0.4
			stop()
	# mžitky: oči se samy zavírají
	if G.san < 32:
		lid_cd -= dt
		if lid_cd <= 0:
			lid_cd = randf_range(5, 10) * (0.5 + G.san / 60.0)
			lids = 1.0
	lids = maxf(0, lids - dt * 0.8)
func lid() -> float:            # 0 otevřené … 1 zavřené
	return sin(clampf(lids, 0, 1) * PI)
## kamera sleduje kancelář
func cam_pose(c: Camera3D) -> bool:
	if kind != "cam": return false
	c.global_position = Vector3(-2.4, 2.75, 6.5)
	c.look_at(Vector3(0.1, 1.2, 9.0))
	return true
