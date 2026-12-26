shader_type spatial;
render_mode skip_vertex_transform;
// Spent cases: thrown, tumbling, one bounce, then they lie there. Written once, like the puffs.
// Instance: x axis speed, y axis (length, thickness, spin), z axis pull. INSTANCE_CUSTOM: born, lives, height above the ground, its own number.
uniform float now = 0.0; varying vec3 paint;
mat3 turn(vec3 a, float t) { float c = cos(t), s = sin(t), k = 1.0 - c; return mat3(vec3(a.x * a.x * k + c, a.x * a.y * k + a.z * s, a.x * a.z * k - a.y * s), vec3(a.x * a.y * k - a.z * s, a.y * a.y * k + c, a.y * a.z * k + a.x * s), vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, a.z * a.z * k + c)); }
void vertex() {
	float t = now - INSTANCE_CUSTOM.x, life = INSTANCE_CUSTOM.y; paint = COLOR.rgb;
	if (t < 0.0 || t >= life) { VERTEX = vec3(0.0); }
	else {
		vec3 v = MODEL_MATRIX[0].xyz, s = MODEL_MATRIX[1].xyz, g = MODEL_MATRIX[2].xyz; float gl = max(length(g), 0.1), h = INSTANCE_CUSTOM.z, r = INSTANCE_CUSTOM.w; vec3 n = -g / gl; float vy = dot(v, n);
		float hit = (vy + sqrt(max(vy * vy + 2.0 * gl * h, 0.0))) / gl, up1 = (gl * hit - vy) * 0.32, fly2 = 2.0 * up1 / gl; vec3 flat_ = v - n * vy; float t1 = min(t, hit), t2 = clamp(t - hit, 0.0, fly2);
		vec3 p = flat_ * (t1 + t2 * 0.45) + n * (vy * t1 - 0.5 * gl * t1 * t1 + up1 * t2 - 0.5 * gl * t2 * t2); float lie = smoothstep(0.0, 1.0, (t - hit) / max(fly2, 0.01));
		vec3 ax = normalize(vec3(r - 0.5, fract(r * 7.1) - 0.5, fract(r * 13.3) - 0.5) + 0.01); mat3 R = turn(ax, s.z * (t1 + t2 * 0.6)); vec3 x = normalize(cross(n, vec3(cos(r * 40.0), 0.3, sin(r * 40.0)))); mat3 F = mat3(n, x, cross(n, x));
		vec3 q = VERTEX * vec3(s.y, s.x, s.y); vec3 w = mix(R * q, F * q, lie), nn = normalize(mix(R * NORMAL, F * NORMAL, lie)); VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p + n * s.y * lie + w * smoothstep(life, life - 0.4, t), 1.0)).xyz; NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	}
}
void fragment() { ALBEDO = paint; METALLIC = 0.9; ROUGHNESS = 0.30; }
