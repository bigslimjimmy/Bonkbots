class_name Match extends Node3D
## Runs a whole match: arenas, rounds, scoring, pickups and the player's rewards.

signal finished
var rules: Dictionary
var ffa := false
var rockets := false # Rocket Bonk: nothing but launchers, up where one can fall off
var arena: Arena
var fx: Fx
var robots: Array = []
var player: Robot
var pickups: Array = []     # {kind, pos, up, on, t, node}
const INTRO := 5.6          # seconds between the robots standing there and the start: the broadcast opens with the first 3.7 of them (src/broadcast.gd)
var aired := false          # the opening has shown where this is, so the read-outs need not say it again
var state := "loading"      # loading, intro, live, over, done
var clock := 0.0
var round_no := 0
var mallet := false
var mallet_round := -1
var choosing := false       # the player is at the loadout between two robots: the next one waits
## What a mallet round is fought with, if the rules say so. Mostly they leave it to each: then it is nothing.
## What everybody starts with, if the match says so: some of {main, arm}.
var start: Dictionary = {}
func issued(own: Dictionary) -> Dictionary:
	if start.is_empty(): return own
	var out := own.duplicate(); out.merge(start, true); if not start.has("main"): return out
	out.side = "pistol"; for s: String in ["main", "side"]: if own.get(s) != out[s]: out.erase("make_" + s); out.erase("sight_" + s) # their own version of it, if that is what they carry anyway
	return out
## What is known about a gun in this match.
func facts(id: String) -> Dictionary: return Defs.LAUNCHER if id == "missile" and start.get("main", "") == "missile" else Defs.WEAPONS[id]
func forced() -> String: return (["", "hammer", "sword"] as Array)[clampi(int(rules.get("arms", 0)), 0, 2)]
var team_kills := [0, 0]
var team_wins := [0, 0]
var feed: Array = []        # {text parts, t}
var toasts: Array = []      # {text, sub, t, col}
var headline := ""
var watching := 48000.0
var xp_match := 0
var tokens_match := 0
var order: Array = []
var use_ai_player := false
var _scan := 0.0
var _beep := 0
var load_ms := 0
var host := true            # this Deck runs the bots, pickups, clock and score
var link: Link              # only when friends are connected
var replay: Replay          # the bonk of the round
var roster: Array = []
var _pid := 0

func setup(r: Dictionary, p := {}) -> void:
	if p.is_empty(): p = pack(r, [Net.card()])
	rules = p.rules; ffa = rules.mode >= 1; rockets = rules.mode == 2; order = p.order; mallet_round = p.mallet_round; roster = p.roster; start = Defs.STARTS[clampi(int(rules.get("start", 0)), 0, Defs.STARTS.size() - 1)][1]
	if Net.on(): host = Net.hosting(); link = Link.new(); link.g = self

## Everything that has to be the same on every Deck: arena order, which round is mallets, and who is in it.
static func pack(r: Dictionary, people: Array) -> Dictionary:
	var out := {rules = r.duplicate(), order = range(Defs.MAPS.size()), mallet_round = -1, roster = []}
	if r.map > 0: out.order = [int(r.map) - 1]
	elif r.map == 0: out.order = Defs.JOURNEY.duplicate()
	else: out.order.shuffle()
	if r.mode == 2: # only where there is an edge to be blown over
		var up := range(Defs.MAPS.size()).filter(func(i: int) -> bool: return Defs.MAPS[i].kind == "isles"); out.order = [int(r.map) - 1] if int(r.map) - 1 in up else up; out.rules.mallet = 1; if r.map < 0: out.order.shuffle()
	if r.mode == 2: out.rules.start = 0
	elif Defs.STARTS[clampi(int(r.get("start", 0)), 0, Defs.STARTS.size() - 1)][1].has("arm"): out.rules.mallet = 2; out.rules.arms = 1 # nothing but hammers is a mallet round every time
	var needed := int(ceilf(r.rounds / 2.0)) # rounds that are always played
	if out.rules.mallet == 0 and r.rounds > 1: out.mallet_round = randi_range(2, maxi(2, needed)) if r.rounds > 2 else 2
	var count := [0, 0]; var split: bool = r.get("pals", 0) == 1
	for i in people.size():
		var e: Dictionary = people[i].duplicate(true); e.team = (i + 1) % 2 if split else 1; count[e.team] += 1; if r.get("even", 0) == 1: e.traits = Defs.EVEN.duplicate()
		out.roster.append(e)
	var bots := mini(int(r.bots), 12 - people.size()); if r.mode == 0 and not split: bots = maxi(bots, people.size()) # friends on one team need someone to fight
	var names := Defs.BOT_NAMES.duplicate(); names.shuffle()
	var lot := randi() % 2 # as many of one kind as of the other
	for i in bots:
		var kind: String = Models.KINDS[(i + lot) % 2]; var e := {id = 0, name = names[i % names.size()], team = 1 if count[1] <= count[0] else 0, skin = "factory" if randf() < 0.5 else Defs.SKINS[kind].keys().pick_random(), traits = Defs.levels(Defs.TRAIT_MIN)}; count[e.team] += 1
		e.look = Models.whole(kind, Models.SETS.pick_random()); if randf() < 0.4: for s: String in Models.SLOTS: e.look[s] = Models.SETS.pick_random() # most have saved up for a whole set
		var c := Defs.coat(kind, "works" if randf() < 0.5 else Defs.PAINTS[kind].keys().pick_random(), e.look); e.look.merge({a = c[0], b = c[1], glow = Defs.GLOWS.values().pick_random()})
		e.loadout = {main = Defs.MAINS.pick_random(), side = Defs.SIDES.pick_random(), mun = ["explosive", "stun"].pick_random(), arm = "hammer" if randf() < 0.6 else "sword", blade = "works" if randf() < 0.65 else Defs.BLADES.keys().pick_random()}
		for s: String in ["main", "side"]: e.loadout["sight_" + s] = Defs.sights(e.loadout[s]).pick_random() if not (e.loadout[s] == "sniper") else "scope"
		for k in int(Defs.TIERS[clampi(r.diff, 0, Defs.TIERS.size() - 1)].points): var t: String = Defs.TRAITS.keys().filter(func(q: String) -> bool: return e.traits[q] < Defs.TRAIT_MAX).pick_random(); e.traits[t] += 1
		out.roster.append(e)
	return out

func _ready() -> void:
	if link: add_child(link)
	replay = Replay.new(); replay.g = self; add_child(replay)
	for e: Dictionary in roster:
		var r := Robot.new(); r.game = self; r.idx = robots.size(); r.pid = e.id; r.team = e.team; r.callsign = e.name; r.look_def = e.look.duplicate(true); r.skin = Defs.SKINS[e.look.kind][e.skin]; r.coat = e.skin; r.loadout = issued(e.loadout.duplicate()); r.traits = e.traits.duplicate()
		if e.id == Net.me:
			player = r; r.pilot = Pilot.new(r)
			if use_ai_player: r.brain = Bot.new(r, 2)
		elif e.id == 0 and host: r.brain = Bot.new(r, rules.diff)
		else: r.mine = false
		if not ffa:
			var tc: Color = Defs.TEAM_COL[r.team]
			r.look_def.glow = tc.to_html(false)
			if r != player:
				for i in 4:
					var own := Color(r.look_def.a[i]); var lum := own.get_luminance(); var alt := Color(r.look_def.b[i]); var lb := alt.get_luminance()
					r.look_def.a[i] = own.lerp(Color(lum, lum, lum * 0.94), 0.45).lerp(Defs.TEAM_PAINT[r.team], 0.68).to_html(false); r.look_def.b[i] = alt.lerp(Color(lb, lb, lb), 0.5).lerp(Color("2a2c2c"), 0.45).to_html(false)
		robots.append(r)

func tell(kind: String, args: Array, sure := true) -> void:
	if link: link.tell(kind, args, sure)
	if replay: replay.note(kind, args)

func begin_round(n := 0, m := false) -> void:
	replay.reset(); round_no = n if n else round_no + 1; aired = false; state = "loading"; mallet = m if n else (rules.mallet == 2 or round_no == mallet_round)
	if host: tell("round", [round_no, mallet])
	for s in get_tree().get_nodes_in_group("temp"): s.queue_free()
	for r: Robot in robots: if r.is_inside_tree(): remove_child(r)
	if arena: arena.queue_free(); fx.queue_free()
	for p in pickups: p.node.queue_free()
	pickups.clear(); feed.clear(); _fell.clear(); _sky = randf_range(20.0, 32.0)
	var t0 := Time.get_ticks_msec(); arena = Arena.new(); add_child(arena); arena.setup(Defs.MAPS[order[(round_no - 1) % order.size()]])
	if arena.lull: arena.lull.begin(hash([order, round_no]), rules.minutes * 60.0)
	load_ms = Time.get_ticks_msec() - t0; Game.note("round %d on %s, %d robots, %s, built in %d ms" % [round_no, arena.cfg.id, robots.size(), "alone" if link == null else ("hosting %d" % Net.peers.size() if host else "guest"), load_ms])
	fx = Fx.new(); fx.arena = arena; add_child(fx); Sfx.place(arena.cfg.id)
	if arena.dolls: arena.dolls.game = self
	if host: _pickups()
	if not mallet and not rockets: Crate.warm()
	if DisplayServer.get_name() != "headless": fx.rehearse()
	team_kills = [0, 0]
	for r: Robot in robots:
		r.arena = arena; r.kills = 0; r.deaths = 0; r.streak = 0; r.sd_used = false; r.alive = false; r.nemesis = null; r.snaps.clear()
		add_child(r)
		if r.pilot and not r.pilot.is_inside_tree(): r.add_child(r.pilot)
	if link == null: go()
	elif host: link.hold()
	else: Net.send("ready", [round_no, arena.fingerprint()], 1)

func go() -> void: # every Deck has the arena up
	state = "intro"; clock = INTRO; _beep = 4; Sfx.radio.round_(clock)
	for r: Robot in robots: if r.mine: r.spawn(_spawn_for(r))

## What the player takes along was changed while the match was on: their next robot brings it. Before the start, this one still can.
func refit() -> void:
	if player == null: return
	var now := issued(Game.my_loadout()); if player == null or player.loadout == now: return
	player.loadout = now; tell("kit", [player.idx, now])
	if state != "intro" or not player.alive: return
	for s: String in ["main", "side"]: player.slots[s] = player.issue(s)
	player.arm(); player.pilot.show_gun()

func begin_play() -> void:
	if link: Dolls.start()
	state = "live"; clock = rules.minutes * 60.0; Sfx.play("start"); toast(String(Defs.MELEE[player.bat()].shout) + "!" if mallet else ("ROCKET BONK!" if rockets else "FIGHT!"), "" if pays() or round_no > 1 else "Practice against rookies: no tokens", 1.4 if pays() or round_no > 1 else 2.6)
	if host: tell("live", [])

## Where a robot comes in: where nobody is looking if there is such a place, not on top of a fight and not a long walk from one, and not where somebody
## has just gone down. It then faces open ground, on the side the others are.
const COMING := {foes = 120.0, seen = 46.0, far = 12.0, faced = 1.4, hot = 16.0, cools = 8.0, gift = 11.0, tries = 20, safe = [1.5, 2.6]} # safe: seconds in which nothing touches it, unless it shoots first: unseen, and in full view
var _fell: Array = []        # where robots went down just now: [place, when]
func _spawn_for(r: Robot) -> Dictionary:
	var foes: Array[Robot] = []; var mates: Array[Robot] = []; var now := Time.get_ticks_msec() * 0.001
	for o: Robot in robots:
		if o == r or not o.alive: continue
		if r.enemy_of(o): foes.append(o)
		else: mates.append(o)
	_fell = _fell.filter(func(f: Array) -> bool: return now - float(f[1]) < COMING.cools)
	var want := clampf(minf(arena.half.x, arena.half.y) * 0.9, 26.0, 62.0) if arena.flat() else 62.0; var crates := pickups.filter(func(p: Dictionary) -> bool: return p.kind == "drop"); var l: Array = []
	for s: Dictionary in arena.spawns:
		if crates.any(func(p: Dictionary) -> bool: return p.pos.distance_squared_to(s.pos) < 6.0): continue
		var near := 200.0; var friend := 1e9
		for o in foes: near = minf(near, o.global_position.distance_to(s.pos))
		for o in mates: friend = minf(friend, o.global_position.distance_to(s.pos))
		var score := -absf(near - want) - (0.0 if friend > 1e8 else minf(friend, 90.0) * 0.5) + randf() * 10.0
		if friend < 3.0 or near < 14.0: score -= 200.0
		elif near < 22.0: score -= 40.0
		for f: Array in _fell: if (f[0] as Vector3).distance_to(s.pos) < COMING.hot: score -= 25.0; break
		for h: Dictionary in arena.heavy_spots: if (h.pos as Vector3).distance_to(s.pos) < COMING.gift: score -= 50.0; break # nobody finds one at their feet
		l.append([score, s])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); var tried: Array = []; var top := -1e9
	for e: Array in l: # being seen only ever takes something away: once the best one is ahead of all that are left, that is the one
		if top >= e[0] or tried.size() >= COMING.tries: break
		var at: Vector3 = e[1].pos + e[1].up * 1.1; var seen := 0.0
		for o in foes:
			var d := o.global_position.distance_to(at); if d > COMING.foes or not _sees(o.eye(), at): continue
			seen += lerpf(COMING.seen, COMING.far, d / COMING.foes) * (COMING.faced if o.view_dir().dot((at - o.eye()).normalized()) > 0.6 else 1.0)
			if seen > 110.0: seen = 110.0; break
		tried.append([float(e[0]) - seen, e[1], seen]); top = maxf(top, tried[-1][0])
	tried.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in tried:
		var way := _facing(e[1], foes); if way.room < 0.5 and e != tried[-1]: continue # against a wall
		return {pos = e[1].pos, up = e[1].up, yaw = way.yaw, safe = lerpf(COMING.safe[0], COMING.safe[1], clampf(e[2] / 60.0, 0.0, 1.0))}
	return arena.spawns.pick_random()

func _sees(a: Vector3, b: Vector3) -> bool: return arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

## Which way to look on coming in, and how close the nearest wall is.
func _facing(s: Dictionary, foes: Array[Robot]) -> Dictionary:
	var at: Vector3 = s.pos + s.up * 1.3; var to: Vector3 = Vector3.ZERO if arena.flat() else at + s.up; var least := 1e9; var best := -1e9; var yaw := 0.0; var room := 1e9
	for o in foes: var d := o.global_position.distance_to(at); if d < least: least = d; to = o.global_position
	to = (to - at).slide(s.up).normalized(); var turn := randf() * TAU; var S := arena.get_world_3d().direct_space_state
	for i in 12:
		var w := turn + i * TAU / 12.0; var d := -Arena.frame(Vector3.ZERO, s.up, w).basis.z; var h := S.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + d * 26.0, 1)); var free: float = (h.position as Vector3).distance_to(at) if h else 26.0
		room = minf(room, free); var k := free + 9.0 * d.dot(to); if k > best: best = k; yaw = w
	return {yaw = yaw, room = room}

func _pickups() -> void:
	var kinds := ["ammo", "munition", "light", "kit", "ammo", "booster", "jump"] # nothing that mends a robot: that happens by itself
	var spots := arena.item_spots.duplicate(); spots.shuffle()
	for i in mini(int(spots.size() * (0.5 if mallet else 0.8)), 20 if mallet else 32):
		var k: String = kinds[i % kinds.size()]
		if mallet and k in ["ammo", "munition"]: k = ["booster", "jump", "kit"].pick_random()
		if rockets: k = ["booster", "jump", "light"][i % 3]
		_add_pickup(k, spots[i].pos, spots[i].up)
	if mallet or rockets: return
	var i := 0
	var heavies := Defs.HEAVIES.duplicate(); heavies.shuffle()
	for h: Dictionary in arena.heavy_spots: # the middle first, then pairs: the two sides of a mirrored arena get the same. Every second pair is there from the start, the others and the middle a little later: something to be there for
		var k := (i + 1) >> 1; var p := _add_pickup(heavies[k % heavies.size()] if arena.cfg.get("mirror", false) else heavies[i % heavies.size()], h.pos, h.up); i += 1
		if k % 2 == 0: p.on = false; p.t = Defs.HEAVY.first; _look_of(p)

func get_heavies() -> Array:
	var l := []
	for p: Dictionary in pickups: if p.on and p.kind in Defs.HEAVIES: l.append(p.node)
	return l

## by: whose robot dropped it, for its paint. id: given by the host.
func _add_pickup(kind: String, pos: Vector3, up: Vector3, gun := {}, by := 0, id := 0) -> Dictionary:
	if id == 0: _pid += 1; id = _pid; if state != "loading": tell("add", [id, kind, pos, up, gun, by])
	if kind == "drop": var c := Crate.new(self, str(gun.get("make", "")), pos, up); c.set_meta("kind", kind); add_child(c); var q := {kind = kind, pos = pos, up = up, on = true, t = 0.0, node = c, gun = gun, by = by, id = id, used = {}}; pickups.append(q); if state == "live": toast("SUPPLY DROP", "", 1.8, Defs.PICKUPS.drop.col)
	if kind == "drop": return pickups[-1]
	var n := Node3D.new(); n.set_meta("kind", kind); add_child(n); n.transform = Arena.frame(pos, up); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var col: Color = Defs.PICKUPS[kind].col; var m := MeshInstance3D.new(); var b := Parts.Builder.new(); var G := Parts.glow(col); var D := Parts.solid("2a3038"); var W := Parts.solid("dfe5ea")
	m.material_override = Parts.material("body"); m.position.y = 0.95; m.name = "item"
	match kind:
		"gun": var gk := Models.key(gun.id, gun.get("make", "")); m.mesh = Models.gun(gk); var by_: Robot = robots[clampi(by, 0, robots.size() - 1)]; Models.skin(m, Defs.finish(by_.coat, by_.look_def.get("kind", "anthro"), gun.id, gun.get("make", ""))); Models.fit(m, gk, gun.get("sight", "")); m.rotation = Vector3(0, 0, PI / 2); m.scale = Vector3.ONE * 1.15
		"missile", "minigun", "coil", "pulse", "thermal", "chrono", "gravity": m.mesh = Models.gun(kind); Models.skin(m, Defs.NEUTRAL); m.scale = Vector3.ONE * 1.5
		"ammo": b.box(Vector3.ZERO, Vector3(0.56, 0.34, 0.34), D, Parts.ARMOR, 0.04); for s in 3: b.box(Vector3(-0.16 + s * 0.16, 0.2, 0), Vector3(0.08, 0.12, 0.2), G, Parts.GLOW, 0.02)
		"munition": b.loft([[-0.22, 0.1, 0.1], [-0.1, 0.2, 0.2], [0.1, 0.2, 0.2], [0.22, 0.1, 0.1]], D); b.loft([[-0.05, 0.21, 0.21], [0.05, 0.21, 0.21]], G, Parts.GLOW)
		"light": b.loft([[-0.12, 0.05, 0.2, 0.04], [0, 0.34, 0.24, 0.12], [0.12, 0.05, 0.2, 0.04]], W); b.tube(Vector3(0, 0, -0.2), 0.12, 0.12, G, Parts.GLOW)
		"booster": for s in [-1, 1]: b.loft([[-0.3, 0.06, 0.06], [-0.16, 0.12, 0.12], [0.2, 0.12, 0.12], [0.3, 0.05, 0.05]], W, Parts.ARMOR, Transform3D(Basis(), Vector3(s * 0.15, 0, 0))); b.loft([[-0.4, 0.02, 0.02], [-0.28, 0.08, 0.08]], G, Parts.GLOW, Transform3D(Basis(), Vector3(s * 0.15, 0, 0)))
		"jump": for s in 3: b.loft([[-0.26 + s * 0.2, 0.26, 0.1, 0.05], [-0.18 + s * 0.2, 0.05, 0.1, 0.03]], G if s == 2 else W, Parts.GLOW if s == 2 else Parts.ARMOR)
		_: b.box(Vector3.ZERO, Vector3(0.3, 0.12, 0.3), D); b.box(Vector3(0, 0.08, 0), Vector3(0.16, 0.05, 0.16), G, Parts.GLOW, 0.0)
	if m.mesh == null: m.mesh = b.done()
	if kind in ["scrap", "gun"]: m.position.y = 0.4 if kind == "scrap" else 0.22
	else:
		var c := CylinderMesh.new(); c.top_radius = 0.75; c.bottom_radius = 0.6; c.height = 0.7; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 14; c.rings = 1
		var ring := MeshInstance3D.new(); ring.name = "ring"; ring.mesh = c; ring.material_override = Fx.mat(2); ring.set_instance_shader_parameter("tint", col); ring.position.y = 0.35; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(ring)
	m.visibility_range_end = 160.0; n.add_child(m)
	if Energy.is_one(gun.get("id", kind)): Energy.dress(m, gun.get("id", kind), robots[clampi(by, 0, robots.size() - 1)].skin if kind == "gun" and robots.size() else Defs.NEUTRAL)
	if kind in Defs.HEAVIES: # seen from across the arena
		var c := CylinderMesh.new(); c.top_radius = 0.07; c.bottom_radius = 0.07; c.height = 18.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 8; c.rings = 1
		var beam := MeshInstance3D.new(); beam.name = "beam"; beam.mesh = c; beam.material_override = Fx.mat(5); beam.set_instance_shader_parameter("tint", col); beam.position.y = 11.0; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(beam)
	var p := {kind = kind, pos = pos, up = up, on = true, t = 0.0, node = n, gun = gun, by = by, id = id}; pickups.append(p); return p

## A heavy weapon that is away leaves its ring behind. In the last seconds the ring fills, its beam comes up and it can be heard: time to be there.
func _look_of(p: Dictionary) -> void:
	if not p.kind in Defs.HEAVIES: p.node.visible = p.on; return
	var item: Node3D = p.node.get_node("item"); var ring: MeshInstance3D = p.node.get_node("ring"); var beam: MeshInstance3D = p.node.get_node("beam"); var col: Color = Defs.PICKUPS[p.kind].col
	var k: float = 1.0 if p.on else clampf(1.0 - p.t / Defs.HEAVY.call, 0.0, 1.0); var beat := 1.0 if p.on or k <= 0.0 else 0.75 + 0.25 * sin(p.t * TAU * (1.0 if p.t > 3.0 else 2.0))
	item.visible = p.on; beam.visible = k > 0.0; ring.scale.y = lerpf(0.25, 1.0, k); ring.position.y = 0.35 * ring.scale.y
	ring.set_instance_shader_parameter("tint", Color(col, lerpf(0.35, 1.0, k) * beat)); beam.set_instance_shader_parameter("tint", Color(col, k * beat))

func back(p: Dictionary) -> void:
	p.on = true; _look_of(p); if p.kind in Defs.HEAVIES: Sfx.play("start", p.pos, -5.0, 1.25)

func _process(dt: float) -> void:
	for p: Dictionary in pickups:
		if p.on and p.kind not in ["gun", "drop"]: p.node.rotate_object_local(Vector3.UP, dt * 1.6)
		elif not p.on and p.kind in Defs.HEAVIES and state == "live":
			var was: float = p.t; if not host: p.t = maxf(p.t - dt, 0.0) # the host's count is kept where it hands things out
			if p.t < Defs.HEAVY.call + 0.1: _look_of(p); var n := ceili(p.t); if n != p.get("n", 0): p.n = n; if n in [10, 3, 2, 1] and was > 0.0: Sfx.play("beep", p.pos, -3.0 if n < 10 else 0.0, 0.8 if n < 10 else 0.6)
	for l: Array in [feed, toasts]:
		for i in range(l.size() - 1, -1, -1): l[i].t -= dt; if l[i].t <= 0.0: l.remove_at(i)
	watching = maxf(30000.0, watching - watching * dt * 0.006 + randf_range(-300, 330) * dt * 20.0)
	match state:
		"intro":
			clock -= minf(dt, 0.1) # the first frames after loading are long ones
			if int(ceilf(clock)) < _beep: _beep = int(ceilf(clock)); Sfx.play("beep", null, -4.0)
			if clock <= 0.0 and host: begin_play()
		"live":
			var was := clock; clock -= dt
			if arena.lull: arena.lull.age = rules.minutes * 60.0 - clock
			Sfx.rush = clock < 30.0
			if clock < 10.0 and int(was) != int(clock): Sfx.play("beep", null, -6.0, 1.3)
			var top := 0
			if ffa: for r: Robot in robots: top = maxi(top, r.kills)
			else: top = maxi(team_kills[0], team_kills[1])
			if host and (clock <= 0.0 or (rules.cap > 0 and top >= rules.cap)): _end_round()
		"over":
			clock -= dt / replay.pace
			if arena.lull and not replay.on: arena.lull.age += dt
			if clock <= 0.0 and host:
				if _match_over(): _end_match()
				else: state = "loading"; begin_round.call_deferred()

func _physics_process(dt: float) -> void:
	if state not in ["live", "intro"]: return
	for r: Robot in robots:
		if not r.alive:
			r.respawn_t -= dt
			if r.respawn_t <= 0.0 and state == "live" and r.mine and not (r == player and choosing): r.spawn(_spawn_for(r))
	_scan -= dt
	if _scan > 0.0: return
	_scan = 0.06
	for r: Robot in robots: r.near = {}
	if host and link: _patrol()
	if not host: # only what you could pick up; the host hands things out
		if player.alive and player.cur != "mallet" and not player.one_hand():
			for p: Dictionary in pickups:
				if p.on and (p.kind == "gun" or p.kind in Defs.HEAVIES) and player.global_position.distance_squared_to(p.pos) <= 5.5 and (player.near.is_empty() or player.global_position.distance_squared_to(p.pos) < player.global_position.distance_squared_to(player.near.pos)): player.near = p
			if player.brain and player.near and _bot_wants(player, player.near): grab(player, player.near)
		return
	if state == "live" and not mallet and not rockets:
		_sky -= 0.06; if _sky <= 0.0: _sky = randf_range(60.0, 85.0) if drop_in() else 10.0
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		if not p.on:
			p.t -= 0.06
			if p.kind in ["scrap", "gun", "drop"]: gone(p); pickups.remove_at(i); tell("off", [p.id])
			elif p.t <= 0.0: back(p); tell("on", [p.id])
			continue
		if p.kind in ["scrap", "gun"]: p.t -= 0.06; if p.t < -18.0: p.on = false; continue
		if p.kind == "drop":
			p.t -= 0.06; if p.t < -Crate.DOWN - Crate.STAYS: p.on = false; continue
			if p.node.landed: for r: Robot in robots: if r.alive and not p.used.has(r.idx) and r.global_position.distance_squared_to(p.node._floor) < 4.0: give(r, p) # from where it stands: that can be a metre below where it was sent
			continue
		if (p.kind == "gun" or p.kind in Defs.HEAVIES): # weapons are picked up by hand
			for r: Robot in robots:
				if r.one_hand(): continue # that takes two
				if not r.alive or r.cur == "mallet" or r.global_position.distance_squared_to(p.pos) > 5.5: continue
				if r.brain:
					if _bot_wants(r, p): grab(r, p); break
				elif r.near.is_empty() or r.global_position.distance_squared_to(p.pos) < r.global_position.distance_squared_to(r.near.pos): r.near = p
			continue
		for r: Robot in robots:
			if r.alive and r.global_position.distance_squared_to(p.pos) < 3.2 and _wants(r, p.kind): give(r, p); break

## Host: something comes down where the sky is open and nothing else lies. False if there is no such place just now.
var _sky := 25.0
func drop_in(at := {}, make := "") -> bool:
	if at.is_empty():
		for l: Array in [arena.item_spots.duplicate(), arena.spawns.duplicate()]:
			l.shuffle(); for s: Dictionary in l.slice(0, 30): if at.is_empty() and _open(s): at = s
	if at.is_empty(): return false
	_add_pickup("drop", at.pos, at.up, {make = make if make != "" else Models.KINDS[randi() % 2]}); return true
## How far up from there nothing is in the way.
func _clear(s: Dictionary) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(s.pos + s.up * 0.8, s.pos + s.up * Crate.HIGH, 1)); return (h.position as Vector3).distance_to(s.pos) if h else Crate.HIGH
func _open(s: Dictionary) -> bool:
	var w := get_world_3d().direct_space_state; var ray := func(a: Vector3, b: Vector3) -> Dictionary: return w.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	if arena.outside(s.pos, 1.0) or _clear(s) < Crate.LOW: return false
	for p: Dictionary in pickups: if p.pos.distance_squared_to(s.pos) < 6.0: return false
	for q: Dictionary in arena.places: if q.pos.distance_squared_to(s.pos) < 1.7: return false # bots walk over these
	var B := Arena.frame(Vector3.ZERO, s.up).basis; var under := 0.0
	for i in 7:
		var o := Vector3.ZERO if i == 0 else B * Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * 0.55; var h: Dictionary = ray.call(s.pos + o + s.up * 0.8, s.pos + o - s.up * 1.6)
		if h.is_empty(): return false
		var d: float = (h.position as Vector3 - s.pos).dot(s.up); if i == 0: under = d
		elif absf(d - under) > 0.22: return false
	return true
static func gone(p: Dictionary) -> void:
	if p.node is Crate: p.node.leave()
	else: p.node.queue_free()

## Host: robots flown from other Decks have to stay in the arena as well.
var _astray := {}
func _patrol() -> void:
	for r: Robot in robots:
		if r.mine or not r.alive or not arena.outside(r.global_position, 6.0): _astray.erase(r.idx); continue
		_astray[r.idx] = _astray.get(r.idx, 0) + 1
		if _astray[r.idx] % 12 == 0: Game.note("%s is outside %s at %s: sent back" % [r.callsign, arena.cfg.id, r.global_position]); link.ask(r, "eject", [r.idx])

func _wants(r: Robot, kind: String) -> bool:
	match kind:
		"munition": return r.mun < Defs.MUN_MAX
		"kit": return r.kits < int(Defs.KIT.most) or r.pid != 0 and not r.mine # its own Deck counts them
	return true

## The pickup is theirs. The Deck that owns the robot applies what it does.
func give(r: Robot, p: Dictionary) -> void:
	if host: tell("took", [p.id, r.idx])
	if p.kind == "drop":
		if p.used.has(r.idx): return
		p.used[r.idx] = true; p.node.serve(r); if r.mine: _take(r, "drop"); if r == player: toast("RESUPPLIED", "", 1.3, Defs.PICKUPS.drop.col)
		return
	p.on = false; p.t = Defs.PICKUPS[p.kind].wait; _look_of(p); r.near = {}
	var gun: bool = (p.kind == "gun" or p.kind in Defs.HEAVIES); Sfx.play("pickup", p.pos, -10.0, 0.7 if gun else 1.0)
	if not r.mine: return
	if gun: _equip(r, p)
	else: _take(r, p.kind); if r == player and p.kind != "scrap": toast(Defs.PICKUPS[p.kind].name.to_upper(), "", 1.3, Defs.PICKUPS[p.kind].col)

func _take(r: Robot, kind: String) -> void:
	match kind:
		"ammo", "scrap":
			for s: String in ["main", "side"]: var w := facts(r.slots[s].id); r.slots[s].res = mini(w.reserve, r.slots[s].res + int(w.reserve * (0.5 if kind == "ammo" else 0.2)))
		"drop": # everything there is to load
			for s: String in ["main", "side"]: r.slots[s].res = maxi(int(r.slots[s].res), int(facts(r.slots[s].id).reserve))
			r.mun = Defs.MUN_MAX; r.kits = mini(r.kits + 1, Defs.KIT.most)
		"kit": r.kits = mini(r.kits + 1, Defs.KIT.most)
		"munition": r.mun = mini(Defs.MUN_MAX, r.mun + 1)
		"light": r.light_t = 9.0 + r.gain("perception", "light")
		"booster": r.boost_t = 12.0
		"jump": r.jump_t = 12.0

func _bot_wants(r: Robot, p: Dictionary) -> bool:
	var s: Dictionary = r.slots[r.cur]
	if r.cur == "side" and r.slots.main.mag + r.slots.main.res == 0 and not p.gun.get("id", p.kind) in Defs.SIDES: return true # dropped the big one along with the leg
	return s.mag + s.res == 0 if p.kind == "gun" else facts(s.id).slot != "heavy"

## A gun as it changes hands: what it is, who made it, what is on it and what is left in it.
static func as_found(s: Dictionary) -> Dictionary: return {id = s.id, mag = int(s.mag), res = int(s.res), make = String(s.get("make", "")), sight = String(s.get("sight", ""))}

## Swap the weapon in your hands for the one on the ground.
func grab(r: Robot, p: Dictionary) -> void:
	if not p.on: return
	if host: give(r, p)
	else: Net.send("grab", [r.idx, p.id], 1)

func _equip(r: Robot, p: Dictionary) -> void:
	var gun: Dictionary = p.gun if p.kind == "gun" else {id = p.kind, mag = Defs.WEAPONS[p.kind].mag, res = 0}
	var old := r.trade(as_found(gun))
	if old.mag + old.res > 0:
		var left := as_found(old); var at := r.global_position + r.up * 0.05
		if host: _add_pickup("gun", at, r.up, left, r.idx)
		else: Net.send("drop", [r.idx, at, r.up, left], 1)
	if r == player: toast(Defs.gun_name(gun.id, gun.get("make", "")).to_upper(), "", 1.3, Defs.PICKUPS[p.kind].col)

# ---------------------------------------------------------------- combat services

func launch(kind: String, pos: Vector3, vel: Vector3, who: Robot, ghost := false) -> Shell:
	if not pos.is_finite() or not vel.is_finite(): pos = who._good.origin + who.up * 2.0; vel = who.up
	_sid += 1; if not ghost: tell("launch", [who.idx, kind, pos, vel, _sid])
	var s: Shell = Energy.Orb.new() if Energy.SHELLS.has(kind) else Shell.new(); s.ghost = ghost; s.id = _sid; s.kind = kind; s.game = self; s.who = who; s.vel = vel; s.add_to_group("temp"); add_child(s); s.global_position = pos; s.reset_physics_interpolation(); return s
var _sid := 0

## push: how hard it throws, and juggle: how much harder whoever is in the air already.
func explode(p: Vector3, radius: float, dmg: float, who: Robot, with: String, self_mul: float, push := 1.0, juggle := 1.0) -> void:
	if state != "live" or not p.is_finite(): return
	if arena.dolls: arena.dolls.blast(p, radius, dmg, who)
	for r: Robot in robots:
		if not r.alive or (who and r != who and not who.enemy_of(r)): continue
		var to := r.chest() - p; var d := to.length()
		if d > radius or (d > 1.0 and r._ray(r.chest(), p + to.normalized() * 0.4, 1)): continue
		var k := 1.0 - (d / radius) * 0.75; var dir := to.normalized() if d > 0.05 else r.up
		var up_there := not r.on_floor; r.shove((dir * float(Defs.BLAST.out) * push + r.up * float(Defs.BLAST.up)) * thrown(d / radius) * (juggle if up_there and r != who else 1.0)); if juggle > 1.0 and r != who: _keep_up(r, who, up_there)
		var amt := dmg * k * (self_mul if r == who else 1.0) * (who.dmg_mul if who and r != who else 1.0)
		if amt > 0.5: r.hurt(amt, who, with, "leg" if r.at_feet(p) else "limb", dir)

## How much of a blast's push arrives that far out, 0 in the middle and 1 at the edge: all of it close by, next to nothing where it ends.
static func thrown(x: float) -> float: return 1.0 - 0.88 * smoothstep(0.10, 1.0, x)

## Rocket Bonk: how often in a row somebody was hit without touching the ground in between.
var _aloft := {}
func _keep_up(r: Robot, who: Robot, up_there: bool) -> void:
	_aloft[r.idx] = int(_aloft.get(r.idx, 1)) + 1 if up_there else 1
	if up_there and who == player: Sfx.play("bonk", r.chest(), -4.0, minf(2.0, 0.9 + 0.16 * _aloft[r.idx])); toast("AIR BONK" + (" x%d" % (_aloft[r.idx] - 1) if _aloft[r.idx] > 2 else ""), "", 0.9, Color("ffd166")); _xp(10 * (_aloft[r.idx] - 1))

func firewall(xf: Transform3D, echo := false) -> void:
	if not echo: tell("wall", [xf])
	var b := StaticBody3D.new(); b.collision_layer = 4; b.collision_mask = 0; b.add_to_group("temp")
	var s := BoxShape3D.new(); s.size = Vector3(6.4, 3.4, 0.15); var c := CollisionShape3D.new(); c.shape = s; c.position.y = 1.6; b.add_child(c)
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(6.4, 3.4); m.mesh = q; m.position.y = 1.6; m.material_override = Fx.mat(3); m.set_instance_shader_parameter("tint", Color("63e6ff")); b.add_child(m)
	add_child(b); b.global_transform = xf; b.reset_physics_interpolation(); get_tree().create_timer(6.0, false).timeout.connect(func(): if is_instance_valid(b): b.queue_free())

func killed(v: Robot, who: Robot, with: String, zone: String) -> void:
	_fell.append([v.global_position, Time.get_ticks_msec() * 0.001])
	var own := who == null or who == v
	if state == "live" and not own:
		who.kills += 1; who.total += 1; who.streak += 1; team_kills[who.team] += 1
	var verb := "scrapped"
	if Defs.MELEE.has(with): verb = Defs.MELEE[with].verb
	elif with == "riposte": verb = "LAUNCHED"
	elif with == "the river": verb = "cooked"
	elif with == "the void": verb = "BONKED OFF:" if rockets else ("knocked off" if arena.deadly else "saw off")
	elif rockets and with == "missile": verb = "BONKED"
	elif zone == "head": verb = "popped"
	elif zone == "core": verb = "cored"
	elif with == "core blast": verb = "caught in the blast of"
	elif with == "bled dry": verb = "left to leak:"
	elif v.lost >= 0: verb = "finished off"
	elif zone == "leg" and not with in ["explosive", "missile", "self-destruct"]: verb = "cut down"
	feed.push_front({a = "" if own else who.callsign, at = -1 if own else who.team, verb = verb if not own else ("self-destructed" if with == "self-destruct" else (("missed the island" if arena.kind == "isles" else ("took the short way down" if arena.deadly else "got lost in space")) if with == "the void" else "went for a swim" if with == "the river" else ("ran out of oil" if with == "bled dry" else "scrapped themself"))), b = v.callsign, bt = v.team, t = 6.0, own = own, mine = who == player or v == player})
	if feed.size() > 5: feed.pop_back()
	replay.mark(v, who, with, zone, feed[0].verb)
	if not mallet and not rockets and host:
		_add_pickup("scrap", v.global_position, v.up); var s: Dictionary = v.gun_left
		if s and s.mag + s.res > 0: _add_pickup("gun", v.global_position + v.aim_basis.x * 0.9, v.up, s.duplicate(), v.idx)
	if who == player and not own and state == "live": _reward(v, with, zone)

## Somebody lost an arm.
func disarmed(v: Robot, who: Robot, with: String) -> void:
	var own := who == null or who == v; var both := v.handless
	feed.push_front({a = "" if own else who.callsign, at = -1 if own else who.team, verb = "dropped an arm" if own else ("disarmed" if not both else "disarmed (again)"), b = v.callsign, bt = v.team, t = 4.0, own = own, mine = who == player or v == player})
	if feed.size() > 5: feed.pop_back()
	if v == player: toast("BOTH ARMS LOST" if both else "ARM LOST", _kit_note("Nothing left to hold a weapon with" if both else ("No guard, weaker blows" if v.cur == "mallet" else "One hand: sidearm only, no grenades")), 3.4, Color("ff9a4a"))
	elif who == player and state == "live": _xp(30); toast("+30 XP", "LOOK MA, NO HANDS" if both else ["DISARMING", "GIVE THEM A HAND", "'TIS BUT A SCRATCH"][v.idx % 3], 1.8, Color("ffd166"))
func _kit_note(s: String) -> String: return s + (". [%s] Part Kit" % Game.label("kit") if player.kits > 0 else ". No Part Kit left")

## Somebody lost a leg, or both. No kill yet, but whoever did it gets the first line.
func swept(v: Robot, who: Robot, with: String) -> void:
	var own := who == null or who == v
	feed.push_front({a = "" if own else who.callsign, at = -1 if own else who.team, verb = "stepped on something" if own else ("blew a leg off" if with in ["explosive", "missile", "self-destruct", "core blast"] else "swept"), b = v.callsign, bt = v.team, t = 5.0, own = own, mine = who == player or v == player})
	if feed.size() > 5: feed.pop_back()
	if v == player: toast("BOTH LEGS LOST" if v.lost >= 0 else "LEG LOST", _kit_note("Crawl" if v.lost >= 0 else "Hop"), 3.4, Color("ff9a4a"))
	elif who == player and state == "live": _xp(40); watching += 6000.0; toast("+40 XP", ["LEGLESS", "TIMBER", "THAT'S A FLOOR ROBOT NOW"][v.idx % 3] if v.lost >= 0 else ["HOP TO IT", "ONE SHOE LEFT", "PIRATE"][v.idx % 3], 1.8, Color("ffd166"))

## What a robot can't hold with one hand stays where it falls.
func drop_main(r: Robot) -> void:
	var s: Dictionary = r.slots.main; if s.mag + s.res <= 0: return
	var gun := as_found(s); var at := r.global_position + r.up * 0.05 - r.aim_basis.z * 0.7; s.mag = 0; s.res = 0
	if facts(s.id).slot == "heavy": s.id = r.loadout.main
	if host: _add_pickup("gun", at, r.up, gun, r.idx)
	elif link: Net.send("drop", [r.idx, at, r.up, gun], 1)

## Practice doesn't pay: alone against rookies there are no tokens and no achievements.
func pays() -> bool: return link != null or int(rules.diff) > 0
func _bump(k: String) -> void: if pays(): Game.bump(k)

## A kill of the player's: one token, whatever it was done with, and XP for the style of it.
func _reward(v: Robot, with: String, zone: String) -> void:
	if pays(): Game.line.tokens += 1; tokens_match += 1
	var p := player; var xp := 100; var tags := []; var dist := p.global_position.distance_to(v.global_position)
	_bump("kills")
	var add := func(text: String, n: int): tags.append(text); xp += n
	if zone == "head": add.call("No Head? :(", 50); _bump("headshots")
	if zone == "core": add.call("CORE BREACH", 25)
	if with == "core blast": add.call("CHAIN REACTION", 75)
	if with == "riposte": add.call("FORE!", 60); _bump("ripostes")
	if with in Defs.ARMS or with == "riposte": _bump("bonks"); if mallet and pays(): Game.line.stats.best_bonks = maxf(Game.stat("best_bonks"), p.streak)
	if v.build.get("kind", "") != p.build.get("kind", ""): _learn(p.bat() if with == "riposte" else (v.swept_with if with == "bled dry" else with))
	if with == "self-destruct": _bump("sd_kills"); add.call("WORTH IT", 50)
	if with == "fist": add.call("FISTICUFFS" if p.lost < 0 else "ANKLE BITER", 60)
	if with == "the river": add.call("WELL DONE", 40)
	if with == "the void": add.call("MIND THE GAP", 40)
	if with == "bled dry": add.call("PATIENCE", 25)
	elif v.lost >= 0: add.call("Ableist >:(", 10)
	if p.lost >= 0 and p.alive: add.call("NOT A LEG TO STAND ON", 75)
	if not p.on_floor and p.alive: add.call("AIRBORNE", 40); _bump("air_kills")
	if p.pilot.walljump_t > 0.0: add.call("WALL JUMP", 40)
	if dist > 80.0: add.call("%d METRES" % dist, 60)
	if dist >= 100.0: _bump("far_kills")
	if p.streak >= 3: add.call("%d IN A ROW" % p.streak, 20 * p.streak)
	if pays(): Game.line.stats.best_streak = maxf(Game.stat("best_streak"), p.streak)
	watching += 9000.0 * (1 + tags.size()); xp = int(xp * (1.0 + clampf((watching - 48000.0) / 400000.0, 0.0, 1.0)))
	_xp(xp); toast("+%d XP" % xp, "  ·  ".join(tags), 2.0, Color("ffd166")); _ach()

## The player threw a blow back.
func parried(r: Robot) -> void: if r == player and state == "live": _bump("parries"); _ach()

## Scrapped one of the other kind with it: that much closer to being able to use their version of it.
func _learn(id: String) -> void:
	if not pays() or not Defs.XENO_GUNS.has(id) or Game.learnt(id) >= Defs.LEARN: return
	Game.bump("vs_" + id); var n := Game.learnt(id); var them := Game.other(Game.data.kind); var theirs := Defs.gun_name(id, them).to_upper()
	if n >= Defs.LEARN: toast(theirs, "Unlocked: %d %ss scrapped with yours. It is in your loadout" % [n, Defs.KINDS[them].name], 5.0, Color("a78bff")); Sfx.play("buy")
	elif n % 10 == 0: toast("%s  %d/%d" % [theirs, n, Defs.LEARN], "%ss scrapped with your own version of it" % Defs.KINDS[them].name, 2.6, Color("a78bff"))

func _xp(n: int) -> void: xp_match += n; Game.add_xp(n)
func _ach() -> void:
	if not pays(): return
	for a: Dictionary in Game.check_achievements(): toast(a.name.to_upper(), "Achievement  ·  +%d tokens" % a.tokens, 4.0, Color("a78bff")); tokens_match += a.tokens; Sfx.play("buy")

func toast(text: String, sub := "", t := 2.0, col := Color.WHITE) -> void:
	toasts.push_front({text = text, sub = sub, t = t, col = col}); if toasts.size() > 3: toasts.pop_back()

# ---------------------------------------------------------------- results

func ranking() -> Array:
	var l := robots.duplicate()
	l.sort_custom(func(a, b): return a.kills > b.kills if a.kills != b.kills else a.deaths < b.deaths)
	return l

func _end_round() -> void:
	var winner := -1 # team, or robot in a free for all
	if ffa:
		var l := ranking(); var tie: bool = l.size() > 1 and l[0].kills == l[1].kills and l[0].deaths == l[1].deaths
		if tie: headline = "DRAW"
		else: l[0].wins += 1; winner = l[0].idx; headline = "%s TAKES THE ROUND" % l[0].callsign.to_upper()
	elif team_kills[0] == team_kills[1]: headline = "DRAW"
	else:
		var w := 0 if team_kills[0] > team_kills[1] else 1
		team_wins[w] += 1; winner = w; headline = "%s TAKES THE ROUND" % Defs.TEAM_NAME[w]
	var each := robots.map(func(r: Robot) -> Array: return [r.kills, r.deaths, r.total, r.wins])
	tell("over", [headline, winner, team_wins, each]); apply_round(headline, winner, team_wins, each)

func apply_round(head: String, winner: int, tw: Array, each: Array) -> void:
	Game.note("round %d over: %s" % [round_no, head]); state = "over"; clock = Replay.BOARD + replay.lasts(); headline = head; if tw.size() == 2: team_wins = tw.duplicate()
	for i in mini(each.size(), robots.size()): var e: Variant = each[i]; if e is Array and e.size() == 4: robots[i].kills = int(e[0]); robots[i].deaths = int(e[1]); robots[i].total = int(e[2]); robots[i].wins = int(e[3])
	var won := winner >= 0 and winner == (player.idx if ffa else player.team)
	if mallet and player.kills > 0 and ranking()[0] == player: _bump("bonk_rounds"); _ach()
	_xp(250 if won else 100); Sfx.play("win" if won else "lose"); Game.save()

func _match_over() -> bool:
	if round_no >= rules.rounds: return true
	var need := int(rules.rounds / 2) + 1
	if ffa: return robots.any(func(r): return r.wins >= need)
	return team_wins[0] >= need or team_wins[1] >= need

func _end_match() -> void:
	var winner := -1
	if ffa:
		var l := robots.duplicate(); l.sort_custom(func(a, b): return a.wins > b.wins if a.wins != b.wins else a.total > b.total)
		winner = l[0].idx; headline = "%s WINS THE MATCH" % l[0].callsign.to_upper()
	else:
		var w := 1 if team_wins[1] > team_wins[0] else 0
		if team_wins[0] == team_wins[1]:
			var tot := [0, 0]
			for r: Robot in robots: tot[r.team] += r.total
			w = 1 if tot[1] > tot[0] else 0
			if tot[0] == tot[1]: w = -1
		winner = w; headline = "%s WINS THE MATCH" % Defs.TEAM_NAME[w] if w >= 0 else "DRAWN MATCH"
	tell("done", [headline, winner]); apply_match(headline, winner)

func apply_match(head: String, winner: int) -> void:
	state = "done"; headline = head; var won := winner >= 0 and winner == (player.idx if ffa else player.team)
	_xp(600 if won else 250)
	if won: _bump("wins")
	_bump("matches"); _ach(); Game.save(); Sfx.play("win" if won else "lose"); finished.emit()
