shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, ambient_light_disabled;
// Rain in a box round the eye. Every drop keeps its place in the world and wraps round as the eye moves; `cover` knows how high the topmost
// floor of each cell is, so it never rains indoors or under a bridge. VERTEX = where the drop starts, UV = corner, UV2 = chance.
uniform sampler2D cover : filter_nearest, repeat_disable; uniform vec2 cells = vec2(18.0, 22.0); uniform vec3 fall = vec3(1.1, -17.0, 0.5); uniform vec3 tint : source_color = vec3(0.55, 0.65, 0.9); uniform float amount = 0.3;
varying float a_;
void vertex() {
	vec3 box = vec3(26.0, 18.0, 26.0), cam = CAMERA_POSITION_WORLD; vec3 p = mod(VERTEX + fall * (0.85 + 0.3 * UV2.x) * TIME - cam, box) - box * 0.5; vec3 w = p + cam; vec3 dir = normalize(fall);
	float top = textureLod(cover, w.xz / (cells * 4.0) + 0.5, 0.0).r, d = length(p); vec3 side = normalize(cross(dir, p + vec3(0.001)));
	float wide = max(0.0035, d * 0.0011); w += dir * (UV.y - 0.5) * (0.42 + 0.35 * UV2.y) + side * (UV.x - 0.5) * wide * 2.0; a_ = w.y < top || d < 0.9 ? 0.0 : smoothstep(12.5, 7.0, d) * (0.4 + 0.6 * UV2.y) * min(1.0, 0.0035 / (d * 0.0011) + 0.35);
	VERTEX = a_ > 0.0 ? w : cam - vec3(0.0, 500.0, 0.0); MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment() { ALBEDO = tint; ALPHA = amount * a_ * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.8, UV.y); }
