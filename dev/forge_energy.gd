extends RefCounted
## Dev only: the five energy weapons, after the equipment sheet. Same frame as dev/forge_guns.gd: metres, muzzle toward -z,
## right side +x. Parts that float, turn or pulse are baked as meshes of their own; src/energy.gd hangs them on the gun.
const Smith := preload("res://dev/smith.gd")
const Guns := preload("res://dev/forge_guns.gd")
const Sights := preload("res://dev/forge_sights.gd")
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
## File name after SM_Weapon_, and the function below that models it.
const LIST := {"Coil": "_coil", "Coil_RingA": "_coil_a", "Coil_RingB": "_coil_b", "Pulse": "_pulse", "Pulse_RingA": "_pulse_a", "Pulse_RingB": "_pulse_b", "Pulse_Core": "_pulse_core",
	"Thermal": "_thermal", "Thermal_Prong": "_thermal_prong", "Thermal_Core": "_thermal_core", "Thermal_Fins": "_thermal_fins", "Chrono": "_chrono", "Chrono_Drum": "_chrono_drum",
	"Gravity": "_gravity", "Gravity_RingA": "_gravity_a", "Gravity_RingB": "_gravity_b"}
static var A = Smith.A; static var A2 = Smith.A2; static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S; static var Br = Smith.Y; static var L = Smith.L
static var Cu = Smith.mt("b4693c", 0.90, 0.32)       # copper windings
static var Cd = Smith.mt("5e3a26", 0.85, 0.42)       # copper that has been hot
static var Tan = Smith.mt("a5865a", 0.25, 0.52)      # anodised panels
static var Wood = Smith.mt("6e4a2e", 0.05, 0.50)     # the Rupturer's grown stock
static var Wood2 = Smith.mt("54371f", 0.05, 0.58)
static var Hole = Smith.mt("050505", 0.0, 0.9)
static var GO = Smith.mt("ff9a40", 0.0, 0.5, 3); static var GB = Smith.mt("58c4ff", 0.0, 0.5, 3); static var GG = Smith.mt("a4ff4c", 0.0, 0.5, 3)
# code 15 is lit glass: the shader makes it bright in the middle and dark at the rim, with something moving inside
static var VO = Smith.mt("ff8a30", 0.0, 0.1, 15); static var VB = Smith.mt("4ab4ff", 0.0, 0.1, 15); static var VG = Smith.mt("86f03c", 0.0, 0.1, 15); static var VV = Smith.mt("b06cff", 0.0, 0.1, 15); static var VW = Smith.mt("ffd08a", 0.0, 0.1, 15)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)

static func bake(put: Callable) -> void: for n: String in LIST: put.call("SM_Weapon_" + n, func(): return make(LIST[n]))
## The kit with a budget: round parts get only the sides their size needs, and small ones no rounded corners.
class Lean extends Smith:
	func turn(pr: Array, m: Array, xf := Transform3D.IDENTITY, segs := 20, bev := 0.0015) -> void:
		var R := 0.0; for p: Array in pr: R = maxf(R, p[1])
		super(pr, m, xf, mini(segs, 8 if R < 0.006 else (10 if R < 0.0125 else (14 if R < 0.020 else (17 if R < 0.032 else 22)))), bev if R > 0.0245 and pr.size() < 10 else 0.0)
	func hoop(p: Vector3, axis: Vector3, r: float, w: float, l: float, m: Array, segs := 22, bev := 0.0012) -> void: super(p, axis, r, w, l, m, segs, bev if l > 0.0125 else 0.0)
	func blk(p: Vector3, size: Vector3, m: Array, bev := 0.003, rot := Vector3.ZERO, taper := Vector2.ONE) -> void: super(p, size, m, bev if maxf(size.x, maxf(size.y, size.z)) > 0.0125 and bev > 0.0011 else 0.0, rot, taper)
	func coil_(P: Array, r: float, m: Array) -> void: super.sweep(P, r, m[0], m[1], Transform3D.IDENTITY, 4, 1)
static func make(f: String): var b = Lean.new(); Callable(load("res://dev/forge_energy.gd"), f).call(b); return b

# ---- shared pieces

## Outline for arc(): w across the ring, h along its axis, corners cut by c.
static func prof(w: float, h: float, c := 0.0) -> Array: return Smith.rect(0, 0, w, h, c)
## A bar bent round `ax`: from angle a0 to a1, measured from `up`. `pr` is its outline as (outward, along the axis).
static func arc(b, c: Vector3, ax: Vector3, r: float, a0: float, a1: float, pr: Array, m: Array, n := 10, up := Y) -> void:
	var z := ax.normalized(); var x := (up - z * up.dot(z)).normalized(); var w := z.cross(x); var mid := Vector2.ZERO; var big := 0.0; var k := pr.size()
	for i in k: mid += pr[i] / k; big = maxf(big, pr[i].distance_to(pr[(i + 1) % k]))
	var lit: bool = int(m[1].x * 0.5) & 3 == 3
	for q in k:
		var p: Vector2 = pr[q]; var o: Vector2 = pr[(q + 1) % k]; var e := o - p; var nn := Vector2(e.y, -e.x).normalized(); if nn.dot((p + o) * 0.5 - mid) < 0.0: nn = -nn
		var mm: Array = m if lit or e.length() > big * 0.42 else Smith.edge(m)
		for i in n:
			var t0 := lerpf(a0, a1, i / float(n)); var t1 := lerpf(a0, a1, (i + 1) / float(n)); var d0 := x * cos(t0) + w * sin(t0); var d1 := x * cos(t1) + w * sin(t1)
			b.emit([c + d0 * (r + p.x) + z * p.y, c + d1 * (r + p.x) + z * p.y, c + d1 * (r + o.x) + z * o.y, c + d0 * (r + o.x) + z * o.y], [d0 * nn.x + z * nn.y, d1 * nn.x + z * nn.y, d1 * nn.x + z * nn.y, d0 * nn.x + z * nn.y], (d0 + d1) * nn.x + z * nn.y * 2.0, mm, Transform3D.IDENTITY,
				[Vector2(t0 * r, p.x + p.y), Vector2(t1 * r, p.x + p.y), Vector2(t1 * r, o.x + o.y), Vector2(t0 * r, o.x + o.y)])
	if absf(a1 - a0) > TAU - 0.01: return
	for t: float in [a0, a1]:
		var d := x * cos(t) + w * sin(t); var out := (w * cos(t) - x * sin(t)) * (-1.0 if t == minf(a0, a1) else 1.0); var P := []; var N := []
		for p: Vector2 in pr: P.append(c + d * (r + p.x) + z * p.y); N.append(out)
		b.emit(P, N, out, m, Transform3D.IDENTITY)
## Wire wound round the line from a to c.
static func coil(b, a: Vector3, c: Vector3, r: float, turns: float, wr: float, m: Array, n := 12, r2 := -1.0) -> void:
	var f: Transform3D = b.along(a, c); var l := a.distance_to(c); var P := []; n = mini(n, 8 if r < 0.0125 else (10 if r < 0.02 else 13)); var k := int(turns * n)
	for i in k + 1: var t := i / float(k); var q := t * turns * TAU; var R := lerpf(r, r if r2 < 0.0 else r2, t); P.append(f * v(cos(q) * R, t * l, sin(q) * R))
	b.coil_(P, wr, m)
## Lit glass between two turned caps, with thin guard bars round it. k is how much of each end the caps take.
static func vial(b, a: Vector3, c: Vector3, r: float, g: Array, m = D, bars := 3, k0 := 0.17, k1 := 0.15, segs := 20) -> void:
	var f: Transform3D = b.along(a, c); var h: Transform3D = b.along(c, a); var l := a.distance_to(c)
	b.turn([[l * k0 * 0.8, 0.0], [l * k0 * 0.8, r * 0.90], [l * (1.0 - k1 * 0.8), r * 0.90], [l * (1.0 - k1 * 0.8), 0.0]], g, f, segs, 0.0)
	for e: Array in [[f, k0], [h, k1]]:
		var w: float = l * e[1]; b.turn([[0.0, 0.0], [0.0, r * 0.76], [w * 0.22, r * 1.03], [w * 0.62, r * 1.03], [w * 0.70, r * 0.93], [w * 0.80, r * 0.93], [w * 0.84, r * 1.06], [w, r * 1.06], [w, r * 0.88]], m, e[0], segs, 0.0)
	for i in bars: var t := i * TAU / bars + 0.5; var d := v(cos(t) * r * 0.96, 0, sin(t) * r * 0.96); b.cyl(f * (d + Y * l * k0 * 0.9), f * (d + Y * l * (1.0 - k1 * 0.9)), r * 0.075, m, 6)
## Chamfered beam along z through sections [z, y0, y1, half width below, half width above, corner cut].
static func beam(b, secs: Array, m: Array, bev := 0.003, x := 0.0) -> void:
	for i in secs.size() - 1:
		var P := []
		for s: Array in [secs[i], secs[i + 1]]:
			var c: float = s[5]
			for g: float in [-1.0, 1.0]: P.append_array([v(x + g * (s[4] - c), s[2], s[0]), v(x + g * s[4], s[2] - c, s[0]), v(x + g * s[3], s[1] + c, s[0]), v(x + g * (s[3] - c), s[1], s[0])])
		b.hull(P, m, bev)
## Grown shape: smooth skin through [z, y, half width, half height], square to the path.
static func flow(b, P: Array, m: Array, segs := 14, sub := 4, sq := 0.8) -> void:
	var rows := []; var n := P.size()
	var at := func(i: int, t: float) -> Array:
		var a: Array = P[maxi(i - 1, 0)]; var c: Array = P[i]; var d: Array = P[mini(i + 1, n - 1)]; var e: Array = P[mini(i + 2, n - 1)]; var o := []
		for k in 4: o.append(0.5 * (2.0 * c[k] + (d[k] - a[k]) * t + (2.0 * a[k] - 5.0 * c[k] + 4.0 * d[k] - e[k]) * t * t + (3.0 * c[k] - a[k] - 3.0 * d[k] + e[k]) * t * t * t))
		return o
	for i in n - 1:
		for q in sub + (1 if i == n - 2 else 0):
			var t := q / float(sub); var o: Array = at.call(i, t); var a: Array = at.call(i, maxf(t - 0.05, 0.0)); var c: Array = at.call(i, minf(t + 0.05, 1.0))
			var d := Vector2(c[0] - a[0], c[1] - a[1]).normalized(); var up := v(0, d.x, -d.y); var row := PackedVector3Array()
			for k in segs: var g := k * TAU / segs; var cx := signf(cos(g)) * pow(absf(cos(g)), sq); var cy := signf(sin(g)) * pow(absf(sin(g)), sq); row.append(v(cx * o[2], o[1], o[0]) + up * cy * o[3])
			rows.append(row)
	b.skin(rows, m[0], m[1])
## Mitred frame round an opening, on the xy plane of f.
static func bezel(b, f: Transform3D, w: float, h: float, t: float, d: float, m: Array, cut := 0.35) -> void:
	var o: Array = Smith.rect(0, 0, w + t * 2.0, h + t * 2.0, minf(w, h) * cut + t * 0.5); var i: Array = Smith.rect(0, 0, w, h, minf(w, h) * cut)
	for q in 8: b.ext([o[q], o[(q + 1) % 8], i[(q + 1) % 8], i[q]], 0.0, d, m, 0.0, f)
## Trefoil of copper and glass: a bobbin with real windings, lying along `ax`.
static func bobbin(b, p: Vector3, ax: Vector3, l: float, r: float, m = Cu, turns := 7.0) -> void:
	var a := p - ax * l * 0.5; var c := p + ax * l * 0.5; b.cyl(a, c, r * 0.72, Cd, 12)
	for e: Array in [[a, ax], [c, -ax]]: b.turn([[0.0, 0.0], [0.0, r * 0.9], [l * 0.03, r * 1.12], [l * 0.12, r * 1.12], [l * 0.12, r * 0.6]], D, b.along(e[0], e[0] + e[1]), 14, 0.0006)
	coil(b, a + ax * l * 0.14, c - ax * l * 0.14, r * 0.84, turns, l * 0.36 / turns, m, 10)

# ---- SCL-8 Solaris Coil-Lance

static func _coil(b) -> void:
	var y := 0.030; var o := v(0, y, 0)
	# two shells with an open chamber between them
	b.ext([u(-0.027, 0.047), u(0.027, 0.047), u(0.027, 0.058), u(0.0145, 0.076), u(-0.0145, 0.076), u(-0.027, 0.058)], -0.128, 0.170, A, 0.0028)
	b.ext([u(-0.027, 0.013), u(0.027, 0.013), u(0.0255, -0.007), u(0.0165, -0.022), u(-0.0165, -0.022), u(-0.0255, -0.007)], -0.128, 0.170, A, 0.0028)
	for e: Array in [[-0.128, -0.104], [0.036, 0.064], [0.124, 0.170]]: b.blk(v(0, y, (e[0] + e[1]) / 2), v(0.052, 0.0345, e[1] - e[0] - 0.001), A2, 0.0024)
	b.ext(b.rect(0, y, 0.050, 0.092, 0.014), 0.168, 0.178, D, 0.002)
	vial(b, v(0, y, -0.105), v(0, y, 0.037), 0.0178, VG, D, 0, 0.09, 0.09, 22); coil(b, v(0, y, -0.090), v(0, y, 0.022), 0.0186, 6.0, 0.0016, Br, 14)
	vial(b, v(0, y, 0.063), v(0, y, 0.125), 0.0125, VG, D2, 4, 0.16, 0.16, 16)
	for g: float in [-1.0, 1.0]:
		bezel(b, b.face(v(g * 0.0264, y, -0.034), X * g), 0.134, 0.0310, 0.0040, 0.0030, D, 0.42); bezel(b, b.face(v(g * 0.0264, y, 0.094), X * g), 0.054, 0.0240, 0.0034, 0.0026, D, 0.4)
		b.solar(b.face(v(g * 0.0207, 0.0672, 0.128), v(g * 0.82, 0.57, 0)), 0.064, 0.0150, 6, 1)
		b.caps([v(g * 0.027, 0.053, -0.116), v(g * 0.027, 0.006, -0.116), v(g * 0.027, 0.053, 0.050), v(g * 0.027, 0.006, 0.050), v(g * 0.027, 0.053, 0.158), v(g * 0.027, 0.006, 0.158)], X * g, 0.0042, S)
		b.sten(32, v(g * 0.0267, -0.0005, 0.104), X * g, 0.070); b.sten(42, v(g * 0.0252, -0.0078, -0.040), v(g, -0.5, 0), 0.090); b.sten(37, v(g * 0.0272, 0.0535, 0.106), X * g, 0.062)
	# coil housing between the body and the open barrel
	b.turn([[0.0, 0.0], [0.0, 0.0290], [0.002, 0.0385], [0.012, 0.0410], [0.017, 0.0410], [0.019, 0.0350], [0.027, 0.0350], [0.029, 0.0400], [0.040, 0.0400], [0.042, 0.0350], [0.050, 0.0350], [0.052, 0.0385], [0.062, 0.0370], [0.066, 0.0250], [0.066, 0.0]], D, b.along(v(0, y, -0.126), v(0, y, -1)), 28, 0.0012)
	coil(b, v(0, y, -0.1455), v(0, y, -0.1525), 0.0362, 3.0, 0.0013, Cu, 18); coil(b, v(0, y, -0.1685), v(0, y, -0.1755), 0.0362, 3.0, 0.0013, Cu, 18)
	b.hoop(v(0, y, -0.191), Z, 0.0265, 0.006, 0.010, Br, 24, 0.001)
	# the lit core: a cone for every ring that floats over it
	var P := [[0.0, 0.0], [0.0, 0.0150]]
	for i in 6: P.append_array([[0.008 + i * 0.046, 0.0125], [0.036 + i * 0.046, 0.0205], [0.041 + i * 0.046, 0.0205]])
	P.append_array([[0.292, 0.0120], [0.306, 0.0140], [0.306, 0.0]]); b.turn(P, VO, b.along(v(0, y, -0.190), v(0, y, -1)), 18, 0.0)
	for i in 6: b.hoop(v(0, y, -0.2285 - i * 0.046), Z, 0.0218, 0.003, 0.0040, Cu, 18, 0.0)
	# rails above and below
	for g: float in [-1.0, 1.0]:
		var q := func(z: float, h: float) -> Vector2: return u(z, y + g * h)
		b.side([q.call(-0.108, 0.038), q.call(-0.108, 0.056), q.call(-0.515, 0.053), q.call(-0.515, 0.040)], 0.0100, A, 0.0026)
		b.side([q.call(-0.500, 0.038), q.call(-0.500, 0.054), q.call(-0.560, 0.066), q.call(-0.586, 0.061), q.call(-0.548, 0.038)], 0.0105, A, 0.0028)
		b.blk(v(0, y + g * 0.0385, -0.345), v(0.0130, 0.0022, 0.270), Cu, 0.0006); b.blk(v(0, y + g * 0.0480, -0.130), v(0.0270, 0.0200, 0.044), D, 0.003)
		for s: float in [-1.0, 1.0]:
			Guns.slot(b, v(s * 0.0100, y + g * 0.0468, -0.330), X * s, 0.200, 0.0045); b.caps([v(s * 0.0100, y + g * 0.0470, -0.212), v(s * 0.0100, y + g * 0.0465, -0.448), v(s * 0.0105, y + g * 0.0500, -0.530)], X * s, 0.0034, S)
		b.blk(v(0, y + g * 0.0330, -0.507), v(0.0150, 0.0220, 0.0260), D, 0.0024)
	# front collar and barrel
	b.turn([[0.0, 0.0165], [0.0, 0.0255], [0.004, 0.0285], [0.012, 0.0285], [0.014, 0.0250], [0.019, 0.0250], [0.021, 0.0285], [0.032, 0.0285], [0.036, 0.0215]], D, b.along(v(0, y, -0.488), v(0, y, -1)), 26, 0.0012)
	b.turn([[0.0, 0.0], [0.0, 0.0200], [0.006, 0.0212], [0.016, 0.0212], [0.020, 0.0190], [0.108, 0.0178], [0.114, 0.0196], [0.126, 0.0196], [0.128, 0.0185], [0.128, 0.0135], [0.060, 0.0120]], Cu, b.along(v(0, y, -0.520), v(0, y, -1)), 26, 0.0010)
	b.turn([[0.126, 0.0134], [0.080, 0.0118], [0.080, 0.0]], VW, b.along(v(0, y, -0.520), v(0, y, -1)), 20, 0.0)
	for i in 4: var t := i * TAU / 4 + PI / 4; var d := v(cos(t), sin(t), 0); b.ext(b.rect(0, 0, 0.060, 0.0044, 0.002), 0.0, 0.0006, GO, 0.0, b.face(o + d * 0.0183 + Z * -0.585, d, d.cross(Z)))
	# rubber hand rest under the lower rail
	b.side([u(-0.166, -0.022), u(-0.330, -0.021), u(-0.322, -0.046), u(-0.304, -0.056), u(-0.188, -0.057), u(-0.168, -0.046)], 0.0175, K, 0.006)
	for i in 8: b.blk(v(0, -0.0395, -0.186 - i * 0.0175), v(0.0368, 0.0270, 0.0075), K, 0.0)
	# the asymmetric charging chamber
	var n0 := v(-0.003, -0.020, -0.050); var n1 := v(-0.016, -0.136, -0.108); var dn := (n1 - n0).normalized()
	b.turn([[-0.004, 0.0], [-0.004, 0.0200], [0.010, 0.0215], [0.012, 0.0190], [0.018, 0.0190], [0.020, 0.0215], [0.026, 0.0215], [0.028, 0.0190], [0.034, 0.0190]], D2, b.along(n0, n1), 22, 0.0010); vial(b, n0 + dn * 0.026, n1, 0.0262, VG, D, 4, 0.16, 0.20, 24)
	for i in 2: b.hoop(n0 + dn * (0.062 + i * 0.022), dn, 0.0252, 0.002, 0.0026, Br, 20, 0.0)
	b.sten(43, n0 + dn * 0.0350 + v(-0.0272, 0.006, 0.0), v(-1, -0.12, -0.05), 0.030, -dn)
	b.wire([v(-0.020, -0.026, -0.062), v(-0.036, -0.022, -0.092), v(-0.040, 0.000, -0.128), v(-0.034, 0.012, -0.150)], 0.0042, K); b.wire([v(0.018, -0.028, -0.060), v(0.034, -0.026, -0.094), v(0.040, -0.004, -0.130), v(0.034, 0.010, -0.150)], 0.0038, Cd)
	# vials behind the sight, splayed so the eye sees between them, each backed by a fin of solar cells
	for e: Array in [[-1.0, 0.088, 0.30], [1.0, 0.126, 0.62]]:
		var a := v(e[0] * 0.0120, 0.0700, e[1]); var d := v(e[0] * 0.46, 1.0, e[2]).normalized(); var c := a + d * 0.066
		b.cyl(a - d * 0.004, a + d * 0.010, 0.0135, D, 18, 0.0014); vial(b, a + d * 0.006, c, 0.0112, VG, D2, 3, 0.18, 0.18, 16); var s: Vector3 = d.cross(v(0, 0, 1)).normalized() * e[0]
		b.solar(b.face(a + d * 0.040 + s * -0.0150, s, d), 0.018, 0.042, 2, 4); b.blk(a + d * 0.016 + s * -0.0140, v(0.010, 0.008, 0.012), D, 0.0015)
	# optic
	var t0: Transform3D = b.along(v(0, 0.1275, 0.030), v(0, 0.1275, -1)); b.turn([[0.0, 0.0196], [0.0, 0.0236], [0.004, 0.0248], [0.018, 0.0248], [0.020, 0.0232], [0.030, 0.0232], [0.032, 0.0256], [0.058, 0.0256], [0.060, 0.0236], [0.070, 0.0240], [0.074, 0.0262], [0.094, 0.0262], [0.096, 0.0250], [0.096, 0.0210], [0.0, 0.0196]], A2, t0, 30, 0.0012)
	b.hoop(v(0, 0.1275, 0.026), Z, 0.0256, 0.002, 0.010, K, 28, 0.0012); b.hoop(v(0, 0.1275, -0.063), Z, 0.0270, 0.002, 0.006, D, 28, 0.001)
	b.blk(v(0, 0.0900, -0.018), v(0.0240, 0.0270, 0.0560), D, 0.003, Vector3.ZERO, Vector2(0.84, 0.92)); b.blk(v(0, 0.0800, -0.018), v(0.0350, 0.0100, 0.0640), D2, 0.0026)
	b.cyl(v(0, 0.150, -0.016), v(0, 0.160, -0.016), 0.0098, D, 16, 0.001); b.cyl(v(-0.022, 0.1275, -0.016), v(-0.036, 0.1275, -0.016), 0.0098, D, 16, 0.001); b.blk(v(0.0265, 0.1275, -0.016), v(0.008, 0.018, 0.024), D, 0.002)
	b.caps([v(0.0175, 0.080, -0.036), v(0.0175, 0.080, 0.002)], X, 0.0046, S); b.caps([v(-0.0175, 0.080, -0.036), v(-0.0175, 0.080, 0.002)], -X, 0.0046, S)
	# stock, grip, trigger
	Guns.thumbhole(b, 0.176, 0.352, 0.060, -0.084); b.blk(v(0, 0.0645, 0.284), v(0.0390, 0.0200, 0.1080), K, 0.006)
	for g: float in [-1.0, 1.0]: b.ext([u(-0.014, 0.010), u(0.014, 0.010), u(0.006, -0.012), u(-0.006, -0.012)], 0.0, 0.0010, D, 0.0, b.face(v(g * 0.0188, 0.0065, 0.326), X * g))
	Guns.grip(b, 0.082, 0.110); Guns.guard(b, -0.012, 0.076, -0.052)
static func _coil_ring(b, z: float) -> void: # one floating ring: copper, a lit inner edge, three magnets
	var o := v(0, 0, z); b.hoop(o, Z, 0.0335, 0.0058, 0.0084, Cu, 22, 0.0011); arc(b, o, Z, 0.0268, 0.0, TAU, prof(0.0016, 0.0050), GO, 20)
	for i in 3: var t := i * TAU / 3; b.blk(o + v(cos(t), sin(t), 0) * 0.0335, v(0.0070, 0.0110, 0.0120), D, 0.0012, v(0, 0, t))
static func _coil_a(b) -> void: for i in 3: _coil_ring(b, -0.2285 - i * 0.092)
static func _coil_b(b) -> void: for i in 3: _coil_ring(b, -0.2745 - i * 0.092)

# ---- PAR-4 Pulse-Arc Resonator

static func _pulse(b) -> void:
	var y := 0.030; var C := v(0, y, -0.030)
	# drum round the containment core
	b.hoop(C, X, 0.0540, 0.0150, 0.0300, D2, 32, 0.002)
	for g: float in [-1.0, 1.0]:
		b.turn([[0.0, 0.0380], [0.0, 0.0600], [0.020, 0.0600], [0.026, 0.0545], [0.026, 0.0470], [0.022, 0.0450], [0.022, 0.0385], [0.0, 0.0380]], A, b.along(C + X * g * 0.0120, C + X * g), 32, 0.0022); b.hoop(C + X * g * 0.0360, X, 0.0452, 0.0060, 0.0050, D, 30, 0.0012)
		arc(b, C + X * g * 0.0330, X, 0.0395, 0.0, TAU, prof(0.0020, 0.0040), GB, 26)
		for i in 8: var t := i * TAU / 8 + 0.2; b.cap(C + v(g * 0.0380, cos(t) * 0.0512, sin(t) * 0.0512), X * g, 0.0034, S)
	# frame: a block ahead of the drum carries the shells, the receiver sits behind it
	b.ext(b.rect(0, y, 0.0620, 0.1420, 0.018), -0.116, -0.082, A2, 0.003); b.ext(b.rect(0, y, 0.0540, 0.0760, 0.014), -0.124, -0.114, D, 0.002)
	b.cyl(v(0, y, -0.120), v(0, y, -0.062), 0.0220, S, 20, 0.001); coil(b, v(0, y, -0.080), v(0, y, -0.066), 0.0225, 4.0, 0.0016, Cu, 16)
	beam(b, [[0.014, -0.024, 0.090, 0.0230, 0.0230, 0.008], [0.060, -0.020, 0.092, 0.0275, 0.0230, 0.010], [0.146, -0.006, 0.078, 0.0250, 0.0200, 0.008]], A, 0.003)
	for g: float in [-1.0, 1.0]:
		b.ext(b.rect(0, 0, 0.074, 0.0260, 0.005), 0.0, 0.0030, A2, 0.0014, b.face(v(g * 0.0268, y + 0.004, 0.096), v(g, 0.06, 0.03))); b.cyl(v(g * 0.0225, y, 0.018), v(g * 0.0225, y, 0.060), 0.0115, D2, 16, 0.001); coil(b, v(g * 0.0225, y, 0.026), v(g * 0.0225, y, 0.052), 0.0118, 5.0, 0.0018, Cu, 12)
		b.ext([u(-0.014, -0.008), u(0.014, -0.006), u(0.004, 0.012)], 0.0, 0.0012, K, 0.0, b.face(v(g * 0.0250, 0.074, 0.050), v(g, 0.12, 0)))
		b.sten(33, v(g * 0.0300, y + 0.0055, 0.098), v(g, 0.06, 0.03), 0.058, Y, A2); b.sten(38, v(g * 0.0263, 0.0040, 0.100), v(g, -0.04, 0.03), 0.070)
		b.caps([v(g * 0.0262, 0.066, 0.076), v(g * 0.0250, 0.000, 0.076), v(g * 0.0245, 0.064, 0.134), v(g * 0.0245, 0.002, 0.134)], X * g, 0.0040, S)
	# clam shells
	for s: float in [1.0, -1.0]:
		var m := func(z: float, a: float, c: float, w0: float, w1: float, k: float) -> Array: return [z, y + a, y + c, w0, w1, k] if s > 0.0 else [z, y - c, y - a, w1, w0, k]
		beam(b, [m.call(-0.088, 0.044, 0.070, 0.0340, 0.0300, 0.006), m.call(-0.120, 0.037, 0.094, 0.0360, 0.0220, 0.010), m.call(-0.158, 0.036, 0.090, 0.0360, 0.0220, 0.010), m.call(-0.430, 0.033, 0.055, 0.0250, 0.0160, 0.006)], A, 0.0032)
		beam(b, [m.call(-0.186, 0.0480, 0.0800, 0.0352, 0.0258, 0.004), m.call(-0.376, 0.0400, 0.0580, 0.0290, 0.0208, 0.003)], Tan, 0.0014) # inlay
		beam(b, [m.call(-0.126, 0.0345, 0.0480, 0.0374, 0.0374, 0.004), m.call(-0.290, 0.0335, 0.0440, 0.0332, 0.0332, 0.003), m.call(-0.312, 0.0335, 0.0385, 0.0322, 0.0322, 0.002)], D2, 0.0016)
		b.blk(v(0, y + s * 0.0328, -0.265), v(0.0300, 0.0034, 0.2900), D, 0.001); b.blk(v(0, y + s * 0.0308, -0.265), v(0.0070, 0.0016, 0.2820), GB, 0.0)
		b.ext(b.rect(0, y + s * 0.0440, 0.0380, 0.0160, 0.004), -0.4312, -0.4260, D, 0.0010); b.ext(b.rect(0, y + s * 0.0440, 0.0260, 0.0070, 0.002), -0.4340, -0.4300, GB, 0.0); b.blk(v(0, y + s * 0.0330, -0.4130), v(0.0320, 0.0050, 0.0420), GB, 0.0012)
		for g: float in [-1.0, 1.0]:
			for i in 13: b.blk(v(g * 0.0170, y + s * 0.0290, -0.1420 - i * 0.0200), v(0.0044, 0.0090, 0.0070), D, 0.0008) # teeth that reach for the rings
			b.caps([v(g * 0.0333, y + s * 0.0560, -0.196), v(g * 0.0262, y + s * 0.0480, -0.368), v(g * 0.0320, y + s * 0.0600, -0.142)], v(g, s * 0.25, 0), 0.0040, S)
			Guns.slot(b, v(g * 0.0300, y + s * 0.0720, -0.142), v(g, s * 0.30, 0), 0.026, 0.0080)
	b.sten(38, v(-0.0318, y + 0.0600, -0.2700), v(-1, 0.27, -0.03), 0.096, Y, Tan); b.sten(33, v(0.0318, y + 0.0600, -0.2700), v(1, 0.27, -0.03), 0.090, Y, Tan); b.sten(43, v(-0.0318, y - 0.0590, -0.262), v(-1, -0.27, -0.03), 0.080, Y, Tan)
	# glowing axis: the arc starts here
	b.turn([[0.0, 0.0], [0.0, 0.0095], [0.250, 0.0070], [0.292, 0.0020], [0.292, 0.0]], VB, b.along(v(0, y, -0.122), v(0, y, -1)), 14, 0.0)
	# twin induction tubes over the top; the sight window hangs between them
	for g: float in [-1.0, 1.0]:
		b.sweep([v(g * 0.0165, 0.100, -0.104), v(g * 0.0200, 0.130, -0.080), v(g * 0.0225, 0.1460, -0.036), v(g * 0.0225, 0.1450, 0.010), v(g * 0.0200, 0.122, 0.052), v(g * 0.0165, 0.088, 0.074)], 0.0072, VB[0], VB[1], Transform3D.IDENTITY, 10, 4)
		for e: Array in [[v(g * 0.0165, 0.100, -0.104), v(g * 0.0195, 0.126, -0.084)], [v(g * 0.0165, 0.086, 0.075), v(g * 0.0192, 0.114, 0.059)]]: b.cyl(e[0], e[1], 0.0100, D, 14, 0.001)
		b.hoop(v(g * 0.0225, 0.1470, -0.013), Z, 0.0098, 0.004, 0.026, D, 14, 0.001)
	b.blk(v(0, 0.1235, -0.013), v(0.0440, 0.0070, 0.0240), D, 0.0016); b.blk(v(0, 0.1100, -0.013), v(0.0140, 0.0300, 0.0200), D2, 0.002)
	for g: float in [-1.0, 1.0]: b.blk(v(g * 0.0205, 0.1330, -0.013), v(0.0036, 0.0190, 0.0220), D, 0.0008)
	# capacitor bulb
	b.turn([[0.0, 0.0], [0.0, 0.0220], [0.010, 0.0240], [0.012, 0.0205], [0.017, 0.0205], [0.019, 0.0235], [0.026, 0.0235], [0.028, 0.0200], [0.040, 0.0200]], D2, b.along(v(0, -0.024, -0.058), v(0, -0.140, -0.024)), 22, 0.0011); vial(b, v(0, -0.051, -0.050), v(0, -0.152, -0.020), 0.0300, VB, D, 0, 0.13, 0.17, 26)
	coil(b, v(0, -0.0665, -0.0454), v(0, -0.134, -0.0253), 0.0284, 2.5, 0.0016, D, 16)
	b.wire([v(-0.0230, 0.006, -0.090), v(-0.0400, -0.020, -0.082), v(-0.0360, -0.044, -0.066), v(-0.0200, -0.044, -0.056)], 0.0040, K); b.wire([v(0.0230, 0.006, -0.090), v(0.0400, -0.018, -0.084), v(0.0360, -0.040, -0.068), v(0.0200, -0.040, -0.057)], 0.0040, K)
	# grown grip, and the loop that sweeps forward to the bulb
	flow(b, [[0.070, 0.002, 0.0150, 0.0240], [0.079, -0.028, 0.0155, 0.0190], [0.089, -0.055, 0.0165, 0.0205], [0.097, -0.082, 0.0160, 0.0180], [0.108, -0.112, 0.0170, 0.0210]], K, 14, 4, 0.7)
	for i in 5: b.blk(v(0, -0.030 - i * 0.0165, 0.0640 + i * 0.0052), v(0.0270, 0.0080, 0.0100), K, 0.003, v(-0.30, 0, 0))
	flow(b, [[0.122, -0.106, 0.0155, 0.0100], [0.088, -0.122, 0.0160, 0.0090], [0.045, -0.124, 0.0140, 0.0068], [0.010, -0.114, 0.0135, 0.0075], [-0.008, -0.104, 0.0140, 0.0100]], A2, 12, 4, 0.7); Guns.guard(b, -0.002, 0.070, -0.050)
	# stock
	b.side([u(0.140, 0.040), u(0.140, 0.076), u(0.350, 0.080), u(0.350, 0.042)], 0.0205, A, 0.004); b.side([u(0.308, 0.050), u(0.350, 0.050), u(0.350, -0.034), u(0.322, -0.040)], 0.0195, A, 0.0036)
	b.side([u(0.104, -0.116), u(0.124, -0.090), u(0.322, 0.020), u(0.322, -0.018)], 0.0135, A2, 0.0034); b.side([u(0.146, 0.044), u(0.170, 0.044), u(0.160, 0.020), u(0.146, 0.010)], 0.0190, A2, 0.003)
	b.side([u(0.176, 0.074), u(0.186, 0.092), u(0.280, 0.094), u(0.292, 0.076), u(0.286, 0.060), u(0.182, 0.058)], 0.0222, K, 0.005); Guns.butt(b, 0.350, -0.042, 0.084)
	for g: float in [-1.0, 1.0]: b.solar(b.face(v(g * 0.0200, 0.0480, 0.232), X * g), 0.092, 0.0110, 8, 1); b.caps([v(g * 0.0198, 0.004, 0.336), v(g * 0.0198, -0.024, 0.338), v(g * 0.0206, 0.066, 0.334)], X * g, 0.0046, S)
static func _pulse_ring(b, z: float, turn := 0.0) -> void: # an induction ring in three pieces, so you can see it turn
	for i in 3:
		var a := turn + i * TAU / 3; arc(b, v(0, 0, z), Z, 0.0190, a, a + 1.72, prof(0.0130, 0.0062), S, 5); arc(b, v(0, 0, z), Z, 0.0120, a + 0.1, a + 1.62, prof(0.0014, 0.0040), GB, 4)
static func _pulse_a(b) -> void: for i in 6: _pulse_ring(b, -0.1420 - i * 0.0400, i * 0.35)
static func _pulse_b(b) -> void: for i in 6: _pulse_ring(b, -0.1620 - i * 0.0400, -i * 0.35)
static func _pulse_core(b) -> void: # the caged particle ball
	b.ball_(Vector3.ZERO, 0.0325, VB, 1.0, 20, 12); for e: Array in [[v(1, 0.5, 0.2), 0.0], [v(1, -0.6, 0.3), 1.0]]: arc(b, Vector3.ZERO, e[0], 0.0338, 0.0, TAU, prof(0.0016, 0.0042), D, 22)
	for g: float in [-1.0, 1.0]: b.cyl(X * g * 0.0290, X * g * 0.0372, 0.0075, S, 12, 0.001); b.cap(X * g * 0.0372, X * g, 0.0050, D)

# ---- TBR-12 Thermal Beam Rupturer

static func _thermal(b) -> void:
	var y := 0.030; var C := v(0, y, -0.030)
	# housing round the power core: open to the sides, closed in front and behind
	b.hoop(C, X, 0.0560, 0.0130, 0.0260, Cd, 34, 0.002)
	for g: float in [-1.0, 1.0]:
		b.turn([[0.0, 0.0420], [0.0, 0.0620], [0.016, 0.0620], [0.022, 0.0570], [0.022, 0.0500], [0.016, 0.0465], [0.012, 0.0420], [0.0, 0.0420]], A, b.along(C + X * g * 0.0100, C + X * g), 34, 0.0022); b.hoop(C + X * g * 0.0240, X, 0.0478, 0.0050, 0.0050, Br, 32, 0.0012)
		for i in 10: var t := i * TAU / 10; b.cap(C + v(g * 0.0320, cos(t) * 0.0535, sin(t) * 0.0535), X * g, 0.0030, S)
	# front: cheeks, copper emitter, throat
	beam(b, [[-0.072, -0.026, 0.086, 0.0230, 0.0230, 0.010], [-0.104, -0.012, 0.072, 0.0260, 0.0260, 0.012]], A2, 0.003)
	b.turn([[0.0, 0.0], [0.0, 0.0340], [0.008, 0.0340], [0.010, 0.0290], [0.016, 0.0290], [0.018, 0.0320], [0.024, 0.0320], [0.026, 0.0265], [0.033, 0.0265], [0.035, 0.0290], [0.041, 0.0290], [0.043, 0.0240], [0.052, 0.0240], [0.054, 0.0255], [0.062, 0.0235], [0.064, 0.0170], [0.040, 0.0130]], Br, b.along(v(0, y, -0.100), v(0, y, -1)), 26, 0.0010)
	coil(b, v(0, y, -0.1105), v(0, y, -0.1155), 0.0298, 2.0, 0.0013, Cu, 18); coil(b, v(0, y, -0.1265), v(0, y, -0.1325), 0.0273, 2.5, 0.0012, Cu, 18); coil(b, v(0, y, -0.1435), v(0, y, -0.1515), 0.0248, 3.0, 0.0012, Cu, 16)
	b.turn([[0.0635, 0.0168], [0.0420, 0.0128], [0.0420, 0.0]], VW, b.along(v(0, y, -0.100), v(0, y, -1)), 20, 0.0); b.turn([[0.040, 0.0], [0.040, 0.0075], [0.076, 0.0050], [0.090, 0.0]], VO, b.along(v(0, y, -0.100), v(0, y, -1)), 14, 0.0)
	# hand rest under the fork
	b.side([u(-0.064, -0.034), u(-0.240, -0.032), u(-0.250, -0.038), u(-0.226, -0.050), u(-0.110, -0.064), u(-0.066, -0.054)], 0.0165, K, 0.006); for i in 7: b.blk(v(0, -0.0480 + i * 0.0012, -0.106 - i * 0.0165), v(0.0350, 0.0210, 0.0070), K, 0.003, v(-0.08, 0, 0))
	b.blk(v(0, -0.032, -0.078), v(0.0280, 0.0200, 0.0320), D, 0.003); b.blk(v(0, -0.028, -0.222), v(0.0120, 0.0100, 0.0240), D, 0.002)
	# back: receiver, projector, trigger
	beam(b, [[0.016, -0.020, 0.084, 0.0240, 0.0200, 0.008], [0.056, -0.010, 0.082, 0.0245, 0.0185, 0.009], [0.104, 0.010, 0.066, 0.0210, 0.0160, 0.008]], A, 0.003)
	b.ext([u(-0.012, 0.0), u(0.012, 0.0), u(0.008, 0.012), u(-0.008, 0.012)], 0.004, 0.044, D, 0.002, Transform3D(Basis(), v(0, 0.082, 0))); b.blk(v(0, 0.0950, 0.014), v(0.0190, 0.0050, 0.0180), D2, 0.001); b.ext(b.rect(0, 0, 0.0130, 0.0080, 0.002), 0.0, 0.0010, VW, 0.0, b.face(v(0, 0.0976, 0.012), v(0, 1, -0.2), F))
	for g: float in [-1.0, 1.0]:
		b.blk(v(g * 0.0118, 0.0960, 0.014), v(0.0036, 0.0130, 0.0240), D, 0.0010); b.ext(b.rect(0, 0, 0.0560, 0.0260, 0.006), 0.0, 0.0026, A2, 0.0012, b.face(v(g * 0.0242, 0.0400, 0.054), v(g, 0.08, 0.03)))
		b.sten(34, v(g * 0.0270, 0.0430, 0.054), v(g, 0.08, 0.03), 0.048, Y, A2); b.sten(44, v(g * 0.0268, 0.0345, 0.054), v(g, 0.08, 0.03), 0.050, Y, A2); b.caps([v(g * 0.0235, 0.012, 0.030), v(g * 0.0225, 0.016, 0.084), v(g * 0.0215, 0.062, 0.086)], X * g, 0.0040, Br)
		b.vents(b.face(v(g * 0.0225, 0.0660, 0.040), v(g, 0.16, 0)), 0.034, 0.0130, 3)
	b.wire([v(-0.0200, 0.076, 0.030), v(-0.0340, 0.098, 0.006), v(-0.0330, 0.100, -0.040), v(-0.0220, 0.082, -0.078)], 0.0036, Cd); b.wire([v(0.0200, 0.076, 0.030), v(0.0340, 0.098, 0.006), v(0.0330, 0.100, -0.040), v(0.0220, 0.082, -0.078)], 0.0036, Cd)
	Guns.guard(b, -0.006, 0.066, -0.046)
	# grown stock: spine to the butt, grip, and the limb that joins them
	flow(b, [[0.092, 0.038, 0.0200, 0.0300], [0.124, 0.036, 0.0175, 0.0220], [0.168, 0.026, 0.0160, 0.0150], [0.214, 0.018, 0.0155, 0.0150], [0.256, 0.018, 0.0160, 0.0220], [0.296, 0.022, 0.0170, 0.0400], [0.334, 0.022, 0.0180, 0.0640], [0.350, 0.022, 0.0180, 0.0700]], Wood, 16, 4, 0.8)
	flow(b, [[0.082, 0.024, 0.0170, 0.0240], [0.084, -0.010, 0.0165, 0.0200], [0.090, -0.040, 0.0160, 0.0185], [0.099, -0.072, 0.0165, 0.0195], [0.108, -0.104, 0.0170, 0.0200], [0.112, -0.116, 0.0150, 0.0150]], Wood, 16, 4, 0.8)
	flow(b, [[0.106, -0.100, 0.0150, 0.0160], [0.138, -0.078, 0.0145, 0.0150], [0.176, -0.044, 0.0140, 0.0140], [0.214, -0.010, 0.0145, 0.0150], [0.250, 0.008, 0.0150, 0.0170]], Wood, 14, 4, 0.8)
	for i in 5: b.blk(v(0, -0.022 - i * 0.0165, 0.0665 + i * 0.0050), v(0.0250, 0.0070, 0.0080), Wood2, 0.0026, v(-0.29, 0, 0))
	for g: float in [-1.0, 1.0]:
		b.wire([v(g * 0.0164, 0.036, 0.130), v(g * 0.0152, 0.026, 0.168), v(g * 0.0146, 0.018, 0.214), v(g * 0.0148, 0.030, 0.256), v(g * 0.0156, 0.050, 0.296), v(g * 0.0150, 0.072, 0.330)], 0.0021, Br, 5, 4); b.wire([v(g * 0.0148, 0.020, 0.222), v(g * 0.0151, 0.004, 0.262), v(g * 0.0156, -0.014, 0.300), v(g * 0.0148, -0.034, 0.332)], 0.0018, Br, 5, 4)
		b.cap(v(g * 0.0172, -0.104, 0.107), X * g, 0.0060, Br); b.cap(v(g * 0.0186, 0.040, 0.106), X * g, 0.0060, Br)
	b.hoop(v(0, 0.036, 0.120), v(0, 0.14, -1), 0.0245, 0.006, 0.0070, Br, 20, 0.001)
	b.side([u(0.342, 0.090), u(0.356, 0.096), u(0.362, 0.074), u(0.358, 0.022), u(0.364, -0.034), u(0.358, -0.052), u(0.342, -0.046)], 0.0190, K, 0.004); for i in 8: b.blk(v(0, -0.034 + i * 0.0160, 0.3605), v(0.0300, 0.0040, 0.0050), K, 0.0)
static func _thermal_prong(b) -> void: # the upper arm of the fork; the lower one is this, half a turn round
	beam(b, [[-0.066, 0.040, 0.066, 0.0250, 0.0180, 0.006], [-0.100, 0.040, 0.070, 0.0230, 0.0150, 0.006], [-0.176, 0.039, 0.062, 0.0170, 0.0120, 0.005], [-0.500, 0.030, 0.042, 0.0088, 0.0060, 0.003], [-0.532, 0.031, 0.036, 0.0040, 0.0036, 0.0015]], A, 0.0024)
	beam(b, [[-0.074, 0.050, 0.072, 0.0252, 0.0168, 0.005], [-0.128, 0.052, 0.070, 0.0212, 0.0138, 0.004], [-0.150, 0.054, 0.066, 0.0180, 0.0126, 0.003]], A2, 0.0016)
	b.side([u(-0.086, 0.042), u(-0.196, 0.040), u(-0.170, 0.026), u(-0.116, 0.024), u(-0.094, 0.030)], 0.0130, Cd, 0.0024); b.side([u(-0.112, 0.026), u(-0.170, 0.0275), u(-0.164, 0.0215), u(-0.120, 0.0205)], 0.0075, GO, 0.0012) # inner step
	b.side([u(-0.398, 0.034), u(-0.474, 0.032), u(-0.458, 0.0185), u(-0.416, 0.0185)], 0.0086, Cu, 0.0018); b.side([u(-0.414, 0.0200), u(-0.460, 0.0200), u(-0.454, 0.0160), u(-0.420, 0.0160)], 0.0050, GO, 0.0008) # tooth
	b.blk(v(0, 0.0352, -0.290), v(0.0100, 0.0040, 0.2000), Cd, 0.0010, v(-0.028, 0, 0)); b.blk(v(0, 0.0330, -0.290), v(0.0044, 0.0014, 0.1960), GO, 0.0, v(-0.028, 0, 0))
	coil(b, v(0, 0.0560, -0.196), v(0, 0.0490, -0.262), 0.0104, 7.0, 0.0018, Cu, 10); b.hoop(v(0, 0.0565, -0.192), Z, 0.0150, 0.006, 0.006, D, 14, 0.001); b.hoop(v(0, 0.0480, -0.266), Z, 0.0138, 0.006, 0.006, D, 14, 0.001)
	for g: float in [-1.0, 1.0]:
		b.caps([v(g * 0.0220, 0.0590, -0.088), v(g * 0.0190, 0.0600, -0.126)], v(g, 0.36, 0), 0.0036, S); b.seams([v(g * 0.0166, 0.0480, -0.180), v(g * 0.0125, 0.0415, -0.330), v(g * 0.0100, 0.0375, -0.470)], v(g, 0.1, -0.02), 0.0016)
		b.ext(b.rect(0, 0, 0.090, 0.0056, 0.002), 0.0, 0.0010, D2, 0.0, b.face(v(g * 0.0121, 0.0420, -0.344), v(g, 0.22, -0.026)))
	b.sten(39, v(-0.0216, 0.0600, -0.107), v(-1, 0.30, -0.11), 0.034, Y, A2)
static func _thermal_core(b) -> void: # a small sun behind a cage of meridians
	b.ball_(Vector3.ZERO, 0.0390, VO, 1.0, 22, 14)
	for i in 4: var t := i * PI / 4; arc(b, Vector3.ZERO, v(0, cos(t), sin(t)), 0.0398, 0.0, TAU, prof(0.0014, 0.0026), Cd, 24, X)
	for g: float in [-1.0, 1.0]: b.turn([[0.0, 0.0], [0.0, 0.0120], [0.004, 0.0105], [0.006, 0.0060], [0.006, 0.0]], Br, b.along(X * g * 0.0375, X * g), 14, 0.0008)
static func _thermal_fins(b) -> void: # radiator petals, solar cells on their faces, splayed off both sides of the core
	for g: float in [-1.0, 1.0]:
		for e: Array in [[-24.0, 0.090, 1.0], [38.0, 0.104, 1.1], [176.0, 0.082, 1.0], [214.0, 0.052, 0.8]]: # degrees back from straight up
			var t := deg_to_rad(e[0]); var d := v(g * 0.30, cos(t), sin(t)).normalized(); var n := v(g, 0, 0); n = (n - d * n.dot(d)).normalized(); var w: float = e[2]; var l: float = e[1]
			var f: Transform3D = b.face(d * 0.052 + X * g * 0.0230, n, d); b.ext([u(-0.0085 * w, 0.0), u(0.0085 * w, 0.0), u(0.0165 * w, l * 0.80), u(0.0110 * w, l), u(-0.0060 * w, l), u(-0.0150 * w, l * 0.86)], -0.0024, 0.0024, Br, 0.0010, f)
			for s: float in [-1.0, 1.0]: var k: Transform3D = f if s > 0.0 else f * Transform3D(Basis(Y, PI), Vector3.ZERO); for i in 4: var h0: float = l * (0.16 + i * 0.185); var h1 := h0 + l * 0.165; b.ext([u(-0.0060 * w - i * 0.0011, h0), u(0.0062 * w + i * 0.0012, h0), u(0.0072 * w + i * 0.0013, h1), u(-0.0068 * w - i * 0.0012, h1)], 0.0022, 0.0030, Smith.P1 if i % 2 else Smith.P2, 0.0, k)
			b.cyl(d * 0.052 + X * g * 0.0230 - n * 0.006, d * 0.052 + X * g * 0.0230 + n * 0.006, 0.0088, D, 14, 0.001); b.cap(d * 0.052 + X * g * 0.0230 + n * 0.006, n, 0.0048, S)

# ---- CPB-6 Chrono-Plasma Burst Cannon

static func _chrono(b) -> void:
	var yd := 0.024 # the drum's axis
	# upper receiver, rail, sights
	b.ext([u(-0.0300, 0.054), u(0.0300, 0.054), u(0.0300, 0.074), u(0.0180, 0.090), u(-0.0180, 0.090), u(-0.0300, 0.074)], -0.402, 0.110, A, 0.0030); Guns.rail(b, 0.0900, 0.060, -0.392); Sights.holo(b, 0.1440, -0.020, 0.0990)
	b.side([u(-0.386, 0.094), u(-0.350, 0.094), u(-0.362, 0.112), u(-0.374, 0.112)], 0.0040, D, 0.001)
	# lower rail with the heat sinks
	b.ext([u(-0.0270, -0.006), u(0.0270, -0.006), u(0.0270, -0.030), u(0.0180, -0.046), u(-0.0180, -0.046), u(-0.0270, -0.030)], -0.398, -0.060, A, 0.0030)
	b.blk(v(0, yd, -0.366), v(0.0560, 0.0580, 0.0560), A2, 0.004); b.blk(v(0, yd, -0.093), v(0.0600, 0.0640, 0.0560), A, 0.004)
	for g: float in [-1.0, 1.0]:
		b.side([u(-0.318, -0.014), u(-0.078, -0.012), u(-0.070, -0.052), u(-0.092, -0.064), u(-0.296, -0.066), u(-0.330, -0.040)], 0.0060, D, 0.003, g * 0.0270); b.solar(b.face(v(g * 0.0330, -0.0265, -0.196), X * g), 0.190, 0.0150, 12, 1, D2)
		for i in 15: b.blk(v(g * 0.0335, -0.0510, -0.100 - i * 0.0136), v(0.0050, 0.0200, 0.0060), K, 0.0, v(0.35, 0, 0))
		Guns.slot(b, v(g * 0.0300, 0.0660, -0.352), X * g, 0.020, 0.0070); Guns.slot(b, v(g * 0.0300, 0.0660, -0.318), X * g, 0.014, 0.0050); Guns.slot(b, v(g * 0.0300, 0.0660, -0.274), X * g, 0.034, 0.0050); b.seams([v(g * 0.0300, 0.054, -0.236), v(g * 0.0300, 0.074, -0.224), v(g * 0.0180, 0.0900, -0.224)], v(g, 0.3, 0), 0.0018)
		b.ext(b.rect(0, 0, 0.060, 0.0110, 0.003), 0.0, 0.0030, D, 0.001, b.face(v(g * 0.0300, 0.0660, -0.062), X * g)); b.caps([v(g * 0.0280, yd + 0.018, -0.384), v(g * 0.0280, yd - 0.018, -0.384), v(g * 0.0300, yd + 0.022, -0.076), v(g * 0.0300, yd - 0.022, -0.076), v(g * 0.0300, 0.066, -0.120), v(g * 0.0300, 0.066, 0.088)], X * g, 0.0046, S)
		b.sten(35, v(g * 0.0303, 0.0665, -0.166), X * g, 0.070); b.sten(40, v(g * 0.0303, 0.0665, 0.016), X * g, 0.062); b.sten(45, v(g * 0.0303, yd - 0.004, -0.093), X * g, 0.046)
	b.blk(v(0, -0.0610, -0.196), v(0.0440, 0.0140, 0.2200), K, 0.005)
	# three muzzles: the lit one fires, the lower two vent
	b.turn([[0.0, 0.0], [0.0, 0.0250], [0.016, 0.0250], [0.018, 0.0225], [0.030, 0.0225], [0.034, 0.0200], [0.034, 0.0150], [0.010, 0.0130]], D, b.along(v(0, 0.062, -0.390), v(0, 0.062, -1)), 24, 0.0012); b.hoop(v(0, 0.062, -0.4210), Z, 0.0212, 0.0060, 0.0120, Cu, 24, 0.001); b.turn([[0.033, 0.0148], [0.014, 0.0128], [0.014, 0.0]], VO, b.along(v(0, 0.062, -0.390), v(0, 0.062, -1)), 18, 0.0)
	for e: Array in [[0.0200, 0.0185, 0.040], [-0.0240, 0.0200, 0.036]]:
		var a := v(0, e[0], -0.390); var r: float = e[1]; b.turn([[0.0, 0.0], [0.0, r], [0.012, r], [0.014, r * 0.86], [e[2], r * 0.86], [e[2] + 0.002, r * 0.80], [e[2] + 0.002, r * 0.55], [0.012, r * 0.5], [0.012, 0.0]], D2, b.along(a, a + F), 22, 0.001); b.cyl(a + F * 0.016, a + F * 0.0165, r * 0.5, Hole, 14)
		for i in 3: b.hoop(a + F * (0.018 + i * 0.006), Z, r * 0.94, 0.003, 0.0030, D, 20, 0.0)
	b.blk(v(0, -0.052, -0.372), v(0.0300, 0.0180, 0.0400), D, 0.004)
	# the open bay: copper rods round a wound glass tube, feeding the drum
	b.cyl(v(0, yd, -0.342), v(0, yd, -0.238), 0.0125, VO, 18, 0.0); coil(b, v(0, yd, -0.336), v(0, yd, -0.246), 0.0140, 13.0, 0.0017, Cu, 12)
	for i in 6: var t := i * TAU / 6 + 0.5; var d := v(cos(t) * 0.0235, sin(t) * 0.0235, 0); b.cyl(v(0, yd, -0.342) + d, v(0, yd, -0.244) + d, 0.0032, Cu if i % 2 else S, 7)
	b.turn([[0.0, 0.0], [0.0, 0.0270], [0.006, 0.0290], [0.012, 0.0290], [0.014, 0.0180]], D, b.along(v(0, yd, -0.252), v(0, yd, 1)), 22, 0.001); b.cyl(v(0, yd, -0.340), v(0, yd, -0.330), 0.0275, D, 22, 0.001); b.cyl(v(0, yd, -0.240), v(0, yd, -0.120), 0.0100, S, 12)
	# mid: ribbed driver and the smaller, second coil. It sits off the middle on purpose
	b.ext([u(-0.0300, 0.056), u(0.0300, 0.056), u(0.0300, 0.050), u(-0.0300, 0.050)], -0.066, 0.140, A, 0.0016); b.ext([u(-0.0300, 0.014), u(0.0300, 0.014), u(0.0280, -0.020), u(-0.0280, -0.020)], -0.066, 0.140, A, 0.003); b.blk(v(0, 0.032, 0.134), v(0.0580, 0.0370, 0.0200), A2, 0.002); b.blk(v(0.0060, 0.032, 0.030), v(0.0300, 0.0360, 0.1860), D, 0.002)
	b.cyl(v(-0.0110, 0.032, -0.060), v(-0.0110, 0.032, 0.030), 0.0160, D2, 18, 0.001); for i in 6: b.hoop(v(-0.0110, 0.032, -0.052 + i * 0.0145), Z, 0.0182, 0.004, 0.0066, D, 20, 0.001)
	vial(b, v(-0.0110, 0.032, 0.028), v(-0.0110, 0.032, 0.126), 0.0172, VO, D, 0, 0.13, 0.13, 20); coil(b, v(-0.0110, 0.032, 0.044), v(-0.0110, 0.032, 0.110), 0.0162, 7.0, 0.0020, Cu, 14)
	b.vents(b.face(v(0.0212, 0.032, -0.010), X), 0.080, 0.026, 4); b.ext(b.rect(0, 0, 0.066, 0.024, 0.004), 0.0, 0.0036, A2, 0.0014, b.face(v(0.0212, 0.032, 0.080), X)); b.sten(45, v(0.0250, 0.032, 0.080), X, 0.056, Y, A2)
	# bullpup body
	beam(b, [[0.104, -0.026, 0.090, 0.0290, 0.0190, 0.010], [0.150, -0.044, 0.090, 0.0290, 0.0190, 0.010], [0.262, -0.044, 0.090, 0.0280, 0.0190, 0.010]], A, 0.0034); beam(b, [[0.260, -0.020, 0.090, 0.0265, 0.0190, 0.010], [0.350, -0.036, 0.092, 0.0255, 0.0190, 0.010]], A, 0.0034)
	b.side([u(0.146, 0.086), u(0.158, 0.106), u(0.262, 0.108), u(0.276, 0.090), u(0.268, 0.070), u(0.154, 0.068)], 0.0235, K, 0.006); Guns.butt(b, 0.350, -0.042, 0.096, 0.0245)
	for g: float in [-1.0, 1.0]:
		b.ext(b.rect(0, 0, 0.088, 0.030, 0.006), 0.0, 0.0030, A2, 0.0014, b.face(v(g * 0.0280, 0.0300, 0.198), v(g, 0.05, 0))); b.ext([u(-0.018, 0.016), u(0.018, 0.016), u(0.014, -0.014), u(-0.010, -0.020)], 0.0, 0.0016, D, 0.0008, b.face(v(g * 0.0258, 0.0240, 0.308), v(g, 0.05, 0))); b.seams([v(g * 0.0282, -0.006, 0.160), v(g * 0.0282, -0.010, 0.198), v(g * 0.0280, -0.030, 0.228)], X * g, 0.0018)
		b.sten(35, v(g * 0.0312, 0.0320, 0.198), v(g, 0.05, 0), 0.072, Y, A2); b.caps([v(g * 0.0268, 0.060, 0.330), v(g * 0.0275, -0.032, 0.166), v(g * 0.0275, -0.032, 0.246)], X * g, 0.0044, S)
	# grip inside its frame
	Guns.grip(b, 0.052, 0.108, 0.26); b.wire([v(0, -0.004, 0.047), v(0, -0.024, 0.039), v(0, -0.044, 0.044)], [0.0050, 0.0042, 0.0030], D2, 7, 3)
	b.side([u(-0.070, -0.010), u(-0.044, -0.018), u(-0.012, -0.112), u(-0.034, -0.120)], 0.0125, A, 0.0036); b.side([u(-0.038, -0.108), u(-0.036, -0.124), u(0.066, -0.132), u(0.084, -0.112)], 0.0125, A, 0.0036); b.side([u(0.064, -0.130), u(0.056, -0.112), u(0.132, -0.036), u(0.152, -0.044)], 0.0125, A, 0.0036); b.side([u(-0.052, -0.018), u(0.140, -0.018), u(0.140, -0.028), u(-0.048, -0.030)], 0.0140, D, 0.002); b.side([u(-0.030, -0.046), u(0.026, -0.052), u(0.028, -0.057), u(-0.028, -0.052)], 0.0050, D, 0.001)
	# crystalline power cell in its cage
	var xf: Transform3D = b.at(v(0, -0.040, 0.206), v(0.12, 0, 0)); b.ext(b.rect(0, 0, 0.038, 0.074, 0.006), -0.004, 0.022, D, 0.002, xf * Transform3D(Basis(X, PI / 2), Vector3.ZERO)); b.ext(b.rect(0, 0, 0.038, 0.070, 0.006), 0.096, 0.112, D, 0.003, xf * Transform3D(Basis(X, PI / 2), Vector3.ZERO))
	for g: float in [-1.0, 1.0]: for z: float in [-0.030, 0.030]: b.hull([xf * v(g * 0.0170, -0.018, z - 0.0055), xf * v(g * 0.0170, -0.018, z + 0.0055), xf * v(g * 0.0110, -0.018, z - 0.0055), xf * v(g * 0.0110, -0.018, z + 0.0055), xf * v(g * 0.0170, -0.100, z - 0.0055), xf * v(g * 0.0170, -0.100, z + 0.0055), xf * v(g * 0.0110, -0.100, z - 0.0055), xf * v(g * 0.0110, -0.100, z + 0.0055)], D2, 0.0014)
	for e: Array in [[0.000, 0.0, 0.0125, 0.078], [0.0170, 0.12, 0.0085, 0.062], [-0.0165, -0.10, 0.0095, 0.068], [0.0060, 0.22, 0.0070, 0.050], [-0.0070, -0.26, 0.0065, 0.046]]: # crystals
		var f: Transform3D = xf * b.at(v(0.004 * signf(e[1]), -0.020, e[0]), v(PI + e[1], 0.4 + e[0] * 40.0, 0)); var P := []; var r: float = e[2]; var l: float = e[3]
		for q in 6: var t := q * TAU / 6; P.append(f * v(cos(t) * r * 0.8, 0.0, sin(t) * r * 0.8)); P.append(f * v(cos(t) * r, l * 0.72, sin(t) * r))
		P.append(f * v(r * 0.2, l, 0)); b.hull(P, VV, 0.0)
	b.sten(46, xf * v(-0.0193, -0.008, 0), xf.basis * -X, 0.050, Y, D)
static func _chrono_drum(b) -> void: # field generator: hangs on the axis at (0, 0.024, 0), heavier on one side
	b.turn([[0.0, 0.0], [0.0, 0.0290], [0.004, 0.0350], [0.012, 0.0350], [0.014, 0.0300], [0.100, 0.0300], [0.102, 0.0350], [0.112, 0.0350], [0.114, 0.0]], Cd, b.along(v(0, 0, -0.122), v(0, 0, -1)), 28, 0.0012); b.cyl(v(0, 0, -0.138), v(0, 0, -0.222), 0.0304, VO, 26, 0.0)
	for i in 6: b.hoop(v(0, 0, -0.1430 - i * 0.0148), Z, 0.0338, 0.005, 0.0074, Cu, 26, 0.0016)
	for e: Array in [[0.0, 1.0], [2.0, 0.6], [2.7, 0.6]]: var t: float = e[0]; var w: float = e[1]; var d := v(cos(t), sin(t), 0); b.blk(d * 0.0345 + F * 0.180, v(0.0070, 0.0170 * w, 0.0860), D, 0.0016, v(0, 0, t)); for z: float in [-0.146, -0.214]: b.cap(d * 0.0380 + Z * z, d, 0.0040, S)

# ---- GAP-1 Gravity-Arc Projector

static func _gravity(b) -> void:
	var y := 0.030
	# smooth shells above and below a lit chamber
	flow(b, [[0.132, 0.034, 0.0100, 0.0060], [0.118, 0.040, 0.0190, 0.0190], [0.070, 0.050, 0.0265, 0.0230], [0.010, 0.056, 0.0290, 0.0190], [-0.044, 0.057, 0.0280, 0.0170], [-0.062, 0.057, 0.0240, 0.0130]], A, 18, 4, 0.72)
	flow(b, [[0.120, 0.022, 0.0150, 0.0120], [0.080, 0.010, 0.0240, 0.0190], [0.020, 0.004, 0.0265, 0.0160], [-0.040, 0.003, 0.0265, 0.0150], [-0.062, 0.003, 0.0220, 0.0110]], A, 18, 4, 0.72)
	b.blk(v(0, y, 0.074), v(0.0440, 0.0340, 0.0400), A2, 0.006); vial(b, v(0, y, -0.064), v(0, y, 0.060), 0.0190, VO, D, 0, 0.10, 0.14, 22); coil(b, v(0, y, -0.034), v(0, y, -0.006), 0.0186, 5.0, 0.0024, Cu, 16); b.hoop(v(0, y, -0.040), Z, 0.0215, 0.004, 0.0060, Br, 22, 0.001); b.hoop(v(0, y, 0.001), Z, 0.0215, 0.004, 0.0060, Br, 22, 0.001)
	for g: float in [-1.0, 1.0]:
		bezel(b, b.face(v(g * 0.0240, y, -0.004), X * g), 0.100, 0.0250, 0.0034, 0.0028, D, 0.45); b.ext(b.rect(0, 0, 0.040, 0.0100, 0.002), 0.0, 0.0030, D, 0.0, b.face(v(g * 0.0268, 0.0560, 0.026), v(g, 0.16, 0.06))); b.sten(36, v(g * 0.0299, 0.0565, 0.026), v(g, 0.16, 0.06), 0.052, Y, D); b.ext(b.rect(0, 0, 0.052, 0.0090, 0.002), 0.0, 0.0030, D, 0.0, b.face(v(g * 0.0246, 0.0040, 0.014), v(g, -0.10, 0.03))); b.sten(41, v(g * 0.0277, 0.0037, 0.014), v(g, -0.10, 0.03), 0.052, Y, D)
		b.caps([v(g * 0.0262, 0.0480, 0.066), v(g * 0.0270, 0.0540, -0.046), v(g * 0.0255, 0.0060, -0.046), v(g * 0.0240, 0.0110, 0.074)], X * g, 0.0040, S); b.seams([v(g * 0.0285, 0.0640, -0.030), v(g * 0.0295, 0.0600, 0.010), v(g * 0.0268, 0.0560, 0.062), v(g * 0.0205, 0.0470, 0.104)], v(g, 0.4, 0.1), 0.0016)
	# emitter: a stack of copper lenses and the finger that throws the field
	b.turn([[0.0, 0.0], [0.0, 0.0330], [0.006, 0.0395], [0.016, 0.0395], [0.019, 0.0345], [0.023, 0.0345], [0.026, 0.0385], [0.034, 0.0370], [0.037, 0.0315], [0.041, 0.0315], [0.044, 0.0340], [0.050, 0.0315], [0.052, 0.0250], [0.046, 0.0210]], Br, b.along(v(0, y, -0.058), v(0, y, -1)), 30, 0.0012); coil(b, v(0, y, -0.0775), v(0, y, -0.0805), 0.0352, 2.0, 0.0014, Cu, 20); coil(b, v(0, y, -0.0955), v(0, y, -0.0985), 0.0322, 2.0, 0.0014, Cu, 20)
	b.turn([[0.0510, 0.0248], [0.0470, 0.0200], [0.0470, 0.0]], VW, b.along(v(0, y, -0.058), v(0, y, -1)), 22, 0.0); b.turn([[0.040, 0.0], [0.040, 0.0125], [0.080, 0.0115], [0.094, 0.0085], [0.099, 0.0]], VO, b.along(v(0, y, -0.058), v(0, y, -1)), 18, 0.0); b.turn([[0.074, 0.0118], [0.074, 0.0134], [0.082, 0.0134], [0.092, 0.0100], [0.092, 0.0080]], D, b.along(v(0, y, -0.058), v(0, y, -1)), 18, 0.0008); b.hoop(v(0, y, -0.118), Z, 0.0140, 0.003, 0.0050, Cu, 18, 0.0008)
	# horns that hold the first ring in place
	for s: float in [1.0, -1.0]:
		flow(b, [[-0.010, y + s * 0.030, 0.0190, 0.0100], [-0.036, y + s * 0.043, 0.0190, 0.0130], [-0.070, y + s * 0.058, 0.0175, 0.0125], [-0.108, y + s * 0.062, 0.0155, 0.0110], [-0.142, y + s * 0.054, 0.0135, 0.0095], [-0.162, y + s * 0.041, 0.0115, 0.0085], [-0.168, y + s * 0.035, 0.0070, 0.0050]], A, 14, 4, 0.75)
		b.wire([v(0, y + s * 0.0445, -0.070), v(0, y + s * 0.0498, -0.104), v(0, y + s * 0.0440, -0.136), v(0, y + s * 0.0345, -0.154)], 0.0030, GO, 6, 4); for g: float in [-1.0, 1.0]: b.cap(v(g * 0.0172, y + s * 0.0585, -0.080), X * g, 0.0046, Br)
	# magnetic coils out in the open
	bobbin(b, v(0, 0.0870, -0.016), X, 0.050, 0.0150, Cu, 7.0); b.blk(v(0, 0.0760, -0.016), v(0.0300, 0.0140, 0.0260), D, 0.003); bobbin(b, v(0, 0.0860, 0.026), X, 0.036, 0.0110, Cu, 6.0); b.blk(v(0, 0.0760, 0.026), v(0.0220, 0.0120, 0.0180), D, 0.002)
	for g: float in [-1.0, 1.0]: bobbin(b, v(g * 0.0230, 0.0660, 0.086), v(g * 0.35, 0.3, 1).normalized(), 0.036, 0.0095, Cu, 6.0); bobbin(b, v(g * 0.0300, -0.0080, -0.056), Z, 0.034, 0.0090, Cu, 6.0)
	b.wire([v(-0.026, 0.087, -0.016), v(-0.036, 0.080, 0.004), v(-0.034, 0.074, 0.040), v(-0.028, 0.068, 0.070)], 0.0034, K); b.wire([v(0.026, 0.087, -0.016), v(0.036, 0.080, 0.004), v(0.034, 0.074, 0.040), v(0.028, 0.068, 0.070)], 0.0034, K)
	# ring sight above the coils
	b.hoop(v(0, 0.1225, 0.006), Z, 0.0190, 0.0036, 0.0100, D, 26, 0.001); b.hoop(v(0, 0.1225, 0.006), Z, 0.0202, 0.002, 0.0040, Br, 26, 0.0006); b.blk(v(0, 0.0985, 0.006), v(0.0110, 0.0130, 0.0120), D, 0.002)
	# grip, trigger, and the lit conduit that feeds it from the front
	flow(b, [[0.070, 0.004, 0.0165, 0.0260], [0.080, -0.026, 0.0165, 0.0215], [0.090, -0.054, 0.0180, 0.0225], [0.101, -0.082, 0.0175, 0.0205], [0.114, -0.112, 0.0185, 0.0230], [0.118, -0.122, 0.0160, 0.0190]], K, 16, 4, 0.72); for g: float in [-1.0, 1.0]: b.ext([u(-0.012, 0.030), u(0.012, 0.030), u(0.014, -0.030), u(-0.013, -0.030)], 0.0, 0.0020, D, 0.0010, b.face(v(g * 0.0172, -0.062, 0.093), X * g, v(0, 1, -0.36)))
	for i in 4: b.blk(v(0, -0.032 - i * 0.0190, 0.0625 + i * 0.0070), v(0.0290, 0.0090, 0.0100), K, 0.003, v(-0.34, 0, 0))
	flow(b, [[0.126, -0.106, 0.0195, 0.0130], [0.108, -0.122, 0.0195, 0.0130], [0.086, -0.124, 0.0165, 0.0125]], A2, 14, 4, 0.72); Guns.guard(b, 0.000, 0.064, -0.044)
	b.turn([[0.0, 0.0], [0.0, 0.0175], [0.012, 0.0190], [0.015, 0.0160], [0.020, 0.0160], [0.022, 0.0180], [0.030, 0.0165], [0.034, 0.0115]], D, b.along(v(0, -0.008, -0.030), v(0, -0.060, -0.040)), 20, 0.0011)
	var P := [v(0, -0.034, -0.035), v(0, -0.066, -0.037), v(0, -0.096, -0.022), v(0, -0.118, 0.010), v(0, -0.128, 0.050), v(0, -0.126, 0.092)]; b.sweep(P, 0.0098, VO[0], VO[1], Transform3D.IDENTITY, 12, 5)
	for e: Array in [[v(0, -0.072, -0.0350), v(0, -1, 0.25)], [v(0, -0.104, -0.0120), v(0, -0.7, 0.9)], [v(0, -0.1255, 0.0300), v(0, -0.2, 1)], [v(0, -0.128, 0.0640), v(0, 0.02, 1)]]: b.hoop(e[0], e[1].normalized(), 0.0118, 0.003, 0.0080, Cu, 16, 0.001)
	b.cyl(v(0, -0.0855, -0.0290), v(0, -0.0925, -0.0250), 0.0120, D, 16, 0.001)
static func _half_rings(b, r: float, w: float, h: float) -> void: # two open arcs that never touch
	for i in 2:
		var a := -1.32 + i * PI; var e := a + 2.64; arc(b, Vector3.ZERO, Z, r, a, e, prof(w, h, w * 0.26), Br, 11); arc(b, Vector3.ZERO, Z, r - w * 0.5, a + 0.05, e - 0.05, prof(0.0016, h * 0.42), GO, 10)
		for g: float in [-1.0, 1.0]: arc(b, Z * g * h * 0.5, Z, r, a + 0.12, e - 0.12, prof(w * 0.30, 0.0016), Cd, 9)
		for t: float in [a, e]: var s := -1.0 if t == a else 1.0; arc(b, Vector3.ZERO, Z, r, t - 0.06, t + 0.06, prof(w * 1.24, h * 1.24, w * 0.3), D, 2); arc(b, Vector3.ZERO, Z, r, t + s * 0.06, t + s * 0.075, prof(w * 0.6, h * 0.6), GO, 1)
		for t: float in [a + 0.9, a + 1.74]: arc(b, Vector3.ZERO, Z, r, t - 0.07, t + 0.07, prof(w * 1.16, h * 1.16, w * 0.28), Br, 2)
static func _gravity_a(b) -> void: _half_rings(b, 0.0610, 0.0125, 0.0130)
static func _gravity_b(b) -> void: _half_rings(b, 0.0390, 0.0095, 0.0100)
