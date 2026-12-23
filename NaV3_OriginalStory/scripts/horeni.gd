extends RefCounted
## Shoření postavy: látka prohořívá a pod ní se objevuje ohořelá kostra (druhý model se stejnými klouby).
const CODE := """shader_type spatial; render_mode cull_disabled;
uniform float k = -1.0; uniform bool inner = false; uniform vec3 off; uniform vec4 base : source_color = vec4(1.0); uniform float ro = 0.8; uniform float me = 0.0; uniform vec3 emi = vec3(0.0); uniform float eg = 1.0; uniform float vc = 1.0; uniform sampler2D nz : repeat_enable, filter_linear;
varying vec3 bp;
void vertex(){ bp = VERTEX + off; }
void fragment(){
	vec3 c = base.rgb * mix(vec3(1.0), COLOR.rgb, vc);
	float n = texture(nz, vec2(bp.x + bp.z * 0.7, bp.y + bp.z * 0.3) * 0.55).r * 0.7 + texture(nz, vec2(bp.x - bp.z, bp.y) * 1.7).r * 0.3;
	float f = clamp(bp.y / 2.4, 0.0, 1.0) * 0.34 + smoothstep(0.22, 0.78, n) * 0.66; vec3 e = emi * eg;
	if (inner) { if (f > k) discard; e += vec3(1.0, 0.28, 0.03) * smoothstep(0.05, 0.0, k - f) * 1.3; }
	else { if (f < k) discard; float d = f - k; float ch = smoothstep(0.34, 0.06, d); c = mix(c, vec3(0.02, 0.016, 0.014), ch); e = mix(e, vec3(0.0), ch * 0.6) + vec3(1.0, 0.30, 0.04) * smoothstep(0.022, 0.0, d) * 1.8; }
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; EMISSION = e; if (!FRONT_FACING) NORMAL = -NORMAL;
}"""
var a: Node3D
var b: Node3D
var pairs := []
var mats := []
func setup(alive: Node3D, burnt: Node3D, noise: Texture2D) -> void:
	a = alive
	b = burnt
	var sh = Shader.new()
	sh.code = CODE
	for r in [a, b]:
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			var off = Vector3.ZERO
			var q = mi
			while q != r:
				off += q.position
				q = q.get_parent()
			for s in mi.mesh.get_surface_count():
				var o = mi.get_active_material(s)
				if not (o is StandardMaterial3D):
					continue
				var m = ShaderMaterial.new()
				m.shader = sh
				m.set_shader_parameter("nz", noise)
				m.set_shader_parameter("inner", r == b)
				m.set_shader_parameter("off", off)
				m.set_shader_parameter("base", o.albedo_color)
				m.set_shader_parameter("ro", o.roughness)
				m.set_shader_parameter("me", o.metallic * 0.7)
				m.set_shader_parameter("vc", 1.0 if o.vertex_color_use_as_albedo else 0.0)
				if o.emission_enabled:
					m.set_shader_parameter("emi", Vector3(o.emission.r, o.emission.g, o.emission.b) * minf(o.emission_energy_multiplier, 1.4))
				mi.set_surface_override_material(s, m)
				mats.append(m)
	for n in a.find_children("*", "Node3D", true, false):
		var w = b.find_child(n.name, true, false)
		if w:
			pairs.append([n, w])
	set_k(0.0)
## 0 = celý, 1 = jen kostra
func set_k(k: float, eyes := 1.0) -> void:
	for m in mats:
		m.set_shader_parameter("k", lerpf(-0.36, 1.02, k))
		m.set_shader_parameter("eg", eyes)
	b.visible = k > 0.001
func sync() -> void:
	if b.visible:
		for p in pairs:
			p[1].transform = p[0].transform
