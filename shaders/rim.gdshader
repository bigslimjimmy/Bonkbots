shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_add, depth_draw_never, cull_front;
// The thread of air along the edge of a world, seen from outside. Drawn on a slightly larger ball, from its far side.
uniform vec3 mid = vec3(0.0); uniform float R = 3000.0; uniform vec3 rim : source_color = vec3(0.45, 0.65, 1.0); uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0); uniform vec3 sun_col = vec3(1.0); uniform float thick = 16.0;
varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec3 eye = CAMERA_POSITION_WORLD, v = normalize(wp - eye), o = mid - eye; float t = dot(o, v); vec3 p = eye + v * t; float h = distance(p, mid) - R, day = smoothstep(-0.20, 0.35, dot(normalize(p - mid), sun_dir));
	ALBEDO = (h > -thick && t > 0.0 ? 1.0 : 0.0) * mix(rim, vec3(1.0, 0.62, 0.38), 0.55 * (1.0 - day)) * sun_col * day * exp(-max(h, 0.0) / thick) * (0.42 + 1.6 * pow(max(dot(v, sun_dir), 0.0), 12.0)); }
