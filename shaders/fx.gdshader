shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
instance uniform vec4 tint : source_color = vec4(1.0);
uniform int mode = 0; // 0 flat, 1 shell, 2 pad rings, 3 barrier, 4 what a swung weapon leaves in the air, 5 a thin beam over something worth walking to
void fragment() {
	float a = tint.a;
	if (mode == 1) { float e = 1.0 - abs(dot(NORMAL, VIEW)); a *= e * e * e * smoothstep(1.0, 0.80, e) * 0.62; } // a thin skin of air: brightest just inside its edge, and the edge itself is soft
	if (mode == 2) { float v = clamp(UV.y * 2.0, 0.0, 1.0); a *= (0.50 + 0.50 * smoothstep(0.45, 1.0, fract(UV.y * 5.0 + TIME * 0.9))) * v * v * 0.22 * pow(abs(dot(NORMAL, VIEW)), 1.8); } // a column of light has no edges
	if (mode == 4) a *= UV.x * UV.x * smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.92, UV.y);
	if (mode == 5) { float v = clamp(UV.y * 2.0, 0.0, 1.0); a *= v * smoothstep(1.0, 0.94, v) * pow(abs(dot(NORMAL, VIEW)), 1.6) * (0.85 + 0.15 * sin(UV.y * 30.0 + TIME * 5.0)) * 0.42; }
	if (mode == 3) {
		vec2 g = abs(fract(UV * vec2(10.0, 6.0) + vec2(0.0, TIME * 0.4)) - 0.5);
		a *= 0.25 + smoothstep(0.42, 0.5, max(g.x, g.y));
	}
	ALBEDO = tint.rgb * a * 2.0;
}
