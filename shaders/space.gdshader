shader_type sky;
uniform vec3 zenith : source_color; uniform vec3 horizon : source_color; uniform vec3 neb_a : source_color; uniform vec3 neb_b : source_color;
uniform float stars = 1.0; uniform float flat_world = 0.0; uniform float rise = 0.45; uniform float deep = 0.0; uniform float clouds = 0.0; uniform vec3 cloud_col : source_color = vec3(1.0);
uniform vec4 arc = vec4(0.0); uniform float arc_w = 0.0; uniform float arc_solid = 0.0; uniform vec3 arc_col : source_color = vec3(1.0); // the ring of the world we stand on: its axis, where it begins, how wide
uniform float paint = 0.0; // photographed clouds, coloured from this world's own palette
uniform float ring = 0.0; // 1 = the world's own ring arches overhead, 2 = the same, broken and burning
// Bodies in the sky: direction, then angular radius (0 = none).
uniform vec4 moon = vec4(0.0); uniform vec3 moon_col : source_color = vec3(1.0);
uniform vec4 giant = vec4(0.0); uniform vec3 giant_col : source_color = vec3(1.0); uniform float tilt = 0.45;
uniform vec4 moonlet = vec4(0.0); uniform vec3 moonlet_col : source_color = vec3(1.0);
uniform vec4 sun_a = vec4(0.0); uniform vec3 sun_a_col : source_color = vec3(1.0); uniform vec4 sun_b = vec4(0.0); uniform vec3 sun_b_col : source_color = vec3(1.0); // worlds with suns one can look at
uniform float glare = 1.0; uniform float veil_amt = 0.55; uniform float body = 0.0; uniform float lift = 1.0; // how solid the moons look by day
 uniform float air = 1.0; // how much sky lies in front of them
// A photographed sky (upper half, 2:1 strip). photo_u is where its sun sits, so it can be turned to match the light.
uniform sampler2D photo : filter_linear, repeat_enable, hint_default_black; uniform float photo_on = 0.0; uniform float photo_u = 0.6; uniform float photo_gain = 1.0; uniform vec3 photo_tint : source_color = vec3(1.0); uniform vec3 floor_col : source_color = vec3(0.2);
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
bool on_disc(vec3 d, vec4 b, float reach, out vec2 o) {
	if (b.w < 0.001 || dot(d, b.xyz) < cos(b.w * reach)) return false;
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), b.xyz)), u = cross(b.xyz, r); o = vec2(dot(d, r), dot(d, u)) / sin(b.w); return true;
}
vec3 light_on(vec4 b, vec3 sd) { vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), b.xyz)), u = cross(b.xyz, r); return normalize(vec3(dot(sd, r), dot(sd, u) + 0.25, -dot(sd, b.xyz) + 0.55)); }
// Seas, then three sizes of crater, each a bowl with a raised rim.
vec3 cratered(vec3 p, vec3 L, vec3 col, float seed, int depth) {
	vec3 b = vec3(0.0); float al = 1.0, sc = 2.3;
	for (int o = 0; o < depth; o++) {
		vec3 x = p * sc + seed + float(o) * 7.7, i = floor(x - 0.5);
		for (int k = 0; k < 8; k++) {
			vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1)); float h = h3(c + 0.5), g = h3(c + 17.3); vec3 q = x - (c + 0.5 + (vec3(h, g, h3(c + 5.1)) - 0.5) * 0.5); float t = length(q) / (0.10 + 0.34 * g * g);
			if (t < 1.8) { vec3 dir = q / max(length(q), 0.001); b += dir * (t < 1.0 ? -smoothstep(0.35, 0.85, t) * (1.0 - smoothstep(0.90, 1.0, t)) : 0.7 * exp(-(t - 1.0) * 5.0)) * (o == 0 ? 1.0 : 0.8); al *= t < 0.8 ? 0.90 : 1.0 + 0.12 * exp(-(t - 0.8) * 4.0); }
		}
		sc *= 2.2;
	}
	al *= mix(1.0, 0.56, smoothstep(0.44, 0.60, fbm(p * 1.5 + seed))); al *= 0.82 + 0.36 * fbm(p * 11.0 + seed);
	return col * al * (0.02 + 1.05 * clamp(dot(normalize(p + b * 0.55), L), 0.0, 1.0));
}
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0);
	vec3 c = mix(horizon, zenith, flat_world > 0.5 ? mix(pow(y, rise), smoothstep(0.30, 0.84, pow(y, rise)), deep) : fbm(d * 1.5 + 9.0));
	float n = fbm(d * 2.2 + 2.0), m = fbm(d * 3.1 + 11.0), amt = flat_world > 0.5 ? 0.45 * smoothstep(0.02, 0.4, d.y) : 0.75;
	c += (neb_a * pow(smoothstep(0.42, 0.85, n), 1.6) + neb_b * pow(smoothstep(0.45, 0.9, m), 1.5)) * amt * (1.0 - clouds * 0.7);
	if (deep > 0.5 && d.y > 0.08) { // the arm of a galaxy across the sky: rosy clouds, dust in front of them, and stars like sand
		float off = dot(d, vec3(0.064, -0.856, 0.511)) + 0.10 * (n - 0.5), arm = exp(-off * off * 26.0) * smoothstep(0.10, 0.42, d.y), f = fbm(d * 6.0 + vec3(n, m, n - m) * 3.0), g = fbm(d * 17.0 + vec3(m, n, f) * 2.6);
		c *= 1.0 - 0.55 * arm * smoothstep(0.50, 0.66, g); c += arm * smoothstep(0.36, 0.80, f) * mix(vec3(0.10, 0.09, 0.22), vec3(0.24, 0.12, 0.23), smoothstep(0.42, 0.68, g)) * (0.20 + 0.95 * pow(smoothstep(0.28, 0.72, g), 1.6));
		vec3 q4 = d * 420.0; float s4 = h3(floor(q4) + 5.0); c += vec3(1.0, 0.86, 0.92) * step(1.0 - 0.055 * arm * smoothstep(0.35, 0.65, f), s4) * smoothstep(0.55, 0.1, length(fract(q4) - 0.5)) * (0.2 + 0.7 * fract(s4 * 911.0)); }
	vec3 q = d * 170.0; float s = h3(floor(q)); c += vec3(0.85, 0.92, 1.0) * (flat_world > 0.5 ? smoothstep(0.12, 0.6, d.y) : 1.0) * step(0.9965, s) * smoothstep(0.45, 0.0, length(fract(q) - 0.5)) * stars * 2.0;
	if (stars > 1.5) { vec3 q3 = d * 330.0; float s3 = h3(floor(q3)); c += mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.84, 0.92), fract(s3 * 977.0)) * smoothstep(0.16, 0.55, d.y) * step(0.9915, s3) * smoothstep(0.50, 0.05, length(fract(q3) - 0.5)) * (0.25 + 1.2 * fract(s3 * 5371.0)); }
	c *= lift; vec3 sd = LIGHT0_DIRECTION; float sun = max(dot(d, sd), 0.0), veil = 0.0;
	if (photo_on > 0.5) { float el = asin(clamp(d.y, 0.0, 1.0)); vec2 pu = vec2((atan(d.x, -d.z) - atan(sd.x, -sd.z)) / 6.2831853 + photo_u, 1.0 - el / 1.5707963); vec3 ph = textureLod(photo, vec2(pu.x, clamp(pu.y, 0.002, 0.997)), 0.0).rgb * photo_gain * photo_tint; float thick = smoothstep(0.52, 0.92, ph.r / max(ph.b, 0.001)), lum = dot(ph, vec3(0.30, 0.50, 0.20));
		c = mix(ph, mix(mix(horizon, zenith, pow(y, rise)) * (0.82 + 0.30 * lum), cloud_col * clamp(0.16 + 1.05 * lum, 0.0, 1.35), thick * 0.88 * smoothstep(0.0, 0.14, d.y)) + LIGHT0_COLOR * pow(sun, 24.0) * 0.16, paint); veil = smoothstep(0.62, 0.98, c.r / max(c.b, 0.001)) * smoothstep(0.02, 0.25, d.y);
		if (flat_world > 0.5) c = mix(c, horizon * 0.9, exp(-max(d.y, 0.0) * 16.0) * 0.55);
		else { // nothing below but weather: a sea of cloud, and haze where the two meet
			if (d.y < 0.0) { vec2 u = d.xz / (0.10 - d.y); u += (vec2(fbm(vec3(u * 0.9, 1.0)), fbm(vec3(u * 0.9, 8.0))) - 0.5) * 0.35; vec3 p = vec3(u * 1.9, 5.0); float f = fbm(p) * 0.66 + fbm(p * 4.3 + 4.0) * 0.34, f2 = fbm(p + vec3(sd.xz * 0.12, 0.0)) * 0.66 + fbm(p * 4.3 + 4.0 + vec3(sd.xz * 0.30, 0.0)) * 0.34;
				vec3 deck = mix(zenith * 0.42 + horizon * 0.10, cloud_col * mix(vec3(0.50, 0.56, 0.64), vec3(1.04, 1.0, 0.94), clamp(0.52 + (f - f2) * 4.5, 0.0, 1.0)), smoothstep(0.41, 0.53, f)); c = deck; }
			c = mix(c, horizon * (0.86 + 0.22 * pow(max(dot(normalize(d.xz + 1e-4), normalize(sd.xz + 1e-4)), 0.0), 3.0)), exp(-abs(d.y) * (d.y < 0.0 ? 4.2 : 6.5)) * smoothstep(0.42, 0.10, abs(d.y))); } }
	float low = flat_world > 0.5 ? smoothstep(-0.02, 0.30, d.y) : 1.0; vec2 o;
	if (arc_w > 0.0) { float u = (dot(d, arc.xyz) - arc.w) / arc_w; if (u > 0.0 && u < 1.0) { float b1 = vn(vec3(u * 9.0, 4.0, 1.0)), b2 = vn(vec3(u * 46.0, 7.0, 2.0)) * 0.72 + vn(vec3(u * 170.0, 3.0, 5.0)) * 0.28; float wide_ = vn(vec3(u * 17.0, 1.0, 9.0)), dense = clamp(0.10 + 1.30 * smoothstep(0.12, 0.62, b1 * 0.55 + wide_ * 0.45) * (0.45 + 0.85 * b2), 0.0, 1.0) * smoothstep(0.0, 0.03, u) * smoothstep(1.0, 0.94, u) * (1.0 - 0.88 * smoothstep(0.022, 0.012, abs(u - 0.62))) * (1.0 - 0.7 * smoothstep(0.010, 0.004, abs(u - 0.31)));
		c = mix(c, mix(mix(vec3(0.62, 0.56, 0.72), vec3(1.0), smoothstep(0.25, 0.70, wide_)) * arc_col * (0.16 + 1.0 * b2 * (0.55 + 0.7 * b1)), c + arc_col * 0.4, (1.0 - air * 0.6) * (1.0 - arc_solid)), dense * smoothstep(0.02, 0.22, d.y) * (1.0 - veil * veil_amt) * 0.96); } }
	vec3 bare = c;
	if (moonlet.w > 0.0 && on_disc(d, moonlet, 1.0, o)) { float rr = dot(o, o); if (rr < 1.0) { vec3 m = cratered(vec3(o, sqrt(1.0 - rr)), light_on(moonlet, sd), moonlet_col, 31.0, 2); c = mix(c, mix(m, bare * mix(mix(0.92, 0.38, body), 0.66, paint) + m * mix(mix(0.62, 1.0, body), 1.1, paint), air), smoothstep(1.0, 0.95, rr) * mix(0.35, 1.0, low) * (1.0 - veil * veil_amt)); } }
	if (moon.w > 0.0 && on_disc(d, moon, 1.6, o)) { float rr = dot(o, o);
		if (rr < 1.0) { vec3 m = cratered(vec3(o, sqrt(1.0 - rr)), light_on(moon, sd), moon_col, 3.0, 3); c = mix(c, mix(m, bare * mix(mix(0.92, 0.38, body), 0.66, paint) + m * mix(mix(0.62, 1.0, body), 1.1, paint), air), smoothstep(1.0, 0.985, rr) * mix(0.30, 1.0, low) * (1.0 - veil * veil_amt)); }
		else c += moon_col * 0.10 * exp(-(sqrt(rr) - 1.0) * 7.0); }
	if (giant.w > 0.0 && on_disc(d, giant, 2.5, o)) {
		vec2 q2 = mat2(vec2(cos(tilt), -sin(tilt)), vec2(sin(tilt), cos(tilt))) * o; float rr = dot(o, o), e = length(vec2(q2.x, q2.y / 0.26)); vec3 L = light_on(giant, sd);
		float bands = 0.5 + 0.5 * sin(e * 34.0) * sin(e * 13.0 + 1.0); float ra = smoothstep(1.30, 1.36, e) * smoothstep(2.30, 2.20, e) * (0.35 + 0.65 * bands) * (1.0 - 0.8 * smoothstep(0.03, 0.0, abs(e - 1.86)));
		vec3 rc = giant_col * (0.62 + 0.35 * bands); if (q2.y > 0.0 && rr < 1.0) ra = 0.0;
		if (rr < 1.0) { vec3 nr = vec3(o, sqrt(1.0 - rr)); float lat = q2.y + 0.10 * nr.z; float st = fbm(vec3(q2.x * 0.7, lat * 8.0, 4.0)); vec3 g = mix(giant_col, giant_col * giant_col * 0.8, smoothstep(0.35, 0.7, st)) * (0.03 + 1.0 * clamp(dot(nr, L) * 1.1, 0.0, 1.0)); g *= 1.0 - 0.45 * smoothstep(0.12, 0.0, abs(q2.y - 0.24)) * step(0.0, nr.z); c = mix(c, mix(g, bare * mix(mix(0.92, 0.38, body), 0.62, paint) + g * mix(mix(0.62, 1.0, body), 1.2, paint), air), smoothstep(1.0, 0.97, rr) * low * (1.0 - veil * veil_amt)); }
		c = mix(c, mix(rc, bare + rc * 0.5, air), ra * 0.85 * low * (1.0 - veil * veil_amt)); }
	if (ring > 0.5 && d.y > 0.004) { // we stand on the inside of a vast band: it climbs both horizons and closes overhead
		vec3 e = normalize(vec3(d.x * 0.94 - d.z * 0.34, d.y, d.x * 0.34 + d.z * 0.94)); float t = 2.0 * e.y / (e.y * e.y + e.z * e.z); vec2 g = vec2(t * e.x, atan(t * e.z, 1.0 - t * e.y)); float w = 0.115;
		if (abs(g.x) < w) {
			vec3 lp = vec3(g.x * 16.0, g.y * 16.0, 3.0); float land = fbm(lp * 1.1), cl = fbm(lp * 2.3 + 20.0); vec3 sf = mix(vec3(0.05, 0.16, 0.30), mix(vec3(0.20, 0.30, 0.13), vec3(0.62, 0.56, 0.42), smoothstep(0.55, 0.75, land)), smoothstep(0.46, 0.50, land)); sf = mix(sf, vec3(0.9), smoothstep(0.52, 0.72, cl) * 0.8);
			float rim = smoothstep(w * 0.90, w * 0.94, abs(g.x)); sf = mix(sf, vec3(0.50, 0.54, 0.60) * 0.9, rim); float day = 0.35 + 0.75 * smoothstep(-0.5, 0.7, cos(g.y - 1.0)); sf *= day; float a = smoothstep(0.02, 0.30, d.y) * 0.92;
			if (ring > 1.5) { // plated hull, whole sections torn out of it, the frames inside still burning
				vec2 u = vec2(g.x / w * 3.0, g.y * 26.0), f = abs(fract(u) - 0.5); float id = vn(vec3(floor(u) * 7.3, 3.0)), hole = fbm(vec3(g.y * 3.2, g.x * 9.0, 1.0)) + 0.10 * (id - 0.5); float gone = smoothstep(0.455, 0.445, hole);
				float seam = smoothstep(0.44, 0.49, max(f.x, f.y)), frame = max(smoothstep(0.42, 0.46, f.x), smoothstep(0.42, 0.46, f.y)); vec3 hull = vec3(0.085, 0.066, 0.060) * (0.65 + 0.75 * id) * (1.0 - 0.6 * seam) + vec3(1.0, 0.42, 0.10) * smoothstep(0.50, 0.455, hole) * 0.55;
				hull += vec3(1.2, 0.75, 0.35) * step(0.80, id) * smoothstep(0.10, 0.04, f.y) * step(f.x, 0.30) * 0.8; sf = mix(hull, vec3(0.10, 0.05, 0.04) + vec3(0.9, 0.26, 0.05) * smoothstep(0.36, 0.455, hole) * 0.6, gone); a *= mix(1.0, frame * smoothstep(0.30, 0.42, hole), gone); }
			c = mix(c, mix(horizon, sf, smoothstep(0.0, 0.55, d.y) * 0.75 + 0.25), a); }
	}
	if (flat_world > 0.5 && photo_on < 0.5) { vec2 dh = normalize(d.xz + 1e-4), sh = normalize(sd.xz + 1e-4); c += LIGHT0_COLOR * exp(-abs(d.y) * 7.0) * (0.10 + 0.34 * pow(max(dot(dh, sh), 0.0), 3.0)) * (1.0 - clouds * 0.4) * glare; } // low light through the haze
	if (photo_on > 0.5) c += LIGHT0_COLOR * (pow(sun, 900.0) * 3.0 + pow(sun, 40.0) * 0.10); else c += LIGHT0_COLOR * ((sun_a.w > 0.0 ? 0.0 : smoothstep(0.9993, 0.9997, sun) * 8.0 + pow(sun, 300.0) * 1.0) + pow(sun, 12.0) * 0.16 * flat_world);
	for (int i = 0; i < 2; i++) { vec4 s = i == 0 ? sun_a : sun_b; vec3 k = i == 0 ? sun_a_col : sun_b_col; if (s.w > 0.0) { float a = acos(clamp(dot(d, s.xyz), -1.0, 1.0)) / s.w; c += k * (0.55 * exp(-(max(a, 1.0) - 1.0) * 2.2) + 0.16 * exp(-(max(a, 1.0) - 1.0) * 0.45)) * step(1.0, a); c = mix(c, k * (1.75 - 0.45 * a * a), smoothstep(1.015, 0.985, a)); } }
	if (clouds > 0.01 && d.y > 0.0 && photo_on < 0.5) { vec2 u = d.xz / (d.y + 0.12); float f = fbm(vec3(u * 1.3, 2.0)), f2 = fbm(vec3(u * 1.3 + sd.xz * 0.12, 2.0)); float cv = smoothstep(0.60 - clouds * 0.35, 0.80, f) * smoothstep(0.0, 0.16, d.y); float lit = clamp(0.55 + (f - f2) * 4.0, 0.15, 1.2); c = mix(c, cloud_col * lit + LIGHT0_COLOR * pow(sun, 8.0) * 0.5, cv * min(1.0, 0.5 + clouds)); }
	if (flat_world > 0.5 && d.y < 0.0) c = mix(c, floor_col, smoothstep(0.0, -0.22, d.y)); // so the light from below is the ground's
	COLOR = c;
}
