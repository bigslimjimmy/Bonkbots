shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, shadows_disabled, fog_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float band = 0.55 + 0.45 * sin(FRAGCOORD.y * 0.7 - TIME * 14.0);
	ALBEDO = mix(vec3(0.1, 0.55, 1.0), vec3(0.75, 1.0, 1.0), rim) * (0.9 + rim * 2.6) * band;
}
