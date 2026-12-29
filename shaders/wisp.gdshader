shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, cull_disabled, depth_draw_never;
#include "noise.gdshaderinc"
// A thread of smoke from something that has just stopped burning: it curls, spreads and thins out. One upright card that turns to the eye, UV.y 0 at the mouth.
uniform vec3 smoke : source_color = vec3(0.62, 0.60, 0.58); uniform float dense = 0.75;
instance uniform vec4 shape = vec4(0.5, 3.0, 0.2, 0.0); // half width of the card, height, lean, which one
varying float seed;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, d = CAMERA_POSITION_WORLD - o; mat3 m = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); vec3 s = normalize(cross(m[1], d) + 1e-4); float u = UV.y; seed = shape.w;
	vec3 p = s * (UV.x * 2.0 - 1.0) * shape.x + m * (vec3(1.0, 0.0, 0.35) * shape.z * shape.y * u * u + vec3(0.0, u * shape.y, 0.0)); VERTEX = (inverse(MODEL_MATRIX) * vec4(o + p, 1.0)).xyz;
}
float strand(float x, float u, float k, float wide) { float c = (tnoise(vec3(u * 2.6 - TIME * 0.22, k * 7.3, seed)) - 0.5) * 1.5 * smoothstep(0.0, 0.55, u) + (tnoise(vec3(u * 7.0 - TIME * 0.45, k * 3.1, seed + 9.0)) - 0.5) * 0.35 * smoothstep(0.1, 0.8, u); float w = wide * mix(0.35, 2.4, u) * (0.7 + 0.6 * tnoise(vec3(u * 5.0 - TIME * 0.3, k, 4.0))); return exp(-pow((x - c) / w, 2.0)); }
void fragment() {
	float x = UV.x * 2.0 - 1.0, u = UV.y; float a = strand(x, u, 1.0, 0.085) * 0.9 + strand(x, u, 2.0, 0.050) * 0.7 + strand(x, u, 3.0, 0.150) * 0.45;
	a *= 0.55 + 0.75 * tnoise(vec3(x * 5.0, u * 11.0 - TIME * 0.6, seed * 3.0)); a *= smoothstep(0.0, 0.03, u) * pow(1.0 - u, 0.8) * smoothstep(1.0, 0.75, abs(x));
	ALBEDO = smoke; ALPHA = clamp(a * dense, 0.0, 0.9);
}
