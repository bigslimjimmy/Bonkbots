extends Node
## Dev only: twelve robots, and a player who never stands still. Counts every frame from the first one on, and says where the slow ones were and what they
## were busy with. godot --path . -- --sandbox --stress --map=N [--secs=60] [--bots=11] [--mode=1] [--mallet=1] [--free: no limit, to see how much is left] [--view=chase] [--who: whose _process it was, see who.gd] [--still: see still.gd] [--lull: gravity is out at the first heavy weapon place all the time, and the player stays there]
## Every ten seconds the player is somewhere else on the map, looks all the way round once, runs as far as it can for a while, then fights.
class Watch extends Node: # one before everybody else and one after
	var boss: Node; var last := false
	func _process(_d: float) -> void:
		if last: boss.p_proc = Time.get_ticks_usec() - boss.p0; boss.mark("scripts, every frame"); boss.done(); boss._mark_at = Time.get_ticks_usec()
		else: boss.p0 = Time.get_ticks_usec(); boss.mark("the physics step, moved nodes, smoothing" if boss._mark_tick else "nothing due")
	func _physics_process(_d: float) -> void:
		if last: boss.p_phys += Time.get_ticks_usec() - boss.q0; boss.steps += 1; boss.mark("scripts, every tick"); boss._mark_tick = true
		else: boss.q0 = Time.get_ticks_usec(); boss.mark("before a tick")
const Still := preload("res://dev/chip.gd")
var _chip := Still.chip()
var opt := {map = "1", secs = "60", bots = "11", mode = "1", mallet = "1", arms = "0", start = "0", diff = "2", free = false, seed = "3", tell = "8", cuts = false, who = false, taught = false, still = false, moments = "10", only = "", same = "", flip = "", lull = false, rows = "", spin = false, parts = false}
var g: Match; var p0 := 0; var q0 := 0; var p_proc := 0; var p_phys := 0; var steps := 0
var t := 0.0; var prev := 0; var rows := []; var pipes := 0; var kills := 0; var ev := 0.0; var hop := 0; var goal := Vector3.ZERO; var vp: RID; var vsync_wait := 0

## --parts: where the main thread is between the fixed points of a frame, in ms on average, counted as time on the processor, so that waiting doesn't count.
var _mark_at := 0; var _mark_cpu := 0; var _mark_tick := false; var _marks := {}; var _mark_n := 0
func mark(what: String) -> void:
	if not opt.parts or g == null or not is_instance_valid(g) or g.state != "live": return
	var now := Time.get_ticks_usec(); var cpu := _busy(); var m: Array = _marks.get_or_add(what, [0, 0])
	if _mark_at > 0: m[0] += now - _mark_at; m[1] += cpu - _mark_cpu
	_mark_at = now; _mark_cpu = cpu
	if what.begins_with("scripts, every frame"): _mark_n += 1; _mark_tick = false
func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(func() -> void: mark("read-outs drawn anew, moved nodes")); RenderingServer.frame_post_draw.connect(func() -> void: mark("culling, recording, handing over"))
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("="); if opt.has(p[0]): opt[p[0]] = p[1] if p.size() > 1 else true
	seed(int(opt.seed)); vp = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	if opt.free: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	for s: int in [-1, 1]: var w := Watch.new(); w.boss = self; w.last = s > 0; w.process_priority = s * 100000; w.process_physics_priority = s * 100000; w.process_mode = PROCESS_MODE_ALWAYS; add_child(w)
	process_physics_priority = 5000
	if opt.taught: get_tree().node_added.connect(func(n: Node) -> void: if n is GeometryInstance3D or n is Light3D or n is CanvasItem: _news[0].append(n))
	if opt.who: add_child(load("res://dev/who.gd").new())
	if opt.still: var q: Node = load("res://dev/still.gd").new(); q.boss = self; add_child(q)
	get_parent().start.call_deferred({mode = int(opt.mode), bots = int(opt.bots), diff = int(opt.diff), map = int(opt.map), rounds = 1, minutes = 60.0, cap = 0, mallet = int(opt.mallet), arms = int(opt.arms), start = int(opt.start)}, true)

## --cuts: switches one thing off at a time, three seconds each, four times round, and prints how long the main thread is at work per frame without it.
var cut := -1; var undo := Callable(); var cost := {}; var busy0 := 0; var n0 := 0; var fr := 0; var cut_t := 0.0
func _busy() -> int: return int(FileAccess.open("/proc/self/schedstat", FileAccess.READ).get_line().get_slice(" ", 0)) # ns on the processor
func _cuts(dt: float) -> void:
	fr += 1; cut_t -= dt; if cut_t > 0.0: return
	var K := CUTS
	if cut >= 0 and n0 > 0: cost.get_or_add(K[cut % K.size()], []).append((_busy() - busy0) * 0.000001 / maxi(1, fr))
	if n0 == 0 and cut >= 0: n0 = 1; busy0 = _busy(); fr = 0; cut_t = 2.6; return # settled: now count
	if undo.is_valid(): undo.call()
	cut += 1; n0 = 0; fr = 0; cut_t = 0.5
	if cut >= K.size() * 4:
		var base: float = cost["all on"].reduce(func(a: float, x: float) -> float: return a + x, 0.0) / 4.0
		for k: String in K: var v: float = cost[k].reduce(func(a: float, x: float) -> float: return a + x, 0.0) / 4.0; print("STRESS CUT %-28s main thread %.2f ms (%+.2f)   %s" % [k, v, v - base, " ".join(cost[k].map(func(x: float) -> String: return "%.1f" % x))])
		get_tree().quit(); return
	undo = _off(K[cut % K.size()])

const CUTS := ["all on", "the read-outs", "glass, feed and rim too", "occlusion", "smoothing between ticks", "sun shadows", "lamps", "the arena", "robots' bodies", "robots at all", "pickups", "lines and rail"]
func _hide(L: Array, on: bool) -> void: for n: Variant in L: if is_instance_valid(n): n.visible = on
func _halt(L: Array, on: bool) -> void: for n: Variant in L: if is_instance_valid(n): n.process_mode = PROCESS_MODE_INHERIT if on else PROCESS_MODE_DISABLED
func _off(k: String) -> Callable: # and how to put it back
	var m := get_parent(); var A := g.arena; var L := []
	match k:
		"the read-outs": L = [m.hud]
		"glass, feed and rim too": L = [m.glass, m.feed, m.rim]
		"lamps": L = A.find_children("*", "OmniLight3D", true, false)
		"the arena": L = [A]
		"robots' bodies": L = g.robots
		"pickups": L = g.pickups.map(func(q: Dictionary) -> Node: return q.node)
		"occlusion": get_viewport().use_occlusion_culling = false; return func() -> void: get_viewport().use_occlusion_culling = true
		"smoothing between ticks": get_tree().physics_interpolation = false; return func() -> void: get_tree().physics_interpolation = true
		"sun shadows": A.sun.shadow_enabled = false; return func() -> void: A.sun.shadow_enabled = true
		"robots at all": L = g.robots.duplicate(); _halt(L, false); return _halt.bind(L, true)
		"lines and rail": L = A.get_children().filter(func(x: Node) -> bool: return x is Overhead or x is AssemblyLine); _halt(L, false); return _halt.bind(L, true)
	_hide(L, false); return _hide.bind(L, true)

func _pipes() -> int: # things the graphics card had to be taught on the spot
	var n := 0
	for k: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]: n += RenderingServer.get_rendering_info(k)
	return n

func done() -> void: # the last thing in every frame
	var now := Time.get_ticks_usec(); var dt := now - prev; prev = now; g = get_parent().game
	if g == null or g.state in ["loading"] or g.arena == null: p_phys = 0; steps = 0; pipes = _pipes(); return
	if g.state == "live": t += dt * 0.000001
	if opt.lull and g.state == "live" and g.arena.get("lull") and g.arena.lull.plan.size() != 1: g.arena.lull.plan = [[5.0, float(opt.secs) + 30.0, 0, 3.2]]
	if opt.still: p_phys = 0; steps = 0; return
	if opt.cuts and t > 4.0: _cuts(dt * 0.000001); return
	var k := 0; for r: Robot in g.robots: k += r.deaths
	if k != kills: kills = k; ev = 0.5
	ev -= dt * 0.000001; var np := _pipes()
	rows.append([dt * 0.001, RenderingServer.viewport_get_measured_render_time_gpu(vp), p_phys * 0.001, p_proc * 0.001, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), steps, np - pipes, t, g.player.global_position, ev > 0.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), g.state, Still.ghz(_chip) * 1000.0 if opt.rows else 0.0])
	var kinds := [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION].map(func(k: int) -> int: return RenderingServer.get_rendering_info(k))
	if opt.taught and t > 0.0 and kinds != _kinds: print("STRESS TAUGHT at t=%.2f, frame %.0f ms, drawing %.0f: read-outs %d, mesh %d, surface %d, drawn %d, made faster %d" % ([t, dt * 0.001, rows[-1][4]] + range(5).map(func(i: int) -> int: return kinds[i] - _kinds[i]))); _seen_now(true)
	elif opt.taught: _seen_now(false)
	_kinds = kinds
	if opt.taught and np > pipes: _taught(np - pipes, dt * 0.001, rows[-1][4])
	pipes = np; p_phys = 0; steps = 0; _news.push_front([]); _news.resize(mini(_news.size(), 5))
	if t >= float(opt.secs): _tell(); get_tree().quit()

func _physics_process(_dt: float) -> void:
	if g == null or not is_instance_valid(g) or g.state != "live" or g.player.brain == null: return
	var r := g.player; var k := int(t / 10.0); var u := fmod(t, 10.0); r.protect_t = maxf(r.protect_t, 0.2) if u < 4.0 else r.protect_t
	if k != hop and r.alive:
		hop = k; var s: Dictionary = g.arena.spawns[(k * 7) % g.arena.spawns.size()]; r.global_position = s.pos + s.up * 0.3; r.velocity = Vector3.ZERO; r.up = s.up; r.reset_physics_interpolation(); var far := -1.0
		for q: Dictionary in g.arena.spawns: var d: float = q.pos.distance_to(r.global_position); if d > far and d < 160.0: far = d; goal = q.pos
		if opt.lull and g.arena.get("lull"): var c: Vector3 = g.arena.lull.spots[0]; var w := Vector3.FORWARD.rotated(Vector3.UP, k * 2.4) * 9.0; r.global_position = c + w; r.global_position.y = g.arena.height(c.x + w.x, c.z + w.z) + 0.5; goal = c - w; r.reset_physics_interpolation()
	if not r.alive: return
	if u < 0.8: r.aim_basis = r.aim_basis.rotated(r.up, TAU / 48.0).orthonormalized()
	elif u < 5.0 and hop > 0: r.brain._scan = 0.5; r.brain.target = null; r.brain.visible_ = false; r.brain._lost = 99.0; r.brain.goal = goal; r.brain.goal_t = 5.0

func _q(i: int, k: float, L: Array) -> float: var v := L.map(func(x: Array) -> float: return x[i]); v.sort(); return v[mini(v.size() - 1, int(v.size() * k))]
func _tell() -> void:
	if opt.lull and g.arena.get("lull"): print("STRESS    pull left where the player is: %.2f, %.0f m from the middle of the place" % [g.arena.lull.k(g.player.global_position), g.arena.lull.spots[0].distance_to(g.player.global_position)])
	var L := rows.slice(3); var n := L.size(); var sum := 0.0; for x: Array in L: sum += x[0]
	if opt.rows: # every frame as a line of a table: ms, graphics, tick, scripts, drawing, ticks, draws, MHz
		var f := FileAccess.open(opt.rows, FileAccess.WRITE); for x: Array in L: f.store_line("%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%.0f" % [x[0], x[1], x[2], x[3], x[4], x[5], x[10], x[12]])
	var over := func(ms: float, M: Array) -> int: return M.filter(func(x: Array) -> bool: return x[0] > ms).size()
	var early: Array = L.filter(func(x: Array) -> bool: return x[7] < 6.0); var late: Array = L.filter(func(x: Array) -> bool: return x[7] >= 6.0)
	print("STRESS %-2s %-12s %5.1f fps  frame p50 %.1f p95 %.1f p99 %.1f worst %.0f | over 20/30/50 ms: first seconds %d/%d/%d, after %d/%d/%d of %d" % [opt.map, g.arena.cfg.id, 1000.0 * n / sum, _q(0, 0.5, L), _q(0, 0.95, L), _q(0, 0.99, L), _q(0, 1.0, L), over.call(20.0, early), over.call(30.0, early), over.call(50.0, early), over.call(20.0, late), over.call(30.0, late), over.call(50.0, late), late.size()])
	print("STRESS    p50/p95/p99  gpu %.1f/%.1f/%.1f  tick %.1f/%.1f/%.1f  scripts %.1f/%.1f/%.1f  drawing (cpu) %.1f/%.1f/%.1f  draws %d/%d  learnt on the spot %d" % [_q(1, 0.5, L), _q(1, 0.95, L), _q(1, 0.99, L), _q(2, 0.5, L), _q(2, 0.95, L), _q(2, 0.99, L), _q(3, 0.5, L), _q(3, 0.95, L), _q(3, 0.99, L), _q(4, 0.5, L), _q(4, 0.95, L), _q(4, 0.99, L), int(_q(10, 0.5, L)), int(_q(10, 0.99, L)), rows[-1][6] + L.reduce(func(s: int, x: Array) -> int: return s + int(x[6]), 0)])
	var bad := range(1, n - 3).filter(func(i: int) -> bool: return L[i][0] > 20.0); bad.sort_custom(func(a: int, b: int) -> bool: return L[a][0] > L[b][0])
	for i: int in bad.slice(0, int(opt.tell)): var x: Array = L[i]; print("STRESS      %.0f ms at t=%.1f %s  gpu %.1f..%.1f  tick %.1f (%d)  scripts %.1f  drawing %.1f  learnt %d%s  draws %d  at %s" % [x[0], x[7], x[11], x[1], maxf(L[i + 1][1], maxf(L[i + 2][1], L[i + 3][1])), x[2], x[5], x[3], x[4], x[6], "  somebody just died" if x[9] else "", x[10], Vector3i(x[8])])
	for k: String in _marks: print("STRESS PART %-44s %5.2f ms, of that at work %5.2f" % [k, _marks[k][0] * 0.001 / _mark_n, _marks[k][1] * 0.000001 / _mark_n])
	if opt.free: print("STRESS    without a limit: %.0f fps on average, %.0f at the worst one in a hundred" % [1000.0 * n / sum, 1000.0 / _q(0, 0.99, L)])

## --taught: what had just come into the picture when the graphics card had to be taught something in the middle of a match. Run it with an empty shader cache:
## MESA_SHADER_CACHE_DIR=$(mktemp -d) XDG_DATA_HOME=$(mktemp -d) ...
var _news := [[]]; var _kinds := [0, 0, 0, 0, 0]; var _vis := {}
var _vis_n := 0
func _seen_now(tell: bool) -> void: # what shows for the first time, in the picture or only in a shadow: kind of node, material, form of the mesh, mirrored or not, see-through or not
	var c := get_viewport().get_camera_3d(); if c == null: return
	_vis_n += 1; var F := c.get_frustum()
	for x: VisualInstance3D in get_tree().root.find_children("*", "VisualInstance3D", true, false):
		if not x.is_visible_in_tree(): continue
		var b := x.global_transform * x.get_aabb(); var inside := true
		for p: Plane in F: if p.distance_to(b.get_support(-p.normal)) > 0.0: inside = false; break
		var me: Mesh = x.mesh if x is MeshInstance3D else (x.multimesh.mesh if x is MultiMeshInstance3D and x.multimesh else null)
		for k in maxi(1, me.get_surface_count() if me else 0):
			var m: Material = x.material_override if x is GeometryInstance3D else null; if m == null and me and me.get_surface_count(): m = x.get_active_material(k) if x is MeshInstance3D else me.surface_get_material(k)
			var s := "%s %s form %x kind %d%s%s%s%s%s" % [x.get_class().left(5), m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else (m.get_class() if m else "-"), me.surface_get_format(k) if me is ArrayMesh and me.get_surface_count() else 0, me.surface_get_primitive_type(k) if me is ArrayMesh and me.get_surface_count() else -1, " mirrored" if x.global_basis.determinant() < 0.0 else "", " seethrough" if x is GeometryInstance3D and x.transparency > 0.0 else "", " over" if x is GeometryInstance3D and x.material_overlay else "", " next" if m and m.next_pass else "", " seen" if inside else (" shadow" if x is GeometryInstance3D and x.cast_shadow != 0 else "")]
			if not _vis.has(s): _vis[s] = [_vis_n, str(x.get_path()).right(90), me.resource_path.get_file() if me else ""]
	if tell:
		for s: String in _vis: if _vis[s][0] > _vis_n - 8: print("STRESS TAUGHT     first shown %d frames ago: %s   %s %s" % [_vis_n - _vis[s][0], s, _vis[s][1], _vis[s][2]])
func _taught(n: int, ms: float, cpu: float) -> void:
	var what := {}
	for f in _news.size():
		for x: Variant in _news[f]:
			if not is_instance_valid(x): continue
			var m: Material = null; if x is GeometryInstance3D: m = x.material_override; if m == null and x is MeshInstance3D and x.mesh and x.mesh.get_surface_count(): m = x.get_active_material(0)
			var s := "%s/%s" % [x.get_class(), (m.shader.resource_path.get_file() if m is ShaderMaterial and m.shader else (m.get_class() if m else "-"))]; if x is MeshInstance3D and x.mesh: s += "/" + x.mesh.resource_path.get_file()
			s = "%d frames ago: %s" % [f, s]; what[s] = what.get(s, 0) + 1
	print("STRESS TAUGHT %d at t=%.2f, frame %.0f ms, drawing %.0f ms  %s" % [n, t, ms, cpu, what])
