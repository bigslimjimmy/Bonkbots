class_name Homes
## Who lives there now. People: low houses of timber, glass and field stone under wide flat roofs, sun on top and grass on top of that. The others:
## domes and pyramids, grown rather than built, with a light wherever something in them is awake. Both are small beside what they stand in, and new.
##
## cfg.vista.homes: [{who = "human" | "xeno", at = [x, z], r = metres, n = how many, seed, lo, hi, trees, turn}], with lo and hi the heights to look for a floor between:
## any deck, ledge or roof of a ruin will do, and the land where there is none. cfg.vista.craft: [[what, x, metres over the land, z, turn, pitch, scale, roll]].
## Scenery like the ruins themselves: drawn with their light (shaders/home.gdshader), one draw for each kind of house.

const PLASTER := 0; const BOARD := 1; const GLASS := 2; const STONE := 3; const SEDUM := 4; const SOLAR := 5; const CONC := 6; const IRON := 7; const LEAF := 8; const BARK := 9
const SHELL := 10; const LAMP := 11; const WATER := 12; const PAINT := 13; const PLANK := 14; const GREENHOUSE := 15; const WIND := 16; const HULL := 17; const CARD := 18; const PANE := 19
const I := Transform3D.IDENTITY
const HUMAN := ["pavilion", "butterfly", "stack", "aframe", "patio"]; const XENO := ["dome", "domes", "pyramid", "terrace", "pod"]
const PAINTS := ["d9a02c", "c8512c", "2f7f86", "e8e0cc", "5c7a4a", "d06a3a", "3b5f86"]       # one panel by every front door
static func c(hex: String) -> Color: return Parts.solid(hex)
static var _made := {}
static var fresh := false # dev: make everything anew, whatever is kept in models/

# ---------------------------------------------------------------- tools

static func box(b: Parts.Builder, at: Vector3, s: Vector3, kind: int, col: Color, rot := Vector3.ZERO, xf := I) -> void: Built.cube(b, xf, at, s, col, Vector2(kind, 0.0), rot)
## A flat piece with corners given in order and, for each, where it is on the wall: metres along, metres below the roof (negative).
static func face(b: Parts.Builder, P: Array, T: Array, n: Vector3, kind: int, col: Color, over := 0.0) -> void:
	for i in range(1, P.size() - 1):
		var q := [0, i, i + 1]; var g := ((P[i] as Vector3) - (P[0] as Vector3)).cross((P[i + 1] as Vector3) - (P[0] as Vector3))
		if g.dot(n) > 0.0: q = [0, i + 1, i]
		for k: int in q: b.v.append(P[k]); b.n.append(n); b.c.append(col); b.uv.append(Vector2(kind, over)); b.uv2.append(T[k])
## An upright wall. f: the middle of its top edge, z out. The room behind glass is as high as the wall, and its light as likely to be on as `on`.
static func wall(b: Parts.Builder, f: Transform3D, w: float, h: float, kind: int, col: Color, over: float, on := 1.0) -> void:
	var P := []; var T := []; var k := Color(h * 0.1, 0, 0, on) if kind == GLASS else col
	for q: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, -1), Vector2(-0.5, -1)]: P.append(f * Vector3(q.x * w, q.y * h, 0)); T.append(Vector2(q.x * w + f.origin.x + f.origin.z, q.y * h))
	face(b, P, T, f.basis.z.normalized(), kind, k, over)
static func side(x: float, y: float, z: float, turn: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))
## Front, right, back and left of a room standing on y0: [kind, colour] each, or null to leave it open.
static func walls(b: Parts.Builder, at: Vector3, s: Vector3, K: Array, over: Array) -> void:
	for i in 4:
		if K[i] == null: continue
		var o: Vector3 = [Vector3(0, 0, s.z * 0.5), Vector3(s.x * 0.5, 0, 0), Vector3(0, 0, -s.z * 0.5), Vector3(-s.x * 0.5, 0, 0)][i]; var e := at + o; var w := s.x if i % 2 == 0 else s.z
		wall(b, side(e.x, at.y + s.y, e.z, i * 90.0), w, s.y, K[i][0], K[i][1] if K[i][1] is Color else Color.WHITE, over[i])
		if K[i][0] == GLASS: bars(b, side(e.x, at.y + s.y, e.z, i * 90.0), w, s.y)
static func bars(b: Parts.Builder, f: Transform3D, w: float, h: float, step := 1.9) -> void:
	var n := maxi(1, roundi(w / step)); for i in n + 1: box(b, Vector3((i / float(n) - 0.5) * w, -h * 0.5, 0.02), Vector3(0.07, h, 0.13), IRON, c("2c2a28"), Vector3.ZERO, f)
static func pipe(b: Parts.Builder, p: Vector3, q: Vector3, w: float, kind: int, col: Color) -> void: Built.strut(b, p, q, w, col, Vector2(kind, 0))
static func lamp(b: Parts.Builder, at: Vector3, n: Vector3, r: float, col: Color) -> void:
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]: b.v.append(at); b.n.append(n); b.c.append(col); b.uv.append(Vector2(LAMP, r)); b.uv2.append(q)
## A lump of leaves, or of anything else that is round and not quite.
static func blob(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, r: Vector3, col: Color, kind := LEAF, rough := 0.18, segs := 9, rows := 6) -> void:
	var L := []; var o := rng.randf() * TAU
	for i in rows + 1:
		var e := (i / float(rows) - 0.5) * PI * 0.97; var row := PackedVector3Array()
		for q in segs: var a := q * TAU / segs + o; var k := 1.0 + rng.randf_range(-rough, rough); row.append(at + Vector3(cos(a) * cos(e) * r.x, sin(e) * r.y, sin(a) * cos(e) * r.z) * k)
		L.append(row)
	b.skin(L, col, Vector2(kind, 0), I, false)
## A crown of photographed leaves round a dark heart. mid: the middle of the whole tree, which decides how much light gets there. cell: which picture (tex/leaves.res).
static func tuft(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, r: Vector3, mid: Vector3, n := 9, cells_ := [6, 0], tone := 1.0) -> void:
	blob(b, rng, at, r * 0.66, Color(0.30 * tone, 0.30 * tone, 0.30 * tone, 0), LEAF, 0.15, 6, 4)
	for i in n:
		var a := i * 2.4 + rng.randf() * 0.5; var u := 1.0 - 2.0 * (i + 0.5) / n; var d := Vector3(cos(a) * sqrt(1.0 - u * u), u, sin(a) * sqrt(1.0 - u * u)); var p := at + d * r * 0.72; var out := ((p - mid).normalized() + Vector3.UP * 0.35).normalized(); var see := clampf(0.50 + out.y * 0.34 + rng.randf() * 0.16, 0.2, 1.0); var w := (r.x + r.y + r.z) / 3.0 * rng.randf_range(1.15, 1.6)
		var z := (d + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.35).normalized(); var x := z.cross(Vector3(0.1, 1, 0.2)).normalized(); var bs := Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), rng.randf() * TAU); card(b, Transform3D(bs, p), w, w, cells_[i % cells_.size()], out, Color(tone, tone, tone, see))
static func card(b: Parts.Builder, f: Transform3D, w: float, h: float, cell: int, n: Vector3, col: Color) -> void:
	for q: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]: b.v.append(f * Vector3(q.x * w, q.y * h, 0)); b.n.append(n); b.c.append(col); b.uv.append(Vector2(CARD, cell)); b.uv2.append(Vector2(q.x + 0.5, 0.5 - q.y))
static func shrub(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, r: Vector3) -> void: tuft(b, rng, at, r, at - Vector3.UP * r.y, 7, [4, 0, 6])
static func legs(b: Parts.Builder, w: float, d: float, y: float, deep: float, col: Color) -> void: # what a terrace stands on where the ground falls away
	for x: float in [-0.5, 0.0, 0.5]: for z: float in [-0.5, 0.5]: box(b, Vector3(x * w, y - deep * 0.5, z * d), Vector3(0.28, deep, 0.28), IRON, col)
static func rail(b: Parts.Builder, P: Array, h := 1.0) -> void:
	for i in P.size() - 1:
		var p: Vector3 = P[i]; var q: Vector3 = P[i + 1]; var n := maxi(1, int(p.distance_to(q) / 1.8)); pipe(b, p + Vector3.UP * h, q + Vector3.UP * h, 0.07, BOARD, c("8a5a34")); pipe(b, p + Vector3.UP * h * 0.5, q + Vector3.UP * h * 0.5, 0.03, IRON, c("2c2a28"))
		for k in n + 1: var e := p.lerp(q, k / float(n)); pipe(b, e, e + Vector3.UP * h, 0.05, IRON, c("2c2a28"))

# ---------------------------------------------------------------- people

const WHITE := "b9b4a8"; const CEDAR := "8f5834"; const DARKWOOD := "5a3822"; const ROCKS := "9a8e7c"; const PAVE := "9c968a"; const ENAMEL := "b4aea2"
## The flat roof they all share: a thin white edge, boards under it, grass on top.
static func roof(b: Parts.Builder, at: Vector3, w: float, d: float, grass := true, edge := WHITE) -> void:
	box(b, at + Vector3(0, 0.15, 0), Vector3(w, 0.30, d), PLASTER, c(edge)); box(b, at + Vector3(0, -0.012, 0), Vector3(w - 0.1, 0.02, d - 0.1), PLANK, c(CEDAR))
	if grass: box(b, at + Vector3(0, 0.36, 0), Vector3(w - 0.7, 0.16, d - 0.7), SEDUM, c("ffffff"))
static func cells(b: Parts.Builder, at: Vector3, n: int, tilt := 0.34, step := 2.15) -> void:
	for i in n: var x := (i - (n - 1) * 0.5) * step; box(b, at + Vector3(x, 0.55, 0), Vector3(2.0, 0.06, 3.0), SOLAR, c("ffffff"), Vector3(tilt, 0, 0)); pipe(b, at + Vector3(x, 0, -1.2), at + Vector3(x, 0.95, -1.2), 0.06, IRON, c("8d9296"))
static func chimney(b: Parts.Builder, at: Vector3, s: Vector3) -> void: box(b, at + Vector3(0, s.y * 0.5, 0), s, STONE, c(ROCKS)); box(b, at + Vector3(0, s.y + 0.06, 0), Vector3(s.x + 0.16, 0.12, s.z + 0.16), CONC, c(PAVE)); box(b, at + Vector3(0, s.y + 0.35, 0), Vector3(s.x * 0.5, 0.5, s.z * 0.4), IRON, c("2c2a28"))
static func terrace(b: Parts.Builder, at: Vector3, w: float, d: float, kind := PLANK) -> void: box(b, at + Vector3(0, -0.10, 0), Vector3(w, 0.20, d), kind, c(CEDAR if kind == PLANK else PAVE)); box(b, at + Vector3(0, -0.30, 0), Vector3(w - 0.5, 0.24, d - 0.5), IRON, c("3a3632"))
static func chair(b: Parts.Builder, at: Vector3, turn: float, col: String) -> void:
	var f := Transform3D(Basis(Vector3.UP, turn), at); box(b, Vector3(0, 0.36, 0.1), Vector3(0.7, 0.10, 0.8), HULL, c(col), Vector3(0.12, 0, 0), f); box(b, Vector3(0, 0.75, -0.38), Vector3(0.7, 0.8, 0.09), HULL, c(col), Vector3(-0.35, 0, 0), f); for s: float in [-0.3, 0.3]: pipe(b, f * Vector3(s, 0, -0.35), f * Vector3(s, 0.36, 0.3), 0.04, IRON, c("2c2a28"))

static func _pavilion(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # one long room, all glass to the front, with a wall of stone run through it
	var L := 19.0; var D := 8.4; var H := 2.9; var y := 0.45
	box(b, Vector3(0, -2.6, 0), Vector3(L + 0.6, 5.6, D + 0.4), STONE, c("8d8272")); box(b, Vector3(0, 0.32, 0), Vector3(L + 1.6, 0.26, D + 1.2), CONC, c(PAVE)); terrace(b, Vector3(-2.0, y, D * 0.5 + 2.6), L * 0.72, 5.0); legs(b, L * 0.68, 4.4, 0.1, 6.0, c("3a3632"))
	walls(b, Vector3(-1.2, y, 0), Vector3(L - 2.4, H, D), [[GLASS, null], [STONE, c(ROCKS)], [BOARD, c(CEDAR)], [GLASS, null]], [2.2, 1.0, 1.1, 2.4]); wall(b, side(L * 0.5 - 2.38, y + H, 0.8, 90.0), 2.4, H - 0.4, PAINT, c(WHITE), 1.6)
	roof(b, Vector3(0.4, y + H, 0.5), L + 4.4, D + 3.6); for i in 6: box(b, Vector3(-L * 0.5 + 0.6 + i * 3.5, y + H - 0.16, 0.5), Vector3(0.14, 0.30, D + 3.9), BOARD, c(DARKWOOD)); if i % 2 == 0: box(b, Vector3(-L * 0.5 + 0.6 + i * 3.5, y + H * 0.5, D * 0.5 + 1.9), Vector3(0.13, H, 0.13), IRON, c("2c2a28"))
	chimney(b, Vector3(2.4, -0.5, -0.6), Vector3(0.9, H + 3.4, D + 0.6)); cells(b, Vector3(-4.6, y + H + 0.42, -0.6), 5); box(b, Vector3(L * 0.5 + 1.0, 0.36, 1.0), Vector3(4.6, 0.10, 6.4), CONC, c(PAVE))
	chair(b, Vector3(-5.6, y, D * 0.5 + 2.6), 0.5, "d9a02c"); chair(b, Vector3(-3.6, y, D * 0.5 + 2.9), -0.3, "2f7f86"); shrub(b, rng, Vector3(4.9, 0.8, D * 0.5 + 1.4), Vector3(1.5, 0.8, 0.8)); lamp(b, Vector3(L * 0.5 - 1.6, y + H - 0.5, D * 0.5 + 0.3), Vector3(0, 0, 1), 0.13, Parts.glow("ffc98a"))

static func _butterfly(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # a roof like two wings: the rain runs to the middle and is kept
	var D := 9.0; var y := 0.45; var V := -2.2; var lo := 2.75; var S := [-9.0, -5.6, V, 2.2, 6.0, 9.6]; var h := func(x: float) -> float: return lo + (V - x) * 0.20 if x < V else lo + (x - V) * 0.24
	box(b, Vector3(0.3, -2.6, 0), Vector3(19.4, 5.6, D + 0.4), STONE, c("8d8272")); box(b, Vector3(0.3, 0.32, 0), Vector3(20.6, 0.26, D + 1.4), CONC, c(PAVE)); terrace(b, Vector3(4.6, y, D * 0.5 + 2.4), 10.0, 4.6); legs(b, 9.2, 4.0, 0.1, 6.0, c("3a3632"))
	for z: float in [1.0, -1.0]:
		for i in S.size() - 1:
			var x0: float = S[i]; var x1: float = S[i + 1]; var h0: float = h.call(x0); var h1: float = h.call(x1); var kind := GLASS if z > 0.0 and i != 1 else (STONE if i == 1 else BOARD); var low := 0.0
			face(b, [Vector3(x0, y + h0, z * D * 0.5), Vector3(x1, y + h1, z * D * 0.5), Vector3(x1, y + low, z * D * 0.5), Vector3(x0, y + low, z * D * 0.5)], [Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, -h1), Vector2(x0, -h0)], Vector3(0, 0, z), kind, Color(0.3, 0, 0, 1) if kind == GLASS else c(ROCKS if kind == STONE else CEDAR), 1.9 if z > 0.0 else 1.0)
			box(b, Vector3(x0, y + h0 * 0.5, z * (D * 0.5 + 0.03)), Vector3(0.10, h0, 0.14), IRON, c("2c2a28")); if kind == GLASS: box(b, Vector3((x0 + x1) * 0.5, y + minf(h0, h1) * 0.5, z * (D * 0.5 + 0.02)), Vector3(0.06, minf(h0, h1), 0.10), IRON, c("2c2a28")); box(b, Vector3((x0 + x1) * 0.5, y + 2.3, z * (D * 0.5 + 0.02)), Vector3(x1 - x0, 0.08, 0.10), IRON, c("2c2a28"))
	wall(b, side(-9.0, y + h.call(-9.0), 0, -90.0), D, h.call(-9.0), PAINT, c(WHITE), 1.2); wall(b, side(9.6, y + h.call(9.6), 0, 90.0), D, h.call(9.6), GLASS, c(WHITE), 1.9); bars(b, side(9.6, y + h.call(9.6), 0, 90.0), D, h.call(9.6))
	for e: Array in [[-10.3, V, -1.0], [V, 11.8, 1.0]]:
		var x0: float = e[0]; var x1: float = e[1]; var h0: float = h.call(x0); var h1: float = h.call(x1); var mid := Vector3((x0 + x1) * 0.5, y + (h0 + h1) * 0.5, 0.4); var len_ := Vector2(x1 - x0, h1 - h0).length(); var f := Transform3D(Basis(Vector3(0, 0, 1), atan2(h1 - h0, x1 - x0)), mid)
		box(b, Vector3(0, 0.16, 0), Vector3(len_ + 0.1, 0.28, D + 3.2), PLASTER, c(WHITE), Vector3.ZERO, f); box(b, Vector3(0, 0.0, 0), Vector3(len_ - 0.1, 0.03, D + 3.0), PLANK, c(CEDAR), Vector3.ZERO, f)
		if x0 == V: for i in 5: for k in 2: box(b, Vector3(-4.6 + i * 2.3, 0.36, -2.0 + k * 3.3), Vector3(2.15, 0.06, 3.1), SOLAR, c("ffffff"), Vector3.ZERO, f)
		else: box(b, Vector3(0, 0.34, 0), Vector3(len_ - 0.8, 0.14, D + 2.4), SEDUM, c("ffffff"), Vector3.ZERO, f)
	box(b, Vector3(V, y + lo + 0.10, 0.4), Vector3(0.5, 0.30, D + 3.8), IRON, c("3a3632")); shrub(b, rng, Vector3(-7.4, 0.8, D * 0.5 + 1.2), Vector3(1.4, 0.9, 0.8)); chair(b, Vector3(5.2, y, D * 0.5 + 2.4), 0.2, "c8512c"); lamp(b, Vector3(1.9, y + 2.5, D * 0.5 + 0.2), Vector3(0, 0, 1), 0.13, Parts.glow("ffc98a"))

static func _stack(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # two boxes, the upper one pushed out over nothing
	var y := 0.4; var H := 2.9
	box(b, Vector3(-2.0, -2.6, 0), Vector3(10.6, 5.6, 8.4), STONE, c("8d8272")); box(b, Vector3(0.6, 0.28, 0.6), Vector3(17.0, 0.24, 10.6), CONC, c(PAVE)); legs(b, 16.4, 9.8, 0.2, 6.0, c("3a3632"))
	walls(b, Vector3(-2.0, y, 0), Vector3(10.0, H, 7.8), [[GLASS, null], [STONE, c(ROCKS)], [STONE, c(ROCKS)], [PLASTER, c(WHITE)]], [1.6, 4.8, 0.5, 0.6]); wall(b, side(-5.4, y + 2.4, 3.94, 0.0), 1.1, 2.4, PAINT, c(WHITE), 1.6)
	var u := y + H + 0.34; box(b, Vector3(2.0, u - 0.17, 0.4), Vector3(16.6, 0.34, 9.0), PLASTER, c(WHITE)); box(b, Vector3(2.0, u - 0.36, 0.4), Vector3(16.4, 0.04, 8.8), PLANK, c(CEDAR))
	walls(b, Vector3(2.8, u, -0.5), Vector3(14.4, 2.75, 6.6), [[GLASS, null], [GLASS, null], [BOARD, c(CEDAR)], [BOARD, c(CEDAR)]], [1.7, 1.3, 0.7, 0.8]); roof(b, Vector3(2.9, u + 2.75, 0.0), 17.0, 9.2); cells(b, Vector3(4.0, u + 3.2, -1.0), 4)
	wall(b, side(-1.0, u + 2.75, 2.84, 0.0), 2.6, 2.75, BOARD, c(CEDAR), 1.7); rail(b, [Vector3(-6.1, u, -3.9), Vector3(-6.1, u, 4.7), Vector3(10.1, u, 4.7), Vector3(10.1, u, -3.9)])
	for s: float in [-1.0, 1.0]: pipe(b, Vector3(8.4, 0.2, s * 2.6), Vector3(8.4 + s * 0.0, u - 0.3, s * 3.6 - 0.2), 0.20, IRON, c("2c2a28"))
	for i in 9: box(b, Vector3(-7.6, y + i * 0.34, 3.4 - i * 0.62), Vector3(1.5, 0.08, 0.5), PLANK, c(CEDAR))
	chimney(b, Vector3(-4.6, -0.4, -3.4), Vector3(2.0, 8.4, 0.9)); shrub(b, rng, Vector3(3.9, 0.9, 1.2), Vector3(1.0, 1.0, 1.0)); shrub(b, rng, Vector3(-4.0, u + 0.5, -2.2), Vector3(0.9, 0.6, 0.7)); lamp(b, Vector3(3.4, y + H - 0.2, 2.2), Vector3(0, -1, 0), 0.15, Parts.glow("ffc98a"))

static func _aframe(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # a roof that goes all the way down
	var W := 9.4; var H := 8.2; var D := 11.5; var y := 0.5; var half := W * 0.5; var q := Vector2(half, H).length(); var a := atan2(H, half)
	box(b, Vector3(0, -2.6, 0), Vector3(W + 0.4, 5.6, D), STONE, c("8d8272")); terrace(b, Vector3(0, y, 1.6), W + 2.6, D + 6.0); legs(b, W + 2.0, D + 5.2, 0.1, 6.0, c("3a3632"))
	for s: float in [-1.0, 1.0]:
		var f := Transform3D(Basis(Vector3(0, 0, 1), -s * a), Vector3(s * half * 0.5, y + H * 0.5, 0.5)); box(b, Vector3(0, 0.16 * 1.0, 0), Vector3(q + 0.9, 0.30, D + 2.6), BOARD if s < 0.0 else PLASTER, c(DARKWOOD if s < 0.0 else WHITE), Vector3.ZERO, f)
		if s > 0.0: for i in 4: for k in 3: box(b, Vector3(-2.9 + k * 2.15, 0.36, -4.0 + i * 2.9), Vector3(2.0, 0.06, 2.7), SOLAR, c("ffffff"), Vector3.ZERO, f)
		else: for i in 3: box(b, Vector3(-0.6 + i * 2.1, 0.36, 0), Vector3(1.1, 0.14, D + 1.6), SEDUM, c("ffffff"), Vector3.ZERO, f)
	for z: float in [1.0, -1.0]:
		var zz := z * D * 0.5; var kind := GLASS if z > 0.0 else BOARD; face(b, [Vector3(-half, y, zz), Vector3(half, y, zz), Vector3(0, y + H, zz)], [Vector2(-half, -2.9), Vector2(half, -2.9), Vector2(0, 5.3)] if z > 0.0 else [Vector2(-half, -H), Vector2(half, -H), Vector2(0, 0)], Vector3(0, 0, z), kind, Color(0.29, 0, 0, 1) if z > 0.0 else c(CEDAR), 0.0)
		if z > 0.0: for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]: var t := H * (1.0 - absf(x) / half); box(b, Vector3(x, y + t * 0.5, zz + 0.02), Vector3(0.09, t, 0.14), IRON, c("2c2a28"))
	box(b, Vector3(0, y + 2.95, D * 0.5 + 0.6), Vector3(W * 0.62, 0.22, 1.5), PLANK, c(CEDAR)); rail(b, [Vector3(-W * 0.27, y + 3.05, D * 0.5 + 1.25), Vector3(W * 0.27, y + 3.05, D * 0.5 + 1.25)], 0.9); chimney(b, Vector3(2.3, 2.0, -2.0), Vector3(1.1, 7.4, 0.9))
	chair(b, Vector3(-3.6, y, D * 0.5 + 2.4), 0.4, "2f7f86"); shrub(b, rng, Vector3(4.4, y + 0.5, D * 0.5 + 3.0), Vector3(0.8, 0.7, 0.8)); lamp(b, Vector3(0, y + 2.6, D * 0.5 + 0.2), Vector3(0, 0, 1), 0.14, Parts.glow("ffc98a"))

static func _patio(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # rooms round a garden, and a pool that waters it
	var y := 0.4; var H := 2.75
	box(b, Vector3(0, -2.6, 0), Vector3(18.6, 5.6, 16.0), STONE, c("8d8272")); box(b, Vector3(0, 0.28, 0), Vector3(19.4, 0.24, 17.0), CONC, c(PAVE)); legs(b, 19.0, 16.4, 0.2, 6.0, c("3a3632"))
	walls(b, Vector3(0, y, -5.0), Vector3(18.0, H, 6.0), [[GLASS, null], [PLASTER, c(WHITE)], [BOARD, c(CEDAR)], [PAINT, c(WHITE)]], [1.9, 0.9, 0.9, 0.9]); roof(b, Vector3(0, y + H, -4.6), 20.0, 8.4)
	walls(b, Vector3(-6.2, y, 3.0), Vector3(5.6, H, 10.0), [[GLASS, null], [GLASS, null], null, [STONE, c(ROCKS)]], [1.5, 1.6, 0.0, 0.8]); roof(b, Vector3(-5.9, y + H + 0.02, 3.9), 8.0, 9.0, true); cells(b, Vector3(3.6, y + H + 0.42, -5.2), 5)
	box(b, Vector3(3.6, 0.46, 2.6), Vector3(8.4, 0.16, 3.4), CONC, c(WHITE)); box(b, Vector3(3.6, 0.50, 2.6), Vector3(7.8, 0.10, 2.8), WATER, c("1d5a5c")); box(b, Vector3(9.0, 1.3, 2.4), Vector3(0.35, 2.0, 10.0), STONE, c(ROCKS))
	box(b, Vector3(-1.0, 0.8, 0.6), Vector3(0.24, 0.9, 0.24), BARK, c("6a5240")); shrub(b, rng, Vector3(6.8, 1.6, 6.2), Vector3(1.5, 1.6, 1.4)); shrub(b, rng, Vector3(5.0, 0.9, 6.8), Vector3(1.6, 0.7, 0.9)); chair(b, Vector3(0.6, 0.4, 5.0), 0.6, "d9a02c"); chair(b, Vector3(2.4, 0.4, 5.4), 0.1, "e8e0cc"); chimney(b, Vector3(-3.0, 0.0, -5.6), Vector3(1.0, 5.0, 2.4)); lamp(b, Vector3(3.6, 0.62, 2.6), Vector3.UP, 0.2, Parts.glow("9fe8e0", 1.0))

static func _hall(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # where the village meets: a folded roof over one big room
	var n := 7; var P := 4.4; var L := n * P; var D := 15.0; var y := 0.5; var lo := 4.0; var hi := 6.0
	box(b, Vector3(0, -3.0, 0), Vector3(L, 6.4, D), STONE, c("8d8272")); box(b, Vector3(0, 0.34, 3.0), Vector3(L + 6.0, 0.32, D + 12.0), CONC, c(PAVE)); legs(b, L + 5.4, D + 11.0, 0.2, 7.0, c("3a3632"))
	for i in n:
		var x := (i - (n - 1) * 0.5) * P
		for z: float in [1.0, -1.0]:
			var zz := z * D * 0.5; var g := z > 0.0 or i % 3 != 1; face(b, [Vector3(x - P * 0.5, y, zz), Vector3(x + P * 0.5, y, zz), Vector3(x + P * 0.5, y + lo, zz), Vector3(x, y + hi, zz), Vector3(x - P * 0.5, y + lo, zz)], [Vector2(x - P * 0.5, -lo), Vector2(x + P * 0.5, -lo), Vector2(x + P * 0.5, 0), Vector2(x, hi - lo), Vector2(x - P * 0.5, 0)], Vector3(0, 0, z), GLASS if g else BOARD, Color(lo * 0.1, 0, 0, 1) if g else c(CEDAR), 2.6)
			box(b, Vector3(x - P * 0.5, y + lo * 0.5, zz + z * 0.05), Vector3(0.22, lo, 0.34), PLASTER, c(WHITE)); box(b, Vector3(x, y + 2.6, zz + z * 0.03), Vector3(P, 0.12, 0.14), IRON, c("2c2a28")); box(b, Vector3(x, y + hi * 0.5, zz + z * 0.02), Vector3(0.08, hi, 0.12), IRON, c("2c2a28"))
		for s: float in [-1.0, 1.0]: var w := Vector2(P * 0.5, hi - lo).length(); var f := Transform3D(Basis(Vector3(0, 0, 1), -s * atan2(hi - lo, P * 0.5)), Vector3(x + s * P * 0.25, y + (lo + hi) * 0.5, 0.6)); box(b, Vector3(0, 0.12, 0), Vector3(w + 0.06, 0.22, D + 5.2), PLASTER, c(WHITE), Vector3.ZERO, f); box(b, Vector3(0, 0.25, -0.4), Vector3(w - 0.5, 0.05, D + 3.0), SOLAR if s > 0.0 else SEDUM, c("ffffff"), Vector3.ZERO, f)
	for s: float in [-1.0, 1.0]: wall(b, side(s * L * 0.5, y + lo, 0, s * 90.0), D, lo, STONE, c(ROCKS), 0.5)
	box(b, Vector3(-L * 0.22, 0.58, D * 0.5 + 6.0), Vector3(12.0, 0.2, 5.0), CONC, c(WHITE)); box(b, Vector3(-L * 0.22, 0.63, D * 0.5 + 6.0), Vector3(11.2, 0.14, 4.2), WATER, c("1d5a5c")); for i in 6: lamp(b, Vector3(-L * 0.45 + i * L * 0.18, y + 3.4, D * 0.5 + 1.2), Vector3.DOWN, 0.16, Parts.glow("ffc98a"))
	for i in 3: box(b, Vector3(L * 0.12 + i * 4.0, 0.75, D * 0.5 + 6.2), Vector3(2.6, 0.5, 2.6), CONC, c(WHITE)); shrub(b, rng, Vector3(L * 0.12 + i * 4.0, 1.6, D * 0.5 + 6.2), Vector3(1.2, 1.0, 1.2))

static func _glasshouse(b: Parts.Builder, _rng: RandomNumberGenerator) -> void: # what they eat
	var L := 22.0; var R := 3.6; var rows := []; box(b, Vector3(0, -2.3, 0), Vector3(L + 0.6, 5.2, R * 2.0 + 0.6), CONC, c(PAVE))
	for z: float in [-0.5, 0.5]:
		var row := PackedVector3Array(); for q in 17: var a := q * PI / 16.0; row.append(Vector3(z * L, 0.3 + sin(a) * R * 1.12, cos(a) * R))
		rows.append(row)
	for q in 16: var p: Vector3 = rows[0][q]; var r: Vector3 = rows[0][q + 1]; var n := Vector3(0, (p.y + r.y) * 0.5 - 0.3, (p.z + r.z) * 0.5).normalized(); var s := q * R * PI / 16.0; face(b, [p, rows[1][q], rows[1][q + 1], r], [Vector2(0, s), Vector2(L, s), Vector2(L, s + R * PI / 16.0), Vector2(0, s + R * PI / 16.0)], n, GREENHOUSE, c("ffffff"))
	for z: float in [-0.5, 0.5]:
		var P := []; var T := []; for q in 17: P.append(Vector3(z * L, rows[0][q].y, rows[0][q].z)); T.append(Vector2(rows[0][q].z + 5.0, rows[0][q].y))
		face(b, P, T, Vector3(signf(z), 0, 0), GREENHOUSE, c("ffffff"))

static func _mill(b: Parts.Builder, _rng: RandomNumberGenerator) -> void: # three curved sails round a mast; they turn in any wind
	box(b, Vector3(0, -1.6, 0), Vector3(1.8, 4.0, 1.8), CONC, c(PAVE)); pipe(b, Vector3(0, 0, 0), Vector3(0, 19.0, 0), 0.34, HULL, c(WHITE)); lamp(b, Vector3(0, 19.3, 0), Vector3.UP, 0.16, Parts.glow("ff6a4a"))
	for s in 3:
		for h: float in [8.2, 13.0, 17.8]: var a := s * TAU / 3.0 + (h - 8.0) * 0.15 + 0.17; var r := 2.3 * (0.72 + 0.28 * sin((h - 8.0) * 0.1 * PI)); pipe(b, Vector3(0, h, 0), Vector3(cos(a) * r, h, sin(a) * r), 0.10, WIND, c(WHITE))
	for s in 3:
		for i in 10:
			var P := []; var T := []; var m := Vector3.ZERO
			for e: Array in [[i / 10.0, 0.0], [i / 10.0, 0.34], [(i + 1) / 10.0, 0.34], [(i + 1) / 10.0, 0.0]]:
				var a: float = s * TAU / 3.0 + float(e[0]) * 1.5 + float(e[1]); var r := 2.3 * (0.72 + 0.28 * sin(float(e[0]) * PI)); P.append(Vector3(cos(a) * r, 8.0 + float(e[0]) * 10.0, sin(a) * r)); T.append(Vector2(e[1], e[0])); m += P[-1] * 0.25
			face(b, P, T, Vector3(m.x, 0, m.z).normalized(), WIND, c(WHITE))

# ---------------------------------------------------------------- what grows

static func _tree(b: Parts.Builder, rng: RandomNumberGenerator, what: String) -> void:
	if what in ["stilt", "stilt2", "stilt3", "snag", "reeds", "fern", "pads"]: Thicket.tree(b, rng, what); return
	match what:
		"cypress":
			pipe(b, Vector3(0, -1.5, 0), Vector3(0, 2.0, 0), 0.30, BARK, c("6a5240")); blob(b, rng, Vector3(0, 5.6, 0), Vector3(0.85, 4.6, 0.85), Color(0.28, 0.30, 0.28, 0), LEAF, 0.10, 7, 6)
			for i in 30: var a := i * 2.4; var t := (i + 0.5) / 30.0; var k := 1.15 * pow(sin(pow(t, 0.72) * PI), 0.6) + 0.12; var d := Vector3(cos(a), 0, sin(a)); card(b, Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.9 + t * 9.6, 0) + d * k * 0.75), 1.5, 2.2, 6, (d + Vector3.UP * 0.3).normalized(), Color(0.62, 0.72, 0.62, 0.55 + 0.4 * t))
		"pine": # an umbrella on a long stem
			pipe(b, Vector3(0, -2.0, 0), Vector3(0.5, 4.6, 0.2), 0.42, BARK, c("7a5a44")); pipe(b, Vector3(0.5, 4.6, 0.2), Vector3(0.2, 9.0, -0.1), 0.34, BARK, c("7a5a44"))
			for i in 7: var a := i * 2.4; var r := 0.6 + i * 0.52; var p := Vector3(cos(a) * r, 9.4 + rng.randf_range(-0.3, 0.7) - r * 0.16, sin(a) * r); pipe(b, Vector3(0.3, 7.4, 0), p, 0.12, BARK, c("7a5a44")); tuft(b, rng, p, Vector3(2.3, 1.0, 2.3) * rng.randf_range(0.85, 1.15), Vector3(0.3, 7.6, 0), 11, [1, 6], 0.80)
		"oak":
			pipe(b, Vector3(0, -2.0, 0), Vector3(0.2, 3.4, 0), 0.50, BARK, c("6a5240"))
			for i in 8: var a := i * 2.4; var r := 0.5 + 0.42 * i; var p := Vector3(cos(a) * r, 5.6 + rng.randf_range(-0.8, 1.9) - r * 0.25, sin(a) * r); pipe(b, Vector3(0.1, 2.6, 0), p, 0.16, BARK, c("6a5240")); tuft(b, rng, p, Vector3(2.3, 1.9, 2.3) * rng.randf_range(0.8, 1.15), Vector3(0.1, 4.4, 0), 12)
		"bush": for i in 3: var p := Vector3(rng.randf_range(-1, 1), 0.5, rng.randf_range(-1, 1)); tuft(b, rng, p, Vector3(1.2, 0.9, 1.2) * rng.randf_range(0.7, 1.2), Vector3(0, -0.5, 0), 7, [4, 0, 7], 0.9)
		"parasol": # what the others plant: one thin stem, one broad cap with fringes hanging from its edge
			pipe(b, Vector3(0, -2.0, 0), Vector3(0.3, 7.0, 0.2), 0.26, BARK, c("6a5a74")); var rows := []
			for e: Array in [[7.7, 0.15], [7.5, 1.5], [7.0, 2.9], [6.5, 3.7], [6.6, 2.6], [6.8, 1.2], [6.9, 0.2]]:
				var row := PackedVector3Array(); for q in 12: var a := q * TAU / 12.0; row.append(Vector3(0.3 + cos(a) * float(e[1]), float(e[0]), 0.2 + sin(a) * float(e[1])))
				rows.append(row)
			b.skin(rows, Color(0.5, 0.5, 0.5, 0), Vector2(LEAF, 0), I, false)
			for i in 26: var a := i * 2.4; var r := 4.1 * sqrt((i + 0.5) / 26.0); var n := Vector3(cos(a) * r * 0.22, 1, sin(a) * r * 0.22).normalized(); var x := n.cross(Vector3(0, 0, 1)).normalized(); card(b, Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3(0, 0, 1), a), Vector3(0.3 + cos(a) * r, 8.0 - r * r * 0.085, 0.2 + sin(a) * r)), 2.2, 2.2, [14, 1, 6][i % 3], n, Color(1, 1, 1, 0.95))
			for i in 15: var a := i * TAU / 15.0; var d := Vector3(cos(a), 0, sin(a)); card(b, Transform3D(Basis.looking_at(-d, Vector3.UP), Vector3(0.3, 5.5, 0.2) + d * 3.9), 1.8, 2.3, [11, 3][i % 2], (d + Vector3.UP * 0.4).normalized(), Color(1, 1, 1, 0.8))
			for i in 7: var a := i * TAU / 7.0; lamp(b, Vector3(0.3 + cos(a) * 3.7, 5.3, 0.2 + sin(a) * 3.7), Vector3.DOWN, 0.07, Parts.glow("b48cff"))
		"fan": for i in 9: var a := i * 2.4; var d := Vector3(cos(a), 0, sin(a)); var l := rng.randf_range(1.2, 2.5); card(b, Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.RIGHT, 0.5), d * l * 0.28 + Vector3.UP * l * 0.42), l * 0.9, l, [9, 7, 5][i % 3], (d * 0.4 + Vector3.UP).normalized(), Color(0.55, 0.55, 0.62, 0.8))

# ---------------------------------------------------------------- the others

const BONE := "8b8596"; const DUSK := "3b374a"; const CYAN := "7fe8ff"; const ROSE := "ff9ad8"; const GOLD := "ffd08a"
static func _hue(rng: RandomNumberGenerator) -> Color: var k := rng.randf(); return Parts.glow(CYAN if k < 0.80 else (GOLD if k < 0.93 else ROSE))
## A turned shape with ribs: profile [[y, radius], ...] from the foot up, n ribs, each standing out by `rib` of the radius. sq: 0 round, 1 a square with soft corners.
static func grown(b: Parts.Builder, at: Vector3, prof: Array, col: Color, n := 0, rib := 0.0, sq := 0.0, segs := 32, twist := 0.0) -> void:
	var rows := []
	for e: Array in prof:
		var row := PackedVector3Array(); for q in segs: row.append(at + _skin(e, q * TAU / segs, n, rib, sq, twist))
		rows.append(row)
	b.skin(rows, col, Vector2(SHELL, 0), I, false)
static func _skin(e: Array, a: float, n: int, rib: float, sq: float, twist: float) -> Vector3:
	var r: float = e[1]; if sq > 0.0: r *= lerpf(1.0, 1.0 / pow(pow(absf(cos(a)), 7.0) + pow(absf(sin(a)), 7.0), 1.0 / 7.0), sq)
	if n: r *= 1.0 + rib * pow(absf(cos(a * n * 0.5)), 10.0)
	a += twist * float(e[0]); return Vector3(cos(a) * r, e[0], sin(a) * r)
## Lights over a grown shape: `rows` levels between two heights, about so many metres apart, thinning out towards the top.
static func dots(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, prof: Array, y0: float, y1: float, rows: int, apart: float, fill: float, sq := 0.0, r := 0.085, twist := 0.0) -> void:
	for i in rows:
		var t := (i + 0.5) / rows; var y := lerpf(y0, y1, t); var e := [y, 0.0]; for k in prof.size() - 1: if float(prof[k][0]) <= y and float(prof[k + 1][0]) >= y: e[1] = lerpf(prof[k][1], prof[k + 1][1], inverse_lerp(float(prof[k][0]), float(prof[k + 1][0]), y))
		var n := maxi(3, int(TAU * float(e[1]) / apart)); var run := rng.randf()
		for q in n:
			run = fposmod(run + 0.13, 1.0); if rng.randf() > fill * (1.0 - 0.45 * t) * (1.5 if sin(run * TAU) > 0.0 else 0.35): continue
			var a := (q + 0.5 * (i % 2)) * TAU / n; var p := _skin(e, a, 0, 0.0, sq, twist); lamp(b, at + p * Vector3(1.012, 1.0, 1.012) + Vector3(0, 0.03, 0), Vector3(p.x, 0.5, p.z).normalized(), r * rng.randf_range(0.7, 1.35), _hue(rng))
## A way in: an arch that stands out from the wall, a lit line inside it.
static func porch(b: Parts.Builder, at: Vector3, r: float, turn: float, w: float, h: float, col: Color) -> void:
	var f := Transform3D(Basis(Vector3.UP, turn), at); var rows := []; var n := 9; var gl := Parts.glow(CYAN)
	for z: Array in [[r - w * 1.1, 1.0], [r + w * 0.35, 1.0], [r + w * 0.55, 1.12], [r + w * 0.62, 1.05], [r + w * 0.50, 0.84], [r - w * 0.2, 0.80]]:
		var row := PackedVector3Array(); for q in n: var a := q * PI / (n - 1); row.append(f * Vector3(cos(a) * w * 0.5 * float(z[1]), pow(sin(a), 0.75) * h * float(z[1]) - 0.3, z[0]))
		for q in n: var a := (n - 1 - q) * PI / (n - 1); row.append(f * Vector3(cos(a) * w * 0.5 * float(z[1]) * 0.98, -1.5, z[0]))
		rows.append(row)
	b.skin(rows, col, Vector2(SHELL, 0), I, false); box(b, Vector3(0, h * 0.34, r + w * 0.10), Vector3(w * 0.66, h * 0.86, 0.05), HULL, Parts.solid("1a1426"), Vector3.ZERO, f)
	for q in 9: var a := (q + 0.5) * PI / 9.0; lamp(b, f * Vector3(cos(a) * w * 0.36, pow(sin(a), 0.75) * h * 0.74 - 0.1, r + w * 0.3), f.basis.z, 0.055, gl)

static func _wide(prof: Array, y: float) -> float: # how far out the wall is at a height
	for k in prof.size() - 1: if float(prof[k][0]) <= y and float(prof[k + 1][0]) >= y: return lerpf(prof[k][1], prof[k + 1][1], inverse_lerp(float(prof[k][0]), float(prof[k + 1][0]), y))
	return float(prof[-1][1])
## A place on the wall and which way it faces there.
static func _on(prof: Array, y: float, a: float, sq := 0.0) -> Array:
	var p := _skin([y, _wide(prof, y)], a, 0, 0.0, sq, 0.0); var u := _skin([y + 0.3, _wide(prof, y + 0.3)], a, 0, 0.0, sq, 0.0) - p; var t := _skin([y, _wide(prof, y)], a + 0.05, 0, 0.0, sq, 0.0) - p; var n := u.cross(t).normalized(); return [p, n if n.dot(Vector3(p.x, 0, p.z)) > 0.0 else -n]
## An eye of a window, lit from inside. Flush with the wall.
static func pane(b: Parts.Builder, at: Vector3, n: Vector3, w: float, h: float, col: Color) -> void:
	var x := Vector3.UP.cross(n).normalized(); var y := n.cross(x)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]: b.v.append(at + n * 0.10 + x * q.x * w * 0.5 + y * q.y * h * 0.5); b.n.append(n); b.c.append(col); b.uv.append(Vector2(PANE, 0)); b.uv2.append(q)
## A rib up the wall, standing out of it like the keel of a boat, with lights along one side.
static func rib(b: Parts.Builder, at: Vector3, prof: Array, a: float, y0: float, y1: float, w: float, foot: float, sq := 0.0, lit := 0.8) -> void:
	var P := []; var R := []; var n := 9; var side_ := Vector3(-sin(a), 0, cos(a))
	for i in n: var t := i / (n - 1.0); var y := lerpf(y0, y1, t); var e := _on(prof, maxf(y, 0.05), a, sq); P.append(at + (e[0] as Vector3) * Vector3(1, 0, 1) + Vector3.UP * y + (e[1] as Vector3) * (w * 0.35 + foot * pow(1.0 - t, 4.0))); R.append(w * (1.0 - 0.55 * t))
	b.sweep(P, R, c(DUSK), Vector2(SHELL, 0), I, 5, 1); var d := 0.0
	for i in n - 1:
		var p: Vector3 = P[i]; var q: Vector3 = P[i + 1]; var l := p.distance_to(q)
		while lit > 0.0 and d < l: var o := p.lerp(q, d / l); var m := ((o - at) * Vector3(1, 0.3, 1)).normalized(); d += lit; if o.y > at.y + 0.6: lamp(b, o + side_ * w * 0.9 + m * w * 0.5, m, 0.065, Parts.glow(CYAN))
		d -= l

static func _domeprof(R: float, H: float) -> Array: return [[-4.0, R * 1.02], [0.0, R * 1.06], [H * 0.08, R * 1.01], [H * 0.18, R * 0.985], [H * 0.34, R * 0.94], [H * 0.52, R * 0.85], [H * 0.68, R * 0.72], [H * 0.82, R * 0.55], [H * 0.92, R * 0.38], [H * 0.975, R * 0.25], [H * 1.0, R * 0.19]]
static func dome(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, R: float, H: float, n: int, door := 0.0) -> void:
	var P := _domeprof(R, H); grown(b, at, P, c(BONE), 0, 0.0, 0.0, 32); b.lathe([[H * 0.97, R * 0.27], [H * 1.03, R * 0.24], [H * 1.05, R * 0.17], [H * 0.95, R * 0.12]], 18, c(DUSK), Vector2(SHELL, 0), Transform3D(Basis(), at)); lamp(b, at + Vector3(0, H * 1.0, 0), Vector3.UP, R * 0.085, Parts.glow(CYAN, 1.0))
	var off := PI / 2.0 - door + PI / n # a gap between two ribs for the door
	for i in n:
		var a := off + i * TAU / n; rib(b, at, P, a, -1.0, H * 0.96, R * 0.045, R * 0.10)
		for k: Array in [[0.26, 0.66, 0.9], [0.40, 0.50, 0.7], [0.66, 0.36, 0.6]]:
			if i == n - 1 and k[0] < 0.5: continue
			var e := _on(P, H * float(k[0]), a + PI / n); var w := _wide(P, H * float(k[0])) * TAU / n * float(k[1]); pane(b, at + e[0], e[1], w, clampf(w * 0.20, 0.28, 0.62), _hue(rng) * Color(1, 1, 1, float(k[2]) * rng.randf_range(0.4, 1.0)))
	dots(b, rng, at, P, H * 0.40, H * 0.90, maxi(3, int(H / 1.3)), 1.1, 0.45); porch(b, at, R * 0.98, door, R * 0.42, minf(R * 0.42, 3.4), c(DUSK))
static func _dome(b: Parts.Builder, rng: RandomNumberGenerator) -> void: dome(b, rng, Vector3.ZERO, 8.0, 5.4, 9)
static func _pod(b: Parts.Builder, rng: RandomNumberGenerator) -> void: dome(b, rng, Vector3.ZERO, 4.4, 3.4, 7)
static func _domes(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # a family that grew
	dome(b, rng, Vector3(-3.0, 0, -2.0), 9.0, 6.6, 11, 0.5); dome(b, rng, Vector3(8.6, 0, 1.6), 5.6, 4.2, 8, 0.2); dome(b, rng, Vector3(-9.6, 0, 7.4), 4.6, 3.4, 7, 0.6); dome(b, rng, Vector3(3.6, 0, 9.0), 3.6, 2.8, 7, 0.1)

static func _pyrprof(R: float, H: float, up := 1.0) -> Array: # up: where it is cut off
	var o := []; for e: Array in [[0.0, 1.10], [0.05, 0.98], [0.18, 0.81], [0.36, 0.60], [0.55, 0.405], [0.72, 0.25], [0.86, 0.13], [0.96, 0.055], [1.0, 0.012]]: if float(e[0]) < up: o.append([H * float(e[0]), R * float(e[1])])
	var all := [[0.0, 1.10], [0.05, 0.98], [0.18, 0.81], [0.36, 0.60], [0.55, 0.405], [0.72, 0.25], [0.86, 0.13], [0.96, 0.055], [1.0, 0.012]]; o.append([H * up, R * _wide(all, up)]); o.push_front([-4.0, R * 1.06]); return o
static func pyramid(b: Parts.Builder, rng: RandomNumberGenerator, at: Vector3, R: float, H: float, up: float) -> void: # four soft sides, a keel up each edge, and lights in rows where the floors are
	var P := _pyrprof(R, H, up); var top := H * up; grown(b, at, P, c(BONE), 0, 0.0, 1.0, 40)
	for s in 4:
		rib(b, at, P, PI / 4.0 + s * PI / 2.0, -1.0, top * 0.97, R * 0.030, R * 0.05, 1.0); var a := s * PI / 2.0
		for f in int(top / 3.1):
			var y := 2.0 + f * 3.0; if y > top * 0.9: break
			var w := _wide(P, y) * 2.0; var n := maxi(1, int((w - 2.4) / 2.3))
			for i in n:
				if (s == 1 and f == 0 and absf(i - (n - 1) * 0.5) < 1.2) or rng.randf() < 0.18: continue
				var x := (i - (n - 1) * 0.5) * 2.3; var e := _on(P, y, a + atan2(x, w * 0.5), 1.0); var q := _on(P, y, a, 1.0); pane(b, at + e[0], q[1], 1.9, 0.42, _hue(rng) * Color(1, 1, 1, rng.randf_range(0.35, 1.0)))
	dots(b, rng, at, P, 1.2, top * 0.95, maxi(4, int(top / 1.5)), 1.15, 0.50, 1.0)
static func _pyramid(b: Parts.Builder, rng: RandomNumberGenerator) -> void: pyramid(b, rng, Vector3.ZERO, 9.0, 12.5, 1.0); porch(b, Vector3.ZERO, 8.5, 0.0, 3.4, 3.2, c(DUSK)); lamp(b, Vector3(0, 12.65, 0), Vector3.UP, 0.20, Parts.glow(CYAN))

static func _terrace(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # a pyramid in steps, with a garden on every one
	var R := 12.0; var H := 3.1; var y := 0.0
	for s in 4:
		var r := R * (1.0 - s * 0.235); var P := [[y - (4.0 if s == 0 else 0.2), r * 1.0], [y, r * 1.02], [y + H * 0.30, r * 0.955], [y + H * 0.86, r * 0.90], [y + H * 0.97, r * 0.885], [y + H, r * 0.85]]; grown(b, Vector3.ZERO, P, c(BONE), 0, 0.0, 0.92, 40)
		var top := PackedVector3Array(); for q in 40: top.append(_skin([y + H * 0.995, r * 0.85], q * TAU / 40, 0, 0.0, 0.92, 0.0))
		for q in range(1, 39): b.tri(top[0], top[q], top[q + 1], Vector3(0, y - 5.0, 0), I, c(DUSK), Vector2(SHELL, 0))
		for k in 4:
			rib(b, Vector3.ZERO, P, PI / 4.0 + k * PI / 2.0, y - 0.3, y + H, 0.34, 0.30, 0.92, 0.0); var n := int(r / 1.5)
			for i in n:
				if (s == 0 and k == 1 and absf(i - (n - 1) * 0.5) < 1.2) or rng.randf() < 0.12: continue
				var q := _on(P, y + H * 0.52, k * PI / 2.0 + atan2((i - (n - 1) * 0.5) * 2.1, r), 0.92); var m := _on(P, y + H * 0.52, k * PI / 2.0, 0.92); pane(b, q[0], m[1], 1.75, 0.46, _hue(rng) * Color(1, 1, 1, rng.randf_range(0.4, 1.0)))
		var n := int(r * 3.2)
		for q in n: lamp(b, _skin([y + H + 0.05, r * 0.875], q * TAU / n, 0, 0.0, 0.92, 0.0), Vector3.UP, 0.055, Parts.glow(CYAN if q % 4 else ROSE))
		if s < 3: for q in 16: var p := _skin([y + H + 0.35, r * 0.78], rng.randf() * TAU, 0, 0.0, 0.92, 0.0); tuft(b, rng, p, Vector3(0.9, 0.6, 0.9) * rng.randf_range(0.7, 1.3), p - Vector3.UP, 6, [7, 11, 1])
		y += H
	dome(b, rng, Vector3(0, y - 0.1, 0), 2.5, 2.0, 6, 0.0); porch(b, Vector3.ZERO, R * 0.97, 0.0, 3.8, 3.0, c(DUSK))

static func _temple(b: Parts.Builder, rng: RandomNumberGenerator) -> void: # the big one in the middle. Its top stays where it is without touching the rest
	var R := 18.0; var H := 25.0; var cut_ := 0.66; pyramid(b, rng, Vector3.ZERO, R, H, cut_); var r := R * 0.30; var y := H * cut_
	var P := [[y, r * 0.86], [y + 0.02, r * 0.5], [y + 0.05, 0.02]]; grown(b, Vector3.ZERO, [[y - 0.1, _wide(_pyrprof(R, H, cut_), y - 0.1)], [y + 0.25, r * 0.92], [y + 0.25, r * 0.70], [y - 0.6, r * 0.60], [y - 0.6, 0.05]], c(DUSK), 0, 0.0, 1.0, 40); P.clear()
	for q in 26: lamp(b, _skin([y + 0.35, r * 0.80], q * TAU / 26.0, 0, 0.0, 1.0, 0.0), Vector3.UP, 0.12, Parts.glow(CYAN))
	lamp(b, Vector3(0, y + 0.9, 0), Vector3.UP, 1.3, Parts.glow(CYAN)); var z := y + 2.3; grown(b, Vector3.ZERO, [[z + 0.5, 0.05], [z, r * 0.45], [z + 0.1, r * 0.80], [z + 0.7, r * 0.84], [z + 2.2, r * 0.56], [z + 4.4, r * 0.28], [z + 6.4, r * 0.09], [z + 7.4, 0.03]], c(BONE), 0, 0.0, 1.0, 40)
	for q in 20: lamp(b, _skin([z + 0.45, r * 0.85], q * TAU / 20.0, 0, 0.0, 1.0, 0.0), Vector3.UP, 0.09, Parts.glow(ROSE if q % 5 == 0 else CYAN))
	for s in 4: var a := PI / 4.0 + s * PI / 2.0; dome(b, rng, Vector3(cos(a) * R * 1.5, 0, sin(a) * R * 1.5), 4.6, 3.5, 7, PI / 4.0 + s * PI / 2.0)
	porch(b, Vector3.ZERO, R * 0.96, 0.0, 5.4, 4.6, c(DUSK))

static func _stalk(b: Parts.Builder, _rng: RandomNumberGenerator) -> void: b.sweep([Vector3(0, -1, 0), Vector3(0, 1.6, 0), Vector3(0.1, 2.9, 0), Vector3(0.5, 3.5, 0), Vector3(0.95, 3.4, 0)], [0.13, 0.09, 0.07, 0.05, 0.04], c(DUSK), Vector2(SHELL, 0), I, 6, 2); lamp(b, Vector3(1.0, 3.25, 0), Vector3.DOWN, 0.17, Parts.glow(CYAN))

# ---------------------------------------------------------------- what flies, and who walks

## People's: a working boat with its engines on the ends of a wing. Nose towards +z.
static func _hopper(b: Parts.Builder, _rng: RandomNumberGenerator) -> void:
	var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); b.soft = true
	b.loft([[-7.2, 0.7, 0.8, 0.5, 0, -0.9], [-6.4, 1.2, 1.2, 0.7, 0, -0.5], [-3.0, 1.7, 1.55, 0.8, 0, -0.1], [2.6, 1.7, 1.55, 0.8], [5.4, 1.45, 1.25, 0.8, 0, 0.2], [7.2, 0.8, 0.6, 0.5, 0, 0.55]], c(ENAMEL), Vector2(HULL, 0), lie)
	b.loft([[4.1, 1.15, 0.5, 0.4, 0, -0.85], [5.6, 1.05, 0.5, 0.4, 0, -0.55], [6.6, 0.6, 0.3, 0.3, 0, -0.1]], c("101418"), Vector2(SOLAR, 0), lie); b.soft = false
	box(b, Vector3(0, 1.3, -0.6), Vector3(13.0, 0.30, 2.6), HULL, c(ENAMEL)); box(b, Vector3(0, 1.48, -0.6), Vector3(9.0, 0.05, 2.2), SOLAR, c("ffffff")); for s: float in [-1.0, 1.0]: box(b, Vector3(s * 1.74, 0.2, -0.4), Vector3(0.06, 0.55, 8.6), HULL, c("b4562a")); box(b, Vector3(s * 1.5, 2.2, -6.0), Vector3(0.16, 2.6, 1.9), HULL, c("b4562a"), Vector3(-0.35, 0, -s * 0.25)); b.tube(Vector3(s * 6.6, 1.2, -0.5), 1.15, 4.4, c("a8a296"), Vector2(HULL, 0), 0.95); b.tube(Vector3(s * 6.6, 1.2, -2.8), 0.80, 0.4, c("2c2a28"), Vector2(IRON, 0)); lamp(b, Vector3(s * 6.6, 1.2, -3.1), Vector3(0, 0, -1), 0.55, Parts.glow("ffb37a")); lamp(b, Vector3(s * 1.2, -0.9, 6.2), Vector3(0, 0, 1), 0.22, Parts.glow("fff0d8")); lamp(b, Vector3(s * 7.7, 1.3, 0.6), Vector3(s, 0, 0), 0.14, Parts.glow("ff4a3a" if s < 0.0 else "4aff8a"))
## The others': a shell like a ray, and not a straight line on it.
static func _ray(b: Parts.Builder, rng: RandomNumberGenerator) -> void:
	var rows := []; var n := 17
	for i in n:
		var t := i / (n - 1.0) * 2.0 - 1.0; var s := absf(t); var ch := 5.4 * pow(maxf(1.0 - s * s, 0.0), 0.62) + 0.35; var th := 1.5 * pow(1.0 - s, 1.25) + 0.10; var o := Vector3(t * 9.2, 1.5 * s * s - 0.35 * sin(s * PI), -4.6 * pow(s, 1.7)); var row := PackedVector3Array()
		for q in 14: var a := q * TAU / 14.0; row.append(o + Vector3(0, sin(a) * th * (1.0 if sin(a) > 0.0 else 0.55), cos(a) * ch * (1.0 if cos(a) > 0.0 else 0.75)))
		rows.append(row)
		if i % 2 == 1: lamp(b, o + Vector3(0, -th * 0.35, ch * 0.92), Vector3(0, 0, 1), 0.13, _hue(rng)); lamp(b, o + Vector3(0, th * 0.9, -ch * 0.2), Vector3.UP, 0.09, Parts.glow(CYAN))
	b.skin(rows, c("8f83ac"), Vector2(SHELL, 0)); for q in 7: lamp(b, Vector3((q - 3) * 0.9, 0.0, -4.3 - 0.06 * (q - 3) * (q - 3)), Vector3(0, 0, -1), 0.32, Parts.glow("9a7cff"))
## People's, for the long way: a spine with everything hung on it, a wheel to live in, and sails for the sun. Ninety metres.
static func _hauler(b: Parts.Builder, rng: RandomNumberGenerator) -> void:
	for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: pipe(b, Vector3(x * 1.6, y * 1.6, -38), Vector3(x * 1.6, y * 1.6, 34), 0.35, IRON, c("8d9296"))
	for i in 19: var z := -38.0 + i * 4.0; for k in 4: var p := Vector3([-1.6, 1.6, 1.6, -1.6][k], [-1.6, -1.6, 1.6, 1.6][k], z); var q := Vector3([1.6, 1.6, -1.6, -1.6][k], [-1.6, 1.6, 1.6, -1.6][k], z + (4.0 if i < 18 else 0.0)); pipe(b, p, q, 0.20, IRON, c("8d9296"))
	for i in 6:
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.15: continue
			box(b, Vector3(s * 5.0, 0, -26.0 + i * 6.6), Vector3(5.6, 5.0, 5.8), HULL, c([ENAMEL, "b4562a", "9c968a", "2f6f76"][rng.randi() % 4]))
	b.soft = true; b.loft([[32, 3.2, 3.2, 1.6], [36, 4.6, 4.0, 2.0], [46, 4.4, 3.6, 2.0], [51, 2.6, 2.0, 1.2]], c(ENAMEL), Vector2(HULL, 0), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)); b.soft = false
	for s: float in [-1.0, 1.0]: for i in 7: lamp(b, Vector3(s * 4.5, 0.6, 37.0 + i * 1.4), Vector3(s, 0, 0), 0.22, Parts.glow("ffd8a0"))
	var n := 28; var col := c(ENAMEL)
	for i in n: var a0 := i * TAU / n; var f := Transform3D(Basis(Vector3(0, 0, 1), a0), Vector3(0, 0, 22)); box(b, Vector3(15.0, 0, 0), Vector3(2.8, TAU * 15.0 / n + 0.35, 3.8), HULL, col, Vector3.ZERO, f)
	for i in range(0, n, 2): lamp(b, Transform3D(Basis(Vector3(0, 0, 1), i * TAU / n), Vector3(0, 0, 22)) * Vector3(15.0, 0.6, 2.0), Vector3(0, 0, 1), 0.20, Parts.glow("ffd8a0"))
	for i in 4: box(b, Vector3(7.4, 0, 0), Vector3(13.0, 0.9, 0.9), HULL, c("9c968a"), Vector3.ZERO, Transform3D(Basis(Vector3(0, 0, 1), i * PI / 2.0), Vector3(0, 0, 22)))
	for s: float in [-1.0, 1.0]: for i in 2: box(b, Vector3(s * 23.0, 0, -12.0 - i * 15.0), Vector3(28.0, 0.25, 12.5), SOLAR, c("ffffff"), Vector3(0.5, 0, 0)); pipe(b, Vector3(0, 0, -12.0 - i * 15.0), Vector3(s * 37.0, 0, -12.0 - i * 15.0), 0.45, IRON, c("8d9296"))
	for k in 3: var a0 := k * TAU / 3.0; b.tube(Vector3(cos(a0) * 2.8, sin(a0) * 2.8, -42.0), 1.5, 7.0, c("5a5c60"), Vector2(IRON, 0), 2.5); lamp(b, Vector3(cos(a0) * 2.8, sin(a0) * 2.8, -46.0), Vector3(0, 0, -1), 1.7, Parts.glow("9fd0ff"))
## The others', for the same way: three thin crescents one inside the other, sharp on both edges, and a house where they meet. Seventy metres across.
static func _crown(b: Parts.Builder, rng: RandomNumberGenerator) -> void:
	for k in 3:
		var R: float = [33.0, 24.0, 15.5][k]; var gap: float = [0.55, 0.95, 1.35][k]; var W: float = [7.5, 5.6, 4.0][k]; var tip: float = [7.0, 3.0, -2.5][k]; var n := 30; var rows := []; var col := c([BONE, DUSK, BONE][k])
		for i in n + 1:
			var t := i / float(n); var a := lerpf(gap, TAU - gap, t); var s := sin(t * PI); var out := Vector3(sin(a), 0, cos(a)); var o: Vector3 = out * R * (1.0 + 0.10 * cos(a)) + Vector3.UP * (tip * (1.0 - s) * (1.0 - s) + [0.0, 1.3, 2.4][k]); var w := 0.3 + W * pow(s, 0.7) * (1.0 - 0.16 * float(i % 5 == 0)); var h: float = 0.12 + [1.15, 0.9, 0.8][k] * pow(s, 0.8); var row := PackedVector3Array()
			for q: Vector2 in [Vector2(-1.0, 0.0), Vector2(-0.45, 0.62), Vector2(0.15, 1.0), Vector2(0.55, 0.60), Vector2(1.0, 0.05), Vector2(0.50, -0.40), Vector2(-0.10, -0.62), Vector2(-0.60, -0.38)]: row.append(o + out * q.x * w * 0.5 + Vector3.UP * (q.y * h - q.x * w * 0.10))
			rows.append(row)
			if i % 2 == 0 and i > 1 and i < n - 1: lamp(b, o + out * w * 0.51 - Vector3.UP * w * 0.05, out, 0.30, Parts.glow(CYAN if i % 6 else ROSE)); lamp(b, o + Vector3.UP * (h + 0.1), Vector3.UP, 0.18, _hue(rng))
		b.skin(rows, col, Vector2(SHELL, 0))
	for i in 7: var a := PI + (i - 3) * 0.34; var d := Vector3(sin(a), 0, cos(a)); b.sweep([d * 12.0 + Vector3.UP * 1.6, d * 22.0 + Vector3.UP * 0.6, d * 33.0 - Vector3.UP * 0.4], [0.8, 0.55, 0.30], c(DUSK), Vector2(SHELL, 0), I, 6, 3)
	dome(b, rng, Vector3(0, 2.6, -14.5), 5.6, 3.6, 9); for i in 6: var a := PI + (i - 2.5) * 0.26; lamp(b, Vector3(sin(a) * 30.0, -1.3, cos(a) * 30.0), Vector3(0, 0, -1), 0.9, Parts.glow("9a7cff"))
## Somebody, two metres tall, for everything else to be measured by.
static func _figure(b: Parts.Builder, _rng: RandomNumberGenerator) -> void:
	for s: float in [-1.0, 1.0]: box(b, Vector3(s * 0.15, 0.48, s * 0.10), Vector3(0.17, 0.96, 0.20), HULL, c("3a3c40"), Vector3(-s * 0.16, 0, 0)); box(b, Vector3(s * 0.34, 1.18, -s * 0.06), Vector3(0.12, 0.74, 0.15), HULL, c("4a4c50"), Vector3(s * 0.2, 0, s * 0.10))
	box(b, Vector3(0, 1.63, 0), Vector3(0.14, 0.14, 0.14), HULL, c("3a3c40")); box(b, Vector3(0, 1.28, 0), Vector3(0.50, 0.66, 0.30), PAINT, c("ffffff")); box(b, Vector3(0, 0.95, 0), Vector3(0.34, 0.16, 0.24), HULL, c("3a3c40")); box(b, Vector3(0, 1.80, 0.02), Vector3(0.24, 0.28, 0.27), PAINT, c("ffffff")); lamp(b, Vector3(0, 1.82, 0.18), Vector3(0, 0, 1), 0.03, Parts.glow("bfe8ff"))

# ---------------------------------------------------------------- putting them there

static func model(what: String, v := 0) -> ArrayMesh:
	var key := "%s/%d" % [what, v]; if _made.has(key): return _made[key]
	var kept := "res://models/home/%s.res" % what; if v == 0 and not fresh and ResourceLoader.exists(kept): _made[key] = load(kept); return _made[key]
	var b := Parts.Builder.new(); var rng := RandomNumberGenerator.new(); rng.seed = hash(key)
	match what:
		"pavilion": _pavilion(b, rng)
		"butterfly": _butterfly(b, rng)
		"stack": _stack(b, rng)
		"aframe": _aframe(b, rng)
		"patio": _patio(b, rng)
		"hall": _hall(b, rng)
		"glasshouse": _glasshouse(b, rng)
		"mill": _mill(b, rng)
		"dome": _dome(b, rng)
		"domes": _domes(b, rng)
		"pod": _pod(b, rng)
		"pyramid": _pyramid(b, rng)
		"terrace": _terrace(b, rng)
		"temple": _temple(b, rng)
		"stalk": _stalk(b, rng)
		"hopper": _hopper(b, rng)
		"ray": _ray(b, rng)
		"hauler": _hauler(b, rng)
		"crown": _crown(b, rng)
		"figure": _figure(b, rng)
		_: _tree(b, rng, what)
	_made[key] = mesh(b); return _made[key]
static func mesh(b: Parts.Builder) -> ArrayMesh:
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = b.v; A[Mesh.ARRAY_NORMAL] = b.n; A[Mesh.ARRAY_COLOR] = b.c; A[Mesh.ARRAY_TEX_UV] = b.uv; A[Mesh.ARRAY_TEX_UV2] = b.uv2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m

const CRAFT := ["hopper", "ray", "hauler", "crown"]
const SIZE := {pavilion = 13.0, butterfly = 13.0, stack = 12.0, aframe = 10.0, patio = 13.0, hall = 22.0, glasshouse = 12.5, mill = 3.0, dome = 9.5, domes = 15.0, pod = 5.5, pyramid = 11.0, terrace = 14.0, temple = 24.0} # metres round it that stay free

## Finds floors: the top of whatever is first below a place, ruin or land, and how much room there is over it.
class Ground:
	var v: Dictionary; var hard := [] # [TriangleMesh, where, and back]
	var near: Land # the arena's own hills, as far as they go
	var eyes: Array[Vector3] = []
	var rim: Array[TriangleMesh] = [] # and the land it goes on with, as it is drawn: much coarser than the sum it was made from
	func _init(a: Arena, v_: Dictionary) -> void:
		v = v_; near = a.land
		if near: for m: ArrayMesh in near.beyond: rim.append(m.generate_triangle_mesh())
		for e: Array in v.get("ruins", []) + Archon.around(v): var m: Mesh = Archon.ruin(a, v, e[0])[0]; var x := Archon.place(e); hard.append([m.generate_triangle_mesh(), x, x.affine_inverse(), x * m.get_aabb()])
	func land(x: float, z: float) -> float:
		if near and x * x + z * z < pow(float(v.get("from", 0.0)), 2.0): return near.at(x, z) if maxf(absf(x), absf(z)) < near.half - 1.5 else _rim(x, z)
		return maxf(Archon.height(v, x, z), float(v.get("water", -1e6)) - 1.0)
	## From how many of 25 places in the arena a spot can be seen. Bridges, arches and towers count as well while dev/vistas.gd asks (fresh).
	func seen(t: Vector3) -> int:
		if near == null: return 0
		if eyes.is_empty(): for x in range(-100, 101, 50): for z in range(-100, 101, 50): eyes.append(Vector3(x, maxf(land(x, z), float(near.a.cfg.get("water", -1e3))) + 2.6, z))
		var n := 0; var space := near.a.get_world_3d().direct_space_state if Homes.fresh else null
		for e in eyes:
			var ok := true; var k := 0.1
			while ok and k < 0.97: var m := e.lerp(t, k); k += 0.02; ok = land(m.x, m.z) < m.y
			if ok and space: ok = space.intersect_ray(PhysicsRayQueryParameters3D.create(e, t)).is_empty()
			n += int(ok)
		return n
	func _rim(x: float, z: float) -> float:
		for m in rim: var hit := m.intersect_ray(Vector3(x, 900.0, z), Vector3.DOWN); if hit.size(): return (hit.position as Vector3).y
		return -1e6
	## [height, metres free above it, whether it is a ruin]
	func at(x: float, y: float, z: float) -> Array:
		var g := land(x, z); var ruin := false; var p := Vector3(x, y, z); var best := g if g <= y else -1e9; var roof_ := 1e9
		for h: Array in hard:
			var bb: AABB = h[3]; if x < bb.position.x or x > bb.end.x or z < bb.position.z or z > bb.end.z: continue
			var inv: Transform3D = h[2]; var o := inv * p; var hit: Dictionary = (h[0] as TriangleMesh).intersect_ray(o, (inv.basis * Vector3.DOWN).normalized())
			if hit.size():
				var q: Vector3 = (h[1] as Transform3D) * (hit.position as Vector3); var n: Vector3 = ((h[1] as Transform3D).basis * (hit.normal as Vector3)).normalized()
				if n.y < 0.0: return [-1e9, 0.0, true] # we started inside the stone
				if q.y > best: best = q.y; ruin = true
			hit = (h[0] as TriangleMesh).intersect_ray(o, (inv.basis * Vector3.UP).normalized())
			if hit.size(): roof_ = minf(roof_, ((h[1] as Transform3D) * (hit.position as Vector3)).y)
		return [best, roof_ - best, ruin]

static func build(a: Arena, v: Dictionary, mats: Array[ShaderMaterial], cast: Array) -> Array:
	if not v.has("homes") and not v.has("craft") and not v.has("folk"): return []
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/home.gdshader") if a.land == null else _near_shader(); Arena.textured(m); m.set_shader_parameter("leaves", Arena._tex("leaves")); var t: Dictionary = v.get("tones", {}); var near := []; var all := {} # what -> [[where, colour]]
	for k: String in ["leaf_a", "leaf_b"]: if t.has(k): m.set_shader_parameter(k, Color(t[k]))
	for k: String in ["lamp_gain", "cosy"]: if t.has(k): m.set_shader_parameter(k, float(t[k]))
	var o := plan(a, v); for w: ArrayMesh in o.ways: Archon._put(a, w, m, I); near.append([w, I])
	all = o.all
	var sky := m # what flies is further off than the arena's own fog reaches
	if a.land: sky = m.duplicate(); sky.shader = load("res://shaders/home.gdshader"); mats.append(sky)
	for what: String in all:
		var L: Array = all[what]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = model(what); mm.instance_count = L.size()
		for i in L.size(): mm.set_instance_transform(i, L[i][0]); mm.set_instance_custom_data(i, L[i][1])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = sky if what in CRAFT else m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi); near.append([mm, I])
	mats.append(m); near.append_array(cast); return near

## Where every house, tree, walk and ship goes: {all: {what: [[where, colour], ...]}, ways: [mesh, ...], of: what was asked for}. Finding that out takes a second or two, so
## dev/vistas.gd keeps the answer of every arena beside its heights; asked for something else than what is kept, it is worked out on the spot.
static func plan(a: Arena, v: Dictionary) -> Dictionary:
	var of := var_to_str([v.get("homes", []), v.get("craft", []), v.get("folk", []), v.get("ring", []), v.get("ruins", [])]).hash(); var kept := "res://models/vista/%s_homes.res" % v.get("map", "-")
	if not fresh and ResourceLoader.exists(kept): var k: Dictionary = load(kept).get_meta("plan"); if k.of == of: return k
	var g := Ground.new(a, v); var all := {}; var ways: Array[ArrayMesh] = []
	for h: Dictionary in v.get("homes", []): _village(g, h, all, ways)
	for e: Array in v.get("craft", []): var s: float = e[6] if e.size() > 6 else 1.0; _add(all, e[0], Transform3D(Basis.from_euler(Vector3(deg_to_rad(e[5]), deg_to_rad(e[4]), deg_to_rad(e[7] if e.size() > 7 else 0.0))).scaled(Vector3.ONE * s), Vector3(e[1], float(e[2]) + (0.0 if v.has("globe") else g.land(e[1], e[3])), e[3])))
	for e: Array in v.get("folk", []): _add(all, "figure", Transform3D(Basis(Vector3.UP, deg_to_rad(e[3])), Vector3(e[0], float(g.at(e[0], e[1], e[2])[0]), e[2])), Color(PAINTS[all.get("figure", []).size() % PAINTS.size()]))
	return {all = all, ways = ways, of = of}

## On an arena's own hills the houses stand in the arena's own fog, or they would look cut out. Archon.air() then leaves the haze away.
static var _hazy: Shader
static func _near_shader() -> Shader:
	if _hazy == null: _hazy = Shader.new(); _hazy.code = (load("res://shaders/home.gdshader") as Shader).code.replace(", fog_disabled", "").replace('#include "', '#include "res://shaders/')
	return _hazy

static func _add(all: Dictionary, what: String, x: Transform3D, col := Color.WHITE) -> void:
	if not all.has(what): all[what] = []
	var L: Array = all[what]; var q := col.srgb_to_linear(); q.a = fposmod(L.size() * 0.618 + what.length() * 0.137, 1.0); L.append([x, q])

static func _village(g: Ground, h: Dictionary, all: Dictionary, ways: Array[ArrayMesh]) -> void:
	var human: bool = h.get("who", "human") == "human"; var rng := RandomNumberGenerator.new(); rng.seed = int(h.get("seed", 1)); var mid := Vector2(h.at[0], h.at[1]); var R: float = h.r; var lo: float = h.get("lo", -1e5); var hi: float = h.get("hi", 1e5); var axis := deg_to_rad(h.get("turn", 0.0)); var got := [] # [place, room round it, what, turn]
	var order: Array = h.get("first", ["hall"] if human else ["temple"]).duplicate(); var kinds: Array = h.get("kinds", HUMAN if human else XENO); var other := ["glasshouse", "mill"] if human else ["pod", "pod"]
	for i in int(h.n): order.append(other[(i / 5) % 2] if i % 5 == 4 else kinds[rng.randi() % kinds.size()])
	var b := Parts.Builder.new(); var steep: float = h.get("steep", 0.0)
	for what: String in order:
		var room: float = SIZE[what]; var best := []; var score := 1e9
		for i in (400 if Homes.fresh else 90):
			var d := sqrt(rng.randf()) * R * (0.35 if what in ["hall", "temple"] else 1.0); var w := rng.randf() * TAU; var p := mid + Vector2(cos(w), sin(w)) * d; var free := true
			for e: Array in got: if Vector2(e[0].x, e[0].z).distance_to(p) < room + float(e[1]) + 1.5 and absf((e[0] as Vector3).y - clampf(lo, -900, 9000)) < 1e6: free = false
			if not free: continue
			var y0 := g.land(p.x, p.y); var from := rng.randf_range(maxf(lo, y0 + 2.0), hi) if h.has("hi") else 1e4; var Y := []; var ok := true; var under := 1e9; var over := -1e9
			for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var f := g.at(p.x + o.x * room * 0.62, from, p.y + o.y * room * 0.62); if float(f[0]) < lo or float(f[1]) < (30.0 if what == "temple" else 9.0) or (f[2] and not h.has("hi")): ok = false; break
				Y.append(f[0]); under = minf(under, f[0]); over = maxf(over, f[0])
			if not ok or over - under > maxf(steep, 5.0 if room < 15.0 else 7.5): continue
			if h.has("dry") and under < float(h.dry): continue
			var s := (over - under) * (2.0 if steep == 0.0 else 0.8) + d * (0.05 if what not in ["hall", "temple"] else 0.3) + rng.randf() * 3.0; if s - 37.5 >= score: continue
			if g.near: # no use where nobody sees it
				var n := g.seen(Vector3(p.x, over + 4.5, p.y)); s -= n * 1.5; if n < int(h.get("seen", 3)): continue
			if s >= score: continue
			score = s; var fall := Vector2(float(Y[2]) + float(Y[4]) - float(Y[1]) - float(Y[3]), float(Y[3]) + float(Y[4]) - float(Y[1]) - float(Y[2])) # points downhill
			var turn := axis; var most := -1e9
			for q in 4: var y := axis + q * PI / 2.0; var k := Vector2(sin(y), cos(y)).dot(fall) + Vector2(sin(y), cos(y)).dot(mid - p) * 0.015 + (1.5 if q == 0 else 0.0); if k > most: most = k; turn = y
			best = [Vector3(p.x, over + 0.15, p.y), room, what, turn + rng.randf_range(-0.05, 0.05) if human else rng.randf() * TAU, over - under]
		if best.is_empty(): continue
		if not human and what != "pod": best[3] = axis + rng.randf_range(-0.5, 0.5)
		if human and float(best[4]) > 1.5: # on a slope: a low base of field stone, or where that would be a wall, steel posts and the view
			var bb := model(what).get_aabb(); var t := float(best[4]) + 1.2; var f := Transform3D(Basis(Vector3.UP, best[3]), best[0]); var e := Vector3(bb.size.x * 0.48, 0, bb.size.z * 0.46); var o := Vector3(bb.get_center().x, 0, bb.get_center().z)
			if t < 2.7: Built.cube(b, f, o + Vector3.DOWN * (t * 0.5 + 0.02), Vector3(e.x * 2.0, t, e.z * 2.0), c(ROCKS), Vector2(STONE, 0))
			else:
				Built.cube(b, f, o + Vector3.DOWN * 0.32, Vector3(e.x * 2.0, 0.6, e.z * 2.0), c(PAVE), Vector2(CONC, 0))
				for x: float in [-0.92, -0.3, 0.3, 0.92]: for z: float in [-0.86, 0.86]: pipe(b, f * (o + Vector3(e.x * x, -0.5, e.z * z)), f * (o + Vector3(e.x * x, -t - 1.5, e.z * z)), 0.34, IRON, c("3a3632"))
				for z: float in [-0.86, 0.86]: for x: float in [-0.92, 0.3]: pipe(b, f * (o + Vector3(e.x * x, -0.6, e.z * z)), f * (o + Vector3(e.x * (x + 0.62), -t, e.z * z)), 0.16, IRON, c("3a3632"))
		got.append(best); var big: float = (rng.randf_range(0.9, 1.15) if human == false else 1.0) * (float(h.get("grand", 1.0)) if what in ["hall", "temple"] else 1.0)
		_add(all, what, Transform3D(Basis(Vector3.UP, best[3]).scaled(Vector3.ONE * big), best[0]), Color(PAINTS[rng.randi() % PAINTS.size()]))
	_ways(b, g, got, human, rng, all); if b.v.size(): ways.append(mesh(b))
	if OS.has_feature("editor") and OS.get_cmdline_user_args().has("count"): print("VILLAGE %s: %d of %d houses, %s" % [h.at, got.size(), order.size(), got.map(func(e: Array) -> String: return "%s %d %d %d" % [e[2], e[0].x, e[0].y, e[0].z])])
	var T: Array = h.get("plants", ["pine", "oak", "cypress", "bush"] if human else ["parasol", "fan", "fan"])
	for i in int(h.get("trees", 0)):
		var d := sqrt(rng.randf()) * R * 1.35; var w := rng.randf() * TAU; var p := mid + Vector2(cos(w), sin(w)) * d; var what: String = T[rng.randi() % T.size()]; var free := true
		for e: Array in got: if Vector2(e[0].x, e[0].z).distance_to(p) < float(e[1]) * (0.72 if what == "bush" or what == "fan" else 0.95) + (0.0 if what == "bush" or what == "fan" else 2.5): free = false
		if what not in ["bush", "fan"] and p.dot(mid.normalized()) < mid.length() + R * 0.1 and absf(p.cross(mid.normalized())) < R * 0.85 and rng.randf() < 0.9: free = false # nobody plants a wood in front of the view
		if not free: continue
		var f := g.at(p.x, rng.randf_range(maxf(lo, g.land(p.x, p.y) + 2.0), hi) if h.has("hi") else 1e4, p.y); if float(f[0]) < lo or float(f[1]) < 14.0 or (f[2] and not h.has("hi")) or (h.has("dry") and float(f[0]) < float(h.dry)): continue
		var tilt := 0.0; for q: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]: tilt = maxf(tilt, absf(float(g.at(p.x + q.x, float(f[0]) + 8.0, p.y + q.y)[0]) - float(f[0])))
		if tilt > 2.6: continue
		_add(all, what, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), Vector3(p.x, float(f[0]) - 0.2, p.y)))

## Walks from house to house, each to the nearest that is already joined. People lay boards on posts and leave the ground alone; the others string lights along theirs.
static func _ways(b: Parts.Builder, g: Ground, got: Array, human: bool, rng: RandomNumberGenerator, all: Dictionary) -> void:
	if got.size() < 2: return
	var joined := [0]; var left := range(1, got.size()); var gate := func(i: int) -> Vector3: var e: Array = got[i]; return (e[0] as Vector3) + Vector3(sin(e[3]), 0, cos(e[3])) * float(e[1]) * 0.92
	while left.size():
		var bi := -1; var bj := -1; var bd := 1e9
		for i: int in left:
			for j: int in joined:
				var p: Vector3 = gate.call(i); var q: Vector3 = gate.call(j); var d := p.distance_to(q) + absf(p.y - q.y) * 3.0
				for k in got.size(): var e: Vector3 = got[k][0]; var n := Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.z), Vector2(p.x, p.z), Vector2(q.x, q.z)); if n.distance_to(Vector2(e.x, e.z)) < float(got[k][1]) * 0.8: d += 60.0
				if d < bd: bd = d; bi = i; bj = j
		left.erase(bi); joined.append(bi); if bd > 130.0: continue
		var p: Vector3 = gate.call(bi); var q: Vector3 = gate.call(bj); var n := maxi(3, int(Vector2(p.x, p.z).distance_to(Vector2(q.x, q.z)) / 3.2)); var P := []; var side_ := (q - p).cross(Vector3.UP).normalized() * (0.0 if human else p.distance_to(q) * 0.10)
		for i in n + 1: var t := i / float(n); var o := p.lerp(q, t) + side_ * sin(t * PI); o.y = float(g.at(o.x, maxf(p.y, q.y) + 3.0, o.z)[0]) + 0.5; P.append(o)
		for k in 3: for i in range(1, n): var o: Vector3 = P[i]; o.y = maxf(o.y, ((P[i - 1] as Vector3).y + (P[i + 1] as Vector3).y) * 0.5); P[i] = o
		for i in n:
			var s: Vector3 = P[i]; var e: Vector3 = P[i + 1]; if s.distance_to(e) < 0.2 or absf(s.y - e.y) > 6.0: continue
			var f := Transform3D(Basis.looking_at(e - s, Vector3.UP), (s + e) * 0.5)
			if human:
				Built.cube(b, f, Vector3.ZERO, Vector3(2.0, 0.12, s.distance_to(e) + 0.05), c(CEDAR), Vector2(PLANK, 0)); for w: float in [-0.9, 0.9]: pipe(b, s + f.basis.x * w, s + f.basis.x * w + Vector3.DOWN * 3.0, 0.16, IRON, c("3a3632"))
				if i % 4 == 2: pipe(b, s + f.basis.x * 1.05, s + f.basis.x * 1.05 + Vector3.UP * 0.95, 0.08, IRON, c("2c2a28")); lamp(b, s + f.basis.x * 1.05 + Vector3.UP * 1.0, Vector3.UP, 0.09, Parts.glow("ffc98a"))
			else:
				Built.cube(b, f, Vector3(0, -0.2, 0), Vector3(2.4, 0.30, s.distance_to(e) + 0.3), c(DUSK), Vector2(SHELL, 0)); for w: float in [-1.15, 1.15]: for k in 2: lamp(b, s.lerp(e, k * 0.5) + f.basis.x * w + Vector3.UP * 0.05, Vector3.UP, 0.055, Parts.glow(CYAN))
				if i % 5 == 2: _add(all, "stalk", Transform3D(f.basis.orthonormalized().rotated(Vector3.UP, 0.0), s + f.basis.x * 1.6))
		for i in 2: if rng.randf() < 0.7: var k := rng.randi_range(0, n); var o: Vector3 = P[k]; _add(all, "figure", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), o + Vector3(rng.randf_range(-0.5, 0.5), 0.06, rng.randf_range(-0.5, 0.5))), Color(PAINTS[rng.randi() % PAINTS.size()]) if human else Color("b9a9c4"))
