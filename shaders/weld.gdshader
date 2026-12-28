shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Sparks that keep flying for as long as somebody welds. One mesh of quads; UV2 is each one's own two numbers. `on` fades them in and out.
instance uniform float on = 0.0; instance uniform vec4 tint : source_color = vec4(1.0, 0.72, 0.32, 1.0);
varying float live;
float rnd(float x) { return fract(sin(x * 78.233) * 43758.5453); }
void vertex() {
	float rate = 1.5 + 1.3 * UV2.y, c = TIME * rate + UV2.x * 7.0, n = floor(c), t = fract(c) / rate; vec3 h = vec3(rnd(n + UV2.x * 91.0), rnd(n * 1.7 + UV2.y * 57.0), rnd(n * 2.3 + UV2.x * 33.0));
	float a = h.x * 6.2832; vec3 v = vec3(cos(a) * (0.7 + 2.0 * h.y), 0.6 + 2.6 * h.z, sin(a) * (0.7 + 2.0 * h.y)); float end = t + 0.030;
	vec3 o = MODEL_MATRIX[3].xyz, p0 = o + v * t + vec3(0.0, -4.9, 0.0) * t * t, p1 = o + v * end + vec3(0.0, -4.9, 0.0) * end * end;
	vec3 e0 = (VIEW_MATRIX * vec4(p0, 1.0)).xyz, e1 = (VIEW_MATRIX * vec4(p1, 1.0)).xyz; vec2 d = normalize(e1.xy - e0.xy + vec2(1e-5, 0.0)); vec3 e = mix(e0, e1, UV.y); e.xy += vec2(-d.y, d.x) * (UV.x - 0.5) * 0.014 * (1.0 + -e.z * 0.05);
	live = on * smoothstep(1.0, 0.45, fract(c)); if (on < 0.01) e = vec3(0.0); VERTEX = e; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { ALBEDO = mix(tint.rgb, vec3(1.0, 0.95, 0.85), UV.y * live) * live * 3.0; }
