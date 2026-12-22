extends Control
## HUD Remasteru – port 2D kreslení (drawHUD, menu, kamery, minihry, extras, DEV) a dotykového ovládání.

var game
const HH := 720.0
var HW = 1280.0
var HK = 1.0
var font: Font
var buttons = []
var hover_btn = null
var alpha = 1.0
var xf = Transform2D.IDENTITY
var xf_stack = []
var noise_frames = []
var scan_tex: ImageTexture
var vig_tex: GradientTexture2D
var EX = {"song": 0, "page": "chars", "idx": 0, "rot": 0.0, "scare": -1.0, "room": null}
var M = null
var news_secret = false
var bsod = {"kind": "voxie", "t": 0.0}
var tint_k = 0.0
var drag = null
var touches = {}
var dev_fps = 60
var dev_fpsT = 0.0
var dev_frames = 0
var NEWS_WIN = []
var news_img = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = game.make_font()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for f in 5:
		var img = Image.create(320, 180, false, Image.FORMAT_RGBA8)
		for y in 180:
			for x in 320:
				var v = randf()
				img.set_pixel(x, y, Color(v, v, v, 1))
		noise_frames.append(ImageTexture.create_from_image(img))
	var s = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	s.fill(Color(0, 0, 0, 0))
	for x in 4:
		s.set_pixel(x, 0, Color(0, 0, 0, 0.35))
		s.set_pixel(x, 2, Color(0, 0, 0, 0.35))
	scan_tex = ImageTexture.create_from_image(s)
	vig_tex = GradientTexture2D.new()
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(1.15, 0.5)
	vig_tex.width = 256
	vig_tex.height = 256
	var g = Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_offset(0, 200.0 / (1280 * 0.65))
	g.set_color(1, Color(0, 0, 0, 1))
	vig_tex.gradient = g
	# deterministické okna hořící budovy (NEWS_R se seedem 614)
	var sd = 614
	for i in 14:
		sd = (sd * 16807) % 2147483647
		NEWS_WIN.append(sd / 2147483647.0)

# ====================================================================
#  KRESLICÍ POMŮCKY (rect/rr/txt/neon/wrap/noise/scanlines/vignette)
# ====================================================================
func _apply() -> void:
	draw_set_transform_matrix(Transform2D().scaled(Vector2(HK, HK)) * xf)
func save_() -> void:
	xf_stack.append([xf, alpha])
func restore_() -> void:
	var s = xf_stack.pop_back()
	xf = s[0]
	alpha = s[1]
	_apply()
func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0, Vector2(x, y))
	_apply()
func scale_(sx: float, sy: float) -> void:
	xf = xf * Transform2D().scaled(Vector2(sx, sy))
	_apply()
func rotate_(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)
	_apply()

func C(c) -> Color:
	var col: Color = c if c is Color else (Color(c) if c is String else Color("#ffd2b0"))
	if tint_k > 0:
		col = Color(col.r * (1 - tint_k), col.g * (1 - tint_k), col.b * (1 - tint_k), col.a)
	col.a *= alpha
	return col

func rect(x: float, y: float, w: float, h: float, c) -> void:
	draw_rect(Rect2(x, y, w, h), C(c))
func px(x: float, y: float, w: float, h: float, c) -> void:
	draw_rect(Rect2(round(x), round(y), w, h), C(c))

func rr(x: float, y: float, w: float, h: float, r: float, fill, stroke = null, lw := 2.0) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = C(fill) if fill != null else Color(0, 0, 0, 0)
	sb.set_corner_radius_all(int(r))
	sb.anti_aliasing = true
	if stroke != null:
		sb.border_color = C(stroke)
		sb.set_border_width_all(int(lw))
		sb.draw_center = fill != null
	draw_style_box(sb, Rect2(x, y, w, h))

func tw(s: String, size: float) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	var w = tw(s, size)
	var xx = x
	if align == "center":
		xx = x - w / 2
	elif align == "right":
		xx = x - w
	draw_string(font, Vector2(xx, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), C(col))

func neon(s: String, x: float, y: float, size: float, col, blur := 18.0, align := "center") -> void:
	vhs_title(s, x, y, size, align, col)

func wrapt(s: String, max_w: float, size: float) -> Array:
	var lines = []
	var line = ""
	for w in s.split(" "):
		var t: String = line + " " + w if line != "" else w
		if tw(t, size) > max_w and line != "":
			lines.append(line)
			line = w
		else:
			line = t
	if line != "":
		lines.append(line)
	return lines

func circle(x: float, y: float, r: float, c) -> void:
	draw_circle(Vector2(x, y), r, C(c))
func ring(x: float, y: float, r: float, c, lw: float) -> void:
	draw_arc(Vector2(x, y), r, 0, TAU, 64, C(c), lw, true)
func line(x0: float, y0: float, x1: float, y1: float, c, lw: float) -> void:
	draw_line(Vector2(x0, y0), Vector2(x1, y1), C(c), lw, true)

func noise(a: float) -> void:
	if a <= 0:
		return
	draw_texture_rect(noise_frames[randi() % 5], Rect2(0, 0, HW, HH), false, Color(1, 1, 1, minf(1, a) * alpha))
func scanlines() -> void:
	draw_texture_rect(scan_tex, Rect2(0, 0, HW, HH), true, Color(1, 1, 1, alpha))
func vignette(a: float) -> void:
	draw_texture_rect(vig_tex, Rect2(0, 0, HW, HH), false, Color(1, 1, 1, a * alpha))

static func hsl(h: float, s: float, l: float) -> Color:
	h = fposmod(h, 360.0) / 360.0
	var q = l * (1 + s) if l < 0.5 else l + s - l * s
	var p = 2 * l - q
	var f = func(t: float) -> float:
		t = fposmod(t, 1.0)
		if t < 1.0 / 6: return p + (q - p) * 6 * t
		if t < 0.5: return q
		if t < 2.0 / 3: return p + (q - p) * (2.0 / 3 - t) * 6
		return p
	return Color(f.call(h + 1.0 / 3), f.call(h), f.call(h - 1.0 / 3))

func add_btn(x: float, y: float, w: float, h: float, id: String, cb: Callable) -> void:
	var p = xf * Vector2(x, y)
	var q = xf * Vector2(x + w, y + h)
	buttons.append({"x": p.x, "y": p.y, "w": q.x - p.x, "h": q.y - p.y, "id": id, "cb": cb})

func big_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, enabled := true, size := 22.0, center := false) -> void:
	var hov = hover_btn == id and enabled
	rect(x, y, w, h, Color(0.12, 0.03, 0.18, 0.7 if hov else 0.5))
	var bc: Color = Color("#ff4fd8") if hov else (Color(0.85, 0.85, 0.85, 0.9) if enabled else Color(0.35, 0.35, 0.35, 0.8))
	draw_rect(Rect2(x, y, w, h), C(bc), false, 2.0)
	if hov:
		rect(x - 6, y, 6, h, "#5ff2ee")
	while size > 9 and tw(label, size) > w - 24:
		size -= 1
	var col = ("#ff4fd8" if hov else "#f2f2f2") if enabled else "#6a6a6a"
	if center or w < 120:
		txt(label, x + w / 2, y + h / 2 + size * 0.36, size, col, "center")
	else:
		txt(label, x + 24, y + h / 2 + size * 0.36, size, col)
	if enabled:
		add_btn(x, y, w, h, id, cb)

# VHS nadpis: tyrkysová výplň s růžovým posunem
func vhs_title(s: String, x: float, y: float, size: float, align := "left", col = "#ff4fd8") -> void:
	var a0 = alpha
	alpha *= 0.85
	txt(s, x + 4, y + 3, size, "#5ff2ee", align)
	alpha = a0
	txt(s, x, y, size, col, align)
	alpha *= 0.25
	txt(s, x - 1, y - 1, size, "#ffffff", align)
	alpha = a0

func vhs_line(x: float, y: float, w: float) -> void:
	rect(x, y, w, 3, "#ff4fd8")
	rect(x + 4, y + 4, w, 2, "#5ff2ee")

# PLAY ▶ / SP časový kód v rohu
func vhs_osd(t: float, label := "PLAY ▶", y0 := 62.0) -> void:
	var s: int = int(t)
	var tc = "SP  %d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	vhs_text(label, HW - 230, y0, 30)
	vhs_text(tc, HW - 230, y0 + 36, 24)

func vhs_text(s: String, x: float, y: float, size: float, align := "left") -> void:
	var a0 = alpha
	alpha *= 0.7
	txt(s, x + 2, y, size, "#ff4fd8", align)
	txt(s, x - 2, y, size, "#3ff0ff", align)
	alpha = a0
	txt(s, x, y, size, "#ffffff", align)

# řádek nastavení:  LABEL   <  [slider/hodnota]  >
func opt_row(y: float, label: String, val: String, frac: float, id: String, minus: Callable, plus: Callable) -> void:
	var x = 100.0
	var w = 900.0
	var hov = hover_btn != null and String(hover_btn).begins_with(id)
	if hov:
		rect(x, y, w, 70, Color(0.16, 0.04, 0.22, 0.75))
		draw_rect(Rect2(x, y, w, 70), C("#ff4fd8"), false, 2.0)
		rect(x - 6, y, 6, 70, "#5ff2ee")
	txt(label, x + 36, y + 44, 22, "#f2f2f2")
	txt("<", x + 470, y + 46, 30, "#ffffff", "center")
	txt(">", x + 860, y + 46, 30, "#ffffff", "center")
	add_btn(x + 440, y, 60, 70, id + "-", minus)
	add_btn(x + 830, y, 60, 70, id + "+", plus)
	add_btn(x, y, 440, 70, id + "_row", plus)
	if frac >= 0:
		rect(x + 520, y + 33, 220, 5, "#555555")
		rect(x + 520, y + 33, 220 * frac, 5, "#ff4fd8")
		circle(x + 520 + 220 * frac, y + 35, 13, "#ff4fd8")
		txt(val, x + 815, y + 46, 22, "#ffffff", "right")
	else:
		txt(val, x + 665, y + 46, 24, "#ffffff", "center")

func vhs_bg(a := 0.6) -> void:
	rect(0, 0, HW, HH, Color(0, 0, 0, a))

func round_btn(x: float, y: float, r: float, on: bool, on_col: String, off_col: String, label: String, id: String, cb: Callable) -> void:
	var hov = hover_btn == id
	var sz = r * 2 + 16
	rect(x - sz / 2, y - sz / 2, sz, sz, Color(0.12, 0.03, 0.18, 0.7))
	draw_rect(Rect2(x - sz / 2, y - sz / 2, sz, sz), C("#ff4fd8" if hov else "#d8d8d8"), false, 2.0)
	var c = Color(on_col if on else off_col)
	if on:
		for i in 3:
			rect(x - r + 4 - i * 3, y - r + 4 - i * 3, r * 2 - 8 + i * 6, r * 2 - 8 + i * 6, Color(c.r, c.g, c.b, 0.12))
	rect(x - r + 8, y - r + 8, r * 2 - 16, r * 2 - 16, c)
	vhs_text(label, x, y + r + 30, 15, "center")
	add_btn(x - sz / 2, y - sz / 2, sz, sz + 30, id, cb)

func draw_gear(cx: float, cy: float, r: float, teeth: int, rot: float, col: String) -> void:
	var pts := PackedVector2Array()
	for i in teeth * 4:
		var a = rot + TAU * i / (teeth * 4.0)
		var rr2 = r * (1.18 if (i % 4) in [1, 2] else 1.0)
		pts.append(Vector2(cx + cos(a) * rr2, cy + sin(a) * rr2))
	var c := C(col)
	draw_set_transform_matrix(xf)
	draw_colored_polygon(pts, c)
	circle(cx, cy, r * 0.78, "#0d0716")

func draw_studio(t: float) -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#07040c")
	var a0 = alpha
	alpha = clampf(minf(st * 1.6, (5.2 - st) * 1.6), 0, 1)
	var cx = HW / 2.0
	var cy = HH / 2.0 - 70
	var pop = ease(clampf(st / 0.7, 0, 1), 0.3)
	var gr = 120.0 * (0.6 + 0.4 * pop)
	# záře
	for i in 6:
		circle(cx, cy, gr * (1.5 + i * 0.25), Color(1, 0.31, 0.85, 0.035))
	draw_gear(cx, cy, gr, 12, st * 0.35, "#ff4fd8")
	draw_gear(cx + gr * 1.05, cy + gr * 0.72, gr * 0.36, 8, -st * 0.98 + 0.2, "#5ff2ee")
	draw_logo(cx - gr * 0.62, cy - gr * 0.62, gr * 1.24, false)
	# text s VHS posunem
	var gl = (randf() - 0.5) * 10 if st < 1.2 and randf() < 0.3 else 0.0
	var ty = cy + gr + 90
	txt("FUN FACTORY", cx + gl - 3, ty, 64, Color(1, 0.31, 0.85, 0.7), "center")
	txt("FUN FACTORY", cx + gl + 3, ty, 64, Color(0.37, 0.95, 0.93, 0.7), "center")
	txt("FUN FACTORY", cx + gl, ty, 64, "#ffe46b", "center")
	var sub = "I N T E R A C T I V E"
	var n = int(clampf((st - 0.9) / 1.2, 0, 1) * sub.length())
	txt(sub.substr(0, n), cx, ty + 50, 26, "#ffffff", "center")
	rect(cx - 260, ty + 70, 520 * clampf((st - 1.2) / 1.0, 0, 1), 3, "#ff4fd8")
	alpha = a0
	if st > 5.4:
		game.scene_ = "warning"
		game.scene_t = 0.0

func draw_logo(x: float, y: float, s: float, ring_ := true) -> void:
	var u = s / 16
	var R = func(a: float, b: float, w: float, h: float, col: String): rect(x + a * u, y + b * u, w * u, h * u, col)
	if ring_:
		var cc = Vector2(x + s / 2, y + s / 2)
		for i in 4:
			draw_arc(cc, s * 0.47, 0, TAU, 96, C(Color(1, 0.17, 0.84, 0.18)), s * 0.045 + (4 - i) * 4, true)
		draw_arc(cc, s * 0.47, 0, TAU, 96, C("#ff2bd6"), s * 0.045, true)
		draw_arc(cc, s * 0.42, 0, TAU, 96, C("#7ff4ff"), s * 0.015, true)
	R.call(2.6, 2.4, 3.2, 3.2, "#5a3716"); R.call(10.2, 2.4, 3.2, 3.2, "#5a3716"); R.call(3.4, 3.2, 1.6, 1.6, "#e88aa0"); R.call(11, 3.2, 1.6, 1.6, "#e88aa0")
	R.call(3, 4.4, 10, 8.6, "#8a5a2b"); R.call(3, 4.4, 10, 1, "#a8703a"); R.call(12, 4.4, 1, 8.6, "#6a4220")
	R.call(4.4, 6.6, 2.6, 2.6, "#f2f2ea"); R.call(9, 6.6, 2.6, 2.6, "#f2f2ea"); R.call(5.4, 7.4, 1.2, 1.4, "#111111"); R.call(10, 7.4, 1.2, 1.4, "#111111")
	R.call(5.6, 9.6, 4.8, 2.8, "#d6a064"); R.call(7.1, 9.8, 1.8, 1.1, "#2a1608"); R.call(6.4, 11.6, 3.2, 0.5, "#5a3716")
	R.call(4.8, 13.2, 2.8, 1.8, "#ff2bd6"); R.call(8.4, 13.2, 2.8, 1.8, "#ff2bd6"); R.call(7.4, 13.5, 1.2, 1.2, "#b0108f")

# ====================================================================
#  HLAVNÍ KRESLENÍ
# ====================================================================
func _draw() -> void:
	var vs = get_viewport_rect().size
	HW = maxf(960.0, HH * vs.x / vs.y)
	HK = minf(vs.y / HH, vs.x / HW)
	buttons = []
	xf = Transform2D.IDENTITY
	xf_stack = []
	alpha = 1.0
	_apply()
	var g = game
	var t: float = g.t_now
	var sc: String = g.scene_
	if sc in ["bsod", "eggend", "dayend", "loading", "intro", "dead", "win", "ending", "mini", "secret", "news"]:
		rect(0, 0, HW, HH, "#000000")
	if sc == "loading":
		pass
	elif sc == "menu":
		draw_menu(t)
	elif sc == "studio":
		draw_studio(t)
	elif sc == "warning":
		draw_warning(t)
	elif sc == "settings":
		draw_settings(t)
	elif sc == "padset":
		draw_padset(t)
	elif sc == "intro":
		draw_intro()
	elif sc == "play":
		var G = g.G
		if G.camA > 0 and G.camA < 1 and not G.get("pc", false):
			var y = HH * (1 - G.camA)
			rr(60, y + 20, HW - 120, HH, 24, "#1b1b1f")
			rect(90, y + 50, HW - 180, HH, "#000000")
			txt("VOXIE-CAM", HW / 2, y + 90, 22, "#5dff8a", "center")
		if g.roam.on:
			draw_roam_hud(t)
		else:
			draw_hud(t)
		pizza_hud(t)
		draw_dev(t)
	elif sc == "mini":
		draw_mini(t)
	elif sc == "scare" and g.scare_kind == "dark":
		noise(0.2 + randf() * 0.2)
		if g.scare_t > 1.0:
			rect(0, 0, HW, HH, Color(0, 0.35, 0.08, 0.55) if int(floor(g.scare_t * 14)) % 2 else Color(0, 0, 0, 0.95))
	elif sc == "scare":
		if g.scare_t < 0.05:
			rect(0, 0, HW, HH, "#ffffff")
		noise(0.12 + randf() * 0.15)
		if g.scare_t > 1.0:
			rect(0, 0, HW, HH, Color(1, 0, 0, 0.75) if int(floor(g.scare_t * 20)) % 2 else Color(0, 0, 0, 0.9))
	elif sc == "news":
		draw_news(t)
	elif sc == "custom":
		draw_custom(t)
	elif sc == "extras":
		draw_extras(t)
	elif sc == "devmenu":
		draw_dev_menu(t)
	elif sc == "secret":
		draw_secret()
	elif sc == "bsod":
		draw_bsod()
	elif sc == "eggend":
		draw_eggend(t)
	elif sc == "dayend":
		draw_dayend()
	elif sc == "dead":
		draw_dead()
	elif sc == "win":
		draw_win()
	elif sc == "ending":
		draw_ending()
	if g.tcard != null:
		draw_tcard(g.tcard)
	if g.st_get("show_fps", false):
		txt(str(Engine.get_frames_per_second()) + " FPS", HW - 12, HH - 8, 14, "#7cff6b", "right")

func draw_tcard(c: Dictionary) -> void:
	if c.get("black", false):
		rect(0, 0, HW, HH, "#000000")
	var a0 = alpha
	alpha = clampf(minf(c.t * 2.5, (c.dur - c.t) * 2.5), 0, 1)
	if c.get("logo", false):
		draw_logo(HW / 2 - 70, 150, 140)
		vhs_title("7 NIGHTS AT", HW / 2, 360, 44, "center")
		vhs_title("VOXIE'S #1", HW / 2, 450, 96, "center", "#ffe46b")
		vhs_text(c.get("sub", ""), HW / 2, 520, 26, "center")
	else:
		vhs_title(c.text, HW / 2, HH / 2 + 10, 52, "center")
		if c.has("sub"):
			vhs_text(c.sub, HW / 2, HH / 2 + 60, 22, "center")
	alpha = a0

func clock_str(h: int) -> String:
	if game.G.get("egg", "") != "":
		return "6:" + ("%02d" % mini(59, 5 + int(game.G.t / 20.0)))
	if game.G.get("day"):
		return str(9 + int(game.G.t / 60.0)) + ":" + ("%02d" % (int(game.G.t) % 60))
	if game.G.night == 4:
		return str(12 if h == 0 else h) + " AM"
	return ("0" if h == 0 else str(h)) + ":00"

func night_name() -> String:
	if game.G.get("egg", "") != "":
		return "After hours · " + ("Voxie" if game.G.egg == "voxie" else "Cocoa")
	if game.G.get("day"):
		return "Day " + str(game.G.day)
	return "Custom Night" if game.G.night == 8 else "Night " + str(game.G.night)

func draw_map() -> void:
	var G = game.G
	var sc = 1.1
	var mx = HW - 440 * sc + 10
	var my = 360.0
	save_()
	translate(mx, my)
	scale_(sc, sc)
	rr(-10, -10, 410, 295, 10, Color(0, 0, 0, 0.6))
	for l in game.T.LINKS:
		var A: Array = game.T.MAP[l[0]]
		var B: Array = game.T.MAP[l[1]]
		line(A[0] + A[2] / 2, A[1] + A[3] / 2, B[0] + B[2] / 2, B[1] + B[3] / 2, Color(1, 1, 1, 0.25), 6)
	for id in game.T.MAP:
		var r: Array = game.T.MAP[id]
		var sel: bool = G.cam == id
		rect(r[0], r[1], r[2], r[3], "#123a3a" if id == "TY" else ("#222222" if id == "X" else ("#c02ea8" if sel else "#1e1030")))
		draw_rect(Rect2(r[0], r[1], r[2], r[3]), C("#7cff6b" if sel else "#888888"), false, 2)
		txt("TY" if id == "TY" else ("🔒" if id == "X" else "CAM " + id), r[0] + r[2] / 2, r[1] + r[3] / 2 + 6, 14, "#ffffff" if sel else "#cccccc", "center")
		if game.CAMS.has(id):
			var cid: String = id
			add_btn(r[0], r[1], r[2], r[3], "cam" + id, func(): game.select_cam(cid))
	restore_()

func draw_speech() -> void:
	var sp = game.speech
	var G = game.G
	if not sp or sp.t > sp.dur:
		return
	if sp.who != "phone" and not sp.heard:
		return
	var phone: bool = sp.who == "phone"
	var name: String = "☎ Former guard" if phone else sp.who
	var bw = minf(720, HW - 560)
	var bx = (24.0 if (G and G.cams) else HW / 2 - bw / 2) if phone else HW / 2 - bw / 2
	var ls = wrapt(sp.text, bw - 30, 20)
	var bh = ls.size() * 26 + 44.0
	var by: float
	if phone and not (G and game.roam.on):
		by = (640 - bh) if (G and G.cams) else (642 - bh)
	else:
		by = 96.0 if (G and G.task and G.task.step < 5) else 92.0
	save_()
	alpha = minf(1, (sp.dur - sp.t) * 3)
	var col: Color = sp.col
	rect(bx, by, bw, bh, Color(0.06, 0.01, 0.1, 0.8))
	draw_rect(Rect2(bx, by, bw, bh), C(Color(col.r, col.g, col.b, 0.8)), false, 2.0)
	rect(bx - 5, by, 5, bh, "#ff4fd8")
	vhs_text(name.to_upper(), bx + 16, by + 26, 17)
	for i in ls.size():
		txt(ls[i], bx + bw / 2, by + 52 + i * 26, 20, "#ffffff", "center")
	restore_()

func draw_hud(t: float) -> void:
	var G = game.G
	var h: int = game.hour_of()
	if G.cams and G.camA >= 1:
		scanlines()
		if game.st_get("cam_vfx", true):
			noise(0.05 + G.camStatic * 0.5 + (0.15 if randf() < 0.015 else 0.0))
		else:
			noise(G.camStatic * 0.5)
		if G.camStatic > 0.9:
			rect(0, 0, HW, HH, Color(0, 0, 0, 0.5))
		vignette(0.6)
		for c in [[20, 20, 1, 1], [HW - 20, 20, -1, 1], [20, HH - 20, 1, -1], [HW - 20, HH - 20, -1, -1]]:
			draw_polyline(PackedVector2Array([Vector2(c[0], c[1] + 40 * c[3]), Vector2(c[0], c[1]), Vector2(c[0] + 40 * c[2], c[1])]), C(Color(1, 1, 1, 0.5)), 3)
		if G.get("pc", false):
			# rámeček monitoru 1997
			var bz = Color("#d8cfb4")
			rect(0, 0, HW, 26, bz)
			rect(0, HH - 26, HW, 26, bz)
			rect(0, 0, 26, HH, bz)
			rect(HW - 26, 0, 26, HH, bz)
			rect(26, 26, HW - 52, 22, "#1a3a8a")
			txt("VOXIE-OS 2.0  ·  CAMERA VIEWER", 36, 43, 15, "#ffffff")
		vhs_title("CAM " + G.cam, 34, 156, 44)
		vhs_text(String(game.CAMS[G.cam].name).to_upper(), 36, 192, 22)
		if sin(t * 4) > 0:
			circle(46, 224, 8, "#ff2020")
		vhs_text("REC", 62, 232, 20)
		vhs_osd(G.t, "PLAY ▶", 110.0)
		draw_map()
		if G.has("ov") and G.ov.lvl > 0:
			var st: int = {"v1": 1, "v2": 2, "grate": 3}.get(G.ov.pos, 0)
			rect(34, 250, 230, 64, Color(0.05, 0.02, 0.08, 0.75))
			draw_rect(Rect2(34, 250, 230, 64), C("#5ff2ee"), false, 2.0)
			txt("VENT SENSOR", 46, 272, 15, "#5ff2ee")
			for i in 3:
				var lit: bool = i < st
				rect(46 + i * 70, 284, 60, 18, ("#ff3b3b" if st == 3 else "#ffe46b") if lit else "#222222")
			txt("VENT: " + ("CLOSED" if G.vent else "OPEN"), 250, 272, 13, "#ff3b3b" if G.vent else "#9a9a9a", "right")
	elif not G.out:
		vignette(0.55)
		if G.flick > 0:
			rect(0, 0, HW, HH, Color(0, 0, 0, minf(1, G.flick * 2.5)))
		round_btn(70, 300, 30, G.doorL, "#ff3b3b", "#4a1414", "DOOR", "doorL", func(): game.toggle_door("L"))
		round_btn(70, 410, 30, G.light == "L", "#fff3c4", "#3a3a3a", "LIGHT", "lightL", func(): game.set_light("L"))
		round_btn(HW - 70, 300, 30, G.doorR, "#ff3b3b", "#4a1414", "DOOR", "doorR", func(): game.toggle_door("R"))
		round_btn(HW - 70, 410, 30, G.light == "R", "#fff3c4", "#3a3a3a", "LIGHT", "lightR", func(): game.set_light("R"))
		if G.has("ov") and G.ov.lvl > 0 and absf(G.look) < 0.45:
			round_btn(HW / 2 + 250, 470, 26, G.vent, "#5ff2ee", "#123a3a", "VENT", "vent", func(): game.toggle_vent())
		for ar in [[130.0, 1.0, "lookL"], [HW - 176, -1.0, "lookR"]]:
			var dir: float = ar[1]
			rect(ar[0], 300, 46, 120, Color(0.12, 0.03, 0.18, 0.6 if hover_btn == ar[2] else 0.3))
			draw_rect(Rect2(ar[0], 300, 46, 120), C("#ff4fd8" if hover_btn == ar[2] else Color(0.85, 0.85, 0.85, 0.5)), false, 2.0)
			vhs_text("<" if dir < 0 else ">", ar[0] + 23, 372, 30, "center")
			add_btn(ar[0], 300, 46, 120, ar[2], func(): game.look_target = clampf((game.look_target if game.look_target != null else game.G.look) + dir * 0.95, -1.15, 1.15))
	else:
		rect(0, 0, HW, HH, Color(0, 0, 0, 0.15))
	vhs_text(night_name().to_upper(), 24, 44, 26)
	vhs_title(clock_str(h), HW - 24, 58, 48, "right", "#ffffff")
	if not G.out:
		rect(16, 630, 250, 78, Color(0.12, 0.03, 0.18, 0.55))
		draw_rect(Rect2(16, 630, 250, 78), C(Color(0.85, 0.85, 0.85, 0.6)), false, 2.0)
		vhs_text("POWER  " + str(maxi(0, ceili(G.power))) + "%", 30, 662, 24)
		txt("USAGE", 30, 694, 16, "#cccccc")
		var u: int = game.usage()
		var cols = ["#5ff2ee", "#5ff2ee", "#ffe46b", "#ff9b3b", "#ff3b3b"]
		for i in 5:
			rect(100 + i * 30, 678, 24, 20, cols[i] if i < u else "#2a2a2a")
		var bx = HW / 2 - 240
		var hv: bool = hover_btn == "cams"
		rect(bx, 664, 480, 46, Color(0.12, 0.03, 0.18, 0.75 if hv else 0.5))
		draw_rect(Rect2(bx, 664, 480, 46), C("#ff4fd8" if hv else "#5ff2ee"), false, 2.0)
		vhs_text("▼  CLOSE CAMERAS  ▼" if G.cams else "▲  CAMERAS  ▲", HW / 2, 695, 22, "center")
		add_btn(bx, 656, 480, 64, "cams", game.toggle_cams)
	if not G.cams and not G.out:
		big_btn(24, 590, 250, 44, "🚶 LEAVE THE DESK", "roam", game.toggle_roam, true, 18)
		big_btn(HW - 274, 590, 250, 44, "🖥 PC", "pc", game.toggle_pc, true, 18)
	draw_task()
	draw_dialog()
	if G.sysMsg > 0:
		rr(HW / 2 - 230, 600, 460, 46, 10, Color(0.47, 0, 0, 0.8))
		txt("⚠ CAMERA SIGNAL LOST", HW / 2, 631, 22, "#ffffff", "center")
	if G.call.on:
		big_btn(24, 60, 170, 40, "HANG UP ✆", "hang", game.hang_up, true, 20)
		if G.call.ring > 0:
			txt("☎ Incoming call: Former guard...", 210, 88, 20, "#ffe46b")
	draw_speech()

func draw_roam_hud(t: float) -> void:
	var G = game.G
	var roam: Dictionary = game.roam
	vignette(0.7)
	var jx = 150.0
	var jy = 560.0
	circle(jx, jy, 90, Color(1, 1, 1, 0.08))
	ring(jx, jy, 90, Color(0.5, 0.96, 1, 0.5), 3)
	var kx: float = jx + (roam.joy.dx * 70 if roam.joy else 0.0)
	var ky: float = jy + (roam.joy.dy * 70 if roam.joy else 0.0)
	circle(kx, ky, 38, Color(0.5, 0.96, 1, 0.35))
	rr(24, 96, 220, 14, 6, Color(0, 0, 0, 0.6))
	rect(26, 98, 216 * roam.stamina, 10, "#ff5050" if roam.tired else ("#ffb030" if roam.stamina < 0.3 else "#5dff8a"))
	txt("Out of breath…" if roam.tired else "Stamina", 250, 108, 14, "#cccccc")
	var sprint_on: bool = roam.sprint and not roam.tired
	rr(HW - 230, 380, 95, 70, 12, "#ff2bd6" if sprint_on else Color(1, 0.17, 0.84, 0.2), "#ff2bd6", 2)
	txt("🏃", HW - 182, 425, 30, "#ffffff", "center")
	add_btn(HW - 230, 380, 95, 70, "sprint", func(): pass)
	big_btn(HW - 125, 380, 95, 70, "▲", "jump", game.roam_jump, true, 34)
	big_btn(HW - 230, 520, 200, 50, "🔦 FLASHLIGHT: ON" if roam.flash else "🔦 FLASHLIGHT: OFF", "flash", func():
		if not game.G.out:
			game.roam.flash = not game.roam.flash
			game.audio.sfx("click"), not G.out, 18)
	if game.near_desk() and not G.get("day"):
		big_btn(HW - 230, 590, 200, 50, "🪑 KE STOLU", "desk", game.toggle_roam, true, 18)
	if game.can_hit():
		big_btn(HW / 2 - 210, 500, 420, 64, "🪓 STRIKE (" + str(G.hits) + "/3)", "hit", game.hit_voxie, true, 24)
	var it = game.near_inter()
	if it:
		big_btn(HW / 2 - 210, 580, 420, 56, it.label, "inter", game.interact, true, 19)
	elif game.can_talk():
		big_btn(HW / 2 - 210, 580, 420, 56, "💬 MLUVIT S COCOU", "talk", game.open_dialog, true, 19)
	txt(night_name(), 24, 42, 26, "#ffffff")
	txt(clock_str(game.hour_of()), HW - 24, 54, 46, "#ffffff", "right")
	if not G.out and not G.get("day") and G.get("egg", "") == "":
		txt("Power: " + str(maxi(0, ceili(G.power))) + " %", 24, 80, 22, "#ff6b6b" if G.power < 20 else "#ffffff")
	var rid = game.room_at(roam.pos.x, roam.pos.z)
	txt("Office" if rid == "OFF" else (game.CAMS[rid].name if rid != null and game.CAMS.has(rid) else ""), HW / 2, 40, 22, "#ccffee", "center")
	draw_task()
	draw_speech()
	draw_dialog()
	if roam.msgT > 0:
		save_()
		alpha = minf(1, roam.msgT)
		var ls = wrapt(roam.msg, 640, 20)
		rr(HW / 2 - 340, 480 - ls.size() * 26, 680, ls.size() * 26 + 20, 10, Color(0, 0, 0, 0.7))
		for i in ls.size():
			txt(ls[i], HW / 2, 503 - ls.size() * 26 + i * 26, 20, "#ffe46b", "center")
		restore_()

var bar_y = 52.0
func bar(label: String, k, col: String) -> void:
	rr(HW / 2 - 260, bar_y, 520, 34, 8, Color(0.16, 0.04, 0.12, 0.78))
	if k != null:
		rect(HW / 2 - 256, bar_y + 28, 512 * clampf(k, 0, 1), 4, col)
	txt(label, HW / 2, bar_y + 23, 17, col, "center")
	bar_y += 40

func rep_clock(h: int) -> String:
	return str(12 if h == 0 else h) + " AM"

func draw_task() -> void:
	var G = game.G
	if G.get("egg", "") != "":
		bar_y = 52.0
		bar("🛑 Stop D. in the office" if G.egg == "voxie" else "👂 Someone is behind you…", null, "#ff6b6b")
		return
	if G.get("day"):
		bar_y = 52.0
		if G.work and String(G.work.id).begins_with("d_"):
			var Wd: Dictionary = game.WORK[G.work.id]
			bar("🔧 " + Wd.label + ": " + str(int(G.work.prog / Wd.need * 100)) + " %", G.work.prog / Wd.need, "#7ff4ff")
		else:
			var tt: String = game.day.task_text()
			if tt != "":
				bar(tt, null, "#ffd28a")
		return
	if G.rep:
		rep_hud()
	bar_y = 52.0
	if G.rep:
		rep_bars()
	var W: Dictionary = game.WORK if not game.WORK.is_empty() else game.T.WORK
	if G.coc.broken and not G.rep:
		var on: bool = G.work != null and G.work.id == "repair"
		bar("🔧 Oprava Cocoy: " + str(int(G.work.prog / W.repair.need * 100)) + " % (stay with her)" if on else "🔧 Task: repair Cocoa in Parts & Service (CAM 4) – Voxie is offline tonight", G.work.prog / W.repair.need if on else null, "#9fe8ff")
	if G.sys and G.sys.broken:
		var on: bool = G.work != null and G.work.id == "server"
		bar("🖥 Restart serveru: " + str(int(G.work.prog / W.server.need * 100)) + " %" if on else "⚠ KAMERY OFFLINE – restartuj server ve vchodu (CAM 7)", G.work.prog / W.server.need if on else null, "#ff6b6b")
	if false:
		bar("🪓 There's an axe in Parts & Service (CAM 4)… or just survive until 6:00", null, "#ffb0b0")
	if G.axe:
		bar("🪓 Axe: " + str(G.hits) + "/3 hits", G.hits / 3.0, "#ff6b6b")
	var Tk = G.task
	if not Tk or Tk.step >= 5:
		return
	var msg: String = ["Task: go to the Kitchen (CAM 2) and take the order", "Task: put the pizza in the oven", "Baking: " + str(ceili(20 - Tk.bake)) + " s", "Task: take the finished pizza out of the oven", "Task: bring the pizza to the office desk"][Tk.step]
	bar("🍕 " + msg, null, "#ffd28a")

func rep_bars() -> void:
	var G = game.G
	var R = G.rep
	if not R or R.done:
		return
	var h: int = game.hour_of()
	if G.work and String(G.work.id).begins_with("rep_"):
		var Wd: Dictionary = game.WORK[G.work.id]
		bar("🔧 " + Wd.label + ": " + str(int(G.work.prog / Wd.need * 100)) + " % (stay here)", G.work.prog / Wd.need, "#7ff4ff")
		return
	var obj: String = ["🔎 Check on Cocoa in Parts & Service (CAM 4)", "🔌 Cut the power and open the chest panel", "📦 Find the VX84 (TO-247) semiconductor in the crates", "🔩 Install the semiconductor in Cocoa", "📟 Calibrate the voltage", "⚡ Reboot Cocoa"][R.st]
	var mh: int = game.T.REP_MINH[R.st]
	if h < mh:
		bar("⏳ Wait until " + rep_clock(mh) + " – " + ("the part must cool down" if R.st == 3 else "the system is stabilizing"), fmod(G.t, game.HOUR) / game.HOUR, "#ffd28a")
	else:
		bar(obj + (" · " + str(R.searched.size()) + "/3" if R.st == 2 else ""), null, "#7ff4ff")

func rep_hud() -> void:
	var R = game.G.rep
	rr(24, 116, 150, 74, 10, Color(0, 0, 0, 0.6), "#7ff4ff" if R.chip else "#444444", 2)
	txt("INVENTORY", 99, 136, 14, "#aaaaaa", "center")
	if R.chip:
		rect(70, 146, 36, 30, "#222222")
		rect(70, 146, 36, 8, "#99aaaa")
		for i in 3:
			rect(75 + i * 11, 176, 4, 10, "#d8c27a")
		txt("VX84", 126, 166, 14, "#7ff4ff")
	else:
		txt("empty", 99, 168, 15, "#666666", "center")
	if R.pick:
		game.roam.msgT = 0.0
		rect(0, 0, HW, HH, Color(0, 0, 0, 0.72))
		txt("PICK THE RIGHT SEMICONDUCTOR", HW / 2, 214, 32, "#7ff4ff", "center")
		txt("The board read: VX84 · TO-247. The wrong part causes a short circuit.", HW / 2, 250, 18, "#ffc9a0", "center")
		for i in R.parts.size():
			var p: Dictionary = R.parts[i]
			big_btn(HW / 2 - 230, 280 + i * 84, 460, 72, p.name + " · " + p.sub, "part" + p.id, func(): game.rep_pick(p), not R.bad.has(p.id), 20)

func pizza_hud(t: float) -> void:
	var G = game.G
	if not G:
		return
	if G.pzMsgT > 0:
		rr(HW / 2 - 330, 90, 660, 44, 10, Color(0, 0, 0, 0.75))
		txt(G.pzMsg, HW / 2, 120, 20, "#ffc9a0", "center")
	if not G.pz or G.pz.ph != "pizza" or G.out or G.cams:
		return
	var cam: Camera3D = game.roam_cam if game.roam.on else game.office_cam
	var wp: Vector3 = game.coco_pizza.global_position
	if not cam.is_position_behind(wp):
		var s: Vector2 = cam.unproject_position(wp) / HK
		if s.x > 0 and s.x < HW and s.y > 0 and s.y < HH:
			txt("▼", s.x, s.y - 60 + sin(t * 6) * 8, 30, "#ffe46b", "center")
			add_btn(s.x - 80, s.y - 90, 160, 160, "pizza", game.take_pizza)
	big_btn(HW / 2 - 130, 600, 260, 52, "🍕 TAKE THE PIZZA", "pizzaB", game.take_pizza, true, 20)

func draw_dialog() -> void:
	var G = game.G
	if not G or not G.dialog:
		return
	var n: Dictionary = game.T.DIALOG[G.dialog]
	var bw = minf(860, HW - 120)
	var bx = HW / 2 - bw / 2
	var ls = wrapt(n.t, bw - 40, 21)
	var bh = ls.size() * 28 + 70 + n.o.size() * 58.0
	var by = HH / 2 - bh / 2 - 20
	rr(bx, by, bw, bh, 14, Color(0.08, 0.03, 0.06, 0.9), "#ffc9a0", 2)
	txt("💬 Cocoa", bx + 20, by + 32, 19, "#ffc9a0")
	for i in ls.size():
		txt(ls[i], bx + bw / 2, by + 66 + i * 28, 21, "#ffffff", "center")
	for i in n.o.size():
		var nx = n.o[i][1]
		big_btn(bx + 30, by + 80 + ls.size() * 28 + i * 58, bw - 60, 48, str(i + 1) + ") " + n.o[i][0], "dlg" + str(i), func(): game.choose(nx), true, 19)

# ---------- menu a obrazovky ----------
func draw_menu(t: float) -> void:
	for i in 40:
		rect(i * 14, 0, 14, HH, Color(0, 0, 0, 0.75 * (1 - i / 40.0)))
	draw_logo(64, 26, 96)
	vhs_title("7 NIGHTS AT", 176, 66, 30)
	vhs_title("VOXIE'S #1", 176, 122, 58, "left", "#ffe46b")
	var pr: int = game.progress
	var n7: bool = game.st_get("voxies_n7", false)
	var y = 186.0
	var go = func(sc_: String):
		game.scene_ = sc_
		game.scene_t = 0.0
		game.audio.sfx("click")
	big_btn(60, y, 420, 50, "NEW GAME", "new", func(): game.start_night(1))
	big_btn(60, y + 60, 420, 50, "CONTINUE  ·  NIGHT " + str(pr), "cont", func(): game.start_night(game.progress), pr > 1)
	for n in range(1, 8):
		var nn = n
		big_btn(60 + (n - 1) * 60, y + 120, 52, 46, str(n) if n <= pr else "🔒", "n" + str(n), func(): game.start_night(nn), n <= pr)
	big_btn(60, y + 176, 420, 50, "CUSTOM NIGHT" if n7 else "🔒 CUSTOM NIGHT", "custom", func(): go.call("custom"), n7)
	big_btn(60, y + 236, 420, 50, "EXTRAS", "extras", func():
		go.call("extras")
		EX.page = "chars"
		EX.scare = -1.0)
	big_btn(60, y + 296, 420, 50, "SETTINGS", "settings", func(): go.call("settings"))
	big_btn(60, y + 356, 200, 44, "DEV", "devm", func(): go.call("devmenu"), true, 18)
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		big_btn(280, y + 356, 200, 44, "QUIT", "quit", func(): get_tree().quit(), true, 18)
	if game.beaten:
		txt("★ 5 nights survived" + (" · nights 6–7 unlocked" if pr >= 7 else ""), 64, 640, 17, "#ffe46b")
	if game.st_get("voxies_secret", false):
		txt("🪓 Secret ending: Liberation", 64, 664, 17, "#ff6b6b")
	vhs_osd(game.scene_t)
	txt("Ver. 3.4.0", HW - 30, 700, 22, "#ffffff", "right")

func draw_warning(t: float) -> void:
	rect(0, 0, HW, HH, "#0a0a0c")
	var a = clampf(minf(t * 1.5, (7.5 - t) * 1.5), 0, 1)
	var a0 = alpha
	alpha = a
	vhs_title("WARNING", HW / 2, 230, 64, "center")
	var lines = ["This game contains flashing lights, sudden loud sounds, jumpscares", "and VHS-style visual distortion that may affect players with", "photosensitive epilepsy or other sensitivities.", "", "If you feel dizzy, sick or uncomfortable, stop playing and take a break.", "", "The VHS effect can be turned off in SETTINGS."]
	for i in lines.size():
		txt(lines[i], HW / 2, 310 + i * 34, 20, "#e6e6e6", "center")
	txt("tap to continue", HW / 2, 620, 16, "#777777", "center")
	alpha = a0
	if t > 7.5:
		game.scene_ = "menu"
		game.scene_t = 0.0

var set_tab = 0
var reset_armed := 0.0
func _chk(x: float, y: float, on: bool, label: String, id: String, cb: Callable, size := 20.0) -> void:
	var hov = hover_btn == id
	rect(x, y, 26, 26, Color(0.85, 0.85, 0.85, 0.9) if hov else Color(0.6, 0.6, 0.6, 0.8))
	if on:
		txt("✓", x + 13, y + 22, 24, "#14001c", "center")
	vhs_text(label, x + 36, y + 22, size)
	add_btn(x, y - 4, 36 + label.length() * size * 0.62, 34, id, cb)

func _slider(x: float, y: float, w: float, label: String, k: String, d: float, lo := 0.0, hi := 1.0, cb = null) -> void:
	var g = game
	var v: float = g.st_get(k, d)
	txt(label, x, y + 15, 15, "#f2f2f2")
	var sx := x + 200.0
	rect(sx, y + 2, w, 16, Color(0.3, 0.3, 0.32, 0.9))
	var f := (v - lo) / (hi - lo)
	rect(sx, y + 2, w * f, 16, Color(1, 0.31, 0.85, 0.35))
	rect(sx + w * f - 14, y - 2, 28, 24, "#fff3c4")
	txt(str(int(round(v * 100))) + "%", sx + w + 22, y + 16, 14, "#cccccc")
	for i in 11:
		var vv := lo + (hi - lo) * i / 10.0
		add_btn(sx + w * (i - 0.5) / 10.0, y - 6, w / 10.0, 32, "sl_" + k + str(i), func():
			g.st_set(k, vv)
			g.audio.sfx("click")
			if cb != null:
				cb.call())

func draw_settings(t: float) -> void:
	var g = game
	vhs_bg(0.88)
	var flip = func(k: String, d):
		g.st_set(k, not g.st_get(k, d))
		g.audio.sfx("click")
	var red := "#ff8bea"
	# ---- GRAFIKA ----
	vhs_title("GRAPHICS SETTINGS", 30, 52, 30)
	txt("OVERALL GRAPHICS QUALITY:", 30, 82, 14, "#f2f2f2")
	var q: int = g.st_get("gfx_q", 2)
	var qn = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	for i in 4:
		var ii := i
		_chk(30 + i * 140, 94, q == i, qn[i], "gq" + str(i), func():
			g.st_set("gfx_q", ii)
			g.apply_gfx()
			g.audio.sfx("click"))
	txt("< Changes 3D render resolution.", 600, 104, 12, red)
	txt("Lower = smoother on older phones.", 600, 120, 12, red)
	txt("VHS SCREEN EFFECT:", 30, 156, 14, "#f2f2f2")
	_chk(30, 166, g.st_get("vhs_on", true), "ON", "vhs", func(): flip.call("vhs_on", true))
	txt("< Tape noise, color bleeding and tracking. Only a small performance cost.", 120, 184, 12, red)
	_slider(30, 206, 300, "VHS INTENSITY", "vhs_amt", 1.0, 0.0, 2.0)
	txt("SECURITY CAMERA SCREEN VFX:", 30, 258, 14, "#f2f2f2")
	_chk(30, 268, g.st_get("cam_vfx", true), "ON", "camvfx", func(): flip.call("cam_vfx", true))
	txt("< Static and interference on the cameras. NOT RECOMMENDED TO TURN OFF FOR FIRST PLAY-THROUGHS!", 120, 286, 12, red)
	txt("SHOW FPS:", 30, 326, 14, "#f2f2f2")
	_chk(30, 336, g.st_get("show_fps", false), "ON", "fps", func(): flip.call("show_fps", false))
	# ---- ZVUK ----
	vhs_title("AUDIO SETTINGS", 30, 408, 30)
	var vols = [["MASTER VOLUME", "vol_master"], ["SFX VOLUME", "vol_sfx"], ["AMBIENCE VOLUME", "vol_amb"], ["JUMPSCARE VOLUME", "vol_scare"], ["VOICES VOLUME", "vol_voice"], ["PHONE GUY VOLUME", "vol_phone"], ["CAMERAS VOLUME", "vol_cams"], ["MUSIC VOLUME", "vol_music"]]
	for i in vols.size():
		var k: String = vols[i][1]
		_slider(30, 428 + i * 30, 420, vols[i][0], k, 1.0, 0.0, 1.0, (func(): AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, g.st_get("vol_master", 1.0))))) if k == "vol_master" else null)
	# ---- OVLÁDÁNÍ ----
	var cx := 820.0
	vhs_title("CONTROLS", cx, 52, 30)
	_slider(cx, 74, 200, "LOOK SENSITIVITY", "cam_sens", 1.0, 0.2, 2.0)
	var ctl = ["Drag on the screen = look around", "Left joystick = walk", "DOOR / LIGHT buttons on both sides", "VENT button in the middle of the desk", "CAMERAS bar at the bottom"]
	for i in ctl.size():
		txt(ctl[i], cx, 128 + i * 22, 14, "#d0d0d0")
	# ---- ULOŽENÁ HRA ----
	vhs_title("SAVE DATA", cx, 268, 30)
	var armed: bool = reset_armed > 0 and g.scene_t - reset_armed < 4.0
	var rl := "CLICK AGAIN TO CONFIRM" if armed else "Reset ALL Save Data"
	txt(rl, cx, 304, 18, "#ff3b3b" if armed else "#ffe46b")
	add_btn(cx, 284, 320, 28, "resetsave", func():
		if armed:
			for k2 in ["voxies_night", "voxies_n7", "voxies_beaten", "voxies_cn_stars", "voxies_custom"]:
				g.store.erase(k2)
			g.progress = 1
			g.beaten = false
			g.st_set("voxies_night", 1)
			reset_armed = 0.0
			g.audio.sfx("door")
		else:
			reset_armed = maxf(0.001, g.scene_t)
			g.audio.sfx("click"))
	txt("THIS IS NOT REVERSIBLE!!", cx, 330, 14, red)
	txt("All nights will re-lock as if you haven't", cx, 350, 14, red)
	txt("played the game before, even the Extras.", cx, 370, 14, red)
	big_btn(cx, 560, 300, 44, "🎮 GAMEPAD SETUP", "padset", func():
		g.scene_ = "padset"
		g.scene_t = 0.0
		g.audio.sfx("click"), true, 18)
	big_btn(cx, 410, 300, 44, "RESET SETTINGS", "reset", func():
		for k3 in ["vhs_on", "vhs_amt", "vol_master", "vol_sfx", "vol_amb", "vol_scare", "vol_voice", "vol_phone", "vol_cams", "vol_music", "cam_sens", "gfx_q", "cam_vfx", "show_fps"]:
			g.store.erase(k3)
		g.st_set("vhs_on", true)
		g.apply_gfx()
		AudioServer.set_bus_volume_db(0, 0.0), true, 18)
	txt("7 Nights at Voxie's #1 · Fun Factory Interactive", cx, 500, 13, "#9a9a9a")
	txt("Cocoa & Squirm © BlushCrunch Studio (fan game)", cx, 520, 13, "#9a9a9a")
	big_btn(HW / 2 - 110, 672, 220, 42, "CLOSE", "back", func():
		g.scene_ = "menu"
		g.scene_t = 0.0, true, 26, true)

func draw_intro() -> void:
	var G = game.G
	save_()
	alpha = clampf(minf(game.scene_t, 3 - game.scene_t) * 1.5, 0, 1)
	txt("0:00", HW / 2, 330, 90, "#ffffff", "center")
	txt(night_name(), HW / 2, 400, 40, "#ff8bea", "center")
	restore_()
	noise(0.05)

func _death_info() -> Array:
	var G = game.G
	var k = game.killer
	if G.out:
		return ["Voxie", "voxie", "The power ran out. In the dark, Voxie came to sing for you one last time.", "Watch the power meter. Close doors and the vent only when you need to and keep the cameras short."]
	if k == null:
		return ["Voxie", "voxie", "Something found you in the dark.", "Keep watching the cameras."]
	if k.has("ov"):
		if k.side == "V":
			return ["Old Voxie", "oldvoxie", "He crawled through the vents and came out of the grate behind your desk.", "Listen for the scraping and watch the VENT SENSOR. When it fills up, close the VENT (W). Closed doors won't stop him, he'll just use the vents."]
		var hs: String = "left" if k.side == "L" else "right"
		return ["Old Voxie", "oldvoxie", "He limped down the " + hs + " hall and caught you at the door.", "Flash the light at him or close the " + hs + " door. He'll go to the vents next, so be ready to close the VENT."]
	if not k.has("id"):
		return ["Squirm", "squirm", "His guitar riff gave him away, but nobody shut the door in time.", "Follow the riff: it tells you which side he's on. Flash the light at him or close that door."]
	var d = game.D(k)
	var side: String = "left" if d.side == "L" else "right"
	if k.id == "C":
		return ["Cocoa", "cocoa", "She came through the " + side + " hall and slipped in through the door.", "Check the " + side + " hall camera, flash the light and close the " + side + " door in time."]
	return ["Voxie", "voxie", "He came through the " + side + " hall and caught you at the door.", "Watch the " + side + " hall camera, flash the light and close the " + side + " door in time."]

func draw_dead() -> void:
	var G = game.G
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#07020b")
	var info: Array = _death_info()
	# portrét vraha vpravo, živý a creepy
	var pw := 560.0
	var px: float = HW - pw - 30
	var ph := floorf(st * 9.0)
	var creepy: bool = _cn_h(ph) < 0.18
	var tex := _cn_tex(info[1] + ("_b" if creepy else ""))
	var j := Vector2(_cn_h(ph * 1.3) - 0.5, _cn_h(ph * 2.1) - 0.5) * 8.0
	draw_texture_rect(tex, Rect2(px + j.x, 120 + j.y, pw, pw), false, Color(0.85, 0.7, 0.8, clampf(st * 1.5, 0, 1)))
	for i in 24:
		rect(px - 200 + i * 10, 120, 10, pw, Color(0.027, 0.008, 0.043, 1.0 - i / 24.0))
	noise(maxf(0.12, 0.9 - st))
	if st < 0.8:
		return
	# hlavička
	txt("7 NIGHTS AT VOXIE'S #1", 60, 60, 26, "#f2f2f2")
	rect(60, 70, 360, 2, "#ff4fd8")
	txt("[ " + night_name().to_upper() + " ]", 60, 98, 16, "#ff8bea")
	txt(night_name().to_upper() + " - " + clock_str(game.hour_of()), 60, 122, 15, "#5ff2ee")
	vhs_osd(st, "STOP ■")
	# GAME OVER
	vhs_title("GAME OVER", 56, 225, 84, "left", "#ff4fd8")
	rect(60, 244, 560, 3, "#ff4fd8")
	rect(60, 250, 380, 1, "#5ff2ee")
	var boxes = [["WHO KILLED YOU:", info[0], 30], ["HOW " + ("SHE" if info[0] == "Cocoa" else "HE") + " KILLED YOU:", info[2], 17], ["WHAT TO DO AGAINST " + ("HER" if info[0] == "Cocoa" else "HIM") + ":", info[3], 17]]
	var y := 266.0
	for bx in boxes:
		var ls = wrapt(bx[1], 520, bx[2])
		var h: float = 42.0 + ls.size() * (bx[2] + 8)
		rect(60, y, 560, h, Color(0.08, 0.02, 0.12, 0.75))
		draw_rect(Rect2(60, y, 560, h), C("#5ff2ee"), false, 1.5)
		rect(72, y + 14, 8, 8, "#ff4fd8")
		txt(bx[0], 90, y + 24, 15, "#5ff2ee")
		for i in ls.size():
			txt(ls[i], 80, y + 52 + i * (bx[2] + 8), bx[2], "#ffffff" if bx[2] > 20 else "#e8e8e8")
		y += h + 10
	# tlačítka dole
	rect(40, 660, HW - 80, 1, Color(1, 1, 1, 0.25))
	big_btn(60, 668, 260, 44, "RETRY", "retry", func(): game.new_game(game.G.night), true, 20)
	big_btn(HW - 340, 668, 280, 44, "MAIN MENU", "menu", game.to_menu, true, 20)
	txt("© FUN FACTORY INTERACTIVE · VOXIE'S FUN FACTORY 1997", HW / 2, 700, 12, "#8a8a8a", "center")

func draw_win() -> void:
	var G = game.G
	if G.get("fired", false):
		# noc 7: D. tě vyhodil z kanceláře
		vhs_title("YOU'RE FIRED", HW / 2, 250, 72, "center")
		var a0 = alpha
		alpha = clampf(game.scene_t - 0.8, 0, 1)
		txt("Voxie's Fun Factory · Notice of termination", HW / 2, 320, 22, "#e6e6e6", "center")
		txt("\"I'll deal with them myself.\"  – D.", HW / 2, 370, 24, "#9fd0ff", "center")
		alpha = a0
		vhs_osd(game.scene_t, "STOP ■")
		if game.scene_t > 2.5:
			big_btn(HW / 2 - 200, 460, 400, 56, "CONTINUE", "end", func(): start_mini(7), true, 22, true)
			big_btn(HW / 2 - 200, 532, 400, 56, "MENU", "menu", game.to_menu, true, 22, true)
		return
	var roll = clampf((game.scene_t - 0.6) / 0.8, 0, 1)
	# výřez: čísla mimo okno zakryjeme
	txt("5:00", HW / 2, 310 - roll * 140, 100, "#ffffff", "center")
	txt("6:00", HW / 2, 450 - roll * 140, 100, "#ffffff", "center")
	rect(0, 0, HW, 200, "#000000")
	rect(0, 340, HW, HH - 340, "#000000")
	if game.scene_t > 2:
		txt("Custom Night survived! (" + str(game.CUSTOM.v) + "/" + str(game.CUSTOM.c) + ")" if G.night == 8 else "Night " + str(G.night) + " survived!", HW / 2, 400, 34, "#ffe46b", "center")
		if G.night == 8:
			big_btn(HW / 2 - 200, 460, 400, 56, "ZNOVU", "again", func(): game.new_game(8))
		elif G.night == 5 or G.night == 7:
			big_btn(HW / 2 - 200, 460, 400, 56, "CONTINUE", "end", func():
				game.scene_ = "ending"
				game.scene_t = 0.0)
		else:
			big_btn(HW / 2 - 200, 460, 400, 56, "NEXT NIGHT", "next", func(): game.start_night(game.G.night + 1))
		big_btn(HW / 2 - 200, 532, 400, 56, "MENU", "menu", game.to_menu)

func draw_secret() -> void:
	rect(0, 0, HW, HH, "#050206")
	noise(0.06)
	var S: Array = game.T.SECRET
	for i in S.size():
		if game.scene_t > 1 + i * 3:
			var last = i == S.size() - 1
			var ws = wrapt(S[i], 900, 40 if last else 24)
			for k in ws.size():
				if last:
					neon(ws[k], HW / 2, 230 + i * 80 + k * 30, 40, "#ff2bd6", 20)
				else:
					txt(ws[k], HW / 2, 190 + i * 80 + k * 30, 24, "#ffffff", "center")
	if randf() < 0.03:
		rect(0, 0, HW, HH, Color(1, 0.78, 0.47, 0.06))
	if game.scene_t > 1 + S.size() * 3:
		big_btn(HW / 2 - 200, 600, 400, 56, "CONTINUE", "news", func(): game.go_news(true))

func draw_news(t: float) -> void:
	rect(0, 0, HW, HH, "#0a0608")
	var k: float = game.ease_io(clampf(game.scene_t / 1.6, 0, 1))
	var cx = HW / 2
	save_()
	translate(cx, HH / 2)
	rotate_((1 - k) * -0.25 - 0.02)
	scale_(0.6 + 0.4 * k, 0.6 + 0.4 * k)
	translate(-cx, -HH / 2)
	if not news_secret:
		# nový článek: Maple Grove Record
		if news_img == null:
			news_img = load("res://ui/clanek_pozar.png")
		var ih2 = HH - 30.0
		var iw2 = ih2 * news_img.get_width() / news_img.get_height()
		rect(cx - iw2 / 2 + 8, 25, iw2, ih2, Color(0, 0, 0, 0.5))
		draw_texture_rect(news_img, Rect2(cx - iw2 / 2, 15, iw2, ih2), false)
		restore_()
		noise(0.04)
		vignette(0.6)
		if game.scene_t > 4:
			save_()
			alpha = clampf((game.scene_t - 4) / 1.5, 0, 1)
			neon("THE END…?", 150, HH - 40, 30, "#ff2bd6", 18)
			restore_()
		if game.scene_t > 6:
			big_btn(HW - 230, HH - 76, 200, 50, "MENU", "menu", game.to_menu, true, 18)
		return
	var x0 = cx - 430
	var y0 = 30.0
	var w = 860.0
	var h = 660.0
	rect(x0 + 8, y0 + 10, w, h, Color(0, 0, 0, 0.5))
	rect(x0, y0, w, h, "#e6dfcb")
	txt("THE EVENING NEWS", cx, y0 + 58, 46, "#111111", "center")
	rect(x0 + 20, y0 + 72, w - 40, 3, "#111111")
	txt("Saturday, July 15, 2023 · $1.50", cx, y0 + 94, 15, "#333333", "center")
	rect(x0 + 20, y0 + 102, w - 40, 1, "#111111")
	txt("HERNA VOXIE'S LEHLA POPELEM", cx, y0 + 152, 40, "#111111", "center")
	txt("The fire broke out minutes after the night guard left work at 6:00", cx, y0 + 182, 17, "#333333", "center")
	var ix = x0 + 30
	var iy = y0 + 200
	var iw = 400.0
	var ih = 270.0
	var P = 10.0
	rect(ix, iy, iw, ih, "#1a0e12")
	rect(ix + 40, iy + 110, 320, 160, "#2a2026")
	rect(ix + 40, iy + 100, 320, 12, "#3a2a30")
	for i in NEWS_WIN.size():
		rect(ix + 60 + (i % 7) * 42, iy + 130 + floor(i / 7.0) * 60, 26, 34, "#ffb030" if sin(t * 9 + i * 1.7) > 0.2 else "#ff6a1a")
	txt("VOXIE'S", ix + 200, iy + 96, 26, "#ff8bea", "center")
	for c in int(iw / P):
		var hgt = 6 + int(floor((sin(t * 6 + c * 0.9) + sin(t * 3.3 + c * 2.1) + 2) * 3.5))
		for r in hgt:
			var yy = iy + 100 - r * P
			if yy < iy:
				continue
			var f = float(r) / hgt
			rect(ix + c * P, yy, P, P, "#ffe46b" if f < 0.35 else ("#ff8a1a" if f < 0.7 else "#c0200a"))
	for i in 18:
		var sx = ix + fposmod(i * 53 + t * 20, iw)
		var sy = iy + fposmod(fposmod(i * 37 - t * 40, 120) + 120, 120)
		rect(sx, sy, 6, 6, Color(0.35, 0.31, 0.35, 0.6))
	draw_rect(Rect2(ix, iy, iw, ih), C("#111111"), false, 2)
	txt("Photo: firefighters on scene at 6:12", ix, iy + ih + 20, 13, "#444444")
	var col: String = "Firefighters found two mascot suits in the debris. Witnesses say one of them was still warm. Workers claim they heard a music box from the ruins. Police are looking for the night guard, who left the building at 6:00. The owner has been missing since 1997."
	if news_secret is String:
		col = "Firefighters found two broken mascot suits in the debris. An empty gas can with the new night guard's fingerprints lay by the office. The former guard, who helped out during the day, told police the new guard begged him for another shift that morning. Police are searching for the guard."
	elif news_secret:
		col = "Firefighters found the broken Voxie mascot suit. They say it was empty. Next to it sat an undamaged rabbit figure. A rusty name tag reading \"Vojtěch – owner\" lay by the suit. The 1997 case will be reopened. The night guard is missing."
	var ls = wrapt(col, w - iw - 90, 16)
	for i in ls.size():
		txt(ls[i], ix + iw + 30, iy + 14 + i * 22, 16, "#222222")
	rect(x0 + 20, y0 + h - 70, w - 40, 1, "#111111")
	txt("LIFE · 6   ·   SPORTS · 12   ·   WEATHER: clear, 82 °F", cx, y0 + h - 44, 14, "#444444", "center")
	restore_()
	noise(0.05)
	vignette(0.75)
	if news_secret is String:
		return
	if game.scene_t > 4:
		save_()
		alpha = clampf((game.scene_t - 4) / 1.5, 0, 1)
		neon("THE END…?", cx, HH - 40, 34, "#ff2bd6", 18)
		restore_()
	if game.scene_t > 6:
		big_btn(HW - 230, HH - 76, 200, 50, "MENU", "menu", game.to_menu, true, 18)

var cn_tex := {}
func _cn_tex(k: String) -> Texture2D:
	if not cn_tex.has(k):
		cn_tex[k] = load("res://ui/cn_" + k + ".png")
	return cn_tex[k]

func _cn_h(x: float) -> float:
	return fposmod(sin(x * 91.7 + 17.3) * 43758.5453, 1.0)

func cn_diff(v: int) -> Array:
	if v <= 0:
		return ["OFF", "#777777"]
	if v <= 6:
		return ["EASY", "#5ff27a"]
	if v <= 14:
		return ["MEDIUM", "#ffe46b"]
	if v <= 24:
		return ["MED-HARD", "#ff9b3b"]
	if v <= 32:
		return ["HARD", "#ff3b3b"]
	return ["EXTREME", "#ff1f9e"]

func draw_custom(t: float) -> void:
	var CU: Dictionary = game.CUSTOM
	var save = func():
		game.st_set("voxies_custom", CU)
		game.audio.sfx("click")
	vhs_bg(0.82)
	vhs_title("CUSTOMIZE NIGHT", 40, 70, 46)
	txt("NIGHT 8 · 12 AM – 6 AM", 44, 100, 16, "#ff8bea")
	var stars: Dictionary = game.st_get("voxies_cn_stars", {})
	txt("★ " + str(stars.size()) + "/" + str(game.CN_PRESETS.size() - 1), HW - 30, 230, 26, "#ffd84a", "right")
	var chars = [["voxie", "VOXIE", "v"], ["cocoa", "COCOA", "c"], ["squirm", "SQUIRM", "s"], ["oldvoxie", "OLD VOXIE", "o"]]
	for i in 4:
		var k: String = chars[i][2]
		var lv: int = int(CU.get(k, 0))
		var kk := lv / 40.0
		var x := 120.0 + i * 270.0
		var y := 118.0
		var W := 230.0
		rect(x - 4, y - 4, W + 8, W + 8, Color(0.5, 0.1, 0.45, 0.35 + 0.4 * kk))
		rect(x, y, W, W, "#05010a")
		# portrét žije: dýchá, cuká se, probliká do creepy verze (víc s vyšší AI)
		var ph := floorf(t * 9.0 + i * 7.0)
		var creepy: bool = lv > 0 and _cn_h(ph) < 0.025 + kk * 0.16
		var tex := _cn_tex(chars[i][0] + ("_b" if creepy else ""))
		var jit := Vector2((_cn_h(ph * 1.3) - 0.5), (_cn_h(ph * 2.1) - 0.5)) * (2.0 + kk * 12.0) if lv > 0 else Vector2.ZERO
		var br := sin(t * (1.2 + kk * 2.5) + i) * (0.015 + kk * 0.03)
		var mod := Color(1, 1, 1) if lv > 0 else Color(0.25, 0.22, 0.3)
		if lv > 0 and _cn_h(ph * 3.7) < 0.08 + kk * 0.1:
			mod = Color(1.4, 0.7, 0.7)
		var sz := W * (1.0 + br)
		var r := Rect2(x + (W - sz) / 2 + jit.x, y + (W - sz) / 2 + jit.y, sz, sz)
		if creepy or (lv > 0 and _cn_h(ph * 5.3) < kk * 0.12):
			# glitch: posunuté pruhy obrazu
			for sl in 4:
				var off := (_cn_h(ph + sl * 3.1) - 0.5) * 26.0 * (0.4 + kk)
				var sy := sl * 64.0
				draw_texture_rect_region(tex, Rect2(r.position.x + off, r.position.y + sl * r.size.y / 4, r.size.x, r.size.y / 4), Rect2(0, sy, 256, 64), mod)
		else:
			draw_texture_rect(tex, r, false, mod)
		draw_texture_rect(noise_frames[randi() % 5], Rect2(x, y, W, W), false, Color(1, 1, 1, 0.08 + kk * 0.2))
		for sl2 in range(0, int(W), 4):
			rect(x, y + sl2, W, 1, Color(0, 0, 0, 0.25))
		draw_rect(Rect2(x, y, W, W), C("#ff4fd8" if creepy else "#d8d8d8"), false, 2.0)
		vhs_text(chars[i][1], x + W / 2, y + W + 34, 22, "center")
		var d = cn_diff(lv)
		# < N >
		var ry := y + W + 48
		for bb in [[x + 10, -1, "<"], [x + W - 60, 1, ">"]]:
			var id: String = "cn_" + k + str(bb[1])
			rect(bb[0], ry, 50, 46, Color(0.9, 0.9, 0.9, 0.95) if hover_btn == id else Color(0.85, 0.85, 0.85, 0.8))
			txt(bb[2], bb[0] + 25, ry + 34, 28, "#000000", "center")
			var dir: int = bb[1]
			add_btn(bb[0], ry, 50, 46, id, func():
				CU[k] = clampi(int(CU.get(k, 0)) + dir * (5 if Input.is_key_pressed(KEY_SHIFT) else 1), 0, 40)
				CU.preset = game.cn_preset_match()
				save.call())
		txt(str(lv), x + W / 2, ry + 36, 34, "#ffffff", "center")
		txt(d[0], x + W / 2, ry + 72, 15, d[1], "center")
	# přepínače
	var ty := 510.0
	var tx := 120.0
	for T2 in [["COCOA PASSIVE", "cocPassive"], ["VOXIE BOTH HALLS", "voxBoth"], ["DAMAGED VOXIE", "damaged"]]:
		var k2: String = T2[1]
		var on: bool = CU.get(k2, false)
		var id2 := "cnt_" + k2
		rect(tx, ty, 330, 40, Color(0.16, 0.04, 0.22, 0.85 if hover_btn == id2 else 0.55))
		draw_rect(Rect2(tx, ty, 330, 40), C("#ff4fd8" if on else "#777777"), false, 2.0)
		rect(tx + 10, ty + 10, 20, 20, "#ff4fd8" if on else "#333333")
		txt(T2[0], tx + 42, ty + 27, 17, "#ffffff")
		add_btn(tx, ty, 330, 40, id2, func():
			CU[k2] = not CU.get(k2, false)
			save.call())
		tx += 350
	txt("(0-6) EASY    (7-14) MEDIUM    (15-24) MED-HARD    (25-32) HARD    (33-40) EXTREME", HW / 2, 586, 19, "#e8e8e8", "center")
	# předvolby s hvězdami
	var pi: int = int(CU.get("preset", 0))
	var pn: String = game.CN_PRESETS[pi][0]
	var py := 610.0
	var beaten: bool = stars.has(str(pi))
	txt("★", 330, py + 52, 46, "#ffd84a" if beaten else "#3a3a3a", "center")
	txt("★", 950, py + 52, 46, "#ffd84a" if beaten else "#3a3a3a", "center")
	for pb in [[380.0, -1, "<"], [850.0, 1, ">"]]:
		var idp: String = "cnp" + str(pb[1])
		rect(pb[0], py + 14, 50, 50, "#ff8a1f" if hover_btn != idp else "#ffb15c")
		txt(pb[2], pb[0] + 25, py + 50, 30, "#ffffff", "center")
		var pd: int = pb[1]
		add_btn(pb[0], py + 14, 50, 50, idp, func():
			var ni: int = posmod(int(CU.get("preset", 0)) + pd, game.CN_PRESETS.size())
			CU.preset = ni
			for kk2 in game.CN_PRESETS[ni][1]:
				CU[kk2] = game.CN_PRESETS[ni][1][kk2]
			save.call())
	txt(pn, 640, py + 52, 34, "#ffffff", "center")
	big_btn(40, 650, 200, 58, "< BACK", "back", func():
		game.scene_ = "menu"
		game.scene_t = 0.0, true, 24)
	big_btn(HW - 260, 640, 220, 68, "READY", "startc", func(): game.new_game(8), true, 34)
	vhs_osd(game.scene_t)

func draw_ending() -> void:
	var G = game.G
	rect(0, 0, HW, HH, "#0a0612")
	var cx = HW / 2
	rect(cx - 250, 90, 500, 380, "#e8e2cc")
	txt("VOXIE'S FUN FACTORY", cx, 140, 26, "#3b1d6e", "center")
	txt("Pay stub – night guard", cx, 172, 18, "#333333", "center")
	rect(cx - 220, 190, 440, 2, "#999999")
	var rows = [["Worked", ("7" if G.night == 7 else "5") + " nights"], ["Hourly wage", "$4.00"], ["Night bonus", "$0.10"], ["Total", "$120.50"]]
	for i in rows.size():
		txt(rows[i][0], cx - 210, 230 + i * 36, 20, "#222222")
		txt(rows[i][1], cx + 210, 230 + i * 36, 20, "#222222", "right")
	if game.scene_t > 2:
		txt("D. kicked you out at five. But Voxie's isn't closed yet…" if G.night == 7 else "Normal ending. But who is actually inside the suit? (Night 6 unlocked)", cx, 520, 22, "#ff8bea", "center")
	if game.scene_t > 3:
		big_btn(cx - 200, 570, 400, 56, "CONTINUE" if G.night == 7 else "MENU", "menu", func():
			if game.G.night == 7:
				game.egg.start()
			else:
				game.to_menu())

# ---------- DEV ----------
func dev_act(f: Callable, msg: String) -> Callable:
	return func():
		f.call()
		game.audio.sfx("click")
		game.DEV.msg = msg
		game.DEV.msgT = 1.5

func draw_dev(t: float) -> void:
	var DEV: Dictionary = game.DEV
	var G = game.G
	dev_frames += 1
	dev_fpsT += game.frame_dt
	if dev_fpsT > 0.5:
		dev_fps = int(round(dev_frames / dev_fpsT))
		dev_frames = 0
		dev_fpsT = 0.0
	if not DEV.on:
		return
	big_btn(HW - 120, 66, 96, 34, "DEV ✕" if DEV.panel else "DEV", "devp", func(): DEV.panel = not DEV.panel, true, 16)
	txt(str(dev_fps) + " FPS", HW - 128, 90, 14, "#ff6b6b" if dev_fps < 25 else "#5dff8a", "right")
	if not DEV.panel:
		return
	var x = 20.0
	var y = 110.0
	var w = 380.0
	rr(x, y, w, 520, 10, Color(0, 0.04, 0.016, 0.86), "#5dff8a", 1)
	var L = func(s: String, i: int, c := "#9fffb8"): txt(s, x + 12, y + 22 + i * 17, 13, c)
	var roam: Dictionary = game.roam
	L.call("DEV · noc " + str(G.night) + " · time " + "%.1f" % G.t + " s (" + str(game.hour_of()) + ":00) · proud " + "%.1f" % G.power + " %", 0, "#ffffff")
	L.call("scene " + game.scene_ + " · cams " + (G.cam if G.cams else "-") + " · usage " + str(game.usage()) + " · roam " + ("%.1f,%.1f" % [roam.pos.x, roam.pos.z] if roam.on else "no"), 1)
	var ais: Array = game.ai_list()
	for i in ais.size():
		var a: Dictionary = ais[i]
		L.call(game._ai_def(a.id).ch.name + ": " + a.pos + " lvl " + str(game.lvl(a)) + " t " + "%.1f" % a.timer + " lit " + "%.1f" % a.lit + (" ATTACK" if a.attack else "") + (" CHASE" if a.chase else "") + (" BROKEN" if a.broken else "") + (" OFF" if a.off else ""), 2 + i, "#ff6b6b" if a.attack else "#9fffb8")
	L.call("god " + str(DEV.god) + " · freeze " + str(DEV.freeze) + " · noclip " + str(DEV.noclip), 4, "#ffe46b")
	var B = [
		["+1 HODINA", func(): game.G.t = minf(6 * game.HOUR - 1, game.G.t + game.HOUR)], ["SKOK NA 6:00", func(): game.G.t = 6 * game.HOUR - 0.1], ["PROUD 100 %", func(): game.G.power = 100.0],
		["GOD " + ("ON" if DEV.god else "OFF"), func(): DEV.god = not DEV.god], ["FREEZE AI " + ("ON" if DEV.freeze else "OFF"), func(): DEV.freeze = not DEV.freeze], ["NOCLIP " + ("ON" if DEV.noclip else "OFF"), func(): DEV.noclip = not DEV.noclip],
		["DEBUG MAP " + ("ON" if DEV.map else "OFF"), func(): DEV.map = not DEV.map], ["CAMERAS OFFLINE", func():
			if game.G.sys == null:
				game.G.sys = {"broken": false, "next": 99.0}
			game.G.sys.broken = true], ["VOXIE → DOOR", func(): game.move_to(game.G.vox, "DOOR")],
		["COCOA → DOOR", func():
			if not game.G.coc.off:
				game.G.coc.broken = false
				game.move_to(game.G.coc, "cDOOR")], ["VOXIE → STAGE", func(): game.move_to(game.G.vox, "1A")], ["JUMPSCARE", func():
			var gd: bool = DEV.god
			DEV.god = false
			game.jumpscare(game.G.vox)
			DEV.god = gd],
		["POWER OUTAGE", game.power_out], ["MENU", game.to_menu],
	]
	for i in B.size():
		big_btn(x + 10 + (i % 3) * 122, y + 100 + floor(i / 3.0) * 52, 116, 44, B[i][0], "dv" + str(i), dev_act(B[i][1], B[i][0]), true, 12)
	if DEV.msgT > 0:
		DEV.msgT -= game.frame_dt
		txt("✓ " + DEV.msg, x + 12, y + 505, 14, "#5dff8a")
	if DEV.map:
		draw_debug_map(HW - 330, 120, 300)

func draw_debug_map(mx: float, my: float, mw: float) -> void:
	var X0 = -23.0
	var X1 = 23.0
	var Z0 = -31.0
	var Z1 = 7.0
	var k = mw / (X1 - X0)
	var mh = (Z1 - Z0) * k
	var P = func(x: float, z: float) -> Vector2: return Vector2(mx + (x - X0) * k, my + (z - Z0) * k)
	rr(mx - 8, my - 8, mw + 16, mh + 16, 8, Color(0, 0, 0, 0.8))
	for id in game.ROOMS:
		var r: Dictionary = game.ROOMS[id]
		var a: Vector2 = P.call(r.x0, r.z0)
		draw_rect(Rect2(a.x, a.y, (r.x1 - r.x0) * k, (r.z1 - r.z0) * k), C("#3a6a4a"), false, 1)
		txt(id, a.x + 3, a.y + 11, 10, "#5a8a6a")
	for g in game.GAPS:
		var a: Vector2 = P.call(g.r[0], g.r[1])
		rect(a.x, a.y, (g.r[2] - g.r[0]) * k, (g.r[3] - g.r[1]) * k, Color(1, 0.24, 0.24, 0.7) if (g.door != null and game.door_of(g.door)) else Color(0.36, 1, 0.54, 0.35))
	for id in game.CAMS:
		var a: Vector2 = P.call(game.CAMS[id].pos[0], game.CAMS[id].pos[2])
		rect(a.x - 2, a.y - 2, 4, 4, "#7ff4ff")
	for a in game.ai_list():
		if a.off:
			continue
		var ch = game._ai_def(a.id).ch
		var col = "#ff8bea" if a.id == "V" else "#ffc9a0"
		if a.path:
			var pts = PackedVector2Array()
			for v in a.path.pts:
				pts.append(P.call(v.x, v.z))
			if pts.size() > 1:
				draw_polyline(pts, C(col), 1)
		var p: Vector2 = P.call(ch.root.position.x, ch.root.position.z)
		circle(p.x, p.y, 5, col)
	var me: Vector3 = game.roam.pos if game.roam.on else game.OFFICE_EYE
	var yaw: float = game.roam.yaw if game.roam.on else game.G.look
	var p: Vector2 = P.call(me.x, me.z)
	circle(p.x, p.y, 5, "#ffffff")
	line(p.x, p.y, p.x - sin(yaw) * 14, p.y - cos(yaw) * 14, "#ffffff", 1)
	txt("■ Voxie  ■ Cocoa  ● you  ▪ camera", mx, my + mh + 22, 12, "#9fffb8")

func draw_dev_menu(t: float) -> void:
	var DEV: Dictionary = game.DEV
	rect(0, 0, HW, HH, Color(0, 0.03, 0.016, 0.9))
	scanlines()
	var cx = HW / 2
	txt("🛠 DEV TOOLS", cx, 80, 44, "#5dff8a", "center")
	txt("7 Night's at Voxie's 1 v3.1.0 · for creators and testing", cx, 110, 16, "#9fffb8", "center")
	big_btn(cx - 420, 140, 400, 50, "IN-GAME DEV PANEL: " + ("ON" if DEV.on else "OFF"), "dvon", func():
		DEV.on = not DEV.on
		game.st_set("voxies_dev", DEV.on), true, 18)
	big_btn(cx + 20, 140, 400, 50, "UNLOCK ALL", "dvun", dev_act(func():
		game.progress = 7
		game.st_set("voxies_night", 7)
		game.st_set("voxies_n7", true)
		game.st_set("voxies_secret", true)
		game.st_set("voxies_fire", true)
		game.beaten = true
		game.st_set("voxies_beaten", true), "unlocked"), true, 18)
	txt("Spustit noc:", cx - 420, 230, 18, "#9fffb8")
	for n in range(1, 9):
		var nn = n
		big_btn(cx - 420 + (n - 1) * 104, 242, 96, 46, "CUSTOM" if n == 8 else "NIGHT " + str(n), "dvn" + str(n), func():
			DEV.on = true
			game.new_game(nn), true, 16)
	txt("Minihry:", cx - 420, 330, 18, "#9fffb8")
	var ms = [2, 3, 4, 5]
	for i in 4:
		var n: int = ms[i]
		big_btn(cx - 420 + i * 210, 342, 200, 46, String(game.T.MINIS[str(n)].title).replace("ARCHIV 1997 · ", ""), "dvm" + str(n), func():
			start_mini(n)
			M.extras = true, true, 15)
	txt("Endings and scenes:", cx - 420, 430, 18, "#9fffb8")
	big_btn(cx - 420, 442, 270, 46, "SECRET ENDING", "dvs", func():
		game.scene_ = "secret"
		game.scene_t = 0.0, true, 16)
	big_btn(cx - 140, 442, 270, 46, "NEWSPAPER (FIRE)", "dvnw", func(): game.go_news(false), true, 16)
	big_btn(cx + 140, 442, 280, 46, "RESET PROGRESS", "dvr", dev_act(func():
		for k in ["voxies_night", "voxies_n7", "voxies_secret", "voxies_fire", "voxies_beaten", "voxies_promise", "voxies_custom", "voxies_ema"]:
			game.store.erase(k)
		game.st_set("voxies_dev", DEV.on)
		game.progress = 1
		game.beaten = false, "reset"), true, 16)
	for n in range(1, 8):
		var dn = n
		big_btn(cx - 420 + (n - 1) * 120, 494, 112, 40, "DAY " + str(n), "dvd" + str(n), func():
			DEV.on = true
			game.day.start_day(dn), true, 15)
	txt("In game: DEV button top right or key ` / F1", cx, 556, 16, "#9fffb8", "center")
	if DEV.msgT > 0:
		DEV.msgT -= game.frame_dt
		txt("✓ " + DEV.msg, cx, 580, 18, "#5dff8a", "center")
	big_btn(cx - 150, 610, 300, 52, "← MENU", "dvb", func():
		game.scene_ = "menu"
		game.scene_t = 0.0, true, 20)

# ---------- EXTRAS ----------
func draw_extras(t: float) -> void:
	var tabs = [["chars", "CHARACTERS"], ["map", "MAP"], ["mini", "MINIGAMES"], ["ends", "ENDINGS"], ["song", "SONG"]]
	if EX.page != "chars":
		rect(0, 0, HW, HH, Color(0.03, 0.016, 0.055, 0.9))
		scanlines()
	neon("★ EXTRAS", 40, 60, 38, "#ffe46b", 16, "left")
	for i in tabs.size():
		var id: String = tabs[i][0]
		big_btn(270 + i * 160, 26, 150, 44, tabs[i][1], "ext" + id, func():
			EX.page = id
			EX.scare = -1.0, true, 17)
		if EX.page == id:
			rect(270 + i * 160, 72, 150, 4, "#ffe46b")
	big_btn(HW - 180, 26, 160, 44, "← MENU", "exb", func():
		game.scene_ = "menu"
		game.scene_t = 0.0
		game.menu_spots(), true, 17)
	if EX.page == "chars":
		var b: Dictionary = game.T.BIOS[EX.idx]
		var x = HW - 520
		rr(x, 110, 490, 470, 12, Color(0, 0, 0, 0.72))
		neon(b.name, x + 245, 160, 40, b.col, 16)
		txt(b.sub, x + 245, 190, 15, "#cccccc", "center")
		var ls = wrapt(b.text, 450, 17)
		for i in ls.size():
			txt(ls[i], x + 20, 230 + i * 24, 17, "#ffffff")
		if EX.idx == 0:
			big_btn(x + 20, 436, 450, 52, "🔌 JUMPSCARE AT 0 % POWER", "exj0", func():
				EX.scare = 0.0
				game.scare_kind = "dark"
				game.audio.start_music_box(14.0)
				game.say_later(1.0, game.audio.stop_music_box)
				game.say_later(1.0, func(): game.audio.scare("V")), EX.scare < 0, 17)
		big_btn(x + 20, 500, 220, 56, "😱 JUMPSCARE", "exj", func():
			game.scare_kind = "classic"
			EX.scare = 0.0
			var who = ["V", "C", "V"][EX.idx]
			game.audio.scare(who)
			if EX.idx == 2:
				game.SQ["talk"] = game.t_now + game.audio.voice("S|" + game.pick(game.T.LINES_S.scare), 0.9, 0.0, false)
			if EX.idx < 2:
				game.audio.voice(("Vex|" if who == "V" else "Cex|") + game.pick(game._ai_def(who).lines.scare), 0.8, 0.0, false), EX.scare < 0, 18)
		big_btn(x + 250, 500, 220, 56, ["COCOA ▶", "SQUIRM ▶", "VOXIE ▶"][EX.idx], "exn", func():
			EX.idx = (EX.idx + 1) % 3
			EX.scare = -1.0, true, 18)
		if game.scare_kind == "dark" and EX.scare >= 0:
			if EX.scare > 1.0:
				rect(0, 0, HW, HH, Color(0, 0.35, 0.08, 0.5) if int(floor(EX.scare * 14)) % 2 else Color(0, 0, 0, 0.9))
			noise(0.15)
		elif EX.scare >= 0 and EX.scare < 0.05:
			rect(0, 0, HW, HH, "#ffffff")
	elif EX.page == "map":
		var sc = 1.55
		var mx = 70.0
		var my = 110.0
		save_()
		translate(mx, my)
		scale_(sc, sc)
		for l in game.T.LINKS:
			var A: Array = game.T.MAP[l[0]]
			var B2: Array = game.T.MAP[l[1]]
			line(A[0] + A[2] / 2, A[1] + A[3] / 2, B2[0] + B2[2] / 2, B2[1] + B2[3] / 2, Color(1, 1, 1, 0.25), 6)
		for id in game.T.MAP:
			var r: Array = game.T.MAP[id]
			var sel: bool = EX.room == id
			rect(r[0], r[1], r[2], r[3], "#7a2a6a" if sel else ("#3a2650" if id == "TY" else "#2a2a34"))
			draw_rect(Rect2(r[0], r[1], r[2], r[3]), C("#ff8bea" if sel else "#888888"), false, 2)
			txt("TY" if id == "TY" else ("🔒" if id == "X" else id), r[0] + r[2] / 2, r[1] + r[3] / 2 + 5, 13, "#ffffff", "center")
			var rid: String = id
			add_btn(r[0], r[1], r[2], r[3], "exr" + id, func(): EX.room = rid)
		restore_()
		var x = 760.0
		rr(x, 120, HW - x - 40, 420, 12, Color(0, 0, 0, 0.6))
		txt("Voxie's Fun Factory map", x + 20, 160, 24, "#ffe46b")
		if EX.room != null:
			var rm: String = EX.room
			txt("CAM " + rm + " – " + game.CAMS[rm].name if game.CAMS.has(rm) else ("Locked room" if rm == "X" else "Office"), x + 20, 210, 20, "#ff8bea")
			var info: String = game.T.ROOM_INFO.get(rm, "")
			if rm == "X":
				info = "Mr. Vojtěch's office: desk, chair, bookcase, safe and filing cabinets. Locked since 1997."
			if rm == "2":
				info += " The pizza oven, order ticket and tables with pizza."
			if rm == "7":
				info += " The purple ticket booth."
			var ls = wrapt(info, HW - x - 80, 18)
			for i in ls.size():
				txt(ls[i], x + 20, 245 + i * 26, 18, "#ffffff")
		else:
			txt("Tap a room.", x + 20, 210, 18, "#aaaaaa")
		txt("Voxie: Stage → Main Hall → Corridor/Restrooms → West Hall", x + 20, 440, 15, "#ffb3f0")
		txt("Cocoa: Arcade → Kitchen/Corridor → East Hall", x + 20, 466, 15, "#ffd2b0")
	elif EX.page == "mini":
		var ms = [2, 3, 4, 5, 6, 7]
		for i in 6:
			var n: int = ms[i]
			var y = 100.0 + i * 100
			var D: Dictionary = game.T.MINIS[str(n)]
			rect(120, y, HW - 240, 88, Color(0.12, 0.03, 0.18, 0.6))
			draw_rect(Rect2(120, y, HW - 240, 88), C(Color(0.85, 0.85, 0.85, 0.5)), false, 2.0)
			vhs_text(D.title, 150, y + 34, 22)
			var ls = wrapt(D.intro, HW - 600, 15)
			for k in mini(2, ls.size()):
				txt(ls[k], 150, y + 58 + k * 20, 15, "#cccccc")
			big_btn(HW - 330, y + 18, 180, 52, "▶ PLAY", "exm" + str(n), func():
				start_mini(n)
				M.extras = true, true, 18)
	elif EX.page == "song":
		draw_song(t)
	elif EX.page == "ends":
		var sec: bool = game.st_get("voxies_secret", false)
		var fire: bool = game.st_get("voxies_fire", false)
		var cards = [
			[140.0, "Normal ending – paycheck", "Survive 5 nights. The night guard's pay stub.", game.beaten, func():
				game.new_game(5)
				game.audio.set_buzz(false)
				game.audio.stop_ambient()
				game.audio.stop_voice()
				game.G.call.on = false
				game.scene_ = "ending"
				game.scene_t = 0.0],
			[280.0, "Easter egg – After hours", "After night 7: Vojtěch inside Voxie, Ema inside Cocoa and the truth about D.", game.st_get("voxies_egg", false), func(): game.egg.start()],
			[420.0, "Fire – Maple Grove Record", "After night 7, Voxie's burned to the ground…", fire, func(): game.go_news(false)],
		]
		for cd in cards:
			var y: float = cd[0]
			rr(160, y, HW - 320, 120, 12, Color(0, 0, 0, 0.55))
			txt(cd[1] if cd[3] else "🔒 ???", 190, y + 44, 26, "#ffe46b" if cd[3] else "#666666")
			txt(cd[2] if cd[3] else "Not discovered yet.", 190, y + 80, 16, "#cccccc")
			if cd[3]:
				big_btn(HW - 380, y + 34, 180, 52, "▶ VIEW", "exe" + str(int(y)), cd[4], true, 17)

# ====================================================================
#  MINIHRY „ARCHIV 1997"
# ====================================================================
# ---------- denní minihry (minihry/nove_minihry.gd) ----------
func start_mini(n: int) -> void:
	game.audio.stop_menu_song()
	var D: Dictionary = game.T.MINIS[str(n)]
	M = {"hero": D.hero, "shake": 0.0, "blood": 0.0, "drips": [], "n": n, "def": D, "x": 120.0, "i": 0, "msg": D.intro, "msgT": 5.0, "phase": "play", "endT": 0.0, "dir": 0, "walk": 0.0, "hold": null, "keys": {}, "extras": false, "sl": null}
	game.scene_ = "mini"
	game.scene_t = 0.0
	game.audio.start_chip()

func _mini_dir() -> int:
	var d: int = M.hold.dir if M.hold else 0
	if M.keys.get("left") or M.keys.get("a"):
		d = -1
	if M.keys.get("right") or M.keys.get("d"):
		d = 1
	return d

func sl_update(dt: float) -> void:
	if M.sl == null:
		M.sl = {"ph": "walk", "t": 0.0, "dark": 0.0, "maxX": M.x, "turned": false, "gx": 0.0}
	var S: Dictionary = M.sl
	S.t += dt
	if S.ph == "walk":
		var d = _mini_dir()
		M.dir = d
		M.x = clampf(M.x + d * 240 * dt, 60, M.def.len - 200)
		if d != 0:
			M.walk += dt * 10
		S.maxX = maxf(S.maxX, M.x)
		S.dark = clampf(((S.maxX - 120) / (M.def.len - 320) - 0.2) / 0.55, 0, 1)
		if S.dark >= 1:
			S.ph = "eyes"
			S.t = 0.0
			S.gx = M.x + 90
			M.dir = 0
			game.audio.stop_chip()
			game.audio.sfx("sl_drone")
	elif S.ph == "eyes":
		if S.t > 1.4:
			S.ph = "turn"
			S.t = 0.0
			S.turned = true
	elif S.ph == "turn":
		if S.t > 0.9:
			S.ph = "glitch"
			S.t = 0.0
			game.audio.sfx("sl_glitch")
	elif S.ph == "glitch":
		if S.t > 1.1:
			S.ph = "black"
			S.t = 0.0
	elif S.ph == "black":
		if S.t > 1.2:
			M.phase = "end"
			M.endT = 10.0

func mini_update(dt: float) -> void:
	if not M:
		return
	M.msgT -= dt
	if M.phase == "play" and M.def.get("sl", false):
		sl_update(dt)
		return
	if M.phase == "play":
		var d = _mini_dir()
		M.dir = d
		M.x = clampf(M.x + d * 240 * dt, 60, M.def.len - 60)
		if d != 0:
			M.walk += dt * 10
		var g = M.def.goals[M.i] if M.i < M.def.goals.size() else null
		if g and absf(M.x - g.x) < 46:
			M.msg = g.text
			M.msgT = 4.5
			M.i += 1
			if g.has("become"):
				M.hero = g.become
				game.audio.sfx("clank")
				game.audio.sfx("clank")
			if g.has("shake"):
				M.shake = g.shake
				if M.def.bg == "backstage":
					M.blood = minf(1, M.blood + g.shake * 0.5)
				for k in 3:
					game.say_later(k * 0.22, func(): game.audio.sfx("clank", randf_range(-0.5, 0.5)))
				game.audio.sfx("mini_shake")
			else:
				game.audio.sfx("mini_goal")
		M.shake = maxf(0, M.shake - dt * 0.6)
		if not g and M.msgT < 0:
			M.phase = "end"
			M.endT = 0.0
			game.audio.stop_chip()
			game.audio.sfx("powerdown")
	else:
		M.endT += dt

func sprite(kind: String, x: float, y: float, c, t: float, f := 1.0) -> void:
	var P = 6.0 * f
	var R = func(a: float, b: float, w: float, h: float, col): px(x + a * P, y + b * P, w * P, h * P, col)
	var st = 1 if sin(t) > 0 else 0
	match kind:
		"voxie":
			R.call(-4, -24, 3, 3, "#5a3716"); R.call(1, -24, 3, 3, "#5a3716"); R.call(-4, -22, 8, 7, "#8a5a2b"); R.call(-3, -20, 2, 2, "#ffffff"); R.call(1, -20, 2, 2, "#ffffff"); R.call(-1, -17, 2, 1, "#2a1608"); R.call(-4, -15, 8, 8, "#8a5a2b"); R.call(-2, -14, 4, 1, "#ff2bd6"); R.call(-2, -12, 4, 4, "#d6a064")
			R.call(-3, -7, 2, 7 - st, "#8a5a2b"); R.call(1, -7, 2, 6 + st, "#8a5a2b")
		"bunny":
			R.call(-3, -30, 2, 8, "#7a4a2a"); R.call(1, -30, 2, 8, "#7a4a2a"); R.call(-4, -22, 8, 7, "#9a6238"); R.call(-3, -20, 2, 2, "#111111"); R.call(1, -20, 2, 2, "#111111"); R.call(-1, -17, 2, 1, "#5a2a1a"); R.call(-3, -15, 6, 1, "#ffffff"); R.call(-3, -14, 6, 7, "#9a6238")
			R.call(-3, -7, 2, 7 - st, "#9a6238"); R.call(1, -7, 2, 6 + st, "#9a6238")
		"guard":
			R.call(-3, -23, 6, 2, "#1a2a5a"); R.call(-3, -21, 6, 5, "#e0b090"); R.call(-2, -19, 1, 1, "#111111"); R.call(1, -19, 1, 1, "#111111"); R.call(-4, -16, 8, 9, "#2a3a7a"); R.call(-1, -15, 2, 1, "#ffe46b")
			R.call(-3, -7, 2, 7 - st, "#1a1a2a"); R.call(1, -7, 2, 6 + st, "#1a1a2a")
			draw_colored_polygon(PackedVector2Array([Vector2(x + 4 * P, y - 13 * P), Vector2(x + 60 * P, y - 30 * P), Vector2(x + 60 * P, y + 2 * P)]), C(Color(1, 0.95, 0.77, 0.18)))
		"man":
			R.call(-3, -25, 6, 2, "#3a2412"); R.call(-3, -23, 6, 6, "#e0b090"); R.call(-2, -21, 1, 1, "#111111"); R.call(1, -21, 1, 1, "#111111"); R.call(-3, -21, 6, 1, Color(0, 0, 0, 0.4)); R.call(-1, -18, 2, 1, "#a05040"); R.call(-4, -17, 8, 10, "#2a7a4a"); R.call(-1, -16, 2, 1, "#ffe46b")
			R.call(-3, -7, 2, 7 - st, "#2a2a3a"); R.call(1, -7, 2, 6 + st, "#2a2a3a")
		"suit":
			R.call(-6, -2, 12, 2, "#333333"); R.call(-1, -6, 2, 4, "#555555"); R.call(-4, -24, 3, 3, "#4a2e12"); R.call(1, -24, 3, 3, "#4a2e12"); R.call(-4, -22, 8, 7, "#6a4420"); R.call(-3, -20, 2, 2, "#111111"); R.call(1, -20, 2, 2, "#111111"); R.call(-4, -15, 8, 9, "#6a4420"); R.call(-2, -14, 4, 1, "#a01a8a")
			for i in 4:
				R.call(-3 + i * 2, -12 + (i % 2) * 3, 1, 1, "#c0c0c0")
		"squirm":
			R.call(-2, -28, 4, 3, "#ff2bd6"); R.call(-1, -31, 2, 3, "#ffe46b"); R.call(-4, -25, 8, 8, "#37c8a3"); R.call(-3, -23, 2, 2, "#111111"); R.call(1, -23, 2, 2, "#111111"); R.call(-2, -19, 4, 1, "#ffffff"); R.call(-3, -17, 6, 6, "#2aa184"); R.call(-3, -11, 6, 2, "#37c8a3"); R.call(-3, -9, 6, 2, "#2aa184")
			R.call(-3, -7, 2, 7 - st, "#2aa184"); R.call(1, -7, 2, 6 + st, "#2aa184")
			R.call(3, -14, 5, 5, "#8a5a2b"); R.call(7, -18, 2, 5, "#6a4420"); R.call(4, -13, 2, 2, "#2a1608")
		"guitar":
			R.call(-3, -12, 6, 6, "#ff8bea"); R.call(-1, -10, 2, 2, "#2a1608"); R.call(2, -18, 2, 7, "#ff8bea"); R.call(2, -20, 3, 2, "#d64bb0")
		"note":
			R.call(-1, -22, 1, 12, "#7ff4ff"); R.call(-1, -22, 4, 2, "#7ff4ff"); R.call(-3, -12, 3, 3, "#7ff4ff"); R.call(2, -10, 3, 3, "#ff8bea"); R.call(4, -20, 1, 10, "#ff8bea")
		"pizza":
			R.call(-6, -14, 12, 2, "#dddddd"); R.call(-5, -16, 10, 2, "#ffb000"); R.call(-4, -16, 2, 1, "#d01020"); R.call(1, -16, 2, 1, "#d01020"); R.call(-1, -14, 2, 14, "#6a4a2a")
		"chip":
			R.call(-4, -16, 8, 8, "#1a3a2a"); R.call(-2, -14, 4, 4, "#37c8a3"); R.call(-1, -13, 2, 1, "#ffffff")
			for i in 4:
				R.call(-5, -15 + i * 2, 1, 1, "#c0c0c0"); R.call(4, -15 + i * 2, 1, 1, "#c0c0c0")
			R.call(-1, -8, 2, 8, "#333333")
		"camera":
			R.call(-4, -30, 8, 5, "#2a2a33"); R.call(4, -29, 3, 3, "#15151c"); R.call(5, -28, 1, 1, "#ff3b3b" if sin(t * 3) > 0 else "#660000"); R.call(-1, -25, 2, 25, "#22222a")
		"fire":
			R.call(-6, -4, 12, 4, "#3a2a1a")
			for i in 5:
				var fh = 6 + int(absf(sin(t * 4 + i * 1.7)) * 8)
				R.call(-5 + i * 2, -4 - fh, 2, fh, "#ff6b00" if i % 2 == 0 else "#ffb000")
			R.call(-2, -12, 4, 8, "#ffe46b")
		"burnt":
			R.call(-4, -24, 3, 3, "#1a120a"); R.call(1, -24, 3, 3, "#1a120a"); R.call(-4, -22, 8, 7, "#2a1c10"); R.call(-3, -20, 2, 2, "#ff3b3b"); R.call(1, -20, 2, 2, "#111111"); R.call(-1, -17, 2, 1, "#000000"); R.call(-4, -15, 8, 8, "#2a1c10"); R.call(-2, -12, 4, 4, "#17100a"); R.call(-3, -13, 1, 3, "#d01020"); R.call(2, -11, 1, 3, "#37c8a3")
			R.call(-3, -7, 2, 7 - st, "#2a1c10"); R.call(1, -7, 2, 6 + st, "#2a1c10")
		"leak":
			R.call(-8, -70, 16, 2, "#33333d")
			var kk = fmod(t * 2, 1.0)
			R.call(0, -68 + kk * 60, 1, 2, "#7ab8ff"); R.call(-3, -1, 6, 1, "#3a5a8a")
		"kid":
			R.call(-2, -15, 4, 2, c); R.call(-1, -17, 2, 2, "#ffe46b"); R.call(-2, -13, 4, 4, "#e8b890"); R.call(-1, -12, 1, 1, "#111111"); R.call(1, -12, 1, 1, "#111111"); R.call(-2, -9, 4, 5, c); R.call(-2, -4, 1, 4, "#333333"); R.call(1, -4, 1, 4, "#333333")
		"cake":
			R.call(-4, -8, 8, 1, "#dddddd"); R.call(-3, -12, 6, 4, "#ff8bea"); R.call(-3, -12, 6, 1, "#ffffff")
			for i in 3:
				R.call(-2 + i * 2, -14, 1, 2, "#ffffff")
				if sin(t * 3 + i) > -0.5:
					R.call(-2 + i * 2, -15, 1, 1, "#ffb000")
			R.call(-1, -8, 2, 8, "#6a4a2a")
		"cab":
			R.call(-4, -26, 8, 26, "#1d1a2a"); R.call(-3, -24, 6, 4, hsl(fmod(t * 60, 360), 0.8, 0.55)); R.call(-3, -19, 6, 1, "#ff3b3b")
		"tube":
			draw_arc(Vector2(x, y - 14 * P), 10 * P, 0, TAU, 48, C("#3bb2ff"), 3 * P)
			R.call(-1, -16, 1, 1, "#ffffff"); R.call(1, -16, 1, 1, "#ffffff")
		"shadow":
			var a0 = alpha
			alpha *= 0.85
			R.call(-5, -26, 3, 3, "#111111"); R.call(2, -26, 3, 3, "#111111"); R.call(-5, -24, 10, 24, "#0a0a0a")
			alpha = a0
		"door":
			R.call(-5, -30, 10, 30, "#3a2a1a"); R.call(-4, -34, 8, 3, "#1a6a2a"); R.call(3, -16, 1, 2, "#ffe46b")
		"paper":
			R.call(-12, -10, 24, 2, "#ffd000"); R.call(-4, -6, 8, 6, "#dddddd")
		"ticket":
			R.call(-5, -32, 10, 32, "#1a3a6a"); R.call(-6, -34, 12, 2, "#111111"); R.call(-3, -26, 6, 3, "#000000"); R.call(-2, -25, 4, 1, "#ff3b3b"); R.call(-1, -18, 2, 4, "#ffb3d0")
		"lock":
			R.call(-5, -30, 10, 30, "#2a2a2a"); R.call(-1, -16, 2, 3, "#ffe46b"); R.call(-4, -34, 8, 3, "#660000")

func sl_draw(cx: float, ground: float, t: float) -> void:
	var S = M.sl
	if S == null:
		return
	var P = 6.0
	var gx: float = (M.x + 90 if S.ph == "walk" else S.gx) - cx
	save_()
	if not S.turned:
		translate(gx, 0)
		scale_(0.62, 1)
		translate(-gx, 0)
	tint_k = S.dark
	sprite("guard", gx, ground, null, M.walk if S.ph == "walk" else 0.0, 1)
	tint_k = 0.0
	if S.dark >= 1:
		for o in [-2, 1]:
			for i in 3:
				rect(gx + o * P - i * 2, ground - 19 * P - i * 2, P + i * 4, P + i * 4, Color(1, 0, 0, 0.2))
			px(gx + o * P, ground - 19 * P, P, P, "#ff0000")
	restore_()
	if S.ph == "glitch":
		for i in 7:
			rect(0, randf() * HH, HW, 4 + randf() * 30, Color(1, 0, 0, 0.4) if randf() < 0.5 else Color(0, 0, 0, 0.7))
		noise(0.4)

func draw_mini(t: float) -> void:
	var D: Dictionary = M.def
	var ground = 560.0
	var cx = clampf(M.x - HW / 2, 0, D.len - HW)
	rect(0, 0, HW, HH, "#07040c")
	save_()
	if M.shake > 0:
		translate(randf_range(-12, 12) * M.shake, randf_range(-8, 8) * M.shake)
	var x = -fmod(cx * 0.5, 160.0)
	while x < HW:
		if D.bg == "party":
			px(x + 40, 140, 70, 90, "#2a1640")
			px(x + 50, 150, 50, 60, ["#ff2bd6", "#7ff4ff", "#ffe46b"][posmod(int(floor((x + cx * 0.5) / 160)), 3)])
		if D.bg == "arcade":
			px(x + 30, 260, 60, 180, "#120f20")
			px(x + 38, 275, 44, 30, hsl(fmod(x + t * 40, 360), 0.7, 0.45 if sin(t * 2 + x) > 0 else 0.25))
		if D.bg == "backstage":
			px(x + 10, 90, 150, 10, "#2a2a33"); px(x + 70, 100, 10, 140, "#22222a"); px(x + 30, 400, 60, 60, "#3a2a1a"); px(x + 36, 406, 48, 4, "#5a4a2a")
		if D.bg == "hall":
			px(x + 60, 120, 20, 8, "#333333" if sin(t * 9 + x) > 0.7 else "#fff3c4")
			px(x + 20, 230, 50, 70, "#3b1d6e")
		x += 160
	px(0, ground, HW, HH - ground, "#3a1a2a" if D.bg == "party" else "#151020")
	x = -fmod(cx, 48.0)
	while x < HW:
		px(x, ground, 24, 8, "#2a2040")
		x += 48
	for i in D.goals.size():
		var g: Dictionary = D.goals[i]
		var sx: float = g.x - cx
		if sx > -100 and sx < HW + 100:
			sprite(g.kind, sx, ground, g.get("c", "#ffffff"), t, 1)
			if i == M.i:
				txt("▼", sx, ground - (200 if g.kind == "bunny" else 230), 22, "#ffe46b", "center")
	sprite(M.hero, M.x - cx, ground, null, M.walk, 1)
	if D.get("sl", false):
		sl_draw(cx, ground, t)
	if M.blood > 0 and M.hero == "voxie":
		var hx: float = M.x - cx
		var P = 6.0
		var seams = [[-4, -15], [3, -15], [-4, -9], [3, -9], [-1, -16], [0, -22]]
		for i in mini(seams.size(), ceili(M.blood * seams.size())):
			var ln = 1 + int(floor(fmod(t * 3 + i * 0.7, 1.0) * 4 * M.blood))
			px(hx + seams[i][0] * P, ground + seams[i][1] * P, P, P * ln, "#9a0010")
			px(hx + seams[i][0] * P, ground + seams[i][1] * P, P, P, "#d01020")
		if randf() < M.blood * 0.25:
			M.drips.append({"x": M.x + randf_range(-20, 20), "y": ground - 60, "v": 0.0})
	for d in M.drips:
		d.v += 0.4
		d.y = minf(ground, d.y + d.v)
		px(d.x - cx, d.y, 6, 6, "#a00012")
	if M.drips.size() > 140:
		M.drips = M.drips.slice(20)
	restore_()
	if M.shake > 0.8 and randf() < 0.3:
		rect(0, 0, HW, HH, Color(0.47, 0, 0, 0.25))
	scanlines()
	noise(0.05)
	vignette(0.8)
	txt(D.title, HW / 2, 50, 26, "#7ff4ff", "center")
	if D.get("sl", false) and M.sl and M.sl.ph == "black":
		rect(0, 0, HW, HH, "#000000")
	elif M.phase == "play":
		if M.msgT > 0:
			var ls = wrapt(M.msg, 760, 21)
			rr(HW / 2 - 400, 80, 800, ls.size() * 28 + 22, 10, Color(0, 0, 0, 0.75))
			for i in ls.size():
				txt(ls[i], HW / 2, 108 + i * 28, 21, "#ffffff", "center")
		txt("◀ hold left · hold right ▶", HW / 2, 690, 16, "#888888", "center")
		big_btn(HW - 210, 20, 190, 40, "SKIP ▶▶", "skip", func():
			M.phase = "end"
			M.endT = 10.0
			game.audio.stop_chip(), true, 16)
	else:
		rect(0, 0, HW, HH, Color(0, 0, 0, minf(0.85, M.endT * 0.5)))
		if D.bg == "backstage":
			var xx = 0
			while xx < HW:
				var h = maxf(0, (M.endT * 60 - (xx * 37 % 90)) * (0.4 + (xx * 13 % 7) / 7.0))
				px(xx, 0, 12, minf(HH * 0.55, h), "#6a000c")
				px(xx, minf(HH * 0.55, h), 12, 6, "#a00012")
				xx += 12
		if randf() < 0.1:
			noise(0.3)
		for i in D.end.size():
			if M.endT > 1 + i * 2.6:
				var ws = wrapt(D.end[i], 900, 24)
				for k in ws.size():
					txt(ws[k], HW / 2, 250 + i * 90 + k * 30, 24, "#ff8bea" if i == D.end.size() - 1 else "#ffffff", "center")
		if M.endT > 1 + D.end.size() * 2.6:
			big_btn(HW / 2 - 200, 560, 400, 56, "BACK TO EXTRAS" if M.extras else ("CONTINUE" if M.n == 7 else "START NIGHT " + str(M.n)), "go", func():
				var n: int = M.n
				var ex: bool = M.extras
				M = null
				game.audio.stop_chip()
				if ex:
					game.scene_ = "extras"
					game.scene_t = 0.0
					game.audio.start_menu_song()
				elif n == 7:
					game.scene_ = "ending"
					game.scene_t = 0.0
				else:
					game.new_game(n))

func _hit(p: Vector2):
	for i in range(buttons.size() - 1, -1, -1):
		var b: Dictionary = buttons[i]
		if p.x >= b.x and p.x <= b.x + b.w and p.y >= b.y and p.y <= b.y + b.h:
			return b
	return null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if game.scene_ != "menu":
			game.to_menu()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position / HK
		if e.pressed:
			_down(e.index, p)
		else:
			_up(e.index)
	elif e is InputEventScreenDrag:
		_move(e.index, e.position / HK)
	elif e is InputEventMouseMotion:
		var p: Vector2 = e.position / HK
		var b = _hit(p)
		hover_btn = b.id if b else null
		var G = game.G
		if drag == null and G and game.scene_ == "play" and not G.cams and not game.roam.on and not b and e.button_mask == 0:
			var edge = HW * 0.12
			G.lookV = 1.6 * (1 - p.x / edge) if p.x < edge else (-1.6 * (1 - (HW - p.x) / edge) if p.x > HW - edge else 0.0)
	elif e is InputEventKey:
		_key(e)
	elif e is InputEventJoypadButton:
		_pad_button(e)

func _down(id: int, p: Vector2) -> void:
	var roam: Dictionary = game.roam
	var G = game.G
	if game.scene_ == "menu":
		game.audio.start_menu_song()
	if game.scene_ == "warning":
		game.scene_ = "menu"
		game.scene_t = 0.0
		return
	var b = _hit(p)
	if b and b.id == "sprint":
		roam.sprint = true
		roam["sprintId"] = id
		return
	if b:
		b.cb.call()
		return
	if game.scene_ == "intro":
		game.scene_ = "play"
		game.scene_t = 0.0
		game.audio.start_ambient()
		return
	if game.scene_ == "mini" and M:
		M.hold = {"id": id, "dir": -1 if p.x < HW / 2 else 1}
		return
	if game.scene_ == "play" and roam.on:
		if p.x < HW * 0.4 and p.y > HH * 0.35 and not roam.joy:
			roam.joy = {"id": id, "x": 150.0, "y": 560.0, "dx": 0.0, "dy": 0.0}
		else:
			roam.look = {"id": id, "x": p.x, "y": p.y, "yaw": roam.yaw, "pitch": roam.pitch}
		return
	if game.scene_ == "play" and not G.cams:
		drag = {"x": p.x, "look": G.look, "id": id}
		game.look_target = null

func _move(id: int, p: Vector2) -> void:
	var roam: Dictionary = game.roam
	var G = game.G
	if drag and drag.id == id and G:
		G.look = clampf(drag.look + (p.x - drag.x) / HW * 2.4, -1.15, 1.15)
	if roam.joy and roam.joy.id == id:
		var dx: float = (p.x - roam.joy.x) / 70
		var dy: float = (p.y - roam.joy.y) / 70
		var l = Vector2(dx, dy).length()
		if l > 1:
			dx /= l
			dy /= l
		roam.joy.dx = dx
		roam.joy.dy = dy
	if roam.look and roam.look.id == id:
		roam.yaw = roam.look.yaw - (p.x - roam.look.x) / HW * 3.2
		roam.pitch = clampf(roam.look.pitch - (p.y - roam.look.y) / HH * 2, -1, 1)
	if M and M.hold and M.hold.id == id:
		M.hold.dir = -1 if p.x < HW / 2 else 1

func _up(id: int) -> void:
	var roam: Dictionary = game.roam
	if roam.get("sprintId") == id:
		roam.sprint = false
		roam.sprintId = null
	if drag and drag.id == id:
		drag = null
	if roam.joy and roam.joy.id == id:
		roam.joy = null
	if roam.look and roam.look.id == id:
		roam.look = null
	if M and M.hold and M.hold.id == id:
		M.hold = null

func _keyname(e: InputEventKey) -> String:
	match e.keycode:
		KEY_LEFT: return "left"
		KEY_RIGHT: return "right"
		KEY_UP: return "up"
		KEY_DOWN: return "down"
		KEY_SPACE: return " "
		KEY_SHIFT: return "shift"
		KEY_ENTER: return "enter"
		KEY_F1: return "f1"
		KEY_QUOTELEFT: return "`"
		KEY_ESCAPE: return "escape"
	return OS.get_keycode_string(e.keycode).to_lower()

func _key(e: InputEventKey) -> void:
	var k = _keyname(e)
	var roam: Dictionary = game.roam
	var G = game.G
	if not e.pressed:
		roam.keys[k] = false
		if M:
			M.keys[k] = false
		if G and (k == "left" or k == "right"):
			G.lookV = 0.0
		return
	if e.echo:
		return
	if game.scene_ == "mini" and M:
		M.keys[k] = true
		return
	if game.scene_ == "dead" and game.scene_t > 0.8:
		if k == "r":
			game.new_game(G.night)
		elif k == "enter":
			game.to_menu()
		return
	if game.scene_ != "play":
		return
	if k == "`" or k == "f1":
		game.DEV.panel = not game.DEV.panel
		return
	if G.dialog:
		var n: Dictionary = game.T.DIALOG[G.dialog]
		var i = int(k) - 1 if k.is_valid_int() else -1
		if i >= 0 and i < n.o.size():
			game.choose(n.o[i][1])
		return
	if k == "p" and not roam.on:
		game.toggle_pc()
		return
	if roam.on:
		roam.keys[k] = true
		if k == "f":
			roam.flash = not roam.flash and not G.out
		if k == " ":
			if game.can_hit():
				game.hit_voxie()
			else:
				game.roam_jump()
		if k == "e":
			game.interact()
		if k == "r" or k == "enter":
			game.toggle_roam()
		return
	if k == "r":
		game.toggle_roam()
		return
	if k == "w" or k == "v":
		game.toggle_vent()
	elif k == "a":
		game.toggle_door("L")
	elif k == "d":
		game.toggle_door("R")
	elif k == "q" and not G.cams:
		game.set_light("L")
	elif k == "e" and not G.cams:
		game.set_light("R")
	elif k == " " or k == "s":
		game.toggle_cams()
	elif k == "left":
		G.lookV = 1.6
	elif k == "right":
		G.lookV = -1.6
	elif G.cams:
		var mp = {"1": "1A", "2": "1B", "3": "2", "4": "3", "5": "4", "6": "5", "7": "6", "8": "7", "9": "8", "0": "9"}
		if mp.has(k):
			game.select_cam(mp[k])

# ---------- odměna: písnička od fanouška ----------
var song_parts = []
func draw_song(t: float) -> void:
	if not game.st_get("voxies_secret", false) and not game.st_get("voxies_n7", false):
		rr(160, 200, HW - 320, 220, 12, Color(0, 0, 0, 0.6))
		txt("🔒 SONG LOCKED", HW / 2, 280, 32, "#666666", "center")
		txt("Unlocks after surviving night 7.", HW / 2, 330, 18, "#aaaaaa", "center")
		return
	if song_parts.is_empty():
		for blk in FileAccess.get_file_as_string("res://data/song.txt").strip_edges().split("\n\n"):
			song_parts.append(blk.split("\n"))
	var n = song_parts.size()
	EX.song = clampi(EX.song, 0, n - 1)
	var cx = HW / 2
	neon("FIVE NIGHTS AT VOXIE'S", cx, 140, 40, "#ff2bd6", 18)
	txt("fan song · reward for night 7", cx, 170, 15, "#ffd9f6", "center")
	var part: Array = song_parts[EX.song]
	rr(cx - 400, 190, 800, 420, 14, Color(0.04, 0.02, 0.07, 0.8), "#ff2bd6", 2)
	txt(part[0], cx, 228, 20, "#ffe46b", "center")
	for i in range(1, part.size()):
		var col = "#ffffff" if not part[i].begins_with("(") else "#ff8bea"
		txt(part[i], cx, 228 + i * 34 + 6 * sin(t * 2 + i) * 0.0, 21, col, "center")
	for i in 5:
		var c = hsl(fmod(t * 60 + i * 72, 360), 0.9, 0.6)
		circle(cx - 360 + i * 180, 600 + sin(t * 4 + i) * 6, 5, c)
	big_btn(cx - 400, 630, 180, 50, "◀ BACK", "sgp", func(): EX.song -= 1, EX.song > 0, 18)
	txt(str(EX.song + 1) + " / " + str(n), cx, 662, 20, "#cccccc", "center")
	big_btn(cx + 220, 630, 180, 50, "NEXT ▶", "sgn", func(): EX.song += 1, EX.song < n - 1, 18)

func draw_dayend() -> void:
	var n: int = game.G.day if game.G else 1
	neon("END OF DAY SHIFT", HW / 2, 240, 52, "#ffe46b", 18)
	txt("Day " + str(n) + " done. Voxie's is closing… and the night begins.", HW / 2, 300, 22, "#ffffff", "center")
	if game.scene_t > 1.2:
		big_btn(HW / 2 - 220, 380, 440, 60, "🌙 START NIGHT " + str(n), "dayn", func(): game.day.after_day(n), true, 22)
		big_btn(HW / 2 - 220, 460, 440, 52, "MENU", "menu", game.to_menu, true, 20)
	noise(0.05)

func draw_bsod() -> void:
	var t: float = game.scene_t
	var who: String = bsod.kind
	if t < 1.6:
		rect(0, 0, HW, HH, "#000000")
		noise(0.5)
		for i in 9:
			rect(0, randf() * HH, HW, 3 + randf() * 26, Color(1, 0, 0, 0.45) if randf() < 0.5 else Color(0, 0, 0, 0.8))
		if int(t * 12) % 2 == 0:
			txt("ERROR", HW / 2 + randf_range(-8, 8), HH / 2 - 20, 90, "#ff2020", "center")
			txt(("VOJTECH.SYS IS NOT RESPONDING" if who == "voxie" else "EMA.SYS – HEAD CONNECTION LOST"), HW / 2, HH / 2 + 40, 24, "#ffffff", "center")
		return
	# retro modrá obrazovka ve stylu starých Windows 9x
	rect(0, 0, HW, HH, "#0000aa")
	var cx = HW / 2
	var title = " VOXIE-OS " if who == "voxie" else " COCOA-OS "
	var tw0 = tw(title, 26)
	rect(cx - tw0 / 2 - 6, 150, tw0 + 12, 34, "#aaaaaa")
	txt(title, cx, 176, 26, "#0000aa", "center")
	var lines = [
		"A fatal exception 0E has occurred at 0028:C0019970",
		("in VXD VOJTECH(01) + 00001997. The suit operator is not responding." if who == "voxie" else "in VXD EMA(02) + 00001997. Head-to-body connection lost."),
		"The current application will be terminated.",
		"",
		"*  Press any key to terminate the application.",
		"*  Press CTRL+ALT+DEL to restart the animatronic.",
		"   You will lose any unsaved memories.",
	]
	for i in lines.size():
		txt(lines[i], 150, 250 + i * 34, 22, "#ffffff")
	var blink = "_" if int(t * 2) % 2 == 0 else " "
	txt("Tap to continue " + blink, cx, 560, 22, "#ffffff", "center")
	txt(("STOP: VOXIE_SPRINGLOCK_OPERATOR_LOST" if who == "voxie" else "STOP: COCOA_HEAD_DETACHED_EMA_NOT_FOUND"), cx, 620, 18, "#aaaaff", "center")
	scanlines()
	noise(0.04)

func draw_eggend(t: float) -> void:
	var st: float = game.scene_t
	if st < 9.0:
		draw_news(t)
		return
	rect(0, 0, HW, HH, "#050206")
	noise(0.06)
	var L = [
		"6:30 AM. Your phone rang.",
		"D.: \"Hey, thanks for tonight. Come in for the day shift tomorrow, okay? I'm counting on you.\"",
		"There was no shift tomorrow. No Voxie's either. Just a gas can with your fingerprints and your name on the time sheet.",
		"D. wanted you to show up the next day. So it would look like the culprit returned to the scene.",
		"EASTER EGG: AFTER HOURS",
	]
	for i in L.size():
		if st > 9.5 + i * 3.0:
			var last = i == L.size() - 1
			var ws = wrapt(L[i], 980, 34 if last else 22)
			for k in ws.size():
				if last:
					neon(ws[k], HW / 2, 560 + k * 30, 34, "#ff2bd6", 18)
				else:
					txt(ws[k], HW / 2, 150 + i * 95 + k * 28, 22, "#9fd0ff" if i == 1 else "#ffffff", "center")
	if st > 9.5 + L.size() * 3.0:
		big_btn(HW / 2 - 200, 620, 400, 56, "MENU", "menu", game.to_menu)

# ====================================================================
#  GAMEPAD – ovladač připojený k Androidu (Bluetooth / USB)
# ====================================================================
const PAD_NAMES := ["A", "B", "X", "Y", "SELECT", "HOME", "START", "L3", "R3", "LB", "RB", "D-UP", "D-DOWN", "D-LEFT", "D-RIGHT"]
const PAD_ACTIONS := [["cams", "CAMERAS"], ["doorL", "LEFT DOOR"], ["doorR", "RIGHT DOOR"], ["lightL", "LEFT LIGHT"], ["lightR", "RIGHT LIGHT"], ["vent", "VENT"], ["pc", "COMPUTER"], ["roam", "LEAVE / RETURN TO DESK"], ["flash", "FLASHLIGHT"], ["use", "INTERACT"], ["sprint", "SPRINT"], ["hang", "HANG UP PHONE"], ["confirm", "MENU: SELECT"], ["back", "MENU: BACK"]]
const PAD_DEFAULT := {"cams": 3, "doorL": 9, "doorR": 10, "lightL": 13, "lightR": 14, "vent": 12, "pc": 4, "roam": 2, "flash": 1, "use": 0, "sprint": 7, "hang": 11, "confirm": 0, "back": 1}
var pad_wait = null       # akce, které se právě přiřazuje tlačítko
var pad_look := false
var pad_rep := 0.0

func pad_map() -> Dictionary:
	var m: Dictionary = PAD_DEFAULT.duplicate()
	var saved = game.st_get("pad_map", {})
	for k in saved:
		m[k] = int(saved[k])
	return m

func _pad_name(i: int) -> String:
	return PAD_NAMES[i] if i >= 0 and i < PAD_NAMES.size() else "BTN " + str(i)

func _pad_button(e: InputEventJoypadButton) -> void:
	var g = game
	var sc: String = g.scene_
	var m := pad_map()
	if pad_wait != null:
		if e.pressed:
			var saved: Dictionary = g.st_get("pad_map", {})
			saved[pad_wait] = e.button_index
			g.st_set("pad_map", saved)
			pad_wait = null
			g.audio.sfx("click")
		return
	var acts := []
	for k in m:
		if m[k] == e.button_index:
			acts.append(k)
	if acts.is_empty():
		return
	var G = g.G
	if sc == "mini" and M:
		var mk = {"confirm": " ", "use": " ", "back": "escape", "lightL": "left", "lightR": "right", "hang": "up", "vent": "down"}
		for a in acts:
			if mk.has(a):
				M.keys[mk[a]] = e.pressed
				if a in ["confirm", "use"]:
					M.keys["enter"] = e.pressed
		if e.pressed and ("confirm" in acts) and hover_btn != null:
			_press_hover()
		return
	if sc == "play" and G:
		if "sprint" in acts:
			g.roam.keys["shift"] = e.pressed
		if not e.pressed:
			return
		if G.dialog:
			if "confirm" in acts or "use" in acts:
				var n: Dictionary = g.T.DIALOG[G.dialog]
				if n.o.size() > 0:
					g.choose(n.o[0][1])
			return
		for a in acts:
			match a:
				"cams": g.toggle_cams()
				"doorL": g.toggle_door("L")
				"doorR": g.toggle_door("R")
				"lightL":
					if not G.cams: g.set_light("L")
				"lightR":
					if not G.cams: g.set_light("R")
				"vent": g.toggle_vent()
				"pc": g.toggle_pc()
				"roam": g.toggle_roam()
				"hang": g.hang_up()
				"flash":
					if g.roam.on:
						g.roam.flash = not g.roam.flash and not G.out
				"use":
					if g.roam.on:
						if g.can_hit():
							g.hit_voxie()
						else:
							g.interact()
		return
	if not e.pressed:
		return
	# menu a ostatní obrazovky: D-pad posouvá výběr, A potvrdí, B zpět
	match e.button_index:
		JOY_BUTTON_DPAD_UP: _pad_nav(Vector2(0, -1))
		JOY_BUTTON_DPAD_DOWN: _pad_nav(Vector2(0, 1))
		JOY_BUTTON_DPAD_LEFT: _pad_nav(Vector2(-1, 0))
		JOY_BUTTON_DPAD_RIGHT: _pad_nav(Vector2(1, 0))
	if "confirm" in acts:
		_press_hover()
	elif "back" in acts:
		if sc == "padset":
			g.scene_ = "settings"
		elif sc == "dead":
			g.to_menu()
		elif sc != "menu":
			g.to_menu()

func _press_hover() -> void:
	for b in buttons:
		if b.id == hover_btn:
			b.cb.call()
			return

func _pad_nav(d: Vector2) -> void:
	if buttons.is_empty():
		return
	var cur = null
	for b in buttons:
		if b.id == hover_btn:
			cur = b
	if cur == null:
		hover_btn = buttons[0].id
		return
	var c0 := Vector2(cur.x + cur.w / 2, cur.y + cur.h / 2)
	var best = null
	var bs := 1e9
	for b in buttons:
		if b.id == cur.id or String(b.id).ends_with("_row") or String(b.id).begins_with("sl_"):
			continue
		var v := Vector2(b.x + b.w / 2, b.y + b.h / 2) - c0
		var along := v.dot(d)
		if along <= 4:
			continue
		var score := along + absf(v.dot(Vector2(d.y, d.x))) * 2.5
		if score < bs:
			bs = score
			best = b
	if best:
		hover_btn = best.id
		game.audio.sfx("click", 0.0, 0.3)

func _process(dt: float) -> void:
	if Input.get_connected_joypads().is_empty():
		return
	var lx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var ly := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	var dz := 0.22
	var g = game
	var G = g.G
	var sens: float = g.st_get("cam_sens", 1.0)
	if g.scene_ == "play" and G:
		var roam: Dictionary = g.roam
		if roam.on:
			if Vector2(lx, ly).length() > dz:
				roam.joy = {"id": -99, "x": 150.0, "y": 560.0, "dx": lx, "dy": ly}
			elif roam.joy and roam.joy.id == -99:
				roam.joy = null
			if absf(rx) > dz:
				roam.yaw -= rx * dt * 2.6 * sens
			if absf(ry) > dz:
				roam.pitch = clampf(roam.pitch - ry * dt * 2.0 * sens, -1.2, 1.2)
		elif not G.cams:
			var ax := rx if absf(rx) > absf(lx) else lx
			if absf(ax) > dz:
				G.lookV = -ax * 1.8 * sens
				pad_look = true
			elif pad_look:
				G.lookV = 0.0
				pad_look = false
		return
	if g.scene_ == "mini" and M:
		M.keys["left"] = lx < -0.5
		M.keys["right"] = lx > 0.5
		M.keys["up"] = ly < -0.5
		M.keys["down"] = ly > 0.5
		return
	# levá páčka v menu = D-pad s opakováním
	pad_rep -= dt
	var v := Vector2(lx, ly)
	if v.length() > 0.6 and pad_rep <= 0:
		pad_rep = 0.22
		_pad_nav(Vector2(signf(lx), 0) if absf(lx) > absf(ly) else Vector2(0, signf(ly)))
	elif v.length() < 0.3:
		pad_rep = 0.0

func draw_padset(t: float) -> void:
	var g = game
	vhs_bg(0.88)
	vhs_title("GAMEPAD SETUP", 30, 60, 40)
	var pads := Input.get_connected_joypads()
	txt(("CONNECTED: " + Input.get_joy_name(pads[0])) if pads.size() > 0 else "NO GAMEPAD CONNECTED – plug one in via USB or Bluetooth", 34, 94, 16, "#5ff2ee" if pads.size() > 0 else "#ff8bea")
	txt("Tap an action (or select it with A), then press the button you want for it.", 34, 120, 15, "#d0d0d0")
	var m := pad_map()
	for i in PAD_ACTIONS.size():
		var a: String = PAD_ACTIONS[i][0]
		var col := i / 7
		var x := 40.0 + col * 610.0
		var y := 150.0 + (i % 7) * 64.0
		var id := "pad_" + a
		var waiting: bool = pad_wait == a
		rect(x, y, 580, 52, Color(0.16, 0.04, 0.22, 0.9 if hover_btn == id else 0.55))
		draw_rect(Rect2(x, y, 580, 52), C("#ff4fd8" if (waiting or hover_btn == id) else "#777777"), false, 2.0)
		txt(PAD_ACTIONS[i][1], x + 18, y + 33, 18, "#ffffff")
		var bn: String = "PRESS A BUTTON..." if waiting else _pad_name(m.get(a, -1))
		rect(x + 380, y + 9, 186, 34, "#ffe46b" if waiting and sin(t * 8) > 0 else "#2a0a36")
		txt(bn, x + 473, y + 32, 16, "#14001c" if waiting and sin(t * 8) > 0 else "#ffe46b", "center")
		add_btn(x, y, 580, 52, id, func():
			pad_wait = a
			g.audio.sfx("click"))
	txt("Left stick = walk / look left-right at the desk · Right stick = look around · D-pad / stick = move in menus", 40, 618, 14, "#9a9a9a")
	big_btn(40, 650, 260, 50, "< BACK", "back", func():
		pad_wait = null
		g.scene_ = "settings"
		g.scene_t = 0.0, true, 22)
	big_btn(HW - 340, 650, 300, 50, "RESET TO DEFAULT", "padreset", func():
		g.store.erase("pad_map")
		g.st_set("pad_map", {})
		pad_wait = null
		g.audio.sfx("click"), true, 20)
