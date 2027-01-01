class_name Rows extends Control
## A page of rows that a controller can walk through. The garage and the pause menu are both made of them. Whoever extends this lays out
## the list, the hint under it and the colours.

var list: VBoxContainer
var scroll: ScrollContainer
var note: Label
var P: Dictionary
var bold := Style.font("-Bold")
var _note_t := 0.0

func say(s: String) -> void: note.text = s; _note_t = 0.0

func _head(t: String) -> void:
	var l := Label.new(); l.text = "── %s " % t.to_upper(); l.text += "─".repeat(maxi(0, 58 - l.text.length())); l.clip_text = true; l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", 19); l.add_theme_color_override("font_color", P.line); list.add_child(l)

func _row(left: String, right: String, hint: String, on_press: Callable, on_step := Callable()) -> Button:
	var b := Button.new(); b.text = left; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 42; b.clip_text = true
	var v := Label.new(); v.text = ("‹  %s  ›" % right) if on_step.is_valid() else right; v.name = "v"; v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_right = -22; v.add_theme_color_override("font_color", P.line); v.add_theme_font_override("font", bold); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(v)
	b.focus_entered.connect(func(): note.text = hint; _note_t = 0.0; v.add_theme_color_override("font_color", P.dark); Sfx.nav()); b.focus_exited.connect(func(): v.add_theme_color_override("font_color", P.line)); b.gui_input.connect(func(e: InputEvent): # only a real mouse movement moves the selection, not rows scrolling under a still cursor
		if e is InputEventMouseMotion and e.relative.length() > 0.5 and not b.has_focus(): b.grab_focus())
	b.pressed.connect(func():
		if on_step.is_valid(): on_step.call(1)
		else: on_press.call(); Sfx.nav("ui_ok", -5.0))
	if on_step.is_valid():
		b.gui_input.connect(func(e: InputEvent):
			if e.is_action_pressed("ui_left", true):
				on_step.call(-1); b.accept_event()
			elif e.is_action_pressed("ui_right", true):
				on_step.call(1); b.accept_event())
	if on_step.is_valid(): b.set_meta("steps", true)
	list.add_child(b); return b

## What a change of the old screen or of the visor's color still has to do here.
func _tube() -> void: pass
func _retune() -> void: pass

## A row that cycles through named values stored in dict[key].
func _pick(label: String, hint: String, d: Dictionary, k: String, values: Array, names: Array, after := Callable()) -> void:
	var b := [null]
	var at := func() -> int:
		for i in values.size(): if is_equal_approx(float(values[i]), float(d[k])) if not values[i] is String else values[i] == str(d[k]): return i
		return 0
	b[0] = _row(label, names[at.call()], hint, Callable(), func(s: int):
		var i := posmod(at.call() + s, values.size()); d[k] = values[i]; b[0].get_node("v").text = "‹  %s  ›" % names[i]; Sfx.nav("ui", -5.0); Game.save(); if after.is_valid(): after.call())

func _tell(t: String, col := Color.TRANSPARENT) -> void:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 570; l.add_theme_font_override("font", Style.font()); l.add_theme_font_size_override("font_size", 20); l.add_theme_color_override("font_color", col if col.a > 0.0 else P.dim); list.add_child(l)
func _big_row(b: Button, k := 30) -> void: b.custom_minimum_size.y = 62; b.add_theme_font_size_override("font_size", k); b.add_theme_font_override("font", Style.title())

# ---------------------------------------------------------------- the settings

func _settings() -> void:
	var s: Dictionary = Game.data.set; var pct := func(a: Array): return a.map(func(v): return "%d%%" % roundi(v * 100))
	var sens := [0.4, 0.55, 0.7, 0.85, 1.0, 1.2, 1.4, 1.7, 2.0, 2.5]; var vol := [0.0, 0.2, 0.35, 0.5, 0.65, 0.8, 1.0]
	_pick("Stick sensitivity", "How fast the right stick turns you.", s, "pad", sens, pct.call(sens)); _pick("Zoomed sensitivity", "Stick speed while looking through the optic.", s, "zoom", sens, pct.call(sens))
	_pick("Button layout", "Combat: LT throws, R3 zooms, B melees, X tactic. Classic: LT aims, RB throws, R3 punches, D-pad right tactic. LB is the Packet Dash in both.", s, "layout", [0, 1], ["Combat", "Classic"], Game.bind)
	_pick("Aim smoothing", "Off is instant. More smoothing feels heavier.", s, "smooth", [0, 1, 2], ["Off", "Light", "Heavy"]); _pick("Look dead zone", "Raise this if your view drifts on its own.", s, "dead", [0.05, 0.1, 0.15, 0.2, 0.25], ["5%", "10%", "15%", "20%", "25%"]); _pick("Move dead zone", "Raise this if your robot walks on its own.", s, "dead_move", [0.06, 0.12, 0.18, 0.24, 0.3], ["6%", "12%", "18%", "24%", "30%"])
	_pick("Mouse and gyro sensitivity", "For gyro aiming, set Gyro to Mouse in this game's Steam controller settings.", s, "mouse", sens, pct.call(sens))
	_pick("Invert look", "", s, "invert", [0, 1], ["Off", "On"], func(): s.invert = bool(s.invert)); _pick("Aim help", "The stick drags over enemies, follows them a little, and leans in as you zoom.", s, "assist", [0, 1], ["Off", "On"], func(): s.assist = bool(s.assist))
	_pick("Gun view", "Look out of the robot's eyes, or over its shoulder. In a match, %s switches at any time. From behind, zooming brings the camera in over the shoulder." % ("the View button" if Game.pad else "B"), s, "gun_view", [0, 1], ["Through its eyes", "Over the shoulder"])
	_pick("Mallet view", "The same for hammers and swords. You can lock on in both; through its eyes the right stick also aims a raised guard.", s, "melee_view", [0, 1], ["Behind the robot", "Through its eyes"]); _pick("Mallet lock-on", "Locks on to whoever you hit first. Off leaves it to the lock button.", s, "melee_lock", [0, 1], ["Helps you", "By hand"])
	_pick("Field of view", "", s, "fov", [62.0, 68.0, 74.0, 80.0, 86.0], ["Narrow", "Snug", "Normal", "Wide", "Widest"])
	_pick("Graphics", "High draws at full resolution with contact shadows. Fast saves battery. Changes apply in the next arena.", s, "detail", [0, 1], ["Fast", "High"])
	_pick("Big screens", "On a monitor or TV a Deck or laptop draws the arena a little smaller and sharpens it, to stay at 60. A graphics card always draws every pixel.", s, "full", [0, 1], ["Keep it at 60", "Every pixel"])
	_pick("Visor color", "What your HUD and this terminal glow in: teal for an Anthrobot, violet for a Xenobot, or something else.", s, "visor", ["robot", "arena"] + Defs.GLOWS.keys(), ["Follows the robot", "Follows the arena"] + Defs.GLOWS.keys().map(func(k): return k.capitalize()), func(): _retune.call_deferred())
	_pick("Anthrobot display", "What is drawn on the inside of the visor: small panels, long gauges down the sides, or the big figures of an old monitor. A Xenobot grows its own.", s, "hud", ["rig", "arcs", "tube"], ["Rig", "Visor", "Monitor"])
	_pick("CRT screen", "The robot's view on an old tube: soft edges, a glow, scan lines.", s, "crt", [0, 1], ["Off", "On"], func(): s.crt = bool(s.crt); _tube()); _pick("Video link effects", "The picture tears, splits and flickers as your robot takes damage. Off keeps everything steady.", s, "feed", [0, 1], ["Off", "On"], func(): s.feed = bool(s.feed))
	_pick("Effects volume", "", s, "sfx", vol, pct.call(vol), Sfx.volumes); _pick("Music volume", "", s, "music", vol, pct.call(vol), Sfx.volumes)
	_head("Soundtrack"); _tell("Press one to hear it now. Left or right takes it out of the shuffle, or puts it back.")
	for id: String in Radio.LIST: _song(id, s.skip)
func _song(id: String, skip: Array) -> void:
	var e: Array = Radio.LIST[id]; var name_: String = e[0].trim_suffix(" (instrumental)"); var how := func() -> String: return "‹  %s  ›" % ("Out" if id in skip else "In")
	var b := _row(name_ if name_.length() < 36 else name_.left(34) + "…", how.call(), "By %s, %s. Plays %s." % [e[1], e[2], ["", "in the hangar", "in matches", "in matches and in the hangar"][e[4]]], func() -> void: Sfx.radio.tune(id)); b.set_meta("steps", true)
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if not (ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right")): return
		if id in skip: skip.erase(id)
		else: skip.append(id)
		b.get_node("v").text = how.call(); Sfx.nav("ui", -5.0); Game.save(); b.accept_event())
