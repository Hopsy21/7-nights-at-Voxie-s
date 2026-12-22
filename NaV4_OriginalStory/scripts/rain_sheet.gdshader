shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float speed = 2.2;
uniform float dens = 60.0;
uniform float flash = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }
float lay(vec2 u, float s, float k) {
	u.x += u.y * .10 * k;
	vec2 g = vec2(u.x * dens * s, u.y * 3.4 * s + TIME * speed * (1.0 + .25 * k) + h(vec2(floor(u.x * dens * s), k)) * 9.0);
	vec2 f = fract(g);
	float r = h(floor(g) + k);
	return step(.52, r) * smoothstep(.34, .06, abs(f.x - .5)) * smoothstep(.0, .5, f.y) * smoothstep(.62, .52, f.y);
}
void fragment() {
	float a = lay(UV, 1.0, 1.0) * .8 + lay(UV + .37, 1.7, 2.0) * .5 + lay(UV + .71, 2.6, 3.0) * .35;
	ALBEDO = vec3(.42, .50, .70) * a * (.32 + flash * 1.6);
}
