shader_type canvas_item;
// VHS: posun barev, rolující pruh, roztřesené řádky, šum a vinětace
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amt = 1.0;
uniform float glitch = 0.0;
uniform float grain = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	float ln = floor(uv.y * 260.0);
	float j = (rnd(vec2(ln, floor(t * 24.0))) - 0.5) * 0.0012 * amt;
	float by = fract(t * 0.06);
	float band = smoothstep(0.035, 0.0, abs(uv.y - by));
	float g = glitch * (rnd(vec2(floor(uv.y * 28.0), floor(t * 30.0))) - 0.5) * 0.06;
	uv.x += j + band * 0.006 * amt + g;
	float ca = 0.0016 * amt + glitch * 0.007;
	vec3 c = vec3(texture(screen_tex, uv + vec2(ca, 0.0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(ca, 0.0)).b);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.1 * amt);
	c *= 0.94 + 0.06 * sin(SCREEN_UV.y * 1440.0);
	c += band * 0.05 * amt;
	c += (rnd(SCREEN_UV * 917.0 + fract(t)) - 0.5) * (0.05 * amt + grain + glitch * 0.3);
	vec2 v = SCREEN_UV - 0.5;
	c *= 1.0 - 0.6 * amt * dot(v, v);
	COLOR = vec4(c, 1.0);
}
