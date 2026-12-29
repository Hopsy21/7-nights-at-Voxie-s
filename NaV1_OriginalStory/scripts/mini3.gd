extends Node3D
## Animace THE LAST CAKE: stará kazeta s Voxieho písničkou, do které problikávají jiné záběry.
## Děj je seznam kroků (mini3_story.gd): [druh, parametry…], viz _begin() a _run().

const Story := preload("res://scripts/mini3_story.gd")
const Tapes := preload("res://scripts/mini3_tapes.gd")
const Sets := preload("res://scripts/mini3_sets.gd")
const BASE := Vector3(0, 0, 300)
const WHO := {"L": ["Ela", "#ffb0b0"], "O": ["Tomas", "#ffb060"], "K": ["Ben", "#a0e0a0"], "N": ["", "#e8d8ff"], "E": ["Ema", "#ffa0d0"], "F": ["Dad", "#9fd0ff"], "B": ["Hollow Bunny", "#ffe46b"], "V": ["Voxie", "#e8b070"], "D": ["D.", "#c8c8d0"], "C": ["Cocoa", "#e8b898"], "S": ["Squirm", "#58e8c0"], "P": ["You", "#ffffff"], "A": ["Anicka", "#a8c8ff"], "T": ["Captain Ticket", "#7fb8ff"], "M": ["Mr. Vojtech", "#9fd0ff"], "CE": ["Cocoa", "#e8b898"]}
const KIND := {"ema": ["mh_ema", 0.68, 1.26], "anicka": ["mh_anicka", 0.66, 1.26], "fan": ["mh_fan", 0.70, 1.24], "kid": ["mh_kid", 0.67, 1.26], "father": ["mh_father", 1.0, 1.0], "d": ["mh_d", 1.0, 1.0], "hollow": ["mh_hollow", 1.0, 1.0]}
const SPEED := {"ema": 0.95, "anicka": 0.95, "fan": 0.98, "kid": 0.95, "father": 1.12, "guard": 1.18, "d": 1.1, "hollow": 1.0, "cocoa": 1.05, "voxie": 1.0}
const SWING := 0.50          # výkyv nohy (rad)

var game
var hud
var n := 0
var prog: Array = []
var ip := -1
var cur: Array = ["wait", 0.0]
var st := 0.0
var t := 0.0
var A := {}                  # postavy
var me = null
var cam: Camera3D
var env: Environment
var sets
var len_ := 16.0
var x0 := 0.6
var light := 1.0             # síla světel v sále
var light_to := 1.0
var light_v := 1.0
var fade := 1.0
var fade_to := 0.0
var fade_v := 1.2
var shake := 0.0
var lids = null              # 0 zavřené oči … 1 otevřené
var stay := 0.0
var cam_o := {}              # přepis kamery
var cs := {}                 # vyhlazený stav kamery
var pitch_to := 1.0
var tick_cbs: Array = []
var over = null              # vlastní kreslení (Callable(hud))
var V := {}                  # proměnné příběhu
var sub := {}
var torch: SpotLight3D
var key_l: SpotLight3D
var _vis: Array = []
var _rigs: Array = []
var done := false
var song: AudioStreamPlayer
var sg := ""                 # hraje: jméno části písničky
var sg_t := 0.0
var gl := 0.0                # výpadek obrazu
var tc := 0.0                # počítadlo pásku
var osd := ""
const BEAT := 60.0 / 132.0
const BPM := {"tape_voxie": 138.0, "tape_cocoa": 108.0, "tape_squirm": 152.0, "tape_hollow": 96.0, "tape_staff": 104.0}
var osd_date := "JUN 14 1997"
var card := {}               # grafika přes celý obraz (viz _card)
var card_t := 0.0
var cut_t := 0.0
var unc: ColorRect           # shader uncanny částí
var u := {"amt": 0.0, "pull": 0.0, "inv": 0.0}
var u_to := {}
## text písničky: [začátek v dobách, [slovo, slabik]…]
const LYR := {
	"last_cake_1": [4, "Hey,1 hey,1 children,2 gather2 round1", "Hear1 that1 silly2 Voxie2 sound1", "Clap1 your1 hands1 and1 stomp1 your1 feet1", "Take1 your1 place1 and1 take1 a1 seat1"],
	"last_cake_2": [4, "Who1 wants1 cake?1 I've1 got1 a1 slice1", "Pink1 and1 sweet1 and1 oh1 so1 nice1", "One1 for1 you1 and1 one1 for1 me1", "Blow1 the1 candles,2 one,1 two,1 three1"],
	"last_cake_3": [0, "Everybody4 sing1 a-1 long1", "Voxie2 knows1 your1 favorite2 song1", "Never2 leave1 and1 never2 grow1", "Stay1 with1 us1 and1 watch1 the1 show1"],
	"tape_voxie": [16, "Big1 brown1 bear1 with1 bow1 tie1 on1", "Dancing2 here1 from1 dusk1 till1 dawn1", "Shake1 my1 hand1 and1 hold1 it1 tight1", "Everybody's4 safe1 tonight2", "", "", "Voxie,2 Voxie,2 that's1 my1 name1", "Every2 show1 is1 just1 the1 same1", "Underneath3 the1 fur1 and1 glue1", "Someone's2 looking2 back1 at1 you1"],
	"tape_cocoa": [16, "Cocoa2 bakes1 a1 pizza2 pie1", "Cheese1 and1 stars1 up1 in1 the1 sky1", "If1 you're1 hungry,2 if1 you're1 sad1", "Take1 a1 slice1 and1 you'll1 be1 glad1", "", "", "Hee1 hee,1 Cocoa,2 sing1 with1 me1", "One1 and1 two1 and1 now1 we're1 three1", "Someone2 small1 is1 in1 my1 head1", "She1 would1 like1 to1 go1 to1 bed1"],
	"tape_squirm": [16, "Plug1 me1 in1 and1 turn1 me1 loud1", "Front1 row,1 front1 row,1 what1 a1 crowd1", "Got1 no1 springs1 and1 got1 no1 strings1", "Just1 a1 chip1 that1 wants1 to1 sing1", "", "", "Number2 one1 fan,1 number2 one1", "Stay1 until2 the1 show1 is1 done1", "If1 you1 leave,1 I'll1 play1 alone1", "Till1 the1 day1 that1 you1 come1 home1"],
	"tape_hollow": [16, "Hop1 hop,1 children,2 follow2 me1", "Down1 where1 nobody3 can1 see1", "Yellow2 ears1 and1 button2 eyes1", "Every2 game1 has1 got1 a1 prize1", "", "", "Who's1 the1 man1 inside2 the1 suit?1", "Hollow2 Bunny,2 ain't1 he1 cute1", "Count1 to1 ten1 and1 close1 the1 door1", "No1 one's1 looking2 anymore3"]}
var skipped := false

func start(g, h, num: int) -> void:
	game = g
	hud = h
	n = num
	game.add_child(self)
	position = BASE
	# ostatní scéna se po dobu minihry vůbec nekreslí
	for c in game.get_children():
		if c is Node3D and c != self:
			_vis.append([c, c.visible])
			c.visible = false
	for r in [game.VOX.root, game.COC.root, game.SQ.root]:
		if r:
			_rigs.append([r, r.transform])
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07040c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8a7ab8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam = Camera3D.new()
	cam.fov = 36
	cam.near = 0.1
	cam.far = 60
	cam.environment = env
	add_child(cam)
	key_l = SpotLight3D.new()
	key_l.light_color = Color("#fff0dc")
	key_l.spot_range = 11.0
	key_l.spot_angle = 36
	key_l.spot_angle_attenuation = 0.7
	key_l.shadow_enabled = true
	key_l.shadow_bias = 0.04
	key_l.set_meta("e", 2.6)
	add_child(key_l)
	song = AudioStreamPlayer.new()
	song.bus = game.audio._bus_for(0.0, false)
	add_child(song)
	var ul := CanvasLayer.new()
	ul.layer = 0
	add_child(ul)
	unc = ColorRect.new()
	unc.set_anchors_preset(Control.PRESET_FULL_RECT)
	unc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unc.material = ShaderMaterial.new()
	unc.material.shader = preload("res://scripts/uncanny.gdshader")
	unc.visible = false
	ul.add_child(unc)
	sets = Sets.new()
	sets.m = self
	add_child(sets)
	prog = Tapes.build(self, num) if num >= 10 else Story.build(self, num)
	_next()
	tick(0.0)
	cam.current = true

func stop() -> void:
	for id in A:
		_free_actor(A[id])
	A.clear()
	for q in _rigs:
		q[0].transform = q[1]
	for q in _vis:
		if is_instance_valid(q[0]):
			q[0].visible = q[1]
	game.audio.chip.pitch_scale = 1.0
	game.audio.stop_chip()
	game.audio.stop_ambient()
	game.cocoa_set_eyes(false)
	queue_free()

# ================================================================== postavy
func actor(id: String, kind: String, x: float, z := 0.0, dir := 1) -> Dictionary:
	if A.has(id):
		_free_actor(A[id])
	var a := {"id": id, "kind": kind, "x": x, "z": z, "y": 0.0, "dir": dir, "yaw": null, "cy": PI / 2 * dir, "ph": 0.0, "w": 0.0, "talk": 0.0, "pose": "", "pk": 0.0, "mv": 0.0, "to": null, "v": 1.0, "type": "p", "blink": randf_range(1, 4), "look": 0.0, "shown": true, "rig": null}
	match kind:
		"cocoa", "voxie":
			a.type = "rig"
			a.rig = game.COC if kind == "cocoa" else game.VOX
			a.n = a.rig.root
			a.leg = 0.80
			if kind == "voxie" and a.rig.anims:
				a.rig.anims.stop()
		"squirm":
			a.type = "sq"
			a.n = game.SQ.root
			a.leg = 0.6
		_:
			var K: Array = KIND[kind]
			var root := Node3D.new()
			add_child(root)
			var g: Node3D = load("res://models/mini/%s.glb" % K[0]).instantiate()
			g.scale = Vector3.ONE * K[1]
			root.add_child(g)
			Look.apply(g, Color(1.0, 0.45, 0.75), Color(0.45, 0.55, 1.0))
			a.n = root
			a.sc = K[1]
			var P := {}
			for q in ["hips", "chest", "head", "mouth", "jaw", "arm_L", "arm_R", "forearm_L", "forearm_R", "leg_L", "leg_R", "shin_L", "shin_R", "lid_L", "lid_R", "ear_L", "ear_R"]:
				var nd = g.find_child(q, true, false)
				if nd:
					P[q] = nd
			a.P = P
			a.R = {}
			for q in P:
				a.R[q] = P[q].transform
			if P.has("head"):
				P.head.scale = Vector3.ONE * K[2]
				a.hs = K[2]
			for q in ["lid_L", "lid_R"]:
				if P.has(q):
					P[q].visible = false
			a.leg = 0.87 * K[1]
	a.n.visible = true
	A[id] = a
	_place(a, 0.0)
	return a

func _free_actor(a: Dictionary) -> void:
	for p in a.get("props", []):
		if is_instance_valid(p):
			p.queue_free()
	if a.type == "p":
		a.n.queue_free()
	else:
		a.n.visible = false
		overlay(a, null)

func remove(id: String) -> void:
	if A.has(id):
		_free_actor(A[id])
		if me == A[id]:
			me = null
		A.erase(id)

func overlay(a: Dictionary, mat) -> void:
	for mi in a.n.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = mat

## uzel ruky (pravá = -x v souřadnicích modelu 'R')
func hand(a: Dictionary, side := "R") -> Node3D:
	if a.type == "p":
		return a.P["forearm_" + side]
	var key := "hand" + side
	if not a.has(key):
		var j = a.rig.joints.get("arm" + side + "3") if a.type == "rig" else {"sk": game.SQ.sk, "i": game.SQ.b[side + "_elbow"]}
		if j.has("n"):
			a[key] = j.n
		else:
			var ba := BoneAttachment3D.new()
			j.sk.add_child(ba)
			ba.bone_idx = j.i
			a[key] = ba
			a.props = a.get("props", []) + [ba]
	return a[key]

func _place(a: Dictionary, dt: float) -> void:
	var yw: float = a.yaw if a.yaw != null else PI / 2 * a.dir
	a.cy = lerp_angle(a.cy, yw, 1.0 - exp(-dt * 7.0)) if dt > 0 else yw
	var p := Vector3(a.x, a.y, a.z)
	if a.type == "p":
		a.n.position = p
	else:
		a.n.global_position = BASE + p
	a.n.rotation = Vector3(0, a.cy, 0)

func _animate(a: Dictionary, dt: float) -> void:
	a.w = move_toward(a.w, 1.0 if a.mv > 0.0 else 0.0, dt * 5.0)
	a.ph += a.mv / (4.0 * a.leg * sin(SWING)) * TAU
	a.mv = 0.0
	a.pk = move_toward(a.pk, 1.0 if a.pose != "" else 0.0, dt * 4.0)
	if a.pose != "":
		a.lp = a.pose
	_place(a, dt)
	if a.get("flat", false):      # stín na zdi: jen z boku
		a.n.rotation.y = 0.0
		a.n.get_child(0).rotation.y = PI / 2 * a.dir
	var talking: float = 1.0 if a.talk > t else 0.0
	var sn: float = sin(a.ph) * a.w
	match a.type:
		"p": _anim_parts(a, sn, talking, dt)
		"rig": _anim_rig(a, sn, talking)
		"sq":
			game.stare.S = 0.0
			game.twitch.S = 0.0
			game.SQ["talk"] = game.t_now + (0.4 if talking > 0 else -1.0)
			game._squirm_pose(t * (1.0 if a.pose == "dance" else 0.25))
	if a.has("hook"):
		a.hook.call(a.get("rig"))

const POSES := {
	"drag": [0.62, -0.10, -0.15, 0.62, 0.10, -0.15], "cake": [-0.95, 0.0, -0.65, -0.95, 0.0, -0.65], "up": [-2.75, 0.12, -0.2, -2.65, -0.12, -0.3], "pain": [-1.1, 0.55, -1.7, -1.1, -0.55, -1.7],
	# pravá paže x, z, předloktí x; levá paže x, z, předloktí x
	"reach": [-1.35, 0.0, -0.2, 0.0, 0.0, -0.2], "point": [-1.5, 0.0, -0.05, 0.0, 0.0, -0.2], "phone": [-0.75, 0.25, -2.0, 0.05, 0.0, -0.25],
	"hands": [-1.15, 0.12, -0.75, -1.15, -0.12, -0.75], "carry": [-0.75, 0.0, -0.85, -0.75, 0.0, -0.85], "guitar": [-0.55, 0.15, -1.15, -0.45, -0.35, -1.35],
	"torch": [-0.75, 0.0, -0.45, 0.0, 0.0, -0.2], "key": [-1.2, 0.0, -0.35, 0.0, 0.0, -0.2], "crossed": [-0.6, 0.45, -1.5, -0.6, -0.45, -1.5], "hold1": [-1.0, 0.0, -0.5, 0.0, 0.0, -0.2]}

func _pose_of(a: Dictionary) -> Array:
	var nm: String = a.get("lp", "")
	if nm == "wave":
		return [-2.65, 0.35 + 0.28 * sin(t * 5.5), -0.35 - 0.2 * sin(t * 5.5), 0.0, 0.0, -0.15]
	if nm == "clap":
		var c := absf(sin(t * 6.0)) * 0.35
		return [-1.0, 0.25 - c, -0.9, -1.0, -0.25 + c, -0.9]
	if nm == "dance":
		var b := sin(t * 4.4)
		return [-0.7 - 0.9 * maxf(b, 0), 0.35, -1.0, -0.7 - 0.9 * maxf(-b, 0), -0.35, -1.0]
	if nm == "knock":
		return [-1.45 + 0.22 * maxf(0, sin(t * 9.0)), 0.0, -0.85 - 0.4 * maxf(0, sin(t * 9.0)), 0.0, 0.0, -0.2]
	if nm == "work":
		return [-0.95 + 0.12 * sin(t * 7), 0.1, -0.7 + 0.2 * sin(t * 7 + 1), -0.95 + 0.1 * sin(t * 5), -0.1, -0.7]
	return POSES.get(nm, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

func _rotp(a: Dictionary, k: String, e: Vector3) -> void:
	if a.P.has(k):
		a.P[k].basis = a.R[k].basis * Basis.from_euler(e)

func _anim_parts(a: Dictionary, sn: float, talking: float, dt: float) -> void:
	var c: float = cos(a.ph) * a.w
	var P: Dictionary = a.P
	var br := sin(t * 1.9 + a.x) * 0.5
	# rukama máchá proti nohám, koleno se krčí, když noha jde dopředu
	_rotp(a, "leg_L", Vector3(sn * SWING, 0, 0))
	_rotp(a, "leg_R", Vector3(-sn * SWING, 0, 0))
	_rotp(a, "shin_L", Vector3(maxf(0, -c) * 0.85 + 0.06 * a.w, 0, 0))
	_rotp(a, "shin_R", Vector3(maxf(0, c) * 0.85 + 0.06 * a.w, 0, 0))
	var q := _pose_of(a)
	var k: float = smoothstep(0, 1, a.pk)
	var aR := Vector3(sn * 0.55 - 0.02 * br, 0, 0.05)
	var aL := Vector3(-sn * 0.55 - 0.02 * br, 0, -0.05)
	var fR := -0.18 - 0.35 * maxf(0, -sn)
	var fL := -0.18 - 0.35 * maxf(0, sn)
	if talking > 0 and a.w < 0.3:
		aL.x -= 0.35 + 0.2 * sin(t * 3.1)
		fL -= 0.6 + 0.25 * sin(t * 3.1 + 0.6)
	_rotp(a, "arm_R", aR.lerp(Vector3(q[0], 0, q[1]), k))
	_rotp(a, "forearm_R", Vector3(lerpf(fR, q[2], k), 0, 0))
	_rotp(a, "arm_L", aL.lerp(Vector3(q[3], 0, q[4]), k if q[3] != 0.0 else 0.0))
	_rotp(a, "forearm_L", Vector3(lerpf(fL, q[5], k if q[3] != 0.0 else 0.0), 0, 0))
	var dance: float = k if a.get("lp", "") == "dance" else 0.0
	_rotp(a, "chest", Vector3(0.03 * a.w + a.get("lean", 0.0), sn * 0.14, sin(t * 4.4) * 0.09 * dance))
	if P.has("hips"):
		P.hips.position = a.R.hips.origin + Vector3(0, -0.87 * (1.0 - cos(SWING * sn)) + 0.005 * br + absf(sin(t * 4.4)) * 0.04 * dance, 0)
	var syl := absf(sin(t * 12.0)) * (0.6 + 0.4 * sin(t * 5.1)) * talking
	if P.has("head"):
		_rotp(a, "head", Vector3(a.get("nod", 0.0) + 0.06 * syl, a.look - sn * 0.10 + sin(t * 0.6 + a.x) * 0.06, a.get("tilt", 0.0) + sin(t * 1.3) * 0.02))
		P.head.scale = Vector3.ONE * a.hs
	if P.has("mouth"):
		P.mouth.scale = Vector3(1.0 - syl * 0.2, 1.0 + syl * 3.0, 1.0)
	if P.has("jaw"):
		_rotp(a, "jaw", Vector3(0.32 * syl, 0, 0))
	for e in ["ear_L", "ear_R"]:
		_rotp(a, e, Vector3(-0.08 * c, 0, sin(t * 1.7) * 0.03))
	a.blink -= dt
	if a.blink < 0:
		a.blink = randf_range(2, 5)
	for e in ["lid_L", "lid_R"]:
		if P.has(e):
			P[e].visible = a.blink < 0.12 or a.get("sleep", false)

func _anim_rig(a: Dictionary, sn: float, talking: float) -> void:
	var r = a.rig
	var c: float = cos(a.ph) * a.w
	r.reset_pose()
	a.n.position.y -= a.leg * (1.0 - cos(SWING * sn))
	r.rotW("hips", 0, sn * -0.06, 0)
	r.rotW("legL1", sn * SWING, 0, 0)
	r.rotW("legR1", -sn * SWING, 0, 0)
	r.rotW("legL2", maxf(0, -c) * 0.8, 0, 0)
	r.rotW("legR2", maxf(0, c) * 0.8, 0, 0)
	r.rotW("chest", 0.02 * sin(t * 1.6) + a.get("lean", 0.0), sn * 0.12, 0)
	var q := _pose_of(a)
	var k: float = smoothstep(0, 1, a.pk)
	for s in ["R", "L"]:
		var sd: float = r.side[s]
		var o := 1.0 if s == "R" else -1.0
		var i := 0 if s == "R" else 3
		var sw: float = -o * sn * 0.55
		var kk: float = k if (s == "R" or q[3] != 0.0) else 0.0
		var ax: float = lerpf(-sw, q[i], kk)
		var fx: float = lerpf(-sw - 0.25, q[i] + q[i + 2], kk)
		if talking > 0 and s == "L" and kk < 0.5:
			ax -= 0.3 + 0.15 * sin(t * 3.0)
			fx -= 0.8 + 0.25 * sin(t * 3.0 + 0.5)
		var side: float = lerpf(0.28, 0.16, kk)
		r.arm(s, Vector3(sd * side, -cos(ax), -sin(ax)), Vector3(sd * side * 0.7, -cos(fx), -sin(fx)))
	var syl := absf(sin(t * 12.0)) * talking
	r.rotW("head", a.get("nod", 0.0) + 0.05 * syl, a.look - sn * 0.08, a.get("tilt", 0.0) + sin(t * 1.2) * 0.03)
	r.rotW("jaw", 0.35 * syl, 0, 0)
	r.rotW("earR1", 0.10 * c, 0, 0)
	r.rotW("earL1", -0.10 * c, 0, 0)

## posune postavu; vrací true, když dojde
func walk_to(a: Dictionary, x: float, v: float, dt: float) -> bool:
	var d: float = x - a.x
	if absf(d) < 0.02:
		return true
	a.dir = 1 if d > 0 else -1
	a.yaw = null
	_step(a, clampf(d, -v * dt, v * dt))
	return absf(x - a.x) < 0.02

func _step(a: Dictionary, dx: float) -> void:
	var p0 := int(floor(a.ph / PI + 0.5))
	a.x += dx
	a.mv += absf(dx)
	if int(floor((a.ph + absf(dx) / (4.0 * a.leg * sin(SWING)) * TAU) / PI + 0.5)) != p0 and a.shown:
		var far: float = absf(a.x - cs.get("x", a.x))
		if far < 6.0:
			game.audio.sfx("step", clampf((a.x - cs.get("x", a.x)) * 0.2, -0.8, 0.8), (0.10 if a == me else 0.06) * (1.0 - far / 7.0))

# ================================================================== kroky
func _next() -> void:
	while true:
		ip += 1
		st = 0.0
		sub = {}
		if ip >= prog.size():
			done = true
			return
		cur = prog[ip]
		if _begin(cur):
			return

func _a(id):
	return me if id == "me" else A.get(id)

func _begin(c: Array) -> bool:
	match c[0]:
		"do":
			c[1].call()
			return false
		"pose": _a(c[1]).pose = c[2]
		"face":
			var a = _a(c[1])
			a.yaw = null
			a.dir = c[2]
		"yaw": _a(c[1]).yaw = c[2]
		"send":                     # jde, děj běží dál
			_a(c[1]).to = c[2]
			_a(c[1]).v = c[3] if c.size() > 3 else 1.0
		"cam": cam_o = c[1]
		"card":
			card = c[1]
			card_t = t
		"glitch":
			gl = c[1]
			game.audio.sfx("sl_glitch", 0.0, 0.35)
		"osd": osd = c[1]
		"song":
			sg = c[1]
			sg_t = 0.0
			song.stop()
			if sg != "":
				song.stream = load("res://audio/%s.ogg" % sg)
				song.volume_db = linear_to_db(maxf(0.0001, game.audio.cv("music") * c[2]))
				song.play()
		"cut":
			cam_o = c[1]
			cs = {}
			cut_t = t
		"light":
			light_to = c[1]
			light_v = absf(light_to - light) / maxf(0.01, c[2])
		"fade":
			fade_to = c[1]
			fade_v = 1.0 / maxf(0.01, c[2])
		"sfx": game.audio.sfx(c[1], 0.0, c[2] if c.size() > 2 else -1.0)
		"shake": shake = c[1]
		"chip":
			if c[1] <= 0.0:
				game.audio.stop_chip()
			else:
				if not game.audio.chip.playing:
					game.audio.start_chip()
				pitch_to = c[1]
		"stay": stay = c[1]
		"say":
			var a = _a(c[3]) if c.size() > 3 else null
			if a:
				a.talk = t + 0.25 + c[2].length() * 0.045
			return true
		_: return true
	return false

func _run(dt: float) -> bool:
	match cur[0]:
		"wait": return st > cur[1]
		"beat": return beats() >= cur[1] or sg == ""
		"say":
			return st > 2.0 + cur[2].length() * 0.062
		"move": return walk_to(_a(cur[1]), cur[2], cur[3] if cur.size() > 3 else 1.0, dt)
		"until": return cur[1].call(dt)
	return false

func tick(dt: float) -> void:
	t += dt
	st += dt
	stay = maxf(0, stay - dt)
	shake = maxf(0, shake - dt)
	gl = maxf(0, gl - dt)
	_unc(dt)
	sg_t += dt
	tc += dt
	if gl > 0:
		game.vhs_glitch = 1.0
	light = move_toward(light, light_to, light_v * dt)
	fade = move_toward(fade, fade_to, fade_v * dt)
	game.audio.chip.pitch_scale = move_toward(game.audio.chip.pitch_scale, pitch_to, dt * 0.3)
	for id in A:
		var a: Dictionary = A[id]
		if a.to != null and walk_to(a, a.to, a.v, dt):
			a.to = null
	for cb in tick_cbs:
		cb.call(dt)
	if not done and _run(dt):
		_next()
	for id in A:
		_animate(A[id], dt)
	_camera(dt)
	_lights(dt)

## kolikátá doba písničky právě hraje
func beats() -> float:
	return sg_t * BPM.get(sg, 132.0) / 60.0

func unc_set(a: float, pull: float, inv := 0.0) -> void:
	u = {"amt": a, "pull": pull, "inv": inv}
	u_to = {}
func unc_to(a: float, pull: float, sec: float) -> void:
	u_to = {"amt": [a, absf(a - u.amt) / sec], "pull": [pull, absf(pull - u.pull) / sec]}
	u.inv = 0.0
func _unc(dt: float) -> void:
	for k in u_to:
		u[k] = move_toward(u[k], u_to[k][0], u_to[k][1] * dt)
	unc.visible = u.amt > 0.0 and card.is_empty()
	if not unc.visible or not cs.has("x"):
		return
	var sz := get_viewport().get_visible_rect().size
	var id := "x" if A.has("x") else "d"
	var a: Dictionary = A[id]
	var C: Dictionary = Tapes.T.get(n, {"head": 1.69, "r": .20, "eye": Vector3(.48, -.23, .38), "tilt": .32, "neck": 1.0})
	var hy: float = C.head
	var hr: float = C.r
	var ti: float = C.tilt * V.unc
	var p := BASE + Vector3(a.x, a.y + hy, a.z + .2)
	if cam.is_position_behind(p):
		return
	var q := cam.unproject_position(p) / sz
	var up := cam.unproject_position(p + cam.global_basis.y * hr) / sz
	for k in u:
		unc.material.set_shader_parameter(k, u[k])
	var rr := absf(up.y - q.y)
	q += Vector2(-sin(ti) * C.neck * rr * sz.y / sz.x, (1.0 - cos(ti)) * C.neck * rr)     # hlava se kloní kolem krku
	unc.material.set_shader_parameter("face", q)
	unc.material.set_shader_parameter("r", rr)
	unc.material.set_shader_parameter("eye", C.eye)
	unc.material.set_shader_parameter("tilt", ti)
	unc.material.set_shader_parameter("asp", sz.x / sz.y)

func _camera(dt: float) -> void:
	var o := cam_o
	var me = _a(V.get("fol", ""))       # koho kamera sleduje
	var tall: float = 1.0 if me == null or me.type != "p" or me.sc > 0.9 else 0.0
	var fx: float = (me.x + 0.55 * me.dir * me.w) if me else len_ / 2
	var w := {"x": clampf(o.get("x", fx), o.get("x0", x0 + 2.4), o.get("x1", len_ - 3.0)), "y": o.get("y", lerpf(0.92, 1.12, tall)), "z": o.get("z", 0.0), "d": o.get("d", lerpf(5.4, 6.6, tall)), "h": o.get("h", 0.45), "yaw": o.get("yaw", 0.10), "fov": o.get("fov", 36.0)}
	if o.has("x"):
		w.x = o.x
	w.yaw += o.get("spin", 0.0) * (t - cut_t)
	w.d -= o.get("dolly", 0.0) * (t - cut_t)
	for k in w:
		cs[k] = w[k] if not cs.has(k) or dt <= 0 else lerpf(cs[k], w[k], 1.0 - exp(-dt * o.get("k", 2.6)))
	var tgt := Vector3(cs.x, cs.y, cs.z)
	var p := tgt + Vector3(sin(cs.yaw) * cs.d, cs.h, cos(cs.yaw) * cs.d)
	p += Vector3(sin(t * 0.7) * 0.02, sin(t * 0.9) * 0.015, 0)
	if shake > 0:
		p += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.07 * minf(1, shake)
	cam.fov = cs.fov
	cam.global_position = BASE + p
	cam.look_at(BASE + tgt)

func _lights(_dt: float) -> void:
	key_l.position = Vector3(cs.x - 1.6, 4.4, cs.z + 4.6)
	key_l.look_at(BASE + Vector3(cs.x + 0.2, 0.7, cs.z - 0.3))
	key_l.light_energy = key_l.get_meta("e") * light
	env.ambient_light_energy = env.get_meta("a", 0.5) * (0.25 + 0.75 * light)
	for l in sets.lamps:
		var f: float = l.get_meta("e")
		if l.has_meta("fl"):
			f *= 0.25 if sin(t * 13.0 + l.position.x) > 0.6 and fmod(t + l.position.x, 5.0) < 1.2 else 1.0
		if l.has_meta("fire"):
			f *= 0.75 + 0.25 * sin(t * 17 + l.position.x) + randf() * 0.15
		var kk: float = 1.0 if l.has_meta("own") else light
		l.light_energy = f * kk
		l.visible = absf(l.position.x - cs.x) < l.get_meta("r", 6.5) and l.light_energy > 0.01

# ================================================================== obrazovka
func draw(h) -> void:
	var W: float = h.HW
	var H: float = h.HH
	h.vignette(0.55 + 0.25 * (1.0 - light))
	if fade > 0:
		h.rect(0, 0, W, H, Color(0, 0, 0, fade))
	if gl > 0:                       # výpadek pásku
		h.rect(0, 0, W, H, Color(0.02, 0.02, 0.05, 0.35))
		for i in 14:
			var y: float = randf() * H
			h.rect(0, y, W, 2 + randf() * 34, Color(1, 1, 1, randf() * 0.35) if randf() < 0.6 else Color(0.1, 0.1, 0.9, 0.35))
		h.noise(0.45)
	if not card.is_empty():
		_card(h, W, H)
	if osd != "" and card.get("k", "name") == "name":
		h.txt(osd, 40, H - 40, 26, "#ffffff")
		h.txt("SP  0:%02d:%02d" % [int(tc / 60), int(tc) % 60], 190, H - 40, 26, "#ffffff")
		h.txt(osd_date, 40, 56, 22, "#ffffff")
	if LYR.has(sg) and gl <= 0 and card.is_empty() and cur[0] != "say":
		_lyrics(h, W, H)
	if cur[0] == "say":
		var nm: Array = WHO[cur[1]]
		var ls = h.wrapt(cur[2], 820, 25)
		var y: float = H - 92 - ls.size() * 34
		for i in ls.size():
			var w: float = h.tw(ls[i], 25)
			h.rect(W / 2 - w / 2 - 14, y + i * 34 - 26, w + 28, 34, Color(0, 0, 0, 0.72))
			h.txt(ls[i], W / 2, y + i * 34, 25, "#ffffff", "center")
		if nm[0] != "":
			h.txt(nm[0], W / 2, y - 36, 18, nm[1], "center")
	h.big_btn(W - 210, 20, 190, 42, "SKIP ▶▶", "skip", func():
		done = true
		skipped = true, true, 16)

## kolikátá doba řádku se zpívá: [řádek, doba] nebo [-1, 0]
func sung() -> Array:
	if not LYR.has(sg):
		return [-1, 0.0]
	var L: Array = LYR[sg]
	var b: float = beats() - L[0]
	var i := int(floor(b / 8.0))
	return [i, b - i * 8.0] if i >= 0 and i < L.size() - 1 and L[i + 1] != "" else [-1, 0.0]

func _lyrics(h, W: float, H: float) -> void:
	var q := sung()
	if q[0] < 0 or fade > 0.5:
		return
	var ws: Array = Array(String(LYR[sg][q[0] + 1]).split(" "))
	var full := ""
	for w in ws:
		full += w.left(-1) + ("" if w.contains("-") else " ")
	var x: float = W / 2 - h.tw(full, 32) / 2
	h.rect(x - 22, H - 122, h.tw(full, 32) + 36, 50, Color(0, 0, 0, 0.55))
	h.game.extra.cs_song(h, full, H - 48)
	var b := 0
	for w in ws:
		var s: String = w.left(-1) + ("" if w.contains("-") else " ")
		var hot: bool = q[1] >= b
		h.txt(s, x, H - 87 - (6 if hot and q[1] < b + int(w.right(1)) else 0), 32, "#ffe46b" if hot else "#ffffff")
		x += h.tw(s, 32)
		b += int(w.right(1))

## grafika kazety: static, bars, title, name, rule, say, warn, blue
func _card(h, W: float, H: float) -> void:
	var ct := t - card_t
	match card.k:
		"static":
			h.rect(0, 0, W, H, "#101014")
			h.noise(1.0)
			for i in 10: h.rect(0, randf() * H, W, 2 + randf() * 26, Color(1, 1, 1, randf() * 0.4))
		"blue":
			h.rect(0, 0, W, H, "#1420c8")
			h.txt("STOP", 60, 90, 40, "#ffffff")
		"bars":
			var cs_ := ["#c0c0c0", "#c0c000", "#00c0c0", "#00c000", "#c000c0", "#c00000", "#0000c0"]
			for i in 7: h.rect(W * i / 7.0, 0, W / 7.0 + 1, H * .72, cs_[i])
			h.rect(0, H * .72, W, H * .28, "#101014")
			h.rect(W / 2 - 230, H * .38, 460, 84, "#101014")
			h.txt("PLEASE STAND BY", W / 2, H * .38 + 54, 36, "#ffffff", "center")
		"title":
			h.rect(0, 0, W, H, "#0c0a18")
			for i in 14: h.rect(0, H * .5 + 6 + i * i * 2.2, W, 2, Color(Color(card.col), .55 - i * .03))
			h.draw_colored_polygon(PackedVector2Array([Vector2(0, H * .27), Vector2(W, H * .20), Vector2(W, H * .60), Vector2(0, H * .67)]), h.C(Color(card.col)))
			h.draw_colored_polygon(PackedVector2Array([Vector2(0, H * .29), Vector2(W, H * .22), Vector2(W, H * .58), Vector2(0, H * .65)]), h.C("#140f26"))
			h.txt("VOXIE'S SHOW TAPES", W / 2, H * .15, 30, "#ffffff", "center")
			h.txt("TAPE No. %d" % card.no, W / 2, H * .36, 28, card.col, "center")
			var sz: float = 104.0 if card.name.length() < 8 else 74.0
			h.txt(card.name, W / 2 + 5, H * .52 + 5, sz, card.col, "center")
			h.txt(card.name, W / 2, H * .52, sz, "#ffffff", "center")
			h.txt("BE KIND, PLEASE REWIND", W / 2, H * .86, 22, "#c8c0e0", "center")
		"name":
			var c: Dictionary = card.c
			var k: float = 1.0 - pow(1.0 - clampf(ct / .45, 0, 1), 3)
			var x0_: float = lerpf(-W * .7, 0, k)
			h.draw_colored_polygon(PackedVector2Array([Vector2(x0_, 0), Vector2(x0_ + W * .60, 0), Vector2(x0_ + W * .47, H), Vector2(x0_, H)]), h.C(Color(c.col)))
			h.draw_colored_polygon(PackedVector2Array([Vector2(x0_, 0), Vector2(x0_ + W * .585, 0), Vector2(x0_ + W * .455, H), Vector2(x0_, H)]), h.C(Color(0.05, 0.03, 0.10, 0.94)))
			h.draw_colored_polygon(PackedVector2Array([Vector2(x0_, 150), Vector2(x0_ + W * .553, 150), Vector2(x0_ + W * .528, 262), Vector2(x0_, 262)]), h.C(Color(c.col)))
			var sz: float = 108.0 if c.name.length() < 8 else 64.0
			h.txt("STARRING", x0_ + 56, 132, 26, c.col2)
			h.txt(c.name, x0_ + 60, 206 + sz * .36 + 4, sz, "#140f26")
			h.txt(c.name, x0_ + 54, 206 + sz * .36, sz, "#ffffff")
			h.txt(c.role, x0_ + 56, 304, 24, c.col2)
			for i in c.facts.size():
				var s: String = h.game.extra.cs(c.facts[i])
				h.txt(s.left(int(maxf(0, ct - .7 - i * .55) * 46)), x0_ + 56, 354 + i * 34, 21, "#ffffff")
			for i in c.bars.size():
				var y: float = 512.0 + i * 38
				if ct > 2.9 + i * .35:
					h.txt(c.bars[i][0], x0_ + 56, y + 19, 20, "#ffffff")
					for j in 5: h.rect(x0_ + 200 + j * 46, y, 38, 22, Color(c.col) if j < c.bars[i][1] else Color(1, 1, 1, .14))
		"rule":
			h.rect(0, 0, W, H, "#f0ead8")
			h.rect(0, 0, W, 120, "#2a3a8a")
			h.txt("STAFF TRAINING · SPRINGLOCK SUITS", 50, 74, 28, "#ffffff")
			h.txt(card.t, W / 2, 270, 64, "#c02030", "center")
			var ls: PackedStringArray = h.game.extra.cs(card.s).split("\n")
			for i in ls.size(): h.txt(ls[i], W / 2, 380 + i * 54, 36, "#20202c", "center")
			h.txt("VOXIE'S FUN FACTORY · 1997", W / 2, H - 50, 20, "#807868", "center")
		"say":
			h.rect(0, 0, W, H, "#050506")
			var ls: PackedStringArray = h.game.extra.cs(card.s).split("|")
			for i in ls.size(): h.txt(ls[i], W / 2 + randf_range(-.6, .6), H / 2 + (i - (ls.size() - 1) * .5) * 52, 34, Color(.86, .90, .84, clampf(ct / .5, 0, 1)), "center")
		"warn":
			h.rect(0, 0, W, H, "#d8d8d0" if int(ct * 14) % 9 else "#8a0c0c")
			h.rect(30, 30, W - 60, H - 60, "#0a0a0a")
			h.txt("WARNING", W / 2, 230, 92, "#d8d8d0" if int(ct * 3) % 2 == 0 else "#c01818", "center")
			var ls: PackedStringArray = h.game.extra.cs(card.s).split("\n")
			for i in ls.size(): h.txt(ls[i], W / 2, 370 + i * 62, 44, "#d8d8d0", "center")
