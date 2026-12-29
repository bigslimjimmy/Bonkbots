shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaves, grass and creepers: photographed cards (tex/leaves.res, UV straight into the atlas) or flat-coloured blades.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable; uniform float cards = 1.0;
uniform vec3 low : source_color; uniform vec3 high : source_color; uniform float dye = 0.0; // dye 0: the photograph's own colours, tinted by high. 1: painted from low to high
uniform float sway = 0.1; uniform float reach = 60.0; uniform float calm = 0.0; uniform float snow = 0.0;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
varying float shade; varying vec2 patch_; varying vec3 at_;
void vertex() { // wind, plus shrinking away with distance instead of popping
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float d = distance(w, CAMERA_POSITION_WORLD); shade = COLOR.r; at_ = w; float bend = COLOR.g; patch_ = vec2(smoothstep(0.50, 0.80, tnoise(w * 0.16)) * 0.75, mix(0.72, 1.16, tnoise(w * 0.55 + 9.0)));
	VERTEX.x += (sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.5) + 0.35 * sin(TIME * 5.1 + w.x * 2.0 + w.y * 3.0)) * sway * bend; VERTEX.z += cos(TIME * 1.3 + w.z * 0.4) * sway * 0.6 * bend; if (!IN_SHADOW_PASS) { VERTEX.y *= 1.0 - smoothstep(reach * 0.65, reach, d) * COLOR.b; VERTEX.y *= mix(1.0, smoothstep(0.5, 2.2, d), step(reach, 65.0) * 0.8); } // and lying down at your feet, out of the way
}
void fragment() {
	vec3 c = mix(low, high, clamp(shade, 0.0, 1.0));
	if (cards < 0.5) { float v = abs(fract(UV.y * 9.0 + abs(UV.x) * 2.4) - 0.5); c *= (0.86 + 0.20 * smoothstep(0.06, 0.20, v)) * mix(1.25, 1.0, smoothstep(0.02, 0.10, abs(UV.x))); }
	if (cards > 0.5) {
		vec4 t = texture(tex, UV); t.rgb = mix(t.rgb, vec3(dot(t.rgb, vec3(0.42, 0.42, 0.16))) * vec3(1.02, 1.12, 0.52), calm); ALPHA = clamp(t.a * (1.0 + max(0.0, textureQueryLod(tex, UV).x) * 0.28), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.45; // small versions keep their leaf cover
		c = mix(t.rgb * high * (0.55 + 0.95 * shade), mix(low, high, clamp(dot(t.rgb, vec3(1.4)) * 2.0 * shade, 0.0, 1.0)), dye);
	}
	if (cards > 0.5 && !IN_SHADOW_PASS) ALPHA *= smoothstep(0.35, 1.7, length(VERTEX)); // nobody plays with a leaf over his eyes: they thin out in front of the lens
	if (cards > 0.5 && !IN_SHADOW_PASS) ALPHA *= smoothstep(0.12, 0.34, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW))); // a card seen on edge is only a streak
	if (!FRONT_FACING) NORMAL = -NORMAL;
	c = mix(c, c * vec3(1.10, 1.00, 0.84), patch_.x); c *= patch_.y; if (snow > 0.0) { float s = snow * smoothstep(0.55, 0.67, tnoise(at_ * 2.6) * 0.42 + tnoise(at_ * 9.0) * 0.24 + tnoise(at_ * 41.0) * 0.14 + shade * 0.28); c = mix(c, vec3(0.80, 0.85, 0.91), s * 0.92); } ALBEDO = c; ROUGHNESS = 0.8; BACKLIGHT = c * 0.5; AO = 0.35 + 0.65 * clamp(shade * 1.1, 0.0, 1.0); AO_LIGHT_AFFECT = 0.25;
}
