shader_type spatial;
render_mode cull_disabled; // looked at from inside, a hollow plate is dark instead of missing
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
// A robot, or anything a robot carries, seen from outside.
instance uniform float flash : hint_range(0, 1) = 0.0;
instance uniform float shield : hint_range(0, 1) = 0.0;
instance uniform vec4 mag = vec4(0.0); // a weapon's magazine: where it is and how far it is tipped, as in mechview
instance uniform vec4 shield_col : source_color = vec4(0.4, 0.8, 1.0, 1.0);
void vertex() { int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec4(VERTEX.y, NORMAL.y, VERTEX.x, VERTEX.z);
	if (UV.x > 31.9 && UV.x < 63.9) { float s = sin(mag.w), c = cos(mag.w); VERTEX = vec3(VERTEX.x, c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z) + mag.xyz; NORMAL = vec3(NORMAL.x, c * NORMAL.y - s * NORMAL.z, s * NORMAL.y + c * NORMAL.z); }
}
void fragment() {
	if (!FRONT_FACING) { ALBEDO = vec3(0.012); ROUGHNESS = 0.95; SPECULAR = 0.2; } else {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); float charge = 0.0;
	if (shield > 0.01) { vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 q = wp * 7.0 + vec3(0.0, TIME * 3.0, TIME * 1.7); float a = vnoise(q + vnoise(q * 2.3) * 1.6); charge = rim * rim * 1.0 + smoothstep(0.035, 0.0, abs(a - 0.5)) * (0.35 + rim) * 0.9 * step(0.4, shield); } // it crawls over the plating, it doesn't paint it
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25; RIM = 0.55 * smoothstep(0.35, 0.9, COLOR.a); RIM_TINT = 0.35; // the sun catches the edge of a plate
	EMISSION = lit * 2.2 + vec3(1.0, 0.35, 0.2) * flash * 0.3 + shield_col.rgb * shield * charge + vec3(1.0, 0.93, 0.80) * state.z * (0.05 + rim * 1.1);
	}
}
