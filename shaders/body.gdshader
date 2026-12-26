shader_type spatial;
#include "lib.gdshaderinc"
#include "armor.gdshaderinc"
instance uniform float flash : hint_range(0, 1) = 0.0;
instance uniform float shield : hint_range(0, 1) = 0.0;
instance uniform vec4 shield_col : source_color = vec4(0.4, 0.8, 1.0, 1.0);
void fragment() {
	vec3 col; float met, r; vec3 nn; armor(COLOR, UV, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = col; METALLIC = met; ROUGHNESS = r; NORMAL = nn; SPECULAR = 0.6;
	EMISSION = COLOR.rgb * COLOR.a * 2.6 + vec3(1.0, 0.35, 0.2) * flash * 0.3 + shield_col.rgb * shield * (0.25 + rim * 2.6);
}
