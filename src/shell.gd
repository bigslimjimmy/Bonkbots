class_name Shell extends Node3D
## Missiles and thrown munitions.

var game: Match
var who: Robot
var kind := "explosive"
var vel := Vector3.ZERO
var life := 5.0             # for a grenade: the longest it flies without touching anything
var _trail := 0.0
var ghost := false          # someone else's: flies here, but only their Deck decides where it goes off
var id := 0

func _ready() -> void:
	var make: String = who.build.kind if is_instance_valid(who) else "anthro"; var gren := Models.grenade(make, kind) if not kind in ["missile", "rocket"] else null
	if gren: # half as big again as in the hand, so that it is seen coming
		var g := MeshInstance3D.new(); g.mesh = gren; g.scale = Vector3.ONE * 1.5; Models.dress(g, Color("4d5638") if make == "anthro" else Color("6d4a86"), Color("2b2e2c") if make == "anthro" else Color("d8ccb2"), Color("ff7a1a") if kind == "explosive" else Color("6fe0ff")); add_child(g); return
	var b := Parts.Builder.new()
	if kind in ["missile", "rocket"]:
		life = 7.0
		b.tube(Vector3.ZERO, 0.08, 0.5, Parts.solid("d8dee6")); b.tube(Vector3(0, 0, -0.3), 0.02, 0.14, Parts.solid("e2382c"), Parts.METAL, 0.08); b.tube(Vector3(0, 0, 0.28), 0.07, 0.06, Parts.glow("ff7a1a"), Parts.GLOW)
	else:
		var c := "ff7a1a" if kind == "explosive" else "b46bff"
		b.loft([[-0.11, 0.05, 0.05], [-0.05, 0.1, 0.1], [0.05, 0.1, 0.1], [0.11, 0.05, 0.05]], Parts.solid("2a2f36"), Parts.METAL); b.loft([[-0.025, 0.105, 0.105], [0.025, 0.105, 0.105]], Parts.glow(c), Parts.GLOW)
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = Parts.material("body"); add_child(m)

func _physics_process(dt: float) -> void:
	life -= dt; _trail -= dt
	if ghost and life < -2.0: queue_free(); return
	if ghost and _done: return
	if not global_position.is_finite() or not vel.is_finite() or game.arena.outside(global_position, 60.0): life = -9.0; queue_free(); return
	if not kind in ["missile", "rocket"]:
		_toss(dt); if life <= 0.0 and not ghost: burst()
		return
	if _trail <= 0.0: _trail = 0.03; game.fx.cloud.puff(global_position, vel * -0.04, 0.16, randf_range(0.7, 1.2), randf_range(0.9, 1.6), Color(0.62, 0.60, 0.58, 0.5), Cloud.EMBER, Vector3.ZERO, 2.0)
	var best: Robot = null; var ba := 0.32 # gentle homing
	for r: Robot in game.robots:
		if kind == "rocket": break # that one goes where it was sent
		if r.alive and is_instance_valid(who) and who.enemy_of(r):
			var a := vel.angle_to(r.chest() - global_position)
			if a < ba: ba = a; best = r
	if best: vel = vel.slerp((best.chest() - global_position).normalized() * vel.length(), minf(1.0, dt * 1.6))
	var h := _ray(global_position, global_position + vel * dt, 7)
	if h:
		if ghost: _done = true; visible = false; return
		global_position = h.position
		if kind == "rocket" and h.collider is Robot and is_instance_valid(who) and who.enemy_of(h.collider): (h.collider as Robot).hurt(float(Defs.ROCKET.direct) * who.dmg_mul, who, "missile", "limb", vel.normalized())
		burst(); return
	global_position += vel * dt; Sfx.hum(5000 + get_instance_id() % 1000, "thermal", global_position, -5.0, 1.35)
	if vel.length() > 0.5: look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT)
	if life <= 0.0 and not ghost: burst()

func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	if is_instance_valid(who): q.exclude = [who.get_rid()]
	var h := get_world_3d().direct_space_state.intersect_ray(q); return game.arena.dolls.ray(a, b, h) if game.arena.dolls else h

# ---- grenades. They skip off everything, robots too, and roll out; the first touch starts a short fuse. So one can be put round a corner.
const FUSE := 0.95         # s from the first touch to the bang
const SOONEST := 1.35      # s after the throw it goes off at the earliest
const HOP := [0.60, 0.42]  # what a wall or floor gives back of the speed into it: at a touch, and at full tilt
const KEEP := 0.84         # and of the speed along it
const SOFT := 0.30         # a robot swallows more
const LIE := 0.09          # how high its middle is when it lies there
const DRAG := 4.2          # m/s lost in a second of rolling
var _age := 0.0
var _lit := false
var _spin := Vector3.ZERO  # rad/s, about this axis
var _hush := 0.0
var hops := 0

func _toss(dt: float) -> void:
	_age += dt; _hush -= dt; var g := game.arena.gravity_at(global_position); vel += g * dt; var mask := 5 if ghost else 7 # a ghost flies through robots until their owner's word comes
	if _spin == Vector3.ZERO: _spin = vel.cross(g).normalized() * -11.0
	var f := _ray(global_position, global_position + g.normalized() * (LIE + 0.05), mask) if g.length_squared() > 0.01 else {}
	if f and absf(vel.dot(f.normal)) < 1.2: # lying or rolling
		var n: Vector3 = f.normal; _touch(0.0); vel -= n * vel.dot(n); vel = vel.move_toward(Vector3.ZERO, DRAG * dt); global_position = f.position + n * LIE; _spin = n.cross(vel) / LIE
	var left := dt
	for i in 4:
		var far := vel.length() * left; if far < 0.0005: break
		var d := vel.normalized(); var h := _ray(global_position, global_position + d * (far + LIE * 5.0), mask); if h.is_empty(): global_position += d * far; break
		var n: Vector3 = h.normal; if n.dot(d) > -0.02: n = -d
		var go := maxf(0.0, global_position.distance_to(h.position) - LIE / maxf(-n.dot(d), 0.2)); if go >= far: global_position += d * far; break
		global_position += d * go; left *= 1.0 - go / far; var into := -vel.dot(n); var along := vel + n * into; hops += 1; _touch(into)
		if h.collider is Robot: vel = along * 0.55 + n * maxf(into * SOFT, 0.8); game.tell("knock", [who.idx if is_instance_valid(who) else 0, id, global_position, vel])
		else: vel = along * KEEP + n * (into * lerpf(HOP[0], HOP[1], clampf(into / 16.0, 0.0, 1.0)) if into > 1.2 else 0.0)
		_spin = (n.cross(along) / LIE).limit_length(26.0)
	var w := minf(_spin.length(), 26.0); if w > 0.05: global_basis = (Basis(_spin.normalized(), w * dt) * global_basis).orthonormalized()

func _touch(into: float) -> void:
	if not _lit: _lit = true; life = maxf(FUSE, SOONEST - _age)
	if into < 0.9 or _hush > 0.0: return
	var k := clampf(into / 13.0, 0.0, 1.0); _hush = 0.06; Sfx.play("bounce", global_position, lerpf(-15.0, -3.0, sqrt(k)), lerpf(1.28, 0.94, k))
var _done := false

## Flash and bang only.
static func show_burst(g: Match, kind_: String, p: Vector3) -> void:
	if kind_ == "rocket": g.fx.blast(p, 6.0, Color("ff8a3a")); Sfx.bang("boom", p, 2.0, 1.12)
	elif kind_ == "stun": g.fx.blast(p, 9.0, Color("b46bff")); Sfx.play("stun", p, 4.0)
	else: g.fx.blast(p, 8.0 if kind_ == "missile" else 7.0, Color("ff7a1a")); Sfx.bang("boom", p, 4.0)

func burst() -> void:
	var p := global_position; show_burst(game, kind, p); if is_instance_valid(who): game.tell("burst", [who.idx, kind, p, id])
	if kind == "stun":
		for r: Robot in game.robots:
			if r.alive and (who == r or who.enemy_of(r)) and r.chest().distance_to(p) < 9.0 and not r._ray(r.chest(), p + (r.chest() - p) * 0.1, 1):
				r.stun(2.4 if r != who else 1.2); if r != who: r.hurt(12.0, who, "stun", "limb", (r.chest() - p).normalized())
	elif kind == "rocket":
		var w := Defs.ROCKET; game.explode(p, w.wide, w.dmg, who, "missile", w.own, w.push, w.juggle)
	else:
		var big := kind == "missile"
		game.explode(p, 8.0 if big else 7.0, 190.0 if big else 150.0, who, "missile" if big else "explosive", 0.45)
	queue_free()
