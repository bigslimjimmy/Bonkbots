shader_type spatial;
render_mode depth_draw_never;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() { vec4 t = texture(tex, UV); ALBEDO = t.rgb * COLOR.rgb; ALPHA = t.a * 0.86 * (1.0 - smoothstep(45.0, 70.0, -VERTEX.z)); ROUGHNESS = 0.7; }
