// The same value noise as vnoise() in lib.gdshaderinc, read from a small texture instead of worked out from eight hashes.
// Arena.textured() makes the texture once and hands it to every shader that includes this.
uniform sampler3D noise3 : filter_linear, repeat_enable;
float tnoise(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return textureLod(noise3, (i + f + 0.5) / 32.0, 0.0).r; }
