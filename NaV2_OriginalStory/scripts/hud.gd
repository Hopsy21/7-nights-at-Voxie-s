extends Control
## HUD NaV2 Remastered (Godot) – kreslení obrazovek a dotykové ovládání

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
var tint_k = 0.0
var drag = null
var touches = {}
var dev_fps = 60
var dev_fpsT = 0.0
var dev_frames = 0
var NEWS_WIN = []

var EX = {"page": "chars", "idx": 0, "rot": 0.0, "scare": -1.0, "room": null, "vAnim": "Idle", "cAnim": "Idle", "at": 0.0}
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
	var col: Color = c if c is Color else Color(c)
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

## všechny texty na obrazovce jdou přes překlad do angličtiny (hlasy zůstávají navázané na původní text)
var _en: Dictionary = {}
var _en_c := {}
func T(s: String) -> String:
	if _en.is_empty():
		_en = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
	if _en.exact.has(s):
		return _en.exact[s]
	if _en_c.has(s):
		return _en_c[s]
	var r := s
	for f in _en.frag:
		r = r.replace(f[0], f[1])
	if _en_c.size() > 3000:
		_en_c.clear()
	_en_c[s] = r
	return r

func tw(s: String, size: float) -> float:
	s = T(s)
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	s = T(s)
	var w = tw(s, size)
	var xx = x
	if align == "center":
		xx = x - w / 2
	elif align == "right":
		xx = x - w
	draw_string(font, Vector2(xx, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), C(col))

func neon(s: String, x: float, y: float, size: float, col, blur := 18.0, align := "center") -> void:
	var c: Color = Color(col) if col is String else col
	var glow = Color(c.r, c.g, c.b, 0.16)
	var r = blur / 5.0
	for i in 10:
		var a = i * TAU / 10
		txt(s, x + cos(a) * r, y + sin(a) * r, size, glow, align)
	txt(s, x, y, size, c, align)
	txt(s, x, y, size, "#ffffff", align)
	var a0 = alpha
	alpha *= 0.55
	txt(s, x, y, size, c, align)
	alpha = a0

func wrapt(s: String, max_w: float, size: float) -> Array:
	s = T(s)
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


# ====================================================================
#  NaV2: obrazovky a HUD
# ====================================================================
var joy = null
var mg_paper := false
var paper_n := 1
var MG = null
var inv_open := false
var inspect = null       # {"id":..., "rx":.., "ry":..}
var flash_id = -1

func btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 20.0, col := "#ff3b3b") -> void:
	var c = Color(col)
	rr(x, y, w, h, 10, (c if hover_btn == id else Color(0.47, 0.08, 0.08, 0.35)) if on else Color(1, 1, 1, 0.05), c if on else Color("#444444"), 2)
	while size > 9 and tw(label, size) > w - 14:
		size -= 1
	txt(label, x + w / 2, y + h / 2 + size * 0.36, size, "#ffffff" if on else "#666666", "center")
	if on:
		add_btn(x, y, w, h, id, cb)

func _msg(m: String) -> void:
	var ls = wrapt(m, 720, 19)
	for i in ls.size():
		txt(ls[i], HW / 2, 96 + i * 25, 19, "#ffd0d0", "center")

func wrap_txt(s: String, x: float, y: float, max_w: float, size: float, col) -> float:
	var ls = wrapt(s, max_w, size)
	for i in ls.size():
		txt(ls[i], x, y + i * size * 1.4, size, col)
	return y + ls.size() * size * 1.4

func draw_logo(x: float, y: float, s: float, ring_ := true) -> void:
	var u = s / 16
	var R = func(a: float, b: float, w: float, h: float, col: String): rect(x + a * u, y + b * u, w * u, h * u, col)
	var cc = Vector2(x + s / 2, y + s / 2)
	for i in 4:
		draw_arc(cc, s * 0.47, 0, TAU, 96, C(Color(1, 0.12, 0.12, 0.16)), s * 0.045 + (4 - i) * 4, true)
	draw_arc(cc, s * 0.47, 0, TAU, 96, C("#ff2020"), s * 0.045, true)
	draw_arc(cc, s * 0.42, 0, TAU, 96, C("#5a0a0a"), s * 0.012, true)
	R.call(10.2, 2.4, 3.2, 3.2, "#2a1808"); R.call(11, 3.2, 1.6, 1.6, "#6a2a2a"); R.call(3.4, 3.6, 1.2, 1.4, "#7a7f88")
	R.call(3, 4.4, 10, 7.4, "#5a3818"); R.call(3, 4.4, 10, 1, "#6a4420"); R.call(12, 4.4, 1, 7.4, "#3a2410")
	for a in [[4, 5, 2], [9.5, 6, 2.5], [5.5, 8.5, 1.5], [10.5, 9.5, 1.5]]:
		R.call(a[0], a[1], a[2], 1, "#1a0e06")
	R.call(4.4, 6.6, 2.6, 2.6, "#111111"); R.call(5.3, 7.5, 0.9, 0.9, "#ff1a1a")
	R.call(9, 7.6, 2.6, 2.6, "#e8e8e0"); R.call(9.9, 8.6, 1.1, 1.2, "#111111"); R.call(10.1, 10.2, 0.4, 1.4, "#902020")
	R.call(5.6, 10, 4.8, 1.8, "#8a6a40"); R.call(7.1, 10.1, 1.8, 0.9, "#1a0e06")
	R.call(3.6, 11.8, 8.8, 3.6, "#100604")
	for i in 6:
		R.call(4 + i * 1.4, 11.8, 0.9, 1, "#d8d0b0")
		R.call(4.3 + i * 1.4, 14.4, 0.9, 1, "#d8d0b0")
	R.call(13.2, 6, 0.5, 4, "#c0201a"); R.call(13.6, 7, 0.4, 3.5, "#2050c0")

func map_x(x: float) -> float:
	return (x + 28) * 6.75
func map_y(z: float) -> float:
	return (z + 28.5) * 7.9

# ---------------------------------------------------------------- hlavní kreslení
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
	match g.S:
		"loading":
			rect(0, 0, HW, HH, "#000000")
			draw_logo(HW / 2 - 90, 190, 180)
			txt("Načítám trosky…", HW / 2, 440, 22, "#ff8080", "center")
		"menu": draw_menu(t)
		"extras": draw_extras(t)
		"devmenu": draw_dev_menu(t)
		"intro": draw_intro()
		"custom": draw_custom(t)
		"settings": draw_settings(t)
		"mini": draw_mini(t)
		"paper1": draw_paper1(t)
		"home": draw_home(t)
		"finale": draw_finale(t)
		"news": draw_news(t)
		"boot": draw_boot(t)
		"arrest", "prison", "drive": game.scenes.draw(self, t)
		"play":
			draw_play(t)
			draw_dev(t)
		"scare":
			if g.scene_t < 0.05:
				rect(0, 0, HW, HH, "#ffffff")
			noise(0.12 + randf() * 0.12 + maxf(0, g.scene_t - 1.35) * 1.6)
			if g.scene_t > 1.45:
				rect(0, 0, HW, HH, Color(0, 0, 0, clampf((g.scene_t - 1.7) * 2.5, 0, 0.7)))
		"dead": draw_dead()
		"win": draw_end(true)
	if g.st_get("show_fps", false):
		txt(str(Engine.get_frames_per_second()) + " FPS", HW - 12, HH - 10, 14, "#ffff60", "right")

func clock_s() -> String:
	var h: int = game.hour()
	return ("0" if h == 0 else str(h)) + ":00"
func bat_bar(G) -> void:
	rr(24, 60, 180, 22, 6, "#111111")
	rect(27, 63, 174 * G.bat / 100.0, 16, "#ff4040" if G.bat < 25 else ("#ffb030" if G.bat < 50 else "#5dff8a"))
	txt("🔋 " + str(ceili(G.bat)) + " %", 212, 77, 16, "#cccccc")

func draw_play(t: float) -> void:
	var G = game.G
	if G.roam:
		draw_roam(t)
	else:
		draw_desk(t)
	draw_inventory(t)

func draw_desk(t: float) -> void:
	var G = game.G
	vignette(0.65)
	if G.monA > 0:
		save_()
		alpha = G.monA
		translate(0, (1 - G.monA) * HH)
		draw_computer(t)
		restore_()
	if G.monA < 0.5:
		# styl HUD z jedničky (ploché panely), červeno-černé, bez VHS
		txt("CUSTOM NIGHT" if G.custom else "NIGHT " + str(G.night), 24, 36, 20, "#f2f2f2")
		txt(clock_s(), HW - 24, 48, 40, "#f2f2f2", "right")
		var bx := 24.0
		var by := 582.0
		rect(bx, by, 220, 60, Color(0.08, 0.01, 0.01, 0.82))
		draw_rect(Rect2(bx, by, 220, 60), C(R_DARK), false, 1.5)
		txt("BATTERY  " + str(ceili(G.bat)) + "%", bx + 12, by + 24, 17, "#ff5050" if G.bat < 25 else "#f2f2f2")
		txt("USAGE", bx + 12, by + 48, 12, "#aa8080")
		var use := 1 + (1 if G.mon else 0) + (1 if G.flash else 0) + (1 if G.vox.get("lure") != null else 0)
		for i in 4:
			rect(bx + 70 + i * 22, by + 37, 18, 14, (R_MAIN if i >= 2 else "#ff8a8a") if i < use else "#2a1010")
	if not G.out:
		var lab = "▼  CLOSE COMPUTER  ▼" if G.mon else "▲  COMPUTER  ▲"
		var hov = hover_btn == "mon"
		var cy = 664.0 if G.mon else 652.0
		rect(HW / 2 - 240, cy, 480, 44, Color(0.25, 0.02, 0.02, 0.85) if hov else Color(0.08, 0.01, 0.01, 0.82))
		draw_rect(Rect2(HW / 2 - 240, cy, 480, 44), C(R_MAIN if hov else R_DARK), false, 2.0)
		txt(lab, HW / 2, cy + 29, 18, "#f2f2f2", "center")
		add_btn(HW / 2 - 240, cy, 480, 44, "mon", game.toggle_mon)
		if not G.mon:
			# baterka (držet)
			var fx = HW - 154.0
			var fy = 520.0
			rect(fx, fy, 130, 110, Color(0.9, 0.85, 0.7, 0.85) if G.flash else Color(0.08, 0.01, 0.01, 0.82))
			draw_rect(Rect2(fx, fy, 130, 110), C(R_MAIN if G.flash else R_DARK), false, 2.0)
			txt("🔦", fx + 65, fy + 62, 38, "#ffffff", "center")
			txt("FLASHLIGHT", fx + 65, fy + 94, 12, "#000000" if G.flash else "#f2f2f2", "center")
			add_btn(fx, fy, 130, 110, "flash", func(): pass)
			txt("◀ drag to look around ▶", HW / 2, 640, 12, "#6a5050", "center")
			var lh = hover_btn == "leave"
			rect(24, 532, 220, 40, Color(0.25, 0.02, 0.02, 0.85) if lh else Color(0.08, 0.01, 0.01, 0.82))
			draw_rect(Rect2(24, 532, 220, 40), C(R_MAIN if lh else R_DARK), false, 1.5)
			txt("⟵  LEAVE THE DESK", 134, 558, 15, "#f2f2f2", "center")
			add_btn(24, 532, 220, 40, "leave", game.leave_desk)
			task_line(24, 70)
	draw_speech(G.mon)
	if G.msgT > 0 and G.monA < 0.5:
		save_()
		alpha = minf(1, G.msgT)
		_msg(G.msg)
		restore_()
	if G.out:
		rect(0, 0, HW, HH, Color(0, 0, 0, minf(0.92, G.outT * 0.2)))
		if G.outT > 8 and randf() < 0.5:
			rect(HW / 2 - 30, 330, 10, 10, "#ff2020")
	if G.staticT > 0.5 and not G.mon:
		noise(0.15)

func draw_speech(mon: bool) -> void:
	var sp = game.speech
	if sp == null or sp.t >= sp.dur:
		return
	var sy = 574.0 if mon else 140.0
	var ls = wrapt(sp.text, 728, 19)
	rr(HW / 2 - 380, sy, 760, 36 + ls.size() * 26, 10, Color(0.08, 0, 0, 0.8))
	txt(sp.get("who", "Vojtěch"), HW / 2 - 364, sy + 22, 15, "#ff5050")
	save_()
	translate(randf_range(-1, 1), randf_range(-1, 1))
	for i in ls.size():
		txt(ls[i], HW / 2, sy + 50 + i * 26, 19, "#ffd8d8", "center")
	restore_()

## počítač ve stylu Windows 98 (rok 2002, CRT monitor): okno VOXIE-CAM na modrozelené ploše
func bevel(x: float, y: float, w: float, h: float, sunk := false, face := "#c0c0c0") -> void:
	rect(x, y, w, h, face)
	var lt = "#808080" if sunk else "#ffffff"
	var dk = "#ffffff" if sunk else "#404040"
	rect(x, y, w, 2, lt)
	rect(x, y, 2, h, lt)
	rect(x, y + h - 2, w, 2, dk)
	rect(x + w - 2, y, 2, h, dk)
	rect(x + 2, y + h - 4, w - 4, 2, "#808080" if not sunk else face)
	rect(x + w - 4, y + 2, 2, h - 4, "#808080" if not sunk else face)
func w98_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 15.0) -> void:
	var pressed = hover_btn == id
	bevel(x, y, w, h, pressed)
	while size > 9 and tw(label, size) > w - 12:
		size -= 1
	txt(label, x + w / 2 + (1 if pressed else 0), y + h / 2 + size * 0.36 + (1 if pressed else 0), size, "#000000" if on else "#808080", "center")
	if on:
		add_btn(x, y, w, h, id, cb)
func draw_computer(t: float) -> void:
	var G = game.G
	# rámeček CRT monitoru (béžový plast) a zaoblené zakřivené sklo
	rr(4, 4, HW - 8, HH - 8, 40, "#c8c0a8", "#8a8470", 6)
	var x0 = 44.0
	var y0 = 30.0
	var w = HW - 88
	var h = HH - 120
	rr(x0 - 6, y0 - 6, w + 12, h + 12, 26, "#151515")
	rect(x0, y0, w, h, "#008080")
	# ikony na ploše (klikací aplikace)
	var icons = [["cam", "📹", "CAMERAS"], ["web", "🌐", "INTERNET"], ["tapes", "📼", "D. TAPES"], ["fire", "🎞", "FIRE_CAM7.AVI"], ["bin", "🗑", "TRASH"]]
	for i in icons.size():
		var ic = icons[i]
		var iy = y0 + 14 + i * 82
		if pc.app == ic[0]:
			rect(x0 + 6, iy, 72, 70, Color(0, 0, 0.5, 0.6))
		txt(ic[1], x0 + 42, iy + 38, 30, "#ffffff", "center")
		txt(ic[2], x0 + 42, iy + 62, 10, "#ffffff", "center")
		var app: String = ic[0]
		add_btn(x0 + 6, iy, 72, 70, "ic" + app, func():
			pc.app = app
			pc.art = null
			game.audio.sfx("click"))
	var wx = x0 + 90
	var wy = y0 + 14
	var ww = w - 110
	var wh = h - 64
	if pc.app == "cam":
		cam_window(G, wx, wy, ww, wh, t)
	else:
		app_window(G, wx, wy, ww, wh, t)
	# hlavní panel Windows
	bevel(x0, y0 + h - 34, w, 34)
	bevel(x0 + 4, y0 + h - 30, 86, 26)
	txt("⊞ Start", x0 + 47, y0 + h - 11, 15, "#000000", "center")
	bevel(x0 + 98, y0 + h - 30, 230, 26, true)
	txt({"cam": "VOXIE-CAM 2.0", "web": "Web Browser", "tapes": "D. Tapes", "fire": "Media Player", "bin": "Trash"}[pc.app], x0 + 110, y0 + h - 11, 13, "#000000")
	bevel(x0 + w - 120, y0 + h - 30, 116, 26, true)
	txt("🔋 " + clock_s(), x0 + w - 62, y0 + h - 11, 13, "#000000", "center")
	# zakřivení a prokládání CRT
	var yy = y0
	while yy < y0 + h:
		rect(x0, yy, w, 1, Color(0, 0, 0, 0.16))
		yy += 3
	vignette(0.35)

func cam_window(G, wx: float, wy: float, ww: float, wh: float, t: float) -> void:
	# okno aplikace
	bevel(wx, wy, ww, wh)
	for i in 40:
		var k = i / 40.0
		rect(wx + 4 + (ww - 8) * k, wy + 4, (ww - 8) / 40.0 + 1, 24, Color(0, 0, 0.5).lerp(Color(0.06, 0.52, 0.82), k))
	txt("📹 VOXIE-CAM v2.0 - [CAM " + G.cam + "]", wx + 12, wy + 22, 15, "#ffffff")
	for i in 3:
		bevel(wx + ww - 70 + i * 22, wy + 7, 20, 18)
		txt(["_", "□", "×"][i], wx + ww - 60 + i * 22, wy + 21, 13, "#000000", "center")
	txt("File   Camera   View   Help", wx + 10, wy + 46, 13, "#000000")
	var fx = wx + 12
	var fy = wy + 58
	var fw = ww - 470
	var fh = wh - 96
	bevel(fx - 3, fy - 3, fw + 6, fh + 6, true)
	rect(fx, fy, fw, fh, "#000000")
	if not game.online(G.cam):
		noise_rect(0.8, fx, fy, fw, fh)
		rect(fx, fy + fh / 2 - 30, fw, 60, Color(0, 0, 0, 0.7))
		txt("NO SIGNAL", fx + fw / 2, fy + fh / 2 + 12, 40, "#0000aa", "center")
	else:
		if G.monA >= 1:
			draw_texture_rect(game.feed_vp.get_texture(), Rect2(fx, fy, fw, fh), false, Color(0.8, 1.0, 0.85, alpha))
		noise_rect((0.06 + G.staticT) if game.st_get("cam_vfx", true) else 0.0, fx, fy, fw, fh)
	txt("CAM " + G.cam + " – " + game.CAMS[G.cam], fx + 10, fy + 24, 17, "#ffffff")
	txt("REC", fx + fw - 64, fy + 24, 15, "#ffffff")
	if sin(t * 4) > 0:
		circle(fx + fw - 76, fy + 18, 6, "#ff2020")
	txt("2023-07-%02d  %s" % [21 + G.night, clock_s()], fx + 10, fy + fh - 12, 14, "#ffffff")
	# panel s mapou
	var mx = fx + fw + 20
	var my = fy
	bevel(mx - 4, my - 4, 440, 290, true, "#ffffff")
	var sc = 1.0
	save_()
	translate(mx + 8, my + 8)
	scale_(sc, sc)
	for l in game.D.LINKS:
		var A = game.D.MAP[l[0]]
		var B = game.D.MAP[l[1]]
		line(A[0] + A[2] / 2, A[1] + A[3] / 2, B[0] + B[2] / 2, B[1] + B[3] / 2, Color(0.5, 0.5, 0.5, 0.6), 4)
	for id in game.D.MAP:
		var r = game.D.MAP[id]
		var sel = G.cam == id
		var on = game.online(id)
		rect(r[0], r[1], r[2], r[3], "#800000" if id == "TY" else ("#000080" if sel else ("#c0c0c0" if on else "#808080")))
		draw_rect(Rect2(r[0], r[1], r[2], r[3]), C("#000000"), false, 1)
		txt("TY" if id == "TY" else id, r[0] + r[2] / 2, r[1] + r[3] / 2 + 5, 13, "#ffffff" if (sel or id == "TY") else ("#000000" if on else "#404040"), "center")
		if game.CAMS.has(id):
			var cid: String = id
			add_btn(r[0], r[1], r[2], r[3], "c" + id, func():
				if game.G.cam != cid:
					game.G.cam = cid
					game.G.staticT = 0.3
					game.audio.sfx("cam")
					game.G.fix = null)
	restore_()
	var by = my + 300
	if game.online(G.cam):
		w98_btn(mx, by, 300, 34, "🔊 PLAY SOUND LURE  (-4%)", "lure", game.lure)
	else:
		txt("⚠ Signal lost… try another camera", mx, by + 22, 15, "#800000")
	var on_l = G.online.duplicate()
	on_l.sort()
	txt("Signal: STABLE" if G.stable else "Online: " + ", ".join(on_l), mx, by + 60, 13, "#000000")
	# stavový řádek
	bevel(wx + 6, wy + wh - 30, ww - 12, 24, true)
	txt("Battery: " + str(ceili(G.bat)) + "%   |   " + ("Repairing camera…" if G.fix else "Ready"), wx + 14, wy + wh - 12, 13, "#000000")


# ---------------------------------------------------------------- další aplikace v počítači
var pc = {"app": "cam", "q": "", "art": null, "tape": -1, "tapeT": 0.0, "fireT": 0.0, "fireOn": false}
var tape_player = null
const TAPES_D := [
	["05-12-1997", "May twelfth, nineteen ninety-seven. There's an old springlock suit in the storage room. Glitch. Vojtech says it's safe.", "res://voice/new/219_d_tape1.ogg"],
	["05-20-1997", "May twentieth, nineteen ninety-seven. I found a folder about the first Voxie. Deactivated in nineteen eighty. They say it moved by itself. Its head is missing.", "res://voice/new/220_d_tape2.ogg"],
	["06-02-1997", "June second, nineteen ninety-seven. The yellow rabbit, Hollow Bunny. Its locks are loosening. Vojtech wants to bring it out for Ema's party.", "res://voice/new/221_d_tape3.ogg"],
	["06-09-1997", "June ninth, nineteen ninety-seven. The springlocks click in the damp. Vojtech won't listen. He wants to perform himself.", "res://voice/new/222_d_tape4.ogg"],
	["06-13-1997", "June thirteenth, nineteen ninety-seven. I have the office key. If something happens... I don't know if I'll have the courage to unlock it.", "res://voice/new/223_d_tape5.ogg"],
]
const SEARCH := ["Voxie's fire", "Chief Kral arsonist", "Vojtech missing", "Ema 1997", "Voxie history 1980", "Hollow Bunny"]
const ARTICLES := [
	{"q": [0, 1], "t": "Voxie's Fun Factory burns to the ground", "d": "07-15-2023 · Evening Herald", "b": "The fire broke out only minutes after the night guard left work at 6:00 AM. According to firefighters, the flames spread from storage into the arcade and onto the stage. The roof above the arcade collapsed at 6:11. Two mascot suits were found inside. The owner has been missing since 1997."},
	{"q": [1, 0], "t": "Chief Kral: It was deliberate. We are looking for an arsonist", "d": "07-17-2023 · Police Department", "b": "Police chief Kral confirmed the Voxie's fire was set on purpose. \"We found a gasoline can in storage and traces of accelerant across the floor. Somebody deleted the camera 7 footage before the fire,\" Kral said. Police are looking for the night guard who left the building at 6:00."},
	{"q": [1], "t": "Kral: The arsonist returns to the scene", "d": "07-21-2023 · Local News", "b": "\"The guard is still around. Witnesses saw him at the burnt arcade at night, with a flashlight,\" said Chief Kral. A reward has been offered. A former night guard from 1997, known only as D., told police he had \"never seen\" the new guard."},
	{"q": [2, 0], "t": "1997: Arcade owner vanishes after party", "d": "06-16-1997 · Archive", "b": "Voxie's Fun Factory owner Mr. Vojtech never came home after the birthday party on June 14th. Police found only his car in the parking lot. The arcade was closed, the animatronics left inside. The office key was never found."},
	{"q": [3, 2], "t": "Search for nine-year-old Ema called off", "d": "06-30-1997 · Archive", "b": "Police have ended the search for nine-year-old Ema, who disappeared during a party at Voxie's. Witnesses say she was last seen near the animatronic rabbit Cocoa. The girl's father, the arcade owner, is also missing."},
	{"q": [4, 5], "t": "Voxie's Fun Factory: a history (1980-2023)", "d": "Encyclopedia of Arcades", "b": "1980 - the first Voxie and the yellow rabbit Hollow Bunny, both springlock animatronics, were shut down due to unstable spring locks (Voxie supposedly moved on his own at night). 1993 - reopened, Voxie as a springlock costume; a prototype nicknamed Glitch ended up in storage. 1997 - Cocoa joins. June 14, 1997 - the party, the owner disappears. 2023 - the fire."},
	{"q": [5, 4], "t": "Hollow Bunny: the yellow springlock from 1980", "d": "Fan forum · post by ema_fan", "b": "Hollow Bunny was a yellow springlock animatronic, same type as Voxie. Shut down in 1980 because the spring locks kept releasing on their own, it stood in storage for years. But in the photos from the 1997 party it stands in the corner of the arcade - and nobody remembers who moved it there."},
]
const FIRE_LOG := [[0.0, "6:00", "Guard leaves the building.", ""], [2.5, "6:02", "Parts & Service: ignition. Gas can.", "4"], [5.0, "6:04", "Fire spreads to the arcade.", "3"], [7.5, "6:06", "Main hall in flames.", "1B"], [10.0, "6:08", "Stage burning. Voxie in the middle.", "1A"], [12.0, "6:09", "Kitchen and dining.", "2"], [14.0, "6:10", "Halls and restrooms.", "8"], [16.0, "6:11", "Roof collapses over the hall.", "6"], [18.0, "6:12", "Firefighters arrive. CAM 7 goes dark.", "7"]]
const FIRE_ROOMS := {"4": 2.5, "9": 3.5, "3": 5.0, "1B": 7.5, "1A": 10.0, "2": 12.0, "6": 13.0, "8": 14.0, "5": 15.0, "TY": 16.5, "7": 18.0}

func win98_frame(x: float, y: float, w: float, h: float, title: String) -> void:
	bevel(x, y, w, h)
	for i in 40:
		var k = i / 40.0
		rect(x + 4 + (w - 8) * k, y + 4, (w - 8) / 40.0 + 1, 24, Color(0, 0, 0.5).lerp(Color(0.06, 0.52, 0.82), k))
	txt(title, x + 12, y + 22, 15, "#ffffff")
	for i in 3:
		bevel(x + w - 70 + i * 22, y + 7, 20, 18)
		txt(["_", "□", "×"][i], x + w - 60 + i * 22, y + 21, 13, "#000000", "center")
	add_btn(x + w - 26, y + 7, 20, 18, "wclose", func():
		pc.app = "cam"
		_stop_tape())

func app_window(G, wx: float, wy: float, ww: float, wh: float, t: float) -> void:
	match pc.app:
		"web": web_app(wx, wy, ww, wh)
		"tapes": tapes_app(wx, wy, ww, wh)
		"fire": fire_app(wx, wy, ww, wh)
		"bin": bin_app(wx, wy, ww, wh)

func web_app(x: float, y: float, w: float, h: float) -> void:
	win98_frame(x, y, w, h, "🌐 Web Browser – Search")
	txt("File   Edit   View   Favorites", x + 10, y + 46, 13, "#000000")
	bevel(x + 8, y + 54, w - 16, 26, true, "#ffffff")
	var url = "http://www.search97.com/" + ("article" if pc.art != null else "?q=" + pc.q.replace(" ", "+"))
	txt("Address: " + url, x + 14, y + 72, 13, "#000000")
	var cx = x + 10
	var cy = y + 88
	var cw = w - 20
	var ch = h - 100
	rect(cx, cy, cw, ch, "#ffffff")
	if pc.art != null:
		var A = ARTICLES[pc.art]
		w98_btn(cx + 10, cy + 10, 110, 28, "◀ Back", "wback", func(): pc.art = null)
		txt(A.t, cx + 20, cy + 76, 24, "#000080")
		txt(A.d, cx + 20, cy + 100, 13, "#666666")
		wrap_txt(A.b, cx + 20, cy + 134, cw - 40, 17, "#000000")
		return
	txt("search97", cx + cw / 2, cy + 50, 34, "#0000aa", "center")
	bevel(cx + cw / 2 - 240, cy + 66, 480, 30, true, "#ffffff")
	txt(pc.q if pc.q != "" else "Pick a search term…", cx + cw / 2 - 230, cy + 87, 15, "#000000" if pc.q != "" else "#888888")
	for i in SEARCH.size():
		var qi = i
		w98_btn(cx + 20 + (i % 3) * ((cw - 40) / 3.0), cy + 106 + floor(i / 3.0) * 36, (cw - 40) / 3.0 - 8, 30, "🔎 " + SEARCH[i], "q" + str(i), func():
			pc.q = SEARCH[qi]
			game.audio.sfx("click"), true, 13)
	if pc.q == "":
		return
	var qi = SEARCH.find(pc.q)
	var yy = cy + 196
	txt("Results for \"" + pc.q + "\":", cx + 20, yy, 15, "#000000")
	yy += 14
	for i in ARTICLES.size():
		var A = ARTICLES[i]
		if not A.q.has(qi):
			continue
		var ai = i
		txt(A.t, cx + 24, yy + 22, 17, "#0000ee")
		draw_line(Vector2(cx + 24, yy + 25), Vector2(cx + 24 + tw(A.t, 17), yy + 25), C("#0000ee"), 1)
		txt(A.d, cx + 24, yy + 42, 12, "#008000")
		add_btn(cx + 20, yy + 4, cw - 40, 42, "art" + str(i), func():
			pc.art = ai
			game.audio.sfx("click"))
		yy += 52

func tapes_app(x: float, y: float, w: float, h: float) -> void:
	win98_frame(x, y, w, h, "📼 D. Tapes – dictaphone (1997)")
	bevel(x + 8, y + 40, w - 16, h - 50, true, "#ffffff")
	txt("Found on disk: D_TAPES\\ (5 files)", x + 20, y + 66, 14, "#000000")
	for i in TAPES_D.size():
		var yy = y + 80 + i * 44
		var ti = i
		w98_btn(x + 20, yy, 44, 34, "■" if pc.tape == i else "▶", "tp" + str(i), func():
			if pc.tape == ti:
				_stop_tape()
			else:
				_play_tape(ti), true, 16)
		txt("TAPE_" + str(i + 1) + ".WAV   " + TAPES_D[i][0], x + 76, yy + 23, 15, "#000080" if pc.tape == i else "#000000")
	if pc.tape >= 0:
		var len_: float = load(TAPES_D[pc.tape][2]).get_length()
		pc.tapeT += game.frame_dt
		var k = clampf(pc.tapeT / len_, 0, 1)
		bevel(x + 20, y + 310, w - 40, 22, true)
		rect(x + 24, y + 314, (w - 48) * k, 14, "#000080")
		wrap_txt("D.: \"" + TAPES_D[pc.tape][1] + "\"", x + 24, y + 360, w - 48, 16, "#000000")
		if k >= 1:
			pc.tape = -1

func _play_tape(i: int) -> void:
	_stop_tape()
	pc.tape = i
	pc.tapeT = 0.0
	tape_player = game.audio._play(load(TAPES_D[i][2]), game.st_get("vol_voice", 1.0), 0.0)
func _stop_tape() -> void:
	if tape_player and is_instance_valid(tape_player):
		tape_player.queue_free()
	tape_player = null
	pc.tape = -1

func fire_app(x: float, y: float, w: float, h: float) -> void:
	win98_frame(x, y, w, h, "🎞 Media Player – FIRE_CAM7.AVI")
	if pc.fireOn:
		pc.fireT = minf(20.0, pc.fireT + game.frame_dt)
		if pc.fireT >= 20.0:
			pc.fireOn = false
	var vx = x + 12
	var vy = y + 38
	var vw = w - 300
	var vh = h - 110
	rect(vx, vy, vw, vh, "#000000")
	# půdorys herny a šíření ohně
	var sc = minf(vw / 410.0, vh / 290.0)
	save_()
	translate(vx + (vw - 396 * sc) / 2, vy + 8)
	scale_(sc, sc)
	for id in game.D.MAP:
		var r = game.D.MAP[id]
		var ft = FIRE_ROOMS.get(id, 99.0)
		var burn = clampf((pc.fireT - ft) / 2.0, 0, 1)
		rect(r[0], r[1], r[2], r[3], Color(0.15, 0.15, 0.15).lerp(Color(0.9, 0.3 + randf() * 0.25, 0.05), burn * (0.75 + randf() * 0.25)))
		draw_rect(Rect2(r[0], r[1], r[2], r[3]), C("#555555"), false, 1)
		txt(id, r[0] + r[2] / 2, r[1] + r[3] / 2 + 5, 12, "#ffffff", "center")
		if burn > 0:
			for k in int(burn * 6):
				rect(r[0] + randf() * r[2], r[1] + randf() * r[3], 5, 5, ["#ffe46b", "#ff8a1a", "#c0200a"][randi() % 3])
	restore_()
	noise_rect(0.12, vx, vy, vw, vh)
	txt("CAM 7 · REC", vx + 10, vy + 20, 14, "#ffffff")
	var cur = FIRE_LOG[0]
	for e in FIRE_LOG:
		if pc.fireT >= e[0]:
			cur = e
	txt("6:" + "%02d" % int(pc.fireT * 0.6) + "  " + cur[2], vx + 10, vy + vh - 12, 15, "#ffe46b")
	# ovládání přehrávače
	bevel(vx, vy + vh + 8, vw, 22, true)
	rect(vx + 4, vy + vh + 12, (vw - 8) * pc.fireT / 20.0, 14, "#000080")
	w98_btn(vx, vy + vh + 36, 90, 30, "❚❚" if pc.fireOn else "▶", "fplay", func():
		if pc.fireT >= 20.0:
			pc.fireT = 0.0
		pc.fireOn = not pc.fireOn, true, 15)
	w98_btn(vx + 100, vy + vh + 36, 90, 30, "⏮", "frew", func(): pc.fireT = 0.0, true, 15)
	# protokol
	var lx = x + w - 280
	bevel(lx, vy, 268, vh + 66, true, "#ffffff")
	txt("Fire timeline:", lx + 10, vy + 22, 14, "#000000")
	for i in FIRE_LOG.size():
		var e = FIRE_LOG[i]
		var on = pc.fireT >= e[0]
		txt(e[1] + " " + e[2], lx + 10, vy + 46 + i * 34, 11, "#000000" if on else "#aaaaaa")
	txt("Police · Chief Král: evidence secured", lx + 10, vy + vh + 56, 10, "#800000")

func bin_app(x: float, y: float, w: float, h: float) -> void:
	win98_frame(x, y, w, h, "🗑 Trash")
	bevel(x + 8, y + 40, w - 16, h - 50, true, "#ffffff")
	var items = [["📄", "cam7_footage_07-14-2023.avi", "Cannot restore: file was overwritten."], ["📄", "shift_d_1997.txt", "\"Return the office key to the owner.\" - never sent"], ["📄", "insurance_policy.doc", "Building insurance. Raised one week before the fire. Signature illegible."]]
	for i in items.size():
		txt(items[i][0], x + 30, y + 86 + i * 70, 26, "#000000")
		txt(items[i][1], x + 70, y + 76 + i * 70, 15, "#000080")
		txt(items[i][2], x + 70, y + 98 + i * 70, 13, "#444444")

func noise_rect(a: float, x: float, y: float, w: float, h: float) -> void:
	if a > 0:
		draw_texture_rect(noise_frames[randi() % 5], Rect2(x, y, w, h), false, Color(1, 1, 1, minf(1, a) * alpha))

func task_line(x: float, y: float) -> void:
	var G = game.G
	var st = game.cur_task()
	if st:
		txt("TASK: " + st.name + " → " + game.CAMS.get(st.room, st.room), x, y, 14, "#ffb0b0")
	elif game.tasks(G.night).size() and not G.custom:
		txt("✓ Night task done", x, y, 14, "#8aff9a")

func draw_roam(t: float) -> void:
	var G = game.G
	vignette(0.75)
	if G.cut:
		draw_cut(t)
		return
	if G.egg and G.egg.sub != "":
		rr(HW / 2 - 380, 600, 760, 62, 10, Color(0, 0, 0, 0.75))
		txt(G.egg.sub, HW / 2, 638, 20, "#ffffff", "center")
	txt(clock_s(), HW - 24, 54, 46, "#ffffff", "right")
	txt("Noc " + str(G.night) + " · budova", 24, 42, 22, "#ff8b8b")
	bat_bar(G)
	rect(24, 88, 180, 6, "#222222")
	rect(24, 88, 180 * G.rp.st, 6, "#6bc8ff")
	var sc = 0.45
	var mx = 24.0
	var my = 104.0
	rect(mx - 4, my - 4, 396 * sc + 8, 270 * sc + 8, Color(0, 0, 0, 0.6))
	var st = game.cur_task()
	for id in game.D.MAP:
		var r = game.D.MAP[id]
		draw_rect(Rect2(mx + r[0] * sc, my + r[1] * sc, r[2] * sc, r[3] * sc), C("#ffe46b" if (st and st.room == id and sin(t * 6) > 0) else "#663333"), false, 1.5)
	var px = mx + map_x(G.rp.x) * sc
	var py = my + map_y(G.rp.z - game.RZ) * sc
	circle(px, py, 4, "#5dff8a")
	line(px, py, px - sin(G.rp.yaw) * 10, py - cos(G.rp.yaw) * 10, "#5dff8a", 1.5)
	task_line(24, my + 272 * sc + 24)
	if st and st.kind != "pick" and G.hold > 0:
		rr(HW / 2 - 160, 560, 320, 18, 6, "#111111")
		rect(HW / 2 - 157, 563, 314 * G.hold / st.t, 12, "#ffe46b")
	if G.vox.lit > 0:
		txt("Voxie couvá…", HW / 2, 540, 18, "#ffb0b0", "center")
	txt("🔦 baterka svítí", HW - 30, 620, 16, "#fff3c4", "right")
	btn(HW - 150, 400, 120, 90, "▲ SKOK", "jump", game.roam_jump, true, 18, "#6bc8ff")
	if G.hsReady:
		btn(HW / 2 - 150, 540, 300, 64, "🤝 PODAT RUKU", "hs", game.start_hs, true, 22, "#8fe0ff")
	elif G.get("giveReady", false):
		btn(HW / 2 - 170, 540, 340, 64, "📷 DÁT VOXIEMU FOTKY (" + str(G.photos) + ")", "give", game.give_photos, true, 20, "#ffe46b")
	if G.can and not G.egg:
		btn(HW - 280, 540, 256, 56, "🔥 POLÍT A PODPÁLIT", "burn", game.start_burn, true, 17, "#ff7020")
	if game.near_desk():
		btn(HW / 2 - 160, 640, 320, 56, "🪑 ZPĚT KE STOLU", "back", game.back_desk, true, 18, "#5dff8a")
	if joy:
		ring(joy.ox, joy.oy, 70, Color(1, 1, 1, 0.5), 3)
		circle(joy.ox + joy.dx * 70, joy.oy + joy.dy * 70, 26, Color(1, 1, 1, 0.5))
	else:
		txt("◀ vlevo: chůze (na doraz = běh) · vpravo: rozhlížení ▶", HW / 2, 700, 14, "#777777", "center")
	var sp = game.speech
	if sp and sp.t < sp.dur:
		rr(HW / 2 - 380, 140, 760, 86, 10, Color(0.08, 0, 0, 0.8))
		txt(sp.get("who", "Vojtěch"), HW / 2 - 364, 162, 15, "#ff5050")
		wrap_txt(sp.text, HW / 2 - 364, 188, 728, 17, "#ffd8d8")
	if G.msgT > 0:
		save_()
		alpha = minf(1, G.msgT)
		_msg(G.msg)
		restore_()
	if G.out:
		rect(0, 0, HW, HH, Color(0, 0, 0, minf(0.92, G.outT * 0.2)))

# ---------------------------------------------------------------- INVENTÁŘ (nové)
const INV_INFO := {
	"can": ["🛢", "Kanystr s benzínem", "Plný. Zapalovač máš v kapse. V budově se dá všechno polít a podpálit."],
	"draw": ["🖍", "Dětská kresba", "Ohořelá kresba z bludiště. Medvěd a malá holka. Podepsáno: „TÁTA“. Dej ji Voxiemu při podání ruky."],
	"head": ["🐰", "Cocoina hlava", "Ohořelá hlava Cocoy. Z krku visí kabely. Uvnitř je škrábanec: EMA, 9 LET."],
	"photo0": ["📷", "Fotka: pódium 1996", "Pan Vojtěch s Emou na pódiu. Ještě bez obleku."],
	"photo1": ["📷", "Fotka: Emy narozeniny", "Ema s Cocoou na oslavě. Cocoa vypadá, jako by se usmívala."],
	"photo2": ["📷", "Fotka: rodina", "Rodinná fotka před hernou. Na zadní straně: „Táta, Ema a já.“"],
}
func draw_inventory(t: float) -> void:
	var G = game.G
	if G.cut or game.S != "play":
		return
	if not G.mon:
		big_btn(HW - 200, 70, 176, 40, "INVENTORY (" + str(G.inv.size()) + ")", "inv", func():
			inv_open = not inv_open
			inspect = null
			game.audio.sfx("click"), true, 15, true)
	if not inv_open:
		return
	if inspect != null:
		draw_inspect(t)
		return
	rr(HW / 2 - 360, 150, 720, 430, 14, Color(0.06, 0.02, 0.08, 0.92), "#c0a0ff", 2)
	txt("INVENTÁŘ", HW / 2, 192, 30, "#c0a0ff", "center")
	if G.inv.is_empty():
		txt("Zatím nic. Hledej po budově (kanystr, kresba, Cocoina hlava, fotky).", HW / 2, 360, 17, "#aaaaaa", "center")
	for i in G.inv.size():
		var id: String = G.inv[i]
		var info = INV_INFO.get(id, ["?", id, ""])
		var x = HW / 2 - 330 + (i % 3) * 222
		var y = 220 + floor(i / 3.0) * 160
		rr(x, y, 210, 146, 10, Color(0, 0, 0, 0.5), "#664488", 1)
		txt(info[0], x + 105, y + 52, 40, "#ffffff", "center")
		txt(info[1], x + 105, y + 86, 14, "#ffd8ff", "center")
		var iid = id
		btn(x + 30, y + 100, 150, 36, "🔍 PROHLÉDNOUT", "insp" + id, func():
			inspect = {"id": iid, "rx": 0.1, "ry": 0.0}
			game.audio.sfx("click"), true, 14, "#c0a0ff")
	btn(HW / 2 - 100, 530, 200, 40, "ZAVŘÍT", "invx", func(): inv_open = false, true, 16, "#c0a0ff")

## prohlídka předmětu: Cocoina hlava ve 3D (táhni prstem = otáčení)
func draw_inspect(t: float) -> void:
	var id: String = inspect.id
	var info = INV_INFO.get(id, ["?", id, ""])
	rect(0, 0, HW, HH, Color(0, 0, 0, 0.55))
	rr(HW - 470, 150, 440, 380, 14, Color(0.06, 0.02, 0.08, 0.92), "#c0a0ff", 2)
	txt(info[1], HW - 250, 196, 24, "#c0a0ff", "center")
	wrap_txt(info[2], HW - 450, 240, 400, 17, "#ffffff")
	txt("◀ táhni prstem pro otáčení ▶", 330, 620, 16, "#cccccc", "center")
	btn(HW - 350, 460, 200, 48, "← ZPĚT", "inspx", func(): inspect = null, true, 16, "#c0a0ff")

# ---------------------------------------------------------------- menu a obrazovky
# ---------------- UI ve stylu #1, červeno-černé ----------------
const R_MAIN := "#ff2a2a"
const R_DARK := "#7a0000"
const R_HOT := "#ff5050"
func big_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, enabled := true, size := 22.0, center := false) -> void:
	var hov = hover_btn == id and enabled
	rect(x, y, w, h, Color(0.16, 0.0, 0.0, 0.72 if hov else 0.5))
	var bc: Color = Color(R_MAIN) if hov else (Color(0.85, 0.82, 0.82, 0.9) if enabled else Color(0.32, 0.28, 0.28, 0.8))
	draw_rect(Rect2(x, y, w, h), C(bc), false, 2.0)
	if hov:
		rect(x - 6, y, 6, h, "#ffffff")
	while size > 9 and tw(label, size) > w - 24:
		size -= 1
	var col = (R_HOT if hov else "#f2f2f2") if enabled else "#5a5050"
	if center or w < 120:
		txt(label, x + w / 2, y + h / 2 + size * 0.36, size, col, "center")
	else:
		txt(label, x + 24, y + h / 2 + size * 0.36, size, col)
	if enabled:
		add_btn(x, y, w, h, id, cb)
func vhs_title(s: String, x: float, y: float, size: float, align := "left", col = R_MAIN) -> void:
	var a0 = alpha
	alpha *= 0.85
	txt(s, x + 4, y + 3, size, R_DARK, align)
	alpha = a0
	txt(s, x, y, size, col, align)
	alpha *= 0.25
	txt(s, x - 1, y - 1, size, "#ffffff", align)
	alpha = a0
func vhs_text(s: String, x: float, y: float, size: float, align := "left") -> void:
	var a0 = alpha
	alpha *= 0.7
	txt(s, x + 2, y, size, R_MAIN, align)
	txt(s, x - 2, y, size, "#300000", align)
	alpha = a0
	txt(s, x, y, size, "#ffffff", align)
func vhs_osd(t: float, label := "PLAY ▶", y0 := 62.0) -> void:
	var s_: int = int(t)
	vhs_text(label, HW - 230, y0, 30)
	vhs_text("SP  %d:%02d:%02d" % [s_ / 3600, (s_ / 60) % 60, s_ % 60], HW - 230, y0 + 36, 24)
func vhs_line(x: float, y: float, w: float) -> void:
	rect(x, y, w, 3, R_MAIN)
	rect(x + 4, y + 4, w, 2, R_DARK)

var menu_bg := []
func draw_menu(t: float) -> void:
	if menu_bg.is_empty():
		for i in 4: menu_bg.append(load("res://ui/menu_bg_%d.png" % i))
	var fi = 0
	var ph = fmod(t, 7.0)
	if ph > 6.75: fi = 3
	elif ph > 4.0 and ph < 4.25: fi = 2
	elif sin(t * 9.0) > 0.92: fi = 1
	draw_texture_rect(menu_bg[fi], Rect2(0, 0, HW, HH), false)
	for i in 40:
		rect(i * 14, 0, 14, HH, Color(0, 0, 0, 0.8 * (1 - i / 40.0)))
	noise(0.05 + (0.18 if randf() < 0.04 else 0.0))
	vignette(0.7)
	draw_logo(60, 22, 104)
	vhs_title("7 NIGHTS AT", 180, 66, 30, "left", "#ff8080")
	vhs_title("VOXIE'S #2", 180, 122, 58)
	var un: int = game.st_get("v2_night", 1)
	if game.menu_night > un:
		game.menu_night = un
	var go = func(sc_: String):
		game.S = sc_
		game.scene_t = 0.0
		game.audio.sfx("click")
	var y = 186.0
	big_btn(60, y, 420, 50, "NEW GAME", "new", func(): game.start_night(1))
	big_btn(60, y + 60, 420, 50, "CONTINUE  ·  NIGHT " + str(un), "cont", func(): game.start_night(un), un > 1)
	for n in range(1, 8):
		var nn = n
		big_btn(60 + (n - 1) * 60, y + 120, 52, 46, str(n) if n <= un else "🔒", "n" + str(n), func(): game.start_night(nn), n <= un)
	big_btn(60, y + 176, 420, 50, "CUSTOM NIGHT", "custom", func(): go.call("custom"))
	big_btn(60, y + 236, 420, 50, "EXTRAS", "extras", func():
		go.call("extras")
		EX.page = "chars"
		EX.scare = -1.0)
	big_btn(60, y + 296, 420, 44, "SETTINGS", "settings", func(): go.call("settings"), true, 20)
	big_btn(60, y + 350, 200, 44, "DEV", "devm", func(): go.call("devmenu"), true, 18)
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		big_btn(280, y + 350, 200, 44, "QUIT", "quit", func(): get_tree().quit(), true, 18)
	var e: int = game.st_get("v2_end", 0)
	if e:
		txt("★ Completed · " + ("the heart went out" if e == 5 else "the arcade lives"), 64, 640, 17, "#ff8080")
	else:
		txt("★ Nights unlocked: " + str(un) + " / 7", 64, 640, 17, "#ff8080")
	vhs_osd(game.scene_t)
	txt("Ver. 1.0.0", HW - 30, 700, 22, "#ffffff", "right")

func draw_intro() -> void:
	var G = game.G
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#000000")
	save_()
	alpha = clampf(minf(st, 3 - st) * 1.5, 0, 1)
	if G.night == 1:
		txt("O týden později.", HW / 2, 300, 34, "#ffffff", "center")
		txt("Herna Voxie's je vyhořelá. Policie hledá nočního hlídače.", HW / 2, 350, 20, "#cccccc", "center")
		txt("A ty ses vrátil. Protože tě někdo zavolal jménem.", HW / 2, 382, 20, "#ff8080", "center")
	else:
		var L = ["", "", "Pořád to tu jiskří.", "Kamery šeptají tvoje jméno.", "Někdo přepsal záznamy z té noci.", "Herna dýchá.", "Slyšíš kroky i ve dne.", "Poslední noc.", "Voxie " + str(game.CUST.v) + " · Cocoa " + str(game.CUST.c)]
		txt(L[G.night], HW / 2, 330, 30, "#ff8080", "center")
	alpha = clampf(minf(st - 3, 6 - st) * 1.5, 0, 1)
	txt("0:00", HW / 2, 330, 90, "#ffffff", "center")
	txt("Custom Night" if G.custom else "Noc " + str(G.night), HW / 2, 400, 40, "#ff8080", "center")
	restore_()
	noise(0.06)

## úvod 1. noci: hráč prochází zbořenou kanceláří a zapíná VOXIE-CAM
func draw_boot(t: float) -> void:
	var st: float = game.scene_t
	vignette(0.8)
	if st < 2:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - st / 2))
	var cur = null
	for s in game.BOOT_SUB:
		if st >= s[0] and st < s[0] + 3.6:
			cur = s
	if cur:
		rr(HW / 2 - 380, 600, 760, 62, 10, Color(0, 0, 0, 0.72))
		txt("Ty", HW / 2 - 364, 620, 14, "#9fd0ff")
		txt(cur[1], HW / 2, 648, 20, "#ffffff", "center")
	if st > 19.2 and st < 21:
		noise(0.15)
	if st > 33:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((st - 33) / 2, 0, 1)))
	btn(HW - 220, 24, 196, 44, "SKIP ▶", "bskip", func(): game.scene_t = 35.0, true, 16)

var reset_armed := 0.0
var dead_tex := {}
func _chk(x: float, y: float, on: bool, label: String, id: String, cb: Callable, size := 20.0) -> void:
	var hov = hover_btn == id
	rect(x, y, 26, 26, Color(1, 0.35, 0.35, 0.95) if hov else Color(0.55, 0.12, 0.12, 0.9))
	draw_rect(Rect2(x, y, 26, 26), C(R_MAIN), false, 1.5)
	if on:
		txt("✓", x + 13, y + 22, 24, "#ffffff", "center")
	vhs_text(label, x + 36, y + 22, size)
	add_btn(x, y - 4, 36 + label.length() * size * 0.62, 34, id, cb)

func _slider(x: float, y: float, w: float, label: String, k: String, d: float, lo := 0.0, hi := 1.0, cb = null) -> void:
	var g = game
	var v: float = g.st_get(k, d)
	txt(label, x, y + 15, 15, "#f2f2f2")
	var sx := x + 200.0
	rect(sx, y + 2, w, 16, Color(0.18, 0.04, 0.04, 0.9))
	var f := (v - lo) / (hi - lo)
	rect(sx, y + 2, w * f, 16, Color(1, 0.16, 0.16, 0.45))
	rect(sx + w * f - 14, y - 2, 28, 24, R_HOT)
	txt(str(int(round(v * 100))) + "%", sx + w + 22, y + 16, 14, "#cccccc")
	for i in 11:
		var vv := lo + (hi - lo) * i / 10.0
		add_btn(sx + w * (i - 0.5) / 10.0, y - 6, w / 10.0, 32, "sl_" + k + str(i), func():
			g.st_set(k, vv)
			g.audio.sfx("click")
			g.apply_settings()
			if cb != null:
				cb.call())

func draw_settings(t: float) -> void:
	var g = game
	rect(0, 0, HW, HH, "#070101")
	noise(0.05)
	vignette(0.6)
	var flip = func(k: String, d):
		g.st_set(k, not g.st_get(k, d))
		g.apply_settings()
		g.audio.sfx("click")
	var note := "#ff7070"
	vhs_title("GRAPHICS SETTINGS", 30, 52, 30)
	txt("OVERALL GRAPHICS QUALITY:", 30, 82, 14, "#f2f2f2")
	var q: int = g.st_get("gfx_q", 2)
	var qn = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	for i in 4:
		var ii := i
		_chk(30 + i * 140, 94, q == i, qn[i], "gq" + str(i), func():
			g.st_set("gfx_q", ii)
			g.apply_settings()
			g.audio.sfx("click"))
	txt("< 3D resolution + shadows.", 600, 104, 12, note)
	txt("Lower = smoother phones.", 600, 120, 12, note)
	txt("VHS SCREEN EFFECT:", 30, 156, 14, "#f2f2f2")
	_chk(30, 166, g.st_get("vhs_on", true), "ON", "vhs", func(): flip.call("vhs_on", true))
	txt("< Tape noise, vignette and color bleeding.", 120, 184, 12, note)
	_slider(30, 206, 300, "VHS INTENSITY", "vhs_amt", 1.0, 0.0, 2.0)
	txt("SECURITY CAMERA STATIC:", 30, 258, 14, "#f2f2f2")
	_chk(30, 268, g.st_get("cam_vfx", true), "ON", "camvfx", func(): flip.call("cam_vfx", true))
	txt("< NOT RECOMMENDED TO TURN OFF FOR FIRST PLAY-THROUGHS!", 120, 286, 12, note)
	txt("SHOW FPS:", 30, 326, 14, "#f2f2f2")
	_chk(30, 336, g.st_get("show_fps", false), "ON", "fps", func(): flip.call("show_fps", false))
	vhs_title("AUDIO SETTINGS", 30, 408, 30)
	var vols = [["MASTER VOLUME", "vol_master"], ["SFX VOLUME", "vol_sfx"], ["AMBIENCE VOLUME", "vol_amb"], ["VOICES VOLUME", "vol_voice"], ["MUSIC VOLUME", "vol_music"]]
	for i in vols.size():
		_slider(30, 428 + i * 34, 420, vols[i][0], vols[i][1], 1.0, 0.0, 1.0)
	var cx := 820.0
	vhs_title("CONTROLS", cx, 52, 30)
	_slider(cx - 0, 74, 160, "LOOK SENSITIVITY", "cam_sens", 1.0, 0.2, 2.0)
	var ctl = ["Drag on the screen = look around", "FLASHLIGHT button = hold to light", "COMPUTER = cameras, lure, map", "Left joystick = walk (tasks)"]
	for i in ctl.size():
		txt(ctl[i], cx, 128 + i * 22, 14, "#d0d0d0")
	vhs_title("SAVE DATA", cx, 268, 30)
	var armed: bool = reset_armed > 0 and g.scene_t - reset_armed < 4.0
	txt("CLICK AGAIN TO CONFIRM" if armed else "Reset ALL Save Data", cx, 304, 18, "#ffffff" if armed else R_HOT)
	add_btn(cx, 284, 320, 28, "resetsave", func():
		if armed:
			for k2 in ["v2_night", "v2r_cust", "v2_cocgone", "v2_end"]:
				g.store.erase(k2)
			g.menu_night = 1
			g.st_set("v2_night", 1)
			reset_armed = 0.0
			g.audio.sfx("clunk")
		else:
			reset_armed = maxf(0.001, g.scene_t)
			g.audio.sfx("click"))
	txt("THIS IS NOT REVERSIBLE!!", cx, 330, 14, note)
	txt("All nights will re-lock as if you haven't", cx, 350, 14, note)
	txt("played the game before.", cx, 370, 14, note)
	big_btn(cx, 410, 300, 44, "RESET SETTINGS", "reset", func():
		for k3 in ["vhs_on", "vhs_amt", "vol_master", "vol_sfx", "vol_amb", "vol_voice", "vol_music", "cam_sens", "gfx_q", "cam_vfx", "show_fps"]:
			g.store.erase(k3)
		g.save_store()
		g.apply_settings(), true, 18)
	txt("7 Nights at Voxie's #2 · Fun Factory Interactive", cx, 500, 13, "#9a9a9a")
	txt("Cocoa & Squirm © BlushCrunch Studio (fan game)", cx, 520, 13, "#9a9a9a")
	big_btn(HW / 2 - 110, 672, 220, 42, "CLOSE", "back", func():
		g.S = "menu"
		g.scene_t = 0.0, true, 26, true)

func _death_info() -> Array:
	var G = game.G
	if G.out:
		return ["Burnt Voxie", "voxie", "The battery died. In the dark, the burnt springlock suit crawled out of the hole.", "Keep the computer closed when you don't need it. Cameras and lures eat the battery."]
	match G.killer:
		"S":
			return ["Broken Squirm", "squirm", "He dragged himself down the East Hall and through the broken right door. The riff gave him away.", "Listen for the broken riff. Lure him back with sound on CAM 9, 7 or 2, and keep the flashlight on the right door."]
		"C":
			return ["Shadow Cocoa", "cocoa", "She stayed in the office too long and the smoke swallowed you.", "When the room goes cold and you hear a whisper, find her and shine the flashlight right at her."]
	return ["Burnt Voxie", "voxie", "He limped through the corridor and crawled out of the hole in the wall.", "Watch the Corridor camera. When he reaches the hole, hold the flashlight on him until he backs off."]

func draw_dead() -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#080101")
	var info: Array = _death_info()
	var pw := 560.0
	var px: float = HW - pw - 30
	var ph := floorf(st * 9.0)
	var creepy: bool = fmod(sin(ph * 12.9898) * 43758.5, 1.0) > 0.82
	var key: String = info[1] + ("_b" if creepy else "")
	if not dead_tex.has(key):
		dead_tex[key] = load("res://ui/dead_" + key + ".png")
	var j := Vector2(randf() - 0.5, randf() - 0.5) * (8.0 if creepy else 3.0)
	draw_texture_rect(dead_tex[key], Rect2(px + j.x, 120 + j.y, pw, pw), false, Color(1, 0.75, 0.75, clampf(st * 1.5, 0, 1)))
	for i in 24:
		rect(px - 200 + i * 10, 120, 10, pw, Color(0.03, 0.004, 0.004, 1.0 - i / 24.0))
	noise(maxf(0.12, 0.9 - st))
	if st < 0.8:
		return
	txt("7 NIGHTS AT VOXIE'S #2", 60, 60, 26, "#f2f2f2")
	rect(60, 70, 360, 2, R_MAIN)
	var nn = "CUSTOM NIGHT" if game.G.custom else "NIGHT " + str(game.G.night)
	txt("[ " + nn + " ]", 60, 98, 16, R_HOT)
	txt(nn + " - " + clock_s(), 60, 122, 15, "#ffb0b0")
	vhs_osd(st, "STOP ■")
	vhs_title("GAME OVER", 56, 225, 84, "left", R_MAIN)
	rect(60, 244, 560, 3, R_MAIN)
	rect(60, 250, 380, 1, R_DARK)
	var she: bool = info[0] == "Shadow Cocoa"
	var boxes = [["WHO KILLED YOU:", info[0], 30], ["HOW " + ("SHE" if she else "HE") + " KILLED YOU:", info[2], 17], ["WHAT TO DO AGAINST " + ("HER" if she else "HIM") + ":", info[3], 17]]
	var y := 266.0
	for bx in boxes:
		var ls = wrapt(bx[1], 520, bx[2])
		var h: float = 42.0 + ls.size() * (bx[2] + 8)
		rect(60, y, 560, h, Color(0.12, 0.01, 0.01, 0.78))
		draw_rect(Rect2(60, y, 560, h), C(R_DARK), false, 1.5)
		rect(72, y + 14, 8, 8, R_MAIN)
		txt(bx[0], 90, y + 24, 15, R_HOT)
		for i in ls.size():
			txt(ls[i], 80, y + 52 + i * (bx[2] + 8), bx[2], "#ffffff" if bx[2] > 20 else "#e8e8e8")
		y += h + 10
	rect(40, 660, HW - 80, 1, Color(1, 1, 1, 0.25))
	if st > 1.2:
		big_btn(60, 668, 260, 44, "RETRY", "retry", func(): game.start_custom() if game.G.custom else game.new_game(game.G.night), true, 20)
		big_btn(HW - 340, 668, 280, 44, "MAIN MENU", "menu", game.to_menu, true, 20)
	txt("© FUN FACTORY INTERACTIVE · VOXIE'S FUN FACTORY 1997", HW / 2, 700, 12, "#8a8a8a", "center")

func draw_end(win: bool) -> void:
	var G = game.G
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#000000")
	noise(0.05 if win else maxf(0.15, 0.8 - st))
	if win:
		neon("6:00", HW / 2, 300, 110, "#ffe46b", 20)
		if G.custom:
			txt("Custom Night přežita! Voxie " + str(game.CUST.v) + " · Cocoa " + str(game.CUST.c) + " · skóre " + str((game.CUST.v + game.CUST.c) * 10), HW / 2, 380, 24, "#ffffff", "center")
		else:
			txt("Srdce herny zhaslo. Bylo ticho." if G.heartOff else "Přežil jsi " + str(G.night) + ". noc ve zbytcích Voxie's.", HW / 2, 380, 24, "#ffffff", "center")
	else:
		txt("KONEC", HW / 2, 280, 80, "#ff3030", "center")
		txt({"V": "Burnt Voxie found you.", "S": "Broken Squirm dragged you off the stage.", "C": "The shadow swallowed you."}.get(G.killer, ""), HW / 2, 340, 24, "#ffffff", "center")
	if st > 1.5:
		if G.custom:
			if win:
				btn(HW / 2 - 200, 584, 400, 56, "▶ KONEC 2", "end2", func():
					game.news_end = 2
					game.st_set("v2_end", 2)
					game.S = "news"
					game.scene_t = 0.0, true, 20, "#ffb030")
			btn(HW / 2 - 200, 440, 400, 56, "↻ ZNOVU CUSTOM NIGHT", "again", game.start_custom)
		elif win:
			btn(HW / 2 - 200, 440, 400, 56, "▶ NOC " + str(G.night + 1) if G.night < 7 else "▶ POKRAČOVAT", "again", func():
				if game.G.night < 7:
					game.start_night(game.G.night + 1)
				else:
					game.start_finale())
		else:
			btn(HW / 2 - 200, 440, 400, 56, "ZNOVU NOC " + str(G.night), "again", func(): game.new_game())
		btn(HW / 2 - 200, 512, 400, 56, "MENU", "menu", game.to_menu)

func draw_custom(t: float) -> void:
	var CU: Dictionary = game.CUST
	if not CU.has("s"): CU["s"] = 10
	if menu_bg.size(): draw_texture_rect(menu_bg[0], Rect2(0, 0, HW, HH), false)
	rect(0, 0, HW, HH, Color(0, 0, 0, 0.78))
	vignette(0.8)
	vhs_title("CUSTOM NIGHT", 60, 76, 46)
	vhs_line(60, 92, 520)
	txt("Set how active they are (0–20). No tasks, just survive until 6 AM.", 60, 128, 16, "#dddddd")
	var rows = [["v", "BURNT VOXIE", "Crawls through the hole in the wall. Keep your light on him.", "#ff5050"],
		["c", "SHADOW COCOA", "Drains the battery in the office. Shine your light on her.", "#c0a0ff"],
		["s", "BROKEN SQUIRM", "Drags himself to the right door. Lure him away with sound.", "#7cff6b"]]
	for i in 3:
		var k: String = rows[i][0]
		var y = 160.0 + i * 128
		rect(60, y, 860, 112, Color(0.12, 0.0, 0.0, 0.6))
		draw_rect(Rect2(60, y, 860, 112), C(Color(0.85, 0.82, 0.82, 0.8)), false, 2.0)
		vhs_title(rows[i][1], 84, y + 44, 28, "left", rows[i][3])
		txt(rows[i][2], 84, y + 80, 14, "#cccccc")
		big_btn(660, y + 28, 64, 56, "−", "cm" + k, func():
			CU[k] = maxi(0, CU[k] - 1)
			game.st_set("v2r_cust", CU), true, 28)
		vhs_text(str(CU[k]), 790, y + 72, 40, "center")
		big_btn(840, y + 28, 64, 56, "+", "cp" + k, func():
			CU[k] = mini(20, CU[k] + 1)
			game.st_set("v2r_cust", CU), true, 28)
	for i in 3:
		var v = [0, 10, 20][i]
		big_btn(60 + i * 150, 556, 140, 46, "ALL " + str(v), "cpr" + str(i), func():
			CU.v = v
			CU.c = v
			CU.s = v
			game.st_set("v2r_cust", CU), true, 18)
	txt("SCORE " + str((CU.v + CU.c + CU.s) * 10) + "  ·  BEST " + str(game.st_get("v2r_cbest", 0)), 920, 586, 18, "#ff8080", "right")
	big_btn(60, 620, 560, 60, "▶ START CUSTOM NIGHT", "cgo", game.start_custom, true, 22)
	big_btn(640, 620, 280, 60, "← BACK", "cb", game.to_menu, true, 20)

# ---------------------------------------------------------------- DEV
func draw_dev(t: float) -> void:
	var DEV: Dictionary = game.DEV
	var G = game.G
	if not DEV.on:
		return
	btn(HW - 120, 150, 96, 34, "DEV ✕" if DEV.panel else "DEV", "devp", func(): DEV.panel = not DEV.panel, true, 16, "#5dff8a")
	if not DEV.panel:
		return
	var x = 20.0
	var y = 110.0
	rr(x, y, 390, 470, 10, Color(0, 0.04, 0.016, 0.88), "#5dff8a", 1)
	var v = G.vox
	txt("čas %.1f s (%d:00) · baterie %.1f %%" % [G.t, game.hour(), G.bat], x + 12, y + 22, 13, "#ffffff")
	txt("Voxie: " + str(game.ROUTE[v.i]) + " krok " + str(v.i) + " díra %.1f" % v.holeT, x + 12, y + 39, 13, "#9fffb8")
	txt("Cocoa: " + ("V KANCELÁŘI" if G.coc.on else "za %d s" % int(G.coc.t)), x + 12, y + 56, 13, "#9fffb8")
	var B = [
		["+1 HODINA", func(): game.G.t = minf(6 * game.HOUR - 1, game.G.t + game.HOUR)], ["SKOK NA 6:00", func(): game.G.t = 6 * game.HOUR - 0.1], ["BATERIE 100", func():
			game.G.bat = 100.0
			game.G.out = false],
		["GOD", func(): DEV.god = not DEV.god], ["ZMRAZIT AI", func(): DEV.freeze = not DEV.freeze], ["STABILNÍ SIGNÁL", func(): game.G.stable = not game.G.stable],
		["VOXIE → DÍRA", func(): game.vox_move(game.ROUTE.size() - 1)], ["VOXIE → PÓDIUM", func(): game.vox_move(0)], ["COCOA TEĎ", func(): game.G.coc.t = 0.0],
		["JUMPSCARE", func():
			var gd = DEV.god
			DEV.god = false
			game.jumpscare("V")
			DEV.god = gd], ["VYBÍT BATERII", func(): game.G.bat = 0.5], ["MENU", game.to_menu],
		["ÚKOL HOTOV", func():
			var st = game.cur_task()
			if st:
				game.task_done(st)], ["KE STOLU / ODEJÍT", func():
			if game.G.roam:
				game.back_desk()
			else:
				game.leave_desk()], ["NOC +1", func(): game.new_game(mini(7, game.G.night + 1))],
	]
	for i in B.size():
		btn(x + 10 + (i % 3) * 124, y + 90 + floor(i / 3.0) * 54, 118, 46, B[i][0], "dv" + str(i), B[i][1], true, 12, "#5dff8a")

func draw_dev_menu(t: float) -> void:
	var DEV: Dictionary = game.DEV
	rect(0, 0, HW, HH, Color(0, 0.03, 0.016, 0.9))
	var cx = HW / 2
	txt("🛠 DEV NÁSTROJE", cx, 110, 44, "#5dff8a", "center")
	txt("Night at Voxie's 2 v2.7.0 (Godot) · pro tvůrce a testování", cx, 142, 16, "#9fffb8", "center")
	btn(cx - 300, 190, 600, 54, "DEV PANEL VE HŘE: " + ("ZAP" if DEV.on else "VYP"), "dvon", func():
		DEV.on = not DEV.on
		game.st_set("v2_dev", DEV.on), true, 20, "#5dff8a")
	btn(cx - 300, 260, 600, 54, "▶ SPUSTIT NOC S DEV PANELEM", "dvgo", func():
		DEV.on = true
		DEV.panel = true
		game.new_game(game.menu_night), true, 20, "#5dff8a")
	btn(cx - 300, 330, 600, 54, "RESET POSTUPU", "dvr", func():
		for k in ["v2_won", "v2_night", "v2_end"]:
			game.store.erase(k)
		game.st_set("v2_dev", DEV.on), true, 20, "#5dff8a")
	btn(cx - 300, 400, 600, 54, "ODEMKNOUT VŠECHNY NOCI", "dvu", func(): game.st_set("v2_night", 7), true, 20, "#5dff8a")
	btn(cx - 300, 470, 600, 54, "▶ ÚVOD: ZAPNUTÍ VOXIE-CAM", "dvboot", func():
		game.new_game(1)
		game.start_boot(), true, 20, "#5dff8a")
	btn(cx - 150, 600, 300, 54, "← MENU", "dvb", game.to_menu, true, 20, "#5dff8a")

# ---------------------------------------------------------------- EXTRAS
const EX_CHARS := [
	{"name": "BURNT VOXIE", "sub": "springlock · 6'6\" · Mr. Vojtech is still inside", "col": "#ff6b4a", "text": "The fire turned Voxie into a charred skeleton. An ear and a hand are gone, the jaw hangs loose and cables stick out of the broken belly. One eye dangles, the other glows red. He walks from the stage to the LEFT door. You hear him sparking before you see him. He only fears the light."},
	{"name": "SHADOW COCOA", "sub": "soul · no body · only eyes", "col": "#d0a0ff", "text": "All that is left of Cocoa is a black silhouette with glowing eyes. She appears in the office and drains the battery until you shine a light on her. She still wants to help - drive her off and she whispers a hint. Vojtech claims she belongs to him. Her name was Ema."},
	{"name": "BROKEN SQUIRM", "sub": "band animatronic · no arms · guitar in the skull", "col": "#8aff6a", "text": "Squirm was on stage when the roof came down. Both arms were torn off, the eyes burst and only red lamps are left in the sockets. The neck of his own guitar went straight through his head. He crawls from the arcade to the RIGHT door. Sound lures him away, the flashlight stops him."},
	{"name": "COCOA'S REMAINS", "sub": "arcade · the real body", "col": "#ffb080", "text": "The burnt body of the real Cocoa, sitting headless by the arcade wall. The head lies next to it: crushed, one eye socket empty, thick cables hanging from the neck. A burnt photo lies in front of her. A little girl and her father."},
]
const EX_SCENES := [["PHONE CALL FROM D.", "home"], ["DRIVE TO VOXIE'S", "drive"], ["COMPUTER BOOT", "boot"], ["PULLED OVER", "cop"], ["PRISON & SPRINGLOCK", "prison"]]
func draw_extras(t: float) -> void:
	var tabs = [["chars", "CHARACTERS"], ["map", "MAP"], ["mini", "MINIGAMES"], ["scenes", "SCENES"]]
	if EX.page != "chars":
		rect(0, 0, HW, HH, Color(0.03, 0.0, 0.0, 0.93))
	vhs_title("EXTRAS", 40, 62, 40)
	for i in tabs.size():
		var id: String = tabs[i][0]
		big_btn(250 + i * 170, 26, 160, 44, tabs[i][1], "ext" + id, func():
			EX.page = id
			EX.scare = -1.0
			game.audio.sfx("click"), true, 17, true)
		if EX.page == id:
			rect(250 + i * 170, 72, 160, 4, R_MAIN)
	big_btn(HW - 180, 26, 160, 44, "← MENU", "exb", game.to_menu, true, 17, true)
	match EX.page:
		"chars": _ex_chars()
		"map": _ex_map()
		"mini": _ex_mini()
		"scenes": _ex_scenes()

func _panel(x: float, y: float, w: float, h: float) -> void:
	rect(x, y, w, h, Color(0.02, 0.0, 0.0, 0.8))
	draw_rect(Rect2(x, y, w, h), C(R_DARK), false, 2)
	rect(x, y, 5, h, R_MAIN)

func _ex_chars() -> void:
	var b = EX_CHARS[EX.idx]
	var x = HW - 520
	_panel(x, 110, 490, 480)
	vhs_title(b.name, x + 24, 160, 36, "left", b.col)
	txt(b.sub, x + 24, 188, 14, "#b0a0a0")
	wrap_txt(b.text, x + 24, 226, 444, 16, "#f2f2f2")
	var anims = [[["IDLE", "Idle"], ["WALK", "Walk"], ["LIMP", "Limp"]], [["IDLE", "Idle"], ["FLOAT", "Float"], ["VANISH", "Vanish"]], [], []][EX.idx]
	for i in anims.size():
		var nm: String = anims[i][1]
		var cur: String = EX.vAnim if EX.idx == 0 else EX.cAnim
		big_btn(x + 24 + i * 150, 440, 142, 42, anims[i][0], "exa" + str(i), func():
			if EX.idx == 0: EX.vAnim = nm
			else: EX.cAnim = nm
			EX.at = 0.0
			EX.scare = -1.0, true, 15, true)
		if cur == nm:
			rect(x + 24 + i * 150, 483, 142, 3, R_MAIN)
	if game.ex_endo.has(EX.idx):
		big_btn(x + 24, 392, 442, 40, "SHOW SUIT" if EX.get("endo", false) else "SHOW ENDOSKELETON", "exendo", func():
			EX["endo"] = not EX.get("endo", false)
			game.audio.sfx("click"), true, 15, true)
	if EX.idx < 3:
		big_btn(x + 24, 500, 216, 60, "JUMPSCARE", "exj", func():
			EX.scare = 0.0
			game.scare_sound(["V", "C", "V"][EX.idx])
			if EX.idx == 2: game.sq_say("scare", 1.0), EX.scare < 0, 18, true)
	for d in [-1, 1]:
		var dd: int = d
		big_btn(x + (252 if d < 0 else 364), 500, 102, 60, "◀" if d < 0 else "▶", "exn" + str(d), func():
			EX.idx = posmod(EX.idx + dd, EX_CHARS.size())
			EX.scare = -1.0
			game.audio.sfx("click"), true, 24, true)
	for i in EX_CHARS.size():
		rect(x + 205 + i * 22, 604, 14, 5, R_MAIN if i == EX.idx else "#4a2020")
	txt("◀ drag to rotate ▶", 330, 690, 14, "#8a7070", "center")
	if EX.scare >= 0 and EX.scare < 0.05:
		rect(0, 0, HW, HH, "#ffffff")

const EX_ROOMS := {"1A": "The collapsed stage. Burnt Voxie starts here.", "1B": "The main hall. Tables, party hats and what is left of the guests.", "2": "The kitchen. The ceiling caved in, only the pizza oven still stands.", "3": "The wrecked arcade. Broken Squirm hides here - and Cocoa's remains.", "4": "Parts & Service. This is where the fire started.", "6": "The restrooms. The water still drips.", "7": "The long corridor. Its footage was deleted.", "8": "The west hall. Leads to your LEFT door. Voxie comes this way.", "9": "The east hall. Leads to your RIGHT door. Squirm comes this way.", "TY": "Your ruined office. The computer runs on a battery and the doors no longer close.", "H": "A hole in the wall. The only way out of the office."}
func _ex_map() -> void:
	_panel(40, 110, 680, 480)
	var sc = 1.6
	save_()
	translate(64, 130)
	scale_(sc, sc)
	for l in game.D.LINKS:
		var A = game.D.MAP[l[0]]
		var B2 = game.D.MAP[l[1]]
		line(A[0] + A[2] / 2, A[1] + A[3] / 2, B2[0] + B2[2] / 2, B2[1] + B2[3] / 2, Color(1, 0.2, 0.2, 0.25), 6)
	for id in game.D.MAP:
		var r = game.D.MAP[id]
		var sel = EX.room == id
		rect(r[0], r[1], r[2], r[3], "#8a1010" if sel else ("#3a0c0c" if id == "TY" else "#1a0a0a"))
		draw_rect(Rect2(r[0], r[1], r[2], r[3]), C(R_HOT if sel else R_DARK), false, 2)
		txt("YOU" if id == "TY" else id, r[0] + r[2] / 2, r[1] + r[3] / 2 + 5, 13, "#ffffff", "center")
		var rid: String = id
		add_btn(r[0], r[1], r[2], r[3], "exr" + id, func():
			EX.room = rid
			game.audio.sfx("click"))
	restore_()
	var x = 750.0
	_panel(x, 110, HW - x - 30, 480)
	vhs_title("BURNT ARCADE", x + 24, 158, 28)
	if EX.room != null:
		var rm: String = EX.room
		txt("Your office" if rm == "TY" else ("Hole in the wall" if rm == "H" else "CAM " + rm + " · " + game.CAMS.get(rm, rm)), x + 24, 204, 19, R_HOT)
		wrap_txt(EX_ROOMS.get(rm, ""), x + 24, 240, HW - x - 80, 17, "#f2f2f2")
	else:
		txt("Tap a room.", x + 24, 204, 18, "#a08a8a")
	txt("Voxie:  Stage → Hall → West Hall → LEFT door", x + 24, 520, 14, "#ff8a7a")
	txt("Squirm: Arcade → Kitchen → East Hall → RIGHT door", x + 24, 546, 14, "#9fff8a")

func _ex_mini() -> void:
	var un: int = game.st_get("v2_night", 1)
	for i in 7:
		var n = i + 1
		var M = game.D.MINIS[str(n)]
		var x = 60 + (i % 4) * 295
		var y = 130 + int(i / 4.0) * 230
		var on = n <= un or game.st_get("v2_won", false)
		_panel(x, y, 275, 205)
		vhs_title(str(n), x + 24, y + 62, 52, "left", R_MAIN if on else "#4a2020")
		txt(M.title if on else "LOCKED", x + 74, y + 44, 19, "#ffffff" if on else "#6a5050")
		txt(M.sub if on else "Reach night " + str(n), x + 74, y + 68, 11, "#a08a8a")
		big_btn(x + 24, y + 130, 227, 50, "▶ PLAY", "exm" + str(n), func():
			start_mini(n)
			MG.replay = true, on, 18, true)

func _ex_scenes() -> void:
	var won: bool = game.st_get("v2_won", false)
	for i in EX_SCENES.size():
		var e = EX_SCENES[i]
		var on: bool = i < 3 or won
		var y = 120 + i * 92
		_panel(60, y, HW - 120, 78)
		txt("%02d" % (i + 1), 90, y + 48, 30, R_MAIN if on else "#4a2020")
		txt(e[0] if on else "LOCKED - finish the story", 160, y + 47, 24, "#ffffff" if on else "#6a5050")
		big_btn(HW - 270, y + 14, 180, 50, "▶ WATCH", "exs" + str(i), func(): game.replay(e[1]), on, 18, true)

# ---------------------------------------------------------------- minihry (před každou nocí)
const MSX := 960.0 / 44
const MSY := 480.0 / 36
func mpx(x: float) -> float:
	return (x + 22) * MSX
func mpy(z: float) -> float:
	return (z + 30) * MSY
func mini_pts(n: int) -> Array:
	var used = {}
	var out = []
	for p in game.D.MINIS[str(n)].pts:
		var id: String = game.D.MROOM.get(p[2], "1B")
		var r = game.RROOMS[id]
		used[id] = used.get(id, 0) + 1
		var k: int = used[id]
		out.append({"x": r.cx + (k - 2) * 1.6 * (1 if k > 1 else 0), "z": r.cz - game.RZ + (k - 1) * 0.9 - 0.4, "label": p[2], "text": p[3]})
	return out
func start_mini(n: int) -> void:
	var r7 = game.RROOMS["7"]
	var M = game.D.MINIS[str(n)]
	var fl = []
	if M.has("fire"):
		for i in int(round(14 * M.fire)) + 2:
			fl.append({"x": randf_range(-20, 20), "z": randf_range(-28, 4), "vx": randf_range(-1.5, 1.5), "vz": randf_range(-1.5, 1.5)})
	MG = {"n": n, "i": 0, "x": r7.cx, "z": r7.cz - game.RZ + 1, "msg": M.sub, "msgT": 3.0, "endT": -1.0, "walk": 0.0, "pts": mini_pts(n), "hurt": 0.0, "flames": fl}
	game.S = "mini"
	game.scene_t = 0.0
	game.audio.sfx("cam")
func mini_done() -> void:
	if MG.get("replay", false):
		game.back_to_extras()
		return
	if MG.n == 1:
		game.start_home()
	else:
		game.new_game(MG.n)
func update_mini(dt: float) -> void:
	var M = game.D.MINIS[str(MG.n)]
	var RZ = game.RZ
	if MG.msgT > 0:
		MG.msgT -= dt
	if MG.hurt > 0:
		MG.hurt -= dt
	if MG.endT >= 0:
		MG.endT += dt
		if MG.endT > 4.5:
			mini_done()
		return
	var mx = joy.dx if joy else 0.0
	var my = joy.dy if joy else 0.0
	var k_ = game.keys
	if k_.get("a") or k_.get("left"):
		mx -= 1
	if k_.get("d") or k_.get("right"):
		mx += 1
	if k_.get("w") or k_.get("up"):
		my -= 1
	if k_.get("s") or k_.get("down"):
		my += 1
	var m = Vector2(mx, my).length()
	if m > 0.05:
		var k = 5 * dt * minf(1, m) / m
		var nx = MG.x + mx * k
		var nz = MG.z + my * k
		if game.walk_m(nx, MG.z + RZ):
			MG.x = nx
		if game.walk_m(MG.x, nz + RZ):
			MG.z = nz
		var w0 = MG.walk
		MG.walk += dt
		if floor(w0 * 4) != floor(MG.walk * 4):
			game.audio.sfx("step", 0.08)
	for f in MG.flames:
		f.x += f.vx * dt
		f.z += f.vz * dt
		if not game.walk_m(f.x, f.z + RZ):
			f.vx *= -1
			f.vz *= -1
			f.x += f.vx * dt * 2
			f.z += f.vz * dt * 2
		if MG.hurt <= 0 and Vector2(f.x - MG.x, f.z - MG.z).length() < 0.9:
			MG.hurt = 1.0
			game.audio.sfx("hurt")
			MG.msg = "Pálí to! Obejdi plameny."
			MG.msgT = 2.0
			MG.x += (MG.x - f.x) * 1.5
			MG.z += (MG.z - f.z) * 1.5
			if not game.walk_m(MG.x, MG.z + RZ):
				var r7 = game.RROOMS["7"]
				MG.x = r7.cx
				MG.z = r7.cz - RZ
	var p = MG.pts[MG.i] if MG.i < MG.pts.size() else null
	if p and Vector2(MG.x - p.x, MG.z - p.z).length() < 1.4:
		MG.msg = p.text
		MG.msgT = 5.0
		MG.i += 1
		game.audio.sfx("pick")
		if String(p.text).begins_with("Vojtěch"):
			game.audio.voice(String(p.text).replace("Vojtěch: ", ""), 0.5)
	if p == null and MG.msgT <= 2:
		MG.endT = 0.0
		game.scare_sound("V")
func px_man(x: float, y: float, shirt, hair, st := 0, s := 1.0) -> void:
	var R = func(a, b, w, h, c): rect(x + a * s, y + b * s, w * s, h * s, c)
	R.call(-5, -20, 10, 9, "#e0b090"); R.call(-5, -21, 10, 3, hair); R.call(-3, -17, 2, 2, "#111111"); R.call(1, -17, 2, 2, "#111111")
	R.call(-7, -11, 14, 12, shirt); R.call(-6, 1, 5, 8 + st * 2, "#141820"); R.call(1, 1, 5, 10 - st * 2, "#141820")
func px_vox(x: float, y: float) -> void:
	var R = func(a, b, w, h, c): rect(x + a, y + b, w, h, c)
	R.call(-12, -40, 7, 7, "#5a3716"); R.call(5, -40, 7, 7, "#5a3716"); R.call(-11, -35, 22, 18, "#8a5a2b"); R.call(-7, -30, 5, 5, "#f2f2ea"); R.call(3, -30, 5, 5, "#f2f2ea")
	R.call(-6, -22, 12, 4, "#2a1608"); R.call(-13, -17, 26, 22, "#8a5a2b"); R.call(-11, 5, 9, 12, "#6a4220"); R.call(2, 5, 9, 12, "#6a4220")
func px_coc(x: float, y: float, t: float) -> void:
	var R = func(a, b, w, h, c): rect(x + a, y + b, w, h, c)
	R.call(-8, -50, 5, 14, "#f0b0c8"); R.call(3, -50, 5, 14, "#f0b0c8"); R.call(-10, -37, 20, 16, "#f0b0c8"); R.call(-6, -32, 4, 4, "#3a1a2a"); R.call(2, -32, 4, 4, "#3a1a2a")
	R.call(-11, -21, 22, 22, "#e090b0"); R.call(-16 + sin(t * 6) * 3, -26, 5, 12, "#e090b0"); R.call(-9, 1, 7, 12, "#d080a0"); R.call(2, 1, 7, 12, "#d080a0")
func draw_mini(t: float) -> void:
	var M = game.D.MINIS[str(MG.n)]
	var RZ = game.RZ
	var ox = (HW - 960) / 2
	var oy = 120.0
	rect(0, 0, HW, HH, "#000000")
	txt("MINIHRA " + str(MG.n) + "/7 · " + M.title, HW / 2, 60, 30, "#ff5050", "center")
	txt(M.sub + " · herna Voxie's", HW / 2, 92, 16, "#aaaaaa", "center")
	save_()
	translate(ox, oy)
	rect(0, 0, 960, 480, "#0a0606")
	for id in game.RROOMS:
		var r = game.RROOMS[id]
		rect(mpx(r.x0) - 4, mpy(r.z0 - RZ) - 4, (r.x1 - r.x0) * MSX + 8, (r.z1 - r.z0) * MSY + 8, "#3a2430")
	var floor_ = func(x0, x1, z0, z1, alt):
		var x = floor(mpx(x0))
		while x < mpx(x1):
			var y = floor(mpy(z0))
			while y < mpy(z1):
				rect(x, y, minf(16, mpx(x1) - x), minf(16, mpy(z1) - y), alt[0] if (int(x / 16) + int(y / 16)) % 2 else alt[1])
				y += 16
			x += 16
	for id in game.RROOMS:
		var r = game.RROOMS[id]
		floor_.call(r.x0, r.x1, r.z0 - RZ, r.z1 - RZ, ["#3a1030", "#2a0a22"] if id == "1A" else (["#1e1a28", "#16121e"] if id == "TY" else ["#2a1c1c", "#201414"]))
	for d in game.DOORS + game.BZ:
		floor_.call(d.zone.x0, d.zone.x1, d.zone.z0 - RZ, d.zone.z1 - RZ, ["#2a1c1c", "#201414"])
	for f in MG.flames:
		for i in 6:
			rect(floor((mpx(f.x) + randf_range(-12, 12)) / 4) * 4, floor((mpy(f.z) + randf_range(-14, 6)) / 4) * 4, 8, 8, ["#ff3010", "#ff8020", "#ffd040"][randi() % 3])
	if M.get("fire", 0) >= 1:
		for i in 40:
			var fx = fmod(i * 157 + floor(t * 8) * 31, 960.0)
			var fy = 470 - fmod(i * 73 + t * 120, 200.0)
			rect(floor(fx / 8) * 8, floor(fy / 8) * 8, 8, 8, ["#ff3010", "#ff8020", "#ffd040"][randi() % 3])
	for i in MG.pts.size():
		var p = MG.pts[i]
		var done = i < MG.i
		var cur = i == MG.i
		var x = mpx(p.x)
		var y = mpy(p.z)
		if String(p.text).begins_with("Vojtěch"):
			px_man(x + 18, y, "#2a4a8a", "#5a3a20")
		if p.label == "COCOA" or (p.label == "PÓDIUM" and MG.n == 3):
			px_coc(x - 22, y, t)
		if p.label == "OBLEK" or p.label == "SRDCE":
			px_vox(x + 24, y)
		if p.label == "HASIČI":
			px_man(x - 20, y, "#8a1a10", "#222222")
			px_man(x + 20, y, "#8a1a10", "#222222")
		rect(x - 9, y - 9, 18, 18, "#333333" if done else (("#ffe46b" if sin(t * 6) > 0 else "#b08a20") if cur else "#5a3a3a"))
		txt(p.label, x, y - 14, 12, "#666666" if done else "#ffffff", "center")
	var px = floor(mpx(MG.x))
	var py = floor(mpy(MG.z))
	var a0 = alpha
	if MG.hurt > 0.5:
		alpha = 0.5
	px_man(px, py, "#20305a", "#3a2a1a", int(floor(MG.walk * 8)) % 2)
	alpha = a0
	var cp = MG.pts[MG.i] if MG.i < MG.pts.size() else null
	if cp:
		var a = atan2(mpy(cp.z) - py, mpx(cp.x) - px)
		draw_colored_polygon(PackedVector2Array([Vector2(px + cos(a) * 34, py + sin(a) * 34), Vector2(px + cos(a + 0.4) * 24, py + sin(a + 0.4) * 24), Vector2(px + cos(a - 0.4) * 24, py + sin(a - 0.4) * 24)]), C("#ffe46b"))
	draw_rect(Rect2(2, 2, 956, 476), C("#5a2020"), false, 4)
	restore_()
	if MG.hurt > 0.7:
		rect(0, 0, HW, HH, Color(1, 0.24, 0, 0.25))
	if MG.msgT > 0:
		save_()
		alpha = minf(1, MG.msgT)
		rr(HW / 2 - 440, 612, 880, 56, 4, Color(0.05, 0, 0, 0.9), R_DARK, 2)
		txt(MG.msg, HW / 2, 647, 18, "#ffd8d8", "center")
		restore_()
	if MG.endT >= 0:
		if MG.endT < 1.2:
			rect(0, 0, HW, HH, "#ffffff" if MG.endT < 0.08 else Color(0.31, 0, 0, 0.8))
			var s2 = 22.0
			var cx = HW / 2 - 8 * s2
			var cy = 160.0
			for q in [[3, 3, 10, 9, "#3a2410"], [4, 5, 3, 3, "#000000"], [5, 6, 1, 1, "#ff1a1a"], [9, 5, 3, 3, "#e8e8e0"], [4, 12, 8, 3, "#100604"], [4, 12, 1, 1, "#dddddd"], [6, 12, 1, 1, "#dddddd"], [8, 12, 1, 1, "#dddddd"], [10, 12, 1, 1, "#dddddd"]]:
				rect(cx + q[0] * s2 + randf_range(-4, 4), cy + q[1] * s2 + randf_range(-4, 4), q[2] * s2, q[3] * s2, q[4])
			noise(0.3)
		else:
			rect(0, 0, HW, HH, "#000000")
			save_()
			alpha = clampf((MG.endT - 1.2) * 2, 0, 1)
			txt(M.end, HW / 2, 360, 24, "#ff8080", "center")
			restore_()
	else:
		btn(HW - 220, 24, 196, 44, "SKIP ▶", "mskip", mini_done, true, 16)
		if joy:
			ring(joy.ox, joy.oy, 70, Color(1, 1, 1, 0.4), 3)
		else:
			txt("Táhni prstem / šipky – jdi za žlutou šipkou", HW / 2, 700, 14, "#888888", "center")

# ---------------------------------------------------------------- noviny, domov, finále, cutscény
func newspaper(x0: float, y0: float, w: float, h: float, t: float) -> void:
	var cx = HW / 2
	rect(x0 + 8, y0 + 10, w, h, Color(0, 0, 0, 0.5))
	rect(x0, y0, w, h, "#e6dfcb")
	txt("VEČERNÍ ZPRAVODAJ", cx, y0 + 58, 46, "#111111", "center")
	rect(x0 + 20, y0 + 72, w - 40, 3, "#111111")
	txt("Sobota 15. července 2023 · Cena 25 Kč", cx, y0 + 94, 15, "#333333", "center")
	rect(x0 + 20, y0 + 102, w - 40, 1, "#111111")
	txt("HERNA VOXIE'S LEHLA POPELEM", cx, y0 + 152, 40, "#111111", "center")
	txt("Požár vypukl jen pár minut poté, co noční hlídač v 6:00 odešel z práce", cx, y0 + 182, 17, "#333333", "center")
	var ix = x0 + 30
	var iy = y0 + 200
	var iw = 400.0
	var ih = 270.0
	var P2 = 10.0
	rect(ix, iy, iw, ih, "#1a0e12")
	rect(ix + 40, iy + 110, 320, 160, "#2a2026")
	rect(ix + 40, iy + 100, 320, 12, "#3a2a30")
	for i in 14:
		rect(ix + 60 + (i % 7) * 42, iy + 130 + floor(i / 7.0) * 60, 26, 34, "#ffb030" if sin(t * 9 + i * 1.7) > 0.2 else "#ff6a1a")
	txt("VOXIE'S", ix + 200, iy + 96, 26, "#ff8bea", "center")
	for c in int(iw / P2):
		var hg = 6 + int(floor((sin(t * 6 + c * 0.9) + sin(t * 3.3 + c * 2.1) + 2) * 3.5))
		for r in hg:
			var yy = iy + 100 - r * P2
			if yy < iy:
				continue
			var fq = float(r) / hg
			rect(ix + c * P2, yy, P2, P2, "#ffe46b" if fq < 0.35 else ("#ff8a1a" if fq < 0.7 else "#c0200a"))
	draw_rect(Rect2(ix, iy, iw, ih), C("#111111"), false, 2)
	txt("Foto: hasiči na místě v 6:12", ix, iy + ih + 20, 13, "#444444")
	wrap_txt("Hasiči v troskách našli obleky dvou maskotů. Jeden z nich byl podle svědků ještě teplý. Pracovníci tvrdí, že slyšeli z trosek hrací skříňku. Policie hledá nočního hlídače, který podle záznamů opustil budovu v 6:00. Majitel herny je nezvěstný od roku 1997.", ix + iw + 30, iy + 14, w - iw - 90, 16, "#222222")
	rect(x0 + 20, y0 + h - 70, w - 40, 1, "#111111")
	txt("Týden poté ti zazvoní telefon…", cx, y0 + h - 30, 20, "#7a1010", "center")
func draw_paper1(t: float) -> void:
	rect(0, 0, HW, HH, "#0a0608")
	var k = game.ease_io(clampf(game.scene_t / 1.6, 0, 1))
	var cx = HW / 2
	save_()
	translate(cx, HH / 2)
	rotate_((1 - k) * -0.25 - 0.02)
	scale_(0.6 + 0.4 * k, 0.6 + 0.4 * k)
	translate(-cx, -HH / 2)
	newspaper(cx - 430, 30, 860, 660, t)
	restore_()
	noise(0.04)
	if game.scene_t > 2:
		btn(HW - 260, HH - 80, 236, 56, "POKRAČOVAT ▶", "pp", func(): game.start_night(paper_n), true, 18)

func _phone_panel(s: float, t: float) -> void:
	# retro mobil vpravo: volající, čas hovoru, vlna hlasu
	var x: float = HW - 330.0
	var y := 120.0
	var ring: bool = s < 5.5
	var shake := Vector2(randf_range(-3, 3), randf_range(-3, 3)) if ring and fmod(s, 1.0) < 0.6 else Vector2.ZERO
	x += shake.x
	y += shake.y
	rr(x, y, 280, 470, 26, Color(0.05, 0.01, 0.01, 0.92))
	draw_rect(Rect2(x, y, 280, 470), C(R_DARK), false, 2.0)
	rr(x + 20, y + 40, 240, 300, 8, Color(0.13, 0.02, 0.02, 0.95))
	draw_rect(Rect2(x + 20, y + 40, 240, 300), C(R_MAIN) if ring and sin(s * 14) > 0 else C(R_DARK), false, 2.0)
	txt("02:47", x + 140, y + 28, 14, "#ff9090", "center")
	# avatar
	var cx := x + 140.0
	draw_circle(Vector2(cx, y + 110), 44, C("#2a0505"))
	draw_arc(Vector2(cx, y + 110), 44, 0, TAU, 48, C(R_MAIN), 2.0)
	vhs_title("D.", cx, y + 128, 46, "center")
	txt("UNKNOWN NUMBER" if ring else "D.", cx, y + 186, 18 if ring else 24, "#ffffff", "center")
	txt("Voxie's Fun Factory · 1997 line", cx, y + 208, 12, "#ff8080", "center")
	if ring:
		vhs_text("INCOMING CALL", cx, y + 250, 20, "center")
		for i in 3:
			var rp = fmod(s * 1.4 + i * 0.33, 1.0)
			draw_arc(Vector2(cx, y + 110), 44 + rp * 40, 0, TAU, 48, Color(1, 0.16, 0.16, 1 - rp), 2.0)
	elif s < 19.6:
		var sec := int(s - 5.5)
		txt("%02d:%02d" % [sec / 60, sec % 60], cx, y + 250, 26, "#ffffff", "center")
		# vlna hlasu, při křiku přepálená
		var talking := false
		for c in game.D.CALL:
			if s >= c[0] and s < c[0] + 3.0: talking = true
		var amp := (1.0 if s < 15.8 else 2.4) if talking else 0.08
		for i in 40:
			var h2 := absf(sin(i * 1.7 + t * 23.0) * sin(i * 0.43 + t * 7.0)) * 34.0 * amp * randf_range(0.6, 1.0)
			rect(x + 32 + i * 5.6, y + 300 - h2 / 2, 3, maxf(2, h2), R_HOT if amp > 2 else "#ff7070")
	else:
		noise_rect(0.6, x + 20, y + 40, 240, 300)
		vhs_text("CALL LOST", cx, y + 200, 28, "center")
	# tlačítka telefonu
	draw_circle(Vector2(x + 80, y + 405), 28, C("#0f5a1a" if ring else "#1a1a1a"))
	draw_circle(Vector2(x + 200, y + 405), 28, C("#7a0a0a"))
	txt("✆", x + 80, y + 415, 26, "#ffffff", "center")
	txt("✆", x + 200, y + 415, 26, "#ffffff", "center")

func draw_home(t: float) -> void:
	vignette(0.8)
	var s: float = game.scene_t
	if s < 2:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - s / 2))
	if s < 2.2:
		vhs_title("A WEEK AFTER THE FIRE", HW / 2, 330, 40, "center")
		txt("Your apartment · 2:47 AM", HW / 2, 372, 20, "#ffb0b0", "center")
	if s > 1.5 and s < 21.5:
		_phone_panel(s, t)
	vhs_osd(s, "REC ●", 62.0)
	var cur = null
	for c in game.D.CALL:
		if s >= c[0] and s < c[0] + 3.2:
			cur = c
	if cur and s < 20:
		var yell: bool = cur[0] >= 15.8
		var j := Vector2(randf_range(-4, 4), randf_range(-3, 3)) if yell else Vector2.ZERO
		rect(80 + j.x, 600 + j.y, HW - 480, 76, Color(0, 0, 0, 0.82))
		rect(80 + j.x, 600 + j.y, 4, 76, R_MAIN)
		txt("D. · ON THE PHONE", 100 + j.x, 622 + j.y, 14, R_HOT)
		txt(cur[1], 100 + j.x, 656 + j.y, 24 if yell else 21, "#ffffff" if not yell else "#ff6a6a")
	if s > 9.5 and s < 15.8 and game.home_reply == null:
		vhs_text("ANSWER:", 80, 380, 18)
		for i in game.D.HC.size():
			var k: String = game.D.HC[i][0]
			big_btn(80, 396 + i * 60, 520, 50, game.D.HC[i][1], "hc" + k, func(): game.home_pick(k), true, 18)
	if game.home_reply != null and s - game.home_reply.t < 3.6:
		rect(80, 520, HW - 480, 56, Color(0.12, 0.01, 0.01, 0.85))
		rect(80, 520, 4, 56, "#ffffff")
		txt("YOU: " + game.home_reply.text, 100, 556, 20, "#ffd8d8")
	if s > 19.6 and s < 21.5:
		noise(0.25)
	if s > 21.5 and s < 25:
		txt("\"I have to go back there.\"", HW / 2, 650, 24, "#ffd0d0", "center")
	if s > 44:
		big_btn(HW / 2 - 220, 560, 440, 64, "🚗 DRIVE TO VOXIE'S", "drive", func():
			game.home.visible = false
			game.audio.sfx("clunk")
			game.scenes.start_drive(), true, 24, true)
	else:
		big_btn(HW - 200, 660, 176, 40, "SKIP ▶", "hskip", func(): game.scene_t = 44.5, true, 16, true)

func draw_finale(t: float) -> void:
	vignette(0.75)
	var s: float = game.scene_t
	var heart = game.G != null and game.G.heartOff
	if s < 1.5:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - s / 1.5))
	var cur = null
	for c in game.D.FIN_SUB:
		if s >= c[0] and s < c[0] + 3:
			cur = c
	if cur:
		rr(HW / 2 - 380, 600, 760, 62, 10, Color(0, 0, 0, 0.7))
		if cur[1] != "":
			txt(cur[1], HW / 2 - 364, 620, 14, "#d0a0ff")
		txt(cur[2], HW / 2, 648, 20, "#ffffff", "center")
	if not heart:
		var ca = null
		for c in game.D.FIN_A:
			if s >= c[0] and s < c[0] + 2.8:
				ca = c
		if ca:
			rr(HW / 2 - 380, 520, 760, 62, 10, Color(0.12, 0, 0, 0.7))
			if ca[1] != "":
				txt(ca[1], HW / 2 - 364, 540, 14, "#ff8080")
			txt(ca[2], HW / 2, 568, 20, "#ffffff", "center")
	if heart:
		if s > 48:
			rect(0, 0, HW, HH, Color(1, 1, 1, clampf((s - 48) / 3, 0, 1)))
	elif s > 51.5:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((s - 51.5) / 1.3, 0, 1)))
		if s > 52.3:
			neon("HERNA ŽIJE", HW / 2, 360, 54, "#ff2020", 22)
	if not heart and s >= 48.8 and game.fin_pick == null:
		txt("Odpovědět Vojtěchovi:", HW / 2, 400, 16, "#ff8080", "center")
		for i in game.D.FIN_C.size():
			var k: String = game.D.FIN_C[i][0]
			btn(HW / 2 - 190, 420 + i * 58, 380, 48, game.D.FIN_C[i][1], "fc" + k, func(): game.fin_choose(k), true, 18, "#ff5050")
	if game.fin_pick != null and game.D.FIN_R.has(game.fin_pick) and s < 53:
		rr(HW / 2 - 380, 520, 760, 62, 10, Color(0.12, 0, 0, 0.75))
		txt("Vojtěch", HW / 2 - 364, 540, 14, "#ff8080")
		txt(game.D.FIN_R[game.fin_pick], HW / 2, 568, 20, "#ffffff", "center")
	btn(HW - 220, 24, 196, 44, "SKIP ▶", "fskip", func():
		if game.fin_pick == null:
			game.fin_pick = "skip"
		game.scene_t = 53.0, true, 16)

func draw_cut(t: float) -> void:
	var c = game.G.cut
	var ct: float = c.t
	var SUB = game.cut_subs(c.k)
	vignette(0.7)
	var cur = null
	for s in SUB:
		if ct >= s[0] and ct < s[0] + 3:
			cur = s
	if cur:
		rr(HW / 2 - 380, 600, 760, 62, 10, Color(0, 0, 0, 0.72))
		if cur[1] != "":
			txt(cur[1], HW / 2 - 364, 620, 14, "#d0a0ff" if (cur[1] == "Cocoa" or cur[1] == "Ema") else "#ff8080")
		txt(cur[2], HW / 2, 648, 20, "#ffffff", "center")
	if c.k == "hs":
		if ct > 16:
			rect(0, 0, HW, HH, Color(1, 1, 1, clampf((ct - 16) / 2.5, 0, 1)))
	elif c.k == "fire":
		var a = 0.0
		if ct >= 9 and ct < 10.4:
			a = (ct - 9) / 1.4
		elif ct >= 10.4 and ct < 12:
			a = 1 - (ct - 10.4) / 1.6
		elif ct > 22.6:
			a = clampf((ct - 22.6) / 2, 0, 1)
		if a > 0:
			rect(0, 0, HW, HH, Color(0, 0, 0, a))
		if ct > 5 and ct < 9.6:
			rect(0, 0, HW, HH, Color(1, 0.31, 0, clampf((ct - 5) / 8, 0, 0.35)))
	if c.k != "photo":
		btn(HW - 220, 24, 196, 44, "SKIP ▶", "cskip", func(): game.end_cut(3 if c.k == "hs" else 4), true, 16)

func draw_news(t: float) -> void:
	var N = game.D.NEWS.get(str(game.news_end), game.D.NEWS["1"])
	rect(0, 0, HW, HH, "#0a0806")
	var x = HW / 2 - 420
	var y = 40.0
	rect(x, y, 840, 600, "#d8d0bc")
	txt("RANNÍ ZPRÁVY", x + 420, y + 56, 46, "#1a1410", "center")
	rect(x + 30, y + 72, 780, 3, "#1a1410")
	txt(N.h, x + 420, y + 124, 26 if N.h.length() > 36 else 30, "#000000", "center")
	txt(N.sub, x + 420, y + 156, 17, "#3a2a1a", "center")
	wrap_txt(N.b, x + 40, y + 200, 760, 17, "#1a1410")
	wrap_txt(N.t + (" Hlídač se prý druhý den vrátil." if (game.news_end == 1 and game.SV.fin == "back") else ""), x + 40, y + 430, 760, 17, N.tc)
	if game.scene_t > 3 and game.news_end in [1, 5]:
		# po článku o zatčení: vězení, pravda o D. a springlock failure
		btn(HW - 280, 652, 256, 54, "POKRAČOVAT ▶", "toprison", game.scenes.start_prison, true, 18, "#ff5050")
	elif game.scene_t > 3 and game.news_end == 3:
		btn(HW - 260, 652, 236, 54, "▶ ??? (EASTER EGG)", "egg3", game.scenes.start_prison, true, 16, "#8fe0ff")
	if game.scene_t > 3:
		neon(N.l, HW / 2, y + 540, 30, N.c, 14)
		btn(HW / 2 - 150, 652, 300, 54, "MENU", "nmenu", game.to_menu, true, 20)

# ---------------------------------------------------------------- VSTUP
func _hit(p: Vector2):
	for i in range(buttons.size() - 1, -1, -1):
		var b: Dictionary = buttons[i]
		if p.x >= b.x and p.x <= b.x + b.w and p.y >= b.y and p.y <= b.y + b.h:
			return b
	return null
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and game.S != "menu":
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
		var b = _hit(e.position / HK)
		hover_btn = b.id if b else null
	elif e is InputEventKey:
		_key(e)
func _down(id: int, p: Vector2) -> void:
	var G = game.G
	if game.S == "menu":
		game.audio.start_menu_song()
	var b = _hit(p)
	if b and b.id == "flash":
		if G and not G.out and not G.roam:
			G.flash = true
			flash_id = id
			game.audio.sfx("click")
		return
	if b:
		b.cb.call()
		return
	if inspect != null:
		drag = {"id": id, "x": p.x, "y": p.y, "insp": true}
		return
	if game.S == "intro":
		game.begin_play()
		return
	if game.S == "mini" or (game.S == "play" and G.roam and p.x < HW * 0.45):
		joy = {"id": id, "ox": p.x, "oy": p.y, "dx": 0.0, "dy": 0.0}
		return
	if game.S == "extras" and EX.page == "chars":
		drag = {"id": id, "x": p.x, "ex": true}
		return
	if game.S == "play" and G.roam:
		drag = {"id": id, "x": p.x, "y": p.y, "yaw": G.rp.yaw, "pitch": G.rp.pitch, "roam": true}
		return
	if game.S == "play" and not G.mon:
		drag = {"id": id, "x": p.x, "look": G.look}
func _move(id: int, p: Vector2) -> void:
	var G = game.G
	if joy and joy.id == id:
		var dx = (p.x - joy.ox) / 70
		var dy = (p.y - joy.oy) / 70
		var m = Vector2(dx, dy).length()
		if m > 1:
			dx /= m
			dy /= m
		joy.dx = dx
		joy.dy = dy
	if drag and drag.id == id:
		if drag.get("insp"):
			inspect.ry = inspect.get("ry", 0.0) + (p.x - drag.x) / HW * 6
			inspect.rx = clampf(inspect.get("rx", 0.1) + (p.y - drag.y) / HH * 4, -1.4, 1.4)
			drag.x = p.x
			drag.y = p.y
		elif drag.get("ex"):
			EX.rot += (p.x - drag.x) / HW * 7
			drag.x = p.x
		elif drag.get("roam"):
			G.rp.yaw = drag.yaw - (p.x - drag.x) / HW * 4
			G.rp.pitch = clampf(drag.pitch - (p.y - drag.y) / HH * 2.5, -0.9, 0.7)
		elif G:
			G.look = clampf(drag.look - (p.x - drag.x) / HW * 2.6 * game.st_get("cam_sens", 1.0), -1.25, 1.25)
func _up(id: int) -> void:
	if joy and joy.id == id:
		joy = null
	if drag and drag.id == id:
		drag = null
	if flash_id == id and game.G:
		game.G.flash = false
		flash_id = -1
func _keyname(e: InputEventKey) -> String:
	match e.keycode:
		KEY_LEFT: return "left"
		KEY_RIGHT: return "right"
		KEY_UP: return "up"
		KEY_DOWN: return "down"
		KEY_SPACE: return " "
		KEY_SHIFT: return "shift"
		KEY_F1: return "f1"
		KEY_QUOTELEFT: return "`"
	return OS.get_keycode_string(e.keycode).to_lower()
func _key(e: InputEventKey) -> void:
	var k = _keyname(e)
	var G = game.G
	if not e.pressed:
		game.keys[k] = false
		if k == "f" and G:
			G.flash = false
		return
	if e.echo:
		return
	game.keys[k] = true
	if game.S != "play":
		return
	if k == "`" or k == "f1":
		game.DEV.panel = not game.DEV.panel
		return
	if k == "i":
		inv_open = not inv_open
		inspect = null
		return
	if G.roam:
		if k == " ":
			game.roam_jump()
		return
	if k == " " or k == "s":
		game.toggle_mon()
	if k == "f" and not G.out:
		G.flash = true
