extends Control
## The launcher's screens. PLAY is there from the first picture on and never waits for anything; the rest happens in work.gd on its own thread.
## Leaves with 10 = play, 42 = start again with the version that is current now, 0 = quit. launcher/run.sh does the rest.

const Look := preload("res://look.gd")
const Store := preload("res://store.gd")
const Work := preload("res://work.gd")
const Art := preload("res://art.gd")
const Keys := preload("res://keys.gd")
var store: Store
var work: Work
var page := ""
var list: VBoxContainer
var note: Label             # the sentence at the bottom left: news, or what the focused option does
var update: Art.Row
var status := ""
var hot := false            # the sentence is about something that went wrong
var damaged := false
var bar: Art.Bar
var card: Art.Card
var _tip := ""
var _said := ""
var _was := {}
var _frames := 0
var _gone := false

func _ready() -> void:
	var root := OS.get_environment("BONK_ROOT"); if root == "": root = ProjectSettings.globalize_path("res://").path_join("../../..")
	store = Store.new(root, OS.get_environment("BONK_BUSY") != ""); work = Work.new(store)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--cli="): _cli(a.trim_prefix("--cli=")); return
	for e: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]: var j := InputEventJoypadButton.new(); j.button_index = e[1]; j.device = -1; InputMap.action_add_event(e[0], j) # Godot leaves these two to the game
	theme = Look.theme(); add_child(Art.Backdrop.new()); card = Art.Card.new(); add_child(card)
	list = VBoxContainer.new(); list.position = Vector2(42, 150); list.custom_minimum_size.x = 590; list.add_theme_constant_override("separation", 10); add_child(list)
	note = _text("", 21, Look.DIM); note.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); note.offset_left = 46; note.offset_right = 636; note.offset_top = -178; note.offset_bottom = -58; add_child(note)
	var keys := _text("A  choose        B  back", 18, Color(Look.DIM, 0.75)); keys.autowrap_mode = TextServer.AUTOWRAP_OFF; keys.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); keys.offset_left = 46; keys.offset_top = -44; add_child(keys)
	store.tidy(); _greet(); if page == "": open("home")
	if store.set_.check and store.source_text() != "" and not store.busy: _go("check")
	elif status == "": status = "No update source set yet. The game runs fine without one." if store.source_text() == "" else "You have %s." % _have()
	_say()

func _have() -> String: return Store.number_of(store.current())
func _text(t: String, px: int, col: Color, f: Font = null) -> Label:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_override("font", f if f else Look.font()); l.add_theme_font_size_override("font_size", px); l.add_theme_color_override("font_color", col); return l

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
func open(p: String) -> void:
	page = p; _tip = ""; bar = null; update = null; for c in list.get_children(): list.remove_child(c); c.queue_free()
	list.position.y = 150; card.wide = p == "notes"
	match p:
		"home":
			var play := _button("PLAY", _have(), leave.bind(10), 104, 46); play.add_theme_font_override("font", Look.font("-Bold", 4)); play.gold = true
			update = _button("", "", _update, 66, 24); _button("What's new", "", open.bind("notes"), 54); _button("Options", "", open.bind("options"), 54); _button("Quit", "", leave.bind(0), 54)
			play.grab_focus()
		"notes": _title("WHAT'S NEW"); _button("Back", "", open.bind("home"), 54).grab_focus(); _tip = "Stick or D-pad up and down to read on."
		"options":
			_title("OPTIONS"); var src := store.source_text(); var back := store.previous()
			_button("Update source", src if src != "" else "not set", _keys, 54).grab_focus(); _about("The project on github.com that updates come from, as owner/name. It can also be written in the file update-source.txt.")
			_button("Look for updates at start", "On" if store.set_.check else "Off", _toggle.bind("check"), 54); _about("Asks GitHub for the newest version when the launcher opens. PLAY never waits for it. Nothing about you is sent.")
			_button("Versions", "Finished only" if store.set_.channel == "stable" else "Test versions too", _toggle.bind("channel"), 54); _about("Test versions come out earlier and break more often. Friends who play together need the same version.")
			_button("Go back to " + Store.number_of(back) if back != "" else "Go back a version", "" if back != "" else "none here", _back, 54).lock(back == "" or store.busy); _about("Switches to the version you had before. Both stay on this device, so you can change your mind.")
			_button("Check the game's files", "", _verify, 54); _about("Compares every file with the list it came with. Use it when the game acts strangely.")
			_button("Back", "", open.bind("home"), 54)
		"work":
			_title("UPDATING TO " + String(work.look().offer.get("version", ""))); bar = Art.Bar.new(); list.add_child(bar)
			_button("Play %s now" % _have() if _have() != "" else "Play now", "", leave.bind(10), 54); _about("Stops the update and starts the version you have. The download carries on next time."); _button("Stop the update", "", work.halt, 54).grab_focus(); _about("The version you have stays as it is until the new one is complete and checked.")
		"fell":
			var last := Store.read_text(store.state.path_join("last-run"), 200).split(" "); var b := store.previous(); _title(_have() + " DOESN'T START")
			status = "It closed by itself after %s, and the time before too." % _span(int(last[2])) + (" %s is still here." % Store.number_of(b) if b != "" else ""); hot = true
			if b != "" and not store.busy: _button("GO BACK TO " + Store.number_of(b), "", _back, 78, 28).gold = true
			_button("Try %s again" % _have(), "", leave.bind(10), 54); _button("Check the game's files", "", _verify, 54); _button("To the main page", "", open.bind("home"), 54); (list.get_child(1) as Button).grab_focus()
	_say(); _paint()

func _title(t: String) -> void: var l := _text(t, 27, Look.POP, Look.font("-Semibold", 5)); l.custom_minimum_size.y = 50; list.add_child(l)
func _button(t: String, value: String, f: Callable, h: float, px := 23) -> Art.Row:
	var b := Art.Row.new(t, value, h, px); b.pressed.connect(f); list.add_child(b); b.focus_entered.connect(func() -> void: _tip = b.about; _say()); return b
func _about(t: String) -> void: var b: Art.Row = list.get_child(-1); b.about = t; if b.has_focus(): _tip = t
func _say() -> void:
	if note == null: return
	if status != _said and OS.get_environment("BONK_LAUNCHER_TEST") != "": print("SCREEN ", status)
	_said = status; var tip := _tip != "" and page != "home"; note.text = _tip if tip else status; note.add_theme_color_override("font_color", Look.HOT if hot and not tip else (Look.DIM if tip else Color("e2d9bd")))

## Everything that depends on what the worker found out.
func _paint() -> void:
	var s := work.look(); var o: Dictionary = s.offer; var fresh: bool = s.news == "new" and o.stop == ""
	if update:
		var v := update.value; v.text = ""; update.gold = fresh and o.version != store.set_.skip
		if store.busy: update.text = "Updates are off"
		elif store.source() == "": update.text = "Set the update source"
		elif s.job in ["check", "force"]: update.text = "Looking for updates"
		elif fresh: update.text = ("UPDATE TO %s" if o.version != store.set_.skip else "Use %s again") % o.version; v.text = Work.mb(o.size)
		elif damaged and s.news == "same" and o.stop == "": update.text = "Download %s again" % o.version; v.text = Work.mb(o.size)
		else: update.text = "Look for updates"
	var cur := store.manifest(store.current()); var mine: Variant = cur.get("notes"); var new: bool = s.news == "new"
	var words := String(o.notes) if new else (Work.Manifest.plain_text(mine) if mine is String else "")
	if words == "": words = "No notes came with this version."
	if store.source() == "" and not new: words = "# How updates work\nOnce the game has a home on github.com, set its name here, one time. From then on the launcher finds new versions by itself. It checks every file, keeps the version you had, and never gets in the way of PLAY.\n\n" + words
	card.show_notes(String(o.version) if new else _have(), words, new)

# ---- what the buttons do
func _go(job: String) -> void: if work.start(job): _was = {job = job, news = ""} # noted here: a quick job can be over before the next look
func _update() -> void:
	var s := work.look(); if work.running() or store.busy: return
	if store.source() == "": _keys(); return
	if (s.news == "new" and s.offer.stop == "") or (damaged and s.news == "same" and s.offer.stop == ""): _go("install"); open("work"); return
	hot = false; status = "Asking GitHub."; _go("force"); _say(); _paint()
func _keys() -> void:
	if store.busy: return
	var k := Keys.new(); k.text = store.source_text(); k.done = _source; var on := get_viewport().gui_get_focus_owner(); add_child(k); k.tree_exited.connect(func() -> void: if not _gone and is_instance_valid(on) and on.is_inside_tree(): on.grab_focus.call_deferred())
func _source(repo: String) -> void:
	work.halt(); work.finish(); hot = false
	if not store.set_source(repo): status = "The update source couldn't be saved. Is the disk full, or the folder locked?"; hot = true; open.call_deferred("home"); return
	if repo != "": status = "Asking GitHub."; _go("force")
	else: _go("check")
	open.call_deferred("home")
func _toggle(k: String) -> void:
	if k == "check": store.set_.check = not store.set_.check
	else: store.set_.channel = "test" if store.set_.channel == "stable" else "stable"
	store.save(); var i := get_viewport().gui_get_focus_owner().get_index(); open("options"); (list.get_child(i) as Button).grab_focus()
	if k == "channel" and store.source() != "" and not store.busy: work.halt(); work.finish(); _go("force")
func _back() -> void:
	if store.go_back(): leave(42)
	else: status = "Going back didn't work. Is the disk full?"; hot = true; open("home")
func _verify() -> void: work.halt(); work.finish(); open("home"); hot = false; status = "Reading every file."; _say(); _go("verify")

func leave(code: int) -> void:
	if _gone: return
	_gone = true; work.halt(); status = "One moment."; hot = false; _tip = ""; _say(); var veil := ColorRect.new(); veil.color = Color(0.02, 0.03, 0.05, 0.0); veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(veil)
	var t := create_tween(); t.tween_property(veil, "color:a", 1.0, 0.15); await t.finished
	while work.running(): await get_tree().process_frame
	work.finish(); get_tree().quit(code)

func _process(dt: float) -> void:
	_frames += 1
	if store == null or list == null: return
	if _frames == 3: DirAccess.remove_absolute(store.state.path_join("launcher-tries")) # tells run.sh that we're up
	if page == "notes": card.scroll(Input.get_axis("ui_up", "ui_down") * dt * 700.0)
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
	if page in ["work", "home"]: open("home")
	else: _say(); _paint()

func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("ui_cancel") or list == null: return
	if page in ["notes", "options", "fell"]: open("home")

# ---- the same things without a screen: bonk-bots.sh --cli=status | check | update | verify | back | source=owner/name
func _cli(what: String) -> void:
	var ok := true; store.tidy()
	match what.get_slice("=", 0):
		"status": print("version %s, way back %s, source %s" % [_have(), Store.number_of(store.previous()) if store.previous() != "" else "none", store.source() if store.source() != "" else "not set"])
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
