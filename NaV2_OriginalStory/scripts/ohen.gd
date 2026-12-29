extends Node3D
## Závěrečný požár: plameny (stejný shader jako ve 3. dílu), hořící průčelí Voxie's a duše pana Vojtěcha a Emy.
const FLAME := """shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float amount = 0.0; uniform sampler2D noise_tex : repeat_enable, filter_linear; varying float k; varying float sd;
void vertex(){ sd = CUSTOM0.w; k = smoothstep(CUSTOM1.x, CUSTOM1.x + 0.22, amount); vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)); vec2 q = UV - vec2(0.5, 1.0); float s = CUSTOM1.y * k;
	VERTEX = CUSTOM0.xyz + r * q.x * s * 0.85 + vec3(0.0, -q.y * s * (1.35 + 0.2 * sin(TIME * 7.0 + sd * 30.0)), 0.0); if (k < 0.01) VERTEX = vec3(0.0, -50.0, 0.0); }
void fragment(){ vec2 q = UV; float y = 1.0 - q.y; float n = texture(noise_tex, vec2(q.x * 0.55 + sd * 7.0, q.y * 0.42 + TIME * 0.62 + sd * 3.0)).r; float n2 = texture(noise_tex, vec2(q.x * 1.3 - sd, q.y * 0.9 + TIME * 1.15)).r;
	float w = abs(q.x - 0.5 + (n - 0.5) * 0.55 * y) * 2.0; w += 9.0 * pow(max(0.0, 0.24 - y), 2.0) + 0.12; float f = (1.0 - w) * 1.35 - y * 1.05 + (n - 0.5) * 1.1 + (n2 - 0.5) * 0.7; f *= smoothstep(1.0, 0.8, w) * smoothstep(0.0, 0.16, y) * smoothstep(1.0, 0.75, y);
	float a = smoothstep(0.02, 0.45, f); vec3 c = mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.4, f)); c = mix(c, vec3(1.0, 0.74, 0.30), smoothstep(0.5, 1.0, f)); ALBEDO = c * a * (0.62 - 0.22 * smoothstep(0.35, 0.0, y)); ALPHA = 1.0; }"""
var ntex: ImageTexture
var room := Node3D.new()      # plameny v kanceláři
var out := Node3D.new()       # venku
var room_m: ShaderMaterial
var out_m: ShaderMaterial
var room_l := []
var out_l := []
var sign_n := Node3D.new()
var sign_l := []
var voj
var ema
var arms := {}
var base := {}
var mats := {}
var rng := RandomNumberGenerator.new()
func _ready() -> void:
	rng.seed = 715
	var ns = FastNoiseLite.new()
	ns.frequency = 0.035
	ns.fractal_octaves = 3
	ntex = ImageTexture.create_from_image(ns.get_seamless_image(128, 128))
	add_child(room)
	add_child(out)
	_room()
	_front()
	voj = _soul("duch_vojtecha", Color(0.62, 1.02, 1.5), "_Node3D_7", "_Node3D_12", "_Node3D_14")
	ema = _soul("duch_emy", Color(1.5, 0.95, 1.3), "_Node3D_31", "_Node3D_36", "_Node3D_38")
	stop()
func _soul(res: String, col: Color, a0: String, a1: String, hd: String) -> Node3D:
	var s = preload("res://scripts/duse.gd").new()
	out.add_child(s)
	s.ghost("res://models/%s.glb" % res, col)
	arms[s] = [s.body.find_child(a0, true, false), s.body.find_child(a1, true, false), s.body.find_child(hd, true, false)]
	base[s] = arms[s].map(func(n): return n.rotation)
	return s
func _pose(s: Node3D, l: Vector3, r: Vector3, h: Vector3) -> void:
	for i in 3:
		arms[s][i].rotation = base[s][i] + [l, r, h][i]
## spots: [poloha, velikost, kdy vzplane 0..1]
func _flames(par: Node3D, spots: Array) -> ShaderMaterial:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for q in spots:
		var p: Vector3 = q[0]
		var sd = rng.randf()
		for u in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]:
			st.set_custom(0, Color(p.x, p.y, p.z, sd))
			st.set_custom(1, Color(q[2], q[1], 0, 0))
			st.set_uv(u)
			st.add_vertex(p)
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.extra_cull_margin = 60.0
	var m = ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = FLAME
	m.set_shader_parameter("noise_tex", ntex)
	mi.material_override = m
	par.add_child(mi)
	return m
func _embers(par: Node3D, ext: Vector3, pos: Vector3, n: int) -> void:
	var e = CPUParticles3D.new()
	e.amount = n
	e.lifetime = 4.0
	e.preprocess = 3.0
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	e.emission_box_extents = ext
	e.position = pos
	e.direction = Vector3.UP
	e.spread = 25.0
	e.gravity = Vector3(0.15, 0.35, 0)
	e.initial_velocity_min = 0.5
	e.initial_velocity_max = 1.7
	e.scale_amount_min = 0.4
	var q = QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.0, 0.55, 0.15)
	m.disable_fog = true
	q.material = m
	e.mesh = q
	par.add_child(e)
func _light(par: Node3D, p: Vector3, r: float, e: float, arr: Array) -> void:
	var l = OmniLight3D.new()
	l.light_color = Color("#ff7a2a")
	l.omni_range = r
	l.position = p
	par.add_child(l)
	arr.append([l, e])
func _room() -> void:
	var s = []
	for i in 230:      # oheň se šíří od hráče ven, těsně kolem kamery nehoří
		var r = lerpf(1.7, 8.0, sqrt(rng.randf()))
		var a = rng.randf() * TAU
		s.append([Vector3(cos(a) * r, 0, sin(a) * r), rng.randf_range(0.8, 1.9) * (0.7 if r < 2.6 else 1.0), clampf((r - 1.7) / 6.3 * 0.55 + rng.randf() * 0.2, 0, 0.78)])
	room_m = _flames(room, s)
	_embers(room, Vector3(4, 0.4, 4), Vector3(0, 0.3, 0), 70)
	for p in [Vector3(-2.2, 0.8, -2.2), Vector3(2.2, 0.8, -1.6), Vector3(0, 0.8, 2.6)]:
		_light(room, p, 6.0, 4.0, room_l)
func _mat(c: String, em := 0.0) -> StandardMaterial3D:
	var key = c + str(em)
	if not mats.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(c)
		m.roughness = 0.85
		m.disable_fog = true
		if em > 0.0:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[key] = m
	return mats[key]
func _box(par: Node3D, p: Vector3, s: Vector3, c: String, em := 0.0) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = _mat(c, em)
	mi.position = p
	par.add_child(mi)
	return mi
## průčelí: z = 0 je zeď, kamera stojí v +z
func _front() -> void:
	var s = []
	for gx in 8:            # parkoviště po dlaždicích (limit světel na objekt)
		for gz in 4:
			_box(out, Vector3(-28 + gx * 8, -0.06, -4 + gz * 7), Vector3(8, 0.1, 7), "#3a383e")
	_box(out, Vector3(0, 0.04, 1.0), Vector3(24, 0.14, 1.9), "#3a363c")          # chodník
	for x in range(-10, 11, 4):
		_box(out, Vector3(x + 0.5, 0.0, 4.6), Vector3(0.12, 0.02, 4.0), "#8c8a80")
	_box(out, Vector3(0, 2.4, -3.2), Vector3(22, 5.0, 0.2), "#0a0505")           # tma uvnitř
	# zeď z cihlových pásů s okny (středy oken) a dveřmi uprostřed
	var wins = [-9.0, -6.2, -3.4, 3.4, 6.2, 9.0]
	var y = 0.15
	var row = 0
	while y < 4.6:
		var x = -11.0
		while x < 11.0:
			var w = minf(0.62 if x > -11.0 or row % 2 == 0 else 0.31, 11.0 - x)
			var c = x + w / 2
			var hole = absf(c) < 1.35 and y < 2.7
			for q in wins:
				if absf(c - q) < 1.05 and y > 0.75 and y < 2.75:
					hole = true
			if not hole:
				_box(out, Vector3(c, y + 0.14, rng.randf_range(-0.015, 0.015)), Vector3(w - 0.03, 0.27, 0.3), ["#4a2520", "#55291f", "#3d1f1c", "#2c1816"][rng.randi() % 4] if y < 2.8 or rng.randf() < 0.45 else "#1d1212")
			x += w
		y += 0.3
		row += 1
	_box(out, Vector3(0, 2.3, -0.1), Vector3(22, 4.6, 0.02), "#120a09").visible = false
	for q in wins:
		_box(out, Vector3(q, 1.72, -1.0), Vector3(2.0, 2.0, 0.05), "#a83808", 1.0)
		for k in [[Vector3(q, 0.72, 0.08), Vector3(2.3, 0.12, 0.4)], [Vector3(q, 2.8, 0.05), Vector3(2.3, 0.14, 0.34)], [Vector3(q - 1.08, 1.75, 0.05), Vector3(0.1, 2.0, 0.32)], [Vector3(q + 1.08, 1.75, 0.05), Vector3(0.1, 2.0, 0.32)], [Vector3(q, 1.75, 0.02), Vector3(0.06, 2.0, 0.08)], [Vector3(q, 1.9, 0.02), Vector3(2.1, 0.06, 0.08)]]:
			_box(out, k[0], k[1], "#17100f")
		for i in 3:
			s.append([Vector3(q + (i - 1) * 0.6, 0.8, -0.35), rng.randf_range(1.3, 1.9), rng.randf() * 0.2])
		s.append([Vector3(q + rng.randf_range(-0.3, 0.3), 2.2, 0.22), rng.randf_range(1.5, 2.1), rng.randf() * 0.4])
	# vchod: vylomené křídlo, za ním oheň
	_box(out, Vector3(0, 1.3, -1.4), Vector3(2.8, 2.7, 0.05), "#b84410", 1.0)
	for sx in [-1, 1]:
		_box(out, Vector3(sx * 1.4, 1.4, 0.05), Vector3(0.16, 2.7, 0.4), "#2a1238")
	_box(out, Vector3(0, 2.78, 0.05), Vector3(2.96, 0.16, 0.4), "#2a1238")
	var dr = _box(out, Vector3(-1.05, 1.25, 0.55), Vector3(1.25, 2.4, 0.08), "#3b1a4c")
	dr.rotation = Vector3(0, -0.9, 0.07)
	for i in 4:
		s.append([Vector3(-0.9 + i * 0.6, 0.1, -0.6), rng.randf_range(1.6, 2.3), rng.randf() * 0.2])
	# markýza: pruhy, část spadlá
	for i in 11:
		var a = _box(out, Vector3(-1.9 + i * 0.38, 3.12 - (maxf(0, i - 7) * 0.12), 0.7), Vector3(0.36, 0.06, 1.3), "#7a1f5c" if i % 2 else "#8c7a3a")
		a.rotation = Vector3(0.35, 0, -0.12 if i > 7 else 0.0)
	# římsa, střecha, ohořelé krovy
	_box(out, Vector3(0, 4.75, 0.08), Vector3(22.6, 0.3, 0.6), "#231a20")
	for i in 14:
		if i in [4, 5, 9]:
			continue
		var b = _box(out, Vector3(-10 + i * 1.55, 5.3, -0.9), Vector3(0.14, rng.randf_range(0.9, 2.0), 0.14), "#0d0908")
		b.rotation = Vector3(rng.randf_range(-0.4, 0.3), 0, rng.randf_range(-0.35, 0.35))
	for i in 24:
		s.append([Vector3(-10.6 + i * 0.92, 4.75 + rng.randf() * 0.2, -0.7), rng.randf_range(1.7, 3.1), rng.randf() * 0.5])
	# suť a papíry před domem
	for i in 46:
		var b = _box(out, Vector3(rng.randf_range(-10, 10), 0.14, rng.randf_range(0.5, 2.6)), Vector3(rng.randf_range(0.08, 0.4), rng.randf_range(0.05, 0.16), rng.randf_range(0.08, 0.3)), ["#33201c", "#17100f", "#40242a", "#5b574f"][rng.randi() % 4])
		b.rotation = Vector3(rng.randf(), rng.randf() * 3, rng.randf() * 0.5)
	for x in [-7.6, -4.4, 4.9, 7.9, 2.3]:
		s.append([Vector3(x, 0.05, 1.2 + rng.randf() * 0.8), rng.randf_range(0.6, 1.0), 0.3])
	# nápis: visí za jeden roh, později spadne
	out.add_child(sign_n)
	_box(sign_n, Vector3(3.4, -0.1, 0), Vector3(7.4, 1.5, 0.14), "#1a0f1e")
	for k in [[Vector3(3.4, 0.68, 0.05), Vector3(7.5, 0.08, 0.2)], [Vector3(3.4, -0.88, 0.05), Vector3(7.5, 0.08, 0.2)]]:
		_box(sign_n, k[0], k[1], "#7a5a20")
	var i = 0
	for ch in "VOXIE'S":
		var l = Label3D.new()
		l.text = ch
		l.font_size = 210
		l.outline_size = 18
		l.pixel_size = 0.006
		l.position = Vector3(0.55 + i * 0.96 - (0.2 if i > 4 else 0.0), -0.1, 0.12)
		sign_n.add_child(l)
		sign_l.append(l)
		i += 1
	out_m = _flames(out, s)
	_embers(out, Vector3(10, 2, 1), Vector3(0, 2.5, 0), 130)
	for p in [[Vector3(-6.5, 2.0, 3.2), 13.0, 4.2], [Vector3(6.5, 2.0, 3.2), 13.0, 4.2], [Vector3(0, 1.8, 3.6), 13.0, 4.6], [Vector3(0, 6.2, 1.6), 12.0, 1.6]]:
		_light(out, p[0], p[1], p[2], out_l)
	# rudá záře a kouř nad střechou
	var g = GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.62)
	g.fill_to = Vector2(1.0, 0.62)
	var gr = Gradient.new()
	gr.set_color(0, Color(0.42, 0.13, 0.03))
	gr.set_color(1, Color(0, 0, 0))
	g.gradient = gr
	var qm = QuadMesh.new()
	qm.size = Vector2(60, 26)
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = g
	m.disable_fog = true
	qm.material = m
	var glow = MeshInstance3D.new()
	glow.mesh = qm
	glow.position = Vector3(0, 6, -9)
	out.add_child(glow)
func _fl(arr: Array, k: float) -> void:
	for l in arr:
		l[0].light_energy = l[1] * k * randf_range(0.82, 1.1)
func burn_room(p: Vector3, k: float) -> void:
	out.visible = false
	room.visible = k > 0.0
	room.position = p
	room_m.set_shader_parameter("amount", k)
	_fl(room_l, k)
static func _e(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)
## t = čas celé scény (venku od 10,4 s)
func burn_out(t: float) -> void:
	room.visible = false
	out.visible = true
	out_m.set_shader_parameter("amount", 1.0)
	_fl(out_l, 1.0)
	# nápis nejdřív visí nakřivo, v 19,2 s se utrhne
	var f = clampf((t - 19.2) / 0.75, 0, 1)
	sign_n.position = Vector3(-3.4, 4.05 - 3.1 * f * f, 0.32 + 0.75 * f)
	sign_n.rotation = Vector3(-0.35 * f, 0, -0.05 - 0.07 * _e(15.0, 15.4, t) - sin(t * 2.1) * 0.006 + 0.14 * f)
	for i in sign_l.size():
		var on = f < 0.5 and fmod(t * 2.3 + i * 1.7, 5.0) > (0.35 if i != 3 else 3.2)
		sign_l[i].modulate = Color(1.0, 0.72, 0.25) if on else Color(0.22, 0.10, 0.08)
		sign_l[i].outline_modulate = Color(0.45, 0.08, 0.3) if on else Color(0.05, 0.02, 0.03)
	# duše: dívají se do ohně, otočí se k nám, Ema zamává, pak spolu odletí
	var a = _e(11.6, 13.4, t) * (1.0 - _e(22.6, 24.2, t))
	var turn = _e(14.0, 15.4, t)
	var up = pow(clampf((t - 20.8) / 3.6, 0, 1), 1.7) * 3.4
	var wave = _e(17.2, 17.9, t) * (1.0 - _e(20.0, 20.7, t))
	voj.position = Vector3(-0.45, 0.12 + sin(t * 1.3) * 0.04 + up, 7.7)
	ema.position = Vector3(0.36, 0.12 + sin(t * 1.5 + 1.0) * 0.05 + up * 1.06, 7.8)
	voj.rotation.y = PI * (1.0 - turn) + 0.12 * turn
	ema.rotation.y = -PI * (1.0 - turn) - 0.14 * turn
	voj.show_a(a)
	ema.show_a(a)
	voj.light.light_energy = 0.7 * a
	ema.light.light_energy = 0.7 * a
	var br = sin(t * 1.6) * 0.03
	var look = _e(20.6, 21.6, t) * 0.4
	_pose(voj, Vector3(br, 0, -0.10), Vector3(-0.16 - br, 0, 0.42), Vector3(0.10 * sin(t * 1.1) * turn - look, 0.28 * turn * (1.0 - _e(20.4, 21.0, t)), 0))
	_pose(ema, Vector3(-0.2, 0, -0.5), Vector3(-0.1, 0, 0.12 + wave * (2.45 + sin(t * 8.0) * 0.28)), Vector3(-look, -0.24 * turn * wave, 0.10 * wave))
func stop() -> void:
	room.visible = false
	out.visible = false
