class_name Pilot extends Node3D
## The player's link to a robot: camera, look input, held weapon and screen feel.

var r: Robot
var cam := Camera3D.new()
var hand := Node3D.new()
var gun := MeshInstance3D.new()
var walljump_t := 0.0
var marker := {t = 0.0, zone = "", dead = false}
var hurts: Array = []       # {dir, t}
var glitch := 0.0
var orbit := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _shake := 0.0
var _dip := 0.0
var _bob := 0.0
var _sway := Vector2.ZERO
var _punch := 0.0
var _ads := 0.0
var _slow := 1.0
var _slow_want := 1.0
var _turn := Vector2.ZERO
var _edge := 0.0
var _slowt := 0.0
var _eyeh := Robot.EYE
var _arms: Array = []
var _emf_t := 0.0
var _zoom := false          # optic toggled on
var _run := false           # sprint toggled on
var _help: Robot            # enemy the aim help is working on
var _help_k := 0.0
var _snap := 0.0
var _slideb := 0.0
var _runp := 0.0
var _roll := 0.0            # head over shoulder while falling
var on_target := false      # crosshair is over an enemy

func _init(robot: Robot) -> void: r = robot

func _ready() -> void:
	top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 10
	add_child(cam); cam.near = 0.05; cam.far = 1600.0; cam.current = true; cam.fov = Game.data.set.fov
	cam.add_child(hand); hand.scale = Vector3.ONE * 0.85; hand.add_child(gun); gun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var m := MeshInstance3D.new(); m.mesh = Models.part("sleeve", ["l", "r"][i]); Models.dress(m, r.look_def.a, r.look_def.b, r.look_def.glow, true); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.add_child(m); _arms.append(m)

func on_spawn() -> void:
	_zoom = false; _run = false; _help = null
	cam.current = true; hand.visible = true; hurts.clear(); _turn = Vector2.ZERO; glitch = 0.6; _eyeh = Robot.EYE; _kick = 0.0; _kick_v = 0.0; _shake = 0.0; show_gun(); _place(0.0)

func show_gun() -> void:
	var id := r.weapon_id(); gun.mesh = Models.gun(id); Models.skin(gun, r.skin, true); _window(id); _dip = 1.0
	Energy.fit(gun, id, r.skin, true, r)
	var long_: bool = id in ["rifle", "shotgun", "sniper", "lmg", "minigun", "missile", "smg"] or Energy.is_one(id)
	_arms[0].visible = long_ or id == "mallet"
	var H: Dictionary = Models.GUNS[id]
	_grip(_arms[1], H.grip + Vector3(0.01, 0, 0.02) if id != "mallet" else Vector3(0, -0.02, 0.1), Vector3(0.28, -0.32, 0.6))
	_grip(_arms[0], H.fore + Vector3(-0.012, -0.012, 0.0), Vector3(-0.42, -0.38, 0.42))

## The lit glass in a reflex sight.
var glass: MeshInstance3D
func _window(id: String) -> void:
	if glass == null: glass = MeshInstance3D.new(); glass.mesh = QuadMesh.new(); glass.material_override = Parts.material("reticle"); glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; glass.sorting_offset = 10.0; gun.add_child(glass)
	var g: Array = Models.GUNS[id].get("glass", []); glass.visible = g.size() > 0; if g.is_empty(): return
	glass.position = Vector3(0, g[0], g[1]); (glass.mesh as QuadMesh).size = Vector2(g[2], g[3]) * 2.0; (glass.material_override as ShaderMaterial).set_shader_parameter("square", 0.0 if id == "rifle" else 1.0)
func through_glass() -> bool: return glass != null and glass.visible and _ads > 0.6

## Places a forearm so its hand is at `hand_at` and its elbow lies toward `elbow`.
func _grip(m: MeshInstance3D, hand_at: Vector3, elbow: Vector3) -> void:
	var y := elbow.normalized(); var x := y.cross(Vector3.FORWARD).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)), hand_at + y * 0.36)

func muzzle() -> Vector3:
	return gun.global_transform * Vector3(0, Models.GUNS[r.weapon_id()].bore, Models.GUNS[r.weapon_id()].muz)

func kick(a: float) -> void: _kick_v += a * 0.55; _punch = maxf(_punch, 0.35 + a * 0.12); r.look(randf_range(-0.0028, 0.0028) * a, 0.0052 * a)
func punch() -> void: _punch = 2.2
func tumble() -> void: _zoom = false; _run = false; shake(0.9); glitch = 0.9; _roll = 0.34 if r.lost == 0 else -0.34; show_gun(); Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.8, 0.9, 0.3)
func thumped() -> void: _dip = 0.9; shake(0.75); Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.3, 1.0, 0.18)
func shake(a: float) -> void: _shake = minf(1.6, _shake + a)
func landed(v: float) -> void: _dip = maxf(_dip, clampf(v * 0.028, 0.06, 0.55)); shake(clampf((v - 9.0) * 0.035, 0.0, 0.5)); if v > 9.0: Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.2, clampf(v * 0.03, 0.0, 0.8), 0.12)
func hurt(amt: float, dir: Vector3) -> void:
	hurts.append({dir = dir, t = 1.2}); glitch = minf(0.9, glitch + amt * 0.012); shake(amt * 0.012); Sfx.play("hurt", null, -6.0)
	if not Game.data.has("no_rumble"): Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.4, minf(1.0, amt * 0.03), 0.15)
func confirm(zone: String, dead: bool, _amt: float) -> void:
	marker = {t = 0.35 if dead else 0.16, zone = zone, dead = dead}
	Sfx.play("kill" if dead else ("hithead" if zone == "head" else "hit"), null, -4.0)
func on_death() -> void: hand.visible = false; glitch = 1.0; orbit = 0.0; Input.start_joy_vibration(maxi(0, Game.pad_dev), 0.9, 0.9, 0.35)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and r.alive and r.brain == null:
		var s: float = 0.0017 * Game.data.set.mouse / lerpf(1.0, r.weapon().zoom, _ads)
		r.look(-e.screen_relative.x * s, -e.screen_relative.y * s * (-1.0 if Game.data.set.invert else 1.0))

func _process(dt: float) -> void:
	marker.t -= dt; walljump_t = maxf(0.0, walljump_t - dt); glitch = move_toward(glitch, 0.55 if r.stun_t > 0.0 and r.alive else 0.0, dt * 2.2)
	for h: Dictionary in hurts.duplicate(): h.t -= dt; if h.t <= 0.0: hurts.erase(h)
	_emf_t -= dt
	if _emf_t <= 0.0:
		_emf_t = 0.1
		for o: Robot in r.game.robots: if o != r: o.rig.emf(r.alive and r.light_t > 0.0 and o.alive and r.enemy_of(o))
	if r.alive and r.brain == null: r.align(dt); _drive(dt)
	_place(dt)

func _drive(dt: float) -> void:
	if Game.menu_open: r.mv = Vector2.ZERO; r.fire = false; r.ads = false; r.sprint = false; r.jump_held = false; r.self_destruct = false; _run = false; _turn = Vector2.ZERO; return # the pause menu is up in a match with friends
	var ls := Game.stick(false); var keys := Input.get_vector("left", "right", "back", "fwd")
	r.mv = Vector2(ls.x, -ls.y) if ls.length() > keys.length() else keys
	if Input.is_action_just_pressed("jump"): r.jump = true
	r.jump_held = Input.is_action_pressed("jump"); r.fire = Input.is_action_pressed("fire")
	if Input.is_action_just_pressed("sprint"):
		if _run and r.velocity.length() > 5.0: _slideb = 0.35 # press again at a run to slide
		else: _run = true; _zoom = false
	if r.mv.y < 0.45 or r.fire or r.stun_t > 0.0: _run = false
	r.sprint = _run
	if Input.is_action_just_pressed("zoom"): _zoom = not _zoom; if _zoom: _run = false; _snap = 0.14
	if Input.is_action_just_pressed("ads"): _snap = 0.14; _run = false
	if r.reload_t > 0.0 or r.swing_t > 0.0 or r.cur == "mallet" or r.stun_t > 0.0: _zoom = false
	var was := r.ads; r.ads = (_zoom or Input.is_action_pressed("ads")) and r.reload_t <= 0.0 and r.swing_t <= 0.0 and r.cur != "mallet"
	if r.ads != was: Sfx.play("ui", null, -12.0, 1.6 if r.ads else 1.2)
	r.self_destruct = Input.is_action_pressed("selfdestruct")
	if Input.is_action_just_pressed("slide"): _slideb = 0.35
	_slideb -= dt; if _slideb > 0.0: r.slide = true; if r.sliding > 0.0: _slideb = 0.0
	if Input.is_action_just_pressed("next_tactic"): r.next_tactic(1)
	if Input.is_action_just_pressed("prev_tactic"): r.next_tactic(-1)
	if r.game.state != "live": return
	if Input.is_action_just_pressed("reload"): r.reload()
	if Input.is_action_just_pressed("swap"): _zoom = false; r.swap()
	if Input.is_action_just_pressed("interact") and r.near: _zoom = false; r.game.grab(r, r.near)
	if Input.is_action_just_pressed("throw"): _zoom = false; r.throw_munition()
	if Input.is_action_just_pressed("tactic"): r.use_tactic()
	if Input.is_action_just_pressed("melee"): _zoom = false; _run = false; r.melee()
	_stick_look(dt)

## Right stick aim: fine control near the middle, quick sweeps at the edge. Sideways is faster than up and
## down, and a mostly sideways push stays level instead of wandering.
func _stick_look(dt: float) -> void:
	var v := Game.stick(true); var m := v.length()
	if absf(v.x) > absf(v.y): v.y *= smoothstep(0.0, 0.30, absf(v.y) / maxf(absf(v.x), 0.001))
	_edge = move_toward(_edge, 1.0 if m > 0.94 else 0.0, dt * (3.4 if m > 0.94 else 8.0))
	var want := Vector2.ZERO
	if m > 0.0: want = v / m * (0.30 * m + 0.70 * pow(m, 2.6)) * (2.75 + 1.35 * _edge * (1.0 - _ads))
	_slowt -= dt
	if _slowt <= 0.0: _slowt = 0.06; _find_help()
	var help := _aim_help(dt, m)
	want *= float(Game.data.set.pad) * help * lerpf(1.0, float(Game.data.set.zoom) / r.weapon().zoom, _ads)
	var rate: float = [1000.0, 34.0, 16.0][int(Game.data.set.smooth)]
	_turn = _turn.lerp(want, 1.0 - exp(-dt * rate * (1.6 if want.length() < _turn.length() else 1.0)))
	if _turn.length() > 0.0005: r.look(-_turn.x * dt, -_turn.y * dt * 0.62 * (-1.0 if Game.data.set.invert else 1.0))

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
		var rel := _help.velocity - r.velocity; var b := r.aim_basis
		r.look(-rel.dot(b.x) / d * dt * 0.45 * _help_k, rel.dot(b.y) / d * dt * 0.22 * _help_k)
	return 1.0 - 0.48 * _help_k

func _place(dt: float) -> void:
	var t := r.get_global_transform_interpolated() if r.is_inside_tree() else Transform3D()
	_shake = move_toward(_shake, 0.0, dt * 2.6)
	if not r.alive: # wreck view, turning toward whoever did it
		orbit += dt
		var c := r.global_position + r.up * 1.6; var back := r.aim_basis.z
		if r.nemesis and r.nemesis.alive: back = (c - r.nemesis.chest()); back -= r.up * back.dot(r.up); back = back.normalized() if back.length() > 0.1 else r.aim_basis.z
		var at := c + back.rotated(r.up, sin(orbit * 0.4) * 0.4) * (4.5 + orbit) + r.up * 2.0
		var h := r._ray(c, at); if h: at = h.position + h.normal * 0.3
		if at.distance_to(c) > 0.1: cam.global_transform = Transform3D(Basis.looking_at(c - at, r.up), at)
		cam.fov = 70.0; return
	_eyeh = lerpf(_eyeh, Robot.EYE - (0.75 if r.sliding > 0.0 else 0.0), minf(1.0, dt * 14.0))
	_kick_v = move_toward(lerpf(_kick_v, 0.0, minf(1.0, dt * 14.0)), 0.0, dt); _kick = lerpf(_kick, _kick_v, minf(1.0, dt * 30.0))
	_dip = lerpf(_dip, 0.0, minf(1.0, dt * 9.0)); _punch = lerpf(_punch, 0.0, minf(1.0, dt * 12.0))
	var zoomed := r.ads and r.cur != "mallet"
	_ads = move_toward(_ads, 1.0 if zoomed else 0.0, dt * 9.0); _runp = move_toward(_runp, 1.0 if r.sprinting and r.on_floor else 0.0, dt * 6.0)
	var speed := r.velocity.length(); var sh := _shake * _shake * 0.05
	if r.on_floor: _bob += dt * speed * 1.37
	var roll := r.wall_side * 0.16 - r.mv.x * 0.012 * (1.0 - _ads)
	var b := r.aim_basis * Basis.from_euler(Vector3(r.pitch + _kick * 0.012, 0, 0)) * Basis.from_euler(Vector3(randfn(0, sh), randfn(0, sh), roll + randfn(0, sh)))
	cam.global_transform = Transform3D(b.orthonormalized(), t.origin + r.up * (_eyeh - _dip * 0.34 - absf(sin(_bob)) * 0.035 * clampf(speed / 7.0, 0.0, 1.2) * (1.0 - _ads * 0.7)))
	var base: float = Game.data.set.fov + clampf((speed - 8.5) * 1.1, 0.0, 11.0) * (1.0 - _ads)
	cam.fov = lerpf(cam.fov, base / lerpf(1.0, r.weapon().zoom, _ads), minf(1.0, dt * 16.0) if dt > 0.0 else 1.0)
	var mvx := Vector2(r.mv.x, r.velocity.dot(r.up) * 0.05); _sway = _sway.lerp(mvx, minf(1.0, dt * 8.0))
	var bob := Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.012, 0) * clampf(speed / 7.0, 0, 1) * (1.0 - _ads * 0.85)
	var rel := clampf(r.reload_t * 3.0, 0.0, 1.0) * clampf((r.weapon().reload - r.reload_t) * 5.0, 0.0, 1.0)
	var pos := Vector3(0.19, -0.205, -0.40).lerp(Vector3(0, -0.85 * float(Models.GUNS[r.weapon_id()].sight), _eye(r.weapon_id())) if not r.weapon_id() in ["missile", "minigun"] else Vector3(0.17, -0.27, -0.56), _ads) # the heavies are too big to look along + bob - Vector3(_sway.x * 0.018, clampf(_sway.y, -1, 1) * 0.03, 0) * (1.0 - _ads)
	var rot := Vector3(-_dip * 0.5 - rel * 0.55 + _punch * 0.05, 0.04 * (1.0 - _ads), rel * 0.5 - _sway.x * 0.05)
	pos += Vector3(-0.05, -0.05, 0.05) * _runp + Vector3(sin(_bob) * 0.03, 0, 0) * _runp; rot += Vector3(-0.32, 0.55, 0.18) * _runp
	if r.throw_t > 0.0: var q := sin(clampf(r.throw_t / 0.3, 0.0, 1.0) * PI); pos += Vector3(0.05, -0.16, 0.05) * q; rot.x -= 0.5 * q
	hand.visible = not (r.weapon_id() == "sniper" and _ads > 0.75)
	if r.cur == "mallet":
		var sw := clampf(r.swing_t / 0.3, 0.0, 1.0); var hitp := sin(sw * PI)
		pos = Vector3(0.36, -0.36 + r.wind * 0.06, -0.5 - hitp * 0.25) + bob
		rot = Vector3(0.62 + r.wind * 0.7 - hitp * 1.3, -0.05 + hitp * 0.35, -0.35 - r.wind * 0.3 + hitp * 0.3)
		if r.wind >= 1.0: pos += Vector3(randfn(0, 0.003), randfn(0, 0.003), 0)
	hand.position = pos + Vector3(0, -_dip * 0.28 - rel * 0.1, _punch * 0.045 if r.cur == "mallet" or _punch < 1.0 else -_punch * 0.1); hand.rotation = rot; hand.scale = Vector3.ONE * (0.62 if r.cur == "mallet" else 0.85)

## How far the sight is held from the eye.
func _eye(id: String) -> float: return {"rifle": -0.27, "lmg": -0.30, "smg": -0.32, "shotgun": -0.33, "sniper": -0.30, "coil": -0.31, "pulse": -0.33, "thermal": -0.33, "chrono": -0.33, "gravity": -0.36}.get(id, -0.46)

func stepped(rise: float) -> void: _eyeh -= rise # the eye glides up a step instead of jumping
