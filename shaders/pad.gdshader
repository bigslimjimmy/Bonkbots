shader_type spatial;
#include "noise.gdshaderinc"
// The working face of a launch pad. UV: -1..1 across the face, +y is where it throws you. mode 0 round, 1 ramp with chevrons, 2 plain panel.
uniform int mode = 0; uniform vec3 hue : source_color = vec3(0.16, 0.66, 1.0);
void fragment() {
	vec2 p = UV; float r = length(p), glow = 0.0, white = 0.0; float px = fwidth(p.x) + fwidth(p.y);
	if (mode == 0) { float wave = fract(r * 1.6 - TIME * 0.55); glow = 0.42 + 0.75 * smoothstep(0.78, 1.0, wave) * (1.0 - r * 0.5) + 0.9 * exp(-r * r * 7.0); glow *= smoothstep(1.0, 0.94, r); float sp = abs(fract(atan(p.y, p.x) / 6.28318 * 12.0) - 0.5); glow *= mix(1.0, 0.45, smoothstep(0.46, 0.50, sp) * smoothstep(0.35, 0.5, r)); glow *= 1.0 - 0.75 * smoothstep(0.04 + px, 0.02, abs(r - 0.62)); }
	if (mode == 1) { float y = (p.y - TIME * 0.42) * 2.0 - abs(p.x) * -1.15; float s = abs(fract(y) - 0.5); white = smoothstep(0.30 - px, 0.30 + px, s) * smoothstep(0.80, 0.74, abs(p.x)); float order = 0.45 + 0.55 * smoothstep(-1.0, 1.0, p.y); glow = 0.30 + 0.06 * sin(TIME * 2.0); white *= order; glow *= smoothstep(1.0, 0.95, max(abs(p.x), abs(p.y))); }
	if (mode == 2) { float e = max(abs(p.x), max(abs(p.y), (abs(p.x) + abs(p.y)) * 0.7071)); float w = fract(e * 1.5 - TIME * 0.5); glow = (0.62 + 0.55 * smoothstep(0.80, 1.0, w)) * smoothstep(1.0, 0.95, e); glow *= 1.0 - 0.6 * smoothstep(0.03 + px, 0.015, abs(e - 0.70)); }
	float grit = 0.75 + 0.5 * tnoise(vec3(p * 9.0, 1.0));
	ALBEDO = vec3(0.02, 0.035, 0.05); ROUGHNESS = 0.25; SPECULAR = 0.6; EMISSION = (hue * glow * 1.9 * grit + mix(hue, vec3(1.0), 0.80) * white * 1.7);
}
