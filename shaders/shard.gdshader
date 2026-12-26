shader_type spatial;
// Torn bits of plate thrown about by a burst. INSTANCE_CUSTOM.x is how hot one still is, .y how dark.
varying vec2 k;
void vertex() { k = INSTANCE_CUSTOM.xy; }
void fragment() {
	ALBEDO = mix(vec3(0.34, 0.33, 0.31), vec3(0.03), k.y); METALLIC = 0.6; ROUGHNESS = 0.55; EMISSION = vec3(1.0, 0.36, 0.08) * k.x * 5.0 + vec3(1.0, 0.8, 0.4) * k.x * k.x * 4.0;
}
