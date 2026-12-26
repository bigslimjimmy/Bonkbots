shader_type spatial;
#include "lib.gdshaderinc"
#include "armor.gdshaderinc"
// Squeezes depth so the held weapon never pokes into walls.
varying float top;
void vertex() {
	top = smoothstep(0.70, 0.80, NORMAL.y);
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
void fragment() {
	vec3 col; float met, r; vec3 nn; armor(COLOR, UV, UV2, NORMAL, VIEW, VERTEX, col, met, r, nn);
	float matt = top * step(grain, 0.5) * (1.0 - step(0.01, COLOR.a)); col *= mix(1.0, 0.34, matt); met *= 1.0 - 0.85 * matt; r = mix(r, 0.95, matt); // anti-glare paint along the top of a gun
	ALBEDO = col; METALLIC = met; ROUGHNESS = max(r, 0.42); NORMAL = nn; SPECULAR = 0.35; EMISSION = COLOR.rgb * COLOR.a * 2.2;
}
