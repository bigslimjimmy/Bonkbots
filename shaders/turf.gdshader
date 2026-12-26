shader_type spatial;
render_mode cull_disabled, specular_disabled, skip_vertex_transform;
// Short grass on the planetoids: like meadow.gdshader, but every tuft has a place of its own.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable; uniform float tall = 0.34; uniform float dry = 0.1; uniform float bloom = 0.0; uniform float sere = 0.35; uniform float reach = 46.0;
uniform vec3 high : source_color = vec3(1.0); uniform vec3 straw : source_color = vec3(0.86, 0.72, 0.46);
#include "lib.gdshaderinc"
#include "noise.gdshaderinc"
varying float up_; varying float tone; varying vec3 tint;
vec2 rnd(vec3 p) { vec3 q = fract(p * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz, up = normalize(MODEL_MATRIX[1].xyz); vec2 h1 = rnd(at * 7.0), h2 = rnd(at * 11.0 + 71.7); float d = distance(at, CAMERA_POSITION_WORLD), n = tnoise(at * 0.13), m = tnoise(at * 0.45);
	float grow = smoothstep(reach, reach * 0.72, d + h2.y * reach * 0.2) * smoothstep(0.02, 0.4, m + h2.x * 0.3); float over = abs(dot((CAMERA_POSITION_WORLD - at) / max(d, 0.1), up)); grow *= mix(1.0, smoothstep(0.92, 0.62, over), smoothstep(7.0, 15.0, d)); // from high above a tuft would show as a cross
	float s = mix(0.60, 1.35, h2.x) * mix(0.75, 1.25, n) * grow; float wild = smoothstep(0.60, 0.80, n + h2.y * 0.14);
	int kind = 12; float hh = tall * mix(1.0, 1.6, wild); if (h2.y > 0.93 - 0.25 * wild) { kind = h1.x < dry * 3.0 ? 8 : 2; hh *= 1.35; } if (h2.y < 0.05 * wild + 0.004) { kind = 13; hh = tall * 1.9; s *= 0.9; } if (bloom > 0.0 && h2.y > 0.92 - bloom * smoothstep(0.60, 0.80, m) * 0.5 && h2.y < 0.92) { kind = 10; hh = 0.42; s *= 0.40 * smoothstep(26.0, 14.0, d); }
	vec3 q = VERTEX * vec3(1.05, 1.0, 1.05) * s; q.y *= hh; q.y *= mix(0.35, 1.0, smoothstep(0.4, 1.9, d)); float bend = VERTEX.y * VERTEX.y; float gust = tnoise(at * 0.09 + vec3(-TIME * 0.42, TIME * 0.10, 0.0)); q.xz += (vec2(0.10, 0.045) * (gust * 2.4 - 0.5) + vec2(0.018, 0.012) * sin(TIME * 4.0 + h1.x * 40.0 + at.x)) * bend * (0.6 + hh);
	vec3 w = (MODEL_MATRIX * vec4(q.x, q.y - 0.05, q.z, 1.0)).xyz; VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = normalize(mat3(VIEW_MATRIX) * (up + (w - at) * 0.25)); UV = (vec2(float(kind % 4), float(kind / 4)) + 0.004 + UV * 0.992) * 0.25;
	up_ = UV2.y; tone = mix(0.62, 1.26, m) * mix(0.90, 1.08, h1.x); tint = mix(high, straw * dot(high, vec3(0.45)), clamp(smoothstep(0.55, 0.85, n) * 0.35 * dry * 8.0 + dry * h2.x, 0.0, 0.9));
}
void fragment() {
	vec4 t = texture(tex, UV); ALPHA = clamp(t.a * (1.0 + max(0.0, textureQueryLod(tex, UV).x) * 0.34), 0.0, 1.0); ALPHA_SCISSOR_THRESHOLD = 0.42;
	float blade = fract(sin(floor(UV.x * 190.0) * 12.9898) * 43758.5453); ALPHA *= step(blade * 0.30, up_ + 0.015); t.rgb = mix(t.rgb, vec3(0.170, 0.185, 0.085), 0.30);
	vec3 c = t.rgb * tint * tone * mix(0.62, 1.40, up_); c = mix(c, vec3(dot(c, vec3(0.5))) * vec3(1.30, 1.10, 0.62), up_ * up_ * sere * (0.35 + 0.65 * blade)); if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = c; ROUGHNESS = 0.85; BACKLIGHT = c * 0.45; AO = mix(0.62, 1.0, up_); AO_LIGHT_AFFECT = 0.25;
}
