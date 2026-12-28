extends Node3D
## Konec po požáru: Frights & Hides se zřítí na zem, hasiči hasí a pan Kroupa najde v troskách Hollow Hare.
## Oblek se rozpadne a uvnitř jsou kosti. Podle odznaku a klíče pozná, že ten člověk byl jeho otec.
const CUT := [11.0, 18.5, 25.0, 37.0, 43.5, 51.5]   # zřícení, hasiči, příchod, oblek promluví a rozpadne se, kosti, poznání
const END := 65.0
const HP := Vector3(-8.6, 0, 13.6)
var game
var hoses := []
var truck: Node3D
var burnt: Node3D
var bones: Node3D
var ash: CPUParticles3D
var dust: CPUParticles3D
var smoke: CPUParticles3D
var key_l := OmniLight3D.new()
var flood := OmniLight3D.new()
var br := OmniLight3D.new()
var bb := OmniLight3D.new()
var fires := []
var fl := OmniLight3D.new()
var bits := []          # [uzel, počáteční transformace, čas, rychlost]
var shell := []         # látka a kov, které se promění v popel
var men := []
var off := []          # zhasnutá světla mapy (renderer jich zvládne jen omezený počet)
var said := {}
var cut := -1
func _ready() -> void:
	game.facade.hit.connect(func(p, w):
		if visible:
			game.G.shake = maxf(game.G.shake, 0.3 * w)
			if randf() < 0.4 or w > 0.9:
				game.audio.sfx("clunk", w * 0.8, clampf(p.x / 14.0, -1, 1)))
	_truck()
	for q in [[br, "#ff2020", Vector3(6.2, 3.4, 17.4)], [bb, "#2040ff", Vector3(7.6, 3.4, 17.4)]]:
		q[0].light_color = Color(q[1])
		q[0].omni_range = 16
		q[0].position = q[2]
		add_child(q[0])
	key_l.light_color = Color("#ffd8b0")
	key_l.omni_range = 7
	flood.light_color = Color("#ffb078")
	flood.omni_range = 34
	flood.position = Vector3(-9, 7.5, 21)
	add_child(flood)
	add_child(key_l)
	fl.light_color = Color("#ff6a1a")
	fl.omni_range = 26
	fl.position = Vector3(-4, 5.5, 13.5)
	add_child(fl)
	var PP = preload("res://scripts/people.gd")
	for i in 3:
		var f = PP.modern("hasic_nav3os", "Fireman")
		f.root.position = Vector3([-15.0, -9.8, -3.0][i], 0, 17.6 - i * 0.4)
		f.root.rotation.y = PI + (i - 1) * 0.15
		add_child(f.root)
		f.parts["arm-1"].rotation = Vector3(-1.15, 0.35, 0)
		f.parts["arm1"].rotation = Vector3(-1.15, -0.35, 0)
		f.parts["leg-1"].rotation.x = -0.25
		f.parts["leg1"].rotation.x = 0.2
		var nz = game._box(f.root, Vector3(0.09, 0.09, 0.6), Vector3(0, 1.08, 0.62), game._mat("#b0b4bc", 0.3, 0.8))
		nz.rotation.x = -0.25
		var w = game._water()
		w.position = f.root.position + Vector3(0, 1.35, -0.95)
		add_child(w)
		hoses.append(w)
		men.append(f)
	for i in 9:
		var f = game.sys._fire(Vector3(1.6, 0.4, 0.8), 34)
		f.position = Vector3(-19 + i * 4.4, 0.3, 6.0 + (i % 3) * 1.6)
		add_child(f)
		fires.append(f)
	var ch = game._mat("#15110e", 0.95)
	seed(5)
	for i in 34:
		var x = randf_range(-20, 17)
		game._box(self, Vector3(randf_range(0.5, 2.0), randf_range(0.15, 0.7), randf_range(0.5, 1.7)), Vector3(x, 0.15, randf_range(6.0, 10.6)), ch, Vector3(randf() * 0.4, randf() * 3, randf() * 0.4))
	for i in 12:
		game._box(self, Vector3(0.2, 0.2, randf_range(2.0, 4.0)), Vector3(randf_range(-18, 15), 0.6, randf_range(6.5, 10.5)), ch, Vector3(randf_range(-0.5, 0.5), randf() * 3, randf_range(0.1, 0.5)))
	# opřený kus zdi, u kterého zajíc sedí
	game._box(self, Vector3(2.2, 1.5, 0.22), HP + Vector3(0.1, 0.55, -0.62), game._mat("#2a2630", 0.95), Vector3(-0.32, 0.06, 0.05))
	game._box(self, Vector3(0.7, 0.4, 0.6), HP + Vector3(1.1, 0.15, -0.2), ch, Vector3(0.2, 0.5, 0.1))
	game._box(self, Vector3(0.5, 0.3, 0.7), HP + Vector3(-1.15, 0.1, 0.1), ch, Vector3(0.1, 1.1, 0.2))
	randomize()
	# shořelý Hollow Hare a pod ním kosti
	bones = load("res://models/kostra_D_nav3os.glb").instantiate()
	add_child(bones)
	burnt = load("res://models/hollow_hare_shoreny_nav3os.glb").instantiate()
	add_child(burnt)
	var sh = Shader.new()
	sh.code = preload("res://scripts/horeni.gd").CODE
	for mi in burnt.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var o = mi.get_active_material(s)
			if not (o is StandardMaterial3D):
				continue
			var m = ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("nz", game.world.mat.get_shader_parameter("noise_tex"))
			m.set_shader_parameter("inner", true)
			m.set_shader_parameter("base", o.albedo_color.lerp(Color("#6a5e50"), 0.22))
			m.set_shader_parameter("ro", o.roughness)
			m.set_shader_parameter("me", o.metallic * 0.7)
			m.set_shader_parameter("vc", 1.0 if o.vertex_color_use_as_albedo else 0.0)
			if o.emission_enabled:
				m.set_shader_parameter("emi", Vector3(o.emission.r, o.emission.g, o.emission.b) * minf(o.emission_energy_multiplier, 1.4))
			mi.set_surface_override_material(s, m)
			shell.append(m)
	_sit(burnt, 1.0)
	_sit(bones, 0.0)
	ash = _cloud(70, 1.6, Vector3(0.45, 0.5, 0.35), 0.10, Color(0.12, 0.10, 0.09, 0.8), 0.5, -1.2)
	ash.position = HP + Vector3(0, 0.9, 0.2)
	dust = _cloud(120, 4.5, Vector3(20, 0.6, 1.4), 3.4, Color(0.30, 0.26, 0.24, 0.20), 1.6, 0.25)
	dust.position = Vector3(-2, 0.8, 11.2)
	smoke = _cloud(70, 6.0, Vector3(18, 0.5, 2.5), 3.2, Color(0.10, 0.09, 0.10, 0.30), 0.9, 0.6)
	smoke.position = Vector3(-2, 1.5, 7.5)
	smoke.emitting = true
func _cloud(n: int, life: float, ext: Vector3, sz: float, col: Color, v: float, g: float) -> CPUParticles3D:
	var c = CPUParticles3D.new()
	c.amount = n
	c.lifetime = life
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = ext
	c.direction = Vector3.UP
	c.spread = 70
	c.gravity = Vector3(0.15, g, 0.2)
	c.initial_velocity_min = v * 0.4
	c.initial_velocity_max = v
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.3
	var q = QuadMesh.new()
	q.size = Vector2(sz, sz)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	if sz > 1:
		var gt = GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gr = Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gr
		m.albedo_texture = gt
	q.material = m
	c.mesh = q
	var rmp = Gradient.new()
	rmp.set_color(0, Color(1, 1, 1, 1))
	rmp.set_color(1, Color(1, 1, 1, 0))
	c.color_ramp = rmp
	c.emitting = false
	add_child(c)
	return c
## sedí opřený o zeď, nohy natažené, hlava spadlá
func _sit(n: Node3D, hare: float) -> void:
	var J = func(k): return n.find_child(k, true, false)
	var hipsy = 0.62 if hare > 0 else 0.72
	n.position = HP + Vector3(0, -hipsy, 0.0 if hare > 0 else -0.06)
	var R = {"leg_L": Vector3(-1.45, 0.16, 0), "leg_R": Vector3(-1.38, -0.2, 0), "shin_L": Vector3(0.1, 0, 0), "shin_R": Vector3(0.35, 0, 0), "chest": Vector3(-0.16, 0, 0.05), "head": Vector3(0.48, 0.18, 0.12), "arm_L": Vector3(-0.3, 0, -0.22), "arm_R": Vector3(-0.42, 0, 0.18), "forearm_L": Vector3(-0.45, 0, 0), "forearm_R": Vector3(-0.35, 0, 0)}
	for k in R:
		var q = J.call(k)
		if q:
			q.rotation = R[k]
func _truck() -> void:
	truck = Node3D.new()
	truck.position = Vector3(7.5, 0, 19.0)
	truck.rotation.y = 0.5
	add_child(truck)
	var red = game._mat("#b41414", 0.32, 0.25)
	var wht = game._mat("#e8e6e0", 0.5)
	var gl = game._mat("#16202a", 0.08, 0.4)
	var ch = game._mat("#c4c8ce", 0.25, 0.9)
	var bl = game._mat("#0e0e10", 0.85)
	for b in [[Vector3(2.4, 1.7, 4.6), Vector3(0, 1.5, 1.0), red], [Vector3(2.3, 1.9, 1.9), Vector3(0, 1.55, -2.45), red], [Vector3(2.42, 0.22, 6.6), Vector3(0, 1.0, -0.1), wht], [Vector3(2.1, 0.8, 0.06), Vector3(0, 1.95, -3.41), gl], [Vector3(2.32, 0.7, 1.0), Vector3(0, 1.95, -2.6), gl], [Vector3(2.45, 0.3, 0.3), Vector3(0, 0.6, -3.5), ch], [Vector3(2.0, 0.12, 5.6), Vector3(0, 0.55, 0), bl], [Vector3(1.5, 0.16, 0.4), Vector3(0, 2.6, -2.4), bl], [Vector3(0.62, 0.16, 0.36), Vector3(-0.4, 2.72, -2.4), game._mat("#ff2020")], [Vector3(0.62, 0.16, 0.36), Vector3(0.4, 2.72, -2.4), game._mat("#2050ff")]]:
		game._box(truck, b[0], b[1], b[2])
	for s in [-1, 1]:
		game._box(truck, Vector3(0.08, 0.1, 5.4), Vector3(0.35 * s, 2.72, 1.0), ch)
		for i in 4:
			game._box(truck, Vector3(0.03, 0.95, 0.85), Vector3(1.215 * s, 1.65, -0.7 + i * 1.05), ch)
		for z in [-2.4, 0.4, 2.3]:
			for q in [[0.5, 0.34, bl], [0.26, 0.36, ch]]:
				var m = MeshInstance3D.new()
				var c = CylinderMesh.new()
				c.top_radius = q[0]
				c.bottom_radius = q[0]
				c.height = q[1]
				m.mesh = c
				m.material_override = q[2]
				m.rotation.z = PI / 2
				m.position = Vector3(1.06 * s, 0.5, z)
				truck.add_child(m)
	for i in 14:
		game._box(truck, Vector3(0.7, 0.05, 0.06), Vector3(0, 2.74, -1.5 + i * 0.4), ch)
func _say(k: String, at: float, t: float, who: String, txt: String) -> void:
	if t >= at and not said.has(k):
		said[k] = true
		game.say(who, txt)
func begin() -> void:
	if off.is_empty():
		for l in game.find_children("*", "Light3D", true, false):
			if l.is_visible_in_tree() and not is_ancestor_of(l) and not l is DirectionalLight3D:
				off.append(l)
				l.visible = false
	said = {}
	cut = -1
	visible = true
	for b in bits:
		b[0].queue_free()
	bits = []
	burnt.visible = true
	_sit(burnt, 1.0)
	for m in shell:
		m.set_shader_parameter("k", 1.02)
		m.set_shader_parameter("eg", 0.0)
	for n in ["head", "arm_L", "arm_R"]:
		burnt.find_child(n, true, false).visible = true
	game.facade.visible = true
	game.facade.reset()
	game.kroupa.root.visible = false
	game.world.visible = true
	game.world._fm.set_shader_parameter("clear", Vector4(0, 0, 999, 0))
	game.world.start_fire(44.0)
	game.world.mat.set_shader_parameter("crush", -1.0)
	game.hare.visible = false
	game.outside.visible = true
func finish() -> void:
	for l in off:
		l.visible = true
	off = []
	visible = false
	game.world.flames_drop(0.0)
	game.world.mat.set_shader_parameter("crush", -1.0)
	game.facade.reset()
func _break_off(n: String, v: Vector3, u: float) -> void:
	var o = burnt.find_child(n, true, false)
	if not o or not o.visible:
		return
	var c = o.duplicate()
	add_child(c)
	c.global_transform = o.global_transform
	for a in c.find_children("*", "MeshInstance3D", true, false):
		pass
	o.visible = false
	bits.append([c, c.position, c.rotation, u, v])
func tick(t: float, dt: float) -> void:
	var i = 0
	while i < CUT.size() and t >= CUT[i]:
		i += 1
	var u = t - (CUT[i - 1] if i > 0 else 0.0)
	var first = i != cut
	cut = i
	var K: Dictionary = game.kroupa
	var kr: Node3D = K.root
	var P = preload("res://scripts/people.gd")
	var cam: Camera3D = game.cam
	var e: Environment = game.env
	var fk = clampf(1.0 - (t - 11.0) / 8.0, 0.0, 1.0)
	for f in fires:
		f.emitting = fk > 0.1
	fl.light_energy = (3.2 + randf() * 1.4) * fk
	var bl = fmod(t, 0.6) < 0.3
	br.light_energy = (2.6 if bl else 0.0) if t > CUT[0] else 0.0
	bb.light_energy = (2.6 if not bl else 0.0) if t > CUT[0] else 0.0
	truck.visible = t > CUT[0]
	for m in men:
		m.root.visible = t > CUT[0]
	for h in hoses:
		h.emitting = i == 1
		h.visible = i == 1
	key_l.light_energy = 0.0
	flood.light_energy = (5.0 + sin(t * 9.0) * 0.4) if t < CUT[1] else 1.2
	game.world.flames_drop(clampf((t - 4.5) / 2.5, 0, 1))
	cam.fov = 60
	# po zřícení se rozednívá
	var dawn = clampf((t - 14.0) / 24.0, 0, 1)
	e.background_color = Color("#0a0610").lerp(Color("#4a4454"), dawn)
	e.ambient_light_color = Color("#5a4a5a").lerp(Color("#8a8896"), dawn)
	e.ambient_light_energy = 0.5 + 0.35 * dawn
	e.fog_density = 0.006
	e.fog_light_color = e.background_color
	dust.emitting = i == 0 and u > 4.0 and u < 10.0
	game.facade.set_t(u if i == 0 else 60.0)
	if i == 0:
		# celá budova se hroutí: nejdřív střecha a stěny uvnitř, pak průčelí, nakonec neon
		game.world.tick(dt * 9.0)
		game.world.mat.set_shader_parameter("crush", u - 3.4)
		cam.look_at_from_position(Vector3(-13.0 + u * 0.35, 3.2 + u * 0.1, 29.5 - u * 0.25), Vector3(-4.0, 2.2, 9.0))
		if u > 2.0 and u - dt <= 2.0:
			game.audio.sfx("whoosh", 1.0)
		if u > 3.2 and u < 7.8:
			game.G.shake = maxf(game.G.shake, 0.22)
	elif i == 1:
		if first:
			game.world.start_fire(400.0)
			game.world.mat.set_shader_parameter("crush", 60.0)
		cam.look_at_from_position(Vector3(-17.5 + u * 0.3, 2.3, 23.5), Vector3(-4.5, 0.9, 10.5))
	elif i == 2:
		# pan Kroupa jde mezi troskami
		kr.visible = true
		var k = clampf(u / 4.2, 0, 1)
		var a = Vector3(-7.3, 0, 21.4)       # podél auta, ne skrz něj
		var b = HP + Vector3(1.15, 0, 2.3)
		kr.position = a.lerp(b, k)
		kr.rotation.y = lerp_angle(atan2(b.x - a.x, b.z - a.z), atan2(HP.x - b.x, HP.z - b.z), smoothstep(0.85, 1.0, k))
		P.animate(K, game.t_now, dt, k < 1.0, game.talking("O"))
		cam.look_at_from_position(HP + Vector3(-1.9, 1.0, 0.2), kr.position + Vector3(0, 1.25, 0))
		key_l.position = kr.position + Vector3(-1.2, 2.4, 0.6)
		key_l.light_energy = 1.6
		_say("k1", CUT[1] + 0.6, t, "O", "My house... my exhibits. Everything is gone.")
		_say("k2", CUT[1] + 4.3, t, "O", "You. You survived this?")
	elif i == 3:
		# zajíc naposledy zvedne hlavu, promluví a rozpadne se
		kr.visible = false        # stál by přímo před kamerou
		var hd = burnt.find_child("head", true, false)
		var up = smoothstep(0.6, 1.8, u) * (1.0 - smoothstep(4.6, 5.0, u))
		hd.rotation = Vector3(0.48 - 0.55 * up, 0.18 + 0.12 * up, 0.12 + sin(t * 21) * 0.02 * up)
		var j = burnt.find_child("jaw", true, false)
		if j:
			j.rotation.x = 0.16 + 0.12 * absf(sin(t * 9)) * float(game.talking("G"))
		var on = up * (0.35 if randf() < 0.12 else 1.0)
		for m in shell:
			m.set_shader_parameter("eg", on * 1.6)
		cam.look_at_from_position(HP + Vector3(0.75 - 0.05 * u, 1.05, 2.45 - 0.07 * u), HP + Vector3(0, 0.62, 0))
		key_l.position = HP + Vector3(0.9, 1.7, 1.9)
		key_l.light_energy = 4.5
		_say("h1", CUT[2] + 1.6, t, "G", "Tomas... my boy...")
		if u > 1.0 and u - dt <= 1.0:
			game.audio.sfx("servo", 0.7)
		if u > 4.8:
			if u - dt <= 4.8:
				game.audio.sfx("powerdown", 0.8)
				_break_off("head", Vector3(0.7, 0.3, 0.9), t)
			if u > 5.3 and u - dt <= 5.3:
				game.audio.sfx("clunk", 1.0)
				_break_off("arm_L", Vector3(-0.8, 0.2, 0.3), t)
				_break_off("arm_R", Vector3(0.9, 0.3, 0.2), t)
			for m in shell:
				m.set_shader_parameter("k", lerpf(1.02, -0.36, ease(clampf((u - 5.4) / 5.0, 0, 1), 1.2)))
			ash.emitting = u > 5.2 and u < 10.4
	else:
		burnt.visible = false
		kr.visible = true
		var b = HP + Vector3(1.15, 0, 2.3)
		if i == 4:
			# kosti: pomalu od lebky k odznaku a klíči
			var k = smoothstep(0.5, 5.0, u)
			kr.position = b
			kr.rotation.y = atan2(HP.x - b.x, HP.z - b.z)
			P.animate(K, game.t_now, dt, false, game.talking("O"))
			kr.visible = false
			cam.fov = 46
			cam.look_at_from_position(HP + Vector3(0.35 - 0.3 * k, 1.2 - 0.05 * k, 2.0 - 0.7 * k), HP + Vector3(-0.03, lerpf(0.98, 0.58, k), 0.05))
			key_l.position = HP + Vector3(0.9, 1.9, 1.7)
			key_l.light_energy = 2.6
			_say("b1", CUT[3] + 0.5, t, "O", "Those are not props. Those are bones.")
			_say("b2", CUT[3] + 3.4, t, "O", "That badge. That key... I know that key.")
		else:
			# klekne si, pak vstane a podívá se do kamery
			var kn = smoothstep(0.2, 1.4, t - CUT[4]) * (1.0 - smoothstep(6.6, 7.8, t - CUT[4]))
			var q = HP + Vector3(0.75, 0, 1.45)
			kr.position = q + Vector3(0, -0.42 * kn, 0)
			P.animate(K, game.t_now, dt, false, game.talking("O"))
			var W = K.parts
			W["leg-1"].rotation.x = -1.5 * kn
			W["shin-1"].rotation.x = 1.55 * kn
			W.leg1.rotation.x = -0.05 * kn
			W.shin1.rotation.x = 1.6 * kn
			W["arm-1"].rotation.x = -0.9 * kn
			W.arm1.rotation.x = -0.35 * kn
			if W.get("chest"):
				W.chest.rotation.x = 0.16 * kn
			W.head.rotation.x = 0.34 * kn
			var yaw = atan2(HP.x - q.x, HP.z - q.z)
			if i == 5:
				kr.rotation.y = yaw
				cam.look_at_from_position(HP + Vector3(-1.5, 0.95, 1.7), HP + Vector3(0.35, 0.75, 0.75))
				key_l.position = HP + Vector3(-0.4, 2.0, 2.0)
				_say("f1", CUT[4] + 1.6, t, "O", "He left for the night shift when I was a little boy. He never came home.")
			else:
				var a = HP + Vector3(1.5, 1.62, 3.5)
				kr.rotation.y = lerp_angle(yaw, atan2(a.x - q.x, a.z - q.z), smoothstep(6.4, 8.0, t - CUT[4] - 3.0 + 3.0))
				cam.fov = 44
				cam.look_at_from_position(a, q + Vector3(0, 1.6 - 0.35 * kn, 0))
				key_l.position = q + Vector3(1.4, 2.1, 1.6)
				_say("f2", CUT[5] + 0.4, t, "O", "D. byl můj otec.")
				_say("f3", CUT[5] + 2.6, t, "O", "Tohle ti neodpustím. Najdu tě.")
			key_l.light_energy = 1.8
	for q in bits:
		var s = minf(t - q[3], 1.2)
		var y = q[1].y + q[4].y * s - 4.9 * s * s
		var fy = 0.16
		q[0].position = Vector3(q[1].x + q[4].x * s, maxf(fy, y), q[1].z + q[4].z * s)
		q[0].rotation = q[2] + Vector3(1.6, 0.6, q[4].x * 1.5) * (s if y > fy else minf(s, sqrt(maxf(0.0, q[1].y) / 4.9) + 0.12))
		q[0].visible = t < CUT[4]
