extends Node3D
## 7 Night's at Voxie's 5 – VoxieWorks (PROTOTYP: 1. den + 1. noc)
## Den = práce v továrně (chodíš, plníš úkoly). Noc = hlídání v bezpečnostní kanceláři
## (dveře, světla, kamery ve VoxieOS, nastavení animatroniků).

const SEAT := Vector3(-15, 1.25, -9.6)
const DOOR_L := Vector3(-20, 0, -7)
const DOOR_R := Vector3(-10, 0, -7)
const HOUR_LEN := 45.0

var state := "menu"
var night := 1
var unlocked := 1
var props := {}
var ghost: Node3D
var ev_done := {}
var end_i := -1
var end_t := 0.0
var end_steps := []
var end_bg: ColorRect
const NIGHT_LVL := [0, 5, 6, 8, 9, 11, 13, 15]
const NIGHT_NAME := ["", "Příjezd", "Rozebírání", "Kostra", "Skladiště a čipy", "Firmware", "Dostavění", "Vyúčtování"]
## modely animatroniků podle noci [Voxie, Hollow]
const NIGHT_MODELS := [[], ["voxie_burnt", "hollow_hare"], ["endo_voxie_posedly", "hollow_hare"],
	["endo_voxie_posedly", "endo_hollow_bunny_posedly"], ["endo_voxie_posedly", "endo_hollow_bunny_posedly"],
	["endo_voxie_posedly", "endo_hollow_bunny_posedly"], ["voxie_novy", "hollow_bunny_novy"], ["voxie_novy", "hollow_bunny_novy"]]
var font: Font
var map: Node3D
var cam: Camera3D
var player: CharacterBody3D
var yaw := PI
var pitch := 0.0
var ui: CanvasLayer
var hud: Control
var obj_l: Label
var msg_l: Label
var big: Label
var obj_plate: Panel
var msg_plate: Panel
var use_btn: Button
var night_ui: Control
var time_l: Label
var power_l: Label
var os_ui: Control
var os_cam_vp: SubViewport
var os_cam: Camera3D
var os_cam_win: Control
var os_cur_cam := 0
var menu_ui: Control
var dead_ui: Control
var tasks := []
var task_i := 0
var msg_t := 0.0
# noc
var t_night := 0.0
var power := 100.0
var door_closed := {"L": false, "R": false}
var light_on := {"L": false, "R": false}
var door_mesh := {}
var light_node := {}
var look_side := 0          # -1 levé dveře, 0 stůl, 1 pravé dveře
var look_yaw := 0.0
var os_open := false
var anims := []
var sleep_cd := 0.0
var scare_t := -1.0
var scare_who: Dictionary
# ovládání (mobil)
var joy_id := -1
var joy_start := Vector2.ZERO
var joy_vec := Vector2.ZERO
var look_id := -1
var cams := [
	["CAM 1 – Stavební místo", Vector3(9.5, 3.2, 10.5), Vector3(6, 1.2, 6)],
	["CAM 2 – Montážní hala", Vector3(18, 6.5, 24), Vector3(2, 1, -4)],
	["CAM 3 – Kanceláře", Vector3(-11, 3.4, 14), Vector3(-20, 1, 4)],
	["CAM 4 – Západní chodba", Vector3(-38, 3.4, -1), Vector3(-22, 1, -8)],
	["CAM 5 – Hala u ochranky", Vector3(-5, 3.4, 2), Vector3(-9, 1, -7)],
	["CAM 6 – Serverovna", Vector3(-21, 3.4, -15), Vector3(-32, 1, -24)],
	["CAM 7 – Skladiště", Vector3(24, 6, 27), Vector3(46, 1.5, 0)],
]

func snd(n: String, v := 1.0, pitch_s := 1.0) -> void:
	var path = "res://sfx/%s.wav" % n
	if not ResourceLoader.exists(path):
		return
	var p = AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = linear_to_db(v)
	p.pitch_scale = pitch_s
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func _ready() -> void:
	font = load("res://fonts/mono.ttf")
	var env = WorldEnvironment.new()
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#05050a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8a88a8")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.fog_enabled = true
	e.fog_light_color = Color("#0c0a14")
	e.fog_density = 0.012
	env.environment = e
	env.name = "env"
	add_child(env)
	map = load("res://models/mapa_voxieworks.glb").instantiate()
	add_child(map)
	_collisions()
	_dim_monitors()
	var cf = ConfigFile.new()
	if cf.load("user://nav5.cfg") == OK:
		unlocked = int(cf.get_value("save", "unlocked", 1))
	ghost = load("res://models/duch_emy.glb").instantiate()
	add_child(ghost)
	ghost.visible = false
	_office()
	player = CharacterBody3D.new()
	var cs = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	player.add_child(cs)
	add_child(player)
	cam = Camera3D.new()
	cam.fov = 70
	cam.near = 0.05
	cam.position.y = 1.6
	player.add_child(cam)
	cam.current = true
	_spawn_anims()
	_build_ui()
	_build_touch_hud()
	_build_menu_stage()
	_build_dev()
	_find_factory_motion()
	_show_menu()
	get_viewport().size_changed.connect(_fit_ui)
	_fit_ui()

# ---------------------------------------------------------------- ANDROID ROZLOŽENÍ
# UI je navržené pro 1280x720; na širokých/vysokých displejích posuneme
# prvky ke správným okrajům (vpravo/dole), aby nezůstaly uprostřed.
func _fit_ui() -> void:
	var vs = get_viewport().get_visible_rect().size
	var dx = vs.x - 1280.0
	var dy = vs.y - 720.0
	_fit_children(ui, dx, dy)

func _fit_children(n: Node, dx: float, dy: float) -> void:
	for c in n.get_children():
		if not c is Control:
			continue
		if c.anchor_right > 0.5:      # celoplošný kontejner – roztáhne se sám
			_fit_children(c, dx, dy)
			continue
		if not c.has_meta("bp"):
			c.set_meta("bp", c.position)
		var bp: Vector2 = c.get_meta("bp")
		if not c.has_meta("bs"):
			c.set_meta("bs", c.size)
		if c.get_meta("bs").x >= 1200:   # pruhy a nápisy přes celou šířku
			c.size.x = c.get_meta("bs").x + dx
			c.position = Vector2(bp.x, bp.y + (dy if bp.y > 460 else 0.0))
			continue
		var cx = bp.x + c.size.x * 0.5
		var cy = bp.y + c.size.y * 0.5
		var ox = dx if cx > 760 else (dx * 0.5 if cx > 520 else 0.0)
		var oy = dy if cy > 460 else (dy * 0.5 if cy > 260 else 0.0)
		c.position = bp + Vector2(ox, oy)

var jump_req := false
var jump_btn: Button
var torch_btn: Button
var torch: SpotLight3D

func _toggle_torch() -> void:
	if torch == null:
		torch = SpotLight3D.new()
		torch.spot_range = 22
		torch.spot_angle = 26
		torch.light_energy = 3.0
		torch.light_color = Color("#fff4dc")
		torch.position = Vector3(0.15, -0.1, 0)
		cam.add_child(torch)
		torch.visible = false
	torch.visible = not torch.visible
	snd("click", 0.5)

# ---- ukazatel úkolu (žlutý paprsek + šipka) a vzdálenost
var marker: Node3D
var marker_arrow: Node3D

func _marker_tick(dt: float) -> void:
	if marker == null:
		marker = Node3D.new()
		add_child(marker)
		_box(marker, Vector3(0.12, 7.0, 0.12), Vector3(0, 3.5, 0), "#e8b820", 2.0).material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		marker.get_child(0).material_override.albedo_color.a = 0.35
		marker_arrow = Node3D.new()
		marker.add_child(marker_arrow)
		_box(marker_arrow, Vector3(0.5, 0.5, 0.12), Vector3(0, 0, 0), "#e8b820", 3.0).rotation.z = PI / 4
		_box(marker_arrow, Vector3(0.18, 0.6, 0.12), Vector3(0, 0.45, 0), "#e8b820", 3.0)
		var l = OmniLight3D.new()
		l.light_color = Color("#e8b820")
		l.omni_range = 4
		l.light_energy = 1.2
		l.position.y = 1.5
		marker.add_child(l)
	var on = state == "day" and task_i < tasks.size()
	marker.visible = on
	if not on:
		return
	var tp: Vector3 = tasks[task_i][1]
	marker.position = Vector3(tp.x, 0, tp.z)
	var tm = Time.get_ticks_msec() / 1000.0
	marker_arrow.position.y = 2.4 + sin(tm * 3.0) * 0.2
	marker_arrow.rotation.y = tm * 2.0
	var d = Vector2(player.position.x - tp.x, player.position.z - tp.z).length()
	obj_l.text = "%s   [%d m]" % [tasks[task_i][0], int(d)]

# ---- postava hráče (pracovník VoxieWorks) – vidět při pohledu dolů
var body: Node3D
var body_head: Node3D
var third_person := false
var view_btn: Button

func _toggle_view() -> void:
	third_person = not third_person
	snd("click", 0.5)
var legs := []
var arms_b := []
var walk_ph := 0.0
var last_pos := Vector3.ZERO

func _body_tick(dt: float) -> void:
	if body == null:
		body = Node3D.new()
		player.add_child(body)
		body.position.z = 0.16
		_box(body, Vector3(0.46, 0.6, 0.26), Vector3(0, 1.12, 0.06), "#2a3550")      # montérky
		_box(body, Vector3(0.48, 0.08, 0.28), Vector3(0, 1.2, 0.06), "#e8b820", 0.4)  # reflexní pruh
		_box(body, Vector3(0.48, 0.08, 0.28), Vector3(0, 0.98, 0.06), "#e8b820", 0.4)
		_box(body, Vector3(0.14, 0.12, 0.02), Vector3(0.12, 1.32, -0.08), "#d0d0d0")   # jmenovka
		_box(body, Vector3(0.5, 0.08, 0.28), Vector3(0, 0.8, 0.06), "#1a1a1a")        # opasek
		body_head = Node3D.new()
		body.add_child(body_head)
		_box(body_head, Vector3(0.36, 0.38, 0.34), Vector3(0, 1.62, 0.06), "#e0b090")   # hlava
		_box(body_head, Vector3(0.4, 0.14, 0.38), Vector3(0, 1.84, 0.06), "#e8b820")    # helma
		_box(body_head, Vector3(0.42, 0.04, 0.2), Vector3(0, 1.78, -0.16), "#e8b820")   # kšilt
		_box(body_head, Vector3(0.06, 0.06, 0.02), Vector3(-0.08, 1.66, -0.115), "#101010")
		_box(body_head, Vector3(0.06, 0.06, 0.02), Vector3(0.08, 1.66, -0.115), "#101010")
		_box(body_head, Vector3(0.38, 0.1, 0.36), Vector3(0, 1.45, 0.06), "#3a2a20")    # krk/límec
		for sx in [-1, 1]:
			var lg = Node3D.new()
			lg.position = Vector3(0.12 * sx, 0.8, 0.06)
			body.add_child(lg)
			_box(lg, Vector3(0.18, 0.72, 0.2), Vector3(0, -0.38, 0), "#2a3550")
			_box(lg, Vector3(0.2, 0.12, 0.3), Vector3(0, -0.76, -0.04), "#151515")   # boty
			legs.append(lg)
			var ar = Node3D.new()
			ar.position = Vector3(0.3 * sx, 1.38, 0.06)
			body.add_child(ar)
			_box(ar, Vector3(0.14, 0.5, 0.16), Vector3(0, -0.25, 0), "#2a3550")
			_box(ar, Vector3(0.12, 0.14, 0.14), Vector3(0, -0.55, 0), "#e0b090")    # ruka
			arms_b.append(ar)
	body.visible = state == "day"
	body_head.visible = third_person
	if state == "day":
		var tp = Vector3(0.0, 2.3, 3.0) if third_person else Vector3(0, 1.6, 0)
		cam.position = cam.position.lerp(tp, minf(1.0, dt * 10))
	var sp = Vector2(player.position.x - last_pos.x, player.position.z - last_pos.z).length() / maxf(dt, 0.001)
	last_pos = player.position
	if sp > 0.3 and player.is_on_floor():
		walk_ph += dt * sp * 2.4
	else:
		walk_ph = lerpf(walk_ph, round(walk_ph / PI) * PI, minf(1.0, dt * 8))
	var sw = sin(walk_ph) * 0.6
	legs[0].rotation.x = sw
	legs[1].rotation.x = -sw
	arms_b[0].rotation.x = -sw * 0.8
	arms_b[1].rotation.x = sw * 0.8
	if not player.is_on_floor():
		legs[0].rotation.x = 0.5
		legs[1].rotation.x = -0.3

# ---------------------------------------------------------------- DEV MENU
var dev_on := false
var dev_freeze := false
var dev_power := false
var dev_noclip := false
var dev_speed := 1.0
var dev_ui: Control
var dev_btn: Button
var dev_info: Label

func _build_dev() -> void:
	var mb = _btn(menu_ui, "DEV", Vector2(1150, 640), Vector2(110, 50), _dev_toggle, Color("#ff4040"))
	mb.add_theme_font_size_override("font_size", 16)
	dev_btn = _btn(_full(ui), "DEV", Vector2(1180, 120), Vector2(90, 46), _dev_toggle, Color("#ff4040"))
	dev_btn.add_theme_font_size_override("font_size", 15)
	dev_btn.visible = false
	dev_ui = _win_panel(_full(ui), "DEV MENU", Vector2(330, 60), Vector2(620, 600))
	dev_ui.get_parent().visible = false
	var items = [
		["Odemknout všechny dny", func(): unlocked = 7; _save(); _show_menu(); _dev_note("Odemčeno 1–7")],
		["Přeskočit úkol", func(): _dev_skip()],
		["Teleport k úkolu", func(): _dev_tp()],
		["Noclip (létání) ON/OFF", _dev_noclip],
		["Rychlost x1 / x3", func(): dev_speed = 3.0 if dev_speed == 1.0 else 1.0; _dev_note("Rychlost x%d" % int(dev_speed))],
		["Zmrazit animatroniky", func(): dev_freeze = not dev_freeze; _dev_note("Zmrazení: %s" % dev_freeze)],
		["Nekonečné napájení", func(): dev_power = not dev_power; _dev_note("Napájení: %s" % dev_power)],
		["Přeskočit na 5:00 AM", _dev_5am],
		["Vyhrát noc", _dev_win],
		["Zavřít", func(): _dev_close()],
	]
	for i in items.size():
		var b = _btn(dev_ui, items[i][0], Vector2(20 + (i % 2) * 295, 52 + (i / 2) * 92), Vector2(285, 78), items[i][1], Color("#ff4040") if i == items.size() - 1 else Color("#d0d4c8"))
		b.add_theme_font_size_override("font_size", 16)
	dev_info = _lbl(dev_ui, "", 15, Vector2(20, 520), 580, C_LED)

func _dev_noclip() -> void:
	dev_noclip = not dev_noclip
	player.get_child(0).disabled = dev_noclip
	if not dev_noclip:
		player.position.y = maxf(player.position.y, 0.05)
	_dev_note("Noclip: %s" % ("ZAP" if dev_noclip else "VYP"))

func _dev_5am() -> void:
	if state == "night":
		t_night = HOUR_LEN * 5.0 + 1.0
		_dev_note("Čas 5:00 AM")
	else:
		_dev_note("Funguje jen v noci")

func _dev_win() -> void:
	if state == "night":
		_dev_close()
		_win()
	else:
		_dev_note("Funguje jen v noci")

func _dev_note(t: String) -> void:
	dev_info.text = "> " + t

func _dev_toggle() -> void:
	dev_on = true
	var p = dev_ui.get_parent()
	p.visible = not p.visible
	_dev_note("FPS %d   stav: %s   den/noc %d" % [Engine.get_frames_per_second(), state, night])

func _dev_close() -> void:
	dev_ui.get_parent().visible = false

func _dev_skip() -> void:
	if state == "day" and task_i < tasks.size():
		player.position = tasks[task_i][1] + Vector3(0, 0.05, 0.5)
		_use()
		_dev_note("Úkol přeskočen")

func _dev_tp() -> void:
	if state == "day" and task_i < tasks.size():
		player.position = tasks[task_i][1] + Vector3(0, 0.05, 1.2)
		_dev_note("Teleport hotový")

var joy_base: Panel
var joy_knob: Panel
var cross: Control

func _build_touch_hud() -> void:
	var mk = func(sz: float, col: Color, bw: int) -> Panel:
		var pn = Panel.new()
		var sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = Color(C_YEL, 0.8)
		sb.set_border_width_all(bw)
		sb.set_corner_radius_all(int(sz / 2))
		pn.add_theme_stylebox_override("panel", sb)
		pn.size = Vector2(sz, sz)
		pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return pn
	joy_base = mk.call(180.0, Color(0.1, 0.1, 0.12, 0.35), 4)
	joy_knob = mk.call(76.0, Color(C_YEL, 0.55), 0)
	joy_base.add_child(joy_knob)
	ui.add_child(joy_base)
	ui.move_child(joy_base, 0)
	cross = Control.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in [Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6), Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2)]:
		var cr = ColorRect.new()
		cr.color = Color(C_TXT, 0.8)
		cr.position = r.position
		cr.size = r.size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cross.add_child(cr)
	ui.add_child(cross)
	ui.move_child(cross, 0)

func _touch_hud_tick() -> void:
	if joy_base == null:
		return
	if Engine.get_process_frames() % 20 == 0:
		_fit_ui()
	var vs = get_viewport().get_visible_rect().size
	var show = state == "day" and hud.visible and not os_ui.visible
	joy_base.visible = show
	dev_btn.visible = state == "day" or state == "night"
	jump_btn.visible = show
	view_btn.visible = false
	torch_btn.visible = show
	if torch and state != "day":
		torch.visible = false
	cross.visible = show
	cross.position = vs * 0.5
	var c = joy_start if joy_id >= 0 else Vector2(150, vs.y - 170)
	joy_base.position = c - Vector2(90, 90)
	joy_base.modulate.a = 1.0 if joy_id >= 0 else 0.55
	joy_knob.position = Vector2(52, 52) + joy_vec * 70.0

# ---------------------------------------------------------------- MENU SCÉNA
# Jako v jedničce: animatronici na pódiu ve tmě, blikají a glitchují.
const STAGE := Vector3(0, -200, 0)
var stage_root: Node3D
var stage_figs := []
var stage_spot: SpotLight3D
var stage_red: OmniLight3D
var glitch_t := 0.0

func _build_menu_stage() -> void:
	stage_root = Node3D.new()
	add_child(stage_root)
	stage_root.position = STAGE
	_box(stage_root, Vector3(14, 0.4, 8), Vector3(0, -0.2, 0), "#1a1a1e")
	_box(stage_root, Vector3(14, 8, 0.3), Vector3(0, 4, -3.5), "#120d16")
	for i in 14:   # žluto-černý okraj pódia
		_box(stage_root, Vector3(1.0, 0.12, 0.1), Vector3(-6.5 + i * 1.0, 0.02, 2.0), "#e8b820" if i % 2 == 0 else "#101010")
	var defs = [["voxie_novy", "endo_voxie_posedly", Vector3(1.6, 0, 0), 0.25], ["hollow_bunny_novy", "endo_hollow_bunny_posedly", Vector3(4.2, 0, 0.4), -0.3]]
	for d in defs:
		var a = load("res://models/%s.glb" % d[0]).instantiate()
		var b = load("res://models/%s.glb" % d[1]).instantiate()
		for n in [a, b]:
			stage_root.add_child(n)
			n.position = d[2]
			n.rotation.y = d[3]
		b.visible = false
		stage_figs.append({"a": a, "b": b, "base": d[2], "g": 0.0})
	stage_spot = SpotLight3D.new()
	stage_root.add_child(stage_spot)
	stage_spot.position = Vector3(2.9, 7, 4)
	stage_spot.look_at_from_position(stage_spot.position, STAGE + Vector3(2.9, 1.2, 0))
	stage_spot.spot_angle = 30
	stage_spot.light_energy = 6
	stage_spot.spot_range = 14
	stage_spot.light_color = Color("#fff0d0")
	stage_red = OmniLight3D.new()
	stage_root.add_child(stage_red)
	stage_red.position = Vector3(3, 1.5, 2)
	stage_red.light_color = Color("#ff2030")
	stage_red.omni_range = 7
	stage_red.light_energy = 0.0
	stage_root.visible = false

func _menu_stage_tick(dt: float) -> void:
	stage_root.visible = true
	var tm = Time.get_ticks_msec() / 1000.0
	cam.global_position = STAGE + Vector3(-0.6, 1.3, 4.2) + Vector3(sin(tm * 0.3) * 0.15, 0, 0)
	cam.look_at(STAGE + Vector3(1.2, 1.25, 0))
	glitch_t -= dt
	stage_spot.light_energy = 6.0 * (0.85 + 0.15 * sin(tm * 23.0)) * (0.1 if fmod(tm, 4.3) < 0.12 else 1.0)
	stage_red.light_energy = maxf(0.0, stage_red.light_energy - dt * 6)
	for f in stage_figs:
		f.g -= dt
		if f.g <= 0 and randf() < dt * 0.9:
			f.g = randf_range(0.08, 0.45)
			stage_red.light_energy = 3.0
			if randf() < 0.3:
				snd("spark", 0.25)
		var on = f.g > 0
		var j = Vector3(randf() - 0.5, (randf() - 0.5) * 0.3, randf() - 0.5) * 0.12 if on else Vector3.ZERO
		f.a.position = f.base + j
		f.b.position = f.base + j
		# glitch: oblek probliká na endoskeleton
		var endo = on and fmod(tm * 17.0, 1.0) < 0.5
		f.a.visible = not endo
		f.b.visible = endo
		f.a.rotation.z = (randf() - 0.5) * 0.15 if on else 0.0

# ---------------------------------------------------------------- ŽIVÁ TOVÁRNA
var belt_parts := []   # [MeshInstance3D, z_min, z_max]
var arms := []         # [Node3D, base_rot, phase]

func _find_factory_motion() -> void:
	for g in map.find_children("pas*", "Node3D", true, false):
		var len := 0.0
		for c in g.get_children():
			if c is MeshInstance3D and c.position.y > 0.85 and c.position.y < 0.95:
				len = maxf(len, c.get_aabb().size.z)
		for c in g.get_children():
			if c is MeshInstance3D and c.position.y > 1.1:
				belt_parts.append([c, -len * 0.5 + 0.4, len * 0.5 - 0.4])
	for g in map.find_children("robot_rameno*", "Node3D", true, false):
		arms.append([g, g.rotation.y, randf() * TAU])

func _factory_tick(dt: float) -> void:
	var tm = Time.get_ticks_msec() / 1000.0
	for b in belt_parts:
		var mi: MeshInstance3D = b[0]
		mi.position.z += dt * 0.9
		if mi.position.z > b[2]:
			mi.position.z = b[1]
	for a in arms:
		a[0].rotation.y = a[1] + sin(tm * 0.9 + a[2]) * 0.7

# ---------------------------------------------------------------- SVĚT
func _collisions() -> void:
	var body = StaticBody3D.new()
	add_child(body)
	for mi in map.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = mi.get_aabb()
		var xf: Transform3D = mi.global_transform
		var sz = bb.size * xf.basis.get_scale()
		if mi.get_parent().name.begins_with("robot_rameno") and mi.position.y > 0.5:
			continue   # pohyblivé rameno – kolize jen u podstavce
		if sz.x < 0.25 and sz.z < 0.25:
			continue
		if sz.y < 0.2 and bb.position.y + xf.origin.y > 2.5:
			continue
		var c = CollisionShape3D.new()
		var b = BoxShape3D.new()
		b.size = bb.size
		c.shape = b
		c.transform = xf * Transform3D(Basis(), bb.get_center())
		body.add_child(c)

func _dim_monitors() -> void:
	for mi in map.find_children("*", "MeshInstance3D", true, false):
		var gp: Vector3 = mi.global_position
		if gp.x < -19.5 or gp.x > -10.5 or gp.z < -14 or gp.z > 0:
			continue
		for si in mi.get_surface_override_material_count():
			var m0 = mi.get_active_material(si)
			if m0 is StandardMaterial3D and m0.emission_enabled:
				var nm: StandardMaterial3D = m0.duplicate()
				nm.emission_energy_multiplier = 0.25
				nm.albedo_color = m0.albedo_color.darkened(0.55)
				mi.set_surface_override_material(si, nm)
		if mi.material_override is StandardMaterial3D and mi.material_override.emission_enabled:
			var nm2: StandardMaterial3D = mi.material_override.duplicate()
			nm2.emission_energy_multiplier = 0.25
			nm2.albedo_color = nm2.albedo_color.darkened(0.55)
			mi.material_override = nm2

func _save() -> void:
	var cf = ConfigFile.new()
	cf.set_value("save", "unlocked", unlocked)
	cf.save("user://nav5.cfg")

func _set_model(a: Dictionary, name: String) -> void:
	if a.get("model", "") == name:
		return
	var old: Node3D = a.node
	var n: Node3D = load("res://models/%s.glb" % name).instantiate()
	add_child(n)
	n.visible = old.visible
	old.queue_free()
	a.node = n
	a.model = name

## kulisa na stavebním místě (rozebrané díly, pytel, Cocoa …)
func _prop(key: String, name: String, pos: Vector3, ry := 0.0) -> void:
	if props.has(key):
		props[key].queue_free()
		props.erase(key)
	if name == "":
		return
	var n: Node3D
	if name == "bedny":
		n = Node3D.new()
		for i in 2:
			_box(n, Vector3(1.4, 1.2, 1.4), Vector3(i * 1.7, 0.6, 0), "#8a6a3a")
			_box(n, Vector3(1.42, 0.15, 1.42), Vector3(i * 1.7, 0.95, 0), "#e8b820")
			_box(n, Vector3(1.0, 0.4, 0.02), Vector3(i * 1.7, 0.55, 0.71), "#202020")
	elif name == "pytel":
		n = Node3D.new()
		var b = _box(n, Vector3(0.7, 0.45, 1.8), Vector3(0, 0.25, 0), "#151515")
		_box(n, Vector3(0.05, 0.47, 0.05), Vector3(0, 0.25, 0.85), "#c0a020")
	else:
		n = load("res://models/%s.glb" % name).instantiate()
	add_child(n)
	n.position = pos
	n.rotation.y = ry
	props[key] = n

func _box(p: Node3D, sz: Vector3, pos: Vector3, col: String, emit := 0.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col)
	if emit > 0:
		m.emission_enabled = true
		m.emission = Color(col)
		m.emission_energy_multiplier = emit
	mi.material_override = m
	p.add_child(mi)
	return mi

func _office() -> void:
	# zavírací dveře a světla v chodbě
	for k in ["L", "R"]:
		var x = DOOR_L.x if k == "L" else DOOR_R.x
		var d = _box(self, Vector3(0.12, 2.6, 2.2), Vector3(x, 1.3 + 2.6, -7), "#4a4a52")
		door_mesh[k] = d
		var l = SpotLight3D.new()
		l.position = Vector3(x + (0.4 if k == "L" else -0.4), 2.4, -7)
		l.rotation.y = PI / 2 if k == "L" else -PI / 2
		l.rotation.x = -0.35
		l.spot_angle = 35
		l.spot_range = 9
		l.light_energy = 0.0
		l.light_color = Color("#fff4d0")
		add_child(l)
		light_node[k] = l
	# PC s VoxieOS na stole ochranky
	_box(self, Vector3(0.6, 0.4, 0.05), Vector3(-15, 1.15, -11.2), "#111116")
	_box(self, Vector3(0.55, 0.34, 0.01), Vector3(-15, 1.15, -11.17), "#3a2a70", 0.35)
	var lamp = OmniLight3D.new()
	lamp.position = Vector3(-15, 3.2, -9.5)
	lamp.light_color = Color("#ffe0b0")
	lamp.light_energy = 0.8
	lamp.omni_range = 6
	add_child(lamp)

func _load_model(path: String) -> Node3D:
	return load(path).instantiate()

## animatronik: cesta přes body ke dveřím
func _spawn_anims() -> void:
	var v = _load_model("res://models/voxie_burnt.glb")
	var h = _load_model("res://models/hollow_hare.glb")
	var A = [
		{"name": "Voxie", "node": v, "side": "R", "lvl": 6, "i": 0, "t": 0.0, "wait": 0.0, "scare": "scare_v",
		 "path": [Vector3(4.6, 0.15, 6), Vector3(2, 0, -4), Vector3(-5, 0, -3), Vector3(-8.6, 0, -7)]},
		{"name": "Hollow Hare", "node": h, "side": "L", "lvl": 5, "i": 0, "t": 0.0, "wait": 0.0, "scare": "scare",
		 "path": [Vector3(7.4, 0.15, 6), Vector3(-15, 0, 7.5), Vector3(-25, 0, 2), Vector3(-30, 0, -7), Vector3(-21.4, 0, -7)]},
	]
	for a in A:
		add_child(a.node)
		a.node.visible = false
		anims.append(a)

func _place(a: Dictionary) -> void:
	var p: Vector3 = a.path[a.i]
	a.node.position = p
	var tgt = Vector3(SEAT.x, p.y, SEAT.z)
	if a.i < a.path.size() - 1:
		tgt = a.path[a.i + 1]
		tgt.y = p.y
	if tgt.distance_to(p) > 0.1:
		a.node.look_at(tgt, Vector3.UP, true)

# ---------------------------------------------------------------- UI
func _lbl(p: Node, txt: String, size: int, pos: Vector2, w := 0.0, col := Color.WHITE) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos
	if w > 0:
		l.size.x = w
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	p.add_child(l)
	return l

## ---- průmyslový styl VoxieWorks: kov, nýty, výstražné pruhy, LED displeje
const C_STEEL := Color("#2b2e33")
const C_STEEL_D := Color("#1c1e22")
const C_EDGE := Color("#565b63")
const C_YEL := Color("#e8b820")
const C_TXT := Color("#eee6d0")
const C_LED := Color("#5aff6a")
var HAZ: ImageTexture
var HAZ_R: ImageTexture

func _make_haz(a: Color, b: Color) -> ImageTexture:
	var img = Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			img.set_pixel(x, y, a if ((x + y) / 12) % 2 == 0 else b)
	return ImageTexture.create_from_image(img)

func _haz(p: Control, pos: Vector2, sz: Vector2, red := false) -> TextureRect:
	if HAZ == null:
		HAZ = _make_haz(C_YEL, Color("#141414"))
		HAZ_R = _make_haz(Color("#c02020"), Color("#141414"))
	var t = TextureRect.new()
	t.texture = HAZ_R if red else HAZ
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.position = pos
	t.size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	return t

func _steel(bg := C_STEEL, edge := C_EDGE, w := 3) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(3, 4)
	return sb

func _rivets(p: Control, sz: Vector2) -> void:
	for c in [Vector2(8, 8), Vector2(sz.x - 16, 8), Vector2(8, sz.y - 16), Vector2(sz.x - 16, sz.y - 16)]:
		var r = Panel.new()
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color("#8a9098")
		sb.border_color = Color("#3a3d42")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		r.add_theme_stylebox_override("panel", sb)
		r.position = c
		r.size = Vector2(8, 8)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(r)

## kovová deska s nýty, volitelně výstražný pruh nahoře
func _plate(p: Control, pos: Vector2, sz: Vector2, stripe := false, red := false) -> Panel:
	var w = Panel.new()
	w.position = pos
	w.size = sz
	w.add_theme_stylebox_override("panel", _steel())
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(w)
	if stripe:
		_haz(w, Vector2(3, 3), Vector2(sz.x - 6, 10), red)
	_rivets(w, sz)
	return w

## LED displej (černé okno, zelené číslice)
func _led(p: Control, pos: Vector2, sz: Vector2, size: int) -> Label:
	var w = Panel.new()
	w.position = pos
	w.size = sz
	w.add_theme_stylebox_override("panel", _steel(Color("#050806"), Color("#3a3f46"), 4))
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(w)
	var l = _lbl(w, "", size, Vector2(0, 0), 0, C_LED)
	l.size = sz
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color("#0e4a1a"))
	l.add_theme_constant_override("outline_size", 5)
	return l

func _btn(p: Control, txt: String, pos: Vector2, sz: Vector2, cb: Callable, col := Color("#3a2060")) -> Button:
	var b = Button.new()
	b.text = txt.to_upper() if txt.length() < 24 else txt
	b.position = pos
	b.size = sz
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 20)
	var accent = C_YEL
	if col.r > col.g + 0.15 and col.r > 0.35:
		accent = Color("#e04030")
	elif col.g > col.r + 0.1 and col.g > 0.3:
		accent = Color("#40d060")
	elif col.b > col.r + 0.15 and col.b > 0.4:
		accent = Color("#40a0ff")
	elif col.v < 0.15:
		accent = Color("#80868e")
	var sb = _steel(Color("#383c43"), accent, 3)
	sb.border_width_left = 9
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	var sp = _steel(accent, accent.darkened(0.4), 3)
	sp.border_width_left = 9
	sp.shadow_size = 1
	b.add_theme_stylebox_override("pressed", sp)
	var sd = _steel(Color("#1a1c20"), Color("#33363b"), 3)
	b.add_theme_stylebox_override("disabled", sd)
	b.add_theme_color_override("font_color", C_TXT)
	b.add_theme_color_override("font_hover_color", C_TXT)
	b.add_theme_color_override("font_pressed_color", Color("#141414"))
	b.add_theme_color_override("font_disabled_color", Color("#55595f"))
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 4)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	p.add_child(b)
	return b

func _full(p: Node) -> Control:
	var c = Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	return c

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = _full(ui)
	obj_plate = _plate(hud, Vector2(14, 12), Vector2(820, 78), true)
	var ot = _lbl(obj_plate, "▶ PRACOVNÍ ÚKOL", 14, Vector2(18, 16), 0, C_YEL)
	ot.add_theme_constant_override("outline_size", 0)
	obj_l = _lbl(obj_plate, "", 19, Vector2(18, 36), 790, C_TXT)
	msg_plate = _plate(hud, Vector2(150, 548), Vector2(980, 64))
	msg_l = _lbl(msg_plate, "", 21, Vector2(10, 8), 960, C_TXT)
	msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	use_btn = _btn(hud, "POUŽÍT (E)", Vector2(1060, 500), Vector2(190, 80), _use)
	use_btn.visible = false
	jump_btn = _btn(hud, "SKOK", Vector2(1110, 620), Vector2(150, 90), func(): jump_req = true, Color("#40a040"))
	view_btn = _btn(hud, "KAMERA", Vector2(1110, 520), Vector2(150, 80), _toggle_view, Color("#2050a0"))
	torch_btn = _btn(hud, "BATERKA", Vector2(945, 620), Vector2(150, 90), _toggle_torch, Color("#e8b820"))
	# noc
	night_ui = _full(ui)
	night_ui.visible = false
	var tp = _plate(night_ui, Vector2(1040, 10), Vector2(228, 96), true)
	var tt = _lbl(tp, "SMĚNA", 13, Vector2(16, 16), 0, C_YEL)
	tt.add_theme_constant_override("outline_size", 0)
	time_l = _led(tp, Vector2(12, 34), Vector2(204, 52), 34)
	var pp = _plate(night_ui, Vector2(10, 606), Vector2(310, 104), true)
	var pt = _lbl(pp, "NAPÁJENÍ", 13, Vector2(16, 16), 0, C_YEL)
	pt.add_theme_constant_override("outline_size", 0)
	power_l = _led(pp, Vector2(12, 36), Vector2(286, 56), 22)
	_btn(night_ui, "◀", Vector2(20, 300), Vector2(90, 110), func(): _turn(-1))
	_btn(night_ui, "▶", Vector2(1170, 300), Vector2(90, 110), func(): _turn(1))
	_btn(night_ui, "DVEŘE", Vector2(350, 626), Vector2(180, 80), _toggle_door, Color("#c03020"))
	_btn(night_ui, "SVĚTLO", Vector2(545, 626), Vector2(180, 80), _toggle_light)
	_btn(night_ui, "VoxieOS", Vector2(760, 626), Vector2(210, 80), _toggle_os, Color("#2050a0"))
	# VoxieOS
	_build_os()
	end_bg = ColorRect.new()
	end_bg.color = Color("#0c0d0f", 0.94)
	end_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_bg.visible = false
	ui.add_child(end_bg)
	_haz(end_bg, Vector2(0, 0), Vector2(1280, 22))
	_haz(end_bg, Vector2(0, 698), Vector2(1280, 22))
	big = _lbl(ui, "", 40, Vector2(0, 240), 1280, C_TXT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# menu
	menu_ui = _full(ui)
	var bg = ColorRect.new()
	bg.color = Color("#101214", 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ui.add_child(bg)
	_haz(menu_ui, Vector2(0, 0), Vector2(1280, 26))
	_haz(menu_ui, Vector2(0, 694), Vector2(1280, 26))
	var tp2 = _plate(menu_ui, Vector2(40, 60), Vector2(780, 190), true)
	var t = _lbl(tp2, "7 NIGHT'S AT VOXIE'S 5", 46, Vector2(0, 34), 780, C_YEL)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t2 = _lbl(tp2, "V O X I E W O R K S", 30, Vector2(0, 96), 780, C_TXT)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st = _led(tp2, Vector2(170, 140), Vector2(440, 36), 16)
	st.text = "DEN = PRÁCE  ·  NOC = HLÍDÁNÍ"
	var sub = _lbl(menu_ui, "VYBER SMĚNU", 18, Vector2(60, 340), 0, C_YEL)
	var nb = Control.new()
	nb.name = "nights"
	menu_ui.add_child(nb)
	# smrt
	dead_ui = _full(ui)
	dead_ui.visible = false
	var db = ColorRect.new()
	db.color = Color("#120606", 0.94)
	db.set_anchors_preset(Control.PRESET_FULL_RECT)
	dead_ui.add_child(db)
	_haz(dead_ui, Vector2(0, 0), Vector2(1280, 30), true)
	_haz(dead_ui, Vector2(0, 690), Vector2(1280, 30), true)
	var dp = _plate(dead_ui, Vector2(290, 150), Vector2(700, 230), true, true)
	var dl = _lbl(dp, "⚠ PORUCHA ⚠\nSMĚNA UKONČENA", 44, Vector2(0, 40), 700, Color("#ff5040"))
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dl2 = _led(dp, Vector2(150, 160), Vector2(400, 44), 18)
	dl2.text = "PRACOVNÍK NEREAGUJE"
	dl2.add_theme_color_override("font_color", Color("#ff4030"))
	dl.name = "dl"
	_btn(dead_ui, "ZKUSIT ZNOVU", Vector2(490, 420), Vector2(300, 80), func(): _start_night(night), Color("#40a040"))
	_btn(dead_ui, "MENU", Vector2(490, 520), Vector2(300, 64), _show_menu, Color("#d0d4c8"))

func _win_panel(p: Control, title: String, pos: Vector2, sz: Vector2) -> Control:
	var w = Panel.new()
	w.position = pos
	w.size = sz
	w.add_theme_stylebox_override("panel", _steel(Color("#1d2024"), Color("#5a5f67"), 4))
	p.add_child(w)
	var bar = Panel.new()
	bar.add_theme_stylebox_override("panel", _steel(Color("#33373e"), Color("#5a5f67"), 2))
	bar.size = Vector2(sz.x, 36)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(bar)
	_haz(w, Vector2(4, 36), Vector2(sz.x - 8, 6))
	var tl = _lbl(w, "▣ " + title.to_upper(), 16, Vector2(12, 7), 0, C_YEL)
	tl.add_theme_constant_override("outline_size", 0)
	var x = _btn(w, "X", Vector2(sz.x - 46, 3), Vector2(42, 30), func(): w.visible = false, Color("#a02030"))
	x.add_theme_font_size_override("font_size", 15)
	return w

func _build_os() -> void:
	os_ui = _full(ui)
	os_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	os_ui.visible = false
	var wall = ColorRect.new()
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall.color = Color("#16181b")
	os_ui.add_child(wall)
	_haz(os_ui, Vector2(0, 0), Vector2(1280, 14))
	var logo2 = _lbl(os_ui, "V O X I E W O R K S", 34, Vector2(0, 330), 1280, Color(0.91, 0.72, 0.13, 0.18))
	logo2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var logo = _lbl(os_ui, "VoxieOS", 96, Vector2(0, 220), 1280, Color(0.93, 0.9, 0.82, 0.12))
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# ikony na ploše
	var icons = [["Kamery", "cams"], ["Animatronici", "set"], ["Mapa", "map"], ["Audio", "audio"], ["Systém", "sys"], ["Pošta", "mail"], ["Poznámky", "notes"]]
	for i in icons.size():
		var b = _btn(os_ui, icons[i][0], Vector2(16 + (i / 5) * 164, 24 + (i % 5) * 126), Vector2(156, 110), _os_open.bind(icons[i][1]), Color("#2a1a5a"))
		b.add_theme_font_size_override("font_size", 18)
	# hlavní panel
	var bar = ColorRect.new()
	bar.color = Color("#2b2e33")
	bar.position = Vector2(0, 664)
	bar.size = Vector2(1280, 56)
	os_ui.add_child(bar)
	_haz(os_ui, Vector2(0, 660), Vector2(1280, 5))
	var sb = _btn(os_ui, "⚙ VoxieOS", Vector2(6, 670), Vector2(170, 44), func(): pass)
	sb.add_theme_font_size_override("font_size", 18)
	var close = _btn(os_ui, "ODHLÁSIT ✕", Vector2(1080, 670), Vector2(190, 44), _toggle_os, Color("#802030"))
	close.add_theme_font_size_override("font_size", 18)
	# Kamery
	os_cam_win = _win_panel(os_ui, "Kamery – VoxieWorks Security", Vector2(180, 20), Vector2(920, 630))
	os_cam_win.name = "cams"
	os_cam_vp = SubViewport.new()
	os_cam_vp.size = Vector2i(640, 360)
	os_cam_vp.world_3d = get_viewport().world_3d
	os_cam_win.add_child(os_cam_vp)
	os_cam_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	os_cam = Camera3D.new()
	os_cam.fov = 75
	os_cam_vp.add_child(os_cam)
	os_cam.current = true
	var tr = TextureRect.new()
	tr.texture = os_cam_vp.get_texture()
	tr.position = Vector2(10, 44)
	tr.size = Vector2(640, 360)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	os_cam_win.add_child(tr)
	var cl = _lbl(os_cam_win, "", 18, Vector2(20, 410), 620, Color("#d0d4c8"))
	cl.add_theme_constant_override("outline_size", 0)
	cl.name = "camname"
	for i in cams.size():
		var b = _btn(os_cam_win, "CAM %d" % (i + 1), Vector2(670 + (i % 2) * 120, 50 + (i / 2) * 70), Vector2(110, 60), _set_cam.bind(i), Color("#30305a"))
		b.add_theme_font_size_override("font_size", 18)
	var noise = _lbl(os_cam_win, "Tip: světlem u dveří zkontroluj, kdo stojí venku.\nZavřené dveře berou proud.", 16, Vector2(20, 450), 880, Color("#d0d4c8"))
	noise.add_theme_constant_override("outline_size", 0)
	# Nastavení animatroniků
	var sw = _win_panel(os_ui, "Nastavení animatroniků", Vector2(220, 60), Vector2(820, 520))
	sw.name = "set"
	sw.visible = false
	var y = 60
	for a in anims:
		var nl = _lbl(sw, a.name, 22, Vector2(20, y), 0, Color("#d0d4c8"))
		nl.add_theme_constant_override("outline_size", 0)
		var info = _lbl(sw, "", 16, Vector2(20, y + 34), 520, Color("#d0d4c8"))
		info.add_theme_constant_override("outline_size", 0)
		a["info"] = info
		_btn(sw, "REŽIM SPÁNKU", Vector2(560, y), Vector2(230, 56), _sleep.bind(a), Color("#3a3a8a")).add_theme_font_size_override("font_size", 18)
		_btn(sw, "RESTART - STAV. MÍSTO", Vector2(560, y + 64), Vector2(230, 56), _reboot.bind(a), Color("#6a3a2a")).add_theme_font_size_override("font_size", 16)
		y += 160
	var hint = _lbl(sw, "Režim spánku: animatronik se na chvíli nehýbe (−8 % proudu).\nRestart: pošle ho zpět na stavební místo (−15 % proudu). Sdílené chlazení 40 s.", 15, Vector2(20, 400), 780, Color("#d0d4c8"))
	hint.add_theme_constant_override("outline_size", 0)
	# Pošta
	var mw = _win_panel(os_ui, "Pošta – t.kroupa@voxieworks.cz", Vector2(260, 80), Vector2(760, 440))
	mw.name = "mail"
	mw.visible = false
	_build_apps()
	var ml = _lbl(mw, "", 17, Vector2(20, 50))
	ml.name = "mailtext"
	ml.text = ("Od: T. Kroupa\nPředmět: Vítej ve VoxieWorks\n\nDobrý den,\nvítám vás v týmu. Přes den budete pracovat na Projektu Endo-Voxel –\ndnes nám dorazili Voxie a Hollow Hare ze staré herny.\nV noci hlídáte budovu z bezpečnostní kanceláře.\n\nPokud se něco začne hýbat, nepanikařte. Zavřete dveře.\nA hlavně: nic z toho nevynášejte ven.\n\n– T. Kroupa, vedoucí VoxieWorks")
	ml.add_theme_font_size_override("font_size", 17)
	ml.position = Vector2(20, 50)
	ml.size.x = 720
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD
	ml.add_theme_color_override("font_color", Color("#d0d4c8"))
	ml.add_theme_constant_override("outline_size", 0)

var map_dots := []
var sys_l: Label
var audio_cd := 0.0
const MX0 := -40.0
const MZ0 := -40.0
const MS := 6.6

func _mp(v: Vector3) -> Vector2:
	return Vector2(20 + (v.x - MX0) * MS, 50 + (v.z - MZ0) * MS)

func _build_apps() -> void:
	# Mapa – půdorys a pozice animatroniků
	var mw = _win_panel(os_ui, "Mapa budovy – živé pozice", Vector2(200, 20), Vector2(700, 540))
	mw.name = "map"
	mw.visible = false
	for r in [["Recepce", -40, 15, -10, 30], ["Kanceláře", -40, 0, -10, 15], ["Chodba", -40, -14, -20, 0], ["Ochranka", -20, -14, -10, 0], ["Serverovna", -40, -30, -20, -14], ["Montážní hala", -10, -30, 22, 30], ["Skladiště", 22, -40, 60, 30]]:
		var c = ColorRect.new()
		c.color = Color("#3a3f47") if r[0] != "Ochranka" else Color("#2a6a3a")
		var a = _mp(Vector3(r[1], 0, r[2]))
		var b = _mp(Vector3(r[3], 0, r[4]))
		c.position = a + Vector2(1, 1)
		c.size = b - a - Vector2(2, 2)
		mw.add_child(c)
		var l = _lbl(mw, r[0], 13, a + Vector2(4, 3), 0, Color("#d0d4c8"))
		l.add_theme_constant_override("outline_size", 0)
	for a in anims:
		var d = ColorRect.new()
		d.size = Vector2(14, 14)
		d.color = Color("#a05a20") if a.name == "Voxie" else Color("#808a30")
		mw.add_child(d)
		map_dots.append([d, a])
	var me = ColorRect.new()
	me.size = Vector2(10, 10)
	me.color = Color("#2060ff")
	me.position = _mp(SEAT) - Vector2(5, 5)
	mw.add_child(me)
	var lg = _lbl(mw, "■ Voxie   ■ Hollow Hare   ■ ty", 14, Vector2(20, 505), 0, Color("#d0d4c8"))
	lg.add_theme_constant_override("outline_size", 0)
	# Audio – lákadlo
	var aw = _win_panel(os_ui, "Audio systém – reproduktory", Vector2(300, 100), Vector2(660, 420))
	aw.name = "audio"
	aw.visible = false
	var al = _lbl(aw, "Přehraj zvuk dětského smíchu v místnosti. Animatronik poblíž se tam může vrátit.\nCena 5 % proudu, chlazení 20 s.", 15, Vector2(16, 44), 630, Color("#d0d4c8"))
	al.add_theme_constant_override("outline_size", 0)
	var rooms = [["Stavební místo", 0], ["Montážní hala", 1], ["Kanceláře", 1], ["Západní chodba", 2]]
	for i in rooms.size():
		_btn(aw, "♪ " + rooms[i][0], Vector2(16 + (i % 2) * 320, 130 + (i / 2) * 90), Vector2(300, 74), _lure.bind(rooms[i][1]), Color("#3a5a3a")).add_theme_font_size_override("font_size", 18)
	var res = _lbl(aw, "", 16, Vector2(16, 330), 630, Color("#d0d4c8"))
	res.add_theme_constant_override("outline_size", 0)
	res.name = "res"
	# Systém
	var sw = _win_panel(os_ui, "Systém VoxieWorks", Vector2(360, 120), Vector2(560, 380))
	sw.name = "sys"
	sw.visible = false
	sys_l = _lbl(sw, "", 17, Vector2(16, 50), 530, Color("#d0d4c8"))
	sys_l.add_theme_constant_override("outline_size", 0)
	# Poznámky
	var nw = _win_panel(os_ui, "Poznámky – Projekt Endo-Voxel", Vector2(280, 60), Vector2(720, 500))
	nw.name = "notes"
	nw.visible = false
	var nl = _lbl(nw, "• Endoskeletony ze staré herny mají v řídicích čipech cizí kód (V.W. CORE ho nehlásí jako virus).\n• Den 1: příjem. Den 2: rozebrat. Den 3: vyjmout to, co je uvnitř Hollow Hare. ZABALIT. NEPTAT SE.\n• Den 4: ze Skladiště donést řídicí čipy (u staré Cocoy).\n• Den 6: dokončit Endo-Voxel Voxie a Endo-Voxel Hollow Bunny.\n• Den 7: vyúčtování u pana Kroupy.\n\n– někdo připsal tužkou: „Když slyšíš kroky u dveří, NEOTEVÍREJ.“", 16, Vector2(16, 50), 690, Color("#d0d4c8"))
	nl.add_theme_constant_override("outline_size", 0)

func _lure(step: int) -> void:
	var res: Label = os_ui.get_node("audio/res")
	if state != "night":
		res.text = "Reproduktory jsou přes den vypnuté."
		return
	if audio_cd > 0:
		res.text = "Chlazení… %d s" % int(audio_cd)
		return
	audio_cd = 20.0
	power -= 5
	snd("whisper", 0.5)
	var moved = []
	for a in anims:
		if a.i > step and a.i < a.path.size() - 1 + int(randf() < 0.5) and randf() < 0.7:
			a.i = step
			_place(a)
			moved.append(a.name)
	res.text = ("Zvuk přilákal: " + ", ".join(moved)) if moved.size() else "Nic se nepohnulo…"

func _os_tick(dt: float) -> void:
	audio_cd = maxf(0.0, audio_cd - dt)
	if not os_ui.visible:
		return
	for md in map_dots:
		md[0].position = _mp(md[1].node.position) - Vector2(7, 7)
		md[0].visible = md[1].node.visible
	var hour = int(t_night / HOUR_LEN)
	sys_l.text = "Čas: %s\nProud: %d %%\nLevé dveře: %s\nPravé dveře: %s\nTeplota serverovny: %d °C\nV.W. CORE: %s\nAktivní animatronici: %d\n\nVoxieOS 5.0 build 1997" % ["%d AM" % (12 if hour == 0 else hour) if state == "night" else "den", int(power), "ZAVŘENO" if door_closed.L else "otevřeno", "ZAVŘENO" if door_closed.R else "otevřeno", 31 + int(t_night / 20.0), "ANOMÁLIE" if state == "night" else "ok", anims.filter(func(a): return a.node.visible).size()]

func _os_open(n: String) -> void:
	snd("click", 0.5)
	var w = os_ui.get_node_or_null(n)
	if w:
		w.visible = true
		os_ui.move_child(w, os_ui.get_child_count() - 1)

func _set_cam(i: int) -> void:
	os_cur_cam = i
	snd("cam", 0.5)
	os_cam.look_at_from_position(cams[i][1], cams[i][2])
	os_cam_win.get_node("camname").text = cams[i][0]

# ---------------------------------------------------------------- MENU / DEN
var menu_music: AudioStreamPlayer

func _menu_music(on: bool) -> void:
	if menu_music == null:
		menu_music = AudioStreamPlayer.new()
		var st: AudioStreamOggVorbis = load("res://sfx/menu_song.ogg")
		st.loop = true
		menu_music.stream = st
		menu_music.volume_db = -4.0
		add_child(menu_music)
	if on and not menu_music.playing:
		menu_music.play()
	elif not on:
		menu_music.stop()

func _show_menu() -> void:
	state = "menu"
	_menu_music(true)
	menu_ui.visible = true
	dead_ui.visible = false
	night_ui.visible = false
	os_ui.visible = false
	hud.visible = false
	end_bg.visible = false
	big.text = ""
	var nb: Control = menu_ui.get_node("nights")
	for c in nb.get_children():
		c.queue_free()
	for n in range(1, 8):
		var ok = n <= unlocked
		var b = _btn(nb, ("%d. DEN\n%s" % [n, NIGHT_NAME[n]]) if ok else "%d. ???" % n, Vector2(60 + (n - 1) * 168, 380), Vector2(156, 96), _start_day.bind(n), Color("#3a2060") if ok else Color("#151520"))
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not ok
		if ok:
			var bn = _btn(nb, "> NOC", Vector2(60 + (n - 1) * 168, 484), Vector2(156, 44), _start_night.bind(n), Color("#d0d4c8"))
			bn.add_theme_font_size_override("font_size", 16)
	player.position = Vector3(-25, 0, 40)
	yaw = PI * 0.0
	pitch = -0.1

const SV := Vector3(4.6, 0.15, 6)
const SH := Vector3(7.4, 0.15, 6)
const BAY := Vector3(6, 0, 9.0)
const KROUPA_PC := Vector3(-17, 0, 9.0)
const OFFICE := Vector3(-15, 0, -9.0)
const COCOA_AT := Vector3(42, 0, -9)

## rozestavění kulis podle toho, kde v příběhu jsme (na začátku dne n)
func _setup_world(n: int) -> void:
	for k in props.keys():
		_prop(k, "", Vector3.ZERO)
	var mv = NIGHT_MODELS[maxi(1, n - 1)] if n > 1 else NIGHT_MODELS[1]
	_set_model(anims[0], ["voxie_burnt", "endo_voxie", "endo_voxie_posedly", "endo_voxie_posedly", "endo_voxie_posedly", "endo_voxie_posedly", "voxie_novy"][n - 1])
	_set_model(anims[1], ["hollow_hare", "hollow_hare", "endo_hollow_bunny_posedly", "endo_hollow_bunny_posedly", "endo_hollow_bunny_posedly", "endo_hollow_bunny_posedly", "hollow_bunny_novy"][n - 1])
	if n == 3:
		_set_model(anims[1], "hollow_hare")
		_prop("hare", "hollow_hare_rozebrani_3", SH + Vector3(0, -0.15, 0))
		anims[1].node.visible = false
	if n == 1:
		_prop("bedny", "bedny", Vector3(49.2, 0, 26.5))
	for a in anims:
		a.i = 0
		_place(a)
		a.node.visible = n > 1 and not (n == 3 and a == anims[1])
	if n == 4:
		_prop("cocoa", "cocoa_rozebrana", COCOA_AT, PI / 2)
		_prop("pytel", "pytel", Vector3(50, 0, -1))

func _start_day(n := 1) -> void:
	night = n
	state = "day"
	cam.position = Vector3(0, 1.6, 0)
	menu_ui.visible = false
	stage_root.visible = false
	_menu_music(false)
	dead_ui.visible = false
	night_ui.visible = false
	big.text = ""
	hud.visible = true
	ghost.visible = false
	ev_done.clear()
	_setup_world(n)
	player.position = Vector3(-25, 0.05, 33)
	yaw = 0.0
	pitch = 0.0
	var T = {
		1: [["Projdi recepcí do kanceláře T. Kroupy a přečti si poštu ve VoxieOS.", KROUPA_PC, "mail"],
			["Převezmi zásilku na nakládací rampě ve Skladišti.", Vector3(50, 0, 27.5), "ship"],
			["Zkontroluj Voxieho a Hollow Hare na stavebním místě v montážní hale.", BAY, "check"]],
		2: [["Přečti si poštu – dnešní úkol: rozebírání.", KROUPA_PC, "mail"],
			["Rozeber Voxieho na stavebním místě (sundej kostým).", SV + Vector3(0, -0.15, 3), "strip_v"],
			["Rozeber Hollow Hare – sundej hlavu a hrudník.", SH + Vector3(0, -0.15, 3), "strip_h"],
			["Odnes látkový kostým Voxieho do kostymérny.", Vector3(16, 0, 21.5), "suit"]],
		3: [["Přečti si poštu.", KROUPA_PC, "mail"],
			["Vyndej kostru z Hollow Hare.", SH + Vector3(0, -0.15, 3), "skeleton"],
			["Zabal kostru do pytle.", SH + Vector3(-1.4, -0.15, 3), "bag"],
			["Odnes pytel do zóny ničení ve Skladišti.", Vector3(50, 0, -1), "bag_drop"],
			["Nasaď na Hollow Hare nový endoskelet z linky B.", SH + Vector3(0, -0.15, 3), "endo_h"]],
		4: [["Přečti si poštu.", KROUPA_PC, "mail"],
			["Najdi ve Skladišti starou Cocou a vezmi z boxu řídicí čipy.", COCOA_AT + Vector3(-2.2, 0, 0), "chips"],
			["Odnes řídicí čipy do animatroniků na stavebním místě.", BAY, "chips_in"]],
		5: [["Přečti si poštu.", KROUPA_PC, "mail"],
			["Nahraj nový firmware do čipů přes VoxieOS v kanceláři.", KROUPA_PC, "firmware"],
			["V.W. CORE hlásí anomálii – zkontroluj serverovnu.", Vector3(-23, 0, -15.6), "core"]],
		6: [["Přečti si poštu.", KROUPA_PC, "mail"],
			["Nasaď nový kostým na Endo-Voxel Voxie.", SV + Vector3(0, -0.15, 3), "suit_v"],
			["Nasaď nový kostým na Endo-Voxel Hollow Bunny.", SH + Vector3(0, -0.15, 3), "suit_h"],
			["Otestuj je – zkontroluj stavební místo.", BAY, "test"]],
		7: [["Pan Kroupa tě chce vidět. Jdi do jeho kanceláře.", KROUPA_PC, "mail"]],
	}
	tasks = T[n].duplicate()
	tasks.append(["Jdi do bezpečnostní kanceláře – začíná noční směna.", OFFICE, "night"])
	task_i = 0
	_say("%d. DEN – %s" % [n, NIGHT_NAME[n]], 4.0)
	_update_obj()

func _update_obj() -> void:
	obj_l.text = tasks[task_i][0] if task_i < tasks.size() else ""

func _say(t: String, d := 3.5) -> void:
	msg_l.text = t
	msg_t = d

const MAILS := {
	2: "Od: T. Kroupa\nPředmět: Rozebírání\n\nDnes oba rozeberete. Látku z Voxieho do kostymérny,\nHollow Hare jen otevřete – hlavu a hrudník dolů.\nCo najdete uvnitř, nikomu neukazujte.\n\n– T. K.",
	3: "Od: T. Kroupa\nPředmět: Uvnitř\n\nV Hollow Hare je kostra. Vím, čí je.\nVyndejte ji, zabalte do pytle a odneste do zóny ničení.\nPak mu nasaďte nový endoskelet z linky B.\n\n– T. K.",
	4: "Od: T. Kroupa\nPředmět: Čipy\n\nŘídicí čipy leží ve Skladišti u staré Cocoy.\nDoneste je do obou endoskeletonů.\nNebojte se, Cocoa je jen rozbitý stroj.\n\n– T. K.",
	5: "Od: neznámý odesílatel\nPředmět: nedělej to\n\nnenahrávej jim ten firmware\nviděla jsem co je v těch čipech\non tě nepustí domů\n\n– E.\n\n(Od: T. Kroupa – Nahrajte firmware ve VoxieOS. Hned.)",
	6: "Od: T. Kroupa\nPředmět: Dostavění\n\nDnes je dokončíte. Nové kostýmy jsou připravené.\nOd zítřka se jmenují Endo-Voxel Voxie a Endo-Voxel Hollow Bunny.\n\n– T. K.",
	7: "Od: T. Kroupa\nPředmět: Vyúčtování\n\nDnes v noci přijdu osobně.\nMáme si o čem promluvit. O požáru. A o mém otci.\n\nNeodcházejte.\n\n– T. K.",
}

func _use() -> void:
	if state != "day" or task_i >= tasks.size():
		return
	var tk = tasks[task_i]
	if player.position.distance_to(tk[1]) > 2.6:
		return
	snd("task", 0.6)
	match tk[2]:
		"mail":
			var mt: Label = os_ui.get_node("mail/mailtext")
			if night > 1:
				mt.text = MAILS[night]
			os_ui.visible = true
			_os_open("mail")
			os_cam_win.visible = false
		"ship":
			_prop("bedny", "", Vector3.ZERO)
			_say("Řidič: „Dvě bedny ze staré herny Voxie's. Prý se v noci… hýbou. Hodně štěstí.“", 5)
			for a in anims:
				a.i = 0
				a.node.visible = true
				_place(a)
		"check":
			_say("Voxie a Hollow Hare stojí na stojanech. Hollow Hare je cítit spáleninou…", 5)
		"strip_v":
			snd("servo", 0.6)
			_set_model(anims[0], "endo_voxie")
			anims[0].node.visible = true
			_place(anims[0])
			_say("Pod látkou je starý endoskelet. Na hrudi má vyrytý znak VW.", 4)
		"strip_h":
			snd("servo", 0.6)
			anims[1].node.visible = false
			_prop("hare", "hollow_hare_rozebrani_3", SH + Vector3(0, -0.15, 0))
			_say("Uvnitř Hollow Hare… jsou kosti. Lidské kosti.", 5)
			snd("heart", 0.5)
		"suit":
			_say("Kostým odložen v kostymérně.", 3)
		"skeleton":
			_prop("hare", "hollow_hare_rozebrani_5", SH + Vector3(-1.4, -0.15, 0))
			_say("Kostra je venku. Má na sobě zbytky šedého trička.", 4)
		"bag":
			_prop("hare", "", Vector3.ZERO)
			_prop("pytel", "pytel", SH + Vector3(-1.4, 0, 1.2))
			snd("drain", 0.5)
			_say("Pytel zavázaný. Je těžší, než bys čekal.", 4)
		"bag_drop":
			_prop("pytel", "pytel", Vector3(50, 0, -1))
			_say("Pytel leží v zóně ničení. Ráno ho prý někdo odveze.", 4)
		"endo_h":
			_set_model(anims[1], "endo_hollow_bunny_posedly")
			anims[1].node.visible = true
			_place(anims[1])
			snd("servo", 0.7)
			_say("Nový endoskelet je na místě. Na vteřinu se mu rozsvítily oči.", 4)
		"chips":
			_say("Vzal jsi řídicí čipy…", 3)
			snd("pick", 0.6)
			_ghost_behind()
		"chips_in":
			snd("spark", 0.6)
			_say("Čipy zapojeny. Oba endoskeletony sebou škubly.", 4)
		"firmware":
			os_ui.visible = true
			_os_open("sys")
			_say("Nahrávám firmware VW-5.0 … 100 %. Instalace dokončena.", 5)
			snd("chime", 0.5)
		"core":
			_say("Na monitoru jádra bliká jediné slovo: TÁTA.", 5)
			snd("whisper", 0.7)
		"suit_v":
			_set_model(anims[0], "voxie_novy")
			anims[0].node.visible = true
			_place(anims[0])
			snd("servo", 0.6)
			_say("Endo-Voxel Voxie je hotový.", 3)
		"suit_h":
			_set_model(anims[1], "hollow_bunny_novy")
			anims[1].node.visible = true
			_place(anims[1])
			snd("servo", 0.6)
			_say("Endo-Voxel Hollow Bunny je hotový.", 3)
		"test":
			_say("Oba otočili hlavy přímo k tobě. Pak ztuhli.", 4)
			snd("whisper", 0.5)
		"night":
			_start_night(night)
			return
	task_i += 1
	_update_obj()

func _ghost_behind() -> void:
	var back = Basis(Vector3.UP, yaw) * Vector3(0, 0, 2.2)
	ghost.position = player.position + back
	ghost.look_at(player.position * Vector3(1, 0, 1) + Vector3(0, ghost.position.y, 0), Vector3.UP, true)
	ghost.visible = true
	snd("whisper", 0.9)
	await get_tree().create_timer(1.2).timeout
	_say("Ema: „Otoč se… Nedávej jim ty čipy. Nejsou to stroje.“", 5)
	await get_tree().create_timer(4.5).timeout
	ghost.visible = false

# ---------------------------------------------------------------- NOC
func _start_night(n := 1) -> void:
	night = n
	state = "night"
	ev_done.clear()
	ghost.visible = false
	for k in props.keys():
		if k != "cocoa":
			pass
	_set_model(anims[0], NIGHT_MODELS[n][0])
	_set_model(anims[1], NIGHT_MODELS[n][1])
	if props.has("hare"):
		_prop("hare", "", Vector3.ZERO)
	cam.position = Vector3(0, 1.6, 0)
	menu_ui.visible = false
	stage_root.visible = false
	_menu_music(false)
	dead_ui.visible = false
	hud.visible = true
	obj_l.text = ""
	night_ui.visible = true
	os_ui.visible = false
	os_open = false
	t_night = 0.0
	power = 100.0
	sleep_cd = 0.0
	scare_t = -1.0
	for k in ["L", "R"]:
		door_closed[k] = false
		light_on[k] = false
	look_side = 0
	look_yaw = 0.0
	player.position = SEAT - Vector3(0, 1.6, 0)
	pitch = -0.08
	for a in anims:
		a.i = 0
		a.t = randf() * 2
		a.wait = 0.0
		a.sleep = 0.0
		a.lvl = NIGHT_LVL[n] + (1 if a.name == "Voxie" else 0)
		a.node.visible = true
		a.node.scale = Vector3.ONE
		_place(a)
	_set_cam(0)
	_say("%d. NOC – %s – 12:00. Hlídej, ať se nic nedostane do kanceláře." % [n, NIGHT_NAME[n]], 4.0)
	snd("ring", 0.4)

func _turn(d: int) -> void:
	look_side = clampi(look_side + d, -1, 1)
	snd("click", 0.3)

func _side() -> String:
	return "L" if look_side < 0 else ("R" if look_side > 0 else "")

func _toggle_door() -> void:
	var k = _side()
	if k == "" or power <= 0:
		return
	door_closed[k] = not door_closed[k]
	snd("clunk", 0.7)

func _toggle_light() -> void:
	var k = _side()
	if k == "" or power <= 0:
		return
	light_on[k] = not light_on[k]
	snd("click", 0.5)

func _toggle_os() -> void:
	if state == "day":
		os_ui.visible = false
		return
	if state != "night" or power <= 0:
		return
	os_open = not os_open
	os_ui.visible = os_open
	if os_open:
		os_cam_win.visible = true
		_set_cam(os_cur_cam)
	snd("cam", 0.6)

func _sleep(a: Dictionary) -> void:
	if state == "day":
		_say("Animatronici jsou zatím vypnutí.", 2)
		return
	if sleep_cd > 0:
		a.info.text = "Chlazení… ještě %d s" % int(sleep_cd)
		return
	a.sleep = 15.0
	power -= 8
	sleep_cd = 40.0
	snd("powerdown", 0.5)

func _reboot(a: Dictionary) -> void:
	if state == "day":
		return
	if sleep_cd > 0:
		a.info.text = "Chlazení… ještě %d s" % int(sleep_cd)
		return
	a.i = 0
	a.wait = 0
	_place(a)
	power -= 15
	sleep_cd = 40.0
	snd("servo", 0.6)

func _night_tick(dt: float) -> void:
	t_night += dt
	var hour = int(t_night / HOUR_LEN)
	time_l.text = "%02d:%02d AM" % [12 if hour == 0 else hour, int(fmod(t_night, HOUR_LEN) / HOUR_LEN * 60)]
	if hour >= 6:
		_win()
		return
	_events(hour)
	# proud
	var drain = 0.11
	for k in ["L", "R"]:
		if door_closed[k]:
			drain += 0.26
		if light_on[k]:
			drain += 0.18
	if os_open:
		drain += 0.12
	power = maxf(0.0, power - drain * dt)
	if dev_power:
		power = 100.0
	power_l.text = "%03d %%  %s" % [int(power), "|".repeat(int(drain / 0.12))]
	power_l.add_theme_color_override("font_color", C_LED if power > 25 else Color("#ff4030"))
	if power <= 0:
		for k in ["L", "R"]:
			door_closed[k] = false
			light_on[k] = false
		if os_open:
			_toggle_os()
	sleep_cd = maxf(0, sleep_cd - dt)
	# AI
	for a in anims:
		a.sleep = maxf(0.0, a.sleep - dt)
		if a.has("info"):
			var st = "u dveří!" if a.i == a.path.size() - 1 else ("pozice %d/%d" % [a.i + 1, a.path.size()])
			a.info.text = "Stav: %s   AI: %d   %s" % [st, a.lvl + hour, "(spí %d s)" % int(a.sleep) if a.sleep > 0 else ""]
		if a.sleep > 0 or dev_freeze:
			continue
		var last = a.path.size() - 1
		if a.i == last:
			a.wait -= dt
			if a.wait <= 0:
				if door_closed[a.side]:
					snd("servo", 0.4)
					a.i = 1 if randf() < 0.6 else 0
					_place(a)
				else:
					_scare(a)
					return
			continue
		a.t -= dt
		if a.t <= 0:
			a.t = 4.5
			if randi() % 20 < a.lvl + hour:
				a.i += 1
				_place(a)
				snd("step", 0.15 if a.i < last else 0.45)
				if a.i == last:
					a.wait = randf_range(5.0, 8.0)
	# dveře a světla
	for k in ["L", "R"]:
		var d: MeshInstance3D = door_mesh[k]
		d.position.y = move_toward(d.position.y, 1.3 if door_closed[k] else 3.9, dt * 8)
		light_node[k].light_energy = 3.0 if light_on[k] else 0.0

func _events(hour: int) -> void:
	if night == 4 and hour == 3 and not ev_done.has("ema"):
		ev_done["ema"] = true
		ghost.position = Vector3(-16.8, 0, -13.3)
		ghost.look_at(Vector3(SEAT.x, 0, SEAT.z), Vector3.UP, true)
		ghost.visible = true
		snd("whisper", 0.9)
		_say("Ema: „Ty čipy… nejsou jejich. Jsou jeho.“", 5)
		get_tree().create_timer(5.0).timeout.connect(func(): ghost.visible = false)
	if night == 5 and hour == 2 and not ev_done.has("surge"):
		ev_done["surge"] = true
		power = maxf(0, power - 18)
		snd("powerdown", 0.9)
		_say("V.W. CORE: přepětí! Proud −18 %", 4)
	if night >= 6 and hour == 4 and not ev_done.has("vw"):
		ev_done["vw"] = true
		snd("whisper", 0.8)
		_say("Z reproduktorů: „N-NOVÝ… TECHNIK.“", 4)

func _scare(a: Dictionary) -> void:
	state = "scare"
	scare_t = 0.0
	scare_who = a
	os_ui.visible = false
	os_open = false
	night_ui.visible = false
	snd(a.scare, 1.0)
	Input.vibrate_handheld(700)

func _win() -> void:
	night_ui.visible = false
	os_ui.visible = false
	os_open = false
	if night == 7:
		_ending()
		return
	state = "win"
	snd("chime", 0.8)
	unlocked = maxi(unlocked, night + 1)
	_save()
	big.text = "6:00 AM\nSměna skončila.\n\nDalší: %d. den – %s" % [night + 1, NIGHT_NAME[night + 1]]
	await get_tree().create_timer(5.0).timeout
	if state == "win":
		big.text = ""
		_start_day(night + 1)

## 7. noc: v 6:00 zhasne, chytí tě a přijde Kroupa
func _ending() -> void:
	state = "ending"
	snd("powerdown", 1.0)
	for a in anims:
		a.i = a.path.size() - 1
		_place(a)
	end_steps = JSON.parse_string(FileAccess.get_file_as_string("res://cut/vw_steps.json"))
	end_i = -1
	end_t = 2.5
	end_bg.visible = true
	big.text = "6:00 AM\n…proud vypadl."

func _ending_tick(dt: float) -> void:
	end_t -= dt
	if end_t > 0:
		return
	end_i += 1
	if end_i >= end_steps.size():
		state = "end"
		big.text = "KONEC\n\n7 NIGHT'S AT VOXIE'S 5 – VOXIEWORKS\nDěkujeme za hraní."
		await get_tree().create_timer(8.0).timeout
		_show_menu()
		return
	var s = end_steps[end_i]
	var who = {"O": "Ty", "K": "Kroupa", "V": "Endo-Voxel Voxie", "B": "Endo-Voxel Hollow Bunny"}.get(s[0], "")
	var a: String = s[2]
	if a.begins_with("card:"):
		big.text = a.substr(5)
		end_t = 3.5
		return
	if s[1] == "":
		end_t = 0.3
		return
	big.text = "%s\n\n%s" % [who, s[1]]
	var vs = "res://sfx/vw_%d.wav" % end_i
	end_t = clampf(s[1].length() * 0.065, 2.4, 5.5) + 0.6
	if ResourceLoader.exists(vs):
		snd("vw_%d" % end_i, 0.9)
		end_t = maxf(end_t, (load(vs) as AudioStream).get_length() + 0.7)
	if s[0] == "K" and end_i < 6:
		snd("step", 0.4)

# ---------------------------------------------------------------- SMYČKA
func _process(dt: float) -> void:
	_touch_hud_tick()
	msg_t -= dt
	if msg_t <= 0:
		msg_l.text = ""
	msg_plate.visible = msg_l.text != ""
	obj_plate.visible = obj_l.text != ""
	_os_tick(dt)
	match state:
		"menu":
			_menu_stage_tick(dt)
			return
		"day":
			_day_move(dt)
			_factory_tick(dt)
		"night":
			_night_tick(dt)
			look_yaw = lerp_angle(look_yaw, -look_side * PI / 2, minf(1.0, dt * 6))
			yaw = look_yaw
		"ending":
			_ending_tick(dt)
			var dk = Color(0, 0, 0, 0.85)
			cam.rotation = Vector3(pitch, 0, 0)
		"scare":
			scare_t += dt
			var n: Node3D = scare_who.node
			var f = -cam.global_transform.basis.z
			n.global_position = cam.global_position + f * 1.15 - Vector3(0, 1.75, 0) + Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.08
			n.look_at(cam.global_position * Vector3(1, 0, 1) + Vector3(0, n.global_position.y, 0), Vector3.UP, true)
			if scare_t > 1.6:
				state = "dead"
				dead_ui.visible = true
				n.visible = false
	cam.rotation = Vector3(pitch, 0, 0)
	player.rotation.y = yaw
	if state == "day":
		var near = task_i < tasks.size() and player.position.distance_to(tasks[task_i][1]) < 2.6
		use_btn.visible = near
	_marker_tick(dt)
	_body_tick(dt)

func _day_move(dt: float) -> void:
	if os_ui.visible:
		return
	var mv = joy_vec
	if Input.is_key_pressed(KEY_W): mv.y -= 1
	if Input.is_key_pressed(KEY_S): mv.y += 1
	if Input.is_key_pressed(KEY_A): mv.x -= 1
	if Input.is_key_pressed(KEY_D): mv.x += 1
	if Input.is_key_pressed(KEY_LEFT): yaw += dt * 2
	if Input.is_key_pressed(KEY_RIGHT): yaw -= dt * 2
	mv = mv.limit_length(1.0)
	var b = Basis(Vector3.UP, yaw)
	var v = b * Vector3(mv.x, 0, mv.y) * (5.0 if Input.is_key_pressed(KEY_SHIFT) else 3.4) * dev_speed
	if dev_noclip:   # DEV: létání skrz zdi ve směru pohledu
		var fw = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(mv.x, 0, mv.y)
		player.position += fw * 6.0 * dev_speed * dt
		if jump_req:
			player.position.y += 0.5
		jump_req = false
		return
	player.velocity = Vector3(v.x, player.velocity.y - 9.8 * dt, v.z)
	if player.is_on_floor():
		player.velocity.y = 0
		if jump_req:
			player.velocity.y = 4.6
			snd("step", 0.3, 0.8)
	jump_req = false
	player.move_and_slide()
	if mv.length() > 0.2 and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < dt:
		snd("step", 0.12)

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_E:
				_use()
			KEY_SPACE:
				jump_req = state == "day"
			KEY_B:
				_toggle_torch()
			KEY_V:
				_toggle_view()
			KEY_Q:
				_turn(-1)
			KEY_R:
				_turn(1)
			KEY_F:
				_toggle_door()
			KEY_L:
				_toggle_light()
			KEY_TAB:
				_toggle_os()
	if state != "day" or os_ui.visible:
		return
	if ev is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= ev.relative.x * 0.004
		pitch = clampf(pitch - ev.relative.y * 0.004, -1.2, 1.2)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if ev.position.x < get_viewport().get_visible_rect().size.x * 0.4 and joy_id < 0:
				joy_id = ev.index
				joy_start = ev.position
			elif look_id < 0:
				look_id = ev.index
		else:
			if ev.index == joy_id:
				joy_id = -1
				joy_vec = Vector2.ZERO
			if ev.index == look_id:
				look_id = -1
	if ev is InputEventScreenDrag:
		if ev.index == joy_id:
			joy_vec = ((ev.position - joy_start) / 90.0).limit_length(1.0)
		elif ev.index == look_id:
			yaw -= ev.relative.x * 0.005
			pitch = clampf(pitch - ev.relative.y * 0.005, -1.2, 1.2)
