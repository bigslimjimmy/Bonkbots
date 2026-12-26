// Robots and weapons baked by dev/forge.gd. UV = (metal + 2 * code, roughness); code: 1 first paint, 2 second paint, 3 glow, +4 worn edge, +8 stencil.
// COLOR.rgb is a square-rooted tint and COLOR.a baked occlusion. UV2 is metres across the surface, or stencil atlas coordinates.
instance uniform vec4 paint_a : source_color = vec4(0.36, 0.40, 0.31, 1.0);
instance uniform vec4 paint_b : source_color = vec4(0.16, 0.17, 0.16, 1.0);
instance uniform vec4 glow_c : source_color = vec4(1.0, 0.62, 0.2, 1.0);
instance uniform float mud = 0.0;    // dirt splashed up from the ground, for the lower legs
instance uniform float finish = 0.0; // 3 = alien enamel
uniform sampler2D stencil : hint_default_black, filter_linear_mipmap_anisotropic;
varying flat int code;
varying float low;
varying vec3 tone;
int mech_code(float x) { return int(floor((x + 0.1) * 0.5)); }
vec3 mech_tone(int k, vec3 c) {
	int pal = k & 3; vec3 t = c * c;
	return pal == 1 ? t * paint_a.rgb : (pal == 2 ? t * paint_b.rgb : (pal == 3 ? t * glow_c.rgb : t));
}
// Lit glass, code 11: hot in the middle, dark at the rim, with plasma drifting along it.
void mech_glass(vec3 tone_, vec2 u2, vec3 N, vec3 V, out vec3 col, out float r, out vec3 lit) {
	float f = clamp(dot(N, V), 0.0, 1.0), w = vnoise(vec3(u2 * vec2(70.0, 38.0) + vec2(0.0, -TIME * 0.9), TIME * 0.7)), q = vnoise(vec3(u2 * 150.0 + vec2(TIME * 0.6, TIME * 0.8), 4.0));
	lit = tone_ * (0.10 + f * f * (0.35 + 0.95 * w)) + (tone_ * 0.45 + 0.55) * pow(f, 5.0) * smoothstep(0.45, 0.95, w * 0.7 + q * 0.4) * 0.75; col = tone_ * 0.05; r = 0.08;
}
void mech(int code_, vec3 tone_, float low_, vec2 uv, float ao, vec2 u2, vec3 N, vec3 V, vec3 P, float gloss, out vec3 col, out float met, out float r, out vec3 nn, out vec3 lit) {
	int pal = code_ & 3; bool sten = code_ >= 8; bool painted = pal == 1 || pal == 2; met = uv.x - 2.0 * float(code_); r = uv.y; col = tone_; lit = vec3(0.0); nn = N;
	if (pal == 3 && sten) { mech_glass(tone_, u2, N, V, col, r, lit); met = 0.0; return; }
	if (pal == 3) { lit = tone_; col = tone_ * 0.2; met = 0.0; return; }
	if (met > 0.4 && r < 0.2 && !painted) return; // glass, chrome and solar cells stay clean
	vec2 s = sten ? u2 * vec2(0.6, 0.15) : u2; vec4 c = texture(tex_c, vec3(s / 0.42 + 0.137, 0.0)), n = texture(tex_n, vec3(s / 0.42 + 0.137, 0.0));
	vec3 q = vec3(s * 9.0, float(pal) * 5.0); float a = vnoise(q * 0.8), b = vnoise(q * 3.1 + 7.0), f = vnoise(vec3(s * 95.0, 3.0)), rough_ = f * 0.6 + b * 0.4;
	float edge = (code_ & 4) != 0 ? 1.0 : 0.0, dirt = smoothstep(0.35, 1.0, (1.0 - ao) * 1.25 + (b - 0.5) * 0.7);
	if (painted) {
		col *= mix(0.62, 0.98, c.g) * (0.86 + 0.24 * a); if (abs(finish - 3.0) < 0.5) { col = pearl(clamp(dot(N, V), 0.0, 1.0), col); r = 0.30; }
		float scratch = smoothstep(0.030, 0.0, abs(vnoise(vec3((s.x + s.y * 0.5) * 42.0, (s.y - s.x * 0.5) * 5.0, 8.0)) - 0.5)) * smoothstep(0.50, 0.75, vnoise(q * 1.3 + 21.0));
		float use = vnoise(q * 1.7 + 40.0), bare = max(edge * smoothstep(0.50, 0.66, rough_ * 0.55 + use * 0.45), smoothstep(0.66, 0.82, n.a * 0.55 + rough_ * 0.45)); float primer = max(edge * smoothstep(0.34, 0.60, rough_ * 0.4 + use * 0.6) * 0.7, max(bare, scratch * 0.8));
		if (sten) { float ink = texture(stencil, u2 * vec2(0.5, 1.0)).r * smoothstep(0.20, 0.42, rough_ + 0.12); col = mix(col, vec3(0.50, 0.37, 0.10), ink * 0.85); bare = 0.0; primer = 0.0; }
		col = mix(col, col * 0.45 + vec3(0.050, 0.046, 0.038), primer * 0.75); col = mix(col, vec3(0.22, 0.21, 0.195), bare * 0.85); met = bare * 0.85; r = mix(r + (a - 0.5) * 0.16 + (n.b - 0.5) * 0.25, 0.42, bare);
		nn = bump(N, P, s / 0.42, (n.xy * 2.0 - 1.0) * 0.45);
	} else {
		float w = edge * smoothstep(0.25, 0.60, rough_); col = col * (0.75 + 0.5 * c.g) + vec3(0.16, 0.155, 0.15) * w * met * 1.4; r = clamp(r + (rough_ - 0.5) * 0.24 - w * 0.10, 0.12, 1.0); nn = bump(N, P, s / 0.42, (n.xy * 2.0 - 1.0) * 0.35);
	}
	col = mix(col, vec3(0.085, 0.066, 0.045) * (0.7 + 0.6 * f), dirt * (painted ? 0.58 : 0.36)); r = mix(r, 0.93, dirt * 0.7); met *= 1.0 - dirt * 0.6; col *= mix(0.45, 1.0, ao);
	float m = min(mud, 1.0) * smoothstep(-0.05, -0.40, low_ - step(1.5, mud) * 0.28 + (b - 0.5) * 0.30 + (f - 0.5) * 0.06); col = mix(col, vec3(0.215, 0.150, 0.098) * (0.65 + 0.6 * b), m * 0.88); r = mix(r, 0.97, m); met *= 1.0 - m;
	r = clamp(r * gloss, 0.08, 1.0);
}
