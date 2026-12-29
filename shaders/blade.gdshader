shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "noise.gdshaderinc"
// What burns in a blade. Pale in the middle, coloured toward the rim, never quite still.
uniform vec3 core : source_color = vec3(1.0, 0.90, 0.66); uniform vec3 rim : source_color = vec3(1.0, 0.22, 0.12); uniform float power = 3.0; uniform float thin = 1.3; uniform float waver = 0.25;
varying vec3 own;
uniform bool view = false; // in the pilot's own hands: squeezed toward the lens like the rest of the weapon, see mechview
void vertex() { own = VERTEX; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); if (view) POSITION.z = mix(POSITION.z, POSITION.w, 0.88); }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), w = tnoise(vec3(own.xy * 40.0, own.z * 14.0 + TIME * 1.7)) * 0.6 + tnoise(vec3(own.xy * 90.0, own.z * 46.0 - TIME * 4.0)) * 0.4;
	ALBEDO = mix(rim, core, pow(f, thin)) * power * (1.0 - waver + 2.0 * waver * w);
}
