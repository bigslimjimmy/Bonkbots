class_name Menu extends Control
## The garage: a pilot's terminal on the left, the robot in its launch bay on the right, and behind the open door the arena it is
## going to. The page takes the colour of that arena, and its glass is the same one the pilot looks through in a match.

signal play(rules: Dictionary)
const TABS := ["PLAY", "LOADOUT", "CHASSIS", "UPGRADES", "RECORDS", "SETTINGS", "FRIENDS"]
const LOADOUT := 1
const CHASSIS := 2
const UPGRADES := 3
const FRIENDS := 6
## What is seen of each arena: how far the photograph (tex/view_*.res) is pushed aside, the light that comes in, and the light in the bay.
const VIEWS := {"shatterbelt": [0.17, "dfe9ff", "9fb4d8"], "redline": [0.34, "ffb27a", "c88a78"], "spindle": [-0.06, "f4f6d8", "9fb8a4"], "whiteout": [0.0, "cfe6ff", "93a8c0"], "cinder": [0.0, "ff8a4a", "a86a5a"], "verdant": [0.04, "ffd09a", "c0a892"], "quarantine": [0.0, "e6f2c0", "98a888"], "overgrowth": [0.26, "e8f2ee", "9cb0a8"], "vesper": [0.0, "b48aff", "8a78c8"]}
var tab := 0
var list: VBoxContainer
var scroll: ScrollContainer
var tabs: HBoxContainer
var note: Label
var purse: Label
var keys: Label
var stage: Node3D
var rig: RobotRig
var shown := {}              # what the robot is wearing right now, tried on or bought
var held := {}               # and what it holds: {id, sight}
var _eye := [3.52, 1.10]     # how far away the camera stands, and how high it looks
var bold := Style.font("-Bold")
var P: Dictionary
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
var _note_t := 0.0
var _said := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); place = _outside(); P = Style.palette(Style.tint(place)); _stage()
	var lens := ColorRect.new(); lens.set_anchors_and_offsets_preset(PRESET_FULL_RECT); lens.mouse_filter = MOUSE_FILTER_IGNORE; var lm := ShaderMaterial.new(); lm.shader = load("res://shaders/feed.gdshader"); lens.material = lm; lens.name = "lens"; add_child(lens)
	glass = CanvasGroup.new(); glass.fit_margin = 0.0; glass.clear_margin = 0.0; var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/visor.gdshader"); glass.material = gm; add_child(glass)
	ui = Control.new(); ui.size = get_viewport_rect().size; resized.connect(func() -> void: ui.size = size); ui.mouse_filter = MOUSE_FILTER_IGNORE; ui.theme = Style.theme(P); glass.add_child(ui)
	var deco := Deco.new(); deco.menu = self; deco.set_anchors_and_offsets_preset(PRESET_FULL_RECT); deco.mouse_filter = MOUSE_FILTER_IGNORE; ui.add_child(deco)
	purse = Label.new(); purse.add_theme_font_size_override("font_size", 22); purse.add_theme_font_override("font", bold); purse.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); purse.grow_horizontal = GROW_DIRECTION_BEGIN; purse.offset_right = -46; purse.offset_top = 36; purse.add_theme_constant_override("outline_size", 6); purse.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03, 0.6)); ui.add_child(purse)
	tabs = HBoxContainer.new(); tabs.position = Vector2(36, 138); tabs.add_theme_constant_override("separation", 2); ui.add_child(tabs)
	for i in TABS.size(): var b := Button.new(); b.text = TABS[i]; b.focus_mode = FOCUS_NONE; b.toggle_mode = true; b.add_theme_font_size_override("font_size", 18); b.pressed.connect(open.bind(i)); tabs.add_child(b)
	scroll = ScrollContainer.new(); scroll.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); scroll.offset_left = 36; scroll.offset_right = 640; scroll.offset_top = 188; scroll.offset_bottom = -124
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; ui.add_child(scroll)
	list = VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 4); scroll.add_child(list)
	note = Label.new(); note.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); note.offset_left = 58; note.offset_top = -108; note.offset_right = 636; note.offset_bottom = -50; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", Style.font()); note.add_theme_font_size_override("font_size", 20); ui.add_child(note)
	keys = Label.new(); keys.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); keys.offset_left = 36; keys.offset_top = -40; keys.add_theme_font_size_override("font_size", 17); ui.add_child(keys)
	Net.changed.connect(func() -> void: _stale = true); _dye(); open(0)
var _stale := false
var keypad: Keypad
func _exit_tree() -> void: Net.listen(false)

## The arena the next match starts in, as far as anybody knows.
func _outside() -> String:
	var m := int(Game.data.rules.map); return Defs.MAPS[Defs.JOURNEY[0] if m == 0 else (clampi(m, 1, Defs.MAPS.size()) - 1 if m > 0 else Defs.MAPS.size() - 1)].id

func _dye() -> void:
	ui.theme = Style.theme(P); purse.add_theme_color_override("font_color", P.ink); note.add_theme_color_override("font_color", P.ink); keys.add_theme_color_override("font_color", P.dim)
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
		var W := size.x; var H := size.y; var P := menu.P; var L: Color = P.line; var a := Color(P.dark, 0.93); var b := Color(P.dark, 0.0)
		draw_rect(Rect2(0, 0, 610, H), a); draw_polygon(PackedVector2Array([Vector2(610, 0), Vector2(760, 0), Vector2(760, H), Vector2(610, H)]), PackedColorArray([a, b, b, a]))
		for k in 41: draw_line(Vector2(652, H * k / 40.0), Vector2(652 + (16 if k % 5 == 0 else 8), H * k / 40.0), Style.soft(L, 0.55 if k % 5 == 0 else 0.28), 1.0)
		draw_line(Vector2(652, 0), Vector2(652, H), Style.soft(L, 0.4), 1.0); var run := fposmod(t * 46.0, H + 120.0) - 60.0; draw_line(Vector2(652, maxf(run - 60.0, 0.0)), Vector2(652, clampf(run, 0.0, H)), L, 2.0)
		draw_string(Style.title(), Vector2(33, 86), "BONK BOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 84, P.ink); draw_rect(Rect2(36, 100, 604, 3), L)
		put(Vector2(36, 124), "REMOTE COMBAT SPORT // PILOT TERMINAL" + ("█" if fmod(t, 1.1) < 0.6 else ""), 18, P.dim)
		draw_line(Vector2(36, H - 116), Vector2(640, H - 116), Style.soft(L, 0.45), 1.0); draw_string(Style.font("-Bold"), Vector2(36, H - 88), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, L)
		var sh := Color(P.dark, 0.62); draw_polygon(PackedVector2Array([Vector2(W - 330, 0), Vector2(W, 0), Vector2(W, H), Vector2(W - 330, H)]), PackedColorArray([Color(sh, 0.0), sh, sh, Color(sh, 0.0)]))
		Style.corners(self, Rect2(690, 22, W - 712, H - 44), Style.soft(L, 0.75), 26.0)
		# experience towards the next level, and where the door leads
		Style.cells(self, Vector2(W - 286, 72), Vector2(240, 8), fmod(Game.line.xp, 1000.0) / 1000.0, L, 20); var i := Defs.MAPS.find_custom(func(m: Dictionary) -> bool: return m.id == menu.place); var ma: Dictionary = Defs.MAPS[i]; var how := int(Game.data.rules.map)
		put(Vector2(W - 46, H - 70), ma.name, 30, P.ink, 1.0, Style.title()); put(Vector2(W - 46, H - 44), "THE JOURNEY STARTS HERE" if how == 0 else ("SHUFFLED: IT COULD BE ANYWHERE" if how < 0 else "NEXT ARENA"), 18, L, 1.0)
		# what the robot is made of, each name level with its part
		var g := menu.rig; if g == null or g.head == null: return
		var look: Dictionary = menu.shown; var R := Models.frame(look); var c := menu._cam; var y := 116.0; var F := Style.font("-Bold"); var K: Dictionary = Defs.KINDS[R.kind]; var J: Dictionary = Game.line.loadout
		var set_ := func(s: String) -> String: return Defs.SETS[look[s]].name
		var gun := func(id: String) -> String: return Defs.gun_name(id, R.kind)
		var at_gun: Vector3 = g.gun.global_transform * Vector3(0, 0.02, -0.30); var E := []
		match menu.tab:
			CHASSIS: E = [["HEAD", set_.call("head"), g.head.global_position + Vector3(0, 0.12, 0)], ["TORSO", set_.call("torso"), g.torso.global_transform * Vector3(0, 0.34, 0)], ["ARMS", set_.call("arms"), g.arms[0][0].global_position], ["LEGS", set_.call("legs"), g.global_position + Vector3(0, R.hips - 0.30, 0)], ["HEIGHT", "%.2f M" % R.height, Vector3.INF]]
			LOADOUT: E = [["IN HAND", gun.call(menu.held.id), at_gun], ["SIGHT", Defs.SIGHTS[menu.held.sight].name, at_gun + Vector3(0, 0.09, 0)], ["MAIN", gun.call(J.main), Vector3.INF], ["SIDEARM", gun.call(J.side), Vector3.INF], ["GRENADES", "Stun" if J.mun == "stun" else "Explosive", Vector3.INF]]
			_: E = [["PILOTING", "%s %.2fM" % [K.name, R.height], g.torso.global_transform * Vector3(0, 0.34, 0)], ["MAIN", gun.call(J.main), at_gun], ["SIDEARM", gun.call(J.side), Vector3.INF]]
		for e: Array in E:
			var q := c.unproject_position(e[2]) if e[2] != Vector3.INF else Vector2(0, 0); var s := String(e[1]).to_upper(); y = maxf(y, lerpf(q.y - 18.0, y, 0.25)); var x := W - 60.0 - maxf(Style.wide(F, s, 24), 60.0); put(Vector2(W - 46, y), e[0], 17, P.dim, 1.0); put(Vector2(W - 46, y + 24), s, 24, P.ink, 1.0, F)
			if q.x > 0.0 and q.x < x - 30.0: var n := Vector2(clampf(q.x + absf(q.y - y - 16.0), q.x, x - 12.0), y + 16); draw_polyline(PackedVector2Array([Vector2(x, y + 16), n, q]), Style.soft(L, 0.8), 1.5, true); draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), L, false, 2.0)
			y += 66.0

func _stage() -> void: # a launch bay: the door is up
	stage = Node3D.new(); add_child(stage); var v: Array = VIEWS[place]; var K := Kit.new({style = "human", build = ["4a5056", "2c3136", "ffd9a0"], third = "8a5a34", seed = 4}, 9)
	var c := Camera3D.new(); c.position = Vector3(-1.04, 1.10, 3.52); c.rotation_degrees.x = 0.0; c.fov = 44; stage.add_child(c); c.current = true; _cam = c
	_sun = DirectionalLight3D.new(); _sun.rotation_degrees = Vector3(-24, 146, 0); _sun.light_energy = 2.2; _sun.shadow_enabled = true; _sun.directional_shadow_max_distance = 24.0; stage.add_child(_sun)
	_fill = DirectionalLight3D.new(); _fill.rotation_degrees = Vector3(-34, -32, 0); _fill.light_energy = 1.05; _fill.shadow_enabled = true; _fill.directional_shadow_max_distance = 24.0; stage.add_child(_fill)
	_rim = OmniLight3D.new(); _rim.position = Vector3(1.7, 2.2, -1.9); _rim.omni_range = 5.0; _rim.light_energy = 2.4; stage.add_child(_rim)
	var spot := SpotLight3D.new(); spot.position = Vector3(-0.2, 3.5, 1.5); spot.rotation_degrees = Vector3(-66, 0, 0); spot.spot_range = 6.0; spot.spot_angle = 34.0; spot.light_energy = 3.2; spot.light_color = Color("fff0dc"); stage.add_child(spot)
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
	# the floor, and the turntable let into it
	for i in 8: for j in 7: K.bx(b, I, Vector3(i * 1.30 - 4.4, -0.07, j * 1.30 - 3.9), Vector3(1.285, 0.10, 1.285), K.vary(dark, 0.10), Kit.DECK, 0.012)
	b.lathe([[-0.03, 1.30], [0.010, 1.29], [0.022, 1.25], [0.022, 1.12], [0.008, 1.10]], 72, steel, Kit.STEEL); b.lathe([[0.008, 1.10], [0.030, 1.07], [0.034, 1.02], [0.034, 0.02]], 72, dark, Kit.DECK); glow.lathe([[0.012, 1.118], [0.027, 1.112], [0.027, 1.096], [0.012, 1.090]], 72, Color.WHITE, Kit.STEEL)
	for q in 24: var a := q * TAU / 24; b.box(Vector3(cos(a) * 1.19, 0.026, sin(a) * 1.19), Vector3(0.024, 0.014, 0.024), pale, Kit.STEEL, 0.004)
	# the sill of the door, striped, with lamps along it
	K.bx(b, I, Vector3(0.6, -0.02, -4.00), Vector3(10.0, 0.16, 0.44), steel, Kit.STEEL, 0.02); for q in 34: b.box(Vector3(q * 0.30 - 4.4, 0.062, -4.0), Vector3(0.13, 0.006, 0.40), warn if q % 2 else dark, Kit.STEEL, 0.001, Vector3(0, 0.5, 0))
	for q in 9: glow.box(Vector3(q * 1.0 - 3.2, 0.07, -3.72), Vector3(0.34, 0.02, 0.03), Color.WHITE, Kit.STEEL, 0.004)
	# the frame: a jamb on either side, a beam with the shutter rolled up in it
	for s: float in [-1.0, 1.0]:
		var x := 0.95 + s * 2.55; K.bx(b, I, Vector3(x + s * 0.42, 2.1, -3.75), Vector3(0.84, 4.4, 0.72), steel, Kit.STEEL, 0.05); K.bx(b, I, Vector3(x + s * 0.10, 2.1, -3.36), Vector3(0.20, 4.3, 0.10), dark, Kit.STEEL, 0.02); K.bx(b, I, Vector3(x + s * 0.55, 2.1, -3.34), Vector3(0.42, 4.0, 0.08), K.shade(steel, 0.75), Kit.STEEL, 0.03)
		glow.box(Vector3(x + s * 0.285, 1.7, -3.31), Vector3(0.035, 2.6, 0.03), Color.WHITE, Kit.STEEL, 0.006)
		for q in 7: b.box(Vector3(x + s * 0.10, 0.25 + q * 0.17, -3.305), Vector3(0.20, 0.075, 0.012), warn, Kit.STEEL, 0.002, Vector3(0, 0, 0.6 * s))
		for q in 5: b.bolt(Vector3(x + s * 0.72, 0.4 + q * 0.75, -3.30), 0.026, pale, Kit.STEEL, I)
		b.sweep([Vector3(x + s * 0.62, 0.0, -3.24), Vector3(x + s * 0.62, 1.2, -3.22), Vector3(x + s * 0.55, 2.2, -3.22), Vector3(x + s * 0.58, 4.0, -3.24)], 0.035, dark, Kit.IRON, I, 8, 5); b.sweep([Vector3(x + s * 0.72, 0.0, -3.24), Vector3(x + s * 0.74, 1.4, -3.21), Vector3(x + s * 0.68, 2.6, -3.22), Vector3(x + s * 0.70, 4.0, -3.24)], 0.024, warn, Kit.IRON, I, 8, 5)
	K.bx(b, I, Vector3(0.95, 4.02, -3.75), Vector3(6.9, 0.60, 0.80), steel, Kit.STEEL, 0.05); for q in 3: K.bx(b, I, Vector3(0.95, 3.70 - q * 0.085, -3.86), Vector3(5.1, 0.075, 0.06), K.vary(pale, 0.08), Kit.STEEL, 0.012)
	K.bx(b, I, Vector3(0.95, 3.45, -3.86), Vector3(5.1, 0.09, 0.10), warn, Kit.STEEL, 0.015); glow.box(Vector3(0.95, 3.74, -3.33), Vector3(4.6, 0.05, 0.04), Color.WHITE, Kit.STEEL, 0.008)
	# overhead: two rails, a trolley, and the cable the robot came down on
	for x: float in [-0.55, 0.55]: K.bx(b, I, Vector3(x, 3.02, -0.4), Vector3(0.09, 0.16, 7.0), dark, Kit.STEEL, 0.01); K.bx(b, I, Vector3(x, 2.93, -0.4), Vector3(0.20, 0.03, 7.0), steel, Kit.STEEL, 0.006)
	K.bx(b, I, Vector3(0.0, 2.80, -0.9), Vector3(1.30, 0.16, 0.42), warn, Kit.STEEL, 0.03); K.bx(b, I, Vector3(0.0, 2.68, -0.9), Vector3(0.40, 0.14, 0.34), dark, Kit.STEEL, 0.03); b.sweep([Vector3(0.0, 2.62, -0.9), Vector3(0.0, 2.44, -0.9)], 0.05, steel, Kit.STEEL, I, 12, 1); for q in 3: var a := q * TAU / 3 + 0.4; var d := Vector3(cos(a), 0, sin(a)); b.sweep([Vector3(0, 2.46, -0.9), Vector3(0, 2.40, -0.9) + d * 0.13, Vector3(0, 2.26, -0.9) + d * 0.15, Vector3(0, 2.18, -0.9) + d * 0.07], [0.026, 0.024, 0.020, 0.010], pale, Kit.STEEL, I, 8, 4)
	b.sweep([Vector3(0.5, 2.86, -1.1), Vector3(0.8, 2.50, -1.6), Vector3(1.5, 2.56, -2.3), Vector3(2.6, 3.45, -3.1)], 0.028, dark, Kit.IRON, I, 8, 7); b.sweep([Vector3(0.45, 2.86, -1.0), Vector3(0.9, 2.38, -1.5), Vector3(1.7, 2.46, -2.4), Vector3(2.7, 3.45, -3.1)], 0.018, warn, Kit.IRON, I, 8, 7)
	# crates by the door
	for e: Array in [[2.35, 0.36, -2.75, 0.95, 0.72, 0.70, 0.12, steel], [2.55, 0.94, -2.80, 0.62, 0.44, 0.52, -0.15, warn], [-1.35, 0.30, -2.95, 0.80, 0.60, 0.60, 0.35, dark]]: var f := Transform3D(Basis(Vector3.UP, e[6]), Vector3(e[0], e[1], e[2])); K.bx(b, f, Vector3.ZERO, Vector3(e[3], e[4], e[5]), e[7], Kit.STEEL, 0.03); K.bx(b, f, Vector3(0, e[4] * 0.30, 0), Vector3(e[3] + 0.03, 0.05, e[5] + 0.03), dark, Kit.STEEL, 0.01); K.bx(b, f, Vector3(0, -e[4] * 0.34, 0), Vector3(e[3] + 0.03, 0.05, e[5] + 0.03), dark, Kit.STEEL, 0.01)
	put.call(b.done(), bm); put.call(K.det.done() if K.det.v.size() else null, bm); put.call(glow.done(), _lamp, false)
	rig = RobotRig.new(); rig.calm = 1.0; stage.add_child(rig); redress()

var _fade := 0.0
## Puts something on the robot; nothing at all puts it back the way it goes into a match.
func redress(look := {}, id := "", sight := "", skin := {}) -> void:
	shown = look if look.size() else Game.my_look(); var g: String = id if id != "" else Game.line.loadout.main; held = {id = g, sight = sight if sight != "" else Game.sight(g)}
	rig.build(shown); rig.hold(g, skin if skin.size() else Game.my_skin(), {make = shown.kind, sight = held.sight})
## Steps over to the other kind of robot, with everything that belongs to it.
func become(kind: String) -> void:
	if kind == Game.data.kind: return
	Game.data.kind = kind; Game.save(); Sfx.play("start"); _hit = 1.0; redress(); _refresh()

func _process(dt: float) -> void:
	if _stale and tab == FRIENDS and not is_instance_valid(keypad): _stale = false; _refresh()
	_t += dt; var v := Game.stick(true).x; _spin += v * dt * 3.0; _note_t += dt
	if note.text != _said: # a long hint is set smaller, so that it stays clear of the line of buttons below
		_said = note.text; note.add_theme_font_size_override("font_size", 20 if Style.font().get_multiline_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, 578, 20).y < 54.0 else 16)
	note.visible_characters = int(_note_t * 90.0) if _note_t * 90.0 < note.text.length() else -1
	if _want != "" and ResourceLoader.load_threaded_get_status(_want) == ResourceLoader.THREAD_LOAD_LOADED: _far.set_shader_parameter("photo2", ResourceLoader.load_threaded_get(_want)); _far.set_shader_parameter("shift2", VIEWS[place][0]); _want = ""; _fade = 0.001
	if _fade > 0.0:
		_fade = minf(1.0, _fade + dt * 2.6); _far.set_shader_parameter("turn", _fade)
		if _fade >= 1.0: _far.set_shader_parameter("photo", _far.get_shader_parameter("photo2")); _far.set_shader_parameter("shift", _far.get_shader_parameter("shift2")); _far.set_shader_parameter("turn", 0.0); _fade = 0.0
	_hit = move_toward(_hit, 0.0, dt * 2.0); (glass.material as ShaderMaterial).set_shader_parameter("hit", _hit if Game.data.set.feed else 0.0)
	var d := lerpf(_cam.position.z, _eye[0], 1.0 - exp(-dt * 5.0)); _cam.position = Vector3(-0.295 * d, lerpf(_cam.position.y, _eye[1], 1.0 - exp(-dt * 5.0)), d)
	rig.rotation.y = PI + 0.35 + sin(_t * 0.4) * 0.35 + _spin; rig.animate(dt, Vector3.ZERO, true, sin(_t * 0.7) * 0.05, false, 0.0)

func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(keypad): return
	if e.is_action_pressed("tab_l"): open(posmod(tab - 1, TABS.size())); accept_event()
	elif e.is_action_pressed("tab_r"): open(posmod(tab + 1, TABS.size())); accept_event()
	elif e.is_action_pressed("ui_cancel") and tab != 0: open(0); accept_event()
	elif e.is_action_pressed("kind"): become("anthro" if Game.data.kind == "xeno" else "xeno"); accept_event()
	elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"): # nothing selected yet
		if get_viewport().gui_get_focus_owner() == null: open(tab)

func open(i: int, keep := -1) -> void:
	if i != tab or keep < 0: Sfx.play("ui"); _hit = maxf(_hit, 0.30)
	tab = i; Net.listen(i == FRIENDS); purse.text = "%s  LVL %02d  %d TOKENS" % [String(Defs.KINDS[Game.data.kind].name).to_upper(), Game.level(), Game.line.tokens]; _eye = [2.7, 1.16] if i == LOADOUT else [3.52, 1.10]
	for k in tabs.get_child_count(): tabs.get_child(k).set_pressed_no_signal(k == i)
	for c in list.get_children(): list.remove_child(c); c.queue_free()
	note.text = ""
	[_play, _loadout, _chassis, _traits, _records, _settings, _friends][i].call()
	if keep < 0: scroll.set_deferred("scroll_vertical", 0)
	keys.text = "[A] SELECT  [B] BACK  [LB/RB] PAGE  [Y] ANTHRO/XENO  [R] TURN" if Game.pad else "[ENTER] SELECT  [ESC] BACK  [Q/E] PAGE  [X] ANTHRO/XENO"
	var all := buttons(); if all.size(): _focus.call_deferred(all[clampi(keep, 0, all.size() - 1)])

## Everything on the page that can be selected, from the top.
func buttons() -> Array: return list.find_children("*", "Button", true, false)

func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree(): c.grab_focus()

func _refresh() -> void:
	open(tab, maxi(0, buttons().find(get_viewport().gui_get_focus_owner())))

func _head(t: String) -> void:
	var l := Label.new(); l.text = "── %s " % t.to_upper(); l.text += "─".repeat(maxi(0, 58 - l.text.length())); l.clip_text = true; l.add_theme_font_override("font", bold); l.add_theme_font_size_override("font_size", 19); l.add_theme_color_override("font_color", P.line); list.add_child(l)

func _row(left: String, right: String, hint: String, on_press: Callable, on_step := Callable()) -> Button:
	var b := Button.new(); b.text = left; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 46; b.clip_text = true
	var v := Label.new(); v.text = ("‹  %s  ›" % right) if on_step.is_valid() else right; v.name = "v"; v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_right = -22; v.add_theme_color_override("font_color", P.line); v.add_theme_font_override("font", bold); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(v)
	b.focus_entered.connect(func(): note.text = hint; _note_t = 0.0; v.add_theme_color_override("font_color", P.dark); Sfx.play("ui", null, -8.0)); b.focus_exited.connect(func(): v.add_theme_color_override("font_color", P.line)); b.gui_input.connect(func(e: InputEvent): # only a real mouse movement moves the selection, not rows scrolling under a still cursor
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
	var go := _row("START MATCH", "", "You're the pilot. The robot is replaceable.", func(): Sfx.play("start"); play.emit(r.duplicate())); _big_row(go, 32)
	_pick("Mode", "Red v Blue: two teams. Free For All: everyone is the problem.", r, "mode", [0, 1], ["Red v Blue", "Free For All"])
	var maps := range(1, Defs.MAPS.size() + 1); maps.sort_custom(func(x, y): return posmod(Defs.JOURNEY.find(x - 1), 99) < posmod(Defs.JOURNEY.find(y - 1), 99))
	_pick("Arena", "Journey runs from the green sanctuary to the burning ruins. Shuffle picks at random.", r, "map", [0, -1] + maps, ["Journey", "Shuffle"] + maps.map(func(i): return Defs.MAPS[i - 1].name.capitalize()), func(): _retune.call_deferred())
	_pick("Bots", "Bots fill both teams evenly with you.", r, "bots", [1, 3, 5, 7, 9, 11], ["1", "3", "5", "7", "9", "11"])
	_pick("Bot skill", "Rookies are slow to notice and slower to shoot. An Ace has already seen you.", r, "diff", range(Defs.DIFFS.size()), Defs.DIFFS)
	_pick("Round time", "Most kills when time runs out wins the round.", r, "minutes", [1, 2, 3, 5, 8, 10], ["1 min", "2 min", "3 min", "5 min", "8 min", "10 min"])
	_pick("Rounds", "The match ends early once a winner is certain.", r, "rounds", [1, 3, 5, 7], ["1", "Best of 3", "Best of 5", "Best of 7"])
	_pick("Kill cap", "End a round early when someone reaches this many kills.", r, "cap", [0, 10, 20, 30, 50], ["None", "10", "20", "30", "50"])
	_pick("Mallet round", "Large rubber mallets, no guns. One round per match (matches of 3 or more), never, or always.", r, "mallet", [0, 1, 2], ["One per match", "Off", "Every round"])
	_row("Quit", "", "Back to Steam.", func(): Game.save(); get_tree().quit())

# ---------------------------------------------------------------- friends

func _tell(t: String, col := Color.TRANSPARENT) -> void:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 580; l.add_theme_font_override("font", Style.font()); l.add_theme_font_size_override("font_size", 20); l.add_theme_color_override("font_color", col if col.a > 0.0 else P.dim); list.add_child(l)
func _big_row(b: Button, k := 30) -> void: b.custom_minimum_size.y = 62; b.add_theme_font_size_override("font_size", k); b.add_theme_font_override("font", Style.title())

func _type(title: String, hint: String, code: bool, done: Callable, start := "") -> void:
	keypad = Keypad.new(); keypad.place = place; keypad.title = title; keypad.hint = hint; keypad.code = code; keypad.on_done = done; keypad.text = start
	if not code: keypad.letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	scroll.visible = false; keypad.tree_exited.connect(func() -> void: if is_inside_tree(): scroll.visible = true; open.call_deferred(FRIENDS, 0)); ui.add_child(keypad)

func _my_code() -> void:
	if Net.code == "": _tell("No code: this Deck can't reach the internet. Friends on the same Wi-Fi can still join.", P.hot); return
	var b := _row("YOUR CODE", Net.pretty(Net.code), "Send this to your friend, then type in theirs. Press A to copy it. It holds your internet address, so only share it with people you trust.", func() -> void: DisplayServer.clipboard_set(Net.pretty(Net.code)); note.text = "Copied."; Sfx.play("pickup"))
	b.custom_minimum_size.y = 62; (b.get_node("v") as Label).add_theme_font_size_override("font_size", 30)
	if Net.strict: _tell("This internet connection gives every visitor a different door, which often blocks direct links. If it fails, try a phone hotspot or the same Wi-Fi.", P.hot)

func _friends() -> void:
	if Net.status != "": _tell(Net.status, P.pop)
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
	for p: Dictionary in Net.people: _row(p.name, "You" if p.id == Net.me else ("Host" if p.id == 1 else ("%d ms away" % Net.ping(p.id) if Net.hosting() else "")), "%s with the %s" % [Defs.KINDS[p.look.kind].name, Defs.gun_name(p.loadout.main, p.look.kind)], func() -> void: pass)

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

# ---------------------------------------------------------------- the armory and the chassis archive

## Where a picture lies in tex/thumb_<kind>.res (dev/thumbs.gd): parts by row and column, guns, then sights and grenades.
static func thumb(what: String, i: int, j := 0) -> Rect2:
	match what:
		"part": return Rect2(j * 256, i * 160, 256, 160)
		"gun": return Rect2(i % 2 * 512, 640 + i / 2 * 128, 512, 128)
	return Rect2(i * 160, 1152, 160, 128)
const GUNS := ["rifle", "shotgun", "sniper", "lmg", "smg", "pistol", "magnum", "machpistol"]
const SMALLS := ["iron", "dot", "holo", "scope", "explosive", "stun"]
static func pictures(kind: String) -> Texture2D: var p := "res://tex/thumb_%s.res" % kind; return load(p) if ResourceLoader.exists(p) else null

## One square of a table: a picture of the thing, its name, and how matters stand with it.
class Cell extends Button:
	var menu: Menu; var pic: Texture2D; var at := Rect2(); var cap := ""; var sub := ""; var tag := ""; var on := false; var own := true; var coats := []
	func put(p: Vector2, s: String, k: int, col: Color, al := 0.0, room := 999.0, f: Font = null) -> void:
		f = f if f else Style.font("-Semibold"); while k > 11 and Style.wide(f, s, k) > room: k -= 1
		draw_string(f, p - Vector2(Style.wide(f, s, k) * al, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, col)
	func _draw() -> void:
		var P := menu.P; var L: Color = P.line; var f := has_focus(); var r := Rect2(Vector2.ZERO, size); var foot := 20.0
		draw_rect(r, Color(P.dark.lerp(L, 0.20 if f else (0.10 if on else 0.03)), 0.92)); for q in int(size.y / 4.0): draw_rect(Rect2(0, q * 4.0, size.x, 1.0), Color(0, 0, 0, 0.13)) # the lines of the screen
		var room := Rect2(5, 5, size.x - 10, size.y - foot - 6); if sub != "": put(Vector2(8, 16), sub, 14, P.dim); room = room.grow_individual(0, -8, 0, 0)
		if pic: var k := minf(room.size.x / at.size.x, room.size.y / at.size.y) * (1.06 if f else 1.0); draw_texture_rect_region(pic, Rect2(room.get_center() - at.size * k * 0.5, at.size * k), at, Color.WHITE if own else Color(0.50, 0.56, 0.62, 0.85))
		if coats.size():
			var w := room.size.x / 2.0; draw_rect(Rect2(room.position, Vector2(w * 1.35, room.size.y)), Color(coats[0])); draw_rect(Rect2(room.position + Vector2(w * 1.35, 0), Vector2(w * 0.65, room.size.y)), Color(coats[1])); if coats.size() > 2: draw_rect(Rect2(room.end - Vector2(12, room.size.y), Vector2(12, room.size.y)), Color(coats[2]))
			if not own: draw_rect(room, Color(P.dark, 0.55))
		if on: draw_rect(Rect2(0, size.y - foot, size.x, foot), L)
		var ink: Color = P.dark if on else P.ink; var t := Style.wide(Style.font("-Semibold"), tag, 14) + 8.0 if tag != "" else 0.0
		put(Vector2(7, size.y - 5), cap, 16, ink, 0.0, size.x - 14 - t, Style.font("-Bold")); if tag != "": put(Vector2(size.x - 7, size.y - 6), tag, 14, P.dark if on else P.pop, 1.0)
		if f: draw_rect(r.grow(-1.5), P.ink, false, 3.0)
		else: draw_rect(r.grow(-0.5), Style.soft(L, 0.9 if on else 0.28), false, 1.0)

func _table(h: float) -> HBoxContainer: var t := HBoxContainer.new(); t.custom_minimum_size.y = h; t.add_theme_constant_override("separation", 4); list.add_child(t); return t
func _cell(row: HBoxContainer, wide: float, cap: String, hint: String, press: Callable, look := Callable()) -> Cell:
	var c := Cell.new(); c.menu = self; c.cap = cap.to_upper(); c.size_flags_horizontal = SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = wide; for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: c.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	c.focus_entered.connect(func() -> void: note.text = hint; _note_t = 0.0; Sfx.play("ui", null, -8.0); if look.is_valid(): look.call())
	c.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseMotion and e.relative.length() > 0.5 and not c.has_focus(): c.grab_focus())
	c.pressed.connect(press); row.add_child(c); return c
## How an item stands: what the cell says about it.
func _stand(c: Cell, group: String, id: String, d: Dictionary, on: bool) -> void: c.own = Game.has_item(group, id, d); c.on = on; c.tag = "" if c.own else ("LOCKED" if d.has("ach") else "%d TKN" % d.cost)
## Pays for something if that's still to be done. False: it stays in the shop.
func _own(group: String, id: String, d: Dictionary) -> bool:
	if Game.has_item(group, id, d): return true
	if Game.buy(group, id, d): Sfx.play("buy"); return true
	Sfx.play("deny"); note.text = "Unlock: %s." % Defs.ach_note(d.ach, Game.data.kind) if d.has("ach") else "Not enough tokens: this costs %d and this %s has %d." % [d.cost, Defs.KINDS[Game.data.kind].name, Game.line.tokens]; return false

## The two kinds side by side. Each has a career of its own.
func _kinds() -> void:
	var t := _table(44)
	for k: String in Defs.KINDS: var l: Dictionary = Game.data.lines[k]; var c := _cell(t, 1.0, Defs.KINDS[k].name, "%s. Its levels, tokens and parts are its own." % Defs.KINDS[k].note, become.bind(k), func() -> void: _eye = [3.52, 1.10]; redress()); c.on = k == Game.data.kind; c.sub = "LVL %02d  %d TOKENS" % [1 + int(l.xp / 1000), l.tokens]

func _loadout() -> void:
	var kind: String = Game.data.kind; var l: Dictionary = Game.line.loadout; var T := pictures(kind); _kinds(); _head(Defs.KINDS[kind].arms)
	for id: String in GUNS:
		var w: Dictionary = Defs.WEAPONS[id]; var slot := "side" if id in Defs.SIDES else "main"; var S := Defs.sights(id); var t := _table(84); var fitted := Game.sight(id)
		var c := _cell(t, 3.3 if S.size() < 4 else 2.55, Defs.gun_name(id, kind), "%s.  %d damage%s, %d a minute, %d in the magazine." % [w.note, w.dmg, " x %d" % w.pellets if w.pellets > 1 else "", w.rpm, w.mag], func() -> void: l[slot] = id; Game.save(); Sfx.play("pickup"); _refresh(), func() -> void: _eye = [2.5, 1.18]; redress({}, id))
		c.sub = String(Defs.GUN_CLASS[id]).to_upper(); c.on = l[slot] == id; c.tag = ("MAIN" if slot == "main" else "SIDEARM") if c.on else ""; c.pic = T; c.at = thumb("gun", GUNS.find(id))
		for s: String in ["iron", "dot", "holo", "scope"]:
			if not s in S: continue
			var d: Dictionary = Defs.SIGHTS[s]; var q := _cell(t, 1.0, d.name, "%s. For the %s." % [d.note, Defs.gun_name(id, kind)], func() -> void:
				if _own("sight", "%s:%s" % [id, s], d): l.sights[id] = s; Game.save(); _refresh(), func() -> void: _eye = [1.75, 1.32]; redress({}, id, s))
			_stand(q, "sight", "%s:%s" % [id, s], d, fitted == s); q.pic = T; q.at = thumb("small", SMALLS.find(s))
	_head("Grenades"); var g := _table(84)
	for id: String in ["stun", "explosive"]: var c := _cell(g, 1.0, Defs.MUNITIONS[id], ("Blows up." if id == "explosive" else "Jams nearby pilots' links for a couple of seconds.") + " You start with 2 and can carry 4.", func() -> void: l.mun = id; Game.save(); Sfx.play("pickup"); _refresh()); c.on = l.mun == id; c.pic = T; c.at = thumb("small", SMALLS.find(id))
	_swatches("Weapon finish", "skin", Defs.SKINS[kind], Game.line, "skin", 4)

func _chassis() -> void:
	var kind: String = Game.data.kind; var o: Dictionary = Game.line.look; var T := pictures(kind); _kinds()
	const EYE := {"head": [1.45, 1.66], "torso": [2.0, 1.30], "arms": [2.2, 1.22], "legs": [2.3, 0.58]}
	for s: String in Defs.SLOTS:
		_head("%s variations" % s.trim_suffix("s")); var t := _table(88)
		for q: String in Defs.SETS:
			var d: Dictionary = Defs.SETS[q]; var c := _cell(t, 1.0, d.name, Defs.PART_NOTES[kind][s][q] + ".", func() -> void:
				if _own(s, q, d): o[s] = q; Game.save(); redress(); _refresh(), func() -> void: var look := o.duplicate(); look[s] = q; _eye = EYE[s]; _try(look))
			_stand(c, s, q, d, o[s] == q); c.pic = T; c.at = thumb("part", Defs.SLOTS.keys().find(s), Defs.SETS.keys().find(q))
	_swatches("Paint", "paint", Defs.PAINTS[kind], o, "paint", 5)
	_head("Lights"); _pick("Glow color", "In Red v Blue your lights show your team color.", o, "glow", Defs.GLOWS.keys(), Defs.GLOWS.keys().map(func(k): return k.capitalize()), redress)

## Shows the robot in parts and paint that needn't have been paid for.
func _try(o: Dictionary) -> void:
	var c := Defs.coat(Game.data.kind, o.paint, o); _hit = maxf(_hit, 0.18); redress({kind = Game.data.kind, head = o.head, torso = o.torso, arms = o.arms, legs = o.legs, a = c[0], b = c[1], glow = Defs.GLOWS[o.glow]})

func _swatches(title: String, group: String, items: Dictionary, o: Dictionary, k: String, per: int) -> void:
	_head(title); var t: HBoxContainer; var n := 0
	for id: String in items:
		var d: Dictionary = items[id]; if n % per == 0: t = _table(56)
		n += 1; var hint: String = "Unlock: %s." % Defs.ach_note(d.ach, Game.data.kind) if d.has("ach") else d.get("note", "On every plate you own" if group == "paint" else "On both guns") + "."
		var c := _cell(t, 1.0, d.name, hint, func() -> void:
			if _own(group, id, d): o[k] = id; Game.save(); redress(); _refresh(), func() -> void:
			if group == "skin": _eye = [2.2, 1.20]; _hit = maxf(_hit, 0.18); redress({}, "", "", d)
			else: var look := o.duplicate(); look[k] = id; _eye = [3.2, 1.10]; _try(look))
		_stand(c, group, id, d, o[k] == id); var w: Array = Defs.COATS[Game.data.kind][Game.line.look.torso]; c.coats = [d.a if d.a != "" else w[0], d.b if d.b != "" else w[1]] + ([d.g] if d.has("g") else [])
	while n % per: t.add_child(Control.new()); t.get_child(-1).size_flags_horizontal = SIZE_EXPAND_FILL; n += 1

func _traits() -> void:
	var l := Game.line; _head("%s: every 250 XP earns a token" % Defs.KINDS[Game.data.kind].name)
	for id: String in Defs.TRAITS:
		var t: Dictionary = Defs.TRAITS[id]; var n: int = l.traits[id]; var cost := Defs.trait_cost(n)
		_row(t.name, "%s%s   %s" % ["█ ".repeat(n), "░ ".repeat(Defs.TRAIT_MAX - n), "%d tokens" % cost if n < Defs.TRAIT_MAX else "Max"], t.note, func():
			if n >= Defs.TRAIT_MAX or l.tokens < cost: Sfx.play("deny"); note.text = "Fully upgraded." if n >= Defs.TRAIT_MAX else "Not enough tokens: this costs %d." % cost; return
			l.tokens -= cost; l.traits[id] += 1; Game.save(); Sfx.play("buy"); _refresh())
	_head("SOFTWARE TACTICS")
	for id: String in Defs.TACTIC_ORDER:
		var t: Dictionary = Defs.TACTICS[id]; _row(t.name, "%d bandwidth" % t.cost if l.traits.software >= t.need else "Needs Software %d" % t.need, t.note, func(): pass)

func _records() -> void:
	var k: String = Game.data.kind; _head("%s: %d kills   %d pops   %d matches won" % [Defs.KINDS[k].name, Game.stat("kills"), Game.stat("headshots"), Game.stat("wins")])
	for id: String in Defs.ACHIEVEMENTS:
		var a: Dictionary = Defs.ACHIEVEMENTS[id]; _row(Defs.ach_name(id, k), "Done" if Game.line.done.has(id) else "%d / %d" % [mini(int(Game.stat(a.stat)), a.goal), a.goal], "%s.  Pays %d tokens." % [Defs.ach_note(id, k), a.tokens], func(): pass)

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
	_pick("Visor color", "What your HUD and this terminal glow in: teal for an Anthrobot, violet for a Xenobot, or something else.", s, "visor", ["robot", "arena"] + Defs.GLOWS.keys(), ["Follows the robot", "Follows the arena"] + Defs.GLOWS.keys().map(func(k): return k.capitalize()), func(): _retune.call_deferred())
	_pick("Video link effects", "The picture tears, splits and flickers as your robot takes damage. Off keeps everything steady.", s, "feed", [0, 1], ["Off", "On"], func(): s.feed = bool(s.feed))
	_pick("Effects volume", "", s, "sfx", vol, pct.call(vol), Sfx.volumes); _pick("Music volume", "", s, "music", vol, pct.call(vol), Sfx.volumes)
