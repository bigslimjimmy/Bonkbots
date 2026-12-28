shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "noise.gdshaderinc"
// Lit mist lying along the horizon, with the lamps of whoever lives out there in it. UV.x round the world in metres, UV.y up.
uniform vec3 col : source_color = vec3(0.3, 0.8, 1.0); uniform vec3 warm : source_color = vec3(0.8, 0.5, 1.0); uniform float power = 1.0;
float lamp(vec2 u, float s) { vec2 i = floor(u); vec2 f = fract(u) - 0.5; float h = fract(sin(dot(i, vec2(12.99, 78.23)) + s) * 43758.55), g = fract(h * 91.7); f.x += (g - 0.5) * 0.6; return step(0.70, h) * smoothstep(0.30, 0.0, length(f * vec2(0.45 + g, 1.0))) * (0.4 + g); }
void fragment() {
	float t = TIME * 0.02, y = UV.y, n = tnoise(vec3(UV.x * 0.020 + t, y * 1.5, 1.0)), m = tnoise(vec3(UV.x * 0.11 - t, y * 5.0, 4.0));
	float mist = exp(-y * 5.5) * (0.30 + 0.9 * n) * (0.6 + 0.6 * m), town = smoothstep(0.42, 0.66, tnoise(vec3(UV.x * 0.013, 0.5, 9.0)));
	float dots = lamp(vec2(UV.x * 0.42, y * 26.0), 1.0) * smoothstep(0.42, 0.05, y) + 0.7 * lamp(vec2(UV.x * 0.95, y * 60.0), 5.0) * smoothstep(0.22, 0.02, y);
	ALBEDO = (mix(warm, col, clamp(town + 0.25, 0.0, 1.0)) * mist * (0.16 + 0.34 * town) + mix(vec3(0.75, 0.95, 1.0), col, m) * dots * town * 1.5) * power * smoothstep(1.0, 0.75, y);
}
