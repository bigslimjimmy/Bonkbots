shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// A finished photograph far behind a stage. The camera's film curve (ACES, white 6) is undone here, because it will be laid over everything again.
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable; uniform float soft = 0.0; uniform float gain = 1.0;
void fragment() {
	const float A = 0.0245786, B = 0.000090537, C = 0.983729, D = 0.432951, F = 0.238081, W = 6.0 * 1.8;
	mat3 m1 = mat3(vec3(0.59719, 0.07600, 0.02840), vec3(0.35458, 0.90834, 0.13383), vec3(0.04823, 0.01566, 0.83777)) * 1.8, m2 = mat3(vec3(1.60475, -0.10208, -0.00327), vec3(-0.53108, 1.10813, -0.07276), vec3(-0.07367, -0.00605, 1.07602));
	vec3 y = clamp(texture(photo, UV, soft).rgb * gain, 0.0, 0.94) * ((W * (W + A) - B) / (W * (C * W + D) + F)); y = clamp(inverse(m2) * y, 0.0, 0.985);
	vec3 a = y * C - 1.0, b = y * D - A, c = y * F + B; ALBEDO = max(inverse(m1) * ((-b - sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a)), 0.0);
}
