extends Node
## Dev only: which gun, or how many upgrades, wins? Bots of one skill fight each other with what they are given, and it is counted who falls.
## godot --headless --fixed-fps 60 --path . -- --sandbox --trial --kits=rifle,shotgun,sniper,lmg,smg [--maps=1,6,10] [--secs=150] [--skill=2]
## A kit is a gun, hammer or sword (a mallet round with both), or speed5 (that much of one trait and no more), or traits0 to traits5: a robot with that many levels of everything and any gun. A heavy is handed out again with every new life.
var opt := {kits = "rifle,shotgun,sniper,lmg,smg", maps = "1,6,10", secs = "150", skill = "2", bots = "11"}

func _ready() -> void:
	process_physics_priority = 50
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("="); if opt.has(p[0]) and p.size() > 1: opt[p[0]] = p[1]
	_run.call_deferred()

func _run() -> void:
	var kits: PackedStringArray = str(opt.kits).split(","); var sum := {}; for k in kits: sum[k] = {kills = 0, deaths = 0, lives = 0, secs = 0.0, near = 0.0}
	for m in str(opt.maps).split(","):
		seed(int(m) * 7); get_parent().start({mode = 1, bots = int(opt.bots), diff = int(opt.skill), map = int(m), rounds = 1, minutes = 60.0, cap = 0, mallet = 2 if Defs.MELEE.has(kits[0]) else 1, arms = 0}, true)
		var g: Match = get_parent().game; while g.state != "live": await get_tree().physics_frame
		var was := {}; g.player.brain = Bot.new(g.player, int(opt.skill)); for r: Robot in g.robots: was[r] = -1
		var t := 0.0
		while t < float(opt.secs):
			await get_tree().physics_frame; t += 1.0 / 60.0
			for r: Robot in g.robots:
				var k := kits[r.idx % kits.size()]
				if r.alive and was[r] != r.life: was[r] = r.life; _dress(r, k); sum[k].lives += int(r.pilot == null)
				if r.alive and r.pilot == null: sum[k].secs += 1.0 / 60.0
		var line := "TRIAL map %s " % Defs.MAPS[int(m) - 1].id
		for r: Robot in g.robots.slice(1): var k := kits[r.idx % kits.size()]; sum[k].kills += r.kills; sum[k].deaths += r.deaths
		print(line)
	for k in kits: var s: Dictionary = sum[k]; print("TRIAL %-10s kills %4d  deaths %4d  ratio %.2f  kills a minute alive %.2f  seconds a life %.0f" % [k, s.kills, s.deaths, s.kills / maxf(1.0, s.deaths), s.kills / maxf(0.01, s.secs / 60.0), s.secs / maxf(1.0, s.lives)])
	get_tree().quit()

func _dress(r: Robot, k: String) -> void:
	if Defs.MELEE.has(k): r.loadout.arm = k; r.loadout.melee = k; r.traits = Defs.levels(1); r.hull_max = r.tough(); r.hull = r.hull_max; r.arm(); return
	if k.begins_with("traits"):
		for t: String in Defs.TRAITS: r.traits[t] = int(k.substr(6))
		r.hull_max = r.tough(); r.hull = r.hull_max; return
	if Defs.TRAITS.has(k.trim_suffix("5")): r.traits = Defs.levels(1); r.traits[k.trim_suffix("5")] = 5; r.hull_max = r.tough(); r.hull = r.hull_max; return
	var w: Dictionary = Defs.WEAPONS[k]; r.traits = Defs.levels(1); r.hull_max = r.tough(); r.hull = r.hull_max
	r.slots.main = {id = k, mag = w.mag, res = w.reserve, make = r.look_def.kind, sight = Defs.sight(k, "iron")}; r.cur = "main"; r.loadout.main = k if not k in Defs.HEAVIES else "rifle"; r.loadout.side = "pistol"; r.slots.side = r.issue("side"); r.arm()
