shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
#define CUTOUT
#include "far.gdshaderinc"
// Houses, gardens and small craft beyond the fence, lit like everything else out there (far.gdshaderinc). Built by src/homes.gd.
// UV.x what it is made of: 0 plaster, 1 upright boards, 2 glass with a room behind it, 3 field stone, 4 planted roof, 5 solar cells, 6 concrete, 7 dark steel, 8 leaves, 9 bark,
//   10 alien shell, 11 a lamp, 12 water, 13 painted panel (its colour comes with the house), 14 boards underfoot and overhead, 15 glasshouse, 16 turns in the wind, 17 hull,
//   18 a photographed twig (UV.y which, UV2 where on it, COLOR.a how much sky it sees), 19 the eye of an alien window.
// UV.y on walls: how far the roof stands out over them, so that its shadow falls where it should. UV2.y there: metres below the roof, negative. Lamps: their radius; UV2 the corner.
uniform float lamp_gain = 3.0; uniform float cosy = 0.55;      // how bright lamps are, and the rooms, beside this world's sun
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 leaf_a : source_color = vec3(0.16, 0.24, 0.08); uniform vec3 leaf_b : source_color = vec3(0.34, 0.38, 0.13);
varying vec3 wp; varying vec3 wn; varying vec3 mp; varying vec3 mn; varying flat vec4 own; varying flat float dim;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	own = INSTANCE_CUSTOM; dim = 1.0; int k = int(UV.x + 0.5); float id = rnd(MODEL_MATRIX[3].xz * 0.37);
	if (k == 16) { float a = TIME * (0.9 + 0.5 * id) + id * 6.28, s = sin(a), c = cos(a); VERTEX.xz = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xz; NORMAL.xz = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.xz; }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; mp = VERTEX; mn = NORMAL;
	if (k == 11) { // a lamp is a round dot that faces whoever looks, and never gets smaller than a dot on the screen: it gets fainter instead
		float far_ = distance(wp, CAMERA_POSITION_WORLD), px = 2.0 * far_ / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y), r = UV.y, R = max(r, px * 1.15); dim = max(r * r / (R * R), 0.16);
		wp += (INV_VIEW_MATRIX[0].xyz * UV2.x + INV_VIEW_MATRIX[1].xyz * UV2.y) * R + normalize(CAMERA_POSITION_WORLD - wp) * min(r, 0.3); VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; }
}
float photo(vec3 p, vec3 w, float layer, float tile, vec3 dx, vec3 dy) {
	p /= tile; dx /= tile; dy /= tile; float s = 0.0;
	if (w.x > 0.02) s += dot(textureGrad(tex_c, vec3(p.z, -p.y, layer), dx.zy, dy.zy).rgb, vec3(0.34)) * w.x;
	if (w.y > 0.02) s += dot(textureGrad(tex_c, vec3(p.xz, layer), dx.xz, dy.xz).rgb, vec3(0.34)) * w.y;
	if (w.z > 0.02) s += dot(textureGrad(tex_c, vec3(p.x, -p.y, layer), dx.xy, dy.xy).rgb, vec3(0.34)) * w.z;
	return s; }
vec3 skies(vec3 r) { return mix(ground * 0.6, mix(air_col * 1.1, sky_top * 0.8, smoothstep(0.05, 0.7, r.y)), smoothstep(-0.08, 0.06, r.y)); }
// Somebody's living room, five metres wide, seen through the glass by following the eye in. at: metres along the front and up from the floor.
vec3 room(vec2 at, vec3 d, float high) {
	float cell = floor(at.x / 5.0), id = rnd(vec2(cell, 3.0 + own.a * 91.0)); vec3 S = vec3(5.0, high, 4.6), o = vec3(at.x - cell * 5.0, at.y, 0.0), q = (step(vec3(0.0), d) * S - o) / (d + vec3(1e-5)); float t = min(q.x, min(q.y, q.z)); vec3 h = o + d * t, c;
	vec3 wood = vec3(0.34, 0.17, 0.075), pale = vec3(0.62, 0.57, 0.48), paint = mix(vec3(0.42, 0.20, 0.09), vec3(0.16, 0.24, 0.22), step(0.6, fract(id * 7.0)));
	if (t == q.z) { c = id > 0.22 ? wood * (0.7 + 0.5 * step(0.5, fract(h.x * 2.2))) : paint; vec2 f = abs(h.xy - vec2(2.5, 1.55)); if (max(f.x - 0.95, f.y - 0.40) < 0.0) c = mix(pale, vec3(0.75, 0.35, 0.08), step(length(h.xy - vec2(2.2 + 0.6 * id, 1.5)), 0.28)); if (h.y < 0.75 && abs(h.x - 2.5) < 1.5) c = wood * 0.45; }
	else if (t == q.y) c = d.y > 0.0 ? wood * 0.9 : mix(vec3(0.16, 0.11, 0.07), paint * 0.7, step(max(abs(h.x - 2.5) - 1.5, abs(h.z - 2.4) - 1.2), 0.0)); else c = pale * 0.8;
	if (d.z > 0.01) { float a = 1.9 / d.z; vec2 f = (o + d * a).xy; if (a < t) { float couch = max(abs(f.x - 2.3) - 1.05, abs(f.y - 0.42) - 0.33), ball = length(f - vec2(1.2 + 2.6 * id, high - 0.85)) - 0.24; if (couch < 0.0) c = mix(vec3(0.30, 0.24, 0.17), vec3(0.34, 0.13, 0.06), step(0.6, id)) * 0.6; if (ball < 0.0) return vec3(1.9, 1.35, 0.75); } }
	vec3 l = vec3(1.2 + 2.6 * id, high - 0.85, 1.9) - h; return c * vec3(1.0, 0.74, 0.45) * (0.20 + 2.4 / (1.0 + dot(l, l) * 0.6)); }
void fragment() {
	int k = int(UV.x + 0.5); vec3 eye = CAMERA_POSITION_WORLD, v = normalize(wp - eye), n = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0), gn, m = normalize(mn);
	if (k == 11) { float r = length(UV2); if (r > 1.0) discard; vec3 g = COLOR.rgb * lamp_gain * dim * mix(1.0, 0.45, smoothstep(0.35, 1.0, r)); ALBEDO = through_air(g, wp, eye, FRAGCOORD.xy); }
	else {
		vec3 twig = vec3(0.0); if (k == 18) { int cell = int(UV.y + 0.5); vec2 u = (vec2(float(cell % 4), float(cell / 4)) + clamp(UV2, 0.01, 0.99) * 0.984 + 0.008) * 0.25; vec4 t = texture(leaves, u); if (t.a * (1.0 + max(0.0, textureQueryLod(leaves, u).x) * 0.30) < 0.45) discard; twig = t.rgb; n = normalize(wn); }
		if (k == 19 && dot(UV2, UV2) > 1.0) discard;
		if (k != 8 && k != 18 && dot(n, v) > 0.15 && k != 4) n = -n; gn = n;
		vec3 a = pow(abs(m), vec3(5.0)), dx = dFdx(mp), dy = dFdy(mp); a /= a.x + a.y + a.z; float px = length(fwidth(mp)), fine = smoothstep(0.30, 0.04, px), up = gn.y;
		vec3 c = COLOR.rgb, glow = vec3(0.0); float w0 = tnoise(mp * 0.23 + own.a * 40.0), w1 = tnoise(mp * 1.3 + 9.0), w2 = tnoise(mp * 5.1), gloss = 0.0, see = 1.0, e1 = 1.0, e2 = 1.0;
		bool wall = k == 0 || k == 1 || k == 2 || k == 3 || k == 13;
		if (wall && UV.y > 0.0) { // the shade of the roof
			float low = -UV2.y, s1 = dot(gn, sun_dir), s2 = dot(gn, sun2_dir); if (s1 > 0.001) e1 = smoothstep(-px - 0.03, px + 0.03, low - UV.y * sun_dir.y / s1); if (s2 > 0.001) e2 = smoothstep(-px - 0.03, px + 0.03, low - UV.y * sun2_dir.y / s2); see = 1.0 - 0.66 * exp(-low / (UV.y * 0.8 + 0.2)); }
		if (k == 0) { c *= (0.90 + 0.14 * w0 + 0.06 * w1) * (1.0 - 0.16 * smoothstep(0.52, 0.75, tnoise(mp * vec3(1.7, 0.12, 1.7)))); }
		else if (k == 13) { c = own.rgb * (0.92 + 0.12 * w1); }
		else if (k == 1 || k == 14) { float u = (k == 1 ? UV2.x : mp.z) / 0.19, f = abs(fract(u) - 0.5), one = rnd(vec2(floor(u), 4.0 + own.a * 9.0)); c *= mix(1.0, (0.74 + 0.50 * one) * (1.0 - 0.55 * smoothstep(0.42, 0.5, f)), fine) * (0.72 + 0.45 * tnoise(k == 1 ? mp * vec3(7.0, 0.7, 7.0) : mp * vec3(0.7, 7.0, 7.0)) + 0.15 * w0); if (k == 14 && up < -0.5) see *= 0.50; }
		else if (k == 3) { float l = photo(mp, a, 12.0, 2.6, dx, dy); c *= clamp(0.30 + 2.1 * l, 0.0, 1.5) * (0.8 + 0.4 * w0); n = normalize(n + (vec3(w1, w2, tnoise(mp * 2.3 + 30.0)) - 0.5) * 0.30 * fine); }
		else if (k == 4) { float t = tnoise(wp * 0.9) * 0.6 + tnoise(wp * 3.7) * 0.4; c = mix(leaf_a, leaf_b, smoothstep(0.25, 0.75, t)) * (0.75 + 0.6 * w2); n = normalize(n + (vec3(w1, 0.5, w2) - 0.5) * 0.7); }
		else if (k == 5) { vec2 g = UV2 / 0.52, f = abs(fract(g) - 0.5); float ln = smoothstep(0.46 - px, 0.5, max(f.x, f.y)) * fine; c = mix(vec3(0.010, 0.018, 0.050), vec3(0.20, 0.23, 0.27), ln * 0.6); gloss = 0.85; }
		else if (k == 6) { float l = photo(mp, a, 9.0, 3.6, dx, dy); vec2 f = abs(fract(mp.xz / 2.4) - 0.5); c *= clamp(0.55 + 1.1 * l, 0.0, 1.3) * (1.0 - 0.35 * smoothstep(0.485 - px * 0.3, 0.5, max(f.x, f.y)) * fine * step(0.7, abs(m.y))); }
		else if (k == 7 || k == 16) { c *= 0.9 + 0.2 * w1; gloss = 0.25; }
		else if (k == 8) { float t = tnoise(wp * 0.55 + own.a * 30.0) * 0.45 + tnoise(wp * 1.9) * 0.35 + tnoise(wp * 5.3) * 0.20; vec3 j = vec3(tnoise(wp * 1.9 + 7.0), tnoise(wp * 1.9 + 27.0), tnoise(wp * 1.9 + 57.0)) - 0.5, j2 = vec3(tnoise(wp * 5.3 + 7.0), tnoise(wp * 5.3 + 27.0), tnoise(wp * 5.3 + 57.0)) - 0.5;
			n = normalize(n + j * 1.5 + j2 * 1.1); c = COLOR.rgb * mix(leaf_a, leaf_b, smoothstep(0.3, 0.7, t)) * (0.35 + 1.35 * t); see = clamp(0.35 + 0.65 * smoothstep(-0.7, 0.6, gn.y) + (t - 0.5) * 0.8, 0.08, 1.0);
			glow = leaf_b * COLOR.rgb * sun_col * 0.30 * pow(max(dot(v, sun_dir), 0.0), 3.0) * smoothstep(0.35, 0.7, t); } // light coming through from behind
		else if (k == 18) { float l = dot(twig, vec3(0.42, 0.42, 0.16)); c = COLOR.rgb * mix(leaf_a * 0.35, leaf_b * 1.55, clamp(l * 3.4, 0.0, 1.0)) * (0.80 + 0.45 * tnoise(wp * 0.21)); see = COLOR.a; glow = c * sun_col * 0.35 * pow(max(dot(v, sun_dir), 0.0), 2.0); }
		else if (k == 19) { float e = dot(UV2, UV2); glow = COLOR.rgb * COLOR.a * lamp_gain * 0.30 * smoothstep(0.80, 0.55, e) * mix(0.35, 1.0, smoothstep(0.7, -0.5, UV2.y)) * (0.6 + 0.4 * step(0.18, abs(fract(UV2.y * 3.5) - 0.5))); c = mix(vec3(0.020, 0.018, 0.035), vec3(0.11, 0.09, 0.15), smoothstep(0.62, 0.80, e)); gloss = 0.7; }
		else if (k == 9) c *= 0.6 + 0.7 * tnoise(mp * vec3(6.0, 1.0, 6.0));
		else if (k == 10) { // grown, not built: dull pearl with the grain of bone, and lines where one season's growth met the next
			float lines = tnoise(vec3(UV2.x * 0.10, UV2.y * 1.9 + w0 * 2.0, 3.0)), pit = smoothstep(0.60, 0.72, tnoise(mp * 2.7) * 0.6 + w2 * 0.4), fr = pow(1.0 - abs(dot(n, v)), 3.0); c *= (0.72 + 0.30 * lines + 0.22 * w0) * (1.0 - 0.28 * pit * fine); c *= mix(vec3(1.0), vec3(0.72, 0.64, 0.86), smoothstep(0.45, 0.75, tnoise(mp * vec3(0.6, 0.14, 0.6) + 20.0)) * 0.7);
			c = mix(c, pearl(1.0 - fr, c), 0.20); gloss = 0.30; n = normalize(n + (vec3(w1, lines, w2) - 0.5) * 0.14 * fine); see = mix(0.50, 1.0, smoothstep(-0.5, 2.5, mp.y)); float gr = abs(fract(mp.y / 1.55 + 0.06 * (w0 - 0.5)) - 0.5) * 1.55; c *= 1.0 - 0.42 * smoothstep(0.10 + px, 0.02, gr) * smoothstep(0.9, 0.5, px) * step(abs(up), 0.96); }
		else if (k == 15) { vec2 f = abs(fract(UV2 / vec2(1.25, 1.6)) - 0.5); float bar = smoothstep(0.44 - px, 0.47, max(f.x, f.y)); vec3 in_ = mix(leaf_a, leaf_b, w1) * (0.25 + 1.2 * w2) * 1.3; c = mix(in_, vec3(0.80, 0.82, 0.80), mix(0.16, bar, fine)); gloss = mix(0.55, 0.1, bar * fine); }
		else if (k == 17) { vec2 f = abs(fract(UV2 / vec2(1.7, 1.1)) - 0.5); c *= (0.90 + 0.14 * w0) * (1.0 - 0.30 * smoothstep(0.47 - px, 0.5, max(f.x, f.y)) * fine); gloss = 0.35; }
		vec3 sky = mix(mix(ground, sky_low, smoothstep(-0.9, 0.1, n.y)), sky_top, smoothstep(0.0, 1.0, n.y)) * see; float d1 = max(dot(n, sun_dir), 0.0), d2 = max(dot(n, sun2_dir), 0.0), i1 = d1 > 0.0 || gloss > 0.0 ? in_sun(wp, gn) * e1 : 0.0, i2 = sun2_col.r + sun2_col.b > 0.0 && d2 > 0.0 ? in_sun2(wp, gn) * e2 : 0.0;
		vec3 o = c * (sky + sun_col * d1 * i1 + sun2_col * d2 * i2) + glow * (k == 19 ? 1.0 : i1), r = reflect(v, n);
		if (gloss > 0.0) { float fr = mix(0.04, 1.0, pow(1.0 - max(-dot(v, n), 0.0), 5.0)); o += (skies(r) * fr * (0.4 + 0.6 * gloss) + sun_col * i1 * pow(max(dot(r, sun_dir), 0.0), mix(18.0, 220.0, gloss)) * mix(0.10, 2.6, gloss)) * gloss * see; }
		if (k == 2) { float high = COLOR.r * 10.0; vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), gn)); r = reflect(v, gn); r.xz += (vec2(w0, w1) - 0.5) * 0.03; float fr = 0.07 + 0.80 * pow(1.0 - max(-dot(v, gn), 0.0), 4.0);
			float blind = step(0.72, rnd(vec2(floor(UV2.x / 1.25), 8.0 + own.a * 31.0))); vec3 in_ = room(vec2(UV2.x + 200.0, high + UV2.y), vec3(dot(v, T), v.y, -dot(v, gn)), high) * (cosy * COLOR.a + 0.16 * (sky + sun_col * i1 * d1 * 0.5)); in_ = mix(in_, vec3(0.66, 0.60, 0.50) * (0.30 * sky + 0.25 * cosy * COLOR.a + 0.5 * sun_col * d1 * i1), blind * 0.85); in_ = mix(vec3(0.16, 0.10, 0.06) * (cosy * COLOR.a * 2.2 + sky * 0.2), in_, smoothstep(0.45, 0.12, px));
			o = mix(in_, skies(r) * (0.45 + 0.55 * see), fr) + sun_col * i1 * pow(max(dot(r, sun_dir), 0.0), 500.0) * 6.0; }
		if (k == 12) { vec3 w = normalize(vec3(0.0, 1.0, 0.0) + (vec3(tnoise(vec3(wp.xz * 1.4, TIME * 0.5)), 0.5, tnoise(vec3(wp.xz * 1.4 + 20.0, TIME * 0.5))) - 0.5) * 0.06); r = reflect(v, w); r.y = abs(r.y); float fr = 0.04 + 0.96 * pow(1.0 - max(-dot(v, w), 0.0), 5.0); o = mix(COLOR.rgb * (sky_top + sun_col * i1 * 0.5), skies(r), fr) + sun_col * i1 * pow(max(dot(r, sun_dir), 0.0), 300.0) * 5.0; }
		ALBEDO = through_air(o, wp, eye, FRAGCOORD.xy); }
}
