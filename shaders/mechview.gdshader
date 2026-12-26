shader_type spatial;
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
// What the player holds. Depth is squeezed toward the lens so it never pokes into a wall.
void vertex() {
	int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec2(VERTEX.y, NORMAL.y);
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; p.y -= smoothstep(-0.20, -0.06, p.z) * 0.22; // whatever would touch the lens, like a stock, drops out of the picture
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
void fragment() {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25; EMISSION = lit * 2.0;
}
