extends Node3D
## Prototyp: Voxie, Cocoa a Squirm spolu na pódiu + VHS záznam + ukázka assetů, animací a postav.
## Spuštění s nahráváním videa:
##   godot --path . --rendering-driver opengl3 --resolution 640x480 --write-movie out.avi --fixed-fps 30

const T_END := 68.0
const BPM := 120.0
var t := 0.0
var cam: Camera3D
var env: Environment
var vox: Node3D
var vox_ap: AnimationPlayer
var coc_ap: AnimationPlayer
var sq_ap: AnimationPlayer
var spots := []
var lbl_title: Label
var lbl_sub: Label
var lbl_tc: Label
var lbl_play: Label
var vhs_mat: ShaderMaterial
var turn: Node3D
var turn_items := []
var anim_set := []   # [ap, name_map] for animation showcase
var char_turn := []
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- helpers
func load_glb(f: String) -> Node3D:
	var d = GLTFDocument.new(); var s = GLTFState.new()
	d.append_from_file(ProjectSettings.globalize_path("res://assets/" + f), s)
	return d.generate_scene(s)

func mat(c: Color, rough := 0.5, met := 0.0, emis := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = met
	if emis > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emis
	return m

func box(size: Vector3, m: Material, pos: Vector3, parent: Node = self) -> MeshInstance3D:
	var b = BoxMesh.new(); b.size = size; b.material = m
	var mi = MeshInstance3D.new(); mi.mesh = b; mi.position = pos; parent.add_child(mi); return mi

func cylm(r: float, h: float, m: Material, pos: Vector3, parent: Node = self, seg := 32) -> MeshInstance3D:
	var c = CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = h; c.material = m; c.radial_segments = seg
	var mi = MeshInstance3D.new(); mi.mesh = c; mi.position = pos; parent.add_child(mi); return mi

func aabb_of(n: Node3D) -> AABB:
	var out := AABB(); var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.global_transform * mi.get_aabb()
		if first: out = a; first = false
		else: out = out.merge(a)
	return out

# put node on floor at y, centered at x/z, scaled to height h
func place(n: Node3D, pos: Vector3, h: float, ry := 0.0):
	n.scale = Vector3.ONE; n.position = Vector3.ZERO; n.rotation = Vector3.ZERO
	var a = aabb_of(n); var k = h / max(a.size.y, 0.001)
	n.scale = Vector3.ONE * k
	a = aabb_of(n)
	n.position = pos - Vector3(a.get_center().x, a.position.y, a.get_center().z)
	n.rotation.y = ry

func polish_vox(n: Node3D):
	# stejně jako ve hře (NaV1 _polish): lesklý plast + metalness, zelené svítící oči
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var src = mi.get_active_material(si)
			if src is StandardMaterial3D:
				var p: StandardMaterial3D = src.duplicate()
				p.roughness = 0.2; p.metallic = 0.25; p.clearcoat_enabled = true; p.clearcoat = 1.0; p.clearcoat_roughness = 0.1
				p.cull_mode = BaseMaterial3D.CULL_DISABLED
				mi.set_surface_override_material(si, p)
	for e in n.find_children("VoxEye*", "Node3D", true, false):
		var mi: MeshInstance3D = e if e is MeshInstance3D else e.find_children("*", "MeshInstance3D", true, false)[0]
		var m = StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.25, 1.0, 0.35)
		m.emission_enabled = true; m.emission = Color(0.25, 1.0, 0.35); m.emission_energy_multiplier = 3.0
		for si in mi.mesh.get_surface_count(): mi.set_surface_override_material(si, m)
	var head = n.find_child("head", true, false)
	if head:
		var l = OmniLight3D.new(); l.light_color = Color(0.25, 1.0, 0.35); l.omni_range = 1.2; l.light_energy = 1.5
		head.add_child(l); l.position = Vector3(0, 0.44, 0.5)

func anim_player(n: Node) -> AnimationPlayer:
	var l = n.find_children("*", "AnimationPlayer", true, false)
	return l[0] if l.size() else null

# ---------------------------------------------------------------- Voxie animations (node rig)
const VX_NODES := ["hips", "chest", "head", "ear", "ear2", "armR1", "armR2", "armL1", "armL2", "legR1", "legR2", "legL1", "legL2"]
func vox_pose(anim: String, tt: float) -> Dictionary:
	var p := {}; for n in VX_NODES: p[n] = Vector3.ZERO
	var b = tt * BPM / 60.0 * TAU      # one beat = one cycle
	var hy := 0.0
	match anim:
		"Idle":
			p["chest"] = Vector3(0.03 * sin(tt * 1.6), 0, 0)
			p["head"] = Vector3(0.05 * sin(tt * 0.9), 0.15 * sin(tt * 0.5), 0.04 * sin(tt * 0.7))
			p["armR1"] = Vector3(0, 0, -0.12 - 0.03 * sin(tt * 1.6)); p["armL1"] = Vector3(0, 0, 0.12 + 0.03 * sin(tt * 1.6))
			p["armR2"] = Vector3(-0.2, 0, 0); p["armL2"] = Vector3(-0.2, 0, 0)
			p["ear"] = Vector3(0, 0, 0.06 * sin(tt * 2.0)); p["ear2"] = Vector3(0, 0, -0.06 * sin(tt * 2.0 + 0.5))
			hy = 0.01 * sin(tt * 1.6)
		"Sing":
			hy = 0.035 * abs(sin(b * 0.5))
			p["hips"] = Vector3(0, 0.12 * sin(b * 0.25), 0.07 * sin(b * 0.5))
			p["chest"] = Vector3(0.06 + 0.05 * sin(b), 0, -0.05 * sin(b * 0.5))
			p["head"] = Vector3(-0.18 + 0.12 * sin(b), 0.1 * sin(b * 0.25), 0.12 * sin(b * 0.5))
			# right hand holds the mic in front of the mouth
			p["armR1"] = Vector3(-1.25 + 0.05 * sin(b), 0.0, 0.35)
			p["armR2"] = Vector3(-1.35, 0, 0)
			# left arm pumps / reaches to the crowd
			var up = 0.5 + 0.5 * sin(b * 0.25)
			p["armL1"] = Vector3(-0.6 * up, 0, 1.2 + 1.0 * up + 0.15 * sin(b))
			p["armL2"] = Vector3(-0.3 - 0.4 * (1.0 - up), 0, 0)
			p["legR1"] = Vector3(-0.18 * max(0.0, sin(b)), 0, 0); p["legR2"] = Vector3(0.3 * max(0.0, sin(b)), 0, 0)
			p["legL1"] = Vector3(0, 0, 0.05 * sin(b * 0.5))
			p["ear"] = Vector3(0, 0, 0.18 * sin(b)); p["ear2"] = Vector3(0, 0, -0.18 * sin(b + 0.6))
		"Wave":
			p["armR1"] = Vector3(0, 0, -2.6); p["armR2"] = Vector3(0, 0, -0.35 + 0.45 * sin(tt * 7.0))
			p["armL1"] = Vector3(0, 0, 0.15); p["head"] = Vector3(0, 0, 0.15 + 0.05 * sin(tt * 3.5))
			p["chest"] = Vector3(0, 0, -0.06)
			p["ear"] = Vector3(0, 0, 0.1 * sin(tt * 7.0)); p["ear2"] = Vector3(0, 0, -0.1 * sin(tt * 7.0))
		# ---- animace podle hry (NaV1 rig.gd: walk, door, broken, lit-twitch, scare) ----
		"Walk":
			var ww = tt * 6.0; var sn = sin(ww)
			p["legR1"] = Vector3(sn * 0.5, 0, 0); p["legL1"] = Vector3(-sn * 0.5, 0, 0)
			p["legR2"] = Vector3(max(0.0, -cos(ww)) * 0.5, 0, 0); p["legL2"] = Vector3(max(0.0, cos(ww)) * 0.5, 0, 0)
			p["armR1"] = Vector3(sn * 0.4, 0, -0.1); p["armL1"] = Vector3(-sn * 0.4, 0, 0.1)
			p["armR2"] = Vector3(-0.2 + sn * 0.2, 0, 0); p["armL2"] = Vector3(-0.2 - sn * 0.2, 0, 0)
			p["head"] = Vector3(0, sn * 0.06, 0); hy = 0.03 * abs(cos(ww))
		"Door":
			# číhá ve dveřích: hlava nakloněná, dívá se dovnitř
			p["head"] = Vector3(0.1 + 0.04 * sin(tt * 0.8), 0.35, 0.3 + 0.05 * sin(tt * 0.8))
			p["chest"] = Vector3(0.08, 0.15, 0.06)
			p["armR1"] = Vector3(-0.15, 0, -0.1); p["armL1"] = Vector3(-0.5, 0, 0.35); p["armL2"] = Vector3(-0.6, 0, 0)
		"Broken":
			var tw = 0.25 * sin(tt * 23.0) if fmod(tt, 1.7) < 0.15 else 0.0
			p["chest"] = Vector3(0.35, 0, 0); p["head"] = Vector3(0.75 + tw, tw, 0.5)
			p["armR1"] = Vector3(0.1, 0, -0.05); p["armL1"] = Vector3(0.1, 0, 0.05)
			p["ear"] = Vector3(0, 0, 0.4); p["ear2"] = Vector3(0, 0, -0.1)
		"Twitch":
			# osvícený baterkou: trhavé škubání hlavou, ruka natažená dopředu
			var st = floor(tt * 8.0)
			var r1 = fmod(sin(st * 12.9898) * 43758.5453, 1.0); var r2 = fmod(sin(st * 78.233) * 12345.678, 1.0); var r3 = fmod(sin(st * 3.17) * 999.1, 1.0)
			p["head"] = Vector3(r1 * 0.8 - 0.4, r2 * 1.4 - 0.7, r3 * 1.0 - 0.5)
			p["armR1"] = Vector3(-1.3, 0, -0.1); p["armR2"] = Vector3(-0.2, 0, 0)
		"Talk":
			p["head"] = Vector3(-0.05 - 0.12 * abs(sin(tt * 9.0)), 0.1 * sin(tt * 0.8), 0.06 * sin(tt * 1.3))
			p["armR1"] = Vector3(-0.6 - 0.15 * sin(tt * 2.0), 0, -0.25); p["armR2"] = Vector3(-0.9, 0, 0)
			p["armL1"] = Vector3(-0.1, 0, 0.12); p["chest"] = Vector3(0.03 * sin(tt * 2.0), 0, 0)
		"Sit":
			# sedí na zemi, nohy natažené dopředu, ruce opřené vedle těla
			hy = -0.62
			p["hips"] = Vector3(0.12, 0, 0)
			p["legR1"] = Vector3(-1.45, 0, -0.08); p["legL1"] = Vector3(-1.45, 0, 0.08)
			p["legR2"] = Vector3(0.25 + 0.05 * sin(tt * 1.5), 0, 0); p["legL2"] = Vector3(0.25 - 0.05 * sin(tt * 1.5), 0, 0)
			p["chest"] = Vector3(-0.15, 0, 0)
			p["armR1"] = Vector3(0.35, 0, -0.35); p["armL1"] = Vector3(0.35, 0, 0.35)
			p["armR2"] = Vector3(-0.15, 0, 0); p["armL2"] = Vector3(-0.15, 0, 0)
			p["head"] = Vector3(0.12 + 0.04 * sin(tt), 0.25 * sin(tt * 0.5), 0.08)
			p["ear"] = Vector3(0, 0, 0.08 * sin(tt * 2.0)); p["ear2"] = Vector3(0, 0, -0.08 * sin(tt * 2.0))
		"JumpscareReady":
			var k = 0.5 + 0.5 * sin(tt * 3.0)
			p["chest"] = Vector3(0.25, 0, 0); p["head"] = Vector3(-0.1, 0, 0.15 * k)
			p["armR1"] = Vector3(-0.9 - 0.2 * k, 0, -0.4); p["armL1"] = Vector3(-0.9 - 0.2 * k, 0, 0.4)
			p["armR2"] = Vector3(-0.5, 0, 0); p["armL2"] = Vector3(-0.5, 0, 0)
			p["legR1"] = Vector3(-0.3, 0, 0); p["legR2"] = Vector3(0.5, 0, 0); p["legL1"] = Vector3(0.2, 0, 0)
			hy = -0.05; p["ear"] = Vector3(0, 0, -0.3); p["ear2"] = Vector3(0, 0, 0.3)
		"Jumpscare":
			var k = clamp(tt / 0.12, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
			var jj = 1.0 - clamp((tt - 0.9) / 0.5, 0.0, 1.0)
			var jaw = 0.0 if tt < 0.12 else (1.0 if sin(tt * 38.0) > -0.2 else 0.35)
			p["armR1"] = Vector3(-1.75 * k, 0, -0.35 * k); p["armL1"] = Vector3(-1.75 * k, 0, 0.35 * k)
			p["armR2"] = Vector3(-0.3 * k, 0, 0); p["armL2"] = Vector3(-0.3 * k, 0, 0)
			p["chest"] = Vector3(0.3 * k, 0, 0)
			p["head"] = Vector3((-0.35 + 0.12 * sin(tt * 41.0) * jj) * k - 0.22 * jaw, 0.15 * sin(tt * 33.0) * jj, 0.25 * sin(tt * 27.0) * jj * k)
			p["ear"] = Vector3(0.3 * sin(tt * 29.0) * jj, 0, 0); p["ear2"] = Vector3(0.3 * sin(tt * 31.0) * jj, 0, 0)
		"Bow":
			var k = clamp(sin(fmod(tt, 3.0) / 3.0 * PI) * 1.6, 0.0, 1.0)
			p["chest"] = Vector3(0.9 * k, 0, 0); p["head"] = Vector3(0.3 * k, 0, 0)
			p["armR1"] = Vector3(-0.3 * k, 0, -0.1); p["armL1"] = Vector3(-0.3 * k, 0, 0.1)
			p["armR2"] = Vector3(-0.8 * k, 0, 0); p["armL2"] = Vector3(-0.2 * k, 0, 0)
			p["legR1"] = Vector3(-0.15 * k, 0, 0); p["legL1"] = Vector3(-0.15 * k, 0, 0)
	p["_hy"] = hy
	return p

func build_vox_anims(v: Node3D) -> AnimationPlayer:
	var ap = AnimationPlayer.new(); ap.name = "AnimationPlayer"; v.add_child(ap); ap.owner = v
	var lib = AnimationLibrary.new()
	var paths := {}
	for n in VX_NODES: paths[n] = v.get_path_to(v.find_child(n, true, false))
	var hips_rest: Vector3 = v.find_child("hips", true, false).position
	for an in [["Idle", 4.0], ["Sing", 8.0], ["Wave", 2.0], ["Bow", 3.0], ["Walk", 2.0944], ["Door", 4.0], ["Broken", 3.4], ["Twitch", 2.0], ["Talk", 3.0], ["Sit", 4.0], ["JumpscareReady", 2.0944], ["Jumpscare", 1.4]]:
		var a = Animation.new(); a.length = an[1]; a.loop_mode = Animation.LOOP_NONE if an[0] == "Jumpscare" else Animation.LOOP_LINEAR
		var tr := {}
		for n in VX_NODES: tr[n] = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(tr[n], paths[n])
		var tp = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, paths["hips"])
		var steps = int(an[1] * 15.0)
		for i in steps + 1:
			var tt = an[1] * i / steps
			var p = vox_pose(an[0], tt)
			for n in VX_NODES: a.rotation_track_insert_key(tr[n], tt, Quaternion.from_euler(p[n]))
			a.position_track_insert_key(tp, tt, hips_rest + Vector3(0, p["_hy"], 0))
		lib.add_animation(an[0], a)
	ap.add_animation_library("", lib)
	return ap

# ---------------------------------------------------------------- stage
func build_stage():
	var wood = mat(Color(0.45, 0.27, 0.14), 0.55); var wood2 = mat(Color(0.36, 0.2, 0.1), 0.6)
	box(Vector3(30, 1.2, 13), wood, Vector3(0, -0.6, 0))
	for i in 15: box(Vector3(0.05, 0.02, 13), wood2, Vector3(-14 + i * 2, 0.005, 0))
	box(Vector3(30.4, 0.3, 0.4), mat(Color(1, 0.8, 0.25), 0.3, 0.7), Vector3(0, -0.15, 6.5))   # gold edge
	# footlights
	for i in 13:
		cylm(0.18, 0.12, mat(Color(1, 0.9, 0.6), 0.3, 0.0, 3.0), Vector3(-12 + i * 2, 0.06, 6.1))
	# floor / audience
	box(Vector3(120, 0.1, 120), mat(Color(0.06, 0.05, 0.08), 0.9), Vector3(0, -1.25, 20))
	# back curtain with folds
	var red = mat(Color(0.55, 0.05, 0.12), 0.75); var red2 = mat(Color(0.42, 0.03, 0.09), 0.8)
	for i in 40:
		cylm(0.42, 20, red if i % 2 == 0 else red2, Vector3(-16 + i * 0.8, 9, -6.3), self, 12)
	# side curtains
	for sx in [-1, 1]:
		for i in 6: cylm(0.5, 20, red if i % 2 == 0 else red2, Vector3(sx * (15.5 + i * 0.25), 9, -4 + i * 1.6), self, 12)
	# top valance + sign
	box(Vector3(34, 2.2, 0.6), red2, Vector3(0, 17.2, -5.5))
	for i in 17:
		var sc = cylm(0.9, 0.5, red, Vector3(-16 + i * 2, 16.0, -5.2), self, 16); sc.rotation.x = PI / 2
	var sign3 = Label3D.new(); sign3.text = "VOXIE'S PARTY"; sign3.font_size = 220; sign3.outline_size = 40
	sign3.modulate = Color(1, 0.85, 0.3); sign3.outline_modulate = Color(0.5, 0.05, 0.2); sign3.position = Vector3(0, 13.2, -6.0)
	sign3.pixel_size = 0.012; add_child(sign3)
	# light bulbs around sign
	for i in 22:
		var a = float(i) / 22 * TAU
		var bm = mat(Color(1, 0.9, 0.5), 0.3, 0.0, 4.0)
		var s = SphereMesh.new(); s.radius = 0.16; s.height = 0.32; s.material = bm
		var mi = MeshInstance3D.new(); mi.mesh = s; mi.position = Vector3(cos(a) * 8.2, 13.3 + sin(a) * 1.7, -5.9); add_child(mi)
	# stars on curtain
	for i in 14:
		var st = Label3D.new(); st.text = "★"; st.font_size = 160; st.pixel_size = 0.01
		st.modulate = [Color(1, 0.85, 0.3), Color(0.4, 1, 0.8), Color(1, 0.45, 0.8)][i % 3]
		st.position = Vector3(rng.randf_range(-14, 14), rng.randf_range(3, 11), -5.7); add_child(st)
	# bunting
	var cols = [Color(1, 0.3, 0.6), Color(0.3, 0.9, 0.7), Color(1, 0.85, 0.2), Color(0.4, 0.6, 1)]
	for row in 2:
		for i in 26:
			var x = -15 + i * 1.2; var y = 17.4 - row * 0.9 - 0.4 * sin(float(i) / 25 * PI)
			var pm = PrismMesh.new(); pm.size = Vector3(0.9, 1.0, 0.04); pm.material = mat(cols[(i + row) % 4], 0.6)
			var mi = MeshInstance3D.new(); mi.mesh = pm; mi.position = Vector3(x, y, -4.5 + row * 2); mi.rotation.z = PI; add_child(mi)
	# speakers
	for sx in [-1, 1]:
		var sp = Node3D.new(); sp.position = Vector3(sx * 13, 0, 3); add_child(sp)
		box(Vector3(2.6, 4.2, 2.0), mat(Color(0.08, 0.08, 0.1), 0.6), Vector3(0, 2.1, 0), sp)
		for k in 2:
			var c = cylm(0.85 - k * 0.35, 0.1, mat(Color(0.2, 0.2, 0.22), 0.4, 0.5), Vector3(0, 1.3 + k * 1.9, 1.02), sp); c.rotation.x = PI / 2
	# balloons
	for i in 10:
		var s = SphereMesh.new(); s.radius = 0.6; s.height = 1.4; s.material = mat(cols[i % 4], 0.25, 0.1)
		var mi = MeshInstance3D.new(); mi.mesh = s; var sx = -1 if i < 5 else 1
		mi.position = Vector3(sx * (11 + (i % 5) * 0.7), 6.5 + (i % 3) * 0.9, -3.5 + (i % 5) * 0.5); add_child(mi)
	# lights
	var key = DirectionalLight3D.new(); key.rotation = Vector3(-0.7, 0.3, 0); key.light_energy = 0.35; key.light_color = Color(0.7, 0.7, 1.0); add_child(key)
	var front = OmniLight3D.new(); front.position = Vector3(0, 8, 14); front.omni_range = 40; front.light_energy = 1.2; front.light_color = Color(1, 0.9, 0.8); add_child(front)
	for i in 5:
		var s = SpotLight3D.new(); s.spot_range = 40; s.spot_angle = 16; s.light_energy = 9
		s.light_color = [Color(1, 0.3, 0.7), Color(0.3, 1, 0.8), Color(1, 0.9, 0.5), Color(0.5, 0.5, 1), Color(1, 0.5, 0.2)][i]
		s.position = Vector3(-12 + i * 6, 19, 8); add_child(s); spots.append(s)
		box(Vector3(0.6, 0.8, 0.6), mat(Color(0.1, 0.1, 0.1)), s.position + Vector3(0, 0.4, 0))
	box(Vector3(32, 0.3, 0.3), mat(Color(0.15, 0.15, 0.17), 0.4, 0.7), Vector3(0, 19.8, 8))

# ---------------------------------------------------------------- showcase areas
func label3d(txt: String, pos: Vector3, size := 90, col := Color(1, 1, 1)) -> Label3D:
	var l = Label3D.new(); l.text = txt; l.font_size = size; l.outline_size = 18; l.pixel_size = 0.01
	l.modulate = col; l.outline_modulate = Color(0.1, 0.02, 0.1); l.position = pos; add_child(l); return l

func build_showcase():
	# assets turntable at x=200
	var base = Node3D.new(); base.position = Vector3(200, 0, 0); add_child(base)
	box(Vector3(60, 0.2, 60), mat(Color(0.12, 0.09, 0.16), 0.8), Vector3(0, -0.1, 0), base)
	cylm(2.2, 0.5, mat(Color(1, 0.4, 0.7), 0.3, 0.2), Vector3(0, 0.25, 0), base, 48)
	cylm(2.35, 0.1, mat(Color(1, 0.85, 0.3), 0.3, 0.8), Vector3(0, 0.52, 0), base, 48)
	box(Vector3(60, 30, 0.2), mat(Color(0.18, 0.12, 0.25), 0.9), Vector3(0, 10, -8), base)
	turn = Node3D.new(); turn.position = Vector3(200, 0.6, 0); add_child(turn)
	var items = [["mikrofon_voxie.glb", 4.2, "MIKROFON", "pro Voxie"], ["kytara_squirm.glb", 3.4, "KYTARA", "pro Squirma"], ["mrkev_cocoa.glb", 2.2, "PLYŠOVÁ MRKEV", "pro Cocou"], ["party_hat.glb", 1.8, "PARTY KLOBOUČEK", "pro Squirma"], ["bow_tie.glb", 1.2, "MOTÝLEK", "pro Cocou"]]
	for it in items:
		var n = load_glb(it[0]); turn.add_child(n)
		place(n, turn.global_position, it[1])
		n.visible = false
		turn_items.append([n, it[2], it[3]])
	var l = OmniLight3D.new(); l.position = Vector3(203, 6, 6); l.omni_range = 30; l.light_energy = 2.0; add_child(l)
	var l2 = OmniLight3D.new(); l2.position = Vector3(195, 3, 4); l2.omni_range = 20; l2.light_energy = 1.0; l2.light_color = Color(1, 0.5, 0.8); add_child(l2)
	# animation showcase at x=400
	var b2 = Node3D.new(); b2.position = Vector3(400, 0, 0); add_child(b2)
	box(Vector3(80, 0.2, 60), mat(Color(0.1, 0.12, 0.16), 0.8), Vector3(0, -0.1, 0), b2)
	box(Vector3(80, 30, 0.2), mat(Color(0.14, 0.16, 0.24), 0.9), Vector3(0, 10, -8), b2)
	for gx in 9: box(Vector3(0.05, 0.02, 60), mat(Color(0.3, 0.9, 0.8), 0.5, 0.0, 1.0), Vector3(-20 + gx * 5, 0.01, 0), b2)
	var c = load_glb("cocoa_animace.glb"); add_child(c); place(c, Vector3(393, 0, 0), 6.0)
	var s = load_glb("squirm_animace.glb"); add_child(s); place(s, Vector3(407, 0, 0), 5.6)
	var v = load_glb("voxie.glb"); polish_vox(v); add_child(v); place(v, Vector3(400, 0, 0), 6.2)
	var vap = build_vox_anims(v)
	anim_set = [[anim_player(c), ["Idle", "Wave", "Talk", "Sit", "JumpscareReady", "Jumpscare"]], [anim_player(s), ["Idle", "Wave", "Talk", "Sit", "JumpscareReady", "Jumpscare"]], [vap, ["Idle", "Wave", "Talk", "Sit", "JumpscareReady", "Jumpscare"]]]
	var l3 = OmniLight3D.new(); l3.position = Vector3(400, 9, 10); l3.omni_range = 40; l3.light_energy = 2.2; add_child(l3)
	# characters lineup at x=600
	var b3 = Node3D.new(); b3.position = Vector3(600, 0, 0); add_child(b3)
	box(Vector3(80, 0.2, 60), mat(Color(0.14, 0.06, 0.12), 0.8), Vector3(0, -0.1, 0), b3)
	box(Vector3(80, 30, 0.2), mat(Color(0.2, 0.08, 0.18), 0.9), Vector3(0, 10, -8), b3)
	var chars = [["voxie.glb", 6.2, Vector3(600, 0, 0)], ["cocoa_animace.glb", 6.0, Vector3(620, 0, 0)], ["squirm_animace.glb", 5.6, Vector3(640, 0, 0)]]
	for ch in chars:
		cylm(3.0, 0.4, mat(Color(1, 0.85, 0.3), 0.3, 0.7), ch[2] + Vector3(0, 0.2, 0), self, 48)
		var n = load_glb(ch[0]); if ch[0] == "voxie.glb": polish_vox(n)
		add_child(n); place(n, ch[2] + Vector3(0, 0.4, 0), ch[1])
		var ap = anim_player(n)
		if ch[0] == "voxie.glb": ap = build_vox_anims(n)
		ap.play("Idle")
		char_turn.append(n)
		var ll = OmniLight3D.new(); ll.position = ch[2] + Vector3(2, 8, 8); ll.omni_range = 25; ll.light_energy = 2.0; add_child(ll)
		var lr = OmniLight3D.new(); lr.position = ch[2] + Vector3(-4, 4, -3); lr.omni_range = 15; lr.light_energy = 1.5; lr.light_color = Color(1, 0.4, 0.8); add_child(lr)

# ---------------------------------------------------------------- overlay
func build_overlay():
	var cl = CanvasLayer.new(); add_child(cl)
	var vhs = ColorRect.new(); vhs.set_anchors_preset(Control.PRESET_FULL_RECT); vhs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh = Shader.new(); sh.code = """
shader_type canvas_item;
uniform float time = 0.0;
uniform float glitch = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233))) * 43758.5453); }
void fragment(){
	vec2 uv = UV;
	float line = step(0.5, fract(uv.y * 240.0)) * 0.13;
	float band = smoothstep(0.0, 0.03, abs(fract(uv.y - time * 0.07) - 0.5) - 0.0) ;
	float bandn = 0.0 * (1.0 - smoothstep(0.0, 0.025, abs(fract(uv.y + time * 0.11) - 0.85))) * 0.25 * h(vec2(floor(uv.y * 240.0), floor(time * 30.0)));
	float n = h(uv * vec2(640.0, 480.0) + floor(time * 30.0));
	float st = glitch * n;
	vec2 c = uv - 0.5; float vig = smoothstep(0.35, 0.85, length(c * vec2(1.1, 1.0)));
	vec3 col = mix(vec3(0.0), vec3(n), clamp(bandn + st, 0.0, 1.0));
	float a = clamp(line + vig * 0.75 + bandn + st, 0.0, 1.0);
	COLOR = vec4(col, a);
}"""
	vhs_mat = ShaderMaterial.new(); vhs_mat.shader = sh; vhs.material = vhs_mat; cl.add_child(vhs)
	lbl_play = mklabel(cl, "PLAY ▶", 24, Vector2(28, 18))
	mklabel(cl, "SP", 24, Vector2(580, 18))
	lbl_tc = mklabel(cl, "", 20, Vector2(28, 440))
	lbl_title = mklabel(cl, "", 36, Vector2(0, 340)); lbl_title.size = Vector2(640, 50); lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub = mklabel(cl, "", 22, Vector2(0, 384)); lbl_sub.size = Vector2(640, 30); lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func mklabel(p: Node, txt: String, sz: int, pos: Vector2) -> Label:
	var l = Label.new(); l.text = txt; l.position = pos
	var ls = LabelSettings.new(); ls.font_size = sz; ls.font_color = Color(1, 1, 1); ls.outline_size = 6; ls.outline_color = Color(0, 0, 0)
	ls.shadow_size = 2; ls.shadow_color = Color(0.3, 0.3, 1.0, 0.8); ls.shadow_offset = Vector2(2, 0)
	l.label_settings = ls; p.add_child(l); return l

# ---------------------------------------------------------------- setup
func vox_sheet():
	var we = WorldEnvironment.new(); var e = Environment.new(); we.environment = e; add_child(we)
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.07, 0.05, 0.11); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.7)
	var l = DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 0.5, 0); add_child(l)
	var names = ["Idle", "Sing", "Wave", "Bow", "Walk", "Door", "Broken", "Twitch", "Talk", "Sit", "JumpscareReady", "Jumpscare"]
	var times = {"Idle": 1.0, "Sing": 1.3, "Wave": 0.4, "Bow": 1.5, "Walk": 0.3, "Door": 1.0, "Broken": 1.0, "Twitch": 0.3, "Talk": 0.5, "Sit": 1.0, "JumpscareReady": 0.6, "Jumpscare": 0.5}
	var first: Node3D = null
	for i in names.size():
		var v = load_glb("voxie.glb"); polish_vox(v); add_child(v)
		var ap = build_vox_anims(v)
		if first == null: first = v
		v.position = Vector3((i % 6) * 2.4 - 6.0, -(i / 6) * 3.0 + 1.2, 0); v.rotation.y = 0.35
		ap.play(names[i]); ap.seek(times[names[i]], true); ap.pause()
		var lb = Label3D.new(); lb.text = names[i]; lb.font_size = 64; lb.pixel_size = 0.005; lb.modulate = Color(1, 0.9, 0.5); lb.position = v.position + Vector3(0, -0.25, 0.6); add_child(lb)
	var exp = load_glb("voxie.glb"); polish_vox(exp); build_vox_anims(exp)
	for c in exp.get_children(): c.owner = exp
	for c in exp.find_children("*", "", true, false): c.owner = exp
	var d = GLTFDocument.new(); var st = GLTFState.new(); d.append_from_scene(exp, st); d.write_to_filesystem(st, ProjectSettings.globalize_path("res://voxie_animace.glb"))
	var cam = Camera3D.new(); add_child(cam); cam.position = Vector3(0, 0.6, 11); cam.look_at(Vector3(0, 0.3, 0)); cam.fov = 45
	for f in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://voxie_pozy.png")); get_tree().quit()

func _ready():
	if OS.get_environment("MODE") == "voxsheet":
		vox_sheet(); return
	rng.seed = 42
	var we = WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.02, 0.015, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.35, 0.3, 0.45); env.ambient_light_energy = 0.8
	env.glow_enabled = true; env.glow_intensity = 0.9; env.glow_bloom = 0.15
	env.fog_enabled = true; env.fog_light_color = Color(0.2, 0.12, 0.25); env.fog_density = 0.006
	build_stage()
	# performers
	var c = load_glb("cocoa_animace.glb"); add_child(c); place(c, Vector3(-7.5, 0, 0.5), 6.0, 0.15)
	coc_ap = anim_player(c); coc_ap.play("Perform")
	var s = load_glb("squirm_animace.glb"); add_child(s); place(s, Vector3(7.5, 0, 0.5), 5.6, -0.15)
	sq_ap = anim_player(s); sq_ap.play("Perform")
	vox = load_glb("voxie.glb"); polish_vox(vox); add_child(vox); place(vox, Vector3(0, 0, 0.0), 6.2)
	vox_ap = build_vox_anims(vox); vox_ap.play("Sing")
	var mic = load_glb("mikrofon_voxie.glb"); add_child(mic); place(mic, Vector3(0.0, 0, 2.6), 5.2, PI)
	build_showcase()
	build_overlay()
	cam = Camera3D.new(); add_child(cam); cam.current = true

# ---------------------------------------------------------------- timeline
func shake(amount: float) -> Vector3:
	return Vector3(sin(t * 1.7) * 0.6 + sin(t * 4.3) * 0.25, sin(t * 2.3) * 0.5 + sin(t * 5.1) * 0.2, 0) * amount

func cam_look(pos: Vector3, target: Vector3, fov: float, sh := 0.15):
	cam.position = pos + shake(sh)
	cam.look_at(target + shake(sh * 0.6), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, 0.03 * sin(t * 0.9) * sh * 6.0)
	cam.fov = fov

func seg(a: float, b: float) -> float:
	return clamp((t - a) / (b - a), 0.0, 1.0)

func ez(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

var snaps := []
var snap_wait := 0
func _process(delta):
	if OS.get_environment("MODE") == "voxsheet": return
	if snaps.size() == 0 and OS.get_environment("SNAP") != "" and snap_wait == 0:
		for x in OS.get_environment("SNAP").split(","): snaps.append(float(x))
		snap_wait = 1
	if snaps.size() > 0:
		t = snaps[0]; snap_wait += 1
		if snap_wait > 4:
			get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/828822512574/podium/snap_%05.1f.png" % snaps[0])
			snaps.pop_front(); snap_wait = 1
			if snaps.size() == 0: get_tree().quit(); return
		delta = 0.0
	elif snap_wait > 0: return
	t += delta
	if t >= (79.0 if OS.get_environment("MODE") in ["stage", "perform"] else T_END): get_tree().quit(); return
	# animace řízené časem videa (spolehlivé i při nahrávání)
	for ap in get_tree().root.find_children("*", "AnimationPlayer", true, false):
		if ap.current_animation != "":
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			var L = ap.get_animation(ap.current_animation).length
			ap.seek(fmod(t, L), true)
	# VHS timecode + date
	var real = 21 * 3600 + 34 * 60 + 7 + int(t)
	lbl_tc.text = "DUB. 12 1998  %02d:%02d:%02d" % [real / 3600, (real / 60) % 60, real % 60]
	lbl_play.visible = fmod(t, 1.0) < 0.7 or t > 3.0
	var gl := 0.0
	for tr in [22.0, 38.0, 56.0]:
		gl = max(gl, 1.0 - abs(t - tr) / 0.45)
	vhs_mat.set_shader_parameter("time", t); vhs_mat.set_shader_parameter("glitch", clamp(gl, 0.0, 1.0) * 0.9)
	# moving spots
	for i in spots.size():
		var sp: SpotLight3D = spots[i]
		var tx = Vector3(sin(t * 0.7 + i * 1.3) * 9.0, 0, 1.0 + cos(t * 0.5 + i) * 3.0)
		sp.look_at(tx, Vector3.UP)
	lbl_title.text = ""; lbl_sub.text = ""
	if OS.get_environment("MODE") == "perform":
		concert(); lbl_sub.text = "" if t < 2.5 else lbl_sub.text
		if t > 2.5: lbl_title.text = ""; lbl_sub.text = ""
		return
	if OS.get_environment("MODE") == "stage":
		stage_anims(); return
	if t < 22.0:
		concert()
	elif t < 38.0:
		assets()
	elif t < 56.0:
		anims()
	else:
		chars()

func concert():
	# všichni tři jsou pořád v záběru, kamera jen jemně ukazuje na toho, kdo je na řadě
	if t < 2.5:
		lbl_title.text = "VOXIE'S PARTY – ŽIVĚ"; lbl_sub.text = "záznam z pódia, jaro 1998"
	var focus := 0.0
	if false: focus = -5.0
	elif false: focus = 5.0
	var k = ez(seg(0, 5))
	var dist = lerp(34.0, 25.0, k) + 1.5 * sin(t * 0.4)
	var fx = lerp(0.0, focus, 0.6)
	cam.position = cam.position if false else cam.position
	var p = Vector3(0.8 * sin(t * 0.21), 5.5 + 0.3 * sin(t * 0.33), dist)
	var tg = Vector3(fx, 3.8, 0)
	if cam.has_meta("p"):
		p = (cam.get_meta("p") as Vector3).lerp(p, 0.04); tg = (cam.get_meta("tg") as Vector3).lerp(tg, 0.04)
	cam.set_meta("p", p); cam.set_meta("tg", tg)
	cam_look(p, tg, 44.0, 0.2)
	if t > 6 and t < 9: lbl_sub.text = "COCOA"
	elif t > 10.5 and t < 13.5: lbl_sub.text = "VOXIE"
	elif t > 15 and t < 17.5: lbl_sub.text = "SQUIRM"

const STAGE_SEQ := [["Perform", "Sing", "Vystoupení"], ["Idle", "Idle", "Idle"], ["Wave", "Wave", "Mávání"], ["Talk", "Talk", "Mluvení"], ["Sit", "Sit", "Sezení"], ["JumpscareReady", "JumpscareReady", "Příprava na jumpscare"], ["Jumpscare", "Jumpscare", "Jumpscare"], ["Perform", "Sing", "Vystoupení"]]
func stage_anims():
	var i = clamp(int(t / 9.9), 0, STAGE_SEQ.size() - 1)
	var e = STAGE_SEQ[i]
	if coc_ap.current_animation != e[0]: coc_ap.play(e[0]); sq_ap.play(e[0]); vox_ap.play(e[1])
	concert()
	lbl_sub.text = ""
	lbl_title.text = "" if t < 2.5 else e[2]
	if t < 2.5: lbl_title.text = "VOXIE'S PARTY – ŽIVĚ"; lbl_sub.text = "záznam z pódia, jaro 1998"

func assets():
	var i = int((t - 22.0) / 3.2); i = clamp(i, 0, turn_items.size() - 1)
	for k in turn_items.size(): turn_items[k][0].visible = (k == i)
	turn.rotation.y = t * 1.1
	var it = turn_items[i]
	var h = aabb_of(it[0]).size.y
	cam_look(Vector3(200, 0.6 + h * 0.75, 4.0 + h * 1.25), Vector3(200, 0.6 + h * 0.48, 0), 42.0, 0.05)
	lbl_title.text = it[1]; lbl_sub.text = it[2]
	if t < 23.2: lbl_title.text = "ASSETY"; lbl_sub.text = "rekvizity postav"

func anims():
	var i = clamp(int((t - 38.0) / 3.0), 0, 5)
	var names = ["Idle", "Wave", "Talk", "Sit", "JumpscareReady", "Jumpscare"]
	for s in anim_set:
		var ap: AnimationPlayer = s[0]; var an: String = s[1][i]
		if ap.current_animation != an: ap.play(an)
	var cz = names[i]
	var cs = {"Idle": "Idle", "Wave": "Mávání", "Talk": "Mluvení", "Sit": "Sezení", "JumpscareReady": "Příprava na jumpscare", "Jumpscare": "Jumpscare"}
	cam_look(Vector3(400 + sin(t * 0.3) * 2.0, 5.0, 24.0), Vector3(400, 3.2, 0), 46.0, 0.04)
	lbl_title.text = "ANIMACE: " + cs[cz]; lbl_sub.text = "Cocoa · Voxie (Zpěv/Úklona) · Squirm"
	if t < 39.2: lbl_title.text = "ANIMACE"; lbl_sub.text = ""

func chars():
	var i = clamp(int((t - 56.0) / 3.0), 0, 3)
	for n in char_turn: n.rotation.y += get_process_delta_time() * 0.8
	if i < 3:
		var x = 600 + i * 20
		cam_look(Vector3(x, 4.2, 13.5), Vector3(x, 3.4, 0), 40.0, 0.04)
		lbl_title.text = ["VOXIE", "COCOA", "SQUIRM"][i]
		lbl_sub.text = ["hlavní hvězda pódia · mikrofon", "s plyšovou mrkví a motýlkem", "kytara, krém a party klobouček"][i]
	else:
		cam_look(Vector3(620, 6, 44), Vector3(620, 3.5, 0), 40.0, 0.06)
		lbl_title.text = "7 NIGHTS AT VOXIE'S"
		lbl_sub.text = "Cocoa a Squirm © BlushCrunch Studio · fan game"
