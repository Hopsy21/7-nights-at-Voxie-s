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
	s = game.extra.cs(T(s))
	s = T(s)
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	s = game.extra.cs(T(s))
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
	s = game.extra.cs(T(s))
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

func btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 20.0, _col := "") -> void:
	big_btn(x, y, w, h, label, id, cb, on, size, true)

## tmavý panel s červenou linkou (titulky, inventář, HUD)
func panel(x: float, y: float, w: float, h: float, a := 0.82) -> void:
	rect(x, y, w, h, Color(0.08, 0.01, 0.01, a))
	draw_rect(Rect2(x, y, w, h), C(R_DARK), false, 1.5)

func bat_panel(use: int) -> void:
	var G = game.G
	panel(24, 582, 220, 60)
	txt("BATTERY  " + str(ceili(G.bat)) + "%", 36, 606, 17, "#ff5050" if G.bat < 25 else "#f2f2f2")
	txt("USAGE", 36, 630, 12, "#aa8080")
	for i in 4:
		rect(94 + i * 22, 619, 18, 14, (R_MAIN if i >= 2 else "#ff8a8a") if i < use else "#2a1010")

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
		"menu": draw_menu(t)
		"tape":
			if game.tape: game.tape.draw(self)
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
		"arrest", "prison", "drive", "stage": game.scenes.draw(self, t)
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
	game.extra.draw_toast(self)
	if g.st_get("show_fps", false):
		txt(str(Engine.get_frames_per_second()) + " FPS", HW - 12, HH - 10, 14, "#ffff60", "right")

func clock_s() -> String:
	var h: int = game.hour()
	return ("0" if h == 0 else str(h)) + ":00"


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
		bat_panel(1 + (1 if G.mon else 0) + (1 if G.flash else 0) + (1 if G.vox.get("lure") != null else 0))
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
	panel(HW / 2 - 380, sy, 760, 36 + ls.size() * 26)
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
		if G.monA >= 1:
			game.extra.view(self, Rect2(fx, fy, fw, fh), game.feed_cam, G.cam)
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
	if game.no_lure():
		txt("⚠ Speakers are broken", mx, by + 22, 15, "#800000")
	elif game.online(G.cam):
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
	{"q": [0, 1], "p": "f_bud", "t": "Fire destroys Voxie's Fun Factory", "d": "07-15-2023 · Maple Grove Record", "b": "The fire broke out only minutes after the night guard left work at 6:00 AM. According to firefighters, the flames spread from storage into the arcade and onto the stage. The roof above the arcade collapsed at 6:11. Two mascot suits were found inside. The owner has been missing since 1997."},
	{"q": [1, 0], "p": "f_kral", "t": "Chief Kral: It was deliberate. We are looking for an arsonist", "d": "07-17-2023 · Police Department", "b": "Police chief Kral confirmed the Voxie's fire was set on purpose. \"We found a gasoline can in storage and traces of accelerant across the floor. Somebody deleted the camera 7 footage before the fire,\" Kral said. Police are looking for the night guard who left the building at 6:00."},
	{"q": [1], "p": "f_auto", "t": "Kral: The arsonist returns to the scene", "d": "07-21-2023 · Maple Grove Record", "b": "\"The guard is still around. Witnesses saw him at the burnt arcade at night, with a flashlight,\" said Chief Kral. A reward has been offered. A former night guard from 1997, known only as D., told police he had \"never seen\" the new guard."},
	{"q": [2, 0], "p": "f_pred", "t": "1997: Arcade owner vanishes after party", "d": "06-16-1997 · Archive", "b": "Voxie's Fun Factory owner Mr. Vojtech never came home after the birthday party on June 14th. Police found only his car in the parking lot. The arcade was closed, the animatronics left inside. The office key was never found."},
	{"q": [3, 2], "p": "f_kresba", "t": "Search for nine-year-old Ema called off", "d": "06-30-1997 · Archive", "b": "Police have ended the search for nine-year-old Ema, who disappeared during a party at Voxie's. Witnesses say she was last seen near the animatronic rabbit Cocoa. The girl's father, the arcade owner, is also missing."},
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
		# stránka Maple Grove Record Online s fotkou
		rect(cx, cy + 46, cw, 34, "#1c1916")
		txt("MAPLE GROVE RECORD  ·  ONLINE", cx + 14, cy + 69, 17, "#ffffff")
		var tw0: float = cw - 40
		if A.has("p"):
			if not news_tex.has(A.p): news_tex[A.p] = load("res://ui/noviny/" + A.p + ".jpg")
			var pw: float = minf(330.0, cw * 0.4)
			draw_texture_rect(news_tex[A.p], Rect2(cx + cw - pw - 16, cy + 150, pw, pw * 0.627), false)
			draw_rect(Rect2(cx + cw - pw - 16, cy + 150, pw, pw * 0.627), C("#1c1916"), false, 1.0)
			tw0 -= pw + 16
		var hl := wrapt(A.t, cw - 40, 22)
		for i in hl.size():
			txt(hl[i], cx + 20, cy + 108 + i * 24, 22, "#000080")
		txt(A.d, cx + 20, cy + 110 + hl.size() * 20, 13, "#666666")
		wrap_txt(A.b, cx + 20, cy + 166, tw0, 16, "#000000")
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
	var items = [["📄", "cam7_footage_07-15-2023.avi", "Cannot restore: file was overwritten."], ["📄", "shift_d_1997.txt", "\"Return the office key to the owner.\" - never sent"], ["📄", "insurance_policy.doc", "Building insurance. Raised one week before the fire. Signature illegible."]]
	for i in items.size():
		txt(items[i][0], x + 30, y + 86 + i * 70, 26, "#000000")
		txt(items[i][1], x + 70, y + 76 + i * 70, 15, "#000080")
		txt(items[i][2], x + 70, y + 98 + i * 70, 13, "#444444")

func noise_rect(a: float, x: float, y: float, w: float, h: float) -> void:
	if a > 0:
		draw_texture_rect(noise_frames[randi() % 5], Rect2(x, y, w, h), false, Color(1, 1, 1, minf(1, a) * alpha))

func task_line(x: float, y: float, w := 900.0) -> void:
	var G = game.G
	var st = game.cur_task()
	if st:
		var ls = wrapt("TASK: " + st.name + " → " + game.CAMS.get(st.room, st.room), w, 14)
		for i in ls.size():
			txt(ls[i], x, y + i * 20, 14, "#ffb0b0")
	elif game.tasks(G.night).size() and not G.custom:
		txt("✓ Night task done", x, y, 14, "#8aff9a")

func draw_roam(t: float) -> void:
	var G = game.G
	vignette(0.75)
	if G.cut:
		draw_cut(t)
		return
	if G.egg and G.egg.sub != "":
		panel(HW / 2 - 380, 600, 760, 62)
		txt(G.egg.sub, HW / 2, 638, 20, "#ffffff", "center")
	txt(clock_s(), HW - 24, 48, 40, "#f2f2f2", "right")
	txt(("CUSTOM NIGHT" if G.custom else "NIGHT " + str(G.night)) + " · BUILDING", 24, 36, 20, "#f2f2f2")
	bat_panel(2)
	panel(24, 648, 220, 26)
	txt("STAMINA", 36, 666, 12, "#aa8080")
	rect(102, 657, 130, 8, "#2a1010")
	rect(102, 657, 130 * G.rp.st, 8, "#f2f2f2")
	var sc = 0.45
	var mx = 24.0
	var my = 60.0
	panel(mx - 4, my - 4, 396 * sc + 8, 270 * sc + 8, 0.7)
	var st = game.cur_task()
	for id in game.D.MAP:
		var r = game.D.MAP[id]
		draw_rect(Rect2(mx + r[0] * sc, my + r[1] * sc, r[2] * sc, r[3] * sc), C("#ffe46b" if (st and st.room == id and sin(t * 6) > 0) else "#663333"), false, 1.5)
	var px = mx + map_x(G.rp.x) * sc
	var py = my + map_y(G.rp.z - game.RZ) * sc
	circle(px, py, 4, "#ffffff")
	line(px, py, px - sin(G.rp.yaw) * 10, py - cos(G.rp.yaw) * 10, "#ffffff", 1.5)
	task_line(24, my + 272 * sc + 24, 230)
	if st and st.kind != "pick" and G.hold > 0:
		panel(HW / 2 - 160, 560, 320, 18)
		rect(HW / 2 - 157, 563, 314 * G.hold / st.t, 12, R_MAIN)
	if G.vox.lit > 0:
		txt("Voxie couvá…", HW / 2, 540, 18, "#ffb0b0", "center")
	btn(HW - 150, 400, 120, 90, "▲ SKOK", "jump", game.roam_jump, true, 18, "#6bc8ff")
	if G.hsReady:
		btn(HW / 2 - 150, 540, 300, 64, "🤝 PODAT RUKU", "hs", game.start_hs, true, 22, "#8fe0ff")
	elif G.get("giveReady", false):
		btn(HW / 2 - 170, 540, 340, 64, "📷 DÁT VOXIEMU FOTKY (" + str(G.photos) + ")", "give", game.give_photos, true, 20, "#ffe46b")
	if G.can and not G.egg:
		btn(HW - 280, 540, 256, 56, "🔥 POLÍT A PODPÁLIT", "burn", game.start_burn, true, 17, "#ff7020")
	if game.near_desk():
		btn(HW / 2 - 160, 634, 320, 56, "🪑 ZPĚT KE STOLU", "back", game.back_desk, true, 18, "#5dff8a")
	if joy:
		ring(joy.ox, joy.oy, 70, Color(1, 1, 1, 0.5), 3)
		circle(joy.ox + joy.dx * 70, joy.oy + joy.dy * 70, 26, Color(1, 1, 1, 0.5))
	else:
		txt("◀ vlevo: chůze (na doraz = běh) · vpravo: rozhlížení ▶", HW / 2, 714, 13, "#777777", "center")
	var sp = game.speech
	if sp and sp.t < sp.dur:
		panel(HW / 2 - 380, 140, 760, 86)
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
	panel(HW / 2 - 360, 150, 720, 430, 0.92)
	vhs_title("INVENTORY", HW / 2, 192, 30, "center")
	if G.inv.is_empty():
		txt("Zatím nic. Hledej po budově (kanystr, kresba, Cocoina hlava, fotky).", HW / 2, 360, 17, "#aaaaaa", "center")
	for i in G.inv.size():
		var id: String = G.inv[i]
		var info = INV_INFO.get(id, ["?", id, ""])
		var x = HW / 2 - 330 + (i % 3) * 222
		var y = 220 + floor(i / 3.0) * 160
		panel(x, y, 210, 146, 0.9)
		txt(info[0], x + 105, y + 52, 40, "#ffffff", "center")
		txt(info[1], x + 105, y + 86, 14, "#ffd8d8", "center")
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
	panel(HW - 470, 150, 440, 380, 0.92)
	vhs_title(info[1], HW - 250, 196, 24, "center")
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
## nové 3D logo (loga/): na střed mezi x a x+w, jemně dýchá a občas mu blikne neon
var logo3d: Texture2D
func draw_title(x: float, y: float, w: float) -> void:
	if logo3d == null: logo3d = load("res://loading/logo.png")
	var h: float = w * logo3d.get_height() / logo3d.get_width()
	draw_texture_rect(logo3d, Rect2(x, y, w, h), false, Color(1, 1, 1, alpha * (0.6 if randf() < 0.012 else 1.0)))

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
	draw_title(44, 4, 452)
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
	txt("Ver. 3.4.0", HW - 30, 700, 22, "#ffffff", "right")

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
		var L = ["", "", "Pořád to tu jiskří.", "Kamery šeptají tvoje jméno.", "Někdo přepsal záznamy z té noci.", "Herna dýchá.", "Slyšíš kroky i ve dne.", "Poslední noc.", "Voxie %d · Cocoa %d · Squirm %d" % [game.CUST.v, game.CUST.c, game.CUST.s]]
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
		panel(HW / 2 - 380, 600, 760, 62)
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
	txt("CZECH SUBTITLES:", 330, 326, 14, "#f2f2f2")
	_chk(330, 336, g.extra.cs_on, "ON", "cssub", g.extra.flip_cs)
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
			for k2 in ["v2_night", "v2r_cust", "v2_cocgone", "v2_end", "v2_cn_stars"]:
				g.store.erase(k2)
			g.extra.reset()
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
		for k3 in ["vhs_on", "vhs_amt", "vol_master", "vol_sfx", "vol_amb", "vol_voice", "vol_music", "cam_sens", "gfx_q", "cam_vfx", "show_fps", "cs_subs"]:
			g.store.erase(k3)
		g.extra.refresh_cs()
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
		vhs_title("6:00", HW / 2, 300, 110, "center")
		vhs_osd(st, "STOP ■")
		if G.custom:
			txt("Custom Night survived!  " + game.CN_PRESETS[game.CN.match_preset(game.CUST, game.CN_PRESETS)][0] + "  (%d/%d/%d)" % [game.CUST.v, game.CUST.c, game.CUST.s], HW / 2, 380, 24, "#ffffff", "center")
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
			btn(HW / 2 - 200, 440, 400, 56, "↻ PLAY AGAIN", "again", game.start_custom)
		elif win:
			btn(HW / 2 - 200, 440, 400, 56, "▶ NOC " + str(G.night + 1) if G.night < 7 else "▶ POKRAČOVAT", "again", func():
				if game.G.night < 7:
					game.start_night(game.G.night + 1)
				else:
					game.start_finale())
		else:
			btn(HW / 2 - 200, 440, 400, 56, "↻ RETRY NIGHT " + str(G.night), "again", func(): game.new_game())
		btn(HW / 2 - 200, 512, 400, 56, "MENU", "menu", game.to_menu)

func draw_custom(t: float) -> void:
	if menu_bg.size(): draw_texture_rect(menu_bg[0], Rect2(0, 0, HW, HH), false)
	save_()
	var hw0: float = HW
	if HW < 1240.0:
		rect(0, 0, HW, HH, "#050000")
		translate(0, HH * (1.0 - HW / 1240.0) / 2)
		scale_(HW / 1240.0, HW / 1240.0)
		HW = 1240.0
	game.CN.draw(self, game, t, {"CU": game.CUST, "on": "#ff2a2a", "star": "v2_cn_stars", "presets": game.CN_PRESETS, "start": game.start_custom, "back": game.to_menu,
		"save": func(): game.st_set("v2r_cust", game.CUST),
		"chars": [["v", "BURNT VOXIE", "res://ui/dead_voxie.png", "res://ui/dead_voxie_b.png"], ["c", "SHADOW COCOA", "res://ui/dead_cocoa.png", "res://ui/dead_cocoa_b.png"], ["s", "BROKEN SQUIRM", "res://ui/dead_squirm.png", "res://ui/dead_squirm_b.png"]],
		"tog": [["COCOA PASSIVE", "cocPassive"], ["WEAK BATTERY", "weakBat"], ["NO SOUND LURE", "noLure"]]})
	HW = hw0
	restore_()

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
	panel(x, y, 390, 470, 0.9)
	var v = G.vox
	txt("čas %.1f s (%d:00) · baterie %.1f %%" % [G.t, game.hour(), G.bat], x + 12, y + 22, 13, "#ffffff")
	txt("Voxie: " + str(game.ROUTE[v.i]) + " krok " + str(v.i) + " díra %.1f" % v.holeT, x + 12, y + 39, 13, "#ffb0b0")
	txt("Cocoa: " + ("V KANCELÁŘI" if G.coc.on else "za %d s" % int(G.coc.t)), x + 12, y + 56, 13, "#ffb0b0")
	var B = [
		["+1 HOUR", func(): game.G.t = minf(6 * game.HOUR - 1, game.G.t + game.HOUR)], ["SKIP TO 6 AM", func(): game.G.t = 6 * game.HOUR - 0.1], ["BATERIE 100", func():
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
	rect(0, 0, HW, HH, Color(0.03, 0, 0, 0.9))
	var cx = HW / 2
	vhs_title("DEV", cx, 110, 44, "center")
	txt("Night at Voxie's 2 v3.4.0 · for creators and testing", cx, 142, 16, "#ffb0b0", "center")
	btn(cx - 300, 190, 600, 54, "IN-GAME DEV PANEL: " + ("ON" if DEV.on else "OFF"), "dvon", func():
		DEV.on = not DEV.on
		game.st_set("v2_dev", DEV.on), true, 20, "#5dff8a")
	btn(cx - 300, 260, 600, 54, "▶ START NIGHT WITH DEV PANEL", "dvgo", func():
		DEV.on = true
		DEV.panel = true
		game.new_game(game.menu_night), true, 20, "#5dff8a")
	btn(cx - 300, 330, 600, 54, "RESET PROGRESS", "dvr", func():
		for k in ["v2_won", "v2_night", "v2_end"]:
			game.store.erase(k)
		game.st_set("v2_dev", DEV.on), true, 20, "#5dff8a")
	btn(cx - 300, 400, 600, 54, "UNLOCK ALL NIGHTS", "dvu", func(): game.st_set("v2_night", 7), true, 20, "#5dff8a")
	btn(cx - 300, 470, 600, 54, "▶ INTRO: VOXIE-CAM BOOT", "dvboot", func():
		game.new_game(1)
		game.start_boot(), true, 20, "#5dff8a")
	btn(cx - 300, 540, 600, 54, "FIND ALL DRAWING PIECES", "dvx", game.extra.dev_all, true, 20, "#5dff8a")
	btn(cx - 150, 616, 300, 54, "← MENU", "dvb", game.to_menu, true, 20, "#5dff8a")

# ---------------------------------------------------------------- EXTRAS
const EX_CHARS := [
	{"name": "BURNT VOXIE", "sub": "springlock · 6'6\" · Mr. Vojtech is still inside", "col": "#ff6b4a", "text": "The fire turned Voxie into a charred skeleton. An ear and a hand are gone, the jaw hangs loose and cables stick out of the broken belly. One eye dangles, the other glows red. He walks from the stage to the LEFT door. You hear him sparking before you see him. He only fears the light."},
	{"name": "SHADOW COCOA", "sub": "soul · no body · only eyes", "col": "#d0a0ff", "text": "All that is left of Cocoa is a black silhouette with glowing eyes. She appears in the office and drains the battery until you shine a light on her. She still wants to help - drive her off and she whispers a hint. Vojtech claims she belongs to him. Her name was Ema."},
	{"name": "BROKEN SQUIRM", "sub": "band animatronic · no arms · guitar in the skull", "col": "#8aff6a", "text": "Squirm was on stage when the roof came down. Both arms were torn off, the eyes burst and only red lamps are left in the sockets. The neck of his own guitar went straight through his head. He crawls from the arcade to the RIGHT door. Sound lures him away, the flashlight stops him."},
	{"name": "COCOA'S REMAINS", "sub": "arcade · the real body", "col": "#ffb080", "text": "The burnt body of the real Cocoa, sitting headless by the arcade wall. The head lies next to it: crushed, one eye socket empty, thick cables hanging from the neck. A burnt photo lies in front of her. A little girl and her father."},
]
const EX_SCENES := [["PHONE CALL FROM D.", "home"], ["DRIVE TO VOXIE'S", "drive"], ["COMPUTER BOOT", "boot"], ["THE LAST NIGHT", "stage"], ["PULLED OVER", "cop"], ["PRISON & SPRINGLOCK", "prison"]]
func draw_extras(t: float) -> void:
	var tabs = [["chars", "CHARACTERS"], ["map", "MAP"], ["mini", "MINIGAMES"], ["tapes", "TAPES"], ["scenes", "SCENES"], ["awards", "AWARDS"], ["art", "DRAWING"]]
	var tb: float = (HW - 194 - 220) / tabs.size()
	if EX.page != "chars":
		rect(0, 0, HW, HH, Color(0.03, 0.0, 0.0, 0.93))
	vhs_title("EXTRAS", 40, 62, 40)
	for i in tabs.size():
		var id: String = tabs[i][0]
		big_btn(220 + i * tb, 26, tb - 8, 44, tabs[i][1], "ext" + id, func():
			EX.page = id
			EX.scare = -1.0
			game.audio.sfx("click"), true, 17, true)
		if EX.page == id:
			rect(220 + i * tb, 72, tb - 8, 4, R_MAIN)
	big_btn(HW - 180, 26, 160, 44, "← MENU", "exb", game.to_menu, true, 17, true)
	match EX.page:
		"chars": _ex_chars()
		"awards": game.extra.page_awards(self)
		"art": game.extra.page_art(self)
		"map": _ex_map()
		"mini": _ex_mini()
		"tapes": _ex_tapes()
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
	var anims = [[["IDLE", "Idle"], ["WALK", "Walk"], ["DANCE" if EX.get("endo", false) else "LIMP", "Limp"]], [["IDLE", "Idle"], ["WALK", "Float"], ["DANCE", "Vanish"]] if EX.get("endo", false) else [["IDLE", "Idle"], ["FLOAT", "Float"], ["VANISH", "Vanish"]], [["IDLE", "Idle"], ["WALK", "Float"]], []][EX.idx]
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
		big_btn(x + 24, 392, 442, 40, "SHOW CURRENT FORM" if EX.get("endo", false) else "SHOW ENDOSKELETON (BEFORE ASSEMBLY)", "exendo", func():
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
		txt(Mini.DEF[n].title if on else "LOCKED", x + 74, y + 44, 19, "#ffffff" if on else "#6a5050")
		txt(Mini.DEF[n].sub if on else "Reach night " + str(n), x + 74, y + 68, 11, "#a08a8a")
		big_btn(x + 24, y + 130, 227, 50, "▶ PLAY", "exm" + str(n), func():
			start_mini(n)
			MG.replay = true, on, 18, true)

func _ex_scenes() -> void:
	var won: bool = game.st_get("v2_won", false)
	for i in EX_SCENES.size():
		var e = EX_SCENES[i]
		var on: bool = i < 3 or won
		var y = 108 + i * 84
		_panel(60, y, HW - 120, 74)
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
const Mini := preload("res://scripts/mini.gd")
func start_mini(n: int) -> void:
	game.audio.stop_menu_song()
	MG = Mini.new()
	MG.start(self, n)
	game.S = "mini"
	game.scene_t = 0.0
	joy = null
	game.audio.sfx("cam")
func mini_done() -> void:
	if MG.replay:
		game.back_to_extras()
		return
	if MG.n == 1:
		game.start_home()
	else:
		game.new_game(MG.n)
func update_mini(dt: float) -> void:
	if MG.update(dt):
		mini_done()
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
	MG.draw(t)
	big_btn(HW - 150, 662, 120, 40, "SKIP ▶", "mskip", mini_done, true, 16, true)

## noviny Maple Grove Record (stejné jako v jedničce), stránky jsou v ui/noviny
var news_tex := {}
func newspaper(page: String) -> float:
	if not news_tex.has(page): news_tex[page] = load("res://ui/noviny/" + page + ".jpg")
	var tx: Texture2D = news_tex[page]
	var h: float = HH - 20.0
	var w: float = h * tx.get_width() / tx.get_height()
	rect(HW / 2 - w / 2 + 8, 20, w, h, Color(0, 0, 0, 0.5))
	draw_texture_rect(tx, Rect2(HW / 2 - w / 2, 10, w, h), false)
	return w

func paper_in(page: String) -> float:
	rect(0, 0, HW, HH, "#0a0608")
	var k = game.ease_io(clampf(game.scene_t / 1.6, 0, 1))
	var cx = HW / 2
	save_()
	translate(cx, HH / 2)
	rotate_((1 - k) * -0.25 - 0.012)
	scale_(0.6 + 0.4 * k, 0.6 + 0.4 * k)
	translate(-cx, -HH / 2)
	var w := newspaper(page)
	restore_()
	noise(0.04)
	vignette(0.5)
	return w

func draw_paper1(_t: float) -> void:
	var w := paper_in("pozar")
	if game.scene_t > 2:
		var tl := wrapt("A week later, your phone rings...", (HW - w) / 2 - 60, 20)
		for i in tl.size():
			txt(tl[i], 30, 620 + i * 28, 20, "#ff5050")
		btn(HW - 260, HH - 80, 236, 56, "CONTINUE ▶", "pp", func(): game.start_night(paper_n), true, 18)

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
	elif s < 21.2:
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
	if cur and s < 21.2:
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
	if s > 21.2 and s < 23.0:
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
		panel(HW / 2 - 380, 600, 760, 62)
		if cur[1] != "":
			txt(cur[1], HW / 2 - 364, 620, 14, "#d0a0ff")
		txt(cur[2], HW / 2, 648, 20, "#ffffff", "center")
	if not heart:
		var ca = null
		for c in game.D.FIN_A:
			if s >= c[0] and s < c[0] + 2.8:
				ca = c
		if ca:
			panel(HW / 2 - 380, 520, 760, 62)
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
		panel(HW / 2 - 380, 520, 760, 62)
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
		var bw = maxf(380, tw(cur[2], 20) / 2 + 28)
		panel(HW / 2 - bw, 600, bw * 2, 62)
		if cur[1] != "":
			txt(cur[1], HW / 2 - bw + 16, 620, 14, "#d0a0ff" if (cur[1] == "Cocoa" or cur[1] == "Ema") else "#ff8080")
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
			rect(0, 0, HW, HH, Color(1, 0.31, 0, clampf((ct - 5) / 30, 0, 0.09)))
	if c.k != "photo":
		btn(HW - 220, 24, 196, 44, "SKIP ▶", "cskip", func(): game.end_cut(3 if c.k == "hs" else 4), true, 16)

func draw_news(_t: float) -> void:
	var n: int = clampi(game.news_end, 1, 5)
	var w := paper_in("konec%d" % n)
	var side: float = (HW - w) / 2
	if game.scene_t > 2.5:
		# název konce vlevo od novin
		var E: PackedStringArray = T(game.D.NEWS[str(n)].l).split(": ")
		save_()
		alpha = clampf((game.scene_t - 2.5) / 1.0, 0, 1)
		vhs_title(E[0], 30, 250, 34)
		var ls := wrapt(E[E.size() - 1], side - 50, 24)
		for i in ls.size():
			vhs_text(ls[i], 30, 292 + i * 32, 24)
		if n == 1 and game.SV.fin == "back":
			var bl := wrapt("They say the guard came back the next day.", side - 50, 16)
			for i in bl.size():
				txt(bl[i], 30, 310 + ls.size() * 32 + i * 22, 16, "#ff8080")
		restore_()
	if game.scene_t > 3:
		var bw: float = minf(256.0, side - 40)
		if n in [1, 5]:
			# po článku o zatčení: vězení, pravda o D. a springlock failure
			btn(HW - bw - 24, 580, bw, 54, "CONTINUE ▶", "toprison", game.scenes.start_prison, true, 18)
		elif n == 3:
			btn(HW - bw - 24, 580, bw, 54, "▶ ??? (EASTER EGG)", "egg3", game.scenes.start_prison, true, 16)
		btn(HW - bw - 24, 646, bw, 54, "MENU", "nmenu", game.to_menu, true, 20)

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

# ---------------------------------------------------------------- Extras: VHS kazety
func _ex_tapes() -> void:
	var D: Dictionary = preload("res://scripts/tapes.gd").list()
	vhs_title("VOXIE'S SHOW TAPES", 60, 142, 28)
	var i := 0
	var w: float = (HW - 120.0 - 40.0) / 3.0
	for k in D:
		var c: Dictionary = D[k]
		var x: float = 60.0 + i * (w + 20.0)
		_panel(x, 170, w, 400)
		# kazeta: černé tělo, štítek, okénko a cívky
		var cx := x + 24.0
		var cw := w - 48.0
		rect(cx, 194, cw, 190, "#17151c")
		rect(cx + 6, 200, cw - 12, 178, "#24212c")
		rect(cx + 18, 210, cw - 36, 62, "#efe6d0")
		rect(cx + 18, 210, cw - 36, 12, Color(c.col))
		var sz := 26.0
		while tw(c.name, sz) > cw - 60: sz -= 1
		txt(c.name, cx + cw / 2, 254, sz, "#201820", "center")
		rect(cx + cw * .22, 288, cw * .56, 74, "#0b0a0e")
		for s in [.34, .66]:
			var o := Vector2(cx + cw * s, 325)
			draw_circle(o, 30.0 if s < .5 else 20.0, C("#3a2a20"))
			draw_circle(o, 13.0, C("#e8e4f0"))
			for q in 6:
				var a: float = q * TAU / 6 + game.t_now * 1.2
				draw_line(o + Vector2(cos(a), sin(a)) * 7.0, o + Vector2(cos(a), sin(a)) * 13.0, C("#0b0a0e"), 3.0)
		txt("TAPE No. %d" % int(c.no), x + 24, 420, 18, c.col)
		var rs := 16.0
		while tw(c.role, rs) > cw: rs -= 1
		txt(c.role, x + 24, 446, rs, "#c8a8a8")
		big_btn(x + 24, 474, cw, 60, "▶ PLAY", "tp" + k, func(): game.play_tape(k), true, 20, true)
		i += 1
	txt("Recorded in one take. Do not adjust your set.", HW / 2, 612, 16, "#c8a8a8", "center")
