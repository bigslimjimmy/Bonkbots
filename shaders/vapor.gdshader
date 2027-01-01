shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "noise.gdshaderinc"
#include "far.gdshaderinc"
// Steam over hot ground, mist over cold water: a sheet that turns with whoever looks, with two layers of noise drifting through it. Lit from above by the sky and the sun, from below by what it rises from.
uniform vec3 tint : source_color = vec3(0.8); uniform vec3 under : source_color = vec3(0.0); uniform float under_on = 0.0; uniform float much = 0.5; uniform float rise = 0.03; uniform float curl = 1.0; uniform float plume = 0.0;
varying vec3 wp; varying flat vec4 own; varying flat float size; varying flat float ratio;
void vertex() {
	own = INSTANCE_CUSTOM; vec3 mid = MODEL_MATRIX[3].xyz, s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0), v = normalize((CAMERA_POSITION_WORLD - mid) * vec3(1.0, 0.0, 1.0)), r = vec3(v.z, 0.0, -v.x);
	wp = mid + r * VERTEX.x * s.x + vec3(0.0, VERTEX.y * s.y, 0.0); size = s.x; ratio = s.y / s.x; VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float up = 1.0 - UV.y, t = TIME * rise; vec2 p = vec2(q.x * 1.3, up * 2.6 * ratio) * curl; vec3 off = own.rgb * 23.0;
	float w1 = tnoise(vec3(p * 1.3 - vec2(0.0, t * 2.0), t * 0.7) + off), w2 = tnoise(vec3(p * 1.3 - vec2(0.0, t * 2.0), t * 0.7) + off + 11.0); vec2 r = p + (vec2(w1, w2) - 0.5) * 1.5;
	float a = tnoise(vec3(r * 1.9 - vec2(0.0, t * 3.0), t) + off.zxy), b = tnoise(vec3(r * 4.3 - vec2(0.0, t * 5.0), t * 1.6) + off.yzx), c = tnoise(vec3(r * 9.7 - vec2(0.0, t * 8.0), t * 2.3) + off), n = a * 0.52 + b * 0.30 + c * 0.18;
	float way = plume * up * ((tnoise(vec3(0.0, up * ratio * 0.55 - t * 1.4, t * 0.3) + off) - 0.5) * 0.85 + 0.34 * up * dot(INV_VIEW_MATRIX[0].xyz, vec3(0.8, 0.0, 0.6))), // a column leans with the wind and wanders
		wide = mix(1.0, mix(0.10, 0.56, pow(up, 0.75)), plume), x = abs(q.x - way + (w1 - 0.5) * 0.55 * plume * (0.15 + up)) / wide, edge = (1.0 - smoothstep(0.15, 1.0, x)) * (1.0 - smoothstep(0.72, 0.98, abs(q.x))), body = edge * smoothstep(0.0, mix(0.16, 0.03, plume), up) * (1.0 - smoothstep(mix(0.30, 0.45, plume), 0.97, up)), d = distance(wp, CAMERA_POSITION_WORLD);
	float k = clamp(smoothstep(0.62 - 0.50 * body, 0.98 - 0.50 * body, n + 0.16) * smoothstep(0.0, 0.35, body), 0.0, 1.0) * much * own.a * smoothstep(size * 0.25, size * 0.9, d); if (k < 0.004) discard;
	float s = pow(max(dot(normalize(wp - CAMERA_POSITION_WORLD), sun_dir), 0.0), 6.0), lit = shade_on > 0.5 ? _lit(shade_map, shade_xf, wp, 0.0007, true) : 1.0, side = 0.5 + 0.5 * clamp((a - w1) * 2.4 + q.x * dot(INV_VIEW_MATRIX[0].xyz, sun_dir), -1.0, 1.0); // the side towards the sun is the bright one
	vec3 o = tint * (sky_top * (0.50 + 0.50 * up) + sky_low * 0.35 + sun_col * lit * (0.10 + 0.34 * side + 0.55 * s)) * (0.66 + 0.6 * n) + under * under_on * exp(-up * mix(2.6, 7.0, plume)) * (0.4 + n);
	float f = 1.0 - exp(-air_between(CAMERA_POSITION_WORLD, wp)); ALBEDO = mix(o, air_col, f * 0.9); ALPHA = k * (1.0 - f * 0.45); }
