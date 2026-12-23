extends Node3D
## Vzpomínka před 1. nocí: 15. července 2023, 6:02. Hlídač odešel a D. v Parts & Service rozlil benzín a zapálil hernu Voxie's.
var done := false
var game
var b
var d: Node3D
var p := {}
var bs := {}
var can: Node3D
var pour: CPUParticles3D
var sparks: CPUParticles3D
var match_: MeshInstance3D
var mlight := OmniLight3D.new()
var fl := OmniLight3D.new()
var puddles := []
var shows := []
var shot := -1
var shake := 0.0
var old_env := {}
const SHOTS := [6.5, 13.5, 18.5, 23.0, 29.0, 33.0, 38.0]
const TXT := [[0.9, "P", "July fifteenth, 2023. Six in the morning. My last shift at Voxie's was over."], [7.75, "P", "I was already on my way home. But somebody was still inside."], [14.3, "G", "No evidence. No witnesses."], [19.6, "P", "It was D. He burned down everything that could talk about him."], [24.6, "P", "Voxie. Cocoa. Squirm. All of it, in a few minutes."], [30.0, "P", "And then the police came for me."]]

func _ready() -> void:
	build_base()
	build_scene()
## mapa z jedničky, D. a prostředí
func build_base() -> void:
	b = preload("res://scripts/voxies1.gd").new()
	add_child(b)
	b.build()
	b.impact.connect(_impact)
	d = load("res://models/D_nav3os.glb").instantiate()
	add_child(d)
	for n in ["hips", "chest", "head", "arm_L", "arm_R", "forearm_L", "forearm_R", "leg_L", "leg_R", "shin_L", "shin_R"]:
		p[n] = d.find_child(n, true, false) if d.name != n else d
		bs[n] = p[n].position
	var e: Environment = game.env
	old_env = {"fog": e.fog_density, "fc": e.fog_light_color, "ac": e.ambient_light_color, "ae": e.ambient_light_energy, "bg": e.background_color}
	e.fog_density = 0.012
	e.ambient_light_color = Color("#6a5a86")
	e.ambient_light_energy = 0.55
func build_scene() -> void:
	var noise = b.mat.get_shader_parameter("noise_tex")
	# kanystr v pravé ruce
	can = Node3D.new()
	p.forearm_R.add_child(can)
	can.position = Vector3(0, -0.52, 0.02)
	var red = game._mat("#c01c14", 0.35, 0.2)
	game._box(can, Vector3(0.16, 0.36, 0.30), Vector3(0, -0.08, 0), red)
	game._box(can, Vector3(0.05, 0.05, 0.24), Vector3(0, 0.15, 0), red)
	game._box(can, Vector3(0.165, 0.03, 0.31), Vector3(0, -0.02, 0), game._mat("#e8c020", 0.4))
	game._box(can, Vector3(0.05, 0.12, 0.05), Vector3(0, 0.16, 0.14), game._mat("#202024", 0.4), Vector3(0.6, 0, 0))
	pour = _part(40, 0.5, Color("#ffd98a"), 0.05)
	can.add_child(pour)
	pour.position = Vector3(0, 0.2, 0.2)
	pour.local_coords = false
	pour.direction = Vector3(0, -0.4, 1)
	pour.initial_velocity_min = 0.8
	pour.initial_velocity_max = 1.4
	pour.gravity = Vector3(0, -9, 0)
	pour.spread = 8
	var wet = StandardMaterial3D.new()
	wet.albedo_color = Color(0.10, 0.08, 0.03, 0.72)
	wet.roughness = 0.05
	wet.metallic = 0.3
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for q in [[-13.6, -1.2, 1.5], [-14.6, -2.4, 0.9], [-12.6, -2.0, 0.8], [-14.0, -4.2, 0.55], [-14.0, -5.6, 0.5], [-13.2, -7.0, 0.5], [-11.4, -7.1, 0.35], [-9.4, -6.9, 0.35], [-7.2, -7.1, 0.35], [-5.0, -7.0, 0.35], [-2.6, -7.1, 0.35]]:
		var m = MeshInstance3D.new()
		var c = CylinderMesh.new()
		c.top_radius = q[2]
		c.bottom_radius = q[2]
		c.height = 0.006
		c.radial_segments = 14
		m.mesh = c
		m.material_override = wet
		m.position = Vector3(q[0], 0.008 + randf() * 0.004, q[1])
		m.scale = Vector3(1, 1, randf_range(0.6, 0.9))
		add_child(m)
		puddles.append(m)
	match_ = game._box(self, Vector3(0.012, 0.012, 0.09), Vector3.ZERO, game._mat("#d8b880"))
	mlight.light_color = Color("#ffb050")
	mlight.omni_range = 3.5
	add_child(mlight)
	fl.light_color = Color("#ff7a20")
	fl.omni_range = 11
	add_child(fl)
	sparks = _part(110, 3.2, Color("#ffb040"), 0.03)
	add_child(sparks)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(5, 0.3, 4)
	sparks.direction = Vector3.UP
	sparks.initial_velocity_min = 0.5
	sparks.initial_velocity_max = 1.7
	sparks.gravity = Vector3(0, 0.3, 0)
	sparks.spread = 30
	# animatronici na pódiu, taky shoří
	for q in [["v1_voxie", Vector3(0, 0.84, -25.3), 2.5, 0.0], ["v1_cocoa", Vector3(3.4, 0.84, -24.6), 2.1, -0.2], ["v1_squirm", Vector3(-3.5, 0.84, -24.6), 1.8, 0.25]]:
		var mi = MeshInstance3D.new()
		mi.mesh = load("res://models/%s.res" % q[0])
		var ab: AABB = mi.mesh.get_aabb()
		var k = q[2] / ab.size.y
		mi.scale = Vector3.ONE * k
		mi.position = q[1] - Vector3(0, ab.position.y * k, 0)
		mi.rotation.y = q[3]
		mi.extra_cull_margin = 3.0
		add_child(mi)
		var ms = []
		for i in mi.mesh.get_surface_count():
			var m: ShaderMaterial = mi.mesh.surface_get_material(i).duplicate()
			m.set_shader_parameter("nz", noise)
			m.set_shader_parameter("sc", k)
			m.set_shader_parameter("top", ab.end.y)
			m.set_shader_parameter("land", ab.position.y)
			mi.set_surface_override_material(i, m)
			ms.append(m)
		shows.append(ms)
func finish() -> void:
	var e: Environment = game.env
	e.fog_density = old_env.fog
	e.fog_light_color = old_env.fc
	e.ambient_light_color = old_env.ac
	e.ambient_light_energy = old_env.ae
	e.background_color = old_env.bg
	game.cam.fov = 72
	queue_free()
func _part(n: int, life: float, col: Color, sz: float) -> CPUParticles3D:
	var c = CPUParticles3D.new()
	c.amount = n
	c.lifetime = life
	c.emitting = false
	var q = QuadMesh.new()
	q.size = Vector2(sz, sz)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = col
	q.material = m
	c.mesh = q
	return c
func _impact(pos: Vector3, w: float) -> void:
	var r = pos.distance_to(game.cam.position)
	if r < 13:
		shake = maxf(shake, w * 0.5 / (1.0 + r * 0.25))
		if w > 0.4 or randf() < 0.3:
			game.audio.sfx("clunk", clampf(w - r * 0.05, 0.05, 0.8))
func pose(o: Dictionary) -> void:
	for n in p:
		if n != "hips":
			p[n].rotation = o.get(n, Vector3.ZERO)
func walk(t: float, extra := {}) -> void:
	var w = sin(t * 6.4)
	var o = {"leg_L": Vector3(w * 0.5, 0, 0), "leg_R": Vector3(-w * 0.5, 0, 0), "shin_L": Vector3(maxf(0, -cos(t * 6.4)) * 0.7, 0, 0), "shin_R": Vector3(maxf(0, cos(t * 6.4)) * 0.7, 0, 0), "arm_L": Vector3(-w * 0.45, 0, 0), "forearm_L": Vector3(-0.3, 0, 0), "arm_R": Vector3(w * 0.15, 0, 0.1), "forearm_R": Vector3(-0.1, 0, 0), "chest": Vector3(0.06, w * 0.05, 0), "head": Vector3(-0.03, 0, 0)}
	o.merge(extra, true)
	pose(o)
	d.position.y = absf(cos(t * 6.4)) * 0.03
func look(a: Vector3, at: Vector3, fov: float) -> void:
	game.cam.fov = fov
	game.cam.look_at_from_position(a + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.12, at)
static func ss(a: float, c: float, x: float) -> float:
	return smoothstep(a, c, x)
func tick(t: float, dt: float) -> void:
	done = t >= 38.0
	shake = maxf(0, shake - dt * 1.2)
	for q in TXT:
		if t >= q[0] and t - dt < q[0]:
			game.Q.clear()
			game.line = null
			game.say(q[1], q[2])
	var i = 0
	while i < SHOTS.size() - 1 and t >= SHOTS[i]:
		i += 1
	var u = t - (SHOTS[i - 1] if i > 0 else 0.0)
	if i != shot:
		shot = i
		match i:
			3: game.audio.sfx("whoosh", 1.0)
			4: b.start_fire(31.0)
			5: b.start_fire(48.0)
			6: b.start_fire(27.0)
		sparks.emitting = i >= 3
		for q in puddles:
			q.visible = i != 0
		var e: Environment = game.env
		if i >= 3:
			e.fog_light_color = Color("#3a1408")
			e.fog_density = 0.02
			e.background_color = Color("#180806")
			e.ambient_light_color = Color("#8a5038")
	b.tick(dt * (1.6 if i >= 4 else 1.0))
	var clear = Vector4(0, 0, 999, 0)
	pour.emitting = false
	match_.visible = i == 2 and u > 0.9
	mlight.light_energy = 0.0
	fl.light_energy = 0.0
	d.visible = true
	can.visible = i < 2
	match i:
		0:   # bezpečnostní kamera: D. jde chodbou a za sebou nechává benzín
			var x = lerpf(-1.5, -11.6, u / 6.5)
			d.position = Vector3(x, 0, -7.0)
			d.rotation.y = -PI / 2
			walk(t, {"arm_R": Vector3(-0.35, 0, 0.12), "forearm_R": Vector3(-0.5, 0, 0)})
			pour.emitting = true
			for q in puddles:
				q.visible = q.position.z < -6 and q.position.x > x + 0.3
			look(Vector3(-19.2, 2.7, -6.1), Vector3(-9.0, 0.9, -7.1), 58)
		1:   # Parts & Service: polévá díly
			d.position = Vector3(-13.6 + sin(u * 0.6) * 0.5, 0, -0.5)
			d.rotation.y = 0.25 * sin(u * 1.2)
			var k = ss(0.3, 1.2, u) * (1.0 - ss(6.0, 6.8, u))
			var sw = sin(u * 2.6) * 0.35
			pose({"arm_R": Vector3(-1.05 * k, sw * k, 0.1), "forearm_R": Vector3(-0.55 * k, 0, 0), "arm_L": Vector3(-0.75 * k, 0, 0.3 * k), "forearm_L": Vector3(-0.8 * k, 0.4 * k, 0), "chest": Vector3(0.18 * k, sw * 0.5, 0), "head": Vector3(0.15 * k, sw * 0.3, 0)})
			can.rotation.x = 1.0 * k
			pour.emitting = k > 0.6
			for j in 3:
				puddles[j].scale = Vector3.ONE * (0.15 + 0.85 * ss(1.0 + j, 5.5, u))
			look(Vector3(-16.4 + u * 0.12, 1.7, -4.3), Vector3(-13.3, 0.95, 0.3), 56)
		2:   # zápalka
			d.position = Vector3(-13.9, 0, -3.6)
			d.rotation.y = 0.0
			can.rotation.x = 0
			var k = ss(0.1, 0.7, u)
			var dr = ss(3.2, 3.5, u)
			pose({"arm_R": Vector3(-1.15 * k + 0.5 * dr, 0, -0.2 * k), "forearm_R": Vector3(-1.0 * k + 0.7 * dr, 0, 0), "arm_L": Vector3(-1.0 * k, 0, 0.35 * k), "forearm_L": Vector3(-1.3 * k, 0, 0), "head": Vector3(0.22 * k + 0.12 * dr, 0, 0)})
			var hand = p.forearm_R.global_transform * Vector3(-0.03, -0.32, 0.1)
			var fall = clampf((u - 3.3) / 1.0, 0, 1)
			match_.position = hand.lerp(Vector3(-13.7, 0.05, -2.2), fall) + Vector3(0, 0.25 * sin(fall * PI), 0)
			match_.rotation = Vector3(fall * 9.0, 0.3, 0)
			mlight.position = match_.position + Vector3(0, 0.08, 0.08)
			mlight.light_energy = (1.6 + randf() * 0.5) * float(u > 0.9)
			if u > 0.9 and u - dt <= 0.9:
				game.audio.sfx("spark", 0.7)
			look(Vector3(-13.35, 1.35 - fall * 0.5, -1.7), Vector3(-13.85, 1.55 - fall * 1.2, -3.4), 50)
			if fall >= 1.0:
				b._fm.set_shader_parameter("clear", clear)
				fl.position = Vector3(-13.6, 0.6, -2.0)
				fl.light_energy = 5.0 * ss(4.3, 5.0, u)
		3:   # vzplane a D. odchází
			if u - dt <= 0:
				b.start_fire(5.0)
			b.tick(dt * 1.5)
			fl.position = Vector3(-13.4, 0.9, -1.0)
			fl.light_energy = 5.0 + randf() * 1.2
			var go = ss(1.6, 4.5, u)
			d.position = Vector3(-14.0, 0, lerpf(-3.9, -7.0, go))
			d.rotation.y = PI * ss(1.0, 1.7, u)
			if u < 1.2:
				pose({"head": Vector3(-0.05, 0, 0), "arm_L": Vector3(0.05, 0, -0.1), "arm_R": Vector3(0.05, 0, 0.1)})
			else:
				walk(t)
			look(Vector3(-15.6, 1.0, 1.0), Vector3(-13.9, 1.25, -4.6), 62)
			clear = Vector4(-15.6, 0, 1.0, 1.6)
		4:   # pódium: poslední představení
			d.visible = false
			look(Vector3(1.6 - u * 0.3, 1.9, -16.6 - u * 0.35), Vector3(0, 2.0, -25), 62)
			clear = Vector4(1, 0, -18, 3.4)
			fl.position = Vector3(0, 3.0, -20.0)
			fl.light_energy = 6.5 + randf()
			for j in 3:
				for m in shows[j]:
					m.set_shader_parameter("t", -6.4 + u * 1.75 - j * 0.9)
		5:   # arkáda se hroutí
			d.visible = false
			look(Vector3(24.8, 2.1, -9.6), Vector3(15.5, 0.9, -15.8), 64)
			clear = Vector4(24.2, 0, -10.2, 2.2)
			fl.position = Vector3(17, 2.0, -14.5)
			fl.light_energy = 3.0 + randf()
		6:   # D. odchází chodbou, za ním oheň
			var x = lerpf(-6.5, -16.0, u / 5.0)
			d.position = Vector3(x, 0, -7.0)
			d.rotation.y = -PI / 2
			walk(t)
			look(Vector3(-18.6, 1.25, -7.1), Vector3(-8.0, 1.3, -7.0), 54)
			clear = Vector4(x - 1.5, 0, -7.0, 2.4)
			fl.position = Vector3(x + 2.6, 1.8, -7.0)
			fl.light_energy = 6.0 + randf() * 1.5
	b._fm.set_shader_parameter("clear", clear)
	sparks.position = game.cam.position.lerp(d.position if d.visible else Vector3(game.cam.position.x, 0, -22 if i == 4 else -14), 0.6) * Vector3(1, 0, 1) + Vector3(0, 0.2, 0)
