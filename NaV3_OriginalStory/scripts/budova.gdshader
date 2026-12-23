shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Budova Frights & Hides. Každý kousek je skutečná část stavby: nejdřív zčerná, pak praskne a spadne.
// CUSTOM0 = závěs kousku xyz + čas vznícení, CUSTOM1 = typ, náhoda, směr osy, výška dopadu, CUSTOM2 = posun x, z, čas pádu, koncový úhel
// UV2.x = druh povrchu, UV2.y = svítivost
uniform float fire = -1.0;
uniform float power = 1.0;
uniform float crush = -1.0;   // závěr: spadne i to, co po požáru ještě stálo
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 vcol; varying vec2 kind; varying float vt0; varying float vr; varying vec3 wp; varying float held;
mat3 rot(vec3 a, float g){ float c = cos(g), s = sin(g), k = 1.0 - c; return mat3(vec3(a.x*a.x*k+c, a.x*a.y*k+a.z*s, a.x*a.z*k-a.y*s), vec3(a.x*a.y*k-a.z*s, a.y*a.y*k+c, a.y*a.z*k+a.x*s), vec3(a.x*a.z*k+a.y*s, a.y*a.z*k-a.x*s, a.z*a.z*k+c)); }
void vertex(){
	vcol = COLOR.rgb; kind = UV2; vt0 = CUSTOM0.w; vr = CUSTOM1.y; wp = VERTEX; held = 1.0;
	float ty = CUSTOM1.x; float u = fire - CUSTOM2.z;
	if (fire >= 0.0 && ty > 0.5) {
		vec3 pv = CUSTOM0.xyz; vec3 ax = vec3(cos(CUSTOM1.z), 0.0, sin(CUSTOM1.z)); float ang = CUSTOM2.w; float pre = smoothstep(-2.6, 0.0, u);
		if (ty < 1.5) {                       // volný pád: praskne, povolí a dopadne
			float h = max(0.02, pv.y - CUSTOM1.w); float T = sqrt(2.0 * h / 9.0); float p = clamp(u / T, 0.0, 1.0);
			float after = max(0.0, u - T); float b = abs(sin(after * 9.0)) * exp(-after * 6.0) * 0.12 * step(0.001, after);
			mat3 R = rot(ax, ang * p + pre * 0.05 * sin(vr * 40.0) + b * 0.5);
			VERTEX = pv + R * (VERTEX - pv) + vec3(CUSTOM2.x * p, -h * p * p + b, CUSTOM2.y * p); NORMAL = R * NORMAL;
			VERTEX.y -= pre * 0.03 * (1.0 - p);
			held = 1.0 - p;
		} else {                              // trám zlomený uprostřed: visí za jeden konec
			float p = clamp(u / 0.75, 0.0, 1.0); float a2 = max(0.0, u - 0.75); float b = sin(a2 * 11.0) * exp(-a2 * 3.0) * 0.05;
			mat3 R = rot(ax, ang * (p * p + b * step(0.001, a2)) + ang * 0.05 * pre * (1.0 - p)); VERTEX = pv + R * (VERTEX - pv); NORMAL = R * NORMAL;
		}
	}
	if (crush >= 0.0 && (ty < 0.5 || ty > 1.5) && CUSTOM0.y > 0.08) {
		vec3 q = CUSTOM0.xyz; float uu = crush - vr * 2.2 - (4.0 - min(q.y, 4.0)) * 0.35; float land = 0.05 + 0.45 * fract(vr * 17.3);
		float T2 = sqrt(2.0 * max(0.02, q.y - land) / 9.0); float p2 = clamp(uu / T2, 0.0, 1.0); float aa = (fract(vr * 7.7) - 0.5) * 6.2832;
		mat3 R2 = rot(vec3(cos(aa), 0.0, sin(aa)), (0.7 + fract(vr * 31.0)) * p2);
		vec3 o = R2 * (VERTEX - q); o.y *= mix(1.0, 0.28, p2); NORMAL = R2 * NORMAL;      // dopadne naplocho do hromady suti
		VERTEX = q + o + vec3(sin(vr * 50.0) * 0.8 * p2, -(q.y - land) * p2 * p2, cos(vr * 70.0) * 0.8 * p2);
	}
}
float h21(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){
	int k = int(kind.x + 0.5); vec2 q = UV; vec3 c = vcol; float ro = 0.88, me = 0.0;
	float n = texture(noise_tex, q * 0.31 + vr * 0.0).r, n2 = texture(noise_tex, q * 1.7).r;
	if (k == 1) { float s = step(0.5, fract(q.x * 2.2)); c *= mix(0.86, 1.06, s); vec2 g = abs(fract(q * vec2(2.2, 2.2) + vec2(0.0, 0.5 * floor(mod(q.x * 2.2, 2.0)))) - 0.5); c = mix(c, c * 1.55 + 0.02, step(g.x + g.y, 0.16) - step(g.x + g.y, 0.07)); c *= 0.72 + 0.5 * n; c = mix(c, c * vec3(0.55, 0.45, 0.35), smoothstep(0.56, 0.72, n) * 0.7); }
	else if (k == 2) { float g = texture(noise_tex, q * vec2(0.35, 5.0)).r; c *= 0.62 + 0.72 * g; ro = 0.7; }
	else if (k == 3) { c *= 0.80 + 0.35 * n; c *= 1.0 - 0.35 * step(0.80, h21(floor(q * 90.0))); c = mix(c, vec3(0.30, 0.20, 0.10), smoothstep(0.58, 0.70, texture(noise_tex, q * 0.17 + 0.37).r) * 0.55); }
	else if (k == 4) { vec2 f = fract(q * 1.6667); vec2 id = floor(q * 1.6667); float ch = mod(id.x + id.y, 2.0); c = mix(c, c * 0.16, ch); c *= 0.75 + 0.5 * n; c *= 0.9 + 0.2 * h21(id); float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)); c *= smoothstep(0.0, 0.02, e) * 0.7 + 0.3; ro = 0.28 + 0.45 * n2; }
	else if (k == 5) { vec2 b = q * vec2(4.2, 12.0); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b); float m = step(0.05, f.x) * step(0.12, f.y); c = mix(vec3(0.24, 0.22, 0.20), c * (0.65 + 0.6 * h21(floor(b))), m) * (0.7 + 0.5 * n2); }
	else if (k == 6) { me = 0.75; ro = 0.35 + 0.3 * n2; c *= 0.75 + 0.4 * n; }
	else if (k == 7) { ro = 0.12; me = 0.1; }
	else c *= 0.82 + 0.34 * n2;
	vec3 em = vcol * kind.y * power * (k == 7 ? 1.0 : 0.8);
	if (fire >= 0.0) {
		float wn = texture(noise_tex, vec2(wp.x + wp.z * 0.7, wp.y + wp.z * 0.4) * 0.45).r; float det = texture(noise_tex, vec2(wp.x - wp.z, wp.y * 1.2 + wp.x * 0.3) * 0.8).r;
		float t = (fire - vt0) / 11.0 + (wn - 0.5) * 1.5; bool wood = k != 5 && k != 4 && k != 6;
		float ch = smoothstep(0.0, 0.55, t) * (wood ? 0.97 : 0.80); c = mix(c, vec3(0.075, 0.062, 0.056) + 0.07 * det, ch); ro = mix(ro, 0.95, ch); me *= 1.0 - ch * 0.8;
		float edge = smoothstep(0.03, 0.09, t + (det - 0.5) * 0.12) * (1.0 - smoothstep(0.09, 0.19, t + (det - 0.5) * 0.12)); float fl = 0.75 + 0.25 * sin(TIME * 9.0 + wn * 40.0);
		if (wood) {
			em = em * (1.0 - ch) + vec3(1.0, 0.27, 0.035) * edge * fl * 0.9;
			float vein = smoothstep(0.022, 0.0, abs(det - 0.5)) * smoothstep(0.50, 0.66, wn) * ch * smoothstep(5.0, 0.6, t); em += vec3(1.0, 0.20, 0.03) * vein * 1.3 * (0.6 + 0.4 * sin(TIME * 2.3 + wn * 30.0));
			if (k == 1 || k == 3) { if (t > 0.9 && det + (wn - 0.5) * 0.6 < min(0.42, (t - 0.9) * 0.32)) discard; }   // tenká vrstva prohořívá do děr
		} else em *= 1.0 - ch;
	}
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; EMISSION = em; SPECULAR = 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
