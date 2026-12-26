extends RefCounted
## The drawn parts: the leaning panel, the round window with the emblem, the card with the news, menu rows and the progress bar.

const Look := preload("res://look.gd")

## A button with a value at its right end. `gold` fills it for the one thing that matters most right now.
class Row extends Button:
	var value := Label.new()
	var about := ""
	var gold := false: set = _gild
	func _init(t: String, v: String, h: float, px: int) -> void:
		text = t; alignment = HORIZONTAL_ALIGNMENT_LEFT; custom_minimum_size = Vector2(590, h); add_theme_font_size_override("font_size", px)
		value.text = v; value.set_anchors_and_offsets_preset(PRESET_FULL_RECT); value.offset_left = 240; value.offset_right = -24; value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.clip_text = true; value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; value.add_theme_font_size_override("font_size", 21); value.mouse_filter = MOUSE_FILTER_IGNORE; add_child(value)
		focus_entered.connect(_tint); focus_exited.connect(_tint); mouse_entered.connect(grab_focus); _tint()
	func _tint() -> void: value.add_theme_color_override("font_color", Look.DARK if gold and has_focus() else (Color(Look.DIM, 0.6) if disabled else Look.POP))
	func lock(on: bool) -> void: disabled = on; focus_mode = FOCUS_NONE if on else FOCUS_ALL; _tint()
	func _gild(on: bool) -> void:
		gold = on; var fill := {normal = Color("80602a"), hover = Color("d99a3c"), focus = Color("f0b64c"), pressed = Color("ffd070")}
		for k: String in fill:
			var c := "font_color" if k == "normal" else "font_%s_color" % k
			if on: add_theme_stylebox_override(k, Look.box(fill[k], Look.LINE, Look.GOOD if k == "focus" else Color.TRANSPARENT, 9.0)); add_theme_color_override(c, Look.INK if k == "normal" else Look.DARK)
			else: remove_theme_stylebox_override(k); remove_theme_color_override(c)
		_tint()

class Backdrop extends Control:
	var glow := GradientTexture2D.new()
	var logo: Texture2D
	func _init() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray([Color(1.0, 0.80, 0.42, 0.55), Color(0.93, 0.62, 0.26, 0.24), Color(0.45, 0.42, 0.2, 0.08), Color(0.2, 0.3, 0.2, 0.0)])
		glow.gradient = g; glow.fill = GradientTexture2D.FILL_RADIAL; glow.fill_from = Vector2(0.5, 0.5); glow.fill_to = Vector2(1.0, 0.5); glow.width = 256; glow.height = 256; logo = Look.emblem(512); resized.connect(queue_redraw)
	func _draw() -> void:
		var W := size.x; var H := size.y; var L := Look.LINE
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), PackedColorArray([Color("16241d"), Color("233126"), Color("0c1310"), Color("0a0f0c")]))
		# the window, lit from behind
		var c := Vector2((712 + W) * 0.5, 262); var R := 214.0; var lead := Color("15110a"); draw_texture_rect(glow, Rect2(c - Vector2.ONE * 430, Vector2.ONE * 860), false)
		for k in 16: var a := k * TAU / 16 + 0.1; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.055) * 620, c + Vector2.from_angle(a + 0.055) * 620]), Color(1.0, 0.86, 0.55, 0.035))
		draw_circle(c, R + 9, Color("0d0b07"), true, -1, true)
		for k in 36: Look.pane(self, c, R - 24, R, k * TAU / 36, (k + 1) * TAU / 36, Color(["d99a3c", "6f9a44", "d99a3c", "2f8f83"][k % 4]).darkened(0.08 * (k % 3)), lead, 0.06, 2.4)
		for k in 12:
			var a := (k - 0.5) * TAU / 12; var b := (k + 0.5) * TAU / 12; var m := (a + b) * 0.5
			Look.pane(self, c, 116, R - 24, a, b, Color(["2f8f83", "3d6fa0"][k % 2]).darkened(0.12), lead, 0.10, 2.4)
			var P := PackedVector2Array(); var C := PackedColorArray() # a petal set into each pane
			for i in 9: var t := i / 8.0; P.append(c + Vector2.from_angle(m - sin(t * PI) * 0.17) * lerpf(118, R - 30, t)); C.append(Color(["e8a63f", "c9573a", "86b04e"][k % 3]).lightened(0.32 * (1.0 - t)))
			for i in range(7, 0, -1): var t := i / 8.0; P.append(c + Vector2.from_angle(m + sin(t * PI) * 0.17) * lerpf(118, R - 30, t)); C.append(Color(["e8a63f", "c9573a", "86b04e"][k % 3]).lightened(0.32 * (1.0 - t)))
			draw_polygon(P, C); draw_polyline(Look.loop(P), lead, 2.4, true); draw_line(P[0], P[8], Color(lead, 0.7), 1.6, true)
		draw_circle(c, 118, Color("0d0b07"), true, -1, true); draw_circle(c, 112, Color("101b16"), true, -1, true); draw_arc(c, 105, 0, TAU, 72, Look.soft(L, 0.75), 1.6, true)
		draw_arc(c, R + 9, 0, TAU, 96, Look.soft(L, 0.9), 2.2, true); draw_arc(c, R + 15, 0, TAU, 96, Look.soft(L, 0.35), 1.4, true)
		if logo and logo.has_meta("icon"): # the icon is a square tile: cut round, so that it sits in the frame
			var P := PackedVector2Array(); var U := PackedVector2Array()
			for k in 72: var d := Vector2.from_angle(k * TAU / 72); P.append(c + d * 103.0); U.append(Vector2(0.5, 0.5) + d * 0.45)
			draw_polygon(P, PackedColorArray([Color.WHITE]), U, logo); draw_arc(c, 103, 0, TAU, 72, Look.soft(L, 0.75), 1.8, true)
		elif logo: var s := Vector2(logo.get_size()); s *= 176.0 / maxf(s.x, s.y); draw_texture_rect(logo, Rect2(c - s * 0.5, s), false)
		else: draw_string(Look.font("-Bold"), c + Vector2(-100, 24), "BB", HORIZONTAL_ALIGNMENT_CENTER, 200, 72, Look.INK)
		# the leaning panel, with the garage's leaded edge
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(664, 0), Vector2(712, H), Vector2(0, H)]), Color(0.055, 0.095, 0.075, 0.96)); var k0 := Vector2(0, H + 30)
		for k in 7: Look.pane(self, k0, 250, 560, -PI * 0.5 + k * 0.21, -PI * 0.5 + (k + 1) * 0.21, Color(Look.GLASS[k % 5], 0.045), Look.soft(L, 0.05), 0.0, 1.4)
		for k in 13:
			var a := k / 13.0; var b := (k + 1) / 13.0; var P := PackedVector2Array([Vector2(664 + 48 * a, H * a), Vector2(680 + 48 * a, H * a), Vector2(680 + 48 * b, H * b), Vector2(664 + 48 * b, H * b)])
			draw_colored_polygon(P, Color(Look.GLASS[(k * 3) % 5]).darkened(0.12)); draw_polyline(Look.loop(P), Look.soft(L, 0.85), 1.6, true)
		Look.sun(self, Vector2(68, 68), 19, L, 2.0); draw_string(Look.font("-Bold"), Vector2(110, 84), "BONK BOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Look.INK)
		Look.vine(self, Vector2(110, 108), Vector2.RIGHT, 510, Look.soft(L, 0.85), 14, 11.0, 1.5); draw_line(Vector2(46, H - 190), Vector2(640, H - 190), Look.soft(L, 0.30), 1.2, true)
		# corner lines and leaves
		draw_polyline(PackedVector2Array([Vector2(W - 200, 22), Vector2(W - 42, 22), Vector2(W - 28, 36), Vector2(W - 28, 170)]), Look.soft(L, 0.7), 1.6, true); Look.leaf(self, Vector2(W - 28, 170), Vector2(-0.35, 1).normalized(), 18, L); Look.leaf(self, Vector2(W - 200, 22), Vector2(-1, 0.35).normalized(), 18, L)

## Release notes. A glance on most pages, a tall sheet to read on the notes page.
class Card extends Control:
	var wide := false: set = _shape
	var _head := Label.new(); var _body := VBoxContainer.new(); var _box := ScrollContainer.new(); var _fade := TextureRect.new(); var _at := 0.0; var _now := ""
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_head.add_theme_font_override("font", Look.font("-Semibold", 4)); _head.add_theme_font_size_override("font_size", 21); _head.add_theme_color_override("font_color", Look.POP); add_child(_head)
		_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; add_child(_box); _body.size_flags_horizontal = SIZE_EXPAND_FILL; _body.add_theme_constant_override("separation", 5); _box.add_child(_body)
		var g := Gradient.new(); g.colors = PackedColorArray([Color(0.045, 0.07, 0.055, 0.0), Color(0.045, 0.07, 0.055, 1.0)]); var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2.ZERO; t.fill_to = Vector2(0, 0.8); t.width = 4; t.height = 64; _fade.texture = t; _fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _fade.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_fade); resized.connect(func() -> void: wide = wide)
	func _rect() -> Rect2: return Rect2(748, 40 if wide else 520, size.x - 748 - 44, size.y - (40 if wide else 520) - 36)
	func _shape(w: bool) -> void:
		wide = w; var r := _rect(); _head.position = r.position + Vector2(28, 14); _box.position = r.position + Vector2(28, 58); _box.size = r.size - Vector2(46, 70); _box.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if wide else ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_fade.position = Vector2(_box.position.x - 10, _box.position.y + _box.size.y - 44); _fade.size = Vector2(_box.size.x, 46); _at = 0.0; _box.scroll_vertical = 0; queue_redraw(); _dim.call_deferred()
	func _dim() -> void: _fade.visible = _body.size.y > _box.size.y + 4 and _at < _body.size.y - _box.size.y - 4
	func show_notes(v: String, t: String, new: bool) -> void:
		_head.text = ("NEW IN %s" if new else "YOU HAVE %s") % v if v != "" else "NO VERSION HERE"
		if t == _now: return
		_now = t; for c in _body.get_children(): _body.remove_child(c); c.queue_free()
		for l in t.split("\n"):
			if l == "": var gap := Control.new(); gap.custom_minimum_size.y = 6; _body.add_child(gap)
			elif l.begins_with("# "): _line(_body, l.substr(2).to_upper(), 19, Look.LINE, Look.font("-Semibold", 2))
			elif l.begins_with("• "): var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); _body.add_child(h); var dot := _line(h, "•", 20, Look.GOOD, Look.font("-Bold")); dot.size_flags_horizontal = SIZE_FILL; dot.autowrap_mode = TextServer.AUTOWRAP_OFF; _line(h, l.substr(2), 20, Color("e9e4cf"), Look.font())
			else: _line(_body, l, 20, Color("e9e4cf"), Look.font())
		_dim.call_deferred()
	func _line(to: Node, t: String, px: int, col: Color, f: Font) -> Label:
		var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = SIZE_EXPAND_FILL; l.size_flags_vertical = SIZE_SHRINK_BEGIN; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); to.add_child(l); return l
	func scroll(by: float) -> void: _at = clampf(_at + by, 0.0, maxf(0.0, _body.size.y - _box.size.y)); _box.scroll_vertical = int(_at); _dim()
	func _draw() -> void:
		var r := _rect(); draw_colored_polygon(Look.slab(r, 9.0), Color(0.045, 0.07, 0.055, 0.98 if wide else 0.90)); draw_polyline(Look.loop(Look.slab(r, 9.0)), Look.soft(Look.LINE, 0.55), 1.6, true)
		draw_line(r.position + Vector2(28, 48), r.position + Vector2(r.size.x - 28, 48), Look.soft(Look.LINE, 0.3), 1.2, true)

## The steps of an update as a row of panes that light up, a bar, and what is going on.
class Bar extends Control:
	const STEPS := ["Download", "Check", "Unpack", "Prepare", "Switch"]
	var _step := 0; var _part := 0.0; var _line := ""
	func _init() -> void: custom_minimum_size = Vector2(590, 176)
	func set_to(s: int, p: float, l: String) -> void:
		if s == _step and is_equal_approx(p, _part) and l == _line: return
		_step = maxi(s, 0); _part = clampf(p, 0, 1); _line = l; queue_redraw()
	func _draw() -> void:
		var L := Look.LINE; var w := size.x / 5.0
		for i in 5:
			var on := i < _step; var now := i == _step; var r := Rect2(i * w, 4, w - 6, 58); var c := Color(Look.GLASS[[2, 0, 4, 1, 2][i]])
			draw_colored_polygon(Look.slab(r, 5.0), c.darkened(0.1) if on else (Color(c, 0.5) if now else Color(1, 1, 1, 0.04))); draw_polyline(Look.loop(Look.slab(r, 5.0)), Look.soft(L, 1.0 if now else 0.4), 2.0 if now else 1.4, true)
			draw_string(Look.font("-Semibold"), r.position + Vector2(0, 36), STEPS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Look.INK if on or now else Color(Look.DIM, 0.7))
		var b := Rect2(0, 80, size.x - 6, 30); draw_colored_polygon(Look.slab(b, 4.0), Color(1, 1, 1, 0.06))
		if _part > 0.0: var f := Rect2(0, 80, maxf((size.x - 6) * _part, 12.0), 30); draw_polygon(Look.slab(f, 4.0), PackedColorArray([Color("f6c661"), Color("9be08a"), Color("6f9a44"), Color("b9822c")]))
		draw_polyline(Look.loop(Look.slab(b, 4.0)), Look.soft(L, 0.8), 1.6, true); draw_multiline_string(Look.font(), Vector2(2, 138), _line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 6, 20, 2, Color("e9e4cf"))
