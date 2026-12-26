shader_type spatial;
// Thick, dirty safety glass: bends what is behind it, reflects at the edges, smeared and scratched.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D dirt : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.72, 0.86, 0.84);
uniform float bend : hint_range(0.0, 0.1) = 0.018;
uniform float smear : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	float grime = texture(dirt, UV * 1.7).r;
	float streak = texture(dirt, UV * vec2(9.0, 0.6)).r;
	float dirty = smear * smoothstep(0.45, 0.9, grime * 0.6 + streak * 0.5);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec2 uv = SCREEN_UV + NORMAL.xy * bend + (vec2(grime, streak) - 0.5) * 0.004;
	vec3 behind = textureLod(screen_tex, uv, 0.4 + dirty * 3.0).rgb;
	ALBEDO = vec3(0.10, 0.10, 0.09) * dirty;
	EMISSION = behind * tint * (1.0 - dirty * 0.7) * (1.0 - edge * 0.8);
	ROUGHNESS = mix(0.04, 0.55, dirty);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
