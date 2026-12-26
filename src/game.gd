extends Node
## Autoload "Game": the pilot's saved profile, settings, and input map.

const SAVE := "user://pilot.json"
var data := {
	v = 0, # which round of changes the save has been through
	callsign = "PILOT", xp = 0, tokens = 6, traits = {speed = 0, perception = 0, agility = 0, strength = 0, software = 0},
	owned = {}, done = {}, stats = {}, look = {body = "infantry", head = "", paint = "bone", glow = "cyan"}, skin = "factory",
	loadout = {main = "rifle", side = "pistol", mun = "explosive"},
	rules = {mode = 0, bots = 7, minutes = 5, rounds = 5, cap = 0, diff = 1, map = 0, mallet = 0},
	net = {pals = 0, bots = 6},
	set = {pad = 1.0, zoom = 0.85, smooth = 1, dead = 0.1, dead_move = 0.12, layout = 0, detail = 1, mouse = 1.0, invert = false, fov = 74.0, sfx = 0.8, music = 0.5, assist = true, feed = true, visor = "arena"},
}

## Input. Steam's desktop layout turns the Deck's controls into mouse and keyboard events while the game
## also reads the controller itself, so outside Steam every press would arrive twice. While the controller
## is in use there, keyboard and mouse-button bindings are removed. Launched from Steam, everything stays bound.
const EMULATED := [KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_CTRL, KEY_ALT, KEY_SHIFT, KEY_META, KEY_PAGEUP, KEY_PAGEDOWN]
var box := BlackBox.new()
func note(s: String) -> void: box.note(s)
var pad := false            # the controller is the device in use
var pad_dev := -1
var from_steam := false
var menu_open := false      # menus get repeat-paced stick and D-pad navigation
var _stick_t := 9.0         # seconds since the right stick moved
var _nav := ""
var _nav_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; add_child(box)
	from_steam = OS.get_environment("SteamGameId") != "" or OS.get_environment("SteamClientLaunch") != ""
	_load(); _modernise(); if not data.look.head in Models.HEADS: data.look.head = Models.HEAD_FOR.get(data.look.body, "sensor")
	_find_pad(); Input.joy_connection_changed.connect(func(_d, _c): _find_pad())

func _load() -> void:
	if not FileAccess.file_exists(SAVE): return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary: _merge(data, d)
	else: DirAccess.copy_absolute(SAVE, SAVE + ".broken")

## Saves from before the five archetypes and the five bot tiers.
func _modernise() -> void:
	if int(data.v) < 6: data.rules.diff = [0, 1, 2, 4][clampi(int(data.rules.diff), 0, 3)] # Nightmare is Ace now
	data.v = 6
	data.look.body = Defs.OLD_BODIES.get(data.look.body, data.look.body); if not Defs.BODIES.has(data.look.body): data.look.body = "infantry"
	for old: String in Defs.OLD_BODIES: if data.owned.has("body:" + old): data.owned.erase("body:" + old); data.owned["body:" + Defs.OLD_BODIES[old]] = true

func _merge(into: Dictionary, from: Dictionary) -> void:
	for k: String in from:
		if into.has(k) and into[k] is Dictionary and from[k] is Dictionary: _merge(into[k], from[k])
		elif into.has(k) and into[k] is int: into[k] = int(from[k])
		else: into[k] = from[k]

func save() -> void:
	if Net.on() and not Net.playing: Net.refresh()
	if "--sandbox" in OS.get_cmdline_user_args(): return
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(data, "\t")); f.close()
	DirAccess.rename_absolute(SAVE + ".new", SAVE)

func level() -> int: return 1 + int(data.xp / 1000)
func stat(k: String) -> float: return float(data.stats.get(k, 0))
func bump(k: String, n := 1.0) -> void: data.stats[k] = stat(k) + n

## Adds XP; every 250 XP pays one token. Returns tokens earned.
func add_xp(n: int) -> int:
	var before := int(data.xp / 250); data.xp += n
	var t := int(data.xp / 250) - before
	data.tokens += t
	return t

func check_achievements() -> Array:
	var out := []
	for id: String in Defs.ACHIEVEMENTS:
		var a: Dictionary = Defs.ACHIEVEMENTS[id]
		if not data.done.has(id) and stat(a.stat) >= a.goal:
			data.done[id] = true; data.tokens += a.tokens; out.append(a)
	return out

func has_item(group: String, id: String, d: Dictionary) -> bool:
	if d.has("ach"): return data.done.has(d.ach)
	return d.cost == 0 or data.owned.has(group + ":" + id)

func buy(group: String, id: String, d: Dictionary) -> bool:
	if d.has("ach") or data.tokens < d.cost: return false
	data.tokens -= d.cost; data.owned[group + ":" + id] = true; save()
	return true

func my_look() -> Dictionary:
	var p: Dictionary = Defs.PAINTS[data.look.paint]
	return {body = data.look.body, head = data.look.head, a = p.a, b = p.b, glow = Defs.GLOWS[data.look.glow]}

func _find_pad() -> void:
	var l := Input.get_connected_joypads(); pad_dev = l[0] if l.size() else -1
	for d in l: if Input.get_joy_info(d).get("product_id", "") == "4607" or "Virtual" in Input.get_joy_name(d): pad_dev = d # Steam's own virtual pad wins
	pad = pad_dev >= 0; bind()

func use_pad(on: bool) -> void:
	if pad != on: pad = on; bind()

func echoes() -> bool: return pad and not from_steam

## A key and a stick push in the same frame used to switch back and forth for ever, each one sent again by the other: the game
## froze with the music still playing. A press that was sent again never switches, and there is a pause between switches.
var _switched := -1000
func _input(e: InputEvent) -> void:
	var was := pad
	if e.has_meta("again") or Time.get_ticks_msec() - _switched < 300: pass
	elif e is InputEventJoypadButton and e.device == pad_dev: use_pad(true)
	elif e is InputEventJoypadMotion and e.device == pad_dev and absf(e.axis_value) > 0.5: use_pad(true)
	elif e is InputEventKey and e.pressed and not (echoes() and (e.physical_keycode in EMULATED or e.keycode in EMULATED)): use_pad(false)
	if pad != was: # the press that switched devices arrived before its binding existed: deliver it again
		_switched = Time.get_ticks_msec(); var again := e.duplicate() as InputEvent; again.set_meta("again", true)
		get_viewport().set_input_as_handled(); Input.parse_input_event(again); return
	if not echoes(): return
	if e is InputEventMouseMotion and _stick_t < 0.2: get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and (not menu_open or maxf(axis(JOY_AXIS_TRIGGER_LEFT), axis(JOY_AXIS_TRIGGER_RIGHT)) > 0.05): get_viewport().set_input_as_handled()

func axis(a: int) -> float: return Input.get_joy_axis(pad_dev, a) if pad_dev >= 0 else 0.0

## Stick position with a round dead zone, rescaled so movement starts from zero.
func stick(right: bool) -> Vector2:
	var v := Vector2(axis(JOY_AXIS_RIGHT_X), axis(JOY_AXIS_RIGHT_Y)) if right else Vector2(axis(JOY_AXIS_LEFT_X), axis(JOY_AXIS_LEFT_Y))
	var d: float = data.set.dead if right else data.set.dead_move; var m := v.length()
	return Vector2.ZERO if m <= d else v / m * clampf((m - d) / (0.96 - d), 0.0, 1.0)

func _process(dt: float) -> void:
	_stick_t = 0.0 if stick(true).length() > 0.0 else _stick_t + dt
	if menu_open: _navigate(dt)
	elif _nav != "": _nav = ""

## One step per push, then a steady repeat while held.
func _navigate(dt: float) -> void:
	var v := stick(false); var want := ""
	for k: Array in [[JOY_BUTTON_DPAD_UP, "ui_up"], [JOY_BUTTON_DPAD_DOWN, "ui_down"], [JOY_BUTTON_DPAD_LEFT, "ui_left"], [JOY_BUTTON_DPAD_RIGHT, "ui_right"]]:
		if pad_dev >= 0 and Input.is_joy_button_pressed(pad_dev, k[0]): want = k[1]
	var need := 0.35 if _nav != "" else 0.55 # let go further than you pushed, so it never flickers
	if want == "" and v.length() > need:
		if absf(v.y) > absf(v.x) * 1.3: want = "ui_down" if v.y > 0 else "ui_up"
		elif absf(v.x) > absf(v.y) * 1.3: want = "ui_right" if v.x > 0 else "ui_left"
		else: want = _nav
	_nav_t -= dt
	if want == _nav and (want == "" or _nav_t > 0.0): return
	_nav_t = 0.13 if want == _nav else 0.42
	_nav = want
	if want == "": return
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = want; e.pressed = down; Input.parse_input_event(e)

const BINDS := {
	"fwd": [KEY_W], "back": [KEY_S], "left": [KEY_A], "right": [KEY_D],
	"jump": [KEY_SPACE, JOY_BUTTON_A], "slide": [KEY_CTRL, KEY_C], "sprint": [KEY_SHIFT, JOY_BUTTON_LEFT_STICK], "reload": [KEY_R, JOY_BUTTON_RIGHT_SHOULDER], "interact": [KEY_F, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP], "swap": [KEY_Q, JOY_BUTTON_Y],
	"fire": ["m1", "+5"], "ads": ["m2"], "zoom": [JOY_BUTTON_RIGHT_STICK], "throw": [KEY_G, "+4"], "tactic": [KEY_E, JOY_BUTTON_X],
	"next_tactic": [KEY_X, JOY_BUTTON_DPAD_RIGHT], "prev_tactic": [KEY_Z, JOY_BUTTON_DPAD_LEFT], "melee": [KEY_V, JOY_BUTTON_B],
	"selfdestruct": [KEY_K, JOY_BUTTON_DPAD_DOWN], "board": [KEY_TAB, JOY_BUTTON_BACK], "pause": [KEY_ESCAPE, JOY_BUTTON_START],
	"tab_l": [KEY_Q, JOY_BUTTON_LEFT_SHOULDER], "tab_r": [KEY_E, JOY_BUTTON_RIGHT_SHOULDER],
	"ui_accept": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, JOY_BUTTON_A], "ui_cancel": [KEY_ESCAPE, JOY_BUTTON_B], "ui_select": [KEY_SPACE],
	"ui_up": [KEY_UP], "ui_down": [KEY_DOWN], "ui_left": [KEY_LEFT], "ui_right": [KEY_RIGHT], "ui_focus_next": [KEY_TAB], "ui_focus_prev": [], "ui_page_up": [KEY_PAGEUP], "ui_page_down": [KEY_PAGEDOWN],
}

## The layout from before the combat rework, for anyone who'd rather aim with the left trigger.
const CLASSIC := {
	"slide": [KEY_CTRL, KEY_C, JOY_BUTTON_B], "reload": [KEY_R, JOY_BUTTON_X], "interact": [KEY_F, JOY_BUTTON_DPAD_UP], "ads": ["m2", "+4"], "zoom": [],
	"throw": [KEY_G, JOY_BUTTON_RIGHT_SHOULDER], "tactic": [KEY_E, JOY_BUTTON_LEFT_SHOULDER], "melee": [KEY_V, JOY_BUTTON_RIGHT_STICK],
}

## Name of the control for an action, for whatever device and layout is in use.
func label(k: String) -> String:
	if not pad: return {"fire": "LMB", "throw": "G", "tactic": "E", "swap": "Q", "reload": "R", "next": "Z X", "sd": "hold K", "jump": "Space", "interact": "F", "melee": "V", "sprint": "Shift", "zoom": "RMB", "board": "Tab"}[k]
	return {"fire": "RT", "swap": "Y", "next": "← →", "sd": "hold ↓", "jump": "A", "sprint": "L3", "board": "View"}.get(k, {"throw": ["LT", "RB"], "tactic": ["X", "LB"], "reload": ["RB", "X"], "interact": ["LB", "↑"], "melee": ["B", "R3"], "zoom": ["R3", "LT"]}.get(k, ["", ""])[int(data.set.layout)])

func bind() -> void:
	for a: String in BINDS:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.35)
		InputMap.action_erase_events(a)
		for b: Variant in (CLASSIC.get(a, BINDS[a]) if int(data.set.layout) == 1 else BINDS[a]):
			var e: InputEvent
			if b is String and b[0] == "+":
				e = InputEventJoypadMotion.new(); e.axis = int(b[1]); e.axis_value = 1.0; e.device = maxi(pad_dev, 0)
			elif b is String: e = InputEventMouseButton.new(); e.button_index = int(b[1]); e.device = -1
			elif int(b) < 32: e = InputEventJoypadButton.new(); e.button_index = b; e.device = maxi(pad_dev, 0)
			else: e = InputEventKey.new(); e.physical_keycode = b; e.device = -1
			if echoes() and (e is InputEventKey or e is InputEventMouseButton): continue
			InputMap.action_add_event(a, e)
