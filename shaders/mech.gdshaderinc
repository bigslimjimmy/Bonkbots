// Robots and weapons baked by dev/forge.gd. UV = (metal + 2 * code, roughness); code: 1 first paint, 2 second paint, 3 glow, +4 worn edge,
// +8 stencil; 7 is an eye or visor and 11 an armour chip, both in the team's colour, 15 lit glass. COLOR.rgb is a square-rooted tint and COLOR.a baked
// occlusion. UV2 is metres across the surface, or stencil atlas coordinates.
instance uniform vec4 paint_a : source_color = vec4(0.36, 0.40, 0.31, 1.0); // less than opaque says that it is a pattern: Defs.CAMO
instance uniform vec4 paint_b : source_color = vec4(0.16, 0.17, 0.16, 1.0);
instance uniform vec4 glow_c : source_color = vec4(1.0, 0.62, 0.2, 1.0);
instance uniform vec4 team_c : source_color = vec4(1.0, 0.62, 0.2, 1.0);
instance uniform float mud = 0.0;    // how high above the ground this part's origin sits, for the parts that get dirty. 0 stays clean
instance uniform float finish = 0.0; // 0 satin machine paint, 1 flat military paint, 2 polished shell
instance uniform vec4 state = vec4(0.0); // x: 0 calm, 1 enemy seen, 2 hurt, 3 about to go off. y: damage. z: a hit, just now. w: its own number, so no two flicker or wear alike
uniform sampler2D stencil : hint_default_black, filter_linear_mipmap_anisotropic;
varying flat int code;
varying flat float lamp; // how bright its lights are this moment
varying vec4 low;        // height in the part, how far it faces up, and where on it sideways and in depth
varying vec3 tone;
float hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise2(vec2 x) { vec2 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y); }

float unmoved(float x) { return x - 32.0 * floor((x + 0.5) / 32.0); } // 32 and up only says that a part moves, see mechview
// Everything that is the same all over a triangle is settled per corner.
void mech_vertex(float x, vec3 c, out int code_, out vec3 tone_, out float lamp_) {
	code_ = int(floor((unmoved(x) + 0.1) * 0.5)); int pal = code_ & 3; vec3 t = c * c;
	float own = step(0.25, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))); // a light that was given a colour at the works keeps it
	tone_ = pal == 1 ? t * paint_a.rgb : (pal == 2 ? t * paint_b.rgb : (pal == 3 ? t * (code_ == 3 ? mix(glow_c.rgb, vec3(0.55), own) : team_c.rgb) : t));
	float w = state.w * 71.0, beat = 1.0;
	if (state.x > 2.5) beat = 0.15 + 2.6 * step(0.5, fract(TIME * 9.0));
	else if (state.x > 1.5) beat = code_ == 3 ? 0.3 + 1.5 * step(0.45, fract(TIME * 3.2 + w)) : 1.25;
	else if (state.x > 0.5) beat = 1.55 + 0.15 * sin(TIME * 7.0 + w);
	else beat = 0.85 + 0.12 * sin(TIME * 1.6 + w);
	float bad = max(0.0, state.y - 0.25) * 0.75; // loose contacts
	beat *= mix(1.0, 0.12, step(1.0 - bad, hash2(vec2(floor(TIME * 17.0), w + (code_ == 3 ? 5.0 : 0.0))))); lamp_ = beat + state.z * 2.2;
}
// Lit glass, code 15: hot in the middle, dark at the rim, with plasma drifting along it.
void mech_glass(vec3 tone_, vec2 u2, vec3 N, vec3 V, out vec3 col, out float r, out vec3 lit) {
	float f = clamp(dot(N, V), 0.0, 1.0), w = vnoise(vec3(u2 * vec2(70.0, 38.0) + vec2(0.0, -TIME * 0.9), TIME * 0.7)), q = vnoise(vec3(u2 * 150.0 + vec2(TIME * 0.6, TIME * 0.8), 4.0));
	lit = tone_ * (0.10 + f * f * (0.35 + 0.95 * w)) + (tone_ * 0.45 + 0.55) * pow(f, 5.0) * smoothstep(0.45, 0.95, w * 0.7 + q * 0.4) * 0.75; col = tone_ * 0.05; r = 0.08;
}
// A small galaxy in a bubble: the same code with a roughness under 0.07. u2 runs from -1 to 1 across it.
void mech_star(vec3 tone_, vec2 u2, vec3 N, vec3 V, out vec3 col, out float r, out vec3 lit) {
	float d = length(u2), a = atan(u2.y, u2.x) + d * 3.2 - TIME * 0.35, n = vnoise(vec3(u2 * 2.6 + vec2(TIME * 0.05, 0.0), TIME * 0.16)), m = vnoise(vec3(u2 * 7.0 - vec2(0.0, TIME * 0.09), 7.0));
	float arm = pow(0.5 + 0.5 * sin(a * 2.0 + n * 5.0), 2.2) * smoothstep(1.05, 0.15, d), core = exp(-d * d * (9.0 - 3.0 * n)), thread = smoothstep(0.075, 0.0, abs(n - 0.5 - 0.10 * sin(a * 3.0))) * smoothstep(0.98, 0.3, d);
	vec3 deep = tone_ * vec3(0.62, 0.30, 0.95), hot = mix(tone_, vec3(1.0, 0.92, 1.0), 0.62); float back = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	lit = deep * (0.12 + 0.30 * m) + deep * arm * 0.85 + mix(tone_, hot, 0.5) * thread * (0.35 + 0.8 * m) + hot * core * 0.95 + tone_ * smoothstep(0.80, 0.90, vnoise(vec3(u2 * 16.0, 3.0))) * 0.8 + tone_ * back * back * 0.35; lit *= mix(1.0, 0.35, smoothstep(0.80, 1.0, d)); col = deep * 0.06; r = 0.07;
}
#ifndef CAMO_FINE
#define CAMO_FINE 1.0
#endif
// Camouflage, sprayed on in patches that run on round the plates. p: where on the part, in metres. k: the colour it starts from, and which pattern.
vec3 camo(vec3 p, vec4 k) {
	bool grown = k.a < 0.63, violet = grown ? k.a < 0.50 : k.a < 0.77; vec3 q = p + state.w * 5.1;
	vec3 c1 = violet ? vec3(0.052, 0.020, 0.105) : vec3(0.066, 0.036, 0.018), c2 = violet ? vec3(0.235, 0.175, 0.330) : vec3(0.265, 0.205, 0.105), c3 = violet ? vec3(0.012, 0.009, 0.022) : vec3(0.014, 0.015, 0.011);
	float f = vnoise(q * 34.0) - 0.5; // the ragged edge of a spray gun
	if (grown) { // drawn out along the body and split into stripes, like something that hunts between tall grass
		q.y *= 0.42; float w = vnoise(q * 11.0) * 2.4, s = sin((q.y * 2.1 + q.x * 0.8 + q.z * 0.6) * 46.0 + w * 5.0) * 0.5 + 0.5, m = vnoise(q * 7.0 + 9.0); s += f * 0.30;
		vec3 c = mix(k.rgb, c2, smoothstep(0.56, 0.64, m)); c = mix(c, c1, smoothstep(0.60, 0.70, s) * smoothstep(0.30, 0.42, m)); return mix(c, c3, smoothstep(0.88, 0.95, s) * smoothstep(0.36, 0.5, m));
	}
	float a = vnoise(q * 9.0) + f * 0.16, b = vnoise(q * vec3(7.5, 11.0, 7.5) + 17.0) + f * 0.16, d = vnoise(q * vec3(8.0, 13.0, 8.0) + 41.0) + f * 0.18;
	vec3 c = mix(k.rgb, c1, smoothstep(0.525, 0.555, a)); c = mix(c, c2, smoothstep(0.590, 0.620, b)); return mix(c, c3, smoothstep(0.655, 0.680, d));
}
void mech(int code_, vec3 tone_, vec4 low_, vec2 uv, float ao, vec2 u2, vec3 N, vec3 V, vec3 P, out vec3 col, out float met, out float r, out vec3 nn, out vec3 lit) {
	int pal = code_ & 3; bool sten = code_ >= 8 && pal != 3, painted = pal == 1 || pal == 2 || code_ == 11; met = unmoved(uv.x) - 2.0 * float(code_); r = uv.y; col = tone_; lit = vec3(0.0); nn = N;
	if (paint_a.a < 0.93 && pal == 1) { vec3 t0 = tone_ / max(paint_a.rgb, vec3(0.004)); tone_ = t0 * camo(vec3(low_.z, low_.x, low_.w) * CAMO_FINE, paint_a); col = tone_; }
	if (code_ == 15) { if (uv.y < 0.07) mech_star(tone_ * lamp, u2, N, V, col, r, lit); else mech_glass(tone_ * lamp, u2, N, V, col, r, lit); met = 0.0; return; }
	if (pal == 3 && !painted) { lit = tone_ * lamp; col = tone_ * 0.04; r = 0.10; met = 0.0; return; } // a lamp behind clear glass
	if (met > 0.4 && r < 0.2 && !painted) return; // lenses, piston rods and solar cells are wiped clean
	vec2 s = (sten ? u2 * vec2(0.6, 0.15) : u2) + state.w * 3.7; vec2 t = s / 0.42 + 0.137;
	vec4 c = texture(tex_c, vec3(t, 0.0)), n = texture(tex_n, vec3(t, 0.0)), g = texture(tex_c, vec3(t.yx * 2.1, 1.0)); // sheet metal, and how old paint really flakes off it
	float a = vnoise2(s * 7.0), b = vnoise2(s * 26.0 + 7.0), flake = clamp((0.44 - g.g) * 3.0, 0.0, 1.0), grain = g.a * 0.6 + c.a * 0.4 - 0.42, hurt = state.y;
	float edge = (code_ & 4) != 0 && pal != 3 ? 1.0 : 0.0, hollow = clamp((1.0 - ao) * 1.35, 0.0, 1.0), dirt = smoothstep(0.34, 1.0, hollow + (b - 0.5) * 0.55);
	if (painted) {
		float own = met; // gunmetal is a paint too, but it shines through
		float cloth = step(0.9, r), shell = clamp(finish - 1.0, 0.0, 1.0) * (1.0 - cloth), flat_ = clamp(1.0 - abs(finish - 1.0), 0.0, 1.0);
		col = mix(col * mix(0.34, 1.02, c.g) * (0.84 + 0.24 * a), col * 0.93, shell * 0.85); col = mix(col, vec3(dot(col, vec3(0.30, 0.59, 0.11))) * vec3(1.04, 1.0, 0.93), (0.10 + 0.22 * smoothstep(0.35, 0.75, b * 0.5 + a * 0.5)) * (1.0 - shell)); // sun and use bleach it in patches
		float pore = smoothstep(0.50, 0.80, vnoise2(s * 58.0) * 0.55 + flake * 0.45), vein = smoothstep(0.030, 0.0, abs(vnoise2(s * vec2(5.0, 9.0) + 11.0) - 0.5)) * smoothstep(0.45, 0.75, a); // bone is never one colour
		col *= mix(vec3(1.0), mix(vec3(0.74, 0.70, 0.66), vec3(1.06, 1.04, 1.02), smoothstep(0.15, 0.75, a * 0.7 + b * 0.3)) * (1.0 - 0.26 * pore) * (1.0 - 0.30 * vein), shell);
		// use, from the paint down: dulled, scratched, through to primer, through to steel
		float use = (flake - 0.5) * 0.45 + (a - 0.5) * 0.85 + (b - 0.5) * 0.35 + hurt * 0.45 - shell * 0.30, bare = (1.0 - cloth) * (sten ? 0.0 : 1.0);
		float chip = max(edge * smoothstep(0.20, 0.27, use), smoothstep(0.60, 0.65, use)) * bare, prime = max(edge * smoothstep(0.08, 0.20, use), smoothstep(0.54, 0.61, use)) * bare;
		vec2 k = vec2(s.x + s.y * 0.45, s.y - s.x * 0.45); float nick = smoothstep(0.026, 0.004, abs(vnoise2(k * vec2(40.0, 6.0)) - 0.5)) * smoothstep(0.60, 0.80, vnoise2(s * 8.0 + 21.0) + hurt * 0.25) * bare * (1.0 - 0.6 * shell);
		if (sten) { float ink = texture(stencil, u2).r * smoothstep(0.95, 0.55, flake * 0.6 + b * 0.6); col = mix(col, dot(tone_, vec3(0.33)) > 0.16 ? vec3(0.035) : vec3(0.52, 0.47, 0.34), ink * 0.88); }
		col = mix(col, mix(vec3(0.105, 0.082, 0.068), col * 0.40, 0.45), prime * 0.85); vec3 steel = vec3(0.34, 0.33, 0.315) * (0.95 + 0.6 * grain); col = mix(col, steel * 0.8, nick * 0.8); col = mix(col, steel, chip);
		met = max(own, max(chip * 0.92, nick * 0.75)); r = mix(mix(r - 0.06, r + 0.13, flat_), 0.25, shell) + (a - 0.5) * 0.14 + grain * 0.22 * (1.0 - 0.6 * shell); // satin 0.45 to 0.65, flat 0.65 to 0.85, shell 0.18 to 0.35
		r = mix(r, 0.82, prime * 0.8); r = mix(r, 0.33 - grain * 0.3, max(chip, nick * 0.8));
		nn = bump(N, P, t, (n.xy * 2.0 - 1.0) * mix(0.7, 0.05, shell) + vec2(nick, -nick) * 0.5 + vec2(prime - chip) * 0.12 + vec2(grain, -grain) * cloth * 0.6);
		col = mix(col, vec3(0.075, 0.058, 0.041) * (1.0 + grain), dirt * mix(0.74, 0.66, shell)); r = mix(r, 0.94, dirt * 0.75); float grime = smoothstep(0.50, 0.78, vnoise2(s * vec2(5.0, 3.0) + 40.0) * 0.62 + flake * 0.34 + hollow * 0.3) * (1.0 - 0.8 * shell); col = mix(col, vec3(0.085, 0.068, 0.050), grime * 0.32); r = mix(r, 0.86, grime * 0.6); met *= 1.0 - dirt * 0.7;
	} else if (met > 0.4) { // bare metal, 0.3 to 0.6: rubbed bright on its edges, oily where nobody wipes
		float w = edge * smoothstep(0.30, 0.70, a * 0.6 + flake * 0.5); col = col * (0.40 + 0.80 * c.g) + vec3(0.20, 0.195, 0.185) * w; r = r + grain * 0.42 + (b - 0.5) * 0.10 - w * 0.12;
		float oil = smoothstep(0.25, 0.85, hollow + (a - 0.5) * 0.6); col = mix(col, col * vec3(0.42, 0.36, 0.28), oil * 0.8); r = mix(r, 0.26 + 0.22 * b, oil * 0.7); nn = bump(N, P, t, (n.xy * 2.0 - 1.0) * 1.5 + vec2(grain, -grain) * 0.10);
	} else { // rubber, polymer, webbing, 0.7 to 0.95: never shiny, greyer where it's handled
		float w = max(edge * 0.6, smoothstep(0.45, 0.80, a)) * (0.5 + grain); col = col * (0.40 + 0.80 * c.g) + vec3(0.020, 0.019, 0.017) * w; r = r + grain * 0.25 - w * 0.10; nn = bump(N, P, t, vec2(grain, -grain) * 0.35); col = mix(col, vec3(0.085, 0.070, 0.050), dirt * 0.30);
	}
	float dust = smoothstep(0.55, 1.0, low_.y) * smoothstep(0.30, 0.80, b * 0.6 + flake * 0.4) * 0.26 * (1.0 - 0.6 * clamp(finish - 1.0, 0.0, 1.0)); // settles on whatever faces up
	col = mix(col, vec3(0.30, 0.255, 0.19), dust); r = mix(r, 0.92, dust * 1.6);
	float splash = step(0.001, mud) * smoothstep(0.24, 0.02, low_.x + mud + (a - 0.5) * 0.30 + (flake - 0.5) * 0.10); col = mix(col, vec3(0.195, 0.138, 0.090) * (0.95 + grain * 1.2), splash * 0.82); float kicked = step(0.001, mud) * smoothstep(0.62, 0.12, low_.x + mud + (a - 0.5) * 0.25) * (0.25 + 0.55 * smoothstep(0.35, 0.7, b * 0.55 + flake * 0.45)) * (1.0 - 0.5 * clamp(finish - 1.0, 0.0, 1.0)); col = mix(col, vec3(0.225, 0.170, 0.115), kicked * 0.60); r = mix(r, 0.94, max(splash, kicked * 0.8)); met *= 1.0 - splash;
	float soot = smoothstep(0.0, 0.24, hurt * 0.62 - 0.83 + a * 0.55 + b * 0.12 + hollow * 0.25) * step(0.05, hurt); // scorched where it has been hit
	col *= mix(1.0, 0.10, soot); r = mix(r, 0.93, soot * 0.85); met *= 1.0 - soot * 0.8; lit = vec3(1.0, 0.22, 0.03) * soot * smoothstep(0.8, 1.0, hurt) * smoothstep(0.20, 0.34, grain) * 0.35;
	col *= mix(0.42, 1.0, ao); r = clamp(r, 0.10, 1.0);
}
