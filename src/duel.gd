class_name Duel extends RefCounted
## Fighting with something in your hands that isn't a gun: lock on, light and heavy blows, guard, parry, dodge, and the servo power all of it is
## paid with. One of these belongs to every robot. It goes by the `duel` table of whatever is held, so a new weapon only needs its numbers there.
## The Deck that owns a robot runs this; the others are told `act` and `t` along with its position and only show them. A blow is settled by whoever
## it lands on, on their own Deck: a parry counts if it looked right to the one who made it.

enum {IDLE, SLASH, BACKSLASH, SMASH, WIND, HEAVY, GUARD, DODGE, REEL, FLINCH, RIPOSTE, PARRY, BLOCK, CLASH, SWEEP, TRIP, CHOP, POKE, HEW, HEWBACK, RISE}
const LAST := RISE         # the highest of them: five bits is all there is room for online
enum {HIT, BLOCKED, PARRIED, MISSED, BROKE, SPINE, TRIPPED, SEVERED, STAGGERED} # what became of a blow
const STRIKES := [SLASH, BACKSLASH, SMASH, HEAVY, RIPOSTE, SWEEP, CHOP, POKE, HEW, HEWBACK, RISE]
const HEAVIES := [HEAVY, HEW, HEWBACK, RISE]  # the ones that are wound up
const DOWN := [SMASH, HEAVY, RIPOSTE, CHOP, POKE, RISE] # the ones that find a single robot. A swing across meets everybody
## Locked on, the weapon is held where one draws it: up, down or to a side, as seen by whoever holds it. A blow comes from there and goes through to the other
## side, and a guard keeps out what comes from there. MID: nobody has said, and everything is as it is without drawing.
enum {MID, HIGH, LOW, LEFT, RIGHT}
const LIGHTS := {HIGH: CHOP, LOW: SWEEP, LEFT: BACKSLASH, RIGHT: SLASH}
const GREAT := {MID: HEAVY, HIGH: HEAVY, LOW: RISE, LEFT: HEWBACK, RIGHT: HEW}

var r: Robot
var act := IDLE
var t := 0.0               # seconds into it
var last := 0.0            # how long it goes on, for those that aren't in the weapon's table
var servo := 100.0
var foe: Robot             # locked on to
var way := Vector3.ZERO    # which way it dodges, in the world
var serial := 0            # counts its blows, so that a bot thinks about each one once
var stop := 0.0            # the moment both stand still when a blow connects
var poise := 72.0          # how much weight of blows it still takes before it staggers
var tired := 0.0           # just ran dry: for the read-out
var raised := 9.0          # how long the guard has been up
var lowered := 9.0         # how long it was down before that
var line := MID            # which way the weapon is drawn
var freely := false        # drawn without being locked on to anybody: behind a guard, for somebody who looks out of its eyes
var tall := 0.0            # how high the blow under way comes in: -1 at the feet, 0 at the body, 1 at the head. Drawing up or down meanwhile steers it
# intent
var light := false
var guard := false
var dodge := false
var sweep := false
var poke := false

var _want := IDLE          # pressed a moment too early: done as soon as it can be
var _want_t := 0.0
var _fire := false
var _hit := false
var _power := 0.0
var _rest := 0.0
var _calm := 0.0           # how long its servos have been left in peace
var _pwait := 0.0
var _chain := 0
var _chain_t := 9.0
var _at: Robot             # who this blow is meant for
var _poise := 0.0          # how much it shrugs off before the next hit stops it
var _due: Array = []       # blows from other Decks, waiting until they are seen to land
var _locked := false       # on another Deck: is it locked on to somebody

func _init(robot: Robot) -> void: r = robot
func reset() -> void: act = IDLE; t = 0.0; servo = most(); foe = null; stop = 0.0; poise = steady(); raised = 9.0; lowered = 9.0; light = false; guard = false; dodge = false; sweep = false; poke = false; line = MID; freely = false; tall = 0.0; _want = IDLE; _fire = false; _hit = false; _rest = 0.0; _chain_t = 9.0; _at = null; _due.clear(); tired = 0.0

## Is it holding something to duel with?
func on() -> bool: return r.cur == "mallet" or (r.slots.has(r.cur) and r.weapon().has("duel")) # before its first spawn a robot has nothing at all
func table() -> Dictionary: return r.weapon().get("duel", Defs.HAMMER.duel)
## What is told about it online in one byte.
func told() -> int: return act | (line + 1 if locked() else 0) << 5
func says() -> Dictionary: return r.weapon().get("say", Defs.HAMMER.say)
func most() -> float: return float(Defs.DUEL.servo) + r.gain("agility", "servo")
func steady() -> float: return float(Defs.DUEL.poise.pool) + maxi(0, r.lvl("strength") - Defs.TRAIT_MIN) * float(Defs.DUEL.poise.brawn)
## How long a blow of that power holds both of them still.
static func freeze(power: float) -> float: return lerpf(Defs.DUEL.stop.light, Defs.DUEL.stop.heavy, clampf(power, 0.0, 1.0))
func striking() -> bool: return act in STRIKES
## Does it stand ready for one opponent? Locked on to somebody further off it still runs and walks as it does with nobody about, until it draws.
func locked() -> bool: return (line != MID or (is_instance_valid(foe) and foe.global_position.distance_squared_to(r.global_position) < 60.0)) if r.mine else _locked
func open() -> bool: return act == REEL and r.alive
func guarding() -> bool: return act == GUARD or act == BLOCK
func loose() -> bool: return act in [IDLE, GUARD, WIND, PARRY, BLOCK] # may turn as it likes
## Can't do anything of its own just now: hit, or in the middle of a blow it has to see through.
func stuck() -> bool: return act in [REEL, FLINCH, TRIP] or (striking() and t < float(row(table(), act).up) + float(row(table(), act).down) * float(Defs.DUEL.cancel))
## How it rolls with that weight in its hands.
func tier() -> int: return clampi(int(table().get("mass", 1)) - int(r.lvl("agility") >= 4), 0, 2)
func rolls() -> Dictionary: return Defs.DUEL.dodge.tiers[tier()]
## Which way a blow comes round, seen from whoever strikes it: 1 to the left, -1 to the right, 0 straight down.
static func swing(a: int) -> float: return {SLASH: 1.0, SWEEP: 1.0, HEW: 1.0, BACKSLASH: -1.0, HEWBACK: -1.0}.get(a, 0.0)
## How high it comes in if nobody steers it.
static func level(a: int) -> int: return {SMASH: 1, HEAVY: 1, CHOP: 1, SWEEP: -1, RISE: -1}.get(a, 0)
func safe() -> bool: return r.dash_t > 0.04 or (act == DODGE and t >= float(rolls().safe[0]) and t <= float(rolls().safe[1])) or (act == RIPOSTE and t < float(table().riposte.up) + 0.15)
## The row of the table this blow goes by.
static func row(w: Dictionary, a: int) -> Dictionary:
	match a:
		SLASH: return w.light[0]
		BACKSLASH: return w.light[1]
		SMASH: return w.light[2]
		HEAVY: return w.heavy
		RIPOSTE: return w.riposte
		SWEEP: return w.sweep
		CHOP: return w.chop
		POKE: return w.poke
		HEW, HEWBACK: return w.hew
		RISE: return w.rise
	return {}
static func worth(v: Variant, k: float) -> float: return lerpf(v[0], v[1], k) if v is Array else float(v)
## Seconds until the blow that is under way lands. Under nought: it has.
func due() -> float: return float(row(table(), act).up) - t if striking() else 9.0

func _go(a: int, len_ := 0.0) -> void: act = a; t = 0.0; last = len_

# ---------------------------------------------------------------- every tick, on the Deck that owns the robot

func tick(dt: float) -> void:
	for q: Array in _due.duplicate():
		q[0] -= dt; if q[0] > 0.0: continue
		_due.erase(q); if is_instance_valid(q[1]): struck(q[1], q[2], q[3], q[4], q[5], q[6])
	if not r.alive: return
	var D := Defs.DUEL; var w := table(); var edge := r.fire and not _fire; _fire = r.fire; tired = maxf(0.0, tired - dt)
	if foe == null and not freely: line = MID
	if r.handless: light = false; edge = false; sweep = false; poke = false; guard = false; r.wind = 0.0
	if light or edge or dodge or sweep or poke: _want = DODGE if dodge else (POKE if poke else (SWEEP if sweep else (SLASH if light else WIND))); _want_t = D.buffer; r.kit_t = 0.0
	light = false; dodge = false; sweep = false; poke = false; _want_t -= dt; if _want_t <= 0.0: _want = IDLE
	if r.stun_t > 0.0 and act != REEL: act = FLINCH; t = 0.0; last = r.stun_t; r.wind = 0.0
	if stop > 0.0: dt *= 0.08 # Robot counts it down
	t += dt; _rest -= dt; _chain_t += dt; _pwait -= dt
	if _pwait <= 0.0: poise = minf(steady(), poise + float(D.poise.rate) * dt)
	if guarding(): raised += dt
	else: lowered += dt
	if _rest > 0.0: _calm = 0.0
	else: _calm += dt; servo = minf(most(), servo + lerpf(D.regen[0], D.regen[1], smoothstep(0.0, float(D.swell), _calm)) * (float(D.held) if guarding() else 1.0) * dt) # a real pause is worth more than two short ones
	match act:
		IDLE, GUARD, PARRY, BLOCK:
			if act in [PARRY, BLOCK] and (t >= last or (not guard and t >= (0.12 if act == PARRY else 0.08))): lowered = 0.0 if act == BLOCK and not guard else lowered; _go(GUARD if guard else IDLE) # let go of, it comes down at once
			if _take(w): return
			if act == GUARD and r.armless: _go(IDLE); lowered = 0.0 # it takes two to hold that against anybody
			if act == IDLE and guard and servo > 0.0 and not r.down() and not r.armless and r.kit_t <= 0.0:
				_go(GUARD); if lowered >= float(D.again): raised = 0.0; lowered = 0.0; r._say("draw", r.chest(), -12.0, 1.25)
			elif act == GUARD and not guard and (raised >= float(D.least) or _want != IDLE): _go(IDLE); lowered = 0.0 # a tap is enough for a parry
		WIND:
			if _want == DODGE and _take(w): r.wind = 0.0; return
			if r.fire: r.wind = minf(1.0, r.wind + dt / float(w.full) * (1.0 + r.gain("strength", "wind")))
			elif t < float(D.tap): r.wind = 0.0; _strike(w, _next())
			else: _power = r.wind; r.wind = 0.0; _strike(w, GREAT[line])
		DODGE: if t >= float(rolls().t): _go(IDLE)
		REEL, FLINCH, CLASH, TRIP: if t >= last: _go(IDLE)
		_:
			var m := row(w, act); var left := float(m.up) - t
			if left > 0.06 and is_instance_valid(_at) and _at.alive: _turn(_at, dt)
			if not _hit: _bend(dt)
			if not _hit and left <= 0.0: _hit = true; _land(w, m)
			if t >= float(m.up) + float(m.down): _go(IDLE)
			elif t >= float(m.up) + float(m.down) * float(D.cancel) and (_want != IDLE or guard): _go(IDLE); _take(w)

## Does what was asked for, if that can be done now.
func _take(w: Dictionary) -> bool:
	if _want == IDLE or r.down(): return false
	var a := _want
	if a == DODGE:
		if not r.on_floor: return false
		if servo <= 0.0: _dry(); return false
		_want = IDLE; _dodge(); return true
	var o := opening(w)
	if o: _want = IDLE; _at = o; foe = o if foe else null; _strike(w, RIPOSTE); return true
	if servo <= 0.0: _dry(); return false
	_want = IDLE
	if a == WIND: _go(WIND); r.wind = 0.0; _poise = float(w.get("poise", 0.0))
	else: _strike(w, a if a in [SWEEP, POKE] else _next())
	return true

func _dry() -> void: _want = IDLE; tired = 0.5; if r.pilot: Sfx.play("deny", null, -12.0)
func _pay(cost: float) -> void: servo = maxf(0.0, servo - cost); _rest = Defs.DUEL.rest if servo > 0.0 else Defs.DUEL.spent
func _next() -> int: var n: int = LIGHTS.get(line, [SLASH, BACKSLASH, SMASH][_chain if _chain_t < float(Defs.DUEL.chain) else 0]); return n
## Drawn up or down on its way, a blow goes there; anywhere else and it goes where it was going.
func _bend(dt: float) -> void: tall = move_toward(tall, {HIGH: 1.0, LOW: -1.0}.get(line, float(level(act))) if act != RIPOSTE else 0.0, dt / float(Defs.DUEL.line.bend))
func height() -> int: return roundi(tall)

func _strike(w: Dictionary, a: int) -> void:
	var m := row(w, a); if a != RIPOSTE: _at = mark(w)
	if a not in HEAVIES: _power = {SMASH: 0.45, RIPOSTE: 1.0, CHOP: 0.25}.get(a, 0.12); _poise = float(w.get("poise", 0.0))
	_pay(worth(m.cost, _power)); _go(a); _hit = false; tall = float(level(a)); serial += 1; r.protect_t = 0.0; r.sliding = 0.0
	if a in [SLASH, BACKSLASH, SMASH]: _chain = (a - SLASH + 1) % 3; _chain_t = -float(m.up)
	else: _chain = 0
	r._say(says().swing, r.chest(), -3.0 + _power * 5.0, (1.22 if r.bat() != "hammer" else 1.02) - _power * 0.42 - (0.14 if a == SWEEP else 0.0) + (0.16 if a == POKE else 0.0))

func _dodge() -> void:
	var D: Dictionary = Defs.DUEL.dodge; way = r.aim_basis.x * r.mv.x - r.aim_basis.z * r.mv.y; var still := way.length() < 0.25
	way = (r.aim_basis.z if still else way).normalized(); _power = float(D.back) if still else 1.0
	_pay(D.cost); _go(DODGE); r.sliding = 0.0; r._say("dash", r.global_position, -17.0, 0.70 - tier() * 0.08); r._say("land", r.global_position, -13.0 + tier(), 1.5 - tier() * 0.15)

func _turn(o: Robot, dt: float) -> void:
	var l := r.aim_basis.inverse() * (o.chest() - r.chest()); var most_ := float(Defs.DUEL.turn) * dt; r.look(clampf(atan2(-l.x, -l.z), -most_, most_), 0.0)

## Who a blow is meant for: the one it is locked on to, or whoever stands nearest in front.
func mark(w: Dictionary) -> Robot:
	if foe and is_instance_valid(foe) and foe.alive and foe.chest().distance_to(r.chest()) < float(w.carry) * 1.6: return foe
	var best: Robot = null; var bs := 1e9
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var v := o.chest() - r.chest(); var d := v.length(); var ahead := v.dot(-r.aim_basis.z) / maxf(d, 0.1)
		if d > float(w.carry) or ahead < 0.25: continue
		var s := d * (1.6 - ahead * 0.6); if s < bs and not r._ray(r.chest(), o.chest(), 1): bs = s; best = o
	return best

## Somebody staggering within reach, there to be sent off for good.
func opening(w: Dictionary) -> Robot:
	for o: Robot in r.game.robots:
		if o == r or not o.alive or not r.enemy_of(o) or not o.duel.open(): continue
		var v := o.chest() - r.chest(); var d := v.length()
		if d < float(w.riposte.reach) + 0.7 and (o == foe or v.dot(-r.aim_basis.z) > d * 0.25) and not r._ray(r.chest(), o.chest(), 1): return o
	return null

# ---------------------------------------------------------------- how it moves meanwhile

## What is left of the run speed.
func pace() -> float:
	match act:
		IDLE: return 1.0
		GUARD, BLOCK, PARRY: return 0.52
		WIND: return 0.50
		DODGE, REEL: return 0.0
		FLINCH, CLASH, TRIP: return 0.25
	return 0.30

## Takes over the feet where the blow or the dodge does. hv: the speed along the ground.
func steer(hv: Vector3, dt: float) -> Vector3:
	if act == DODGE:
		var D := rolls(); var k := t / float(D.t); var d := (way - r.up * way.dot(r.up)).normalized(); return d * float(D.speed) * _power * (1.0 - 0.72 * smoothstep(0.35, 1.0, k))
	if act in [REEL, FLINCH, BLOCK, CLASH, TRIP]: return hv.move_toward(Vector3.ZERO, (17.0 if act != TRIP else 9.0) * dt) # slides on its heels, or its front
	if striking() and not _hit: # steps into it
		var f := -r.aim_basis.z; var left := maxf(due(), 0.05); var go := 2.4
		if is_instance_valid(_at) and _at.alive:
			var to := _at.global_position - r.global_position; to -= r.up * to.dot(r.up); var gap := to.length()
			if gap > 0.1 and gap < float(table().carry) * 1.6: f = to / gap; go = clampf((gap - 1.55) / left, 0.0, 10.5)
		return hv.move_toward(f * go, 85.0 * dt)
	return hv

# ---------------------------------------------------------------- blows

func _land(w: Dictionary, m: Dictionary) -> void:
	var f := -r.aim_basis.z; var from := r.chest(); var reach := float(m.get("reach", w.reach)) + (0.35 * _power if act in HEAVIES else 0.0); var met := []
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var v := o.chest() - from; var h := v.dot(r.up); var flat := v - r.up * h; var d := flat.length()
		if d > reach or absf(h) > (1.9 if r.on_floor else 2.6) or (d > 0.6 and flat.dot(f) < d * float(m.arc)) or r._ray(from, o.chest(), 1): continue
		met.append([d if o != _at else -1.0, o, flat / d if d > 0.05 else f])
	met.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cleave: float = float(w.get("cleave", 0.0)) if act == HEAVY else (0.65 if act in [HEW, HEWBACK] else 0.0); var one := act in DOWN and cleave <= 0.0; var h_ := height()
	var hurts := worth((m if act != SWEEP or h_ < 0 else w.light[0]).dmg, _power) * (clampf(1.0 + float(Defs.DUEL.line.worth) * (h_ - (level(act) if act != SWEEP or h_ < 0 else 0)), 0.7, 1.3) if act != RIPOSTE else 1.0) # a sweep that is brought up off the ground is a cut like any other
	if one: met = met.slice(0, 1) # straight down lands on one of them; a swing across meets everybody, and so does anything heavy enough
	for i in met.size():
		(met[i][1] as Robot).duel.struck(r, act, _power, hurts * r.brawn("mallet") * r.dmg_mul * (1.0 if r.on_floor else 1.2) * (float(Defs.ARM.weak) if r.armless else 1.0) * (cleave if cleave > 0.0 and i > 0 else 1.0), met[i][2], h_)
	if r.arena.dolls and (met.is_empty() or act not in DOWN):
		var toys := r.arena.dolls.reach(from, f, reach, float(m.arc)); if act in DOWN: toys = toys.slice(0, 1)
		for o: Dolls.Doll in toys: var d := (Dolls.chest(o) - from).normalized(); r.game.fx.strike(Dolls.chest(o) - d * 0.3, -d, d); Sfx.play("clang", Dolls.chest(o), -5.0, 0.8); r.arena.dolls.hurt(o, hurts * r.brawn("mallet") * 1.3, "head" if h_ > 0 else "limb", d, r)
		if toys: return
	if met.is_empty() and (act in HEAVIES or act == SMASH): _bounce(reach, float(r.weapon().get("bounce", 0.0)))

## It bounces: bonk a wall, or the ground when looking down at it or out of a jump, and off you go.
func _bounce(reach: float, k: float) -> void:
	var from := r.eye(); var d := r.view_dir() if r.on_floor else (-r.aim_basis.z - r.up * 1.7).normalized(); var h := r._ray(from, from + d * (reach + 1.1), 1)
	if h.is_empty() and r.on_floor and d.dot(r.up) < -0.35: h = r._ray(from, from + (d - r.up).normalized() * (reach + 1.1), 1) # downhill the ground falls away from where it looks
	if h.is_empty(): return
	r.shove(h.normal * lerpf(5.0, 17.0, _power) * k); r._ring(h.position, 1.6 + _power * 2.0, Color("ff8a7a"), 0.3)
	if k <= 0.0: return
	if k >= 1.0: r._say("boing", h.position, 1.0, 1.3 - _power * 0.5)
	else: r._say(says().block, h.position, 1.0, 0.95 - _power * 0.2); r.game.fx.sparks(h.position, h.normal, Color("ffc27a"), false) # steel leaves a mark
	if r.pilot: r.pilot.shake(0.3 + _power * 0.5)

## Which ways of holding a guard a blow runs into, for whoever it is meant for: where it comes from, and where it ends up if it was steered.
func arrives(by: Robot, kind: int, high: int) -> Array:
	if kind == POKE: return [] # past any blade that is held off to a side
	var l := []; var side := (by.aim_basis.x * swing(kind)).dot(r.aim_basis.x) if kind != SWEEP else 0.0
	if side != 0.0: l.append(RIGHT if side > 0.0 else LEFT)
	for h: int in [level(kind), high]: if h != 0 and (HIGH if h > 0 else LOW) not in l: l.append(HIGH if h > 0 else LOW)
	return l
## What a guard does about it: 0 nothing, 1 what any guard does, 2 it was held exactly there.
func covers(by: Robot, kind: int, high: int) -> int:
	if line != MID: return 2 if line in arrives(by, kind, high) else 0
	return 0 if kind == SWEEP and high < 0 and raised > float(Defs.DUEL.parry) else 1 # held up in the middle it keeps nothing off the ankles

## A blow arrives. by: whose. kind: which of the acts. high: at what height, 9 as it does by itself. Asks the owner of this robot if that is another Deck.
func struck(by: Robot, kind: int, power: float, amt: float, dir: Vector3, high := 9) -> void:
	if not r.alive or r.protect_t > 0.0 or r.game.state != "live": return
	if not r.mine: r.game.link.ask(r, "blow", [r.idx, by.idx, kind, power, amt, dir, high]); return
	var D := Defs.DUEL; var w: Dictionary = by.duel.table(); var m := row(w, kind); if m.is_empty(): return
	if high == 9: high = level(kind)
	var weight := worth(m.weight, power) * by.brawn("heave"); var push := worth(m.push, power) * by.brawn("heave"); var lift := worth(m.lift, power) * by.brawn("heave"); var at := r.chest() - dir * 0.45
	if safe() or (kind == SWEEP and high < 0 and not r.on_floor): by.duel.felt(r, MISSED, power); return # rolled through it, or jumped over it
	var round_ := -by.aim_basis.x * swing(kind) # which way the head of it travels
	var good := covers(by, kind, high) if guarding() and dir.dot(-r.aim_basis.z) < -float(D.face) and kind != RIPOSTE else 0
	if good > 0:
		if raised <= float(D.line.parry if good == 2 and r.brain == null else D.parry) + (0.0 if by.mine else 0.05):
			servo = minf(most(), servo + float(D.gain)); _go(PARRY, 0.30); _rest = 0.0; poise = steady(); stop = freeze(1.0); r._say("parry", at, 3.0); r._ring(at, 1.5, Color("fff0b8"), 0.22); r.game.fx.sparks(at, -dir, Color("ffe08a"), true); r.game.fx.light(at, Color("ffe08a"), 4.0, 6.0, 0.14)
			if r.pilot: r.pilot.felt(PARRIED, power); r.game.parried(r)
			by.duel.felt(r, PARRIED, power); return
		servo -= weight * (1.0 if good == 1 else float(D.line.weight)); _rest = D.rest; r.rig.jolt(dir, 0.5 + power * 0.5); r.shove(dir * push * (0.45 if good == 1 else 0.25)); r._say(by.duel.says().block, at, 0.0 + power * 3.0, 1.12 - power * 0.25); r.game.fx.sparks(at, -dir, Color("ffc27a"), false)
		if servo <= 0.0:
			servo = 0.0; _rest = D.spent; _go(REEL, D.broken); r._say("shield_down", at, -4.0, 0.7); r._ring(at, 1.8, Color("ff8a5a"), 0.3); by.duel.felt(r, BROKE, power)
			if r.pilot: r.pilot.felt(BROKE, power)
			return
		_go(BLOCK, 0.20); stop = D.stop.guard; by.duel.felt(r, BLOCKED, power)
		if r.pilot: r.pilot.felt(BLOCKED, power)
		if good == 1: r.hurt(amt * float(w.guard), by, by.weapon_id(), "limb", dir)
		return
	if act == TRIP: amt *= float(D.trip.hurt)
	var with := by.weapon_id() if kind != RIPOSTE else "riposte"
	if kind == SWEEP and high < 0: _swept(by, dir, round_, push, lift, amt, with); return
	var spine: bool = kind != RIPOSTE and act != TRIP and dir.dot(-r.aim_basis.z) > float(D.spine); var tough := false
	if on() and not spine and ((act == WIND and r.wind >= float(D.armour)) or (striking() and t < float(row(table(), act).up) + 0.10)): _poise -= weight; tough = _poise > 0.0 # the weight of what it is swinging carries it through
	if spine: amt *= float(D.back)
	var falls_apart := false
	if on() and not tough and act != TRIP:
		poise -= weight * (float(D.poise.spine) if spine else 1.0); _pwait = D.poise.wait; falls_apart = poise <= 0.0 and act != REEL and kind != RIPOSTE; r.wind = 0.0; _want = IDLE
		if falls_apart: poise = steady(); _go(REEL, D.poise.reel); r._say("shield_down", r.chest(), -6.0, 0.6); r._ring(r.chest(), 1.6, Color("ffb15a"), 0.3)
		else: _go(FLINCH, float(D.flinch) + power * 0.30 + (0.18 if spine else 0.0))
	stop = freeze(1.0 if spine or falls_apart else power) if not tough else float(D.stop.guard)
	r.shove((dir * push + r.up * lift) * (0.2 if tough else 1.0) + round_ * push * (0.1 if tough else 0.45))
	r._ring(r.chest(), (1.0 + power * 2.2) * by.brawn("heave"), Color("ffe08a") if not spine else Color("ff5a4a"), 0.25); r._say(by.duel.says().hit, r.chest(), 1.0 + power * 3.0, 1.32 - power * 0.5 - by.lvl("strength") * 0.03)
	if spine: r._say("crunch", r.chest(), 4.0, randf_range(0.94, 1.06)); r.game.fx.sparks(r.chest() - dir * 0.3, -dir, Color("ffc27a"), true); r.game.fx.light(r.chest() - dir * 0.4, Color("ff9a5a"), 3.0, 5.0, 0.14)
	by.duel.felt(r, SPINE if spine else (STAGGERED if falls_apart else HIT), power)
	if r.pilot: r.pilot.struck(dir, round_, power, spine)
	if falls_apart and r.pilot: r.pilot.felt(STAGGERED, power)
	r.hurt(amt, by, with, m.zone if high == level(kind) else ["leg", "core", "head"][high + 1], dir)
	# round from the side of the free hand, or hard enough from anywhere: there goes the arm
	if r.alive and not r.handless and r.shield <= 0.0 and kind != RIPOSTE and (amt >= float(Defs.ARM.blow) or (round_.dot(r.aim_basis.x) * (-1.0 if r.armless else 1.0) > 0.35 and r.hull <= r.hull_max * float(Defs.ARM.second if r.armless else Defs.ARM.at))):
		r.lose_arm(by, with, (dir * 0.4 + round_ + r.up * 0.2).normalized()); stop = freeze(1.0); by.duel.felt(r, SEVERED, power)

## Round the ankles. Whoever stands on them goes down, and slides the way the blow went.
func _swept(by: Robot, dir: Vector3, round_: Vector3, push: float, lift: float, amt: float, with: String) -> void:
	var D := Defs.DUEL; var falls := r.steady <= 0.0 and not r.down() and act != TRIP; var at := r.global_position + r.up * 0.35 - dir * 0.3
	r.shove(round_ * push + dir * push * 0.35 + r.up * lift); r._say(by.duel.says().hit, at, -1.0, 1.35); r.game.fx.sparks(at, -dir, Color("ffc27a"), false); r._ring(at, 1.1, Color("ffe08a"), 0.2)
	if falls: r.wind = 0.0; _want = IDLE; r.trip(float(D.trip.t)); _go(TRIP, float(D.trip.all)); stop = freeze(0.6)
	by.duel.felt(r, TRIPPED if falls else HIT, 0.2)
	if r.pilot: r.pilot.felt(TRIPPED if falls else HIT, 0.2)
	r.hurt(amt, by, with, "leg", dir)

## From another Deck, where its owner still shows a moment in the past here: it lands when it is seen to.
func later(wait: float, by: Robot, kind: int, power: float, amt: float, dir: Vector3, high := 9) -> void:
	if by == null or not by.alive or kind not in STRIKES: return
	if on(): _due.append([clampf(wait, 0.0, 0.3), by, kind, power, amt, dir, high])
	else: struck(by, kind, power, amt, dir, high)

## What became of a blow of its own. Runs on the attacker's Deck.
func felt(o: Robot, what: int, power: float) -> void:
	if not r.alive: return
	if not r.mine: r.game.link.ask(r, "felt", [r.idx, o.idx, what, power]); return
	match what:
		HIT: stop = freeze(power)
		SPINE, SEVERED, BROKE, STAGGERED: stop = freeze(1.0)
		TRIPPED: stop = freeze(0.6)
		BLOCKED: stop = Defs.DUEL.stop.guard; r.rig.jolt(o.chest() - r.chest(), -0.5); if act in [SLASH, BACKSLASH, SMASH, CHOP, POKE]: _go(CLASH, Defs.DUEL.clash); _chain_t = 9.0 # rubber on a braced arm: it comes straight back
		PARRIED: r.wind = 0.0; _want = IDLE; _go(REEL, Defs.DUEL.reel); _rest = Defs.DUEL.rest; r.shove((r.chest() - o.chest()).normalized() * 4.0); r.rig.jolt(r.chest() - o.chest(), 1.2)
	if r.pilot: r.pilot.landed_blow(o, what, power)

# ---------------------------------------------------------------- the others see

## Another Deck says what its robot is up to. drawn: 0 it isn't locked on to anybody, else which way it holds its weapon, and one.
func seen(a: int, at: float, dt: float, drawn := 0) -> void:
	_locked = drawn > 0; line = clampi(drawn - 1, MID, RIGHT)
	if a != act:
		act = a; t = at; if a in STRIKES: serial += 1; tall = float(level(a))
	else: t = lerpf(t + dt, at, 0.12) if absf(at - t) < 0.15 else at
	if act in STRIKES and due() > 0.0: _bend(dt)
	if act == WIND: way = Vector3.ZERO
	elif act == DODGE and r.velocity.length() > 2.0: way = r.velocity.normalized()
	elif act == GUARD: raised = t
	elif act == TRIP: r.trip(float(Defs.DUEL.trip.t) - t) # only to look at
