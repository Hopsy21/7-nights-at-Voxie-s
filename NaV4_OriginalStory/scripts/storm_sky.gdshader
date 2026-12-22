shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// bouřková obloha za oknem: mraky, stromy ve větru, plot, lampa a blesk
uniform float flash = 0.0;
uniform float seed = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return n(p) * .55 + n(p * 2.1 + 7.0) * .28 + n(p * 4.3 + 3.0) * .17; }
float tree(vec2 u, float x, float w, float hh, float t) {
	float y = (u.y - .16) / hh;
	float sw = sin(t * 1.3 + x * 9.0) * .035 * y * y;
	float dx = abs(u.x - x - sw);
	float crown = w * (1.0 - y) * (.62 + .38 * floor(fract(y * 5.0) * 4.0) / 4.0 * -1.0 + .38);
	return step(0.0, y) * step(y, 1.0) * step(dx, max(crown, .006));
}
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	float t = TIME;
	float c = fbm(u * vec2(5.0, 7.0) + vec2(t * .10, 0.0));
	float c2 = fbm(u * vec2(9.0, 13.0) + vec2(t * .16, 4.0));
	vec3 col = mix(vec3(.030, .038, .080), vec3(.105, .120, .205), smoothstep(.30, .80, c * .7 + c2 * .3));
	col += vec3(.45, .50, .72) * flash * (.30 + .9 * c);
	// blesk
	float bx = .50 + .22 * sin(seed * 12.9);
	float y = u.y;
	float path = bx + (n(vec2(floor(y * 16.0), seed)) - .5) * .06 + (n(vec2(floor(y * 44.0), seed * 3.0)) - .5) * .022;
	float d = abs(u.x - path) * step(.30, y);
	float br = abs(u.x - path - (.62 - y) * .45 * step(y, .62)) * 1.6 + step(.62, y) + step(y, .44);
	col += vec3(.85, .90, 1.0) * step(.35, flash) * step(.30, y) * (smoothstep(.0045, .0015, d) + .5 * smoothstep(.0045, .0012, br) + .10 * smoothstep(.12, .0, d));
	// kopce a stromy
	vec3 dark = vec3(.010, .012, .026) + vec3(.03, .035, .06) * flash;
	col = mix(col, vec3(.020, .024, .046) + vec3(.07, .08, .12) * flash, step(u.y, .27 + .035 * n(vec2(u.x * 7.0, 2.0))));
	float tr = tree(u, .16, .085, .52, t) + tree(u, .30, .055, .36, t) + tree(u, .73, .070, .44, t) + tree(u, .88, .095, .58, t) + tree(u, .60, .04, .25, t);
	col = mix(col, dark, clamp(tr, 0.0, 1.0));
	// plot
	float fx = fract(u.x * 26.0);
	float fence = step(u.y, .225 + .012 * (1.0 - abs(fx - .5) * 2.0)) * step(.16, fx) * step(fx, .84) + step(abs(u.y - .19), .008);
	col = mix(col, vec3(.050, .048, .075) + vec3(.14, .15, .20) * flash, clamp(fence, 0.0, 1.0) * step(.12, u.y));
	col = mix(col, vec3(.012, .016, .020) + flash * .05, step(u.y, .12));
	// lampa na ulici
	vec2 lp = vec2((u.x - .435) * 1.45, u.y - .47);
	col = mix(col, dark, step(abs(lp.x), .004) * step(lp.y, 0.0));
	col += vec3(1.0, .68, .30) * (.045 / (1.0 + dot(lp, lp) * 900.0) * 8.0 + .10 * exp(-length(lp) * 9.0));
	ALBEDO = col;
}
