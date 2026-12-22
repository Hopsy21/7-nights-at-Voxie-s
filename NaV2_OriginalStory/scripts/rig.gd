extends RefCounted
## Procedurální animace pro všechny podoby animatroniků (endoskeleton / opravený / zničený):
## klouby najde podle názvu uzlu nebo kosti a hýbe jimi přes pose(anim, t). Animace: idle, walk, scare, dance.
var root: Node3D
var kind := ""
var J := {}        # role → [Node3D nebo Skeleton3D, kost, klidová rotace]
const ROLES := {
	"cocoa_endo": {"head": "head", "earL": "earL", "earR": "earR", "armL": "armUL", "armR": "armUR", "elbL": "armDL", "elbR": "armDR", "legL": "legUL", "legR": "legUR", "kneL": "legDL", "kneR": "legDR", "body": "body"},
	"squirm": {"head": "head", "tail": "tail", "armL": "armUL", "armR": "armUR", "elbL": "armDL", "elbR": "armDR", "legL": "legFL", "legR": "legFR", "bakL": "legBL", "bakR": "legBR", "body": "body"},
	"pre_voxie": {"head": "head", "armL": "armL1", "armR": "armR1", "elbL": "armL2", "elbR": "armR2", "legL": "legL1", "legR": "legR1", "kneL": "legL2", "kneR": "legR2", "body": "chest"},
	"pre_cocoa": {"head": "Bone_013_16", "armL": "Bone_009_l_20", "armR": "Bone_009_r_7", "elbL": "Bone_010_l_19", "elbR": "Bone_010_r_6", "legL": "Bone_002_l_26", "legR": "Bone_002_r_3", "kneL": "Bone_003_l_25", "kneR": "Bone_003_r_2", "earL": "Bone_015_l_15", "earR": "Bone_015_r_11", "body": "Bone_006_22"},
	"pre_squirm": {"head": "head_jnt_34", "armL": "L_arm_jnt_27", "armR": "R_arm_jnt_31", "elbL": "L_elbow_jnt_26", "elbR": "R_elbow_jnt_30", "legL": "L_Front_leg_jnt_7", "legR": "R_Front_leg_jnt_11", "bakL": "L_Back_leg_jnt_21", "bakR": "R_Back_leg_jnt_15", "tail": "tail_end_jnt_16", "body": "torso_jnt_36"},
}
func _init(model: Node3D, k: String) -> void:
	root = model
	kind = k
	var sk: Skeleton3D = null
	for n in model.find_children("*", "Skeleton3D", true, false):
		sk = n
	var B := Basis.IDENTITY       # natočení kostry vůči modelu
	var up: Node = sk
	while up and up != model:
		B = (up as Node3D).basis.orthonormalized() * B
		up = up.get_parent()
	var bq := B.get_rotation_quaternion()
	for r in ROLES[k]:
		var nm: String = ROLES[k][r]
		if sk:
			var b = sk.find_bone(nm)
			if b >= 0:
				J[r] = [sk, b, sk.get_bone_rest(b).basis.get_rotation_quaternion(), bq * sk.get_bone_global_rest(b).basis.get_rotation_quaternion()]
		else:
			var nd = model.find_child(nm, true, false)
			if nd:
				J[r] = [nd, -1, (nd as Node3D).quaternion]

## změří model a postaví ho na zem, vysoký h metrů (musí jít volat i mimo strom)
static func fit(m: Node3D, h: float) -> void:
	var a := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var n: Node = mi
		while n and n != m.get_parent():
			if n is Node3D and not (n is Skeleton3D and false): x = (n as Node3D).transform * x
			if n == m: break
			n = n.get_parent()
		var b: AABB = x * (mi as MeshInstance3D).get_aabb()
		a = b if first else a.merge(b)
		first = false
	var f := h / a.size.y
	m.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * f), Vector3(-(a.position.x + a.size.x / 2) * f, -a.position.y * f, -(a.position.z + a.size.z / 2) * f)) * m.transform

## otočí kloub o Eulerovy úhly v osách modelu (ne v osách kosti)
func rot(r: String, e: Vector3) -> void:
	if not J.has(r): return
	var j = J[r]
	var q = Quaternion.from_euler(e)
	if j[1] >= 0:
		j[0].set_bone_pose_rotation(j[1], j[2] * (j[3].inverse() * q * j[3]))
	else:
		j[0].quaternion = q * j[2]

## vrací posun celého těla (výška, náklon vpřed, výpad)
func pose(a: String, t: float) -> Dictionary:
	var sq := J.has("bakL")
	var Tp := 1.25 if kind.begins_with("pre_") and kind != "pre_voxie" else 0.0     # z T-pózy ruce dolů
	var o := {"y": 0.0, "pitch": 0.0, "roll": 0.0, "z": 0.0}
	match a:
		"idle":
			rot("body", Vector3(sin(t * 1.9) * 0.025, 0, sin(t * 0.9) * 0.02))
			var tw = 1.0 if fmod(t, 2.3) < 0.12 else 0.0
			rot("head", Vector3(sin(t * 1.3) * 0.05, sin(t * 0.8) * 0.38, sin(t * 1.1) * 0.06 + tw * 0.14))
			for s in ["L", "R"]:
				var g = 1.0 if s == "L" else -1.0
				rot("arm" + s, Vector3(sin(t * 1.5 + g) * 0.08, 0, -g * Tp + sin(t * 1.9) * 0.04))
				rot("elb" + s, Vector3(-0.2 + sin(t * 1.7 + g) * 0.08, 0, 0))
				rot("ear" + s, Vector3(sin(t * 1.6 + g) * 0.05, 0, g * 0.03))
				for l in ["leg", "kne", "bak"]: rot(l + s, Vector3.ZERO)
			rot("tail", Vector3(sin(t * 1.2) * 0.08, sin(t * 2.2) * 0.22, 0))
		"walk":
			var w = t * 7.0
			o.y = absf(sin(w)) * (0.035 if sq else 0.05)
			o.roll = sin(w) * 0.05
			o.pitch = 0.05
			rot("body", Vector3(0.06, sin(w) * 0.08, 0))
			rot("head", Vector3(-0.05 + absf(sin(w)) * 0.07, -sin(w) * 0.08, -sin(w) * 0.07))
			for s in ["L", "R"]:
				var g = 1.0 if s == "L" else -1.0
				var k = sin(w) * g
				rot("leg" + s, Vector3(-k * (0.4 if sq else 0.6), 0, 0))
				rot("bak" + s, Vector3(k * 0.4, 0, 0))
				rot("kne" + s, Vector3(maxf(0.0, -cos(w) * g) * 0.75, 0, 0))
				rot("arm" + s, Vector3(k * 0.55, 0, -g * Tp))
				rot("elb" + s, Vector3(-0.35 - maxf(0, -k) * 0.35, 0, 0))
				rot("ear" + s, Vector3(sin(w * 2.0) * 0.09, 0, g * 0.04))
			rot("tail", Vector3(sin(w * 2.0) * 0.12, sin(w) * 0.3, 0))
		"dance":
			var w = t * PI * 2.0
			o.y = absf(sin(w)) * 0.06
			o.roll = sin(w) * 0.05
			rot("body", Vector3(0, sin(w) * 0.16, sin(w) * 0.05))
			rot("head", Vector3(absf(sin(w)) * 0.12, 0, sin(w) * 0.2))
			for s in ["L", "R"]:
				var g = 1.0 if s == "L" else -1.0
				rot("arm" + s, Vector3(-0.3 - maxf(0, sin(w) * g) * 1.5, 0, -g * Tp * 0.75))
				rot("elb" + s, Vector3(-0.7 - 0.3 * sin(w * 2.0), 0, 0))
				rot("ear" + s, Vector3(absf(sin(w)) * 0.12, 0, 0))
				for l in ["leg", "bak", "kne"]: rot(l + s, Vector3(maxf(0, sin(w) * g) * (0.3 if l == "kne" else -0.18), 0, 0))
			rot("tail", Vector3(0, sin(w) * 0.4, 0))
		"scare":
			var k = 1.0 - exp(-t * 11.0)
			var sh = sin(t * 71.0) * 0.6 + sin(t * 47.0) * 0.4
			o.z = k
			o.pitch = 0.3 * k + sh * 0.02
			o.roll = sh * 0.05 * k
			rot("body", Vector3(0.2 * k, sh * 0.05, 0))
			rot("head", Vector3(-0.72 * k + sh * 0.06, sh * 0.08, 0.16 * k + sin(t * 59.0) * 0.07))
			for s in ["L", "R"]:
				var g = 1.0 if s == "L" else -1.0
				rot("arm" + s, Vector3(-1.75 * k + sin(t * 40.0 + g) * 0.08, -g * 0.3 * k, -g * Tp * (1.0 - 0.8 * k) + g * 0.15 * k))
				rot("elb" + s, Vector3(-0.45 * k, 0, 0))
				rot("ear" + s, Vector3(-0.2 * k + sh * 0.08, 0, g * 0.18 * k))
				rot("leg" + s, Vector3(-0.35 * g * k, 0, 0))
				rot("bak" + s, Vector3(0.3 * k, 0, 0))
				rot("kne" + s, Vector3(0.25 * k, 0, 0))
			rot("tail", Vector3(-0.4 * k, sh * 0.3, 0))
	return o
