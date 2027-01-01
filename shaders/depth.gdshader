shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// How far away it is, 0 to 1, split over two channels: a half float alone is too coarse for kilometres. Read back in far.gdshaderinc.
#include "polar.gdshaderinc"
uniform sampler2D heights : filter_linear, repeat_enable, hint_default_black; uniform float relief = 0.0;
void vertex() { if (relief > 0.5) { vec2 p = p_place(UV); VERTEX = vec3(p.x, textureLod(heights, vec2(UV.x, clamp(UV.y, 0.001, 0.999)), 0.0).r, p.y); } }
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable; uniform float twigs = 0.0; // leaves let light through between them
uniform float near = 1.0; uniform float far = 1000.0;
void fragment() { if (twigs > 0.5 && UV.x > 17.5 && UV.x < 18.5) { int cell = int(UV.y + 0.5); if (textureLod(leaves, (vec2(float(cell % 4), float(cell / 4)) + clamp(UV2, 0.01, 0.99) * 0.984 + 0.008) * 0.25, 2.0).a < 0.4) discard; } float d = clamp((-VERTEX.z - near) / (far - near), 0.0, 0.9999) * 256.0; ALBEDO = vec3(floor(d) / 256.0, fract(d), 0.0); }
