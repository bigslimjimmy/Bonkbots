class_name Link extends Node
## Keeps one match the same on every Deck. Each Deck runs its own player; the host also runs the bots, the pickups, the
## clock and the score. Shots land for whoever fired them, and the damage is settled by the Deck that owns the target.

var g: Match
var waiting := {}          # host: players still building the arena
var _wait_t := 0.0
var _tick := 0
var _score := 0.0
var _clock := {}           # sender -> [offset, jitter] between its clock and ours
var _ghosts := {}          # shells flying here that belong to someone else
const DELAY := 55.0        # ms others are shown behind their real position, plus whatever the network wobbles
static var guns: Array = ["mallet"] + Defs.WEAPONS.keys()
static func _pack_gun(r: Robot) -> int: # what it holds, in one byte: five bits for the gun, one for who made it, two for the sight
	var id := "mallet" if r.cur == "mallet" else r.weapon_id(); return maxi(0, guns.find(id)) | (32 if r.gear().get("make", "") == "xeno" else 0) | (maxi(0, Defs.sights(id).find(r.sight())) << 6)

## What each message carries: i whole number, f number, s text, v vector, c colour, t transform, a list, d dictionary, b yes/no
const FORM := {"round": "ib", "ready": "ii", "items": "a", "go": "sf", "live": "", "over": "siaa", "done": "si", "score": "faa", "spawn": "ivvfi", "shot": "isa", "launch": "isvvi", "knock": "iivv", "burst": "isvi", "dash": "ivv", "snd": "svff", "ring": "vfcf", "wall": "t",
	"hurt": "ifissv", "shove": "iv", "stun": "iff", "eject": "i", "kit": "id", "die": "iissvvvdfi", "grab": "ii", "drop": "ivvd", "add": "isvvdi", "took": "ii", "on": "i", "off": "i", "gone": "", "says": "s",
	"blow": "iiiffvi", "felt": "iiif", # hand to hand: who is hit, by whom, with which blow, how hard, for how much, which way, at what height. What became of it: whose blow, on whom, how it went
	"leg": "iiisv", "arm": "iiisv", "doll": "iiisv", "zap": "isaf", "slow": "iff"} # energy weapons: who, which, where it went, how strong. A time lag for the robot's owner
const TYPES := {"i": [TYPE_INT], "f": [TYPE_FLOAT, TYPE_INT], "s": [TYPE_STRING], "v": [TYPE_VECTOR3], "c": [TYPE_COLOR], "t": [TYPE_TRANSFORM3D], "a": [TYPE_ARRAY], "d": [TYPE_DICTIONARY], "b": [TYPE_BOOL]}
const HOST_ONLY := ["round", "items", "go", "live", "over", "done", "score", "add", "took", "on", "off", "says"]
const OWNER_ONLY := ["kit", "spawn", "shot", "launch", "knock", "burst", "dash", "die", "grab", "drop",
	"leg", "arm", "zap", "doll"]

func _ready() -> void:
	process_physics_priority = 50
	Net.heard.connect(_heard); Net.state_in.connect(_state); Net.left.connect(_left)

func tell(kind: String, args: Array, sure := true) -> void: Net.send(kind, args, 0, sure)
## A message for the Deck that owns this robot.
func ask(r: Robot, kind: String, args: Array) -> void: Net.send(kind, args, r.pid if r.pid else 1)

## How far behind another Deck's robots are shown here, in seconds.
func lag(r: Robot) -> float: return 0.0 if r == null or r.mine or r.snaps.is_empty() else (DELAY + float(_clock.get(r.snaps[-1].from, [0.0, 0.0])[1]) * 1.3) / 1000.0

func bot(i: int) -> Robot: return g.robots[i] if i >= 0 and i < g.robots.size() else null

# ---------------------------------------------------------------- rounds

func hold() -> void: # host: the arena is up here; wait for the others
	waiting.clear(); for id: int in Net.peers: if g.robots.any(func(r: Robot) -> bool: return r.pid == id): waiting[id] = true
	_wait_t = 45.0; _maybe_go()

func _maybe_go() -> void:
	if g.state != "loading" or (waiting.size() and _wait_t > 0.0): return
	tell("items", [_items()]); tell("go", ["intro", Match.INTRO]); g.go()

func who_waits() -> String: return "" if waiting.is_empty() else Net.name_of(waiting.keys()[0])
func _items() -> Array: return g.pickups.filter(func(p: Dictionary) -> bool: return p.on or p.kind not in ["scrap", "gun", "drop"]).map(func(p: Dictionary) -> Array: return [p.id, p.kind, p.pos, p.up, p.gun, p.by, p.on])

func _catch_up(id: int) -> void: # someone who finished building after the start
	Net.send("items", [_items()], id); Net.send("go", [g.state, g.clock], id)
	for r: Robot in g.robots: if r.alive and r.pid != id: Net.send("spawn", [r.idx, r.global_position, r.up, 0.0, r.life], id)

func _left(id: int) -> void:
	waiting.erase(id); _maybe_go()
	for r: Robot in g.robots: if r.pid == id: r.pid = 0; r.mine = true; g.replay.keeps(r); r.snaps.clear(); r.brain = Bot.new(r, g.rules.diff); r.brain.reset(); r.taken_over(); var s := "%s left. A bot has the controls" % r.callsign; g.toast(s, "", 3.0); tell("says", [s])

# ---------------------------------------------------------------- where everyone is

func _physics_process(dt: float) -> void:
	if g.arena == null: return
	if g.host and g.state == "loading" and waiting.size(): _wait_t -= dt; if _wait_t <= 0.0: _maybe_go()
	if g.state in ["loading", "done"]: return
	_tick += 1
	if _tick % 2 == 0: # thirty times a second
		if g.host:
			for id: int in Net.peers: if not waiting.has(id): Net.send_state(_pack(id), id)
		else: Net.send_state(_pack(0), 1)
	if g.host:
		_score -= dt
		if _score <= 0.0: _score = 0.5; tell("score", [g.clock, g.team_kills, g.robots.map(func(r: Robot) -> Array: return [r.kills, r.deaths, r.total, r.wins])])

const SIZE := 43
const SLOWED := 1 << 14      # bits of the flags field: caught in a time lag
const RELOADS := 1 << 15
func _pack(to: int) -> PackedByteArray: return write(g.robots.filter(func(r: Robot) -> bool: return r.alive and (r.pid != to if g.host else r.mine)), Time.get_ticks_msec())
## Everything that shows of these robots at this moment.
static func write(l: Array, stamp: int) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(6 + l.size() * SIZE); b[0] = 83; b.encode_u32(1, stamp); b[5] = l.size(); var o := 6
	for r: Robot in l:
		b[o] = r.idx; b[o + 1] = r.life; var f := 0; var k := 0
		for on: bool in [r.on_floor, r.sliding > 0.0, r.striding, r.fire, r.ads, r.light_t > 0.0, r.protect_t > 0.0, r.stun_t > 0.0, r.sd_fuse > 0.0, r.wall_side < 0.0, r.wall_side > 0.0, r.hurt_t < 0.12]: f |= int(on) << k; k += 1
		if r.slow_t > 0.0: f |= SLOWED
		if r.reload_t > 0.0: f |= RELOADS
		b.encode_u16(o + 2, f); var p := r.global_position; b.encode_float(o + 4, p.x); b.encode_float(o + 8, p.y); b.encode_float(o + 12, p.z)
		var q := r.aim_basis.get_rotation_quaternion(); b.encode_s16(o + 16, int(q.x * 32000.0)); b.encode_s16(o + 18, int(q.y * 32000.0)); b.encode_s16(o + 20, int(q.z * 32000.0)); b.encode_s16(o + 22, int(q.w * 32000.0))
		b.encode_s16(o + 24, int(r.pitch * 10000.0)); var v := r.velocity.limit_length(250.0); for i in 3: b.encode_s16(o + 26 + i * 2, int(v[i] * 128.0))
		b[o + 32] = clampi(ceili(r.hull), 0, 255); b[o + 33] = clampi(ceili(r.shield), 0, 255); b[o + 34] = _pack_gun(r); b[o + 35] = int(clampf(r.wind, 0, 1) * 255); b[o + 36] = int(clampf(r.swing_t, 0, 1) * 255); b[o + 37] = r.mun
		b[o + 41] = r.leg_code() | r.arm_code() << 3 | int(r.kit_t > 0.0) << 5 | int(r.duck_k > 0.5) << 6 # what is missing, and whether that is being seen to
		b[o + 38] = r.duel.told(); b[o + 39] = clampi(int(r.duel.t * 100.0), 0, 255); b[o + 40] = clampi(int(r.duel.servo), 0, 255); b[o + 42] = clampi(int(r.duel.poise), 0, 255)
		o += SIZE
	return b

static func read(b: PackedByteArray, o: int, stamp: float, from: int) -> Dictionary:
	return {t = stamp, f = b.decode_u16(o + 2), p = Vector3(b.decode_float(o + 4), b.decode_float(o + 8), b.decode_float(o + 12)), q = Quaternion(b.decode_s16(o + 16), b.decode_s16(o + 18), b.decode_s16(o + 20), b.decode_s16(o + 22)), pitch = b.decode_s16(o + 24) / 10000.0, v = Vector3(b.decode_s16(o + 26), b.decode_s16(o + 28), b.decode_s16(o + 30)) / 128.0, hull = b[o + 32], shield = b[o + 33], gun = b[o + 34], wind = b[o + 35] / 255.0, swing = b[o + 36] / 255.0, mun = b[o + 37], act = b[o + 38], poise = float(b[o + 42]), limbs = b[o + 41], act_t = b[o + 39] / 100.0, servo = b[o + 40], from = from}

func _state(b: PackedByteArray, from: int) -> void:
	if b.size() < 6 or b[0] != 83 or b.size() != 6 + b[5] * SIZE or g.state == "loading" or g.replay.on: return
	var stamp := b.decode_u32(1); var off := float(Time.get_ticks_msec() - stamp); var c: Array = _clock.get_or_add(from, [off, 0.0])
	c[0] = off if off < c[0] else lerpf(c[0], off, 0.004); c[1] = maxf(absf(off - c[0]), lerpf(c[1], absf(off - c[0]), 0.02)); c[1] = minf(c[1], 160.0)
	for n in b[5]:
		var o := 6 + n * SIZE; var r := bot(b[o]); if r == null or r.mine or (g.host and r.pid != from) or not r.alive or r.life != b[o + 1]: continue
		var s := read(b, o, float(stamp), from)
		if not s.p.is_finite() or s.p.length_squared() > 4e6 or s.q.length_squared() < 1000.0: continue
		s.q = s.q.normalized()
		var l: Array = r.snaps; if l.size() and l[-1].t >= s.t: continue # arrived late
		l.append(s); if l.size() > 24: l.pop_front()

## The moment that is shown of another Deck's robots, by that Deck's clock.
func moment(from: int) -> float: var c: Array = _clock.get(from, [0.0, 0.0]); return Time.get_ticks_msec() - c[0] - DELAY - c[1] * 1.3

## Moves someone else's robot along the path its owner reported.
func follow(r: Robot, dt: float) -> void:
	for k in ["swing_t", "sd_fuse", "protect_t", "stun_t", "light_t", "throw_t"]: r.set(k, maxf(0.0, r.get(k) - dt))
	r.hurt_t += dt; r.fired_t += dt; var l: Array = r.snaps; if l.is_empty(): r.velocity = Vector3.ZERO; return
	var now := moment(l[-1].from)
	while l.size() > 2 and l[1].t <= now: l.pop_front()
	var a: Dictionary = l[0]; var b: Dictionary = l[1] if l.size() > 1 else a; var k := clampf((now - a.t) / maxf(1.0, b.t - a.t), 0.0, 1.0) if b.t > a.t else 0.0
	var pos: Vector3 = a.p.lerp(b.p, k); var late: float = (now - b.t) / 1000.0
	if late > 0.0: pos = b.p + b.v * minf(late, 0.12) # nothing newer yet: carry on the same way for a moment
	var old := r.global_position; r.aim_basis = Basis((a.q as Quaternion).slerp(b.q, k)).orthonormalized(); r.up = r.aim_basis.y; r.pitch = lerpf(a.pitch, b.pitch, k); r.velocity = a.v.lerp(b.v, k) if late < 0.4 else Vector3.ZERO
	r.global_transform = Transform3D(r.aim_basis, pos); if old.distance_to(pos) > 6.0: r.reset_physics_interpolation()
	var s: Dictionary = b if k > 0.5 else a; var f: int = s.f; r.on_floor = f & 1; r.sliding = 0.2 if f & 2 else 0.0; r.striding = f & 4; r.fire = f & 8; r.ads = f & 16
	r._legs(dt); r.report_leg(mini(s.limbs & 7, 4)); r.report_arm(mini(s.limbs >> 3 & 3, 2)); r.kit_t = 0.1 if s.limbs & 32 else 0.0
	if s.limbs & 64 or r.duck_k > 0.0: r.duck_k = move_toward(r.duck_k, 1.0 if s.limbs & 64 else 0.0, dt / float(Defs.DUCK.time)); r._kneel()
	if f & 32: r.light_t = 0.2
	if f & 64: r.protect_t = 0.1
	else: r.protect_t = 0.0
	if f & 128: r.stun_t = 0.1
	if f & SLOWED: r.slow_t = 0.1
	else: r.slow_t = 0.0
	if f & RELOADS: r.reload_t = maxf(0.05, r.reload_t - dt) if r.reload_t > 0.0 else float(r.weapon().get("reload", 1.0))
	else: r.reload_t = 0.0
	if f & 256 and r.sd_fuse <= 0.0: r.sd_fuse = 1.1
	if f & 2048 and r.hurt_t > 0.3: r.hurt_t = 0.0
	r.wall_side = -1.0 if f & 512 else (1.0 if f & 1024 else 0.0); r.hull = s.hull; r.shield = s.shield; r.wind = s.wind; r.mun = s.mun; if s.swing > r.swing_t + 0.05: r.swing_t = s.swing
	r.duel.servo = s.servo; r.duel.poise = s.poise; r.duel.seen(mini(s.act & 31, Duel.LAST), s.act_t + clampf((now - s.t) / 1000.0, -0.05, 0.12), dt, s.act >> 5)
	if s.gun != _pack_gun(r):
		var id: String = guns[mini(s.gun & 31, guns.size() - 1)]
		if id == "mallet": r.cur = "mallet"
		else: var ls := Defs.sights(id); r.cur = "main"; r.slots.main = {id = id, mag = 1, res = 0, make = "xeno" if s.gun & 32 else "anthro", sight = "" if ls.is_empty() else ls[mini(s.gun >> 6, ls.size() - 1)]}
		r.arm()

# ---------------------------------------------------------------- what happens

func _fits(kind: String, a: Array) -> bool:
	if not FORM.has(kind): return false
	var f: String = FORM[kind]; if f.length() != a.size(): return false
	for i in f.length():
		if not typeof(a[i]) in TYPES[f[i]]: return false
		if (a[i] is Vector3 and not a[i].is_finite()) or (a[i] is float and not is_finite(a[i])): return false
	return true

func _heard(kind: String, a: Array, from: int) -> void:
	if not _fits(kind, a): return
	if kind in HOST_ONLY and (g.host or from != 1): return
	var r: Robot = bot(a[0]) if FORM[kind].begins_with("i") and kind not in ["round", "ready", "add", "took", "on", "off"] else null
	if kind in OWNER_ONLY and (r == null or r.mine or (g.host and r.pid != from)): return
	if g.state == "loading" and kind not in ["round", "ready", "items", "go", "gone", "says", "kit"]: return
	match kind:
		"kit": r.loadout = g.issued(Net.safe_kit(a[1], r.look_def.kind)); if r.alive and r.cur == "mallet": r.arm() # its next robot brings something else
		"round": g.begin_round.call_deferred(a[0], a[1])
		"ready":
			if not g.host or a[0] != g.round_no: return
			if a[1] != g.arena.fingerprint(): var t := "Your arenas don't match: you need the same copy of the game"; g.toast(t, "", 8.0, Color("ff8a5a")); tell("says", [t])
			var late: bool = g.state != "loading"; waiting.erase(from); if late: _catch_up(from)
			else: _maybe_go()
		"items":
			for p: Dictionary in g.pickups: p.node.queue_free()
			g.pickups.clear()
			for e: Variant in a[0]: if e is Array and e.size() == 7 and Net._types(e, [TYPE_INT, TYPE_STRING, TYPE_VECTOR3, TYPE_VECTOR3, TYPE_DICTIONARY, TYPE_INT, TYPE_BOOL]): _add(e); if g.pickups.size(): g.pickups[-1].on = e[6]; g.pickups[-1].t = 0.0 if e[6] else Defs.HEAVY.first; g._look_of(g.pickups[-1])
		"go": g.go(); if a[0] != "intro": g.state = "live" if a[0] == "live" else "over"; g.clock = a[1]; Dolls.start(g.rules.minutes * 60.0 - g.clock)
		"live": if g.state == "intro": g.begin_play()
		"over": g.apply_round(a[0], a[1], a[2], a[3])
		"done": g.apply_match(a[0], a[1])
		"score":
			if g.state == "live": g.clock = a[0]
			if a[1].size() == 2: g.team_kills = [int(a[1][0]), int(a[1][1])]
			for i in mini(a[2].size(), g.robots.size()): var e: Variant = a[2][i]; if e is Array and e.size() == 4: var o: Robot = g.robots[i]; o.kills = int(e[0]); o.deaths = int(e[1]); o.total = int(e[2]); o.wins = int(e[3])
		"spawn": r.life = a[4]; r.spawn({pos = a[1], up = a[2].normalized(), yaw = a[3]})
		"hurt": if r and r.mine: r.hurt(clampf(a[1], 0, 999), bot(a[2]), a[3], a[4], a[5])
		"blow": if r and r.mine and bot(a[1]) and r.enemy_of(bot(a[1])): r.duel.later(lag(bot(a[1])), bot(a[1]), a[2], clampf(a[3], 0.0, 1.0), clampf(a[4], 0.0, 999.0), a[5].limit_length(1.0), a[6] if a[6] in [-1, 0, 1] else 9)
		"felt": if r and r.mine and bot(a[1]): r.duel.felt(bot(a[1]), a[2], clampf(a[3], 0.0, 1.0))
		"shove": if r and r.mine: r.shove(a[1].limit_length(60.0))
		"slow": if r and r.mine: r.slow(clampf(a[1], 0.0, 2.0), clampf(a[2], 0.3, 1.0))
		"eject": if r and r.mine and from == 1 and not g.host: r.eject()
		"stun": if r and r.mine: r.stun(clampf(a[1], 0, 4), a[2])
		"die": g.replay.note(kind, a); r.global_position = a[6]; r.velocity = a[5]; r.gun_left = a[7] if _gun_ok(a[7]) else {}; r.verdict = [clampf(a[8], 0.0, 99.0), clampi(a[9], 1, 99)]; r.die(bot(a[1]), a[2], a[3], a[4])
		"doll":
			var D := g.arena.dolls; if D and a[1] >= 0 and a[1] < D.groups.size() and a[3] in ["head", "core", "burst", "leg", "limb"]: var o := D.groups[a[1]].find(a[2]); if o: D.fell(o, a[3], a[4].limit_length(1.0))
		"grab": if g.host: for p: Dictionary in g.pickups: if p.id == a[1]: if p.on and r.alive and p.pos.distance_to(r.global_position) < 6.0: g.give(r, p); break
		"drop": if g.host and _gun_ok(a[3]): g._add_pickup("gun", a[1], a[2], a[3], a[0])
		"add": _add([a[0], a[1], a[2], a[3], a[4], a[5]])
		"took": for p: Dictionary in g.pickups: if p.id == a[0]: if bot(a[1]): g.give(bot(a[1]), p); break
		"on": for p: Dictionary in g.pickups: if p.id == a[0]: g.back(p); break
		"off": for p: Dictionary in g.pickups.filter(func(q: Dictionary) -> bool: return q.id == a[0]): Match.gone(p); g.pickups.erase(p)
		"gone": if g.host: _left(from)
		"says": g.toast(String(a[0]).left(80), "", 3.0)
		_: show(kind, a, r); g.replay.note(kind, a)

## What there is to see and hear of it, and nothing else.
func show(kind: String, a: Array, r: Robot) -> void:
	match kind:
		"shot": if r.alive and a[1] in guns: _shot(r, a[1], a[2])
		"launch": if a[1] in ["missile", "rocket", "explosive", "stun"] or Energy.SHELLS.has(a[1]): _ghosts[[a[0], a[4]]] = g.launch(a[1], a[2], a[3], r, true); if a[1] == r.loadout.get("mun", ""): r.throw_t = 0.3
		"knock": var s: Variant = _ghosts.get([a[0], a[1]]); if is_instance_valid(s): s.global_position = a[2]; s.vel = a[3].limit_length(80.0) # it hit a robot over there
		"dash": g.fx.dash(a[1], a[2].limit_length(1.0), r.up, r.build.kind == "xeno")
		"burst":
			var s: Variant = _ghosts.get([a[0], a[3]]); _ghosts.erase([a[0], a[3]]); if is_instance_valid(s): s.queue_free()
			if Energy.SHELLS.has(a[1]): Energy.land(g, r, a[1], a[2])
			else: Shell.show_burst(g, a[1], a[2])
		"snd": Sfx.play(a[0], a[1], clampf(a[2], -40, 8), clampf(a[3], 0.2, 4.0))
		"ring": g.fx.shell(a[0], clampf(a[1], 0.1, 30), a[2], clampf(a[3], 0.05, 2))
		"wall": g.firewall(a[0], true)
		"zap": if r.alive and Energy.is_one(a[1]) and a[2].size() <= 6 and a[2].all(func(q: Variant) -> bool: return q is Vector3 and q.is_finite()): r.energy.seen(a[1], a[2], clampf(a[3], 0.0, 1.0))
		"leg":
			if a[1] <= 0: r.regrow()
			elif a[1] < 5: r.lose_leg(bot(a[2]), a[3], a[4].limit_length(1.0), a[1])
		"arm":
			if a[1] <= 0: r.regrow_arm()
			elif a[1] > r.arm_code(): r.lose_arm(bot(a[2]), a[3], a[4].limit_length(1.0))

func _gun_ok(d: Dictionary) -> bool: return d.get("id") is String and Defs.WEAPONS.has(d.id) and d.get("mag") is int and d.get("res") is int and d.get("make", "") is String and d.get("sight", "") is String
func _add(e: Array) -> void: if Defs.PICKUPS.has(e[1]) and (e[1] != "gun" or _gun_ok(e[4])): g._add_pickup(e[1], e[2], e[3], e[4], e[5], e[0])

func _shot(r: Robot, id: String, ends: Array) -> void:
	r.fired_t = 0.0; var gk: Dictionary = Models.GUNS[r.rig.gun_key if r.rig.holding == id else id]; var tip := Vector3(0, gk.bore, gk.muz); var m: Vector3 = r.rig.gun.global_transform * tip; var alien: bool = r.rig.holding == id and str(r.rig.gun_key).begins_with("xeno_")
	Sfx.shot(id, m, r.idx, alien); g.fx.muzzle(r.rig.gun, tip, r.view_dir(), id, false, alien); if not alien: g.fx.case_out(r.rig.gun, id, r.velocity)
	for i in mini(ends.size(), 5):
		if not ends[i] is Vector3 or not (ends[i] as Vector3).is_finite(): continue
		var d: Vector3 = (ends[i] - m).normalized(); g.fx.tracer(m, ends[i], r._tracer(id), id, alien, r); var h := r._ray(ends[i] - d * 0.4, ends[i] + d * 0.4, 7) # what it struck, for the mark
		if h and (h.has("doll") or h.collider is Robot): g.fx.strike(ends[i], h.normal, d, i > 2, alien)
		elif h: g.fx.hit(ends[i], h.normal, d, id, i > 2, alien)
