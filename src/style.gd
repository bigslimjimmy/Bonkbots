class_name Style
## How everything flat looks: Selawik, thin drawn lines, and two palettes. "sun" is gold vines and leaf green for the
## worlds people grew; "tech" is ice glass and amber for the ones they bolted together.

const SUN := {ink = Color("f7f6ee"), dim = Color(0.95, 0.95, 0.88, 0.70), line = Color("f2cd84"), hot = Color("ff8f5a"), ok = Color("9be08a"), pop = Color("f2cf63"), panel = Color(0.07, 0.10, 0.08, 0.50), bar = Color("f6c661")}
const TECH := {ink = Color("eef7f8"), dim = Color(0.80, 0.91, 0.94, 0.64), line = Color("9fd6de"), hot = Color("ff7a5c"), ok = Color("8fe39a"), pop = Color("f2c65c"), panel = Color(0.05, 0.11, 0.14, 0.52), bar = Color("9be4f5")}

static var _f := {}
static func font(w := "") -> Font: # "", "-Semibold", "-Bold"
	if not _f.has(w): var v := FontVariation.new(); v.base_font = load("res://fonts/Selawik%s.ttf" % w); v.fallbacks = [ThemeDB.fallback_font]; _f[w] = v
	return _f[w]
static func title() -> Font: # capitals with air between them
	if not _f.has("t"): var v := FontVariation.new(); v.base_font = load("res://fonts/Selawik-Semibold.ttf"); v.fallbacks = [ThemeDB.fallback_font]; v.spacing_glyph = 6; _f.t = v
	return _f.t

static func soft(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, c.a * a)

## Four-sided panel whose sides lean in towards the top, like the bunker in the sketchbook.
static func slab(r: Rect2, lean := 6.0) -> PackedVector2Array: return PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(r.size.x - lean, 0), r.end, r.position + Vector2(0, r.size.y)])
static func loop(p: PackedVector2Array) -> PackedVector2Array: var q := p.duplicate(); q.append(p[0]); return q

## A stem that grows from a in direction d, with leaves either side.
static func vine(ci: CanvasItem, a: Vector2, d: Vector2, L: float, col: Color, leaves := 4, curl := 10.0, w := 1.5) -> void:
	var n := Vector2(-d.y, d.x); var P := PackedVector2Array(); for k in 17: var t := k / 16.0; P.append(a + d * L * t + n * sin(t * PI * 2.0) * curl * 0.35 * (1.0 - t * 0.3))
	ci.draw_polyline(P, col, w, true)
	for k in leaves: var t := (k + 0.7) / (leaves + 0.2); var i := int(t * 16); var s := 1.0 if k % 2 else -1.0; leaf(ci, P[i], (d * 0.8 + n * s).normalized(), curl * (1.15 - t * 0.4), col, w * 0.8)
static func leaf(ci: CanvasItem, a: Vector2, d: Vector2, L: float, col: Color, w := 1.2, fill := 0.22) -> void:
	var n := Vector2(-d.y, d.x) * L * 0.27; var P := PackedVector2Array(); for k in 7: var t := k / 6.0; P.append(a + d * L * t + n * sin(t * PI))
	for k in range(5, 0, -1): var t := k / 6.0; P.append(a + d * L * t - n * sin(t * PI))
	ci.draw_colored_polygon(P, soft(col, fill)); ci.draw_polyline(loop(P), col, w, true); ci.draw_line(a, a + d * L * 0.8, soft(col, 0.7), w * 0.7, true)
static func sun(ci: CanvasItem, c: Vector2, r: float, col: Color, w := 1.6, turn := 0.0) -> void:
	ci.draw_circle(c, r * 0.52, soft(col, 0.85), true, -1, true); ci.draw_arc(c, r * 0.72, 0, TAU, 28, soft(col, 0.6), w * 0.7, true)
	for k in 12: var d := Vector2.from_angle(k * TAU / 12 + turn); ci.draw_line(c + d * r * 0.92, c + d * r * (1.45 if k % 2 == 0 else 1.2), col, w, true)

## Leaded stained glass, for backing panels.
static func panes(ci: CanvasItem, c: Vector2, r0: float, r1: float, a0: float, a1: float, n: int, cols: Array, alpha: float, lead: Color) -> void:
	for k in n:
		var a := lerpf(a0, a1, k / float(n)); var b := lerpf(a0, a1, (k + 1) / float(n)); var m := (r0 + r1) * (0.44 + 0.10 * (k % 3))
		for e: Array in [[r0, m, 0], [m, r1, 1]]: var P := PackedVector2Array([c + Vector2.from_angle(a) * e[0], c + Vector2.from_angle(b) * e[0], c + Vector2.from_angle(b) * e[1], c + Vector2.from_angle(a) * e[1]]); ci.draw_colored_polygon(P, Color(cols[(k + e[2] * 2) % cols.size()], alpha)); ci.draw_polyline(loop(P), lead, 1.5, true)

## Button and panel background with leaning sides and a lead line.
class Slab extends StyleBox:
	var fill := Color(1, 1, 1, 0.1); var line := Color(1, 1, 1, 0.3); var mark := Color.TRANSPARENT; var lean := 7.0
	func _draw(ci: RID, r: Rect2) -> void:
		var p := Style.slab(r, lean); var cs := PackedColorArray([fill, fill, fill.darkened(0.25), fill.darkened(0.25)]); RenderingServer.canvas_item_add_polygon(ci, p, cs)
		if line.a > 0.0: RenderingServer.canvas_item_add_polyline(ci, Style.loop(p), PackedColorArray([line]), 1.5, true)
		if mark.a > 0.0: var q := PackedVector2Array([p[0] + Vector2(3, 3), p[0] + Vector2(8, 3), p[3] + Vector2(8, -3), p[3] + Vector2(3, -3)]); RenderingServer.canvas_item_add_polygon(ci, q, PackedColorArray([mark]))

static func box(fill: Color, line := Color.TRANSPARENT, mark := Color.TRANSPARENT, lean := 7.0) -> Slab:
	var s := Slab.new(); s.fill = fill; s.line = line; s.mark = mark; s.lean = lean; s.content_margin_left = 20; s.content_margin_right = 20; s.content_margin_top = 7; s.content_margin_bottom = 7; return s

static func thin(c: Color) -> Slab: var s := box(c, Color.TRANSPARENT, Color.TRANSPARENT, 0.0); s.content_margin_left = 3; s.content_margin_right = 3; return s

static func theme() -> Theme:
	var th := Theme.new(); th.default_font = font("-Semibold"); th.default_font_size = 21; var L := SUN.line
	th.set_stylebox("normal", "Button", box(Color(0.96, 0.88, 0.70, 0.07), soft(L, 0.20))); th.set_stylebox("hover", "Button", box(Color(0.96, 0.88, 0.70, 0.14), soft(L, 0.4)))
	th.set_stylebox("focus", "Button", box(Color(0.95, 0.72, 0.30, 0.24), soft(L, 0.95), Color("9be08a"))); th.set_stylebox("pressed", "Button", box(Color(0.95, 0.72, 0.30, 0.36), L)); th.set_stylebox("disabled", "Button", box(Color(0.6, 0.6, 0.5, 0.05)))
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: th.set_color(k, "Button", SUN.ink)
	th.set_color("font_color", "Label", SUN.ink)
	for st in ["scroll", "scroll_focus"]: th.set_stylebox(st, "VScrollBar", thin(Color(1, 1, 1, 0.05)))
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]: th.set_stylebox(st, "VScrollBar", thin(soft(L, 0.6)))
	return th
