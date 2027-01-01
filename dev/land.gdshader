shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/polar.gdshaderinc"
// Dev only: heights of a country, for dev/lands.gd. Out: metres + 1024, split into whole and broken parts.
uniform int kind = 0; uniform vec2 seed = vec2(0.0); uniform float high = 600.0; uniform float calm = 300.0; uniform float wide = 1400.0; uniform vec4 cones[4]; uniform vec4 heaps[8]; uniform float rough = 1.0;
vec2 h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030) + 0.5); p += dot(p, p.yx + 33.33); return fract((p.xx + p.yx) * p.yx) * 2.0 - 1.0; }
vec3 noised(vec2 x) { // value and slope
	vec2 i = floor(x), f = fract(x), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0), du = 30.0 * f * f * (f * (f - 2.0) + 1.0); vec2 ga = h2(i), gb = h2(i + vec2(1, 0)), gc = h2(i + vec2(0, 1)), gd = h2(i + 1.0); float va = dot(ga, f), vb = dot(gb, f - vec2(1, 0)), vc = dot(gc, f - vec2(0, 1)), vd = dot(gd, f - 1.0);
	return vec3(va + u.x * (vb - va) + u.y * (vc - va) + u.x * u.y * (va - vb - vc + vd), ga + u.x * (gb - ga) + u.y * (gc - ga) + u.x * u.y * (ga - gb - gc + gd) + du * (u.yx * (va - vb - vc + vd) + vec2(vb, vc) - va)); }
float fbm(vec2 p, int n) { float s = 0.0, a = 0.5; for (int i = 0; i < n; i++) { s += a * noised(p).x; p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 7.1; a *= 0.5; } return s * 1.6; }
float ridged(vec2 p, int n) { float s = 0.0, a = 0.5, w = 1.0; for (int i = 0; i < n; i++) { float r = 1.0 - abs(noised(p).x * 1.7); r *= r; s += a * r * w; w = clamp(r * 1.6, 0.0, 1.0); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + 3.3; a *= 0.5; } return s; }
// Water running straight down a slope cuts gullies that follow it. Stripes along the fall of the land, cell by cell, each octave bent by the ones before.
vec3 gully(vec2 p, vec2 dir) { vec2 ip = floor(p), fp = fract(p); vec3 va = vec3(0.0); float wt = 0.0; for (int i = -2; i <= 1; i++) for (int j = -2; j <= 1; j++) { vec2 o = vec2(float(i), float(j)), h = h2(ip - o) * 0.5, pp = fp + o - h; float w = exp(-dot(pp, pp) * 2.0), m = dot(pp, dir); wt += w; va += vec3(cos(m * 6.2831853), -sin(m * 6.2831853) * dir) * w; } return va / wt; }
float eroded(vec2 p, float scale, out float crest) { // 0..1 and a little over
	vec2 q = p / scale; vec3 n = vec3(0.0); float a = 0.5, f = 1.0; for (int i = 0; i < 4; i++) { n += noised(q * f) * vec3(1.0, f, f) * a; a *= 0.42; f *= 2.0; } n *= 1.35; float base = n.x * 0.5 + 0.5; crest = base;
	vec2 dir = n.zy * vec2(1.0, -1.0) * 1.1; vec3 h = vec3(0.0); a = 0.5; f = 4.5; a *= smoothstep(0.28, 0.62, base); for (int i = 0; i < 7; i++) { h += gully(q * f, dir + h.zy * vec2(1.0, -1.0) * 0.9) * a * vec3(1.0, f, f) ; a *= 0.47; f *= 1.95; }
	return pow(max(base, 0.0), 1.5) + h.x * 0.155; }
float country(vec2 p) {
	float d = length(p), c; vec2 q = p + seed * 917.0;
	if (kind == 0) { float k = smoothstep(calm, calm + wide, d), e = eroded(q, 1900.0, c), lo = eroded(q + 400.0, 620.0, c); return 16.0 * fbm(q / 210.0, 6) * smoothstep(10.0, 120.0, d) + high * k * max(e * 1.5 - 0.28, 0.0) + high * 0.16 * smoothstep(calm * 0.7, calm * 2.2, d) * lo; }
	if (kind == 1) { // dunes: a long way up, a short way down, one on the back of another
		float u = dot(q, vec2(0.80, 0.60)) + 190.0 * fbm(q / 900.0, 3) + 34.0 * fbm(q / 210.0 + 4.0, 3), big = clamp(0.55 + 1.4 * fbm(q / 1300.0 - 7.0, 3), 0.12, 1.25), f = fract(u / 230.0), s = smoothstep(0.0, 0.74, f) * (1.0 - smoothstep(0.74, 0.97, f)), f2 = fract(u / 58.0 + 0.9 * fbm(q / 120.0, 3)), s2 = smoothstep(0.0, 0.72, f2) * (1.0 - smoothstep(0.72, 0.98, f2));
		return high * (s * big + 0.10 * s2 * (0.4 + big)) * smoothstep(calm * 0.1, calm, d + 30.0) + 1.2 * fbm(q / 26.0, 4); }
	if (kind == 2) { // a gorge along z, its walls in steps, each step cut by water
		float mid = 130.0 * sin(p.y / 640.0) + 110.0 * fbm(vec2(q.y / 430.0, 3.0), 3), cut = ridged(q / 150.0, 5), t = clamp((abs(p.x - mid) * (1.0 + 0.5 * fbm(q / 330.0, 3)) + 70.0 * (fbm(q / 140.0, 5)) - 62.0 * (cut - 0.35) - calm) / wide, 0.0, 1.0), s5 = t * 5.0 + 0.5 * fbm(q / 520.0 + 9.0, 2), s = (floor(s5) + mix(smoothstep(0.50, 0.90, fract(s5)), fract(s5), 0.16)) / 5.0;
		return high * clamp(s, 0.0, 1.1) + 10.0 * fbm(q / 70.0, 6) * (0.3 + t) + 46.0 * smoothstep(0.9, 1.0, t) * fbm(q / 800.0, 4) + 3.0 * fbm(q / 14.0, 3); }
	float h = (10.0 * fbm(q / 200.0, 6) + 6.0 * (ridged(q / 120.0, 5) - 0.45)) * rough; // a lava field with cones on it
	for (int i = 0; i < 4; i++) { vec4 k = cones[i]; if (k.z < 1.0) continue; vec2 o = p - k.xy; float an = atan(o.y, o.x), e = length(o) * (1.0 + 0.22 * fbm(o / (k.z * 0.5) + seed, 4)), g = clamp(1.0 - e / k.z, 0.0, 1.0); h += k.w * pow(g, 1.75) - k.w * 0.24 * smoothstep(k.z * 0.13, 0.0, e) + k.w * 0.10 * smoothstep(0.02, 0.3, g) * smoothstep(0.95, 0.6, g) * (gully(vec2(an * 5.0, e / k.z * 1.4), vec2(0.9, 0.12)).x + 0.5 * gully(vec2(an * 12.0, e / k.z * 3.0), vec2(0.9, 0.1)).x); }
	float cc; return h + high * smoothstep(calm, calm + wide, d) * max(eroded(q, 1500.0, cc) * 1.3 - 0.2, 0.0); }
// What the wind piles up against something that stands in its way: a steep side to windward, a long tail behind. x, z, how wide, how high.
float heaped(vec2 p) { float h = 0.0; for (int i = 0; i < 8; i++) { vec4 k = heaps[i]; if (k.z < 1.0) continue; vec2 o = p - k.xy, w = vec2(0.80, 0.60), e = vec2(dot(o, w), dot(o, vec2(-w.y, w.x))); e.x /= e.x > 0.0 ? 1.9 : 0.85; float d = length(e) / k.z * (1.0 + 0.35 * fbm((p + seed * 300.0) / (k.z * 0.9), 3)); h += k.w * exp(-d * d * 1.6) * (1.0 + 0.12 * fbm(p / 40.0, 3)); } return h; }
void fragment() { vec2 pp = p_place(vec2(UV.x, UV.y)); float h = clamp(country(pp) + heaped(pp) + 1024.0, 0.0, 8000.0); COLOR = vec4(floor(h) / 1024.0, fract(h), 0.0, 1.0); }
