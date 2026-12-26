shader_type canvas_item;
// The pilot's remote video link: clean normally, breaks up with damage or stun.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float glitch = 0.0; uniform float dead = 0.0; uniform float emf = 0.0;
uniform vec3 tint : source_color = vec3(1.0); uniform float wear = 0.0; // the visor's colour, and how far gone the robot is
uniform float zoom = 0.0; uniform float hurt = 0.0; uniform float flare = 0.0; uniform vec2 sun = vec2(0.5); uniform vec3 sun_col : source_color = vec3(1.0);
varying flat float t; varying flat float bad; varying flat float dark; varying flat float lift; varying flat vec3 tn; // the same for the whole picture, so worked out once
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void vertex() {
	t = floor(TIME * 24.0); bad = wear * step(1.0 - 0.5 * wear, h(vec2(floor(TIME * 2.1), 7.0)));
	float beat = pow(0.5 + 0.5 * sin(TIME * mix(3.0, 7.5, hurt)), 3.0); tn = mix(tint, vec3(1.0, 0.16, 0.08), smoothstep(0.15, 0.75, hurt)); // the visor's tint, gathering at the edge and turning red
	lift = 0.022 + 0.09 * hurt * beat + 0.12 * glitch; dark = mix(0.80, 0.90, hurt);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	if (glitch > 0.0) { float row = floor(uv.y * 40.0); uv.x += (h(vec2(row, t)) - 0.5) * 0.09 * glitch * step(0.7, h(vec2(row + 3.0, t))); }
	if (bad + glitch > 0.0) { vec2 blk = floor(uv * vec2(40.0, 25.0)); // the picture itself loses blocks when the robot is nearly gone
		uv += (vec2(h(blk + t), h(blk + t + 5.0)) - 0.5) * 0.07 * step(1.0 - 0.10 * bad - 0.10 * glitch, h(blk * 1.7 + t)); }
	float ca = 0.0004 + 0.012 * glitch + 0.0016 * bad;
	vec3 c = vec3(textureLod(screen, uv + vec2(ca, 0.0), 0.0).r, textureLod(screen, uv, 0.0).g, textureLod(screen, uv - vec2(ca, 0.0), 0.0).b);
	vec2 v = SCREEN_UV - 0.5;
	float edge = dot(v, v); c *= 1.0 - edge * 0.16;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.94); c = c * (1.0 - 0.050 * vec3(0.80, 0.86, 1.0)) + 0.050 * vec3(0.80, 0.86, 1.0) * (1.0 - c) * (1.0 - c); // a lens in sunlight never shows true black
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (zoom > 0.01) { float rr = length(v * vec2(asp, 1.0)); c = mix(c, c * mix(1.0, 0.42, smoothstep(0.42, 0.80, rr)), zoom); } // optic: a clear middle, a dim edge
	float rim = smoothstep(0.09, 0.48, edge); c = mix(c, c * mix(vec3(0.55), tn * 1.05, 0.86) * 0.80 + tn * lift, rim * dark); c += tn * 0.018 * rim * step(2.0, mod(FRAGCOORD.y, 3.0));
	if (flare > 0.01) { // streak, ghosts and a halo along the line through the middle of the lens
		vec2 s = sun - 0.5, p = (SCREEN_UV - sun) * vec2(asp, 1.0); float d = length(p); vec3 f = sun_col * (0.10 / (1.0 + d * d * 38.0) + 0.20 * exp(-abs(p.y) * 95.0) * exp(-abs(p.x) * 2.4));
		for (int i = 0; i < 5; i++) { float k = float[](0.45, -0.25, -0.6, -0.95, -1.35)[i]; float sz = float[](0.030, 0.050, 0.022, 0.085, 0.13)[i]; float g = length((SCREEN_UV - 0.5 - s * k) * vec2(asp, 1.0)); f += vec3[](vec3(0.5, 0.9, 1.0), vec3(1.0, 0.7, 0.4), vec3(0.6, 1.0, 0.6), vec3(0.8, 0.5, 1.0), vec3(0.4, 0.7, 1.0))[i] * (smoothstep(sz, sz * 0.86, g) * 0.028 + smoothstep(sz * 0.10, 0.0, abs(g - sz)) * 0.022); }
		c += f * flare; }
	if (glitch > 0.0) c = mix(c, vec3(h(floor(SCREEN_UV * vec2(320.0, 200.0)) + t)) * 0.5, clamp(glitch * 0.35, 0.0, 0.6));
	if (emf + dead > 0.0) { float l = dot(c, vec3(0.3, 0.6, 0.1));
		c = mix(c, vec3(l * 0.35, l * 0.7, l) * 0.9 + vec3(0.0, 0.012, 0.03), emf * 0.6 * (1.0 - smoothstep(0.75, 1.0, c.b)));
		c = mix(c, vec3(l) * vec3(1.0, 0.75, 0.7) * 0.6, dead * 0.8); }
	COLOR = vec4(c, 1.0);
}
