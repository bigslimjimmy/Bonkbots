shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The window of a reflex sight. The mark is focused at infinity: it stays on the target while the gun sways around it.
uniform vec4 ink : source_color = vec4(1.0, 0.52, 0.12, 1.0);
uniform vec4 coat : source_color = vec4(0.25, 0.85, 0.55, 1.0);
uniform float square = 0.0;   // 1 for the open square sights
uniform float size = 0.022;   // angular radius of the ring
varying vec3 pos; varying vec3 ahead; varying vec3 right; varying vec3 top;
void vertex() {
	pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; ahead = -normalize(MODELVIEW_MATRIX[2].xyz); right = normalize(MODELVIEW_MATRIX[0].xyz); top = normalize(MODELVIEW_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * vec4(pos, 1.0); POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
float line(float d, float w) { float a = fwidth(d); return 1.0 - smoothstep(w - a * 0.5, w + a, abs(d)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float inside = square > 0.5 ? 1.0 : 1.0 - smoothstep(0.96, 1.0, r); if (inside <= 0.0) { discard; }
	vec3 d = normalize(pos); vec2 q = vec2(dot(d, right), dot(d, top)) / max(dot(d, ahead), 0.001) / size; float l = length(q), w = 0.035;
	float m = line(l - 1.0, w * 1.5) * 0.95 + (1.0 - smoothstep(0.10, 0.17, l)); vec2 a = abs(q);
	m += line(min(a.x, a.y), w) * step(1.0, max(a.x, a.y)) * step(max(a.x, a.y), 3.2); m += line(max(a.x, a.y) - 3.2, w) * step(min(a.x, a.y), 0.34);
	m += line(l - 0.45, w) * 0.6 * step(0.25, abs(q.x * q.y) / max(l * l, 0.001)); m = clamp(m, 0.0, 1.0);
	float rim = square > 0.5 ? 0.0 : smoothstep(0.72, 1.0, r); float glare = smoothstep(0.35, 0.0, abs(p.x * 0.6 + p.y - 0.75)) * 0.10;
	ALBEDO = mix(coat.rgb * (0.35 + 0.5 * rim) + glare, ink.rgb * 1.8, m); ALPHA = clamp(max(m, 0.07 + rim * 0.38 + glare * 0.6), 0.0, 1.0);
}
