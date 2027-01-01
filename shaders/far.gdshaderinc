// What everything far away has in common: one or two suns with shadows that reach to the horizon, the light of the sky, and the air between.
// Archon.air() fills all of this in. Needs noise.gdshaderinc before it.
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4); uniform vec3 sun_col = vec3(1.0);            // towards the sun; how bright, linear
uniform vec3 sun2_dir = vec3(0.0, 1.0, 0.0); uniform vec3 sun2_col = vec3(0.0);           // the second one, where there are two
uniform vec3 sky_top = vec3(0.4, 0.5, 0.7); uniform vec3 sky_low = vec3(0.5); uniform vec3 ground = vec3(0.3); // light from above, from the side, from below
uniform vec3 air_col = vec3(0.6, 0.65, 0.7); uniform vec3 air_sun = vec3(0.0); uniform float air_thick = 0.0005; uniform float air_y = 0.0; uniform float air_h = 260.0; // haze: its colour, what it takes from the sun, per metre, where it lies thickest, how fast it thins
uniform sampler2D shade_map : filter_nearest, repeat_disable, hint_default_white; uniform mat4 shade_xf; uniform float shade_on = 0.0;
uniform sampler2D shade2_map : filter_nearest, repeat_disable, hint_default_white; uniform mat4 shade2_xf; uniform float shade2_on = 0.0;
uniform float shafts = 1.0; uniform vec3 air_high = vec3(0.3, 0.4, 0.6); uniform float air_rise = 0.45; // the haze takes the colour of the sky behind it: what towers up fades into the blue, what lies low into the horizon
uniform sampler2D near_map : filter_nearest, repeat_disable, hint_default_white; uniform mat4 near_xf; uniform float near_on = 0.0;   // the same once more, only for a village, so that even a gatepost has a shadow

float _deep(sampler2D m, ivec2 q) { vec2 t = texelFetch(m, q, 0).rg; return t.r + t.g / 256.0; }
// 1 in the light, 0 in the shade of anything that was drawn into the map.
float _lit(sampler2D m, mat4 xf, vec3 p, float bias, bool soft) {
	vec3 q = (xf * vec4(p, 1.0)).xyz; if (max(abs(q.x - 0.5), abs(q.y - 0.5)) > 0.497 || q.z > 1.0) return 1.0;
	ivec2 S = textureSize(m, 0); vec2 u = q.xy * vec2(S) - 0.5; ivec2 i = ivec2(floor(u)); vec2 f = fract(u); float z = q.z - bias;
	if (!soft) return step(z, _deep(m, i));
	vec4 a = vec4(step(z, _deep(m, i)), step(z, _deep(m, i + ivec2(1, 0))), step(z, _deep(m, i + ivec2(0, 1))), step(z, _deep(m, i + ivec2(1, 1)))); return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y);
}
float in_sun(vec3 p, vec3 n) { float a = shade_on > 0.5 ? _lit(shade_map, shade_xf, p + n * 2.2, 0.0007, true) : 1.0; return near_on > 0.5 && a > 0.0 ? a * _lit(near_map, near_xf, p + n * 0.30, 0.0009, true) : a; }
float in_sun2(vec3 p, vec3 n) { return shade2_on > 0.5 ? _lit(shade2_map, shade2_xf, p + n * 2.2, 0.0007, true) : 1.0; }

// Light on a rough surface. see: how much of the sky it has over it.
vec3 lit_by(vec3 albedo, vec3 n, vec3 p, vec3 gn, float see) {
	float a = dot(n, sun_dir), b = dot(n, sun2_dir); vec3 c = mix(mix(ground, sky_low, smoothstep(-0.9, 0.1, n.y)), sky_top, smoothstep(0.0, 1.0, n.y)) * see;
	c *= 1.0 + 0.45 * dot(n.xz, normalize(sun_dir.xz + 1e-4)) * smoothstep(1.0, 0.3, sun_dir.y); // the sky is brighter on the sun's side: this is what gives a wall in the shade its shape
	if (a > 0.0) c += sun_col * a * in_sun(p, gn);
	if (sun2_col.r + sun2_col.b > 0.0 && b > 0.0) c += sun2_col * b * in_sun2(p, gn);
	return albedo * c;
}
// How much air there is between two places, when it thins with height.
float air_between(vec3 a, vec3 b) { float d = distance(a, b), y = (b.y - a.y) / air_h, e = exp(-max(a.y - air_y, -air_h) / air_h); return air_thick * d * e * (abs(y) < 0.01 ? 1.0 : (1.0 - exp(-clamp(y, -4.0, 40.0))) / clamp(y, -4.0, 40.0)); }
// The colour of something at p after the light has come all the way here. px: the place on the screen, to keep the steps of the shafts from showing.
vec3 through_air(vec3 c, vec3 p, vec3 eye, vec2 px) {
	float t = air_between(eye, p), f = 1.0 - exp(-t); vec3 d = normalize(p - eye); float s = max(dot(d, sun_dir), 0.0), g = 0.22 + 0.9 * pow(s, 3.0) + 2.6 * pow(s, 22.0), open = 1.0;
	if (shade_on > 0.5 && shafts > 0.0 && f > 0.04) { // where something stands in the sun the air behind it stays dark: that is all a ray of light is
		float j = fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))), sum = 0.0; for (int i = 0; i < 7; i++) { float k = (float(i) + j) / 7.0; sum += _lit(shade_map, shade_xf, mix(eye, p, k), 0.0007, false); } open = mix(1.0, sum / 7.0, shafts); }
#ifndef CUTOUT
	vec2 q = 1.0 - 2.0 * mod(floor(px), 2.0); open += 0.5 * q.x * dFdxFine(open); open += 0.5 * q.y * dFdyFine(open); // four neighbours share what they found: as good as four times the steps. Not where pixels are thrown away: a neighbour that is gone has nothing to share
#endif
	vec3 air_ = mix(air_col, air_high, 0.9 * pow(clamp(d.y, 0.0, 1.0), air_rise + 0.12)); return mix(c, air_ * mix(0.80, 1.0, open) + air_sun * g * open, f);
}
