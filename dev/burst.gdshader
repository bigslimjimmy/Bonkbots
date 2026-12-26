shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Dev only: marches through a cloud and writes down how it looks. See dev/burst.gd.
// what 0: fireball turning to smoke over its life. r light from above, g glow, b light from the right, a cover.
// what 1: a loose puff of smoke.                   r light from above, g light from the left, b light from the right, a cover.
// what 2: dust thrown up from the ground, the same channels as 1.
// what 3: muzzle flame, from the side and from the front. g glow, a cover
uniform int what = 0; uniform float age = 0.0; uniform float seed = 0.0;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
float fbm(vec3 p, int o) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < o; i++) { s += a * vn(p); n += a; a *= 0.5; p = p * 2.03 + vec3(1.7, 9.2, 3.1); } return s / n; }
float billow(vec3 p, int o) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < o; i++) { s += a * abs(vn(p) * 2.0 - 1.0); n += a; a *= 0.52; p = p * 2.07 + vec3(5.3, 1.9, 7.7); } return s / n; }
// how thick it is at a point, and how far inside
float thick(vec3 p, int o, out float deep) {
	vec3 s = vec3(seed * 13.7, seed * 5.1, seed * 9.3);
	if (what == 0) {
		float R = 0.20 + 0.50 * (1.0 - exp(-5.5 * age)) + 0.09 * age; vec3 q = p; q.y -= 0.10 * age; q /= R; float l = length(q * vec3(1.0, 1.05, 1.0)); vec3 dir = q / max(l, 0.05);
		vec3 w = vec3(vn(q * 1.6 + s), vn(q * 1.6 + s + 19.0), vn(q * 1.6 + s + 43.0)) - 0.5; float lump = fbm(dir * 1.9 + s, 2) - 0.5; float b = billow(q * 1.55 + w * 0.7 + s - vec3(0.0, age * 0.8, 0.0) - dir * age * 0.35, o);
		deep = 1.0 - l + lump * 0.75 + (b - 0.42) * 0.85 * (0.55 + 0.6 * l); float hole = smoothstep(0.30, 1.0, age) * 0.62;
		return smoothstep(0.0, 0.10, deep) * mix(1.0, smoothstep(hole - 0.18, hole + 0.12, fbm(q * 2.1 + w + s + 3.0, max(o - 1, 2)) + 0.10 * (1.0 - l)), smoothstep(0.25, 0.6, age)) * mix(15.0, 5.0, sqrt(age));
	}
	if (what == 1) {
		vec3 q = p / 0.74; float l = length(q * vec3(1.0, 1.12, 1.0)); vec3 w = vec3(vn(q * 1.9 + s), vn(q * 1.9 + s + 19.0), vn(q * 1.9 + s + 43.0)) - 0.5;
		deep = 1.0 - l + (fbm(q * 1.5 + s, 2) - 0.5) * 0.9 + (billow(q * 1.9 + w * 0.9 + s, o) - 0.42) * 0.75; return pow(smoothstep(0.0, 0.95, deep), 1.3) * 4.2;
	}
	vec3 q = p; q.y += 0.62; float l = length(q * vec3(1.05, 0.72, 1.05)); vec3 dir = q / max(l, 0.05); vec3 w = vec3(vn(q * 2.4 + s), vn(q * 2.4 + s + 19.0), vn(q * 2.4 + s + 43.0)) - 0.5; // a fan with fingers
	float finger = fbm(dir * vec3(4.2, 2.0, 4.2) + s, 2) - 0.5; deep = 0.95 - l + finger * 1.15 * smoothstep(0.1, 0.8, l) + (billow(q * 2.6 + w * 0.8 + s, o) - 0.42) * 0.7; return smoothstep(0.0, 0.45, deep) * step(-0.02, q.y) * smoothstep(-0.02, 0.10, q.y) * 5.2;
}
float shade(vec3 p, vec3 L) { float s = 0.0, d; for (int i = 1; i <= 6; i++) s += thick(p + L * float(i) * 0.075, 3, d) * 0.075; return exp(-s * 1.05); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; p.y = -p.y;
	if (what == 3) { // seed 0 to 3: from the side, muzzle at the left. 4 to 7: looking into it
		float glow = 0.0; vec3 s = vec3(seed * 7.3);
		if (seed < 3.5) { float x = (p.x + 0.94) / 1.8; float n = fbm(vec3(x * 5.0 - seed, p.y * 6.0, seed * 3.0), 4), wide = 0.055 + 0.34 * sqrt(clamp(x, 0.0, 1.0)) * exp(-x * 2.1) * 2.0; float edge = abs(p.y + (n - 0.5) * 0.22 * x) / wide; float len = 1.0 - smoothstep(0.25, 1.0, x + (n - 0.5) * 0.7);
			glow = pow(clamp(1.0 - edge, 0.0, 1.0), 1.3) * len * step(0.0, x) * (0.35 + 1.3 * n) * 1.5; glow += exp(-pow(length(vec2((x - 0.10) * 6.5, p.y * 5.0)), 2.0)) * 1.2;
			float ball = exp(-pow(length(vec2((x - 0.42) * 7.0, p.y * 7.5)), 2.0)) * (0.5 + n) * 0.8; glow += ball; }
		else { float r = length(p), a = atan(p.y, p.x), k = 5.0 + mod(seed, 2.0); float ray = pow(0.5 + 0.5 * cos(a * k + seed * 2.1), 7.0) * (0.55 + 0.7 * vn(vec3(floor(fract(a * k / 6.2832 + 0.5) * 1.0) + floor(a * k / 6.2832 + 0.5) * 3.7, seed, 2.0))); float n = fbm(vec3(p * 5.0, seed * 3.0), 4);
			glow = exp(-r * r * 13.0) * 1.7 + pow(clamp(1.0 - r / (0.30 + 0.62 * ray + (n - 0.5) * 0.35), 0.0, 1.0), 1.25) * (0.7 + n); }
		COLOR = vec4(0.0, clamp(glow * 0.5, 0.0, 1.0), 0.0, 1.0);
	} else {
		float T = 1.0, up = 0.0, side = 0.0, other = 0.0, glow = 0.0, dz = 2.0 / 56.0; float jit = h3(vec3(FRAGCOORD.xy, seed)) * dz;
		for (int i = 0; i < 56; i++) {
			vec3 q = vec3(p, 1.0 - jit - float(i) * dz); if (dot(q, q) > 1.02) continue; float deep; float d = thick(q, 5, deep); if (d < 0.01) continue;
			float a = 1.0 - exp(-d * dz * 2.2); float w = T * a;
			up += w * shade(q, normalize(vec3(0.0, 1.0, 0.35))); side += w * shade(q, normalize(vec3(1.0, 0.25, 0.35))); if (what > 0) other += w * shade(q, normalize(vec3(-1.0, 0.25, 0.35)));
			if (what == 0) { // it burns where air has not reached yet, and in the cracks last
				float n = fbm(q * 4.2 + seed * 3.0 - vec3(0.0, age * 2.0, 0.0), 4); float hot = clamp(1.25 - age * 2.55 + (deep - 0.30) * 0.9 + (n - 0.5) * 1.7, 0.0, 1.0); glow += w * hot * hot; }
			T *= 1.0 - a; if (T < 0.01) break;
		}
		float A = 1.0 - T, k = max(A, 0.001); float rim = smoothstep(1.0, 0.86, max(abs(p.x), abs(p.y)));
		COLOR = what == 0 ? vec4(up / k, glow, side / k, A * rim) : vec4(up / k, other / k, side / k, A * rim); if (what == 0) COLOR.g *= rim;
	}
}
