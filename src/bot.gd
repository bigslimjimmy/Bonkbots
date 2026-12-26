class_name Bot extends RefCounted
## Bot pilot. Sees, chases, strafes, shoots and picks things up through the same controls as the player.

var r: Robot
var skill := 1
var target: Robot
var visible_ := false
var seen_t := 0.0
var goal := Vector3.ZERO
var goal_t := 0.0
var memo := {}
var _scan := 0.0
var _err := Vector3.ZERO
var _errt := 0.0
var _strafe := 1.0
var _strafet := 0.0
var _turn := 0.0
var _turnt := 0.0
var _last := Vector3.ZERO
var _stuck := 0.0
var _burst := 0.0
var _act := 0.0
var _hunt := false
var _mark := Vector3.ZERO
var _markt := 0.0

func _init(robot: Robot, s: int) -> void: r = robot; skill = s; r.dmg_mul = [0.5, 0.75, 0.9, 1.0][s]
func reset() -> void: target = null; visible_ = false; goal_t = 0.0; memo = {}; _last = r.global_position; _stuck = 0.0

func hit_by(who: Robot) -> void:
	if who and who.alive and not visible_ and r.enemy_of(who): target = who; seen_t = 0.0; _scan = 0.0

func think(dt: float) -> void:
	r.fire = r.fire and r.cur == "mallet"; r.ads = false; r.mv = Vector2.ZERO; r.self_destruct = false; r.sprint = false
	_scan -= dt; goal_t -= dt; _strafet -= dt; _turnt -= dt; _errt -= dt; _act -= dt
	if _scan <= 0.0: _scan = randf_range(0.12, 0.22); _look_around()
	seen_t = seen_t + dt if visible_ else 0.0
	var up := r.up; var pos := r.global_position; var dir := Vector3.ZERO; var face := Vector3.ZERO
	if target and visible_:
		var to := target.chest() - r.eye(); var dist := to.length()
		if _errt <= 0.0: _errt = randf_range(0.25, 0.6); _err = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * dist * [0.055, 0.03, 0.018, 0.009][skill]
		var aim := target.chest() + _err * clampf(1.6 - seen_t * 0.8, 0.35, 1.6) + (target.velocity - r.velocity) * 0.045
		if skill >= 2 and r.weapon_id() in ["sniper", "magnum", "rifle"]: aim += target.up * 0.45
		if r.weapon_id() == "missile": aim += target.velocity * dist / 46.0 - target.up * 0.8
		aim += Energy.lead(r, target, dist)
		face = aim - r.eye()
		var off: float = r.view_dir().angle_to(face); var ready_: bool = seen_t > [0.65, 0.42, 0.26, 0.14][skill]
		if r.cur == "mallet":
			dir = r.arena.nav_dir(pos, target.global_position, up, memo)
			if dist < 9.0 and r.wind < [0.45, 0.6, 0.8, 0.95][skill]: r.fire = true
			elif dist < 3.5 and off < 0.5: r.fire = false
			if dist > 7.0 and dist < 16.0 and _act <= 0.0: _act = randf_range(2.5, 6.0); r.jump = true
		else:
			_burst = _burst - dt if _burst > -0.35 else randf_range(0.5, 1.4)
			if ready_ and off < maxf(0.05, 1.5 / dist) and (_burst > 0.0 or dist < 15.0): r.fire = Engine.get_physics_frames() % 2 == 0 if not r.weapon().auto else true
			r.ads = dist > 28.0 and ready_
			var want: float = {"shotgun": 7.0, "smg": 11.0, "sniper": 55.0, "lmg": 26.0, "machpistol": 9.0}.get(r.weapon_id(), 20.0)
			want = Energy.want(r.weapon_id(), want)
			if _strafet <= 0.0: _strafet = randf_range(0.5, 1.4); _strafe = -_strafe if randf() < 0.75 else _strafe; if randf() < 0.18 + skill * 0.08: r.jump = true
			var flat := (to - up * to.dot(up)).normalized()
			dir = up.cross(flat) * _strafe
			if dist > want * 1.35: dir += r.arena.nav_dir(pos, target.global_position, up, memo) * 1.2
			elif dist < want * 0.6: dir -= flat
			if _act <= 0.0: _extras(dist)
			if dist < [2.0, 2.6, 3.6, 4.6][skill] and off < 0.5 and (r.shield < 60.0 or target.shield <= 0.0 or dist < 2.2): r.melee()
	else:
		if goal_t <= 0.0 or pos.distance_to(goal) < 2.5: _new_goal()
		if _hunt and target and target.alive: goal = target.global_position
		dir = r.arena.nav_dir(pos, goal, up, memo); face = dir
		if r.cur != "mallet":
			var s: Dictionary = r.slots[r.cur]
			if s.mag < r.weapon().mag * 0.5 and s.res > 0: r.reload()
			elif s.res <= 0 and s.mag <= 0: r.swap()
		r.sprint = pos.distance_to(goal) > 9.0 and _turnt <= 0.0
		if r.on_floor and randf() < 0.004: r.slide = true
		if r.hull < r.hull_max * 0.7 and r.band >= 45.0 and _act <= 0.0: _act = 2.0; r.tactic = 1; r.use_tactic()
	if dir.length() > 0.1:
		dir = _steer(dir.normalized())
		var l := r.aim_basis.inverse() * dir; r.mv = Vector2(l.x, -l.z).limit_length(1.0)
	r.jump_held = r.jump_t > 0.0 and not r.on_floor and fmod(r.jump_t, 1.2) > 0.5
	if face.length() > 0.05:
		var l := (r.aim_basis.inverse() * face).normalized(); var rate: float = [3.6, 5.5, 8.0, 12.0][skill] * dt
		r.look(clampf(atan2(-l.x, -l.z) * 0.5, -rate, rate), clampf((asin(clampf(l.y, -1, 1)) - r.pitch) * 0.5, -rate, rate))
	Energy.bot(self, dt)
	_markt += dt
	if visible_ or pos.distance_to(_mark) > 9.0: _mark = pos; _markt = 0.0
	elif _markt > 4.0: # going nowhere: route around it, and give up on this goal for a while
		r.arena.avoid(memo); memo = {}; _markt = 0.0; _new_goal(); _hunt = false; goal = r.arena.random_spot().pos
	_stuck += dt
	if _stuck > 1.1:
		if pos.distance_to(_last) < 1.0 and r.mv.length() > 0.3 and not (target and visible_):
			r.jump = true; _turn = [-1.9, 1.9].pick_random(); _turnt = 0.7; memo = {}
			if randf() < 0.4: goal_t = 0.0
		_last = pos; _stuck = 0.0

func _look_around() -> void:
	var best: Robot = null; var bd := 1e9; var near: Robot = null; var nd := 1e9; var e := r.eye(); var f := r.view_dir()
	for o: Robot in r.game.robots:
		if not o.alive or not r.enemy_of(o): continue
		var d := e.distance_to(o.chest())
		if d < nd: nd = d; near = o
		if d > 150.0 or (d > 14.0 and f.dot((o.chest() - e) / d) < 0.35 and o != target): continue
		if o == target: d *= 0.7
		if d < bd and not r._ray(e, o.chest() + o.up * 0.3, 5): bd = d; best = o
	visible_ = best != null
	if best: target = best
	elif r.light_t > 0.0 or target == null or not target.alive: target = near

func _new_goal() -> void:
	goal_t = randf_range(6.0, 12.0); _hunt = randf() < (0.95 if r.cur == "mallet" else 0.8)
	var spots: Array = r.game.pickups.filter(func(p): return p.on and p.kind != "scrap")
	if not _hunt and spots.size():
		spots.sort_custom(func(a, b): return a.pos.distance_squared_to(r.global_position) < b.pos.distance_squared_to(r.global_position))
		goal = spots[randi() % mini(5, spots.size())].pos
	else: goal = r.arena.random_spot().pos

func _extras(dist: float) -> void:
	_act = randf_range(1.6, 5.0) / (1.0 + skill * 0.3)
	var roll := randf(); var sw := r.lvl("software")
	if r.shield <= 0.0 and r.hull < r.hull_max * 0.75:
		if not r.sd_used and dist < 8.0 and randf() < 0.12 + skill * 0.06: r.sd_hold = 0.8; r.self_destruct = true; return
		r.tactic = 2 if sw >= 1 and roll < 0.5 else 1; r.use_tactic(); return
	if r.mun > 0 and dist > 9.0 and dist < 34.0 and roll < 0.45: r.throw_munition(); return
	if roll < 0.75: r.tactic = 0
	elif sw >= 3 and dist < 13.0: r.tactic = 4
	elif sw >= 2: r.tactic = 3
	else: r.tactic = 0
	r.use_tactic()

func _steer(d: Vector3) -> Vector3:
	var up := r.up; var p := r.global_position
	if _turnt > 0.0: return d.rotated(up, _turn)
	var low := r._ray(p + up * 0.55, p + up * 0.55 + d * 2.6)
	if low and low.normal.dot(up) < 0.55:
		if not r._ray(p + up * 2.3, p + up * 2.3 + d * 3.0): r.jump = true; return d
		var l := r._ray(p + up * 0.7, p + up * 0.7 + d.rotated(up, 1.0) * 5.0); var q := r._ray(p + up * 0.7, p + up * 0.7 + d.rotated(up, -1.0) * 5.0)
		var ld: float = p.distance_to(l.position) if l else 9.0; var rd: float = p.distance_to(q.position) if q else 9.0
		_turn = 1.25 if ld > rd else -1.25; _turnt = 0.45
		return d.rotated(up, _turn)
	return d
