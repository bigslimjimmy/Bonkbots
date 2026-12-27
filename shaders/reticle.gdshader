shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The window of a reflex sight. The mark is focused at infinity: it stays on the target while the gun sways around it.
uniform vec4 ink : source_color = vec4(1.0, 0.52, 0.12, 1.0);
uniform vec4 coat : source_color = vec4(0.25, 0.85, 0.55, 1.0);
uniform int pane = 0;         // 0 round, 1 square, 2 a shield
uniform int mark = 1;         // 0 one dot, 1 a cross in a ring, 2 three claws and a drop
uniform float size = 0.022;   // angular radius of the ring
varying vec3 pos; varying vec3 ahead; varying vec3 right; varying vec3 top;
void vertex() {
	pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; ahead = -normalize(MODELVIEW_MATRIX[2].xyz); right = normalize(MODELVIEW_MATRIX[0].xyz); top = normalize(MODELVIEW_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * vec4(pos, 1.0); POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
float line(float d, float w) { float a = fwidth(d); return 1.0 - smoothstep(w - a * 0.5, w + a, abs(d)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), rim; // 1 at the edge of the glass
	if (pane == 0) rim = r;
	else if (pane == 1) rim = 0.0;
	else { float x = abs(p.x), y = p.y; rim = max(max(x / mix(1.0, 0.18, smoothstep(-0.15, 1.0, y)), y), -y + 0.16 * x * x * x - 0.10 * (1.0 - x)); } // broad brow, pointed chin
	float inside = pane == 1 ? 1.0 : 1.0 - smoothstep(0.96, 1.0, rim); if (inside <= 0.0) { discard; }
	vec3 d = normalize(pos); vec2 q = vec2(dot(d, right), dot(d, top)) / max(dot(d, ahead), 0.001) / size; float l = length(q), w = 0.035, m; vec2 a = abs(q);
	if (mark == 0) m = 1.0 - smoothstep(0.13, 0.22, l);
	else if (mark == 1) {
		m = line(l - 1.0, w * 1.5) * 0.95 + (1.0 - smoothstep(0.10, 0.17, l));
		m += line(min(a.x, a.y), w) * step(1.0, max(a.x, a.y)) * step(max(a.x, a.y), 3.2); m += line(max(a.x, a.y) - 3.2, w) * step(min(a.x, a.y), 0.34);
	} else { // three curved claws closing on the middle
		m = 1.0 - smoothstep(0.12, 0.20, length(vec2(q.x, q.y * (q.y > 0.0 ? 0.62 : 1.0))));
		float t = atan(q.x, q.y) + (l - 1.4) * 0.16; float s = abs(mod(t + 3.14159 / 3.0, 6.28318 / 3.0) - 3.14159 / 3.0) * l; m += (1.0 - smoothstep(0.0, 0.035, s - 0.13 * smoothstep(2.6, 1.1, l) * smoothstep(0.55, 0.95, l))) * step(0.55, l) * step(l, 2.6);
		m += line(l - 2.05, w) * 0.55 * step(0.42, s);
	}
	m = clamp(m, 0.0, 1.0); float edge = pane == 1 ? 0.0 : smoothstep(0.72, 1.0, rim); float glare = smoothstep(0.35, 0.0, abs(p.x * 0.6 + p.y - 0.75)) * 0.10;
	vec3 coat_ = pane == 1 ? vec3(0.30, 0.66, 0.78) * (0.55 + 0.45 * smoothstep(-0.4, 1.0, p.y)) : coat.rgb; float film = pane == 1 ? 0.15 + 0.10 * smoothstep(0.86, 1.0, max(abs(p.x), abs(p.y))) : 0.07;
	ALBEDO = mix(coat_ * (0.35 + 0.5 * edge) + glare, ink.rgb * 1.8, m); ALPHA = clamp(max(m, film + edge * 0.38 + glare * 0.6), 0.0, 1.0);
}
