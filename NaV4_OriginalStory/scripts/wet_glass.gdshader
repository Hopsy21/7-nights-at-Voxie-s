shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// kapky a stružky na skle
uniform float flash = 0.0;
uniform float off = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
void fragment() {
	vec2 u = UV + vec2(off, 0.0);
	float v = 0.0;
	vec2 g = u * vec2(17.0, 30.0); vec2 i = floor(g); vec2 f = fract(g) - .5;
	float r = h(i); vec2 o = vec2(h(i + 3.1), h(i + 7.7)) - .5;
	float life = fract(TIME * .11 * (.5 + r) + r * 7.0);
	float d = length((f - o * .55) * vec2(1.0, .72));
	float rad = .20 * r * (1.0 - life * .8);
	v += step(.45, r) * (smoothstep(rad, rad * .55, d) * .35 + smoothstep(.07, .0, length(f - o * .55 + vec2(rad * .4, rad * .4))) * .7 * step(.6, r));
	float cx = floor(u.x * 13.0); float rr = h(vec2(cx, 5.0));
	float yy = fract(TIME * (.05 + .16 * rr) + rr * 11.0) * 1.35 - .1;
	float wob = .16 * sin(u.y * 26.0 + rr * 40.0) + .10 * sin(u.y * 61.0 + rr * 9.0);
	float dx = abs(fract(u.x * 13.0) - .5 + wob);
	v += step(.40, rr) * (smoothstep(.10, .0, dx) * smoothstep(yy - .55, yy, u.y) * step(u.y, yy) * .30 + smoothstep(.17, .05, length(vec2(dx, (u.y - yy) * 7.0))) * .75);
	ALBEDO = vec3(.38, .47, .68) * (v * (.42 + flash * 2.0) + .018 + flash * .05);
}
