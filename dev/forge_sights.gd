extends RefCounted
## Dev only: the sights and the grenades, one of each for either kind of robot. A sight stands on y = 0, the top of the rail, and is looked
## through at Models.SIGHT[kind][sight].up; where its glass goes is written there too. See dev/forge.gd.
const Smith := preload("res://dev/smith.gd")
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
static var A: Array = Smith.A; static var A2: Array = Smith.A2; static var B: Array = Smith.B; static var G: Array = Smith.G; static var D: Array = Smith.D; static var D2: Array = Smith.D2; static var K: Array = Smith.K; static var S: Array = Smith.S; static var Br: Array = Smith.Y; static var L: Array = Smith.L
static var GREEN: Array = Smith.mt("5cff4a", 0.0, 0.5, 3)
static var ICE: Array = Smith.mt("4ad8ff", 0.0, 0.5, 3)
static var VIOLET: Array = Smith.mt("7a24e8", 0.0, 0.5, 3)
static var HORN: Array = Smith.mt("2b2830", 0.35, 0.30)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func horn(b, P: Array, R: Array, m: Array, segs := 12, flat := 1.0) -> void: b.sweep(P, R, m[0], m[1], I, segs, 4, flat)

const LIST := ["Iron", "Iron_front", "Notch", "Notch_front", "Dot", "Holo", "Scope"]
static func sight(kind: String, what: String) -> RefCounted:
	var b = Smith.new(); Callable(load("res://dev/forge_sights.gd"), "_%s_%s" % [kind, what.to_lower()]).call(b); return b
static func grenade(kind: String, what: String) -> RefCounted:
	var b = Smith.new(); Callable(load("res://dev/forge_sights.gd"), "_%s_%s" % [kind, what]).call(b); return b

# ---------------------------------------------------------------- the Anthrobots'
static func _anthro_iron(b) -> void: peep(b, 0.0, 0.0, 0.0365, 0.0095)
static func _anthro_iron_front(b) -> void: post(b, 0.0, 0.0, 0.0365)
static func _anthro_notch(b) -> void: # cut into a slide: two blades with a green dot each
	for g: float in GG: b.blk(v(g * 0.0066, 0.0030, 0), v(0.0058, 0.0110, 0.0074), D, 0.0008); b.blk(v(g * 0.0066, 0.0058, 0.0039), v(0.0018, 0.0018, 0.0006), GREEN, 0.0)
	b.blk(v(0, 0.0, 0), v(0.0190, 0.0040, 0.0110), D, 0.0008)
static func _anthro_notch_front(b) -> void: b.blk(v(0, 0.0030, 0), v(0.0032, 0.0110, 0.0074), D, 0.0006); b.blk(v(0, 0.0066, 0.0039), v(0.0019, 0.0019, 0.0006), GREEN, 0.0); b.blk(v(0, 0.0, -0.001), v(0.0100, 0.0030, 0.0160), D, 0.0008)
static func _anthro_dot(b) -> void: dot(b, 0.0435, 0.0, 0.0)
static func _anthro_holo(b) -> void: holo(b, 0.0440, 0.0, 0.0)
static func _anthro_scope(b) -> void:
	var t: Transform3D = b.along(v(0, 0.0565, 0.140), v(0, 0.0565, -1)); b.turn([[0.0, 0.0165], [0.0, 0.0225], [0.040, 0.0225], [0.052, 0.0170], [0.095, 0.0170], [0.103, 0.0215], [0.128, 0.0215], [0.136, 0.0170], [0.222, 0.0170], [0.268, 0.0290], [0.340, 0.0290], [0.340, 0.0250], [0.330, 0.0245]], D, t, 28, 0.0016)
	for i in 10:
		b.hoop(v(0, 0.0565, 0.040 - i * 0.0022), Z, 0.0222, 0.002, 0.0011, D2, 26, 0.0)
	b.hoop(v(0, 0.0565, -0.186), Z, 0.0300, 0.003, 0.004, Br, 28, 0.0006)
	b.cyl(v(0, 0.0745, 0.022), v(0, 0.0925, 0.022), 0.0125, D, 18, 0.0012)
	b.cyl(v(0.016, 0.0565, 0.022), v(0.034, 0.0565, 0.022), 0.0125, D, 18, 0.0012)
	b.cyl(v(-0.016, 0.0565, 0.022), v(-0.030, 0.0565, 0.022), 0.0140, D, 18, 0.0012)
	b.optic(v(0, 0.0565, -0.186), F, 0.0236, D)
	var lens: Transform3D = b.face(v(0, 0.0565, 0.134), Z)
	var rows := []
	for q in 4:
		var a := q / 3.0 * PI * 0.45
		var row := PackedVector3Array()
		for i in 20:
			var w := i * TAU / 20
			row.append(v(cos(w) * cos(a) * 0.0165, sin(w) * cos(a) * 0.0165, sin(a) * 0.003))
			if i == 19: rows.append(row)
	b.skin(rows, L[0], L[1], lens)
	for z: float in [0.062, -0.040]:
		b.hoop(v(0, 0.0565, z), Z, 0.0218, 0.005, 0.018, D2, 26, 0.0015)
		b.blk(v(0, 0.0175, z), v(0.026, 0.040, 0.018), D2, 0.003)
		b.blk(v(0, 0.0045, z), v(0.036, 0.012, 0.024), D, 0.002)
		b.cap(v(-0.0180, 0.0045, z), -X, 0.005, S)

# ---------------------------------------------------------------- the Xenobots': grown, not made. Bone round the glass, sinew underneath
## A foot that grips the rail like a claw.
static func foot(b, w: float, z0: float, z1: float, h := 0.012) -> void:
	var mid := (z0 + z1) * 0.5; var l := absf(z1 - z0) * 0.5
	b.sweep([v(0, 0.002, mid + l), v(0, h * 0.62, mid + l * 0.55), v(0, h * 0.78, mid), v(0, h * 0.55, mid - l * 0.6), v(0, 0.001, mid - l * 1.12)], [w * 0.30, w * 0.82, w, w * 0.78, w * 0.12], B[0], B[1], I, 14, 3, 0.62)
	for g: float in GG:
		for q: float in [-0.45, 0.45]: horn(b, [v(g * w * 0.55, h * 0.75, mid + q * l), v(g * w * 1.02, h * 0.45, mid + q * l * 1.05), v(g * w * 1.00, -0.004, mid + q * l * 1.1), v(g * w * 0.72, -0.010, mid + q * l * 1.1)], [0.0034, 0.0042, 0.0032, 0.0006], A, 9, 0.8)
## A closed frame round the line of sight. path: turns 0 to 1 -> a point; thick at the foot, slim at the top.
static func rim(b, path: Callable, z: float, deep: float, thin: float, m: Array, n := 26, foot_ := 0.75) -> void:
	var P := []; var R := []
	for i in n + 1: var t := i / float(n); var p: Vector2 = path.call(t); P.append(v(p.x, p.y, z)); R.append(deep * lerpf(1.0, 1.0 + foot_, pow(maxf(0.0, cos(t * TAU)), 2.0)))
	P[n] = P[0]; b.sweep(P, R, m[0], m[1], I, 12, 1, thin / deep)
static func oval(cy: float, rx: float, ry: float) -> Callable: return func(t: float) -> Vector2: return u(sin(t * TAU) * rx, cy - cos(t * TAU) * ry)
## All three are one saddle of bone across the gun's back, as on the sheet: two legs, and between them whatever is looked through.
static func saddle(b, top: Array, holes := [], z := 0.0) -> void: # top: the right half of its upper outline, from the leg up to the middle
	var P := []; var half := bend([u(0, 0.0045), u(0.0090, 0.0032), u(0.0160, -0.0030), u(0.0195, -0.0110), u(0.0208, -0.0170)]) + [v(0.0268, -0.0174, 0.0008)] + bend([u(0.0272, -0.0110)] + top)
	for q: Vector3 in half: P.append(q)
	for i in range(half.size() - 1, 0, -1): if absf(half[i].x) > 0.0001: P.append(v(-half[i].x, half[i].y, half[i].z))
	b.cut(P, 0.0082, A, 0.0021, holes, 0.0004, Transform3D(Basis(F, Y, X), v(0, 0, z)), 4)
	for g: float in GG: b.ext([u(-0.0005, -0.0042), u(0.0008, -0.0010), u(0.0003, 0.0046), u(-0.0010, 0.0006)], -0.002, 0.0002, HORN, 0.0, b.at(v(g * 0.0226, 0.0050, z + 0.0083), v(0, 0, g * 0.22))) # an old crack in either leg
	b.sweep([v(0, 0.0005, z + 0.020), v(0, 0.0040, z + 0.010), v(0, 0.0040, z - 0.010), v(0, 0.0005, z - 0.022)], [0.0060, 0.0165, 0.0165, 0.0040], B[0], B[1], I, 14, 3, 0.36)
static func arc(cy: float, r: float, from: float, to: float, n: int) -> Array: return range(n + 1).map(func(i: int) -> Vector2: var a := deg_to_rad(lerpf(from, to, i / float(n))); return u(sin(a) * r, cy + cos(a) * r)) # degrees from straight up
static func bend(P: Array, step := 0.0026) -> Array: # a smooth line through these points, as corners for cut()
	var o := []
	for i in P.size() - 1:
		var a: Vector2 = P[maxi(i - 1, 0)]; var b_: Vector2 = P[i]; var c: Vector2 = P[i + 1]; var d: Vector2 = P[mini(i + 2, P.size() - 1)]; var n := maxi(1, roundi(b_.distance_to(c) / step))
		for q in n: var p := b_.cubic_interpolate(c, a, d, q / float(n)); o.append(v(p.x, p.y, 0.0003))
	o.append(v(P[-1].x, P[-1].y, 0.0003)); return o
static func _xeno_iron(b) -> void: # two horns, almost closing over the line of sight
	saddle(b, [u(0.0242, 0.0060), u(0.0212, 0.0200), u(0.0212, 0.0330), u(0.0196, 0.0440), u(0.0152, 0.0535), u(0.0118, 0.0565), u(0.0098, 0.0545), u(0.0116, 0.0475)] + arc(0.0365, 0.0138, 64.0, 180.0, 6))
static func _xeno_iron_front(b) -> void: # a thorn with a drop of light on it, in a low cup of bone
	b.sweep([v(0, 0.0005, 0.014), v(0, 0.0040, 0.006), v(0, 0.0040, -0.006), v(0, 0.0005, -0.016)], [0.0040, 0.0120, 0.0115, 0.0020], B[0], B[1], I, 14, 3, 0.42)
	for g: float in GG: horn(b, [v(g * 0.0030, 0.004, 0), v(g * 0.0090, 0.0085, 0), v(g * 0.0112, 0.0160, 0), v(g * 0.0098, 0.0240, -0.001)], [0.0050, 0.0048, 0.0034, 0.0005], A, 10, 0.72)
	horn(b, [v(0, 0.004, 0.0), v(0, 0.018, 0.001), v(0, 0.0300, 0.0005), v(0, 0.0352, 0.0)], [0.0052, 0.0032, 0.0018, 0.0011], A, 10); b.ball_(v(0, 0.0358, 0.0), 0.0016, ICE, 1.0, 10, 6)
static func _xeno_notch(b) -> void: # the small claw on a pistol's back
	b.sweep([v(0, 0.0, 0.010), v(0, 0.0020, 0.003), v(0, 0.0015, -0.006), v(0, -0.001, -0.014)], [0.0030, 0.0078, 0.0070, 0.0010], B[0], B[1], I, 12, 3, 0.45)
	for g: float in GG: horn(b, [v(g * 0.0030, 0.0005, 0.001), v(g * 0.0072, 0.0030, 0.0), v(g * 0.0080, 0.0078, -0.0005), v(g * 0.0058, 0.0136, -0.002)], [0.0026, 0.0025, 0.0020, 0.0003], A, 10, 0.75); b.ball_(v(g * 0.0076, 0.0070, 0.0020), 0.0008, ICE, 1.0, 8, 5)
static func _xeno_notch_front(b) -> void: horn(b, [v(0, 0.0, 0.010), v(0, 0.0036, 0.006), v(0, 0.0074, 0.001), v(0, 0.0082, -0.0008)], [0.0032, 0.0026, 0.0014, 0.0008], A, 10, 0.8); b.ball_(v(0, 0.0080, 0.0006), 0.0013, ICE, 1.0, 9, 5)
static func _xeno_dot(b) -> void: # a round eye in a ring of black gristle
	saddle(b, [u(0.0250, 0.0060), u(0.0243, 0.0240)] + arc(0.0435, 0.0242, 88.0, 0.0, 12), [arc(0.0435, 0.0184, 0.0, 348.0, 29).map(func(p: Vector2) -> Vector3: return v(p.x, p.y, 0.0003))])
	b.hoop(v(0, 0.0435, 0.0006), Z, 0.0190, 0.0036, 0.0150, HORN, 30, 0.0012); b.hoop(v(0, 0.0435, 0.0050), Z, 0.0164, 0.0016, 0.0050, K, 30, 0.0005); b.hoop(v(0, 0.0435, 0.0086), Z, 0.0186, 0.0009, 0.0010, D2, 30, 0.0)
	for g: float in GG: b.ball_(v(g * 0.0205, 0.0190, 0.0076), 0.0016, VIOLET, 1.0, 10, 5)
static func _xeno_holo(b) -> void: # a square eye with soft corners, and a lit gland under it
	saddle(b, [u(0.0252, 0.0060), u(0.0240, 0.0220), u(0.0240, 0.0440), u(0.0232, 0.0590), u(0.0205, 0.0645), u(0.0150, 0.0664), u(0, 0.0668)], [[v(-0.0180, 0.0262, 0.005), v(0.0180, 0.0262, 0.005), v(0.0176, 0.0604, 0.006), v(-0.0176, 0.0604, 0.006)]])
	b.cut([v(-0.0184, 0.0258, 0.005), v(0.0184, 0.0258, 0.005), v(0.0180, 0.0608, 0.006), v(-0.0180, 0.0608, 0.006)], 0.0075, HORN, 0.0010, [[v(-0.0160, 0.0282, 0.004), v(0.0160, 0.0282, 0.004), v(0.0156, 0.0584, 0.005), v(-0.0156, 0.0584, 0.005)]], 0.004, Transform3D(Basis(F, Y, X), v(0, 0, 0.0004)), 2)
	b.cut([v(-0.0130, 0.0092, 0.003), v(0.0130, 0.0092, 0.003), v(0.0112, 0.0212, 0.004), v(-0.0112, 0.0212, 0.004)], 0.0030, B, 0.0012, [], 0.004, Transform3D(Basis(F, Y, X), v(0, 0, 0.0074)), 2)
	b.ext(b.rect(0, 0.0160, 0.0076, 0.0040, 0.0010), 0.0, 0.0008, GREEN, 0.0003, b.at(v(0, 0, 0.0103))); for g: float in GG: b.wire([v(g * 0.0125, 0.0120, 0.0098), v(g * 0.0190, 0.0165, 0.0086), v(g * 0.0206, 0.0260, 0.0084)], 0.0013, B, 7, 3)
static func _xeno_scope(b) -> void: # a long skull with an eye at either end
	var P := [v(0, 0.0565, 0.132), v(0, 0.0565, 0.110), v(0, 0.0565, 0.060), v(0, 0.0570, 0.010), v(0, 0.0575, -0.060), v(0, 0.0565, -0.130), v(0, 0.0565, -0.184), v(0, 0.0565, -0.206)]
	b.sweep(P, [0.0225, 0.0235, 0.0175, 0.0205, 0.0235, 0.0265, 0.0300, 0.0285], B[0], B[1], I, 22, 4)
	b.sweep([v(0, 0.0700, 0.090), v(0, 0.0770, 0.040), v(0, 0.0810, -0.020), v(0, 0.0840, -0.090), v(0, 0.0830, -0.160), v(0, 0.0750, -0.232)], [0.0040, 0.0130, 0.0185, 0.0205, 0.0190, 0.0010], A[0], A[1], I, 14, 4, 0.48)
	for g: float in GG:
		b.sweep([v(g * 0.0170, 0.0600, 0.070), v(g * 0.0215, 0.0580, 0.010), v(g * 0.0255, 0.0560, -0.070), v(g * 0.0285, 0.0540, -0.150), v(g * 0.0180, 0.0560, -0.236)], [0.0010, 0.0105, 0.0140, 0.0135, 0.0008], A[0], A[1], I, 12, 4, 0.40)
		for q in 3: b.ext(range(12).map(func(k: int) -> Vector2: return u(cos(k * TAU / 12) * (0.0095 - q * 0.0018), sin(k * TAU / 12) * (0.0036 - q * 0.0006))), -0.004, 0.0010, ICE if q == 0 else VIOLET, 0.0004, b.face(v(g * (0.0326 - q * 0.0026), 0.0556, -0.090 + q * 0.040), X * g))
	b.hoop(v(0, 0.0565, 0.134), Z, 0.0228, 0.0052, 0.008, K, 26, 0.0016); b.hoop(v(0, 0.0565, -0.206), Z, 0.0296, 0.0050, 0.008, D2, 26, 0.0014); b.optic(v(0, 0.0565, -0.198), F, 0.0236, D); b.optic(v(0, 0.0565, 0.128), Z, 0.0165, D)
	for z: float in [0.052, -0.052]: # on two pairs of legs
		for g: float in GG: horn(b, [v(g * 0.0110, 0.0460, z), v(g * 0.0190, 0.0290, z + 0.004), v(g * 0.0165, 0.0130, z + 0.002), v(g * 0.0170, 0.0000, z - 0.002), v(g * 0.0120, -0.010, z - 0.004)], [0.0060, 0.0052, 0.0060, 0.0044, 0.0006], A, 11, 0.85)
		b.sweep([v(0, 0.046, z), v(0, 0.026, z), v(0, 0.004, z)], [0.0110, 0.0064, 0.0125], B[0], B[1], I, 12, 3)

# ---------------------------------------------------------------- grenades, 11 cm tall, standing on y = 0's middle
static func lever(b, y: float, r: float) -> void: # spoon, pin and ring
	b.cyl(v(0, y, 0), v(0, y + 0.012, 0), 0.0085, D, 14, 0.001); b.blk(v(0, y + 0.014, 0.001), v(0.014, 0.008, 0.018), D2, 0.0014); b.sweep([v(0, y + 0.018, -0.008), v(0, y + 0.018, 0.010), v(0, y + 0.008, r + 0.004), v(0, y - 0.024, r + 0.0065), v(0, y - 0.050, r + 0.004)], [0.0052, 0.0060, 0.0062, 0.0060, 0.0050], S[0], S[1], I, 8, 3, 0.22)
	b.cyl(v(-0.011, y + 0.013, -0.001), v(0.011, y + 0.013, -0.001), 0.0012, S, 8); var P := []; for i in 13: var a := i * TAU / 12.0; P.append(v(-0.0115 - 0.0015, y + 0.004 + cos(a) * 0.0095 - 0.0015, sin(a) * 0.0095))
	b.wire(P, 0.0011, S, 6, 2)
static func _anthro_stun(b) -> void: # a canister with holes in it, and a blue charge behind them
	b.cyl(v(0, -0.044, 0), v(0, 0.036, 0), 0.0165, ICE, 18, 0.0); b.turn([[-0.050, 0.0], [-0.050, 0.0190], [-0.047, 0.0215], [-0.036, 0.0215], [-0.034, 0.0195]], A, I, 22, 0.0012); b.turn([[0.026, 0.0195], [0.028, 0.0215], [0.038, 0.0215], [0.041, 0.0180], [0.041, 0.0]], A, I, 22, 0.0012)
	for i in 6: var a := i * TAU / 6; b.blk(v(cos(a) * 0.0188, -0.004, sin(a) * 0.0188), v(0.0050, 0.066, 0.0075), A, 0.0012, v(0, -a, 0))
	for y: float in [-0.013, 0.006]: b.hoop(v(0, y, 0), Y, 0.0210, 0.0040, 0.0060, A2, 24, 0.0010)
	b.hoop(v(0, 0.0165, 0), Y, 0.0218, 0.0040, 0.0040, B, 24, 0.0008); lever(b, 0.040, 0.0215)
static func _anthro_explosive(b) -> void: # the classic: cast iron in squares
	b.turn([[-0.040, 0.0], [-0.040, 0.0110], [-0.030, 0.0210], [-0.012, 0.0265], [0.008, 0.0265], [0.024, 0.0205], [0.034, 0.0120], [0.040, 0.0100], [0.040, 0.0]], B, I, 24, 0.001)
	for r in 5:
		var y := -0.029 + r * 0.0138; var rr: float = [0.0215, 0.0268, 0.0290, 0.0272, 0.0215][r]
		for i in 8: var a := (i + 0.5) * TAU / 8; var o := v(cos(a), [-0.62, -0.26, 0.0, 0.26, 0.62][r], sin(a)).normalized(); b.ext(b.rect(0, 0, rr * 0.62, 0.0112, 0.0022), -0.006, 0.0022, A if (r + i) % 3 else A2, 0.0016, b.face(v(cos(a) * rr, y, sin(a) * rr), o), 0.82)
	b.hoop(v(0, 0.0375, 0), Y, 0.0125, 0.004, 0.006, D2, 20, 0.001); lever(b, 0.040, 0.0265)
static func _xeno_stun(b) -> void: # a capsule of light held in bone
	b.turn([[-0.044, 0.0], [-0.044, 0.0090], [-0.034, 0.0170], [-0.016, 0.0205], [0.016, 0.0205], [0.034, 0.0170], [0.044, 0.0090], [0.044, 0.0]], ICE, I, 24, 0.0)
	for e: float in GG:
		var f := Transform3D(Basis(X, 0.0 if e > 0 else PI), Vector3.ZERO); b.turn([[0.026, 0.0195], [0.032, 0.0225], [0.040, 0.0190], [0.050, 0.0110], [0.057, 0.0]], B, f, 22, 0.0010)
		for i in 5: var a := (i + (0.0 if e > 0 else 0.5)) * TAU / 5; var d := v(cos(a), 0, sin(a)); horn(b, [d * 0.0110 + Y * e * 0.053, d * 0.0215 + Y * e * 0.040, d * 0.0250 + Y * e * 0.020, d * 0.0235 + Y * e * 0.002, d * 0.0212 - Y * e * 0.010], [0.0048, 0.0056, 0.0044, 0.0028, 0.0004], A, 10, 0.55)
	b.hoop(Vector3.ZERO, Y, 0.0228, 0.0030, 0.0050, D2, 26, 0.0010)
static func _xeno_explosive(b) -> void: # a seed pod: thorns all round, something burning in the cracks
	b.ball_(Vector3.ZERO, 0.0290, B, 1.0, 26, 14); var g := PI * (3.0 - sqrt(5.0)); var n := 34
	for i in n:
		var y := 1.0 - (i + 0.5) * 2.0 / n; var r := sqrt(1.0 - y * y); var d := v(cos(g * i) * r, y, sin(g * i) * r); var big := i % 3 != 1
		if big: b.ball_(d * 0.0240, 0.0092, A if i % 2 else A2, 1.0, 12, 6); var t := d.cross(v(0.3, 1, 0.2)).normalized() * 0.002; horn(b, [d * 0.0290, d * 0.0375 + t, d * 0.0480 + t * 3.0], [0.0052, 0.0028, 0.0003], A, 9)
		else: b.ball_(d * 0.0258, 0.0058, VIOLET, 1.0, 10, 5)

# ---------------------------------------------------------------- shared pieces of the Anthrobots' sights
static func post(b, z: float, y0: float, y1: float) -> void: # front sight with ears; the blade tip is on the sight line
	b.blk(v(0, y0 + 0.006, z), v(0.026, 0.012, 0.030), D, 0.002)
	for g: float in [-1.0, 1.0]:
		b.side([u(z - 0.010, y0 + 0.010), u(z + 0.012, y0 + 0.010), u(z + 0.004, y1 + 0.008), u(z - 0.004, y1 + 0.009)], 0.0014, D, 0.0006, g * 0.0100)
	b.blk(v(0, (y0 + y1) / 2 + 0.003, z), v(0.0026, y1 - y0 - 0.006, 0.0034), D2, 0.0); b.blk(v(0, y1 - 0.0015, z + 0.0018), v(0.0022, 0.0030, 0.0008), G, 0.0)
static func peep(b, z: float, y0: float, y1: float, _r := 0.0100) -> void: # rear sight after the sheet: two tall blades on broad shoulders, and a bar with a notch between them
	var f := Transform3D(Basis(F, Y, X), v(0, y0, z)); var h := y1 - y0
	b.cut([v(-0.0205, 0.0, 0.001), v(0.0205, 0.0, 0.001), v(0.0198, 0.0100, 0.003), v(0.0162, 0.0185, 0.003), v(-0.0162, 0.0185, 0.003), v(-0.0198, 0.0100, 0.003)], 0.0140, D, 0.0016, [], 0.004, f, 2)
	b.cut([v(-0.0140, 0.0140, 0.0005), v(0.0140, 0.0140, 0.0005), v(0.0140, h - 0.0052, 0.0005), v(0.0038, h - 0.0052, 0.0006), v(0.0030, h - 0.0110, 0.0012), v(-0.0030, h - 0.0110, 0.0012), v(-0.0038, h - 0.0052, 0.0006), v(-0.0140, h - 0.0052, 0.0005)], 0.0042, D2, 0.0007, [], 0.004, f, 2)
	for g: float in [-1.0, 1.0]:
		b.side([u(z - 0.0085, y0 + 0.0150), u(z + 0.0085, y0 + 0.0150), u(z + 0.0062, y1 + 0.0110), u(z + 0.0030, y1 + 0.0130), u(z - 0.0050, y1 + 0.0130)], 0.0017, D, 0.0007, g * 0.0142)
		b.cyl(v(g * 0.0195, y0 + 0.007, z), v(g * 0.0245, y0 + 0.007, z), 0.0058, D2, 12, 0.001); b.cap(v(g * 0.0100, y0 + 0.0090, z + 0.0140), Z, 0.0022, S)
static func dot(b, y: float, z: float, base: float) -> void: # a small reflex sight after the sheet: a thin hood on a low box with one button. y is the middle of its window
	var h := y - base; var f := Transform3D(Basis(F, Y, X), v(0, base, z)); var W: Array = Smith.mt("4e5052", 0.50, 0.50)
	b.cut([v(-0.0236, 0.0, 0.001), v(0.0236, 0.0, 0.001), v(0.0236, 0.0196, 0.003), v(0.0204, 0.0256, 0.004), v(-0.0204, 0.0256, 0.004), v(-0.0236, 0.0196, 0.003)], 0.0180, W, 0.0016, [], 0.004, f, 3)
	b.cut([v(-0.0208, 0.0180, 0.001), v(0.0208, 0.0180, 0.001), v(0.0204, h + 0.0180, 0.0085), v(-0.0204, h + 0.0180, 0.0085)], 0.0056, W, 0.0011, [[v(-0.0174, h - 0.0144, 0.0022), v(0.0174, h - 0.0144, 0.0022), v(0.0172, h + 0.0148, 0.0062), v(-0.0172, h + 0.0148, 0.0062)]], 0.004, f, 3)
	var r: Transform3D = b.at(v(0, base, z + 0.0180)); b.hoop(r * v(0, 0.0128, 0.0002), Z, 0.0046, 0.0016, 0.0022, D2, 18, 0.0005); b.cyl(r * v(0, 0.0128, -0.001), r * v(0, 0.0128, 0.0012), 0.0031, Smith.mt("e89a2e", 0.0, 0.30, 3), 14, 0.0005)
	for g: float in [-1.0, 1.0]:
		b.cap(r * v(g * 0.0176, 0.0060, 0.0002), Z, 0.0022, S); b.cap(v(g * 0.0236, base + 0.0075, z - 0.0090), X * g, 0.0034, S); b.cap(v(g * 0.0236, base + 0.0075, z + 0.0085), X * g, 0.0034, S); b.seam(v(g * 0.0238, base + 0.0145, z - 0.0165), v(g * 0.0238, base + 0.0145, z + 0.0165), X * g, 0.0010)
	b.cyl(v(0.0230, base + 0.0130, z - 0.0005), v(0.0290, base + 0.0130, z - 0.0005), 0.0060, D2, 18, 0.0012); for i in 9: var a := i * TAU / 9; b.blk(v(0.0268, base + 0.0130 + cos(a) * 0.0060, z - 0.0005 + sin(a) * 0.0060), v(0.0036, 0.0012, 0.0012), D, 0.0)
	b.ext(b.rect(0, 0, 0.0220, 0.0130, 0.0020), -0.002, 0.0008, D2, 0.0005, Transform3D(Basis(X, -PI / 2), v(0, base + 0.0256, z - 0.0118))) # the lamp's housing, in front of the glass
static func holo(b, y: float, z: float, base: float) -> void: # a square window under a thick hood, after the pictures: y is the middle of the window
	var W: Array = Smith.mt("4a4b4e", 0.55, 0.50); var face := Transform3D(Basis(F, Y, X), v(0, base, z + 0.0020)); var h := y - base
	b.cut([v(-0.0242, 0.0, 0.0020), v(0.0242, 0.0, 0.0020), v(0.0242, h - 0.0190, 0.0050), v(0.0214, h - 0.0110, 0.0050), v(0.0214, h + 0.0215, 0.0105), v(-0.0214, h + 0.0215, 0.0105), v(-0.0214, h - 0.0110, 0.0050), v(-0.0242, h - 0.0190, 0.0050)], 0.0165, W, 0.0016, [[v(-0.0168, h - 0.0142, 0.0045), v(0.0168, h - 0.0142, 0.0045), v(0.0168, h + 0.0142, 0.0055), v(-0.0168, h + 0.0142, 0.0055)]], 0.004, face, 3)
	for g: float in [-1.0, 1.0]: # its cheeks run forward and down
		b.cut([v(z - 0.0120, base + h + 0.0200, 0.0100), v(z - 0.0100, base, 0.0010), v(z - 0.0375, base, 0.0020), v(z - 0.0365, base + 0.0235, 0.0060), v(z - 0.0275, base + h - 0.0020, 0.0120), v(z - 0.0200, base + h + 0.0170, 0.0060)], 0.0021, W, 0.0009, [], 0.004, b.at(v(g * 0.0193, 0, 0)))
		b.cap(v(g * 0.0242, base + 0.0060, z - 0.0020), X * g, 0.0032, D2); b.blk(v(g * 0.0212, base + 0.0135, z - 0.0230), v(0.0050, 0.0250, 0.0270), W, 0.0018)
	b.blk(v(0, base + 0.0125, z - 0.0245), v(0.0390, 0.0235, 0.0240), D, 0.0016); b.blk(v(0, base + 0.0130, z - 0.0430), v(0.0300, 0.0215, 0.0150), Smith.mt("6b5c44", 0.10, 0.60), 0.0030); b.blk(v(0, base + 0.0025, z - 0.0100), v(0.0500, 0.0060, 0.0420), D2, 0.0014)
	var r: Transform3D = b.at(v(0, base, z + 0.0185)); b.ext(b.rect(0, 0.0125, 0.0410, 0.0225, 0.0024), -0.002, 0.0006, D, 0.0004, r)
	for g: float in [-1.0, 1.0]:
		for yy: float in [0.0205, 0.0045]: b.cap(r * v(g * 0.0172, yy, 0.0006), Z, 0.0021, D2)
		b.ext(b.rect(g * 0.0098, 0.0118, 0.0092, 0.0072, 0.0014), 0.0, 0.0018, D2, 0.0006, r)
	b.ext(range(8).map(func(i: int) -> Vector2: var a := (i + 0.5) * TAU / 8; return u(cos(a) * 0.0046, 0.0190 + sin(a) * 0.0046)), 0.0, 0.0019, D2, 0.0006, r)
	b.hoop(v(-0.0244, base + 0.0165, z + 0.0070), X, 0.0058, 0.0014, 0.0020, D2, 22, 0.0005); b.cyl(v(-0.0200, base + 0.0165, z + 0.0070), v(-0.0247, base + 0.0165, z + 0.0070), 0.0046, Smith.mt("e6b41e", 0.0, 0.28), 18, 0.0008)
	b.cyl(v(-0.0236, base + 0.0125, z - 0.0190), v(-0.0305, base + 0.0125, z - 0.0190), 0.0068, D2, 20, 0.0014); for i in 10: var a := i * TAU / 10; b.blk(v(-0.0280, base + 0.0125 + cos(a) * 0.0068, z - 0.0190 + sin(a) * 0.0068), v(0.0040, 0.0013, 0.0013), D, 0.0)
	b.sten(5, v(-0.0244, base + 0.0060, z + 0.0090), -X, 0.0150)
