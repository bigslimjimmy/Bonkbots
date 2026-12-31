extends Node
## Dev only: what stands in the way. godot --headless --path . -- --test --probe --map=12 --at=x,y,z --go=x,z   puts a robot there, lets it run that way and lists what is ahead at every height.
func run(t: Node, m: Node) -> void:
	var a := {}; for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("="); a[q[0]] = q[1] if q.size() > 1 else "1"
	m.start({mode = 1, bots = 1, minutes = 60, rounds = 1, cap = 0, diff = 1, map = int(a.get("map", "1")), mallet = 0}); await t.ready_(m); var g: Match = m.game; var p := g.player; g.robots[1].brain = null; if g.state != "live": g.begin_play()
	p.pilot.set_process(false); var c := (a.at as String).split_floats(","); var w := (a.go as String).split_floats(","); var f := Vector3(w[0], 0, w[1]).normalized(); p.traits = {}
	p.spawn({pos = Vector3(c[0], c[1], c[2]) + Vector3.UP * 0.02, up = Vector3.UP, yaw = 0.0}); p.aim_basis = Basis.looking_at(f, Vector3.UP); p.protect_t = 999.0; await t.ticks(10)
	for i in 40:
		p.mv = Vector2(0, 1); await t.ticks(1)
		if i % 4 == 0 or i > 34: print("RESULT at ", p.global_position.snapped(Vector3.ONE * 0.001), " v ", p.velocity.snapped(Vector3.ONE * 0.01), " floor ", p.on_floor, " climb ", snappedf(p._climb, 0.01), " heavy ", snappedf(p._heavy, 0.01), " hits ", range(p.get_slide_collision_count()).map(func(k: int) -> Array: return [p.get_slide_collision(k).get_normal().snapped(Vector3.ONE * 0.01), (p.get_slide_collision(k).get_position() - p.global_position).snapped(Vector3.ONE * 0.01)]))
	for h in range(0, 24):
		for s: float in [-0.4, 0.0, 0.4]:
			var o := p.global_position + Vector3.UP * (0.03 + h * 0.1) + f.cross(Vector3.UP) * s; var k := p._ray(o, o + f * 1.2)
			if k: print("RESULT height %.2f side %.1f: %.2f m ahead, faces %s, %s" % [0.03 + h * 0.1, s, o.distance_to(k.position), k.normal, k.collider.name])
	var K := KinematicCollision3D.new(); print("RESULT test_move ", p.test_move(p.global_transform, f * 0.15, K), " ", K.get_normal(), " ", K.get_position() - p.global_position, " lifted ", p.test_move(p.global_transform.translated(Vector3.UP * 0.5), f * 0.15))
