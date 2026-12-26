extends RefCounted
## The garage's look (src/style.gd), kept in a copy of its own so that nothing done to the game can break the launcher.
## Fonts and the emblem are read as plain files from the version this launcher came with. If one is missing it still works, only plainer.

const INK := Color("f7f6ee"); const DIM := Color("cfcab2"); const LINE := Color("f2cd84"); const HOT := Color("ff9a6a"); const GOOD := Color("9be08a"); const POP := Color("f2cf63"); const DARK := Color("1f2a1c")
const GLASS := ["2f8f83", "d99a3c", "6f9a44", "b8553a", "3d6fa0"]
static var _f := {}

static func home() -> String: return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
static func font(w := "", air := 0) -> Font:
	var k := w + str(air)
	if not _f.has(k):
		var v := FontVariation.new(); v.base_font = ThemeDB.fallback_font; v.fallbacks = [ThemeDB.fallback_font]; v.spacing_glyph = air; _f[k] = v
		var f := FontFile.new(); var p := home() + "/fonts/Selawik%s.ttf" % w
		if FileAccess.file_exists(p) and f.load_dynamic_font(p) == OK: v.base_font = f
	return _f[k]

## The skull robot when the game has one, else the game's icon.
static func emblem(px: float) -> Texture2D:
	for p: String in ["/ui/UI_Logo_SkullBot.svg", "/UI_Logo_SkullBot.svg", "/icon.svg"]:
		var t := FileAccess.get_file_as_string(home() + p) if FileAccess.file_exists(home() + p) else ""; var im := Image.new()
		if t == "" or im.load_svg_from_string(t, 1.0) != OK or im.is_empty(): continue
		if im.load_svg_from_string(t, clampf(px / maxf(im.get_width(), im.get_height()), 0.05, 16.0)) != OK: continue
		im.generate_mipmaps(); var x := ImageTexture.create_from_image(im); if p == "/icon.svg": x.set_meta("icon", true)
		return x
	return null

static func soft(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, c.a * a)
static func loop(p: PackedVector2Array) -> PackedVector2Array: var q := p.duplicate(); q.append(p[0]); return q
static func slab(r: Rect2, lean := 6.0) -> PackedVector2Array: return PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(r.size.x - lean, 0), r.end, r.position + Vector2(0, r.size.y)])

static func vine(ci: CanvasItem, a: Vector2, d: Vector2, L: float, col: Color, leaves := 4, curl := 10.0, w := 1.5) -> void:
	var n := Vector2(-d.y, d.x); var P := PackedVector2Array()
	for k in 25: var t := k / 24.0; P.append(a + d * L * t + n * sin(t * PI * 2.0) * curl * 0.35 * (1.0 - t * 0.3))
	ci.draw_polyline(P, col, w, true)
	for k in leaves: var t := (k + 0.7) / (leaves + 0.2); var s := 1.0 if k % 2 else -1.0; leaf(ci, P[int(t * 24)], (d * 0.8 + n * s).normalized(), curl * (1.15 - t * 0.4), col, w * 0.8)
static func leaf(ci: CanvasItem, a: Vector2, d: Vector2, L: float, col: Color, w := 1.2, fill := 0.22) -> void:
	var n := Vector2(-d.y, d.x) * L * 0.27; var P := PackedVector2Array()
	for k in 7: var t := k / 6.0; P.append(a + d * L * t + n * sin(t * PI))
	for k in range(5, 0, -1): var t := k / 6.0; P.append(a + d * L * t - n * sin(t * PI))
	ci.draw_colored_polygon(P, soft(col, fill)); ci.draw_polyline(loop(P), col, w, true); ci.draw_line(a, a + d * L * 0.8, soft(col, 0.7), w * 0.7, true)
static func sun(ci: CanvasItem, c: Vector2, r: float, col: Color, w := 1.6, turn := 0.0) -> void:
	ci.draw_circle(c, r * 0.52, soft(col, 0.85), true, -1, true); ci.draw_arc(c, r * 0.72, 0, TAU, 28, soft(col, 0.6), w * 0.7, true)
	for k in 12: var d := Vector2.from_angle(k * TAU / 12 + turn); ci.draw_line(c + d * r * 0.92, c + d * r * (1.45 if k % 2 == 0 else 1.2), col, w, true)

## One pane of a round window: from angle a to b, from radius r0 to r1. `lit` makes the inner edge brighter, as if the light sat in the middle.
static func pane(ci: CanvasItem, c: Vector2, r0: float, r1: float, a: float, b: float, col: Color, lead: Color, lit := 0.0, w := 2.0) -> void:
	var P := PackedVector2Array(); var C := PackedColorArray(); var n := maxi(2, int((b - a) * r1 / 14.0))
	for k in n + 1: P.append(c + Vector2.from_angle(lerpf(a, b, k / float(n))) * r1); C.append(col.darkened(0.28))
	for k in range(n, -1, -1): P.append(c + Vector2.from_angle(lerpf(a, b, k / float(n))) * r0); C.append(col.lightened(lit))
	ci.draw_polygon(P, C); ci.draw_polyline(loop(P), lead, w, true)

class Slab extends StyleBox:
	var fill := Color(1, 1, 1, 0.1); var line := Color.TRANSPARENT; var mark := Color.TRANSPARENT; var lean := 7.0
	func _draw(ci: RID, r: Rect2) -> void:
		var p := PackedVector2Array([r.position + Vector2(lean, 0), r.position + Vector2(r.size.x - lean, 0), r.end, r.position + Vector2(0, r.size.y)])
		RenderingServer.canvas_item_add_polygon(ci, p, PackedColorArray([fill, fill, fill.darkened(0.25), fill.darkened(0.25)])); var q := p.duplicate(); q.append(p[0])
		if line.a > 0.0: RenderingServer.canvas_item_add_polyline(ci, q, PackedColorArray([line]), 1.8, true)
		if mark.a > 0.0: RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([p[0] + Vector2(3, 3), p[0] + Vector2(9, 3), p[3] + Vector2(9, -3), p[3] + Vector2(3, -3)]), PackedColorArray([mark]))

static func box(fill: Color, line := Color.TRANSPARENT, mark := Color.TRANSPARENT, lean := 7.0, side := 22.0, top := 7.0) -> Slab:
	var s := Slab.new(); s.fill = fill; s.line = line; s.mark = mark; s.lean = lean; s.content_margin_left = side; s.content_margin_right = side; s.content_margin_top = top; s.content_margin_bottom = top; return s

static func theme() -> Theme:
	var th := Theme.new(); th.default_font = font("-Semibold"); th.default_font_size = 22; var gold := Color(0.95, 0.72, 0.30)
	for e: Array in [["normal", box(Color(0.96, 0.88, 0.70, 0.08), soft(LINE, 0.22))], ["hover", box(Color(0.96, 0.88, 0.70, 0.15), soft(LINE, 0.45))], ["focus", box(Color(gold, 0.26), LINE, GOOD)], ["pressed", box(Color(gold, 0.40), LINE, GOOD)], ["disabled", box(Color(0.6, 0.6, 0.5, 0.05), soft(LINE, 0.08))]]: th.set_stylebox(e[0], "Button", e[1])
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: th.set_color(k, "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(DIM, 0.55)); th.set_color("font_color", "Label", INK)
	for e: Array in [["scroll", Color(1, 1, 1, 0.05)], ["scroll_focus", Color(1, 1, 1, 0.05)], ["grabber", soft(LINE, 0.6)], ["grabber_highlight", LINE], ["grabber_pressed", LINE]]: th.set_stylebox(e[0], "VScrollBar", box(e[1], Color.TRANSPARENT, Color.TRANSPARENT, 0.0, 4.0))
	return th
