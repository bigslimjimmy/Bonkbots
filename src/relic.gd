class_name Relic
## What stood here before the sport came. Cast-concrete giants, angular viaducts, broken decks with their steel showing and
## lattice footbridges; and what nobody remembers building: tendrils, fin towers, saucers and slim bridges.
## Heavy shapes are listed once, as outlines with a thickness, and both `solid` and `draw` read that list, so what you see is what you hit.

const KINDS := ["horn", "monolith", "haunch", "ledge", "gate", "truss", "tendril", "flare", "fin", "saucer", "slim", "rope", "root"]
const OLD := Vector2(23, 0.0); const SHELL := Vector2(24, 0.0); const PANEL := Vector2(25, 0.0); const MOSS := Vector2(26, 0.0); const RUST := Kit.RUST; const STEEL := Kit.STEEL; const DECK := Kit.DECK; const BARK := Kit.BARK; const LIT := Kit.LIT
const I := Transform3D.IDENTITY
const TURN := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3.ZERO)   # an outline drawn in (z, y), its thickness running towards -x
const FLAT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO)   # an outline drawn in plan (x, -z), its thickness running up

static func has(what: String) -> bool: return what.get_slice("_", 0) in KINDS
static func num(what: String, i: int, or_ := 0) -> int: return int(what.get_slice("_", i)) if what.get_slice_count("_") > i else or_

# ---------------------------------------------------------------- tools

static func _ccw(P: Array) -> Array:
	var s := 0.0; for i in P.size(): s += (P[i] as Vector2).cross(P[(i + 1) % P.size()])
	if s >= 0.0: return P
	var o := P.duplicate(); o.reverse(); return o

## An outline given thickness from z0 to z1, its front and back edges chamfered. The outline may have hollow corners.
static func prism(b: Parts.Builder, outline: Array, z0: float, z1: float, col: Color, m := OLD, xf := I, bev := 0.12) -> void:
	var P := _ccw(outline); var n := P.size(); var Q := []; bev = minf(bev, (z1 - z0) * 0.3)
	for i in n:
		var p: Vector2 = P[i]; var a := (p - (P[(i + n - 1) % n] as Vector2)).normalized(); var c := ((P[(i + 1) % n] as Vector2) - p).normalized(); var na := Vector2(-a.y, a.x); var nc := Vector2(-c.y, c.x); var h := (na + nc).normalized(); Q.append(p + h * bev / maxf(0.35, h.dot(na)))
	var T := Geometry2D.triangulate_polygon(PackedVector2Array(Q))
	for i in range(0, T.size(), 3):
		var a: Vector2 = Q[T[i]]; var c: Vector2 = Q[T[i + 1]]; var d: Vector2 = Q[T[i + 2]]
		for s: Array in [[z1, -1.0], [z0, 1.0]]: b.tri(Vector3(a.x, a.y, s[0]), Vector3(c.x, c.y, s[0]), Vector3(d.x, d.y, s[0]), Vector3(a.x, a.y, float(s[0]) + float(s[1])), xf, col, m)
	for i in n:
		var p: Vector2 = P[i]; var q: Vector2 = P[(i + 1) % n]; var d := q - p; if d.length() < 0.001: continue
		var out := Vector3(d.y, -d.x, 0).normalized(); var mid := Vector3((p.x + q.x) * 0.5, (p.y + q.y) * 0.5, 0); var pi: Vector2 = Q[i]; var qi: Vector2 = Q[(i + 1) % n]
		Built.quad(b, Vector3(p.x, p.y, z0 + bev), Vector3(q.x, q.y, z0 + bev), Vector3(q.x, q.y, z1 - bev), Vector3(p.x, p.y, z1 - bev), mid + Vector3(0, 0, (z0 + z1) * 0.5) - out, col, m, xf)
		if bev > 0.0:
			for s: Array in [[z1, -1.0], [z0, 1.0]]: var zz: float = s[0]; var zb: float = zz + float(s[1]) * bev; Built.quad(b, Vector3(p.x, p.y, zb), Vector3(q.x, q.y, zb), Vector3(qi.x, qi.y, zz), Vector3(pi.x, pi.y, zz), mid + Vector3(0, 0, zz) - out + Vector3(0, 0, float(s[1])), col, m, xf)

static func bar(x0: float, x1: float, y0: float, y1: float) -> Array: return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]

## parts: [outline, from, to, frame, brightness]
static func _solid_parts(rec: Dictionary, L: Array) -> void:
	for e: Array in L:
		var P := []; for q: Vector2 in e[0]: for z: float in [e[1], e[2]]: P.append((e[3] as Transform3D) * Vector3(q.x, q.y, z))
		Wild._hull(rec, P)
static func _draw_parts(k: Kit, L: Array, col: Color, m := OLD, bev := 0.14) -> void:
	for e: Array in L: prism(k.base, e[0], e[1], e[2], k.vary(k.shade(col, e[4] if e.size() > 4 else 1.0), 0.05), m, e[3], bev)

## Reinforcing steel left standing out of a break: bent whichever way the fall took it.
static func rebar(k: Kit, at: Vector3, out: Vector3, n: int, wide: Vector3, length := 1.6, root := 1.0) -> void:
	for i in n:
		var p := at + wide * ((i + 0.5) / n - 0.5 + k.rng.randf_range(-0.2, 0.2) / n); var L := length * k.rng.randf_range(0.5, 1.2); var bend := Vector3(k.rng.randfn() * 0.35, -k.rng.randf_range(-0.15, 0.75), k.rng.randfn() * 0.35) * L
		k.base.sweep([p - out * root, p + out * L * 0.45, p + out * L * 0.8 + bend * 0.45, p + out * L * 0.95 + bend], 0.035, k.vary(Parts.solid("8a4a2c"), 0.25), RUST, I, 4, 2)

## A place where the face has come off and the mesh of steel behind it shows. Local frame: z is out of the wall, the hole is w by h.
static func grid(k: Kit, f: Transform3D, w: float, h: float) -> void:
	var b := k.base; var n := 11; var R := []; var dark := Parts.solid("2a2624")
	for i in n: var a := i * TAU / n; var r := k.rng.randf_range(0.74, 1.08); R.append(Vector2(cos(a) * w * 0.5 * r, sin(a) * h * 0.5 * r))
	for i in n: var p: Vector2 = R[i]; var q: Vector2 = R[(i + 1) % n]; b.tri(Vector3(0, 0, 0.02), Vector3(p.x, p.y, 0.02), Vector3(q.x, q.y, 0.02), Vector3(0, 0, -1), f, dark, OLD); var p2 := p * 1.10; var q2 := q * 1.10; Built.quad(b, Vector3(p.x, p.y, 0.03), Vector3(q.x, q.y, 0.03), Vector3(q2.x, q2.y, 0.10), Vector3(p2.x, p2.y, 0.10), Vector3(p.x, p.y, -3.0), k.vary(Parts.solid("8d8274"), 0.12), OLD, f)
	var rust := Parts.solid("96502c"); var x := -w * 0.5
	while x < w * 0.5: x += 0.42; var y := h * 0.5 * sqrt(maxf(0.0, 1.0 - pow(x / (w * 0.5), 2.0))) * 0.98; if y > 0.2: Built.strut(b, Vector3(x, -y, 0.09), Vector3(x + k.rng.randf_range(-0.05, 0.05), y, 0.09 + k.rng.randf_range(0.0, 0.12)), 0.05, k.vary(rust, 0.2), RUST, f)
	var yy := -h * 0.5
	while yy < h * 0.5: yy += 0.46; var xx := w * 0.5 * sqrt(maxf(0.0, 1.0 - pow(yy / (h * 0.5), 2.0))) * 0.98; if xx > 0.2: Built.strut(b, Vector3(-xx, yy, 0.12), Vector3(xx, yy + k.rng.randf_range(-0.05, 0.05), 0.12), 0.05, k.vary(rust, 0.2), RUST, f)

## Growth spilling over an edge from p to q, down a face that looks towards `out`: a ragged fringe that still reads from a long way off.
static func drape(k: Kit, p: Vector3, q: Vector3, out: Vector3, deep: float, much := 0.75) -> void:
	if k.leafy <= 0.0: return
	var L := p.distance_to(q); var n := maxi(4, int(L / 0.24)); var green := k.moss_tone(); var D := []; var ph := k.rng.randf() * 9.0; var ph2 := k.rng.randf() * 9.0
	for i in n + 1: var s := i * L / n; var on := 0.5 + 0.30 * sin(s * 0.9 + ph) + 0.24 * sin(s * 2.3 + ph2) + 0.12 * sin(s * 5.9 + ph); D.append(clampf((on - (1.0 - much)) / much, 0.0, 1.0) * deep * k.rng.randf_range(0.30, 1.0) * smoothstep(0.0, 0.8, minf(s, L - s)))
	for i in n:
		if D[i] + D[i + 1] < 0.12: continue
		var a := p.lerp(q, i / float(n)); var c := p.lerp(q, (i + 1) / float(n)); var u := Vector3.UP * (0.045 + fmod(ph, 1.0) * 0.02); var o := out * (0.065 + fmod(ph2, 1.0) * 0.02); var col := k.vary(green, 0.30); var mid := a - out * 9.0
		for back: Vector3 in [mid, a + out * 9.0]: # it hangs free below most edges, so it has two sides
			k.base.tri(a + o + u, c + o + u, a + o * 0.6 - Vector3.UP * float(D[i]), back, I, col, MOSS); k.base.tri(c + o + u, c + o * 0.6 - Vector3.UP * float(D[i + 1]), a + o * 0.6 - Vector3.UP * float(D[i]), back, I, col, MOSS)
		Built.quad(k.base, a + o + u, c + o + u, c - out * k.rng.randf_range(0.2, 0.7) + u, a - out * k.rng.randf_range(0.2, 0.7) + u, a - Vector3.UP * 9.0, col, MOSS)
	for i in int(L * 0.7 * much): Wild.creeper(k, p.lerp(q, k.rng.randf()) + Vector3.UP * 0.05, k.rng.randf_range(0.5, 1.0) * deep * 1.5, out, k.rng.randf_range(0.5, 0.9))
	for i in int(L * 0.8 * much): k.grow(12, p.lerp(q, k.rng.randf()) - out * k.rng.randf_range(0.1, 0.5) + Vector3.UP * 0.30, 0.9, 0.75, Basis(Vector3.UP, k.rng.randf() * TAU), 0.85)

# ---------------------------------------------------------------- cast concrete

## A tower: two piers with a slit wall between them, a passage through its foot, buttresses, and heads that lean out over the drop.
## monolith_<height in metres>_<variant>
static func _mono(what: String) -> Array:
	var H := float(num(what, 1, 40)); var v := num(what, 2); var L := []; var hl := H; var hr: float = H * [0.84, 0.70, 0.93][v % 3]; var m := H * 0.55
	L.append([bar(-8.6, 8.6, -5.0, 0.3), -6.4, 6.4, I, 0.86])
	for s: float in [-1.0, 1.0]:
		var h: float = hl if s < 0.0 else hr; var lo := minf(m, h * 0.62)
		L.append([bar(minf(s * 3.0, s * 7.2), maxf(s * 3.0, s * 7.2), -5.0, lo), -5.2, 5.2, I, 1.0]); L.append([bar(minf(s * 2.9, s * 6.4), maxf(s * 2.9, s * 6.4), lo - 0.5, h), -4.5, 4.5, I, 1.04])
		L.append([[Vector2(s * 7.1, -5.0), Vector2(s * 12.6, -5.0), Vector2(s * 12.6, 0.8), Vector2(s * 11.6, 2.2), Vector2(s * 7.1, H * 0.36)], 2.4, 4.4, I, 0.94])
		if v != 1 or s < 0.0: L.append([[Vector2(s * 7.1, -5.0), Vector2(s * 11.4, -5.0), Vector2(s * 11.4, 0.6), Vector2(s * 10.6, 1.8), Vector2(s * 7.1, H * 0.28)], -4.4, -2.4, I, 0.94])
	L.append([bar(-3.1, 3.1, 6.6, H * 0.94 if v != 1 else hr * 0.96), -3.6, 2.2, I, 0.80])
	L.append([[Vector2(2.0, 6.2), Vector2(5.0, 6.2), Vector2(6.3, 7.5), Vector2(6.3, 9.6), Vector2(2.0, 9.6)], -3.6, 3.6, TURN, 1.02])   # lintel over the passage
	L.append([[Vector2(4.4, hl - 11.5), Vector2(8.4, hl - 7.6), Vector2(8.4, hl - 1.6), Vector2(4.4, hl - 1.6)], 1.8, 6.8, TURN, 1.06])   # the head: TURN sends +thickness to -x
	L.append([[Vector2(-7.1, m * 0.80), Vector2(-10.8, m * 0.80 + 3.4), Vector2(-10.8, m * 0.80 + 7.4), Vector2(-7.1, m * 0.80 + 7.4)], -3.0, 3.0, I, 1.0])
	L.append([[Vector2(-4.4, hr - 9.0), Vector2(-7.6, hr - 6.0), Vector2(-7.6, hr - 2.2), Vector2(-4.4, hr - 2.2)], -6.2, -2.2, TURN, 1.02])
	return L

static func _monolith(k: Kit, what: String) -> void:
	var b := k.base; var H := float(num(what, 1, 40)); var v := num(what, 2); var c := concrete(k); var L := _mono(what); var hl := H; var hr: float = H * [0.84, 0.70, 0.93][v % 3]; var m := H * 0.55
	_draw_parts(k, L, c, OLD, 0.20)
	var top: float = (H * 0.94 if v != 1 else hr * 0.96); var y := 9.8; var dark := Parts.solid("1d1c1c")
	for i in 5: prism(b, bar(-2.72 + i * 1.24, -2.24 + i * 1.24, 9.2, top - 1.2 - (i % 2) * 1.6), 2.1, 3.9, k.vary(c, 0.06), OLD, I, 0.08)   # fins, dark between
	for i in 4: Built.quad(b, Vector3(-2.24 + i * 1.24, 9.6, 2.24), Vector3(-1.48 + i * 1.24, 9.6, 2.24), Vector3(-1.48 + i * 1.24, top - 2.4, 2.24), Vector3(-2.24 + i * 1.24, top - 2.4, 2.24), Vector3(0, 20, 0), dark, OLD)
	while y < top - 4.0: # floors showing behind the slits, a light still on here and there
		y += 3.4; for i in 4: Built.cube(b, I, Vector3(-1.86 + i * 1.24, y, 2.4), Vector3(0.76, 0.34, 0.5), k.shade(c, 0.7), OLD)
		if k.rng.randf() < 0.22 and y + 2.6 < top: Built.cube(b, I, Vector3(-1.86 + (k.rng.randi() % 4) * 1.24, y + 1.5, 2.27), Vector3(0.5, 1.4, 0.08), k.shade(k.lit, 0.5), LIT)
	for s: float in [-1.0, 1.0]: # casting ribs up the outer faces, and slots
		var h: float = hl if s < 0.0 else hr
		for q in 3: Built.cube(b, I, Vector3(s * 7.22, m * 0.30, -3.2 + q * 3.2 + 0.8), Vector3(0.26, m * 0.52, 0.5), k.vary(c, 0.08), OLD)
		for q in 2: Built.cube(b, I, Vector3(s * (3.9 + q * 1.4), lerpf(m, h, 0.5), 4.5), Vector3(0.34, (h - m) * 0.62, 0.10), dark, OLD); Built.cube(b, I, Vector3(s * (4.2 + q * 1.6), m * 0.55, 5.2), Vector3(0.42, m * 0.46, 0.10), dark, OLD)
		Built.cube(b, I, Vector3(s * 5.05, m + 0.2, 0), Vector3(4.6, 0.5, 11.2), k.vary(k.shade(c, 1.05), 0.05), OLD)
	# broken head of the right pier
	for q in 5: var x0 := 2.9 + q * 0.7; var up := k.rng.randf_range(0.3, 2.6) * (1.0 if v != 1 else 1.8); prism(b, [Vector2(x0, hr - 0.4), Vector2(x0 + 0.72, hr - 0.4), Vector2(x0 + 0.72, hr + up * k.rng.randf_range(0.2, 0.9)), Vector2(x0 + 0.2, hr + up)], -4.4 + k.rng.randf_range(0.0, 3.0), 4.4 - k.rng.randf_range(0.0, 4.0), k.vary(c, 0.08), OLD, I, 0.08)
	rebar(k, Vector3(4.7, hr + 0.6, 1.0), Vector3.UP, 9, Vector3(3.2, 0, 2.4), 2.6)
	grid(k, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(7.21, minf(H * 0.44, minf(m, hr * 0.62) - 3.4), -1.2)), 4.4, 5.6); grid(k, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-6.41, H * 0.80, 1.0)), 3.4, 4.6)
	if v != 2: grid(k, Transform3D(Basis(Vector3.UP, PI), Vector3(-1.0 if v else 1.0, H * 0.5, -3.61)), 3.6, 5.0)
	for q in 4: k.bx(b, I, Vector3(-7.0 + q * 4.6, 0.42, 5.9), Vector3(4.4, 0.24, 1.2), k.vary(c, 0.08), OLD, 0.06)
	# the passage
	for q in 3: k.bx(b, I, Vector3(0, 6.35, -3.6 + q * 3.2), Vector3(6.2, 0.6, 0.7), k.shade(c, 0.85), OLD, 0.06)
	for s: float in [-1.0, 1.0]: Built.cube(b, I, Vector3(s * 2.96, 2.9, 1.5), Vector3(0.12, 0.10, 6.0), k.lit, LIT)
	k.lamps.append([Vector3(0, 4.6, 1.0), 0.8])
	# growth on every ledge
	drape(k, Vector3(-6.8, hl - 1.6, 8.4), Vector3(-1.8, hl - 1.6, 8.4), Vector3.BACK, 4.2); drape(k, Vector3(-3.6, 9.6, 6.3), Vector3(3.6, 9.6, 6.3), Vector3.BACK, 2.6); drape(k, Vector3(-10.8, m * 0.80 + 7.4, -3.0), Vector3(-10.8, m * 0.80 + 7.4, 3.0), Vector3.LEFT, 4.4)
	drape(k, Vector3(2.2, hr - 2.2, -7.6), Vector3(6.2, hr - 2.2, -7.6), Vector3.FORWARD, 3.4); drape(k, Vector3(6.4, hr, -4.4), Vector3(6.4, hr, 4.4), Vector3.RIGHT, 6.0, 0.6); drape(k, Vector3(-6.4, hl, -4.4), Vector3(-6.4, hl, 4.4), Vector3.LEFT, 5.0, 0.5)
	for s: float in [-1.0, 1.0]:
		drape(k, Vector3(s * 3.0, m + 0.45, 5.6), Vector3(s * 7.3, m + 0.45, 5.6), Vector3.BACK, 4.6, 0.7); drape(k, Vector3(s * 7.35, m + 0.45, -5.5), Vector3(s * 7.35, m + 0.45, 5.5), Vector3.RIGHT * s, 5.0, 0.65); drape(k, Vector3(s * 3.0, m + 0.45, -5.6), Vector3(s * 7.3, m + 0.45, -5.6), Vector3.FORWARD, 4.6, 0.7)
	k.far.v = PackedVector3Array()

static func concrete(k: Kit) -> Color: return Parts.solid(k.cast)

## The deck of an angular viaduct. haunch_<spans>_<span>_<height>, in decimetres, like an aqueduct.
static func _kerbs(B: Dictionary) -> Array: # what is left of the barrier: [from, to] on each side
	var o := [[], []]; var i := 0
	for e: Array in Built.rails(B):
		var x: float = e[0]
		while x < float(e[1]) - 0.4:
			var w := minf(2.9, float(e[1]) - x)
			for s in 2: if (i * 7 + s * 5) % 11 > 2: o[s].append([x + 0.04, x + w - 0.04])
			i += 1; x += w
	return o

static func _haunch_parts(B: Dictionary) -> Array:
	var L := []; var N: int = B.n; var S: float = B.s; var pw: float = B.pw; var H: float = B.h; var deep := -H - 4.4; var run := minf(S * 0.30, 3.6); var ys := -1.0 - run * 1.05
	L.append([[Vector2(-3.25, -0.08), Vector2(-3.25, -0.55), Vector2(-2.5, -1.15), Vector2(2.5, -1.15), Vector2(3.25, -0.55), Vector2(3.25, -0.08)], -B.len * 0.5, B.len * 0.5, TURN, 1.04])
	for q in N + 1:
		var x: float = (q - N * 0.5) * S; var a := x - pw * 0.5; var c := x + pw * 0.5
		if q == 0: a = -B.len * 0.5
		if q == N: c = B.len * 0.5
		L.append([bar(a, c, deep, -1.0), -2.35, 2.35, I, 0.94])
		if q > 0: L.append([[Vector2(a + 0.02, ys), Vector2(a + 0.02, -1.0), Vector2(a - run, -1.0)], -2.1, 2.1, I, 0.98])
		if q < N: L.append([[Vector2(c - 0.02, ys), Vector2(c + run, -1.0), Vector2(c - 0.02, -1.0)], -2.1, 2.1, I, 0.98])
	return L

static func _haunch(k: Kit, B: Dictionary) -> void:
	var b := k.base; var c := concrete(k); var S: float = B.s; var N: int = B.n; var L: float = B.len; _draw_parts(k, _haunch_parts(B), c, OLD, 0.10)
	for q in N + 1: # piers: a rib down each face, a plinth, and a block that throws the load outwards
		if q == 0 or q == N: continue
		var x: float = (q - N * 0.5) * S
		for s: float in [-1.0, 1.0]: prism(b, [Vector2(2.3 * s, -1.0), Vector2(3.0 * s, -1.4), Vector2(2.9 * s, -float(B.h) - 3.0), Vector2(2.3 * s, -float(B.h) - 3.0)], -x - 0.45, -x + 0.45, k.vary(c, 0.05), OLD, TURN, 0.08)
		k.bx(b, I, Vector3(x, -float(B.h) - 1.0, 0), Vector3(float(B.pw) + 1.1, 3.4, 6.0), k.shade(c, 0.86), OLD, 0.22)
		drape(k, Vector3(x - float(B.pw) * 0.5 - 0.6, -float(B.h) + 0.7, 3.0), Vector3(x + float(B.pw) * 0.5 + 0.6, -float(B.h) + 0.7, 3.0), Vector3.BACK, 1.2)
	var x := -L * 0.5
	while x < L * 0.5 - 0.3: # cracked paving, heaved a little
		var w := minf(k.rng.randf_range(1.3, 2.4), L * 0.5 - x); var z := -3.15
		while z < 3.1:
			var d := minf(k.rng.randf_range(1.1, 2.3), 3.15 - z)
			if 3.15 - z - d < 0.5: d = 3.15 - z
			b.plate(0, 0, w - 0.05, d - 0.05, k.rng.randf_range(0.02, 0.07), 0.03, k.vary(c, 0.12), OLD, Transform3D(Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.UP, k.rng.randf_range(-0.010, 0.010)), Vector3(x + w * 0.5, -0.078, z + d * 0.5))); z += d
		x += w
	var K := _kerbs(B)
	for s in 2:
		var zz := -2.95 if s == 0 else 2.95; var out := Vector3(0, 0, signf(zz)); var last := -L * 0.5
		for e: Array in K[s]:
			prism(b, [Vector2(e[0], -0.1), Vector2(e[1], -0.1), Vector2(e[1], 0.78 - (0.22 if k.rng.randf() < 0.3 else 0.0)), Vector2(float(e[1]) - 0.3, 0.92), Vector2(e[0], 0.92)], zz - 0.19, zz + 0.19, k.vary(c, 0.09), OLD, I, 0.05)
			if float(e[0]) - last > 0.5: rebar(k, Vector3((last + float(e[0])) * 0.5, 0.0, zz), Vector3.UP, 4, Vector3(minf(2.2, float(e[0]) - last), 0, 0), 0.9, 0.4)
			last = e[1]
		for q in int(L / 7.0): var a := k.rng.randf_range(-L * 0.5, L * 0.5 - 4.0); drape(k, Vector3(a, -0.05, signf(zz) * 3.25), Vector3(a + k.rng.randf_range(2.0, 4.0), -0.05, signf(zz) * 3.25), out, k.rng.randf_range(0.8, 2.4))
	for s: float in [-1.0, 1.0]: k.base.sweep([Vector3(-L * 0.5, -0.75, s * 3.12), Vector3(0, -0.80, s * 3.14), Vector3(L * 0.5, -0.75, s * 3.12)], 0.09, Parts.solid("7a4630"), RUST, I, 6, 6)

## A deck that lost its far half: it hangs out over nothing on one splayed leg, steel trailing from the break. A fallen slab makes the way up.
const EDGE := [Vector2(-6.0, -3.6), Vector2(4.2, -3.6), Vector2(5.4, -2.2), Vector2(4.7, -1.0), Vector2(6.4, 0.3), Vector2(5.6, 1.6), Vector2(6.6, 2.9), Vector2(5.0, 3.6), Vector2(-6.0, 3.6)]
static func _ledge_parts() -> Array:
	return [[[Vector2(-6.0, -3.6), Vector2(4.6, -3.6), Vector2(5.4, 0.0), Vector2(5.0, 3.6), Vector2(-6.0, 3.6)], 3.5, 4.3, FLAT, 1.0], [bar(-5.2, -1.6, -3.0, 3.6), -2.3, 2.3, I, 0.92], [[Vector2(-1.7, 0.8), Vector2(2.9, 3.6), Vector2(-1.7, 3.6)], -1.9, 1.9, I, 0.96], [[Vector2(-5.1, 1.4), Vector2(-5.1, 3.6), Vector2(-6.0, 3.6)], -1.9, 1.9, I, 0.96],
		[[Vector2(-4.4, -0.7), Vector2(5.6, 3.66), Vector2(5.6, 4.24), Vector2(-4.4, -0.1)], 4.9, 7.5, Transform3D(Basis(), Vector3(-0.6, 0, -1.4)), 0.95]]
static func _ledge(k: Kit) -> void:
	var c := concrete(k); var L := _ledge_parts(); prism(k.base, EDGE, 3.5, 4.3, c, OLD, FLAT, 0.10); _draw_parts(k, L.slice(1), c, OLD, 0.10)
	var x := -5.9
	while x < 4.0: # paving
		var w := k.rng.randf_range(1.2, 2.2); var z := -3.5; w = minf(w, 4.6 - x)
		while z < 3.4:
			var d := minf(k.rng.randf_range(1.1, 2.2), 3.5 - z)
			if 3.5 - z - d < 0.5: d = 3.5 - z
			k.base.plate(x + w * 0.5, -(z + d * 0.5), w - 0.05, d - 0.05, k.rng.randf_range(0.02, 0.07), 0.03, k.vary(c, 0.12), OLD, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 4.3, 0))); z += d
		x += w
	rebar(k, Vector3(5.2, 3.95, 0), Vector3.RIGHT, 13, Vector3(0, 0, 6.4), 2.0, 1.7); grid(k, Transform3D(Basis(), Vector3(-3.4, 1.4, 2.31)), 2.4, 2.2)
	for s: float in [-1.0, 1.0]: k.base.sweep([Vector3(-5.8, 4.2, s * 3.3), Vector3(-5.8, 5.3, s * 3.3), Vector3(-1.0, 5.35, s * 3.3), Vector3(1.6, 5.1, s * 3.4), Vector3(2.4, 4.6, s * 3.9)] if s < 0.0 else [Vector3(-5.8, 4.2, 3.3), Vector3(-5.8, 5.3, 3.3), Vector3(-5.8, 5.3, -3.3)], 0.045, Parts.solid("83482c"), RUST, I, 5, 3)
	drape(k, Vector3(-6.0, 4.35, -3.6), Vector3(4.0, 4.35, -3.6), Vector3.FORWARD, 2.6); drape(k, Vector3(-6.0, 4.35, 3.6), Vector3(0.0, 4.35, 3.6), Vector3.BACK, 2.2); drape(k, Vector3(-6.0, 4.35, -3.6), Vector3(-6.0, 4.35, 3.6), Vector3.LEFT, 3.0)

## What is left of a hall: two splayed legs and half a roof beam.
static func _gate_parts() -> Array:
	return [[[Vector2(-7.4, -3.0), Vector2(-4.6, -3.0), Vector2(-4.4, 6.4), Vector2(-7.0, 9.6)], -1.6, 1.6, I, 0.98], [[Vector2(4.8, -3.0), Vector2(7.6, -3.0), Vector2(7.0, 9.6), Vector2(4.4, 6.4)], -1.6, 1.6, I, 0.98], [[Vector2(-7.0, 9.6), Vector2(-4.45, 6.2), Vector2(-1.8, 8.4), Vector2(-1.8, 9.6)], -1.6, 1.6, I, 1.0], [[Vector2(7.0, 9.6), Vector2(4.45, 6.2), Vector2(2.0, 8.4), Vector2(2.0, 9.6)], -1.6, 1.6, I, 1.0],
		[bar(-8.6, 8.4, 9.4, 11.2), -2.0, 2.0, I, 1.04], [bar(-9.0, -3.8, -3.0, 0.7), -2.4, 2.4, I, 0.88], [bar(3.8, 9.0, -3.0, 0.7), -2.4, 2.4, I, 0.88]]
static func _gate(k: Kit) -> void:
	var c := concrete(k); _draw_parts(k, _gate_parts(), c, OLD, 0.14)
	for q in 4: prism(k.base, [Vector2(8.2, 9.5 + q * 0.42), Vector2(8.2, 9.9 + q * 0.42), Vector2(8.5 + k.rng.randf_range(0.2, 1.3), 9.8 + q * 0.42), Vector2(8.5 + k.rng.randf_range(0.0, 0.8), 9.5 + q * 0.42)], -1.9 + k.rng.randf_range(0.0, 1.0), 1.9 - k.rng.randf_range(0.0, 1.0), k.vary(c, 0.1), OLD, I, 0.03)
	rebar(k, Vector3(8.7, 10.3, 0), Vector3.RIGHT, 9, Vector3(0, 1.0, 3.2), 2.2); grid(k, Transform3D(Basis(), Vector3(1.6, 10.3, 2.01)), 3.4, 1.5); grid(k, Transform3D(Basis(Vector3.UP, PI), Vector3(-6.0, 3.6, -1.61)), 1.7, 3.0)
	for s: float in [-1.0, 1.0]: for q in 3: Built.cube(k.base, I, Vector3(s * (5.3 + q * 0.62), 3.4, 1.6), Vector3(0.22, 4.4, 0.16), k.shade(c, 0.45), OLD)
	for s: float in [-1.0, 1.0]: drape(k, Vector3(-8.6, 11.2, s * 2.0), Vector3(8.0, 11.2, s * 2.0), Vector3(0, 0, s), 3.6, 0.7)
	drape(k, Vector3(-9.0, 0.7, 2.4), Vector3(-3.8, 0.7, 2.4), Vector3.BACK, 0.9)

## A footbridge of rusted lattice. truss_<length in decimetres>
static func _truss(k: Kit, L: float) -> void:
	var b := k.base; var rust := Parts.solid("9a5c3a"); var pale := Parts.solid("8a7a68"); var n := maxi(2, roundi(L / 2.2)); var d := L / n
	for s: float in [-1.0, 1.0]:
		var z := s * 1.16
		for y: float in [-0.52, 0.0, 1.12]: Built.cube(b, I, Vector3(0, y, z), Vector3(L, 0.13 if y != 0.0 else 0.10, 0.13), k.vary(rust, 0.1), RUST)
		for i in n + 1: var x := -L * 0.5 + i * d; Built.cube(b, I, Vector3(x, 0.3, z), Vector3(0.10, 1.7, 0.10), k.vary(rust, 0.15), RUST)
		for i in n: var x := -L * 0.5 + i * d; var up := 1.0 if i % 2 else -1.0; Built.strut(b, Vector3(x, 0.3 - up * 0.80, z), Vector3(x + d, 0.3 + up * 0.80, z), 0.075, k.vary(rust, 0.18), RUST); k.bx(k.det, I, Vector3(x, 1.12, z + s * 0.07), Vector3(0.26, 0.24, 0.03), k.vary(rust, 0.2), RUST, 0.01)
	for i in n: Built.cube(b, I, Vector3(-L * 0.5 + (i + 0.5) * d, -0.18, 0), Vector3(0.10, 0.12, 2.3), k.shade(rust, 0.7), RUST); Built.strut(b, Vector3(-L * 0.5 + i * d, -0.46, -1.1), Vector3(-L * 0.5 + (i + 1) * d, -0.46, 1.1), 0.06, k.shade(rust, 0.75), RUST)
	var x := -L * 0.5
	while x < L * 0.5 - 0.05: var w := minf(k.rng.randf_range(0.9, 1.5), L * 0.5 - x); k.bx(b, I, Vector3(x + w * 0.5, -0.09, 0), Vector3(w - 0.03, 0.07, 2.24), k.vary(pale, 0.16), DECK, 0.01, Vector3(k.rng.randf_range(-0.008, 0.008), 0, 0)); x += w
	for s: float in [-1.0, 1.0]: k.bx(b, I, Vector3(s * (L * 0.5 + 0.4), -1.35, 0), Vector3(1.8, 2.5, 3.4), concrete(k), OLD, 0.12)
	for q in int(L / 5.0): Wild.creeper(k, Vector3(k.rng.randf_range(-L * 0.45, L * 0.45), -0.1, 1.24 if q % 2 else -1.24), k.rng.randf_range(1.0, 2.6), Vector3(0, 0, 1.0 if q % 2 else -1.0), 0.6)

# ---------------------------------------------------------------- grown things

## A tube along a smooth curve as rows of rings, its skin pushed about by noise. rough 0 is polished.
static func _tube_rows(pts: Array, radii: Array, segs: int, sub: int, rough := 0.0, seed_ := 1, flat := 1.0) -> Array:
	var rows := []; var L := pts.size(); var side := Vector3.ZERO; var nz := FastNoiseLite.new(); nz.seed = seed_; nz.frequency = 0.16
	for i in L - 1:
		for u in sub + (1 if i == L - 2 else 0):
			var t := u / float(sub); var a: Vector3 = pts[maxi(i - 1, 0)]; var e: Vector3 = pts[mini(i + 2, L - 1)]; var p := Parts.Builder._cat(a, pts[i], pts[i + 1], e, t)
			var dir := (Parts.Builder._cat(a, pts[i], pts[i + 1], e, minf(t + 0.05, 1.0)) - Parts.Builder._cat(a, pts[i], pts[i + 1], e, maxf(t - 0.05, 0.0))).normalized()
			if side == Vector3.ZERO: side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
			side = (side - dir * side.dot(dir)).normalized(); var o := dir.cross(side); var r := lerpf(radii[i], radii[i + 1], t); var row := PackedVector3Array()
			for q in segs: var an := q * TAU / segs; var n := side * cos(an) + o * sin(an) * flat; var w := p + n * r; row.append(p + n * r * (1.0 + rough * (nz.get_noise_3dv(w) * 1.3 + nz.get_noise_3dv(w * 3.1) * 0.6)))
			rows.append(row)
	return rows

## Several tubes wound loosely round one curve: they part and close again, so there are holes to look through.
static func _braid(spine: Array, n: int, r0: float, r1: float, spread: float, twist: float, seed_: float) -> Array:
	var o := []; var M := (spine.size() - 1) * 3
	for i in n:
		var P := []; var R := []
		for k in M + 1:
			var t := k / float(M); var f := t * (spine.size() - 1); var j := mini(int(f), spine.size() - 2); var a: Vector3 = spine[maxi(j - 1, 0)]; var e: Vector3 = spine[mini(j + 2, spine.size() - 1)]; var p := Parts.Builder._cat(a, spine[j], spine[j + 1], e, f - j); var q := Parts.Builder._cat(a, spine[j], spine[j + 1], e, minf(f - j + 0.04, 1.0)) - Parts.Builder._cat(a, spine[j], spine[j + 1], e, maxf(f - j - 0.04, 0.0))
			var d := q.normalized(); var s := d.cross(Vector3.BACK).normalized(); var b := s.cross(d); var an := i * TAU / n + t * twist + seed_; var open := spread * (0.55 + 0.75 * absf(sin(t * PI * 2.3 + i * 1.9 + seed_))); var r := lerpf(r0, r1, t) * (0.82 + 0.30 * sin(i * 2.7 + seed_) + 0.14 * sin(t * 11.0 + i * 3.0))
			P.append(p + (s * cos(an) + b * sin(an)) * open); R.append(r)
		o.append([P, R])
	return o

static func _roots(at: Vector3, n: int, r: float, reach: float, up: float, seed_: float) -> Array: # splayed feet, going into the ground
	var o := []
	for i in n: var a := i * TAU / n + seed_ + 0.4 * sin(i * 5.1); var d := Vector3(cos(a), 0, sin(a)); var k := 0.8 + 0.35 * sin(i * 3.7 + seed_); o.append([[at + Vector3.UP * up + d * r * 0.35, at + d * reach * 0.34 * k + Vector3.UP * up * 0.62, at + d * reach * 0.68 * k + Vector3.UP * up * 0.10, at + d * reach * k - Vector3.UP * 2.6, at + d * reach * 1.12 * k - Vector3.UP * 7.0, at + d * reach * 1.18 * k - Vector3.UP * 13.0], [r * 0.95, r * 0.80, r * 0.62, r * 0.52, r * 0.55, r * 0.5]])
	return o

## tendril_<shape>_<size in percent>: 0 a great arch, 1 a crook that curls over, 2 low loops, 3 a standing bundle
static func _tendril_tubes(what: String) -> Array:
	var v := num(what, 1); var S := num(what, 2, 100) * 0.01; var o := []
	match v:
		0:
			var sp := [Vector3(-22, -3, 0), Vector3(-19.5, 6, 0.6), Vector3(-12, 17, 1.8), Vector3(0, 22.5, 0), Vector3(12, 18.5, -2.2), Vector3(18.5, 8.5, -1.2), Vector3(20.5, -3, 0)]
			o = _braid(sp, 3, 2.2, 1.7, 1.5, 4.2, 0.7); o.append_array(_roots(Vector3(-21.6, 0, 0), 6, 1.7, 8.5, 5.0, 0.3)); o.append_array(_roots(Vector3(20.2, 0, 0), 5, 1.4, 7.0, 4.2, 1.2))
			o.append([[Vector3(9, 19.6, -1.4), Vector3(14, 24.5, 1.0), Vector3(20, 25.5, 2.4), Vector3(24, 21.0, 2.0), Vector3(23.0, 16.0, 0.8), Vector3(19.0, 15.0, 0.2), Vector3(17.2, 17.6, 0.0)], [1.1, 1.05, 0.95, 0.85, 0.7, 0.5, 0.2]])
			o.append([[Vector3(-13, 15.6, 1.4), Vector3(-15, 21, -1.0), Vector3(-10, 27, -2.0), Vector3(-3.0, 27.5, -1.2), Vector3(1.0, 23, -0.2)], [0.9, 0.95, 0.9, 0.85, 0.7]])
		1:
			var sp := [Vector3(0, -3, 0), Vector3(-1.4, 8, 0.5), Vector3(-1.0, 18, 1.0), Vector3(3.5, 27, 0.4), Vector3(11, 31, -0.4), Vector3(17.5, 27.5, -0.6), Vector3(18.0, 20.5, 0), Vector3(13.2, 17.6, 0.6), Vector3(10.0, 20.8, 0.8), Vector3(12.0, 23.6, 0.8)]
			o = _braid(sp, 3, 2.3, 0.45, 1.25, 5.0, 2.0); o.append_array(_roots(Vector3(-0.2, 0, 0), 7, 1.8, 8.5, 6.5, 0.0))
			o.append([[Vector3(-1.5, 11, 0.8), Vector3(-6.5, 16, 1.6), Vector3(-9.0, 22, 1.0), Vector3(-6.4, 26.5, 0.2), Vector3(-3.0, 25.0, 0.0), Vector3(-3.6, 21.8, 0.4)], [1.2, 1.1, 0.95, 0.75, 0.55, 0.2]])
		2:
			for i in 5: var a := i * 1.3; var w := 5.0 + 2.2 * sin(i * 2.1); var h := 4.6 + 2.4 * sin(i * 1.7 + 1.0); var c := Vector3(cos(a) * 2.6 * i, 0, sin(a) * 2.2 * i); var d := Vector3(cos(a * 1.9), 0, sin(a * 1.9)); o.append([[c - d * w - Vector3.UP * 3.0, c - d * w * 0.94 + Vector3.UP * h * 0.45, c - d * w * 0.42 + Vector3.UP * h, c + d * w * 0.45 + Vector3.UP * h * 0.96, c + d * w * 0.98 + Vector3.UP * h * 0.38, c + d * w * 1.08 - Vector3.UP * 3.0], [0.95, 0.85, 0.75, 0.72, 0.78, 0.85]])
		3:
			for i in 7: var a := i * TAU / 7; var d := Vector3(cos(a), 0, sin(a)); var h := 24.0 + 8.0 * sin(i * 2.3); var e := Vector3(cos(a + 1.4), 0, sin(a + 1.4)); o.append([[d * 7.5 - Vector3.UP * 5.0, d * 4.8 + Vector3.UP * 0.6, d * 2.7 + Vector3.UP * h * 0.28, d * 2.2 + e * 1.2 + Vector3.UP * h * 0.62, d * 3.4 + e * 1.0 + Vector3.UP * h * 0.90, d * 6.2 + Vector3.UP * h, d * 8.0 + Vector3.UP * h * 0.88, d * 7.0 + Vector3.UP * h * 0.76], [1.1, 1.35, 1.35, 1.2, 1.05, 0.85, 0.6, 0.25]])
	for e: Array in o: for k in e[0].size(): e[0][k] = (e[0][k] as Vector3) * S; e[1][k] = float(e[1][k]) * S
	return o

## root_<shape>_<size>: the same idea in stone: an arch of roots or rock, worn through, with grass along its back.
static func _root_tubes(what: String) -> Array:
	var v := num(what, 1); var S := num(what, 2, 100) * 0.01; var o := []
	match v:
		0:
			var sp := [Vector3(-20, -4, 0), Vector3(-17, 5, 0.5), Vector3(-9.5, 12.4, 1.2), Vector3(1, 14.6, 0), Vector3(11, 11.8, -1.2), Vector3(17.5, 4.5, -0.6), Vector3(20.5, -4, 0)]; o = _braid(sp, 3, 2.7, 2.3, 1.9, 2.6, 0.2); o.append_array(_roots(Vector3(-19.4, 0, 0), 5, 2.0, 9.0, 5.0, 0.3)); o.append_array(_roots(Vector3(19.8, 0, 0), 5, 2.0, 9.0, 5.0, 1.2))
			o.append([[Vector3(-16.5, 5.2, 0.6), Vector3(-9.0, 5.6, 2.4), Vector3(-4.6, 10.4, 1.8), Vector3(-1.0, 13.8, 0.4)], [1.3, 1.0, 1.0, 1.3]]); o.append([[Vector3(16.6, 5.0, -0.6), Vector3(9.4, 6.4, -2.2), Vector3(5.4, 13.0, -0.8)], [1.3, 0.95, 1.2]])
		1:
			var sp := [Vector3(-15, -5, 0), Vector3(-13.5, 7, 0.4), Vector3(-8.0, 17.0, 1.4), Vector3(2.0, 20.5, 0.4), Vector3(12.0, 19.0, -1.0), Vector3(24.0, 17.0, 0)]; o = _braid(sp, 4, 2.4, 2.1, 2.1, 3.4, 1.1); o.append_array(_roots(Vector3(-14.4, 0, 0), 6, 2.0, 9.5, 6.0, 0.6))
			o.append([[Vector3(-12.0, 8.0, 0.4), Vector3(-4.0, 9.0, -1.6), Vector3(2.0, 14.0, -1.4), Vector3(6.0, 18.6, -0.4)], [1.4, 0.9, 0.95, 1.3]])
	for e: Array in o: for k in e[0].size(): e[0][k] = (e[0][k] as Vector3) * S; e[1][k] = float(e[1][k]) * S
	return o

static func _grown(k: Kit, tubes: Array, col: Color, m: Vector2, rough: float, segs := 14, sub := 3, hairy := 1.0) -> void:
	var i := 0
	for e: Array in tubes:
		var rows := _tube_rows(e[0], e[1], segs, sub, rough, 7 + i); k.base.skin(rows, k.vary(col, 0.10), m, I, true); i += 1
		if k.leafy <= 0.0 or hairy <= 0.0: continue
		for r in range(2, rows.size() - 2, 2): # what grows along the back of it, and what hangs below
			var row: PackedVector3Array = rows[r]; var hi := row[0]; var lo := row[0]; var c := Vector3.ZERO
			for q in row: c += q / row.size(); if q.y > hi.y: hi = q
			if hi.y < 1.0 or absf((rows[r + 1][0] as Vector3).y - row[0].y) > (rows[r + 1][0] as Vector3).distance_to(row[0]) * 0.86: continue
			if k.rng.randf() < 0.8 * hairy: k.grow([12, 2, 12, 6][k.rng.randi() % 4], hi + Vector3.UP * 0.30, 1.5, 1.0, Basis(Vector3.UP, k.rng.randf() * TAU), 0.85)
			var girth := (hi - c).length(); var o := (rows[r + 1][0] as Vector3 - row[0]).cross(Vector3.UP).normalized() * (1.0 if k.rng.randf() < 0.5 else -1.0)
			if k.rng.randf() < 0.55 * hairy: Wild.creeper(k, c + o * girth * 1.02 + Vector3.UP * girth * 0.2, k.rng.randf_range(1.2, 4.5), o, k.rng.randf_range(0.6, 1.1))

static func _tubes_solid(rec: Dictionary, tubes: Callable) -> void: # many small faces: another core works them out
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; rec.boxes.append([s, I]); rec.soon.append([s, Arena.begin(1, _tube_faces.bind(tubes))])
static func _tube_faces(_from: int, _to: int, tubes: Callable) -> PackedVector3Array:
	var b := Parts.Builder.new(); for e: Array in tubes.call(): b.skin(_tube_rows(e[0], e[1], 7, 2), Color.WHITE, STEEL)
	return b.v

## An open sheet of points, [row][column], smooth. `way` 1 or -1 turns its face.
static func sheet(b: Parts.Builder, rows: Array, col: Color, m: Vector2, way := 1.0) -> void:
	var R := rows.size(); var C: int = rows[0].size(); var N := []; var U := []; var along := PackedFloat32Array(); along.resize(C)
	for r in R:
		var n := PackedVector3Array(); var u := PackedVector2Array(); var run := 0.0
		for q in C:
			if q: run += (rows[r][q] as Vector3).distance_to(rows[r][q - 1])
			if r: along[q] += (rows[r][q] as Vector3).distance_to(rows[r - 1][q])
			var x: Vector3 = rows[r][mini(q + 1, C - 1)] - rows[r][maxi(q - 1, 0)]; var y: Vector3 = rows[mini(r + 1, R - 1)][q] - rows[maxi(r - 1, 0)][q]; n.append(x.cross(y).normalized() * way); u.append(Vector2(run, along[q]))
		N.append(n); U.append(u)
	for r in R - 1:
		for q in C - 1:
			for t: Array in [[[r, q], [r, q + 1], [r + 1, q + 1]], [[r, q], [r + 1, q + 1], [r + 1, q]]]:
				var a: Vector3 = rows[t[0][0]][t[0][1]]; var c: Vector3 = rows[t[1][0]][t[1][1]]; var d: Vector3 = rows[t[2][0]][t[2][1]]; if (d - a).cross(c - a).dot(N[t[0][0]][t[0][1]]) < 0.0: var s: Array = t[1]; t[1] = t[2]; t[2] = s
				for w: Array in t: b.v.append(rows[w[0]][w[1]]); b.n.append(N[w[0]][w[1]]); b.c.append(col); b.uv.append(m); b.uv2.append(U[w[0]][w[1]])

## fin_<height>_<lean>: a tower like a tooth, split down the front, standing on splayed feet one can walk between.
static func _fin_ring(H: float, lean: float, t: float, inset: float, C: int) -> PackedVector3Array:
	var W := H * 0.150; var D := H * 0.185; var body := pow(maxf(0.0, 1.0 - pow(t, 1.9)), 0.9); var flare := 1.0 + 0.55 * pow(maxf(0.0, 1.0 - t / 0.30), 2.0); var c := Vector3(0, H * (0.10 + 0.90 * t), H * lean * (t * t * 0.9 - 0.10 * t)); var gap := 0.10 + 0.62 * pow(sin(PI * clampf(t * 1.06 + 0.02, 0.0, 1.0)), 0.8); var row := PackedVector3Array()
	for q in C + 1: var a := lerpf(-(PI - gap), PI - gap, q / float(C)); var w := maxf(0.06, W * body * flare - inset); var d := maxf(0.06, D * body * flare - inset); var s := sin(a); var z := -cos(a); row.append(c + Vector3(signf(s) * pow(absf(s), 0.85) * w, 0, z * d * (1.0 if z < 0.0 else 1.18)))
	return row
static func _fin_feet(H: float) -> Array:
	var o := []; var W := H * 0.150
	for i in 6: var a := (i + 0.5) * TAU / 6; var d := Vector3(sin(a), 0, cos(a)); o.append([[d * W * 1.05 + Vector3.UP * H * 0.20, d * W * 1.45 + Vector3.UP * H * 0.115, d * W * 1.80 + Vector3.UP * H * 0.040, d * W * 2.10 - Vector3.UP * 1.2, d * W * 2.26 - Vector3.UP * 7.0, d * W * 2.34 - Vector3.UP * 18.0], [H * 0.030, H * 0.034, H * 0.030, H * 0.036, H * 0.042, H * 0.046]])
	return o
static func _fin(k: Kit, what: String) -> void:
	var H := float(num(what, 1, 40)); var lean := [0.16, -0.12, 0.26][num(what, 2) % 3] as float; var b := k.base; var skin_c := Parts.solid(k.cast); var dark := Parts.solid("23212b"); var cyan := k.shade(k.lit, 1.0); var outer := []; var inner := []; var M := 18; var th := 0.34 + H * 0.004
	for r in M + 1: var t := pow(r / float(M), 0.9) * 0.995; outer.append(_fin_ring(H, lean, t, 0.0, 26)); inner.append(_fin_ring(H, lean, t, th, 26))
	sheet(b, outer, skin_c, PANEL, 1.0 if _faces_out(outer) else -1.0); sheet(b, inner, dark, PANEL, -1.0 if _faces_out(outer) else 1.0)
	for r in M: # lips of the split, and the rim underneath
		for q: int in [0, 26]: Built.quad(b, outer[r][q], outer[r + 1][q], inner[r + 1][q], inner[r][q], (outer[r][q] as Vector3) + ((outer[r][13] as Vector3) - (outer[r][q] as Vector3)).normalized() * 6.0, k.shade(skin_c, 0.72), SHELL)
	for q in 26: Built.quad(b, outer[0][q], outer[0][q + 1], inner[0][q + 1], inner[0][q], (outer[0][q] as Vector3) + Vector3.UP * 9.0, k.shade(skin_c, 0.6), SHELL)
	var n := int(H * 0.9 / 2.6)
	for i in n: # decks inside, each with its lamps
		var t := (i + 0.12) / n * 0.93; var ring := _fin_ring(H, lean, t, th * 0.9, 14); var o := []; for q in ring: o.append(Vector2(q.x, -q.z))
		var y := ring[0].y; prism(b, o, y - 0.18, y + 0.18, k.shade(skin_c, 0.34 if i else 0.6), SHELL, FLAT, 0.0); var f := (ring[0] + ring[14]) * 0.5; var w := (ring[0] - ring[14]).length()
		if w > 0.5: Built.cube(b, I, f + Vector3(0, 0.02, -0.12), Vector3(w * 0.86, 0.07, 0.08), k.shade(cyan, 0.8), LIT)
		for s: float in [-1.0, 1.0]: var p := ring[2 if s < 0.0 else 12]; if w > 0.9: Built.strut(b, Vector3(p.x * 0.72, y, p.z * 0.3 + f.z * 0.4), Vector3(p.x * 0.66, y + 2.5, p.z * 0.3 + f.z * 0.4), 0.22, k.shade(skin_c, 0.30), SHELL)
	for q: int in [7, 13, 19]: # a raised seam up each flank and the back
		var P := []; var R := []; for r in range(0, M, 2): P.append((outer[r][q] as Vector3)); R.append(lerpf(0.30, 0.08, r / float(M)) * H / 40.0)
		b.sweep(P, R, k.shade(skin_c, 0.8), SHELL, I, 6, 3)
	_grown(k, _fin_feet(H), k.shade(skin_c, 0.92), SHELL, 0.05, 12, 4, 0.0); k.lamps.append([Vector3(0, H * 0.09, 0), 1.0]); k.lamps.append([Vector3(0, H * 0.32, H * 0.16), 0.8])
	for i in 6: var a := i * TAU / 6; Built.cube(b, I, Vector3(sin(a) * H * 0.13, H * 0.098, cos(a) * H * 0.13), Vector3(0.5, 0.06, 0.5), cyan, LIT)
static func _faces_out(rows: Array) -> bool: # does a sheet built from these rows look away from its axis?
	var m := int(rows[0].size() / 2); var x: Vector3 = rows[1][m + 1] - rows[1][m - 1]; var y: Vector3 = rows[2][m] - rows[0][m]; return x.cross(y).z < 0.0
static func _fin_solid(rec: Dictionary, what: String) -> void:
	var H := float(num(what, 1, 40)); var lean := [0.16, -0.12, 0.26][num(what, 2) % 3] as float; var b := Parts.Builder.new(); var rows := []
	for r in 9: rows.append(_fin_ring(H, lean, r / 8.0 * 0.98, 0.0, 14))
	sheet(b, rows, Color.WHITE, STEEL); var o := []; for q in _fin_ring(H, lean, 0.01, 0.3, 14): o.append(Vector2(q.x, -q.z))
	prism(b, o, H * 0.10, H * 0.10 + 0.4, Color.WHITE, STEEL, FLAT, 0.0); Built.mesh(rec, b); _tubes_solid(rec, _fin_feet.bind(H)); rec.spots.append(Vector3(0, 0.4, 0))

## A low house under a shallow dome, a row of lamps all round, and a ramp up onto the roof.
const SAUCER := [[2.35, 8.0], [2.7, 9.6], [3.0, 9.9], [3.3, 9.7], [4.1, 7.6], [4.7, 5.2], [5.05, 2.4], [5.1, 0.02]]
static func _saucer(k: Kit) -> void:
	var b := k.base; var c := Parts.solid(k.cast); var dark := Parts.solid("26242e"); var cyan := k.lit; var prof := []
	b.lathe([[-2.0, 7.4], [0.35, 7.1], [0.5, 6.6], [0.5, 6.4]], 40, k.shade(c, 0.7), SHELL); b.lathe([[0.5, 6.3], [2.4, 6.3]], 40, dark, SHELL); b.lathe([[2.4, 6.0], [2.35, 6.1], [2.35, 8.0], [2.7, 9.6]], 48, k.shade(c, 0.62), SHELL)
	for e: Array in SAUCER.slice(1): prof.append(e)
	var rows := []
	for i in prof.size():
		var row := PackedVector3Array(); for q in 48: var a := q * TAU / 48; row.append(Vector3(cos(a) * prof[i][1], prof[i][0], sin(a) * prof[i][1]))
		rows.append(row)
	b.skin(rows, c, PANEL, I, false)
	for q in 24: var a := q * TAU / 24; var t := Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO); Built.cube(b, t, Vector3(6.34, 1.45, 0), Vector3(0.10, 1.0 if q % 3 else 1.6, 0.62), k.shade(cyan, 0.35 if q % 4 else 0.9), LIT); Built.cube(b, t, Vector3(6.5, 1.45, 0.82), Vector3(0.36, 1.9, 0.16), k.shade(c, 0.5), SHELL); if q % 2 == 0: Built.cube(b, t, Vector3(9.78, 3.0, 0), Vector3(0.16, 0.10, 0.9), cyan, LIT)
	b.lathe([[4.95, 2.6], [5.35, 2.5], [5.45, 2.1], [5.45, 1.7], [5.2, 1.6]], 32, k.shade(c, 0.7), SHELL); b.lathe([[5.2, 1.6], [5.21, 0.02]], 32, k.shade(cyan, 0.6), LIT)
	prism(b, [Vector2(-10.0, -0.9), Vector2(-9.2, -0.9), Vector2(0.5, 3.55), Vector2(0.5, 3.95), Vector2(-10.0, -0.35)], -1.5, 1.5, k.shade(c, 0.85), SHELL, Transform3D(Basis(), Vector3(-7.4, 0, 0)), 0.06)
	for s: float in [-1.0, 1.0]: b.sweep([Vector3(-17.2, -0.2, s * 1.5), Vector3(-12.0, 2.15, s * 1.52), Vector3(-7.4, 4.25, s * 1.5)], 0.10, k.shade(c, 0.6), SHELL, I, 6, 3); Built.strut(b, Vector3(-16.6, 0.12, s * 1.3), Vector3(-8.2, 3.86, s * 1.3), 0.06, cyan, LIT)
	k.lamps.append([Vector3(8.4, 1.4, 0), 0.7]); k.lamps.append([Vector3(-4.2, 1.4, 7.2), 0.7])

## slim_<length>: a bridge like a drawn bow, one long curve with a lamp line down each side. rope_<length>: planks on two ropes, sagging.
static func _bow(L: float, rise: float, n: int) -> Array:
	var o := []; for i in n + 1: var t := i / float(n); o.append(Vector3((t - 0.5) * L, rise * 4.0 * t * (1.0 - t), 0))
	return o
static func _slim(k: Kit, L: float) -> void:
	var b := k.base; var c := Parts.solid(k.cast); var steel := Parts.solid("5b5a66"); var P := _bow(L, L * 0.035, 16); var secs := [[Vector2(-1.45, 0.0), Vector2(-1.7, 0.16), Vector2(-1.55, -0.30), Vector2(0.0, -0.62), Vector2(1.55, -0.30), Vector2(1.7, 0.16), Vector2(1.45, 0.0)]]; var rows := []
	for i in P.size():
		var row := PackedVector3Array(); for q: Vector2 in secs[0]: row.append((P[i] as Vector3) + Vector3(0, q.y * (1.0 + 0.9 * pow(absf(i / 8.0 - 1.0), 3.0) if q.y < 0.0 else 1.0), q.x))
		rows.append(row)
	for q in 7: # each strip of the section on its own, so its edges stay crisp
		var e := (q + 1) % 7; var a := []; for r: PackedVector3Array in rows: a.append(PackedVector3Array([r[q], r[e]]))
		var mid: Vector3 = (rows[8][q] + rows[8][e]) * 0.5; var x: Vector3 = a[8][1] - a[8][0]; var y: Vector3 = a[9][0] - a[7][0]; sheet(b, a, steel if q == 6 else c, PANEL if q in [2, 3] else SHELL, 1.0 if x.cross(y).dot(mid - (P[8] as Vector3) + Vector3(0, 0.15, 0)) > 0.0 or (q == 6 and x.cross(y).y > 0.0) else -1.0)
	for s: float in [-1.0, 1.0]:
		var top := []; var lamp := []; for p: Vector3 in P: top.append(p + Vector3(0, 1.05, s * 1.78)); lamp.append(p + Vector3(0, 0.20, s * 1.66))
		b.sweep(top, 0.045, steel, STEEL, I, 5, 1); b.sweep(lamp, 0.035, k.lit, LIT, I, 4, 1); for i in P.size(): Built.strut(b, (P[i] as Vector3) + Vector3(0, 0.1, s * 1.66), top[i], 0.05, steel)
		for e: float in [-1.0, 1.0]: prism(b, [Vector2(e * L * 0.5, -3.4), Vector2(e * (L * 0.5 + 1.2), -3.4), Vector2(e * (L * 0.5 + 1.0), 1.5), Vector2(e * (L * 0.5 + 0.5), 1.9), Vector2(e * L * 0.5, 0.4)], s * 1.75 - 0.22, s * 1.75 + 0.22, k.shade(c, 0.85), SHELL, I, 0.06)
static func _rope(k: Kit, L: float) -> void:
	var b := k.base; var wood := Parts.solid("9a7a58"); var hemp := Parts.solid("8a7350"); var P := _bow(L, -L * 0.055, 14); var n := int(L / 0.34); var P3 := []
	for i in n:
		var t := (i + 0.5) / n
		if k.rng.randf() < 0.04: continue
		var y := -L * 0.055 * 4.0 * t * (1.0 - t); var sl := -L * 0.055 * 4.0 * (1.0 - 2.0 * t) / L; k.bx(b, I, Vector3((t - 0.5) * L, y - 0.05, k.rng.randf_range(-0.05, 0.05)), Vector3(0.28, 0.06, 2.0 + k.rng.randf_range(-0.12, 0.12)), k.vary(wood, 0.25), BARK, 0.01, Vector3(k.rng.randf_range(-0.03, 0.03), k.rng.randf_range(-0.05, 0.05), atan(sl)))
	for s: float in [-1.0, 1.0]:
		var top := []; var low := []; for p: Vector3 in P: top.append(p + Vector3(0, 1.05 + 0.5 * pow(absf(p.x) / (L * 0.5), 2.0), s * 1.12)); low.append(p + Vector3(0, -0.10, s * 0.92))
		b.sweep(top, 0.045, hemp, BARK, I, 5, 2); b.sweep(low, 0.05, hemp, BARK, I, 5, 2); for i in range(1, P.size() - 1): Built.strut(b, low[i], top[i], 0.03, hemp, BARK); Built.strut(b, low[i], top[mini(i + 1, P.size() - 1)], 0.022, hemp, BARK)
		for e: float in [-1.0, 1.0]: k.bx(b, I, Vector3(e * (L * 0.5 + 0.1), 0.2, s * 1.14), Vector3(0.26, 3.4, 0.26), k.vary(wood, 0.15), BARK, 0.04, Vector3(0, 0, -e * 0.05)); Built.strut(b, Vector3(e * (L * 0.5 + 0.1), 1.7, s * 1.14), Vector3(e * (L * 0.5 + 2.2), -0.6, s * 1.5), 0.05, hemp, BARK)

## flare_<height>: a mossy concrete shaft that opens like a Y at the top.
static func _flare_parts(H: float) -> Array:
	var L := [[bar(-4.4, 4.4, -5.0, 0.5), -3.8, 3.8, I, 0.86], [[Vector2(-3.4, 0.0), Vector2(3.4, 0.0), Vector2(2.5, H * 0.58), Vector2(-2.5, H * 0.58)], -2.7, 2.7, I, 0.96], [bar(-3.3, 3.3, H * 0.555, H * 0.605), -3.1, 3.1, I, 1.04], [bar(-4.4, 4.4, H * 0.80, H * 0.835), -1.5, 1.5, I, 0.92]]
	for s: float in [-1.0, 1.0]: L.append([[Vector2(s * 0.15, H * 0.56), Vector2(s * 2.6, H * 0.56), Vector2(s * 6.6, H * 0.97), Vector2(s * 4.0, H)], -2.4, 2.4, I, 1.0]); L.append([[Vector2(2.6, 0.0), Vector2(6.2, 0.0), Vector2(6.2, 1.0), Vector2(2.6, H * 0.30)], s * 1.6 - 0.6, s * 1.6 + 0.6, I, 0.9])
	return L
static func _flare(k: Kit, H: float) -> void:
	var c := concrete(k); _draw_parts(k, _flare_parts(H), c, OLD, 0.12); var dark := Parts.solid("1f2020")
	for f: float in [-1.0, 1.0]:
		for q in 3: Built.cube(k.base, I, Vector3((q - 1) * 1.35, H * 0.33, f * 2.72), Vector3(0.42, H * 0.36, 0.10), dark, OLD)
		for q in 4: Built.cube(k.base, I, Vector3((q - 1.5) * 1.25, H * 0.32, f * 2.80), Vector3(0.34, H * 0.44, 0.30), k.vary(c, 0.08), OLD)
		drape(k, Vector3(-3.3, H * 0.605, f * 3.1), Vector3(3.3, H * 0.605, f * 3.1), Vector3(0, 0, f), H * 0.16); drape(k, Vector3(-4.4, 0.5, f * 3.8), Vector3(4.4, 0.5, f * 3.8), Vector3(0, 0, f), 0.9)
		for s: float in [-1.0, 1.0]: drape(k, Vector3(s * 4.1, H * 0.995, f * 2.4), Vector3(s * 6.5, H * 0.97, f * 2.4), Vector3(0, 0, f), H * 0.15, 0.85)
	for s: float in [-1.0, 1.0]: drape(k, Vector3(s * 6.6, H * 0.97, -2.3), Vector3(s * 6.6, H * 0.97, 2.3), Vector3(s, 0, 0), H * 0.17, 0.9); rebar(k, Vector3(s * 5.4, H * 0.985, 0), Vector3.UP, 6, Vector3(1.6, 0, 3.2), 1.6)
	grid(k, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(2.85, H * 0.36, 0.0)).rotated_local(Vector3.RIGHT, -0.05), 2.6, 4.2)

# ---------------------------------------------------------------- what you bump into

static func solid(rec: Dictionary, what: String) -> void:
	match what.get_slice("_", 0):
		"horn":
			var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces((load("res://models/SM_Horn_%s_hit.res" % what.get_slice("_", 1)) as Mesh).get_faces()); rec.boxes.append([s, I])
			if what == "horn_s": rec.spots.append(Vector3(0, 7.2, 0)); rec.trails = [[Vector3(-19.4, 0, 0), Vector3(-17.6, 0.1, 0), Vector3(-12.0, 2.2, 0), Vector3(-7.0, 4.4, 0), Vector3(0, 6.9, 0)]]
		"monolith":
			_solid_parts(rec, _mono(what)); rec.spots.append(Vector3(0, 0.6, 0)); rec.spots.append(Vector3(10.2, 0.4, 0)); rec.trails = [[Vector3(0, 0, 10.0), Vector3(0, 0.3, 5.6), Vector3(0, 0.3, -5.6), Vector3(0, 0, -10.0)]]
		"haunch":
			var B := Built.bridge(what); var L: float = B.len; _solid_parts(rec, _haunch_parts(B)); var K := _kerbs(B)
			for s in 2: for e: Array in K[s]: Built.box(rec, Vector3((float(e[0]) + float(e[1])) * 0.5, 0.4, -2.95 if s == 0 else 2.95), Vector3(float(e[1]) - float(e[0]), 1.04, 0.38))
			var way := []; for q in int(L / 5.0) + 1: way.append(Vector3((q / float(int(L / 5.0)) - 0.5) * (L + 3.0), 0, 0))
			rec.trails = [way]; rec.spots.append(Vector3(float(B.s) * (0.5 if int(B.n) % 2 == 0 else 1.0), 0.2, 1.7))
		"ledge": _solid_parts(rec, _ledge_parts()); rec.spots.append(Vector3(2.6, 4.7, -0.8)); rec.spots.append(Vector3(2.4, 0.4, 0)); rec.trails = [[Vector3(-7.6, 0, 4.8), Vector3(-4.6, 0.0, 4.8), Vector3(0.0, 2.0, 4.8), Vector3(4.2, 3.9, 4.6), Vector3(3.4, 4.4, 1.0), Vector3(-3.0, 4.4, 0)]]
		"gate": _solid_parts(rec, _gate_parts()); rec.spots.append(Vector3(0, 0.3, 0))
		"truss":
			var L := num(what, 1, 200) * 0.1; Built.box(rec, Vector3(0, -0.18, 0), Vector3(L, 0.30, 2.4)); for s: float in [-1.0, 1.0]: Built.box(rec, Vector3(0, 0.55, s * 1.16), Vector3(L, 1.2, 0.13)); Built.box(rec, Vector3(s * (L * 0.5 + 0.4), -1.35, 0), Vector3(1.8, 2.5, 3.4))
			var way := []; for q in int(L / 4.0) + 1: way.append(Vector3((q / float(int(L / 4.0)) - 0.5) * (L + 3.0), 0, 0))
			rec.trails = [way]
		"slim", "rope":
			var L := num(what, 1, 200) * 0.1; var slim := what.begins_with("slim"); var P := _bow(L, L * 0.035 if slim else -L * 0.055, 8); var way := [Vector3(-L * 0.5 - 1.5, 0, 0)]; way.append_array(P); way.append(Vector3(L * 0.5 + 1.5, 0, 0)); rec.trails = [way]
			for i in 8: var a: Vector3 = P[i]; var c: Vector3 = P[i + 1]; var d := c - a; var rot := Vector3(0, 0, atan2(d.y, d.x)); var w := 1.45 if slim else 1.0; Built.box(rec, (a + c) * 0.5 - Vector3.UP * 0.15, Vector3(d.length() + 0.05, 0.30, w * 2.0), rot); for s: float in [-1.0, 1.0]: Built.box(rec, (a + c) * 0.5 + Vector3(0, 0.5, s * (w + 0.18)), Vector3(d.length(), 1.1, 0.10), rot)
			if slim: for s: float in [-1.0, 1.0]: for e: float in [-1.0, 1.0]: Built.box(rec, Vector3(e * (L * 0.5 + 0.55), -0.8, s * 1.75), Vector3(1.0, 5.2, 0.44))
		"tendril": _tubes_solid(rec, _tendril_tubes.bind(what))
		"root": _tubes_solid(rec, _root_tubes.bind(what))
		"flare": _solid_parts(rec, _flare_parts(float(num(what, 1, 34)))); rec.spots.append(Vector3(0, 0.8, 4.6))
		"fin": _fin_solid(rec, what)
		"saucer":
			Built.drum(rec, Vector3(0, -2.0, 0), 7.2, 2.4); Built.drum(rec, Vector3(0, 0.4, 0), 6.4, 2.1); Built.cone(rec, Vector3.ZERO, SAUCER, 24); Wild._hull(rec, [Vector3(-17.4, -0.9, -1.5), Vector3(-17.4, -0.9, 1.5), Vector3(-6.9, 3.95, -1.5), Vector3(-6.9, 3.95, 1.5), Vector3(-6.9, 3.3, -1.5), Vector3(-6.9, 3.3, 1.5), Vector3(-17.4, -0.35, -1.5), Vector3(-17.4, -0.35, 1.5)])
			rec.spots.append(Vector3(0, 5.8, 0)); rec.spots.append(Vector3(8.2, 0.4, 0)); rec.trails = [[Vector3(-18.6, 0, 0), Vector3(-17.0, 0.0, 0), Vector3(-12.0, 1.9, 0), Vector3(-7.2, 4.1, 0), Vector3(0, 5.4, 0)]]

# ---------------------------------------------------------------- what you see

static func draw(k: Kit, what: String) -> void:
	match what.get_slice("_", 0):
		"horn": k.whole = load("res://models/SM_Horn_%s.res" % what.get_slice("_", 1)); k.lamps.append([({"a": Vector3(-4, 8, -6), "b": Vector3(-3, 7, -5), "c": Vector3(-3, 8, -6), "d": Vector3(-3, 7, -5), "e": Vector3(-0.8, 1.6, -1.6), "s": Vector3(0, 1.2, -12.6), "f": Vector3(0, -1.3, 0)} as Dictionary).get(what.get_slice("_", 1), Vector3(0, 3, 0)), 0.5 if what in ["horn_e", "horn_t"] else 0.9])
		"monolith": _monolith(k, what)
		"haunch": _haunch(k, Built.bridge(what))
		"ledge": _ledge(k)
		"gate": _gate(k)
		"truss": _truss(k, num(what, 1, 200) * 0.1)
		"slim": _slim(k, num(what, 1, 200) * 0.1)
		"rope": _rope(k, num(what, 1, 200) * 0.1)
		"tendril": _grown(k, _tendril_tubes(what), Parts.solid(k.shell_col), SHELL, 0.07)
		"root": _grown(k, _root_tubes(what), Parts.solid(k.root_col), Kit.ROCK, 0.20, 16, 4, 1.6)
		"flare": _flare(k, float(num(what, 1, 34)))
		"fin": _fin(k, what)
		"saucer": _saucer(k)
