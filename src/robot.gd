class_name Robot extends CharacterBody3D
## One fighter. A Pilot (the player) or a Bot fills in the intent variables; everything else is shared.

const EYE := 1.66
var game: Match
var arena: Arena
var rig := RobotRig.new()
var brain: Bot
var pilot: Pilot
var callsign := "BOT"
var team := 0
var look_def := {}
var skin := {}
var coat := "factory"         # its name
var loadout := {}
var traits := {}
var dmg_mul := 1.0

# intent
var mv := Vector2.ZERO
var jump := false
var jump_held := false
var slide := false
var fire := false
var ads := false            # looking through the optic
var haste := false          # nobody to shoot at and somewhere to be: a bot may dash there
var interact := false
var self_destruct := false
var crouch := false         # down on one knee: steadier, quieter, smaller, slower
var alert := 0              # 0 calm, 1 has seen someone, 2 about to shoot

# state
var alive := false
var hull := Defs.HULL
var hull_max := Defs.HULL
var shield := Defs.SHIELD
var shield_max := Defs.SHIELD
var near := {}              # weapon lying within reach
var striding := false       # at full speed, with the gun across its chest: only to look at
var lunge_t := 0.0
var throw_t := 0.0
var lunge_at: Robot
var band := 100.0
var dashes := 1.0           # cells of the Packet Dash that are charged, and how far the next one is
var band_max := 100.0
var aim_basis := Basis()
var pitch := 0.0
var up := Vector3.UP
var slots := {}
var cur := "main"
var last_slot := "side"
var mun := 0
var cool := 0.0
var reload_t := 0.0
var swap_t := 0.0
var spin := 0.0
var bloom := 0.0
var wind := 0.0
var swing_t := 0.0
var stun_t := 0.0
var light_t := 0.0
var boost_t := 0.0
var jump_t := 0.0
var over_t := 0.0
var protect_t := 0.0
var burn_t := 0.0
var sd_hold := 0.0
var sd_fuse := -1.0
var sd_used := false
var tactic := 0
var tactic_wait := 0.0
var dash_wait := 0.0
var dash_t := 0.0           # carried by a Packet Dash
var _dash := Vector3.ZERO; var _dash_v := 0.0; var _dash_from := Vector3.ZERO; var _dash_paid := 0.0
var hurt_t := 99.0
var fired_t := 99.0
var _fired_was := 99.0; var _swing_was := 0.0; var _throw_was := 0.0 # what the body has already shown
var on_floor := false
var verdict: Array = [0.0, 1] # what its last end was worth to the replay, and the how manieth in a row that was for whoever did it
var sliding := 0.0
var wallrun := 0.0          # seconds left this jump
var wall_side := 0.0
var kills := 0
var deaths := 0
var wins := 0
var total := 0
var streak := 0
var respawn_t := 0.0
var nemesis: Robot
var _coyote := 0.0
var _jbuf := 0.0
var _padcool := 0.0
var _slidecool := 0.0
const STEP := 0.5
var _fire_was := false
var _flash := 0.0
var _wall_n := Vector3.ZERO
var _wall_t := 0.0
var _leapt := 0.0          # seconds since a wall jump, counting down: until then it catches any ledge it flies at
var _vdown := 0.0
var _flung := false          # thrown by a launch pad: plain ballistic flight until landing
var _heavy := 0.0           # seconds of slowed footing after a hard landing
var _climb := 0.0
var home := -1               # planetoid this robot currently belongs to
var _col: CollisionShape3D
var idx := 0                 # place in the match's list, the same on every Deck
var pid := 0                 # which friend flies it, 0 for a bot
var mine := true             # simulated on this Deck
var life := 0
var snaps: Array = []        # reported positions of a robot simulated elsewhere
var gun_left := {}           # what falls from its hands
var build := {}              # its proportions, see Models.frame()
var limp := -1               # which lower leg is gone, 0 left, 1 right. It hops on the other one
var lost := -1               # both are gone, and this one went last. Down on its belly until they are back
var leg_dmg := 0.0           # hull damage taken below the knees
var low_k := 0.0             # 0 standing, 1 flat out
var duck_k := 0.0            # 0 standing, 1 on one knee
var fall_t := 0.0            # falling over or getting up: no shooting
var beat := 0.0              # how far into the current pull of the arms, 0 to 1
var swept_by: Robot          # who gets the credit if it runs dry
var swept_with := ""         # and what it was done with
var _legwait := 0.0          # online: how long the "leg" message outranks reports that are older
var kits := 0                # Part Kits it carries
var kit_t := 0.0             # seconds left of putting a new limb on, 0 when it isn't
var armless := false         # the off-hand arm is gone from the elbow down
var handless := false        # and the other one too
var arm_dmg := 0.0           # hull damage the arm that goes next has taken
var trip_t := 0.0            # swept off its feet: seconds until it starts getting up
var steady := 0.0            # and seconds in which nobody can do it again
var _armwait := 0.0
var energy := Energy.new(self) # its use of the five energy weapons
var duel := Duel.new(self)     # and of anything held to hit people with
var slow_t := 0.0            # seconds left of a plasma hit's time lag, and how much of the run speed it leaves
var slow_k := 1.0

func _ready() -> void:
	collision_layer = 2; collision_mask = 3 | Dolls.LAYER | Citadel.WARD
	floor_snap_length = 0.55; floor_max_angle = deg_to_rad(56); floor_block_on_wall = false; floor_constant_speed = true; safe_margin = 0.02
	build = Models.frame(look_def); _col = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.42; c.height = build.height; _col.shape = c; _col.position.y = c.height * 0.5
	add_child(_col); add_child(rig); rig.thin = 1.0 if pilot else 0.68; rig.build(look_def); rig.tread = trod

## Things the others should hear or see as well.
## A foot comes down: what it sounds like depends on the ground.
func trod(speed: float) -> void:
	if on_floor and alive and sliding <= 0.0 and duck_k < 0.5 and arena: Sfx.step(arena.surface(global_position, up)[0], global_position, pilot != null, speed)

func _say(id: String, at: Vector3, db := 0.0, pitch_ := 1.0) -> void: Sfx.play(id, at, db, pitch_); if mine: game.tell("snd", [id, at, db, pitch_], false)
func _ring(at: Vector3, r: float, c: Color, d: float) -> void: game.fx.shell(at, r, c, d); if mine: game.tell("ring", [at, r, c, d], false)

func lvl(k: String) -> int: return int(traits.get(k, 0))
func gain(t: String, k: String) -> float: return lvl(t) * float(Defs.GAIN[k])
func cells() -> int: return Defs.cells(lvl("agility"))
func tough() -> float: return Defs.HULL + maxi(0, lvl("strength") - Defs.TRAIT_MIN) * float(Defs.GAIN.hull)
func brawn(k: String) -> float: return 1.0 + lvl("strength") * float(Defs.BRAWN[k])
func eye() -> Vector3: return global_position + up * eye_h()
func chest() -> Vector3: return global_position + up * lerpf(1.15 - 0.36 * duck_k, 0.34, flat())
func aimed() -> Basis: return pilot.aimed() if pilot else aim_basis * Basis(Vector3.RIGHT, pitch)
func view_dir() -> Vector3: return -aimed().z
func enemy_of(o: Robot) -> bool: return o != self and (game.ffa or o.team != team)
## What it has in its hands in a mallet round: "hammer" or "sword", its own choice unless the rules say otherwise. `cur` says "mallet" either way.
func bat() -> String:
	if loadout.has("melee"): return loadout.melee
	var all := game.forced() if game else ""; return all if all != "" else String(loadout.get("arm", "hammer"))
func weapon() -> Dictionary: return Defs.MELEE[bat()] if cur == "mallet" else (Defs.ROCKET if game and game.rockets else facts(slots[cur].id))
func facts(id: String) -> Dictionary: return game.facts(id) if game else Defs.WEAPONS[id]
func weapon_id() -> String: return bat() if cur == "mallet" else slots[cur].id
func gear() -> Dictionary: return {make = loadout.get("make_" + bat(), look_def.get("kind", "anthro")), blade = loadout.get("blade", "works")} if cur == "mallet" else slots.get(cur, {})
## What the weapon in its hands is painted with.
func paint() -> Dictionary: return Defs.finish(coat, look_def.get("kind", "anthro"), weapon_id(), gear().get("make", ""))
func gun_key() -> String: return Models.key(weapon_id(), gear().get("make", ""))
func sight() -> String: return gear().get("sight", "")
func zoom() -> float: return 1.0 if cur == "mallet" else Defs.zoom(weapon_id(), sight())
func arm() -> void: rig.hold(weapon_id(), paint(), gear())
## A gun of its own, as it leaves the garage.
func issue(s: String, mag := -1, res := -1) -> Dictionary:
	if game and game.rockets: return {id = "missile", mag = 1, res = 0, make = look_def.kind, sight = ""}
	var id: String = loadout[s]; var w := facts(id); return {id = id, mag = w.mag if mag < 0 else mag, res = w.reserve if res < 0 else res, make = loadout.get("make_" + s, look_def.kind), sight = Defs.sight(id, loadout.get("sight_" + s))}
func tactic_id() -> String: return Defs.TACTIC_ORDER[tactic]

func spawn(spot: Dictionary) -> void:
	var yaw: float = spot.get("yaw", randf() * TAU); snaps.clear()
	if mine: life = (life + 1) & 255; game.tell("spawn", [idx, spot.pos, spot.up, yaw, life])
	_hitter = null; up = spot.up; aim_basis = Arena.frame(Vector3.ZERO, up, yaw).basis.orthonormalized(); pitch = 0.0
	global_transform = Transform3D(aim_basis, spot.pos); velocity = Vector3.ZERO; reset_physics_interpolation(); _good = global_transform; _slips = 0.0
	hull_max = tough(); hull = hull_max; band_max = 100.0 + gain("software", "band"); band = band_max; dashes = cells(); shield_max = Defs.SHIELD; shield = shield_max; near = {}; striding = false; lunge_at = null
	slots = {}
	for s: String in ["main", "side"]:
		slots[s] = issue(s)
	mun = 0 if game.mallet or game.rockets else Defs.MUN_START; kits = Defs.KIT.start if not game.rockets else 0
	cur = "mallet" if game.mallet else "main"; last_slot = "side"
	for k in ["cool", "reload_t", "swap_t", "spin", "bloom", "wind", "swing_t", "stun_t", "light_t", "boost_t", "jump_t", "over_t", "sd_hold", "sliding", "_heavy", "_climb", "lunge_t", "duck_k"]: set(k, 0.0)
	crouch = false
	_flung = false; home = -1; _from = arena.body_at(spot.pos) if arena.kind == "belt" else -1; _fall = {}; _air_t = 0.0; _over = 0.0; _whole()
	slow_t = 0.0; energy = Energy.new(self); duel.reset(); rig.fight = duel
	sd_fuse = -1.0; protect_t = 4.0 if arena.rim > 0.0 else float(spot.get("safe", 1.5)); hurt_t = 99.0; alive = true; _col.disabled = false
	rig.visible = pilot == null or pilot.outside(); arm(); rig.flash(0.0); _flash = 0.0
	if brain: brain.reset()
	if pilot: pilot.on_spawn()

func look(yaw: float, p: float) -> void:
	if not is_finite(yaw) or not is_finite(p): return
	aim_basis = (aim_basis * Basis(Vector3.UP, yaw)).orthonormalized()
	pitch = clampf(pitch + p, -1.54, 1.54)

## Gravity at the middle of the robot. Turning never moves the middle, so the answer can't chase its own tail.
func pull() -> Vector3:
	var mid := global_position + global_basis.y * 0.95
	if arena.kind == "belt": home = arena.hold_body(mid, home)
	if _flung and arena.lull: return Vector3.DOWN * arena.grav # a launch pad knows where it throws
	return arena.gravity_at(mid, home if on_floor else -1)

## Falling to another planetoid, or across the Spindle: where the feet will be next, and when. {} as long as it stays on this one.
var _fall := {}      # up, t: seconds from now, body
var _fall_t := 0.0   # until it is worked out again
var _air_t := 0.0
var _from := -1      # the planetoid it stood on last
var _over := 0.0     # how fast it is turning over, rad/s
var _side_ := 0.0    # and which way round
func _foresee(dt: float) -> void:
	if on_floor: _air_t = 0.0; _fall_t = 0.0; _fall = {}; _from = home; _over = 0.0; _side_ = 0.0; return
	_air_t += dt; _fall_t -= dt; if _fall: _fall.t -= dt
	if _fall_t > 0.0 or (_air_t < 0.2 and not _flung): return
	_fall_t = 0.1; var p := global_position + global_basis.y * 0.95; var v := velocity; const STEP_ := 0.05
	for i in 130:
		v += arena.gravity_at(p) * STEP_; var q := p + v * STEP_; var h := _ray(p, q)
		if h.is_empty(): p = q; continue
		var body := arena.body_at(h.position) if arena.kind == "belt" else -1; var at: Vector3 = -arena.gravity_at(h.position, body).normalized(); var t := maxf(0.0, (i + p.distance_to(h.position) / maxf(0.01, p.distance_to(q))) * STEP_ - 0.95 / maxf(4.0, v.length()))
		if _fall.is_empty() and (body == _from if body >= 0 else up.angle_to(at) < 1.0): return # it comes down where it came from
		_fall = {up = at, t = t, body = body}; _flung = true; return

const TURN := 12.0   # rad/s², how gently that starts and stops
## Turns the view b, looking up by p, until `want` is up, without moving what it looks at: the world rolls over round the middle of the picture.
## most: radians. side: which way round it has been going. Returns [view, pitch, side, how much was left].
static func roll_over(b: Basis, p: float, want: Vector3, most: float, side: float) -> Array:
	var c := b * Basis(Vector3.RIGHT, p); var d := -c.z; var p1 := asin(clampf(want.dot(d), -0.998, 0.998)); var flat_ := want - d * want.dot(d); var a := 0.0
	if flat_.length() > 0.06: a = c.y.signed_angle_to(flat_.normalized(), d); if absf(a) > 2.4 and side != 0.0 and signf(a) != side: a += TAU * side
	var left := maxf(absf(a), absf(p1 - p)); var f := 1.0 if left <= most else most / left; p = lerpf(p, p1, f); var y := c.y.rotated(d, a * f)
	var up_ := d * sin(p) + y * cos(p); var go := d * cos(p) - y * sin(p); return [Basis(go.cross(up_), up_, -go).orthonormalized(), p, signf(a) if absf(a) > 0.01 else side, left]

## Turns the whole robot toward the local "up". Called per frame for the player, per tick for bots.
func align(dt: float) -> void:
	if _fall: # feet first by the time it gets there, neither sooner nor with a jerk
		var eye_: bool = pilot != null and pilot.outside() and duel.on(); var b: Basis = pilot.view if eye_ else aim_basis; var p: float = pilot.tilt if eye_ else pitch
		var left: float = roll_over(b, p, _fall.up, 0.0, _side_)[3]; var due := maxf(float(_fall.t) - 0.12, 0.05); var room := due * due - 2.0 * left / TURN
		_over = move_toward(_over, TURN * (due - sqrt(room)) if room > 0.0 else minf(left / due, 9.0), dt * TURN * (1.0 if room > 0.0 else 3.0)) # an even pace that eases out just in time
		var a := roll_over(b, p, _fall.up, _over * dt, _side_); _side_ = a[2]
		if eye_: pilot.view = a[0]; pilot.tilt = a[1]; aim_basis = (Basis(Quaternion(up, a[0].y)) * aim_basis).orthonormalized()
		else: aim_basis = a[0]; pitch = a[1]
		up = aim_basis.y; return
	var g := arena.gravity_at(global_position + global_basis.y * 0.95, home)
	if g.length() < arena.grav * 0.3: return # near the axis of the Spindle there is no meaningful "down"
	var want := -g.normalized(); var ang := up.angle_to(want)
	if ang < 0.0005: return
	var axis := up.cross(want)
	axis = axis.normalized() if ang < PI - 0.02 else aim_basis.x # exactly upside down has no axis of its own
	var t := minf(ang, dt * (9.0 if on_floor else 3.2))
	aim_basis = (Basis(axis, t) * aim_basis).orthonormalized(); up = aim_basis.y

## Broken numbers never reach the physics engine or the camera: back to the last good place, and out if it keeps happening.
var _good := Transform3D()
var _slips := 0.0
var _fence := 0.0
func _sound() -> bool:
	if global_position.is_finite() and velocity.is_finite() and aim_basis.is_finite() and is_finite(pitch) and absf(aim_basis.determinant()) > 0.5: return true
	Game.note("%s had a broken position (%s, going %s) on %s; put back at %s" % [callsign, global_position, velocity, arena.cfg.id, _good.origin])
	_slips += 1.0; velocity = Vector3.ZERO; lunge_t = 0.0; lunge_at = null; pitch = 0.0; aim_basis = _good.basis; up = aim_basis.y; global_transform = _good; reset_physics_interpolation()
	if _slips > 3.0: _slips = 0.0; die(null, "the void", "limb", Vector3.ZERO)
	return false

func _hold_in(dt: float) -> void:
	_slips = maxf(0.0, _slips - dt * 0.5); _fence -= dt
	var c := arena.contain(global_position, velocity)
	if c[2] and _fence <= 0.0: _fence = 0.35; _ring(global_position + up, 2.4, Color("63e6ff"), 0.35); _say("shield_hit", global_position, -4.0, 0.7)
	if global_position != c[0]: global_position = c[0]
	velocity = c[1]
	if arena.outside(global_position): if not arena.deadly or global_position.y > arena.bottom: Game.note("%s left %s at %s" % [callsign, arena.cfg.id, global_position])
	if arena.outside(global_position): die(pusher(), "the void", "limb", Vector3.ZERO); return
	_good = Transform3D(aim_basis, global_position)

## The host saw this robot somewhere it can't be.
func eject() -> void: if alive and mine: Game.note("%s sent back by the host from %s" % [callsign, global_position]); die(null, "the void", "limb", Vector3.ZERO)

func _physics_process(dt: float) -> void:
	if not alive: return
	if not mine: duel.stop = maxf(0.0, duel.stop - dt); (game.replay if game.replay.on else game.link).follow(self, dt); return
	if not _sound(): return
	cool = maxf(0.0, cool - dt); swap_t = maxf(0.0, swap_t - dt); stun_t = maxf(0.0, stun_t - dt); light_t = maxf(0.0, light_t - dt); boost_t = maxf(0.0, boost_t - dt); jump_t = maxf(0.0, jump_t - dt)
	over_t = maxf(0.0, over_t - dt); protect_t = maxf(0.0, protect_t - dt); swing_t = maxf(0.0, swing_t - dt); tactic_wait = maxf(0.0, tactic_wait - dt); dash_wait = maxf(0.0, dash_wait - dt); lunge_t = maxf(0.0, lunge_t - dt); throw_t = maxf(0.0, throw_t - dt)
	_padcool = maxf(0.0, _padcool - dt); _slidecool = maxf(0.0, _slidecool - dt); _wall_t = maxf(0.0, _wall_t - dt); _leapt = maxf(0.0, _leapt - dt); _jbuf = maxf(0.0, _jbuf - dt); _coyote = maxf(0.0, _coyote - dt)
	hurt_t += dt; fired_t += dt; _legs(dt)
	slow_t = maxf(0.0, slow_t - dt)
	if game.state != "live": mv = Vector2.ZERO; fire = false; jump = false; self_destruct = false
	elif brain: brain.think(dt)
	if game.state != "live": duel.light = false; duel.guard = false; duel.dodge = false
	if brain: align(dt)
	_move(dt)
	if not alive or not _sound(): return
	_hold_in(dt)
	if not alive: return
	_combat(dt); if kit_t > 0.0: _fit(dt)
	if lost >= 0: _leak(dt)
	if not alive: return
	band = minf(band_max, band + (7.0 + gain("software", "flow")) * dt); dashes = minf(cells(), dashes + dt / float(Defs.DASH.full))
	if hurt_t > Defs.SHIELD_WAIT and shield < shield_max:
		if hurt_t - dt <= Defs.SHIELD_WAIT: Sfx.play("shield_up", null if pilot else chest(), -6.0)
		shield = minf(shield_max, shield + Defs.SHIELD_RATE * dt)
	if hurt_t > Defs.HULL_WAIT: hull = minf(hull_max, hull + Defs.HULL_RATE * dt)
	jump = false; slide = false; interact = false

func _process(dt: float) -> void:
	if not alive: return
	if lost >= 0: _trail(dt)
	if rig.visible:
		rig.crawl = flat(); rig.haul = _pull_t > 0.0; rig.duck = duck_k; rig.beat = beat; rig.rush = striding and reload_t <= 0.0; rig.easy = alert == 0 and fired_t > 1.6 and hurt_t > 1.6 and not fire and not ads and sd_fuse <= 0.0
		var full: float = maxf(0.1, float(weapon().get("reload", 1.0))) if cur != "mallet" else 1.0
		if reload_t > 0.0:
			if rig.loading < 0.0: rig.dry = cur != "mallet" and slots[cur].mag == 0
			rig.loading = clampf(1.0 - reload_t / full, 0.0, 0.999)
		else: rig.loading = -1.0
		if fired_t < _fired_was and cur != "mallet": rig.kick(float(weapon().kick))
		if swing_t > _swing_was + 0.1 and cur != "mallet": rig.strike()
		if throw_t > _throw_was: rig.toss()
		_fired_was = fired_t; _swing_was = swing_t; _throw_was = throw_t
		rig.animate(dt * (0.06 if duel.stop > 0.0 else 1.0), global_basis.inverse() * velocity, on_floor, pitch, sliding > 0.0, wall_side)
	var up_ := shield > 0.0 # a hit lights up the shield, or the bare metal once it's gone
	rig.shield(clampf(1.0 - hurt_t * 4.5, 0.0, 1.0) if up_ and hurt_t < 0.3 else (0.35 if hurt_t > Defs.SHIELD_WAIT and shield < shield_max else 0.0))
	var f := 0.0 if up_ else clampf(1.0 - hurt_t * 7.0, 0.0, 1.0)
	if sd_fuse > 0.0: f = 1.0 if fmod(sd_fuse, 0.2) > 0.1 else 0.0
	if absf(f - _flash) > 0.02: _flash = f; rig.flash(f)
	if slow_t > 0.0: Energy.chill(self, dt)

# ---------------------------------------------------------------- movement

var _pull_t := 0.0 # hauling itself up onto a ledge
var _asks: PhysicsRayQueryParameters3D # the same question sixty times a tick: only the ends change
func _ray(a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	if not a.is_finite() or not b.is_finite(): return {}
	if _asks == null: _asks = PhysicsRayQueryParameters3D.new(); _asks.exclude = [get_rid()]
	_asks.from = a; _asks.to = b; _asks.collision_mask = mask; var h := get_world_3d().direct_space_state.intersect_ray(_asks)
	return arena.dolls.ray(a, b, h) if mask & 4 and arena and arena.dolls else h # whatever stops a shot stops at them too

func _move(dt: float) -> void:
	if not on_floor: global_position += (global_basis.y - up) * 0.95 # in the air it turns about its middle
	global_basis = aim_basis; up_direction = up
	var g := pull(); if not arena.flat(): _foresee(dt)
	var M: Dictionary = Defs.MOVE
	_heavy = maxf(0.0, _heavy - dt); _climb = maxf(0.0, _climb - dt); _pull_t = maxf(0.0, _pull_t - dt)
	var speed := (float(M.run) + gain("speed", "run")) * float(weapon().move)
	var melee_ := duel.on(); if melee_: speed *= duel.pace()
	if boost_t > 0.0: speed *= 1.35
	if fire and on_floor and weapon().has("brace") and (slots[cur].mag > 0 if cur != "mallet" else false): speed *= float(weapon().brace) # some guns want both feet on the ground
	if limp >= 0: speed *= float(Defs.LEG.hop); slide = false; wallrun = 0.0
	if jump and duck_k > 0.0 and not _headroom(): jump = false
	_duck(dt); speed *= lerpf(1.0, float(Defs.DUCK.pace), duck_k)
	if stun_t > 0.0: speed *= 0.35
	if slow_t > 0.0: speed *= slow_k
	if kit_t > 0.0: speed *= float(Defs.KIT.pace)
	if _heavy > 0.0: speed *= 1.0 - 0.3 * minf(1.0, _heavy / 0.2)
	if down(): speed = _haul(dt); slide = false; jump = false; _jbuf = 0.0; jump_held = false; wallrun = 0.0; _climb = 0.2; _wall_t = 0.0; sliding = 0.0
	var wish := (aim_basis.x * mv.x - aim_basis.z * mv.y).limit_length(1.0)
	var vup := velocity.dot(up); var hv := velocity - up * vup
	if dash_t > 0.0: # nothing on the ground gets in its way
		dash_t -= dt; on_floor = false; _coyote = 0.0; _climb = maxf(_climb, 0.12); hv = _dash * _dash_v; jump = false; slide = false
		if dash_t < 0.12 and _dash_paid > 0.0:
			var gone := global_position - _dash_from; if (gone - up * gone.dot(up)).length() < 0.5: dashes = minf(dashes + _dash_paid, cells()); dash_t = 0.0 # it never got going
			_dash_paid = 0.0
	if melee_ and not duel.act in [Duel.IDLE, Duel.GUARD, Duel.WIND]: jump = false; slide = false
	if jump: _jbuf = 0.13
	wall_side = 0.0; _skid_t = maxf(0.0, _skid_t - dt)
	if on_floor:
		_coyote = float(arena.cfg.get("coyote", M.coyote)); wallrun = 0.55 + gain("agility", "wall")
		if slide and _slidecool <= 0.0 and hv.length() > 4.0:
			sliding = 0.7; _slidecool = 1.3; hv = hv.normalized() * maxf(hv.length(), speed * 1.4); _say("dash", global_position, -14.0, 0.7)
		if sliding > 0.0: sliding -= dt; hv = hv.move_toward(hv.normalized() * speed * 0.6, 9.0 * dt) + wish * 4.0 * dt
		else:
			var goal := wish * speed; var acc: float = M.accel + gain("speed", "accel"); var left := goal.distance_to(hv) / maxf(speed, 0.1); var run := hv.length()
			if goal.length() < 0.2: acc = M.brake
			elif run > 1.5 and hv.dot(goal) < -0.35 * run * goal.length(): acc = M.skid; _skid(hv, run)
			elif run > speed + 0.1: acc = M.over
			elif left < 1.05: acc *= lerpf(float(M.push), 1.0, sin(clampf(left, 0.0, 1.0) * PI)) # it leans into it, and eases into full speed
			hv = hv.move_toward(goal, acc * dt) if not melee_ or duel.act in [Duel.IDLE, Duel.GUARD, Duel.WIND, Duel.PARRY] else duel.steer(hv, dt)
		vup = minf(vup, 0.0) - 0.5
	else:
		sliding = 0.0
		var cap := maxf(hv.length(), speed)
		hv = (hv + wish * (float(M.flung if _flung else M.air) + gain("agility", "air")) * dt).limit_length(cap)
		vup += g.dot(up) * (1.0 if _flung or jump_t > 0.0 or _climb > 0.0 else floats(vup)) * dt; hv += (g - up * g.dot(up)) * dt
		if is_on_wall(): _wall_n = get_wall_normal(); _wall_t = 0.16
		for s: float in [-1.0, 1.0]:
			var h := _ray(global_position + up, global_position + up + aim_basis.x * s * 0.95)
			if h and absf(h.normal.dot(up)) < 0.4:
				_wall_n = h.normal; _wall_t = 0.16
				if wallrun > 0.0 and mv.y > 0.3 and hv.length() > 4.5 and vup < 4.5: # short wall-run
					wallrun -= dt; wall_side = s
					vup = maxf(vup, -0.8) - g.dot(up) * dt * 0.8; hv -= h.normal * 2.0 * dt
				break
		if _wall_t <= 0.0: # a wall at your back will do for a jump
			var h := _ray(global_position + up, global_position + up + aim_basis.z * 0.95)
			if h and absf(h.normal.dot(up)) < 0.4: _wall_n = h.normal; _wall_t = 0.05
		var flying := _leapt > 0.0 and wish.length() > 0.3
		if (mv.y > 0.3 or flying) and _climb <= 0.0 and vup < 4.0 and stun_t <= 0.0: # haul up onto a ledge
			var f := wish.normalized() if flying else -aim_basis.z; var foot := global_position
			var face := _ray(foot + up * 0.5, foot + up * 0.5 + f * 0.95)
			if not face: face = _ray(foot + up * 1.3, foot + up * 1.3 + f * 0.95)
			if not face and flying: # a ledge can be no thicker than a plank
				var edge := _ray(foot + f * 0.95 + up * (float(M.climb) + 0.3), foot + f * 0.95 + up * 0.3)
				if edge and edge.normal.dot(up) > 0.75 and not _ray(edge.position + up * 0.25 - f * 0.95, edge.position + up * 0.25): face = {normal = -f, position = edge.position}
			if face and absf(face.normal.dot(up)) < 0.45:
				var top := _ray(foot + f * 1.05 + up * (float(M.climb) + 0.3), foot + f * 1.05 + up * 0.3)
				if top and top.normal.dot(up) > 0.75 and not _ray(foot + up * 1.0, foot + up * (float(M.climb) + 0.4)):
					var rise: float = (top.position - foot).dot(up)
					if rise > 0.35:
						vup = sqrt(2.0 * g.length() * (rise + 0.25)); hv = f * 2.6; _climb = 0.6; _pull_t = 0.42; _jbuf = 0.0; _say("land", foot, -16.0, 1.3)
						if pilot: pilot.shake(0.25)
	if _jbuf > 0.0 and stun_t <= 0.0:
		if _coyote > 0.0:
			vup = _leap(); _coyote = 0.0; _jbuf = 0.0; on_floor = false; sliding = 0.0; _say("jump", global_position, -15.0, 0.9)
		elif _wall_t > 0.0:
			var into := hv.dot(_wall_n); hv += _wall_n * (5.5 - minf(into, 0.0)); vup = _leap()
			rig.leap(-1.0 if _wall_n.dot(aim_basis.x) > 0.0 else 1.0); _wall_t = 0.0; _jbuf = 0.0; _leapt = 1.3; wallrun = maxf(wallrun, 0.25); _say("jump", global_position, -13.0, 1.1)
			if pilot: pilot.walljump_t = 1.5
	if jump_t > 0.0 and jump_held and not on_floor: vup = minf(vup - g.dot(up) * dt + 9.0 * dt, maxf(vup, 7.0))
	if lunge_t > 0.0 and is_instance_valid(lunge_at) and lunge_at.alive: # carried into the punch
		var to := lunge_at.chest() - chest(); var gap := to.length()
		if gap < 1.9: lunge_t = 0.0; _strike(lunge_at); hv *= 0.35
		else: var v := to / gap * minf(float(Defs.PUNCH.speed) + gain("speed", "lunge"), (gap - 1.4) / dt); hv = v - up * v.dot(up); vup = v.dot(up)
		if lunge_t <= dt: lunge_at = null
	velocity = (hv + up * vup).limit_length(70.0)
	if not velocity.is_finite(): Game.note("%s: broken speed %s %s" % [callsign, hv, vup]); velocity = Vector3.ZERO; vup = 0.0
	_vdown = vup
	floor_snap_length = 0.55 if vup <= 0.0 else 0.0
	var run_ := velocity; var climbed := ((on_floor and vup <= 0.0) or dash_t > 0.0) and _step_up(dt); if climbed: velocity = up * vup # that much of the way is done
	var held := duel.stop > 0.0; if held: velocity *= float(Defs.DUEL.stop.drag); duel.stop = maxf(0.0, duel.stop - dt) # steel met steel: for a moment both hang there, and then the push lets go
	move_and_slide()
	if climbed: velocity = run_
	elif held: velocity = velocity / float(Defs.DUEL.stop.drag)
	var was := on_floor
	on_floor = (is_on_floor() or climbed) and vup <= 0.5 and dash_t <= 0.0
	if on_floor: _flung = false
	striding = on_floor and mv.y > 0.6 and sliding <= 0.0 and duck_k <= 0.0 and fired_t > 0.9 and not fire and not ads and hv.length() > speed * 0.8 and limp < 0 and lost < 0 and kit_t <= 0.0 and stun_t <= 0.0 and sd_fuse <= 0.0 and (not melee_ or duel.act == Duel.IDLE)
	if on_floor and not was and _padcool > 0.6: _padcool = 0.6
	if on_floor and not was and _vdown < -5.0:
		_mark_landing()
		_say("land", global_position, clampf(-_vdown * 0.9 - 26.0, -22.0, -8.0), clampf(1.1 + _vdown * 0.03, 0.55, 1.0))
		var k := clampf((-_vdown - float(Defs.MOVE.hard)) / 12.0, 0.0, 1.0); _heavy = maxf(_heavy, k * 0.2); velocity -= (velocity - up * velocity.dot(up)) * k * 0.2
		if pilot: pilot.landed(-_vdown)
	if _padcool <= 0.0:
		if arena.hot(global_position): # wading through lava
			burn_t += dt; if burn_t > 0.2: burn_t = 0.0; hurt(float(arena.cfg.get("burn", 4.5)), pusher(), "the river", "limb", up); game.fx.sparks(global_position + up * 0.3, up, Color("ff7a2a"), true); game.tell("snd", ["shield_hit", global_position, -12.0, 0.7])
		var p := arena.pad_at(global_position)
		if p:
			velocity = p.vel; on_floor = false; _coyote = 0.0; _padcool = 9.0; _flung = true; global_position += p.up * 0.3
			if p.has("hook"): _say("pad", global_position, -11.0, 0.7); _say("land", global_position, -8.0, 1.5)
			else: _say("pad", global_position, -8.0); _ring(p.pos, 3.5, Color(arena.cfg.build[2]), 0.3)

## How much of the pull counts at this speed up or down: the least around the top of a jump, so that it hangs there for a moment.
static func floats(v: float) -> float: return lerpf(Defs.MOVE.hang, Defs.MOVE.rise if v > 0.0 else Defs.MOVE.fall, smoothstep(0.8, 5.0, absf(v)))
## The speed to leave the ground with to get as high as it can jump.
func _leap() -> float:
	var h := float(Defs.MOVE.jump) + gain("agility", "jump"); var v := 0.0; var y := 0.0
	while y < h and v < 30.0: v += 0.05; y += v * 0.05 / (arena.grav * floats(v))
	return v * (1.12 if boost_t > 0.0 else 1.0) * (sqrt(float(Defs.LEG.spring)) if limp >= 0 else 1.0)

## Turning round at a run: the soles slide, and what lies there flies.
var _skid_t := 0.0
func _skid(hv: Vector3, run: float) -> void:
	if _skid_t > 0.0 or run < 5.0: return
	_skid_t = 0.45; var on: String = arena.surface(global_position, up)[0]; Sfx.skids(on, global_position, pilot != null, run); game.fx.wrecks.scuff(global_position + hv * 0.03, up, hv, clampf(run / 10.0, 0.4, 1.0))
	if pilot: pilot.skid(aim_basis.inverse() * hv / maxf(run, 0.1))

## Kerbs, stairs, plinths and rubble up to knee height don't stop a run. Goes up and on in one, so that nothing of the speed is lost against the riser.
func _step_up(dt: float) -> bool:
	var run := velocity - up * velocity.dot(up)
	if run.length() < 0.3: return false
	var go := run * dt; var k := KinematicCollision3D.new(); var steep := cos(floor_max_angle)
	var feel := go + run.normalized() * 0.03 # a slow robot is held off the riser by more than it moves in a tick: without this one that has come to a stop there never gets up
	if not test_move(global_transform, feel, k): return false
	if k.get_normal().dot(up) > steep: # it grazes the tread it stands on first: is there a riser behind that?
		if not test_move(global_transform.translated(up * 0.03), feel, k) or k.get_normal().dot(up) > steep: return false
	if k.get_normal().dot(up) < -0.1: return false
	var t := global_transform.translated(up * STEP); var rise := 0.0
	if test_move(global_transform, up * STEP): return false
	for more: float in [0.0, 0.12]: # only just touching the edge says nothing yet about what lies on top of it
		var ahead := run.normalized() * (maxf(go.length(), 0.14) + more)
		if test_move(t, ahead): return false
		if test_move(t.translated(ahead), -up * STEP, k) and k.get_normal().dot(up) >= steep: rise = STEP - k.get_travel().length(); break
	if rise <= 0.02: return false
	global_position += up * (rise + 0.01) + go
	if pilot: pilot.stepped(rise)
	return true

func shove(v: Vector3) -> void:
	if not v.is_finite(): return
	v = v.limit_length(90.0)
	if not mine: if game.link: game.link.ask(self, "shove", [idx, v])
	if not mine: return
	velocity += v; if v.dot(up) > 1.0: on_floor = false; _coyote = 0.0

# ---------------------------------------------------------------- combat

func _combat(dt: float) -> void:
	if sd_fuse > 0.0:
		var was := sd_fuse; sd_fuse -= dt
		if int(was * 7) != int(sd_fuse * 7): _say("beep", global_position, 2.0, 2.0 - sd_fuse)
		if sd_fuse <= 0.0:
			var at := chest(); var me := self
			game.fx.blast(at, 12.0, Color("ff5a14")); Sfx.bang("boom", at, 5.0, 0.86)
			die(null, "self-destruct", "core", Vector3.ZERO, true)
			game.explode(at, 12.0, 260.0, me, "self-destruct", 0.0); return
	elif self_destruct and not sd_used and not game.mallet:
		sd_hold += dt
		if sd_hold > 0.7: sd_used = true; sd_fuse = 1.1; sd_hold = 0.0
	else: sd_hold = 0.0
	bloom = maxf(0.0, bloom - dt * 7.0)
	if fall_t > 0.0: fire = false; reload_t = maxf(reload_t, 0.0)
	if kit_t > 0.0 and fire and not _fire_was: kit_t = 0.0 # the trigger comes first
	var edge := fire and not _fire_was; _fire_was = fire; _want = 0.18 if edge else maxf(0.0, _want - dt) # a pull that comes a moment too early still counts
	if duel.on(): duel.tick(dt); return
	if stun_t > 0.0 or kit_t > 0.0 or handless: wind = 0.0; return
	var w := weapon(); var s: Dictionary = slots[cur]
	if reload_t > 0.0 and edge and s.mag > 0: reload_t = 0.0 # better the rounds that are in it than none
	if reload_t > 0.0:
		if one_hand(): reload_t += dt * (1.0 - 1.0 / float(Defs.LEG.reload if lost >= 0 else Defs.ARM.reload))
		reload_t -= dt * (1.0 + gain("agility", "reload")) * (1.5 if over_t > 0.0 else 1.0)
		if reload_t <= 0.0: var n: int = mini(int(w.mag) - s.mag, s.res); s.mag += n; s.res -= n
		return
	if w.has("energy"): energy.tick(w, s, dt, edge); return
	wind = 0.0
	if w.has("spin"): spin = move_toward(spin, 1.0 if fire and s.mag > 0 else 0.0, dt / float(w.spin)); if spin > 0.02: Sfx.hum(1000 + idx, "spin", chest() + view_dir() * 0.6, lerpf(-26.0, -11.0 if pilot else -5.0, spin), 0.30 + 0.70 * spin)
	if swap_t > 0.0 or cool > 0.0 or not (fire if w.auto else _want > 0.0): return
	if s.mag <= 0:
		if s.res > 0: reload()
		elif w.slot == "heavy" and not edge: swap()
		elif edge: Sfx.play("empty", global_position); swap()
		return
	if w.has("spin") and spin < 1.0: return
	_want = 0.0
	_shoot(w, s)

func _shoot(w: Dictionary, s: Dictionary) -> void:
	if not w.has("endless"): s.mag -= 1
	cool = 60.0 / float(w.rpm) / (1.35 if over_t > 0.0 else 1.0); fired_t = 0.0; protect_t = 0.0
	var from := eye(); var dir := view_dir(); var id: String = s.id
	var mine_ := pilot != null and not pilot._out; var held: Node3D = pilot.gun if mine_ else rig.gun; var gk: Dictionary = Models.GUNS[gun_key()]; var tip := Vector3(0, gk.bore, gk.muz); var muzzle: Vector3 = held.global_transform * tip
	var alien := gun_key().begins_with("xeno_")
	if pilot: Sfx.mine(id, float(s.mag) / maxf(1.0, float(w.mag)), alien)
	else: Sfx.shot(id, muzzle, idx, alien)
	game.fx.muzzle(held, tip, dir, id, mine_, alien); if not alien: game.fx.case_out(held, id, velocity)
	if w.has("endless"): game.launch("rocket", from + dir * 0.7, dir * float(w.speed), self)
	elif id == "missile":
		game.launch("missile", from + dir * 0.7, dir * 46.0, self)
	else:
		var spread: float = lerpf(w.spread, w.ads, 1.0 if ads else 0.0) * (1.0 - gain("perception", "spread")) + bloom * (0.5 if ads else 1.0)
		if not on_floor and not ads: spread *= 1.1
		if armless: spread *= float(Defs.ARM.spread)
		if duck_k > 0.5: spread *= float(Defs.DUCK.spread)
		var tally := {}; var ends := []; var line := aimed(); var toys := {}
		for i in int(w.pellets):
			var a := randf() * TAU; var q := deg_to_rad(spread) * sqrt(randf())
			var d := (line * (Vector3(cos(a) * sin(q), sin(a) * sin(q), -cos(q)))).normalized()
			var end := from + d * 420.0
			var h := _ray(from, end, 7)
			if w.has("wide") and not (h and h.collider is Robot): # a shot that would shave the paint off is a hit
				var by := energy._along(from, h.position if h else end, float(w.wide)); if by.size(): h = {position = by[0][1], collider = by[0][0], normal = -d}
			if h:
				end = h.position
				if h.has("doll"):
					var t: Dictionary = toys.get_or_add(h.doll, {amt = 0.0, z = h.zone}); t.amt += w.dmg * dmg_mul * (w.head if h.zone == "head" else 1.0); t.at = end; game.fx.strike(end, h.normal, d, i > 3, alien)
				elif h.collider is Robot:
					var r: Robot = h.collider
					if enemy_of(r):
						var z := r.zone_at(end, d); var dist := from.distance_to(end)
						var amt: float = w.dmg * dmg_mul * (1.0 if dist < w.falloff else maxf(0.35, 1.0 - (dist - w.falloff) / (w.falloff * 1.6)))
						amt *= w.head if z == "head" else (1.0 if z == "core" else 0.85)
						var t: Dictionary = tally.get_or_add(r, {amt = 0.0, n = {}, z = z}); t.amt += amt; t.n[z] = t.n.get(z, 0) + 1
						if t.n[z] > t.n.get(t.z, 0): t.z = z
						game.fx.strike(end, h.normal, d, i > 3, alien)
				elif h.collider.collision_layer == 1: game.fx.hit(end, h.normal, d, id, i > 3, alien)
				else: game.fx.sparks(end, h.normal, Color("63e6ff") if h.collider.collision_layer == 4 else Color("ffc27a"))
			if i < 5: ends.append(end); game.fx.tracer(muzzle, end, _tracer(id), id, alien, self)
		game.tell("shot", [idx, id, ends], false)
		for r: Robot in tally: r.hurt(tally[r].amt, self, id, tally[r].z, dir)
		for o: Dolls.Doll in toys: arena.dolls.hurt(o, toys[o].amt, toys[o].z, dir, self, toys[o].at)
	bloom = minf(3.0, bloom + float(w.kick) * (0.5 - gain("strength", "bloom")))
	if pilot: pilot.kick(float(w.kick) * (1.0 - gain("strength", "kick")) * (0.65 if ads else 1.0))
	if id == "missile" and not w.has("endless"): shove(-dir * 4.0)

func _tracer(id: String) -> Color:
	if id == "sniper": return Color("9be8ff")
	return Color("ffb45e")

## Which part a shot travelling along dir would pass through.
func zone_at(hit: Vector3, dir: Vector3) -> String:
	if flat() > 0.6: return _zone_flat(hit, dir)
	var inv := global_basis.inverse(); var p := inv * (hit - global_position); var d := inv * dir
	var h := Vector2(d.x, d.z); var t := clampf(-Vector2(p.x, p.z).dot(h) / maxf(h.length_squared(), 0.001), 0.0, 0.6)
	var q := p + d * t; var low := 0.55 if sliding > 0.0 else float(Defs.DUCK.eye) * duck_k
	if q.y > float(build.chin) - low: return "head"
	if q.y > float(build.belt) - low and Vector2(q.x, q.z).length() < float(build.core): return "core"
	if sliding <= 0.0 and q.y < float(build.hips) - float(build.thigh) + 0.07 - low * 0.4: return "leg"
	if q.y > float(build.hips) - low and not handless and (q.x if armless else -q.x) > float(build.core): return "arm"
	return "limb"

## True once it is done, or never can be: until then the press is worth remembering.
func melee() -> bool:
	if duel.on() or handless: return true
	if swing_t > 0.0 or throw_t > 0.12 or stun_t > 0.0 or fall_t > 0.0: return false
	swing_t = float(Defs.PUNCH.wait) - gain("speed", "jab"); cool = maxf(cool, 0.30); reload_t = 0.0; swap_t = 0.0; ads = false; _punch()
	if pilot: pilot.punch()
	return true

## Quick strike. With an enemy ahead close enough it carries you into them: a big step, and with a lot of Speed two.
func fist_reach() -> float: return float(Defs.PUNCH.reach) + gain("speed", "punch")
func _punch() -> void:
	_say("melee", global_position, 0.0, 1.2); protect_t = 0.0; var dir := view_dir(); var from := eye(); var best := punchable()
	if best == null:
		if arena.dolls: for o in arena.dolls.reach(from, dir, 1.9, 0.6).slice(0, 1): game.fx.strike(Dolls.chest(o) - dir * 0.25, -dir, dir); arena.dolls.hurt(o, 46.0, "head" if pitch > 0.12 else "limb", dir, self); Sfx.play("clang", Dolls.chest(o), -9.0, 0.9)
		return
	if best.chest().distance_to(chest()) < float(Defs.PUNCH.near): _strike(best)
	elif down(): return # nobody lunges from the floor
	else: lunge_at = best; lunge_t = 0.32; on_floor = false; _coyote = 0.0

## Whoever a punch would reach right now. bare: only somebody it would finish.
func punchable(bare := false) -> Robot:
	if bare and (duel.on() or down() or swing_t > 0.0): return null
	var best: Robot = null; var bs := 0.0; var dir := view_dir(); var from := eye(); var far := fist_reach()
	for r: Robot in game.robots:
		if not r.alive or not enemy_of(r) or (bare and (r.shield > 0.0 or r.protect_t > 0.0)): continue
		var to := r.chest() - from; var d := to.length()
		if d > far or (d > 1.2 and to.normalized().dot(dir) < (0.62 if d < 2.6 else 0.90)) or _ray(from, r.chest(), 1): continue
		var score := to.normalized().dot(dir) + (far - d) * 0.12
		if score > bs: bs = score; best = r
	return best

func _strike(r: Robot) -> void:
	var dir := (r.chest() - chest()).normalized(); var flat := (dir - r.up * dir.dot(r.up)).normalized(); var behind := flat.dot(-r.aim_basis.z) > 0.55
	var y := (eye() + view_dir() * 1.6 - r.global_position).dot(r.up); var z := r.zone_tall(y, 1.55)
	var s := lvl("strength"); r.shove((dir * 7.0 + r.up * 2.0) * brawn("throw")); _ring(r.chest(), 1.4 + s * 0.28, Color("ffe08a"), 0.22 + s * 0.02); _say("bonk", r.chest(), 4.0, 0.9 if behind else 1.3 - s * 0.10) # the stronger, the deeper
	if s > 2: _say("melee", r.chest(), 2.0, 0.92 - s * 0.05)
	duel.stop = Duel.freeze(0.4); r.duel.stop = Duel.freeze(0.4); r.hurt(999.0 if behind else Defs.FIST * brawn("fist") * dmg_mul, self, "fist", z, dir)
	if pilot: pilot.landed_one(s)

func reload() -> void:
	if cur == "mallet" or reload_t > 0.0 or swap_t > 0.0 or handless: return
	var s: Dictionary = slots[cur]; var w := weapon()
	if s.mag >= w.mag or s.res <= 0: return
	reload_t = w.reload; if not pilot: _say("reload", global_position, -12.0)
	elif game.link: game.tell("snd", ["reload", global_position, -12.0, 1.0], false) # its pilot hears every part of it by itself

func swap(to := "") -> void:
	if cur == "mallet" or one_hand() or game.rockets: return
	if to == "": to = "side" if cur == "main" else "main"
	last_slot = cur; cur = to; reload_t = 0.0; spin = 0.0; swap_t = float(weapon().get("draw", 0.32)) / (1.0 + gain("agility", "draw"))
	arm(); if pilot: pilot.show_gun(); Sfx.play("draw", null, -9.0)

## Puts a found weapon in your hands and returns the one it replaces. Two weapons is the limit.
func trade(gun: Dictionary) -> Dictionary:
	if cur == "side" and slots.main.mag + slots.main.res == 0 and not gun.id in Defs.SIDES: cur = "main"; last_slot = "side" # that hand is empty since the leg
	var old: Dictionary = slots[cur]; slots[cur] = gun.duplicate(); reload_t = 0.0; spin = 0.0; bloom = 0.0; ads = false; swap_t = 0.35
	arm(); if pilot: pilot.show_gun(); Sfx.play("draw", null, -7.0)
	return old

func throw_munition() -> bool:
	if mun <= 0 or game.mallet or game.rockets: return true
	if armless: # that was the arm for it
		if pilot: Sfx.play("deny")
		return true
	if stun_t > 0.0 or swing_t > 0.30 or throw_t > 0.0 or fall_t > 0.0 or kit_t > 0.0: return false
	mun -= 1; throw_t = 0.3; cool = maxf(cool, 0.26); ads = false; reload_t = 0.0; protect_t = 0.0
	var far := 21.0 + lvl("strength") * 1.5
	if brain and is_instance_valid(brain.target): far = clampf(global_position.distance_to(brain.target.global_position) / 1.35, 7.0, far) # it skips on after it lands: that much further than it flies
	game.launch(loadout.mun, eye() + view_dir() * 0.6, view_dir() * far + up * 3.0 + velocity * 0.6, self)
	_say("swing", global_position); return true

func use_tactic() -> void:
	var id := tactic_id(); var t: Dictionary = Defs.TACTICS[id]
	if stun_t > 0.0 or tactic_wait > 0.0: return
	if lvl("software") < t.need or band < t.cost:
		if pilot: Sfx.play("deny")
		return
	band -= t.cost; tactic_wait = 0.35
	match id:
		"firewall": game.firewall(Transform3D(aim_basis, global_position - aim_basis.z * 2.6)); _say("stun", global_position, -8.0, 1.6)
		"overclock": over_t = 6.0; _say("pad", global_position, -2.0, 1.4)
		"shock":
			_ring(chest(), 14.0, Color("a14bff"), 0.5); _say("stun", global_position, 2.0, 0.8)
			for r: Robot in game.robots:
				if r.alive and enemy_of(r) and r.chest().distance_to(chest()) < 14.0: r.stun(1.6, 0.4)

## The Packet Dash. It adds to what the robot already does that way, and leaves the arc of a jump alone; falling, it takes half of that off.
func dash() -> void:
	var D := Defs.DASH; if stun_t > 0.0 or dash_wait > 0.0 or dash_t > 0.0 or (duel.on() and duel.stuck()): return
	var way := Vector3.ZERO if down() or dashes < 1.0 else _dash_way()
	if way == Vector3.ZERO: # no legs to do it with, no cell charged, or no room: then it costs nothing
		if pilot: Sfx.play("deny")
		return
	dashes -= 1.0; dash_wait = float(D.wait); kit_t = 0.0
	var rise := way.dot(up); var v := velocity.dot(up); _dash = way - up * rise; _dash_v = clampf(velocity.dot(_dash.normalized()) + float(D.more), float(D.least), float(D.most)); _dash_from = global_position; _dash_paid = 1.0; dash_t = float(D.t); sliding = 0.0; _climb = 0.3
	velocity = _dash * _dash_v + up * maxf(maxf(1.8, v) if on_floor or v >= 0.0 else v * 0.5, rise * _dash_v if rise > 0.0 else -99.0); on_floor = false; _coyote = 0.0
	var alien: bool = build.kind == "xeno"; _say("dash", global_position, -5.0, 0.78 if alien else 1.06); if alien: _say("stun", global_position, -19.0, 2.1)
	game.fx.dash(global_position, _dash, up, alien, pilot != null and not pilot.outside()); if mine: game.tell("dash", [idx, global_position, _dash], false)

# ---------------------------------------------------------------- new parts

func maimed() -> bool: return lost >= 0 or limp >= 0 or armless
## Whatever it holds, it holds with one hand: no big guns, no grenades.
func one_hand() -> bool: return lost >= 0 or armless
## 0 on both feet, 1 and 2 hopping without the left or the right one, 3 and 4 on its belly. The same for arms: how many are gone.
func leg_code() -> int: return lost + 3 if lost >= 0 else limp + 1
func arm_code() -> int: return int(armless) + int(handless)
## Takes a kit out and starts on whatever is missing.
func use_kit() -> void:
	if kit_t > 0.0 or stun_t > 0.0: return
	if kits <= 0 or not maimed() or trip_t > 0.0 or (duel.on() and duel.stuck()):
		if pilot: Sfx.play("deny"); game.toast("NO PART KIT" if maimed() and kits <= 0 else ("NOTHING TO REPLACE" if not maimed() else "NOT NOW"), "", 1.1, Color("ff9a4a") if maimed() else Color("9fb4c4"))
		return
	kit_t = Defs.KIT.t; reload_t = 0.0; ads = false; wind = 0.0; protect_t = 0.0; _say("kit", global_position, -3.0, 0.66)
func _fit(dt: float) -> void:
	if stun_t > 0.0 or not maimed(): kit_t = 0.0; return
	kit_t -= dt; if kit_t > 0.0: return
	kit_t = 0.0; kits -= 1; _ring(chest(), 1.2, Color("5dff9b"), 0.35)
	regrow(); regrow_arm()

## Off at the elbow: first the one that holds things up, then the one that does the work. Runs on every Deck; only the one that owns the robot decides it.
func lose_arm(who: Robot, with: String, dir: Vector3) -> void:
	if not alive or handless: return
	handless = armless; armless = true; arm_dmg = 0.0; kit_t = 0.0; _armwait = 0.6
	game.fx.wrecks.arm(rig, arm_code() - 1, velocity, dir); rig.unhand(arm_code()); Sfx.play("clang", chest(), -4.0, 0.95); Sfx.play("pop", chest(), -3.0, 0.85); Sfx.play("sparks", chest(), -8.0, 1.3)
	if mine:
		game.tell("arm", [idx, arm_code(), who.idx if who else -1, with, dir]); reload_t = 0.0; ads = false; throw_t = 0.0; wind = 0.0
		if cur != "mallet" and not handless: _one_hand()
	game.disarmed(self, who, with)
	if pilot: pilot.maimed()
func regrow_arm() -> void:
	if not armless: return
	armless = false; handless = false; arm_dmg = 0.0; _armwait = 0.6; rig.unhand(0); game.fx.shell(chest(), 1.0, Color("5dff9b"), 0.35); Sfx.play("reload", chest(), -4.0, 0.9)
	if mine: game.tell("arm", [idx, 0, -1, "", Vector3.ZERO])
	if pilot: game.toast("GOOD AS NEW", "" if cur == "mallet" else "Your gun lies where you lost it", 1.8, Color("5dff9b")); pilot.show_gun()
## What takes two hands falls down, and out comes the sidearm.
func _one_hand() -> void:
	if cur == "side" and slots.main.mag + slots.main.res == 0: return
	var s: Dictionary = slots.side; s.mag = Defs.WEAPONS[s.id].mag; s.res = maxi(s.res, Defs.WEAPONS[s.id].mag); game.drop_main(self); cur = "side"; last_slot = "main"; swap_t = 0.0; spin = 0.0; arm(); if pilot: pilot.show_gun()

## Swept off its feet: down on its face, and up again by itself.
func trip(t: float) -> void:
	if not alive or lost >= 0 or trip_t > 0.0 or steady > 0.0: return
	trip_t = t; sliding = 0.0; kit_t = 0.0; reload_t = 0.0; wallrun = 0.0; beat = 0.0; _lie(true)

## Where a dash goes: the way the stick is pushed, else straight ahead. Along a wall that is in the way, over what is only a step high;
## nothing at all if there is no room.
func _dash_way() -> Vector3:
	var d := aim_basis.x * mv.x - aim_basis.z * mv.y; var lift := 0.0
	if d.length() < 0.2: d = -aim_basis.z; lift = 0.0 if on_floor else clampf(sin(pitch), -0.2, 0.85)
	d = (d - up * d.dot(up)).normalized(); var k := KinematicCollision3D.new(); var at := global_transform.translated(up * 0.06)
	for i in 3:
		if not test_move(at, d * 0.9, k): break
		var t := global_transform.translated(up * STEP); if not test_move(global_transform, up * STEP) and not test_move(t, d * 0.9): break
		var n := k.get_normal(); if n.dot(up) > cos(floor_max_angle): break # a slope: up it goes
		n = (n - up * n.dot(up)).normalized(); d -= n * minf(0.0, d.dot(n)) - n * 0.02
		if i == 2 or d.length() < 0.3: return Vector3.ZERO
		d = d.normalized()
	return (d * sqrt(1.0 - lift * lift) + up * lift)

func next_tactic(d: int) -> void:
	var was := tactic
	for i in Defs.TACTIC_ORDER.size():
		tactic = posmod(tactic + d, Defs.TACTIC_ORDER.size())
		if Defs.TACTICS[tactic_id()].need <= lvl("software"): break
	if tactic != was: Sfx.play("ui")

func stun(t: float, keep := 1.0) -> void: # keep: how much bandwidth is left afterwards
	if protect_t > 0.0: return
	if not mine: if game.link: game.link.ask(self, "stun", [idx, t, keep])
	if not mine: return
	band *= keep
	stun_t = maxf(stun_t, t); reload_t = 0.0

## A plasma hit: the robot's clock runs slow for a moment.
func slow(t: float, k: float) -> void:
	if protect_t > 0.0 or not alive: return
	if not mine: if game.link: game.link.ask(self, "slow", [idx, t, k])
	if not mine: return
	slow_t = maxf(slow_t, t); slow_k = k

## Whoever hit it last: when it falls in somewhere a moment later, that was their doing.
var _want := 0.0 # seconds the last pull of the trigger is still good for
var _hitter: Robot; var _hit_at := 0 # in physics ticks
func pusher() -> Robot: return _hitter if is_instance_valid(_hitter) and _hitter.enemy_of(self) and Engine.get_physics_frames() - _hit_at < 5 * Engine.physics_ticks_per_second else null
func hurt(amt: float, who: Robot, with: String, zone: String, dir: Vector3) -> void:
	if not alive or protect_t > 0.0 or game.state != "live" or not is_finite(amt): return
	if who and who != self and with != "the river": _hitter = who; _hit_at = Engine.get_physics_frames()
	if not mine: # its own Deck settles it; show the hit straight away
		rig.jolt(dir, amt / 60.0)
		hurt_t = 0.0; Sfx.play("shield_hit", chest(), -10.0 if shield > 0.0 else -24.0); game.link.ask(self, "hurt", [idx, amt, who.idx if who else -1, with, zone, dir])
		if who and who.pilot: who.pilot.confirm(zone, false, amt, (2 if amt >= shield else 1) if shield > 0.0 else 0)
		return
	if with == "pulse": amt = Energy.bite(self, amt)
	var was := shield; var soak := minf(shield, amt * (4.0 if with == "stun" else 1.0)); shield -= soak; hull -= maxf(0.0, amt - soak); hurt_t = 0.0
	if was > 0.0 and shield <= 0.0: # pop goes the shield
		Sfx.play("shield_down", null if pilot else chest(), -8.0); game.tell("snd", ["shield_down", chest(), -2.0, 1.0], false); _ring(chest(), 1.7, rig.tint, 0.28); game.fx.sparks(chest(), up, rig.tint, true)
		if pilot: pilot.shake(0.4)
	elif was > 0.0: Sfx.play("shield_hit", null if pilot else chest(), -10.0)
	if pilot: pilot.hurt(amt, dir)
	if brain: brain.hit_by(who)
	if amt > 9.0 and with != "stun": rig.jolt(dir, amt / 60.0)
	if kit_t > 0.0 and amt > 2.0: kit_t = 0.0; if pilot: Sfx.play("deny"); game.toast("INTERRUPTED", "The kit is still there", 1.2, Color("ff9a4a"))
	if zone == "leg": leg_dmg += maxf(0.0, amt - soak)
	elif zone == "arm": arm_dmg += maxf(0.0, amt - soak)
	var gives := _gives(zone)
	if gives:
		if who and who.pilot: who.pilot.confirm(zone, false, amt)
		lose_leg(who, with, dir, -gives); return
	var dead := hull <= 0.0
	if who and who.pilot: who.pilot.confirm(zone, dead, amt, (2 if shield <= 0.0 else 1) if was > 0.0 else 0)
	if dead: die(who, with, zone, dir)
	elif zone == "arm" and not game.rockets and not handless and lost < 0 and shield <= 0.0 and arm_dmg >= float(Defs.ARM.pool) and hull <= hull_max * float(Defs.ARM.second if armless else Defs.ARM.at) and sd_fuse <= 0.0: lose_arm(who, with, dir)

func die(who: Robot, with: String, zone: String, dir: Vector3, quiet := false) -> void:
	if not alive: return
	if mine:
		gun_left = {} if cur == "mallet" else Match.as_found(slots[cur])
		verdict = game.replay.judge(self, who, with, zone); game.tell("die", [idx, who.idx if who else -1, with, zone, dir, velocity, global_position, gun_left, verdict[0], verdict[1]])
	else:
		if who and who.pilot and who != self: who.pilot.confirm(zone, true, 0.0)
		if with == "self-destruct": game.fx.blast(chest(), 12.0, Color("ff5a14")); Sfx.bang("boom", chest(), 5.0, 0.86); quiet = true
	alive = false; deaths += 1; streak = 0; _col.set_deferred("disabled", true); respawn_t = 3.0; nemesis = who
	rig.visible = true; rig.emf(false); rig.crawl = flat()
	if pilot: for i in 3: rig.animate(0.04, global_basis.inverse() * velocity, on_floor, pitch, sliding > 0.0, wall_side) # nobody has posed it while its pilot looked out of it
	rig.force_update_transform()
	game.fx.wreck(rig, velocity, _how(zone, with, quiet), dir)
	rig.visible = false
	var at := chest()
	if zone != "head": Sfx.play("clang", at, -9.0, 0.7)
	game.killed(self, who, with, zone)
	if zone == "core" and not quiet: # the reactor goes, and takes the neighbours with it. There is just time to see it coming
		Sfx.play("shield_down", at, -9.0, 1.9); game.fx.later(Wreck.FUSE, _core_blast.bind(at, who))
	if pilot: pilot.on_death()

func _core_blast(at: Vector3, who: Robot) -> void:
	game.fx.blast(at, 5.5, Color("ffb020")); Sfx.bang("core", at, 3.0)
	if mine: game.explode(at, 5.5, 60.0, who, "core blast", 0.3 if game.mallet else 0.6)

## Which of the wrecks in wreck.gd this death gets. Something that blew up throws the robot instead of sweeping it.
func _how(zone: String, with: String, quiet: bool) -> String:
	if zone == "core": return "burst" if quiet else "core"
	if zone == "leg" and with in ["explosive", "missile", "self-destruct", "core blast"]: return "limb"
	return zone if zone in ["head", "leg"] else ("leg" if lost >= 0 else "limb")

# ---------------------------------------------------------------- on one leg

func down() -> bool: return lost >= 0 or low_k > 0.25
## How far down it is, 0 to 1: falls faster and faster, gets up gently.
func flat() -> float: return low_k * low_k if lost >= 0 else smoothstep(0.0, 1.0, low_k)
func eye_h() -> float: return lerpf(EYE - maxf(0.6 if sliding > 0.0 else 0.0, float(Defs.DUCK.eye) * duck_k), Defs.LEG.eye, flat())
func zone_tall(y: float, chin: float) -> String: return "core" if flat() > 0.6 else ("head" if y > chin else ("core" if y > 0.95 else "limb"))

## The same question for one that lies down: it is long instead of tall.
func _zone_flat(hit: Vector3, dir: Vector3) -> String:
	var inv := global_basis.inverse(); var p := inv * (hit - global_position) - Vector3(0, 0.30, 0); var d := inv * dir
	var h := Vector2(d.x, d.y); var t := clampf(-Vector2(p.x, p.y).dot(h) / maxf(h.length_squared(), 0.001), 0.0, 0.6); var q := p + d * t
	if q.z < -0.18 and absf(q.x) < 0.20 and q.y > -0.08: return "head"
	return "core" if q.z < 0.30 and absf(q.x) < float(build.core) else "limb"

## A blast this close to the ground beside it goes for the legs.
func at_feet(p: Vector3) -> bool: var d := p - global_position; var y := d.dot(up); return flat() < 0.5 and y > -0.8 and y < 0.7 and (d - up * y).length() < 2.6

## 1: this hit takes a leg off. 2: it takes off all there is, instead of scrapping the robot.
func _gives(zone: String) -> int:
	var L := Defs.LEG
	if zone != "leg" or lost >= 0 or shield > 0.0 or game.mallet or game.rockets or sd_fuse > 0.0 or hull <= -L.over or leg_dmg < L.pool: return 0
	if hull <= 0.0 or (limp >= 0 and hull <= hull_max * L.at): return 2 if leg_dmg >= (hull_max - maxf(hull, 0.0)) * L.share or limp >= 0 else 0
	return 1 if limp < 0 and hull <= hull_max * L.first else 0

## A knee gives. Runs on every Deck; only the one that owns the robot decides it, and calls it with -1 for one of them and -2 for both; the others
## hear which it was, as in leg_code().
func lose_leg(who: Robot, with: String, dir: Vector3, code := -1) -> void:
	if not alive or lost >= 0 or (code in [-1, 1, 2] and limp >= 0): return
	var i := (code - 1) & 1 if code > 0 else (1 - limp if limp >= 0 else Wreck._side(self, dir)); var all := code == -2 or code > 2
	if all and limp < 0: game.fx.wrecks.leg(rig, 1 - i, velocity, dir)
	game.fx.wrecks.leg(rig, i, velocity, dir); leg_dmg = 0.0; kit_t = 0.0; _legwait = 0.6; sliding = 0.0
	if not all: _hobble(i, who, with, dir); return
	lost = i; limp = -1; swept_by = who if who != self else null; swept_with = with; fall_t = Defs.LEG.fall; beat = 0.0; _lie(true); rig.sever(-1, lost); Sfx.play("clang", global_position, -4.0, 0.8); Sfx.play("pop", global_position, -2.0, 0.7); Sfx.play("sparks", global_position, -8.0, 1.2)
	if mine:
		game.tell("leg", [idx, leg_code(), who.idx if who else -1, with, dir]); shield = 0.0; hull = Defs.LEG.hull; hurt_t = 0.0; reload_t = 0.0; ads = false; swing_t = 0.0; lunge_t = 0.0; lunge_at = null
		_one_hand()
	game.swept(self, who, with)
	if pilot: pilot.tumble()
func _hobble(i: int, who: Robot, with: String, dir: Vector3) -> void:
	limp = i; rig.sever(limp, -1); Sfx.play("clang", global_position, -5.0, 0.95); Sfx.play("pop", global_position, -3.0, 0.8); Sfx.play("sparks", global_position, -8.0, 1.2)
	if mine: game.tell("leg", [idx, leg_code(), who.idx if who else -1, with, dir]); velocity *= 0.6; ads = false; _heavy = maxf(_heavy, 0.35)
	game.swept(self, who, with)
	if pilot: pilot.maimed()

## The legs are back.
func regrow() -> void:
	if lost < 0 and limp < 0: return
	if lost >= 0: low_k = 1.0; fall_t = Defs.LEG.rise
	lost = -1; limp = -1; leg_dmg = 0.0; swept_by = null; _legwait = 0.6; rig.sever(-1, -1); Sfx.play("reload", global_position, 0.0, 0.7); _ringed()
	if mine: game.tell("leg", [idx, 0, -1, "", Vector3.ZERO])
	if pilot: game.toast("BACK ON BOTH FEET", "", 1.6, Color("5dff9b")); pilot.show_gun()
func _ringed() -> void: game.fx.shell(global_position + up * 0.4, 1.3, Color("5dff9b"), 0.4)

func _whole() -> void:
	armless = false; handless = false; arm_dmg = 0.0; kit_t = 0.0; trip_t = 0.0; steady = 0.0; dash_wait = 0.0; _armwait = 0.0; rig.unhand(0)
	lost = -1; limp = -1; dash_t = 0.0; _dash_paid = 0.0; leg_dmg = 0.0; low_k = 0.0; fall_t = 0.0; swept_by = null; _legwait = 0.0; rig.sever(-1, -1); rig.crawl = 0.0; rig.live = true; _lie(false)

## Every tick, on every Deck: falling, getting up, and the shape shots are tested against.
func _legs(dt: float) -> void:
	fall_t = maxf(0.0, fall_t - dt); _legwait -= dt; _armwait -= dt; steady = maxf(0.0, steady - dt)
	var fell := trip_t > 0.0; if fell: trip_t -= dt; if trip_t <= 0.0: steady = Defs.DUEL.trip.steady
	if lost < 0 and not fell and low_k <= 0.0:
		if limp >= 0 or armless: _trail(dt)
		if hull >= hull_max: leg_dmg = 0.0; arm_dmg = 0.0
		return
	var was := low_k
	if lost >= 0 or fell:
		low_k = minf(1.0, low_k + dt / (0.42 if lost >= 0 else float(Defs.DUEL.trip.fall)))
		if was < 1.0 and low_k >= 1.0: _thump()
	elif low_k < 0.75 or _headroom(): low_k = maxf(0.0, low_k - dt / float(Defs.LEG.rise if fall_t > 0.0 else Defs.DUEL.trip.rise))
	if lost < 0 and not fell and low_k < 0.5 and (was >= 0.5 or (_col.shape as CapsuleShape3D).height < 1.4): _lie(false)
	if not mine and velocity.length() > 0.4: beat = fposmod(beat + dt / float(Defs.LEG.beat), 1.0)

## Down on one knee, or up again if there is room to.
func _duck(dt: float) -> void:
	var want := crouch and on_floor and not down() and sliding <= 0.0 and dash_t <= 0.0 and not duel.on() and limp < 0
	if jump: crouch = false; want = false
	if not want and duck_k <= 0.0: return
	if want or _headroom(): duck_k = move_toward(duck_k, 1.0 if want else 0.0, dt / float(Defs.DUCK.time))
	_kneel()
func _kneel() -> void: # what can be hit gets shorter with it
	var c: CapsuleShape3D = _col.shape; if down(): return
	var h := float(build.height) - float(Defs.DUCK.eye) * duck_k; if absf(c.height - h) > 0.02 or (duck_k <= 0.0 and c.height != h): c.height = h; _col.position.y = h * 0.5

func _headroom() -> bool: return _ray(global_position + up * 0.3, global_position + up * (float(build.height) + 0.05)).is_empty()

func _lie(flat_: bool) -> void:
	var c: CapsuleShape3D = _col.shape
	if flat_: c.radius = 0.30; c.height = 1.30; _col.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.30, 0.15))
	else: c.radius = 0.42; c.height = build.height; _col.transform = Transform3D(Basis(), Vector3(0, float(build.height) * 0.5, 0))

func _thump() -> void:
	game.fx.wrecks.thud(global_position - aim_basis.z * 0.3, up, 1.0)
	if pilot: pilot.thumped()

## One arm forward, dig in, pull. Returns the speed right now; it averages out at the one in the table.
func _haul(dt: float) -> float:
	if fall_t > 0.0: return 0.3
	if mv.length() > 0.1:
		var was := beat; beat = fposmod(beat + dt / float(Defs.LEG.beat), 1.0)
		if was < 0.42 and beat >= 0.42 and on_floor: _say("land", global_position, -13.0, 1.5)
	return float(Defs.LEG.speed) * (1.0 - 0.75 * sin((beat - 0.02) * TAU)) * (0.35 if stun_t > 0.0 else 1.0)

func _leak(dt: float) -> void: # bleeding out. Nothing mends by itself on the way
	hurt_t = minf(hurt_t, 3.0); hull -= float(Defs.LEG.bleed) * dt
	if hull <= 0.0: die(swept_by, "bled dry", "leg", Vector3.ZERO)

func _trail(dt: float) -> void:
	if (lost >= 0 and low_k > 0.6) or limp >= 0 or armless: game.fx.wrecks.limp(self, dt)

func _mark_landing() -> void: if _vdown < -9.0: game.fx.wrecks.thud(global_position, up, clampf((-_vdown - 9.0) / 14.0, 0.15, 0.8))

## Online: what the others report. A late joiner learns here that somebody is on the floor.
func report_leg(code: int) -> void:
	if code == leg_code() or _legwait > 0.0: return
	if code == 0: regrow()
	elif code < 3: limp = code - 1; lost = -1; rig.sever(limp, -1)
	else: limp = -1; lost = code - 3; rig.sever(-1, lost); low_k = 1.0; _lie(true)

func report_arm(gone: int) -> void:
	if gone == arm_code() or _armwait > 0.0: return
	armless = gone > 0; handless = gone > 1; rig.unhand(gone)

## Its pilot left and this Deck flies it from here. What it carried is not known, so it gets what it started with.
func taken_over() -> void:
	if not one_hand() or not alive or not slots.has("side"): return
	slots.side = issue("side"); slots.main = issue("main", 0, 0); cur = "side"; arm()
