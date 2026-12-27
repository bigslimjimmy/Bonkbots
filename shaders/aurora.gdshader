shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "noise.gdshaderinc"
// A curtain of light hung in the sky. UV.x along it, UV.y up.
uniform vec3 low : source_color = vec3(0.25, 1.0, 0.62); uniform vec3 high : source_color = vec3(0.75, 0.25, 1.0); uniform float power = 0.6; uniform float seed = 0.0;
void vertex() { float t = TIME * 0.05; VERTEX.y += (30.0 * sin(UV.x * 11.0 + seed * 1.7 + t * 1.4) + 11.0 * sin(UV.x * 27.0 - seed + t * 2.3)) * (1.0 - 0.5 * UV.y); VERTEX.x += 26.0 * sin(UV.x * 9.0 + t * 3.0 + seed) * (0.4 + UV.y); VERTEX.z += 22.0 * sin(UV.x * 7.0 - t * 2.0 + seed * 2.0); }
void fragment() {
	float t = TIME * 0.045; float fold = tnoise(vec3(UV.x * 5.0 + t, seed, t * 0.7)); float ray = tnoise(vec3(UV.x * 46.0 + fold * 3.0, seed + 3.0, t * 1.4)) * 0.65 + tnoise(vec3(UV.x * 120.0, UV.y * 0.6, seed + t * 2.0)) * 0.35;
	float foot = 0.05 + 0.16 * tnoise(vec3(UV.x * 11.0, seed + 9.0, t)); float up = max(UV.y - foot, 0.0); float body = smoothstep(foot - 0.02, foot + 0.05, UV.y) * exp(-up * mix(6.5, 2.2, ray));
	float ends = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x); vec3 col = mix(low, high, smoothstep(0.02, 0.42, up + (fold - 0.5) * 0.25));
	ALBEDO = col * body * ends * (0.18 + 1.25 * ray * ray) * smoothstep(0.25, 0.62, fold + 0.15) * power * smoothstep(1.0, 0.7, UV.y);
}
