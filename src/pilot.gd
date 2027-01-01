class_name Pilot extends Node3D
## The player's link to a robot: camera, look input, held weapon and screen feel. You look out of its eyes or stand behind its shoulder,
## whichever you like better: with a gun it starts out with the eyes, with something to hit people with from behind, where the camera can
## also be locked on to one opponent. Aiming down the sights is always done with the eyes.

var r: Robot
var cam := Camera3D.new()
var held: Held
var hand: Node3D
var gun: MeshInstance3D
var walljump_t := 0.0
var marker := {t = 0.0, zone = "", dead = false, plate = 0}
var hurts: Array = []       # {dir, t}
var glitch := 0.0
var orbit := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _shake := 0.0
var _dip := 0.0           # a weapon being drawn
var _drop := 0.0          # knees giving after a landing
var _bob := 0.0
var _ads := 0.0
var _slow := 1.0
var _slow_want := 1.0
var _turn := Vector2.ZERO
var _edge := 0.0
var _slowt := 0.0
var _eyeh := Robot.EYE
var _emf_t := 0.0
var _zoom := false          # optic toggled on
var _help: Robot            # enemy the aim help is working on
var _help_k := 0.0
var _snap := 0.0
var _slideb := 0.0
var _knee := false          # crouching for as long as the key is down
var _roll := 0.0            # head over shoulder while falling
var on_target := false      # crosshair is over an enemy
var finish: Robot           # somebody ahead without a shield, near enough for a punch
# from outside
var view := Basis()         # where the camera looks, level with the ground the robot stands on
var tilt := -0.16           # and how far up or down
var word := ""              # what just happened, for the read-out: PARRIED, GUARD BROKEN
var word_t := 0.0
var word_c := Color.WHITE
var _out := false
var _arm := 3.0             # how far back the camera is right now
var _boom := Vector3.ZERO   # the point it turns about, which follows the robot a little late
var _side := 0.62           # which shoulder it looks over
var _lostt := 0.0           # how long the one it is locked on to has been out of sight
var pen := Vector2.ZERO     # locked on: which way the weapon is being drawn. Down is positive, as on the stick
var _pen_t := 9.0           # how long ago that was
var _brush := Vector2.ZERO  # what the mouse has added up to of late, and since when it has lain still
var _brush_t := 9.0
var _walk := false          # keyboard: slowly
var _next := ""             # a throw or a punch that has to wait for the hands
var _next_t := 0.0
var _grabt := 0.0           # how long the reload button has been held over something to pick up

func _init(robot: Robot) -> void: r = robot; held = Held.new(r); hand = held.hand; gun = held.gun

func _ready() -> void:
	top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10
	add_child(cam); cam.near = 0.05; cam.far = 1600.0; cam.current = true; cam.fov = Game.data.set.fov
	cam.add_child(held); _ball.radius = 0.24

func on_spawn() -> void:
	_zoom = false; _help = null; _out = false; _next = ""; word_t = 0.0; _go_out(outside())
	cam.current = true; held.visible = not _out; hurts.clear(); _turn = Vector2.ZERO; glitch = 0.6; _eyeh = Robot.EYE; _kick = 0.0; _kick_v = 0.0; _shake = 0.0; show_gun(); _place(0.0)

func show_gun() -> void: var id := r.weapon_id(); held.show_gun(); _window(); _dip = 1.0; Energy.fit(gun, id, r.skin, true, r)

## The lit glass in a reflex sight.
var glass: MeshInstance3D
func _window() -> void:
	if glass == null: glass = MeshInstance3D.new(); glass.mesh = QuadMesh.new(); glass.material_override = Parts.material("reticle"); glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.sorting_offset = 10.0; (glass.material_override as ShaderMaterial).render_priority = 20; gun.add_child(glass) # after everything else you can see through, Light-Sight glow included
	var g := Models.pane(r.gun_key(), r.sight()); glass.visible = g.size() > 0; if g.is_empty(): return
	glass.position = Vector3(0, g[0], g[1]); (glass.mesh as QuadMesh).size = Vector2(g[2], g[3]) * 2.0
	for k: Array in [["pane", g[4]], ["mark", g[5]], ["ink", Color(String(g[6]))], ["wide", g[2]]]: (glass.material_override as ShaderMaterial).set_shader_parameter(k[0], k[1])
func through_glass() -> bool: return glass != null and glass.visible and _ads > 0.6 and not _out
## How much nearer everything looks right now. Over the shoulder there is no lens to look through, so it is a little less.
func nearer() -> float: return lerpf(1.0, 1.0 + (r.zoom() - 1.0) * (0.75 if _out else 1.0), _ads)
func below_glass() -> float: # how far under the middle of the screen there is room for the range
	var h := (glass.mesh as QuadMesh).size.y * 0.5; _under = lerpf(_under, maxf(58.0, cam.unproject_position(glass.to_global(Vector3(0, -h, 0))).y - cam.get_viewport().get_visible_rect().size.y * 0.5 + 20.0), 0.2); return _under
var _under := 58.0

func muzzle() -> Vector3:
	return gun.global_transform * Vector3(0, Models.GUNS[r.gun_key()].bore, Models.GUNS[r.gun_key()].muz)

func kick(a: float) -> void: _kick_v += a * 0.55; held.shot(a); r.look(randf_range(-0.0028, 0.0028) * a, 0.0052 * a)
func punch() -> void: held.strike()
func tumble() -> void: _zoom = false; shake(0.9); glitch = 0.9; _roll = 0.34 if r.lost == 0 else -0.34; show_gun(); Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.8, 0.9, 0.3)
## An arm or a leg gone.
func maimed() -> void: _zoom = false; shake(0.8); glitch = 0.8; _roll = 0.16 if r.limp == 0 or r.armless else -0.16; show_gun(); _buzz(0.9, 0.9, 0.28)
func thumped() -> void: _drop = 0.9; shake(0.75); Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.3, 1.0, 0.18)
func shake(a: float) -> void: _shake = minf(1.6, _shake + a)
## A punch that connected, felt more the stronger the arm behind it.
func landed_one(s: int) -> void:
	shake(0.45 + s * 0.09)
	if not Game.data.has("no_rumble"): Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.25 + s * 0.12, 0.5 + s * 0.1, 0.12 + s * 0.02)
## The feet slide and the head goes on for a moment. way: which way, seen from the robot.
func skid(way: Vector3) -> void: _drop = maxf(_drop, 0.10); held.jolt(Vector3(way.x * 0.10, -0.05, way.z * 0.16), Vector3(way.z * 0.35, 0.0, -way.x * 0.45))
func landed(v: float) -> void: _drop = maxf(_drop, clampf(v * 0.028, 0.06, 0.55)); held.jolt(Vector3(0, -0.085 * v, 0.02 * v), Vector3(-0.14 * v, 0, randf_range(-0.04, 0.04) * v)); shake(clampf((v - 9.0) * 0.035, 0.0, 0.5)); if v > 9.0: Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.2, clampf(v * 0.03, 0.0, 0.8), 0.12)
func hurt(amt: float, dir: Vector3) -> void:
	hurts.append({dir = dir, t = 1.2}); glitch = minf(0.9, glitch + amt * 0.012); shake(amt * 0.012); Sfx.play("hurt", null, -9.0)
	if not Game.data.has("no_rumble"): Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.4, minf(1.0, amt * 0.03), 0.15)
## plate: 1 it went into the shield, 2 it took the last of it, 0 it hit metal.
func confirm(zone: String, dead: bool, _amt: float, plate := 0) -> void:
	if marker.t > 0.16 and (marker.dead or marker.plate == 2) and not dead and plate != 2: return # the bigger news stays up
	marker = {t = 0.38 if dead else (0.30 if plate == 2 else 0.16), zone = zone, dead = dead, plate = plate}
	Sfx.play("kill" if dead else ("hithead" if zone == "head" and plate != 1 else "hit"), null, -8.0 if dead or zone == "head" else -11.0, 1.22 if plate == 1 and not dead else 1.0)
	if plate == 2 and not dead: Sfx.play("shield_down", null, -9.0, 1.35); _buzz(0.0, 0.5, 0.07)
## The camera stands behind the robot for as long as it holds something to hit people with, unless the pilot likes it better inside.
func outside() -> bool:
	if r.lost >= 0 or (r.down() and not r.duel.on()): return false # knocked down in a duel, the camera stays where it is
	return int(Game.data.set.get("melee_view", 0)) == 0 if r.duel.on() else int(Game.data.set.get("gun_view", 0)) == 1
## The other view, at the press of a button. It stays that way until it is pressed again.
func flip_view() -> void:
	var k := "melee_view" if r.duel.on() else "gun_view"; Game.data.set[k] = 1 - int(Game.data.set.get(k, 0)); Game.save(); Sfx.play("aim_in", null, -8.0)
func third() -> bool: return (int(Game.data.set.get("melee_view", 0)) == 0) if r.duel.on() else int(Game.data.set.get("gun_view", 0)) == 1
## Behind the shoulder with a gun: the robot looks where the camera looks.
func over() -> bool: return _out and not r.duel.on()
## What the middle of the screen is on, seen from the eyes of the robot. From behind the shoulder the two are not in line.
var _aimed := Vector3.ZERO
func aimed() -> Basis:
	var plain := r.aim_basis * Basis(Vector3.RIGHT, r.pitch); if not over() or _aimed == Vector3.ZERO: return plain
	var d := _aimed - r.eye(); return Basis.looking_at(d, r.up) if d.length() > 0.8 and absf(d.normalized().dot(r.up)) < 0.995 else plain
func _find_aim() -> void:
	var o := cam.global_position; var d := -cam.global_basis.z; var skip := maxf((r.eye() - o).dot(d) + 0.6, 0.1); var h := r._ray(o + d * skip, o + d * 420.0, 7); _aimed = h.position if h else o + d * 420.0
func _go_out(on: bool) -> void:
	_out = on; held.visible = not on and r.alive; if r.alive: r.rig.visible = on
	if on: view = view if _gaze else r.aim_basis; _gaze = false; tilt = clampf(r.pitch, -0.5, 0.2) - 0.14; _boom = r.global_position + r.up * 1.45; _arm = 1.2
	elif not r.duel.on(): r.duel.foe = null
	elif r.duel.foe: _gaze = true # locked on it stays, and so does where one looks
## Which way the pilot looks, level.
func frame() -> Basis: return view if (_out or _gaze) and r.alive and r.duel.on() else r.aim_basis
## Looking out of its eyes and locked on, the head keeps to the other one whatever the body is doing: it can be in the middle of a blow, reeling or rolling.
## Let go of, the body looks where the head did.
var _gaze := false
func _eyes(dt: float, from: Vector3) -> Basis:
	var foe := r.duel.foe; if foe and not is_instance_valid(foe): foe = null
	if foe and not _gaze: _gaze = true; view = r.aim_basis; tilt = r.pitch
	elif foe == null and _gaze: _gaze = false; var l := r.aim_basis.inverse() * -view.z; r.look(atan2(-l.x, -l.z), tilt - r.pitch)
	if foe == null: return r.aim_basis * Basis(Vector3.RIGHT, r.pitch)
	if view.y.angle_to(r.up) > 0.0002: view = (Basis(Quaternion(view.y, r.up)) * view).orthonormalized()
	var to := foe.get_global_transform_interpolated().origin + foe.up * 1.24 - from; var h := to.dot(r.up); var far := (to - r.up * h).length()
	if far > 0.35: var b := view.inverse() * to; view = (view * Basis(Vector3.UP, atan2(-b.x, -b.z) * (1.0 - exp(-dt * 14.0)))).orthonormalized(); tilt = lerpf(tilt, clampf(atan2(h, far), -1.1, 1.1), 1.0 - exp(-dt * 12.0))
	return view * Basis(Vector3.RIGHT, tilt)
func look(yaw: float, p: float) -> void:
	if not _out or over(): r.look(yaw, p); return
	if is_finite(yaw) and is_finite(p): view = (view * Basis(Vector3.UP, yaw)).orthonormalized(); tilt = clampf(tilt + p, -1.25, 0.85)
func say(s: String, c: Color) -> void: word = s; word_c = c; word_t = 1.1
## Something came in: parried, blocked, or the guard went.
func felt(what: int, power: float) -> void:
	match what:
		Duel.PARRIED: say("PARRIED", Color("ffe08a")); shake(0.35); _buzz(0.2, 1.0, 0.14)
		Duel.BLOCKED: shake(0.18 + power * 0.4); _buzz(0.3 + power * 0.4, 0.2, 0.09)
		Duel.BROKE: say("GUARD BROKEN", Color("ff6a4a")); shake(0.9); _buzz(1.0, 0.8, 0.30)
		Duel.STAGGERED: say("STAGGERED", Color("ff6a4a")); shake(0.8); _buzz(1.0, 0.7, 0.26)
		Duel.TRIPPED: say("SWEPT", Color("ff6a4a")); shake(0.6); _buzz(0.4, 1.0, 0.24); _jab_v += Vector2(0.0, -2.2)
		Duel.HIT: shake(0.2)
## A blow that landed on it: the picture goes the way the blow went, and further the harder it was.
func struck(dir: Vector3, round_: Vector3, power: float, spine: bool) -> void:
	var b := cam.global_basis; var w := round_ * 1.0 + dir * 0.5; _jab_v += Vector2(-w.dot(b.x) * (1.1 + power * 2.6), -(0.5 + power * 1.8) * (1.4 if spine else 1.0)); shake(0.15 + power * 0.5)
	if spine: say("BACKSTABBED", Color("ff6a4a")); glitch = maxf(glitch, 0.7); shake(0.5); _buzz(1.0, 1.0, 0.30)
var _jab := Vector2.ZERO    # the picture knocked sideways and up or down, springing back
var _jab_v := Vector2.ZERO
func _spring(dt: float) -> void: var d := minf(dt, 0.033); _jab_v += (-_jab * 260.0 - _jab_v * 24.0) * d; _jab = (_jab + _jab_v * d).limit_length(0.25)
## What became of a blow of one's own.
func landed_blow(o: Robot, what: int, power: float) -> void:
	match what:
		Duel.SPINE: say("BACKSTAB", Color("ffd166")); shake(0.7); _jab_v += Vector2(0.0, -2.4); _buzz(0.8, 1.0, 0.26)
		Duel.STAGGERED: say("STAGGERED", Color("ffd166")); _jab_v += Vector2(Duel.swing(r.duel.act) * 1.2, -1.8); shake(0.6); _buzz(0.6, 0.9, 0.20)
		Duel.TRIPPED: say("SWEPT", Color("ffd166")); shake(0.3); _buzz(0.3, 0.8, 0.14)
		Duel.SEVERED: say("DISARMED", Color("ffd166")); shake(0.6); _buzz(0.7, 1.0, 0.22)
		Duel.HIT: _jab_v += Vector2(Duel.swing(r.duel.act) * (0.5 + power), -0.4 - power * 1.8); shake(0.22 + power * 0.8); _buzz(0.25 + power * 0.5, 0.4 + power * 0.6, 0.09 + power * 0.10)
		Duel.BLOCKED: Sfx.play("hit", null, -14.0, 0.7); _buzz(0.35, 0.1, 0.07)
		Duel.BROKE: say("GUARD BROKEN", Color("ffd166")); shake(0.5); _buzz(0.5, 0.8, 0.16)
		Duel.PARRIED: say("YOU WERE PARRIED", Color("ff6a4a")); glitch = maxf(glitch, 0.5); shake(0.7); _buzz(1.0, 0.4, 0.25)
	if what in [Duel.HIT, Duel.BROKE, Duel.TRIPPED, Duel.STAGGERED] and r.duel.foe == null and o.alive and int(Game.data.set.get("melee_lock", 0)) == 0: _lock(o)
## A blow on its way here glints a moment before it lands. That is when to raise the guard to throw it back.
func _tells() -> void:
	for o: Robot in r.game.robots:
		var d := o.duel; if not o.alive or not d.striking() or not r.enemy_of(o): continue
		var left := d.due(); if left > float(Defs.DUEL.tell) or left < 0.05 or _told.get(o, -1) == d.serial: continue
		var v := r.chest() - o.chest(); var n := v.length(); if n > float(d.table().carry) + 0.8 or v.dot(-o.aim_basis.z) < n * 0.5 or d.act == Duel.RIPOSTE: continue
		_told[o] = d.serial; var at := o.rig.gun.get_global_transform_interpolated() * Vector3(0, 0, -0.92); var b := cam.global_basis; at += b.z * 0.25; var c := Color("fff2c8")
		for q: Vector3 in [b.x * 0.42, b.y * 0.42, (b.x + b.y) * 0.16, (b.x - b.y) * 0.16]: r.game.fx.ribbon(at - q, at + q, c, 0.035, 0.13)
		r.game.fx.light(at, c, 2.0, 3.0, 0.10); Sfx.play("glint", null, -11.0)
var _told := {}
func _buzz(a: float, b: float, t: float) -> void: if not Game.data.has("no_rumble"): Input.start_joy_vibration(maxi(0, Game.pad_dev), clampf(a, 0.0, 1.0), clampf(b, 0.0, 1.0), t)

# ---------------------------------------------------------------- locked on

func _lock(o: Robot) -> void: if o != r.duel.foe: r.duel.foe = o; _lostt = 0.0; _brush = Vector2.ZERO; Sfx.play("aim_in" if o else "aim_out", null, -9.0)

## Everyone the camera could lock on to: [how far off the middle, how far to the right, robot].
func _worth_it(wide: float) -> Array:
	var l := []; var e := cam.global_position; var b := cam.global_basis
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var d := o.chest().distance_to(r.chest()); var v := b.inverse() * (o.chest() - e); var x := atan2(v.x, -v.z); if d > float(Defs.DUEL.see) or (absf(x) > wide and d > 5.0) or (r._ray(e, o.chest(), 1) and r._ray(r.eye(), o.chest(), 1)): continue
		l.append([absf(x) + d * 0.035, x, o])
	l.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0]); return l

func _toggle_lock() -> void:
	if r.duel.foe: _lock(null); return
	var l := _worth_it(0.75); if l.size(): _lock(l[0][2]); return
	view = r.aim_basis; tilt = -0.16; Sfx.play("aim_out", null, -9.0) # nobody there: back behind the shoulder

## The next one over, to the left or the right, and after the last of them the first again. False if there is nobody else.
func _switch(s: float) -> bool:
	var here := cam.global_basis.inverse() * (r.duel.foe.chest() - cam.global_position); var x0 := atan2(here.x, -here.z); var best: Robot = null; var bs := 99.0
	for e: Array in _worth_it(1.3):
		var gap := (float(e[1]) - x0) * s; if gap <= 0.02: gap += 20.0
		if e[2] != r.duel.foe and gap < bs: bs = gap; best = e[2]
	if best: _lock(best)
	return best != null

## Does the right stick move the weapon instead of the eyes? Locked on it does. Looking out of its eyes, it also does behind a raised guard with nobody locked on.
func draws() -> bool: return r.duel.foe != null or (not _out and r.duel.guard)

## Locked on, the right stick (or the mouse) has nothing to look for: it draws. Which way it is pushed is where the weapon is held, where a blow comes from and
## what a guard keeps out. Let go of, it counts for a moment longer and then the weapon comes back to the middle.
func _draw(dt: float) -> void:
	var d := r.duel; var D: Dictionary = Defs.DUEL.line; _pen_t += dt; _brush_t += dt; if _brush_t > 0.7: _brush = _brush.move_toward(Vector2.ZERO, dt * 5.0)
	d.freely = d.foe == null and draws(); if not draws(): d.line = Duel.MID; pen = Vector2.ZERO; _brush = Vector2.ZERO; _pen_t = 9.0; return
	var v := Game.stick(true); if v.length() > float(D.dead): _brush = Vector2.ZERO
	elif _brush.length() > 0.5: v = _brush
	else: v = Vector2.ZERO
	if v != Vector2.ZERO: pen = v; _pen_t = 0.0; d.line = _drawn(v, d.line, d.striking())
	elif _pen_t > float(D.linger): d.line = Duel.MID; pen = pen.move_toward(Vector2.ZERO, dt * 6.0)
## Up, down or to a side: whichever it is nearest to, and a little further before it changes. With a blow on its way up and down is what matters.
static func _drawn(v: Vector2, was: int, steering: bool) -> int:
	var x := absf(v.x) * (1.25 if was in [Duel.LEFT, Duel.RIGHT] else 1.0); var y := absf(v.y) * (1.25 if was in [Duel.HIGH, Duel.LOW] else 1.0) * (1.6 if steering else 1.0)
	return (Duel.RIGHT if v.x > 0.0 else Duel.LEFT) if x >= y else (Duel.LOW if v.y > 0.0 else Duel.HIGH)

func _mind_lock(dt: float) -> void:
	var o := r.duel.foe; if o == null: return
	if not is_instance_valid(o) or not o.alive:
		r.duel.foe = null; var l := _worth_it(1.6).filter(func(e: Array) -> bool: return e[2].global_position.distance_to(r.global_position) < 13.0); if l.size(): _lock(l[0][2])
		return
	_lostt = 0.0 if not r._ray(r.eye(), o.chest(), 1) else _lostt + dt
	if _lostt > 2.5 or o.global_position.distance_to(r.global_position) > float(Defs.DUEL.keep): _lock(null)

## Turns the robot itself: to its opponent, or the way it is going.
func _face(dt: float, wish: Vector3) -> void:
	var d := r.duel; var to := Vector3.ZERO; var rate := 11.0
	if d.foe: to = d.foe.chest() - r.chest()
	elif wish.length() > 0.15: to = wish
	r.pitch = clampf(asin(clampf((d.foe.chest() - r.eye()).normalized().dot(r.up), -1.0, 1.0)), -0.9, 0.9) if d.foe else lerpf(r.pitch, minf(tilt + 0.14, 0.7), minf(1.0, dt * 10.0))
	if not d.loose() or r.stun_t > 0.0 or to.length() < 0.05: return
	var l := r.aim_basis.inverse() * to; var a := atan2(-l.x, -l.z); var most := rate * dt; r.look(clampf(a * minf(1.0, dt * 16.0), -most, most), 0.0)

func on_death() -> void: _out = false; _gaze = false; r.duel.foe = null; held.visible = false; glitch = 1.0; orbit = 0.0; Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.9, 0.9, 0.35)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and r.alive and r.brain == null:
		var s: float = 0.0017 * Game.data.set.mouse / nearer()
		if r.duel.on() and draws():
			_brush = (_brush + e.screen_relative * 0.014 * float(Game.data.set.mouse)).limit_length(1.0); _brush_t = 0.0 # it draws
			return
		look(-e.screen_relative.x * s, -e.screen_relative.y * s * (-1.0 if Game.data.set.invert else 1.0))

func _process(dt: float) -> void:
	word_t -= dt; if _out != outside() and r.alive: _go_out(outside()); if not _out: show_gun()
	marker.t -= dt; walljump_t = maxf(0.0, walljump_t - dt); glitch = move_toward(glitch, 0.55 if r.stun_t > 0.0 and r.alive else 0.0, dt * 2.2)
	for h: Dictionary in hurts.duplicate(): h.t -= dt; if h.t <= 0.0: hurts.erase(h)
	_emf_t -= dt
	if _emf_t <= 0.0:
		_emf_t = 0.1
		for o: Robot in r.game.robots: if o != r: o.rig.emf(r.alive and r.light_t > 0.0 and o.alive and r.enemy_of(o))
	if r.alive and r.brain == null: r.align(dt)
	if r.alive and _out:
		if view.y.angle_to(r.up) > 0.0002: view = (Basis(Quaternion(view.y, r.up)) * view).orthonormalized()
		if r.brain and r.duel.foe == null: view = view.slerp(r.aim_basis, minf(1.0, dt * 6.0)).orthonormalized()
		_mind_lock(dt)
	elif r.alive and r.duel.on(): _mind_lock(dt)
	if r.duel.foe and not r.duel.on(): r.duel.foe = null
	if r.alive and r.duel.on(): _tells()
	if r.alive and r.brain == null: _drive(dt)
	_place(dt)

func _drive(dt: float) -> void:
	if Game.menu_open: r.mv = Vector2.ZERO; r.fire = false; r.ads = false; r.jump_held = false; r.self_destruct = false; r.duel.guard = false; _turn = Vector2.ZERO; return # the pause menu is up in a match with friends
	var ls := Game.stick(false); var keys := Input.get_vector("left", "right", "back", "fwd")
	if Input.is_action_just_pressed("walk"): _walk = not _walk
	r.mv = Vector2(ls.x, -ls.y) if ls.length() > keys.length() else keys * (0.42 if _walk else 1.0)
	if r.duel.on() and (_out or (_gaze and r.duel.foe)): var w := view.x * r.mv.x - view.z * r.mv.y; _face(dt, w); var l := r.aim_basis.inverse() * w; r.mv = Vector2(l.x, -l.z)
	if r.duel.on(): _spar(dt); return
	if Input.is_action_just_pressed("jump"): r.jump = true
	r.jump_held = Input.is_action_pressed("jump"); r.fire = Input.is_action_pressed("fire")
	if Input.is_action_just_pressed("low"): # one button: at a run a slide, standing still down on one knee, and up again
		if r.velocity.length() > 4.0 and not r.crouch: _slideb = 0.35
		else: r.crouch = not r.crouch; Sfx.play("land", null, -22.0, 1.5)
	if Input.is_action_just_pressed("zoom"):
		_zoom = not _zoom
		if _zoom: _snap = 0.14
	if Input.is_action_just_pressed("ads"): _snap = 0.14
	if r.swing_t > 0.0 or r.stun_t > 0.0: _zoom = false # a reload only lowers the sight: it comes back up by itself
	var was := r.ads; r.ads = (_zoom or Input.is_action_pressed("ads")) and r.reload_t <= 0.0 and r.swing_t <= 0.0
	if r.ads != was: Sfx.play("aim_in" if r.ads else "aim_out", null, -10.0)
	r.self_destruct = Input.is_action_pressed("selfdestruct")
	if Input.is_action_just_pressed("slide"): _slideb = 0.35 if r.velocity.length() > 4.0 else 0.0; _knee = true
	if _knee: if not Input.is_action_pressed("slide"): _knee = false; r.crouch = false
	if _knee and r.sliding <= 0.0 and _slideb <= 0.0: r.crouch = true # that key held down
	_slideb -= dt; if _slideb > 0.0: r.slide = true; if r.sliding > 0.0: _slideb = 0.0
	if Input.is_action_just_pressed("next_tactic"): r.next_tactic(1)
	if Input.is_action_just_pressed("prev_tactic"): r.next_tactic(-1)
	if r.game.state != "live": return
	if Input.is_action_just_pressed("dash"): r.dash()
	if Input.is_action_just_pressed("kit"): _zoom = false; r.use_kit()
	if Input.is_action_just_pressed("reload"): r.reload()
	if not Input.is_action_pressed("reload"): _grabt = 0.0
	elif Game.pad and r.near and _grabt >= 0.0: _grabt += dt; if _grabt > 0.28: _grabt = -1.0; _zoom = false; r.game.grab(r, r.near) # held over a weapon: that one, please
	if Input.is_action_just_pressed("swap"): _zoom = false; r.swap()
	for k: String in ["throw", "melee"]: if Input.is_action_just_pressed(k): _next = k; _next_t = 0.28; _zoom = false # pressed a moment too early it is done as soon as the hands are free
	_next_t -= dt
	if _next != "" and (_next_t <= 0.0 or (r.throw_munition() if _next == "throw" else r.melee())): _next = ""
	if Input.is_action_just_pressed("interact") and r.near: _zoom = false; r.game.grab(r, r.near)
	if Input.is_action_just_pressed("tactic"): r.use_tactic()
	_stick_look(dt)

## The controls while there is something to hit people with in its hands.
func _spar(dt: float) -> void:
	var d := r.duel; var live := r.game.state == "live"; _zoom = false; r.ads = false
	if Input.is_action_just_pressed("jump"): r.jump = true
	r.jump_held = Input.is_action_pressed("jump"); r.fire = Input.is_action_pressed("fire") and live; d.guard = Game.guarding() and live
	_next = "" # what the hands were about to do with the gun
	if Input.is_action_just_pressed("low") and d.foe == null and r.velocity.length() > 4.0: _slideb = 0.35 # one button: at a run with nobody locked on it slides, else it thrusts
	elif Input.is_action_just_pressed("poke") and live: d.poke = true
	r.self_destruct = false; _slideb -= dt; if _slideb > 0.0: r.slide = true; if r.sliding > 0.0: _slideb = 0.0
	var on := d.foe != null; var other := 0.0 # locked on, the buttons that choose a tactic choose an opponent
	if on: other = -1.0 if Input.is_action_just_pressed("foe_l") else (1.0 if Input.is_action_just_pressed("foe_r") else 0.0)
	else:
		if Input.is_action_just_pressed("next_tactic"): r.next_tactic(1)
		if Input.is_action_just_pressed("prev_tactic"): r.next_tactic(-1)
	if other != 0.0: _switch(other)
	if Input.is_action_just_pressed("lock"): _toggle_lock()
	_draw(dt)
	if live:
		if Input.is_action_just_pressed("light"): d.light = true
		if Input.is_action_just_pressed("sweep"): d.sweep = true
		if Input.is_action_just_pressed("dodge"): d.dodge = true
		if Input.is_action_just_pressed("dash"): r.dash()
		if Input.is_action_just_pressed("kit"): r.use_kit()
		if Input.is_action_just_pressed("tactic"): r.use_tactic()
	if draws(): _turn = Vector2.ZERO
	else: _stick_look(dt)

## Right stick aim: fine control near the middle, quick sweeps at the edge. Sideways is faster than up and
## down, and a mostly sideways push stays level instead of wandering.
func _stick_look(dt: float) -> void:
	var v := Game.stick(true); var m := v.length()
	if absf(v.x) > absf(v.y): v.y *= smoothstep(0.0, 0.30, absf(v.y) / maxf(absf(v.x), 0.001))
	_edge = move_toward(_edge, 1.0 if m > 0.94 else 0.0, dt * (3.4 if m > 0.94 else 8.0))
	var want := Vector2.ZERO
	if m > 0.0: want = v / m * (0.30 * m + 0.70 * pow(m, 2.6)) * (2.75 + 1.35 * _edge * (1.0 - _ads))
	_slowt -= dt
	if _slowt <= 0.0: _slowt = 0.06; finish = r.punchable(true); if not _out or over(): _find_help()
	if _out and not over(): _help = null
	var help := _aim_help(dt, m)
	want *= float(Game.data.set.pad) * help * lerpf(1.0, float(Game.data.set.zoom), _ads) / nearer()
	var rate: float = [1000.0, 34.0, 16.0][int(Game.data.set.smooth)]
	_turn = _turn.lerp(want, 1.0 - exp(-dt * rate * (1.6 if want.length() < _turn.length() else 1.0)))
	if _turn.length() > 0.0005: look(-_turn.x * dt, -_turn.y * dt * 0.62 * (-1.0 if Game.data.set.invert else 1.0))

## Picks the enemy nearest the crosshair that is actually in view.
func _find_help() -> void:
	_help = null; var best := 0.16; var e := r.eye(); var f := r.view_dir()
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var to := o.chest() - e; var a := f.angle_to(to)
		if a < best and to.length() < 130.0 and not r._ray(e, o.chest(), 5): best = a; _help = o

## Drag inside an enemy's outline, less around its edge, a little of its movement followed for you, and a
## short pull toward it as the optic comes up. Returns how much to slow the stick.
func _aim_help(dt: float, m: float) -> float:
	on_target = false; _snap -= dt
	if _help == null or not _help.alive: _help_k = 0.0; return 1.0
	var to := _help.chest() - r.eye(); var d := maxf(to.length(), 1.0); var l := (r.aim_basis * Basis(Vector3.RIGHT, r.pitch)).inverse() * to
	var off := Vector2(atan2(-l.x, -l.z), atan2(l.y, Vector2(l.x, l.z).length())); var half := Vector2(maxf(0.55 / d, 0.010), maxf(0.95 / d, 0.014))
	var k := maxf(absf(off.x) / half.x, absf(off.y) / half.y); on_target = k < 1.0
	if not Game.data.set.assist or not Game.pad: return 1.0
	_help_k = lerpf(_help_k, 1.0 - smoothstep(0.9, 2.4, k), minf(1.0, dt * 14.0))
	if _snap > 0.0 and k < 4.0: r.look(off.x * minf(1.0, dt * 9.0), off.y * minf(1.0, dt * 6.0))
	if _help_k > 0.02 and (m > 0.02 or r.mv.length() > 0.15):
		var rel := _help.velocity - r.velocity; var b := r.aim_basis; var firm := 1.5 if r.ads and r.sight() == "scope" else 1.0 # one shot a second has to be worth lining up
		r.look(-rel.dot(b.x) / d * dt * 0.45 * firm * _help_k, rel.dot(b.y) / d * dt * 0.22 * firm * _help_k)
	return 1.0 - (0.60 if r.ads and r.sight() == "scope" else 0.48) * _help_k

func _place(dt: float) -> void:
	var t := r.get_global_transform_interpolated() if r.is_inside_tree() else Transform3D()
	_shake = move_toward(_shake, 0.0, dt * 2.6); t.origin += (t.basis.y.normalized() - r.up) * 0.95 # turning over, it is the middle of the robot that flies straight
	if not r.alive: # wreck view, turning toward whoever did it
		orbit += dt
		var c := r.global_position + r.up * 1.6; var back := r.aim_basis.z
		if r.nemesis and r.nemesis.alive: back = (c - r.nemesis.chest()); back -= r.up * back.dot(r.up); back = back.normalized() if back.length() > 0.1 else r.aim_basis.z
		var at := c + back.rotated(r.up, sin(orbit * 0.4) * 0.4) * (4.5 + orbit) + r.up * 2.0
		var h := r._ray(c, at); if h: at = h.position + h.normal * 0.3
		if at.distance_to(c) > 0.1: cam.global_transform = Transform3D(Basis.looking_at(c - at, r.up), at)
		cam.fov = 70.0; return
	if over(): _place_over(dt, t); _find_aim(); return
	if _out: _place_out(dt, t); return
	_eyeh = lerpf(_eyeh, Robot.EYE - maxf(0.75 if r.sliding > 0.0 else 0.0, float(Defs.DUCK.eye) if r.duck_k > 0.0 and r.crouch else 0.0), minf(1.0, dt * 14.0))
	_kick_v = move_toward(lerpf(_kick_v, 0.0, minf(1.0, dt * 14.0)), 0.0, dt); _kick = lerpf(_kick, _kick_v, minf(1.0, dt * 30.0))
	_dip = lerpf(_dip, 0.0, minf(1.0, dt * 9.0)); _drop = lerpf(_drop, 0.0, minf(1.0, dt * 9.0))
	var zoomed := r.ads and r.cur != "mallet"
	_ads = move_toward(_ads, 1.0 if zoomed else 0.0, dt * 9.0 * float(Defs.SIGHTS.get(r.sight(), {up = 1.0}).up))
	var speed := r.velocity.length(); var sh := _shake * _shake * 0.05
	if r.on_floor: _bob += dt * speed * 1.37
	_roll = lerpf(_roll, 0.0, minf(1.0, dt * 2.6)); var roll := r.wall_side * 0.16 + _roll - r.mv.x * 0.012 * (1.0 - _ads)
	_spring(dt); var b := _eyes(dt, t.origin + r.up * _eyeh) * Basis.from_euler(Vector3(_kick * 0.012, 0, 0)) * Basis.from_euler(Vector3(randfn(0, sh) + _jab.y, randfn(0, sh) + _jab.x, roll + randfn(0, sh) + _jab.x * 0.5))
	cam.global_transform = Transform3D(b.orthonormalized(), t.origin + r.up * (_eyeh - _dip * 0.02 - _drop * 0.34 - absf(sin(_bob)) * 0.035 * clampf(speed / 7.0, 0.0, 1.2) * (1.0 - _ads * 0.7)))
	var base: float = Game.data.set.fov + clampf((speed - 10.0) * 1.3, 0.0, 11.0) * (1.0 - _ads)
	cam.fov = lerpf(cam.fov, base / lerpf(1.0, r.zoom(), _ads), minf(1.0, dt * 16.0) if dt > 0.0 else 1.0)
	held.place(dt, cam.global_basis, cam.fov, _ads, 0.0, _dip, _bob)

## Over the shoulder, with a gun. It looks exactly where the robot aims. Zooming in, the camera comes up close behind that shoulder.
func _place_over(dt: float, t: Transform3D) -> void:
	var up := r.up; var speed := r.velocity.length(); _drop = lerpf(_drop, 0.0, minf(1.0, dt * 9.0)); _ads = move_toward(_ads, 1.0 if r.ads and r.cur != "mallet" else 0.0, dt * 6.5 * float(Defs.SIGHTS.get(r.sight(), {up = 1.0}).up)); var in_ := smoothstep(0.0, 1.0, _ads)
	_kick_v = move_toward(lerpf(_kick_v, 0.0, minf(1.0, dt * 14.0)), 0.0, dt); _kick = lerpf(_kick, _kick_v, minf(1.0, dt * 30.0)); view = r.aim_basis; tilt = r.pitch
	var at := t.origin + up * (1.52 - _drop * 0.25 - maxf(0.45 if r.sliding > 0.0 else 0.0, 0.36 * r.duck_k)); if (at - _boom).length() > 4.0: _boom = at
	_boom = _boom.lerp(at, 1.0 - exp(-dt * 22.0)); _side = lerpf(_side, 0.62, minf(1.0, dt * 6.0)); var want := lerpf(2.05 + 0.30 * smoothstep(6.0, 10.0, speed), 1.10, in_)
	var b := r.aim_basis * Basis(Vector3.RIGHT, r.pitch + _kick * 0.008); var go := b.z * want + r.aim_basis.x * lerpf(_side, 0.50, in_) + up * lerpf(0.30, 0.20, in_)
	go = _reel(t.origin + up * minf(1.1, (at - t.origin).dot(up)), go); var far := go.length(); _arm = far if far < _arm else minf(far, _arm + dt * (3.0 + _arm * 2.5)); var sh := _shake * _shake * 0.035; var p := _boom + go.normalized() * _arm
	cam.global_transform = Transform3D((b * Basis.from_euler(Vector3(randfn(0, sh), randfn(0, sh), randfn(0, sh) + r.wall_side * 0.08))).orthonormalized(), p)
	cam.fov = lerpf(cam.fov, clampf(float(Game.data.set.fov) * 0.94 + clampf((speed - 10.0) * 1.1, 0.0, 9.0) * (1.0 - _ads), 50.0, 98.0) / nearer(), minf(1.0, dt * 14.0) if dt > 0.0 else 1.0); _clear(p, t.origin + up * 1.1, lerpf(1.12, 0.78, in_))

## Behind the shoulder. Locked on, it keeps both of them in the picture: the opponent near the middle, one's own robot in front and to the side.
func _place_out(dt: float, t: Transform3D) -> void:
	var up := r.up; var foe := r.duel.foe; var want := 2.85; var speed := r.velocity.length(); _drop = lerpf(_drop, 0.0, minf(1.0, dt * 9.0)); _ads = 0.0; _kick = 0.0; _kick_v = 0.0
	var at := t.origin + up * (1.42 - _drop * 0.25); var lag := at - _boom; if lag.length() > 4.0: _boom = at
	_boom = _boom.lerp(at, 1.0 - exp(-dt * 15.0))
	if foe and is_instance_valid(foe):
		var ft := foe.get_global_transform_interpolated().origin + foe.up * 1.1; var to := ft - (t.origin + up * 1.1); var h := to.dot(up); var flat := to - up * h; var d := maxf(flat.length(), 0.6)
		var b2 := view.inverse() * flat; var k := 1.0 - exp(-dt * 8.5); view = (view * Basis(Vector3.UP, atan2(-b2.x, -b2.z) * k)).orthonormalized()
		tilt = lerpf(tilt, clampf(atan2(h, d + 1.6) * 0.75 - lerpf(0.33, 0.14, smoothstep(1.5, 9.0, d)), -1.0, 0.7), 1.0 - exp(-dt * 6.0)); want += clampf((d - 3.0) * 0.12, 0.0, 0.7) + clampf(h * 0.25, 0.0, 0.8)
	want += 0.20 * smoothstep(6.0, 10.0, speed)
	_side = lerpf(_side, 0.30 if foe else 0.22, minf(1.0, dt * 4.0))
	var b := view * Basis(Vector3.RIGHT, tilt); var go := b.z * want + view.x * _side + up * (0.52 if foe else 0.40)
	go = _reel(t.origin + up * minf(1.1, (at - t.origin).dot(up)), go); var far := go.length(); _arm = far if far < _arm else minf(far, _arm + dt * (3.0 + _arm * 2.5))
	var sh := _shake * _shake * 0.035; var p := _boom + go.normalized() * _arm
	_spring(dt); cam.global_transform = Transform3D((b * Basis.from_euler(Vector3(randfn(0, sh) + _jab.y, randfn(0, sh) + _jab.x, randfn(0, sh) + _jab.x * 0.6))).orthonormalized(), p)
	cam.fov = lerpf(cam.fov, clampf(float(Game.data.set.fov) * 0.88 + clampf((speed - 10.0) * 1.1, 0.0, 9.0), 50.0, 95.0), minf(1.0, dt * 10.0) if dt > 0.0 else 1.0)
	_clear(p, t.origin + up * 1.1)
## How far a ball gets that is rolled out along `go`, from the point the camera turns about. That point follows late and could be round a corner by
## now, so the ball is rolled there first, from the middle of the robot, which is never inside anything.
## Under a low ceiling it comes down instead of closer: up to a metre lower, the robot stays in the picture and stays whole.
func _reel(chest: Vector3, go: Vector3) -> Vector3:
	if not r.is_inside_tree(): return go
	var out := _boom - chest; var k := _roll_out(chest, out); if k < 1.0: _boom = chest + out * maxf(k - 0.04 / maxf(out.length(), 0.04), 0.0) # a hand's breadth off: a ball that touches doesn't roll
	var rise := go.dot(r.up); k = _roll_out(_boom, r.up * rise) if rise > 0.02 else 1.0; var less := minf(rise * (1.0 - k) + 0.04, 1.0) if k < 1.0 else 0.0
	_duck = lerpf(_duck, less, 1.0 - exp(-get_process_delta_time() * (26.0 if less > _duck else 5.0))); go -= r.up * minf(_duck, maxf(rise, 0.0)); return go * _roll_out(_boom, go)
var _duck := 0.0
## It stops at what is solid and at what only looks it. A robot that jumps up into the head of a door is in the middle of that: then only what is solid counts.
func _roll_out(from: Vector3, go: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = _ball; q.collision_mask = 1 | Arena.SEEN; q.transform = Transform3D(Basis(), from); q.motion = go; var S := r.get_world_3d().direct_space_state
	var k: float = S.cast_motion(q)[0]; if k > 0.001 or go.length() < 0.01: return k
	q.collision_mask = Arena.SEEN; if S.intersect_shape(q, 1).is_empty(): return k
	q.collision_mask = 1; return S.cast_motion(q)[0]
## Squeezed against a wall, the camera would see nothing but its own robot's back: then it looks past it.
func _clear(p: Vector3, chest: Vector3, least := 1.12) -> void: r.rig.visible = p.distance_to(chest) > (least if r.rig.visible else least * 1.18)
var _ball := SphereShape3D.new()

func stepped(rise: float) -> void: _eyeh -= rise # the eye glides up a step instead of jumping
