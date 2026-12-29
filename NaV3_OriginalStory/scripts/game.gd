extends Node3D
## NIGHT AT VOXIE'S 3 – FRIGHTS & HIDES (Godot)
## Strašidelná atrakce z relikvií herny. Hlídač píše hlášení na Windows XP, sleduje kamery
## a Hollow Hare (Hollow Bunny s D. uvnitř) chodí po budově. Pohled na něj ničí příčetnost (sanity).

const HOUR := 50.0
const EYE := Vector3(0, 1.3, 8.6)
const LOOK_DOOR := 1.3
const LOOK_VENT := -1.25

var S := "loading"
var scene_t := 0.0
var t_now := 0.0
var G = null
var L: Dictionary            # repliky (data/lines.json)
var MAP: Dictionary          # místnosti a kamery (data/budova.json)
var store := {}
var keys := {}
var menu_night := 1
var line = null              # {"who","t","dur","age"}
var Q := []
var end_kind := ""

var env: Environment
var cam: Camera3D
var feed_vp: SubViewport
var feed_cam: Camera3D
var post: ColorRect
var hud
var audio
var world: Node3D
var hare: Node3D
var hare_parts := {}
var hare_base := {}
var hare_eyes: Array = []
var kroupa: Dictionary
var door_n: Node3D
var vent_n: Node3D
var door_light: SpotLight3D
var vent_light: SpotLight3D
var desk_lamp: OmniLight3D
var screen_mat: StandardMaterial3D
var red_light: OmniLight3D
var coffee_led: MeshInstance3D
var DEV := {"god": false, "freeze": false, "fps": false, "on": false, "panel": false}
var extra
var CUST := {"hare": 10, "sv": 5, "sd": 5, "vx": 5}
const CN := preload("res://scripts/cn.gd")
const CN_PRESETS := [["CUSTOM", {}], ["THE OLD SUIT", {"hare": 30, "sv": 0, "sd": 0, "vx": 0}], ["SHADOWS", {"hare": 0, "sv": 25, "sd": 25, "vx": 0}], ["PROTECT THE BEAR", {"hare": 15, "sv": 0, "sd": 0, "vx": 30}],
	["FAMILY MATTERS", {"hare": 25, "sv": 0, "sd": 25, "vx": 0}], ["OPENING NIGHT", {"hare": 10, "sv": 10, "sd": 10, "vx": 10}], ["20/20/20/20", {"hare": 20, "sv": 20, "sd": 20, "vx": 20}], ["40/40/40/40", {"hare": 40, "sv": 40, "sd": 40, "vx": 40}]]
## přepínače custom night
func cn_on(k: String) -> bool:
	return G != null and G.night == 8 and int(CUST.get(k, 0)) == 1
var sys

# ------------------------------------------------------------------ graf místností pro zajíce
const NODES := {
	"BACK": Vector3(0, 0, -20), "ARCH": Vector3(-0.9, 0, -11), "HALL": Vector3(0.6, 0, -2.6), "WC": Vector3(-4.5, 0, 0),
	"LOBBY": Vector3(-10, 0, 6), "ARC": Vector3(-10, 0, -3), "PIZ": Vector3(6.9, 0, -4.4), "COC": Vector3(5.5, 0, 3.8),
	"VENT": Vector3(21.5, 0, -5), "DOOR": Vector3(-4.1, 0, 7.8), "VENTDOOR": Vector3(3.9, 0, 7.6), "VOXIE": Vector3(-0.3, 0, 0.4),
	"STG": Vector3(-20.6, 0, -3.6), "PIT": Vector3(12.2, 0, -0.6), "WORK": Vector3(-8.4, 0, -9.4),
}
const LINKS := {
	"BACK": ["ARCH", "VENT", "WORK"], "ARCH": ["BACK", "HALL"], "HALL": ["ARCH", "WC", "PIZ", "COC", "VOXIE"], "VOXIE": ["HALL"], "WC": ["HALL", "LOBBY", "ARC", "DOOR"],
	"LOBBY": ["WC", "ARC", "STG"], "ARC": ["WC", "LOBBY", "STG", "WORK"], "PIZ": ["HALL", "PIT"], "COC": ["HALL", "PIT"],
	"STG": ["ARC", "LOBBY"], "PIT": ["PIZ", "COC"], "WORK": ["BACK", "ARC"], "VENT": ["BACK", "VENTDOOR"],
	"DOOR": ["WC"], "VENTDOOR": ["VENT"],
}
# průchody mezi místnostmi (aby zajíc nechodil zdí)
var VIA := {"BACK-VENT": [[1.7, -18.5], [21.5, -18.5]], "VENT-VENTDOOR": [[21.5, 7.6]]}   # zbytek počítá tools/cesty.gd -> data/cesty.json
const CAM_ROOM := {"01": "LOBBY", "02": "ARC", "03": "WC", "04": "HALL", "05": "PIZ", "06": "COC", "07": "ARCH", "08": "BACK", "09": "VENT", "10": "STG", "11": "PIT", "12": "WORK"}
const REPORTS := {
	1: "Night shift report, night 1. Toured the building with Mr. Kroupa. All exhibits in place: arcade machines, tables, Cocoa's head, the remains of Voxie. The rabbit backstage is not moving. Everything in order.",
	2: "Report, night 2. At 2:00 the rabbit was not backstage. On camera 4 he was standing next to Voxie. I have no idea who carried him there. I had to close the office door. It is hot in here and it stinks.",
	3: "Report, night 3. The rabbit walks. No, nobody is carrying him, he WALKS. I heard the locks clicking. A voice came out of the vent. It said it hurts. Please send somebody.",
	4: "Report, night 4. My head spins every time I look at him on camera. That voice knows my name. There is a person inside the suit. I can see his eyes. The museum must not get him.",
	5: "Report, night 5. If you are reading this, then you know D. is inside that rabbit. The springlocks closed on him forever. Do not sell it. Burn it. And stop looking for me.",
	6: "Report, night 6. I checked the exhibits. All of them are in place. Except the rabbit, he is never where I leave him. Tomorrow they take him away. I will not allow it.",
	7: "Report, night 7. There will be no morning for this place.",
	8: "Custom Night. No report. Just survive.",
}
const MAILS := {
	1: [["Mr. Kroupa", "Welcome!", "Welcome to Frights & Hides. Write your report in Report.doc on the desktop. The cameras are in the F&H Cameras app. Close the doors only in an emergency, the air conditioning is broken. - T. K."]],
	2: [["Mr. Kroupa", "Complaints", "Visitors wrote that the rabbit was following them with his eyes. The eyes glow green, great effect, I forgot we put it in there. I think. - T. K."], ["unknown", "(no subject)", "do not look at him for long"]],
	3: [["Mr. Kroupa", "MUSEUM!", "The museum is offering more for the rabbit than the whole building is worth. Just make sure nothing gets broken. And if you feel sick, you are only tired. - T. K."], ["Police - Chief Kral", "Wanted", "We are looking for the former night guard D., who vanished from a prison transport six weeks ago. If you see anything suspicious, call 158."]],
	4: [["Mr. Kroupa", "Pills", "One of the temps fainted. There are pills in the desk drawer to calm you down. Do not overdo it. - T. K."], ["unknown", "open", "open the door open the door open the door open"]],
	5: [["Mr. Kroupa", "Bad dreams", "I dreamed about my father last night. He was standing in your doorway and he would not turn around. Funny, right? Write your reports carefully. - T. K."], ["D.", "...", "the locks gave way while i was running. i am still in here. it hurts. do not let them near me"]],
	6: [["Mr. Kroupa", "Exhibits", "Check every exhibit, the museum wants a list. And do not touch Voxie, people say he moves. Haha. - T. K."], ["D.", "...", "do not let them take me away. burn it. burn me."]],
	7: [["Mr. Kroupa", "Last night", "The museum arrives in the morning. This is the last night, then you are free. - T. K."], ["unknown", "gasoline", "there is a can in the storage behind the backstage. at 4 o'clock."], ["D.", "tomas", "does he still have the drawing i never came home to see"]],
	8: [],
}

# ==================================================================
func _ready() -> void:
	msaa0 = get_viewport().msaa_3d
	# načítací obrazovka Voxie's (přidá se až po celé stavbě scény, ať je navrchu)
	if OS.get_cmdline_user_args().is_empty():
		call_deferred("add_child", preload("res://scripts/studio.gd").new())
	L = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	MAP = JSON.parse_string(FileAccess.get_file_as_string("res://data/budova.json"))
	VIA.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/cesty.json")).via)
	_load_store()
	menu_night = st_get("v3_night", 1)
	audio = preload("res://scripts/audio.gd").new()
	audio.game = self
	add_child(audio)
	_build()
	sys = preload("res://scripts/systems.gd").new()
	sys.game = self
	add_child(sys)
	sys.build()
	CUST = st_get("v3_cust", CUST)
	hud = preload("res://scripts/hud.gd").new()
	hud.game = self
	extra = preload("res://scripts/extra.gd").new()
	extra.game = self
	extra.part = 3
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
	hal = preload("res://scripts/halucinace.gd").new()
	hal.game = self
	add_child(hal)
	for n in [kroupa.root, sys.shadow_vox, sys.shadow_d]:
		Look.apply(n, Color("#40ff70"), Color("#ffb43c"))
	S = "menu"
	apply_settings()
	audio.start_menu_song()

# ---------- nastavení ----------
var msaa0 := 0
var hal
var visit
var vhs: ColorRect
var vhs_glitch := 0.0
var vhs_S := ""
const SETTINGS := ["vhs_on", "vhs_amt", "vol_master", "vol_sfx", "vol_amb", "vol_voice", "vol_music", "gfx_q", "show_fps", "cs_subs", "sick", "vol_scare", "look_sens", "cam_vfx"]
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
	CUST = {"hare": 10, "sv": 5, "sd": 5, "vx": 5}
	menu_night = 1
	st_set("v3_night", 1)
## VHS páska: menu, vzpomínky a konce, nikdy během noci
func _vhs_tick(dt: float) -> void:
	if S != vhs_S:
		vhs_S = S
		vhs_glitch = 1.0
	vhs_glitch = move_toward(vhs_glitch, 0.0, dt * 2.2)
	vhs.visible = st_get("vhs_on", true) and S in ["menu", "custom", "settings", "extras", "devmenu", "dead", "win", "fired", "firemem", "memory", "tape"]
	var amt: float = st_get("vhs_amt", 1.0) * (0.6 if S in ["firemem", "memory"] else 1.0)
	vhs.material.set_shader_parameter("amt", amt)
	vhs.material.set_shader_parameter("glitch", (vhs_glitch * 0.8 + (0.35 if randf() < 0.01 else 0.0)) * minf(1.0, amt))

func make_font() -> Font:
	var f: FontFile = load("res://fonts/mono.ttf")
	var sy: FontFile = load("res://fonts/symbols.ttf")
	var em: FontFile = load("res://fonts/emoji.ttf")
	for x in [f, sy, em]:
		x.allow_system_fallback = false
	f.fallbacks = [sy, em]
	return f

func _load_store() -> void:
	if FileAccess.file_exists("user://v3.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://v3.json"))
		if d is Dictionary:
			store = d
func st_get(k: String, d):
	return store.get(k, d)
func st_set(k: String, v) -> void:
	store[k] = v
	var f = FileAccess.open("user://v3.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(store))

static func pick(a: Array):
	return a[randi() % a.size()]
static func ease_io(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0

# ------------------------------------------------------------------ stavba
func _mat(c, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c if c is Color else Color(c)
	m.roughness = rough
	m.metallic = metal
	return m
func _box(p: Node3D, sz: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = sz
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	p.add_child(mi)
	return mi

func _build() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#020102")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#4a4458")
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color("#0a080c")
	env.fog_density = 0.035
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	world = preload("res://scripts/budova.gd").new()
	add_child(world)
	world.make(MAP, Vector3(2.2, 0, -21.0), 1.5)
	var noise = world.mat.get_shader_parameter("noise_tex")
	var vx = _relic("znicen_voxie", "voxie_rozpad", noise, Vector3(-1.95, 0.27, 0.4), 0.0, -0.25)
	vx.rotation.y = PI / 2
	_relic("CocoaHead", "hlava_cocoa", noise, Vector3(7.5, 0.93, 2.6), 0.72, -0.9)
	_relic("SquirmHead", "hlava_squirm", noise, Vector3(9.2, 0.93, 2.6), 0.86, -0.9)
	_build_office()
	_build_outside()
	hare = load("res://models/hollow_hare_nav3os.glb").instantiate()
	add_child(hare)
	for nm in ["leg_L", "leg_R", "chest", "head", "arm_L", "arm_R", "jaw", "shin_L", "shin_R", "forearm_L", "forearm_R"]:
		hare_parts[nm] = hare.find_child(nm, true, false)
		hare_base[nm] = hare_parts[nm].rotation
	hare_shell = load("res://models/hollow_hare_shoreny_nav3os.glb").instantiate()
	hare.add_child(hare_shell)
	burner = preload("res://scripts/horeni.gd").new()
	hare.remove_child(hare_shell)
	burner.setup(hare, hare_shell, world.mat.get_shader_parameter("noise_tex"))
	hare.add_child(hare_shell)
	var eye_l = OmniLight3D.new()
	eye_l.light_color = Color("#60ff70")
	eye_l.light_energy = 0.6
	eye_l.omni_range = 2.2
	eye_l.position = Vector3(0, 0.33, 0.6)
	eye_l.name = "EyeLight"
	hare_parts.head.add_child(eye_l)
	hare.position = NODES.BACK
	kroupa = make_kroupa()
	add_child(kroupa.root)
	kroupa.root.visible = false
	cam = Camera3D.new()
	cam.fov = 72
	cam.near = 0.05
	cam.far = 220
	add_child(cam)
	cam.current = true
	feed_vp = SubViewport.new()
	feed_vp.size = Vector2i(640, 400)
	feed_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(feed_vp)
	feed_vp.world_3d = get_viewport().world_3d
	feed_cam = Camera3D.new()
	feed_cam.fov = 66
	feed_cam.far = 40
	feed_vp.add_child(feed_cam)
	var fl = OmniLight3D.new()
	fl.light_color = Color("#c8ffd0")
	fl.light_energy = 0.9
	fl.omni_range = 9
	feed_cam.add_child(fl)
	red_light = OmniLight3D.new()
	red_light.light_color = Color("#ff2010")
	red_light.light_energy = 0
	red_light.omni_range = 6
	red_light.position = EYE + Vector3(0, 1.2, 0)
	add_child(red_light)

## parkoviště před budovou + auto hlídače
var car: Node3D
var outside: Node3D
var facade: Node3D
var car_lights := []
func _build_outside() -> void:
	var o = Node3D.new()
	o.name = "Outside"
	add_child(o)
	var asph = _mat("#1a1a1c", 0.95)
	_box(o, Vector3(60, 0.1, 26), Vector3(-4, -0.06, 23.2), asph)
	_box(o, Vector3(30, 0.16, 2.2), Vector3(-2, 0.0, 11.3), _mat("#3a3836", 0.9))
	for i in 8:
		_box(o, Vector3(0.12, 0.012, 4.2), Vector3(-16 + i * 3.2, 0.0, 15.3), _mat("#d8d0b0", 0.8))
	# moderní průčelí, které se v závěru zřítí
	outside = o
	facade = preload("res://scripts/fasada.gd").new()
	o.add_child(facade)
	facade.build()
	var neon = OmniLight3D.new()
	neon.light_color = Color("#ff3030")
	neon.light_energy = 1.6
	neon.omni_range = 7
	neon.position = Vector3(-8, 5.6, 11.6)
	o.add_child(neon)
	for x in [-18.0, 4.0]:
		_box(o, Vector3(0.12, 4.5, 0.12), Vector3(x, 2.25, 19.5), _mat("#3a3a40", 0.5, 0.6))
		_box(o, Vector3(0.6, 0.12, 0.3), Vector3(x, 4.5, 19.3), _mat("#3a3a40", 0.5, 0.6))
		var sl = OmniLight3D.new()
		sl.light_color = Color("#ffb060")
		sl.light_energy = 1.4
		sl.omni_range = 11
		sl.position = Vector3(x, 4.3, 19.2)
		o.add_child(sl)
	# auto, kterým se jelo v předchozích dílech
	var cd = preload("res://scripts/auto.gd").car()
	car = cd.root
	car.name = "Car"
	o.add_child(car)
	car_lights = cd.lights
	car.position = Vector3(-5.5, 0, 16.4)
	car.rotation.y = 0.0

## noc 1: příjezd autem na parkoviště
func start_arrive() -> void:
	new_night(1)
	S = "arrive"
	scene_t = 0.0
	audio.sfx("whoosh", 0.4)
var moon: DirectionalLight3D
func _arrive_light(on: bool) -> void:
	_ex_lights(on)
	if moon == null:
		moon = DirectionalLight3D.new()
		moon.light_color = Color("#9db8ff")
		moon.light_energy = 0.55
		moon.rotation_degrees = Vector3(-38, 28, 0)
		add_child(moon)
	moon.visible = on
	env.fog_density = 0.006 if on else 0.035
	env.background_color = Color("#070b18") if on else Color("#020102")
	env.ambient_light_color = Color("#5a6a98") if on else Color("#4a4458")
	env.ambient_light_energy = 0.75 if on else 0.35
var arrive_w := 0.0
func arrive_tick(dt: float) -> void:
	if moon == null or not moon.visible:
		_arrive_light(true)
	var t = scene_t
	tick_lines(dt)
	# auto přijede z ulice a zaparkuje čelem k budově
	var k = ease_io(clampf(t / 6.0, 0, 1))
	var a = Vector3(24, 0, 24)
	var b = Vector3(-3, 0, 22)
	var c = Vector3(-5.5, 0, 16.4)
	var p = a.lerp(b, k).lerp(b.lerp(c, k), k)
	var p2 = a.lerp(b, minf(1, k + 0.01)).lerp(b.lerp(c, minf(1, k + 0.01)), minf(1, k + 0.01))
	car.position = p
	if p2.distance_to(p) > 0.0005:
		car.rotation.y = lerp_angle(car.rotation.y, atan2(-(p2.x - p.x), -(p2.z - p.z)), dt * 6)
	for l in car_lights:
		l.light_energy = 3.0 if t < 7.2 else 0.0
	if t < 6.5:
		cam.position = Vector3(-1.0, 1.9, 24.5)
		cam.look_at(car.position + Vector3(0, 0.8, 0))
	else:
		var e = ease_io(clampf((t - 6.5) / 2.5, 0, 1))
		cam.position = Vector3(-4.0, 1.65, 18.6).lerp(Vector3(-8.4, 1.65, 18.2), e)
		# vystoupí a jde pěšky ke vchodu, zatímco mluví
		arrive_w = arrive_w + dt if t > 8.6 else 0.0
		var w = clampf((arrive_w - 3.0) / 11.0, 0, 1)
		var gait = 1.0 if w > 0.0 and w < 1.0 else 0.0
		cam.position = cam.position.lerp(Vector3(-9.7, 1.65, 12.6), w) + Vector3(sin(arrive_w * 5.5) * 0.02, absf(sin(arrive_w * 5.5)) * 0.035, 0) * gait
		if gait > 0 and fmod(arrive_w, 0.571) < dt:
			audio.sfx("step", 0.3)
		cam.look_at(Vector3(-10, lerpf(2.6 + (1 - e) * 0.6, 1.7, w), lerpf(10.3, 9.0, w)))
	if t > 7.0 and t - dt <= 7.0:
		audio.sfx("clunk", 0.6)
	if t > 8.5 and t - dt <= 8.5:
		for l in L.arrive:
			say("P", l)
	if t > 8.5 and (line != null or Q.size()):
		scene_t = minf(scene_t, 12.9)
	if t > 14.0:
		_arrive_light(false)
		S = "tour"
		scene_t = 0.0
		tour_i = -1
		_tour_next()

func _build_office() -> void:
	var o = Node3D.new()
	o.name = "Office3"
	add_child(o)
	# monitor LCD (2004), počítačová skříň, klávesnice, myš, hrnek, šuplík s prášky
	var black = _mat("#1a1a1e", 0.4, 0.3)
	var silver = _mat("#a8aab0", 0.35, 0.6)
	_box(o, Vector3(0.24, 0.02, 0.18), Vector3(0, 0.83, 7.2), black)
	_box(o, Vector3(0.05, 0.22, 0.05), Vector3(0, 0.95, 7.2), black)
	_box(o, Vector3(0.58, 0.44, 0.05), Vector3(0, 1.18, 7.2), black)
	var scr = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(0.52, 0.38)
	scr.mesh = q
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_texture = _bliss_tex()
	screen_mat.emission_enabled = true
	screen_mat.emission_texture = screen_mat.albedo_texture
	screen_mat.emission_energy_multiplier = 0.9
	scr.material_override = screen_mat
	scr.position = Vector3(0, 1.185, 7.228)
	o.add_child(scr)
	_box(o, Vector3(0.2, 0.44, 0.46), Vector3(0.75, 1.04, 7.15), silver)
	_box(o, Vector3(0.12, 0.02, 0.01), Vector3(0.75, 1.18, 7.385), black)
	_box(o, Vector3(0.02, 0.02, 0.01), Vector3(0.75, 1.0, 7.385), _mat("#40ff60", 0.5))
	_box(o, Vector3(0.46, 0.025, 0.16), Vector3(0, 0.835, 7.55), _mat("#2a2a2e", 0.6))
	_box(o, Vector3(0.06, 0.025, 0.1), Vector3(0.38, 0.835, 7.6), _mat("#2a2a2e", 0.6))
	var mug = MeshInstance3D.new()
	var cm = CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.04
	cm.height = 0.1
	mug.mesh = cm
	mug.material_override = _mat("#b02020", 0.5)
	mug.position = Vector3(-0.65, 0.87, 7.4)
	o.add_child(mug)
	_box(o, Vector3(0.5, 0.18, 0.6), Vector3(-0.85, 0.62, 7.2), _mat("#3a2a1e", 0.8))
	_box(o, Vector3(0.12, 0.03, 0.02), Vector3(-0.85, 0.62, 7.51), silver)
	# kávovar (sanity: káva uklidní)
	_box(o, Vector3(0.24, 0.34, 0.24), Vector3(1.12, 1.0, 7.1), _mat("#2a2a2e", 0.4, 0.4))
	_box(o, Vector3(0.24, 0.06, 0.1), Vector3(1.12, 1.14, 7.25), _mat("#2a2a2e", 0.4, 0.4))
	_box(o, Vector3(0.14, 0.12, 0.12), Vector3(1.12, 0.89, 7.25), _mat("#203040", 0.1, 0.3))
	coffee_led = _box(o, Vector3(0.03, 0.03, 0.01), Vector3(1.2, 1.08, 7.225), _mat("#ff3020", 0.5))
	# lampa
	_box(o, Vector3(0.14, 0.02, 0.14), Vector3(-1.0, 0.83, 7.0), black)
	_box(o, Vector3(0.02, 0.36, 0.02), Vector3(-1.0, 1.0, 7.0), black)
	_box(o, Vector3(0.16, 0.08, 0.12), Vector3(-0.95, 1.18, 7.05), _mat("#2a5a2a", 0.5))
	desk_lamp = OmniLight3D.new()
	desk_lamp.light_color = Color("#ffd8a0")
	desk_lamp.light_energy = 1.1
	desk_lamp.omni_range = 4.5
	desk_lamp.position = Vector3(-0.9, 1.1, 7.2)
	o.add_child(desk_lamp)
	# židle za hráčem
	_box(o, Vector3(0.5, 0.08, 0.5), Vector3(0, 0.5, 8.75), _mat("#202024", 0.7))
	_box(o, Vector3(0.5, 0.6, 0.06), Vector3(0, 0.85, 9.02), _mat("#202024", 0.7))
	# bezpečnostní roleta ve dveřích (západ) a klapka šachty (východ)
	door_n = Node3D.new()
	door_n.position = Vector3(-2.86, 0, 7.8)
	o.add_child(door_n)
	var dm = _mat("#5a5a60", 0.45, 0.75)
	for i in 10:
		_box(door_n, Vector3(0.06, 0.22, 1.64), Vector3(0, 0.12 + i * 0.23, 0), dm)
	_box(door_n, Vector3(0.08, 0.1, 1.66), Vector3(0, 0.02, 0), _mat("#e8c020", 0.6))
	vent_n = Node3D.new()
	vent_n.position = Vector3(2.86, 0, 7.6)
	o.add_child(vent_n)
	_box(vent_n, Vector3(0.05, 0.92, 0.92), Vector3(0, 0.6, 0), _mat("#4a4a50", 0.5, 0.7))
	for i in 4:
		_box(vent_n, Vector3(0.07, 0.04, 0.8), Vector3(0, 0.3 + i * 0.2, 0), _mat("#2a2a2e", 0.5, 0.7))
	door_light = SpotLight3D.new()
	door_light.light_color = Color("#fff4d0")
	door_light.spot_range = 7
	door_light.spot_angle = 32
	door_light.light_energy = 0
	add_child(door_light)
	door_light.look_at_from_position(Vector3(-2.5, 2.4, 8.4), Vector3(-4.6, 1.0, 7.8))
	vent_light = SpotLight3D.new()
	vent_light.light_color = Color("#fff4d0")
	vent_light.spot_range = 6
	vent_light.spot_angle = 30
	vent_light.light_energy = 0
	add_child(vent_light)
	vent_light.look_at_from_position(Vector3(2.4, 1.6, 8.2), Vector3(4.6, 0.4, 7.6))

func _bliss_tex() -> ImageTexture:
	var img = Image.create(128, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 128:
			var c = Color("#3a7bd5").lerp(Color("#9ec9f0"), y / 60.0)
			var hill = 62 + 14 * sin(x / 128.0 * PI * 0.9 + 0.3) * 0.8
			if y > hill:
				c = Color("#5fae2e").lerp(Color("#2e7a12"), (y - hill) / 30.0)
			if y > 88:
				c = Color("#2456d6")
			if y > 88 and x < 22:
				c = Color("#3a9a3a")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

## Pan Kroupa – majitel Frights & Hides (vylepšený kostičkový model z Voxie's 4)
func make_kroupa() -> Dictionary:
	return preload("res://scripts/people.gd").modern("pan_kroupa_nav3os", "Kroupa")

# ------------------------------------------------------------------ dialogy
func say(who: String, t: String) -> void:
	Q.append([who, t])
func tick_lines(dt: float) -> void:
	if line:
		line.age += dt
		if line.age > line.dur:
			line = null
	if line == null and Q.size():
		var n = Q.pop_front()
		var who: String = n[0]
		var d: float
		var pan0 = _hare_pan() if who == "H" else (-0.1 if who == "V" else 0.0)
		d = audio.voice_en(who, n[1], 0.8, pan0)
		if d > 0.0: pass
		else:
			d = clampf(n[1].length() * 0.06, 2.0, 6.0)
		line = {"who": who, "t": n[1], "dur": d + 0.45, "age": 0.0}
func talking(who: String) -> bool:
	return line != null and line.who == who and line.age < line.dur - 0.4

func _hare_pan() -> float:
	var d = hare.position - EYE
	return clampf(d.x / 6.0, -1, 1)

# ------------------------------------------------------------------ prohlídka (noc 1)
const TOUR_SHOT := {
	"LOBBY": [Vector3(-10, 0, 4.5), Vector3(-7.4, 1.6, 8.6), Vector3(-10, 1.4, 4.5)],
	"ARC": [Vector3(-9, 0, -0.8), Vector3(-7.0, 1.6, 1.4), Vector3(-11, 1.0, -5)],
	"HALL": [Vector3(0.7, 0, 0.6), Vector3(1.6, 1.6, 3.2), Vector3(-1.9, 1.2, 0.4)],
	"COC": [Vector3(6.1, 0, 2.7), Vector3(6.9, 1.55, 5.6), Vector3(8.6, 1.1, 2.6)],
	"PIZ": [Vector3(5.6, 0, -4.4), Vector3(3.8, 1.6, -2.4), Vector3(8, 0.8, -5)],
	"ARCH": [Vector3(1.6, 0, -10.6), Vector3(-0.4, 1.6, -8.6), Vector3(0, 1.6, -13.8)],
	"BACK": [Vector3(1.6, 0, -15.6), Vector3(-0.3, 1.6, -14.4), Vector3(0, 1.2, -20)],
	"OFF": [Vector3(-1.7, 0, 8.4), Vector3(0.4, 1.4, 9.4), Vector3(-1.7, 1.5, 8.4)],
}
var tour_i := 0
var tour_l: OmniLight3D
## světlo prohlídky: svítí na Kroupu a exponát, vzdálená světla mapy zhasnou (limit světel v GLES)
## doplňkové světlo u kamery pro jumpscare a krátké vzpomínky
func _cam_light(e: float, col: String, ahead: float, up: float) -> void:
	_tour_light_make()
	if not tour_l.visible:      # GLES bere jen pár světel na předmět: vzdálená zhasnout
		_far_lights_off(cam.position - cam.basis.z * 1.5, 3.5 if S == "scare" else 6.0)
	tour_l.visible = true
	tour_l.light_energy = e
	tour_l.shadow_enabled = false
	tour_l.light_color = Color(col)
	tour_l.position = cam.position - cam.basis.z * ahead + Vector3(0, up, 0)
func _tour_light_make() -> void:
	if tour_l == null:
		tour_l = OmniLight3D.new()
		tour_l.light_color = Color("#ffe6c0")
		tour_l.light_energy = 1.7
		tour_l.omni_range = 7.5
		add_child(tour_l)
func _tour_light(on: bool) -> void:
	_ex_lights(false)
	_tour_light_make()
	tour_l.light_color = Color("#ffe6c0")
	tour_l.light_energy = 1.7
	tour_l.visible = on
	if not on:
		return
	var sh = TOUR_SHOT[L.tour[tour_i].at]
	tour_l.position = (sh[1] as Vector3).lerp(sh[2], 0.35) + Vector3(0, 0.75, 0)
	_far_lights_off(sh[2], 7.0)
func _far_lights_off(at: Vector3, d: float) -> void:
	for l in world.find_children("*", "OmniLight3D", true, false) + world.find_children("*", "SpotLight3D", true, false):
		if l.visible and l != desk_lamp and l.global_position.distance_to(at) > d:
			l.visible = false
			ex_off.append(l)
func start_tour() -> void:
	new_night(1)
	S = "tour"
	scene_t = 0.0
	tour_i = -1
	_tour_next()
func _tour_next() -> void:
	tour_i += 1
	Q.clear()
	line = null
	if tour_i >= L.tour.size():
		_tour_light(false)
		kroupa.root.visible = false
		S = "intro"
		scene_t = 0.0
		return
	var st = L.tour[tour_i]
	kroupa.root.visible = true
	_tour_light(true)
	var sh = TOUR_SHOT[st.at]
	kroupa.root.position = sh[0] + Vector3(-0.8, 0, 0.6)
	kroupa.walk_to = sh[0]
	G.tour_cut = 0.0
	for l in st.o:
		say("O", l)
	if L.tour_p.has(st.at):
		say("P", L.tour_p[st.at])
func tour_tick(dt: float) -> void:
	G.tour_cut += dt
	var st = L.tour[tour_i]
	var sh = TOUR_SHOT[st.at]
	var kr: Node3D = kroupa.root
	var to: Vector3 = kroupa.walk_to
	var moving = kr.position.distance_to(to) > 0.05
	if moving:
		kr.position = kr.position.move_toward(to, dt * 1.1)
		kr.rotation.y = atan2(to.x - kr.position.x, to.z - kr.position.z)
	else:
		var c: Vector3 = sh[1]
		kr.rotation.y = lerp_angle(kr.rotation.y, atan2(c.x - kr.position.x, c.z - kr.position.z), dt * 4)
	preload("res://scripts/people.gd").animate(kroupa, t_now, dt, moving, talking("O"), "point" if st.at in ["HALL", "COC", "ARCH"] and talking("O") and G.tour_cut > 3 else "")
	cam.position = sh[1] + Vector3(sin(t_now * 0.4) * 0.05, sin(t_now * 0.9) * 0.02, 0)
	var look: Vector3 = (sh[2] as Vector3).lerp(kr.position + Vector3(0, 1.5, 0), 0.5 + (0.5 if st.at != "COC" else -0.2) * sin(G.tour_cut * 0.3))
	cam.look_at(look)
	tick_lines(dt)
	if line == null and Q.is_empty() and G.tour_cut > 1.0:
		_tour_next()

# ------------------------------------------------------------------ noc
func new_night(n: int) -> void:
	G = {
		"night": n, "t": 0.0, "look": 0.0, "lookT": 0.0, "mon": false, "monA": 0.0,
		"door": false, "vent": false, "dl": false, "vl": false, "san": 100.0, "heat": 0.0,
		"cam": "08", "staticT": 0.0, "typed": 0, "pills": 2 if n >= 3 else 1, "pillT": 0.0,
		"hare": {"node": "BACK", "path": [], "wait": 25.0 - n * 3, "at": 0.0, "bang": 0.0, "goal": "", "ph": 0.0, "moving": false, "lure": "", "lureT": 0.0, "talkT": 14.0, "atk": false},
		"lureCd": 0.0, "hall": 0.0, "hallT": 6.0, "heartT": 0.0, "kroupa": n > 1, "kt": 0.0, "mail": 0, "app": "desk",
		"pow": 100.0, "bangs": 0, "powFlash": 0.0, "blackout": false, "blackT": 0.0, "roam": false, "rp": {"x": 0.0, "z": 9.2, "yaw": 0.0, "pitch": 0.0, "bob": 0.0},
		"shadows": [], "scareFace": null, "vox": {"hp": 100.0, "callT": 25.0, "called": false, "twitch": 0.0, "beat": false, "hitT": 0.0, "watch": 0.0}, "fire": false, "fireT": 0.0, "debT": 0.0, "shake": 0.0, "task": {},
		"mailsRead": {}, "brew": 0.0, "coffeeCd": 0.0, "cups": 0, "tour_cut": 0.0, "nausea": 0.0, "hurtT": 0.0, "dead_by": "",
	}
	hare.position = NODES.BACK
	hare.rotation = Vector3.ZERO
	hare.visible = true
	Q.clear()
	line = null
	door_n.position.y = 2.36
	vent_n.position.y = -0.95
	desk_lamp.visible = true
	env.ambient_light_color = Color("#4a4458")
	restore_voxie()
	hare_burnt(false)
	sys.restore_building()
	if end_out:
		end_out.visible = false
	G.kroupa = n > 1 and n < 8
	hal.reset()
	visit = null
	sys.setup(n)
func start_night(n: int, skip_video := false) -> void:
	audio.stop_menu_song()
	if n in MEM_SCENES and not skip_video:
		start_scene(n)
		return
	new_night(n)
	if n == 8:
		st_set("v3_cust", CUST)
		if cn_on("noPills"): G.pills = 0
		if cn_on("lowPow"): G.pow = 50.0
	elif L.memory.has(str(n)):
		S = "memory"
		scene_t = 0.0
		for l in L.memory[str(n)]:
			say("P", l)
		return
	S = "intro"
	scene_t = 0.0
## hrané vzpomínky: 1 = jak vznikl požár, 3 = malý Tomáš a D., 4 = noc, kdy D. zničil animatroniky
const MEM_SCENES := {1: "vzpominka_pozar", 3: "kroupa_cut", 4: "vzpominka_noc"}
var fire_mem: Node3D
var mem_n := 1
func start_scene(n: int) -> void:
	new_night(n)
	mem_n = n
	S = "firemem"
	scene_t = -0.4        # první snímek je černý, mezitím se staví mapa
	hare.visible = false
	kroupa.root.visible = false
func fire_memory_tick(dt: float) -> void:
	tick_lines(dt)
	if fire_mem == null:
		if scene_t < 0.0:
			return
		fire_mem = load("res://scripts/%s.gd" % MEM_SCENES[mem_n]).new()
		fire_mem.game = self
		world.visible = false
		add_child(fire_mem)
		scene_t = 0.0
	fire_mem.tick(scene_t, dt)
	if fire_mem.done:
		skip_scene()
func skip_scene() -> void:
	end_fire_memory()
	if from_extras:
		back_to_extras()
		return
	if mem_n == 1:
		start_arrive()
	else:
		start_night(mem_n, true)
func end_fire_memory() -> void:
	if fire_mem:
		fire_mem.finish()
		fire_mem = null
		Q.clear()
		line = null
	world.visible = true
const MEM_CAM := {
	"2": [Vector3(-4.0, 1.7, 22.0), Vector3(-10, 3.0, 10.3), Vector3(-12.0, 1.7, 19.0)],
	"3": [Vector3(5.4, 1.5, 4.9), Vector3(8, 1.2, 3), Vector3(6.5, 1.4, 1.2)],
	"4": [Vector3(-4.6, 1.6, 1.5), Vector3(-3.0, 1.2, 7.8), Vector3(-4.4, 1.6, 5.0)],
	"5": [Vector3(-1.0, 1.6, -14.6), Vector3(0, 1.4, -20), Vector3(1.2, 1.4, -16.5)],
	"6": [Vector3(-7.5, 1.6, 9.0), Vector3(-12, 1.2, 6), Vector3(-7.4, 1.6, 4.0)],
	"7": [Vector3(1.8, 1.6, -15.2), Vector3(0, 1.2, -20.5), Vector3(-1.6, 1.6, -15.6)],
}
func memory_tick(dt: float) -> void:
	tick_lines(dt)
	var c = MEM_CAM[str(G.night)]
	var k = clampf(scene_t / 16.0, 0, 1)
	cam.position = (c[0] as Vector3).lerp(c[2], ease_io(k))
	cam.look_at(c[1])
	hare.visible = G.night >= 5
	hare.position = NODES.BACK
	hare.rotation = Vector3.ZERO
	if (line == null and Q.is_empty() and scene_t > 2.0) or scene_t > 30.0:
		Q.clear()
		line = null
		S = "intro"
		scene_t = 0.0
func begin_play() -> void:
	S = "play"
	scene_t = 0.0
	audio.start_ambient()
	if G.kroupa:
		visit = preload("res://scripts/navsteva.gd").new()
		visit.start(self, G.night)
	else:
		kroupa.root.visible = false

func hour() -> int:
	return int(G.t / HOUR) if G else 0

func harder() -> float:
	if G.night == 8:
		return minf(CUST.hare, 20) / 10.0 + maxf(0, CUST.hare - 20) * 0.04 + hour() * 0.05   # 20 = jako dřív, 40 = maximum
	return (minf(G.night, 6) - 1) * 0.2 + hour() * 0.08

func play_tick(dt: float) -> void:
	G.t += dt
	if G.t >= HOUR * 6:
		return win_night()
	if G.task.kind == "fire" and G.t >= HOUR * 4 and G.task.done < 2:
		G.t = minf(G.t, HOUR * 4 + 0.5)
	tick_lines(dt)
	# Kroupa na začátku noci zaklepe a přijde
	if G.kroupa and visit:
		visit.tick(dt)
		G.t = minf(G.t, 2.0)
	if G.roam:
		sys.roam_tick(dt)
	# pohled a monitor
	G.monA = move_toward(G.monA, 1.0 if G.mon else 0.0, dt * 4)
	if keys.get("left") or keys.get("a"):
		G.look = minf(LOOK_DOOR, G.look + dt * 2.2)
	if keys.get("right") or keys.get("d"):
		G.look = maxf(LOOK_VENT, G.look - dt * 2.2)
	if G.lookT != 0.0:
		G.look = move_toward(G.look, G.lookT, dt * 3.5)
		if absf(G.look - G.lookT) < 0.01:
			G.lookT = 0.0
	door_n.position.y = move_toward(door_n.position.y, 0.0 if G.door else 2.36, dt * 7)
	vent_n.position.y = move_toward(vent_n.position.y, 0.0 if G.vent else -0.95, dt * 5)
	door_light.light_energy = 3.5 if G.dl and not G.door else 0.0
	vent_light.light_energy = 3.0 if G.vl and not G.vent else 0.0
	G.staticT = maxf(0, G.staticT - dt)
	G.lureCd = maxf(0, G.lureCd - dt)
	G.pillT = maxf(0, G.pillT - dt)
	coffee_tick(dt)
	sys.tick(dt)
	if S != "play":
		return
	var hare_off = G.night == 8 and CUST.hare <= 0
	if not G.kroupa and not DEV.freeze and not G.hare.get("dead", false) and not hare_off:
		hare_ai(dt)
	elif hare_off:
		_hare_pose(dt, false)
	sanity_tick(dt)
	hal.tick(dt)
	if DEV.god:
		G.san = 100.0
		G.pow = 100.0

# ------------------------------------------------------------------ Hollow Hare
func _via(a: String, b: String) -> Array:
	if VIA.has(a + "-" + b):
		return VIA[a + "-" + b].duplicate()
	if VIA.has(b + "-" + a):
		var v = VIA[b + "-" + a].duplicate()
		v.reverse()
		return v
	return []
func _bfs(from: String, to: String) -> Array:
	var prev = {from: ""}
	var q = [from]
	while q.size():
		var c = q.pop_front()
		if c == to:
			break
		for n in LINKS[c]:
			if not prev.has(n):
				prev[n] = c
				q.append(n)
	var out = []
	var c = to
	while prev.has(c) and prev[c] != "":
		out.push_front(c)
		c = prev[c]
	return out
const ROOM_NODE := {"OFF": "DOOR", "HALL": "HALL", "WC": "WC", "LOBBY": "LOBBY", "ARC": "ARC", "PIZ": "PIZ", "COC": "COC", "ARCH": "ARCH", "BACK": "BACK", "STG": "STG", "PIT": "PIT", "WORK": "WORK"}
func room_at(x: float, z: float):
	for id in MAP.rooms:
		var r = MAP.rooms[id]
		if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1:
			return id
	return null
## po pronásledování: zajíc se vrátí do uzlu místnosti, ve které stojí (bez chůze zdí)
func hare_resync() -> void:
	var H = G.hare
	var r = room_at(hare.position.x, hare.position.z)
	if r == null:
		return
	var nd: String = ROOM_NODE[r]
	if nd == "DOOR":
		nd = "WC"
	H.node = nd
	H.path = [[NODES[nd], nd]] if r != "OFF" else [[Vector3(-1.5, 0, 7.8), ""], [Vector3(-4.5, 0, 7.8), ""], [NODES.WC, "WC"]]
func hare_go(target: String) -> void:
	var H = G.hare
	if H.path.size() and not H.get("force", false):
		# nejdřív dojde do příštího uzlu, pak se otočí k novému cíli
		H.goal = target
		return
	H.force = false
	var route = _bfs(H.node, target)
	if route.is_empty():
		return
	var nxt: String = route[0]
	H.path = []
	for p in _via(H.node, nxt):
		H.path.append([Vector3(p[0], 0, p[1]), ""])
	H.path.append([NODES[nxt], nxt])
	H.goal = target

func hare_ai(dt: float) -> void:
	var H = G.hare
	H.lureT = maxf(0, H.lureT - dt)
	if H.atk:
		return
	H.flee = maxf(0, H.get("flee", 0.0) - dt)
	# při chůzi po budově tě zajíc pronásleduje, když je blízko
	if G.roam and hare.position.y > -0.5 and H.flee <= 0:
		var pp = Vector3(G.rp.x, 0, G.rp.z)
		var d = hare.position.distance_to(pp)
		var clear = d < 6.5
		if clear:
			for k in range(1, 9):
				var q = hare.position.lerp(pp, k / 9.0)
				if not sys.walkable(q.x, q.z, true):
					clear = false
					break
		if not clear and H.get("chasing", false):
			H.chasing = false
			hare_resync()
		if clear:
			H.chasing = true
			var dir = (pp - hare.position).normalized()
			var sp = (1.3 + harder() * 0.5) * (0.6 if G.fire else 1.0)
			hare.position += dir * sp * dt
			hare.rotation.y = lerp_angle(hare.rotation.y, atan2(dir.x, dir.z), dt * 6)
			H.ph += dt * 6
			H.path = []
			_hare_pose(dt, true)
			if fmod(H.ph, PI) < dt * 6:
				audio.sfx("step", 0.4, 0.0)
			return
	var at_office = H.node == "DOOR" or H.node == "VENTDOOR"
	if at_office and H.path.is_empty():
		H.at += dt
		var shut = G.door if H.node == "DOOR" else G.vent
		hare.position = NODES[H.node] + (Vector3(0, -1.15, 0) if H.node == "VENTDOOR" else Vector3.ZERO)
		hare.rotation.y = PI / 2 if H.node == "DOOR" else -PI / 2
		_hare_pose(dt, false)
		if shut:
			H.bang -= dt
			if H.bang <= 0:
				H.bang = randf_range(0.9, 1.6)
				audio.sfx("clunk", 0.9, -0.8 if H.node == "DOOR" else 0.8)
				sys.on_bang()
				G.san -= 2.5
				G.staticT = 0.15
			if H.at > 9.0 - harder() * 2:
				H.at = 0.0
				H.node = "WC" if H.node == "DOOR" else "VENT"
				hare.position = NODES[H.node]
				H.wait = randf_range(4, 8)
				hare_go(pick(["BACK", "ARCH", "LOBBY", "PIZ"]) if H.node == "WC" else "BACK")
		elif (H.at > maxf(1.4, 3.6 - harder()) or (G.blackout and H.at > randf_range(4.0, 7.0))) and not DEV.god and not G.roam:
			jumpscare()
		return
	if H.path.size():
		var p: Vector3 = H.path[0][0]
		var d = hare.position.distance_to(p)
		var sp = (1.0 + harder() * 0.6) * (0.55 + 0.45 * absf(sin(H.ph)))
		if H.node == "VENT" or H.path[0][1] == "VENTDOOR":
			sp *= 0.8
		if d < 0.15:
			if H.path[0][1] != "":
				H.node = H.path[0][1]
				if H.node == "DOOR" or H.node == "VENTDOOR":
					H.at = 0.0
					H.bang = 2.5
					audio.sfx("servo", 0.6, -0.8 if H.node == "DOOR" else 0.8)
			H.path.pop_front()
			if H.path.is_empty():
				if H.goal != "" and H.goal != H.node:
					hare_go(H.goal)
				else:
					H.wait = maxf(2.5, randf_range(7, 14) - harder() * 4)
		else:
			var dir = (p - hare.position).normalized()
			hare.position += dir * minf(d, sp * dt)
			hare.rotation.y = lerp_angle(hare.rotation.y, atan2(dir.x, dir.z), dt * 6)
			var ph0 = H.ph
			H.ph += dt * 5.0
			if floor(ph0 / PI) != floor(H.ph / PI):
				var dist = hare.position.distance_to(EYE)
				audio.sfx("step", clampf(0.5 - dist * 0.03, 0.03, 0.5), _hare_pan())
				if randf() < 0.3:
					audio.sfx("servo", clampf(0.3 - dist * 0.02, 0.02, 0.3), _hare_pan())
		# ve větrací šachtě se plazí
		if H.node in ["VENT", "VENTDOOR"] or (H.path.size() and H.path[0][1] in ["VENT", "VENTDOOR"] and hare.position.x > 2.5):
			hare.position.y = -1.15
		else:
			hare.position.y = 0.0
		_hare_pose(dt, true)
	else:
		_hare_pose(dt, false)
		H.wait -= dt
		if H.wait <= 0:
			var target: String
			if H.lure != "" and H.lureT > 0:
				target = H.lure
				H.lure = ""
			elif H.get("flee", 0.0) > 0:
				target = pick(["BACK", "ARCH", "PIZ"])
			elif randf() < 0.25 + harder() * 0.35 and hour() >= 1 - int(G.night >= 3):
				target = "DOOR" if randf() < 0.55 else "VENTDOOR"
			else:
				target = pick(LINKS[H.node])
				if target in ["DOOR", "VENTDOOR"] and hour() < 1:
					target = "BACK"
			hare_go(target)
	if H.node == "VOXIE" and H.path.is_empty() and G.vox.beat and not sys.vox_watched():
		hare.rotation.y = lerp_angle(hare.rotation.y, atan2(-1.0, 0.0), dt * 5)
		var cyc = fmod(t_now, 0.55) / 0.55
		var a = -2.6 + ease_io(clampf(cyc / 0.35, 0, 1)) * 2.2
		hare_parts.arm_R.rotation = hare_base.arm_R + Vector3(a, 0, 0)
		hare_parts.arm_L.rotation = hare_base.arm_L + Vector3(-2.4 - a * 0.3, 0, 0)
		hare_parts.chest.rotation = hare_base.chest + Vector3(0.35, 0, 0)
	if G.mon:
		hare_stare(dt)
	# promluva
	H.talkT -= dt
	if H.talkT <= 0 and line == null and Q.is_empty():
		H.talkT = randf_range(16, 28) - G.night * 1.5
		var pool = L.hare.slice(0, 7)
		for k in L.hare_n:
			if int(k) <= G.night and int(k) < 7:
				pool += L.hare_n[k]
				if int(k) == G.night:
					pool += L.hare_n[k] + L.hare_n[k]
		say("H", pick(pool))

## Hollow Hare se na rozdíl od ostatních vždycky dívá přímo do kamery
func hare_stare(dt: float) -> void:
	if not hare_on_cam():
		return
	var c = MAP.cams[G.cam]
	var cp = Vector3(c.pos[0], c.pos[1], c.pos[2])
	var to = cp - hare.position
	var yaw = atan2(to.x, to.z)
	if G.hare.path.is_empty():
		hare.rotation.y = lerp_angle(hare.rotation.y, yaw, dt * 3)
	var rel = wrapf(yaw - hare.rotation.y, -PI, PI)
	var head: Node3D = hare_parts.head
	head.rotation.y = hare_base.head.y + clampf(rel, -1.2, 1.2)
	head.rotation.x = hare_base.head.x - atan2(to.y - 1.9, Vector2(to.x, to.z).length()) * 0.8

func _hare_pose(dt: float, walking: bool) -> void:
	for nm in ["shin_L", "shin_R", "forearm_L", "forearm_R"]:
		hare_parts[nm].rotation = hare_base[nm] + Vector3((maxf(0, sin((G.hare.ph if G else 0.0) + (0.0 if nm.ends_with("R") else PI))) * 0.7 if walking else 0.0) if nm.begins_with("shin") else -0.25, 0, 0)
	var H = G.hare if G else {"ph": 0.0}
	var ph: float = H.ph
	var sw = sin(ph) * 0.5 if walking else 0.0
	hare_parts.leg_L.rotation = hare_base.leg_L + Vector3(sw, 0, 0)
	hare_parts.leg_R.rotation = hare_base.leg_R + Vector3(-sw, 0, 0)
	hare_parts.arm_L.rotation = hare_base.arm_L + Vector3(-sw * 0.6, 0, 0)
	hare_parts.arm_R.rotation = hare_base.arm_R + Vector3(sw * 0.6, 0, 0)
	# trhavé škubnutí hlavou (zámky)
	var tw = 0.0
	if fmod(t_now * 1.7, 4.0) < 0.12:
		tw = randf_range(-0.3, 0.3)
	hare_parts.head.rotation = hare_base.head + Vector3(sin(t_now * 0.7) * 0.05, sin(t_now * 0.5) * 0.15 + tw, tw * 0.5)
	var open = 0.0
	if talking("H"):
		open = absf(sin(t_now * 12)) * 0.35
	hare_parts.jaw.rotation = hare_base.jaw + Vector3(open, 0, 0)
	hare_parts.chest.rotation = hare_base.chest + Vector3(0, 0, sin(ph * 0.5) * 0.05 if walking else 0.0)

## 3× bliknutí světlem na zajíce = uteče od hráče na 30 s
func blink(where: String) -> void:
	var H = G.hare
	var hit = false
	if where == "ROAM":
		sys.flash_blink = 0.15
		audio.sfx("click", 0.6)
		var p = Vector3(G.rp.x, 0, G.rp.z)
		var to = hare.position - p
		to.y = 0
		var fwd = Vector3(-sin(G.rp.yaw), 0, -cos(G.rp.yaw))
		hit = to.length() < 9 and fwd.dot(to.normalized()) > 0.8
	else:
		hit = H.node == where and H.path.is_empty()
	if not hit:
		return
	if t_now - H.get("blinkT", -99.0) > 4.0:
		H.blinks = 0
	H.blinkT = t_now
	H.blinks = H.get("blinks", 0) + 1
	if H.blinks >= 3:
		H.blinks = 0
		H.flee = 30.0
		H.at = 0.0
		H.node = "WC" if where == "DOOR" else ("VENT" if where == "VENTDOOR" else H.node)
		if where == "ROAM":
			var far = "BACK" if G.rp.z > -8 else "LOBBY"
			hare_go(far)
		else:
			hare.position = NODES[H.node]
			hare_go("BACK")
		audio.sfx("servo", 0.8, _hare_pan())
		say("H", "Pusť mě ven. Bolí to.")

func lure() -> void:
	if G.lureCd > 0:
		return
	G.lureCd = 22.0
	var room: String = CAM_ROOM[G.cam]
	audio.sfx("lure", 0.7)
	if G.hare.node not in ["DOOR", "VENTDOOR"] and room != "VENT":
		G.hare.lure = room
		G.hare.lureT = 20.0
		G.hare.wait = minf(G.hare.wait, 1.0)
		if G.hare.path.size():
			G.hare.goal = room

# ------------------------------------------------------------------ sanity (příčetnost)
func hare_on_cam() -> bool:
	if not G.mon or G.app != "cam" or G.staticT > 0:
		return false
	var c = MAP.cams[G.cam]
	var cp = Vector3(c.pos[0], c.pos[1], c.pos[2])
	var lk = Vector3(c.look[0], c.look[1], c.look[2])
	var to = (hare.position + Vector3(0, 1.4, 0)) - cp
	return to.length() < 14 and (lk - cp).normalized().dot(to.normalized()) > 0.6
func hare_seen_at_office() -> bool:
	var H = G.hare
	if H.node == "DOOR" and H.path.is_empty() and not G.door and G.dl and absf(G.look - LOOK_DOOR) < 0.5 and not G.mon:
		return true
	if H.node == "VENTDOOR" and H.path.is_empty() and not G.vent and G.vl and absf(G.look - LOOK_VENT) < 0.5 and not G.mon:
		return true
	return false

func sanity_tick(dt: float) -> void:
	var drain = 0.0
	if hare_on_cam():
		drain += 3.2 + harder() * 2.0
	if hare_seen_at_office():
		drain += 5.0
	if G.door:
		drain += 0.55
	if G.vent:
		drain += 0.45
	G.heat = clampf(G.heat + ((0.03 if G.door else 0.0) + (0.025 if G.vent else 0.0) - 0.02) * dt * 10, 0, 1)
	drain += G.heat * 0.8
	var d2 = hare.position.distance_to(EYE)
	if d2 < 7 and not G.kroupa:
		drain += (7 - d2) * 0.12
	if G.night >= 3:
		drain += 0.05 * G.night
	if drain < 0.3:
		G.san += dt * 0.35
	G.san = clampf(G.san - drain * dt, 0, 100)
	var s = 1.0 - G.san / 100.0
	G.nausea = s
	# halucinace a tlukot srdce
	G.hallT -= dt
	if G.hallT <= 0:
		G.hallT = randf_range(5, 12) * (0.4 + G.san / 100.0)
		if G.san < 45:
			G.hall = 0.6
			audio.sfx("whisper", 0.25 + s * 0.4, randf_range(-1, 1))
	G.hall = maxf(0, G.hall - dt)
	if G.san < 40:
		G.heartT -= dt
		if G.heartT <= 0:
			G.heartT = 0.35 + G.san / 60.0
			audio.sfx("heart", 0.3 + s * 0.6)
	if G.san <= 0 and not DEV.god:
		collapse()

func take_pill() -> void:
	if G.pills <= 0 or G.pillT > 0:
		return
	G.pills -= 1
	G.pillT = 30.0
	G.san = minf(100, G.san + 30)
	audio.sfx("pick", 0.7)
	audio.sfx("can", 0.4)

func make_coffee() -> void:
	if cn_on("noCoffee"):
		return
	if G.brew > 0 or G.coffeeCd > 0:
		return
	G.brew = 6.0
	if G.get("free_coffee", false):
		G.free_coffee = false
		G.brew = 0.4
	audio.sfx("drain", 0.6, 0.6)
func coffee_tick(dt: float) -> void:
	if G.brew > 0:
		G.brew -= dt
		if fmod(G.brew, 1.2) < dt:
			audio.sfx("drip", 0.4, 0.6)
		if G.brew <= 0:
			G.brew = 0.0
			G.coffeeCd = 35.0
			G.cups += 1
			G.san = minf(100, G.san + 20)
			audio.sfx("pick", 0.6)
	G.coffeeCd = maxf(0, G.coffeeCd - dt)
	(coffee_led.material_override as StandardMaterial3D).albedo_color = Color("#ffb020") if G.brew > 0 else (Color("#40ff60") if G.coffeeCd <= 0 else Color("#ff3020"))

func type_chars(n: int) -> void:
	var txt: String = REPORTS[G.night]
	if G.typed >= txt.length():
		return
	G.typed = mini(txt.length(), G.typed + n)
	audio.sfx("click", 0.25)
	if G.hare.node not in ["DOOR", "VENTDOOR"] and not hare_on_cam():
		G.san = minf(100, G.san + 0.12 * n)
	if G.typed >= txt.length():
		audio.sfx("task", 0.8)
func report_done() -> bool:
	return G.typed >= REPORTS[G.night].length()

# ------------------------------------------------------------------ konce noci
func toggle_mon() -> void:
	G.mon = not G.mon
	G.lookT = 0.0001 if G.mon else 0.0
	audio.sfx("cam" if G.mon else "click", 0.5)
func jumpscare() -> void:
	G.hare.atk = true
	S = "scare"
	scene_t = 0.0
	G.mon = false
	G.dead_by = "hare"
	G.hits = 0
	audio.stop_ambient()
	audio.sfx("scare", 1.2)
	Q.clear()
	line = null
	say("H", "Mám tě.")
func collapse() -> void:
	Q.clear()
	line = null
	S = "collapse"
	scene_t = 0.0
	G.mon = false
	G.dead_by = "sanity"
	audio.stop_ambient()
	audio.sfx("powerdown", 0.6)
func win_night() -> void:
	audio.stop_ambient()
	if G.night >= 7 or (report_done() and sys.task_done()):
		extra.on_win()
	if G.night == 7:
		st_set("v3_end", true)
		audio.sfx("burnlong", 1.0)
		start_end7()
		return
	if G.night == 8:
		st_set("v3_cn_best", maxi(int(st_get("v3_cn_best", 0)), int(CUST.hare + CUST.sv + CUST.sd + CUST.vx)))
		CN.win(self, CUST, CN_PRESETS, "v3_cn_stars")
		S = "win"
		scene_t = 0.0
		audio.sfx("chime")
		return
	if not report_done() or not sys.task_done():
		S = "fired"
		scene_t = 0.0
		audio.sfx("hangup")
		return
	S = "win"
	scene_t = 0.0
	audio.sfx("chime")
	var n: int = G.night
	st_set("v3_night", maxi(st_get("v3_night", 1), mini(7, n + 1)))
	menu_night = mini(7, n + 1)
var ex_i := 0
## [klíč, jméno, podtitul, text, výška pohledu, vzdálenost]
const EX := [
	["hare", "HOLLOW HARE", "springlock suit · built 1980", "The yellow Hollow Bunny from 1980, Voxie's first partner. Shut down because of unstable springlocks. Six weeks before Frights & Hides opened, the former guard D. hid inside it while running from the police. The locks gave way. D. is still in there, and the suit walks. He always looks straight into the camera.", 1.3, 3.3],
	["kroupa", "TOMAS KROUPA", "owner of Frights & Hides", "Bought everything that survived the fire at Voxie's and turned it into a haunted house. Whatever you tell him, he answers: haha, think what you like. His father was a night guard who did not come home one night in 1997.", 1.1, 3.0],
	["tomas", "LITTLE TOMAS", "1997 · eight years old", "A curious boy who kept asking his dad why he had to stay at work so long. He never got an answer. They fought, the door closed, and the next time he saw his father was in the ashes.", 0.75, 2.4],
	["d", "D.", "night guard at Voxie's", "He had the key to the office on the night of the party in '97. He did not open the door. He broke the animatronics, he fired the only guard who noticed, and he lit the match. And he had a son.", 1.1, 3.0],
	["vox", "BROKEN VOXIE", "exhibit · main hall", "What was left of Voxie after the fire of 2023. On the seventh night the soul of Mr. Vojtech stirs inside him and calls out. Hollow Hare hears it and comes to smash him. Do not let him.", 1.3, 2.9],
	["svox", "SHADOW VOXIE", "a soul that is not Vojtech", "A black classic Voxie, cracked with violet light. Appears in the office or on the cameras. Do not look at him for long. He scares you and takes a piece of your sanity.", 1.3, 3.2],
	["sd", "SHADOW D.", "guilt that stayed behind", "A black figure with white eyes, crying red. Everything D. never said out loud. It stands in the corner of the office or on camera and watches you.", 1.1, 3.0],
	["burnt", "HOLLOW HARE (BURNT)", "after the fire of night 7", "What was left when Frights & Hides burned to the ground. Charred cloth, a black springlock skeleton, half of the head gone. When it fell apart, there was a man inside. D. can finally rest.", 1.3, 3.3],
	["cocoa", "COCOA'S HEAD", "exhibit · glass case", "The burnt head of Cocoa. In 1997 the soul of little Ema was trapped inside her. The guard saw her that night.", 1.25, 1.6],
	["squirm", "SQUIRM'S HEAD", "exhibit · glass case", "The burnt head of Squirm, with the hole where D. drove the guitar in. When the head burns, his old stage hologram plays one last time.", 1.25, 1.6],
	["ema", "EMA", "the girl from Voxie's", "She disappeared in May 1997, a month before her tenth birthday. Sometimes she runs past the office door. She is not trying to scare you. She is looking for the way out.", 0.9, 2.6],
	["vojtech", "MR. VOJTECH", "founder of Voxie's Fun Factory", "Ema's father. He put on the Voxie suit to save her party and the springlocks closed. He waited in there for twenty-six years for somebody to let him go.", 1.2, 3.0],
]
var ex_light: OmniLight3D
var ex_lore := false
const LORE := [
	["1980", "VoxieWorks builds the first springlock suits: Voxie Bear and the yellow Hollow Bunny. The locks give way on their own. Both are shut down and locked in storage."],
	["1993", "Mr. Vojtech opens Voxie's Fun Factory. Voxie returns as a springlock suit."],
	["May 1997", "Ema disappears at Voxie's. The police find nothing."],
	["June 14, 1997", "Her father still holds her birthday party. Mr. Vojtech puts on the Voxie suit and the locks close. The guard D. has the key to the office, and does not open it."],
	["1997", "At home, little Tomas asks his father why he stays at work so long. D. tries to tell him. He can't. They fight, and D. leaves for good."],
	["2023", "A new guard survives seven nights. D. tears the animatronics apart and fires him. On July 15 at 6:01 AM the building goes up in flames. The guard gets the blame."],
	["August 2024", "D. is finally arrested and escapes from the transport. He hides in Mr. Vojtech's storage, inside the Hollow Bunny. The locks give way, one after another."],
	["October 2024", "Tomas Kroupa buys the relics and opens Frights & Hides. The guard is back, for a normal job this time. At 4:00 on the seventh night he strikes a match."],
]
const DOCS := [
	["purchase_contract_kroupa.txt", "Contract of sale. Seller: Estate of Voxie's Fun Factory. Buyer: T. Kroupa. Subject: all property left after the fire: arcade machines, tables, stage, mascots (Voxie Bear, damaged; Cocoa, head; Squirm, head), 1x Hollow Bunny suit (storage, DO NOT OPEN - note by the fire department)."],
	["police_file_D.txt", "File: D., former night guard at Voxie's (1997). Suspected of covering up the disappearance of a child and the owner. Escaped on the way to court. Last seen near Mr. Vojtech's storage. Only his backpack and an office key from 1997 were found. Family: one son, no contact since 1997. Name of the son: [page torn]"],
	["fire_department.txt", "Fire department report: a yellow rabbit suit was found in the storage. Locks no. 3 and 7 released. A strong smell is coming from the suit. We recommend an examination. The owner, Mr. Kroupa, refused: \"It is an exhibit.\""],
	["drawing_exhibit_14.txt", "Exhibit no. 14: a child's drawing found in the ball pit of Voxie's. Figures: a bear, a rabbit, a little girl and a big man. The word DAD. The bottom corner is burnt. Visitors claim the drawing changes at night."],
	["museum_offer.txt", "The Museum of Arcade History offers a sum higher than the value of the whole building for the exhibit Hollow Bunny (1980). Transport is arranged for the morning after night 7. Condition: the exhibit must not be damaged."],
	["guard_diary.txt", "My diary. At Voxie's I saw things nobody will believe. Cocoa spoke with Ema's voice. Voxie had the eyes of Mr. Vojtech. And now this rabbit. He has green eyes. And he looks into every camera that I look into."],
]
var ex_page := "chars"
var ex_rot := 0.4
var ex_node: Node3D
var ex_key := ""
var from_extras := false
const EX_AT := Vector3(0.4, 0, -4.6)
func start_extras() -> void:
	S = "extras"
	scene_t = 0.0
	ex_i = 0
	ex_page = "chars"
	ex_key = ""
## postavy, které ve scéně nejsou pořád: nahrají se, až když je na ně řada
func _ex_load(k: String) -> void:
	if ex_node:
		ex_node.queue_free()
		ex_node = null
	var P = preload("res://scripts/people.gd")
	match k:
		"tomas", "d":
			var m = P.modern("tomas_nav3os" if k == "tomas" else "D_nav3os", k)
			ex_node = m.root
			ex_node.set_meta("m", m)
			ex_node.scale = Vector3.ONE * (0.68 if k == "tomas" else 1.0)
			if k == "tomas": m.parts.head.scale = Vector3.ONE * 1.22
		"ema", "vojtech":
			ex_node = preload("res://scripts/duse.gd").new()
			add_child(ex_node)
			ex_node.ghost("res://models/%s.glb" % ("duch_emy" if k == "ema" else "duch_vojtecha"), Color(1.0, 0.72, 0.9) if k == "ema" else Color(0.55, 0.8, 1.0))
			ex_node.show_a(1.0)
			return
		_: return
	add_child(ex_node)
## hlavy ve vitríně: zhasnout světla mapy, ať na ně zbyde světlo z extras (GLES má limit světel na předmět)
var ex_off := []
func _ex_lights(off: bool) -> void:
	for l in ex_off:
		if is_instance_valid(l): l.visible = true
	ex_off = []
	if off:
		for l in world.find_children("*", "OmniLight3D", true, false) + world.find_children("*", "SpotLight3D", true, false):
			if l.visible:
				l.visible = false
				ex_off.append(l)
func extras_tick(dt: float) -> void:
	var e = EX[ex_i]
	var k: String = e[0]
	if k != ex_key:
		ex_key = k
		ex_rot = -0.5
		_ex_load(k)
		_ex_lights(k in ["cocoa", "squirm"])
	hare.visible = k in ["hare", "burnt"]
	hare_burnt(k == "burnt")
	sys.hare_fire.emitting = false
	kroupa.root.visible = k == "kroupa"
	sys.shadow_vox.visible = k == "svox"
	sys.shadow_d.visible = k == "sd"
	var P = preload("res://scripts/people.gd")
	if hud.drag == null:
		ex_rot += dt * 0.35
	var n: Node3D = {"hare": hare, "burnt": hare, "kroupa": kroupa.root, "svox": sys.shadow_vox, "sd": sys.shadow_d}.get(k, ex_node)
	var spot: Vector3 = EX_AT
	var r: float = e[5]
	var ang := 0.0
	if k == "vox":
		spot = Vector3(-1.95, 0, 0.4)
		ang = PI / 2 + sin(ex_rot) * 0.5
	elif k in ["cocoa", "squirm"]:
		spot = Vector3(7.5 if k == "cocoa" else 9.2, 0, 2.6)
		ang = sin(ex_rot) * 0.7
	elif n:
		n.position = EX_AT + (Vector3(0, 0.06 + sin(t_now * 1.4) * 0.05, 0) if k in ["ema", "vojtech"] else Vector3.ZERO)
		n.rotation = Vector3(0, ex_rot, 0)
	if hare.visible:
		_hare_pose(dt, k == "hare" and fmod(t_now, 9.0) < 3.0)
		if k == "hare": G_ph += dt
	if k == "kroupa":
		P.animate(kroupa, t_now, dt, false, fmod(t_now, 6.0) < 2.5)
	elif ex_node and ex_node.has_meta("m"):
		P.animate(ex_node.get_meta("m"), t_now, dt, false, fmod(t_now, 6.0) < 2.0)
	spot.y = e[4]
	# postava stojí v levé půlce, panel je vpravo
	var dir := Vector3(sin(ang), 0, cos(ang))
	var side := Vector3(dir.z, 0, -dir.x)
	cam.position = spot + dir * r + Vector3(0, 0.25, 0) + side * r * 0.32
	cam.look_at(spot + side * r * 0.32)
	if ex_light == null:
		ex_light = OmniLight3D.new()
		ex_light.light_color = Color("#d8ffd8")
		ex_light.omni_range = 7
		add_child(ex_light)
	ex_light.visible = true
	ex_light.light_energy = 7.0 if k in ["cocoa", "squirm"] else 3.6
	ex_light.position = cam.position + Vector3(0.3, 0.9, 0) - dir * 0.4
var G_ph := 0.0
## scény z extras: po skončení zpátky do extras
func play_scene(k: String) -> void:
	audio.stop_menu_song()
	if ex_node:
		ex_node.queue_free()
		ex_node = null
	if ex_light:
		ex_light.visible = false
	from_extras = true
	_ex_lights(false)
	if k == "end":
		new_night(7)
		kroupa.root.visible = false
		start_end7()
	else:
		start_scene(int(k))
func back_to_extras() -> void:
	to_menu()
	start_extras()
	ex_page = "scenes"

func start_custom() -> void:
	S = "custom"
	scene_t = 0.0

func to_menu() -> void:
	from_extras = false
	if ex_node:
		ex_node.queue_free()
		ex_node = null
	ex_key = ""
	if moon and moon.visible:
		_arrive_light(false)
	if tour_l and tour_l.visible:
		_tour_light(false)
	_ex_lights(false)
	hal.reset()
	visit = null
	end_fire_memory()
	if end_out:
		end_out.finish()
	cam.fov = 72
	S = "menu"
	scene_t = 0.0
	G = null
	hare.rotation = Vector3.ZERO
	Q.clear()
	line = null
	kroupa.root.visible = false
	sys.shadow_vox.visible = false
	sys.shadow_d.visible = false
	sys.flash.light_energy = 0.0
	sys.oc_hide()
	if ex_light:
		ex_light.visible = false
	sys.hare_fire.emitting = false
	hare_burnt(false)
	hare.rotation = Vector3.ZERO
	restore_voxie()
	if sys.vox_node:
		sys.vox_node.rotation = sys.vox_base
	for c in sys.fire_root.get_children():
		c.queue_free()
	sys.fire_lights = []
	env.ambient_light_color = Color("#4a4458")
	audio.stop_ambient()
	audio.start_menu_song()

# ==================================================================
func _process(delta: float) -> void:
	audio.guard(S, S, line)   # pojistka: písnička z menu ani hlasy nepřesáhnou jinam
	var dt = minf(delta, 0.1)
	t_now += dt
	scene_t += dt
	match S:
		"tour": tour_tick(dt)
		"arrive": arrive_tick(dt)
		"play": play_tick(dt)
		"scare", "collapse": tick_lines(dt)
		"extras": extras_tick(dt)
		"tape": tape_tick(dt)
		"memory": memory_tick(dt)
		"firemem": fire_memory_tick(dt)
		"end7": end7_tick(dt)
	render(dt)
	Look.stage(0.55 if S in ["menu", "extras", "custom"] else 0.0)
	_vhs_tick(dt)
	hud.queue_redraw()

## exponát, který se v požáru rozpadne; h = výsledná výška (0 = bez zvětšení), land = zem pod ním
var relics := {}
func _relic(nm: String, res: String, noise, pos: Vector3, h: float, land: float) -> Node3D:
	var n = Node3D.new()
	n.name = nm
	var mi = MeshInstance3D.new()
	mi.mesh = load("res://models/%s.res" % res)
	n.add_child(mi)
	world.add_child(n)
	n.position = pos
	var ab: AABB = mi.mesh.get_aabb()
	var k = h / ab.size.y if h > 0 else 1.0
	mi.scale = Vector3.ONE * k
	if h > 0:
		mi.position = -Vector3(ab.get_center().x, ab.position.y, ab.get_center().z) * k
	mi.extra_cull_margin = 3.0
	var ms = []
	for i in mi.mesh.get_surface_count():
		var m: ShaderMaterial = mi.mesh.surface_get_material(i).duplicate()
		m.set_shader_parameter("nz", noise)
		m.set_shader_parameter("sc", k)
		m.set_shader_parameter("spread", 0.75 / k)
		m.set_shader_parameter("top", ab.end.y)
		m.set_shader_parameter("land", (land - mi.position.y) / k)
		mi.set_surface_override_material(i, m)
		ms.append(m)
	relics[nm] = {"node": n, "mats": ms, "t0": world.ignite_at(pos) + 16.0, "def": world.ignite_at(pos) + 16.0, "last": -99.0}
	return n
func relics_tick() -> void:
	for k in relics:
		var e = relics[k]
		var v = -99.0 if world.fire < 0 else world.fire - e.t0
		if v == e.last:
			continue
		if e.last < 0.3 and v >= 0.3 and e.last > -5.0 and S != "extras":
			audio.sfx("clunk", 0.8)
		e.last = v
		for m in e.mats:
			m.set_shader_parameter("t", maxf(v, -89.0) if world.fire >= 0 else -99.0)
## menu: Hollow Hare stojí v zákulisí a dívá se na hráče, občas zhasne a je blíž
var menu_l: SpotLight3D
var menu_dark := 0.0
var menu_near := false
var menu_cd := 7.0
func menu_scene(dt: float) -> void:
	if menu_l == null:
		menu_l = SpotLight3D.new()
		menu_l.light_color = Color("#b8ffb0")
		menu_l.spot_range = 9
		menu_l.spot_angle = 34
		add_child(menu_l)
		menu_l.look_at_from_position(Vector3(1.6, 2.9, -16.2), Vector3(0.0, 1.2, -18.9))
	menu_cd -= dt
	menu_dark = maxf(0, menu_dark - dt)
	if menu_cd <= 0:
		menu_dark = 0.5
		menu_near = not menu_near
		menu_cd = 2.6 if menu_near else randf_range(8, 15)
		audio.sfx("servo", 0.25)
	menu_l.light_energy = 0.0 if menu_dark > 0 or randf() < 0.015 else 7.0 + sin(t_now * 9) * 0.4
	hare.visible = true
	hare.position = Vector3(0.45, 0, -17.6) if menu_near else Vector3(0.5, 0, -18.9)
	cam.position = Vector3(-0.75 + sin(t_now * 0.2) * 0.06, 1.55, -15.2)
	var fwd := Vector3(-0.35, 1.25, -18.9)
	cam.look_at(fwd)
	hare.rotation = Vector3(0, atan2(cam.position.x - hare.position.x, cam.position.z - hare.position.z), 0)
	_hare_pose(dt, false)
	hare_parts.head.rotation = hare_base.head + Vector3(0.12 if menu_near else 0.0, sin(t_now * 0.3) * 0.05, 0.22 * sin(t_now * 0.23) + (randf_range(-0.2, 0.2) if fmod(t_now, 5.0) < 0.1 else 0.0))
	hare_parts.jaw.rotation = hare_base.jaw + Vector3(0.35 if menu_near else 0.05, 0, 0)
func render(dt: float) -> void:
	if menu_l:
		menu_l.visible = S in ["menu", "settings", "devmenu", "custom"]
	relics_tick()
	world.tick(dt)
	if not (S == "play" and G and G.roam):
		sys.oc_hide()
	var pm: ShaderMaterial = post.material
	pm.set_shader_parameter("uT", t_now)
	var sway = 0.0
	var dbl = 0.0
	var tint = 0.0
	var vig = 0.75
	var glitch = 0.0
	feed_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pm.set_shader_parameter("uWarp", 0.0)
	pm.set_shader_parameter("uBeat", 0.0)
	if S != "play" and cam.has_meta("sf"):
		cam.remove_meta("sf")
		cam.fov = 72
	match S:
		"menu", "loading", "settings", "devmenu", "custom":
			menu_scene(dt)
			glitch = 0.08 if randf() < 0.03 else 0.0
			vig = 0.9
		"tour", "arrive":
			hare.visible = true
			hare.position = NODES.BACK
			hare.rotation = Vector3.ZERO
			_hare_pose(dt, false)
		"intro", "win", "fired", "dead":
			cam.position = EYE
			cam.rotation = Vector3.ZERO
		"end7":
			vig = 0.9
		"play" when G.roam:
			sys.roam_cam(dt)
			var s2: float = G.nausea
			_sick(s2, pm)
			sway = pow(s2, 1.8) * 0.014 * sick_k()
			dbl = maxf(0, s2 - 0.4) * 0.035 * sick_k()
			tint = maxf(0, s2 - 0.55) * 0.9
			vig = 0.85 + s2 * 0.5
			glitch = G.hall * 0.6
			if G.shake > 0:
				cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * G.shake * 0.15
		"play":
			sys.flash.light_energy = 0.0
			sys.oc_hide()
			var s: float = G.nausea
			cam.position = EYE + Vector3(sin(t_now * 0.9) * 0.03 * s, sin(t_now * 1.3) * 0.02 * s, 0)
			cam.rotation = Vector3(-0.08 * G.monA + sin(t_now * 0.6) * 0.03 * s * s, G.look * (1 - G.monA), sin(t_now * 0.7) * 0.09 * pow(s, 1.5))
			if G.monA > 0:
				cam.position = cam.position.lerp(Vector3(0, 1.19, 7.7), ease_io(G.monA))
			_sick(s, pm)
			sway = pow(s, 1.8) * 0.014 * sick_k()
			dbl = maxf(0, s - 0.4) * 0.035 * sick_k()
			tint = maxf(0, s - 0.55) * 0.9
			vig = 0.75 + s * 0.5
			glitch = G.hall * 0.6 + (0.3 if G.staticT > 0 else 0.0)
			desk_lamp.light_energy = 1.1 * (0.85 + 0.15 * sin(t_now * 23)) if randf() > 0.01 else 0.2
			screen_mat.emission_energy_multiplier = 0.9
			if G.mon and G.app == "cam":
				var c = MAP.cams[G.cam]
				var cp = Vector3(c.pos[0], c.pos[1], c.pos[2])
				var lk = Vector3(c.look[0], c.look[1], c.look[2])
				feed_cam.global_position = cp + (lk - cp).normalized() * 0.3
				feed_cam.look_at(lk)
				feed_cam.rotate_y(sin(t_now * 0.25) * 0.12)
				hal.cam_pose(feed_cam)
				feed_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			red_light.light_energy = 0.0
			if G.shake > 0:
				cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * G.shake * 0.12
			if G.blackout:
				screen_mat.emission_energy_multiplier = 0.0
		"scare":
			_render_scare(dt)
			_cam_light(2.6, "#d8ffc0", 0.25 if scene_t < 0.9 else -0.25, 0.35 if scene_t < 0.9 else -0.05)
			glitch = 0.4 if scene_t < 0.7 else 0.0
			tint = 0.0
			vig = 1.0 + minf(scene_t / 5, 0.8)
		"collapse":
			var k = clampf(scene_t / 2.4, 0, 1)
			var e = ease_io(k)
			cam.position = EYE.lerp(Vector3(0.5, 0.25, 9.0), e)
			cam.rotation = Vector3(-0.08 - e * 0.25 + sin(t_now * 2) * 0.05, 0.3 * e, e * 1.35 + sin(t_now * 0.8) * 0.1)
			sway = 0.02 * (1 - k * 0.5)
			dbl = 0.03
			tint = 0.8
			vig = 1.2 + k
	if S == "memory":
		_cam_light(5.0, "#e8e0ff", 1.6, 0.5)
		env.ambient_light_energy = 1.5
	elif tour_l and tour_l.visible and not S in ["tour", "scare"]:
		tour_l.visible = false
		_ex_lights(false)
		env.ambient_light_energy = 0.35
	pm.set_shader_parameter("uVig", vig)
	pm.set_shader_parameter("uGlitch", glitch)
	pm.set_shader_parameter("uSway", sway)
	pm.set_shader_parameter("uDouble", dbl)
	pm.set_shader_parameter("uSick", tint)
	pm.set_shader_parameter("uGrain", 0.05)

## nevolnost: dýchající zorné pole, vír, náklony a tep v očích (sílu jde snížit v nastavení)
func sick_k() -> float:
	return st_get("sick", 1.0)
func _sick(s: float, pm: ShaderMaterial) -> void:
	var k := sick_k()
	pm.set_shader_parameter("uWarp", maxf(0.0, s - 0.3) * 0.55 * k)
	var b := fmod(t_now, lerpf(1.1, 0.5, s)) / lerpf(1.1, 0.5, s)
	pm.set_shader_parameter("uBeat", maxf(0.0, s - 0.5) * exp(-b * 5.0) * 1.4)
	cam.fov = 72.0 + (sin(t_now * 0.83) * 5.0 + sin(t_now * 1.9) * 2.0) * s * s * k
	cam.set_meta("sf", 1)

## zajíc vyrazí, srazí hlídače na zem a mlátí ho (v kanceláři i při chůzi po budově)
var SO := Vector3.ZERO
var SF := Vector3.FORWARD
func _scare_setup() -> void:
	if G.roam:
		SO = Vector3(G.rp.x, 1.6, G.rp.z)
		var d = hare.position - SO
		d.y = 0
		SF = d.normalized() if d.length() > 0.1 else Vector3(-sin(G.rp.yaw), 0, -cos(G.rp.yaw))
	else:
		SO = EYE
		SF = (Vector3(-1, 0, -0.2) if G.hare.node != "VENTDOOR" else Vector3(1, 0, -0.3)).normalized()
func _render_scare(dt: float) -> void:
	var t = scene_t
	if t < dt * 1.5:
		_scare_setup()
	var side = Vector3(SF.z, 0, -SF.x)
	var ground = Vector3(SO.x, 0, SO.z)
	var floor_p = ground - SF * 0.8 + Vector3(0, 0.22, 0)
	hare.visible = true
	hare.rotation.x = 0
	if t < 0.55:
		var k = ease_io(t / 0.55)
		hare.position = (ground + SF * 2.6).lerp(ground + SF * 1.05, k)
		hare.look_at(ground, Vector3.UP, true)
		cam.position = SO
		cam.look_at(hare.position + Vector3(0, 1.9, 0))
		hare_parts.jaw.rotation = hare_base.jaw + Vector3(0.6, 0, 0)
		hare_parts.arm_L.rotation = hare_base.arm_L + Vector3(-1.8, 0, 0)
		hare_parts.arm_R.rotation = hare_base.arm_R + Vector3(-1.8, 0, 0)
	elif t < 1.4:
		var k = ease_io((t - 0.55) / 0.85)
		cam.position = SO.lerp(floor_p, k) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06 * (1 - k)
		hare.position = (ground + SF * 1.05).lerp(ground + SF * 0.45, k)
		hare.look_at(Vector3(cam.position.x, 0, cam.position.z), Vector3.UP, true)
		cam.look_at(hare.position + Vector3(0, 1.8, 0))
		cam.rotate_object_local(Vector3.FORWARD, k * 0.5)
		if t - dt < 1.2 and t >= 1.2:
			audio.sfx("hurt", 1.0)
			audio.sfx("clunk", 1.0)
	else:
		var bt = t - 1.4
		var cyc = fmod(bt, 0.55) / 0.55
		var n = int(bt / 0.55)
		hare.position = ground + SF * 0.45
		hare.look_at(Vector3(floor_p.x, 0, floor_p.z), Vector3.UP, true)
		hare_parts.chest.rotation = hare_base.chest + Vector3(0.55, 0, 0)
		hare_parts.head.rotation = hare_base.head + Vector3(0.5, randf_range(-0.1, 0.1), 0)
		var hit_arm = "arm_R" if n % 2 == 0 else "arm_L"
		var other = "arm_L" if hit_arm == "arm_R" else "arm_R"
		var a = -2.8 + ease_io(clampf(cyc / 0.35, 0, 1)) * 2.4
		hare_parts[hit_arm].rotation = hare_base[hit_arm] + Vector3(a, 0, 0)
		hare_parts[other].rotation = hare_base[other] + Vector3(-2.6, 0, 0)
		hare_parts.jaw.rotation = hare_base.jaw + Vector3(0.4 + sin(t_now * 20) * 0.1, 0, 0)
		var shake = maxf(0, 0.3 - absf(cyc - 0.35)) * 0.6
		cam.position = floor_p + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.4
		cam.look_at(hare.position + Vector3(0, 1.75, 0))
		cam.rotate_object_local(Vector3.FORWARD, 0.5 + randf_range(-1, 1) * shake)
		if bt < 4.4 and fmod(bt - dt, 0.55) / 0.55 < 0.35 and cyc >= 0.35:
			G.hits += 1
			G.hurtT = 0.25
			audio.sfx("hurt", 0.9)
			audio.sfx("clunk", 1.0, randf_range(-0.3, 0.3))
		red_light.light_energy = 2.5 * maxf(0, G.hurtT) * 4
		red_light.position = cam.position + Vector3(0, 0.5, 0)
	G.hurtT = maxf(0, G.hurtT - dt)
	cam.fov = 80
	if t > 6.6:
		cam.fov = 72
		S = "dead"
		scene_t = 0.0
		hare.visible = false

var hare_shell: Node3D
var burner
## ohořelá verze Hollow Hare (uhel, popraskaná látka, zhaslé oči)
var _burn_last := -1.0
func hare_burnt(on: bool, k := 1.0) -> void:
	var v = k if on else 0.0
	if v != _burn_last:
		_burn_last = v
		burner.set_k(v)
	burner.sync()

## 7. noc – konec: Voxie poděkuje a rozpadne se, Hollow Hare shoří, budova se hroutí
func restore_voxie() -> void:
	for k in relics:
		relics[k].t0 = relics[k].def
	for n in [soul_v, soul_e, holo_s]:
		if n:
			n.scale = Vector3.ONE
			n.show_a(0.0)
	if sky:
		sky.visible = false
	env.fog_density = 0.035
	env.fog_light_color = Color("#0a080c")
	env.background_color = Color("#020102")
	env.ambient_light_color = Color("#4a4458")
	env.ambient_light_energy = 0.35
	if sys.vox_node:
		sys.vox_node.rotation = sys.vox_base
var soul_v
var soul_e
var holo_s
var sky: Node3D
const E7 := [11.0, 20.0, 32.0, 41.0]     # konce scén: Voxie, zajíc, hlavy, nebe
func _build_souls() -> void:
	var D = preload("res://scripts/duse.gd")
	soul_v = D.new()
	add_child(soul_v)
	soul_v.ghost("res://models/duch_vojtecha.glb", Color(0.55, 0.8, 1.0))
	soul_e = D.new()
	add_child(soul_e)
	soul_e.ghost("res://models/duch_emy.glb", Color(1.0, 0.72, 0.9))
	holo_s = D.new()
	add_child(holo_s)
	holo_s.hologram("res://models/squirm_hologram.res")
	# hvězdná obloha s měsícem
	sky = Node3D.new()
	add_child(sky)
	var q = QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var sm = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.disable_fog = true
	sm.vertex_color_use_as_albedo = true
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	q.material = sm
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = 420
	var rg = RandomNumberGenerator.new()
	rg.seed = 7
	for i in 420:
		var d = Vector3(rg.randf_range(-1, 1), rg.randf_range(0.05, 1), rg.randf_range(-1, 0.4)).normalized()
		var z = rg.randf_range(0.3, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * z), d * 120.0))
		mm.set_instance_color(i, Color(0.75, 0.82, 1.0) * rg.randf_range(0.3, 1.0))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	sky.add_child(mi)
	var mo = MeshInstance3D.new()
	var sp = SphereMesh.new()
	sp.radius = 5
	sp.height = 10
	mo.mesh = sp
	var mmat = StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.disable_fog = true
	mmat.albedo_color = Color("#dfe6ff")
	mo.material_override = mmat
	mo.position = Vector3(30, 62, -90)
	sky.add_child(mo)
	sky.visible = false
func start_end7() -> void:
	if end_out:
		end_out.finish()
	S = "end7"
	scene_t = 0.0
	Q.clear()
	line = null
	G.mon = false
	G.roam = false
	for c in sys.fire_root.get_children():
		c.queue_free()
	sys.fire_lights = []
	world.start_fire(26.0)
	sys.hare_fire.emitting = true
	world._fm.set_shader_parameter("clear", Vector4(0, 0, 999, 0))
	hare.visible = true
	hare.rotation = Vector3(0, 0.1, 0)
	hare.position = Vector3(0.5, 0, -2.4)
	hare_burnt(false)
	if soul_v == null:
		_build_souls()
	restore_voxie()
	relics.znicen_voxie.t0 = 26.0 + 4.8
	G.task.kind = ""
func end7_tick(dt: float) -> void:
	var t = scene_t
	tick_lines(dt)
	for l in sys.fire_lights:
		l.light_energy = 2.6 + sin(t_now * 17 + l.position.x) * 0.7 + randf() * 0.6
	var vn: Node3D = sys.vox_node
	if t < E7[0]:
		# Burnt Voxie: duše pana Vojtěcha děkuje a oblek se rozpadá
		cam.position = Vector3(1.6, 1.55, 1.3) + Vector3(sin(t * 0.3) * 0.1, 0, 0)
		cam.look_at(Vector3(-1.95, 1.3, 0.4))
		hare.visible = false
		if t > 0.8 and t - dt <= 0.8:
			say("V", "Děkuji, žes mě nenechal jako duši v tomhle obleku.")
		if vn and t < 4.4:
			vn.rotation = sys.vox_base + Vector3(sin(t * 13) * 0.02, sin(t * 7) * 0.05, 0)
		if t > 4.8 and t - dt <= 4.8:
			audio.sfx("servo", 0.8)
		if t > 6.4 and t - dt <= 6.4:
			audio.sfx("clunk", 1.0)
			G.shake = 0.6
		# z popela vstane duše pana Vojtěcha
		var g = clampf((t - 6.6) / 1.4, 0, 1)
		soul_v.position = Vector3(-1.75, 0.2 + ease_io(clampf((t - 6.6) / 4.4, 0, 1)) * 1.1, 0.4)
		soul_v.rotation = Vector3(-0.1 * g, PI / 2 - 0.25 + sin(t * 0.9) * 0.12, sin(t * 1.3) * 0.04)
		soul_v.show_a(g)
		if t > 7.4 and t - dt <= 7.4:
			audio.sfx("whisper", 0.4)
			say("V", "I am free.")
	elif t < E7[1]:
		# Hollow Hare hoří, potácí se, padá a umírá
		var ht = t - E7[0]
		soul_v.show_a(0.0)
		hare.visible = true
		cam.position = Vector3(0.9, 1.4, 1.2).lerp(Vector3(-0.3, 1.1, 0.2), clampf(ht / 8.0, 0, 1))
		cam.look_at(Vector3(0.4, 1.35 - clampf((ht - 5.5) / 1.5, 0, 1) * 0.4, -2.4))
		var ag = smoothstep(0.2, 1.0, ht) * (1.0 - smoothstep(5.4, 6.4, ht))
		var kn = pow(smoothstep(5.8, 6.7, ht), 2.0)
		var s1 = sin(ht * 9.0)
		var s2 = sin(ht * 11.7 + 1.0)
		var s3 = sin(ht * 6.1)
		hare.position = Vector3(0.5 + ag * 0.1 * s3, -0.4 * kn, -2.4)
		hare.rotation = Vector3(0, 0.1 + ag * 0.28 * sin(ht * 2.7), ag * 0.05 * s2)
		var ps = {
			"chest": Vector3(-0.1 * ag + 0.16 * ag * s1 + 0.42 * kn, ag * 0.25 * s3, 0.1 * ag * s2), "head": Vector3(-0.38 * ag + 0.14 * ag * s2 + 0.5 * kn, 0.22 * ag * s3, 0.12 * ag * s1 - 0.12 * kn),
			"jaw": Vector3(0.42 * ag + 0.08 * ag * s2 + 0.3 * kn, 0, 0), "arm_L": Vector3(-1.7 * ag + 0.5 * ag * s1 - 0.25 * kn, 0, -0.5 * ag + 0.25 * ag * s2), "arm_R": Vector3(-1.5 * ag + 0.5 * ag * s2 - 0.15 * kn, 0, 0.5 * ag - 0.25 * ag * s1),
			"forearm_L": Vector3(-ag + 0.4 * ag * s2 - 0.2 * kn, 0, 0), "forearm_R": Vector3(-1.2 * ag + 0.4 * ag * s1, 0, 0), "leg_L": Vector3(-0.22 * ag * s3 - 0.12 * kn, 0, 0), "leg_R": Vector3(0.22 * ag * s3, 0, 0),
			"shin_L": Vector3(0.28 * ag * maxf(0, s3) + 1.62 * kn, 0, 0), "shin_R": Vector3(0.28 * ag * maxf(0, -s3) + 1.45 * kn, 0, 0)}
		for nm in ps:
			hare_parts[nm].rotation = hare_base[nm] + ps[nm]
		hare_burnt(true, clampf((ht - 0.4) / 5.6, 0.001, 1))
		if ht > 0.6 and ht - dt <= 0.6:
			say("H", "Hoří to! Ne! Ne!")
		if fmod(ht, 0.9) < dt and ht < 5.5:
			audio.sfx("hurt", 0.5)
		if ht - dt < 6.6 and ht >= 6.6:
			audio.sfx("clunk", 1.0)
			audio.sfx("powerdown", 0.7)
			G.shake = 0.6
		if ht > 7.5:
			sys.hare_fire.emitting = false
	elif t < E7[2]:
		_render_end7_heads(t - E7[1], dt)
	elif t < E7[3]:
		_render_end7_sky(t - E7[2], dt)
	else:
		if t - dt <= E7[3]:
			for c in sys.fire_root.get_children():
				c.queue_free()
			sys.fire_lights = []
			hare.visible = false
			restore_voxie()
			relics.znicen_voxie.t0 = -50.0
			relics.CocoaHead.t0 = -50.0
			relics.SquirmHead.t0 = -50.0
		_render_end7_out(t - E7[3], dt)
	if G.shake > 0:
		G.shake = maxf(0, G.shake - dt)
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * G.shake * 0.1
## vitríny: hlavy Cocoy a Squirma se rozpadnou, z Cocoy vyletí Ema, Squirm se ukáže jako hologram a zhasne
func _render_end7_heads(t: float, dt: float) -> void:
	if t - dt <= 0.0:
		hare.visible = false
		sys.hare_fire.emitting = false
		world.start_fire(62.0)
		relics.CocoaHead.t0 = 64.6
		relics.SquirmHead.t0 = 65.8
	var u = ease_io(clampf(t / 6.0, 0, 1))
	world._fm.set_shader_parameter("clear", Vector4(8.35, 0, 4.2, 2.3))
	cam.position = Vector3(8.35, 1.5, 5.3).lerp(Vector3(8.35, 1.45, 5.75), u)
	cam.look_at(Vector3(8.35, lerpf(1.25, 1.5, u), 2.6))
	for x in [3.6, 4.6]:
		if t > x and t - dt <= x:
			G.shake = 0.4
	# Ema
	var g = clampf((t - 4.4) / 1.5, 0, 1) * (1.0 - clampf((t - 10.6) / 1.2, 0, 1))
	var up = clampf((t - 8.6) / 3.0, 0, 1)
	soul_e.position = Vector3(7.5 + sin(t * 0.8) * 0.06, 0.75 + clampf((t - 4.4) / 4.0, 0, 1) * 0.3 + up * up * 2.6, 2.85)
	soul_e.rotation = Vector3(-0.25 * up, 0.28 + sin(t * 1.1) * 0.15, sin(t * 1.4) * 0.05)
	soul_e.show_a(g)
	if t > 5.6 and t - dt <= 5.6:
		audio.sfx("whisper", 0.45, -0.3)
		say("E", "It is over. We can go home now.")
	# Squirmův hologram: naskočí, poruší se a zhasne jako stará televize
	var on = t > 6.0
	var gl = 1.0 - clampf((t - 6.0) / 0.8, 0, 1) + clampf((t - 8.6) / 0.9, 0, 1)
	var off = clampf((t - 9.6) / 0.7, 0, 1)
	holo_s.position = Vector3(9.2, 0.92, 2.7)
	holo_s.rotation.y = -0.3 + sin(t * 0.7) * 0.1
	holo_s.holo(gl, off)
	var a = 0.0
	if on and off < 1.0:
		a = 1.0 if t > 6.7 or fmod(t * 9.0, 1.0) < 0.55 else 0.15
	holo_s.show_a(a)
	if on and t - dt <= 6.0:
		audio.sfx("servo", 0.5, 0.3)
	if t > 9.6 and t - dt <= 9.6:
		audio.sfx("powerdown", 0.8, 0.3)
## duše Emy a Vojtěcha odlétají nad hořící střechou do nebe
func _render_end7_sky(t: float, dt: float) -> void:
	if t - dt <= 0.0:
		world.start_fire(70.0)
		world._fm.set_shader_parameter("clear", Vector4(0, 0, 999, 0))
		sky.visible = true
		env.fog_density = 0.002
		holo_s.show_a(0.0)
	var u = clampf(t / 9.0, 0, 1)
	var h = 4.2 + 15.0 * u * u + 3.0 * u
	cam.fov = 66
	cam.position = Vector3(0, 7.5 + 5.0 * u, 23.0)
	cam.look_at(Vector3(0, lerpf(4.0, h, 0.8), -2.0))
	env.background_color = Color("#0a0c22")
	env.fog_light_color = Color("#0a0c22")
	env.ambient_light_color = Color("#6a6a9a")
	env.ambient_light_energy = 0.7
	var a = clampf(t / 1.2, 0, 1) * (1.0 - clampf((t - 7.6) / 1.2, 0, 1))
	var w = t * 0.9
	var r = 1.5 - 0.7 * u
	soul_v.position = Vector3(cos(w) * r, h - 0.7, 2.0 + sin(w) * r)
	soul_e.position = Vector3(-cos(w) * r, h - 0.2, 2.0 - sin(w) * r)
	soul_v.scale = Vector3.ONE * 2.2
	soul_e.scale = Vector3.ONE * 2.2
	soul_v.rotation = Vector3(-0.35, 0.25 * cos(w), 0.12 * sin(w))
	soul_e.rotation = Vector3(-0.35, -0.25 * cos(w), -0.12 * sin(w))
	soul_v.show_a(a)
	soul_e.show_a(a)
	if t > 0.4 and t - dt <= 0.4:
		audio.sfx("whisper", 0.35)
var end_out: Node3D
## venku po požáru: budova se zřítí a pan Kroupa najde v Hollow Harovi kosti (scripts/zaver.gd)
func _render_end7_out(t: float, dt: float) -> void:
	if end_out == null:
		end_out = preload("res://scripts/zaver.gd").new()
		end_out.game = self
		add_child(end_out)
	if t - dt <= 0.0 or not end_out.visible or end_out.cut < 0:
		end_out.begin()
	if t > end_out.END - 1.0 and (line != null or Q.size()):
		scene_t = minf(scene_t, E7[3] + end_out.END - 1.0)      # počkej, až pan Kroupa domluví
		t = end_out.END - 1.0
	end_out.tick(minf(t, end_out.END), dt)

func _water() -> CPUParticles3D:
	var w = CPUParticles3D.new()
	w.amount = 90
	w.lifetime = 1.2
	w.direction = Vector3(0, 0.35, -1)
	w.spread = 5
	w.initial_velocity_min = 10
	w.initial_velocity_max = 12
	w.gravity = Vector3(0, -6, 0)
	w.scale_amount_min = 0.1
	w.scale_amount_max = 0.18
	var q = QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	var wm = StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color = Color(0.7, 0.85, 1.0, 0.5)
	q.material = wm
	w.mesh = q
	return w

# ---------------------------------------------------------------- VHS kazety (Extras)
var tape = null
func play_tape(k: String) -> void:
	audio.stop_menu_song()
	if ex_node:
		ex_node.queue_free()
		ex_node = null
		ex_key = ""
	if ex_light:
		ex_light.visible = false
	_ex_lights(false)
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
