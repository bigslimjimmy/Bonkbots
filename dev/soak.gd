extends Node
## Dev only: tries to break the arenas. Robots are thrown as high as the game can throw them, run into every edge at full
## speed, and (with --cruel) put at absurd or broken positions. Nothing may freeze, end up outside, or stop being a number.
## godot --headless --fixed-fps 60 --path . -- --sandbox --soak [--map=N] [--secs=60] [--cruel] [--seed=1] [--calm]
## --calm leaves them alone and counts where they go, how often they get stuck and how many they bonk.
var g: Match
var opt := {map = "0", secs = "60", seed = "1", cruel = false, calm = false}
var worst := 0.0; var worst_at := ""; var t := 0.0; var last := 0; var bad := 0; var voids := 0; var top := 0.0; var far := 0.0; var n := 0
var stage := ""
var was_dead := {}
var high := {}; var since := {}; var stuck := {}; var falls := 0 # --calm: seconds spent at each height, where each was last seen to move

func _ready() -> void:
	process_priority = -100; process_physics_priority = -100
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("="); if opt.has(p[0]): opt[p[0]] = p[1] if p.size() > 1 else true
	seed(int(opt.seed))
	if "--nettest" in OS.get_cmdline_user_args(): return # both Decks of a hosted match torture their own robots
	_run.call_deferred()

func _run() -> void:
	var maps: Array = range(1, Defs.MAPS.size() + 1) if int(opt.map) == 0 else [int(opt.map)]; var failed := 0
	for m: int in maps:
		get_parent().start({mode = 1, bots = 9, diff = 2, map = m, rounds = 1, minutes = 60.0, cap = 0, mallet = 1}, true)
		g = get_parent().game; t = 0.0; worst = 0.0; bad = 0; voids = 0; top = 0.0; far = 0.0; was_dead.clear()
		while g.state != "live": await get_tree().physics_frame
		last = Time.get_ticks_usec()
		while t < float(opt.secs): await get_tree().physics_frame
		print("SOAK map %d %-18s %s  worst tick %.0f ms (%s)  highest %.0f m  furthest %.0f m  lost to the void %d" % [m, Defs.MAPS[m - 1].name, "ok" if bad == 0 else "%d PROBLEMS" % bad, worst, worst_at, top, far, voids]); failed += bad
		if opt.calm: _tell()
		g = null
	print("SOAK %s" % ("PASS" if failed == 0 else "FAIL")); get_tree().quit(0 if failed == 0 else 1)

func say(s: String) -> void: bad += 1; if bad < 12: print("  !! t=%.1f %s [%s]" % [t, s, stage])

func _physics_process(dt: float) -> void:
	if "--nettest" in OS.get_cmdline_user_args(): var was := g; g = get_tree().current_scene.game; if g != was: last = Time.get_ticks_usec(); t = 0.0
	if g == null or not is_instance_valid(g) or g.state != "live": last = Time.get_ticks_usec(); return
	var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now
	if ms > worst and t > 0.5: worst = ms; worst_at = stage
	if ms > 400.0 and t > 0.5: say("a tick took %.0f ms" % ms)
	t += dt; n += 1; stage = ""
	for r: Robot in g.robots:
		var p: Vector3 = r.global_position
		if not p.is_finite() or not r.velocity.is_finite() or not r.aim_basis.is_finite(): say("%s is not a number: at %s going %s" % [r.callsign, p, r.velocity]); r.global_position = Vector3(0, 20, 0); r.velocity = Vector3.ZERO; r.aim_basis = Basis(); r.up = Vector3.UP; continue
		if r.alive: top = maxf(top, p.y); far = maxf(far, maxf(absf(p.x), absf(p.z)))
		if was_dead.get(r, true) == false and not r.alive and r.nemesis == null: voids += 1
		was_dead[r] = not r.alive
		if opt.calm: _watch(r, dt); continue
		if not r.alive or not r.mine: continue
		if p.length() > 4000.0: say("%s got to %s" % [r.callsign, p])
		if (n + r.idx * 37) % 150 == 0: _torture(r)
		if r.get_meta("jet", 0) > n: r.jump_t = 1.0; r.jump_held = true; r.jump = true
		if r.get_meta("run", 0) > n:
			var out: Vector3 = r.get_meta("out"); r.mv = Vector2(0, 1); r.sprint = true; var flat: Vector3 = out - r.up * out.dot(r.up)
			if flat.length() > 0.1: var f: Vector3 = flat.normalized(); r.aim_basis = Basis(f.cross(r.up), r.up, -f).orthonormalized()
			var h: Vector3 = r.velocity - r.up * r.velocity.dot(r.up); if h.length() < 20.0 and n % 20 == 0: r.velocity += f_or(flat) * 24.0

func _watch(r: Robot, dt: float) -> void:
	if not r.alive: since.erase(r); return
	var k := int(floorf((r.global_position.y + 0.5) / 4.5)); high[k] = high.get(k, 0.0) + dt; var s: Array = since.get(r, [r.global_position, 0.0]); s[1] += dt
	if r.global_position.distance_to(s[0]) > 1.2 or r.mv.length() < 0.3: s = [r.global_position, 0.0]
	if s[1] > 2.5: var at := Vector3i((r.global_position / 2.0).round()) * 2; stuck[at] = stuck.get(at, 0) + 1; s[1] = 0.0
	since[r] = s
func _tell() -> void:
	var ks := high.keys(); ks.sort(); var sum := 0.0; for k in ks: sum += high[k]
	print("CALM where: %s" % "  ".join(ks.map(func(k: int) -> String: return "%d: %.0f%%" % [k, high[k] * 100.0 / sum]))); var places := stuck.keys(); places.sort_custom(func(x, y): return stuck[x] > stuck[y]); var n_ := 0; for p in places: n_ += stuck[p]
	print("CALM stuck %d times in %.0f robot minutes: %s" % [n_, sum / 60.0, places.slice(0, 14).map(func(p): return "%s x%d" % [p, stuck[p]])]); print("CALM bonks: %d" % g.robots.reduce(func(q: int, r: Robot) -> int: return q + int(r.get("kills") if r.get("kills") != null else 0), 0)); high.clear(); stuck.clear(); since.clear()

func f_or(v: Vector3) -> Vector3: return v.normalized() if v.length() > 0.01 else Vector3.ZERO

func _torture(r: Robot) -> void:
	var a := randf() * TAU; var out: Vector3 = Vector3(cos(a), 0, sin(a)) if randf() < 0.5 else [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK, Vector3(1, 0, 1), Vector3(-1, 0, 1)].pick_random()
	r.set_meta("out", out); r.protect_t = 3.0; var k := randi() % (12 if opt.cruel else 7)
	stage = ["up and out", "straight up", "jet to the ceiling", "sprint to the edge", "explosions at the edge", "dash off", "corner dive", "far out", "very high", "not a number", "endless speed", "inside the edge wall"][k]
	var l := g.arena.limit
	match k:
		0: r.on_floor = false; r.velocity = (r.up * 60.0 + out * 40.0); r.set_meta("run", n + 400)
		1: r.on_floor = false; r.velocity = r.up * 70.0; r.set_meta("jet", n + 300)
		2: r.set_meta("jet", n + 700); r.set_meta("run", n + 700)
		3: r.set_meta("run", n + 500)
		4: r.set_meta("run", n + 300); for i in 4: g.explode(r.chest() - out * 1.0 - r.up, 12.0, 10.0, null, "soak", 1.0)
		5: r.band = 100.0; r.mv = Vector2(0, 1); r.tactic = 0; r.use_tactic(); r.shove(out * 60.0 + r.up * 30.0)
		6: r.velocity = Vector3(signf(out.x), 0.6, signf(out.z)).normalized() * 70.0; r.on_floor = false; r.set_meta("run", n + 500)
		7: r.global_position = out * l * 0.99 + Vector3.UP * 200.0; r.velocity = out * 70.0
		8: r.global_position += Vector3.UP * [500.0, 5000.0, 1e6, 1e12].pick_random()
		9: r.velocity = Vector3(NAN, 1, 0)
		10: r.shove(out * 1e20)
		11: r.global_position = out * (l - 30.0) + Vector3.UP * randf_range(-5.0, 60.0); r.velocity = -out * 70.0
