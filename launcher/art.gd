extends RefCounted
## The drawn parts: the launch bay with the terminal in the middle of it, rows, release notes and the progress bar.

const Look := preload("res://look.gd")
const LINES := "shader_type canvas_item;\nvoid fragment() { vec2 q = SCREEN_UV - 0.5; float v = smoothstep(0.55, 1.05, length(q * vec2(1.15, 1.0)) * 1.35); COLOR = vec4(0.0, 0.02, 0.025, 0.13 * step(0.5, fract(FRAGCOORD.y / 3.0)) + 0.55 * v); }"

## Everything behind the list. The title, the sheet and the strip stand where the game's own menu has them.
class Backdrop extends Control:
	var bay := Look.picture("bay.jpg"); var logo := Look.picture("logo.png")
	var title := "": set = _set_title
	var side := "": set = _set_side
	func _set_title(t: String) -> void: title = t; queue_redraw()
	func _set_side(t: String) -> void: side = t; queue_redraw()
	func _init() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
	func _draw() -> void:
		var W := size.x; var H := size.y; var L := Look.LINE; var D := Look.DARK; var x := W * 0.5
		if bay: var s := Vector2(bay.get_size()); var k := maxf(W / s.x, H / s.y); draw_texture_rect(bay, Rect2((size - s * k) * 0.5, s * k), false)
		else: draw_rect(Rect2(Vector2.ZERO, size), Color("0f222b"))
		for b: Array in [[0.0, 0.92, 108.0, 0.80], [108.0, 0.80, 210.0, 0.0], [H - 190.0, 0.0, H - 70.0, 0.78], [H - 70.0, 0.78, H, 0.92]]: draw_polygon(PackedVector2Array([Vector2(0, b[0]), Vector2(W, b[0]), Vector2(W, b[2]), Vector2(0, b[2])]), PackedColorArray([Color(D, b[1]), Color(D, b[1]), Color(D, b[3]), Color(D, b[3])]))
		Look.corners(self, Rect2(22, 19, W - 44, H - 38), Look.soft(L, 0.75), 26.0)
		if logo: var k := 47.0 / 150.0; draw_texture_rect(logo, Rect2(x - (60.0 + 628.0) * k, 26.0 - 60.0 * k, 1376.0 * k, 270.0 * k), false)
		else: Look.put(self, Vector2(x, 70), "BONK BOTS", 52, Look.INK, 0.5, "t")
		Look.put(self, Vector2(x, 93), "REMOTE COMBAT SPORT // LAUNCHER", 17, Look.DIM, 0.5)
		var r := Rect2(x - 312, 134, 624, H - 228); draw_rect(r, Color(D, 0.88)); draw_rect(Rect2(r.position, Vector2(r.size.x, 22)), Color(L, 0.20)); draw_rect(r, Look.soft(L, 0.42), false, 1.5); draw_line(r.position + Vector2(0, 22), r.position + Vector2(r.size.x, 22), Look.soft(L, 0.42), 1.0); Look.corners(self, r, L, 18.0, 3.0)
		Look.put(self, r.position + Vector2(9, 17), title, 17, Look.INK, 0.0, "-Bold"); Look.put(self, Vector2(r.end.x - 9, r.position.y + 16), side, 15, L, 1.0)
		for s: float in [-1.0, 1.0]: # rulers down its sides
			var e := x + s * 318.0; for k in 41: draw_line(Vector2(e, r.position.y + r.size.y * k / 40.0), Vector2(e + s * (12 if k % 5 == 0 else 6), r.position.y + r.size.y * k / 40.0), Look.soft(L, 0.55 if k % 5 == 0 else 0.28), 1.0)
		var y := H - 86.0; var strip := PackedVector2Array([Vector2(x - 330, y), Vector2(x + 330, y), Vector2(x + 352, y + 22), Vector2(x + 352, y + 44), Vector2(x - 352, y + 44), Vector2(x - 352, y + 22)]); draw_colored_polygon(strip, Color(D, 0.9)); strip.append(strip[0]); draw_polyline(strip, Look.soft(L, 0.6), 1.5, true)

## The old screen's lines and dark corners, as in the game.
class Tube extends ColorRect:
	func _init() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; var s := Shader.new(); s.code = LINES; var m := ShaderMaterial.new(); m.shader = s; material = m

## A button with a value at its right end. `gold` keeps it lit: the one thing that matters most right now.
class Row extends Button:
	var value := Label.new()
	var about := ""
	var gold := false: set = _gild
	func _init(t: String, v: String, h: float, px: int) -> void:
		text = t; alignment = HORIZONTAL_ALIGNMENT_LEFT; custom_minimum_size = Vector2(600, h); add_theme_font_size_override("font_size", px); if px > 26: add_theme_font_override("font", Look.font("t"))
		value.text = v; value.set_anchors_and_offsets_preset(PRESET_FULL_RECT); value.offset_left = 230; value.offset_right = -22; value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.clip_text = true; value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; value.add_theme_font_override("font", Look.font("-Bold")); value.add_theme_font_size_override("font_size", 21); value.mouse_filter = MOUSE_FILTER_IGNORE; add_child(value)
		focus_entered.connect(_tint); focus_exited.connect(_tint); mouse_entered.connect(func() -> void: if focus_mode != FOCUS_NONE: grab_focus()); _tint()
	func _tint() -> void: value.add_theme_color_override("font_color", Look.DARK if has_focus() else (Look.soft(Look.DIM, 0.5) if disabled else Look.LINE))
	func lock(on: bool) -> void: disabled = on; focus_mode = FOCUS_NONE if on else FOCUS_ALL; _tint()
	func _gild(on: bool) -> void:
		gold = on; if on: add_theme_stylebox_override("normal", Look.box(Look.soft(Look.LINE, 0.24), Look.soft(Look.LINE, 0.8), Look.LINE))
		else: remove_theme_stylebox_override("normal")

## Release notes: what a version brings, to scroll through.
class Notes extends ScrollContainer:
	var _body := VBoxContainer.new(); var _at := 0.0; var _now := ""
	func _init(h: float) -> void:
		custom_minimum_size = Vector2(600, h); horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _body.size_flags_horizontal = SIZE_EXPAND_FILL; _body.add_theme_constant_override("separation", 3); add_child(_body)
	func show_notes(t: String) -> void:
		if t == _now: return
		_now = t; for c in _body.get_children(): _body.remove_child(c); c.queue_free()
		for l in t.split("\n"):
			if l == "": var gap := Control.new(); gap.custom_minimum_size.y = 6; _body.add_child(gap)
			elif l.begins_with("# "): _line(_body, l.substr(2).to_upper(), 18, Look.LINE, "-Bold")
			elif l.begins_with("• "): var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); _body.add_child(h); var dot := _line(h, ">", 18, Look.LINE, "-Bold"); dot.size_flags_horizontal = SIZE_FILL; dot.autowrap_mode = TextServer.AUTOWRAP_OFF; _line(h, l.substr(2), 18, Look.INK, "")
			else: _line(_body, l, 18, Look.INK, "")
	func _line(to: Node, t: String, px: int, col: Color, w: String) -> Label:
		var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = SIZE_EXPAND_FILL; l.size_flags_vertical = SIZE_SHRINK_BEGIN; l.add_theme_font_override("font", Look.font(w)); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); l.add_theme_constant_override("line_spacing", -3); to.add_child(l); return l
	func scroll(by: float) -> void: _at = clampf(_at + by, 0.0, maxf(0.0, _body.size.y - size.y)); scroll_vertical = int(_at)

## The steps of an update as a row of cells that light up, a bar, and what is going on.
class Bar extends Control:
	const STEPS := ["DOWNLOAD", "CHECK", "UNPACK", "PREPARE", "SWITCH"]
	var _step := 0; var _part := 0.0; var _line := ""
	func _init() -> void: custom_minimum_size = Vector2(600, 176)
	func set_to(s: int, p: float, l: String) -> void:
		if s == _step and is_equal_approx(p, _part) and l == _line: return
		_step = maxi(s, 0); _part = clampf(p, 0, 1); _line = l; queue_redraw()
	func _draw() -> void:
		var L := Look.LINE; var w := (size.x + 6.0) / 5.0
		for i in 5:
			var on := i < _step; var now := i == _step; var r := Rect2(i * w, 8, w - 6, 46); draw_rect(r, L if now else Look.soft(L, 0.30 if on else 0.06)); draw_rect(r, Look.soft(L, 0.5), false, 1.0)
			draw_string(Look.font("-Bold"), r.position + Vector2(0, 30), STEPS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Look.DARK if now else (Look.INK if on else Look.DIM))
		var n := 40; var c := size.x / n # a gauge made of cells
		for i in n: var f := clampf(_part * n - i, 0.0, 1.0); draw_rect(Rect2(i * c, 74, c - 3, 26), Look.soft(L, 0.14)); if f > 0.02: draw_rect(Rect2(i * c, 74, (c - 3) * f, 26), L)
		draw_multiline_string(Look.font(), Vector2(2, 128), _line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 4, 19, 2, Look.INK)
