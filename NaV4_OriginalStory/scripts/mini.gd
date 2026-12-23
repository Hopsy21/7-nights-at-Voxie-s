extends RefCounted
## NaV4 – 2D pixelové minihry. Scénáře jsou v mini_data.gd, obrázky v ui/mini (tools/mini_art_generator.py).
## Mřížka je vysoká 180 bodů; HUD 720 → 1 bod = 4 jednotky.
const DATA = preload("res://scripts/mini_data.gd")
const PIECES := ["Ema", "The dollhouse", "Dad", "D.", "Hollow Bunny"]
const NAMES := {"E": ["Ema", "#ffb0d8"], "F": ["Dad", "#9fd0ff"], "B": ["Hollow Bunny", "#ffe46b"], "V": ["Voxie", "#e0a868"], "G": ["D.", "#c0c0c0"], "A": ["Anicka", "#a8c8ff"], "C": ["Cocoa", "#e8c8b0"], "K": ["Kids", "#b0f0b0"], "N": ["", "#ffffff"]}
var game
var h
var kind := ""
var done := false
var hold := 0
var t := 0.0
var st := 0.0              # čas v kroku
var prog := []
var ip := 0
var cur := []
var fresh := false
var tex := {}
# svět
var bg := ""
var W := 640.0
var camx := 0.0
var me := {}
var npc := {}
var items := {}
var vars := {}
var fx := {}
var take := []
var goal := ""
var target := -1.0
var press_lbl := ""
var pressed := false
var line = null            # [kdo, text, zbývá]
var dark := 0.0
var dark_to := 0.0
var dark_v := 1.0
var dim := []
var shake := 0.0
var flash := 0.0
var oneway := false
var walkT := 0.0
var end_txt := ""
var photo = null
var whisper = null
var stay := 0.0
var leaving := 0.0
var sub := {}              # stav složených kroků (hide, sneak, locks, knock…)
var music: AudioStreamPlayer
var pitch_to := 1.0
var creep := ""            # vzácný detail téhle hry
var toast := ""
var toast_t := 0.0

func start(k: String, _extras := false) -> void:
	kind = k
	done = false
	hold = 0
	t = 0.0
	prog = DATA.get_script_for(k)
	ip = -1
	end_txt = ""
	leaving = 0.0
	stay = 0.0
	toast = ""
	dark = 0.0
	dark_to = 0.0
	creep = ["ears", "hands", "says"][randi() % 3] if randf() < 0.3 and not (k in ["tenth", "goodnight"]) else ""
	_clear()
	if music == null:
		music = AudioStreamPlayer.new()
		music.bus = "music"
		var w: AudioStreamWAV = load("res://sfx/lullaby.wav").duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
		music.stream = w
		music.volume_db = -13
		game.add_child(music)
	music.pitch_scale = 1.35 if k in ["show", "tenth", "birthday", "plush"] else 1.0
	pitch_to = music.pitch_scale
	if k in ["show", "tenth", "birthday", "plush"]:
		music.play()
	else:
		music.stop()
	_next()

func _clear() -> void:
	npc = {}
	items = {}
	vars = {}
	fx = {}
	take = []
	goal = ""
	target = -1.0
	line = null
	photo = null
	whisper = null
	oneway = false
	dim = []
	shake = 0.0
	flash = 0.0
	me = {"spr": "ema", "x": 30.0, "y": 150.0, "face": 1, "show": true, "sink": 0.0}

func _next() -> void:
	# okamžité kroky proběhnou hned, na čekacím se zastaví
	while true:
		ip += 1
		st = 0.0
		sub = {}
		pressed = false
		press_lbl = ""
		target = -1.0
		if ip >= prog.size():
			done = true
			return
		cur = prog[ip]
		if _begin(cur):
			return

func _actor(id: String) -> Dictionary:
	return me if id == "me" else npc.get(id, items.get(id, {}))

func _begin(c: Array) -> bool:
	match c[0]:
		"bg":
			bg = c[1]
			W = c[2] if c.size() > 2 else 640.0
		"me":
			me = {"spr": c[1], "x": float(c[2]), "y": 150.0, "face": 1 if c[2] < W / 2 else -1, "show": true, "sink": 0.0}
		"npc":
			npc[c[1]] = {"spr": c[2], "x": float(c[3]), "y": float(c[4]) if c.size() > 4 else 150.0, "face": 1, "walk": 0.0}
		"item":
			items[c[1]] = {"spr": c[2], "x": float(c[3]), "y": float(c[4]), "face": 1}
		"set": _actor(c[1])[c[2]] = c[3]
		"tp": _actor(c[1])["x"] = float(c[2])
		"del":
			npc.erase(c[1])
			items.erase(c[1])
		"skin":
			me.spr = c[1]
			shake = 0.2
		"var": vars[c[1]] = c[2]
		"fx": fx[c[1]] = true
		"goal": goal = c[1]
		"oneway": oneway = c[1]
		"dimwalk": dim = [float(c[1]), float(c[2])]
		"hideme": me.show = false
		"stagey": me.y = 118.0
		"behind": me.behind = true
		"clear":
			_clear()
			dark = 1.0
		"stalk": npc[c[1]].stalk = c[2]
		"music":
			if c[1]:
				music.play()
			else:
				music.stop()
		"slow": pitch_to = 0.45
		"sfx": game.audio.sfx(c[1], c[2])
		"shake": shake = c[1]
		"hands": fx.hands = 1.4
		"roll": vars.roll = 0.01
		"stay": stay = 1.3
		"dark":
			dark_to = c[1]
			dark_v = absf(dark_to - dark) / maxf(0.001, c[2])
			if c[2] <= 0.0:
				dark = dark_to
		"flash":
			flash = 1.0
			game.audio.sfx("cam", 1.0)
		"photo": photo = [c[1], c[2]]
		"photo_off": photo = null
		"piece":
			var P: Array = game.st_get("v4_pieces", [])
			if not (float(c[1]) in P or c[1] in P):
				P.append(c[1])
				game.st_set("v4_pieces", P)
			toast = "PHOTO PIECE FOUND: " + PIECES[c[1]] + "   " + str(P.size()) + " / 5"
			toast_t = 6.0
			game.audio.sfx("chime", 0.6)
		"tapeprize": game.st_set("v4_tape", true)
		"goodend": game.st_set("v4_good", true)
		"say":
			var key: String = c[3] if c.size() > 3 else ""
			var d := 0.0
			if key != "":
				d = game.audio.voice(key, 0.85)
			else:
				d = game.audio.mini_voice(c[1], c[2])
				if d == 0.0:
					game.audio.sfx("click", 0.12)
			line = [c[1], c[2], maxf(d + 0.5, 1.3 + c[2].length() * 0.05)]
			return true
		"whisper":
			whisper = [c[1], c[2]]
			if game.audio.mini_voice("vojtech" if c[1] == "Ema?" else "hollow", c[1], c[2] / 40.0) == 0.0:
				game.audio.sfx("whisper", c[2] / 45.0)
			return true
		"go":
			target = c[1]
			return true
		"press":
			target = c[1]
			press_lbl = c[2]
			return true
		"take":
			var i = 0
			for x in c[2]:
				var s: String = c[1]
				if s in ["i_balloon", "i_ball", "i_pen"]:
					s += str(i % (3 if s == "i_balloon" else 4))
				take.append({"spr": s, "x": float(x), "y": float(c[3])})
				i += 1
			sub = {"n": take.size(), "got": 0}
			return true
		"hide":
			sub = {"ph": 0}
			var hb = npc.hollow
			hb.spr = "hollow"
			hb.x = 610.0 if c[1] < 400 else 30.0
			hb.face = -1 if c[1] < 400 else 1
			me.hid = false
			target = c[1]
			press_lbl = "Hide"
			goal = c[2]
			return true
		"sneak":
			sub = {"on": false, "c": 0.0}
			target = c[1]
			goal = c[2]
			return true
		"locks":
			sub = {"n": 0, "last": -9.0}
			target = me.x
			press_lbl = "Lock"
			goal = "Close the locks SLOWLY   0 / " + str(c[1])
			return true
		"end":
			end_txt = c[1]
			music.stop()
			return true
		_: # wait, move, moveme, knock, heart, sink
			return true
	return false

func act() -> void:
	if end_txt != "":
		if st > 1.0:
			done = true
		return
	if line != null and st > 0.35:
		line = null
		return
	pressed = true

func skip() -> void:
	if leaving > 0.0:
		return
	leaving = 0.55
	game.audio.sfx("click", 0.5)

func can_move() -> bool:
	if not me.show or me.get("hid", false):
		return false
	return cur[0] in ["go", "press", "take", "sneak"] or (cur[0] == "hide" and sub.get("ph", 9) == 0)

func want() -> int:
	var k = game.keys
	var mv = hold
	if k.get("a") or k.get("left"):
		mv = -1
	if k.get("d") or k.get("right"):
		mv = 1
	return mv

func tick(dt: float) -> void:
	t += dt
	toast_t = maxf(0, toast_t - dt)
	if leaving > 0.0:
		leaving -= dt
		if leaving <= 0.0:
			music.stop()
			# přeskočená tajná hra se počítá jako dohraná
			for i in range(maxi(ip, 0), prog.size()):
				if prog[i][0] in ["piece", "tapeprize", "goodend"] and i > ip:
					_begin(prog[i])
			done = true
		return
	st += dt
	music.pitch_scale = move_toward(music.pitch_scale, pitch_to, dt * 0.35)
	dark = move_toward(dark, dark_to, dt * dark_v)
	shake = maxf(0, shake - dt)
	flash = maxf(0, flash - dt * 1.4)
	stay = maxf(0, stay - dt)
	if fx.get("hands") is float:
		fx.hands = maxf(0, fx.hands - dt)
	if vars.has("roll"):
		vars.roll += dt
	# pohyb hráče
	var mv = want()
	me.moving = false
	if can_move() and mv != 0:
		if vars.get("invert", 0.0) > 0 and st > 1.6 and st < 4.6:
			mv = -mv
		me.face = mv
		if not (oneway and mv < 0):
			var nx = clampf(me.x + mv * (58.0 if W > 400 else 46.0) * dt, 8, W - 8)
			me.moving = nx != me.x
			me.x = nx
			var w0 = walkT
			walkT += dt * 8
			if floor(w0 / PI) != floor(walkT / PI):  # krok = půl cyklu
				game.audio.sfx("step", 0.09)
	if dim.size() == 2:
		dark = maxf(dark, 0.35 + 0.35 * clampf((me.x - dim[0]) / (dim[1] - dim[0]), 0, 1))
		dark_to = dark
	for id in npc:
		_npc_tick(npc[id], dt)
	for id in items:
		if items[id].has("follow"):
			var a = _actor(items[id].follow)
			if a.has("x"):
				items[id].x = a.x + 9.0 * a.face
				items[id].y = a.y - 32.0
	if _run(dt):
		_next()

func _npc_tick(n: Dictionary, dt: float) -> void:
	var to: float = n.x
	var v := 54.0
	if n.get("follow", 0) > 0 and absf(me.x - n.x) > n.follow:
		to = me.x - n.follow * signf(me.x - n.x)
	if n.get("lead", 0) > 0:
		to = clampf(me.x + n.lead, n.x, 536)
	# plíží se jen když se Ema dívá jinam
	if n.get("stalk", 0) > 0:
		n.face = 1 if me.x > n.x else -1
		if absf(me.x - n.x) > n.stalk and me.get("moving", false) and me.face == n.face:
			to = me.x
			v = 47.0
			n.y = move_toward(n.y, 150.0, dt * 40)
	if n.has("to"):
		to = n.to
		v = n.v
	var ox = n.x
	n.x = move_toward(n.x, to, v * dt)
	n.moving = absf(n.x - ox) > 0.001
	if n.moving:
		n.face = 1 if n.x > ox else -1
		n.walk = n.get("walk", 0.0) + dt * 8

func _run(dt: float) -> bool:
	match cur[0]:
		"wait": return st > cur[1]
		"say":
			if line != null and st > line[2]:
				line = null
			return line == null
		"whisper":
			if st > 1.8:
				whisper = null
				return true
		"go":
			return me.x >= target - 3 if cur_dir() > 0 else me.x <= target + 3
		"press":
			var ok = pressed and absf(me.x - target) < 15
			pressed = false
			if ok:
				me.reach = t + 0.5
			return ok
		"take":
			for i in range(take.size() - 1, -1, -1):
				if absf(take[i].x - me.x) < 9:
					take.remove_at(i)
					sub.got += 1
					me.reach = t + 0.35
					game.audio.sfx("pick", 0.7)
			target = -1.0
			for q in take:
				if target < 0 or absf(q.x - me.x) < absf(target - me.x):
					target = q.x
			return take.is_empty()
		"move":
			var n = npc[cur[1]]
			n.to = float(cur[2])
			n.v = float(cur[3])
			if absf(n.x - n.to) < 0.5:
				n.erase("to")
				return true
		"moveme":
			me.face = 1 if cur[1] > me.x else -1
			me.x = move_toward(me.x, float(cur[1]), cur[2] * dt)
			me.moving = true
			walkT += dt * 5
			if absf(me.x - cur[1]) < 0.5:
				me.moving = false
				return true
		"sink":
			# jen zmizí za okrajem bazénku, víc se neukazuje
			me.sink = minf(40.0, st * 14.0)
			if me.sink >= 40.0:
				me.show = false
				return true
		"heart":
			var k = int(st / 1.0 + pow(st, 1.5) * -0.04)
			if k != sub.get("k", -1) and k < cur[1]:
				sub.k = k
				game.audio.sfx("heart", 0.8 - k * 0.14)
			return st > cur[1] + 1.2
		"knock":
			var k = int(st / 0.55)
			if k != sub.get("k", -1) and k < cur[1]:
				sub.k = k
				shake = 0.08
				game.audio.sfx("clunk", 0.7)
			return st > cur[1] * 0.55 + 0.4
		"hide": return _hide(dt)
		"sneak": return _sneak(dt)
		"locks":
			if pressed:
				pressed = false
				if st - sub.last < 0.9:
					sub.n = 0
					shake = 0.35
					game.audio.sfx("spark", 0.9)
					game.audio.sfx("scare_c", 0.25)
				else:
					sub.n += 1
					game.audio.sfx("clunk", 0.45)
				sub.last = st
				goal = "Close the locks SLOWLY   " + str(sub.n) + " / " + str(cur[1])
			return sub.n >= cur[1]
		"end":
			if st > 5.5:
				done = true
	return false

var _dir_ip := -1
var _dir := 1
func cur_dir() -> int:
	if _dir_ip != ip:
		_dir_ip = ip
		_dir = 1 if target > me.x else -1
	return _dir

## schovávaná: 0 běž se schovat, 1 hledá (nehýbat se), 2 našel
func _hide(dt: float) -> bool:
	var hb = npc.hollow
	var rnd: int = cur[3]
	match sub.ph:
		0:
			var n = int(st / (2.2 if rnd < 3 else 1.9))
			if n != sub.get("n", 0) and n <= 2:
				sub.n = n
				line = ["B", ["", "One...", "Two..."][n], 1.4]
				sub.lt = st
				game.audio.sfx("click", 0.15)
			if line != null and st - sub.get("lt", 0.0) > 1.4:
				line = null
			if pressed and absf(me.x - target) < 15:
				me.hid = true
				sub.ph = 1
				sub.t = 0.0
				line = null
				goal = "Don't move!"
				press_lbl = ""
				if rnd == 3:
					# tři už zazní hned vedle
					hb.x = target + 34
					hb.face = -1
					hb.spr = "hollowe"
					line = ["B", "Three.", 1.6]
					game.audio.sfx("scare_c", 0.7)
					shake = 0.3
				else:
					game.audio.voice("Raz, dva, tři, jdu hledat!", 0.8)
					line = ["B", "One, two, three, here I come!", 1.6]
			elif st > 13.0:
				return _found()
		1:
			sub.t += dt
			if sub.t > 1.8:
				line = null
			if rnd == 3:
				if sub.t > 2.6:
					me.hid = false
					return true
				return false
			var dirx = -1 if hb.face < 0 else 1
			if sub.t > 1.0:
				# u úkrytu zpomalí
				var near = absf(hb.x - target) < 26
				hb.x += dirx * (22.0 if near else 105.0) * dt
				hb.moving = true
				hb.walk = hb.get("walk", 0.0) + dt * (4 if near else 9)
				if fmod(sub.t, 0.7) < dt:
					game.audio.sfx("heart", 0.8 if near else 0.4)
			if sub.t > 1.0 and absf(hb.x - target) < 110 and (want() != 0 or pressed):
				return _found()
			pressed = false
			if (dirx < 0 and hb.x < -10) or (dirx > 0 and hb.x > W + 10):
				me.hid = false
				return true
		2:
			if st - sub.t0 > 2.0:
				line = null
				_begin(cur)
				st = 0.0
	return false
func _found() -> bool:
	npc.hollow.x = me.x + 26
	npc.hollow.face = -1
	npc.hollow.spr = "hollowe"
	me.hid = false
	sub.ph = 2
	sub.t0 = st
	line = ["B", "Found you.", 2.0]
	shake = 0.4
	press_lbl = ""
	goal = "Try again"
	game.audio.sfx("scare_c", 0.8)
	pressed = false
	return false

func _sneak(dt: float) -> bool:
	sub.c += dt
	var per = fmod(sub.c, 3.4)
	var on = per > 1.9
	if on != sub.on:
		sub.on = on
		game.audio.sfx("click", 0.5)
	fx.torch = on
	if on and per > 2.2 and me.get("moving", false):
		me.x = 14.0
		sub.c = 0.0
		shake = 0.3
		line = ["F", "Who is there?", 1.2]
		sub.lt = st
		game.audio.sfx("scare_c", 0.3)
	if line != null and st - sub.get("lt", 0.0) > 1.4:
		line = null
	return me.x >= target - 3

# ================================================================== kreslení
var S := 4.0
var VW := 320.0
func T(n: String) -> Texture2D:
	if not tex.has(n):
		var p = {"i_dj": "res://ui/drawing_dj_rewind.png"}.get(n, "res://ui/mini/" + n + ".png")
		tex[n] = load(p) if ResourceLoader.exists(p) else null
	return tex[n]
func X(x: float) -> float:
	return (x - camx) * S
## obrázek se středem dole v (x, y); w,hh v bodech mřížky
func img(n: String, x: float, y: float, flip := false, col := Color.WHITE, k := 1.0) -> void:
	var tx = T(n)
	if tx == null:
		return
	var w = tx.get_width() / 4.0 * k
	var hh = tx.get_height() / 4.0 * k
	h.draw_texture_rect(tx, Rect2(round(X(x - w / 2)), round((y - hh) * S), -w * S if flip else w * S, hh * S), false, col)
func box(x: float, y: float, w: float, hh: float, c) -> void:
	h.rect(X(x), y * S, w * S, hh * S, c)

## snímek podle toho, co postava dělá (viz mini_art_generator.py)
const FW := 56.0
const SAY_SPR := {"E": ["ema"], "F": ["father"], "B": ["hollow", "hollowe"], "V": ["voxie"], "G": ["d"], "A": ["anicka"], "C": ["cocoa"], "K": ["kida", "kidb"]}
func frame_of(a: Dictionary, is_me := false) -> int:
	var ph: float = a.get("off", 0.0) + t
	if a.get("moving", false):
		return 2 + int((walkT if is_me else a.get("walk", 0.0)) / PI * 4.0) % 8
	if a.get("dance", false):
		return 14 + int(t * 6.0) % 4
	if a.get("arm", false):
		return 10 + int(t * 5.0) % 2
	if a.get("reach", 0.0) > t:
		return 18
	if line != null and a.spr in SAY_SPR.get(line[0], []) and st < line[2] - 0.4:
		return 12 + int(t * 5.0) % 2
	if a.spr == "hollows":
		return 0
	return 1 if fmod(ph + a.x * 0.37, 3.2) > 3.0 else 0
func sprite(n: String, fr: int, x: float, y: float, flip := false, col := Color.WHITE) -> void:
	var tx = T(n)
	if tx:
		h.draw_texture_rect_region(tx, Rect2(round(X(x - FW / 2)), round((y - 72) * S), (-FW if flip else FW) * S, 72 * S), Rect2(fr * FW * 4, 0, FW * 4, 288), col)
## jeden snímek jako samostatný obrázek (fotka, Extras)
func still(n: String, fr := 0) -> AtlasTexture:
	var a = AtlasTexture.new()
	a.atlas = T(n)
	a.region = Rect2(fr * FW * 4, 0, FW * 4, 288)
	return a
func actor(a: Dictionary, is_me := false) -> void:
	var s: String = a.spr
	var y: float = a.y + a.get("sink", 0.0)
	var col = Color(1, 1, 1, a.get("ghost", 1.0))
	if a.get("ghost", 1.0) < 1.0 and s == "ema":
		col = Color(0.8, 0.9, 1.0, a.ghost * (0.8 + 0.2 * sin(t * 5)))
	var f: bool = a.face < 0
	if a.get("shake", false):
		f = int(t * 5) % 2 == 0
	if s == "eyes":
		for q in [-6, 3]:
			box(a.x + q, 108, 4, 4, "#ffffff")
		return
	# stín
	if a.get("sink", 0.0) <= 0:
		box(a.x - 9, a.y - 1, 18, 2, Color(0, 0, 0, 0.35))
		if is_me and s == "ema" and creep == "ears" and fmod(t, 9.0) > 6.5:
			for q in [-6, 2]:
				box(a.x + q, a.y + 2, 4, 16, Color(0, 0, 0, 0.4))
			box(a.x - 7, a.y + 1, 14, 6, Color(0, 0, 0, 0.4))
	if s == "dj":
		img("dj", a.x, a.y, f, col)
	else:
		sprite(s, frame_of(a, is_me), a.x, y + 2, f, col)

func draw(hud) -> void:
	h = hud
	S = hud.HH / 180.0
	VW = hud.HW / S
	if W >= VW:
		camx = clampf(me.x - VW / 2, 0, W - VW)
	else:
		camx = -(VW - W) / 2
	var sx = randf_range(-1, 1) * shake * 6
	hud.rect(0, 0, hud.HW, hud.HH, "#000000")
	camx += sx
	if T("bg_" + bg):
		h.draw_texture_rect(T("bg_" + bg), Rect2(X(0), 0, W * S, 180 * S), false)
	_fx_back()
	for id in items:
		var q = items[id]
		if q.spr == "paper_big":
			_paper(q)
		elif q.spr == "i_dj":
			h.draw_texture_rect(T("i_dj"), Rect2(X(q.x - 17), (q.y - 24) * S, 34 * S, 25 * S), false)
		elif q.spr == "i_lid":
			h.save_()
			img("i_lid", q.x, 96 if vars.get("lid", 0.0) > 0 else q.y, false, Color.WHITE, 2.3)
			h.restore_()
	for id in npc:
		actor(npc[id])
	if me.show and me.get("hid", false):
		# z úkrytu koukají jen oči
		if fmod(t, 3.0) > 0.12 and absf(npc.hollow.x - me.x) > 16:
			for q in [-3, 2]:
				box(me.x + q, 134, 2, 2, "#ffffff")
	elif me.show and not me.get("behind", false):
		actor(me, true)
	if bg == "arcade":
		if me.show and me.get("behind", false):
			actor(me, true)
		img("f_pit", 472, 150)
	for id in items:
		var q = items[id]
		if not (q.spr in ["paper_big", "i_dj", "i_lid"]):
			img(q.spr, q.x, q.y + 4, false)
	for q in take:
		img(q.spr, q.x, q.y + 4 + sin(t * 3 + q.x) * 1.5)
	_fx_front()
	if dark > 0:
		hud.rect(0, 0, hud.HW, hud.HH, Color(0.01, 0.0, 0.04, dark))
		if npc.has("eyes"):
			actor(npc.eyes)
	if npc.has("hollow") and dark > 0.4 and dark < 0.95 and npc.hollow.spr != "hollows":
		var n = npc.hollow
		for q in [-5, 4]:
			box(n.x + (q if n.face > 0 else -q - 1), n.y - 50, 2, 2, "#ffffff")
	if flash > 0:
		hud.rect(0, 0, hud.HW, hud.HH, Color(1, 1, 1, flash))
	if photo != null and flash < 0.6:
		_photo()
	if vars.get("eye", 0.0) > 0:
		_big_eye()
	if whisper != null:
		hud.txt(whisper[0], hud.HW / 2, hud.HH / 2, whisper[1], Color(1, 1, 1, clampf(minf(st, 1.8 - st) * 3, 0, 1)), "center")
	hud.noise(0.03)
	hud.scanlines()
	hud.vignette(0.5)
	if end_txt != "":
		_end()
	else:
		_ui()
	if toast_t > 0 and toast != "":
		hud.rr(hud.HW / 2 - 280, hud.HH - 190, 560, 44, 10, Color(0.08, 0.02, 0.12, 0.95), "#ffe46b", 2)
		hud.txt(toast, hud.HW / 2, hud.HH - 161, 18, "#ffe46b", "center")
	if leaving > 0:
		hud.rect(0, 0, hud.HW, hud.HH, "#000000")
		if fmod(leaving, 0.16) > 0.06:
			hud.txt("DON'T LEAVE", hud.HW / 2, hud.HH / 2, 54, "#c01020", "center")

func _fx_back() -> void:
	if fx.has("windows"):
		# v každém okně je o kus blíž, v posledním už není
		for i in 5:
			var wx = 43.0 + i * 86
			if i < 4 and me.x > wx - 60:
				var k = 0.8 + i * 0.17
				var tx = T("hollow")
				var hh = 44.0
				var vw = 42.0 / k
				h.draw_texture_rect_region(tx, Rect2(X(wx), 77 * S, 42 * S, hh * S), Rect2((28 - vw / 2) * 4, 10 * 4 * (0.9 if i < 3 else 1.1), vw * 4, hh / k * 4), Color(0.86, 0.78, 0.72))
	if fx.has("doll"):
		for i in 3:
			if vars.get("room" + str(i), 0.0) > 0:
				box(14 + i * 99, 56, 94, 94, Color(0.02, 0, 0.06, 0.82))
	if vars.get("candles", 0) > 0:
		for i in 10:
			img("i_candle", 81.5 + (i % 5) * 3.6, 115 - int(i / 5) * 3)
	if vars.get("lid", 0.0) > 0:
		box(130, 86, 92, 8, "#2a2028")
	if creep == "hands" and fmod(t, 14.0) > 12.8 and bg != "park":
		img("i_hands", me.x + 60, 40)
	if bg == "arcade" and kind == "hide" and me.show and cur[0] == "hide":
		# odraz v automatu za Emou
		for cx in [60, 94, 128, 196, 230, 300, 334]:
			if absf(cx + 13 - me.x) < 13 and fmod(t, 5.0) > 3.6:
				box(cx + 5, 101, 16, 13, "#0a0810")
				box(cx + 8, 104, 10, 9, "#e6c448")
				box(cx + 9, 106, 3, 3, "#0a0608")
				box(cx + 14, 106, 3, 3, "#0a0608")

func _fx_front() -> void:
	if fx.has("rain"):
		for i in 90:
			var rx = fmod(i * 73.7 + t * -60.0, VW)
			var ry = fmod(i * 41.3 + t * 260.0, 190.0)
			h.rect(fposmod(rx, VW) * S, ry * S, S * 0.5, 7 * S, Color(0.6, 0.7, 1.0, 0.3))
	if fx.has("sew"):
		var k = vars.get("sew", 0.0)
		if k > 0:
			img("i_plush", 72, 113, false, [Color.WHITE, Color(0.35, 0.3, 0.3, 0.8), Color(0.7, 0.65, 0.65), Color.WHITE][int(k)])
	if fx.get("torch") is bool and npc.has("father"):
		if fx.torch and cur[0] == "sneak":
			for i in 12:
				box(0, 112 - i * 1.5, 240 - i * 6, 14 + i * 3, Color(1.0, 0.95, 0.6, 0.035))
	if fx.get("hands") is float and fx.hands > 0:
		img("i_hands", me.x, 60 + (1.4 - fx.hands) * 30, false, Color.WHITE, 1.6)
	if vars.has("roll"):
		img("i_ball0", 500 + minf(vars.roll * 30, 44), 154)
	if bg == "arcade" and kind != "pit" and fmod(t, 7.0) > 6.6:
		img("i_ball2", 460, 128 - sin((fmod(t, 7.0) - 6.6) * 7.8) * 8)

func _paper(q: Dictionary) -> void:
	var c = vars.get("colour", 0.0)
	var n = 0 if cur[0] == "take" and take.size() == 4 else 4 - take.size()
	box(q.x - 27, q.y - 42, 54, 46, "#f4ecdc")
	var gray = 0.35 + 0.0
	var col = Color.WHITE if c > 0 else Color(gray, gray, gray, 0.25 + n * 0.1)
	h.draw_texture_rect(T("i_dj"), Rect2(X(q.x - 25), (q.y - 40) * S, 50 * S, 41 * S), false, col)
	if vars.get("blink", 0.0) > 0:
		# obrázek se změnil v noční můru
		var p = T("cn_dn_")
		if p == null:
			tex["cn_dn_"] = load("res://ui/cn_dn.png")
			p = tex["cn_dn_"]
		h.draw_texture_rect(p, Rect2(X(q.x - 25) + randf_range(-3, 3), (q.y - 40) * S, 50 * S, 41 * S), false)

func _photo() -> void:
	var w = 560.0
	var x = h.HW / 2 - w / 2
	h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, 0.75))
	h.rect(x, 150, w, 400, "#f4efe2")
	h.rect(x + 24, 174, w - 48, 300, "#4a2460")
	h.rect(x + 24, 400, w - 48, 74, "#2a2030")
	var L: Array = photo[0]
	if photo[1] and st > 1.0 or cur[0] != "wait" and photo[1]:
		h.draw_texture_rect(still("hollowe"), Rect2(x + w - 262, 160, 238, 306), false, Color(0.35, 0.3, 0.35))
	for i in L.size():
		var tx = still(L[i], [0, 10, 12, 0, 0][i])
		h.draw_texture_rect(tx, Rect2(x + 40 + i * (w - 130) / maxf(1, L.size() - 1) - 78, 208, 201, 259), false)
	if not photo[1]:
		# slepená z pěti kousků; Hollow Bunny a D. jsou jedna postava
		for i in 4:
			h.rect(x + 130 + i * 100, 174, 14, 300, Color(0.95, 0.92, 0.7, 0.45))
		h.txt("=", x + w - 158, 330, 44, "#ff4060", "center")
	h.txt("VOXIE'S 1996" if photo[1] else "IT WAS ALWAYS HIM", h.HW / 2, 520, 24, "#3a2a2a", "center")

func _big_eye() -> void:
	# obrovské oko Hollow Bunnyho v oknech domečku
	for i in 3:
		var wx = 54.0 + i * 99
		box(wx, 68, 14, 16, "#e6c448")
	h.rect(h.HW / 2 - 230, 120, 460, 330, "#e6c448")
	h.rect(h.HW / 2 - 200, 150, 400, 270, "#0a0608")
	var d = sin(t * 1.7) * 60
	h.rect(h.HW / 2 - 40 + d, 250, 80, 80, "#ffffff")

func _ui() -> void:
	h.txt(DATA.TITLE.get(kind, ""), 24, 40, 18, "#e0b0ff")
	if line != null and line[1] != "":
		var nm = NAMES[line[0]]
		var ls = h.wrapt(line[1], 640, 23)
		var hh = 54 + ls.size() * 30
		h.rr(h.HW / 2 - 350, 62, 700, hh, 12, Color(0.05, 0.01, 0.09, 0.94), nm[1], 3)
		if nm[0] != "":
			h.txt(nm[0], h.HW / 2 - 330, 90, 18, nm[1])
		var full: String = line[1]
		var left = int(st * 45) if cur[0] == "say" else 999
		for i in ls.size():
			var s: String = ls[i]
			h.txt(s.left(maxi(0, left)), h.HW / 2 - 330, 122 + i * 30, 23, "#ffffff")
			left -= s.length()
		if creep == "says" and line[0] == "E" and fmod(t, 6.0) < 0.5:
			h.txt("I'm still in here.", h.HW / 2 + 60, 62 + hh + 26, 18, "#c01020")
	elif goal != "" and not (cur[0] in ["say", "wait", "whisper", "moveme", "sink", "heart", "move"]):
		var g = goal
		if cur[0] == "take" and sub.n > 1:
			g += "   " + str(sub.got) + " / " + str(sub.n)
		var w = h.tw(g, 21) + 60
		h.rr(h.HW / 2 - w / 2, 62, w, 46, 10, Color(0, 0, 0, 0.7), "#ffe46b", 2)
		h.txt(g, h.HW / 2, 93, 21, "#ffffff", "center")
	# žlutá šipka k cíli
	if target >= 0 and can_move():
		var bob = sin(t * 5) * 3
		var sx = X(target)
		if sx > 30 and sx < h.HW - 30:
			var by = (58 + bob) * S if absf(target - me.x) > 14 or press_lbl == "" else (72 + bob) * S
			for i in 5:
				h.rect(sx - (5 - i) * S, by + i * S * 1.4, (5 - i) * 2 * S, S * 1.5, "#ffe46b")
		else:
			var right = sx > h.HW / 2
			h.txt("▶" if right else "◀", (h.HW - 40 - bob * 2) if right else 40 + bob * 2, h.HH / 2, 46, "#ffe46b", "center")
	# ovládání
	var by = h.HH - 104
	if cur[0] in ["go", "press", "take", "sneak", "hide", "locks"]:
		for b in [["◀", "ml", 24], ["▶", "mr", 164]]:
			h.rr(b[2], by, 124, 84, 12, Color(0.2, 0.1, 0.3, 0.6), "#d088ff", 2)
			h.txt(b[0], b[2] + 62, by + 54, 34, "#ffffff", "center")
			h.add_btn(b[2], by, 124, 84, b[1], func(): pass)
		var near = press_lbl != "" and (absf(me.x - target) < 15)
		if press_lbl != "":
			h.btn(h.HW - 270, by, 246, 84, press_lbl, "ma", act, near, 22, "#ffe46b")
	elif cur[0] == "say":
		h.btn(h.HW - 170, by, 146, 84, "NEXT ▶", "ma", act, true, 18)
	if stay > 0:
		h.txt("STAY", h.HW - 95, 48, 26, "#c01020", "center")
	else:
		h.btn(h.HW - 170, 20, 150, 42, "SKIP ▶", "mskip", skip, true, 15)

func _end() -> void:
	h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, clampf(st * 1.4, 0, 1)))
	var a = clampf(st - 0.8, 0, 1)
	var ls = h.wrapt(end_txt, 900, 36)
	for i in ls.size():
		var o = randf_range(-3, 3) if randf() < 0.05 else 0.0
		h.txt(ls[i], h.HW / 2 + o, h.HH / 2 - (ls.size() - 1) * 24 + i * 48, 36, Color(1.0, 0.25, 0.3, a), "center")
	if st > 1.4:
		h.btn(h.HW - 230, h.HH - 90, 200, 56, "CONTINUE ▶", "ma", act, true, 18)
