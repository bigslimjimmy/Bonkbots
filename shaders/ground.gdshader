shader_type spatial;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// Landscape: turf, worn patches, trodden paths and cliffs, projected from three sides and joined by their own relief.
uniform int mode = 0; // 0 flat world, 1 planetoid, 2 inside of a cylinder
uniform float l_top = 5.0; uniform float l_mix = 6.0; uniform float l_cliff = 4.0; uniform float l_path = 10.0;
uniform vec3 t_top : source_color = vec3(1.0); uniform vec3 t_mix : source_color = vec3(1.0); uniform vec3 t_cliff : source_color = vec3(1.0); uniform vec3 t_path : source_color = vec3(1.0);
uniform float strata = 0.0; uniform float ledge = 0.0; uniform vec3 ledge_col : source_color = vec3(0.3, 0.42, 0.14); uniform float hue = 0.2; uniform float patchy = 0.5; uniform float wet = 0.0; uniform float wet_y = -99.0; uniform float lava_y = -99.0; uniform float vivid = 1.0; uniform float snow = 0.0; uniform float lawns = 0.0; uniform float sere = 0.0; // 0 grey, 1 as photographed
uniform vec3 vein : source_color = vec3(1.0, 0.4, 0.1); uniform float vein_power = 0.0;
uniform float slabs = 0.0; uniform sampler2D tex_k : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable; // bare rock in broken plates: how much, and tex/cracks.res
instance uniform vec3 core = vec3(0.0);
varying vec3 wp; varying vec3 wn; varying vec3 wu;
void vertex() { // COLOR: brightness, path, open sky
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL;
	wu = mode == 1 ? normalize(VERTEX - core) : (mode == 2 ? -normalize(vec3(VERTEX.xy, 0.0)) : vec3(0.0, 1.0, 0.0));
	if (IN_SHADOW_PASS) VERTEX -= NORMAL * 0.14; // casts from just under its own surface, so it never shades itself in patches
}
void tri(float layer, vec3 w, out vec4 c, inout vec4 k, inout vec3 dn, float amt) {
	float s = 1.0 / TILE[int(layer + 0.5)]; vec3 p = wp * s; c = vec4(0.0);
	if (w.x > 0.03) { vec2 u = vec2(p.z, -p.y); vec4 n = texture(tex_n, vec3(u, layer)); c += texture(tex_c, vec3(u, layer)) * w.x; k += n * w.x * amt; n.xy = n.xy * 2.0 - 1.0; dn += vec3(0.0, -n.y, n.x) * w.x * amt; }
	if (w.y > 0.03) { vec4 n = texture(tex_n, vec3(p.xz, layer)); c += texture(tex_c, vec3(p.xz, layer)) * w.y; k += n * w.y * amt; n.xy = n.xy * 2.0 - 1.0; dn += vec3(n.x, 0.0, n.y) * w.y * amt; }
	if (w.z > 0.03) { vec2 u = vec2(p.x, -p.y); vec4 n = texture(tex_n, vec3(u, layer)); c += texture(tex_c, vec3(u, layer)) * w.z; k += n * w.z * amt; n.xy = n.xy * 2.0 - 1.0; dn += vec3(n.x, -n.y, 0.0) * w.z * amt; }
}
vec3 paint(vec4 q, vec3 t) { return mix(vec3(dot(q.rgb, vec3(0.34))) * 1.05, q.rgb, hue) * t; }
void fragment() {
	vec3 N = normalize(wn), G = normalize(cross(dFdy(wp), dFdx(wp))); G *= sign(dot(G, wu) + 1e-5) * sign(dot(N, wu) + 1e-5); N = normalize(mix(N, G, 0.85 * smoothstep(0.12, 0.42, 1.0 - dot(N, G)))); // a lone peak in the grid points straight up all the way down its sides: there the real slope counts
	vec3 w = pow(abs(N), vec3(5.0)); w /= w.x + w.y + w.z; w = max(w - 0.03, 0.0); w /= w.x + w.y + w.z;
	float n1 = tnoise(wp * 0.11), n2 = tnoise(wp * 0.55), steep = 1.0 - dot(N, normalize(wu));
	float cliff = max(1.0 - COLOR.a, smoothstep(0.10, 0.24, steep + (n2 - 0.5) * 0.10)), mx = smoothstep(0.36, 0.64, n1 * 0.7 + n2 * 0.3 + patchy - 0.5) * (1.0 - cliff), n3 = tnoise(wp * 2.4), path = smoothstep(0.30, 0.58, COLOR.g + (n2 - 0.5) * 0.42 + (n3 - 0.5) * 0.34 * (1.0 - abs(COLOR.g * 2.0 - 1.0))) * (1.0 - cliff * 0.8);
	if (wet_y > -90.0) path = max(path, smoothstep(0.55, 0.05, wp.y - wet_y + (n2 - 0.5) * 0.5) * (1.0 - cliff)); // shingle at the water's edge
	mx *= 1.0 - path; cliff *= 1.0 - path; float top = max(0.0, 1.0 - cliff - mx - path);
	vec4 c = vec4(0.0), k = vec4(0.0), q; vec3 dn = vec3(0.0), col = vec3(0.0); float sum = 0.0, hi = 0.0, far = smoothstep(14.0, 70.0, -VERTEX.z);
	vec3 sere_ = mix(vec3(1.0), vec3(1.42, 1.08, 0.70), sere * smoothstep(0.48, 0.80, tnoise(vec3(wp.x, 0.0, wp.z) * 0.13))); // drier meadow, in the same places as the grass (meadow.gdshader)
	// Each layer is weighed by its own height, so stones stick out of soil and turf fills the cracks.
	if (top > 0.02) { vec4 kk = vec4(0.0); vec3 dd = vec3(0.0); tri(l_top, w, q, kk, dd, 1.0); float a = top * (0.25 + q.a); a *= a; col += paint(q, t_top) * sere_ * a; k += kk * a; dn += dd * a; c += q * a; sum += a; }
	if (mx > 0.02) { vec4 kk = vec4(0.0); vec3 dd = vec3(0.0); tri(l_mix, w, q, kk, dd, 1.0); float a = mx * (0.25 + q.a); a *= a; col += paint(q, t_mix) * a; k += kk * a; dn += dd * a; c += q * a; sum += a; }
	if (path > 0.02) { vec4 kk = vec4(0.0); vec3 dd = vec3(0.0); tri(l_path, w, q, kk, dd, 1.0); float a = path * (0.25 + q.a); a *= a; col += q.rgb * t_path * mix(0.74, 1.10, n2) * a; k += kk * a; dn += dd * a; c += q * a; sum += a; }
	if (cliff > 0.02) { vec4 kk = vec4(0.0); vec3 dd = vec3(0.0); if (mode == 0) { w.y *= smoothstep(0.70, 0.88, abs(N.y)); w /= w.x + w.y + w.z; } tri(l_cliff, w, q, kk, dd, 1.0); vec2 fu = (w.x > w.z ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y)) / 27.0; if (w.y > 0.6) fu = wp.xz / 27.0; vec4 f = texture(tex_c, vec3(fu, l_cliff)); vec2 fn = texture(tex_n, vec3(fu, l_cliff)).xy * 2.0 - 1.0; dd += (w.x > w.z ? vec3(0.0, -fn.y, fn.x) : vec3(fn.x, -fn.y, 0.0)) * 0.9;
		q.rgb = mix(q.rgb * (0.40 + 0.85 * dot(f.rgb, vec3(0.7))), f.rgb, far * 0.7); q.a = mix(q.a, f.a, 0.4); float a = cliff * (0.25 + q.a); a *= a; col += paint(q, t_cliff) * a; k += kk * a; dn += dd * a; c += q * a; sum += a; }
	if (far > 0.02 && cliff < 0.7) { vec3 p = wp / (TILE[int(l_top + 0.5)] * 7.3); float lum = dot(texture(tex_c, vec3(p.zy, l_top)).rgb * w.x + texture(tex_c, vec3(p.xz, l_top)).rgb * w.y + texture(tex_c, vec3(p.xy, l_top)).rgb * w.z, vec3(0.36)); lum = lum / (0.06 + textureLod(tex_c, vec3(0.5, 0.5, l_top), 20.0).g); col *= mix(1.0, clamp(0.25 + 0.80 * lum, 0.45, 1.6), far * (mode > 0 ? 0.35 : 0.75) * (1.0 - cliff)); } // the pattern seen again much larger, so tiles do not show from afar
	sum = max(sum, 1e-4); col /= sum; k /= sum; dn /= sum; c /= sum;
	if (mode == 1 && far > 0.05) { // another world across the gap: lawns, dark groves and folds in the land, where nothing grows that could be drawn from here
		float hf = tnoise(wp * 0.13) * 0.62 + tnoise(wp * 0.37 + 9.0) * 0.38, open_ = max(0.0, 1.0 - cliff - path), wood = lawns * smoothstep(0.53, 0.60, tnoise(wp * 0.21 + 40.0) * 0.6 + n2 * 0.4), on = lawns * far * open_ * (1.0 - 0.45 * mx * (1.0 - wood));
		vec3 lawn = mix(vec3(0.100, 0.155, 0.046), vec3(0.190, 0.195, 0.082), smoothstep(0.38, 0.62, hf)); col = mix(col, mix(lawn, vec3(0.022, 0.056, 0.016) * (0.7 + 0.9 * n3), wood) * t_top * 1.5, on * 0.80);
		vec3 px = dFdx(wp), py = dFdy(wp), r1 = cross(py, N), r2 = cross(N, px); float de = dot(px, r1), h = hf * 5.0 + wood * (0.6 + 0.35 * n3); dn -= (dFdx(h) * r1 + dFdy(h) * r2) * sign(de) / max(abs(de), 1e-4) * far * 0.55; }
	if (cliff > 0.02 && strata + ledge > 0.0) { // beds of harder and softer rock, with growth wherever a shelf catches rain
		float yy = dot(wp, wu) + (n1 - 0.5) * 5.0; float bd = tnoise(vec3(yy * 0.55, 3.0, 1.0)), bf = tnoise(vec3(yy * 2.3, 9.0, 4.0)); col = mix(col, col * mix(vec3(1.18, 1.0, 0.86), vec3(0.74, 0.68, 0.66), smoothstep(0.30, 0.72, bd)) * (0.80 + 0.40 * bf), strata * cliff); dn.y += (bf - 0.5) * strata * cliff;
		float gr = ledge * cliff * smoothstep(0.50, 0.66, tnoise(vec3(wp.x * 0.16, yy * 0.42, wp.z * 0.16)) * 0.62 + tnoise(wp * 1.1) * 0.28 + n2 * 0.18 + (N.y - 0.45) * 0.25); if (gr > 0.02) { float lie = smoothstep(0.45, 0.75, abs(N.y)); vec4 t = mix(texture(tex_c, vec3((abs(N.x) > abs(N.z) ? wp.zy : wp.xy) * 0.42, 5.0)), texture(tex_c, vec3(wp.xz * 0.42, 5.0)), lie); col = mix(col, ledge_col * (0.25 + 2.2 * dot(t.rgb, vec3(0.5)) * t.a), gr); k.b = mix(k.b, 0.9, gr); } }
	if (mode == 2 && far > 0.05) { // the far side of the drum is farmed: fields with their rows, hedges between them
		vec2 fp = vec2(atan(wp.y, wp.x) * 56.0, wp.z); fp += (vec2(tnoise(wp * 0.03), tnoise(wp * 0.03 + 40.0)) - 0.5) * 14.0; vec2 fc = fp / vec2(24.0, 17.0); fc.x += 0.5 * mod(floor(fc.y), 2.0); vec2 fi = floor(fc), ff = abs(fract(fc) - 0.5); float hf = fract(sin(dot(fi, vec2(12.9898, 78.233))) * 43758.5453), hg = fract(hf * 57.31);
		float on = step(0.46, hf) * smoothstep(0.50, 0.44, max(ff.x, ff.y)) * far * (1.0 - cliff) * (1.0 - path) * (1.0 - mx * 0.7); float row = 0.5 + 0.5 * sin((hg > 0.5 ? fp.x : fp.y) * 3.4); row = mix(row, 0.5, clamp(fwidth(fp.x + fp.y) * 1.2, 0.0, 1.0));
		vec3 crop = hg < 0.3 ? vec3(0.150, 0.170, 0.052) : (hg < 0.62 ? vec3(0.075, 0.115, 0.035) : vec3(0.235, 0.195, 0.085)); col = mix(col, crop * (0.62 + 0.62 * row) * (0.8 + 0.4 * n2), on * 0.80); col *= 1.0 - 0.45 * step(0.46, hf) * smoothstep(0.03, 0.0, abs(max(ff.x, ff.y) - 0.47)) * far; }
	if (slabs > 0.0) { // broken plates with dark seams on the flat, hard and soft courses with a shadow under each lip on the faces
		float up_ = smoothstep(0.62, 0.74, abs(N.y)), side = step(abs(N.z), abs(N.x)), bare = slabs * (1.0 - 0.25 * path * (1.0 - cliff)); vec3 px = dFdx(wp), py = dFdy(wp); vec4 a = vec4(0.0, 0.5, 0.5, 0.5), b = a; vec2 sc = vec2(0.125);
		if (up_ > 0.0) a = textureGrad(tex_k, wp.xz * 0.125, px.xz * 0.125, py.xz * 0.125);
		if (up_ < 1.0) { sc = vec2(0.17, 0.095); b = side > 0.5 ? textureGrad(tex_k, wp.zy * sc, px.zy * sc, py.zy * sc) : textureGrad(tex_k, wp.xy * sc, px.xy * sc, py.xy * sc); }
		vec4 kr = mix(b, a, up_); vec2 kn = kr.ba * 2.0 - 1.0; float mean = dot(col, vec3(0.34)); vec3 flat_ = mix(t_top, t_cliff, cliff) * mix(0.13, 0.17, n2);
		col = mix(col, flat_ * (0.55 + 0.9 * smoothstep(0.02, 0.30, mean)), 0.62 * bare); dn *= 1.0 - 0.60 * bare;
		col *= mix(1.0, (0.70 + 0.62 * kr.g) * (1.0 - 0.86 * kr.r), bare); k.b = mix(k.b, 0.72 + 0.2 * kr.r, bare * 0.7); c.a = mix(c.a, 0.75 - 0.7 * kr.r, bare * 0.8);
		dn += (up_ > 0.5 ? vec3(kn.x, 0.0, kn.y) : (side > 0.5 ? vec3(0.0, kn.y, kn.x) : vec3(kn.x, kn.y, 0.0))) * bare * 1.1;
		float lay = (1.0 - up_) * bare * (1.0 - smoothstep(0.10, 0.45, length(vec2(px.y, py.y)))); if (lay > 0.01) { float q = wp.y * 1.25 + (n1 - 0.5) * 4.0 + (n2 - 0.5) * 0.7, f = fract(q), h = fract(sin(floor(q) * 12.9898) * 43758.5453); float lip = smoothstep(0.80, 0.97, f), under = smoothstep(0.24, 0.0, f); col *= mix(1.0, (0.72 + 0.5 * h) * (1.0 + 0.45 * lip) * (1.0 - 0.72 * under), lay); dn.y += lay * (0.9 * lip - 0.8 * under); }
	}
	float mac = tnoise(wp * 0.035) * 0.6 + tnoise(wp * 0.23) * 0.4;
	col = max(mix(vec3(dot(col, vec3(0.30, 0.55, 0.15))), col, vivid), 0.0) * COLOR.r * mix(0.80, 1.20, mac) * 1.3;
	if (snow > 0.0) { // it lies on whatever faces up, fills the beds of a cliff and blows thin over the paths
		float yy = wp.y + (n1 - 0.5) * 5.0, bed = tnoise(vec3(wp.x * 0.10, yy * 0.62, wp.z * 0.10)), lie = N.y + dn.y * 0.30 + (n2 - 0.5) * 0.34 + (n3 - 0.5) * 0.16;
		float on = max(smoothstep(0.60, 0.72, lie) * max(cliff, path * 0.6), cliff * smoothstep(0.62, 0.72, bed + (N.y - 0.30) * 0.42 + dn.y * 0.16)) * mix(1.0, smoothstep(0.30, 0.55, n2 * 0.6 + n1 * 0.4), path) * snow;
		col = mix(col, vec3(0.66, 0.73, 0.82) * mix(0.90, 1.08, n3), on); k.b = mix(k.b, 0.74, on); dn *= 1.0 - 0.55 * on; c.a = mix(c.a, 0.8, on);
	}
	float r = k.b; float pud = wet * smoothstep(0.50, 0.64, n1 * 0.6 + (1.0 - c.a) * 0.4) * (1.0 - smoothstep(0.02, 0.08, steep)); if (wet_y > -90.0) pud = max(pud, 0.6 * smoothstep(0.30, 0.0, wp.y - wet_y)); r = mix(r, 0.12, pud); col *= mix(1.0, 0.45, pud); dn *= 1.0 - pud * 0.7;
	if (lava_y > -90.0) { float up_ = wp.y - lava_y, near_ = exp(-max(up_, 0.0) * 1.9); col *= mix(1.0, 0.30, smoothstep(0.9, 0.1, up_ + (n2 - 0.5) * 0.6)); EMISSION = vec3(1.0, 0.20, 0.025) * near_ * (0.10 + 0.55 * near_) * (0.4 + 0.9 * c.a); } // scorched, and lit from below
	ALBEDO = col; ROUGHNESS = clamp(r, 0.05, 1.0); SPECULAR = 0.35; AO = (0.42 + 0.58 * smoothstep(0.0, 0.55, c.a)) * mix(0.35, 1.0, COLOR.b); AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(N + dn * 1.15), 0.0)).xyz);
	if (vein_power > 0.0) { // cracks: warped so they run jagged, thin at the ends
		vec3 g = wp + (vec3(tnoise(wp * 0.7), tnoise(wp * 0.7 + 31.0), tnoise(wp * 0.7 + 67.0)) - 0.5) * 2.6; float v = abs(tnoise(g * 0.17) - 0.5), area = smoothstep(0.46, 0.70, tnoise(wp * 0.05 + 7.0)); float wd = 0.022 * area * (0.35 + n2);
		float cr = 1.0 - smoothstep(wd * 0.35, wd + 0.001, v), halo = 1.0 - smoothstep(0.0, 0.10 * area + 0.001, v); float raft = smoothstep(0.34, 0.60, tnoise(wp * 1.5 + vec3(0.0, TIME * 0.05, TIME * 0.03)) * 0.62 + tnoise(wp * 5.1 + 11.0) * 0.38), heart = 1.0 - smoothstep(0.0, wd * 0.6 + 0.001, v); // rafts of crust on it, hottest in the middle
		EMISSION += vein_power * (cr * (0.6 + 1.0 * (1.0 - c.a)) * mix(0.09, 0.95, raft) * mix(vein * vec3(0.80, 0.34, 0.24), vein * vec3(1.0, 1.22, 1.15), heart * raft) + vein * halo * halo * 0.10) * step(0.02, area); ALBEDO *= mix(1.0, 0.30, cr); }
}
