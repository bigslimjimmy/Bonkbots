shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "lib.gdshaderinc"
// Everything the energy weapons throw. Alpha 0 adds light, alpha 1 covers what is behind it.
// 0 ribbon from the node's origin along its z axis: lightning, beam or helix. 1 ball of plasma. 2 scorch mark. 3 the hole a gravity shot makes.
// 4 the disc that spins round it. 5 the Rupturer's projected sight.
uniform int mode = 0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec4 shape = vec4(0.05, 0.0, 0.0, 0.0); // ribbon: half width, wildness (below zero: radius of a helix), seed
varying float len;
varying vec4 own;
float jag(float f, float s) { float i = floor(f); return mix(hash3(vec3(i, s, 3.0)), hash3(vec3(i + 1.0, s, 3.0)), f - i) * 2.0 - 1.0; }
void vertex() {
	own = INSTANCE_CUSTOM;
	if (mode == 0) {
		vec3 a = MODEL_MATRIX[3].xyz, d = MODEL_MATRIX[2].xyz; len = max(length(d), 0.001); d /= len; float z = VERTEX.z; vec3 p = a + d * len * z;
		vec3 u = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), w = cross(d, u); float s = floor(TIME * 26.0) + shape.z * 17.0;
		if (shape.y > 0.0) { float f = z * clamp(len * 1.7, 4.0, 22.0); p += (u * jag(f, s) + w * jag(f, s + 5.3)) * shape.y * min(1.0, min(z, 1.0 - z) * 7.0); }
		if (shape.y < 0.0) { float t = z * len * 1.9 - TIME * 11.0 + shape.z; p += (u * cos(t) + w * sin(t)) * -shape.y * min(1.0, z * len * 0.6); }
		float wide = max(shape.x * mix(0.3, 1.0, smoothstep(0.0, 2.2, z * len)), distance(CAMERA_POSITION_WORLD, p) * 0.0016);
		p += normalize(cross(d, CAMERA_POSITION_WORLD - p)) * VERTEX.x * wide; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	}
}
void fragment() {
	vec3 c = tint.rgb; float a = tint.a; ALPHA = 0.0;
	if (mode == 0) {
		float x = abs(UV.x * 2.0 - 1.0), n = vnoise(vec3(UV.y * len * 2.6 - TIME * 14.0, x * 2.0, shape.z)); float ends = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.985, UV.y);
		ALBEDO = (c * pow(1.0 - x, 2.0) * (0.55 + 0.6 * n) + (c * 0.35 + 0.65) * smoothstep(0.42, 0.12, x) * (0.8 + 0.4 * n)) * a * ends * 1.7;
	} else if (mode == 1) {
		float f = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), n = vnoise(NORMAL * 3.4 + vec3(0.0, TIME * 3.0, TIME * 2.0));
		ALBEDO = (c * (pow(1.0 - f, 1.6) * 0.9 + 0.35 * n) + (c * 0.3 + 0.7) * pow(f, 3.0) * (0.35 + 0.9 * n)) * a;
	} else if (mode == 2) {
		vec2 p = UV * 2.0 - 1.0; float r = length(p), age = own.x, n = vnoise(vec3(p * 3.0 + own.y * 19.0, own.y * 7.0)) * 0.7 + vnoise(vec3(p * 9.0, own.y * 31.0)) * 0.3; float d = r + (n - 0.5) * 0.55;
		float soot = smoothstep(0.95, 0.35, d) * smoothstep(1.0, 0.72, age) * 0.82, hot = smoothstep(0.62, 0.05, d + age * 1.9 - 0.12);
		ALPHA = soot; ALBEDO = vec3(0.018, 0.014, 0.012) * soot + (vec3(1.0, 0.20, 0.03) * hot * 2.6 + vec3(1.0, 0.75, 0.35) * pow(hot, 4.0) * 2.4);
	} else if (mode == 3) {
		if (!FRONT_FACING) { discard; }
		float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0), n = vnoise(NORMAL * 5.0 + vec3(TIME * 2.0, 0.0, 0.0)); float hole = smoothstep(0.30, 0.52, f);
		ALPHA = hole * a; ALBEDO = (c * pow(1.0 - f, 2.0) * smoothstep(0.02, 0.22, f) * 2.2 + vec3(1.0, 0.72, 0.42) * smoothstep(0.16, 0.0, abs(f - 0.42)) * (0.8 + n)) * a;
	} else if (mode == 4) {
		vec2 p = UV * 2.0 - 1.0; float r = length(p), t = atan(p.y, p.x), l = log(max(r, 0.02)); float arms = 0.5 + 0.5 * sin(t * 3.0 + l * 8.0 + TIME * 13.0); arms *= 0.55 + 0.45 * sin(t * 5.0 + l * 15.0 + TIME * 21.0);
		float body = smoothstep(1.0, 0.55, r) * smoothstep(0.10, 0.20, r); ALBEDO = mix(vec3(1.0, 0.62, 0.28), c, smoothstep(0.16, 0.55, r)) * body * (0.16 + arms) * a * (0.35 + 0.65 * smoothstep(0.7, 0.2, r)) * 1.5;
	} else {
		vec2 p = UV * 2.0 - 1.0, q = abs(p); float r = length(p), w = fwidth(r) * 1.2 + 0.012; float m = smoothstep(w, 0.0, abs(r - 0.52)) + smoothstep(w, 0.0, abs(r - 0.30)) * step(0.1, abs(p.x * p.y) / max(r * r, 0.001));
		m += smoothstep(w, 0.0, min(q.x, q.y)) * step(0.62, r) * step(r, 0.92) + smoothstep(w * 1.5, 0.0, abs(max(q.x, q.y) - 0.94)) * step(0.62, min(q.x, q.y)); m += smoothstep(0.09, 0.05, r);
		ALBEDO = c * (m * 1.5 + 0.10 + 0.05 * sin(UV.y * 70.0 - TIME * 9.0)) * a * (0.88 + 0.12 * sin(TIME * 47.0)) * smoothstep(1.0, 0.94, max(q.x, q.y));
	}
}
