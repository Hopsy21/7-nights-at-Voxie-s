extends RefCounted
## Custom Night ve stylu jedničky: portréty, AI 0–40, přepínače a předvolby s hvězdami.
## Stejný soubor používají hry 2, 3 a 4; každá předá jen svoje postavy, přepínače a předvolby (C).
## C = {CU, chars: [[klíč, jméno, obrázek, děsivý obrázek nebo ""]], tog: [[popis, klíč]], presets: [[jméno, {…}]],
##      save: Callable, star: klíč hvězd, start: Callable, back: Callable, on: barva zapnutého}

const MAX := 40
static var _tex := {}

static func tex(p: String) -> Texture2D:
	if not _tex.has(p): _tex[p] = load(p)
	return _tex[p]

static func _h(x: float) -> float:
	return fposmod(sin(x * 91.7 + 17.3) * 43758.5453, 1.0)

static func diff(v: int) -> Array:
	if v <= 0: return ["OFF", "#777777"]
	if v <= 6: return ["EASY", "#5ff27a"]
	if v <= 14: return ["MEDIUM", "#ffe46b"]
	if v <= 24: return ["MED-HARD", "#ff9b3b"]
	if v <= 32: return ["HARD", "#ff3b3b"]
	return ["EXTREME", "#ff1f9e"]

## která předvolba odpovídá nastaveným číslům (0 = CUSTOM)
static func match_preset(CU: Dictionary, P: Array) -> int:
	for i in range(1, P.size()):
		var ok := true
		for k in P[i][1]:
			if int(CU.get(k, 0)) != int(P[i][1][k]): ok = false
		if ok: return i
	return 0

## po výhře: hvězda za předvolbu
static func win(game, CU: Dictionary, P: Array, star: String) -> void:
	var i := match_preset(CU, P)
	if i > 0:
		var s: Dictionary = game.st_get(star, {})
		s[str(i)] = true
		game.st_set(star, s)

static func draw(h, game, t: float, C: Dictionary) -> void:
	var CU: Dictionary = C.CU
	var P: Array = C.presets
	var touch = func():
		C.save.call()
		game.audio.sfx("click")
	h.rect(0, 0, h.HW, h.HH, Color(0, 0, 0, 0.82))
	h.vhs_title("CUSTOMIZE NIGHT", 40, 70, 46)
	h.txt("NIGHT 8 · 12 AM – 6 AM", 44, 100, 16, C.on)
	var stars: Dictionary = game.st_get(C.star, {})
	h.txt("★ " + str(stars.size()) + "/" + str(P.size() - 1), h.HW - 30, 230, 26, "#ffd84a", "right")
	var N: int = C.chars.size()
	var x0 := 120.0 if N == 4 else 170.0
	var step := 270.0 if N == 4 else 350.0
	var on := Color(C.on)
	for i in N:
		var c: Array = C.chars[i]
		var k: String = c[0]
		var lv: int = int(CU.get(k, 0))
		var kk := lv / 40.0
		var x := x0 + i * step
		var y := 118.0
		var W := 230.0
		h.rect(x - 4, y - 4, W + 8, W + 8, Color(on.r * 0.55, on.g * 0.55, on.b * 0.55, 0.35 + 0.4 * kk))
		h.rect(x, y, W, W, "#05010a")
		# portrét žije: dýchá, cuká se, probliká do děsivé verze (víc s vyšší AI)
		var ph := floorf(t * 9.0 + i * 7.0)
		var creepy: bool = lv > 0 and _h(ph) < 0.025 + kk * 0.16
		var tx: Texture2D = tex(c[3] if creepy and c[3] != "" else c[2])
		var ts := Vector2(tx.get_size())
		var sq := minf(ts.x, ts.y)
		var src := Rect2((ts.x - sq) / 2, (ts.y - sq) / 2, sq, sq)
		if creepy and c[3] == "":
			src = src.grow(-sq * 0.16)
		var jit := Vector2(_h(ph * 1.3) - 0.5, _h(ph * 2.1) - 0.5) * (2.0 + kk * 12.0) if lv > 0 else Vector2.ZERO
		var br := sin(t * (1.2 + kk * 2.5) + i) * (0.015 + kk * 0.03)
		var mod := Color(1, 1, 1) if lv > 0 else Color(0.25, 0.22, 0.3)
		if lv > 0 and _h(ph * 3.7) < 0.08 + kk * 0.1 or creepy and c[3] == "":
			mod = Color(1.4, 0.6, 0.6)
		# přiblížení místo zvětšení, ať obrázek nepřeteče rámeček
		src = src.grow(-sq * (0.045 + br * 0.5))
		src.position -= jit * sq / W * 0.5
		if creepy or (lv > 0 and _h(ph * 5.3) < kk * 0.12):
			for sl in 4:
				var off := (_h(ph + sl * 3.1) - 0.5) * 26.0 * (0.4 + kk)
				h.draw_texture_rect_region(tx, Rect2(x + off, y + sl * W / 4, W, W / 4), Rect2(src.position.x, src.position.y + sl * src.size.y / 4, src.size.x, src.size.y / 4), mod)
		else:
			h.draw_texture_rect_region(tx, Rect2(x, y, W, W), src, mod)
		h.draw_texture_rect(h.noise_frames[randi() % 5], Rect2(x, y, W, W), false, Color(1, 1, 1, 0.08 + kk * 0.2))
		for sl2 in range(0, int(W), 4):
			h.rect(x, y + sl2, W, 1, Color(0, 0, 0, 0.25))
		h.draw_rect(Rect2(x, y, W, W), h.C(C.on if creepy else "#d8d8d8"), false, 2.0)
		var ns := 22.0
		while h.tw(c[1], ns) > step - 14: ns -= 1
		h.vhs_text(c[1], x + W / 2, y + W + 34, ns, "center")
		var ry := y + W + 48
		for bb in [[x + 10, -1, "<"], [x + W - 60, 1, ">"]]:
			var id: String = "cn_" + k + str(bb[1])
			h.rect(bb[0], ry, 50, 46, Color(0.98, 0.98, 0.98, 0.98) if h.hover_btn == id else Color(0.85, 0.85, 0.85, 0.8))
			h.txt(bb[2], bb[0] + 25, ry + 34, 28, "#000000", "center")
			var dir: int = bb[1]
			h.add_btn(bb[0] - 6, ry - 4, 62, 54, id, func():
				CU[k] = clampi(int(CU.get(k, 0)) + dir * (5 if Input.is_key_pressed(KEY_SHIFT) else 1), 0, MAX)
				CU.preset = match_preset(CU, P)
				touch.call())
		h.txt(str(lv), x + W / 2, ry + 36, 34, "#ffffff", "center")
		var d = diff(lv)
		h.txt(d[0], x + W / 2, ry + 72, 15, d[1], "center")
	# přepínače
	var gx := 120.0
	for g in C.tog:
		var k2: String = g[1]
		var o := int(CU.get(k2, 0)) == 1
		var id2 := "cnt_" + k2
		h.rect(gx, 510, 330, 40, Color(on.r * 0.2, on.g * 0.2, on.b * 0.2, 0.85 if h.hover_btn == id2 else 0.55))
		h.draw_rect(Rect2(gx, 510, 330, 40), h.C(C.on if o else "#777777"), false, 2.0)
		h.rect(gx + 10, 520, 20, 20, C.on if o else "#333333")
		h.txt(g[0], gx + 42, 537, 17, "#ffffff")
		h.add_btn(gx, 510, 330, 40, id2, func():
			CU[k2] = 0 if o else 1
			touch.call())
		gx += 350
	h.txt("(0-6) EASY    (7-14) MEDIUM    (15-24) MED-HARD    (25-32) HARD    (33-40) EXTREME", 635, 586, 19, "#e8e8e8", "center")
	# předvolby s hvězdami
	var pi: int = clampi(int(CU.get("preset", 0)), 0, P.size() - 1)
	var star_c = "#ffd84a" if stars.has(str(pi)) else "#3a3a3a"
	h.txt("★", 330, 662, 46, star_c, "center")
	h.txt("★", 950, 662, 46, star_c, "center")
	for pb in [[380.0, -1, "<"], [850.0, 1, ">"]]:
		var idp: String = "cnp" + str(pb[1])
		h.rect(pb[0], 624, 50, 50, "#ffb15c" if h.hover_btn == idp else "#ff8a1f")
		h.txt(pb[2], pb[0] + 25, 660, 30, "#ffffff", "center")
		var pd: int = pb[1]
		h.add_btn(pb[0] - 6, 618, 62, 62, idp, func():
			var ni: int = posmod(pi + pd, P.size())
			CU.preset = ni
			for kk2 in P[ni][1]:
				CU[kk2] = P[ni][1][kk2]
			touch.call())
	h.txt(P[pi][0], 640, 662, 34, "#ffffff", "center")
	h.big_btn(40, 650, 200, 58, "< BACK", "back", C.back, true, 24)
	h.big_btn(h.HW - 260, 640, 220, 68, "READY", "startc", C.start, true, 34)
	h.vhs_osd(game.scene_t)
