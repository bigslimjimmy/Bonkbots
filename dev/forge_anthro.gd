extends RefCounted
## Dev only: the Anthrobots, after the chassis sheet: a soldier's armour in big plain plates over dark works, in four sets that share one
## build. Each part is a cage of named points and plates cut from it. Metres, facing -z, +x is the robot's right. Limbs are modelled right.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const Smith := preload("res://dev/smith.gd")
const Kit := preload("res://dev/forge_bots.gd")
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A = Smith.A; static var A2 = Smith.A2; static var B = Smith.B; static var G = Smith.G; static var E = Smith.E; static var C = Smith.C
static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S; static var L = Smith.L
static var WORKS: Array = Smith.mt("2e3338", 0.35, 0.52)      # what shows between the plates
static var RIB: Array = Smith.mt("1d2024", 0.10, 0.66)
static var BLUE: Array = Smith.mt("2f6fb8", 0.55, 0.10)       # lenses
static var SKY: Array = Smith.mt("2f8fe0", 0.0, 0.4, 3)       # and the light in them
static var TEAL: Array = Smith.mt("2c6a78", 0.45, 0.12)
static var VIOLET: Array = Smith.mt("7a24e8", 0.0, 0.4, 3)
static var GLASS: Array = Smith.mt("5c5c5c", 0.2, 0.07, 7)   # a visor: the team's colour, glowing dimly
static var GLARE: Array = Smith.mt("b8b8b8", 0.0, 0.3, 7)
static var RED: Array = Smith.mt("a83a30", 0.0, 0.42)         # hoses
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)

## Named points of the right half. f("a1 a2 b2 b1|~a1 a1 b1 ~b1") makes facets of them; ~ is the same point on the left.
class Cage:
	var V := []; var id := {}
	func _init(d: Dictionary) -> void: add(d)
	func add(d: Dictionary) -> void:
		for k: String in d: var p: Array = d[k]; id[k] = V.size(); V.append(Vector3(p[0], p[1], p[2]))
	func f(s: String) -> Array:
		var o := []
		for q in s.split("|"): var l := []; for k in q.strip_edges().split(" ", false): l.append(~int(id[k.substr(1)]) if k.begins_with("~") else int(id[k])); if k == q.strip_edges().split(" ", false)[-1]: o.append(l)
		return o
	## The same, with the left half added to whatever isn't on both sides already.
	func both(s: String) -> Array:
		var o := []
		for l: Array in f(s): o.append(l); var k := l.map(func(i: int) -> int: return i if absf(V[i if i >= 0 else ~i].x) < 1e-5 else ~i); var a := l.duplicate(); a.sort(); var c := k.duplicate(); c.sort(); if a != c: o.append(k)
		return o
	func at(s: String, x := 0.0, y := 0.0, lift := 0.0, mid := Vector3.ZERO) -> Transform3D: return Smith.spot(V, f(s)[0], x, y, lift, mid)

## How much each set rounds its plates over: [rounds, how much of the corners stays].
const SOFT := {"base": [0, 0.35], "scout": [0, 0.35], "stealth": [1, 0.55], "proto": [0, 0.35]}

# ---------------------------------------------------------------- small things that turn up everywhere

## A round lens in a dark ring, lit from inside.
static func lens(b, f: Transform3D, r: float, m: Array = BLUE, glow: Array = SKY, rim: Array = D) -> void:
	var z := f.basis.z; b.hoop(f.origin + z * r * 0.10, z, r * 1.30, r * 0.34, r * 0.62, rim, 22, r * 0.10); b.hoop(f.origin + z * r * 0.20, z, r * 1.02, r * 0.12, r * 0.54, D2, 20, 0.0)
	b.ball_(f.origin - z * r * 0.10, r * 0.92, m, 1.0, 16, 8); b.ext(ring(r * 0.40, 12), r * 0.55, r * 0.775, glow, 0.0, f); b.ext(ring(r * 0.15, 8), r * 0.60, r * 0.815, Smith.mt("0a0e14", 0.3, 0.1), 0.0, f)
static func ring(r: float, k: int, sq := 1.0) -> Array: return range(k).map(func(i: int) -> Vector2: return u(cos(i * TAU / k) * r, sin(i * TAU / k) * r * sq))
## A square window in a frame.
static func pane(b, f: Transform3D, w: float, h: float, m: Array = TEAL, rim: Array = A2) -> void:
	b.ext(b.rect(0, 0, w + 0.014, h + 0.014, 0.008), -0.004, 0.0060, rim, 0.0020, f, 0.94); b.ext(b.rect(0, 0, w + 0.004, h + 0.004, 0.005), 0.0, 0.0068, D, 0.0008, f); b.ext(b.rect(0, 0, w, h, 0.004), 0.0, 0.0078, m, 0.0010, f)
	b.ext([u(-w * 0.36, h * 0.10), u(-w * 0.12, h * 0.10), u(w * 0.10, h * 0.34), u(-w * 0.36, h * 0.34)], 0.0074, 0.0082, SKY, 0.0, f)
## Two screws and a short line, for scale.
static func marks(b, f: Transform3D, w: float) -> void: for g: float in GG: b.cap(f * v(g * w, 0, 0), f.basis.z, 0.0036, D2)
## Dark ring joint seen from the side, set into the body: rings inside rings.
static func socket(b, p: Vector3, r: float, glow := false) -> void:
	b.hoop(p + X * 0.004, X, r, r * 0.17, 0.034, WORKS, 34, 0.005); b.hoop(p - X * 0.004, X, r * 0.83, r * 0.13, 0.034, RIB, 32, 0.004); b.hoop(p - X * 0.012, X, r * 0.70, r * 0.12, 0.034, D2, 30, 0.003)
	if glow: b.hoop(p - X * 0.010, X, r * 0.58, r * 0.06, 0.032, VIOLET, 28, 0.0)
	b.cyl(p - X * 0.050, p - X * 0.010, r * 0.56, RIB, 26, 0.003); for i in 8: var a := i * TAU / 8 + 0.39; b.cap(p + v(0.021, sin(a) * r * 0.915, cos(a) * r * 0.915), X, 0.0046, D2)

# ---------------------------------------------------------------- torso

static func chest() -> Cage: return Cage.new({
	a1 = [0.050, 0.446, -0.122], a2 = [0.112, 0.440, -0.108], a3 = [0.160, 0.404, -0.092],
	b1 = [0.060, 0.352, -0.180], b2 = [0.142, 0.348, -0.142], b3 = [0.190, 0.322, -0.090],
	c1 = [0.056, 0.286, -0.176], c2 = [0.098, 0.240, -0.152], c3 = [0.176, 0.258, -0.098], c4 = [0.206, 0.258, -0.030], c5 = [0.200, 0.258, 0.045], c6 = [0.150, 0.250, 0.098],
	e2 = [0.100, 0.166, -0.120], e3 = [0.158, 0.180, -0.082], e4 = [0.180, 0.186, -0.022], e5 = [0.174, 0.186, 0.045], e6 = [0.130, 0.180, 0.084],
	u4 = [0.206, 0.304, -0.034], u5 = [0.202, 0.304, 0.045], u6 = [0.186, 0.330, 0.084],
	f1 = [0.060, 0.452, 0.108], f2 = [0.128, 0.436, 0.092], f3 = [0.168, 0.410, 0.070], g1 = [0.068, 0.330, 0.128], g2 = [0.150, 0.330, 0.110], h1 = [0.062, 0.240, 0.116], i1 = [0.055, 0.172, 0.098],
	n1 = [0.038, 0.500, -0.108], n2 = [0.050, 0.454, -0.140], n3 = [0.074, 0.500, -0.080], n4 = [0.092, 0.456, -0.112],
	s1 = [0.070, 0.436, -0.142], s2 = [0.138, 0.420, -0.118], s3 = [0.072, 0.500, -0.088], s4 = [0.158, 0.476, -0.078], s5 = [0.074, 0.522, -0.010], s6 = [0.172, 0.500, -0.006], s7 = [0.074, 0.506, 0.066], s8 = [0.164, 0.480, 0.064], s9 = [0.070, 0.440, 0.126], s0 = [0.140, 0.424, 0.104]})
const FRONT := "~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2|~b1 b1 c1 ~c1|b1 b2 c2 c1|b2 b3 c3 c2"
const SIDE := "c3 c4 u4 b3|c4 c5 u5 u4|c5 c6 g2 u6 u5"
const LOW := "c2 c3 e3 e2|c3 c4 e4 e3|c4 c5 e5 e4|c5 c6 e6 e5"
const BACK := "~f1 f1 g1 ~g1|f1 f2 g2 g1|f2 f3 u6 g2"
const BACK2 := "~g1 g1 h1 ~h1|g1 g2 c6 h1"
const BACK3 := "~h1 h1 i1 ~i1|h1 c6 e6 i1"
const STRAP := "s1 s2 s4 s3|s3 s4 s6 s5|s5 s6 s8 s7|s7 s8 s0 s9"

static func collar(b, m: Array, y0: float, y1: float, tilt := 0.22, k := 1.0) -> void:
	var o := func(s: float, y: float) -> Array: return [u(0.040, -0.094), u(0.074, -0.066), u(0.078, 0.040), u(0.046, 0.078), u(-0.046, 0.078), u(-0.078, 0.040), u(-0.074, -0.066), u(-0.040, -0.094)].map(func(p: Vector2) -> Vector3: return v(p.x * s * k, y + (p.y * s) * tilt, p.y * s * k))
	b.form([o.call(1.18, y0), o.call(1.05, y1 - 0.012), o.call(0.99, y1), o.call(0.80, y1), o.call(0.76, y0)], m, 0.004, I, [null, null]); for i in 3: b.form([o.call(0.80, y1 - 0.016 - i * 0.017), o.call(0.70, y1 - 0.019 - i * 0.017), o.call(0.70, y1 - 0.027 - i * 0.017), o.call(0.80, y1 - 0.029 - i * 0.017)], RIB if i % 2 else D2, 0.002, I, [null, null])
## Belly: plates one above the other, a chevron each, with narrower ones beside them.
static func belly(b, m: Array, m2: Array, sub := 0) -> void:
	var R := [[0.278, 0.232, 0.202, 0.044, 0.070, 0.058, -0.160, -0.150, -0.140], [0.196, 0.164, 0.136, 0.060, 0.072, 0.054, -0.140, -0.134, -0.126], [0.130, 0.098, 0.070, 0.056, 0.066, 0.048, -0.126, -0.120, -0.112], [0.064, 0.034, 0.000, 0.050, 0.058, 0.042, -0.112, -0.106, -0.099]]
	for r: Array in R:
		var c := Cage.new({p0 = [r[3], r[0], r[6]], p1 = [r[4], r[1], r[7]], p2 = [r[5], r[2], r[8]]}); b.slab(c.V, c.f("~p0 p0 p1 ~p1|~p1 p1 p2 ~p2"), m, 0.0015, 0.014, 0.0035, 0.004, sub)
		if r[0] > 0.2: continue
		var s := Cage.new({p0 = [r[3] + 0.010, r[0] - 0.004, r[6] + 0.008], p1 = [r[4] + 0.010, r[1], r[7] + 0.010], p2 = [r[5] + 0.012, r[2] + 0.004, r[8] + 0.010], q0 = [r[3] + 0.052, r[0] - 0.014, r[6] + 0.050], q1 = [r[4] + 0.042, r[1] - 0.006, r[7] + 0.056], q2 = [r[5] + 0.054, r[2] + 0.010, r[8] + 0.056]}); b.slabs(s.V, s.f("p0 q0 q1 p1|p1 q1 q2 p2"), m2, 0.0015, 0.012, 0.003, 0.0, sub)
static func core(b, m: Array = RIB) -> void:
	var Q := soft([[-0.070, 0.070, -0.066, 0.066, 2.4], [-0.020, 0.088, -0.078, 0.076, 2.5], [0.060, 0.096, -0.090, 0.082, 2.5], [0.150, 0.116, -0.106, 0.090, 2.6], [0.240, 0.150, -0.130, 0.104, 2.7], [0.340, 0.172, -0.150, 0.114, 2.8], [0.420, 0.150, -0.112, 0.098, 2.7], [0.470, 0.110, -0.086, 0.084, 2.5], [0.490, 0.070, -0.050, 0.050, 2.3]])
	b.body(Q, [-0.070, -0.045, -0.020, 0.02, 0.060, 0.105, 0.150, 0.195, 0.240, 0.290, 0.340, 0.385, 0.420, 0.450, 0.470, 0.490], 30, m)
	for i in 5: var y := -0.046 + i * 0.024; b.shell(Q, [[y, -0.5, 0.5], [y + 0.004, -0.5, 0.5], [y + 0.012, -0.5, 0.5], [y + 0.016, -0.5, 0.5]], 26, 0.006, WORKS if i % 2 else K, 0.005, I, 0.002)
static func pack(b, m: Array, m2: Array) -> void:
	b.octs([[0.232, 0.076, 0.104, 0.176, 0.020, 0.014], [0.250, 0.094, 0.100, 0.196, 0.022, 0.018], [0.440, 0.094, 0.090, 0.192, 0.022, 0.020], [0.470, 0.076, 0.086, 0.160, 0.020, 0.018]], m, 0.006); Kit.port(b, b.face(v(0, 0.390, 0.1935), v(0, 0.02, 1)), 0.110, 0.060, m2, 4); Kit.hatch(b, b.face(v(0, 0.292, 0.1960), Z), b.rect(0, 0, 0.120, 0.072, 0.014), 0.006, m2, [0, 2, 4, 6]); b.sten(1, v(0, 0.300, 0.2024), Z, 0.080)
	for g: float in GG: b.cyl(v(g * 0.116, 0.262, 0.146), v(g * 0.116, 0.412, 0.140), 0.026, WORKS, 20, 0.006); for i in 3: b.hoop(v(g * 0.116, 0.290 + i * 0.046, 0.1445 - i * 0.0018), Y, 0.0290, 0.006, 0.010, D2, 20, 0.002)
	for g: float in GG: for i in 4: b.blk(v(g * 0.050, 0.476 + 0.004 * (i % 2), 0.104 + i * 0.016), v(0.054, 0.014, 0.0095), WORKS if i % 2 else D2, 0.003)
	b.loop_(v(0, 0.466, 0.122), Y, 0.060, 0.030, 0.0050, D)

static func torso(q: Dictionary, s: String) -> RefCounted:
	if s == "proto": return torso_proto(q)
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); core(b); var c := chest(); var y: float = q.aim
	for g: float in GG: b.hull([v(g * 0.10, y - 0.055, -0.060), v(g * 0.10, y + 0.045, -0.050), v(g * 0.10, y - 0.055, 0.060), v(g * 0.10, y + 0.045, 0.050), v(g * 0.170, y - 0.070, -0.070), v(g * 0.170, y + 0.050, -0.055), v(g * 0.170, y - 0.070, 0.070), v(g * 0.170, y + 0.050, 0.055)], WORKS, 0.006)
	var so = Smith.new(); socket(so, v(0.172, y - 0.004, 0), 0.096); b.merge(so); b.merge(so.mirrored())
	if s == "stealth": # two breast plates that meet in the middle
		c.add({m1 = [0, 0.448, -0.124], m2 = [0, 0.350, -0.190], m3 = [0, 0.288, -0.182]}); b.slabs(c.V, c.f("m1 a1 b1 m2|a1 a2 b2 b1|a2 a3 b3 b2|m2 b1 c1 m3|b1 b2 c2 c1|b2 b3 c3 c2"), A, 0.0016, 0.022, 0.0050, 0.004, sub, hold)
	else: b.slab(c.V, c.both(FRONT), A, 0.0025, 0.022, 0.0060, 0.004)
	b.slabs(c.V, c.f(SIDE), A2, 0.0025, 0.016, 0.005, 0.0, sub, hold); b.slabs(c.V, c.f(LOW), A, 0.0025, 0.018, 0.0055, 0.003, sub, hold)
	b.slab(c.V, c.both(BACK), A, 0.0025, 0.018, 0.005, 0.0, sub, hold); b.slab(c.V, c.both(BACK2), A2, 0.0025, 0.018, 0.005, 0.0, sub, hold); b.slab(c.V, c.both(BACK3), A, 0.0025, 0.018, 0.005, 0.0, sub, hold)
	var tr: Array = B if s == "base" else A; b.slabs(c.V, c.f(STRAP), tr, 0.0020, 0.030, 0.0065, 0.014, sub, hold); b.slab(c.V, c.both("~n1 n1 n2 ~n2|n1 n3 n4 n2"), tr, 0.0, 0.016, 0.005, 0.006, sub, hold)
	collar(b, tr, 0.448, 0.524, 0.26); stalk(b, 0.470, NECK); belly(b, A if s == "base" else B, A2 if s == "base" else WORKS, sub); pack(b, tr, A2 if s != "stealth" else B)
	var side_ := func(p_: String, g: float) -> String: return " ".join(Array(p_.split(" ")).map(func(k: String) -> String: return k if g > 0 else "~" + k))
	for g: float in GG:
		var ff: Callable = side_.bind(g); var o: Transform3D
		if s == "base":
			pane(b, c.at(ff.call("s1 s2 s4 s3"), 0.0, -0.30, 0.0145), 0.036, 0.022, BLUE, D); o = c.at(ff.call("b1 b2 a2 a1"), 0.52 * g, 0.30, 0.0045); b.hoop(o.origin, o.basis.z, 0.0125, 0.0035, 0.0030, D2, 18, 0.0008); b.cap(o.origin, o.basis.z, 0.0048, D)
			o = c.at(ff.call("c2 c3 b3 b2"), 0.30, 0.10, 0.0045); marks(b, o, 0.018)
		if s == "scout": # one square camera, one round one, two feelers of light on the flank
			o = c.at(ff.call("b1 b2 a2 a1"), 0.20 * g, -0.35, 0.0045); pane(b, o, 0.046, 0.044, TEAL, A2)
			if g < 0: lens(b, o * Transform3D(Basis(), v(0, 0, 0.004)), 0.0165)
			lens(b, c.at(ff.call("c2 c3 b3 b2"), 0.10, -0.72, 0.0035), 0.0150, TEAL); lens(b, c.at(ff.call("e2 e3 c3 c2"), 0.45, 0.10, 0.0035), 0.0170, BLUE); marks(b, c.at(ff.call("c2 c3 b3 b2"), 0.2, 0.35, 0.0045), 0.014)
			b.ext(b.rect(0, 0, 0.040, 0.030, 0.006), -0.004, 0.010, A2, 0.004, c.at(ff.call("s1 s2 s4 s3"), 0.0, -0.25, 0.0145))
		if s in ["base", "scout"]: o = c.at(ff.call("e2 e3 c3 c2"), 0.05 if s == "base" else -0.55, 0.0, 0.0035); Kit.hatch(b, o, b.rect(0, 0, 0.042 if s == "base" else 0.022, 0.040, 0.007), 0.004, A2, [0, 4]); b.paint(b.rect(0, 0, 0.020 if s == "base" else 0.010, 0.010), C, o, 0.0046); b.vents(c.at(ff.call("e4 e5 c5 c4"), 0, 0, 0.0035), 0.050, 0.036, 3)
		if s == "stealth": o = c.at(ff.call("e2 e3 c3 c2"), 0.35, 0.0, 0.0010); b.paint(b.rect(0, 0, 0.022, 0.006), C, o, 0.0006)
	if s == "base": var o2 := c.at("~b1 b1 a1 ~a1", 0, -0.45, 0.0046); b.sten(4, o2.origin, o2.basis.z, 0.070); o2 = c.at("~c1 c1 b1 ~b1", 0, 0.1, 0.0046); marks(b, o2, 0.044)
	if s == "scout":
		var o3 := c.at("~b1 b1 a1 ~a1", 0, -0.30, 0.0046); Kit.port(b, o3, 0.036, 0.024, A2, 3, 0.004); o3 = c.at("~c1 c1 b1 ~b1", 0, 0.55, 0.0046); Kit.port(b, o3, 0.040, 0.010, A2, 0, 0.002); b.sten(17, o3 * v(0, -0.018, 0), o3.basis.z, 0.050)
		# a dish on one shoulder, a sheet of cells on the other
		b.cyl(v(0.118, 0.500, 0.040), v(0.142, 0.556, 0.052), 0.0060, D2, 12); var df: Transform3D = b.along(v(0.142, 0.562, 0.048), v(0.142, 0.562, 0.048) + v(0.35, 0.42, -0.84)); b.turn([[-0.008, 0.0], [-0.006, 0.014], [0.010, 0.040], [0.020, 0.052], [0.022, 0.050], [0.012, 0.038], [0.001, 0.014], [0.0, 0.0]], A2, df, 26, 0.0008); b.cyl(df * v(0, 0, 0), df * v(0, 0.030, 0), 0.0026, D2, 8); b.ball_(df * v(0, 0.032, 0), 0.0064, D2, 1.0, 10, 6)
		b.cyl(v(-0.120, 0.500, 0.040), v(-0.140, 0.548, 0.052), 0.0060, D2, 12); var pf: Transform3D = b.face(v(-0.146, 0.574, 0.042), v(-0.22, 0.45, -1)); b.ext(b.rect(0, 0, 0.098, 0.060, 0.010), -0.012, 0.002, D, 0.004, pf); b.solar(pf * b.at(v(0, 0, 0.001)), 0.078, 0.042, 5, 3)
	return b

## Prototype: a cage of struts round a core that shows. The struts meet at a six-sided window.
static func beam(b, P: Array, hw: Variant, t: float, m: Array, mid := v(0, 0.33, 0.0), bev := 0.005) -> void:
	var R := []
	for i in P.size():
		var d: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var n: Vector3 = P[i] - v(mid.x, lerpf(mid.y, P[i].y, 0.6), mid.z); n = (n - d * n.dot(d)).normalized(); var a := d.cross(n); var w: float = hw[i] if hw is Array else hw
		R.append([P[i] - a * w - n * t * 0.8, P[i] - a * w + n * t * 0.45, P[i] - a * w * 0.62 + n * t, P[i] + a * w * 0.62 + n * t, P[i] + a * w + n * t * 0.45, P[i] + a * w - n * t * 0.8])
	b.form(R, m, bev)
static func torso_proto(q: Dictionary) -> RefCounted:
	var b = Smith.new(); core(b, WORKS); var y: float = q.aim; var so = Smith.new(); socket(so, v(0.176, y - 0.004, 0), 0.100, true); b.merge(so); b.merge(so.mirrored())
	var hx := v(0, 0.330, -0.186); var hf := Transform3D(Basis(v(-1, 0, 0), Y, F), hx)
	var hex := func(r: float, z: float) -> Array: return Kit.hexa(r).map(func(p: Vector2) -> Vector3: return v(p.x, p.y, z))
	b.form([hex.call(0.090, -0.036), hex.call(0.088, 0.008), hex.call(0.078, 0.018), hex.call(0.058, 0.018), hex.call(0.052, 0.002)], A, 0.0045, hf, [null, null]); b.ext(Kit.hexa(0.054), -0.010, 0.0036, VIOLET, 0.0, hf); b.ext(Kit.hexa(0.034), 0.0, 0.0050, Smith.mt("a060ff", 0.0, 0.3, 3), 0.0, hf); b.ext(Kit.hexa(0.017), 0.0, 0.0062, Smith.mt("d8a8ff", 0.0, 0.3, 3), 0.0, hf)
	for i in 6: var a := i * TAU / 6; b.cap(hf * v(cos(a) * 0.0690, sin(a) * 0.0690, 0.018), F, 0.0048, D2)
	for g: float in GG:
		beam(b, [v(g * 0.056, 0.372, -0.184), v(g * 0.098, 0.424, -0.152), v(g * 0.120, 0.476, -0.092), v(g * 0.122, 0.506, -0.010), v(g * 0.118, 0.486, 0.070), v(g * 0.110, 0.420, 0.112)], [0.027, 0.030, 0.035, 0.040, 0.038, 0.032], 0.024, A) # over the shoulder
		beam(b, [v(g * 0.074, 0.330, -0.186), v(g * 0.126, 0.330, -0.164), v(g * 0.176, 0.318, -0.110), v(g * 0.206, 0.292, -0.030), v(g * 0.200, 0.292, 0.050), v(g * 0.150, 0.310, 0.112)], [0.025, 0.028, 0.033, 0.035, 0.034, 0.030], 0.023, A) # round under the arm
		beam(b, [v(g * 0.050, 0.288, -0.182), v(g * 0.084, 0.236, -0.156), v(g * 0.142, 0.196, -0.110), v(g * 0.180, 0.196, -0.030), v(g * 0.170, 0.204, 0.050)], [0.026, 0.030, 0.034, 0.036, 0.032], 0.022, A) # and round the ribs
		beam(b, [v(g * 0.140, 0.312, -0.146), v(g * 0.150, 0.252, -0.120), v(g * 0.152, 0.206, -0.106)], 0.019, 0.018, A2); beam(b, [v(g * 0.118, 0.446, -0.126), v(g * 0.150, 0.400, -0.128), v(g * 0.166, 0.336, -0.118)], 0.018, 0.018, A2)
		b.ext([u(-0.026, -0.020), u(0.022, -0.026), u(0.030, 0.012), u(-0.012, 0.026)].map(func(p: Vector2) -> Vector2: return u(p.x * g, p.y)), 0.0, 0.010, A2, 0.004, b.face(v(g * 0.112, 0.278, -0.148), v(g * 0.45, -0.1, -1))); b.ext(b.rect(0, 0, 0.044, 0.026, 0.006), 0.0, 0.012, D, 0.003, b.face(v(g * 0.108, 0.392, -0.146), v(g * 0.55, 0.25, -1)))
		b.wire([v(g * 0.126, 0.446, -0.118), v(g * 0.158, 0.452, -0.106), v(g * 0.186, 0.476, -0.060), v(g * 0.196, 0.482, 0.0), v(g * 0.186, 0.462, 0.066), v(g * 0.150, 0.410, 0.110)], 0.0115, RED, 7, 4); b.cyl(v(g * 0.122, 0.440, -0.118), v(g * 0.140, 0.452, -0.114), 0.0165, D2, 16, 0.003) # hoses
		b.wire([v(g * 0.048, 0.214, -0.150), v(g * 0.066, 0.172, -0.150), v(g * 0.124, 0.146, -0.120), v(g * 0.180, 0.154, -0.050), v(g * 0.202, 0.200, 0.030), v(g * 0.186, 0.250, 0.080), v(g * 0.120, 0.262, 0.112)], 0.0130, RED, 7, 4); b.cyl(v(g * 0.046, 0.226, -0.150), v(g * 0.050, 0.200, -0.152), 0.0185, D2, 16, 0.003)
		b.wire([v(g * 0.080, 0.150, -0.104), v(g * 0.120, 0.100, -0.090), v(g * 0.126, 0.040, -0.050), v(g * 0.100, 0.000, -0.030)], 0.0085, K, 7, 4); b.wire([v(g * 0.186, 0.300, 0.070), v(g * 0.176, 0.230, 0.090), v(g * 0.120, 0.160, 0.096), v(g * 0.080, 0.090, 0.080)], 0.0100, RED, 7, 4)
	beam(b, [v(-0.052, 0.284, -0.182), v(0, 0.276, -0.186), v(0.052, 0.284, -0.182)], 0.016, 0.018, A); beam(b, [v(-0.060, 0.226, -0.150), v(0, 0.222, -0.156), v(0.060, 0.226, -0.150)], 0.015, 0.015, A); beam(b, [v(-0.100, 0.440, -0.136), v(0, 0.436, -0.148), v(0.100, 0.440, -0.136)], 0.020, 0.018, A)
	collar(b, A, 0.446, 0.530, 0.26); stalk(b, 0.470, NECK + 0.008); b.hoop(v(0, 0.533, 0.006), Y, 0.064, 0.008, 0.007, VIOLET, 28, 0.0); belly(b, WORKS, D2)
	pack(b, A2, WORKS)
	return b

# ---------------------------------------------------------------- pelvis: turns with the hips, the legs hang from it

static func pelvis(q: Dictionary, s: String) -> RefCounted:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); var w: float = q.hipw
	b.octs([[-0.100, 0.034, -0.050, 0.050, 0.014, 0.014], [-0.060, 0.050, -0.078, 0.074, 0.018, 0.018], [0.020, 0.084, -0.090, 0.086, 0.024, 0.024], [0.062, 0.094, -0.086, 0.084, 0.026, 0.026]], RIB, 0.004)
	var c := Cage.new({a1 = [0.054, 0.036, -0.122], a2 = [0.060, -0.030, -0.128], a3 = [0.044, -0.108, -0.092], a4 = [0.036, -0.128, -0.040], b1 = [0.082, 0.028, -0.080], b2 = [0.080, -0.040, -0.076], b3 = [0.056, -0.108, -0.050],
		h1 = [0.056, 0.076, -0.112], h2 = [0.062, 0.030, -0.120], h3 = [0.128, 0.088, -0.078], h4 = [0.112, 0.036, -0.092], h5 = [0.152, 0.092, 0.000], h6 = [0.142, 0.052, 0.000], h7 = [0.128, 0.086, 0.078], h8 = [0.114, 0.040, 0.088], h9 = [0.054, 0.076, 0.108], h0 = [0.060, 0.026, 0.114],
		r1 = [0.052, 0.030, 0.114], r2 = [0.056, -0.040, 0.112], r3 = [0.034, -0.118, 0.056], r4 = [0.080, 0.022, 0.082], r5 = [0.072, -0.040, 0.076]})
	b.slab(c.V, c.f("~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3|~a1 ~b1 ~b2 ~a2|~a2 ~b2 ~b3 ~a3"), B if s == "base" else A, 0.0, 0.016, 0.006, 0.0, sub, hold, v(0, -0.03, 0)); b.slab(c.V, c.f("~r1 r1 r2 ~r2|~r2 r2 r3 ~r3|r1 r4 r5 r2|~r1 ~r4 ~r5 ~r2"), A, 0.0, 0.014, 0.005, 0.0, sub, hold, v(0, -0.02, 0))
	b.slabs(c.V, c.f("h1 h2 h4 h3|h3 h4 h6 h5|h5 h6 h8 h7|h7 h8 h0 h9"), A, 0.0020, 0.016, 0.006, 0.004, sub, hold, v(0, 0.06, 0))
	b.form([v(0, 0.030, 0), v(0, 0.036, 0), v(0, 0.076, 0), v(0, 0.082, 0)].map(func(p: Vector3) -> Array: var k := 0.92 if p.y in [0.030, 0.082] else 1.0; return [u(0.050, -0.106), u(0.112, -0.074), u(0.126, 0.0), u(0.112, 0.074), u(0.050, 0.100), u(-0.050, 0.100), u(-0.112, 0.074), u(-0.126, 0.0), u(-0.112, -0.074), u(-0.050, -0.106)].map(func(r: Vector2) -> Vector3: return v(r.x * k, p.y, r.y * k))), WORKS, 0.003, I, [null, null])
	b.ext(b.rect(0, 0, 0.056, 0.030, 0.006), 0.0, 0.012, D2, 0.003, b.face(v(0, 0.056, -0.108), F)); b.paint(b.rect(0, 0, 0.030, 0.012), C, b.face(v(0, 0.056, -0.1206), F))
	for g: float in GG: # the works between the pelvis and the thigh
		b.cyl(v(g * 0.060, 0, 0), v(g * (w - 0.026), 0, 0), 0.052, WORKS, 24, 0.004); b.hoop(v(g * (w - 0.040), 0, 0), X, 0.062, 0.016, 0.022, D2, 26, 0.004)
		for i in 5: var a := -0.62 + i * 0.31; b.wire([v(g * 0.068, 0.034, a * 0.110), v(g * 0.094, -0.004, a * 0.128), v(g * 0.088, -0.056, a * 0.104), v(g * 0.066, -0.092, a * 0.066)], 0.0092, RIB if i % 2 else K, 7, 4)
	var o := c.at("~a2 a2 a1 ~a1", 0, 0.1, 0.0006, v(0, 0, 0)); if s != "stealth": marks(b, o, 0.034)
	if s != "stealth": b.seam(c.V[c.id.a2] * v(-0.86, 1, 1) + F * 0.0006, c.V[c.id.a2] * v(0.86, 1, 1) + F * 0.0006, F, 0.0024)
	return b

# ---------------------------------------------------------------- arms

## The plate over the shoulder joint. It hangs from the chest and gives way to the arm, and does not turn with it.
static func pad(_q: Dictionary, s: String) -> RefCounted:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]; var b = Smith.new()
	var c := Cage.new({t0 = [-0.030, 0.096, -0.040], t1 = [0.036, 0.100, -0.042], t2 = [0.036, 0.100, 0.042], t3 = [-0.030, 0.096, 0.040], u0 = [-0.040, 0.056, -0.088], u1 = [0.062, 0.064, -0.086], u2 = [0.104, 0.050, -0.046], u3 = [0.104, 0.050, 0.046], u4 = [0.062, 0.064, 0.086], u5 = [-0.040, 0.056, 0.088],
		b0 = [-0.022, -0.030, -0.100], b1 = [0.072, -0.076, -0.100], b2 = [0.128, -0.086, -0.056], b3 = [0.128, -0.086, 0.056], b4 = [0.072, -0.076, 0.100], b5 = [-0.022, -0.030, 0.100]})
	b.slab(c.V, c.f("t0 t1 t2 t3|t0 t1 u1 u0|t1 u2 u1|t1 t2 u3 u2|t2 u4 u3|t2 t3 u5 u4|u0 u1 b1 b0|u1 u2 b2 b1|u2 u3 b3 b2|u3 u4 b4 b3|u4 u5 b5 b4"), A, 0.0, 0.014, 0.0070, 0.0, maxi(sub, 2), minf(hold, 0.42), v(0.03, -0.02, 0))
	var o := c.at("b2 b3 u3 u2", 0, 0.1, 0.0004, v(0, 0, 0))
	match s:
		"base": Kit.hatch(b, o, b.rect(0, 0.002, 0.062, 0.076, 0.010), 0.0040, A2, []); b.paint(b.rect(0, 0.020, 0.034, 0.016), C, o, 0.0046); b.sten(16, o * v(0, -0.016, 0.004), o.basis.z, 0.052)
		"scout": lens(b, o * Transform3D(Basis(), v(0, 0.022, 0.004)), 0.0310); b.hoop(o * v(0, 0.022, 0.001), o.basis.z, 0.0450, 0.006, 0.008, A2, 30, 0.002); b.paint(b.rect(0, -0.044, 0.034, 0.012), C, o, 0.0006)
		"stealth": b.paint(b.rect(0, -0.060, 0.040, 0.005), C, c.at("b2 b3 u3 u2", 0, 0.1, -0.0055, v(0, 0, 0)), 0.0006)
		"proto":
			Kit.knob(b, o * v(0, 0.026, -0.001), o.basis.z, 0.030, 0.012, D2, WORKS); b.hoop(o * v(0, 0.026, 0.002), o.basis.z, 0.0360, 0.004, 0.006, A2, 28, 0.001); b.sten(14, o * v(0, -0.026, 0), o.basis.z, 0.064); b.paint(b.rect(0, -0.052, 0.050, 0.010), C, o, 0.0006); o = c.at("b0 b1 u1 u0", 0.1, 0.2, 0.0004); marks(b, o, 0.030)
			b.wire([v(0.040, 0.060, 0.088), v(0.030, 0.050, 0.126), v(0.010, -0.020, 0.138), v(0.006, -0.080, 0.104), v(0.0, -0.070, 0.040)], 0.0110, RED, 7, 4); b.wire([v(0.066, 0.040, 0.092), v(0.060, 0.020, 0.122), v(0.036, -0.050, 0.120), v(0.010, -0.066, 0.050)], 0.0085, RED, 7, 4)
	if s != "stealth": o = c.at("b0 b1 u1 u0", 0.72, 0.5, 0.0004); b.cap(o.origin, o.basis.z, 0.0060, D2); o = c.at("b1 b2 u2 u1", 0.0, -0.72, 0.0004); marks(b, o, 0.010)
	return b
static func armu(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var l: float = q.armu
	b.cyl(v(-0.060, 0, 0), v(0.030, 0, 0), 0.050, RIB, 26, 0.004); for i in 3: b.hoop(v(-0.054 + i * 0.020, 0, 0), X, 0.062 + i * 0.004, 0.014, 0.013, [D2, RIB, WORKS][i], 28, 0.004)
	b.ball_(Vector3.ZERO, 0.054, RIB, 1.0, 22, 11); b.cyl(v(0.004, -0.02, 0), v(0.002, -l, 0), 0.040, RIB, 20, 0.0); for i in 3: b.hoop(v(0.002, -0.232 - i * 0.014, 0), Y, 0.0445 - i * 0.001, 0.010, 0.0095, K, 22, 0.003)
	# the arm under it: a box with a lighter plate in front
	if s == "stealth":
		var sl := soft([[-0.236, 0.038, -0.046, 0.044, 2.6, 0.004], [-0.200, 0.048, -0.056, 0.054, 2.8, 0.004], [-0.130, 0.050, -0.058, 0.056, 2.8, 0.004], [-0.084, 0.044, -0.050, 0.048, 2.6, 0.004]]); b.shell(sl, [[-0.224, -0.5, 0.5], [-0.210, -0.5, 0.5], [-0.150, -0.5, 0.5], [-0.100, -0.5, 0.5], [-0.090, -0.5, 0.5]], 28, 0.004, A, 0.010, I, 0.004); elbow(b, l, 0.040, 0.047, D2, WORKS); return b
	b.octs([Kit.ob(-0.084, -0.040, 0.050, -0.050, 0.050, 0.014), Kit.ob(-0.098, -0.048, 0.058, -0.058, 0.056, 0.016), Kit.ob(-0.196, -0.046, 0.055, -0.056, 0.054, 0.016), Kit.ob(-0.218, -0.036, 0.046, -0.046, 0.044, 0.013)], A, 0.0055)
	Kit.hatch(b, b.face(v(0.006, -0.150, -0.0570), F), [u(-0.030, 0.044), u(0.030, 0.044), u(0.034, 0.030), u(0.030, -0.040), u(-0.030, -0.040), u(-0.034, 0.030)], 0.006, B if s == "base" else A2, [0, 3])
	if s == "scout": Kit.port(b, b.face(v(0.0565, -0.140, 0), X), 0.034, 0.048, A2, 0); b.cap(v(0.058, -0.140, 0), X, 0.0090, D2); b.cap(v(0.056, -0.186, 0.014), X, 0.0045, D2)
	else: Kit.hatch(b, b.face(v(0.0565, -0.152, 0), X), b.rect(0, 0, 0.052, 0.066, 0.010), 0.005, A2, [1, 5])
	if s == "proto": b.ram(v(-0.026, -0.060, -0.060), v(-0.020, -l + 0.010, -0.044), 0.0110); b.wire([v(0.020, -0.200, 0.056), v(0.030, -0.250, 0.078), v(0.024, -l - 0.010, 0.070)], 0.0100, RED, 7, 4)
	b.vents(b.face(v(0.004, -0.150, 0.0560), Z), 0.044, 0.044, 3)
	elbow(b, l, 0.040, 0.047, D2, WORKS); return b
## Dark hinge with a disc on either side.
static func elbow(b, l: float, r: float, w: float, m: Array, hub: Array) -> void:
	b.cyl(v(-w, -l, 0), v(w, -l, 0), r * 0.82, RIB, 22, 0.003); for i in 5: var a := i * PI / 5.0; b.hoop(v(0, -l, 0), v(0, cos(a), sin(a)), r * 0.98, r * 0.18, r * 0.24, K, 24, 0.002)
	for g: float in GG: Kit.knob(b, v(g * w * 0.84, -l, 0), X * g, r, r * 0.36, m, hub)

static func arml(q: Dictionary, s: String, fist := true) -> RefCounted:
	var b = Smith.new(); fore(b, float(q.arml) - 0.105, s); if fist: Kit.hand(b, q.arml, 1.06, A, 1.12)
	return b
## Forearm from the elbow at the origin to the wrist at -w; the pilot sees this one too.
static func fore(b, w: float, s: String) -> void:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	b.cyl(v(0, -0.02, 0.004), v(0, -w - 0.006, 0), 0.030, RIB, 18)
	var c := Cage.new({a1 = [0.030, -0.052, -0.046], a2 = [0.060, -0.032, -0.012], a3 = [0.062, 0.010, 0.040], a4 = [0.030, 0.036, 0.074], a5 = [-0.030, 0.036, 0.074], a6 = [-0.054, 0.010, 0.040], a7 = [-0.050, -0.034, -0.012], a8 = [-0.024, -0.052, -0.046],
		b1 = [0.036, -0.092, -0.064], b2 = [0.072, -0.090, -0.028], b3 = [0.074, -0.086, 0.044], b4 = [0.036, -0.070, 0.082], b5 = [-0.034, -0.070, 0.082], b6 = [-0.060, -0.086, 0.044], b7 = [-0.058, -0.090, -0.028], b8 = [-0.028, -0.092, -0.064],
		c1 = [0.028, -w + 0.016, -0.044], c2 = [0.050, -w + 0.016, -0.022], c3 = [0.050, -w + 0.016, 0.026], c4 = [0.026, -w + 0.016, 0.046], c5 = [-0.024, -w + 0.016, 0.046], c6 = [-0.044, -w + 0.016, 0.026], c7 = [-0.044, -w + 0.016, -0.022], c8 = [-0.022, -w + 0.016, -0.044]})
	var mid := v(0, -0.10, 0); b.slab(c.V, c.f("a1 a2 b2 b1|a2 a3 b3 b2|a3 a4 b4 b3|b1 b2 c2 c1|b2 b3 c3 c2|b3 b4 c4 c3"), A, 0.0016, 0.014, 0.0055, 0.0, sub, hold, mid); b.slab(c.V, c.f("a4 a5 b5 b4|b4 b5 c5 c4"), A2, 0.0016, 0.014, 0.005, 0.0, sub, hold, mid); b.slab(c.V, c.f("a5 a6 b6 b5|a6 a7 b7 b6|a7 a8 b8 b7|b5 b6 c6 c5|b6 b7 c7 c6|b7 b8 c8 c7"), A, 0.0016, 0.014, 0.0055, 0.0, sub, hold, mid); b.slab(c.V, c.f("a8 a1 b1 b8|b8 b1 c1 c8"), A2, 0.0016, 0.014, 0.005, 0.0, sub, hold, mid)
	var o := c.at("c2 c3 b3 b2", 0, 0.10, 0.0004, mid)
	match s:
		"base": Kit.hatch(b, o, [u(-0.020, -0.052), u(0.020, -0.052), u(0.027, 0.030), u(0.018, 0.048), u(-0.018, 0.048), u(-0.027, 0.030)], 0.0050, A2, [0, 3]); b.paint(b.rect(0, 0.020, 0.026, 0.010), C, o, 0.0056); b.sten(12, o * v(0, -0.010, 0.005), o.basis.z, 0.034)
		"scout": b.ext(b.rect(0, -0.004, 0.044, 0.086, 0.006), -0.002, 0.0050, D, 0.0020, o); b.ext(b.rect(0, -0.004, 0.034, 0.074, 0.003), 0.0, 0.0060, BLUE, 0.0010, o); for i in 4: b.ext(b.rect(-0.004 if i % 2 else 0.0, 0.020 - i * 0.015, 0.018 if i % 2 else 0.026, 0.0030), 0.0, 0.0064, SKY, 0.0, o)
		"stealth": b.paint(b.rect(0, 0.028, 0.005, 0.040), C, o, -0.0020)
		"proto": # the outer side is open: wiring in a frame, and a drum at the wrist
			b.ext(b.rect(0, 0, 0.056, 0.110, 0.006), -0.004, 0.0040, RIB, 0.002, o); for g: float in GG: b.blk(o * v(g * 0.027, 0, 0.007), v(0.012, 0.118, 0.012), A2, 0.003, o.basis.get_euler())
			for i in 5: b.cyl(o * v(-0.016 + i * 0.008, -0.054, 0.0060), o * v(-0.016 + i * 0.008, 0.054, 0.0060), 0.0038, [RED, D2, BLUE, RED, K][i], 8)
			for i in 3: b.blk(o * v(0, -0.036 + i * 0.036, 0.0080), v(0.044, 0.010, 0.010), A2 if i % 2 else D2, 0.002, o.basis.get_euler())
			b.turn([[0.0, 0.050], [0.004, 0.056], [0.046, 0.056], [0.052, 0.050], [0.052, 0.036]], A, b.along(v(0.002, -w + 0.012, 0.002), v(0.002, 0, 0.002)), 28, 0.003); b.hoop(v(0.002, -w + 0.036, 0.002), Y, 0.0580, 0.004, 0.008, D2, 28, 0.001); b.wire([v(0.010, 0.020, 0.074), v(0.014, 0.010, 0.116), v(0.010, -0.060, 0.126), v(0.008, -0.120, 0.098), v(0.004, -0.150, 0.062)], 0.0105, RED, 7, 4)
	b.hoop(v(0.002, -w + 0.008, 0), Y, 0.0400, 0.012, 0.012, K, 26, 0.004); b.hoop(v(0.002, -w - 0.006, 0), Y, 0.0365, 0.010, 0.012, WORKS, 26, 0.003)

# ---------------------------------------------------------------- legs

static func legu(q: Dictionary, s: String) -> RefCounted:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); var l: float = q.thigh
	b.cyl(v(-0.050, 0, 0), v(0.060, 0, 0), 0.054, RIB, 24, 0.004); b.cyl(v(0.006, -0.02, 0), v(0, -l, 0), 0.046, RIB, 20, 0.0); for i in 4: b.hoop(v(0.002, -0.336 - i * 0.018, 0), Y, 0.0520 - i * 0.0008, 0.012, 0.0125, K if i % 2 else WORKS, 24, 0.004)
	var c := Cage.new({t1 = [0.020, 0.028, -0.066], t2 = [0.082, 0.062, -0.050], t3 = [0.100, 0.068, 0.0], t4 = [0.082, 0.062, 0.050], t5 = [0.016, 0.020, 0.064],
		a1 = [-0.040, -0.076, -0.104], a2 = [0.070, -0.050, -0.116], a3 = [0.116, -0.050, -0.066], a4 = [0.116, -0.050, 0.058], a5 = [0.076, -0.060, 0.098], a6 = [-0.040, -0.090, 0.088], a7 = [-0.066, -0.110, 0.048], a8 = [-0.066, -0.110, -0.058],
		b1 = [-0.034, -0.252, -0.090], b2 = [0.058, -0.252, -0.094], b3 = [0.088, -0.252, -0.052], b4 = [0.088, -0.252, 0.044], b5 = [0.056, -0.252, 0.074], b6 = [-0.034, -0.252, 0.070], b7 = [-0.056, -0.252, 0.040], b8 = [-0.056, -0.252, -0.050],
		c1 = [-0.026, -0.330, -0.070], c2 = [0.044, -0.330, -0.072], c3 = [0.070, -0.362, -0.040], c4 = [0.070, -0.362, 0.032], c5 = [0.044, -0.344, 0.054], c6 = [-0.026, -0.344, 0.052], c7 = [-0.046, -0.362, 0.030], c8 = [-0.046, -0.362, -0.038]})
	var mid := v(0.01, -0.17, 0); b.slab(c.V, c.f("t1 t2 a2 a1|a1 a2 b2 b1|b1 b2 c2 c1|t2 t3 a3 a2|a2 a3 b3 b2|b2 b3 c3 c2|a8 a1 b1 b8|b8 b1 c1 c8"), A, 0.0016, 0.016, 0.0065, 0.0, sub, hold, mid); b.slab(c.V, c.f("t3 t4 a4 a3|a3 a4 b4 b3|b3 b4 c4 c3"), A2, 0.0016, 0.016, 0.006, 0.0, sub, hold, mid)
	b.slab(c.V, c.f("t4 t5 a6 a5|a5 a6 b6 b5|b5 b6 c6 c5|t4 a5 a4|a4 a5 b5 b4|b4 b5 c5 c4|a6 a7 b7 b6|b6 b7 c7 c6"), A, 0.0016, 0.016, 0.0065, 0.0, sub, hold, mid); b.slab(c.V, c.f("a7 a8 b8 b7|b7 b8 c8 c7"), A2, 0.0016, 0.014, 0.005, 0.0, sub, hold, mid)
	var o := c.at("b1 b2 a2 a1", 0, 0, 0.0004, mid)
	if s == "stealth": o = c.at("b3 b4 a4 a3", 0, 0.4, -0.0040, mid); b.paint(b.rect(0, 0, 0.006, 0.050), C, o, 0.0006); knee(b, l, 0.048, 0.058); return b
	if s == "scout": Kit.hatch(b, o, b.rect(0, 0.020, 0.064, 0.066, 0.008), 0.005, A2, [0, 2, 4, 6], 0.0040); Kit.port(b, c.at("c1 c2 b2 b1", 0, 0.3, 0.0004, mid), 0.050, 0.030, D2, 2); o = c.at("b3 b4 a4 a3", 0, 0.62, 0.0004, mid); Kit.port(b, o, 0.066, 0.070, D2, 4); b.paint(b.rect(0, -0.058, 0.030, 0.012), C, o, 0.0006); b.vents(c.at("b5 b6 a6 a5", 0, 0, 0.0004, mid), 0.060, 0.080, 4); knee(b, l, 0.050, 0.060); return b
	Kit.hatch(b, o, [u(-0.036, -0.084), u(0.036, -0.084), u(0.042, -0.074), u(0.046, 0.062), u(0.030, 0.082), u(-0.022, 0.066), u(-0.040, 0.046)], 0.0045, A, []); b.seam(o * v(-0.024, -0.066, 0.0046), o * v(0.024, -0.066, 0.0046), o.basis.z, 0.0030); marks(b, o * Transform3D(Basis(), v(0, 0.030, 0.0045)), 0.026); b.sten(2, o * v(0.002, -0.040, 0.0046), o.basis.z, 0.050)
	o = c.at("b3 b4 a4 a3", 0, 0.05, 0.0004, mid)
	if s == "proto": Kit.knob(b, v(0.098, 0.004, 0.0), X, 0.056, 0.022, A, D2); Kit.port(b, o * Transform3D(Basis(), v(0, -0.020, 0)), 0.060, 0.090, A2, 0); b.paint(b.rect(0, 0.040, 0.050, 0.010), C, o, 0.0006); for i in 3: b.cyl(o * v(-0.014 + i * 0.014, -0.056, 0.004), o * v(-0.014 + i * 0.014, 0.016, 0.004), 0.0048, [RED, K, D2][i], 8)
	else: Kit.hatch(b, o, b.rect(0, 0.0, 0.070, 0.132, 0.014), 0.016, B, [1, 3, 5, 7], 0.0050); Kit.hatch(b, o * Transform3D(Basis(), v(0, 0.030, 0.016)), b.rect(0, 0, 0.050, 0.050, 0.008), 0.004, B, []); b.paint(b.rect(0, -0.030, 0.030, 0.014), C, o, 0.0166)
	b.vents(c.at("b5 b6 a6 a5", 0, 0, 0.0004, mid), 0.060, 0.080, 4); knee(b, l, 0.050, 0.060); return b
static func knee(b, l: float, r: float, w: float, m: Array = D2, hub: Array = WORKS) -> void:
	b.cyl(v(-w, -l, 0), v(w, -l, 0), r * 0.80, RIB, 24, 0.003); for i in 5: var a := i * PI / 5.0; b.hoop(v(0, -l, 0), v(0, cos(a), sin(a)), r * 0.98, r * 0.18, r * 0.24, K, 26, 0.002)
	for g: float in GG: Kit.knob(b, v(g * w * 0.84, -l, 0.004), X * g, r, r * 0.34, m, hub)

static func legl(q: Dictionary, s: String) -> RefCounted:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); var l: float = q.shin
	b.cyl(v(0, -0.02, 0), v(0, -l, 0), 0.040, RIB, 20, 0.0); for i in 3: b.hoop(v(0, -l + 0.066 - i * 0.017, 0), Y, 0.050, 0.012, 0.0115, K if i % 2 else WORKS, 24, 0.004)
	var kc := Cage.new({a1 = [0.036, 0.086, -0.074], a2 = [0.052, 0.056, -0.098], a3 = [0.050, -0.034, -0.108], a4 = [0.030, -0.092, -0.086], b2 = [0.068, 0.046, -0.046], b3 = [0.068, -0.040, -0.052], b4 = [0.044, -0.096, -0.062], b1 = [0.050, 0.080, -0.046]}); var mid := v(0, -0.02, 0) # kneecap
	b.slab(kc.V, kc.f("~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3|a3 b3 b4 a4|~a1 ~b1 ~b2 ~a2|~a2 ~b2 ~b3 ~a3|~a3 ~b3 ~b4 ~a4"), B if s == "stealth" else A, 0.0, 0.014, 0.0070, 0.0, sub, hold, mid); var o := kc.at("~a3 a3 a2 ~a2", 0, 0, 0.0004, mid); Kit.hatch(b, o, b.rect(0, 0.004, 0.058, 0.040, 0.008), 0.004, A2, []); marks(b, o * Transform3D(Basis(), v(0, -0.026, 0)), 0.034)
	b.blk(v(0, 0.0, -0.036), v(0.090, 0.090, 0.040), RIB, 0.006)
	var c := Cage.new({a1 = [0.030, -0.110, -0.078], a2 = [0.070, -0.066, -0.050], a3 = [0.078, -0.062, 0.010], a4 = [0.070, -0.060, 0.050], a5 = [0.032, -0.066, 0.074],
		b1 = [0.044, -0.158, -0.094], b2 = [0.084, -0.142, -0.052], b3 = [0.096, -0.146, 0.018], b4 = [0.084, -0.150, 0.078], b5 = [0.036, -0.156, 0.114],
		c1 = [0.034, -0.284, -0.074], c2 = [0.056, -0.284, -0.044], c3 = [0.062, -0.284, 0.006], c4 = [0.054, -0.284, 0.046], c5 = [0.026, -0.284, 0.066],
		d1 = [0.032, -0.356, -0.062], d2 = [0.050, -0.356, -0.040], d3 = [0.054, -0.356, 0.002], d4 = [0.046, -0.356, 0.034], d5 = [0.024, -0.356, 0.048]}); mid = v(0, -0.2, 0)
	b.slab(c.V, c.f("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|~c1 c1 d1 ~d1|a1 a2 b2 b1|b1 b2 c2 c1|c1 c2 d2 d1|~a1 ~a2 ~b2 ~b1|~b1 ~b2 ~c2 ~c1|~c1 ~c2 ~d2 ~d1"), A, 0.0018, 0.016, 0.0065, 0.0, sub, hold, mid)
	b.slabs(c.V, c.f("a2 a3 b3 b2|b2 b3 c3 c2|c2 c3 d3 d2"), A2, 0.0018, 0.014, 0.0055, 0.0, sub, hold, mid); b.slab(c.V, c.f("a3 a4 b4 b3|a4 a5 b5 b4|b3 b4 c4 c3|b4 b5 c5 c4|c3 c4 d4 d3|c4 c5 d5 d4|~a5 a5 b5 ~b5|~b5 b5 c5 ~c5|~c5 c5 d5 ~d5|~a3 ~a4 ~b4 ~b3|~a4 ~a5 ~b5 ~b4|~b3 ~b4 ~c4 ~c3|~b4 ~b5 ~c5 ~c4|~c3 ~c4 ~d4 ~d3|~c4 ~c5 ~d5 ~d4"), A, 0.0018, 0.016, 0.0065, 0.0, sub, hold, mid)
	if s == "stealth": b.paint(b.rect(0, 0, 0.005, 0.050), C, c.at("c2 c3 b3 b2", 0, 0.3, -0.0040, mid), 0.0006); return b
	if s == "scout": Kit.port(b, c.at("~c1 c1 b1 ~b1", 0, 0.72, 0.0004, mid), 0.040, 0.014, D2, 0, 0.003); for g: float in GG: b.ram(v(g * 0.030, -0.250, 0.062), v(g * 0.026, -l + 0.004, 0.046), 0.0100, 0.5)
	if s == "proto":
		beam(b, [v(0, -0.085, 0.096), v(0, -0.140, 0.126), v(0, -0.230, 0.112), v(0, -0.330, 0.074)], [0.024, 0.030, 0.026, 0.020], 0.016, A2, v(0, -0.2, 0)); for g: float in GG: b.ram(v(g * 0.044, -0.210, 0.078), v(g * 0.036, -l + 0.004, 0.050), 0.0120, 0.5)
	o = c.at("~c1 c1 b1 ~b1", 0, 0, 0.0004, mid); marks(b, o * Transform3D(Basis(), v(0, 0.050, 0)), 0.022); Kit.hatch(b, o * Transform3D(Basis(), v(0, -0.046, 0)), b.rect(0, 0, 0.040, 0.010, 0.002), 0.003, A2, []); b.sten(8, o * v(0, 0.010, 0.0), o.basis.z, 0.044); o = c.at("c2 c3 b3 b2", 0, 0.3, 0.0004, mid); Kit.hatch(b, o, b.rect(0, 0, 0.034, 0.064, 0.008), 0.0040, A2, [0, 4]); b.paint(b.rect(0, 0, 0.016, 0.026), C, o, 0.0046); return b

## Boot: sole, toe cap, the strap over the instep, a cuff round the ankle.
static func foot(q: Dictionary, s: String) -> RefCounted:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); var y0: float = -(float(q.hips) - float(q.thigh) - float(q.shin))
	b.ball_(Vector3.ZERO, 0.044, RIB, 1.0, 20, 10); b.octs([[-0.040, 0.050, -0.056, 0.060, 0.016, 0.016], [0.014, 0.054, -0.058, 0.056, 0.018, 0.018], [0.036, 0.050, -0.052, 0.050, 0.018, 0.018]], WORKS, 0.005)
	if s == "proto":
		for e: Array in [[-0.52, 0.215, 0.034], [0.52, 0.215, 0.034], [PI, 0.130, 0.036], [0.0, 0.110, 0.030]]:
			var d := v(sin(e[0]), 0, -cos(e[0])); var L_: float = e[1]; var h: float = e[2]; var a := d.cross(Y); var rg := func(t_: float, w_: float, y1: float, y2: float) -> Array: var p := d * L_ * t_; return [p - a * w_ + Y * y1, p - a * w_ * 0.92 + Y * lerpf(y1, y2, 0.6), p - a * w_ * 0.6 + Y * y2, p + a * w_ * 0.6 + Y * y2, p + a * w_ * 0.92 + Y * lerpf(y1, y2, 0.6), p + a * w_ + Y * y1]
			b.form([rg.call(0.10, h, y0 + 0.012, y0 + 0.108), rg.call(0.40, h * 1.12, y0 + 0.012, y0 + 0.086), rg.call(0.86, h * 1.22, y0 + 0.012, y0 + 0.042), rg.call(1.0, h * 0.92, y0 + 0.012, y0 + 0.026)], A, 0.0055); b.form([rg.call(0.08, h * 0.96, y0, y0 + 0.014), rg.call(0.84, h * 1.18, y0, y0 + 0.014), rg.call(0.98, h * 0.90, y0, y0 + 0.014)], K, 0.003); b.cap(d * L_ * 0.40 + Y * (y0 + 0.086), Y, 0.0055, D2)
		b.octs([[y0 + 0.070, 0.046, -0.050, 0.050, 0.014, 0.014], [y0 + 0.120, 0.052, -0.060, 0.056, 0.016, 0.016], [y0 + 0.140, 0.046, -0.052, 0.050, 0.016, 0.016]], A2, 0.005); for g: float in GG: Kit.knob(b, v(g * 0.052, 0.0, 0), X * g, 0.036, 0.014, D2, WORKS); b.wire([v(g * 0.030, 0.040, 0.050), v(g * 0.040, 0.010, 0.084), v(g * 0.030, y0 + 0.070, 0.090)], 0.0080, RED if g > 0 else K, 7, 4)
		return b
	var c := Cage.new({s1 = [0.030, 0.0, -0.204], s2 = [0.060, 0.0, -0.166], s3 = [0.066, 0.0, -0.080], s4 = [0.056, 0.0, 0.020], s5 = [0.054, 0.0, 0.076], s6 = [0.030, 0.0, 0.098]}); var out: Array = c.V + range(5, -1, -1).map(func(i: int) -> Vector3: return c.V[i] * Smith.MIRROR)
	b.form([out.map(func(p: Vector3) -> Vector3: return p + Y * y0), out.map(func(p: Vector3) -> Vector3: return p * v(1.03, 1, 1.02) + Y * (y0 + 0.010)), out.map(func(p: Vector3) -> Vector3: return p * v(1.03, 1, 1.02) + Y * (y0 + 0.026))], K, 0.003); for i in 6: b.blk(v(0, y0 + 0.004, -0.170 + i * 0.048), v(0.124 - absf(i - 2.0) * 0.006, 0.010, 0.024), RIB, 0.002)
	var t := Cage.new({a1 = [0.028, y0 + 0.026, -0.206], a2 = [0.060, y0 + 0.026, -0.168], a3 = [0.066, y0 + 0.026, -0.082], b1 = [0.024, y0 + 0.050, -0.196], b2 = [0.050, y0 + 0.056, -0.160], b3 = [0.056, y0 + 0.066, -0.090], c1 = [0.026, y0 + 0.076, -0.142], c2 = [0.030, y0 + 0.092, -0.092]}); var mid := v(0, y0 + 0.03, -0.12)
	b.slab(t.V, t.f("~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2|~b1 b1 c1 ~c1|b1 b2 c1|b2 b3 c2 c1|~c1 c1 c2 ~c2|~a1 ~a2 ~b2 ~b1|~a2 ~a3 ~b3 ~b2|~b1 ~b2 ~c1|~b2 ~b3 ~c2 ~c1"), B if s == "base" else A, 0.0, 0.012, 0.0055, 0.0, sub, hold, mid)
	var m := Cage.new({a1 = [0.066, y0 + 0.028, -0.076], a2 = [0.062, y0 + 0.028, 0.012], b1 = [0.058, y0 + 0.072, -0.082], b2 = [0.060, y0 + 0.084, 0.008], c1 = [0.034, y0 + 0.102, -0.088], c2 = [0.038, y0 + 0.142, -0.050], b3 = [0.058, y0 + 0.118, -0.034]})
	b.slab(m.V, m.f("a1 a2 b2 b1|b1 b2 b3 c2 c1|~c1 c1 c2 ~c2|~a1 ~a2 ~b2 ~b1|~b1 ~b2 ~b3 ~c2 ~c1"), A, 0.0, 0.012, 0.006, 0.0, sub, hold, v(0, y0 + 0.05, 0)); var o := m.at("~c1 c1 c2 ~c2", 0, 0, 0.0004, v(0, y0, 0)); if s != "stealth": Kit.hatch(b, o, b.rect(0, 0, 0.050, 0.022, 0.004), 0.0040, A2, [])
	for e: Array in [[-0.112, 0.072, 0.0605], [-0.020, 0.150, 0.0600]]: # two straps
		if s == "stealth" and e[0] > -0.1: continue
		b.sweep([v(-e[2], y0 + 0.034, e[0] + 0.014), v(-e[2] + 0.004, y0 + lerpf(0.034, e[1], 0.62), e[0] + 0.004), v(-e[2] * 0.52, y0 + e[1] + 0.006, e[0] - 0.012), v(e[2] * 0.52, y0 + e[1] + 0.006, e[0] - 0.012), v(e[2] - 0.004, y0 + lerpf(0.034, e[1], 0.62), e[0] + 0.004), v(e[2], y0 + 0.034, e[0] + 0.014)], 0.0110, K[0], K[1], I, 8, 4, 0.36)
	if s == "scout": b.blk(v(0, y0 + 0.060, -0.176), v(0.006, 0.052, 0.090), RIB, 0.001, v(0.52, 0, 0)) # the toes are split
	var h := Cage.new({a1 = [0.060, y0 + 0.028, 0.020], a2 = [0.056, y0 + 0.028, 0.076], a3 = [0.030, y0 + 0.028, 0.100], b1 = [0.058, y0 + 0.082, 0.018], b2 = [0.052, y0 + 0.086, 0.066], b3 = [0.028, y0 + 0.090, 0.086]}); b.slab(h.V, h.f("a1 a2 b2 b1|a2 a3 b3 b2|~a3 a3 b3 ~b3|~a1 ~a2 ~b2 ~b1|~a2 ~a3 ~b3 ~b2"), B if s == "base" else A, 0.0, 0.012, 0.0055, 0.0, sub, hold, v(0, y0 + 0.05, 0.03))
	for g: float in GG: Kit.knob(b, v(g * 0.052, 0.0, 0), X * g, 0.030, 0.012, D2, WORKS)
	return b

# ---------------------------------------------------------------- head: neck joint at the origin, crown at Models.CROWN

## The neck stands on the torso, so it stays put while the head turns on the ball at its top. NECK is where that is, before scaling.
const NECK := 0.562
static func stalk(b, y0: float, y1: float, z0 := 0.008, r := 0.054) -> void:
	var a := v(0, y0, z0); var c := v(0, y1, 0.003); b.cyl(a, c, r, RIB, 24, 0.0); var n := int((y1 - y0) / 0.0150)
	for i in n: b.hoop(a.lerp(c, (i + 0.5) / n), Y, r + 0.0065, 0.012, 0.0125, K if i % 2 else WORKS, 28, 0.004)
	for g: float in GG: b.ram(v(g * 0.058, y0, z0 - 0.026), v(g * 0.053, y1 - 0.004, -0.020), 0.0078, 0.5); b.ram(v(g * 0.049, y0, z0 + 0.044), v(g * 0.045, y1 - 0.002, 0.038), 0.0085, 0.45); b.wire([v(g * 0.024, y0, z0 + 0.062), v(g * 0.030, (y0 + y1) * 0.5, z0 + 0.068), v(g * 0.020, y1 + 0.004, 0.052)], 0.0055, D2 if g > 0 else Smith.Y, 7, 5)
## The ball the head turns on, and the sleeve that runs up from it into the skull.
static func neck(b, r := 1.0) -> void:
	b.ball_(v(0, -0.002, 0.003), 0.0580 * r, D2, 1.0, 26, 13); b.cyl(v(0, 0.008, 0.002), v(0, 0.074, 0.0), 0.053 * r, RIB, 24, 0.0); for i in 4: b.hoop(v(0, 0.016 + i * 0.0155, 0.002), Y, 0.0595 * r, 0.012, 0.0130, WORKS if i % 2 else K, 28, 0.004)
static func ears(b, p: Vector3, r: float, m: Array, m2: Array) -> void:
	for g: float in GG: var q := v(g * p.x, p.y, p.z); b.hoop(q, X, r, r * 0.30, 0.026, m, 30, 0.005); b.cyl(q - X * g * 0.012, q + X * g * 0.006, r * 0.76, WORKS, 26, 0.003); b.cyl(q, q + X * g * 0.012, r * 0.50, m2, 22, 0.004); b.cap(q + X * g * 0.012, X * g, r * 0.16, D2)
static func antenna(b, p: Vector3, h: float) -> void: b.blk(p + v(0, 0.012, 0), v(0.016, 0.036, 0.018), WORKS, 0.003); b.cyl(p + Y * 0.02, p + Y * 0.050, 0.0072, Smith.AE, 12, 0.002); b.cyl(p + Y * 0.045, p + Y * h, 0.0040, Smith.AE, 8, 0.0, 0.0030)

static func head(s: String) -> Array:
	var sub: int = SOFT[s][0]; var hold: float = SOFT[s][1]
	var b = Smith.new(); neck(b)
	match s:
		"scout": head_scout(b)
		"stealth": head_stealth(b)
		"proto": head_proto(b)
		_: head_base(b, sub, hold)
	return [b, null]
static func head_base(b, sub: int, hold: float) -> void:
	var Q := soft([[0.040, 0.086, -0.104, 0.104, 2.5], [0.090, 0.104, -0.122, 0.124, 2.5], [0.150, 0.110, -0.128, 0.130, 2.5], [0.205, 0.102, -0.114, 0.122, 2.4], [0.245, 0.076, -0.082, 0.092, 2.3], [0.268, 0.040, -0.044, 0.052, 2.2], [0.2745, 0.010, -0.010, 0.014, 2.0]])
	b.body(soft(Q.s.map(func(q: Array) -> Array: return [q[0], maxf(0.004, q[1] - 0.008), q[2] + 0.008, q[3] - 0.008, q[4]])), [0.040, 0.065, 0.090, 0.120, 0.150, 0.180, 0.205, 0.226, 0.245, 0.260, 0.268, 0.2745], 28, RIB)
	# the dome: a raised strip up the middle, a panel on either side, one round the back
	b.shell(Q, [[0.176, -0.052, 0.052], [0.190, -0.056, 0.056], [0.215, -0.064, 0.064], [0.240, -0.088, 0.088], [0.257, -0.150, 0.150], [0.262, -0.200, 0.200]], 10, 0.0085, A, 0.010, I, 0.0035); for g: float in GG: b.shell(Q, [[0.176, 0.062 * g, 0.340 * g], [0.192, 0.066 * g, 0.342 * g], [0.216, 0.078 * g, 0.346 * g], [0.240, 0.104 * g, 0.352 * g], [0.254, 0.150 * g, 0.350 * g]], 14, 0.0045, A, 0.010, I, 0.0035)
	b.shell(Q, [[0.052, 0.300, 0.700], [0.090, 0.296, 0.704], [0.140, 0.300, 0.700], [0.168, 0.330, 0.670]], 18, 0.0045, A, 0.010, I, 0.0035); b.shell(Q, [[0.176, 0.352, 0.648], [0.206, 0.356, 0.644], [0.236, 0.362, 0.638], [0.254, 0.372, 0.628], [0.262, 0.330, 0.670]], 14, 0.0045, A2, 0.010, I, 0.0035)
	b.shell(Q, [[0.258, -0.5, 0.5], [0.266, -0.5, 0.5], [0.2725, -0.5, 0.5]], 24, 0.0038, A, 0.006, I, 0.0012); b.cyl(v(0, 0.266, 0.001), v(0, 0.2766, 0.001), 0.022, A, 18, 0.002); var o := Kit._on(b, Q, 0.0, 0.212, 0.0086); b.ext(b.rect(0, 0, 0.044, 0.034, 0.005), 0.0, 0.0055, A2, 0.0024, o, 0.90)
	# visor: a frame that wraps round to the ears, the band of light set into it
	var W := soft([[0.092, 0.108, -0.128, 0.110, 2.9], [0.130, 0.113, -0.136, 0.110, 2.9], [0.176, 0.112, -0.134, 0.110, 2.9]])
	b.shell(W, [[0.104, -0.200, 0.200], [0.110, -0.206, 0.206], [0.160, -0.206, 0.206], [0.166, -0.200, 0.200]], 24, 0.0040, D, 0.004, I, 0.0014); b.shell(W, [[0.1125, -0.190, 0.190], [0.118, -0.194, 0.194], [0.153, -0.194, 0.194], [0.1585, -0.190, 0.190]], 24, 0.0062, GLASS, 0.002, I, 0.0010); b.shell(W, [[0.1290, -0.128, 0.128], [0.1315, -0.134, 0.134], [0.1415, -0.134, 0.134], [0.1440, -0.128, 0.128]], 18, 0.0068, GLARE, 0.001, I, 0.0004)
	b.shell(W, [[0.158, -0.262, 0.262], [0.163, -0.268, 0.268], [0.173, -0.268, 0.268], [0.179, -0.255, 0.255]], 28, 0.0135, A2, 0.020, I, 0.0035); b.shell(W, [[0.095, -0.250, 0.250], [0.100, -0.262, 0.262], [0.108, -0.262, 0.262], [0.113, -0.255, 0.255]], 28, 0.0125, A2, 0.018, I, 0.0032)
	for g: float in GG: b.shell(W, [[0.104, 0.192 * g, 0.268 * g], [0.112, 0.200 * g, 0.272 * g], [0.160, 0.200 * g, 0.272 * g], [0.168, 0.192 * g, 0.268 * g]], 8, 0.0130, A2, 0.020, I, 0.0032)
	# the guard over mouth and jaw
	var c := Cage.new({a1 = [0.030, 0.112, -0.154], a2 = [0.056, 0.106, -0.142], a3 = [0.102, 0.102, -0.086], a4 = [0.114, 0.098, 0.006], b1 = [0.028, 0.058, -0.164], b2 = [0.052, 0.050, -0.146], b3 = [0.092, 0.044, -0.084], b4 = [0.104, 0.050, 0.010], c1 = [0.030, 0.006, -0.150], c2 = [0.042, 0.008, -0.136], c3 = [0.070, 0.014, -0.076], c4 = [0.086, 0.034, 0.000], d1 = [0.024, -0.004, -0.116]}); var mid := v(0, 0.05, -0.02)
	b.slab(c.V, c.f("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1"), A, 0.0, 0.020, 0.0055, 0.004, sub, hold, mid); b.slabs(c.V, c.f("a1 a2 b2 b1|b1 b2 c2 c1"), D2, 0.0, 0.016, 0.004, 0.0, sub, hold, mid); b.slabs(c.V, c.f("a2 a3 b3 b2|b2 b3 c3 c2|a3 a4 b4 b3|b3 b4 c4 c3"), A, 0.0014, 0.018, 0.0055, 0.0, sub, hold, mid); b.slab(c.V, c.f("~c1 c1 c2 d1 ~d1 ~c2"), A2, 0.0, 0.010, 0.004, 0.0, sub, hold, mid)
	for g: float in GG: var h := c.at("b2 b3 a3 a2" if g > 0 else "~b2 ~b3 ~a3 ~a2", 0.1, -0.1, 0.0004, mid); b.cap(h.origin, h.basis.z, 0.0050, D2)
	ears(b, v(0.112, 0.118, 0.012), 0.040, A, A2); antenna(b, v(-0.122, 0.150, 0.030), 0.165)

## Mouth and jaw shared by two of the heads: a narrow muzzle with a slotted front, cheeks that run back to the ears.
static func muzzle(b, m: Array, m2: Array) -> void:
	var c := Cage.new({a1 = [0.026, 0.104, -0.150], b1 = [0.032, 0.066, -0.172], c1 = [0.036, 0.020, -0.166], d1 = [0.030, -0.006, -0.138], a2 = [0.046, 0.098, -0.128], b2 = [0.056, 0.062, -0.140], c2 = [0.054, 0.018, -0.136], d2 = [0.044, 0.000, -0.112]}); var mid := v(0, 0.05, -0.06)
	b.slab(c.V, c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|~c1 c1 d1 ~d1|a1 a2 b2 b1|b1 b2 c2 c1|c1 c2 d2 d1"), m, 0.0, 0.016, 0.0055, 0.0, 0, 0.35, mid); var o := c.at("~c1 c1 b1 ~b1", 0, 0, 0.0004, mid); for i in 4: b.ext(b.rect(-0.018 + i * 0.012, 0, 0.0045, 0.032, 0.001), -0.001, 0.0012, RIB, 0.0, o)
	var j := Cage.new({a = [0.054, 0.040, -0.120], b = [0.094, 0.074, -0.030], c = [0.100, 0.076, 0.030], d = [0.096, 0.034, 0.030], e = [0.088, 0.026, -0.030], f = [0.050, 0.000, -0.108]}); b.slabs(j.V, j.f("a b e f|b c d e"), m2, 0.0, 0.014, 0.0055, 0.0, 0, 0.35, v(0, 0.05, -0.02))
static func skull(b, Q) -> void: # the dark shape under every helmet
	b.body(soft(Q.s.map(func(q: Array) -> Array: return [q[0], maxf(0.004, q[1] - 0.008), q[2] + 0.008, q[3] - 0.008, q[4]])), [0.030, 0.060, 0.090, 0.120, 0.150, 0.180, 0.205, 0.226, 0.245, 0.260, 0.268, 0.2745], 28, RIB)
const EGG := [[0.030, 0.070, -0.090, 0.090, 2.4], [0.090, 0.100, -0.124, 0.120, 2.4], [0.150, 0.110, -0.132, 0.130, 2.4], [0.205, 0.101, -0.116, 0.120, 2.3], [0.245, 0.075, -0.082, 0.088, 2.2], [0.266, 0.040, -0.044, 0.050, 2.1], [0.2745, 0.010, -0.010, 0.014, 2.0]]
static func head_scout(b, wire := true) -> void:
	var Q := soft(EGG); skull(b, Q)
	for g: float in GG:
		b.shell(Q, [[0.184, 0.066 * g, 0.330 * g, 0.004], [0.200, 0.074 * g, 0.336 * g], [0.224, 0.090 * g, 0.344 * g], [0.246, 0.120 * g, 0.350 * g], [0.258, 0.170 * g, 0.350 * g]], 14, 0.0050, A, 0.010, I, 0.0040); b.shell(Q, [[0.056, 0.170 * g, 0.330 * g], [0.080, 0.150 * g, 0.336 * g], [0.104, 0.160 * g, 0.336 * g], [0.120, 0.200 * g, 0.330 * g]], 12, 0.0050, A, 0.010, I, 0.0040)
	b.shell(Q, [[0.226, -0.076, 0.076], [0.238, -0.092, 0.092], [0.252, -0.130, 0.130], [0.262, -0.200, 0.200], [0.270, -0.320, 0.320]], 14, 0.0075, A2, 0.010, I, 0.0040); b.shell(Q, [[0.056, 0.345, 0.655], [0.120, 0.345, 0.655], [0.190, 0.350, 0.650], [0.240, 0.360, 0.640], [0.264, 0.340, 0.660]], 16, 0.0060, A, 0.010, I, 0.0040); b.cyl(v(0, 0.266, 0.001), v(0, 0.2800, 0.001), 0.026, A2, 18, 0.004)
	b.shell(Q, [[0.100, -0.190, 0.190], [0.112, -0.210, 0.210], [0.140, -0.220, 0.220], [0.166, -0.200, 0.200], [0.178, -0.150, 0.150]], 20, 0.0070, WORKS, 0.012, I, 0.0050) # the mask the lenses sit in
	var o := Kit._on(b, Q, 0.0, 0.206, 0.004); b.ext(b.rect(0, 0, 0.056, 0.042, 0.010), -0.004, 0.0080, WORKS, 0.004, o, 0.92); lens(b, o * Transform3D(Basis(), v(0, 0, 0.0080)), 0.0140)
	for g: float in GG:
		lens(b, b.face(v(g * 0.034, 0.128, -0.1370), v(g * 0.16, -0.04, -1)), 0.0190); lens(b, b.face(v(g * 0.078, 0.152, -0.1060), v(g * 0.72, 0.08, -1)), 0.0135); lens(b, b.face(v(g * 0.106, 0.164, -0.0560), v(g * 1.0, 0.10, -0.50)), 0.0115); b.optic(v(g * 0.074, 0.114, -0.112), v(g * 0.6, -0.2, -1), 0.0080, D, 0.0); b.optic(Q.at(0.155 * g, 0.226) + Q.out(0.155 * g, 0.226) * 0.007, Q.out(0.155 * g, 0.226), 0.0095, D, 0.55, SKY)
		var cf: Transform3D = b.face(v(g * 0.066, 0.042, -0.122), v(g * 0.85, -0.10, -1)); b.cyl(cf.origin - cf.basis.z * 0.016, cf.origin + cf.basis.z * 0.016, 0.0250, WORKS, 22, 0.004); b.hoop(cf.origin + cf.basis.z * 0.012, cf.basis.z, 0.0265, 0.006, 0.008, D2, 22, 0.002); for i in 5: var a := i * TAU / 5; b.cap(cf * v(cos(a) * 0.0120, sin(a) * 0.0120, 0.016), cf.basis.z, 0.0040, K)
	muzzle(b, A, A); b.paint(b.rect(0, 0, 0.026, 0.008), C, b.face(v(0, 0.246, -0.0912), v(0, 0.75, -1)), 0.004); ears(b, v(0.108, 0.112, 0.022), 0.038, A, A2)
	if wire: antenna(b, v(-0.120, 0.145, 0.040), 0.175)
static func head_stealth(b) -> void:
	var Q := soft([[-0.004, 0.044, -0.112, 0.060, 2.2], [0.030, 0.074, -0.128, 0.094, 2.2], [0.090, 0.100, -0.142, 0.122, 2.2], [0.150, 0.108, -0.142, 0.132, 2.2], [0.205, 0.099, -0.120, 0.122, 2.2], [0.245, 0.073, -0.082, 0.090, 2.1], [0.266, 0.040, -0.044, 0.052, 2.0], [0.2750, 0.010, -0.010, 0.014, 2.0]]); var J: Array = Smith.mt("0b0d12", 0.55, 0.045)
	b.body(soft(Q.s.map(func(q: Array) -> Array: return [q[0], maxf(0.004, q[1] - 0.005), q[2] + 0.005, q[3] - 0.005, q[4]])), [-0.004, 0.014, 0.030, 0.060, 0.090, 0.120, 0.150, 0.180, 0.205, 0.226, 0.245, 0.258, 0.266, 0.2750], 32, RIB)
	b.shell(Q, [[0.016, -0.088, 0.088], [0.030, -0.116, 0.116], [0.060, -0.142, 0.142], [0.100, -0.164, 0.164], [0.150, -0.178, 0.178], [0.195, -0.180, 0.180], [0.228, -0.172, 0.172], [0.248, -0.140, 0.140], [0.256, -0.100, 0.100]], 26, 0.0010, J, 0.004, I, 0.002) # one piece of black glass from chin to crown
	for g: float in GG: # the hood round it, in two halves
		b.shell(Q, [[0.004, 0.105 * g, 0.330 * g], [0.030, 0.132 * g, 0.340 * g], [0.060, 0.156 * g, 0.342 * g], [0.100, 0.178 * g, 0.344 * g], [0.150, 0.192 * g, 0.346 * g], [0.195, 0.194 * g, 0.348 * g], [0.228, 0.187 * g, 0.350 * g], [0.250, 0.158 * g, 0.350 * g], [0.259, 0.120 * g, 0.350 * g]], 16, 0.0075, A, 0.012, I, 0.0050); b.shell(Q, [[0.004, 0.350 * g, 0.4990 * g], [0.060, 0.350 * g, 0.4990 * g], [0.130, 0.354 * g, 0.4990 * g], [0.200, 0.356 * g, 0.4990 * g], [0.258, 0.362 * g, 0.4990 * g]], 10, 0.0070, A, 0.012, I, 0.0040)
	b.shell(Q, [[0.2595, -0.5, 0.5], [0.267, -0.5, 0.5], [0.2735, -0.5, 0.5]], 28, 0.0070, A, 0.008, I, 0.002); b.cyl(v(0, 0.268, 0.002), v(0, 0.2815, 0.002), 0.019, A, 18, 0.004)
	var c := Cage.new({a1 = [0.032, 0.014, -0.140], b1 = [0.026, -0.008, -0.128], a2 = [0.066, 0.018, -0.104], b2 = [0.052, -0.004, -0.096], a3 = [0.078, 0.022, -0.040], b3 = [0.062, 0.002, -0.036]}); b.slab(c.V, c.both("~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2"), A, 0.0, 0.016, 0.005, 0.002, 1, 0.5, v(0, 0.01, -0.03))
	for g: float in GG: var e := v(g * 0.108, 0.106, 0.020); b.turn([[0.0, 0.040], [0.010, 0.038], [0.015, 0.030], [0.016, 0.0]], A2, b.along(e, e + X * g), 30, 0.004); b.hoop(e + X * g * 0.013, X, 0.0250, 0.003, 0.004, WORKS, 28, 0.0); b.paint(b.rect(0, 0, 0.003, 0.018), E, b.face(e + X * g * 0.0165, X * g), 0.0006)
	b.shell(Q, [[0.146, -0.090, 0.090], [0.148, -0.092, 0.092], [0.1500, -0.090, 0.090]], 14, 0.0014, Smith.mt("6a6a6a", 0.0, 0.3, 7), 0.001, I, 0.0002) # a hair of light behind the glass: whose side it is on
static func head_proto(b) -> void:
	var Q := soft(EGG); skull(b, Q)
	b.shell(Q, [[0.150, -0.130, 0.040], [0.170, -0.150, 0.046], [0.205, -0.170, 0.052], [0.240, -0.190, 0.070], [0.260, -0.200, 0.120]], 14, 0.0075, A, 0.012, I, 0.0045); b.shell(Q, [[0.150, 0.050, 0.200], [0.172, 0.056, 0.210], [0.206, 0.062, 0.230], [0.240, 0.080, 0.250], [0.260, 0.130, 0.280]], 14, 0.0075, A, 0.012, I, 0.0045) # two halves that don't quite match
	b.shell(Q, [[0.110, 0.240, 0.420], [0.160, 0.230, 0.430], [0.210, 0.245, 0.440], [0.250, 0.270, 0.440]], 14, 0.0060, A2, 0.012, I, 0.0040); b.shell(Q, [[0.060, 0.440, 0.760], [0.120, 0.440, 0.770], [0.200, 0.450, 0.780], [0.256, 0.450, 0.790]], 18, 0.0060, A, 0.012, I, 0.0040); b.shell(Q, [[0.2610, -0.5, 0.5], [0.268, -0.5, 0.5], [0.2735, -0.5, 0.5]], 26, 0.0060, A2, 0.008, I, 0.002); b.cyl(v(0, 0.268, 0.002), v(0, 0.2800, 0.002), 0.019, A2, 18, 0.004)
	b.shell(Q, [[0.078, -0.200, 0.200], [0.100, -0.210, 0.210], [0.140, -0.200, 0.200], [0.146, -0.180, 0.180]], 20, 0.0070, A, 0.014, I, 0.0045); marks(b, Kit._on(b, Q, -0.10, 0.200, 0.0078), 0.022); b.optic(Q.at(0.140, 0.222) + Q.out(0.140, 0.222) * 0.008, Q.out(0.140, 0.222), 0.0100, D, 0.0)
	# the one big eye, on a barrel, and the small one that keeps it company
	var f: Transform3D = b.face(v(0.050, 0.140, -0.126), v(0.34, 0.02, -1)); var z := f.basis.z; b.cyl(f.origin - z * 0.030, f.origin + z * 0.022, 0.0400, WORKS, 28, 0.004); b.hoop(f.origin + z * 0.018, z, 0.0455, 0.012, 0.022, D2, 30, 0.004); b.hoop(f.origin + z * 0.034, z, 0.0400, 0.009, 0.016, D, 30, 0.003); b.hoop(f.origin - z * 0.002, z, 0.0460, 0.006, 0.010, A2, 30, 0.002)
	b.ball_(f.origin + z * 0.010, 0.0290, Smith.mt("3a1a5c", 0.5, 0.06), 1.0, 22, 11); b.ext(ring(0.0200, 18), 0.026, 0.0315, VIOLET, 0.0, f); b.ext(ring(0.0100, 14), 0.030, 0.0365, Smith.mt("b47cff", 0.0, 0.3, 3), 0.0, f)
	lens(b, b.face(v(-0.046, 0.130, -0.1360), v(-0.20, 0, -1)), 0.0120); b.paint(b.rect(0, 0, 0.022, 0.007), E, Kit._on(b, Q, -0.045, 0.172, 0.0082)); muzzle(b, A, A2)
	# ear blocks, hoses down to the neck, a loop of cable at the back
	for g: float in GG:
		b.octs([Kit.ob(0.074, 0.094, 0.124, -0.026, 0.052, 0.008), Kit.ob(0.086, 0.092, 0.136, -0.034, 0.060, 0.010), Kit.ob(0.146, 0.092, 0.136, -0.034, 0.060, 0.010), Kit.ob(0.162, 0.094, 0.124, -0.024, 0.050, 0.008)].map(func(q: Array) -> Array: return [q[0], q[1], q[2], q[3], q[4], q[5], q[6] * g]), A, 0.005); Kit.knob(b, v(g * 0.135, 0.116, 0.012), X * g, 0.022, 0.008, D2, WORKS)
		b.wire([v(g * 0.112, 0.090, 0.056), v(g * 0.110, 0.070, 0.092), v(g * 0.088, 0.018, 0.098), v(g * 0.064, 0.006, 0.066), v(g * 0.044, 0.016, 0.040)], 0.0085, RED, 7, 4); b.wire([v(g * 0.104, 0.084, 0.030), v(g * 0.092, 0.036, 0.046), v(g * 0.062, 0.014, 0.030), v(g * 0.044, 0.022, 0.020)], 0.0065, K if g > 0 else Smith.mt("c8a030", 0.0, 0.5), 7, 4)
	b.wire([v(-0.110, 0.158, 0.050), v(-0.112, 0.192, 0.080), v(-0.096, 0.180, 0.120), v(-0.080, 0.120, 0.122)], 0.0065, D2, 7, 4); b.cyl(v(-0.062, 0.030, -0.110), v(-0.096, 0.064, -0.040), 0.0150, WORKS, 16, 0.003); b.cyl(v(-0.058, 0.026, -0.118), v(-0.066, 0.034, -0.102), 0.0165, Smith.Y, 16, 0.003); antenna(b, v(0.120, 0.160, 0.020), 0.150)

## The size they were modelled at, and what became of it: longer legs, a slim waist, the shoulders up, the neck down.
const WAS := {hips = 0.970, thigh = 0.440, shin = 0.435, hipw = 0.132, aim = 0.408, neck = 0.562, shoulder = 0.226, armu = 0.285, arml = 0.355}
const NOW := {hips = 1.000, thigh = 0.425, shin = 0.465, hipw = 0.138, aim = 0.437, neck = 0.545, shoulder = 0.236, armu = 0.262, arml = 0.355}
static func fit(b, what: String) -> void:
	var a := 1.0
	match what:
		"armu": a = NOW.armu / WAS.armu
		"legu": a = NOW.thigh / WAS.thigh
		"legl": a = NOW.shin / WAS.shin
		"foot": a = (NOW.hips - NOW.thigh - NOW.shin) / (WAS.hips - WAS.thigh - WAS.shin)
		"torso":
			for i in b.v.size():
				var p: Vector3 = b.v[i]; var y := p.y; var k := lerpf(0.86, 1.0, smoothstep(0.10, 0.27, y)); p.x *= k; p.z *= lerpf(0.5, 1.0, k)
				p.y = y * (NOW.aim / WAS.aim if y > 0.0 else 1.0) if y < WAS.aim else NOW.aim + (y - WAS.aim) * (NOW.neck - NOW.aim) / (WAS.neck - WAS.aim); b.v[i] = p
			return
	for i in b.v.size(): if b.v[i].y < 0.0: b.v[i].y *= a
static func part(set_: String, what: String, left := false) -> Array:
	if set_ == "heavy": return load("res://dev/forge_loader.gd").part(what, left)
	if set_ == "base": return load("res://dev/forge_rcu.gd").part(what)
	var o := _part(WAS, set_, what); fit(o[0], what) # these sets are modelled at one size, brought to the proportions of the first, and scaled
	if what != "head": o[0].grow(Models.SCALE[set_]["torso" if what == "torso" else ("arms" if what.begins_with("arm") or what == "pad" else "legs")])
	return o
static func _part(q: Dictionary, set_: String, what: String) -> Array:
	match what:
		"head": return head(set_)
		"torso": return [torso(q, set_), null]
		"pelvis": return [pelvis(q, set_), null]
		"armu": return [armu(q, set_), null]
		"arml": return [arml(q, set_), null]
		"armb": return [arml(q, set_, false), null] # the same forearm without its fist, see grips() in forge_view.gd
		"pad": return [pad(q, set_), null]
		"legu": return [legu(q, set_), null]
		"legl": return [legl(q, set_), null]
	return [foot(q, set_), null]
