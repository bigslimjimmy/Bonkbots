extends Control
## The launcher: three pages with the same frame as the game's menu. PLAY starts the version that's here and never waits for anything,
## UPDATES finds and installs a new one, OPTIONS says where updates come from. It ends with a code that tells launcher/run.sh what to do next
## (on Windows dev/windows/start.gd, which has it inside its own window and hears `left`).

const Look := preload("look.gd")
const Art := preload("art.gd")
const Keys := preload("keys.gd")
const Store := preload("store.gd")
const Work := preload("work.gd")
const TABS := {"home": "PLAY", "updates": "UPDATES", "options": "OPTIONS"}
signal left(code: int)
var store: Store
var work: Work
var page := ""
var status := ""
var hot := false             # the status is bad news
var damaged := false         # files of this version are missing or different
var back: Art.Backdrop
var tabs: HBoxContainer
var list: VBoxContainer
var note: Label
var bar: Art.Bar
var notes: Art.Notes
var about: Label             # the heading over the notes
var update: Art.Row
var _was := {}
var _tip := ""
var _said := ""
var _gone := false
var _frames := 0

func _ready() -> void:
	Look.at = (get_script() as Script).resource_path.get_base_dir(); var root := OS.get_environment("BONK_ROOT"); if root == "": root = ProjectSettings.globalize_path(Look.at).path_join("../../..")
	store = Store.new(root, OS.get_environment("BONK_BUSY") != ""); work = Work.new(store); var took := store.take_key()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--cli="): _cli(a.trim_prefix("--cli=")); return
	for e: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]: var j := InputEventJoypadButton.new(); j.button_index = e[1]; j.device = -1; InputMap.action_add_event(e[0], j) # Godot leaves these two to the game
	theme = Look.theme(); back = Art.Backdrop.new(); add_child(back)
	tabs = HBoxContainer.new(); tabs.add_theme_constant_override("separation", 2); add_child(tabs)
	for p: String in TABS: var b := Button.new(); b.text = TABS[p]; b.focus_mode = FOCUS_NONE; b.toggle_mode = true; b.add_theme_font_size_override("font_size", 16); b.pressed.connect(_tab.bind(p)); tabs.add_child(b)
	list = VBoxContainer.new(); list.anchor_left = 0.5; list.anchor_right = 0.5; list.offset_left = -300; list.offset_right = 300; list.offset_top = 166; list.add_theme_constant_override("separation", 5); add_child(list)
	note = _text("", 16, Look.INK); var pad := not Store.WINDOWS or Input.get_connected_joypads().size() > 0; var keys := _text("[A] SELECT  [B] BACK  [LB/RB] PAGE  [R] SCROLL" if pad else "[ENTER] SELECT  [ESC] BACK  [Q/E] PAGE", 15, Look.DIM)
	for e: Array in [[note, 338, -87, -41], [keys, 400, -39, -16]]: var l: Label = e[0]; l.anchor_left = 0.5; l.anchor_right = 0.5; l.anchor_top = 1.0; l.anchor_bottom = 1.0; l.offset_left = -e[1]; l.offset_right = e[1]; l.offset_top = e[2]; l.offset_bottom = e[3]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", -5); add_child(l)
	add_child(Art.Tube.new()); resized.connect(_centre); store.tidy(); _greet(); if took != "": status = took; hot = not "saved" in took
	if page == "": open("home")
	if store.set_.check and store.source_text() != "" and not store.busy: _go("check")
	elif status == "": status = "No update source set yet. The game runs fine without one." if store.source_text() == "" else "You have %s." % _have()
	_say()

func _have() -> String: return Store.number_of(store.current())
func _text(t: String, px: int, col: Color, f := "") -> Label:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_override("font", Look.font(f)); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); return l
func _centre() -> void: tabs.position = Vector2((size.x - tabs.get_combined_minimum_size().x) * 0.5, 103)

## What happened since last time: an update, a step back, a game that fell over.
func _greet() -> void:
	var cur := store.current(); var seen: String = store.set_.seen; var broke := Store.read_text(store.root.path_join("state/broken"), 200).strip_edges()
	if store.busy: status = "Another copy of Bonk Bots is open, or this folder is locked, so updates are off here."; return
	if broke != "": DirAccess.remove_absolute(store.root.path_join("state/broken")); status = "%s doesn't start on this device, so you're back on %s." % [Store.number_of(broke), _have()]; hot = true; store.set_.skip = Store.number_of(broke)
	elif seen != "" and Store.is_version(seen) and seen != _have(): status = ("Updated to %s. Your progress is where you left it." if Store.compare(_have(), seen) > 0 else "You're on %s now. The other version stays here in case you want it back.") % _have()
	store.set_.seen = _have(); store.save()
	var last := Store.read_text(store.state.path_join("last-run"), 200).strip_edges().split(" ")
	if last.size() != 4 or last[0] != cur: return
	var secs := int(last[2]); hot = true
	if int(last[3]) >= 2: open("fell")
	elif int(last[3]) == 1: status = "The game closed by itself after %s. Try it once more." % _span(secs)
	else: status = "The game closed by itself after %s. Sorry about that. It kept a report for whoever makes it." % _span(secs); DirAccess.remove_absolute(store.state.path_join("last-run"))
static func _span(s: int) -> String: return "%d second%s" % [s, "" if s == 1 else "s"] if s < 100 else "%d minutes" % roundi(s / 60.0)

# ---- pages
func _tab(p: String) -> void: open(p) if page != "work" else _paint()
func open(p: String) -> void:
	page = p; _tip = ""; bar = null; update = null; notes = null; about = null; for c in list.get_children(): list.remove_child(c); c.queue_free()
	match p:
		"home":
			var play := _button("PLAY", _have(), leave.bind(10), 92, 46); play.gold = true
			update = _button("", "", _update, 62, 24); _news(256); _button("Quit", "", leave.bind(0), 46); play.grab_focus()
		"updates":
			update = _button("", "", _update, 62, 24); _news(318)
			var b := store.previous(); _button("Go back to " + Store.number_of(b) if b != "" else "Go back a version", "" if b != "" else "none here", _back, 46).lock(b == "" or store.busy); _about("Switches to the version you had before. Both stay on this device, so you can change your mind.")
			_button("Check the game's files", "", _verify, 46); _about("Compares every file with the list it came with. Use it when the game acts strangely."); update.grab_focus()
		"options":
			var src := store.source_text(); var k := store.key()
			_button("Update source", src if src != "" else "not set", _keys, 46).grab_focus(); _about("The project on github.com that updates come from, as owner/name. It can also be written in the file update-source.txt.")
			_button("Access key", "ends in " + k.right(4) if k != "" else "none", _ask_key, 46); _about("Only a private project needs one. Whoever makes the game gives it to you. It's kept on this device, readable only by you, and shown only to GitHub.")
			_button("Look for updates at start", "On" if store.set_.check else "Off", _toggle.bind("check"), 46); _about("Asks GitHub for the newest version when the launcher opens. PLAY never waits for it. Nothing about you is sent.")
			_button("Versions", "Finished only" if store.set_.channel == "stable" else "Test versions too", _toggle.bind("channel"), 46); _about("Test versions come out earlier and break more often. Friends who play together need the same version.")
		"work":
			_title("UPDATING TO " + String(work.look().offer.get("version", ""))); bar = Art.Bar.new(); list.add_child(bar)
			_button("Play %s now" % _have() if _have() != "" else "Play now", "", leave.bind(10), 46); _about("Stops the update and starts the version you have. The download carries on next time."); _button("Stop the update", "", work.halt, 46).grab_focus(); _about("The version you have stays as it is until the new one is complete and checked.")
		"fell":
			var last := Store.read_text(store.state.path_join("last-run"), 200).split(" "); var b := store.previous(); _title(_have() + " DOESN'T START")
			status = "It closed by itself after %s, and the time before too." % _span(int(last[2])) + (" %s is still here." % Store.number_of(b) if b != "" else ""); hot = true
			if b != "" and not store.busy: _button("GO BACK TO " + Store.number_of(b), "", _back, 78, 28).gold = true
			_button("Try %s again" % _have(), "", leave.bind(10), 46); _button("Check the game's files", "", _verify, 46); _button("To the main page", "", open.bind("home"), 46); (list.get_child(1) as Button).grab_focus()
	_say(); _paint(); _centre.call_deferred()

func _news(h: float) -> void:
	about = _text("", 18, Look.LINE, "-Bold"); about.custom_minimum_size.y = 28; about.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; about.clip_text = true; about.autowrap_mode = TextServer.AUTOWRAP_OFF; list.add_child(about); notes = Art.Notes.new(h); list.add_child(notes)
func _title(t: String) -> void: var l := _text(t, 26, Look.INK, "t"); l.custom_minimum_size.y = 54; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; list.add_child(l)
func _button(t: String, value: String, f: Callable, h: float, px := 23) -> Art.Row:
	var b := Art.Row.new(t, value, h, px); b.pressed.connect(f); list.add_child(b); b.focus_entered.connect(func() -> void: _tip = b.about; _say()); return b
func _about(t: String) -> void: var b: Art.Row = list.get_child(-1); b.about = t; if b.has_focus(): _tip = t
func _say() -> void:
	if note == null: return
	if status != _said and OS.get_environment("BONK_LAUNCHER_TEST") != "": print("SCREEN ", status)
	_said = status; var tip := _tip != "" and page != "home"; note.text = _tip if tip else status; note.add_theme_font_size_override("font_size", 16 if note.text.length() < 150 else 14); note.add_theme_color_override("font_color", Look.HOT if hot and not tip else Look.INK)

## Everything that depends on what the worker found out.
func _paint() -> void:
	var s := work.look(); var o: Dictionary = s.offer; var fresh: bool = s.news == "new" and o.stop == ""; var i := 0
	for p: String in TABS:
		var b: Button = tabs.get_child(i); i += 1; b.set_pressed_no_signal(p == page); var lit: bool = p == "updates" and fresh and page != p and o.version != store.set_.skip
		var no := Look.box(Look.soft(Look.LINE, 0.22) if lit else Color.TRANSPARENT, Look.soft(Look.LINE, 1.0 if lit else 0.25), Color.TRANSPARENT, 11.0, 4.0); var on := Look.box(Look.LINE, Look.LINE, Color.TRANSPARENT, 11.0, 4.0); for st: Array in [["normal", no], ["hover", no], ["pressed", on], ["hover_pressed", on]]: b.add_theme_stylebox_override(st[0], st[1])
	back.title = TABS.get(page, "UPDATES" if page == "work" else "PLAY"); back.side = "YOU HAVE %s" % _have() if _have() != "" else "NO VERSION HERE"
	if update:
		var v := update.value; v.text = ""; update.gold = fresh and o.version != store.set_.skip
		if store.busy: update.text = "Updates are off"
		elif store.source() == "": update.text = "Set the update source"
		elif s.job in ["check", "force"]: update.text = "Looking for updates"
		elif s.news == "locked": update.text = "Enter the access key"
		elif fresh: update.text = ("UPDATE TO %s" if o.version != store.set_.skip else "Use %s again") % o.version; v.text = Work.mb(o.size)
		elif damaged and s.news == "same" and o.stop == "": update.text = "Download %s again" % o.version; v.text = Work.mb(o.size)
		else: update.text = "Look for updates"
	if notes == null: return
	var cur := store.manifest(store.current()); var mine: Variant = cur.get("notes"); var new: bool = s.news == "new"
	var words := String(o.notes) if new else (Work.Manifest.plain_text(mine) if mine is String else "")
	if words == "": words = "No notes came with this version."
	if store.source() == "" and not new: words = "# How updates work\nOnce the game has a home on github.com, set its name here, one time. From then on the launcher finds new versions by itself. It checks every file, keeps the version you had, and never gets in the way of PLAY.\n\n" + words
	about.text = "── NEW IN %s " % o.version if new else "── WHAT CAME WITH %s " % _have(); about.text += "─".repeat(60); notes.show_notes(words)

# ---- what the buttons do
func _go(job: String) -> void: if work.start(job): _was = {job = job, news = ""} # noted here: a quick job can be over before the next look
func _update() -> void:
	var s := work.look(); if work.running() or store.busy: return
	if store.source() == "": _keys(); return
	if s.news == "locked": _ask_key(); return
	if (s.news == "new" and s.offer.stop == "") or (damaged and s.news == "same" and s.offer.stop == ""): _go("install"); open("work"); return
	hot = false; status = "Asking GitHub."; _go("force"); _say(); _paint()
func _keyboard(k: Keys) -> void: var on := get_viewport().gui_get_focus_owner(); add_child(k); k.tree_exited.connect(func() -> void: if not _gone and is_instance_valid(on) and on.is_inside_tree(): on.grab_focus.call_deferred())
func _keys() -> void:
	if store.busy: return
	var k := Keys.new(); k.text = store.source_text(); k.clean = Store.clean_source; k.title = "UPDATE SOURCE"; k.lead = "github.com/"; k.done = _source; k.ask = "Type the project's owner and name, like  some-person/bonk-bots. Whoever makes the game can tell you."
	k.good = "Looks right. Done saves it and looks for updates."; k.bad = "That isn't a GitHub project. It needs an owner, a slash and a name, and only letters, numbers, dots and dashes."; _keyboard(k)
func _ask_key() -> void:
	if store.busy: return
	var k := Keys.new(); k.secret = true; k.clean = Store.clean_key; k.title = "ACCESS KEY"; k.done = _key; k.ask = "It starts with github_pat_ and is long, so pasting is easiest. A file called access-key.txt next to %s works too: it's taken in at the next start." % ("Bonk Bots.exe" if Store.WINDOWS else "bonk-bots.sh")
	k.good = "Looks right. Done saves it on this device and looks for updates."; k.bad = "That isn't an access key. It starts with github_pat_ and goes on for about ninety letters and numbers."; _keyboard(k)
func _source(repo: String) -> void:
	work.halt(); work.finish(); hot = false
	if not store.set_source(repo): status = "The update source couldn't be saved. Is the disk full, or the folder locked?"; hot = true; open.call_deferred("updates"); return
	if repo != "": status = "Asking GitHub."; _go("force")
	else: _go("check")
	open.call_deferred("updates")
func _key(k: String) -> void:
	work.halt(); work.finish(); hot = false
	if k == "": store.drop_key(); status = "The access key is gone from this device."
	elif not store.set_key(k): status = "The access key couldn't be saved. Is the disk full, or the folder locked?"; hot = true; open.call_deferred("updates"); return
	if k != "" and store.source() != "": status = "Asking GitHub."; _go("force")
	open.call_deferred("updates")
func _toggle(k: String) -> void:
	if k == "check": store.set_.check = not store.set_.check
	else: store.set_.channel = "test" if store.set_.channel == "stable" else "stable"
	store.save(); var i := get_viewport().gui_get_focus_owner().get_index(); open("options"); (list.get_child(i) as Button).grab_focus()
	if k == "channel" and store.source() != "" and not store.busy: work.halt(); work.finish(); _go("force")
func _back() -> void:
	if store.go_back(): leave(42)
	else: status = "Going back didn't work. Is the disk full?"; hot = true; open("updates")
func _verify() -> void: work.halt(); work.finish(); open("updates"); hot = false; status = "Reading every file."; _say(); _go("verify")

func leave(code: int) -> void:
	if _gone: return
	_gone = true; work.halt(); status = "One moment."; hot = false; _tip = ""; _say(); var veil := ColorRect.new(); veil.color = Color(0.02, 0.03, 0.05, 0.0); veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(veil)
	var t := create_tween(); t.tween_property(veil, "color:a", 1.0, 0.15); await t.finished
	while work.running(): await get_tree().process_frame
	work.finish()
	if left.get_connections().is_empty(): get_tree().quit(code)
	else: left.emit(code)

func _process(dt: float) -> void:
	_frames += 1
	if store == null or list == null: return
	if _frames == 3: DirAccess.remove_absolute(store.state.path_join("launcher-tries")) # tells run.sh that we're up
	if notes: var v := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y); if absf(v) > 0.2: notes.scroll(v * dt * 700.0)
	if _gone: return
	var s := work.look()
	if bar: bar.set_to(s.step, s.part, s.line)
	elif s.job == "verify": var l := "%s %d%%" % [s.line, int(s.part * 100)]; if l != status: status = l; _say()
	if s.job != _was.get("job", "") or s.news != _was.get("news", ""):
		var over: String = _was.get("job", ""); _was = s
		if s.job == "" and over != "": _finished(over, s)
		else: _paint()
func _finished(job: String, s: Dictionary) -> void:
	work.finish()
	if job == "install" and s.good: leave(42); return
	if job == "check" and status != "" and (s.good or hot) and (s.news != "new" or s.offer.version == store.set_.skip): _paint(); return # what _greet() said matters more than "no news"
	status = s.done; hot = not s.good
	if job == "verify": damaged = not s.good; if damaged and store.source() != "" and not store.busy: status += " \"Look for updates\" can download it again."
	if page == "work": open("updates")
	else: _say(); _paint()

func _unhandled_input(e: InputEvent) -> void:
	if list == null or _gone: return
	var by := 0; var j := e as InputEventJoypadButton; var k := e as InputEventKey
	if j and j.pressed: by = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(j.button_index, 0)
	elif k and k.pressed and not k.echo: by = {KEY_Q: -1, KEY_E: 1, KEY_PAGEUP: -1, KEY_PAGEDOWN: 1}.get(k.keycode, 0)
	if by and page != "work": _tab(TABS.keys()[posmod(TABS.keys().find(page) + by, TABS.size())])
	elif e.is_action_pressed("ui_cancel") and page in ["updates", "options", "fell"]: open("home")

# ---- the same things without a screen: bonk-bots.sh --cli=status | check | update | verify | back | source=owner/name   (a file access-key.txt beside bonk-bots.sh is taken in first)
func _cli(what: String) -> void:
	var ok := true; store.tidy()
	match what.get_slice("=", 0):
		"status": print("version %s, way back %s, source %s, access key %s" % [_have(), Store.number_of(store.previous()) if store.previous() != "" else "none", store.source() if store.source() != "" else "not set", "saved" if store.key() != "" else "none"])
		"source": var c := Store.clean_source(what.trim_prefix("source=")); ok = c != "" and store.set_source(c); print("Updates now come from github.com/" + c if ok else "That isn't a GitHub project. It looks like owner/name.")
		"back": ok = store.go_back(); print("Now on " + _have() if ok else "There's no earlier version here.")
		"verify": ok = await _job("verify")
		"check": ok = await _job("force")
		"update":
			ok = await _job("force"); var s := work.look()
			if ok and (s.news == "new" or (s.news == "same" and store.damaged(store.current()).size() > 0)): ok = await _job("install")
		_: ok = false; print("I know: status, check, update, verify, back, source=owner/name")
	get_tree().quit(0 if ok else 1)
func _job(j: String) -> bool:
	work.start(j)
	while work.running(): await get_tree().process_frame
	var s := work.look(); work.finish(); return s.good
