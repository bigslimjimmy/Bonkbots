shader_type spatial;
// Glowing tube of a lamp. flicker.gd sets "level" for each lamp on its own, so all lamps can share one material.
render_mode unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.87, 0.92, 1.0);
uniform float power = 5.0;
instance uniform float level : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);          // a little dimmer towards the rim, like real glass
	ALBEDO = colour * mix(0.03, power * mix(0.6, 1.0, edge), level);
}
