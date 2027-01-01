class_name Bot extends RefCounted
## Bot pilot. Sees, chases, strafes, shoots and picks things up through the same controls as the player.
## How well it does all that comes from one row of Defs.TIERS; nothing about the robot itself changes with skill.

var r: Robot
var skill := 1
var T: Dictionary           # its row of Defs.TIERS
var target: Robot
var visible_ := false       # the target is in view
var seen_t := 0.0           # seconds spent fighting it
var goal := Vector3.ZERO
var goal_t := 0.0
var memo := {}
var firing := false         # in a burst right now, for its mates to see
var _scan := 0.0
var _wait := 0.0            # has seen it, hasn't reacted yet
var _tell := 0.0            # taking aim before the first shot
var _lost := 9.0            # seconds since the target was last in view
var _seen_at := Vector3.ZERO
var _off := Vector2.ZERO    # where the aim has wandered to, in radians
var _bear := Vector3.ZERO
var _spin := 0.0            # how fast the target moves across the view
var _strafe := 1.0
var _strafet := 0.0
var _turn := 0.0
var _turnt := 0.0
var _last := Vector3.ZERO
var _stuck := 0.0
var _burst := 0.0
var _knee := 0.0
var _rest := 0.0
var _act := 0.0
var _hunt := false
var _side := 0.0            # which way round it goes: -1, 0 or 1
var _back := 0.0            # seconds left of getting out of there
var _cover := Vector3.ZERO
var _push := 0.0            # following a mate's grenade in
var _had_shield := true
var _mark := Vector3.ZERO
var _markt := 0.0
var _way_up := {}           # the wall jump it is busy with, until it lands
var _off_wall := false
var _brawl := 0.0           # seconds it would rather fight than climb out of the hole
var _own := randf_range(0.85, 1.15) # nobody is exactly average
# hand to hand
var keen := false           # it is this one's turn to attack: the others circle
var _seen := {}             # robot -> the last blow of its this one has thought about
var _plan := ""             # what it will do about the blow that is coming: "parry", "guard", "dodge"
var _plan_t := 0.0          # and in how many seconds
var _from: Robot            # whose blow that is
var _hold := 0.0            # keeps its guard up for so long
var _idle := 1.0            # until it attacks again
var _blows := 0             # left in this string
var _heavy := 0.0           # how far it means to wind this one up
var _line := 0              # where its next blow comes from, and how long it stands there before it lets go
var _show := 0.0
var _bent := 0              # and where it steers that one on its way
var _prod := false          # a thrust instead
var _ward := 0              # where it holds its guard
var _eye := 0.0             # until it looks again how the other one is standing
const WANT := {"shotgun": 7.0, "smg": 11.0, "sniper": 55.0, "lmg": 26.0, "machpistol": 9.0, "missile": 26.0, "minigun": 17.0, "coil": 36.0, "pulse": 9.0, "thermal": 22.0, "chrono": 24.0, "gravity": 22.0}

const STEADY := {"sniper": 1.2, "magnum": 0.7, "coil": 0.6} # slow guns make people take their time. The sniper scraps anybody in two, so nobody gets to be uncanny with it

func _init(robot: Robot, s: int) -> void: r = robot; skill = clampi(s, 0, Defs.TIERS.size() - 1); T = Defs.TIERS[skill]; r.dmg_mul = 1.0
func reset() -> void: _dry = Vector3.INF; _shore = {}; _seen = {}; _plan = ""; _hold = 0.0; _idle = randf_range(0.3, 1.2); _blows = 0; _heavy = 0.0; keen = false; target = null; visible_ = false; goal_t = 0.0; memo = {}; _way_up = {}; _brawl = randf_range(3.0, 9.0) if randf() < 0.2 else 0.0; _last = r.global_position; _stuck = 0.0; _wait = 0.0; _tell = 0.0; _lost = 9.0; _back = 0.0; _push = 0.0; _had_shield = true; firing = false; r.alert = 0
## Puts back what it lost, given a moment: the better ones find that moment sooner.
var _hurry := 0.0
func _mend() -> void:
	if not r.maimed(): _hurry = 0.0; return
	_hurry += 0.15; if r.kits <= 0 or r.kit_t > 0.0 or r.fall_t > 0.0: return
	if r.hurt_t > (0.5 if r.lost >= 0 or r.handless else 1.1) and _hurry > lerpf(1.6, 0.4, skill / 4.0): r.use_kit()

## Still down where everybody starts, with somewhere better to be.
func _below() -> bool: return _under(r.global_position)
func _under(p: Vector3) -> bool: return r.arena.rim > 0.0 and p.y < r.arena.rim - 1.0
func _pick(k: String) -> float: return randf_range(T[k][0], T[k][1]) * _own

func hit_by(who: Robot) -> void:
	if not who or not who.alive or visible_ or not r.enemy_of(who): return
	target = who; seen_t = 0.0; _seen_at = who.global_position; _lost = 0.0; _wait = maxf(_wait, _pick("notice") * 0.6)

func think(dt: float) -> void:
	r.fire = r.fire and r.duel.on(); r.duel.guard = false; keen = false; r.ads = false; r.mv = Vector2.ZERO; r.self_destruct = false; r.haste = false; r.crouch = false; firing = false
	_scan -= dt; goal_t -= dt; _strafet -= dt; _turnt -= dt; _act -= dt; _wait -= dt; _back -= dt; _push -= dt; _brawl -= dt; _lost += dt
	if _scan <= 0.0: _scan = randf_range(0.10, 0.20); _look_around(); _mend()
	var fight := target != null and visible_ and _wait <= 0.0
	seen_t = seen_t + dt if fight else 0.0
	var want := {dir = Vector3.ZERO, face = Vector3.ZERO}
	var out := _below() and _brawl <= 0.0; if out and r.protect_t > 0.1: fight = false # nobody can touch it until it fires: up, quick
	if out and _under(goal): _new_goal()
	if fight and (_back <= 0.0 or out):
		_fight(dt, want)
		if out and not (r.duel.on() and visible_ and target.global_position.distance_to(r.global_position) < 5.0): want.dir = r.arena.nav_dir(r.global_position, goal, r.up, memo) * (0.75 if firing else 1.0) # shoots on the way
	else:
		if r.duel.on(): r.duel.foe = null
		_roam(want)
	if r.on_floor: _way_up = memo.get("leap", {}) if not fight or out or absf(target.global_position.y - r.global_position.y) > 3.0 or (r.arena.isles and _act_gap()) else {}; _off_wall = false
	if _way_up.size() and r.on_floor and absf(_way_up.foot.y - r.global_position.y) > 2.0: _way_up = {}; memo = {} # fell off, start over
	if _way_up.size(): _leap(dt, want)
	r.alert = 2 if fight and (firing or _tell > 0.0) else (1 if visible_ or _lost < 3.0 else 0)
	if r.duel.dodge: return # it is on its way already
	if fight and r.arena.lull and r.on_floor and r.arena.lull.k(r.global_position) < 0.5 and randf() < dt * 0.9: r.jump = true # so would you
	_drive(dt, want.dir, want.face)

# ---------------------------------------------------------------- fighting

func _fight(dt: float, out: Dictionary) -> void:
	var up := r.up; var to := target.chest() - r.eye(); var dist := maxf(to.length(), 0.1); var flat := to - up * to.dot(up); flat = flat.normalized() if flat.length() > 0.05 else -r.aim_basis.z
	var off := _aim(dt, to, dist, out)
	if r.duel.on(): _spar(dt, dist, flat, off, out); return
	_tell -= dt; var busy := _crowded(); var held := _tell > 0.0 or busy
	if _burst > 0.0: # an else after "if a: b; if c: d" on one line belongs to the second if
		_burst -= dt; if _burst <= 0.0: _rest = _pick("rest") * (0.6 if dist < 7.0 else 1.0)
	else: _rest -= dt; if _rest <= 0.0: _burst = _pick("burst")
	if not held and _burst > 0.0 and off < maxf(deg_to_rad(T.slack) * float(STEADY.get(r.weapon_id(), 1.0)), (0.9 if not STEADY.has(r.weapon_id()) else 0.5) / dist):
		firing = not (r.game.rockets and r._ray(r.eye(), r.eye() + r.view_dir() * 3.2, 5)); r.fire = firing and (r.weapon().auto or Engine.get_physics_frames() % 2 == 0)
	if Energy.is_one(r.weapon_id()): Energy.bot(self, dt, off, held)
	r.ads = dist > (12.0 if STEADY.has(r.weapon_id()) else 26.0) and (firing or _tell > 0.0)
	_knee -= dt; r.crouch = _knee > 0.0; if r.ads and firing and _knee < -4.0 and dist > 18.0 and randf() < dt * 0.5 * float(T.tricks): _knee = randf_range(0.8, 2.0) # a careful shot from far off
	var near: float = WANT.get(r.weapon_id(), 20.0); var dodge: float = T.dodge
	if _strafet <= 0.0:
		_strafet = randf_range(0.5, 1.4) / maxf(0.4, dodge); _strafe = -_strafe if randf() < 0.75 else _strafe
		if randf() < T.hop: r.jump = true
	out.dir = up.cross(flat) * _strafe * dodge
	if _push > 0.0: out.dir += r.arena.nav_dir(r.global_position, target.global_position, up, memo) * 2.0; r.haste = dist > 9.0 and not firing
	elif dist > near * 1.35: out.dir += r.arena.nav_dir(r.global_position, _way_round(target.global_position, dist), up, memo) * 1.2
	elif dist < near * 0.6 and T.grit > 0.3: out.dir -= flat
	if held: out.dir *= 0.4 # standing up straight and pointing: the moment to shoot first
	if _act <= 0.0 and not busy: _extras(dist)
	if r.handless and r.kits <= 0 and dist < 7.0 and not r.sd_used: r.sd_hold = 0.8; r.self_destruct = true; return # there is one thing left it can do
	if dist < minf(T.fist, r.fist_reach()) and off < 0.5 and (r.shield < 60.0 or target.shield <= 0.0 or dist < 2.2): r.melee()
	if r.shield > r.shield_max * 0.5: _had_shield = true
	elif r.shield <= 0.0 and _had_shield: # one decision each time it goes
		_had_shield = false
		if randf() < T.grit * 0.6 and dist > 5.0 and _find_cover(): _back = randf_range(2.0, 4.0)

## Hand to hand. It answers the blows it sees coming, goes for whoever left themselves open, and otherwise waits for its turn just out of reach.
func _spar(dt: float, dist: float, flat: Vector3, off: float, out: Dictionary) -> void:
	var S: Dictionary = T.spar; var D := r.duel; var him := target.duel; var up := r.up; var w := D.table(); var reach := float(w.reach); D.foe = target if dist < 9.0 else null; _idle -= dt; _hold -= dt; _plan_t -= dt
	if dist > 6.5: # not there yet
		out.dir = r.arena.nav_dir(r.global_position, target.global_position, up, memo); out.face = out.dir if dist > 14.0 else out.face; r.haste = dist > 9.0; r.fire = false; _blows = 0
		if dist < 16.0 and dist > 8.0 and _act <= 0.0: _act = randf_range(4.0, 9.0); if randf() < T.hop: r.jump = true
		return
	_eye -= dt; if _eye <= 0.0 and _hold <= 0.0: _eye = float(S.wits) * 1.5 + randf() * 0.5; _ward = _meet(S, target, int(Duel.LIGHTS[him.line])) if him.line != Duel.MID else Duel.MID
	D.line = _bent if D.striking() else (_ward if _hold > 0.0 or _idle > 0.0 else _line)
	if D.act == Duel.REEL: _blows = 0; _idle = maxf(_idle, _pause(S)) # thrown back: takes its time before it tries that again
	_watch_blows(S)
	if _plan != "" and _plan_t <= 0.0:
		var late: bool = not is_instance_valid(_from) or not _from.alive or (not _from.duel.striking() and _from.duel.act != Duel.WIND) or (_from.duel.striking() and _from.duel.due() < -0.02)
		if late: _plan = ""
		else:
			match _plan:
				"parry": if _from.duel.due() < 0.13: _hold = 0.24; _plan = "" # a flick of the guard, just before it lands
				"guard": _hold = maxf(_hold, _from.duel.due() + 0.25 if _from.duel.striking() else 0.5); _plan = ""
				"dodge":
					if _from.duel.due() < 0.24:
						_plan = ""
						for side: float in [_strafe, -_strafe]:
							out.dir = up.cross(flat) * side - flat * 0.3
							if _runway(out.dir, 4.0): _go_by(out.dir); D.dodge = true; return
						_hold = 0.35 # no room: takes it on the guard
	if _hold > 0.0: D.guard = not r.armless; r.fire = false
	if _strafet <= 0.0: _strafet = randf_range(0.8, 2.2); _strafe = -_strafe if randf() < 0.6 else _strafe
	# somebody is open
	if target.trip_t > 0.0 and dist < 4.5 and D.loose() and D.servo > 20.0 and off < 0.7: out.dir = flat; r.fire = false; if dist < reach + 0.3: D.light = true; _idle = _pause(S) * 0.5; return
	if him.open() and dist < 5.5:
		if _seen.get("open") != him.serial: _seen["open"] = him.serial; _idle = float(S.wits) + randf() * 0.15 if randf() < float(S.punish) else 1.2
		out.dir = flat; r.fire = false
		if dist < float(w.riposte.reach) and _idle <= 0.0 and off < 0.6: D.light = true; _idle = _pause(S)
		return
	var turn := _my_turn()
	if (him.act == Duel.CLASH or (him.striking() and him.due() < -0.05)) and dist < reach + 1.4 and _idle > 0.12 and turn and _seen.get("miss") != him.serial: _seen["miss"] = him.serial; if randf() < float(S.punish) * 0.7: _idle = float(S.wits); _blows = 1 + int(randf() < float(S.nerve)); _heavy = 0.0
	if r.fire: # winding one up
		D.line = _line; keen = true; out.dir = flat * (1.0 if dist > reach else 0.2) + up.cross(flat) * _strafe * 0.3
		if (r.wind >= _heavy and dist < reach + 0.9) or (r.wind >= 1.0 and _idle < -2.2): r.fire = false; _blows -= 1; _idle = _pause(S) if _blows <= 0 else 0.1
		return
	if turn and _idle <= 0.0 and _hold <= 0.0 and D.servo > 32.0:
		keen = true
		if _blows <= 0:
			_blows = 1 + int(randf() < float(S.nerve)) + int(randf() < float(S.nerve) * 0.7); _heavy = 0.0; if randf() < (0.55 if him.guarding() else 0.24): _heavy = randf_range(0.45, 0.65 + skill * 0.09); _blows = 1
			_choose(S, him); _show = 0.32 - skill * 0.04 if _line != Duel.MID else 0.0 # anybody who looks can see where it will come from
		_show -= dt
		if dist > float(w.carry) * 0.92: out.dir = flat
		elif _show > 0.0: out.dir = flat * (0.6 if dist > 2.6 else 0.0) + up.cross(flat) * _strafe * 0.4
		elif _heavy > 0.0: r.fire = true
		elif off < 0.7 and D.loose() and dist < 3.0 and _heavy == 0.0 and randf() < (0.45 if him.guarding() else 0.10) * float(S.nerve) and target.steady <= 0.0: D.sweep = true; _blows = 0; _idle = _pause(S) * 0.6 # under the guard
		elif off < 0.7 and D.loose():
			if _prod: D.poke = true
			else: D.light = true
			_blows -= 1; _idle = 0.0 if _blows > 0 else _pause(S); _bent = _steer_it(S, him); _choose(S, him)
		return
	# its turn will come: circles, guard half up
	var ring := 3.7 if turn else 5.6; out.dir = up.cross(flat) * _strafe * (0.75 if D.servo > 25.0 else 0.4); if dist > ring + 0.8: out.dir += flat * 0.8
	elif dist < ring - 0.7: out.dir -= flat * 0.9
	if D.servo > 45.0 and dist < 4.4 and fmod(r.game.clock + r.idx * 1.7, 3.0) < 1.2 * float(S.guard) * 2.0: D.guard = true

## Where a guard has to be held against that blow, if it sees that in time. Where it doesn't, in the middle, or now and then in the wrong place.
func _meet(S: Dictionary, o: Robot, kind: int) -> int:
	var l := r.duel.arrives(o, kind, o.duel.height() if o.duel.striking() else Duel.level(kind)); if randf() < float(S.read): return l.pick_random() if l.size() else Duel.MID
	return randi_range(Duel.HIGH, Duel.RIGHT) if randf() < 0.12 else Duel.MID
## Where the next blow comes from: past a guard that is held to one side with a thrust, or from any of the others.
func _choose(S: Dictionary, him: Duel) -> void:
	var held := him.line if him.guarding() else Duel.MID; _bent = Duel.MID; _line = Duel.MID; _prod = randf() < float(S.prod) * (2.5 if held != Duel.MID else 1.0); if _prod or randf() > float(S.draw): return
	var l := [Duel.HIGH, Duel.LEFT, Duel.LEFT, Duel.RIGHT, Duel.RIGHT, Duel.LOW]; if held != Duel.MID and randf() < float(S.read): var shut := {Duel.LEFT: Duel.RIGHT, Duel.RIGHT: Duel.LEFT}; l = l.filter(func(x: int) -> bool: return x != int(shut.get(held, held)))
	if target.steady > 0.0: l.erase(Duel.LOW) # it can't be swept again just yet
	_line = l.pick_random()
func _steer_it(S: Dictionary, him: Duel) -> int: return ([Duel.HIGH, Duel.LOW].pick_random() if _line in [Duel.LEFT, Duel.RIGHT] else Duel.MID) if randf() < float(S.draw) * (0.5 if him.guarding() else 0.25) else Duel.MID

func _pause(S: Dictionary) -> float: return randf_range(S.wait[0], S.wait[1]) * _own
func _go_by(d: Vector3) -> void: var l := r.aim_basis.inverse() * d.normalized(); r.mv = Vector2(l.x, -l.z).limit_length(1.0)

## Thinks about every blow aimed this way once.
func _watch_blows(S: Dictionary) -> void:
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var d := o.duel; var on := d.striking() and d.due() > 0.0; if not on and not (d.act == Duel.WIND and o.wind > 0.35): continue
		var key := d.serial * 2 + (1 if on else 0); if _seen.get(o, -1) == key: continue
		var v := r.chest() - o.chest(); var n := v.length(); if n > float(d.table().carry) + 0.6 or v.dot(-o.aim_basis.z) < n * 0.4: continue
		var D := r.duel; if not D.loose():
			if not (D.act in [Duel.FLINCH, Duel.CLASH] and D.last - D.t < d.due() - 0.06): _seen[o] = key; continue # shaken, but on its feet again in time
		_seen[o] = key
		_ward = _meet(S, o, d.act if on else int(Duel.GREAT[d.line])); _eye = 0.8; var roll := randf(); _from = o; _plan_t = float(S.wits) * randf_range(0.8, 1.25)
		if not on: _plan = "guard" if roll < float(S.guard) * 0.7 else ""; continue # wound up and waiting: no telling when
		if d.act in Duel.HEAVIES and _plan == "guard" and _hold > 0.0: continue
		_plan = "parry" if roll < float(S.parry) else ("guard" if roll < float(S.parry) + float(S.guard) else ("dodge" if roll < float(S.parry) + float(S.guard) + float(S.dodge) and r.duel.servo > 25.0 else ""))

## No more than two go at the same robot at once; those already at it have the right of way.
func _my_turn() -> bool:
	var n := 0
	for o: Robot in r.game.robots: if o != r and o.alive and o.brain and o.brain.target == target and o.brain.keen: n += 1
	return n < mini(int(T.crowd), 2)

## Points the head and gun at the target the way a person would: late, wide at first, drifting, and thrown off by speed.
## Returns how far off the shot would be.
func _aim(dt: float, to: Vector3, dist: float, out: Dictionary) -> float:
	if not (to.is_finite() and target.velocity.is_finite() and target.up.is_finite()): out.face = r.view_dir(); return PI # its robot is about to be put right; one bad number here would stay in the aim for good
	var n := to / dist; _spin = lerpf(_spin, _bear.angle_to(n) / maxf(dt, 0.001), minf(1.0, dt * 6.0)) if _bear != Vector3.ZERO and seen_t > dt * 2.0 else 0.0; _bear = n
	var wide: float = deg_to_rad(T.cone) * _own * (1.0 + (float(T.first) - 1.0) * exp(-seen_t / float(T.settle))) * (1.0 + float(T.track) * minf(_spin, 2.0)) * (1.35 if r.hurt_t < 0.4 else 1.0)
	var id := r.weapon_id(); wide *= STEADY.get(id, 1.0); var at := target.chest(); var speed: float = {"missile": 46.0 if not r.game.rockets else float(Defs.ROCKET.speed)}.get(id, 0.0)
	_off += -_off * minf(1.0, 3.0 * dt) + Vector2(randfn(0, 1), randfn(0, 1)) * wide * sqrt(6.0 * dt)
	if skill >= 3 and id in ["sniper", "magnum", "rifle"] and seen_t > 0.5: at += target.up * 0.45 # the good ones go for the head
	if speed > 0.0: at += (target.velocity * dist / speed - target.up * 0.8) * T.lead
	else: at += (target.velocity - r.velocity) * 0.045 * T.lead
	at += Energy.lead(r, target, dist, T.lead)
	if r.game.rockets and r.arena.isles and skill > 0 and target.on_floor: # at its feet, on the side that sends it over the edge
		var c: Vector3 = r.arena.isles.L[r.arena.isles.nearest(target.global_position)].c; var out_ := (target.global_position - c).slide(target.up); at -= target.up * 0.35 + (out_.normalized() * 0.8 * float(T.lead) if out_.length() > 4.0 else Vector3.ZERO)
	var face := at - r.eye(); var side := face.cross(r.up); if side.length() < 0.01: side = r.aim_basis.x
	out.face = face.rotated(r.up, _off.x).rotated(side.normalized(), clampf(_off.y, -0.5, 0.5))
	return r.view_dir().angle_to(out.face)

## Enough mates on this one already? It fights anyway if it's the one being shot at.
func _crowded() -> bool:
	if r.hurt_t < 1.5: return false
	var n := 0
	for o: Robot in r.game.robots:
		if o != r and o.alive and o.brain and o.brain.firing and o.brain.target == target: n += 1
	return n >= int(T.crowd)

## The straight line, or a detour that comes in from the side nobody else is using.
func _way_round(to: Vector3, dist: float) -> Vector3:
	if _side == 0.0 or dist < 12.0: return to
	var d := to - r.global_position; var s := d.cross(r.up); return to + s.normalized() * _side * minf(dist * 0.55, 20.0) if s.length() > 0.1 else to

func _pick_side() -> void:
	_side = 0.0
	if target == null or randf() > T.flank: return
	var d := target.global_position - r.global_position; var s := d.cross(r.up); var n := 0.0
	for o: Robot in r.game.robots: if o != r and o.alive and not r.enemy_of(o) and o.global_position.distance_to(target.global_position) < 45.0: n += signf((o.global_position - r.global_position).dot(s))
	_side = -signf(n) if n != 0.0 else [-1.0, 1.0].pick_random()

## Somewhere near that the target can't see.
func _find_cover() -> bool:
	var best := 1e9
	for k in 10:
		var s: Vector3 = r.arena.random_spot().pos; var d := s.distance_to(r.global_position)
		if d < 4.0 or d > 45.0 or d > best: continue
		if r._ray(target.eye(), s + r.up * 1.2, 1): best = d; _cover = s
	return best < 1e9

# ---------------------------------------------------------------- getting about

func _roam(out: Dictionary) -> void:
	var pos := r.global_position; var up_first := _below() and _brawl <= 0.0
	if _back > 0.0 and not up_first:
		goal = _cover; if pos.distance_to(goal) < 3.0: _back = minf(_back, 0.6)
	else:
		if (goal_t <= 0.0 and not up_first) or pos.distance_to(goal) < 2.5: _new_goal()
		if up_first or (target and target.alive and _under(target.global_position) and not _below()): pass # out first; and nobody goes back down for one robot
		elif _lost < 5.0 and target and target.alive: goal = _seen_at if _lost > 0.4 and pos.distance_to(_seen_at) > 3.0 else target.global_position # where it was last
		elif _hunt and target and target.alive: goal = target.global_position
	out.dir = r.arena.nav_dir(pos, _way_round(goal, pos.distance_to(goal)) if _back <= 0.0 else goal, r.up, memo); out.face = out.dir
	if visible_ and target and _wait > 0.0 and _lost > 90.0: out.face = target.chest() - r.eye()
	if not r.duel.on():
		var s: Dictionary = r.slots[r.cur]
		if s.mag == 0 and s.res > 0: r.reload()
		elif s.mag < r.weapon().mag * 0.5 and s.res > 0 and not visible_ and randf() < T.reload * 0.02: r.reload()
		elif s.res <= 0 and s.mag <= 0: r.swap()
	r.haste = (pos.distance_to(goal) > 9.0 or _back > 0.0) and _turnt <= 0.0
	if r.on_floor and randf() < 0.004: r.slide = true
	if _act <= 0.0 and r.haste and r.dashes >= minf(2.0, r.cells()): _act = randf_range(3.0, 9.0); if randf() < T.tricks * 0.6 and _runway(out.dir, 9.0): _go_by(out.dir); r.dash()

## Out of a hole: back to the wall, up, off it, and over the edge across the way.
func _leap(dt: float, out: Dictionary) -> void:
	var l := _way_up; var pos := r.global_position; var gap: Vector3 = l.foot - pos; gap.y = 0.0; var over: Vector3 = l.to - pos; over.y = 0.0
	if l.has("gap"): _hop_over(l, gap, over, out); return
	memo.until = maxi(memo.until, Time.get_ticks_msec() + 600); _markt = maxf(0.0, _markt - dt * 0.7); r.haste = false; r.fire = false; r.ads = false; r.slide = false; _turnt = 0.0
	if r.on_floor:
		if gap.length() > 0.55: out.dir = gap; out.face = gap if gap.length() > 1.6 else l.n
		else:
			out.dir = -l.n * 0.3; out.face = l.n; if r.view_dir().dot(l.n) > 0.55: r.jump = true
	else:
		var vup := r.velocity.y
		if not _off_wall:
			if r.velocity.dot(l.n) > 2.0: _off_wall = true
			elif vup < 2.2: r.jump = true
		if r._flung and l.has("hook"): over = l.land - pos; over.y = 0.0; _off_wall = true
		out.dir = over.limit_length(1.0) if _off_wall else -l.n * 0.3; out.face = over if over.length() > 0.4 else l.n

## The jump from one isle to the next: at a run, off the very edge.
func _hop_over(l: Dictionary, gap: Vector3, over: Vector3, out: Dictionary) -> void:
	memo.until = maxi(int(memo.get("until", 0)), Time.get_ticks_msec() + 600); r.fire = false; r.ads = false; r.slide = false; out.face = over if over.length() > 0.5 else out.face; out.dir = over.limit_length(1.0); r.haste = true
	if not r.on_floor: # at the top of it, with more ahead than the rest of the jump is good for
		if r.velocity.dot(r.up) < 0.6 and over.length() > 3.6 and r.mv.length() > 0.5: r.dash()
		return
	if over.length() < gap.length() or over.length() < 1.2: _way_up = {}; memo = {}; return # across
	if gap.length() > 2.4 and gap.dot(over) > 0.0: out.dir = gap; return
	if _drop(r.global_position + r.up * 0.6 + over.normalized() * 0.8): r.jump = true
## In the middle of a fight it only jumps when it is already on its way to the edge.
func _act_gap() -> bool: var l: Dictionary = memo.get("leap", {}); return l.has("gap") and _push <= 0.0 and (l.foot as Vector3).distance_to(r.global_position) < 2.6 and target.global_position.distance_to(r.global_position) > float(WANT.get(r.weapon_id(), 20.0)) * 1.35
## Over the edge, with nothing below: back to whatever is nearest, with everything it has.
func _save(pos: Vector3) -> void:
	var I := r.arena.isles; var k := I.nearest(pos); var w := I.rim(k, I.bearing(k, pos), 1.3); _reach(pos, w - pos, w.y)
func _reach(pos: Vector3, to: Vector3, edge: float) -> void:
	to = to.slide(r.up); if to.length() < 0.3: to = -r.aim_basis.z
	r.fire = false; r.ads = false; r.slide = false; r.duel.guard = false; var l := (r.aim_basis.inverse() * to).normalized(); r.look(clampf(atan2(-l.x, -l.z) * 0.4, -0.2, 0.2), clampf((0.5 - r.pitch) * 0.3, -0.1, 0.1)); r.mv = Vector2(l.x, -l.z).limit_length(1.0); r.haste = true
	if r._wall_t > 0.0 and r.velocity.y < 1.5 and r._climb <= 0.0: r.jump = true
	elif skill > 0 and r.velocity.y < -1.0 and to.length() < 9.0 and pos.y > edge - 3.5 and -l.z > 0.8: r.dash()

func _drive(dt: float, dir: Vector3, face: Vector3) -> void:
	var pos := r.global_position
	if r.arena.isles:
		if r.on_floor: _dry = pos
		elif _way_up.is_empty() and _drop(pos + r.up * 0.5) and not r.arena.isles.lands(pos, r.velocity): _save(pos); return
	if r.arena.cfg.has("burn"):
		if r.arena.hot(pos) or (r.arena.city and not r.on_floor and pos.y < r.arena.city.T - 0.4 and _drop(pos + r.up * 0.5)): _wade(pos); return # out, out, out
		if r.on_floor: _dry = pos
	elif r.arena.deadly and r.arena.city: # over a gorge
		if r.on_floor: _dry = pos
		elif pos.y < r.arena.city.T - 0.4 and _dry.is_finite() and _drop(pos + r.up * 0.5): _reach(pos, _dry - pos, _dry.y); return
	if dir.length() > 0.05:
		var k := minf(1.0, dir.length()); dir = dir.normalized()
		if _way_up.is_empty():
			if _fresh and r.on_floor and dir.dot(_asked) > 0.996: _fresh = false; dir = _went # a moment ago the way was clear, and it is the same way
			else:
				_asked = dir; dir = _steer(dir); if r.arena.rim > 0.0 and not _below() or r.arena.deadly: dir = _mind_the_gap(dir)
				_went = dir; _fresh = true
		var l := r.aim_basis.inverse() * dir; r.mv = Vector2(l.x, -l.z).limit_length(1.0) * k
	r.jump_held = r.jump_t > 0.0 and not r.on_floor and fmod(r.jump_t, 1.2) > 0.5
	if r.jump and r.arena.isles and r.on_floor and _way_up.is_empty(): r.jump = r.arena.isles.lands(pos, (r.velocity + (r.aim_basis.x * r.mv.x - r.aim_basis.z * r.mv.y) * 5.0).slide(r.up) * 0.75 + r.up * 7.0) # not off the edge
	elif r.jump and r.arena.deadly and r.arena.city and r.on_floor and _way_up.is_empty(): r.jump = _runway(r.velocity, r.velocity.length() * 0.9)
	if face.length() > 0.05:
		var l := (r.aim_basis.inverse() * face).normalized(); var rate: float = T.turn * dt; var ease_ := minf(0.5, dt * (6.0 + float(T.turn) * 2.0))
		if not r.duel.on() or r.duel.loose(): r.look(clampf(atan2(-l.x, -l.z) * ease_, -rate, rate), clampf((asin(clampf(l.y, -1, 1)) - r.pitch) * ease_, -rate, rate))
	_markt += dt
	if visible_ or pos.distance_to(_mark) > 9.0: _mark = pos; _markt = 0.0
	elif _markt > 4.0: # going nowhere: route around it, and give up on this goal for a while
		r.arena.avoid(memo); memo = {}; _markt = 0.0; _new_goal(); _hunt = false; _side = 0.0; _lost = 99.0; goal = r.arena.random_spot().pos
	_stuck += dt
	if _stuck > 1.1:
		if pos.distance_to(_last) < 1.0 and r.mv.length() > 0.3 and not (target and visible_):
			r.jump = true; _turn = [-1.9, 1.9].pick_random(); _turnt = 0.7; memo = {}
			if randf() < 0.4: goal_t = 0.0
		_last = pos; _stuck = 0.0

func _look_around() -> void:
	var best: Robot = null; var bd := 1e9; var near: Robot = null; var nd := 1e9; var e := r.eye(); var f := r.view_dir(); var was := target if visible_ else null
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var d := e.distance_to(o.chest())
		if d < nd: nd = d; near = o
		var loud: bool = o.fired_t < 0.3 # muzzle flash and noise carry further
		if d > float(T.see[0]) * (1.5 if loud else 1.0) or (d > (16.0 if loud else 7.0) and f.dot((o.chest() - e) / maxf(d, 0.1)) < T.see[1] and o != target): continue
		if o == target: d *= 0.7
		if d < bd and not r._ray(e, o.chest() + o.up * 0.3, 5): bd = d; best = o
	if best:
		if best != was: # somebody new, or back again
			_wait = _pick("again" if best == target and _lost < 4.0 else "notice") * (0.6 if bd < 6.0 else 1.0); _off = Vector2.from_angle(randf() * TAU) * deg_to_rad(T.cone * T.first) * randf_range(0.6, 1.3); _bear = Vector3.ZERO
			if r.fired_t > 2.0: _tell = _pick("tell"); if _tell > 0.15: r._say("tell", r.chest(), -6.0, 1.0 + randf() * 0.2)
			_burst = _pick("burst"); _rest = 0.0
			if best != target: _pick_side_for(best)
		target = best; visible_ = true; _lost = 0.0; _seen_at = best.global_position
	else:
		visible_ = false
		if r.light_t > 0.0 or target == null or not target.alive: target = near

func _pick_side_for(o: Robot) -> void: target = o; _pick_side()

func _new_goal() -> void:
	goal_t = randf_range(6.0, 12.0); _hunt = randf() < (0.95 if r.duel.on() else lerpf(0.55, 0.85, skill / 4.0)); _pick_side()
	if _below(): var top: Array = r.arena.places.filter(func(q: Dictionary) -> bool: return not _under(q.pos)); goal = top.pick_random().pos; return
	for p: Dictionary in r.game.pickups: # something fell out of the sky: whoever is short of anything, and anybody curious
		if p.kind == "drop" and not p.used.has(r.idx) and not _under(p.pos) and p.pos.distance_to(r.global_position) < 90.0 and randf() < (0.75 if r.mun == 0 or r.slots.main.res < r.facts(r.slots.main.id).reserve * 0.4 else 0.3): goal = p.pos; _hunt = false; return
	var spots: Array = r.game.pickups.filter(func(p): return p.on and p.kind not in ["scrap", "drop"] and (p.kind != "kit" or r.kits < int(Defs.KIT.most)) and not _under(p.pos))
	if r.maimed() and r.kits <= 0: var l := spots.filter(func(p): return p.kind == "kit"); if l.size(): spots = l; _hunt = false
	if not _hunt and spots.size():
		spots.sort_custom(func(a, b): return a.pos.distance_squared_to(r.global_position) < b.pos.distance_squared_to(r.global_position))
		goal = spots[randi() % mini(5, spots.size())].pos
	else: goal = r.arena.random_spot().pos

func _extras(dist: float) -> void:
	_act = randf_range(1.6, 5.0) / (1.0 + skill * 0.25)
	var roll := randf(); var sw := r.lvl("software")
	if r.shield <= 0.0 and r.hull < r.hull_max * 0.75:
		if not r.sd_used and dist < 8.0 and randf() < 0.10 + skill * 0.05: r.sd_hold = 0.8; r.self_destruct = true; return
		if randf() < T.tricks: r.tactic = 0; r.use_tactic()
		return
	if r.mun > 0 and not r.armless and dist > 9.0 and dist < 34.0 and roll < T.nade:
		r.throw_munition()
		for o: Robot in r.game.robots: if o != r and o.alive and o.brain and not r.enemy_of(o) and o.global_position.distance_to(r.global_position) < 35.0 and randf() < o.brain.T.push: o.brain._push = 2.6; o.brain._back = 0.0
		return
	if randf() > T.tricks: return
	if roll < 0.75 or sw < 2:
		if _runway(r.aim_basis.x * r.mv.x - r.aim_basis.z * r.mv.y if r.mv.length() > 0.2 else r.view_dir(), 9.0): r.dash()
		return
	r.tactic = 2 if sw >= 3 and dist < 13.0 else 1; r.use_tactic()

## Somebody who climbed out of a hole doesn't step back into it while busy with something else, and nobody walks into lava.
func _mind_the_gap(d: Vector3) -> Vector3:
	var p := r.global_position + r.up * 0.6; var ahead := 1.2 + r.velocity.length() * 0.28
	for a: float in ([0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI] if r.arena.isles == null else [0.0, 0.2, -0.2, 0.45, -0.45, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]):
		var q := d.rotated(r.up, a); if not _drop(p + q * ahead) and (absf(a) > 2.0 or not _drop(p + q * 1.0)):
			if absf(a) > 0.5: _strafe = -_strafe; _strafet = 0.6; r.haste = false; r.slide = false; r.jump = false
			return q
	return (_dry - r.global_position).slide(r.up).normalized() if _dry.is_finite() and r.arena.deadly else d
var _asked := Vector3.ZERO; var _went := Vector3.ZERO; var _fresh := false # which way it wanted to go last, and which way it found
var _dry := Vector3.INF # where it last stood safely
## In the lava: makes for the nearest edge it can haul itself onto, out from under any deck first.
var _shore := {}
func _wade(pos: Vector3) -> void:
	var now := Engine.get_physics_frames(); var up := Vector3.UP; var c := r.arena.city; r.fire = false; r.ads = false; r.slide = false; r.duel.guard = false
	if c and (_shore.is_empty() or now > _shore.until):
		_shore = {until = now + 40, via = _dry if _dry.is_finite() else pos, at = _dry if _dry.is_finite() else pos}; var best := 1e9
		for q in 9:
			var from := pos + (Vector3(4.2, 0, 0).rotated(up, q * TAU / 8.0) if q < 8 else Vector3.ZERO)
			if (q < 8 and r._ray(pos + up * 0.8, from + up * 0.8)) or r._ray(from + up * 0.4, Vector3(from.x, c.T + 1.4, from.z)): continue
			for i in 12:
				var f := Vector3.FORWARD.rotated(up, i * TAU / 12.0); var o := Vector3(from.x, c.T - 0.18, from.z); var h := r._ray(o, o + f * 14.0); if h.is_empty(): continue
				var t := r._ray(h.position + f * 0.6 + up * 2.0, h.position + f * 0.6 - up * 0.3); var d: float = o.distance_to(h.position) + (2.0 if q < 8 else 0.0)
				if d < best and t and absf(t.position.y - c.T) < 0.3: best = d; _shore.via = from; _shore.at = h.position
	var roof := not r._ray(pos + up * 0.4, pos + up * (r.arena.city.T + 1.0 - pos.y)).is_empty() if c else false
	var to: Vector3 = ((_shore.via if roof else _shore.at) as Vector3) - pos if c else (_dry - pos if _dry.is_finite() else -r.aim_basis.z); to = to.slide(r.up); var gap := to.length(); to = to / gap if gap > 0.05 else -r.aim_basis.z
	var l := (r.aim_basis.inverse() * to).normalized(); r.look(clampf(atan2(-l.x, -l.z) * 0.4, -0.2, 0.2), clampf(-r.pitch * 0.3, -0.1, 0.1)); r.mv = Vector2(l.x, -l.z).limit_length(1.0); r.haste = gap > 3.0
	if r.on_floor: r.jump = gap < 2.2 or gap > 6.5
	elif r._wall_t > 0.0 and r.velocity.y < 0.5 and r._climb <= 0.0: r.jump = true # off the wall for another go
func _drop(p: Vector3) -> bool:
	if not r.arena.deadly: return r._ray(p, p - r.up * 5.5).is_empty()
	var h := r._ray(p, p - r.up * 40.0); return h.is_empty() or r.arena.hot(h.position)
## Room to be thrown d metres that way without ending in the lava?
func _runway(way: Vector3, d: float) -> bool:
	if not r.arena.deadly or way.length() < 0.1: return true
	var p := r.global_position + r.up * 0.8; var w := way.normalized(); var wall := r._ray(p, p + w * d, 9); if wall: d = maxf(0.6, p.distance_to(wall.position) - 0.5)
	return not (_drop(p + w * d * 0.5) or _drop(p + w * d))

func _steer(d: Vector3) -> Vector3:
	var up := r.up; var p := r.global_position
	if _turnt > 0.0: return d.rotated(up, _turn)
	var low := r._ray(p + up * 0.55, p + up * 0.55 + d * 2.6, 9)
	if low and low.normal.dot(up) < 0.55:
		if not r._ray(p + up * 2.3, p + up * 2.3 + d * 3.0, 9): r.jump = true; return d
		var l := r._ray(p + up * 0.7, p + up * 0.7 + d.rotated(up, 1.0) * 5.0, 9); var q := r._ray(p + up * 0.7, p + up * 0.7 + d.rotated(up, -1.0) * 5.0, 9)
		var ld: float = p.distance_to(l.position) if l else 9.0; var rd: float = p.distance_to(q.position) if q else 9.0
		_turn = 1.25 if ld > rd else -1.25; _turnt = 0.45
		return d.rotated(up, _turn)
	return d
