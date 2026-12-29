shader_type canvas_item;
// Uncanny část kazety: obličej se protáhne, oči zvětší, barvy umřou.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float amt = 0.0;      // síla
uniform float pull = 0.0;     // protažení obličeje
uniform float inv = 0.0;      // negativ
uniform vec2 face = vec2(0.5, 0.45);
uniform float r = 0.25;       // velikost hlavy (podíl výšky)
uniform float asp = 1.78;
uniform vec3 eye = vec3(0.6, -0.1, 0.5);   // oči: x, y, poloměr (v násobcích r)
uniform float tilt = 0.0;     // náklon hlavy
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - face; d.x *= asp;
	float near = smoothstep(2.3 * r, 0.5 * r, length(d * vec2(1.0, 0.62)));
	float low = smoothstep(-0.15 * r, 0.9 * r, d.y);
	d.y /= 1.0 + 1.15 * pull * near * low;                               // brada dolů
	d.x /= 1.0 + 0.42 * pull * near * smoothstep(0.1 * r, 0.8 * r, d.y); // úsměv do stran
	d.x *= 1.0 + 0.22 * pull * near * (1.0 - low);
	float hole = 0.0, dot_ = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 e = vec2(i == 0 ? -eye.x : eye.x, eye.y) * r;
		e = vec2(e.x * cos(tilt) + e.y * sin(tilt), e.y * cos(tilt) - e.x * sin(tilt));
		float q = length(d - e) / (eye.z * r);
		float k = smoothstep(0.45, 1.0, pull);
		hole = max(hole, (1.0 - smoothstep(0.55, 1.0, q)) * k);         // oči se propadnou do tmy
		dot_ = max(dot_, (1.0 - smoothstep(0.07, 0.13, q)) * k);        // a zůstane jen bod
		d = e + (d - e) * mix(1.0, mix(0.6, 1.0, smoothstep(0.0, 1.0, q)), pull * 0.8);
	}
	d.x += amt * 0.004 * sin(uv.y * 34.0 + TIME * 1.7);
	d.x /= asp;
	vec3 c = texture(scr, face + d).rgb;
	float g = dot(c, vec3(0.35, 0.5, 0.15));
	g = smoothstep(0.02, 0.62, g);
	g = mix(g * (1.0 - hole), 1.0, dot_);
	g += (h(floor(uv * vec2(420.0, 240.0)) + floor(TIME * 18.0)) - 0.5) * 0.16;
	vec3 m = mix(vec3(g) * vec3(0.93, 1.0, 0.90), 1.0 - vec3(g), inv);
	COLOR = vec4(mix(c, m, amt), 1.0);
}
