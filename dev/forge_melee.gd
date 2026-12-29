extends RefCounted
## Dev only: two-handed swords and hammers after the user's sketch of 2026-12-28. Drafts: nothing in the game knows them yet.
## Held like the mallet: shaft along z, tip toward -z, the wide side along y (a sword's edges, a hammer's faces). Metres.
## make(id) gives the solid part; HOT[id] says which lit parts belong to it, each with a material of its own (see dev/drafts.gd).
const Smith := preload("res://dev/smith.gd")
const XG := preload("res://dev/forge_xguns.gd")
const Net := preload("res://dev/hide.gd")
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const LIST := ["brand", "shear", "maul", "talon"]
const HOT := {"brand": ["brand_rods", "brand_fill", "brand_edge"], "shear": ["shear_edge", "shear_fill", "shear_air_soft"], "maul": [], "talon": []}
static var A: Array = Smith.A; static var A2: Array = Smith.A2; static var B: Array = XG.B; static var G: Array = Smith.G; static var D: Array = Smith.D; static var D2: Array = Smith.D2; static var K: Array = Smith.K; static var S: Array = Smith.S; static var RIM: Array = XG.RIM
static var BLACK: Array = Smith.mt("1b1c1e", 0.62, 0.40)
static var RED: Array = Smith.mt("b3211c", 0.0, 0.42)
static var YEL: Array = Smith.mt("e0a91a", 0.0, 0.50)
static var INK: Array = Smith.mt("121212", 0.0, 0.62)
static var GUN: Array = Smith.mt("585b5e", 0.62, 0.46)
static var GUN2: Array = Smith.mt("2d2f32", 0.56, 0.48)
static var GUNL: Array = Smith.mt("7b7f82", 0.84, 0.36)
static var BRZ: Array = Smith.mt("7b5733", 0.80, 0.42)
static var GOLD: Array = Smith.mt("a8822f", 0.88, 0.36)
static var TINE: Array = Smith.mt("3b3539", 0.50, 0.46)
static var RUB: Array = Smith.mt("1f2022", 0.0, 0.56)
static var OX: Array = Smith.mt("6b2e26", 0.10, 0.50)
static var CER: Array = Smith.mt("b9b2a4", 0.0, 0.55)
static var CORD: Array = Smith.mt("5f4377", 0.0, 0.60)
static var DEEP: Array = Smith.mt("33204a", 0.0, 0.40)
static var VIO: Array = Smith.mt("36366f", 0.0, 0.70)
static var VIO2: Array = Smith.mt("6c66b4", 0.0, 0.62)
static var MAUVE: Array = Smith.mt("5a4160", 0.0, 0.52)
static var WELL: Array = Smith.mt("6f8cf0", 0.0, 0.10, 15) # deep and blue, whatever the finish
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
## What the game gets of it: the model's name, the builder, about how many triangles to keep, and whether it has to be turned round.
const BAKE := [["Sword", "brand", 13000, false], ["Sword_rods", "brand_rods", 900, false], ["Sword_fill", "brand_fill", 900, false], ["Sword_edge", "brand_edge", 1400, false], ["Sword_air", "brand_air_soft", 900, false], ["Hammer", "maul", 13000, false],
	["Xeno_Sword", "shear", 16000, true], ["Xeno_Sword_fill", "shear_fill", 4000, true], ["Xeno_Sword_edge", "shear_edge", 3500, true], ["Xeno_Sword_air", "shear_air_soft", 900, true], ["Xeno_Hammer", "talon", 20000, true], ["Xeno_Hammer_cloth", "talon_free", 1600, true]]
static func make(id: String) -> RefCounted: var b = Smith.new(); Callable(load("res://dev/forge_melee.gd"), "_" + id).call(b); return b

# ---------------------------------------------------------------- helpers
## Slanted stripes round a cylinder from a to c, n of each colour.
static func stripes(b, a: Vector3, c: Vector3, r: float, n: int, twist: float, m1: Array, m2: Array) -> void:
	var f: Transform3D = b.along(a, c); var l := a.distance_to(c); var per := 6; var up := 8; var C := n * 2 * per
	for i in C:
		for j in up:
			var P := []; var N := []
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: var t: float = q[0] * TAU / C + twist * q[1] / up; P.append(v(cos(t) * r, l * q[1] / up, sin(t) * r)); N.append(v(cos(t), 0, sin(t)))
			b.emit(P, N, N[0] + N[2], m1 if i / per % 2 else m2, f)
## Grown: the skin of a distance field.
static func flesh(b, f: Callable, lo: Vector3, hi: Vector3, c: float, m: Array, shade := Callable()) -> void:
	var s: Array = Net.net(f, lo, hi, c, 0.8); var P: PackedVector3Array = s[0]; var N: PackedVector3Array = s[2]
	for t in range(0, s[1].size(), 3):
		var q := [s[1][t], s[1][t + 1], s[1][t + 2]]; var n0: int = b.v.size(); b.emit(q.map(func(i: int) -> Vector3: return P[i]), q.map(func(i: int) -> Vector3: return N[i]), N[q[0]] + N[q[1]] + N[q[2]], m, I)
		if shade.is_valid(): for j in range(n0, b.v.size()): var k: float = shade.call(b.v[j]); b.c[j] = Color(b.c[j].r * k, b.c[j].g * k, b.c[j].b * k, b.c[j].a)
static var _bent := {}
## A horn along P, as thick as R says, pressed flat by sq.
static func limb(p: Vector3, P: Array, R: Array, sq := Vector3.ONE, fine := 5) -> float:
	var key := hash([P, R, fine]); if not _bent.has(key): _bent[key] = XG.bent(P, R, fine)
	var d := 9.0; for e: Array in _bent[key]: var t := clampf((p - e[0]).dot(e[1]) / e[4], 0.0, 1.0); d = minf(d, ((p - e[0] - e[1] * t) * sq).length() - lerpf(e[2], e[3], t))
	return d
## Point on the smooth line through P, t from 0 to 1.
static func on(P: Array, t: float) -> Vector3:
	var q := clampf(t, 0.0, 1.0) * (P.size() - 1); var i := mini(int(q), P.size() - 2); return (P[i] as Vector3).cubic_interpolate(P[i + 1], P[maxi(i - 1, 0)], P[mini(i + 2, P.size() - 1)], q - i)

## A drawn outline (points y, z; a third number of 1 for a corner), with holes, as distances on a grid: [how deep inside a hole, how far outside the outline, columns, rows, corner, cell]
static func curve(L: Array, fine := 7) -> PackedVector2Array:
	var out := PackedVector2Array(); var n := L.size()
	for i in n:
		var a: Vector3 = L[i]; var c: Vector3 = L[(i + 1) % n]; var o: Vector3 = a if a.z > 0.5 else L[(i + n - 1) % n]; var e: Vector3 = c if c.z > 0.5 else L[(i + 2) % n]
		for q in fine: out.append(u(a.x, a.y).cubic_interpolate(u(c.x, c.y), u(o.x, o.y), u(e.x, e.y), q / float(fine)))
	return out
static func off(p: Vector2, L: PackedVector2Array) -> float: # how far outside it
	var d := 9.0; var inside := false; var a := L[L.size() - 1]
	for c in L:
		var e := c - a; var w := p - a; var g := w - e * clampf(w.dot(e) / maxf(e.length_squared(), 1e-12), 0.0, 1.0); d = minf(d, g.length_squared())
		if (a.y > p.y) != (c.y > p.y) and p.x < e.x * w.y / e.y + a.x: inside = not inside
		a = c
	return -sqrt(d) if inside else sqrt(d)
static func flat(line: Array, holes: Array, lo: Vector2, hi: Vector2, c: float, soft := 2) -> Array:
	var W := int((hi.x - lo.x) / c) + 3; var H := int((hi.y - lo.y) / c) + 3; var S := PackedFloat32Array(); var T := PackedFloat32Array(); var P := curve(line); var Q := holes.map(func(h: Array) -> PackedVector2Array: return curve(h, 5))
	for j in H: for i in W: var p := lo + u(i, j) * c; T.append(off(p, P))
	T = calm(T, W, H, soft)
	for j in H: for i in W:
		var p := lo + u(i, j) * c; var d := -0.05; if T[i + W * j] < 0.02: for h: PackedVector2Array in Q: if absf(h[0].x - p.x) + absf(h[0].y - p.y) < 0.20: d = maxf(d, -off(p, h))
		S.append(d)
	return [S, T, W, H, lo, c]
static func calm(S: PackedFloat32Array, W: int, H: int, n: int) -> PackedFloat32Array: # evens out the ridge down the middle, leaves the outline alone
	var E := S.duplicate()
	for k in n:
		var O := E.duplicate(); for j in range(1, H - 1): for i in range(1, W - 1): var q := i + W * j; O[q] = E[q] * 0.25 + (E[q - 1] + E[q + 1] + E[q - W] + E[q + W]) * 0.125 + (E[q - W - 1] + E[q - W + 1] + E[q + W - 1] + E[q + W + 1]) * 0.0625
		E = O
	for q in S.size(): E[q] = lerpf(S[q], E[q], smoothstep(0.001, 0.006, -S[q]))
	return E
static func seen(f: Array, k: int, p: Vector3) -> float: # smooth between the cells
	var S: PackedFloat32Array = f[k]; var W: int = f[2]; var c: float = f[5]; var x := clampf((p.y - f[4].x) / c, 1.0, W - 2.51); var y := clampf((p.z - f[4].y) / c, 1.0, f[3] - 2.51); var i := int(x + 0.5); var j := int(y + 0.5); var a := x - i; var d := y - j; var a0 := 0.5 * (0.5 - a) * (0.5 - a); var a2 := 0.5 * (0.5 + a) * (0.5 + a); var a1 := 1.0 - a0 - a2; var o := i + W * j
	return 0.5 * (0.5 - d) * (0.5 - d) * (S[o - W - 1] * a0 + S[o - W] * a1 + S[o - W + 1] * a2) + (0.75 - d * d) * (S[o - 1] * a0 + S[o] * a1 + S[o + 1] * a2) + 0.5 * (0.5 + d) * (0.5 + d) * (S[o + W - 1] * a0 + S[o + W] * a1 + S[o + W + 1] * a2)
static func bow(L: Array) -> PackedVector2Array:
	var W := L.map(func(q: Vector3) -> Vector3: return v(q.x, q.y, 0)); return PackedVector2Array(range(13).map(func(i: int) -> Vector2: var p := on(W, i / 12.0); return u(p.x, p.y)))
static func carved(p: Vector3, L: Array, deep: float, w: float) -> float: # shallow furrows drawn on the flank, running out at both ends
	var c := 0.0; var q := u(p.y, p.z)
	for P: PackedVector2Array in L:
		if (P[6] - q).length_squared() > 0.02: continue
		for i in P.size() - 1: var g := Geometry2D.get_closest_point_to_segment(q, P[i], P[i + 1]).distance_squared_to(q); c = maxf(c, deep * exp(-g / (w * w)) * sin((i + 0.8) / 12.6 * PI))
	return c
## An outline given a body: round over the last r of it, thick to either side.
static func puff(d: float, x: float, r: float, thick: float) -> float: return (u(maxf(0.0, r + d) / r, x / thick).length() - 1.0) * minf(r, thick)
static func shell(f: Array, p: Vector3, r: float, thick: float, lip: float) -> float: return Net.smax(puff(seen(f, 1, p), p.x, r, thick), seen(f, 0, p), lip) # the same with its holes, their lips rounded

# ---------------------------------------------------------------- the human sword: three lines of light in a steel fork
const ROD := [0.0490, 0.0150, -0.325, -1.352] # how far out, how thick, from, to
static func ax(x: float, y: float) -> Vector2: return u(-0.229 + (y - 690.0) * 0.000375, (x - 290.0) * 0.000375) # the reference, set upright: z and y for side()
static func _brand(b) -> void:
	b.side([u(-0.360, -0.0125), u(-0.360, 0.0125), u(-1.372, 0.0115), u(-1.372, -0.0115)], 0.0080, BLACK, 0.0020) # the channel the middle light runs in
	b.side([u(-1.330, -0.0300), u(-1.330, 0.0300), u(-1.362, 0.0340), u(-1.392, 0.0200), u(-1.400, 0.0), u(-1.392, -0.0200), u(-1.362, -0.0340)], 0.0150, GUN2, 0.0040) # and what holds the ends together
	for g: float in GG:
		b.hoop(v(0, g * ROD[0], -1.338), Z, ROD[1] + 0.0060, 0.0062, 0.0200, GUN2, 20, 0.0016); b.cap(v(g * 0.0150, 0, -1.364), X * g, 0.0080, S)
		# the fork: two round-headed prongs, a cheek of steel and bronze outside each
		b.side([ax(290 + g * 33, 700), ax(290 + g * 33, 66), ax(290 + g * 40, 42), ax(290 + g * 54, 29), ax(290 + g * 70, 29), ax(290 + g * 86, 42), ax(290 + g * 93, 66), ax(290 + g * 96, 220), ax(290 + g * 97, 700)], 0.0185, TINE, 0.0036)
		for h: float in GG: b.side([ax(290 + g * 50, 640), ax(290 + g * 50, 80), ax(290 + g * 66, 80), ax(290 + g * 68, 640)], 0.0010, GUN2, 0.0008, h * 0.0186); b.caps([v(h * 0.0185, g * 0.0222, -0.262)], X * h, 0.0046, S)
		b.side([ax(290 + g * 70, 700), ax(290 + g * 70, 446), ax(290 + g * 176, 432), ax(290 + g * 180, 620), ax(290 + g * 118, 700)], 0.0165, GUN, 0.0034)
		b.side([ax(290 + g * 70, 440), ax(290 + g * 70, 250), ax(290 + g * 84, 262), ax(290 + g * 112, 325), ax(290 + g * 172, 364), ax(290 + g * 176, 426)], 0.0172, BRZ, 0.0030)
		for h: float in GG:
			b.cap(v(h * 0.0165, g * 0.0560, -0.300), X * h, 0.0048, S); b.cap(v(h * 0.0165, g * 0.0530, -0.257), X * h, 0.0048, S); b.side([ax(290 + g * 104, 560), ax(290 + g * 104, 480), ax(290 + g * 128, 478), ax(290 + g * 128, 560)], 0.0014, GUN2, 0.0008, h * 0.0165)
			for i in 3: b.side([ax(290 + g * 108, 402 - i * 17), ax(290 + g * 108, 396 - i * 17), ax(290 + g * (162 - i * 8), 396 - i * 13), ax(290 + g * (162 - i * 8), 402 - i * 13)], 0.0008, INK, 0.0, h * 0.0171)
		# a hook to either side, bent upward: somebody else's blade stops there
		b.side([ax(290 + g * 120, 742), ax(290 + g * 230, 726), ax(290 + g * 284, 760), ax(290 + g * 284, 802), ax(290 + g * 266, 822), ax(290 + g * 120, 846)], 0.0125, GUN, 0.0040); b.side([ax(290 + g * 224, 790), ax(290 + g * 226, 632), ax(290 + g * 236, 610), ax(290 + g * 256, 602), ax(290 + g * 276, 614), ax(290 + g * 284, 640), ax(290 + g * 285, 800)], 0.0110, GUN, 0.0046)
	# the feed between the prongs
	for q: Array in [[286, 470, 0.0118, BRZ], [470, 572, 0.0132, GOLD], [576, 612, 0.0150, GUN2], [612, 672, 0.0128, BRZ], [672, 700, 0.0150, GUN2]]: b.cyl(v(0, 0, ax(0, q[0]).x), v(0, 0, ax(0, q[1]).x), q[2], q[3], 22, 0.0016)
	for i in 4: b.hoop(v(0, 0, ax(0, 318 + i * 38).x), Z, 0.0132, 0.0030, 0.0040, GOLD, 22, 0.0010)
	# the hub with its plate
	b.ext([u(-0.0240, -0.0420), u(-0.0240, 0.0420), u(-0.0160, 0.0525), u(0.0160, 0.0525), u(0.0240, 0.0420), u(0.0240, -0.0420), u(0.0160, -0.0525), u(-0.0160, -0.0525)], -0.229, -0.158, GUN, 0.0050); b.ext([u(-0.0215, -0.0360), u(-0.0215, 0.0360), u(-0.0140, 0.0450), u(0.0140, 0.0450), u(0.0215, 0.0360), u(0.0215, -0.0360), u(0.0140, -0.0450), u(-0.0140, -0.0450)], -0.160, -0.147, GUN2, 0.0030)
	for g: float in GG:
		b.blk(v(g * 0.0245, 0.0, -0.1915), v(0.0050, 0.0660, 0.0530), GUN2, 0.0022); b.blk(v(g * 0.0268, 0.0, -0.1915), v(0.0046, 0.0530, 0.0380), GOLD, 0.0018); b.sten(24, v(g * 0.0293, 0, -0.1985), X * g, 0.0460, F, B); b.sten(15, v(g * 0.0293, 0, -0.1865), X * g, 0.0460, F, B); b.caps([v(g * 0.0290, 0.0215, -0.1780), v(g * 0.0290, -0.0215, -0.1780)], X * g, 0.0024, GUN2); b.caps([v(g * 0.0240, 0.0390, -0.2130), v(g * 0.0240, -0.0390, -0.2130), v(g * 0.0240, 0.0390, -0.1700), v(g * 0.0240, -0.0390, -0.1700)], X * g, 0.0044, S)
	b.cyl(v(0, 0, -0.1490), v(0, 0, -0.1180), 0.0315, BRZ, 30, 0.0030); b.hoop(v(0, 0, -0.1335), Z, 0.0335, 0.0050, 0.0130, GOLD, 30, 0.0020)
	# two hands' worth of ribbed rubber
	b.cyl(v(0, 0, -0.1200), v(0, 0, 0.2080), 0.0205, K, 20, 0.0)
	for i in 14: b.turn([[0.0, 0.0205], [0.0016, 0.0252], [0.0060, 0.0268], [0.0165, 0.0268], [0.0210, 0.0252], [0.0226, 0.0205]], RUB, Transform3D(b.along(Vector3.ZERO, Z).basis, v(0, 0, -0.1175 + i * 0.0232)), 28, 0.0012)
	# the catch at the side: thumb it and the light goes out
	b.blk(v(0, -0.0345, -0.0920), v(0.0230, 0.0190, 0.0760), GUN2, 0.0040); b.blk(v(0, -0.0430, -0.0920), v(0.0170, 0.0130, 0.0620), OX, 0.0040); for i in 5: b.blk(v(0, -0.0494, -0.1120 + i * 0.0100), v(0.0130, 0.0024, 0.0036), GUN2, 0.0008)
	# ring, fluted pommel, cap
	b.cyl(v(0, 0, 0.2040), v(0, 0, 0.2230), 0.0305, BRZ, 30, 0.0034); var rows := []
	for q: Array in [[0.2210, 0.0300], [0.2225, 0.0350], [0.2270, 0.0395], [0.2320, 0.0402], [0.2385, 0.0402], [0.2480, 0.0405], [0.2660, 0.0405], [0.2755, 0.0402], [0.2800, 0.0402], [0.2845, 0.0390], [0.2885, 0.0340], [0.2890, 0.0280]]:
		var fl := smoothstep(0.2330, 0.2440, q[0]) * smoothstep(0.2790, 0.2690, q[0]); var line := PackedVector3Array(); for i in 96: var a := i * TAU / 96; line.append(v(sin(a), cos(a), 0) * (float(q[1]) - 0.0062 * fl * smoothstep(0.10, 0.55, -cos(a * 12.0))) + Z * float(q[0])); if i == 95: rows.append(line)
	b.skin(rows, GOLD[0], GOLD[1]); b.turn([[0.0, 0.0], [0.0, 0.0290], [0.0120, 0.0285], [0.0185, 0.0235], [0.0215, 0.0150], [0.0220, 0.0]], GUN2, b.along(v(0, 0, 0.2870), v(0, 0, 9)), 28, 0.0012)
static func _brand_rods(b) -> void:
	var r: float = ROD[1]; var l: float = ROD[2] - ROD[3]
	for g: float in GG:
		var pr := [[0.0, 0.0], [0.0, r]]; for i in 7: var a := i / 6.0 * PI * 0.5; pr.append([l - r + sin(a) * r, maxf(cos(a) * r, 0.0)])
		b.turn(pr, G, b.along(v(0, g * ROD[0], ROD[2]), v(0, g * ROD[0], -9)), 20, 0.0)
		b.sweep([v(g * 0.0066, 0, -0.372), v(g * 0.0066, 0, -0.80), v(g * 0.0066, 0, -1.334)], 0.0078, G[0], G[1], I, 16, 2, 1.0)
static func _brand_fill(b) -> void: # what jumps across from one to the other
	for g: float in GG:
		var rows := []; for i in 41: var z := lerpf(-0.340, -1.336, i / 40.0); var row := PackedVector3Array(); for q in 16: var a := q * TAU / 16; row.append(v(sin(a) * 0.0050, g * 0.0225 + cos(a) * 0.0150, z)); if q == 15: rows.append(row)
		b.skin(rows, G[0], G[1])
static func _brand_edge(b) -> void: # a few sparks leave it
	var r := RandomNumberGenerator.new(); r.seed = 21
	for k: Array in [[-0.44, -0.62, 1.0, 0.030], [-0.70, -0.86, -1.0, 0.026], [-0.96, -1.18, 1.0, 0.034], [-1.10, -1.26, -1.0, 0.022]]:
		var n := 15; var j := 0.0; var P := range(n + 1).map(func(i: int) -> Vector3: var t := i / float(n); return v(0.012 * cos(t * 7.0), float(k[2]) * (float(ROD[0]) + sin(t * PI) * float(k[3]) * (0.8 + 0.4 * r.randf())), lerpf(k[0], k[1], t) + r.randfn() * 0.003)); j = 0.0
		b.sweep(P, range(n + 1).map(func(i: int) -> float: return 0.0017 * r.randf_range(0.7, 1.15) + j), G[0], G[1], I, 6, 2)

# ---------------------------------------------------------------- the Xeno sword: one bright edge, thorns at its root, a knife's handle of bone and cord
const BLADE := [-0.148, -1.441] # where it leaves the handle, and the tip
const CUT := [[2036, 156], [1975, 155], [1910, 140], [1885, 112, 1], [1835, 134], [1770, 149], [1735, 140], [1700, 118, 1], [1650, 145], [1590, 156], [1545, 141, 1], [1480, 158], [1350, 158], [1200, 157], [1050, 156], [900, 155], [750, 152], [600, 149], [450, 147], [300, 148], [220, 155], [150, 172], [70, 200], [18, 224]] # the reference of 2026-12-28, set upright: how far along, how far across, 1 where it comes to a point
const SPINE := [[2036, 292], [1885, 300], [1850, 291], [1790, 305], [1748, 322, 1], [1700, 300], [1650, 283], [1560, 278], [1430, 272], [1330, 266], [1200, 262], [1050, 257], [900, 252], [750, 248], [600, 246], [450, 241], [300, 236], [200, 232], [100, 228], [18, 224]]
static func track(T: Array, q: float) -> float: # along the line, smooth, but sharp where it is meant to be
	if q >= T[0][0]: return T[0][1]
	for i in T.size() - 1:
		var a: Array = T[i]; var c: Array = T[i + 1]; if q < c[0]: continue
		var h: float = c[0] - a[0]; var k: float = (c[1] - a[1]) / h; var ka := k; var kc := k
		if a.size() > 2: ka = k * 1.7
		elif i > 0: var o: Array = T[i - 1]; var l: float = (a[1] - o[1]) / float(a[0] - o[0]); ka = 2.0 * k * l / (k + l) if k * l > 0.0 else 0.0
		if c.size() > 2: kc = k * 1.7
		elif i < T.size() - 2: var o: Array = T[i + 2]; var l: float = (o[1] - c[1]) / float(o[0] - c[0]); kc = 2.0 * k * l / (k + l) if k * l > 0.0 else 0.0
		return hermite(a[1], c[1], ka * h, kc * h, (q - a[0]) / h)
	return T[-1][1]
static func hermite(a: float, c: float, ka: float, kc: float, t: float) -> float: var e := t * t; var f := e * t; return a * (2.0 * f - 3.0 * e + 1.0) + ka * (f - 2.0 * e + t) + c * (3.0 * e - 2.0 * f) + kc * (f - e)
static func rim(T: Array, s: float) -> float: # broader than drawn from a hand's breadth above the guard on: it was asked to be
	var q := lerpf(2036.0, 18.0, s); return -0.0100 + (track(T, q) / 1480.0 - 0.1400) * lerpf(1.0, 1.36, smoothstep(0.02, 0.20, s))
static func at(s: float, across: float, x := 0.0) -> Vector3: return v(x, lerpf(rim(CUT, s), rim(SPINE, s), across * 0.5 + 0.5), lerpf(BLADE[0], BLADE[1], s))
static func wide(s: float) -> float: return lerpf(0.066, 0.036, s) * sqrt(minf(1.0, (1.0 - s) * 7.0 + 0.02))
static func lean(s: float) -> float: return lerpf(-0.004, -0.016, smoothstep(0.0, 0.7, s)) + 0.016 * smoothstep(0.7, 1.0, s)
static func _shear_fill(b) -> void: # ground to an edge on one side
	var rows := []; var n := 300
	for i in n + 1: var s := minf(i / float(n), 0.9995); var row := PackedVector3Array(); for q in 32: var a := q * TAU / 32; row.append(at(s, cos(a), sin(a) * lerpf(0.0085, 0.0030, s) * (0.62 + 0.38 * cos(a)) * minf(1.0, (1.0 - s) * 12.0))); if q == 31: rows.append(row)
	b.skin(rows, G[0], G[1]); for i in b.v.size(): var p: Vector3 = b.v[i]; var s := inverse_lerp(BLADE[0], BLADE[1], p.z); var l := rim(CUT, s); var r := rim(SPINE, s); b.uv2[i] = u(clampf((p.y - l) / maxf(r - l, 1e-5), 0.0, 1.0), s)
static func _shear_edge(b) -> void: # sparks that wind round it and stray outside
	var r := RandomNumberGenerator.new(); r.seed = 11
	for k: Array in [[0.02, 0.50, 1.15, 0.10, 1.34], [0.06, 0.66, 1.45, 0.62, 1.22], [0.10, 0.40, 0.95, 0.86, 1.50], [0.42, 0.80, 0.95, 0.30, 1.46], [0.00, 0.30, 0.90, 0.40, 1.05], [0.60, 0.92, 0.70, 0.05, 1.30]]:
		var P := []; var R := []; var n := int((k[1] - k[0]) * 90.0); var jy := 0.0; var jx := 0.0
		for i in n + 1:
			var t := i / float(n); var s: float = lerpf(k[0], k[1], t); var ph: float = (k[2] * t + k[3]) * TAU; jy = jy * 0.55 + r.randfn() * 0.0024; jx = jx * 0.55 + r.randfn() * 0.0024; var c := at(s, sin(ph) * float(k[4]) * minf(1.0, 0.78 + s * 2.0)); P.append(v(cos(ph) * 0.026 + jx, c.y + jy, c.z + r.randfn() * 0.0022)); R.append(0.0016 * pow(sin(clampf(t, 0.02, 0.98) * PI), 0.45) * r.randf_range(0.72, 1.15))
		b.sweep(P, R, G[0], G[1], I, 6, 2)
		for q in 2: # a branch that comes to nothing
			var i := r.randi_range(4, n - 4); var from: Vector3 = P[i]; var d := v(from.x * 0.6, signf(from.y + 0.01) * 0.016, -0.026); b.sweep(range(6).map(func(e: int) -> Vector3: return from + d * (e * r.randf_range(0.22, 0.34)) + v(0, r.randfn() * 0.0022, 0)), range(6).map(func(e: int) -> float: return 0.0012 * (1.0 - e / 5.2)), G[0], G[1], I, 5, 2)
static func _shear_air_soft(b) -> void: air(b, func(s: float) -> float: return wide(clampf(s, 0, 0.93)) + 0.052, func(s: float) -> float: return lean(clampf(s, 0, 0.93)), BLADE[0], BLADE[1], 0.055)
static func _brand_air_soft(b) -> void: air(b, func(_s: float) -> float: return 0.120, func(_s: float) -> float: return 0.0, ROD[2] + 0.02, ROD[3] - 0.02, 0.10)
## The glowing air: round at both ends.
static func air(b, w: Callable, mid: Callable, z0: float, z1: float, out: float) -> void:
	var rows := []; var n := 56
	for i in n + 1:
		var t := 0.5 - 0.5 * cos(i / float(n) * PI); t = 0.5 - 0.5 * cos(t * PI); var z := lerpf(z0 + out, z1 - out, t); var s := (z - z0) / (z1 - z0); var e := minf(absf(z - z0 - out), absf(z - z1 + out)) / (out * 2.0); var k := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(e, 1.0), 2.0))); var row := PackedVector3Array(); for q in 36: var a := q * TAU / 36; row.append(v(sin(a) * 0.050 * maxf(k, 0.01), float(mid.call(s)) + cos(a) * float(w.call(s)) * maxf(k, 0.01), z)); if q == 35: rows.append(row)
	b.skin(rows, G[0], G[1], I, false)
# the handle, read off the same picture: half a millimetre to a pixel, the axis at 400, the lower hand's place at 840
static func hx(x: float, y: float, sharp := 0.0) -> Vector3: var z := (y - 840.0) * 0.0005; return v((x - 400.0) * 0.0005, lerpf(z - 0.050, z + 0.030, clampf(inverse_lerp(-0.060, 0.170, z), 0.0, 1.0)), sharp) # drawn out in the middle: two hands go there
static func pix(f: Callable, L: Array) -> Array: return L.map(func(q: Array) -> Vector3: return f.call(q[0], q[1], 1.0 if q.size() > 2 else 0.0))
static func _shear(b) -> void:
	var line := pix(hx, [[295, 603, 1], [325, 621], [370, 607], [420, 572], [480, 525], [518, 474], [554, 408, 1], [571, 440], [560, 500], [531, 570], [505, 620], [492, 660], [497, 705], [521, 746, 1], [505, 772], [497, 840], [491, 960], [484, 1040], [466, 1160], [461, 1220], [481, 1271, 1], [463, 1310], [434, 1375], [406, 1397, 1], [385, 1370], [366, 1340], [312, 1306], [277, 1255], [259, 1200, 1], [300, 1216], [350, 1214], [384, 1184], [402, 1140], [418, 1080], [433, 1000], [435, 930], [421, 870], [394, 836, 1], [408, 800], [428, 752], [435, 712], [402, 682], [350, 684], [310, 704], [283, 742], [262, 772, 1], [246, 725], [262, 670]])
	var holes := [[[472, 570], [486, 586], [477, 628], [460, 654], [450, 640], [452, 606]], [[456, 774], [470, 764], [475, 772], [462, 788]], [[448, 822], [464, 815], [467, 832], [453, 846]], [[406, 1190], [421, 1196], [425, 1230], [444, 1254], [437, 1275], [415, 1280], [400, 1258], [393, 1222]]].map(func(h: Array) -> Array: return pix(hx, h))
	var f := flat(line, holes, u(-0.100, -0.300), u(0.110, 0.330), 0.0018, 2); var thick := func(p: Vector3) -> float: return lerpf(0.0165, 0.0100, smoothstep(-0.190, -0.265, p.z)) - 0.0025 * smoothstep(-0.10, 0.02, p.z) + 0.0045 * smoothstep(0.19, 0.25, p.z)
	var cuts := [[[312, 690], [338, 664], [372, 652], [405, 652]], [[486, 540], [512, 500], [536, 462]], [[468, 880], [466, 960], [459, 1060], [446, 1150]], [[286, 1226], [336, 1244], [378, 1276], [402, 1322]], [[300, 1262], [345, 1278], [374, 1308]]].map(func(h: Array) -> PackedVector2Array: return bow(pix(hx, h)))
	flesh(b, func(p: Vector3) -> float: return shell(f, p, 0.0170, thick.call(p), 0.0060) + carved(p, cuts, 0.0024, 0.0036), v(-0.024, -0.090, -0.280), v(0.024, 0.098, 0.322), 0.0025, A)
	flesh(b, func(p: Vector3) -> float: return puff(seen(f, 1, p) + 0.0050, p.x, 0.0140, float(thick.call(p)) * 0.50), v(-0.013, -0.080, -0.262), v(0.013, 0.092, 0.300), 0.0032, DEEP) # what is in the bone
	var way := [[668, 330, 462], [715, 338, 455], [760, 344, 442], [800, 339, 428], [840, 332, 418], [880, 341, 434], [930, 354, 450], [985, 358, 452], [1040, 354, 446], [1100, 340, 434], [1160, 320, 416], [1215, 300, 396]]
	wound(b, func(t: float) -> Vector3: var q := row(way, t); var c := hx((q.y + q.z) * 0.5, q.x); return v(0, c.x, c.y), func(t: float) -> Vector2: var q := row(way, t); return u((q.z - q.y) * 0.00025, 0.0168), 15.0, 0.125, 0.0, CORD, 260, 40, -3.0)
static func row(T: Array, t: float) -> Vector3:
	var q := clampf(t, 0.0, 1.0) * (T.size() - 1); var i := mini(int(q), T.size() - 2); var P := []; for k in 4: var e: Array = T[clampi(i + k - 1, 0, T.size() - 1)]; P.append(v(e[0], e[1], e[2]))
	return (P[1] as Vector3).cubic_interpolate(P[2], P[0], P[3], q - i)
## Something wound round a stem: cord (over = 0), or a strip whose turns lie over each other (over = 1). mid: its middle, half: half across y and x, t from 0 to 1.
static func wound(b, mid: Callable, half: Callable, turns: float, deep: float, over: float, m: Array, n := 160, segs := 28, starts := 1.0) -> void:
	var rows := []
	for i in n + 1:
		var t := i / float(n); var c: Vector3 = mid.call(t); var h: Vector2 = half.call(t); var line := PackedVector3Array()
		for q in segs: var a := q * TAU / segs; var ph := fposmod(turns * t - a / TAU * starts, 1.0); var k := lerpf(sqrt(sin(ph * PI)), minf(ph * 1.1, (1.0 - ph) * 12.0), over); line.append(c + v(sin(a) * h.y, cos(a) * h.x, 0) * (1.0 - deep * (1.0 - k)))
		rows.append(line)
	b.skin(rows, m[0], m[1])

# ---------------------------------------------------------------- the human hammer: gunmetal from end to end, a cone and a face on one block
const HEAD := -0.925
static func lathe(b, a: Vector3, to: Vector3, pr: Array, m: Array, segs := 36, bev := 0.0018) -> void: b.turn(pr, m, b.along(a, to), segs, bev)
static func _maul(b) -> void:
	b.cyl(v(0, 0, 0.2100), v(0, 0, -0.700), 0.0220, GUN2, 28, 0.0); b.cyl(v(0, 0, -0.4680), v(0, 0, -0.6600), 0.0235, GUNL, 30, 0.0016) # the shaft: bright above, blued below
	b.hoop(v(0, 0, -0.4650), Z, 0.0246, 0.0050, 0.0060, GUN, 30, 0.0014); for z: float in [-0.4540, -0.4490, 0.1120, 0.1070]: b.hoop(v(0, 0, z), Z, 0.0224, 0.0030, 0.0018, INK, 28, 0.0)
	lathe(b, v(0, 0, 0.1240), v(0, 0, 9), [[0.0, 0.0220], [0.0, 0.0270], [0.0030, 0.0290], [0.0560, 0.0290], [0.0590, 0.0270], [0.0590, 0.0240], [0.0650, 0.0240], [0.0650, 0.0270], [0.0790, 0.0270], [0.0790, 0.0]], GUNL)
	lathe(b, v(0, 0, 0.2010), v(0, 0, 9), [[0.0, 0.0], [0.0, 0.0330], [0.0050, 0.0400], [0.0150, 0.0425], [0.0530, 0.0425], [0.0630, 0.0400], [0.0690, 0.0320], [0.0690, 0.0280], [0.0800, 0.0270], [0.0900, 0.0215], [0.0940, 0.0120], [0.0945, 0.0]], GUN)
	for g: float in GG: b.blk(v(g * 0.0405, 0, 0.2350), v(0.0080, 0.0340, 0.0300), GUN2, 0.0020); b.blk(v(g * 0.0440, 0, 0.2350), v(0.0024, 0.0200, 0.0120), GUNL, 0.0008); b.caps([v(g * 0.0440, 0.0132, 0.2350), v(g * 0.0440, -0.0132, 0.2350)], X * g, 0.0022, S)
	# the neck, with its vents
	lathe(b, v(0, 0, -0.6520), v(0, 0, -9), [[0.0, 0.0220], [0.0, 0.0280], [0.0030, 0.0305], [0.0110, 0.0305], [0.0130, 0.0285], [0.0170, 0.0285], [0.0190, 0.0320], [0.0290, 0.0335], [0.0330, 0.0400], [0.0370, 0.0425], [0.1480, 0.0445], [0.1520, 0.0465], [0.1640, 0.0465], [0.1670, 0.0440], [0.1670, 0.0490], [0.2060, 0.0490], [0.2060, 0.0]], GUN)
	for g: float in GG:
		b.blk(v(g * 0.0415, -0.0170, -0.7420), v(0.0090, 0.0250, 0.0940), GUN2, 0.0026); for i in 3: b.blk(v(g * 0.0456, -0.0170, -0.7710 + i * 0.0290), v(0.0024, 0.0150, 0.0170), INK, 0.0010); b.blk(v(g * 0.0468, -0.0170, -0.7655 + i * 0.0290), v(0.0024, 0.0160, 0.0034), GUNL, 0.0008)
		b.blk(v(g * 0.0440, 0.0130, -0.7420), v(0.0050, 0.0090, 0.0980), GUNL, 0.0016); b.caps([v(g * 0.0420, 0.0290, -0.7750), v(g * 0.0410, 0.0290, -0.7080)], v(g * 0.80, 0.55, 0), 0.0044, S)
	b.blk(v(0, -0.0480, -0.8050), v(0.0260, 0.0120, 0.0200), GUN2, 0.0024); b.blk(v(0, 0.0470, -0.7350), v(0.0220, 0.0070, 0.0600), GUN2, 0.0020)
	# the block
	var o := v(0, 0, HEAD); b.blk(o, v(0.1160, 0.1190, 0.1330), GUN, 0.0080); b.blk(o + v(0, 0, 0.0700), v(0.1060, 0.1080, 0.0120), GUN2, 0.0030)
	b.blk(o + F * 0.0720, v(0.0820, 0.0860, 0.0160), GUN2, 0.0036); b.blk(o + F * 0.0860, v(0.0660, 0.0700, 0.0200), GUN, 0.0050); for g: float in GG: b.cap(o + F * 0.0960 + Y * g * 0.0230, F, 0.0060, S)
	for g: float in GG: # the round seal, a D in the middle of it
		var f: Transform3D = b.face(o + X * g * 0.0580, X * g, F); b.ext(b.rect(0, 0, 0.0980, 0.1120, 0.0100), 0.0, 0.0026, GUN, 0.0016, f)
		b.turn([[0.0, 0.0], [0.0, 0.0370], [0.0050, 0.0355], [0.0070, 0.0330], [0.0070, 0.0285], [0.0046, 0.0272], [0.0046, 0.0]], GUN2, Transform3D(f.basis * Basis(X, PI * 0.5), f * v(0, 0, 0.0020)), 44, 0.0010); b.turn([[0.0, 0.0262], [0.0030, 0.0256], [0.0046, 0.0220], [0.0050, 0.0]], GUNL, Transform3D(f.basis * Basis(X, PI * 0.5), f * v(0, 0, 0.0060)), 44, 0.0008)
		var P := []; for i in 13: var a := -PI * 0.5 + i * PI / 12.0; P.append(u(-0.0020 + cos(a) * 0.0130, sin(a) * 0.0130))
		P.append_array([u(-0.0080, 0.0130), u(-0.0080, -0.0130)]); b.ext(P, 0.0090, 0.0116, INK, 0.0, f); b.ext(P.map(func(q: Vector2) -> Vector2: return (q - u(0.0018, 0)) * 0.56 + u(0.0018, 0)), 0.0090, 0.0121, GUNL, 0.0, f)
		for c: Vector2 in [u(-0.0400, -0.0470), u(-0.0400, 0.0470), u(0.0400, 0.0470), u(0.0400, -0.0470)]: b.cap(f * v(c.x, c.y, 0.0024), X * g, 0.0056, S)
	for g: float in GG: # a ribbed neck to either side
		lathe(b, o + Y * g * 0.0560, o + Y * g * 9.0, [[0.0, 0.0], [0.0, 0.0560], [0.0070, 0.0560], [0.0080, 0.0470], [0.0130, 0.0470], [0.0140, 0.0525], [0.0200, 0.0525], [0.0210, 0.0470], [0.0260, 0.0470], [0.0270, 0.0540], [0.0370, 0.0540], [0.0370, 0.0]], GUN2)
	# the cone
	lathe(b, o - Y * 0.0920, o - Y * 9.0, [[0.0, 0.0], [0.0, 0.0740], [0.0040, 0.0800], [0.0170, 0.0810], [0.0215, 0.0780], [0.0230, 0.0745], [0.0230, 0.0]], GUN, 44); var cone := []; for i in 25: var t := i / 24.0; var y := -0.1150 - 0.1225 * t; var rad := maxf(0.0735 * pow(1.0 - t, 0.92), 0.0012); cone.append(PackedVector3Array(range(48).map(func(q: int) -> Vector3: var a := q * TAU / 48; return o + v(sin(a) * rad, y, cos(a) * rad))))
	b.skin(cone, GUN[0], GUN[1]); for i in 10: var a := (i + 0.5) * TAU / 10.0; b.cap(o + v(sin(a) * 0.0812, -0.1030, cos(a) * 0.0812), v(sin(a), 0, cos(a)), 0.0042, S)
	# the face
	lathe(b, o + Y * 0.0920, o + Y * 9.0, [[0.0, 0.0], [0.0, 0.0740], [0.0040, 0.0810], [0.0150, 0.0825], [0.0190, 0.0790], [0.0210, 0.0740], [0.0260, 0.0740], [0.0280, 0.0800], [0.0340, 0.0830], [0.0780, 0.0850], [0.0880, 0.0835], [0.0940, 0.0770], [0.0940, 0.0650], [0.0905, 0.0630], [0.0905, 0.0]], GUN, 44)
	for i in 3: b.hoop(o + Y * (0.1370 + i * 0.0125), Y, 0.0852, 0.0040, 0.0040, GUN2, 44, 0.0008)
	for i in range(-2, 3): for j in range(-2, 3): if absi(i) + absi(j) < 4: b.blk(o + v(i * 0.0215, 0.1845, j * 0.0215), v(0.0165, 0.0070, 0.0165), GUNL, 0.0030)

# ---------------------------------------------------------------- the Xeno hammer: a skull with claws on a bent stalk, and two ribbons
static func tx(x: float, y: float, sharp := 0.0) -> Vector3: return v((x - 799.0) * 0.0005, -0.545 + (y - 893.0) * 0.0005, sharp) # the reference, head: half a millimetre to a pixel
static func bx(x: float, y: float, sharp := 0.0) -> Vector3: return v((x - 255.0) * 0.0005, 0.145 + (y - 1180.0) * 0.0005, sharp) # and its butt
static func px(x: float, y: float) -> Vector3: var q := tx(x, y); return v(0, q.x, q.y)
static var STALK: Array = range(9).map(func(i: int) -> Vector3: return v(0, [-0.0170, -0.0320, -0.0405, -0.0440, -0.0415, -0.0325, -0.0150, 0.0050, 0.0265][i], lerpf(-0.545, 0.145, i / 8.0)))
const HEAD_X := -0.860
static func _talon(b) -> void:
	var line := pix(tx, [[90, 292, 1], [118, 228], [180, 170], [280, 120], [400, 90], [505, 78], [570, 60, 1], [650, 72], [705, 96], [765, 104], [835, 96], [922, 72, 1], [1010, 86], [1110, 102], [1190, 132], [1256, 178, 1], [1180, 181], [1095, 186], [1045, 214], [1020, 250], [1042, 280], [1100, 304], [1142, 338, 1], [1065, 348], [1002, 372], [962, 415], [940, 460], [946, 506], [984, 546, 1], [958, 580], [948, 625], [974, 674, 1], [925, 720], [888, 775], [854, 910], [686, 910], [692, 850], [714, 790], [732, 700], [744, 620], [735, 545], [714, 492], [672, 446], [628, 420], [585, 392], [548, 350], [516, 300], [490, 262], [455, 240], [400, 228], [330, 222], [250, 228], [170, 254]])
	var holes := [[[578, 250], [600, 218], [636, 206], [666, 226], [672, 250], [648, 272], [608, 276]], [[822, 240], [850, 207], [900, 184], [955, 180], [980, 198], [984, 234], [962, 258], [900, 265], [850, 260]], [[684, 341], [718, 320], [780, 313], [845, 320], [886, 346], [892, 386], [868, 440], [834, 520], [806, 586], [799, 556], [802, 500], [810, 440], [784, 418], [740, 390], [704, 368]], [[884, 592], [896, 602], [888, 640], [864, 678], [832, 692], [822, 682], [842, 640], [862, 606]], [[902, 730], [908, 740], [878, 770], [830, 800], [802, 822], [790, 816], [804, 790], [848, 752]]].map(func(h: Array) -> Array: return pix(tx, h))
	var f := flat(line, holes, u(-0.380, -0.985), u(0.255, -0.520), 0.0028, 3)
	var thick := func(p: Vector3) -> float: return lerpf(0.0500, 0.0370, smoothstep(-0.80, -0.68, p.z)) * lerpf(1.0, 0.24, smoothstep(-0.09, -0.345, p.y)) * lerpf(1.0, 0.24, smoothstep(0.07, 0.225, p.y))
	# two claws below the long one, spread: seen from the front the three points make a triangle
	var low := [[px(668, 378) - v(0.016, 0, 0), px(560, 420) - v(0.046, 0, 0), px(440, 452) - v(0.068, 0, 0), px(330, 444) - v(0.064, 0, 0), px(248, 398) - v(0.050, 0, 0)], [px(660, 330) + v(0.016, 0, 0), px(566, 350) + v(0.046, 0, 0), px(462, 356) + v(0.066, 0, 0), px(366, 342) + v(0.062, 0, 0), px(286, 306) + v(0.050, 0, 0)]]; var lr := [0.0330, 0.0300, 0.0225, 0.0130, 0.0008]
	var cuts := [[[330, 172], [430, 158], [520, 168], [600, 186]], [[1000, 130], [1080, 140], [1150, 152]], [[700, 170], [760, 190], [800, 176], [850, 160]], [[880, 440], [860, 520], [836, 590], [800, 660], [764, 740]], [[724, 830], [752, 770], [790, 720], [850, 700]]].map(func(h: Array) -> PackedVector2Array: return bow(pix(tx, h)))
	var bone := func(p: Vector3) -> float:
		var d := shell(f, p, 0.0330, thick.call(p), 0.0170) + carved(p, cuts, 0.0040, 0.0062); if p.y > -0.03 or p.z > -0.70: return d
		return Net.smin(d, minf(limb(p, low[0], lr, Vector3.ONE, 12), limb(p, low[1], lr, Vector3.ONE, 12)), 0.030)
	flesh(b, bone, v(-0.105, -0.362, -0.972), v(0.105, 0.236, -0.536), 0.0040, A, func(p: Vector3) -> float: return lerpf(1.0, 0.84, smoothstep(0.052, 0.012, absf(p.x)) * smoothstep(0.02, -0.05, p.y) * smoothstep(-0.80, -0.83, p.z) * smoothstep(-0.92, -0.88, p.z)))
	flesh(b, func(p: Vector3) -> float: return puff(seen(f, 1, p) + 0.0105, p.x, 0.0300, float(thick.call(p)) * 0.60) - 0.0030 * sin((p.y * 0.92 + p.z * 0.38) * 330.0 + 1.6 * sin(p.z * 38.0) + 0.8 * sin(p.z * 91.0 + p.y * 60.0)) * smoothstep(-0.80, -0.76, p.z), v(-0.040, -0.110, -0.955), v(0.040, 0.110, -0.550), 0.0036, MAUVE) # sinew
	for e: Array in [[624, 243, 0.030, 0.0230, 0.0265], [903, 224, 0.046, 0.0260, 0.0260], [752, 356, 0.040, 0.0270, 0.0265]]: for g: float in GG: # three wells of light
		var x: Transform3D = b.face(px(e[0], e[1]) + X * g * float(e[4]), X * g, F); var n0: int = b.v.size(); XG.ellipse(b, x, v(e[2], e[3], 0.0110), WELL, 26, 8); var inv := x.affine_inverse(); for i in range(n0, b.v.size()): var l: Vector3 = inv * b.v[i]; b.uv2[i] = u(l.x, l.y) * 0.45
	# the stalk: a strip of cloth, then ribs, then a band, then bone again
	var mid := func(a: float, c: float) -> Callable: return func(t: float) -> Vector3: return on(STALK, lerpf(a, c, t))
	var half := func(R: Array) -> Callable: return func(t: float) -> Vector2: var q := on(R.map(func(e: float) -> Vector3: return v(e, 0, 0)), t).x; return u(q, q)
	b.sweep([on(STALK, 0.0), on(STALK, 0.3), on(STALK, 0.6), on(STALK, 1.0)], 0.0200, DEEP[0], DEEP[1], I, 12, 6)
	wound(b, mid.call(-0.0, 0.262), half.call([0.0375, 0.0350, 0.0330, 0.0310]), 5.2, 0.13, 1.0, VIO, 200, 40, 1.0); wound(b, mid.call(0.250, 0.892), half.call([0.0290, 0.0275, 0.0268, 0.0270, 0.0282]), 27.0, 0.085, 0.0, MAUVE, 460, 30, 1.0); wound(b, mid.call(0.884, 0.990), half.call([0.0305, 0.0310, 0.0318]), 2.2, 0.10, 1.0, VIO, 90, 36, 1.0)
	b.hoop(on(STALK, 0.0) + v(0, 0.0015, 0.0010), Z, 0.0390, 0.012, 0.0070, INK, 30, 0.0016)
	var toe := flat(pix(bx, [[231, 1150], [236, 1215], [245, 1290], [244, 1395], [226, 1490], [170, 1592, 1], [236, 1588], [302, 1522], [368, 1424], [428, 1326, 1], [392, 1280], [384, 1210], [376, 1150]]), [], u(-0.080, 0.090), u(0.110, 0.380), 0.0028, 3); var tc := [bow(pix(bx, [[330, 1215], [318, 1300], [290, 1400], [250, 1490]]))]
	flesh(b, func(p: Vector3) -> float: return Net.smax(puff(seen(toe, 1, p), p.x, 0.0290, lerpf(0.0320, 0.0110, smoothstep(0.17, 0.34, p.z))) + carved(p, tc, 0.0034, 0.0060), 0.138 - p.z + (p.y - 0.026) * 0.30, 0.0040), v(-0.038, -0.060, 0.115), v(0.038, 0.098, 0.362), 0.0036, A)
## The two ribbons start as straps, wound over the cloth; this is where strap k goes until it leaves.
static func strap(k: int) -> Array:
	return range(27).map(func(i: int) -> Vector3: var t := i / 26.0; var q := lerpf([0.150, 0.246][k], [0.048, 0.136][k], t); var a := -PI * 0.30 - (1.0 - t) * 1.45 * TAU; return on(STALK, q) + v(sin(a), cos(a), 0) * (lerpf(0.0378, 0.0318, q / 0.262) + 0.0020))
## A flat ribbon along P, w wide, that turns about itself once it is free; loose threads where it ends.
static func ribbon(b, P: Array, w: float, turn := 0.0, seed_ := 1, free := 26) -> void:
	var rows := []; var n := (P.size() - 1) * 5; var r := RandomNumberGenerator.new(); r.seed = seed_; var last := Transform3D()
	for i in n + 1:
		var t := i / float(n); var loose := clampf((t * (P.size() - 1) - free) / float(P.size() - 1 - free), 0.0, 1.0); var c := on(P, t); var d := (on(P, minf(t + 0.004, 1.0)) - on(P, maxf(t - 0.004, 0.0))).normalized(); var s := (F - d * d.dot(F)).normalized().rotated(d, turn * loose); var o := d.cross(s); var k := w * 0.5 * (1.0 - 0.55 * pow(loose, 5.0)); var line := PackedVector3Array(); for q in 16: var a := q * TAU / 16; line.append(c + s * cos(a) * k + o * (sin(a) * 0.0022 + 0.0034 * cos(a * 2.0) * loose * (1.0 - loose)))
		rows.append(line); last = Transform3D(Basis(s, o, d), c)
	b.skin(rows, VIO2[0], VIO2[1])
	for i in 7: var x := lerpf(-0.42, 0.42, i / 6.0) * w * 0.45; var l := r.randf_range(0.022, 0.060); b.sweep(range(5).map(func(q: int) -> Vector3: return last * v(x * (1.0 + q * 0.16) + r.randfn() * 0.0016, r.randfn() * 0.0022 * q, l * (q - 0.6) / 4.0)), range(5).map(func(q: int) -> float: return 0.0022 * (1.0 - q / 4.6)), VIO2[0], VIO2[1], I, 6, 3)
static func _talon_free(b) -> void: # floating, as drawn
	var g := func(x: float, y: float, o := 0.0) -> Vector3: return v(o, (x - 401.0) * 0.0018, -0.545 + (y - 857.0) * 0.0021)
	ribbon(b, strap(0) + [g.call(430, 864, -0.026), g.call(465, 848, -0.012), g.call(500, 843), g.call(540, 853), g.call(575, 853), g.call(600, 844)], 0.0270, 0.35, 3)
	ribbon(b, strap(1) + [g.call(430, 898, -0.024), g.call(470, 887, -0.010), g.call(510, 892), g.call(550, 904), g.call(588, 901), g.call(612, 890)], 0.0270, -0.35, 5)
