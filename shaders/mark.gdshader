shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// What a hit leaves behind. INSTANCE_CUSTOM: born, lives, kind (0 pock in stone, 1 hole in metal, 2 scar in earth, 3 scorch), its own number.
uniform float now = 0.0; varying flat vec4 own;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 x) { vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { own = INSTANCE_CUSTOM; if (now - own.x >= own.y) VERTEX = vec3(0.0); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0, s = vec2(own.w * 37.0, own.w * 91.0); float r = length(p), a = atan(p.y, p.x), t = now - own.x; float n = n2(p * 3.0 + s) * 0.6 + n2(p * 8.0 + s) * 0.4, spoke = n2(vec2(a * 2.2 + s.x, s.y)), fade = smoothstep(own.y, own.y - 2.5, t); vec3 col; float k, rough = 0.95, met = 0.0; vec2 tilt = vec2(0.0); float hot = 0.0;
	if (own.z < 0.5) { // broken away down to pale stone, dark in the middle, with cracks
		float d = r + (n - 0.5) * 0.45, pit = smoothstep(0.30, 0.22, d), chip = smoothstep(0.62, 0.50, d); float crack = smoothstep(0.05, 0.0, abs(fract(a * 0.955 + spoke * 0.6) - 0.5) * r) * smoothstep(1.0, 0.4, r + n * 0.3) * (1.0 - chip);
		col = mix(vec3(0.42, 0.39, 0.35) * (0.7 + 0.6 * n), vec3(0.035), pit); k = max(chip * 0.92, crack * 0.55); k = max(k, smoothstep(0.95, 0.4, d) * 0.22); tilt = p * (chip - pit) * 1.4;
	} else if (own.z < 1.5) { // a dark hole with a bright bent rim, soot round it
		float d = r * 1.25 + (n - 0.5) * 0.12, hole = smoothstep(0.23, 0.18, d), rim = smoothstep(0.42, 0.34, d) * (1.0 - hole); col = mix(vec3(0.02), vec3(0.55, 0.53, 0.50), rim); met = rim * 0.9; rough = mix(0.9, 0.35, rim); k = max(max(hole, rim), smoothstep(1.0, 0.3, r + (spoke - 0.5) * 0.7) * 0.45); tilt = -p * rim * 2.2; hot = rim * exp(-t * 3.5) * 2.0;
	} else if (own.z < 2.5) { float d = r + (n - 0.5) * 0.7; col = vec3(0.06, 0.045, 0.032) * (0.6 + n); k = smoothstep(0.85, 0.25, d) * 0.75; tilt = p * smoothstep(0.7, 0.3, d); }
	else { float d = r + (n - 0.5) * 0.45 + (spoke - 0.5) * 0.45 * smoothstep(0.2, 0.9, r); col = vec3(0.014, 0.012, 0.011); k = smoothstep(0.98, 0.25, d) * 0.88; hot = smoothstep(0.55, 0.1, d + (n2(p * 14.0 + s) - 0.5) * 0.5) * exp(-t * 1.1) * 1.4; }
	vec3 T = normalize(dFdx(VERTEX)), B = normalize(cross(NORMAL, T)); NORMAL = normalize(NORMAL + (T * tilt.x + B * tilt.y) * 0.5);
	ALBEDO = col; METALLIC = met; ROUGHNESS = rough; EMISSION = vec3(1.0, 0.25, 0.04) * hot; ALPHA = k * fade;
}
