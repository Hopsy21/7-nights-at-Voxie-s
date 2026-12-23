extends CanvasLayer
## Animované intro studia Fun Factory Interactive; po něm navazuje loading.gd. Klepnutím se přeskočí.
const DUR := 5.6
const P := Color(1.0, 0.2, 0.7)
const T := Color(0.2, 0.92, 1.0)
const GO := Color(1.0, 0.82, 0.25)
var t := 0.0
var im := {}
var c: Control
var sparks := []
var done := {}
var snd: AudioStreamPlayer

func _ready() -> void:
	layer = 101
	for n in ["gear1", "gear2", "head", "text"]: im[n] = load("res://loading/ffi_%s.png" % n)
	c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_paint)
	add_child(c)
	snd = AudioStreamPlayer.new()
	snd.max_polyphony = 4
	add_child(snd)

func _once(k: String, at: float, sfx: String, db := -4.0) -> bool:
	if t < at or done.has(k): return false
	done[k] = true
	var p := "res://sfx/%s.wav" % sfx
	if ResourceLoader.exists(p):
		snd.stream = load(p); snd.volume_db = db; snd.play()
	return true

func _burst(p: Vector2, n: int, v: float) -> void:
	for i in n:
		var a := randf() * TAU
		sparks.append([p, Vector2(cos(a), sin(a) - 0.5) * v * randf_range(0.3, 1.0), randf_range(0.35, 0.9), [P, T, GO][randi() % 3]])

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	if _once("spin", 0.05, "servo", -10): pass
	if _once("hit", 0.75, "clank" if ResourceLoader.exists("res://sfx/clank.wav") else "spark"): _burst(Vector2(-118, -70), 26, 520); _burst(Vector2(118, -70), 26, 520)
	if _once("head", 1.15, "click", 0): _burst(Vector2(0, -90), 34, 640)
	if _once("text", 1.6, "spark", -8): pass
	if _once("chime", 2.75, "chime", -6): _burst(Vector2(0, 235), 30, 420)
	if t > 0.8 and t < 4.7 and randf() < dt * 5: _burst(Vector2([-140, 140][randi() % 2], -35), 3, 260)
	for s in sparks:
		s[0] += s[1] * dt; s[1] += Vector2(0, 900) * dt; s[2] -= dt
	sparks = sparks.filter(func(s): return s[2] > 0)
	c.queue_redraw()
	if t > DUR:
		get_parent().add_child(preload("res://scripts/loading.gd").new())
		queue_free()

func _spr(n: String, p: Vector2, s: float, rot: float, a: float, sq := Vector2.ONE, mod := Color.WHITE) -> void:
	c.draw_set_transform_matrix(base * Transform2D(rot, sq, 0, p))
	c.draw_texture_rect(im[n], Rect2(-s / 2, -s / 2, s, s), false, Color(mod, a))

func _back(x: float) -> float:   # přestřelení na konci pohybu
	x = clampf(x, 0, 1) - 1.0
	return 1.0 + 2.7 * x * x * x + 1.7 * x * x

var base := Transform2D()
func _paint() -> void:
	var V := c.size
	var k := V.y / 720.0
	base = Transform2D(0, Vector2(k, k), 0, V / 2)
	c.draw_set_transform_matrix(Transform2D())
	c.draw_rect(Rect2(Vector2.ZERO, V), Color("#07030d"))
	var fo := clampf((DUR - t) / 0.5, 0, 1)
	var sh := maxf(0.0, 1.0 - absf(t - 0.8) * 7.0) + maxf(0.0, 1.0 - absf(t - 1.2) * 7.0)
	if sh > 0: base = base.translated_local(Vector2(randf() - 0.5, randf() - 0.5) * 16.0 * sh)
	c.draw_set_transform_matrix(base)
	# paprsky za ozubeným kolem
	var g := clampf((t - 0.75) / 0.5, 0, 1) * fo
	for i in 14:
		var a := i * TAU / 14 + t * 0.18
		var o := Vector2(0, -90)
		c.draw_polygon(PackedVector2Array([o, o + Vector2(cos(a - 0.09), sin(a - 0.09)) * 900, o + Vector2(cos(a + 0.09), sin(a + 0.09)) * 900]), PackedColorArray([Color(P if i % 2 else T, 0.20 * g), Color(P, 0), Color(P, 0)]))
	for i in 7: c.draw_circle(Vector2(0, -90), 150 + i * 34, Color(P, 0.028 * g))
	# kola: velké 12 zubů, malá 9 zubů → otáčejí se 12:9 a zapadají do sebe
	var rot := t * 0.9 + 3.0 * pow(maxf(0.0, 1.0 - t / 0.9), 2.0)
	var pop := _back(t / 0.75)
	var sl := 1.0 - pow(1.0 - clampf(t / 0.75, 0, 1), 3.0)
	var bump := 1.0 + 0.05 * maxf(0.0, 1.0 - absf(t - 1.25) * 5.0)
	_spr("gear2", Vector2(lerpf(-900, -212, sl), 20), 205, -rot * 12.0 / 9.0 + 0.23, fo)
	_spr("gear2", Vector2(lerpf(900, 212, sl), 20), 205, -rot * 12.0 / 9.0 + 0.55, fo)
	_spr("gear1", Vector2(0, -90), 350 * maxf(0.0, pop) * bump, rot, fo)
	# Voxie vyskočí zevnitř, kývá se a na chvíli se nakloní k divákovi
	if t > 1.05:
		var h := _back((t - 1.05) / 0.45)
		var sq := Vector2(1.0 + 0.10 * sin(t * 26) * maxf(0.0, 1.0 - (t - 1.05) / 0.7), 1.0)
		sq.y = 2.0 - sq.x
		var wink := 1.0 + 0.16 * exp(-pow((t - 3.3) * 4.0, 2.0))
		_spr("head", Vector2(0, -90 + 5 * sin(t * 3.2)), 232 * maxf(0.0, h) * wink, 0.07 * sin(t * 2.6), fo, sq)
	# název se odkrývá zleva doprava za jiskřícím hořákem, neon poblikává
	var W := 720.0
	var H: float = W * im.text.get_height() / im.text.get_width()
	var y := 92.0
	var f := clampf((t - 1.6) / 0.95, 0, 1)
	var f2 := clampf((t - 2.45) / 0.45, 0, 1)
	var fl := 0.35 if (t < 3.0 and randf() < 0.16) or randf() < 0.012 else 1.0
	c.draw_set_transform_matrix(base)
	var I := Vector2(im.text.get_size())
	var gl := (randf() - 0.5) * 14.0 if (t > 2.5 and t < 2.75) or t > DUR - 0.35 else 0.0
	for pass_ in ([[-4.0, Color(1, 0.2, 0.7, 0.5)], [4.0, Color(0.2, 0.9, 1, 0.5)], [0.0, Color.WHITE]] if absf(gl) > 0.1 else [[0.0, Color.WHITE]]):
		var col: Color = pass_[1]
		col.a *= fl * fo
		c.draw_texture_rect_region(im.text, Rect2(-W / 2 + gl + pass_[0], y, W * f, H * 0.68), Rect2(0, 0, I.x * f, I.y * 0.68), col)
		c.draw_texture_rect_region(im.text, Rect2(-W / 2 * f2 + gl + pass_[0], y + H * 0.68, W * f2, H * 0.32), Rect2(I.x * (0.5 - f2 / 2), I.y * 0.68, I.x * f2, I.y * 0.32), col)
	if f > 0 and f < 1:
		var hx := -W / 2 + W * f
		c.draw_rect(Rect2(hx - 2, y + 26, 4, H * 0.58), Color(1, 1, 1, 0.9))
		c.draw_circle(Vector2(hx, y + H * 0.32), 26 + randf() * 14, Color(GO, 0.25))
		if randf() < 0.8: _burst(Vector2(hx, y + H * (0.15 + 0.45 * randf())), 3, 300)
	# odlesk přejede přes nápis
	var gx := (t - 3.2) / 0.7
	if gx > 0 and gx < 1:
		var x := -W / 2 + W * gx
		c.draw_polygon(PackedVector2Array([Vector2(x, y + 25), Vector2(x + 46, y + 25), Vector2(x + 14, y + H * 0.64), Vector2(x - 32, y + H * 0.64)]), PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)]))
	for s in sparks:
		c.draw_line(s[0], s[0] - s[1] * 0.022, Color(s[3], minf(1.0, s[2] * 2.2) * fo), 3.0)
	c.draw_set_transform_matrix(Transform2D())
	if t > 0.72 and t < 0.95: c.draw_rect(Rect2(Vector2.ZERO, V), Color(1, 0.8, 0.95, (0.95 - t) * 1.6))
	var y0 := 0.0
	while y0 < V.y:
		c.draw_rect(Rect2(0, y0, V.x, k), Color(0, 0, 0, 0.22))
		y0 += 4 * k
	var pr := fposmod(t * 0.27, 1.3) * V.y
	c.draw_rect(Rect2(0, pr, V.x, 46 * k), Color(1, 1, 1, 0.016))

func _input(e: InputEvent) -> void:
	if t > 0.8 and t < DUR - 0.4 and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed)):
		t = DUR - 0.4
	get_viewport().set_input_as_handled()
