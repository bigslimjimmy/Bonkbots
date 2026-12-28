shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// Metal, or whatever they have instead, on its way from one place to another. UV.x across (0..1), UV.y metres along. COLOR.r: 0 runs in a channel
// with skin along its sides, 1 falls free. COLOR.g: how far it has cooled.
uniform vec3 deep : source_color = vec3(1.0, 0.16, 0.01); uniform vec3 hot : source_color = vec3(1.0, 0.72, 0.30); uniform float gain = 1.0; uniform float pace = 1.6;
void fragment() {
	float fall = COLOR.r, cool = COLOR.g, t = TIME * mix(pace, 6.5, fall); float mid = 1.0 - abs(UV.x - 0.5) * 2.0; vec2 q = vec2(UV.x * mix(1.4, 0.9, fall), UV.y - t);
	float a = tnoise(vec3(q * vec2(3.0, mix(1.1, 0.55, fall)), 3.0)), b = tnoise(vec3(q * vec2(9.0, mix(3.2, 1.1, fall)) + 5.0, TIME * 0.2));
	float heat = clamp(0.62 + 0.55 * (a - 0.5) + 0.30 * (b - 0.5) + 0.35 * mid - cool, 0.0, 1.0); float skin = (1.0 - fall) * smoothstep(0.34, 0.10, mid + (b - 0.5) * 0.35);
	vec3 col = mix(deep * 1.1, hot * 2.4, smoothstep(0.30, 0.95, heat)); col = mix(col, deep * 0.35, skin); col = mix(col, vec3(0.02, 0.012, 0.01), cool * smoothstep(0.5, 0.2, a) * (1.0 - fall)); ALBEDO = col * gain;
}
