extends Node
## Dev only: which gun, or how many upgrades, wins? Bots of one skill fight each other with what they are given, and it is counted who falls.
## godot --headless --fixed-fps 60 --path . -- --sandbox --trial --kits=rifle,shotgun,sniper,lmg,smg [--maps=1,6,10] [--secs=150] [--skill=2]
## A kit is a gun, hammer or sword (a mallet round with both), or speed5 (that much of one trait and no more), or traits0 to traits5: a robot with that many levels of everything and any gun. A heavy is handed out again with every new life.
var opt := {kits = "rifle,shotgun,sniper,lmg,smg", maps = "1,6,10", secs = "150", skill = "2", bots = "11", mode = "1"}

func _ready() -> void:
	process_physics_priority = 50
	for a in OS.get_cmdline_user_args(): var p := a.trim_prefix("--").split("="); if opt.has(p[0]) and p.size() > 1: opt[p[0]] = p[1]
	_run.call_deferred()

func _run() -> void:
	var kits: PackedStringArray = str(opt.kits).split(","); var sum := {}; for k in kits: sum[k] = {kills = 0, deaths = 0, lives = 0, secs = 0.0, near = 0.0}
	for m in str(opt.maps).split(","):
		seed(int(m) * 7); get_parent().start({mode = int(opt.mode), bots = int(opt.bots), diff = int(opt.skill), map = int(m), rounds = 1, minutes = 60.0, cap = 0, mallet = 2 if Defs.MELEE.has(kits[0]) else 1, arms = 0}, true)
		var g: Match = get_parent().game; while g.state != "live": await get_tree().physics_frame
		_where = Defs.MAPS[int(m) - 1].id; var was := {}; g.player.brain = Bot.new(g.player, int(opt.skill)); for r: Robot in g.robots: was[r] = -1
		var t := 0.0
		while t < float(opt.secs):
			await get_tree().physics_frame; t += 1.0 / 60.0; _follow(); if g.arena.isles: _falls(g)
			for r: Robot in g.robots:
				var k := kits[r.idx % kits.size()]
				if r.alive and was[r] != r.life: was[r] = r.life; (func() -> void: if opt.mode != "2": _dress(r, k)).call(); sum[k].lives += int(r.pilot == null)
				if r.alive and r.pilot == null: sum[k].secs += 1.0 / 60.0
		if g.arena.isles: print("TRIAL over the edge: %s" % _over)
		var line := "TRIAL map %s " % Defs.MAPS[int(m) - 1].id
		for r: Robot in g.robots.slice(1): var k := kits[r.idx % kits.size()]; sum[k].kills += r.kills; sum[k].deaths += r.deaths
		print(line)
	for k in kits: var s: Dictionary = sum[k]; print("TRIAL %-10s kills %4d  deaths %4d  ratio %.2f  kills a minute alive %.2f  seconds a life %.0f" % [k, s.kills, s.deaths, s.kills / maxf(1.0, s.deaths), s.kills / maxf(0.01, s.secs / 60.0), s.secs / maxf(1.0, s.lives)])
	for m in _bombs: var b: Array = _bombs[m]; b.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); print("TRIAL grenades %-12s %4d thrown  nearest foe at the bang, m: half %.1f  quarter %.1f  within 7 m %d%%  hops %.1f  never touched %d  seconds %.2f" % [m, b.size(), b[b.size() / 2][0], b[b.size() / 4][0], 100 * b.filter(func(x: Array) -> bool: return x[0] < 7.0).size() / b.size(), b.reduce(func(s: float, x: Array) -> float: return s + x[1], 0.0) / b.size(), b.filter(func(x: Array) -> bool: return not x[3]).size(), b.reduce(func(s: float, x: Array) -> float: return s + x[2], 0.0) / b.size()])
	get_tree().quit()

## Where the grenades go off: how far from the nearest foe.
var _bombs := {}
var _air := {}
func _follow() -> void:
	for s in _air.keys():
		if is_instance_valid(s) and not s.is_queued_for_deletion(): continue
		_bombs.get_or_add(_where, []).append(_air[s]); _air.erase(s)
	for s: Node in get_tree().get_nodes_in_group("temp"):
		if not s is Shell or s.is_queued_for_deletion() or not s.kind in ["explosive", "stun"] or not is_instance_valid(s.who): continue
		var near := 999.0; for r: Robot in s.game.robots: if r.alive and s.who.enemy_of(r): near = minf(near, r.chest().distance_to(s.global_position))
		_air[s] = [near, s.hops, s._age, s._lit]
var _where := ""

func _dress(r: Robot, k: String) -> void:
	if Defs.MELEE.has(k): r.loadout.arm = k; r.loadout.melee = k; r.traits = Defs.levels(1); r.hull_max = r.tough(); r.hull = r.hull_max; r.arm(); return
	if k.begins_with("traits"):
		for t: String in Defs.TRAITS: r.traits[t] = int(k.substr(6))
		r.hull_max = r.tough(); r.hull = r.hull_max; return
	if Defs.TRAITS.has(k.trim_suffix("5")): r.traits = Defs.levels(1); r.traits[k.trim_suffix("5")] = 5; r.hull_max = r.tough(); r.hull = r.hull_max; return
	var w: Dictionary = Defs.WEAPONS[k]; r.traits = Defs.levels(1); r.hull_max = r.tough(); r.hull = r.hull_max
	r.slots.main = {id = k, mag = w.mag, res = w.reserve, make = r.look_def.kind, sight = Defs.sight(k, "iron")}; r.cur = "main"; r.loadout.main = k if not k in Defs.HEAVIES else "rifle"; r.loadout.side = "pistol"; r.slots.side = r.issue("side"); r.arm()

## Isles: who fell, and what they were doing when the ground went.
var _over := {}; var _left := {}
func _falls(g: Match) -> void:
	for r: Robot in g.robots:
		if r.alive and r.on_floor: _left[r] = ["ground", r.global_position]
		elif r.alive and _left.has(r) and _left[r][0] == "ground": _left[r][0] = "leap" if r.brain._way_up.size() else ("pad" if r._flung else ("knocked" if r.pusher() else ("dash" if r.dash_t > 0.0 else ("jump" if r.velocity.y > 2.0 else "walked"))))
		elif not r.alive and _left.has(r):
			if r.global_position.y < -20.0: var k: String = _left[r][0] + ("+hit" if r.pusher() and _left[r][0] != "knocked" else ""); _over[k] = _over.get(k, 0) + 1; if not r.pusher(): print("TRIAL fell %s from %.0v" % [k, _left[r][1]])
			_left.erase(r)
