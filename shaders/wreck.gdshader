shader_type spatial;
render_mode cull_disabled;
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
// Part of a scrapped robot: torn along a plane, holed by a ball, glowing at the wound, charring, and gone in the end.
instance uniform vec4 cut = vec4(0.0);   // keeps what lies below a plane: its normal and height. No normal, no cut
instance uniform vec4 hole = vec4(0.0);  // middle and radius of a ball that is missing. Negative keeps only the ball, zero just glows there
instance uniform float heat = 0.0;       // of the wound: 3 white hot, 0.3 embers
instance uniform float soot : hint_range(0, 1) = 0.0;
instance uniform float gone : hint_range(0, 1) = 0.0;
varying vec3 at;
void vertex() { int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec4(VERTEX.y, NORMAL.y, VERTEX.x, VERTEX.z); at = VERTEX; }
void fragment() {
	float d = 9.0, torn = 0.0;
	if (dot(cut.xyz, cut.xyz) + abs(hole.w) > 0.001) torn = (vnoise(at * 24.0) - 0.5) * 0.075 + (vnoise(at * 71.0) - 0.5) * 0.022;
	if (dot(cut.xyz, cut.xyz) > 0.1) { float c = cut.w - dot(at, cut.xyz) + torn; if (c < 0.0) discard; d = c; }
	if (abs(hole.w) > 0.001) { float h = (distance(at, hole.xyz) - abs(hole.w) + torn) * sign(hole.w); if (h < 0.0) discard; d = min(d, h); }
	float ash = vnoise(at * 9.0) * 0.55 + vnoise(at * 37.0) * 0.45;
	if (gone > 0.0 && ash * 0.8 + 0.1 < gone) discard;
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	float burnt = clamp(soot * 1.7 - ash * 0.7, 0.0, 1.0); float edge = exp(-d * 16.0); burnt = max(burnt, clamp(edge * 1.3, 0.0, 1.0) * step(0.001, heat));
	if (!FRONT_FACING) { burnt = 1.0; nn = NORMAL; }
	col = mix(col, vec3(0.012, 0.011, 0.010) + 0.03 * ash * ash, burnt * 0.94); r = mix(r, 0.92, burnt); met *= 1.0 - burnt * 0.8;
	float hot = heat * (exp(-d * 42.0) + (FRONT_FACING ? 0.0 : 0.30 * smoothstep(0.35, 0.75, ash)));
	if (abs(hole.w) <= 0.001) { float n = distance(at, hole.xyz); hot = heat * (exp(-n * 13.0) * (0.12 + smoothstep(0.80, 0.25, COLOR.a) * 1.6) + exp(-n * 34.0) * 0.8); if (dot(cut.xyz, cut.xyz) > 0.1) hot = max(hot, heat * exp(-d * 42.0)); }
	float ember = smoothstep(0.62, 0.80, vnoise(at * 46.0 + vec3(0.0, TIME * 0.22, 0.0))) * (0.55 + 0.45 * sin(TIME * 3.0 + ash * 40.0)) * burnt * min(heat, 1.0) * 0.9 * exp(-min(d, distance(at, hole.xyz)) * 5.0);
	float k = hot + ember; vec3 fire = vec3(1.0, 0.26, 0.045) * k * 2.2 + vec3(1.0, 0.62, 0.22) * k * k * 1.1;
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25;
	EMISSION = lit * 2.6 * (1.0 - smoothstep(0.0, 0.14, soot)) + min(fire, vec3(9.0)) + (gone > 0.0 ? vec3(1.0, 0.35, 0.08) * smoothstep(0.05, 0.0, ash * 0.8 + 0.1 - gone) * 1.6 : vec3(0.0));
}
