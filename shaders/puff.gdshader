shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
// Drawn smoke: billowing gouache puffs with an inked edge. COLOR.rgb is the smoke, INSTANCE_CUSTOM.y its age.
uniform vec3 fire : source_color = vec3(1.0, 0.55, 0.15);
varying float age; varying float seed;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 x) { vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	age = INSTANCE_CUSTOM.y; seed = fract(MODEL_MATRIX[3].x * 3.7 + float(INSTANCE_ID) * 0.618); float a = seed * 6.28 + age * (seed - 0.5) * 2.0; mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	float s = length(MODEL_MATRIX[0].xyz); VERTEX.xy = r * VERTEX.xy; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float an = atan(p.y, p.x), d = length(p); float wob = an + 0.35 * sin(an * 2.0 + seed * 9.0) + 0.22 * sin(an + seed * 31.0); float lobes = 0.62 + 0.17 * abs(sin(wob * 3.5 + seed * 20.0)) + 0.09 * sin(an * 2.0 - seed * 11.0) + 0.06 * n(p * 3.0 + seed * 40.0);
	float hole = smoothstep(0.35, 1.0, age) * 0.75; float body = n(p * 2.6 + seed * 17.0 + vec2(0.0, age)) ; float a = smoothstep(lobes, lobes - 0.05, d) * smoothstep(hole - 0.12, hole, body + 0.12);
	vec2 q = p - vec2(0.20 * sin(seed * 40.0), -0.14); float curl = abs(fract(length(q) * 2.1 - atan(q.y, q.x) / 6.2832 + seed) - 0.5); float ink = smoothstep(lobes - 0.13, lobes - 0.05, d) + smoothstep(0.055, 0.02, curl) * 0.55 * smoothstep(0.62, 0.40, length(q)) * smoothstep(0.05, 0.12, length(q));
	vec3 c = COLOR.rgb * (0.72 + 0.5 * smoothstep(0.6, -0.7, p.y + p.x * 0.4)); c = mix(c, COLOR.rgb * 0.20, clamp(ink, 0.0, 1.0) * 0.8); c = mix(fire * 2.4, c, smoothstep(0.02, 0.26, age + d * 0.10));
	ALBEDO = c; ALPHA = a * COLOR.a * smoothstep(1.0, 0.75, age);
}
