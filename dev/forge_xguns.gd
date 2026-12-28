extends RefCounted
## Dev only: the Xenobots' eight guns, traced from the armory sheet and grown to a thickness: bone (first paint) over dark flesh (second),
## with lit glass set into both flanks. Every one is held, aimed and fired like its Anthrobot counterpart (Models.GUNS). Outlines are in the
## drawing's own pixels; MAP says where they go. Metres, muzzle toward -z. See dev/forge.gd.
const Smith := preload("res://dev/smith.gd")
const Net := preload("res://dev/hide.gd")
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const LIST := ["rifle", "shotgun", "sniper", "lmg", "smg", "pistol", "magnum", "machpistol"]
static var A: Array = Smith.A; static var A2: Array = Smith.A2; static var G: Array = Smith.G; static var D2: Array = Smith.D2; static var K: Array = Smith.K; static var S: Array = Smith.S
static var B: Array = Smith.mt("ffffff", 0.0, 0.46, 2)
static var B2: Array = Smith.mt("b8b0c4", 0.0, 0.50, 2)
static var RIM: Array = Smith.mt("261f2c", 0.20, 0.42)
static var PIT: Array = Smith.mt("1a1322", 0.0, 0.60)
static var ORB: Array = Smith.mt("ffffff", 0.0, 0.05, 15)   # a bubble with a small galaxy in it, in the finish's own glow
static var CELL: Array = Smith.mt("ffffff", 0.0, 0.10, 15)  # lit glass
static var DIM: Array = Smith.mt("30263e", 0.30, 0.16)
static var TUBE: Array = Smith.mt("5e5a68", 0.60, 0.38)
static var HOLE: Array = Smith.mt("050506", 0.0, 0.9)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func make(id: String) -> RefCounted: hides = []; var b = Smith.new(); Callable(load("res://dev/forge_xguns.gd"), "_" + id).call(b); return b

# ---------------------------------------------------------------- from the drawing to the gun
## A drawing: [butt px, z, grip px, z, muzzle px, z, bore py, y, px per metre up, px per metre down].
class Map:
	var m: Array
	func _init(a: Array) -> void: m = a
	func at(q: Vector2) -> Vector2: # (z, y)
		var z: float = remap(q.x, m[0], m[2], m[1], m[3]) if q.x < m[2] else remap(q.x, m[2], m[4], m[3], m[5]); return Vector2(z, m[7] + (m[6] - q.y) / (m[8] if q.y < m[6] else m[9]))
	func px(p: Vector2) -> Vector2:
		var x: float = remap(p.x, m[1], m[3], m[0], m[2]) if p.x > m[3] else remap(p.x, m[3], m[5], m[2], m[4]); return Vector2(x, m[6] - (p.y - m[7]) * (m[8] if p.y > m[7] else m[9]))
	func k() -> float: return (m[4] - m[2]) / (m[3] - m[5]) # px per metre along
	func p3(x: float, q: Vector2) -> Vector3: var a := at(q); return Vector3(x, a.y, a.x)

## One piece: outline and holes (px), half thickness as [[px, metres], ...], how far in from the edge it swells, how square (2 is round), and
## what is carved into it: ["pit", x, y, length, height, tilt, metres deep], ["seam", points, metres wide, deep], ["swell", x, y, rx, ry, metres].
class Piece:
	var M: Map; var c: float; var lo: Vector2; var nz: int; var ny: int; var D := PackedFloat32Array(); var H := PackedFloat32Array(); var Q := PackedByteArray(); var W: Array; var R: float; var n: float; var wide := 0.0; var T := PackedFloat32Array() # T: how light or dark it is painted there
	static func smooth(P: Array) -> PackedVector2Array: # corners cut twice; a point given as Vector3 stays sharp
		var L := P.duplicate()
		for r in 2:
			var o := []
			for i in L.size():
				var p: Variant = L[i]; if p is Vector3: o.append(p); continue
				var a := Vector2(L[i - 1].x, L[i - 1].y); var b := Vector2(L[(i + 1) % L.size()].x, L[(i + 1) % L.size()].y); o.append((p as Vector2).lerp(a, 0.22)); o.append((p as Vector2).lerp(b, 0.22))
			L = o
		var out := PackedVector2Array(); for p: Variant in L: out.append(Vector2(p.x, p.y))
		return out
	func _init(map: Map, P: Array, holes: Array, W_: Array, R_: float, n_: float, cell: float, marks: Array) -> void:
		M = map; c = cell; W = W_; R = R_; n = n_; var loops := []; var a := Vector2.INF; var b := -Vector2.INF
		for l: Array in [P] + holes:
			var s := smooth(l); for i in s.size(): s[i] = M.at(s[i])
			loops.append(s)
		for q: Vector2 in loops[0]: a = a.min(q); b = b.max(q)
		lo = a - Vector2.ONE * c * 2.5; nz = int(ceilf((b.x - a.x) / c)) + 6; ny = int(ceilf((b.y - a.y) / c)) + 6; for e: Array in W: wide = maxf(wide, e[1])
		D.resize(nz * ny); H.resize(nz * ny); Q.resize(nz * ny); T.resize(nz * ny); T.fill(1.0); var sg := []
		for l: PackedVector2Array in loops: for i in l.size(): sg.append([l[i], l[(i + 1) % l.size()] - l[i]])
		var sa := PackedVector2Array(); var sd := PackedVector2Array(); for s: Array in sg: sa.append(s[0]); sd.append(s[1])
		for i_ in nz * ny:
			var q := lo + Vector2(i_ % nz, i_ / nz) * c; var best := 1e9; var ins := false
			for i in sa.size():
				var e := sd[i]; var w := q - sa[i]; var t := clampf(w.dot(e) / e.length_squared(), 0.0, 1.0); var dd := (w - e * t).length_squared(); if dd < best: best = dd
				var y0 := sa[i].y; var y1 := y0 + e.y; if (y0 > q.y) != (y1 > q.y) and q.x < sa[i].x + e.x * (q.y - y0) / e.y: ins = not ins
			D[i_] = -sqrt(best) if ins else sqrt(best)
		for pass_ in maxi(3, roundi(3.0 * pow(0.0029 / c, 2.0))): # no ridge down the middle of a limb
			var o := D.duplicate()
			for iy in range(1, ny - 1): for iz in range(1, nz - 1): var i := iz + iy * nz; if o[i] < -c * 1.2: D[i] = o[i] * 0.4 + (o[i - 1] + o[i + 1] + o[i - nz] + o[i + nz]) * 0.15
		for i_ in nz * ny * marks.size():
			var m: Array = marks[i_ / (nz * ny)]; var i := i_ % (nz * ny); if D[i] > c * 2.0: continue
			var q := M.px(lo + Vector2(i % nz, i / nz) * c)
			match m[0]:
				"pit":
					var r := (q - Vector2(m[1], m[2])).rotated(-deg_to_rad(m[5])); var s := absf(r.x) / float(m[3]); if s >= 1.0: continue
					var k := absf(r.y) / (float(m[4]) * pow(1.0 - s * s, m[7] if m.size() > 7 else 0.85)); H[i] += float(m[6]) * smoothstep(1.10, 0.80, k); var out_ := (k - 1.0) * float(m[4]) * pow(1.0 - s * s, m[7] if m.size() > 7 else 0.85) / M.k(); if out_ < 0.0010: Q[i] = 1 # a little past the edge, under the ring
					if out_ > 0.0: T[i] = minf(T[i], lerpf(0.42, 1.0, smoothstep(0.0012, 0.0075, out_)))
				"seam":
					var best := 1e9; for j in m[1].size() - 1: var e := Geometry2D.get_closest_point_to_segment(q, m[1][j], m[1][j + 1]); best = minf(best, e.distance_to(q))
					var t: float = best / M.k() / 0.0046; if t < 1.0: H[i] += clampf(m[3] * 0.6, 0.0011, 0.0019) * pow(1.0 - t * t, 2.0)
					var d := best / M.k(); T[i] = minf(T[i], ink(d))
				"swell": var r := (q - Vector2(m[1], m[2])) / Vector2(m[3], m[4]); H[i] -= float(m[5]) * smoothstep(1.0, 0.0, r.length())
	static func ink(d: float) -> float: # beside a seam: shade in the crack that fades across the plate
		return lerpf(0.52, 1.0, smoothstep(0.0004, 0.0036, d)) * lerpf(0.88, 1.0, smoothstep(0.0040, 0.0150, d))
	func at(A_: PackedFloat32Array, z: float, y: float) -> float:
		var fz := clampf((z - lo.x) / c, 0.0, nz - 1.001); var fy := clampf((y - lo.y) / c, 0.0, ny - 1.001); var i := int(fz); var j := int(fy); fz -= i; fy -= j; var q := i + j * nz
		return (A_[q] * (1.0 - fz) + A_[q + 1] * fz) * (1.0 - fy) + (A_[q + nz] * (1.0 - fz) + A_[q + nz + 1] * fz) * fy
	func thick(z: float) -> float:
		var x := M.px(Vector2(z, 0)).x; if x <= W[0][0]: return W[0][1]
		for i in W.size() - 1: if x < W[i + 1][0]: return lerpf(W[i][1], W[i + 1][1], smoothstep(W[i][0], W[i + 1][0], x))
		return W[-1][1]
	func rise(q: Vector2, carved := false) -> float: # half thickness here, from px
		var p := M.at(q); var a := clampf((R + at(D, p.x, p.y)) / R, 0.0, 1.0); return (thick(p.x) - (at(H, p.x, p.y) if carved else 0.0)) * pow(1.0 - pow(a, n), 1.0 / n)
	func f(p: Vector3) -> float:
		var w := maxf(tk[clampi(int((p.z - lo.x) / c * 2.0 + 0.5), 0, tk.size() - 1)] - at(H, p.z, p.y), 0.0012); var a := maxf(R + at(D, p.z, p.y), 0.0) / R; return (pow(pow(a, n) + pow(absf(p.x) / w, n), 1.0 / n) - 1.0) * minf(R, w)
	func edge(q: Vector2) -> float: var p := M.at(q); return at(D, p.x, p.y)
	func crest(q: Vector2, w: Vector3) -> Array: # from the middle of the edge nearest to it, down to a point w on the side
		var p := M.at(q); var e := c; var d := Vector2(at(D, p.x + e, p.y) - at(D, p.x - e, p.y), at(D, p.x, p.y + e) - at(D, p.x, p.y - e)).normalized(); var h := thick(p.x) - at(H, p.x, p.y); var d0 := at(D, p.x, p.y)
		return range(6).map(func(i: int) -> Vector3: var x := absf(w.x) * i / 6.0; var o := p + d * (R * (pow(1.0 - pow(minf(x / h, 1.0), n), 1.0 / n) - 1.0) - d0); return Vector3(signf(w.x) * x, o.y, o.x))
	var tk := PackedFloat32Array()
	func grow(b, m: Array, pit: Array, x0 := 0.0) -> void:
		for i in nz * 2 + 2: tk.append(thick(lo.x + i * c * 0.5))
		var s: Array = Net.net(f, Vector3(-wide - c * 2.0, lo.y, lo.x), Vector3(wide + c * 2.0, lo.y + (ny - 1) * c, lo.x + (nz - 1) * c), c, 1.0); var seam := [m[0] * Color(0.66, 0.62, 0.66, 1.0), m[1]]; var dry := PackedInt32Array()
		for t in range(0, s[1].size(), 3):
			var a: int = s[1][t]; var e: int = s[1][t + 1]; var g: int = s[1][t + 2]; var P: PackedVector3Array = s[0]; var N: PackedVector3Array = s[2]; var mid := (P[a] + P[e] + P[g]) / 3.0; var k := Q[clampi(roundi((mid.z - lo.x) / c), 0, nz - 1) + clampi(roundi((mid.y - lo.y) / c), 0, ny - 1) * nz]
			if absf(mid.x) < 0.002: k = 0
			var o := Vector3(x0, 0, 0); b.emit([P[a] + o, P[e] + o, P[g] + o], [N[a], N[e], N[g]], N[a] + N[e] + N[g], [m, pit, seam][k], I)
			if k == 0: dry.append_array(range(b.v.size() - 3, b.v.size()))
		var C: PackedColorArray = b.c; b.c = PackedColorArray(); var V: PackedVector3Array = b.v
		for q in dry: var w := V[q]; var t_ := sqrt(at(T, w.z, w.y) * lerpf(0.86, 1.0, smoothstep(0.0, -0.0065, at(D, w.z, w.y)))); C[q] = Color(C[q].r * t_, C[q].g * t_, C[q].b * t_, C[q].a)
		b.c = C
static func grown(b, M: Map, P: Array, holes: Array, W: Array, R: float, m: Array, marks := [], n := 2.5, c := 0.0026) -> Piece:
	var p := Piece.new(M, P, holes, W, R, n, c, marks); p.grow(b, m, PIT); if m == A or m == A2: hides.append(p)
	for e: Array in marks: if e[0] == "seam": line(b, p, e[1])
	return p
static func line(b, p: Piece, P: Array, r := 0.0009, m := RIM) -> void: # a dark line along the hide, or a cord. One that runs out over an edge meets its other half on top
	for g: float in GG:
		var Q_ := []
		for i in P.size() - 1:
			var k := maxi(2, int((P[i] as Vector2).distance_to(P[i + 1]) / 9.0)); for j in k: Q_.append((P[i] as Vector2).lerp(P[i + 1], j / float(k)))
		Q_.append(P[-1]); var ends := [p.edge(P[0]) > -0.0050, p.edge(P[-1]) > -0.0050]; Q_ = Q_.filter(func(q: Vector2) -> bool: return p.edge(q) < -0.0016); if Q_.size() < 3: continue
		var L := Q_.map(func(q: Vector2) -> Vector3: return p.M.p3(g * (p.rise(q, true) + (0.0001 if m == RIM else 0.0002)), q))
		if ends[0]: L = p.crest(Q_[0], L[0]) + L
		if ends[1]: var c := p.crest(Q_[-1], L[-1]); c.reverse(); L += c
		b.sweep(L, range(L.size()).map(func(i: int) -> float: return r * minf(1.0, 0.3 + minf(99 if ends[0] else i, 99 if ends[1] else L.size() - 1 - i) * 0.35)), m[0], m[1], I, 5 if m == RIM else 7, 1)

# ---------------------------------------------------------------- what is set into it
static func ellipse(b, xf: Transform3D, r: Vector3, m: Array, nu := 18, nv := 7) -> void: # the half that looks along +z
	for j in nv: for i in nu:
		var q := []; for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: var a: float = e[0] * TAU / nu; var t: float = e[1] / float(nv) * PI * 0.5; q.append(v(cos(a) * sin(t), sin(a) * sin(t), cos(t)))
		b.emit(q.map(func(w: Vector3) -> Vector3: return w * r), q.map(func(w: Vector3) -> Vector3: return (w / r).normalized()), q[0] + q[2], m, xf, q.map(func(w: Vector3) -> Vector2: return Vector2(w.x, w.y)))
static func almond(l: float, h: float, e := 0.85, n := 26) -> Array: return range(n).map(func(i: int) -> Vector2: var a := i * TAU / n; var s := cos(a); return u(s * l, signf(sin(a)) * h * pow(maxf(0.0, 1.0 - s * s), e)))
## Lit glass in a pit, with a dark rim. Same numbers as the pit.
static func eye(b, p: Piece, x: float, y: float, l: float, h: float, tilt: float, deep: float, m := ORB, e := 0.85, rim := 0.0021) -> void:
	for g: float in GG:
		var L := []
		for q: Vector2 in almond(l * 1.03, h * 1.07, e): var w := u(x, y) + q.rotated(deg_to_rad(tilt)); L.append(p.M.p3(g * (p.rise(w) + 0.0002), w))
		L.append(L[0]); L.append(L[1]); if rim > 0.0: b.sweep(L, range(L.size()).map(func(_i: int) -> float: return rim), RIM[0], RIM[1], I, 7, 2)
		var o := u(x, y); var dir := (p.M.p3(0, o + Vector2.RIGHT.rotated(deg_to_rad(tilt)) * l) - p.M.p3(0, o)); var hy := absf(p.M.at(o + u(0, h)).y - p.M.at(o - u(0, h)).y) * 0.5; var z := X * g; var xx := dir.normalized() * g; ellipse(b, Transform3D(Basis(xx, z.cross(xx), z), p.M.p3(g * (p.rise(o) - deep * 0.92), o)), v(dir.length() * 1.0, hy * 1.0, deep * 1.06), m)
static func hoop(b, M: Map, P: Array, r: Variant, m: Array, segs := 10, flat := 1.0) -> void: var L := P.map(func(q: Vector2) -> Vector3: return M.p3(0.0, q)); b.sweep(L, r if r is Array else L.map(func(_e: Vector3) -> float: return r), m[0], m[1], I, segs, 4, flat)
static func trigger(b, M: Map, q: Vector2, l := 0.024) -> void: var p := M.p3(0, q); b.wire([p, p + v(0, -l * 0.45, -0.006), p + v(0, -l, -0.001)], [0.0046, 0.0040, 0.0020], S, 8, 3)
static func ribs(b, p: Piece, x0: float, x1: float, n: int, y0: float, y1: float, lean: float, r: float, m: Array) -> void: # raised bands round the belly of a forend
	for i in n:
		var x := lerpf(x0, x1, i / float(n - 1)); var L := []
		for k in 13: var t := k / 12.0; var side_ := -1.0 if t < 0.5 else 1.0; var h := absf(t - 0.5) * 2.0; var q := u(x + lean * (1.0 - h), lerpf(y1, y0, h)); L.append(p.M.p3(side_ * (p.rise(q) + 0.0004), q))
		var A_ := L.filter(func(w: Vector3) -> bool: return absf(w.x) > 0.0012); if A_.size() > 4: b.sweep(A_, range(A_.size()).map(func(k: int) -> float: return r * (0.35 if k == 0 or k == A_.size() - 1 else 1.0)), m[0], m[1], I, 7, 2)
static func muzzle(b, y: float, z0: float, z1: float, r: float, rings := 3) -> void:
	b.cyl(v(0, y, z0), v(0, y, z1 + 0.004), r, TUBE, 18, 0.0012); b.hoop(v(0, y, z1 + 0.006), Z, r * 1.25, r * 0.5, 0.012, RIM, 20, 0.0014); b.cyl(v(0, y, z1 + 0.002), v(0, y, z1 - 0.0002), r * 0.66, HOLE, 14, 0.0); b.hoop(v(0, y, z1 + 0.0004), Z, r * 0.98, r * 0.16, 0.0012, G, 18, 0.0)
	for i in rings: b.hoop(v(0, y, z1 + 0.020 + i * 0.0085), Z, r * 1.16, r * 0.3, 0.0044, RIM, 18, 0.0008)
static func horn(b, P: Array, R: Array, m: Array, segs := 12, flat := 1.0) -> void: b.sweep(P, R, m[0], m[1], I, segs, 4, flat)

# ---------------------------------------------------------------- the sights, cast in one piece with the back they grow from
## A sight is a shape in a frame of its own: metres from the top of the gun's back (Models.GUNS mount) and a pistol's are smaller. Shape and gun are
## one distance field, melted together where they meet; what is kept is the sight and the skirt it stands in, which ends inside the gun's own hide.
static var hides := []      # the bone of the gun last made
static var _made := {}      # id -> [the gun, its bone]: three sights need it, once is enough
static func sights(id: String) -> Array: return ["scope", "holo"] if id == "sniper" else ["iron", "dot", "holo"]
static func back(p: Vector3) -> float: # how far from the gun's bone
	var d := 1.0
	for q: Piece in hides:
		var e := Vector3(p.x, clampf(p.y, q.lo.y, q.lo.y + (q.ny - 1.1) * q.c), clampf(p.z, q.lo.x, q.lo.x + (q.nz - 1.1) * q.c)); d = Net.smin(d, q.f(e) + e.distance_to(p), 0.003)
	return d
static func shade(p: Vector3) -> float: # how dark the gun is painted here
	for q: Piece in hides: if q.at(q.D, p.z, p.y) < q.c: return sqrt(q.at(q.T, p.z, p.y) * lerpf(0.86, 1.0, smoothstep(0.0, -0.0065, q.at(q.D, p.z, p.y))))
	return 1.0
static func limb(p: Vector3, P: Array, R: Array, sq := 1.0) -> float: # a horn: thick and thin along its way, and sq times as deep as it is wide
	var key := hash([P, R]); if not _bent.has(key): _bent[key] = bent(P, R)
	var L: Array = _bent[key]; var d := 1.0; for e: Array in L: var t := clampf((p - e[0]).dot(e[1]) / e[4], 0.0, 1.0); var w: Vector3 = p - e[0] - e[1] * t; w.z *= sq; d = minf(d, w.length() - lerpf(e[2], e[3], t))
	return d
static var _bent := {}
static func bent(P: Array, R: Array, n := 6) -> Array: # the same way without corners: [from, along, thick here, thick there, length squared]
	var L := []; var at_ := func(i: int, t: float) -> Array:
		var a := maxi(i - 1, 0); var d := mini(i + 2, P.size() - 1); return [(P[i] as Vector3).cubic_interpolate(P[i + 1], P[a], P[d], t), maxf(0.0003, cubic_interpolate(R[i], R[i + 1], R[a], R[d], t))]
	for i in P.size() - 1: for q in n: var a: Array = at_.call(i, q / float(n)); var e: Array = at_.call(i, (q + 1.0) / n); L.append([a[0], e[0] - a[0], a[1], e[1], maxf(1e-10, (e[0] as Vector3).distance_squared_to(a[0]))])
	return L
static func fin(o: float, p: Vector3, top := 0.0054) -> float: # an outline seen along the barrel, given depth: a blunt edge above that runs out along the back, further ahead than behind
	var t := exp(-maxf(p.y + 0.014, 0.0) / 0.0135); return Net.smax(o, maxf(-p.z - top - 0.040 * t, p.z - top - 0.017 * t), 0.0046) + maxf(0.0, -0.006 - p.y) * 1.3 # and the foot draws in below the back, so it never shows on a flank
static func box(q: Vector2, w: float, h: float, r: float) -> float: var d := q.abs() - Vector2(w - r, h - r); return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0) - r
static func s_iron(p: Vector3) -> float: # two horns that lean in over the line of sight
	var d := 1.0; for g: float in GG: d = Net.smin(d, limb(p, [v(g * 0.0125, -0.022, 0.010), v(g * 0.0192, 0.0015, 0.005), v(g * 0.0222, 0.0200, 0.000), v(g * 0.0206, 0.0370, -0.0050), v(g * 0.0126, 0.0530, -0.0115)], [0.0110, 0.0076, 0.0054, 0.0041, 0.0008], 0.40), 0.006)
	return d
static func s_thorn(p: Vector3) -> float: return limb(p, [v(0, -0.050, 0.016), v(0, -0.016, 0.010), v(0, 0.006, 0.004), v(0, 0.0225, 0.0010), v(0, 0.0352, 0.0)], [0.0100, 0.0076, 0.0044, 0.0024, 0.0010], 0.42)
static func s_notch(p: Vector3) -> float: # the same two horns, for a pistol
	var d := 1.0; for g: float in GG: d = Net.smin(d, limb(p, [v(g * 0.0058, -0.016, 0.006), v(g * 0.0078, -0.001, 0.003), v(g * 0.0082, 0.0070, 0.0), v(g * 0.0058, 0.0142, -0.003)], [0.0052, 0.0034, 0.0023, 0.0004], 0.45), 0.003)
	return d
static func s_bead(p: Vector3) -> float: return limb(p, [v(0, -0.020, 0.010), v(0, -0.002, 0.004), v(0, 0.0076, 0.0)], [0.0052, 0.0030, 0.0011], 0.45)
static func s_dot(p: Vector3) -> float: # a hood round a round eye
	var q := u(p.x, p.y); var wide := lerpf(0.0238, 0.0200, smoothstep(-0.010, 0.034, p.y)); var c := q.distance_to(u(0, 0.0365)); return fin(Net.smax(Net.smin(c - 0.0236, Net.smax(absf(p.x) - wide, p.y - 0.0400, 0.006), 0.010), 0.0180 - c, 0.0026), p)
const TRI := [0.0150, 0.0082, 0.0121, 0.0085] # a triangle on its point with round corners, as sketched, seen from the line of sight: half its width, up, down, and how round. shaders/reticle.gdshader has the same one
static func tri(q: Vector2) -> float:
	var a := u(TRI[0], TRI[1]); var e := u(0, -TRI[2]) - a; q.x = absf(q.x); var w := q - a; var t := clampf(w.dot(e) / e.length_squared(), 0.0, 1.0)
	return minf((w - e * t).length(), q.distance_to(u(minf(q.x, a.x), a.y))) * (-1.0 if q.y < a.y and w.cross(e) > 0.0 else 1.0) - TRI[3]
static func s_holo(p: Vector3) -> float: # shoulders that spread into the gun, round a triangle
	var wide := lerpf(0.0362, 0.0282, clampf((p.y + 0.002) / 0.056, 0.0, 1.0)) - 0.0170 * pow(smoothstep(0.0160, -0.0140, p.y), 1.5); return fin(Net.smax(Net.smax(absf(p.x) - wide, p.y - 0.0600, 0.0150), -tri(u(p.x, p.y - 0.0353)), 0.0026), p)
static func s_scope(p: Vector3) -> float: # a long skull on two necks, hollow at both ends
	var a := [[0.136, 0.0232], [0.108, 0.0236], [0.066, 0.0178], [0.010, 0.0200], [-0.060, 0.0236], [-0.130, 0.0264], [-0.184, 0.0296], [-0.212, 0.0280]]; var P := []; var R := []; for e: Array in a: P.append(v(0, 0.0565, e[0])); R.append(e[1])
	var d := Net.smin(limb(p, P, R), limb(p, [v(0, 0.0660, 0.092), v(0, 0.0740, 0.040), v(0, 0.0785, -0.020), v(0, 0.0815, -0.090), v(0, 0.0800, -0.160), v(0, 0.0700, -0.226)], [0.0030, 0.0052, 0.0072, 0.0082, 0.0078, 0.0010]), 0.012)
	for g: float in GG: d = Net.smin(d, limb(p, [v(g * 0.0165, 0.0590, 0.070), v(g * 0.0205, 0.0570, 0.010), v(g * 0.0250, 0.0550, -0.070), v(g * 0.0280, 0.0530, -0.150), v(g * 0.0230, 0.0550, -0.215)], [0.0010, 0.0050, 0.0068, 0.0066, 0.0010]), 0.008)
	d = Net.smax(d, maxf(p.z - 0.136, -0.212 - p.z), 0.0040); var r := u(p.x, p.y - 0.0565).length(); d = Net.smax(d, minf(maxf(r - 0.0190, 0.122 - p.z), maxf(r - 0.0240, p.z + 0.196)) * -1.0, 0.0016)
	for z: float in [0.056, -0.060]: d = Net.smin(d, limb(p, [v(0, 0.050, z), v(0, 0.026, z + 0.002), v(0, 0.006, z), v(0, -0.026, z - 0.004)], [0.0130, 0.0078, 0.0100, 0.0150], 0.46), 0.014)
	return d
static func cast(id: String, what: String) -> RefCounted:
	if not _made.has(id): var g_ := make(id); _made[id] = [g_, hides]
	hides = _made[id][1]; var Mo: GDScript = load("res://src/models.gd"); var m: Array = Mo.GUNS["xeno_" + id].mount; var small: bool = m[4]; var b = Smith.new(); var k: float = Mo.SMALL if small and what != "iron" else 1.0
	match what:
		"iron":
			var top := 0.0142 if small else 0.0540; var w := 0.0190 if small else 0.0460
			if small: melt(b, s_notch, v(0, m[0], m[1]), 1.0, v(-w, -0.016, -0.024), v(w, top, 0.026), 0.007, 0.0011); melt(b, s_bead, v(0, m[0], m[2]), 1.0, v(-0.014, -0.016, -0.022), v(0.014, 0.0095, 0.030), 0.007, 0.0011)
			else: melt(b, s_iron, v(0, m[0], m[1]), 1.0, v(-w, -0.034, -0.058), v(w, top, 0.056), 0.018, 0.0021); melt(b, s_thorn, v(0, m[0], m[2]), 1.0, v(-0.026, -0.056, -0.044), v(0.026, 0.037, 0.056), 0.014, 0.0019)
			for g: float in GG: if small: b.ball_(v(g * 0.0080, m[0] + 0.0070, m[1] + 0.0046), 0.0008, SPARK, 1.0, 8, 5)
			b.ball_(v(0, m[0] + (0.0080 if small else 0.0358), m[2] + (0.0006 if small else 0.0)), 0.0013 if small else 0.0016, SPARK, 1.0, 10, 6)
		"dot":
			var o := v(0, m[0], m[3]); melt(b, s_dot, o, k, v(-0.046, -0.034, -0.066), v(0.046, 0.0625, 0.044), 0.018, 0.0019); b.hoop(o + v(0, 0.0365, 0.0004) * k, Z, 0.0187 * k, 0.0031 * k, 0.0088 * k, RIM, 34, 0.0009 * k)
			for g: float in GG: lamp(b, s_dot, o, k, u(g * 0.0140, 0.0112), u(0.0024, 0.0012), g * 0.7, CELL)
		"holo":
			var o := v(0, m[0], m[3]); melt(b, s_holo, o, k, v(-0.050, -0.034, -0.066), v(0.050, 0.0630, 0.044), 0.024, 0.0019); var P := []; var L := v(0, 0.0353, 0.0004)
			for i in 49: # where a line from the middle meets the edge of the glass
				var a := i * TAU / 48.0 + 0.001; var c := u(cos(a), sin(a)); var r := 0.010; for _j in 12: r -= tri(c * r) + 0.0006
				P.append(o + (L + v(c.x * r, c.y * r, 0)) * k)
			b.sweep(P, P.map(func(_q: Vector3) -> float: return 0.0013 * k), RIM[0], RIM[1], I, 8, 1); for g: float in GG: lamp(b, s_holo, o, k, u(g * 0.0205, 0.0215), u(0.0040, 0.0011), g * 0.93, CELL)
		"scope":
			var o := v(0, m[0], m[3]); melt(b, s_scope, o, k, v(-0.044, -0.034, -0.222), v(0.044, 0.0930, 0.146), 0.016, 0.0026)
			b.hoop(o + v(0, 0.0565, 0.133), Z, 0.0200, 0.0026, 0.0080, RIM, 30, 0.0010); b.hoop(o + v(0, 0.0565, -0.207), Z, 0.0250, 0.0026, 0.0090, RIM, 32, 0.0010); b.optic(o + v(0, 0.0565, -0.198), F, 0.0236, RIM); b.optic(o + v(0, 0.0565, 0.128), Z, 0.0165, RIM)
			for g: float in GG: for i in 3: var q := onto(s_scope, o, k, v(g * 0.060, 0.0550, -0.092 + i * 0.040), v(-g, 0, 0)); b.ext(almond((0.0110 - i * 0.0020), 0.0036 - i * 0.0006, 0.7, 16), -0.004, 0.0009, CELL, 0.0004, b.face(q, X * g))
	b.near = _made[id][0]; b.own = func(p: Vector3) -> float: return 0.08 * smoothstep(0.0, 0.0140, back(p)) # hardly any: dirt gathers where it is dark, and this is one clean casting
	return b
static var SPARK: Array = Smith.mt("4ad8ff", 0.0, 0.5, 3)
## Where a line from p along d meets the sight, in metres of the gun.
static func onto(f: Callable, o: Vector3, k: float, p: Vector3, d: Vector3) -> Vector3:
	for i in 90: p += d * clampf(f.call(p), 0.0, 0.003) * 0.7
	return o + p * k
static func lamp(b, f: Callable, o: Vector3, k: float, at: Vector2, r: Vector2, turn: float, m: Array) -> void: # a drop of light let into the side that faces the eye
	var q := onto(f, o, k, v(at.x, at.y, 0.040), F); b.ext(almond(r.x * k, r.y * k, 0.6, 14), -0.003 * k, 0.0006 * k, m, 0.0003, b.face(q, v(0, 0.25, 1), Y.rotated(Z, turn))); b.sweep((almond(r.x * k * 1.15, r.y * k * 1.3, 0.6, 14) + [u(r.x * k * 1.15, 0)]).map(func(w: Vector2) -> Vector3: return b.face(q, v(0, 0.25, 1), Y.rotated(Z, turn)) * v(w.x, w.y, 0.0)), range(15).map(func(_i: int) -> float: return 0.0006 * k), RIM[0], RIM[1], I, 5, 1)
## Melts the shape f, standing at o and k times its size, into the gun. lo and hi bound it in its own metres; r is how far the metal runs up it.
static func melt(b, f: Callable, o: Vector3, k: float, lo: Vector3, hi: Vector3, r: float, c: float) -> void:
	var sink := 0.0003; var whole := func(p: Vector3) -> float: return Net.smin(back(p) + sink, float(f.call((p - o) / k)) * k, r * k)
	var s: Array = Net.net(whole, o + lo * k, o + hi * k, c * (k if k < 1.0 else 1.0), 1.0); var P: PackedVector3Array = s[0]; var N: PackedVector3Array = s[2]; var G_ := PackedFloat32Array(); var C := PackedFloat32Array(); var e := 0.0014
	for i in P.size():
		var p := P[i]; var h := back(p); G_.append(h); var w := smoothstep(-sink, 0.0030 * k, h); C.append(lerpf(shade(p), 1.0, smoothstep(0.0, 0.0070 * k, h)))
		if w < 1.0: N[i] = v(back(p + X * e) - back(p - X * e), back(p + Y * e) - back(p - Y * e), back(p + Z * e) - back(p - Z * e)).normalized().slerp(N[i], w).normalized()
	for t in range(0, s[1].size(), 3):
		var q := [s[1][t], s[1][t + 1], s[1][t + 2]]; if maxf(G_[q[0]], maxf(G_[q[1]], G_[q[2]])) < -sink * 0.7: continue
		var n0: int = b.v.size(); b.emit(q.map(func(i: int) -> Vector3: return P[i]), q.map(func(i: int) -> Vector3: return N[i]), N[q[0]] + N[q[1]] + N[q[2]], A, I)
		for j in range(n0, b.v.size()): for i: int in q: if b.v[j] == P[i]: b.c[j] = Color(b.c[j].r * C[i], b.c[j].g * C[i], b.c[j].b * C[i], b.c[j].a)

# ---------------------------------------------------------------- the rack
static func _rifle(b) -> void: # XN-04 Marrow
	var M := Map.new([90, 0.350, 422, 0.105, 1215, -0.610, 142, 0.030, 1600, 1200])
	var flesh := grown(b, M, [u(84, 100), u(130, 92), u(200, 118), u(300, 122), u(440, 128), u(560, 130), u(700, 140), u(760, 184), u(690, 222), u(690, 246), u(640, 272), u(580, 300), u(520, 346), u(468, 358), u(410, 340), u(340, 300), u(270, 262), u(205, 258), u(150, 274), u(112, 268), u(102, 240), u(108, 180)],
		[[u(282, 200), u(300, 176), u(350, 166), u(402, 176), u(410, 204), u(394, 238), u(360, 264), u(328, 268), u(298, 246)], [u(450, 258), u(478, 232), u(484, 196), u(508, 178), u(560, 184), u(582, 206), u(582, 230), u(570, 268), u(543, 300), u(500, 322), u(455, 324), u(440, 296)]],
		[[90, 0.0185], [160, 0.0165], [280, 0.0150], [440, 0.0165], [600, 0.0190]], 0.0150, B, [["seam", [u(140, 104), u(150, 180), u(134, 264)], 0.0030, 0.0022]])
	for i in 6: var t := i / 5.0; line(b, flesh, [u(lerpf(418, 478, t), 176), u(lerpf(414, 474, t), 212), u(lerpf(396, 456, t), 252), u(lerpf(366, 440, t), 292), u(lerpf(372, 452, t), 330)], 0.0033, B2) # tendons
	for i in 3: var t := i / 2.0; line(b, flesh, [u(120, lerpf(196, 250, t)), u(200, lerpf(200, 246, t)), u(268, lerpf(228, 254, t)), u(318, lerpf(272, 284, t)), u(366, lerpf(284, 312, t))], 0.0030, B2)
	var bone := grown(b, M, [u(128, 90), u(180, 90), u(250, 103), u(340, 105), u(390, 95), u(450, 69), u(520, 51), u(600, 49), u(700, 57), u(850, 73), u(1000, 88), Vector3(1156, 108, 0), u(1140, 120), u(1060, 124), u(980, 138), u(948, 160), u(968, 174), u(1050, 185), Vector3(1166, 186, 0), u(1150, 202), u(1100, 213), u(1000, 228), u(960, 224), u(920, 197), u(870, 187), u(770, 187), u(716, 196), u(694, 216), u(676, 246), u(648, 252), u(626, 236), u(610, 208), u(580, 188), u(520, 166), u(440, 148), u(300, 142), u(215, 146), u(165, 130)], [],
		[[130, 0.0170], [260, 0.0165], [380, 0.0210], [480, 0.0270], [620, 0.0290], [760, 0.0260], [900, 0.0210], [1050, 0.0140], [1160, 0.0080]], 0.0190, A,
		[["pit", 588, 122, 100, 36, 11, 0.0085], ["pit", 738, 127, 40, 19, 62, 0.0050, 0.6], ["pit", 810, 127, 40, 19, 62, 0.0050, 0.6], ["pit", 882, 130, 34, 17, 62, 0.0045, 0.6], ["pit", 652, 212, 33, 33, 0, 0.0100, 0.5], ["seam", [u(438, 74), u(452, 92), u(478, 122), u(540, 162), u(620, 176), u(700, 170), u(740, 186)], 0.0052, 0.0036], ["seam", [u(690, 58), u(708, 78), u(713, 104), u(704, 150), u(700, 170)], 0.0050, 0.0034], ["seam", [u(168, 94), u(186, 112), u(230, 119), u(300, 121), u(396, 121), u(452, 128), u(480, 124)], 0.0046, 0.0032], ["seam", [u(338, 105), u(350, 113), u(350, 121)], 0.0046, 0.0032], ["seam", [u(300, 121), u(306, 132), u(298, 142)], 0.0046, 0.0032], ["seam", [u(470, 66), u(520, 76), u(600, 71), u(660, 74), u(708, 82)], 0.0046, 0.0032], ["seam", [u(540, 162), u(548, 176)], 0.0046, 0.0030], ["seam", [u(930, 82), u(922, 104), u(934, 140)], 0.0042, 0.0026], ["seam", [u(214, 98), u(206, 114)], 0.0042, 0.0026], ["pit", 416, 106, 42, 9, -20, 0.0055, 0.6], ["pit", 250, 132, 46, 6, 2, 0.0040, 0.6]], 2.5, 0.0024)
	for w: Array in [[416, 106, 42, 9, -20, 0.0045], [250, 132, 46, 6, 2, 0.0030]]: eye(b, bone, w[0], w[1], w[2], w[3], w[4], w[5], CELL, 0.6, 0.0019)
	eye(b, bone, 588, 122, 100, 36, 11, 0.0085); for e: Array in [[738, 127, 40, 19], [810, 127, 40, 19], [882, 130, 34, 17]]: eye(b, bone, e[0], e[1], e[2], e[3], 62, 0.0036, ORB, 0.6, 0.0020)
	var o := M.p3(0, u(652, 212)); for g: float in GG: b.hoop(o + X * g * 0.0225, X, 0.0268, 0.0042, 0.0070, RIM, 24, 0.0016)
	var q: int = b.v.size(); for g: float in GG: ellipse(b, b.face(o + X * g * 0.0050, X * g), v(0.0236, 0.0236, 0.0215), ORB, 24, 9); b.hoop(o, X, 0.0236, 0.004, 0.0110, RIM, 24, 0.0014)
	b.ball_(o, 0.0120, CELL, 1.0, 12, 6)
	b.tag(q, 1) # the cell: it comes out when reloading
	var fore := grown(b, M, [u(690, 206), u(730, 182), u(880, 180), u(935, 194), u(975, 226), u(900, 247), u(800, 264), u(700, 276), u(668, 266), u(672, 240)], [], [[670, 0.0235], [760, 0.0255], [900, 0.0215], [975, 0.0120]], 0.0150, B)
	ribs(b, fore, 712, 930, 13, 196, 262, -14, 0.0030, B2); for g: float in GG: for i in 9: var w := u(728 + i * 24, 190); var p := M.p3(g * (fore.rise(w + u(0, 8)) + 0.0010), w + u(0, 3)); b.ext(almond(0.0062, 0.0016, 0.6, 12), -0.001, 0.0016, G, 0.0004, b.face(p, v(g, 0.35, 0), v(0, 1, -0.6)))
	muzzle(b, 0.030, M.at(u(930, 0)).x, -0.606, 0.0100, 5); for g: float in GG: b.wire([M.p3(g * 0.0080, u(960, 158)), M.p3(g * 0.0100, u(1040, 158)), M.p3(g * 0.0085, u(1110, 150))], [0.0030, 0.0040, 0.0020], B, 8, 4)
	hoop(b, M, [u(486, 214), u(500, 232), u(530, 238), u(560, 226), u(572, 204)], [0.0040, 0.0038, 0.0036, 0.0038, 0.0044], A, 10, 0.9); trigger(b, M, u(500, 180))
	grown(b, M, [u(980, 94), u(1020, 84), Vector3(1052, 62, 0), u(1062, 82), u(1090, 104), u(1040, 110)], [], [[980, 0.0060]], 0.0060, A, [], 2.2, 0.0024) # the thorn on its nose
	for g: float in GG: b.ball_(M.p3(g * 0.0150, u(205, 192)), 0.0044, RIM, 1.0, 12, 6)
static func _shotgun(b) -> void: # XC-14 Maw
	var M := Map.new([58, 0.355, 432, 0.105, 1262, -0.470, 530, 0.030, 1500, 1250])
	var H1 := [u(244, 626), u(278, 592), u(330, 570), u(392, 568), u(412, 592), u(404, 628), u(370, 666), u(338, 680), u(288, 660)]; var H2 := [u(440, 690), u(466, 654), u(470, 604), u(502, 586), u(552, 590), u(576, 622), u(566, 682), u(520, 726), u(462, 732), u(434, 716)]
	grown(b, M, [u(212, 610), u(250, 566), u(330, 540), u(430, 540), u(600, 560), u(640, 600), u(610, 680), u(530, 740), u(450, 750), u(370, 736), u(290, 690), u(226, 660)], [H1, H2], [[210, 0.0135], [440, 0.0165], [640, 0.0180]], 0.0130, B)
	var bone := grown(b, M, [u(100, 520), u(200, 513), u(330, 511), u(380, 504), u(430, 479), u(470, 463), u(540, 451), u(620, 445), u(700, 447), u(780, 455), u(900, 466), u(1050, 468), u(1160, 461), Vector3(1240, 448, 0), u(1236, 468), u(1190, 492), u(1150, 522), u(1120, 542), u(1050, 550), u(960, 546), u(860, 541), u(790, 548), u(730, 566), u(700, 596), u(696, 640), u(660, 672), u(610, 694), u(540, 746), u(460, 763), u(400, 753), u(320, 711), u(240, 685), u(190, 681), u(104, 692), u(110, 610)], [[u(220, 612), u(250, 576), u(320, 552), u(380, 551), u(430, 556), u(480, 570), u(540, 586), u(574, 612), u(580, 640), u(562, 692), u(502, 738), u(440, 748), u(370, 733), u(300, 690), u(238, 652)]],
		[[100, 0.0200], [220, 0.0170], [360, 0.0185], [480, 0.0290], [620, 0.0325], [800, 0.0290], [1000, 0.0250], [1150, 0.0230], [1240, 0.0130]], 0.0200, A,
		[["pit", 602, 520, 112, 42, 3, 0.0095], ["seam", [u(690, 450), u(760, 486), u(900, 496)], 0.0032, 0.0022], ["seam", [u(600, 590), u(660, 598), u(700, 582), u(740, 560)], 0.0032, 0.0024], ["seam", [u(130, 556), u(260, 552), u(350, 530), u(430, 520), u(500, 500)], 0.0026, 0.0014], ["seam", [u(150, 598), u(200, 600)], 0.0024, 0.0014], ["seam", [u(150, 626), u(205, 624)], 0.0024, 0.0014], ["pit", 428, 528, 16, 6, 90, 0.0050, 0.4], ["seam", [u(352, 509), u(366, 520), u(350, 530)], 0.0046, 0.0032], ["seam", [u(190, 513), u(206, 532), u(196, 554)], 0.0046, 0.0032], ["seam", [u(470, 463), u(462, 482), u(500, 500)], 0.0046, 0.0032], ["seam", [u(698, 447), u(706, 468), u(692, 472)], 0.0046, 0.0032], ["seam", [u(960, 467), u(948, 488), u(960, 500)], 0.0046, 0.0032]])
	eye(b, bone, 602, 520, 112, 42, 3, 0.0095); eye(b, bone, 428, 528, 16, 6, 90, 0.0040, CELL, 0.4, 0.0016)
	var jaw := grown(b, M, [u(650, 612), u(700, 592), u(760, 576), u(820, 563), u(900, 557), u(1000, 559), u(1100, 570), u(1142, 598), Vector3(1194, 606, 0), u(1180, 632), u(1130, 654), u(1085, 642), u(1050, 612), u(1000, 594), u(900, 586), u(806, 590), u(768, 610), u(752, 648), u(700, 652), u(664, 640)], [], [[650, 0.0280], [760, 0.0300], [1000, 0.0265], [1194, 0.0150]], 0.0150, A, [["pit", 690, 622, 16, 14, 0, 0.0030, 0.5]])
	var fore := grown(b, M, [u(740, 642), u(760, 600), u(800, 580), u(900, 574), u(1000, 582), u(1064, 612), u(1046, 634), u(960, 652), u(860, 664), u(790, 664), u(750, 654)], [], [[740, 0.0280], [850, 0.0295], [1064, 0.0230]], 0.0160, B); ribs(b, fore, 778, 1030, 13, 594, 650, -10, 0.0034, B2)
	grown(b, M, [u(1090, 552), u(1140, 520), u(1180, 494), u(1230, 469), u(1266, 474), u(1266, 556), u(1190, 562), u(1180, 584), u(1130, 572)], [], [[1090, 0.0180], [1180, 0.0225], [1266, 0.0240]], 0.0120, B, [["seam", [u(1236, 470), u(1232, 560)], 0.0030, 0.0024]]); var mu := M.at(u(1262, 515)); b.cyl(v(0, mu.y - 0.004, mu.x - 0.002), v(0, mu.y - 0.004, mu.x + 0.030), 0.0170, HOLE, 22, 0.0); b.hoop(v(0, mu.y - 0.004, mu.x - 0.001), Z, 0.0200, 0.0040, 0.0060, RIM, 24, 0.0014); b.hoop(v(0, mu.y - 0.004, mu.x - 0.0036), Z, 0.0172, 0.0018, 0.0016, G, 24, 0.0)
	for g: float in GG: b.wire([v(g * 0.0245, 0.0240, M.at(u(860, 0)).x), v(g * 0.0262, 0.0225, M.at(u(980, 0)).x), v(g * 0.0230, 0.0210, M.at(u(1110, 0)).x)], [0.0020, 0.0040, 0.0026], B, 8, 4)
	grown(b, M, [u(70, 521), u(104, 519), u(116, 560), u(106, 610), u(108, 690), u(94, 703), u(54, 690), u(66, 640), u(76, 580)], [], [[54, 0.0225]], 0.0110, B)
	hoop(b, M, [u(474, 612), u(490, 632), u(520, 640), u(552, 628), u(566, 604)], [0.0040, 0.0038, 0.0036, 0.0038, 0.0044], A, 10, 0.9); trigger(b, M, u(498, 588))
	for i in 5: horn(b, [M.p3(0, u(664 + i * 52, 456 + i * 3)), M.p3(0, u(640 + i * 52, 440 + i * 3)), M.p3(0, u(612 + i * 52, 438 + i * 3))], [0.0120, 0.0085, 0.0010], A2, 11, 1.2) # scales down its back
	var o := M.p3(0, u(690, 622)); var q: int = b.v.size(); b.ball_(o, 0.0150, CELL, 1.0, 18, 10); b.cyl(o - X * 0.0292, o + X * 0.0292, 0.0105, CELL, 16, 0.003); b.tag(q, 1); for g: float in GG: b.hoop(o + X * g * 0.0275, X, 0.0136, 0.0032, 0.0050, RIM, 20, 0.0012)
static func _sniper(b) -> void: # XL-9 Longtooth
	var M := Map.new([62, 0.385, 437, 0.105, 1595, -0.940, 200, 0.030, 1300, 1195])
	var bone := grown(b, M, [u(88, 194), u(148, 184), u(160, 222), u(200, 236), u(240, 234), u(310, 214), u(355, 195), u(410, 191), u(460, 169), u(520, 147), u(600, 139), u(740, 141), u(850, 157), u(1000, 171), Vector3(1112, 181, 0), u(1000, 194), u(860, 202), u(800, 210), u(900, 224), u(1040, 235), u(1060, 243), u(1180, 245), Vector3(1306, 253, 0), u(1180, 272), u(1080, 280), u(1015, 284), u(980, 264), u(880, 250), u(770, 250), u(712, 266), u(694, 300), u(700, 326), u(650, 338), u(608, 332), u(584, 312), u(590, 288), u(572, 268), u(520, 252), u(480, 244), u(420, 240), u(350, 242), u(300, 264), u(274, 297), u(290, 326), u(340, 348), u(388, 362), u(400, 386), u(438, 400), u(430, 416), u(395, 408), u(330, 375), u(250, 345), u(190, 336), u(130, 350), u(92, 362), u(106, 290), u(102, 220)], [],
		[[88, 0.0195], [230, 0.0170], [380, 0.0185], [500, 0.0260], [640, 0.0285], [800, 0.0250], [950, 0.0195], [1100, 0.0125], [1306, 0.0070]], 0.0185, A,
		[["pit", 632, 204, 102, 37, 4, 0.0085], ["seam", [u(172, 288), u(240, 234)], 0.0028, 0.0024], ["seam", [u(410, 194), u(470, 206), u(510, 224)], 0.0028, 0.0018], ["seam", [u(590, 290), u(640, 294), u(690, 286)], 0.0028, 0.0018], ["seam", [u(980, 240), u(1040, 238), u(1090, 250)], 0.0024, 0.0014], ["seam", [u(322, 209), u(338, 224), u(326, 250)], 0.0046, 0.0032], ["seam", [u(462, 168), u(452, 186), u(470, 206)], 0.0046, 0.0032], ["seam", [u(744, 142), u(764, 164), u(752, 196), u(772, 212)], 0.0046, 0.0032], ["seam", [u(560, 143), u(600, 154), u(690, 152), u(752, 160)], 0.0046, 0.0032]])
	eye(b, bone, 632, 204, 102, 37, 4, 0.0085)
	grown(b, M, [u(420, 226), u(500, 236), u(504, 272), u(488, 302), u(458, 332), u(446, 362), u(440, 406), u(388, 394), u(382, 364), u(408, 330), u(426, 290)], [], [[380, 0.0165], [500, 0.0175]], 0.0140, B); grown(b, M, [u(140, 192), u(165, 181), u(260, 175), u(340, 178), u(356, 194), u(312, 220), u(240, 240), u(200, 242), u(162, 230)], [], [[140, 0.0185], [260, 0.0205], [356, 0.0160]], 0.0140, B)
	grown(b, M, [u(66, 195), u(92, 193), u(108, 220), u(112, 290), u(100, 356), u(78, 362), u(58, 345), u(70, 290), u(74, 230)], [], [[60, 0.0215]], 0.0110, B); grown(b, M, [u(760, 178), u(960, 180), u(1100, 184), u(1120, 200), u(1100, 216), u(1045, 246), u(900, 236), u(760, 230)], [], [[760, 0.0165], [1120, 0.0115]], 0.0100, B)
	var fore := grown(b, M, [u(692, 268), u(760, 240), u(880, 240), u(980, 258), u(1006, 276), u(940, 294), u(840, 318), u(770, 333), u(700, 333), u(680, 302)], [], [[680, 0.0230], [800, 0.0240], [1006, 0.0140]], 0.0150, B); ribs(b, fore, 716, 930, 12, 262, 318, -12, 0.0030, B2)
	b.cyl(v(0, 0.030, M.at(u(760, 0)).x), v(0, 0.030, M.at(u(1420, 0)).x), 0.0104, TUBE, 18, 0.0014, 0.0092); for g: float in GG: b.wire([M.p3(g * 0.0125, u(800, 206)), M.p3(g * 0.0130, u(900, 212)), M.p3(g * 0.0105, u(1080, 206))], [0.0024, 0.0040, 0.0020], B2, 8, 4); for i in 3: b.ball_(v(0, 0.030, M.at(u(916 + i * 22, 0)).x), 0.0118, G, 1.0, 14, 7)
	grown(b, M, [u(1404, 200), u(1430, 184), u(1500, 172), Vector3(1595, 180, 0), u(1560, 191), u(1512, 194), u(1500, 201), u(1512, 209), u(1560, 211), Vector3(1595, 221, 0), u(1560, 230), u(1500, 236), u(1430, 220)], [], [[1404, 0.0125], [1500, 0.0150], [1595, 0.0070]], 0.0110, A); b.ball_(v(0, 0.030, M.at(u(1512, 0)).x), 0.0085, CELL, 1.0, 14, 8)
	hoop(b, M, [u(500, 252), u(502, 296), u(530, 307), u(562, 304), u(596, 288)], [0.0040, 0.0040, 0.0038, 0.0038, 0.0044], A, 10, 0.9); trigger(b, M, u(513, 252))
	var o := M.p3(0, u(648, 308)); var q: int = b.v.size(); b.cyl(o - X * 0.0282, o + X * 0.0282, 0.0135, CELL, 18, 0.004); b.tag(q, 1); for g: float in GG: b.hoop(o + X * g * 0.0255, X, 0.0168, 0.0034, 0.0056, RIM, 20, 0.0012)
	q = b.v.size(); horn(b, [v(0.0190, 0.050, M.at(u(470, 0)).x), v(0.0360, 0.046, M.at(u(462, 0)).x), v(0.0480, 0.032, M.at(u(448, 0)).x), v(0.0500, 0.016, M.at(u(436, 0)).x)], [0.0062, 0.0056, 0.0052, 0.0014], RIM, 10); b.tag(q, 2)
static func _lmg(b) -> void: # XH-24 Carapace
	var M := Map.new([70, 0.365, 450, 0.105, 1460, -0.650, 637, 0.030, 1500, 1195])
	var bone := grown(b, M, [u(98, 604), u(126, 603), u(140, 655), u(170, 690), u(215, 694), u(280, 662), u(350, 607), u(400, 598), u(470, 571), u(540, 565), u(600, 555), u(700, 553), u(752, 566), u(784, 572), u(800, 600), u(810, 640), u(806, 690), u(830, 700), u(820, 740), u(800, 778), u(772, 780), u(762, 700), u(742, 676), u(620, 674), u(604, 700), u(596, 742), u(576, 712), u(520, 700), u(440, 694), u(380, 688), u(300, 694), u(252, 724), u(252, 744), u(290, 768), u(380, 792), u(420, 824), u(460, 846), u(452, 860), u(390, 838), u(280, 792), u(200, 773), u(150, 775), u(110, 784), u(125, 690), u(112, 640)], [],
		[[98, 0.0200], [230, 0.0175], [380, 0.0200], [480, 0.0300], [600, 0.0350], [760, 0.0350], [830, 0.0320]], 0.0180, A,
		[["pit", 666, 620, 86, 24, 0, 0.0080, 0.28], ["seam", [u(384, 622), u(420, 642), u(510, 646), u(566, 680), u(584, 706)], 0.0034, 0.0026], ["seam", [u(470, 574), u(560, 590), u(588, 640), u(588, 700)], 0.0028, 0.0018], ["seam", [u(174, 716), u(240, 684)], 0.0028, 0.0022], ["pit", 790, 726, 14, 12, 0, 0.0030, 0.5], ["seam", [u(296, 650), u(318, 664), u(306, 692)], 0.0046, 0.0032], ["seam", [u(384, 601), u(398, 612), u(384, 622)], 0.0046, 0.0032], ["seam", [u(742, 564), u(758, 586), u(752, 640), u(744, 676)], 0.0046, 0.0032]])
	eye(b, bone, 666, 620, 86, 24, 0, 0.0060, G, 0.28, 0.0024); for g: float in GG: for i in 9: b.blk(M.p3(g * 0.0335, u(604 + i * 15.5, 620)), v(0.0040, 0.0250, 0.0050), RIM, 0.0010)
	var hood := grown(b, M, [u(782, 584), u(900, 592), u(1100, 590), u(1252, 594), Vector3(1282, 548, 0), u(1298, 590), u(1312, 604), u(1294, 640), u(1288, 690), Vector3(1290, 774, 0), u(1262, 742), u(1200, 744), u(1118, 758), u(1100, 706), u(960, 702), u(870, 704), u(810, 712), u(788, 680)], [], [[782, 0.0320], [1000, 0.0290], [1200, 0.0260], [1300, 0.0230]], 0.0150, A,
		[["seam", [u(800, 678), u(1000, 672), u(1248, 668)], 0.0044, 0.0050], ["pit", 918, 622, 27, 13, 58, 0.0070, 0.3], ["pit", 980, 622, 27, 13, 58, 0.0070, 0.3], ["pit", 1048, 622, 27, 13, 58, 0.0070, 0.3], ["pit", 1112, 622, 27, 13, 58, 0.0070, 0.3], ["pit", 1174, 622, 27, 13, 58, 0.0070, 0.3], ["seam", [u(818, 592), u(836, 630), u(818, 672)], 0.0026, 0.0016], ["seam", [u(1236, 600), u(1262, 640), u(1250, 690), u(1262, 738)], 0.0028, 0.0020]], 3.0)
	for x: float in [918, 980, 1048, 1112, 1174]: eye(b, hood, x, 622, 25, 11, 58, 0.0050, DIM, 0.3, 0.0013)
	grown(b, M, [u(130, 605), u(200, 599), u(354, 601), u(286, 664), u(212, 698), u(166, 694), u(138, 658)], [], [[130, 0.0180], [260, 0.0205], [354, 0.0170]], 0.0140, B); grown(b, M, [u(70, 605), u(99, 604), u(114, 640), u(126, 690), u(110, 778), u(84, 778), u(90, 690), u(78, 640)], [], [[70, 0.0225]], 0.0110, B); grown(b, M, [u(434, 680), u(516, 692), u(508, 742), u(474, 792), u(460, 852), u(402, 812), u(428, 762), u(436, 725)], [], [[400, 0.0170], [510, 0.0180]], 0.0140, B)
	var fore := grown(b, M, [u(824, 744), u(866, 698), u(960, 692), u(1100, 696), u(1110, 754), u(1040, 763), u(940, 774), u(850, 780), u(806, 776)], [], [[806, 0.0290], [1110, 0.0250]], 0.0150, B); ribs(b, fore, 868, 1080, 10, 722, 766, -8, 0.0032, B2)
	muzzle(b, 0.030, M.at(u(1200, 0)).x, -0.648, 0.0118, 3); b.cyl(M.p3(0, u(1200, 700)), M.p3(0, u(1378, 700)), 0.0074, TUBE, 14, 0.0012); for i in 3: b.ball_(M.p3(0, u(1322 + i * 22, 700)), 0.0094, RIM, 1.0, 12, 7)
	hoop(b, M, [u(512, 706), u(508, 748), u(538, 765), u(572, 754), u(588, 716)], [0.0040, 0.0040, 0.0038, 0.0038, 0.0044], A, 10, 0.9); trigger(b, M, u(538, 706))
	# the drum
	var q: int = b.v.size(); var a := M.p3(0, u(681, 768)); var hz: float = 80.0 / M.k(); var r: float = 0.0680; b.turn([[-hz, 0.0], [-hz, r * 0.80], [-hz * 0.82, r * 0.98], [hz * 0.82, r * 0.98], [hz, r * 0.80], [hz, 0.0]], Smith.mt("a8a296", 0.35, 0.42), b.along(a, a + Z), 34, 0.0030)
	for z: float in [-0.80, -0.62, 0.62, 0.80]: b.hoop(a + Z * hz * z, Z, r * 1.02, 0.004, 0.0050, RIM, 34, 0.0012)
	for i in 12: var t := i * TAU / 12; var d := v(cos(t), sin(t), 0); b.blk(a + d * r * 0.985, v(0.0060, 0.0100, hz * 1.14), Smith.mt("c8c2b4", 0.30, 0.38), 0.0022, v(0, 0, t)); b.ext(b.rect(0, 0, hz * 0.96, 0.0060, 0.002), -0.001, 0.0006, HOLE, 0.0, b.face(a + v(cos(t + 0.262), sin(t + 0.262), 0) * r * 0.985, v(cos(t + 0.262), sin(t + 0.262), 0), Z.cross(d)))
	b.tag(q, 1)
static func _smg(b) -> void: # XS-4 Stinger
	var M := Map.new([55, 0.325, 358, 0.070, 828, -0.380, 118, 0.026, 1400, 1100])
	var bone := grown(b, M, [u(90, 99), u(260, 99), u(330, 77), u(420, 53), u(480, 44), u(570, 45), u(700, 61), Vector3(784, 84, 0), u(776, 96), u(720, 106), u(692, 122), u(724, 146), Vector3(806, 182, 0), u(792, 192), u(740, 200), u(700, 204), u(650, 194), u(600, 200), u(560, 221), u(520, 263), u(480, 311), u(430, 343), u(390, 353), u(330, 343), u(260, 313), u(180, 263), u(104, 231), u(100, 210), u(108, 150), u(104, 120)], [[u(140, 200), u(166, 158), u(230, 140), u(330, 144), u(420, 152), u(482, 164), u(494, 200), u(490, 250), u(456, 300), u(400, 330), u(350, 323), u(300, 292), u(264, 276), u(200, 249), u(150, 223)]],
		[[90, 0.0170], [240, 0.0150], [340, 0.0190], [440, 0.0245], [560, 0.0255], [680, 0.0200], [806, 0.0110]], 0.0175, A, [["pit", 520, 112, 102, 37, 9, 0.0080], ["seam", [u(300, 132), u(400, 136), u(500, 164), u(600, 164), u(700, 172)], 0.0028, 0.0016], ["seam", [u(612, 128), u(690, 124)], 0.0030, 0.0022], ["seam", [u(186, 99), u(202, 118), u(190, 148)], 0.0046, 0.0032], ["seam", [u(334, 76), u(352, 104), u(330, 133)], 0.0046, 0.0032], ["seam", [u(470, 45), u(520, 62), u(610, 62), u(640, 54)], 0.0046, 0.0032]])
	eye(b, bone, 520, 112, 102, 37, 9, 0.0080)
	grown(b, M, [u(326, 136), u(420, 146), u(410, 190), u(402, 232), u(374, 270), u(366, 334), u(312, 306), u(314, 270), u(334, 230), u(342, 190)], [], [[312, 0.0165], [420, 0.0175]], 0.0135, B); grown(b, M, [u(108, 160), u(160, 134), u(240, 122), u(430, 134), u(500, 158), u(508, 200), u(500, 262), u(460, 314), u(400, 340), u(340, 330), u(262, 294), u(180, 254), u(118, 224)], [[u(150, 200), u(172, 164), u(230, 148), u(330, 152), u(420, 160), u(474, 170), u(484, 200), u(480, 248), u(450, 292), u(400, 320), u(350, 314), u(300, 282), u(264, 266), u(200, 241), u(158, 218)]], [[108, 0.0115], [500, 0.0125]], 0.0100, B)
	grown(b, M, [u(612, 186), u(700, 186), u(776, 180), u(724, 232), u(692, 270), u(652, 326), u(628, 330), u(610, 306), u(638, 262), u(660, 224)], [], [[610, 0.0150], [776, 0.0140]], 0.0130, B); grown(b, M, [u(55, 104), u(92, 101), u(112, 130), u(110, 190), u(104, 249), u(78, 257), u(58, 240), u(64, 180), u(56, 130)], [], [[55, 0.0185]], 0.0100, B); grown(b, M, [u(600, 100), u(720, 98), u(752, 118), u(740, 150), u(700, 150), u(600, 146)], [], [[600, 0.0150], [752, 0.0100]], 0.0100, B)
	muzzle(b, 0.026, M.at(u(640, 0)).x, -0.378, 0.0092, 3); hoop(b, M, [u(406, 196), u(414, 222), u(446, 234), u(476, 222), u(490, 196)], [0.0038, 0.0036, 0.0034, 0.0036, 0.0040], A, 10, 0.9); trigger(b, M, u(425, 160))
	grown(b, M, [u(690, 66), u(708, 54), Vector3(722, 34, 0), u(738, 46), u(752, 78), u(716, 80)], [], [[690, 0.0055]], 0.0055, A, [], 2.2, 0.0024)
	var o := M.p3(0, u(570, 176)); var q: int = b.v.size(); b.cyl(o - X * 0.0245, o + X * 0.0245, 0.0110, CELL, 16, 0.004); b.tag(q, 1); for g: float in GG: b.hoop(o + X * g * 0.0220, X, 0.0140, 0.0030, 0.0052, RIM, 18, 0.0012)
static func _handle(b, M: Map, bone: Array, flesh: Array) -> void:
	grown(b, M, flesh, [], [[0, 0.0145]], 0.0115, B, [], 2.4, 0.0028); grown(b, M, bone, [], [[0, 0.0158]], 0.0105, A, [], 2.4, 0.0028); var xs := flesh.map(func(q: Variant) -> float: return q.y); var low: float = xs.max(); var at: Vector2 = flesh.filter(func(q: Variant) -> bool: return q.y > low - 6.0)[0]
	var o := M.p3(0, at + u(-26, -8)); var q: int = b.v.size(); b.cyl(o + v(0, 0.022, -0.004), o + v(0, -0.010, 0.004), 0.0105, CELL, 14, 0.0024); b.hoop(o + v(0, -0.0065, 0.003), v(0, 1, -0.12), 0.0126, 0.0030, 0.0060, RIM, 18, 0.0012); b.tag(q, 1) # the cell, in the heel of the grip
static func _pistol(b) -> void: # XP-8 Talon
	var M := Map.new([962, 0.072, 1010, 0.052, 1465, -0.135, 110, 0.030, 2300, 2300]); var c := 0.0026
	grown(b, M, [u(1040, 92), u(1240, 92), u(1444, 104), u(1444, 166), u(1240, 168), u(1080, 150)], [], [[1040, 0.0140], [1240, 0.0172], [1444, 0.0168]], 0.0120, B, [], 2.6, c); var q: int = b.v.size()
	var bone := grown(b, M, [Vector3(956, 112, 0), u(1010, 88), u(1080, 65), u(1180, 49), u(1300, 49), u(1438, 62), u(1440, 122), u(1400, 118), u(1350, 118), u(1300, 114), u(1244, 116), u(1216, 138), u(1244, 150), u(1330, 160), u(1440, 157), u(1442, 178), u(1412, 208), u(1300, 215), u(1240, 223), u(1210, 251), u(1180, 257), u(1120, 241), u(1088, 216), u(1050, 190), u(1000, 146), u(966, 130)], [[u(1102, 200), u(1130, 176), u(1170, 170), u(1206, 184), u(1214, 206), u(1190, 236), u(1150, 242), u(1113, 228)]],
		[[956, 0.0100], [1040, 0.0160], [1160, 0.0200], [1300, 0.0195], [1440, 0.0180]], 0.0150, A, [["pit", 1150, 110, 92, 33, 5, 0.0055], ["pit", 1312, 128, 66, 27, 3, 0.0050], ["seam", [u(1040, 100), u(1090, 136), u(1160, 154), u(1240, 160)], 0.0022, 0.0012]], 2.5, c)
	eye(b, bone, 1150, 110, 92, 33, 5, 0.0050, ORB, 0.85, 0.0014); eye(b, bone, 1312, 128, 66, 27, 3, 0.0046, ORB, 0.85, 0.0012); for g: float in GG: b.ext(b.rect(0, 0, 0.034, 0.0050, 0.002), -0.001, 0.0010, G, 0.0003, b.face(M.p3(g * 0.0170, u(1398, 140)), X * g))
	_handle(b, M, [u(1010, 194), u(1058, 206), u(1084, 216), u(1040, 234), u(1008, 268), u(998, 310), u(1016, 343), Vector3(1062, 374, 0), u(1046, 386), u(990, 362), u(936, 332), u(940, 300), u(968, 260), u(996, 222)], [u(980, 136), u(1050, 180), u(1108, 214), u(1082, 250), u(1064, 300), u(1060, 366), u(1010, 352), u(980, 310), u(992, 262), u(1020, 230), u(1016, 200), u(1002, 170)])
	b.hoop(M.p3(0, u(1450, 110)), Z, 0.0135, 0.0050, 0.0110, RIM, 24, 0.0020); b.cyl(M.p3(0, u(1450, 110)), M.p3(0, u(1457, 110)), 0.0088, HOLE, 16, 0.0); b.hoop(M.p3(0, u(1464, 110)), Z, 0.0092, 0.0014, 0.0016, G, 20, 0.0); trigger(b, M, u(1138, 172), 0.022)
static func _magnum(b) -> void: # XM-12 Gorgon
	var M := Map.new([72, 0.083, 110, 0.064, 712, -0.235, 140, 0.033, 2000, 1900]); var c := 0.0030
	grown(b, M, [u(350, 100), u(430, 112), u(560, 128), u(670, 118), u(704, 100), u(712, 140), u(704, 182), u(660, 194), u(560, 206), u(450, 224), u(424, 262), u(384, 290), u(344, 332), Vector3(320, 354, 0), u(316, 330), u(338, 270), u(328, 250), u(348, 215), u(338, 180)], [], [[316, 0.0100], [380, 0.0180], [500, 0.0215], [712, 0.0195]], 0.0140, B, [["seam", [u(360, 200), u(400, 220), u(424, 262)], 0.0026, 0.0018]], 2.5, c)
	var bone := grown(b, M, [Vector3(68, 127, 0), u(130, 99), u(230, 61), u(322, 55), u(352, 80), u(404, 112), u(392, 150), u(362, 166), u(344, 186), u(360, 216), u(346, 242), u(310, 264), u(270, 264), u(230, 246), u(226, 208), u(180, 187), u(130, 160), u(80, 142)], [[u(242, 206), u(270, 196), u(302, 197), u(328, 212), u(321, 240), u(285, 253), u(249, 238)]], [[68, 0.0090], [160, 0.0180], [300, 0.0225], [404, 0.0200]], 0.0160, A, [["pit", 312, 130, 98, 31, 6, 0.0060]], 2.5, c); eye(b, bone, 312, 130, 98, 31, 6, 0.0055, ORB, 0.85, 0.0015)
	grown(b, M, [u(560, 52), Vector3(560, 46, 0), u(640, 48), u(692, 70), u(688, 128), u(666, 160), u(622, 166), u(576, 144), u(560, 110)], [], [[560, 0.0200], [640, 0.0220], [692, 0.0185]], 0.0110, A, [], 2.6, c)
	grown(b, M, [u(440, 60), Vector3(440, 34, 0), u(560, 42), u(600, 92), Vector3(634, 128, 0), u(600, 158), u(566, 148), u(530, 128), u(470, 110)], [], [[440, 0.0200], [560, 0.0245], [634, 0.0215]], 0.0110, A2, [], 2.6, c)
	grown(b, M, [Vector3(308, 33, 0), u(400, 30), u(462, 34), u(500, 72), Vector3(544, 112, 0), u(530, 134), u(420, 133), u(368, 94)], [], [[308, 0.0150], [420, 0.0250], [544, 0.0265]], 0.0120, A, [["seam", [u(400, 60), u(440, 84), u(490, 96)], 0.0026, 0.0010]], 2.6, c)
	grown(b, M, [u(600, 198), u(700, 190), u(698, 214), u(662, 255), Vector3(614, 284, 0), u(580, 268), u(566, 240)], [], [[566, 0.0195], [698, 0.0170]], 0.0110, A, [], 2.6, c)
	grown(b, M, [u(500, 206), u(604, 193), Vector3(610, 214, 0), u(590, 250), Vector3(556, 286, 0), u(520, 272), u(490, 250)], [], [[490, 0.0205], [610, 0.0215]], 0.0110, A2, [], 2.6, c)
	grown(b, M, [u(440, 212), u(510, 202), Vector3(520, 224, 0), u(500, 262), Vector3(462, 290, 0), u(440, 282), Vector3(406, 294, 0), u(430, 250)], [], [[406, 0.0185], [520, 0.0230]], 0.0110, A, [], 2.6, c)
	for g: float in GG: for i in 4: b.ext(almond(0.0062, 0.0030, 0.5, 16), -0.002, 0.0030, ORB, 0.0014, b.face(M.p3(g * 0.0212, u(426 + i * 30, 163 + i * 2)), X * g, v(0, 0.2, 1))); b.hoop(M.p3(g * 0.0206, u(426 + i * 30, 163 + i * 2)), X, 0.0074, 0.0016, 0.0024, RIM, 14, 0.0006)
	_handle(b, M, [u(138, 188), u(158, 204), u(160, 214), u(152, 242), u(116, 272), u(108, 320), u(126, 354), Vector3(180, 390, 0), u(165, 402), u(110, 381), u(46, 345), u(58, 300), u(98, 250), u(136, 218)], [u(122, 156), u(232, 196), u(236, 246), u(204, 264), u(184, 300), u(174, 340), u(176, 382), u(118, 362), u(92, 320), u(104, 266), u(144, 236), u(150, 206)])
	b.hoop(M.p3(0, u(694, 140)), Z, 0.0190, 0.0070, 0.0130, RIM, 26, 0.0024); b.cyl(M.p3(0, u(690, 140)), M.p3(0, u(700, 140)), 0.0122, HOLE, 18, 0.0); b.hoop(M.p3(0, u(708, 140)), Z, 0.0130, 0.0018, 0.0020, G, 24, 0.0); trigger(b, M, u(262, 196), 0.024)
	for i in 3: horn(b, [M.p3(0, u(178 + i * 34, 86 - i * 10)), M.p3(0, u(156 + i * 34, 74 - i * 10)), M.p3(0, u(132 + i * 34, 70 - i * 10)), M.p3(0, u(104 + i * 34, 60 - i * 11))], [0.0110, 0.0084, 0.0052, 0.0004], A, 12, 1.0) # three spines, swept back
static func _machpistol(b) -> void: # XT-8A Chitter
	var M := Map.new([848, 0.072, 888, 0.052, 1370, -0.190, 118, 0.030, 2000, 2200]); var c := 0.0026
	grown(b, M, [u(960, 90), u(1290, 90), u(1306, 150), u(1290, 190), u(1100, 190), u(980, 160)], [], [[960, 0.0140], [1306, 0.0165]], 0.0115, B, [], 2.6, c)
	var bone := grown(b, M, [Vector3(842, 118, 0), u(900, 87), u(980, 65), u(1100, 61), u(1308, 66), u(1308, 110), u(1290, 126), u(1210, 130), u(1180, 150), u(1212, 141), u(1290, 139), u(1318, 170), u(1302, 198), Vector3(1282, 262, 0), u(1262, 214), u(1200, 209), u(1120, 209), u(1082, 220), u(1060, 249), u(1030, 255), u(990, 238), u(984, 207), u(940, 182), u(890, 148), u(850, 133)], [[u(995, 210), u(1010, 195), u(1060, 193), u(1076, 206), u(1061, 235), u(1030, 243), u(1001, 231)]],
		[[842, 0.0095], [930, 0.0165], [1040, 0.0200], [1200, 0.0190], [1318, 0.0165]], 0.0150, A, [["pit", 1036, 118, 86, 31, 9, 0.0055], ["seam", [u(1100, 64), u(1150, 116), u(1180, 150), u(1140, 172), u(1080, 184)], 0.0028, 0.0024]], 2.5, c); eye(b, bone, 1036, 118, 86, 31, 9, 0.0050, ORB, 0.85, 0.0014)
	grown(b, M, [u(896, 144), u(914, 178), u(926, 214), u(888, 262), u(874, 310), u(898, 343), Vector3(940, 370, 0), u(926, 384), u(880, 364), u(828, 330), u(830, 300), u(858, 250), u(898, 210)], [], [[828, 0.0158]], 0.0105, A, [], 2.4, 0.0028); grown(b, M, [u(894, 146), u(960, 186), u(996, 212), u(974, 242), u(948, 282), u(938, 330), u(938, 370), u(884, 350), u(856, 310), u(872, 258), u(912, 212), u(904, 176)], [], [[850, 0.0145]], 0.0115, B, [], 2.4, 0.0028)
	b.cyl(M.p3(0, u(1290, 118)), M.p3(0, u(1366, 118)), 0.0090, RIM, 18, 0.0014); for i in 3: b.hoop(M.p3(0, u(1326 + i * 14, 118)), Z, 0.0102, 0.002, 0.0036, TUBE, 18, 0.0008)
	b.cyl(M.p3(0, u(1366, 118)), M.p3(0, u(1370.4, 118)), 0.0058, HOLE, 14, 0.0); b.hoop(M.p3(0, u(1370, 118)), Z, 0.0080, 0.0014, 0.0014, G, 18, 0.0); trigger(b, M, u(1013, 193), 0.022)
	var q: int = b.v.size(); var P := [u(1140, 200), u(1216, 200), u(1214, 240), u(1204, 276), u(1168, 352), u(1106, 414), u(1054, 366), u(1098, 332), u(1130, 280), u(1138, 240)]; grown(b, M, P, [], [[1050, 0.0118]], 0.0060, Smith.mt("6a6872", 0.50, 0.42), [["seam", [u(1160, 214), u(1152, 284), u(1120, 344), u(1078, 384)], 0.0026, 0.0024], ["seam", [u(1178, 214), u(1172, 288), u(1138, 354), u(1092, 398)], 0.0026, 0.0024], ["seam", [u(1196, 214), u(1190, 284), u(1160, 344), u(1120, 392)], 0.0026, 0.0024]], 3.2, 0.0026); b.tag(q, 1)
