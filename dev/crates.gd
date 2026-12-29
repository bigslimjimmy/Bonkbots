extends Node
## Dev only: supply crates. Counts the places in every arena where one can come down, and with --shots=DIR photographs one of each kind there.
## godot --headless --path . -- --sandbox --crates [--map=N] [--shots=DIR] [--make=anthro|xeno] [--spot=0]
var a := {}
var g: Match
func _ready() -> void:
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("="); a[p[0]] = p[1] if p.size() > 1 else "1"
	_run.call_deferred()
func _run() -> void:
	for m: int in ([int(a.map)] if a.has("map") else range(1, Defs.MAPS.size() + 1)):
		seed(4); get_parent().start({mode = 1, bots = int(a.get("bots", "0")), diff = 0, map = m, rounds = 1, minutes = 60.0, cap = 0, mallet = 1}, true); g = get_parent().game; g._sky = 1e9
		while g.state != "live": await get_tree().physics_frame
		var good := []; var why := {}
		for k: String in ["item_spots", "spawns"]:
			var n := 0; for s: Dictionary in g.arena.get(k): if g._open(s): n += 1; good.append(s)
			why[k] = "%d of %d" % [n, g.arena.get(k).size()]
		var over := []; for s: Dictionary in good: over.append(g._clear(s))
		over.sort(); print("CRATES map %2d %-18s %s   open above: %s" % [m, Defs.MAPS[m - 1].name, why, "%.0f to %.0f m" % [over[0], over[-1]] if over else "-"])
		if a.has("cost"):
			for k: String in ["anthro", "xeno", "anthro"]:
				print("COST ---- " + k); g.drop_in({}, k); for i in 200: await get_tree().physics_frame
		if a.has("shots") and good: await _shoot(m, good)
	get_tree().quit()
func _shoot(m: int, good: Array) -> void:
	var cam := Camera3D.new(); add_child(cam); cam.fov = 60.0; g.player.pilot.set_process(false)
	var hud: CanvasItem = get_parent().find_children("*", "Hud", true, false)[0]; hud.visible = false
	for make: String in ([a.make] if a.has("make") else ["anthro", "xeno"]):
		var s: Dictionary = good[int(a.get("spot", "0")) % good.size()]; g.drop_in(s, make); var c: Crate = g.pickups[-1].node; var B := c.global_basis; var P := c.global_position; cam.make_current()
		cam.global_transform = Transform3D(Basis.looking_at(-B.z * 0.9 + B.y * 0.25 + B.x * 0.3, B.y), P + B.z * 12.0 - B.x * 4.0 + B.y * 1.6)
		for w: Array in [[1.6, "fall"], [Crate.DOWN + 0.12, "hit"]]:
			while c.t < w[0]: await get_tree().process_frame
			await _snap("%s_%d_%s_%s" % [a.get("name", "c"), m, make, w[1]])
		for w: Array in [[4.0, "near", Vector3(-0.7, 1.5, 3.1)], [4.2, "side", Vector3(3.2, 1.3, 1.5)], [4.4, "far", Vector3(-5.0, 1.7, 13.0)]]:
			while c.t < w[0]: await get_tree().process_frame
			var e: Vector3 = P + B * w[2]; cam.global_transform = Transform3D(Basis.looking_at(P + B.y * (0.75 if w[1] != "far" else 1.6) - e, B.y), e); for i in 6: await get_tree().process_frame
			await _snap("%s_%d_%s_%s" % [a.get("name", "c"), m, make, w[1]])
		var r := g.player; hud.visible = true; g.player.pilot.set_process(true); r.pilot.cam.make_current()
		for k in 20: r.global_position = P + B * Vector3(-3.5, 0.3, 9.0); r.velocity = Vector3.ZERO; r.aim_basis = Basis.looking_at(P + B.y * 1.4 - r.global_position - B.y * 1.7, B.y); await get_tree().process_frame
		await _snap("%s_%d_%s_eyes" % [a.get("name", "c"), m, make]); hud.visible = false; g.player.pilot.set_process(false)
		g.pickups = g.pickups.filter(func(q: Dictionary) -> bool: return q.kind != "drop"); c.queue_free(); await get_tree().process_frame
	cam.queue_free()
func _snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.shots, n])
