extends Node
## Dev only: the opening of a round (src/broadcast.gd), one picture every quarter of a second, as a sheet. dev/opening.sh OUTDIR [--maps=6,9] [--kind=xeno] [--mallet] [--full] [--stills [--clean]]
func _ready() -> void: go.call_deferred()
func go() -> void:
	var m := get_parent(); var a := {maps = "6", out = "."}; for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	if a.has("kind"): Game.data.kind = a.kind
	if a.has("clean"): Game.data.set.crt = false
	for k: String in str(a.maps).split(","):
		m.start({mode = 1, bots = 3, minutes = 5, rounds = 3, cap = 0, diff = 1, map = int(k), mallet = 2 if a.has("mallet") else 0}); while m.game == null or m.game.state != "intro": await get_tree().process_frame
		if a.has("stills"): # the two shots at full size, nothing else
			for e: Array in [["wide", 1.3], ["hero", 2.75], ["eyes", 4.6]]:
				while m.game.state == "intro" and Match.INTRO - m.game.clock < float(e[1]): await get_tree().process_frame
				if a.has("clean"):
					await get_tree().process_frame
					for n: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false): # nothing but the world, in the colours of the picture feed
						if not n.is_ancestor_of(m.feed): n.visible = false
						else: for c: Node in n.get_children(): if c is CanvasItem and c != m.feed and not c.is_ancestor_of(m.feed): c.visible = false
					await get_tree().process_frame
				await RenderingServer.frame_post_draw; var pic := get_viewport().get_texture().get_image(); pic.convert(Image.FORMAT_RGB8); pic.save_png("%s/%s_%s.png" % [a.out, k, e[0]])
			print("OPENING %s" % m.game.arena.cfg.id); m.to_menu(); await get_tree().process_frame; continue
		var t0 := Time.get_ticks_usec(); var g: Match = m.game; var L: Array[Image] = []; var next := 0.10; while not m.air.on and g.state == "intro": await get_tree().process_frame
		var slow := 0.0; var n := 0
		while g.state == "intro" and L.size() < 20:
			var t: float = Match.INTRO - g.clock; var q := Time.get_ticks_usec(); await get_tree().process_frame; slow = maxf(slow, (Time.get_ticks_usec() - q) / 1000.0); n += 1
			if t < next: continue
			next += 0.25; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if a.has("full"): im.save_png("%s/open%s_%02d.png" % [a.out, k, L.size()])
			im.resize(480, 300, Image.INTERPOLATE_BILINEAR); L.append(im)
		var o := Image.create(480 * 4, 300 * ceili(L.size() / 4.0), false, Image.FORMAT_RGB8); for i in L.size(): o.blit_rect(L[i], Rect2i(0, 0, 480, 300), Vector2i(i % 4 * 480, i / 4 * 300))
		o.save_png("%s/open%s.png" % [a.out, k]); print("OPENING %s: %d pictures, %d frames, %d ms" % [g.arena.cfg.id, L.size(), n, (Time.get_ticks_usec() - t0) / 1000]); m.to_menu(); await get_tree().process_frame
	get_tree().quit()
