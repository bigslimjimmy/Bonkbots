class_name Menu extends Rows
## The garage: a pilot's terminal in the middle, the two robots on either side of it in their launch bay, with a lamp on the one in
## use, and behind the open door the arena it is going to. The glass is the same one the pilot looks through in a match. The title,
## the tabs, the hint and the keys stand in the same places on every page (Archive draws two of them itself).

signal play(rules: Dictionary)
const TABS := ["PLAY", "LOADOUT", "CHASSIS", "UPGRADES", "RECORDS", "SETTINGS", "FRIENDS"]
const LOADOUT := 1
const CHASSIS := 2
const UPGRADES := 3
const FRIENDS := 6
## What is seen of each arena: how far the photograph (tex/view_*.res) is pushed aside, the light that comes in, and the light in the bay.
const VIEWS := {"shatterbelt": [0.0, "dfe9ff", "9fb4d8"], "redline": [0.0, "ffb27a", "c88a78"], "spindle": [0.0, "f4f6d8", "9fb8a4"], "whiteout": [0.0, "cfe6ff", "93a8c0"], "cinder": [0.0, "ff8a4a", "a86a5a"], "verdant": [0.0, "ffd09a", "c0a892"], "quarantine": [0.0, "e6f2c0", "98a888"], "overgrowth": [0.0, "e8f2ee", "9cb0a8"], "vesper": [0.0, "b48aff", "8a78c8"], "narrows": [0.0, "8fb8ff", "8a78b0"], "longdrop": [0.0, "ffe2b0", "d8a8c0"], "plant": [0.0, "ff9a58", "a87468"], "brood": [0.0, "b0a0e0", "7a8a98"], "cloudbreak": [0.0, "ffeadc", "b8b4d0"], "meridian": [0.0, "ffe8c8", "94aac8"]}
var tab := 0
var page: Archive            # the two pages that fill the screen
var deco: Deco
var spin: float: # how far the right stick has turned the robot
	get: return _spin
var rig: RobotRig: # the one in use
	get: return rigs[Game.data.kind]
var near := "anthro"         # whose side of the page the selection is on
var tabs: HBoxContainer
var keys: Label
var stage: Node3D
var rigs := {}               # both of them, by kind
var shown := {}              # what the one in use is wearing
var _worn := {}              # what they have on, so that nothing is built twice
var _lamps := {}
var pods := {}               # to press on: the robots themselves
var _from: Button            # the row one came to them from
var place := ""              # the arena outside the door
var ui: Control
var glass: CanvasGroup
var _hit := 0.0
var _want := ""
var _far: ShaderMaterial
var _sun: DirectionalLight3D
var _rim: OmniLight3D
var _fill: DirectionalLight3D
var _lamp: StandardMaterial3D
var _env: Environment
var _cam: Camera3D
var _spin := 0.0
var _t := 0.0
const AT := {"anthro": -1.72, "xeno": 1.72} # where they stand
var _said := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); place = _outside(); P = Style.palette(Style.tint(place)); _stage()
	var lens := ColorRect.new(); lens.set_anchors_and_offsets_preset(PRESET_FULL_RECT); lens.mouse_filter = MOUSE_FILTER_IGNORE; var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/feed.gdshader"); lens.material = lm; lens.name = "lens"; add_child(lens); _lens = lens
	glass = CanvasGroup.new(); glass.fit_margin = 0.0; glass.clear_margin = 0.0; var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/visor.gdshader"); glass.material = gm; add_child(glass); _tube()
	ui = Control.new(); ui.size = get_viewport_rect().size; resized.connect(func() -> void: ui.size = size; _centre.call_deferred()); ui.mouse_filter = MOUSE_FILTER_IGNORE; ui.theme = Style.theme(P); glass.add_child(ui)
	deco = Deco.new(); deco.menu = self; deco.set_anchors_and_offsets_preset(PRESET_FULL_RECT); deco.mouse_filter = MOUSE_FILTER_IGNORE; ui.add_child(deco)
	page = Archive.new(); page.menu = self; ui.add_child(page)
	tabs = HBoxContainer.new(); tabs.scale = Vector2.ONE * 0.84; tabs.add_theme_constant_override("separation", 2); ui.add_child(tabs)
	for i in TABS.size(): var b := Button.new(); b.text = TABS[i]; b.focus_mode = FOCUS_NONE; b.toggle_mode = true; b.add_theme_font_size_override("font_size", 18); b.pressed.connect(open.bind(i)); tabs.add_child(b)
	scroll = ScrollContainer.new(); scroll.anchor_left = 0.5; scroll.anchor_right = 0.5; scroll.anchor_bottom = 1.0; scroll.offset_left = -300; scroll.offset_right = 300; scroll.offset_top = 164; scroll.offset_bottom = -102
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; ui.add_child(scroll)
	list = VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 4); scroll.add_child(list)
	note = Label.new(); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; note.add_theme_font_override("font", Style.font()); note.add_theme_constant_override("line_spacing", -6); keys = Label.new(); keys.add_theme_font_size_override("font_size", 15)
	for e: Array in [[note, 338, -85, -43], [keys, 400, -39, -16]]: var l: Label = e[0]; l.anchor_left = 0.5; l.anchor_right = 0.5; l.anchor_top = 1.0; l.anchor_bottom = 1.0; l.offset_left = -e[1]; l.offset_right = e[1]; l.offset_top = e[2]; l.offset_bottom = e[3]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ui.add_child(l)
	for k: String in AT: var b := Pod.new(); b.menu = self; b.kind = k; ui.add_child(b); pods[k] = b
	Net.changed.connect(func() -> void: _stale = true); _dye(); open(0)
var _stale := false
var keypad: Keypad
func _exit_tree() -> void: Net.listen(false)

static func _aloft() -> bool: return int(Game.data.rules.mode) == 2 # Rocket Bonk goes where there is an edge
## The arena the next match starts in, as far as anybody knows.
func _outside() -> String:
	var m := int(Game.data.rules.map); if _aloft() and (m <= 0 or Defs.MAPS[m - 1].kind != "isles"): return Defs.MAPS[Defs.MAPS.find_custom(func(e: Dictionary) -> bool: return e.kind == "isles")].id
	return Defs.MAPS[Defs.JOURNEY[0] if m == 0 else (clampi(m, 1, Defs.MAPS.size()) - 1 if m > 0 else Defs.MAPS.size() - 1)].id

func _dye() -> void:
	ui.theme = Style.theme(P); note.add_theme_color_override("font_color", P.ink); keys.add_theme_color_override("font_color", P.dim)
	for b: Button in tabs.get_children():
		var no := Style.box(Color.TRANSPARENT, Style.soft(P.line, 0.25)); var on := Style.box(P.line, P.line); for st: Array in [["normal", no], ["hover", Style.box(Style.soft(P.line, 0.18), P.line)], ["pressed", on], ["hover_pressed", on]]: st[1].content_margin_left = 9; st[1].content_margin_right = 9; st[1].content_margin_top = 5; st[1].content_margin_bottom = 5; b.add_theme_stylebox_override(st[0], st[1])
	var m: ShaderMaterial = glass.material; m.set_shader_parameter("tint", P.line); m = get_node("lens").material; m.set_shader_parameter("tint", P.line)
	var v: Array = VIEWS[place]; _sun.light_color = Color(v[1]); _rim.light_color = Color(v[1]); _fill.light_color = Color(v[2]).lerp(Color.WHITE, 0.45); _env.ambient_light_color = Color(v[2]); _lamp.emission = P.line; _lamp.albedo_color = P.line.darkened(0.6)

## Another arena, or another colour for the visor: the picture outside breaks up and comes back as the new one.
func _retune() -> void:
	var to := _outside(); P = Style.palette(Style.tint(to)); _hit = maxf(_hit, 0.55)
	if to != place: place = to; _want = "res://tex/view_%s.res" % to; ResourceLoader.load_threaded_request(_want)
	_dye(); _refresh()

## The drawn part of the page.
class Deco extends Control:
	var t := 0.0
	var menu: Menu
	func _process(d: float) -> void: t += d; queue_redraw()
	func put(p: Vector2, s: String, k: int, col: Color, al := 0.0, f: Font = null) -> void: # al: 0 from here, 1 up to here
		f = f if f else Style.font("-Semibold"); var q := p - Vector2(Style.wide(f, s, k) * al, 0); draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, 6, Color(0.01, 0.02, 0.03, 0.55)); draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, col)
	func _draw() -> void:
		var W := size.x; var H := size.y; var P := menu.P; var L: Color = P.line; var D: Color = P.dark; var x := W * 0.5
		for b: Array in [[0.0, 0.92, 108.0, 0.80], [108.0, 0.80, 210.0, 0.0], [H - 190.0, 0.0, H - 70.0, 0.78], [H - 70.0, 0.78, H, 0.92]]: draw_polygon(PackedVector2Array([Vector2(0, b[0]), Vector2(W, b[0]), Vector2(W, b[2]), Vector2(0, b[2])]), PackedColorArray([Color(D, b[1]), Color(D, b[1]), Color(D, b[3]), Color(D, b[3])]))
		Style.corners(self, Rect2(22, 19, W - 44, H - 38), Style.soft(L, 0.75), 26.0); Style.logo(self, Vector2(x, 26), 47.0, P); put(Vector2(x, 93), "REMOTE COMBAT SPORT // PILOT TERMINAL" + ("█" if fmod(t, 1.1) < 0.6 else " "), 17, P.dim, 0.5)
		# the sheet the list is on, and where the door leads
		var r := Rect2(x - 312, 134, 624, H - 228); draw_rect(r, Color(D, 0.86)); draw_rect(Rect2(r.position, Vector2(r.size.x, 22)), Color(L, 0.20)); draw_rect(r, Style.soft(L, 0.42), false, 1.5); draw_line(r.position + Vector2(0, 22), r.position + Vector2(r.size.x, 22), Style.soft(L, 0.42), 1.0); Style.corners(self, r, L, 18.0, 3.0)
		var F := Style.font("-Bold"); var how := int(Game.data.rules.map) if not Menu._aloft() else 1; var to := "THE JOURNEY STARTS HERE" if how == 0 else ("SHUFFLED: ANYWHERE" if how < 0 else "NEXT ARENA"); var ma: Dictionary = Defs.MAPS[Defs.MAPS.find_custom(func(m: Dictionary) -> bool: return m.id == menu.place)]
		put(r.position + Vector2(9, 17), TABS[menu.tab], 17, P.ink, 0.0, F); put(Vector2(r.end.x - 9, r.position.y + 17), ma.name.to_upper() if how >= 0 else "SOMEWHERE", 17, P.ink, 1.0, F); put(Vector2(r.end.x - 21 - Style.wide(F, ma.name.to_upper() if how >= 0 else "SOMEWHERE", 17), r.position.y + 16), to, 15, L, 1.0)
		for s: float in [-1.0, 1.0]: # rulers down its sides
			var e := x + s * 318.0; for k in 41: draw_line(Vector2(e, r.position.y + r.size.y * k / 40.0), Vector2(e + s * (12 if k % 5 == 0 else 6), r.position.y + r.size.y * k / 40.0), Style.soft(L, 0.55 if k % 5 == 0 else 0.28), 1.0)
		# the strip at the foot, where the hints come up
		var who := menu.hovered(); var fo := get_viewport().gui_get_focus_owner(); if who != "" or (fo is Button and fo.get_parent() == menu.list and not fo.has_meta("steps")): # from here it is over to the robots
			for s: float in [-1.0, 1.0]: for q in 3: var u := fposmod(t * 1.3 - q * 0.28, 1.0); var ax := x + s * (344.0 + q * 11.0); var ay := r.position.y + r.size.y * 0.5; draw_polyline(PackedVector2Array([Vector2(ax, ay - 13), Vector2(ax + s * 9.0, ay), Vector2(ax, ay + 13)]), Style.soft(L, 0.30 + 0.60 * (1.0 - u)), 2.5, true)
		if who != "": var pr := Rect2(menu.pods[who].position, menu.pods[who].size); draw_rect(pr, Color(L, 0.07)); Style.corners(self, pr, P.ink, 26.0, 4.0); var tx: String = "IN USE" if who == Game.data.kind else "[%s] PILOT THIS ONE" % ("A" if Game.pad else "ENTER"); var tw := Style.wide(F, tx, 20) + 26.0; var tr := Rect2(pr.get_center().x - tw * 0.5, pr.end.y - 34, tw, 27); draw_rect(tr, P.pop if who != Game.data.kind else L); draw_string(F, tr.position + Vector2(13, 20), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, D)
		var y := H - 86.0; var strip := PackedVector2Array([Vector2(x - 330, y), Vector2(x + 330, y), Vector2(x + 352, y + 22), Vector2(x + 352, y + 44), Vector2(x - 352, y + 44), Vector2(x - 352, y + 22)]); draw_colored_polygon(strip, Color(D, 0.9)); strip.append(strip[0]); draw_polyline(strip, Style.soft(L, 0.6), 1.5, true)
		for kind: String in menu.rigs: # whose robot is whose, how far it has got and what it carries
			var g: RobotRig = menu.rigs[kind]; if g.head == null: continue
			var c := menu._cam.unproject_position(g.global_position + Vector3(0, 1.0, 0)).x; var on: bool = kind == Game.data.kind; var l: Dictionary = Game.data.lines[kind]; var n := "%s %.2f M" % [String(Defs.KINDS[kind].name).to_upper(), g.R.height]; var w := Style.wide(F, n, 22) + 26.0; draw_rect(Rect2(c - 110, 141, 220, 53), Color(D, 0.62))
			if on: draw_rect(Rect2(c - w * 0.5, 128, w, 27), L); draw_string(F, Vector2(c - w * 0.5 + 13, 149), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, D)
			else: draw_rect(Rect2(c - w * 0.5, 128, w, 27), Color(D, 0.7)); draw_rect(Rect2(c - w * 0.5, 128, w, 27), Style.soft(L, 0.45), false, 1.0); put(Vector2(c, 149), n, 22, P.dim, 0.5, F)
			var ink: Color = P.ink if on else P.dim; put(Vector2(c - 100, 175), "LVL %02d" % (1 + int(l.xp / 1000)), 18, ink, 0.0, F); put(Vector2(c + 100, 175), "%d TOKENS" % l.tokens, 18, P.pop if on else P.dim, 1.0, F); Style.cells(self, Vector2(c - 100, 182), Vector2(202, 6), fmod(l.xp, 1000.0) / 1000.0, L if on else P.dim, 20)
			for e: Array in [["MAIN", l.loadout.main, 62.0], ["SIDEARM", l.loadout.side, 38.0]]:
				var s := String(Defs.gun_name(e[1], Game.made(e[1], kind))).to_upper(); var full := Style.wide(Style.font("-Semibold"), e[0], 15) + 10.0 + Style.wide(F, s, 19); put(Vector2(c - full * 0.5, H - e[2]), e[0], 15, L if on else P.dim); put(Vector2(c + full * 0.5, H - e[2]), s, 19, ink, 1.0, F)

func _stage() -> void: # a launch bay: the door is up
	stage = Node3D.new(); add_child(stage); var v: Array = VIEWS[place]; var K := Kit.new({style = "human", build = ["4a5056", "2c3136", "ffd9a0"], third = "8a5a34", seed = 4}, 9)
	var c := Camera3D.new(); c.position = Vector3(0, 1.10, 5.42); c.fov = 29.5; # a long lens: they stand at the edges of the picture and mustn't be drawn out by it
	stage.add_child(c); c.current = true; _cam = c
	_sun = DirectionalLight3D.new(); _sun.rotation_degrees = Vector3(-24, 146, 0); _sun.light_energy = 2.2; _sun.shadow_enabled = true; _sun.directional_shadow_max_distance = 24.0; stage.add_child(_sun)
	_fill = DirectionalLight3D.new(); _fill.rotation_degrees = Vector3(-34, -32, 0); _fill.light_energy = 1.05; _fill.shadow_enabled = true; _fill.directional_shadow_max_distance = 24.0; stage.add_child(_fill)
	_rim = OmniLight3D.new(); _rim.position = Vector3(0.0, 2.3, -2.2); _rim.omni_range = 6.0; _rim.light_energy = 2.4; stage.add_child(_rim)
	for k: String in AT: var spot := SpotLight3D.new(); spot.position = Vector3(AT[k] * 0.9, 3.5, 1.5); spot.rotation_degrees = Vector3(-66, 0, 0); spot.spot_range = 6.0; spot.spot_angle = 27.0; spot.light_energy = 0.0; spot.light_color = Color("fff0dc"); stage.add_child(spot); _lamps[k] = spot
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/space.gdshader")
	for k: Array in [["zenith", Color("56616c")], ["horizon", Color("b0a498")], ["neb_a", Color("4a5a68")], ["neb_b", Color("6a7684")], ["cloud_col", Color("ffe6c8")], ["stars", 0.0], ["clouds", 0.28], ["ring", 0.0], ["photo", Arena._tex("sky_dusk")], ["photo_on", 1.0], ["photo_u", 0.6001], ["photo_gain", 0.8], ["photo_tint", Color("e8ecf2")], ["floor_col", Color("2c2c2e")], ["flat_world", 1.0], ["air", 0.85]]: sm.set_shader_parameter(k[0], k[1])
	var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; var env := Environment.new(); _env = env; env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.45; env.ambient_light_energy = 0.55; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0; env.glow_enabled = true; env.glow_intensity = 0.7
	env.ssao_enabled = true; env.ssao_radius = 0.8; var we := WorldEnvironment.new(); we.environment = env; stage.add_child(we)
	var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/build.gdshader"); Arena.textured(bm); _lamp = StandardMaterial3D.new(); _lamp.emission_enabled = true; _lamp.emission_energy_multiplier = 2.6
	var put := func(m: Mesh, mat: Material, shadow := true) -> void:
		if m == null: return
		var q := MeshInstance3D.new(); q.mesh = m; q.material_override = mat; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; stage.add_child(q)
	var far := MeshInstance3D.new(); var fq := QuadMesh.new(); fq.size = Vector2(1.8, 1.0) * 2.0 * 200.0 * tan(deg_to_rad(c.fov * 0.5)); far.mesh = fq; far.transform = c.transform * Transform3D(Basis(), Vector3(0, 0, -200)); far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # photographed by dev/view.gd, packed by dev/backdrop.gd
	_far = ShaderMaterial.new(); _far.shader = load("res://shaders/backdrop.gdshader"); _far.set_shader_parameter("photo", load("res://tex/view_%s.res" % place)); _far.set_shader_parameter("shift", v[0]); _far.set_shader_parameter("soft", 0.6); far.material_override = _far; stage.add_child(far)
	var b := K.base; var I := Transform3D.IDENTITY; var steel := Parts.solid("565d64"); var dark := Parts.solid("2b3036"); var pale := Parts.solid("9a9c98"); var warn := Parts.solid("c8962a"); var glow := Parts.Builder.new()
	# the floor, and the two turntables let into it
	for i in 9: for j in 7: K.bx(b, I, Vector3(i * 1.30 - 5.2, -0.07, j * 1.30 - 3.9), Vector3(1.285, 0.10, 1.285), K.vary(dark, 0.10), Kit.DECK, 0.012)
	for x: float in AT.values():
		var o := Transform3D(Basis().scaled(Vector3(0.78, 1, 0.78)), Vector3(x, 0, 0)); b.lathe([[-0.03, 1.30], [0.010, 1.29], [0.022, 1.25], [0.022, 1.12], [0.008, 1.10]], 72, steel, Kit.STEEL, o); b.lathe([[0.008, 1.10], [0.030, 1.07], [0.034, 1.02], [0.034, 0.02]], 72, dark, Kit.DECK, o); glow.lathe([[0.012, 1.118], [0.027, 1.112], [0.027, 1.096], [0.012, 1.090]], 72, Color.WHITE, Kit.STEEL, o)
		for q in 24: var a := q * TAU / 24; b.box(o * Vector3(cos(a) * 1.19, 0.026, sin(a) * 1.19), Vector3(0.024, 0.014, 0.024), pale, Kit.STEEL, 0.004)
	# the sill of the door, striped, with lamps along it
	K.bx(b, I, Vector3(0.0, -0.02, -4.00), Vector3(12.0, 0.16, 0.44), steel, Kit.STEEL, 0.02); for q in 40: b.box(Vector3(q * 0.30 - 5.85, 0.062, -4.0), Vector3(0.13, 0.006, 0.40), warn if q % 2 else dark, Kit.STEEL, 0.001, Vector3(0, 0.5, 0))
	for q in 11: glow.box(Vector3(q * 1.0 - 5.0, 0.07, -3.72), Vector3(0.34, 0.02, 0.03), Color.WHITE, Kit.STEEL, 0.004)
	# the frame: a jamb on either side, a beam with the shutter rolled up in it
	for s: float in [-1.0, 1.0]:
		var x := s * 3.72; K.bx(b, I, Vector3(x + s * 0.42, 2.1, -3.75), Vector3(0.84, 4.4, 0.72), steel, Kit.STEEL, 0.05); K.bx(b, I, Vector3(x + s * 0.10, 2.1, -3.36), Vector3(0.20, 4.3, 0.10), dark, Kit.STEEL, 0.02); K.bx(b, I, Vector3(x + s * 0.55, 2.1, -3.34), Vector3(0.42, 4.0, 0.08), K.shade(steel, 0.75), Kit.STEEL, 0.03)
		glow.box(Vector3(x + s * 0.285, 1.7, -3.31), Vector3(0.035, 2.6, 0.03), Color.WHITE, Kit.STEEL, 0.006)
		for q in 7: b.box(Vector3(x + s * 0.10, 0.25 + q * 0.17, -3.305), Vector3(0.20, 0.075, 0.012), warn, Kit.STEEL, 0.002, Vector3(0, 0, 0.6 * s))
		for q in 5: b.bolt(Vector3(x + s * 0.72, 0.4 + q * 0.75, -3.30), 0.026, pale, Kit.STEEL, I)
		b.sweep([Vector3(x + s * 0.62, 0.0, -3.24), Vector3(x + s * 0.62, 1.2, -3.22), Vector3(x + s * 0.55, 2.2, -3.22), Vector3(x + s * 0.58, 4.0, -3.24)], 0.035, dark, Kit.IRON, I, 8, 5); b.sweep([Vector3(x + s * 0.72, 0.0, -3.24), Vector3(x + s * 0.74, 1.4, -3.21), Vector3(x + s * 0.68, 2.6, -3.22), Vector3(x + s * 0.70, 4.0, -3.24)], 0.024, warn, Kit.IRON, I, 8, 5)
	K.bx(b, I, Vector3(0, 4.02, -3.75), Vector3(10.0, 0.60, 0.80), steel, Kit.STEEL, 0.05); for q in 3: K.bx(b, I, Vector3(0, 3.70 - q * 0.085, -3.86), Vector3(8.1, 0.075, 0.06), K.vary(pale, 0.08), Kit.STEEL, 0.012)
	K.bx(b, I, Vector3(0, 3.45, -3.86), Vector3(8.1, 0.09, 0.10), warn, Kit.STEEL, 0.015); glow.box(Vector3(0, 3.74, -3.33), Vector3(7.6, 0.05, 0.04), Color.WHITE, Kit.STEEL, 0.008)
	# crates by the door
	for e: Array in [[2.95, 0.36, -2.75, 0.95, 0.72, 0.70, 0.12, steel], [3.05, 0.94, -2.80, 0.62, 0.44, 0.52, -0.15, warn], [-3.00, 0.30, -2.85, 0.80, 0.60, 0.60, 0.35, dark]]: var f := Transform3D(Basis(Vector3.UP, e[6]), Vector3(e[0], e[1], e[2])); K.bx(b, f, Vector3.ZERO, Vector3(e[3], e[4], e[5]), e[7], Kit.STEEL, 0.03); K.bx(b, f, Vector3(0, e[4] * 0.30, 0), Vector3(e[3] + 0.03, 0.05, e[5] + 0.03), dark, Kit.STEEL, 0.01); K.bx(b, f, Vector3(0, -e[4] * 0.34, 0), Vector3(e[3] + 0.03, 0.05, e[5] + 0.03), dark, Kit.STEEL, 0.01)
	put.call(b.done(), bm); put.call(K.det.done() if K.det.v.size() else null, bm); put.call(glow.done(), _lamp, false)
	for k: String in AT: var g := RobotRig.new(); g.calm = 1.0; g.clean = true; g.position.x = AT[k]; stage.add_child(g); rigs[k] = g
	redress()

var _fade := 0.0
## Dresses both robots the way they go into a match. Not while the full pages are up, which have robots of their own.
func redress() -> void:
	shown = Game.my_look(); if page and page.visible: return
	for k: String in rigs:
		var look := Game.my_look(k); var id: String = Game.data.lines[k].loadout.main; var s := Game.sight(id, k); var m := Game.made(id, k); var coat := Defs.finish(Game.of(k).skin, k, id, m); var a := var_to_str([look, id, s, coat, m]); if a == _worn.get(k, ""): continue
		_worn[k] = a; var g: RobotRig = rigs[k]; g.build(look); g.hold(id, coat, {make = m, sight = s})
## Steps over to the other kind of robot, with everything that belongs to it.
func become(kind: String) -> void:
	if kind == Game.data.kind: return
	Game.data.kind = kind; Game.save(); Sfx.nav("ui_ok", -3.0); _hit = 1.0; P = Style.palette(Style.tint(place)); _dye(); if page.visible: page.fresh(); return
	redress(); _refresh()
## Whose robot the selection is on, if it is on one.
func hovered() -> String:
	for k: String in pods: if pods[k].has_focus(): return k
	return ""
## A row that has nothing to change to its left and right: from there it is over to the robots.
func _aside(e: InputEvent, b: Button) -> void:
	for k: String in pods: if e.is_action_pressed("ui_left" if AT[k] < 0.0 else "ui_right"): b.accept_event(); _from = b; pods[k].grab_focus()
func back_from_pods() -> void: _focus(_from if is_instance_valid(_from) and _from.is_inside_tree() else (buttons()[0] if buttons().size() else null))

## One of the two robots, to choose it: a press, and it is the one that goes into the arena.
class Pod extends Button:
	var menu: Menu; var kind := ""
	func _ready() -> void:
		for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		focus_mode = FOCUS_CLICK # up and down pass it by
		focus_entered.connect(func() -> void: var d: Dictionary = Defs.KINDS[kind]; menu.say(("%s. This is the one you pilot." if Game.data.kind == kind else "%s. Press " + ("A" if Game.pad else "Enter") + " to pilot it.") % d.note); Sfx.nav())
		mouse_entered.connect(func() -> void: if not has_focus() and Input.get_last_mouse_velocity().length() > 1.0: menu._from = null; grab_focus())
		pressed.connect(func() -> void:
			if Game.data.kind == kind: Sfx.nav("ui_ok", -5.0); menu.back_from_pods()
			else: menu.become(kind))
		gui_input.connect(func(e: InputEvent) -> void:
			for a: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_cancel"]: if e.is_action_pressed(a): accept_event(); if a != ("ui_left" if menu.AT[kind] < 0.0 else "ui_right"): menu.back_from_pods(); return)

func _process(dt: float) -> void:
	if _stale and tab == FRIENDS and not is_instance_valid(keypad): _stale = false; _refresh()
	var who := get_viewport().gui_get_focus_owner(); if who and "kind" in who: near = who.kind
	_t += dt; var v := Game.stick(true).x; _spin += v * dt * 3.0; _note_t += dt
	if note.text != _said: 
		_said = note.text; note.add_theme_font_size_override("font_size", 16)
	note.visible_characters = int(_note_t * 90.0) if _note_t * 90.0 < note.text.length() else -1
	if _want != "" and ResourceLoader.load_threaded_get_status(_want) == ResourceLoader.THREAD_LOAD_LOADED: _far.set_shader_parameter("photo2", ResourceLoader.load_threaded_get(_want)); _far.set_shader_parameter("shift2", VIEWS[place][0]); _want = ""; _fade = 0.001
	if _fade > 0.0:
		_fade = minf(1.0, _fade + dt * 2.6); _far.set_shader_parameter("turn", _fade)
		if _fade >= 1.0: _far.set_shader_parameter("photo", _far.get_shader_parameter("photo2")); _far.set_shader_parameter("shift", _far.get_shader_parameter("shift2")); _far.set_shader_parameter("turn", 0.0); _fade = 0.0
	_hit = move_toward(_hit, 0.0, dt * 2.0); (glass.material as ShaderMaterial).set_shader_parameter("hit", _hit if Game.data.set.feed else 0.0)
	for k: String in rigs:
		var on: bool = k == Game.data.kind; var g: RobotRig = rigs[k]; var s := -signf(AT[k]); var lit: bool = hovered() == k; (_lamps[k] as SpotLight3D).light_energy = move_toward((_lamps[k] as SpotLight3D).light_energy, (4.2 if on else 0.35) + (2.6 if lit else 0.0), dt * 12.0); if stage.visible and _cam: var c_ := _cam.unproject_position(g.global_position + Vector3(0, 1.0, 0)).x; pods[k].position = Vector2(c_ - 118, 200); pods[k].size = Vector2(236, ui.size.y - 288)
		g.rotation.y = PI + s * 0.16 + sin(_t * 0.4 + s) * 0.10 + (_spin if (k == hovered() or (on and hovered() == "")) else 0.0); if stage.visible: g.animate(dt, Vector3.ZERO, true, sin(_t * 0.7 + s) * 0.05, false, 0.0)

func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(keypad): return
	if e.is_action_pressed("tab_l"): open(posmod(tab - 1, TABS.size())); accept_event()
	elif e.is_action_pressed("tab_r"): open(posmod(tab + 1, TABS.size())); accept_event()
	elif e.is_action_pressed("ui_cancel") and tab != 0: open(0, -1, "ui_back"); accept_event()
	elif e.is_action_pressed("kind"): become("anthro" if Game.data.kind == "xeno" else "xeno"); accept_event()
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"): # nothing selected yet
		if get_viewport().gui_get_focus_owner() == null: open(tab)

func open(i: int, keep := -1, boop := "ui_ok") -> void:
	if i != tab or keep < 0: Sfx.nav(boop, -5.0); _hit = maxf(_hit, 0.30)
	tab = i; Net.listen(i == FRIENDS); Sfx.radio.slim = i == LOADOUT; note.text = ""; _centre()
	for k in tabs.get_child_count(): tabs.get_child(k).set_pressed_no_signal(k == i)
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	var board := i in [LOADOUT, CHASSIS]; stage.visible = not board; deco.visible = not board; scroll.visible = not board; for k: String in pods: pods[k].visible = not board
	if board: page.show_page(i)
	else: page.visible = false; redress(); [_play, _play, _play, _traits, _records, _settings, _friends][i].call()
	if keep < 0: scroll.set_deferred("scroll_vertical", 0)
	keys.text = "[A] SELECT  [B] BACK  [LB/RB] PAGE  [Y] ANTHRO/XENO  [R] TURN" if Game.pad else "[ENTER] SELECT  [ESC] BACK  [Q/E] PAGE  [X] ANTHRO/XENO"
	var all := buttons(); if not board: for b: Button in all: if not b.has_meta("steps"): b.gui_input.connect(_aside.bind(b))
	if all.size(): _focus.call_deferred(_first(all) if board and keep < 0 else all[clampi(keep, 0, all.size() - 1)])
## On the full pages: the gun or the head the robot in use has now.
func _first(all: Array) -> Button:
	for b: Button in all: if b is Archive.Cell and b.kind == Game.data.kind and b.on: return b
	return all[0]
func _centre() -> void: tabs.position = Vector2((ui.size.x - tabs.get_combined_minimum_size().x * 0.84) * 0.5, 103)
func again() -> void: redress(); _refresh()
var _lens: ColorRect
## The old screen, on or off, here as in a match.
func _tube() -> void: for c: CanvasItem in [_lens, glass]: (c.material as ShaderMaterial).set_shader_parameter("crt", 1.0 if Game.data.set.get("crt", true) else 0.0)

## Everything on the page that can be selected, from the top.
func buttons() -> Array: return (page if page.visible else list).find_children("*", "Button", true, false)

func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree(): c.grab_focus()

func _refresh() -> void:
	open(tab, maxi(0, buttons().find(get_viewport().gui_get_focus_owner())))

func _play() -> void:
	var r: Dictionary = Game.data.rules
	var go := _row("START MATCH", "", "You're the pilot. The robot is replaceable.", func(): Sfx.play("buy", null, -2.0); play.emit(r.duplicate())); _big_row(go, 32)
	_pick("Mode", "Red v Blue: two teams. Free For All: everyone is the problem. Rocket Bonk: everyone, on islands in the sky, with nothing but rocket launchers.", r, "mode", [0, 1, 2], Defs.MODES, func(): _retune.call_deferred())
	_arenas(r)
	_pick("Bots", "Bots fill both teams evenly with you.", r, "bots", [1, 3, 5, 7, 9, 11], ["1", "3", "5", "7", "9", "11"])
	_pick("Bot skill", "Rookies are slow to notice and slower to shoot. An Ace has already seen you. Rookies alone are practice: no tokens.", r, "diff", range(Defs.DIFFS.size()), Defs.DIFFS)
	_pick("Round time", "Most kills when time runs out wins the round.", r, "minutes", [1, 2, 3, 5, 8, 10], ["1 min", "2 min", "3 min", "5 min", "8 min", "10 min"])
	_pick("Rounds", "The match ends early once a winner is certain.", r, "rounds", [1, 3, 5, 7], ["1", "Best of 3", "Best of 5", "Best of 7"])
	_pick("Kill cap", "End a round early when someone reaches this many kills.", r, "cap", [0, 10, 20, 30, 50], ["None", "10", "20", "30", "50"])
	if int(r.mode) != 2: _start_with(r)
	if int(r.mode) != 2 and not _all_hammers(r): _pick("Mallet round", "Hammers and swords, no guns. One round per match (matches of 3 or more), never, or always.", r, "mallet", [0, 1, 2], ["One per match", "Off", "Every round"]); _pick("Mallet round weapons", "Everybody brings their own from the LOADOUT page, or all get the same.", r, "arms", [0, 1, 2], ["Everyone's own", "Hammers", "Swords"])
	_row("Quit", "", "Back to Steam." if Game.from_steam else "Back to the desktop.", func(): Game.save(); get_tree().quit())

func _start_with(r: Dictionary) -> void: _pick("Everyone starts with", "Their own guns from the LOADOUT page, or all the same: a sniper, a rocket launcher or a shotgun with a pistol beside it, or a hammer and nothing else. What lies in the arena is still there to pick up.", r, "start", range(Defs.STARTS.size()), Defs.STARTS.map(func(e: Array) -> String: return e[0]), func() -> void: _retune.call_deferred())
static func _all_hammers(r: Dictionary) -> bool: return Defs.STARTS[clampi(int(r.get("start", 0)), 0, Defs.STARTS.size() - 1)][1].has("arm")

## The arenas in the order of the story. Rocket Bonk needs an edge to be blown over, so there it is only those that have one.
func _arenas(r: Dictionary) -> void:
	var maps := range(1, Defs.MAPS.size() + 1); maps.sort_custom(func(x: int, y: int) -> bool: return posmod(Defs.JOURNEY.find(x - 1), 99) < posmod(Defs.JOURNEY.find(y - 1), 99)); var up := maps.filter(func(i: int) -> bool: return Defs.MAPS[i - 1].kind == "isles"); var named := func(i: int) -> String: return Defs.MAPS[i - 1].name.capitalize()
	if int(r.mode) != 2: _pick("Arena", "Journey runs from the green sanctuary to the burning ruins. Shuffle picks at random.", r, "map", [0, -1] + maps, ["Journey", "Shuffle"] + maps.map(named), func() -> void: _retune.call_deferred()); return
	var o := {map = int(r.map) if int(r.map) in up else 0}
	_pick("Arena", "Rocket Bonk is played high above the clouds. Mind the edge.", o, "map", [0] + up, ["One after the other" if up.size() > 1 else named.call(up[0])] + up.map(named) if up.size() > 1 else [named.call(up[0]), named.call(up[0])], func() -> void: r.map = o.map if o.map > 0 else 0; _retune.call_deferred())

# ---------------------------------------------------------------- friends

func _type(title: String, hint: String, code: bool, done: Callable, start := "") -> void:
	keypad = Keypad.new(); keypad.place = place; keypad.title = title; keypad.hint = hint; keypad.code = code; keypad.on_done = done; keypad.text = start
	if not code: keypad.letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	scroll.visible = false; keypad.tree_exited.connect(func() -> void: if is_inside_tree(): scroll.visible = true; open.call_deferred(FRIENDS, 0)); ui.add_child(keypad)

func _my_code() -> void:
	if Net.code == "": _tell("No code: this device can't reach the internet. Friends on the same Wi-Fi can still join.", P.hot); return
	var b := _row("YOUR CODE", Net.pretty(Net.code), "Send this to your friends. They pick JOIN WITH A CODE and type it in, and that's all. It works until you close the game. Press A to copy it." if Net.code == Net.room else "Send this to your friend, then type in theirs. Press A to copy it. It holds your internet address, so only share it with people you trust.", func() -> void: DisplayServer.clipboard_set(Net.pretty(Net.code)); note.text = "Copied."; Sfx.play("pickup"))
	b.custom_minimum_size.y = 62; (b.get_node("v") as Label).add_theme_font_size_override("font_size", 30)
	if Net.code != Net.room: _tell("The page where devices find each other can't be reached, so it takes both of your codes this time." + (" This connection gives every visitor a different door, which often blocks direct links." if Net.strict else ""), P.hot)

func _friends() -> void:
	if Net.status != "": _tell(Net.status, P.pop)
	match Net.role:
		"": _friends_none()
		"host": _friends_host()
		_: _friends_client()

func _friends_none() -> void:
	_big_row(_row("HOST A GAME", "", "Up to three friends can join. On the same Wi-Fi they'll see your game on this page. Over the internet they type in your code.", func() -> void: Sfx.play("buy", null, -2.0); Net.host()))
	_head("GAMES ON THIS WI-FI")
	if Net.nearby.is_empty(): _tell("Looking… Your friend picks HOST A GAME and it shows up here.")
	for g: Dictionary in Net.nearby.values():
		_row("%s's game" % g.name, "Different version" if g.old else ("%d in, playing" % g.n if g.busy else "%d in" % g.n), "Press A to join. If a match is running you'll be in the next one.", func() -> void:
			if g.old: Sfx.play("deny"); note.text = "You both need the same copy of Bonk Bots."
			else: Net.join(g.ip, g.port))
	_head("OVER THE INTERNET"); _row("Join with a code", "", "Your friend hosts and sends you the code on their screen. Your devices then connect directly.", func() -> void: _type("YOUR FRIEND'S CODE", "It's on their screen after HOST A GAME.", true, _their_code))
	_head("YOU"); _name_row()

## A short code is all it takes. A long one holds the friend's address, and their router needs ours as well.
func _their_code(t: String) -> String:
	if Net.clean(t).length() == Meet.LONG: return Net.use_code(t)
	var a := Net.from_code(t)
	if a.is_empty(): return "That code doesn't look right. Check it letter by letter."
	if a.has("old"): return "That code is from a different version of Bonk Bots. You both need the same copy."
	Net.prepare(); _once = t; return ""
var _once := ""              # a long code that waits for our own address

func _name_row() -> void: _row("Your name", Game.data.callsign, "What the others see above your robot.", func() -> void: _type("YOUR NAME", "Up to 12 letters.", false, func(t: String) -> String:
	if t == "": return "It needs at least one letter."
	Game.data.callsign = t; Game.save(); return "", String(Game.data.callsign).to_upper().left(12)))

func _players() -> void:
	_head("PLAYERS  %d of %d" % [Net.people.size(), Net.MAX])
	for p: Dictionary in Net.people: _row(p.name, "You" if p.id == Net.me else ("Host" if p.id == 1 else ("%d ms away" % Net.ping(p.id) if Net.hosting() else "")), "%s with the %s" % [Defs.KINDS[p.look.kind].name, Defs.gun_name(p.loadout.main, p.look.kind)], func() -> void: pass)

func _friends_host() -> void:
	if Net.conn == null: return
	_big_row(_row("START MATCH", "" if Net.people.size() > 1 else "Nobody here yet", "Everyone goes in together.", func() -> void:
		if Net.people.size() < 2: Sfx.play("deny"); note.text = "Wait for a friend to join first. To play alone, use the PLAY page."
		else: Sfx.play("buy", null, -2.0); Net.begin()))
	_head("OVER THE INTERNET"); _my_code()
	if Net.code != "" and Net.code != Net.room: _row("Enter your friend's code", "", "Your router only lets in people you've called. This calls your friend.", func() -> void: _type("YOUR FRIEND'S CODE", "It's on their screen after they typed in yours.", true, Net.use_code))
	_players(); _head("MATCH"); var r: Dictionary = Game.data.rules; var n: Dictionary = Game.data.net
	_pick("Friends are", "In Red v Blue: all on your side against the bots, or spread over both teams.", n, "pals", [0, 1], ["Together", "Against each other"])
	_pick("Upgrades", "The same for all: every pilot's robot has its slots filled the same way for this match, a bit of everything. Nobody loses what they earned.", n, "even", [0, 1], ["Everyone's own", "The same for all"])
	_pick("Mode", "Red v Blue: two teams. Free For All: everyone is the problem. Rocket Bonk: everyone, on islands in the sky, with nothing but rocket launchers.", r, "mode", [0, 1, 2], Defs.MODES, func(): _retune.call_deferred())
	_pick("Bots", "Together, there are always at least as many bots as friends.", n, "bots", [0, 2, 4, 6, 8, 10], ["None", "2", "4", "6", "8", "10"])
	_arenas(r)
	_pick("Bot skill", "Rookies are slow to notice and slower to shoot. An Ace has already seen you.", r, "diff", range(Defs.DIFFS.size()), Defs.DIFFS); _pick("Round time", "Most kills when time runs out wins the round.", r, "minutes", [1, 2, 3, 5, 8, 10], ["1 min", "2 min", "3 min", "5 min", "8 min", "10 min"]); _pick("Rounds", "The match ends early once a winner is certain.", r, "rounds", [1, 3, 5, 7], ["1", "Best of 3", "Best of 5", "Best of 7"])
	if int(r.mode) != 2: _start_with(r)
	if int(r.mode) != 2 and not _all_hammers(r): _pick("Mallet round", "Hammers and swords, no guns.", r, "mallet", [0, 1, 2], ["One per match", "Off", "Every round"]); _pick("Mallet round weapons", "Everybody brings their own from the LOADOUT page, or all get the same.", r, "arms", [0, 1, 2], ["Everyone's own", "Hammers", "Swords"])
	_name_row(); _row("Close the game", "", "Sends everyone home.", Net.close)

func _friends_client() -> void:
	if Net.conn == null: return
	if not Net.joined:
		if _once != "" and Net.code != "": var t := _once; _once = ""; Net.use_code(t)
		if Net.code != "": _tell("Your friend has to type in your code too."); _my_code(); _row("Enter your friend's code", "", "It's on their screen, on this same page.", func() -> void: _type("YOUR FRIEND'S CODE", "It's on their screen after HOST A GAME.", true, Net.use_code))
		_row("Cancel", "", "Back to the list of games.", Net.close); return
	_tell("A match is running. You'll be in the next one." if Net.playing else "Waiting for %s to start the match." % Net.name_of(1)); _players()
	var r: Dictionary = Net.rules
	if r.has("mode"): _head("MATCH"); _tell("%s, %s, %d bots, best of %d%s" % [Defs.MODES[clampi(int(r.mode), 0, 2)], "friends together" if r.get("pals", 0) == 0 else "friends split up", int(r.get("bots", 0)), int(r.get("rounds", 1)), ". Everyone starts with %s" % String(Defs.STARTS[clampi(int(r.get("start", 0)), 0, Defs.STARTS.size() - 1)][0]).to_lower() if int(r.mode) != 2 and int(r.get("start", 0)) > 0 else ""])
	_name_row(); _row("Leave", "", "Back to the list of games.", Net.close)

# ---------------------------------------------------------------- the armory and the chassis archive

## Where a picture lies in tex/thumb_<kind>.res (dev/thumbs.gd): parts by row and column, guns, sights and grenades, then hammer and sword.
static func thumb(what: String, i: int, j := 0) -> Rect2:
	match what:
		"part": return Rect2(j * 160, i * 170, 160, 170)
		"gun": return Rect2(i % 2 * 400, 680 + i / 2 * 100, 400, 100)
		"arm": return Rect2(i * 400, 1168, 400, 100)
	return Rect2(i * 100, 1080, 100, 88)
const GUNS := Defs.INKED
const SMALLS := ["iron", "dot", "holo", "scope", "notch", "explosive", "stun"]
static func pictures(kind: String) -> Texture2D: var p := "res://tex/thumb_%s.res" % kind; return load(p) if ResourceLoader.exists(p) else null

func _traits() -> void:
	var l := Game.line; var used := Defs.slots_in(l.traits); var free: int = Defs.TRAITS.size() + int(l.slots) - used; var whole: bool = int(l.slots) >= Defs.TRAIT_SLOTS - Defs.TRAITS.size(); var cost := Defs.slot_cost(int(l.slots))
	_head("%s: %d of %d slots filled%s" % [Defs.KINDS[Game.data.kind].name, used, Defs.TRAIT_SLOTS, ", %d free" % free if free > 0 else ""])
	_tell("Right puts a slot in, left takes it out again. Moving them costs nothing." + (" Fill one up and there are two left for each of the others." if whole else (" The next new slot costs %d tokens." % cost if free < 1 else "")))
	for id: String in Defs.TRAITS:
		var t: Dictionary = Defs.TRAITS[id]; var n: int = l.traits[id]
		_row(t.name, "%s%s" % ["█ ".repeat(n), "░ ".repeat(Defs.TRAIT_MAX - n).strip_edges(false)], t.note, Callable(), func(s: int) -> void:
			var no := ""
			if s < 0: no = "" if n > Defs.TRAIT_MIN else "One stays in each of them."
			elif n >= Defs.TRAIT_MAX: no = "That one is full."
			elif free < 1 and whole: no = "All %d slots are in use. Take one out of something else first." % Defs.TRAIT_SLOTS
			elif free < 1 and l.tokens < cost: no = "No slot is free, and a new one costs %d tokens." % cost
			if no != "": Sfx.play("deny"); say(no); return
			if s > 0 and free < 1: l.tokens -= cost; l.slots += 1; Sfx.play("buy")
			else: Sfx.nav("ui", -5.0)
			l.traits[id] = n + signi(s); Game.save(); _refresh())
	_head("SOFTWARE TACTICS")
	for id: String in Defs.TACTIC_ORDER:
		var t: Dictionary = Defs.TACTICS[id]; _row(t.name, "%d bandwidth" % t.cost if l.traits.software >= t.need else "Needs Software %d" % t.need, t.note, func(): pass)

func _records() -> void:
	var k: String = Game.data.kind; _head("%s: %d kills   %d pops   %d matches won" % [Defs.KINDS[k].name, Game.stat("kills"), Game.stat("headshots"), Game.stat("wins")])
	for id: String in Defs.ACHIEVEMENTS:
		var a: Dictionary = Defs.ACHIEVEMENTS[id]; _row(Defs.ach_name(id, k), "Done" if Game.line.done.has(id) else "%d / %d" % [mini(int(Game.stat(a.stat)), a.goal), a.goal], "%s.  Pays %d tokens." % [Defs.ach_note(id, k), a.tokens], func(): pass)
