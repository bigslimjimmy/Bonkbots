shader_type spatial;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// Buildings. UV.x = material layer (9 pearl, 10 dressed stone, 11 clean paint; 12 and up are layers 9 and up), UV.y = extra gloss, UV2 = metres, COLOR = tint, COLOR.a = glow.
uniform float moss = 0.0; uniform vec3 moss_col : source_color = vec3(0.25, 0.32, 0.12);
uniform float flush = 0.0; uniform float rain = 0.0; uniform float soot = 0.0; uniform float wet = 0.0; uniform float snow = 0.0; uniform float aged = 0.0;
uniform sampler2D land : filter_linear, repeat_disable; uniform float land_size = 0.0; uniform vec3 soil : source_color = vec3(0.36, 0.27, 0.18); // height of the ground, where there is one: what stands in it gets dirty feet
varying vec3 mp; varying vec3 mn; varying vec3 sh; varying flat float big_; varying vec3 wn; varying flat vec3 org;
void vertex() { wn = mat3(MODEL_MATRIX) * NORMAL; mp = VERTEX; mn = NORMAL; sh = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; big_ = length(MODEL_MATRIX[0].xyz); mp *= big_; UV2 *= big_ > 3.0 ? big_ * 0.45 : 1.0; org = MODEL_MATRIX[3].xyz;
	if (flush > 0.0 && UV.x < 27.5 && UV.x != 11.0) { vec3 w = normalize(wn); UV2 = abs(w.y) > 0.7 ? sh.xz : vec2(dot(sh.xz, normalize(vec2(w.z, -w.x) + 0.00001)), sh.y); } } // walls in pieces: courses run on from one to the next
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// A room behind a window: four metres wide, a storey high, drawn by following the eye through the glass. at: metres in the room's front; id: which room.
vec3 room(vec3 at, vec3 d, float id, vec3 lamp) {
	vec3 S = vec3(4.0, 4.1, 3.4); vec3 q = (step(vec3(0.0), d) * S - at) / (d + vec3(1e-5)); float t = min(q.x, min(q.y, q.z)); vec3 h = at + d * t; float k1 = fract(id * 7.13), k2 = fract(id * 13.7), k3 = fract(id * 29.3);
	vec3 wall = mix(vec3(0.46, 0.40, 0.33), vec3(0.32, 0.42, 0.42), step(0.5, k1)), c;
	if (t == q.z) { c = wall; float sx = step(0.7, h.x) * step(h.x, 3.3), row = fract(h.y / 0.52); if (k2 > 0.35 && h.y > 0.5 && h.y < 2.7) c = mix(c, vec3(0.16, 0.12, 0.09) + 0.55 * step(0.16, row) * step(row, 0.35 + 0.6 * rnd(vec2(floor(h.x * 7.0), floor(h.y / 0.52)))) * vec3(rnd(vec2(floor(h.x * 7.0), 1.0 + id)), rnd(vec2(floor(h.x * 7.0), 2.0 + id)) * 0.7, 0.35), sx); }
	else if (t == q.y) c = d.y > 0.0 ? wall * 1.1 : vec3(0.16, 0.12, 0.10); else { c = wall * (h.y < 1.1 ? 0.45 : 0.85); vec2 f = vec2(fract(h.z * 0.62 + k2), h.y); if (f.x > 0.25 && f.x < 0.75 && f.y > 1.35 && f.y < 2.5) c = mix(vec3(0.10, 0.07, 0.05), vec3(k1, 0.35 + 0.3 * k3, 0.6 - 0.4 * k1), step(0.30, f.x) * step(f.x, 0.70) * step(1.42, f.y) * step(f.y, 2.43)); if (h.z < 0.35) c *= 0.5; }
	if (t == q.z && k2 <= 0.35) { vec2 f = h.xy - vec2(1.2 + 1.4 * k3, 2.1); c = h.y < 1.0 ? vec3(0.11, 0.08, 0.06) : max(abs(f.x) - 0.6, abs(f.y) - 0.42) < 0.0 ? mix(vec3(0.05), lamp.bgr * 0.9, step(max(abs(f.x) - 0.54, abs(f.y) - 0.36), 0.0)) : c; }
	vec3 l = vec3(2.0, 3.7, 1.7) - h; c *= 0.16 + 2.7 / (1.0 + dot(l, l) * 0.75);
	if (d.z > 0.01) { float a = (1.2 - at.z) / d.z; vec2 f = (at + d * a).xy; if (a < t) { float top = 0.55 + 0.55 * rnd(vec2(floor(f.x * 1.3 + k1 * 3.0), id)); vec2 b = f - vec2(1.0 + 2.0 * k3, 1.72); float bot = min(length(b * vec2(1.0, 0.85)) - 0.15, max(abs(b.x) - 0.24 + 0.05 * step(-0.55, b.y), max(b.y + 0.20, -b.y - 1.7))); if (f.y < top || (k3 > 0.45 && bot < 0.0)) c = vec3(0.035, 0.035, 0.045) + 0.10 * lamp * step(top - 0.05, f.y) * step(f.y, top); } } // somebody is home
	vec2 g = abs(h.xy - vec2(2.0, 3.98)); return c * lamp + lamp * 2.2 * (t == q.y && d.y > 0.0 ? smoothstep(0.75, 0.70, max(abs(h.x - 2.0), abs(h.z - 1.7) * 2.6)) : 0.0); }
void fragment() {
	int K = int(UV.x + 0.5); int L = K == 31 ? 11 : K == 32 ? 17 : K == 26 ? 5 : K > 21 ? 18 : K > 11 ? K - 3 : (K > 8 ? (K == 9 ? 3 : (K == 10 ? 2 : 0)) : K); vec2 uv = K == 10 ? UV2 / 9.0 + vec2(fract(floor(COLOR.r * 97.0) * 0.37), 0.0) : UV2 / TILE[L];
	vec4 c, n; vec3 dn = vec3(0.0), W = normalize(wn);
	if (K == 4 || K > 30) { // natural rock is wrapped in its picture from three sides, so it never smears
		vec3 w = max(pow(abs(W), vec3(6.0)) - 0.02, 0.0); w /= w.x + w.y + w.z; float LL = float(L); vec3 p = sh / TILE[L], px = dFdx(p), py = dFdy(p); c = vec4(0.0); n = vec4(0.0); vec4 q;
		if (w.x > 0.0) { vec3 u = vec3(p.z, -p.y, LL); c += textureGrad(tex_c, u, vec2(px.z, -px.y), vec2(py.z, -py.y)) * w.x; q = textureGrad(tex_n, u, vec2(px.z, -px.y), vec2(py.z, -py.y)); n += q * w.x; q.xy = q.xy * 2.0 - 1.0; dn += vec3(0.0, -q.y, q.x) * w.x; }
		if (w.y > 0.0) { vec3 u = vec3(p.x, p.z, LL); c += textureGrad(tex_c, u, px.xz, py.xz) * w.y; q = textureGrad(tex_n, u, px.xz, py.xz); n += q * w.y; q.xy = q.xy * 2.0 - 1.0; dn += vec3(q.x, 0.0, q.y) * w.y; }
		if (w.z > 0.0) { vec3 u = vec3(p.x, -p.y, LL); c += textureGrad(tex_c, u, vec2(px.x, -px.y), vec2(py.x, -py.y)) * w.z; q = textureGrad(tex_n, u, vec2(px.x, -px.y), vec2(py.x, -py.y)); n += q * w.z; q.xy = q.xy * 2.0 - 1.0; dn += vec3(q.x, -q.y, 0.0) * w.z; }
	} else { c = texture(tex_c, vec3(uv, float(L))); n = texture(tex_n, vec3(uv, float(L))); }
	vec3 col = c.rgb * COLOR.rgb * (K > 11 ? 1.0 : 1.35); float r = n.b * (1.0 - UV.y); float met = n.a; vec2 nn = n.xy * 2.0 - 1.0;
	if (K == 9) { col = pearl(clamp(dot(NORMAL, VIEW), 0.0, 1.0), COLOR.rgb * 0.95); c = vec4(0.92, 0.92, 0.92, 0.7); n = vec4(0.5, 0.5, 0.20 + 0.10 * tnoise(sh * 3.0), 0.55); nn = vec2(0.0); }
	if (K == 11) { col = COLOR.rgb * (0.94 + 0.06 * c.a); c.a = 0.8; r = 0.24 + 0.12 * tnoise(sh * 2.0); met = 0.0; nn *= 0.05; }
	if (K == 11 && aged > 0.0) { // years without a cleaner: rain marks from the roof, yellowed paint, chips down to the primer
		float run = tnoise(sh * vec3(5.5, 0.32, 5.5)), blot = tnoise(sh * 0.9 + 3.0), fine = tnoise(sh * 13.0); float wall = step(abs(mn.y), 0.7);
		col *= mix(vec3(1.0), mix(vec3(0.52, 0.47, 0.38), vec3(1.05, 1.03, 0.98), smoothstep(0.18, 0.72, mix(blot * 0.7 + fine * 0.3, run * 0.62 + blot * 0.38, wall))), aged);
		float chip = smoothstep(0.68, 0.71, fine * 0.18 + tnoise(sh * 34.0) * 0.30 + tnoise(sh * 83.0) * 0.20 + tnoise(sh * 0.55 + 7.0) * 0.32 + 0.08 * smoothstep(1.6, 0.0, mp.y) * wall) * aged; col = mix(col, vec3(0.20, 0.15, 0.11), chip * 0.85); c.a = 0.8 - 0.4 * chip; r = mix(0.42 + 0.30 * blot + 0.12 * (1.0 - wall), 0.85, chip); }
	if (K == 10) { // single dressed stone: grain without courses
		vec4 g = texture(tex_c, vec3(uv * 3.0, 4.0)), g2 = texture(tex_n, vec3(uv * 3.0, 4.0)); col = COLOR.rgb * (0.22 + 1.25 * dot(g.rgb, vec3(0.34))); c.a = 0.45 + g.a * 0.5; r = 0.72 + 0.2 * g2.b; met = 0.0; nn = (g2.xy * 2.0 - 1.0) * 0.72;
		float w1 = tnoise(sh * 1.9 + 5.0), w2 = tnoise(sh * 7.0), w3 = tnoise(sh * vec3(3.1, 0.7, 3.1)); col *= mix(vec3(1.10, 0.98, 0.82), vec3(0.90, 0.96, 1.0), w1) * (0.72 + 0.50 * w2) * mix(1.0, 0.66, smoothstep(0.52, 0.80, w3) * step(abs(mn.y), 0.7)); // sun-bleached here, stained by rain there
		float lichen = moss * smoothstep(0.60, 0.70, w2 * 0.62 + tnoise(sh * 23.0) * 0.38) * smoothstep(0.42, 0.62, w1); col = mix(col, vec3(0.36, 0.36, 0.24), lichen * 0.55); }
	if (K == 22) { col = COLOR.rgb * clamp(0.30 + 2.6 * dot(c.rgb, vec3(0.34)), 0.0, 1.12); r = 0.78; met = 0.0; nn *= 0.35; } // limewash over concrete, stained where the rain runs
	if (K == 23) { // cast concrete after a few hundred years outdoors: lifts and tie holes from the casting, rain, rust, cracks
		float wall = step(abs(mn.y), 0.7), near = smoothstep(110.0, 35.0, -VERTEX.z), S = big_ > 1.5 ? 0.4 : 1.0; vec3 q = sh * S; float lum = dot(c.rgb, vec3(0.34)); col = COLOR.rgb * clamp(0.40 + 2.2 * lum, 0.0, 1.22);
		float run = tnoise(q * vec3(1.1, 0.07, 1.1)), run2 = tnoise(q * vec3(4.6, 0.16, 4.6) + 9.0), blot = tnoise(q * 0.21 + 3.0), fine = tnoise(q * 2.7);
		col *= mix(vec3(1.10, 1.03, 0.94), vec3(0.88, 0.93, 0.99), blot) * (0.80 + 0.36 * fine); col *= mix(vec3(1.0), vec3(0.50, 0.46, 0.43), smoothstep(0.46, 0.74, run * 0.62 + run2 * 0.38) * wall * 0.80);
		float rs = smoothstep(0.62, 0.80, tnoise(q * vec3(2.1, 0.05, 2.1) + 21.0) * 0.75 + run2 * 0.25) * wall; rs *= smoothstep(0.25, 0.70, fine + 0.35 * run); col = mix(col, vec3(0.235, 0.130, 0.075) * (0.6 + 0.8 * fine), rs * 0.36);
		vec2 g = UV2 / vec2(2.4, 1.2); float px = fwidth(g.y) + fwidth(g.x); vec2 f = abs(fract(g) - 0.5); float seam = max(smoothstep(0.492 - px * 0.5, 0.5, f.y), smoothstep(0.496 - px * 0.5, 0.5, f.x) * 0.7) * wall * (1.0 - smoothstep(0.10, 0.35, px)); col *= 1.0 - 0.34 * seam; vec2 tie = (abs(fract(g * vec2(2.0, 1.0)) - 0.5)) * vec2(1.2, 1.2); col *= 1.0 - 0.6 * wall * near * smoothstep(0.045, 0.030, length(tie));
		if (near > 0.0) { vec3 w3 = q + (vec3(tnoise(q * 9.0), tnoise(q * 9.0 + 17.0), 0.5) - 0.5) * 0.22 + (vec3(fine, tnoise(q * 1.3 + 31.0), tnoise(q * 1.3 + 67.0)) - 0.5) * 0.9; float ca = tnoise(w3 * vec3(0.16, 0.11, 0.16)), v = abs(ca - 0.5), v2 = abs(tnoise(w3 * vec3(0.34, 0.24, 0.34) + 13.0) - 0.52), area = smoothstep(0.42, 0.60, tnoise(q * 0.13 + 7.0)); float cr = max((1.0 - smoothstep(0.0004, 0.0032, v)), (1.0 - smoothstep(0.0006, 0.0042, v2)) * area * 0.7) * near; col *= 1.0 - 0.55 * cr; nn += vec2(dFdx(cr), dFdy(cr)) * 0.6; float chip = smoothstep(0.70, 0.74, tnoise(q * 1.9 + 50.0) * 0.6 + tnoise(q * 7.5) * 0.4); col = mix(col, COLOR.rgb * vec3(1.05, 0.98, 0.88) * (0.55 + lum * 2.6), chip * 0.45); }
		r = 0.80 + 0.12 * fine; met = 0.0; nn *= 0.9; }
	if (K == 24 || K == 25) { // grown, or cast by something that did not use moulds: smooth skin in bands of lilac and slate; 25 has seams
		float S = big_ > 1.5 ? 0.35 : 1.0, along = UV2.y * S, bd = tnoise(vec3(along * 0.115, 2.0, 5.0)) * 0.72 + tnoise(vec3(along * 0.43, UV2.x * 0.05, 8.0)) * 0.28, fine = tnoise(sh * S * 2.3), str = tnoise(vec3(UV2.x * S * 1.9, along * 0.12, 3.0));
		col = COLOR.rgb * mix(vec3(1.10, 1.0, 1.03), vec3(0.52, 0.66, 0.76), smoothstep(0.40, 0.62, bd) * (K == 24 ? 0.95 : 0.35)) * (0.80 + 0.28 * str + 0.14 * fine) * (0.86 + 0.5 * dot(c.rgb, vec3(0.34)));
		if (K == 25) { vec2 g = UV2 * S / vec2(3.6, 2.6); g.x += 0.5 * mod(floor(g.y), 2.0) + 0.15 * sin(floor(g.y) * 2.3); float one = fract(sin(dot(floor(g), vec2(12.98, 78.23))) * 43758.5); vec2 f = abs(fract(g) - 0.5); float px = fwidth(g.x) + fwidth(g.y); float seam = smoothstep(0.488 - px * 0.5, 0.5, max(f.x * 1.004, f.y)) * (1.0 - smoothstep(0.25, 0.7, px)); col *= (0.88 + 0.24 * one) * (1.0 - 0.55 * seam); }
		float stain = smoothstep(0.50, 0.78, tnoise(sh * S * vec3(1.6, 0.09, 1.6) + 4.0)) * step(abs(mn.y), 0.75); col *= 1.0 - 0.34 * stain; r = 0.44 + 0.26 * fine + 0.12 * stain; met = 0.0; nn *= 0.30; col += vec3(0.10, 0.09, 0.14) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * COLOR.rgb; }
	if (K == 31) { // pale rock, freshly cut: the grain of the picture without its colour, and what ran down it since
		float lum = dot(c.rgb, vec3(0.34)), w1 = tnoise(sh * 0.33 + 3.0), run = tnoise(sh * vec3(1.9, 0.10, 1.9)), wall = step(abs(mn.y), 0.7); col = COLOR.rgb * clamp(0.34 + 2.5 * lum, 0.0, 1.22) * mix(vec3(1.06, 0.99, 0.95), vec3(0.90, 0.95, 1.02), w1) * (0.84 + 0.30 * tnoise(sh * 2.3)); col *= 1.0 - 0.34 * smoothstep(0.50, 0.76, run) * wall; r = 0.86; met = 0.0; dn *= 0.9; }
	if (K == 32) { // dust, trodden here and drifted there
		float lum = dot(mix(c.rgb, textureLod(tex_c, vec3(0.5, 0.5, 17.0), 9.0).rgb, smoothstep(14.0, 70.0, -VERTEX.z)), vec3(0.34)), w1 = tnoise(sh * 0.055 + 3.0), w2 = tnoise(sh * 0.31), w3 = tnoise(sh * vec3(0.9, 0.9, 0.35)); col = COLOR.rgb * clamp(0.62 + 1.35 * lum, 0.0, 1.2) * mix(vec3(0.94, 0.95, 1.05), vec3(1.05, 1.0, 0.94), w1) * (0.80 + 0.26 * w2 + 0.14 * w3); r = 0.94; met = 0.0; dn *= 0.7; }
	float open_ = 0.0;
	if (K == 27) { // hull of the spires: one skin of dull lilac metal, long seams that follow the sweep, rubbed pink where the dust blows; UV2 = metres to the open side, angle round the blade
		float near = smoothstep(150.0, 30.0, -VERTEX.z), fine = tnoise(sh * 2.1), w1 = tnoise(vec3(mp.x * 0.10, mp.y * 0.035, mp.z * 0.10)), str = tnoise(vec3(mp.x * 0.9 + mp.y * 0.12, mp.y * 0.11, mp.z * 0.9)), grain = tnoise(vec3(mp.x * 4.0 + mp.y * 0.6, mp.y * 0.16, mp.z * 4.0)), rub = tnoise(vec3(mp.x * 1.5 + mp.y * 0.22, mp.y * 0.040, mp.z * 1.5 + 9.0));
		col = COLOR.rgb * 0.34 * mix(vec3(0.60, 0.84, 1.20), vec3(0.98, 0.95, 1.08), w1) * (0.44 + 0.84 * str + 0.16 * grain); col = mix(col, vec3(0.30, 0.120, 0.180), smoothstep(0.56, 0.74, rub * 0.80 + w1 * 0.24) * 0.66 * (0.55 + 0.6 * grain));
		float g = mp.y * 0.060 + mp.x * 0.055 + 0.55 * sin(mp.y * 0.050 + mp.x * 0.06) + mn.z * 0.06; float pg = fwidth(g), tg = abs(fract(g) - 0.5); float seam = smoothstep(0.0185 + pg, 0.0090, 0.5 - tg) * step(pg, 0.4);
		float h = mp.x * 0.115 - mp.y * 0.012 + 0.6 * sin(mp.y * 0.038 + 1.0); float ph = fwidth(h), th = abs(fract(h) - 0.5); seam = max(seam, smoothstep(0.0100 + ph, 0.0040, 0.5 - th) * step(ph, 0.3) * 0.8); col *= 0.92 + 0.16 * fract(sin(floor(g) * 78.2 + floor(h) * 3.7) * 437.5); col *= 1.0 - 0.86 * seam; col += vec3(0.08, 0.08, 0.12) * smoothstep(0.036, 0.021, 0.5 - tg) * (1.0 - seam) * near;
		r = 0.42 + 0.22 * fine + 0.10 * seam; met = 0.30; nn *= 0.07; c.a = 1.0 - 0.6 * seam; col += vec3(0.08, 0.08, 0.14) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		float pe = fwidth(UV2.x); open_ = smoothstep(pe + 0.02, -pe - 0.02, UV2.x - 0.30); float lip = smoothstep(0.24 + pe, 0.14, abs(UV2.x - 0.12)), rim = smoothstep(0.30 + pe, 0.20, abs(UV2.x - 0.62)) * (1.0 - open_); col = mix(col, COLOR.rgb * 0.52, rim * 0.8);
		if (open_ > 0.0) { // the open side: ribs, conduits, and here and there a lamp somebody left on
			vec2 q = vec2(mp.x * 2.2 + 0.4 * sin(mp.y * 0.30), mp.y * 0.95); float px = fwidth(q.x) + fwidth(q.y), one = fract(sin(dot(floor(q * vec2(1.0, 0.5)), vec2(12.98, 78.23))) * 43758.5), k2 = 1.0 - smoothstep(0.3, 0.9, px); vec2 f = abs(fract(q) - 0.5);
			vec3 in_ = vec3(0.060, 0.060, 0.098) * (0.55 + 1.2 * one * k2 + 0.35 * tnoise(sh * 1.3)); in_ *= mix(1.0, 0.35 + 0.65 * smoothstep(0.5, 0.36, max(f.x, f.y)), k2); in_ += vec3(0.055, 0.065, 0.120) * smoothstep(0.16, 0.06, abs(fract(mp.x * 0.8 + 0.3 * sin(mp.y * 0.21)) - 0.5)) + vec3(0.05, 0.06, 0.11) * smoothstep(0.12, 0.04, abs(fract(mp.y * 0.192 + 0.5 + 0.02 * sin(mp.x)) - 0.5)); col = mix(col, mix(in_ * 0.62, vec3(0.008, 0.008, 0.014), lip), open_); } }
	if (K == 26) { col = COLOR.rgb * (0.28 + 2.1 * dot(c.rgb, vec3(0.34))) * (0.62 + 0.76 * tnoise(sh * 1.7)) * mix(vec3(0.82, 1.0, 0.86), vec3(1.18, 1.0, 0.66), tnoise(sh * 0.33 + 5.0)); r = 0.95; met = 0.0; }
	float big = tnoise(sh * (big_ > 3.0 ? 0.05 : 0.45)), up = mn.y;
	if (K == 3) { col = pearl(clamp(dot(NORMAL, VIEW), 0.0, 1.0), col); r *= 0.8; }
	float grime = smoothstep(2.4, -0.4, mp.y + big * 2.2) * step(abs(up), 0.8) * step(big_, 3.0) * (K > 23 ? 0.0 : 1.0);
	col *= mix(1.0, 0.52, grime); r = mix(r, 0.85, grime * 0.6);
	if (land_size > 0.0) { float up_from = sh.y - textureLod(land, sh.xz / land_size + 0.5, 0.0).r; float foot = smoothstep(0.62, 0.0, up_from + (big - 0.40) * 0.75 + (c.a - 0.5) * 0.2) * smoothstep(0.92, 0.70, up) * step(-1.5, up_from); col = mix(col, soil * (0.35 + 0.75 * c.a), foot * 0.55); r = mix(r, 0.95, foot); met *= 1.0 - foot; grime = max(grime, foot * 0.9); }
	float cell = K == 11 && COLOR.b > COLOR.r * 2.5 && COLOR.b > COLOR.g * 1.5 ? 1.0 : 0.0; // solar cells: rain keeps the glass clean
	if (cell > 0.5) { // dark silicon behind glass: wafers with cut corners, thin silver between them, dust along the lower edge
		vec2 g = UV2 / 0.156, f = abs(fract(g) - 0.5); float px = max(fwidth(g.x), fwidth(g.y)), near = 1.0 - smoothstep(0.25, 0.7, px); float gapw = max(0.022, px * 0.7); float line = max(smoothstep(0.5 - gapw, 0.5, max(f.x, f.y)), smoothstep(0.90, 0.93, f.x + f.y));
		float bus = smoothstep(0.012 + px * 0.6, 0.0, abs(abs(fract(g.x) - 0.5) - 0.17)); float one = fract(sin(dot(floor(g), vec2(12.98, 78.23))) * 43758.5);
		vec3 si = mix(vec3(0.010, 0.016, 0.040), vec3(0.018, 0.034, 0.085), one * near + 0.5 * (1.0 - near)); col = mix(si, vec3(0.34, 0.37, 0.40), (line * 0.75 + bus * 0.35) * near + 0.07 * (1.0 - near)); float dust = smoothstep(0.35, 0.85, tnoise(sh * vec3(1.3, 0.8, 1.3)) * 0.8 + tnoise(sh * 9.0) * 0.3) * 0.22; col = mix(col, vec3(0.30, 0.27, 0.21), dust); r = mix(0.10, 0.55, dust * 2.0); met = 0.0; }
	float m = moss * (1.0 - 0.9 * cell) * (K == 26 ? 0.0 : 1.0) * smoothstep(0.35, 0.75, (up * 0.5 + 0.35) * 0.9 + (0.5 - c.a) * 0.5 + (big - 0.5) * 1.1 + grime * 0.35) * (K == 10 && up > 0.8 ? 0.4 : 1.0); if (K == 11 && up > 0.8) m *= mix(1.0, smoothstep(0.58, 0.78, big), aged); // feet keep a floor clean
	col = mix(col, moss_col * mix(vec3(0.72, 0.86, 0.80), vec3(1.30, 1.12, 0.80), tnoise(sh * 5.0)) * (0.35 + 0.8 * c.a) * (0.45 + 1.1 * tnoise(sh * 21.0)), m); r = mix(r, 0.92, m); met *= 1.0 - m;
	float s = soot * smoothstep(0.30, 0.78, big + (0.5 - abs(up)) * 0.2); col *= mix(1.0, 0.22, s); r = mix(r, 0.9, s * 0.7);
	float sn = snow * smoothstep(0.45, 0.7, up + (big - 0.5) * 0.5); col = mix(col, vec3(0.82, 0.87, 0.93), sn); r = mix(r, 0.7, sn); met *= 1.0 - sn;
	float pud = wet * smoothstep(0.42, 0.60, (rain > 0.0 ? tnoise(sh * vec3(0.55, 0.3, 0.55)) * 0.62 + tnoise(sh * vec3(2.3, 0.3, 2.3)) * 0.30 + (1.0 - c.a) * 0.10 : tnoise(sh * vec3(0.8, 0.3, 0.8))) + (up > 0.7 ? 0.12 : -0.08)); r = mix(r, 0.07, pud); col *= mix(1.0, 0.6, pud); nn *= 1.0 - pud * 0.75;
	if (rain > 0.0 && up > 0.7 && VERTEX.z > -30.0) { // drops land in the puddles
		vec2 g = sh.xz * 5.2, i = floor(g); float one = rnd(i), t = fract(TIME * (0.9 + 0.4 * one) + one * 7.0); vec2 o = fract(g) - 0.3 - 0.4 * vec2(rnd(i + 3.0), rnd(i + 9.0)); float R = length(o), w = smoothstep(0.09, 0.0, abs(R - t * 0.36)) * (1.0 - t) * step(0.45, rnd(i + floor(TIME * (0.9 + 0.4 * one) + one * 7.0))); nn += (R > 0.001 ? o / R : vec2(0.0)) * w * 0.30 * rain * pud * smoothstep(16.0, 6.0, -VERTEX.z);
		r = mix(r, 0.30, rain * 0.75 * (1.0 - pud)); col *= mix(1.0, 0.62, rain * (1.0 - pud)); nn *= 1.0 - 0.35 * rain; }
	float lit = step(0.01, COLOR.a); vec3 calm = COLOR.rgb * COLOR.a * 2.0;
	if (K == 29 && UV.y > 0.0) { float t = floor(TIME * 13.0), one = rnd(vec2(t, UV.y * 91.0)); calm *= fract(TIME * 0.11 + UV.y) > 0.82 && one < 0.5 ? 0.18 : 1.0; } // a tube on its last legs
	if (K == 28) { // glass with a room behind it; COLOR.a = how likely somebody left the light on
		vec3 T = normalize(cross(vec3(0.0, 1.0, 0.0), W)), D = normalize(sh - CAMERA_POSITION_WORLD); vec2 cell = floor((org.xz - W.xz * 0.5) * 1.7) + floor(org.y); float id = rnd(cell + UV.y * 17.0), on_ = step(1.0 - COLOR.a, fract(id * 5.7)); lit = 0.0;
		vec3 tone = mix(mix(vec3(1.0, 0.66, 0.34), vec3(1.0, 0.83, 0.62), fract(id * 3.1)), mix(vec3(0.45, 0.85, 1.0), COLOR.rgb, step(0.5, fract(id * 41.0))), step(0.66, fract(id * 17.0))); vec3 in_ = room(vec3(UV2.x, UV2.y, 0.0), vec3(dot(D, T), D.y, -dot(D, W)), id, tone);
		float drop = fract(id * 23.0) > 0.55 ? 3.6 - 2.2 * fract(id * 61.0) : 9.0, px = fwidth(UV2.y) * 9.0; if (UV2.y > drop) in_ = tone * mix(0.16 + 0.30 * smoothstep(0.35, 0.6, abs(fract(UV2.y * 9.0) - 0.5) * 2.0), 0.28, clamp(px, 0.0, 1.0)); // a blind, half down
		calm = in_ * mix(0.010, 0.80, on_); col = vec3(0.018, 0.022, 0.028); r = 0.07 + 0.25 * smoothstep(0.55, 0.9, tnoise(sh * vec3(5.0, 0.6, 5.0))); met = 0.0; nn = vec2(0.0); c.a = 1.0; }
	if (K == 30) { // a tower a long way off: rows of windows, some of them lit
		vec2 g = UV2 / vec2(3.0, 3.5), i = floor(g), f = abs(fract(g) - 0.5); float px = clamp(fwidth(g.x) + fwidth(g.y), 0.0, 1.0), one = rnd(i + UV.y * 53.0), band = rnd(vec2(floor(g.x / 5.0), i.y) + UV.y * 11.0); float on_ = step(0.74, one * 0.55 + band * 0.45); lit = 0.0;
		float glass = smoothstep(0.36 + px * 0.4, 0.34, f.x) * smoothstep(0.32 + px * 0.4, 0.30, f.y) * step(abs(up), 0.5); glass = mix(glass, 0.40 * step(abs(up), 0.5), smoothstep(0.4, 1.0, px)); col = COLOR.rgb * mix(1.0, 0.25, glass); r = mix(0.8, 0.15, glass); met = 0.0; nn = vec2(0.0);
		calm = glass * mix(on_, 0.22, smoothstep(0.5, 1.0, px)) * mix(vec3(1.0, 0.70, 0.40), vec3(0.55, 0.85, 1.0), step(0.72, fract(one * 9.7))) * COLOR.a * (0.4 + 0.9 * fract(one * 31.0)); }
	ALBEDO = mix(col, COLOR.rgb * 0.3, lit); METALLIC = met * (1.0 - lit); ROUGHNESS = clamp(r, 0.05, 1.0); SPECULAR = 0.55;
	NORMAL = K == 4 || K > 30 ? normalize((VIEW_MATRIX * vec4(normalize(W + dn * 1.1), 0.0)).xyz) : bump(NORMAL, VERTEX, uv, nn * (1.0 - lit)); AO = mix(1.0, 0.55 + 0.45 * c.a, 0.8); AO_LIGHT_AFFECT = 0.35;
	vec3 lamps = vec3(0.0); if (open_ > 0.0) { vec2 g = vec2(mp.x * 0.95, mp.y * 1.35); vec2 id = floor(g), f = fract(g) - 0.5; float one = fract(sin(dot(id, vec2(41.3, 17.7))) * 9341.7), px = fwidth(g.y); lamps = open_ * mix(vec3(0.40, 0.75, 1.0), vec3(0.80, 0.72, 1.0), fract(one * 7.0)) * step(0.93, one) * smoothstep(0.07 + px, 0.05, abs(f.y)) * smoothstep(0.30, 0.24, abs(f.x)) * 1.3 / (1.0 + px * 4.0); }
	EMISSION = K > 27 ? calm : lamps + COLOR.rgb * COLOR.a * (2.0 + 0.7 * sin(TIME * 2.5 - (UV2.x + UV2.y) * 2.5));
}
