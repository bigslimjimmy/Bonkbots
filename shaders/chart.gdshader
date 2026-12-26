shader_type canvas_item;
// The map: contour lines of the ground, turned so that ahead is up.
uniform sampler2D land : filter_linear, repeat_disable; uniform vec2 at = vec2(0.5); uniform float turn = 0.0; uniform float span = 0.25; uniform float flat_ = 1.0;
uniform vec4 line : source_color = vec4(1.0); uniform vec4 back : source_color = vec4(0.0, 0.1, 0.1, 0.6); uniform float water = -99.0; uniform vec4 wet : source_color = vec4(0.3, 0.8, 0.8, 0.5);
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float c = cos(turn), s = sin(turn); vec2 q = at + vec2(p.x * c - p.y * s, p.x * s + p.y * c) * span; vec4 col = back;
	if (flat_ > 0.5) {
		float h = texture(land, q).r; float g = max(fwidth(h), 0.0005); float k = h / 1.6, m = h / 8.0; float l = 1.0 - smoothstep(0.6, 1.5, abs(fract(k + 0.5) - 0.5) / (g / 1.6)); float L = 1.0 - smoothstep(0.8, 2.0, abs(fract(m + 0.5) - 0.5) / (g / 8.0));
		col.rgb = mix(col.rgb, line.rgb, 0.05 + 0.10 * smoothstep(-2.0, 18.0, h)); if (h < water) col = mix(col, wet, wet.a);
		float inb = step(0.0, min(min(q.x, q.y), 1.0 - max(q.x, q.y))); col.rgb = mix(col.rgb, line.rgb, clamp(l * 0.30 + L * 0.40, 0.0, 0.7) * inb); }
	float cone = smoothstep(0.0, -0.9, p.y) * smoothstep(0.06, 0.0, abs(p.x) + p.y * 0.62); col.rgb = mix(col.rgb, line.rgb, cone * 0.16);
	float r = length(p); col.a *= 1.0 - smoothstep(0.985, 1.0, r); col.rgb *= 1.0 - 0.35 * smoothstep(0.6, 1.0, r);
	COLOR = col;
}
