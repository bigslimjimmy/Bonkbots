class_name Keypad extends Control
## On-screen keys for a code or a name. Stick or D-pad to move, A to press, B deletes; a real keyboard works too.

var title := ""
var hint := ""
var letters: String = Net.LETTERS
var most := 12
var code := true             # groups of four; a code has two of them, or three when it holds an address
var text := ""
var on_done: Callable        # gets the text; returns "" or what is wrong with it
var place := ""            # the arena whose colour the page has
var _show: Label
var _note: Label
var _go: Button

func _ready() -> void:
	var P := Style.palette(Style.tint(place)); set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Style.theme(P)
	var back := ColorRect.new(); back.color = Style.soft(P.dark.darkened(0.3), 0.94); back.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(back)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(PRESET_CENTER); v.grow_horizontal = GROW_DIRECTION_BOTH; v.grow_vertical = GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 14); add_child(v)
	for e: Array in [[title, 30, P.line], ["", 52, P.ink], [hint, 21, P.dim]]:
		var l := Label.new(); l.text = e[0]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = 760; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", e[1]); l.add_theme_color_override("font_color", e[2]); v.add_child(l)
		if e[1] == 30: l.add_theme_font_override("font", Style.title())
		elif e[1] == 52: _show = l; l.add_theme_font_override("font", Style.font("-Bold"))
		else: _note = l
	var g := GridContainer.new(); g.columns = 8 if letters.length() == 32 else 9; g.size_flags_horizontal = SIZE_SHRINK_CENTER; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for ch in letters: g.add_child(_key("space" if ch == " " else ch, 72, _type.bind(ch)))
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 8); v.add_child(h)
	h.add_child(_key("Delete", 150, _delete)); if code: h.add_child(_key("Paste", 150, func(): text = Net.clean(DisplayServer.clipboard_get()).left(most); _update()))
	_go = _key("Done", 190, _finish); h.add_child(_go); h.add_child(_key("Cancel", 150, queue_free))
	(g.get_child(0) as Button).grab_focus.call_deferred(); _update()

func _key(t: String, w: float, f: Callable) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(w, 58); b.add_theme_font_size_override("font_size", 27); b.pressed.connect(f); b.focus_entered.connect(func(): Sfx.nav()); return b

func _type(ch: String) -> void:
	if text.length() >= most: Sfx.play("deny"); return
	text += ch; Sfx.nav("ui_ok", -6.0); _update(); if code and text.length() in [Meet.LONG, most]: _go.grab_focus()
func _delete() -> void: text = text.left(-1); Sfx.nav("ui_back", -6.0); _update()
func _update() -> void:
	if not code: _show.text = text + ("_" if text.length() < most else ""); return
	var s := text.rpad(Meet.LONG if text.length() <= Meet.LONG else most, "·"); _show.text = "%s   %s   %s" % [s.substr(0, 4), s.substr(4, 4), s.substr(8, 4)] if s.length() > Meet.LONG else "%s   %s" % [s.substr(0, 4), s.substr(4, 4)]
func _finish() -> void:
	var bad: String = on_done.call(text)
	if bad == "": Sfx.nav("ui_ok", -5.0); queue_free()
	else: Sfx.play("deny"); _note.text = bad; _note.add_theme_color_override("font_color", Color("ff9a6a"))

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		if text == "" or e is InputEventKey: queue_free()
		else: _delete()
		get_viewport().set_input_as_handled(); return
	if e is InputEventKey and e.pressed and e.unicode > 32:
		var ch := char(e.unicode); ch = ch.to_upper() if code or not ch in letters else ch; if code: ch = Net.clean(ch)
		if ch != "" and ch in letters: _type(ch); get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_BACKSPACE: _delete(); get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.ctrl_pressed and e.keycode == KEY_V and code: text = Net.clean(DisplayServer.clipboard_get()).left(most); _update(); get_viewport().set_input_as_handled()
