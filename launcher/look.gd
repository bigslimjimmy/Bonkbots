extends RefCounted
## The game's look (src/style.gd), kept in a copy of its own so that nothing done to the game can break the launcher.
## The font is read as a plain file from the version this launcher came with, bay.jpg and logo.png lie beside this script
## (dev/harness.gd --bay). If one is missing it still works, only plainer.

const LINE := Color("74dce2"); const INK := Color("d5f3f7"); const DIM := Color("9ce1e7cc"); const POP := Color("97dfd6"); const DARK := Color("0e1c1c"); const HOT := Color("ff9a6a"); const GOOD := Color("8ff0a0")
static var at := "res://"   # where this launcher lies: a project of its own, or on Windows a folder inside the one that dev/windows/start.gd belongs to
static var _f := {}
static var _base: Font

static func home() -> String: return ProjectSettings.globalize_path(at).path_join("..").simplify_path()
static func font(w := "") -> Font: # "", "-Semibold", "-Bold", "t" for broad capitals
	if _f.has(w): return _f[w]
	if _base == null:
		var f := FontFile.new(); var p := home() + "/fonts/Inconsolata.ttf"; _base = f if FileAccess.file_exists(p) and f.load_dynamic_font(p) == OK else ThemeDB.fallback_font
	var v := FontVariation.new(); v.base_font = _base; v.fallbacks = [ThemeDB.fallback_font]; var ts := TextServerManager.get_primary_interface(); var c: Array = {"": [460, 103], "-Semibold": [600, 103], "-Bold": [800, 103], "t": [850, 132]}[w]
	v.variation_opentype = {ts.name_to_tag("wght"): float(c[0]), ts.name_to_tag("wdth"): float(c[1])}; if w == "t": v.spacing_glyph = 1
	_f[w] = v; return v
static func picture(n: String) -> Texture2D:
	var p := ProjectSettings.globalize_path(at.path_join(n)); var im := Image.new(); var b := FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
	if b.is_empty() or (im.load_jpg_from_buffer(b) if n.ends_with(".jpg") else im.load_png_from_buffer(b)) != OK: return null
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

static func soft(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, c.a * a)
static func wide(f: Font, s: String, k: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, k).x
static func corners(ci: CanvasItem, r: Rect2, col: Color, arm := 13.0, w := 2.0) -> void:
	for k in 4: var d := Vector2(1 if k % 2 else -1, 1 if k > 1 else -1); var q := r.get_center() + r.size * 0.5 * d; ci.draw_polyline(PackedVector2Array([q - Vector2(d.x * arm, 0), q, q - Vector2(0, d.y * arm)]), col, w)
static func put(ci: CanvasItem, p: Vector2, s: String, k: int, col: Color, al := 0.0, w := "-Semibold") -> void: # al: 0 from here, 0.5 around it, 1 up to here
	var f := font(w); var q := p - Vector2(wide(f, s, k) * al, 0); ci.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, 6, Color(0.01, 0.02, 0.03, 0.55)); ci.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, col)

## Background of a button: a plain sheet, a hairline, and a block at the left edge when it is the selected one.
class Slab extends StyleBox:
	var fill := Color(1, 1, 1, 0.1); var line := Color.TRANSPARENT; var mark := Color.TRANSPARENT
	func _draw(ci: RID, r: Rect2) -> void:
		if fill.a > 0.0: RenderingServer.canvas_item_add_rect(ci, r, fill)
		if line.a > 0.0: RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(0, r.size.y - 1.0), Vector2(r.size.x, 1.0)), line)
		if mark.a > 0.0: RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(6, r.size.y)), mark)
static func box(fill: Color, line := Color.TRANSPARENT, mark := Color.TRANSPARENT, side := 20.0, top := 6.0) -> Slab:
	var s := Slab.new(); s.fill = fill; s.line = line; s.mark = mark; s.content_margin_left = side; s.content_margin_right = side; s.content_margin_top = top; s.content_margin_bottom = top; return s

static func theme() -> Theme:
	var th := Theme.new(); th.default_font = font("-Semibold"); th.default_font_size = 23; var on := box(LINE, LINE, INK)
	for e: Array in [["normal", box(soft(LINE, 0.055), soft(LINE, 0.20))], ["hover", box(soft(LINE, 0.14), soft(LINE, 0.5))], ["focus", on], ["pressed", on], ["disabled", box(soft(LINE, 0.03))]]: th.set_stylebox(e[0], "Button", e[1])
	for k in ["font_color", "font_hover_color"]: th.set_color(k, "Button", INK)
	for k in ["font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: th.set_color(k, "Button", DARK)
	th.set_color("font_disabled_color", "Button", soft(DIM, 0.5)); th.set_color("font_color", "Label", INK)
	for e: Array in [["scroll", 0.06], ["scroll_focus", 0.06], ["grabber", 0.7], ["grabber_highlight", 0.9], ["grabber_pressed", 0.9]]: th.set_stylebox(e[0], "VScrollBar", box(soft(LINE, e[1]), Color.TRANSPARENT, Color.TRANSPARENT, 3.0))
	return th
