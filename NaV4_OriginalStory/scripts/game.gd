extends Node3D
## 7 NIGHT'S AT VOXIE'S 4 – NIGHTMARE (Original Story)
## Emin pokojíček, jaro 1997, bouřka. Jedny dveře, jedna skříň, jedno okno a postel, pod kterou se dá schovat.
## Nightmare Voxie: dveře a okno (baterka). Nightmare Hollow Bunny: skříň (baterka), nebo se objeví za Emou (pod postel).
## Dark Nighttime: ukolébavka se zpomalí a utichne, pak prochází pokojem a hledá Emu. Kdo není pod postelí, toho najde.

const HOUR := 45.0
const EYE := Vector3(0, 1.18, 0.1)
const BED := Vector3(1.02, 0.185, 1.95)      # oči pod postelí
const BED_LOOK := Vector3(-1.0, 0.42, 0.35)
const VIEWS := {"closet": 0.0, "door": PI / 2, "back": PI, "window": -PI / 2}
const ORDER := ["door", "closet", "window", "back"]

var S := "loading"
var msaa0 := 0
var scene_t := 0.0
var t_now := 0.0
var G = null
var store := {}
var keys := {}
var menu_night := 1
var line = null
var Q := []

var env: Environment
var cam: Camera3D
var ema_body: Node3D
var ema_vm: Node3D
var ema_lens: StandardMaterial3D
var pitch := 0.0
var look_down := false
var ema_talk := {}
var torch: SpotLight3D
var post: ColorRect
var hud
var audio
var room
var dark: Node3D      # Dark Nighttime – skutečná (nightmare) podoba
var rewind: Node3D    # DJ Rewind – hodná podoba, za kterou se schovává
var lullaby: AudioStreamPlayer
var whine: AudioStreamPlayer
var doors := {}        # "door"/"window"/"closet" -> [Node3D...] křídla
var door_open_y := {"door": [1.32], "window": [-1.15, 1.15], "closet": [-1.55, 1.55]}
var vox: Node3D
var bun: Node3D
var nm_parts := {}
var rain_player: AudioStreamPlayer
var plush: Node3D
var mini
var build
var menu_f := 0.0
var DEV := {"god": false, "freeze": false, "on": false, "panel": false}
var scene_from_extras := false
## minihry po dané noci (příběhové pořadí); po 7. noci ještě stavba Cocoy a "tenth"
const MINI := {1: "show", 2: "hide", 3: "tubes", 4: "rewind", 5: "shutdown", 6: "car", 7: "pit"}
var after := []            # co se po minihře přehraje dál
var pit_ball: MeshInstance3D
var tapped := {}
## věci v pokojíku, které po 3 klepnutích spustí tajnou minihru
const SECRET := {"birthday": Vector3(-0.98, 1.62, 2.7), "dollhouse": Vector3(1.62, 0.96, -2.38), "plush": Vector3(0.72, 0.85, 2.12), "partner": Vector3(0.0, 1.1, -2.5), "key": Vector3(2.2, 1.6, 0.0)}
var eye_nodes := {}
var d7_bunny: Node3D
var d7_light: OmniLight3D

func _ready() -> void:
	msaa0 = get_viewport().msaa_3d
	# načítací obrazovka Voxie's (přidá se až po celé stavbě scény, ať je navrchu)
	if OS.get_cmdline_user_args().is_empty():
		call_deferred("add_child", preload("res://scripts/studio.gd").new())
	_load_store()
	menu_night = st_get("v4_night", 1)
	var cu = st_get("v4_custom", {})
	for k in CUSTOM:
		CUSTOM[k] = int(cu.get(k, CUSTOM[k]))
	audio = preload("res://scripts/audio.gd").new()
	audio.game = self
	add_child(audio)
	_build()
	mini = preload("res://scripts/mini.gd").new()
	mini.game = self
	build = preload("res://scripts/build.gd").new()
	build.game = self
	add_child(build)
	hud = preload("res://scripts/hud.gd").new()
	hud.game = self
	extra = preload("res://scripts/extra.gd").new()
	extra.game = self
	extra.part = 4
	add_child(extra)
	var pl = CanvasLayer.new()
	pl.layer = 0
	add_child(pl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.material = ShaderMaterial.new()
	post.material.shader = load("res://scripts/post.gdshader")
	pl.add_child(post)
	var hl = CanvasLayer.new()
	hl.layer = 1
	add_child(hl)
	hl.add_child(hud)
	var vl = CanvasLayer.new()
	vl.layer = 50
	add_child(vl)
	vhs = ColorRect.new()
	vhs.set_anchors_preset(Control.PRESET_FULL_RECT)
	vhs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs.material = ShaderMaterial.new()
	vhs.material.shader = load("res://scripts/vhs.gdshader")
	vl.add_child(vhs)
	S = "menu"
	# filmový vzhled nočních můr (scripts/look.gd): fialové světlo zleva, žluté zprava
	for n in ["NightmareVoxie", "NightmareHollowBunny", "DarkNighttime", "DJRewind"]:
		Look.apply(find_child(n, true, false), Color("#9a3cff"), Color("#ffb43c"))
	apply_settings()
	audio.start_menu_song()

# ---------- nastavení ----------
var vhs: ColorRect
var vhs_glitch := 0.0
var vhs_S := ""
const SETTINGS := ["vhs_on", "vhs_amt", "vol_master", "vol_sfx", "vol_amb", "vol_voice", "vol_music", "gfx_q", "show_fps", "cs_subs"]
func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, st_get("vol_master", 1.0))))
	var q: int = st_get("gfx_q", 2)
	get_viewport().scaling_3d_scale = [0.5, 0.7, 1.0, 1.0][q]
	get_viewport().msaa_3d = Viewport.MSAA_2X if q == 3 else msaa0
	get_viewport().positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	audio.apply_volumes()
func reset_settings() -> void:
	for k in SETTINGS:
		store.erase(k)
	st_set("vhs_on", true)
	extra.refresh_cs()
	apply_settings()
func reset_progress() -> void:
	extra.reset()
	for k in store.keys():
		if not k in SETTINGS:
			store.erase(k)
	for k in CUSTOM:
		CUSTOM[k] = CN_DEF[k]
	menu_night = 1
	st_set("v4_night", 1)
## VHS páska přes celou obrazovku: menu a minihry (vzpomínky), nikdy během noci
func _vhs_tick(dt: float) -> void:
	if S != vhs_S:
		vhs_S = S
		vhs_glitch = 1.0
	vhs_glitch = move_toward(vhs_glitch, 0.0, dt * 2.2)
	vhs.visible = st_get("vhs_on", true) and S in ["menu", "custom", "settings", "extras", "devmenu", "dead", "win", "end", "mini", "tape"]
	var amt: float = st_get("vhs_amt", 1.0) * (0.6 if S == "mini" else 1.0)
	vhs.material.set_shader_parameter("amt", amt)
	vhs.material.set_shader_parameter("glitch", (vhs_glitch * 0.8 + (0.35 if randf() < 0.01 else 0.0)) * minf(1.0, amt))

func _loop(p: String, db: float) -> AudioStreamPlayer:
	var a = AudioStreamPlayer.new()
	var w: AudioStreamWAV = load(p).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(w.get_length() * w.mix_rate)
	a.stream = w
	a.volume_db = db
	add_child(a)
	return a

func _gaabb(n: Node3D) -> AABB:
	var a = AABB()
	var first = true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var aa = mi.global_transform * mi.get_aabb()
		a = aa if first else a.merge(aa)
		first = false
	return a

func make_font() -> Font:
	var f: FontFile = load("res://fonts/mono.ttf")
	var sy: FontFile = load("res://fonts/symbols.ttf")
	var em: FontFile = load("res://fonts/emoji.ttf")
	for x in [f, sy, em]:
		x.allow_system_fallback = false
	f.fallbacks = [sy, em]
	return f
func _load_store() -> void:
	if FileAccess.file_exists("user://v4os.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://v4os.json"))
		if d is Dictionary:
			store = d
func st_get(k: String, d):
	return store.get(k, d)
func st_set(k: String, v) -> void:
	store[k] = v
	var f = FileAccess.open("user://v4os.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(store))
static func ease_io(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0
static func pick(a: Array):
	return a[randi() % a.size()]

# ------------------------------------------------------------------ svět
func _build() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#020104")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6a62a8")
	env.ambient_light_energy = 0.40
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color("#05040a")
	env.fog_density = 0.02
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	room = preload("res://scripts/room.gd").new()
	room.game = self
	add_child(room)
	plush = room.plush
	doors.door = [room.m["door"]]
	doors.window = [room.m["window_L"], room.m["window_R"]]
	doors.closet = [room.m["closet_L"], room.m["closet_R"]]
	# noční můry
	var NM = preload("res://scripts/nm.gd")
	vox = NM.make_voxie()
	bun = NM.make_bunny()
	dark = NM.make_dark()
	rewind = NM.make_rewind()
	for n in [vox, bun, dark, rewind]:
		add_child(n)
		nm_parts[n] = NM.parts(n)
		n.visible = false
		var p = nm_parts[n][0]
		var el = OmniLight3D.new()
		el.light_color = Color({vox: "#ff2010", bun: "#ffe0a0", dark: "#ff7a60", rewind: "#a060ff"}[n])
		el.light_energy = 1.0
		el.omni_range = 1.5
		p.head.add_child(el)
		el.position = Vector3(0, 0.3, 0.45)
		eye_nodes[n] = [el, p.eye_L, p.eye_R]
	cam = Camera3D.new()
	cam.fov = 72
	cam.near = 0.05
	cam.far = 40
	add_child(cam)
	cam.current = true
	torch = SpotLight3D.new()
	torch.light_color = Color("#fff4d8")
	torch.light_energy = 0
	torch.spot_range = 10
	torch.spot_angle = 26
	torch.shadow_enabled = true
	cam.add_child(torch)
	_build_ema()
	torch.position = Vector3(0.2, -0.15, -0.6)
	rain_player = AudioStreamPlayer.new()
	rain_player.bus = "amb"
	var rs: AudioStreamWAV = load("res://sfx/rain.wav").duplicate()
	rs.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rs.loop_end = int(rs.get_length() * rs.mix_rate)
	rain_player.stream = rs
	rain_player.volume_db = -14
	add_child(rain_player)
	lullaby = _loop("res://sfx/lullaby.wav", -11)
	whine = _loop("res://sfx/dn_reverse.wav", -9)

# ------------------------------------------------------------------ titulky
# ------------------------------------------------------------------ Ema (hráčka): tělo při pohledu dolů, ruka s baterkou
func _ebox(par: Node3D, sz: Vector3, c: Color, pos: Vector3, emit := false) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	m.mesh = b
	var mt = StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = 0.8
	m.material_override = mt
	m.position = pos
	par.add_child(m)
	return m

func _build_ema() -> void:
	var shirt = Color("#f080b8")
	var pants = Color("#c03a88")
	var skin = Color("#f0c8a0")
	ema_body = Node3D.new()
	add_child(ema_body)
	# stojí na koberci v pyžamu a papučích
	_ebox(ema_body, Vector3(0.27, 0.36, 0.16), shirt, Vector3(0, -0.40, 0.10))
	for s in [-1, 1]:
		_ebox(ema_body, Vector3(0.11, 0.50, 0.12), pants, Vector3(0.07 * s, -0.80, 0.08))
		_ebox(ema_body, Vector3(0.10, 0.08, 0.20), Color("#f4f0f4"), Vector3(0.07 * s, -1.10, 0.04))
	# pravá ruka s baterkou – drží se u kamery (rovná ruka podél pohledu)
	ema_vm = Node3D.new()
	cam.add_child(ema_vm)
	var vm_s = Node3D.new()
	vm_s.position = Vector3(0.2, -0.2, 0)
	vm_s.scale = Vector3.ONE * 0.8
	ema_vm.add_child(vm_s)
	_ebox(vm_s, Vector3(0.075, 0.075, 0.36), shirt, Vector3(0, -0.01, -0.16))
	_ebox(vm_s, Vector3(0.08, 0.08, 0.05), Color("#e060a0"), Vector3(0, -0.01, -0.33))
	_ebox(vm_s, Vector3(0.07, 0.075, 0.09), skin, Vector3(0, 0, -0.39))
	_ebox(vm_s, Vector3(0.025, 0.03, 0.06), skin, Vector3(-0.04, 0.012, -0.4))
	# baterka: tělo, rýhovaný úchop, vypínač, hlava s reflektorem, sklo, koncovka, poutko
	var fl = Node3D.new()
	fl.position = Vector3(0, 0.03, -0.4)
	vm_s.add_child(fl)
	var cyl = func(r1: float, r2: float, h: float, z: float, c: Color, met := 0.6, rough := 0.35) -> MeshInstance3D:
		var m = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = r1
		cm.bottom_radius = r2
		cm.height = h
		cm.radial_segments = 20
		m.mesh = cm
		var mt = StandardMaterial3D.new()
		mt.albedo_color = c
		mt.metallic = met
		mt.roughness = rough
		m.material_override = mt
		m.rotation.x = -PI / 2
		m.position = Vector3(0, 0, z)
		fl.add_child(m)
		return m
	var blue = Color("#2f6fc0")
	cyl.call(0.026, 0.026, 0.2, 0.02, blue, 0.4, 0.3)
	for i in 6:
		cyl.call(0.0285, 0.0285, 0.008, 0.07 - i * 0.022, Color("#1a3a70"), 0.2, 0.7)
	cyl.call(0.024, 0.026, 0.03, 0.135, Color("#202024"), 0.3, 0.6)
	cyl.call(0.012, 0.012, 0.006, 0.152, Color("#c0c0c8"), 0.9, 0.2)
	var tor = MeshInstance3D.new()
	var tm = TorusMesh.new()
	tm.inner_radius = 0.008
	tm.outer_radius = 0.013
	tor.mesh = tm
	tor.rotation.z = PI / 2
	tor.position = Vector3(0, 0, 0.165)
	fl.add_child(tor)
	cyl.call(0.03, 0.026, 0.03, -0.095, Color("#c8ccd4"), 0.9, 0.2)
	cyl.call(0.042, 0.03, 0.06, -0.14, blue, 0.4, 0.3)
	cyl.call(0.045, 0.045, 0.012, -0.175, Color("#d8dce4"), 0.95, 0.15)
	var refl = cyl.call(0.04, 0.02, 0.02, -0.168, Color("#f0f0f0"), 1.0, 0.05)
	refl.rotation.x = PI / 2
	var btn = MeshInstance3D.new()
	var bb = BoxMesh.new()
	bb.size = Vector3(0.018, 0.012, 0.03)
	btn.mesh = bb
	var bmt = StandardMaterial3D.new()
	bmt.albedo_color = Color("#e03030")
	btn.material_override = bmt
	btn.position = Vector3(0, 0.03, -0.06)
	fl.add_child(btn)
	var lens = cyl.call(0.038, 0.038, 0.004, -0.183, Color("#fff4d8"))
	ema_lens = lens.material_override
	ema_lens.emission_enabled = true
	ema_lens.emission = Color("#fff4d8")

func set_look_down(v: bool) -> void:
	if v and not look_down and G and not ema_talk.has("down"):
		ema_talk["down"] = true
		say("E", "My hands are shaking.")
	look_down = v

func _ema_tick(dt: float) -> void:
	var on = S == "play" or S == "intro" or S == "scare"
	var hid: float = G.hide if G else 0.0
	ema_body.visible = on and hid < 0.1
	ema_vm.visible = on and (hid < 0.1 or (hid > 0.95 and G.light))
	pitch = lerpf(pitch, -0.9 if look_down and S == "play" else 0.0, minf(1.0, dt * 7))
	if not on:
		return
	ema_body.position = EYE
	ema_body.rotation = Vector3(0, G.yaw if G else 0.0, 0)
	var lit_on = G != null and G.light and not G.batLock
	ema_lens.emission_energy_multiplier = 3.0 if lit_on else 0.0
	var f: float = G.fear if G else 0.0
	ema_vm.position = Vector3(sin(t_now * 1.3) * 0.004, sin(t_now * 2.1) * 0.004 + (sin(t_now * 40) * 0.003 * f), 0)
	ema_vm.rotation = Vector3(-pitch * 0.35, 0, 0)

const EMA_HOUR := {1: "One o'clock... still so long.", 2: "Two. I wish Dad would come.", 3: "Three. This is the worst hour.", 4: "It's four already. Hold on, Ema.", 5: "Five. It will be light soon."}
const EMA_IDLE := ["Cocoa, are you here with me?", "DJ Rewind looks different in the dark.", "It's just a dream. It's just a dream.", "I can hear footsteps...", "Why does he keep looking for me?", "Hollow Bunny... I don't want to play anymore.", "Dad, where are you?", "I can't fall asleep.", "This storm never ends."]
const EMA_REPEL := ["Go away!", "He ran away... for now.", "He is scared of the light. It works.", "Leave me alone!"]

func _ema_chatter(dt: float) -> void:
	var h = hour()
	if h != ema_talk.get("h", 0) and EMA_HOUR.has(h):
		ema_talk["h"] = h
		say("E", EMA_HOUR[h])
	if G.bat < 20 and not ema_talk.get("bat", false):
		ema_talk["bat"] = true
		say("E", pick(["The flashlight is dying... please, not now.", "I have to save the light."]))
	elif G.bat > 60:
		ema_talk["bat"] = false
	ema_talk["idle"] = ema_talk.get("idle", randf_range(20, 35)) - dt
	if ema_talk.idle <= 0:
		ema_talk.idle = randf_range(25, 45)
		if line == null and Q.is_empty() and G.fear < 0.3 and G.dn.stage == 0:
			say("E", pick(EMA_IDLE))

func say(who: String, t: String) -> void:
	Q.append([who, t])
## náhodná hláška noční můry pro danou chvíli
func nm_say(who: String, when: String, chance := 1.0) -> void:
	if randf() > chance:
		return
	var c = audio.NVL.filter(func(q): return q[0] == who and q[1] == when)
	if c.size():
		Q.clear()
		line = null
		say({"vox": "NV", "bun": "NB", "dn": "DN", "dj": "DJ"}[who], pick(c)[2])
func tick_lines(dt: float) -> void:
	if line:
		line.age += dt
		if line.age > line.dur:
			line = null
	if line == null and Q.size():
		var n = Q.pop_front()
		var d = audio.voice(n[1], 0.8) if audio.AUD.voice.has(n[1]) or audio.NV.has(n[1]) else clampf(n[1].length() * 0.06, 2.0, 5.0)
		line = {"who": n[0], "t": n[1], "dur": maxf(d + 0.9, 2.2), "age": 0.0}

func talking(who: String) -> bool:
	return line != null and line.who == who and line.age < line.dur - 0.4

# ------------------------------------------------------------------ noc
const CN_DEF := {"vox": 5, "bun": 5, "dn": 5, "weakBat": 0, "storm": 0, "noLull": 0, "preset": 0}
var extra
var CUSTOM := CN_DEF.duplicate()
const CN := preload("res://scripts/cn.gd")
const CN_PRESETS := [["CUSTOM", {}], ["KNOCK KNOCK", {"vox": 30, "bun": 0, "dn": 0}], ["HIDE AND SEEK", {"vox": 0, "bun": 30, "dn": 0}], ["PUPPET SHOW", {"vox": 0, "bun": 0, "dn": 30}],
	["BAD DREAM", {"vox": 10, "bun": 10, "dn": 10}], ["NO SLEEP", {"vox": 25, "bun": 25, "dn": 0}], ["20/20/20", {"vox": 20, "bun": 20, "dn": 20}], ["40/40/40", {"vox": 40, "bun": 40, "dn": 40}]]
func cn_on(k: String) -> bool:
	return G != null and G.custom and int(CUSTOM.get(k, 0)) == 1
func lvl(who: String, per_hour := 0.0) -> float:
	var h = hour() * per_hour
	return (minf(CUSTOM[who], 20) - 4) * 0.35 + maxf(0, CUSTOM[who] - 20) * 0.12 + h if G.custom else (G.night - 1) * 0.7 + h
func open_custom() -> void:
	if S != "menu":
		to_menu()
	S = "custom"
	scene_t = 0.0
func start_custom() -> void:
	audio.stop_menu_song()
	st_set("v4_custom", CUSTOM)
	new_night(5)
	G.custom = true
	var T = {"vox": [18.0, 5.0], "bun": [26.0, 7.0], "dn": [46.0, 22.0]}
	for k in T:
		G[k].t = 1e9 if CUSTOM[k] <= 0 else maxf(T[k][1], T[k][0] * randf_range(0.85, 1.15) - maxf(0.0, lvl(k)) * T[k][0] * 0.11)
	scene_from_extras = false
	S = "intro"
	scene_t = 0.0
## barevný míček z bazénku: od 2. noci v pokojíku, každou noc blíž k posteli
func _place_ball(n: int) -> void:
	if pit_ball == null:
		pit_ball = MeshInstance3D.new()
		var sm = SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		pit_ball.mesh = sm
		var mt = StandardMaterial3D.new()
		mt.albedo_color = Color("#e84848")
		mt.roughness = 0.35
		pit_ball.material_override = mt
		add_child(pit_ball)
	pit_ball.visible = n >= 2
	pit_ball.position = Vector3(-1.05, 0.07, -2.3).lerp(Vector3(0.12, 0.07, -1.72), clampf((n - 2) / 5.0, 0, 1))
func new_night(n: int) -> void:
	ema_talk = {}
	look_down = false
	var lv = (n - 1) * 0.7
	_place_ball(n)
	tapped = {}
	G = {
		"night": n, "custom": false, "t": 0.0, "view": "closet", "yaw": 0.0, "light": false, "bat": 100.0, "batLock": false,
		"fear": 0.0, "boltT": randf_range(6, 12), "flash": 0.0, "thunderT": -1.0,
		# Nightmare Voxie: chodí mezi chodbami, u dveří otevírá
		"vox": {"side": "door", "stage": 0, "t": maxf(5.0, randf_range(14, 22) - lv * 3), "open": 0.0, "lit": 0.0, "flinch": 0.0},
		# Nightmare Hollow Bunny: ve skříni
		"bun": {"side": "closet", "stage": 0, "t": (6.0 if n >= 7 else maxf(8.0, randf_range(26, 36) - lv * 4)), "open": 0.0, "lit": 0.0, "flinch": 0.0},
		# Dark Nighttime: 0 čeká, 1 ukolébavka se zpomaluje, 2 slézá ze stropu, 3 prochází pokojem, 4 odchází
		"dn": {"stage": 0, "t": maxf(24.0, randf_range(46, 60) - lv * 4), "wp": 0, "peek": 0.0, "k": 0.0},
		"hide": 0.0, "hiding": false, "rush": false,
		"hurt": 0.0, "dead_by": "",
	}
	if n == 7:
		# poslední noc: Ema už ví, co udělal – přichází jen Hollow Bunny, zato odevšad
		G.vox.t = 1e9
		G.dn.t = 1e9
	if n == 6:
		G.vox.t = 1e9
		G.bun.t = 1e9
		G.dn.t = 1e9
	for k in doors:
		for d in doors[k]:
			d.rotation.y = 0.0
	_hide_all()
	Q.clear()
	line = null
func _hide_all() -> void:
	vox.visible = false
	bun.visible = false
	dark.visible = false
	rewind.visible = false
	if room:
		room.dim = 1.0
		room.reel_v = 1.0
		room.set_flash(0.0)
	if lullaby:
		lullaby.stop()
		whine.stop()
func start_night(n: int) -> void:
	audio.stop_menu_song()
	new_night(n)
	scene_from_extras = false
	if n == 4:
		start_d4()
		return
	if n == 7:
		start_d7()
		return
	S = "intro"
	scene_t = 0.0
func start_build(extras := false) -> void:
	S = "build"
	scene_t = 0.0
	scene_from_extras = extras
	if G == null:
		new_night(7)
	vox.visible = false
	bun.visible = false
	torch.light_energy = 0
	audio.stop_menu_song()
	build.start(extras)
func start_mini(kind: String, extras := false) -> void:
	S = "mini"
	scene_t = 0.0
	scene_from_extras = extras
	if extras:
		after = []
	keys = {}
	mini.start(kind, extras)
	audio.stop_menu_song()
## další část po noci: minihry za sebou, pak výsledek
func next_after() -> void:
	if after.is_empty():
		to_menu()
		return
	var k: String = after.pop_front()
	if k == "win":
		S = "win"
		scene_t = 0.0
		audio.sfx("chime", 1.0)
	elif k == "end":
		S = "end"
		scene_t = 0.0
	elif k == "build":
		start_build(false)
	else:
		start_mini(k)
func secrets_found() -> int:
	return st_get("v4_pieces", []).size()
## klepnutí na věc v pokojíku (p v bodech obrazovky)
func tap_room(p: Vector2) -> void:
	if G == null or G.custom or G.hiding or G.has("secret"):
		return
	for k in SECRET:
		var w: Vector3 = SECRET[k]
		if cam.is_position_behind(w):
			continue
		if cam.unproject_position(w).distance_to(p) < get_viewport().get_visible_rect().size.y * 0.13:
			tapped[k] = tapped.get(k, 0) + 1
			audio.sfx("click", 0.25 + 0.15 * tapped[k])
			if tapped[k] >= 3:
				G.secret = k
				audio.sfx("whisper", 0.8)
			return
func end_scene() -> void:
	if d7_bunny:
		d7_bunny.visible = false
	if d7_light:
		d7_light.visible = false
	bun.visible = false
	Q.clear()
	line = null
	if scene_from_extras:
		rain_player.stop()
		S = "extras"
		scene_t = 0.0
		audio.start_menu_song()
	else:
		S = "intro"
		scene_t = 0.0
func begin_play() -> void:
	S = "play"
	scene_t = 0.0
	rain_player.play()
	lullaby.pitch_scale = 1.0
	lullaby.volume_db = -11
	lullaby.play()
	audio.sfx("thunder", 0.7, 0.4)
	G.flash = 0.25
	say("E", "Mum? Dad?")
	say("E", "That storm again.")
	if G.night == 7:
		say("E", "I know what you did.")
		nm_say("bun", "n7")
	if G.night == 1 and not G.custom:
		say("E", "They are scared of the light. Dad said so.")
		say("E", "When the lullaby stops, I have to hide under the bed.")

func hour() -> int:
	return int(G.t / HOUR) if G else 0

func play_tick(dt: float) -> void:
	G.t += dt
	if G.t >= HOUR * 6:
		return win_night()
	if cn_on("noLull"):
		lullaby.volume_db = -80.0   # bez ukolébavky: Dark Nighttime poznáš jen podle světla a kotoučů
	tick_lines(dt)
	_ema_chatter(dt)
	# otáčení (plynulé)
	var target = VIEWS[G.view]
	G.yaw = lerp_angle(G.yaw, target, minf(1.0, dt * 9))
	# baterka
	if G.light and not G.batLock:
		G.bat = maxf(0, G.bat - dt * (0.0 if DEV.god else (9.0 + G.night * 0.6) * (1.5 if cn_on("weakBat") else 1.0)))
		if G.bat <= 0:
			G.batLock = true
			audio.sfx("powerdown", 0.4)
	else:
		G.bat = minf(100, G.bat + dt * 5.5)
		if G.batLock and G.bat > 25:
			G.batLock = false
	torch.light_energy = 2.6 * (0.9 + 0.1 * sin(t_now * 40)) if G.light and not G.batLock else 0.0
	# bouřka
	storm_tick(dt)
	_hide_tick(dt)
	if S != "play":
		return
	if DEV.freeze:
		return
	_dark_tick(dt)
	if S != "play":
		return
	_enemy_tick("vox", dt)
	if S != "play":
		return
	_enemy_tick("bun", dt)
	if S != "play":
		return
	# strach: tlukot srdce, když je něco otevřené
	var danger = maxf(maxf(G.vox.open, G.bun.open), [0.0, 0.7, 1.0, 1.0, 0.4][G.dn.stage])
	G.fear = move_toward(G.fear, danger, dt * 0.8)
	if G.fear > 0.3 and fmod(t_now, 1.0 - G.fear * 0.55) < dt:
		audio.sfx("heart", 0.2 + G.fear * 0.5)

func storm_tick(dt: float) -> void:
	G.boltT -= dt
	if G.boltT <= 0:
		G.boltT = (randf_range(10, 24) - G.night) * (0.3 if cn_on("storm") else 1.0)
		G.flash = 0.35
		room.new_bolt()
		G.thunderT = randf_range(0.4, 1.6)
	if G.thunderT > 0:
		G.thunderT -= dt
		if G.thunderT <= 0:
			audio.sfx("thunder", randf_range(0.6, 1.0), 0.5)
	G.flash = maxf(0, G.flash - dt)
	var f = 0.0
	if G.flash > 0:
		f = 1.0 if fmod(G.flash, 0.12) > 0.05 else 0.25
	room.set_flash(f)

## je pohled a baterka namířená na danou stranu?
func lit(side: String) -> bool:
	return G.light and not G.batLock and G.hide < 0.1 and not look_down and G.view == side and absf(wrapf(G.yaw - VIEWS[side], -PI, PI)) < 0.25

func _set_open(side: String, k: float) -> void:
	var ys = door_open_y[side]
	for i in doors[side].size():
		doors[side][i].rotation.y = ys[i] * k

# ---------- pod postelí
func set_hide(v: bool) -> void:
	if S != "play" or G.hiding == v:
		return
	G.hiding = v
	look_down = false
	audio.sfx("whoosh", 0.35)
	if v and not ema_talk.has("hid"):
		ema_talk["hid"] = true
		say("E", "Quiet. Not a sound.")
func _hide_tick(dt: float) -> void:
	G.hide = move_toward(G.hide, 1.0 if G.hiding else 0.0, dt / (0.75 if G.hiding else 0.9))
func safe() -> bool:
	return G.hide > 0.82
func hunted() -> bool:
	return G.dn.stage > 0 or (G.bun.side == "behind" and G.bun.stage >= 2)

# ---------- Dark Nighttime: prochází pokojem a hledá Emu; jediná záchrana je být pod postelí (a zhasnout baterku)
const DN_S := 0.80
const DN_IN := Vector3(0.66, 0, -1.95)
const DN_WP := [[Vector3(0.05, 0, -1.45), PI, 1.7], [Vector3(-1.35, 0, -1.15), PI, 0.9], [Vector3(-1.35, 0, 0.95), 0.25, 1.3], [Vector3(-0.50, 0, 1.62), PI / 2, 3.0], [Vector3(0.45, 0, -0.35), PI / 2, 1.0]]
func _dark_tick(dt: float) -> void:
	var D = G.dn
	var lv = lvl("dn", 0.25)
	match D.stage:
		0:
			D.t -= dt
			room.dim = move_toward(room.dim, 1.0, dt * 0.6)
			room.reel_v = move_toward(room.reel_v, 1.0, dt)
			lullaby.pitch_scale = maxf(0.2, room.reel_v)
			# nepřijde, dokud je ve dveřích nebo ve skříni někdo jiný
			if D.t <= 0 and G.vox.stage < 2 and G.bun.stage < 2:
				D.stage = 1
				D.t = maxf(5.0, 9.0 - lv * 0.55)
				D.t0 = D.t
				D.k = 0.0
				D.w = false
				rewind.visible = true
				rewind.position = DN_IN + Vector3(0, 2.6, 0)
				rewind.rotation = Vector3(0, -0.6, 0)
				audio.sfx("laugh_d", 0.35, 0.5)
				say("E", "DJ Rewind? The lullaby... it's slowing down.")
				nm_say("dj", "warn")
		1:
			# DJ Rewind: přetvařuje se, tančí a hraje, dokud ukolébavka neutichne
			D.t -= dt
			D.k = minf(1.0, D.k + dt / 1.3)
			var k = clampf(D.t / D.t0, 0, 1)
			room.reel_v = k
			room.dim = 0.25 + 0.75 * k
			lullaby.pitch_scale = 0.35 + 0.65 * k
			rewind.position = DN_IN + Vector3(0, 2.6 * (1.0 - ease_io(D.k)) + absf(sin(t_now * 5.0)) * 0.05 * k, 0)
			rewind.rotation.y = -0.45 + sin(t_now * 2.5) * 0.22 * k
			_dn_pose(dt, 0.0, 0.5 + 0.5 * k, 0.0, rewind)
			if D.t < 2.2 and not D.w:
				D.w = true
				audio.sfx("scratch", 0.9, 0.5)
			if D.t <= 0:
				D.w = false
				D.stage = 2
				D.k = 0.0
				lullaby.stop()
				whine.play()
				audio.sfx("laugh_d", 0.9, 0.5)
				audio.sfx("servo", 0.8, 0.5)
				nm_say("dn", "enter")
		2:
			# proměna: škube sebou, obě podoby se střídají, nakonec zůstane nightmare
			D.k = minf(1.0, D.k + dt / 2.4)
			room.dim = 0.12
			room.reel_v = -1.6
			_morph(dt, D.k, DN_IN)
			if D.k > 0.55 and not D.w:
				D.w = true
				audio.sfx("scratch", 1.0, 0.5)
			if D.k >= 1.0:
				rewind.visible = false
				dark.visible = true
				if not safe():
					return jumpscare("dn")
				D.stage = 3
				D.w = false
				D.wp = 0
				D.t = 0.0
				D.peek = 0.0
				D.lt = 0.0
		3:
			var w = DN_WP[D.wp]
			var to: Vector3 = w[0]
			var d = to - dark.position
			d.y = 0
			var moving = d.length() > 0.05 and D.t <= 0.0
			if moving:
				var step = minf(d.length(), dt * (1.05 + lv * 0.05))
				dark.position += d.normalized() * step
				dark.rotation.y = lerp_angle(dark.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 7))
				D.w2 = D.get("w2", 0.0) + dt
				if D.w2 > 0.42:
					D.w2 = 0.0
					audio.sfx("step", 0.45, clampf(dark.position.x / 2.0, -0.9, 0.9))
			else:
				if D.t <= 0.0:
					audio.sfx("servo", 0.5)
				D.t += dt
				dark.rotation.y = lerp_angle(dark.rotation.y, w[1], minf(1.0, dt * 6))
				if D.wp == 0:
					_set_open("closet", clampf(sin(clampf(D.t / w[2], 0, 1) * PI) * 1.4, 0, 1))
				if D.wp == 3:
					# shýbne se a nakoukne pod postel
					D.peek = ease_io(clampf(minf(D.t / 0.7, (w[2] - D.t) / 0.5), 0, 1))
					if D.t > 0.5 and not D.get("w", false):
						D.w = true
						audio.sfx("breath", 1.0)
						nm_say("dn", "peek")
				if D.t > w[2]:
					D.t = 0.0
					D.peek = 0.0
					D.w = false
					_set_open("closet", 0.0)
					D.wp += 1
					if D.wp == 2:
						nm_say("dn", "search")
					if D.wp >= DN_WP.size():
						D.stage = 4
						D.k = 0.0
						D.off = dark.position
						# zase se tváří jako hodný DJ Rewind a zamává
						dark.visible = false
						rewind.visible = true
						rewind.rotation = dark.rotation
						audio.sfx("scratch", 0.7)
						nm_say("dj", "leave")
						return
			_dn_pose(dt, 1.0 if moving else 0.0, 0.25, D.peek)
			# vylezla dřív, nebo pod postelí svítí
			D.lt = D.get("lt", 0.0) + dt if (G.light and not G.batLock) else 0.0
			if not safe() or D.lt > 0.6:
				return jumpscare("dn")
		4:
			D.k += dt / 2.4
			rewind.position = D.off + Vector3(0, 2.7 * ease_io(clampf(D.k * 1.5 - 0.5, 0, 1)), 0)
			_dn_pose(dt, 0.0, 0.8, 0.0, rewind)
			nm_parts[rewind][0].arm1_R.rotation = Vector3(-0.4, 0, 2.5 + sin(t_now * 9.0) * 0.35)
			if D.k >= 1.0:
				_dn_leave()
				say("E", "He's gone. I can come out.")
## proměna DJ Rewind -> Dark Nighttime (k 0..1)
func _morph(dt: float, k: float, at: Vector3, yaw := -0.6) -> void:
	var t = floorf(t_now * 16.0) / 16.0
	var on: bool = k >= 0.98 or (k > 0.25 and fposmod(sin(t * 91.7) * 43.7, 1.0) < (k - 0.15) * 1.1)
	var n: Node3D = dark if on else rewind
	dark.visible = on
	rewind.visible = not on
	n.position = at + Vector3(sin(t * 71.0), 0, cos(t * 57.0)) * 0.05 * sin(k * PI)
	n.rotation = Vector3(0, yaw + sin(t * 63.0) * 0.35 * sin(k * PI), 0)
	_dn_pose(dt, 0.0, 0.4 + k, 0.0, n)
	var p = nm_parts[n][0]
	p.head.rotation += Vector3(sin(t * 47.0) * 0.4, 0, sin(t * 83.0) * 0.6) * sin(k * PI)
	p.chest.scale = Vector3(1.0, 1.0 + 0.12 * sin(k * PI) * absf(sin(t * 39.0)), 1.0)
	n.scale = Vector3.ONE * DN_S * lerpf(1.0, 1.05, k)
func _dn_leave() -> void:
	var D = G.dn
	var lv = lvl("dn", 0.25)
	D.stage = 0
	D.w = false
	D.peek = 0.0
	D.t = maxf(26.0, randf_range(44, 60) - lv * 4)
	dark.visible = false
	rewind.visible = false
	whine.stop()
	_set_open("closet", 0.0)
	room.reel_v = 0.3
	lullaby.pitch_scale = 0.3
	lullaby.play()

## loutka: trhavý pohyb (12 snímků/s), čtyři ruce hrají na neviditelné desky, uši-desky a gramofon se točí
func _dn_pose(dt: float, walk: float, spread: float, peek := 0.0, n: Node3D = null) -> void:
	if n == null:
		n = dark
	var evil: bool = n == dark
	var pb = nm_parts[n]
	var p = pb[0]
	var t = floorf(t_now * 12.0) / 12.0
	n.scale = Vector3.ONE * DN_S
	p.chest.scale = Vector3.ONE
	p.disc.rotation.z -= dt * 5.0
	p.ear_L.rotation.x += dt * 4.0
	p.ear_R.rotation.x -= dt * 4.0
	for e in ["eye_L", "eye_R"]:
		p[e].rotation.z += dt * (3.5 if e == "eye_L" else -3.5)
	p.eq.scale.y = 0.7 + 0.5 * absf(sin(t * 9.0)) * absf(sin(t * 3.7))
	var g = sin(t * 7.0) * walk
	p.leg_L.rotation = Vector3(g * 0.55 - peek * 1.55, 0, -0.04)
	p.leg_R.rotation = Vector3(-g * 0.55 - peek * 1.35, 0, 0.04)
	p.shin_L.rotation.x = maxf(0, -sin(t * 7.0 - 0.7)) * walk * 0.9 + peek * 2.3
	p.shin_R.rotation.x = maxf(0, sin(t * 7.0 - 0.7)) * walk * 0.9 + peek * 2.2
	p.hips.position.y = 1.05 + absf(cos(t * 7.0)) * 0.03 * walk - peek * 0.62
	p.chest.rotation = Vector3(0.12 * walk + peek * 2.0, sin(t * 1.4) * 0.12 * (1.0 - peek), sin(t * 7.0) * 0.05 * walk)
	var tw = 0.35 if fmod(t_now * 1.3, 2.9) < 0.12 else 0.0
	p.head.rotation = Vector3(0.10 - peek * 2.05, sin(t * 0.9) * 0.55 * (1.0 - peek), sin(t * 1.7) * 0.18 + tw * (1.0 - peek) + peek * 0.38)
	p.jaw.rotation.x = 0.10 + 0.12 * absf(sin(t * 5.0)) + peek * 0.35
	for s in [["L", 1.0], ["R", -1.0]]:
		var q: float = s[1]
		var a = t * 2.6 + (0.0 if q > 0 else 1.9)
		p["arm1_" + s[0]].rotation = Vector3(-0.35 - 0.35 * sin(a) - peek * 0.9, 0, -q * (0.55 + spread * 1.15 + 0.15 * sin(a * 0.7)) * (1.0 - peek * 0.6))
		p["fore1_" + s[0]].rotation = Vector3(-0.9 - 0.4 * sin(a + 1.0), 0, q * 0.2)
		p["arm2_" + s[0]].rotation = Vector3(-0.45 + 0.35 * sin(a + 2.2) - peek * 0.8, 0, -q * (0.25 + spread * 0.5))
		p["fore2_" + s[0]].rotation = Vector3(-1.15 - 0.35 * sin(a * 1.3), 0, q * 0.35)
		p["hand1_" + s[0]].rotation = Vector3(-0.3 + 0.4 * sin(a * 1.7), 0, 0.3 * sin(a))
		p["hand2_" + s[0]].rotation = Vector3(-0.2 + 0.4 * sin(a * 2.1), 0, 0)
	if peek > 0.01:
		# jedna ruka šmátrá pod postelí, ostatní se opírají o podlahu
		var fl = sin(t * 5.0) * 0.12
		for q in [["arm1_L", Vector3(-3.40, 0.0, -0.42 + fl)], ["fore1_L", Vector3(-0.10 + fl, 0, 0)], ["hand1_L", Vector3(-0.25 + fl * 2.0, 0, 0)], ["arm1_R", Vector3(-2.9, 0, 0.75)], ["fore1_R", Vector3(-0.5, 0, 0)], ["arm2_L", Vector3(-2.6, 0, -0.7)], ["arm2_R", Vector3(-2.5, 0, 0.7)]]:
			p[q[0]].rotation = p[q[0]].rotation.lerp(q[1], peek)
	if evil:
		# nightmare podoba: shrbená, otevřená tlama, cuká sebou
		p.chest.rotation.x += 0.22 * (1.0 - peek)
		p.head.rotation.x -= 0.16 * (1.0 - peek)
		p.jaw.rotation.x += 0.34 * (1.0 - peek * 0.6)
		p.disc.rotation.z -= dt * 4.0
	else:
		p.jaw.rotation.x *= 0.35
	eye_nodes[n][0].light_energy = (0.55 if evil else 0.7) + 0.2 * sin(t * 9.0)

# ---------- Voxie (dveře, okno), Hollow Bunny (skříň, nebo se objeví za Emou)
func _place(n: Node3D, side: String, k: float) -> void:
	n.visible = k > 0.08
	n.rotation = Vector3.ZERO
	match side:
		"closet":
			n.scale = Vector3.ONE * 0.68
			n.position = Vector3(0, -0.02, -2.98 + 0.42 * k)
		"door":
			n.scale = Vector3.ONE * 0.72
			n.position = Vector3(-3.05 + 0.55 * k, 0, 0.12 * (1.0 - k))
			n.rotation = Vector3(0, PI / 2, 0.06 * k)
		"window":
			n.scale = Vector3.ONE * 0.80
			n.position = Vector3(3.15 - 0.30 * k, -0.12, 0)
			n.rotation = Vector3(0, -PI / 2, 0)
		"behind":
			n.visible = true
			n.scale = Vector3.ONE * 0.74
			n.position = Vector3(-0.42, 0, 1.75)
			n.rotation = Vector3(0, PI, 0)

func _pan(side: String) -> float:
	return -0.9 if side == "door" else (0.9 if side == "window" else 0.0)

func _enemy_tick(who: String, dt: float) -> void:
	var E = G[who]
	var node: Node3D = vox if who == "vox" else bun
	var lv = lvl(who, 0.3)
	match E.stage:
		0:
			# dokud hledá Dark Nighttime, ostatní čekají
			if G.dn.stage > 0:
				return
			E.t -= dt
			if E.t <= 0:
				if who == "vox":
					E.side = "window" if (G.night >= 2 or hour() >= 2) and randf() < 0.4 else "door"
				elif G.night >= 7:
					E.side = pick(["door", "window", "closet", "behind"].filter(func(q): return q != E.side))
				else:
					E.side = "behind" if hour() >= 1 and G.vox.stage < 2 and randf() < 0.5 else "closet"
				E.stage = 1
				E.t = randf_range(4, 7) if G.night < 7 else randf_range(2.0, 3.5)
				if who == "bun":
					audio.sfx("servo", 0.5)
					audio.sfx("whisper", 0.4)
		1:
			if G.dn.stage > 0:
				return
			E.t -= dt
			if E.side in ["door", "window"] and fmod(E.t, 0.7) < dt:
				audio.sfx("step", 0.35, _pan(E.side))
			if E.t <= 0 or E.side in ["closet", "behind"]:
				E.stage = 2
				E.t = 0.0
				E.open = 0.0
				E.lit = 0.0
				E.flinch = 0.0
				if E.side == "behind":
					E.t = maxf(3.8, 7.0 - lv * 0.4)
					audio.sfx("breath", 1.0)
					say("E", "Someone is breathing behind me.")
					nm_say("bun", "behind", 0.6)
				else:
					audio.sfx("doorcreak", 0.8, _pan(E.side))
					if G.night >= 7:
						nm_say("bun", "n7", 0.6)
					elif randf() < 0.55:
						nm_say(who, "window" if E.side == "window" else "open")
					elif E.side == "door":
						say("E", "Something is behind the door.")
		2:
			if E.side == "behind":
				_place(node, "behind", 1.0)
				E.open = 0.8
				E.t -= dt
				_nm_pose(node, dt, 0.55)
				if safe() and G.hiding:
					E.stage = 3
					E.t = 0.0
					audio.sfx("servo", 0.6)
					nm_say("bun", "search")
				elif E.t <= 0:
					jumpscare(who)
				return
			_place(node, E.side, ease_io(E.open))
			if E.flinch > 0:
				# couvá před světlem, pak se dveře zabouchnou
				E.flinch += dt
				_nm_pose(node, dt, E.open, E.flinch)
				node.position += node.transform.basis.z.normalized() * -E.flinch * 0.7
				if E.flinch > 0.55:
					_repel(who)
				return
			_nm_pose(node, dt, E.open, 0.0)
			if lit(E.side):
				E.lit += dt
				if E.lit > 1.0 + lv * 0.12:
					E.flinch = 0.01
					audio.sfx("servo", 0.7, _pan(E.side))
					if randf() < 0.45:
						nm_say(who, "repel")
					elif randf() < 0.5:
						say("E", pick(EMA_REPEL))
					return
			else:
				E.lit = maxf(0, E.lit - dt * 0.5)
				var sp = 0.08 + lv * 0.026
				if G.night >= 7:
					sp *= 1.25
				# když je Ema pod postelí, otevírají pomaleji
				E.open = minf(1.0, E.open + dt * sp * (0.35 if G.hide > 0.5 else 1.0))
			_set_open(E.side, ease_io(E.open))
			if E.open >= 1.0:
				E.t += dt
				if E.t > 1.6 - minf(0.8, lv * 0.15):
					jumpscare(who)
		3:
			# Hollow Bunny ji ztratil: projde kolem postele a zaleze zpátky do skříně
			E.t += dt
			E.open = 0.6
			var path = [Vector3(-0.42, 0, 1.75), Vector3(-0.55, 0, 0.6), Vector3(-0.1, 0, -0.9), Vector3(0, 0, -2.95)]
			var f = clampf((E.t - 0.8) / 5.0, 0, 1) * 3.0
			var i = mini(int(f), 2)
			node.position = path[i].lerp(path[i + 1], f - i)
			var d: Vector3 = path[i + 1] - path[i]
			node.rotation.y = lerp_angle(node.rotation.y, atan2(d.x, d.z), minf(1.0, dt * 5))
			_nm_pose(node, dt, 0.35)
			var p = nm_parts[node]
			var w = sin(E.t * 6.5) * 0.45 if f > 0 and f < 3 else 0.0
			p[0].leg_L.rotation = p[1].leg_L + Vector3(w, 0, 0)
			p[0].leg_R.rotation = p[1].leg_R - Vector3(w, 0, 0)
			if f > 0 and fmod(E.t, 0.48) < dt:
				audio.sfx("step", 0.5)
			_set_open("closet", clampf((f - 1.4) * 1.4, 0, 1))
			if not safe() and f < 2.7:
				return jumpscare(who)
			if f >= 3.0:
				p[0].leg_L.rotation = p[1].leg_L
				p[0].leg_R.rotation = p[1].leg_R
				_repel(who)

func _repel(who: String) -> void:
	if who == "dn":
		_dn_leave()
		return
	var lv = lvl(who)
	var E = G[who]
	var node: Node3D = vox if who == "vox" else bun
	E.stage = 0
	E.open = 0.0
	E.flinch = 0.0
	if G.night >= 7:
		E.t = randf_range(4.0, 8.0)
	elif who == "vox":
		E.t = maxf(5.0, randf_range(13, 21) - lv * 2.5 - hour())
	else:
		E.t = maxf(7.0, randf_range(20, 30) - lv * 3 - hour())
	_set_open("closet" if E.side == "behind" else E.side, 0.0)
	node.visible = false
	audio.sfx("clunk", 0.9, _pan(E.side))

## dýchání, škubání, ruka sahá po dveřích; při světle si kryje oči (výchozí póza je v modelu)
func _nm_pose(n: Node3D, dt: float, k: float, flinch := 0.0) -> void:
	if n == dark or n == rewind:
		_dn_pose(dt, 0.0, 0.7, 0.0, n)
		return
	var p = nm_parts[n][0]
	var b = nm_parts[n][1]
	var tw = randf_range(-0.3, 0.3) if fmod(t_now * 1.9, 3.3) < 0.09 else 0.0
	var ph = 0.0 if n == vox else 2.4
	p.chest.scale = Vector3(1, 1.0 + sin(t_now * 2.2) * 0.018, 1)
	p.chest.rotation = b.chest + Vector3(sin(t_now * 1.1 + ph) * 0.03 + k * 0.08, sin(t_now * 0.6) * 0.06, 0)
	p.head.rotation = b.head + Vector3(sin(t_now * 1.3) * 0.05 - k * 0.10, sin(t_now * 0.7 + ph) * 0.18 + tw, 0.12 * k + tw * 0.4)
	p.jaw.rotation = b.jaw + Vector3(-0.22 + k * 0.28 + absf(sin(t_now * 6)) * 0.06 * k, 0, 0)
	p.arm_L.rotation = b.arm_L + Vector3(-0.55 * k + sin(t_now * 1.6 + ph) * 0.14, 0, sin(t_now * 1.2) * 0.06)
	p.arm_R.rotation = b.arm_R + Vector3(-0.30 * k + sin(t_now * 1.9 + ph) * 0.16, 0, -sin(t_now * 1.4 + ph) * 0.06)
	p.forearm_L.rotation = b.forearm_L + Vector3(sin(t_now * 2.3) * 0.2 - 0.3 * k, 0, 0)
	p.forearm_R.rotation = b.forearm_R + Vector3(sin(t_now * 2.3 + 1.7) * 0.2, 0, 0)
	for e in ["ear_L", "ear_R"]:
		p[e].rotation = b[e] + Vector3(tw * 0.5, 0, sin(t_now * 1.5 + ph) * 0.03)
	if flinch > 0:
		var f = clampf(flinch / 0.3, 0, 1)
		p.arm_L.rotation = b.arm_L + Vector3(-1.9 * f, 0, 0.45 * f)
		p.arm_R.rotation = b.arm_R + Vector3(-1.7 * f, 0, -0.45 * f)
		p.head.rotation = b.head + Vector3(0.40 * f, randf_range(-0.1, 0.1), 0)
	var lit_now = G != null and G.light and not G.batLock and flinch <= 0 and k > 0.05
	var e = eye_nodes[n]
	e[0].light_energy = (0.3 if lit_now else 1.0 + sin(t_now * 4) * 0.25) * (0.3 if flinch > 0 else 1.0)
	for q in [e[1], e[2]]:
		q.scale = Vector3.ONE * (0.6 if lit_now or flinch > 0 else 1.0)

func jumpscare(who: String) -> void:
	if DEV.god:
		_repel(who)
		return
	Q.clear()
	line = null
	for q in audio.NVL:
		if q[0] == who and q[1] == "scare":
			audio.voice(q[2], 1.1)
	var node: Node3D = {"vox": vox, "bun": bun, "dn": dark}[who]
	rewind.visible = false
	G.scareFrom = node.position
	G.scareSide = "back" if who == "dn" or G[who].side == "behind" else G[who].side
	if who == "dn":
		G.scareSide = "window" if G.hide < 0.5 else "door"
	G.hiding = false
	S = "scare"
	scene_t = 0.0
	G.dead_by = who
	G.light = false
	rain_player.stop()
	lullaby.stop()
	whine.stop()
	audio.sfx("scare", 1.3)
	audio.sfx({"vox": "scare_v", "bun": "scare_c", "dn": "scare_d"}[who], 1.1)
func win_night() -> void:
	extra.on_win()
	Q.clear()
	line = null
	rain_player.stop()
	_hide_all()
	if G.custom:
		S = "win"
		scene_t = 0.0
		audio.sfx("chime", 1.0)
		st_set("v4_cn_best", maxi(st_get("v4_cn_best", 0), int(CUSTOM.vox + CUSTOM.bun + CUSTOM.dn)))
		CN.win(self, CUSTOM, CN_PRESETS, "v4_cn_stars")
		if CUSTOM.vox + CUSTOM.bun + CUSTOM.dn >= 60:
			after = ["win"]
			start_mini("tape")
		return
	if G.night == 7:
		st_set("v4_night", 7)
		st_set("v4_end", true)
		after = ["pit", "build", "tenth"] + ([G.secret] if G.has("secret") else []) + ["end"]
		next_after()
		return
	var n: int = G.night
	st_set("v4_night", maxi(st_get("v4_night", 1), mini(7, n + 1)))
	if n >= 7:
		st_set("v4_end", true)
	menu_night = mini(7, n + 1)
	after = [MINI[n]] + ([G.secret] if G.has("secret") else []) + ["win"]
	next_after()
## tajný konec za hotovou kresbu
var home
func start_home() -> void:
	audio.stop_menu_song()
	S = "home"
	scene_t = 0.0
	_hide_all()
	for q in [d7_bunny, d7_light]:
		if q:
			q.visible = false
	torch.light_energy = 0
	home = preload("res://scripts/home.gd").new()
	home.game = self
	add_child(home)
	home.start()
	rain_player.play()

func to_menu() -> void:
	if home:
		home.stop()
		home = null
	Q.clear()
	line = null
	S = "menu"
	scene_t = 0.0
	G = null
	_hide_all()
	for k in doors:
		_set_open(k, 0.0)
	if d7_bunny:
		d7_bunny.visible = false
	if d7_light:
		d7_light.visible = false
	torch.light_energy = 0
	rain_player.stop()
	audio.start_menu_song()

func turn(dir: int) -> void:
	if G.hiding:
		return
	look_down = false
	var i = ORDER.find(G.view)
	G.view = ORDER[(i + dir + 4) % 4]
	audio.sfx("step", 0.08)

# ==================================================================
func _process(delta: float) -> void:
	Look.stage(0.55 if S in ["menu", "extras", "custom"] else 0.0)
	var dt = minf(delta, 0.1)
	t_now += dt
	scene_t += dt
	match S:
		"play": play_tick(dt)
		"d7": d7_tick(dt)
		"home":
			if home: home.tick(dt)
		"d4": d4_tick(dt)
		"build":
			build.tick(dt)
			if build.done:
				build.finish()
				if scene_from_extras:
					S = "extras"
					audio.start_menu_song()
				else:
					next_after()
				scene_t = 0.0
		"mini":
			mini.tick(dt)
			if mini.done:
				if scene_from_extras:
					end_scene()
				else:
					next_after()
		"extras": extras_tick(dt)
		"tape": tape_tick(dt)
		"intro":
			if scene_t > 6.0:
				if d7_bunny:
					d7_bunny.visible = false
				begin_play()
	audio.guard(S, S + (mini.kind if S == "mini" else ""), mini.line if S == "mini" else line)
	if S in audio.QUIET or S == "dead":
		for p in [rain_player, lullaby, whine]:
			if p and p.playing: p.stop()
	if S != "mini" and mini.music and mini.music.playing:
		mini.music.stop()
	render(dt)
	_vhs_tick(dt)
	hud.queue_redraw()

func render(dt: float) -> void:
	_ema_tick(dt)
	var pm: ShaderMaterial = post.material
	pm.set_shader_parameter("uT", t_now)
	var vig = 0.8
	var glitch = 0.0
	match S:
		"menu", "custom", "loading", "settings", "devmenu":
			cam.position = Vector3(-1.75, 1.55, 1.75) + Vector3(sin(t_now * 0.23) * 0.10, sin(t_now * 0.31) * 0.04, 0)
			cam.look_at(Vector3(0.45, 1.18, -1.0))
			# bouřka i v menu: s bleskem je v rohu vidět Dark Nighttime
			menu_f = maxf(0, menu_f - dt)
			if menu_f <= 0 and randf() < dt * 0.16:
				menu_f = 0.45
				room.new_bolt()
				audio.sfx("thunder", 0.4, 0.5)
			var mf = (1.0 if fmod(menu_f, 0.14) > 0.05 else 0.3) if menu_f > 0 else 0.0
			room.set_flash(mf)
			var dj: Node3D = dark if menu_f > 0 else rewind
			dark.visible = menu_f > 0
			rewind.visible = menu_f <= 0
			dj.position = Vector3(1.02, 0.12 + sin(t_now * 0.7) * 0.05, -1.75)
			dj.rotation = Vector3(0, -0.75, 0)
			_dn_pose(dt, 0.0, 0.35, 0.0, dj)
			vig = 0.9
		"mini":
			vig = 0.3
		"build":
			vig = 0.9 + (0.4 if build.ph >= 2 else 0.0)
			glitch = 0.25 if build.ph == 2 and randf() < 0.1 else 0.0
		"extras":
			vig = 0.9
		"d4", "d7":
			vig = 1.0
			glitch = 0.5 if G.flash > 0 else 0.0
		"play", "intro":
			var f: float = G.fear if G else 0.0
			cam.position = EYE
			cam.rotation = Vector3(-0.04 + pitch + sin(t_now * 1.1) * 0.01 * f, (G.yaw if G else 0.0) + sin(t_now * 13) * 0.004 * f, 0)
			if G and G.hide > 0:
				# sehne se k posteli a zaleze pod ni
				var a = ease_io(clampf(G.hide * 2.0, 0, 1))
				var b2 = ease_io(clampf(G.hide * 2.0 - 1.0, 0, 1))
				var mid = Vector3(0.05, 0.32, 1.45)
				var q0 = cam.quaternion
				cam.position = EYE.lerp(mid, a).lerp(BED + Vector3(0, sin(t_now * 1.7) * 0.004, 0), b2)
				cam.look_at_from_position(cam.position, BED_LOOK if b2 > 0.0 or a >= 1.0 else mid + Vector3(1.0, -0.1, 0.4))
				if hunted() and G.dn.stage == 3 and dark.visible and G.dn.peek > 0.05:
					cam.look_at(BED_LOOK.lerp(Vector3(0.0, 0.30, 1.60), G.dn.peek))
				if G.hide < 0.5:
					cam.quaternion = q0.slerp(cam.quaternion, a)
			vig = 0.8 + f * 0.5
			glitch = f * 0.15 if randf() < 0.1 else 0.0
		"scare":
			_render_scare(dt)
			vig = 1.2
			glitch = 0.5 if scene_t < 0.5 else 0.1
	pm.set_shader_parameter("uVig", vig)
	pm.set_shader_parameter("uGlitch", glitch)
	pm.set_shader_parameter("uGrain", 0.06)

func _render_scare(dt: float) -> void:
	var who: Node3D = {"vox": vox, "bun": bun, "dn": dark}[G.dead_by]
	var t = scene_t
	who.visible = true
	G.hide = 0.0
	room.dim = 0.15
	# Ema se prudce otočí a noční můra skočí
	G.yaw = lerp_angle(G.yaw, VIEWS[G.scareSide], minf(1.0, dt * 16))
	var dir = Vector3(-sin(G.yaw), 0, -cos(G.yaw))
	var p = nm_parts[who][0]
	var b = nm_parts[who][1]
	var k = ease_io(clampf(t / 0.36, 0, 1))
	who.scale = Vector3.ONE * lerpf(who.scale.x, 0.92, minf(1.0, dt * 10))
	var hy = p.head.global_position.y - who.global_position.y
	var to = Vector3(EYE.x, (1.05 if who == dark else 0.92) - hy, EYE.z) + dir * (1.62 if who != dark else 0.86)
	who.position = G.scareFrom.lerp(to, k) + Vector3(0, sin(k * PI) * 0.15, 0)
	who.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	if who == dark:
		_dn_pose(dt, 0.0, 1.3)
		who.scale = Vector3.ONE * 0.92
		p.head.rotation = Vector3(randf_range(-0.08, 0.08), randf_range(-0.1, 0.1), 0.25 + sin(t * 22.0) * 0.18)
		p.jaw.rotation.x = 0.45 + sin(t_now * 34) * 0.18
		for q in ["1", "2"]:
			for s in ["L", "R"]:
				p["arm" + q + "_" + s].rotation.x = -1.5 - sin(t * 25.0 + float(q)) * 0.25
	else:
		p.jaw.rotation = b.jaw + Vector3(0.15 + sin(t_now * 30) * 0.18, 0, 0)
		p.head.rotation = b.head + Vector3(randf_range(-0.08, 0.08), randf_range(-0.12, 0.12), sin(t * 20) * 0.08)
		p.arm_L.rotation = b.arm_L + Vector3(-1.9 + sin(t * 24) * 0.2, 0, 0.1)
		p.arm_R.rotation = b.arm_R + Vector3(-1.7 - sin(t * 24) * 0.2, 0, -0.1)
	eye_nodes[who][0].light_energy = 0.8 if who == dark else 2.0
	cam.position = EYE + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (0.012 + 0.022 * k)
	cam.rotation = Vector3(0.03, G.yaw, 0)
	torch.light_energy = 1.7 if fmod(t, 0.16) > 0.07 else 0.8
	if t > 2.2:
		S = "dead"
		scene_t = 0.0
		who.visible = false
		torch.light_energy = 0

# ---------- před 4. nocí: Hollow Bunny poprvé, zády, mluví o sobě jako o maskotovi
const D4 := ["Ahoj, děti! Já jsem Hollow Bunny!", "Jsem nejlepší kamarád všech dětí v herně Voxie's.", "Miluju děti. Miluju, když se smějí a hrají si se mnou.", "Voxie zpívá na pódiu. Ale já chodím za vámi.", "A víte co? Já si vás vždycky najdu."]
func start_d4(extras := false) -> void:
	S = "d4"
	scene_t = 0.0
	scene_from_extras = extras
	if G == null:
		new_night(4)
	G.d7 = 0
	G.d7t = 0.0
	if d7_bunny == null:
		d7_bunny = preload("res://scripts/hollow.gd").make(false)
		add_child(d7_bunny)
	if d7_light == null:
		d7_light = OmniLight3D.new()
		d7_light.light_color = Color("#9ab0ff")
		d7_light.omni_range = 3.5
		add_child(d7_light)
	d7_light.visible = true
	d7_light.light_energy = 0.9
	d7_light.position = Vector3(0.9, 2.2, -1.1)
	d7_bunny.visible = true
	d7_bunny.position = Vector3(0, 0, -1.85)
	d7_bunny.rotation = Vector3(0, PI, 0)
	rain_player.play()
	audio.stop_menu_song()
	for l in D4:
		say("D", l)
## Hollow Bunny ve scéně: dýchá, přešlapuje a gestikuluje podle toho, co zrovna říká
func _hb_act(k: String, dt: float) -> void:
	var c: Node3D = d7_bunny.get_node("chest")
	var L = Vector3(0.05 * sin(t_now * 1.6), 0, -0.05)
	var R = Vector3(-0.05 * sin(t_now * 1.6), 0, 0.05)
	var fl = Vector3(-0.2, 0, 0)
	var fr = Vector3(-0.2, 0, 0)
	var step = 0.0
	match k:
		"wave":
			R = Vector3(-2.2 + sin(t_now * 4) * 0.4, 0, 0.3)
		"heart":
			L = Vector3(-0.75, -0.5, 0.1)
			R = Vector3(-0.75 + sin(t_now * 3) * 0.08, 0.5, -0.1)
			fl.x = -1.3
			fr.x = -1.3
		"clap":
			var q = absf(sin(t_now * 6))
			L = Vector3(-1.5, 0, -0.35 * q)
			R = Vector3(-1.5, 0, 0.35 * q)
			step = 0.12
		"side":
			R = Vector3(-0.3, 0, 1.25 + sin(t_now * 2.5) * 0.12)
			fr.x = -0.1
		"eyes":
			L = Vector3(-2.0, -0.35, 0.1)
			R = Vector3(-2.0, 0.35, -0.1)
			fl.x = -1.1
			fr.x = -1.1
		"robot":
			var j = signf(sin(t_now * 3.2))
			L = Vector3(-0.8 * maxf(0, j), 0, -0.2)
			R = Vector3(-0.8 * maxf(0, -j), 0, 0.2)
			fl.x = -1.2 * maxf(0, j)
			fr.x = -1.2 * maxf(0, -j)
		"walk":
			step = 0.3
	var w = minf(1.0, dt * (14.0 if k == "clap" or k == "robot" else 5.0))
	for q in [["L", L, fl, 1.0], ["R", R, fr, -1.0]]:
		var a: Node3D = c.get_node("arm_" + q[0])
		a.rotation = a.rotation.lerp(q[1], w)
		var f: Node3D = a.get_node("forearm")
		f.rotation = f.rotation.lerp(q[2], w)
		var lg: Node3D = d7_bunny.get_node("leg_" + q[0])
		lg.rotation.x = lerpf(lg.rotation.x, sin(t_now * 6) * step * q[3], w)
	c.rotation = Vector3(0.03 * sin(t_now * 1.6), 0.05 * sin(t_now * 0.7), 0.02 * sin(t_now * 0.9))
func d4_tick(dt: float) -> void:
	tick_lines(dt)
	storm_tick(dt)
	G.d7t += dt
	cam.position = EYE
	cam.rotation = Vector3(0.24, 0, 0)
	var head: Node3D = d7_bunny.get_node("head")
	# pohupuje se jako maskot na pódiu, mává
	_hb_act(["wave", "heart", "clap", "side", "eyes"][clampi(4 - Q.size(), 0, 4)], dt)
	d7_bunny.position.y = absf(sin(t_now * 2.2)) * 0.03
	head.rotation = Vector3(0.05, sin(t_now * 1.1) * 0.25, sin(t_now * 2.2) * 0.1)
	if line == null and Q.is_empty() and G.d7t > 2.0:
		# na konci natočí hlavu přes rameno… a tma
		head.rotation = Vector3(0.1, -1.1, 0.2)
		if G.d7 == 0:
			G.d7 = 1
			G.d7t = 0.0
			audio.sfx("servo", 0.8)
		elif G.d7t > 1.4:
			_hb_act("", 1.0)
			end_scene()

# ---------- Extras: postavy a přehrávání scén
var ex_page := "chars"
var ex_i := 0
var ex_rot := 0.0
var ex_nodes := []
const EX := [["NIGHTMARE VOXIE", "nightmare · spring 1997", "Old brown Voxie with his top hat, the way Ema dreams of him. A second mouth in his belly, claws and red eyes. He opens the door or the window. Shine your flashlight at him until he backs off."], ["NIGHTMARE HOLLOW BUNNY", "nightmare · spring 1997", "The one who always found her. He hides in the closet, or suddenly stands right behind you. Light works on the closet. When he breathes behind you, only the space under the bed will help."], ["DARK NIGHTTIME", "nightmare · nobody knows since when", "What hides inside DJ Rewind. When the lullaby stops, he changes: a cracked mask, broken piano keys for fangs and a turntable full of teeth. Then he searches the whole room. Be under the bed before he changes, and keep the light off."], ["DJ REWIND", "Ema's drawing · his disguise", "The friendly puppet DJ from Ema's drawing. Four arms, a moon on his cap, piano keys for a smile. He climbs down from the ceiling, dances to the lullaby and pretends to be her friend. It is only a mask."], ["HOLLOW BUNNY", "springlock · 1980", "The yellow springlock rabbit from 1980. Retired because of his locks, but D. kept wearing him. To Ema he was a friend who played hide and seek with her."], ["PLUSH COCOA", "Ema's toy", "Plush Cocoa on Ema's pillow. Every night she lies a little differently."]]
func start_extras() -> void:
	S = "extras"
	scene_t = 0.0
	ex_page = "chars"
	ex_rot = 0.0
	if G == null:
		new_night(1)
func extras_tick(dt: float) -> void:
	var spot = Vector3(0.1, 0, -0.9)
	if d7_bunny == null:
		d7_bunny = preload("res://scripts/hollow.gd").make(false)
		add_child(d7_bunny)
	var all = [vox, bun, dark, rewind, d7_bunny]
	for i in 5:
		all[i].visible = ex_page == "chars" and ex_i == i
	if ex_i < 5:
		var n: Node3D = all[ex_i]
		n.position = spot
		n.rotation = Vector3(0, sin(t_now * 0.45) * 0.35 + 0.15 + ex_rot, 0)
		if ex_i < 4:
			_nm_pose(n, dt, 0.4 + 0.2 * sin(t_now))
		n.scale = Vector3.ONE * 0.78
		cam.position = Vector3(0.55, 1.35, 1.75)
		cam.look_at(spot + Vector3(0.95, 1.05, 0))
	else:
		cam.position = Vector3(0.35, 1.15, 1.15)
		cam.look_at(plush.global_position + Vector3(0.42, 0.12, 0))
	torch.light_energy = 1.3

# ---------- před 7. nocí: Hollow Bunny mluví k Emě zády, pak se otočí a ukáže se noční můra
const D7_A := ["Ahoj, Emo. Pamatuješ si mě?", "Hráli jsme spolu na schovávanou. Vždycky jsem tě našel.", "Myslela sis, že jsem jen robot. Že se zapínám sám.", "Ale uvnitř jsem byl celou dobu já.", "Pamatuješ, jak jsi řekla tátovi, ať jdete do auta? Viděla jsi, jak se dívám.", "A pak, v herně, zhaslo světlo."]
const D7_B := ["Je to tvoje vina. Tvoje a tvého táty.", "Ta herna měla být i moje. Nikdy mě nenechal být spoluvlastníkem.", "Tak si to zasloužíte. Oba."]
func start_d7(extras := false) -> void:
	if G == null:
		new_night(7)
	S = "d7"
	scene_t = 0.0
	scene_from_extras = extras
	audio.stop_menu_song()
	G.d7 = 0
	G.d7t = 0.0
	if d7_bunny == null:
		d7_bunny = preload("res://scripts/hollow.gd").make(false)
		add_child(d7_bunny)
	d7_bunny.visible = true
	if d7_light == null:
		d7_light = OmniLight3D.new()
		d7_light.light_color = Color("#9ab0ff")
		d7_light.omni_range = 3.5
		add_child(d7_light)
	d7_light.visible = true
	d7_light.light_energy = 0.9
	d7_light.position = Vector3(0.9, 2.2, -1.1)
	d7_bunny.position = Vector3(0, 0, -1.85)
	d7_bunny.rotation = Vector3(0, PI, 0)
	bun.visible = false
	rain_player.play()
	for l in D7_A:
		say("D", l)
func d7_tick(dt: float) -> void:
	tick_lines(dt)
	storm_tick(dt)
	G.d7t += dt
	cam.position = EYE
	cam.rotation = Vector3(0.24, 0, 0)
	var head: Node3D = d7_bunny.get_node("head")
	match G.d7:
		0:
			# mluví zády, hlava se pomalu naklání
			head.rotation = Vector3(0.1, sin(t_now * 0.6) * 0.15, 0.05 + sin(t_now * 0.9) * 0.08)
			_hb_act(["", "eyes", "robot", "heart", "side", "drop"][clampi(5 - Q.size(), 0, 5)], dt)
			d7_light.light_energy = 0.9 if Q.size() > 0 or randf() > 0.12 else 0.25
			if line == null and Q.is_empty() and G.d7t > 2.0:
				G.d7 = 1
				G.d7t = 0.0
				audio.sfx("servo", 0.9)
		1:
			# pomalé otočení
			var k = ease_io(clampf(G.d7t / 1.6, 0, 1))
			d7_bunny.rotation.y = PI * (1.0 - k)
			_hb_act("walk", dt)
			d7_light.light_energy = 0.9
			head.rotation = Vector3(0.15, -0.4 * (1 - k), 0.1)
			if fmod(G.d7t, 0.35) < dt:
				audio.sfx("servo", 0.5)
			if G.d7t > 1.9:
				# záblesk: z Hollow Bunnyho je noční můra
				G.d7 = 2
				G.d7t = 0.0
				G.flash = 0.45
				audio.sfx("thunder", 1.0, 0.4)
				audio.sfx("scare_c", 0.8)
				d7_bunny.visible = false
				bun.visible = true
				bun.position = Vector3(0, 0, -1.85)
				bun.rotation = Vector3.ZERO
				bun.scale = Vector3.ONE
				for l in D7_B:
					say("H", l)
		2:
			_nm_pose(bun, dt, 0.35 + absf(sin(t_now * 2)) * 0.2)
			var pb = nm_parts[bun]
			if line != null:
				pb[0].jaw.rotation = pb[1].jaw + Vector3(0.3 + absf(sin(t_now * 11)) * 0.4, 0, 0)
			if line == null and Q.is_empty() and G.d7t > 2.0:
				G.d7 = 3
				G.d7t = 0.0
				audio.sfx("scare", 0.9)
		3:
			# skočí k Emě a tma
			var k = clampf(G.d7t / 0.35, 0, 1)
			bun.position = Vector3(0, 0.2 * sin(k * PI), -1.85 + k * 0.9)
			if G.d7t > 0.9:
				end_scene()

# ---------------------------------------------------------------- VHS kazety (Extras)
var tape = null
func play_tape(k: String) -> void:
	audio.stop_menu_song()
	S = "tape"
	scene_t = 0.0
	tape = preload("res://scripts/tapes.gd").new()
	add_child(tape)
	tape.start(self, k)
func tape_tick(dt: float) -> void:
	if tape == null:
		return
	tape.tick(dt)
	if tape.done:
		tape.finish()
		tape = null
		S = "extras"
		scene_t = 0.0
		audio.start_menu_song()
		ex_page = "tapes"
