extends RefCounted
## Návštěva pana Kroupy na začátku noci: zaklepe, dveře se otevřou, vejde, mluví a odejde. Každá noc jinak.
var game
var n := 2
var t := 0.0
var step := 0
var st := 0.0
var face := 0.0          # jak dlouho má místo sebe zajíce
var faces := 0
var dark := 0.0
var photo := 0.0
var pose := ""
var note := ""
var note_t := 0.0
var pace := 0.0
const OUT := Vector3(-4.5, 0, 7.8)
const DOORWAY := Vector3(-2.75, 0, 7.8)
const IN := Vector3(-1.45, 0, 7.7)
const FAR := Vector3(-4.6, 0, 3.0)
## řádky navíc po původních (hlas: zatím jen titulek)
const EXTRA := {
	2: [["O", "I brought you a coffee. You look like you will need it."]],
	3: [["O", "Sorry, the museum again. Yes. Yes! I will call you back."]],
	4: [["O", "Here, take mine too. I have not been sleeping well."]],
	5: [["O", "I had a dream about my father. He stood right here, in this door."], ["P", "What did he want?"], ["O", "I don't know. He would not turn around."]],
	6: [["P", "How long have you been standing there?"], ["O", "Me? I just came in. Are you all right?"]],
	7: [["O", "Look. This is the only photo I have of him."], ["O", "My father. He was a night guard too. At Voxie's."], ["P", "At Voxie's... What was his name?"], ["O", "Everybody just called him D. Why? You look pale."], ["P", "Go home, Mr. Kroupa. Please. Go home now."]],
}

func start(g, night: int) -> void:
	game = g
	n = night
	var kr: Node3D = game.kroupa.root
	kr.visible = n != 6
	kr.position = OUT
	kr.rotation.y = PI / 2
	step = 0
	t = 0.0
	st = 0.0
	game.G.door = true
	game.door_n.position.y = 0.0

func _go(to: Vector3, dt: float, sp := 1.25) -> bool:
	var kr: Node3D = game.kroupa.root
	if kr.position.distance_to(to) < 0.04:
		return false
	var a := kr.position
	kr.position = a.move_toward(to, dt * sp)
	kr.rotation.y = lerp_angle(kr.rotation.y, atan2(to.x - a.x, to.z - a.z), minf(1.0, dt * 8))
	return true
func _face(dt: float) -> void:
	var kr: Node3D = game.kroupa.root
	kr.rotation.y = lerp_angle(kr.rotation.y, atan2(game.EYE.x - kr.position.x, game.EYE.z - kr.position.z), minf(1.0, dt * 4))
func _next() -> void:
	step += 1
	st = 0.0
func _once(at: float, dt: float) -> bool:
	return st >= at and st - dt < at

func tick(dt: float) -> void:
	t += dt
	st += dt
	var G = game.G
	var A = game.audio
	var kr: Node3D = game.kroupa.root
	var moving := false
	note_t = maxf(0, note_t - dt)
	match step:
		0:      # klepání
			for k in [0.7, 1.0, 1.3]:
				if _once(k, dt): A.sfx("clunk", 0.35, -0.7)
			if n == 6 and _once(1.9, dt):
				dark = 1.5
				A.sfx("powerdown", 0.7)
				game.desk_lamp.visible = false
			if st > (3.4 if n == 6 else 2.1):
				G.door = false
				A.sfx("clunk", 0.8, -0.8)
				if n == 6:          # výpadek světla: už stojí uvnitř
					kr.visible = true
					kr.position = Vector3(-1.05, 0, 7.75)
					game.desk_lamp.visible = true
					A.sfx("spark", 0.7)
					G.shake = 0.35
					_lines()
					_next()
				_next()
		1:      # vejde (5. noc zůstane stát ve dveřích, zády)
			if st > 0.5:
				moving = _go(DOORWAY if n == 5 else IN, dt, 0.8 if n == 5 else 1.25)
				if fmod(st, 0.5) < dt and moving: A.sfx("step", 0.25, -0.6)
				if not moving:
					if n == 5 and st < 5.0:
						kr.rotation.y = lerp_angle(kr.rotation.y, -PI / 2, dt * 3)
					else:
						_lines()
						_next()
		2:      # mluví
			if n == 3 and game.Q.size() > 1:        # přechází s telefonem
				pose = "phone"
				pace += dt
				moving = _go(Vector3(-1.75 + 0.1 * sin(pace), 0, 7.75 + 0.55 * sin(pace * 0.8)), dt, 0.9)
			else:
				pose = "point" if n == 7 and photo > 0 else ("give" if note_t > 2.6 else "")
				_face(dt)
			var l = game.line
			if l != null and l.who == "O":
				if n == 2 and l.t.begins_with("I brought") and note == "":
					_note("☕ Coffee from Mr. Kroupa: your first cup is free")
					G.free_coffee = true
				if n == 4 and l.t.begins_with("Here") and note == "":
					_note("💊 +1 pill")
					G.pills += 1
				if n == 7 and l.t.begins_with("Look."): photo = 0.01
				# na okamžik místo něj stojí zajíc
				if n >= 3 and faces < (1 if n < 6 else 2) and l.age > 1.0 + faces * 0.7 and game.Q.size() <= (2 if faces == 0 else 1):
					faces += 1
					face = 0.16 if n < 5 else 0.28
					A.sfx("spark", 0.5)
					A.sfx("whisper", 0.6)
			if photo > 0: photo += dt
			if game.line == null and game.Q.is_empty() and st > 1.0:
				photo = 0.0
				pose = ""
				_next()
		3:      # odchází
			moving = _go(OUT, dt, 1.4) if kr.position.x > -3.6 else _go(FAR, dt, 1.4)
			if fmod(st, 0.45) < dt: A.sfx("step", 0.2, -0.7)
			if kr.position.z < 3.3 or st > 9.0:
				kr.visible = false
				game.hare.visible = true
				game.hare.position = game.NODES.BACK
				G.kroupa = false
				A.sfx("doorcreak", 0.4, -0.8)
	dark = maxf(0, dark - dt)
	face = maxf(0, face - dt)
	if G.kroupa and step > 0:
		var f := face > 0
		kr.visible = not f and dark <= 0
		game.hare.visible = f
		if f:
			game.hare.position = kr.position
			game.hare.rotation = kr.rotation
			game._hare_pose(dt, false)
			game.hare_parts.jaw.rotation = game.hare_base.jaw + Vector3(0.45, 0, 0)
			G.hall = 0.5
	preload("res://scripts/people.gd").animate(game.kroupa, game.t_now, dt, moving, game.talking("O"), pose)
	# hráč se na něj dívá (dokud sám netáhne prstem)
	if G.kroupa and game.hud.drag == null:
		var d: Vector3 = (kr.position if step > 0 else DOORWAY) - game.EYE
		G.look = lerpf(G.look, clampf(atan2(-d.x, -d.z), game.LOOK_VENT, game.LOOK_DOOR), minf(1.0, dt * 3))

func _lines() -> void:
	var L = game.L
	for l in L.nights[str(n)]: game.say("O", l)
	for l in L.talk.get(str(n), []): game.say(l[0], l[1])
	for l in EXTRA.get(n, []): game.say(l[0], l[1])
func _note(s: String) -> void:
	note = s
	note_t = 4.0
	game.audio.sfx("pick", 0.8)
func skip() -> void:
	game.Q.clear()
	game.line = null
	photo = 0.0
	if n == 2: game.G.free_coffee = true
	if n == 4 and note == "": game.G.pills += 1
	game.G.door = false
	game.desk_lamp.visible = true
	game.kroupa.root.visible = false
	game.hare.visible = true
	game.hare.position = game.NODES.BACK
	game.G.kroupa = false
