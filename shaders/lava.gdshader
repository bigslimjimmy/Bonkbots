shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// A river of molten rock. UV.x across (0..1), UV.y metres downstream. Skin cools towards the banks and tears open in the middle.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float mid = 1.0 - abs(UV.x - 0.5) * 2.0, t = TIME * (0.25 + 0.55 * mid), far = smoothstep(30.0, 220.0, -VERTEX.z);
	vec2 q = vec2(UV.x * UV2.x, UV.y); float warp = tnoise(vec3(q * 0.22, TIME * 0.03)); vec2 u = q + vec2(warp * 2.4, -t * 1.5);
	float a = tnoise(vec3(u * vec2(0.42, 0.20), 3.0)), b = tnoise(vec3(u * vec2(1.35, 0.62) + 7.0, TIME * 0.05)), c = tnoise(vec3(u * vec2(4.6, 2.6), 11.0)) * 0.6 + tnoise(vec3(u * vec2(15.0, 9.0), 5.0)) * 0.4;
	float plate = abs(a - 0.5) * 1.5 + abs(b - 0.5) * 0.85; // dark plates with bright seams where they part
	float seam = 1.0 - smoothstep(0.02, 0.20 + 0.16 * mid, plate + (c - 0.5) * 0.26); seam = mix(seam, 0.42 + 0.2 * mid, far * 0.6);
	float edge = smoothstep(0.0, 0.16, mid + (b - 0.5) * 0.2); vec3 crust = vec3(0.030, 0.018, 0.015) * (0.5 + 1.3 * c) + vec3(0.42, 0.045, 0.004) * smoothstep(0.75, 0.15, plate) * (0.25 + 0.75 * mid);
	vec3 melt = mix(vec3(1.15, 0.13, 0.008), vec3(2.6, 0.95, 0.16), smoothstep(0.35, 1.0, seam * (0.65 + 0.5 * b)));
	ALBEDO = mix(crust * edge, melt * mix(1.0, 1.0 + 0.25 * sin(TIME * 0.8 + a * 9.0), 0.5), seam * edge + 0.12 * (1.0 - edge) * seam);
}
