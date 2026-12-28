shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "noise.gdshaderinc"
// Smoke a long way off, out of a chimney or a mountain: one upright card that turns to the eye. It rises, leans with the wind and thins out.
// UV.y is 0 at the mouth. Lit from below by whatever burns down there.
uniform vec3 smoke : source_color = vec3(0.20, 0.15, 0.15); uniform vec3 fire : source_color = vec3(1.0, 0.36, 0.08);
instance uniform vec4 shape = vec4(10.0, 80.0, 0.3, 0.0); // half width at the top, height, lean, which one
instance uniform float speed = 0.05;
varying float seed;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, d = CAMERA_POSITION_WORLD - o; vec3 s = normalize(vec3(d.z, 0.0, -d.x) + 1e-4); float u = UV.y, w = shape.x * (0.16 + 0.84 * pow(u, 0.75)); seed = shape.w;
	vec3 p = s * (UV.x * 2.0 - 1.0) * w * 1.35 + vec3(1.0, 0.0, 0.35) * shape.z * shape.y * u * u + vec3(0.0, u * shape.y, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + p, 1.0)).xyz;
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y); float t = TIME * speed; float r = shape.y / max(shape.x, 0.1); float v = pow(q.y, 0.8) * r;
	float a = tnoise(vec3(q.x * 1.1 + seed * 7.0, v * 0.9 - t * 6.0, seed + t * 0.5)), b = tnoise(vec3(q.x * 2.7 + a * 1.2, v * 2.3 - t * 14.0, seed * 3.0 + t)), c = tnoise(vec3(q.x * 6.5 + b, v * 5.5 - t * 26.0, seed * 5.0 + t * 2.0));
	float n = a * 0.5 + b * 0.33 + c * 0.17; float edge = 1.0 - smoothstep(0.25, 0.95, abs(q.x) + (0.5 - n) * 0.9);
	float body = edge * smoothstep(0.30, 0.52, n + 0.22 * (1.0 - q.y)) * smoothstep(1.0, 0.45, q.y) * smoothstep(0.0, 0.02, q.y);
	float low = exp(-q.y * 7.0); ALBEDO = smoke * (0.55 + 0.9 * c) * (0.7 + 0.5 * q.y) + fire * low * (0.35 + 0.9 * b);
	ALPHA = clamp(body * 1.25, 0.0, 0.92);
}
