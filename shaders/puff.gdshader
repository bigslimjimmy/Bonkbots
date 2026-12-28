shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled; // the engine would lay its haze over the empty corners too
// Smoke, dust and fireballs, all in one draw. Every puff is one instance that is written once, when it is made; where it has got to since then
// is worked out here. Instance: x axis its speed, y axis (size at first, size at last, drag), z axis its pull, origin where it began.
// INSTANCE_CUSTOM: born, lives, kind (0 smoke, 1 dust fan standing on the ground, 2 fireball, 3 smoke lit from inside), its own number.
// The pictures come from dev/burst.gd: light from above, from the left, from the right, and cover; the fireball has its glow in green.
uniform sampler2D smoke_t : filter_linear_mipmap, repeat_disable; uniform sampler2D blast_t : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float now = 0.0; uniform vec3 sun_dir = vec3(0.4, 0.7, 0.5); uniform vec3 sun_col = vec3(1.6); uniform vec3 amb = vec3(0.5); uniform vec4 haze = vec4(0.0); // colour and density
varying flat vec4 own; varying flat float age; varying flat vec3 L; varying flat float size; varying vec4 tint;
void vertex() {
	own = INSTANCE_CUSTOM; float t = now - own.x; age = t / max(own.y, 0.001); tint = COLOR; size = 0.0; L = vec3(0.0, 1.0, 0.0);
	if (age < 0.0 || age >= 1.0) VERTEX = vec3(0.0);
	else {
		vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz; float dr = max(s.z, 0.01); vec3 p = MODEL_MATRIX[3].xyz + v * (1.0 - exp(-dr * t)) / dr + MODEL_MATRIX[2].xyz * t * t * 0.5;
		size = mix(s.x, s.y, own.z > 1.5 && own.z < 2.5 ? 1.0 : 1.0 - pow(1.0 - age, 3.0)); vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec2 up;
		if (own.z > 0.5 && own.z < 1.5) { vec3 u = (VIEW_MATRIX * vec4(v, 0.0)).xyz; up = normalize(u.xy + vec2(0.0, 1e-4)); up = normalize(mix(vec2(0.0, 1.0), up, smoothstep(0.1, 0.5, length(u.xy) / max(length(u), 1e-4)))); c.xy += up * size * 0.40; }
		else { float a = own.w * 6.2832 * (own.z > 1.5 && own.z < 2.5 ? 0.12 : 1.0) + (fract(own.w * 7.3) - 0.5) * 1.1 * age; up = vec2(sin(a), cos(a)); }
		vec2 rt = vec2(up.y, -up.x); c.xy += (rt * VERTEX.x * (fract(own.w * 13.7) > 0.5 ? 1.0 : -1.0) + up * VERTEX.y) * size; c -= normalize(c) * min(size * 0.22, max(length(c) - 0.3, 0.0) * 0.5);
		vec3 l = (VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz; L = vec3(dot(l.xy, rt) * (fract(own.w * 13.7) > 0.5 ? 1.0 : -1.0), dot(l.xy, up), l.z); VERTEX = c;
	}
}
vec4 cell(sampler2D s, float i, float n, vec2 uv) { return texture(s, (vec2(mod(i, n), floor(i / n)) + 0.004 + uv * 0.992) / n); }
void fragment() {
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0); float gap = VERTEX.z - q.z / q.w; float soft = smoothstep(0.0, max(size * 0.30, 0.04), gap) * smoothstep(0.25, 0.9, -VERTEX.z);
	vec3 glow = vec3(0.0); float a; vec4 t;
	if (own.z > 1.5 && own.z < 2.5) {
		float f = pow(age, 0.8) * 35.0; t = mix(cell(blast_t, floor(f), 6.0, UV), cell(blast_t, min(floor(f) + 1.0, 35.0), 6.0, UV), fract(f)); a = t.a * smoothstep(1.0, 0.55, age);
		float g = t.g; glow = (vec3(1.0, 0.17, 0.018) * g * 1.7 + vec3(1.0, 0.44, 0.08) * g * g * 2.4 + vec3(1.0, 0.74, 0.40) * g * g * g * g * 2.6) * mix(1.35, 0.8, age); t.g = t.r;
	} else {
		t = cell(smoke_t, own.z > 0.5 && own.z < 1.5 ? 12.0 + floor(own.w * 3.99) : floor(own.w * 11.99), 4.0, UV); a = t.a * smoothstep(age * 0.75 - 0.45, age * 0.75 + 0.45, t.a) * smoothstep(0.0, 0.07, age) * pow(1.0 - age, 1.3); if (own.z > 0.5 && own.z < 1.5) a *= smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x); // no hem where it leaves the ground
		if (own.z > 2.5) { float hot = smoothstep(0.45, 0.0, age); glow = vec3(1.0, 0.33, 0.06) * hot * hot * (1.2 - t.r) * t.a * 2.2; }
	}
	float lit = t.r * max(L.y, 0.0) + t.g * max(-L.x, 0.0) + t.b * max(L.x, 0.0) + abs(L.z) * mix(0.25, 0.65, t.r) * (L.z > 0.0 ? 1.0 : 0.7) + (1.0 - a) * max(-L.z, 0.0) * 0.5;
	a *= tint.a * soft; ALBEDO = tint.rgb * (amb * (0.45 + 0.55 * t.r) + sun_col * lit) * a + glow * soft * min(tint.a * 1.2, 1.0); ALBEDO = mix(ALBEDO, haze.rgb * a, 1.0 - exp(-length(VERTEX) * haze.a)); ALPHA = a;
}
