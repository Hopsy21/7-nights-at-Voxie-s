class_name Look
## "Filmový" vzhled animatroniků: měkčí stíny, lesk a barevné obrysové světlo jako na logu.
## Nahrazuje materiály 1:1 (žádné další vykreslování), svítící a průhledné části nechává být.
const CODE = "shader_type spatial;
render_mode CULL;
uniform vec4 col : source_color = vec4(1.0);
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D emt : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float emk = 0.0;
uniform float use_vc = 0.0;
uniform float vc_srgb = 0.0;
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float nscale = 0.0;
uniform vec3 uvs = vec3(1.0);
uniform vec3 uvo = vec3(0.0);
uniform vec3 rim_l : source_color = vec3(1.0, 0.25, 0.75);
uniform vec3 rim_r : source_color = vec3(0.4, 0.45, 1.0);
uniform float rim = 1.0;
uniform float stage = 0.0;
varying vec3 vc;
void vertex() {
	vc = mix(vec3(1.0), COLOR.rgb, use_vc);
	vc = mix(vc, pow(vc, vec3(2.2)), vc_srgb * use_vc);
	UV = UV * uvs.xy + uvo.xy;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 o = texture(orm, UV).rgb;
	vec3 al = col.rgb * t.rgb * vc;
	float gy = dot(al, vec3(0.3, 0.59, 0.11));
	ALBEDO = max(mix(vec3(gy), al, 1.14), vec3(0.0));
	METALLIC = metal * o.b;
	ROUGHNESS = clamp(rough * o.g, 0.08, 1.0);
	NMAP
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	ALBEDO *= mix(0.62, 1.06, smoothstep(-0.9, 0.7, up));
	float side = smoothstep(0.30, 0.95, abs(NORMAL.x)) * 0.55;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.8);
	vec3 rc = mix(rim_l, rim_r, smoothstep(-0.35, 0.35, NORMAL.x));
	EMISSION = rc * (ALBEDO * 1.3 + 0.16) * (f * 2.2 + side) * stage * (0.35 + 0.65 * smoothstep(-0.6, 0.6, NORMAL.y)) + texture(emt, UV).rgb * emk;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = clamp((nl + 0.22) / 1.22, 0.0, 1.0);
	d *= d * 0.35 + 0.65;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI * (1.0 - METALLIC * 0.55);
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float g = exp2(9.0 * (1.0 - ROUGHNESS) + 1.0);
	vec3 f0 = mix(vec3(0.05), ALBEDO, METALLIC);
	SPECULAR_LIGHT += f0 * pow(nh, g) * (g + 8.0) * 0.11 * (1.0 - ROUGHNESS * 0.8) * clamp(nl * 4.0, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float ed = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.6);
	vec3 rc = mix(rim_l, rim_r, smoothstep(-0.35, 0.35, NORMAL.x)) * (ALBEDO * 1.4 + 0.18);
	float side = smoothstep(0.30, 0.95, abs(NORMAL.x)) * 0.35;
	float lum = dot(LIGHT_COLOR, vec3(0.3, 0.5, 0.2)) * ATTENUATION / PI;
	SPECULAR_LIGHT += rc * (ed * 1.6 + side) * rim * lum * clamp(nl + 0.7, 0.0, 1.0);
}
"
static var shaders = {}
static var cache = {}
static var mats: Array = []

static func _sh(cull: String, nm: bool) -> Shader:
	var k = cull + str(nm)
	if not shaders.has(k):
		var s = Shader.new()
		s.code = CODE.replace("CULL", cull).replace("NMAP", "NORMAL_MAP = texture(nrm, UV).rgb; NORMAL_MAP_DEPTH = nscale;" if nm else "")
		shaders[k] = s
	return shaders[k]

static func conv(m: Material, l: Color, r: Color, lv := false) -> Material:
	if not (m is StandardMaterial3D) or m.shading_mode == 0 or m.transparency != 0 or (m.emission_enabled and not lv) or m.billboard_mode != 0 or m.next_pass != null: return null
	if cache.has(m): return cache[m]
	var s = ShaderMaterial.new()
	s.shader = _sh(["cull_back", "cull_front", "cull_disabled"][m.cull_mode], m.normal_enabled and m.normal_texture != null)
	s.set_shader_parameter("col", m.albedo_color)
	if m.albedo_texture: s.set_shader_parameter("tex", m.albedo_texture)
	if m.roughness_texture: s.set_shader_parameter("orm", m.roughness_texture)
	elif m.metallic_texture: s.set_shader_parameter("orm", m.metallic_texture)
	if m.normal_enabled and m.normal_texture:
		s.set_shader_parameter("nrm", m.normal_texture); s.set_shader_parameter("nscale", m.normal_scale)
	s.set_shader_parameter("use_vc", 1.0 if m.vertex_color_use_as_albedo else 0.0)
	s.set_shader_parameter("vc_srgb", 1.0 if m.vertex_color_is_srgb else 0.0)
	s.set_shader_parameter("rough", m.roughness * 0.86)
	s.set_shader_parameter("metal", m.metallic)
	s.set_shader_parameter("uvs", m.uv1_scale); s.set_shader_parameter("uvo", m.uv1_offset)
	s.set_shader_parameter("rim_l", l); s.set_shader_parameter("rim_r", r)
	cache[m] = s; mats.append(s)
	return s

static func apply(n: Node, l: Color, r: Color, lv := []) -> int:
	if n == null: return 0
	var c = 0
	for mi in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		if mi.material_override != null: 
			var o = conv(mi.material_override, l, r, mi.material_override in lv)
			if o: mi.material_override = o; c += 1
			continue
		for i in mi.mesh.get_surface_count():
			var s = conv(mi.get_active_material(i), l, r, mi.get_active_material(i) in lv)
			if s: mi.set_surface_override_material(i, s); c += 1
	return c

## obrysové světlo navíc: 0 ve hře (postavy ve tmě zůstanou ve tmě), >0 v menu a extras
static var _st = -1.0
static func stage(v: float) -> void:
	if absf(v - _st) < 0.004: return
	_st = v
	for s in mats: s.set_shader_parameter("stage", v)

## materiály, které hra za běhu mění (oči Cocoy): přenese změny z původního materiálu
static var _last = {}
static func live(list: Array) -> void:
	for m in list:
		var s = cache.get(m)
		if s == null: continue
		var k = [m.albedo_texture, m.albedo_color, m.emission_enabled, m.emission_texture, m.emission, m.emission_energy_multiplier]
		if _last.get(m) == k: continue
		_last[m] = k
		s.set_shader_parameter("tex", m.albedo_texture)
		s.set_shader_parameter("col", m.albedo_color)
		s.set_shader_parameter("emt", m.emission_texture)
		s.set_shader_parameter("emk", m.emission_energy_multiplier * m.emission.get_luminance() if m.emission_enabled and m.emission_texture else 0.0)
