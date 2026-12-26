extends RefCounted
## Dev only: the robots, after the five-man line-up. Metres, facing -z. Proportions come from Models.RIG. See dev/forge.gd.
## Limbs hang down -y with their outer face to +x; the left ones are mirrored. Torso y counts from the torso's origin, 4 cm above the hips.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const Smith := preload("res://dev/smith.gd")
const BODIES := ["scout", "loader", "infantry", "synth", "enforcer", "xeno"]
const Xeno := preload("res://dev/forge_xeno.gd")
static var A = Smith.A; static var A2 = Smith.A2; static var B = Smith.B; static var G = Smith.G; static var E = Smith.E; static var C = Smith.C; static var W = Smith.W; static var U = Smith.U; static var AE = Smith.AE
static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S; static var H = Smith.H; static var Br = Smith.Y; static var T = Smith.T; static var L = Smith.L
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
static func scaled(poly: Array, kx: float, ky := -1.0) -> Array: return poly.map(func(q: Vector2) -> Vector2: return u(q.x * kx, q.y * (ky if ky > 0.0 else kx)))
## Strap or bar through stations [point, half width along ax]: flat, t thick, facing away from `mid`.
static func strap(b, P: Array, hw: float, t: float, m: Array, ax: Vector3, bev := 0.002) -> void:
	var R := []
	for i in P.size():
		var d: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var n := d.cross(ax).normalized(); R.append([P[i] - ax * hw, P[i] - ax * hw + n * t, P[i] + ax * hw + n * t, P[i] + ax * hw])
	b.form(R, m, bev)
## Cloth pouch with a flap and a buckle, facing +z of the frame.
static func pouch(b, f: Transform3D, w: float, h: float, d: float, m: Array = W) -> void:
	b.ext(b.rect(0, 0, w, h, w * 0.12), 0.0, d, m, 0.005, f, 0.93); b.ext([u(-w * 0.51, h * 0.51), u(w * 0.51, h * 0.51), u(w * 0.51, h * 0.10), u(w * 0.36, h * 0.0), u(-w * 0.36, h * 0.0), u(-w * 0.51, h * 0.10)], d * 0.30, d + 0.005, Smith.mt("c6b892", 0.0, 0.95, 1), 0.004, f, 0.95)
	b.ext(b.rect(0, h * 0.12, w * 0.26, h * 0.92), d * 0.6, d + 0.0065, U, 0.001, f); b.ext(b.rect(0, h * 0.04, w * 0.34, h * 0.13, 0.002), d, d + 0.010, K, 0.0015, f)
static func aerial(b, a: Vector3, h: float, lean := Vector3.ZERO) -> void: b.cyl(a, a + Y * 0.030, 0.0085, AE, 12, 0.002); b.cyl(a + Y * 0.03, a + Y * 0.055, 0.0055, AE, 10); b.cyl(a + Y * 0.05, a + Y * h + lean, 0.0036, AE, 7, 0.0, 0.0018)
## Ring for a limb: inner x, outer x, front z, back z, corner cut.
static func ob(y: float, xi: float, xo: float, f: float, bk: float, c: float) -> Array: return [y, (xo - xi) * 0.5, f, bk, c, c, (xo + xi) * 0.5]

## Rounded inlay on a curved shell.
static func inlay(b, S, uu: float, y: float, w: float, h: float, t: float, m: Array, bev := 0.0024) -> void: b.ext(range(16).map(func(i: int) -> Vector2: return u(cos(i * TAU / 16) * w, sin(i * TAU / 16) * h)), -0.006, 0.0, m, bev, _on(b, S, uu, y, t))
## Frame lying on a Soft shape, t above it.
static func _on(b, S, uu: float, y: float, t := 0.0) -> Transform3D: var o: Vector3 = S.out(uu, y); return b.face(S.at(uu, y) + o * t, o)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)
## Shoes are Soft shapes lying down: their y runs to the toes, u 0 is the sole and 0.5 the top.
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)

## Closed round a grip that runs through (-0.014, -l) along z. Outer face, the back of the hand, to +x. h: size, m: plate.
static func hand(b, l: float, h: float, m: Array, big := 1.0) -> void:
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

# ---------------------------------------------------------------- torso

static func torso(body: String) -> RefCounted:
	var b = Smith.new(); var q: Dictionary = Models.RIG[body]
	match body:
		"scout": _torso_scout(b, q)
		"loader": _torso_loader(b, q)
		"infantry": _torso_infantry(b, q)
		"synth": _torso_synth(b, q)
		"enforcer": _torso_enforcer(b, q)
		"xeno": return Xeno.torso(q)
	return b

static func _torso_scout(b, q: Dictionary) -> void:
	# pelvis: a keel under an open crest
	b.pair([[0.050, 0.030, -0.092], [0.040, -0.052, -0.110], [0.026, -0.118, -0.066], [0.046, 0.030, 0.078], [0.036, -0.062, 0.086], [0.024, -0.112, 0.046]], A, 0.005)
	hatch(b, b.face(v(0, -0.012, -0.1020), v(0, 0.22, -1)), [u(-0.040, 0.026), u(0.040, 0.026), u(0.030, -0.030), u(-0.030, -0.030)], 0.006, A2, [0, 1, 2, 3], 0.0042); hatch(b, b.face(v(0, -0.082, -0.0905), v(0, -0.68, -1)), [u(-0.024, 0.026), u(0.024, 0.026), u(0.016, -0.026), u(-0.016, -0.026)], 0.005, D, [])
	for g: float in GG:
		band(b, [[0.030, -0.112, -0.030, 0.034, 0, -1], [0.082, -0.098, 0.004, 0.066, 0.45, -1], [0.140, -0.046, 0.054, 0.112, 1, -0.35], [0.146, 0.030, 0.054, 0.112, 1, 0.25], [0.100, 0.084, 0.010, 0.074, 0.6, 1], [0.030, 0.100, -0.034, 0.036, 0, 1]], 0.021, A, 0.005, g)
		b.cap(v(g * 0.112, 0.062, -0.074), v(g * 0.7, 0, -0.8), 0.0055); b.cap(v(g * 0.147, 0.084, 0.0), X * g, 0.0055); b.seam(v(g * 0.0845, 0.008, -0.0985), v(g * 0.0835, 0.062, -0.0990), v(g * 0.3, 0, -1), 0.003)
		b.cyl(v(g * 0.020, -0.04, 0), v(g * (q.hipw - 0.02), -0.04, 0), 0.036, D, 22); boot(b, v(g * 0.036, -0.04, 0), v(g * (q.hipw - 0.040), -0.04, 0), 0.054, 0.061, 3)
		b.wire([v(g * 0.030, -0.095, 0.070), v(g * 0.070, -0.105, 0.074), v(g * 0.095, -0.070, 0.040)], 0.0055, K); b.ram(v(g * 0.030, -0.088, -0.056), v(g * 0.085, -0.078, -0.044), 0.0075)
	# waist: four stacked discs behind a ribbed guard, four rams
	b.cyl(v(0, -0.01, 0.016), v(0, 0.24, 0.006), 0.034, D, 18)
	for i in 6: b.turn([[-0.013, 0.036], [-0.006, 0.054], [0.006, 0.054], [0.013, 0.036]], K if i % 2 else D2, b.at(v(0, 0.036 + i * 0.030, 0.014)), 22, 0.002)
	for i in 4: b.octs([[0.028 + i * 0.044, 0.030 + i * 0.002, -0.070 - i * 0.004, -0.030, 0.010], [0.036 + i * 0.044, 0.041 + i * 0.003, -0.084 - i * 0.004, -0.030, 0.013], [0.062 + i * 0.044, 0.044 + i * 0.003, -0.088 - i * 0.005, -0.030, 0.013], [0.068 + i * 0.044, 0.036 + i * 0.002, -0.078 - i * 0.004, -0.030, 0.010]], D if i % 2 else D2, 0.003)
	for g: float in GG:
		b.ram(v(g * 0.062, 0.022, -0.046), v(g * 0.082, 0.235, -0.052), 0.0105, 0.45); b.ram(v(g * 0.066, 0.022, 0.050), v(g * 0.080, 0.235, 0.050), 0.0115, 0.45); b.wire([v(g * 0.045, 0.010, 0.030), v(g * 0.076, 0.08, 0.010), v(g * 0.064, 0.15, 0.004), v(g * 0.078, 0.235, 0.0)], 0.0075, K, 8, 6); b.wire([v(g * 0.052, 0.012, -0.020), v(g * 0.090, 0.10, -0.028), v(g * 0.080, 0.23, -0.020)], 0.0055, K)
	# chest: a keel-shaped shell with its widest line low, cut away for the shoulders
	b.form([b.rg(0.195, [[0.050, -0.086], [0.092, -0.050], [0.088, 0.050], [0.055, 0.076]]), b.rg(0.278, [[0.072, -0.146], [0.148, -0.076], [0.142, 0.066], [0.085, 0.098]]), b.rg(0.338, [[0.078, -0.156], [0.164, -0.080], [0.158, 0.072], [0.094, 0.108]]), b.rg(0.436, [[0.082, -0.100], [0.154, -0.050], [0.148, 0.066], [0.092, 0.100]]), b.rg(0.474, [[0.070, -0.066], [0.110, -0.038], [0.106, 0.056], [0.074, 0.086]])], A, 0.006)
	var up := v(0, 0.50, -0.87); var low := v(0, -0.587, -0.81)
	hatch(b, b.face(v(0, 0.392, -0.1270), up), [u(-0.062, 0.042), u(-0.030, 0.042), u(-0.022, 0.030), u(0.022, 0.030), u(0.030, 0.042), u(0.062, 0.042), u(0.066, -0.044), u(-0.066, -0.044)], 0.006, A2, [0, 5, 6, 7], 0.0048)
	b.sten(16, v(0, 0.366, -0.1500), up, 0.070); b.paint(b.rect(-0.040, 0.014, 0.018, 0.018), C, b.face(v(0, 0.392, -0.1270), up), 0.0066)
	hatch(b, b.face(v(0, 0.2395, -0.1185), low), [u(-0.056, 0.040), u(0.056, 0.040), u(0.044, -0.040), u(-0.044, -0.040)], 0.007, D, [])
	port(b, b.face(v(0, 0.2545, -0.1350), low), 0.078, 0.034, D2, 3); port(b, b.face(v(0, 0.2215, -0.1110), low), 0.062, 0.022, D2, 0); b.ext(b.rect(0, 0, 0.034, 0.005), 0.0, 0.002, G, 0.0, b.face(v(0, 0.2215, -0.1100), low))
	b.seams([v(-0.0745, 0.309, -0.1515), v(0.0745, 0.309, -0.1515)], F, 0.002)
	for g: float in GG:
		var fs := v(g * 0.075, -0.012, -0.090).normalized() # the slanted cheeks either side of the keel
		var ch: Transform3D = b.face(v(g * 0.120, 0.392, -0.0935), v(g * 0.60, 0.42, -0.80)); hatch(b, ch, [u(-0.024, 0.026), u(0.022, 0.026), u(0.026, -0.022), u(-0.026, -0.022)], 0.005, A2, [0 if g < 0 else 1], 0.0042)
		b.caps([v(g * 0.062, 0.350, -0.1610), v(g * 0.092, 0.300, -0.1350), v(g * 0.140, 0.300, -0.0925)], v(g * 0.35, 0, -1), 0.0052); b.vents(b.face(v(g * 0.1555, 0.310, -0.002), v(g, -0.28, 0)), 0.070, 0.044, 4)
		b.blk(v(g * 0.128, 0.238, -0.044), v(0.040, 0.062, 0.070), A2, 0.006, v(0.10, g * 0.45, g * -0.38)); port(b, b.face(v(g * 0.1500, 0.236, -0.0555), v(g * 0.90, -0.36, -0.44)), 0.032, 0.046, D2, 0)
		# trapezius plates and the ring the arm turns in
		b.form([[-0.094, 0.054, 0.108, 0.440, 0.458], [-0.052, 0.058, 0.128, 0.462, 0.488], [0.046, 0.058, 0.128, 0.468, 0.496], [0.098, 0.052, 0.108, 0.446, 0.470]].map(func(p: Array) -> Array: return [v(g * p[1], p[3], p[0]), v(g * p[2], p[3] - 0.016, p[0]), v(g * p[2], p[4] - 0.022, p[0]), v(g * (p[1] + 0.012), p[4], p[0])]), A, 0.005)
		b.vents(b.face(v(g * 0.094, 0.479, -0.030), v(g * 0.36, 1, -0.16), F), 0.040, 0.040, 3); b.cap(v(g * 0.092, 0.487, 0.028), v(g * 0.35, 1, 0), 0.0050)
		b.hoop(v(g * 0.150, q.aim, 0.006), X, 0.082, 0.012, 0.040, A2, 32, 0.003); bearing(b, v(g * 0.158, q.aim, 0.006), X * g, 0.069, 12); b.cyl(v(g * 0.150, q.aim, 0.0), v(g * (q.shoulder - 0.02), q.aim, 0.0), 0.034, D, 20)
	# collar
	b.hoop(v(0, 0.480, 0.006), Y, 0.072, 0.014, 0.022, D, 28, 0.004); b.turn([[0.462, 0.0], [0.462, 0.064], [0.474, 0.058], [0.474, 0.0]], K, b.at(v(0, 0, 0.006)), 24, 0.0)
	# field radio on the back
	b.octs([[0.205, 0.060, 0.060, 0.128, 0.018], [0.230, 0.082, 0.070, 0.150, 0.022], [0.400, 0.086, 0.080, 0.158, 0.022], [0.440, 0.070, 0.080, 0.130, 0.018]], A2, 0.005); b.vents(b.face(v(0, 0.268, 0.1525), v(0, -0.05, 1)), 0.110, 0.062, 5); hatch(b, b.face(v(0, 0.358, 0.1565), v(0, -0.05, 1)), b.rect(0, 0, 0.116, 0.070, 0.010), 0.006, A, [0, 2, 4, 6]); b.sten(20, v(0, 0.368, 0.1630), v(0, -0.05, 1), 0.080); b.paint(b.rect(0, -0.018, 0.060, 0.010), C, b.face(v(0, 0.358, 0.1625), v(0, -0.05, 1)))
	for g: float in GG: b.wire([v(g * 0.050, 0.225, 0.135), v(g * 0.056, 0.150, 0.120), v(g * 0.030, 0.090, 0.060)], 0.0085, K, 8, 6); b.blk(v(g * 0.092, 0.330, 0.112), v(0.018, 0.120, 0.050), D, 0.004); b.ext(b.rect(0, 0, 0.004, 0.050), 0.0, 0.002, G, 0.0, b.face(v(g * 0.101, 0.350, 0.112), X * g))
	b.cyl(v(-0.066, 0.400, 0.128), v(-0.066, 0.470, 0.132), 0.0150, D, 16, 0.003); aerial(b, v(-0.066, 0.468, 0.132), 0.36, v(-0.02, 0, 0.05)); aerial(b, v(0.060, 0.430, 0.128), 0.16, v(0.0, 0, 0.02))

## Spine, ribs and the four rams between hips and chest, for the two heavy frames.
static func _waist(b, k: float, y0: float, y1: float) -> void:
	b.cyl(v(0, y0 - 0.03, 0.016), v(0, y1 + 0.02, 0.008), 0.040 * k, D, 18); var n := 7
	for i in n: b.turn([[-0.014, 0.040 * k], [-0.006, 0.064 * k], [0.006, 0.064 * k], [0.014, 0.040 * k]], K if i % 2 else D2, b.at(v(0, y0 + (i + 0.5) * (y1 - y0) / n, 0.014)), 22, 0.002)
	for g: float in GG:
		b.ram(v(g * 0.072 * k, y0, -0.056 * k), v(g * 0.098 * k, y1 + 0.01, -0.070 * k), 0.0140 * k, 0.45); b.ram(v(g * 0.078 * k, y0, 0.058 * k), v(g * 0.096 * k, y1 + 0.01, 0.062 * k), 0.0145 * k, 0.45)
		b.wire([v(g * 0.050 * k, y0 - 0.01, 0.034), v(g * 0.092 * k, lerpf(y0, y1, 0.35), 0.014), v(g * 0.076 * k, lerpf(y0, y1, 0.7), 0.004), v(g * 0.094 * k, y1 + 0.01, 0.0)], 0.0095, K, 8, 6); b.wire([v(g * 0.060 * k, y0, -0.026), v(g * 0.104 * k, lerpf(y0, y1, 0.45), -0.034), v(g * 0.088 * k, y1 + 0.01, -0.024)], 0.0065, K); b.wire([v(g * 0.040 * k, y0, -0.060 * k), v(g * 0.054 * k, lerpf(y0, y1, 0.5), -0.082 * k), v(g * 0.044 * k, y1, -0.084 * k)], 0.0060, Br)

## Hip axle with its rubber boot, from the pelvis out to the thigh.
static func _hips(b, x: float, r: float) -> void:
	for g: float in GG: b.cyl(v(g * 0.020, -0.04, 0), v(g * (x - 0.02), -0.04, 0), r * 0.62, D, 22); boot(b, v(g * 0.040, -0.04, 0), v(g * (x - 0.046), -0.04, 0), r * 0.90, r, 3); b.hoop(v(g * (x - 0.040), -0.04, 0), X, r * 1.04, r * 0.24, 0.016, D2, 28, 0.002)

static func _torso_loader(b, q: Dictionary) -> void:
	# pelvis: a cast keel under a heavy open cradle
	b.pair([[0.064, 0.045, -0.118], [0.056, -0.065, -0.138], [0.036, -0.146, -0.084], [0.060, 0.040, 0.100], [0.046, -0.075, 0.110], [0.032, -0.140, 0.060]], A, 0.006); hatch(b, fz(b, 0.045, -0.118, -0.065, -0.138, -0.010), [u(-0.048, 0.040), u(0.048, 0.040), u(0.042, -0.040), u(-0.042, -0.040)], 0.007, A2, [0, 1, 2, 3], 0.0056); b.sten(14, v(0, -0.012, -0.1362), v(0, 0.18, -1), 0.060)
	for g: float in GG:
		band(b, [[0.040, -0.136, -0.034, 0.052, 0, -1], [0.104, -0.122, 0.008, 0.092, 0.45, -1], [0.172, -0.060, 0.064, 0.142, 1, -0.35], [0.178, 0.040, 0.064, 0.142, 1, 0.25], [0.120, 0.106, 0.010, 0.092, 0.6, 1], [0.040, 0.126, -0.036, 0.050, 0, 1]], 0.030, A, 0.006, g)
		b.caps([v(g * 0.142, 0.092, -0.0945), v(g * 0.120, 0.030, -0.1130)], v(g * 0.7, 0, -0.75), 0.0068); b.caps([v(g * 0.1755, 0.110, -0.036), v(g * 0.1785, 0.110, 0.022)], v(g, 0, -0.06), 0.0068); b.seam(v(g * 0.107, 0.014, -0.1222), v(g * 0.107, 0.088, -0.1222), v(g * 0.45, 0, -1), 0.0035)
		b.wire([v(g * 0.036, -0.115, 0.088), v(g * 0.090, -0.128, 0.094), v(g * 0.120, -0.080, 0.050)], 0.0075, K); b.ram(v(g * 0.040, -0.110, -0.076), v(g * 0.108, -0.092, -0.056), 0.0105)
	_hips(b, q.hipw, 0.074); _waist(b, 1.05, 0.045, 0.285)
	for i in 3: b.octs([[0.045 + i * 0.056, 0.044, -0.088 - i * 0.004, -0.030, 0.012], [0.054 + i * 0.056, 0.058, -0.104 - i * 0.004, -0.030, 0.016], [0.088 + i * 0.056, 0.061, -0.110 - i * 0.004, -0.030, 0.016], [0.096 + i * 0.056, 0.050, -0.096 - i * 0.004, -0.030, 0.012]], D if i % 2 else D2, 0.004)
	# chest: a press-built box with a flat front that overhangs the winch
	b.form([b.rg(0.250, [[0.078, -0.070], [0.128, -0.052], [0.122, 0.062], [0.080, 0.086]]), b.rg(0.300, [[0.098, -0.088], [0.184, -0.078], [0.176, 0.088], [0.104, 0.112]]), b.rg(0.366, [[0.114, -0.168], [0.208, -0.100], [0.202, 0.100], [0.122, 0.130]]), b.rg(0.402, [[0.122, -0.184], [0.214, -0.104], [0.208, 0.102], [0.126, 0.136]]), b.rg(0.512, [[0.114, -0.132], [0.194, -0.064], [0.190, 0.092], [0.120, 0.126]]), b.rg(0.552, [[0.092, -0.094], [0.146, -0.048], [0.144, 0.080], [0.096, 0.110]])], A, 0.007)
	var fr := fz(b, 0.402, -0.184, 0.512, -0.132, 0.457); hatch(b, fr, [u(-0.104, 0.050), u(0.104, 0.050), u(0.112, -0.034), u(0.096, -0.050), u(-0.096, -0.050), u(-0.112, -0.034)], 0.008, A2, [0, 1, 2, 5], 0.0062); b.sten(24, fr * v(0, 0.020, 0.008), fr.basis.z, 0.120); b.sten(14, fr * v(0.050, -0.030, 0.008), fr.basis.z, 0.056); b.paint(b.rect(-0.064, -0.022, 0.036, 0.024), C, fr, 0.0086)
	var lip: Array = [u(-0.118, 0.015), u(0.118, 0.015), u(0.114, -0.015), u(-0.114, -0.015)]; b.hazard(lip, B, fz(b, 0.366, -0.168, 0.402, -0.184, 0.384), 0.044, 0.9)
	for g: float in GG:
		var ck := f3(b, v(g * 0.122, 0.402, -0.184), v(g * 0.214, 0.402, -0.104), v(g * 0.154, 0.512, -0.098)); hatch(b, ck, b.rect(0, -0.012, 0.050, 0.046, 0.010), 0.006, D, [0, 4]); b.cap(ck * v(g * 0.036, -0.036, 0), ck.basis.z, 0.0064); b.cap(ck * v(g * -0.034, -0.036, 0), ck.basis.z, 0.0064)
		port(b, f3(b, v(g * 0.114, 0.366, -0.168), v(g * 0.208, 0.366, -0.100), v(g * 0.141, 0.300, -0.083), g * 0.008, 0.002), 0.066, 0.048, D2, 4); b.vents(fx(b, 0.300, g * 0.180, 0.366, g * 0.205, 0.330, 0.010), 0.100, 0.046, 4)
		# shoulder blocks with their headlamps, and the ring the arm turns in
		b.form([[-0.110, 0.070, 0.146, 0.500, 0.566], [-0.060, 0.076, 0.168, 0.520, 0.590], [0.060, 0.076, 0.168, 0.520, 0.590], [0.118, 0.066, 0.146, 0.496, 0.556]].map(func(p: Array) -> Array: return [v(g * p[1], p[3], p[0]), v(g * p[2], p[3] - 0.02, p[0]), v(g * p[2], p[4] - 0.026, p[0]), v(g * (p[2] - 0.022), p[4], p[0]), v(g * (p[1] + 0.006), p[4], p[0])]), A, 0.006)
		port(b, b.face(v(g * 0.108, 0.538, -0.1105), v(0, -0.10, -1)), 0.060, 0.030, D2, 0); b.ext(b.rect(0, 0, 0.036, 0.008, 0.002), 0.0, 0.003, G, 0.0, b.face(v(g * 0.108, 0.538, -0.1100), v(0, -0.10, -1))); b.loop_(v(g * 0.120, 0.588, 0.010), Y, 0.076, 0.034, 0.0068, D2, Z)
		b.hoop(v(g * 0.196, q.aim, 0.006), X, 0.107, 0.014, 0.050, A2, 36, 0.004); bearing(b, v(g * 0.206, q.aim, 0.006), X * g, 0.091, 14); b.cyl(v(g * 0.190, q.aim, 0), v(g * (q.shoulder - 0.02), q.aim, 0), 0.046, D, 22)
		# winch under the overhang
		b.hoop(v(g * 0.052, 0.318, -0.118), X, 0.050, 0.013, 0.014, D2, 24, 0.002); b.cyl(v(g * 0.088, 0.318, -0.118), v(g * 0.108, 0.318, -0.118), 0.036, D2, 22, 0.003); b.cap(v(g * 0.108, 0.318, -0.118), X * g, 0.010, S)
	b.cyl(v(-0.090, 0.318, -0.118), v(0.090, 0.318, -0.118), 0.034, D, 24, 0.002)
	for i in 9: b.hoop(v((i - 4) * 0.0095, 0.318, -0.118), X, 0.0375, 0.006, 0.0070, S, 20, 0.0)
	b.blk(v(0, 0.276, -0.112), v(0.034, 0.026, 0.028), D2, 0.004); b.wire([v(0, 0.268, -0.118), v(0.002, 0.244, -0.128), v(0.014, 0.236, -0.132), v(0.018, 0.250, -0.132)], 0.0052, S) # and its hook
	b.hoop(v(0, 0.566, 0.004), Y, 0.092, 0.018, 0.034, D, 30, 0.004); b.turn([[0.545, 0.0], [0.545, 0.080], [0.560, 0.072], [0.560, 0.0]], K, b.at(v(0, 0, 0.004)), 24, 0.0)
	# power pack, exhaust and the counterweight turret
	b.octs([[0.255, 0.112, 0.090, 0.176, 0.024], [0.285, 0.140, 0.100, 0.204, 0.028], [0.480, 0.140, 0.100, 0.204, 0.028], [0.520, 0.112, 0.100, 0.172, 0.022]], A, 0.006); b.vents(b.face(v(0, 0.430, 0.204), Z), 0.190, 0.070, 6); var bp: Array = b.rect(0, 0, 0.220, 0.028); b.hazard(bp, B, b.face(v(0, 0.296, 0.2043), Z), 0.050, 0.9); hatch(b, b.face(v(0.0, 0.354, 0.204), Z), b.rect(0, 0, 0.190, 0.064, 0.010), 0.006, A2, [0, 2, 4, 6], 0.0055); b.sten(20, v(-0.030, 0.362, 0.2102), Z, 0.110); b.sten(12, v(-0.030, 0.344, 0.2102), Z, 0.080); b.paint(b.rect(0.066, 0, 0.034, 0.034), C, b.face(v(0, 0.354, 0.204), Z), 0.0066)
	for g: float in GG: b.wire([v(g * 0.092, 0.268, 0.150), v(g * 0.098, 0.170, 0.150), v(g * 0.040, 0.100, 0.082)], 0.0120, K, 8, 6); b.blk(v(g * 0.146, 0.380, 0.150), v(0.020, 0.150, 0.060), D, 0.005)
	b.cyl(v(0.110, 0.480, 0.150), v(0.110, 0.626, 0.162), 0.0195, D2, 18, 0.003); b.cyl(v(0.110, 0.626, 0.162), v(0.110, 0.632, 0.1625), 0.0145, K, 14); b.hoop(v(0.110, 0.560, 0.157), v(0, 1, 0.08).normalized(), 0.0245, 0.006, 0.050, S, 20, 0.002); b.sten(21, v(0.110, 0.40, 0.2045), Z, 0.05)
	b.octs([[0.500, 0.046, 0.050, 0.160, 0.014, 0.014, -0.128], [0.530, 0.056, 0.040, 0.174, 0.018, 0.018, -0.130], [0.622, 0.052, 0.050, 0.168, 0.018, 0.018, -0.130], [0.646, 0.036, 0.068, 0.150, 0.012, 0.012, -0.130]], A, 0.006); knob(b, v(-0.184, 0.580, 0.108), -X, 0.034, 0.012, D2, A2); port(b, b.face(v(-0.130, 0.584, 0.0435), v(0, 0.1, -1)), 0.056, 0.034, D2, 3); aerial(b, v(-0.130, 0.640, 0.130), 0.26, v(0, 0, 0.02))

static func _torso_enforcer(b, q: Dictionary) -> void:
	b.pair([[0.062, 0.060, -0.122], [0.058, -0.052, -0.148], [0.036, -0.150, -0.096], [0.058, 0.044, 0.104], [0.048, -0.080, 0.114], [0.032, -0.146, 0.064]], A, 0.006); hatch(b, fz(b, 0.060, -0.122, -0.052, -0.148, 0.030), [u(-0.052, 0.022), u(0.052, 0.022), u(0.046, -0.020), u(-0.046, -0.020)], 0.007, A2, [0, 1], 0.0052); hatch(b, fz(b, 0.060, -0.122, -0.052, -0.148, -0.022), [u(-0.034, 0.024), u(0.034, 0.024), u(0.042, -0.026), u(-0.042, -0.026)], 0.007, D2, [])
	hatch(b, fz(b, -0.052, -0.148, -0.150, -0.096, -0.098), [u(-0.040, 0.036), u(0.040, 0.036), u(0.026, -0.036), u(-0.026, -0.036)], 0.006, D, [])
	for g: float in GG:
		band(b, [[0.046, -0.142, -0.010, 0.066, 0, -1], [0.112, -0.132, 0.034, 0.110, 0.45, -1], [0.186, -0.074, 0.084, 0.158, 1, -0.45], [0.196, 0.040, 0.074, 0.156, 1, 0.25], [0.128, 0.110, 0.010, 0.094, 0.6, 1], [0.040, 0.130, -0.036, 0.050, 0, 1]], 0.028, A, 0.006, g)
		var pf := f3(b, v(g * 0.112, 0.110, -0.132), v(g * 0.186, 0.158, -0.074), v(g * 0.150, 0.060, -0.102)); hatch(b, pf, [u(-0.030, -0.002 - g * 0.016), u(0.030, -0.002 + g * 0.016), u(0.030, -0.030 + g * 0.016), u(-0.030, -0.030 - g * 0.016)], 0.005, A2, [0, 2]); b.caps([v(g * 0.1905, 0.126, -0.036), v(g * 0.1945, 0.126, 0.018)], v(g, 0, -0.08), 0.0062)
		b.wire([v(g * 0.036, -0.115, 0.090), v(g * 0.096, -0.130, 0.096), v(g * 0.126, -0.080, 0.050)], 0.0075, K); b.ram(v(g * 0.042, -0.112, -0.080), v(g * 0.114, -0.094, -0.058), 0.0105)
	_hips(b, q.hipw, 0.078); _waist(b, 1.05, 0.060, 0.300)
	# belly: hexagonal scales, tapering down into the cradle
	b.octs([[0.050, 0.052, -0.084, -0.02, 0.020], [0.150, 0.078, -0.104, -0.02, 0.028], [0.262, 0.102, -0.128, -0.02, 0.036]], U, 0.004)
	for r_ in 5:
		var y := 0.074 + r_ * 0.043; var t := r_ / 4.0; var fz_ := lerpf(-0.0895, -0.124, t); var w := lerpf(0.036, 0.046, t); hatch(b, b.face(v(0, y, fz_), v(0, 0.16, -1)), [u(-w, 0.0), u(-w * 0.68, 0.0195), u(w * 0.68, 0.0195), u(w, 0.0), u(w * 0.68, -0.0195), u(-w * 0.68, -0.0195)], 0.010, D2 if r_ % 2 else D, [])
		if r_ > 0:
			for g: float in GG: hatch(b, b.face(v(g * lerpf(0.058, 0.088, t), y - 0.021, fz_ + lerpf(0.016, 0.022, t)), v(g * 0.62, 0.16, -1)), [u(-0.026, 0.0), u(-0.017, 0.018), u(0.017, 0.018), u(0.026, 0.0), u(0.017, -0.018), u(-0.017, -0.018)], 0.009, D if r_ % 2 else D2, [])
	# chest: a broad wedge
	b.form([b.rg(0.250, [[0.080, -0.090], [0.132, -0.062], [0.126, 0.066], [0.082, 0.092]]), b.rg(0.312, [[0.106, -0.158], [0.196, -0.092], [0.188, 0.096], [0.110, 0.126]]), b.rg(0.408, [[0.098, -0.206], [0.238, -0.102], [0.230, 0.110], [0.140, 0.146]]), b.rg(0.440, [[0.094, -0.206], [0.240, -0.098], [0.232, 0.110], [0.142, 0.148]]), b.rg(0.540, [[0.084, -0.140], [0.214, -0.058], [0.210, 0.098], [0.136, 0.136]]), b.rg(0.584, [[0.082, -0.098], [0.154, -0.046], [0.152, 0.084], [0.106, 0.114]])], A, 0.007)
	var fr := fz(b, 0.440, -0.206, 0.540, -0.140, 0.490); hatch(b, fr, [u(-0.078, 0.052), u(-0.044, 0.052), u(-0.034, 0.036), u(0.034, 0.036), u(0.044, 0.052), u(0.078, 0.052), u(0.086, -0.050), u(-0.086, -0.050)], 0.008, A2, [0, 5, 6, 7], 0.0056); b.sten(2, fr * v(0, 0.012, 0.008), fr.basis.z, 0.110); b.sten(27, fr * v(0, -0.012, 0.008), fr.basis.z, 0.070)
	var lo := fz(b, 0.312, -0.158, 0.408, -0.206, 0.355); hatch(b, lo, [u(-0.098, 0.050), u(0.098, 0.050), u(0.088, -0.010), u(0.060, -0.046), u(-0.060, -0.046), u(-0.088, -0.010)], 0.006, A2, [0, 1]); hatch(b, b.face(lo * v(0, -0.024, 0.006), lo.basis.z), [u(-0.062, 0.030), u(0.062, 0.030), u(0.058, -0.004), u(0.040, -0.024), u(-0.040, -0.024), u(-0.058, -0.004)], 0.008, B, []); b.paint(b.rect(0, 0.036, 0.060, 0.010), C, lo, 0.0066)
	for g: float in GG:
		var ck := f3(b, v(g * 0.094, 0.440, -0.206), v(g * 0.240, 0.440, -0.098), v(g * 0.149, 0.540, -0.099)); hatch(b, ck, [u(-0.052, 0.026), u(0.052, 0.026), u(0.066, -0.030), u(-0.066, -0.030)], 0.007, A2, [0, 1, 2, 3], 0.0052); b.ext(b.rect(g * -0.012, 0.004, 0.034, 0.010, 0.004), 0.006, 0.0085, K, 0.001, ck)
		var cl := f3(b, v(g * 0.098, 0.408, -0.206), v(g * 0.238, 0.408, -0.102), v(g * 0.151, 0.312, -0.125)); port(b, b.face(cl * v(g * 0.004, 0.004, 0), cl.basis.z, v(g * 0.5, 1, 0)), 0.062, 0.036, D2, 0); b.ext(b.rect(0, 0, 0.042, 0.018, 0.003), 0.0, 0.004, B, 0.001, b.face(cl * v(g * 0.004, 0.004, 0), cl.basis.z, v(g * 0.5, 1, 0))); b.cap(cl * v(g * -0.044, 0.030, 0), cl.basis.z, 0.0060); b.cap(cl * v(g * 0.050, 0.030, 0), cl.basis.z, 0.0060)
		b.vents(fx(b, 0.312, g * 0.192, 0.408, g * 0.234, 0.350, 0.010), 0.110, 0.050, 4)
		# trapezius: long sloping cowls with a lamp in each nose
		b.form([[-0.124, 0.076, 0.140, 0.522, 0.560], [-0.070, 0.082, 0.178, 0.548, 0.606], [0.060, 0.084, 0.182, 0.556, 0.618], [0.126, 0.070, 0.150, 0.520, 0.580]].map(func(p: Array) -> Array: return [v(g * p[1], p[3], p[0]), v(g * p[2], p[3] - 0.024, p[0]), v(g * p[2], p[4] - 0.034, p[0]), v(g * (p[2] - 0.036), p[4], p[0]), v(g * (p[1] + 0.008), p[4], p[0])]), A, 0.006)
		port(b, b.face(v(g * 0.110, 0.5455, -0.1255), v(0, 0.0, -1)), 0.054, 0.026, D2, 0); b.ext(b.rect(0, 0, 0.034, 0.008, 0.002), 0.0, 0.003, G, 0.0, b.face(v(g * 0.110, 0.5455, -0.1250), F)); b.caps([v(g * 0.122, 0.6095, -0.020), v(g * 0.122, 0.6150, 0.044)], Y, 0.0062)
		b.hoop(v(g * 0.216, q.aim, 0.008), X, 0.118, 0.014, 0.050, A2, 38, 0.004); bearing(b, v(g * 0.226, q.aim, 0.008), X * g, 0.101, 16); b.cyl(v(g * 0.200, q.aim, 0), v(g * (q.shoulder - 0.02), q.aim, 0), 0.050, D, 22)
	b.hoop(v(0, 0.594, 0.004), Y, 0.096, 0.020, 0.034, D, 30, 0.004); b.turn([[0.572, 0.0], [0.572, 0.084], [0.588, 0.074], [0.588, 0.0]], K, b.at(v(0, 0, 0.004)), 24, 0.0)
	# back: twin radiators round a spine
	b.octs([[0.270, 0.120, 0.100, 0.180, 0.030], [0.305, 0.156, 0.110, 0.206, 0.034], [0.500, 0.166, 0.110, 0.212, 0.036], [0.556, 0.130, 0.100, 0.176, 0.030]], A, 0.006); hatch(b, b.face(v(0, 0.405, 0.2090), v(0, -0.03, 1)), [u(-0.034, 0.090), u(0.034, 0.090), u(0.044, 0.060), u(0.044, -0.090), u(-0.044, -0.090), u(-0.044, 0.060)], 0.012, A2, [0, 1, 3, 4], 0.0055); b.sten(23, v(0, 0.440, 0.2225), v(0, -0.03, 1), 0.070); b.paint(b.rect(0, -0.030, 0.050, 0.012), C, b.face(v(0, 0.405, 0.2210), v(0, -0.03, 1)))
	for g: float in GG: b.vents(b.face(v(g * 0.096, 0.415, 0.2095), v(0, -0.03, 1)), 0.072, 0.150, 9); b.paint(b.rect(0, 0, 0.072, 0.016), B, b.face(v(g * 0.096, 0.324, 0.2075), v(0, -0.03, 1))); b.wire([v(g * 0.090, 0.285, 0.156), v(g * 0.098, 0.180, 0.156), v(g * 0.044, 0.110, 0.086)], 0.0120, K, 8, 6)
	b.cyl(v(0.128, 0.548, 0.150), v(0.128, 0.610, 0.154), 0.0165, D, 16, 0.003); aerial(b, v(0.128, 0.608, 0.154), 0.20, v(0.01, 0, 0.02))

static func _torso_infantry(b, q: Dictionary) -> void:
	# what's underneath: a ribbed suit over the frame
	var under = Smith.Soft.new([[-0.150, 0.050, -0.060, 0.060, 2.6], [-0.090, 0.092, -0.092, 0.092, 2.6], [-0.010, 0.128, -0.100, 0.098, 2.6], [0.080, 0.122, -0.090, 0.084, 2.6], [0.180, 0.134, -0.100, 0.088, 2.6], [0.320, 0.168, -0.120, 0.104, 2.8], [0.420, 0.172, -0.104, 0.100, 2.8], [0.478, 0.112, -0.064, 0.078, 2.6], [0.505, 0.066, -0.052, 0.062, 2.2]])
	b.body(under, [-0.150, -0.120, -0.075, -0.030, 0.020, 0.080, 0.150, 0.220, 0.300, 0.370, 0.420, 0.455, 0.480, 0.505], 32, U)
	for i in 5: b.shell(under, [[0.0655 + i * 0.021, -0.5, 0.5], [0.070 + i * 0.021, -0.5, 0.5], [0.082 + i * 0.021, -0.5, 0.5], [0.0870 + i * 0.021, -0.5, 0.5]], 32, 0.0045, K, 0.004, Transform3D.IDENTITY, 0.002)
	# plate carrier
	var pc = Smith.Soft.new([[0.130, 0.140, -0.112, 0.100, 3.2], [0.220, 0.158, -0.134, 0.112, 3.4], [0.340, 0.168, -0.142, 0.116, 3.4], [0.420, 0.140, -0.122, 0.108, 3.2], [0.470, 0.108, -0.096, 0.098, 3.0]])
	b.shell(pc, [[0.150, -0.170, 0.170], [0.200, -0.185, 0.185], [0.270, -0.190, 0.190], [0.345, -0.175, 0.175], [0.395, -0.140, 0.140], [0.440, -0.110, 0.110], [0.462, -0.100, 0.100]], 18, 0.012, W, 0.014, Transform3D.IDENTITY, 0.004)
	b.shell(pc, [[0.150, 0.330, 0.670], [0.200, 0.315, 0.685], [0.345, 0.325, 0.675], [0.395, 0.360, 0.640], [0.462, 0.400, 0.600]], 18, 0.012, W, 0.014, Transform3D.IDENTITY, 0.004)
	var w2: Array = Smith.mt("c6b892", 0.0, 0.95, 1)
	for g: float in GG: b.shell(pc, [[0.168, 0.165 * g, 0.335 * g], [0.176, 0.165 * g, 0.335 * g], [0.280, 0.170 * g, 0.330 * g], [0.288, 0.170 * g, 0.330 * g]], 10, 0.009, w2, 0.010, Transform3D.IDENTITY, 0.003)
	for i in 4: # webbing, stitched every few centimetres
		var y := 0.262 + i * 0.034; var e: float = [0.168, 0.165, 0.150, 0.118][i]; b.shell(pc, [[y, -e, e], [y + 0.003, -e, e], [y + 0.017, -e, e], [y + 0.020, -e, e]], 16, 0.0155, w2, 0.004, Transform3D.IDENTITY, 0.0012); b.shell(pc, [[y, 0.5 - e * 0.9, 0.5 + e * 0.9], [y + 0.020, 0.5 - e * 0.9, 0.5 + e * 0.9]], 14, 0.0155, w2, 0.004, Transform3D.IDENTITY, 0.0012)
		for k in 7: var uu := lerpf(-e, e, (k + 0.5) / 7.0); var o: Vector3 = pc.out(uu, y); b.seam(pc.at(uu, y) + o * 0.0157, pc.at(uu, y + 0.020) + o * 0.0157, o, 0.0024)
	for i in 3: var uu: float = [-0.088, 0.0, 0.088][i]; pouch(b, b.face(pc.at(uu, 0.196) + pc.out(uu, 0.196) * 0.011, pc.out(uu, 0.196) * v(1, 0, 1)), 0.066, 0.112, 0.030)
	pouch(b, b.face(pc.at(-0.125, 0.330) + pc.out(-0.125, 0.330) * 0.014, pc.out(-0.125, 0.330)), 0.044, 0.084, 0.024, w2)
	for i in 4: var o: Vector3 = pc.out(0.124, 0.292 + i * 0.020); var p: Vector3 = pc.at(0.124, 0.292 + i * 0.020) + o * 0.019; var t := Y.cross(o).normalized(); b.cyl(p - t * 0.024, p + t * 0.024, 0.0080, Smith.mt("8a2f22", 0.0, 0.5), 12, 0.001); b.cyl(p + t * 0.024, p + t * 0.030, 0.0084, Br, 12)
	hatch(b, b.face(pc.at(0.0, 0.418) + pc.out(0.0, 0.418) * 0.012, pc.out(0.0, 0.418)), b.rect(0, 0, 0.090, 0.026, 0.004), 0.004, U, []); b.sten(16, pc.at(0.0, 0.418) + pc.out(0.0, 0.418) * 0.0162, pc.out(0.0, 0.418), 0.080, Y); b.paint(b.rect(0, 0, 0.030, 0.018), C, b.face(pc.at(0.075, 0.418) + pc.out(0.075, 0.418) * 0.0128, pc.out(0.075, 0.418)))
	for g: float in GG:
		strap(b, [v(g * 0.080, 0.440, -0.128), v(g * 0.084, 0.488, -0.094), v(g * 0.088, 0.512, -0.040), v(g * 0.090, 0.514, 0.030), v(g * 0.086, 0.488, 0.086), v(g * 0.080, 0.440, 0.120)], 0.027, 0.015, W, X, 0.004); strap(b, [v(g * 0.081, 0.4505, -0.1345), v(g * 0.084, 0.500, -0.099)], 0.019, 0.010, U, X); strap(b, [v(g * 0.0835, 0.476, -0.120), v(g * 0.084, 0.488, -0.112)], 0.022, 0.012, K, X)
		pouch(b, b.face(v(g * 0.168, 0.224, -0.020), v(g, -0.04, -0.12)), 0.070, 0.100, 0.032, w2); b.ext(b.rect(0, 0, 0.060, 0.030, 0.006), 0.0, 0.010, K, 0.003, b.face(v(g * 0.174, 0.226, 0.070), v(g, 0, 0.35)))
		# neck guard and shoulder stub
		band(b, [[0.052, -0.052, 0.480, 0.520, 0.5, -1], [0.078, -0.014, 0.484, 0.546, 1, -0.3], [0.076, 0.040, 0.484, 0.552, 1, 0.4], [0.040, 0.074, 0.480, 0.540, 0.4, 1]], 0.016, U, 0.004, g); boot(b, v(g * 0.140, q.aim, 0), v(g * (q.shoulder - 0.026), q.aim, 0), 0.066, 0.056, 4)
		_groin(b, q, g)
	b.cyl(v(-0.112, 0.470, -0.096), v(-0.112, 0.548, -0.070), 0.0185, D, 18, 0.004); b.cap(v(-0.112, 0.546, -0.071), v(0, 1, 0.33), 0.010); aerial(b, v(-0.112, 0.540, -0.072), 0.20, v(-0.01, 0, 0.04)); b.wire([v(-0.104, 0.476, -0.108), v(-0.082, 0.42, -0.142), v(-0.095, 0.375, -0.150)], 0.0042, K)
	# belt
	var bl = Smith.Soft.new([[-0.040, 0.128, -0.106, 0.104, 2.8], [0.080, 0.128, -0.104, 0.100, 2.8]]); b.shell(bl, [[-0.004, -0.5, 0.5], [0.002, -0.5, 0.5], [0.038, -0.5, 0.5], [0.044, -0.5, 0.5]], 32, 0.009, W, 0.008, Transform3D.IDENTITY, 0.003); b.ext(b.rect(0, 0, 0.052, 0.046, 0.008), 0.0, 0.009, D, 0.003, b.face(bl.at(0, 0.020) + F * 0.009, F)); b.ext(b.rect(0, 0, 0.026, 0.030, 0.004), 0.009, 0.013, D2, 0.002, b.face(bl.at(0, 0.020) + F * 0.009, F))
	for uu: float in [-0.29, -0.20, -0.115, 0.115, 0.20, 0.29, 0.40, 0.60]: pouch(b, b.face(bl.at(uu, 0.010) + bl.out(uu, 0.010) * 0.008, bl.out(uu, 0.010) * v(1, 0, 1)), 0.052 if absf(uu) < 0.3 else 0.066, 0.068, 0.028, w2 if int(absf(uu) * 100) % 2 else W)
	# groin plate and seat
	b.pair([[0.062, 0.000, -0.108], [0.052, -0.060, -0.126], [0.030, -0.148, -0.096], [0.018, -0.165, -0.050], [0.050, 0.000, -0.080], [0.026, -0.140, -0.050]], A, 0.007); hatch(b, fz(b, 0.0, -0.108, -0.060, -0.126, -0.034), [u(-0.036, 0.020), u(0.036, 0.020), u(0.032, -0.022), u(-0.032, -0.022)], 0.005, A2, [2, 3]); b.pair([[0.070, -0.004, 0.106], [0.056, -0.080, 0.118], [0.026, -0.150, 0.080], [0.060, -0.004, 0.080], [0.024, -0.146, 0.050]], A, 0.007)
	# back: battery and drinking tube, which nobody uses
	b.octs([[0.190, 0.082, 0.112, 0.176, 0.020], [0.210, 0.096, 0.112, 0.190, 0.024], [0.400, 0.092, 0.112, 0.186, 0.024], [0.425, 0.074, 0.112, 0.164, 0.018]], W, 0.007); hatch(b, b.face(v(0, 0.330, 0.1880), v(0, 0.02, 1)), b.rect(0, 0, 0.130, 0.110, 0.012), 0.010, A, [0, 2, 4, 6], 0.0050); b.vents(b.face(v(0, 0.350, 0.198), Z), 0.090, 0.040, 4); b.sten(20, v(0, 0.306, 0.1985), Z, 0.090)
	for g: float in GG: strap(b, [v(g * 0.052, 0.190, 0.176), v(g * 0.052, 0.212, 0.1905), v(g * 0.052, 0.270, 0.1905)], 0.010, -0.004, K, X, 0.001); b.wire([v(g * 0.070, 0.418, 0.150), v(g * 0.092, 0.500, 0.092), v(g * 0.060, 0.520, 0.060)], 0.0075, K)

static func _groin(b, q: Dictionary, g: float) -> void: # bellows in the crease of the hip
	b.cyl(v(g * 0.040, -0.04, 0), v(g * (q.hipw - 0.02), -0.04, 0), 0.052, U, 20)
	for i in 5: var t := i / 4.0; b.hoop(v(g * lerpf(0.050, q.hipw - 0.026, t), lerpf(-0.076, -0.050, t), 0), v(g * 1.0, -0.62 + t * 0.5, 0).normalized(), lerpf(0.082, 0.088, t), 0.024, 0.0125, K, 26, 0.004)

static func _torso_synth(b, q: Dictionary) -> void:
	# inside: a dark spindle with its wiring on show at the waist
	var inn = Smith.Soft.new([[-0.105, 0.030, -0.050, 0.050, 2.2], [-0.060, 0.062, -0.074, 0.074, 2.2], [0.000, 0.092, -0.080, 0.078, 2.2], [0.060, 0.094, -0.070, 0.066, 2.2], [0.130, 0.092, -0.070, 0.062, 2.2], [0.210, 0.108, -0.084, 0.072, 2.3], [0.320, 0.136, -0.100, 0.084, 2.4], [0.420, 0.128, -0.080, 0.084, 2.4], [0.465, 0.078, -0.044, 0.062, 2.2], [0.485, 0.050, -0.036, 0.048, 2.0]])
	b.body(inn, [-0.105, -0.080, -0.040, 0.000, 0.040, 0.080, 0.130, 0.180, 0.240, 0.300, 0.360, 0.410, 0.445, 0.468, 0.485], 30, U)
	var red: Array = Smith.mt("7a2a26", 0.0, 0.45); var tl: Array = Smith.mt("2f5a66", 0.0, 0.45)
	for g: float in GG:
		for i in 6:
			var u0 := g * (0.135 + i * 0.030); var P := []
			for y: float in [-0.020, 0.040, 0.090, 0.150, 0.215]: P.append(inn.at(u0 + g * 0.012 * sin(y * 40.0 + i), y) + inn.out(u0, y) * 0.004)
			b.wire(P, 0.0058 if i % 2 else 0.0042, [K, red, K, tl, K, D2][i], 8, 5)
		b.ram(v(g * 0.082, 0.030, 0.046), v(g * 0.094, 0.215, 0.050), 0.0090, 0.5); knob(b, v(g * 0.092, 0.196, -0.040), v(g * 0.9, 0, -0.5).normalized(), 0.013, 0.006, D2, S)
	# belly: graphite scales
	for r_ in 5:
		var y: float = 0.030 + r_ * 0.050; var w: float = [0.034, 0.046, 0.055, 0.060, 0.050][r_]; var o: Vector3 = inn.out(0.0, y); hatch(b, b.face(inn.at(0, y) + o * 0.001, o * v(1, 0.5, 1)), [u(-w, 0), u(-w * 0.62, 0.0235), u(w * 0.62, 0.0235), u(w, 0), u(w * 0.62, -0.0235), u(-w * 0.62, -0.0235)], 0.0085, B, [])
		if r_ > 0:
			for g: float in GG: var uu: float = g * [0.0, 0.115, 0.122, 0.118, 0.105][r_]; var o2: Vector3 = inn.out(uu, y - 0.024); hatch(b, b.face(inn.at(uu, y - 0.024) + o2 * 0.001, o2), [u(-0.026, 0), u(-0.014, 0.0220), u(0.014, 0.0220), u(0.026, 0), u(0.014, -0.0220), u(-0.014, -0.0220)], 0.0070, Smith.mt("c8c8c8", 0.0, 0.62, 2), [])
	# shell: two breast plates, ribs, shoulder blades. The gaps are two millimetres
	var ch = Smith.Soft.new([[0.170, 0.108, -0.082, 0.078, 2.4], [0.230, 0.130, -0.106, 0.092, 2.5], [0.300, 0.153, -0.132, 0.102, 2.5], [0.345, 0.160, -0.136, 0.106, 2.5], [0.400, 0.150, -0.112, 0.104, 2.4], [0.440, 0.116, -0.076, 0.092, 2.3], [0.466, 0.082, -0.050, 0.074, 2.2]])
	for g: float in GG:
		b.shell(ch, [[0.296, 0.006 * g, 0.148 * g, -0.014], [0.312, 0.005 * g, 0.168 * g, -0.010], [0.340, 0.005 * g, 0.185 * g], [0.372, 0.005 * g, 0.186 * g], [0.404, 0.005 * g, 0.172 * g], [0.432, 0.012 * g, 0.150 * g], [0.452, 0.060 * g, 0.130 * g]], 16, 0.006, A, 0.010, Transform3D.IDENTITY, 0.0030)
		b.shell(ch, [[0.206, 0.128 * g, 0.330 * g], [0.216, 0.108 * g, 0.332 * g], [0.240, 0.080 * g, 0.334 * g], [0.262, 0.045 * g, 0.330 * g], [0.280, 0.007 * g, 0.320 * g], [0.290, 0.005 * g, 0.200 * g]], 18, 0.005, A, 0.010, Transform3D.IDENTITY, 0.0026)
		b.shell(ch, [[0.206, 0.338 * g, 0.496 * g], [0.260, 0.338 * g, 0.496 * g], [0.330, 0.345 * g, 0.496 * g], [0.395, 0.350 * g, 0.496 * g], [0.440, 0.375 * g, 0.496 * g]], 14, 0.006, A, 0.010, Transform3D.IDENTITY, 0.0030)
		var o: Vector3 = ch.out(0.075 * g, 0.405); knob(b, ch.at(0.130 * g, 0.404) + ch.out(0.130 * g, 0.404) * 0.0055, ch.out(0.130 * g, 0.404), 0.0065, 0.0016, D2, D); b.sten(27, ch.at(0.060 * g, 0.390) + ch.out(0.060 * g, 0.390) * 0.0065, ch.out(0.060 * g, 0.390), 0.030)
		# collarbone plate and the socket of the arm
		var cb = Smith.Soft.new([[0.436, 0.052, -0.050, 0.064, 2.6, g * 0.094], [0.456, 0.050, -0.044, 0.060, 2.6, g * 0.092], [0.472, 0.038, -0.030, 0.048, 2.4, g * 0.086], [0.480, 0.012, -0.008, 0.020, 2.2, g * 0.080]]); b.body(cb, [0.436, 0.446, 0.456, 0.466, 0.474, 0.480], 24, A)
		b.hoop(v(g * 0.148, q.aim - 0.002, 0.002), X, 0.060, 0.014, 0.020, D, 28, 0.004); b.hoop(v(g * 0.154, q.aim - 0.002, 0.002), X, 0.048, 0.008, 0.018, S, 26, 0.0015); b.ball_(v(g * 0.154, q.aim, 0), 0.038, D2, 1.0, 18, 10); b.wire([v(g * 0.140, q.aim + 0.040, -0.030), v(g * 0.170, q.aim + 0.030, -0.036), v(g * 0.182, q.aim - 0.010, -0.034)], 0.0040, red); b.wire([v(g * 0.140, q.aim - 0.050, -0.026), v(g * 0.170, q.aim - 0.040, -0.034), v(g * 0.186, q.aim - 0.020, -0.030)], 0.0045, K)
		b.cyl(v(g * 0.020, -0.04, 0), v(g * (q.hipw - 0.02), -0.04, 0), 0.034, D, 20); b.ball_(v(g * (q.hipw - 0.034), -0.04, 0), 0.050, D2, 1.0, 20, 11)
		for i in 5: var a := -0.9 + i * 0.45; b.wire([v(g * 0.052, 0.006 - absf(a) * 0.012, sin(a) * 0.072), v(g * 0.092, -0.030, sin(a) * 0.070), v(g * 0.090, -0.082, sin(a) * 0.052)], 0.0052 if i % 2 else 0.0068, [K, red, K, tl, K][i], 8, 4)
	b.ext(b.rect(0, 0, 0.030, 0.022, 0.004), 0.0, 0.004, A2, 0.0016, b.face(ch.at(0, 0.436) + ch.out(0, 0.436) * 0.004, ch.out(0, 0.436))); b.paint(b.rect(0, 0, 0.012, 0.008), C, b.face(ch.at(0, 0.436) + ch.out(0, 0.436) * 0.0084, ch.out(0, 0.436)))
	b.shell(ch, [[0.215, 0.492, 0.508], [0.440, 0.492, 0.508]], 2, 0.0075, D2, 0.010); b.ext(b.rect(0, 0, 0.005, 0.110), 0.0, 0.003, G, 0.0, b.face(ch.at(0.5, 0.330) + Z * 0.0080, ch.out(0.5, 0.330)))
	# pelvis: one piece, cut high over the legs
	var pv = Smith.Soft.new([[-0.118, 0.034, -0.052, 0.050, 2.2], [-0.090, 0.058, -0.080, 0.078, 2.2], [-0.040, 0.094, -0.096, 0.094, 2.3], [0.010, 0.116, -0.096, 0.092, 2.4], [0.050, 0.122, -0.088, 0.086, 2.4], [0.086, 0.120, -0.084, 0.082, 2.4]])
	b.shell(pv, [[-0.116, -0.16, 0.16], [-0.098, -0.115, 0.115], [-0.070, -0.085, 0.085], [-0.040, -0.082, 0.082], [-0.010, -0.100, 0.100], [0.004, -0.120, 0.120]], 16, 0.005, A, 0.010, Transform3D.IDENTITY, 0.0030); b.shell(pv, [[-0.116, 0.34, 0.66], [-0.090, 0.400, 0.600], [-0.050, 0.410, 0.590], [-0.010, 0.390, 0.610], [0.010, 0.370, 0.630]], 14, 0.005, A, 0.010, Transform3D.IDENTITY, 0.0030)
	for g: float in GG: b.shell(pv, [[0.008, 0.004 * g, 0.100 * g], [0.012, 0.004 * g, 0.150 * g], [0.026, 0.050 * g, 0.200 * g]], 8, 0.0, U, 0.002); band(b, _crest(pv, g), 0.012, A, 0.004)
	b.hoop(v(0, 0.478, 0.006), Y, 0.058, 0.012, 0.016, D, 28, 0.004)
## Rim of the synth's pelvis: low in front, high on the flanks, low again behind.
static func _crest(pv, g: float) -> Array:
	return range(11).map(func(i: int) -> Array: var t := i / 10.0; var uu := g * lerpf(0.002, 0.498, t); var h := sin(t * PI); var y0 := lerpf(-0.008, 0.040, h); var o: Vector3 = pv.out(uu, y0 + 0.02); var p: Vector3 = pv.at(uu, y0 + 0.02) + o * 0.007; return [p.x, p.z, y0, y0 + lerpf(0.030, 0.044, h), o.x, o.z])

# ---------------------------------------------------------------- arms

static func armu(body: String, left := false) -> RefCounted:
	if body == "xeno": return Xeno.armu(Models.RIG.xeno)
	var b = Smith.new(); var l: float = Models.RIG[body].armu
	match body:
		"scout":
			b.cyl(v(-0.050, 0, 0), v(0.030, 0, 0), 0.036, D, 22, 0.004); b.disc(v(0, 0, -0.026), F, 0.046, 0.022, D2, A2); b.disc(v(0, 0, 0.026), Z, 0.044, 0.020, D2, D)
			b.form([[0.0, 0.80], [0.014, 1.0], [0.110, 1.0], [0.124, 0.80]].map(func(z: Array) -> Array: return [u(0.010, 0.056), u(0.030, 0.076), u(0.062, 0.070), u(0.086, 0.034), u(0.086, -0.044), u(0.070, -0.084), u(0.050, -0.084), u(0.052, 0.018), u(0.034, 0.040), u(0.012, 0.036)].map(func(p: Vector2) -> Vector3: var o := u(0.052, 0.012); p = o + (p - o) * float(z[1]); return v(p.x, p.y, z[0] - 0.062))), A, 0.005)
			hatch(b, b.face(v(0.0860, -0.004, 0), X), [u(-0.040, 0.030), u(0.040, 0.030), u(0.040, -0.026), u(0.030, -0.036), u(-0.030, -0.036), u(-0.040, -0.026)], 0.005, A2, [0, 1, 3, 4]); b.sten(16, v(0.0910, 0.010, 0), X, 0.056); b.paint(b.rect(0, -0.014, 0.050, 0.010), C, b.face(v(0.0912, 0, 0), X)); b.cap(v(0.046, 0.0745, 0.0), v(0.2, 1, 0), 0.0055)
			b.cyl(v(0, -0.02, 0), v(0, -l + 0.02, 0), 0.023, D, 16)
			b.octs([ob(-0.076, -0.026, 0.036, -0.034, 0.034, 0.012), ob(-0.092, -0.033, 0.043, -0.043, 0.041, 0.015), ob(-0.176, -0.031, 0.039, -0.040, 0.037, 0.014), ob(-0.200, -0.024, 0.031, -0.032, 0.029, 0.011)], A, 0.005)
			hatch(b, b.face(v(0.004, -0.134, -0.0420), F), b.rect(0, 0, 0.040, 0.062, 0.008), 0.004, A2, [0, 4]); port(b, b.face(v(0.0412, -0.134, 0.0), v(1, -0.05, 0)), 0.026, 0.050, D2, 3); b.ram(v(-0.018, -0.036, 0.038), v(-0.012, -0.236, 0.032), 0.0105); b.wire([v(0.020, -0.052, 0.034), v(0.040, -0.14, 0.048), v(0.024, -0.225, 0.030)], 0.0055, K)
			pin(b, -l, 0.034, 0.026, D2, A2)
		"loader":
			b.cyl(v(-0.066, 0, 0), v(0.050, 0, 0), 0.050, D, 24, 0.005); b.disc(v(0, 0, -0.034), F, 0.062, 0.030, D2, D); b.disc(v(0, 0, 0.034), Z, 0.060, 0.026, D2, D); b.hoop(v(-0.050, 0, 0), X, 0.060, 0.012, 0.014, D2, 26, 0.002)
			b.form([[0.0, 0.82], [0.016, 1.0], [0.148, 1.0], [0.164, 0.82]].map(func(z: Array) -> Array: return [u(0.016, 0.082), u(0.036, 0.108), u(0.098, 0.108), u(0.126, 0.080), u(0.126, -0.084), u(0.108, -0.114), u(0.080, -0.114), u(0.078, 0.044), u(0.056, 0.070), u(0.020, 0.068)].map(func(p: Vector2) -> Vector3: var o := u(0.082, 0.0); p = o + (p - o) * float(z[1]); return v(p.x, p.y, z[0] - 0.082))), A, 0.006)
			var gd: Transform3D = b.face(v(0.1258, -0.002, 0), X); hatch(b, gd, [u(-0.060, 0.074), u(0.060, 0.074), u(0.066, 0.062), u(0.066, -0.062), u(0.060, -0.074), u(-0.060, -0.074), u(-0.066, -0.062), u(-0.066, 0.062)], 0.006, A2, [0, 1, 4, 5], 0.0060); knob(b, gd * v(0, 0.012, 0.004), X, 0.036, 0.010, D2, S); b.sten(14, gd * v(0, -0.040, 0.0062), X, 0.074); b.paint(b.rect(0, -0.058, 0.060, 0.012), C, gd, 0.0064)
			b.caps([v(0.066, 0.1075, -0.050), v(0.066, 0.1075, 0.050)], Y, 0.0065); b.cap(v(0.103, 0.062, -0.0815), F, 0.0060)
			b.cyl(v(0, -0.03, 0), v(0, -l + 0.02, 0), 0.030, D, 18); b.octs([ob(-0.070, -0.026, 0.028, -0.036, 0.034, 0.012), ob(-0.090, -0.036, 0.036, -0.050, 0.044, 0.015), ob(-0.178, -0.036, 0.036, -0.050, 0.044, 0.015), ob(-0.196, -0.030, 0.032, -0.042, 0.038, 0.013), ob(-0.226, -0.030, 0.032, -0.042, 0.038, 0.013), ob(-0.240, -0.024, 0.026, -0.034, 0.032, 0.011)], D2, 0.004)
			hatch(b, b.face(v(0, -0.134, -0.0500), F), b.rect(0, 0, 0.048, 0.070, 0.008), 0.004, D, [0, 4]); b.seam(v(-0.030, -0.187, -0.0465), v(0.030, -0.187, -0.0465), F, 0.003)
			b.form([[-0.112, 0.030], [-0.124, 0.040], [-0.200, 0.040], [-0.252, 0.022], [-0.260, 0.014]].map(func(p: Array) -> Array: return [v(0.034, p[0], -p[1]), v(0.050, p[0], -p[1]), v(0.050, p[0], p[1]), v(0.034, p[0], p[1])]), A, 0.004); port(b, b.face(v(0.0500, -0.164, 0), X), 0.036, 0.064, A2, 0); b.cap(v(0.050, -0.228, 0), X, 0.0060)
			b.ram(v(-0.020, -0.044, 0.050), v(-0.014, -0.262, 0.042), 0.0140); b.ram(v(0.014, -0.044, 0.052), v(0.012, -0.262, 0.044), 0.0120); b.wire([v(0.030, -0.050, 0.044), v(0.060, -0.16, 0.052), v(0.034, -0.262, 0.036)], 0.0075, K); pin(b, -l, 0.046, 0.034, D2, D)
		"enforcer":
			b.cyl(v(-0.070, 0, 0), v(0.060, 0, 0), 0.054, D, 24, 0.005); b.disc(v(0, 0, -0.038), F, 0.066, 0.032, D2, D); b.disc(v(0, 0, 0.038), Z, 0.064, 0.028, D2, D); b.hoop(v(-0.052, 0, 0), X, 0.066, 0.014, 0.016, D2, 26, 0.002)
			b.form([[0.0, 0.76], [0.026, 0.96], [0.060, 1.0], [0.136, 1.0], [0.170, 0.96], [0.196, 0.76]].map(func(z: Array) -> Array: return [u(0.004, 0.100), u(0.030, 0.132), u(0.090, 0.126), u(0.142, 0.070), u(0.150, -0.050), u(0.126, -0.128), u(0.096, -0.134), u(0.094, -0.030), u(0.082, 0.046), u(0.054, 0.084), u(0.010, 0.082)].map(func(p: Vector2) -> Vector3: var o := u(0.094, 0.0); p = o + (p - o) * float(z[1]); return v(p.x, p.y, z[0] - 0.098))), A, 0.007)
			var sl: Transform3D = b.face(v(0.1160, 0.098, 0), v(0.056, 0.052, 0)); hatch(b, sl, [u(-0.050, 0.028), u(0.050, 0.028), u(0.058, -0.024), u(-0.058, -0.024)], 0.006, A2, [0, 1, 2, 3], 0.0055); b.paint(b.rect(0, 0.002, 0.084, 0.020), B, sl, 0.0064)
			var fl: Transform3D = b.face(v(0.1460, 0.008, 0), v(1, 0.067, 0)); hatch(b, fl, [u(-0.056, 0.052), u(0.056, 0.052), u(0.062, 0.040), u(0.062, -0.040), u(0.050, -0.056), u(-0.050, -0.056), u(-0.062, -0.040), u(-0.062, 0.040)], 0.007, A2, [0, 1, 4, 5], 0.0060); b.paint(b.rect(0, 0.034, 0.108, 0.022), B, fl, 0.0074); b.sten(16, fl * v(0, 0.004, 0.0072), fl.basis.z, 0.088); b.paint(b.rect(0, -0.026, 0.030, 0.030), C, fl, 0.0074)
			var lw: Transform3D = b.face(v(0.1380, -0.090, 0), v(1, -0.31, 0)); port(b, lw, 0.070, 0.036, D2, 3); b.caps([v(0.060, 0.1290, -0.055), v(0.060, 0.1290, 0.055)], v(0.1, 1, 0), 0.0066)
			b.cyl(v(0, -0.03, 0), v(0, -l + 0.02, 0), 0.032, D, 18); b.octs([ob(-0.078, -0.032, 0.046, -0.042, 0.040, 0.014), ob(-0.098, -0.044, 0.058, -0.056, 0.052, 0.020), ob(-0.186, -0.042, 0.056, -0.056, 0.050, 0.020), ob(-0.226, -0.032, 0.044, -0.044, 0.040, 0.016), ob(-0.238, -0.028, 0.040, -0.038, 0.034, 0.014)], A, 0.006)
			hatch(b, b.face(v(0.007, -0.142, -0.0560), F), [u(-0.026, 0.038), u(0.026, 0.038), u(0.026, -0.032), u(0.014, -0.044), u(-0.014, -0.044), u(-0.026, -0.032)], 0.005, A2, [0, 1]); b.ext(b.rect(0, 0, 0.030, 0.016, 0.003), 0.0, 0.004, B, 0.001, b.face(v(0.006, -0.204, -0.0500), v(0, -0.30, -1))); port(b, b.face(v(0.0570, -0.142, -0.002), X), 0.036, 0.062, D2, 4)
			b.ram(v(-0.022, -0.046, 0.054), v(-0.014, -0.266, 0.044), 0.0150); b.wire([v(0.020, -0.050, 0.050), v(0.034, -0.16, 0.064), v(0.024, -0.266, 0.040)], 0.0080, K); b.wire([v(-0.030, -0.060, -0.040), v(-0.052, -0.15, -0.044), v(-0.030, -0.262, -0.036)], 0.0060, K); pin(b, -l, 0.049, 0.036, D2, D)
		"infantry":
			var su = soft([[-l + 0.006, 0.034, -0.038, 0.038, 2.2], [-0.215, 0.042, -0.046, 0.044, 2.3], [-0.120, 0.048, -0.052, 0.050, 2.3], [-0.020, 0.054, -0.058, 0.056, 2.3], [0.030, 0.046, -0.050, 0.048, 2.2], [0.058, 0.022, -0.026, 0.024, 2.0]]); b.body(su, [-l + 0.006, -0.255, -0.215, -0.170, -0.120, -0.070, -0.020, 0.010, 0.036, 0.050, 0.058], 22, U); boot(b, v(-0.062, 0, 0), v(0.0, 0, 0), 0.058, 0.060, 4)
			for i in 3: b.hoop(v(0, -0.232 - i * 0.0125, 0), Y, 0.0455 - i * 0.0010, 0.010, 0.0085, K, 22, 0.003)
			# the elbow itself: a ribbed joint that stays shut however far the arm folds, with a hinge plate on either side
			b.ball_(v(0, -l, 0), 0.0410, U, 1.0, 24, 13); for i in 7: var a := i * PI / 7.0; b.hoop(v(0, -l, 0), v(0, cos(a), sin(a)), 0.0432, 0.0075, 0.0070, K, 26, 0.0024)
			for g: float in GG: knob(b, v(g * 0.0370, -l, 0), X * g, 0.0270, 0.0125, A2, D2)
			var pd = soft([[-0.125, 0.044, -0.050, 0.046, 2.8, 0.056], [-0.060, 0.064, -0.074, 0.070, 3.0, 0.044], [0.000, 0.074, -0.082, 0.078, 3.0, 0.032], [0.050, 0.066, -0.072, 0.070, 2.8, 0.018], [0.082, 0.040, -0.046, 0.044, 2.5, 0.006], [0.094, 0.018, -0.020, 0.020, 2.2, 0.000]]); b.body(soft([[-0.066, 0.040, -0.050, 0.046, 2.8, 0.044], [-0.050, 0.055, -0.064, 0.060, 3.0, 0.042], [0.000, 0.066, -0.074, 0.070, 3.0, 0.032], [0.050, 0.058, -0.064, 0.062, 2.8, 0.018], [0.078, 0.034, -0.040, 0.038, 2.5, 0.006]]), [-0.066, -0.050, -0.020, 0.020, 0.050, 0.078], 18, U)
			b.shell(pd, [[-0.096, 0.080, 0.420, -0.022], [-0.070, 0.035, 0.465, -0.012], [-0.020, 0.000, 0.500], [0.026, -0.030, 0.530], [0.056, -0.050, 0.550], [0.076, -0.080, 0.580], [0.088, -0.120, 0.620]], 18, 0.008, A, 0.012, Transform3D.IDENTITY, 0.0040)
			b.shell(pd, [[-0.052, 0.130, 0.370], [-0.040, 0.110, 0.390], [0.030, 0.105, 0.395], [0.044, 0.125, 0.375]], 10, 0.0130, A2, 0.006, Transform3D.IDENTITY, 0.0030); var ps: Transform3D = _on(b, pd, 0.25, -0.004, 0.0132); b.sten(16, ps * v(0, 0.018, 0), ps.basis.z, 0.062); b.paint(b.rect(0, -0.012, 0.036, 0.022), C, ps, 0.0006); b.sten(27, ps * v(0, -0.034, 0), ps.basis.z, 0.040)
			for uu: float in [0.050, 0.450]: var cf: Transform3D = _on(b, pd, uu, 0.018, 0.0085); b.cap(cf.origin, cf.basis.z, 0.0062)
			var bc = soft([[-0.235, 0.043, -0.048, 0.044, 3.0, 0.003], [-0.180, 0.050, -0.056, 0.052, 3.2, 0.004], [-0.100, 0.050, -0.056, 0.052, 3.2, 0.004]]); b.shell(bc, [[-0.218, -0.060, 0.440, 0.010], [-0.200, -0.110, 0.470, 0.004], [-0.130, -0.130, 0.480], [-0.108, -0.110, 0.460]], 16, 0.006, A, 0.010, Transform3D.IDENTITY, 0.0030)
			hatch(b, b.face(v(0.0600, -0.158, 0), X), b.rect(0, 0, 0.044, 0.060, 0.008), 0.006, A2, [0, 2, 4, 6], 0.0040); hatch(b, b.face(v(0.004, -0.160, -0.0620), F), b.rect(0, 0, 0.040, 0.056, 0.006), 0.004, A2, []); b.shell(su, [[-0.098, -0.5, 0.5], [-0.094, -0.5, 0.5], [-0.080, -0.5, 0.5], [-0.076, -0.5, 0.5]], 22, 0.006, W, 0.004, Transform3D.IDENTITY, 0.0015); b.blk(v(0.052, -0.087, -0.028), v(0.012, 0.026, 0.022), K, 0.002, v(0, 0.5, 0))
		"synth":
			var red: Array = Smith.mt("7a2a26", 0.0, 0.45); var tl: Array = Smith.mt("2f5a66", 0.0, 0.45)
			b.cyl(v(-0.030, 0, 0), v(0.010, 0, 0), 0.036, D, 22, 0.004); b.ball_(Vector3.ZERO, 0.043, D2, 1.0, 20, 11); b.cyl(v(0, -0.02, 0), v(0, -l + 0.01, 0), 0.0215, D, 16)
			var ca = soft([[-0.100, 0.030, -0.038, 0.036, 2.2, 0.016], [-0.060, 0.044, -0.054, 0.050, 2.3, 0.012], [-0.010, 0.052, -0.061, 0.058, 2.3, 0.008], [0.030, 0.046, -0.053, 0.052, 2.2, 0.004], [0.054, 0.028, -0.033, 0.033, 2.1, 0.000], [0.066, 0.010, -0.012, 0.012, 2.0, -0.003]])
			b.shell(ca, [[-0.066, 0.050, 0.450, -0.030], [-0.052, -0.010, 0.510, -0.018], [-0.026, -0.060, 0.560, -0.006], [0.004, -0.090, 0.590], [0.030, -0.110, 0.610], [0.048, -0.130, 0.630], [0.058, -0.160, 0.660], [0.0645, -0.200, 0.700]], 20, 0.004, A, 0.008, Transform3D.IDENTITY, 0.0028); inlay(b, ca, 0.25, 0.004, 0.0190, 0.0190, 0.0068, D2); inlay(b, ca, 0.25, 0.004, 0.0150, 0.0150, 0.0086, B); b.sten(16, _on(b, ca, 0.10, 0.000, 0.0044).origin, ca.out(0.10, 0.000), 0.030); inlay(b, ca, 0.42, 0.010, 0.0060, 0.0060, 0.0056, C, 0.001)
			var up = soft([[-0.236, 0.031, -0.035, 0.036, 2.3], [-0.190, 0.037, -0.041, 0.042, 2.3], [-0.130, 0.041, -0.046, 0.046, 2.3], [-0.080, 0.041, -0.046, 0.046, 2.3], [-0.050, 0.037, -0.042, 0.042, 2.3]])
			b.body(up, [-0.236, -0.200, -0.150, -0.090, -0.050], 20, U); b.shell(up, [[-0.222, -0.5, 0.5, 0.026], [-0.205, -0.5, 0.5, 0.018], [-0.170, -0.5, 0.5, 0.004], [-0.130, -0.5, 0.5], [-0.100, -0.5, 0.5], [-0.084, -0.5, 0.5]], 28, 0.0035, A, 0.007, Transform3D.IDENTITY, 0.0024)
			b.shell(up, [[-0.170, 0.170, 0.330, -0.010], [-0.120, 0.160, 0.340], [-0.096, 0.180, 0.320, 0.006]], 8, 0.0065, B, 0.004, Transform3D.IDENTITY, 0.0020)
			for i in 6: var a := i * TAU / 6 + 0.3; b.wire([v(cos(a) * 0.020, -0.200, sin(a) * 0.024), v(cos(a) * 0.030, -0.244, sin(a) * 0.032), v(cos(a) * 0.022, -l + 0.004, sin(a) * 0.025)], [0.0062, 0.0040, 0.0058, 0.0040, 0.0062, 0.0046][i], [K, red, K, tl, D2, K][i], 7, 4)
			b.cyl(v(-0.022, -l, 0), v(0.022, -l, 0), 0.0245, D, 20, 0.003); b.turn([[0.0, 0.026], [0.010, 0.026], [0.014, 0.020], [0.014, 0.0]], A, b.along(v(0.022, -l, 0), v(1, -l, 0)), 22, 0.002); b.turn([[0.0, 0.0125], [0.0162, 0.0115], [0.0162, 0.0]], D2, b.along(v(0.022, -l, 0), v(1, -l, 0)), 18, 0.001); b.turn([[0.0, 0.024], [0.008, 0.024], [0.011, 0.018], [0.011, 0.0]], A2, b.along(v(-0.022, -l, 0), v(-1, -l, 0)), 20, 0.002)
	return b

static func arml(body: String, left := false) -> RefCounted:
	var b = Smith.new(); var l: float = Models.RIG[body].arml; _fore(b, body, l - 0.105, left); hand(b, l, {"scout": 0.96, "loader": 1.12, "enforcer": 1.14, "infantry": 1.02, "synth": 0.94, "xeno": 0.94}[body], A if body in ["loader", "synth", "enforcer", "xeno"] else A2, {"loader": 1.08, "enforcer": 1.12}.get(body, 1.0))
	if body == "enforcer": b.paint(b.rect(0, 0.026, 0.054, 0.010), B, b.face(v(0.0299, -l + 0.027, 0), X), 0.0096)
	return b
## Forearm from the elbow to the wrist at -w. The sleeves in first person are made of the same piece.
static func _fore(b, body: String, w: float, left := false) -> void:
	if body == "xeno": Xeno.fore(b, w); return
	match body:
		"scout":
			b.blk(v(0, -0.030, 0), v(0.034, 0.064, 0.042), D, 0.005); b.cyl(v(0, 0, 0), v(0, -w, 0), 0.021, D, 14)
			b.octs([[-0.040, 0.026, -0.030, 0.038, 0.010], [-0.062, 0.036, -0.044, 0.050, 0.015], [-0.128, 0.037, -0.044, 0.048, 0.015], [-w + 0.022, 0.027, -0.032, 0.034, 0.011], [-w + 0.010, 0.023, -0.027, 0.029, 0.009]], A, 0.005)
			hatch(b, b.face(v(0.0368, -0.096, 0.002), X), [u(-0.026, 0.028), u(0.026, 0.028), u(0.030, 0.016), u(0.018, -0.046), u(-0.018, -0.046), u(-0.030, 0.016)], 0.005, A2, [0, 1, 3, 4]); b.sten(12, v(0.0420, -0.096, 0.002), X, 0.044, Z); b.paint(b.rect(0, 0.026, 0.026, 0.010), C, b.face(v(0, -0.100, -0.0440), F), 0.0005)
			port(b, b.face(v(0, -0.138, -0.0425), v(0, -0.10, -1)), 0.030, 0.036, D2, 2); b.seam(v(-0.024, -0.168, -0.0395), v(0.024, -0.168, -0.0395), v(0, -0.10, -1), 0.003); b.vents(b.face(v(0, -0.095, 0.0492), Z), 0.036, 0.046, 3); b.ram(v(0.0, -0.030, 0.056), v(0, -w - 0.004, 0.036), 0.0088); b.wire([v(-0.030, -0.020, 0.020), v(-0.044, -0.09, 0.010), v(-0.024, -w - 0.004, 0.006)], 0.0052, K)
			b.hoop(v(0.002, -w, 0), Y, 0.031, 0.010, 0.013, D2, 22, 0.002)
		"loader":
			b.blk(v(0, -0.036, 0), v(0.044, 0.076, 0.056), D, 0.006); b.cyl(v(0, 0, 0), v(0, -w, 0), 0.027, D, 16)
			b.octs([[-0.044, 0.040, -0.050, 0.056, 0.012], [-0.066, 0.054, -0.067, 0.072, 0.015], [-0.200, 0.053, -0.064, 0.068, 0.015], [-w + 0.022, 0.045, -0.055, 0.057, 0.013], [-w + 0.010, 0.037, -0.045, 0.047, 0.011]], A, 0.006)
			for g: float in GG: b.pair([[0.0075, -0.026, -0.026], [0.0075, -0.026, 0.030], [0.0085, -0.080, -0.046], [0.0085, -0.080, 0.050]], A2, 0.003, b.at(v(g * 0.0440, 0, 0)))
			var fr: Transform3D = b.face(v(0, -0.134, -0.0655), v(0, -0.02, -1)); port(b, fr, 0.060, 0.106, A2, 0, 0.009); port(b, fr * b.at(v(0, 0, 0.0005)), 0.036, 0.080, D2, 7, 0.004); b.caps([v(-0.034, -0.072, -0.0665), v(0.034, -0.072, -0.0665), v(-0.032, -0.198, -0.0640), v(0.032, -0.198, -0.0640)], F, 0.0055)
			var o: Transform3D = b.face(v(0.0535, -0.130, 0.002), X); hatch(b, o, [u(-0.044, 0.050), u(0.044, 0.050), u(0.048, 0.040), u(0.040, -0.062), u(-0.040, -0.062), u(-0.048, 0.040)], 0.006, A2, [0, 1, 3, 4], 0.0055); b.vents(b.face(v(0, -0.120, 0.0705), Z), 0.056, 0.060, 4); b.paint(b.rect(0, 0, 0.040, 0.012), C, b.face(v(0, -0.206, 0.0680), Z))
			if left:
				b.cyl(v(0.078, -0.060, 0.010), v(0.078, -0.150, 0.010), 0.0185, D2, 18, 0.003); b.hoop(v(0.078, -0.082, 0.010), Y, 0.0215, 0.006, 0.014, S, 20, 0.002); b.cyl(v(0.078, -0.150, 0.010), v(0.078, -0.226, 0.010), 0.0140, D, 16, 0.002); b.ball_(v(0.078, -0.230, 0.010), 0.0170, D2, 1.0, 14, 8); b.blk(v(0.064, -0.112, 0.010), v(0.022, 0.030, 0.030), D, 0.004); b.blk(v(0.064, -0.206, 0.010), v(0.022, 0.022, 0.024), D, 0.004)
				b.wire([v(0.078, -0.062, 0.010), v(0.086, -0.018, 0.012), v(0.074, 0.030, 0.018), v(0.048, 0.040, 0.030), v(0.034, 0.010, 0.040)], 0.0095, K, 8, 7); b.hoop(v(0.079, -0.050, 0.010), v(0.1, 1, 0).normalized(), 0.0125, 0.005, 0.012, S, 16, 0.001)
			else: b.sten(24, o * v(0, 0.014, 0.0062), X, 0.070); b.sten(12, o * v(0, -0.010, 0.0062), X, 0.060); b.hazard(b.rect(0, -0.046, 0.064, 0.018), B, o, 0.026, 0.9)
			b.ram(v(0.010, -0.030, 0.066), v(0.004, -w - 0.004, 0.050), 0.0115); b.hoop(v(0.003, -w, 0), Y, 0.040, 0.012, 0.016, D2, 24, 0.003); b.hoop(v(0.003, -w - 0.016, 0), Y, 0.034, 0.012, 0.010, D, 24, 0.002)
		"enforcer":
			b.blk(v(0, -0.036, 0), v(0.048, 0.078, 0.060), D, 0.006); b.cyl(v(0, 0, 0), v(0, -w, 0), 0.029, D, 16)
			b.octs([[-0.042, 0.044, -0.056, 0.064, 0.016], [-0.084, 0.064, -0.080, 0.086, 0.026], [-0.158, 0.062, -0.076, 0.080, 0.026], [-w + 0.034, 0.050, -0.060, 0.062, 0.020], [-w + 0.012, 0.047, -0.056, 0.058, 0.018]], A, 0.006)
			b.octs([[-w + 0.034, 0.0525, -0.0625, 0.0645, 0.021], [-w + 0.014, 0.0500, -0.0590, 0.0610, 0.020]], B, 0.003) # wrist band
			var fr: Transform3D = b.face(v(0, -0.122, -0.0785), v(0, -0.05, -1)); hatch(b, fr, [u(-0.032, 0.034), u(0.032, 0.034), u(0.036, 0.020), u(0.030, -0.052), u(-0.030, -0.052), u(-0.036, 0.020)], 0.006, A2, [0, 1, 3, 4], 0.0052); b.paint(b.rect(0, 0.022, 0.046, 0.013), B, fr, 0.0064); b.paint(b.rect(0, -0.038, 0.044, 0.015), B, fr, 0.0064); b.seam(v(-0.034, -0.178, -0.0745), v(0.034, -0.178, -0.0745), v(0, -0.2, -1), 0.003)
			var o: Transform3D = b.face(v(0.0632, -0.120, 0.002), X); hatch(b, o, [u(-0.042, 0.036), u(0.042, 0.036), u(0.050, 0.020), u(0.040, -0.050), u(-0.040, -0.050), u(-0.050, 0.020)], 0.007, A2, [0, 1, 2, 3, 4, 5], 0.0055); b.sten(24, o * v(0, 0.008, 0.0072), X, 0.066); b.paint(b.rect(0, -0.026, 0.044, 0.014), C, o, 0.0074)
			for g: float in GG: var ed: Transform3D = b.face(v(g * 0.052, -0.120, -0.066), v(g, 0, -1)); b.ext([u(-0.005, 0.060), u(0.005, 0.060), u(0.006, -0.060), u(-0.006, -0.060)], -0.004, 0.006, A2, 0.0025, ed)
			b.blk(v(0.050, -0.030, 0.004), v(0.020, 0.064, 0.050), A, 0.006, v(0, 0, 0.10)); b.vents(b.face(v(0, -0.120, 0.0835), Z), 0.056, 0.060, 4); b.ram(v(-0.006, -0.030, 0.076), v(0.0, -w - 0.004, 0.052), 0.0120); b.wire([v(-0.044, -0.020, 0.030), v(-0.070, -0.10, 0.020), v(-0.040, -w - 0.002, 0.010)], 0.0068, K)
			b.hoop(v(0.003, -w, 0), Y, 0.043, 0.013, 0.016, D2, 24, 0.003); b.hoop(v(0.003, -w - 0.016, 0), Y, 0.036, 0.012, 0.010, D, 24, 0.002)
		"infantry":
			var su = soft([[-w - 0.004, 0.028, -0.031, 0.031, 2.2], [-0.200, 0.034, -0.038, 0.038, 2.3], [-0.110, 0.043, -0.048, 0.048, 2.4], [-0.040, 0.043, -0.048, 0.048, 2.4], [0.010, 0.036, -0.040, 0.040, 2.2]]); b.body(su, [-w - 0.004, -0.200, -0.155, -0.110, -0.070, -0.020, 0.010], 22, U)
			var fa = soft([[-w + 0.004, 0.033, -0.037, 0.036, 2.9], [-0.190, 0.040, -0.045, 0.044, 3.0], [-0.115, 0.049, -0.055, 0.054, 3.2], [-0.060, 0.051, -0.057, 0.056, 3.2], [-0.030, 0.046, -0.051, 0.051, 3.0]])
			b.shell(fa, [[-w + 0.014, -0.5, 0.5], [-0.200, -0.5, 0.5], [-0.160, -0.5, 0.5], [-0.115, -0.5, 0.5], [-0.075, -0.5, 0.5, -0.006], [-0.046, -0.5, 0.5, -0.022]], 28, 0.004, A, 0.010, Transform3D.IDENTITY, 0.0030)
			b.shell(fa, [[-0.196, 0.120, 0.380, -0.006], [-0.176, 0.105, 0.395], [-0.090, 0.100, 0.400], [-0.070, 0.120, 0.380, 0.006]], 12, 0.0095, A2, 0.007, Transform3D.IDENTITY, 0.0030); var o: Transform3D = _on(b, fa, 0.25, -0.120, 0.0098); b.sten(16, o * v(0, 0.010, 0), o.basis.z, 0.050); b.paint(b.rect(0, -0.012, 0.030, 0.010), C, o, 0.0006); b.caps([o * v(-0.030, 0.034, -0.002), o * v(0.030, 0.034, -0.002)], o.basis.z, 0.0044)
			b.shell(fa, [[-0.176, -0.066, 0.066], [-0.164, -0.076, 0.076], [-0.094, -0.080, 0.080], [-0.082, -0.066, 0.066]], 8, 0.0085, A2, 0.006, Transform3D.IDENTITY, 0.0026); b.shell(fa, [[-0.128, -0.5, 0.5], [-0.122, -0.5, 0.5]], 26, 0.0045, K, 0.002, Transform3D.IDENTITY, 0.001)
			# elbow pad
			var ep: Transform3D = b.face(v(0.024, 0.000, 0.046), v(0.42, 0.05, 1)); b.pair([[0.024, 0.044, 0.006], [0.034, 0.024, 0.010], [0.034, -0.030, 0.010], [0.022, -0.054, 0.004], [0.018, 0.030, 0.026], [0.022, 0.014, 0.030], [0.022, -0.020, 0.030], [0.014, -0.036, 0.024], [0.030, 0.040, -0.014], [0.030, -0.046, -0.014]], A2, 0.005, ep); b.cap(ep * v(0, -0.003, 0.0295), ep.basis.z, 0.0060)
			b.hoop(v(0.002, -w + 0.008, 0), Y, 0.0405, 0.012, 0.016, W, 24, 0.004); b.blk(v(0.040, -w + 0.008, -0.004), v(0.010, 0.018, 0.026), K, 0.002); b.hoop(v(0.002, -w - 0.008, 0), Y, 0.033, 0.010, 0.010, K, 22, 0.003)
		"synth":
			var red: Array = Smith.mt("7a2a26", 0.0, 0.45); var su = soft([[-w - 0.004, 0.023, -0.026, 0.026, 2.2], [-0.150, 0.029, -0.034, 0.033, 2.2], [-0.075, 0.033, -0.038, 0.038, 2.2], [-0.030, 0.026, -0.030, 0.030, 2.2], [0.004, 0.018, -0.020, 0.020, 2.0]]); b.body(su, [-w - 0.004, -0.150, -0.100, -0.060, -0.030, 0.004], 18, U)
			var fa = soft([[-w + 0.006, 0.027, -0.030, 0.030, 2.4], [-0.170, 0.033, -0.038, 0.037, 2.4], [-0.105, 0.040, -0.046, 0.046, 2.4], [-0.060, 0.041, -0.046, 0.048, 2.4], [-0.020, 0.034, -0.037, 0.042, 2.3], [0.004, 0.027, -0.028, 0.036, 2.2]])
			b.shell(fa, [[-w + 0.014, -0.5, 0.5], [-0.190, -0.5, 0.5], [-0.150, -0.5, 0.5], [-0.110, -0.5, 0.5, -0.004], [-0.080, -0.5, 0.5, -0.016], [-0.040, -0.5, 0.5, -0.040], [-0.016, -0.5, 0.5, -0.054]], 28, 0.0030, A, 0.007, Transform3D.IDENTITY, 0.0024)
			for uu: float in [0.21, 0.29]: b.seam(_on(b, fa, uu, -0.075, 0.0030).origin, _on(b, fa, uu, -0.185, 0.0030).origin, fa.out(uu, -0.13), 0.0018)
			inlay(b, fa, 0.25, -0.132, 0.0085, 0.0300, 0.0046, B); inlay(b, fa, 0.02, -0.112, 0.0040, 0.0040, 0.0042, D2, 0.001); b.sten(12, _on(b, fa, 0.10, -0.150, 0.0034).origin, fa.out(0.10, -0.150), 0.030); b.ext(b.rect(0, 0, 0.004, 0.026, 0.001), 0.0, 0.0008, C, 0.0, _on(b, fa, -0.11, -0.140, 0.0032))
			b.wire([v(0.008, 0.012, -0.020), v(0.010, -0.030, -0.034), v(0.006, -0.066, -0.032)], 0.0046, red); b.wire([v(-0.008, 0.012, -0.020), v(-0.010, -0.030, -0.035), v(-0.006, -0.066, -0.032)], 0.0058, K); b.wire([v(0.0, 0.010, -0.022), v(0.0, -0.034, -0.038), v(0.0, -0.068, -0.034)], 0.0040, K)
			b.hoop(v(0.002, -w, 0), Y, 0.0275, 0.010, 0.011, D2, 24, 0.003); b.hoop(v(0.002, -w - 0.011, 0), Y, 0.0245, 0.009, 0.007, D, 22, 0.002)

## Elbow and knee pins belong to the upper piece.
static func pin(b, y: float, r: float, w: float, m: Array, hub: Array) -> void:
	b.cyl(v(-w, y, 0), v(w, y, 0), r * 0.74, D, 20, 0.003)
	for g: float in GG: b.disc(v(g * w * 0.94, y, 0), X * g, r, r * 0.42, m, hub)

static func legu(body: String, left := false) -> RefCounted:
	if body == "xeno": return Xeno.legu(Models.RIG.xeno)
	var b = Smith.new(); var l: float = Models.RIG[body].thigh
	match body:
		"scout":
			b.cyl(v(-0.034, 0, 0), v(0.040, 0, 0), 0.050, D, 24, 0.004); knob(b, v(0.056, 0.0, 0), X, 0.050, 0.016, D2, S); b.cyl(v(0, -0.02, 0), v(0, -l + 0.02, 0), 0.030, D, 16)
			b.octs([ob(0.062, 0.022, 0.050, -0.026, 0.026, 0.008), ob(0.030, 0.014, 0.058, -0.058, 0.050, 0.014), ob(-0.030, 0.004, 0.063, -0.077, 0.058, 0.016), ob(-0.088, -0.046, 0.064, -0.082, 0.060, 0.018), ob(-0.250, -0.043, 0.056, -0.070, 0.050, 0.017), ob(-0.330, -0.033, 0.045, -0.055, 0.038, 0.013), ob(-0.345, -0.028, 0.040, -0.048, 0.034, 0.010)], A, 0.006)
			var n := v(0, -0.074, -1); hatch(b, b.face(v(0.006, -0.165, -0.0763), n), [u(-0.034, 0.066), u(-0.006, 0.100), u(0.040, 0.100), u(0.040, -0.070), u(0.026, -0.088), u(-0.020, -0.088), u(-0.034, -0.070)].map(func(p: Vector2) -> Vector2: return u(-p.x, p.y)), 0.007, A2, [0, 1, 2, 3, 5, 6]); b.sten(2, v(0.008, -0.215, -0.0800), n, 0.052)
			port(b, b.face(v(0.0610, -0.150, -0.004), v(1, -0.05, 0)), 0.034, 0.090, D2, 4); b.caps([v(0.0610, -0.070, -0.030), v(0.0610, -0.070, 0.030), v(0.0520, -0.292, 0.0)], v(1, -0.05, 0), 0.0050); b.vents(b.face(v(0.006, -0.160, 0.0565), v(0, -0.05, 1)), 0.060, 0.080, 4); b.sten(28, v(0.0550, -0.250, -0.004), v(1, -0.05, 0), 0.040)
			b.blk(v(0, -0.360, -0.022), v(0.044, 0.060, 0.034), D, 0.004); b.ram(v(-0.006, -0.310, -0.034), v(-0.006, -l + 0.004, -0.030), 0.0100, 0.4)
			for g: float in GG: b.pair([[0.010, -0.300, -0.026], [0.010, -0.300, 0.026], [0.012, -0.300, 0.0], [0.010, -l + 0.004, -0.022], [0.010, -l + 0.004, 0.022], [0.010, -l - 0.018, 0.0]], A2, 0.003, b.at(v(g * 0.034, 0, 0)))
			b.ram(v(0.0, -0.120, 0.068), v(0, -l + 0.02, 0.036), 0.0125, 0.62); b.wire([v(-0.034, -0.05, 0.050), v(-0.050, -0.18, 0.056), v(-0.030, -0.38, 0.034)], 0.0065, K); pin(b, -l, 0.040, 0.030, D2, A2)
		"loader", "enforcer":
			var en := body == "enforcer"; var k := 1.07 if en else 1.0; var o6 := func(y: float, xi: float, xo: float, f: float, bk: float, c: float) -> Array: return ob(y, xi * k, xo * k, f * k, bk * k, c * k)
			b.cyl(v(-0.044, 0, 0), v(0.058 * k, 0, 0), 0.062 * k, D, 24, 0.004); bearing(b, v(0.060 * k, 0, 0), X, 0.068 * k, 10); knob(b, v(0.066 * k, 0, 0), X, 0.036 * k, 0.014, D2, S); b.cyl(v(0, -0.02, 0), v(0, -l + 0.02, 0), 0.037 * k, D, 16)
			if en: b.octs([o6.call(0.060, -0.020, 0.040, -0.062, 0.030, 0.016), o6.call(0.020, -0.056, 0.058, -0.100, 0.050, 0.026), o6.call(-0.075, -0.074, 0.086, -0.120, 0.066, 0.030), o6.call(-0.225, -0.068, 0.078, -0.108, 0.060, 0.030), o6.call(-0.320, -0.052, 0.058, -0.082, 0.046, 0.020), o6.call(-0.345, -0.042, 0.048, -0.066, 0.036, 0.014)], A, 0.007)
			else: b.octs([o6.call(0.054, -0.018, 0.044, -0.060, 0.032, 0.012), o6.call(0.022, -0.056, 0.062, -0.094, 0.052, 0.016), o6.call(-0.080, -0.070, 0.080, -0.114, 0.066, 0.018), o6.call(-0.260, -0.066, 0.074, -0.104, 0.058, 0.018), o6.call(-0.335, -0.052, 0.058, -0.084, 0.046, 0.014), o6.call(-0.355, -0.044, 0.050, -0.072, 0.038, 0.011)], A, 0.006)
			var y1 := -0.075 if en else -0.080; var y2 := -0.225 if en else -0.260; var z1 := (-0.120 if en else -0.114) * k; var z2 := (-0.108 if en else -0.104) * k; var x1 := (0.086 if en else 0.080) * k; var x2 := (0.078 if en else 0.074) * k
			var fr: Transform3D = fz(b, y1, z1, y2, z2, -0.158, 0.004); var sd: Transform3D = fx(b, y1, x1, y2, x2, -0.158); var inn: Transform3D = fx(b, y1, -0.074 * k if en else -0.070, y2, -0.068 * k if en else -0.066, -0.158); var bk_: Transform3D = fz(b, y1, 0.066 * k, y2, (0.060 if en else 0.058) * k, -0.165, 0.004)
			if en:
				hatch(b, fr, [u(-0.040, 0.064), u(0.040, 0.064), u(0.050, 0.046), u(0.036, -0.070), u(0.018, -0.084), u(-0.018, -0.084), u(-0.036, -0.070), u(-0.050, 0.046)], 0.008, A2, [0, 1, 3, 6], 0.0058); b.paint(b.rect(0, 0.044, 0.070, 0.016), B, fr, 0.0084); b.sten(6, fr * v(0, 0.012, 0.0082), fr.basis.z, 0.066); b.paint([u(-0.026, -0.044), u(0.026, -0.044), u(0.014, -0.072), u(-0.014, -0.072)], B, fr, 0.0084)
				hatch(b, sd, [u(-0.050, 0.060), u(0.046, 0.060), u(0.056, 0.040), u(0.050, -0.056), u(0.030, -0.078), u(-0.030, -0.078), u(-0.054, -0.050), u(-0.058, 0.040)], 0.008, A2, [0, 1, 3, 4, 5, 6], 0.0055); port(b, sd * b.at(v(0, -0.014, 0.0060)), 0.060, 0.052, D2, 3); b.sten(16, sd * v(0, 0.036, 0.0082), sd.basis.z, 0.070); b.paint(b.rect(0, 0.052, 0.076, 0.007), B, sd, 0.0084)
			else:
				hatch(b, fr, b.rect(0, 0.0, 0.092, 0.150, 0.014), 0.007, A2, [0, 2, 4, 6], 0.0060); b.sten(24, fr * v(0, 0.048, 0.0072), fr.basis.z, 0.070); b.sten(13, fr * v(0, 0.030, 0.0072), fr.basis.z, 0.056); b.seam(fr * v(-0.040, 0.012, 0.0070), fr * v(0.040, 0.012, 0.0070), fr.basis.z, 0.0028)
				if left: b.paint(b.rect(0, -0.028, 0.060, 0.012), C, fr, 0.0074)
				else: b.hazard(b.rect(0, -0.030, 0.082, 0.060), B, fr, 0.030, 0.9)
				hatch(b, sd, [u(-0.046, 0.074), u(0.046, 0.074), u(0.052, 0.060), u(0.044, -0.086), u(-0.044, -0.086), u(-0.052, 0.060)], 0.007, A2, [0, 1, 3, 4], 0.0055); port(b, sd * b.at(v(0, -0.030, 0.0052)), 0.056, 0.072, D2, 4); b.sten(1, sd * v(0, 0.040, 0.0072), sd.basis.z, 0.072); b.sten(12, sd * v(0, 0.024, 0.0072), sd.basis.z, 0.046)
				b.loop_(v(0.0, 0.052, -0.030), Y, 0.034, 0.016, 0.0040, D2)
			b.vents(bk_, 0.074 * k, 0.090, 5); b.seam(inn * v(-0.040, -0.050, 0), inn * v(0.040, -0.050, 0), inn.basis.z, 0.0030); hatch(b, inn, b.rect(0, 0.020, 0.052, 0.066, 0.010), 0.004, A2, [0, 4])
			# below the shell: the piston that works the knee, clevis plates and hoses
			b.blk(v(0, -l + 0.062, -0.006), v(0.056 * k, 0.092, 0.060 * k), D, 0.005); for g: float in GG: b.ram(v(g * 0.024 * k, -0.300, -0.060 * k), v(g * 0.022 * k, -l + 0.006, -0.050 * k), 0.0105 * k, 0.45); b.pair([[0.012, -0.310, -0.036], [0.012, -0.310, 0.034], [0.013, -l + 0.030, -0.044], [0.013, -l + 0.030, 0.040], [0.012, -l - 0.026, -0.018], [0.012, -l - 0.026, 0.018]], D2, 0.004, b.at(v(g * 0.050 * k, 0, 0))); b.wire([v(g * 0.046 * k, -0.300, 0.030 * k), v(g * 0.070 * k, -0.360, 0.056 * k), v(g * 0.044 * k, -l + 0.004, 0.052 * k)], 0.0068, K)
			b.ram(v(0.0, -0.110, 0.080 * k), v(0, -l + 0.014, 0.050 * k), 0.0165 * k, 0.60); b.wire([v(-0.040, -0.05, 0.060), v(-0.066 * k, -0.18, 0.076 * k), v(-0.040, -0.39, 0.046)], 0.0080, K); pin(b, -l, 0.052 * k, 0.050 * k, D2, A2)
		"infantry":
			var su = soft([[-l - 0.020, 0.046, -0.052, 0.050, 2.2], [-0.330, 0.054, -0.062, 0.058, 2.2], [-0.200, 0.066, -0.077, 0.070, 2.3, 0.004], [-0.080, 0.075, -0.086, 0.080, 2.3, 0.006], [0.010, 0.074, -0.082, 0.082, 2.2, 0.004], [0.062, 0.050, -0.056, 0.058, 2.0, 0.002]]); b.body(su, [-l - 0.020, -0.400, -0.360, -0.310, -0.250, -0.180, -0.110, -0.040, 0.010, 0.040, 0.062], 24, U)
			for i in 5: b.hoop(v(0, -0.352 - i * 0.0150, 0), Y, 0.0590 - i * 0.0014, 0.012, 0.0100, K, 24, 0.003)
			var th = soft([[-0.350, 0.060, -0.068, 0.062, 2.9, 0.000], [-0.300, 0.065, -0.076, 0.066, 3.1, 0.002], [-0.190, 0.074, -0.090, 0.076, 3.2, 0.006], [-0.080, 0.082, -0.098, 0.084, 3.1, 0.009], [0.000, 0.080, -0.092, 0.084, 2.8, 0.008]])
			b.shell(th, [[-0.322, -0.150, 0.300, 0.012], [-0.300, -0.190, 0.340, 0.006], [-0.200, -0.210, 0.360], [-0.100, -0.200, 0.360], [-0.050, -0.150, 0.340, -0.006], [-0.020, -0.070, 0.310, -0.012]], 22, 0.008, A, 0.012, Transform3D.IDENTITY, 0.0038)
			b.shell(th, [[-0.262, -0.055, 0.075], [-0.244, -0.075, 0.090], [-0.130, -0.082, 0.096], [-0.108, -0.060, 0.076]], 10, 0.0135, A2, 0.007, Transform3D.IDENTITY, 0.0030); var fp: Transform3D = _on(b, th, 0.008, -0.186, 0.0140); b.sten(2, fp * v(0, 0.030, 0), fp.basis.z, 0.058); b.sten(13, fp * v(0, 0.014, 0), fp.basis.z, 0.044); b.caps([fp * v(-0.030, -0.046, -0.002), fp * v(0.030, -0.046, -0.002)], fp.basis.z, 0.0048); b.paint(b.rect(0, -0.020, 0.040, 0.010), C, fp, 0.0008)
			for y: float in [-0.092, -0.226]: b.shell(su, [[y - 0.013, -0.5, 0.5], [y - 0.009, -0.5, 0.5], [y + 0.009, -0.5, 0.5], [y + 0.013, -0.5, 0.5]], 26, 0.0175, W, 0.004, Transform3D.IDENTITY, 0.0015)
			if left: # drop-leg rig: a holster on one side, two pouches on the other
				b.blk(v(0.104, -0.160, -0.004), v(0.014, 0.150, 0.092), K, 0.005); b.pair([[0.0150, -0.082, -0.036], [0.0150, -0.082, 0.040], [0.0165, -0.150, -0.030], [0.0165, -0.150, 0.048], [0.0125, -0.250, -0.022], [0.0125, -0.250, 0.012]], K, 0.005, b.at(v(0.124, 0, 0))); b.blk(v(0.124, -0.066, 0.034), v(0.022, 0.060, 0.034), D, 0.005, v(0.28, 0, 0)); b.blk(v(0.124, -0.120, 0.0), v(0.036, 0.020, 0.090), W, 0.004)
			else:
				for q in 2: pouch(b, b.face(v(0.094, -0.140 - q * 0.004, -0.030 + q * 0.066), v(1, 0.02, -0.18 + q * 0.36)), 0.060, 0.112, 0.036)
			b.shell(th, [[-0.250, 0.42, 0.58], [-0.235, 0.40, 0.60], [-0.110, 0.40, 0.60], [-0.095, 0.42, 0.58]], 8, 0.007, A2, 0.008, Transform3D.IDENTITY, 0.0030); pin(b, -l, 0.048, 0.042, D2, A2)
		"synth":
			var red: Array = Smith.mt("7a2a26", 0.0, 0.45); b.cyl(v(-0.040, 0, 0), v(0.016, 0, 0), 0.044, D, 22, 0.004); b.ball_(Vector3.ZERO, 0.054, D2, 1.0, 22, 12); b.cyl(v(0, -0.02, 0), v(0, -l + 0.01, 0), 0.027, D, 16)
			var th = soft([[-l + 0.020, 0.034, -0.040, 0.040, 2.2], [-0.350, 0.043, -0.050, 0.049, 2.3], [-0.240, 0.056, -0.066, 0.062, 2.3, 0.004], [-0.120, 0.066, -0.078, 0.072, 2.3, 0.010], [-0.030, 0.067, -0.077, 0.073, 2.2, 0.012], [0.030, 0.052, -0.058, 0.058, 2.1, 0.012], [0.066, 0.022, -0.026, 0.026, 2.0, 0.010]])
			b.body(th, [-l + 0.020, -0.360, -0.300, -0.220, -0.140, -0.060, 0.000], 22, U, b.at(v(0.0, 0, 0)))
			b.shell(th, [[-0.352, -0.5, 0.5, 0.030], [-0.335, -0.5, 0.5, 0.022], [-0.290, -0.5, 0.5, 0.006], [-0.220, -0.5, 0.5], [-0.150, -0.5, 0.5], [-0.090, -0.42, 0.42, -0.004], [-0.040, -0.34, 0.40, -0.012], [0.004, -0.24, 0.37, -0.020], [0.036, -0.10, 0.33, -0.022]], 30, 0.0040, A, 0.008, Transform3D.IDENTITY, 0.0028)
			for uu: float in [0.165, 0.335]: var P := []; for q in 6: var y := lerpf(-0.070, -0.300, q / 5.0); P.append(_on(b, th, uu + 0.012 * sin(q * 0.7), y, 0.0040).origin); if q == 5: for i in 5: b.seam(P[i], P[i + 1], th.out(uu, y), 0.0020)
			b.shell(th, [[-0.250, 0.190, 0.310, -0.008], [-0.225, 0.182, 0.318], [-0.120, 0.180, 0.320], [-0.096, 0.194, 0.306, 0.008]], 8, 0.0075, A2, 0.005, Transform3D.IDENTITY, 0.0024); inlay(b, th, 0.25, -0.170, 0.0070, 0.0340, 0.0088, B); b.sten(16, _on(b, th, 0.06, -0.150, 0.0044).origin, th.out(0.06, -0.150), 0.040); b.ext(b.rect(0, 0, 0.005, 0.034, 0.001), 0.0, 0.0008, C, 0.0, _on(b, th, -0.02, -0.215, 0.0042)); inlay(b, th, 0.0, -0.284, 0.0045, 0.0045, 0.0052, D2, 0.001)
			for i in 6: var a := i * TAU / 6 + 0.3; b.wire([v(cos(a) * 0.028, -0.330, sin(a) * 0.032), v(cos(a) * 0.035, -0.382, sin(a) * 0.038), v(cos(a) * 0.026, -l + 0.004, sin(a) * 0.030)], [0.0072, 0.0046, 0.0066, 0.0046, 0.0072, 0.0052][i], [K, D2, K, red, K, D2][i], 7, 4)
			b.cyl(v(-0.028, -l, 0), v(0.028, -l, 0), 0.031, D, 22, 0.003); for g: float in GG: b.turn([[0.0, 0.033], [0.010, 0.033], [0.015, 0.026], [0.015, 0.0]], A, b.along(v(g * 0.026, -l, 0), v(g, -l, 0)), 24, 0.002); b.turn([[0.0, 0.0165], [0.0172, 0.0150], [0.0172, 0.0]], D2, b.along(v(g * 0.026, -l, 0), v(g, -l, 0)), 18, 0.001)
	return b

static func legl(body: String, left := false) -> RefCounted:
	if body == "xeno": return Xeno.legl(Models.RIG.xeno)
	var b = Smith.new(); var l: float = Models.RIG[body].shin
	match body:
		"scout":
			b.cyl(v(0, 0.01, 0), v(0, -l + 0.02, 0), 0.026, D, 16); b.blk(v(0, -0.028, -0.030), v(0.050, 0.060, 0.050), D, 0.005)
			b.pair([[0.024, 0.052, -0.046], [0.026, 0.046, -0.072], [0.032, 0.004, -0.088], [0.034, -0.006, -0.050], [0.026, -0.058, -0.076], [0.028, -0.062, -0.046]], A, 0.005); b.ext(b.rect(0, 0, 0.034, 0.030, 0.006), -0.002, 0.004, A2, 0.0018, b.face(v(0, 0.024, -0.0820), v(0, 0.38, -1))); b.sten(8, v(0, 0.026, -0.0868), v(0, 0.38, -1), 0.028); b.cap(v(0, -0.034, -0.0830), v(0, -0.24, -1), 0.0052)
			b.octs([[-0.064, 0.030, -0.046, 0.046, 0.012], [-0.080, 0.044, -0.060, 0.066, 0.017], [-0.150, 0.046, -0.062, 0.070, 0.018], [-0.235, 0.036, -0.052, 0.046, 0.014], [-0.345, 0.027, -0.039, 0.028, 0.010], [-0.362, 0.023, -0.033, 0.024, 0.008]], A, 0.005)
			hatch(b, b.face(v(0, -0.196, -0.0565), v(0, -0.115, -1)), [u(-0.022, 0.040), u(0.022, 0.040), u(0.016, -0.036), u(-0.016, -0.036)], 0.005, A2, [0, 1]); b.sten(19, v(0, -0.196, -0.0620), v(0, -0.115, -1), 0.030); b.paint(b.rect(0, 0, 0.032, 0.012), C, b.face(v(0, -0.120, -0.0612), F))
			for g: float in GG: knob(b, v(g * 0.0445, -0.112, 0.010), X * g, 0.022, 0.008, A2, S); b.seam(v(g * 0.0412, -0.190, -0.020), v(g * 0.0330, -0.290, -0.016), v(g, -0.09, 0), 0.0028); b.wire([v(g * 0.020, -0.235, 0.046), v(g * 0.030, -0.320, 0.056), v(g * 0.024, -l + 0.01, 0.036)], 0.0058, K)
			b.vents(b.face(v(0, -0.118, 0.0700), Z), 0.050, 0.050, 4); b.ram(v(0, -0.170, 0.066), v(0, -l - 0.004, 0.046), 0.0110, 0.5); b.blk(v(0, -0.378, 0), v(0.036, 0.048, 0.044), D, 0.005)
		"loader", "enforcer":
			var en := body == "enforcer"; var k := 1.06 if en else 1.0; b.cyl(v(0, 0.01, 0), v(0, -l + 0.02, 0), 0.032 * k, D, 16); b.blk(v(0, -0.036, -0.030), v(0.062, 0.070, 0.056), D, 0.005)
			# knee guard
			b.pair([[0.036 * k, 0.064, -0.050 * k], [0.032 * k, 0.056, -0.082 * k], [0.046 * k, 0.006, -0.102 * k], [0.054 * k, 0.000, -0.052 * k], [0.040 * k, -0.062, -0.092 * k], [0.046 * k, -0.068, -0.050 * k]], A, 0.006); var kf: Transform3D = fz(b, 0.056, -0.082 * k, 0.006, -0.102 * k, 0.030); hatch(b, kf, b.rect(0, 0, 0.050, 0.036, 0.008), 0.005, A2, [0, 2], 0.0045); var kl: Transform3D = fz(b, 0.006, -0.102 * k, -0.062, -0.092 * k, -0.030); port(b, kl, 0.050, 0.030, D2, 2)
			if en: b.paint(b.rect(0, 0.004, 0.036, 0.010), B, kf, 0.0056)
			else: b.sten(8, kf * v(0, 0.0, 0.0056), kf.basis.z, 0.040)
			# shin and calf
			b.octs([[-0.074, 0.044 * k, -0.062 * k, 0.062 * k, 0.014], [-0.092, 0.062 * k, -0.084 * k, 0.092 * k, 0.020], [-0.180, 0.064 * k, -0.088 * k, 0.096 * k, 0.022], [-0.285, 0.054 * k, -0.078 * k, 0.070 * k, 0.018], [-0.372, 0.043 * k, -0.062 * k, 0.050 * k, 0.014], [-0.392, 0.036 * k, -0.052 * k, 0.042 * k, 0.011]], A, 0.006)
			var sf: Transform3D = fz(b, -0.180, -0.088 * k, -0.285, -0.078 * k, -0.232); hatch(b, sf, [u(-0.032, 0.050), u(0.032, 0.050), u(0.036, 0.038), u(0.024, -0.052), u(-0.024, -0.052), u(-0.036, 0.038)], 0.007, A2, [0, 1, 3, 4], 0.0052); b.sten(19, sf * v(0, 0.020, 0.0072), sf.basis.z, 0.044); b.paint(b.rect(0, -0.006, 0.040, 0.012), C, sf, 0.0074)
			b.seam(v(-0.050 * k, -0.302, -0.0755 * k), v(0.050 * k, -0.302, -0.0755 * k), v(0, -0.18, -1), 0.0036); var tf: Transform3D = fz(b, -0.092, -0.084 * k, -0.180, -0.088 * k, -0.132)
			if en: b.paint(b.rect(0, 0, 0.064, 0.030), B, tf); b.paint(b.rect(0, -0.022, 0.064, 0.005), B, tf)
			else: b.hazard(b.rect(0, 0, 0.070, 0.024), B, tf, 0.026, 0.9); b.caps([tf * v(-0.030, -0.026, 0), tf * v(0.030, -0.026, 0)], tf.basis.z, 0.0048)
			for g: float in GG:
				var sd: Transform3D = fx(b, -0.092, g * 0.062 * k, -0.180, g * 0.064 * k, -0.146, 0.004); hatch(b, sd, [u(-0.050, 0.036), u(0.050, 0.036), u(0.060, 0.016), u(0.040, -0.050), u(-0.040, -0.050), u(-0.060, 0.016)], 0.007, A2, [0, 1, 3, 4], 0.0050); knob(b, sd * v(0, 0.0, 0.0060), sd.basis.z, 0.026, 0.008, D2, S)
				b.seam(v(g * 0.0548 * k, -0.285, -0.036), v(g * 0.0440 * k, -0.368, -0.030), v(g, -0.12, 0), 0.0030); b.wire([v(g * 0.024, -0.300, 0.064 * k), v(g * 0.040, -0.385, 0.072 * k), v(g * 0.030, -l + 0.004, 0.044)], 0.0072, K); b.ram(v(g * 0.034 * k, -0.330, -0.044 * k), v(g * 0.030 * k, -l + 0.006, -0.050 * k), 0.0092)
			b.vents(fz(b, -0.092, 0.092 * k, -0.180, 0.096 * k, -0.138), 0.070 * k, 0.062, 4); b.ram(v(0, -0.200, 0.092 * k), v(0, -l - 0.006, 0.058 * k), 0.0150 * k, 0.5); b.blk(v(0, -l + 0.050, 0), v(0.046 * k, 0.060, 0.054 * k), D, 0.005); b.hoop(v(0, -0.404, 0.0), Y, 0.044 * k, 0.012, 0.014, D2, 24, 0.003)
		"infantry":
			var su = soft([[-l - 0.004, 0.036, -0.040, 0.042, 2.2], [-0.360, 0.041, -0.046, 0.050, 2.2], [-0.200, 0.053, -0.056, 0.074, 2.2], [-0.090, 0.053, -0.056, 0.072, 2.3], [-0.010, 0.048, -0.054, 0.054, 2.2], [0.020, 0.040, -0.046, 0.046, 2.1]]); b.body(su, [-l - 0.004, -0.380, -0.310, -0.240, -0.170, -0.100, -0.050, -0.010, 0.020], 24, U)
			var sh = soft([[-0.352, 0.048, -0.058, 0.054, 2.9], [-0.280, 0.054, -0.066, 0.064, 3.1], [-0.180, 0.063, -0.074, 0.084, 3.2], [-0.090, 0.064, -0.074, 0.084, 3.1], [-0.050, 0.060, -0.070, 0.074, 2.9]])
			b.shell(sh, [[-0.340, -0.300, 0.300, 0.004], [-0.320, -0.330, 0.330], [-0.240, -0.340, 0.340], [-0.150, -0.350, 0.350], [-0.090, -0.340, 0.340], [-0.066, -0.300, 0.300, 0.004]], 24, 0.007, A, 0.012, Transform3D.IDENTITY, 0.0036)
			b.shell(sh, [[-0.300, -0.075, 0.075, 0.010], [-0.280, -0.095, 0.095, 0.004], [-0.130, -0.110, 0.110], [-0.104, -0.090, 0.090, -0.006]], 10, 0.0130, A2, 0.007, Transform3D.IDENTITY, 0.0030); var sp: Transform3D = _on(b, sh, 0.0, -0.190, 0.0134); b.sten(19, sp * v(0, 0.026, 0), sp.basis.z, 0.044); b.paint(b.rect(0, 0.004, 0.030, 0.010), C, sp, 0.0008); b.caps([sp * v(-0.026, 0.062, -0.002), sp * v(0.026, 0.062, -0.002), sp * v(0.0, -0.078, -0.002)], sp.basis.z, 0.0046)
			for y: float in [-0.130, -0.290]: b.shell(su, [[y - 0.010, 0.20, 0.80], [y - 0.007, 0.20, 0.80], [y + 0.007, 0.20, 0.80], [y + 0.010, 0.20, 0.80]], 18, 0.0100, W, 0.004, Transform3D.IDENTITY, 0.0014)
			b.shell(sh, [[-0.250, 0.40, 0.60], [-0.235, 0.385, 0.615], [-0.130, 0.38, 0.62], [-0.112, 0.40, 0.60]], 10, 0.0060, A2, 0.008, Transform3D.IDENTITY, 0.0030)
			# knee pad: a hard cup on a padded strap
			var kp = soft([[-0.085, 0.030, -0.082, 0.02, 2.5], [-0.060, 0.050, -0.094, 0.02, 2.7], [-0.010, 0.058, -0.106, 0.02, 2.8], [0.040, 0.053, -0.096, 0.02, 2.7], [0.066, 0.032, -0.078, 0.02, 2.5]]); b.shell(kp, [[-0.078, -0.12, 0.12, 0.006], [-0.060, -0.17, 0.17], [-0.010, -0.19, 0.19], [0.036, -0.17, 0.17], [0.056, -0.12, 0.12, -0.006]], 14, 0.004, A2, 0.022, Transform3D.IDENTITY, 0.0040); b.shell(kp, [[-0.040, -0.075, 0.075], [-0.028, -0.090, 0.090], [0.010, -0.090, 0.090], [0.022, -0.075, 0.075]], 8, 0.0095, K, 0.005, Transform3D.IDENTITY, 0.0030)
			for y: float in [0.016, -0.050]: b.shell(su, [[y - 0.009, 0.14, 0.86], [y - 0.006, 0.14, 0.86], [y + 0.006, 0.14, 0.86], [y + 0.009, 0.14, 0.86]], 20, 0.0060, W, 0.004, Transform3D.IDENTITY, 0.0014)
			for i in 3: b.hoop(v(0, -0.372 - i * 0.0150, 0.002), Y, 0.0490 - i * 0.0010, 0.012, 0.0100, K, 24, 0.003)
		"synth":
			var red: Array = Smith.mt("7a2a26", 0.0, 0.45); var ca = soft([[-l + 0.026, 0.027, -0.031, 0.031, 2.2], [-0.340, 0.032, -0.037, 0.038, 2.3], [-0.230, 0.042, -0.047, 0.056, 2.3], [-0.120, 0.050, -0.055, 0.069, 2.3], [-0.055, 0.047, -0.054, 0.062, 2.3], [0.000, 0.042, -0.056, 0.030, 2.2], [0.050, 0.030, -0.050, 0.010, 2.1]]); b.body(ca, [-l + 0.026, -0.340, -0.260, -0.180, -0.100, -0.060], 20, U); b.cyl(v(0, 0.01, 0), v(0, -l + 0.01, 0), 0.022, D, 14)
			b.shell(ca, [[-l + 0.046, -0.5, 0.5], [-0.345, -0.5, 0.5], [-0.270, -0.5, 0.5], [-0.190, -0.5, 0.5], [-0.120, -0.5, 0.5, -0.004], [-0.080, -0.44, 0.44, -0.010], [-0.040, -0.27, 0.27, -0.008], [0.004, -0.22, 0.22], [0.034, -0.17, 0.17], [0.050, -0.11, 0.11]], 28, 0.0036, A, 0.008, Transform3D.IDENTITY, 0.0028)
			b.shell(ca, [[-0.052, -0.12, 0.12, 0.004], [-0.036, -0.15, 0.15], [0.010, -0.15, 0.15], [0.026, -0.12, 0.12, -0.004]], 12, 0.0080, A2, 0.005, Transform3D.IDENTITY, 0.0026); inlay(b, ca, 0.0, -0.012, 0.0100, 0.0100, 0.0094, D2); inlay(b, ca, 0.25, -0.150, 0.0065, 0.0330, 0.0046, B); inlay(b, ca, 0.75, -0.150, 0.0065, 0.0330, 0.0046, B); b.sten(12, _on(b, ca, 0.05, -0.225, 0.0040).origin, ca.out(0.05, -0.225), 0.034); b.ext(b.rect(0, 0, 0.005, 0.030, 0.001), 0.0, 0.0008, C, 0.0, _on(b, ca, -0.03, -0.290, 0.0038))
			for uu: float in [0.15, 0.35, 0.65, 0.85]: b.seam(_on(b, ca, uu, -0.100, 0.0036).origin, _on(b, ca, uu, -0.230, 0.0036).origin, ca.out(uu, -0.16), 0.0018); b.seam(_on(b, ca, uu, -0.230, 0.0036).origin, _on(b, ca, uu, -0.350, 0.0036).origin, ca.out(uu, -0.29), 0.0018)
			for i in 5: var a := i * TAU / 5 + 0.5; b.wire([v(cos(a) * 0.022, -l + 0.060, sin(a) * 0.024), v(cos(a) * 0.026, -l + 0.026, sin(a) * 0.029), v(cos(a) * 0.018, -l - 0.010, sin(a) * 0.024)], [0.0056, 0.0040, 0.0060, 0.0040, 0.0056][i], [K, red, K, D2, K][i], 6, 4)
			b.ram(v(0, -0.300, 0.036), v(0, -l - 0.004, 0.042), 0.0080, 0.4)
	return b

## Ankle at the origin, the ground `hips - thigh - shin` below it.
static func neckp(_body: String, _left := false) -> RefCounted: return Xeno.neck(Models.RIG.xeno)
static func meta(_body: String, _left := false) -> RefCounted: return Xeno.meta(Models.RIG.xeno)
static func foot(body: String, left := false) -> RefCounted:
	if body == "xeno": return Xeno.foot(Models.RIG.xeno)
	var b = Smith.new(); var q: Dictionary = Models.RIG[body]; var a: float = q.hips - q.thigh - q.shin; var y0 := -a
	match body:
		"scout": # two long toes and a heel, like a goat
			b.cyl(v(-0.032, 0, 0), v(0.032, 0, 0), 0.022, D, 18, 0.003); b.ram(v(0.0, 0.052, -0.036), v(0, -0.022, -0.072), 0.0080); b.pair([[0.024, 0.010, -0.026], [0.026, 0.006, 0.030], [0.030, -0.038, -0.060], [0.028, -0.052, 0.050], [0.026, -0.056, -0.080]], D, 0.004)
			b.pair([[0.024, 0.000, -0.044], [0.028, -0.010, -0.034], [0.028, -0.036, -0.104], [0.032, -0.048, -0.096], [0.031, -0.036, -0.044]], A, 0.005); b.caps([v(-0.016, -0.0165, -0.0780), v(0.016, -0.0165, -0.0780)], v(0, 1, -0.62), 0.0045)
			for g: float in GG:
				knob(b, v(g * 0.030, 0, 0), X * g, 0.028, 0.010, D2, S); b.wire([v(g * 0.024, 0.036, 0.026), v(g * 0.044, 0.004, 0.050), v(g * 0.026, -0.036, 0.052)], 0.0050, K)
				var t: Transform3D = b.at(v(g * 0.024, 0, -0.080), v(0, g * -0.10, 0)); b.pair([[0.016, -0.034, 0.020], [0.018, -0.032, -0.030], [0.019, y0 + 0.030, -0.084], [0.013, y0 + 0.026, -0.116], [0.021, y0 + 0.012, 0.020], [0.021, y0 + 0.012, -0.092], [0.015, y0 + 0.012, -0.122]], A, 0.004, t); b.pair([[0.021, y0 + 0.014, 0.022], [0.021, y0 + 0.014, -0.092], [0.015, y0 + 0.014, -0.124], [0.020, y0, 0.018], [0.020, y0, -0.088], [0.014, y0, -0.112]], K, 0.003, t)
				b.cyl(t * v(-0.022, y0 + 0.030, 0.006), t * v(0.022, y0 + 0.030, 0.006), 0.0115, D2, 14, 0.002); b.cap(t * v(g * 0.022, y0 + 0.030, 0.006), X * g, 0.0055, S)
			b.pair([[0.022, -0.020, 0.040], [0.020, -0.034, 0.080], [0.024, y0 + 0.012, 0.036], [0.026, y0 + 0.012, 0.092], [0.018, y0 + 0.030, 0.104]], A2, 0.004); b.pair([[0.026, y0 + 0.014, 0.034], [0.028, y0 + 0.014, 0.094], [0.020, y0 + 0.014, 0.108], [0.025, y0, 0.038], [0.026, y0, 0.090], [0.018, y0, 0.102]], K, 0.003)
		"loader", "enforcer":
			var en := body == "enforcer"; var w := 0.074 if en else 0.070; b.cyl(v(-0.044, 0, 0), v(0.044, 0, 0), 0.028, D, 18, 0.003)
			var pr := func(P: Array, m: Array, bev: float) -> void: b.pair(P.map(func(p: Array) -> Array: return [p[0] * w, p[1], p[2]]), m, bev)
			for g: float in GG: knob(b, v(g * 0.042, 0, 0), X * g, 0.038, 0.014, D2, S); b.ram(v(g * 0.030, 0.056, -0.050), v(g * 0.028, -0.024, -0.092), 0.0090); b.wire([v(g * 0.042, 0.044, 0.036), v(g * 0.062, 0.010, 0.066), v(g * 0.046, -0.034, 0.080)], 0.0068, K)
			pr.call([[0.70, 0.018, -0.044], [0.78, 0.010, 0.050], [1.00, y0 + 0.030, -0.110], [1.02, y0 + 0.030, 0.076], [0.88, -0.018, -0.096]], D2, 0.005) # frame
			pr.call([[0.60, 0.030, -0.050], [0.66, 0.020, -0.028], [0.80, -0.010, -0.130], [0.88, -0.038, -0.136], [0.86, -0.034, -0.060]], A, 0.006); var ins: Transform3D = f3(b, v(0.60 * w, 0.030, -0.050), v(-0.60 * w, 0.030, -0.050), v(0, -0.010, -0.130), 0.0, -0.006); hatch(b, ins, b.rect(0, 0, 0.054, 0.050, 0.008), 0.005, A2, [0, 2, 4, 6], 0.0046); b.sten(10, ins * v(0, 0, 0.0054), ins.basis.z, 0.044)
			pr.call([[0.96, y0 + 0.066, -0.138], [1.00, y0 + 0.050, -0.122], [0.80, y0 + 0.058, -0.186], [1.12, y0 + 0.040, -0.146], [1.14, y0 + 0.014, -0.122], [1.14, y0 + 0.014, -0.176], [0.98, y0 + 0.038, -0.216], [0.94, y0 + 0.014, -0.234]], A, 0.006) # toe cap
			b.caps([v(-w * 0.60, y0 + 0.0600, -0.170), v(w * 0.60, y0 + 0.0600, -0.170)], v(0, 1, -0.25), 0.0060); if en: b.paint(b.rect(0, 0.0, 0.080, 0.012), B, b.face(v(0, y0 + 0.0475, -0.2010), v(0, 0.83, -0.56)))
			pr.call([[0.76, -0.006, 0.062], [0.66, -0.014, 0.100], [1.02, y0 + 0.048, 0.060], [1.00, y0 + 0.014, 0.058], [0.88, y0 + 0.044, 0.126], [0.86, y0 + 0.014, 0.134]], A, 0.006) # heel
			for g: float in GG: b.blk(v(g * w * 1.02, y0 + 0.034, -0.026), v(0.018, 0.036, 0.120), A2, 0.004); b.caps([v(g * (w * 1.02 + 0.009), y0 + 0.036, -0.064), v(g * (w * 1.02 + 0.009), y0 + 0.036, 0.012)], X * g, 0.0062, S)
			pr.call([[0.94, y0 + 0.018, -0.238], [1.20, y0 + 0.018, -0.176], [1.14, y0 + 0.018, 0.084], [0.86, y0 + 0.018, 0.138], [0.90, y0 + 0.006, -0.230], [1.16, y0 + 0.006, -0.174], [1.10, y0 + 0.006, 0.084], [0.84, y0 + 0.006, 0.134]], K, 0.003)
			for i in 7: for g: float in GG: b.blk(v(g * w * 0.58 * (0.80 if i in [0, 6] else 1.0), y0 + 0.007, -0.204 + i * 0.052), v(w * 1.0 * (0.80 if i in [0, 6] else 1.0), 0.014, 0.036), K, 0.003)
		"infantry": # a combat boot over a jointed foot
			var up = soft([[-0.034, 0.044, -0.052, 0.058, 2.3], [0.000, 0.043, -0.048, 0.056, 2.2], [0.040, 0.043, -0.046, 0.054, 2.2], [0.064, 0.044, -0.047, 0.054, 2.2]]); b.body(up, [-0.050, -0.034, 0.000, 0.040, 0.062], 22, K); b.hoop(v(0, 0.056, 0.004), Y, 0.0500, 0.012, 0.018, W, 24, 0.004)
			var sh = soft([[-0.092, 0.040, y0 + 0.018, -0.012, 2.8], [-0.060, 0.046, y0 + 0.016, 0.006, 2.7], [0.000, 0.046, y0 + 0.016, 0.000, 2.6], [0.060, 0.047, y0 + 0.016, -0.026, 2.6], [0.110, 0.052, y0 + 0.016, -0.042, 2.8], [0.160, 0.052, y0 + 0.017, -0.046, 2.8], [0.196, 0.041, y0 + 0.020, -0.056, 2.6], [0.212, 0.022, y0 + 0.026, -0.068, 2.3]])
			var P := []; for j in 9: var y: float = [-0.092, -0.060, -0.020, 0.030, 0.080, 0.125, 0.165, 0.196, 0.212][j]; var row := PackedVector3Array(); for i in 22: var c := i * TAU / 22; var s0: Vector3 = sh.at(i / 22.0, y); row.append(v(s0.x, s0.z, -y)); if i == 21: P.append(row)
			b.skin(P, K[0], K[1])
			b.pair([[0.034, 0.014, -0.040], [0.040, -0.004, -0.052], [0.044, -0.038, -0.100], [0.050, -0.040, -0.060], [0.050, -0.022, -0.030]], A, 0.005); b.caps([v(-0.026, -0.018, -0.0790), v(0.026, -0.018, -0.0790)], v(0, 0.85, -0.5), 0.0045) # plate over the instep
			b.pair([[0.046, y0 + 0.050, -0.136], [0.052, y0 + 0.022, -0.130], [0.040, y0 + 0.048, -0.178], [0.055, y0 + 0.018, -0.170], [0.030, y0 + 0.032, -0.214], [0.036, y0 + 0.016, -0.216]], A, 0.006); b.pair([[0.034, 0.004, 0.058], [0.032, -0.010, 0.082], [0.050, y0 + 0.044, 0.050], [0.052, y0 + 0.018, 0.048], [0.040, y0 + 0.040, 0.092], [0.044, y0 + 0.018, 0.098]], A2, 0.005)
			for i in 3: var y := 0.034 - i * 0.017; b.wire([v(-0.030, y, -0.036 - i * 0.004), v(0.0, y - 0.004, -0.050 - i * 0.004), v(0.030, y, -0.036 - i * 0.004)], 0.0030, W, 5, 3)
			for g: float in GG: knob(b, v(g * 0.044, 0.004, 0.004), X * g, 0.026, 0.010, D2, S)
			b.pair([[0.040, y0 + 0.020, -0.226], [0.060, y0 + 0.020, -0.166], [0.054, y0 + 0.020, 0.070], [0.042, y0 + 0.020, 0.104], [0.036, y0 + 0.006, -0.218], [0.057, y0 + 0.006, -0.164], [0.051, y0 + 0.006, 0.070], [0.040, y0 + 0.006, 0.100]], K, 0.003)
			for i in 9: var hw: float = [0.022, 0.034, 0.038, 0.036, 0.033, 0.032, 0.034, 0.034, 0.028][i]; for g: float in GG: b.blk(v(g * hw * 0.72, y0 + 0.007, -0.204 + i * 0.036), v(hw * 1.22, 0.014, 0.024), K, 0.002, v(0, g * 0.22, 0))
		"synth": # slim shoe in one piece, split at the ball of the foot
			b.cyl(v(-0.028, 0, 0), v(0.028, 0, 0), 0.023, D, 18, 0.003); for g: float in GG: b.turn([[0.0, 0.026], [0.008, 0.026], [0.012, 0.020], [0.012, 0.0]], A2, b.along(v(g * 0.026, 0, 0), v(g, 0, 0)), 22, 0.002)
			b.pair([[0.020, 0.004, -0.024], [0.020, 0.004, 0.026], [0.024, -0.036, -0.050], [0.024, -0.036, 0.040]], D, 0.004); b.ram(v(0, 0.036, -0.036), v(0, -0.026, -0.070), 0.0070)
			for part in 2: # heel to ball, then the toes
				var S = soft([[-0.078, 0.022, y0 + 0.012, y0 + 0.040, 2.3], [-0.056, 0.032, y0 + 0.010, -0.020, 2.4], [-0.010, 0.034, y0 + 0.010, -0.010, 2.4], [0.040, 0.036, y0 + 0.010, -0.016, 2.4], [0.090, 0.040, y0 + 0.010, -0.034, 2.4], [0.130, 0.041, y0 + 0.010, -0.044, 2.4], [0.170, 0.034, y0 + 0.012, y0 + 0.030, 2.4], [0.192, 0.018, y0 + 0.014, y0 + 0.022, 2.2]]); var P := []; var Q: Array = [[-0.078, -0.056, -0.020, 0.020, 0.060, 0.098, 0.106], [0.112, 0.120, 0.145, 0.170, 0.192]][part]
				for j in Q.size(): var row := PackedVector3Array(); var sc := 0.90 if (part == 0 and j == Q.size() - 1) or (part == 1 and j == 0) else 1.0; for i in 24: var s0: Vector3 = S.at(i / 24.0, Q[j]); var my := y0 + 0.024; row.append(v(s0.x * sc, my + (s0.z - my) * sc, -float(Q[j]))); if i == 23: P.append(row)
				b.skin(P, A[0], A[1])
			b.pair([[0.026, -0.030, -0.102], [0.026, y0 + 0.014, -0.102], [0.026, -0.036, -0.118], [0.026, y0 + 0.014, -0.118]], K, 0.002); b.pair([[0.018, y0 + 0.012, -0.196], [0.043, y0 + 0.012, -0.130], [0.037, y0 + 0.012, -0.030], [0.034, y0 + 0.012, 0.058], [0.022, y0 + 0.012, 0.080], [0.016, y0, -0.186], [0.040, y0, -0.130], [0.034, y0, -0.030], [0.031, y0, 0.056], [0.020, y0, 0.074]], K, 0.003)
			for g: float in GG: b.ext(b.rect(0, 0, 0.050, 0.007, 0.003), 0.0, 0.0024, B, 0.001, b.face(v(g * 0.0350, y0 + 0.026, -0.010), X * g)); b.wire([v(g * 0.018, 0.034, 0.024), v(g * 0.030, 0.006, 0.042), v(g * 0.018, -0.030, 0.050)], 0.0044, K)
			b.ext(b.rect(0, 0, 0.024, 0.005, 0.001), 0.0, 0.0010, C, 0.0, b.face(v(0, -0.0205, -0.0560), v(0, 1, -0.22), F))
	return b

# ---------------------------------------------------------------- heads: neck joint at the origin, crown at Models.CROWN, aerials above that

static func neck(b, r := 1.0) -> void:
	b.cyl(v(0, -0.055, 0.012), v(0, 0.075, 0.004), 0.030 * r, D, 18)
	for i in 4: b.hoop(v(0, -0.030 + i * 0.024, 0.010), Y, 0.040 * r, 0.012, 0.012, K, 20, 0.002)
	for g: float in GG: b.ram(v(g * 0.050 * r, -0.050, -0.030), v(g * 0.036 * r, 0.070, -0.022), 0.0078, 0.5); b.ram(v(g * 0.048 * r, -0.050, 0.048), v(g * 0.034 * r, 0.075, 0.036), 0.0078, 0.5); b.wire([v(g * 0.032, -0.055, 0.050), v(g * 0.052, 0.01, 0.060), v(g * 0.030, 0.085, 0.046)], 0.0056, K)

static func head(kind: String) -> Array: # [solid, glass or null]
	var b = Smith.new(); var gl = null; if kind != "xeno": neck(b)
	match kind:
		"xeno": Xeno.skull(b)
		"recon": # the scout's: a flat visor box with a chin guard and two aerials
			b.form([b.rg(0.112, [[0.066, -0.104], [0.088, -0.070], [0.082, 0.060], [0.050, 0.090]]), b.rg(0.128, [[0.078, -0.128], [0.100, -0.080], [0.096, 0.072], [0.058, 0.108]]), b.rg(0.196, [[0.082, -0.134], [0.104, -0.084], [0.100, 0.080], [0.060, 0.116]]), b.rg(0.240, [[0.066, -0.106], [0.084, -0.066], [0.080, 0.072], [0.052, 0.102]]), b.rg(0.275, [[0.040, -0.044], [0.050, -0.026], [0.048, 0.042], [0.034, 0.062]])], A, 0.006)
			var fr := func(yb: float, yt: float, d: float) -> Array: return [[-0.1015, -0.030, yb, yt, -1.0, 0.0], [-0.1015, -0.084, yb, yt, -0.85, -0.5], [-0.0800, -0.133, yb, yt, -0.4, -1.0], [0.0800, -0.133, yb, yt, 0.4, -1.0], [0.1015, -0.084, yb, yt, 0.85, -0.5], [0.1015, -0.030, yb, yt, 1.0, 0.0]].map(func(q: Array) -> Array: return [q[0] * (1.0 + d), q[1] * (1.0 + d), q[2], q[3], q[4], q[5]])
			band(b, fr.call(0.132, 0.190, 0.004), 0.004, L, 0.001); band(b, fr.call(0.189, 0.203, 0.010), 0.013, A, 0.004); band(b, fr.call(0.119, 0.133, 0.004), 0.010, A2, 0.003)
			for g: float in GG:
				b.ext(b.rect(0, 0, 0.0200, 0.0230, 0.004), 0.0, 0.0016, E, 0.0008, b.face(v(g * 0.0400, 0.1610, -0.1375), F)); b.ext(b.rect(0, 0, 0.030, 0.034, 0.006), -0.002, 0.0006, D, 0.0006, b.face(v(g * 0.0400, 0.1610, -0.1375), F)); b.cap(v(g * 0.0700, 0.1960, -0.1500), F, 0.0036)
				b.disc(v(g * 0.098, 0.158, 0.022), X * g, 0.047, 0.020, A2, D2); b.hoop(v(g * 0.113, 0.158, 0.022), X, 0.036, 0.005, 0.006, D, 26); b.blk(v(g * 0.100, 0.190, 0.070), v(0.020, 0.070, 0.030), A2, 0.004, v(0.10, 0, 0)); aerial(b, v(g * 0.100, 0.222, 0.072), 0.150 if g > 0 else 0.120, v(0, 0, 0.014))
				b.pair([[0.010, 0.120, -0.070], [0.010, 0.120, 0.010], [0.012, 0.070, -0.082], [0.012, 0.060, -0.030], [0.012, 0.096, 0.020]], A, 0.004, b.at(v(g * 0.066, 0, 0), v(0, 0, g * 0.16))); b.seam(v(g * 0.030, 0.2510, -0.0920), v(g * 0.036, 0.2740, -0.030), v(0, 1, -0.6), 0.0024)
			# the lower face: a narrow muzzle with a grille and a chin
			b.pair([[0.050, 0.118, -0.108], [0.058, 0.118, -0.050], [0.040, 0.062, -0.112], [0.052, 0.058, -0.046], [0.030, 0.018, -0.092], [0.036, 0.020, -0.050]], A, 0.005); port(b, b.face(v(0, 0.090, -0.1095), v(0, -0.05, -1)), 0.052, 0.034, D2, 3); b.ext(b.rect(0, 0, 0.034, 0.018, 0.005), 0.0, 0.006, A2, 0.002, b.face(v(0, 0.044, -0.1045), v(0, -0.42, -1))); b.caps([v(-0.026, 0.066, -0.1115), v(0.026, 0.066, -0.1115)], v(0, -0.1, -1), 0.0036)
			port(b, b.face(v(0, 0.2330, -0.1060), v(0, 0.62, -1)), 0.060, 0.022, D2, 3, 0.004); hatch(b, b.face(v(0, 0.2745, 0.010), Y, F), b.rect(0, 0, 0.056, 0.060, 0.010), 0.004, A2, [0, 2, 4, 6], 0.0036); b.sten(16, v(0, 0.2787, 0.010), Y, 0.040, F); b.vents(b.face(v(0, 0.170, 0.1130), Z), 0.076, 0.056, 4); b.paint(b.rect(0, 0, 0.030, 0.008), C, b.face(v(0, 0.2180, -0.1220), v(0, 0.5, -1)))
		"cyclops": # the loader's: a rounded hood with one big lamp of an eye, over a drum for a jaw
			var S = soft([[0.098, 0.068, -0.090, 0.082, 2.9], [0.122, 0.095, -0.118, 0.102, 3.1], [0.185, 0.101, -0.124, 0.112, 3.0], [0.228, 0.090, -0.104, 0.103, 2.8], [0.256, 0.066, -0.070, 0.080, 2.6], [0.270, 0.036, -0.032, 0.046, 2.3], [0.275, 0.010, -0.008, 0.014, 2.0]]); b.body(S, [0.098, 0.110, 0.122, 0.150, 0.185, 0.208, 0.228, 0.244, 0.258, 0.269, 0.275], 26, A)
			b.shell(S, [[0.124, -0.125, 0.125, 0.006], [0.134, -0.150, 0.150, 0.002], [0.190, -0.160, 0.160], [0.206, -0.140, 0.140, -0.002]], 12, 0.0030, L, 0.003, Transform3D.IDENTITY, 0.0010) # the glass
			b.shell(S, [[0.204, -0.175, 0.175], [0.210, -0.190, 0.190], [0.224, -0.180, 0.180], [0.232, -0.150, 0.150]], 14, 0.0125, A, 0.006, Transform3D.IDENTITY, 0.0034); b.shell(S, [[0.106, -0.150, 0.150], [0.110, -0.165, 0.165], [0.122, -0.165, 0.165], [0.127, -0.150, 0.150]], 12, 0.0110, A2, 0.006, Transform3D.IDENTITY, 0.0030)
			for g: float in GG:
				var uu := 0.170 if g > 0 else 0.830; b.shell(S, [[0.112, uu - 0.014, uu + 0.014], [0.120, uu - 0.018, uu + 0.018], [0.204, uu - 0.018, uu + 0.018], [0.214, uu - 0.014, uu + 0.014]], 5, 0.0118, A2, 0.006, Transform3D.IDENTITY, 0.0030)
				for q in 4: var a := (0.205 + q * 0.030) * (1.0 if g > 0 else -1.0); var p0: Vector3 = S.at(a, 0.252) + S.out(a, 0.252) * 0.0004; var p1: Vector3 = S.at(a - 0.012 * g, 0.216) + S.out(a, 0.216) * 0.0004; b.seam(p0, p1, S.out(a, 0.234), 0.0085)
				b.disc(v(g * 0.100, 0.150, 0.030), X * g, 0.050, 0.024, A, D2); b.hoop(v(g * 0.116, 0.150, 0.030), X, 0.040, 0.006, 0.010, D, 28); b.cap(v(g * 0.125, 0.150, 0.030), X * g, 0.0080, Smith.S)
				b.optic(v(g * 0.0560, 0.152, -0.1230), v(g * 0.34, -0.05, -1), 0.0120, D2, 0.6, E)
				b.cyl(v(g * 0.030, 0.062, -0.070), v(g * 0.066, 0.062, -0.070), 0.0270, D2, 20, 0.003); b.disc(v(g * 0.064, 0.062, -0.070), X * g, 0.0245, 0.010, D, D2); b.blk(v(g * 0.048, 0.088, -0.024), v(0.014, 0.040, 0.080), D, 0.003); b.ram(v(g * 0.060, 0.010, 0.030), v(g * 0.058, 0.090, -0.028), 0.0080, 0.5)
			b.optic(v(0.004, 0.168, -0.1330), v(0, 0.02, -1), 0.0280, D2, 0.55, E); b.hoop(v(0.004, 0.168, -0.1310), Z, 0.0335, 0.005, 0.014, D, 26)
			b.pair([[0.032, 0.092, -0.112], [0.032, 0.040, -0.108], [0.032, 0.092, -0.050], [0.032, 0.036, -0.050], [0.024, 0.024, -0.092]], D, 0.005); port(b, b.face(v(0, 0.066, -0.1105), v(0, -0.07, -1)), 0.046, 0.036, D2, 3); b.vents(b.face(v(0, 0.165, 0.1120), Z), 0.080, 0.060, 4)
			b.shell(S, [[0.236, -0.080, 0.080], [0.242, -0.090, 0.090], [0.258, -0.130, 0.130], [0.264, -0.150, 0.150]], 8, 0.0030, D, 0.004, Transform3D.IDENTITY, 0.0014); hatch(b, b.face(v(0, 0.2735, 0.012), Y, F), b.rect(0, 0, 0.044, 0.050, 0.008), 0.005, D, [0, 2, 4, 6], 0.0036)
			b.blk(v(0.094, 0.196, 0.066), v(0.026, 0.050, 0.030), A2, 0.004); aerial(b, v(0.096, 0.218, 0.066), 0.190, v(0, 0, 0.010)); aerial(b, v(0.096, 0.216, 0.080), 0.085); b.paint(b.rect(0, 0, 0.026, 0.008), C, _on(b, S, 0.0, 0.2170, 0.0150)); b.sten(14, _on(b, S, 0.0, 0.1155, 0.0114).origin, S.out(0.0, 0.1155), 0.040)
		"helmet": # the infantry's: ballistic helmet over a full face mask with a slanted visor
			var S = soft([[0.118, 0.094, -0.094, 0.104, 2.4], [0.160, 0.100, -0.112, 0.116, 2.4], [0.205, 0.095, -0.108, 0.110, 2.4], [0.240, 0.076, -0.084, 0.088, 2.3], [0.264, 0.044, -0.046, 0.054, 2.2], [0.275, 0.010, -0.010, 0.014, 2.0]]); var inn = soft([[0.020, 0.046, -0.070, 0.050, 2.3], [0.060, 0.066, -0.096, 0.076, 2.4], [0.120, 0.084, -0.104, 0.094, 2.4], [0.190, 0.086, -0.098, 0.096, 2.3]]); b.body(inn, [0.020, 0.040, 0.070, 0.100, 0.130, 0.160, 0.190], 26, K)
			b.shell(S, [[0.126, 0.225, 0.775], [0.136, 0.205, 0.795], [0.160, 0.190, 0.810], [0.178, 0.150, 0.850], [0.188, 0.090, 0.910], [0.196, 0.0, 1.0], [0.210, 0.0, 1.0], [0.226, 0.0, 1.0], [0.242, 0.0, 1.0], [0.256, 0.0, 1.0], [0.267, 0.0, 1.0], [0.2745, 0.0, 1.0]], 40, 0.006, A, 0.010, Transform3D.IDENTITY, 0.0034)
			b.shell(S, [[0.190, -0.105, 0.105, -0.002], [0.198, -0.125, 0.125, -0.002], [0.214, -0.115, 0.115], [0.220, -0.095, 0.095]], 14, 0.0110, A2, 0.006, Transform3D.IDENTITY, 0.0030) # brow
			for q in 3: b.shell(S, [[0.222, -0.030, 0.030], [0.232, -0.036, 0.036], [0.256, -0.060, 0.060], [0.262, -0.075, 0.075]], 6, 0.0095, A2, 0.005, Transform3D.IDENTITY, 0.0026) if q == 0 else b.shell(S, [[0.216, 0.080 + q * 0.0, 0.180], [0.224, 0.074, 0.190], [0.246, 0.074, 0.200], [0.256, 0.090, 0.190]] if q == 1 else [[0.216, 0.820, 0.920], [0.224, 0.810, 0.926], [0.246, 0.800, 0.926], [0.256, 0.810, 0.910]], 8, 0.0090, A2, 0.005, Transform3D.IDENTITY, 0.0026)
			var nv: Transform3D = _on(b, S, 0.0, 0.228, 0.0080); b.ext([u(-0.018, 0.022), u(0.018, 0.022), u(0.022, 0.010), u(0.018, -0.022), u(-0.018, -0.022), u(-0.022, 0.010)], -0.004, 0.008, A2, 0.003, nv); port(b, nv * b.at(v(0, 0, 0.0070)), 0.026, 0.028, D2, 0, 0.005); b.paint(b.rect(0, 0.0, 0.012, 0.012), C, nv, 0.0082)
			b.shell(inn, [[0.138, -0.215, 0.215, 0.016], [0.148, -0.225, 0.225, 0.012], [0.180, -0.225, 0.225, 0.004], [0.188, -0.220, 0.220]], 24, 0.0080, L, 0.004, Transform3D.IDENTITY, 0.0016) # visor
			for g: float in GG:
				b.ext([u(-0.026, 0.0065), u(0.022, -0.0010), u(0.026, -0.0070), u(0.010, -0.0085), u(-0.022, 0.0005)].map(func(p: Vector2) -> Vector2: return u(p.x * g, p.y)), 0.0, 0.0020, E, 0.0007, b.face(v(g * -0.0460, 0.1650, -0.1020), v(g * -0.38, 0.02, -1))) # slanted eyes
				b.disc(v(g * 0.098, 0.140, 0.022), X * g, 0.040, 0.022, A2, D2); b.hoop(v(g * 0.110, 0.140, 0.022), X, 0.034, 0.006, 0.010, K, 24); b.blk(v(g * 0.1040, 0.196, 0.016), v(0.010, 0.016, 0.096), D, 0.003); b.caps([v(g * 0.1085, 0.196, -0.018), v(g * 0.1085, 0.196, 0.050)], X * g, 0.0040)
				b.pair([[0.008, 0.134, -0.062], [0.008, 0.128, -0.012], [0.010, 0.086, -0.076], [0.010, 0.070, -0.024], [0.009, 0.044, -0.062]], A, 0.004, b.at(v(g * 0.0830, 0, 0.0), v(0, g * 0.30, g * 0.10))) # cheeks
				b.wire([v(g * 0.098, 0.106, 0.022), v(g * 0.082, 0.050, -0.010), v(g * 0.044, 0.014, -0.062)], 0.0050, W, 6, 5); b.seam(v(g * 0.030, 0.110, -0.1210), v(g * 0.036, 0.066, -0.1140), v(g * 0.3, -0.1, -1), 0.0024)
			b.pair([[0.012, 0.150, -0.122], [0.044, 0.126, -0.108], [0.030, 0.118, -0.130], [0.046, 0.076, -0.104], [0.030, 0.070, -0.128], [0.034, 0.024, -0.086], [0.022, 0.030, -0.110]], D, 0.005); b.pair([[0.010, 0.156, -0.1230], [0.018, 0.126, -0.1320], [0.012, 0.104, -0.1360], [0.016, 0.110, -0.1240]], A2, 0.003) # mask and nose
			var mo: Transform3D = b.face(v(0, 0.082, -0.1300), v(0, -0.12, -1)); b.ext([u(-0.026, 0.010), u(-0.014, 0.016), u(0.014, 0.016), u(0.026, 0.010), u(0.020, -0.018), u(-0.020, -0.018)], -0.002, 0.005, A2, 0.002, mo); for q in 3: b.ext(b.rect(0, 0.007 - q * 0.0090, 0.030 - q * 0.004, 0.0044), 0.0048, 0.0056, K, 0.0, mo)
			b.blk(v(-0.086, 0.186, 0.086), v(0.022, 0.050, 0.026), D, 0.004); aerial(b, v(-0.088, 0.206, 0.086), 0.110); b.vents(b.face(v(0, 0.092, 0.0880), v(0, -0.15, 1)), 0.050, 0.034, 3); b.sten(16, _on(b, S, 0.5, 0.180, 0.0064).origin, S.out(0.5, 0.180), 0.050); b.paint(b.rect(0, 0, 0.040, 0.010), C, _on(b, S, 0.5, 0.160, 0.0066))
		"mask": # the synth's: a white egg with a dark glass face
			var glass: Array = Smith.mt("30363d", 0.55, 0.10); var S = soft([[0.010, 0.026, -0.082, -0.020, 2.2], [0.036, 0.046, -0.104, 0.030, 2.2], [0.080, 0.067, -0.115, 0.074, 2.2], [0.140, 0.082, -0.116, 0.100, 2.2], [0.195, 0.081, -0.106, 0.103, 2.2], [0.238, 0.062, -0.078, 0.082, 2.1], [0.264, 0.034, -0.040, 0.046, 2.0], [0.275, 0.006, -0.006, 0.010, 2.0]])
			b.body(S, [0.010, 0.022, 0.036, 0.056, 0.080, 0.110, 0.140, 0.168, 0.195, 0.218, 0.238, 0.253, 0.265, 0.272, 0.275], 34, A)
			b.shell(S, [[0.020, -0.080, 0.080, 0.002], [0.036, -0.105, 0.105, 0.001], [0.066, -0.128, 0.128], [0.086, -0.122, 0.122], [0.112, -0.140, 0.140], [0.160, -0.165, 0.165], [0.196, -0.158, 0.158], [0.214, -0.110, 0.110, 0.006], [0.226, -0.070, 0.070, 0.004]], 26, 0.0026, glass, 0.004, Transform3D.IDENTITY, 0.0014)
			for g: float in GG:
				var uu := 0.062 * g; var ey: Transform3D = _on(b, S, uu, 0.142, 0.0028); b.ext(range(18).map(func(i: int) -> Vector2: return u(cos(i * TAU / 18) * 0.0098, sin(i * TAU / 18) * 0.0098)), -0.003, 0.0010, K, 0.0005, ey); b.hoop(ey * v(0, 0, 0.0010), ey.basis.z, 0.0080, 0.0028, 0.0014, E, 20, 0.0004); b.ext(range(12).map(func(i: int) -> Vector2: return u(cos(i * TAU / 12) * 0.0030, sin(i * TAU / 12) * 0.0030)), 0.0, 0.0018, E, 0.0004, ey)
				b.turn([[0.0, 0.040], [0.012, 0.040], [0.017, 0.034], [0.017, 0.030], [0.010, 0.029], [0.010, 0.022], [0.018, 0.021], [0.018, 0.013], [0.012, 0.012], [0.012, 0.0]], A2, b.along(v(g * 0.0770, 0.130, 0.018), v(g, 0.130, 0.018)), 30, 0.0016); b.hoop(v(g * 0.0885, 0.130, 0.018), X, 0.0300, 0.0070, 0.0030, D, 28, 0.0008); b.cyl(v(g * 0.084, 0.130, 0.018), v(g * 0.0915, 0.130, 0.018), 0.0115, D2, 18, 0.001); b.paint(b.rect(0, 0, 0.007, 0.007), C, b.face(v(g * 0.0917, 0.130, 0.018), X * g), 0.0004)
				var P := []; for q in 8: var y := lerpf(0.212, 0.060, q / 7.0); var a := (0.205 + 0.03 * sin(q * 0.8)) * g; P.append(S.at(a, y) + S.out(a, y) * 0.0005); if q == 7: for i in 7: b.seam(P[i], P[i + 1], S.out(a, y), 0.0015)
				b.seam(S.at(0.110 * g, 0.216) + S.out(0.110 * g, 0.216) * 0.0005, S.at(0.260 * g, 0.236) + S.out(0.260 * g, 0.236) * 0.0005, S.out(0.18 * g, 0.226), 0.0015); inlay(b, S, 0.135 * g, 0.048, 0.0032, 0.0032, 0.0008, D2, 0.0006)
			b.shell(S, [[0.060, 0.42, 0.58], [0.070, 0.40, 0.60], [0.120, 0.40, 0.60], [0.132, 0.42, 0.58]], 8, 0.0028, D, 0.004, Transform3D.IDENTITY, 0.0014); for q in 4: b.shell(S, [[0.072 + q * 0.013, 0.42, 0.58], [0.078 + q * 0.013, 0.42, 0.58]], 6, 0.0044, A2, 0.002, Transform3D.IDENTITY, 0.0008)
			b.sten(12, _on(b, S, 0.72, 0.200, 0.0006).origin, S.out(0.72, 0.200), 0.034)
		"riot": # the enforcer's: a heavy hood, a black face with a lamp in every corner, a bar across the chin
			b.form([b.rg(0.108, [[0.064, -0.090], [0.094, -0.050], [0.092, 0.072], [0.056, 0.104]]), b.rg(0.140, [[0.076, -0.104], [0.106, -0.054], [0.104, 0.084], [0.064, 0.120]]), b.rg(0.206, [[0.078, -0.112], [0.108, -0.058], [0.106, 0.086], [0.066, 0.124]]), b.rg(0.250, [[0.064, -0.104], [0.086, -0.046], [0.086, 0.076], [0.056, 0.108]]), b.rg(0.275, [[0.044, -0.060], [0.056, -0.030], [0.056, 0.050], [0.040, 0.074]])], A, 0.007)
			b.pair([[0.084, 0.232, -0.088], [0.090, 0.212, -0.060], [0.074, 0.224, -0.128], [0.078, 0.202, -0.136], [0.092, 0.198, -0.070], [0.062, 0.248, -0.090]], A, 0.005) # peak
			b.pair([[0.068, 0.202, -0.128], [0.080, 0.200, -0.080], [0.070, 0.130, -0.132], [0.082, 0.124, -0.080], [0.052, 0.072, -0.120], [0.062, 0.070, -0.070]], L, 0.005); b.seam(v(-0.062, 0.128, -0.1322), v(0.062, 0.128, -0.1322), F, 0.0030); b.seam(v(-0.024, 0.200, -0.1295), v(-0.020, 0.130, -0.1330), F, 0.0020); b.seam(v(0.024, 0.200, -0.1295), v(0.020, 0.130, -0.1330), F, 0.0020)
			for g: float in GG:
				b.ext(b.rect(0, 0, 0.0170, 0.0130, 0.003), 0.0, 0.0026, E, 0.0008, b.face(v(g * 0.0500, 0.1780, -0.1295), F)); b.ext(b.rect(0, 0, 0.0250, 0.0210, 0.004), -0.002, 0.0014, D, 0.0008, b.face(v(g * 0.0500, 0.1780, -0.1295), F)); b.optic(v(g * 0.0400, 0.0990, -0.1240), v(0, -0.12, -1), 0.0075, D2, 0.6, E)
				b.disc(v(g * 0.104, 0.150, 0.030), X * g, 0.054, 0.024, A2, D2); b.hoop(v(g * 0.120, 0.150, 0.030), X, 0.044, 0.007, 0.010, D, 28); b.cap(v(g * 0.1295, 0.150, 0.030), X * g, 0.0085, S)
				b.pair([[0.011, 0.132, -0.070], [0.011, 0.128, -0.020], [0.012, 0.070, -0.094], [0.012, 0.050, -0.040], [0.011, 0.096, -0.006]], A, 0.004, b.at(v(g * 0.0900, 0, 0.0), v(0, g * 0.20, g * 0.12))); var ck: Transform3D = b.face(v(g * 0.0890, 0.094, -0.064), v(g, -0.14, -0.22)); b.ext(b.rect(0, 0, 0.034, 0.026, 0.005), 0.0, 0.008, B, 0.002, ck); b.cap(ck * v(0, 0, 0.008), ck.basis.z, 0.0042)
				b.vents(b.face(v(g * 0.1050, 0.188, -0.010), v(g, 0.04, -0.05)), 0.050, 0.022, 3); b.caps([v(g * 0.046, 0.2300, -0.1190), v(g * 0.074, 0.2160, -0.1100)], v(g * 0.2, 0.6, -1), 0.0040)
			b.pair([[0.052, 0.072, -0.126], [0.066, 0.064, -0.090], [0.040, 0.034, -0.122], [0.052, 0.030, -0.080], [0.040, 0.054, -0.136]], A, 0.005); b.paint(b.rect(0, 0, 0.050, 0.010), B, f3(b, v(-0.040, 0.054, -0.136), v(0.040, 0.054, -0.136), v(0, 0.034, -0.122)))
			var tp: Transform3D = f3(b, v(-0.044, 0.275, -0.060), v(0.044, 0.275, -0.060), v(0, 0.250, -0.104)); b.paint([u(-0.034, -0.016), u(0.034, -0.016), u(0.024, 0.016), u(-0.024, 0.016)], B, tp); hatch(b, b.face(v(0, 0.2750, 0.008), Y, F), [u(-0.030, 0.040), u(0.030, 0.040), u(0.034, -0.030), u(-0.034, -0.030)], 0.006, A2, [0, 1, 2, 3], 0.0040); b.paint(b.rect(0, -0.018, 0.044, 0.010), B, b.face(v(0, 0.2750, 0.008), Y, F), 0.0064); b.paint(b.rect(0, 0.018, 0.026, 0.012), C, b.face(v(0, 0.2750, 0.008), Y, F), 0.0064)
			b.vents(b.face(v(0, 0.170, 0.1225), Z), 0.090, 0.064, 5); b.blk(v(-0.092, 0.214, 0.076), v(0.024, 0.044, 0.028), D, 0.004); aerial(b, v(-0.094, 0.232, 0.076), 0.095)
	return [b, gl]
