extends Node
## Dev only: the bonk of the round (src/replay.gd) as a sheet of pictures, one every 0.3 s from the horn on. dev/again.sh OUTDIR [--maps=6,9] [--mallet] [--cap=6] [--full]
func _ready() -> void: go.call_deferred()
func go() -> void:
	var m := get_parent(); var a := {maps = "6", out = ".", cap = "6"}; for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	for k: String in str(a.maps).split(","):
		m.start({mode = 1, bots = 7, minutes = 4, rounds = 2, cap = int(a.cap), diff = 2, map = int(k), mallet = 2 if a.has("mallet") else 0}, true); while m.game == null or m.game.state != "live": await get_tree().process_frame
		var g: Match = m.game; var t0 := Time.get_ticks_msec(); Engine.time_scale = float(a.get("speed", "2")); Engine.max_physics_steps_per_frame = 24
		while g.state == "live" and Time.get_ticks_msec() - t0 < 100000: await get_tree().process_frame
		Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8; var b: Dictionary = g.replay.best; print("AGAIN %s: %s after %d ms, best so far %s" % [g.arena.cfg.id, g.state, Time.get_ticks_msec() - t0, {} if b.is_empty() else {worth = b.worth, a = b.a, verb = b.verb, b = b.b, far = b.far, frames = b.kept.size(), notes = b.notes.size()}])
		var L: Array[Image] = []; var next := 0; t0 = Time.get_ticks_msec(); var slow := 0.0
		while g.state == "over" and L.size() < 40:
			var q := Time.get_ticks_usec(); await get_tree().process_frame; var took := (Time.get_ticks_usec() - q) / 1000.0
			if Time.get_ticks_msec() - t0 < next: slow = maxf(slow, took); continue
			next += 220; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if a.has("full"): im.save_png("%s/again%s_%02d.png" % [a.out, k, L.size()])
			im.resize(480, 300, Image.INTERPOLATE_BILINEAR); L.append(im)
		b = g.replay.best; print("AGAIN shown: %s, slowest frame %.1f ms, time scale %.2f" % [{} if b.is_empty() else {worth = b.worth, a = b.a, verb = b.verb, b = b.b, far = b.far, shots = g.replay._shots.map(func(s: Dictionary) -> String: return s.how)}, slow, Engine.time_scale])
		var o := Image.create(480 * 4, 300 * ceili(L.size() / 4.0), false, Image.FORMAT_RGB8); for i in L.size(): o.blit_rect(L[i], Rect2i(0, 0, 480, 300), Vector2i(i % 4 * 480, i / 4 * 300))
		o.save_png("%s/again%s.png" % [a.out, k]); var t1 := Time.get_ticks_msec(); while g.state == "over": await get_tree().process_frame
		t1 = Time.get_ticks_msec(); while g.state != "live" and Time.get_ticks_msec() - t1 < 30000: await get_tree().process_frame
		print("AGAIN next round: %s, mine %s, pilot %s" % [g.state, g.robots.map(func(r: Robot) -> bool: return r.mine), g.player.pilot.process_mode]); m.to_menu(); await get_tree().process_frame
	get_tree().quit()
