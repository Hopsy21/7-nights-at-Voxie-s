extends Node3D
## Duše (Ema, Vojtěch) a Squirmův hologram.
const GHOST := """shader_type spatial; render_mode unshaded, blend_add, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.6, 0.85, 1.0); uniform float a = 1.0; uniform float eye = 0.0; varying vec3 wp; varying float ly;
void vertex(){ vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x; w.x += sin(w.y * 5.0 + TIME * 2.0) * 0.012; wp = w; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; }
void fragment(){ float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6); float s = 0.88 + 0.12 * sin(wp.y * 26.0 - TIME * 3.0); vec3 c = mix(col * (0.20 + 0.95 * f) * s, vec3(1.0), eye); ALBEDO = c * a; ALPHA = 1.0; }"""
const HOLO := """shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform float a = 1.0; uniform float off = 0.0; uniform float glitch = 0.0; varying vec3 wp; varying float py;
float h(float x){ return fract(sin(x * 91.7) * 4375.5); }
void vertex(){ py = VERTEX.y; float bn = floor(VERTEX.y * 14.0); float g = step(0.86 - glitch * 0.5, h(bn + floor(TIME * 14.0))) * (h(bn * 3.1 + floor(TIME * 22.0)) - 0.5) * (0.12 + glitch * 0.7); VERTEX.x += g;
	VERTEX.y = mix(VERTEX.y, 0.72, smoothstep(0.0, 0.55, off)); VERTEX.x *= 1.0 + smoothstep(0.1, 0.5, off) * 0.7; VERTEX.xz *= 1.0 - smoothstep(0.55, 1.0, off); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.2); float s = step(0.42, fract(wp.y * 42.0 - TIME * 1.4)); float band = smoothstep(0.93, 1.0, fract(wp.y * 0.6 - TIME * 0.45)); float fl = 0.78 + 0.22 * step(0.3, h(floor(TIME * 18.0)));
	vec3 c = mix(vec3(0.05, 0.75, 1.0), vec3(0.6, 1.0, 1.0), f) * (0.16 + 0.75 * f) * (0.35 + 0.65 * s) * fl + vec3(0.1, 0.5, 0.6) * band; c += vec3(0.7, 1.0, 1.0) * smoothstep(0.2, 0.55, off) * 1.2; ALBEDO = c * a; ALPHA = 1.0; }"""
var mats := []
var light := OmniLight3D.new()
var dust := CPUParticles3D.new()
var body: Node3D
static func _sh(code: String) -> Shader:
	var s = Shader.new()
	s.code = code
	return s
func ghost(path: String, col: Color) -> Node3D:
	body = load(path).instantiate()
	add_child(body)
	var sh = _sh(GHOST)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m = ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
		var o = mi.get_active_material(0)
		if o is StandardMaterial3D and o.emission_enabled and mi.get_aabb().get_longest_axis_size() < 0.07:
			m.set_shader_parameter("eye", 1.0)
		mi.material_override = m
		mats.append(m)
	light.light_color = col
	light.omni_range = 5.0
	light.position.y = 1.0
	add_child(light)
	dust.amount = 36
	dust.lifetime = 2.2
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.22, 0.5, 0.15)
	dust.position.y = 0.7
	dust.gravity = Vector3(0, -0.15, 0)
	dust.initial_velocity_max = 0.15
	dust.scale_amount_min = 0.3
	var q = QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var pm = StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.albedo_color = col
	pm.disable_fog = true
	q.material = pm
	dust.mesh = q
	add_child(dust)
	show_a(0.0)
	return self
func hologram(path: String) -> Node3D:
	var mi = MeshInstance3D.new()
	mi.mesh = load(path)
	body = mi
	add_child(mi)
	var m = ShaderMaterial.new()
	m.shader = _sh(HOLO)
	mi.material_override = m
	mats.append(m)
	light.light_color = Color("#40d8ff")
	light.omni_range = 4.0
	light.position.y = 0.8
	add_child(light)
	show_a(0.0)
	return self
func show_a(v: float) -> void:
	visible = v > 0.001
	dust.emitting = v > 0.2
	light.light_energy = 1.6 * v
	for m in mats:
		m.set_shader_parameter("a", v)
func holo(glitch: float, off: float) -> void:
	mats[0].set_shader_parameter("glitch", glitch)
	mats[0].set_shader_parameter("off", off)
