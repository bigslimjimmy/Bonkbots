class_name Style
## How everything flat looks: a pilot's terminal. One monospaced face (Inconsolata, drawn after Consolas), thin lines, corner
## brackets, solid blocks for whatever is selected, and one colour of light: the visor's, which is the robot's own unless
## the pilot has picked another in the settings.

## The light each kind sees by, unless the pilot picks another in the settings.
const KIN := {"anthro": "74dce2", "xeno": "b27cff"}
## What the visor is tinted when it follows the arena.
const VISOR := {"shatterbelt": "9fb4ff", "redline": "ff9d4d", "spindle": "7fe6c4", "whiteout": "8fdcff", "cinder": "ffb648", "verdant": "f0c95c", "quarantine": "a6f06a", "overgrowth": "6fe3a4", "vesper": "c8a2ff", "narrows": "5fe8ff", "longdrop": "ffc46a", "plant": "ffa04d", "brood": "8dff7a", "cloudbreak": "ffa8dc", "meridian": "9fdcff"}
const HOT := Color("ff5a3c")
const OK := Color("8ff0a0")

static func tint(arena := "") -> Color:
	var pick: String = Game.data.set.get("visor", "robot"); if pick == "robot": return Color(KIN[Game.data.get("kind", "anthro")])
	return Color(Defs.GLOWS[pick]) if Defs.GLOWS.has(pick) else Color(VISOR.get(arena, "8fdcff"))

## Everything drawn in one tint: ink for what matters, dim for its labels, line for drawing, panel for the glass behind it.
static func palette(c: Color) -> Dictionary:
	var ink := c.lerp(Color("fbfdff"), 0.72); var low := Color.from_hsv(c.h, minf(c.s, 0.75), 0.075)
	return {life = Color("74d86a"), alt = Color("8ce8e0"), ink = ink, dim = Color(c.lerp(Color("e6ecf0"), 0.35), 0.80), line = c, hot = HOT, ok = OK, pop = c.lerp(Color("ffe9b0"), 0.25), panel = Color(low, 0.62), bar = c, dark = Color.from_hsv(c.h, minf(c.s, 0.7), 0.11)}

static var _f := {}
static func font(w := "") -> Font: # "", "-Semibold", "-Bold", "-Narrow"
	if not _f.has(w): _f[w] = _cut({"": 460, "-Semibold": 600, "-Bold": 800, "-Narrow": 700}[w], 82.0 if w == "-Narrow" else 103.0)
	return _f[w]
static func title() -> Font: # broad capitals
	if not _f.has("t"): _f.t = _cut(850, 132.0); _f.t.spacing_glyph = 1
	return _f.t
static func _cut(weight: float, width: float) -> FontVariation:
	var v := FontVariation.new(); v.base_font = load("res://fonts/Inconsolata.ttf"); v.fallbacks = [ThemeDB.fallback_font]; var ts := TextServerManager.get_primary_interface()
	v.variation_opentype = {ts.name_to_tag("wght"): weight, ts.name_to_tag("wdth"): width}; return v

## The wordmark (dev/logo.gd), its middle at p.x and its letters h tall from p.y down, with the light it throws.
const MARK := Vector2(1256, 150)
static var _mark: Texture2D # kept: a canvas only remembers which texture it was, not the texture
static func logo(ci: CanvasItem, p: Vector2, h: float, P: Dictionary, al := 0.5) -> void:
	if _mark == null: _mark = load("res://tex/logo.res")
	var T := _mark; var k := h / MARK.y; var r := Rect2(p - Vector2(60.0 + MARK.x * al, 60.0) * k, Vector2(1376, 270) * k); var c: Color = P.line
	ci.draw_texture_rect_region(T, r, Rect2(0, 270, 1376, 270), Color(c.lightened(0.1), 0.62)); ci.draw_texture_rect_region(T, r, Rect2(0, 0, 1376, 270), P.ink)
static func soft(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, c.a * a)
static func wide(f: Font, s: String, size_: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x

## Dark glass with the corners marked: the frame round everything.
static func frame(ci: CanvasItem, r: Rect2, P: Dictionary, a := 1.0, arm := 13.0) -> void:
	var c0 := soft(P.panel, 1.10 * a); var c1 := soft(P.panel, 0.72 * a); ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([c0, c0, c1, c1])); corners(ci, r, soft(P.line, 0.95 * a), arm)
	ci.draw_line(r.position + Vector2(arm + 4, 0), Vector2(r.end.x - arm - 4, r.position.y), soft(P.line, 0.22 * a), 1.0); ci.draw_line(Vector2(r.position.x + arm + 4, r.end.y), r.end - Vector2(arm + 4, 0), soft(P.line, 0.22 * a), 1.0)
static func corners(ci: CanvasItem, r: Rect2, col: Color, arm := 13.0, w := 2.0) -> void:
	for k in 4: var d := Vector2(1 if k % 2 else -1, 1 if k > 1 else -1); var q := r.get_center() + r.size * 0.5 * d; ci.draw_polyline(PackedVector2Array([q - Vector2(d.x * arm, 0), q, q - Vector2(0, d.y * arm)]), col, w)
## A gauge made of cells.
static func cells(ci: CanvasItem, p: Vector2, sz: Vector2, k: float, col: Color, n: int, gap := 2.0) -> void:
	var w := sz.x / n
	for i in n: var f := clampf(k * n - i, 0.0, 1.0); ci.draw_rect(Rect2(p + Vector2(i * w, 0), Vector2(w - gap, sz.y)), soft(col, 0.16)); if f > 0.02: ci.draw_rect(Rect2(p + Vector2(i * w, 0), Vector2((w - gap) * f, sz.y)), col)

## Background of a button or a panel: a plain sheet, a hairline, and a block at the left edge when it is the selected one.
class Slab extends StyleBox:
	var fill := Color(1, 1, 1, 0.1); var line := Color(1, 1, 1, 0.3); var mark := Color.TRANSPARENT
	func _draw(ci: RID, r: Rect2) -> void:
		if fill.a > 0.0: RenderingServer.canvas_item_add_rect(ci, r, fill)
		if line.a > 0.0: RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(0, r.size.y - 1.0), Vector2(r.size.x, 1.0)), line)
		if mark.a > 0.0: RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(6, r.size.y)), mark)

static func box(fill: Color, line := Color.TRANSPARENT, mark := Color.TRANSPARENT) -> Slab:
	var s := Slab.new(); s.fill = fill; s.line = line; s.mark = mark; s.content_margin_left = 20; s.content_margin_right = 20; s.content_margin_top = 6; s.content_margin_bottom = 6; return s
static func thin(c: Color) -> Slab: var s := box(c); s.content_margin_left = 3; s.content_margin_right = 3; return s

static func theme(P: Dictionary) -> Theme:
	var th := Theme.new(); th.default_font = font("-Semibold"); th.default_font_size = 23; var L: Color = P.line; var on := box(L, L, P.ink)
	th.set_stylebox("normal", "Button", box(soft(L, 0.055), soft(L, 0.20))); th.set_stylebox("hover", "Button", box(soft(L, 0.14), soft(L, 0.5)))
	th.set_stylebox("focus", "Button", on); th.set_stylebox("pressed", "Button", on); th.set_stylebox("disabled", "Button", box(soft(L, 0.03)))
	for k in ["font_color", "font_hover_color"]: th.set_color(k, "Button", P.ink)
	for k in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: th.set_color(k, "Button", P.dark)
	th.set_color("font_color", "Label", P.ink)
	for st in ["scroll", "scroll_focus"]: th.set_stylebox(st, "VScrollBar", thin(soft(L, 0.06)))
	for st in ["grabber", "grabber_highlight", "grabber_pressed"]: th.set_stylebox(st, "VScrollBar", thin(soft(L, 0.7)))
	return th
