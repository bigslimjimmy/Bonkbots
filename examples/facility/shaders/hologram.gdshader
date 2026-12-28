shader_type spatial;
// A projected figure: scan lines, a rolling band, now and then a tear.
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.35, 0.95, 0.85);
uniform float power = 1.2;
varying vec3 world;

float rnd(float x) { return fract(sin(x * 91.7) * 43758.5); }

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float slice = floor(world.y * 24.0);
	float t = floor(TIME * 9.0);
	float tear = step(0.985, rnd(slice * 0.37 + t));
	VERTEX.x += tear * (rnd(t + slice) - 0.5) * 0.25;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float lines = 0.55 + 0.45 * sin(world.y * 320.0);
	float band = smoothstep(0.96, 1.0, sin(world.y * 2.2 - TIME * 1.7));
	float flick = 0.88 + 0.12 * rnd(floor(TIME * 24.0));
	ALBEDO = colour * power * flick * (0.10 + edge * 0.8) * lines + colour * band * 0.5;
}
