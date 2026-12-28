shader_type spatial;
// Energy barrier: hexagons, a bright line where it meets the world, and a ripple where something hit it.
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.25, 0.75, 1.0);
uniform float power : hint_range(0.0, 4.0) = 1.0;
instance uniform vec3 hit_at = vec3(0.0);        // in the barrier's own space
instance uniform float hit_age = 9.0;            // seconds since the last hit
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 here;

void vertex() { here = VERTEX; }

float hexes(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return max(dot(g, normalize(s)), g.x);  // 0.5 on the border of a cell
}

void fragment() {
	float d = hexes(here.xy * 5.0);
	float line = smoothstep(0.44, 0.49, d);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.5);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float touch = 1.0 - smoothstep(0.0, 0.35, VERTEX.z - v.z / v.w);
	float r = distance(here, hit_at);
	float wave = exp(-abs(r - hit_age * 4.0) * 5.0) * exp(-hit_age * 3.0) * 4.0;
	float scan = 0.85 + 0.15 * sin(here.y * 40.0 - TIME * 6.0);
	ALBEDO = colour * power * (0.035 + line * (0.10 + wave) + rim * 0.35 + touch * 0.9 + wave * 0.25) * scan;
}
