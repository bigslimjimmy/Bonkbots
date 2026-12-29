shader_type spatial;
render_mode cull_disabled;
// The loose ends of a strap. They hang from the stem and stir in the wind, more the farther out.
#include "noise.gdshaderinc"
uniform bool view = false;
uniform vec3 dye : source_color = vec3(0.36, 0.29, 0.60);
varying vec3 own;
void vertex() {
	own = VERTEX; float out_ = clamp((-VERTEX.y - 0.06) / 0.42, 0.0, 1.0), k = out_ * out_ * 0.075, t = TIME * 5.0 + MODEL_MATRIX[3].x * 3.0;
	VERTEX.z += k * (sin(t - out_ * 7.0 + VERTEX.z * 8.0) + 0.4 * sin(t * 1.9 - out_ * 13.0)); VERTEX.x += k * 0.9 * sin(t * 0.8 - out_ * 5.0 + VERTEX.z * 21.0);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); if (view) POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
void fragment() {
	float weave = tnoise(own * vec3(900.0, 900.0, 900.0)) * 0.5 + tnoise(own * 60.0) * 0.5;
	ALBEDO = dye * (0.62 + 0.62 * weave); ROUGHNESS = 0.92; SPECULAR = 0.25; if (!FRONT_FACING) NORMAL = -NORMAL;
}
