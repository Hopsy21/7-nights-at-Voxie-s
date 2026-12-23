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
	sb.set_corner_radius_all(int(r))
	sb.anti_aliasing = true
	if stroke != null:
		sb.border_color = C(stroke)
		sb.set_border_width_all(int(lw))
		sb.draw_center = fill != null
	draw_style_box(sb, Rect2(x, y, w, h))

const EN = preload("res://scripts/en.gd")
func tw(s: String, size: float) -> float:
	return font.get_string_size(EN.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x

func txt(s: String, x: float, y: float, size: float, col, align := "left") -> void:
	s = EN.t(s)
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
	var c = Color(col)
	rr(x, y, w, h, 12, (c.darkened(0.35) if hover_btn == id else Color(c.r * 0.25, c.g * 0.2, c.b * 0.3, 0.5)) if on else Color(1, 1, 1, 0.05), c if on else Color("#444444"), 2)
	while size > 9 and tw(label, size) > w - 14:
		size -= 1
	txt(label, x + w / 2, y + h / 2 + size * 0.36, size, "#ffffff" if on else "#666666", "center")
	if on:
		add_btn(x, y, w, h, id, cb)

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
	match game.S:
		"loading": rect(0, 0, HW, HH, "#000000")
		"menu": draw_menu(t)
		"custom": draw_custom(t)
		"intro": draw_intro()
		"mini": game.mini.draw(self)
		"build": draw_build(t)
		"end": draw_finale(t)
		"extras": draw_extras(t)
		"devmenu": draw_devmenu(t)
		"d4", "d7":
			vignette(1.0)
			if game.G.flash > 0:
				rect(0, 0, HW, HH, Color(1, 1, 1, game.G.flash * 1.6))
			noise(0.06 + (0.3 if game.G.d7 == 3 else 0.0))
			if game.S == "d7" and game.G.d7 == 3:
				rect(0, 0, HW, HH, Color(0, 0, 0, clampf(game.G.d7t / 0.9, 0, 1)))
			subs()
			btn(HW - 220, 24, 196, 44, "PŘESKOČIT ▶", "d7skip", func():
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

func draw_menu(t: float) -> void:
	# tmavý přechod vlevo, pokoj zůstane vidět
	for i in 16:
		rect(i * 40, 0, 40, HH, Color(0.02, 0.0, 0.05, 0.86 * (1.0 - i / 16.0)))
	noise(0.05 + (0.2 if randf() < 0.02 else 0.0))
	scanlines()
	vignette(0.7)
	txt("7 NIGHT'S AT", 60, 104, 36, "#e8d0ff")
	neon("VOXIE'S 4", 60, 182, 82, "#a050ff", 16, "left")
	neon("NIGHTMARE", 64, 232, 32, "#ff3060", 12, "left")
	txt("Ema, spring 1997. A storm outside. Something inside.", 64, 268, 16, "#cfc4dc")
	var un: int = game.st_get("v4_night", 1)
	game.menu_night = mini(game.menu_night, un)
	btn(60, 300, 400, 60, "▶ PLAY NIGHT " + str(game.menu_night), "play", func(): game.start_night(game.menu_night), true, 24)
	for i in range(1, 8):
		var n = i
		btn(60 + (i - 1) * 57.5, 372, 55, 46, (str(i) if i <= un else "🔒"), "n" + str(i), func():
			game.menu_night = n
			game.audio.sfx("click"), i <= un, 18, "#ffe46b" if i == game.menu_night else "#a878ff")
	var cn_on: bool = game.st_get("v4_end", false)
	btn(60, 430, 400, 48, "CUSTOM NIGHT" if cn_on else "🔒 CUSTOM NIGHT (beat night 7)", "cn", func():
		game.open_custom(), cn_on, 19, "#ff4a5a")
	btn(60, 488, 195, 44, "★ EXTRAS", "ex", game.start_extras, true, 17)
	btn(265, 488, 195, 44, "🛠 DEV", "dev", func():
		game.S = "devmenu"
		game.scene_t = 0.0, true, 17, "#ffb030")
	if game.st_get("v4_end", false):
		var cb: int = game.st_get("v4_cn_best", 0)
		txt("★ All 7 nights survived" + (" · Custom Night best " + str(cb) + "/60" if cb > 0 else ""), 64, 556, 16, "#ffe46b")
	var L = ["🔦 Door, window, closet: shine your light at them until they back off.", "♪ DJ Rewind is no friend. Get under the bed before the lullaby stops!", "👂 Breathing behind you? Under the bed. Light off. Don't come out early.", "★ Survive until 6 AM."]
	for i in L.size():
		txt(L[i], 64, 590 + i * 28, 16, "#e8def4")
	txt("v2.1.0", HW - 24, 700, 14, "#8a80a0", "right")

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
	txt(clock_s(), HW - 24, 56, 44, "#ffffff", "right")
	txt(nname(), HW - 24, 84, 18, "#b080ff", "right")
	# baterka
	rr(24, 24, 220, 24, 6, "#111111")
	var bc = "#ff4040" if G.batLock else ("#ffe46b" if G.bat > 30 else "#ff9040")
	rect(27, 27, 214 * G.bat / 100.0, 18, bc)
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
	rr(HW / 2 - 270, by, 260, 86, 14, Color(1, 0.9, 0.5, 0.35) if lit_on else Color(0.15, 0.1, 0.2, 0.55), "#ffe46b", 3)
	txt("🔦 HOLD = LIGHT", HW / 2 - 140, by + 52, 20, "#ffffff", "center")
	add_btn(HW / 2 - 270, by, 260, 86, "light", func(): pass)
	btn(HW / 2 + 10, by, 260, 86, "▲ GET OUT" if G.hiding else "▼ UNDER THE BED", "hide", func(): game.set_hide(not G.hiding), true, 20, "#ff6088" if warn != "" and not under else "#a878ff")
	if game.DEV.god:
		btn(HW - 200, 100, 80, 40, "🛠 +1h", "dh", func(): G.t = minf(G.t + game.HOUR, game.HOUR * 6 - 0.5), true, 13, "#ffb030")
		btn(HW - 112, 100, 88, 40, "🛠 6 AM", "d6", func(): G.t = game.HOUR * 6, true, 13, "#ffb030")
	if not has_touch():
		txt("A/D or ←/→ turn · SPACE or F hold light · E bed", HW / 2, by - 14, 13, "#8a80a0", "center")
	subs()

func subs() -> void:
	var l = game.line
	if l == null:
		return
	var h = 58
	rr(HW / 2 - 360, HH - 190, 720, h, 10, Color(0.05, 0.0, 0.08, 0.75), Color(0.8, 0.5, 1.0, 0.5), 1)
	var nm = {"E": ["Ema", "#ffb0d8"], "D": ["Hollow Bunny", "#ffe46b"], "H": ["???", "#ff4060"], "NV": ["Nightmare Voxie", "#ff5040"], "NB": ["Nightmare Hollow Bunny", "#ffe46b"], "DN": ["Dark Nighttime", "#ff4030"], "DJ": ["DJ Rewind", "#c090ff"], "F": ["Mr. Vojtech", "#9fd0ff"], "G": ["D.", "#c0c0c0"], "K": ["Pan Kroupa", "#ffb060"]}.get(l.who, ["", "#ffffff"])
	txt(nm[0], HW / 2 - 344, HH - 172, 14, nm[1])
	var ls = wrapt(EN.t(l.t), 680, 20)
	for i in ls.size():
		var o = Vector2(randf_range(-2, 2), randf_range(-2, 2)) if l.who == "H" else Vector2.ZERO
		txt(ls[i], HW / 2 + o.x, HH - 148 + i * 24 + o.y, 20, "#ffffff" if l.who != "H" else "#ffc0c8", "center")

func draw_scare(t: float) -> void:
	if game.scene_t < 0.08:
		rect(0, 0, HW, HH, "#ffffff")
	noise(0.12 + randf() * 0.12)
	if game.scene_t > 1.6:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf((game.scene_t - 1.6) / 0.8, 0, 1)))

func draw_end(kind: String) -> void:
	var G = game.G
	rect(0, 0, HW, HH, "#000000")
	noise(0.05)
	if kind == "win":
		txt("6:00 AM", HW / 2, 270, 96, "#ffffff", "center")
		txt("The alarm clock rings. Ema wakes up in her bed.", HW / 2, 330, 22, "#ffb0d8", "center")
		txt("\"It's morning. It was just a dream.\"", HW / 2, 366, 20, "#cccccc", "center")
		if G.custom:
			var c = game.CUSTOM
			txt("Voxie " + str(c.vox) + " · Hollow Bunny " + str(c.bun) + " · Dark Nighttime " + str(c.dn), HW / 2, 400, 18, "#ff8090", "center")
			if c.vox + c.bun + c.dn >= 60:
				txt("★ 20 / 20 / 20 ★", HW / 2, 160, 34, "#ffe46b", "center")
			btn(HW / 2 - 160, 430, 320, 56, "CUSTOM NIGHT", "next", func(): game.open_custom(), true, 22)
		elif G.night < 7:
			btn(HW / 2 - 160, 430, 320, 56, "▶ NIGHT " + str(G.night + 1), "next", func(): game.start_night(G.night + 1), true, 22)
		btn(HW / 2 - 160, 500, 320, 48, "MENU", "menu", game.to_menu, true, 18)
	else:
		scanlines()
		neon("GAME OVER", HW / 2, 262, 76, "#ff2850", 16)
		var why = {"vox": "Nightmare Voxie got in. Shine your light at the door and window.", "bun": "Nightmare Hollow Bunny found you.", "dn": "Dark Nighttime found you. Get under the bed before DJ Rewind changes."}[G.dead_by]
		if G.dead_by == "bun":
			why += " Under the bed when he breathes behind you." if G.bun.side == "behind" else " Shine your light at him."
		txt(why, HW / 2, 330, 21, "#dddddd", "center")
		txt(nname() + " · " + clock_s(), HW / 2, 366, 18, "#b080ff", "center")
		btn(HW / 2 - 160, 420, 320, 56, "↻ TRY AGAIN", "retry", func(): game.start_custom() if G.custom else game.start_night(G.night), true, 20)
		btn(HW / 2 - 160, 488, 320, 48, "MENU", "menu", game.to_menu, true, 18)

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
	neon("THE END", HW / 2, 430, 84, "#a050ff", 18)
	txt("7 NIGHT'S AT VOXIE'S", HW / 2, 490, 22, "#ffe46b", "center")
	restore_()
	if st > 3.0:
		btn(HW / 2 - 130, 560, 260, 50, "MENU", "menu", game.to_menu, true, 18)

func draw_build(t: float) -> void:
	var B = game.build
	vignette(0.7 + (0.4 if B.ph >= 2 else 0.0))
	txt("1997 · Dílna herny Voxie's" if B.ph < 2 else "1997 · Uvnitř Cocoy", 20, 30, 15, "#e0b0ff")
	var g = B.goal()
	if g != "":
		rr(HW / 2 - 300, 16, 600, 38, 8, Color(0, 0, 0, 0.6), "#d088ff", 1)
		txt(g, HW / 2, 42, 17, "#ffffff", "center")
		txt("Parts: " + str(B.step) + " / 4", HW - 24, 84, 16, "#ffe46b", "right")
	if B.ph == 2:
		noise(0.08 + (0.25 if randf() < 0.08 else 0.0))
	if B.ph == 3:
		rect(0, 0, HW, HH, Color(0, 0, 0, clampf(B.pt / 1.2, 0, 1)))
		save_()
		alpha = clampf(B.pt - 1.0, 0, 1)
		txt("Cocoa, 1997.", HW / 2, 320, 34, "#ffb0d8", "center")
		txt("První den, kdy ji D. sestavil, se v ní probudila Ema.", HW / 2, 370, 20, "#dddddd", "center")
		restore_()
	subs()
	if B.ph == 0:
		var by = HH - 104
		for b in [["◀", "ml", 24], ["▶", "mr", 160]]:
			rr(b[2], by, 120, 80, 12, Color(0.2, 0.1, 0.3, 0.55), "#d088ff", 2)
			txt(b[0], b[2] + 60, by + 52, 34, "#ffffff", "center")
			add_btn(b[2], by, 120, 80, b[1], func(): pass)
		btn(HW - 170, by, 146, 80, "✋", "ma", B.act, true, 30)
	btn(HW - 170, 20, 150, 40, "PŘESKOČIT ▶", "bskip", func(): B.done = true, true, 14)

# ---------------------------------------------------------------- Extras a Dev
func draw_extras(t: float) -> void:
	rect(0, 0, 520, HH, Color(0.03, 0.0, 0.06, 0.85))
	txt("★ EXTRAS", 40, 64, 34, "#d088ff")
	btn(40, 84, 150, 40, "CHARACTERS", "pch", func(): game.ex_page = "chars", true, 15, "#ffe46b" if game.ex_page == "chars" else "#d088ff")
	btn(200, 84, 260, 40, "MINIGAMES AND SCENES", "psc", func(): game.ex_page = "scenes", true, 15, "#ffe46b" if game.ex_page == "scenes" else "#d088ff")
	if game.ex_page == "chars":
		var E = game.EX[game.ex_i]
		txt(E[0], 40, 170, 26, "#ffffff")
		txt(E[1], 40, 198, 15, "#e0b0ff")
		var ls = wrapt(E[2], 440, 16)
		for i in ls.size():
			txt(ls[i], 40, 236 + i * 24, 16, "#dddddd")
		for i in game.EX.size():
			var k = i
			btn(40 + (i % 2) * 220, 484 + int(i / 2) * 52, 210, 44, game.EX[i][0], "e" + str(i), func(): game.ex_i = k, true, 13, "#ffe46b" if i == game.ex_i else "#d088ff")
	else:
		rect(0, 0, HW, HH, Color(0.03, 0.0, 0.06, 0.85))
		txt("★ EXTRAS · MINIGAMES AND SCENES", 40, 64, 30, "#d088ff")
		btn(40, 84, 150, 40, "CHARACTERS", "pch", func(): game.ex_page = "chars", true, 15)
		var L = [["Night 1 · The show", "show"], ["Night 2 · Hide and seek", "hide"], ["Night 3 · The pipes", "tubes"], ["Before night 4 · Hollow Bunny", "d4"], ["Night 4 · Drawing", "rewind"], ["Night 5 · Out of order", "shutdown"], ["Night 6 · The car", "car"], ["Before night 7 · Your fault", "d7"], ["Night 7 · The ball pit", "pit"], ["D. builds Cocoa", "build"], ["Ten candles", "tenth"]]
		for i in L.size():
			var k: String = L[i][1]
			btn(40 + (i % 3) * 300, 142 + int(i / 3) * 58, 288, 50, L[i][0], "sc" + str(i), func(): play_scene(k), true, 15)
		# tajné minihry a roztržená fotka
		var P: Array = game.st_get("v4_pieces", [])
		var tape: bool = game.st_get("v4_tape", false)
		txt("SECRETS   " + str(P.size()) + " / 5", 40, 410, 24, "#ffe46b")
		txt("Something in Ema's room wants to be touched. Three times.", 40, 436, 15, "#b0a0c0")
		var Z = [["Nine candles", "birthday"], ["The dollhouse", "dollhouse"], ["Plush Cocoa", "plush"], ["The partner", "partner"], ["The key", "key"]]
		for i in 5:
			var k: String = Z[i][1]
			var on = P.has(float(i)) or P.has(i)
			btn(40 + i * 180, 452, 172, 46, Z[i][0] if on else "???", "se" + str(i), func(): game.start_mini(k, true), on, 14, "#ffe46b")
			rr(40 + i * 180, 508, 172, 92, 4, Color("#f4efe2") if on else Color(0.1, 0.08, 0.14), "#5a4a6a", 1)
			if on:
				var tx: Texture2D = game.mini.T("i_plush") if i == 1 else game.mini.still(["ema", "", "father", "d", "hollow"][i])
				var r = minf(140.0 / tx.get_width(), 84.0 / tx.get_height())
				draw_texture_rect(tx, Rect2(126 + i * 180 - tx.get_width() * r / 2, 512, tx.get_width() * r, tx.get_height() * r), false)
			else:
				txt("?", 126 + i * 180, 566, 34, "#4a3a5a", "center")
		btn(260, 652, 200, 48, "Side B" if tape else "??? 20/20/20", "tp", func(): game.start_mini("tape", true), tape, 15, "#c090ff")
		var gd = tape and P.size() >= 5
		btn(480, 652, 300, 48, "★ GOOD NIGHT, EMA" if gd else "5 pieces + sticky tape", "gd", func(): game.start_mini("goodnight", true), gd, 15, "#ffe46b")
	btn(40, 652, 200, 48, "◀ MENU", "back", game.to_menu, true, 16)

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
const CN := [["vox", "NIGHTMARE VOXIE", "Door and window. Use your light.", "#ff5040"], ["bun", "NIGHTMARE HOLLOW BUNNY", "Closet, or right behind you.", "#ffe46b"], ["dn", "DARK NIGHTTIME", "Pretends to be DJ Rewind.", "#c090ff"]]
func ai_name(v: int) -> String:
	return "OFF" if v == 0 else ("EASY" if v < 6 else ("NORMAL" if v < 11 else ("HARD" if v < 16 else ("EXTREME" if v < 20 else "NIGHTMARE"))))
func draw_custom(t: float) -> void:
	var CU = game.CUSTOM
	rect(0, 0, HW, HH, Color(0.03, 0.0, 0.06, 0.80))
	noise(0.05)
	scanlines()
	neon("CUSTOM NIGHT", HW / 2, 74, 50, "#ff3050", 14)
	for i in 3:
		var c = CN[i]
		var k: String = c[0]
		var x = 100 + i * 370.0
		var v: int = CU[k]
		rr(x, 104, 340, 420, 16, Color(0.08, 0.03, 0.12, 0.92), c[3], 3)
		draw_texture_rect(portraits[k], Rect2(x + 12, 116, 316, 224), false, Color(1, 1, 1, alpha) if v > 0 else Color(0.25, 0.25, 0.3, alpha))
		txt(c[1], x + 170, 370, 19, "#ffffff", "center")
		txt(c[2], x + 170, 394, 14, "#c8bcd8", "center")
		btn(x + 14, 412, 76, 70, "◀", "cm" + k, func():
			CU[k] = maxi(0, CU[k] - 1)
			game.audio.sfx("click"), v > 0, 26, c[3])
		txt(str(v), x + 170, 452, 46, c[3], "center")
		txt(ai_name(v), x + 170, 480, 15, c[3], "center")
		btn(x + 250, 412, 76, 70, "▶", "cp" + k, func():
			CU[k] = mini(20, CU[k] + 1)
			game.audio.sfx("click"), v < 20, 26, c[3])
		rect(x + 20, 498, 300, 10, Color(1, 1, 1, 0.12))
		rect(x + 20, 498, 15.0 * v, 10, c[3])
	var P = [["ALL OFF", [0, 0, 0]], ["ALL 5", [5, 5, 5]], ["ALL 10", [10, 10, 10]], ["PUPPET SHOW", [0, 0, 20]], ["20 / 20 / 20", [20, 20, 20]]]
	for i in P.size():
		var q = P[i][1]
		btn(100 + i * 218, 540, 208, 46, P[i][0], "pr" + str(i), func():
			CU.vox = q[0]
			CU.bun = q[1]
			CU.dn = q[2]
			game.audio.sfx("click"), true, 16, "#ffe46b" if CU.vox == q[0] and CU.bun == q[1] and CU.dn == q[2] else "#a878ff")
	btn(100, 616, 220, 60, "◀ MENU", "back", game.to_menu, true, 20)
	btn(HW - 460, 616, 360, 60, "▶ START", "go", game.start_custom, true, 26, "#ff4a5a")

func draw_devmenu(t: float) -> void:
	rect(0, 0, HW, HH, Color(0.03, 0.0, 0.06, 0.92))
	txt("🛠 DEV", 60, 80, 40, "#ffb030")
	var on: bool = game.DEV.god
	btn(60, 120, 420, 54, ("☑ " if on else "☐ ") + "😇 GOD MODE (nothing kills you, endless battery)", "dgod", func(): game.DEV.god = not game.DEV.god, true, 15, "#ffe46b" if on else "#ffb030")
	btn(60, 186, 420, 54, "🔓 Unlock all 7 nights", "dunl", func():
		game.st_set("v4_night", 7)
		game.st_set("v4_end", true)
		game.audio.sfx("chime", 0.5), true, 16, "#ffb030")
	txt("In game: 🛠 buttons top right = +1 hour / finish the night.", 60, 290, 15, "#cccccc")
	btn(60, 652, 200, 48, "◀ MENU", "back", game.to_menu, true, 16)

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
	if game.S == "play":
		drag = {"id": id, "x": p.x, "y": p.y, "p": p}
func _move(id: int, p: Vector2) -> void:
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
