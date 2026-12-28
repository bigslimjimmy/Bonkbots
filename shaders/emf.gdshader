shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, shadows_disabled, fog_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6); // what the scanner draws over them: an amber outline, not a ghost
	float band = 0.80 + 0.20 * sin(FRAGCOORD.y * 0.9 - TIME * 10.0);
	ALBEDO = vec3(1.0, 0.44, 0.10) * (0.05 + rim * 1.25) * band;
}
