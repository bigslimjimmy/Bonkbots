extends Node
## Dev only: godot --headless --path . -- --walk --sandbox --map=N   runs a robot off every spawn point in 8 directions; "snag" = stopped with nothing in front of it
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := {}
	for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("="); a[q[0]] = q[1] if q.size() > 1 else "1"
	var m := get_parent(); m.start({mode = 1, bots = 15, minutes = 60, rounds = 1, cap = 0, diff = 1, map = int(a.get("map", "1")), mallet = 1})
	for i in 10: await get_tree().physics_frame
	var g: Match = m.game; g.clock = 0.01
	for i in 6: await get_tree().physics_frame
	var rs: Array = g.robots.filter(func(r): return r.pilot == null)
	for r: Robot in g.robots: r.died.connect(func(_a = null, _b = null, _c = null, _d = null): print("RESULT DIED ", r.global_position, " ", r.velocity)) if r.has_signal("died") else 0
	for r: Robot in g.robots: r.brain = null; r.collision_layer = 0; r.collision_mask = 1
	var jobs: Array = []
	for s: Dictionary in g.arena.spawns:
		for d in 8: jobs.append([s, d * TAU / 8.0])
	var count := {runs = 0, clear = 0, wall = 0, snag = 0, fell = 0}; var shown := 0; var air := 0; var steps := 0
	while jobs.size() > 0:
		var now: Array = []
		for r: Robot in rs:
			if jobs.is_empty(): break
			var j: Array = jobs.pop_back(); r.alive = true; r.spawn(j[0]); r.protect_t = 999.0
			r.aim_basis = Arena.frame(Vector3.ZERO, r.up, j[1]).basis.orthonormalized(); r.traits = {}; now.append([r, j])
		for i in 20: await get_tree().physics_frame
		var still := {}
		for i in 70:
			for n: Array in now: n[0].mv = Vector2(0, 1); n[0].sprint = true
			await get_tree().physics_frame
			for n: Array in now:
				var r: Robot = n[0]
				if not r.alive: continue
				steps += 1; air += int(not r.on_floor)
				if i > 12 and r.velocity.length() < 0.8: still[r] = still.get(r, 0) + 1
		for n: Array in now:
			var r: Robot = n[0]; count.runs += 1
			if not r.alive: count.fell += 1; continue
			if still.get(r, 0) < 8: count.clear += 1; continue
			var f := -r.aim_basis.z; var hit := false
			for h: float in [0.3, 0.7, 1.2, 1.7]:
				for s: float in [-0.35, 0.0, 0.35]:
					var o: Vector3 = r.global_position + r.up * h + r.aim_basis.x * s; var k := r._ray(o, o + f * 1.3)
					if k and absf(k.normal.dot(r.up)) < 0.6: hit = true
			if hit: count.wall += 1
			else:
				count.snag += 1; shown += 1
				for i in r.get_slide_collision_count():
					var c := r.get_slide_collision(i); if c.get_normal().dot(r.up) < 0.9: var sh: Object = c.get_collider_shape(); print("RESULT BY ", c.get_position(), " shape ", (sh.shape.size if sh and sh.shape is BoxShape3D else sh.shape if sh else null), " at ", (sh.global_transform if sh else null))
				if shown < 6: print("RESULT SNAG at ", r.global_position, " floor ", r.on_floor, " v ", r.velocity, " hits ", range(r.get_slide_collision_count()).map(func(i): return [r.get_slide_collision(i).get_normal().dot(r.up), (r.get_slide_collision(i).get_position() - r.global_position).dot(r.up)]))
	print("RESULT WALK ", g.arena.cfg.id, " ", count, " airborne ", snappedf(100.0 * air / maxi(1, steps), 0.1), "%"); get_tree().quit()
