class_name Menu extends Control
## The garage: match setup, loadout, upgrades, paint shop, records and settings.

signal play(rules: Dictionary)
const TABS := ["PLAY", "LOADOUT", "UPGRADES", "PAINT SHOP", "RECORDS", "SETTINGS", "FRIENDS"]
const FRIENDS := 6
var tab := 0
var list: VBoxContainer
var scroll: ScrollContainer
var tabs: HBoxContainer
var note: Label
var purse: Label
var keys: Label
var stage: Node3D
var rig: RobotRig
var bold := Style.font("-Bold")
var _spin := 0.0
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Style.theme(); _stage()
	var deco := Deco.new(); deco.set_anchors_and_offsets_preset(PRESET_FULL_RECT); deco.mouse_filter = MOUSE_FILTER_IGNORE; add_child(deco)
	purse = Label.new(); purse.add_theme_font_size_override("font_size", 19); purse.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); purse.grow_horizontal = GROW_DIRECTION_BEGIN; purse.offset_right = -46; purse.offset_top = 38; purse.add_theme_constant_override("outline_size", 5); purse.add_theme_color_override("font_outline_color", Color(0.05, 0.10, 0.07, 0.5)); add_child(purse)
	tabs = HBoxContainer.new(); tabs.position = Vector2(34, 122); tabs.add_theme_constant_override("separation", 3); add_child(tabs)
	var L: Color = Style.SUN.line
	for i in TABS.size():
		var b := Button.new(); b.text = TABS[i]; b.focus_mode = FOCUS_NONE; b.toggle_mode = true; b.add_theme_font_size_override("font_size", 14); b.pressed.connect(open.bind(i)); tabs.add_child(b)
		for st: Array in [["normal", Style.box(Color(1, 0.9, 0.7, 0.04), Color.TRANSPARENT, Color.TRANSPARENT, 5.0)], ["hover", Style.box(Color(1, 0.9, 0.7, 0.14), Color.TRANSPARENT, Color.TRANSPARENT, 5.0)], ["pressed", Style.box(Color(0.95, 0.74, 0.34, 0.85), L, Color.TRANSPARENT, 5.0)], ["hover_pressed", Style.box(Color(0.95, 0.74, 0.34, 0.85), L, Color.TRANSPARENT, 5.0)]]: st[1].content_margin_left = 11; st[1].content_margin_right = 11; st[1].content_margin_top = 6; st[1].content_margin_bottom = 6; b.add_theme_stylebox_override(st[0], st[1])
		for k in ["font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color("1f2a1c"))
	scroll = ScrollContainer.new(); scroll.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); scroll.offset_left = 34; scroll.offset_right = 652; scroll.offset_top = 170; scroll.offset_bottom = -108
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; add_child(scroll)
	list = VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 6); scroll.add_child(list)
	note = Label.new(); note.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); note.offset_left = 42; note.offset_top = -98; note.offset_right = 640; note.offset_bottom = -46; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", Style.font()); note.add_theme_font_size_override("font_size", 18); note.add_theme_color_override("font_color", Color("e2d9bd")); add_child(note)
	keys = Label.new(); keys.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); keys.offset_left = 42; keys.offset_top = -40; keys.add_theme_font_size_override("font_size", 14); keys.modulate = Color(1, 1, 1, 0.62); add_child(keys)
	Net.changed.connect(func() -> void: _stale = true); open(0)
var _stale := false
var keypad: Keypad
func _exit_tree() -> void: Net.listen(false)

## The drawn part of the page: a leaning panel, stained glass, a sun and a vine.
class Deco extends Control:
	var t := 0.0
	func _process(d: float) -> void: t += d; queue_redraw()
	func _draw() -> void:
		var H := size.y; var L: Color = Style.SUN.line; var glass := ["2f8f83", "d99a3c", "6f9a44", "b8553a", "3d6fa0"]
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(664, 0), Vector2(712, H), Vector2(0, H)]), Color(0.055, 0.095, 0.075, 0.90))
		Style.panes(self, Vector2(0, H + 40), 190, 640, -PI * 0.5, -0.02, 9, glass, 0.035, Style.soft(L, 0.04))
		for k in 13: # leaded edge
			var a := k / 13.0; var b := (k + 1) / 13.0; var P := PackedVector2Array([Vector2(664 + 48 * a, H * a), Vector2(680 + 48 * a, H * a), Vector2(680 + 48 * b, H * b), Vector2(664 + 48 * b, H * b)]); draw_colored_polygon(P, Color(glass[(k * 3) % 5], 0.62)); draw_polyline(Style.loop(P), Style.soft(L, 0.85), 1.6, true)
		Style.sun(self, Vector2(66, 66), 19, L, 2.0, t * 0.12); draw_string(Style.font("-Bold"), Vector2(108, 82), "BONK BOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Style.SUN.ink)
		Style.vine(self, Vector2(108, 102), Vector2.RIGHT, 470, Style.soft(L, 0.85), 14, 11.0, 1.5)
		draw_line(Vector2(42, H - 106), Vector2(640, H - 106), Style.soft(L, 0.35), 1.2, true)
		var W := size.x; draw_polyline(PackedVector2Array([Vector2(W - 330, 22), Vector2(W - 42, 22), Vector2(W - 28, 36), Vector2(W - 28, 230)]), Style.soft(L, 0.8), 1.6, true); Style.leaf(self, Vector2(W - 28, 230), Vector2(-0.35, 1).normalized(), 18, L); Style.leaf(self, Vector2(W - 330, 22), Vector2(-1, 0.35).normalized(), 18, L)
		draw_polyline(PackedVector2Array([Vector2(W - 250, H - 22), Vector2(W - 42, H - 22), Vector2(W - 28, H - 36), Vector2(W - 28, H - 190)]), Style.soft(L, 0.8), 1.6, true); Style.vine(self, Vector2(W - 28, H - 190), Vector2(0, -1), 130, Style.soft(L, 0.8), 6, 13.0)

func _stage() -> void: # a greenhouse terrace, late in the day
	stage = Node3D.new(); add_child(stage)
	var c := Camera3D.new(); c.position = Vector3(-1.15, 1.25, 4.1); c.rotation_degrees.x = 1.0; c.fov = 44; stage.add_child(c); c.current = true
	var key := DirectionalLight3D.new(); key.rotation_degrees = Vector3(-16, 152, 0); key.light_color = Color("ffcf8a"); key.light_energy = 1.7; key.shadow_enabled = true; key.directional_shadow_max_distance = 40.0; stage.add_child(key)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-30, -28, 0); fill.light_color = Color("f4ead8"); fill.light_energy = 0.62; fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; stage.add_child(fill)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/space.gdshader")
	for k: Array in [["zenith", Color("3a6a90")], ["horizon", Color("d8a878")], ["neb_a", Color("3a6a88")], ["neb_b", Color("6a86a0")], ["cloud_col", Color("ffe6c8")], ["stars", 0.0], ["clouds", 0.28], ["ring", 0.0], ["photo", Arena._tex("sky_warm")], ["photo_on", 1.0], ["photo_u", 0.6001], ["photo_gain", 1.0], ["photo_tint", Color("ffe2c0")], ["floor_col", Color("4a4030")], ["flat_world", 1.0], ["air", 0.85], ["moon", Vector4(0.10, 0.16, -1.0, 0.0).normalized()], ["moon_col", Color("fff4e0")], ["giant_col", Color("f0d8b0")], ["tilt", 0.42]]: sm.set_shader_parameter(k[0], k[1])
	var md := Vector3(0.26, 0.24, -1.0).normalized(); sm.set_shader_parameter("moon", Vector4(md.x, md.y, md.z, 0.17)); md = Vector3(0.55, 0.40, -1.0).normalized(); sm.set_shader_parameter("giant", Vector4(md.x, md.y, md.z, 0.055))
	var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.6; env.ambient_light_color = Color("a9b8b4"); env.ambient_light_energy = 0.6; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0; env.glow_enabled = true; env.glow_intensity = 0.7
	env.ssao_enabled = true; env.ssao_radius = 0.8; env.fog_enabled = true; env.fog_density = 0.0016; env.fog_light_color = Color("e8cc9c"); env.fog_aerial_perspective = 0.4; env.fog_sky_affect = 0.0; env.fog_height = -4.0; env.fog_height_density = 0.045; var we := WorldEnvironment.new(); we.environment = env; stage.add_child(we)
	var cfg := {style = "stone", build = ["ece2cc", "b8ab92", "ffc860"], third = "a08a62", leafy = 1.0, seed = 4}; var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/build.gdshader"); Arena.textured(bm); bm.set_shader_parameter("moss", 0.35)
	var put := func(m: Mesh, mat: Material, xf: Transform3D, shadow := true) -> void: var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mat; q.transform = xf; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; stage.add_child(q)
	var lm := func(low: String, high: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); m.set_shader_parameter("low", Color(low)); m.set_shader_parameter("high", Color(high)); m.set_shader_parameter("sway", 0.03); m.set_shader_parameter("reach", 400.0); m.set_shader_parameter("tex", Arena._tex("leaves")); return m
	var ivy: ShaderMaterial = lm.call("24401a", "f0f4d8")
	for e: Array in [["helix", Vector3(24, -9, -62), 1.15], ["helix", Vector3(66, -12, -120), 1.0], ["dish", Vector3(1.5, -4.5, -34), 1.0], ["dish", Vector3(33, -6, -46), 1.25], ["rockarch", Vector3(60, -8, -96), 2.4], ["spire", Vector3(-8, -14, -110), 2.4], ["islet", Vector3(30, 34, -120), 1.0], ["mushroom", Vector3(9.5, -4.4, -19), 0.9]]:
		var k := Kit.new(cfg, 3); Wild.draw(k, e[0]); var xf := Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * float(e[2])), e[1]); put.call(k.base.done(), bm, xf, false); if k.vine.v.size(): put.call(k.vine.done(), ivy, xf, false)
	var hills := Parts.Builder.new(); var rows := []
	for q in 2: var row := PackedVector3Array(); for i in 40: var a := i * TAU / 40; row.append(Vector3(cos(a) * (170.0 if q == 0 else 1.0), -9.0 + (3.0 * sin(a * 3.0) if q == 0 else 4.0), -60.0 + sin(a) * (170.0 if q == 0 else 1.0))); if i == 39: rows.append(row)
	hills.skin(rows, Parts.solid("93a862"), Vector2(5, 0)); put.call(hills.done(), bm, Transform3D.IDENTITY, false)
	var K := Kit.new(cfg, 9); var b := K.base; var cream := Parts.solid("cdbfa2"); var gold := Parts.solid("b98d48"); var dark := Parts.solid("2c3a34")
	b.lathe([[-0.5, 1.62], [-0.10, 1.55], [-0.04, 1.48], [-0.04, 1.36]], 56, cream, Kit.SLAB); b.lathe([[-0.04, 1.36], [0.0, 1.33], [0.0, 0.02]], 56, dark, Kit.CLEAN); b.lathe([[-0.03, 1.44], [-0.005, 1.42], [-0.005, 1.38], [-0.03, 1.36]], 56, gold, Kit.STEEL); b.lathe([[-0.30, 1.60], [-0.24, 1.60]], 56, Parts.glow("ffc860"), Kit.LIT) # turntable
	for w: float in [0.62, 1.22]: b.lathe([[0.0, w + 0.016], [0.0045, w + 0.011], [0.0045, w - 0.011], [0.0, w - 0.016]], 56, gold, Kit.STEEL)
	for q in 24: var a := q * TAU / 24; b.box(Vector3(cos(a) * 1.10, 0.002, sin(a) * 1.10), Vector3(0.020, 0.005, 0.020) * (1.0 if q % 6 else 2.4), gold, Kit.STEEL, 0.001)
	for i in 9: for j in 8: b.plate(i * 1.5 - 5.2, j * 1.5 - 4.6, 1.46, 1.46, 0.03 + 0.012 * ((i * 3 + j) % 3), 0.02, K.vary(cream, 0.10), Kit.SLAB, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.55, 0.0)))
	b.box(Vector3(0.8, -1.6, -0.6), Vector3(13.6, 2.0, 12.2), K.shade(cream, 0.7), Kit.STONE, 0.05)
	for s in 5: # greenhouse ribs, some of their glass still in
		var x := s * 2.6 - 4.4; var A := []; for q in 11: var t := q / 10.0; A.append(Vector3(x, -0.6 + sin(t * PI * 0.55) * 5.2, -5.4 + (1.0 - cos(t * PI * 0.5)) * 6.4))
		b.sweep(A, [0.13, 0.12, 0.11, 0.10, 0.10, 0.09, 0.09, 0.08, 0.08, 0.07, 0.07], cream, Kit.CLEAN, Transform3D.IDENTITY, 8, 2, 0.6)
		if s < 4: for q: int in [3, 5, 7, 9]: b.sweep([A[q], A[q] + Vector3(2.6, 0, 0)], 0.045, gold, Kit.STEEL, Transform3D.IDENTITY, 6, 1)
		if s < 4: # low planter between the ribs
			K.bx(b, Transform3D.IDENTITY, Vector3(x + 1.3, -0.25, -4.9), Vector3(2.1, 0.62, 0.7), K.vary(Parts.solid("b8694a")), Kit.SLAB, 0.05); Wild.green(K, Vector3(x + 0.8, 0.12, -4.9), 12, 0.4, 0.5); Wild.green(K, Vector3(x + 1.8, 0.12, -4.9), 12, 0.4, 0.5)
	put.call(b.done(), bm, Transform3D.IDENTITY); put.call(K.det.done() if K.det.v.size() else null, bm, Transform3D.IDENTITY); put.call(K.vine.done(), ivy, Transform3D.IDENTITY)
	var fr := Wild.fern(); var pm := Wild.palm(0.62); var gm: ShaderMaterial = lm.call("22401a", "f4fce0"); var fl := Wild.flower(); var pink: ShaderMaterial = lm.call("8a2a50", "ffffff"); var blue: ShaderMaterial = lm.call("4a3a9a", "f0e8ff")
	for p: Array in [[3.9, -3.6, 1.15], [-1.5, -4.0, 0.9], [2.9, -4.3, 0.8], [4.6, -1.8, 0.8]]: var xf := Transform3D(Basis(Vector3.UP, p[0]).scaled(Vector3.ONE * float(p[2])), Vector3(p[0], -0.5, p[1])); put.call(fr, gm, xf)
	for p: Array in [[6.4, -7.0, 0.95], [-3.2, -6.4, 1.1]]: var xf := Transform3D(Basis(Vector3.UP, p[0] * 0.6).scaled(Vector3.ONE * float(p[2])), Vector3(p[0], -0.6, p[1])); put.call(pm[0], bm, xf); put.call(pm[1], gm, xf)
	for q in 7: put.call(fl, pink if q % 2 else blue, Transform3D(Basis(Vector3.UP, q * 1.0), Vector3(q * 1.05 - 2.9, 0.02, -4.75)), false)
	Wild.mist(stage, Vector3(10, -6, -34), 16.0, 8, 22.0)
	rig = RobotRig.new(); rig.calm = 1.0; stage.add_child(rig); redress()

func redress() -> void:
	rig.build(Game.my_look()); rig.hold(Game.data.loadout.main, Defs.SKINS[Game.data.skin])

func _process(dt: float) -> void:
	if _stale and tab == FRIENDS and not is_instance_valid(keypad): _stale = false; _refresh()
	_t += dt; var v := Game.stick(true).x; _spin += v * dt * 3.0
	rig.rotation.y = PI + 0.35 + sin(_t * 0.4) * 0.35 + _spin; rig.animate(dt, Vector3.ZERO, true, sin(_t * 0.7) * 0.05, false, 0.0)

func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(keypad): return
	if e.is_action_pressed("tab_l"): open(posmod(tab - 1, TABS.size())); accept_event()
	elif e.is_action_pressed("tab_r"): open(posmod(tab + 1, TABS.size())); accept_event()
	elif e.is_action_pressed("ui_cancel") and tab != 0: open(0); accept_event()
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"): # nothing selected yet
		if get_viewport().gui_get_focus_owner() == null: open(tab)

func open(i: int, keep := -1) -> void:
	if i != tab or keep < 0: Sfx.play("ui")
	tab = i; Net.listen(i == FRIENDS); purse.text = "%s   Level %d   %d tokens" % [Game.data.callsign, Game.level(), Game.data.tokens]
	for k in tabs.get_child_count(): tabs.get_child(k).set_pressed_no_signal(k == i)
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	note.text = ""
	[_play, _loadout, _traits, _paint, _records, _settings, _friends][i].call()
	if keep < 0: scroll.set_deferred("scroll_vertical", 0)
	keys.text = "A select    B back    LB / RB switch page    Right stick turns your robot" if Game.pad else "Enter select    Esc back    Q / E switch page"
	var n := 0
	for c in list.get_children():
		if c is Button:
			if keep < 0 or n == keep: _focus.call_deferred(c); break
			n += 1

func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree(): c.grab_focus()

func _refresh() -> void:
	var n := 0; var at := 0
	for c in list.get_children():
		if c is Button:
			if c.has_focus(): at = n
			n += 1
	open(tab, at)

func _head(t: String) -> void:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", 15); l.add_theme_color_override("font_color", Style.SUN.pop); l.add_theme_font_override("font", Style.title()); list.add_child(l)

func _row(left: String, right: String, hint: String, on_press: Callable, on_step := Callable()) -> Button:
	var b := Button.new(); b.text = left; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 46
	var v := Label.new(); v.text = ("‹  %s  ›" % right) if on_step.is_valid() else right; v.name = "v"; v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_right = -22; v.add_theme_color_override("font_color", Color("ffe2a4")); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(v)
	b.focus_entered.connect(func(): note.text = hint; Sfx.play("ui", null, -8.0)); b.gui_input.connect(func(e: InputEvent): # only a real mouse movement moves the selection, not rows scrolling under a still cursor
		if e is InputEventMouseMotion and e.relative.length() > 0.5 and not b.has_focus(): b.grab_focus())
	b.pressed.connect(func():
		if on_step.is_valid(): on_step.call(1)
		else: on_press.call())
	if on_step.is_valid():
		b.gui_input.connect(func(e: InputEvent):
			if e.is_action_pressed("ui_left", true):
				on_step.call(-1); b.accept_event()
			elif e.is_action_pressed("ui_right", true):
				on_step.call(1); b.accept_event())
	list.add_child(b); return b

## A row that cycles through named values stored in dict[key].
func _pick(label: String, hint: String, d: Dictionary, k: String, values: Array, names: Array, after := Callable()) -> void:
	var b := [null]
	var at := func() -> int:
		for i in values.size(): if is_equal_approx(float(values[i]), float(d[k])) if not values[i] is String else values[i] == str(d[k]): return i
		return 0
	b[0] = _row(label, names[at.call()], hint, Callable(), func(s: int):
		var i := posmod(at.call() + s, values.size()); d[k] = values[i]; b[0].get_node("v").text = "‹  %s  ›" % names[i]; Sfx.play("ui"); Game.save(); if after.is_valid(): after.call())

func _play() -> void:
	var r: Dictionary = Game.data.rules
	var go := _row("START MATCH", "", "You're the pilot. The robot is replaceable.", func(): Sfx.play("start"); play.emit(r.duplicate())); go.add_theme_font_override("font", bold); go.custom_minimum_size.y = 62; go.add_theme_font_size_override("font_size", 26); go.add_theme_font_override("font", Style.title())
	_pick("Mode", "Red v Blue: two teams. Free For All: everyone is the problem.", r, "mode", [0, 1], ["Red v Blue", "Free For All"])
	var maps := range(1, Defs.MAPS.size() + 1); maps.sort_custom(func(x, y): return posmod(Defs.JOURNEY.find(x - 1), 99) < posmod(Defs.JOURNEY.find(y - 1), 99))
	_pick("Arena", "Journey runs from the green sanctuary to the burning ruins. Shuffle picks at random.", r, "map", [0, -1] + maps, ["Journey", "Shuffle"] + maps.map(func(i): return Defs.MAPS[i - 1].name.capitalize()))
	_pick("Bots", "Bots fill both teams evenly with you.", r, "bots", [1, 3, 5, 7, 9, 11], ["1", "3", "5", "7", "9", "11"])
	_pick("Bot skill", "Rookies are slow to notice and slower to shoot. An Ace has already seen you.", r, "diff", range(Defs.DIFFS.size()), Defs.DIFFS)
	_pick("Round time", "Most kills when time runs out wins the round.", r, "minutes", [1, 2, 3, 5, 8, 10], ["1 min", "2 min", "3 min", "5 min", "8 min", "10 min"])
	_pick("Rounds", "The match ends early once a winner is certain.", r, "rounds", [1, 3, 5, 7], ["1", "Best of 3", "Best of 5", "Best of 7"])
	_pick("Kill cap", "End a round early when someone reaches this many kills.", r, "cap", [0, 10, 20, 30, 50], ["None", "10", "20", "30", "50"])
	_pick("Mallet round", "Large rubber mallets, no guns. One round per match (matches of 3 or more), never, or always.", r, "mallet", [0, 1, 2], ["One per match", "Off", "Every round"])
	_row("Quit", "", "Back to Steam.", func(): Game.save(); get_tree().quit())

# ---------------------------------------------------------------- friends

func _tell(t: String, col := Color("e2d9bd")) -> void:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 580; l.add_theme_font_override("font", Style.font()); l.add_theme_font_size_override("font_size", 18); l.add_theme_color_override("font_color", col); list.add_child(l)
func _big_row(b: Button, k := 26) -> void: b.custom_minimum_size.y = 62; b.add_theme_font_size_override("font_size", k); b.add_theme_font_override("font", Style.title())

func _type(title: String, hint: String, code: bool, done: Callable, start := "") -> void:
	keypad = Keypad.new(); keypad.title = title; keypad.hint = hint; keypad.code = code; keypad.on_done = done; keypad.text = start
	if not code: keypad.letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	scroll.visible = false; keypad.tree_exited.connect(func() -> void: if is_inside_tree(): scroll.visible = true; open.call_deferred(FRIENDS, 0)); add_child(keypad)

func _my_code() -> void:
	if Net.code == "": _tell("No code: this Deck can't reach the internet. Friends on the same Wi-Fi can still join.", Color("ffb48a")); return
	var b := _row("YOUR CODE", Net.pretty(Net.code), "Send this to your friend, then type in theirs. Press A to copy it. It holds your internet address, so only share it with people you trust.", func() -> void: DisplayServer.clipboard_set(Net.pretty(Net.code)); note.text = "Copied."; Sfx.play("pickup"))
	b.custom_minimum_size.y = 62; (b.get_node("v") as Label).add_theme_font_size_override("font_size", 28)
	if Net.strict: _tell("This internet connection gives every visitor a different door, which often blocks direct links. If it fails, try a phone hotspot or the same Wi-Fi.", Color("ffb48a"))

func _friends() -> void:
	if Net.status != "": _tell(Net.status, Style.SUN.pop)
	match Net.role:
		"": _friends_none()
		"host": _friends_host()
		_: _friends_client()

func _friends_none() -> void:
	_big_row(_row("HOST A GAME", "", "Up to three friends can join. On the same Wi-Fi they'll see your game on this page. Over the internet you swap codes.", func() -> void: Sfx.play("start"); Net.host()))
	_head("GAMES ON THIS WI-FI")
	if Net.nearby.is_empty(): _tell("Looking… Your friend picks HOST A GAME and it shows up here.")
	for g: Dictionary in Net.nearby.values():
		_row("%s's game" % g.name, "Different version" if g.old else ("%d in, playing" % g.n if g.busy else "%d in" % g.n), "Press A to join. If a match is running you'll be in the next one.", func() -> void:
			if g.old: Sfx.play("deny"); note.text = "You both need the same copy of Bonk Bots."
			else: Net.join(g.ip, g.port))
	_head("OVER THE INTERNET"); _row("Join with a code", "", "Your friend hosts. You send each other your codes, and the two Decks connect directly.", func() -> void: Net.prepare())
	_head("YOU"); _name_row()

func _name_row() -> void: _row("Your name", Game.data.callsign, "What the others see above your robot.", func() -> void: _type("YOUR NAME", "Up to 12 letters.", false, func(t: String) -> String:
	if t == "": return "It needs at least one letter."
	Game.data.callsign = t; Game.save(); return "", String(Game.data.callsign).to_upper().left(12)))

func _players() -> void:
	_head("PLAYERS  %d of %d" % [Net.people.size(), Net.MAX])
	for p: Dictionary in Net.people: _row(p.name, "You" if p.id == Net.me else ("Host" if p.id == 1 else ("%d ms away" % Net.ping(p.id) if Net.hosting() else "")), "%s with the %s" % [Defs.BODIES[p.look.body].name, Defs.WEAPONS[p.loadout.main].name], func() -> void: pass)

func _friends_host() -> void:
	if Net.conn == null: return
	_big_row(_row("START MATCH", "" if Net.people.size() > 1 else "Nobody here yet", "Everyone goes in together.", func() -> void:
		if Net.people.size() < 2: Sfx.play("deny"); note.text = "Wait for a friend to join first. To play alone, use the PLAY page."
		else: Sfx.play("start"); Net.begin()))
	_head("OVER THE INTERNET"); _my_code()
	if Net.code != "": _row("Enter your friend's code", "", "Your router only lets in people you've called. This calls your friend.", func() -> void: _type("YOUR FRIEND'S CODE", "It's on their screen under JOIN WITH A CODE.", true, Net.use_code))
	_players(); _head("MATCH"); var r: Dictionary = Game.data.rules; var n: Dictionary = Game.data.net
	_pick("Friends are", "In Red v Blue: all on your side against the bots, or spread over both teams.", n, "pals", [0, 1], ["Together", "Against each other"])
	_pick("Mode", "Red v Blue: two teams. Free For All: everyone is the problem.", r, "mode", [0, 1], ["Red v Blue", "Free For All"])
	_pick("Bots", "Together, there are always at least as many bots as friends.", n, "bots", [0, 2, 4, 6, 8, 10], ["None", "2", "4", "6", "8", "10"])
	var maps := range(1, Defs.MAPS.size() + 1); _pick("Arena", "Journey runs from the green sanctuary to the burning ruins. Shuffle picks at random.", r, "map", [0, -1] + maps, ["Journey", "Shuffle"] + maps.map(func(i): return Defs.MAPS[i - 1].name.capitalize()))
	_pick("Bot skill", "Rookies are slow to notice and slower to shoot. An Ace has already seen you.", r, "diff", range(Defs.DIFFS.size()), Defs.DIFFS); _pick("Round time", "Most kills when time runs out wins the round.", r, "minutes", [1, 2, 3, 5, 8, 10], ["1 min", "2 min", "3 min", "5 min", "8 min", "10 min"]); _pick("Rounds", "The match ends early once a winner is certain.", r, "rounds", [1, 3, 5, 7], ["1", "Best of 3", "Best of 5", "Best of 7"])
	_pick("Mallet round", "Large rubber mallets, no guns.", r, "mallet", [0, 1, 2], ["One per match", "Off", "Every round"]); _name_row(); _row("Close the game", "", "Sends everyone home.", Net.close)

func _friends_client() -> void:
	if Net.conn == null: return
	if not Net.joined:
		if Net._want.is_empty() or Net.code != "": _my_code(); _row("Enter your friend's code", "", "It's on their screen, on this same page. They need yours too.", func() -> void: _type("YOUR FRIEND'S CODE", "It's on their screen under HOST A GAME.", true, Net.use_code))
		_row("Cancel", "", "Back to the list of games.", Net.close); return
	_tell("A match is running. You'll be in the next one." if Net.playing else "Waiting for %s to start the match." % Net.name_of(1)); _players()
	var r: Dictionary = Net.rules
	if r.has("mode"): _head("MATCH"); _tell("%s, %s, %d bots, best of %d" % ["Free For All" if r.mode == 1 else "Red v Blue", "friends together" if r.get("pals", 0) == 0 else "friends split up", int(r.get("bots", 0)), int(r.get("rounds", 1))])
	_name_row(); _row("Leave", "", "Back to the list of games.", Net.close)

func _loadout() -> void:
	var l: Dictionary = Game.data.loadout
	for g: Array in [["MAIN WEAPON", "main", Defs.MAINS], ["SIDEARM", "side", Defs.SIDES]]:
		_head(g[0])
		for id: String in g[2]:
			var w: Dictionary = Defs.WEAPONS[id]
			_row(w.name, "Equipped" if l[g[1]] == id else "", "%s.  %d damage%s, %d a minute, %d in the magazine." % [w.note, w.dmg, " x %d" % w.pellets if w.pellets > 1 else "", w.rpm, w.mag], func(): l[g[1]] = id; Game.save(); redress(); rig.hold(id, Defs.SKINS[Game.data.skin]); _refresh())
	_head("MUNITION")
	for id: String in Defs.MUNITIONS: _row(Defs.MUNITIONS[id], "Equipped" if l.mun == id else "", ("Blows up." if id == "explosive" else "Jams nearby pilots' links for a couple of seconds.") + " You start with 2 and can carry 4.", func(): l.mun = id; Game.save(); _refresh())

func _traits() -> void:
	_head("Every 250 XP earns a token")
	for id: String in Defs.TRAITS:
		var t: Dictionary = Defs.TRAITS[id]; var n: int = Game.data.traits[id]; var cost := Defs.trait_cost(n)
		_row(t.name, "%s%s   %s" % ["■ ".repeat(n), "□ ".repeat(Defs.TRAIT_MAX - n), "%d tokens" % cost if n < Defs.TRAIT_MAX else "Max"], t.note, func():
			if n >= Defs.TRAIT_MAX or Game.data.tokens < cost: Sfx.play("deny"); note.text = "Fully upgraded." if n >= Defs.TRAIT_MAX else "Not enough tokens: this costs %d." % cost; return
			Game.data.tokens -= cost; Game.data.traits[id] += 1; Game.save(); Sfx.play("buy"); _refresh())
	_head("SOFTWARE TACTICS")
	for id: String in Defs.TACTIC_ORDER:
		var t: Dictionary = Defs.TACTICS[id]; _row(t.name, "%d bandwidth" % t.cost if Game.data.traits.software >= t.need else "Needs Software %d" % t.need, t.note, func(): pass)

func _shop(title: String, group: String, items: Dictionary, holder: Dictionary, k: String) -> void:
	_head(title)
	for id: String in items:
		var d: Dictionary = items[id]; var own := Game.has_item(group, id, d); var state := "Equipped" if holder[k] == id else ("" if own else ("Locked" if d.has("ach") else "%d tokens" % d.cost))
		var hint: String = d.get("note", "") if own or not d.has("ach") else "Unlock: %s" % Defs.ACHIEVEMENTS[d.ach].note
		var b := _row(d.name, state, hint, func():
			if not Game.has_item(group, id, d):
				if not Game.buy(group, id, d): Sfx.play("deny"); note.text = hint if d.has("ach") else "Not enough tokens: this costs %d." % d.cost; return
				Sfx.play("buy")
			holder[k] = id; Game.save(); redress(); _refresh())
		b.focus_entered.connect(func(): # try it on
			var look := Game.my_look(); var skin: Dictionary = Defs.SKINS[Game.data.skin]
			if group == "body": look.body = id
			elif group == "head": look.head = id
			elif group == "paint": look.a = d.a; look.b = d.b
			else: skin = d
			rig.build(look); rig.hold(Game.data.loadout.main, skin))

func _paint() -> void:
	_shop("HEAD", "head", Defs.HEADS, Game.data.look, "head"); _shop("BODY", "body", Defs.BODIES, Game.data.look, "body"); _shop("PAINT", "paint", Defs.PAINTS, Game.data.look, "paint"); _shop("WEAPON SKIN", "skin", Defs.SKINS, Game.data, "skin")
	_head("LIGHTS"); _pick("Glow color", "In Red v Blue your lights show your team color.", Game.data.look, "glow", Defs.GLOWS.keys(), Defs.GLOWS.keys().map(func(k): return k.capitalize()), redress)

func _records() -> void:
	_head("%d kills   %d pops   %d matches won" % [Game.stat("kills"), Game.stat("headshots"), Game.stat("wins")])
	for id: String in Defs.ACHIEVEMENTS:
		var a: Dictionary = Defs.ACHIEVEMENTS[id]; _row(a.name, "Done" if Game.data.done.has(id) else "%d / %d" % [mini(int(Game.stat(a.stat)), a.goal), a.goal], "%s.  Pays %d tokens." % [a.note, a.tokens], func(): pass)

func _settings() -> void:
	var s: Dictionary = Game.data.set; var pct := func(a: Array): return a.map(func(v): return "%d%%" % roundi(v * 100))
	var sens := [0.4, 0.55, 0.7, 0.85, 1.0, 1.2, 1.4, 1.7, 2.0, 2.5]; var vol := [0.0, 0.2, 0.35, 0.5, 0.65, 0.8, 1.0]
	_pick("Stick sensitivity", "How fast the right stick turns you.", s, "pad", sens, pct.call(sens)); _pick("Zoomed sensitivity", "Stick speed while looking through the optic.", s, "zoom", sens, pct.call(sens))
	_pick("Button layout", "Combat: LT throws, R3 zooms, B melees, X tactic. Classic: LT aims, RB throws, R3 punches, LB tactic.", s, "layout", [0, 1], ["Combat", "Classic"], Game.bind)
	_pick("Aim smoothing", "Off is instant. More smoothing feels heavier.", s, "smooth", [0, 1, 2], ["Off", "Light", "Heavy"]); _pick("Look dead zone", "Raise this if your view drifts on its own.", s, "dead", [0.05, 0.1, 0.15, 0.2, 0.25], ["5%", "10%", "15%", "20%", "25%"]); _pick("Move dead zone", "Raise this if your robot walks on its own.", s, "dead_move", [0.06, 0.12, 0.18, 0.24, 0.3], ["6%", "12%", "18%", "24%", "30%"])
	_pick("Mouse and gyro sensitivity", "For gyro aiming, set Gyro to Mouse in this game's Steam controller settings.", s, "mouse", sens, pct.call(sens))
	_pick("Invert look", "", s, "invert", [0, 1], ["Off", "On"], func(): s.invert = bool(s.invert)); _pick("Aim help", "The stick drags over enemies, follows them a little, and leans in as you zoom.", s, "assist", [0, 1], ["Off", "On"], func(): s.assist = bool(s.assist))
	_pick("Field of view", "", s, "fov", [62.0, 68.0, 74.0, 80.0, 86.0], ["Narrow", "Snug", "Normal", "Wide", "Widest"])
	_pick("Graphics", "High draws at full resolution with contact shadows. Fast saves battery. Changes apply in the next arena.", s, "detail", [0, 1], ["Fast", "High"])
	_pick("Video link effects", "Static, color fringing and glitches when you're hit.", s, "feed", [0, 1], ["Off", "On"], func(): s.feed = bool(s.feed))
	_pick("Effects volume", "", s, "sfx", vol, pct.call(vol), Sfx.volumes); _pick("Music volume", "", s, "music", vol, pct.call(vol), Sfx.volumes)
