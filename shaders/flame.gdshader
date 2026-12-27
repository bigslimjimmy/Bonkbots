shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
// The flash at the end of a barrel, pictures from dev/burst.gd. UV2.x 0: the flame along the barrel, turned to face you. 1: the star seen from the front.
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
instance uniform vec4 shot = vec4(0.0); // which picture, how old (0 to 1), how long, how wide
instance uniform vec3 hue : source_color = vec3(1.0, 0.55, 0.22);
varying flat float star; varying float look_;
void vertex() {
	star = UV2.x; vec3 o = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, d = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz), e = normalize(o); look_ = abs(dot(d, e)); float grow = 0.75 + 0.45 * shot.y;
	if (star < 0.5) { vec3 n = normalize(cross(d, e) + vec3(1e-4)); VERTEX = o + d * (VERTEX.y + 0.5) * shot.z * grow + n * VERTEX.x * shot.w; }
	else { float a = shot.x * 2.4; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; VERTEX = o + d * shot.z * 0.10 + vec3(q, 0.0) * shot.w * 1.25 * grow; }
}
void fragment() {
	float v = floor(shot.x); vec2 uv = star < 0.5 ? vec2(UV.y, UV.x) : UV; float g = texture(tex, (vec2(mod(v, 4.0), star) + 0.01 + uv * 0.98) / vec2(4.0, 2.0)).g; g *= star < 0.5 ? 1.0 - 0.75 * look_ * look_ : 0.35 + 0.65 * look_; g *= 1.0 - shot.y * 0.8;
	ALBEDO = hue * g * 2.4 + mix(hue, vec3(1.0), hue.b > 0.9 ? 0.26 : 0.45) * g * g * 5.0;
}
