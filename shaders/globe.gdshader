shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "noise.gdshaderinc"
#include "far.gdshaderinc"
// A whole small world from a few thousand kilometres up. The straight lines on it are theirs.
uniform vec3 land : source_color = vec3(0.50, 0.42, 0.33); uniform vec3 high : source_color = vec3(0.62, 0.57, 0.52); uniform vec3 low : source_color = vec3(0.20, 0.20, 0.22); uniform vec3 rim : source_color = vec3(0.45, 0.65, 1.0); uniform float cloudy = 0.5;
varying vec3 mp; varying vec3 wp; uniform float R = 3000.0;
void vertex() { mp = normalize(VERTEX); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float fb(vec3 p, int n) { float s = 0.0, a = 0.5; for (int i = 0; i < n; i++) { s += a * tnoise(p); p = p.yzx * 2.07 + 3.1; a *= 0.5; } return s; }
float relief(vec3 m, int n) { float a = fb(m * 7.0, n), r = 1.0 - abs(tnoise(m * 19.0 + 4.0 * a) * 2.0 - 1.0), r2 = 1.0 - abs(tnoise(m * 53.0 + 6.0 * a) * 2.0 - 1.0); return a * 1.1 + (r * r * 0.34 + r2 * r2 * 0.13) * smoothstep(0.42, 0.62, a); }
// Trenches as long as countries, in three directions that never quite meet at a right angle; here and there one is missing. And rings, one inside the other.
float lines(vec3 m, float px) {
	float s = 0.0; vec2 p = vec2(atan(m.x, m.z), asin(clamp(m.y, -1.0, 1.0))) * 1000.0;
	for (int i = 0; i < 3; i++) { float a = float(i) * 1.13 + 0.2; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p; float w = 62.0 + 21.0 * float(i), f = abs(fract(q.x / w) - 0.5) * w, k = fract(sin(floor(q.x / w) * 41.7 + float(i) * 7.3) * 4375.5), on_ = step(0.52, tnoise(vec3(q.y * 0.011, k * 90.0, float(i) * 9.0))) * step(0.40, k); s = max(s, on_ * smoothstep(1.6 + px, 0.6, abs(f - 2.0 * step(0.7, k)))); }
	return s; }
void fragment() {
	vec3 m = normalize(mp), eye = CAMERA_POSITION_WORLD, v = normalize(wp - eye); float px = length(fwidth(m)) * 1000.0, e = max(0.0011, px * 0.0012); vec3 t = normalize(cross(m, vec3(0.31, 0.90, 0.17))), b = cross(m, t);
	float h = relief(m, 6), hx = relief(m + t * e, 6), hy = relief(m + b * e, 6), cut = lines(m, px); vec3 n = normalize(m - (t * (hx - h) + b * (hy - h)) / e * 0.050); n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz); vec3 gn = normalize((MODEL_MATRIX * vec4(m, 0.0)).xyz);
	float w1 = tnoise(m * 31.0), w2 = tnoise(m * 140.0); vec3 c = mix(low, land, smoothstep(0.40, 0.50, h)); c = mix(c, high, smoothstep(0.66, 0.86, h)); c *= 0.66 + 0.44 * w1 + 0.24 * w2; c *= 1.0 - 0.62 * cut;
	float d1 = max(dot(n, sun_dir), 0.0) * smoothstep(-0.06, 0.10, dot(gn, sun_dir)), lit = d1 > 0.0 ? in_sun(wp, gn) : 0.0; vec3 o = c * (sun_col * d1 * lit * (1.0 - 0.7 * cut) + sky_top * 0.05);
	float q = fb(m * 11.0 + vec3(fb(m * 5.0, 3) * 2.4, 0.0, TIME * 0.002), 6), cl = cloudy * smoothstep(0.50, 0.66, q); o = mix(o, sun_col * 0.82 * max(dot(gn, sun_dir) + 0.06, 0.0) * mix(1.0, 0.75, lit * 0.0) + sky_top * 0.04, cl);
	float path = 1.0 - exp(-0.055 / max(-dot(v, gn), 0.02)), day = smoothstep(-0.16, 0.35, dot(gn, sun_dir)); o = mix(o, rim * sun_col * 0.42 * day * (0.8 + 0.8 * pow(max(dot(v, sun_dir), 0.0), 4.0)), path); ALBEDO = o;
}
