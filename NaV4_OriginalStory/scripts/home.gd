extends Node3D
## Tajný konec HOME (za hotovou kresbu a kódy z dílů 1–3): listopad 2024, Emin pokojíček.
## Tomáš přinese kresbu domů, objeví se Ema a pan Vojtěch, bouřka přejde a za oknem svítá.
const P := preload("res://scripts/people.gd")
## [záběr, kdo, text, délka, co se stane]
const L := [
	["black", "", "", 1.2, ""],
	["black", "X", "November 2024. The museum is gone.", 4.0, ""],
	["black", "X", "Tomas kept one thing from the ashes.", 4.0, ""],
	["door", "", "", 2.2, "enter"],
	["door", "T", "So this is her room.", 3.2, ""],
	["door", "T", "Twenty-seven years. Nobody moved a thing.", 4.4, ""],
	["wall", "T", "I found this with my father's things, torn in four.", 4.8, "towall"],
	["wall", "T", "It belongs here. It belongs to you, Ema.", 4.4, "hang"],
	["paper", "", "", 3.4, ""],
	["face", "T", "I was there that night. I heard him scream.", 4.6, "turn"],
	["face", "T", "I was eight. I never told anyone.", 4.2, ""],
	["face", "T", "I am sorry. For my father. For all of it.", 4.6, ""],
	["wide", "", "", 3.2, "ghosts"],
	["wide", "E", "You were only a boy, Tomas.", 4.0, "look"],
	["ema", "E", "It wasn't you.", 3.6, ""],
	["face", "T", "...", 2.4, ""],
	["voj", "V", "You came back. Nobody else ever did.", 4.4, ""],
	["voj", "V", "Thank you for bringing her drawing home.", 4.4, ""],
	["ema", "E", "Dad? Is the party over?", 3.8, "dawn"],
	["wide", "V", "Yes, sweetheart. We can go home now.", 4.6, ""],
	["window", "E", "Look, Dad. It stopped raining.", 4.4, "leave"],
	["window", "T", "Goodbye, Ema. Goodbye, Mr. Vojtech.", 4.8, "wave"],
	["window", "", "", 6.0, "rise"],
	["empty", "", "", 6.0, "exit"]]
const SHOT := {"door": [Vector3(1.55, 1.45, -1.35), Vector3(-1.9, 1.05, 0.45)], "wall": [Vector3(1.35, 1.5, 0.15), Vector3(-0.5, 1.2, 2.4)],
	"paper": [Vector3(-0.28, 1.45, 1.95), Vector3(-0.28, 1.45, 2.7)], "face": [Vector3(0.05, 1.52, -0.05), Vector3(-0.45, 1.42, 1.3)],
	"wide": [Vector3(-1.75, 1.7, -1.75), Vector3(0.6, 0.85, 0.7)], "ema": [Vector3(-0.15, 1.05, 0.75), Vector3(0.98, 0.88, -0.6)],
	"voj": [Vector3(-0.75, 1.45, 0.25), Vector3(0.85, 1.3, -1.25)], "window": [Vector3(-1.75, 1.55, -0.75), Vector3(1.9, 1.1, 0.15)], "empty": [Vector3(1.2, 1.5, -0.9), Vector3(-0.45, 1.3, 2.7)]}
var game
var i := 0
var st := 0.0
var shot := "black"
var fade := 1.0
var T: Dictionary
var to := Vector3.ZERO
var face := 0.0
var ema
var voj
var ga := 0.0
var ga_to := 0.0
var dawn := 0.0
var dawn_to := 0.0
var rise := 0.0
var acts := {}
var pic: MeshInstance3D
var sky: MeshInstance3D
var sun: SpotLight3D
var fill: OmniLight3D
var hidden := []
var done := false
var amb := 0.0
var amb_c: Color

func start() -> void:
	T = P.modern("pan_kroupa_nav3os", "Tomas")
	add_child(T.root)
	T.root.position = Vector3(-3.1, 0, 0.4)
	to = T.root.position
	face = PI / 2
	T.root.rotation.y = face
	ema = _soul("duch_emy", Color(1.0, 0.62, 0.86))
	voj = _soul("duch_vojtecha", Color(0.42, 0.72, 1.0))
	ema.position = Vector3(1.05, 0, -0.45)
	voj.position = Vector3(0.75, 0, -1.3)
	pic = game.room.quad(0.66, 0.48, _m(load("res://ui/ema_drawing.jpg")), Vector3(-0.28, 1.45, 2.722), Vector3(0, PI, 0.03), self)
	pic.visible = false
	# svítání: teplá obloha před bouřkovou
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color("#6f8fd0"), Color("#f2b98a"), Color("#ffe2a8"), Color("#7a6a5a")])
	gr.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 0.8])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_to = Vector2(0, 1)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.disable_fog = true
	sm.albedo_texture = gt
	sm.albedo_color = Color(1, 1, 1, 0)
	sky = game.room.quad(9.0, 6.2, sm, Vector3(6.2, 2.0, 0), Vector3(0, -PI / 2, 0), self)
	sun = SpotLight3D.new()
	sun.light_color = Color("#ffd08a")
	sun.spot_range = 12.0
	sun.spot_angle = 34.0
	sun.light_energy = 0.0
	sun.position = Vector3(5.0, 3.0, 0.2)
	add_child(sun)
	sun.look_at(Vector3(-0.6, 0.6, 0.3))
	fill = game.room.omni("#ffcf9a", 0.0, 7.0, Vector3(0.2, 2.1, -0.4))
	amb = game.env.ambient_light_energy
	amb_c = game.env.ambient_light_color
	game.cam.fov = 58
	step(0)
func _m(t: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = 0.9
	return m
func _soul(res: String, col: Color):
	var s = preload("res://scripts/duse.gd").new()
	add_child(s)
	s.ghost("res://models/%s.glb" % res, col)
	# ve světlém pokoji by sčítací záře vybílila, proto průhledné tělo
	var sh := Shader.new()
	sh.code = s.GHOST.replace("blend_add", "blend_mix").replace("ALBEDO = c * a; ALPHA = 1.0;", "ALBEDO = mix(col * (0.55 + 0.6 * f) * s, vec3(1.0), eye); ALPHA = clamp(a * (0.62 + 0.38 * f + eye), 0.0, 1.0);")
	for m in s.mats:
		m.shader = sh
	var k := ["_Node3D_31", "_Node3D_36"] if res == "duch_emy" else ["_Node3D_7", "_Node3D_12"]
	acts[s] = k.map(func(n): return s.body.find_child(n, true, false))
	for n in acts[s]:
		if n:
			n.set_meta("r", n.rotation)
	return s

func step(n: int) -> void:
	i = n
	st = 0.0
	if i >= L.size():
		_finish()
		return
	var q: Array = L[i]
	if q[0] != shot:
		shot = q[0]
		fade = 1.0
	game.line = {"who": q[1], "t": q[2], "dur": q[3] - 0.3, "age": 0.0} if q[1] != "" else null
	match q[4]:
		"enter":
			game.audio.sfx("doorcreak", 0.5)
			to = Vector3(-1.05, 0, 0.55)
		"towall": to = Vector3(-0.62, 0, 1.95)
		"hang":
			pic.visible = true
			game.audio.sfx("draw", 0.7)
		"turn":
			to = Vector3(-0.5, 0, 1.45)
			face = PI - 0.35
		"ghosts":
			ga_to = 1.0
			game.audio.sfx("whisper", 0.35)
			game.lullaby.pitch_scale = 0.92
			game.lullaby.volume_db = -15
			game.lullaby.play()
		"look": face = PI - 0.75
		"dawn": dawn_to = 1.0
		"rise": ga_to = 0.0
		"exit":
			T.root.position = Vector3(-1.5, 0, 0.55)
			to = Vector3(-3.4, 0, 0.42)

func tick(dt: float) -> void:
	if done:
		return
	st += dt
	if st > L[i][3]:
		step(i + 1)
		if done:
			return
	fade = move_toward(fade, 0.0, dt * 1.7) if shot != "black" else 1.0
	# Tomáš
	var r: Node3D = T.root
	var d := to - r.position
	var mv := d.length() > 0.04
	if mv:
		r.position += d.normalized() * minf(d.length(), dt * 0.95)
		r.rotation.y = lerp_angle(r.rotation.y, atan2(d.x, d.z), minf(1, dt * 7))
	elif L[i][4] == "hang" or L[i][4] == "towall":
		r.rotation.y = lerp_angle(r.rotation.y, 0.25, minf(1, dt * 5))
	else:
		r.rotation.y = lerp_angle(r.rotation.y, face, minf(1, dt * 4))
	P.animate(T, game.t_now, dt, mv, L[i][1] == "T" and st < L[i][3] - 0.5 and L[i][2] != "...", "give" if L[i][4] in ["hang", "towall"] and not mv else "")
	var dr: Node3D = game.doors["door"][0]
	dr.rotation.y = move_toward(dr.rotation.y, 1.32 if i >= 3 else 0.0, dt * 1.6)
	# duše
	ga = move_toward(ga, ga_to, dt * (0.45 if ga_to > 0 else 0.22))
	if L[i][4] == "rise":
		rise += dt * 0.32
	for s in [ema, voj]:
		s.show_a(ga * (0.92 + 0.08 * sin(game.t_now * 2.0)))
		s.light.light_energy = 0.22 * ga
		var go: bool = i >= 20
		var goal: Vector3 = (Vector3(1.55, 0, -0.35) if s == ema else Vector3(1.75, 0, 0.25)) if go else (Vector3(1.05, 0, -0.45) if s == ema else Vector3(0.75, 0, -1.3))
		s.position = s.position.lerp(goal + Vector3(rise * 1.2, rise * 0.8 + sin(game.t_now * 1.3) * 0.02, 0), minf(1, dt * 1.4))
		var look: Vector3 = (T.root.position if L[i][4] != "leave" else Vector3(6, 0, 0)) - s.position
		s.rotation.y = lerp_angle(s.rotation.y, atan2(look.x, look.z), minf(1, dt * 2.5))
	var a: Array = acts[ema]
	if a[1]:
		var w: float = 1.0 if L[i][4] in ["wave", "rise"] else 0.0
		var b: Vector3 = a[1].get_meta("r")
		a[1].rotation = a[1].rotation.lerp(b + Vector3(0, 0, (2.3 + sin(game.t_now * 7.0) * 0.3) * w), minf(1, dt * 5))
	# svítání
	dawn = move_toward(dawn, dawn_to, dt * 0.085)
	var e := dawn * dawn * (3.0 - 2.0 * dawn)
	sky.material_override.albedo_color.a = e
	sun.light_energy = 3.0 * e
	fill.light_energy = 0.6 * e + (0.55 if i >= 3 else 0.0)
	game.env.ambient_light_energy = lerpf(amb, 0.6, e)
	game.env.ambient_light_color = amb_c.lerp(Color("#ffd9b0"), e)
	game.rain_player.volume_db = lerpf(-16.0, -60.0, e)
	if dawn > 0.35 and hidden.is_empty():
		for m in game.room.find_children("*", "MeshInstance3D", true, false):
			if m.material_override in game.room.wet and m.visible:
				m.visible = false
				hidden.append(m)
	if shot != "black":
		var c: Array = SHOT[shot]
		var o := Vector3(sin(game.t_now * 0.5) * 0.015, sin(game.t_now * 0.7) * 0.012, 0)
		var push: Vector3 = (c[1] - c[0]).normalized() * minf(st, 6.0) * 0.012
		game.cam.position = c[0] + o + push
		game.cam.look_at(c[1] + o)

func _finish() -> void:
	done = true
	game.line = null
	game.st_set("v4_home", true)
	game.extra.unlock("home")
	game.scene_t = 0.0
## uklidí scénu (i při předčasném odchodu do menu)
func stop() -> void:
	for m in hidden:
		m.visible = true
	fill.queue_free()
	game.env.ambient_light_energy = amb
	game.env.ambient_light_color = amb_c
	game.rain_player.volume_db = -14
	game.lullaby.stop()
	game.cam.fov = 72
	queue_free()

func draw(h) -> void:
	var W: float = h.HW
	var H: float = h.HH
	if done:
		var a := clampf(game.scene_t / 1.6, 0, 1)
		h.rect(0, 0, W, H, "#0b0810")
		var iw := 640.0
		var ih := iw * 744 / 1024
		h.draw_texture_rect(game.extra._tex(), Rect2(W / 2 - iw / 2, 40, iw, ih), false, Color(1, 1, 1, a))
		h.save_()
		h.alpha = clampf((game.scene_t - 1.8) / 1.5, 0, 1)
		h.txt("Three names. One drawing. Nobody is missing anymore.", W / 2, 552, 22, "#ffe9c8", "center")
		h.alpha = clampf((game.scene_t - 3.6) / 1.2, 0, 1)
		h.vhs_title("THE END", W / 2, 612, 44, "center")
		h.restore_()
		if game.scene_t > 4.4:
			h.btn(W / 2 - 130, 640, 260, 50, "MENU", "menu", game.to_menu, true, 18)
		return
	if shot == "black":
		h.rect(0, 0, W, H, "#000000")
		var a2 := clampf(minf(st, L[i][3] - st) * 1.6, 0, 1)
		h.save_()
		h.alpha = a2
		h.txt(L[i][2], W / 2, H / 2, 26, "#e8e0f0", "center")
		h.restore_()
	else:
		h.vignette(0.7 - dawn * 0.35)
		h.rect(0, 0, W, 58, "#000000")
		h.rect(0, H - 58, W, 58, "#000000")
		var out := clampf((st - L[i][3] + 1.6) / 1.6, 0, 1) if i == L.size() - 1 else 0.0
		h.rect(0, 0, W, H, Color(0, 0, 0, maxf(fade, out)))
		h.subs()
	h.big_btn(W - 200, 10, 176, 38, "SKIP ▶", "hskip", _finish, true, 16, true)
