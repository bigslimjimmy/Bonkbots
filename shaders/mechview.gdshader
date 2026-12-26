shader_type spatial;
render_mode cull_disabled;
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
// What the player holds. Depth is squeezed toward the lens so it never pokes into a wall.
instance uniform vec4 mag = vec4(0.0); // the magazine: where it is, and how far it is tipped, in the weapon's space
instance uniform float bolt = 0.0;     // how far back the slide or bolt is, in metres
void vertex() {
	int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec2(VERTEX.y, NORMAL.y);
	if (UV.x > 63.9) VERTEX.z += bolt;
	else if (UV.x > 31.9) { float s = sin(mag.w), c = cos(mag.w); VERTEX = vec3(VERTEX.x, c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z) + mag.xyz; NORMAL = vec3(NORMAL.x, c * NORMAL.y - s * NORMAL.z, s * NORMAL.y + c * NORMAL.z); }
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; p.y -= smoothstep(-0.20, -0.06, p.z) * 0.22; // whatever would touch the lens, like a stock, drops out of the picture
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
void fragment() {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit); if (!FRONT_FACING) { col *= 0.25; met *= 0.3; r = 0.9; }
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25; EMISSION = lit * 2.0;
}
