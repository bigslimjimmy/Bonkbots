extends Node
## What "Bonk Bots.exe" starts on Windows, in place of bonk-bots.sh and launcher/run.sh. An update never touches it, so it does little: it looks
## which version is current, shows the launcher that came with that version, and does what that one says when it leaves: 10 = play, 0 = quit,
## 42 = another version is current now. A launcher that doesn't load or never drew a picture doesn't stand between the player and the game.

var root := ProjectSettings.globalize_path("res://").simplify_path()
var state := root.path_join("state")
var panel: Control
var door := TCPServer.new()

func _ready() -> void:
	OS.set_environment("BONK_ROOT", root); OS.set_environment("BONK_BUSY", "yes" if _taken() else ""); DirAccess.make_dir_recursive_absolute(state); _show()

## Two launchers must not work on the same folder. Whoever is first holds a door on this machine that nobody outside can see.
func _taken() -> bool:
	var port := 20000 + absi(hash(root.to_lower())) % 20000; if door.listen(port, "127.0.0.1") == OK: return false
	var c := StreamPeerTCP.new(); if c.connect_to_host("127.0.0.1", port) != OK: return false
	for i in 20:
		c.poll(); if c.get_status() != StreamPeerTCP.STATUS_CONNECTING: break
		OS.delay_msec(25)
	return c.get_status() == StreamPeerTCP.STATUS_CONNECTED

func _text(p: String) -> String: return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""

## The current version, the way back, and then whatever else is complete, the newest first.
func _versions() -> Array[String]:
	var out: Array[String] = []; var t := _text(root + "/current"); if t.strip_edges() == "": t = _text(root + "/current.new") # the power went while it was being replaced
	var there := Array(DirAccess.get_directories_at(root + "/versions")); there.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) > 0)
	for v: String in Array(t.split("\n")) + there:
		v = v.strip_edges(); var d := root + "/versions/" + v
		if v != "" and v[0] in "0123456789" and not "/" in v and not v in out and FileAccess.file_exists(d + "/project.godot") and FileAccess.file_exists(d + "/manifest.json"): out.append(v)
	return out

func _show() -> void:
	var all := _versions(); if all.is_empty(): _sorry("There's no complete version of the game in\n%s\n\nUnpack the whole zip again, into a folder of its own." % (root + "/versions")); return
	OS.set_environment("BONK_VERSION", all[0]); var im := Image.new(); if im.load_svg_from_string(_text(root + "/versions/%s/icon.svg" % all[0])) == OK: DisplayServer.set_icon(im)
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--cli=")):
		var p := state + "/launcher-tries"; var tries := int(_text(p)) # the launcher deletes it once it has drawn a picture
		if tries >= 2: DirAccess.remove_absolute(p); _play(); return
		var f := FileAccess.open(p, FileAccess.WRITE); if f: f.store_string(str(tries + 1)); f.close()
	for v in all:
		var at := "res://versions/%s/launcher" % v; var s := load(at + "/main.gd") as GDScript; if s == null or not s.can_instantiate(): continue
		var n: Object = s.new(); if not (n is Control and n.has_signal("left")): n.free(); continue
		var c := ConfigFile.new(); if c.load(at + "/project.godot") == OK: ProjectSettings.set_setting("application/config/version", c.get_value("application", "config/version", "1.2.0"))
		panel = n; panel.set_anchors_preset(Control.PRESET_FULL_RECT); panel.connect("left", _left, CONNECT_DEFERRED); add_child(panel); return
	_play()

func _left(code: int) -> void:
	if code == 10: _play()
	elif code == 42: panel.queue_free(); await panel.tree_exited; await get_tree().process_frame; _show()
	else: get_tree().quit(code)

## The game is a program of its own. The dark screen stays until its window is there, and if it falls over right away the launcher comes back and says so.
func _play() -> void:
	var v := _versions()[0]; var pid := OS.create_process(OS.get_executable_path(), ["--path", root + "/versions/" + v]); if pid <= 0: _sorry("Windows didn't let the game start. A virus scanner can do that."); return
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 4000:
		await get_tree().create_timer(0.1).timeout; if OS.is_process_running(pid): continue
		var code := OS.get_process_exit_code(pid); if code == 0 or panel == null: break
		var last := _text(state + "/last-run").strip_edges().split(" "); var falls := int(last[3]) if last.size() == 4 and last[0] == v else 0
		var f := FileAccess.open(state + "/last-run", FileAccess.WRITE); if f: f.store_string("%s %d %d %d\n" % [v, code, (Time.get_ticks_msec() - t) / 1000, falls + 1]); f.close()
		_left(42); return
	get_tree().quit()

func _sorry(t: String) -> void: OS.alert(t, "Bonk Bots"); get_tree().quit(1)
