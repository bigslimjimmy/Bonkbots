shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// A sea of molten rock in world metres: big plates of cooled skin that drift, part and close again, with fresh melt in the gaps. The plan of
// what stands in it (one texel to a cell, 1 where there is ground) keeps the skin hot and moving along the walls.
uniform vec3 crust : source_color = vec3(0.16, 0.12, 0.11);
uniform vec3 deep : source_color = vec3(1.0, 0.10, 0.01);  // melt that is about to set
uniform vec3 hot : source_color = vec3(1.0, 0.62, 0.20);   // and fresh out of the ground
uniform float gain = 1.0; uniform vec2 drift = vec2(0.16, 0.05);
uniform sampler2D shore : filter_linear, repeat_disable; uniform vec2 plan = vec2(1.0); // size of that plan in metres
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = -VERTEX.z, near = 1.0 - smoothstep(25.0, 90.0, d), far = smoothstep(120.0, 420.0, d); vec2 p = wp.xz - drift * TIME; float slow = TIME * 0.018;
	vec2 w = vec2(tnoise(vec3(p * 0.075, slow)), tnoise(vec3(p * 0.075 + 19.0, slow))) - 0.5; vec2 q = p + w * 9.0;
	float a = tnoise(vec3(q * 0.050, slow * 0.7)), b = tnoise(vec3(q * 0.155 + 7.0, slow + 3.0)), c = tnoise(vec3(q * 0.52, 11.0 + slow)); float f = near > 0.0 ? tnoise(vec3(q * 2.1, 5.0)) * 0.62 + tnoise(vec3(q * 6.7, 2.0)) * 0.38 : 0.5;
	float bank = textureLod(shore, wp.xz / plan + 0.5, 0.0).r; bank = smoothstep(0.22, 0.52, bank); // how close a wall is
	float crack = min(abs(a - 0.5) * 2.1, min(abs(b - 0.5) * 1.25 + 0.05, abs(c - 0.5) * 1.1 + 0.17)) + (f - 0.5) * 0.10; // where plates part: long seams first, then smaller ones
	float open_ = smoothstep(0.50, 0.78, tnoise(vec3(q * 0.028 + 31.0, slow))) * 0.055 + 0.02 * bank;   // pools where the skin has not closed
	float seam = 1.0 - smoothstep(0.015 + open_, 0.13 + open_ * 1.6, crack), glow = 1.0 - smoothstep(0.05, 0.42 + open_, crack);
	vec3 skin = crust * (0.16 + 0.55 * f) * (0.7 + 0.6 * c); skin *= 1.0 + 0.55 * smoothstep(0.62, 0.80, b + (f - 0.5) * 0.3); // ropes of older, paler skin
	float pulse = 0.86 + 0.14 * sin(TIME * 0.55 + a * 11.0); vec3 melt = mix(deep * 1.25, hot * 1.75, smoothstep(0.56, 1.12, seam * (0.50 + 0.45 * c + 0.40 * f))) * pulse; float floe = tnoise(vec3(q * vec2(0.95, 1.15) + (f - 0.5) * 0.35, 23.0 + slow * 2.0)), set_ = smoothstep(0.45, 0.56, floe * 0.7 + c * 0.3) * near; melt = mix(melt, melt * 0.35 + deep * 0.10, smoothstep(0.40, 0.46, floe * 0.7 + c * 0.3) * near * 0.6); melt = mix(melt, skin * 0.9 + deep * 0.10 * pulse, set_ * 0.92); melt *= 0.62 + 0.76 * f; // skin that is just forming on them
	vec3 col = skin + deep * glow * glow * 0.42 * pulse; col = mix(col, melt, seam); vec3 mean = crust * 0.35 + deep * 0.26 + hot * 0.07; // a long way off the seams run together
	ALBEDO = mix(col, mean * (0.75 + 0.7 * a), far) * gain;
}
