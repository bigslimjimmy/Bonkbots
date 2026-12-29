shader_type spatial;
render_mode cull_disabled;
#include "lib.gdshaderinc"
#include "mech.gdshaderinc"
#include "noise.gdshaderinc"
// Like mech, but whatever wears the first paint is bone: ivory that is never one colour, a fine grain along its length, a few hairline cracks and pores.
// It is all in the colour and the sheen. The shape stays smooth.
instance uniform float flash : hint_range(0, 1) = 0.0;
uniform vec3 along = vec3(0.0, 1.0, 0.0); // which way it grew
uniform vec3 stain = vec3(0.62, 0.465, 0.295); uniform float cracks = 0.80; uniform float size = 1.0;                 // 1 for something as big as a robot, more for what is held in a hand
uniform bool view = false; // in the pilot's own hands: squeezed toward the lens, see mechview
varying vec3 own;
void vertex() { int c_; vec3 t_; float l_; mech_vertex(UV.x, COLOR.rgb, c_, t_, l_); code = c_; tone = t_; lamp = l_; low = vec4(VERTEX.y, NORMAL.y, VERTEX.x, VERTEX.z); own = VERTEX;
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); if (view) POSITION.z = mix(POSITION.z, POSITION.w, 0.88); }
// Small round pits, one to a cell at most, no two alike.
float pits(vec3 x, float many) {
	vec3 c = floor(x), f = x - c; float best = 0.0;
	for (int i = 0; i < 8; i++) { vec3 o = vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1)); vec3 k = c + o + floor(f + 0.5) - 1.0 + (1.0 - step(0.5, f)) * 0.0; vec3 h = fract(sin(vec3(dot(k, vec3(127.1, 311.7, 74.7)), dot(k, vec3(269.5, 183.3, 246.1)), dot(k, vec3(113.5, 271.9, 124.6)))) * 43758.5453); float rad = 0.12 + 0.26 * h.x * h.y; best = max(best, step(1.0 - many, h.z) * smoothstep(rad, rad * 0.35, length(x - k - 0.25 - 0.5 * h))); }
	return best;
}
float shown(float w) { return 1.0 - smoothstep(0.35, 0.9, w); } // what is finer than a pixel fades out instead of glittering
void fragment() {
	if (!FRONT_FACING) { ALBEDO = vec3(0.012); ROUGHNESS = 0.95; SPECULAR = 0.2; } else {
	vec3 col, nn, lit; float met, r; mech(code, tone, low, UV, COLOR.a, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn, lit);
	if ((code == 1 || code == 5) && UV.y < 0.9) {
		vec3 q = own * size, g = q - along * dot(q, along) * 0.90; float px = length(fwidth(q)), hollow = clamp((1.0 - COLOR.a) * 1.3, 0.0, 1.0);
		float broad = tnoise(q * 2.3) * 0.44 + tnoise(q * 5.7 + 5.0) * 0.28 + tnoise(q * 14.0 + 2.0) * 0.17 + tnoise(q * 37.0) * 0.11, patch_ = tnoise(q * 3.1 + 17.0);
		float grain = mix(0.5, tnoise(g * 44.0) * 0.55 + tnoise(g * 103.0 + 3.0) * 0.45, shown(px * 70.0));
		vec3 bent = g + (vec3(tnoise(q * 9.0), tnoise(q * 9.0 + 8.0), tnoise(q * 9.0 + 15.0)) - 0.5) * 0.022 + (vec3(tnoise(q * 41.0), tnoise(q * 41.0 + 8.0), tnoise(q * 41.0 + 15.0)) - 0.5) * 0.007; float line = abs(tnoise(bent * 13.0 + 9.0) - 0.5), open_ = smoothstep(0.53, 0.66, patch_) * smoothstep(0.30, 0.55, tnoise(q * 12.0 + 40.0));
		float hair = smoothstep(0.016, 0.003, line) * open_ * shown(px * 34.0), near_ = smoothstep(0.075, 0.0, line) * open_; // a crack, and the stain that has crept in beside it
		float sponge = smoothstep(0.44, 0.64, tnoise(q * 3.7 + 31.0) * 0.8 + hollow * 0.45), pore = max(pits(q * 78.0, 0.20 + 0.62 * sponge) * (0.35 + 0.65 * sponge) * shown(px * 60.0), pits(q * 170.0, 0.65) * sponge * 0.7 * shown(px * 130.0)); // open like a sponge in places, close elsewhere
		float old = clamp(smoothstep(0.55, 0.36, broad) * 0.85 + near_ * 0.22 + sponge * 0.18 + smoothstep(0.20, 0.90, hollow + (broad - 0.5) * 0.9) * 0.9, 0.0, 1.0);
		col = tone * mix(vec3(1.10, 1.07, 1.01), stain, old); col *= 0.72 + 0.56 * grain;
		col = mix(col, tone * vec3(0.23, 0.150, 0.090), max(hair * cracks, pore * 0.55)); r = 0.50 + (0.5 - grain) * 0.30 + old * 0.12 + max(hair, pore) * 0.3; met = 0.0;
		float h = (grain - 0.5) * 0.00035 - hair * 0.0011 - pore * 0.0007; vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), rx = cross(dy, NORMAL), ry = cross(NORMAL, dx); float det = dot(dx, rx);
		nn = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * rx + dFdy(h) * ry) / size); col *= mix(0.50, 1.0, COLOR.a);
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); col = mix(col, tone * vec3(1.10, 0.96, 0.78), edge * 0.35); // light gets a little way into it
	}
	ALBEDO = col; METALLIC = met; ROUGHNESS = clamp(r, 0.1, 1.0); NORMAL = nn; SPECULAR = 0.5; AO = mix(0.3, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.25; RIM = 0.45 * smoothstep(0.35, 0.9, COLOR.a); RIM_TINT = 0.45; EMISSION = lit * 2.2 + vec3(1.0, 0.35, 0.2) * flash * 0.3;
	}
}
