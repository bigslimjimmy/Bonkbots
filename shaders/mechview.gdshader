shader_type spatial;
render_mode fog_disabled; // mist lies on the ground, not on what is held up to the eye
#include "lib.gdshaderinc"
#define CAMO_FINE 2.4 // so close to the eye the same patches would each cover half an arm
#include "mech.gdshaderinc"
// What the player holds. Depth is squeezed toward the lens so it never pokes into a wall.
instance uniform vec4 mag = vec4(0.0); // the magazine: where it is, and how far it is tipped, in the weapon's space
instance uniform float bolt = 0.0;     // how far back the slide or bolt is, in metres
void vertex() {
	int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec4(VERTEX.y, NORMAL.y, VERTEX.x, VERTEX.z);
	if (UV.x > 63.9) VERTEX.z += bolt;
	else if (UV.x > 31.9) { float s = sin(mag.w), c = cos(mag.w); VERTEX = vec3(VERTEX.x, c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z) + mag.xyz; NORMAL = vec3(NORMAL.x, c * NORMAL.y - s * NORMAL.z, s * NORMAL.y + c * NORMAL.z); }
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; p.y -= smoothstep(-0.20, -0.06, p.z) * 0.22; // whatever would touch the lens, like a stock, drops out of the picture
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
void fragment() {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	float face = clamp(dot(nn, VIEW), 0.0, 1.0), shell = clamp(finish - 1.0, 0.0, 1.0); // it turns dark towards its outline, as if it had been drawn, and hollows are deeper this close
	col *= mix(1.0, 0.16 + 0.84 * smoothstep(0.02, 0.66, face), 0.45 + 0.75 * shell); col *= mix(1.0, mix(0.35, 1.0, smoothstep(0.30, 0.95, COLOR.a)), 0.4 + shell); r = mix(r, r * 0.72, shell);
	float key = dot(nn, normalize(vec3(-0.34, 0.78, 0.52))), edge_ = smoothstep(0.90, 0.985, dot(nn, normalize(vec3(-0.10, 0.93, 0.36)))); bool sinew = (code & 3) == 2; col = mix(col, min(col * (0.30 + 0.92 * smoothstep(-0.40, 0.88, key)) + vec3(0.18, 0.17, 0.19) * edge_ * (sinew ? 0.0 : step(0.12, col.g)), vec3(0.95)), shell); // the light always falls on it from the upper left, as in the pictures
	if (sinew && shell > 0.0) { float w_ = UV2.y + 0.0035 * sin(UV2.x * 55.0), f_ = vnoise2(vec2(UV2.x * 16.0, w_ * 330.0)); col *= 0.45 + 0.85 * f_ * f_; r = max(r, 0.62); }
	if (code == 15) { float g_ = dot(lit, vec3(0.30, 0.59, 0.11)); lit = max(mix(vec3(g_), lit, 1.5), vec3(0.0)) * (0.22 + 0.62 * smoothstep(0.10, 0.75, g_)); }
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = sinew ? 0.30 : 0.5 + 0.2 * shell; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25 + 0.35 * shell; EMISSION = lit * 2.0;
}
