shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
// mode 0: rivers and pools. mode 1: falling water (UV.x across 0..1, UV.y metres down, UV2 how steep and how many seconds on its way, COLOR.r a tenth of the width).
uniform float still = 0.0; uniform int mode = 0; uniform vec3 shallow : source_color = vec3(0.45, 0.8, 0.75); uniform vec3 deep : source_color = vec3(0.06, 0.28, 0.32);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float gap(vec2 suv, mat4 ip, float z) { float dz = texture(depth_tex, suv).r; vec4 q = ip * vec4(suv * 2.0 - 1.0, dz, 1.0); return max(0.0, z - q.z / q.w); }
void fragment() {
	if (mode == 0) {
		float w = gap(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z) * clamp(abs(dot(VIEW, NORMAL)) * 1.6, 0.25, 1.0);
		float t = TIME * 0.5; vec2 a = wp.xz * 0.55 + vec2(t * 0.6, t * 0.2), b = wp.xz * 1.7 - vec2(t * 0.5, -t * 0.8); vec2 n = vec2(tnoise(vec3(a, t)) - tnoise(vec3(a + vec2(0.25, 0.0), t)), tnoise(vec3(a, t)) - tnoise(vec3(a + vec2(0.0, 0.25), t))) + 0.6 * vec2(tnoise(vec3(b, t)) - tnoise(vec3(b + vec2(0.2, 0.0), t)), tnoise(vec3(b, t)) - tnoise(vec3(b + vec2(0.0, 0.2), t)));
		vec2 e = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * wp.xz * 10.5 + vec2(-t * 2.4, t * 1.6); float e0 = tnoise(vec3(e, t * 1.6)); n = n * 0.72 + (0.95 / (1.0 + length(VERTEX) * 0.06)) * vec2(e0 - tnoise(vec3(e + vec2(0.35, 0.0), t * 1.6)), e0 - tnoise(vec3(e + vec2(0.0, 0.35), t * 1.6))); // fine ripples break the sun into sparks
		n *= 1.0 - 0.62 * still; float far = 1.0 / (1.0 + length(VERTEX) * 0.03); NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.9 * far, 1.0, n.y * 0.9 * far)), 0.0)).xyz);
		float froth = tnoise(vec3(wp.xz * 3.4, t)) * 0.6 + tnoise(vec3(wp.xz * 9.0 + 3.0, t * 1.4)) * 0.4; float foam = smoothstep(0.16, 0.02, w + (froth - 0.35) * 0.34) * smoothstep(0.30, 0.62, froth + 0.12); ALBEDO = mix(mix(shallow * 0.55, deep, smoothstep(0.05, 1.1, w)), vec3(0.74, 0.77, 0.72), foam * 0.7);
		ALPHA = clamp(smoothstep(0.0, 0.10, w) * (0.30 + w * 0.42 + foam * 0.4), 0.0, 0.93); ROUGHNESS = 0.20 + 0.10 * (1.0 - far) + foam * 0.5; SPECULAR = mix(0.16, 0.55, still); ROUGHNESS = mix(ROUGHNESS, 0.07 + foam * 0.5, still); ALPHA = mix(ALPHA, clamp(smoothstep(0.0, 0.10, w) * (0.62 + w * 0.40 + foam * 0.4), 0.0, 0.97), still);
	} else {
		float drop = UV2.x, x = UV.x * COLOR.r * 10.0; float y = (UV2.y - mod(TIME, 600.0)) * 7.0; float away = length(VERTEX); // carried along by the water, faster where it falls
		float fine = tnoise(vec3(x * 7.0, y * 0.34, 5.0)), s = tnoise(vec3(x * 2.6, y * 0.13, 1.0)) * 0.55 + mix(fine, 0.5, smoothstep(30.0, 90.0, away)) * 0.45; float ed = smoothstep(0.02, 0.34, min(UV.x, 1.0 - UV.x) + (tnoise(vec3(y * 0.12, UV.x * 4.0, 2.0)) - 0.5) * 0.14);
		float white = smoothstep(mix(0.60, 0.26, drop), mix(0.85, 0.66, drop), s); ALBEDO = mix(mix(deep, shallow, 0.45) * mix(0.55, 0.85, drop), vec3(0.50, 0.56, 0.58) * (0.70 + 0.5 * s), white); float veil = tnoise(vec3(UV.x * 9.0, y * 0.05, 9.0)); ALPHA = ed * clamp(mix(0.22, 0.10 + 0.55 * smoothstep(0.25, 0.60, veil), drop) + s * mix(0.5, 0.75, drop), 0.0, 0.92) * COLOR.a; ROUGHNESS = mix(0.25, 0.6, drop); NORMAL = normalize(NORMAL + vec3((s - 0.5) * 0.7, 0.0, 0.0)); BACKLIGHT = vec3(0.12);
	}
}
