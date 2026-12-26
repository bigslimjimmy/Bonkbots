extends RefCounted
## Dev only: the Xeno, after the pencil sketch: a long crested skull on a long neck, an arched back in overlapping plates, slim
## arms, and hind legs that stand on their toes. Everything turns on bare ball joints. Metres, facing -z; see dev/forge_bots.gd.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const Smith := preload("res://dev/smith.gd")
const I := Transform3D.IDENTITY
## Lying down: a Soft shape's height runs forward, u 0 is the underside, 0.5 the top.
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A = Smith.A; static var A2 = Smith.A2; static var B = Smith.B; static var G = Smith.G; static var E = Smith.E; static var C = Smith.C; static var U = Smith.U
static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S; static var H = Smith.H; static var Br = Smith.Y
static var DARK: Array = Smith.mt("1a1822", 0.60, 0.13)   # the glossy dome of the skull
static var HORN: Array = Smith.mt("2b2830", 0.35, 0.30)   # claws and spurs
static var SINEW: Array = Smith.mt("4a3a4c", 0.0, 0.55)   # what runs between the bones
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)
static func _on(b, Q, uu: float, y: float, t := 0.0) -> Transform3D: var o: Vector3 = Q.out(uu, y); return b.face(Q.at(uu, y) + o * t, o)
## A smooth horn, spur or blade through some points. flat < 1 makes it a blade.
static func horn(b, P: Array, R: Array, m: Array, segs := 12, flat := 1.0) -> void: b.sweep(P, R, m[0], m[1], I, segs, 4, flat)
## A bare ball in its socket: a bright band round the middle and a thin ring of light on the outside.
static func joint(b, p: Vector3, r: float, ax := X, lamp := true) -> void:
	b.ball_(p, r, D2, 1.0, 22, 11); b.hoop(p, ax, r * 1.075, r * 0.22, r * 0.34, D, 24, 0.003); b.hoop(p, ax, r * 1.10, r * 0.10, r * 0.09, S, 24, 0.0)
	for g: float in GG:
		b.hoop(p + ax * g * r * 0.84, ax, r * 0.60, r * 0.16, r * 0.14, D, 20, 0.0)
		if lamp: b.hoop(p + ax * g * r * 0.93, ax, r * 0.40, r * 0.09, r * 0.07, G, 20, 0.0)
		b.cap(p + ax * g * r * 0.93, ax * g, r * 0.24, D)

# ---------------------------------------------------------------- the body

const SPINE := [[-0.110, 0.030, -0.036, 0.048, 2.0], [-0.055, 0.074, -0.074, 0.088, 2.1], [0.000, 0.084, -0.078, 0.106, 2.1], [0.060, 0.066, -0.070, 0.104, 2.1], [0.130, 0.072, -0.096, 0.098, 2.1], [0.210, 0.100, -0.160, 0.092, 2.1], [0.290, 0.120, -0.214, 0.074, 2.1], [0.360, 0.117, -0.236, 0.034, 2.1], [0.420, 0.092, -0.224, -0.022, 2.1], [0.462, 0.058, -0.196, -0.078, 2.0], [0.486, 0.022, -0.164, -0.118, 2.0]]
static func _grown(secs: Array, k: float) -> Array: return secs.map(func(q: Array) -> Array: return [q[0], maxf(0.004, q[1] + k), q[2] - k, q[3] + k, q[4]])

static func torso(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var Q = soft(SPINE); var inn = soft(_grown(SPINE, -0.010))
	b.body(inn, [-0.110, -0.085, -0.055, -0.025, 0.0, 0.03, 0.06, 0.095, 0.13, 0.17, 0.21, 0.25, 0.29, 0.325, 0.36, 0.39, 0.42, 0.442, 0.462, 0.476, 0.486], 34, U)
	# the back: seven plates like a pangolin's, each one tucked under the next one up
	var rows := [[-0.040, 0.034, 0.150], [0.018, 0.098, 0.142], [0.082, 0.166, 0.150], [0.150, 0.238, 0.168], [0.222, 0.312, 0.178], [0.296, 0.382, 0.184], [0.366, 0.440, 0.196]]
	for i in rows.size():
		var y0: float = rows[i][0]; var y1: float = rows[i][1]; var w: float = rows[i][2]; var t := 0.006 + 0.0035 * (i % 2) + 0.0012 * i
		b.shell(Q, [[y0, 0.5 - w * 0.72, 0.5 + w * 0.72, -0.020], [y0 + 0.010, 0.5 - w * 0.94, 0.5 + w * 0.94, -0.020], [lerpf(y0, y1, 0.5), 0.5 - w, 0.5 + w, -0.012], [y1 - 0.008, 0.5 - w * 0.92, 0.5 + w * 0.92, -0.004], [y1, 0.5 - w * 0.70, 0.5 + w * 0.70]], 18, t, A if i % 2 else A2, 0.012, I, 0.0036)
		var p: Vector3 = Q.at(0.5, lerpf(y0, y1, 0.42)); var o: Vector3 = Q.out(0.5, lerpf(y0, y1, 0.42)); var h: float = [0.020, 0.028, 0.036, 0.044, 0.048, 0.044, 0.034][i] # a blade on each, swept back
		if i: var al := Vector3(0, o.z, -o.y).normalized(); horn(b, [p + al * 0.030 + o * 0.002, p + al * 0.004 + o * (h * 0.62 + 0.008), p - al * 0.034 + o * (h + 0.010)], [0.0150, 0.0110, 0.0012], B, 10, 0.42)
		for g: float in GG: b.ext(b.rect(0, 0, 0.0040, 0.026, 0.001), 0.0, 0.0012, G, 0.0, _on(b, Q, 0.5 + g * w * 0.70, lerpf(y0, y1, 0.50) - 0.008, t + 0.0004))
	# ribs: bare, bowed, from the edge of the plates round to the keel
	for g: float in GG:
		for i in 6:
			var y := 0.150 + i * 0.046; var P := []; var R := []
			for k in 8: var t := k / 7.0; var yy := y - 0.030 * sin(t * PI) + 0.018 * t; P.append(Q.at(g * lerpf(0.350, 0.060, t), yy) + Q.out(g * lerpf(0.350, 0.060, t), yy) * 0.0012); R.append(lerpf(0.0088, 0.0060, t) * (0.8 + 0.2 * sin(t * PI)))
			b.sweep(P, R, A2[0], A2[1], I, 9, 2)
		for i in 3: var y := 0.010 + i * 0.030; var P := []; for k in 5: var a := g * lerpf(0.33, 0.08, k / 4.0); P.append(Q.at(a, y + 0.02 * sin(k * 0.8)) - Q.out(a, y) * 0.004); if k == 4: b.wire(P, [0.0062, 0.0048, 0.0062][i], [SINEW, K, SINEW][i], 7, 3)
	# the keel, with the core burning behind it
	b.shell(Q, [[0.196, -0.030, 0.030, -0.010], [0.206, -0.052, 0.052, -0.008], [0.262, -0.078, 0.078], [0.330, -0.096, 0.096], [0.386, -0.100, 0.100], [0.416, -0.070, 0.070, 0.008], [0.424, -0.040, 0.040, 0.010]], 16, 0.011, A, 0.014, I, 0.0040)
	b.ext([u(-0.007, 0.0), u(-0.0125, 0.030), u(-0.009, 0.062), u(0.0, 0.074), u(0.009, 0.062), u(0.0125, 0.030), u(0.007, 0.0), u(0.0, -0.012)], -0.004, 0.0030, D, 0.0014, _on(b, Q, 0.0, 0.272, 0.0112)); b.ext([u(-0.0035, 0.004), u(-0.0080, 0.030), u(-0.0054, 0.056), u(0.0, 0.066), u(0.0054, 0.056), u(0.0080, 0.030), u(0.0035, 0.004), u(0.0, -0.004)], 0.0, 0.0038, G, 0.0004, _on(b, Q, 0.0, 0.272, 0.0112))
	for g: float in GG:
		var s0: Vector3 = _on(b, Q, 0.060 * g, 0.236, 0.0114).origin; var s1: Vector3 = _on(b, Q, 0.076 * g, 0.330, 0.0114).origin; var s2: Vector3 = _on(b, Q, 0.050 * g, 0.396, 0.0114).origin; b.seam(s0, s1, Q.out(0.066 * g, 0.28), 0.0022); b.seam(s1, s2, Q.out(0.062 * g, 0.36), 0.0022)
	# shoulders: a socket on a short arm out of the ribs, a blade over it that sweeps back
	var y: float = q.aim; var z: float = q.aimz
	for g: float in GG:
		b.cyl(v(g * 0.050, y, z), v(g * (q.shoulder - 0.018), y, z), 0.030, D, 22, 0.003); b.hoop(v(g * (q.shoulder - 0.050), y, z), X, 0.054, 0.016, 0.026, D2, 28, 0.004); b.hoop(v(g * (q.shoulder - 0.036), y, z), X, 0.050, 0.009, 0.014, S, 28, 0.0015)
		horn(b, [v(g * 0.082, y + 0.062, z - 0.060), v(g * 0.124, y + 0.112, z - 0.010), v(g * 0.138, y + 0.140, z + 0.070), v(g * 0.128, y + 0.144, z + 0.160)], [0.026, 0.032, 0.022, 0.0015], A, 14, 0.42); horn(b, [v(g * 0.092, y + 0.030, z + 0.050), v(g * 0.128, y + 0.056, z + 0.085), v(g * 0.140, y + 0.060, z + 0.150)], [0.016, 0.018, 0.0015], A2, 12, 0.42)
		b.wire([v(g * 0.070, y + 0.030, z - 0.050), v(g * 0.112, y + 0.040, z - 0.046), v(g * (q.shoulder - 0.040), y + 0.026, z - 0.030)], 0.0060, SINEW); b.wire([v(g * 0.076, y - 0.050, z - 0.030), v(g * 0.118, y - 0.050, z - 0.024), v(g * (q.shoulder - 0.040), y - 0.032, z - 0.016)], 0.0072, K)
		# hips: a crest over a bare ball
		b.cyl(v(g * 0.020, -0.04, 0), v(g * (q.hipw - 0.02), -0.04, 0), 0.034, D, 22, 0.003); b.hoop(v(g * (q.hipw - 0.056), -0.04, 0), X, 0.058, 0.018, 0.022, D2, 28, 0.004)
		horn(b, [v(g * 0.058, 0.020, -0.088), v(g * 0.104, 0.040, -0.048), v(g * 0.118, 0.046, 0.030), v(g * 0.094, 0.052, 0.110), v(g * 0.062, 0.074, 0.168)], [0.012, 0.026, 0.028, 0.020, 0.0015], A, 14, 0.40)
		b.wire([v(g * 0.030, -0.090, -0.040), v(g * 0.070, -0.096, -0.030), v(g * 0.092, -0.070, -0.010)], 0.0068, SINEW); b.wire([v(g * 0.030, -0.088, 0.044), v(g * 0.072, -0.090, 0.040), v(g * 0.094, -0.066, 0.020)], 0.0058, K)
	for i in 3: var yy := -0.070 + i * 0.034; b.shell(Q, [[yy, -0.050 - i * 0.012, 0.050 + i * 0.012, -0.014], [yy + 0.008, -0.075 - i * 0.012, 0.075 + i * 0.012, -0.012], [yy + 0.030, -0.085 - i * 0.012, 0.085 + i * 0.012, -0.004], [yy + 0.037, -0.060 - i * 0.012, 0.060 + i * 0.012]], 10, 0.004 + i * 0.0018, HORN, 0.008, I, 0.0028)
	# what is left of a tail
	var T := [v(0, -0.020, 0.080), v(0, -0.030, 0.130), v(0, -0.056, 0.178), v(0, -0.100, 0.214), v(0, -0.150, 0.232)]; horn(b, T, [0.040, 0.031, 0.022, 0.013, 0.0015], U, 14)
	for i in 4: var p: Vector3 = (T[i] as Vector3).lerp(T[i + 1], 0.35); var dn: Vector3 = (T[i + 1] - T[i]).normalized(); b.hoop(p, dn, [0.0400, 0.0310, 0.0220, 0.0130][i], 0.010, 0.022 - i * 0.003, A if i % 2 == 0 else A2, 22, 0.003)
	# collar
	var nd := v(0, 0.86, -0.50).normalized(); var np := v(0, q.nape[0], q.nape[1]) + nd * 0.062; b.hoop(np, nd, 0.062, 0.016, 0.024, D, 30, 0.004); b.hoop(np + nd * 0.010, nd, 0.056, 0.007, 0.012, S, 30, 0.0012); b.sten(15, _on(b, Q, 0.30, 0.330, 0.0100).origin, Q.out(0.30, 0.330), 0.040)
	return b

## The neck: its foot at the origin, its end where the head turns.
static func neck_line(q: Dictionary) -> Array:
	var e := v(0, float(q.neck) - float(q.nape[0]), float(q.neckz) - float(q.nape[1])); return [v(0, -0.030, 0.020), v(0, e.y * 0.32, e.z * 0.08), v(0, e.y * 0.66, e.z * 0.30), v(0, e.y * 0.91, e.z * 0.66), e]
static func neck(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var P := neck_line(q); var N := []; var L := P.size()
	for i in 33: var t := i / 32.0 * (L - 1); var k := mini(int(t), L - 2); N.append(b._cat(P[maxi(k - 1, 0)], P[k], P[k + 1], P[mini(k + 2, L - 1)], t - k))
	horn(b, P, [0.050, 0.041, 0.035, 0.032, 0.031], U, 18)
	for i in 9: # one ring and one plate to every bone
		var k := 3 + i * 3; var p: Vector3 = N[k]; var al: Vector3 = (N[k + 1] - N[k - 1]).normalized(); var back := X.cross(al).normalized() * -1.0; if back.z < 0.0 and back.y < 0.0: back = -back
		var r := lerpf(0.048, 0.034, i / 8.0); b.hoop(p, al, r, 0.012, 0.0135, D2 if i % 2 else K, 24, 0.0026)
		var f: Transform3D = b.face(p + back * (r - 0.004), back, al); b.ext([u(-0.020, -0.013), u(-0.024, 0.002), u(-0.013, 0.015), u(0.013, 0.015), u(0.024, 0.002), u(0.020, -0.013), u(0.0, -0.022)].map(func(w: Vector2) -> Vector2: return w * (r / 0.040)), -0.003, 0.0100, A if i % 2 == 0 else A2, 0.0030, f, 0.80)
		horn(b, [p + back * (r + 0.002) + al * 0.010, p + back * (r + 0.016), p + back * (r + 0.026) - al * 0.016], [0.0070, 0.0056, 0.0008], B, 8, 0.45)
		for g: float in GG: b.ext(b.rect(0, 0, 0.0030, 0.0085, 0.001), 0.0, 0.0010, G, 0.0, b.face(p + X * g * (r + 0.0002), X * g, al))
	for g: float in GG:
		var W := []; var V2 := []; for i in 6: var k := 2 + i * 5; var al: Vector3 = (N[mini(k + 1, 32)] - N[k - 1]).normalized(); var fr := X.cross(al).normalized(); if fr.y > 0.0 and fr.z > 0.0: fr = -fr
		for i in 6:
			var k := 2 + i * 6 - (i / 5); var p: Vector3 = N[mini(k, 32)]; var al: Vector3 = (N[mini(k + 1, 32)] - N[maxi(k - 1, 0)]).normalized(); var front := X.cross(al).normalized(); if front.dot(v(0, -0.4, -1)) < 0.0: front = -front
			var r := lerpf(0.046, 0.034, i / 5.0); W.append(p + X * g * r * 0.80 + front * r * 0.72); V2.append(p + X * g * r * 0.34 + front * r * 1.04)
		b.wire(W, 0.0070, SINEW, 7, 4); b.wire(V2, 0.0054, K, 7, 4)
	return b

# ---------------------------------------------------------------- arms

static func armu(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var l: float = q.armu; joint(b, Vector3.ZERO, 0.046, X)
	var Q = soft([[-l + 0.030, 0.020, -0.024, 0.024, 2.1], [-0.205, 0.025, -0.030, 0.030, 2.1], [-0.130, 0.034, -0.043, 0.041, 2.1], [-0.070, 0.033, -0.041, 0.040, 2.1], [-0.030, 0.022, -0.028, 0.028, 2.0]]); b.body(Q, [-l + 0.030, -0.230, -0.205, -0.170, -0.130, -0.100, -0.070, -0.045, -0.030], 24, U)
	b.shell(Q, [[-0.222, 0.10, 0.40, 0.012], [-0.212, 0.04, 0.46, 0.008], [-0.170, 0.00, 0.50], [-0.120, -0.03, 0.52], [-0.080, 0.00, 0.50], [-0.056, 0.06, 0.44, -0.006]], 16, 0.0050, A, 0.008, I, 0.0030); b.ext(b.rect(0, 0, 0.0036, 0.060, 0.001), 0.0, 0.0010, G, 0.0, _on(b, Q, 0.25, -0.145, 0.0052)); b.sten(12, _on(b, Q, 0.12, -0.130, 0.0054).origin, Q.out(0.12, -0.130), 0.034)
	# a hooked cap over the ball
	var cp = soft([[-0.052, 0.018, -0.046, 0.046, 2.2, 0.050], [-0.010, 0.030, -0.058, 0.060, 2.3, 0.040], [0.030, 0.034, -0.054, 0.060, 2.2, 0.026], [0.056, 0.024, -0.036, 0.046, 2.1, 0.014], [0.068, 0.008, -0.012, 0.018, 2.0, 0.008]]); b.shell(cp, [[-0.048, 0.10, 0.40, 0.010], [-0.036, 0.06, 0.44, 0.006], [0.000, 0.03, 0.47], [0.030, 0.0, 0.50], [0.050, -0.06, 0.56], [0.064, -0.20, 0.70]], 18, 0.0040, A, 0.010, I, 0.0034)
	horn(b, [v(0.046, 0.020, 0.030), v(0.064, 0.036, 0.072), v(0.066, 0.034, 0.120), v(0.056, 0.022, 0.160)], [0.020, 0.018, 0.010, 0.0012], A, 12, 0.45); b.paint(b.rect(0, 0, 0.022, 0.014), C, _on(b, cp, 0.25, -0.004, 0.0044)); horn(b, [v(0.066, -0.006, -0.040), v(0.074, 0.010, 0.0), v(0.070, 0.008, 0.044)], [0.0040, 0.0060, 0.0012], B, 8, 0.6)
	for i in 5: var a := i * TAU / 5 + 0.4; b.wire([v(cos(a) * 0.019, -0.200, sin(a) * 0.022), v(cos(a) * 0.026, -0.240, sin(a) * 0.028), v(cos(a) * 0.020, -l + 0.004, sin(a) * 0.022)], [0.0056, 0.0040, 0.0052, 0.0040, 0.0056][i], [SINEW, K, SINEW, D2, K][i], 7, 4)
	joint(b, v(0, -l, 0), 0.0345, X); return b

## Forearm, elbow at the origin, wrist at -w. The pilot sees this one too.
static func fore(b, w: float) -> void:
	var su = soft([[-w - 0.004, 0.021, -0.024, 0.024, 2.1], [-0.150, 0.025, -0.029, 0.030, 2.1], [-0.080, 0.030, -0.035, 0.037, 2.1], [-0.036, 0.024, -0.028, 0.030, 2.1]]); b.body(su, [-w - 0.004, -0.200, -0.150, -0.110, -0.080, -0.055, -0.036], 22, U)
	var Q = soft([[-w + 0.004, 0.026, -0.030, 0.029, 2.2], [-0.180, 0.031, -0.036, 0.036, 2.2], [-0.110, 0.037, -0.044, 0.046, 2.2], [-0.062, 0.036, -0.041, 0.046, 2.2], [-0.024, 0.026, -0.030, 0.036, 2.1]])
	b.shell(Q, [[-w + 0.010, 0.02, 0.62], [-w + 0.022, -0.02, 0.66], [-0.175, -0.05, 0.68], [-0.120, -0.07, 0.68], [-0.080, -0.04, 0.64, 0.004], [-0.052, 0.04, 0.56, 0.010], [-0.040, 0.10, 0.48, 0.014]], 24, 0.0038, A, 0.008, I, 0.0030)
	for i in 3: var y := -w + 0.040 + i * 0.044; b.shell(Q, [[y, 0.10 + i * 0.01, 0.42 - i * 0.01, -0.008], [y + 0.008, 0.075 + i * 0.01, 0.445 - i * 0.01, -0.008], [y + 0.030, 0.090 + i * 0.01, 0.430 - i * 0.01, -0.004], [y + 0.037, 0.13 + i * 0.01, 0.39 - i * 0.01]], 12, 0.0072 + i * 0.0012, A2 if i % 2 else A, 0.006, I, 0.0026); b.ext(b.rect(0, 0, 0.018 - i * 0.003, 0.0028, 0.001), 0.0, 0.0010, G, 0.0, _on(b, Q, 0.25, y + 0.018, 0.0074 + i * 0.0012))
	horn(b, [v(0.016, -w + 0.050, 0.030), v(0.020, -0.120, 0.052), v(0.020, -0.050, 0.066), v(0.014, 0.020, 0.074), v(0.008, 0.074, 0.070)], [0.0060, 0.0120, 0.0150, 0.0110, 0.0010], B, 10, 0.40) # the spur of the elbow
	b.wire([v(-0.012, 0.004, -0.022), v(-0.022, -0.040, -0.034), v(-0.026, -0.110, -0.030), v(-0.018, -w + 0.010, -0.020)], 0.0060, SINEW); b.wire([v(-0.014, 0.002, 0.018), v(-0.030, -0.050, 0.020), v(-0.028, -0.130, 0.016), v(-0.020, -w + 0.010, 0.012)], 0.0052, K)
	b.hoop(v(0.002, -w, 0), Y, 0.0275, 0.010, 0.012, D2, 26, 0.003); b.hoop(v(0.002, -w - 0.012, 0), Y, 0.0245, 0.009, 0.007, S, 24, 0.0014)

# ---------------------------------------------------------------- hind legs: thigh forward, shank back, and a long foot bone down to the toes

static func legu(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var l: float = q.thigh; joint(b, Vector3.ZERO, 0.058, X)
	var Q = soft([[-l + 0.034, 0.027, -0.034, 0.032, 2.1], [-0.330, 0.037, -0.046, 0.044, 2.2], [-0.240, 0.052, -0.068, 0.064, 2.2, 0.004], [-0.140, 0.063, -0.088, 0.082, 2.2, 0.010], [-0.060, 0.058, -0.080, 0.080, 2.1, 0.012], [-0.010, 0.040, -0.054, 0.058, 2.0, 0.012], [0.026, 0.016, -0.022, 0.026, 2.0, 0.010]]); b.body(Q, [-l + 0.034, -0.360, -0.330, -0.285, -0.240, -0.190, -0.140, -0.100, -0.060, -0.030, -0.010, 0.010, 0.026], 26, U)
	b.shell(Q, [[-0.350, -0.16, 0.24, 0.020], [-0.336, -0.22, 0.30, 0.014], [-0.280, -0.27, 0.34], [-0.200, -0.29, 0.35], [-0.120, -0.26, 0.34], [-0.060, -0.16, 0.32, -0.006], [-0.012, 0.00, 0.30, -0.010], [0.012, 0.08, 0.26, -0.006]], 24, 0.0056, A, 0.010, I, 0.0036)
	b.shell(Q, [[-0.300, 0.44, 0.60, 0.012], [-0.286, 0.40, 0.64, 0.008], [-0.210, 0.37, 0.67], [-0.130, 0.37, 0.67], [-0.080, 0.38, 0.62, -0.006], [-0.056, 0.42, 0.56, -0.008]], 14, 0.0060, A2, 0.010, I, 0.0034)
	var P := []; for i in 8: var y := lerpf(-0.050, -0.320, i / 7.0); P.append(_on(b, Q, 0.355 + 0.008 * sin(i * 0.9), y, 0.0030).origin); if i == 7: b.wire(P, 0.0034, G, 6, 2)
	b.shell(Q, [[-0.230, 0.14, 0.28, -0.012], [-0.218, 0.12, 0.30, -0.012], [-0.130, 0.11, 0.31, -0.004], [-0.100, 0.13, 0.29, 0.006]], 10, 0.0100, A2, 0.006, I, 0.0030); b.sten(16, _on(b, Q, 0.21, -0.160, 0.0104).origin, Q.out(0.21, -0.160), 0.052); b.paint(b.rect(0, 0, 0.026, 0.010), C, _on(b, Q, 0.21, -0.192, 0.0104))
	for g: float in GG: b.ram(Q.at(0.5 + g * 0.10, -0.250) + Z * 0.004, v(g * 0.018, -l + 0.004, 0.030), 0.0075, 0.45)
	for i in 5: var a := i * TAU / 5 + 0.3; b.wire([v(cos(a) * 0.024, -0.345, sin(a) * 0.028), v(cos(a) * 0.032, -0.380, sin(a) * 0.036), v(cos(a) * 0.024, -l + 0.004, sin(a) * 0.028)], [0.0066, 0.0046, 0.0060, 0.0046, 0.0066][i], [SINEW, K, SINEW, D2, K][i], 7, 4)
	joint(b, v(0, -l, 0), 0.0420, X); return b

static func legl(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var l: float = q.shin
	var Q = soft([[-l + 0.030, 0.018, -0.023, 0.023, 2.1], [-0.350, 0.021, -0.027, 0.027, 2.1], [-0.250, 0.028, -0.034, 0.042, 2.1], [-0.150, 0.038, -0.043, 0.062, 2.2], [-0.080, 0.039, -0.047, 0.058, 2.2], [-0.034, 0.028, -0.038, 0.038, 2.1]]); b.body(Q, [-l + 0.030, -0.390, -0.350, -0.300, -0.250, -0.200, -0.150, -0.110, -0.080, -0.055, -0.034], 24, U)
	b.shell(Q, [[-l + 0.050, -0.30, 0.30, 0.014], [-0.374, -0.34, 0.34, 0.010], [-0.300, -0.35, 0.35], [-0.210, -0.33, 0.33], [-0.130, -0.31, 0.31], [-0.080, -0.27, 0.27, 0.004], [-0.056, -0.20, 0.20, 0.012]], 24, 0.0046, A, 0.008, I, 0.0032)
	b.shell(Q, [[-0.250, 0.42, 0.58, 0.012], [-0.236, 0.40, 0.60, 0.008], [-0.150, 0.385, 0.615], [-0.090, 0.39, 0.61], [-0.066, 0.43, 0.57, -0.006]], 12, 0.0054, A2, 0.008, I, 0.0030)
	horn(b, [v(0, -0.120, -0.044), v(0, -0.050, -0.062), v(0, 0.020, -0.066), v(0, 0.084, -0.052)], [0.012, 0.026, 0.021, 0.0015], A, 14, 0.55) # the knee's own horn
	for g: float in GG: b.ext(b.rect(0, 0, 0.0034, 0.090, 0.001), 0.0, 0.0010, G, 0.0, _on(b, Q, 0.20 * g, -0.255, 0.0048)); b.seam(_on(b, Q, 0.09 * g, -0.110, 0.0048).origin, _on(b, Q, 0.06 * g, -0.360, 0.0048).origin, Q.out(0.08 * g, -0.22), 0.0020)
	b.ram(v(0, -0.236, 0.050), v(0, -l + 0.010, 0.034), 0.0085, 0.42); for g: float in GG: b.wire([v(g * 0.018, -0.200, 0.046), v(g * 0.022, -0.320, 0.036), v(g * 0.014, -l + 0.004, 0.028)], 0.0052, SINEW if g > 0 else K, 7, 4)
	b.sten(27, _on(b, Q, 0.12, -0.180, 0.0050).origin, Q.out(0.12, -0.180), 0.030); joint(b, v(0, -l, 0), 0.0335, X); return b

static func meta(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var l: float = q.meta
	var Q = soft([[-l + 0.022, 0.019, -0.022, 0.022, 2.1], [-0.300, 0.0155, -0.019, 0.019, 2.1], [-0.200, 0.0160, -0.020, 0.021, 2.1], [-0.090, 0.021, -0.026, 0.027, 2.1], [-0.026, 0.021, -0.026, 0.026, 2.0]]); b.body(Q, [-l + 0.022, -0.335, -0.300, -0.250, -0.200, -0.145, -0.090, -0.055, -0.026], 22, U)
	b.shell(Q, [[-l + 0.036, -0.24, 0.24, 0.012], [-0.330, -0.29, 0.29, 0.008], [-0.260, -0.30, 0.30], [-0.170, -0.30, 0.30], [-0.090, -0.30, 0.30], [-0.056, -0.24, 0.24, 0.006], [-0.044, -0.16, 0.16, 0.010]], 20, 0.0046, A, 0.007, I, 0.0030); b.shell(Q, [[-0.232, -0.12, 0.12, -0.012], [-0.222, -0.16, 0.16, -0.012], [-0.130, -0.17, 0.17, -0.004], [-0.108, -0.12, 0.12, 0.004]], 10, 0.0082, A2, 0.005, I, 0.0026)
	for g: float in GG: b.ram(v(g * 0.012, -0.030, 0.030), v(g * 0.012, -l + 0.020, 0.024), 0.0066, 0.42); b.ext(b.rect(0, 0, 0.0030, 0.070, 0.001), 0.0, 0.0010, G, 0.0, _on(b, Q, 0.235 * g, -0.290, 0.0048))
	horn(b, [v(0, -0.022, 0.024), v(0, 0.012, 0.050), v(0, 0.056, 0.066), v(0, 0.104, 0.062)], [0.018, 0.016, 0.010, 0.0012], HORN, 12, 0.60) # the spur at the hock
	b.hoop(v(0, -l + 0.034, 0), Y, 0.0275, 0.008, 0.014, D2, 24, 0.0030); joint(b, v(0, -l, 0), 0.0300, X, false); return b

## Three toes and a spur, the toe joint at the origin and the ground `sole` below it.
static func foot(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var y0: float = -q.sole
	for e: Array in [[-0.46, 0.142, 0.90], [0.0, 0.176, 1.0], [0.46, 0.142, 0.90]]:
		var d := v(sin(e[0]), 0, -cos(e[0])); var L: float = e[1]; var k: float = e[2]; var sd := d.cross(Y)
		var P := [d * 0.004 + Y * -0.004, d * L * 0.32 + Y * 0.004, d * L * 0.62 + Y * (y0 * 0.50), d * L * 0.86 + Y * (y0 + 0.026 * k), d * L * 1.02 + Y * (y0 + 0.018 * k)]; horn(b, P, [0.0235 * k, 0.0215 * k, 0.0190 * k, 0.0170 * k, 0.0120 * k], U, 12)
		for i in 3: # knuckle plates
			var a: Vector3 = P[i].lerp(P[i + 1], 0.16); var c: Vector3 = P[i].lerp(P[i + 1], 0.98); var al := (c - a).normalized(); var up := (Y - al * Y.dot(al)).normalized(); var w: float = [0.0205, 0.0190, 0.0165][i] * k; var h2 := a.distance_to(c) * 0.5
			b.ext([u(-w * 0.80, -h2), u(-w, -h2 * 0.30), u(-w * 0.72, h2 * 0.86), u(0, h2), u(w * 0.72, h2 * 0.86), u(w, -h2 * 0.30), u(w * 0.80, -h2)].map(func(p: Vector2) -> Vector2: return p), 0.006 * k, [0.0270, 0.0245, 0.0215][i] * k, [A, A2, A][i], 0.0034, Transform3D(Basis(al.cross(up), al, up), (a + c) * 0.5), 0.72)
			for g: float in GG: b.cyl(P[i + 1] + sd * g * 0.010 * k, P[i + 1] + sd * g * [0.0225, 0.0205, 0.0180][i] * k, 0.0088 * k, D2, 14, 0.001)
		horn(b, [d * L * 0.94 + Y * (y0 + 0.022 * k), d * L * 1.10 + Y * (y0 + 0.030 * k), d * L * 1.26 + Y * (y0 + 0.018 * k), d * L * 1.36 + Y * (y0 - 0.002)], [0.0135 * k, 0.0125 * k, 0.0080 * k, 0.0008], HORN, 12, 0.72)
		b.blk(d * L * 0.86 + Y * (y0 + 0.007), v(0.026 * k, 0.014, L * 0.34), K, 0.0035, v(0, atan2(-d.x, -d.z), 0)); b.ext(b.rect(0, 0, 0.0026, L * 0.10, 0.0006), 0.0, 0.0010, G, 0.0, b.face(d * L * 0.17 + Y * 0.0275 * k, Y, d))
	horn(b, [v(0, -0.004, 0.010), v(0, -0.014, 0.046), v(0, y0 + 0.032, 0.080), v(0, y0 - 0.001, 0.112)], [0.022, 0.018, 0.012, 0.0008], HORN, 12, 0.75); b.hoop(v(0, -0.010, 0.032), v(0, -0.25, 1).normalized(), 0.0225, 0.006, 0.010, D2, 20, 0.0020)
	b.ball_(Vector3.ZERO, 0.0285, D2, 1.0, 22, 12); return b

# ---------------------------------------------------------------- the head

const SKULL := [[-0.345, 0.0040, 0.2660, 0.2745, 2.0], [-0.290, 0.0220, 0.2020, 0.2690, 2.0], [-0.215, 0.0460, 0.1320, 0.2570, 2.1], [-0.125, 0.0690, 0.0700, 0.2420, 2.1], [-0.035, 0.0850, 0.0320, 0.2230, 2.1], [0.045, 0.0850, 0.0140, 0.1940, 2.1], [0.112, 0.0700, 0.0140, 0.1540, 2.1], [0.160, 0.0460, 0.0250, 0.1120, 2.1], [0.190, 0.0130, 0.0480, 0.0760, 2.0]]
static func skull(b) -> void:
	b.cyl(v(0, -0.045, 0.006), v(0, 0.080, 0.0), 0.030, U, 20, 0.002); for i in 4: b.hoop(v(0, -0.036 + i * 0.022, 0.005), Y, 0.0365, 0.010, 0.012, D2 if i % 2 else K, 22, 0.0024)
	var Q = soft(SKULL); b.body(Q, [-0.345, -0.320, -0.290, -0.255, -0.215, -0.170, -0.125, -0.080, -0.035, 0.005, 0.045, 0.080, 0.112, 0.138, 0.160, 0.176, 0.186, 0.190], 32, A, LAST)
	# one long dome of black glass from the snout to the back of the brow
	b.shell(Q, [[-0.170, 0.455, 0.545], [-0.146, 0.410, 0.590], [-0.090, 0.360, 0.640], [-0.020, 0.325, 0.675], [0.045, 0.300, 0.700], [0.100, 0.280, 0.720], [0.142, 0.262, 0.738], [0.168, 0.262, 0.738], [0.180, 0.300, 0.700]], 24, 0.0040, DARK, 0.006, LAST, 0.0026)
	b.ball_(v(0, 0.0640, -0.1800), 0.0205, DARK, 0.86, 22, 11); b.hoop(v(0, 0.0640, -0.1790), Z, 0.0222, 0.0050, 0.0050, D2, 24, 0.0010)
	# the crest: a keel of plates up the middle, a groove of light down either side
	b.shell(Q, [[-0.338, 0.30, 0.70], [-0.326, 0.26, 0.74], [-0.264, 0.32, 0.68], [-0.204, 0.38, 0.62], [-0.178, 0.44, 0.56]], 12, 0.0056, B, 0.008, LAST, 0.0030)
	for g: float in GG:
		var P := []; for i in 9: var y := lerpf(0.130, -0.300, i / 8.0); var a := 0.5 - g * lerpf(0.240, 0.130, i / 8.0); P.append(LAST * (Q.at(a, y) + Q.out(a, y) * 0.0014)); if i == 8: b.wire(P, 0.0030, G, 6, 3)
		var s := []; for i in 7: var y := lerpf(0.060, -0.255, i / 6.0); var a := 0.5 - g * lerpf(0.330, 0.250, i / 6.0); s.append(LAST * (Q.at(a, y) + Q.out(a, y) * 0.0004)); if i == 6: b.seams(s, LAST.basis * Q.out(0.5 - g * 0.29, -0.09), 0.0022)
		# round sensors: a big one at the cheek, a small one before it, and three pits along the jaw
		b.optic(v(g * 0.0810, 0.0800, -0.0600), v(g * 1.0, 0.02, -0.50), 0.0205, D, 0.62, E); b.hoop(v(g * 0.0800, 0.0800, -0.0595), v(g * 1.0, 0.02, -0.50).normalized(), 0.0290, 0.0050, 0.0120, D2, 26, 0.0016); b.optic(v(g * 0.0625, 0.0620, -0.1200), v(g * 0.80, -0.02, -1.0), 0.0125, D, 0.62, E)
		for i in 3: var f: Transform3D = LAST * _on(b, Q, g * 0.215, -0.030 - i * 0.034, 0.0004); b.ext(range(10).map(func(k: int) -> Vector2: return u(cos(k * TAU / 10), sin(k * TAU / 10)) * (0.0056 - i * 0.0008)), 0.0, 0.0010, G, 0.0002, f)
		# mandibles
		horn(b, [v(g * 0.066, 0.034, -0.050), v(g * 0.075, 0.000, -0.098), v(g * 0.058, -0.022, -0.154), v(g * 0.022, -0.024, -0.200)], [0.0165, 0.0150, 0.0110, 0.0010], A2, 12, 0.60); joint(b, v(g * 0.066, 0.040, -0.036), 0.0195, X, false)
		b.wire([v(g * 0.044, 0.010, 0.010), v(g * 0.058, 0.004, -0.020), v(g * 0.050, 0.016, -0.050)], 0.0052, SINEW); b.sten(12, (LAST * _on(b, Q, 0.5 - g * 0.29, -0.150, 0.0006)).origin, LAST.basis * Q.out(0.5 - g * 0.29, -0.150), 0.030)
	# the lower jaw, hung a finger's width below the skull
	var J = soft([[-0.040, 0.0260, -0.0060, 0.0280, 2.2], [0.010, 0.0400, -0.0160, 0.0220, 2.2], [0.070, 0.0360, -0.0120, 0.0160, 2.2], [0.120, 0.0220, -0.0010, 0.0190, 2.1], [0.146, 0.0070, 0.0090, 0.0170, 2.0]]); b.body(J, [-0.040, -0.015, 0.010, 0.040, 0.070, 0.097, 0.120, 0.136, 0.146], 20, D, LAST); b.vents(b.face(v(0, 0.0030, -0.1420), v(0, -0.35, -1)), 0.024, 0.014, 2)
	for i in 5: b.blk(v((i - 2) * 0.0098, 0.0250 + absf(i - 2.0) * 0.0004, -0.1300 + absf(i - 2.0) * 0.0060), v(0.0050, 0.0130, 0.0060), S, 0.0012)
	b.paint(b.rect(0, 0, 0.018, 0.010), C, LAST * _on(b, Q, 0.5, -0.245, 0.0060))
