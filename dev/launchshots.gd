extends SceneTree
## Dev only: opens the real launcher, presses buttons like a controller does and takes pictures. Works without a screen too (then it only presses).
## SHOTS=<folder> godot --path <copy>/versions/X/launcher --script <project>/dev/launchshots.gd -- --hub=... "--do=wait:1 shot:home a up*2 b type:abc until:text"
var main: Control
func _initialize() -> void: go.call_deferred()
func go() -> void:
	OS.low_processor_usage_mode = false # else a still picture is never drawn again and there is nothing to photograph
	main = load("res://main.tscn").instantiate(); root.add_child(main); await process_frame; await process_frame
	var plan := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--do="): plan = a.trim_prefix("--do=")
	for w in plan.split(" ", false):
		var n := int(w.get_slice("*", 1)) if "*" in w else 1; var what := w.get_slice("*", 0); var arg := what.get_slice(":", 1); what = what.get_slice(":", 0)
		for k in n:
			match what:
				"wait": await create_timer(float(arg)).timeout
				"a": await pad(JOY_BUTTON_A)
				"b": await pad(JOY_BUTTON_B)
				"start": await pad(JOY_BUTTON_START)
				"x": await pad(JOY_BUTTON_X)
				"lb": await pad(JOY_BUTTON_LEFT_SHOULDER)
				"rb": await pad(JOY_BUTTON_RIGHT_SHOULDER)
				"y": await pad(JOY_BUTTON_Y)
				"up": await pad(JOY_BUTTON_DPAD_UP)
				"down": await pad(JOY_BUTTON_DPAD_DOWN)
				"left": await pad(JOY_BUTTON_DPAD_LEFT)
				"right": await pad(JOY_BUTTON_DPAD_RIGHT)
				"hold": var e := InputEventJoypadButton.new(); e.button_index = JOY_BUTTON_DPAD_DOWN; e.pressed = true; Input.parse_input_event(e)
				"type":
					for ch in arg: var e := InputEventKey.new(); e.unicode = ch.unicode_at(0); e.pressed = true; Input.parse_input_event(e); await process_frame
				"until":
					var t := Time.get_ticks_msec()
					while not arg.replace("_", " ") in seen() and Time.get_ticks_msec() - t < 30000: await process_frame
					if not arg.replace("_", " ") in seen(): print("MISSING ", arg)
				"say": print("SEEN ", seen())
				"shot": await shot(arg)
	quit(0)
func pad(b: JoyButton) -> void:
	for down in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = down; e.pressure = 1.0 if down else 0.0; Input.parse_input_event(e); await process_frame; await process_frame
## Every word on the screen, with the focused button in [brackets].
func seen() -> String:
	var out := PackedStringArray(); var f := root.gui_get_focus_owner()
	for n in root.find_children("*", "", true, false): if (n is Label or n is Button) and n.is_visible_in_tree() and String(n.text) != "": out.append("[%s]" % n.text if n == f else String(n.text))
	return " | ".join(out).replace("\n", " ")
func shot(n: String) -> void:
	for k in 4: await process_frame
	if DisplayServer.get_name() == "headless" or OS.get_environment("SHOTS") == "": return
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_environment("SHOTS") + "/" + n + ".png"); print("SHOT ", n)
