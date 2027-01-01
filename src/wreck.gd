class_name Wreck extends Node3D
## What happens to a robot when it goes, after the damage sheet. The parts are copied off the rig and hung on fifteen points
## joined by sticks; a script poses them for as long as anyone is at the controls, then gravity has them. No physics bodies:
## a point asks the ground for its height with a ray now and then, and stops asking once it lies still.
## "core": light leaks from the chest, it blows out, the torso parts at the waist and both halves smoke.
## "head": the head pops off, the rest staggers backwards, kneels and falls on its front. "leg": a knee goes, it falls
## forward and drags itself a little further. "limb": it is simply knocked down. "burst": core, without the wait.

const MAX := 6             # wrecks at once
const LIFE := 8.0          # seconds each one lies there
const FUSE := 0.18         # core: from the first glow to the bang
const TICK := 1.0 / 60.0
enum {HL, HR, SL, SR, EL, ER, WL, WR, KL, KR, AL, AR, NK, LO, UP} # hips, shoulders, elbows, hands, knees, ankles, neck, and the waist from below and above
const N := 15
const RAD: Array[float] = [0.115, 0.115, 0.135, 0.135, 0.065, 0.065, 0.045, 0.045, 0.075, 0.075, 0.070, 0.070, 0.13, 0.11, 0.12]
const HEAVY: Array[float] = [3.0, 3.0, 3.0, 3.0, 1.0, 1.0, 0.7, 0.7, 1.4, 1.4, 1.0, 1.0, 1.6, 3.0, 3.0]
const WAIST := 0.115       # above the torso's origin: where it comes apart
const HOT := Color("ffb060")
const ARC := Color("8fd0ff")

class Body:
	var R: Dictionary
	var how := ""
	var t := 0.0
	var life := 0.0
	var gone := false
	var up := Vector3.UP
	var root := Transform3D()      # on the ground, looking where the robot looked
	var away := Vector3.BACK       # the way the blow pushed it, flat, in root space
	var glide := Vector3.ZERO      # what is left of its run, in root space
	var p := PackedVector3Array()  # where the points are
	var o := PackedVector3Array()  # and were one tick ago
	var g := PackedVector3Array()  # ground under each point
	var gn := PackedVector3Array()
	var gt := PackedByteArray()    # 1 once that is known
	var ia := PackedInt32Array()
	var ib := PackedInt32Array()
	var len_ := PackedFloat32Array() # below zero: no closer than this
	var fa := PackedFloat32Array()
	var holder: Node3D
	var torso: MeshInstance3D
	var pads: Array[MeshInstance3D] = [] # over the shoulder joints
	var lower: MeshInstance3D      # the other half, once there is one
	var head: MeshInstance3D
	var head0 := Transform3D()     # the head against the torso
	var stem: MeshInstance3D       # its neck, if that is a piece of its own
	var pelvis: MeshInstance3D     # goes with the lower half
	var feet: Array = []           # legs on their toes: [the long bone, the shank, how it hung there, which leg]
	var nod := 0.0
	var bones: Array = []          # [node, from, to]
	var skin: Array = []           # every mesh, for soot and fading
	var torn: Array = []           # those with a wound that glows
	var limp := false
	var low := false               # was crawling already
	var short := -1                # leg without a shin
	var both := false              # neither of them has one
	func no(i: int) -> bool: return both or short == i
	var still := false
	var calm := 0.0
	var split := false
	var stop := false
	var done := 0                  # events so far
	var spark := 0.0
	var arc := 0.0
	var heat := 0.0
	var soot := 0.0
	var turn := 0.0

var fx: Fx
var arena: Arena
var bodies: Array[Body] = []
var loose: Array = []        # single parts flying about: {n, v, a axis, s spin, r radius, t}
var rng := RandomNumberGenerator.new()
var _tick := 0

static var _mats := {}
static func mat() -> ShaderMaterial:
	if not _mats.has("wreck"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/wreck.gdshader"); Arena.textured(m); m.set_shader_parameter("stencil", load("res://tex/stencil.res")); _mats.wreck = m
	return _mats.wreck

func _init(f: Fx) -> void: fx = f; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	_pools()
	var w := MeshInstance3D.new(); w.mesh = Models.part("anthro", "base", "foot_l"); w.material_override = mat(); w.scale = Vector3.ONE * 0.001; w.position = Vector3(0, -900, 0); w.ignore_occlusion_culling = true; add_child(w) # so the shader is ready before the first one falls

# ---------------------------------------------------------------- taking a robot apart

func add(rig: RobotRig, vel: Vector3, how: String, dir: Vector3) -> void:
	if not rig.global_transform.is_finite() or not vel.is_finite() or not dir.is_finite(): return
	while bodies.size() >= MAX: _drop(bodies.pop_front())
	var r := rig.get_parent() as Robot; rng.seed = hash([r.idx, r.life]) if r else hash([how, Vector3i(rig.global_position * 4.0)]) # the same fall on every Deck
	var b := Body.new(); b.R = rig.R; b.how = how; b.life = LIFE; b.up = rig.global_basis.y.normalized(); b.low = rig.crawl > 0.5; b.both = rig.lost >= 0; b.short = rig.lost if b.both else rig.limp; b.holder = Node3D.new(); add_child(b.holder)
	b.p.resize(N); b.o.resize(N); b.g.resize(N); b.gn.resize(N); b.gt.resize(N)
	var X := rig.torso.global_transform.orthonormalized()
	for i in 2:
		b.p[HL + i] = rig.legs[i][0].global_position; b.p[KL + i] = rig.legs[i][1].global_position; b.p[AL + i] = (rig.hocks[i] if rig.hocks else rig.legs[i][2]).global_position
		b.p[SL + i] = rig.arms[i][0].global_position; b.p[EL + i] = rig.arms[i][1].global_position; b.p[WL + i] = rig.arms[i][1].global_transform.orthonormalized() * Vector3(0, -float(b.R.arml), 0)
	b.p[NK] = X * Vector3(0, float(b.R.neck) + 0.10, b.R.get("neckz", 0.0)); b.p[LO] = X * Vector3(0, WAIST, 0); b.p[UP] = b.p[LO]
	b.torso = _copy(rig.torso, b); b.head = _copy(rig.head, b); b.head0 = X.affine_inverse() * rig.head.global_transform.orthonormalized()
	if rig.stem: b.stem = _copy(rig.stem, b); b.stem.reparent(b.torso)
	if rig.pelvis: b.pelvis = _copy(rig.pelvis, b); b.pelvis.reparent(b.torso)
	for i in 2:
		var upper := _copy(rig.arms[i][0], b)
		if rig.pads: b.pads.append(_copy(rig.pads[i], b))
		b.bones.append([upper, SL + i, EL + i])
		if i >= rig.armless: var lower := _copy(rig.arms[i][1], b); b.bones.append([lower, EL + i, WL + i]); if rig.both: lower.mesh = rig._fore[0][i] # with a fist of its own again
		b.bones.append([_copy(rig.legs[i][0], b), HL + i, KL + i])
		if not b.no(i):
			var shin := _shank(rig, i, b); b.bones.append([shin, KL + i, AL + i])
			if rig.hocks: var m := shin.get_node("hock") as MeshInstance3D; b.feet.append([m, shin, m.transform, i])
	_join(b)
	# the lie of the land
	var F := -rig.global_basis.z.normalized(); var mid := (b.p[HL] + b.p[HR]) * 0.5; var h := _ray(mid + b.up * 0.1, mid - b.up * 1.5); b.root = Transform3D(Basis(F.cross(b.up).normalized(), b.up, -F), h.position if h else rig.global_position)
	var inv := b.root.basis.transposed(); var push := inv * dir; push.y = 0.0; var run := inv * vel; run.y = 0.0; b.glide = run.limit_length(9.0)
	b.away = (push.limit_length(1.0) + Vector3(0, 0, 0.6)).normalized() if push.length() > 0.05 else Vector3.BACK
	var flying: bool = h.is_empty() or (vel.dot(b.up) > 2.5 and how != "core" and how != "burst"); b.limp = flying or b.low or how == "limb"
	var lead := vel.limit_length(16.0) + dir * (1.8 if b.limp else 0.4)
	for i in N: var v := lead + (dir * 1.6 + _wild(1.1) if how == "limb" else Vector3.ZERO) * (1.0 if i in [SL, SR, NK, UP, EL, ER, WL, WR] else 0.35); b.o[i] = b.p[i] - v * TICK
	match how:
		"head": b.heat = 1.3; _wound(b.stem if b.stem else b.torso, _nape(b) - (Vector3(0, b.R.nape[0], b.R.nape[1]) if b.stem else Vector3.ZERO), 0.0, b); burst(b.head.global_position + F * 0.12 + b.up * 0.1, (F + b.up * 0.5 - dir * 0.4).normalized(), Color("ffb45a"), 42.0); shards(b.head.global_position + F * 0.12 + b.up * 0.1, F * 3.0 + b.up, 7, 0.9, 2.0); fx.light(b.p[NK] + F * 0.4 + b.up * 0.1, Color("ffb878"), 1.6, 3.5, 0.10)
		"core": b.heat = 0.4; _wound(b.torso, _heart(b), 0.0, b)
		"burst": b.t = FUSE
		"leg":
			if not b.both: b.both = b.short >= 0; b.short = 1 - b.short if b.both else _side(rig, dir); _knee(b, vel, dir)
		"limb":
			if not b.low and rng.randf() < 0.6: _arm(b, _side(rig, dir), vel, dir)
	if rig.both and rig.armless < 2: _let_go(rig, vel, dir, b.up)
	bodies.append(b); _dress(b); _hang(b)

## Which side of the robot a blow travelling along dir comes from.
static func _side(rig: Node3D, dir: Vector3) -> int: return 0 if (rig.global_basis.inverse() * dir).x > 0.0 else 1
static func _heart(b: Body) -> Vector3: return b.R.get("heart", Vector3(0, float(b.R.aim) * 0.82, -0.135))
## Where the head came off, in the torso's space.
static func _nape(b: Body) -> Vector3: return Vector3(0, float(b.R.neck) - (0.03 if b.stem else 0.012), float(b.R.get("neckz", 0.0)) + 0.01)
## A lower leg with everything below it.
func _shank(rig: RobotRig, i: int, b: Body) -> MeshInstance3D:
	var shin := _copy(rig.legs[i][1], b); var foot := _copy(rig.legs[i][2], b); if not rig.hocks: foot.reparent(shin); return shin
	var m := _copy(rig.hocks[i], b); m.name = "hock"; m.reparent(shin); foot.reparent(m); return shin
func _wild(k: float) -> Vector3: return Vector3(rng.randfn(0, k), rng.randfn(0, k), rng.randfn(0, k))

func _copy(m: MeshInstance3D, b: Body) -> MeshInstance3D:
	var c := _clone(m); (b.holder if b else self).add_child(c); c.global_transform = m.global_transform.orthonormalized()
	if b: b.skin.append(c)
	return c
## A part and what is bolted to it. Other parts of the rig hang on Node3Ds or are asked for by name.
static func _clone(m: MeshInstance3D) -> MeshInstance3D:
	var c := MeshInstance3D.new(); c.mesh = m.mesh
	if m.material_override == Parts.material("mech"): c.material_override = mat(); Models.copy_paint(m, c)
	else: c.material_override = m.material_override; c.cast_shadow = m.cast_shadow; c.set_instance_shader_parameter("tint", m.get_instance_shader_parameter("tint"))
	for k in m.get_children():
		if k is MeshInstance3D and not k.has_meta("part") and k.material_override != null and not k.get_parent() is RobotRig and not _limb(m, k): var d := _clone(k); d.transform = k.transform; c.add_child(d)
	return c
static func _limb(m: Node, k: Node) -> bool: # is k a body part of its own?
	var n := m; while n and not n is RobotRig: n = n.get_parent()
	return n != null and k in (n as RobotRig).meshes

func _join(b: Body) -> void:
	var R := b.R; var w: float = R.hipw; var s: float = R.shoulder; var y: float = R.aim + 0.04; var wy := WAIST + 0.04; var tall: float = R.neck + 0.14; var az: float = R.get("aimz", 0.0); var nz: float = R.get("neckz", 0.0)
	var j := func(a: int, c: int, l: float) -> void: b.ia.append(a); b.ib.append(c); b.len_.append(l); b.fa.append(HEAVY[c] / (HEAVY[a] + HEAVY[c]))
	b.ia.clear(); b.ib.clear(); b.len_.clear(); b.fa.clear()
	j.call(HL, HR, w * 2.0); j.call(LO, HL, Vector2(w, wy).length()); j.call(LO, HR, Vector2(w, wy).length())
	j.call(SL, SR, s * 2.0); j.call(UP, SL, Vector3(s, y - wy, az).length()); j.call(UP, SR, Vector3(s, y - wy, az).length()); j.call(NK, SL, Vector3(s, tall - y, nz - az).length()); j.call(NK, SR, Vector3(s, tall - y, nz - az).length()); j.call(NK, UP, Vector2(tall - wy, nz).length())
	if not b.split:
		for e: Array in [[HL, SL], [HR, SR]]: j.call(e[0], e[1], Vector3(s - w, y, az).length())
		for e: Array in [[HL, SR], [HR, SL]]: j.call(e[0], e[1], Vector3(s + w, y, az).length())
		j.call(LO, UP, 0.0)
	else: j.call(LO, UP, -0.22)
	for i in 2:
		j.call(SL + i, EL + i, R.armu); j.call(EL + i, WL + i, R.arml); j.call(SL + i, WL + i, -0.24); j.call(EL + i, UP, -(s * 0.92)); j.call(WL + i, LO, -0.24)
		j.call(HL + i, KL + i, R.thigh)
		if not b.no(i): j.call(KL + i, AL + i, R.shin); j.call(HL + i, AL + i, -0.34)
	j.call(KL, KR, -0.17); j.call(KL, UP, -0.34); j.call(KR, UP, -0.34)
	if b.short < 0: j.call(AL, AR, -0.16)

func _wound(m: MeshInstance3D, at: Vector3, r: float, b: Body = null) -> void:
	m.set_instance_shader_parameter("hole", Vector4(at.x, at.y, at.z, r)); if b and not m in b.torn: b.torn.append(m)

func _drop(b: Body) -> void: b.holder.queue_free()

# ---------------------------------------------------------------- parts that come off

func throw_part(n: MeshInstance3D, v: Vector3, spin: float, r: float, life: float, more := {}) -> Dictionary:
	var e := {n = n, v = v, a = _wild(1.0).normalized(), s = spin, r = r, t = life}; e.merge(more, true); loose.append(e); return e

## A hammer or sword flies out of its hands, lands flat and stays there as long as the rest. What glowed on it has gone out.
func _let_go(rig: RobotRig, vel: Vector3, dir: Vector3, up: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = rig.gun.mesh; Models.copy_paint(rig.gun, m); m.material_override = mat() if rig.gun.material_override == Parts.material("mech") else rig.gun.material_override; add_child(m); m.global_transform = rig.gun.global_transform.orthonormalized()
	throw_part(m, vel.limit_length(9.0) * 0.6 + dir * 2.2 + up * 3.4 + _wild(0.9), 7.5, 0.07, LIFE - 1.0, {mid = Vector3(0, 0, -0.45), long = true})

func _off(b: Body, m: MeshInstance3D) -> MeshInstance3D: # let go of a part without moving it
	b.skin.erase(m); for i in range(b.bones.size() - 1, -1, -1): if b.bones[i][0] == m: b.bones.remove_at(i)
	m.reparent(self); return m

func _pop(b: Body, v: Vector3) -> void:
	if b.head == null: return
	var at := b.p[NK]; var m := _off(b, b.head); b.head = null; var e := throw_part(m, v, 13.0, 0.12, LIFE - 0.8, {pop = true, trail = 1.1}); e.a = (b.root.basis.x + _wild(0.25)).normalized()
	Sfx.play("pop", at, -1.0); Sfx.play("sparks", at, -7.0, 1.15); burst(at, b.up, Color("ffb045"), 70.0); burst(at + b.up * 0.05, b.up, Color("ffe2a8"), 30.0); fx.light(at + b.up * 0.2, Color("ffc070"), 2.6, 6.0, 0.22); puff(at + b.up * 0.05, b.up, Color(0.40, 0.37, 0.35, 0.8), 0.45, true)
	fx.disc(at, b.up, 1.25, Color("fff0c0"), 0.32); fx.disc(at + b.up * 0.18, (b.up + (b.root.basis * b.away) * 0.3).normalized(), 0.8, Color("63e6d0"), 0.45)
	shards(at + b.up * 0.1, v * 0.40, 20, 0.7, 3.8); spit(at + b.up * 0.1, b.up, Color("9fe8ff"))

func _knee(b: Body, vel: Vector3, dir: Vector3) -> void: # a knee goes, and the shin with it
	var i := b.short
	for e: Array in b.bones.duplicate():
		if e[1] == KL + i: var m := _off(b, e[0]); _shin(m, vel, dir, b.up)
		elif e[2] == KL + i: _wound(e[0], Vector3(0, -float(b.R.thigh), 0), 0.0, b)
	b.heat = maxf(b.heat, 1.6); _join(b)

func _shin(m: MeshInstance3D, vel: Vector3, dir: Vector3, up: Vector3) -> void:
	var at := m.global_position; m.set_instance_shader_parameter("heat", 1.4); m.set_instance_shader_parameter("hole", Vector4(0, 0, 0, 0)); throw_part(m, vel * 0.45 + dir * 4.2 + up * 3.2 + _wild(0.7), 9.0, 0.075, Defs.LEG.lies, {trail = 0.7, heat = 1.4})
	burst(at, (up + dir * 0.6).normalized(), Color("ffa040"), 80.0); burst(at, dir, Color("ffd9a0"), 30.0); fx.light(at + up * 0.1, Color("ffa860"), 2.4, 5.0, 0.2); fx.disc(at, up, 0.85, Color("ff9a40"), 0.26); shards(at, dir * 2.0 + up * 2.0, 14, 0.8, 3.0); puff(at, up, Color(0.40, 0.37, 0.35, 0.8), 0.5, true)

## A living robot loses its lower leg.
func leg(rig: RobotRig, side: int, vel: Vector3, dir: Vector3) -> void:
	if not rig.global_transform.is_finite() or not vel.is_finite() or not dir.is_finite(): return
	var r := rig.get_parent() as Robot; if r: rng.seed = hash([r.idx, r.life, side])
	var m := _shank(rig, side, null); m.visible = true; _shin(m, vel, dir, rig.global_basis.y.normalized())

## And one that loses a hand, with the forearm it was on.
func arm(rig: RobotRig, i: int, vel: Vector3, dir: Vector3) -> void:
	if not rig.global_transform.is_finite() or not vel.is_finite() or not dir.is_finite(): return
	var r := rig.get_parent() as Robot; if r: rng.seed = hash([r.idx, r.life, "arm", i])
	var m := _copy(rig.arms[i][1], null); m.visible = true; if rig.both: m.mesh = rig._fore[0][i]
	var at := m.global_position; var up := rig.global_basis.y.normalized(); m.set_instance_shader_parameter("heat", 1.4); throw_part(m, vel * 0.5 + dir * 4.6 + up * 2.8 + _wild(0.8), 11.0, 0.06, Defs.LEG.lies, {trail = 0.6, heat = 1.4})
	burst(at, (dir + up * 0.4).normalized(), HOT); burst(at, dir, Color("ffd9a0"), 30.0); fx.light(at, Color("ffa860"), 2.2, 4.5, 0.2); shards(at, dir * 2.4 + up * 1.5, 11, 0.7, 3.0); puff(at, up, Color(0.40, 0.37, 0.35, 0.8), 0.4, true)

func _arm(b: Body, i: int, vel: Vector3, dir: Vector3) -> void:
	for e: Array in b.bones.duplicate():
		if e[1] == EL + i: var at := b.p[EL + i]; var m := _off(b, e[0]); throw_part(m, vel * 0.5 + dir * 4.0 + b.up * 3.0 + _wild(1.0), 11.0, 0.06, LIFE - 1.0, {trail = 0.6}); burst(at, dir, HOT); shards(at, dir * 2.5 + b.up * 1.5, 7, 0.6, 3.0)

func _breach(b: Body) -> void: # the reactor lets go
	var X := b.torso.global_transform.orthonormalized(); var at := X * _heart(b); var F := -X.basis.z; var away := b.root.basis * b.away
	b.heat = 3.2; b.turn = 0.5; _wound(b.torso, _heart(b), 0.150, b)
	var plate := MeshInstance3D.new(); plate.mesh = b.torso.mesh; plate.material_override = mat(); Models.copy_paint(b.torso, plate); add_child(plate); plate.global_transform = X; _wound(plate, _heart(b), -0.150); plate.set_instance_shader_parameter("heat", 1.6); plate.set_instance_shader_parameter("soot", 0.35)
	throw_part(plate, F * 6.5 + b.up * 4.2 + _wild(0.8), 12.0, 0.10, LIFE - 1.0, {trail = 0.8, heat = 1.6, mid = _heart(b)})
	var lower := MeshInstance3D.new(); lower.mesh = b.torso.mesh; lower.material_override = mat(); Models.copy_paint(b.torso, lower); b.holder.add_child(lower); lower.global_transform = X; b.lower = lower; b.skin.append(lower)
	if b.pelvis: b.pelvis.reparent(lower)
	lower.set_instance_shader_parameter("cut", Vector4(0, 1, 0, WAIST)); _wound(lower, _heart(b), 0.150, b); b.torso.set_instance_shader_parameter("cut", Vector4(0, -1, 0, -WAIST))
	# the flare is blue in the middle and orange around it; one ring lies flat, one stands square to the chest
	flare(at + F * 0.12, F); fx.light(at + F * 0.7 + b.up * 0.2, Color("ff9a50"), 3.4, 9.0, 0.38); fx.light(at + F * 0.7, Color("7fb8ff"), 1.8, 6.0, 0.14)
	fx.disc(at, b.up, 2.3, Color("ff9a40"), 0.36); fx.disc(at + F * 0.2, F, 1.15, Color("7fbcff"), 0.26); burst(at, F, Color("ffcf8a"), 45.0); burst(at, b.up, Color("ff9238"), 90.0); burst(at - F * 0.1, away, HOT, 60.0); shards(at + F * 0.1, F * 3.6 + b.up * 2.0, 30, 1.0, 4.0)
	for k in 3: fx.cloud.puff(at + F * 0.12 + _soft(0.12), F * 1.6 + _soft(0.7) + b.up * 0.6, 0.0, randf_range(1.4, 2.0) if k == 0 else randf_range(0.8, 1.3), randf_range(0.8, 1.25), Color(0.26, 0.235, 0.22, 0.95), Cloud.FIRE, b.up * 1.0, 2.4, k * 0.03)
	fx.smoke(at, b.up, Color(0.27, 0.25, 0.24, 0.9), 0.85); _pop(b, b.up * 9.5 + away * 2.5 + _wild(0.8))
	for i in N: var k := 1.0 if i in [SL, SR, NK, UP, EL, ER, WL, WR] else 0.55; b.o[i] = b.p[i] - ((b.p[i] - b.o[i]) / TICK * 0.4 + (away * 2.7 + b.up * (2.7 if not b.low else 3.4)) * k + _wild(0.9)) * TICK
	b.limp = true
	if rng.randf() < 0.55: _arm(b, rng.randi() % 2, Vector3.ZERO, (away + _wild(0.5)).normalized())

# ---------------------------------------------------------------- at the controls

static func _e(t: float, a: float, b: float) -> float: return smoothstep(a, b, t)

## Everything timed: what the body still does, and what comes out of it.
func _direct(b: Body) -> void:
	var t := b.t; var s: float = float(b.R.hips) / 0.96
	match b.how:
		"head":
			if b.done < 1 and t >= 0.055: b.done = 1; var d := b.root.basis * b.away; _pop(b, b.up * 10.0 + d * 2.6 + b.root.basis * b.glide * 0.4)
			if not b.limp: _stagger(b, t, s)
			elif b.done < 3 and t > 0.1: b.done = 3; b.arc = 0.0
			if b.limp and t < 2.6: _twitch(b, t)
		"core", "burst":
			if t < FUSE: b.heat = lerpf(0.4, 3.0, t / FUSE); _brace(b, t, s)
			elif b.done < 1: b.done = 1; b.limp = true; _breach(b)
			elif b.done < 2 and t > FUSE + 0.10: b.done = 2; b.split = true; _join(b)
		"leg":
			if not b.limp: _sweep(b, t, s)
			elif b.low or b.done < 9: _last_pull(b, t, s)
		_:
			if t < 1.2: _twitch(b, t)
	if b.heat > 0.0 and t > FUSE: b.heat = maxf(0.34 if b.how in ["core", "burst"] else 0.0, b.heat - TICK * (b.heat * 1.1 + 0.05))
	b.soot = clampf((t - 0.5) / 3.0, 0.0, 0.95) if b.how in ["core", "burst"] else clampf((t - 1.2) / 5.0, 0.15 if t > 0.5 else 0.0, 0.40)

func _pull(b: Body, i: int, to: Vector3, k: float) -> void: var d := (to - b.p[i]) * k; b.p[i] += d; b.o[i] += d * 0.5

## Pulls the points toward a pose given by the hips' middle, the torso's lean, two hands and two ankles, all in root space.
func _pose(b: Body, hip: Vector3, lean: Vector3, hands: Array, feet: Array, kt: float, kh: float, kf: float) -> void:
	var R := b.R; var X := b.root; var B := Basis.from_euler(lean); var w: float = R.hipw; var s: float = R.shoulder; var y: float = R.aim + 0.04
	var H := [hip + B * Vector3(-w, 0, 0), hip + B * Vector3(w, 0, 0)]; var az: float = R.get("aimz", 0.0); var S := [hip + B * Vector3(-s, y, az), hip + B * Vector3(s, y, az)]
	if b.feet: var k := clampf((hip.y - 0.45) / 0.35, 0.0, 1.0); feet = feet.map(func(f: Vector3) -> Vector3: return f + Vector3(0, 0.24, 0.22) * k) # these are hocks, and hocks are carried high
	for i in 2:
		_pull(b, HL + i, X * (H[i] as Vector3), kt); _pull(b, SL + i, X * (S[i] as Vector3), kt)
		if kh > 0.0: _pull(b, WL + i, X * (hands[i] as Vector3), kh); _pull(b, EL + i, X * _bend(S[i], hands[i], R.armu, R.arml, B * Vector3((i * 2 - 1) * 0.7, -0.4, 0.8)), kh)
		if kf > 0.0:
			var knee := _bend(H[i], feet[i], R.thigh, R.shin, Vector3((i * 2 - 1) * 0.12, 0.1, -1)); _pull(b, KL + i, X * knee, kf)
			if not b.no(i): _pull(b, AL + i, X * (feet[i] as Vector3), kf)
	_pull(b, LO, X * (hip + B * Vector3(0, WAIST + 0.04, 0)), kt); _pull(b, UP, X * (hip + B * Vector3(0, WAIST + 0.04, 0)), kt)

static func _bend(a: Vector3, c: Vector3, U: float, L: float, pole: Vector3) -> Vector3:
	var d := c - a; var l := clampf(d.length(), absf(U - L) + 0.05, U + L - 0.002); var n := d.normalized(); var x := (U * U - L * L + l * l) / (2.0 * l)
	return a + n * x + (pole - n * pole.dot(n)).normalized() * sqrt(maxf(0.0, U * U - x * x))

func _brace(b: Body, t: float, s: float) -> void: # stiff, chest out, everything humming
	var k := t / FUSE; var j := _wild(0.012 * k)
	_pose(b, Vector3(0, 0.90 * s, 0) + j, Vector3(0.16 * k, 0, 0), [Vector3(-0.46, 1.08 * s, -0.02 - 0.2 * (1.0 - k)) + j, Vector3(0.48, 1.12 * s, -0.02 - 0.2 * (1.0 - k)) - j], [Vector3(-0.22, 0.09, -0.14), Vector3(0.23, 0.09, 0.16)], 0.25, 0.2, 0.4)

## Where a body without a head has got to by now: pushed one way, still carried the other.
func _way(b: Body, t: float, far: float) -> Vector3: return b.away * far * _e(t, 0.03, 1.15) + b.glide * 0.26 * (1.0 - exp(-t * 3.4))

func _follow_ground(b: Body, at: Vector3, t: float) -> void: # the ground comes along, and so do walls and edges
	if _tick % 4: return
	var X := b.root; var w := X * Vector3(at.x, 0, at.z); var h := _ray(w + b.up * 0.7, w - b.up * 0.8)
	if h.is_empty(): b.limp = true; return
	var dy: float = (h.position - w).dot(b.up); b.root.origin += b.up * clampf(dy, -0.12, 0.12)
	if t > 0.1 and _ray(X * Vector3(at.x, 0.9, at.z), X * Vector3(at.x, 0.9, at.z) + X.basis * (b.away * 0.45)): b.limp = true

func _stagger(b: Body, t: float, s: float) -> void: # nobody at the controls: three steps back, down on the knees, over
	var D := _way(b, t, 1.25); _follow_ground(b, D, t); if b.limp: return
	var sag := _e(t, 1.10, 1.55); var hang := _e(t, 1.45, 1.85); var W := func(u: float) -> Vector3: return _way(b, u, 1.25)
	var feet := [Vector3(-0.17, 0.085, -0.10), Vector3(0.18, 0.085, 0.10)]; var lift := [0.0, 0.0]
	for e: Array in [[0, 0.10, 0.32], [1, 0.34, 0.58], [0, 0.60, 0.84], [1, 0.86, 1.08]]:
		var k := _e(t, e[1], e[2]); if k <= 0.0: continue
		var base := Vector3(-0.19 if e[0] == 0 else 0.19, 0.085, 0.0); feet[e[0]] = (feet[e[0]] as Vector3).lerp(base + (W.call(e[2] + 0.10) as Vector3), k); lift[e[0]] = sin(k * PI) * 0.20
	for i in 2: feet[i] = (feet[i] as Vector3) + Vector3(0, lift[i], 0); feet[i] = (feet[i] as Vector3).lerp(D + Vector3((i * 2 - 1) * 0.16, 0.08, 0.36), sag)
	var hip := D + Vector3(sin(t * 6.0) * 0.05 * (1.0 - sag), lerpf(0.86, 0.485, sag) * s, 0.0); var side := b.away.x
	var lean := Vector3(lerpf(0.20 * absf(b.away.z) * signf(b.away.z) + sin(t * 8.0) * 0.12, -0.42 - 0.75 * hang, sag), 0.25 * sin(t * 5.0) * (1.0 - sag), (-0.22 * side + sin(t * 6.3 + 1.0) * 0.14) * (1.0 - sag))
	var hands := []
	for i in 2:
		var q := i * 2.0 - 1.0; var a := t * (9.0 + i * 1.7) + i * 2.1; var fl := D + Vector3(q * (0.50 + 0.12 * sin(a)), (1.12 + 0.34 * sin(a * 0.9)) * s, -0.12 + 0.34 * cos(a)); hands.append(fl.lerp(D + Vector3(q * 0.27, lerpf(0.35, 0.06, hang), -0.42 - 0.16 * hang), sag))
	var on := clampf(t / 0.12, 0.0, 1.0); _pose(b, hip, lean, hands, feet, 0.26 * on, lerpf(0.16, 0.10, sag) * on, 0.42 * on)
	if t > 1.95: # and it falls on its front
		b.limp = true; Sfx.play("clang", b.p[UP], -13.0, 0.6); var f := -b.root.basis.z
		for i: int in [SL, SR, NK, UP]: b.o[i] -= f * 1.5 * TICK

func _twitch(b: Body, t: float) -> void: # the last of the current
	var k := maxf(0.0, 1.0 - t / 2.6); if k <= 0.0 or _tick % 5: return
	var i: int = [WL, WR, AL, AR][rng.randi() % 4]; if i >= AL and i <= AR and b.no(i - AL): return
	b.o[i] -= _wild(1.6 * k) * TICK

func _sweep(b: Body, t: float, s: float) -> void: # one leg to stand on, briefly
	var k := clampf(t / 0.44, 0.0, 1.0); var kk := k * k; var D := Vector3(0, 0, -0.62 * _e(t, 0.0, 0.44)) + b.glide * 0.20 * (1.0 - exp(-t * 4.0)); _follow_ground(b, D, 0.0); if b.limp: return
	var q := b.short * 2.0 - 1.0; var hip := D + Vector3(q * 0.10 * sin(k * PI), lerpf(0.88, 0.17, kk) * s, 0.0); var lean := Vector3(lerpf(-0.22, -1.42, pow(k, 1.6)), -q * 0.22 * sin(k * PI), -q * 0.34 * sin(k * PI))
	var hands := []; for i in 2: var e := i * 2.0 - 1.0; hands.append(D + Vector3(e * 0.33, lerpf(1.05, 0.05, _e(k, 0.15, 0.9)), lerpf(-0.38, -0.88, _e(k, 0.0, 0.8))))
	var back := Vector3(0, 0.09 + 0.55 * sin(k * PI) * 0.8, lerpf(0.05, 0.80, kk)); var feet := [D + Vector3(-0.17, 0, 0) + back, D + Vector3(0.17, 0, 0) + back]
	b.nod = lerpf(0.0, 1.0, k); _pose(b, hip, lean, hands, feet, 0.34, 0.24, 0.26)
	if k >= 1.0: b.limp = true; b.done = maxi(b.done, 1); thud(b.p[UP] , b.up, 1.0)

func _last_pull(b: Body, t: float, s: float) -> void: # it had plans
	var t0 := 0.62 if not b.low else 0.12; var u := t - t0; if u < 0.0: return
	if u > 1.75: b.done = 9; return
	if b.done < 3: # start over from where it lies
		b.done = 3; var m := (b.p[HL] + b.p[HR]) * 0.5; var f := (b.p[UP] - m); f -= b.up * f.dot(b.up); if f.length() < 0.05: b.done = 9; return
		f = f.normalized(); b.root = Transform3D(Basis(f.cross(b.up).normalized(), b.up, -f), m - b.up * RAD[HL])
	var i := 1 if b.short == 1 else 0; var reach := _e(u, 0.0, 0.45); var haul := _e(u, 0.5, 1.3); var die := _e(u, 1.45, 1.75); var X := b.root; var on := 1.0 - die
	b.nod = 1.0 - die * 1.3; var D := Vector3(0, 0, -0.34 * haul)
	_pull(b, WL + i, X * Vector3((i * 2 - 1) * 0.26, 0.05 + 0.16 * sin(minf(u / 0.45, 1.0) * PI), -0.55 - 0.52 * reach), 0.20 * on)
	for j in 2: _pull(b, HL + j, X * (D + Vector3((j * 2 - 1) * float(b.R.hipw), 0.12, 0)), 0.10 * on); _pull(b, SL + j, X * (D + Vector3((j * 2 - 1) * float(b.R.shoulder), 0.26 * s, -0.42 * s)), 0.13 * on)

# ---------------------------------------------------------------- gravity

var _asks := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
func _ray(a: Vector3, c: Vector3) -> Dictionary:
	if not a.is_finite() or not c.is_finite(): return {}
	_asks.from = a; _asks.to = c; return get_world_3d().direct_space_state.intersect_ray(_asks)

func _step(b: Body) -> void:
	b.t += TICK
	if b.still: _direct(b); return
	var g := arena.gravity_at(b.p[LO]); if b.limp and g.length() > 0.5: b.up = -g.normalized()
	g *= TICK * TICK * (1.0 if b.limp else 0.35); var p := b.p; var o := b.o; var most := 0.0
	for i in N: var x := p[i]; var v := (x - o[i]) * 0.996; most = maxf(most, v.length_squared()); o[i] = x; p[i] = x + v + g
	_direct(b); p = b.p; o = b.o
	var ia := b.ia; var ib := b.ib; var ln := b.len_; var fa := b.fa
	for q in (6 if not b.limp else 5):
		for k in ia.size():
			var a := ia[k]; var c := ib[k]; var d := p[c] - p[a]; var l := d.length(); var r := ln[k]
			if r < 0.0: r = -r; if l >= r: continue
			if l < 0.0001: continue
			d *= (l - r) / l; p[a] += d * fa[k]; p[c] -= d * (1.0 - fa[k])
	# knees bend forward
	var f := (p[LO] - (p[HL] + p[HR]) * 0.5).cross(p[HR] - p[HL]).normalized() # the front of the hips
	for i in 2:
		if b.no(i): p[AL + i] = p[KL + i]; continue
		var bow := (p[KL + i] - (p[HL + i] + p[AL + i]) * 0.5).dot(f); if bow < 0.02: var fix := f * (0.02 - bow) * 0.25; p[KL + i] += fix; p[HL + i] -= fix * 0.3; p[AL + i] -= fix * 0.5
	# ground and walls
	var up := b.up; var back := (p[SR] - p[SL]).cross(p[NK] - p[UP]).normalized().dot(up) # lying on its back it lies on its battery pack
	for i in N:
		if i >= LO or (i >= AL and i <= AR and b.no(i - AL)) or (i == NK and b.head == null): continue
		var x := p[i]; var v := x - o[i]
		if (_tick + i) % 3 == 0 or b.gt[i] == 0:
			var h := _ray(x + up * 0.34, x - up * (0.36 + v.length() * 3.0)); b.gt[i] = 2 if h.is_empty() else 1
			if h: b.g[i] = h.position; b.gn[i] = h.normal
		if v.length_squared() > 0.0022 and (_tick + i) % 2 == 0: # more than 2.8 m/s: look where it is going
			var h := _ray(o[i], x + v.normalized() * RAD[i])
			if h and h.normal.dot(up) < 0.6: x = h.position + h.normal * RAD[i]; v = v.bounce(h.normal) * 0.3; o[i] = x - v
		if b.gt[i] == 1:
			var n := b.gn[i]; var r: float = RAD[i] + (0.05 * clampf(-back, 0.0, 1.0) if i in [SL, SR] else 0.0); var in_ := r - (x - b.g[i]).dot(n)
			if in_ > 0.0 and in_ < 0.6:
				x += n * in_; var vn := v.dot(n); var vt := v - n * vn
				if vn < -0.045 and b.limp and i in [SL, SR, HL, HR, KL, KR] and b.calm <= 0.0: b.calm = 0.35; thud(x, up, clampf(-vn * 12.0, 0.3, 1.0))
				o[i] = x - vt * (0.62 if b.limp else 0.9) - n * maxf(0.0, -vn * 0.16)
		p[i] = x
	b.calm -= TICK; b.p = p; b.o = o
	if b.limp and b.t > 2.6 and (most < 0.0000045 or b.t > 5.5): b.still = true

func _mid_frame(l: Vector3, r: Vector3, from: Vector3, to: Vector3) -> Basis:
	var y := (to - from).normalized(); var x := r - l; x = (x - y * x.dot(y)).normalized(); return Basis(x, y, x.cross(y))

## Hangs the parts back on their points.
func _hang(b: Body) -> void:
	var p := b.p; var R := b.R; var sh := (p[SL] + p[SR]) * 0.5; var hp := (p[HL] + p[HR]) * 0.5; var U := _mid_frame(p[SL], p[SR], p[UP], sh)
	if not U.is_finite() or absf(U.determinant()) < 0.5: return
	var az: float = R.get("aimz", 0.0); if az: U = U * Basis(Vector3.RIGHT, -atan2(az, float(R.aim) - WAIST)) # shoulders ahead of the spine
	b.torso.global_transform = Transform3D(U, sh - U * Vector3(0, R.aim, az))
	if b.lower: var L := _mid_frame(p[HL], p[HR], hp, p[LO]); if L.is_finite() and absf(L.determinant()) > 0.5: b.lower.global_transform = Transform3D(L, hp + L.y * 0.04)
	if b.head: b.head.global_transform = b.torso.global_transform * Transform3D(Basis(Vector3.RIGHT, clampf(b.nod * 1.15, -0.4, 1.2)) * b.head0.basis.slerp(Basis(), clampf(b.t * 3.0, 0.0, 1.0)), b.head0.origin)
	for e: Array in b.bones: # turned by the shortest way, so nothing spins about its own axis
		var n: MeshInstance3D = e[0]; var d := (p[e[2]] - p[e[1]]).normalized(); var B := n.global_basis; var was := -B.y
		if d.length_squared() < 0.5: continue
		if was.dot(d) > -0.999 and was.dot(d) < 0.999999: B = Basis(Quaternion(was, d)) * B
		n.global_transform = Transform3D(B.orthonormalized(), p[e[1]])
	for i in b.pads.size(): b.pads[i].global_transform = Transform3D(b.torso.global_basis.orthonormalized() * RobotRig.lie((b.torso.global_basis.inverse() * (p[EL + i] - p[SL + i])).normalized()), p[SL + i])
	for e: Array in b.feet: # the long bone hangs as it did, but never through the floor
		if b.no(e[3]) or b.gt[AL + int(e[3])] != 1: continue
		var m: MeshInstance3D = e[0]; var X: Transform3D = (e[1] as Node3D).global_transform * (e[2] as Transform3D); var n := b.gn[AL + int(e[3])]; var d := -X.basis.y; var M: float = R.meta; var least := (0.055 - (X.origin - b.g[AL + int(e[3])]).dot(n)) / M
		if d.dot(n) < least:
			least = clampf(least, -1.0, 1.0); var flat := d - n * d.dot(n); if flat.length() < 0.05: flat = b.root.basis.z; flat -= n * flat.dot(n)
			var to := flat.normalized() * sqrt(1.0 - least * least) + n * least; if d.dot(to) > -0.999 and d.dot(to) < 0.999999: X.basis = Basis(Quaternion(d.normalized(), to.normalized())) * X.basis
		m.global_transform = X.orthonormalized()

func _dress(b: Body) -> void:
	var out := clampf(1.0 - (b.life - b.t) / 0.9, 0.0, 1.0)
	for m: MeshInstance3D in b.skin: m.set_instance_shader_parameter("soot", b.soot); m.set_instance_shader_parameter("heat", b.heat if m in b.torn else 0.0); m.set_instance_shader_parameter("gone", out)

# ---------------------------------------------------------------- the small things that come out of it

func _leaks(b: Body, dt: float) -> void:
	var up := b.up; var T := b.torso.global_transform; var over := b.life - b.t < 1.2; b.spark -= dt; b.arc -= dt
	match b.how:
		"head":
			var neck := T * (_nape(b) + Vector3(0, 0.01, 0)); var out := (T.basis * Vector3(0, 1.0, -0.9 if b.stem else 0.0)).normalized()
			if b.t > 0.06 and b.arc <= 0.0 and not over: b.arc = randf_range(0.03, 0.09) if b.t < 2.2 else randf_range(0.15, 0.9); for k in (2 if b.t < 2.2 else 1): arc(neck, (out + _soft(0.7)).normalized(), randf_range(0.16, 0.42), ARC); if randf() < 0.5: fx.light(neck + out * 0.2, ARC, 0.9, 3.0, 0.05)
			if b.t > 0.2 and b.spark <= 0.0 and not over: b.spark = randf_range(0.18, 0.4) if b.t < 2.4 else randf_range(0.6, 1.6); spit(neck, (out + up * 0.3).normalized(), Color("ffd9a0"))
			if b.t > 0.1: plume(b, neck, up, 0.55 if b.t < 5.0 else 0.35, false)
		"core", "burst":
			if b.t < FUSE:
				var at := T * _heart(b); var F := -T.basis.z; if b.spark <= 0.0: b.spark = 0.035; spit(at + F * 0.06 + _soft(0.05), (F + _soft(0.7)).normalized(), Color("ffc070")); fx.light(at + F * 0.35, HOT, 0.4 + b.heat * 0.5, 2.4, 0.06)
			else:
				var at := T * (_heart(b) + Vector3(0, -0.02, 0.05)); plume(b, at, up, 1.0 if b.t < 3.4 else 0.75, b.t < 3.6)
				if b.lower: var c := b.lower.global_transform * Vector3(0, WAIST - 0.02, 0); plume(b.lower, c, up, 0.55, b.t < 2.4); if b.arc <= 0.0 and not over: b.arc = randf_range(0.2, 0.9); arc(c if randf() < 0.6 else at, (up + _soft(0.8)).normalized(), randf_range(0.12, 0.30), HOT if randf() < 0.6 else ARC)
				if b.spark <= 0.0 and not over: b.spark = randf_range(0.25, 1.1); spit(at, (up + _soft(0.6)).normalized(), HOT); fx.light(at, HOT, 1.4, 3.0, 0.09)
		_:
			if b.short >= 0 and b.spark <= 0.0 and not over: b.spark = randf_range(0.10, 0.35) if b.t < 2.2 else randf_range(0.5, 1.5); var k := b.p[KL + b.short]; var d := (k - b.p[HL + b.short]).normalized(); spit(k, d, HOT); if randf() < 0.6: arc(k, (d + _soft(0.6)).normalized(), randf_range(0.10, 0.26), ARC)
			if b.t > 0.4: plume(b, b.p[KL + b.short] if b.short >= 0 else T * Vector3(0, 0.30, 0.12), up, 0.45, false)

func _soft(k: float) -> Vector3: return Vector3(randfn(0, k), randfn(0, k), randfn(0, k))

## Called while a robot crawls: what trails behind it.
func limp(r: Robot, dt: float) -> void: # the stump that spits next: any of those there are
	if r.lost < 0:
		var t_: float = r.get_meta("spit", 0.0) - dt; r.set_meta("spit", t_ if t_ > 0.0 else randf_range(0.12, 0.9)); if t_ > 0.0 or not r.rig.visible: return
		var l := []; if r.limp >= 0: l.append([r.rig.stump(r.limp), -r.up])
		for i in r.arm_code(): l.append([r.rig.arms[i][1].global_position, -(r.rig.arms[i][0] as Node3D).global_basis.y])
		if l.is_empty(): return
		var e: Array = l.pick_random(); spit(e[0], ((e[1] as Vector3).normalized() + _soft(0.5)).normalized(), HOT); if randf() < 0.6: arc(e[0], ((e[1] as Vector3).normalized() + _soft(0.7)).normalized(), randf_range(0.10, 0.30), ARC); if randf() < 0.35: fx.light(e[0], ARC, 1.2, 2.6, 0.05)
		if randf() < 0.5: puff(e[0], r.up, Color(0.36, 0.34, 0.33, 0.55), 0.16, false)
		return
	var up := r.up; var i := maxi(r.lost, 0); var knee := r.rig.stump(i) if r.rig.visible else r.global_position + r.aim_basis * Vector3(i * 0.36 - 0.18, 0.12, 0.85); var back := r.aim_basis.z; var t: float = r.get_meta("spit", 0.0) - dt
	if t <= 0.0: t = randf_range(0.05, 0.28) if r.velocity.length() > 0.5 else randf_range(0.2, 0.8); spit(knee, (back + up * 0.5 + _soft(0.4)).normalized(), HOT); if randf() < 0.65: arc(knee, (back * 0.6 + up * 0.4 + _soft(0.7)).normalized(), randf_range(0.12, 0.34), ARC); if randf() < 0.3: fx.light(knee, ARC, 1.4, 3.0, 0.05)
	r.set_meta("spit", t); plume(r, r.global_position + back * 0.42 + up * 0.36, up, 0.62, false)

# ---------------------------------------------------------------- pools

var _shard: MultiMesh
var _sp: Array = []          # {p, v, b, a, s, t, h heat, z size, g ground, n its normal, still}
var _spi := 0
var _busy := PackedInt32Array(); var _doze := PackedInt32Array(); var _wake := INF # which of them fly, glow or fade, which only lie there, and when the first of those is due again
const SHARDS := 96
var _arcs: Array = []
var _ai := 0
var _flare: MeshInstance3D
var _flaret := 0.0
var _flareb := Basis()

func _pools() -> void:
	_shard = MultiMesh.new(); _shard.transform_format = MultiMesh.TRANSFORM_3D; _shard.use_custom_data = true; var bx := PrismMesh.new(); bx.size = Vector3(1.0, 0.8, 0.16); bx.left_to_right = 0.3; _shard.mesh = bx; _shard.instance_count = SHARDS
	var mm := MultiMeshInstance3D.new(); mm.multimesh = _shard; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/shard.gdshader"); mm.material_override = sm; mm.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0); mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mm)
	for i in SHARDS: _sp.append({t = 0.0}); _shard.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -900, 0)))
	var r := RandomNumberGenerator.new(); r.seed = 5; var kinds := []
	for k in 4: kinds.append(_bolt(r))
	for i in 18: _arcs.append({n = _mi(kinds[i % 4], Fx.mat(0)), t = 0.0})
	var fm := QuadMesh.new(); fm.size = Vector2(2, 2); var m := ShaderMaterial.new(); m.shader = load("res://shaders/flare.gdshader"); _flare = _mi(fm, m)

func _mi(m: Mesh, k: Material) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.material_override = k; n.visible = false; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n

## A crooked strip a metre long, seen from every side.
static func _bolt(r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pts := [Vector3.ZERO]; for i in 7: pts.append(Vector3(r.randfn(0, 0.085), (i + 1) / 7.0, r.randfn(0, 0.085)))
	var fork := [pts[3], pts[3] + Vector3(0.12, 0.10, 0.06), pts[3] + Vector3(0.14, 0.26, -0.04)]
	for l: Array in [pts, fork]:
		for i in l.size() - 1:
			var a: Vector3 = l[i]; var c: Vector3 = l[i + 1]; var w := 0.020 * (1.0 - i / float(l.size()) * 0.7)
			for x: Vector3 in [Vector3.RIGHT, Vector3.BACK]: for v: Vector3 in [a - x * w, a + x * w, c + x * w, a - x * w, c + x * w, c - x * w]: st.add_vertex(v)
	return st.commit()

## An electric arc from p along d.
func arc(p: Vector3, d: Vector3, len_: float, c: Color) -> void:
	if not p.is_finite() or not d.is_finite() or d.length_squared() < 0.5: return
	_ai = (_ai + 1) % _arcs.size(); var e: Dictionary = _arcs[_ai]; e.t = randf_range(0.04, 0.09); e.n.visible = true; e.n.transform = Transform3D(Arena.frame(Vector3.ZERO, d, randf() * TAU).basis.orthonormalized() * Basis.from_scale(Vector3(maxf(len_, 0.25), len_, maxf(len_, 0.25))), p); e.n.set_instance_shader_parameter("tint", c)

## A few sparks that fall. Small, for a short in a cable.
func spit(p: Vector3, d: Vector3, c: Color) -> void:
	if not p.is_finite() or not d.is_finite(): return
	fx.cloud.shower(p, d, 8, 6.5, 0.55, 0.65, c, arena.gravity_at(p) * 0.5, 0.9, 0.005)

func burst(p: Vector3, d: Vector3, c: Color, spread := 55.0) -> void:
	if not p.is_finite() or not d.is_finite(): return
	fx.cloud.shower(p, d, 34, 14.0, clampf(spread / 90.0, 0.2, 1.0), 0.8, c, arena.gravity_at(p) * 0.5, 1.2, 0.007)

## One round of puffs, in fire or in dust.
func puff(p: Vector3, up: Vector3, c: Color, size: float, burning: bool) -> void:
	if not p.is_finite(): return
	if burning: fx.cloud.puff(p, up * 0.8, 0.0, size * 1.9, 0.75, Color(0.30, 0.27, 0.25, 0.9), Cloud.FIRE, up * 0.6, 2.0)
	for i in 5: fx.cloud.puff(p + _soft(0.12 * size), up * randf_range(0.4, 1.2) + _soft(0.9), 0.25 * size, randf_range(1.0, 1.7) * size, randf_range(0.8, 1.5), c, Cloud.SMOKE, up * 0.2, 2.6)

func thud(p: Vector3, up: Vector3, k: float) -> void:
	if not p.is_finite(): return
	puff(p, up, Color(0.52, 0.47, 0.40, 0.40 * k) if arena.kind != "halls" else Color(0.45, 0.46, 0.46, 0.25 * k), 0.45 + 0.45 * k, false); Sfx.play("land", p, -15.0 + 6.0 * k, 0.8); Sfx.play("clang", p, -20.0 + 6.0 * k, 0.55)

## What a foot that slides kicks up: a low fan of dust, thrown the way it was going.
func scuff(p: Vector3, up: Vector3, v: Vector3, k: float) -> void:
	if not p.is_finite() or not v.is_finite(): return
	var c := Color(0.52, 0.47, 0.40, 0.34 * k) if arena.kind not in ["halls", "stack"] else Color(0.45, 0.46, 0.46, 0.20 * k)
	for i in 4: fx.cloud.puff(p + _soft(0.10) + up * 0.05, v * randf_range(0.20, 0.45) + up * randf_range(0.2, 0.7) + _soft(0.5), 0.12, randf_range(0.5, 0.9) * k, randf_range(0.4, 0.8), c, Cloud.SMOKE, up * 0.1, 3.5)

## Smoke that keeps rising from `who` for as long as somebody asks for it.
var _plumes := {}
func plume(who: Object, p: Vector3, up: Vector3, k: float, burning: bool) -> void:
	if not p.is_finite(): return
	var id := who.get_instance_id(); if float(_plumes.get(id, 0.0)) > _clock: return
	_plumes[id] = _clock + 0.13; if _plumes.size() > 40: _plumes.clear()
	var v := up * randf_range(0.8, 1.3) + _soft(0.12); fx.cloud.puff(p + _soft(0.05), v, 0.16 * k, randf_range(0.9, 1.5) * k, randf_range(1.6, 2.6), Color(0.24, 0.23, 0.225, 0.50), Cloud.EMBER if burning else Cloud.SMOKE, up * 0.35 + arena.wind(p) * 0.4, 0.7)
	if burning: fx.cloud.puff(p + _soft(0.06), up * randf_range(0.5, 1.1), 0.0, randf_range(0.34, 0.62) * k, randf_range(0.35, 0.6), Color(0.2, 0.18, 0.17, 0.75), Cloud.FIRE, up * 1.4, 1.0)

func shards(p: Vector3, v: Vector3, n: int, heat: float, wild: float, big := 1.0) -> void:
	if not p.is_finite() or not v.is_finite(): return
	var g := arena.gravity_at(p); var up := -g.normalized() if g.length() > 0.1 else Vector3.UP; var h := _ray(p, p - up * 5.0)
	for i in n:
		_spi = (_spi + 1) % SHARDS; var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(); var e: Dictionary = _sp[_spi]
		var q := _doze.find(_spi); if q >= 0: _doze.remove_at(q)
		if not _busy.has(_spi): _busy.append(_spi)
		e.p = p + d * 0.08; e.v = v + d * wild * randf_range(0.4, 1.0) + up * randf() * 1.5; e.b = Basis(d, randf() * TAU); e.a = d; e.s = randf_range(8, 24); e.t = randf_range(5.0, 7.0); e.h = heat * randf_range(0.5, 1.0); e.z = randf_range(0.012, 0.046) * big; e.d = randf(); e.g = h.position if h else p - up * 50.0; e.n = h.normal if h else up; e.still = false; e.k = g; _shard.set_instance_custom_data(_spi, Color(e.h * e.h, e.d, 0, 0))

## The plasma flash itself: a blue-white star with an orange fringe, always facing you.
func flare(p: Vector3, _n: Vector3) -> void: _flare.position = p; _flaret = 0.26; _flare.visible = true

var _clock := 0.0
func _process(dt: float) -> void:
	_clock += dt; _acc = minf(_acc + dt, TICK * 4.0)
	while _acc >= TICK:
		_acc -= TICK; _tick += 1
		for b in bodies: _step(b)
	for i in range(bodies.size() - 1, -1, -1):
		var b := bodies[i]
		if b.t >= b.life: _drop(b); bodies.remove_at(i); continue
		if not b.still: _hang(b)
		if not b.still or b.heat > 0.0 or b.life - b.t < 1.0: _dress(b)
		_leaks(b, dt)
	for i in range(loose.size() - 1, -1, -1): _fly(loose[i], dt); if loose[i].t <= 0.0: loose[i].n.queue_free(); loose.remove_at(i)
	if _clock >= _wake: # one of those that lie about cold has come to its last half second
		_wake = INF
		for k in range(_doze.size() - 1, -1, -1):
			var e: Dictionary = _sp[_doze[k]]; if float(e.end) - _clock < 0.5: e.t = float(e.end) - _clock + dt; _busy.append(_doze[k]); _doze.remove_at(k)
			else: _wake = minf(_wake, float(e.end) - 0.5)
	for k in range(_busy.size() - 1, -1, -1):
		var i := _busy[k]; var e: Dictionary = _sp[i]; e.t -= dt
		if e.t <= 0.0: _shard.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -900, 0))); _busy.remove_at(k); continue
		var going: bool = not e.still or e.t < 0.5
		if not going and e.h <= 0.0: e.end = _clock + float(e.t); _wake = minf(_wake, e.end - 0.5); _doze.append(i); _busy.remove_at(k); continue # lies there, cold: nobody has to look at it until it goes
		if not e.still:
			e.v += e.k * dt; e.p += e.v * dt; e.b = Basis(e.a, e.s * dt) * (e.b as Basis)
			if (e.p - e.g).dot(e.n) < 0.012 and e.v.dot(e.n) < 0.0:
				if e.v.length() > 2.2: e.v = (e.v as Vector3).bounce(e.n) * 0.34; e.s *= 0.5
				else: e.still = true; e.p -= e.n * ((e.p - e.g).dot(e.n) - 0.006); e.b = Arena.frame(Vector3.ZERO, e.n, e.s).basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2)
		if e.h > 0.0: e.h = maxf(0.0, e.h - dt * 0.55); _shard.set_instance_custom_data(i, Color(e.h * e.h, e.d, 0, 0))
		if going: _shard.set_instance_transform(i, Transform3D((e.b as Basis).scaled_local(Vector3.ONE * e.z * minf(1.0, e.t * 2.0)), e.p))
	for e: Dictionary in _arcs: if e.t > 0.0: e.t -= dt; if e.t <= 0.0: e.n.visible = false
	if _flaret > 0.0: _flaret -= dt; _flare.set_instance_shader_parameter("age", 1.0 - maxf(0.0, _flaret) / 0.26); if _flaret <= 0.0: _flare.visible = false
var _acc := 0.0

func _fly(w: Dictionary, dt: float) -> void:
	w.t -= dt; var n: MeshInstance3D = w.n; dt = minf(dt, 0.04)
	if w.has("heat") and w.heat > 0.0: w.heat = maxf(0.0, w.heat - dt * 0.5); n.set_instance_shader_parameter("heat", w.heat)
	if w.t < 0.8: n.set_instance_shader_parameter("gone", 1.0 - w.t / 0.8)
	if w.s <= 0.0: return
	if w.has("trail") and w.trail > 0.0: w.trail -= dt; if randf() < dt * 16.0: spit(n.global_position, -(w.v as Vector3).normalized(), HOT)
	var c: Vector3 = w.get("mid", Vector3.ZERO); var at := n.global_transform * c; var g := arena.gravity_at(at); var v: Vector3 = w.v + g * dt; var r: float = w.r
	var h := _ray(at - v * dt * 0.5, at + v * dt + v.normalized() * r)
	if h:
		if w.has("pop") and v.length() > 3.0: Sfx.play("boing", at, -8.0, 1.5)
		elif v.length() > 3.0: Sfx.play("clang", at, -14.0, 1.1)
		at = h.position + h.normal * r; v = v.bounce(h.normal) * (0.62 if w.has("pop") else 0.36); w.s *= 0.55
		if w.has("long"): w.flat = h.normal
		if v.length() < 1.1 and (not w.has("long") or absf(n.global_basis.z.dot(h.normal)) < 0.03): w.s = 0.0; v = Vector3.ZERO
	else: at += v * dt
	w.v = v; var B := Basis(w.a, w.s * dt) * n.global_basis
	if w.has("flat"): var to := B.z.slide(w.flat).normalized(); var turn := B.z.angle_to(to); if turn > 0.005 and turn < 1.5: B = Basis(B.z.cross(to).normalized(), turn * minf(1.0, dt * 14.0)) * B
	n.global_transform = Transform3D(B.orthonormalized(), at - B * c)
