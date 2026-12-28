shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The window of a reflex sight. The mark sits in the middle of the glass whatever the gun does; held.gd keeps that middle on the line of fire.
uniform vec4 ink : source_color = vec4(1.0, 0.52, 0.12, 1.0);
uniform vec4 coat : source_color = vec4(0.25, 0.85, 0.55, 1.0);
uniform int pane = 0;         // 0 round, 1 square, 2 a triangle on its point (dev/forge_xguns.gd cuts the same one out of the gun)
uniform int mark = 1;         // 0 one dot, 1 a cross in a ring, 2 a dot and three ticks
uniform float size = 0.022;   // angular radius of the ring
uniform float wide = 0.0235;  // half the width of the glass, in metres
varying vec3 pos; varying vec3 ahead; varying vec3 right; varying vec3 top; varying flat vec3 stray; // where the middle of the glass is, and how large the mark is drawn
void vertex() {
	pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; ahead = -normalize(MODELVIEW_MATRIX[2].xyz); right = normalize(MODELVIEW_MATRIX[0].xyz); top = normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 mid = MODELVIEW_MATRIX[3].xyz; float far = max(dot(mid, ahead), 0.001); stray = vec3(dot(mid, right) / far, dot(mid, top) / far, mark == 2 ? wide * length(MODELVIEW_MATRIX[0].xyz) / far * 0.41 : size); // a dot and ticks keep their share of the glass on every gun
	POSITION = PROJECTION_MATRIX * vec4(pos, 1.0); POSITION.z = mix(POSITION.z, POSITION.w, 0.88);
}
float line(float d, float w) { float a = fwidth(d); return 1.0 - smoothstep(w - a * 0.5, w + a, abs(d)); }
float tri(vec2 q) { // in half widths of the glass, from the line of sight
	vec2 a = vec2(0.638, 0.349), e = vec2(0.0, -0.515) - a; q.x = abs(q.x); vec2 w = q - a; float d = min(length(w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0)), distance(q, vec2(min(q.x, a.x), a.y)));
	return (q.y < a.y && w.x * e.y - w.y * e.x > 0.0 ? -d : d) - 0.362;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), rim; // 1 at the edge of the glass
	rim = pane == 0 ? r : (pane == 2 ? 1.0 + tri(vec2(p.x, -p.y * 0.877)) : 0.0);
	float inside = pane == 1 ? 1.0 : 1.0 - smoothstep(0.96, 1.0, rim); if (inside <= 0.0) { discard; }
	vec3 d = normalize(pos); vec2 q = vec2(dot(d, right), dot(d, top)) / max(dot(d, ahead), 0.001) - stray.xy; q /= stray.z; float l = length(q), w = 0.035, m; vec2 a = abs(q);
	if (mark == 0) m = 1.0 - smoothstep(0.13, 0.22, l);
	else if (mark == 1) {
		m = line(l - 1.0, w * 1.5) * 0.95 + (1.0 - smoothstep(0.10, 0.17, l));
		m += line(min(a.x, a.y), w) * step(1.0, max(a.x, a.y)) * step(max(a.x, a.y), 3.2); m += line(max(a.x, a.y) - 3.2, w) * step(min(a.x, a.y), 0.34);
	} else { // thin, so it hides nothing: a dot, a tick above it and one to either side below
		vec2 k = q.y > a.x * 0.577 ? vec2(q.y, q.x) : vec2(a.x * 0.866 - q.y * 0.5, a.x * 0.5 + q.y * 0.866); // along the nearest tick, across it
		m = line(length(vec2(k.x - clamp(k.x, 0.62, 1.18), k.y)), max(0.045, fwidth(l) * 0.55)) + 1.0 - smoothstep(0.12, 0.18, l);
	}
	m = clamp(m, 0.0, 1.0); float edge = pane == 1 ? 0.0 : smoothstep(pane == 2 ? 0.88 : 0.72, 1.0, rim) * (pane == 2 ? 0.6 : 1.0); float glare = smoothstep(0.35, 0.0, abs(p.x * 0.6 + p.y - 0.75)) * 0.10;
	vec3 coat_ = pane == 1 ? vec3(0.30, 0.66, 0.78) * (0.55 + 0.45 * smoothstep(-0.4, 1.0, p.y)) : coat.rgb; float film = pane == 1 ? 0.15 + 0.10 * smoothstep(0.86, 1.0, max(abs(p.x), abs(p.y))) : (pane == 2 ? 0.02 : 0.07);
	ALBEDO = mix(coat_ * (0.35 + 0.5 * edge) + glare, ink.rgb * 1.8, m); ALPHA = clamp(max(m, film + edge * 0.38 + glare * 0.6), 0.0, 1.0);
}
