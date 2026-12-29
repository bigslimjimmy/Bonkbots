extends RefCounted
## Dev only: the two ammunition crates after the user's sketch of 2026-12-28: pods that came down hard. Drafts: nothing in the game knows them yet.
## Metres, y up, the ground at y 0, the open side toward +z. The pod leans (TILT); what lies on the ground beside it is modelled where it lies.
const Smith := preload("res://dev/smith.gd")
const XG := preload("res://dev/forge_xguns.gd")
const Me := preload("res://dev/forge_melee.gd")
const Net := preload("res://dev/hide.gd")
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const LIST := ["pod_anthro", "pod_anthro_chute", "pod_xeno", "pod_xeno_cells_soft"]
const TILT := {"anthro": Vector3(-0.10, 0.0, -0.27), "xeno": Vector3(-0.10, 0.0, -0.30)} # euler: back a little, and over to the right
static var A: Array = Smith.A; static var A2: Array = Smith.A2; static var B: Array = Smith.B; static var G: Array = Smith.G; static var D: Array = Smith.D; static var D2: Array = Smith.D2; static var K: Array = Smith.K; static var S: Array = Smith.S; static var T: Array = Smith.T; static var RIM: Array = XG.RIM
static var FOAM: Array = Smith.mt("3b3c3d", 0.0, 0.90)
static var CLOTH: Array = Smith.mt("cf9a74", 0.0, 0.94)
static var CLOTH2: Array = Smith.mt("b87f58", 0.0, 0.94)
static var SEAM: Array = Smith.mt("7a4f36", 0.0, 0.94)
static var CORD: Array = Smith.mt("2a2723", 0.0, 0.90)
static var BRASS: Array = Smith.mt("a57b35", 0.9, 0.34)
static var AMBER: Array = Smith.mt("ffb35a", 0.0, 0.5, 3)
static var SOOT: Array = Smith.mt("23211f", 0.0, 0.92)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func make(id: String) -> RefCounted: var b = Smith.new(); Callable(load("res://dev/forge_pods.gd"), "_" + id).call(b); return b
static func tilt(kind: String) -> Transform3D: return Transform3D(Basis.from_euler(TILT[kind]), Vector3.ZERO)

# ---------------------------------------------------------------- the human one: a drop canister with two doors and a parachute
const R := 0.46
static func ring(a: float, r: float, y: float) -> Vector3: return v(sin(a) * r, y, cos(a) * r) # angle from the open side, to the right
## Bent plate from angle a0 to a1, from y0 to y1, between two radii.
static func plate(b, y0: float, y1: float, r0: float, r1: float, a0: float, a1: float, m: Array, inner: Array, xf := I, n := 0) -> void:
	if n == 0: n = maxi(3, ceili(absf(a1 - a0) / 0.14))
	var e := 0.006
	for i in n:
		var p := lerpf(a0, a1, i / float(n)); var q := lerpf(a0, a1, (i + 1.0) / n); var np := ring(p, 1, 0); var nq := ring(q, 1, 0); var mid := np + nq
		var l0 := p * r1; var l1 := q * r1; var uv := [u(l0, y0), u(l1, y0), u(l1, y1), u(l0, y1)]
		b.emit([ring(p, r1, y0 + e), ring(q, r1, y0 + e), ring(q, r1, y1 - e), ring(p, r1, y1 - e)], [np, nq, nq, np], mid, m, xf, uv); b.emit([ring(p, r0, y0), ring(q, r0, y0), ring(q, r0, y1), ring(p, r0, y1)], [-np, -nq, -nq, -np], -mid, inner, xf, uv)
		for s: float in GG: # the rims, with a worn bevel
			var y := y1 if s > 0.0 else y0; b.emit([ring(p, r0, y), ring(q, r0, y), ring(q, r1 - e, y), ring(p, r1 - e, y)], [Y * s, Y * s, Y * s, Y * s], Y * s, m, xf); var o := (np + Y * s).normalized(); var o2 := (nq + Y * s).normalized()
			b.emit([ring(p, r1 - e, y), ring(q, r1 - e, y), ring(q, r1, y - s * e), ring(p, r1, y - s * e)], [o, o2, o2, o], o + o2, b.edge(m), xf)
	for s: float in GG: var a := a1 if s > 0.0 else a0; var o := ring(a + s * PI * 0.5, 1, 0); b.emit([ring(a, r0, y0), ring(a, r1, y0), ring(a, r1, y1), ring(a, r0, y1)], [o, o, o, o], o, b.edge(m), xf)
static func _pod_anthro(b) -> void:
	var W := 0.92; var lo := 0.40; var hi := 1.18 # the opening: half its angle, and its sill and lintel
	# hull: a scorched skirt, the wall behind the opening, the shoulder
	b.turn([[-0.60, 0.30], [-0.42, R - 0.02], [-0.10, R], [lo - 0.03, R], [lo - 0.03, R - 0.03]], A, I, 40, 0.010)
	plate(b, lo - 0.03, hi + 0.03, R - 0.022, R, W, TAU - W, A, D)
	b.turn([[hi + 0.03, R - 0.03], [hi + 0.03, R], [1.27, R], [1.36, 0.448], [1.45, 0.415], [1.53, 0.360], [1.59, 0.300], [1.60, 0.262]], A, I, 40, 0.012)
	for y: float in [0.12, 1.265]: b.hoop(v(0, y, 0), Y, R + 0.010, 0.024, 0.030, D, 40, 0.004)
	for i in 14: var a := (i + 0.5) * TAU / 14; b.cap(ring(a, R + 0.001, 0.055), ring(a, 1, 0), 0.0105, S); b.cap(ring(a, 0.425, 1.428), ring(a, 0.80, 0.6), 0.0100, S)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]: b.sweep([ring(a + 0.4, R + 0.0005, 1.285), ring(a + 0.4, 0.4487, 1.36), ring(a + 0.4, 0.4155, 1.45), ring(a + 0.4, 0.3605, 1.53), ring(a + 0.4, 0.301, 1.59)], 0.0028, D[0], D[1], I, 5, 2)
	Me.stripes(b, v(0, 1.198, 0), v(0, 1.244, 0), R + 0.0025, 26, 0.16, Me.YEL, Me.INK)
	# two black longerons that carry the frame, and go on into the ground as legs
	for g: float in GG:
		var a := g * (W + 0.045); var f: Transform3D = b.face(ring(a, R - 0.004, 0), ring(a, 1, 0), Y)
		b.ext(b.rect(0, 0.36, 0.066, 1.86, 0.010), 0.0, 0.036, D, 0.006, f); b.ext(b.rect(0, 0.36, 0.026, 1.72, 0.006), 0.036, 0.043, D2, 0.002, f)
		for y: float in [-0.10, 0.16, 0.34, 1.22]: b.cap(f * v(0, y, 0.043), f.basis.z, 0.0125, S)
		for y: float in [0.50, 0.79, 1.08]: b.cyl(f * v(-g * 0.030, y - 0.055, 0.030), f * v(-g * 0.030, y + 0.055, 0.030), 0.0155, S, 12, 0.002); b.hoop(f * v(-g * 0.030, y, 0.030), Y, 0.0185, 0.005, 0.040, D2, 14, 0.002)
	for q: Array in [[lo - 0.055, lo + 0.002], [hi - 0.002, hi + 0.045]]: plate(b, q[0], q[1], R - 0.10, R + 0.024, -W - 0.02, W + 0.02, D, D)
	# the rack inside
	b.blk(v(0, 0.79, -0.02), v(0.74, 0.86, 0.030), D, 0.004); for g: float in GG: b.blk(v(g * 0.358, 0.79, 0.12), v(0.020, 0.80, 0.27), D2, 0.004)
	b.blk(v(0, 0.415, 0.150), v(0.70, 0.026, 0.34), D2, 0.004); b.blk(v(0, 1.165, 0.150), v(0.70, 0.024, 0.32), D2, 0.004); b.blk(v(0, 0.822, 0.170), v(0.70, 0.024, 0.36), D2, 0.005); b.blk(v(0, 0.829, 0.352), v(0.70, 0.050, 0.014), A2, 0.004); b.sten(29, v(-0.215, 0.829, 0.3592), Z, 0.21); b.sten(30, v(0.215, 0.829, 0.3592), Z, 0.21)
	b.blk(v(0, 1.140, 0.300), v(0.60, 0.016, 0.022), D, 0.003); b.blk(v(0, 1.130, 0.300), v(0.56, 0.006, 0.014), AMBER, 0.0) # work light
	# rounds, standing in a row; the last two have come loose
	b.blk(v(0, 0.872, 0.215), v(0.68, 0.016, 0.13), FOAM, 0.003)
	for i in 11:
		var x := -0.300 + i * 0.0500; var f := I.translated(v(x, 0.840, 0.215))
		if i == 9: f = Transform3D(Basis.from_euler(v(0.10, 0, -0.30)), v(0.176, 0.846, 0.245))
		if i == 10: f = Transform3D(Basis.from_euler(v(0.18, 0.2, -0.62)), v(0.208, 0.852, 0.290))
		b.turn([[0.0, 0.0], [0.0, 0.0205], [0.006, 0.0225], [0.018, 0.0225], [0.022, 0.0195], [0.030, 0.0195], [0.034, 0.0215], [0.172, 0.0215], [0.182, 0.0175]], BRASS, f, 16, 0.0016)
		b.turn([[0.180, 0.0180], [0.200, 0.0165], [0.226, 0.0110], [0.244, 0.0035], [0.246, 0.0]], D2, f, 16, 0.0020); b.hoop(f * v(0, 0.120, 0), f.basis.y, 0.0225, 0.003, 0.016, AMBER, 16, 0.0)
	# foam for the grenades and the pistol
	b.blk(v(0, 0.612, 0.150), v(0.690, 0.370, 0.250), FOAM, 0.008)
	for x: float in [-0.245, -0.095]: for y: float in [0.700, 0.535]: b.hoop(v(x, y, 0.276), Z, 0.0700, 0.0110, 0.026, K, 26, 0.003); b.cyl(v(x, y, 0.270), v(x, y, 0.2775), 0.0600, SOOT, 24, 0.0)
	b.ext(b.rect(0, 0, 0.300, 0.330, 0.030), 0.0, 0.0050, K, 0.002, b.face(v(0.170, 0.615, 0.2745), Z)); b.ext(b.rect(0, 0, 0.282, 0.312, 0.026), 0.0, 0.0056, SOOT, 0.0, b.face(v(0.170, 0.615, 0.2745), Z)); b.sten(28, v(0.170, 0.478, 0.2806), Z, 0.15)
	for x: float in [0.085, 0.240]: b.blk(v(x, 0.632, 0.290), v(0.016, 0.110, 0.034), T, 0.003)
	# the doors, flung wide: seen from inside
	for g: float in GG:
		var hinge := ring(g * (W - 0.015), R + 0.034, 0); var f := Transform3D(Basis(Y, g * (2.62 if g > 0.0 else 2.86)), hinge) * Transform3D(Basis(), -hinge) # turns about its pins
		var a0 := 0.0 if g > 0.0 else -W + 0.03; var a1 := W - 0.03 if g > 0.0 else 0.0; var y0 := lo - 0.035; var y1 := hi + 0.035; plate(b, y0, y1, R + 0.006, R + 0.030, a0, a1, A, A2, f, 9)
		for y: float in [y0 + 0.045, 0.79, y1 - 0.045]: plate(b, y - 0.014, y + 0.014, R - 0.014, R + 0.008, a0 + 0.05, a1 - 0.05, D, D, f, 9) # ribs
		for a: float in [a0 + 0.045, a1 - 0.045]: plate(b, y0 + 0.02, y1 - 0.02, R - 0.012, R + 0.008, a - 0.020, a + 0.020, D, D, f, 1)
		var am := (a0 + a1) * 0.5; var c: Transform3D = f * b.face(ring(am, R + 0.0055, 0.985), -ring(am, 1, 0), Y); b.sten(18 if g < 0.0 else 1, c * v(0, 0.060, 0.001), c.basis.z, 0.250, c.basis.y, A2); b.sten(20 if g < 0.0 else 31, c * v(0, 0.018, 0.001), c.basis.z, 0.200, c.basis.y, A2)
		c = f * b.face(ring(am, R + 0.004, 0.585), -ring(am, 1, 0), Y); b.ext(b.rect(0, -0.01, 0.250, 0.200, 0.02), 0.0, 0.030, T, 0.010, c); b.ext(b.rect(0, 0.075, 0.262, 0.060, 0.012), 0.030, 0.040, T, 0.005, c); for x: float in [-0.07, 0.07]: b.ext(b.rect(x, 0.02, 0.026, 0.150, 0.004), 0.034, 0.043, K, 0.002, c); b.ext(b.rect(x, -0.02, 0.036, 0.026, 0.004), 0.043, 0.049, D2, 0.002, c)
		var h: Transform3D = f * b.face(ring(a0 + 0.10 if g > 0.0 else a1 - 0.10, R + 0.030, 0.79), ring(a0 + 0.10 if g > 0.0 else a1 - 0.10, 1, 0), Y); b.loop_(h * v(0, -0.06, 0.004), h.basis.z, 0.12, 0.040, 0.008, D, h.basis.y)
	# vents down both flanks, where the smoke comes out
	for g: float in GG: for y: float in [0.62, 0.96]: b.vents(b.face(ring(g * 1.75, R + 0.001, y), ring(g * 1.75, 1, 0), Y), 0.200, 0.150, 4, SOOT)
	# the pack on top the parachute came out of: cloth, held by two black hoops
	b.turn([[1.585, 0.300], [1.625, 0.305], [1.640, 0.285]], D, I, 34, 0.006); var rows := []
	for i in 9: # a slack bulge with folds
		var t := i / 8.0; var row := PackedVector3Array(); for q in 60: var a := q * TAU / 60; var r := 0.262 + 0.020 * sin(t * PI) + 0.010 * sin(a * 11.0 + t * 1.5) * sin(t * PI) + 0.006 * sin(a * 23.0 - t * 2.0); row.append(ring(a, r, 1.625 + t * 0.155 + 0.008 * sin(a * 3.0))); if q == 59: rows.append(row)
	for i in 4: var t := (i + 1) / 4.0; var row := PackedVector3Array(); for q in 60: var a := q * TAU / 60; var r := lerpf(0.262, 0.03, pow(t, 0.8)); row.append(ring(a, r, 1.780 + 0.022 * sin(t * 2.6) + 0.010 * sin(a * 7.0 + t * 4.0) * (1.0 - t))); if q == 59: rows.append(row)
	b.skin(rows, CLOTH[0], CLOTH[1]); b.hoop(v(0, 1.785, 0), Y, 0.282, 0.026, 0.030, D, 34, 0.005)
	for i in 6: var a := i * TAU / 6 + 0.3; b.ext(b.rect(0, 0.075, 0.034, 0.165, 0.004), 0.0, 0.008, K, 0.002, b.face(ring(a, 0.284, 1.625), ring(a, 1, 0), Y)); b.loop_(ring(a, 0.292, 1.796), Y, 0.040, 0.036, 0.006, S, ring(a + PI * 0.5, 1, 0))
## The parachute and its lines, on the ground to the right.
static func _pod_anthro_chute(b) -> void:
	var t := tilt("anthro"); var hub := v(0.985, 0.0, 0.20); var L := 90; var C := 168; var GORES := 14; var cr := FastNoiseLite.new(); cr.seed = 9; cr.frequency = 3.4; cr.fractal_type = FastNoiseLite.FRACTAL_RIDGED; cr.fractal_octaves = 3; var big := FastNoiseLite.new(); big.seed = 21; big.frequency = 0.9
	var at := func(i: int, j: int) -> Vector3: # a fan of cloth: s out from the hub, k across from one hem to the other
		var s := i / float(L); var k := j / float(C) * 2.0 - 1.0; var turn := 0.44 + 0.28 * s - k * lerpf(0.30, 0.62, sqrt(s)); var hem := 1.12 + 0.045 * absf(sin((k * 0.5 + 0.5) * GORES * PI)) * s * s - 0.20 * k * k + 0.05 * sin(k * 4.0) + 0.10 * big.get_noise_1d(k * 2.0); var r := 0.05 + s * hem
		var q := hub + v(cos(turn), 0, sin(turn)) * r; var bend := 0.75 * big.get_noise_2d(q.x * 1.3 + 9.0, q.z * 1.3) + 0.6 * sin(s * 4.0 + k * 2.0) * s; var folds := 0.5 + 0.5 * sin(((k * 0.5 + 0.5) * GORES + bend) * TAU); var fine := 0.5 + 0.5 * sin(((k * 0.5 + 0.5) * GORES * 2.7 + bend * 1.4 + s * 2.0) * TAU)
		var air := 0.0; for e: Array in [[0.46, -0.20, 0.30, 0.215], [0.70, 0.34, 0.27, 0.165], [0.66, -0.62, 0.22, 0.110]]: air += float(e[3]) * exp(-(pow((s - float(e[0])) / float(e[2]), 2.0) + pow((k - float(e[1])) / (float(e[2]) * 1.5), 2.0))) # where air is still caught under it
		var y := air + 0.085 * (1.0 - smoothstep(0.0, 0.40, s)) + (0.018 + 0.034 * (1.0 - s) + air * 0.16) * folds * smoothstep(0.0, 0.10, s) + 0.0085 * fine * (0.3 + 0.7 * s) + 0.030 * maxf(0.0, cr.get_noise_2d(q.x, q.z)) * smoothstep(0.02, 0.3, s)
		var edge_ := smoothstep(1.0, 0.86, s) * smoothstep(1.0, 0.90, absf(k)); return v(q.x, lerpf(0.010 + 0.022 * folds, y + 0.012, edge_), q.z)
	var top := []; for i in L + 1: var row := PackedVector3Array(); for j in C + 1: row.append(at.call(i, j)); if j == C: top.append(row)
	var N := []
	for i in L + 1:
		var row := []; for j in C + 1: var a: Vector3 = top[mini(i + 1, L)][j] - top[maxi(i - 1, 0)][j]; var c: Vector3 = top[i][mini(j + 1, C)] - top[i][maxi(j - 1, 0)]; var n := a.cross(c).normalized(); row.append(n if n.y > 0.0 else -n)
		N.append(row)
	for i in L:
		for j in C:
			var g := (j + 0.5) / C * GORES; var m: Array = CLOTH if int(g) % 2 else CLOTH2; if fposmod(g, 1.0) < 0.06 or i >= L - 2: m = SEAM
			b.emit([top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]], [N[i][j], N[i + 1][j], N[i + 1][j + 1], N[i][j + 1]], Y, m, I, [u(i, j) * 0.012, u(i + 1, j) * 0.012, u(i + 1, j + 1) * 0.012, u(i, j + 1) * 0.012])
	var g := v(0.985, 0.075, 0.20) # the lines run together here
	b.hoop(g - v(0.02, 0, 0), X, 0.040, 0.012, 0.030, D, 18, 0.003); var r := RandomNumberGenerator.new(); r.seed = 4
	for i in 9:
		var a := 0.35 + i * 0.27; var p := t * ring(a, 0.296, 1.800); var out := t.basis * ring(a, 1, 0); var e := g + v(r.randf_range(-0.02, 0.02), r.randf_range(-0.02, 0.03), r.randf_range(-0.03, 0.03)); var far := 0.16 + 0.05 * (i % 4)
		var mid := p.lerp(e, 0.30) + out * far * 0.6 + X * far * 0.7 + Y * 0.10; var low := p.lerp(e, 0.74) + X * far * 0.75 + v(0, -0.05, 0.03 * (i - 4))
		b.sweep([p, p + out * 0.055 + Y * 0.030, mid, low, e], 0.0052, CORD[0], CORD[1], I, 6, 7)
	for i in 5: # and a few that tore, in loops on the ground
		var c := v(0.80 + i * 0.05, 0.02, 0.34 + 0.05 * i); var W2 := []; for q in 9: var a := q * 0.95 + i; W2.append(c + v(cos(a) * (0.09 + 0.02 * q), 0.012 + 0.03 * absf(sin(a * 0.7)), sin(a) * (0.05 + 0.016 * q))); if q == 8: b.sweep(W2, 0.0050, CORD[0], CORD[1], I, 6, 5)

# ---------------------------------------------------------------- the Xeno one: a seed of bone with a horn, split open down one side
const MOUTH := [Vector3(-0.135, 0.300, 0.0), Vector3(-0.135, 0.780, 0.0), 0.285] # the opening: a lozenge from here to here, this far across to each side
const BODY := [[Vector3(-0.02, -0.55, 0.0), Vector3(0.0, -0.10, 0.0), Vector3(0.0, 0.42, 0.0), Vector3(-0.005, 0.90, 0.0), Vector3(-0.005, 1.28, 0.0), Vector3(-0.060, 1.62, -0.02), Vector3(-0.055, 1.98, -0.03), Vector3(0.020, 2.40, -0.03)], [0.30, 0.44, 0.500, 0.475, 0.360, 0.205, 0.105, 0.006]]
const SPIKE := [[Vector3(0.170, 1.08, -0.02), Vector3(0.285, 1.40, -0.02), Vector3(0.325, 1.70, -0.02), Vector3(0.300, 2.00, -0.02)], [0.220, 0.135, 0.066, 0.005]]
# The body and its horns are round and stand upright, so they can be read off by height: that has no joints in it.
static var _round := {}
static func upright(p: Vector3, P: Array, R: Array) -> float:
	var key := hash(P); if not _round.has(key):
		var raw := []; for q in 1201: var t := q / 1200.0 * (P.size() - 1); var i := mini(int(t), P.size() - 2); raw.append([(P[i] as Vector3).cubic_interpolate(P[i + 1], P[maxi(i - 1, 0)], P[mini(i + 2, P.size() - 1)], t - i), cubic_interpolate(R[i], R[i + 1], R[maxi(i - 1, 0)], R[mini(i + 2, R.size() - 1)], t - i)])
		var y0: float = raw[0][0].y; var y1: float = raw[-1][0].y; var T := []
		for q in 301: var y := lerpf(y0, y1, q / 300.0); T.append(raw[raw.bsearch_custom(y, func(e: Variant, w: Variant) -> bool: return e[0].y < w)] if q < 300 else raw[-1])
		_round[key] = [y0, y1, T]
	var o: Array = _round[key]; var T: Array = o[2]; var u_ := clampf((p.y - o[0]) / (o[1] - o[0]), 0.0, 1.0) * 300.0; var i := mini(int(u_), 299); var f := u_ - i; var c: Vector3 = (T[i][0] as Vector3).lerp(T[i + 1][0], f); var r := lerpf(T[i][1], T[i + 1][1], f)
	var j0 := maxi(i - 6, 0); var j1 := mini(i + 7, 300); var dy: float = (j1 - j0) * (o[1] - o[0]) / 300.0; var slope := (absf(T[j1][1] - T[j0][1]) + Vector2(T[j1][0].x - T[j0][0].x, T[j1][0].z - T[j0][0].z).length()) / dy
	var over := maxf(0.0, maxf(p.y - o[1], o[0] - p.y)); return (Vector2(p.x - c.x, p.z - c.z).length() - r) / sqrt(1.0 + slope * slope) if over <= 0.0 else Vector2(maxf(0.0, Vector2(p.x - c.x, p.z - c.z).length() - r), over).length()
static func mouth(p: Vector3, grow := 0.0) -> float: # seen from the front
	var t := clampf((p.y - MOUTH[0].y) / (MOUTH[1].y - MOUTH[0].y), 0.0, 1.0); return Vector2(p.x - MOUTH[0].x, p.y - lerpf(MOUTH[0].y, MOUTH[1].y, t)).length() - MOUTH[2] - grow
static func hull_x(p: Vector3) -> float:
	var d: float = upright(p, BODY[0], BODY[1]); d = Net.smin(d, upright(p, SPIKE[0], SPIKE[1]), 0.09)
	return d
static func _pod_xeno(b) -> void:
	var shell := func(p: Vector3) -> float:
		var d := hull_x(p); if p.z > 0.0 and p.y < 1.25: var m := mouth(p); d -= 0.017 * exp(-pow((m - 0.018) / 0.034, 2.0)) * smoothstep(0.0, 0.10, p.z) * smoothstep(1.25, 1.16, p.y); d = Net.smax(d, -maxf(m, 0.060 - p.z), 0.026) # it swells a little round the split, then the split
		return d
	var tone := func(p: Vector3) -> float: return lerpf(0.62, 1.0, smoothstep(-0.10, 0.75, p.y)) * lerpf(1.0, 0.86, smoothstep(1.5, 2.2, p.y))
	Me.flesh(b, shell, v(-0.62, -0.30, -0.56), v(0.64, 1.70, 0.60), 0.0172, A, tone); Me.flesh(b, func(p: Vector3) -> float: return hull_x(p), v(-0.30, 1.700, -0.28), v(0.42, 2.42, 0.24), 0.0120, A, tone)
	# flesh behind the split, with a shelf of beads
	var gut := func(p: Vector3) -> float: return Net.smin(maxf(maxf(mouth(p, 0.035), absf(p.z - 0.055) - 0.045), hull_x(p) + 0.03), maxf(maxf(mouth(p, 0.02), Vector2((p.y - 0.640) * 1.0, p.z - 0.180).length() - 0.042), hull_x(p) + 0.02), 0.05) + 0.004 * sin(p.x * 31.0 + 2.0 * sin(p.y * 17.0)) * sin(p.y * 23.0)
	Me.flesh(b, gut, v(-0.48, -0.06, -0.02), v(0.22, 1.14, 0.40), 0.0190, XG.B)
	var way := []; for i in 25: var a := (i / 24.0 - 0.5) * PI; way.append(MOUTH[1] + v(sin(a), cos(a), 0) * (MOUTH[2] - 0.002)) # a dark cord round the split
	for i in range(1, 9): way.append((MOUTH[1] as Vector3).lerp(MOUTH[0], i / 9.0) + v(MOUTH[2] - 0.002, 0, 0))
	for i in 25: var a := (i / 24.0 + 0.5) * PI; way.append(MOUTH[0] + v(sin(a), cos(a), 0) * (MOUTH[2] - 0.002))
	for i in range(1, 10): way.append((MOUTH[0] as Vector3).lerp(MOUTH[1], i / 9.0) - v(MOUTH[2] - 0.002, 0, 0))
	var rim := way.map(func(q: Vector3) -> Vector3:
		var z := 0.62; for _j in 60: z -= clampf(hull_x(v(q.x, q.y, z)), 0.0, 0.05) * 0.8
		return v(q.x, q.y, z + 0.006))
	b.sweep(rim, 0.0140, RIM[0], RIM[1], I, 10, 1)
	for i in 9: # cups the cells sit in
		var x := -0.360 + i * 0.0560; b.ball_(v(x, 0.690, 0.225), 0.0255, Me.D2 if false else XG.TUBE, 0.8, 12, 6); b.hoop(v(x, 0.712, 0.222), Y, 0.0245, 0.007, 0.018, RIM, 14, 0.002); b.hoop(v(x, 0.912 + 0.018 * sin(i * 1.9), 0.222), Y, 0.0225, 0.006, 0.016, RIM, 14, 0.002)
	for x: float in [-0.338, -0.192]: for y: float in [0.480, 0.315]: b.hoop(v(x, y, 0.170), Z, 0.0690, 0.016, 0.050, RIM, 24, 0.006)
static func _pod_xeno_cells_soft(b) -> void: for i in 9: var x := -0.360 + i * 0.0560; var h := 0.185 + 0.018 * sin(i * 1.9); b.turn([[0.0, 0.0], [0.004, 0.0165], [0.03, 0.0190], [h - 0.02, 0.0180], [h, 0.0120], [h + 0.004, 0.0]], G, Transform3D(Basis(), v(x, 0.722, 0.222)), 16, 0.002)
