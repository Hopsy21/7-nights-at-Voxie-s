extends Node
## Společné pro všechny čtyři díly (soubor je v každém stejný, liší se jen `part`):
## achievementy, kousky Eminy kresby, vzácné události a české titulky.
const CRAYON := ["#e23b3b", "#f28c28", "#f5d63d", "#46b04a", "#3d7fe0", "#9a4fd0"]
## pořadí pastelek pod hotovou kresbou v dílech 1–3; zadává se ve 4. dílu
const CODES := {1: [4, 2, 0, 3], 2: [5, 1, 3, 4], 3: [3, 0, 5, 2]}
const TITLE := {1: "DAD & ME", 2: "THE NIGHT IT BURNED", 3: "THE BOY BEHIND THE DOOR", 4: "HOME"}
## kousky: [od které noci, kamera nebo pohled, místo, normála, nápověda]
const PIECES := {
	1: [[1, "3", Vector3(25.664, 0.014, -15.808), Vector3.UP, "NIGHT 1 · ARCADE 1997"], [2, "9", Vector3(4.735, 0.014, -2.89), Vector3.UP, "NIGHT 2 · EAST HALL"],
		[4, "4", Vector3(-16.702, 2.601, 1.138), Vector3(-0.056, -0.07, -0.996), "NIGHT 4 · PARTS & SERVICE"], [5, "2", Vector3(13.115, 2.963, 3.051), Vector3.RIGHT, "NIGHT 5 · KITCHEN & DINING"]],
	2: [[1, "3", Vector3(25.36, 0.58, -13.876), Vector3(0.744, 0.111, -0.659), "NIGHT 1 · ARCADE"], [2, "6", Vector3(-16.913, 1.825, -14.143), Vector3(-0.24, 0.171, -0.956), "NIGHT 2 · RESTROOMS"],
		[4, "4", Vector3(-15.712, 2.676, 1.077), Vector3(-0.056, -0.07, -0.996), "NIGHT 4 · PARTS & SERVICE"], [5, "7", Vector3(-25.091, 2.825, -8.255), Vector3.BACK, "NIGHT 5 · CORRIDOR"]],
	3: [[1, "02", Vector3(-7.126, 0.445, -4.285), Vector3.BACK, "NIGHT 1 · EXHIBIT: ARCADE"], [2, "11", Vector3(14.306, 0.441, 2.79), Vector3.BACK, "NIGHT 2 · BALL PIT"],
		[4, "12", Vector3(-5.779, 2.215, -15.915), Vector3.BACK, "NIGHT 4 · COSTUME WORKSHOP"], [5, "07", Vector3(1.816, 2.826, -13.915), Vector3.BACK, "NIGHT 5 · ARCHIVE"]],
	4: [[1, "closet", Vector3(1.95, 1.93, -2.485), Vector3.BACK, "NIGHT 1 · THE CLOSET SIDE"], [2, "door", Vector3(-2.27, 0.62, -0.95), Vector3.RIGHT, "NIGHT 2 · BY THE DOOR"],
		[4, "back", Vector3(0.2, 1.95, 2.715), Vector3.FORWARD, "NIGHT 4 · BY THE BED"], [6, "window", Vector3(2.285, 1.83, 1.95), Vector3.LEFT, "NIGHT 6 · BY THE WINDOW"]]}
## vzácné události: kdo se může objevit a kde
const WHO := {
	1: [["duch_emy", 1.25, "ghost"], ["D_nav3os", 1.8, ""], ["cocoa", 1.45, "shadow"]],
	2: [["duch_emy", 1.25, "ghost"], ["D_nav3os", 1.8, ""], ["pre_cocoa", 1.45, ""]],
	3: [["duch_emy", 1.25, "ghost"], ["duch_vojtecha", 1.8, "ghost"], ["tomas_nav3os", 1.3, ""]],
	4: [["cocoa_dw", 1.45, ""], ["tomas_nav3os", 1.25, ""], ["pan_vojtech_nav4os", 1.8, "shadow"]]}
const SPOT := {
	1: {"1B": Vector3(-3.91, 0, -14.46), "2": Vector3(17.02, 0, 0.80), "3": Vector3(25.66, 0, -15.81), "6": Vector3(-13.36, 0, -14.42), "7": Vector3(-22.82, 0, -7.24), "8": Vector3(-4.0, 0, -3.2), "9": Vector3(4.18, 0, -3.53)},
	2: {"1B": Vector3(-2.25, 0, -14.72), "2": Vector3(16.33, 0, 1.68), "6": Vector3(-13.59, 0, -14.07), "7": Vector3(-21.82, 0, -6.56), "8": Vector3(-4.12, 0, -2.58), "9": Vector3(4.12, 0, -2.65)},
	3: {"01": Vector3(-9.4, 0, 5.86), "02": Vector3(-8.72, 0, -1.96), "03": Vector3(-4.35, 0, -2.35), "04": Vector3(1.11, 0, -2.42), "05": Vector3(7.34, 0, -4.15), "06": Vector3(8.03, 0.1, 3.05), "09": Vector3(12.23, 0, 3.34), "10": Vector3(-17.58, 0, -1.38), "11": Vector3(13.04, 0, 1.55), "12": Vector3(-6.47, 0, -11.73)},
	4: {"window": Vector3(2.95, 0.12, 0.12), "back": Vector3(0.1, 0, 2.35), "door": Vector3(-1.9, 0, -1.15)}}
const RARE_CHANCE := 0.28      # kolik nocí nějakou událost vůbec dostane
const ACH_ALL := {
	"first": ["FIRST SHIFT", "Survive Night 1."], "week": ["SEVEN NIGHTS", "Survive all seven nights."],
	"scare": ["SAY CHEESE", "Get caught for the first time."], "nocam": ["BLIND FAITH", "Survive a night without opening the cameras."],
	"nodoor": ["OPEN HOUSE", "Survive a night without closing a single door."], "low": ["LAST DROP", "Reach 6 AM with less than 5 % power."],
	"free": ["SET HIM FREE", "Find the secret ending."], "photos": ["FAMILY ALBUM", "Give Voxie all three photos."],
	"heart": ["LIGHTS OUT", "Put out the heart of the arcade."], "sane": ["CLEAR HEAD", "Reach 6 AM with at least 80 % sanity."],
	"nopill": ["COLD TURKEY", "Survive a night without taking a pill."], "light": ["STEADY LIGHT", "Survive a night without draining the flashlight."],
	"torn": ["TORN PHOTO", "Find all five pieces of the photo."], "cn": ["OVERTIME", "Beat any Custom Night preset."],
	"cn40": ["4 × 40", "Beat Custom Night with everyone at level 40."], "rare": ["DID YOU SEE THAT?", "See something that should not be there."],
	"piece": ["SCRAP OF PAPER", "Find a piece of Ema's drawing."], "drawing": ["EMA'S DRAWING", "Put the whole drawing together."],
	"crayons": ["FULL BOX OF CRAYONS", "Enter the crayon codes from parts 1, 2 and 3."], "home": ["HOME", "See the hidden ending."]}
const ACH := {
	1: ["first", "week", "scare", "nocam", "nodoor", "low", "free", "cn", "cn40", "rare", "piece", "drawing"],
	2: ["first", "week", "scare", "nocam", "low", "photos", "heart", "cn", "cn40", "rare", "piece", "drawing"],
	3: ["first", "week", "scare", "nocam", "nodoor", "sane", "nopill", "cn", "cn40", "rare", "piece", "drawing"],
	4: ["first", "week", "scare", "light", "torn", "cn", "cn40", "rare", "piece", "drawing", "crayons", "home"]}

var game
var part := 1
var cz := {}
var cs_on := false
var toasts := []           # [nadpis, text, čas]
var nodes := []            # kousky ve scéně
var tex: Texture2D
var last_g = null          # G právě hrané noci
var run := {}              # co se během noci stalo
var poll := 0.0
var first_poll := true
var last_s := ""
var last_cam := ""
var seen_f := -10          # snímek, kdy byl naposledy vidět záběr kamery
var rare := {}             # {"who", "left", "t", "node"}
var burst := 0.0

func _ready() -> void:
	for p in PIECES[part]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.44, 0.32)
		m.mesh = q
		var i := nodes.size()
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.albedo_color = Color(0.72, 0.70, 0.64)
		mt.albedo_texture = _tex()
		mt.uv1_scale = Vector3(0.5, 0.5, 1)
		mt.uv1_offset = Vector3((i % 2) * 0.5, (i / 2) * 0.5, 0)
		m.material_override = mt
		m.visible = false
		game.add_child.call_deferred(m)
		var z: Vector3 = p[3].normalized()
		var x := (Vector3.UP if absf(z.y) < 0.8 else Vector3.BACK * -1.0).cross(z).normalized()
		m.transform = Transform3D(Basis(x, z.cross(x), z).rotated(z, [0.12, -0.2, 0.08, -0.1][i]), p[2])
		nodes.append(m)
	refresh_cs()

func _tex() -> Texture2D:
	if tex == null:
		tex = load("res://ui/ema_drawing.jpg")
	return tex

func S() -> String:
	return game.scene_ if part == 1 else game.S
func sfx(n: String) -> void:
	game.audio.sfx(n)

# ---------------------------------------------------------------- české titulky
func refresh_cs() -> void:
	cs_on = game.st_get("cs_subs", OS.get_locale_language() == "cs")
	if cs_on and cz.is_empty():
		cz = JSON.parse_string(FileAccess.get_file_as_string("res://data/cs.json"))
func flip_cs() -> void:
	game.st_set("cs_subs", not cs_on)
	refresh_cs()
	sfx("click")
func cs(s: String) -> String:
	return cz.get(s, s) if cs_on else s
## druhý řádek pod textem písničky (text se zpívá anglicky)
func cs_song(h, full: String, y: float) -> void:
	var k := full.strip_edges()
	if cs_on and cz.has(k):
		var w: float = h.tw(cz[k], 21)
		h.rect(h.HW / 2 - w / 2 - 14, y - 22, w + 28, 30, Color(0, 0, 0, 0.6))
		h.txt(cz[k], h.HW / 2, y, 21, "#d8d0e8", "center")

# ---------------------------------------------------------------- achievementy
func has(k: String) -> bool:
	return k in game.st_get("x_ach", [])
func unlock(k: String, silent := false) -> void:
	if not k in ACH[part] or has(k):
		return
	var a: Array = game.st_get("x_ach", []).duplicate()
	a.append(k)
	game.st_set("x_ach", a)
	if not silent:
		toast("ACHIEVEMENT UNLOCKED", _ach(k)[0])
func _ach(k: String) -> Array:
	if k == "cn40" and part in [2, 4]:
		return ["3 × 40", ACH_ALL[k][1]]
	return ACH_ALL[k]
func toast(a: String, b: String) -> void:
	toasts.append([a, b, 0.0])
	if toasts.size() == 1:
		sfx("chime")
func cheating() -> bool:
	return game.DEV.get("god", false) or game.DEV.get("freeze", false)
func levels() -> Array:
	var c: Dictionary = game.CUSTOM if part in [1, 4] else game.CUST
	return {1: ["v", "c", "s", "o"], 2: ["v", "c", "s"], 3: ["hare", "sv", "sd", "vx"], 4: ["vox", "bun", "dn"]}[part].map(func(k): return int(c.get(k, 0)))
## volá hra ve chvíli, kdy hráč dožije rána
func on_win() -> void:
	var G = game.G
	if G == null or cheating() or run.is_empty():
		return
	var custom: bool = G.get("custom", false) or G.night == 8
	if custom:
		if levels().min() >= 40:
			unlock("cn40")
	elif G.night == 1:
		unlock("first")
	if not run.cam:
		unlock("nocam")
	if not run.door:
		unlock("nodoor")
	if not run.pill:
		unlock("nopill")
	if not run.dark:
		unlock("light")
	if part == 1 and G.power < 5.0 or part == 2 and G.bat < 5.0:
		unlock("low")
	if part == 3 and G.san >= 80.0:
		unlock("sane")

## co se dá poznat z uložené hry (platí i pro hráče, kteří hru dohráli dřív)
func _from_save() -> void:
	var g = game
	var q := first_poll
	first_poll = false
	if g.st_get({1: "voxies_n7", 2: "v2_end", 3: "v3_end", 4: "v4_end"}[part], false):
		unlock("week", q)
		unlock("first", q)
	if g.st_get({1: "voxies_cn_stars", 2: "v2_cn_stars", 3: "v3_cn_stars", 4: "v4_cn_stars"}[part], {}).size() > 0:
		unlock("cn", q)
	if part == 1 and g.st_get("voxies_secret", false):
		unlock("free", q)
	if part == 2 and int(g.st_get("v2_end", 0)) == 5:
		unlock("heart", q)
	if part == 4 and g.st_get("v4_pieces", []).size() >= 5:
		unlock("torn", q)

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if S() == "loading":
		return
	for t in toasts.slice(0, 1):
		t[2] += dt
		if t[2] > 4.2:
			toasts.pop_front()
			if toasts.size():
				sfx("chime")
	poll -= dt
	if poll <= 0:
		poll = 1.0
		_from_save()
	var G = game.G
	var s := S()
	if s != last_s:
		last_s = s
		if s in ["scare", "collapse"] and not cheating():
			unlock("scare")
	if G == null:
		last_g = null
		run = {}
		_rare_end()
	elif not is_same(G, last_g):
		last_g = G
		run = {"cam": false, "door": false, "pill": false, "dark": false}
		last_cam = ""
		_rare_new()
	for i in nodes.size():
		nodes[i].visible = s == "play" and G != null and _piece_on(i)
	if s != "play" or G == null:
		if rare.get("node"):
			_rare_end()
		return
	match part:
		1: run.door = run.door or G.doorL or G.doorR
		2: if G.get("gave", false): unlock("photos")
		3:
			run.door = run.door or G.door or G.vent
			run.pill = run.pill or G.pillT > 0.0
		4: run.dark = run.dark or G.batLock
	burst = maxf(0.0, burst - dt)
	if Engine.get_process_frames() - seen_f > 3 and last_cam != "":
		last_cam = ""
		_rare_hide()
	if rare.get("node"):
		rare.t += dt
		if rare.t > 0.5 and not has("rare"):
			unlock("rare")
		if rare.t > rare.dur:
			_rare_hide()

# ---------------------------------------------------------------- kousky kresby
func pieces() -> Array:
	return game.st_get("x_pc", [])
func got(i: int) -> bool:
	for v in pieces():
		if int(v) == i:
			return true
	return false
func complete() -> bool:
	return pieces().size() >= 4
func _piece_on(i: int) -> bool:
	return not got(i) and int(game.G.night) >= PIECES[part][i][0]
func take(i: int) -> void:
	if got(i):
		return
	game.st_set("x_pc", pieces() + [i])
	sfx({1: "found", 2: "draw", 3: "draw", 4: "draw"}[part])
	toast("EMA'S DRAWING", "Piece %d of 4" % pieces().size())
	unlock("piece")
	if complete():
		toast("THE DRAWING IS WHOLE", "Look at it in Extras")
		unlock("drawing")

## volá HUD každý snímek, kdy je vidět záběr kamery (ve 4. dílu pohled do pokoje)
func view(h, r: Rect2, cam: Camera3D, id: String) -> void:
	seen_f = Engine.get_process_frames()
	if not run.is_empty():
		run.cam = true
	if id != last_cam:
		last_cam = id
		_rare_switch(id, cam)
	var vs: Vector2 = cam.get_viewport().get_visible_rect().size
	for i in nodes.size():
		if PIECES[part][i][1] != id or not nodes[i].visible:
			continue
		var p: Vector3 = nodes[i].global_position
		if cam.is_position_behind(p):
			continue
		var c: Vector2 = r.position + cam.unproject_position(p) / vs * r.size
		if not r.has_point(c):
			continue
		var gl := fmod(game.t_now + i, 3.2)      # občasný záblesk, ať se dá najít
		if gl < 0.5:
			var k := sin(gl / 0.5 * PI)
			var col := Color(1.0, 0.95, 0.7, k * 0.9)
			h.rect(c.x - 14 * k, c.y - 1, 28 * k, 2, col)
			h.rect(c.x - 1, c.y - 14 * k, 2, 28 * k, col)
		var ii := i
		h.add_btn(c.x - 38, c.y - 34, 76, 68, "xpiece", func(): take(ii))
	if burst > 0.0:
		if h.has_method("noise_rect"):
			h.noise_rect(burst * 1.6, r.position.x, r.position.y, r.size.x, r.size.y)
		else:
			h.noise(burst * 1.6)

# ---------------------------------------------------------------- vzácné události
func _rare_new() -> void:
	_rare_end()
	if randf() < RARE_CHANCE and not game.DEV.get("freeze", false):
		var w: Array = WHO[part].pick_random()
		ResourceLoader.load_threaded_request("res://models/%s.glb" % w[0])
		rare = {"who": w, "left": randi_range(5, 16)}
func _rare_switch(id: String, cam: Camera3D) -> void:
	_rare_hide()
	if not rare.has("left") or not SPOT[part].has(id):
		return
	rare.left -= 1
	if rare.left > 0:
		return
	if part == 4 and (game.G.dn.stage > 0 or game.G.vox.open > 0.0):
		return      # neplést se do útoku
	rare.erase("left")
	spawn(rare.who, SPOT[part][id], cam.global_position)
## postaví model na místo čelem ke kameře
func spawn(w: Array, pos: Vector3, eye: Vector3) -> void:
	var n := Node3D.new()
	var b: Node3D = load("res://models/%s.glb" % w[0]).instantiate()
	n.add_child(b)
	game.add_child(n)
	var bb := AABB()
	var first := true
	for m in b.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree():
			continue
		var a: AABB = m.global_transform * m.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
		if w[2] == "":
			continue
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color("#040406")
		var o = m.get_active_material(0)
		var small: bool = a.get_longest_axis_size() < 0.11
		if w[2] == "ghost":
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mt.albedo_color = Color(1, 1, 1, 0.95) if small else Color(0.62, 0.80, 1.0, 0.42)
		elif small and o is BaseMaterial3D and (o.emission_enabled or o.albedo_color.v > 0.7):
			mt.albedo_color = Color.WHITE
		m.material_override = mt
	var k: float = w[1] / maxf(0.01, bb.size.y)
	b.scale *= k
	b.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * k
	n.position = pos
	n.rotation.y = atan2(eye.x - pos.x, eye.z - pos.z)
	rare["node"] = n
	rare["t"] = 0.0
	rare["dur"] = randf_range(1.8, 3.4)
	burst = 0.35
	if part != 1:
		sfx("whisper")
func _rare_hide() -> void:
	if rare.get("node"):
		rare.node.queue_free()
		rare = {}
		burst = 0.45
func _rare_end() -> void:
	if rare.get("node"):
		rare.node.queue_free()
	rare = {}
	burst = 0.0

# ---------------------------------------------------------------- kreslení
func col() -> String:
	return {1: "#ff4fd8", 2: "#ff3030", 3: "#4de060", 4: "#b85cff"}[part]
func draw_toast(h) -> void:
	if toasts.is_empty():
		return
	var t: Array = toasts[0]
	var k := clampf(minf(t[2] * 4.0, (4.2 - t[2]) * 3.0), 0, 1)
	var w: float = maxf(320.0, h.tw(t[1], 22) + 110)
	var x: float = h.HW / 2 - w / 2
	var y := lerpf(-80.0, 18.0, 1.0 - pow(1.0 - k, 3))
	h.rect(x, y, w, 64, Color(0.02, 0.01, 0.04, 0.92))
	h.rect(x, y, 5, 64, col())
	h.draw_rect(Rect2(x, y, w, 64), h.C(Color(col())), false, 2.0)
	h.txt("★", x + 38, y + 44, 34, "#ffe46b", "center")
	h.txt(t[0], x + 70, y + 25, 13, "#c8c0d8")
	h.txt(t[1], x + 70, y + 50, 22, "#ffffff")

## stránka Extras → AWARDS
func page_awards(h) -> void:
	var L: Array = ACH[part]
	var n := 0
	for k in L:
		n += int(has(k))
	h.txt("%d / %d UNLOCKED" % [n, L.size()], 40, 116, 18, "#ffe46b")
	var w: float = (h.HW - 100) / 2
	for i in L.size():
		var a := _ach(L[i])
		var on := has(L[i])
		var x: float = 40 + (i % 2) * (w + 20)
		var y: float = 134 + (i / 2) * 92
		h.rect(x, y, w, 80, Color(0.04, 0.03, 0.06, 0.88))
		h.rect(x, y, 5, 80, col() if on else "#383838")
		h.draw_rect(Rect2(x, y, w, 80), h.C(Color(col()) if on else Color("#383838")), false, 1.5)
		h.txt("★" if on else "☆", x + 44, y + 54, 40, "#ffe46b" if on else "#4a4a4a", "center")
		h.txt(a[0], x + 84, y + 34, 21, "#ffffff" if on else "#8a8a8a")
		h.txt(a[1], x + 84, y + 60, 15, "#c8c0d8" if on else "#707070")

func _crayon(h, x: float, y: float, c: int, w := 26.0) -> void:
	var q := Color(CRAYON[c]) if c >= 0 else Color("#2a2a30")
	h.rect(x, y + 22, w, 66, q)
	h.rect(x, y + 34, w, 5, q.darkened(0.35))
	h.rect(x, y + 74, w, 5, q.darkened(0.35))
	h.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y + 22), Vector2(x + w - 3, y + 22), Vector2(x + w * 0.62, y + 2), Vector2(x + w * 0.38, y + 2)]), h.C(q))

## stránka Extras → DRAWING
func page_art(h) -> void:
	var iw := 620.0
	var ih := 450.0
	var x0 := 40.0
	var y0 := 112.0
	h.rect(x0 - 6, y0 - 6, iw + 12, ih + 12, Color(0.9, 0.86, 0.74, 0.16))
	var all := complete()
	for i in 4:
		var r := Rect2(x0 + (i % 2) * iw / 2, y0 + (i / 2) * ih / 2, iw / 2, ih / 2)
		if got(i):
			var ts := _tex().get_size()
			h.draw_texture_rect_region(_tex(), r, Rect2(Vector2(i % 2, i / 2) * ts / 2, ts / 2), Color(1, 1, 1, h.alpha))
		else:
			h.rect(r.position.x, r.position.y, r.size.x, r.size.y, Color(0.03, 0.02, 0.05, 0.9))
			h.txt("?", r.position.x + r.size.x / 2, r.position.y + 112, 64, "#4a4458", "center")
			h.txt(PIECES[part][i][4], r.position.x + r.size.x / 2, r.position.y + 150, 15, "#a89ec0", "center")
	if not all:
		h.rect(x0 + iw / 2 - 1, y0, 2, ih, Color(0, 0, 0, 0.6))
		h.rect(x0, y0 + ih / 2 - 1, iw, 2, Color(0, 0, 0, 0.6))
	var x := x0 + iw + 36
	var w: float = h.HW - x - 30
	h.vhs_title("EMA'S DRAWING", x, 142, 30)
	h.txt("%d / 4 PIECES" % pieces().size(), x, 172, 17, "#ffe46b")
	if part < 4:
		var L: Array = h.wrapt("Ema left it here, torn in four. " + ("Look for a glint of paper on the cameras and tap it." if not all else TITLE[part] + ". Remember the crayons she used, in this order. She will ask for them in Part 4."), w, 17)
		for i in L.size():
			h.txt(L[i], x, 206 + i * 24, 17, "#e0d8ea")
		for i in 4:
			_crayon(h, x + i * 62, 340, CODES[part][i] if all else -1, 40.0)
			h.txt(str(i + 1), x + i * 62 + 20, 452, 16, "#a89ec0", "center")
		return
	h.txt("Crayons from the first three parts:" if all else "Look for a glint of paper in the room and tap it.", x, 204, 15, "#e0d8ea")
	var ok := 0
	var C: Array = game.st_get("x_code", [[-1, -1, -1, -1], [-1, -1, -1, -1], [-1, -1, -1, -1]])
	for r in 3:
		var y := 216.0 + r * 104
		var good := code_ok(r)
		ok += int(good)
		h.txt("PART %d" % (r + 1), x, y + 60, 17, "#8aff9a" if good else "#ffffff")
		for i in 4:
			var cx := x + 92 + i * 54
			_crayon(h, cx, y + 6, int(C[r][i]), 34.0)
			var rr := r
			var ii := i
			if not good:
				h.add_btn(cx - 8, y, 52, 100, "xc%d%d" % [r, i], func():
					var D: Array = C.duplicate(true)
					D[rr][ii] = (int(D[rr][ii]) + 1) % 6
					game.st_set("x_code", D)
					sfx("click")
					if code_ok(rr):
						sfx("chime")
					if code_ok(0) and code_ok(1) and code_ok(2):
						unlock("crayons"))
		if good:
			h.txt("✓", x + 92 + 4 * 54 + 14, y + 66, 34, "#8aff9a")
	var open := all and ok == 3
	h.big_btn(x, 540, minf(w, 380), 56, "▶ GO HOME" if open else "LOCKED", "xhome", func(): game.start_home(), open, 22, true)
	if not open:
		var L: Array = h.wrapt("Finish her drawing in all four parts. Tap a crayon to change its color.", w, 15)
		for i in L.size():
			h.txt(L[i], x, 622 + i * 20, 15, "#a89ec0")
func code_ok(r: int) -> bool:
	var C: Array = game.st_get("x_code", [])
	if C.size() <= r:
		return false
	for i in 4:
		if int(C[r][i]) != CODES[r + 1][i]:
			return false
	return true
func reset() -> void:
	for k in ["x_ach", "x_pc", "x_code"]:
		game.store.erase(k)
	first_poll = true
## DEV: všechno nalezeno
func dev_all() -> void:
	game.st_set("x_pc", [0, 1, 2, 3])
	if part == 4:
		game.st_set("x_code", [CODES[1], CODES[2], CODES[3]])
	toast("DEV", "Drawing complete")
