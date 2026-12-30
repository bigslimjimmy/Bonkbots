extends RefCounted
## Dev only: machinery that robots of both kinds share, and the hand. The robots themselves: forge_anthro.gd, forge_loader.gd, forge_xeno.gd,
## forge_mk2.gd. Metres, facing -z; limbs hang down -y with their outer face to +x, the left ones are mirrored. See dev/forge.gd.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const Smith := preload("res://dev/smith.gd")
const Xeno := preload("res://dev/forge_xeno.gd")
static var A = Smith.A; static var C = Smith.C; static var W = Smith.W; static var U = Smith.U; static var AE = Smith.AE
static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)

# ---------------------------------------------------------------- machinery they all share

## Slewing ring with its bolts, as on an excavator: shoulders and hips.
static func bearing(b, p: Vector3, ax: Vector3, r: float, bolts := 12) -> void:
	b.hoop(p, ax, r, r * 0.24, r * 0.42, D, 30, 0.003); b.hoop(p + ax * r * 0.10, ax, r * 0.77, r * 0.10, r * 0.36, S, 28, 0.0015); b.hoop(p + ax * r * 0.06, ax, r * 0.67, r * 0.12, r * 0.40, D2, 26, 0.002); b.cyl(p - ax * r * 0.3, p + ax * r * 0.14, r * 0.56, D, 24, 0.003)
	var f: Transform3D = b.along(p, p + ax)
	for i in bolts: var t := i * TAU / bolts; b.cap(f * v(cos(t) * r * 0.88, r * 0.20, sin(t) * r * 0.88), ax, r * 0.058, S)
## Flat joint cover with a groove and one screw.
static func knob(b, p: Vector3, ax: Vector3, r: float, w: float, m: Array, hub: Array) -> void:
	var f: Transform3D = b.along(p, p + ax); b.turn([[0.0, r], [w, r], [w, r * 0.80], [w * 0.55, r * 0.74], [w * 0.55, r * 0.60], [w * 0.85, r * 0.55], [w * 0.85, 0.0]], m, f, 22, r * 0.045); b.turn([[w * 0.8, r * 0.50], [w * 1.02, r * 0.46], [w * 1.02, 0.0]], hub, f, 18, r * 0.03); b.cap(f * v(0, w * 1.02, 0), ax, r * 0.16)
## Rubber boot over a joint: rings in a row from a to c.
static func boot(b, a: Vector3, c: Vector3, r0: float, r1: float, k: int) -> void:
	var pr := [[0.0, r0 * 0.8]]; var l := a.distance_to(c)
	for i in k: var t := (i + 0.5) / k; var r := lerpf(r0, r1, t); var h := l / k; pr.append_array([[t * l - h * 0.42, r * 0.86], [t * l - h * 0.16, r], [t * l + h * 0.16, r], [t * l + h * 0.42, r * 0.86]])
	pr.append([l, r1 * 0.8]); b.turn(pr, K, b.along(a, c), 24, 0.0012)
## A band of plate round a corner. Stations: [x, z, bottom, top, outward x, outward z].
static func band(b, st: Array, t: float, m: Array, bev := 0.004, g := 1.0) -> void:
	b.form(st.map(func(q: Array) -> Array: var n := v(q[4] * g, 0, q[5]).normalized() * t; var p := v(q[0] * g, 0, q[1]); return [p + Y * q[2], p + Y * q[3], p - n + Y * (q[3] - t * 0.25), p - n + Y * (q[2] + t * 0.2)]), m, bev)
## Outline in the frame, raised and narrowed at the top, with a screw near each named corner.
static func hatch(b, f: Transform3D, poly: Array, h: float, m: Array, screws := [], r := 0.0045) -> void:
	b.ext(poly, -0.003, h, m, minf(0.003, h * 0.45), f, 0.97); var mid := Vector2.ZERO
	for p: Vector2 in poly: mid += p / poly.size()
	for i: int in screws: var p: Vector2 = mid.lerp(poly[i], 0.80); b.cap(f * v(p.x, p.y, h), f.basis.z, r)
## Plate with a sunken dark middle: a grille, a port, a tool socket.
static func port(b, f: Transform3D, w: float, h: float, m: Array, slats := 0, rim := 0.006) -> void:
	var o: Array = b.rect(0, 0, w, h, minf(w, h) * 0.2); var i: Array = b.rect(0, 0, w - rim * 2, h - rim * 2, minf(w, h) * 0.16); var r := func(p: Array, z: float) -> Array: return p.map(func(q: Vector2) -> Vector3: return v(q.x, q.y, z))
	b.form([r.call(o, -0.002), r.call(o, 0.006), r.call(i, 0.006), r.call(i, -0.0016)], [m, m, m, K], 0.0016, f, [null, K])
	for q in slats: b.ext(b.rect(0, (q + 0.5 - slats * 0.5) * (h - rim * 2) / slats, w - rim * 2, (h - rim * 2) / slats * 0.5), 0.0, 0.0044, D2, 0.0008, f)
## Frames on flat faces. fz: a front or back face leaning from (y1, z1) to (y2, z2). fx: a flank leaning from (y1, x1) to (y2, x2). f3: through three points, facing away from the middle.
static func fz(b, y1: float, z1: float, y2: float, z2: float, y: float, x := 0.0) -> Transform3D: var k := (z2 - z1) / (y2 - y1); var o := signf(z1 + z2); return b.face(v(x, y, z1 + k * (y - y1)), v(0, -k * o, o))
static func fx(b, y1: float, x1: float, y2: float, x2: float, y: float, z := 0.0) -> Transform3D: var k := (x2 - x1) / (y2 - y1); var o := signf(x1 + x2); return b.face(v(x1 + k * (y - y1), y, z), v(o, -k * o, 0))
static func f3(b, p: Vector3, q: Vector3, r: Vector3, x := 0.0, y := 0.0) -> Transform3D:
	var m := (p + q + r) / 3.0; var n := (q - p).cross(r - p).normalized(); if n.dot(m * v(1, 0, 1)) < 0.0: n = -n
	var f: Transform3D = b.face(m, n); f.origin = f * v(x, y, 0); return f
static func hexa(r: float, sq := 1.0) -> Array: return range(6).map(func(i: int) -> Vector2: return u(cos(i * TAU / 6) * r, sin(i * TAU / 6) * r * sq))
## Cloth pouch with a flap and a buckle, facing +z of the frame.
static func pouch(b, f: Transform3D, w: float, h: float, d: float, m: Array = W) -> void:
	b.ext(b.rect(0, 0, w, h, w * 0.12), 0.0, d, m, 0.005, f, 0.93); b.ext([u(-w * 0.51, h * 0.51), u(w * 0.51, h * 0.51), u(w * 0.51, h * 0.10), u(w * 0.36, h * 0.0), u(-w * 0.36, h * 0.0), u(-w * 0.51, h * 0.10)], d * 0.30, d + 0.005, Smith.mt("c6b892", 0.0, 0.95, 1), 0.004, f, 0.95)
	b.ext(b.rect(0, h * 0.12, w * 0.26, h * 0.92), d * 0.6, d + 0.0065, U, 0.001, f); b.ext(b.rect(0, h * 0.04, w * 0.34, h * 0.13, 0.002), d, d + 0.010, K, 0.0015, f)
static func aerial(b, a: Vector3, h: float, lean := Vector3.ZERO) -> void: b.cyl(a, a + Y * 0.030, 0.0085, AE, 12, 0.002); b.cyl(a + Y * 0.03, a + Y * 0.055, 0.0055, AE, 10); b.cyl(a + Y * 0.05, a + Y * h + lean, 0.0036, AE, 7, 0.0, 0.0018)
## Ring for a limb: inner x, outer x, front z, back z, corner cut.
static func ob(y: float, xi: float, xo: float, f: float, bk: float, c: float) -> Array: return [y, (xo - xi) * 0.5, f, bk, c, c, (xo + xi) * 0.5]

## Frame lying on a Soft shape, t above it.
static func _on(b, S, uu: float, y: float, t := 0.0) -> Transform3D: var o: Vector3 = S.out(uu, y); return b.face(S.at(uu, y) + o * t, o)

## Closed round a grip that runs through (-0.014, -l) along z. Outer face, the back of the hand, to +x. h: size, m: plate.
static func hand(b, l: float, h: float, m: Array, big := 1.0) -> void:
	var was: bool = Smith.bare; Smith.bare = false; _hand(b, l, h, m, big); Smith.bare = was
static func _hand(b, l: float, h: float, m: Array, big: float) -> void:
	var o := v(0, -l, 0); b.cyl(o + v(0.004, 0.105, 0), o + v(0.008, 0.055, 0), 0.0215 * h, D, 16); boot(b, o + v(0.003, 0.098, 0), o + v(0.006, 0.064, 0), 0.027 * h, 0.025 * h, 3)
	b.form([[0.070, 0.021, 0.029], [0.052, 0.024, 0.041], [-0.006, 0.022, 0.045], [-0.020, 0.013, 0.043]].map(func(q: Array) -> Array: var c := 0.008 * h; var w: float = q[1] * h * 0.62; var d: float = q[2] * h; var x := 0.012 * h; return [v(x + w, 0, c - d), v(x + w, 0, d - c), v(x + w - c, 0, d), v(x - w, 0, d - c), v(x - w, 0, c - d), v(x + w - c, 0, -d)].map(func(p: Vector3) -> Vector3: return p + o + Y * float(q[0]) * h)), D, 0.003)
	var bk: Transform3D = b.face(o + v(0.0262 * h, 0.024 * h, 0), X); hatch(b, bk, [u(-0.036, -0.030), u(0.036, -0.030), u(0.041, -0.016), u(0.034, 0.028), u(-0.034, 0.028), u(-0.041, -0.016)].map(func(q: Vector2) -> Vector2: return q * h * big), 0.009, m, [3, 4], 0.0042)
	b.paint(b.rect(0, 0.006, 0.030 * h, 0.006 * h), C, bk, 0.0095)
	for q in 4:
		var z := (q - 1.5) * 0.0232 * h; var s: float = [0.93, 1.0, 1.0, 0.86][q]; var P := [v(0.017, -0.019, 0), v(-0.006, -0.0395 * s, 0), v(-0.036, -0.030 * s, 0), v(-0.043, -0.002, 0)].map(func(p: Vector3) -> Vector3: return o + p * h + Z * z)
		b.cyl(P[0] - Z * 0.0104 * h, P[0] + Z * 0.0104 * h, 0.0112 * h, D2, 12, 0.0012); b.ball_(P[3], 0.0072 * h, K, 1.0, 9, 5)
		for i in 3:
			var a: Vector3 = P[i]; var c: Vector3 = P[i + 1]; var r: float = [0.0106, 0.0098, 0.0088][i] * h; b.cyl(a, c, r * 0.72, K, 9)
			if i: b.cyl(a - Z * r * 1.02, a + Z * r * 1.02, r * 0.96, D2, 11, 0.001)
			var y := (c - a).normalized(); var out := y.cross(Z); if out.dot(a + c - 2.0 * (o + v(-0.014, 0, z))) < 0.0: out = -out
			var f: Transform3D = b.face((a + c) / 2, out, y); var w := r * 1.02; var l2 := a.distance_to(c) * 0.36; b.ext([u(-w, -l2), u(w, -l2), u(w, l2 * 0.7), u(w * 0.6, l2), u(-w * 0.6, l2), u(-w, l2 * 0.7)], -r * 0.25, r * 1.12, m if i == 0 else (D2 if i == 1 else D), 0.0015, f, 0.84)
	var t := [v(0.004, 0.034, -0.040), v(-0.022, 0.026, -0.050), v(-0.042, 0.012, -0.040), v(-0.048, -0.006, -0.026)].map(func(p: Vector3) -> Vector3: return o + p * h)
	b.ball_(t[0], 0.0145 * h, D2, 1.0, 12, 7)
	for i in 3:
		var r: float = [0.0118, 0.0106, 0.0094][i] * h; b.cyl(t[i], t[i + 1], r * 0.8, K, 9); b.ball_(t[i + 1], r * 0.95, D2, 1.0, 10, 5)
		var y: Vector3 = (t[i + 1] - t[i]).normalized(); var out := (F - y * F.dot(y) - X * 0.3).normalized(); b.ext(b.rect(0, 0, r * 2.0, t[i].distance_to(t[i + 1]) * 0.74, r * 0.4), -r * 0.2, r * 1.1, m if i == 0 else D2, 0.0016, b.face((t[i] + t[i + 1]) / 2, out, y), 0.84)

## One part of a robot, ready to bake: [mesh, glass or null].
static func part(kind: String, set_: String, what: String, left := false) -> Array:
	return (Xeno if kind == "xeno" else load("res://dev/forge_anthro.gd")).part(set_, what, left)
