// Robots and weapons: painted parts with plate detail, chipped edges and, for alien enamel, pearl.
instance uniform float finish = 0.0; // material layer used for surface detail
instance uniform float grain = 0.75; // metres per tile
void armor(vec4 C, vec2 mr, vec2 u2, vec3 N, vec3 V, vec3 P, out vec3 col, out float met, out float r, out vec3 nn) {
	vec2 uv = u2 / grain + 0.137; vec4 c = texture(tex_c, vec3(uv, finish)); vec4 n = texture(tex_n, vec3(uv, finish));
	float paint = step(mr.x, 0.4) * step(mr.y, 0.7) * (1.0 - step(0.01, C.a)), lit = step(0.01, C.a); col = C.rgb * mix(1.0, 0.40 + 0.66 * dot(c.rgb, vec3(0.34)), 0.85 * paint);
	// Use: broad fading, oily grime in blotches, runs down the plates, and scratches through to the primer.
	vec3 q = vec3(u2 * 9.0, dot(C.rgb, vec3(3.0))); float fade = vnoise(q * 0.7), grime = smoothstep(0.52, 0.86, vnoise(q * 1.9 + 7.0) * 0.65 + vnoise(q * 6.0) * 0.35), run = smoothstep(0.60, 0.88, vnoise(vec3(u2.x * 60.0, u2.y * 5.0, 2.0)));
	float sc = smoothstep(0.035, 0.0, abs(vnoise(vec3((u2.x + u2.y * 0.6) * 34.0, (u2.y - u2.x * 0.6) * 4.0, 8.0)) - 0.5)) * smoothstep(0.52, 0.72, vnoise(q * 1.2 + 21.0));
	col *= mix(1.0, (0.84 + 0.26 * fade) * (1.0 - 0.42 * grime) * (1.0 - 0.22 * run), 1.0 - lit); col = mix(col, col * 0.35 + vec3(0.20, 0.17, 0.13), sc * paint * 0.8);
	float chip = paint * smoothstep(0.55, 0.85, n.a) * (finish < 0.5 ? 1.0 : 0.35); col = mix(col, vec3(0.34, 0.33, 0.31), chip * 0.8);
	if (abs(finish - 3.0) < 0.5) col = mix(col, pearl(clamp(dot(N, V), 0.0, 1.0), col), paint);
	met = mix(mr.x, 0.9, chip); r = clamp(mr.y * mix(0.75, 1.40, n.b) - 0.04 + 0.22 * grime * (1.0 - lit) + 0.10 * fade * paint, 0.08, 1.0); nn = bump(N, P, uv, (n.xy * 2.0 - 1.0) * 0.8 * (1.0 - lit));
}
