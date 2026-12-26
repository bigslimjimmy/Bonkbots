shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// mode 0: rivers and pools. mode 1: falling water (UV.x across 0..1, UV.y metres down).
uniform int mode = 0; uniform vec3 shallow : source_color = vec3(0.45, 0.8, 0.75); uniform vec3 deep : source_color = vec3(0.06, 0.28, 0.32);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float gap(vec2 suv, mat4 ip, float z) { float dz = texture(depth_tex, suv).r; vec4 q = ip * vec4(suv * 2.0 - 1.0, dz, 1.0); return max(0.0, z - q.z / q.w); }
void fragment() {
	if (mode == 0) {
		float w = gap(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z) * clamp(abs(dot(VIEW, NORMAL)) * 1.6, 0.25, 1.0);
		float t = TIME * 0.5; vec2 a = wp.xz * 0.55 + vec2(t * 0.6, t * 0.2), b = wp.xz * 1.7 - vec2(t * 0.5, -t * 0.8); vec2 n = vec2(tnoise(vec3(a, t)) - tnoise(vec3(a + vec2(0.25, 0.0), t)), tnoise(vec3(a, t)) - tnoise(vec3(a + vec2(0.0, 0.25), t))) + 0.6 * vec2(tnoise(vec3(b, t)) - tnoise(vec3(b + vec2(0.2, 0.0), t)), tnoise(vec3(b, t)) - tnoise(vec3(b + vec2(0.0, 0.2), t)));
		float far = 1.0 / (1.0 + length(VERTEX) * 0.03); NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.9 * far, 1.0, n.y * 0.9 * far)), 0.0)).xyz);
		float foam = smoothstep(0.30, 0.05, w + (tnoise(vec3(wp.xz * 2.2, t)) - 0.5) * 0.30); ALBEDO = mix(mix(shallow * 0.55, deep, smoothstep(0.05, 1.1, w)), vec3(0.92, 0.95, 0.92), foam * 0.75);
		ALPHA = clamp(smoothstep(0.0, 0.10, w) * (0.30 + w * 0.42 + foam * 0.4), 0.0, 0.93); ROUGHNESS = 0.16 + foam * 0.5; SPECULAR = 0.35;
	} else {
		float y = UV.y - TIME * 7.0; float s = tnoise(vec3(UV.x * 26.0, y * 0.22, 1.0)) * 0.55 + tnoise(vec3(UV.x * 60.0, y * 0.55, 5.0)) * 0.45; float ed = smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x) + (tnoise(vec3(y * 0.12, UV.x * 4.0, 2.0)) - 0.5) * 0.14);
		ALBEDO = mix(shallow * 0.55, vec3(0.62, 0.68, 0.70), smoothstep(0.32, 0.80, s)); ALPHA = ed * clamp(0.45 + s * 0.8, 0.0, 0.96) * COLOR.a; ROUGHNESS = 0.6; NORMAL = normalize(NORMAL + vec3((s - 0.5) * 0.7, 0.0, 0.0)); BACKLIGHT = vec3(0.12);
	}
}
