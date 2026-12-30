shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// Ground cover that walks along with the camera: every tuft belongs to a fixed square of the world, so nothing moves or pops, only the
// squares around the viewer are drawn. `ground` holds the height (r) and how much grows there (g).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable; uniform sampler2D ground : filter_linear, repeat_disable;
uniform float half_size = 150.0; uniform float cell = 0.4; uniform int side = 120; uniform float tall = 0.42; uniform float dry = 0.1; uniform float bloom = 0.0; uniform float lay = 0.0; uniform float much = 1.0; uniform float desert = 0.0; uniform float sere = 0.35;
uniform vec3 high : source_color = vec3(1.0); uniform vec3 straw : source_color = vec3(0.86, 0.72, 0.46);
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
varying float up_; varying float tone; varying vec3 tint;
vec2 rnd(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
uniform float round_r = 0.0; uniform float long_ = 1.0; // round_r > 0: the inside of a cylinder, x runs around it and `ground` holds how far the turf stands in from the wall
vec2 land_at(vec2 p) { return textureLod(ground, round_r > 0.0 ? vec2(fract(p.x / (6.2831853 * round_r)), p.y / long_ + 0.5) : p / (half_size * 2.0) + 0.5, 0.0).rg; }
float high_at(vec2 p) { return land_at(p).r; }
void vertex() {
	vec3 cam = CAMERA_POSITION_WORLD, look = -INV_VIEW_MATRIX[2].xyz; if (round_r > 0.0) { float a = atan(cam.y, cam.x); look = vec3(dot(look, vec3(-sin(a), cos(a), 0.0)), 0.0, look.z); cam = vec3(a * round_r, 0.0, cam.z); } vec2 fwd = normalize(look.xz + vec2(1e-4)); float reach = float(side) * cell * 0.72;
	vec2 c = floor((cam.xz + fwd * float(side) * cell * 0.30) / cell) + vec2(float(INSTANCE_ID % side), float(INSTANCE_ID / side)) - float(side / 2);
	vec2 id = round_r > 0.0 ? vec2(mod(c.x, round(6.2831853 * round_r / cell)), c.y) : c; vec2 h1 = rnd(id), h2 = rnd(id + 71.7), at = (c + h1) * cell; vec2 g = land_at(at); float d = distance(at, cam.xz);
	float n = tnoise(vec3(at.x, 0.0, at.y) * 0.13), m = tnoise(vec3(at.x, 7.0, at.y) * 0.45); float grow = smoothstep(0.05, 0.6, g.g * (0.35 + 1.1 * m) + (h2.x - 0.5) * 0.35) * smoothstep(reach, reach * 0.72, d + h2.y * reach * 0.12) * step(0.02, g.g); // nothing at all where nothing grows
	if (much < 1.0) grow *= step(fract(h1.y * 7.13 + h2.x), much * (0.25 + 2.2 * smoothstep(0.48, 0.72, n))); // thin on the ground, here and there a patch
	bool away = dot(at - cam.xz, fwd) < -1.0; // behind the viewer
	if (grow < 0.12 || away) { VERTEX = vec3(0.0); up_ = 0.0; tone = 0.0; tint = vec3(1.0); }
	else {
		float s = mix(0.60, 1.35, h2.x) * mix(0.75, 1.25, n); vec2 cs = vec2(cos(h1.y * 6.2832), sin(h1.y * 6.2832)); float wild = smoothstep(0.64, 0.84, n + h2.y * 0.14);
		int kind = lay > 0.5 ? 14 : 12; float hh = tall * mix(1.0, 1.7, wild); if (h2.y > 0.93 - 0.25 * wild) { kind = h1.x < dry * 3.0 ? 8 : 2; hh *= 1.35; } if (h2.y < 0.05 * wild + 0.004) { kind = 13; hh = tall * 1.9; s *= 0.9; } if (bloom > 0.0 && h2.y > 0.92 - bloom * smoothstep(0.60, 0.80, m) * 0.5 && h2.y < 0.92) { kind = 10; hh = 0.34; s *= 0.62; }
		if (desert > 0.5) { kind = h1.x < 0.50 ? 8 : (h1.x < 0.56 ? 13 : 15); hh = kind == 15 ? 0.50 : tall * (kind == 13 ? 1.5 : 1.0); s *= kind == 13 ? 0.7 : 0.85; }
		vec3 q = VERTEX * vec3(0.95 * s * grow, hh * s * grow, 0.95 * s * grow); q.xz = mat2(cs, vec2(-cs.y, cs.x)) * q.xz; float e = 0.6; vec3 nn = normalize(vec3(high_at(at - vec2(e, 0.0)) - high_at(at + vec2(e, 0.0)), 2.0 * e, high_at(at - vec2(0.0, e)) - high_at(at + vec2(0.0, e))));
		float y = high_at(at + q.xz); float bend = VERTEX.y * VERTEX.y; float gust = tnoise(vec3(at.x * 0.09 - TIME * 0.42, TIME * 0.10, at.y * 0.09)); q.xz += (vec2(0.10, 0.045) * (gust * 2.4 - 0.5) + vec2(0.018, 0.012) * sin(TIME * 4.0 + h1.x * 40.0 + at.x)) * bend * (0.6 + hh);
		q.y *= mix(0.35, 1.0, smoothstep(0.4, 1.9, d)); vec3 w = vec3(at.x + q.x, y + q.y - 0.03, at.y + q.z);
		nn += vec3(q.x, 0.0, q.z) * 0.25;
		if (round_r > 0.0) { float a = at.x / round_r; vec3 out_ = vec3(cos(a), sin(a), 0.0), tg = vec3(-out_.y, out_.x, 0.0); w = out_ * (round_r - w.y) + tg * q.x + vec3(0.0, 0.0, w.z); nn = tg * nn.x - out_ * nn.y + vec3(0.0, 0.0, nn.z); }
		VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize(mat3(VIEW_MATRIX) * nn); UV = (vec2(float(kind % 4), float(kind / 4)) + 0.004 + UV * 0.992) * 0.25;
		up_ = UV2.y; tone = mix(0.62, 1.26, m) * mix(0.90, 1.08, h1.x); tint = mix(high, straw * dot(high, vec3(0.45)), clamp(smoothstep(0.55, 0.85, n) * 0.35 * dry * 8.0 + dry * h2.x, 0.0, 0.9));
	}
}
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = clamp(t.a * (1.0 + max(0.0, textureQueryLod(tex, UV).x) * 0.34), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	float col = UV.x * 260.0, blade = fract(sin(floor(col) * 12.9898) * 43758.5453); ALPHA *= step(blade * 0.16 + abs(fract(col) - 0.5) * (0.16 + 0.34 * fract(blade * 7.3)), up_ + 0.02); // no straight hem where a tuft stands on bare ground: every blade runs to a point
	t.rgb = mix(t.rgb, vec3(0.170, 0.185, 0.085), 0.30); // photographed blades differ too much from one another in full sun
	if (desert > 0.5) t.rgb = mix(vec3(dot(t.rgb, vec3(0.4, 0.45, 0.15))) * vec3(1.12, 1.0, 0.80), t.rgb, 0.30);
	// (the tips dry first)
	vec3 c = t.rgb * tint * tone * mix(0.62, 1.40, up_); if (desert < 0.5) c = mix(c, vec3(dot(c, vec3(0.5))) * vec3(1.30, 1.10, 0.62), up_ * up_ * sere * (0.35 + 0.65 * blade)); if (!FRONT_FACING) NORMAL = -NORMAL; // both faces catch the light of the ground they stand on
	ALBEDO = c; ROUGHNESS = 0.85; BACKLIGHT = c * 0.45; AO = mix(0.62, 1.0, up_); AO_LIGHT_AFFECT = 0.25;
}
