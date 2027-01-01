extends Node
## Dev only: the read-outs against a flat backdrop, every layout in every state, always the same, so that two versions can be laid over each other.
## godot --path . -- --sandbox --readouts --to=FOLDER [--than=FOLDER: says how many points differ from the pictures there]
var opt := {to = "", than = "", map = "1", cost = false}
const LOOKS := ["rig", "arcs", "tube", "grown"]
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("="); if opt.has(p[0]): opt[p[0]] = p[1] if p.size() > 1 else true
	process_mode = PROCESS_MODE_ALWAYS; DirAccess.make_dir_recursive_absolute(opt.to); seed(5); go.call_deferred()

func go() -> void:
	var m := get_parent(); m.start({mode = 1, bots = 11, diff = 2, map = int(opt.map), rounds = 3, minutes = 5.0, cap = 25, mallet = 1}, true)
	while m.game == null or m.game.state != "intro": await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	get_tree().paused = true; var g: Match = m.game; var h: Hud = m.hud; var r := g.player; m.set_process(false); g.visible = false; m.feed.visible = false; m.rim.visible = false; m.glass.material = null; m.glass.process_mode = PROCESS_MODE_ALWAYS
	for l: Node in get_tree().root.find_children("*", "CanvasLayer", true, false): if l != m.layer: l.visible = false
	h.set_process(false); h.set_physics_process(false); RenderingServer.set_default_clear_color(Color("39434d")); g.arena.sun.visible = false; for w: Node in m.find_children("*", "WorldEnvironment", true, false): w.environment = null
	for o: Robot in g.robots: o.up = Vector3.UP; o.global_transform = Transform3D(Basis(), Vector3(0, 60, 0)); o.reset_physics_interpolation() # always in the same place, or names and marks stand somewhere else each time
	r.aim_basis = Basis(Vector3.UP, 0.3); var heavy: Array = g.get_heavies(); for i in heavy.size(): heavy[i].global_position = r.global_position + Vector3(12 + i * 9, 0, 7 - i * 11)
	for o: Robot in g.robots: o.global_position = r.global_position + Vector3.RIGHT.rotated(Vector3.UP, o.idx * 1.1) * (6.0 + o.idx * 3.0); o.alive = true; o.fired_t = 0.0; o.kills = (o.idx * 5) % 7; o.deaths = o.idx % 4
	r.global_position += Vector3(1, 0, 2); r.pilot.cam.global_transform = Transform3D(r.aim_basis, r.global_position + Vector3.UP * 1.6); g.watching = 123456.0; g.team_kills = [7, 12]; g.team_wins = [1, 0]; var foes: Array = g.robots.filter(func(o: Robot) -> bool: return r.enemy_of(o)); var gun: Dictionary = r.slots.main.duplicate(true); var bad := 0
	if opt.cost: await _cost(h, g, r); get_tree().quit(); return
	for look: String in LOOKS:
		r.build.kind = "xeno" if look == "grown" else "anthro"; Game.data.set.hud = look if look != "grown" else "rig"
		for s: String in ["intro", "well", "low", "wrecked", "reload", "busy", "rifle", "scope", "sighted", "thermal", "mallet", "ffa", "dead", "board", "over", "loading"]:
			g.state = {"intro": "intro", "over": "over", "loading": "loading"}.get(s, "live"); g.clock = 3.2 if s == "intro" else (7.4 if s == "low" else 187.3); g.toasts.clear(); g.feed.clear(); h._log.clear(); h._was = {}; h._met = {}; h.board = s == "board"; g.ffa = s == "ffa"; g.mallet = s == "mallet"; r.alive = s != "dead"; r.slots.main = gun.duplicate(true); r.cur = "mallet" if s == "mallet" else "main"
			r.hull = r.hull_max; r.shield = r.shield_max; r.band = r.band_max; r.reload_t = 0.0; r.stun_t = 0.0; r.sd_used = false; r.sd_hold = 0.0; r.light_t = 0.0; r.boost_t = 0.0; r.over_t = 0.0; r.jump_t = 0.0; r.lost = -1; r.mun = 2; h.wear = 0.0; h.hit = 0.0; r.pilot.hurts.clear(); r.pilot.marker.t = 0.0; r.respawn_t = 0.0; h._range = 41.7; r.near = {}; r.hurt_t = 99.0; r.duel.servo = r.duel.most(); r.duel.foe = null; h._servo = 0.0; h._age = 21.0
			h._process(0.0); for e: Array in h._log: e[2] = 0.31
			match s:
				"intro": h._age = 1.4
				"low": r.hull = r.hull_max * 0.22; r.shield = 0.0; r.slots.main.mag = 3; r.band = 20.0; h.say("SHIELD DOWN", h.P.hot); h.say("HULL BREACH // 22%", h.P.hot); h._log[1][2] = 0.12; h._log[0][2] = 4.1; h._age = 21.1; r.near = {kind = "missile"}
				"wrecked": r.hull = r.hull_max * 0.41; r.shield = r.shield_max * 0.63; h.wear = 0.8; h.hit = 0.4; r.stun_t = 1.0; r.lost = 1; r.pilot.hurts.append({dir = Vector3(1, 0, 0.4), t = 0.7}); r.sd_hold = 0.4
				"reload": r.reload_t = r.weapon().reload * 0.4; r.slots.main.mag = 0; r.mun = 0; r.pilot.marker = {t = 0.2, zone = "head", dead = true, plate = 0}; r.sd_used = true
				"busy": r.light_t = 6.0; r.boost_t = 4.0; r.over_t = 2.0; r.jump_t = 7.0; h._met = {foes[0]: 1.0, foes[1]: 3.0}; g.toast("+100 XP", "SHOW-OFF", 2.0, Color("ffd166")); g.feed.append_array([{a = r.callsign, at = r.team, verb = "scrapped", b = foes[0].callsign, bt = foes[0].team, own = false, mine = true, t = 5.0}, {a = "", at = -1, verb = "got lost in space", b = foes[1].callsign, bt = foes[1].team, own = true, mine = false, t = 0.6}])
				"mallet": r.duel.servo = r.duel.most() * 0.6; r.duel.foe = foes[0]; h._servo = 1.0
				"rifle", "sighted": r.slots.main.merge({id = "rifle", mag = 21, res = 90, make = "", sight = "holo"}, true)
				"scope": r.slots.main.merge({id = "sniper", mag = 4, res = 12, make = "", sight = "scope"}, true)
				"thermal": r.slots.main.merge({id = "thermal", mag = 60, res = 0, make = ""}, true); r.wind = 0.6
				"dead": r.respawn_t = 2.2; r.nemesis = foes[0]
			r.pilot._ads = 1.0 if s in ["scope", "sighted"] else 0.0; if s != "thermal": r.wind = 0.0
			for i in 4: h._process(0.0); await get_tree().process_frame
			await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var f := "%s_%s.png" % [look, s]; im.save_png(String(opt.to).path_join(f))
			if opt.than != "": bad += _than(im, String(opt.than).path_join(f), f)
	print("READOUTS %d pictures in %s%s" % [LOOKS.size() * 16, opt.to, "" if opt.than == "" else ", %d of them differ" % bad]); get_tree().quit()

func _than(a: Image, path: String, f: String) -> int:
	var b := Image.load_from_file(path); b.convert(Image.FORMAT_RGB8); var A := a.get_data(); var B := b.get_data(); if A == B: return 0
	var n := 0; var top := 0; var lo := Vector2i(9999, 9999); var hi := Vector2i.ZERO; var W := a.get_width()
	for i in range(0, A.size(), 3): var d := maxi(absi(A[i] - B[i]), maxi(absi(A[i + 1] - B[i + 1]), absi(A[i + 2] - B[i + 2]))); if d > 6: n += 1; top = maxi(top, d); var q := Vector2i((i / 3) % W, (i / 3) / W); lo = lo.min(q); hi = hi.max(q)
	if n: print("READOUTS %-18s %6d points differ, by up to %d, between %s and %s" % [f, n, top, lo, hi])
	return 1 if n else 0

## --cost: how long the main thread is busy with them per frame, all in all and without each of the panes. Nothing else is drawn meanwhile.
func _busy() -> int: return int(FileAccess.open("/proc/self/schedstat", FileAccess.READ).get_line().get_slice(" ", 0))
func _run(h: Hud, going: bool, what := Callable()) -> float:
	for i in 20: await get_tree().process_frame
	var a := _busy()
	for i in 240:
		if going: h._process(0.016)
		if what.is_valid(): what.call()
		await get_tree().process_frame
	return (_busy() - a) / 240.0 * 0.000001
func _cost(h: Hud, g: Match, r: Robot) -> void:
	g.state = "live"; g.clock = 200.0; r.alive = true; h.set_process(false); h._process(0.0); r.hull = 100.0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var base := 0.0
	for turn in 3:
		h.visible = false; base = await _run(h, false); h.visible = true; print("READOUTS nothing %.2f   drawn once and kept %+.2f   as in a match %+.2f" % [base, await _run(h, false) - base, await _run(h, true) - base])
	var c := h.chart.position; var jobs := {"_process": h._process.bind(0.0), "_watch": h._watch.bind(r, 0.0), "_keep": h._keep.bind(0.0), "_top_key": h._top_key.bind(r), "_status_key": h._status_key.bind(r), "_ammo_key": h._ammo_key.bind(r), "_cross_key": h._cross_key.bind(r, r.pilot), "_chart": h._chart.bind(c, r), "_names": h._names.bind(r, -1), "get_heavies": g.get_heavies, "_pane": h._pane.bind("rings", true, 0.0, [h.look, h.P.line]), "_heading": h._heading.bind(Vector3.FORWARD, r)}
	for k: String in jobs: var t := Time.get_ticks_usec(); for i in 200: jobs[k].call(); if i == 199: print("READOUTS   %-12s %.3f ms" % [k, (Time.get_ticks_usec() - t) / 200000.0])
	var drawn := {}; for k: String in h._panes: h._panes[k].draw.connect(func() -> void: drawn[k] = drawn.get(k, 0) + 1)
	await _run(h, true); print("READOUTS   drawn again in 240 frames: ", drawn)
	var all: float = await _run(h, false); var spin := func() -> void: h._age += 0.016; h._turns.sweep.rotation = h._age
	var few := func() -> void: for k: String in h._small: for q: Hud in h._small[k]: q.position += Vector2(0.01, 0)
	print("READOUTS   more than kept: middle drawn anew %+.2f, sweep turning %+.2f, small things moving %+.2f, deciding %+.2f, all of it %+.2f" % [await _run(h, false, h.queue_redraw) - all, await _run(h, false, spin) - all, await _run(h, false, few) - all, await _run(h, false, h._keep.bind(0.0)) - all, await _run(h, true) - all])
	for k: String in h._panes: h._panes[k].visible = false; print("READOUTS   kept, without %-8s %+.2f" % [k, await _run(h, false) - all]); h._panes[k].visible = true
	h.chart.visible = false; print("READOUTS   kept, without the chart %+.2f" % (await _run(h, false) - all))
