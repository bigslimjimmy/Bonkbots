shader_type canvas_item;
// The pilot's remote video link, seen through a clear visor: clean normally, breaks up with damage or stun.
// The glass has no frame. One knows it is there because it bends the picture a little at the rim and catches the light.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float glitch = 0.0; uniform float dead = 0.0; uniform float emf = 0.0;
uniform vec3 tint : source_color = vec3(1.0); uniform float wear = 0.0; // the visor's colour, and how far gone the robot is
uniform float crt = 0.0; // the old screen: 0 off, 1 on
uniform vec2 look = vec2(0.0); // which way the robot faces: what the glass reflects slides past as it turns
uniform float zoom = 0.0; uniform float hurt = 0.0; uniform float flare = 0.0; uniform vec2 sun = vec2(0.5); uniform vec3 sun_col : source_color = vec3(1.0);
uniform float rays = 0.0; // light falling past things in front of the sun
uniform vec3 shade : source_color = vec3(0.30, 0.45, 0.62); uniform vec3 light : source_color = vec3(1.0, 0.88, 0.70); // what the dark and the bright parts of the picture lean towards
varying flat float t; varying flat float bad; varying flat float dark; varying flat float lift; varying flat vec3 tn; // the same for the whole picture, so worked out once
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
// What a tube does to the picture. First the steps along edges are blended away, then every point is mixed with what is round it and about as
// bright, which rounds off flat faces and leaves outlines alone; last, bright things bleed into the glass.
vec3 tube(vec2 uv, vec2 px, float split) {
	vec3 m = vec3(textureLod(screen, uv + vec2(split, 0.0), 0.0).r, textureLod(screen, uv, 0.0).g, textureLod(screen, uv - vec2(split, 0.0), 0.0).b);
	float lm = lum(m), a = lum(textureLod(screen, uv + px * vec2(-1.0, -1.0), 0.0).rgb), b = lum(textureLod(screen, uv + px * vec2(1.0, -1.0), 0.0).rgb), c = lum(textureLod(screen, uv + px * vec2(-1.0, 1.0), 0.0).rgb), d = lum(textureLod(screen, uv + px, 0.0).rgb);
	float lo = min(lm, min(min(a, b), min(c, d))), hi = max(lm, max(max(a, b), max(c, d)));
	if (hi - lo > 0.045) { vec2 dir = vec2((c + d) - (a + b), (a + c) - (b + d)); dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + max((a + b + c + d) * 0.03, 0.008)), -7.0, 7.0) * px;
		vec3 s = 0.5 * (textureLod(screen, uv - dir * 0.1667, 0.0).rgb + textureLod(screen, uv + dir * 0.1667, 0.0).rgb), w = s * 0.5 + 0.25 * (textureLod(screen, uv - dir * 0.5, 0.0).rgb + textureLod(screen, uv + dir * 0.5, 0.0).rgb); float l = lum(w); m = l < lo || l > hi ? s : w; lm = lum(m); }
	vec3 sum = m * 2.0, all = vec3(0.0); float n = 2.0; vec3 far = vec3(0.0);
	for (int i = 0; i < 8; i++) { float g = float(i) * 0.7854 + 0.39; vec2 o = vec2(cos(g), sin(g)); vec3 q = textureLod(screen, uv + o * px * vec2(3.1, 2.4), 0.0).rgb; float e = lum(q) - lm, k = exp(-e * e * 300.0); sum += q * k; n += k; all += q; if (i % 2 == 0) far += max(textureLod(screen, uv + o * px * 9.5, 0.0).rgb - 0.62, 0.0); }
	return max(sum / n + (m - all * 0.125) * 0.42, 0.0) + far * 0.12; // flat faces smooth, edges crisp
}
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void vertex() {
	t = floor(TIME * 24.0); bad = wear * step(1.0 - 0.5 * wear, h(vec2(floor(TIME * 2.1), 7.0)));
	float beat = pow(0.5 + 0.5 * sin(TIME * mix(3.0, 7.5, hurt)), 3.0); tn = mix(tint, vec3(1.0, 0.16, 0.08), smoothstep(0.15, 0.75, hurt)); // the visor's tint, gathering at the edge and turning red
	float red = smoothstep(0.10, 0.80, hurt); lift = 0.018 + 0.10 * red * beat + 0.12 * glitch; dark = 0.30 + 0.58 * red;
}
void fragment() {
	vec2 uv = SCREEN_UV, v = SCREEN_UV - 0.5; float edge = dot(v, v), rim = smoothstep(0.17, 0.50, edge); uv -= v * rim * rim * (0.030 + 0.034 * crt); // curved glass
	if (glitch > 0.0) { float row = floor(uv.y * 40.0); uv.x += (h(vec2(row, t)) - 0.5) * 0.09 * glitch * step(0.7, h(vec2(row + 3.0, t))); }
	if (bad + glitch > 0.0) { vec2 blk = floor(uv * vec2(40.0, 25.0)); // the picture itself loses blocks when the robot is nearly gone
		uv += (vec2(h(blk + t), h(blk + t + 5.0)) - 0.5) * 0.07 * step(1.0 - 0.10 * bad - 0.10 * glitch, h(blk * 1.7 + t)); }
	float ca = 0.0004 + 0.0011 * rim + 0.012 * glitch + 0.0016 * bad;
	vec3 c = crt > 0.0 ? tube(uv, SCREEN_PIXEL_SIZE, ca + 0.0003) : vec3(textureLod(screen, uv + vec2(ca, 0.0), 0.0).r, textureLod(screen, uv, 0.0).g, textureLod(screen, uv - vec2(ca, 0.0), 0.0).b);
	c *= 1.0 - edge * 0.10;
	if (rays > 0.01) { // shafts: what is bright on the way to the sun reaches out from there, broken up so that no steps show
		vec2 go = (sun - SCREEN_UV) * 0.075; float j = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))), w = 1.0; vec3 ray = vec3(0.0);
		for (int i = 0; i < 9; i++) { ray += max(textureLod(screen, SCREEN_UV + go * (float(i) + j), 0.0).rgb - 0.70, 0.0) * w; w *= 0.93; }
		vec2 p = (SCREEN_UV - sun) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0); ray /= 1.0 + lum(ray) * 0.55; c += ray * sun_col * rays * 0.27 / (1.0 + dot(p, p) * 2.2) * (1.0 - 0.75 * lum(c)); }
	{ float l = lum(c), dk = (1.0 - l) * (1.0 - l), hi = smoothstep(0.35, 1.0, l); c = mix(vec3(l), c, 1.10 - 0.16 * hi); // richer in the middle, and the ends lean apart
		c += (shade - lum(shade)) * dk * 0.095 + (light - lum(light)) * hi * 0.16 * l; c = mix(c, c * c * (3.0 - 2.0 * c), 0.16); c = max(c, 0.0) * 0.985 + 0.015 * vec3(0.80, 0.86, 1.0); }
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (zoom > 0.01) { float rr = length(v * vec2(asp, 1.0)); c = mix(c, c * mix(1.0, 0.42, smoothstep(0.42, 0.80, rr)), zoom); } // optic: a clear middle, a dim edge
	c = mix(c, c * mix(vec3(0.55), tn * 1.05, 0.86) * 0.80 + tn * lift, rim * dark); c += tn * 0.018 * rim * step(2.0, mod(FRAGCOORD.y, 3.0));
	{ // two soft bands of reflected light that follow the curve, and none of it in the middle
		float q = v.y + v.x * v.x * 0.55 - v.x * 0.22; float a = smoothstep(0.075, 0.0, abs(q + 0.43 + 0.05 * sin(look.x * 2.0 + look.y))) + 0.55 * smoothstep(0.022, 0.0, abs(q + 0.31 + 0.05 * sin(look.x * 2.0 + look.y)));
		float b = smoothstep(0.060, 0.0, abs(v.x * 0.9 - v.y * 0.35 + 0.52 * sign(v.x + 0.001) * -1.0 + 0.03 * sin(look.x * 2.0 + 1.0))) * smoothstep(0.10, 0.30, abs(v.x));
		c += mix(vec3(1.0), tn, 0.45) * (a * 0.050 + b * 0.022) * (0.55 + 0.45 * sin(v.x * 3.1 + look.x)) * smoothstep(0.06, 0.22, edge); }
	if (flare > 0.01) { // streak, ghosts and a halo along the line through the middle of the lens
		vec2 s = sun - 0.5, p = (SCREEN_UV - sun) * vec2(asp, 1.0); float d = length(p); vec3 f = sun_col * (0.10 / (1.0 + d * d * 38.0) + 0.20 * exp(-abs(p.y) * 95.0) * exp(-abs(p.x) * 2.4));
		for (int i = 0; i < 5; i++) { float k = float[](0.45, -0.25, -0.6, -0.95, -1.35)[i]; float sz = float[](0.030, 0.050, 0.022, 0.085, 0.13)[i]; float g = length((SCREEN_UV - 0.5 - s * k) * vec2(asp, 1.0)); f += vec3[](vec3(0.5, 0.9, 1.0), vec3(1.0, 0.7, 0.4), vec3(0.6, 1.0, 0.6), vec3(0.8, 0.5, 1.0), vec3(0.4, 0.7, 1.0))[i] * (smoothstep(sz, sz * 0.86, g) * 0.028 + smoothstep(sz * 0.10, 0.0, abs(g - sz)) * 0.022); }
		c += f * flare; }
	if (glitch > 0.0) c = mix(c, vec3(h(floor(SCREEN_UV * vec2(320.0, 200.0)) + t)) * 0.5, clamp(glitch * 0.35, 0.0, 0.6));
	if (emf + dead > 0.0) { float l = dot(c, vec3(0.3, 0.6, 0.1)); float hi = max(c.r, max(c.g, c.b)); float lit = smoothstep(0.72, 0.90, hi) * smoothstep(0.30, 0.50, hi - min(c.r, min(c.g, c.b))); // what glows keeps its colour: sights and outlined enemies
		c = mix(c, vec3(l * 0.35, l * 0.7, l) * 0.9 + vec3(0.0, 0.012, 0.03), emf * 0.6 * (1.0 - smoothstep(0.75, 1.0, c.b)) * (1.0 - lit));
		c = mix(c, vec3(l) * vec3(1.0, 0.75, 0.7) * 0.6, dead * 0.8); }
	if (crt > 0.0) { c = clamp(c, 0.0, 1.0); c = mix(c, c * c * (3.0 - 2.0 * c), 0.10 * crt); // a tube has deep blacks and rich colours
		// beam and grille: dark between the lines, less so where it is bright; three stripes of phosphor; a slow shimmer
		float l = clamp(lum(c) * 1.25, 0.0, 1.0), row = mod(FRAGCOORD.y, 3.0), beam = row < 1.0 ? mix(0.90, 1.0, l) : (row < 2.0 ? 1.0 : mix(0.62, 0.90, l)); vec3 grille = mix(vec3(0.955), vec3(1.05), step(abs(vec3(0.5, 1.5, 2.5) - mod(FRAGCOORD.x, 3.0)), vec3(0.6)));
		c = c * mix(vec3(1.0), beam * grille * mix(1.17, 1.01, l) * (1.0 + 0.010 * sin(TIME * 2.1 + SCREEN_UV.y * 5.0)), crt) + (h(floor(FRAGCOORD.xy * 0.5) + t) - 0.5) * 0.014 * crt; c *= 1.0 - 0.16 * crt * smoothstep(0.24, 0.50, edge); }
	COLOR = vec4(c, 1.0);
}
