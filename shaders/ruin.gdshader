shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
#include "far.gdshaderinc"
// Archon stone, a long way off and very large. COLOR.r: 0 a face they left smooth, 1/3 a cut they made, 2/3 a break, 1 steel. COLOR.g: a number of its own for every plane.
uniform sampler3D ao : filter_linear, repeat_disable, hint_default_white; uniform vec3 ao_from = vec3(0.0); uniform vec3 ao_size = vec3(1.0); uniform float ao_on = 0.0;
uniform vec3 stone : source_color = vec3(0.52, 0.49, 0.45); uniform vec3 inner : source_color = vec3(0.42, 0.39, 0.36); uniform vec3 raw : source_color = vec3(0.46, 0.40, 0.35); uniform vec3 steel : source_color = vec3(0.22, 0.15, 0.12);
uniform vec3 cap : source_color = vec3(0.3, 0.36, 0.18); uniform float cap_on = 0.0;          // what lies on everything flat: moss, snow, sand, ash
uniform vec3 hang : source_color = vec3(0.20, 0.27, 0.12); uniform float hang_on = 0.0;       // what grows down the walls from there
uniform vec3 dust : source_color = vec3(0.6, 0.45, 0.3); uniform float dust_h = 0.0; uniform float foot_y = 0.0; // how high the ground has stained them
uniform vec3 under : source_color = vec3(0.0); uniform float under_h = 30.0;                  // the glow of a lava field
varying vec3 wp; varying vec3 wn; varying vec3 mp; varying vec3 mn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; mp = VERTEX; mn = NORMAL; }
float flat_(vec3 p, vec3 w, float layer, float tile, vec3 dx, vec3 dy) { // brightness of a photographed surface, from whichever side it faces
	p /= tile; dx /= tile; dy /= tile; float s = 0.0;
	if (w.x > 0.01) s += dot(textureGrad(tex_c, vec3(p.zy, layer), dx.zy, dy.zy).rgb, vec3(0.34)) * w.x;
	if (w.y > 0.01) s += dot(textureGrad(tex_c, vec3(p.xz, layer), dx.xz, dy.xz).rgb, vec3(0.34)) * w.y;
	if (w.z > 0.01) s += dot(textureGrad(tex_c, vec3(p.xy, layer), dx.xy, dy.xy).rgb, vec3(0.34)) * w.z;
	return s; }
void fragment() {
	vec3 n = normalize(wn), gn = n, m = normalize(mn), a = pow(abs(m), vec3(5.0)); a /= a.x + a.y + a.z; vec3 dx = dFdx(mp), dy = dFdy(mp); float px = length(fwidth(mp)), d = -VERTEX.z;
	int kind = int(COLOR.r * 3.0 + 0.5); float id = COLOR.g, wall = smoothstep(0.75, 0.45, abs(m.y));
	float w0 = tnoise(mp * 0.0091 + 3.0), w1 = tnoise(mp * 0.031 + 11.0), w2 = tnoise(mp * 0.11 + 5.0), w3 = tnoise(mp * 0.37 + 23.0);
	float run = tnoise(mp * vec3(0.085, 0.0060, 0.085) + 9.0), run2 = tnoise(mp * vec3(0.33, 0.014, 0.33) + 31.0);
	float l = flat_(mp, a, 18.0, 46.0, dx, dy) * 0.55 + flat_(mp + 7.0, a, 18.0, 11.0, dx, dy) * 0.45; l = clamp(0.45 + 2.0 * l, 0.0, 1.30);
	vec3 c = kind == 0 ? stone : kind == 1 ? inner : kind == 2 ? raw : steel;
	c *= l * (0.86 + 0.22 * id) * (0.74 + 0.30 * w0 + 0.22 * w1) * mix(vec3(1.05, 1.0, 0.94), vec3(0.93, 0.98, 1.05), w1);
	float dent = 0.0;
	if (kind < 2) { // laid in courses of very different heights, every block with a tone of its own. One course in four stands back from the others, and blocks are missing from it: one, two, one, three
		float y = mp.y / 61.0, base = floor(y), f = fract(y) * 61.0; float lo = f < 11.0 ? 0.0 : f < 18.0 ? 11.0 : f < 36.0 ? 18.0 : 36.0, hi = f < 11.0 ? 11.0 : f < 18.0 ? 18.0 : f < 36.0 ? 36.0 : 61.0, c_id = base * 7.0 + lo;
		float u = a.x > a.z ? mp.z : mp.x, wide = lo == 11.0 ? 7.0 : 44.0 + 70.0 * fract(sin(c_id * 12.9) * 4375.5), k = u / wide + fract(c_id * 0.377); float one = fract(sin(floor(k) * 78.2 + c_id * 3.1) * 43758.5), two = fract(one * 91.7);
		float top = hi - f, side = min(fract(k), 1.0 - fract(k)) * wide, j = min(min(f - lo, top), side), near = clamp(1.1 / (px + 0.6), 0.0, 1.0);
		float line = smoothstep(0.45 + px, 0.10, j) * near; c *= mix(1.0, (0.88 + 0.24 * one) * (1.0 - 0.30 * line * smoothstep(0.35, 0.6, tnoise(mp * 0.045 + 90.0))), wall);
		if (lo == 11.0) { float r7 = mod(floor(k), 7.0), gone = (r7 == 1.0 || r7 == 3.0 || r7 == 4.0) && fract(floor(k / 7.0) * 0.618 + base * 0.37) > 0.35 ? 1.0 : 0.0; dent = wall * mix(0.26, 0.80, gone * smoothstep(0.5 + px, 1.2 + px, side)); dent *= mix(1.0, 0.72, smoothstep(0.0, 5.0, top)); } // in the shade of what stands over it
		else if (two > 0.80) dent = wall * 0.20 * smoothstep(0.0, 1.5 + px, j) * (0.5 + 0.5 * smoothstep(9.0, 0.0, top));
		else dent = wall * 0.16 * smoothstep(3.0, 0.0, f - lo) * step(lo, 18.5) * step(17.5, lo);
		c *= mix(vec3(1.0), vec3(0.42, 0.39, 0.38), smoothstep(0.44, 0.74, run * 0.60 + run2 * 0.40) * wall * 0.80); c = mix(c, steel * 1.7 * l, smoothstep(0.60, 0.80, run2 * 0.5 + run * 0.5) * wall * 0.45);
		float pit = smoothstep(0.58, 0.74, w2 * 0.55 + w3 * 0.45); c *= 1.0 - 0.26 * pit; c *= 0.80 + 0.40 * smoothstep(0.25, 0.75, w0 * 0.6 + w1 * 0.4); }
	else if (kind == 2) { vec3 j = vec3(tnoise(mp * 0.14), tnoise(mp * 0.14 + 40.0), tnoise(mp * 0.14 + 80.0)) + 0.6 * vec3(tnoise(mp * 0.45), tnoise(mp * 0.45 + 40.0), tnoise(mp * 0.45 + 80.0)) - 0.8; n = normalize(n + j * 0.95); c *= 0.72 + 0.55 * w2; }
	else { float band = fract(mp.y * 0.085 + id); c *= (0.75 + 0.6 * w2) * (1.0 - 0.35 * smoothstep(0.06, 0.0, band)); c = mix(c, vec3(0.30, 0.115, 0.045) * l, smoothstep(0.42, 0.70, w1 * 0.5 + run2 * 0.5) * 0.65); }
	if (kind != 2) n = normalize(n + (vec3(w2, w3, tnoise(mp * 0.11 + 61.0)) - 0.5) * 0.16);
	float see = 1.0; if (ao_on > 0.5) { vec3 q = (mp + m * ao_size.x / float(textureSize(ao, 0).x) * 0.9 - ao_from) / ao_size; see = textureLod(ao, q, 0.0).r; see = pow(clamp(see * 1.25, 0.0, 1.0), 1.5); } see *= 1.0 - dent;
	float up = gn.y; if (cap_on > 0.0) { float s = cap_on * smoothstep(0.42, 0.74, up + (w2 - 0.5) * 0.55 + (w3 - 0.5) * 0.25) * smoothstep(0.15, 0.55, see); c = mix(c, cap * (0.70 + 0.55 * w3), s); n = normalize(mix(n, gn, s * 0.5)); }
	if (hang_on > 0.0) { float fall = tnoise(mp * vec3(0.24, 0.011, 0.24) + 51.0) * 0.50 + tnoise(mp * vec3(0.95, 0.040, 0.95) + 7.0) * 0.30 + w3 * 0.20; float s = hang_on * wall * smoothstep(0.52, 0.66, fall + (w0 - 0.5) * 0.75 + (w1 - 0.5) * 0.25); c = mix(c, hang * (0.55 + 0.9 * w3) * (0.7 + 0.5 * w2), s * 0.9); }
	if (dust_h > 0.0) c = mix(c, dust * l, 0.80 * exp(-max(wp.y - foot_y, 0.0) / dust_h) * (0.55 + 0.6 * w1));
	c *= 1.0 - 0.45 * dent; vec3 o = lit_by(c, n, wp, gn, see); o += c * under * exp(-max(wp.y - foot_y, 0.0) / under_h) * clamp(0.65 - 0.5 * n.y, 0.0, 1.0);
	ALBEDO = through_air(o, wp, CAMERA_POSITION_WORLD, FRAGCOORD.xy);
}
