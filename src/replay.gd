class_name Replay extends Link
## The bonk of the round, once more, for everybody who was getting a drink. While a round is on, the last seconds are kept the way another Deck would be told
## about them (src/link.gd): where everybody is, thirty times a second, and what there was to see and hear. The best bonk so far keeps its piece of that. When
## the round is over the robots become puppets and walk through it again, in front of a camera that knows where it is going to happen.
const BEFORE := 2.6; const AFTER := 1.25       # seconds kept round a bonk
const LINGER := 1.5                            # after the horn, before the replay
const SLOW := 0.2                              # how slow it gets when it lands
const BOARD := 7.0                             # how long the scores stay up
const SEEN := ["shot", "launch", "knock", "burst", "dash", "snd", "ring", "wall", "zap", "leg", "arm", "die"]
var on := false                                # the robots are puppets
var airing := false                            # and somebody is watching them
var pace := 1.0                                # how fast time goes by right now
var best := {}
var _time := 0.0; var _n := 0; var _kept: Array = []; var _events: Array = []; var _open: Array = []; var _row := {}; var _over := 0.0; var _base := 1.0; var _was := {}
var _states: Array = []; var _fi := 0; var _ni := 0; var _at := 0.0; var _real := 0.0; var _long := 1.0; var _body: Wreck.Body
var _cam := Camera3D.new(); var _card := Broadcast.Card.new(); var _shots: Array = []; var _which := -1; var _look := Vector3.ZERO; var _fov := 50.0; var _ahead := Vector3.FORWARD

func _ready() -> void:
	process_physics_priority = 50; process_priority = 20; _cam.near = 0.05; _cam.far = 9000.0; _cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_cam)
	var l := CanvasLayer.new(); l.layer = 3; add_child(l); l.add_child(_card); _card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.visible = false
func _exit_tree() -> void: _speed(1.0)

## A new round.
func reset() -> void:
	_speed(1.0); process_physics_priority = 50; airing = false; _card.visible = false
	if on: for r: Robot in g.robots: r.mine = _was.get(r.idx, r.mine); r.snaps.clear(); if r.pilot: r.pilot.process_mode = Node.PROCESS_MODE_INHERIT
	on = false; best = {}; _time = 0.0; _n = 0; _kept.clear(); _events.clear(); _open.clear(); _row.clear(); _states.clear(); _shots.clear(); _ghosts.clear(); _over = 0.0; _body = null
## Somebody left, and this robot is run from here now.
func keeps(r: Robot) -> void: if on: _was[r.idx] = true; r.set_deferred("mine", false)

## There is something to show, now or in a moment: the scores can wait.
func soon() -> bool: return g.state == "over" and (airing or (not on and (not best.is_empty() or _open.size() > 0)))
## How much longer a round takes to end because of it.
func lasts() -> float:
	if best.is_empty() and _open.is_empty(): return 0.0
	var t := -BEFORE; var s := 0.0; while t < AFTER: t += _pace(t) / 60.0; s += 1.0 / 60.0
	return s + LINGER
static func _pace(t: float) -> float: return lerpf(lerpf(1.0, SLOW, smoothstep(-0.20, -0.05, t)), 1.0, smoothstep(0.26, 0.44, t))
func _speed(k: float) -> void: if pace != k: pace = k; Engine.time_scale = _base * k

# ---------------------------------------------------------------- keeping it

func note(kind: String, a: Array) -> void: if (g.state == "live" or (g.state == "over" and not on)) and kind in SEEN: _events.append([_time, kind, a])

## Somebody went down. Is it worth showing? The same sum on every Deck, so that everybody sees the same one.
func mark(v: Robot, who: Robot, with: String, zone: String, verb: String) -> void:
	if on or g.state != "live" or who == null or who == v: return
	_row[who.idx] = [_time, v.verdict[1]]
	_open.append({t = _time, age = g.arena.lull.age if g.arena.lull else 0.0, v = v.idx, who = who.idx, worth = v.verdict[0], far = who.global_position.distance_to(v.global_position), verb = verb, row = v.verdict[1], a = who.callsign, b = v.callsign})

## What a bonk is worth, and the how manieth in a row it is. Only the Deck the loser runs on works this out, and tells the others with the news:
## who was in the air and how far apart they were looks a little different from everywhere else.
func judge(v: Robot, who: Robot, with: String, zone: String) -> Array:
	if on or g.state != "live" or who == null or who == v: return [0.0, 1]
	var hand := Defs.MELEE.has(with) or with == "riposte"; var d := who.global_position.distance_to(v.global_position); var w := 1.0; var l: Array = _row.get(who.idx, [-99.0, 0]); var n: int = l[1] + 1 if _time - l[0] < 4.5 else 1
	if hand: w += 5.0
	if with == "riposte": w += 3.0
	if with == "the void": w += 5.0 # over the edge
	if zone == "head": w += 2.5
	if zone == "core": w += 1.0
	if with in ["explosive", "missile", "core blast", "self-destruct"]: w += 2.0
	if not v.on_floor: w += 1.5
	if not who.on_floor: w += 1.5
	if not hand and d > 30.0: w += minf((d - 30.0) / 15.0, 3.0)
	return [w + 3.0 * (n - 1), n]

func _physics_process(dt: float) -> void:
	if g.arena == null: return
	if on: _play(dt); return
	if g.state == "live" or (g.state == "over" and _open.size()):
		_time += dt; _n += 1
		if _n % 2 == 0: _kept.append([_time, write(g.robots.filter(func(r: Robot) -> bool: return r.alive), 0)]); while _kept.size() > 150: _kept.pop_front()
		while _events.size() and _events[0][0] < _time - 5.0: _events.pop_front()
		if _open.size() and _time >= _open[0].t + AFTER: _cut(_open.pop_front())
	if g.state == "over": _over += dt; if _over >= LINGER and _open.is_empty() and not best.is_empty(): _begin()

func _cut(b: Dictionary) -> void:
	if not best.is_empty() and b.worth < best.worth: return # as good and later is better
	var mine := func(e: Array) -> bool: return e[0] >= b.t - BEFORE and e[0] <= b.t + AFTER
	b.kept = _kept.filter(mine); b.notes = _events.filter(mine); if b.kept.size() > 20: best = b

# ---------------------------------------------------------------- showing it

func _begin() -> void:
	on = true; airing = DisplayServer.get_name() != "headless"; _base = Engine.time_scale; process_physics_priority = -10; _fi = 0; _ni = 0; _real = 0.0; _which = -1; _body = null; _at = best.kept[0][0]; _long = lasts() - LINGER
	for n in get_tree().get_nodes_in_group("temp"): n.queue_free()
	for b in g.fx.wrecks.bodies: g.fx.wrecks._drop(b)
	g.fx.wrecks.bodies.clear(); for p: Dictionary in g.pickups: if p.kind in ["scrap", "gun"]: p.node.visible = false
	_states = best.kept.map(_unpack)
	for r: Robot in g.robots: _was[r.idx] = r.mine; r.mine = false; r.snaps.clear(); _hide(r)
	var p := g.player.pilot; p.process_mode = Node.PROCESS_MODE_DISABLED; p.held.visible = false; p._ads = 0.0; _plan(); _play(0.0)
	if airing: _cam.current = true; p.glitch = 1.0; _card.visible = true; Sfx.play("aim_in", null, -2.0, 0.55)

func _unpack(e: Array) -> Dictionary: # whose number -> how it was
	var s := {}; var b: PackedByteArray = e[1]
	for i in b[5]: var o := 6 + i * SIZE; var q := read(b, o, e[0] * 1000.0, -7); q.q = (q.q as Quaternion).normalized(); s[b[o]] = q
	return s
func _hide(r: Robot) -> void: r.alive = false; r.rig.visible = false; r._col.disabled = true
func moment(_from: int) -> float: return _at * 1000.0

func _play(dt: float) -> void:
	_at += dt; var N: Array = best.notes; if g.arena.lull: g.arena.lull.age = best.age + _at - best.t
	while _fi < _states.size() and best.kept[_fi][0] <= _at + 0.12:
		var s: Dictionary = _states[_fi]; _fi += 1
		for i: int in s:
			var r := bot(i); if r == null: continue
			if not r.alive:
				r.spawn({pos = s[i].p, up = (s[i].q as Quaternion) * Vector3.UP, yaw = 0.0}); r.protect_t = 0.0; r.rig.visible = true; if r.pilot: r.pilot._go_out(true); if airing: _cam.current = true
			r.snaps.append(s[i])
	while _ni < N.size() and N[_ni][0] <= _at:
		var e: Array = N[_ni]; _ni += 1; var r := bot(e[2][0]) if e[2][0] is int else null
		if e[1] == "die": _fall(r, e[2])
		elif e[1] == "ring": show("ring", [e[2][0], float(e[2][1]) * 0.5, e[2][2], float(e[2][3]) * 0.7], r) # slowed down they would stand in front of everything
		else: show(e[1], e[2], r)
	for r: Robot in g.robots: if r.alive and _fi < _states.size() and (r.snaps.is_empty() or r.snaps[-1].t < (_at - 0.25) * 1000.0): _hide(r)

## It goes down again. Only what there is to see: nobody gets a point for it twice.
func _fall(r: Robot, a: Array) -> void:
	if r == null or not r.alive: return
	var zone: String = a[3]; var quiet: bool = a[2] == "self-destruct"; r.global_position = a[6]; r.velocity = a[5]; var at := r.chest(); r.rig.visible = true; r.rig.emf(false); r.rig.crawl = r.flat(); r.rig.force_update_transform()
	g.fx.wreck(r.rig, r.velocity, r._how(zone, a[2], quiet), a[4]); if r.idx == best.v: _body = g.fx.wrecks.bodies.back() if g.fx.wrecks.bodies.size() else null
	_hide(r); if zone != "head": Sfx.play("clang", at, -9.0, 0.7)
	if quiet: g.fx.blast(at, 12.0, Color("ff5a14")); Sfx.bang("boom", at, 5.0, 0.86)
	elif zone == "core": Sfx.play("shield_down", at, -9.0, 1.9); g.fx.later(Wreck.FUSE, func() -> void: g.fx.blast(at, 5.5, Color("ffb020")); Sfx.bang("core", at, 3.0))

# ---------------------------------------------------------------- the camera

func _where(i: int, t: float) -> Dictionary: # where somebody was, as near to that moment as there is
	var near := 1e9; var out := {}
	for n in _states.size(): var off := absf(float(best.kept[n][0]) - t); if off < near and _states[n].has(i): near = off; out = _states[n][i]
	return out if near < 0.5 else {}
static func _mid(s: Dictionary) -> Vector3: return s.p + (s.q as Quaternion) * Vector3(0, 1.15, 0)
func _free(a: Vector3, b: Vector3) -> bool: return g.arena.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

func _plan() -> void:
	_shots.clear(); var T: float = best.t; var V := _where(best.v, T); var K := _where(best.who, T); if V.is_empty(): V = _where(best.v, T - 0.1)
	if V.is_empty(): return
	var near: bool = not K.is_empty() and (K.p as Vector3).distance_to(V.p) < 7.0; var S := _stand(V, K, near, T); var from := T - 0.95
	if near: # from the moment on that both of them are there
		from = T - BEFORE - 1.0
		for e: Array in best.kept:
			if e[0] > T - 0.7: break
			for n: int in [best.v, best.who]: var q := _where(n, e[0]); if q.is_empty() or (q.p as Vector3).distance_to(S.c) > 8.0: from = e[0] + 0.05
	if not K.is_empty() and from > T - BEFORE + 0.3: _shots.append({from = -99.0, how = "behind", who = best.who})
	else: from = -99.0
	_shots.append({from = from, how = "beside", who = best.v, near = near}.merged(S))

## Where the camera for the bonk itself goes: off to the side, low, in the light, and with nothing in the way of either of them.
func _stand(V: Dictionary, K: Dictionary, near: bool, T: float) -> Dictionary:
	var up: Vector3 = (V.q as Quaternion) * Vector3.UP; var c := _mid(V); if near: c = c.lerp(_mid(K), 0.5)
	var line := (Vector3(V.p) - Vector3(K.p)).slide(up).normalized() if not K.is_empty() else (V.q as Quaternion) * Vector3.RIGHT; if line.length_squared() < 0.5: line = (V.q as Quaternion) * Vector3.RIGHT
	var sun: Vector3 = g.arena.sun.global_basis.z.slide(up) if g.arena.sun else Vector3.ZERO; var V0 := _where(best.v, T - 0.8); var K0 := _where(best.who, T - 0.8); var top := -1e9; var out := {c = c, up = up, dir = line.cross(up).normalized(), far = 2.4, high = 0.6}
	for i in 24:
		var d := line.rotated(up, i * TAU / 24.0)
		for h: Array in [[0.0, 0.35], [0.7, 0.2], [1.7, 0.0]]:
			for far: float in ([3.9, 5.2] if near else [3.4, 4.6]):
				var p: Vector3 = c + d * far + up * h[0]; if not _free(_mid(V), p) or (near and not _free(_mid(K), p)): continue
				var s: float = h[1] - (0.45 if h[0] == 0.0 and g.arena.cfg.has("meadow") else 0.0) - absf(d.dot(line)) * 1.1 + 0.5 * d.dot(sun) + (0.1 if far > 4.0 else 0.0)
				if not V0.is_empty() and _free(_mid(V0), p): s += 0.5
				if near and not K0.is_empty() and _free(_mid(K0), p): s += 0.4
				if not _free(p, p - up * 0.35) or not _free(p, p + d * 0.5): s -= 0.6
				if s > top: top = s; out = {c = c, up = up, dir = d, far = far, high = h[0]}
	return out

func _process(dt: float) -> void:
	if not on:
		_card.visible = soon() and DisplayServer.get_name() != "headless"; if _card.visible: _card.show_for("over", _over, LINGER, g)
		return
	var real := dt / maxf(pace, 0.01); _real += real; var p := g.player.pilot; var k: float = _at - best.t
	if airing:
		_speed(_pace(k)); p.glitch = maxf(0.0, p.glitch - real * 2.6); _card.show_for("replay", _real, _long, g, best)
		if _at >= best.t + AFTER or (_real > 0.5 and not Game.menu_open and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("fire"))): _done()
	_film(real, k)
func _done() -> void:
	airing = false; _card.visible = false; _speed(1.0); g.player.pilot.glitch = 0.0
	if g.link == null: g.clock = minf(g.clock, BOARD)

func _film(dt: float, k: float) -> void:
	if _shots.is_empty(): return
	var n := 0; for i in _shots.size(): if _at >= _shots[i].from: n = i
	if _shots[n].how == "behind" and not bot(_shots[n].who).alive: n = _shots.size() - 1
	var s: Dictionary = _shots[n]; var cut := n != _which; _which = n; var r := bot(s.who); var fast := 1.0 if cut else 1.0 - exp(-dt * 10.0)
	if s.how == "behind": # over the shoulder of whoever is about to do it
		var X := r.get_global_transform_interpolated(); var f := -(r.aim_basis * Basis(Vector3.RIGHT, r.pitch)).z; _ahead = f if cut else _ahead.slerp(f, fast * 0.7).normalized(); var e := X.origin + X.basis.y * 1.72; var side := _ahead.cross(X.basis.y).normalized()
		var at := e - _ahead * 2.5 - side * 0.72 + X.basis.y * 0.16; var h := r._ray(e, at); if h: at = (h.position as Vector3).lerp(e, 0.12)
		_cam.global_transform = Transform3D(Basis.looking_at(_ahead, X.basis.y), at); _cam.fov = 58.0; return
	var V := bot(best.v); var K := bot(best.who); var to: Vector3 = s.c; var a := _chest(V); var b := _chest(K) if s.near and K.alive else a
	if _body != null and is_instance_valid(_body.torso): a = _body.torso.global_position + (s.up as Vector3) * 0.4; b = a.lerp(b, 0.25) if s.near and K.alive else a
	to = a.lerp(b, 0.5) if V.alive or _body != null else s.c; _look = to if cut else _look.lerp(to, fast)
	var u := clampf((k + 1.4) / 2.6, 0.0, 1.0); var d: Vector3 = (s.dir as Vector3).rotated(s.up, lerpf(-0.13, 0.13, u)); var from: Vector3 = s.c; var at := from + d * float(s.far) * lerpf(1.14, 0.94, u) + (s.up as Vector3) * (float(s.high) + 0.12 * u); var hit := V._ray(from + (s.up as Vector3) * 0.2, at); if hit: at = (hit.position as Vector3).lerp(from, 0.06)
	var wide := 44.0; if s.near and V.alive and K.alive: wide = clampf(rad_to_deg((_chest(V) - at).angle_to(_chest(K) - at)) * 0.8 + 32.0, 42.0, 76.0)
	wide -= 7.0 * smoothstep(-0.25, 0.1, k); _fov = wide if cut else lerpf(_fov, wide, fast * 0.6); _cam.fov = _fov
	var jolt := exp(-maxf(k, 0.0) * 5.0) * (0.05 if k >= 0.0 else 0.0); _cam.global_transform = Transform3D(Basis.looking_at(_look - at + Vector3(sin(_real * 71.0), cos(_real * 83.0), sin(_real * 59.0)) * jolt, s.up), at)
func _chest(r: Robot) -> Vector3: return r.get_global_transform_interpolated() * Vector3(0, 1.15, 0)
