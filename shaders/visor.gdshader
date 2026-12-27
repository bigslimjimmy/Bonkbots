shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The glass the read-outs are drawn on. Whole, they only glow a little; the more the robot is damaged the more they tear, split,
// flicker and drop out. The middle, where one aims, is spared.
// What is the same for the whole glass is worked out once, in vertex(); the damage is only worked out when there is some; empty glass ends early.
uniform sampler2D glass : hint_screen_texture, repeat_disable, filter_linear;
uniform float wear = 0.0; // how far gone the robot is, 0 to 1
uniform float hit = 0.0;  // just been hit, or jammed
uniform float crt = 0.0;  // an old screen: heavier scan lines, more light spilled
uniform vec3 tint : source_color = vec3(1.0);
varying flat float t; varying flat float amount; varying flat float roll; varying flat float drift; varying flat float dip; varying flat vec3 spill;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
void vertex() {
	float now = mod(TIME, 1000.0); t = floor(now * 17.0);
	float bad = step(1.0 - 0.46 * wear, h(vec2(floor(now * 2.1), 7.0))) * step(0.36, h(vec2(t, 11.0))); // some half seconds are bad, and even those come and go: it can always be read a moment later
	amount = clamp(hit * 0.85 + wear * (0.06 + 0.80 * bad), 0.0, 1.0);
	roll = fract(now * 0.21); drift = h(vec2(t, 3.0)); dip = step(1.0 - 0.13 * wear - 0.20 * hit, h(vec2(floor(now * 9.0), 1.0))); spill = (0.085 + 0.035 * crt) * mix(vec3(1.0), tint, 0.6);
}
void fragment() {
	vec2 uv = SCREEN_UV, px = SCREEN_PIXEL_SIZE; float mid = 0.0, k = 0.0, junk = 0.0, ca = px.x * 0.5; bool worn = wear + hit > 0.0;
	if (worn) {
		mid = smoothstep(0.10, 0.24, length((uv - 0.5) * vec2(px.y / px.x, 1.0))); k = mid * amount;
		// tearing, in broad and in thin strips, and a bar that rolls down the glass
		float a = floor(uv.y * 19.0), b = floor(uv.y * 110.0);
		uv.x += (h(vec2(a, t)) - 0.5) * 0.11 * k * step(1.0 - 0.34 * k, h(vec2(a + 31.0, t)));
		uv.x += (h(vec2(b, t + 9.0)) - 0.5) * 0.035 * k * step(1.0 - 0.45 * k, h(vec2(b + 57.0, t)));
		uv.x += px.x * 7.0 * wear * mid * smoothstep(0.035, 0.0, abs(uv.y - roll));
		ca = px.x * (0.5 + 1.6 * wear * mid + 11.0 * k * drift); // the three colours drift apart
		junk = step(1.0 - 0.030 * k, h(floor(uv * vec2(38.0, 100.0)) + t * 3.1));
	}
	vec2 o = px * 2.4;
	vec4 r = textureLod(glass, uv + vec2(ca, 0.0), 0.0), g = textureLod(glass, uv, 0.0), l = textureLod(glass, uv - vec2(ca, 0.0), 0.0);
	vec4 s = textureLod(glass, uv + o, 0.0) + textureLod(glass, uv - o, 0.0) + textureLod(glass, uv + vec2(o.x, -o.y), 0.0) + textureLod(glass, uv + vec2(-o.x, o.y), 0.0);
	if (r.a + g.a + l.a + s.a + junk <= 0.0) discard;
	vec4 c = vec4(r.r, g.g, l.b, max(g.a, max(r.a, l.a) * 0.75));
	float solid = g.a < 0.001 ? 0.0 : min(g.a, 1.0) * step(0.9, min(textureLod(glass, uv + vec2(0.0, 5.0 * px.y), 0.0).a, textureLod(glass, uv - vec2(0.0, 5.0 * px.y), 0.0).a));
	c.rgb += s.rgb * spill * (1.0 - 0.95 * solid); // a little light spills over, round letters and lines, not on solid blocks
	c *= 1.0 - (0.16 + 0.12 * crt) * step(2.0, mod(FRAGCOORD.y, 3.0)); // scan lines
	if (worn) { // blocks that go missing, blocks that show rubbish, and the whole thing dipping
		c *= 1.0 - 0.92 * step(1.0 - 0.26 * k, h(floor(uv * vec2(64.0, 50.0)) + t * 1.7));
		c += vec4(tint, 0.6) * junk * step(0.4, h(vec2(floor(uv.y * 100.0), floor(uv.x * 700.0)))) * 0.26 * k;
		c *= 1.0 - 0.60 * mid * dip;
		c *= mix(1.0, 0.45 + 0.9 * h(floor(FRAGCOORD.xy * 0.5) + t), 0.55 * k);
	}
	COLOR = c;
}
