class_name Dials
## Two more ways to lay out an Anthrobot's instrument, picked in the settings: "arcs", gauges bent along the edge of the glass, and
## "tube", an old monitor. The first way ("rig") and the Xenobot's are in hud.gd. Everything here is drawn on the Hud `h`.

const BLUE := Color("5fc4ff")
const AMBER := Color("ff8a4a")
static var _pics := {}
## The gun in outline, white: tex/icon_<kind>.res (dev/icons.gd), laid out like the guns in Menu.thumb().
static func icon(h: Hud, id: String, make: String, r: Rect2, col: Color) -> bool:
	var i := Defs.INKED.find(id); var kind := "xeno" if make == "xeno" else "anthro"; if i < 0: return false
	if not _pics.has(kind): _pics[kind] = load("res://tex/icon_%s.res" % kind)
	h.draw_texture_rect_region(_pics[kind], Rect2(r.position, Vector2(-r.size.x, r.size.y)), Rect2(i % 2 * 200, i / 2 * 50, 200, 50), col); return true

## A gauge that follows the edge of the glass. s: -1 left, 1 right. a at its foot, b at its top.
static func _bend(h: Hud, s: float, u: float, o: float) -> Vector2: var q := u * 2.0 - 1.0; return Vector2(h.size.x * 0.5 + s * (h.size.x * 0.5 - 70.0 + 28.0 * (1.0 - q * q) - o), lerpf(h.size.y * 0.725, h.size.y * 0.285, u))
static func _gauge(h: Hud, s: float, k: float, a: Color, b: Color) -> void:
	var L: Color = h.P.line; var n := 30; var line := PackedVector2Array(); var back := PackedVector2Array()
	for i in n:
		var u := float(i) / n; var w := (i + 1.0) / n; var q := PackedVector2Array([_bend(h, s, u, 3.0), _bend(h, s, w, 3.0), _bend(h, s, w, 13.0), _bend(h, s, u, 13.0)]); var c := Color(0.02, 0.03, 0.05, 0.55)
		h.draw_primitive(q, PackedColorArray([c, c, c, c]), PackedVector2Array())
		if u < k: var e := minf(w, k); var c0 := a.lerp(b, u); var c1 := a.lerp(b, e); h.draw_primitive(PackedVector2Array([_bend(h, s, u, 3.0), _bend(h, s, e, 3.0), _bend(h, s, e, 12.0), _bend(h, s, u, 12.0)]), PackedColorArray([c0.darkened(0.1), c1.darkened(0.1), c1.lightened(0.25), c0.lightened(0.25)]), PackedVector2Array())
	for i in n + 1: var u := lerpf(-0.02, 1.02, float(i) / n); line.append(_bend(h, s, u, -1.0)); back.append(_bend(h, s, u, 17.0))
	back.reverse(); line.append_array(back); line.append(line[0]); h.draw_polyline(line, Style.soft(L, 0.75), 1.3, true)
	for i in range(1, 10): h.draw_line(_bend(h, s, i / 10.0, 17.0), _bend(h, s, i / 10.0, 22.0 if i != 5 else 27.0), Style.soft(L, 0.55), 1.1)

## Left: the hull, and what the tactic draws on. Right: the shield.
static func arcs(h: Hud, r: Robot, k: float, kc: Color, sk: float, up: bool, blink: bool, t: Dictionary, ok: bool) -> void:
	var W := h.size.x; var H := h.size.y; var INK := h.INK; var DIM := h.DIM
	_gauge(h, -1.0, k, BLUE if k > 0.3 else kc, AMBER if k > 0.3 else kc); _gauge(h, 1.0, sk, Color("4aa0f0"), Color("9ce4ff"))
	h.text(Vector2(88, H * 0.285 + 22), "HEALTH:", 16, DIM, 0, h.bold); h.text(Vector2(88, H * 0.285 + 43), "%d%%" % ceili(k * 100.0), 21, INK if k > 0.3 else kc, 0, h.bold)
	h.text(Vector2(W - 82, H * 0.47), "SHIELDS:", 16, DIM, 2, h.bold); h.text(Vector2(W - 82, H * 0.47 + 21), "%d%%" % roundi(sk * 100.0) if up else "DOWN", 21, INK if up else (h.P.hot if blink else DIM), 2, h.bold)
	var y := H * 0.725 - 49.0; var w := h.text(Vector2(84, y), "[%s]" % h.key("tactic"), 15, h.P.pop if ok else DIM, 0, h.bold); h.text(Vector2(91 + w, y), String(t.name).to_upper(), 15, INK if ok else DIM, 0, h.bold)
	h.text(Vector2(84, y + 20), "%d%%" % roundi(r.band / r.band_max * 100.0), 19, INK if ok else DIM, 0, h.bold); Style.cells(h, Vector2(130, y + 9), Vector2(96, 8), r.band / r.band_max, h.P.line, 8); h._extras(r, Vector2(84, y + 40), 15) # clear of the letters round the radar

## Lower right: how it is doing in one word, the gun, and what is left in it.
static func arcs_gun(h: Hud, r: Robot, g: Dictionary) -> void:
	var W := h.size.x; var H := h.size.y; var P := h.P; var k := r.hull / maxf(r.hull_max, 1.0); var word: Array = [["NOMINAL", P.life], ["STRAINED", P.pop.lerp(AMBER, 0.6)], ["CRITICAL", P.hot]][0 if k > 0.6 else (1 if k > 0.3 else 2)]; var line := Style.soft(P.line, 0.75); var glass := Style.soft(P.panel, 1.1)
	h.draw_set_transform(Vector2(W - 312, H - 218), 0.095); var w := h.text(Vector2(2, -9), "TACTICAL VITALITY: ", 15, h.INK, 0, h.bold); h.text(Vector2(w + 2, -9), word[0], 15, word[1], 0, h.bold)
	for q: PackedVector2Array in [PackedVector2Array([Vector2(8, 0), Vector2(204, 0), Vector2(204, 62), Vector2(0, 62), Vector2(0, 8)]), PackedVector2Array([Vector2(0, 67), Vector2(204, 67), Vector2(204, 90), Vector2(196, 98), Vector2(0, 98)]), PackedVector2Array([Vector2(214, 30), Vector2(246, 30), Vector2(254, 38), Vector2(254, 98), Vector2(214, 98)])]: h.draw_colored_polygon(q, glass); q.append(q[0]); h.draw_polyline(q, line, 1.4, true)
	if g.bonk: h.text(Vector2(102, 46), g.shout, 40, P.hot, 1, h.wide)
	elif not icon(h, g.id, g.make, Rect2(6, 8, 192, 48), P.ink): h.text(Vector2(102, 38), g.nm.get_slice(" ", 0), 24, h.INK, 1, h.bold)
	var tail := "" if g.bonk or g.rest == "---" else " / %s" % g.rest; var num: String = "" if g.bonk else "%02d" % g.mag; var z := 15; while z > 10 and Style.wide(h.font, g.nm + " // ", z) > 192.0 - Style.wide(h.bold, num, 22) - Style.wide(h.font, tail, 16): z -= 1
	var x := 8.0 + h.text(Vector2(8, 89), (g.how if g.wait else g.nm) + " // ", z, P.pop if g.wait else h.INK); x += h.text(Vector2(x, 90), num, 22, g.col, 0, h.bold); h.text(Vector2(x, 89), tail, 16, h.DIM)
	if not g.bonk: Style.cells(h, Vector2(6, 57), Vector2(192, 3), g.frac, P.pop if g.wait else g.col, g.n, 1.0)
	if g.bonk: h.draw_set_transform(Vector2.ZERO); return # no grenades in a mallet round
	# a grenade, and how many there are
	var c := Vector2(234, 58); var gc: Color = P.ink if r.mun > 0 else Style.soft(h.DIM, 0.5); h.draw_circle(c, 9.0, gc, true, -1, true); h.draw_rect(Rect2(c + Vector2(-3.5, -14), Vector2(7, 6)), gc); h.draw_polyline(PackedVector2Array([c + Vector2(-3, -15), c + Vector2(6, -15), c + Vector2(11, -6)]), gc, 2.0, true); h.draw_arc(c + Vector2(-6, -14), 3.5, 0, TAU, 12, gc, 1.3, true)
	for q: float in [-3.0, 3.0]: h.draw_line(c + Vector2(-8, q), c + Vector2(8, q), Style.soft(P.dark, 0.9), 1.3); h.draw_line(c + Vector2(q, -8), c + Vector2(q, 8), Style.soft(P.dark, 0.9), 1.3)
	h.text(Vector2(234, 89), "x%d" % r.mun, 16, P.pop if r.mun > 0 else h.DIM, 1, h.bold); h.text(Vector2(234, 24), "[%s]" % h.key("throw"), 13, h.DIM, 1); if g.other != "": h.text(Vector2(4, 116), "[%s] %s" % [h.key("swap"), g.other], 14, h.DIM)
	h.draw_set_transform(Vector2.ZERO)

## The monitor: big figures in the plate at the top, two small rows beside the radar.
static func tube(h: Hud, r: Robot, k: float, kc: Color, sk: float, up: bool, blink: bool, t: Dictionary, ok: bool) -> void:
	var W := h.size.x; var H := h.size.y; var L: Color = h.P.line; var a := "HEALTH: "; var b := "%d" % ceili(r.hull); var c := " | ARMOR: "; var d := "%d" % roundi(r.shield); var z := 36; var f := h.bold; var x := W * 0.5 - Style.wide(f, a + b + c + d, z) * 0.5
	x += h.text(Vector2(x, 70), a, z, L, 0, f); x += h.text(Vector2(x, 70), b, z, h.P.life if k > 0.6 else kc, 0, f); x += h.text(Vector2(x, 70), c, z, L, 0, f); h.text(Vector2(x, 70), d, z, h.P.life if up else (h.P.hot if blink else h.DIM), 0, f)
	x = 218.0; var y := H - 92.0; h._extras(r, Vector2(x, y - 26.0), 14, 12.0)
	for e: Array in [["tactic", "%02d" % roundi(r.band / r.band_max * 100.0), r.band / r.band_max, 8, ok, String(t.name).to_upper()], ["throw", "%02d" % r.mun, r.mun / 4.0, 4, r.mun > 0, "STUN" if r.loadout.mun == "stun" else "FRAG"]]:
		if e[0] == "throw" and r.duel.on(): continue
		var col: Color = h.P.life if e[4] else h.DIM; h.text(Vector2(x, y), "%s :" % e[1], 19, col, 0, f); Style.cells(h, Vector2(x + 42, y - 13), Vector2(8 * 11, 14), e[2], col, e[3] if e[3] == 8 else 4, 3.0); h.text(Vector2(x + 138, y - 1), "[%s] %s" % [h.key(e[0]), e[5]], 14, h.INK if e[4] else h.DIM); y += 24.0
static func tube_gun(h: Hud, _r: Robot, g: Dictionary) -> void:
	var W := h.size.x; var H := h.size.y; var P := h.P; var F := PackedVector2Array([Vector2(W - 322, H - 29), Vector2(W - 322, H - 82), Vector2(W - 302, H - 104), Vector2(W - 42, H - 112), Vector2(W - 34, H - 60), Vector2(W - 62, H - 32)])
	h.draw_colored_polygon(F, Style.soft(P.panel, 1.35)); F.append(F[0]); h.draw_polyline(F, Style.soft(P.line, 0.85), 1.8, true); var col: Color = P.life if g.col == h.INK else g.col
	h.draw_set_transform(Vector2(W - 300, H - 52), -0.028); var x := 0.0
	if g.bonk: h.text(Vector2(0, 4), g.shout + " " + g.shout, 36, P.hot, 0, h.bold)
	elif g.wait: h.text(Vector2(0, 2), g.how, 34, P.pop, 0, h.bold); Style.cells(h, Vector2(0, 11), Vector2(236, 5), g.frac, P.pop, 20)
	else: x += h.text(Vector2(0, 4), "AMMO: ", 34, P.line, 0, h.bold); x += h.text(Vector2(x, 4), "%02d" % g.mag, 34, col, 0, h.bold); if g.rest != "---": x += h.text(Vector2(x, 4), " / ", 34, P.line, 0, h.bold); h.text(Vector2(x, 4), g.rest, 34, col, 0, h.bold)
	h.text(Vector2(0, -36), g.nm + (" // " + g.mode if g.mode != "" else ""), 14, h.INK, 0, h.bold); if g.other != "": h.text(Vector2(250, -70), "[%s] %s" % [h.key("swap"), g.other], 14, h.DIM, 2)
	h.draw_set_transform(Vector2.ZERO)

## The marks in the middle: four hollow bars round a square on the monitor.
static func mark(h: Hud, c: Vector2, g: float, col: Color) -> void:
	for i in 4: var d := Vector2.from_angle(i * PI * 0.5); var n := d.orthogonal() * 2.6; var a := c + d * (g + 2.0); var b := c + d * (g + 18.0); h.draw_colored_polygon(PackedVector2Array([a - n, b - n, b + n, a + n]), Style.soft(col, 0.45)); h.draw_polyline(PackedVector2Array([a - n, b - n, b + n, a + n, a - n]), Color(0, 0, 0, 0.45), 3.0); h.draw_polyline(PackedVector2Array([a - n, b - n, b + n, a + n, a - n]), col, 1.4)
	h.draw_rect(Rect2(c - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), Color(0, 0, 0, 0.5)); h.draw_rect(Rect2(c - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), col)
