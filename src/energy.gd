class_name Energy extends RefCounted
## The five energy weapons: what each does when the trigger is held, what the others see of it, the parts that move on the gun,
## and how a bot uses it. One of these belongs to every robot. All numbers are in Defs.WEAPONS.

const GLOW := {"coil": Color("b8ff5a"), "pulse": Color("6cc4ff"), "thermal": Color("ff7a2a"), "chrono": Color("c08cff"), "gravity": Color("9a7aff")}
## What leaves the gun and flies. Match.launch and the messages know these names.
const SHELLS := {"plasma": "chrono", "gravity": "gravity"}

var r: Robot
var foe: Robot          # thermal: who the beam is on. pulse: who the next arc would find
var foe_t := 0.0
var lost := 0.0
var end := Vector3.ZERO # where the beam ends, and how much longer it is shown
var end_was := Vector3.ZERO
var beam_t := 0.0
var _held := ""
var _tick := 0.0
var _left := 0          # bolts still to come in this burst
var _tell := 0.0
var _burn := Vector3.ZERO
var _rest := false      # bot: letting it cool
var _nerve := 0.0
var go := false         # bot: this release is meant

func _init(robot: Robot) -> void: r = robot
static func is_one(id: String) -> bool: return GLOW.has(id)
func _over() -> float: return 1.35 if r.over_t > 0.0 else 1.0

# ---------------------------------------------------------------- holding the trigger. r.wind is the charge, spin or heat, and travels to the others

## Runs on the Deck that owns the robot, every tick the weapon is in its hands.
func tick(w: Dictionary, s: Dictionary, dt: float, edge: bool) -> void:
	if r.swap_t > 0.0 or _held != s.id: _held = s.id; r.wind = 0.0; foe = null; _left = 0
	if r.swap_t > 0.0: return
	if r.fire and s.mag <= 0 and r.cool <= 0.0 and _left == 0: # spent: draw the other weapon
		r.wind = 0.0; if edge: Sfx.play("empty", r.global_position)
		var o: Dictionary = r.slots.get("side" if r.cur == "main" else "main", {}); if o and o.mag + o.res > 0: r.swap()
		return
	match String(s.id):
		"coil":
			if r.fire and s.mag > 0 and r.cool <= 0.0: r.wind = minf(1.0, r.wind + dt * _over() / float(w.charge))
			elif r.wind > 0.0:
				var k := r.wind; r.wind = 0.0; if not r.fire and (go or r.brain == null): _lance(w, s, k) # a bot that lost sight of everybody lets it fade
				go = false
		"pulse":
			r.wind = move_toward(r.wind, 1.0 if r.fire else 0.0, dt * 5.0); _tick -= dt
			if _tick <= 0.0: _tick = 0.08; foe = _in_cone(w)
			if r.fire and r.cool <= 0.0: _arc(w, s)
		"thermal": _beam(w, s, dt)
		"chrono":
			var on: bool = r.fire and s.mag > 0; r.wind = move_toward(r.wind, 1.0 if on or _left > 0 else 0.0, dt / float(w.wind_t) * (_over() if on else 0.6))
			if on and _left == 0 and r.wind >= 1.0 and r.cool <= 0.0: _left = mini(int(w.burst), s.mag)
			if _left > 0 and r.cool <= 0.0: _bolt(w, s)
		"gravity":
			r.wind = clampf(1.0 - r.cool * float(w.rpm) / 60.0, 0.0, 1.0); if r.fire and r.cool <= 0.0: _lob(w, s)

func _spend(s: Dictionary, n: int, cool: float) -> void: s.mag -= n; r.cool = cool / _over(); r.fired_t = 0.0; r.protect_t = 0.0
func _kick(w: Dictionary, k := 1.0) -> void: if r.pilot: r.pilot.kick(float(w.kick) * k * (1.0 - r.gain("strength", "kick")) * (0.65 if r.ads else 1.0))

## Everyone hostile whose body comes within `wide` of the line, nearest first: [robot, where it goes in, how far along].
func _along(a: Vector3, b: Vector3, wide: float) -> Array:
	var out := []; var d := (b - a).normalized(); var l := a.distance_to(b)
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var c := (o.chest() - a).dot(d); if c < -1.0 or c > l + 1.0 or (a + d * c).distance_squared_to(o.chest()) > 4.0: continue
		var q := Geometry3D.get_closest_points_between_segments(a, b, o.global_position + o.up * 0.4, o.global_position + o.up * (float(o.build.height) - 0.3)); if q[0].distance_to(q[1]) > 0.40 + wide: continue
		var t := maxf(0.0, a.distance_to(q[0]) - 0.4); out.append([o, a + d * t, t])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[2] < y[2]); return out
func _worth(w: Dictionary, z: String) -> float: return r.dmg_mul * (float(w.head) if z == "head" else (1.0 if z == "core" else 0.85))
func _wall(a: Vector3, b: Vector3) -> Dictionary: return r._ray(a, b, 5)

## Coil-Lance: one line through everybody on it. k is how far it was charged.
func _lance(w: Dictionary, s: Dictionary, k: float) -> void:
	_spend(s, 1, 60.0 / float(w.rpm) * (0.5 + 0.5 * k)); var a := r.eye(); var d := r.view_dir(); var b := a + d * float(w.reach); var h := _wall(a, b); if h: b = h.position
	var amt: float = float(w.dmg) * lerpf(w.tap, 1.0, k * k); if h.has("doll"): r.arena.dolls.hurt(h.doll, amt * _worth(w, h.zone), h.zone, d, r, b); r.game.fx.strike(b, h.normal, d)
	var most: int = int(w.pierce) if k > 0.9 else 1; var n := 0; var pts := []
	for e: Array in _along(a, b, float(w.wide) * k):
		var z: String = e[0].zone_at(e[1], d); e[0].hurt(amt * _worth(w, z), r, "coil", z, d); pts.append(e[1]); amt *= float(w.keep); n += 1
		if n >= most: b = e[1] if most == 1 else b; break
	_kick(w, 0.25 + 0.75 * k); if k > 0.9: r.shove(-d * 2.5)
	pts.push_front(b); seen("coil", pts.slice(0, 6), k); r.game.tell("zap", [r.idx, "coil", pts.slice(0, 6), k])

## The hostile robot nearest the crosshair that an arc could reach.
func _in_cone(w: Dictionary) -> Robot:
	var a := r.eye(); var d := r.view_dir(); var best: Robot = null; var bs := deg_to_rad(float(w.cone))
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var to := o.chest() - a; var l := to.length(); if l > float(w.reach): continue
		var off := maxf(0.0, d.angle_to(to) - atan(0.5 / maxf(l, 0.5))) + l * 0.001; if off < bs and not _wall(a, o.chest()): bs = off; best = o
	return best

## Pulse-Arc: finds the nearest robot by itself, then jumps on to others close by.
func _arc(w: Dictionary, s: Dictionary) -> void:
	_spend(s, 1, 60.0 / float(w.rpm)); _kick(w); var a := r.eye(); var d := r.view_dir(); var pts := []; var got := []; var at := _in_cone(w); var amt := float(w.dmg) * r.dmg_mul; foe = at
	while at and got.size() <= int(w.hops):
		got.append(at); var p := at.chest(); pts.append(p + Vector3(randfn(0, 0.14), randfn(0, 0.14), randfn(0, 0.14))); at.hurt(amt, r, "pulse", "limb", (p - a).normalized()); amt *= float(w.keep); a = p; at = null; var near := float(w.hop)
		for o: Robot in r.game.robots:
			if o.alive and r.enemy_of(o) and not o in got: var l := o.chest().distance_to(p); if l < near and not _wall(p, o.chest()): near = l; at = o
	if pts.is_empty() and r.arena.dolls:
		var o := r.arena.dolls.ahead(a, d, float(w.reach), deg_to_rad(float(w.cone)) * 0.7); if o and not r._ray(a, Dolls.chest(o), 1): pts.append(Dolls.chest(o)); r.arena.dolls.hurt(o, amt, "limb", d, r)
	if pts.is_empty(): # nobody there: it crackles off into whatever is ahead
		var q := (d + Vector3(randfn(0, 0.06), randfn(0, 0.06), randfn(0, 0.06))).normalized(); var h := _wall(a, a + q * float(w.reach) * 0.7); pts.append(h.position if h else a + q * float(w.reach) * randf_range(0.35, 0.7))
	seen("pulse", pts, 1.0 if got.size() else 0.0); r.game.tell("zap", [r.idx, "pulse", pts, 1.0 if got.size() else 0.0], false)

## Damage of an arc once the target's shield is counted: extra on a shield, little on bare metal. Asked by Robot.hurt.
static func bite(o: Robot, amt: float) -> float:
	var w: Dictionary = Defs.WEAPONS.pulse; var on := minf(o.shield, amt * float(w.on_shield)); return on + (amt - on / float(w.on_shield)) * float(w.on_hull)

## Thermal Rupturer: the longer it stays on somebody the more it hurts, until it overheats. The heat stays with the gun.
func _beam(w: Dictionary, s: Dictionary, dt: float) -> void:
	var now := Engine.get_physics_frames(); var heat: float = maxf(0.0, s.get("heat", 0.0) - maxf(0.0, (now - int(s.get("seen", now))) / 60.0 - dt * 1.5) / float(w.vent)); s.seen = now; var hot: bool = s.get("over", false)
	if hot or not r.fire or s.mag <= 0 or r.cool > 0.0:
		heat = maxf(0.0, heat - dt / float(w.vent)); if hot and heat <= 0.0: s.over = false; if r.pilot: Sfx.play("ui", null, -6.0, 0.8)
		s.heat = heat; r.wind = heat; lost += dt; if lost > float(w.grace): foe = null; foe_t = 0.0
		return
	heat += dt / float(w.hold); r.fired_t = 0.0; r.protect_t = 0.0
	var a := r.eye(); var d := r.view_dir(); var b := a + d * float(w.reach); var h := _wall(a, b); if h: b = h.position
	var on: Array = _along(a, b, float(w.wide)); var o: Robot = null
	if on.size(): o = on[0][0]; b = on[0][1]
	if o and o == foe: foe_t += dt; lost = 0.0
	elif o: foe = o; foe_t = 0.0; lost = 0.0
	else: lost += dt; if lost > float(w.grace): foe = null; foe_t = 0.0
	if o == null and h and not h.has("doll"): _scorch(b, h.normal)
	_tick -= dt * _over()
	if _tick <= 0.0:
		_tick = 60.0 / float(w.rpm); s.mag -= 1; _kick(w)
		if o == null and h.has("doll"): r.arena.dolls.hurt(h.doll, float(w.dmg) * _worth(w, h.zone), h.zone, d, r, b); r.game.fx.sparks(b, h.normal, Color("ffb060"))
		if o: var z := o.zone_at(b, d); o.hurt(float(w.dmg) * lerpf(1.0, w.ramp, clampf(foe_t / float(w.ramp_t), 0.0, 1.0)) * _worth(w, z), r, "thermal", z, d); r.game.fx.sparks(b, -d, Color("ffb060"))
	seen("thermal", [b], heat); _tell -= dt; if _tell <= 0.0: _tell = 0.1; r.game.tell("zap", [r.idx, "thermal", [b], heat], false)
	if heat >= 1.0: heat = 1.0; s.over = true; r._say("vent", r.global_position, 0.0); r.game.fx.sparks(muzzle(r), r.up, Color("ffd9a0")); if r.pilot: r.pilot.shake(0.25)
	s.heat = heat; r.wind = heat
func heat_ramp() -> float: return clampf(foe_t / float(Defs.WEAPONS.thermal.ramp_t), 0.0, 1.0)
func _scorch(p: Vector3, n: Vector3) -> void: if p.distance_to(_burn) > 0.16: _burn = p; r.game.fx.scorch(p, n, randf_range(0.20, 0.32))

func _bolt(w: Dictionary, s: Dictionary) -> void:
	_left -= 1; _spend(s, 1, float(w.gap) if _left else 60.0 / float(w.rpm)); _kick(w); var m := muzzle(r)
	var q := deg_to_rad(lerpf(w.spread, w.ads, 1.0 if r.ads else 0.0)) * sqrt(randf()); var t := randf() * TAU; var d := (r.aim_basis * Basis(Vector3.RIGHT, r.pitch) * Vector3(cos(t) * sin(q), sin(t) * sin(q), -cos(q))).normalized()
	r.game.launch("plasma", r.eye() + d * 0.5, d * float(w.speed), r); r._say("chrono", m, 0.0 if r.pilot else 1.0, 0.92 + _left * 0.09); r.game.fx.light(m, GLOW.chrono, 2.4, 6.0, 0.08)
func _lob(w: Dictionary, s: Dictionary) -> void:
	_spend(s, 1, 60.0 / float(w.rpm)); _kick(w); var d := r.view_dir(); var m := muzzle(r); r.game.launch("gravity", r.eye() + d * 0.7, throw(w), r); r._say("gravity", m); r.game.fx.light(m, GLOW.gravity, 3.0, 8.0, 0.16); r._ring(m + d * 0.3, 0.8, GLOW.gravity, 0.25)
func throw(w: Dictionary) -> Vector3: return r.view_dir() * float(w.speed) + r.up * float(w.lob) + r.velocity * 0.4

# ---------------------------------------------------------------- what everyone sees. Called here and, through Link, on the other Decks

static func muzzle(o: Robot) -> Vector3:
	if o.pilot and o.pilot.held.visible: return o.pilot.muzzle()
	var g: Dictionary = Models.GUNS[o.gun_key()]; return o.rig.gun.global_transform * Vector3(0, g.bore, g.muz)

## pts: where the shot ends, or the robots it jumped to. k: charge, heat, or whether it found anybody.
func seen(id: String, pts: Array, k: float) -> void:
	var fx := r.game.fx; var m := muzzle(r); var c: Color = GLOW[id]; r.fired_t = 0.0; if pts.is_empty(): return
	match id:
		"coil":
			var b: Vector3 = pts[0]; fx.ribbon(m, b, Color("ffc27a"), lerpf(0.02, 0.085, k), lerpf(0.10, 0.42, k), 0.0, 0, r); fx.light(m, Color("ffb060"), 1.0 + 4.0 * k, 5.0 + 6.0 * k, 0.12 + 0.12 * k); Sfx.play("coil" if k > 0.5 else "coil_tap", m, lerpf(-6.0, 2.0, k), lerpf(1.35, 1.0, k))
			if k > 0.5: fx.ribbon(m, b, c, 0.022, 0.55, -0.13 * k, 0, r); fx.ribbon(m, b, c, 0.016, 0.7, -0.21 * k, 0, r); var d := (b - m).normalized(); for i in 3: fx.disc(m + d * (0.6 + i * 1.5), d, 0.5 - i * 0.08, c, 0.28 + i * 0.07, r, b, 0.6 + i * 1.5)
			fx.sparks(b, (m - b).normalized(), c, k > 0.9); fx.light(b, c, 3.0 * k, 6.0, 0.2); for i in range(1, pts.size()): fx.sparks(pts[i], (b - m).normalized(), c); fx.shell(pts[i], 0.7, c, 0.2)
		"pulse":
			var a := m; Sfx.play("pulse" if k > 0.0 else "pulse_idle", m, -3.0); fx.light(m, c, 2.2, 6.0, 0.09)
			for i in pts.size():
				fx.ribbon(a, pts[i], c, 0.034 - i * 0.007, 0.13, 0.20 + a.distance_to(pts[i]) * 0.016, 0, null if i else r); fx.ribbon(a, pts[i], Color("bfe6ff"), 0.013, 0.10, 0.34, 0, null if i else r)
				if k > 0.0: fx.light(pts[i], c, 1.4, 4.0, 0.10); fx.sparks(pts[i], (a - pts[i]).normalized(), c)
				a = pts[i]
		"thermal":
			end_was = end if beam_t > 0.0 else pts[0]; end = pts[0]; beam_t = 0.16
			if not r.mine: _tick -= 0.1; var q := (end - r.eye()).normalized(); var h := r._ray(end - q * 0.4, end + q * 0.3, 5); if h and not h.has("doll"): _scorch(h.position, h.normal)

## A shell of ours went off: flash and bang on every Deck, and for a gravity shot the well itself.
static func land(g: Match, who: Robot, kind: String, p: Vector3) -> void:
	if kind == "gravity": var q := Well.new(); q.game = g; q.who = who; q.add_to_group("temp"); g.add_child(q); q.global_position = p; q.reset_physics_interpolation(); return
	g.fx.shell(p, 1.5, GLOW.chrono, 0.28); g.fx.shell(p, 0.6, Color("ffd0a0"), 0.14); g.fx.sparks(p, Vector3.UP, GLOW.chrono); g.fx.light(p, GLOW.chrono, 2.6, 6.0, 0.14); Sfx.play("chrono_hit", p, 0.0)

## Rings of cold light round a robot whose clock runs slow.
static func chill(o: Robot, dt: float) -> void: if randf() < dt * 7.0: o.game.fx.disc(o.global_position + o.up * randf_range(0.1, 1.5), o.up, 0.75, Color(GLOW.chrono, 0.7), 0.45)

static var _made := {}
static func _part(k: String) -> Mesh:
	if not _made.has(k):
		match k:
			"ball": var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 24; s.rings = 12; _made[k] = s
			"quad": var q := QuadMesh.new(); q.size = Vector2(2, 2); _made[k] = q
			_: return null
	return _made[k]
static func _glow(parent: Node3D, mesh: String, mode: int, c: Color, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = _part(mesh); m.material_override = Fx.zap(mode); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.scale = Vector3.ONE * size; m.set_instance_shader_parameter("tint", c); parent.add_child(m); return m

## A plasma bolt, or the gravity shot on its way.
class Orb extends Shell:
	var slip := Vector3.ZERO  # it is drawn leaving the muzzle, though it flies from the eye
	var _n := Vector3.ZERO
	var _hit: Robot; var _toy := {}
	var _b := Node3D.new()
	var _ph := randf() * TAU
	func _ready() -> void:
		add_child(_b); life = 2.4 if kind == "plasma" else 2.6; if is_instance_valid(who): slip = Energy.muzzle(who) - global_position
		if kind == "plasma": Energy._glow(_b, "ball", 1, Energy.GLOW.chrono, 0.20); Energy._glow(_b, "ball", 1, Color("ffc48a"), 0.10)
		else: Energy._glow(_b, "ball", 3, Energy.GLOW.gravity, 0.26); Energy._glow(_b, "quad", 4, Energy.GLOW.gravity, 0.62)
		_b.position = slip
	func _process(dt: float) -> void:
		_ph += dt * 9.0; slip = slip.lerp(Vector3.ZERO, minf(1.0, dt * 9.0)); _b.position = slip
		if kind == "gravity": _b.get_child(1).rotation = Vector3(_ph * 0.5, _ph, 0)
		else: game.fx.ribbon(global_position + slip - vel * 0.045, global_position + slip, Energy.GLOW.chrono, 0.11, 0.05, 0.0, get_instance_id())
	func _physics_process(dt: float) -> void:
		life -= dt; if _done or (ghost and life < -1.0): if life < -1.0: queue_free()
		if _done: return
		if not global_position.is_finite() or not vel.is_finite() or game.arena.outside(global_position, 60.0): _done = true; life = -9.0; queue_free(); return
		var w: Dictionary = Defs.WEAPONS[Energy.SHELLS[kind]]; if kind == "gravity": vel += game.arena.gravity_at(global_position) * dt
		var a := global_position; var b := a + vel * dt; var q := PhysicsRayQueryParameters3D.create(a, b, 5); var h := get_world_3d().direct_space_state.intersect_ray(q); var stop := false; var D := game.arena.dolls; if D: h = D.ray(a, b, h); _toy = h if h.has("doll") else {}
		if h: b = h.position; _n = h.normal; stop = true
		for o: Robot in game.robots:
			if not o.alive or not is_instance_valid(who) or not who.enemy_of(o) or o.global_position.distance_squared_to(a) > 16.0: continue
			var c := Geometry3D.get_closest_points_between_segments(a, b, o.global_position + o.up * 0.4, o.global_position + o.up * (float(o.build.height) - 0.3)); if c[0].distance_to(c[1]) < 0.40 + float(w.get("wide", 0.2)): b = c[0]; _hit = o; _n = Vector3.ZERO; stop = true; break
		global_position = b; if not stop and life > 0.0: return
		if ghost: _done = true; visible = false # its owner says where it really went off
		else: burst()
	func burst() -> void:
		_done = true; var p := global_position; var w: Dictionary = Defs.WEAPONS[Energy.SHELLS[kind]]
		if kind == "gravity": p += _n * 0.95 if _n != Vector3.ZERO else Vector3.ZERO
		Energy.land(game, who, kind, p); game.tell("burst", [who.idx, kind, p, id]); queue_free(); if kind == "gravity": return
		if _toy: game.arena.dolls.hurt(_toy.doll, float(w.dmg) * who.dmg_mul, _toy.zone, vel.normalized(), who, p)
		for o: Robot in game.robots:
			if not o.alive or not who.enemy_of(o): continue
			var d := vel.normalized()
			if o == _hit: var z := o.zone_at(p, d); o.hurt(float(w.dmg) * who.dmg_mul * (float(w.head) if z == "head" else (1.0 if z == "core" else 0.9)), who, "chrono", z, d); o.slow(w.slow_t, w.slow)
			elif o.chest().distance_to(p) < float(w.splash): o.hurt(float(w.dmg) * who.dmg_mul * 0.4, who, "chrono", "limb", (o.chest() - p).normalized()); o.slow(float(w.slow_t) * 0.6, w.slow)

## Where a gravity shot landed. It draws in everybody near, on whichever Deck they live, then lets go all at once.
class Well extends Node3D:
	var game: Match
	var who: Robot
	var t := 0.0
	var _s := 0.0
	var _b: Array = []
	var _up := Vector3.UP
	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var g := game.arena.gravity_at(global_position); if g.length() > 0.5: _up = -g.normalized()
		_b = [Energy._glow(self, "ball", 3, Energy.GLOW.gravity, 0.1), Energy._glow(self, "quad", 4, Energy.GLOW.gravity, 0.1), Energy._glow(self, "ball", 1, Color(Energy.GLOW.gravity, 0.25), 0.1)]; Sfx.play("well", global_position, 3.0); game.fx.light(global_position, Energy.GLOW.gravity, 5.0, 10.0, 0.4)
	func _process(dt: float) -> void:
		var w: Dictionary = Defs.WEAPONS.gravity; var k := clampf(t * 5.0, 0.0, 1.0); var last := clampf((t - float(w.life) + 0.22) / 0.22, 0.0, 1.0); var f := k * (1.0 - last * 0.85); var c: Color = Energy.GLOW.gravity
		_b[0].scale = Vector3.ONE * (0.55 + 0.05 * sin(t * 31.0)) * maxf(f, 0.02); _b[1].basis = Arena.frame(Vector3.ZERO, _up, 0.0).basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5 + 0.18 * sin(t * 5.0)) * Basis.from_scale(Vector3.ONE * 3.0 * maxf(f, 0.02)); _b[2].scale = Vector3.ONE * float(w.reach) * lerpf(0.95, 0.12, fmod(t * 1.7, 1.0)) * maxf(f, 0.02)
		_s -= dt
		if _s <= 0.0 and last <= 0.0: # streaks falling in
			_s = 0.045; var d := (Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) - _up * 0.0).normalized(); d = (d + _up * maxf(0.0, -d.dot(_up)) * 1.6).normalized(); var l := randf_range(0.35, 0.85) * float(w.reach); game.fx.ribbon(global_position + d * l, global_position + d * maxf(0.5, l - 2.4), c.lerp(Color("ffb070"), randf() * 0.6), 0.022, 0.16, 0.05)
			if randf() < 0.3: game.fx.light(global_position, c, 3.5, 9.0, 0.22)
	func _physics_process(dt: float) -> void:
		var w: Dictionary = Defs.WEAPONS.gravity; t += dt; if game.state != "live" and game.state != "over": queue_free(); return
		var done: bool = t >= float(w.life); var p := global_position
		for o: Robot in game.robots:
			if not o.alive or (not o.mine and not (done and who.mine)): continue
			var to := p - o.chest(); var l := to.length(); if l > float(w.reach) or (l > 1.2 and o._ray(o.chest(), p, 1)): continue
			var d := to / maxf(l, 0.05)
			if done: # collapse
				if o.mine: o.shove((-d if l > 0.3 else o.up) * float(w.push) * (1.0 - 0.6 * l / float(w.reach)) + o.up * 4.5)
				if who.mine and l < float(w.blast) and who.enemy_of(o): o.hurt(float(w.dmg) * who.dmg_mul * (1.0 - 0.55 * l / float(w.blast)), who, "gravity", "limb", -d)
			elif o.protect_t <= 0.0: # off the ground first: feet hold better than gravity does
				var k := 1.0 - pow(l / float(w.reach), 2.0) * 0.75; if o.on_floor and o.velocity.dot(o.up) < 2.0: o.velocity += o.up * 3.0; o.on_floor = false; o._coyote = 0.0
				o.velocity = o.velocity.move_toward(d * minf(l * 3.2, float(w.drift)), float(w.pull) * k * dt) - game.arena.gravity_at(o.global_position) * dt * 0.8 * k
		if done and who.mine and game.arena.dolls: game.arena.dolls.blast(p, float(w.blast), float(w.dmg), who)
		if done: game.fx.shell(p, float(w.blast), Energy.GLOW.gravity, 0.4); game.fx.shell(p, 1.6, Color.WHITE, 0.16); game.fx.disc(p, _up, float(w.reach) * 0.8, Color("ffb070"), 0.45); game.fx.light(p, Energy.GLOW.gravity, 8.0, 14.0, 0.3); game.fx.sparks(p, _up, Energy.GLOW.gravity, true); Sfx.bang("implode", p, 4.0); queue_free()

# ---------------------------------------------------------------- the parts that move

## mesh, where its middle sits on the gun, and half turns round the barrel
const PARTS := {
	"coil": [["Coil_RingA", Vector3(0, 0.030, 0), 0.0], ["Coil_RingB", Vector3(0, 0.030, 0), 0.0]],
	"pulse": [["Pulse_RingA", Vector3(0, 0.030, 0), 0.0], ["Pulse_RingB", Vector3(0, 0.030, 0), 0.0], ["Pulse_Core", Vector3(0, 0.030, -0.030), 0.0]],
	"thermal": [["Thermal_Prong", Vector3(0, 0.030, 0), 0.0], ["Thermal_Prong", Vector3(0, 0.030, 0), 1.0], ["Thermal_Core", Vector3(0, 0.030, -0.030), 0.0], ["Thermal_Fins", Vector3(0, 0.030, -0.030), 0.0]],
	"chrono": [["Chrono_Drum", Vector3(0, 0.024, 0), 0.0]],
	"gravity": [["Gravity_RingA", Vector3(0, 0.030, -0.262), 0.0], ["Gravity_RingB", Vector3(0, 0.030, -0.208), 0.0]],
}

## Hangs the moving parts on a gun, or takes them off when it is another kind. Call it after every change of mesh or paint.
static func fit(gun: MeshInstance3D, id: String, skin: Dictionary, view := false, o: Robot = null) -> Trim:
	var k: Trim = gun.get_node_or_null("kit")
	if k == null and is_one(id): k = Trim.new(); k.name = "kit"; gun.add_child(k)
	if k: k.wear(id, skin, view, o, gun)
	return k

## A gun lying about or on a stand.
static func dress(gun: MeshInstance3D, id: String, skin: Dictionary) -> void: Models.skin(gun, skin); fit(gun, id, skin)

class Trim extends Node3D:
	var id := ""
	var r: Robot
	var gun: MeshInstance3D
	var bits: Array = []
	var holo: MeshInstance3D
	var view := false
	var _a := 0.0
	var _t := randf() * 20.0
	var _k := 0.0
	var _lit := -1.0
	var _shot := 0.0
	var _was := 9.0
	func wear(i: String, skin: Dictionary, v: bool, o: Robot, g: MeshInstance3D) -> void:
		gun = g; r = o; view = v; _lit = -1.0; var ours := Energy.is_one(i); visible = ours; set_process(ours)
		if i != id:
			for b: Node in get_children(): b.free()
			id = i; bits = []; holo = null
			for e: Array in Energy.PARTS.get(id, []):
				var m := MeshInstance3D.new(); m.mesh = Models.mesh("SM_Weapon_" + e[0]); m.position = e[1]; m.rotation.z = e[2] * PI; m.cast_shadow = gun.cast_shadow; add_child(m); bits.append(m)
			if id == "thermal" and not view: holo = Energy._glow(self, "quad", 5, Energy.GLOW.thermal, 0.022); holo.position = Vector3(0, 0.128, -0.004)
		for m: MeshInstance3D in bits: Models.skin(m, skin, view)
		if ours: _process(0.0)
	func _process(dt: float) -> void:
		var live: bool = r != null and is_instance_valid(r) and r.alive and r.is_inside_tree()
		var k: float = r.wind if live else 0.0; _k = lerpf(_k, k, minf(1.0, dt * 14.0)); _t += dt; if live and r.fired_t < _was: _shot = 1.0
		_was = r.fired_t if live else 9.0; _shot = maxf(0.0, _shot - dt * (4.0 if id != "gravity" else 1.6)); var glow := 1.0; if bits.is_empty() or bits[0].mesh == null: return
		match id:
			"coil": # the rings close in on the lit core as it charges, and jump apart when it fires
				_a += dt * (0.7 + 26.0 * _k * _k); glow = 0.62 + 1.0 * _k + _shot * 0.9; for i in 2: var s := 1.0 - i * 2.0; bits[i].rotation.z = _a * s; bits[i].position.z = sin(_t * 1.6 + i * 2.0) * 0.0035 * (1.0 - _k) + _shot * 0.014 * s; var q := 1.0 - 0.13 * _k + 0.16 * _shot; bits[i].scale = Vector3(q, q, 1.0)
			"pulse":
				_a += dt * (1.1 + 17.0 * _k); glow = 0.72 + 0.35 * _k + _shot * (0.35 + 0.35 * sin(_t * 90.0)); bits[0].rotation.z = _a; bits[1].rotation.z = -_a * 0.8; bits[2].rotation = Vector3(_a * 0.6, 0, 0); bits[2].scale = Vector3.ONE * (1.0 + 0.025 * sin(_t * 3.0) + 0.05 * _shot)
			"thermal": # the fork opens with the heat and hums while the beam is on
				var on: bool = live and r.energy.beam_t > 0.0; glow = 0.60 + 1.05 * _k + (0.12 * sin(_t * 70.0) if on else 0.05 * sin(_t * 2.1)); var o := 0.022 * _k + (0.0045 * sin(_t * 160.0) if on else 0.0); bits[0].rotation.x = -o; bits[1].rotation = Vector3(o, 0, PI); _a += dt * (0.35 + 5.0 * _k); bits[2].rotation.x = _a; bits[2].scale = Vector3.ONE * (1.0 + 0.035 * _k); bits[3].rotation.x = -0.26 * _k + 0.012 * sin(_t * 1.3)
				if holo: holo.set_instance_shader_parameter("tint", Color(Energy.GLOW.thermal, 0.65 + 0.35 * _k))
			"chrono": _a += dt * (0.9 + 34.0 * _k); glow = 0.70 + 0.65 * _k + 0.5 * _shot; bits[0].rotation.z = _a
			"gravity": # focus rings: they drift, tip and turn, and are flung forward by a shot
				_a += dt * (0.55 + 5.0 * _shot); glow = 0.45 + 0.55 * _k + _shot * 1.1; var P: Array = Energy.PARTS.gravity; for i in 2: var s := 1.0 - i * 2.0; bits[i].position = P[i][1] + Vector3(sin(_t * 1.1 + i) * 0.0025, cos(_t * 1.4 + i * 2.0) * 0.0030, sin(_t * 0.9 + i) * 0.004 - _shot * (0.075 - i * 0.03) + (1.0 - _k) * 0.022 * float(live)); bits[i].rotation = Vector3(sin(_t * 0.8 + i) * 0.09, cos(_t * 0.7 + i * 1.7) * 0.10, _a * s)
		if absf(glow - _lit) > 0.03: _lit = glow; var c := Color(glow, glow, glow); gun.set_instance_shader_parameter("glow_c", c); for m: MeshInstance3D in bits: m.set_instance_shader_parameter("glow_c", c)
		if live and is_visible_in_tree(): _voice(dt)
	## Sounds that last as long as the trigger is held, and the beam itself.
	func _voice(dt: float) -> void:
		var e := r.energy; var at := gun.global_position
		match id:
			"coil": if r.wind > 0.02: Sfx.hum(r.idx, "coil_up", at, lerpf(-14.0, -3.0, r.wind), 0.55 + 1.05 * r.wind)
			"chrono": if r.wind > 0.02: Sfx.hum(r.idx, "chrono_up", at, lerpf(-20.0, -7.0, r.wind), 0.5 + 0.9 * r.wind)
			"thermal":
				e.beam_t -= dt; if e.beam_t <= 0.0: return
				var m := Energy.muzzle(r); if not r.mine: e.end_was = e.end_was.lerp(e.end, minf(1.0, dt * 18.0))
				var b := e.end if r.mine else e.end_was; var c := Color("ff6a1c").lerp(Color("ffe0b0"), r.wind * 0.45); var fx := r.game.fx; Sfx.hum(r.idx, "thermal", m, -3.0, 0.9 + 0.35 * r.wind)
				fx.ribbon(m, b, c, 0.050 + 0.030 * r.wind + 0.006 * sin(_t * 80.0), 0.06, 0.0, r.idx * 3 + 1, r); fx.ribbon(m, b, Color("ff9a4a"), 0.014, 0.06, 0.055 + 0.05 * r.wind, r.idx * 3 + 2, r); if randf() < dt * 12.0: fx.light(b, Color("ff8a3a"), 2.6, 5.0, 0.14); fx.light(m, Color("ff8a3a"), 1.2, 3.5, 0.14)

# ---------------------------------------------------------------- the pilot's view: charge, heat or spin around the crosshair

static func mark(h: Hud, c: Vector2, id: String, g: float, col: Color) -> void:
	var sh := Color(0, 0, 0, 0.35 * col.a); var n := 2 if id in ["coil", "thermal"] else (3 if id != "gravity" else 4)
	for i in n: # little brackets that say which gun it is
		var a := {"coil": 0.0, "thermal": PI / 2, "pulse": -PI / 2, "chrono": PI / 2, "gravity": PI / 4}.get(id, 0.0) as float + i * TAU / n; var w := 0.42 if id != "gravity" else 0.55
		h.draw_arc(c, g + 4.0, a - w, a + w, 10, sh, 3.4, true); h.draw_arc(c, g + 4.0, a - w, a + w, 10, col, 1.7, true)
	h.draw_circle(c, 2.2, sh, true, -1, true); h.draw_circle(c, 1.3, col, true, -1, true)

static func hud(h: Hud, c: Vector2, o: Robot, p: Pilot) -> void:
	var id := o.weapon_id(); var e := o.energy; var k := o.wind; var ink := h.INK; var col: Color = GLOW[id]; var gauge := func(R: float, a0: float, a1: float, f: float, q: Color) -> void:
		h.draw_arc(c, R, a0, a1, 24, Color(0, 0, 0, 0.35), 6.0, true); h.draw_arc(c, R, a0, a1, 24, Style.soft(ink, 0.22), 3.0, true); if f > 0.01: h.draw_arc(c, R, a0, lerpf(a0, a1, clampf(f, 0.0, 1.0)), 24, q, 3.4, true)
	match id:
		"coil": # the aiming light: it tightens as the lance charges
			if k > 0.0:
				var R := lerpf(58.0, 17.0, 1.0 - pow(1.0 - k, 2.0)); var q := col if k < 1.0 else Color("f4ffd8"); for i in 6: var a := i * TAU / 6 + k * 2.4; h.draw_arc(c, R, a - 0.30, a + 0.30, 8, Color(0, 0, 0, 0.35), 5.0, true); h.draw_arc(c, R, a - 0.30, a + 0.30, 8, q, 2.4 if k < 1.0 else 3.2, true)
				if k >= 1.0: h.draw_arc(c, R + 5.0, 0, TAU, 36, Style.soft(q, 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.02)), 1.2, true)
		"pulse":
			var R := tan(deg_to_rad(Defs.WEAPONS.pulse.cone)) / tan(deg_to_rad(p.cam.fov * 0.5)) * h.size.y * 0.5; for i in 24: var a := i * TAU / 24; h.draw_arc(c, R, a, a + 0.12, 3, Style.soft(ink, 0.30 * (1.0 - smoothstep(0.15, 0.55, p._ads))), 1.3, true)
			if e.foe and e.foe.alive and not p.cam.is_position_behind(e.foe.chest()): _lock(h, p.cam.unproject_position(e.foe.chest()), clampf(700.0 / maxf(2.0, e.foe.chest().distance_to(o.eye())), 14.0, 70.0), col, 0.0)
		"thermal":
			var hot: bool = o.slots[o.cur].get("over", false); var q := Color("ffc24a").lerp(h.P.hot, clampf(k * 1.4 - 0.3, 0.0, 1.0)); gauge.call(50.0, 0.75, -0.75, k, q)
			for i in 4: var a := lerpf(0.75, -0.75, i / 3.0); h.draw_line(c + Vector2.from_angle(a) * 55.0, c + Vector2.from_angle(a) * 60.0, Style.soft(ink, 0.6), 1.2, true)
			if hot:
				if fmod(Time.get_ticks_msec() / 220.0, 1.0) < 0.6: h.text(c + Vector2(66, 6), "VENTING", 15, h.P.hot, 0, h.bold)
			elif k > 0.02: h.text(c + Vector2(66, 5), "%d K" % (290 + int(k * 3900.0)), 13, q, 0, h.bold)
			if e.foe and is_instance_valid(e.foe) and e.foe.alive and not p.cam.is_position_behind(e.foe.chest()): # the projection: brackets that close on whoever is burning
				var s := p.cam.unproject_position(e.foe.chest()); var f := e.heat_ramp(); var R := clampf(820.0 / maxf(2.0, e.foe.chest().distance_to(o.eye())), 18.0, 110.0) * lerpf(1.35, 0.9, f); _lock(h, s, R, col.lerp(Color("fff0d0"), f), f); h.text(s + Vector2(R + 10, -R + 10), "x%.1f" % lerpf(1.0, Defs.WEAPONS.thermal.ramp, f), 15, col.lerp(Color("fff0d0"), f), 0, h.bold); h.text(s + Vector2(R + 10, -R + 25), "%d m" % int(e.foe.chest().distance_to(o.eye())), 12, Style.soft(ink, 0.8))
		"chrono":
			gauge.call(44.0, PI * 0.72, PI * 0.28, k, col if k >= 1.0 else Style.soft(col, 0.7)); var n: int = e._left if e._left > 0 else (3 if o.cool <= 0.0 else 0); for i in 3: h.draw_circle(c + Vector2((i - 1) * 11.0, 57.0), 3.0, Style.soft(ink, 0.25) if i >= n else col, true, -1, true)
		"gravity":
			gauge.call(44.0, PI * 0.72, PI * 0.28, k, col); if o.cool <= 0.0 and o.slots[o.cur].mag > 0: _path(h, o, p, col)
static func _lock(h: Hud, s: Vector2, R: float, col: Color, f: float) -> void:
	for i in 4: var d := Vector2(1 if i % 2 else -1, 1 if i < 2 else -1); var l := R * 0.36; for q: Array in [[Color(0, 0, 0, 0.35), 4.0], [col, 1.8 + f]]: h.draw_polyline(PackedVector2Array([s + d * R - Vector2(d.x * l, 0), s + d * R, s + d * R - Vector2(0, d.y * l)]), q[0], q[1], true)
## Where the gravity shot would come down.
static func _path(h: Hud, o: Robot, p: Pilot, col: Color) -> void:
	var w: Dictionary = Defs.WEAPONS.gravity; var a := o.eye() + o.view_dir() * 0.7; var v := o.energy.throw(w); var g := o.game.arena.gravity_at(a); var dt := 0.09
	for i in 26:
		var b := a + v * dt + g * dt * dt * 0.5; v += g * dt; var q := o._ray(a, b, 5); if q: b = q.position
		if not p.cam.is_position_behind(b):
			var s := p.cam.unproject_position(b); if q: h.draw_arc(s, 9.0, 0, TAU, 20, Color(0, 0, 0, 0.35), 4.0, true); h.draw_arc(s, 9.0, 0, TAU, 20, col, 1.8, true); h.draw_circle(s, 2.0, col, true, -1, true)
			elif i > 2: h.draw_circle(s, maxf(1.0, 2.4 - i * 0.07), Style.soft(col, 0.75), true, -1, true)
		if q: return
		a = b

# ---------------------------------------------------------------- bots

## Aim ahead of a runner, as far as this bot thinks of that, and above him for the lob.
static func lead(o: Robot, t: Robot, dist: float, wit: float) -> Vector3:
	var id := o.weapon_id(); if id != "chrono" and id != "gravity": return Vector3.ZERO
	var w: Dictionary = Defs.WEAPONS[id]; var s: float = dist / float(w.speed); if id == "chrono": return t.velocity * s * wit
	return t.velocity * s * wit * 0.7 + o.up * (0.5 * o.game.arena.grav * s * s - float(w.lob) * s - 0.6)

## Works the trigger the way each one wants it. Bot._fight has already decided whether it would like to shoot now (b.firing):
## off is how far the gun points from where the bot means to aim, held that it isn't allowed to shoot yet.
static func bot(b: Bot, dt: float, off: float, held: bool) -> void:
	var o := b.r; var e := o.energy; var w := o.weapon(); var d := o.eye().distance_to(b.target.chest())
	match o.weapon_id():
		"coil": # charges first, lets go once it is lined up, and then takes its pause
			if o.wind <= 0.0: b.firing = b._burst > 0.0 and not held and off < 0.45
			elif o.wind < 1.0: b.firing = true; e._nerve = randf_range(0.0, 0.25)
			else:
				e._nerve -= dt; b.firing = e._nerve > 0.0 or off > maxf(deg_to_rad(b.T.slack) * 0.5, 0.35 / d)
				if not b.firing: e.go = true; b._burst = 0.0; b._rest = b._pick("rest") * 0.5 # charging was half the pause
		"pulse": b.firing = b.firing and d < float(w.reach)
		"thermal": # lets it cool before it has to
			if o.wind > 0.88: e._rest = true
			elif o.wind < 0.25: e._rest = false
			b.firing = b.firing and not e._rest and d < float(w.reach)
		"chrono": # the drum has to come up first, that isn't counted as shooting
			if o.wind < 1.0 and b._burst > 0.0: b._burst += dt; b.firing = not held and off < 0.6
		"gravity": b.firing = b.firing and d > 3.0 and d < 36.0
	o.fire = b.firing
