extends CanvasLayer
## Načítací obrazovka NaV2: spálené pódium, postavy se střídají ve tmě, popel, ukazatel a rady. Klepnutím se přeskočí.
const N := 4
const DUR := 7.0
const CAP := ["BURNT VOXIE", "SHADOW COCOA", "BROKEN SQUIRM", "BEFORE ASSEMBLY"]
const TIPS := ["Voxie only fears the light. Hold the flashlight on him.", "She drains your battery. Shine at her and she will leave a hint.", "Squirm follows sound. Lure him away from the right door.", "The computer runs on a battery. Every camera costs power."]
var t := 0.0
var c: Control
var im := []
var ash := []
var font: Font
var dark: Font

func _ready() -> void:
	layer = 100
	for i in N: im.append(load("res://loading/load_%d.jpg" % i))
	for i in 70: ash.append([randf(), randf(), randf_range(0.02, 0.09), randf_range(1.5, 4.5), randf() * TAU])
	var hud = get_parent().get("hud")
	font = hud.font if hud and hud.get("font") else ThemeDB.fallback_font
	c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_paint)
	add_child(c)

func _process(dt: float) -> void:
	t += minf(dt, 0.1)
	if t > DUR + 0.6:
		queue_free()
		return
	c.queue_redraw()

func _tx(s: String, p: Vector2, sz: float, col: Color, k: float, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * k)).x
	var q := p * k - Vector2(w if al == HORIZONTAL_ALIGNMENT_RIGHT else 0.0, 0)
	c.draw_string(font, q + Vector2(2, 2) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * k), Color(0.3, 0, 0, col.a))
	c.draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * k), col)

func _paint() -> void:
	var V := c.size
	var k := V.y / 720.0
	var W := V.x / k
	var out := clampf((DUR + 0.6 - t) / 0.6, 0, 1)       # na konci se rozplyne do menu
	c.draw_rect(Rect2(Vector2.ZERO, V), Color(0.015, 0.0, 0.0, out))
	var seg := DUR / N
	var i := mini(N - 1, int(t / seg))
	var u := t - i * seg
	var a := clampf(u / 0.25, 0, 1) * clampf((seg - u) / 0.2, 0, 1) if i < N - 1 else clampf(u / 0.25, 0, 1)
	if (u < 0.35 and int(u * 34) % 3 == 0) or randf() < 0.02: a *= 0.25      # blikne jako zářivka
	var z := 1.04 + u * 0.035
	var sz := Vector2(V.y * 16.0 / 9.0, V.y) * z
	if sz.x < V.x: sz *= V.x / sz.x
	c.draw_texture_rect(im[i], Rect2((V - sz) / 2 + Vector2(randf() - 0.5, randf() - 0.5) * 2.0 * k, sz), false, Color(1, 0.86, 0.82, a * out))
	for q in 30: c.draw_rect(Rect2(q * V.x * 0.018, 0, V.x * 0.018 + 1, V.y), Color(0.015, 0, 0, 0.88 * (1.0 - q / 30.0) * out))
	for q in 12: c.draw_rect(Rect2(0, V.y - (q + 1) * 20 * k, V.x, 20 * k), Color(0.015, 0, 0, 0.75 * (1.0 - q / 12.0) * out))
	for e in ash:
		var y: float = fposmod(e[1] - t * e[2], 1.0)
		var x: float = e[0] + sin(t * 0.8 + e[4]) * 0.02
		c.draw_rect(Rect2(x * V.x, y * V.y, e[3] * k, e[3] * k), Color(1, 0.35 + 0.3 * sin(t * 5 + e[4]), 0.1, 0.75 * y * out))
	var y0 := 0.0
	while y0 < V.y:
		c.draw_rect(Rect2(0, y0, V.x, k), Color(0, 0, 0, 0.25 * out))
		y0 += 4 * k
	_tx("7 NIGHTS AT", Vector2(56, 250), 34, Color(1, 0.6, 0.6, out), k)
	_tx("VOXIE'S #2", Vector2(54, 322), 74, Color(1, 0.16, 0.16, out), k)
	c.draw_rect(Rect2(58 * k, 344 * k, 420 * k, 3 * k), Color(1, 0.16, 0.16, out))
	_tx(CAP[i], Vector2(W - 50, 70), 24, Color(1, 0.75, 0.75, a * out), k, HORIZONTAL_ALIGNMENT_RIGHT)
	_tx("TIP: " + TIPS[i], Vector2(58, 612), 19, Color(0.95, 0.9, 0.9, out), k)
	var f := clampf(t / DUR, 0, 1)
	f = floorf(f * 40.0) / 40.0
	c.draw_rect(Rect2(58 * k, 640 * k, (W - 116) * k, 18 * k), Color(0.48, 0, 0, out), false, 2 * k)
	for q in int(f * 40): c.draw_rect(Rect2((62 + q * (W - 124) / 40.0) * k, 644 * k, ((W - 124) / 40.0 - 3) * k, 10 * k), Color(1, 0.16, 0.16, out))
	_tx("LOADING THE RUINS" + ".".repeat(int(t * 3) % 4), Vector2(58, 688), 16, Color(1, 0.5, 0.5, out), k)
	_tx("tap to skip", Vector2(W - 58, 688), 14, Color(0.6, 0.45, 0.45, out), k, HORIZONTAL_ALIGNMENT_RIGHT)

func _input(e: InputEvent) -> void:
	if t > 1.0 and t < DUR and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed)):
		t = DUR
	get_viewport().set_input_as_handled()
