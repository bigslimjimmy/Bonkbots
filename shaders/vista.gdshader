shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
#include "far.gdshaderinc"
#include "polar.gdshaderinc"
uniform sampler2D heights : filter_linear, repeat_enable, hint_default_black; uniform float relief = 0.0;
// The land beyond the fence, out to the horizon: rock where it is steep, something looser where it lies flat; a sea; or ground that is still melting.
uniform float lay_flat = 17.0; uniform float lay_steep = 4.0; uniform vec3 flat_col : source_color = vec3(0.6, 0.5, 0.4); uniform vec3 steep_col : source_color = vec3(0.5, 0.45, 0.4);
uniform vec3 green : source_color = vec3(0.2, 0.28, 0.12); uniform float green_on = 0.0; uniform float green_top = 1e6;   // what grows, and how high up
uniform vec3 snow : source_color = vec3(0.86, 0.90, 0.96); uniform float snow_y = 1e6;                                     // where it starts
uniform float strata = 0.0; uniform float drift = 0.0;     // bands in the rock; ripples in the sand
uniform float steep_at = 0.72;
uniform float sea = 0.0; uniform float swell = 6.0; uniform vec3 deep : source_color = vec3(0.01, 0.05, 0.07); uniform vec3 foam : source_color = vec3(0.8, 0.86, 0.88); uniform float still = 0.0;
uniform float melt = 0.0; uniform vec3 hot : source_color = vec3(1.0, 0.45, 0.08); uniform vec3 glow : source_color = vec3(1.0, 0.12, 0.01); uniform float melt_y = 0.0; uniform float gain = 3.0;
varying vec3 wp;
vec3 wave(vec2 p, float t) { // height and slope of a heavy swell: five trains of waves, none of them quite the same way
	vec3 o = vec3(0.0); float a = 1.0, k = 0.026; vec2 d = vec2(0.94, 0.34); p += 9.0 * vec2(sin(p.y * 0.013), cos(p.x * 0.011));
	for (int i = 0; i < 6; i++) { float f = dot(p, d) * k + t * sqrt(k * 9.8) * 0.8, s = sin(f), c = cos(f), e = exp(s - 1.0); o += a * vec3(e, d * e * c * k); a *= 0.56; k *= 1.83; d = mat2(vec2(0.62, 0.78), vec2(-0.78, 0.62)) * d; }
	return o; }
vec3 spot(vec2 uv) { uv.y = clamp(uv.y, 0.001, 0.999); vec2 p = p_place(uv); return vec3(p.x, relief > 0.5 ? textureLod(heights, uv, 0.0).r : 0.0, p.y); }
void vertex() { VERTEX = spot(UV); NORMAL = vec3(0.0, 1.0, 0.0); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (sea > 0.5 && still < 0.5) { VERTEX.y += (wave(wp.xz, TIME).x - 0.7) * swell * smoothstep(5200.0, 1200.0, length(wp.xz)); wp.y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; } }
vec4 tri(vec3 p, vec3 w, float layer, float tile, vec3 dx, vec3 dy, out vec3 dn) { // a photographed surface wrapped from three sides
	p /= tile; dx /= tile; dy /= tile; vec4 c = vec4(0.0), q; dn = vec3(0.0);
	if (w.x > 0.02) { vec3 u = vec3(p.z, -p.y, layer); c += textureGrad(tex_c, u, vec2(dx.z, -dx.y), vec2(dy.z, -dy.y)) * w.x; q = textureGrad(tex_n, u, vec2(dx.z, -dx.y), vec2(dy.z, -dy.y)); q.xy = q.xy * 2.0 - 1.0; dn += vec3(0.0, -q.y, q.x) * w.x; }
	if (w.y > 0.02) { vec3 u = vec3(p.x, p.z, layer); c += textureGrad(tex_c, u, dx.xz, dy.xz) * w.y; q = textureGrad(tex_n, u, dx.xz, dy.xz); q.xy = q.xy * 2.0 - 1.0; dn += vec3(q.x, 0.0, q.y) * w.y; }
	if (w.z > 0.02) { vec3 u = vec3(p.x, -p.y, layer); c += textureGrad(tex_c, u, vec2(dx.x, -dx.y), vec2(dy.x, -dy.y)) * w.z; q = textureGrad(tex_n, u, vec2(dx.x, -dx.y), vec2(dy.x, -dy.y)); q.xy = q.xy * 2.0 - 1.0; dn += vec3(q.x, -q.y, 0.0) * w.z; }
	return c; }
void fragment() {
	vec3 n = vec3(0.0, 1.0, 0.0), gn, eye = CAMERA_POSITION_WORLD; float d = length(wp - eye); vec3 o;
	if (relief > 0.5) { vec2 e = 1.0 / vec2(textureSize(heights, 0)); vec3 a = spot(UV + vec2(e.x, 0.0)) - spot(UV - vec2(e.x, 0.0)), b = spot(UV + vec2(0.0, e.y)) - spot(UV - vec2(0.0, e.y)); n = normalize(cross(a, b)); n *= n.y < 0.0 ? -1.0 : 1.0; } gn = n;
	if (sea > 0.5) {
		vec3 v = normalize(wp - eye), w = still > 0.5 ? vec3(0.0) : wave(wp.xz, TIME) * vec3(1.0, swell, swell); float near = smoothstep(900.0, 60.0, d), r1 = tnoise(vec3(wp.xz * 0.16, TIME * 0.35)), r2 = tnoise(vec3(wp.xz * 0.62 + 9.0, TIME * 0.8));
		float rip = still > 0.5 ? 0.05 : 0.45; n = normalize(vec3(-w.y * mix(0.35, 1.0, near), 1.0, -w.z * mix(0.35, 1.0, near)) + vec3(r1 - 0.5, 0.0, r2 - 0.5) * rip * (0.35 + 0.65 * near)); vec3 r = reflect(v, n); r.y = abs(r.y) + 0.02;
		float fr = 0.03 + 0.97 * pow(1.0 - max(dot(-v, n), 0.0), 5.0); fr = mix(fr, min(fr, 0.62), smoothstep(200.0, 3000.0, d)); vec3 sk = mix(air_col, sky_top * 0.75, smoothstep(0.02, 0.6, r.y)); float lit = in_sun(wp, vec3(0.0, 1.0, 0.0));
		o = mix(deep * (0.5 + sky_low + sun_col * 0.25 * lit) + deep * sun_col * lit * 1.6 * smoothstep(0.65, 1.25, w.x), sk, fr) + sun_col * lit * (pow(max(dot(r, sun_dir), 0.0), 260.0) * 5.0 + pow(max(dot(r, sun_dir), 0.0), 24.0) * 0.16);
		float crest = still > 0.5 ? 0.0 : smoothstep(0.92, 1.45, w.x + 0.55 * (tnoise(vec3(wp.xz * 0.055, TIME * 0.12)) - 0.4)), lace = smoothstep(0.40, 0.72, tnoise(vec3(wp.xz * 0.30, TIME * 0.2)) * 0.6 + tnoise(vec3(wp.xz * 1.1, TIME * 0.3)) * 0.4);
		o = mix(o, foam * (sky_top + sky_low * 0.3 + sun_col * lit * 0.55), clamp(crest * (0.35 + 0.8 * lace) + 0.25 * lace * smoothstep(0.75, 1.1, w.x), 0.0, 1.0) * 0.85); }
	else {
		vec3 w = max(pow(abs(n), vec3(5.0)) - 0.02, 0.0), dx = dFdx(wp), dy = dFdy(wp), b1, b2, b3; w /= w.x + w.y + w.z; float w0 = tnoise(wp * 0.0043 + 3.0), w1 = tnoise(wp * 0.021 + 7.0), w2 = tnoise(wp * 0.10), w3 = tnoise(wp * 0.43 + 5.0);
		float st = smoothstep(steep_at + 0.10, steep_at - 0.10, n.y + (w2 - 0.5) * 0.22 + (w3 - 0.5) * 0.10); vec4 a = tri(wp, w, lay_flat, 9.0, dx, dy, b1), s = tri(wp, w, lay_steep, 26.0, dx, dy, b2), s2 = tri(wp + 5.0, w, lay_steep, 7.0, dx, dy, b3); float la = dot(a.rgb, vec3(0.34)), ls = dot(s.rgb, vec3(0.34)) * 0.6 + dot(s2.rgb, vec3(0.34)) * 0.4;
		vec3 low = flat_col * clamp(0.60 + 1.5 * la, 0.0, 1.25) * (0.80 + 0.24 * w1 + 0.18 * w0), high = steep_col * clamp(0.28 + 2.4 * ls, 0.0, 1.4) * (0.70 + 0.35 * w1 + 0.25 * w2);
		if (strata > 0.0) { float y = wp.y + 16.0 * (w0 - 0.5) + 5.0 * (w1 - 0.5), e = tnoise(vec3(y * 0.085, 1.0, 1.0)) * 0.6 + tnoise(vec3(y * 0.31, 7.0, 1.0)) * 0.4; high *= mix(vec3(1.0), mix(vec3(0.56, 0.48, 0.47), vec3(1.30, 1.20, 1.08), smoothstep(0.30, 0.70, e)), strata); }
		if (drift > 0.0) { float u = dot(wp.xz, vec2(0.80, 0.60)) + 7.0 * w1 + 1.6 * w2, fade = smoothstep(160.0, 20.0, d); n = normalize(n + vec3(0.80, 0.0, 0.60) * cos(u * 5.5) * 0.16 * fade * drift * (1.0 - st)); low *= 1.0 + 0.06 * sin(u * 5.5) * fade; }
		vec3 c = mix(low, high, st); n = normalize(n + (b1 * (1.0 - st) * 0.5 + (b2 * 0.6 + b3 * 0.5) * st) + st * (vec3(w2, w3, tnoise(wp * 0.10 + 31.0)) - 0.5) * 0.5);
		if (green_on > 0.0) { float blade = 1.0; if (d < 260.0) { float far_ = smoothstep(260.0, 60.0, d), t1 = dot(textureGrad(tex_c, vec3(wp.xz / 2.6, lay_flat), dx.xz / 2.6, dy.xz / 2.6).rgb, vec3(0.34)), t2 = tnoise(wp * 1.7), t3 = tnoise(wp * vec3(5.1, 1.0, 5.1)); blade = mix(1.0, clamp(0.25 + 1.5 * t1 + 0.55 * t2 + 0.5 * t3, 0.0, 1.7), far_); }
			float g = green_on * smoothstep(0.50, 0.68, gn.y + (w2 - 0.5) * 0.45 + (w1 - 0.5) * 0.25) * smoothstep(green_top, green_top * 0.6, wp.y + 90.0 * (w1 - 0.5)) * smoothstep(0.20, 0.50, w1 + 0.35 * w3); c = mix(c, green * mix(vec3(1.0), vec3(1.22, 1.0, 0.80), smoothstep(0.35, 0.65, w1)) * blade * (0.45 + 1.1 * w3) * (0.65 + 0.7 * w2), g); n = normalize(mix(n, gn + (vec3(w3, 0.5, tnoise(wp * 0.43 + 77.0)) - 0.5) * 0.9, g)); }
		if (snow_y < 1e5) { float g = smoothstep(0.46, 0.66, gn.y + (w2 - 0.5) * 0.42 + (w3 - 0.5) * 0.16) * smoothstep(snow_y * 0.7, snow_y * 1.15 + 20.0, wp.y + 130.0 * (w1 - 0.5)); c = mix(c, snow * (0.92 + 0.10 * w3), g); n = normalize(mix(n, gn + (vec3(w3, 0.5, w2) - 0.5) * 0.18, g)); }
		vec3 fire = vec3(0.0);
		if (melt > 0.5) { // crust over melt: cracks, and rivers where the ground lies low
			vec3 q = vec3(wp.x, 0.0, wp.z); float e1 = abs(tnoise(q * 0.017 + vec3(w1 * 0.7, 0.0, w2 * 0.35)) - 0.5), e2 = abs(tnoise(q * 0.063 + vec3(w2 * 0.8, 3.0, 0.0)) - 0.5), lowd = smoothstep(melt_y + 7.0, melt_y - 1.0, wp.y + 5.0 * (w1 - 0.5)); float crack = smoothstep(0.050, 0.008, e1) * 0.9 + smoothstep(0.045, 0.004, e2) * 0.55 * smoothstep(0.35, 0.6, w0 + 0.2 * lowd); crack *= smoothstep(melt_y + 34.0, melt_y + 9.0, wp.y); float pool = smoothstep(0.35, 0.85, lowd);
			float skin = smoothstep(0.40, 0.62, tnoise(q * 0.09 + vec3(TIME * 0.02, 0.0, TIME * 0.05)) * 0.6 + w3 * 0.4), h = clamp(max(crack * smoothstep(0.2, 0.7, gn.y), pool * (1.0 - 0.80 * skin)), 0.0, 1.0); fire = mix(glow * 0.6, hot, h * h) * h * gain; c = mix(c, vec3(0.018), pool * 0.8); c *= 1.0 - 0.6 * h; fire += c * glow * 1.1 * smoothstep(0.16, 0.0, e1) * gain * 0.4; }
		float see = clamp(0.62 + 0.38 * a.a, 0.0, 1.0); o = lit_by(c, n, wp, gn, see) + fire; }
	ALBEDO = through_air(o, wp, eye, FRAGCOORD.xy);
}
