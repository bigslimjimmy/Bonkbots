shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "noise.gdshaderinc"
// The air round a blade, or the light inside one: thickest where you look through most of it.
uniform vec3 tint : source_color = vec3(1.0, 0.30, 0.20); uniform float power = 0.5; uniform float fall = 2.0; uniform float veins = 0.0; uniform bool near = false; uniform float cover = 0.0; // how much of what is behind it hides
varying vec3 own;
uniform bool view = false; // in the pilot's own hands: squeezed toward the lens like the rest of the weapon, see mechview
void vertex() { own = VERTEX; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); if (view) POSITION.z = mix(POSITION.z, POSITION.w, 0.88); }
void fragment() {
	if (FRONT_FACING != near) discard; // the air is seen behind what is solid
	float f = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), fall); float a = tnoise(vec3(own.x * 30.0, own.y * 46.0, own.z * 11.0 + TIME * 0.9)); float b = smoothstep(0.10, 0.0, abs(tnoise(vec3(own.x * 20.0, own.y * 60.0 + a * 3.0, own.z * 9.0 - TIME * 1.3)) - 0.5));
	ALBEDO = tint * power * f * (1.0 - veins * 0.6 + veins * (a * 0.8 + b * 1.2)); ALPHA = cover * f;
}
