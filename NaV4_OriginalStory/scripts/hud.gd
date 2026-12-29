extends Control
## HUD NaV4 Nightmare (Godot): stejný kreslicí systém jako NaV2 a NaV3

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
var portraits := {"vox": preload("res://ui/cn_vox.png"), "bun": preload("res://ui/cn_bun.png"), "dn": preload("res://ui/cn_dn.png")}
var noise_frames = []
var scan_tex: ImageTexture
var vig_tex: GradientTexture2D
var tint_k = 0.0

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
	sb.set_corner_radius_all(0)   # VHS styl: všechno hranaté
	sb.anti_aliasing = true
	if stroke != null:
		sb.border_color = C(stroke)
		sb.set_border_width_all(int(lw))
		sb.draw_center = fill != null
	draw_style_box(sb, Rect2(x, y, w, h))

const EN = preload("res://scripts/en.gd")
func tw(s: String, size: float) -> float:
	s = game.extra.cs(EN.t(s))
	return font.get_string_size(EN.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	s = game.extra.cs(EN.t(s))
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
	s = game.extra.cs(EN.t(s))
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
#  NaV4 Nightmare: obrazovky a ovládání
# ====================================================================
var drag = null
var light_id = -1

func btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 20.0, col := "#d088ff") -> void:
	big_btn(x, y, w, h, label, id, cb, on, size, true, "" if col in ["#d088ff", "#a878ff"] else col)

# ---------------------------------------------------------------- VHS styl jako v jedničce a dvojce, tady fialovo-žlutý
const R_MAIN := "#b45cff"
const R_DARK := "#3c0c78"
const R_HOT := "#ffe14a"
const R_SOFT := "#d9b8ff"
func big_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, enabled := true, size := 22.0, center := false, col := "") -> void:
	var hov = hover_btn == id and enabled
	rect(x, y, w, h, Color(0.16, 0.04, 0.28, 0.82) if hov else Color(0.09, 0.02, 0.17, 0.62))
	var bc: Color = Color(R_HOT) if hov else (Color(0.86, 0.80, 0.92, 0.9) if enabled else Color(0.30, 0.26, 0.36, 0.8))
	if enabled and not hov and col != "":
		bc = Color(col)
	draw_rect(Rect2(x, y, w, h), C(bc), false, 2.0)
	if hov:
		rect(x - 6, y, 6, h, "#ffffff")
	while size > 9 and tw(label, size) > w - (14 if center else 24):
		size -= 1
	var tc = (R_HOT if hov or col == "#ffe46b" else "#f2f2f2") if enabled else "#5c5068"
	if center or w < 120:
		txt(label, x + w / 2, y + h / 2 + size * 0.36, size, tc, "center")
	else:
		txt(label, x + 24, y + h / 2 + size * 0.36, size, tc)
	if enabled:
		add_btn(x, y, w, h, id, cb)
func vhs_title(s: String, x: float, y: float, size: float, align := "left", col = R_HOT) -> void:
	var a0 = alpha
	alpha *= 0.9
	txt(s, x + 4, y + 3, size, "#6a1fd0", align)
	alpha = a0
	txt(s, x, y, size, col, align)
	alpha *= 0.25
	txt(s, x - 1, y - 1, size, "#ffffff", align)
	alpha = a0
func vhs_text(s: String, x: float, y: float, size: float, align := "left") -> void:
	var a0 = alpha
	alpha *= 0.75
	txt(s, x + 2, y, size, R_MAIN, align)
	txt(s, x - 2, y, size, "#5a4a00", align)
	alpha = a0
	txt(s, x, y, size, "#ffffff", align)
func vhs_osd(t: float, label := "PLAY ▶", y0 := 62.0) -> void:
	var q: int = int(t)
	vhs_text(label, HW - 230, y0, 30)
	vhs_text("SP  %d:%02d:%02d" % [q / 3600, (q / 60) % 60, q % 60], HW - 230, y0 + 36, 24)
func vhs_line(x: float, y: float, w: float) -> void:
	rect(x, y, w, 3, R_MAIN)
	rect(x + 4, y + 4, w, 2, R_DARK)
func _panel(x: float, y: float, w: float, h: float) -> void:
	rect(x, y, w, h, Color(0.04, 0.0, 0.08, 0.82))
	draw_rect(Rect2(x, y, w, h), C(R_DARK), false, 2)
	rect(x, y, 5, h, R_MAIN)
func _chk(x: float, y: float, on: bool, label: String, id: String, cb: Callable, size := 20.0) -> void:
	rect(x, y, 26, 26, Color(0.75, 0.5, 1, 0.95) if hover_btn == id else Color(0.32, 0.12, 0.55, 0.9))
	draw_rect(Rect2(x, y, 26, 26), C(R_MAIN), false, 1.5)
	if on:
		txt("✓", x + 13, y + 22, 24, R_HOT, "center")
	vhs_text(label, x + 36, y + 22, size)
	add_btn(x, y - 4, 36 + label.length() * size * 0.62, 34, id, cb)
func _slider(x: float, y: float, w: float, label: String, k: String, d: float, lo := 0.0, hi := 1.0) -> void:
	var g = game
	txt(label, x, y + 15, 15, "#f2f2f2")
	var sx := x + 200.0
	var f: float = (g.st_get(k, d) - lo) / (hi - lo)
	rect(sx, y + 2, w, 16, Color(0.12, 0.05, 0.2, 0.9))
	rect(sx, y + 2, w * f, 16, Color(0.7, 0.36, 1, 0.55))
	rect(sx + w * f - 14, y - 2, 28, 24, R_HOT)
	txt(str(int(round(g.st_get(k, d) * 100))) + "%", sx + w + 22, y + 16, 14, "#cccccc")
	for i in 11:
		var vv := lo + (hi - lo) * i / 10.0
		add_btn(sx + w * (i - 0.5) / 10.0, y - 6, w / 10.0, 32, "sl_" + k + str(i), func():
			g.st_set(k, vv)
			g.audio.sfx("click")
			g.apply_settings())
## kulaté logo: obličej nočního Voxieho ve fialovém kruhu
func draw_logo(x: float, y: float, d: float) -> void:
	var c = Vector2(x + d / 2, y + d / 2)
	draw_circle(c, d * 0.45, C("#12041f"))
	var pts = PackedVector2Array()
	var uv = PackedVector2Array()
	for i in 40:
		var v = Vector2.from_angle(i * TAU / 40)
		pts.append(c + v * d * 0.43)
		uv.append(Vector2(0.5, 0.33) + v * Vector2(150.0 / 632, 150.0 / 448))
	draw_colored_polygon(pts, C("#ffffff"), uv, portraits.vox)
	for i in 4:
		draw_arc(c, d * 0.47, 0, TAU, 96, C(Color(0.7, 0.36, 1, 0.16)), d * 0.045 + (4 - i) * 4, true)
	draw_arc(c, d * 0.47, 0, TAU, 96, C(R_MAIN), d * 0.045, true)
	draw_arc(c, d * 0.42, 0, TAU, 96, C(R_HOT), d * 0.012, true)

func _draw() -> void:
	var vs = get_viewport_rect().size
	HW = maxf(960.0, HH * vs.x / vs.y)
	HK = minf(vs.y / HH, vs.x / HW)
	buttons = []
	xf = Transform2D.IDENTITY
	xf_stack = []
	alpha = 1.0
	_apply()
	var t: float = game.t_now
	# užší obrazovky (tablety 4:3): široké stránky se zmenší, aby se vešly
	var hw0: float = HW
	if HW < 1240.0 and game.S in ["custom", "settings", "extras", "dead"]:
		if game.S != "extras" and game.S != "custom":
			rect(0, 0, HW, HH, "#06010c")
		var k: float = HW / 1240.0
		translate(0, HH * (1.0 - k) / 2)
		scale_(k, k)
		HW = 1240.0
	match game.S:
		"loading": rect(0, 0, HW, HH, "#000000")
		"menu": draw_menu(t)
		"custom": draw_custom(t)
		"intro": draw_intro()
		"mini": game.mini.draw(self)
		"build": draw_build(t)
		"end": draw_finale(t)
		"home":
			if game.home: game.home.draw(self)
		"tape":
			if game.tape: game.tape.draw(self)
		"extras": draw_extras(t)
		"settings": draw_settings(t)
		"devmenu": draw_devmenu(t)
		"d4", "d7":
			vignette(1.0)
			if game.G.flash > 0:
				rect(0, 0, HW, HH, Color(1, 1, 1, game.G.flash * 1.6))
			noise(0.06 + (0.3 if game.G.d7 == 3 else 0.0))
			if game.S == "d7" and game.G.d7 == 3:
				rect(0, 0, HW, HH, Color(0, 0, 0, clampf(game.G.d7t / 0.9, 0, 1)))
			subs()
			btn(HW - 220, 24, 196, 44, "SKIP ▶", "d7skip", func():
				game.Q.clear()
				game.line = null
				if game.S == "d4":
					game.end_scene()
				else:
					game.G.d7 = 3
					game.G.d7t = 0.5, true, 16)
		"play": draw_play(t)
		"scare": draw_scare(t)
		"dead", "win": draw_end(game.S)
	HW = hw0
	game.extra.draw_toast(self)
	if game.st_get("show_fps", false):
		txt(str(int(Engine.get_frames_per_second())) + " FPS", 10, HH - 8, 14, R_HOT)

## nové 3D logo (loga/): na střed mezi x a x+w, jemně dýchá a občas mu blikne neon
var logo3d: Texture2D
func draw_title(x: float, y: float, w: float) -> void:
	if logo3d == null: logo3d = load("res://loading/logo.png")
	var h: float = w * logo3d.get_height() / logo3d.get_width()
	draw_texture_rect(logo3d, Rect2(x, y, w, h), false, Color(1, 1, 1, alpha * (0.6 if randf() < 0.012 else 1.0)))

func draw_menu(t: float) -> void:
	# tmavý přechod vlevo, pokoj zůstane vidět
	for i in 40:
		rect(i * 16, 0, 16, HH, Color(0.02, 0.0, 0.05, 0.88 * (1.0 - i / 40.0)))
	noise(0.05 + (0.18 if randf() < 0.04 else 0.0))
	vignette(0.7)
	draw_title(44, 4, 452)
	var un: int = game.st_get("v4_night", 1)
	game.menu_night = mini(game.menu_night, un)
	var y = 186.0
	big_btn(60, y, 420, 50, "NEW GAME", "new", func(): game.start_night(1))
	big_btn(60, y + 60, 420, 50, "CONTINUE  ·  NIGHT " + str(un), "cont", func(): game.start_night(un), un > 1)
	for i in range(1, 8):
		var n = i
		big_btn(60 + (i - 1) * 61.3, y + 120, 52, 46, str(i) if i <= un else "🔒", "n" + str(i), func(): game.start_night(n), i <= un)
	var done: bool = game.st_get("v4_end", false)
	big_btn(60, y + 176, 420, 50, "CUSTOM NIGHT" if done else "🔒 CUSTOM NIGHT  ·  BEAT NIGHT 7", "cn", func(): game.open_custom(), done, 22 if done else 18)
	big_btn(60, y + 236, 420, 50, "EXTRAS", "ex", game.start_extras)
	var go = func(q: String):
		game.S = q
		game.scene_t = 0.0
		game.audio.sfx("click")
	big_btn(60, y + 296, 420, 44, "SETTINGS", "settings", func(): go.call("settings"), true, 20)
	big_btn(60, y + 350, 200, 44, "DEV", "dev", func(): go.call("devmenu"), true, 18)
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		big_btn(280, y + 350, 200, 44, "QUIT", "quit", func(): get_tree().quit(), true, 18)
	var cb: int = game.st_get("v4_cn_best", 0)
	txt("★ All 7 nights survived" + (" · Custom Night best " + str(cb) + " / 120" if cb > 0 else "") if done else "★ Nights unlocked: " + str(un) + " / 7", 64, 640, 17, R_HOT)
	txt("Secrets " + str(game.st_get("v4_pieces", []).size()) + " / 5", 64, 666, 15, R_SOFT)
	vhs_osd(game.scene_t)
	txt("Ver. 2.9.0", HW - 30, 700, 22, "#ffffff", "right")

func draw_settings(t: float) -> void:
	var g = game
	rect(0, 0, HW, HH, "#06010c")
	noise(0.05)
	vignette(0.6)
	var flip = func(k: String, d):
		g.st_set(k, not g.st_get(k, d))
		g.apply_settings()
		g.audio.sfx("click")
	var note := "#c79bff"
	vhs_title("GRAPHICS SETTINGS", 30, 52, 30)
	txt("OVERALL GRAPHICS QUALITY:", 30, 86, 14, "#f2f2f2")
	var q: int = g.st_get("gfx_q", 2)
	var qn = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	for i in 4:
		var ii := i
		_chk(30 + i * 140, 98, q == i, qn[i], "gq" + str(i), func():
			g.st_set("gfx_q", ii)
			g.apply_settings()
			g.audio.sfx("click"))
	txt("< 3D resolution + shadows.", 600, 108, 12, note)
	txt("Lower = smoother phones.", 600, 124, 12, note)
	txt("VHS SCREEN EFFECT:", 30, 168, 14, "#f2f2f2")
	_chk(30, 180, g.st_get("vhs_on", true), "ON", "vhs", func(): flip.call("vhs_on", true))
	txt("< Tape noise and color bleeding in menus and minigames.", 120, 198, 12, note)
	_slider(30, 226, 300, "VHS INTENSITY", "vhs_amt", 1.0, 0.0, 2.0)
	txt("SHOW FPS:", 30, 290, 14, "#f2f2f2")
	_chk(30, 302, g.st_get("show_fps", false), "ON", "fps", func(): flip.call("show_fps", false))
	txt("CZECH SUBTITLES:", 330, 290, 14, "#f2f2f2")
	_chk(330, 302, g.extra.cs_on, "ON", "cssub", g.extra.flip_cs)
	vhs_title("AUDIO SETTINGS", 30, 396, 30)
	var vols = [["MASTER VOLUME", "vol_master"], ["SFX VOLUME", "vol_sfx"], ["STORM VOLUME", "vol_amb"], ["VOICES VOLUME", "vol_voice"], ["MUSIC VOLUME", "vol_music"]]
	for i in vols.size():
		_slider(30, 420 + i * 40, 420, vols[i][0], vols[i][1], 1.0)
	txt("< The lullaby warns you. It stays audible even at 0% music.", 30, 634, 12, note)
	var cx: float = HW - 460.0
	vhs_title("HOW TO SURVIVE", cx, 52, 30)
	var ctl = ["Swipe or ◀ ▶ = turn around", "HOLD = LIGHT: door, window, closet", "Shine at them until they back off", "Lullaby slows down? UNDER THE BED", "Breathing behind you? UNDER THE BED", "Light off while you hide", "Survive until 6 AM"]
	for i in ctl.size():
		txt(ctl[i], cx, 86 + i * 24, 15, "#e0d8ea")
	vhs_title("SAVE DATA", cx, 308, 30)
	var armed: bool = reset_armed > 0 and g.scene_t - reset_armed < 4.0
	big_btn(cx, 326, 400, 44, "CLICK AGAIN TO CONFIRM" if armed else "RESET ALL SAVE DATA", "resetsave", func():
		if armed:
			g.reset_progress()
			reset_armed = 0.0
		else:
			reset_armed = maxf(0.001, g.scene_t)
		g.audio.sfx("click"), true, 18, false, R_HOT if armed else "")
	txt("THIS IS NOT REVERSIBLE!!", cx, 394, 14, R_HOT)
	txt("Nights, secrets and Custom Night lock again.", cx, 414, 14, note)
	big_btn(cx, 440, 400, 44, "RESET SETTINGS", "reset", func():
		g.reset_settings()
		g.audio.sfx("click"), true, 18)
	txt("7 Nights at Voxie's #4 · Fun Factory Interactive", cx, 530, 13, "#9a90a8")
	txt("Cocoa & Squirm © BlushCrunch Studio (fan game)", cx, 550, 13, "#9a90a8")
	big_btn(HW / 2 - 110, 666, 220, 44, "CLOSE", "back", game.to_menu, true, 26, true)
var reset_armed := 0.0

func draw_intro() -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#000000")
	save_()
	alpha = clampf(minf(st, 3.0 - st) * 1.6, 0, 1)
	var T = ["", "April 1997. Ema wakes up in the middle of the night. Again.", "Second night. The storm won't stop.", "Third night. Dad is still not home.", "Fourth night. Plush Cocoa is not lying the way I left her.", "Fifth night. The closet smells like old fabric and oil.", "Sixth night. Hollow Bunny waved at me again today.", "May 1997. Now I know what he did. And he knows that I know."]
	txt("Custom Night. She chose her own nightmares." if game.G.custom else T[game.G.night], HW / 2, 330, 24, "#e0b0ff", "center")
	alpha = clampf(minf(st - 3.0, 6.0 - st) * 1.6, 0, 1)
	txt("12:00 AM", HW / 2, 330, 90, "#ffffff", "center")
	txt(nname(), HW / 2, 400, 40, "#b080ff", "center")
	restore_()
	noise(0.06)

func clock_s() -> String:
	var h: int = game.hour()
	return ("12" if h == 0 else str(h)) + " AM"

func draw_play(t: float) -> void:
	var G = game.G
	var D = G.dn
	var under: bool = G.hide > 0.82
	vignette(0.45 + G.fear * 0.5 + (0.25 if under else 0.0))
	if G.flash > 0 and not under:
		rect(0, 0, HW, HH, Color(0.75, 0.82, 1.0, 0.07 if fmod(G.flash, 0.12) > 0.05 else 0.0))
	if D.stage in [2, 3]:
		noise(0.03 + 0.05 * D.peek)
	if not under and G.hide < 0.05 and absf(angle_difference(G.yaw, game.VIEWS[G.view])) < 0.2:
		game.extra.view(self, Rect2(0, 0, HW, HH), game.cam, G.view)
	txt(clock_s(), HW - 24, 56, 44, "#ffffff", "right")
	txt(nname(), HW - 24, 84, 18, "#b080ff", "right")
	# baterka
	rect(24, 24, 220, 24, Color(0.05, 0.01, 0.1, 0.85))
	draw_rect(Rect2(24, 24, 220, 24), C(Color(0.86, 0.80, 0.92, 0.9)), false, 2.0)
	var bc = "#ff4040" if G.batLock else ("#ffe46b" if G.bat > 30 else "#ff9040")
	rect(28, 28, 212 * G.bat / 100.0, 16, bc)
	txt("🔦 " + str(ceili(G.bat)) + " %" + ("  (recharging…)" if G.batLock else ""), 254, 42, 16, bc)
	# ukolébavka
	if G.night < 6:
		var sl: float = clampf(game.room.reel_v, 0, 1) if D.stage < 2 else 0.0
		var lc = "#d0b0ff" if sl > 0.9 else ("#ff4060" if fmod(t, 0.5) < 0.25 else "#ffb0c0")
		txt(("♪ lullaby playing" if sl > 0.9 else ("♪ lullaby slowing down…" if D.stage == 1 else ("♪ …" if D.stage == 0 else "♪ silence"))), 28, 76, 16, lc)
	var names = {"door": "DOOR", "closet": "CLOSET", "window": "WINDOW", "back": "BED"}
	txt("UNDER THE BED" if G.hide > 0.5 else names[G.view], HW / 2, 46, 22, "#ffffff", "center")
	# co dělat
	var warn = ""
	if not under and (D.stage in [1, 2] or (G.bun.side == "behind" and G.bun.stage == 2)):
		warn = "HE IS CHANGING! GET UNDER THE BED!" if D.stage == 2 else "GET UNDER THE BED!"
	elif under and (D.stage in [2, 3] or G.bun.stage == 3 and G.bun.side == "behind"):
		warn = "STAY DOWN · LIGHT OFF"
	if warn != "" and (under or fmod(t, 0.7) < 0.45):
		txt(warn, HW / 2, 84, 24, "#ff5070" if not under else "#c0a0ff", "center")
	var by = HH - 110
	if G.hide < 0.5:
		btn(24, by, 120, 86, "◀", "tl", func(): game.turn(-1), true, 34)
		btn(HW - 144, by, 120, 86, "▶", "tr", func(): game.turn(1), true, 34)
	var lit_on = G.light and not G.batLock
	rr(HW / 2 - 270, by, 260, 86, 14, Color(1, 0.9, 0.5, 0.35) if lit_on else Color(0.09, 0.02, 0.17, 0.62), "#ffe14a", 2)
	txt("🔦 HOLD = LIGHT", HW / 2 - 140, by + 52, 20, "#ffffff", "center")
	add_btn(HW / 2 - 270, by, 260, 86, "light", func(): pass)
	btn(HW / 2 + 10, by, 260, 86, "▲ GET OUT" if G.hiding else "▼ UNDER THE BED", "hide", func(): game.set_hide(not G.hiding), true, 20, "#ff6088" if warn != "" and not under else "#a878ff")
	draw_dev_panel()
	if not has_touch():
		txt("A/D or ←/→ turn · SPACE or F hold light · E bed", HW / 2, by - 14, 13, "#8a80a0", "center")
	subs()

func subs() -> void:
	var l = game.line
	if l == null:
		return
	var ls = wrapt(EN.t(l.t), 680, 20)
	var h = 34 + ls.size() * 24
	var y0 = HH - 132 - h
	rr(HW / 2 - 360, y0, 720, h, 10, Color(0.05, 0.0, 0.08, 0.8), Color(0.71, 0.36, 1.0, 0.8), 2)
	rect(HW / 2 - 360, y0, 5, h, R_HOT)
	var nm = {"T": ["Tomas", "#7fc0ff"], "V": ["Mr. Vojtech", "#9fd0ff"], "E": ["Ema", "#ffb0d8"], "D": ["Hollow Bunny", "#ffe46b"], "H": ["???", "#ff4060"], "NV": ["Nightmare Voxie", "#ff5040"], "NB": ["Nightmare Hollow Bunny", "#ffe46b"], "DN": ["Dark Nighttime", "#ff4030"], "DJ": ["DJ Rewind", "#c090ff"], "F": ["Mr. Vojtech", "#9fd0ff"], "G": ["D.", "#c0c0c0"], "K": ["Mr. Kroupa", "#ffb060"]}.get(l.who, ["", "#ffffff"])
	txt(nm[0], HW / 2 - 344, y0 + 18, 14, nm[1])
	for i in ls.size():
		var o = Vector2(randf_range(-2, 2), randf_range(-2, 2)) if l.who == "H" else Vector2.ZERO
		txt(ls[i], HW / 2 + o.x, y0 + 42 + i * 24 + o.y, 20, "#ffffff" if l.who != "H" else "#ffc0c8", "center")

func draw_scare(t: float) -> void:
	if game.scene_t < 0.08:
		rect(0, 0, HW, HH, "#ffffff")
	noise(0.12 + randf() * 0.12)
	if game.scene_t > 1.6:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((game.scene_t - 1.6) / 0.8, 0, 1)))

func draw_end(kind: String) -> void:
	var G = game.G
	var st: float = game.scene_t
	if kind == "win":
		rect(0, 0, HW, HH, "#05010a")
		noise(maxf(0.06, 0.6 - st))
		vignette(0.7)
		vhs_osd(st, "STOP ■")
		vhs_title("6:00 AM", HW / 2, 270, 110, "center")
		vhs_line(HW / 2 - 280, 292, 560)
		txt("The alarm clock rings. Ema wakes up in her bed.", HW / 2, 340, 22, "#ffffff", "center")
		txt("\"It's morning. It was just a dream.\"", HW / 2, 374, 20, R_SOFT, "center")
		if G.custom:
			var c = game.CUSTOM
			txt("Voxie " + str(c.vox) + " · Hollow Bunny " + str(c.bun) + " · Dark Nighttime " + str(c.dn), HW / 2, 408, 18, R_HOT, "center")
			var pr: int = game.CN.match_preset(c, game.CN_PRESETS)
			if pr > 0:
				vhs_title("★ " + game.CN_PRESETS[pr][0] + " ★", HW / 2, 140, 34, "center")
			big_btn(HW / 2 - 200, 440, 400, 56, "CUSTOM NIGHT", "next", func(): game.open_custom(), true, 22, true)
		elif G.night < 7:
			big_btn(HW / 2 - 200, 440, 400, 56, "▶ NIGHT " + str(G.night + 1), "next", func(): game.start_night(G.night + 1), true, 22, true)
		big_btn(HW / 2 - 200, 512, 400, 50, "MAIN MENU", "menu", game.to_menu, true, 20, true)
		return
	rect(0, 0, HW, HH, "#07010d")
	var info: Array = _death_info()
	var pw := 660.0
	var ph := pw * 448 / 632
	var ox: float = HW - pw - 10
	var creepy: bool = fmod(absf(sin(floorf(st * 9.0) * 12.9898)) * 43758.5, 1.0) > 0.82
	var z := 1.12 if creepy else 1.0
	var j := Vector2(randf() - 0.5, randf() - 0.5) * (10.0 if creepy else 3.0)
	draw_texture_rect(portraits[G.dead_by], Rect2(ox - pw * (z - 1) / 2 + j.x, 150 - ph * (z - 1) / 2 + j.y, pw * z, ph * z), false, Color(1, 0.6, 0.6, 1) if creepy else Color(0.9, 0.8, 1, clampf(st * 1.5, 0, 1)))
	for i in 24:
		rect(ox - 40 + i * 10, 100, 10, 540, Color(0.027, 0.004, 0.05, 1.0 - i / 24.0))
	noise(maxf(0.10, 0.9 - st))
	if st < 0.8:
		return
	txt("7 NIGHTS AT VOXIE'S #4", 60, 60, 26, "#f2f2f2")
	rect(60, 70, 360, 2, R_MAIN)
	txt(nname().to_upper() + " - " + clock_s(), 60, 98, 16, R_HOT)
	vhs_osd(st, "STOP ■")
	vhs_title("GAME OVER", 56, 200, 84)
	vhs_line(60, 216, 560)
	var y := 240.0
	for bx in [["WHO KILLED YOU:", info[0], 28], ["HOW " + info[3] + " KILLED YOU:", info[1], 17], ["WHAT TO DO:", info[2], 17]]:
		var ls = wrapt(bx[1], 520, bx[2])
		var h: float = 42.0 + ls.size() * (bx[2] + 8)
		rect(60, y, 560, h, Color(0.08, 0.02, 0.14, 0.82))
		draw_rect(Rect2(60, y, 560, h), C(R_MAIN), false, 1.5)
		rect(72, y + 14, 8, 8, R_HOT)
		txt(bx[0], 90, y + 24, 15, R_HOT)
		for i in ls.size():
			txt(ls[i], 80, y + 52 + i * (bx[2] + 8), bx[2], "#ffffff")
		y += h + 10
	rect(40, 652, HW - 80, 1, Color(1, 1, 1, 0.25))
	if st > 1.2:
		big_btn(60, 662, 260, 46, "RETRY", "retry", func(): game.start_custom() if G.custom else game.start_night(G.night), true, 20)
		big_btn(HW - 340, 662, 280, 46, "MAIN MENU", "menu", game.to_menu, true, 20)
	txt("© FUN FACTORY INTERACTIVE", HW / 2, 692, 12, "#8a80a0", "center")

func _death_info() -> Array:
	var G = game.G
	match G.dead_by:
		"vox":
			return ["Nightmare Voxie", "He opened the door or the window and nobody shone a light at him.", "Check the door and the window. Hold the light on him until he backs off.", "HE"]
		"dn":
			return ["Dark Nighttime", "The lullaby stopped, DJ Rewind took off his mask and found you.", "Get under the bed before the lullaby stops. Light off, and don't come out early.", "IT"]
	if G.bun.side == "behind":
		return ["Nightmare Hollow Bunny", "He was breathing right behind you.", "When you hear breathing behind you, get under the bed and wait until he leaves.", "HE"]
	return ["Nightmare Hollow Bunny", "He came out of the closet.", "When the closet opens, hold the light on him until he backs off.", "HE"]

## konec celé série (čtyřka je poslední díl)
func draw_finale(t: float) -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#000000")
	noise(0.05)
	save_()
	var L = [["The next day, Ema disappeared at Voxie's.", "#ffb0d8", 24], ["The police searched for her all spring.", "#cccccc", 20], ["Nobody looked inside Cocoa.", "#cccccc", 20]]
	for i in L.size():
		alpha = clampf(st - 0.6 - i * 1.8, 0, 1)
		txt(L[i][0], HW / 2, 210 + i * 42, L[i][2], L[i][1], "center")
	alpha = clampf(st - 6.4, 0, 1)
	vhs_title("THE END", HW / 2, 430, 84, "center")
	txt("7 NIGHT'S AT VOXIE'S", HW / 2, 490, 22, "#ffe46b", "center")
	restore_()
	if st > 3.0:
		btn(HW / 2 - 130, 560, 260, 50, "MENU", "menu", game.to_menu, true, 18)

var eye_mask: ImageTexture
## pohled zevnitř hlavy: dva oválné otvory s mřížkou
func _eye_mask() -> ImageTexture:
	if eye_mask == null:
		var im = Image.create(320, 144, false, Image.FORMAT_RGBA8)
		for y in 144:
			for x in 320:
				var a := 1.0
				for cx in [104.0, 216.0]:
					var d = Vector2((x - cx) / 58.0, (y - 66.0) / 64.0).length()
					a = minf(a, smoothstep(0.90, 1.0, d))
				if a < 1.0 and (x % 20 == 0 or y % 20 == 6):
					a = maxf(a, 0.62)
				im.set_pixel(x, y, Color(0.012, 0.006, 0.004, a))
		eye_mask = ImageTexture.create_from_image(im)
	return eye_mask
func _cable(a: Vector2, b: Vector2, c: String, w := 9.0) -> void:
	var pts = PackedVector2Array()
	var sag = 26.0 + absf(b.y - a.y) * 0.12
	for i in 25:
		var k = i / 24.0
		pts.append(Vector2(lerpf(a.x, b.x, k), lerpf(a.y, b.y, smoothstep(0, 1, k)) + sin(k * PI) * sag))
	draw_polyline(pts, C(Color(0, 0, 0, 0.6)), w + 5, true)
	draw_polyline(pts, C(c), w, true)
	for i in pts.size():
		pts[i].y -= w * 0.22
	draw_polyline(pts, C(Color(1, 1, 1, 0.35)), w * 0.25, true)
func _plug(p: Vector2, c: String, nm: String, lt: String, left: bool) -> void:
	rect(p.x - 30, p.y - 26, 60, 52, "#0a0a10")
	rect(p.x - 26, p.y - 22, 52, 44, "#3a3c46")
	circle(p.x, p.y, 17, c)
	circle(p.x, p.y, 9, "#101014")
	txt(lt, p.x, p.y + 7, 18, "#ffffff", "center")
	if left:
		txt(nm, p.x - 42, p.y + 6, 15, "#e8e4d8", "right")
	else:
		txt(nm, p.x + 42, p.y + 6, 15, "#e8e4d8")

func draw_build(t: float) -> void:
	var B = game.build
	var m: String = B.mode
	if m == "inside":
		draw_texture_rect(_eye_mask(), Rect2(-20 + sin(t * 40) * 16 * B.kick, -14 + sin(t * 31) * 10 * B.kick, HW + 40, HH + 28), false, Color(1, 1, 1, alpha))
		noise(0.07 + 0.25 * B.kick)
	elif m == "dark":
		noise(0.10)
	vignette(0.55 if B.ph == 0 else 0.9)
	if m == "card":
		rect(0, 0, HW, HH, "#000000")
		noise(0.05)
		save_()
		alpha = clampf(B.mt - 0.4, 0, 1)
		vhs_title("COCOA, 1997", HW / 2, 330, 52, "center")
		alpha = clampf(B.mt - 1.4, 0, 1)
		txt("První den, kdy ji D. sestavil, se v ní probudila Ema.", HW / 2, 385, 20, "#dddddd", "center")
		restore_()
		return
	txt("1997 · Dílna herny Voxie's" if B.ph < 2 else "1997 · Uvnitř Cocoy", 24, 36, 16, "#e0b0ff")
	var si: int = B.step_i()
	if si >= 0:
		# postup: pět kroků
		for i in 5:
			var x = 24 + i * 34.0
			rect(x, 48, 28, 8, "#ffe46b" if i < si else ("#d088ff" if i == si else Color(1, 1, 1, 0.18)))
		vhs_title(str(si + 1) + "  " + B.TITLES[m], 24, 94, 30)
		txt(B.goal(), HW / 2, 44, 20, "#ffffff", "center")
	match m:
		"frame", "suit":
			var L: Array = B.left()
			txt("Parts: " + str((6 if m == "frame" else 4) - L.size()) + " / " + str(6 if m == "frame" else 4), HW / 2, 72, 16, "#ffe46b", "center")
			for d in L:
				if d != B.held:
					var p: Vector2 = B.scr(d.slot + Vector3(0, -0.24, 0.3))
					txt(d.name, p.x, p.y + 6, 15, "#ffe9b8", "center")
			if B.held != null:
				var h: Vector2 = B.scr(B._home_c(B.held))
				ring(h.x, h.y, 46 + 5 * sin(t * 6), Color(0.45, 0.95, 1.0, 0.8), 3)
			elif B.hint > 3.0 and L.size():
				# ukázka tahu: šipka od dílu ke stojanu
				var a: Vector2 = B.scr(L[0].slot)
				var b: Vector2 = B.scr(B._home_c(L[0]))
				var k = fmod(t * 0.7, 1.0)
				var q = a.lerp(b, smoothstep(0, 1, k))
				line(a.x, a.y, b.x, b.y, Color(0.45, 0.95, 1.0, 0.25), 3)
				circle(q.x, q.y, 14, Color(0.45, 0.95, 1.0, 0.8 * (1.0 - k)))
		"bolts":
			for i in B.bolts.size():
				var b = B.bolts[i]
				var p: Vector2 = B.scr(b.p)
				if b.ok:
					circle(p.x, p.y, 10, "#50e070")
					continue
				var on: bool = i == B.bolt_i
				ring(p.x, p.y, 30 if not on else 46, "#ff4a3a" if b.bad > 0 else Color(1, 1, 1, 0.45 + 0.25 * sin(t * 5 + i)), 3)
				if on:
					draw_arc(p, 46, -PI / 2 + TAU * 0.68, -PI / 2 + TAU * 0.92, 24, C("#50e070"), 12, true)
					draw_arc(p, 46, -PI / 2, -PI / 2 + TAU * b.v, 40, C("#ffe46b"), 6, true)
					if b.v > 0.66:
						txt("LET GO!", p.x, p.y - 62, 22, "#50e070" if b.v < 0.92 else "#ff4a3a", "center")
				else:
					circle(p.x, p.y, 5, "#ffe46b")
		"wires":
			var b: Rect2 = B.board()
			rect(b.position.x - 6, b.position.y - 6, b.size.x + 12, b.size.y + 12, "#050508")
			rect(b.position.x, b.position.y, b.size.x, b.size.y, Color(0.09, 0.16, 0.13, 0.94))
			for i in 9:
				line(b.position.x + 200 + i * 40, b.position.y + 16, b.position.x + 200 + i * 40, b.end.y - 16, Color(0.4, 0.8, 0.5, 0.07), 2)
			for q in [Vector2(16, 16), Vector2(b.size.x - 16, 16), Vector2(16, b.size.y - 16), Vector2(b.size.x - 16, b.size.y - 16)]:
				circle(b.position.x + q.x, b.position.y + q.y, 8, "#8c9098")
				line(b.position.x + q.x - 5, b.position.y + q.y - 5, b.position.x + q.x + 5, b.position.y + q.y + 5, "#202028", 2)
			for i in 5:
				_plug(B.wire_l(i), B.WC[i], B.WN[i], B.LV[i], true)
				var o := 0
				for j in 5:
					if B.wires[j].b == i:
						o = j
				_plug(B.wire_r(i), B.WC[o], "", B.LV[o], false)
				circle(B.wire_r(i).x + 62, B.wire_r(i).y, 8, "#50e070" if B.wires[o].ok else "#5a1a1a")
			for i in 5:
				if B.wires[i].ok:
					_cable(B.wire_l(i), B.wire_r(B.wires[i].b), B.WC[i])
			if B.wire_i >= 0:
				_cable(B.wire_l(B.wire_i), B.finger, B.WC[B.wire_i])
		"power":
			var c = Vector2(HW - 210, HH / 2 + 20)
			rr(c.x - 160, c.y - 190, 320, 300, 0, Color(0.05, 0.02, 0.08, 0.86), "#d088ff", 2)
			txt("VOLTAGE", c.x, c.y - 158, 18, "#ffe46b", "center")
			draw_arc(c, 110, PI, TAU, 40, C("#2a2430"), 26, true)
			draw_arc(c, 110, PI * 1.55, PI * 1.82, 24, C("#50e070"), 26, true)
			draw_arc(c, 110, PI * 1.93, TAU, 12, C("#ff4a3a"), 26, true)
			var a: float = PI * (1.0 + B.volt)
			line(c.x, c.y, c.x + cos(a) * 118, c.y + sin(a) * 118, "#ffffff", 5)
			circle(c.x, c.y, 11, "#d088ff")
			txt("CHARGE " + str(int(B.charge * 100)) + " %", c.x, c.y + 44, 18, "#ffffff", "center")
			rect(c.x - 130, c.y + 60, 260, 20, "#1a1420")
			rect(c.x - 130, c.y + 60, 260 * B.charge, 20, "#ffe46b")
			rr(c.x - 130, c.y + 126, 260, 84, 0, Color(0.45, 0.1, 0.1, 0.9) if B.pressing else Color(0.2, 0.1, 0.3, 0.8), "#ffffff" if B.pressing else "#d088ff", 3)
			txt("⚡ HOLD", c.x, c.y + 178, 28, "#ffffff", "center")
		"inside":
			if B.mt > 9.0 and B.struggles < 4:
				save_()
				alpha = 0.6 + 0.4 * sin(t * 5)
				txt("TAP TO MOVE", HW / 2, 120, 30, "#ffb0d8", "center")
				restore_()
	subs()
	btn(HW - 170, 20, 150, 40, "SKIP ▶", "bskip", B.skip, true, 14)

# ---------------------------------------------------------------- Extras a Dev
func draw_extras(t: float) -> void:
	var tabs = [["chars", "CHARACTERS"], ["mini", "MINIGAMES"], ["secrets", "SECRETS"], ["tapes", "TAPES"], ["scenes", "SCENES"], ["awards", "AWARDS"], ["art", "DRAWING"]]
	var tb: float = (HW - 194 - 220) / tabs.size()
	if game.ex_page != "chars":
		rect(0, 0, HW, HH, Color(0.03, 0.0, 0.06, 0.93))
	noise(0.04)
	vignette(0.6)
	vhs_title("EXTRAS", 40, 62, 40)
	for i in tabs.size():
		var id: String = tabs[i][0]
		big_btn(220 + i * tb, 26, tb - 8, 44, tabs[i][1], "ext" + id, func():
			game.ex_page = id
			game.audio.sfx("click"), true, 17, true)
		if game.ex_page == id:
			rect(220 + i * tb, 72, tb - 8, 4, R_HOT)
	big_btn(HW - 180, 26, 160, 44, "← MENU", "exb", game.to_menu, true, 17, true)
	match game.ex_page:
		"chars": _ex_chars()
		"awards": game.extra.page_awards(self)
		"art": game.extra.page_art(self)
		"mini": _ex_mini()
		"secrets": _ex_secrets()
		"tapes": _ex_tapes()
		"scenes": _ex_scenes()

func _ex_chars() -> void:
	var E = game.EX[game.ex_i]
	var x = HW - 520
	_panel(x, 110, 490, 480)
	var sz := 36.0
	while tw(E[0], sz) > 440: sz -= 1
	vhs_title(E[0], x + 24, 160, sz)
	txt(E[1], x + 24, 188, 14, "#b8a8cc")
	var ls = wrapt(E[2], 444, 16)
	for i in ls.size():
		txt(ls[i], x + 24, 226 + i * 24, 16, "#f2f2f2")
	for d in [-1, 1]:
		var dd: int = d
		big_btn(x + (24 if d < 0 else 254), 506, 212, 60, "◀" if d < 0 else "▶", "exn" + str(d), func():
			game.ex_i = posmod(game.ex_i + dd, game.EX.size())
			game.audio.sfx("click"), true, 24, true)
	for i in game.EX.size():
		rect(x + 180 + i * 22, 604, 14, 5, R_HOT if i == game.ex_i else "#3c2a55")
	if game.ex_i < 5:
		txt("◀ drag to rotate ▶", 330, 690, 14, "#9a88b0", "center")

func _card(i: int, cols: int, num: String, title: String, sub: String, on: bool, k: String) -> void:
	var x = 60 + (i % cols) * 295
	var y = 130 + int(i / float(cols)) * 230
	_panel(x, y, 275, 205)
	vhs_title(num, x + 24, y + 62, 52, "left", R_HOT if on else "#3c2a55")
	var ls = wrapt(title if on else "LOCKED", 180, 19)
	for q in ls.size():
		txt(ls[q], x + 78, y + 42 + q * 24, 19, "#ffffff" if on else "#6a5a80")
	txt(sub, x + 24, y + 108, 13, "#b8a8cc")
	big_btn(x + 24, y + 130, 227, 50, "▶ PLAY", "exm" + k, func(): play_scene(k), on, 18, true)

func _ex_mini() -> void:
	var un: int = 8 if game.st_get("v4_end", false) else game.st_get("v4_night", 1)
	var L = [["THE SHOW", "show"], ["HIDE AND SEEK", "hide"], ["THE PIPES", "tubes"], ["DRAWING", "rewind"], ["OUT OF ORDER", "shutdown"], ["THE CAR", "car"], ["THE BALL PIT", "pit"], ["TEN CANDLES", "tenth"]]
	for i in 8:
		var n = mini(i + 1, 7)
		var on = un > n or i == 0
		_card(i, 4, str(i + 1), L[i][0], "After night " + str(n) if on else "Survive night " + str(n), on, L[i][1])

func _ex_scenes() -> void:
	var un: int = 8 if game.st_get("v4_end", false) else game.st_get("v4_night", 1)
	_card(0, 3, "4", "HOLLOW BUNNY", "Before night 4", un >= 4, "d4")
	_card(1, 3, "7", "YOUR FAULT", "Before night 7", un >= 7, "d7")
	_card(2, 3, "C", "D. BUILDS COCOA", "After night 7", un >= 8, "build")

## tajné minihry a roztržená fotka
func _ex_secrets() -> void:
	var P: Array = game.st_get("v4_pieces", [])
	var tape: bool = game.st_get("v4_tape", false)
	vhs_title("TORN PHOTO   " + str(P.size()) + " / 5", 60, 150, 28)
	txt("Something in Ema's room wants to be touched. Three times.", 60, 182, 16, "#d8cce6")
	var Z = [["Nine candles", "birthday"], ["The dollhouse", "dollhouse"], ["Plush Cocoa", "plush"], ["The partner", "partner"], ["The key", "key"]]
	var w = (HW - 120 - 4 * 16) / 5.0
	for i in 5:
		var k: String = Z[i][1]
		var on = P.has(float(i)) or P.has(i)
		var x = 60 + i * (w + 16)
		rect(x, 210, w, 190, "#f4efe2" if on else Color(0.07, 0.03, 0.12, 0.9))
		draw_rect(Rect2(x, 210, w, 190), C(R_MAIN if on else R_DARK), false, 2)
		if on:
			var tx: Texture2D = game.mini.T("i_plush") if i == 1 else game.mini.still(["ema", "", "father", "d", "hollow"][i])
			var r = minf((w - 24) / tx.get_width(), 170.0 / tx.get_height())
			draw_texture_rect(tx, Rect2(x + w / 2 - tx.get_width() * r / 2, 220, tx.get_width() * r, tx.get_height() * r), false)
		else:
			txt("?", x + w / 2, 330, 64, "#3c2a55", "center")
		big_btn(x, 412, w, 50, Z[i][0] if on else "???", "se" + str(i), func(): game.start_mini(k, true), on, 16, true)
	vhs_line(60, 496, HW - 120)
	var gd = tape and P.size() >= 5
	big_btn(60, 530, 420, 60, "SIDE B" if tape else "🔒 CUSTOM NIGHT 20 / 20 / 20", "tp", func(): game.start_mini("tape", true), tape, 20, true)
	big_btn(HW - 580, 530, 520, 60, "★ GOOD NIGHT, EMA" if gd else "🔒 5 PIECES + STICKY TAPE", "gd", func(): game.start_mini("goodnight", true), gd, 20, true, R_HOT)

func play_scene(k: String) -> void:
	if k == "d4":
		game.start_d4(true)
	elif k == "d7":
		game.start_d7(true)
	elif k == "build":
		game.start_build(true)
	else:
		game.start_mini(k, true)

func nname() -> String:
	return "Custom Night" if game.G.custom else "Night " + str(game.G.night)
func draw_custom(t: float) -> void:
	game.CN.draw(self, game, t, {"CU": game.CUSTOM, "on": "#b45cff", "star": "v4_cn_stars", "presets": game.CN_PRESETS, "start": game.start_custom, "back": game.to_menu,
		"save": func(): game.st_set("v4_custom", game.CUSTOM),
		"chars": [["vox", "NIGHTMARE VOXIE", "res://ui/cn_vox.png", ""], ["bun", "NIGHTMARE HOLLOW BUNNY", "res://ui/cn_bun.png", ""], ["dn", "DARK NIGHTTIME", "res://ui/cn_dn.png", ""]],
		"tog": [["WEAK FLASHLIGHT", "weakBat"], ["HEAVY STORM", "storm"], ["NO LULLABY", "noLull"]]})

## DEV: stejné rozložení jako v prvním díle
var dev_msg := ""
var dev_msgT := 0.0
func _dev_ok(s: String) -> void:
	dev_msg = s
	dev_msgT = 2.0
	game.audio.sfx("click")
func _dev_tog(x: float, y: float, w: float, label: String, key: String) -> void:
	var on: bool = game.DEV[key]
	big_btn(x, y, w, 46, label + ": " + ("ON" if on else "OFF"), "d" + key, func():
		game.DEV[key] = not game.DEV[key]
		_dev_ok(label + (" ON" if game.DEV[key] else " OFF")), true, 17, true, "#ffe46b" if on else "")
func _dev_row(y: float, head: String, L: Array, cols: int) -> void:
	txt(head, HW / 2 - 560, y, 16, R_SOFT)
	var w = (1120.0 - (cols - 1) * 10) / cols
	for i in L.size():
		big_btn(HW / 2 - 560 + (i % cols) * (w + 10), y + 10 + (i / cols) * 52, w, 44, L[i][0], "dr" + str(int(y)) + "_" + str(i), L[i][1], true, 15, true)
func draw_devmenu(t: float) -> void:
	rect(0, 0, HW, HH, Color(0.03, 0.0, 0.06, 0.94))
	noise(0.05)
	vignette(0.6)
	var x = HW / 2 - 560
	vhs_title("DEV TOOLS", x, 66, 42)
	vhs_line(x, 80, 1120)
	_dev_tog(x, 98, 272, "IN-GAME PANEL", "on")
	_dev_tog(x + 282, 98, 273, "GOD MODE", "god")
	_dev_tog(x + 565, 98, 273, "FREEZE ENEMIES", "freeze")
	big_btn(x + 848, 98, 272, 46, "UNLOCK ALL", "dunl", func():
		game.st_set("v4_night", 7)
		game.st_set("v4_end", true)
		_dev_ok("everything unlocked"), true, 17, true)
	var N := []
	for n in range(1, 8):
		N.append(["NIGHT " + str(n), func():
			game.DEV.on = true
			game.start_night(n)])
	N.append(["CUSTOM", func():
		game.S = "custom"
		game.scene_t = 0.0])
	_dev_row(176, "START A NIGHT", N, 8)
	var M := []
	for q in [["THE SHOW", "show"], ["HIDE AND SEEK", "hide"], ["THE PIPES", "tubes"], ["DRAWING", "rewind"], ["OUT OF ORDER", "shutdown"], ["THE CAR", "car"], ["THE BALL PIT", "pit"], ["TEN CANDLES", "tenth"], ["NINE CANDLES", "birthday"], ["DOLLHOUSE", "dollhouse"], ["PLUSH COCOA", "plush"], ["THE PARTNER", "partner"], ["THE KEY", "key"], ["SIDE B", "tape"], ["GOOD NIGHT, EMA", "goodnight"]]:
		M.append([q[0], func(): play_scene(q[1])])
	_dev_row(262, "MINIGAMES AND SECRETS", M, 5)
	_dev_row(454, "SCENES AND ENDINGS", [["HOLLOW BUNNY", func(): play_scene("d4")], ["YOUR FAULT", func(): play_scene("d7")], ["D. BUILDS COCOA", func(): play_scene("build")], ["ENDING", func():
		game.new_night(7)
		game.S = "end"
		game.scene_t = 0.0], ["FIND ALL PIECES", game.extra.dev_all], ["RESET PROGRESS", func():
		for k in ["v4_night", "v4_end", "v4_pieces", "v4_tape", "v4_good", "v4_cn_best", "v4_cn_stars", "v4_custom"]:
			game.store.erase(k)
		game.st_set("v4_night", 1)
		_dev_ok("progress reset")]], 5)
	txt("In the game: tap the DEV button in the top right corner.", x, 560, 16, "#cccccc")
	if dev_msgT > 0:
		dev_msgT -= game.get_process_delta_time()
		txt("✓ " + dev_msg, HW / 2, 600, 20, R_HOT, "center")
	big_btn(x, 640, 220, 50, "← MENU", "back", game.to_menu, true, 18)

func draw_dev_panel() -> void:
	var D = game.DEV
	var G = game.G
	if not (D.on or D.god or D.freeze):
		return
	big_btn(HW - 104, 100, 80, 38, "DEV", "dpan", func(): D.panel = not D.panel, true, 16, true, "#ffe46b" if D.panel else "")
	if not D.panel:
		return
	var x = HW - 284
	rect(x - 10, 148, 280, 330, Color(0.03, 0.0, 0.06, 0.9))
	draw_rect(Rect2(x - 10, 148, 280, 330), C(R_SOFT), false, 2.0)
	_dev_tog(x, 158, 260, "GOD MODE", "god")
	_dev_tog(x, 210, 260, "FREEZE ENEMIES", "freeze")
	var L = [["+1 HOUR", func(): G.t = minf(G.t + game.HOUR, game.HOUR * 6 - 0.5)], ["6:00 AM", func(): G.t = game.HOUR * 6], ["FULL BATTERY", func():
		G.bat = 100.0
		G.batLock = false], ["JUMPSCARE", func():
		var g = D.god
		D.god = false
		game.jumpscare("bun")
		D.god = g]]
	for i in 4:
		big_btn(x, 262 + i * 52, 260, 46, L[i][0], "dp" + str(i), L[i][1], true, 17, true)

# ---------------------------------------------------------------- vstup
func has_touch() -> bool:
	return DisplayServer.is_touchscreen_available()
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
			up_p = p
			_up(e.index)
	elif e is InputEventScreenDrag:
		_move(e.index, e.position / HK)
	elif e is InputEventMouseMotion:
		var b = _hit(e.position / HK)
		hover_btn = b.id if b else null
	elif e is InputEventKey:
		_key(e)
var up_p := Vector2.ZERO
var last_sl := ""
func _down(id: int, p: Vector2) -> void:
	if game.S == "menu":
		game.audio.start_menu_song()
	var b = _hit(p)
	if (game.S == "mini" or game.S == "build") and b and (b.id == "ml" or b.id == "mr"):
		if game.S == "mini":
			game.mini.hold = -1 if b.id == "ml" else 1
		else:
			game.build.hold = -1 if b.id == "ml" else 1
		light_id = id
		return
	if game.S == "build" and b == null:
		game.build.press(p)
		light_id = id
		return
	if b and b.id == "light":
		game.G.light = true
		light_id = id
		game.audio.sfx("click", 0.4)
		return
	if b:
		b.cb.call()
		return
	if game.S == "intro" and game.scene_t > 1.0:
		game.scene_t = maxf(game.scene_t, 6.0)
		return
	if game.S == "play" or game.S == "extras":
		drag = {"id": id, "x": p.x, "y": p.y, "p": p}
func _move(id: int, p: Vector2) -> void:
	if game.S == "build":
		if id == light_id:
			game.build.move(p)
		return
	if game.S == "settings":
		var b = _hit(p)
		if b and str(b.id).begins_with("sl_") and b.id != last_sl:
			last_sl = b.id
			b.cb.call()
		return
	if game.S == "extras" and drag and drag.id == id:
		game.ex_rot += (p.x - drag.x) * 0.01
		drag.x = p.x
		return
	if drag and drag.id == id and game.S == "play":
		var dx = p.x - drag.x
		if absf(dx) > 110:
			if not game.G.hiding:
				game.turn(-1 if dx > 0 else 1)
			drag.x = p.x
		if game.G.hiding:
			return
		var dy = p.y - drag.y
		if absf(dy) > 110:
			game.set_look_down(dy < 0)
			drag.y = p.y
func _up(id: int) -> void:
	if drag and drag.id == id:
		if game.S == "play" and up_p.distance_to(drag.p) < 24:
			game.tap_room(up_p * HK)
		drag = null
	if light_id == id:
		if game.S == "build" and game.build.pressing:
			game.build.release(up_p)
		game.mini.hold = 0
		game.build.hold = 0
		if game.G:
			game.G.light = false
		light_id = -1
func _key(e: InputEventKey) -> void:
	var k = OS.get_keycode_string(e.keycode).to_lower()
	match e.keycode:
		KEY_LEFT: k = "a"
		KEY_RIGHT: k = "d"
		KEY_SPACE: k = "f"
		KEY_DOWN: k = "s"
		KEY_UP: k = "w"
	if game.S == "mini" or game.S == "build":
		if e.pressed and not e.echo and (k == "e" or k == "f"):
			if game.S == "mini":
				game.mini.act()
			else:
				game.build.act()
		game.keys[k] = e.pressed
		return
	if game.S != "play":
		return
	if k == "f":
		game.G.light = e.pressed
		return
	if not e.pressed or e.echo:
		return
	if k == "s":
		game.set_look_down(true)
	elif k == "w":
		game.set_look_down(false)
	elif k == "e":
		game.set_hide(not game.G.hiding)
	elif k == "a":
		game.turn(-1)
	elif k == "d":
		game.turn(1)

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
		txt(c.role, x + 24, 446, rs, "#b8a8cc")
		big_btn(x + 24, 474, cw, 60, "▶ PLAY", "tp" + k, func(): game.play_tape(k), true, 20, true)
		i += 1
	txt("Recorded in one take. Do not adjust your set.", HW / 2, 612, 16, "#b8a8cc", "center")
