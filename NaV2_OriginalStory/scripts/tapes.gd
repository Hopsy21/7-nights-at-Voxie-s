extends Node
## VHS kazety: postava předvede svou písničku a pak se to zvrtne. Texty a karty: data/tapes.json.
## Běží ve vlastním SubViewportu (vlastní svět, světla, kulisy), takže se s hrou neovlivňuje.
## Doby písničky: 0–16 předehra, 16–48 sloka, 48–64 karta postavy, 64–96 refrén, 96–104 dohra.
const Set := preload("res://scripts/tapes_sets.gd")
static var D: Dictionary = {}
var game
var done := false
var t := 0.0
var c: Dictionary
var id := ""
var vp := SubViewport.new()
var pic := TextureRect.new()
var layer := CanvasLayer.new()
var mat := ShaderMaterial.new()
var w3 := Node3D.new()
var cam := Camera3D.new()
var set_: Node3D
var act := {}
var sec := {}
var guest := {}
var song := AudioStreamPlayer.new()
var sg := ""
var sg_t := 0.0
var steps: Array = []
var ip := -1
var st := 0.0
var cut := {}
var cut_t := 0.0
var card := {}
var card_t := 0.0
var osd := ""
var osd_t := 0.0
var u := {"amt": 0.0, "pull": 0.0, "inv": 0.0}
var u_to := {}
var gl := 0.0
var fade := 1.0
var show := 0.0
var front := 0.0
var key_e := 0.0
var unc := 0.0
var hidden := false
var lamps: Array = []

static func list() -> Dictionary:
	if D.is_empty():
		D = JSON.parse_string(FileAccess.get_file_as_string("res://data/tapes.json"))
	return D

func start(g, k: String) -> void:
	game = g
	id = k
	c = list()[k]
	layer.layer = 0
	add_child(layer)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	mat.shader = load("res://scripts/tape.gdshader")
	pic.material = mat
	layer.add_child(pic)
	var sz: Vector2 = get_viewport().get_visible_rect().size
	vp.size = Vector2i(int(540.0 * sz.x / maxf(1.0, sz.y)), 540)     # VHS: víc není potřeba a telefon si oddechne
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	pic.texture = vp.get_texture()
	vp.add_child(w3)
	w3.add_child(cam)
	cam.fov = 42
	cam.near = 0.05
	cam.current = true
	set_ = Set.new()
	w3.add_child(set_)
	set_.build(c.set, Color(c.col), Color(c.col2), id)
	act = _actor(c.model, c.h, true)
	var tall: float = c.h if c.secret in ["dark_nighttime", "old_voxie_endo", "cocoa_endo", "squirm_endo"] else 1.92
	sec = _actor(c.secret, tall, false)
	sec.n.visible = false
	if id == "advert":        # exponát v pozadí, který se při každém střihu přiblíží
		guest = _actor("hollow_hare_nav3os", 2.35, false)
		guest.n.position = Vector3(1.9, .12, -2.0)
	for q in [[Vector3(-1.7, 2.4, 1.0), c.col, 5.5], [Vector3(1.7, 2.4, 1.0), c.col2, 5.5], [Vector3(0, 2.1, -.9), c.col, 3.6], [Vector3(.35, 1.7, 1.9), "#e8f0ff", 4.0]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_color = Color(q[1])
		l.omni_range = q[2]
		l.light_energy = 0.0
		w3.add_child(l)
		lamps.append(l)
	song.bus = "music" if AudioServer.get_bus_index("music") >= 0 else "Master"
	add_child(song)
	get_viewport().disable_3d = true
	steps = _steps()
	_next()

func finish() -> void:
	song.stop()
	get_viewport().disable_3d = false
	queue_free()

# ------------------------------------------------------------------ postavy
const J := {"head": ["head", "Bone_013"], "jaw": ["jaw", "jaw_hanging"], "chest": ["chest"], "hips": ["hips"], "body": ["body"], "tail": ["tail"], "earL": ["ear_L", "Bone_015_l"], "earR": ["ear_R", "Bone_015_r"],
	"armL": ["arm_L", "arm_upper_L", "arm1_L", "Bone_009_l"], "armR": ["arm_R", "arm_upper_R_stump", "arm1_R", "Bone_009_r"], "foreL": ["forearm_L", "arm_lower_L_exposed", "fore1_L", "Bone_010_l"], "foreR": ["forearm_R", "elbow", "fore1_R", "Bone_010_r"],
	"arm2L": ["arm2_L"], "arm2R": ["arm2_R"], "fore2L": ["fore2_L"], "fore2R": ["fore2_R"], "legL": ["leg_L", "leg_upper_L"], "legR": ["leg_R", "leg_upper_R"], "shinL": ["shin_L"], "shinR": ["shin_R"], "disc": ["disc"], "mouth": ["mouth"]}
func _actor(res: String, h: float, main: bool) -> Dictionary:
	var a := {"n": Node3D.new(), "m": load("res://models/%s.glb" % res).instantiate(), "j": {}, "sk": null, "res": res}
	w3.add_child(a.n)
	a.n.add_child(a.m)
	var ab := AABB()
	var first := true
	for mi in a.m.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = a.n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		ab = b if first else ab.merge(b)
		first = false
		mi.extra_cull_margin = 2.0
		if res == "cocoa" and not String(mi.name).begins_with("cocEye"):
			var sm := ShaderMaterial.new()
			sm.shader = load("res://scripts/shadow.gdshader")
			sm.set_shader_parameter("eyeMask", load("res://models/shadow_cocoa_eyes.png"))
			sm.set_shader_parameter("uOp", 1.0)
			mi.material_override = sm
			a["smoke"] = sm
	var f := h / ab.size.y
	a.m.scale *= f
	a.m.position = Vector3(-ab.get_center().x * f, -ab.position.y * f, -ab.get_center().z * f if res == "cocoa" else 0.0)
	for q in a.m.find_children("*", "Skeleton3D", true, false):
		a.sk = q
	for r in J:
		for nm in J[r]:
			var nd = a.m.find_child(nm, true, false)
			if nd is Node3D and not a.j.has(r):
				a.j[r] = [nd, -1, nd.quaternion]
			elif a.sk and not a.j.has(r):
				for i in a.sk.get_bone_count():
					if a.sk.get_bone_name(i).replace(".", "_").begins_with(nm) and not a.j.has(r):
						var B: Basis = (a.n.global_basis.inverse() * a.sk.global_basis).orthonormalized()
						a.j[r] = [a.sk, i, a.sk.get_bone_pose_rotation(i), (B * a.sk.get_bone_global_pose(i).basis.orthonormalized()).get_rotation_quaternion()]
	for ap in a.m.find_children("*", "AnimationPlayer", true, false):
		ap.stop()
	if main:       # body obličeje uložit v souřadnicích hlavy, ať se s ní hýbou
		var hx := _head_xf(a)
		a["pts"] = [c.eyes[0], c.eyes[1], c.face].map(func(p): return hx.affine_inverse() * (a.n.global_transform * Vector3(p[0], p[1], p[2])))
	return a
func _head_xf(a: Dictionary) -> Transform3D:
	if not a.j.has("head"):
		return a.n.global_transform
	var q = a.j.head
	return q[0].global_transform if q[1] < 0 else q[0].global_transform * q[0].get_bone_global_pose(q[1])
## otočí kloub o úhly v osách postavy
func _rot(a: Dictionary, r: String, x: float, y := 0.0, z := 0.0) -> void:
	if not a.j.has(r):
		return
	var j = a.j[r]
	var q := Quaternion.from_euler(Vector3(x, y, z))
	if j[1] >= 0:
		j[0].set_bone_pose_rotation(j[1], j[2] * (j[3].inverse() * q * j[3]))
	else:
		j[0].quaternion = q * j[2]

func beats() -> float:
	return sg_t * float(c.song.bpm) / 60.0
## [řádek textu, doba v řádku]; sloka od doby 16, refrén od 64
func sung() -> Array:
	var b := beats()
	if not sg.begins_with("tape_"):
		return [-1, 0.0]
	if b >= 16.0 and b < 48.0:
		return [int((b - 16.0) / 8.0), fmod(b - 16.0, 8.0)]
	if b >= 64.0 and b < 96.0:
		return [4 + int((b - 64.0) / 8.0), fmod(b - 64.0, 8.0)]
	return [-1, 0.0]

func _pose(a: Dictionary) -> void:
	var y0 := 0.0
	var coc: bool = a.res == "cocoa"
	var down := 1.15 if coc else 0.0
	if a.j.has("mouth"):
		a.j.mouth[0].scale = Vector3.ONE
	if not sg.begins_with("tape_"):
		# uncanny: tělo se nehne, jen hlava se pomalu naklání
		var k := unc
		for r in a.j:
			if r != "mouth" and r != "disc": _rot(a, r, 0)
		_rot(a, "head", -.06 * k, 0, .30 * k)
		_rot(a, "jaw", .42 * k)
		_rot(a, "armL", 0, 0, -down)
		_rot(a, "armR", 0, 0, down)
		if a.j.has("mouth"): a.j.mouth[0].scale = Vector3(1.0 + .5 * k, 1.0 + 2.6 * k, 1)
		if a.j.has("arm2L"):
			for s in [["L", 1.0], ["R", -1.0]]:
				_rot(a, "arm1" if false else "arm" + s[0], -.2 * k, 0, s[1] * .9 * k)
				_rot(a, "arm2" + s[0], -.3 * k, 0, s[1] * .35 * k)
		a.n.position = Vector3.ZERO
		return
	var b := beats()
	var f := fmod(b, 1.0)
	var q := sung()
	var open := 0.0
	if q[0] >= 0 and q[1] < 7.6:
		open = sin(minf(1.0, f * 1.15) * PI)
	var sd := 1.0 if int(b) % 2 else -1.0
	var e := smoothstep(0.0, .45, f) * 2.0 - 1.0
	var hop := absf(sin(f * PI))
	var on := 1.0 if show > 0.0 else .25
	var sl := clampf(110.0 / float(c.song.bpm), .8, 1.35) * on       # pomalé písničky mají větší pohyby
	_rot(a, "jaw", .34 * open)
	_rot(a, "head", -.09 * open + .06 * (1.0 - hop) * on, sin(b * PI / 4) * .26 * on, sd * e * .13 * sl)
	_rot(a, "chest", .03, sd * e * .13 * sl, sd * e * .06 * sl)
	_rot(a, "body", 0, sd * e * .05 * sl, sd * e * .05 * sl)
	_rot(a, "tail", 0, sd * e * .4 * sl)
	_rot(a, "earL", .14 * hop * on, 0, .08 * sd * e)
	_rot(a, "earR", .14 * hop * on, 0, .08 * sd * e)
	var sw := sin(b * PI) * on
	_rot(a, "armL", -.45 * on - .45 * sw, 0, .22 * hop * on - down)
	_rot(a, "armR", -.45 * on + .45 * sw, 0, -.22 * hop * on + down)
	_rot(a, "foreL", -.55 * on - .25 * sw)
	_rot(a, "foreR", -.55 * on + .25 * sw)
	_rot(a, "legL", -.10 * sw)
	_rot(a, "legR", .10 * sw)
	if a.j.has("arm2L"):          # DJ: čtyři ruce, spodní dvě škrábou desku
		for s in [["L", 1.0], ["R", -1.0]]:
			_rot(a, "arm" + s[0], -.5 * on, 0, s[1] * (1.25 + .5 * sin(b * PI + s[1])) * on)
			_rot(a, "fore" + s[0], -.3 * on, 0, s[1] * .8 * hop * on)
			_rot(a, "arm2" + s[0], -.75 * on + .15 * sin(b * TAU + s[1]), 0, s[1] * .1)
			_rot(a, "fore2" + s[0], -.9 * on + .2 * sin(b * TAU), 0, -s[1] * .35)
		a.j.disc[0].rotation.z = -b * PI * .5
	if a.res == "pan_kroupa_nav3os":      # moderátor: gesta místo tance
		_rot(a, "armL", -.75 - .30 * sin(b * PI / 2), 0, .25)
		_rot(a, "foreL", -.9 - .3 * sin(b * PI))
		_rot(a, "armR", -.35 - .5 * maxf(0, sin(b * PI / 8)), 0, -.5 * maxf(0, sin(b * PI / 8)))
		a.j.mouth[0].scale = Vector3(1.0, 1.0 + 2.6 * open, 1.0)
	y0 = (.05 if a.res != "pan_kroupa_nav3os" else .015) * hop * on
	a.n.position = Vector3(sin(b * PI / 4) * .05 * on, y0, 0)

# ------------------------------------------------------------------ střih
func _steps() -> Array:
	var H: float = c.face[1]
	var F := clampf(c.face[3] / .30, .62, 1.2)
	var near: bool = c.set == "bedroom"
	var wide := {"y": c.h * .52, "d": 3.4 if near else 4.5, "h": .4, "yaw": .10, "dolly": .08}
	var close := {"y": H - .10, "d": 2.5 * F, "h": .05, "yaw": -.22, "spin": .05}
	var low := {"y": c.h * .52, "d": 3.0 if near else 3.5, "h": -.55, "yaw": .40, "spin": -.06}
	var side := {"y": H - .22, "d": 2.8 * F, "h": .15, "yaw": -.60 if near else -.75, "spin": .09}
	var cardc := {"x": -1.0, "y": c.h * .56, "d": 3.5 if near else 3.9, "h": .10}
	var face := {"y": H, "x": c.face[0], "d": 1.95 * F, "h": .0, "dolly": .045}
	var L := [["light", 0.0], ["fade", 0.0], ["card", {"k": "static"}], ["sfx", "clunk", .8], ["wait", .5], ["sfx", "cam", .5], ["wait", .6], ["card", {"k": "bars"}], ["wait", 1.1], ["card", {"k": "title"}], ["sfx", "chime", .5], ["wait", 2.6], ["glitch", .3],
		["card", {}], ["osd", "PLAY"], ["cut", low], ["song", "tape_" + id, .95], ["beat", 8.0], ["show", 1.0], ["light", 1.0], ["cut", wide], ["beat", 16.0], ["cut", close], ["beat", 24.0], ["cut", side], ["beat", 32.0], ["cut", wide], ["beat", 40.0], ["cut", low],
		# první, skoro neviditelné zaškobrtnutí
		["beat", 45.6], ["cut", face], ["unc", 1.0, .55, 0.0], ["front", 1.4], ["wait", .22], ["unc", 0.0, 0.0, 0.0], ["front", 0.0], ["cut", close], ["beat", 48.0],
		["card", {"k": "name"}], ["cut", cardc], ["front", 1.6], ["sfx", "chime", .4], ["beat", 63.6], ["glitch", .15], ["card", {}], ["front", 0.0], ["cut", wide]]
	var cuts := [[72.0, side], [80.0, close], [88.0, wide]]
	var ev := []
	for q in cuts: ev.append([q[0], "cut", q[1]])
	for b in c.flash: ev.append([b, "flash"])
	ev.sort_custom(func(x, y): return x[0] < y[0])
	for v in ev:
		L.append(["beat", v[0]])
		if v[1] == "cut":
			L.append(["cut", v[2]])
		else:         # kdo se schovává za maskou
			L += [["glitch", .08], ["swap", true], ["light", .15], ["front", 1.6], ["cut", close], ["wait", .30], ["glitch", .08], ["swap", false], ["light", 1.0], ["front", 0.0], ["cut", wide if v[0] < 84.0 else close]]
	L += [["beat", 94.0], ["cut", wide], ["beat", 101.0],
		# ---------------- uncanny
		["song", "", 0.0], ["glitch", .5], ["wait", .3], ["show", 0.0], ["light", 0.0], ["osd", ""], ["card", {"k": "bars"}], ["sfx", "powerdown", .5], ["wait", 1.5], ["card", {}], ["song", "unc_" + id, 1.0], ["cut", face], ["front", 1.7], ["unc_to", 1.0, .10, .6], ["wait", 3.4]]
	for i in 3:
		L += [["card", {"k": "say", "s": c.unc[i]}], ["wait", 2.8 + .5 * i]]
		if i == 1 and id == "rewind":
			L.append(["swap", true])          # sundal si masku
		if i == 1 and id == "svoxie":
			L.append(["hide", true])          # místnost je prázdná
		if i == 2 and id == "svoxie":
			L.append(["hide", false])
		L += [["card", {}], ["tilt", [.35, .7, 1.0][i]], ["unc", 1.0, [.35, .70, 1.0][i], 0.0], ["cut", face.merged({"d": [1.85, 1.6, 1.35][i] * F, "yaw": [.10, -.12, .0][i]}, true) if not (i == 1 and id == "svoxie") else wide], ["wait", [2.4, 2.2, 3.4][i]]]
	L += [["unc", 1.0, 1.0, 1.0], ["wait", .10], ["card", {"k": "warn", "s": c.warn}], ["sfx", "scare_c" if id != "nvoxie" else "scare_v", .45], ["wait", 2.8], ["card", {"k": "static"}], ["wait", .35], ["card", {}], ["unc", 1.0, 1.0, 0.0], ["unc_to", 1.0, 1.35, 2.2], ["cut", face.merged({"d": 1.15 * F, "dolly": .16}, true)], ["last"], ["wait", 3.0],
		["unc", 1.0, 1.35, 1.0], ["sfx", "spark", .9], ["wait", .16], ["song", "", 0.0], ["card", {"k": "static"}], ["wait", .6], ["card", {"k": "blue"}], ["sfx", "click", 1.0], ["wait", 1.4], ["fade", 1.0], ["card", {}], ["wait", .4]]
	return L

var sync := true
var last_on := false
func _next() -> void:
	ip += 1
	st = 0.0
	while ip < steps.size():
		var s: Array = steps[ip]
		match s[0]:
			"wait", "beat": return
			"light": key_e = s[1]
			"fade": fade = s[1]
			"front": front = s[1]
			"show": show = s[1]
			"tilt": unc = s[1]
			"osd":
				osd = s[1]
				osd_t = 0.0
			"glitch": gl = s[1]
			"hide": hidden = s[1]
			"last": last_on = true
			"card":
				card = s[1]
				card_t = t
				last_on = false
			"cut":
				cut = s[1]
				cut_t = t
				if not guest.is_empty(): _guest_step()
			"sfx": game.audio.sfx(s[1], s[2])
			"swap":
				sec.n.visible = s[1]
				act.n.visible = not s[1]
			"unc":
				u = {"amt": s[1], "pull": s[2], "inv": s[3]}
				u_to = {}
			"unc_to":
				u_to = {"amt": [s[1], absf(s[1] - u.amt) / s[3]], "pull": [s[2], absf(s[2] - u.pull) / s[3]]}
			"song":
				sg = s[1]
				sg_t = 0.0
				song.stop()
				if sg != "":
					song.stream = load("res://audio/%s.ogg" % sg)
					song.volume_db = linear_to_db(maxf(.0001, (float(game.st_get("vol_music", 1.0)) if song.bus == "Master" else 1.0) * s[2]))
					song.play()
		ip += 1
	done = true

## exponát v reklamě: pokaždé o kus blíž
var gst := 0
func _guest_step() -> void:
	gst += 1
	var P := [Vector3(1.9, .12, -2.0), Vector3(1.9, .12, -2.0), Vector3(1.8, .12, -2.0), Vector3(1.7, 0, -1.7), Vector3(1.45, 0, -1.5), Vector3(1.2, 0, -1.4), Vector3(1.05, 0, -1.25), Vector3(.95, 0, -1.1), Vector3(.85, 0, -1.0), Vector3(.75, 0, -.95), Vector3(.62, 0, -.85), Vector3(.55, 0, -.75), Vector3(.45, 0, -.65), Vector3(.38, 0, -.6)]
	guest.n.position = P[mini(gst, P.size() - 1)]
	guest.n.rotation.y = -.25 if gst > 3 else 0.0

func tick(dt: float) -> void:
	if done:
		return
	t += dt
	st += dt
	osd_t += dt
	gl = maxf(0.0, gl - dt)
	if sg != "":
		sg_t += dt
		if sync and song.playing and absf(song.get_playback_position() - sg_t) > .12 and not Engine.get_write_movie_path():
			sg_t = song.get_playback_position()
	var s: Array = steps[ip]
	if s[0] == "wait" and st >= s[1] or s[0] == "beat" and beats() >= s[1]:
		_next()
	if done:
		return
	_pose(act)
	if sec.n.visible:
		_pose(sec)
	act.n.visible = not sec.n.visible and not hidden
	if act.has("smoke"): act.smoke.set_shader_parameter("uT", t)
	# světla v rytmu
	var b := beats()
	var f := pow(1.0 - fmod(b, 1.0), 2.0)
	lamps[0].light_energy = show * (.9 + 1.7 * f * float(int(b) % 2 == 0))
	lamps[1].light_energy = show * (.9 + 1.7 * f * float(int(b) % 2 == 1))
	if c.set == "bedroom":          # malý světlý pokoj
		for i in 3: lamps[i].light_energy *= .32
		lamps[3].light_energy *= .6
	lamps[0].position.x = -1.7 + sin(b * .4) * .7
	lamps[1].position.x = 1.7 - sin(b * .4) * .7
	lamps[2].light_energy = 2.6 if sg.begins_with("tape_") else 0.0
	lamps[3].light_energy = front
	set_.tick(dt, t, key_e, show, b)
	# kamera
	var ct := t - cut_t
	var yaw: float = cut.get("yaw", 0.0) + cut.get("spin", 0.0) * ct
	var d: float = maxf(.5, cut.get("d", 3.0) * (1.0 - cut.get("dolly", 0.0) * minf(ct, 6.0) * .35))
	var tg := Vector3(cut.get("x", 0.0), cut.get("y", 1.0), 0)
	cam.position = tg + Vector3(sin(yaw) * d, cut.get("h", 0.0), cos(yaw) * d)
	cam.look_at(tg)
	for k in u_to:
		u[k] = move_toward(u[k], u_to[k][0], u_to[k][1] * dt)
	mat.set_shader_parameter("amt", u.amt)
	mat.set_shader_parameter("pull", u.pull if not hidden else 0.0)
	mat.set_shader_parameter("inv", u.inv)
	mat.set_shader_parameter("glitch", clampf(gl * 4.0, 0.0, 1.0))
	if u.amt > 0.0:
		var hx := _head_xf(sec if sec.n.visible else act)
		var sz := Vector2(vp.size)
		var p := []
		for q in act.pts: p.append(cam.unproject_position(hx * q) / sz)
		var dist: float = cam.position.distance_to(hx * act.pts[2])
		var pm := 1.0 / (2.0 * dist * tan(deg_to_rad(cam.fov * .5)))
		var asp := sz.x / sz.y
		mat.set_shader_parameter("face", p[2])
		mat.set_shader_parameter("asp", asp)
		mat.set_shader_parameter("r", c.face[3] * pm)
		mat.set_shader_parameter("er", c.eyes[0][3] * pm)
		mat.set_shader_parameter("e0", (p[0] - p[2]) * Vector2(asp, 1))
		mat.set_shader_parameter("e1", (p[1] - p[2]) * Vector2(asp, 1))

# ------------------------------------------------------------------ grafika kazety
func draw(h) -> void:
	var W: float = h.HW
	var H: float = h.HH
	if gl > 0.0:
		h.noise(.35)
	if not card.is_empty():
		_card(h, W, H)
	var q := sung()
	if q[0] >= 0 and (card.is_empty() or card.k == "name"):
		_lyrics(h, W, H, q)
	if card.is_empty():
		if osd != "" and (osd_t < 4.0 or int(t * 2) % 2 == 0):
			h.txt(osd + " ▶", 46, 66, 30, "#ffffff")
		if sg.begins_with("tape_"):
			h.txt("SP  0:%02d:%02d" % [int(sg_t) / 60, int(sg_t) % 60], 46, H - 40, 24, "#ffffff")
		elif sg.begins_with("unc_"):
			h.txt("AM 3:33", 46, H - 74, 26, "#ffffff")
			h.txt(c.osd, 46, H - 40, 26, "#ffffff")
		if last_on:
			h.txt(c.last, W / 2, H - 96, 32, "#ffffff", "center")
	if fade > 0.0:
		h.rect(0, 0, W, H, Color(0, 0, 0, fade))
	h.big_btn(W - 190, 20, 170, 42, "SKIP ▶▶", "tskip", func(): done = true, true, 17, true)

func _lyrics(h, W: float, H: float, q: Array) -> void:
	var ws: Array = Array(String((c.song.v + c.song.c)[q[0]]).split(" "))
	var full := ""
	for w in ws: full += w.left(-1) + " "
	var x: float = W / 2 - h.tw(full, 32) / 2
	h.rect(x - 22, H - 122, h.tw(full, 32) + 36, 50, Color(0, 0, 0, .55))
	h.game.extra.cs_song(h, full, H - 48)
	var b := 0
	for w in ws:
		var s: String = w.left(-1) + " "
		var hot: bool = q[1] >= b
		h.txt(s, x, H - 87 - (6 if hot and q[1] < b + int(w.right(1)) else 0), 32, "#ffe46b" if hot else "#ffffff")
		x += h.tw(s, 32)
		b += int(w.right(1))

func _fit(h, s: String, mx: float, sz: float) -> float:
	while h.tw(s, sz) > mx and sz > 20: sz -= 2
	return sz

func _quad(h, p: Array, col) -> void:
	h.draw_colored_polygon(PackedVector2Array(p), h.C(col))

func _card(h, W: float, H: float) -> void:
	var ct := t - card_t
	match card.k:
		"static":
			h.rect(0, 0, W, H, "#101014")
			h.noise(1.0)
			for i in 10: h.rect(0, randf() * H, W, 2 + randf() * 26, Color(1, 1, 1, randf() * .4))
		"blue":
			h.rect(0, 0, W, H, "#1420c8")
			h.txt("STOP", 60, 90, 40, "#ffffff")
		"bars":
			var cs := ["#c0c0c0", "#c0c000", "#00c0c0", "#00c000", "#c000c0", "#c00000", "#0000c0"]
			for i in 7: h.rect(W * i / 7.0, 0, W / 7.0 + 1, H * .72, cs[i])
			h.rect(0, H * .72, W, H * .28, "#101014")
			h.rect(W / 2 - 230, H * .38, 460, 84, "#101014")
			h.txt("PLEASE STAND BY", W / 2, H * .38 + 54, 36, "#ffffff", "center")
		"title":
			var col := Color(c.col)
			h.rect(0, 0, W, H, "#0c0a18")
			for i in 14: h.rect(0, H * .5 + 6 + i * i * 2.2, W, 2, Color(col, .55 - i * .03))
			_quad(h, [Vector2(0, H * .27), Vector2(W, H * .20), Vector2(W, H * .60), Vector2(0, H * .67)], col)
			_quad(h, [Vector2(0, H * .29), Vector2(W, H * .22), Vector2(W, H * .58), Vector2(0, H * .65)], Color("#140f26"))
			h.txt(Set.LABEL[c.set], W / 2, H * .15, 30, "#ffffff", "center")
			h.txt("TAPE No. %d" % int(c.no), W / 2, H * .36, 28, c.col, "center")
			var sz := _fit(h, c.name, W * .86, 100.0)
			h.txt(c.name, W / 2 + 5, H * .52 + 5, sz, c.col, "center")
			h.txt(c.name, W / 2, H * .52, sz, "#ffffff", "center")
			h.txt("BE KIND, PLEASE REWIND", W / 2, H * .86, 22, "#c8c0e0", "center")
		"name":
			var k: float = 1.0 - pow(1.0 - clampf(ct / .45, 0, 1), 3)
			var x0: float = lerpf(-W * .7, 0, k)
			_quad(h, [Vector2(x0, 0), Vector2(x0 + W * .60, 0), Vector2(x0 + W * .47, H), Vector2(x0, H)], Color(c.col))
			_quad(h, [Vector2(x0, 0), Vector2(x0 + W * .585, 0), Vector2(x0 + W * .455, H), Vector2(x0, H)], Color(.05, .03, .10, .94))
			_quad(h, [Vector2(x0, 150), Vector2(x0 + W * .553, 150), Vector2(x0 + W * .528, 262), Vector2(x0, 262)], Color(c.col))
			var sz := _fit(h, c.name, W * .46, 100.0)
			h.txt("STARRING", x0 + 56, 132, 26, c.col2)
			h.txt(c.name, x0 + 60, 206 + sz * .36 + 4, sz, "#140f26")
			h.txt(c.name, x0 + 54, 206 + sz * .36, sz, "#ffffff")
			h.txt(c.role, x0 + 56, 304, _fit(h, c.role, W * .44, 24.0), c.col2)
			for i in c.facts.size():
				var s: String = h.game.extra.cs(c.facts[i])
				h.txt(s.left(int(maxf(0, ct - .7 - i * .55) * 46)), x0 + 56, 354 + i * 34, 21, "#ffffff")
			for i in c.bars.size():
				var y: float = 500.0 + i * 36
				if ct > 2.9 + i * .35:
					h.txt(c.bars[i][0], x0 + 56, y + 19, 20, "#ffffff")
					for j in 5: h.rect(x0 + 200 + j * 46, y, 38, 22, Color(c.col) if j < c.bars[i][1] else Color(1, 1, 1, .14))
		"say":
			h.rect(0, 0, W, H, "#050506")
			var ls: PackedStringArray = h.game.extra.cs(card.s).split("|")
			for i in ls.size(): h.txt(ls[i], W / 2 + randf_range(-.6, .6), H / 2 + (i - (ls.size() - 1) * .5) * 52, 34, Color(.86, .90, .84, clampf(ct / .5, 0, 1)), "center")
		"warn":
			h.rect(0, 0, W, H, "#d8d8d0" if int(ct * 14) % 9 else "#8a0c0c")
			h.rect(30, 30, W - 60, H - 60, "#0a0a0a")
			h.txt("WARNING", W / 2, 230, 92, "#d8d8d0" if int(ct * 3) % 2 == 0 else "#c01818", "center")
			var ls: PackedStringArray = h.game.extra.cs(card.s).split("\n")
			for i in ls.size(): h.txt(ls[i], W / 2, 370 + i * 62, 42, "#d8d8d0", "center")
