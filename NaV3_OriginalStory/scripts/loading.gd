extends CanvasLayer
## Načítací obrazovka NaV3: Frights & Hides, popel, kouř a zelené světlo. Klepnutím se přeskočí.
const N := 4
const DUR := 7.0
const CAP := ["HOLLOW HARE", "BROKEN VOXIE", "SHADOW D.", "TOMAS KROUPA"]
const TIPS := ["Three flashes of light and the rabbit runs away.", "When Voxie calls on the last night, look at CAM 04.", "If something stands in the corner, look somewhere else.", "No report, no pay. Type while the rabbit is far away."]
const BG := Color(0.0, 0.03, 0.01)
const MAIN := Color(0.29, 0.88, 0.35)
const SOFT := Color(1.0, 0.82, 0.24)
var t := 0.0
var c: Control
var im := []
var ash := []
var font: Font
var logo: Texture2D
var bolt := 0.0
var next := 1.1


func _ready() -> void:
	layer = 100
	for i in N: im.append(load("res://loading/load_%d.jpg" % i))
	logo = load("res://loading/logo3.png")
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
	c.draw_string(font, q + Vector2(2, 2) * k, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * k), Color(MAIN.darkened(0.75), col.a))
	c.draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * k), col)

func _paint() -> void:
	var V := c.size
	var k := V.y / 720.0
	var W := V.x / k
	var out := clampf((DUR + 0.6 - t) / 0.6, 0, 1)       # na konci se rozplyne do menu
	c.draw_rect(Rect2(Vector2.ZERO, V), Color(BG, out))
	var seg := DUR / N
	var i := mini(N - 1, int(t / seg))
	var u := t - i * seg
	var a := clampf(u / 0.25, 0, 1) * clampf((seg - u) / 0.2, 0, 1) if i < N - 1 else clampf(u / 0.25, 0, 1)
	if (u < 0.35 and int(u * 34) % 3 == 0) or randf() < 0.02: a *= 0.25      # blikne jako zářivka
	var z := 1.04 + u * 0.035
	var sz := Vector2(V.y * 16.0 / 9.0, V.y) * z
	if sz.x < V.x: sz *= V.x / sz.x
	c.draw_texture_rect(im[i], Rect2((V - sz) / 2 + Vector2(randf() - 0.5, randf() - 0.5) * 2.0 * k, sz), false, Color(1.0 + bolt * 0.5, 1.0 + bolt * 0.5, 1.0 + bolt * 0.7, a * out))
	for q in 30: c.draw_rect(Rect2(q * V.x * 0.018, 0, V.x * 0.018 + 1, V.y), Color(BG, 0.88 * (1.0 - q / 30.0) * out))
	for q in 12: c.draw_rect(Rect2(0, V.y - (q + 1) * 20 * k, V.x, 20 * k), Color(BG, 0.75 * (1.0 - q / 12.0) * out))
	# blesk: zbělá okno i pokoj, pak doznívá
	if t > next:
		bolt = 1.0
		next = t + randf_range(1.3, 3.0)
	bolt = maxf(0.0, bolt - 0.045)
	var fl: float = bolt * (0.5 + 0.5 * absf(sin(bolt * 17.0)))
	c.draw_rect(Rect2(Vector2.ZERO, V), Color(0.6, 1.0, 0.55, 0.10 * fl * out))
	for e in ash:        # žhavý popel stoupá
		var y: float = fposmod(e[1] - t * e[2] * 1.6, 1.0)
		var x: float = fposmod(e[0] + sin(t * 1.3 + e[4]) * 0.012, 1.0)
		var g: float = 0.4 + 0.6 * absf(sin(t * 3.0 + e[4]))
		c.draw_circle(Vector2(x * V.x, y * V.y), e[3] * 0.62 * k, Color(1.0, 0.45 + 0.3 * g, 0.12, 0.75 * g * minf(1.0, y * 3.0) * out))
	var y0 := 0.0
	while y0 < V.y:
		c.draw_rect(Rect2(0, y0, V.x, k), Color(0, 0, 0, 0.25 * out))
		y0 += 4 * k
	var lw := 560.0 * (1.0 + 0.012 * sin(t * 2.0))
	var lh: float = lw * logo.get_height() / logo.get_width()
	c.draw_texture_rect(logo, Rect2((300 - lw / 2) * k, (285 - lh / 2) * k, lw * k, lh * k), false, Color(1, 1, 1, out * (0.55 if randf() < 0.015 else 1.0)))
	_tx(CAP[i], Vector2(W - 50, 70), 24, Color(SOFT, a * out), k, HORIZONTAL_ALIGNMENT_RIGHT)
	_tx("TIP: " + TIPS[i], Vector2(58, 612), 19, Color(1, 1, 1, out), k)
	var f := clampf(t / DUR, 0, 1)
	f = floorf(f * 40.0) / 40.0
	c.draw_rect(Rect2(58 * k, 640 * k, (W - 116) * k, 18 * k), Color(MAIN.darkened(0.5), out), false, 2 * k)
	for q in int(f * 40): c.draw_rect(Rect2((62 + q * (W - 124) / 40.0) * k, 644 * k, ((W - 124) / 40.0 - 3) * k, 10 * k), Color(MAIN, out))
	_tx("OPENING FRIGHTS & HIDES" + ".".repeat(int(t * 3) % 4), Vector2(58, 688), 16, Color(SOFT, out), k)
	_tx("tap to skip", Vector2(W - 58, 688), 14, Color(SOFT.darkened(0.4), out), k, HORIZONTAL_ALIGNMENT_RIGHT)

func _input(e: InputEvent) -> void:
	if t > 1.0 and t < DUR and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventKey and e.pressed)):
		t = DUR
	get_viewport().set_input_as_handled()
