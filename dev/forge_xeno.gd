extends RefCounted
## Dev only: the Xenobots, after the chassis sheet: the Anthrobots' build grown instead of made. Rounded bone over purple sinew, a barrel of a
## chest with spines down the back, hind legs that stand on their toes, and an arched skull. Same cages and plates, rounded over.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const Smith := preload("res://dev/smith.gd")
## Lying down: a Soft shape's height runs forward, u 0 is the underside, 0.5 the top.
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A = Smith.A; static var A2 = Smith.A2; static var B = Smith.B; static var G = Smith.G; static var E = Smith.E; static var C = Smith.C
static var D = Smith.D; static var D2 = Smith.D2; static var K = Smith.K; static var S = Smith.S
static var B2: Array = Smith.mt("b4b4b4", 0.0, 0.50, 2)       # sinew in shadow
static var HIDE: Array = Smith.mt("1e1922", 0.10, 0.50)       # what lies under it
static var RING: Array = Smith.mt("37343c", 0.35, 0.42)       # joints: gristle more than steel
static var CLAW: Array = Smith.mt("a3957f", 0.10, 0.34)
static var JET: Array = Smith.mt("0b0b12", 0.55, 0.045)
static var VIOLET: Array = Smith.mt("7a24e8", 0.0, 0.4, 3)
static var PALE: Array = Smith.mt("c890ff", 0.0, 0.3, 3)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func soft(secs: Array) -> RefCounted: return Smith.Soft.new(secs)
static func kit() -> GDScript: return load("res://dev/forge_bots.gd")
static func man() -> GDScript: return load("res://dev/forge_anthro.gd")
static func on(b, Q, uu: float, y: float, t := 0.0) -> Transform3D: var o: Vector3 = Q.out(uu, y); return b.face(Q.at(uu, y) + o * t, o)
## A smooth horn, spur, root or tendon through some points. flat < 1 makes a blade of it.
static func horn(b, P: Array, R: Array, m: Array, segs := 12, flat := 1.0) -> void: b.sweep(P, R, m[0], m[1], I, segs, 4, flat)
## An oval of something else let into the bone, with a rim.
static func pit(b, f: Transform3D, w: float, h: float, m: Array, rim: Array = RING, swell := 0.35) -> void:
	var o: Array = man().ring(1.0, 18); b.ext(o.map(func(p: Vector2) -> Vector2: return u(p.x * w * 1.14, p.y * h * 1.10)), -0.004, 0.0016, rim, 0.0012, f)
	var rows := []; for q in 5: var a := q / 4.0 * PI * 0.48; var row := PackedVector3Array(); for i in 18: var t := i * TAU / 18; row.append(v(cos(t) * cos(a) * w, sin(t) * cos(a) * h, sin(a) * minf(w, h) * swell + 0.0010)); if i == 17: rows.append(row)
	b.skin(rows, m[0], m[1], f)
## Round joint between two bones.
static func ball(b, p: Vector3, r: float, w: float) -> void:
	b.ball_(p, r, HIDE, 1.0, 20, 10); b.cyl(p - X * w, p + X * w, r * 0.72, RING, 22, 0.003)
	for g: float in GG: b.hoop(p + X * g * w * 0.92, X, r * 0.74, r * 0.20, r * 0.24, RING, 24, 0.003); b.cyl(p + X * g * w * 0.80, p + X * g * w * 1.04, r * 0.40, D2, 16, 0.002)

static func part(set_: String, what: String, left := false) -> Array:
	var Under: GDScript = load("res://dev/underharness.gd"); Smith.bare = Under.has("xeno", what); var o: Array = load("res://dev/forge_mk2.gd").part(what, left) if set_ == "heavy" else (load("res://dev/forge_xrcu.gd").part(what) if set_ == "base" else _part(set_, what)); Smith.bare = false; if what == "torso": Under.tidy(o[0], set_ == "base")
	if set_ != "base": load("res://dev/tailor.gd").fit(o, "xeno", what, WAS) # the base is drawn to size
	if Under.has("xeno", what): Under.dress(o[0], Under.part("xeno", what)) # the shells go over the one skeleton all of them share
	return o
static func _part(set_: String, what: String) -> Array:
	var q: Dictionary = WAS if what not in ["neck", "arml", "armb", "claw"] else Models.frame(Models.whole("xeno", set_)); var b
	match what:
		"head": b = head(set_)
		"torso": b = torso(q, set_)
		"neck": b = neck(q, set_)
		"pelvis": b = pelvis(q, set_)
		"armu": b = armu(q, set_)
		"arml": b = Smith.new(); fore(b, q.arml - 0.105, set_); kit().hand(b, q.arml, 0.98, B if set_ == "proto" else A, 0.92); claws(b, q.arml, 0.98)
		"armb": b = Smith.new(); fore(b, q.arml - 0.105, set_)
		"claw": b = Smith.new(); fore(b, q.arml - 0.105, set_); paw(b, q.arml - 0.105, set_)
		"legu": b = legu(q, set_)
		"legl": b = legl(q, set_)
		"meta": b = meta(q, set_)
		"foot": b = foot(q, set_)
	return [b, null]
## The size the older sets were modelled at; dev/tailor.gd brings them to the owner's sheet.
const WAS := {hips = 0.990, thigh = 0.400, shin = 0.385, meta = 0.345, sole = 0.122, hipw = 0.128, aim = 0.405, neck = 0.640, neckz = -0.170, nape = [0.455, -0.010], armu = 0.285, arml = 0.350, shoulder = 0.222}

# ---------------------------------------------------------------- the body

const EGG := [[-0.060, 0.074, -0.070, 0.070, 2.3], [0.020, 0.090, -0.086, 0.084, 2.3], [0.100, 0.112, -0.116, 0.098, 2.3], [0.190, 0.160, -0.158, 0.122, 2.3], [0.290, 0.194, -0.182, 0.140, 2.3], [0.380, 0.184, -0.162, 0.130, 2.3], [0.450, 0.140, -0.116, 0.104, 2.3], [0.500, 0.080, -0.060, 0.066, 2.2]]
## The shell of the chest: an egg, flat in front, open where the arms go in and under the ribs.
static func egg() -> RefCounted: return man().Cage.new({
	a1 = [0.046, 0.456, -0.112], a2 = [0.104, 0.452, -0.104], a3 = [0.152, 0.424, -0.086],
	b1 = [0.050, 0.366, -0.170], b2 = [0.120, 0.362, -0.156], b3 = [0.186, 0.332, -0.094],
	c1 = [0.046, 0.284, -0.186], c2 = [0.112, 0.276, -0.166], c3 = [0.182, 0.258, -0.104], c4 = [0.206, 0.258, -0.030], c5 = [0.200, 0.258, 0.045], c6 = [0.150, 0.250, 0.100],
	e1 = [0.036, 0.206, -0.166], e2 = [0.092, 0.186, -0.146], e3 = [0.150, 0.168, -0.092], e4 = [0.172, 0.158, -0.022], e5 = [0.166, 0.158, 0.045], e6 = [0.124, 0.156, 0.092],
	u4 = [0.206, 0.304, -0.034], u5 = [0.202, 0.304, 0.045], u6 = [0.186, 0.330, 0.084],
	f1 = [0.050, 0.456, 0.112], f2 = [0.122, 0.442, 0.096], f3 = [0.166, 0.414, 0.072], g1 = [0.056, 0.334, 0.142], g2 = [0.146, 0.330, 0.118], h1 = [0.054, 0.240, 0.132], i1 = [0.048, 0.150, 0.108]})
static func torso(q: Dictionary, s: String) -> RefCounted:
	if s == "proto": return torso_grown(q)
	var b = Smith.new(); var M: GDScript = man(); M.core(b, HIDE); var y: float = q.aim; var c = egg(); var so = Smith.new(); M.socket(so, v(0.172, y - 0.004, 0), 0.098); b.merge(so); b.merge(so.mirrored()); var T: Array = A
	for g: float in GG: b.hull([v(g * 0.10, y - 0.055, -0.060), v(g * 0.10, y + 0.045, -0.050), v(g * 0.10, y - 0.055, 0.060), v(g * 0.10, y + 0.045, 0.050), v(g * 0.166, y - 0.070, -0.070), v(g * 0.166, y + 0.050, -0.055), v(g * 0.166, y - 0.070, 0.070), v(g * 0.166, y + 0.050, 0.055)], HIDE, 0.006)
	var mid := v(0, 0.30, 0); var whole := s == "stealth"; var side := func(f: String) -> Array: var o: Array = c.f(f); return o + o.map(func(l: Array) -> Array: return l.map(func(i: int) -> int: return ~i))
	var P: Array = [[c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|~c1 c1 e1 ~e1|a1 a2 b2 b1|a2 a3 b3 b2|b1 b2 c2 c1|b2 b3 c3 c2|c1 c2 e2 e1|c2 c3 e3 e2|c3 c4 u4 b3|c4 c5 u5 u4|c5 c6 g2 u6 u5|c3 c4 e4 e3|c4 c5 e5 e4|c5 c6 e6 e5"), T, 0.006]] if whole else [[c.both("~a1 a1 b1 ~b1|~b1 b1 c1 ~c1|~c1 c1 e1 ~e1"), T, 0.0075]]
	if not whole: # a breastbone, a breast plate and a rib plate on either side
		for g: int in 2: for e: String in ["a1 a2 b2 b1|a2 a3 b3 b2|b1 b2 c2 c1|b2 b3 c3 c2|c1 c2 e2 e1", "c3 c4 u4 b3|c4 c5 u5 u4|c5 c6 g2 u6 u5|c2 c3 e3 e2|c3 c4 e4 e3|c4 c5 e5 e4|c5 c6 e6 e5"]: P.append([c.f(e) if g else c.f(e).map(func(l: Array) -> Array: return l.map(func(i: int) -> int: return ~i)), T, 0.0060])
	P.append([c.both("~f1 f1 g1 ~g1|f1 f2 g2 g1|f2 f3 u6 g2"), T, 0.0045]); P.append([c.both("~g1 g1 h1 ~h1|g1 g2 c6 h1|~h1 h1 i1 ~i1|h1 c6 e6 i1"), T, 0.0045]); b.plates(c.V, P, 0.0012, 0.020, 0.0036, 2, 0.24, mid)
	M.collar(b, RING if s != "stealth" else A, 0.444, 0.516, 0.30, 1.04); M.belly(b, B, B2, 1)
	for g: float in GG: # a yoke of bone over either shoulder, its front end rolled
		var Y_ := [[0.436, -0.158, 0.070, 0.142], [0.482, -0.134, 0.072, 0.148], [0.526, -0.080, 0.074, 0.158], [0.546, -0.006, 0.074, 0.162], [0.528, 0.066, 0.074, 0.158], [0.470, 0.122, 0.070, 0.146], [0.394, 0.146, 0.066, 0.132]]
		var d := {}; var fs := PackedStringArray(); for i in 7: var e: Array = Y_[i]; d["p%d" % i] = [g * e[2], e[0] - 0.012, e[1] * 0.985]; d["q%d" % i] = [g * (e[2] + e[3]) * 0.5, e[0] + 0.004, e[1] * 1.02]; d["r%d" % i] = [g * e[3], e[0] - 0.016, e[1] * 0.985]; if i: fs.append("p%d q%d q%d p%d|q%d r%d r%d q%d" % [i - 1, i - 1, i, i, i - 1, i - 1, i, i])
		var yc = M.Cage.new(d); b.slab(yc.V, yc.f("|".join(fs)), T, 0.0, 0.026, 0.0055, 0.0, 2, 0.35, v(g * 0.112, 0.36, 0.0)); b.slab(yc.V, yc.f("|".join(fs)), B2 if not whole else HIDE, 0.006, 0.030, 0.003, -0.020, 2, 0.35, v(g * 0.112, 0.36, 0.0))
		b.cyl(v(g * 0.106 - 0.036, 0.424, -0.146), v(g * 0.106 + 0.036, 0.424, -0.146), 0.0200, T, 22, 0.005); for h: float in GG: b.cyl(v(g * 0.106 + h * 0.034, 0.424, -0.146), v(g * 0.106 + h * 0.0385, 0.424, -0.146), 0.0125, RING, 18, 0.0015)
	var at := func(x: float, y: float, lift := 0.0065) -> Transform3D: return b.hit(v(x, y, -0.6), Z, lift)
	var by := func(g: float, y: float, z: float, lift := 0.0065) -> Transform3D: return b.hit(v(g * 0.6, y, z), v(-g, 0, 0), lift)
	for g: float in GG:
		if s == "base": pit(b, by.call(g, 0.225, -0.072), 0.0120, 0.0210, HIDE); pit(b, by.call(g, 0.215, -0.022), 0.0100, 0.0170, HIDE); for e: Array in [[0.086, 0.436], [0.138, 0.420], [0.150, 0.300], [0.068, 0.222]]: b.cap(at.call(g * e[0], e[1], 0.0058).origin, F, 0.0040, D2)
		if s == "scout": M.lens(b, at.call(g * 0.106, 0.326), 0.0180); M.lens(b, at.call(g * 0.146, 0.262), 0.0100, Smith.mt("5c5a58", 0.2, 0.3), Smith.mt("2a2a2e", 0.0, 0.5)); M.lens(b, by.call(g, 0.215, -0.050), 0.0190, RING, HIDE); b.cap(at.call(g * 0.084, 0.232, 0.0058).origin, F, 0.0045, D2); b.cap(at.call(g * 0.090, 0.434, 0.0058).origin, F, 0.0045, D2)
		b.paint(b.rect(0, 0, 0.018, 0.005) if s != "stealth" else b.rect(0, 0, 0.026, 0.004), C, at.call(g * 0.140, 0.350, 0.0068), 0.0008)
	spines(b, s); return b
## Down the middle of the back a row of thorns, and pipes that rise from the shoulder blades.
static func spines(b, s: String) -> void:
	var Q := soft(EGG); var n := {"base": 7, "scout": 3, "stealth": 0, "proto": 8}[s] as int
	for i in n: var y := lerpf(0.150, 0.455, i / maxf(1.0, n - 1.0)); var h := 0.050 + 0.040 * sin(PI * (0.25 + 0.6 * i / maxf(1.0, n - 1.0))); var p: Vector3 = Q.at(0.5, y); var o: Vector3 = (Q.out(0.5, y) + Y * 0.45).normalized(); horn(b, [p - o * 0.012, p + o * h * 0.35, p + o * h * 0.75 + Y * h * 0.10, p + o * h * 1.15 + Y * h * 0.34], [0.0190, 0.0150, 0.0090, 0.0012], A, 12, 0.72); b.hoop(p + o * 0.004, o, 0.0215, 0.007, 0.010, RING, 20, 0.003)
	if s == "stealth": b.shell(Q, [[0.150, 0.470, 0.530], [0.200, 0.462, 0.538], [0.330, 0.460, 0.540], [0.430, 0.470, 0.530]], 6, 0.013, A, 0.012, I, 0.004); return
	for g: float in GG:
		if s == "scout": horn(b, [v(g * 0.118, 0.490, 0.020), v(g * 0.130, 0.540, 0.034), v(g * 0.146, 0.590, 0.062), v(g * 0.158, 0.625, 0.100)], [0.0230, 0.0190, 0.0110, 0.0014], A, 14, 0.75); b.hoop(v(g * 0.120, 0.500, 0.022), v(g * 0.2, 1, 0.25).normalized(), 0.0265, 0.008, 0.012, RING, 22, 0.003); horn(b, [v(g * 0.170, 0.250, 0.070), v(g * 0.205, 0.256, 0.110), v(g * 0.226, 0.272, 0.150)], [0.0170, 0.0110, 0.0012], A, 12, 0.8); continue
		for e: Array in [[v(0.096, 0.440, 0.106), v(0.45, 0.52, 1.0), 0.205, 0.0250], [v(0.112, 0.345, 0.122), v(0.55, 0.22, 1.0), 0.165, 0.0210], [v(0.098, 0.255, 0.112), v(0.50, -0.02, 1.0), 0.120, 0.0170]]:
			var p: Vector3 = e[0]; var d: Vector3 = (e[1] as Vector3).normalized(); var l: float = e[2]; var r: float = e[3]; var w := func(t: float, up: float) -> Vector3: return (p + d * l * t + Y * up * l) * v(g, 1, 1)
			horn(b, [w.call(-0.10, 0.0), w.call(0.22, 0.0), w.call(0.55, 0.05), w.call(0.85, 0.14), w.call(1.0, 0.20)], [r, r * 1.02, r * 0.80, r * 0.66, r * 0.42], A, 16, 0.62); b.hoop(w.call(0.03, 0.0), (d * v(g, 1, 1)), r * 1.16, r * 0.30, r * 0.50, RING, 22, 0.003); horn(b, [w.call(0.96, 0.18), w.call(1.02, 0.215)], [r * 0.36, r * 0.30], HIDE, 10, 0.62)

## Prototype: no plates left. Roots grow out of the back, round the ribs, and close on the light in the chest.
static func root(Q, g: float, y0: float, y1: float, wob: float, lift: float) -> Array:
	var P := []
	for i in 9:
		var t := i / 8.0; var a := g * lerpf(0.485, 0.035, t); var y := lerpf(y0, y1, smoothstep(0.15, 1.0, t)) + sin(t * 9.0 + wob) * 0.010 * sin(t * PI)
		if absf(absf(a) - 0.25) < 0.13 and absf(y - 0.404) < 0.112: y = lerpf(y, 0.404 + (0.112 if y > 0.404 else -0.112), clampf((0.13 - absf(absf(a) - 0.25)) / 0.05, 0.0, 1.0))
		P.append(Q.at(a, clampf(y, -0.05, 0.495)) + Q.out(a, clampf(y, -0.05, 0.495)) * lift)
	return P
static func torso_grown(q: Dictionary) -> RefCounted:
	var b = Smith.new(); var Q := soft(EGG); var y: float = q.aim; b.body(Q, [-0.060, -0.020, 0.020, 0.060, 0.100, 0.145, 0.190, 0.240, 0.290, 0.335, 0.380, 0.415, 0.450, 0.480, 0.500], 32, HIDE); var M: GDScript = man()
	var so = Smith.new(); so.hoop(v(0.176, y - 0.004, 0), X, 0.096, 0.020, 0.036, B, 34, 0.008); so.hoop(v(0.176, y - 0.004, 0), X, 0.078, 0.016, 0.030, B2, 32, 0.006); so.hoop(v(0.172, y - 0.004, 0), X, 0.063, 0.008, 0.026, VIOLET, 30, 0.0); so.hoop(v(0.166, y - 0.004, 0), X, 0.055, 0.012, 0.024, B, 28, 0.004); so.cyl(v(0.12, y - 0.004, 0), v(0.160, y - 0.004, 0), 0.046, HIDE, 24, 0.003); b.merge(so); b.merge(so.mirrored())
	for g: float in GG:
		for i in 11: # thick roots, each with a lit vein beside it
			var y0 := lerpf(0.070, 0.490, i / 10.0); var y1 := 0.318 + (y0 - 0.290) * 0.34; var P := root(Q, g, y0, y1, i * 1.7 + g, 0.004); var k := 1.0 + 0.25 * sin(i * 2.3)
			horn(b, P, [0.0220 * k, 0.0260 * k, 0.0270 * k, 0.0255 * k, 0.0240 * k, 0.0220 * k, 0.0195 * k, 0.0160 * k, 0.0115 * k], B if i % 3 else B2, 12, 0.92)
			b.wire(root(Q, g, y0 + 0.021, y1 + 0.007, i * 1.7 + g, 0.017).slice(2), 0.0050 if i % 2 else 0.0072, VIOLET, 6, 3)
		for i in 3: var P2 := []; for t in 6: var a := g * lerpf(0.42, 0.10, t / 5.0); var yy := 0.330 + i * 0.045 + 0.03 * sin(t * 1.3 + i * 2.0) - t * 0.012; if absf(absf(a) - 0.25) > 0.10 or absf(yy - 0.404) > 0.112: P2.append(Q.at(a, yy) + Q.out(a, yy) * 0.022); if t == 5 and P2.size() > 2: horn(b, P2, range(P2.size()).map(func(n: int) -> float: return 0.0105 - 0.006 * n / P2.size()), A2, 10, 0.9)
		for i in 6: # over the shoulders and down to the light
			var a0 := g * (0.036 + i * 0.022); var P3 := []
			for t in 7: var k2 := t / 6.0; var a2 := lerpf(a0 / 0.62, g * (0.018 + i * 0.006), k2); var y2 := lerpf(0.492 - i * 0.008, 0.352 - i * 0.004, k2); P3.append(Q.at(a2 + 0.012 * sin(t * 1.7 + i), y2) + Q.out(a2, y2) * (0.004 + 0.008 * (i % 2)))
			horn(b, P3, [0.0190, 0.0215, 0.0210, 0.0195, 0.0170, 0.0140, 0.0090], B if i % 2 else B2, 11)
			if i % 2: b.wire(P3.slice(1).map(func(p: Vector3) -> Vector3: return p + v(g * 0.012, 0.0, -0.015)), 0.0040, VIOLET, 6, 3)
		horn(b, [v(g * 0.060, 0.500, -0.078), v(g * 0.092, 0.498, -0.040), v(g * 0.100, 0.504, 0.020), v(g * 0.072, 0.500, 0.076)], [0.018, 0.026, 0.026, 0.018], B, 14); horn(b, [v(g * 0.066, 0.486, -0.086), v(g * 0.080, 0.440, -0.128), v(g * 0.052, 0.386, -0.170), v(g * 0.020, 0.346, -0.186)], [0.022, 0.020, 0.016, 0.010], B2, 14)
	horn(b, [v(0, 0.492, -0.084), Q.at(0.0, 0.452) + F * 0.006, Q.at(0.006, 0.410) + F * 0.012, Q.at(-0.004, 0.370) + F * 0.010], [0.0240, 0.0230, 0.0200, 0.0110], B, 13); for g: float in GG: horn(b, [Q.at(g * 0.030, 0.206) + F * 0.004, Q.at(g * 0.012, 0.244) + F * 0.014, Q.at(g * 0.016, 0.284) + F * 0.006], [0.0210, 0.0190, 0.0090], B2, 12)
	for i in 3: b.hoop(v(0, 0.484 + i * 0.012, -0.004 + i * 0.002), v(0, 1, -0.22).normalized(), 0.094 - i * 0.012, 0.030, 0.030, B if i != 1 else B2, 30, 0.012) # a collar of the same
	for i in 6: var yy := 0.225 - i * 0.044; horn(b, [Q.at(-0.40, yy + 0.040) - Q.out(-0.40, yy) * 0.004, Q.at(-0.28, yy + 0.026) + Q.out(-0.28, yy) * 0.003, Q.at(-0.16, yy + 0.012) + Q.out(-0.16, yy) * 0.004, Q.at(-0.07, yy) + Q.out(-0.07, yy) * 0.006, Q.at(0.0, yy - 0.010) + F * 0.008, Q.at(0.07, yy) + Q.out(0.07, yy) * 0.006, Q.at(0.16, yy + 0.012) + Q.out(0.16, yy) * 0.004, Q.at(0.28, yy + 0.026) + Q.out(0.28, yy) * 0.003, Q.at(0.40, yy + 0.040) - Q.out(0.40, yy) * 0.004], [0.012, 0.017, 0.020, 0.023, 0.025, 0.023, 0.020, 0.017, 0.012], B if i % 2 else B2, 12)
	var hc: Vector3 = Q.at(0.0, 0.318) + F * 0.006; var rows := [] # the light
	for q_ in 9: var a := (q_ / 8.0 - 0.5) * PI * 0.98; var row := PackedVector3Array(); for i in 20: var t := i * TAU / 20; row.append(v(cos(t) * cos(a) * 0.034, sin(a) * 0.046, sin(t) * cos(a) * 0.026)); if i == 19: rows.append(row)
	b.skin(rows, VIOLET[0], VIOLET[1], Transform3D(Basis(), hc)); b.ball_(hc + F * 0.014, 0.0165, PALE, 1.35, 16, 9); for i in 7: var a := i * TAU / 7 + 0.3; horn(b, [hc + v(cos(a) * 0.074, sin(a) * 0.080, 0.014), hc + v(cos(a) * 0.050, sin(a) * 0.058, -0.014), hc + v(cos(a) * 0.026, sin(a) * 0.036, -0.024)], [0.0120, 0.0100, 0.0020], B, 10)
	b.paint(b.rect(0, 0, 0.012, 0.005), C, on(b, Q, 0.0, 0.250, 0.018)); spines(b, "proto"); return b

## The neck: its foot at the origin, its end where the head turns. A spine, and long sinews over it.
static func neck_line(q: Dictionary) -> Array:
	var e := v(0, float(q.neck) - float(q.nape[0]), float(q.neckz) - float(q.nape[1])); return [v(0, -0.050, 0.016), v(0, e.y * 0.25, e.z * 0.02), v(0, e.y * 0.60, e.z * 0.28), v(0, e.y * 0.88, e.z * 0.70), e + (e.normalized() + v(0, 0.4, -0.6)).normalized() * 0.020]
static func neck(q: Dictionary, s: String, m1: Array = B, m2: Array = B2) -> RefCounted:
	var b = Smith.new(); var P := neck_line(q); var N := []; var n := P.size()
	for i in 25: var t := i / 24.0 * (n - 1); var k := mini(int(t), n - 2); N.append(b._cat(P[maxi(k - 1, 0)], P[k], P[k + 1], P[mini(k + 2, n - 1)], t - k))
	horn(b, P, [0.058, 0.050, 0.046, 0.046, 0.048], HIDE, 18); var fr := func(i: int) -> Basis: var y: Vector3 = (N[mini(i + 1, 24)] - N[maxi(i - 1, 0)]).normalized(); return Basis(X, y, X.cross(y))
	for i in 7: var k := 2 + i * 3; b.hoop(N[k], fr.call(k).y, lerpf(0.0560, 0.0500, i / 6.0), 0.014, 0.0120, RING if s != "proto" else B2, 24, 0.005)
	for j in 12: # sinews: most run straight, a few cross over
		var a := j * TAU / 12.0 + 0.2; var tw := [0.0, 0.35, -0.25][j % 3] as float; var W := []
		for i in 7: var k := i * 4; var t := i / 6.0; var r := lerpf(0.0640, 0.0530, t) * (1.0 + 0.10 * sin(PI * t) * (1.0 if j % 2 else 0.4)); var f: Basis = fr.call(k); W.append(N[k] + f.x * cos(a + tw * t) * r + f.z * sin(a + tw * t) * r)
		horn(b, W, [0.0125, 0.0140, 0.0130, 0.0120, 0.0120, 0.0125, 0.0100] if j % 2 else [0.0085, 0.0095, 0.0090, 0.0085, 0.0085, 0.0090, 0.0070], m1 if j % 2 else m2, 9)
	if s != "stealth": for i in 3: var k := 5 + i * 6; var f: Basis = fr.call(k); var bk := f.z if f.z.z > 0 else -f.z; horn(b, [N[k] + bk * 0.054, N[k] + bk * 0.076 - f.y * 0.004, N[k] + bk * 0.096 + f.y * 0.010], [0.0125, 0.0085, 0.0010], A, 10, 0.7)
	return b

## Hip bone: a U of bone with the sinews of the thighs coming out from under it. Turns with the hips.
static func pelvis(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var w: float = q.hipw; var m: Array = A
	b.octs([[-0.104, 0.030, -0.046, 0.046, 0.014, 0.014], [-0.060, 0.050, -0.074, 0.070, 0.020, 0.020], [0.020, 0.084, -0.088, 0.086, 0.028, 0.028], [0.070, 0.092, -0.084, 0.082, 0.030, 0.030]], B2 if s != "stealth" else HIDE, 0.006)
	var c = man().Cage.new({a1 = [0.036, 0.034, -0.118], a2 = [0.044, -0.030, -0.128], a3 = [0.032, -0.104, -0.094], a4 = [0.022, -0.128, -0.040], b1 = [0.074, 0.050, -0.098], b2 = [0.070, -0.020, -0.094], b3 = [0.046, -0.096, -0.066],
		h1 = [0.074, 0.050, -0.098], h2 = [0.066, 0.004, -0.106], h3 = [0.122, 0.094, -0.068], h4 = [0.112, 0.046, -0.078], h5 = [0.142, 0.100, 0.006], h6 = [0.130, 0.056, 0.006], h7 = [0.116, 0.092, 0.080], h8 = [0.104, 0.046, 0.086], h9 = [0.046, 0.074, 0.112], h0 = [0.046, 0.022, 0.114],
		r1 = [0.040, 0.030, 0.114], r2 = [0.044, -0.040, 0.110], r3 = [0.026, -0.114, 0.060]})
	b.slab(c.V, c.both("~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3"), m, 0.0, 0.016, 0.005, 0.0, 2, 0.35, v(0, -0.03, 0)); b.slabs(c.V, c.f("h1 h2 h4 h3|h3 h4 h6 h5|h5 h6 h8 h7|h7 h8 h0 h9"), m, 0.0014, 0.018, 0.005, 0.006, 2, 0.30, v(0, 0.06, 0)); b.slab(c.V, c.both("~r1 r1 r2 ~r2|~r2 r2 r3 ~r3"), m, 0.0, 0.014, 0.005, 0.002, 2, 0.35, v(0, -0.02, 0))
	for g: float in GG:
		b.cyl(v(g * 0.050, 0, 0), v(g * (w - 0.020), 0, 0), 0.050, HIDE, 24, 0.004)
		for i in 7: var a := -0.75 + i * 0.25; horn(b, [v(g * 0.056, 0.060, a * 0.112), v(g * 0.094, 0.010, a * 0.130), v(g * 0.096, -0.050, a * 0.108), v(g * 0.060, -0.104, a * 0.062)], [0.0090, 0.0150, 0.0140, 0.0070], B if i % 2 else B2, 9)
	if s == "proto": for i in 3: b.wire([v(-0.060, 0.074 - i * 0.012, -0.094), v(0, 0.066 - i * 0.014, -0.110), v(0.060, 0.074 - i * 0.012, -0.094)], 0.0044, VIOLET if i % 2 else B, 6, 3)
	b.paint(b.rect(0, 0, 0.016, 0.005), C, c.at("~a2 a2 a1 ~a1", 0, -0.1, 0.0022, v(0, 0, 0)), 0.0006); return b

# ---------------------------------------------------------------- arms

const SHOULDER := [[-0.140, 0.006, -0.008, 0.010, 2.0, 0.044], [-0.105, 0.026, -0.030, 0.030, 2.1, 0.038], [-0.060, 0.052, -0.058, 0.056, 2.1, 0.026], [-0.005, 0.070, -0.076, 0.074, 2.1, 0.014], [0.040, 0.062, -0.066, 0.066, 2.1, 0.006], [0.070, 0.040, -0.042, 0.044, 2.0, 0.000], [0.084, 0.012, -0.012, 0.014, 2.0, -0.002]]
static func armu(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var l: float = q.armu; var M: GDScript = man(); var grown := s == "proto"; var m: Array = B if grown else A
	b.cyl(v(-0.060, 0, 0), v(0.020, 0, 0), 0.050, HIDE, 26, 0.004); for i in 3: b.hoop(v(-0.054 + i * 0.018, 0, 0), X, 0.060 + i * 0.004, 0.014, 0.012, [RING, HIDE, RING][i], 28, 0.004)
	# the shoulder: one drop of bone, its point down the outside of the arm
	var Q := soft(SHOULDER); b.body(soft(Q.s.map(func(e: Array) -> Array: return [e[0], maxf(0.003, e[1] - 0.006), e[2] + 0.006, e[3] - 0.006, e[4], e[5]])), [-0.140, -0.120, -0.105, -0.080, -0.060, -0.030, -0.005, 0.020, 0.040, 0.058, 0.070, 0.080, 0.084], 26, HIDE)
	b.shell(Q, [[-0.128, 0.02, 0.48], [-0.110, -0.02, 0.50, 0.0], [-0.070, -0.10, 0.50], [-0.020, -0.16, 0.50], [0.025, -0.19, 0.50], [0.056, -0.22, 0.50], [0.078, -0.26, 0.50]], 20, 0.003, m, 0.008, I, 0.0032); b.shell(Q, [[-0.070, 0.506, 0.640, 0.010], [-0.020, 0.506, 0.690], [0.025, 0.506, 0.720], [0.056, 0.506, 0.730], [0.078, 0.506, 0.730]], 10, 0.003, m, 0.008, I, 0.0032); b.cyl(v(-0.002, 0.076, 0.001), v(-0.002, 0.0880, 0.001), 0.015, m, 16, 0.003)
	# two bones with a muscle between them
	horn(b, [v(0.030, -0.070, 0.022), v(0.028, -0.130, 0.036), v(0.016, -0.200, 0.036), v(0.006, -l + 0.026, 0.016)], [0.0300, 0.0270, 0.0235, 0.0260], m, 16); horn(b, [v(0.004, -0.050, 0.0), v(0.002, -0.160, 0.0), v(0.0, -l, 0.0)], [0.034, 0.026, 0.024], HIDE, 14)
	var mu := [v(0.012, -0.056, -0.034), v(0.014, -0.110, -0.040), v(0.012, -0.165, -0.032), v(0.004, -0.225, -0.014)]; horn(b, mu, [0.0180, 0.0330, 0.0310, 0.0130], VIOLET if grown and false else B, 16); for g: float in GG: horn(b, mu.map(func(p: Vector3) -> Vector3: return p + v(g * 0.021, 0, 0.004)), [0.0080, 0.0150, 0.0140, 0.0060], B2, 10)
	match s:
		"scout": M.lens(b, on(b, Q, 0.16, 0.010, 0.0050), 0.0200); M.lens(b, on(b, Q, 0.31, 0.018, 0.0050), 0.0160); b.cap(on(b, Q, 0.22, -0.050, 0.004).origin, Q.out(0.22, -0.050), 0.0050, D2)
		"base": pit(b, on(b, Q, 0.14, 0.006, 0.0036), 0.0105, 0.0105, HIDE); pit(b, on(b, Q, 0.29, 0.016, 0.0036), 0.0100, 0.0160, B)
		"proto":
			var f := on(b, Q, 0.20, 0.004, 0.0060); b.hoop(f.origin, f.basis.z, 0.0330, 0.009, 0.012, B2, 26, 0.004); b.ball_(f.origin - f.basis.z * 0.010, 0.0260, VIOLET, 1.0, 18, 9); b.hoop(f.origin + f.basis.z * 0.0125, f.basis.z, 0.0170, 0.0040, 0.004, B, 20, 0.001); b.ball_(f.origin + f.basis.z * 0.0085, 0.0095, PALE, 1.0, 12, 7)
			horn(b, [v(0.006, 0.070, 0.036), v(0.012, 0.108, 0.056), v(0.022, 0.146, 0.086)], [0.0190, 0.0120, 0.0012], CLAW, 12, 0.8); for i in 9: var p: Vector3 = Q.at(0.02 + i * 0.047, 0.040 - (i % 3) * 0.022); var o: Vector3 = Q.out(0.02 + i * 0.047, 0.040 - (i % 3) * 0.022); if absf(0.02 + i * 0.047 - 0.20) > 0.08: horn(b, [p, p + o * 0.018, p + o * 0.034 + Y * 0.006], [0.0060, 0.0040, 0.0008], CLAW, 8)
			b.wire(mu.map(func(p: Vector3) -> Vector3: return p + v(0.022, 0, -0.022)), 0.0060, VIOLET, 7, 4); horn(b, [v(0.020, -0.090, 0.060), v(0.024, -0.150, 0.094), v(0.018, -0.230, 0.092), v(0.004, -l - 0.010, 0.044)], [0.0110, 0.0100, 0.0095, 0.0080], CLAW, 10)
	ball(b, v(0, -l, 0), 0.0370, 0.036); b.paint(b.rect(0, 0, 0.006, 0.026), C, on(b, Q, 0.25, -0.070, 0.0036), 0.0006); return b

## Forearm, elbow at the origin, wrist at -w. The pilot sees this one too.
static func fore(b, w: float, s := "base") -> void:
	var m: Array = B if s == "proto" else A; var M: GDScript = man(); horn(b, [v(0, -0.010, 0), v(0, -0.12, 0), v(0, -w - 0.006, 0)], [0.026, 0.026, 0.022], HIDE, 14)
	var Q := soft([[-w + 0.006, 0.027, -0.028, 0.028, 2.1, 0.002], [-0.200, 0.030, -0.032, 0.032, 2.1, 0.003], [-0.130, 0.038, -0.042, 0.044, 2.1, 0.004], [-0.075, 0.043, -0.048, 0.056, 2.1, 0.004], [-0.035, 0.038, -0.036, 0.056, 2.1, 0.002], [-0.004, 0.026, -0.014, 0.046, 2.0, 0.0]])
	b.shell(Q, [[-w + 0.010, -0.5, 0.5], [-w + 0.022, -0.5, 0.5], [-0.180, -0.5, 0.5], [-0.140, -0.5, 0.5], [-0.100, -0.5, 0.5], [-0.066, -0.5, 0.5, -0.0]], 26, 0.0030, m, 0.008, I, 0.0028); b.shell(Q, [[-0.0665, 0.07, 0.93], [-0.045, 0.10, 0.90], [-0.024, 0.15, 0.85], [-0.010, 0.22, 0.78]], 22, 0.0030, m, 0.010, I, 0.0032)
	horn(b, [v(0.004, -0.070, 0.044), v(0.004, -0.020, 0.062), v(0.003, 0.036, 0.086), v(0.002, 0.092, 0.122)], [0.0230, 0.0210, 0.0135, 0.0012], m if s != "proto" else CLAW, 14, 0.62) # the spur of the elbow
	match s:
		"base": pit(b, on(b, Q, 0.25, -0.105, 0.0036), 0.0125, 0.0360, B)
		"scout": M.lens(b, on(b, Q, 0.22, -0.082, 0.0045), 0.0140); M.lens(b, on(b, Q, 0.30, -0.044, 0.0045), 0.0105); b.cap(on(b, Q, 0.25, -0.160, 0.003).origin, Q.out(0.25, -0.160), 0.0055, D2); b.cap(on(b, Q, 0.18, -0.190, 0.003).origin, Q.out(0.18, -0.190), 0.0040, D2)
		"proto":
			pit(b, on(b, Q, 0.25, -0.105, 0.0036), 0.0145, 0.0400, VIOLET, B2); for i in 5: var P := []; for t in 6: var a := i * 0.21 + t * 0.055; var y := lerpf(-0.030, -w + 0.020, t / 5.0); P.append(Q.at(a, y) + Q.out(a, y) * 0.005); if t == 5: horn(b, P, [0.0070, 0.0085, 0.0080, 0.0070, 0.0060, 0.0040], B if i % 2 else B2, 9)
			horn(b, [v(0.0, 0.004, 0.050), v(0.006, 0.010, 0.106), v(0.006, -0.060, 0.128), v(0.004, -0.120, 0.090), v(0.002, -0.150, 0.040)], [0.0100, 0.0095, 0.0090, 0.0085, 0.0060], CLAW, 10); b.wire([v(-0.020, -0.050, 0.050), v(-0.030, -0.120, 0.044), v(-0.022, -0.200, 0.030)], 0.0050, VIOLET, 7, 4)
	if s != "stealth": for g: float in GG: b.seams(range(5).map(func(i: int) -> Vector3: return on(b, Q, 0.5 - g * lerpf(0.10, 0.16, i / 4.0), lerpf(-0.080, -w + 0.026, i / 4.0), 0.0032).origin), Q.out(0.5 - g * 0.12, -0.15), 0.0018)
	b.hoop(v(0.002, -w + 0.004, 0), Y, 0.0325, 0.012, 0.012, RING, 26, 0.004); b.hoop(v(0.002, -w - 0.010, 0), Y, 0.0290, 0.010, 0.010, HIDE, 26, 0.003); b.paint(b.rect(0, 0, 0.004, 0.022), C, on(b, Q, 0.25, -0.200, 0.0030), 0.0008)
## Talons on the closed hand of forge_bots.gd.
static func claws(b, l: float, h: float) -> void:
	for q in 4: var z := (q - 1.5) * 0.0232 * h; var o := v(0, -l, z); horn(b, [o + v(-0.044, -0.008, 0) * h, o + v(-0.047, 0.010, 0) * h, o + v(-0.040, 0.030, 0) * h, o + v(-0.026, 0.044, 0) * h], [0.0085, 0.0080, 0.0050, 0.0006], CLAW, 9, 0.8)
## The same hand open, three talons and a thumb, for the picture in the armory.
static func paw(b, w: float, s: String) -> void:
	var m: Array = B if s == "proto" else A; var y := -w - 0.012; var Q := soft([[y - 0.088, 0.016, -0.036, 0.036, 2.3, 0.0], [y - 0.050, 0.022, -0.042, 0.042, 2.3, 0.0], [y - 0.010, 0.021, -0.030, 0.030, 2.2, 0.0], [y + 0.004, 0.018, -0.022, 0.022, 2.1, 0.0]]); b.body(Q, [y - 0.088, y - 0.070, y - 0.050, y - 0.030, y - 0.010, y + 0.004], 20, HIDE); b.shell(Q, [[y - 0.084, 0.02, 0.48], [y - 0.070, -0.02, 0.52], [y - 0.040, -0.03, 0.53], [y - 0.012, 0.0, 0.50], [y - 0.004, 0.04, 0.46]], 16, 0.004, m, 0.006, I, 0.003)
	if s == "proto": pit(b, on(b, Q, 0.25, y - 0.046, 0.0045), 0.0110, 0.0190, VIOLET, B2)
	for e: Array in [[-0.030, -0.30, 1.0], [0.0, 0.0, 1.12], [0.030, 0.30, 0.95]]:
		var d := v(0, -cos(e[1]), sin(e[1])); var o := v(0, y - 0.082, e[0]); var k: float = e[2]; var c := -X; var P := [o, o + (d * 0.040 + X * 0.012) * k, o + (d * 0.076 + X * 0.004) * k, o + (d * 0.112 + c * 0.022) * k, o + (d * 0.140 + c * 0.056) * k]
		horn(b, P.slice(0, 3), [0.0125 * k, 0.0115 * k, 0.0100 * k], HIDE, 11); horn(b, [P[0] + X * 0.004, (P[0] + P[1]) * 0.5 + X * 0.007, P[1] + X * 0.004], [0.0090 * k, 0.0115 * k, 0.0080 * k], m, 11, 0.9); b.ball_(P[1], 0.0118 * k, RING, 1.0, 12, 7); horn(b, P.slice(1), [0.0100 * k, 0.0105 * k, 0.0075 * k, 0.0008], CLAW, 12, 0.85)
	horn(b, [v(-0.004, y - 0.022, -0.030), v(-0.018, y - 0.044, -0.058), v(-0.030, y - 0.070, -0.070)], [0.0125, 0.0115, 0.0095], HIDE, 11); horn(b, [v(-0.026, y - 0.062, -0.067), v(-0.040, y - 0.090, -0.070), v(-0.062, y - 0.116, -0.058)], [0.0105, 0.0080, 0.0008], CLAW, 12, 0.85); b.ball_(v(-0.018, y - 0.044, -0.058), 0.0120, RING, 1.0, 12, 7)

# ---------------------------------------------------------------- hind legs: thigh forward, shank back, a long foot bone down to the toes

static func legu(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var l: float = q.thigh; var M: GDScript = man(); b.cyl(v(-0.050, 0, 0), v(0.050, 0, 0), 0.054, HIDE, 24, 0.004); horn(b, [v(0, 0, 0), v(0.004, -0.15, 0.004), v(0, -l, 0)], [0.054, 0.048, 0.036], HIDE, 18)
	var Q := soft([[-l + 0.034, 0.045, -0.056, 0.048, 2.9, 0.004], [-0.300, 0.050, -0.064, 0.052, 2.9, 0.006], [-0.210, 0.059, -0.076, 0.064, 2.8, 0.010], [-0.110, 0.068, -0.086, 0.078, 2.7, 0.015], [-0.030, 0.066, -0.082, 0.078, 2.6, 0.020], [0.036, 0.050, -0.062, 0.058, 2.4, 0.026], [0.074, 0.026, -0.034, 0.032, 2.2, 0.030]])
	b.shell(Q, [[-l + 0.040, -0.20, 0.52], [-l + 0.056, -0.23, 0.56], [-0.280, -0.23, 0.58], [-0.210, -0.20, 0.58], [-0.130, -0.13, 0.57], [-0.060, -0.05, 0.56], [0.000, 0.00, 0.54], [0.045, 0.03, 0.51], [0.072, 0.08, 0.47]], 30, 0.0040, A, 0.012, I, 0.0040); b.cyl(v(0.036, 0.068, 0), v(0.037, 0.082, 0), 0.020, A, 16, 0.004)
	for i in 6: var a := 0.62 + i * 0.047; var P := []; for t in 5: var y := lerpf(0.010, -l + 0.060, t / 4.0); P.append(Q.at(a + 0.02 * sin(t + i), y) + Q.out(a, y) * -0.004); if t == 4: horn(b, P, [0.0110, 0.0190, 0.0180, 0.0140, 0.0080], B if i % 2 else B2, 9) # the muscle on the inside
	if s != "stealth": b.seams(range(6).map(func(i: int) -> Vector3: return on(b, Q, lerpf(0.10, 0.04, i / 5.0), lerpf(-0.030, -l + 0.070, i / 5.0), 0.0043).origin), Q.out(0.07, -0.2), 0.0022); b.seams(range(4).map(func(i: int) -> Vector3: return on(b, Q, lerpf(-0.08, 0.10, i / 3.0), -l + 0.092, 0.0043).origin), Q.out(0.0, -0.3), 0.0022)
	match s:
		"base": pit(b, on(b, Q, 0.25, -0.040, 0.0045), 0.0200, 0.0520, B); pit(b, on(b, Q, 0.30, -0.260, 0.0045), 0.0120, 0.0270, HIDE)
		"scout": M.lens(b, on(b, Q, 0.25, -0.020, 0.0050), 0.0300); b.cap(on(b, Q, 0.20, -0.200, 0.004).origin, Q.out(0.20, -0.200), 0.0060, D2)
		"proto":
			pit(b, on(b, Q, 0.25, -0.050, 0.0045), 0.0260, 0.0640, VIOLET, B2); for i in 5: var a := 0.15 + i * 0.045; horn(b, [Q.at(a, 0.040) + Q.out(a, 0.04) * 0.004, Q.at(a, -0.020) + Q.out(a, -0.02) * 0.016, Q.at(a + 0.02, -0.090) + Q.out(a, -0.09) * 0.014, Q.at(a, -0.150) + Q.out(a, -0.15) * 0.002], [0.0060, 0.0100, 0.0090, 0.0030], B if i % 2 else B2, 9)
			for i in 6: var p := on(b, Q, 0.16 + i * 0.036, 0.020 - (i % 2) * 0.06, 0.012); horn(b, [p.origin, p.origin + p.basis.z * 0.020, p.origin + p.basis.z * 0.036 + Y * 0.010], [0.0055, 0.0040, 0.0008], CLAW, 8)
	ball(b, v(0, -l, 0), 0.0470, 0.052); b.paint(b.rect(0, 0, 0.005, 0.034), C, on(b, Q, 0.25, -0.160, 0.0042), 0.0008); return b

static func legl(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var l: float = q.shin; var c = man().Cage.new({a1 = [0.030, 0.078, -0.070], a2 = [0.046, 0.044, -0.096], a3 = [0.044, -0.026, -0.104], a4 = [0.026, -0.080, -0.080], b1 = [0.046, 0.070, -0.040], b2 = [0.062, 0.036, -0.046], b3 = [0.060, -0.036, -0.050], b4 = [0.036, -0.086, -0.052]}); var mid := v(0, -0.02, 0)
	b.slab(c.V, c.both("~a1 a1 a2 ~a2|~a2 a2 a3 ~a3|~a3 a3 a4 ~a4|a1 b1 b2 a2|a2 b2 b3 a3|a3 b3 b4 a4"), A, 0.0, 0.014, 0.0055, 0.004, 2, 0.45, mid); b.blk(v(0, 0.0, -0.034), v(0.082, 0.084, 0.044), HIDE, 0.010) # kneecap
	horn(b, [v(0, -0.02, 0), v(0, -0.2, 0.004), v(0, -l, 0)], [0.040, 0.030, 0.028], HIDE, 16)
	var Q := soft([[-l + 0.040, 0.034, -0.038, 0.038, 2.3], [-0.270, 0.036, -0.040, 0.044, 2.3], [-0.180, 0.046, -0.050, 0.062, 2.3], [-0.100, 0.053, -0.058, 0.070, 2.3], [-0.050, 0.044, -0.044, 0.056, 2.2]]); b.shell(Q, [[-l + 0.046, -0.36, 0.36], [-l + 0.060, -0.39, 0.39], [-0.250, -0.40, 0.40], [-0.160, -0.40, 0.40], [-0.110, -0.38, 0.38], [-0.078, -0.32, 0.32, -0.012]], 26, 0.0040, A, 0.010, I, 0.0038)
	for i in 4: var a := 0.41 + i * 0.06; var P := []; for t in 4: var y := lerpf(-0.050, -l + 0.036, t / 3.0); P.append(Q.at(a, y) - Q.out(a, y) * 0.004); if t == 3: horn(b, P, [0.0120, 0.0170, 0.0130, 0.0070], B if i % 2 else B2, 9)
	if s != "stealth": for g: float in GG: b.seams(range(5).map(func(i: int) -> Vector3: return on(b, Q, g * lerpf(0.12, 0.07, i / 4.0), lerpf(-0.115, -l + 0.058, i / 4.0), 0.0043).origin), Q.out(g * 0.1, -0.2), 0.0020)
	for g: float in GG:
		if s == "scout": b.cap(on(b, Q, 0.22 * g, -0.150, 0.004).origin, Q.out(0.22 * g, -0.150), 0.0060, D2)
		else: pit(b, on(b, Q, 0.25 * g, -0.125, 0.0045), 0.0120 if s != "proto" else 0.0150, 0.0160 if s != "proto" else 0.0300, {"base": HIDE, "stealth": B, "proto": VIOLET}[s], RING if s != "proto" else B2)
	ball(b, v(0, -l, 0), 0.0370, 0.040); for i in 2: b.hoop(v(0, -l + 0.034 - i * 0.012, 0.002), Y, 0.0400, 0.010, 0.0095, B2 if s != "stealth" else HIDE, 24, 0.004)
	return b

static func meta(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var l: float = q.meta; horn(b, [v(0, -0.01, 0), v(0, -0.18, 0.002), v(0, -l, 0)], [0.034, 0.027, 0.030], HIDE, 16)
	var Q := soft([[-l + 0.034, 0.042, -0.044, 0.042, 2.3], [-0.250, 0.036, -0.038, 0.038, 2.3], [-0.150, 0.037, -0.040, 0.042, 2.3], [-0.060, 0.043, -0.044, 0.056, 2.3], [-0.022, 0.038, -0.034, 0.054, 2.2]]); b.shell(Q, [[-l + 0.040, -0.5, 0.5], [-l + 0.054, -0.5, 0.5], [-0.250, -0.5, 0.5], [-0.150, -0.5, 0.5], [-0.080, -0.5, 0.5], [-0.050, -0.5, 0.5]], 28, 0.0040, A, 0.010, I, 0.0038); b.shell(Q, [[-0.0505, 0.11, 0.89], [-0.036, 0.14, 0.86], [-0.026, 0.19, 0.81]], 20, 0.0040, A, 0.010, I, 0.0034)
	horn(b, [v(0, -0.060, 0.044), v(0, -0.010, 0.060), v(0, 0.046, 0.078), v(0, 0.100, 0.088)], [0.0250, 0.0215, 0.0150, 0.0050], A, 14, 0.80) # the spur at the hock
	if s != "stealth": for g: float in GG: b.seams(range(5).map(func(i: int) -> Vector3: return on(b, Q, g * lerpf(0.13, 0.09, i / 4.0), lerpf(-0.070, -l + 0.060, i / 4.0), 0.0043).origin), Q.out(g * 0.1, -0.15), 0.0020)
	for g: float in GG:
		if s == "base": pit(b, on(b, Q, 0.27 * g, -0.080, 0.0045), 0.0125, 0.0170, HIDE)
		if s == "proto": var P := []; for t in 5: var y := lerpf(-0.040, -l + 0.060, t / 4.0); P.append(Q.at(g * (0.36 + 0.04 * sin(t * 1.4)), y) + Q.out(g * 0.36, y) * 0.004); if t == 4: horn(b, P, [0.0100, 0.0150, 0.0140, 0.0130, 0.0070], B, 10)
	b.hoop(v(0, -l + 0.030, 0), Y, 0.0440, 0.012, 0.014, RING, 26, 0.004); ball(b, v(0, -l, 0), 0.0360, 0.040); return b

## Three thick toes with claws and one behind, the toe joint at the origin and the ground `sole` below it.
static func foot(q: Dictionary, s: String) -> RefCounted:
	var b = Smith.new(); var y0: float = -q.sole / 1.14; var grown := s == "proto"; var m: Array = B if grown else A
	var Q := soft([[-0.066, 0.012, y0 * 0.66, y0 * 0.40, 2.1], [-0.050, 0.025, y0 * 0.80, y0 * 0.14, 2.2], [-0.026, 0.036, y0 + 0.018, 0.012, 2.3], [0.010, 0.046, y0 + 0.012, 0.026, 2.4], [0.040, 0.050, y0 + 0.010, 0.018, 2.5], [0.066, 0.046, y0 + 0.012, -0.010, 2.4], [0.090, 0.036, y0 + 0.018, y0 * 0.36, 2.3]]); b.body(Q, [-0.066, -0.058, -0.050, -0.038, -0.026, -0.008, 0.010, 0.026, 0.040, 0.054, 0.066, 0.078, 0.090], 22, HIDE, LAST); b.shell(Q, [[-0.030, 0.33, 0.67], [-0.016, 0.29, 0.71], [0.030, 0.28, 0.72], [0.058, 0.31, 0.69]], 14, 0.0050, m, 0.008, LAST, 0.0036)
	for e: Array in [[-0.42, 0.150, 0.94], [0.0, 0.176, 1.06], [0.42, 0.150, 0.94]]:
		var d := v(sin(e[0]), 0, -cos(e[0])); var L: float = e[1]; var k: float = e[2]; var up := Y * y0; var P := [d * 0.040 + up * 0.52, d * L * 0.52 + up * 0.36, d * L * 0.80 + up + Y * 0.028 * k, d * L * 0.98 + up + Y * 0.021 * k]
		horn(b, P, [0.0260 * k, 0.0250 * k, 0.0220 * k, 0.0170 * k], HIDE, 14); horn(b, [P[0] + Y * 0.013, (P[0] + P[1]) * 0.5 + Y * 0.018, P[1] + Y * 0.012], [0.0200 * k, 0.0245 * k, 0.0190 * k], m, 14, 0.9); horn(b, [P[1] + Y * 0.012 + d * 0.010, (P[1] + P[2]) * 0.5 + Y * 0.015, P[2] + Y * 0.008], [0.0190 * k, 0.0225 * k, 0.0180 * k], m, 14, 0.9)
		horn(b, [d * L * 0.88 + up + Y * 0.024 * k, d * L * 1.04 + up + Y * 0.031 * k, d * L * 1.22 + up + Y * 0.020 * k, d * L * 1.36 + up - Y * 0.001], [0.0180 * k, 0.0170 * k, 0.0110 * k, 0.0010], CLAW, 14, 0.82); b.blk(d * L * 0.86 + up + Y * 0.007, v(0.032 * k, 0.014, L * 0.30), K, 0.004, v(0, atan2(-d.x, -d.z), 0)); if grown: b.wire([P[0] + Y * 0.034, P[1] + Y * 0.032], 0.0040, VIOLET, 6, 3)
	horn(b, [v(0, y0 * 0.35, 0.030), v(0, y0 * 0.48, 0.066), v(0, y0 + 0.026, 0.092)], [0.0240, 0.0200, 0.0160], m, 14); horn(b, [v(0, y0 + 0.030, 0.084), v(0, y0 + 0.024, 0.116), v(0, y0 - 0.001, 0.148)], [0.0160, 0.0110, 0.0010], CLAW, 12, 0.82); b.blk(v(0, y0 + 0.007, 0.074), v(0.028, 0.014, 0.046), K, 0.004); b.grow(1.14); return b

# ---------------------------------------------------------------- heads: neck joint at the origin, crown at Models.CROWN

static func head(s: String) -> RefCounted:
	var b = Smith.new()
	match s:
		"scout": # the same nine eyes the Anthrobots copied, on a neck of sinew
			var M: GDScript = man(); M.head_scout(b, false); stump(b); for g: float in GG: horn(b, [v(g * 0.116, 0.150, 0.034), v(g * 0.126, 0.200, 0.056), v(g * 0.130, 0.250, 0.092)], [0.0130, 0.0090, 0.0010], A, 12, 0.75)
		"stealth": skull_stealth(b)
		"proto": skull_proto(b)
		_: skull_base(b)
	return b
## The end of the neck, inside the head.
static func stump(b) -> void:
	horn(b, [v(0, -0.050, 0.030), v(0, 0.020, 0.012), v(0, 0.090, 0.0)], [0.046, 0.052, 0.050], HIDE, 18)
	for j in 10: var a := j * TAU / 10.0; horn(b, [v(cos(a) * 0.050, -0.056, 0.032 + sin(a) * 0.050), v(cos(a) * 0.057, 0.010, 0.014 + sin(a) * 0.060), v(cos(a) * 0.050, 0.080, sin(a) * 0.066)], [0.0110, 0.0130, 0.0100], B if j % 2 else B2, 9)

## A swept wedge: brow low over the eyes, crown, and a short tail that tapers to a point. [forward, half width, underside, top, squareness]
const ARCH := [[-0.246, 0.003, 0.134, 0.139, 2.0], [-0.230, 0.016, 0.130, 0.161, 2.0], [-0.194, 0.037, 0.127, 0.197, 2.1], [-0.140, 0.058, 0.121, 0.2330, 2.2], [-0.075, 0.076, 0.110, 0.2580, 2.3], [-0.005, 0.087, 0.095, 0.2680, 2.3], [0.055, 0.091, 0.074, 0.2620, 2.3], [0.105, 0.085, 0.058, 0.2360, 2.2], [0.143, 0.071, 0.048, 0.1930, 2.2], [0.170, 0.053, 0.042, 0.1440, 2.1], [0.186, 0.034, 0.042, 0.100, 2.0], [0.193, 0.016, 0.046, 0.070, 2.0], [0.1950, 0.003, 0.054, 0.058, 2.0]]
static func skull_base(b) -> void:
	stump(b); var Q := soft(ARCH); b.body(soft(ARCH.map(func(e: Array) -> Array: return [e[0], maxf(0.002, e[1] - 0.007), e[2] + 0.003, maxf(e[2] + 0.004, e[3] - 0.007), e[4]])), [-0.246, -0.230, -0.212, -0.194, -0.166, -0.130, -0.100, -0.070, -0.038, -0.005, 0.025, 0.055, 0.080, 0.105, 0.125, 0.143, 0.158, 0.170, 0.180], 30, HIDE, LAST)
	b.body(soft([[-0.030, 0.050, -0.110, 0.060, 2.5], [0.010, 0.074, -0.138, 0.076, 2.6], [0.060, 0.083, -0.146, 0.086, 2.6], [0.116, 0.080, -0.136, 0.070, 2.5]]), [-0.030, -0.010, 0.010, 0.035, 0.060, 0.090, 0.116], 24, HIDE)
	# bone: a ridge from the brow to the point of the tail, and on either side a forehead and a flank
	b.shell(Q, [[-0.2445, 0.330, 0.670], [-0.238, 0.390, 0.610], [-0.220, 0.425, 0.575], [-0.195, 0.440, 0.560], [-0.165, 0.450, 0.550], [-0.130, 0.457, 0.543], [-0.095, 0.462, 0.538], [-0.060, 0.465, 0.535], [-0.025, 0.466, 0.534], [0.010, 0.466, 0.534], [0.040, 0.466, 0.534], [0.070, 0.465, 0.535], [0.097, 0.462, 0.538], [0.122, 0.457, 0.543], [0.143, 0.452, 0.548], [0.158, 0.445, 0.555], [0.170, 0.436, 0.564], [0.184, 0.410, 0.590], [0.1905, 0.340, 0.660], [0.1940, 0.200, 0.800], [0.1949, 0.060, 0.940]], 14, 0.0095, A, 0.014, LAST, 0.0050)
	for g: float in GG:
		var e := func(a: float) -> float: return 0.5 + g * (0.5 - a)
		b.shell(Q, [[0.020, e.call(0.185), e.call(0.460)], [0.060, e.call(0.175), e.call(0.458)], [0.105, e.call(0.170), e.call(0.456)], [0.143, e.call(0.155), e.call(0.444)], [0.170, e.call(0.125), e.call(0.422)], [0.183, e.call(0.085), e.call(0.396)], [0.1895, e.call(0.045), e.call(0.330)]], 22, 0.0050, A, 0.012, LAST, 0.0036)
		b.shell(Q, [[-0.233, e.call(0.300), e.call(0.395)], [-0.216, e.call(0.245), e.call(0.424)], [-0.170, e.call(0.215), e.call(0.444)], [-0.110, e.call(0.205), e.call(0.455)], [-0.050, e.call(0.195), e.call(0.459)], [0.014, e.call(0.185), e.call(0.460)]], 16, 0.0050, A, 0.012, LAST, 0.0036)
		for i in 3: var y := -0.030 - i * 0.034; var P := []; for t in 4: var a: float = e.call(lerpf(0.245, 0.330, t / 3.0)); P.append(LAST * (Q.at(a, y - t * 0.007) + Q.out(a, y) * 0.0045)); if t == 3: horn(b, P, [0.0012, 0.0034, 0.0034, 0.0012], HIDE, 8) # gills
	for i in 8: var y := lerpf(0.010, -0.204, i / 7.0); var P := []; var k := lerpf(1.0, 0.42, i / 7.0); for t in 9: var a := lerpf(-0.205, 0.205, t / 8.0); P.append(LAST * (Q.at(a, y) + Q.out(a, y) * 0.002)); if t == 8: horn(b, P, [0.0060 * k, 0.0100 * k, 0.0120 * k, 0.0125 * k, 0.0125 * k, 0.0125 * k, 0.0120 * k, 0.0100 * k, 0.0060 * k], B if i % 2 else B2, 9) # ribs under the arch
	# the band it sees through, black, with two narrow eyes that slant down to the nose
	var W := soft([[0.004, 0.080, -0.146, 0.050, 2.5], [0.036, 0.087, -0.166, 0.050, 2.5], [0.080, 0.090, -0.172, 0.050, 2.5]]); b.shell(W, [[0.012, -0.215, 0.215], [0.018, -0.225, 0.225], [0.062, -0.235, 0.235], [0.076, -0.230, 0.230]], 28, 0.0, JET, 0.010, I, 0.003)
	for g: float in GG: b.shell(W, [[0.0245, 0.040 * g, 0.075 * g], [0.0290, 0.034 * g, 0.115 * g], [0.0350, 0.052 * g, 0.152 * g], [0.0410, 0.092 * g, 0.172 * g], [0.0450, 0.135 * g, 0.176 * g]], 14, 0.0014, E, 0.001, I, 0.0004)
	# the face under it: cheekbones that come down from the skull, and a narrow jaw
	var c = man().Cage.new({a1 = [0.026, 0.012, -0.170], a2 = [0.054, 0.014, -0.140], a3 = [0.081, 0.024, -0.078], a4 = [0.087, 0.028, -0.030], b1 = [0.027, -0.022, -0.174], b2 = [0.046, -0.022, -0.142], b3 = [0.066, -0.020, -0.076], b4 = [0.074, -0.010, -0.034], c1 = [0.024, -0.070, -0.162], c2 = [0.035, -0.067, -0.134], c3 = [0.043, -0.048, -0.082], d1 = [0.017, -0.083, -0.136], t1 = [0.0905, 0.098, -0.026], t2 = [0.0905, 0.102, 0.004]}); var mid := v(0, -0.02, -0.03)
	b.slab(c.V, c.both("~a1 a1 b1 ~b1|a1 a2 b2 b1"), A, 0.0010, 0.016, 0.0040, 0.0, 1, 0.55, mid); b.slab(c.V, c.both("~b1 b1 c1 ~c1|b1 b2 c2 c1|~c1 c1 c2 d1 ~d1 ~c2"), A, 0.0010, 0.016, 0.0045, 0.002, 1, 0.55, mid); b.slabs(c.V, c.f("a2 a3 b3 b2|b2 b3 c3 c2"), A, 0.0012, 0.014, 0.0040, 0.0, 1, 0.55, mid); b.slabs(c.V, c.f("a3 a4 b4 b3|t1 t2 a4 a3"), A, 0.0012, 0.014, 0.0045, 0.003, 1, 0.55, mid)
	for i in 6: b.blk(v((i - 2.5) * 0.0080, -0.022, -0.1735 + absf(i - 2.5) * 0.0010), v(0.0054, 0.0120, 0.0060), S, 0.0014)
	for g: float in GG: pit(b, c.at("b2 b3 a3 a2" if g > 0 else "~b2 ~b3 ~a3 ~a2", 0.1, 0.1, 0.0010, mid), 0.0055, 0.0130, HIDE); ear(b, v(g * 0.086, 0.062, 0.022), g, 0.029)
static func ear(b, p: Vector3, g: float, r: float, m: Array = A) -> void: b.turn([[-0.014, r], [0.006, r], [0.013, r * 0.80], [0.013, r * 0.58], [0.007, r * 0.54]], m, b.along(p, p + X * g), 28, 0.004); b.turn([[0.006, r * 0.55], [0.010, r * 0.46], [0.012, 0.0]], RING, b.along(p, p + X * g), 24, 0.002); b.cap(p + X * g * 0.011, X * g, r * 0.17, D2)

static func skull_stealth(b) -> void: # a drop of black glass, longer behind than the Anthrobots'
	stump(b); var Q := soft([[-0.020, 0.050, -0.128, 0.050, 2.1], [0.020, 0.080, -0.150, 0.086, 2.1], [0.080, 0.103, -0.160, 0.130, 2.1], [0.140, 0.112, -0.152, 0.166, 2.1], [0.200, 0.103, -0.120, 0.172, 2.1], [0.242, 0.075, -0.070, 0.142, 2.0], [0.266, 0.040, -0.020, 0.094, 2.0], [0.2750, 0.010, 0.022, 0.050, 2.0]])
	b.body(soft(Q.s.map(func(e: Array) -> Array: return [e[0], maxf(0.004, e[1] - 0.006), e[2] + 0.006, e[3] - 0.006, e[4]])), [-0.020, 0.0, 0.020, 0.050, 0.080, 0.110, 0.140, 0.170, 0.200, 0.223, 0.242, 0.256, 0.266, 0.2750], 34, HIDE)
	b.shell(Q, [[0.006, -0.110, 0.110], [0.022, -0.150, 0.150], [0.060, -0.190, 0.190], [0.110, -0.225, 0.225], [0.160, -0.255, 0.255], [0.200, -0.290, 0.290], [0.232, -0.340, 0.340], [0.254, -0.410, 0.410], [0.2660, -0.495, 0.495], [0.2735, -0.499, 0.499]], 36, 0.0008, JET, 0.004, I, 0.002)
	for g: float in GG: b.shell(Q, [[-0.010, 0.118 * g, 0.499 * g], [0.020, 0.162 * g, 0.499 * g], [0.060, 0.202 * g, 0.499 * g], [0.110, 0.238 * g, 0.499 * g], [0.160, 0.268 * g, 0.499 * g], [0.200, 0.304 * g, 0.499 * g], [0.230, 0.352 * g, 0.499 * g], [0.248, 0.408 * g, 0.499 * g]], 18, 0.0075, A, 0.014, I, 0.0050); ear(b, v(g * 0.108, 0.080, 0.030), g, 0.030, A)
	var c = man().Cage.new({a1 = [0.030, 0.004, -0.150], b1 = [0.022, -0.036, -0.130], a2 = [0.066, 0.006, -0.112], b2 = [0.050, -0.030, -0.098], a3 = [0.082, 0.012, -0.040], b3 = [0.062, -0.020, -0.034]}); b.slab(c.V, c.both("~a1 a1 b1 ~b1|a1 a2 b2 b1|a2 a3 b3 b2"), A, 0.0, 0.016, 0.005, 0.003, 2, 0.35, v(0, 0.0, -0.03))
	b.shell(Q, [[0.118, -0.080, 0.080], [0.120, -0.082, 0.082], [0.1220, -0.080, 0.080]], 14, 0.0012, Smith.mt("6a6a6a", 0.0, 0.3, 7), 0.001, I, 0.0002)

static func skull_proto(b) -> void: # a mask of bone with horns, held on by what grew underneath
	stump(b); var Q := soft([[-0.040, 0.030, -0.128, 0.020, 2.1], [0.010, 0.062, -0.142, 0.076, 2.1], [0.070, 0.092, -0.140, 0.116, 2.2], [0.130, 0.106, -0.138, 0.136, 2.2], [0.190, 0.102, -0.118, 0.136, 2.2], [0.236, 0.078, -0.080, 0.108, 2.1], [0.262, 0.042, -0.040, 0.064, 2.0], [0.2740, 0.010, -0.004, 0.020, 2.0]])
	b.body(soft(Q.s.map(func(e: Array) -> Array: return [e[0], maxf(0.004, e[1] - 0.007), e[2] + 0.007, e[3] - 0.007, e[4]])), [-0.040, -0.016, 0.010, 0.040, 0.070, 0.100, 0.130, 0.160, 0.190, 0.214, 0.236, 0.250, 0.262, 0.2740], 30, B2)
	b.shell(Q, [[0.100, -0.050, 0.050], [0.124, -0.090, 0.090], [0.160, -0.105, 0.105], [0.196, -0.100, 0.100], [0.224, -0.080, 0.080], [0.238, -0.050, 0.050]], 14, 0.0110, A, 0.012, I, 0.0045) # brow plate
	b.shell(Q, [[0.236, -0.40, 0.40], [0.250, -0.46, 0.46], [0.262, -0.499, 0.499], [0.2715, -0.499, 0.499]], 26, 0.0065, A, 0.010, I, 0.0035)
	for g: float in GG:
		b.shell(Q, [[0.150, 0.118 * g, 0.200 * g], [0.176, 0.114 * g, 0.290 * g], [0.206, 0.108 * g, 0.330 * g], [0.230, 0.092 * g, 0.360 * g]], 14, 0.0065, A, 0.012, I, 0.0040); b.shell(Q, [[0.060, 0.340 * g, 0.499 * g], [0.120, 0.330 * g, 0.499 * g], [0.200, 0.345 * g, 0.499 * g], [0.228, 0.370 * g, 0.499 * g]], 12, 0.0065, A, 0.012, I, 0.0040)
		b.shell(Q, [[0.010, 0.030 * g, 0.140 * g], [0.040, 0.026 * g, 0.170 * g], [0.072, 0.030 * g, 0.150 * g], [0.092, 0.044 * g, 0.076 * g]], 10, 0.0075, A, 0.012, I, 0.0040) # cheeks
		var f := on(b, Q, 0.115 * g, 0.112, 0.004); b.hoop(f.origin, f.basis.z, 0.0200, 0.007, 0.010, B, 22, 0.003); b.ball_(f.origin - f.basis.z * 0.004, 0.0140, E, 1.0, 14, 8); b.ext(man().ring(0.0045, 10), 0.0, 0.0108, HIDE, 0.0, f)
		for i in 5: var a := g * (0.16 + i * 0.045); horn(b, [Q.at(a, 0.150) + Q.out(a, 0.15) * 0.002, Q.at(a + 0.012 * g, 0.112) + Q.out(a, 0.11) * 0.008, Q.at(a - 0.010 * g, 0.060) + Q.out(a, 0.06) * 0.004], [0.0070, 0.0110, 0.0060], B if i % 2 else B2, 9)
		pit(b, on(b, Q, 0.225 * g, 0.168, 0.0068), 0.0130, 0.0180, VIOLET, B2); pit(b, on(b, Q, 0.180 * g, 0.216, 0.0068), 0.0085, 0.0110, VIOLET, B2)
		horn(b, [v(g * 0.086, 0.186, 0.040), v(g * 0.118, 0.226, 0.074), v(g * 0.134, 0.290, 0.110), v(g * 0.140, 0.360, 0.150)], [0.0290, 0.0230, 0.0140, 0.0012], A, 14, 0.80); horn(b, [v(g * 0.092, 0.140, 0.050), v(g * 0.130, 0.156, 0.090), v(g * 0.156, 0.190, 0.146)], [0.0220, 0.0150, 0.0012], A, 12, 0.80); horn(b, [v(g * 0.076, 0.030, 0.0), v(g * 0.088, -0.006, -0.040), v(g * 0.070, -0.050, -0.090), v(g * 0.044, -0.084, -0.124)], [0.0200, 0.0190, 0.0140, 0.0016], A, 14, 0.62) # horns, and tusks for a jaw
		b.wire([v(g * 0.090, 0.110, 0.090), v(g * 0.112, 0.070, 0.128), v(g * 0.080, -0.010, 0.110), v(g * 0.050, -0.050, 0.070)], 0.0062, man().RED, 7, 4)
	for i in 7: var x := (i - 3) * 0.0105; horn(b, [v(x * 1.3, 0.040, -0.140 + absf(x) * 0.4), v(x * 1.2, -0.006, -0.152 + absf(x) * 0.5), v(x, -0.056, -0.142 + absf(x) * 0.4), v(x * 0.7, -0.100 + absf(x) * 0.6, -0.120)], [0.0085, 0.0095, 0.0080, 0.0030], B if i % 2 else B2, 9) # what hangs where a chin was
