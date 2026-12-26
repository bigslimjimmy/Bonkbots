shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Packs one photo-scanned material: pass 0 = colour + height x shade, pass 1 = normal (v down), roughness, metal.
uniform sampler2D diff : filter_linear; uniform sampler2D nor : filter_linear; uniform sampler2D arm : filter_linear; uniform sampler2D disp : filter_linear;
uniform int pass_ = 0; uniform vec3 mean_ = vec3(0.5); uniform vec3 want = vec3(0.5); uniform float neutral = 0.0; uniform float calm = 0.0; uniform vec2 span = vec2(0.0, 1.0); uniform vec2 rough = vec2(0.0, 1.0);
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); } vec3 srgb(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2)); }
void fragment() {
	vec3 d = lin(texture(diff, UV).rgb), m = lin(mean_), a = texture(arm, UV).rgb;
	if (pass_ == 0) { const vec3 Y = vec3(0.25, 0.6, 0.15); vec3 q = d / max(m, 0.002); float l = dot(d, Y) / max(dot(m, Y), 0.002); vec3 n = lin(want) * mix(vec3(l), clamp(q, 0.0, 3.0), 0.22); d = mix(d, n, neutral); d = mix(d, mix(m, lin(want), neutral), calm); float h = clamp((texture(disp, UV).r - span.x) / max(span.y - span.x, 0.01), 0.0, 1.0); COLOR = vec4(srgb(d), mix(h, h * a.r, 0.5)); }
	else { vec3 n = texture(nor, UV).rgb; COLOR = vec4(n.r, 1.0 - n.g, mix(rough.x, rough.y, a.g), a.b); }
}
