extends Control
## On-screen keys, for the update source and for the access key. Stick or D-pad moves, A types, B deletes, X removes everything, Y
## changes to capitals; a real keyboard and pasting work too.

const Look := preload("res://look.gd")
const ROWS := ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm_./"]
var title := ""; var lead := ""; var ask := ""; var good := ""; var bad := "" # what is asked for, what stands before it, and what the line below says
var clean: Callable         # text -> the usable form of it, or ""
var secret := false         # shown shortened, and with capitals
var text := ""
var done: Callable          # gets the clean text, or "" for none; never called on cancel
var _show: Label
var _note: Label
var _keys: Array[Button] = []
var _caps := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Look.theme(); mouse_filter = MOUSE_FILTER_STOP
	var back := ColorRect.new(); back.color = Color(Look.DARK.darkened(0.3), 0.96); back.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(back)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_CENTER); v.grow_horizontal = GROW_DIRECTION_BOTH; v.grow_vertical = GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 12); add_child(v)
	_label(v, title, 30, Look.LINE, "t"); _show = _label(v, "", 40, Look.INK, "-Bold"); _show.autowrap_mode = TextServer.AUTOWRAP_OFF; _show.clip_text = true; _note = _label(v, "", 19, Look.DIM, ""); _note.custom_minimum_size.y = 58
	for row: String in ROWS:
		var h := _row(v)
		for ch in row: _keys.append(_key(h, ch, 84, func() -> void: _type(ch.to_upper() if _caps else ch)))
	var h2 := _row(v); if secret: _key(h2, "Shift", 130, _shift)
	_key(h2, "Delete", 150, _type.bind("")); _key(h2, "Clear", 130, _all.bind("")); var paste := _key(h2, "Paste", 140, func() -> void: _all(DisplayServer.clipboard_get())); _key(h2, "Done", 190, _finish); _key(h2, "Cancel", 150, queue_free)
	(paste if secret else _keys[0]).grab_focus(); _draw_text()

func _label(v: Node, t: String, px: int, col: Color, f: String) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = 1000; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_override("font", Look.font(f)); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); v.add_child(l); return l
func _row(v: Node) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 8); v.add_child(h); return h
func _key(h: Node, t: String, w: float, f: Callable) -> Button: var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 62); b.add_theme_font_size_override("font_size", 28 if t.length() == 1 else 22); b.pressed.connect(f); h.add_child(b); return b

func _shift() -> void: _caps = not _caps; for b in _keys: b.text = b.text.to_upper() if _caps else b.text.to_lower()
func _type(ch: String) -> void: _all(text.left(-1) if ch == "" else text + ch)
func _all(t: String) -> void: t = t.strip_edges().left(260); var c: String = clean.call(t); text = c if c != "" and t.length() - c.length() > 2 else t; _draw_text() # a pasted link shrinks to what matters
func _draw_text() -> void:
	_show.text = ("%s…%s  (%d letters)" % [text.left(14), text.right(4), text.length()] if secret and text.length() > 24 else ("" if "github.com" in text else lead) + text) + "_"
	_note.text = ask if clean.call(text) == "" else good; _note.add_theme_color_override("font_color", Look.DIM)
func _finish() -> void:
	var c: String = clean.call(text)
	if c == "" and text != "": _note.text = bad; _note.add_theme_color_override("font_color", Look.HOT); return
	done.call(c); queue_free()

func _input(e: InputEvent) -> void:
	var k := e as InputEventKey; var used := true
	if e.is_action_pressed("ui_cancel"):
		if text == "" or k: queue_free()
		else: _type("")
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_X: _all("")
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y and secret: _shift()
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: _finish()
	elif k and k.pressed and k.keycode == KEY_V and k.is_command_or_control_pressed(): _all(DisplayServer.clipboard_get())
	elif k and k.pressed and k.keycode == KEY_BACKSPACE: _type("")
	elif k and k.pressed and k.keycode in [KEY_ENTER, KEY_KP_ENTER] and not k.echo: _finish()
	elif k and k.pressed and k.unicode > 32 and k.unicode < 127: _type(char(k.unicode))
	else: used = false
	if used: get_viewport().set_input_as_handled()
