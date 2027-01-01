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

## Seen from outside the hands lie further back on the handle than the pilot's own: the arms are short and the chest is deep, and this way nothing of the handle ends up in it.
const HOLD := {"": [0.0, 0.185], "sword": [0.010, 0.170], "xeno_sword": [0.005, 0.170]}

## A pose: the point midway between the two hands (from the middle of the shoulders), which way the handle points, which way its striking face looks,
## then how far the shoulders turn (left is positive), how far the back bends forward, how far the knees go down and how far the hips go forward,
## and last how wide the hands are apart. An arm reaches 0.50 from its shoulder, which is 0.25 to the side, and a shoulder gives 0.05: what is further
## away than that is not in anybody's hands. dev/limbs.gd tells.
static func hold(right: Vector3, left: Vector3, face: Vector3, turn: float, bend_: float, knees: float, fwd: float) -> Array: # held wide: goes by where the hands are
	var d := (right - left).normalized(); return [right + d * float(WIDE[0]), d, face, turn, bend_, knees, fwd, 1.0]
static func span(right: Vector3, left: Vector3, face: Vector3, turn: float, bend_: float, knees: float, fwd: float) -> Array: return [(right + left) * 0.5, (right - left).normalized(), face, turn, bend_, knees, fwd, 1.0]
static var CARRY := span(Vector3(0.28, -0.22, -0.34), Vector3(-0.23, -0.42, -0.31), Vector3(-0.5, 0.85, 0.0), -0.08, 0.04, 0.0, 0.0) # across the body, nobody about
static var READY := span(Vector3(0.28, -0.12, -0.43), Vector3(-0.22, -0.34, -0.37), Vector3(-0.5, 0.85, -0.2), -0.18, 0.12, 0.08, 0.0)
const COCK := [Vector3(0.07, 0.20, -0.30), Vector3(0.34, 0.72, 0.60), Vector3(0.0, 0.64, -0.77), -0.34, -0.10, 0.07, -0.05, 0.0]       # wound up over the head
static var ON_GUARD := span(Vector3(0.30, -0.03, -0.42), Vector3(-0.28, -0.17, -0.40), Vector3(0.0, -0.2, -1.0), -0.04, 0.14, 0.09, 0.0)
static var PUSHED := span(Vector3(0.29, -0.03, -0.32), Vector3(-0.28, -0.15, -0.31), Vector3(0.0, -0.2, -1.0), -0.12, -0.06, 0.13, -0.09)
static var FLUNG := span(Vector3(0.14, 0.14, -0.48), Vector3(-0.28, -0.14, -0.38), Vector3(-0.4, 0.6, -0.6), 0.55, -0.06, 0.03, 0.10)   # the parry: swept out and up
const DAZED := [Vector3(0.34, -0.28, -0.05), Vector3(0.66, -0.40, 0.63), Vector3(0.4, 0.9, 0.0), -0.52, -0.26, 0.17, -0.12]
static var HURT := span(Vector3(0.27, -0.24, -0.33), Vector3(-0.22, -0.40, -0.29), Vector3(-0.5, 0.85, 0.0), -0.26, 0.22, 0.10, -0.08)
static var BALL := span(Vector3(0.30, -0.34, -0.22), Vector3(-0.30, -0.34, -0.22), Vector3(0.0, 0.0, 1.0), 0.0, 1.15, 0.50, -0.30)   # rolled up, the weapon along the line it rolls about
static var THROWN := span(Vector3(0.27, 0.02, -0.32), Vector3(-0.18, -0.28, -0.29), Vector3(-0.3, 0.2, -1.0), -0.34, -0.08, 0.04, -0.04)   # its own blow bounced off

## What each blow goes through: [when, pose]. 0 it begins, 1 it lands, 2 it is over. rest: where it starts from and comes back to. The hands stay in front of the
## chest: it is the shoulders that bring the weapon round. A handle
## held off to the side with both hands breaks the wrists and lifts an elbow over the chest: dev/ease.gd shows what is easy to hold.
static func blows(rest: Array) -> Dictionary: return {
	Duel.SLASH: [[0.0, rest], [0.52, [Vector3(0.06, -0.10, -0.36), Vector3(0.50, 0.82, 0.26), Vector3(0.50, 0.0, -0.86), -1.10, 0.02, 0.08, -0.05]],
		[1.0, [Vector3(0.03, -0.15, -0.38), Vector3(0.32, 0.15, -0.93), Vector3(-0.93, 0.0, -0.32), 0.34, 0.20, 0.11, 0.10]],
		[1.32, [Vector3(0.04, -0.19, -0.37), Vector3(-0.11, 0.12, -0.99), Vector3(-0.95, 0.0, 0.2), 1.24, 0.24, 0.12, 0.09]], [1.55, [Vector3(0.03, -0.20, -0.36), Vector3(-0.28, 0.30, -0.91), Vector3(-0.92, 0.0, 0.3), 1.10, 0.18, 0.10, 0.05]], [2.0, rest]],
	Duel.BACKSLASH: [[0.0, rest], [0.50, [Vector3(-0.04, -0.09, -0.37), Vector3(-0.42, 0.90, 0.04), Vector3(-0.4, 0.0, -0.9), 1.16, 0.04, 0.08, -0.04]],
		[1.0, [Vector3(0.03, -0.16, -0.38), Vector3(-0.11, 0.18, -0.98), Vector3(0.98, 0.0, -0.1), -0.10, 0.20, 0.11, 0.10]],
		[1.32, [Vector3(0.07, -0.16, -0.36), Vector3(0.36, 0.18, -0.92), Vector3(0.92, 0.0, 0.36), -1.16, 0.18, 0.12, 0.08]], [1.55, [Vector3(0.08, -0.15, -0.36), Vector3(0.45, 0.36, -0.82), Vector3(0.88, 0.0, 0.45), -1.00, 0.14, 0.10, 0.04]], [2.0, rest]],
	Duel.SMASH: [[0.0, rest], [0.60, COCK], [1.0, [Vector3(0.02, -0.11, -0.40), Vector3(0.0, 0.14, -0.99), Vector3(0.0, -1.0, -0.14), 0.16, 0.30, 0.12, 0.14]],
		[1.22, [Vector3(0.02, -0.26, -0.34), Vector3(0.0, -0.44, -0.90), Vector3(0.0, -0.90, 0.44), 0.24, 0.58, 0.22, 0.14]], [1.50, [Vector3(0.02, -0.26, -0.33), Vector3(0.04, -0.36, -0.93), Vector3(0.0, -0.93, 0.36), 0.20, 0.48, 0.18, 0.10]], [2.0, rest]],
	Duel.HEAVY: [[0.0, COCK], [1.0, [Vector3(0.02, -0.11, -0.40), Vector3(0.0, 0.14, -0.99), Vector3(0.0, -1.0, -0.14), 0.16, 0.34, 0.14, 0.16]],
		[1.18, [Vector3(0.02, -0.27, -0.34), Vector3(0.0, -0.50, -0.87), Vector3(0.0, -0.87, 0.50), 0.26, 0.68, 0.27, 0.16]], [1.55, [Vector3(0.02, -0.27, -0.33), Vector3(0.04, -0.42, -0.90), Vector3(0.0, -0.90, 0.42), 0.22, 0.56, 0.22, 0.12]], [2.0, rest]],
	Duel.SWEEP: [[0.0, rest], [0.55, [Vector3(0.08, -0.17, -0.36), Vector3(0.70, 0.66, 0.02), Vector3(0.40, 0.0, -0.90), -1.18, 0.34, 0.27, -0.06]], # down on its haunches, and round just over the ground
		[1.0, [Vector3(0.04, -0.26, -0.36), Vector3(0.28, -0.56, -0.78), Vector3(-0.94, 0.0, -0.3), 0.32, 0.52, 0.33, 0.12]],
		[1.30, [Vector3(0.02, -0.22, -0.35), Vector3(-0.04, -0.12, -0.99), Vector3(-0.98, 0.0, 0.1), 1.22, 0.48, 0.30, 0.10]], [1.60, [Vector3(0.02, -0.20, -0.35), Vector3(-0.26, 0.24, -0.94), Vector3(-0.95, 0.0, 0.3), 1.06, 0.36, 0.24, 0.05]], [2.0, rest]],
	Duel.RIPOSTE: [[0.0, rest], [0.55, [Vector3(0.08, -0.18, -0.36), Vector3(0.40, -0.24, -0.88), Vector3(0.3, -0.9, -0.3), -1.16, 0.24, 0.24, -0.08]], # low, round and up: off the tee
		[0.84, [Vector3(0.06, -0.26, -0.35), Vector3(0.26, -0.66, -0.70), Vector3(-0.5, 0.5, -0.7), -0.10, 0.34, 0.20, 0.10]],
		[1.0, [Vector3(0.01, -0.15, -0.38), Vector3(-0.08, 0.17, -0.98), Vector3(-0.35, 0.92, 0.15), 0.34, 0.06, 0.08, 0.18]],
		[1.24, [Vector3(-0.05, 0.04, -0.36), Vector3(-0.48, 0.80, 0.28), Vector3(-0.3, 0.2, 0.93), 0.94, -0.18, 0.0, 0.10]], [1.70, [Vector3(-0.05, 0.05, -0.34), Vector3(-0.47, 0.78, 0.40), Vector3(-0.3, 0.4, 0.86), 0.90, -0.14, 0.02, 0.06]], [2.0, rest]],
}

## A sword is carried and swung another way, much as people do it: hilt by the right hip and the point at the other's face, left foot ahead. It is cut from one
## shoulder to the other hip and back, over the head, or run straight in. Nobody can hold the hilt far off to the side with both hands: it is the shoulders that turn.
## Between fights both hands stay on the hilt. Standing or walking it is held upright in front of the right shoulder; once it runs or dashes the blade
## drops and trails out to the side and down, the left arm across the belly and the shoulders turned a little toward it.
static func _sword() -> Dictionary:
	var ready := [Vector3(0.05, -0.23, -0.36), Vector3(-0.18, 0.56, -0.81), Vector3(0.0, -0.8, -0.6), -0.34, 0.12, 0.09, 0.02]; var cock := [Vector3(0.11, 0.15, -0.27), Vector3(0.20, 0.74, 0.64), Vector3(0.1, 0.65, -0.75), -0.56, -0.08, 0.08, -0.05]
	var b := blows(ready)
	b[Duel.SLASH] = [[0.0, ready], [0.52, [Vector3(0.14, 0.04, -0.33), Vector3(0.24, 0.95, 0.18), Vector3(0.35, 0.2, -0.9), -0.94, 0.0, 0.08, -0.05]], [1.0, [Vector3(0.02, -0.12, -0.40), Vector3(0.14, 0.10, -0.98), Vector3(-0.9, -0.4, -0.1), 0.18, 0.20, 0.11, 0.12]],
		[1.32, [Vector3(0.04, -0.24, -0.35), Vector3(-0.20, 0.00, -0.98), Vector3(-0.9, -0.2, 0.33), 1.20, 0.26, 0.14, 0.10]], [1.55, [Vector3(0.03, -0.24, -0.34), Vector3(-0.25, 0.18, -0.95), Vector3(-0.9, -0.1, 0.33), 1.06, 0.20, 0.12, 0.06]], [2.0, ready]]
	b[Duel.BACKSLASH] = [[0.0, ready], [0.50, [Vector3(0.0, -0.06, -0.35), Vector3(-0.34, 0.94, 0.02), Vector3(-0.4, 0.0, -0.9), 1.10, 0.04, 0.09, -0.04]], [1.0, [Vector3(0.01, -0.13, -0.40), Vector3(-0.02, 0.08, -1.0), Vector3(0.95, 0.1, 0.0), -0.04, 0.18, 0.11, 0.12]],
		[1.32, [Vector3(0.08, -0.16, -0.35), Vector3(0.36, 0.18, -0.92), Vector3(0.9, 0.1, 0.4), -1.08, 0.14, 0.11, 0.08]], [1.55, [Vector3(0.08, -0.15, -0.36), Vector3(0.45, 0.38, -0.81), Vector3(0.85, 0.2, 0.5), -0.96, 0.10, 0.10, 0.04]], [2.0, ready]]
	b[Duel.SMASH] = [[0.0, ready], [0.60, [Vector3(0.03, 0.29, -0.33), Vector3(0.08, 0.72, 0.69), Vector3(0.0, 0.69, -0.72), -0.20, -0.12, 0.05, -0.05]], [1.0, [Vector3(0.01, -0.09, -0.41), Vector3(0.02, 0.16, -0.99), Vector3(0.0, -1.0, -0.14), 0.08, 0.24, 0.12, 0.14]],
		[1.22, [Vector3(0.01, -0.26, -0.35), Vector3(0.02, -0.21, -0.98), Vector3(0.0, -0.98, 0.2), 0.12, 0.40, 0.18, 0.14]], [1.50, [Vector3(0.01, -0.26, -0.34), Vector3(-0.02, -0.15, -0.99), Vector3(0.0, -0.99, 0.15), 0.10, 0.31, 0.15, 0.10]], [2.0, ready]]
	b[Duel.HEAVY] = [[0.0, cock], [1.0, [Vector3(0.02, -0.11, -0.40), Vector3(0.14, 0.14, -0.98), Vector3(-0.45, -0.88, -0.1), 0.18, 0.28, 0.14, 0.16]], # from the right shoulder to the left knee
		[1.18, [Vector3(0.02, -0.24, -0.34), Vector3(-0.04, -0.42, -0.91), Vector3(-0.6, -0.7, 0.4), 0.98, 0.46, 0.22, 0.16]], [1.55, [Vector3(0.03, -0.26, -0.33), Vector3(-0.12, -0.09, -0.99), Vector3(-0.6, -0.7, 0.3), 0.90, 0.36, 0.19, 0.12]], [2.0, ready]]
	b[Duel.SWEEP] = [[0.0, ready], [0.55, [Vector3(0.10, -0.14, -0.35), Vector3(0.58, 0.76, -0.24), Vector3(0.4, 0.0, -0.9), -1.15, 0.30, 0.25, -0.06]], [1.0, [Vector3(0.03, -0.26, -0.35), Vector3(0.19, -0.51, -0.84), Vector3(-0.9, 0.0, -0.3), 0.20, 0.48, 0.32, 0.12]],
		[1.30, [Vector3(0.03, -0.22, -0.34), Vector3(-0.09, -0.18, -0.98), Vector3(-0.9, 0.0, 0.3), 1.20, 0.44, 0.29, 0.10]], [1.60, [Vector3(0.03, -0.21, -0.34), Vector3(-0.26, 0.18, -0.95), Vector3(-0.9, 0.0, 0.3), 1.06, 0.34, 0.23, 0.05]], [2.0, ready]]
	b[Duel.RIPOSTE] = [[0.0, ready], [0.60, [Vector3(0.03, -0.26, -0.33), Vector3(-0.33, 0.18, -0.93), Vector3(0.0, -1.0, -0.1), -0.56, 0.10, 0.18, -0.10]], [1.0, [Vector3(0.02, -0.12, -0.40), Vector3(-0.01, 0.08, -1.0), Vector3(0.0, -1.0, -0.08), 0.08, 0.22, 0.17, 0.22]], # drawn back to the hip, and in with the whole body behind it
		[1.30, [Vector3(0.01, -0.11, -0.40), Vector3(-0.02, 0.15, -0.99), Vector3(0.0, -1.0, -0.13), 0.16, 0.24, 0.19, 0.24]], [1.62, [Vector3(0.05, -0.20, -0.36), Vector3(-0.10, 0.22, -0.97), Vector3(0.0, -0.97, -0.2), -0.12, 0.14, 0.12, 0.10]], [2.0, ready]]
	return {carry = ready, easy = [Vector3(0.06, -0.22, -0.36), Vector3(0.15, 0.95, -0.25), Vector3(0.0, -0.2, -1.0), -0.22, 0.03, 0.0, 0.0],
		run = [Vector3(0.03, -0.30, -0.40), Vector3(0.82, -0.57, 0.0), Vector3(-0.4, -0.85, 0.1), -0.50, 0.05, 0.0, 0.0], low = [Vector3(0.05, -0.07, -0.41), Vector3(-0.24, 0.66, -0.71), Vector3(0.0, -0.7, -0.7), -0.30, 0.10, 0.09, 0.02], ready = ready, cock = cock, blows = b, dazed = [Vector3(0.30, -0.41, -0.02), Vector3(0.24, -0.52, -0.82), Vector3(0.0, -0.8, 0.5), -0.40, -0.20, 0.17, -0.12],
		guard = [Vector3(0.04, -0.13, -0.37), Vector3(-0.30, 0.92, -0.26), Vector3(0.0, -0.2, -1.0), -0.20, 0.12, 0.10, 0.0], pushed = [Vector3(0.03, -0.12, -0.32), Vector3(-0.28, 0.96, -0.02), Vector3(0.0, 0.0, -1.0), -0.26, -0.06, 0.14, -0.09],
		flung = [Vector3(0.06, -0.02, -0.39), Vector3(0.41, 0.85, -0.34), Vector3(0.8, -0.2, -0.5), -0.50, -0.04, 0.05, 0.10], hurt = [Vector3(0.04, -0.23, -0.33), Vector3(-0.21, 0.37, -0.91), Vector3(0.0, -0.9, -0.2), -0.36, 0.22, 0.10, -0.08],
		thrown = [Vector3(0.09, -0.02, -0.33), Vector3(0.26, 0.92, 0.30), Vector3(0.0, 0.3, -0.95), -0.42, -0.08, 0.04, -0.04]}

## Locked on and drawn up, down or to a side (Duel.HIGH, LOW, LEFT, RIGHT). stand: how it waits there. ward: a guard held there. cocks: wound up there. The
## shoulders bring the weapon round to its side, the hands stay in front of the chest here too.
static func _drawn_sword(W: Dictionary) -> Dictionary:
	W.stand = {Duel.HIGH: [Vector3(0.08, 0.12, -0.37), Vector3(0.22, 0.92, 0.31), Vector3(0.0, 0.31, -0.95), -0.22, -0.02, 0.08, -0.02], Duel.LOW: [Vector3(0.06, -0.26, -0.35), Vector3(0.39, -0.66, -0.64), Vector3(0.0, -0.7, 0.7), -0.38, 0.14, 0.10, 0.0],
		Duel.RIGHT: [Vector3(0.06, -0.16, -0.31), Vector3(0.62, 0.66, -0.42), Vector3(0.4, 0.0, -0.9), -0.66, 0.08, 0.09, -0.02], Duel.LEFT: [Vector3(-0.06, -0.09, -0.34), Vector3(-0.42, 0.63, -0.65), Vector3(-0.4, 0.0, -0.9), 0.82, 0.08, 0.09, -0.02]}
	W.ward = {Duel.HIGH: [Vector3(-0.05, 0.19, -0.39), Vector3(0.72, 0.13, -0.68), Vector3(0.0, 0.4, -0.9), -0.60, 0.06, 0.12, 0.0], Duel.LOW: [Vector3(0.04, -0.12, -0.40), Vector3(-0.28, -0.83, -0.49), Vector3(0.0, 0.4, -0.9), -0.10, 0.20, 0.17, 0.0],
		Duel.RIGHT: [Vector3(0.09, -0.14, -0.36), Vector3(0.35, 0.92, -0.20), Vector3(0.3, 0.0, -0.95), -0.42, 0.12, 0.10, 0.0], Duel.LEFT: [Vector3(-0.07, -0.17, -0.38), Vector3(-0.37, 0.92, -0.14), Vector3(-0.3, 0.0, -0.95), 0.36, 0.12, 0.10, 0.0]}
	W.cocks = {Duel.MID: W.cock, Duel.HIGH: [Vector3(0.05, 0.29, -0.36), Vector3(0.20, 0.72, 0.66), Vector3(0.0, 0.67, -0.74), -0.24, -0.13, 0.06, -0.06], Duel.LOW: [Vector3(0.03, -0.33, -0.38), Vector3(0.75, -0.65, 0.04), Vector3(-0.4, -0.85, 0.1), -0.84, 0.20, 0.22, -0.05],
		Duel.RIGHT: [Vector3(0.14, 0.03, -0.33), Vector3(0.40, 0.86, 0.30), Vector3(0.35, 0.2, -0.9), -1.16, -0.02, 0.10, -0.07], Duel.LEFT: [Vector3(0.0, -0.05, -0.35), Vector3(-0.35, 0.92, 0.15), Vector3(-0.4, 0.0, -0.9), 1.30, 0.02, 0.10, -0.06]}
	var b: Dictionary = W.blows; var ready: Array = W.ready
	b[Duel.CHOP] = [[0.0, ready], [0.55, [Vector3(0.06, 0.24, -0.36), Vector3(0.20, 0.78, 0.59), Vector3(0.0, 0.60, -0.80), -0.20, -0.08, 0.05, -0.04]], [1.0, [Vector3(0.01, -0.07, -0.41), Vector3(0.02, 0.22, -0.98), Vector3(0.0, -0.98, -0.22), 0.06, 0.18, 0.10, 0.13]],
		[1.22, [Vector3(0.01, -0.22, -0.36), Vector3(0.02, -0.10, -0.99), Vector3(0.0, -0.99, 0.10), 0.10, 0.28, 0.13, 0.11]], [1.50, [Vector3(0.01, -0.23, -0.35), Vector3(-0.02, -0.02, -1.0), Vector3(0.0, -1.0, 0.02), 0.06, 0.22, 0.12, 0.07]], [2.0, ready]]
	b[Duel.POKE] = [[0.0, ready], [0.50, [Vector3(0.04, -0.22, -0.30), Vector3(-0.22, 0.20, -0.95), Vector3(0.0, -0.95, -0.2), -0.58, 0.06, 0.11, -0.08]], [1.0, [Vector3(0.02, -0.10, -0.42), Vector3(-0.02, 0.05, -1.0), Vector3(0.0, -1.0, -0.05), 0.12, 0.20, 0.14, 0.22]],
		[1.22, [Vector3(0.02, -0.10, -0.42), Vector3(-0.02, 0.07, -1.0), Vector3(0.0, -1.0, -0.07), 0.16, 0.21, 0.15, 0.23]], [1.55, [Vector3(0.05, -0.20, -0.36), Vector3(-0.10, 0.24, -0.97), Vector3(0.0, -0.97, -0.24), -0.14, 0.14, 0.11, 0.08]], [2.0, ready]]
	b[Duel.HEW] = [[0.0, W.cocks[Duel.RIGHT]], [1.0, [Vector3(0.02, -0.12, -0.40), Vector3(0.14, 0.06, -0.99), Vector3(-0.9, -0.4, -0.1), 0.20, 0.24, 0.15, 0.16]], [1.28, [Vector3(0.04, -0.24, -0.35), Vector3(-0.24, -0.04, -0.97), Vector3(-0.9, -0.2, 0.33), 1.32, 0.32, 0.18, 0.14]],
		[1.58, [Vector3(0.03, -0.24, -0.34), Vector3(-0.28, 0.16, -0.95), Vector3(-0.9, -0.1, 0.33), 1.18, 0.24, 0.15, 0.09]], [2.0, ready]]
	b[Duel.HEWBACK] = [[0.0, W.cocks[Duel.LEFT]], [1.0, [Vector3(0.01, -0.13, -0.40), Vector3(-0.02, 0.06, -1.0), Vector3(0.95, 0.1, 0.0), -0.06, 0.22, 0.15, 0.16]], [1.28, [Vector3(0.08, -0.17, -0.35), Vector3(0.38, 0.14, -0.92), Vector3(0.9, 0.1, 0.4), -1.24, 0.18, 0.15, 0.12]],
		[1.58, [Vector3(0.08, -0.15, -0.36), Vector3(0.46, 0.34, -0.82), Vector3(0.85, 0.2, 0.5), -1.08, 0.12, 0.12, 0.06]], [2.0, ready]]
	b[Duel.RISE] = [[0.0, W.cocks[Duel.LOW]], [0.62, [Vector3(0.04, -0.28, -0.38), Vector3(0.46, -0.62, -0.63), Vector3(-0.3, 0.5, -0.7), -0.34, 0.26, 0.20, 0.06]], [1.0, [Vector3(0.02, -0.12, -0.40), Vector3(0.05, 0.10, -0.99), Vector3(-0.2, 0.97, 0.10), 0.16, 0.10, 0.09, 0.16]], # from beside the right foot up past the chin
		[1.28, [Vector3(-0.01, 0.08, -0.37), Vector3(-0.22, 0.90, -0.34), Vector3(-0.3, 0.3, 0.9), 0.66, -0.12, 0.02, 0.10]], [1.60, [Vector3(0.0, 0.05, -0.36), Vector3(-0.24, 0.92, -0.20), Vector3(-0.3, 0.2, 0.9), 0.58, -0.08, 0.04, 0.06]], [2.0, ready]]
	return W
static func _drawn_hammer(W: Dictionary) -> Dictionary: # held near its end when it is about to go somewhere, wide apart to keep something out
	W.stand = {Duel.HIGH: [Vector3(0.05, 0.10, -0.33), Vector3(0.16, 0.92, 0.34), Vector3(0.0, 0.34, -0.94), -0.24, -0.02, 0.08, -0.03, 0.0], Duel.LOW: [Vector3(0.05, -0.24, -0.35), Vector3(0.38, -0.61, -0.69), Vector3(0.0, -0.75, 0.66), -0.38, 0.16, 0.11, 0.0, 0.0],
		Duel.RIGHT: [Vector3(0.09, -0.11, -0.35), Vector3(0.53, 0.75, -0.39), Vector3(0.6, 0.0, -0.8), -0.66, 0.08, 0.09, -0.02, 0.0], Duel.LEFT: [Vector3(-0.04, -0.12, -0.36), Vector3(-0.39, 0.66, -0.64), Vector3(-0.6, 0.0, -0.8), 0.86, 0.08, 0.09, -0.02, 0.0]}
	W.ward = {Duel.HIGH: [Vector3(0.01, 0.16, -0.38), Vector3(0.99, 0.08, 0.0), Vector3(0.0, 0.4, -0.9), -0.04, 0.06, 0.13, 0.0, 1.0], Duel.LOW: [Vector3(0.04, -0.17, -0.37), Vector3(0.46, -0.87, 0.10), Vector3(0.0, 0.0, -1.0), -0.12, 0.20, 0.17, 0.0, 1.0],
		Duel.RIGHT: [Vector3(0.11, -0.08, -0.37), Vector3(0.46, 0.89, -0.07), Vector3(0.0, 0.0, -1.0), -0.46, 0.13, 0.10, 0.0, 1.0], Duel.LEFT: [Vector3(-0.06, -0.08, -0.37), Vector3(-0.28, 0.96, 0.05), Vector3(0.0, 0.0, -1.0), 0.46, 0.13, 0.10, 0.0, 0.4]}
	W.cocks = {Duel.MID: W.cock, Duel.HIGH: [Vector3(0.06, 0.23, -0.33), Vector3(0.20, 0.74, 0.64), Vector3(0.0, 0.66, -0.75), -0.28, -0.13, 0.07, -0.06, 0.0], Duel.LOW: [Vector3(0.06, -0.24, -0.38), Vector3(0.52, -0.77, -0.36), Vector3(0.0, -0.6, 0.8), -1.10, 0.26, 0.25, -0.08, 0.0],
		Duel.RIGHT: [Vector3(0.06, -0.08, -0.35), Vector3(0.52, 0.80, 0.30), Vector3(0.50, 0.0, -0.86), -1.32, 0.0, 0.10, -0.08, 0.0], Duel.LEFT: [Vector3(-0.04, -0.08, -0.36), Vector3(-0.39, 0.91, 0.13), Vector3(-0.4, 0.0, -0.9), 1.36, 0.02, 0.10, -0.07, 0.0]}
	var b: Dictionary = W.blows; var ready: Array = W.ready
	b[Duel.CHOP] = [[0.0, ready], [0.58, [Vector3(0.06, 0.16, -0.31), Vector3(0.26, 0.78, 0.56), Vector3(0.0, 0.58, -0.81), -0.28, -0.08, 0.06, -0.05]], [1.0, [Vector3(0.02, -0.09, -0.40), Vector3(0.0, 0.20, -0.98), Vector3(0.0, -0.98, -0.20), 0.12, 0.24, 0.11, 0.13]],
		[1.22, [Vector3(0.03, -0.22, -0.39), Vector3(0.0, -0.18, -0.98), Vector3(0.0, -0.98, 0.18), 0.18, 0.36, 0.16, 0.12]], [1.50, [Vector3(0.03, -0.22, -0.39), Vector3(0.04, -0.10, -0.99), Vector3(0.0, -0.99, 0.10), 0.14, 0.28, 0.13, 0.08]], [2.0, ready]]
	b[Duel.POKE] = [[0.0, ready], [0.50, [Vector3(0.05, -0.18, -0.30), Vector3(0.05, 0.16, -0.98), Vector3(-0.55, 0.83, 0.0), -0.60, 0.06, 0.11, -0.09]], [1.0, [Vector3(0.02, -0.10, -0.42), Vector3(0.0, 0.05, -1.0), Vector3(-0.55, 0.83, 0.0), 0.14, 0.22, 0.15, 0.22]],
		[1.22, [Vector3(0.02, -0.10, -0.42), Vector3(0.0, 0.06, -1.0), Vector3(-0.55, 0.83, 0.0), 0.18, 0.23, 0.16, 0.23]], [1.55, [Vector3(0.04, -0.17, -0.37), Vector3(0.10, 0.24, -0.96), Vector3(-0.55, 0.83, 0.0), -0.10, 0.15, 0.12, 0.08]], [2.0, ready]]
	b[Duel.HEW] = [[0.0, W.cocks[Duel.RIGHT]], [1.0, [Vector3(0.03, -0.15, -0.38), Vector3(0.28, 0.10, -0.95), Vector3(-0.93, 0.0, -0.28), 0.38, 0.24, 0.15, 0.14]], [1.28, [Vector3(0.04, -0.20, -0.37), Vector3(-0.16, 0.08, -0.98), Vector3(-0.95, 0.0, 0.2), 1.38, 0.28, 0.16, 0.12]],
		[1.58, [Vector3(0.03, -0.20, -0.36), Vector3(-0.30, 0.28, -0.91), Vector3(-0.92, 0.0, 0.3), 1.22, 0.20, 0.13, 0.07]], [2.0, ready]]
	b[Duel.HEWBACK] = [[0.0, W.cocks[Duel.LEFT]], [1.0, [Vector3(0.03, -0.16, -0.38), Vector3(-0.09, 0.14, -0.98), Vector3(0.98, 0.0, -0.1), -0.14, 0.24, 0.15, 0.14]], [1.28, [Vector3(0.07, -0.17, -0.36), Vector3(0.38, 0.14, -0.92), Vector3(0.92, 0.0, 0.38), -1.30, 0.22, 0.16, 0.11]],
		[1.58, [Vector3(0.08, -0.15, -0.36), Vector3(0.46, 0.34, -0.82), Vector3(0.88, 0.0, 0.46), -1.12, 0.16, 0.13, 0.06]], [2.0, ready]]
	b[Duel.RISE] = [[0.0, W.cocks[Duel.LOW]], [0.62, [Vector3(0.06, -0.26, -0.35), Vector3(0.30, -0.66, -0.69), Vector3(-0.5, 0.5, -0.7), -0.22, 0.32, 0.22, 0.08]], [1.0, [Vector3(0.01, -0.15, -0.38), Vector3(-0.04, 0.12, -0.99), Vector3(-0.2, 0.97, 0.12), 0.30, 0.10, 0.09, 0.18]],
		[1.26, [Vector3(-0.05, 0.03, -0.36), Vector3(-0.42, 0.86, 0.18), Vector3(-0.3, 0.2, 0.93), 0.88, -0.16, 0.0, 0.10]], [1.66, [Vector3(-0.05, 0.03, -0.34), Vector3(-0.44, 0.84, 0.28), Vector3(-0.3, 0.4, 0.86), 0.80, -0.11, 0.03, 0.06]], [2.0, ready]]
	return W
static var WAYS := {"sword": _drawn_sword(_sword()), "": _drawn_hammer({carry = CARRY, ready = READY, cock = COCK, guard = ON_GUARD, pushed = PUSHED, flung = FLUNG, hurt = HURT, thrown = THROWN, blows = blows(READY)})}
static func way(id: String) -> Dictionary: return WAYS["sword" if id == "sword" else ""]
## The same as they are needed every frame: [midpoint, turn of the weapon, shoulders, back, knees, hips, hands apart]. Worked out once.
static func laid(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}; for k: Variant in v: d[k] = laid(v[k])
		return d
	if v is not Array: return v
	if v[0] is not Vector3: return v.map(func(x: Variant) -> Variant: return laid(x)) # the steps of a blow
	return v if v[1] is Quaternion else [v[0], turned(v[1], v[2]), v[3], v[4], v[5], v[6], _apart(v)]
static var SET := {"sword": laid(WAYS["sword"]), "": laid(WAYS[""])}
static var ROLLED: Array = laid(BALL); static var OUT_COLD: Array = laid(DAZED)

var X := Transform3D(Basis(), Vector3(0.13, -0.33, -0.30)) # the weapon, in the space of the arms
var key := ""              # which weapon: the rig says
var twist := 0.0
var bend := 0.0
var sink := 0.0
var step := 0.0
var free := 0.0            # how far the left hand has let go
var tuck := 0.0            # how far it is rolled up
var loose := 0.0           # how much a blade that trails along swings with the stride
var drag := 0.0            # how far it has dropped to trail behind: it does so on the run, not at a walk
var roll := Basis()        # and how far round
var heat := 0.0            # 1 while it means business: the weapon comes up and the knees bend
var wide := 1.0            # how far the hands are apart
var _q := Quaternion()
var _p := Vector3(0.13, -0.33, -0.30)

static func turned(d: Vector3, f: Vector3) -> Quaternion: # handle along -z, striking face along y
	var z := -d.normalized(); var y := f - z * f.dot(z); y = y.normalized() if y.length() > 0.05 else Vector3.UP.cross(z).normalized(); return Basis(y.cross(z), y, z).orthonormalized().get_rotation_quaternion()

## The pose at k along a blow, and its quaternion. A blow comes out of the ground: the hips and the shoulders are ahead of the hands, and the weapon is last.
const LEAD := 0.13; const HANDS := 0.04
static func along(keys: Array, k: float, start: Array) -> Array: # start: where it was when the blow began. One blow flows out of the other
	var on := smoothstep(0.15, 0.70, k) * (1.0 - smoothstep(1.25, 1.90, k)); var last := _at(keys, k, start); var body := _at(keys, k + LEAD * on, start)
	return [_at(keys, k + HANDS * on, start)[0], last[1], body[2], body[3], body[4], body[5], last[6]]
static func _at(keys: Array, k: float, start: Array) -> Array:
	var i := 1; while i < keys.size() - 1 and k > float(keys[i][0]): i += 1
	var a: Array = keys[i - 1]; var b: Array = keys[i]; var u := clampf((k - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	u = u * u if float(b[0]) == 1.0 else (1.0 - (1.0 - u) * (1.0 - u) if float(b[0]) < 1.0 or float(a[0]) == 1.0 else u * u * (3.0 - 2.0 * u)) # gathers speed until it lands
	return mix(start if i == 1 and start.size() else a[1], b[1], u)

static func mix(a: Array, b: Array, u: float) -> Array: # what is mixed already may be mixed again
	if a[1] is not Quaternion: a = laid(a)
	if b[1] is not Quaternion: b = laid(b)
	var qa: Quaternion = a[1]; var qb: Quaternion = b[1]; if qa.dot(qb) < 0.0: qb = -qb
	return [(a[0] as Vector3).lerp(b[0], u), qa.slerp(qb, u), lerpf(a[2], b[2], u), lerpf(a[3], b[3], u), lerpf(a[4], b[4], u), lerpf(a[5], b[5], u), lerpf(a[6], b[6], u)]
## The same for where one or the other is mostly all there is. What comes back may be the pose itself: only to be read.
static func _between(a: Array, b: Array, u: float) -> Array: return a if u <= 0.0 else (b if u >= 1.0 else mix(a, b, u))
## A guard that has just taken a blow: pushed in toward the chest, the back straightens and the heels slide.
static func _shoved(g: Array, u: float) -> Array: var p := g.duplicate(); p[0] = (g[0] as Vector3) * Vector3(1.0, 1.0, 1.0 - 0.16 * u); p[3] = float(g[3]) - 0.16 * u; p[4] = float(g[4]) + 0.04 * u; p[5] = float(g[5]) - 0.08 * u; return p
const STEER := 0.40        # how far a blow tips when it is steered from the body to the head or the feet, radians
static func _apart(a: Array) -> float: return a[7] if a.size() > 7 else 0.0

var _up := 9.0             # seconds since the guard was up
var _fast := false         # running, as far as the blade is concerned
const RUNS := [0.50, 0.66] # of seven metres a second: it lets the blade drop above the second and takes it up again under the first
var _act := 0
var _was := 0.0
var _start: Array = []     # how it stood when what it does now began
## d: the robot's duel. easy: nobody about. run: how fast it runs ahead, going: any way at all. to_local: which way ahead is, in the world, for the roll.
## close: how far there is a wall where a blade that hangs out to the side would be. ducked: how far it is down on its haunches, or sliding.
func step_on(dt: float, d: Duel, easy: bool, run: float, to_local: Basis, going := 0.0, close := 0.0, ducked := 0.0) -> void:
	var a := d.act; var t := d.t; var W: Dictionary = SET["sword" if d.r.bat() == "sword" else ""]; var L := d.line; var ready: Array = W.stand.get(L, W.ready); var guard: Array = W.ward.get(L, W.guard); var set_ := d.locked(); var got: Array; var fast := 30.0; var want_free := 0.0; var want_tuck := 0.0; var want_loose := 0.0
	_up = 0.0 if a in [Duel.GUARD, Duel.BLOCK, Duel.PARRY] else _up + dt
	if a != _act or t < _was: _start = [_p, _q, twist, bend, sink, step, wide]
	_act = a; _was = t
	heat = move_toward(heat, 1.0 if a != Duel.IDLE or set_ or not (easy or W.has("easy")) else 0.0, dt * (9.0 if a != Duel.IDLE else 2.2))
	_fast = going > float(RUNS[0 if _fast else 1]); drag = move_toward(drag, 1.0 if _fast and a == Duel.IDLE else 0.0, dt / 0.34)
	match a:
		Duel.WIND: var k := clampf(d.r.wind * 1.25 + 0.12, 0.0, 1.0); got = mix(ready, W.cocks[L], 1.0 - (1.0 - k) * (1.0 - k)); if d.r.wind >= 1.0: got[0] += Vector3(randfn(0, 0.004), randfn(0, 0.004), 0)
		Duel.GUARD: got = mix(ready, guard, 1.0); fast = 42.0 if t < 0.2 or L == Duel.MID else 24.0
		Duel.BLOCK: got = mix(W.pushed, W.guard, smoothstep(0.05, 0.22, t)) if L == Duel.MID else _shoved(guard, 1.0 - smoothstep(0.05, 0.22, t)); fast = 60.0
		Duel.PARRY: got = mix(guard, W.flung, smoothstep(0.0, 0.07, t)) if t < 0.14 else mix(W.flung, ready, smoothstep(0.14, 0.32, t)); fast = 60.0
		Duel.CLASH: got = mix(W.thrown, ready, smoothstep(0.12, 0.40, t)); fast = 40.0
		Duel.FLINCH: got = mix(W.hurt, W.ready, smoothstep(0.10, 0.34, t)); fast = 34.0
		Duel.TRIP: got = mix(W.hurt, W.ready, smoothstep(0.70, 1.0, t)); fast = 20.0
		Duel.REEL: got = (W.get("dazed", OUT_COLD) as Array).duplicate(); var w := sin(t * 7.0) * 0.10; got[2] += w; got[3] += 0.12 * sin(t * 4.6 + 1.0); want_free = 1.0; fast = 13.0
		Duel.DODGE:
			var len_: float = d.rolls().t; got = ROLLED.duplicate(); want_tuck = 1.0 if t < len_ * 0.72 else 0.0; fast = 26.0
			var v := to_local * d.way; v.y = 0.0; v = v.normalized() if v.length() > 0.1 else Vector3.FORWARD
			var ax := Vector3.UP.cross(v).normalized(); roll = Basis(ax, TAU * smoothstep(0.04, 0.86, t / len_)); var lie := ax if ax.x > 0.0 or (absf(ax.x) < 0.3 and ax.z < 0.0) else -ax
			got[1] = turned(Basis(Vector3.RIGHT, bend + 0.3) * lie, Vector3.UP); got[0] = Vector3(0.0, -0.34, -0.22)
		Duel.IDLE: # a guard comes down as fast as it went up
			var up_: Array = _between(ready, W.low, ducked) if ducked > 0.0 and W.has("low") and L == Duel.MID else ready
			var drops := smoothstep(0.0, 1.0, drag); var rest: Array = _between(_between(W.easy, W.run, drops), up_, maxf(ducked, close * drops)) if W.has("easy") else W.carry
			got = _between(rest, up_, smoothstep(0.0, 1.0, heat)); fast = (14.0 if L == Duel.MID else 17.0) if _up > 0.35 else 32.0
			if W.has("easy"): want_loose = going * drops * (1.0 - maxf(ducked, close)) * (1.0 - heat)
		_:
			var m := Duel.row(d.table(), a); var up := float(m.up); got = along(W.blows[a], t / up if t < up else 1.0 + (t - up) / float(m.down), _start); fast = 70.0
			var off := d.tall - float(Duel.level(a)); if off != 0.0 and a != Duel.RIPOSTE: # steered up or down on its way
				var k := smoothstep(0.45, 1.0, t / up) * (1.0 - smoothstep(0.35 if off > 0.0 else 0.05, 0.95 if off > 0.0 else 0.55, (t - up) / float(m.down))); var tip_ := Basis(Vector3.RIGHT, off * (STEER if off > 0.0 else STEER * 0.8) * k); got[0] = tip_ * (got[0] as Vector3); got[1] = Quaternion(tip_) * (got[1] as Quaternion); got[0] += Vector3(0.0, 0.0, minf(0.0, off) * 0.035 * k); got[4] += maxf(0.0, -off) * 0.13 * k; got[3] += -off * 0.10 * k
	if a != Duel.DODGE: roll = Basis()
	var u := 1.0 - exp(-dt * fast); _p = _p.lerp(got[0], u); var q: Quaternion = got[1]; if q.dot(_q) < 0.0: q = -q
	_q = _q.slerp(q, u).normalized()
	twist = lerpf(twist, got[2], u); bend = lerpf(bend, got[3] + 0.05 * run, u); sink = lerpf(sink, got[4], u); step = lerpf(step, got[5], u); wide = lerpf(wide, got[6], u)
	X = put(_p, _q, wide, key); free = move_toward(free, want_free, dt * 7.0); tuck = move_toward(tuck, want_tuck, dt / 0.09); loose = move_toward(loose, want_loose, dt * 5.0)

## Where along the handle a hand is: 0 the right, 1 the left.
static func along_handle(hand: int, apart: float, key := "") -> Vector3: var z: float = GRIP[key][hand] if GRIP.has(key) else lerpf(CLOSE[hand], NEAR.get(key, WIDE[hand]) if hand == 0 else WIDE[hand], apart); return Vector3(0, middle(key, z), z)
## The same, seen from outside.
static func on_handle(hand: int, apart: float, key := "") -> Vector3:
	var l: Array = HOLD.get(key, HOLD[""]); var z: float = l[hand] if HOLD.has(key) else lerpf(l[hand], NEAR.get(key, WIDE[hand]) if hand == 0 else WIDE[hand], apart); return Vector3(0, middle(key, z), z)
## The weapon, when the point midway between the hands is at p.
static func put(p: Vector3, q: Quaternion, apart: float, key: String) -> Transform3D: var B := Basis(q); return Transform3D(B, p - B * ((on_handle(0, apart, key) + on_handle(1, apart, key)) * 0.5))
## And seen out of its own eyes, where the hands are further up.
static func put_by(p: Vector3, q: Quaternion, apart: float, key: String) -> Transform3D: var B := Basis(q); return Transform3D(B, p - B * ((along_handle(0, apart, key) + along_handle(1, apart, key)) * 0.5))
static func middle(key: String, z: float) -> float:
	var l: Array = BENT.get(key, []); if l.is_empty(): return 0.0
	var i := 1; while i < l.size() - 1 and z > float(l[i][0]): i += 1
	return remap(z, l[i - 1][0], l[i][0], l[i - 1][1], l[i][1])

## Where the head of the weapon is, in the space of the arms.
func tip(far := 0.99) -> Vector3: return X * Vector3(0, 0, -far)
