extends Node
## Dev only: does the camera behind the robot ever get into a wall, or behind one? godot --headless --path . -- --test --lens --map=8 [--gun] [--secs=40]
## A robot runs off every spawn point in turn and looks about wildly, half of the time locked on to somebody who circles it.
func run(t: Node, m: Node) -> void:
	var a := {}; for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("="); a[q[0]] = q[1] if q.size() > 1 else "1"
	m.start({mode = 1, bots = 1, minutes = 60, rounds = 1, cap = 0, diff = 1, map = int(a.get("map", "1")), mallet = 0 if a.has("gun") else 2}); await t.ready_(m); var g: Match = m.game; var p := g.player; var v: Robot = g.robots[1]; v.brain = null; if g.state != "live": g.begin_play()
	if a.has("gun"): Game.data.set.gun_view = 1
	var L := p.pilot; L.set_process(false); p.traits = {}; var S := p.get_world_3d().direct_space_state; var dice := RandomNumberGenerator.new(); dice.seed = 4
	var ball := SphereShape3D.new(); ball.radius = 0.09; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.collision_mask = 1
	var n := {looks = 0, inside = 0, behind = 0, close = 0}; var worst := []; var turn := 0.0; var nod := 0.0; var jump := 0.0; var was := Vector3.ZERO; var jumps := 0
	for i in int(float(a.get("secs", "40")) * 60.0):
		if i % 120 == 0 or not p.alive:
			var s: Dictionary = g.arena.spawns[dice.randi() % g.arena.spawns.size()]; p.alive = true; p.spawn(s); p.protect_t = 999.0; v.alive = true; v.spawn(s); v.protect_t = 999.0; v.collision_layer = 0; was = Vector3.ZERO
			p.aim_basis = Arena.frame(Vector3.ZERO, p.up, dice.randf() * TAU).basis.orthonormalized(); L.view = p.aim_basis; p.duel.foe = v if (i / 120) % 2 and not a.has("gun") else null
		if i % 20 == 0: turn = dice.randf_range(-4.5, 4.5); nod = dice.randf_range(-1.1, 0.7)
		p.mv = Vector2(0.3 * signf(turn), 1); p.jump = i % 47 == 0
		if a.has("gun"): p.look(turn / 60.0, (nod - p.pitch) * 0.1)
		elif p.duel.foe == null: L.view = (L.view * Basis(p.up * 0.0 + Vector3.UP, turn / 60.0)).orthonormalized(); L.tilt = lerpf(L.tilt, nod, 0.1); p.aim_basis = L.view
		v.global_position = p.global_position + p.aim_basis * (Vector3(cos(i * 0.05), 0.0, sin(i * 0.05)) * 3.0)
		await t.ticks(1); if not p.alive: continue
		if a.has("gun"): L._place_over(1.0 / 60.0, p.global_transform)
		else: L._place_out(1.0 / 60.0, p.global_transform)
		var c := L.cam.global_position; n.looks += 1; q.transform = Transform3D(Basis(), c); var mid := p.global_position + p.up * 1.0
		if S.intersect_shape(q, 1).size(): n.inside += 1; worst.append(["in", c.snapped(Vector3.ONE * 0.1), mid.snapped(Vector3.ONE * 0.1)])
		var h := S.intersect_ray(PhysicsRayQueryParameters3D.create(mid, c, 1)); if h: n.behind += 1; worst.append(["behind", c.snapped(Vector3.ONE * 0.1), mid.snapped(Vector3.ONE * 0.1), snappedf(c.distance_to(h.position), 0.01)])
		n.close += int(c.distance_to(mid) < 1.0)
	print("RESULT LENS %s %s inside %.2f%% behind %.2f%% closer than a metre %.1f%% of %d  %s" % [g.arena.cfg.id, "gun" if a.has("gun") else "melee", 100.0 * n.inside / n.looks, 100.0 * n.behind / n.looks, 100.0 * n.close / n.looks, n.looks, worst.slice(0, 4)])
