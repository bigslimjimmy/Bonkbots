extends SceneTree
## Dev only: godot --headless --audio-driver Dummy --path . --script dev/loops.gd -- OUT.wav   plays each loop for four seconds and records it
func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[0]; var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(0, rec); await create_timer(0.5).timeout
	var sfx: Node = root.get_node("Sfx")
	while sfx.bank.is_empty(): await process_frame
	sfx.radio.process_mode = Node.PROCESS_MODE_DISABLED; for p: AudioStreamPlayer in sfx.radio._p: p.stop()
	rec.set_recording_active(true)
	for id: String in ["spin", "coil_up", "chrono_up", "thermal", "stream"]:
		var p := AudioStreamPlayer.new(); p.stream = sfx.bank[id][0]; root.add_child(p); p.play(maxf(0.0, p.stream.get_length() - 2.0) if id == "stream" else 0.0); await create_timer(4.0).timeout; print(id, " still playing: ", p.playing); p.queue_free()
	rec.set_recording_active(false); rec.get_recording().save_to_wav(out); quit()
