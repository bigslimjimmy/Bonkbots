shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "noise.gdshaderinc"
// A curtain of light hung in the sky. UV.x along it, UV.y up. Bright along its hem, brighter still where it folds over itself.
uniform vec3 low : source_color = vec3(0.25, 1.0, 0.62); uniform vec3 high : source_color = vec3(0.75, 0.25, 1.0); uniform float power = 0.6; uniform float seed = 0.0;
void vertex() { float t = TIME * 0.05; VERTEX.y += 12.0 * sin(UV.x * 13.0 + seed * 1.7 + t * 1.4) + 5.0 * sin(UV.x * 31.0 - seed + t * 2.3); VERTEX.x += 10.0 * sin(UV.x * 9.0 + t * 3.0 + seed); VERTEX.z += 10.0 * sin(UV.x * 7.0 - t * 2.0 + seed * 2.0); }
void fragment() {
	float t = TIME * 0.045, patch_ = tnoise(vec3(UV.x * 4.2 + t * 0.6, seed, t * 0.5)), fold = tnoise(vec3(UV.x * 13.0 + t, seed + 5.0, t * 0.7));
	float ray = tnoise(vec3(UV.x * 58.0 + fold * 3.0, seed + 3.0, t * 1.4)) * 0.6 + tnoise(vec3(UV.x * 170.0, UV.y * 0.5, seed + t * 2.0)) * 0.4; ray = smoothstep(0.22, 0.80, ray);
	float foot = 0.045 + 0.055 * fold * ray, up = max(UV.y - foot, 0.0), edge = smoothstep(foot - 0.055, foot + 0.045, UV.y);
	float hem = edge * exp(-up * 17.0) * (0.22 + 0.95 * ray), veil = edge * exp(-up * mix(8.5, 2.6, ray * fold)) * (0.10 + 0.90 * ray * ray), tall = edge * exp(-up * 2.0) * smoothstep(0.50, 0.75, patch_) * ray;
	float ends = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.86, UV.x), on = (0.07 + 0.93 * smoothstep(0.36, 0.66, patch_ * 0.6 + fold * 0.4)) * min(UV2.x * UV2.x * 1.3, 1.0); // thins out where the curtain turns edge on, so a fold has no hard side
	vec3 mid = mix(low, vec3(0.16, 0.42, 1.0), 0.55), top = mix(high, vec3(1.0, 0.16, 0.62), smoothstep(0.45, 0.75, tnoise(vec3(UV.x * 7.0, seed + 11.0, t * 0.4))) * 0.7); vec3 col = low * hem * 0.62 + mix(mix(low, mid, smoothstep(0.0, 0.14, up)), top, smoothstep(0.07, 0.28, up + (fold - 0.5) * 0.16)) * veil * 0.80 + top * tall * 0.50 * smoothstep(0.06, 0.30, up);
	ALBEDO = col * on * ends * power * smoothstep(1.0, 0.62, UV.y);
}
