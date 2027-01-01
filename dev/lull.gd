extends Node
## Dev only: a place where gravity gives out (src/lull.gd), from the side, and a robot jumping in it. dev/lull.sh OUTDIR [--maps=6,9]
func _process(_dt: float) -> void: # after the game itself has put them back
	var m := get_parent(); if m.game and is_instance_valid(m.glass) and not "--glass" in OS.get_cmdline_user_args(): m.glass.hide()
func _ready() -> void: go.call_deferred()
func go() -> void:
	var m := get_parent(); var a := {maps = "6", out = "."}; for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	for k: String in str(a.maps).split(","):
		m.start({mode = 1, bots = int(a.get("bots", "1")), minutes = 4, rounds = 1, cap = 0, diff = 0, map = int(k), mallet = 0}, true); while m.game == null or m.game.state != "live": await get_tree().process_frame
		var g: Match = m.game; var L := g.arena.lull; if L == null: print("LULL none on ", k); m.to_menu(); await get_tree().process_frame; continue
		print("LULL %s: %d places, %s" % [g.arena.cfg.id, L.spots.size(), L.plan.map(func(e: Array) -> String: return "%.0f+%.0f@%d" % [e[0], e[1], e[2]])])
		var n := int(a.get("spot", "0")) % L.spots.size(); var t0 := L.age + 4.0; L.plan = [[t0, 8.0, n, 3.2]]; var c: Vector3 = L.spots[n]; var p := g.player
		p.alive = true; p.brain = null; p.mv = Vector2.ZERO; p.fire = false; p.protect_t = 99.0; var stand := Vector3.ZERO
		for i in 40: stand = L._ground(c + Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (5.0 + i * 0.1)); if stand.y > float(g.arena.cfg.get("water", -99.0)) and not L._inside(stand, 0.8): break
		p.global_position = stand + Vector3.UP * 0.2; p.velocity = Vector3.ZERO; p.pilot._go_out(true); p.rig.visible = true; p.pilot.process_mode = Node.PROCESS_MODE_DISABLED
		var cam := Camera3D.new(); add_child(cam); cam.fov = 62.0; cam.far = 9000.0; var best := -99.0; var to := Vector3.ZERO # a side with the sun and a view
		for i in 24:
			for far: float in [13.0, 17.0, 21.0]:
				var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 24.0); var at := c + d * far; at.y = maxf(L._top(at).y + 1.9, c.y + 1.2); var s := 0.5 * d.dot(g.arena.sun.global_basis.z) if g.arena.sun else 0.0
				for q: Vector3 in [stand + Vector3.UP, stand + Vector3.UP * 6.0, c + Vector3.UP * 5.0, c + d.cross(Vector3.UP) * 8.0 + Vector3.UP, c - d.cross(Vector3.UP) * 8.0 + Vector3.UP, c - d * 8.0 + Vector3.UP * 2.5, c - d * 60.0 + Vector3.UP * 22.0]: if g.arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, q, 1)): s -= 1.0
				if s > best: best = s; to = at
		cam.look_at_from_position(to, c + Vector3.UP * 3.6); cam.current = true; var shots := [-1.0, 0.8, 2.2, 4.0, 6.0, 7.8, 8.25, 8.5, 9.2, 11.0]; var i := 0; var I: Array[Image] = []; var top := 0.0; var y0 := 0.0; var worst := 0.0; var hop := 0
		while i < shots.size():
			var q := Time.get_ticks_usec(); await get_tree().process_frame; worst = maxf(worst, (Time.get_ticks_usec() - q) / 1000.0 if get_tree().get_frame() % 2 else 0.0); var s := L.age - t0; cam.current = true
			if p.on_floor and ((hop == 0 and s > -2.6) or (hop == 1 and s > 1.2)): 
				if hop == 1: print("LULL jump before: %.1f m" % top)
				hop += 1; y0 = p.global_position.y; p.jump = true; top = 0.0
			elif not p.on_floor: p.jump = false
			top = maxf(top, p.global_position.y - y0)
			if a.has("log") and get_tree().get_frame() % 10 == 0: print("  %.2f k %.2f y %.2f v %.2f %s %s" % [s, L.k(p.global_position), p.global_position.y - y0, p.velocity.y, p.on_floor, p.global_position])
			if s >= shots[i]: i += 1; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/lull%s_%d.png" % [a.out, k, i]); im.resize(640, 400, Image.INTERPOLATE_BILINEAR); I.append(im)
		print("LULL jump in it: %.1f m" % top)
		var o := Image.create(1280, 400 * ceili(I.size() / 2.0), false, Image.FORMAT_RGB8); for j in I.size(): o.blit_rect(I[j], Rect2i(0, 0, 640, 400), Vector2i(j % 2 * 640, j / 2 * 400))
		o.save_png("%s/lull%s.png" % [a.out, k]); cam.queue_free(); m.to_menu(); await get_tree().process_frame
	get_tree().quit()
