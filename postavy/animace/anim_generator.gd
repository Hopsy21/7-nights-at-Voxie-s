extends Node3D
const OUT = "/tmp/claude-0/s/828822512574/sq2/"
const D = PI / 180.0
var sk: Skeleton3D
var C := {}   # character config
var cur := {} # bone -> Quaternion (skeleton-space, parent-relative carried)
var off := Vector3.ZERO

func q(axis: Vector3, deg: float) -> Quaternion: return Quaternion(axis, deg * D)
func rot(b: int, qq: Quaternion): cur[b] = qq * cur.get(b, Quaternion.IDENTITY)
func pitch(b, deg): rot(b, q(Vector3.RIGHT, C.fw * deg))          # + tilts up-pointing bones forward
func roll(b, deg): rot(b, q(Vector3.BACK, deg))
func yaw(b, deg): rot(b, q(Vector3.UP, deg))
func arm_down(b, s, deg): rot(b, q(Vector3.BACK, -s * deg))
func arm_fwd(b, s, deg): rot(b, q(Vector3.UP, -s * C.fw * deg))
func leg_fwd(b, deg): pitch(b, -deg)

func apply_pose():
	# accumulate rotations down the hierarchy, then write local rotations
	var acc := {}; var g := {}
	for i in sk.get_bone_count():
		var p = sk.get_bone_parent(i)
		var a: Quaternion = (acc[p] if p >= 0 else Quaternion.IDENTITY) * cur.get(i, Quaternion.IDENTITY)
		acc[i] = a
		var rg: Transform3D = sk.get_bone_global_rest(i)
		var org: Vector3
		if p >= 0: org = g[p] * sk.get_bone_rest(i).origin
		else: org = rg.origin
		if i == C.root: org += off
		var gt = Transform3D(Basis(a) * rg.basis, org)
		g[i] = gt
		var loc: Transform3D = (g[p].affine_inverse() * gt) if p >= 0 else gt
		sk.set_bone_pose_rotation(i, loc.basis.get_rotation_quaternion())
		sk.set_bone_pose_position(i, loc.origin)

# ---------------- poses ----------------
func base_arms(k, t):
	var w = TAU / k.dur
	for sd in [["armR", C.sR], ["armL", -C.sR]]:
		var A = C[sd[0]]; var s = sd[1]
		arm_down(A[0], s, 68 + 3 * sin(w * t)); arm_fwd(A[0], s, 8)
		arm_down(A[1], s, 8); arm_fwd(A[1], s, 22)

func idle(t, k):
	var w = TAU / k.dur
	pitch(C.chest, 3 * sin(w * t)); roll(C.head, 4 * sin(w * t + 1)); pitch(C.head, 2 * sin(w * 2 * t))
	off.y = 0.03 * sin(w * 2 * t)
	base_arms(k, t)
	for e in C.ears: roll(e, 5 * sin(w * 2 * t + e))
	yaw(C.tail, 15 * sin(w * t))

func wave(t, k):
	var w = TAU / k.dur
	idle(t, k); cur.erase(C.armR[0]); cur.erase(C.armR[1])
	var s = C.sR
	arm_down(C.armR[0], s, -10); arm_fwd(C.armR[0], s, 10)
	arm_down(C.armR[1], s, -40)
	roll(C.armR[1], s * 25 * sin(w * 2 * t))
	roll(C.armR[2], s * 15 * sin(w * 2 * t - 0.6))
	roll(C.head, -s * 8)

func talk(t, k):
	var w = TAU / k.dur
	idle(t, k); cur.erase(C.armR[0]); cur.erase(C.armR[1])
	var s = C.sR
	arm_down(C.armR[0], s, 50 + 8 * sin(w * 2 * t)); arm_fwd(C.armR[0], s, 40)
	arm_fwd(C.armR[1], s, 45 + 15 * sin(w * 3 * t))
	arm_down(C.armR[2], s, -20 * sin(w * 3 * t))
	pitch(C.head, 6 * sin(w * 6 * t)); yaw(C.head, 10 * sin(w * t))
	pitch(C.chest, 3 * sin(w * 3 * t))

func sit(t, k):
	var w = TAU / k.dur
	if C.quad:
		pitch(C.mid, -32); pitch(C.torso, -18); pitch(C.head, 10)
		for L in C.backlegs: leg_fwd(L[0], 55); leg_fwd(L[1], -95); leg_fwd(L[2], 40)
		for L in C.frontlegs: leg_fwd(L[0], 8)
		off = Vector3(0, -0.15, 0)
	else:
		for L in C.legs: leg_fwd(L[0], 88); leg_fwd(L[1], -88)
		pitch(C.spine, -4)
		off = Vector3(0, -C.sitdrop, 0)
	pitch(C.chest, 2.5 * sin(w * t)); roll(C.head, 6 * sin(w * t))
	for sd in [["armR", C.sR], ["armL", -C.sR]]:
		var A = C[sd[0]]; var s = sd[1]
		arm_down(A[0], s, 65); arm_fwd(A[0], s, 35); arm_fwd(A[1], s, 40)
	for e in C.ears: roll(e, 4 * sin(w * t + e))
	yaw(C.tail, 20 * sin(w * t))

func ready(t, k):
	var w = TAU / k.dur
	var j = sin(t * 47.0) * 1.5 + sin(t * 31.0)
	if C.quad:
		for L in C.frontlegs + C.backlegs: leg_fwd(L[0], -25); leg_fwd(L[1], 45); leg_fwd(L[2], -20)
		off = Vector3(0, -0.35, 0)
		pitch(C.torso, 25)
		rot(C.tail, q(Vector3.RIGHT, -C.fw * 30))
	else:
		for L in C.legs: leg_fwd(L[0], 35); leg_fwd(L[1], -65); leg_fwd(L[2], 30)
		off = Vector3(0, -0.35, 0)
		pitch(C.spine, 18)
	pitch(C.chest, 8 + j); pitch(C.head, -18 + j); roll(C.head, 8 * sin(w * t))
	for sd in [["armR", C.sR], ["armL", -C.sR]]:
		var A = C[sd[0]]; var s = sd[1]
		arm_down(A[0], s, 25 + j); arm_fwd(A[0], s, 55)
		arm_down(A[1], s, -25); arm_fwd(A[1], s, 25)
		arm_down(A[2], s, -30)
	for e in C.ears: pitch(e, -25)

func jumpscare(t, k):
	var p = clamp(t / 0.18, 0.0, 1.0); p = 1.0 - pow(1.0 - p, 3.0)
	var j = sin(t * 61.0) * 3.0 + sin(t * 43.0) * 2.0
	var hold = {}
	# start from ready crouch, lunge forward & up
	if C.quad:
		for L in C.frontlegs: leg_fwd(L[0], lerp(-25.0, 35.0, p)); leg_fwd(L[1], lerp(45.0, 0.0, p))
		for L in C.backlegs: leg_fwd(L[0], lerp(-25.0, -10.0, p)); leg_fwd(L[1], lerp(45.0, 10.0, p))
		pitch(C.torso, lerp(25.0, -20.0, p))
		rot(C.tail, q(Vector3.RIGHT, -C.fw * 45))
	else:
		for L in C.legs: leg_fwd(L[0], lerp(35.0, 5.0, p)); leg_fwd(L[1], lerp(-65.0, -10.0, p))
		pitch(C.spine, lerp(18.0, 25.0, p))
	off = Vector3(0, lerp(-0.35, 0.25, p), C.fw * lerp(0.0, C.lunge, p))
	pitch(C.chest, lerp(8.0, 15.0, p) + j); pitch(C.head, lerp(-18.0, -30.0, p) + j); roll(C.head, j * 1.5)
	for sd in [["armR", C.sR], ["armL", -C.sR]]:
		var A = C[sd[0]]; var s = sd[1]
		arm_down(A[0], s, lerp(25.0, -25.0, p) + j); arm_fwd(A[0], s, lerp(55.0, 35.0, p))
		arm_down(A[1], s, lerp(-25.0, -30.0, p)); arm_fwd(A[1], s, lerp(25.0, 15.0, p))
		arm_down(A[2], s, -35)
	for e in C.ears: pitch(e, lerp(-25.0, -40.0, p))

func perform(t, k):
	# vystoupení na pódiu: Squirm hraje na kytaru, Cocoa tančí a mává mrkví
	var w = TAU / k.dur
	var b = sin(w * 2 * t)           # beat (2 doby za cyklus)
	var sw = sin(w * t)              # houpání L/P
	if C.quad:
		off = Vector3(0, -0.06 + 0.07 * abs(b), 0)
		pitch(C.torso, -8 + 4 * b); roll(C.torso, 4 * sw)
		for i in C.frontlegs.size():
			var L = C.frontlegs[i]; var ph = max(0.0, sin(w * 2 * t + i * PI))
			leg_fwd(L[0], 14 * ph); leg_fwd(L[1], -18 * ph)
		for i in C.backlegs.size():
			var L = C.backlegs[i]; leg_fwd(L[0], 6 * sin(w * 2 * t + i * PI))
		yaw(C.tail, 25 * sw)
		roll(C.chest, -3 * sw); pitch(C.head, 14 * b); roll(C.head, 9 * sw)
		# brnkací ruka (dolů ke kytaře, rychlé brnkání)
		var s = C.sR; var A = C.armR
		arm_down(A[0], s, 58); arm_fwd(A[0], s, 38)
		arm_fwd(A[1], s, 55); arm_down(A[1], s, 8 + 14 * sin(w * 8 * t))
		roll(A[2], s * 25 * sin(w * 8 * t))
		# hmatníková ruka (přes tělo nahoru ke krku kytary)
		var s2 = -C.sR; var B = C.armL
		arm_down(B[0], s2, 35 + 4 * sw); arm_fwd(B[0], s2, 50)
		arm_fwd(B[1], s2, 65); arm_down(B[1], s2, -10)
		roll(B[2], s2 * 10 * sin(w * 4 * t))
	else:
		off = Vector3(0.1 * sw, -0.12 + 0.12 * abs(b), 0)
		roll(C.spine, 7 * sw); roll(C.chest, -4 * sw)
		for i in C.legs.size():
			var L = C.legs[i]; var ph = max(0.0, sin(w * t + i * PI))
			leg_fwd(L[0], 30 * ph); leg_fwd(L[1], -50 * ph); leg_fwd(L[2], 18 * ph)
		yaw(C.tail, 25 * sw)
		pitch(C.head, 7 * b); roll(C.head, 12 * sw)
		# obě ruce roztažené od těla, střídavě nahoru (fandění), mrkev nahoře
		var s = -C.sR; var A = C.armL
		var upA = 0.5 + 0.5 * sin(w * t)
		arm_down(A[0], s, lerp(10.0, -40.0, upA)); arm_fwd(A[0], s, 12)
		arm_down(A[1], s, -15); roll(A[2], s * 20 * b)
		var s2 = C.sR; var B = C.armR
		var upB = 1.0 - upA
		arm_down(B[0], s2, lerp(20.0, -25.0, upB)); arm_fwd(B[0], s2, 12)
		arm_down(B[1], s2, -15); roll(B[2], s2 * 20 * b)
	for e in C.ears: roll(e, 12 * sin(w * 2 * t + e))

const ANIMS = [["Perform", 2.0, true], ["Idle", 4.0, true], ["Wave", 2.0, true], ["Sit", 4.0, true], ["Talk", 3.0, true], ["JumpscareReady", 2.0, true], ["Jumpscare", 1.2, false]]

func pose_at(name, t, dur):
	cur = {}; off = Vector3.ZERO
	var k = {"dur": dur}
	match name:
		"Idle": idle(t, k)
		"Wave": wave(t, k)
		"Sit": sit(t, k)
		"Talk": talk(t, k)
		"JumpscareReady": ready(t, k)
		"Jumpscare": jumpscare(t, k)
		"Perform": perform(t, k)
	apply_pose()
	resolve()

func gp(i) -> Vector3: return sk.get_bone_global_pose(i).origin
func inside(pt: Vector3) -> bool:
	for b in C.body:
		var c: Vector3 = gp(b[0]) + b[1]
		if pt.distance_to(c) < b[2] + 0.1: return true
	return false
func chain_hit(pts: Array) -> bool:
	for pt in pts:
		if inside(pt): return true
	return false
func resolve():
	# push arms / ears out of the body volumes so nothing clips
	for it in 40:
		var moved = false
		for sd in [["armR", C.sR], ["armL", -C.sR]]:
			var A = C[sd[0]]; var s = sd[1]
			var e = gp(A[1]); var h = gp(A[2]); var tip = h + (h - e) * C.handlen
			if chain_hit([e, (e + h) * 0.5, h, (h + tip) * 0.5, tip]):
				arm_down(A[0], s, -3); moved = true
				if it > 20: arm_down(A[1], s, -3)
		for ei in C.earchain.size():
			var E = C.ears[ei]; var chain = C.earchain[ei]
			var pts = []
			for b in chain: pts.append(gp(b))
			if chain_hit(pts):
				var sx = signf(gp(E).x); if sx == 0: sx = 1
				rot(E, q(Vector3.BACK, -sx * 3)); moved = true
		if not moved: break
		apply_pose()

func build(root: Node3D) -> AnimationPlayer:
	sk = root.find_children("*", "Skeleton3D", true, false)[0]
	var ap = AnimationPlayer.new(); ap.name = "AnimationPlayer"; root.add_child(ap); ap.owner = root
	var lib = AnimationLibrary.new()
	var path = String(root.get_path_to(sk))
	for a in ANIMS:
		var an = Animation.new(); an.length = a[1]; an.loop_mode = Animation.LOOP_LINEAR if a[2] else Animation.LOOP_NONE
		var tr = {}; var tp = {}
		for i in sk.get_bone_count():
			tr[i] = an.add_track(Animation.TYPE_ROTATION_3D); an.track_set_path(tr[i], path + ":" + sk.get_bone_name(i))
		tp = an.add_track(Animation.TYPE_POSITION_3D); an.track_set_path(tp, path + ":" + sk.get_bone_name(C.root))
		var fps = 30.0; var n = int(a[1] * fps)
		for f in n + 1:
			var t = f / fps
			pose_at(a[0], t, a[1])
			for i in sk.get_bone_count(): an.rotation_track_insert_key(tr[i], t, sk.get_bone_pose_rotation(i))
			an.position_track_insert_key(tp, t, sk.get_bone_pose_position(C.root))
		lib.add_animation(a[0], an)
	ap.add_animation_library("", lib)
	sk.reset_bone_poses()
	return ap

func load_glb(f) -> Node3D:
	var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path(f), s); return d.generate_scene(s)
func tex(f):
	var im = Image.load_from_file(ProjectSettings.globalize_path("res://" + f)); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func own(n: Node):
	for c in n.get_children(): own(c)
	if n != owner_root: n.owner = owner_root
var owner_root: Node

func cocoa_cfg():
	C = {"fw": 1.0, "sR": 1.0, "quad": false, "root": 1, "spine": 6, "chest": 7, "head": 12, "tail": 29,
		"armR": [21, 22, 23], "armL": [8, 9, 10], "legs": [[2, 3, 4], [25, 26, 27]], "ears": [13, 17], "earchain": [[15, 16], [19, 20]], "handlen": 0.6, "body": [[1, Vector3(0, 0.45, -0.45), 0.62], [12, Vector3(0, 1.1, 0), 1.25]], "sitdrop": 0.9, "lunge": 1.4}
func squirm_cfg():
	C = {"fw": -1.0, "sR": 1.0, "quad": true, "root": 2, "torso": 27, "chest": 28, "head": 37, "tail": 22, "mid": 15,
		"armR": [33, 34, 35], "armL": [29, 30, 31], "frontlegs": [[7, 8, 9], [11, 12, 13]], "backlegs": [[17, 18, 19], [23, 24, 25]], "ears": [38, 39], "earchain": [], "handlen": 0.8, "body": [[28, Vector3(0, -0.1, 0), 1.0], [37, Vector3(0, 1.1, 0), 1.15], [15, Vector3(0, 0.1, 0), 1.1]], "lunge": 1.6}

func make_cocoa() -> Node3D:
	var r = load_glb("res://cocoa.glb"); r.name = "Cocoa"
	var face = tex("cocoa_open.png"); var glow = tex("cocoa_open_glow.png")
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		for si in m.mesh.get_surface_count():
			var src = m.mesh.surface_get_material(si)
			if src is StandardMaterial3D:
				var mm: StandardMaterial3D = src.duplicate()
				mm.metallic = 0.12; mm.metallic_specular = 0.45; mm.roughness = 0.5
				mm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED; mm.cull_mode = BaseMaterial3D.CULL_DISABLED
				var nm = String(m.name) + String(m.get_parent().name)
				if mm.albedo_texture and mm.albedo_texture.get_width() == face.get_width() and nm.containsn("head"):
					mm.albedo_texture = face; mm.emission_enabled = true; mm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					mm.emission = Color(1, 1, 1); mm.emission_energy_multiplier = 1.6; mm.emission_texture = glow
				m.mesh.surface_set_material(si, mm)
	return r

func _ready():
	var mode = OS.get_cmdline_user_args()
	var chars = [["cocoa", make_cocoa(), Callable(self, "cocoa_cfg")], ["squirm", load_glb("res://squirm.glb"), Callable(self, "squirm_cfg")]]
	var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color(0.08, 0.06, 0.12); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color(0.6, 0.6, 0.7); add_child(e)
	var l = DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.6, 0.6, 0)
	var cam = Camera3D.new(); add_child(cam)
	for ch in chars:
		ch[2].call()
		var r: Node3D = ch[1]; owner_root = r; own(r)
		var ap = build(r)
		var d = GLTFDocument.new(); var s = GLTFState.new(); d.append_from_scene(r, s); d.write_to_filesystem(s, OUT + ch[0] + "_animace.glb")
		# contact sheet: 6 copies, each frozen at a representative time
		var times = {"Perform": 0.3, "Idle": 1.0, "Wave": 0.5, "Sit": 1.0, "Talk": 0.7, "JumpscareReady": 0.6, "Jumpscare": 0.5}
		var holder = Node3D.new(); add_child(holder)
		var aabb = AABB()
		for i in ANIMS.size():
			var c: Node3D = r.duplicate(); holder.add_child(c)
			var cap: AnimationPlayer = c.get_node("AnimationPlayer")
			var nm = ANIMS[i][0]
			cap.play(nm); cap.seek(times[nm], true); cap.pause()
			c.position = Vector3((i % 4) * 7.0, -(i / 4) * 8.0, 0)
			var yr = (0.0 if OS.get_environment("FRONT") != "" else -0.45) if C.fw > 0 else 0.45
			c.rotation.y = yr
			var lb = Label3D.new(); lb.text = nm; lb.font_size = 160; lb.position = c.position + Vector3(0, -3.6 if C.fw > 0 else -0.6, 2); lb.modulate = Color(1, 0.9, 0.5); holder.add_child(lb)
		holder.position = Vector3(-10.5, 2.5 if ch[0] == "cocoa" else 0.2, 0)
		cam.position = Vector3(0, -1.5, 30); cam.fov = 46; cam.look_at(Vector3(0, -1.5, 0))
		for f in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OUT + ch[0] + "_pozy.png")
		holder.queue_free(); await get_tree().process_frame
	get_tree().quit()
