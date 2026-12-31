extends Node
## Dev only: measures the bot tiers, so that the table in Defs.TIERS can be tuned to something you can feel.
## godot --headless --fixed-fps 60 --path . -- --sandbox --duel [--rounds=40] [--map=7] [--guns=coil,pulse]
## First every tier shoots at a robot that dodges but never shoots back, then neighbouring tiers fight each other.
func _ready() -> void: process_physics_priority = -50; _run.call_deferred()
var g: Match; var dummy: Robot; var bot: Robot; var t := 0.0; var phase := ""; var hits := 0; var shots := 0; var first := -1.0; var was_mag := 0; var hp := 0.0; var strafe := 1.0; var st := 0.0
func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.split("=")[1]
	return d
func _run() -> void:
	var n := int(arg("rounds", "30")); var map := int(arg("map", "2"))
	get_parent().start({mode = 1, bots = 1, diff = 0, map = map, rounds = 1, minutes = 60.0, cap = 0, mallet = 1}, false); g = get_parent().game
	while g.state != "live": await get_tree().physics_frame
	dummy = g.player; bot = g.robots[1]; dummy.pilot.set_process(false); g.set_physics_process(false); dummy.traits = {}; bot.traits = {}
	if "--mallets" in OS.get_cmdline_user_args(): await _mallets(n); return
	for gun: String in arg("guns", "rifle,smg,sniper").split(","):
		for s in Defs.TIERS.size():
			var ttk := []; var acc := 0.0; var react := []; var never := 0
			for k in n:
				var d: float = [9.0, 16.0, 26.0][k % 3]; _place(s, gun, d); phase = "dummy"
				while t < 25.0 and dummy.alive: await get_tree().physics_frame
				if dummy.alive: never += 1
				else: ttk.append(t)
				if first >= 0.0: react.append(first)
				acc += float(hits) / maxf(1, shots); phase = ""
			ttk.sort(); react.sort()
			print("DUEL %-7s %-9s first shot %.2f s   accuracy %2.0f %%   median kill %5.2f s   gave up %d of %d" % [gun, Defs.DIFFS[s], react[react.size() / 2] if react.size() else 99.0, acc / n * 100.0, ttk[ttk.size() / 2] if ttk.size() else 99.0, never, n])
	dummy.brain = null; phase = "fight"
	for s in Defs.TIERS.size() - 1:
		var w := [0, 0]
		for k in n:
			_place(s, "rifle", 18.0); dummy.brain = Bot.new(dummy, s + 1); dummy.brain.reset(); t = 0.0
			while t < 40.0 and dummy.alive and bot.alive: await get_tree().physics_frame
			if dummy.alive != bot.alive: w[int(dummy.alive)] += 1
		print("DUEL %s v %s: %d to %d" % [Defs.DIFFS[s + 1], Defs.DIFFS[s], w[1], w[0]])
	get_tree().quit()
## --mallets: hand to hand. Every tier against somebody who only hammers the button, somebody who guards and answers, and the tier above.
var style := ""; var seen_ := -1; var tally := {}
func _mallets(n: int) -> void:
	g.mallet = true; for r: Robot in [bot, dummy]: r.game.mallet = true
	for who: String in arg("who", "mash,guard,parry,tier,draw").split(","):
		for s in Defs.TIERS.size():
			if who == "tier" and s == Defs.TIERS.size() - 1: continue
			var w := [0, 0]; var long := []; tally = {}
			for k in n:
				_place(s, "rifle", 7.0); for r: Robot in [bot, dummy]: r.cur = "mallet"; r.duel.reset()
				bot.brain.target = dummy; dummy.brain = null; style = who; if who == "tier": dummy.brain = Bot.new(dummy, s + 1); dummy.brain.reset(); style = ""
				t = 0.0; phase = "fight"
				while t < 60.0 and dummy.alive and bot.alive: await get_tree().physics_frame; _hands()
				if dummy.alive != bot.alive: w[int(dummy.alive)] += 1; long.append(t)
			long.sort(); print("HANDS %-9s v %-6s  bot wins %2d of %d   median %4.1f s   %s" % [Defs.DIFFS[s], who, w[0], n, long[long.size() / 2] if long.size() else 60.0, tally])
	get_tree().quit()
## The stand-in for a player.
func _hands() -> void:
	for r: Robot in [bot, dummy]: # what each of them did
		var a := r.duel.act; if a != r.get_meta("was", 0): r.set_meta("was", a); var k := ("bot " if r == bot else "you ") + String({Duel.PARRY: "parry", Duel.BLOCK: "block", Duel.DODGE: "dodge", Duel.REEL: "reel", Duel.HEAVY: "heavy", Duel.RIPOSTE: "finish", Duel.CHOP: "chop", Duel.POKE: "thrust", Duel.HEW: "hew", Duel.HEWBACK: "hew", Duel.RISE: "rise", Duel.SWEEP: "sweep"}.get(a, "")); if not k.ends_with(" "): tally[k] = tally.get(k, 0) + 1
	if style == "" or not dummy.alive or not bot.alive: return
	var d := dummy.duel; var e := bot.duel; var to := bot.chest() - dummy.chest(); var gap := to.length(); d.foe = bot
	var l := dummy.aim_basis.inverse() * to; if d.loose(): dummy.look(clampf(atan2(-l.x, -l.z), -0.18, 0.18), 0.0)
	dummy.mv = Vector2(0, 1.0 if gap > 2.2 else 0.0); d.guard = false
	if style == "draw": # draws every blow anew, holds its guard where the other blade is two times in three, and thrusts past one that is held to a side
		if hot_(e) and gap < 4.5:
			if e.serial != seen_: seen_ = e.serial; dummy.set_meta("where", (d.arrives(bot, e.act, e.height()) + [Duel.MID])[0] if randf() < 0.66 else Duel.MID); dummy.set_meta("late", randf_range(0.10, 0.22))
			dummy.set_meta("late", float(dummy.get_meta("late")) - 1.0 / 60.0); if float(dummy.get_meta("late")) <= 0.0: d.line = dummy.get_meta("where"); d.guard = true
		elif e.open() and gap < 3.6: d.light = true
		elif gap < 3.2 and randf() < 0.06 and d.loose():
			d.line = randi_range(Duel.HIGH, Duel.RIGHT)
			if e.guarding() and e.line != Duel.MID: d.poke = true
			else: d.light = true
		return
	if style == "mash": d.light = gap < 3.4 and Engine.get_physics_frames() % 9 == 0; return
	if e.open() and gap < 3.6: d.light = true; return
	var hot := e.striking() and e.due() > 0.0
	if style == "guard": d.guard = gap < 5.0 and d.act in [Duel.IDLE, Duel.GUARD, Duel.BLOCK] and d.servo > 25.0; if (e.act == Duel.CLASH or (e.striking() and e.due() < -0.05)) and gap < 3.4: d.guard = false; d.light = true
	if style == "parry": # reads the glint, gets it right two times in three
		if hot and e.serial != seen_ and e.due() < 0.14 and gap < 4.5: seen_ = e.serial; dummy.set_meta("go", 0.10 if randf() < 0.66 else 0.0)
		var h: float = dummy.get_meta("go", 0.0); if h > 0.0: d.guard = true; dummy.set_meta("go", h - 1.0 / 60.0)
		elif not hot and gap < 3.2 and randf() < 0.02: d.light = true

func hot_(e: Duel) -> bool: return e.striking() and e.due() > 0.0
func _place(s: int, gun: String, d: float) -> void:
	for q in 200:
		var a: Dictionary = g.arena.random_spot(); var b: Dictionary = a.duplicate(); var yaw := randf() * TAU; b.pos = a.pos + Vector3(sin(yaw), 0, cos(yaw)) * d
		if bot.is_inside_tree() and bot._ray(a.pos + Vector3.UP * 1.5, b.pos + Vector3.UP * 1.5): continue
		var hit := bot._ray(b.pos + Vector3.UP * 3.0, b.pos - Vector3.UP * 3.0); if not hit: continue
		b.pos = hit.position + Vector3.UP * 0.1; bot.loadout.main = gun; dummy.loadout.main = gun; bot.spawn(a); dummy.spawn(b); break
	var to := dummy.global_position - bot.global_position; var y := atan2(-to.x, -to.z) + randf_range(-0.6, 0.6); bot.aim_basis = Basis(Vector3.UP, y); dummy.aim_basis = Basis(Vector3.UP, y + PI); bot.protect_t = 0.0; dummy.protect_t = 0.0; bot.mun = 0; dummy.mun = 0
	bot.brain = Bot.new(bot, s); bot.brain.reset(); t = 0.0; hits = 0; shots = 0; first = -1.0; was_mag = bot.slots.main.mag; hp = dummy.hull + dummy.shield
func _physics_process(dt: float) -> void:
	if g == null or phase == "": return
	t += dt; if phase == "fight": return
	var now := dummy.hull + dummy.shield; if now < hp - 0.5: hits += 1
	hp = now
	if bot.slots.main.mag < was_mag: shots += was_mag - bot.slots.main.mag; if first < 0.0: first = t
	was_mag = bot.slots.main.mag; bot.slots.main.res = 99
	st -= dt; if st <= 0.0: st = randf_range(0.35, 1.1); strafe = -strafe; dummy.jump = randf() < 0.15
	dummy.mv = Vector2(strafe, 0.0); dummy.set_physics_process(true)
