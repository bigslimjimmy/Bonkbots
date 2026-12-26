shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
instance uniform vec4 tint : source_color = vec4(1.0);
uniform int mode = 0; // 0 flat, 1 shell, 2 pad rings, 3 barrier
void fragment() {
	float a = tint.a;
	if (mode == 1) { float e = 1.0 - abs(dot(NORMAL, VIEW)); a *= e * e * e * smoothstep(1.0, 0.80, e) * 0.62; } // a thin skin of air: brightest just inside its edge, and the edge itself is soft
	if (mode == 2) a *= (0.35 + 0.65 * smoothstep(0.55, 1.0, fract(UV.y * 3.0 + TIME * 1.4))) * UV.y * UV.y * 0.80 * pow(abs(dot(NORMAL, VIEW)), 1.6); // a column of light has no edges
	if (mode == 3) {
		vec2 g = abs(fract(UV * vec2(10.0, 6.0) + vec2(0.0, TIME * 0.4)) - 0.5);
		a *= 0.25 + smoothstep(0.42, 0.5, max(g.x, g.y));
	}
	ALBEDO = tint.rgb * a * 2.0;
}
