shader_type spatial;
render_mode cull_disabled; // looked at from inside, a hollow plate is dark instead of missing
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
// A robot, or anything a robot carries, seen from outside.
instance uniform float flash : hint_range(0, 1) = 0.0;
instance uniform float shield : hint_range(0, 1) = 0.0;
instance uniform vec4 shield_col : source_color = vec4(0.4, 0.8, 1.0, 1.0);
void vertex() { int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec2(VERTEX.y, NORMAL.y); }
void fragment() {
	if (!FRONT_FACING) { ALBEDO = vec3(0.012); ROUGHNESS = 0.95; SPECULAR = 0.2; } else {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25;
	EMISSION = lit * 2.2 + vec3(1.0, 0.35, 0.2) * flash * 0.3 + shield_col.rgb * shield * (0.25 + rim * 2.6) + vec3(1.0, 0.93, 0.80) * state.z * (0.05 + rim * 1.1);
	}
}
