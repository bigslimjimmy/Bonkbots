extends Node
## Dev only: hand to hand as seen out of one's own eyes: every stance, guard and blow in one picture. dev/eyes.sh OUTDIR [--map=6] [--with=sword|hammer] [--kind=anthro|xeno] [--only=stand,ward,blows] [--big]
func _ready() -> void: go.call_deferred()
func go() -> void:
	var m := get_parent(); var a := {map = "6", out = ".", with = "sword", kind = "anthro", only = "stand,ward,blows"}; for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("=", true, 1); a[q[0]] = q[1] if q.size() > 1 else "1"
	Game.data.set.melee_view = 1; Game.data.kind = a.kind
	m.start({mode = 1, bots = 1, minutes = 9, rounds = 1, cap = 0, diff = 0, map = int(a.map), mallet = 2, arms = 2 if a.with == "sword" else 1}, true); while m.game == null or m.game.state != "live": await get_tree().process_frame
	var g: Match = m.game; var p := g.player; var v: Robot = g.robots[1]; var L := p.pilot; var d := p.duel; g._sky = 1e9; for r: Robot in g.robots: r.brain = null; r.protect_t = 999.0
	for i in 30: await get_tree().process_frame
	v.global_position = p.global_position - p.aim_basis.z * 2.7; v.aim_basis = p.aim_basis * Basis(Vector3.UP, PI); for i in 20: await get_tree().process_frame
	L._lock(v); L._pen_t = -1e9; for i in 30: await get_tree().process_frame
	p.set_physics_process(false); v.set_physics_process(false); var shots: Array[Image] = []; var names := []
	var snap := func(n: String) -> void: await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); names.append(n); im.save_png("%s/%s_%s.png" % [a.out, a.with, n] if a.has("big") else "%s/last.png" % a.out); im.resize(640, 400, Image.INTERPOLATE_LANCZOS); shots.append(im)
	var hold := func(act: int, line: int, k := 24) -> void: for i in k: d.act = act; d.t = 1.0; d.line = line; await get_tree().process_frame
	if "stand" in a.only: for l: int in [Duel.MID, Duel.HIGH, Duel.LEFT, Duel.RIGHT, Duel.LOW]: await hold.call(Duel.IDLE, l, 40); await snap.call("stand%d" % l)
	if "ward" in a.only: for l: int in [Duel.MID, Duel.HIGH, Duel.LEFT, Duel.RIGHT, Duel.LOW]: await hold.call(Duel.GUARD, l, 40); await snap.call("ward%d" % l)
	if "blows" in a.only:
		for e: Array in [[Duel.SLASH, Duel.RIGHT], [Duel.BACKSLASH, Duel.LEFT], [Duel.CHOP, Duel.HIGH], [Duel.SWEEP, Duel.LOW], [Duel.HEW, Duel.RIGHT], [Duel.HEWBACK, Duel.LEFT], [Duel.HEAVY, Duel.HIGH], [Duel.RISE, Duel.LOW], [Duel.POKE, Duel.MID]]:
			await hold.call(Duel.IDLE, e[1], 30)
			if e[0] in Duel.HEAVIES: for i in 40: p.wind = i / 40.0; await hold.call(Duel.WIND, e[1], 1)
			var w := Duel.row(d.table(), e[0]); d.tall = float(Duel.level(e[0])); var t := 0.0; var at := [0.5, 0.86, 1.0, 1.15, 1.45]; var i := 0
			while i < 5: t += 1.0 / 90.0; d.act = e[0]; d.t = t; d.line = e[1]; await get_tree().process_frame; var k := t / float(w.up) if t < float(w.up) else 1.0 + (t - float(w.up)) / float(w.down); if k >= at[i]: await snap.call("blow%d_%d" % [e[0], i]); i += 1
			p.wind = 0.0
	var rows := ceili(shots.size() / 5.0); var o := Image.create(640 * 5, 400 * rows, false, Image.FORMAT_RGB8); for i in shots.size(): o.blit_rect(shots[i], Rect2i(0, 0, 640, 400), Vector2i(i % 5 * 640, i / 5 * 400))
	o.save_png("%s/eyes_%s_%s.png" % [a.out, a.kind, a.with]); print("EYES ", a.out, " ", names); get_tree().quit()
