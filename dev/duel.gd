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
