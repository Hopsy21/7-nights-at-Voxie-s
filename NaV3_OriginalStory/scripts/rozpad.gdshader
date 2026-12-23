shader_type spatial;
render_mode cull_disabled;
// Exponát v požáru: zčerná, prohoří a rozpadne se na kousky, které spadnou na zem.
uniform float t = -99.0;           // sekundy od začátku rozpadu
uniform float land = 0.0;          // výška země v souřadnicích modelu
uniform float top = 2.4;
uniform float sc = 1.0;            // měřítko (rychlost pádu)
uniform float spread = 0.5;
uniform vec4 base : source_color = vec4(1.0);
uniform sampler2D tx : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
uniform float ro = 0.8; uniform float me = 0.0; uniform float vc = 0.0; uniform vec3 emi = vec3(0.0);
varying vec3 bp; varying float hot;
mat3 rot(vec3 a, float g){ float c = cos(g), s = sin(g), k = 1.0 - c; return mat3(vec3(a.x*a.x*k+c, a.x*a.y*k+a.z*s, a.x*a.z*k-a.y*s), vec3(a.x*a.y*k-a.z*s, a.y*a.y*k+c, a.y*a.z*k+a.x*s), vec3(a.x*a.z*k+a.y*s, a.y*a.z*k-a.x*s, a.z*a.z*k+c)); }
void vertex(){
	bp = VERTEX; hot = 0.0; vec3 c = CUSTOM0.xyz; float r = CUSTOM0.w; float r2 = fract(r * 57.3), r3 = fract(r * 191.7);
	float u = t - clamp((top - c.y) / max(0.1, top - land), 0.0, 1.0) * 1.4 - r * 1.5;
	if (t > -90.0 && u > -0.8) {
		float h = max(0.01, c.y - land - (0.03 + 0.16 * r2) / sc); float T = sqrt(2.0 * h * sc / 9.0); float p = clamp(u / T, 0.0, 1.0); float af = max(0.0, u - T); float b = abs(sin(af * 10.0)) * exp(-af * 7.0) * 0.07 / sc;
		vec3 ax = normalize(vec3(r - 0.5, r2 - 0.5, r3 - 0.45)); float pre = smoothstep(-0.8, 0.0, u) * (1.0 - p);
		mat3 R = rot(ax, (r3 - 0.5) * 5.0 * p + pre * 0.12 * sin(TIME * 40.0 + r * 90.0));
		VERTEX = c + R * (VERTEX - c) + vec3((r2 - 0.5) * spread * p, -h * p * p + b, (r3 - 0.5) * spread * p); NORMAL = R * NORMAL; hot = p;
	}
}
void fragment(){
	vec3 c = base.rgb * mix(vec3(1.0), COLOR.rgb, vc) * texture(tx, UV).rgb; vec3 q = bp * sc; vec3 e = emi; float rr = ro, mm = me;
	if (t > -90.0) {
		float n = texture(nz, vec2(q.x + q.z * 0.7, q.y + q.z * 0.3) * 0.8).r; float d = texture(nz, vec2(q.x - q.z, q.y * 1.1) * 2.1).r;
		float k = clamp((t + 9.0) / 9.0, 0.0, 1.6) + (n - 0.5) * 0.9; float ch = smoothstep(0.1, 0.7, k);
		c = mix(c, vec3(0.05, 0.042, 0.038) * (0.6 + d), ch); rr = mix(rr, 0.97, ch); mm *= 1.0 - ch * 0.7; e *= 1.0 - smoothstep(0.75, 1.0, (t + 9.0) / 9.0);
		float fade = 1.0 - 0.8 * smoothstep(6.0, 26.0, t);
		e += vec3(1.0, 0.27, 0.035) * (smoothstep(0.08, 0.2, k) * (1.0 - smoothstep(0.2, 0.42, k)) * 0.9 + smoothstep(0.05, 0.0, abs(d - 0.5)) * smoothstep(0.35, 0.7, k) * 1.1 * fade);
		if (ch > 0.9 && d < 0.30 + 0.06 * hot && k > 1.05) discard;
	}
	ALBEDO = c; ROUGHNESS = rr; METALLIC = mm; EMISSION = e; if (!FRONT_FACING) NORMAL = -NORMAL;
}
