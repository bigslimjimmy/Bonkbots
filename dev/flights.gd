extends Node
## Dev only: what flying from one planetoid to the next feels like, in numbers. Every launch pad once, then throws from anywhere.
## With a window and --pics=DIR: one flight from pad --pad=N instead, a picture every quarter of a second.
## godot --headless --fixed-fps 60 --path . -- --sandbox --flights [--maps=1,5] [--throws=60] [--view=1]
var opt := {maps = "1,5", throws = "60", view = "0", loud = "0", pics = "", pad = "0", mallet = "1"}

func _ready() -> void:
	process_physics_priority = 60
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("="); if opt.has(p[0]) and p.size() > 1: opt[p[0]] = p[1]
	_run.call_deferred()

func _run() -> void:
	for m in str(opt.maps).split(","):
		seed(int(m)); get_parent().start({mode = 1, bots = 1, diff = 1, map = int(m), rounds = 1, minutes = 60.0, cap = 0, mallet = int(opt.mallet)}, true); Game.data.set.gun_view = int(opt.view)
		var g: Match = get_parent().game; while g.state != "live": await get_tree().physics_frame
		g.robots[1].brain = null; g.player.brain = null; var a := g.arena; var l := []
		if opt.pics != "": var q: Dictionary = a.pads[int(opt.pad)]; await _fly(g, q.pos - q.up * 0.1, q.up, q.vel, -1); get_tree().quit(); return
		for p: Dictionary in a.pads: l.append(await _fly(g, p.pos - p.up * 0.1, p.up, p.vel, a.body_at(p.pos + p.vel * 1.2) if a.kind == "belt" else -1))
		_tell(Defs.MAPS[int(m) - 1].id + " pads", l); l = []
		for i in int(opt.throws):
			var s: Dictionary = a.spawns.pick_random(); var u: Vector3 = s.up; var way := (u + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).limit_length(1.0) * 0.7).normalized(); l.append(await _fly(g, s.pos, u, way * randf_range(12.0, 24.0), -1))
		_tell(Defs.MAPS[int(m) - 1].id + " throws, same body", l.filter(func(x: Dictionary) -> bool: return x.from == x.body)); _tell(Defs.MAPS[int(m) - 1].id + " throws, another body", l.filter(func(x: Dictionary) -> bool: return x.from != x.body))
	get_tree().quit()

func _fly(g: Match, at: Vector3, up: Vector3, v: Vector3, to: int) -> Dictionary:
	var p := g.player; var L := p.pilot; var on := func(q: Vector3) -> int: return g.arena.body_at(q) if g.arena.kind == "belt" else int(signf(q.x) + 2 * signf(q.y))
	p.spawn({pos = at + up * 0.3, up = up, yaw = randf() * TAU}); if opt.pics != "": p.pitch = 0.25
	p.protect_t = 99.0; p._padcool = 99.0; await get_tree().physics_frame
	p.velocity = v; p.on_floor = false; p._flung = true; p.global_position = at + up * 0.4; p.reset_physics_interpolation()
	var o := {from = on.call(at), t = 0.0, body = -1, ok = false, tilt = 0.0, hit = 0.0, spin = 0.0, jerk = 0.0, sway = 0.0, eye = 0.0, touch = 0.0}
	var b := L.cam.global_basis.orthonormalized(); var gaze := -b.z; var w := Vector3.ZERO; var e := L.cam.global_position; var ev := v; var free := true
	while o.t < 9.0:
		var fall := p.velocity; await get_tree().physics_frame; o.t += 1.0 / 60.0; p.protect_t = 9.0; p._padcool = 9.0
		if not p.alive: break
		if opt.pics != "" and int(o.t * 60.0 + 0.5) % 15 == 1: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/m%s_%02d.png" % [opt.pics, opt.maps, int(o.t * 4.0)])
		var n := L.cam.global_basis.orthonormalized(); var q := (n * b.transposed()).get_rotation_quaternion(); var ang := q.get_angle(); if ang > PI: ang -= TAU
		var nw := (q.get_axis() * ang * 60.0) if absf(ang) > 0.0001 else Vector3.ZERO; b = n
		if o.t > 0.1 and not p.on_floor: o.spin = maxf(o.spin, nw.length()); o.jerk = maxf(o.jerk, (nw - w).length() * 60.0); o.sway = maxf(o.sway, gaze.angle_to(-n.z))
		w = nw; var ne := L.cam.global_position; var nev := (ne - e) * 60.0; if o.t > 0.1 and not p.on_floor: o.eye = maxf(o.eye, (nev - ev).length()); 
		ev = nev; e = ne
		if free and p.get_slide_collision_count() > 0 and o.t > 0.15: free = false; o.touch = o.t; o.hit = fall.length(); o.tilt = p.up.angle_to(-g.arena.gravity_at(p.global_position, on.call(p.global_position)).normalized())
		if p.on_floor and o.t > 0.25: break
	o.body = on.call(p.global_position); o.ok = p.on_floor and p.alive and (to < 0 or o.body == to); o.late = o.t - o.touch if not free else 0.0
	if opt.loud == "1": print("FLIGHT ", o)
	return o

func _tell(what: String, l: Array) -> void:
	if l.is_empty(): return
	var f := func(k: String, deg := false) -> String:
		var x := l.map(func(o: Dictionary) -> float: return o[k]); x.sort(); var u := 180.0 / PI if deg else 1.0; return "%s %.2f / %.2f / %.2f" % [k, x[x.size() / 2] * u, x[int(x.size() * 0.9)] * u, x[-1] * u]
	print("FLIGHTS %-34s %3d  arrived %d" % [what, l.size(), l.filter(func(o: Dictionary) -> bool: return o.ok).size()])
	for k: String in ["t", "hit", "tilt", "late", "spin", "jerk", "sway", "eye"]: print("        ", f.call(k, k in ["tilt", "spin", "sway", "jerk"]))
