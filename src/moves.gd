class_name Moves extends RefCounted
## How a robot looks while it fights hand to hand: where the weapon is, which way the shoulders turn, how deep the knees go. RobotRig asks for it
## every frame and bends the arms to fit. Purely for show: what a blow does is in duel.gd.

## Along the handle, from the middle of the weapon: at rest the right hand holds it up by the head and the left down by the pommel, wide apart.
## For a blow the right one slides down to the left, as with any big hammer. [right, left]
const WIDE := [-0.52, 0.08]; const CLOSE := [-0.14, 0.13]
const NEAR := {"xeno_hammer": -0.475} # where the bone of the head begins sooner
## A sword has room for both hands on its grip and nowhere else.
const GRIP := {"sword": [-0.055, 0.145], "xeno_sword": [-0.085, 0.145]}
## Where the middle of a handle runs that isn't straight: [z, y], from the front.
const BENT := {"xeno_hammer": [[-0.545, 0.0170], [-0.459, 0.0320], [-0.3725, 0.0405], [-0.286, 0.0440], [-0.200, 0.0415], [-0.114, 0.0325], [-0.027, 0.0150], [0.059, -0.0050], [0.145, -0.0265]], "xeno_sword": [[-0.2, 0.007], [0.2, 0.007]]}

## A pose: where the weapon's middle is (from the middle of the shoulders), which way the handle points, which way its striking face looks,
## then how far the shoulders turn (left is positive), how far the back bends forward, how far the knees go down and how far the hips go forward,
## and last how wide the hands are apart.
static func hold(right: Vector3, left: Vector3, face: Vector3, turn: float, bend_: float, knees: float, fwd: float) -> Array: # held wide: goes by where the hands are
	var d := (right - left).normalized(); return [right + d * float(WIDE[0]), d, face, turn, bend_, knees, fwd, 1.0]
static var CARRY := hold(Vector3(0.27, -0.25, -0.30), Vector3(-0.23, -0.55, -0.27), Vector3(-0.5, 0.85, 0.0), -0.08, 0.04, 0.0, 0.0) # across the body, nobody about
static var READY := hold(Vector3(0.27, -0.17, -0.37), Vector3(-0.20, -0.46, -0.31), Vector3(-0.5, 0.85, -0.2), -0.18, 0.12, 0.07, 0.0)
const COCK := [Vector3(0.10, 0.17, -0.08), Vector3(0.16, 0.58, 0.80), Vector3(0.0, 0.80, -0.58), -0.34, -0.10, 0.07, -0.05, 0.0]       # wound up over the head
static var ON_GUARD := hold(Vector3(0.30, -0.03, -0.42), Vector3(-0.28, -0.17, -0.40), Vector3(0.0, -0.2, -1.0), -0.04, 0.14, 0.09, 0.0)
static var PUSHED := hold(Vector3(0.28, -0.03, -0.27), Vector3(-0.27, -0.15, -0.26), Vector3(0.0, -0.2, -1.0), -0.12, -0.06, 0.13, -0.09)
static var FLUNG := hold(Vector3(0.14, 0.14, -0.50), Vector3(-0.28, -0.14, -0.36), Vector3(-0.4, 0.6, -0.6), 0.55, -0.06, 0.03, 0.10)   # the parry: swept out and up
const DAZED := [Vector3(0.36, -0.30, 0.02), Vector3(0.66, -0.40, 0.63), Vector3(0.4, 0.9, 0.0), -0.52, -0.26, 0.17, -0.12]
static var HURT := hold(Vector3(0.26, -0.30, -0.24), Vector3(-0.22, -0.52, -0.20), Vector3(-0.5, 0.85, 0.0), -0.26, 0.22, 0.10, -0.08)
static var BALL := hold(Vector3(0.30, -0.34, -0.20), Vector3(-0.30, -0.34, -0.20), Vector3(0.0, 0.0, 1.0), 0.0, 1.15, 0.50, -0.30)   # rolled up, the weapon along the line it rolls about
static var THROWN := hold(Vector3(0.26, 0.02, -0.26), Vector3(-0.18, -0.28, -0.24), Vector3(-0.3, 0.2, -1.0), -0.34, -0.08, 0.04, -0.04)   # its own blow bounced off

## What each blow goes through: [when, pose]. 0 it begins, 1 it lands, 2 it is over. rest: where it starts from and comes back to.
static func blows(rest: Array) -> Dictionary: return {
	Duel.SLASH: [[0.0, rest], [0.52, [Vector3(0.27, -0.12, -0.10), Vector3(0.80, 0.34, 0.50), Vector3(0.50, 0.0, -0.86), -0.86, 0.02, 0.07, -0.05]],
		[1.0, [Vector3(0.05, -0.17, -0.48), Vector3(0.16, 0.02, -0.98), Vector3(-1.0, 0.0, -0.1), 0.16, 0.20, 0.10, 0.10]],
		[1.32, [Vector3(-0.17, -0.20, -0.30), Vector3(-0.92, -0.06, -0.24), Vector3(-0.2, 0.0, 1.0), 0.74, 0.22, 0.11, 0.09]], [1.55, [Vector3(-0.17, -0.20, -0.30), Vector3(-0.90, 0.10, -0.20), Vector3(-0.2, 0.0, 1.0), 0.70, 0.18, 0.09, 0.05]], [2.0, rest]],
	Duel.BACKSLASH: [[0.0, rest], [0.50, [Vector3(-0.17, -0.12, -0.24), Vector3(-0.86, 0.36, 0.34), Vector3(-0.4, 0.0, -0.9), 0.80, 0.04, 0.07, -0.04]],
		[1.0, [Vector3(0.06, -0.17, -0.48), Vector3(-0.08, 0.0, -1.0), Vector3(1.0, 0.0, -0.1), 0.02, 0.20, 0.10, 0.10]],
		[1.32, [Vector3(0.30, -0.20, -0.26), Vector3(0.93, -0.04, -0.20), Vector3(0.2, 0.0, 1.0), -0.70, 0.20, 0.11, 0.08]], [1.55, [Vector3(0.30, -0.20, -0.24), Vector3(0.90, 0.16, -0.10), Vector3(0.2, 0.0, 1.0), -0.64, 0.16, 0.09, 0.04]], [2.0, rest]],
	Duel.SMASH: [[0.0, rest], [0.60, COCK], [1.0, [Vector3(0.04, -0.13, -0.47), Vector3(0.0, 0.10, -1.0), Vector3(0.0, -1.0, -0.1), 0.16, 0.30, 0.12, 0.14]],
		[1.22, [Vector3(0.02, -0.40, -0.36), Vector3(0.0, -0.62, -0.78), Vector3(0.0, -0.78, 0.62), 0.24, 0.52, 0.20, 0.14]], [1.50, [Vector3(0.02, -0.40, -0.34), Vector3(0.05, -0.52, -0.84), Vector3(0.0, -0.84, 0.52), 0.20, 0.44, 0.17, 0.10]], [2.0, rest]],
	Duel.HEAVY: [[0.0, COCK], [1.0, [Vector3(0.04, -0.13, -0.47), Vector3(0.0, 0.10, -1.0), Vector3(0.0, -1.0, -0.1), 0.16, 0.34, 0.14, 0.16]],
		[1.18, [Vector3(0.02, -0.41, -0.36), Vector3(0.0, -0.68, -0.73), Vector3(0.0, -0.73, 0.68), 0.26, 0.62, 0.25, 0.16]], [1.55, [Vector3(0.02, -0.40, -0.34), Vector3(0.05, -0.60, -0.80), Vector3(0.0, -0.80, 0.60), 0.22, 0.52, 0.21, 0.12]], [2.0, rest]],
	Duel.SWEEP: [[0.0, rest], [0.55, [Vector3(0.27, -0.33, -0.10), Vector3(0.88, -0.22, 0.42), Vector3(0.50, 0.0, -0.86), -0.90, 0.38, 0.27, -0.06]], # down on its haunches, and round just over the ground
		[1.0, [Vector3(0.05, -0.43, -0.43), Vector3(0.14, -0.62, -0.77), Vector3(-1.0, 0.0, -0.1), 0.14, 0.54, 0.33, 0.12]],
		[1.30, [Vector3(-0.18, -0.42, -0.28), Vector3(-0.90, -0.38, -0.22), Vector3(-0.2, 0.0, 1.0), 0.84, 0.50, 0.30, 0.10]], [1.60, [Vector3(-0.18, -0.40, -0.28), Vector3(-0.90, -0.24, -0.20), Vector3(-0.2, 0.0, 1.0), 0.76, 0.40, 0.24, 0.05]], [2.0, rest]],
	Duel.RIPOSTE: [[0.0, rest], [0.55, [Vector3(0.30, -0.27, -0.03), Vector3(0.62, -0.34, 0.70), Vector3(0.3, -0.8, -0.5), -0.98, 0.26, 0.24, -0.08]], # low, round and up: off the tee
		[0.84, [Vector3(0.10, -0.36, -0.40), Vector3(0.22, -0.72, -0.66), Vector3(-0.5, 0.5, -0.7), -0.10, 0.34, 0.20, 0.10]],
		[1.0, [Vector3(0.02, -0.22, -0.48), Vector3(-0.12, 0.12, -0.98), Vector3(-0.35, 0.92, 0.15), 0.32, 0.06, 0.08, 0.18]],
		[1.24, [Vector3(-0.12, 0.10, -0.24), Vector3(-0.46, 0.84, 0.28), Vector3(-0.3, 0.2, 0.93), 0.92, -0.18, 0.0, 0.10]], [1.70, [Vector3(-0.12, 0.12, -0.20), Vector3(-0.48, 0.70, 0.52), Vector3(-0.3, 0.4, 0.86), 0.90, -0.14, 0.02, 0.06]], [2.0, rest]],
}

## A sword is carried and swung another way: both hands low on it, the point up, and it never comes down as far, being half as long again.
static func _sword() -> Dictionary:
	var ready := [Vector3(0.07, -0.40, -0.37), Vector3(-0.16, 0.60, -0.78), Vector3(0.0, -0.8, -0.6), -0.20, 0.12, 0.08, 0.02]; var cock := [Vector3(0.08, 0.15, -0.10), Vector3(0.18, 0.66, 0.73), Vector3(0.0, 0.73, -0.66), -0.32, -0.10, 0.07, -0.05]
	var b := blows(ready); b[Duel.SMASH] = [[0.0, ready], [0.60, cock], [1.0, [Vector3(0.03, -0.12, -0.48), Vector3(0.0, 0.14, -1.0), Vector3(0.0, -1.0, -0.1), 0.14, 0.24, 0.12, 0.14]],
		[1.22, [Vector3(0.0, -0.36, -0.40), Vector3(-0.05, -0.36, -0.93), Vector3(0.0, -0.93, 0.36), 0.22, 0.34, 0.18, 0.14]], [1.50, [Vector3(0.0, -0.37, -0.38), Vector3(-0.06, -0.28, -0.96), Vector3(0.0, -0.96, 0.28), 0.18, 0.28, 0.15, 0.10]], [2.0, ready]]
	b[Duel.HEAVY] = [[0.0, cock], [1.0, [Vector3(0.06, -0.14, -0.47), Vector3(0.10, 0.12, -1.0), Vector3(-0.35, -0.95, -0.1), 0.18, 0.28, 0.14, 0.16]], # down across the body, from the right shoulder to the left knee
		[1.18, [Vector3(-0.14, -0.36, -0.34), Vector3(-0.62, -0.34, -0.72), Vector3(-0.6, -0.4, 0.68), 0.52, 0.42, 0.22, 0.16]], [1.55, [Vector3(-0.15, -0.36, -0.32), Vector3(-0.66, -0.26, -0.70), Vector3(-0.6, -0.4, 0.66), 0.48, 0.34, 0.19, 0.12]], [2.0, ready]]
	return {carry = [Vector3(0.13, -0.43, -0.30), Vector3(-0.42, 0.86, -0.28), Vector3(-0.2, -0.2, -1.0), -0.10, 0.03, 0.0, 0.0], ready = ready, cock = cock, blows = b,
		guard = [Vector3(0.25, -0.12, -0.42), Vector3(-0.88, 0.44, -0.16), Vector3(0.0, 0.0, -1.0), -0.10, 0.14, 0.09, 0.0], pushed = [Vector3(0.23, -0.12, -0.27), Vector3(-0.84, 0.52, -0.06), Vector3(0.0, 0.0, -1.0), -0.16, -0.06, 0.13, -0.09],
		flung = [Vector3(0.12, 0.02, -0.48), Vector3(0.62, 0.74, -0.26), Vector3(0.5, -0.5, -0.7), 0.42, -0.06, 0.03, 0.10], hurt = [Vector3(0.12, -0.50, -0.24), Vector3(-0.34, 0.20, -0.92), Vector3(0.0, -0.9, -0.2), -0.26, 0.22, 0.10, -0.08],
		thrown = [Vector3(0.17, -0.06, -0.22), Vector3(0.36, 0.88, 0.30), Vector3(0.0, 0.3, -0.95), -0.34, -0.08, 0.04, -0.04]}
static var WAYS := {"sword": _sword(), "": {carry = CARRY, ready = READY, cock = COCK, guard = ON_GUARD, pushed = PUSHED, flung = FLUNG, hurt = HURT, thrown = THROWN, blows = blows(READY)}}
static func way(id: String) -> Dictionary: return WAYS["sword" if id == "sword" else ""]

var X := Transform3D(Basis(), Vector3(0.13, -0.33, -0.30)) # the weapon, in the space of the arms
var twist := 0.0
var bend := 0.0
var sink := 0.0
var step := 0.0
var free := 0.0            # how far the left hand has let go
var tuck := 0.0            # how far it is rolled up
var roll := Basis()        # and how far round
var heat := 0.0            # 1 while it means business: the weapon comes up and the knees bend
var wide := 1.0            # how far the hands are apart
var _q := Quaternion()
var _p := Vector3(0.13, -0.33, -0.30)

static func turned(d: Vector3, f: Vector3) -> Quaternion: # handle along -z, striking face along y
	var z := -d.normalized(); var y := f - z * f.dot(z); y = y.normalized() if y.length() > 0.05 else Vector3.UP.cross(z).normalized(); return Basis(y.cross(z), y, z).orthonormalized().get_rotation_quaternion()

## The pose at k along a blow, and its quaternion.
static func along(keys: Array, k: float) -> Array:
	var i := 1; while i < keys.size() - 1 and k > float(keys[i][0]): i += 1
	var a: Array = keys[i - 1]; var b: Array = keys[i]; var u := clampf((k - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	u = u * u if float(b[0]) == 1.0 else (1.0 - (1.0 - u) * (1.0 - u) if float(b[0]) < 1.0 or float(a[0]) == 1.0 else u * u * (3.0 - 2.0 * u)) # gathers speed until it lands
	return mix(a[1], b[1], u)

static func mix(a: Array, b: Array, u: float) -> Array:
	var qa := turned(a[1], a[2]); var qb := turned(b[1], b[2]); if qa.dot(qb) < 0.0: qb = -qb
	return [(a[0] as Vector3).lerp(b[0], u), qa.slerp(qb, u), lerpf(a[3], b[3], u), lerpf(a[4], b[4], u), lerpf(a[5], b[5], u), lerpf(a[6], b[6], u), lerpf(_apart(a), _apart(b), u)]
static func _apart(a: Array) -> float: return a[7] if a.size() > 7 else 0.0

var _up := 9.0             # seconds since the guard was up
## d: the robot's duel. easy: nobody about. fwd: which way ahead is, in the world, for the roll.
func step_on(dt: float, d: Duel, easy: bool, run: float, to_local: Basis) -> void:
	var a := d.act; var t := d.t; var W := way(d.r.bat()); var got: Array; var fast := 30.0; var want_free := 0.0; var want_tuck := 0.0
	_up = 0.0 if a in [Duel.GUARD, Duel.BLOCK, Duel.PARRY] else _up + dt
	heat = move_toward(heat, 1.0 if a != Duel.IDLE or d.foe != null or not easy else 0.0, dt * (9.0 if a != Duel.IDLE else 2.2))
	match a:
		Duel.WIND: var k := clampf(d.r.wind * 1.25 + 0.12, 0.0, 1.0); got = mix(W.ready, W.cock, 1.0 - (1.0 - k) * (1.0 - k)); if d.r.wind >= 1.0: got[0] += Vector3(randfn(0, 0.004), randfn(0, 0.004), 0)
		Duel.GUARD: got = mix(W.ready, W.guard, 1.0); fast = 42.0
		Duel.BLOCK: got = mix(W.pushed, W.guard, smoothstep(0.05, 0.22, t)); fast = 60.0
		Duel.PARRY: got = mix(W.guard, W.flung, smoothstep(0.0, 0.07, t)) if t < 0.14 else mix(W.flung, W.ready, smoothstep(0.14, 0.32, t)); fast = 60.0
		Duel.CLASH: got = mix(W.thrown, W.ready, smoothstep(0.12, 0.40, t)); fast = 40.0
		Duel.FLINCH: got = mix(W.hurt, W.ready, smoothstep(0.10, 0.34, t)); fast = 34.0
		Duel.TRIP: got = mix(W.hurt, W.ready, smoothstep(0.70, 1.0, t)); fast = 20.0
		Duel.REEL: got = mix(DAZED, DAZED, 0.0); var w := sin(t * 7.0) * 0.10; got[2] += w; got[3] += 0.12 * sin(t * 4.6 + 1.0); want_free = 1.0; fast = 13.0
		Duel.DODGE:
			var len_: float = d.rolls().t; got = mix(W.ready, BALL, 1.0); want_tuck = 1.0 if t < len_ * 0.72 else 0.0; fast = 26.0
			var v := to_local * d.way; v.y = 0.0; v = v.normalized() if v.length() > 0.1 else Vector3.FORWARD
			var ax := Vector3.UP.cross(v).normalized(); roll = Basis(ax, TAU * smoothstep(0.04, 0.86, t / len_)); var lie := ax if ax.x > 0.0 or (absf(ax.x) < 0.3 and ax.z < 0.0) else -ax
			got[1] = turned(Basis(Vector3.RIGHT, bend + 0.3) * lie, Vector3.UP); got[0] = Vector3(0.0, -0.34, -0.20) - lie * 0.16
		Duel.IDLE: got = mix(W.carry, W.ready, smoothstep(0.0, 1.0, heat)); fast = 14.0 if _up > 0.35 else 32.0 # a guard comes down as fast as it went up
		_: var m := Duel.row(d.table(), a); var up := float(m.up); got = along(W.blows[a], t / up if t < up else 1.0 + (t - up) / float(m.down)); fast = 70.0
	if a != Duel.DODGE: roll = Basis()
	var u := 1.0 - exp(-dt * fast); _p = _p.lerp(got[0], u); var q: Quaternion = got[1]; if q.dot(_q) < 0.0: q = -q
	_q = _q.slerp(q, u).normalized(); X = Transform3D(Basis(_q), _p)
	twist = lerpf(twist, got[2], u); bend = lerpf(bend, got[3] + 0.05 * run, u); sink = lerpf(sink, got[4], u); step = lerpf(step, got[5], u); wide = lerpf(wide, got[6], u)
	free = move_toward(free, want_free, dt * 7.0); tuck = move_toward(tuck, want_tuck, dt / 0.09)

## Where along the handle a hand is: 0 the right, 1 the left.
static func along_handle(hand: int, apart: float, key := "") -> Vector3: var z: float = GRIP[key][hand] if GRIP.has(key) else lerpf(CLOSE[hand], NEAR.get(key, WIDE[hand]) if hand == 0 else WIDE[hand], apart); return Vector3(0, middle(key, z), z)
static func middle(key: String, z: float) -> float:
	var l: Array = BENT.get(key, []); if l.is_empty(): return 0.0
	var i := 1; while i < l.size() - 1 and z > float(l[i][0]): i += 1
	return remap(z, l[i - 1][0], l[i][0], l[i - 1][1], l[i][1])

## Where the head of the weapon is, in the space of the arms.
func tip(far := 0.99) -> Vector3: return X * Vector3(0, 0, -far)
