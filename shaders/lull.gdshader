shader_type spatial;
#include "lib.gdshaderinc"
// Pieces of the ruins that lie about at a place where gravity gives out now and then (src/lull.gd). INSTANCE_CUSTOM: how high it goes, how late it leaves, how
// fast it turns, a number of its own. Less than nothing high: a slab, which only tilts a little and lies flat again when it is down.
uniform vec3 stone : source_color = vec3(0.5); uniform vec3 raw : source_color = vec3(0.45);
uniform float shake = 0.0; uniform float lift = 0.0; uniform float fell = 0.0; uniform float turn = 0.0;
varying vec3 mp; varying vec3 mn;
mat3 about(vec3 a, float w) { float s = sin(w), c = cos(w), o = 1.0 - c; return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s), vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s), vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c)); }
void vertex() {
	vec4 c = INSTANCE_CUSTOM; float big = length(MODEL_MATRIX[1].xyz), l = clamp(lift * 1.6 - c.y * 0.6, 0.0, 1.0); l *= l * (3.0 - 2.0 * l); bool slab = c.x < 0.0;
	float h = max(0.0, (abs(c.x) + 0.16 * sin(TIME * 0.9 + c.w * 40.0)) * l - fell), on = smoothstep(0.0, 1.2, h);
	float a = slab ? c.z * sin(turn * 0.55 + c.w * 30.0) * on : c.w * 9.0 + turn * c.z;
	mp = VERTEX * big + c.w * 37.0; mn = NORMAL; mat3 r = about(normalize(vec3(cos(c.w * 20.0), slab ? 0.0 : 0.7, sin(c.w * 20.0))), a); VERTEX = r * VERTEX; NORMAL = r * NORMAL;
	h += shake * (slab ? 0.016 : 0.035) * (1.0 - on) * abs(sin(TIME * 47.0 + c.w * 90.0)); VERTEX += (vec3(0.0, h, 0.0) * mat3(MODEL_MATRIX)) / (big * big);
}
void fragment() {
	vec3 w = pow(abs(normalize(mn)), vec3(5.0)); w /= w.x + w.y + w.z; vec3 p = mp / 1.7, dx = dFdx(p), dy = dFdy(p);
	vec3 t = textureGrad(tex_c, vec3(p.zy, 18.0), dx.zy, dy.zy).rgb * w.x + textureGrad(tex_c, vec3(p.xz, 18.0), dx.xz, dy.xz).rgb * w.y + textureGrad(tex_c, vec3(p.xy, 18.0), dx.xy, dy.xy).rgb * w.z;
	float l = clamp(0.40 + 2.1 * dot(t, vec3(0.34)), 0.0, 1.3), own = fract(mp.x * 0.027 + mp.z * 0.011); ALBEDO = mix(stone, raw, smoothstep(0.45, 0.75, vnoise(mp * 2.3))) * l * (0.68 + 0.22 * own); ROUGHNESS = 0.93; SPECULAR = 0.3;
}
