shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "noise.gdshaderinc"
// A blade of light with one cutting edge. UV2: 0 at that edge and 1 at the back, then 0 at the handle and 1 at the tip.
uniform vec3 hot : source_color = vec3(1.0, 0.90, 1.0); uniform vec3 mid : source_color = vec3(0.52, 0.27, 0.80); uniform vec3 deep : source_color = vec3(0.24, 0.09, 0.46); uniform float power = 1.0;
varying vec3 own;
uniform bool view = false; // in the pilot's own hands: squeezed toward the lens like the rest of the weapon, see mechview
void vertex() { own = VERTEX; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); if (view) POSITION.z = mix(POSITION.z, POSITION.w, 0.88); }
void fragment() {
	float a = UV2.x, s = UV2.y; vec3 q = vec3(own.x * 20.0, own.y * 74.0, own.z * 3.4 + TIME * 0.5);
	float slow = tnoise(q), fine = tnoise(vec3(own.x * 40.0, own.y * 170.0 + slow * 2.0, own.z * 6.0 + TIME * 1.1));
	float root = smoothstep(0.24, 0.02, s), tip = smoothstep(0.72, 0.99, s);
	float w = 0.30 + 0.55 * tip * tip + 0.08 * root + (slow - 0.5) * (0.10 + 0.34 * root); float band = smoothstep(w + 0.10, w - 0.07, a);
	float back = smoothstep(0.84, 0.93, a) * (1.0 - root * 0.8);
	vec3 col = mix(deep, mid, clamp(0.30 + 0.95 * slow - root * 0.42 + 0.35 * (a - 0.4), 0.0, 1.0));
	col = mix(col, mix(mid, hot, 0.62), smoothstep(0.52, 0.82, fine) * 0.62); // streaks along it
	col = mix(col, mix(mid, hot, 0.80), back * 0.55); col = mix(col, hot * (0.96 + 0.22 * fine), band);
	float rim = min(a, 1.0 - a), px = fwidth(a); col = mix(col, deep * 1.3, smoothstep(max(0.034, px * 2.4), max(0.014, px * 1.2), rim) * 0.85); // a dark line round it, or it would vanish against a bright sky
	ALBEDO = col * power;
}
