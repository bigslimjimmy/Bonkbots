// Shared material library: photo-scanned layers packed by dev/scan.gd. 0 painted metal, 1 rust, 2 sandstone blocks, 3 alien scales, 4 rock,
// 5 turf, 6 gravel, 7 tread plate, 8 snow, 9 clean concrete, 10 stony track, 11 red sandstone cliff, 12 dry-stone wall, 13 bark, 14 floor slab,
// 15 corrugated iron, 16 plated steel, 17 cracked earth, 18 stained concrete.
uniform sampler2DArray tex_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
const float TILE[19] = float[19](2.2, 2.4, 3.0, 1.7, 5.0, 2.6, 3.0, 1.0, 4.0, 3.6, 3.0, 5.0, 2.6, 1.4, 3.0, 1.8, 3.0, 4.0, 3.0);

// Tangent-free normal mapping from screen derivatives.
vec3 bump(vec3 N, vec3 P, vec2 uv, vec2 nxy) {
	vec3 p1 = dFdx(P), p2 = dFdy(P); vec2 u1 = dFdx(uv), u2 = dFdy(uv);
	vec3 a = cross(p2, N), b = cross(N, p1); float s = sign(dot(p1, a));
	vec3 T = (a * u1.x + b * u2.x) * s, B = (a * u1.y + b * u2.y) * s;
	float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	return normalize(T * k * nxy.x + B * k * nxy.y + N * sqrt(max(0.05, 1.0 - dot(nxy, nxy))));
}
float hash3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float vnoise(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 pearl(float nv, vec3 base) { return base * mix(vec3(0.55, 1.5, 1.45), vec3(1.35, 0.72, 1.5), smoothstep(0.15, 0.95, nv)); }
