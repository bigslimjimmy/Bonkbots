extends Node
## Autoload "Game": the pilot's saved profile, settings, and input map.

const SAVE := "user://pilot.json"
var data := {
	v = 0, # which round of changes the save has been through
	callsign = "PILOT", kind = "anthro", lines = {anthro = fresh("anthro"), xeno = fresh("xeno")}, # one career for each kind of robot. They share nothing
	rules = {mode = 0, bots = 7, minutes = 5, rounds = 5, cap = 0, diff = 1, map = 0, mallet = 0, arms = 0, start = 0},
	net = {pals = 0, bots = 6, even = 0},
	set = {pad = 1.0, zoom = 0.85, smooth = 1, dead = 0.1, dead_move = 0.12, layout = 0, detail = 1, full = 0, mouse = 1.0, invert = false, fov = 74.0, sfx = 0.8, music = 0.5, assist = true, feed = true, crt = true, visor = "robot", hud = "rig", skip = [], melee_view = 0, gun_view = 0, melee_lock = 0},
}

static func fresh(kind: String) -> Dictionary:
	return {xp = 0, tokens = 6, slots = -1, traits = Defs.levels(Defs.TRAIT_MIN), owned = {}, done = {}, stats = {}, skin = "factory",
		look = {head = "base", torso = "base", arms = "base", legs = "base", paint = "works", glow = "lime" if kind == "anthro" else "violet"},
		loadout = {main = "rifle", side = "pistol", mun = "explosive", arm = "hammer", blade = "works", sights = {}, made = {}}} # made: whose version of a weapon it carries, if not its own kind's
## The career of the robot in use.
var line: Dictionary:
	get: return data.lines[data.kind]
## The career of either: an empty kind is the one in use.
func of(kind := "") -> Dictionary: return data.lines[kind if kind != "" else data.kind]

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
	_load(); _modernise()
	_find_pad(); Input.joy_connection_changed.connect(func(_d, _c): _find_pad())

func _load() -> void:
	if not FileAccess.file_exists(SAVE): return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if d is Dictionary: _merge(data, d)
	else: DirAccess.copy_absolute(SAVE, SAVE + ".broken")

## Saves from before the five bot tiers, and from before there were two kinds of robot. Everything earned until then goes to the
## Anthrobot: the old bodies and heads become the parts that grew out of them, and nothing has to be bought twice.
const WAS_BODY := {"bulwark": "base", "vector": "scout", "relic": "proto", "wraith": "stealth", "infantry": "base", "scout": "scout", "loader": "heavy", "synth": "stealth", "enforcer": "proto", "xeno": "base"}
const WAS_HEAD := {"recon": "scout", "sensor": "scout", "mask": "stealth", "mirror": "stealth", "cyclops": "heavy", "tinker": "proto", "garden": "proto"}
func _modernise() -> void:
	if int(data.v) < 6: data.rules.diff = [0, 1, 2, 4][clampi(int(data.rules.diff), 0, 3)] # Nightmare is Ace now
	if int(data.v) < 7 and data.set.get("visor", "") == "arena": data.set.visor = "robot" # that was the way it came; now the light goes with the robot
	if int(data.v) < 8: data.rules.arms = 2 if int(data.rules.get("arms", 0)) == 1 else 0 # nought used to mean hammers for everybody, now it is up to each
	if int(data.v) < 9 and str(data.lines.xeno.look.get("glow", "")) == "cyan": data.lines.xeno.look.glow = "violet" # the light it is grown with now; anything picked by hand stays
	if data.has("look") and data.look is Dictionary:
		if FileAccess.file_exists(SAVE) and not "--sandbox" in OS.get_cmdline_user_args() and not FileAccess.file_exists(SAVE + ".v6"): DirAccess.copy_absolute(SAVE, SAVE + ".v6") # the save as it was
		var a: Dictionary = data.lines.anthro; var l: Dictionary = data.look
		for k: String in ["xp", "tokens"]: if data.has(k): a[k] = int(data[k])
		for k: String in ["traits", "owned", "done", "stats"]: if data.get(k) is Dictionary: a[k].merge(data[k], true)
		if data.get("skin") is String: a.skin = data.skin
		if data.get("loadout") is Dictionary: a.loadout.merge(data.loadout, true)
		for s: String in Defs.SLOTS: for q: String in ["scout", "proto"] + (["stealth"] if s == "head" or a.done.has("ace") else []): a.owned["%s:%s" % [s, q]] = true # these were free or won
		for g: String in ["rifle:dot", "lmg:holo", "smg:holo"]: a.owned["sight:" + g] = true; a.loadout.sights[g.get_slice(":", 0)] = g.get_slice(":", 1) # and these were bolted on
		if a.owned.has("body:loader") or l.get("body", "") == "loader": for s: String in Defs.SLOTS: a.owned[s + ":heavy"] = true # the loader is still itself
		for k: String in a.owned.keys(): if k.begins_with("body:"): a.owned.erase(k)
		var was: String = WAS_BODY.get(l.get("body", ""), "base"); if was == "stealth" and not a.done.has("ace"): was = "base"
		for s: String in ["torso", "arms", "legs"]: a.look[s] = was
		a.look.head = WAS_HEAD.get(l.get("head", ""), "base"); if a.look.head == "heavy": a.owned["head:heavy"] = true
		a.look.paint = l.get("paint", "works"); a.look.glow = l.get("glow", "lime"); if l.get("body", "") == "xeno": data.kind = "xeno"
		for k: String in ["xp", "tokens", "traits", "owned", "done", "stats", "skin", "loadout", "look"]: data.erase(k)
	if not data.set.skip is Array: data.set.skip = []
	data.v = 10; if not Defs.KINDS.has(data.kind): data.kind = "anthro"
	for kind: String in Defs.KINDS: # and nothing that isn't in the shop any more
		var q: Dictionary = data.lines[kind]; var ok := func(d: Dictionary, k: String, from: Dictionary, other: String) -> void: if not (d.get(k) is String and from.has(d[k])): d[k] = other
		if int(q.slots) < 0: # levels used to be bought one by one, up to 25 of them. Now they are slots: what was paid beyond the price of those comes back
			var paid := 0; var had := 0; for t: String in Defs.TRAITS: var n := clampi(int(q.traits.get(t, 0)), Defs.TRAIT_MIN, Defs.TRAIT_MAX) - 1; had += n; paid += n * 3 + n * n
			q.slots = mini(had, Defs.TRAIT_SLOTS - Defs.TRAITS.size()); for i in int(q.slots): paid -= Defs.slot_cost(i)
			q.tokens = int(q.tokens) + maxi(0, paid)
		q.traits = Defs.fitted(q.traits); q.slots = clampi(maxi(int(q.slots), Defs.slots_in(q.traits) - Defs.TRAITS.size()), 0, Defs.TRAIT_SLOTS - Defs.TRAITS.size())
		for s: String in Defs.SLOTS: ok.call(q.look, s, Defs.SETS, "base")
		ok.call(q.look, "paint", Defs.PAINTS[kind], "works"); ok.call(q.look, "glow", Defs.GLOWS, "lime"); ok.call(q, "skin", Defs.SKINS[kind], "factory"); ok.call(q.loadout, "mun", Defs.MUNITIONS, "explosive")
		if q.owned.has("sight:sniper:dot"): q.owned.erase("sight:sniper:dot"); q.tokens = int(q.tokens) + int(Defs.SIGHTS.dot.cost) # the sniper no longer takes one: money back
		for g: Variant in q.loadout.sights.keys(): if not q.loadout.sights[g] in Defs.sights(str(g)): q.loadout.sights.erase(g)
		if not q.loadout.main in Defs.MAINS: q.loadout.main = "rifle"
		if not q.loadout.side in Defs.SIDES: q.loadout.side = "pistol"
		if not q.loadout.arm in Defs.ARMS: q.loadout.arm = "hammer"
		if not q.loadout.blade is String or not Defs.BLADES.has(q.loadout.blade) or not has_item("blade", q.loadout.blade, Defs.BLADES[q.loadout.blade], kind): q.loadout.blade = "works"
		for g: Variant in q.loadout.made.keys(): if not may(str(g), str(q.loadout.made[g]), kind): q.loadout.made.erase(g)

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

func level() -> int: return 1 + int(line.xp / 1000)
func stat(k: String) -> float: return float(line.stats.get(k, 0))
func bump(k: String, n := 1.0) -> void: line.stats[k] = stat(k) + n

## XP is only for show: tokens come from kills (Match._reward) and achievements.
func add_xp(n: int) -> void: line.xp += n

func check_achievements() -> Array:
	var out := []
	for id: String in Defs.ACHIEVEMENTS:
		var a: Dictionary = Defs.ACHIEVEMENTS[id]
		if not line.done.has(id) and stat(a.stat) >= a.goal:
			line.done[id] = true; line.tokens += a.tokens; out.append({name = Defs.ach_name(id, data.kind), tokens = a.tokens})
	return out

func has_item(group: String, id: String, d: Dictionary, kind := "") -> bool:
	if d.has("ach"): return of(kind).done.has(d.ach)
	return d.cost == 0 or of(kind).owned.has(group + ":" + id)

## What the other kind makes. One learns to use it by scrapping them with one's own version: every gun and every melee weapon by itself.
static func other(kind: String) -> String: return "xeno" if kind == "anthro" else "anthro"
func learnt(id: String, kind := "") -> int: return mini(Defs.LEARN, int(of(kind).stats.get("vs_" + id, 0)))
func may(id: String, make: String, kind := "") -> bool: var k: String = kind if kind != "" else data.kind; return make == k or (make == other(k) and Defs.XENO_GUNS.has(id) and learnt(id, k) >= Defs.LEARN)
## Whose version of a weapon it carries.
func made(id: String, kind := "") -> String: var k: String = kind if kind != "" else data.kind; var m := str(of(k).loadout.made.get(id, k)); return m if may(id, m, k) else k

func buy(group: String, id: String, d: Dictionary, kind := "") -> bool:
	var l := of(kind); if d.has("ach") or l.tokens < d.cost: return false
	l.tokens -= d.cost; l.owned[group + ":" + id] = true; save()
	return true

func my_look(kind := "") -> Dictionary:
	if kind == "": kind = data.kind
	var l: Dictionary = of(kind).look; var c := Defs.coat(kind, l.paint, l)
	return {kind = kind, head = l.head, torso = l.torso, arms = l.arms, legs = l.legs, a = c[0], b = c[1], glow = Defs.GLOWS[l.glow]}
func my_skin(kind := "") -> Dictionary: return Defs.SKINS[kind if kind != "" else data.kind][of(kind).skin]
## What a match needs to know of the loadout: the two guns with their sights, and the grenades.
## A round with hammers has its own: which of them, whose, and what the sword glows in.
func my_loadout() -> Dictionary:
	var l: Dictionary = line.loadout; return {main = l.main, side = l.side, mun = l.mun, sight_main = sight(l.main), sight_side = sight(l.side), make_main = made(l.main), make_side = made(l.side), arm = l.arm, make_hammer = made("hammer"), make_sword = made("sword"), blade = l.blade}
func sight(id: String, kind := "") -> String: return Defs.sight(id, of(kind).loadout.sights.get(id))

func _find_pad() -> void:
	var l := Input.get_connected_joypads(); pad_dev = l[0] if l.size() else -1
	for d in l: if Input.get_joy_info(d).get("product_id", "") == "4607" or "Virtual" in Input.get_joy_name(d): pad_dev = d # Steam's own virtual pad wins
	pad = pad_dev >= 0; bind()

func use_pad(on: bool) -> void:
	if pad == on: return
	pad = on; if not from_steam: bind() # started from Steam everything is bound all the time

func echoes() -> bool: return pad and not from_steam

## A key and a stick push in the same frame used to switch back and forth for ever, each one sent again by the other: the game
## froze with the music still playing. A press that was sent again never switches, and there is a pause between switches.
var _switched := -1000
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11: get_window().mode = Window.MODE_WINDOWED if get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN; get_viewport().set_input_as_handled(); return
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

## Is the guard up? Asked of the devices themselves. As an ordinary action it had several buttons at once, bound anew whenever the controller and
## the keyboard took turns: a button that came up in between left it pressed. And a trigger counts as let go as soon as it comes back a good
## part of the way, not only once it is nearly out, or the guard stays up behind the finger.
var _pull := false
var _turned := 0.0           # how deep it was pulled, or how far it came back out, whichever counts now
func guarding() -> bool:
	var v := axis(JOY_AXIS_TRIGGER_LEFT)
	if _pull:
		_turned = maxf(_turned, v); if v < 0.18 or v < _turned * 0.72: _pull = false; _turned = v
	else: _turned = minf(_turned, v); if v > 0.25 and v > _turned + 0.12: _pull = true; _turned = v
	return _pull or (not echoes() and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))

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
	_nav_t -= minf(dt, 0.05) # a page that takes a moment to change must not count as holding the button down
	if want == _nav and (want == "" or _nav_t > 0.0): return
	_nav_t = 0.13 if want == _nav else 0.42
	_nav = want
	if want == "": return
	for down: bool in [true, false]:
		var e := InputEventAction.new(); e.action = want; e.pressed = down; Input.parse_input_event(e)

const BINDS := {
	"fwd": [KEY_W], "back": [KEY_S], "left": [KEY_A], "right": [KEY_D],
	"jump": [KEY_SPACE, JOY_BUTTON_A], "slide": [KEY_CTRL, KEY_C], "low": [JOY_BUTTON_LEFT_STICK], "walk": [KEY_CAPSLOCK], "reload": [KEY_R, JOY_BUTTON_RIGHT_SHOULDER], "interact": [KEY_F], "swap": [KEY_Q, JOY_BUTTON_Y],
	"fire": ["m1", "+5"], "ads": ["m2"], "zoom": [JOY_BUTTON_RIGHT_STICK], "throw": [KEY_G, "+4"], "tactic": [KEY_X, JOY_BUTTON_X],
	"dash": [KEY_SHIFT, KEY_E, "m8", "m9", JOY_BUTTON_LEFT_SHOULDER], "kit": [KEY_H, JOY_BUTTON_DPAD_UP], # each of them on a button of its own, whatever it is doing
	"next_tactic": [KEY_Z, JOY_BUTTON_DPAD_RIGHT], "prev_tactic": [JOY_BUTTON_DPAD_LEFT], "melee": [KEY_V, JOY_BUTTON_B],
	"light": [JOY_BUTTON_RIGHT_SHOULDER], "guard": ["m2", "+4"], "sweep": [KEY_F, KEY_ALT, JOY_BUTTON_Y], "dodge": [KEY_V, KEY_C, KEY_CTRL, JOY_BUTTON_B], "lock": [KEY_T, "m3", JOY_BUTTON_RIGHT_STICK], "poke": [KEY_R, JOY_BUTTON_LEFT_STICK], "foe_l": ["m4", JOY_BUTTON_DPAD_LEFT], "foe_r": [KEY_Z, "m5", JOY_BUTTON_DPAD_RIGHT], # with something to hit people with
	"selfdestruct": [KEY_K, JOY_BUTTON_DPAD_DOWN], "board": [KEY_TAB, JOY_BUTTON_BACK], "view": [KEY_B], "pause": [KEY_ESCAPE, JOY_BUTTON_START],
	"kind": [KEY_X, JOY_BUTTON_Y], "tab_l": [KEY_Q, JOY_BUTTON_LEFT_SHOULDER], "tab_r": [KEY_E, JOY_BUTTON_RIGHT_SHOULDER],
	"ui_accept": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, JOY_BUTTON_A], "ui_cancel": [KEY_ESCAPE, JOY_BUTTON_B], "ui_select": [KEY_SPACE],
	"ui_up": [KEY_UP], "ui_down": [KEY_DOWN], "ui_left": [KEY_LEFT], "ui_right": [KEY_RIGHT], "ui_focus_next": [KEY_TAB], "ui_focus_prev": [], "ui_page_up": [KEY_PAGEUP], "ui_page_down": [KEY_PAGEDOWN],
}

## The layout from before the combat rework, for anyone who'd rather aim with the left trigger.
const CLASSIC := {
	"slide": [KEY_CTRL, KEY_C, JOY_BUTTON_B], "reload": [KEY_R, JOY_BUTTON_X], "ads": ["m2", "+4"], "zoom": [],
	"throw": [KEY_G, JOY_BUTTON_RIGHT_SHOULDER], "tactic": [KEY_X, JOY_BUTTON_DPAD_RIGHT], "next_tactic": [KEY_Z, JOY_BUTTON_DPAD_LEFT], "prev_tactic": [], "melee": [KEY_V, JOY_BUTTON_RIGHT_STICK], "foe_r": [KEY_Z, "m5"],
}

## Name of the control for an action, for whatever device and layout is in use.
func label(k: String, held := false) -> String:
	if not pad: return {"fire": "LMB", "throw": "G", "tactic": "X", "swap": "Q", "reload": "R", "next": "Z", "dash": "Shift", "kit": "H", "sweep": "F", "sd": "hold K", "jump": "Space", "interact": "F", "melee": "V", "low": "Ctrl", "zoom": "RMB", "board": "Tab", "light": "LMB", "heavy": "hold LMB", "guard": "RMB", "dodge": "V", "lock": "T", "poke": "R", "view": "B", "draw": "Mouse", "other": "Wheel"}[k]
	return {"fire": "RT", "swap": "Y", "dash": "LB", "kit": "↑", "sweep": "Y", "sd": "hold ↓", "jump": "A", "low": "L3", "board": "hold View" if held else "View", "view": "View", "light": "RB", "heavy": "hold RT", "guard": "LT", "dodge": "B", "lock": "R3", "poke": "L3", "draw": "Right stick"}.get(k, {"other": ["← →", "←"], "throw": ["LT", "RB"], "tactic": ["X", "→"], "next": ["← →", "←"], "reload": ["RB", "X"], "interact": ["hold RB", "hold X"], "melee": ["B", "R3"], "zoom": ["R3", "LT"]}.get(k, ["", ""])[int(data.set.layout)])

func bind() -> void:
	for a: String in BINDS: if InputMap.has_action(a) and Input.is_action_pressed(a): Input.action_release(a) # bound anew, nobody would hear it come up again: it would stay down for ever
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
	_still_down()
## What was held down while the bindings changed is pressed once more, as far as it is something that one holds.
func _still_down() -> void:
	if menu_open: return
	var l: Array[InputEvent] = []
	if not echoes():
		for k: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]: if Input.is_physical_key_pressed(k): var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; l.append(e)
		for i: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: if Input.is_mouse_button_pressed(i): var e := InputEventMouseButton.new(); e.button_index = i; e.pressed = true; l.append(e)
	for i: JoyAxis in [JOY_AXIS_TRIGGER_RIGHT] + ([JOY_AXIS_TRIGGER_LEFT] if int(data.set.layout) == 1 else []): if axis(i) > 0.35: var e := InputEventJoypadMotion.new(); e.axis = i; e.axis_value = axis(i); e.device = pad_dev; l.append(e)
	for e: InputEvent in l: e.set_meta("again", true); Input.parse_input_event(e)
