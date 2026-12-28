shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The plasma flash of a breached core: blue-white in the middle, orange at the edge, with a few long rays.
instance uniform float age : hint_range(0, 1) = 0.0;
void vertex() { float s = 0.55 + 1.15 * sqrt(age); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p), a = atan(p.y, p.x); float ray = pow(0.5 + 0.5 * sin(a * 7.0 + 1.3), 5.0) * 0.6 + pow(0.5 + 0.5 * sin(a * 11.0 - 0.7), 9.0) * 0.8;
	float fade = pow(1.0 - age, 1.4) * 0.6; float core = exp(-d * mix(6.0, 11.0, age)); float halo = exp(-d * 3.6) * (0.5 + ray) * smoothstep(1.0, 0.55, d);
	ALBEDO = (vec3(0.50, 0.78, 1.0) * core * 3.6 + mix(vec3(0.22, 0.50, 1.0), vec3(1.0, 0.30, 0.05), smoothstep(0.10, 0.42, d + age * 0.30)) * halo * 2.2) * fade;
}
