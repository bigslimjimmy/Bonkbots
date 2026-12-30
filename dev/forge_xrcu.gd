extends RefCounted
## Dev only: the first Xenobot, X-RCU-04, after the sheet with its proportions: a long crest swept back from the brow over one big eye, slim
## pale shells over black works, lit spines on the back, a waist of dark segments and legs that stand on their toes. Every measure is read off
## the owner's turnaround (requests/2026-12-30-turnaround.jpg): tool/lay.sh lays them side by side.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const Smith := preload("res://dev/smith.gd")
const Kit := preload("res://dev/forge_bots.gd")
const Man := preload("res://dev/forge_anthro.gd")
const Rcu := preload("res://dev/forge_rcu.gd")
const Old := preload("res://dev/forge_xeno.gd")
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A: Array = Smith.mt("ebe4ec", 0.0, 0.54, 1)
static var A1: Array = Smith.mt("f8f3f8", 0.0, 0.48, 1)
static var A2: Array = Smith.mt("c6bacb", 0.0, 0.58, 1)
static var B: Array = Smith.mt("ffffff", 0.10, 0.22, 2)      # violet glass
static var B2: Array = Smith.mt("b8b8b8", 0.10, 0.34, 2)
static var C = Smith.C; static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K
static var HIDE: Array = Smith.mt("17161a", 0.15, 0.50)
static var RING: Array = Smith.mt("2c2b30", 0.40, 0.40)
static var STEEL: Array = Smith.mt("6e6b74", 0.60, 0.40)
static var TOE: Array = Smith.mt("4b4850", 0.35, 0.50)
static var PEARL: Array = Smith.mt("b9b2bf", 0.25, 0.44)
static var DEEP: Array = Smith.mt("4a18a0", 0.0, 0.35, 3)     # light behind glass
static var VIOLET: Array = Smith.mt("7a3cff", 0.0, 0.35, 3)
static var PALE: Array = Smith.mt("d9c4ff", 0.0, 0.3, 3)
static var COPPER: Array = Smith.mt("a0492a", 0.2, 0.45)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)
static func under(secs: Array, t := 0.006) -> RefCounted: return soft(secs.map(func(e: Array) -> Array: var o := [e[0], maxf(0.003, e[1] - t), e[2] + t, e[3] - t, e[4]]; o.append(e[5] if e.size() > 5 else 0.0); return o))
static func on(b, Q, uu: float, y: float, t := 0.0) -> Transform3D: return Kit._on(b, Q, uu, y, t)
static func near(b, f: Transform3D, x: float, y: float) -> Transform3D: return f * Transform3D(Basis(), v(x, y, 0))
## A round light set flush: a dark ring, violet glass, a pale middle.
static func lamp(b, f: Transform3D, r: float, lit := true) -> void:
	var z := f.basis.z; b.hoop(f.origin + z * r * 0.12, z, r * 1.28, r * 0.30, r * 0.50, RING, 24, r * 0.08); b.ext(Man.ring(r, 20), -0.002, r * 0.16, VIOLET if lit else B, 0.0, f); b.ext(Man.ring(r * 0.62, 16), 0.0, r * 0.22, PALE if lit else B2, 0.0, f)
static func aerial(b, a: Vector3, d: Vector3, l: float, r := 0.0085) -> void:
	d = d.normalized(); b.hoop(a, d, r * 1.7, r * 0.7, r * 2.0, RING, 20, 0.002); b.cyl(a + d * 0.004, a + d * (l - 0.052), r * 0.92, RING, 12, 0.001, r * 0.60); b.cyl(a + d * (l - 0.056), a + d * (l - 0.046), r * 0.80, PEARL, 12, 0.001); b.cyl(a + d * (l - 0.048), a + d * l, r * 0.56, Smith.mt("ffffff", 0.0, 0.77, 7), 12, 0.0020, r * 0.40)

static func part(what: String) -> Array:
	var q: Dictionary = Models.frame(Models.whole("xeno", "base")); var b = Smith.new()
	match what:
		"head": head(b)
		"torso": torso(b, q)
		"neck": b = Old.neck(q, "stealth", HIDE, RING)
		"pelvis": pelvis(b, q)
		"armu": armu(b, q)
		"arml": fore(b, float(q.arml) - 0.105); Kit.hand(b, q.arml, 0.98, A, 0.98)
		"armb": fore(b, float(q.arml) - 0.105)
		"legu": legu(b, q)
		"legl": legl(b, q)
		"meta": meta(b, q)
		"foot": foot(b, q)
	return [b, null]
## A frame where a line meets the shell made last.
static func hit(b, o: Vector3, d: Vector3, lift := 0.0) -> Transform3D: return b.hit(o, d, lift)
static func turned(f: Transform3D, a: float) -> Transform3D: return f * Transform3D(Basis(Z, a), Vector3.ZERO)

# ---------------------------------------------------------------- torso
static func cage() -> Object: return Man.Cage.new({
	a1 = [0.056, 0.484, -0.158], a2 = [0.104, 0.508, -0.142], a3 = [0.108, 0.556, -0.106], a4 = [0.168, 0.552, -0.094], o1 = [0.174, 0.470, -0.112], b1 = [0.056, 0.368, -0.202], b2 = [0.124, 0.386, -0.194], b3 = [0.196, 0.362, -0.122],
	c1 = [0.066, 0.352, -0.196], c2 = [0.102, 0.306, -0.172], c3 = [0.116, 0.246, -0.128], d3 = [0.172, 0.296, -0.104], s4 = [0.202, 0.340, -0.040], s5 = [0.202, 0.336, 0.060], s6 = [0.196, 0.350, 0.140], e4 = [0.140, 0.252, -0.040], e5 = [0.138, 0.252, 0.060], e6 = [0.116, 0.256, 0.120],
	f0 = [0.052, 0.640, 0.060], f1 = [0.056, 0.644, 0.108], f2 = [0.152, 0.596, 0.112], f3 = [0.184, 0.470, 0.140], g1 = [0.052, 0.510, 0.214], g2 = [0.146, 0.500, 0.196], h1 = [0.052, 0.380, 0.222], h2 = [0.146, 0.366, 0.192], i1 = [0.052, 0.300, 0.176]})
static func torso(b, q: Dictionary) -> void:
	var y: float = q.aim; var c = cage(); var mid := v(0, 0.40, 0.02); var no := func(f: String) -> Array: return c.f(f).map(func(l: Array) -> Array: return l.map(func(i: int) -> int: return ~i))
	var Q := soft([[-0.080, 0.062, -0.060, 0.058, 2.3], [-0.020, 0.074, -0.076, 0.066, 2.3], [0.070, 0.082, -0.092, 0.076, 2.4], [0.150, 0.092, -0.102, 0.082, 2.4], [0.230, 0.104, -0.112, 0.092, 2.5], [0.330, 0.150, -0.160, 0.140, 2.6], [0.430, 0.150, -0.136, 0.150, 2.6], [0.500, 0.116, -0.100, 0.124, 2.4], [0.530, 0.070, -0.054, 0.070, 2.3]])
	b.body(Q, [-0.080, -0.050, -0.015, 0.03, 0.070, 0.110, 0.150, 0.190, 0.230, 0.280, 0.330, 0.380, 0.430, 0.470, 0.500, 0.530], 30, HIDE)
	var P := [[c.f("~a1 a1 b1 ~b1"), A1, 0.0040]]
	for g: int in 2:
		for e: Array in [["a1 a2 b2 b1|a2 o1 b3 b2|a2 a3 a4 o1", A, 0.0], ["b1 b2 c2 c1|b2 b3 d3 c2|c2 d3 c3|b3 s4 e4 d3|d3 e4 c3|s4 s5 e5 e4|s5 s6 e6 e5", A2, 0.0], ["f0 f1 f2|f1 f2 g2 g1|f2 f3 g2|g1 g2 h2 h1|g2 f3 s6 h2", A, 0.0], ["h1 h2 e6 i1|h2 s6 e6", A2, 0.0]]: P.append([c.f(e[0]) if g else no.call(e[0]), e[1], e[2]])
	b.plates(c.V, P, 0.0014, 0.018, 0.0046, 2, 0.60, mid)
	var at := func(x: float, y_: float, lift := 0.0) -> Transform3D: return b.hit(v(x, y_, -0.6), Z, lift)
	var back := func(x: float, y_: float, lift := 0.0) -> Transform3D: return b.hit(v(x, y_, 0.6), F, lift)
	# the light field in the middle, with its marks
	var o: Transform3D = at.call(0.0, 0.428, 0.0002); Rcu.inset(b, o, b.rect(0, 0, 0.080, 0.088, 0.006), 0.0045, A1, A1, 0.0026, 0.0004); for e: Array in [[-0.018, 0.024], [0.018, 0.024], [0.0, -0.022]]: b.paint(b.rect(e[0], e[1], 0.026 if e[1] > 0 else 0.056, 0.0045), Smith.mt("7fd8d8", 0.0, 0.4, 3), o, 0.0012)
	b.sten(36, o * v(0, 0.002, 0.0010), o.basis.z, 0.056, Y, D)
	for g: float in GG:
		Old.pit(b, turned(at.call(g * 0.124, 0.400, 0.0004), -g * 0.10), 0.0230, 0.0085, A2, A2, 0.12); var sl := turned(at.call(g * 0.090, 0.478, 0.0004), g * -0.72); b.ext(b.rect(0, 0, 0.052, 0.0095, 0.003), -0.002, 0.0014, B2, 0.0006, sl); b.ext(b.rect(0, 0, 0.044, 0.0050, 0.002), 0.0, 0.0019, B, 0.0, sl)
		for e: Array in [[0.150, 0.440], [0.080, 0.392], [0.150, 0.330]]: b.cap((at.call(g * e[0], e[1], 0.0002) as Transform3D).origin, F, 0.0036, D2)
		b.paint(b.rect(0, 0, 0.022, 0.0050), C, at.call(g * 0.140, 0.372, 0.0002), 0.0008); o = b.hit(v(g * 0.6, 0.292, 0.012), v(-g, 0, 0), 0.0); b.vents(o, 0.050, 0.030, 3, HIDE)
	# an arch over the belly with a violet shield under it, before the dark works
	var ar := [[0.032, 0.360, -0.200], [0.072, 0.338, -0.190], [0.098, 0.292, -0.166], [0.108, 0.240, -0.130]]; var ai := [[0.022, 0.330, -0.194], [0.052, 0.314, -0.186], [0.074, 0.276, -0.162], [0.082, 0.234, -0.130]]; var ad := {}; for i in 4: ad["p%d" % i] = ar[i]; ad["q%d" % i] = ai[i]
	var ac = Man.Cage.new(ad); b.slab(ac.V, ac.both("~p0 p0 q0 ~q0|p0 p1 q1 q0|p1 p2 q2 q1|p2 p3 q3 q2"), B2, 0.0, 0.022, 0.0050, 0.0, 1, 0.60, v(0, 0.28, 0))
	b.hull([v(-0.060, 0.330, -0.150), v(0.060, 0.330, -0.150), v(-0.084, 0.250, -0.120), v(0.084, 0.250, -0.120), v(-0.050, 0.318, -0.172), v(0.050, 0.318, -0.172), v(-0.060, 0.230, -0.124), v(0.060, 0.230, -0.124)], HIDE, 0.005)
	b.hull([v(-0.046, 0.306, -0.176), v(0.046, 0.306, -0.176), v(-0.050, 0.290, -0.172), v(0.050, 0.290, -0.172), v(-0.030, 0.224, -0.142), v(0.030, 0.224, -0.142), v(-0.044, 0.300, -0.150), v(0.044, 0.300, -0.150), v(-0.030, 0.226, -0.120), v(0.030, 0.226, -0.120)], B2, 0.0060); var hf: Transform3D = Kit.fz(b, 0.290, -0.172, 0.224, -0.142, 0.262); b.ext([u(-0.030, 0.018), u(0.030, 0.018), u(0.018, -0.026), u(-0.018, -0.026)], -0.002, 0.0012, DEEP, 0.0, hf); for i in 2: b.ext(b.rect(0, 0.006 - i * 0.014, 0.038 - i * 0.012, 0.0032, 0.001), 0.0, 0.0018, VIOLET, 0.0, hf)
	# the arm hangs in a round ring that lies in the flank; above it the ring grows into a yoke, seen from the front as a pillar beside the neck
	for g: float in GG:
		var h := v(g * 0.160, y - 0.006, 0.030); var ax := v(g, 0.10, 0.0).normalized(); b.hoop(h, ax, 0.156, 0.036, 0.026, A, 44, 0.0070); b.hoop(h - ax * 0.007, ax, 0.121, 0.011, 0.028, RING, 38, 0.003); b.hoop(h - ax * 0.018, ax, 0.111, 0.024, 0.024, HIDE, 36, 0.004); b.cyl(h - ax * 0.056, h - ax * 0.020, 0.090, HIDE, 30, 0.004); b.hoop(h - ax * 0.014, ax, 0.078, 0.014, 0.020, RING, 28, 0.003)
		var d := {}; var fs := PackedStringArray(); var n := 9
		for i in n:
			var a := deg_to_rad(lerpf(34.0, 146.0, i / float(n - 1))); var dir := v(0, sin(a), -cos(a))
			for e: Array in [["p", 0.106, 0.140], ["q", 0.114, 0.155], ["r", 0.158, 0.155], ["s", 0.170, 0.146]]: d["%s%d" % [e[0], i]] = [g * e[1], h.y + dir.y * e[2], h.z + dir.z * e[2]]
			if i: fs.append("p%d q%d q%d p%d|q%d r%d r%d q%d|r%d s%d s%d r%d" % [i - 1, i - 1, i, i, i - 1, i - 1, i, i, i - 1, i - 1, i, i])
		var yc = Man.Cage.new(d); b.slab(yc.V, yc.f("|".join(fs)), A, 0.0, 0.026, 0.0050, 0.0, 1, 0.75, v(g * 0.138, h.y, h.z)); b.slab(yc.V, yc.f("|".join(fs)), HIDE, 0.004, 0.030, 0.003, -0.020, 1, 0.75, v(g * 0.138, h.y, h.z))
		var a2 := deg_to_rad(33.0); var lf: Transform3D = b.face(v(g * 0.137, h.y + sin(a2) * 0.158, h.z - cos(a2) * 0.158), v(0, sin(a2), -cos(a2))); b.hull([v(-0.028, 0.014, 0.0), v(0.028, 0.014, 0.0), v(-0.024, -0.018, 0.0), v(0.024, -0.018, 0.0), v(-0.022, 0.010, 0.010), v(0.022, 0.010, 0.010), v(-0.019, -0.013, 0.010), v(0.019, -0.013, 0.010)].map(func(p: Vector3) -> Vector3: return lf * p), B2, 0.0040); b.ext(b.rect(0, -0.001, 0.028, 0.014, 0.003), 0.008, 0.0112, B, 0.0010, lf)
		b.seam(v(g * 0.114, h.y + 0.1556, h.z), v(g * 0.158, h.y + 0.1556, h.z), Y, 0.0022)
		# the works of the waist
		for e: Array in [[0.112, 0.232, -0.086, 0.088, -0.072, 0.0110, RING], [0.122, 0.236, -0.048, 0.098, -0.042, 0.0130, HIDE], [0.124, 0.236, -0.006, 0.102, -0.006, 0.0120, RING], [0.120, 0.236, 0.036, 0.098, 0.030, 0.0130, HIDE], [0.108, 0.232, 0.074, 0.084, 0.060, 0.0120, RING]]: Old.horn(b, [v(g * e[0], e[1], e[2]), v(g * lerpf(e[0], e[3], 0.62), 0.160, lerpf(e[2], e[4], 0.5)), v(g * e[3], 0.080, e[4]), v(g * (e[3] - 0.002), -0.004, e[4] * 0.96)], [e[5] * 0.8, e[5], e[5], e[5] * 0.8], e[6], 10)
		Rcu.plug(b, [v(g * 0.078, 0.226, -0.112), v(g * 0.076, 0.150, -0.112), v(g * 0.072, 0.080, -0.100), v(g * 0.072, 0.010, -0.084)], 0.0065, COPPER if g < 0 else RING)
	# the belly: dark segments, each a shallow chevron
	for i in 5: var y1 := 0.222 - i * 0.045; var w := 0.058 - i * 0.003; var z := -0.132 + i * 0.0085; b.hull([v(-w, y1, z + 0.010), v(w, y1, z + 0.010), v(-w * 0.55, y1 - 0.004, z), v(w * 0.55, y1 - 0.004, z), v(-w, y1 - 0.028, z + 0.016), v(w, y1 - 0.028, z + 0.016), v(-w * 0.5, y1 - 0.040, z + 0.007), v(w * 0.5, y1 - 0.040, z + 0.007), v(-w - 0.022, y1 + 0.004, z + 0.050), v(w + 0.022, y1 + 0.004, z + 0.050), v(-w - 0.022, y1 - 0.022, z + 0.055), v(w + 0.022, y1 - 0.022, z + 0.055)], RING if i % 2 == 0 else HIDE, 0.0050)
	for i in 5: b.hull([v(-0.034, 0.214 - i * 0.045, 0.074 - i * 0.003), v(0.034, 0.214 - i * 0.045, 0.074 - i * 0.003), v(-0.026, 0.182 - i * 0.045, 0.100 - i * 0.005), v(0.026, 0.182 - i * 0.045, 0.100 - i * 0.005), v(-0.056, 0.206 - i * 0.045, 0.050), v(0.056, 0.206 - i * 0.045, 0.050), v(-0.050, 0.176 - i * 0.045, 0.060), v(0.050, 0.176 - i * 0.045, 0.060)], RING if i % 2 else HIDE, 0.0050)
	Man.collar(b, RING, 0.492, 0.552, 0.10, 1.10)
	# the back: a violet spine in a pale frame, a handle above it, two round pits
	b.hull([v(-0.060, 0.504, 0.180), v(0.060, 0.504, 0.180), v(-0.062, 0.494, 0.226), v(0.062, 0.494, 0.226), v(-0.062, 0.380, 0.236), v(0.062, 0.380, 0.236), v(-0.052, 0.286, 0.186), v(0.052, 0.286, 0.186), v(-0.050, 0.290, 0.130), v(0.050, 0.290, 0.130)], A, 0.0080); var sp: Transform3D = Kit.fz(b, 0.494, 0.226, 0.380, 0.236, 0.440); b.ext(b.rect(0, 0, 0.084, 0.108, 0.010), -0.004, 0.0010, B2, 0.0, sp); for i in 4: b.blk(sp * v(0, 0.039 - i * 0.026, 0.003), v(0.070, 0.015, 0.010), B, 0.0035, sp.basis.get_euler())
	sp = Kit.fz(b, 0.380, 0.236, 0.286, 0.186, 0.334); b.ext([u(-0.042, 0.050), u(0.042, 0.050), u(0.036, -0.040), u(-0.036, -0.040)], -0.004, 0.0010, B2, 0.0, sp); for i in 3: b.blk(sp * v(0, 0.032 - i * 0.026, 0.003), v(0.066 - i * 0.004, 0.015, 0.010), B, 0.0035, sp.basis.get_euler())
	o = b.face((c.V[c.id.f1] + c.V[c.id.g1]) * v(0, 0.5, 0.5) + v(0, 0, 0.002), v(0, 0.62, 0.78)); b.hull([v(-0.058, 0.640, 0.104), v(0.058, 0.640, 0.104), v(-0.058, 0.512, 0.210), v(0.058, 0.512, 0.210), v(-0.056, 0.630, 0.070), v(0.056, 0.630, 0.070), v(-0.056, 0.500, 0.150), v(0.056, 0.500, 0.150)], A, 0.0070); o.origin = v(0, 0.576, 0.157) + o.basis.z * 0.0006
	b.wire([o * v(-0.032, 0.036, 0.004), o * v(0.032, 0.036, 0.004), o * v(0.034, -0.032, 0.004)], 0.0050, B, 7, 3); b.wire([o * v(-0.032, 0.036, 0.004), o * v(-0.034, -0.032, 0.004), o * v(-0.014, -0.032, 0.004), o * v(-0.012, 0.004, 0.004), o * v(0.012, 0.004, 0.004), o * v(0.014, -0.032, 0.004), o * v(0.034, -0.032, 0.004)], 0.0050, B, 7, 3)
	for g: float in GG:
		o = back.call(g * 0.112, 0.396, 0.0004); b.hoop(o.origin, o.basis.z, 0.0300, 0.0080, 0.0100, A2, 28, 0.002); b.cyl(o.origin - o.basis.z * 0.004, o.origin + o.basis.z * 0.0010, 0.0225, RING, 24, 0.0); b.hoop(o.origin, o.basis.z, 0.0150, 0.0040, 0.0050, STEEL, 20, 0.001)
		var e1: Transform3D = back.call(g * 0.150, 0.330, 0.0004); var e2: Transform3D = back.call(g * 0.086, 0.300, 0.0004); b.wire([e1.origin, (e1.origin + e2.origin) * 0.5 + Z * 0.004, e2.origin], 0.0060, B, 7, 4); b.cap((back.call(g * 0.100, 0.470, 0.0002) as Transform3D).origin, Z, 0.0040, D2)
	spines(b)
## Four pairs of spines in pale sockets: two up beside the head, one out over the back, one straight back, one down.
static func spines(b) -> void:
	for g: float in GG:
		for e: Array in [[0.120, 0.600, 0.116, 0.26, 1.0, 0.62, 0.285, 0.0095], [0.116, 0.500, 0.196, 0.46, 0.66, 0.80, 0.250, 0.0100], [0.090, 0.440, 0.214, 0.16, 0.24, 1.0, 0.190, 0.0085], [0.112, 0.346, 0.186, 0.14, -0.50, 1.0, 0.185, 0.0085]]:
			var a := v(g * e[0], e[1], e[2]); var d := v(g * e[3], e[4], e[5]).normalized(); b.cyl(a - d * 0.016, a + d * 0.014, e[7] * 2.7, A, 22, 0.004); b.cyl(a + d * 0.012, a + d * 0.030, e[7] * 1.9, PEARL, 20, 0.003); aerial(b, a + d * 0.018, d, e[6], e[7])

# ---------------------------------------------------------------- hips: a V in front, a V behind, joined in an arch over either thigh
static func pelvis(b, q: Dictionary) -> void:
	var w: float = q.hipw; b.octs([[-0.084, 0.028, -0.064, 0.060, 0.012, 0.012], [-0.040, 0.046, -0.100, 0.096, 0.018, 0.018], [0.030, 0.080, -0.110, 0.104, 0.024, 0.024], [0.100, 0.092, -0.096, 0.092, 0.026, 0.026]], HIDE, 0.005)
	var c = Man.Cage.new({u0 = [0.042, 0.098, -0.148], u1 = [0.096, 0.150, -0.124], u2 = [0.146, 0.178, -0.070], u3 = [0.158, 0.182, 0.008], u4 = [0.146, 0.178, 0.076], u5 = [0.096, 0.152, 0.116], u6 = [0.042, 0.098, 0.136],
		l0 = [0.076, 0.044, -0.156], l1 = [0.118, 0.102, -0.128], l2 = [0.160, 0.138, -0.072], l3 = [0.172, 0.136, 0.008], l4 = [0.160, 0.138, 0.078], l5 = [0.118, 0.102, 0.122], l6 = [0.076, 0.044, 0.144],
		p1 = [0.040, -0.054, -0.128], p2 = [0.028, -0.096, -0.084], k0 = [0.092, 0.036, -0.112], k1 = [0.056, -0.056, -0.084], k2 = [0.036, -0.094, -0.050], r1 = [0.040, -0.054, 0.114], r2 = [0.028, -0.096, 0.070], n0 = [0.092, 0.036, 0.100], n1 = [0.056, -0.056, 0.072], n2 = [0.036, -0.094, 0.040]})
	var mid := v(0, 0.06, 0); b.slab(c.V, c.both("~u0 u0 l0 ~l0|~l0 l0 p1 ~p1|~p1 p1 p2 ~p2|u0 u1 l1 l0|u1 u2 l2 l1|u2 u3 l3 l2|u3 u4 l4 l3|u4 u5 l5 l4|u5 u6 l6 l5|~u6 u6 l6 ~l6|~l6 l6 r1 ~r1|~r1 r1 r2 ~r2|l0 l1 k0|l0 k0 k1 p1|p1 k1 k2 p2|l6 l5 n0|l6 n0 n1 r1|r1 n1 n2 r2"), A, 0.0, 0.018, 0.0060, 0.0, 1, 0.80, mid)
	var o: Transform3D = Kit.fz(b, 0.098, -0.148, 0.044, -0.156, 0.066, 0.0); o.origin.z -= 0.0002; b.sten(2, o * v(0, -0.006, 0.0008), o.basis.z, 0.060); b.paint(b.rect(0, 0.014, 0.030, 0.0065), C, o, 0.0008)
	for g: float in GG: b.seam(v(g * 0.066, 0.119, -0.1400), v(g * 0.094, 0.074, -0.1446), v(g * 0.35, 0, -1), 0.0024); b.seam(v(g * 0.066, 0.121, 0.1290), v(g * 0.094, 0.074, 0.1346), v(g * 0.35, 0, 1), 0.0024)
	o = Kit.fz(b, 0.044, -0.156, -0.054, -0.128, 0.0); b.seam(o * v(-0.054, -0.012, 0.0006), o * v(0.054, -0.012, 0.0006), o.basis.z, 0.0022); b.sten(8, o * v(0, 0.014, 0.0008), o.basis.z, 0.050)
	for g: float in GG:
		Rcu.drum(b, v(g * 0.050, 0, 0), v(g * (w - 0.036), 0, 0), 0.060, 4)
		for i in 6: var a := -0.70 + i * 0.28; Old.horn(b, [v(g * 0.074, 0.092, a * 0.120), v(g * 0.116, 0.052, a * 0.132), v(g * 0.112, -0.020, a * 0.124), v(g * 0.060, -0.084, a * 0.070)], [0.0090, 0.0140, 0.0135, 0.0070], HIDE if i % 2 else RING, 9)

# ---------------------------------------------------------------- arms
## A round cap over the shoulder, open toward the chest so that the joint with its light shows.
const CAP := [[-0.118, 0.018, -0.030, 0.030, 2.2, 0.060], [-0.096, 0.036, -0.054, 0.054, 2.3, 0.060], [-0.066, 0.049, -0.072, 0.072, 2.4, 0.058], [-0.020, 0.057, -0.082, 0.082, 2.5, 0.055], [0.028, 0.058, -0.080, 0.080, 2.5, 0.046], [0.064, 0.048, -0.060, 0.060, 2.4, 0.034], [0.084, 0.026, -0.032, 0.032, 2.2, 0.022], [0.089, 0.008, -0.010, 0.010, 2.0, 0.018]]
static func armu(b, q: Dictionary) -> void:
	var l: float = q.armu; Rcu.drum(b, v(-0.074, 0, 0), v(-0.020, 0, 0), 0.052, 3); b.ball_(Vector3.ZERO, 0.056, HIDE, 1.0, 22, 11)
	var Q := soft(CAP); b.shell(Q, [[-0.110, 0.12, 0.38], [-0.092, 0.09, 0.41], [-0.066, 0.065, 0.435], [-0.036, 0.04, 0.46], [-0.004, 0.02, 0.48], [0.026, -0.03, 0.53], [0.052, -0.10, 0.60], [0.072, -0.17, 0.67], [0.083, -0.22, 0.72]], 28, 0.0036, A, 0.016, I, 0.0040); b.cyl(v(0.018, 0.080, 0), v(0.018, 0.0915, 0), 0.020, A, 18, 0.004); b.shell(under(CAP, 0.010), [[-0.108, 0.13, 0.37], [-0.036, 0.05, 0.45], [0.026, -0.02, 0.52], [0.074, -0.16, 0.66]], 18, 0.0, HIDE, 0.004)
	for g: float in GG: b.cyl(v(-0.010, 0, g * 0.030), v(-0.010, 0, g * 0.066), 0.044, HIDE, 26, 0.004); var f0: Transform3D = b.face(v(-0.008, 0.004, g * 0.0665), Z * g); Old.pit(b, f0, 0.0215, 0.0270, PALE, B2, 0.25) # the joint, lit at both ends
	var f := on(b, Q, 0.25, 0.004, 0.0038); Rcu.inset(b, f, b.rect(0, 0, 0.056, 0.060, 0.012), 0.008, A, A2, 0.0034); b.ext(b.rect(0, 0, 0.030, 0.034, 0.007), 0.0, 0.0016, A1, 0.0006, f); b.paint(b.rect(0, -0.022, 0.018, 0.0045), C, f, 0.0012)
	Old.horn(b, [v(0.004, -0.04, 0), v(0.002, -0.15, 0), v(0, -l, 0)], [0.036, 0.029, 0.027], HIDE, 16)
	# upper arm: a slim plate outside and one inside, a gap with a rod between them
	b.octs([Kit.ob(-0.092, -0.034, 0.038, -0.038, 0.046, 0.010), Kit.ob(-0.104, -0.040, 0.044, -0.044, 0.054, 0.012), Kit.ob(-0.180, -0.038, 0.042, -0.042, 0.050, 0.012), Kit.ob(-0.196, -0.032, 0.036, -0.034, 0.042, 0.010)], A, 0.0065); b.octs([Kit.ob(-0.098, -0.026, 0.030, -0.060, -0.046, 0.005), Kit.ob(-0.186, -0.024, 0.028, -0.058, -0.044, 0.005)], A2, 0.0045)
	Rcu.inset(b, b.face(v(0.0432, -0.142, 0.004), X), b.rect(0, 0, 0.050, 0.056, 0.008), 0.006, A, A2, 0.0024); b.paint(b.rect(0, 0.010, 0.020, 0.006), C, b.face(v(0.0432, -0.142, 0.004), X), 0.0008); Rcu.slot(b, b.face(v(0.002, -0.142, 0.0528), Z), 0.034, 0.008, HIDE); b.sten(12, v(0.0440, -0.158, 0.004), X, 0.034)
	b.hoop(v(0.001, -0.206, 0), Y, 0.0390, 0.010, 0.012, RING, 24, 0.003); b.blk(v(0.004, -0.226, 0.030), v(0.026, 0.056, 0.012), A2, 0.004); for g: float in GG: b.cyl(v(g * 0.022, -0.206, -0.022), v(g * 0.024, -l, -0.020), 0.0085, RING, 12, 0.001)
	joint(b, v(0, -l, 0), 0.0350, 0.040)
static func joint(b, p: Vector3, r: float, w: float, m: Array = STEEL) -> void:
	b.ball_(p, r * 0.98, HIDE, 1.0, 20, 10); b.cyl(p - X * w, p + X * w, r * 0.74, RING, 22, 0.003); for i in 5: var a := i * PI / 5.0; b.hoop(p, v(0, cos(a), sin(a)), r * 1.02, r * 0.18, r * 0.24, K, 24, 0.002)
	for g: float in GG: Rcu.cover(b, p + X * g * w * 0.92, X * g, r * 0.86, r * 0.28, m, RING)
## Forearm, elbow at the origin, wrist at -w: one long shell that runs out in a blade behind the elbow.
static func fore(b, w: float) -> void:
	Old.horn(b, [v(0, -0.010, 0), v(0, -0.12, 0), v(0, -w - 0.006, 0)], [0.027, 0.026, 0.023], HIDE, 14)
	var c = Man.Cage.new({a1 = [0.026, -0.036, -0.056], a2 = [0.058, -0.030, -0.026], a3 = [0.060, 0.006, 0.030], a4 = [0.046, 0.058, 0.074], a5 = [0.022, 0.060, 0.082], b1 = [0.026, -0.082, -0.062], b2 = [0.060, -0.084, -0.026], b3 = [0.060, -0.080, 0.036], b5 = [0.026, -0.066, 0.078], c1 = [0.022, -0.166, -0.046], c2 = [0.046, -0.166, -0.020], c3 = [0.046, -0.166, 0.026], c5 = [0.020, -0.166, 0.050],
		d1 = [0.018, -w + 0.004, -0.036], d2 = [0.035, -w + 0.004, -0.015], d3 = [0.035, -w + 0.004, 0.018], d5 = [0.018, -w + 0.004, 0.036]})
	b.plates(c.V, [[c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|~c1 c1 d1 ~d1|a1 a2 b2 b1|b1 b2 c2 c1|c1 c2 d2 d1|a2 a3 b3 b2|b2 b3 c3 c2|c2 c3 d3 d2|a3 a4 a5 b5 b3|b3 b5 c5 c3|c3 c5 d5 d3|~b5 b5 c5 ~c5|~c5 c5 d5 ~d5"), A, 0.0]], 0.0, 0.014, 0.0046, 2, 0.55, v(0, -0.10, 0))
	var f := hit(b, v(0.5, -0.070, 0.020), -X, 0.0004); Old.pit(b, turned(f, 0.10), 0.0100, 0.0190, HIDE, RING, 0.15); f = hit(b, v(0.5, -0.108, -0.012), -X, 0.0004); Old.pit(b, f, 0.0085, 0.0120, HIDE, A2, 0.15); f = hit(b, v(0.5, -0.166, 0.002), -X, 0.0002); Rcu.inset(b, f, b.rect(0, 0, 0.030, 0.060, 0.008), 0.005, A, A2, 0.0024); b.paint(b.rect(0, 0.012, 0.011, 0.014), C, f, 0.0008)
	f = hit(b, v(0.0, -0.140, -0.5), Z, 0.0002); Rcu.inset(b, f, b.rect(0, 0, 0.034, 0.090, 0.007), 0.004, A, A2, 0.0022); f = hit(b, v(0.0, -0.130, 0.5), F, 0.0002); b.ext([u(-0.012, 0.010), u(0.012, 0.010), u(0.006, -0.012), u(-0.006, -0.012)], -0.001, 0.0010, RING, 0.0, f)
	b.hoop(v(0.002, -w + 0.004, 0), Y, 0.0345, 0.012, 0.012, RING, 26, 0.004); b.hoop(v(0.002, -w - 0.010, 0), Y, 0.0305, 0.010, 0.010, HIDE, 26, 0.003)

# ---------------------------------------------------------------- legs: slim shells of one piece over dark works
static func legu(b, q: Dictionary) -> void:
	var l: float = q.thigh; Rcu.drum(b, v(-0.050, 0, 0), v(0.036, 0, 0), 0.060, 5); Old.horn(b, [v(0, 0, 0), v(0.004, -0.15, 0.0), v(0, -l, 0)], [0.052, 0.046, 0.038], HIDE, 18)
	var c = Man.Cage.new({t0 = [0.046, 0.099, -0.012], a1 = [0.054, 0.062, -0.068], a2 = [0.068, 0.012, -0.094], a3 = [0.074, -0.080, -0.116], a4 = [0.074, -0.215, -0.122], a5 = [0.066, -0.292, -0.112], a6 = [0.056, -0.344, -0.066], b0 = [0.032, 0.070, -0.044], b2 = [0.030, 0.006, -0.090], b3 = [-0.018, -0.046, -0.102], b4 = [-0.034, -0.100, -0.110], b5 = [-0.034, -0.215, -0.114], b6 = [-0.028, -0.288, -0.106],
		o1 = [0.077, 0.028, -0.006], o2 = [0.086, -0.080, -0.016], o3 = [0.085, -0.215, -0.020], o4 = [0.070, -0.338, -0.004], r1 = [0.054, 0.062, 0.050], r2 = [0.068, 0.022, 0.082], r3 = [0.074, -0.064, 0.102], r4 = [0.072, -0.215, 0.092], r5 = [0.064, -0.292, 0.074], r6 = [0.056, -0.344, 0.052], s1 = [0.032, 0.070, 0.030], s2 = [0.030, 0.014, 0.078], s3 = [-0.018, -0.046, 0.094], s4 = [-0.034, -0.100, 0.096], s5 = [-0.032, -0.215, 0.086], s6 = [-0.028, -0.288, 0.070],
		i4 = [-0.052, -0.098, -0.058], i5 = [-0.066, -0.150, -0.006], i6 = [-0.064, -0.235, -0.010], i7 = [-0.048, -0.336, -0.006], i8 = [-0.052, -0.098, 0.050]})
	b.plates(c.V, [[c.f("t0 b0 a1|a1 b0 b2 a2|a2 b2 b3 a3|a3 b3 b4 b5 a4|a4 b5 b6 a5|t0 a1 a2 o1|a2 a3 o2 o1|a3 a4 o3 o2|a4 a5 a6 o4 o3|t0 o1 r2 r1|o1 o2 r3 r2|o2 o3 r4 r3|o3 o4 r6 r5 r4|t0 r1 s1|r1 r2 s2 s1|r2 r3 s3 s2|r3 r4 s5 s4 s3|r4 r5 s6 s5|t0 s1 b0|b3 i4 b4|b4 i4 i5|b4 i5 i6 b5|b5 i6 i7 b6|s3 s4 i8|s4 i5 i8|s4 s5 i6 i5|s5 s6 i7 i6|i4 i8 i5"), A, 0.0]], 0.0, 0.016, 0.0050, 2, 0.62, v(0.005, -0.12, -0.01))
	for i in 5: var a := -0.66 + i * 0.33; Old.horn(b, [v(0.010, 0.046, a * 0.100), v(-0.034, 0.004, a * 0.124), v(-0.046, -0.070, a * 0.110), v(-0.030, -0.150, a * 0.070)], [0.0100, 0.0160, 0.0160, 0.0080], RING if i % 2 else HIDE, 9)
	# the hip: a lens in a violet housing that runs out in a long wedge down the thigh
	var f := hit(b, v(0.5, 0.000, -0.004), -X, 0.0002); b.hoop(f.origin, f.basis.z, 0.0520, 0.0120, 0.0140, B2, 32, 0.0040); b.cyl(f.origin - f.basis.z * 0.006, f.origin + f.basis.z * 0.0020, 0.0420, B, 30, 0.0); Old.pit(b, Transform3D(f.basis, f.origin + f.basis.z * 0.0018), 0.0230, 0.0350, Smith.mt("5fc8c0", 0.0, 0.25, 3), B2, 0.30)
	f = hit(b, v(0.5, -0.118, -0.002), -X, 0.0003); b.ext([u(-0.026, 0.058), u(0.026, 0.058), u(0.017, -0.052), u(-0.017, -0.052)].map(func(p: Vector2) -> Vector2: return p * u(1, 1)), -0.004, 0.0018, B2, 0.0012, f); f = hit(b, v(0.5, -0.268, -0.010), -X, 0.0002); Rcu.inset(b, f, b.rect(0, 0, 0.050, 0.040, 0.010), 0.005, A, A2, 0.0024); b.sten(12, f * v(0, 0, 0.0008), f.basis.z, 0.030)
	f = hit(b, v(0.020, -0.246, -0.5), Z, 0.0002); Rcu.inset(b, f, b.rect(0, 0, 0.052, 0.030, 0.005), 0.0035, A, A1, 0.0020); b.sten(2, f * v(0, 0, 0.0008), f.basis.z, 0.040); b.seams(range(5).map(func(i: int) -> Vector3: return hit(b, v(lerpf(-0.030, 0.068, i / 4.0), -0.168, -0.5), Z, 0.0002).origin), F, 0.0020); f = hit(b, v(0.020, -0.190, 0.5), F, 0.0002); b.vents(f, 0.040, 0.060, 4, HIDE)
	for e: Array in [[0.052, -0.120], [-0.016, -0.196], [0.052, -0.196]]: b.cap(hit(b, v(e[0], e[1], -0.5), Z, 0.0002).origin, F, 0.0038, D2)
	# the knee: a dark drum with a grey block in front
	for g: float in GG: b.hull([v(g * 0.026, -0.300, -0.048), v(g * 0.026, -0.300, 0.036), v(g * 0.050, -0.300, -0.048), v(g * 0.050, -0.300, 0.036), v(g * 0.034, -l - 0.022, -0.030), v(g * 0.034, -l - 0.022, 0.030), v(g * 0.054, -l - 0.022, -0.028), v(g * 0.054, -l - 0.022, 0.028)], RING, 0.006); b.hoop(v(g * 0.050, -l, 0.0), X, 0.0640, 0.014, 0.020, HIDE, 34, 0.004); Rcu.cover(b, v(g * 0.056, -l, 0.0), X * g, 0.0500, 0.012, RING, STEEL)
	b.cyl(v(-0.048, -l, 0), v(0.048, -l, 0), 0.0520, HIDE, 26, 0.003); for i in 6: var a := i * PI / 6.0; b.hoop(v(0, -l, 0), v(0, cos(a), sin(a)), 0.0560, 0.0090, 0.0120, RING if i % 2 else K, 28, 0.003)
static func legl(b, q: Dictionary) -> void:
	var l: float = q.shin; b.hull([v(-0.028, 0.050, -0.056), v(0.028, 0.050, -0.056), v(-0.032, 0.034, -0.076), v(0.032, 0.034, -0.076), v(-0.032, -0.026, -0.080), v(0.032, -0.026, -0.080), v(-0.028, -0.050, -0.066), v(0.028, -0.050, -0.066), v(-0.034, 0.030, -0.040), v(0.034, 0.030, -0.040), v(-0.034, -0.046, -0.040), v(0.034, -0.046, -0.040)], STEEL, 0.0090) # kneecap, grey
	b.seam(v(-0.030, 0.012, -0.0782), v(0.030, 0.012, -0.0782), F, 0.0022); Old.horn(b, [v(0, -0.02, 0), v(0, -0.16, 0.000), v(0, -l, 0)], [0.040, 0.032, 0.030], HIDE, 16)
	var c = Man.Cage.new({a1 = [0.044, -0.054, -0.060], a2 = [0.062, -0.044, -0.014], a3 = [0.060, -0.050, 0.034], a4 = [0.040, -0.058, 0.050], b1 = [0.042, -0.116, -0.064], b2 = [0.063, -0.112, -0.006], b3 = [0.058, -0.112, 0.050], b4 = [0.038, -0.116, 0.068], c1 = [0.036, -0.184, -0.056], c2 = [0.050, -0.178, -0.012], c3 = [0.046, -0.174, 0.034], c4 = [0.032, -0.172, 0.046], d1 = [0.028, -0.246, -0.046], d2 = [0.042, -0.240, -0.022]})
	b.plates(c.V, [[c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|a1 a2 b2 b1|b1 b2 c2 c1|a2 a3 b3 b2|b2 b3 c3 c2|a3 a4 b4 b3|b3 b4 c4 c3|~a4 a4 b4 ~b4|~b4 b4 c4 ~c4|c1 c2 d2 d1|~c1 c1 d1 ~d1"), A, 0.0]], 0.0, 0.013, 0.0046, 2, 0.60, v(0, -0.12, 0))
	var f := hit(b, v(0, -0.118, 0.5), F, 0.0002); Rcu.inset(b, f, b.rect(0, 0, 0.050, 0.044, 0.008), 0.005, A, A2, 0.0024); f = hit(b, v(0, -0.150, -0.5), Z, 0.0002); Rcu.slot(b, f, 0.036, 0.007, HIDE); for g: float in GG: f = hit(b, v(g * 0.5, -0.118, 0.010), X * -g, 0.0002); Old.pit(b, f, 0.0120, 0.0180, HIDE if g < 0 else B, RING, 0.2); b.cap(hit(b, v(g * 0.5, -0.080, -0.030), X * -g, 0.0002).origin, X * g, 0.0038, D2)
	b.ram(v(0, -0.150, 0.036), v(0, -l + 0.020, 0.034), 0.0150, 0.5); for g: float in GG: b.hull([v(g * 0.018, -0.170, -0.030), v(g * 0.038, -0.170, -0.030), v(g * 0.018, -0.170, 0.024), v(g * 0.038, -0.170, 0.024), v(g * 0.022, -l - 0.012, -0.022), v(g * 0.040, -l - 0.012, -0.022), v(g * 0.022, -l - 0.012, 0.022), v(g * 0.040, -l - 0.012, 0.022)], HIDE, 0.006)
	b.cyl(v(-0.046, -l, 0), v(0.046, -l, 0), 0.0420, RING, 26, 0.003); for i in 5: var a := i * PI / 5.0; b.hoop(v(0, -l, 0), v(0, cos(a), sin(a)), 0.0470, 0.008, 0.011, K, 26, 0.002)
static func meta(b, q: Dictionary) -> void:
	var l: float = q.meta; Old.horn(b, [v(0, -0.050, -0.010), v(0, -0.16, -0.020), v(0, -l, 0)], [0.030, 0.027, 0.030], HIDE, 16)
	# round at the hock, slim in the shaft, a little wider again over the ankle
	var c = Man.Cage.new({c0 = [0.055, 0.030, -0.054], c1 = [0.052, 0.058, -0.022], c2 = [0.052, 0.062, 0.024], c3 = [0.055, 0.036, 0.058], c4 = [0.058, -0.012, 0.070], c5 = [0.056, -0.056, 0.060], c9 = [0.058, -0.022, -0.066], m0 = [0.064, 0.000, 0.000], m1 = [0.062, -0.066, -0.006], f1 = [0.030, -0.054, -0.070], f2 = [0.032, -0.102, -0.076], f3 = [0.029, -0.185, -0.070], f4 = [0.032, -l + 0.026, -0.088], f5 = [0.028, -l + 0.012, -0.076],
		s2 = [0.054, -0.112, -0.028], s3 = [0.044, -0.185, -0.028], s4 = [0.050, -l + 0.026, -0.036], s5 = [0.044, -l + 0.012, -0.030], b1 = [0.036, -0.082, 0.056], b2 = [0.034, -0.120, 0.034], b3 = [0.028, -0.185, 0.012], b4 = [0.032, -l + 0.026, 0.020], b5 = [0.028, -l + 0.012, 0.018]})
	b.plates(c.V, [[c.both("c0 c1 m0|c1 c2 m0|c2 c3 m0|c3 c4 m0|c4 c5 m0|c5 m1 m0|m1 c9 m0|c9 c0 m0|c9 m1 s2 f2 f1|f2 s2 s3 f3|f3 s3 s4 f4|f4 s4 s5 f5|m1 c5 b1 b2 s2|s2 b2 b3 s3|s3 b3 b4 s4|s4 b4 b5 s5|~f1 f1 f2 ~f2|~f2 f2 f3 ~f3|~f3 f3 f4 ~f4|~f4 f4 f5 ~f5|c5 ~c5 ~b1 b1|~b1 b1 b2 ~b2"), A, 0.0]], 0.0, 0.012, 0.0046, 2, 0.60, v(0, -0.06, 0))
	var f := hit(b, v(0, -0.120, -0.5), Z, 0.0002); b.seam(f * v(-0.028, 0, 0.0004), f * v(0.028, 0, 0.0004), F, 0.0022); f = hit(b, v(0, -0.165, -0.5), Z, 0.0002); b.sten(8, f * v(0, 0, 0.0008), f.basis.z, 0.036); f = hit(b, v(0, -l + 0.050, -0.5), Z, 0.0002); Rcu.slot(b, f, 0.034, 0.007, HIDE)
	for g: float in GG: f = hit(b, v(g * 0.5, 0, 0), X * -g, 0.0); b.hoop(f.origin, X * g, 0.0420, 0.0060, 0.0050, A2, 30, 0.0014); b.cyl(f.origin - X * g * 0.004, f.origin + X * g * 0.0012, 0.0370, PEARL, 28, 0.0); b.hoop(f.origin, X * g, 0.0240, 0.0030, 0.0050, RING, 24, 0.0006); if g > 0: b.paint(b.rect(0, 0, 0.018, 0.006), C, hit(b, v(0.5, -0.100, -0.030), -X, 0.0002), 0.0008)
	b.hull([v(-0.022, 0.118, 0.012), v(0.022, 0.118, 0.012), v(-0.022, 0.124, 0.034), v(0.022, 0.124, 0.034), v(-0.024, 0.020, 0.024), v(0.024, 0.020, 0.024), v(-0.024, 0.020, 0.056), v(0.024, 0.020, 0.056), v(-0.022, -0.084, 0.044), v(0.022, -0.084, 0.044), v(-0.022, -0.080, 0.068), v(0.022, -0.080, 0.068)], PEARL, 0.0060) # a lever between the cheeks, up past the hock
	for i in 3: b.ext(b.rect(0, 0, 0.026, 0.006, 0.001), -0.001, 0.0008, K, 0.0, Kit.fz(b, 0.020, 0.056, -0.080, 0.068, 0.000 - i * 0.022))
	b.ram(v(0, -0.110, 0.030), v(0, -l + 0.020, 0.022), 0.0130, 0.5); b.cyl(v(-0.044, -l, 0), v(0.044, -l, 0), 0.0370, HIDE, 24, 0.003); b.blk(v(0, -l + 0.004, -0.044), v(0.062, 0.030, 0.050), HIDE, 0.006)
	for g: float in GG: Rcu.cover(b, v(g * 0.044, -l, 0), X * g, 0.0420, 0.013, STEEL, RING)
## Two toes in front and one behind, plain grey wedges. The ankle is at the origin, the ground `sole` below it.
static func foot(b, q: Dictionary) -> void:
	var y0: float = -float(q.sole); b.ball_(Vector3.ZERO, 0.036, HIDE, 1.0, 18, 9); b.hull([v(-0.032, 0.012, -0.030), v(0.032, 0.012, -0.030), v(-0.034, -0.020, -0.056), v(0.034, -0.020, -0.056), v(-0.044, y0 + 0.058, -0.088), v(0.044, y0 + 0.058, -0.088), v(-0.040, y0 + 0.028, -0.080), v(0.040, y0 + 0.028, -0.080), v(-0.034, y0 + 0.028, 0.048), v(0.034, y0 + 0.028, 0.048), v(-0.030, y0 + 0.066, 0.052), v(0.030, y0 + 0.066, 0.052), v(-0.028, -0.004, 0.034), v(0.028, -0.004, 0.034)], RING, 0.0070)
	var o: Transform3D = Kit.fz(b, -0.020, -0.056, y0 + 0.058, -0.088, -0.042); Rcu.inset(b, o, b.rect(0, 0, 0.050, 0.036, 0.006), 0.005, RING, HIDE, 0.0030); for g: float in GG: b.cap(v(g * 0.036, y0 + 0.048, 0.010), X * g, 0.0050, D2)
	for e: Array in [[-0.34, 0.262, 1.0], [0.34, 0.262, 1.0], [PI, 0.166, 0.86]]:
		var d := v(sin(e[0]), 0, -cos(e[0])); var a := d.cross(Y); var L: float = e[1]; var k: float = e[2]; var at := func(t: float, w: float, y: float) -> Vector3: return d * L * t + a * w * k + Y * (y0 + y * (0.55 + 0.45 * k))
		var seg := func(R: Array, m: Array, bev: float) -> void: var P := []; for r: Array in R: P.append(at.call(r[0], -r[1], r[2])); P.append(at.call(r[0], r[1], r[2])); if r == R[-1]: b.hull(P, m, bev)
		seg.call([[0.14, 0.024, 0.070], [0.14, 0.027, 0.018], [0.42, 0.026, 0.066], [0.42, 0.031, 0.010], [0.30, 0.022, 0.074]], RING, 0.006); b.cyl(at.call(0.42, -0.031, 0.036), at.call(0.42, 0.031, 0.036), 0.0200 * k, HIDE, 20, 0.003)
		seg.call([[0.44, 0.021, 0.074], [0.44, 0.032, 0.050], [0.44, 0.034, 0.004], [0.62, 0.018, 0.058], [0.64, 0.031, 0.036], [0.68, 0.032, 0.002], [0.88, 0.010, 0.024], [0.97, 0.018, 0.004], [0.99, 0.012, 0.001], [0.96, 0.016, 0.001]], TOE, 0.0060)
		seg.call([[0.47, 0.0185, 0.0755], [0.60, 0.0155, 0.0630], [0.47, 0.0160, 0.066], [0.60, 0.0130, 0.052]], PEARL, 0.0020); b.hull([at.call(0.50, -0.028, 0.006), at.call(0.50, 0.028, 0.006), at.call(0.50, -0.028, 0.0), at.call(0.50, 0.028, 0.0), at.call(0.86, -0.016, 0.0), at.call(0.86, 0.016, 0.0), at.call(0.86, -0.016, 0.006), at.call(0.86, 0.016, 0.006)], K, 0.002)

# ---------------------------------------------------------------- head: neck joint at the origin, crown at Models.CROWN
## The crest lies along the head: a Soft shape whose height runs forward. u 0 is the underside, 0.5 the top. Highest far back, then down to a point.
const CREST := [[-0.284, 0.010, 0.226, 0.238, 2.2], [-0.256, 0.034, 0.214, 0.250, 2.3], [-0.195, 0.067, 0.198, 0.2675, 2.5], [-0.110, 0.093, 0.170, 0.2745, 2.7], [-0.040, 0.103, 0.148, 0.269, 2.8], [0.020, 0.104, 0.130, 0.250, 2.8], [0.080, 0.101, 0.112, 0.221, 2.7], [0.128, 0.092, 0.102, 0.193, 2.6], [0.160, 0.078, 0.101, 0.171, 2.5], [0.174, 0.054, 0.112, 0.154, 2.2]]
static func visage(b, box: Array, side: Array) -> void:
	# the goggle: a violet band from ear to ear, and in the middle of it one big eye
	var W := soft([[0.036, 0.068, -0.140, 0.050, 2.5], [0.056, 0.080, -0.153, 0.060, 2.6], [0.098, 0.088, -0.157, 0.060, 2.7], [0.124, 0.088, -0.150, 0.060, 2.6]]); b.shell(W, [[0.040, -0.190, 0.190], [0.052, -0.225, 0.225], [0.082, -0.250, 0.250], [0.108, -0.250, 0.250], [0.120, -0.240, 0.240]], 28, 0.0030, B2, 0.012, I, 0.0040)
	var f: Transform3D = b.face(v(0, 0.080, -0.158), F); var eye7 := func(h: String) -> Array: return Smith.mt(h, 0.05, 0.14, 7)
	b.hoop(v(0, 0.080, -0.158), F, 0.0560, 0.0095, 0.0260, B2, 42, 0.0050); b.hoop(v(0, 0.080, -0.163), F, 0.0474, 0.0060, 0.0220, side, 40, 0.0025); b.ext(Man.ring(0.0432, 36), -0.004, 0.0040, eye7.call("3c3c3c"), 0.0, f); b.hoop(v(0, 0.080, -0.1622), F, 0.0395, 0.0022, 0.0030, eye7.call("8c8c8c"), 32, 0.0)
	var P := []; for i in 7: var a := i / 6.0 * PI * 0.48; var row := PackedVector3Array(); for t in 30: var th := t * TAU / 30; row.append(v(cos(th) * cos(a) * 0.0305, sin(th) * cos(a) * 0.0350, 0.0040 + sin(a) * 0.0095)); if t == 29: P.append(row)
	b.skin(P, eye7.call("ffffff")[0], eye7.call("ffffff")[1], f) # the lens, bulging and a little taller than wide
	# a small round light on either temple, the ear behind it, dark strands down to the neck
	for g: float in GG:
		var t: Transform3D = b.face(v(g * 0.0900, 0.088, -0.066), v(g * 0.86, 0, -0.52)); b.cyl(t.origin - t.basis.z * 0.016, t.origin + t.basis.z * 0.006, 0.0300, B2, 28, 0.004); lamp(b, Transform3D(t.basis, t.origin + t.basis.z * 0.0062), 0.0185)
		b.ext([u(-0.052, 0.020), u(-0.010, 0.036), u(0.044, 0.034), u(0.098, 0.030), u(0.086, 0.006), u(0.030, -0.034), u(-0.024, -0.036), u(-0.050, -0.012)].map(func(p: Vector2) -> Vector2: return u(p.x * -g, p.y)), -0.014, 0.004, side, 0.0055, b.face(v(g * 0.0860, 0.128, 0.042), X * g)); Rcu.cover(b, v(g * 0.0900, 0.130, 0.044), X * g, 0.0270, 0.0080, STEEL, side); b.cap(v(g * 0.0905, 0.146, 0.094), X * g, 0.0042, D2)
		for e: Array in [[0.074, 0.098, 0.060, 0.044, 0.044, 0.044, 0.0090], [0.066, 0.102, 0.092, 0.040, 0.046, 0.066, 0.0100], [0.050, 0.110, 0.112, 0.026, 0.050, 0.080, 0.0090]]: Old.horn(b, [v(g * e[0], e[1], e[2]), v(g * lerpf(e[0], e[3], 0.45), 0.062, lerpf(e[2], e[5], 0.4)), v(g * e[3], 0.004, e[5])], [e[6] * 0.8, e[6], e[6] * 0.8], HIDE if e[6] > 0.0095 else side, 9)
	# the mouth: a violet-grey box under the eye with a light in it, a small light to either side
	b.hull([v(-0.032, 0.022, -0.140), v(0.032, 0.022, -0.140), v(-0.031, 0.016, -0.157), v(0.031, 0.016, -0.157), v(-0.028, -0.032, -0.151), v(0.028, -0.032, -0.151), v(-0.023, -0.046, -0.132), v(0.023, -0.046, -0.132), v(-0.030, 0.018, -0.100), v(0.030, 0.018, -0.100), v(-0.025, -0.042, -0.090), v(0.025, -0.042, -0.090)], box, 0.0060); var m: Transform3D = Kit.fz(b, 0.016, -0.157, -0.032, -0.151, -0.003); b.ext(b.rect(0, 0, 0.040, 0.026, 0.004), -0.001, 0.0012, side, 0.0, m); b.ext(b.rect(0, 0, 0.034, 0.020, 0.003), 0.0, 0.0020, B, 0.0004, m); Rcu.slot(b, near(b, m, 0, -0.021), 0.022, 0.004, HIDE)
	b.blk(v(0, 0.0245, -0.1445), v(0.086, 0.006, 0.018), PEARL, 0.0024)
	for g: float in GG:
		b.hull([v(g * 0.032, 0.028, -0.140), v(g * 0.058, 0.028, -0.118), v(g * 0.032, -0.008, -0.138), v(g * 0.052, -0.008, -0.114), v(g * 0.034, 0.028, -0.100), v(g * 0.066, 0.028, -0.072), v(g * 0.034, -0.018, -0.100), v(g * 0.054, -0.014, -0.070)], side, 0.0050); lamp(b, b.face(v(g * 0.0480, 0.002, -0.1285), v(g * 0.55, 0, -0.84)), 0.0130)
		b.hull([v(g * 0.060, 0.034, -0.090), v(g * 0.074, 0.040, -0.050), v(g * 0.050, -0.016, -0.070), v(g * 0.060, 0.004, -0.030), v(g * 0.076, 0.052, 0.006), v(g * 0.062, 0.022, 0.010), v(g * 0.056, 0.036, -0.020), v(g * 0.044, -0.010, -0.040)], side, 0.0060)
static func head(b) -> void:
	Man.neck(b, 0.86); var Q := soft(CREST); b.body(under(CREST, 0.007), [-0.278, -0.256, -0.225, -0.190, -0.150, -0.110, -0.070, -0.030, 0.010, 0.050, 0.080, 0.105, 0.128, 0.148, 0.166], 28, HIDE, LAST)
	var J := soft([[-0.030, 0.038, -0.128, 0.000, 2.4], [0.010, 0.054, -0.138, 0.034, 2.5], [0.050, 0.074, -0.142, 0.070, 2.6], [0.100, 0.082, -0.146, 0.104, 2.6], [0.140, 0.086, -0.130, 0.130, 2.6], [0.172, 0.078, -0.096, 0.130, 2.5]]); b.body(J, [-0.030, -0.010, 0.010, 0.030, 0.050, 0.075, 0.100, 0.120, 0.140, 0.158, 0.172], 26, HIDE)
	# three plates of bone: the brow, the crown, the long one behind
	b.shell(Q, [[0.066, 0.158, 0.842], [0.090, 0.156, 0.844], [0.118, 0.156, 0.844], [0.142, 0.160, 0.840], [0.162, 0.175, 0.825]], 26, 0.0050, A, 0.012, LAST, 0.0044); b.shell(Q, [[-0.066, 0.175, 0.825], [-0.040, 0.172, 0.828], [0.000, 0.165, 0.835], [0.036, 0.160, 0.840], [0.0635, 0.158, 0.842]], 26, 0.0050, A1, 0.012, LAST, 0.0036); b.shell(Q, [[-0.278, 0.240, 0.760], [-0.252, 0.210, 0.790], [-0.200, 0.192, 0.808], [-0.134, 0.182, 0.818], [-0.0685, 0.176, 0.824]], 26, 0.0050, A, 0.012, LAST, 0.0040)
	b.body(soft([[0.150, 0.081, 0.103, 0.176, 2.5], [0.160, 0.0775, 0.1025, 0.1705, 2.5], [0.169, 0.064, 0.106, 0.161, 2.4], [0.176, 0.046, 0.113, 0.151, 2.3], [0.180, 0.022, 0.122, 0.141, 2.2]]), [0.150, 0.160, 0.165, 0.169, 0.173, 0.176, 0.1785, 0.180], 28, A1, LAST) # the brow: a round nose of bone that comes down to the goggle
	for g: float in GG: b.seams(range(10).map(func(i: int) -> Vector3: var y := lerpf(0.152, -0.226, i / 9.0); return LAST * (Q.at(0.5 + g * 0.125, y) + Q.out(0.5 + g * 0.125, y) * 0.0053)), v(g * 0.35, 1, 0), 0.0020); for e: Array in [[0.30, 0.020], [0.32, -0.120]]: var f: Transform3D = LAST * on(b, Q, 0.5 + g * (0.5 - e[0]), e[1], 0.0051); b.cap(f.origin, f.basis.z, 0.0038, D2)
	for i in 5: b.shell(Q, [[-0.232 + i * 0.034, -0.17, 0.17], [-0.214 + i * 0.034, -0.17, 0.17]], 14, 0.0020, RING, 0.006, LAST) # ribs underneath
	visage(b, A2, RING)
