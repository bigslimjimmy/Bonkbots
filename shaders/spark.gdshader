shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;
// Sparks and tracer rounds: each is as long as it moves while a shutter would be open. Written once, like the puffs.
// Instance: x axis speed, y axis (width, shutter seconds, drag), z axis pull. INSTANCE_CUSTOM: born, lives, height above ground where it bounces, its own number.
uniform float now = 0.0;
varying float along; varying float side_; varying flat float heat; varying flat vec3 tint; varying flat float thin;
vec3 at(float t, vec3 v, float dr, vec3 g, vec3 p0, float h) {
	vec3 d = v * (1.0 - exp(-dr * t)) / dr + g * t * t * 0.5; float gl = length(g);
	if (gl > 0.1) { vec3 n = g / gl; float k = dot(d, n); if (k > h) d += n * (h - k) * 1.32; }
	return p0 + d;
}
void vertex() {
	float t = now - INSTANCE_CUSTOM.x, life = INSTANCE_CUSTOM.y; along = 0.0; side_ = 0.0; heat = 0.0; tint = COLOR.rgb; thin = 1.0;
	if (t < 0.0 || t >= life) VERTEX = vec3(0.0);
	else {
		vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz, g = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz; float dr = max(s.z, 0.01);
		vec3 a = (VIEW_MATRIX * vec4(at(t, v, dr, g, o, INSTANCE_CUSTOM.z), 1.0)).xyz, b = (VIEW_MATRIX * vec4(at(max(t - s.y, 0.0), v, dr, g, o, INSTANCE_CUSTOM.z), 1.0)).xyz;
		a.z = min(a.z, -0.06); b.z = min(b.z, -0.06); vec3 m = mix(b, a, VERTEX.y); float w = s.x, least = -m.z * 0.0010; thin = clamp(w / least, 0.25, 1.0); w = max(w, least);
		vec3 d = a - b; float l = length(d); d = l > 1e-4 ? d / l : vec3(0.0, 1.0, 0.0); vec3 n = cross(d, normalize(m)); n = length(n) > 0.02 ? normalize(n) : vec3(1.0, 0.0, 0.0);
		VERTEX = m + n * VERTEX.x * w + d * (VERTEX.y - 0.5) * w; along = 1.0 - UV.y; side_ = UV.x * 2.0 - 1.0; float age = t / life; heat = (1.0 - age * age) * (0.75 + 0.5 * fract(sin(floor(now * 40.0) + INSTANCE_CUSTOM.w * 91.0) * 437.5));
	}
}
void fragment() {
	float x = max(0.0, 1.0 - side_ * side_), y = smoothstep(0.0, 0.7, along) * smoothstep(1.0, 0.93, along); float k = heat * x * y;
	ALBEDO = (tint * k * 2.6 + mix(tint, vec3(1.0), 0.6) * pow(k, 3.0) * 4.0) * thin;
}
