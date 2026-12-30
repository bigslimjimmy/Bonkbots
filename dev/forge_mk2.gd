extends RefCounted
## Dev only: the Xenobots' heavy set, after the MK-II sheet: the same bones as the others, but cut from plate and bolted on. A ring of sawn-off
## spines over the shoulders, bare ribs, round discs at every joint, dark glass where the face was. Metres, facing -z, limbs modelled right.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const Smith := preload("res://dev/smith.gd")
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A = Smith.A; static var A2 = Smith.A2; static var C = Smith.C; static var K = Smith.K; static var D2 = Smith.D2; static var S = Smith.S
static var PIT: Array = Smith.mt("17181a", 0.30, 0.55)     # what lies under it
static var IRON: Array = Smith.mt("2e3033", 0.60, 0.40)    # joints and pistons
static var DISC: Array = Smith.mt("54565a", 0.70, 0.36)
static var CLAW: Array = Smith.mt("4e4b45", 0.45, 0.34)
static var TAG: Array = Smith.mt("9c3a28", 0.0, 0.55)      # small red labels
static var JET: Array = Smith.mt("0a0d14", 0.60, 0.040)
static var BAG: Array = Smith.mt("5a5340", 0.0, 0.94)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)
static func kit() -> GDScript: return load("res://dev/forge_bots.gd")
static func man() -> GDScript: return load("res://dev/forge_anthro.gd")
static func xeno() -> GDScript: return load("res://dev/forge_xeno.gd")
static func cage(d: Dictionary) -> RefCounted: return man().Cage.new(d)
static func on(b, Q, uu: float, y: float, t := 0.0) -> Transform3D: var o: Vector3 = Q.out(uu, y); return b.face(Q.at(uu, y) + o * t, o)
## Screws at the corners of a facet: how far out they sit, in x and in y.
static func bolts(b, c: RefCounted, f: String, mid: Vector3, x := 0.72, y := 0.72, r := 0.0050, lift := 0.0) -> void:
	for g: float in GG: for h: float in GG: var o: Transform3D = c.at(f, g * x, h * y, lift, mid); b.cap(o.origin, o.basis.z, r, D2)
## A disc over a joint, dished, with a slot across it.
static func disc(b, p: Vector3, ax: Vector3, r: float, w: float, m: Array = DISC, slot := false) -> void:
	kit().knob(b, p, ax, r, w, m, IRON); if slot: b.blk(p + ax * (w * 1.04), v(0.004, r * 0.20, r * 0.86), PIT, 0.001, v(0.5, 0, 0))
## A sawn-off spine: a plate it is bolted to, a tapering tube with a window in it, dark inside.
static func stub(b, p: Vector3, d: Vector3, l: float, r: float, side: Vector3) -> void:
	d = d.normalized(); var f: Transform3D = b.along(p, p + d); b.octs([[-0.010, r * 1.42, -r * 1.30, r * 1.30, r * 0.4], [0.010, r * 1.38, -r * 1.26, r * 1.26, r * 0.4], [0.018, r * 1.18, -r * 1.08, r * 1.08, r * 0.4]], A, 0.003, f)
	b.turn([[0.012, r * 1.06], [0.020, r * 1.06], [0.024, r * 0.98], [l * 0.86, r * 0.66], [l * 0.88, r * 0.74], [l, r * 0.70], [l, r * 0.46], [l * 0.90, r * 0.42], [l * 0.90, 0.0]], A, f, 11, 0.0016); b.cyl(f * v(0, l * 0.88, 0), f * v(0, l * 0.925, 0), r * 0.44, PIT, 9, 0.0)
	var s := (side - d * side.dot(d)).normalized(); var w: Transform3D = b.face(p + d * l * 0.46 + s * r * 0.80, s + d * (r * 0.34 / l), d); b.ext(b.rect(0, 0, r * 0.52, l * 0.38, r * 0.24), -0.004, 0.0016, PIT, 0.0008, w)

static func part(what: String, _left := false) -> Array:
	var q: Dictionary = xeno().WAS if what not in ["neck", "arml", "armb", "claw"] else Models.frame(Models.whole("xeno", "heavy")); var b = Smith.new()
	match what:
		"head": head(b)
		"torso": torso(b, q)
		"neck": neck(b, q)
		"pelvis": pelvis(b, q)
		"armu": armu(b, q)
		"arml": fore(b, q.arml - 0.105); kit().hand(b, q.arml, 1.0, A, 1.0)
		"armb": fore(b, q.arml - 0.105)
		"claw": fore(b, q.arml - 0.105); xeno().paw(b, q.arml - 0.105, "heavy")
		"legu": legu(b, q)
		"legl": legl(b, q)
		"meta": meta(b, q)
		"foot": foot(b, q)
	return [b, null]

# ---------------------------------------------------------------- the body

const RING := [0.376, 0.008] # middle of the ring of plates over the shoulders: height, z
static func round_(a: float, r: float, x: float) -> Vector3: a = deg_to_rad(a); return v(x, RING[0] + sin(a) * r, RING[1] - cos(a) * r)
static func torso(b, q: Dictionary) -> void:
	var M: GDScript = man(); var Kt: GDScript = kit(); var y: float = q.aim; var mid := v(0, 0.33, 0.0)
	# what shows between the plates: a dark trunk with ribs round it, and the works of a belly
	var Q := soft([[-0.070, 0.066, -0.062, 0.066, 2.4], [0.000, 0.072, -0.072, 0.074, 2.4], [0.080, 0.090, -0.092, 0.084, 2.4], [0.170, 0.124, -0.122, 0.100, 2.4], [0.260, 0.158, -0.146, 0.114, 2.5], [0.350, 0.168, -0.146, 0.118, 2.6], [0.430, 0.146, -0.104, 0.098, 2.6], [0.485, 0.080, -0.056, 0.060, 2.3]])
	b.body(Q, [-0.070, -0.035, 0.0, 0.040, 0.080, 0.125, 0.170, 0.215, 0.260, 0.305, 0.350, 0.392, 0.430, 0.462, 0.485], 28, PIT)
	for g: float in GG:
		for i in 5: # ribs: from the spine round to the front, each a little lower there
			var y0 := 0.258 - i * 0.047; var P := []; var R := []; var n := 7
			for t in n: var k := t / float(n - 1); var a := g * lerpf(0.485, 0.115 + 0.012 * i, k); var yy := y0 - 0.034 * smoothstep(0.25, 1.0, k); P.append(Q.at(a, yy) + Q.out(a, yy) * (0.006 + 0.010 * sin(k * PI))); R.append(lerpf(0.0155, 0.0105, k))
			b.sweep(P, R, IRON[0], IRON[1], I, 8, 3, 0.80); b.ball_(P[-1], 0.0125, D2, 1.0, 10, 6)
		b.ram(v(g * 0.062, -0.030, -0.066), v(g * 0.082, 0.236, -0.140), 0.0115, 0.42); b.wire([v(g * 0.030, -0.040, -0.074), v(g * 0.040, 0.050, -0.098), v(g * 0.036, 0.140, -0.128), v(g * 0.044, 0.240, -0.150)], 0.0088, K, 8, 5); b.wire([v(g * 0.084, -0.030, -0.030), v(g * 0.092, 0.050, -0.064), v(g * 0.104, 0.130, -0.100), v(g * 0.100, 0.220, -0.136)], 0.0074, IRON, 8, 5)
	for i in 6: b.octs([[-0.016, 0.020, -0.012, 0.010, 0.006], [-0.008, 0.026, -0.016, 0.010, 0.008], [0.008, 0.026, -0.016, 0.010, 0.008], [0.016, 0.020, -0.012, 0.010, 0.006]], D2 if i % 2 else IRON, 0.002, b.at(v(0, 0.002 + i * 0.040, -0.082 - i * 0.0118), v(-0.28, 0, 0)))
	# the breast: one broad shield, bevelled at the top, a lip under it
	var c := cage({a1 = [0.040, 0.456, -0.116], a2 = [0.096, 0.462, -0.108], a3 = [0.150, 0.436, -0.090], b1 = [0.066, 0.396, -0.168], b2 = [0.138, 0.390, -0.150], b3 = [0.194, 0.356, -0.092], c1 = [0.084, 0.310, -0.186], c2 = [0.140, 0.304, -0.164], c3 = [0.196, 0.268, -0.098], d1 = [0.064, 0.244, -0.170], d2 = [0.112, 0.232, -0.150],
		c4 = [0.206, 0.262, -0.030], c5 = [0.200, 0.262, 0.045], c6 = [0.150, 0.250, 0.098], u4 = [0.206, 0.310, -0.034], u5 = [0.202, 0.310, 0.045], u6 = [0.186, 0.330, 0.084]})
	b.slab(c.V, c.both("~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2|~b1 b1 c1 ~c1|b1 b2 c2 c1|b2 b3 c3 c2|~c1 c1 d1 ~d1|c1 c2 d2 d1|c2 c3 d2"), A, 0.0, 0.022, 0.0055, 0.0, 0, 0.35, mid); b.slabs(c.V, c.f("c3 c4 u4 b3|c4 c5 u5 u4|c5 c6 u6 u5"), A2, 0.0025, 0.016, 0.0050, 0.0, 0, 0.35, mid)
	bolts(b, c, "~c1 c1 b1 ~b1", mid, 0.82, 0.66, 0.0052); var o: Transform3D = c.at("~c1 c1 b1 ~b1", 0, 0.05, 0.0, mid); Kt.hatch(b, o, [u(-0.044, 0.026), u(0.044, 0.026), u(0.050, 0.014), u(0.034, -0.026), u(-0.034, -0.026), u(-0.050, 0.014)], 0.0045, A2, []); b.paint(b.rect(0, 0.010, 0.034, 0.007), C, o, 0.0050); b.sten(2, o * v(0, -0.008, 0.0048), o.basis.z, 0.040)
	b.seam(c.V[c.id.d1] * v(-0.9, 1, 1) + v(0, 0.012, -0.0040), c.V[c.id.d1] * v(0.9, 1, 1) + v(0, 0.012, -0.0040), v(0, -0.2, -1), 0.0026)
	for g: float in GG:
		var s := func(f: String) -> String: return f if g > 0 else " ".join(Array(f.split(" ")).map(func(k: String) -> String: return "~" + k))
		bolts(b, c, s.call("c1 c2 b2 b1"), mid, 0.66, 0.70, 0.0048); o = c.at(s.call("b2 b3 a3 a2"), 0.05 * g, -0.05, 0.0, mid); Kt.port(b, o, 0.030, 0.016, A2, 0, 0.0035); o = c.at(s.call("c2 c3 b3 b2"), 0.12, 0.10, 0.0, mid); Kt.hatch(b, o, [u(-0.018, -0.024), u(0.018, -0.016), u(0.018, 0.022), u(-0.018, 0.024)], 0.004, A2, [0, 2], 0.0036); b.paint(b.rect(0, 0.004, 0.010, 0.016), C, o, 0.0044)
		# tabs that hook the shield to the ring
		var tf: Transform3D = b.face(v(g * 0.094, 0.468, -0.114), v(g * 0.12, 0.72, -1)); b.ext(b.rect(0, 0, 0.044, 0.052, 0.007), -0.012, 0.010, A, 0.0035, tf); Kt.port(b, tf * b.at(v(0, 0.002, 0.010)), 0.028, 0.026, A2, 0, 0.0045)
		# the ring: plates over the shoulder and down the back, a block between each pair, and the spines
		var arcs := [[38.0, 76.0], [79.0, 114.0], [117.0, 152.0], [155.0, 190.0], [193.0, 226.0]]
		for e: Array in arcs:
			var R := []; for t in 4: var a := lerpf(e[0], e[1], t / 3.0); var k := 1.12 - 0.13 * smoothstep(150.0, 226.0, a); R.append([[0.066, 0.128], [0.066, 0.164], [0.080, 0.180], [0.142, 0.180], [0.170, 0.164], [0.180, 0.144], [0.180, 0.112]].map(func(p: Array) -> Vector3: return round_(a, p[1] * k, g * p[0])))
			b.form(R, A, 0.0042)
			for a: float in [e[0] + 6.0, e[1] - 6.0]: var k := 1.12 - 0.13 * smoothstep(150.0, 226.0, a); var p := round_(a, 0.1735 * k, g * 0.1575); b.cap(p, (round_(a, 1.0, 0) - round_(a, 0.0, 0)).normalized() + v(g * 0.5, 0, 0), 0.0044, D2)
		for a: float in [77.5, 115.5, 153.5, 176.0, 191.5, 206.0, 220.0]: var k := 1.12 - 0.13 * smoothstep(150.0, 226.0, a); var up := (round_(a, 1.0, 0) - round_(a, 0.0, 0)).normalized(); b.blk(round_(a, 0.176 * k, g * 0.112), v(0.084, 0.050, 0.026), A2, 0.004, Basis(X, up, X.cross(up)).get_euler())
		for e: Array in [[88.0, 0.120, 0.0235, 0.100, 0.20], [108.0, 0.186, 0.0275, 0.122, 0.36], [138.0, 0.176, 0.0265, 0.122, 0.44], [167.0, 0.140, 0.0235, 0.120, 0.46]]:
			var up := (round_(e[0], 1.0, 0) - round_(e[0], 0.0, 0)).normalized(); if e[0] < 90.0: up = v(0, 0.94, 0.34)
			stub(b, round_(e[0], 0.195, g * e[3]), up + v(g * e[4], 0, 0), e[1], e[2], v(g, 0, 0) if e[0] > 90.0 else v(g * 0.4, 0, -1))
	var so = Smith.new(); so.hoop(v(0.180, y - 0.012, 0), X, 0.112, 0.018, 0.040, IRON, 30, 0.005); so.hoop(v(0.174, y - 0.008, 0), X, 0.094, 0.014, 0.036, DISC, 26, 0.004); so.hoop(v(0.166, y - 0.004, 0), X, 0.079, 0.014, 0.034, K, 24, 0.004); so.hoop(v(0.160, y - 0.004, 0), X, 0.064, 0.012, 0.034, DISC, 22, 0.003); so.cyl(v(0.12, y - 0.004, 0), v(0.162, y - 0.004, 0), 0.054, PIT, 26, 0.003); b.merge(so); b.merge(so.mirrored())
	for g: float in GG: b.hull([v(g * 0.10, y - 0.055, -0.060), v(g * 0.10, y + 0.045, -0.050), v(g * 0.10, y - 0.055, 0.060), v(g * 0.10, y + 0.045, 0.050), v(g * 0.166, y - 0.070, -0.070), v(g * 0.166, y + 0.050, -0.055), v(g * 0.166, y - 0.070, 0.070), v(g * 0.166, y + 0.050, 0.055)], PIT, 0.006)
	M.collar(b, A, 0.452, 0.506, 0.30, 1.02)
	# the spine: teeth all the way down, plated between the shoulders
	var bk := cage({f1 = [0.052, 0.486, 0.092], g1 = [0.052, 0.400, 0.134], h1 = [0.050, 0.310, 0.140], i1 = [0.040, 0.226, 0.126]}); b.slab(bk.V, bk.both("~f1 f1 g1 ~g1"), A, 0.0020, 0.018, 0.005, 0.0, 0, 0.35, mid); b.slab(bk.V, bk.both("~g1 g1 h1 ~h1"), A2, 0.0020, 0.018, 0.005, 0.0, 0, 0.35, mid); b.slab(bk.V, bk.both("~h1 h1 i1 ~i1"), A, 0.0020, 0.018, 0.005, 0.0, 0, 0.35, mid)
	for i in 13:
		var yy := 0.482 - i * 0.0410; var p: Vector3 = Q.at(0.5, maxf(yy, -0.068))
		if yy > 0.21: p.z = lerpf(0.112, 0.176, smoothstep(0.49, 0.38, yy)) - 0.040 * smoothstep(0.32, 0.21, yy)
		b.octs([[-0.016, 0.024, -0.02, 0.032, 0.005], [-0.011, 0.029, -0.02, 0.042, 0.006], [0.010, 0.029, -0.02, 0.046, 0.006], [0.015, 0.022, -0.02, 0.036, 0.005]] if i % 2 == 0 else [[-0.011, 0.014, 0.0, 0.014, 0.004], [0.011, 0.014, 0.0, 0.014, 0.004]], (A2 if yy > 0.21 else DISC) if i % 2 == 0 else IRON, 0.0024, b.at(p, v(0.10, 0, 0)))

static func neck(b, q: Dictionary) -> void:
	var Xo: GDScript = xeno(); var P: Array = Xo.neck_line(q); var N := []; var n := P.size()
	for i in 25: var t := i / 24.0 * (n - 1); var k := mini(int(t), n - 2); N.append(b._cat(P[maxi(k - 1, 0)], P[k], P[k + 1], P[mini(k + 2, n - 1)], t - k))
	Xo.horn(b, P, [0.056, 0.048, 0.044, 0.044, 0.046], PIT, 18); var fr := func(i: int) -> Basis: var y: Vector3 = (N[mini(i + 1, 24)] - N[maxi(i - 1, 0)]).normalized(); return Basis(X, y, X.cross(y))
	for i in 11: var k := 1 + i * 2; b.hoop(N[k], fr.call(k).y, lerpf(0.0545, 0.0490, i / 10.0), 0.012, 0.0105, IRON if i % 2 else K, 24, 0.004)
	for j in 10: # hoses, two of them pistons
		var a := j * TAU / 10.0 + 0.31; var W := []; for i in 7: var k := i * 4; var t := i / 6.0; var r := lerpf(0.0650, 0.0560, t) * (1.0 + 0.12 * sin(PI * t) * (1.0 if j % 2 else 0.3)); var f: Basis = fr.call(k); W.append(N[k] + f.x * cos(a + [0.0, 0.25, -0.2][j % 3] * t) * r + f.z * sin(a + [0.0, 0.25, -0.2][j % 3] * t) * r)
		b.wire(W, [0.0095, 0.0070, 0.0082][j % 3], [K, IRON, DISC][j % 3], 8, 3)

static func pelvis(b, q: Dictionary) -> void:
	var w: float = q.hipw; var mid := v(0, -0.02, 0)
	b.octs([[-0.104, 0.030, -0.046, 0.046, 0.014, 0.014], [-0.060, 0.048, -0.072, 0.068, 0.020, 0.020], [0.020, 0.080, -0.084, 0.082, 0.028, 0.028], [0.066, 0.086, -0.078, 0.078, 0.030, 0.030]], PIT, 0.006)
	var c := cage({a1 = [0.052, 0.036, -0.112], a2 = [0.060, -0.022, -0.130], a3 = [0.040, -0.098, -0.106], a4 = [0.026, -0.126, -0.046], b1 = [0.086, 0.026, -0.088], b2 = [0.080, -0.036, -0.088], b3 = [0.052, -0.098, -0.064],
		h1 = [0.080, 0.046, -0.100], h2 = [0.076, 0.004, -0.108], h3 = [0.128, 0.104, -0.066], h4 = [0.120, 0.050, -0.080], h5 = [0.150, 0.114, 0.006], h6 = [0.140, 0.060, 0.006], h7 = [0.122, 0.102, 0.080], h8 = [0.110, 0.050, 0.088], h9 = [0.046, 0.082, 0.112], h0 = [0.046, 0.024, 0.116], r1 = [0.042, 0.030, 0.116], r2 = [0.046, -0.040, 0.112], r3 = [0.028, -0.114, 0.060]})
	b.slab(c.V, c.both("~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3"), A, 0.0, 0.016, 0.0055, 0.0, 0, 0.35, mid); b.slabs(c.V, c.f("h1 h2 h4 h3|h3 h4 h6 h5|h5 h6 h8 h7|h7 h8 h0 h9"), A, 0.0014, 0.018, 0.0055, 0.004, 0, 0.35, v(0, 0.06, 0)); b.slab(c.V, c.both("~r1 r1 r2 ~r2|~r2 r2 r3 ~r3"), A2, 0.0, 0.014, 0.005, 0.002, 0, 0.35, mid)
	var o: Transform3D = c.at("~a3 a3 a2 ~a2", 0, 0.05, 0.0, mid); b.ext([u(-0.026, 0.026), u(0.026, 0.026), u(0.015, -0.028), u(-0.015, -0.028)], -0.002, 0.0035, A2, 0.0016, o); b.ext([u(-0.018, 0.018), u(0.018, 0.018), u(0.010, -0.020), u(-0.010, -0.020)], 0.0, 0.0044, PIT, 0.0008, o); o = c.at("~a2 a2 a1 ~a1", 0, 0.1, 0.0, mid); b.paint(b.rect(0, 0, 0.020, 0.007), C, o, 0.0006); for g: float in GG: b.cap(o * v(g * 0.036, 0, 0), o.basis.z, 0.0050, D2)
	for g: float in GG:
		b.cyl(v(g * 0.050, 0, 0), v(g * (w - 0.018), 0, 0), 0.050, IRON, 24, 0.004); for i in 3: b.hoop(v(g * (0.070 + i * 0.015), 0, 0), X, 0.060, 0.013, 0.010, K if i % 2 == 0 else DISC, 26, 0.003)
		for i in 5: var a := -0.62 + i * 0.31; b.wire([v(g * 0.060, 0.050, a * 0.112), v(g * 0.094, 0.006, a * 0.130), v(g * 0.092, -0.052, a * 0.106), v(g * 0.058, -0.100, a * 0.062)], 0.0088 if i % 2 else 0.0066, K if i % 2 else IRON, 8, 4)
		var s := func(f: String) -> String: return f if g > 0 else " ".join(Array(f.split(" ")).map(func(k: String) -> String: return "~" + k))
		for f: String in ["h3 h4 h6 h5", "h5 h6 h8 h7"]: for x: float in GG: o = c.at(s.call(f), x * 0.55, 0.0, 0.0044, v(0, 0.06, 0)); b.cap(o.origin, o.basis.z, 0.0048, D2)

# ---------------------------------------------------------------- arms

static func armu(b, q: Dictionary) -> void:
	var l: float = q.armu; var Kt: GDScript = kit(); var mid := v(0.03, -0.02, 0)
	b.cyl(v(-0.060, 0, 0), v(0.030, 0, 0), 0.050, PIT, 26, 0.004); for i in 3: b.hoop(v(-0.054 + i * 0.018, 0, 0), X, 0.060 + i * 0.004, 0.014, 0.012, [DISC, K, IRON][i], 28, 0.004)
	# the shoulder: a block with its corners cut, longer on the outside
	var c := cage({t0 = [0.010, 0.080, -0.030], t1 = [0.052, 0.080, -0.034], t2 = [0.052, 0.080, 0.034], t3 = [0.010, 0.080, 0.030], u0 = [0.000, 0.044, -0.066], u1 = [0.070, 0.050, -0.072], u2 = [0.106, 0.034, -0.040], u3 = [0.106, 0.034, 0.040], u4 = [0.070, 0.050, 0.072], u5 = [0.000, 0.044, 0.066],
		b0 = [0.018, -0.026, -0.076], b1 = [0.076, -0.062, -0.082], b2 = [0.122, -0.086, -0.046], b3 = [0.122, -0.086, 0.046], b4 = [0.076, -0.062, 0.082], b5 = [0.018, -0.026, 0.076]})
	b.slab(c.V, c.f("t0 t1 t2 t3|t0 t1 u1 u0|t1 u2 u1|t1 t2 u3 u2|t2 u4 u3|t2 t3 u5 u4|u0 u1 b1 b0|u1 u2 b2 b1|u2 u3 b3 b2|u3 u4 b4 b3|u4 u5 b5 b4"), A, 0.0, 0.014, 0.0060, 0.0, 0, 0.35, mid)
	var o: Transform3D = c.at("b2 b3 u3 u2", 0, 0.05, 0.0, mid); Kt.hatch(b, o, [u(-0.029, 0.034), u(0.029, 0.034), u(0.034, 0.022), u(0.029, -0.038), u(-0.029, -0.038), u(-0.034, 0.022)], 0.0045, A2, [0, 1, 3, 4], 0.0044); b.paint(b.rect(-0.011, 0.011, 0.011, 0.022), C, o, 0.0050); b.paint(b.rect(0.012, 0.016, 0.014, 0.006), TAG, o, 0.0050); b.sten(16, o * v(0.008, -0.016, 0.0046), o.basis.z, 0.030)
	for f: String in ["b0 b1 u1 u0", "u4 u5 b5 b4"]: o = c.at(f, 0.35 if f[0] == "b" else -0.35, 0.0, 0.0, mid); b.cap(o.origin, o.basis.z, 0.0058, D2)
	o = c.at("b1 b2 u2 u1", 0, -0.55, 0.0, mid); b.cap(o.origin, o.basis.z, 0.0042, D2); o = c.at("t1 t2 u3 u2", 0, 0, 0.0, mid); Kt.port(b, o, 0.036, 0.020, A2, 0, 0.004)
	# the arm: a thick dark cylinder in front, a rod beside it, a bone plate round the outside
	b.cyl(v(0.0, -0.030, 0), v(0.0, -l, 0), 0.026, PIT, 16); b.cyl(v(0.004, -0.060, -0.016), v(0.004, -0.196, -0.016), 0.0360, IRON, 26, 0.005); for y: float in [-0.108, -0.186]: b.hoop(v(0.004, y, -0.016), Y, 0.0385, 0.006, 0.012, DISC, 26, 0.002)
	b.cyl(v(0.004, -0.190, -0.014), v(0.002, -l + 0.018, -0.006), 0.0180, S, 16); b.ram(v(-0.026, -0.050, 0.030), v(-0.020, -l + 0.016, 0.022), 0.0100, 0.45)
	var a := cage({a1 = [0.044, -0.086, -0.026], a2 = [0.054, -0.086, 0.020], a3 = [0.034, -0.086, 0.052], a4 = [-0.020, -0.086, 0.054], b1 = [0.046, -0.170, -0.030], b2 = [0.056, -0.176, 0.018], b3 = [0.036, -0.180, 0.054], b4 = [-0.020, -0.176, 0.056], c1 = [0.034, -l + 0.040, -0.016], c2 = [0.042, -l + 0.024, 0.014], c3 = [0.028, -l + 0.034, 0.042], c4 = [-0.014, -l + 0.046, 0.044]}); var am := v(0, -0.16, 0)
	b.slab(a.V, a.f("a1 a2 b2 b1|a2 a3 b3 b2|a3 a4 b4 b3|b1 b2 c2 c1|b2 b3 c3 c2|b3 b4 c4 c3"), A, 0.0, 0.012, 0.0050, 0.0, 0, 0.35, am); o = a.at("b1 b2 a2 a1", 0, 0, 0.0, am); Kt.port(b, o, 0.022, 0.040, A2, 0, 0.004); o = a.at("b2 b3 a3 a2", 0, -0.2, 0.0, am); b.cap(o.origin, o.basis.z, 0.0044, D2)
	b.cyl(v(-0.040, -l, 0), v(0.040, -l, 0), 0.030, PIT, 22, 0.003); for i in 5: var t := i * PI / 5.0; b.hoop(v(0, -l, 0), v(0, cos(t), sin(t)), 0.0355, 0.0066, 0.0088, K, 24, 0.002)
	for g: float in GG: disc(b, v(g * 0.034, -l, 0), X * g, 0.0365, 0.0130)

## Forearm, elbow at the origin, wrist at -w. Its upper end sticks out behind the elbow, cut square.
static func fore(b, w: float) -> void:
	var Kt: GDScript = kit(); b.cyl(v(0, -0.02, 0.004), v(0, -w - 0.006, 0), 0.027, PIT, 18); b.ram(v(-0.020, -0.050, -0.034), v(-0.012, -w - 0.002, -0.020), 0.0090, 0.5)
	var c := cage({a1 = [0.026, -0.050, -0.040], a2 = [0.052, -0.030, -0.010], a3 = [0.054, 0.018, 0.046], a4 = [0.030, 0.046, 0.082], a5 = [-0.028, 0.046, 0.082], a6 = [-0.046, 0.018, 0.046], a7 = [-0.044, -0.032, -0.010], a8 = [-0.022, -0.050, -0.040],
		b1 = [0.032, -0.092, -0.056], b2 = [0.062, -0.090, -0.024], b3 = [0.064, -0.084, 0.042], b4 = [0.032, -0.066, 0.080], b5 = [-0.030, -0.066, 0.080], b6 = [-0.054, -0.084, 0.042], b7 = [-0.052, -0.090, -0.024], b8 = [-0.026, -0.092, -0.056],
		c1 = [0.025, -w + 0.016, -0.038], c2 = [0.044, -w + 0.016, -0.018], c3 = [0.044, -w + 0.016, 0.024], c4 = [0.022, -w + 0.016, 0.040], c5 = [-0.021, -w + 0.016, 0.040], c6 = [-0.039, -w + 0.016, 0.024], c7 = [-0.039, -w + 0.016, -0.018], c8 = [-0.020, -w + 0.016, -0.038]}); var mid := v(0, -0.10, 0.004)
	b.slab(c.V, c.f("a1 a2 b2 b1|a2 a3 b3 b2|a3 a4 b4 b3|b1 b2 c2 c1|b2 b3 c3 c2|b3 b4 c4 c3|a4 a5 b5 b4|b4 b5 c5 c4"), A, 0.0014, 0.014, 0.0052, 0.0, 0, 0.35, mid); b.slab(c.V, c.f("a5 a6 b6 b5|a6 a7 b7 b6|a7 a8 b8 b7|b5 b6 c6 c5|b6 b7 c7 c6|b7 b8 c8 c7"), A, 0.0014, 0.014, 0.0052, 0.0, 0, 0.35, mid); b.slab(c.V, c.f("a8 a1 b1 b8|b8 b1 c1 c8"), A2, 0.0014, 0.014, 0.0045, 0.0, 0, 0.35, mid)
	var o: Transform3D = c.at("c2 c3 b3 b2", 0, 0.25, 0.0, mid); Kt.hatch(b, o, [u(-0.016, -0.040), u(0.016, -0.040), u(0.022, 0.026), u(0.014, 0.040), u(-0.014, 0.040), u(-0.022, 0.026)], 0.0045, A2, [0, 3], 0.0038); b.ext(b.rect(0, 0.004, 0.0070, 0.040, 0.0034), 0.0, 0.0054, PIT, 0.0008, o)
	o = c.at("c2 c3 b3 b2", 0, -0.62, 0.0, mid); b.paint(b.rect(0, 0, 0.022, 0.007), C, o, 0.0006); o = c.at("b2 b3 a3 a2", 0.1, -0.1, 0.0, mid); b.cap(o.origin, o.basis.z, 0.0060, D2); o = c.at("b8 b1 c1 c8", 0, 0.2, 0.0, mid); b.ext(b.rect(0, 0, 0.0080, 0.036, 0.0038), -0.001, 0.0010, PIT, 0.0006, o)
	o = c.at("c4 c5 b5 b4", 0, 0, 0.0, mid); for g: float in GG: b.cap(o * v(0, g * 0.040, 0), o.basis.z, 0.0044, D2)
	b.hoop(v(0.002, -w + 0.008, 0), Y, 0.0360, 0.012, 0.012, IRON, 26, 0.004); b.hoop(v(0.002, -w - 0.006, 0), Y, 0.0325, 0.010, 0.012, K, 26, 0.003)

## The same forearm as the pilot sees it, wrist at the origin and elbow up, with what only shows from that close.
static func view(b, _left: bool) -> void:
	var w := 0.262; var Kt: GDScript = kit(); fore(b, w); b.move(v(0, 0.285, 0)); b.merge(_close(w)); for i in 3: b.hoop(v(0.002, 0.018 + i * 0.0085, 0), Y, 0.0290 + i * 0.0026, 0.010, 0.0085, K if i % 2 else IRON, 26, 0.0028)
	for x: float in GG: b.wire([v(x * 0.022, 0.012, -0.018), v(x * 0.034, 0.034, -0.030), v(x * 0.030, 0.060, -0.034)], 0.0042, K, 8, 4)
	var inn: Transform3D = b.face(v(-0.0480, 0.130, 0.004), v(-1, -0.075, 0)); Kt.hatch(b, inn, [u(-0.018, -0.046), u(0.018, -0.046), u(0.026, 0.030), u(0.016, 0.044), u(-0.016, 0.044), u(-0.026, 0.030)], 0.0040, A2, [0, 1, 3, 4], 0.0032); b.ext(b.rect(0, 0.016, 0.0070, 0.036, 0.0034), 0.0, 0.0048, PIT, 0.0008, inn); b.sten(20, inn * v(0, -0.014, 0.0042), inn.basis.z, 0.030); b.paint(b.rect(-0.006, -0.028, 0.012, 0.0055), TAG, inn, 0.0046)
static func _close(w: float) -> RefCounted: # screws and pressed lines along the plates
	var b = Smith.new(); var y0 := 0.285 - w
	for x: float in GG:
		b.seam(v(x * 0.0300, y0 + 0.030, -0.0405), v(x * 0.0390, 0.176, -0.0535), v(x * 0.5, -0.1, -1), 0.0020)
		for y: float in [0.052, 0.110, 0.168]: b.cap(v(x * lerpf(0.0165, 0.0225, y / 0.17), y, lerpf(-0.0385, -0.0560, (y - y0) / 0.170)), v(0, -0.10, -1), 0.0034, D2)
	b.paint(b.rect(0, 0, 0.020, 0.0060), C, b.face(v(0, 0.080, -0.0452), v(0, -0.10, -1)), 0.0006); return b

# ---------------------------------------------------------------- hind legs

static func legu(b, q: Dictionary) -> void:
	var l: float = q.thigh; var Kt: GDScript = kit(); var k := l / 0.440
	b.cyl(v(-0.050, 0, 0), v(0.066, 0, 0), 0.054, PIT, 24, 0.004); b.cyl(v(0.006, -0.02, 0), v(0, -l, 0), 0.044, PIT, 20, 0.0); for i in 4: b.hoop(v(0.002, -l + 0.100 - i * 0.017, 0), Y, 0.0490 - i * 0.0008, 0.012, 0.0115, K if i % 2 else IRON, 24, 0.004)
	var c := cage({t1 = [0.021, 0.040, -0.064], t2 = [0.075, 0.066, -0.051], t3 = [0.090, 0.070, 0.000], t4 = [0.075, 0.066, 0.051], t5 = [0.017, 0.034, 0.064],
		a1 = [-0.041, -0.066, -0.105], a2 = [0.068, -0.040, -0.116], a3 = [0.107, -0.040, -0.064], a4 = [0.107, -0.040, 0.060], a5 = [0.071, -0.050, 0.101], a6 = [-0.041, -0.082, 0.090], a7 = [-0.066, -0.100, 0.049], a8 = [-0.066, -0.100, -0.060],
		b1 = [-0.036, -0.246 * k, -0.101], b2 = [0.060, -0.246 * k, -0.105], b3 = [0.092, -0.246 * k, -0.058], b4 = [0.092, -0.246 * k, 0.049], b5 = [0.058, -0.246 * k, 0.079], b6 = [-0.036, -0.246 * k, 0.075], b7 = [-0.060, -0.246 * k, 0.043], b8 = [-0.060, -0.246 * k, -0.054],
		c1 = [-0.026, -0.336 * k, -0.073], c2 = [0.043, -0.336 * k, -0.075], c3 = [0.071, -0.362 * k, -0.041], c4 = [0.071, -0.362 * k, 0.032], c5 = [0.043, -0.344 * k, 0.054], c6 = [-0.026, -0.344 * k, 0.051], c7 = [-0.047, -0.362 * k, 0.030], c8 = [-0.047, -0.362 * k, -0.039]}); var mid := v(0.01, -0.16, 0)
	b.slab(c.V, c.f("t1 t2 a2 a1|a1 a2 b2 b1|b1 b2 c2 c1|t2 t3 a3 a2|a2 a3 b3 b2|b2 b3 c3 c2|a8 a1 b1 b8|b8 b1 c1 c8|a3 a4 b4 b3|b3 b4 c4 c3"), A, 0.0016, 0.016, 0.0060, 0.0, 0, 0.35, mid); b.slab(c.V, c.f("t4 t5 a6 a5|a5 a6 b6 b5|b5 b6 c6 c5|t4 a5 a4|a4 a5 b5 b4|b4 b5 c5 c4|a6 a7 b7 b6|b6 b7 c7 c6"), A, 0.0016, 0.016, 0.0060, 0.0, 0, 0.35, mid); b.slab(c.V, c.f("t3 t4 a4 a3"), A2, 0.0016, 0.014, 0.005, -0.004, 0, 0.35, mid); b.slab(c.V, c.f("a7 a8 b8 b7|b7 b8 c8 c7"), A2, 0.0016, 0.014, 0.005, 0.0, 0, 0.35, mid)
	# the disc at the hip
	b.turn([[0.0, 0.064], [0.014, 0.064], [0.020, 0.058], [0.020, 0.048], [0.013, 0.045], [0.013, 0.0]], A, b.along(v(0.086, 0.002, 0), v(1, 0.002, 0)), 34, 0.0024); b.hoop(v(0.100, 0.002, 0), X, 0.0455, 0.007, 0.010, IRON, 32, 0.002); b.cyl(v(0.096, 0.002, 0), v(0.1035, 0.002, 0), 0.0370, A2, 30, 0.002); b.blk(v(0.1040, 0.002, 0), v(0.0030, 0.0090, 0.056), PIT, 0.001, v(0.55, 0, 0)); for i in 6: var t := i * TAU / 6.0; b.cap(v(0.1062, 0.002 + sin(t) * 0.0535, cos(t) * 0.0535), X, 0.0036, D2)
	bolts(b, c, "b1 b2 a2 a1", mid, 0.80, 0.80, 0.0050); var o: Transform3D = c.at("b1 b2 a2 a1", 0, -0.55, 0.0, mid); b.seam(o * v(-0.034, 0, 0.0), o * v(0.034, 0, 0.0), o.basis.z, 0.0026); o = c.at("b1 b2 a2 a1", 0, 0.36, 0.0, mid); b.paint(b.rect(0.018, 0, 0.020, 0.008), C, o, 0.0006); o = c.at("c1 c2 b2 b1", 0, 0, 0.0, mid); Kt.hatch(b, o, b.rect(0, 0.0, 0.034, 0.030, 0.006), 0.0035, A2, [])
	o = c.at("b3 b4 a4 a3", 0.1, -0.05, 0.0, mid); b.ext(b.rect(0, 0.0, 0.086, 0.100, 0.008), -0.002, 0.0060, A2, 0.0025, o); Kt.pouch(b, o * b.at(v(0, -0.002, 0.0060)), 0.066, 0.084, 0.026, BAG); b.vents(c.at("b5 b6 a6 a5", 0, 0, 0.0, mid), 0.054, 0.066, 4)
	b.cyl(v(-0.054, -l, 0), v(0.054, -l, 0), 0.037, PIT, 24, 0.003); for i in 5: var t := i * PI / 5.0; b.hoop(v(0, -l, 0), v(0, cos(t), sin(t)), 0.0450, 0.0085, 0.0110, K, 26, 0.002)
	for g: float in GG: disc(b, v(g * 0.048, -l, 0.004), X * g, 0.0480, 0.0170)

static func legl(b, q: Dictionary) -> void:
	var l: float = q.shin; var Kt: GDScript = kit(); var mid := v(0, -0.02, 0)
	b.cyl(v(0, -0.02, 0), v(0, -l, 0), 0.034, PIT, 18, 0.0); b.blk(v(0, 0.0, -0.036), v(0.084, 0.088, 0.044), PIT, 0.008)
	var c := cage({z1 = [0.034, 0.070, -0.036], z2 = [0.048, 0.064, -0.030], a1 = [0.037, 0.088, -0.078], a2 = [0.054, 0.052, -0.110], a3 = [0.054, -0.034, -0.121], a4 = [0.035, -0.092, -0.095], b1 = [0.052, 0.080, -0.048], b2 = [0.071, 0.044, -0.052], b3 = [0.071, -0.040, -0.058], b4 = [0.048, -0.096, -0.063]}) # kneecap
	b.slab(c.V, c.both("~z1 z1 a1 ~a1|z1 z2 b1 a1|~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3|a3 b3 b4 a4"), A, 0.0, 0.014, 0.0060, 0.002, 0, 0.35, mid); var o: Transform3D = c.at("~a3 a3 a2 ~a2", 0, 0, 0.002, mid); Kt.hatch(b, o, b.rect(0, 0.0, 0.058, 0.044, 0.010), 0.0040, A2, [1, 5], 0.0038); o = c.at("~a4 a4 a3 ~a3", 0, 0, 0.002, mid); b.ext(b.rect(0, 0, 0.030, 0.0080, 0.003), -0.001, 0.0012, PIT, 0.0006, o)
	var h := cage({a1 = [0.036, -0.112, -0.075], a2 = [0.066, -0.074, -0.034], a3 = [0.064, -0.066, 0.050], a4 = [0.032, -0.070, 0.075], b1 = [0.041, -0.170, -0.075], b2 = [0.071, -0.168, -0.032], b3 = [0.068, -0.172, 0.055], b4 = [0.032, -0.176, 0.084], c1 = [0.030, -l + 0.060, -0.046], c2 = [0.050, -l + 0.052, -0.021], c3 = [0.048, -l + 0.052, 0.030], c4 = [0.025, -l + 0.060, 0.048]}); mid = v(0, -0.18, 0)
	b.slab(h.V, h.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|a1 a2 b2 b1|b1 b2 c2 c1"), A, 0.0016, 0.014, 0.0055, 0.0, 0, 0.35, mid); b.slab(h.V, h.both("a2 a3 b3 b2|b2 b3 c3 c2|a3 a4 b4 b3|b3 b4 c4 c3|~a4 a4 b4 ~b4|~b4 b4 c4 ~c4"), A, 0.0016, 0.014, 0.0055, 0.0, 0, 0.35, mid)
	o = h.at("~c1 c1 b1 ~b1", 0, 0.2, 0.0, mid); b.paint(b.rect(0, 0, 0.022, 0.008), C, o, 0.0006); for g: float in GG: b.cap(o * v(g * 0.018, 0.030, 0), o.basis.z, 0.0044, D2)
	for g: float in GG: o = h.at("c2 c3 b3 b2" if g > 0 else "~c2 ~c3 ~b3 ~b2", 0, 0.55, 0.0, mid); Kt.hatch(b, o, b.rect(0, 0, 0.040, 0.050, 0.008), 0.0040, A2, [0, 4], 0.0038); o = h.at("c2 c3 b3 b2" if g > 0 else "~c2 ~c3 ~b3 ~b2", 0, -0.45, 0.0, mid); b.cap(o.origin, o.basis.z, 0.0044, D2); b.ram(v(g * 0.020, -0.070, 0.070), v(g * 0.022, -l + 0.004, 0.030), 0.0088, 0.5)
	b.cyl(v(-0.044, -l, 0), v(0.044, -l, 0), 0.030, PIT, 22, 0.003); for i in 4: var t := i * PI / 4.0; b.hoop(v(0, -l, 0), v(0, cos(t), sin(t)), 0.0355, 0.0066, 0.0095, K, 24, 0.002)
	for g: float in GG: disc(b, v(g * 0.038, -l, 0), X * g, 0.0380, 0.0140)

static func meta(b, q: Dictionary) -> void:
	var l: float = q.meta; var Kt: GDScript = kit(); b.cyl(v(0, -0.02, 0), v(0, -l, 0), 0.026, PIT, 16, 0.0)
	var c := cage({a1 = [0.035, -0.036, -0.053], a2 = [0.060, -0.022, -0.026], a3 = [0.058, -0.014, 0.039], a4 = [0.030, -0.010, 0.065], b1 = [0.037, -0.120, -0.060], b2 = [0.058, -0.120, -0.026], b3 = [0.056, -0.130, 0.042], b4 = [0.028, -0.136, 0.063], c1 = [0.030, -l + 0.066, -0.046], c2 = [0.046, -l + 0.060, -0.021], c3 = [0.044, -l + 0.074, 0.026], c4 = [0.023, -l + 0.084, 0.042]}); var mid := v(0, -0.17, 0)
	b.slab(c.V, c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|a1 a2 b2 b1|b1 b2 c2 c1|a2 a3 b3 b2|b2 b3 c3 c2|a3 a4 b4 b3"), A, 0.0014, 0.013, 0.0052, 0.0, 0, 0.35, mid)
	var o: Transform3D = c.at("~c1 c1 b1 ~b1", 0, 0.35, 0.0, mid); Kt.hatch(b, o, b.rect(0, 0, 0.034, 0.050, 0.006), 0.0035, A2, [0, 4], 0.0034); o = c.at("~c1 c1 b1 ~b1", 0, -0.55, 0.0, mid); b.paint(b.rect(-0.010, 0, 0.016, 0.009), C, o, 0.0006); b.paint(b.rect(0.010, 0, 0.016, 0.009), TAG, o, 0.0006)
	for g: float in GG: o = c.at("b2 b3 a3 a2" if g > 0 else "~b2 ~b3 ~a3 ~a2", 0, -0.2, 0.0, mid); b.cap(o.origin, o.basis.z, 0.0052, D2); b.ram(v(g * 0.016, -0.130, 0.046), v(g * 0.018, -l + 0.020, 0.044), 0.0092, 0.42)
	# the pipe behind the hock
	b.cyl(v(0, -0.030, 0.046), v(0, 0.022, 0.066), 0.0250, IRON, 18, 0.004); b.turn([[0.0, 0.0225], [0.012, 0.0235], [0.066, 0.0215], [0.070, 0.0245], [0.092, 0.0240], [0.092, 0.0160], [0.076, 0.0150], [0.076, 0.0]], A, b.along(v(0, 0.016, 0.064), v(0, 0.116, 0.100)), 18, 0.0018); b.cyl(v(0, 0.086, 0.0892), v(0, 0.0900, 0.0906), 0.0155, PIT, 14, 0.0)
	for i in 2: b.hoop(v(0, -l + 0.052 - i * 0.013, 0), Y, 0.0380, 0.010, 0.0105, K if i else IRON, 24, 0.003)
	b.cyl(v(-0.040, -l, 0), v(0.040, -l, 0), 0.028, PIT, 22, 0.003); for g: float in GG: disc(b, v(g * 0.036, -l, 0), X * g, 0.0340, 0.0120)

## Three jointed toes with claws and one behind, a plate over the instep.
static func foot(b, q: Dictionary) -> void:
	var y0: float = -q.sole; var Kt: GDScript = kit(); var Xo: GDScript = xeno(); b.ball_(Vector3.ZERO, 0.036, PIT, 1.0, 18, 10); b.pair([[0.026, 0.004, -0.026], [0.026, 0.004, 0.026], [0.034, y0 + 0.040, -0.052], [0.034, y0 + 0.040, 0.038]], IRON, 0.006)
	b.pair([[0.040, y0 + 0.052, 0.040], [0.046, y0 + 0.046, -0.050], [0.044, y0 + 0.016, 0.050], [0.052, y0 + 0.016, -0.050], [0.036, y0 + 0.020, -0.078], [0.030, y0 + 0.044, -0.076]], IRON, 0.005)
	var c := cage({a1 = [0.027, 0.016, -0.050], a2 = [0.059, 0.010, -0.032], a3 = [0.062, 0.006, 0.030], b1 = [0.039, -0.026, -0.093], b2 = [0.071, -0.034, -0.052], b3 = [0.068, -0.034, 0.039], c1 = [0.034, -0.046, -0.105], c2 = [0.068, -0.052, -0.057], c3 = [0.066, -0.052, 0.039]}); var mid := v(0, y0 + 0.02, 0)
	b.slab(c.V, c.both("~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2|~b1 b1 c1 ~c1|b1 b2 c2 c1|b2 b3 c3 c2"), A, 0.0, 0.012, 0.0050, 0.004, 0, 0.35, mid); var o: Transform3D = c.at("~b1 b1 a1 ~a1", 0, 0, 0.004, mid); Kt.hatch(b, o, b.rect(0, 0, 0.034, 0.028, 0.005), 0.0035, A2, [0, 4], 0.0034)
	for g: float in GG: o = c.at("b2 b3 a3 a2" if g > 0 else "~b2 ~b3 ~a3 ~a2", 0, 0, 0.004, mid); b.cap(o.origin, o.basis.z, 0.0070, D2)
	for e: Array in [[-0.44, 0.168, 0.96], [0.0, 0.196, 1.06], [0.44, 0.168, 0.96]]:
		var d := v(sin(e[0]), 0, -cos(e[0])); var L: float = e[1]; var k: float = e[2]; var up := Y * y0; var P := [d * 0.050 + up + Y * 0.036, d * L * 0.50 + up + Y * 0.056 * k, d * L * 0.80 + up + Y * 0.032 * k, d * L * 0.96 + up + Y * 0.022 * k]; var a := d.cross(Y)
		for i in 2: # two links to a toe, plate on top, a pin between
			var p0: Vector3 = P[i]; var p1: Vector3 = P[i + 1]; var y := (p1 - p0).normalized(); var n := a.cross(y).normalized(); n = n if n.y > 0 else -n; var w := [0.0190, 0.0175][i] * k as float; var h := [0.0190, 0.0175][i] * k as float
			var rg := func(p: Vector3, s: float) -> Array: return [p - a * w * s - n * h * 0.8 * s, p - a * w * s + n * h * 0.4 * s, p - a * w * 0.6 * s + n * h * s, p + a * w * 0.6 * s + n * h * s, p + a * w * s + n * h * 0.4 * s, p + a * w * s - n * h * 0.8 * s]
			b.form([rg.call(p0, 0.86), rg.call(p0.lerp(p1, 0.18), 1.0), rg.call(p0.lerp(p1, 0.80), 0.96), rg.call(p1, 0.78)], DISC, 0.0030); var f: Transform3D = b.face(p0.lerp(p1, 0.48) + n * h * 0.98, n, y); b.ext(b.rect(0, 0, w * 1.30, p0.distance_to(p1) * 0.52, 0.004), -0.002, 0.0040, IRON, 0.0018, f); b.cyl(p1 - a * w * 1.16, p1 + a * w * 1.16, h * 0.74, IRON, 14, 0.002)
		Xo.horn(b, [d * L * 0.84 + up + Y * 0.028 * k, d * L * 1.02 + up + Y * 0.036 * k, d * L * 1.20 + up + Y * 0.024 * k, d * L * 1.36 + up - Y * 0.001], [0.0170 * k, 0.0175 * k, 0.0115 * k, 0.0010], CLAW, 12, 0.80); b.blk(d * L * 0.82 + up + Y * 0.007, v(0.030 * k, 0.014, L * 0.30), K, 0.004, v(0, atan2(-d.x, -d.z), 0))
	b.pair([[0.020, y0 + 0.050, 0.036], [0.017, y0 + 0.044, 0.086], [0.022, y0 + 0.014, 0.036], [0.019, y0 + 0.012, 0.092]], DISC, 0.004); b.cyl(v(-0.022, y0 + 0.028, 0.086), v(0.022, y0 + 0.028, 0.086), 0.0140, IRON, 14, 0.002); Xo.horn(b, [v(0, y0 + 0.030, 0.082), v(0, y0 + 0.030, 0.112), v(0, y0 - 0.001, 0.148)], [0.0165, 0.0125, 0.0010], CLAW, 12, 0.80); b.blk(v(0, y0 + 0.007, 0.070), v(0.028, 0.014, 0.050), K, 0.004)

# ---------------------------------------------------------------- the head: glass from brow to chin under one long arch of plate

## The arch, lying down: [forward, half width, underside, top, squareness].
const ARCH := [[-0.398, 0.018, 0.022, 0.052, 2.1], [-0.382, 0.046, 0.006, 0.092, 2.1], [-0.325, 0.071, 0.034, 0.152, 2.2], [-0.235, 0.091, 0.082, 0.214, 2.2], [-0.135, 0.105, 0.108, 0.2540, 2.2], [-0.035, 0.113, 0.096, 0.2690, 2.2], [0.040, 0.106, 0.060, 0.2560, 2.2], [0.090, 0.080, 0.050, 0.216, 2.2], [0.130, 0.045, 0.060, 0.150, 2.1]]
## The face, standing: [height, half width, front, back, squareness].
const FACE := [[-0.108, 0.008, -0.166, -0.140, 2.0], [-0.090, 0.022, -0.184, -0.112, 2.1], [-0.050, 0.043, -0.200, -0.080, 2.2], [0.000, 0.066, -0.213, -0.050, 2.2], [0.050, 0.086, -0.219, -0.020, 2.2], [0.100, 0.101, -0.215, 0.010, 2.2], [0.150, 0.109, -0.200, 0.034, 2.2], [0.195, 0.106, -0.172, 0.044, 2.2], [0.232, 0.088, -0.126, 0.040, 2.1], [0.258, 0.056, -0.072, 0.024, 2.0], [0.2700, 0.022, -0.028, 0.010, 2.0]]
static func head(b) -> void:
	var Kt: GDScript = kit(); var Xo: GDScript = xeno(); var Q := soft(ARCH); var W := soft(FACE); var thin := func(P: Array, k: float) -> RefCounted: return soft(P.map(func(e: Array) -> Array: return [e[0], maxf(0.003, e[1] - k), e[2] + k, e[3] - k, e[4]]))
	b.body(thin.call(ARCH, 0.007), [-0.398, -0.390, -0.382, -0.352, -0.325, -0.280, -0.235, -0.185, -0.135, -0.085, -0.035, 0.010, 0.050, 0.075, 0.100, 0.120, 0.130], 28, PIT, LAST); b.body(thin.call(FACE, 0.004), [-0.108, -0.100, -0.090, -0.070, -0.050, -0.025, 0.0, 0.025, 0.050, 0.075, 0.100, 0.125, 0.150, 0.172, 0.195, 0.214, 0.232, 0.246, 0.258, 0.2700], 32, PIT)
	b.cyl(v(0, -0.050, 0.030), v(0, 0.090, 0.0), 0.050, PIT, 18); for j in 9: var a := j * TAU / 9.0; b.wire([v(cos(a) * 0.050, -0.056, 0.032 + sin(a) * 0.050), v(cos(a) * 0.060, 0.010, 0.014 + sin(a) * 0.060), v(cos(a) * 0.052, 0.080, sin(a) * 0.066)], [0.0095, 0.0070][j % 2], [K, IRON, DISC][j % 3], 8, 3)
	b.ball_(v(0, -0.0985, -0.166), 0.0165, A, 0.7, 14, 8)
	# the glass
	b.shell(W, [[0.012, -0.110, 0.110], [0.020, -0.146, 0.146], [0.040, -0.180, 0.180], [0.075, -0.206, 0.206], [0.115, -0.222, 0.222], [0.155, -0.230, 0.230], [0.186, -0.230, 0.230], [0.210, -0.216, 0.216], [0.228, -0.182, 0.182], [0.238, -0.130, 0.130]], 26, 0.0012, JET, 0.004, I, 0.002)
	b.shell(W, [[0.1180, -0.084, 0.084], [0.1200, -0.086, 0.086], [0.1218, -0.084, 0.084]], 14, 0.0016, Smith.mt("6a6a6a", 0.0, 0.3, 7), 0.001, I, 0.0002) # whose side it is on, deep in the glass
	# its frame: a chin that comes to a point, two sides back to the ears
	b.shell(W, [[-0.103, -0.36, 0.36], [-0.088, -0.36, 0.36], [-0.060, -0.355, 0.355], [-0.030, -0.345, 0.345, 0.006], [0.000, -0.345, 0.345, 0.008]], 26, 0.0075, A, 0.012, I, 0.0036)
	for g: float in GG:
		b.shell(W, [[0.0035, 0.090 * g, 0.345 * g], [0.016, 0.146 * g, 0.345 * g], [0.038, 0.190 * g, 0.348 * g], [0.074, 0.217 * g, 0.350 * g], [0.115, 0.233 * g, 0.355 * g], [0.155, 0.242 * g, 0.355 * g], [0.188, 0.242 * g, 0.355 * g], [0.213, 0.228 * g, 0.355 * g], [0.232, 0.193 * g, 0.355 * g], [0.2425, 0.136 * g, 0.355 * g]], 12, 0.0080, A, 0.013, I, 0.0040)
		var o := on(b, W, 0.170 * g, -0.052, 0.0076); b.ext([u(-0.012, 0.0065), u(0.010, 0.0085), u(0.013, -0.0030), u(-0.008, -0.0080)].map(func(p: Vector2) -> Vector2: return u(p.x * g, p.y)), -0.003, 0.0008, PIT, 0.0006, o); o = on(b, W, 0.235 * g, 0.020, 0.0080); b.ext(b.rect(0, 0, 0.022, 0.0090, 0.0030), -0.003, 0.0010, PIT, 0.0006, o); b.cap(on(b, W, 0.265 * g, -0.034, 0.0076).origin, W.out(0.265 * g, -0.034), 0.0044, D2); b.cap(on(b, W, 0.262 * g, 0.200, 0.0080).origin, W.out(0.262 * g, 0.200), 0.0040, D2); b.paint(b.rect(0, 0, 0.012, 0.005), C, on(b, W, 0.120 * g, -0.030, 0.0082))
		b.seams([on(b, W, 0.335 * g, 0.050, 0.0082).origin, on(b, W, 0.280 * g, 0.044, 0.0082).origin, on(b, W, 0.215 * g, 0.012, 0.0082).origin, on(b, W, 0.150 * g, -0.004, 0.0082).origin], W.out(0.25 * g, 0.03), 0.0022)
	# the arch: brow, crown in three strips, a tail in one
	b.shell(W, [[0.2425, -0.352, 0.352], [0.2500, -0.40, 0.40], [0.2580, -0.499, 0.499], [0.2645, -0.499, 0.499], [0.2690, -0.499, 0.499]], 26, 0.0080, A, 0.010, I, 0.0016)
	b.shell(Q, [[-0.030, 0.205, 0.795], [0.000, 0.208, 0.792], [0.024, 0.214, 0.786], [0.040, 0.222, 0.778]], 28, 0.0085, A, 0.013, LAST, 0.0040)
	b.shell(Q, [[-0.232, 0.420, 0.580], [-0.180, 0.424, 0.576], [-0.090, 0.426, 0.574], [-0.034, 0.426, 0.574]], 8, 0.0085, A2, 0.013, LAST, 0.0038); b.shell(Q, [[-0.390, 0.12, 0.88], [-0.378, 0.16, 0.84], [-0.330, 0.200, 0.800], [-0.280, 0.212, 0.788], [-0.236, 0.216, 0.784]], 24, 0.0075, A, 0.013, LAST, 0.0042)
	for g: float in GG:
		var e := func(a: float) -> float: return 0.5 + g * (0.5 - a)
		b.shell(Q, [[-0.232, e.call(0.216), e.call(0.414)], [-0.180, e.call(0.218), e.call(0.418)], [-0.090, e.call(0.210), e.call(0.420)], [-0.034, e.call(0.205), e.call(0.420)]], 12, 0.0072, A, 0.013, LAST, 0.0038)
		for p: Array in [[0.27, -0.050], [0.27, -0.212], [0.40, -0.050], [0.27, -0.256], [0.40, -0.360], [0.33, 0.070], [0.27, -0.016], [0.36, -0.016]]: b.cap(LAST * on(b, Q, e.call(p[0]), p[1], 0.0076).origin, LAST.basis * Q.out(e.call(p[0]), p[1]), 0.0042, D2)
		var pf: Transform3D = LAST * on(b, Q, e.call(0.335), -0.125, 0.0074); b.ext(b.rect(0, 0, 0.030, 0.046, 0.007), -0.002, 0.0030, A2, 0.0014, pf); b.sten(20, LAST * on(b, Q, e.call(0.345), 0.028, 0.0) * v(0, 0, 0.0078), LAST.basis * Q.out(e.call(0.345), 0.028), 0.036)
		b.seams(range(5).map(func(i: int) -> Vector3: return LAST * on(b, Q, e.call(lerpf(0.23, 0.46, i / 4.0)), lerpf(0.046, 0.018, i / 4.0), 0.0077).origin), LAST.basis * Q.out(e.call(0.33), 0.03), 0.0020)
	# under it: one fat hose from the tail to the neck, and thinner ones beside it
	var H := [v(0, 0.036, 0.374), v(0, 0.074, 0.318), v(0, 0.104, 0.240), v(0, 0.104, 0.160), v(0, 0.064, 0.094), v(0, -0.004, 0.066)]; var n := 21
	for i in n: var t := i / float(n - 1) * 5.0; var k := mini(int(t), 4); var p: Vector3 = b._cat(H[maxi(k - 1, 0)], H[k], H[k + 1], H[mini(k + 2, 5)], t - k); var p2: Vector3 = b._cat(H[maxi(k - 1, 0)], H[k], H[k + 1], H[mini(k + 2, 5)], minf(t - k + 0.05, 1.05)); b.hoop(p, (p2 - p).normalized(), lerpf(0.034, 0.056, smoothstep(0.0, 0.5, i / float(n))), 0.014, 0.0155, IRON if i % 2 else K, 16, 0.005)
	for g: float in GG:
		b.wire([v(g * 0.040, 0.050, 0.350), v(g * 0.062, 0.090, 0.260), v(g * 0.072, 0.090, 0.160), v(g * 0.074, 0.040, 0.090), v(g * 0.060, -0.040, 0.066)], 0.0100, IRON, 8, 4); b.wire([v(g * 0.092, 0.070, 0.090), v(g * 0.090, 0.010, 0.080), v(g * 0.070, -0.050, 0.050)], 0.0075, K, 8, 4)
		b.wire([v(g * 0.086, 0.030, 0.0), v(g * 0.078, -0.020, -0.030), v(g * 0.056, -0.050, -0.066)], 0.0072, DISC, 8, 4)
		var p := v(g * 0.106, 0.072, 0.030); b.cyl(p - X * g * 0.030, p + X * g * 0.004, 0.043, IRON, 28, 0.003); b.turn([[-0.008, 0.0500], [0.008, 0.0500], [0.016, 0.0430], [0.016, 0.0370], [0.013, 0.0350], [0.013, 0.0]], A, b.along(p, p + X * g), 32, 0.0026); b.hoop(p + X * g * 0.0128, X, 0.0340, 0.0022, 0.003, IRON, 30, 0.0004); b.sten(17, p + X * g * 0.0134, X * g, 0.030); for i in 3: var t := i * TAU / 3.0 + 0.5; b.cap(p + v(g * 0.013, sin(t) * 0.0255, cos(t) * 0.0255), X * g, 0.0032, D2)
