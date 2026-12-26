shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform int layer = 0;
uniform int pass_ = 0; // 0 colour + height, 1 normal.xy + roughness + metal
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h22(vec2 p) { return vec2(h2(p + 3.1), h2(p + 71.7)); }
// periodic noise: p in cells, per = cells across the tile
float vn(vec2 p, float per) {
	vec2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 a = mod(i, per), b = mod(i + 1.0, per);
	return mix(mix(h2(a), h2(vec2(b.x, a.y)), f.x), mix(h2(vec2(a.x, b.y)), h2(b), f.x), f.y);
}
float fbm(vec2 uv, float per, int oct) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < oct; i++) { s += a * vn(uv * per + float(i) * 17.0 * 0.0, per); n += a; per *= 2.0; a *= 0.52; } return s / n; }
vec3 vor(vec2 uv, float per) { // f1, f2, id
	vec2 p = uv * per, i = floor(p), f = fract(p); float a = 9.0, b = 9.0, id = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 c = mod(i + g, per); vec2 r = g + 0.15 + 0.7 * h22(c) - f; float d = dot(r, r);
		if (d < a) { b = a; a = d; id = h2(c + 9.0); } else if (d < b) b = d; }
	return vec3(sqrt(a), sqrt(b), id);
}
float ridge(vec2 uv, float per, int o) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < o; i++) { s += a * (1.0 - abs(vn(uv * per, per) * 2.0 - 1.0)); n += a; per *= 2.0; a *= 0.5; } return s / n; }
float box_edge(vec2 f, vec2 size) { vec2 d = min(f, size - f); return min(d.x, d.y); }
float bolt(vec2 f, vec2 at, float r) { float d = length(f - at) / r; return d < 1.0 ? sqrt(1.0 - d * d) : 0.0; }

void surf(vec2 uv, out vec3 col, out float h, out float rough, out float metal) {
	float g = fbm(uv, 6.0, 6), g2 = fbm(uv + 0.37, 24.0, 4), fine = vn(uv * 256.0, 256.0);
	metal = 0.0;
	if (layer == 0) { // painted military steel, 2 m tile of bolted plates
		vec2 p = uv * vec2(2.0, 4.0); float rowi = mod(floor(p.y), 4.0); p.x += step(0.5, mod(rowi, 2.0)) * 0.5; vec2 id = vec2(mod(floor(p.x), 2.0), rowi);
		vec2 f = fract(p) * vec2(0.5, 0.25); float e = box_edge(f, vec2(0.5, 0.25));
		h = 0.55 + 0.25 * smoothstep(0.002, 0.009, e); float b = 0.0;
		for (int k = 0; k < 4; k++) { vec2 c = vec2(k < 2 ? 0.025 : 0.475, mod(float(k), 2.0) < 0.5 ? 0.025 : 0.225); b = max(b, bolt(f, c, 0.011)); }
		h += b * 0.2; if (h2(id + 2.0) > 0.6) { float s = abs(fract(f.y * 26.0) - 0.5); float in_ = step(0.09, f.x) * step(f.x, 0.41) * step(0.07, f.y) * step(f.y, 0.18); h -= in_ * smoothstep(0.32, 0.18, s) * 0.3; }
		float chip = smoothstep(0.60, 0.66, g2 * 0.55 + g * 0.35 + smoothstep(0.03, 0.0, e) * 0.22); float grime = smoothstep(0.45, 0.8, fbm(uv * vec2(1.0, 1.0) + vec2(0.0, 0.1), 5.0, 4));
		float scratch = smoothstep(0.93, 1.0, vn(uv * vec2(220.0, 12.0), 220.0)) * smoothstep(0.5, 0.7, g);
		col = vec3(0.80 + 0.10 * h2(id)) * mix(1.0, 0.6, grime) * (0.93 + 0.1 * fine); col = mix(col, vec3(0.50, 0.47, 0.43), chip * 0.8); col += scratch * 0.15; col *= mix(0.35, 1.0, smoothstep(0.0, 0.007, e));
		h -= chip * 0.05; h += (fine - 0.5) * 0.02; rough = mix(0.42, 0.68, grime) - chip * 0.12 + (g2 - 0.5) * 0.25; metal = 0.25 + chip * 0.65;
	} else if (layer == 1) { // corroded industrial plate with corrugation
		float w = sin(uv.x * TAU * 16.0) * 0.5 + 0.5; float seam = min(fract(uv.y * 2.0), 1.0 - fract(uv.y * 2.0)); float rust = smoothstep(0.38, 0.62, g * 0.75 + g2 * 0.3 + (0.5 - w) * 0.10); float hole = smoothstep(0.70, 0.76, g * 0.6 + g2 * 0.45);
		h = 0.35 + w * 0.35 + smoothstep(0.0, 0.02, seam) * 0.12 + rust * (g2 - 0.5) * 0.2 - hole * 0.15; vec3 paint = vec3(0.72, 0.70, 0.66) * (0.8 + 0.3 * g2); vec3 ox = mix(vec3(0.30, 0.13, 0.06), vec3(0.72, 0.36, 0.14), g2);
		float drip = smoothstep(0.55, 0.8, vn(uv * vec2(48.0, 4.0), 48.0)) * (1.0 - fract(uv.y * 2.0)); col = mix(paint, ox, clamp(rust + drip * 0.5, 0.0, 1.0)); col *= mix(0.5, 1.0, smoothstep(0.0, 0.02, seam)) * (0.75 + 0.25 * w); col = mix(col, vec3(0.08, 0.05, 0.04), hole); rough = mix(0.5, 0.9, rust); metal = 0.6 * (1.0 - rust);
	} else if (layer == 2) { // ancient masonry, 4 m tile
		vec2 p = uv * vec2(3.0, 5.0); float rowi = mod(floor(p.y), 5.0); p.x += h2(vec2(rowi, 5.0)); vec2 id = vec2(mod(floor(p.x), 3.0), rowi); vec2 f = fract(p) * vec2(0.333, 0.2);
		float wob = (g2 - 0.5) * 0.016; float e = box_edge(f, vec2(0.333, 0.2)) + wob; float joint = smoothstep(0.002, 0.013, e); float vein = pow(ridge(uv + vec2(g * 0.12, g2 * 0.05), 4.0, 5), 7.0); float chip = smoothstep(0.62, 0.72, g2 * 0.7 + smoothstep(0.03, 0.0, e) * 0.35 + (g - 0.5) * 0.3);
		vec3 cr = vor(uv + g2 * 0.03, 5.0); float crack = smoothstep(0.035, 0.0, cr.y - cr.x) * smoothstep(0.45, 0.6, g);
		h = 0.25 + joint * (0.45 + 0.12 * h2(id)) - chip * 0.16 - crack * 0.3 + (g2 - 0.5) * 0.12 + (fine - 0.5) * 0.02;
		col = mix(vec3(0.86, 0.83, 0.77), vec3(0.95, 0.94, 0.91), h2(id + 4.0)) * (0.80 + 0.32 * g2); col = mix(col, vec3(0.52, 0.53, 0.55), vein * 0.65); col = mix(col, col * vec3(0.72, 0.68, 0.60), chip); col *= mix(0.34, 1.0, joint) * (1.0 - crack * 0.6);
		rough = mix(0.9, 0.46, joint * (1.0 - chip)) + (g2 - 0.5) * 0.3;
	} else if (layer == 3) { // alien enamel: flowing lapped scales with inlaid lines
		vec2 w = uv + 0.035 * vec2(sin(uv.y * TAU * 2.0), sin(uv.x * TAU * 2.0)) ; vec2 p = w * vec2(6.0, 8.0); float r0 = floor(p.y); vec2 best = vec2(0.0); float hh = 0.0; float idv = 0.0;
		for (int k = 0; k < 2; k++) { float row = r0 + float(k); vec2 q = vec2(p.x + 0.5 * mod(row, 2.0), p.y - row); vec2 c = vec2(fract(q.x) - 0.5, q.y); float d = length(c * vec2(1.0, 0.82)); if (d < 0.72) { hh = 0.35 + 0.4 * (1.0 - d) + 0.12 * float(1 - k); idv = h2(vec2(mod(floor(q.x), 6.0), mod(row, 8.0))); best = vec2(d, 1.0); if (k == 0) break; } }
		float rim = smoothstep(0.60, 0.70, best.x); float line = smoothstep(0.05, 0.0, abs(best.x - 0.42)); h = hh + rim * 0.1 - line * 0.08; col = vec3(0.80 + 0.2 * idv) * (0.88 + 0.16 * g); col = mix(col, vec3(1.0, 0.92, 0.72), line * 0.7); col *= mix(1.0, 0.55, rim);
		rough = 0.16 + 0.12 * g2 + rim * 0.2; metal = 0.55 + line * 0.4;
	} else if (layer == 4) { // layered cliff rock
		vec2 w = uv + 0.05 * vec2(g - 0.5, g2 - 0.5); float r = ridge(w, 4.0, 7); float r2 = ridge(w.yx + 0.3, 9.0, 5); float str = fbm(vec2(uv.x * 1.0, uv.y + g * 0.14), 5.0, 2); float led = fract(uv.y * 7.0 + g * 1.6); float step_ = smoothstep(0.0, 0.75, led) * smoothstep(1.0, 0.9, led);
		float gash = smoothstep(0.80, 0.95, r); h = 0.18 + 0.42 * step_ + 0.32 * (1.0 - r) + 0.14 * r2 + (g2 - 0.5) * 0.28 - gash * 0.2; col = vec3(0.66) * (0.62 + 0.62 * h) * (0.82 + 0.36 * str); col *= mix(vec3(1.06, 1.0, 0.92), vec3(0.92, 0.97, 1.05), g); col *= 1.0 - gash * 0.4; col += (fine - 0.5) * 0.05; rough = 0.80 + 0.14 * g2;
	} else if (layer == 5) { // turf
		float bl = 0.0, tone = 0.0; vec2 wuv = uv + vec2(g - 0.5, g2 - 0.5) * 0.012;
		for (int k = 0; k < 5; k++) { // layers of short blades: one leaning segment per jittered cell
			float per = 34.0 + float(k) * 9.0; vec2 p = wuv * per, ip = floor(p);
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 cid = ip + vec2(float(x), float(y)); vec2 w0 = mod(cid, per) + float(k) * 31.7; vec2 rn = fract(sin(vec2(dot(w0, vec2(127.1, 311.7)), dot(w0, vec2(269.5, 183.3)))) * 43758.5); float ang = rn.x * 6.283 + rn.y * 3.0;
				vec2 q = p - cid - rn; vec2 dr = vec2(cos(ang), sin(ang)); float al = dot(q, dr), ac = abs(dot(q, vec2(-dr.y, dr.x))); float half_w = 0.13 * (1.0 - smoothstep(-0.6, 0.85, al)); float in_ = smoothstep(half_w, half_w * 0.35, ac) * smoothstep(-0.65, -0.5, al) * step(al, 0.85) * step(0.001, half_w);
				float hh = in_ * (0.35 + 0.13 * float(k) + 0.25 * al * 0.6 + 0.12 * rn.y); if (hh > bl) { bl = hh; tone = rn.x; } } }
		vec3 v = vor(uv + g2 * 0.02, 30.0); float leaf = smoothstep(0.40, 0.22, v.x) * step(0.93, v.z); h = 0.2 + 0.5 * bl + 0.3 * (g2 - 0.4) + leaf * 0.15; col = mix(vec3(0.24, 0.30, 0.14), vec3(0.58, 0.64, 0.32), bl * 0.9); col = mix(col, vec3(0.62, 0.60, 0.34), smoothstep(0.72, 0.95, tone) * 0.45); col = mix(col, vec3(0.38, 0.52, 0.26), leaf * 0.8); col = mix(col, vec3(0.40, 0.33, 0.23) * (0.7 + 0.5 * g2), smoothstep(0.56, 0.70, g * 0.65 + g2 * 0.42) * 0.85); rough = 0.86;
	} else if (layer == 6) { // ash, soil and rubble
		vec3 v = vor(uv + g2 * 0.03, 16.0), v2 = vor(uv + 0.31 + g * 0.02, 44.0); float peb = smoothstep(0.45, 0.25, v.x) * step(0.74, v.z); float pe2 = smoothstep(0.42, 0.2, v2.x) * step(0.66, v2.z); float rip = sin((uv.y + g * 0.16) * TAU * 11.0) * 0.5 + 0.5;
		h = 0.32 + 0.14 * rip * g + 0.26 * peb * (0.7 + 0.5 * g2) + 0.12 * pe2 + 0.34 * (g2 - 0.5) + 0.06 * (fine - 0.5); col = vec3(0.64, 0.62, 0.60) * (0.62 + 0.62 * g2) * (0.9 + 0.12 * rip); col = mix(col, vec3(0.5 + 0.28 * fract(v.z * 37.0)), peb * 0.6); col *= 0.7 + 0.42 * smoothstep(0.15, 0.6, h); col += (fine - 0.5) * 0.08; rough = 0.9 - peb * 0.14;
	} else if (layer == 7) { // deck plate: tread pattern, wet and worn
		vec2 p = uv * 2.0; vec2 f = fract(p); float e = box_edge(f, vec2(1.0)); vec2 q = uv * 24.0; vec2 ci = floor(q); vec2 c = fract(q) - 0.5; float s = mod(ci.x + ci.y, 2.0) < 0.5 ? 1.0 : -1.0; vec2 r = vec2(c.x + s * c.y, c.y - s * c.x) * 0.7071; float tr = smoothstep(1.0, 0.7, length(r / vec2(0.40, 0.11))); float wear = smoothstep(0.45, 0.7, g);
		h = 0.4 + tr * 0.22 * (1.0 - wear * 0.5); float gap = smoothstep(0.004, 0.014, e); h *= mix(0.4, 1.0, gap); float b = 0.0; for (int k = 0; k < 4; k++) b = max(b, bolt(f, vec2(k < 2 ? 0.05 : 0.95, k % 2 == 0 ? 0.05 : 0.95), 0.018)); h += b * 0.15;
		col = vec3(0.58) * (0.72 + 0.4 * g2); col = mix(col, vec3(0.78, 0.79, 0.80), tr * wear * 0.7); col *= mix(0.25, 1.0, gap); float stain = smoothstep(0.55, 0.75, fbm(uv + 0.6, 7.0, 4)); col = mix(col, vec3(0.16, 0.13, 0.11), stain * 0.6); rough = mix(0.36, 0.62, g2) - stain * 0.18; metal = 0.75 - stain * 0.4;
	} else { // snow and glazed ice
		float ic = smoothstep(0.50, 0.62, g); vec3 v = vor(uv + g2 * 0.04, 6.0); float cr = smoothstep(0.03, 0.0, v.y - v.x) * ic; h = 0.5 + (1.0 - ic) * 0.22 * g2 + 0.1 * vn(uv * 64.0, 64.0) * (1.0 - ic) - cr * 0.18; col = mix(vec3(0.93, 0.95, 0.97) * (0.9 + 0.12 * g2), vec3(0.62, 0.78, 0.88) * (0.8 + 0.3 * g2), ic); col += cr * 0.15; rough = mix(0.74, 0.14, ic); }
	h = clamp(h, 0.0, 1.0); rough = clamp(rough, 0.06, 1.0);
}
void fragment() {
	vec3 c, c2; float h, r, m, a, b, x, y; surf(UV, c, h, r, m);
	if (pass_ == 0) COLOR = vec4(clamp(c, 0.0, 1.0), h);
	else { float e = 1.0 / 1024.0; float amp = layer == 5 ? 9.0 : (layer == 4 ? 26.0 : (layer == 6 ? 12.0 : (layer == 2 ? 15.0 : 13.0)));
		surf(fract(UV + vec2(e, 0.0)), c2, a, x, y); surf(fract(UV + vec2(0.0, e)), c2, b, x, y); vec3 n = normalize(vec3((h - a) * amp, (h - b) * amp, 1.0)); COLOR = vec4(n.xy * 0.5 + 0.5, r, clamp(m, 0.0, 1.0)); }
}
