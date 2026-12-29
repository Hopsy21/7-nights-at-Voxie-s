shader_type canvas_item;
// Obraz kazety. V uncanny části se obličej protáhne, oči propadnou do tmy a barvy umřou.
uniform float amt = 0.0;
uniform float pull = 0.0;
uniform float inv = 0.0;
uniform float glitch = 0.0;
uniform vec2 face = vec2(0.5, 0.45);
uniform float r = 0.25;
uniform float asp = 1.78;
uniform vec2 e0 = vec2(-0.1, 0.0);
uniform vec2 e1 = vec2(0.1, 0.0);
uniform float er = 0.05;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
void fragment() {
	vec2 d = UV - face; d.x *= asp;
	float near = smoothstep(2.3 * r, 0.5 * r, length(d * vec2(1.0, 0.62)));
	float low = smoothstep(-0.15 * r, 0.9 * r, d.y);
	d.y /= 1.0 + 1.15 * pull * near * low;
	d.x /= 1.0 + 0.42 * pull * near * smoothstep(0.1 * r, 0.8 * r, d.y);
	d.x *= 1.0 + 0.22 * pull * near * (1.0 - low);
	float hole = 0.0, dot_ = 0.0;
	float k = smoothstep(0.45, 1.0, pull);
	for (int i = 0; i < 2; i++) {
		vec2 e = i == 0 ? e0 : e1;
		float q = length(d - e) / (er * 1.55);
		hole = max(hole, (1.0 - smoothstep(0.6, 1.0, q)) * k);
		dot_ = max(dot_, (1.0 - smoothstep(0.08, 0.15, q)) * k);
		d = e + (d - e) * mix(1.0, mix(0.6, 1.0, smoothstep(0.0, 1.0, q)), pull * 0.8);
	}
	d.x += amt * 0.004 * sin(UV.y * 34.0 + TIME * 1.7);
	float b = floor(UV.y * 22.0);
	d.x += glitch * (h(vec2(b, floor(TIME * 20.0))) - 0.5) * 0.28;
	d.x /= asp;
	vec2 uv = clamp(face + d, 0.0, 1.0);
	vec3 c = vec3(texture(TEXTURE, uv + vec2(0.0016 + glitch * 0.01, 0.0)).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - vec2(0.0016 + glitch * 0.01, 0.0)).b);
	float g = smoothstep(0.02, 0.62, dot(c, vec3(0.38, 0.45, 0.17)));
	g = mix(g * (1.0 - hole), 1.0, dot_);
	g += (h(floor(UV * vec2(420.0, 240.0)) + floor(TIME * 18.0)) - 0.5) * 0.16;
	vec3 m = mix(vec3(g) * vec3(0.93, 1.0, 0.90), 1.0 - vec3(g), inv);
	c += (h(floor(UV * vec2(480.0, 270.0)) + floor(TIME * 24.0)) - 0.5) * 0.05;
	c = pow(c, vec3(0.86)) * 1.12;
	COLOR = vec4(mix(c, m, amt), 1.0);
}
