extends Control
## HUD NaV3 – Frights & Hides (Godot): stejný kreslicí systém jako NaV2, Windows XP místo Win98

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
	s = game.extra.cs(s)
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	s = game.extra.cs(s)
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
	s = game.extra.cs(s)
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
#  NaV3: obrazovky, Windows XP a ovládání
# ====================================================================
var joy = null
var drag = null
var touches = {}
var flash_id = -1

func btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 20.0, col := "#5dff8a") -> void:
	big_btn(x, y, w, h, label, id, cb, on, size, true, "" if col == "#5dff8a" else col)

# ---------------------------------------------------------------- VHS styl jako v ostatních dílech, tady zeleno-žlutý
const R_MAIN := "#4be05a"
const R_DARK := "#0e4a1c"
const R_HOT := "#ffd23c"
const R_SOFT := "#b8ffc0"
func big_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, enabled := true, size := 22.0, center := false, col := "") -> void:
	var hov = hover_btn == id and enabled
	rect(x, y, w, h, Color(0.04, 0.24, 0.08, 0.82) if hov else Color(0.01, 0.10, 0.03, 0.62))
	var bc: Color = Color(R_HOT) if hov else (Color(0.80, 0.92, 0.82, 0.9) if enabled else Color(0.24, 0.34, 0.26, 0.8))
	if enabled and not hov and col != "":
		bc = Color(col)
	draw_rect(Rect2(x, y, w, h), C(bc), false, 2.0)
	if hov:
		rect(x - 6, y, 6, h, "#ffffff")
	while size > 9 and tw(label, size) > w - (14 if center else 24):
		size -= 1
	var tc = (R_HOT if hov or col == "#ffe46b" else "#f2f2f2") if enabled else "#4c6050"
	if center or w < 120:
		txt(label, x + w / 2, y + h / 2 + size * 0.36, size, tc, "center")
	else:
		txt(label, x + 24, y + h / 2 + size * 0.36, size, tc)
	if enabled:
		add_btn(x, y, w, h, id, cb)
func vhs_title(s: String, x: float, y: float, size: float, align := "left", col = R_HOT) -> void:
	var a0 = alpha
	alpha *= 0.9
	txt(s, x + 4, y + 3, size, "#0c7a2a", align)
	alpha = a0
	txt(s, x, y, size, col, align)
	alpha *= 0.25
	txt(s, x - 1, y - 1, size, "#ffffff", align)
	alpha = a0
func vhs_text(s: String, x: float, y: float, size: float, align := "left") -> void:
	var a0 = alpha
	alpha *= 0.75
	txt(s, x + 2, y, size, R_MAIN, align)
	txt(s, x - 2, y, size, "#6a2a00", align)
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
	rect(x, y, w, h, Color(0.0, 0.05, 0.015, 0.84))
	draw_rect(Rect2(x, y, w, h), C(R_DARK), false, 2)
	rect(x, y, 5, h, R_MAIN)
func _chk(x: float, y: float, on: bool, label: String, id: String, cb: Callable, size := 20.0) -> void:
	rect(x, y, 26, 26, Color(0.85, 0.85, 0.85, 0.9) if hover_btn == id else Color(0.6, 0.6, 0.6, 0.8))
	if on:
		txt("✓", x + 13, y + 22, 24, "#021405", "center")
	vhs_text(label, x + 36, y + 22, size)
	add_btn(x, y - 4, 36 + label.length() * size * 0.62, 34, id, cb)

func _slider(x: float, y: float, w: float, label: String, k: String, d: float, lo := 0.0, hi := 1.0) -> void:
	var g = game
	var v: float = g.st_get(k, d)
	txt(label, x, y + 15, 15, "#f2f2f2")
	var sx := x + 200.0
	rect(sx, y + 2, w, 16, Color(0.3, 0.3, 0.32, 0.9))
	var f := (v - lo) / (hi - lo)
	rect(sx, y + 2, w * f, 16, Color(0.29, 0.88, 0.35, 0.4))
	rect(sx + w * f - 14, y - 2, 28, 24, "#fff3c4")
	txt(str(int(round(v * 100))) + "%", sx + w + 22, y + 16, 14, "#cccccc")
	for i in 11:
		var vv := lo + (hi - lo) * i / 10.0
		add_btn(sx + w * (i - 0.5) / 10.0, y - 6, w / 10.0, 32, "sl_" + k + str(i), func():
			g.st_set(k, vv)
			g.audio.sfx("click")
			g.apply_settings())

func wrap_txt(s: String, x: float, y: float, max_w: float, size: float, col, lh := 1.4) -> float:
	var ls = wrapt(s, max_w, size)
	for i in ls.size():
		txt(ls[i], x, y + i * size * lh, size, col)
	return y + ls.size() * size * lh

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
	var hw0: float = HW
	if HW < 1240.0 and g.S in ["custom", "settings", "extras", "dead"]:
		if g.S in ["settings", "dead"]:
			rect(0, 0, HW, HH, "#010a03")
		var k: float = HW / 1240.0
		translate(0, HH * (1.0 - k) / 2)
		scale_(k, k)
		HW = 1240.0
	match g.S:
		"loading": rect(0, 0, HW, HH, "#000000")
		"menu": draw_menu(t)
		"settings": draw_settings(t)
		"tour": draw_tour(t)
		"tape":
			if game.tape: game.tape.draw(self)
		"extras": draw_extras(t)
		"memory": draw_memory(t)
		"firemem": draw_firemem(t)
		"custom": draw_custom(t)
		"end7": draw_end7(t)
		"devmenu": draw_devmenu(t)
		"arrive": draw_arrive(t)
		"intro": draw_intro()
		"play": draw_play(t)
		"scare": draw_scare(t)
		"collapse": draw_collapse(t)
		"dead", "win", "fired": draw_end(g.S)
	HW = hw0
	game.extra.draw_toast(self)
	if g.st_get("show_fps", false):
		txt(str(int(Engine.get_frames_per_second())) + " FPS", 10, HH - 8, 14, R_HOT)

# ---------------------------------------------------------------- menu
## nové 3D logo (loga/): na střed mezi x a x+w, jemně dýchá a občas mu blikne neon
var logo3d: Texture2D
func draw_title(x: float, y: float, w: float) -> void:
	if logo3d == null: logo3d = load("res://loading/logo3.png")
	var h: float = w * logo3d.get_height() / logo3d.get_width()
	draw_texture_rect(logo3d, Rect2(x, y, w, h), false, Color(1, 1, 1, alpha * (0.6 if randf() < 0.012 else 1.0)))

func draw_menu(t: float) -> void:
	for i in 40:
		rect(i * 16, 0, 16, HH, Color(0.0, 0.03, 0.01, 0.88 * (1.0 - i / 40.0)))
	noise(0.05 + (0.18 if randf() < 0.04 else 0.0))
	vignette(0.7)
	draw_title(56, 6, 428)
	var un: int = game.st_get("v3_night", 1)
	game.menu_night = mini(game.menu_night, un)
	var y = 232.0
	big_btn(60, y, 420, 46, "NEW GAME", "new", func(): game.start_night(1))
	big_btn(60, y + 54, 420, 46, "CONTINUE  ·  NIGHT " + str(un), "cont", func(): game.start_night(un), un > 1)
	for i in range(1, 8):
		var n = i
		big_btn(60 + (i - 1) * 61.3, y + 108, 52, 42, str(i) if i <= un else "🔒", "n" + str(i), func(): game.start_night(n), i <= un)
	var done: bool = game.st_get("v3_end", false)
	big_btn(60, y + 158, 420, 46, "CUSTOM NIGHT" if done else "🔒 CUSTOM NIGHT  ·  BEAT NIGHT 7", "cn", game.start_custom, done, 22 if done else 18)
	big_btn(60, y + 212, 420, 46, "EXTRAS", "ex", game.start_extras)
	var go = func(q: String):
		game.S = q
		game.scene_t = 0.0
		game.audio.sfx("click")
	big_btn(60, y + 266, 420, 44, "SETTINGS", "settings", func(): go.call("settings"), true, 20)
	big_btn(60, y + 318, 200, 42, "DEV", "dev", func(): go.call("devmenu"), true, 18)
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		big_btn(280, y + 318, 200, 42, "QUIT", "quit", func(): get_tree().quit(), true, 18)
	txt("★ Frights & Hides burned to the ground." if done else "★ Nights unlocked: " + str(un) + " / 7", 64, 632, 17, R_HOT)
	vhs_osd(game.scene_t)
	txt("Ver. 3.5.1", HW - 30, 700, 22, "#ffffff", "right")

func draw_settings(t: float) -> void:
	var g = game
	rect(0, 0, HW, HH, Color(0, 0, 0, 0.88))
	var flip = func(k: String, d):
		g.st_set(k, not g.st_get(k, d))
		g.apply_settings()
		g.audio.sfx("click")
	var note := R_SOFT
	# ---- GRAFIKA ----
	vhs_title("GRAPHICS SETTINGS", 30, 52, 30, "left", R_MAIN)
	txt("OVERALL GRAPHICS QUALITY:", 30, 82, 14, "#f2f2f2")
	var q: int = g.st_get("gfx_q", 2)
	var qn = ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	for i in 4:
		var ii := i
		_chk(30 + i * 140, 94, q == i, qn[i], "gq" + str(i), func():
			g.st_set("gfx_q", ii)
			g.apply_settings()
			g.audio.sfx("click"))
	txt("< Changes 3D render resolution.", 575, 104, 12, note)
	txt("Lower = smoother on older phones.", 575, 120, 12, note)
	txt("VHS SCREEN EFFECT:", 30, 152, 14, "#f2f2f2")
	_chk(30, 162, g.st_get("vhs_on", true), "ON", "vhs", func(): flip.call("vhs_on", true))
	txt("< Tape noise, color bleeding and tracking. Only a small performance cost.", 120, 180, 12, note)
	_slider(30, 200, 300, "VHS INTENSITY", "vhs_amt", 1.0, 0.0, 2.0)
	txt("SECURITY CAMERA SCREEN VFX:", 30, 244, 14, "#f2f2f2")
	_chk(30, 254, g.st_get("cam_vfx", true), "ON", "camvfx", func(): flip.call("cam_vfx", true))
	txt("< Static and interference on the cameras. NOT RECOMMENDED TO TURN OFF FOR FIRST PLAY-THROUGHS!", 120, 272, 12, note)
	_slider(30, 292, 300, "NAUSEA EFFECTS", "sick", 1.0)
	txt("< Lower if you feel unwell.", 612, 308, 12, note)
	txt("SHOW FPS:", 30, 336, 14, "#f2f2f2")
	_chk(30, 346, g.st_get("show_fps", false), "ON", "fps", func(): flip.call("show_fps", false))
	# ---- ZVUK ----
	txt("CZECH SUBTITLES:", 330, 336, 14, "#f2f2f2")
	_chk(330, 346, g.extra.cs_on, "ON", "cssub", g.extra.flip_cs)
	vhs_title("AUDIO SETTINGS", 30, 414, 30, "left", R_MAIN)
	var vols = [["MASTER VOLUME", "vol_master"], ["SFX VOLUME", "vol_sfx"], ["AMBIENCE VOLUME", "vol_amb"], ["JUMPSCARE VOLUME", "vol_scare"], ["VOICES VOLUME", "vol_voice"], ["MUSIC VOLUME", "vol_music"]]
	for i in vols.size():
		_slider(30, 436 + i * 36, 420, vols[i][0], vols[i][1], 1.0)
	# ---- OVLÁDÁNÍ ----
	var cx: float = HW - 460.0
	vhs_title("CONTROLS", cx, 52, 30, "left", R_MAIN)
	_slider(cx, 74, 170, "LOOK SENSITIVITY", "look_sens", 1.0, 0.2, 2.0)
	var ctl = ["Drag on the screen = look around", "Left joystick = walk (after GET UP)", "CLOSE / LIGHT on both sides = door and vent", "COMPUTER = cameras, report, mail", "PILLS and COFFEE bring sanity back"]
	for i in ctl.size():
		txt(ctl[i], cx, 128 + i * 22, 14, "#d0d0d0")
	# ---- ULOŽENÁ HRA ----
	vhs_title("SAVE DATA", cx, 268, 30, "left", R_MAIN)
	var armed: bool = reset_armed > 0 and g.scene_t - reset_armed < 4.0
	txt("CLICK AGAIN TO CONFIRM" if armed else "Reset ALL Save Data", cx, 304, 18, "#ff3b3b" if armed else "#ffe46b")
	add_btn(cx, 280, 320, 34, "resetsave", func():
		if armed:
			g.reset_progress()
			reset_armed = 0.0
		else:
			reset_armed = maxf(0.001, g.scene_t)
		g.audio.sfx("click"))
	txt("THIS IS NOT REVERSIBLE!!", cx, 330, 14, note)
	txt("All nights will re-lock as if you haven't", cx, 350, 14, note)
	txt("played the game before, even the Extras.", cx, 370, 14, note)
	big_btn(cx, 410, 300, 44, "RESET SETTINGS", "reset", func():
		g.reset_settings()
		g.audio.sfx("click"), true, 18)
	txt("7 Nights at Voxie's #3 · Fun Factory Interactive", cx, 500, 13, "#9a9a9a")
	txt("Cocoa & Squirm © BlushCrunch Studio (fan game)", cx, 520, 13, "#9a9a9a")
	big_btn(HW / 2 - 110, 672, 220, 42, "CLOSE", "back", game.to_menu, true, 26, true)
var reset_armed := 0.0

# ---------------------------------------------------------------- titulky
func subs() -> void:
	var l = game.line
	if l == null:
		return
	var who = {"V": ["Mr. Vojtech", "#9fd0ff"], "E": ["Ema", "#ffb8e6"], "S": ["???", "#ffffff"], "P": ["You", "#cfe0d2"], "O": ["Mr. Kroupa", "#ffb060"], "H": ["Hollow Hare", "#7dff8a"], "G": ["D.", "#ff9a60"], "T": ["Tomas", "#7fc0ff"], "C": ["Ema", "#ffb8e6"], "X": ["", "#ffffff"]}[l.who]
	var ls = wrapt(EN.t(l.t), 760, 21)
	var h = 30 + ls.size() * 28
	var base = HH - (175 if game.S == "play" and not game.G.mon else 40)
	rr(HW / 2 - 400, base - h, 800, h, 10, Color(0.0, 0.05, 0.015, 0.8), Color(0.3, 0.88, 0.36, 0.8), 2)
	rect(HW / 2 - 400, base - h, 5, h, R_HOT)
	if who[0] != "":
		txt(who[0], HW / 2 - 384, base - h + 20, 14, who[1])
	for i in ls.size():
		var off = Vector2(randf_range(-2, 2), randf_range(-2, 2)) if l.who == "H" else Vector2.ZERO
		txt(ls[i], HW / 2 + off.x, base - h + 46 + i * 28 + off.y, 21, "#ffffff" if l.who != "H" else "#b8ffc0", "center")

func draw_tour(t: float) -> void:
	vignette(0.75)
	var st = game.L.tour[game.tour_i]
	var names = {"LOBBY": "ENTRANCE", "ARC": "ARCADE", "HALL": "MAIN HALL", "COC": "THE HEADS", "PIZ": "PIZZERIA", "ARCH": "ARCHIVE", "BACK": "BACKSTAGE", "OFF": "YOUR OFFICE"}
	txt("NIGHT 1 · THE TOUR", 24, 40, 16, R_SOFT)
	vhs_title(names[st.at], 24, 76, 34)
	if game.G.tour_cut < 0.6:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - game.G.tour_cut / 0.6))
	subs()
	btn(HW - 220, 24, 196, 44, "NEXT ▶", "tskip", func(): game._tour_next(), true, 16)

func draw_arrive(t: float) -> void:
	var st: float = game.scene_t
	vignette(0.8)
	rect(0, 0, HW, HH, Color(0.05, 0.3, 0.1, 0.05))
	if st < 1.5:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - st / 1.5))
	if st > 0.8 and st < 5.5:
		save_()
		alpha = clampf(minf(st - 0.8, 5.5 - st), 0, 1)
		vhs_title("OCTOBER 2024", 40, 72, 34)
		txt("Frights & Hides, parking lot. 11:48 PM", 40, 100, 18, "#cccccc")
		restore_()
	if st > 13.0:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf(st - 13.0, 0, 1)))
	subs()
	btn(HW - 220, 24, 196, 44, "SKIP ▶", "askip", func(): game.scene_t = maxf(game.scene_t, 13.9), true, 16)

## vzpomínka: hráč vypráví, co se stalo
func draw_memory(t: float) -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, Color(0.12, 0.2, 0.1, 0.22))
	vignette(1.0)
	noise(0.08)
	rect(0, 0, HW, 70, "#000000")
	rect(0, HH - 70, HW, 70, "#000000")
	if st < 1.2:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - st / 1.2))
	txt("MEMORY · BEFORE NIGHT " + str(game.G.night), 30, 46, 18, "#9fffb0")
	subs()
	btn(HW - 220, 14, 196, 44, "SKIP ▶", "mskip", func():
		game.Q.clear()
		game.line = null
		game.scene_t = 31.0, true, 16)

func draw_firemem(t: float) -> void:
	var st: float = game.scene_t
	if st <= 0.05:
		rect(0, 0, HW, HH, "#000000")
		return
	if game.mem_n != 1:
		draw_scene(st)
		return
	vignette(0.7)
	if st < 6.5:
		rect(0, 0, HW, HH, Color(0.1, 0.35, 0.2, 0.10))
		noise(0.10)
		scanlines()
		txt("CAM 7 · CORRIDOR", 40, 110, 24, "#ffffff")
		txt("07-15-2023   06:01:%02d AM" % (12 + int(st)), 40, 138, 18, "#ffffff")
		if fmod(st, 1.0) < 0.6:
			circle(HW - 130, 102, 8, "#ff2020")
		txt("REC", HW - 112, 110, 22, "#ffffff")
	else:
		noise(0.035)
	rect(0, 0, HW, 62, "#000000")
	rect(0, HH - 62, HW, 62, "#000000")
	var a = 1.0 - clampf(st / 1.0, 0, 1)
	for f in [6.5, 13.5, 23.0, 29.0, 33.0]:
		a = maxf(a, 1.0 - absf(st - f) / 0.22)
	a = maxf(a, clampf((st - 36.6) / 1.2, 0, 1))
	rect(0, 0, HW, HH, Color(0, 0, 0, clampf(a, 0, 1)))
	subs()
	btn(HW - 220, 10, 196, 42, "SKIP ▶", "fmskip", game.skip_scene, true, 16)
## vzpomínky před 3. a 4. nocí
func draw_scene(st: float) -> void:
	var F = game.fire_mem
	if F == null:
		rect(0, 0, HW, HH, "#000000")
		return
	vignette(0.7)
	noise(0.035)
	rect(0, 0, HW, 62, "#000000")
	rect(0, HH - 62, HW, 62, "#000000")
	var a = 1.0 - clampf(st, 0, 1)
	for f in F.get("hud_cuts") if F.get("hud_cuts") else (F.get("cuts") if F.get("cuts") else []):
		a = maxf(a, 1.0 - absf(st - f) / 0.2)
	rect(0, 0, HW, HH, Color(0, 0, 0, clampf(a, 0, 1)))
	if F.get("card_txt"):
		rect(0, 0, HW, HH, "#000000")
		var y = HH / 2 - 30.0
		for l in game.extra.cs(F.card_txt).split("\n"):
			txt(l, HW / 2, y, 28, "#d8e8d8", "center")
			y += 44
	subs()
	btn(HW - 220, 10, 196, 42, "SKIP ▶", "fmskip", game.skip_scene, true, 16)

func draw_intro() -> void:
	var G = game.G
	var st: float = game.scene_t
	rect(0, 0, HW, HH, "#000000")
	save_()
	alpha = clampf(minf(st, 3.2 - st) * 1.5, 0, 1)
	var T = {6: ["The museum comes tomorrow.", "Check every exhibit."], 7: ["The last night.", "There is a gas can in the storage."], 8: ["Custom Night", "Hollow Hare %d · Shadow Voxie %d · Shadow D. %d · Broken Voxie %d" % [game.CUST.hare, game.CUST.sv, game.CUST.sd, game.CUST.vx]], 1: ["Frights & Hides.", "A horror house built from what survived the fire."], 2: ["In the morning the rabbit stood somewhere else.", "Mr. Kroupa says it is a special effect."], 3: ["Something is clicking backstage.", "The museum wants to buy the rabbit."], 4: ["A temp fainted by the backstage.", "He heard the rabbit talk."], 5: ["The rabbit's head has moved again.", "Somebody is inside the suit. You know who."]}[G.night]
	vhs_title(T[0], HW / 2, 310, 32, "center")
	txt(T[1], HW / 2, 356, 20, "#cccccc", "center")
	alpha = clampf(minf(st - 3.2, 6.4 - st) * 1.5, 0, 1)
	vhs_text("12:00 AM", HW / 2, 330, 90, "center")
	txt("Custom Night" if G.night == 8 else "Night " + str(G.night), HW / 2, 400, 40, "#7dff8a", "center")
	restore_()
	noise(0.06)
	if st > 6.4:
		game.begin_play()

# ---------------------------------------------------------------- v kanceláři
func clock_s() -> String:
	var h: int = game.hour()
	if game.hal.clock != "":
		return game.hal.clock
	return ("12" if h == 0 else str(h)) + ":00 AM"

func sanity_bar(x: float, y: float) -> void:
	var G = game.G
	var s: float = G.san
	var wob = sin(game.t_now * 7) * (100 - s) * 0.03
	rr(x, y + wob, 230, 26, 6, "#111111")
	var col = "#5dff8a" if s > 60 else ("#ffd040" if s > 30 else "#ff4040")
	rect(x + 3, y + 3 + wob, 224 * s / 100.0, 20, col)
	txt("🧠 SANITY " + str(ceili(s)) + " %", x + 240, y + 19 + wob, 16, col)
	if G.heat > 0.05:
		txt("🌡 Heat " + str(int(G.heat * 100)) + " %", x, y + 50, 15, "#ffb060")

func draw_play(t: float) -> void:
	var G = game.G
	var s: float = G.nausea
	rect(0, 0, HW, HH, Color(0.1, 0.45, 0.15, 0.05))
	vignette(0.6 + s * 0.4)
	if G.monA > 0:
		save_()
		alpha = G.monA
		draw_xp(t)
		restore_()
	if G.roam:
		draw_roam(t)
	elif G.kroupa:
		draw_visit()
	elif G.monA < 0.5:
		txt(clock_s(), HW - 24, 54, 42, "#ffffff", "right")
		txt("Night " + str(G.night) if G.night < 8 else "Custom Night", HW - 24, 82, 20, "#7dff8a", "right")
		sanity_bar(24, 24)
		power_bar(24, 66)
		if G.night < 7:
			txt("📄 Report: " + str(int(100.0 * G.typed / game.REPORTS[G.night].length())) + " %", 24, 124, 16, "#ffffff" if not game.report_done() else "#5dff8a")
		var tl = game.sys.task_label()
		if tl != "":
			txt(tl + ("  ✔" if game.sys.task_done() and G.task.kind != "fire" else ""), 24, 150, 16, "#ffe46b" if not game.sys.task_done() else "#5dff8a")
		if G.vox.beat:
			txt("⚠ Banging from the main hall! VOXIE " + str(ceili(G.vox.hp)) + " %", HW / 2, 140, 20, "#ff5050" if sin(t * 8) > 0 else "#ffb0b0", "center")
		if G.blackout:
			txt("⚡ POWER OUTAGE", HW / 2, 200, 30, "#ff4040", "center")
		btn(HW - 210, 100, 126, 40, "🚶 GET UP", "stand", game.sys.stand_up, not G.kroupa and not G.blackout, 15, "#9fd0ff")
		# ovládání dveří a šachty
		var by = HH - 92
		btn(24, by, 150, 64, ("🚪 OPEN" if G.door else "🚪 CLOSE"), "door", func():
			G.door = not G.door
			game.audio.sfx("clunk", 0.8, -0.8), true, 17, "#ff6060" if G.door else "#5dff8a")
		btn(182, by, 80, 64, "💡", "dl", func():
			G.dl = not G.dl
			if G.dl:
				G.lookT = game.LOOK_DOOR
				game.blink("DOOR")
			game.audio.sfx("click"), true, 24, "#ffe46b" if G.dl else "#5dff8a")
		btn(HW - 174, by, 150, 64, ("🌀 OPEN" if G.vent else "🌀 CLOSE"), "vent", func():
			G.vent = not G.vent
			game.audio.sfx("clunk", 0.7, 0.8), true, 17, "#ff6060" if G.vent else "#5dff8a")
		btn(HW - 262, by, 80, 64, "💡", "vl", func():
			G.vl = not G.vl
			if G.vl:
				G.lookT = game.LOOK_VENT
				game.blink("VENTDOOR")
			game.audio.sfx("click"), true, 24, "#ffe46b" if G.vl else "#5dff8a")
		btn(HW / 2 - 130, by, 260, 64, "🖥 COMPUTER", "pc", game.toggle_mon, not G.kroupa and not G.blackout, 20)
		btn(HW / 2 - 130, by - 58, 126, 48, "💊 PILLS " + str(G.pills), "pill", game.take_pill, G.pills > 0 and G.pillT <= 0, 15, "#b0d0ff")
		var ctext = "☕ BREWING…" if G.brew > 0 else ("☕ COFFEE" if G.coffeeCd <= 0 else "☕ " + str(ceili(G.coffeeCd)) + " s")
		btn(HW / 2 + 4, by - 58, 126, 48, ctext, "coffee", game.make_coffee, G.brew <= 0 and G.coffeeCd <= 0, 15, "#ffb060")
		if not has_touch():
			txt("A/D or ←/→ look · SPACE computer · Q door · E vent", HW / 2, by - 72, 13, "#777777", "center")
	# zvracení / pád: obraz bliká zeleně
	if s > 0.6:
		rect(0, 0, HW, HH, Color(0.2, 0.35, 0.05, (s - 0.6) * 0.25 * (0.5 + 0.5 * sin(t * 2.3))))
	if G.hall > 0 and randf() < 0.5:
		noise(0.15)
	if G.blackout:
		rect(0, 0, HW, HH, Color(0, 0, 0, 0.55))
	if G.fire:
		rect(0, 0, HW, HH, Color(0.6, 0.15, 0.0, 0.12 + 0.05 * sin(t * 13)))
	draw_hal(t)
	if G.scareFace and not G.roam:
		draw_shadow_face(G.scareFace)
	if not G.roam:
		subs()
	draw_dev_panel()

func draw_visit() -> void:
	var V = game.visit
	if V == null: return
	if V.dark > 0:
		rect(0, 0, HW, HH, Color(0, 0, 0, 0.93 if V.dark < 1.4 else 0.6))
	txt("Night " + str(game.G.night) + "  ·  12:00 AM", HW - 24, 40, 20, R_SOFT, "right")
	if V.note_t > 0:
		var a0 = alpha
		alpha = clampf(V.note_t, 0, 1)
		txt(V.note, HW / 2, 120, 24, R_HOT, "center")
		alpha = a0
	if V.photo > 0:      # fotka otce
		var a = clampf(V.photo * 1.5, 0, 1)
		save_()
		alpha = a
		translate(HW - 330, 300 + (1 - a) * 60)
		rotate_(0.06)
		rect(-150, -190, 300, 370, "#e8e2d0")
		if photo_tex == null: photo_tex = load("res://ui/foto_otec.jpg")
		draw_texture_rect(photo_tex, Rect2(-134, -174, 268, 290), false, C("#ffffff"))
		txt("Dad & me, 1997", 0, 152, 20, "#403828", "center")
		restore_()
	btn(HW - 220, 60, 196, 42, "SKIP ▶", "vskip", V.skip, true, 16)
var photo_tex: Texture2D
## halucinace: krvácející slova a zavírající se oči
func draw_hal(t: float) -> void:
	var H = game.hal
	if H.word != "":
		var k = clampf(minf(H.t * 4.0, (H.dur - H.t) * 2.0), 0, 1)
		var x = H.word_p.x * HW
		var y = H.word_p.y * HH
		var sz = 54.0
		save_()
		alpha = k * (0.75 if randf() > 0.12 else 0.3)
		for i in 3:
			txt(H.word, x + randf_range(-5, 5), y + randf_range(-3, 3), sz, Color(0.75, 0.02, 0.02, 0.35), "center")
		txt(H.word, x, y, sz, "#d01010", "center")
		var w = tw(H.word, sz)
		seed(H.word.hash())
		for i in 14:
			var dx = x - w / 2 + randf() * w
			rect(dx, y - 6, 3 + randf() * 3, H.t * (30 + randf() * 90), "#a00808")
		seed(int(t * 1000))
		restore_()
	var l = H.lid()
	if l > 0:
		var hh = HH * 0.56 * l
		rect(0, 0, HW, hh, "#000000")
		rect(0, HH - hh, HW, hh, "#000000")
		for i in 10:
			rect(0, hh + i * 9, HW, 9, Color(0, 0, 0, 0.9 * (1 - i / 10.0)))
			rect(0, HH - hh - (i + 1) * 9, HW, 9, Color(0, 0, 0, 0.9 * (1 - i / 10.0)))

func power_bar(x: float, y: float) -> void:
	var G = game.G
	var p: float = G.pow
	var col = "#ffe46b" if p > 30 else "#ff6040"
	if G.powFlash > 0 and sin(game.t_now * 30) > 0:
		col = "#ffffff"
	rr(x, y, 230, 22, 6, "#111111")
	rect(x + 3, y + 3, 224 * p / 100.0, 16, col)
	txt("⚡ POWER " + str(ceili(p)) + " %", x + 240, y + 17, 15, col)
	if G.bangs > 0:
		txt("🚪 hits: " + str(G.bangs) + " (every 3rd = -5 %)", x, y + 108, 13, "#aaaaaa")

func draw_roam(t: float) -> void:
	var G = game.G
	txt(clock_s(), HW - 24, 54, 36, "#ffffff", "right")
	sanity_bar(24, 24)
	var tl = game.sys.task_label()
	if tl != "":
		txt(tl, 24, 90, 18, "#ffe46b" if not game.sys.task_done() else "#5dff8a")
	var jx = 150.0
	var jy = HH - 150.0
	ring(jx, jy, 80, Color(1, 1, 1, 0.25), 3)
	if joy:
		circle(jx + joy.dx * 60, jy + joy.dy * 60, 30, Color(0.4, 1, 0.5, 0.35))
	else:
		circle(jx, jy, 30, Color(1, 1, 1, 0.12))
	var al = game.sys.act_label()
	if al != "":
		btn(HW - 330, HH - 190, 300, 64, al, "act", game.sys.act, true, 18, "#ffe46b")
	btn(HW - 330, HH - 270, 300, 60, "🔦 FLASH", "blink", func(): game.blink("ROAM"), true, 17, "#ffe46b")
	if game.sys.near_chair():
		btn(HW - 330, HH - 110, 300, 60, "🪑 SIT AT THE DESK", "sit", game.sys.sit_down, true, 17)
	if G.scareFace:
		draw_shadow_face(G.scareFace)
	subs()

## stín se zjeví přes celou obrazovku
func draw_shadow_face(f) -> void:
	var a = clampf(f.t / 0.9, 0, 1)
	rect(0, 0, HW, HH, Color(0, 0, 0, 0.85 * a))
	var cx = HW / 2 + randf_range(-6, 6)
	var cy = HH / 2 + randf_range(-6, 6)
	var s = 300.0
	rect(cx - s / 2, cy - s / 2, s, s * 0.9, Color(0.02, 0.01, 0.03, a))
	if f.who == "vox":
		rect(cx - s / 2 - 10, cy - s / 2 - 70, 110, 90, Color(0.02, 0.01, 0.03, a))
		rect(cx + s / 2 - 100, cy - s / 2 - 70, 110, 90, Color(0.02, 0.01, 0.03, a))
	for k in [-1, 1]:
		rect(cx + k * 70 - 14, cy - 40, 28, 28, Color(1, 1, 1, a))
	rect(cx - 80, cy + 60, 160, 16, Color(1, 1, 1, a * 0.6))
	noise(0.3 * a)

# ---------------------------------------------------------------- Windows XP
func xp_title(x: float, y: float, w: float, title: String, icon: String) -> void:
	rr(x, y, w, 30, 8, "#0a52dd")
	for i in 10:
		rect(x + 2, y + 2 + i * 2.6, w - 4, 2.6, Color("#3a8cf7").lerp(Color("#0a3fc4"), i / 10.0))
	rect(x, y + 22, w, 8, "#0a3fc4")
	txt(icon + " " + title, x + 10, y + 21, 15, "#ffffff")
	for i in 2:
		rr(x + w - 84 + i * 26, y + 4, 22, 22, 3, "#2a6cf0", "#ffffff", 1)
		txt(["_", "□"][i], x + w - 73 + i * 26, y + 20, 13, "#ffffff", "center")
	rr(x + w - 30, y + 4, 24, 22, 3, "#e0502a", "#ffffff", 1)
	txt("✕", x + w - 18, y + 20, 13, "#ffffff", "center")
	add_btn(x + w - 30, y + 4, 24, 22, "xclose", func():
		game.G.app = "desk"
		game.audio.sfx("click"))
func xp_window(x: float, y: float, w: float, h: float, title: String, icon: String) -> void:
	rr(x - 3, y, w + 6, h + 3, 8, "#0a3fc4")
	rect(x, y + 30, w, h - 30, "#ece9d8")
	xp_title(x - 3, y, w + 6, title, icon)
func xp_btn(x: float, y: float, w: float, h: float, label: String, id: String, cb: Callable, on := true, size := 14.0) -> void:
	rr(x, y, w, h, 4, "#f4f3ee" if hover_btn != id else "#fff8d8", "#003c74" if on else "#a0a0a0", 1)
	while size > 9 and tw(label, size) > w - 10:
		size -= 1
	txt(label, x + w / 2, y + h / 2 + size * 0.36, size, "#000000" if on else "#a0a0a0", "center")
	if on:
		add_btn(x, y, w, h, id, cb)

func draw_xp(t: float) -> void:
	var G = game.G
	# rámeček LCD monitoru
	rr(4, 4, HW - 8, HH - 8, 18, "#1c1c20", "#3a3a40", 4)
	var x0 = 30.0
	var y0 = 24.0
	var w = HW - 60
	var h = HH - 70
	# tapeta (zelený kopec, modré nebe)
	for i in 24:
		rect(x0, y0 + i * h / 40.0, w, h / 40.0 + 1, Color("#2f6fd8").lerp(Color("#a8d4f6"), i / 24.0))
	var pts = PackedVector2Array()
	for i in 41:
		var xx = x0 + w * i / 40.0
		pts.append(Vector2(xx, y0 + h * 0.58 + sin(i / 40.0 * PI * 0.9 + 0.35) * -h * 0.12))
	pts.append(Vector2(x0 + w, y0 + h))
	pts.append(Vector2(x0, y0 + h))
	draw_colored_polygon(pts, C("#4f9e26"))
	for i in 6:
		rect(x0, y0 + h * 0.82 + i * h * 0.03, w, h * 0.03 + 1, Color("#4f9e26").darkened(0.06 * i))
	# ikony na ploše
	var icons = [["cam", "📹", "F&H Cameras"], ["word", "📄", "Report.doc"], ["mail", "📧", "Outlook Express"], ["docs", "📁", "My Documents"], ["bin", "🗑", "Recycle Bin"]]
	for i in icons.size():
		var ic = icons[i]
		var iy = y0 + 12 + i * 86
		if G.app == ic[0]:
			rr(x0 + 8, iy, 86, 82, 4, Color(0.2, 0.4, 0.9, 0.45))
		txt(ic[1], x0 + 51, iy + 42, 34, "#ffffff", "center")
		txt(ic[2], x0 + 52, iy + 72, 11, "#000000", "center")
		txt(ic[2], x0 + 51, iy + 71, 11, "#ffffff", "center")
		var app: String = ic[0]
		add_btn(x0 + 8, iy, 86, 82, "ic" + app, func():
			G.app = app
			game.audio.sfx("click"))
	var wx = x0 + 110
	var wy = y0 + 12
	var ww = w - 130
	var wh = h - 58
	match G.app:
		"cam": cam_app(wx, wy, ww, wh, t)
		"word": word_app(wx, wy, ww, wh, t)
		"mail": mail_app(wx, wy, ww, wh)
		"docs": docs_app(wx, wy, ww, wh)
		"bin":
			xp_window(wx + 200, wy + 100, 460, 220, "Recycle Bin", "🗑")
			txt("hollow_bunny_1980_service.txt", wx + 230, wy + 170, 15, "#000000")
			wrap_txt("Locks no. 3 and 7 give way when it is damp. NOBODY is allowed to get inside the suit. Retired. - V.", wx + 230, wy + 200, 400, 14, "#333333")
	# hlavní panel XP
	rect(x0, y0 + h - 34, w, 34, "#245edb")
	for i in 6:
		rect(x0, y0 + h - 34 + i * 2, w, 2, Color("#3c81f3").lerp(Color("#245edb"), i / 6.0))
	rr(x0, y0 + h - 34, 104, 34, 12, "#3c9a3c")
	rect(x0, y0 + h - 34, 20, 34, "#3c9a3c")
	txt("⊞ start", x0 + 52, y0 + h - 10, 18, "#ffffff", "center")
	if G.app != "desk":
		rr(x0 + 116, y0 + h - 30, 220, 26, 4, "#1e4ab8", "#5a8cf0", 1)
		txt({"cam": "📹 F&H Cameras", "word": "📄 Report.doc - Microsoft Word", "mail": "📧 Outlook Express", "docs": "📁 My Documents", "bin": "🗑 Recycle Bin"}[G.app], x0 + 126, y0 + h - 12, 12, "#ffffff")
	rect(x0 + w - 150, y0 + h - 34, 150, 34, "#0f8ae6")
	txt("🔊 " + clock_s(), x0 + w - 75, y0 + h - 11, 14, "#ffffff", "center")
	# odejít od počítače
	btn(HW / 2 - 110, HH - 46, 220, 40, "▼ LEAVE THE PC", "pcoff", game.toggle_mon, true, 15, "#9fd0ff")
	var yy = y0
	while yy < y0 + h:
		rect(x0, yy, w, 1, Color(0, 0, 0, 0.05))
		yy += 3

func cam_app(wx: float, wy: float, ww: float, wh: float, t: float) -> void:
	var G = game.G
	var fake: bool = game.hal.kind == "cam"
	xp_window(wx, wy, ww, wh, "F&H Cameras - CAM " + G.cam + " " + game.MAP.cams[G.cam].name, "📹")
	var fx = wx + 10
	var fy = wy + 40
	var fw = ww - 380
	var fh = wh - 50
	rect(fx - 2, fy - 2, fw + 4, fh + 4, "#7a7a7a")
	rect(fx, fy, fw, fh, "#000000")
	if G.monA >= 1:
		draw_texture_rect(game.feed_vp.get_texture(), Rect2(fx, fy, fw, fh), false, Color(0.85, 1.0, 0.85, alpha))
	noise_rect(0.07 + G.staticT * 3 + (G.hall * 0.6) if game.st_get("cam_vfx", true) else 0.0, fx, fy, fw, fh)
	if G.monA >= 1 and not fake:
		game.extra.view(self, Rect2(fx, fy, fw, fh), game.feed_cam, G.cam)
	# halucinace: na kameře se na okamžik objeví zelené oči
	if G.hall > 0.2:
		for s in [-1, 1]:
			rect(fx + fw / 2 + s * 30 - 8, fy + fh * 0.4, 16, 16, "#60ff70")
	txt("CAM 13" if fake else "CAM " + G.cam, fx + 12, fy + 26, 20, "#ffffff")
	txt("Behind you" if fake else game.MAP.cams[G.cam].name, fx + 12, fy + 48, 15, "#dddddd")
	if sin(t * 4) > 0:
		circle(fx + fw - 70, fy + 20, 6, "#ff2020")
	txt("REC", fx + fw - 56, fy + 26, 15, "#ffffff")
	txt("2024-10-%02d  %s" % [11 + G.night, clock_s()], fx + 12, fy + fh - 12, 14, "#ffffff")
	# mapa
	var mx = fx + fw + 14
	var my = fy
	rect(mx, my, 344, 330, "#ffffff")
	draw_rect(Rect2(mx, my, 344, 330), C("#7a96df"), false, 1)
	var sc = 7.0
	var ox = mx + 172 + 1.9 * sc
	var oy = my + 330 - 10.8 * sc
	for id in game.MAP.rooms:
		var r = game.MAP.rooms[id]
		var rx = ox + r.x0 * sc
		var ry = oy + r.z0 * sc
		var rw = (r.x1 - r.x0) * sc
		var rh = (r.z1 - r.z0) * sc
		rect(rx, ry, rw, rh, "#d8e4f8" if id != "OFF" else "#ffd0d0")
		draw_rect(Rect2(rx, ry, rw, rh), C("#5a6a8a"), false, 1)
	# šachta
	line(ox + 3 * sc, oy - 18.5 * sc, ox + 21.5 * sc, oy - 18.5 * sc, "#a0a0a0", 5)
	line(ox + 21.5 * sc, oy - 18.5 * sc, ox + 21.5 * sc, oy + 7.6 * sc, "#a0a0a0", 5)
	line(ox + 21.5 * sc, oy + 7.6 * sc, ox + 3 * sc, oy + 7.6 * sc, "#a0a0a0", 5)
	txt("YOU", ox, oy + 8.4 * sc, 12, "#a00000", "center")
	for cid in game.MAP.cams:
		var c = game.MAP.cams[cid]
		var px_ = ox + c.pos[0] * sc
		var py_ = oy + c.pos[2] * sc
		var sel = cid == G.cam
		rr(px_ - 15, py_ - 11, 30, 22, 4, "#0a52dd" if sel else "#f4f3ee", "#003c74", 1)
		txt(cid, px_, py_ + 5, 12, "#ffffff" if sel else "#000000", "center")
		var id2: String = cid
		add_btn(px_ - 16, py_ - 12, 32, 24, "c" + cid, func():
			if G.cam != id2:
				G.cam = id2
				G.staticT = 0.25
				game.audio.sfx("cam", 0.5))
	var gy = my + 338
	var ids = game.MAP.cams.keys()
	ids.sort()
	for i in ids.size():
		var cid2: String = ids[i]
		var bx = mx + (i % 6) * 57.6
		var byy = gy + int(i / 6) * 40
		rr(bx, byy, 54, 34, 4, "#0a52dd" if cid2 == G.cam else "#f4f3ee", "#003c74", 1)
		txt("CAM " + cid2, bx + 27, byy + 22, 12, "#ffffff" if cid2 == G.cam else "#000000", "center")
		add_btn(bx, byy, 54, 34, "cb" + cid2, func():
			if G.cam != cid2:
				G.cam = cid2
				G.staticT = 0.25
				game.audio.sfx("cam", 0.5))
	var by = gy + 86
	xp_btn(mx, by, 344, 34, "🔊 Play children's laughter" + ("" if G.lureCd <= 0 else " (" + str(ceili(G.lureCd)) + " s)"), "lure", game.lure, G.lureCd <= 0 and G.cam != "09")
	txt("Lures the rabbit into the room on camera.", mx, by + 52, 12, "#333333")
	if game.hare_on_cam():
		txt("⚠ He is looking at you. Look away!", mx, by + 74, 14, "#c00000")
	if G.vox.beat and G.cam == "04":
		txt("⚠ He is smashing Voxie! Lure him away.", mx, by + 94, 13, "#c00000")

func word_app(wx: float, wy: float, ww: float, wh: float, t: float) -> void:
	var G = game.G
	xp_window(wx, wy, ww, wh, "Report.doc - Microsoft Word", "📄")
	txt("File  Edit  View  Insert  Format  Tools  Table  Window  Help", wx + 10, wy + 50, 13, "#000000")
	rect(wx, wy + 58, ww, 30, "#e3e0d0")
	txt("Times New Roman ▾   12 ▾   B  I  U   ≡  ≡  ≡", wx + 12, wy + 79, 13, "#000000")
	rect(wx + 6, wy + 92, ww - 12, wh - 128, "#8a8a8a")
	var px_ = wx + 60
	var pw = ww - 120
	rect(px_, wy + 100, pw, wh - 142, "#ffffff")
	var full: String = game.REPORTS[G.night]
	var shown = full.substr(0, G.typed)
	var cur = "|" if fmod(t, 1.0) < 0.5 else " "
	var ey = wrap_txt(shown + cur, px_ + 40, wy + 140, pw - 80, 17, "#000000", 1.5)
	add_btn(px_, wy + 100, pw, wh - 142, "page", func(): game.type_chars(4))
	rect(wx, wy + wh - 30, ww, 30, "#e3e0d0")
	var pr = float(G.typed) / full.length()
	txt("Page 1/1    Words: " + str(shown.split(" ", false).size()) + "    " + ("✔ Report finished - survive until 6 AM" if pr >= 1 else "Tap the page or type on the keyboard"), wx + 12, wy + wh - 10, 13, "#000000" if pr < 1 else "#007a00")
	rect(wx + ww - 210, wy + wh - 22, 200, 14, "#ffffff")
	rect(wx + ww - 208, wy + wh - 20, 196 * pr, 10, "#37b24d")

func mail_app(wx: float, wy: float, ww: float, wh: float) -> void:
	var G = game.G
	xp_window(wx, wy, ww, wh, "Inbox - Outlook Express", "📧")
	var ms = []
	for n in range(1, G.night + 1):
		for m in game.MAILS[n]:
			ms.append(m)
	ms.reverse()
	rect(wx + 6, wy + 40, 300, wh - 46, "#ffffff")
	for i in ms.size():
		var m = ms[i]
		var y = wy + 44 + i * 52
		if i == G.mail:
			rect(wx + 8, y, 296, 50, "#316ac5")
		var cl = "#ffffff" if i == G.mail else "#000000"
		txt(("✉ " if not G.mailsRead.has(m[1]) else "  ") + m[0], wx + 16, y + 20, 13, cl)
		txt(m[1], wx + 16, y + 40, 12, cl)
		var k = i
		add_btn(wx + 8, y, 296, 50, "m" + str(i), func():
			G.mail = k
			game.audio.sfx("click"))
	var sel = ms[clampi(G.mail, 0, ms.size() - 1)]
	G.mailsRead[sel[1]] = true
	rect(wx + 314, wy + 40, ww - 320, wh - 46, "#ffffff")
	txt("From: " + sel[0], wx + 330, wy + 66, 14, "#000000")
	txt("Subject: " + sel[1], wx + 330, wy + 88, 14, "#000000")
	rect(wx + 330, wy + 98, ww - 352, 1, "#a0a0a0")
	wrap_txt(sel[2], wx + 330, wy + 126, ww - 360, 16, "#111111" if sel[0] != "unknown" and sel[0] != "D." else "#7a0000", 1.5)

var doc_i := 0
func docs_app(wx: float, wy: float, ww: float, wh: float) -> void:
	xp_window(wx, wy, ww, wh, "C:\\My Documents - Explorer", "📁")
	rect(wx + 6, wy + 40, 320, wh - 46, "#ffffff")
	for i in game.DOCS.size():
		var y = wy + 46 + i * 40
		if i == doc_i:
			rect(wx + 8, y, 316, 36, "#316ac5")
		txt("📄 " + game.DOCS[i][0], wx + 16, y + 24, 13, "#ffffff" if i == doc_i else "#000000")
		var k = i
		add_btn(wx + 8, y, 316, 36, "doc" + str(i), func():
			doc_i = k
			game.audio.sfx("click"))
	rect(wx + 334, wy + 40, ww - 340, wh - 46, "#ffffff")
	txt(game.DOCS[doc_i][0] + " - Notepad", wx + 350, wy + 66, 14, "#000080")
	wrap_txt(game.DOCS[doc_i][1], wx + 350, wy + 100, ww - 380, 16, "#111111", 1.5)

func noise_rect(a: float, x: float, y: float, w: float, h: float) -> void:
	if a <= 0:
		return
	draw_texture_rect(noise_frames[randi() % 5], Rect2(x, y, w, h), false, Color(1, 1, 1, minf(1, a) * alpha))

# ---------------------------------------------------------------- extras a dev
func draw_extras(t: float) -> void:
	var tabs = [["chars", "CHARACTERS"], ["tapes", "TAPES"], ["scenes", "SCENES"], ["lore", "STORY"], ["awards", "AWARDS"], ["art", "DRAWING"]]
	var tb: float = (HW - 194 - 220) / tabs.size()
	if game.ex_page != "chars":
		rect(0, 0, HW, HH, Color(0.0, 0.035, 0.01, 0.94))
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
		"lore": _ex_lore()
		"tapes": _ex_tapes()
		"scenes": _ex_scenes()

func _ex_chars() -> void:
	var E = game.EX[game.ex_i]
	var x = HW - 520
	_panel(x, 110, 490, 480)
	var sz := 34.0
	while tw(E[1], sz) > 440: sz -= 1
	vhs_title(E[1], x + 24, 160, sz)
	txt(E[2], x + 24, 188, 14, "#a8ccb0")
	var ls = wrapt(E[3], 444, 16)
	for i in ls.size():
		txt(ls[i], x + 24, 226 + i * 24, 16, "#f2f2f2")
	for d in [-1, 1]:
		var dd: int = d
		big_btn(x + (24 if d < 0 else 254), 506, 212, 60, "◀" if d < 0 else "▶", "exn" + str(d), func():
			game.ex_i = posmod(game.ex_i + dd, game.EX.size())
			game.audio.sfx("click"), true, 24, true)
	for i in game.EX.size():
		rect(x + 245 - game.EX.size() * 9 + i * 18, 604, 14, 5, R_HOT if i == game.ex_i else "#1c4a28")
	if true:
		txt("◀ drag to rotate ▶", 330, 690, 14, "#88b090", "center")

func _card(i: int, cols: int, num: String, title: String, sub: String, on: bool, k: String) -> void:
	var x = 60 + (i % cols) * 295
	var y = 130 + int(i / float(cols)) * 230
	_panel(x, y, 275, 205)
	vhs_title(num, x + 24, y + 62, 52, "left", R_HOT if on else "#1c4a28")
	var ls = wrapt(title if on else "LOCKED", 180, 19)
	for q in ls.size():
		txt(ls[q], x + 78, y + 42 + q * 24, 19, "#ffffff" if on else "#4a7055")
	txt(sub, x + 24, y + 108, 13, "#a8ccb0")
	big_btn(x + 24, y + 130, 227, 50, "▶ PLAY", "exm" + k, func(): game.play_scene(k), on, 18, true)

func _ex_scenes() -> void:
	var un: int = 8 if game.st_get("v3_end", false) else game.st_get("v3_night", 1)
	_card(0, 4, "1", "THE FIRE", "How Voxie's burned down", true, "1")
	_card(1, 4, "3", "WHY SO LATE, DAD?", "D. and Tomas, 1997", un > 3, "3")
	_card(2, 4, "4", "THE NIGHT I WAS FIRED", "What D. did to them", un > 4, "4")
	_card(3, 4, "7", "THE ENDING", "Frights & Hides falls", un > 7, "end")
	txt("Scenes unlock after you survive the night.", 60, 380, 16, R_SOFT)
func _ex_lore() -> void:
	vhs_title("WHAT HAPPENED", 60, 140, 30)
	var y = 170.0
	for e in game.LORE:
		txt(e[0], 60, y + 18, 17, R_HOT)
		y = wrap_txt(e[1], 240, y + 18, HW - 300, 17, "#e4efe6", 1.4) + 12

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
	rect(0, 0, HW, HH, Color(0, 0.03, 0.01, 0.94))
	noise(0.05)
	vignette(0.6)
	var x = HW / 2 - 560
	vhs_title("DEV TOOLS", x, 66, 42)
	vhs_line(x, 80, 1120)
	_dev_tog(x, 98, 216, "IN-GAME PANEL", "on")
	_dev_tog(x + 226, 98, 216, "GOD MODE", "god")
	_dev_tog(x + 452, 98, 216, "FREEZE HARE", "freeze")
	_dev_tog(x + 678, 98, 216, "SHOW FPS", "fps")
	big_btn(x + 904, 98, 216, 46, "UNLOCK ALL", "dunl", func():
		game.st_set("v3_night", 7)
		game.st_set("v3_end", true)
		_dev_ok("everything unlocked"), true, 17, true)
	var N := []
	for n in range(1, 8):
		N.append(["NIGHT " + str(n), func():
			game.DEV.on = true
			game.start_night(n, true)])
	N.append(["CUSTOM", func(): game.start_custom()])
	_dev_row(190, "START A NIGHT", N, 8)
	_dev_row(290, "SCENES", [["1 · THE FIRE", func(): game.play_scene("1")], ["3 · WHY SO LATE, DAD?", func(): game.play_scene("3")], ["4 · THE NIGHT I WAS FIRED", func(): game.play_scene("4")], ["7 · THE ENDING", func(): game.play_scene("end")]], 4)
	_dev_row(390, "PROGRESS", [["FIND ALL PIECES", game.extra.dev_all], ["RESET PROGRESS", func():
		for k in ["v3_night", "v3_end", "v3_cn_best", "v3_cn_stars", "v3_cust"]:
			game.store.erase(k)
		game.st_set("v3_night", 1)
		_dev_ok("progress reset")]], 4)
	txt("In the game: tap the DEV button in the top right corner.", x, 500, 16, "#cccccc")
	if dev_msgT > 0:
		dev_msgT -= game.get_process_delta_time()
		txt("✓ " + dev_msg, HW / 2, 560, 20, R_HOT, "center")
	big_btn(x, 640, 220, 50, "← MENU", "back", game.to_menu, true, 18)

func draw_dev_panel() -> void:
	var G = game.G
	var D = game.DEV
	if D.fps:
		txt("FPS " + str(Engine.get_frames_per_second()) + " · hare: " + G.hare.node + " → " + G.hare.goal + " · wait " + str(snappedf(G.hare.wait, 0.1)), HW - 120, 126, 13, R_HOT, "right")
	if not (D.on or D.god or D.freeze or D.fps or D.panel):
		return
	big_btn(HW - 104, 100, 80, 38, "DEV", "dpan", func(): D.panel = not D.panel, true, 16, true, "#ffe46b" if D.panel else "")
	if not D.panel:
		return
	var x = HW - 284
	rect(x - 10, 148, 280, 434, Color(0, 0.03, 0.01, 0.92))
	draw_rect(Rect2(x - 10, 148, 280, 434), C(R_SOFT), false, 2.0)
	_dev_tog(x, 158, 260, "GOD MODE", "god")
	_dev_tog(x, 210, 260, "FREEZE HARE", "freeze")
	var L = [["+1 HOUR", func(): G.t = minf(G.t + game.HOUR, game.HOUR * 6 - 1)], ["FINISH REPORT", func(): G.typed = game.REPORTS[G.night].length()], ["SANITY 100 %", func(): G.san = 100.0], ["SANITY 10 %", func(): G.san = 10.0], ["HARE TO THE DOOR", func(): game.hare_go("DOOR")], ["JUMPSCARE", game.jumpscare]]
	for i in L.size():
		big_btn(x, 262 + i * 52, 260, 46, L[i][0], "dp" + str(i), L[i][1], true, 17, true)

# ---------------------------------------------------------------- smrt a konce
func draw_scare(t: float) -> void:
	var st: float = game.scene_t
	if st < 0.06:
		rect(0, 0, HW, HH, "#ffffff")
	noise(0.1 + randf() * 0.1)
	if game.G.hurtT > 0:
		rect(0, 0, HW, HH, Color(0.7, 0, 0, game.G.hurtT * 1.6))
	# krev a praskliny po každém úderu
	var hits: int = game.G.get("hits", 0)
	seed(77)
	for i in hits * 3:
		var x = randf() * HW
		var y = randf() * HH
		circle(x, y, 20 + randf() * 60, Color(0.4, 0, 0, 0.55))
	seed(int(game.t_now * 1000))
	if st > 5.2:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((st - 5.2) / 1.2, 0, 1)))

func draw_collapse(t: float) -> void:
	var st: float = game.scene_t
	rect(0, 0, HW, HH, Color(0.15, 0.25, 0.0, 0.25 + 0.1 * sin(t * 3)))
	vignette(1.0)
	if st > 1.6:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((st - 1.6) / 2.2, 0, 1)))
	if st > 4.6:
		game.S = "dead"
		game.scene_t = 0.0

var cards := {}
func draw_custom(t: float) -> void:
	game.CN.draw(self, game, t, {"CU": game.CUST, "on": "#4be05a", "star": "v3_cn_stars", "presets": game.CN_PRESETS, "start": func(): game.start_night(8), "back": game.to_menu,
		"save": func(): game.st_set("v3_cust", game.CUST),
		"chars": [["hare", "HOLLOW HARE", "res://ui/go_hare.jpg", "res://ui/go_hare_b.jpg"], ["sv", "SHADOW VOXIE", "res://ui/cn_sv.jpg", ""], ["sd", "SHADOW D.", "res://ui/cn_sd.jpg", "res://ui/go_sd_b.jpg"], ["vx", "BROKEN VOXIE", "res://ui/go_vx.jpg", "res://ui/go_vx_b.jpg"]],
		"tog": [["NO PILLS", "noPills"], ["HALF POWER", "lowPow"], ["NO COFFEE", "noCoffee"]]})

func draw_end7(t: float) -> void:
	var st0: float = game.scene_t
	vignette(0.8)
	rect(0, 0, HW, HH, Color(0.5, 0.12, 0.0, 0.08 + 0.04 * sin(t * 11)))
	if st0 < 1.5:
		rect(0, 0, HW, HH, Color(0, 0, 0, 1 - st0 / 1.5))
	var Z = preload("res://scripts/zaver.gd")
	var F = [11.0, 20.0, 32.0, 41.0]
	for c in Z.CUT:
		F.append(41.0 + c)
	for f in F:
		if absf(st0 - f) < 0.35:
			rect(0, 0, HW, HH, Color(0, 0, 0, 1 - absf(st0 - f) / 0.35))
	var st = st0 - 41.0
	if st >= Z.END - 0.2:
		rect(0, 0, HW, HH, Color(0, 0, 0, 0.62))
		neon("THE END", HW / 2, 330, 90, "#5dff7a", 24)
		txt("Tomas Kroupa found his father.", HW / 2, 400, 24, "#d8ffe0", "center")
		btn(HW / 2 - 160, 480, 320, 56, "BACK TO EXTRAS" if game.from_extras else "MAIN MENU", "menu", game.back_to_extras if game.from_extras else game.to_menu, true, 20)
		return
	if st > 0.6 and st < 10.0:
		save_()
		alpha = clampf(minf(st - 0.6, 10.0 - st), 0, 1)
		txt("6:00 AM. FRIGHTS & HIDES IS GONE.", HW / 2, 110, 24, "#ffd0a0", "center")
		restore_()
	subs()
	btn(HW - 220, 24, 196, 44, "SKIP ▶", "e7skip", func():
		game.Q.clear()
		game.line = null
		game.scene_t = 41.0 + Z.END, true, 16)

func draw_end(kind: String) -> void:
	var G = game.G
	var st: float = game.scene_t
	if kind == "win":
		rect(0, 0, HW, HH, "#010802")
		noise(maxf(0.06, 0.6 - st))
		vignette(0.7)
		vhs_osd(st, "STOP ■")
		vhs_title("6:00 AM", HW / 2, 270, 110, "center")
		vhs_line(HW / 2 - 280, 292, 560)
		if G.night >= 8:
			var c = game.CUST
			txt("Custom Night survived.", HW / 2, 340, 22, "#ffffff", "center")
			txt("Hare " + str(int(c.hare)) + " · Shadow Voxie " + str(int(c.sv)) + " · Shadow D. " + str(int(c.sd)) + " · Broken Voxie " + str(int(c.vx)), HW / 2, 376, 18, R_HOT, "center")
			var pr: int = game.CN.match_preset(c, game.CN_PRESETS)
			if pr > 0:
				vhs_title("★ " + game.CN_PRESETS[pr][0] + " ★", HW / 2, 140, 34, "center")
			big_btn(HW / 2 - 200, 440, 400, 56, "CUSTOM NIGHT", "next", game.start_custom, true, 22, true)
		else:
			txt("Night " + str(G.night) + " survived. Report sent to Mr. Kroupa.", HW / 2, 340, 22, "#ffffff", "center")
			txt(["", "\"Nothing happened. Right?\"", "\"Nobody is carrying him.\"", "\"He knows my name.\"", "\"There is a man inside.\"", "\"One more. Then the last one.\"", "\"Tomorrow it ends.\"", ""][G.night], HW / 2, 376, 20, R_SOFT, "center")
			big_btn(HW / 2 - 200, 440, 400, 56, "▶ NIGHT " + str(G.night + 1), "next", func(): game.start_night(G.night + 1), true, 22, true)
		big_btn(HW / 2 - 200, 512, 400, 50, "MAIN MENU", "menu", game.to_menu, true, 20, true)
		return
	rect(0, 0, HW, HH, "#010902")
	# stejné rozložení jako GAME OVER v jedničce
	var info: Array = _death_info(kind)
	var pw := 560.0
	var ox: float = HW - pw - 30
	var ph := floorf(st * 9.0)
	var h1 = func(n: float) -> float: return fposmod(sin(n * 12.9898) * 43758.5, 1.0)
	var creepy: bool = h1.call(ph) < 0.18
	var j := Vector2(h1.call(ph * 1.3) - 0.5, h1.call(ph * 2.1) - 0.5) * 8.0
	var pk: String = "go_" + ("kroupa" if kind == "fired" else {"hare": "hare", "sanity": "sd", "voxie": "hare"}.get(G.dead_by, "hare")) + ("_b" if creepy else "")
	if not cards.has(pk): cards[pk] = load("res://ui/%s.jpg" % pk)
	draw_texture_rect(cards[pk], Rect2(ox + j.x, 100 + j.y, pw, pw), false, Color(0.82, 0.9, 0.82, clampf(st * 1.5, 0, 1)))
	for i in 24:
		rect(ox - 10 + i * 8, 90, 8, pw + 20, Color(0.004, 0.035, 0.008, 1.0 - i / 24.0))
	noise(maxf(0.12, 0.9 - st))
	if st < 0.8:
		return
	var nn: String = "CUSTOM NIGHT" if G.night == 8 else "NIGHT " + str(G.night)
	txt("7 NIGHTS AT VOXIE'S #3", 60, 60, 26, "#f2f2f2")
	rect(60, 70, 360, 2, R_MAIN)
	txt("[ " + nn + " ]", 60, 98, 16, R_SOFT)
	txt(nn + " - " + clock_s(), 60, 122, 15, R_HOT)
	vhs_osd(st, "STOP ■")
	vhs_title("YOU'RE FIRED" if kind == "fired" else "GAME OVER", 56, 225, 84, "left", R_MAIN)
	rect(60, 244, 560, 3, R_MAIN)
	rect(60, 250, 380, 1, R_HOT)
	var y := 266.0
	for bx in [[info[3], info[0], 30], [info[4], info[1], 17], ["WHAT TO DO:" if kind == "fired" or G.dead_by == "sanity" else "WHAT TO DO AGAINST HIM:", info[2], 17]]:
		var ls = wrapt(bx[1], 520, bx[2])
		var h: float = 42.0 + ls.size() * (bx[2] + 8)
		rect(60, y, 560, h, Color(0.01, 0.09, 0.03, 0.82))
		draw_rect(Rect2(60, y, 560, h), C(R_HOT), false, 1.5)
		rect(72, y + 14, 8, 8, R_MAIN)
		txt(bx[0], 90, y + 24, 15, R_HOT)
		for i in ls.size():
			txt(ls[i], 80, y + 52 + i * (bx[2] + 8), bx[2], "#ffffff")
		y += h + 10
	rect(40, 660, HW - 80, 1, Color(1, 1, 1, 0.25))
	if st > 1.2:
		big_btn(60, 668, 260, 44, "RETRY", "retry", func(): game.start_night(G.night, true), true, 20)
		big_btn(HW - 340, 668, 280, 44, "MAIN MENU", "menu", game.to_menu, true, 20)
	txt("© FUN FACTORY INTERACTIVE · FRIGHTS & HIDES 2024", HW / 2, 700, 12, "#7a9a80", "center")

func _death_info(kind: String) -> Array:
	var G = game.G
	if kind == "fired":
		var miss = []
		if not game.report_done(): miss.append("the report")
		if not game.sys.task_done(): miss.append("your task in the building")
		return ["Mr. Kroupa", "It is 6 AM and you did not finish " + " and ".join(miss) + ".", "Write the report whenever the rabbit is far away. On nights 3, 4 and 6 get up and finish the task as well.", "WHO FIRED YOU:", "WHY:"]
	match G.dead_by:
		"sanity":
			return ["Your own mind", "Your sanity dropped to zero and you collapsed on the floor.", "Look at the rabbit only for a moment. Drink coffee, take pills, type the report. Closed doors make it hot and that hurts too.", "WHO KILLED YOU:", "HOW IT HAPPENED:"]
		"voxie":
			return ["Hollow Hare", "He smashed Broken Voxie to pieces, the soul of Mr. Vojtech was gone and he came for you.", "When Voxie calls, open CAM 04 and look at him, or lure the rabbit away with laughter.", "WHO KILLED YOU:", "HOW HE KILLED YOU:"]
	if G.roam:
		return ["Hollow Hare", "He caught you walking through the building.", "Check the cameras before you get up. When he is close, flash the light at him three times.", "WHO KILLED YOU:", "HOW HE KILLED YOU:"]
	return ["Hollow Hare", "He came through the " + ("vent" if G.hare.node == "VENTDOOR" else "door") + " and nothing stopped him.", "Watch him on the cameras. Close the door or the vent when he stands there, or flash the light three times.", "WHO KILLED YOU:", "HOW HE KILLED YOU:"]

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
		if game.from_extras: game.back_to_extras()
		else: game.to_menu()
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
	if b:
		b.cb.call()
		return
	if game.S == "intro" and game.scene_t > 1.0:
		game.scene_t = maxf(game.scene_t, 6.4)
		return
	if game.S == "play" and G.roam:
		if p.x < HW * 0.45:
			joy = {"id": id, "ox": p.x, "oy": p.y, "dx": 0.0, "dy": 0.0}
		else:
			drag = {"id": id, "x": p.x, "y": p.y, "yaw": G.rp.yaw, "pitch": G.rp.pitch, "roam": true}
		return
	if game.S == "extras":
		drag = {"id": id, "x": p.x}
		return
	if game.S == "play" and not G.mon:
		drag = {"id": id, "x": p.x, "look": G.look}
var last_sl := ""
func _move(id: int, p: Vector2) -> void:
	if game.S == "settings":
		var b = _hit(p)
		if b and str(b.id).begins_with("sl_") and b.id != last_sl:
			last_sl = b.id
			b.cb.call()
		return
	if game.S == "extras":
		if drag and drag.id == id:
			game.ex_rot += (p.x - drag.x) * 0.01
			drag.x = p.x
		return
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
		return
	if drag and drag.id == id and G and drag.get("roam"):
		G.rp.yaw = drag.yaw - (p.x - drag.x) / HW * 4 * game.st_get("look_sens", 1.0)
		G.rp.pitch = clampf(drag.pitch - (p.y - drag.y) / HH * 2.5 * game.st_get("look_sens", 1.0), -0.9, 0.7)
		return
	if drag and drag.id == id and G:
		G.lookT = 0.0
		G.look = clampf(drag.look - (p.x - drag.x) / HW * 2.8 * game.st_get("look_sens", 1.0), game.LOOK_VENT, game.LOOK_DOOR)
func _up(id: int) -> void:
	if joy and joy.id == id:
		joy = null
	if drag and drag.id == id:
		drag = null
func _key(e: InputEventKey) -> void:
	var k = OS.get_keycode_string(e.keycode).to_lower()
	match e.keycode:
		KEY_LEFT: k = "left"
		KEY_RIGHT: k = "right"
		KEY_SPACE: k = " "
	if not e.pressed:
		game.keys[k] = false
		return
	if e.echo:
		return
	game.keys[k] = true
	var G = game.G
	if game.S != "play":
		return
	if G.kroupa:
		return
	# při otevřeném Wordu každá klávesa píše hlášení
	if G.roam:
		if k == "f":
			game.sys.act()
		elif k == "r":
			game.blink("ROAM")
		return
	if G.mon and G.app == "word" and k != " ":
		game.type_chars(2)
		return
	if k == " " and not G.blackout:
		game.toggle_mon()
	elif k == "q":
		G.door = not G.door
		game.audio.sfx("clunk", 0.8, -0.8)
	elif k == "e":
		G.vent = not G.vent
		game.audio.sfx("clunk", 0.7, 0.8)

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
		txt(c.role, x + 24, 446, rs, "#a8ccb0")
		big_btn(x + 24, 474, cw, 60, "▶ PLAY", "tp" + k, func(): game.play_tape(k), true, 20, true)
		i += 1
	txt("Recorded in one take. Do not adjust your set.", HW / 2, 612, 16, "#a8ccb0", "center")
