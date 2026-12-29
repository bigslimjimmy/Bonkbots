class_name Dolls extends Node3D
## The robots of a works that aren't playing: on the belts, on the hooks overhead, lined up and waiting. They rock when they are hit, scorch, lose their heads,
## blow up if they are switched on, and after a while there are new ones. Bodies in the way (layer 8) stop whoever walks into them; shots are tested against
## the limbs themselves, by sums instead of physics, because most of them move. Whoever hits one settles it on their own Deck and tells the others.

const TOUGH := 80.0; const AGAIN := 24.0       # what one takes, and how long its place stays empty
const LAYER := 8
const HAS := [1, 3, 7, 15, 15, 15, 7, 14, 1]   # by stage, see dev/line.gd: 1 legs, 2 torso, 4 arms, 8 head
const MOST := 5                                # how many one blast takes apart, the rest only rock

var arena: Arena; var game: Match
var groups: Array[Group] = []
var _busy: Array[Doll] = []; var _gone: Array[Doll] = []; var _soon: Array = []
static var _rigs := {}; static var _forms := {}
## The clock the belts and the hooks run by. In a network game every Deck starts it together.
static var since := 0.0
static func clock() -> float: return Time.get_ticks_msec() * 0.001 - since
static func start(ago := 0.0) -> void: since = Time.get_ticks_msec() * 0.001 - ago

## One robot. `at` is where it stands without having been hit, in the space of whatever carries it.
class Doll:
	var kind := "anthro"; var stage := 4; var body: MeshInstance3D; var more: Array = []; var at := Transform3D(); var hung := false; var hook := HOOK; var lit := false; var paint: Array = [Color.WHITE, Color.WHITE, Color.BLACK]
	var hp := TOUGH; var down := false; var t := 0.0; var lean := Vector3.ZERO; var turn := Vector3.ZERO; var hit := 0.0; var busy := false; var wall: CollisionShape3D; var key := 0; var group: Group; var own := randf()
	## Where it is, rocking included. A standing one gives at the feet, a hanging one swings from its hook.
	func place() -> void:
		if not is_instance_valid(body): return
		if lean == Vector3.ZERO: body.transform = at; return
		var b := Basis.from_euler(lean); body.transform = at * (Transform3D(b, Vector3(0, hook, 0) - b * Vector3(0, hook, 0)) if hung else Transform3D(b, Vector3.ZERO))
	func tell() -> void: if is_instance_valid(body): body.set_instance_shader_parameter("state", Vector4(2.0 if lit and hp < TOUGH * 0.6 else 0.0, clampf(1.0 - hp / TOUGH, 0.0, 1.0) * 0.8, hit, own))
	func show(on: bool) -> void: if is_instance_valid(body): body.visible = on
const HOOK := 1.95 # from a hanging robot's soles up to the rail

## Those that share a carrier: a belt, a conveyor, or the floor.
class Group:
	var id := 0; var box := AABB(); var dolls: Array[Doll] = []; var name := ""
	func find(key: int) -> Doll:
		for d in dolls: if d.key == key: return d
		return null

static func of(a: Arena) -> Dolls:
	if a.dolls == null: a.dolls = Dolls.new(); a.dolls.arena = a; a.add_child(a.dolls)
	return a.dolls
func group(name_: String, box: AABB) -> Group: var g := Group.new(); g.id = groups.size(); g.name = name_; g.box = box; groups.append(g); return g
func add(g: Group, kind: String, stage: int, body: MeshInstance3D, at: Transform3D, key: int) -> Doll:
	var d := Doll.new(); d.kind = kind; d.stage = stage; d.body = body; d.at = at; d.key = key; d.group = g; d.hung = stage > 4; g.dolls.append(d); return d
## Something to bump into, where one stands.
func wall(d: Doll, xf: Transform3D) -> void:
	var b := StaticBody3D.new(); b.collision_layer = LAYER; b.collision_mask = 0; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var s := BoxShape3D.new(); s.size = Vector3(0.56, 1.8, 0.42); d.wall = CollisionShape3D.new(); d.wall.shape = s; d.wall.position.y = 0.9; b.add_child(d.wall); add_child(b); b.global_transform = xf.orthonormalized()

# ---------------------------------------------------------------- hitting them

## What a shot can meet, in the robot's own space: [zone, from, to, radius].
static func form(kind: String, stage: int) -> Array:
	var id := "%s%d" % [kind, stage]; if _forms.has(id): return _forms[id]
	var r := _rig(kind, stage, Transform3D.IDENTITY); var X := r.global_transform.affine_inverse(); var has: int = HAS[stage]; var out := []; var p := func(n: Node3D) -> Vector3: return X * n.global_position
	if has & 8: var bb := r.head.get_aabb(); var c := bb.get_center(); var w := minf(bb.size.x, bb.size.y) * 0.5; var l := maxf(0.0, bb.size.z * 0.5 - w); var H := X * r.head.global_transform; out.append(["head", H * (c - Vector3(0, 0, l)), H * (c + Vector3(0, 0, l)), w * 0.96])
	if has & 2: var T := X * r.torso.global_transform; var y: float = float(r.R.aim); out.append(["core", T * Vector3(0, 0.12, 0), T * Vector3(0, y - 0.06, r.R.get("aimz", 0.0)), float(r.R.core) * 0.92]); out.append(["core", T * Vector3(-float(r.R.shoulder) * 0.75, y - 0.02, r.R.get("aimz", 0.0)), T * Vector3(float(r.R.shoulder) * 0.75, y - 0.02, r.R.get("aimz", 0.0)), 0.13])
	for i in 2:
		if has & 4: var el: Vector3 = p.call(r.arms[i][1]); out.append(["limb", p.call(r.arms[i][0]), el, 0.075]); out.append(["limb", el, X * (r.arms[i][1].global_transform * Vector3(0, -float(r.R.arml), 0)), 0.065])
		if has & 1:
			var k: Vector3 = p.call(r.legs[i][1]); out.append(["leg", p.call(r.legs[i][0]), k, 0.095]); var a := k
			if r.hocks: a = p.call(r.hocks[i]); out.append(["leg", k, a, 0.075])
			out.append(["leg", a, p.call(r.legs[i][2]), 0.075])
	if has & 1: out.append(["limb", X * (r.hips.global_transform * Vector3(-0.08, 0, 0)), X * (r.hips.global_transform * Vector3(0.08, 0, 0)), 0.13])
	_forms[id] = out; return out

## The first of them on the way from a to b, as a ray would say it, or `than` if that is nearer.
func ray(a: Vector3, b: Vector3, than := {}) -> Dictionary:
	if than: b = than.position
	var l := a.distance_to(b); if l < 0.01: return than
	var v := (b - a) / l; var best := {}; var near := l
	for g in groups:
		if not g.box.has_point(a) and not g.box.intersects_segment(a, b): continue
		for d in g.dolls:
			if d.down or not is_instance_valid(d.body): continue
			var X := d.body.global_transform; var c := X * Vector3(0, 0.95, 0) - a; var s := clampf(c.dot(v), 0.0, near); if c.distance_squared_to(v * s) > 1.21: continue
			var inv := X.affine_inverse(); var p := inv * a; var q := inv * b
			for e: Array in form(d.kind, d.stage):
				var w := Geometry3D.get_closest_points_between_segments(p, q, e[1], e[2]); var off := w[0].distance_to(w[1]); if off >= e[3]: continue
				var t := maxf(0.0, p.distance_to(w[0]) - sqrt(float(e[3]) * float(e[3]) - off * off)); if t >= near: continue
				near = t; var at := p + (q - p) / l * t; var n := at - w[1]; best = {position = X * at, normal = (X.basis * (n if n.length_squared() > 1e-6 else p - q)).normalized(), doll = d, zone = e[0], collider = null}
	return best if best else than

## The nearest that somebody at `from`, looking along `to`, could reach by hand.
func reach(from: Vector3, to: Vector3, far: float, arc := 0.5) -> Array:
	var out := []
	for g in groups:
		if not g.box.grow(far).has_point(from): continue
		for d in g.dolls:
			if d.down or not is_instance_valid(d.body): continue
			var v := chest(d) - from; var h := v.y; v.y = 0.0; var l := v.length(); var f := Vector3(to.x, 0, to.z).normalized()
			if l < far and absf(h) < 1.5 and (l < 0.5 or v.dot(f) > l * arc): out.append([l, d])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); return out.map(func(e: Array) -> Doll: return e[1])
## The one closest to where somebody looks, for a weapon that finds its own way.
func ahead(from: Vector3, to: Vector3, far: float, cone: float) -> Doll:
	var best: Doll = null
	for g in groups:
		if not g.box.grow(far).has_point(from): continue
		for d in g.dolls: if not d.down and is_instance_valid(d.body): var v := chest(d) - from; if v.length() < far and to.angle_to(v) < cone: cone = to.angle_to(v); best = d
	return best
static func chest(d: Doll) -> Vector3: return d.body.global_transform * Vector3(0, 1.25 if HAS[d.stage] & 2 else 0.7, 0)

## Somebody on this Deck hit one.
func hurt(d: Doll, amt: float, zone: String, dir: Vector3, who: Robot, at := Vector3.INF) -> void:
	if d == null or d.down: return
	d.hp -= amt; push(d, dir * clampf(amt / 32.0, 0.2, 2.2), at if at.is_finite() else chest(d)); d.hit = 1.0; _wake(d)
	if who and who.pilot: who.pilot.confirm(zone, false, amt)
	if d.hp > 0.0: return
	var how := zone if HAS[d.stage] & 8 or zone != "head" else "limb"
	if how == "core" and not d.lit: how = "limb" # nothing in there yet that could go off
	if d.hung and how == "leg": how = "limb"
	if who: game.tell("doll", [who.idx, d.group.id, d.key, how, dir])
	fell(d, how, dir)
func push(d: Doll, j: Vector3, at: Vector3) -> void:
	var X := d.body.global_transform.basis.orthonormalized().transposed(); var v := X * j; var o := X * (at - d.body.global_position); var arm := (o.y - d.hook) if d.hung else maxf(o.y, 0.3)
	d.turn += Vector3(v.z * arm, 0, -v.x * arm) * (0.75 if d.hung else 0.55); if d.hung: d.turn.y += clampf(o.z * v.x - o.x * v.z, -1.0, 1.0) * 3.0
	_wake(d)
func _wake(d: Doll) -> void: if not d.busy: d.busy = true; _busy.append(d)

## An explosion among them. The nearest come apart one after another.
func blast(p: Vector3, radius: float, dmg: float, who: Robot) -> void:
	var L := []
	for g in groups: if g.box.grow(radius).has_point(p): for d in g.dolls: if not d.down and is_instance_valid(d.body): var l := chest(d).distance_to(p); if l < radius: L.append([l, d])
	L.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var n := 0
	for e: Array in L.slice(0, 16):
		var d: Doll = e[1]; var k: float = 1.0 - (e[0] / radius) * 0.75; var c := chest(d); var dir := (c - p).normalized(); if e[0] > 1.0 and _behind(c, p): continue
		if dmg * k >= d.hp and n < MOST: n += 1; _soon.append([0.03 + n * 0.07, d, dir, who])
		else: d.hp = maxf(8.0, d.hp - dmg * k); d.hit = 1.0; push(d, dir * 2.4 * k, c)
func _behind(a: Vector3, p: Vector3) -> bool: return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, p + (a - p).normalized() * 0.3, 1)).is_empty()

## It goes. Runs on every Deck.
func fell(d: Doll, how: String, dir: Vector3) -> void:
	if d.down or game == null or not is_instance_valid(d.body): return
	var X := d.body.global_transform.orthonormalized(); var c := chest(d)
	d.down = true; d.t = 0.0; d.hp = TOUGH; d.lean = Vector3.ZERO; d.turn = Vector3.ZERO; d.hit = 0.0; d.show(false); for m: Node3D in d.more: m.visible = false
	if d.wall: d.wall.set_deferred("disabled", true)
	if not d in _gone: _gone.append(d)
	var fx := game.fx; var rig := _rig(d.kind, d.stage, X); for m: MeshInstance3D in rig.meshes: Models.dress(m, d.paint[0], d.paint[1], d.paint[2])
	fx.wreck(rig, dir * (1.0 if d.hung else 0.4), how, dir); var b: Wreck.Body = fx.wrecks.bodies.back() if fx.wrecks.bodies.size() else null; if b: _strip(b, HAS[d.stage])
	for m: Node3D in d.more: if m is MeshInstance3D and m.has_meta("falls"): _drop(m, d.body.global_transform * m.transform, dir)
	Sfx.play("clang", c, -8.0, randf_range(0.7, 0.95)); fx.sparks(c, -dir, Color("ffc27a"), true)
	if how == "core": Sfx.play("shield_down", c, -9.0, 1.9); fx.later(Wreck.FUSE, _burst.bind(c))
func _burst(at: Vector3) -> void:
	game.fx.blast(at, 3.6, Color("ffb020")); Sfx.bang("core", at, 0.0)
	for g in groups: if g.box.grow(3.0).has_point(at): for d in g.dolls: if not d.down and is_instance_valid(d.body): var v := chest(d) - at; if v.length() < 3.0: push(d, v.normalized() * 2.6 * (1.0 - v.length() / 3.4), chest(d)); d.hp = maxf(8.0, d.hp - 24.0 * (1.0 - v.length() / 3.4)); d.hit = 1.0
## Only what was there comes down.
func _strip(b: Wreck.Body, has: int) -> void:
	if not has & 8 and b.head: b.head.visible = false; if b.stem: b.stem.visible = false
	if not has & 2: b.torso.mesh = null; if b.stem: b.stem.visible = false
	for e: Array in b.bones: var arm: bool = e[1] in [Wreck.SL, Wreck.SR, Wreck.EL, Wreck.ER]; if not has & (4 if arm else 1): e[0].visible = false
	if not has & 4: for m: Node3D in b.pads: m.visible = false
	if not has & 1 and b.pelvis: b.pelvis.visible = false
func _drop(m: MeshInstance3D, X: Transform3D, dir: Vector3) -> void:
	var n := Wreck._clone(m); game.fx.wrecks.add_child(n); n.global_transform = X; game.fx.wrecks.throw_part(n, dir * 1.6 + Vector3(randfn(0, 0.5), 1.4, randfn(0, 0.5)), 5.0, 0.05, 7.0)

## A robot of that kind, its parts lying as they do in the baked one. There is one of each kind, and nobody ever sees it.
static func _rig(kind: String, stage: int, X: Transform3D) -> RobotRig:
	var r: RobotRig = _rigs.get(kind)
	if not is_instance_valid(r):
		var o := {kind = kind, head = "base", torso = "base", arms = "base", legs = "base", glow = "ffb648"}; var c := Defs.coat(kind, "works", o); o.a = c[0]; o.b = c[1]
		r = RobotRig.new(); r.live = false; r.clean = true; r.visible = false; r.process_mode = Node.PROCESS_MODE_DISABLED; r.build(o); Game.add_child(r); _rigs[kind] = r
	var L: Array = AssemblyLine.stage(kind, stage).get_meta("lay"); r.hips.transform = L[0]; r.aim.transform = L[1]
	for i in r.meshes.size(): r.meshes[i].transform = L[i + 2]
	r.global_transform = X; return r

# ---------------------------------------------------------------- time

func _physics_process(dt: float) -> void:
	for e: Array in _soon.duplicate():
		e[0] -= dt; if e[0] > 0.0: continue
		_soon.erase(e); var d: Doll = e[1]; if d.down: continue
		var how := "burst" if d.lit and randf() < 0.5 else "limb"; if is_instance_valid(e[3]): game.tell("doll", [e[3].idx, d.group.id, d.key, how, e[2]])
		fell(d, how, e[2])
	for d: Doll in _gone.duplicate():
		d.t += dt; if d.t < AGAIN: continue
		if d.group.name == "belt": _gone.erase(d); continue # the belt brings new ones
		if _free(d): _gone.erase(d); back(d)
func _process(dt: float) -> void:
	for d: Doll in _busy.duplicate():
		if d.down or not is_instance_valid(d.body): d.busy = false; _busy.erase(d); continue
		var k := 9.0 if d.hung else 190.0; var c := 0.55 if d.hung else 9.0; d.turn += (-d.lean * Vector3(k, k * 0.35, k) - d.turn * c) * dt; d.turn = d.turn.limit_length(3.2); d.lean = (d.lean + d.turn * dt).limit_length(0.95); d.hit = maxf(0.0, d.hit - dt * 7.0)
		if d.lean.length_squared() < 2e-6 and d.turn.length_squared() < 1e-4 and d.hit <= 0.0: d.lean = Vector3.ZERO; d.busy = false; _busy.erase(d)
		d.place(); d.tell()
## Is there room for a new one, and does nobody have to see it appear? After a while it comes all the same.
func _free(d: Doll) -> bool:
	if game == null: return false
	var p := d.body.global_transform.origin
	for r: Robot in game.robots: if r.alive and r.global_position.distance_squared_to(p) < 4.0: return false
	if d.t > AGAIN * 2.0: return true
	var cam := get_viewport().get_camera_3d(); return cam == null or cam.global_position.distance_to(p) > 45.0 or not cam.is_position_in_frustum(p + Vector3.UP)
func back(d: Doll) -> void:
	d.down = false; d.hp = TOUGH; d.show(true); for m: Node3D in d.more: m.visible = true
	if d.wall: d.wall.set_deferred("disabled", false)
	d.place(); d.tell(); var cam := get_viewport().get_camera_3d()
	if game and cam and cam.is_position_in_frustum(d.body.global_position + Vector3.UP): game.fx.shell(d.body.global_position + Vector3.UP, 1.1, Color("8fd8ff"), 0.3); game.fx.light(d.body.global_position + Vector3.UP, Color("8fd8ff"), 2.5, 5.0, 0.25)
