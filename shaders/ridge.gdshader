shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "noise.gdshaderinc"
// Whatever stands far out in the melt: one flat light, its foot in the glow, and the air between. COLOR is its own colour, COLOR.a how much it shines.
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4); uniform vec3 sun : source_color = vec3(1.0, 0.8, 0.6); uniform vec3 shade : source_color = vec3(0.30, 0.26, 0.30);
uniform vec3 under : source_color = vec3(1.0, 0.3, 0.08); uniform vec3 air : source_color = vec3(0.35, 0.2, 0.17); uniform float foot = 0.0; uniform float thick = 0.0016;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec3 n = normalize(wn); float d = length(wp - CAMERA_POSITION_WORLD), rock = step(fract(UV.x + 0.5), 1.0) * step(3.5, UV.x) * step(UV.x, 4.5);
	float a = tnoise(wp * vec3(0.045, 0.016, 0.045)), b = tnoise(wp * vec3(0.17, 0.05, 0.17) + 5.0); float g = mix(1.0, 0.45 + 0.75 * a + 0.45 * b, rock); n = normalize(n + rock * (vec3(a, 0.0, b) - vec3(0.5, 0.0, 0.5)) * 1.3);
	vec3 c = COLOR.rgb * g * (shade * (0.65 + 0.35 * n.y) + sun * max(dot(n, sun_dir), 0.0)); float h = max(wp.y - foot, 0.0); c += COLOR.rgb * under * 1.6 * exp(-h / 9.0) * (0.6 - 0.4 * n.y) + rock * under * 0.10 * exp(-h / 60.0) * (0.4 + b);
	float f = 1.0 - exp(-d * thick * (0.55 + 0.45 * exp(-h / 120.0))); c = mix(c, air, f);
	ALBEDO = mix(c, COLOR.rgb * (1.0 + 2.0 * COLOR.a) * mix(1.0, 0.62, f) * mix(0.20, 1.15, smoothstep(0.30, 0.62, 0.5 * a + 0.5 * tnoise(wp * vec3(0.32, 0.12, 0.32)))), step(0.02, COLOR.a)); // crust drifts on it
}
