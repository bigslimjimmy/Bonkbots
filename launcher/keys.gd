extends Control
## On-screen keys for the update source. Stick or D-pad moves, A types, B deletes, X removes everything; a real keyboard and pasting work too.

const Look := preload("res://look.gd")
const Store := preload("res://store.gd")
const ROWS := ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm_./"]
var text := ""
var done: Callable          # gets the clean "owner/name", or "" for none; never called on cancel
var _show: Label
var _note: Label
var _go: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Look.theme(); mouse_filter = MOUSE_FILTER_STOP
	var back := ColorRect.new(); back.color = Color(0.03, 0.055, 0.045, 0.97); back.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(back)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_CENTER); v.grow_horizontal = GROW_DIRECTION_BOTH; v.grow_vertical = GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 12); add_child(v)
	_label(v, "UPDATE SOURCE", 26, Look.POP, Look.font("-Semibold", 6)); _show = _label(v, "", 42, Look.INK, Look.font("-Bold")); _note = _label(v, "", 20, Look.DIM, Look.font()); _note.custom_minimum_size.y = 58
	for row: String in ROWS:
		var h := _row(v)
		for ch in row: _key(h, ch, 84, _type.bind(ch))
	var h2 := _row(v); _key(h2, "Delete", 160, _type.bind("")); _key(h2, "Clear", 140, _all.bind("")); _key(h2, "Paste", 140, func() -> void: _all(DisplayServer.clipboard_get())); _go = _key(h2, "Done", 220, _finish); _key(h2, "Cancel", 160, queue_free)
	(v.get_child(4).get_child(0) as Button).grab_focus(); _draw_text()

func _label(v: Node, t: String, px: int, col: Color, f: Font) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = 1000; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); v.add_child(l); return l
func _row(v: Node) -> HBoxContainer: var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 8); v.add_child(h); return h
func _key(h: Node, t: String, w: float, f: Callable) -> Button: var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 62); b.add_theme_font_size_override("font_size", 28 if t.length() == 1 else 22); b.pressed.connect(f); h.add_child(b); return b

func _type(ch: String) -> void: _all(text.left(-1) if ch == "" else text + ch)
func _all(t: String) -> void:
	t = t.strip_edges().left(180); var c := Store.clean_source(t); text = c if c != "" and "github.com" in t else t; _draw_text() # a pasted link shrinks to what matters
func _draw_text() -> void:
	_show.text = ("" if "github.com" in text else "github.com/") + text + "_"
	_note.text = "Type the project's owner and name, like  some-person/bonk-bots. Whoever makes the game can tell you." if Store.clean_source(text) == "" else "Looks right. Done saves it and looks for updates."; _note.add_theme_color_override("font_color", Look.DIM)
func _finish() -> void:
	var c := Store.clean_source(text)
	if c == "" and text != "": _note.text = "That isn't a GitHub project. It needs an owner, a slash and a name, and only letters, numbers, dots and dashes."; _note.add_theme_color_override("font_color", Look.HOT); return
	done.call(c); queue_free()

func _input(e: InputEvent) -> void:
	var k := e as InputEventKey; var used := true
	if e.is_action_pressed("ui_cancel"):
		if text == "" or k: queue_free()
		else: _type("")
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_X: _all("")
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: _finish()
	elif k and k.pressed and k.keycode == KEY_V and k.is_command_or_control_pressed(): _all(DisplayServer.clipboard_get())
	elif k and k.pressed and k.keycode == KEY_BACKSPACE: _type("")
	elif k and k.pressed and k.keycode in [KEY_ENTER, KEY_KP_ENTER] and not k.echo: _finish()
	elif k and k.pressed and k.unicode > 32 and k.unicode < 127: _type(char(k.unicode))
	else: used = false
	if used: get_viewport().set_input_as_handled()
