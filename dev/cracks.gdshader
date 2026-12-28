shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Dev only: broken plates of bare rock, repeating. r crack, g tone of each plate, ba which way the surface leans. Baked by dev/cracks.gd into tex/cracks.res.
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h2(vec2 p) { return vec2(h1(p + 3.7), h1(p + 91.3)); }
float vn(vec2 p, float n) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(mod(i, n)), h1(mod(i + vec2(1, 0), n)), f.x), mix(h1(mod(i + vec2(0, 1), n)), h1(mod(i + vec2(1, 1), n)), f.x), f.y); }
float fb(vec2 u, float n) { return vn(u * n, n) * 0.5 + vn(u * n * 2.0 + 0.5, n * 2.0) * 0.3 + vn(u * n * 4.0 + 0.25, n * 4.0) * 0.2; }
// distance to the nearest seam between cells, and the cell's own number
vec3 cells(vec2 u, float n, float s) {
	vec2 p = u * n, i = floor(p), f = fract(p), mr = vec2(0.0), mg = vec2(0.0); float md = 9.0, e = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 r = g + 0.12 + 0.76 * h2(mod(i + g, n) + s) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { vec2 g = mg + vec2(float(x), float(y)); vec2 r = g + 0.12 + 0.76 * h2(mod(i + g, n) + s) - f; if (dot(mr - r, mr - r) > 1e-5) e = min(e, dot(0.5 * (mr + r), normalize(r - mr))); }
	return vec3(e / n, h1(mod(i + mg, n) + s + 7.0), h1(mod(i + mg, n) + s + 19.0));
}
vec3 stone(vec2 u) { // height, crack, tone
	vec2 w = u + (vec2(fb(u, 5.0), fb(u + 0.37, 5.0)) - 0.5) * 0.10 + (vec2(fb(u, 23.0), fb(u + 0.61, 23.0)) - 0.5) * 0.022;
	vec3 a = cells(w, 5.0, 0.0), b = cells(w + 0.013, 13.0, 40.0), c = cells(w, 31.0, 80.0); float n = fb(u + 0.2, 4.0), m = fb(u + 0.7, 7.0), k = fb(u + 0.45, 60.0);
	float wa = 0.0010 + 0.0042 * smoothstep(0.38, 0.68, n), wb = 0.0021 * smoothstep(0.55, 0.68, m), wc = 0.0013 * smoothstep(0.68, 0.76, fb(u + 0.11, 6.0));
	float cr = max(smoothstep(wa, wa * 0.35, a.x) * smoothstep(0.40, 0.50, n), max(smoothstep(wb, wb * 0.3, b.x) * step(0.0002, wb) * 0.85, smoothstep(wc, wc * 0.3, c.x) * step(0.0002, wc) * 0.6));
	float edge = mix(1.0, smoothstep(0.0, 0.017, a.x), smoothstep(0.38, 0.52, n)), chip = smoothstep(0.0, 0.007, b.x) * 0.25 * smoothstep(0.48, 0.62, m);
	return vec3(0.60 * a.y + 0.55 * edge + chip + 0.16 * b.y * smoothstep(0.45, 0.6, m) + 0.35 * fb(u, 11.0) + 0.10 * k - 0.5 * cr, cr, a.z * 0.55 + 0.25 * b.z + 0.2 * fb(u, 9.0));
}
void fragment() {
	vec2 u = UV; float e = 1.0 / 1024.0; vec3 s = stone(u); float x = stone(u + vec2(e, 0)).x - stone(u - vec2(e, 0)).x, y = stone(u + vec2(0, e)).x - stone(u - vec2(0, e)).x;
	vec2 n = -vec2(x, y) * 2.6; n /= sqrt(1.0 + dot(n, n)); COLOR = vec4(s.y, s.z, n * 0.5 + 0.5);
}
