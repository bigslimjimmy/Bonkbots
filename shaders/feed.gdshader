shader_type canvas_item;
// The pilot's remote video link: clean normally, breaks up with damage or stun.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float glitch = 0.0; uniform float dead = 0.0; uniform float emf = 0.0;
uniform float zoom = 0.0; uniform float hurt = 0.0; uniform float flare = 0.0; uniform vec2 sun = vec2(0.5); uniform vec3 sun_col : source_color = vec3(1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(TIME * 24.0);
	float row = floor(uv.y * 40.0);
	uv.x += (h(vec2(row, t)) - 0.5) * 0.09 * glitch * step(0.7, h(vec2(row + 3.0, t)));
	float ca = 0.0004 + 0.012 * glitch;
	vec3 c = vec3(textureLod(screen, uv + vec2(ca, 0.0), 0.0).r, textureLod(screen, uv, 0.0).g, textureLod(screen, uv - vec2(ca, 0.0), 0.0).b);
	vec2 v = SCREEN_UV - 0.5;
	c *= 1.0 - dot(v, v) * 0.42;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.94); c = c * (1.0 - 0.050 * vec3(0.80, 0.86, 1.0)) + 0.050 * vec3(0.80, 0.86, 1.0) * (1.0 - c) * (1.0 - c); // a lens in sunlight never shows true black
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (zoom > 0.01) { float rr = length(v * vec2(asp, 1.0)); c = mix(c, c * mix(1.0, 0.42, smoothstep(0.42, 0.80, rr)), zoom); } // optic: a clear middle, a dim edge
	c = mix(c, c * vec3(1.0, 0.35, 0.3), hurt * smoothstep(0.12, 0.5, dot(v, v)) * (0.6 + 0.25 * sin(TIME * 6.0)));
	if (flare > 0.01) { // streak, ghosts and a halo along the line through the middle of the lens
		vec2 s = sun - 0.5, p = (SCREEN_UV - sun) * vec2(asp, 1.0); float d = length(p); vec3 f = sun_col * (0.10 / (1.0 + d * d * 38.0) + 0.20 * exp(-abs(p.y) * 95.0) * exp(-abs(p.x) * 2.4));
		for (int i = 0; i < 5; i++) { float k = float[](0.45, -0.25, -0.6, -0.95, -1.35)[i]; float sz = float[](0.030, 0.050, 0.022, 0.085, 0.13)[i]; float g = length((SCREEN_UV - 0.5 - s * k) * vec2(asp, 1.0)); f += vec3[](vec3(0.5, 0.9, 1.0), vec3(1.0, 0.7, 0.4), vec3(0.6, 1.0, 0.6), vec3(0.8, 0.5, 1.0), vec3(0.4, 0.7, 1.0))[i] * (smoothstep(sz, sz * 0.86, g) * 0.028 + smoothstep(sz * 0.10, 0.0, abs(g - sz)) * 0.022); }
		c += f * flare; }
	float st = h(floor(SCREEN_UV * vec2(320.0, 200.0)) + t);
	c = mix(c, vec3(st) * 0.5, clamp(glitch * 0.35, 0.0, 0.6));
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(c, vec3(l * 0.35, l * 0.7, l) * 0.9 + vec3(0.0, 0.012, 0.03), emf * 0.6 * (1.0 - smoothstep(0.75, 1.0, c.b)));
	c = mix(c, vec3(l) * vec3(1.0, 0.75, 0.7) * 0.6, dead * 0.8);
	COLOR = vec4(c, 1.0);
}
