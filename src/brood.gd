class_name Brood
## The other side's plant: the same trade as Plant, but grown. Islands of shell stand in a green melt, walkways are spines, a heart in the middle
## pumps the melt round, and robots come out of the lines half finished, looked after by legs without a body. City lays it out, this draws it.

const HULL := Vector2(24, 0.10); const PLATE := Vector2(25, 0.10); const SKIN := Vector2(24, 0.25); const ROCK := Kit.ROCK; const ON := Vector2(29, 0.0)
const I := Transform3D.IDENTITY; const UP := Transform3D(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, Vector3.ZERO); const T := 4.5
const LIFE := "7dff62"; const SPARK := "b987ff"; const BONE := "b9a684"
const HIGH := 34.0 # where the ribs meet, above the melt
const SIGNS := {body = "1  SPINES", arms = "2  CLAWS", head = "3  SKULLS", wake = "4  WAKE IT"}

static func solid(rec: Dictionary, what: String, _v: int) -> bool:
	match what:
		"city_husks":
			for q in 3: Built.box(rec, Vector3((q - 1) * 1.5, 1.25, -0.48), Vector3(0.95, 2.5, 0.20)); for s: float in [-1.0, 1.0]: Built.box(rec, Vector3((q - 1) * 1.5 + s * 0.56, 1.15, -0.10), Vector3(0.14, 2.3, 0.80))
		"city_eggs": Built.box(rec, Vector3(0, 0.55, 0), Vector3(2.3, 1.1, 1.5))
		"city_basin": Built.drum(rec, Vector3.ZERO, 1.0, 0.9); Built.cone(rec, Vector3.ZERO, [[0.8, 1.1], [1.5, 1.75], [1.9, 1.8]])
		"city_gill": Built.cone(rec, Vector3.ZERO, [[0.0, 1.5], [0.8, 1.25], [1.5, 0.75]])
		"city_b_heart":
			Built.drum(rec, Vector3.ZERO, 4.6, 3.3); Built.cone(rec, Vector3.ZERO, [[3.2, 4.6], [7.0, 5.1], [11.0, 3.9], [13.0, 4.1]])
			for q in 4: var f := Basis(Vector3.UP, q * PI * 0.5); Built.box(rec, f * Vector3(0, 2.92, 8.4), Vector3(1.3, 0.70, 8.0) if q % 2 == 0 else Vector3(8.0, 0.70, 1.3))
		"city_b_root": Built.drum(rec, Vector3.ZERO, 0.86, 4.55)
		"city_b_rib": Built.box(rec, Vector3(0, 2.6, -0.35), Vector3(0.95, 5.6, 1.0), Vector3(-0.13, 0, 0)); Built.box(rec, Vector3(0, 7.2, -1.3), Vector3(0.85, 5.0, 0.95), Vector3(-0.22, 0, 0))
		"city_b_leg": Built.box(rec, Vector3(0, -2.4, 0), Vector3(0.30, 4.2, 0.30))
		"city_b_stalk": Built.drum(rec, Vector3(0, -4.6, 0), 0.55, 4.3)
		_: return false
	return true
static func draw(k: Kit, what: String, v: int) -> bool:
	if k.finish != "hive": return false
	if what.begins_with("city_f_line_"): _line(k, what.substr(12)); k.whole = k.base.done_lod(); return true
	match what:
		"city_shop", "city_flat": wall(k, v % 4, what == "city_flat")
		"city_roof": ground(k, v)
		"city_curb": knuckles(k)
		"city_rail": rail(k, v)
		"city_lip": k.base.sweep([Vector3(-2, -0.12, -0.03), Vector3(2, -0.12, -0.03)], 0.13, k.shade(k.trim, 1.3), HULL, I, 9, 1, 0.6)
		"city_deck": deck(k, v)
		"city_stair": stair(k)
		"city_lid": lid(k)
		"city_brace": for s: float in [-1.5, 1.5]: k.base.sweep([Vector3(s, -2.7, 0.0), Vector3(s, -1.7, 0.42), Vector3(s, -0.75, 1.4), Vector3(s, -0.34, 2.9)], [0.20, 0.16, 0.13, 0.08], bone(k), HULL, I, 9, 4)
		"city_bulb": sacs(k.base, Vector3(0, -0.02, 0), 0.15, 4, k)
		"city_husks": for q in 3: husk(k, Transform3D(Basis(), Vector3((q - 1) * 1.5, 0, 0)))
		"city_eggs": eggs(k)
		"city_basin": basin(k)
		"city_gill": gill(k)
		"city_b_heart": heart(k)
		"city_b_root": root(k)
		"city_b_rib": rib(k)
		"city_b_leg": post(k)
		"city_b_stalk": stalk(k)
		_: return false
	k.whole = k.base.done_far(k.far, 0.05) if k.far.v.size() else k.base.done_lod()
	return true

# ---------------------------------------------------------------- tools

static func bone(k: Kit) -> Color: return k.vary(Parts.solid(BONE), 0.06)
static func glow(hex: String, e := 1.0) -> Color: return Parts.glow(hex, e)
## An open sheet through rows of points, smooth, seen from the side `out` points to.
static func sheet(b: Parts.Builder, rows: Array, col: Color, m: Vector2, out: Vector3, xf := I) -> void:
	var R := rows.size(); var C: int = rows[0].size(); var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var sum := 0.0; var up := 0.0
	for r in R:
		var along := 0.0; if r: up += (rows[r][C / 2] as Vector3).distance_to(rows[r - 1][C / 2])
		for q in C:
			var p: Vector3 = rows[r][q]; if q: along += p.distance_to(rows[r][q - 1])
			var a: Vector3 = rows[r][mini(q + 1, C - 1)] - rows[r][maxi(q - 1, 0)]; var e: Vector3 = rows[mini(r + 1, R - 1)][q] - rows[maxi(r - 1, 0)][q]; var n := a.cross(e); sum += n.dot(out); P.append(xf * p); N.append((xf.basis * n).normalized()); U.append(Vector2(along, up))
	if sum < 0.0: for i in N.size(): N[i] = -N[i]
	for r in R - 1: for q in C - 1: var i := r * C + q; b._face(P, N, U, i, i + 1, i + C + 1, col, m); b._face(P, N, U, i, i + C + 1, i + C, col, m)
## The same seen from both sides.
static func both(b: Parts.Builder, rows: Array, col: Color, inner: Color, m: Vector2, out: Vector3, xf := I, thick := 0.0) -> void:
	sheet(b, rows, col, m, out, xf); var o := out.normalized() * thick; var back := []
	for r: PackedVector3Array in rows:
		var n := PackedVector3Array(); for p in r: n.append(p - o)
		back.append(n)
	sheet(b, back, inner, m, -out, xf)
static func ball(b: Parts.Builder, at: Vector3, r: float, col: Color, m := ON, tall := 1.0, n := 10) -> void:
	var rows := []; for i in 6: var a := (i + 0.12) / 5.24 * PI; var row := PackedVector3Array(); for q in n: row.append(at + Vector3(cos(q * TAU / n) * sin(a) * r, -cos(a) * r * tall, sin(q * TAU / n) * sin(a) * r)); if q == n - 1: rows.append(row)
	b.skin(rows, col, m)
## A cluster of small lights hanging in threads.
static func sacs(b: Parts.Builder, at: Vector3, r: float, n: int, k: Kit) -> void:
	for q in n: var a := q * 2.4 + 0.5; var p := at + Vector3(cos(a) * r * 1.25, -0.10 - (q % 3) * r * 0.85, sin(a) * r * 1.25); ball(b, p, r * (1.0 - q * 0.09), glow(LIFE, 1.15), ON, 1.12, 9); b.sweep([p + Vector3.UP * r * 0.8, (p + at) * 0.5 + Vector3.UP * 0.12, at + Vector3.UP * 0.12], [r * 0.34, 0.018, 0.03], k.shade(k.trim, 1.6), SKIN, I, 6, 2)
	b.lathe([[0.02, r * 1.5], [0.14, r * 0.8], [0.16, 0.0]], 10, k.trim, HULL, Transform3D(Basis(), at))
## A string of knuckles from p to q.
static func spine(b: Parts.Builder, p: Vector3, q: Vector3, r0: float, r1: float, n: int, col: Color, flat := 1.0, sag := 0.0) -> void:
	var pts := []; var rad := []; for i in n * 2 + 1: var u := i / (n * 2.0); pts.append(p.lerp(q, u) - Vector3.UP * sag * sin(u * PI)); rad.append(r1 if i % 2 else r0)
	b.sweep(pts, rad, col, HULL, I, 9, 3, flat)
static func horn(b: Parts.Builder, a: Vector3, c: Vector3, e: Vector3, r: float, col: Color) -> void: b.sweep([a, a.lerp(c, 0.55) + (c - (a + e) * 0.5) * 0.12, c, e], [r, r * 0.80, r * 0.52, 0.008], col, HULL, I, 8, 4)

# ---------------------------------------------------------------- the ground they stand on

## Four metres of the side of an island, or of a mound on it: bands of shell that hang over each other, and a rib over every joint. Its foot stands
## out into the melt. 0 plain, 1 gills with light behind them, 2 roots, 3 sores that glow.
static func wall(k: Kit, v: int, high: bool) -> void:
	var b := k.base; var c := k.main; var n := 13; var N := 4 if v != 1 else 3; var top := T if v != 1 else 2.0
	var lean := func(y: float) -> float: return 0.06 + (0.0 if high else 0.95 * pow(clampf(1.0 - y / T, 0.0, 1.0), 2.2))
	b.plate(0, T * 0.5, 4, T, 0.0, 0.0, k.shade(k.trim, 0.8), HULL, I)
	for i in N: # from the bottom up, so that the upper ones cover the lower
		var y0 := -0.35 + i * (top + 0.1) / N; var y1 := y0 + (top + 0.1) / N + 0.34; var rows := []; var ph := (i % 2) * PI * 0.5
		for j in 6:
			var u := j / 5.0; var row := PackedVector3Array()
			for q in n: var x := q * 4.0 / (n - 1) - 2.0; var sc := absf(cos(x * PI * 0.5 + ph)); var y := lerpf(y0 - 0.20 * sc + 0.10, minf(y1, T - 0.02), u); row.append(Vector3(x, y, float(lean.call(y)) + 0.26 * pow(1.0 - u, 1.7) + 0.10 * sc * (1.0 - u) + 0.015))
			rows.append(row)
		var low := PackedVector3Array(); for p: Vector3 in rows[0]: low.append(Vector3(p.x, p.y + 0.05, p.z - 0.24)) # the turned-under edge
		rows.push_front(low); sheet(b, rows, k.vary(k.shade(c, 0.78 + 0.10 * i), 0.07), PLATE, Vector3(0, 0.2, 1))
	match v:
		1: # gills
			b.plate(0, 3.05, 3.5, 1.7, 0.02, 0.0, glow(LIFE, 0.55), ON, I)
			for q in 9: var x := (q - 4) * 0.44; b.sweep([Vector3(x - 0.10, 2.05, 0.30), Vector3(x + 0.03, 2.6, 0.22), Vector3(x + 0.05, 3.4, 0.20), Vector3(x - 0.06, 4.05, 0.16)], [0.15, 0.165, 0.15, 0.13], k.shade(c, 0.62 + 0.12 * (q % 2)), HULL, I, 8, 3, 0.55)
		2: # roots down into the melt
			for q in 4: var x := (q - 1.5) * 0.92 + k.rng.randf_range(-0.15, 0.15); var e := k.rng.randf_range(-0.3, 0.3); b.sweep([Vector3(x, 4.2, 0.12), Vector3(x + e * 0.4, 3.2, 0.42), Vector3(x + e, 1.9, 0.72), Vector3(x + e * 1.5, 0.6, 1.25), Vector3(x + e * 2.0, -0.4, 1.8)], [0.07, 0.11, 0.13, 0.17, 0.26], k.vary(k.shade(k.trim, 1.5), 0.12), SKIN, I, 8, 4)
		3:
			for q in 5: var x := -1.35 + q * 0.62 + k.rng.randf_range(-0.12, 0.12); var y := [3.2, 2.5, 3.5, 2.7, 3.3][q] as float; var z := float(lean.call(y)) + 0.16; ball(b, Vector3(x, y, z), 0.105 + 0.03 * (q % 2), glow(LIFE, 0.95), ON, 1.2, 9); b.lathe([[-0.04, 0.22], [0.09, 0.17], [0.10, 0.12]], 10, k.shade(c, 0.6), HULL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, y, z - 0.03)))
	for s: float in [-1.0, 1.0]: # a rib at either end; the right one disappears inside the left one of the next piece
		var th := 1.0 if s < 0.0 else 0.72; var p := []; for y: float in [T + (0.02 if s < 0.0 else -0.04), 3.4, 2.2, 1.0, -0.4]: p.append(Vector3(s * 2.0, y, float(lean.call(y)) + 0.10))
		b.sweep(p, [0.16 * th, 0.20 * th, 0.22 * th, 0.25 * th, 0.32 * th], bone(k), HULL, I, 10, 3)
	b.sweep([Vector3(-2, T - 0.22, 0.12), Vector3(2, T - 0.22, 0.12)], 0.17, k.shade(k.trim, 1.35), SKIN, I, 9, 1)
	var fr := [] # and from further off
	for y: float in [-0.4, 0.5, 1.4, 1.45, 2.8, 2.85, T - 0.05]: fr.append(PackedVector3Array([Vector3(-2, y, float(lean.call(y)) + 0.10), Vector3(0, y, float(lean.call(y)) + 0.22), Vector3(2, y, float(lean.call(y)) + 0.10)]))
	sheet(k.far, fr, k.shade(c, 0.88), PLATE, Vector3(0, 0.2, 1)); k.far.sweep([Vector3(-2, T - 0.22, 0.12), Vector3(2, T - 0.22, 0.12)], 0.17, k.shade(k.trim, 1.35), SKIN, I, 4, 1)
	for s: float in [-1.0, 1.0]:
		var p := []; var th := 1.0 if s < 0.0 else 0.62; for y: float in [T + (0.02 if s < 0.0 else -0.04), 2.2, 1.0, 0.3, -0.4]: p.append(Vector3(s * 2.0, y, float(lean.call(y)) + 0.10))
		k.far.sweep(p, [0.16 * th, 0.22 * th, 0.25 * th, 0.28 * th, 0.32 * th], bone(k), HULL, I, 5, 1)
	if v == 1: k.far.plate(0, 3.05, 3.3, 1.7, 0.24, 0.0, glow(LIFE, 0.40), ON, I); for q in 9: k.far.sweep([Vector3((q - 4) * 0.44, 2.1, 0.32), Vector3((q - 4) * 0.44, 4.0, 0.30)], 0.15, k.shade(c, 0.68), HULL, I, 4, 1)
	if v == 2: for q in 4: var x := (q - 1.5) * 0.92; k.far.sweep([Vector3(x, 4.2, 0.12), Vector3(x, 1.9, 0.72), Vector3(x, -0.4, 1.8)], [0.08, 0.13, 0.24], k.shade(k.trim, 1.5), SKIN, I, 4, 1)

## 0 to 3 scales, 4 and 5 smooth with veins, 6 an eye in the floor with the melt under it, 7 a row of flat bones.
static func ground(k: Kit, v: int) -> void:
	var b := k.base; var c := k.shade(k.main, 0.72); var low := 0.0 if v > 3 else -0.022; Built.quad(b, Vector3(-2, low, -2), Vector3(2, low, -2), Vector3(2, low, 2), Vector3(-2, low, 2), Vector3(0, -9, 0), k.vary(c, 0.04), PLATE if v > 3 else HULL)
	match v:
		0, 1, 2, 3:
			for q in 4: var o := Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO); Built.quad(b, Vector3(-2, -0.022, -1.995), Vector3(2, -0.022, -1.995), Vector3(2, 0.001, -1.995), Vector3(-2, 0.001, -1.995), Vector3(0, 0, -9), c, HULL, o) # the step up to the next piece
			for t in 16: # every row covers the root of the one before it
				var j := t / 4; var i := t % 4; var x0 := i - 2.0 + 0.5 * (j % 2) - 0.25; var z0 := j - 2.0; var rows := []
				for r in 4: var u := r / 3.0; var row := PackedVector3Array(); for q in 7: var w := q / 6.0 * 2.0 - 1.0; row.append(Vector3(clampf(x0 + 0.5 + w * 0.495, -2.0, 2.0), 0.004 + 0.026 * u * (1.0 - 0.4 * w * w), minf(z0 + u * (1.16 - 0.32 * w * w), 1.985))); if q == 6: rows.append(row)
				var e := PackedVector3Array(); for p: Vector3 in rows[-1]: e.append(Vector3(p.x, -0.01, p.z + 0.004))
				var col := k.vary(k.shade(c, 1.12), 0.10); sheet(b, rows, col, PLATE, Vector3.UP); sheet(b, [rows[-1], e], k.shade(col, 0.45), HULL, Vector3.BACK)
		4, 5:
			for q in 4: var a := q * 1.7 + v; var p := Vector3(k.rng.randf_range(-1.2, 1.2), -0.05, -1.9 + 0.3 * q); b.sweep([p, p + Vector3(cos(a) * 0.35, 0.040, 0.6), p + Vector3(cos(a * 1.3) * 0.6, 0.042, 1.6), Vector3(clampf(p.x + cos(a * 2.1) * 0.7, -1.9, 1.9), -0.05, 1.95 - 0.25 * (3 - q))], [0.02, 0.045, 0.04, 0.012], k.shade(k.trim, 1.5), SKIN, I, 7, 4)
		6:
			var n := 16; var ring := []; for q in n + 1: var a := q * TAU / n; ring.append(Vector3(cos(a) * 1.55, 0.0, sin(a) * 1.0 * (0.72 + 0.28 * absf(sin(a)))))
			for r in 8: # brighter towards the middle, as if it were deep
				var c1 := Color("58c84a").lerp(Color("0a3210"), 1.0 - r * 0.14); for q in n: for t in 2: var u0 := 1.0 - r * 0.125; var u1 := 1.0 - (r + 1) * 0.125; var A: Vector3 = ring[q]; var B: Vector3 = ring[q + 1]; b.tri(A * u0 + Vector3.UP * 0.006, (B * u0 if t else B * u1) + Vector3.UP * 0.006, (B * u1 if t else A * u1) + Vector3.UP * 0.006, Vector3(0, -9, 0), I, glow(c1.to_html(false), 0.30 + 0.05 * r), ON)
			b.sweep(ring, 0.075, bone(k), HULL, I, 7, 2, 0.6); for q in 5: var x := (q - 2) * 0.52; var z := 0.98 * sqrt(1.0 - pow(x / 1.55, 2.0)) * 0.92; b.sweep([Vector3(x, 0.0, -z), Vector3(x + 0.04, 0.035, 0), Vector3(x, 0.0, z)], [0.05, 0.035, 0.05], bone(k), HULL, I, 6, 3)
		7: # a drain: slots between low ridges, dark below
			b.plate(0, 0, 1.9, 2.6, 0.006, 0.0, k.shade(k.trim, 0.25), HULL, UP); for q in 7: var z := (q - 3) * 0.42; b.sweep([Vector3(-1.05 + 0.03 * absf(q - 3) , -0.01, z), Vector3(0, 0.030, z), Vector3(1.05 - 0.03 * absf(q - 3), -0.01, z)], [0.10, 0.085, 0.10], k.vary(k.shade(k.trim, 1.7), 0.1), SKIN, I, 7, 3, 0.5)

## A blade like a shark's fin: stands on its long side, swept back along x and leaning over towards +z.
static func fin(b: Parts.Builder, at: Vector3, w: float, h: float, lean: float, col: Color) -> void:
	var rows := []
	for j in 5:
		var u: float = [0.0, 0.25, 0.55, 0.82, 1.0][j]; var x0 := w * (0.78 * pow(u, 0.72) - 0.5); var x1 := w * (0.5 + 0.10 * u - 0.32 * u * (1.0 - u)); x1 = lerpf(x1, x0, pow(u, 6.0)); var d := 0.055 * (1.0 - 0.8 * u); var c := at + Vector3(0, h * u, lean * u * u)
		rows.append(PackedVector3Array([c + Vector3(x0, 0, 0), c + Vector3(lerpf(x0, x1, 0.30), 0, -d), c + Vector3(x1, 0, 0), c + Vector3(lerpf(x0, x1, 0.30), 0, d)]))
	b.skin(rows, col, PLATE)
static func knuckles(k: Kit) -> void: # the kerb: +z is the drop. A row of plates like the back of something that lives in rivers
	var b := k.base; b.sweep([Vector3(-2, 0.02, -0.10), Vector3(2, 0.02, -0.10)], 0.20, k.shade(k.trim, 1.5), SKIN, I, 8, 1, 0.45)
	for q in 5: var big := q % 2; fin(b, Vector3((q - 2) * 0.8, 0.05, -0.10 + 0.05 * big), 0.80, 0.62 if big else 0.40, 0.24 if big else 0.10, k.vary(k.shade(k.main, 1.15), 0.12))
	for q in 4: var x := q * 0.8 - 1.2; b.sweep([Vector3(x - 0.13, 0.085, -0.285), Vector3(x, 0.10, -0.29), Vector3(x + 0.13, 0.085, -0.285)], [0.012, 0.024, 0.012], glow(LIFE, 0.8), ON, I, 5, 2)
	var f := k.far; Built.cube(f, I, Vector3(0, 0.10, -0.10), Vector3(4, 0.22, 0.26), k.shade(k.trim, 1.6), HULL)
	for q in 5: var x := (q - 2) * 0.8; var h := 0.65 if q % 2 else 0.44; for s: float in [-1.0, 1.0]: f.tri(Vector3(x - 0.40, 0.05, -0.08), Vector3(x + 0.34, 0.05, -0.08), Vector3(x + 0.3, h, 0.10), Vector3(x, 0.2, -s * 9.0), I, k.shade(k.main, 1.1), HULL)

static func rail(k: Kit, v: int) -> void: # ribs that lean out over the drop, and what is stretched between them
	var b := k.base; for q in 5: var x := (q - 2) * 0.8; b.sweep([Vector3(x, -0.28, -0.02), Vector3(x, 0.16, 0.10), Vector3(x, 0.62, 0.13), Vector3(x + 0.02, 1.16 + 0.08 * (q % 2), -0.10)], [0.075, 0.062, 0.050, 0.014], bone(k), HULL, I, 7, 3)
	for e: Array in [[1.04, -0.05, 0.040], [0.58, 0.10, 0.026], [0.20, 0.08, 0.030]]: b.sweep([Vector3(-2, e[0], e[1]), Vector3(-1.2, float(e[0]) - 0.03, e[1]), Vector3(0, e[0], e[1]), Vector3(1.2, float(e[0]) - 0.03, e[1]), Vector3(2, e[0], e[1])], e[2], k.shade(k.trim, 1.7), SKIN, I, 7, 2)
	for q in 5: var x := (q - 2) * 0.8; k.far.sweep([Vector3(x, -0.28, -0.02), Vector3(x, 0.45, 0.13), Vector3(x + 0.02, 1.2, -0.10)], [0.075, 0.055, 0.014], bone(k), HULL, I, 4, 1)
	for e: Array in [[1.04, -0.05, 0.040], [0.58, 0.10, 0.026], [0.20, 0.08, 0.030]]: k.far.sweep([Vector3(-2, e[0], e[1]), Vector3(2, e[0], e[1])], e[2], k.shade(k.trim, 1.7), SKIN, I, 4, 1)
	if v == 1: k.far.plate(0, 0.58, 1.6, 0.76, 0.12, 0.0, k.shade(k.main, 0.9), SKIN, I); k.far.plate(0, 0.58, 1.6, 0.76, -0.08, 0.0, k.shade(k.main, 0.75), SKIN, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	if v == 1: # skin
		var rows := []; for j in 5: var y := 0.20 + j * 0.19; var row := PackedVector3Array(); for q in 9: var x := q * 0.2 - 0.8; row.append(Vector3(x, y - 0.05 * sin(q * PI / 4.0) * sin(q * PI / 4.0) * (1.0 if j == 4 else 0.0), 0.10 + 0.03 * sin(j * PI / 4.0) - 0.14 * pow(j / 4.0, 3.0))); if q == 8: rows.append(row)
		both(b, rows, k.shade(k.main, 0.95), k.shade(k.main, 0.75), SKIN, Vector3(0, 0, 1))

static func deck(k: Kit, v: int) -> void: # runs along z: plates on ribs on a spine
	var b := k.base; Built.cube(b, I, Vector3(0, -0.095, 0), Vector3(3.9, 0.08, 4), k.shade(k.trim, 0.7), HULL)
	for i in 8:
		var j := i / 2; var s := -1.0 if i % 2 else 1.0; var rows := []; var z0 := j - 2.0
		for r in 3: var u := r / 2.0; var row := PackedVector3Array(); for q in 6: var w := q / 5.0; row.append(Vector3(s * (0.03 + w * 1.95), -0.018 + 0.018 * u - 0.03 * pow(w, 6.0), minf(z0 + u * 1.10, 2.0))); if q == 5: rows.append(row)
		var e := PackedVector3Array(); for p: Vector3 in rows[-1]: e.append(Vector3(p.x, p.y - 0.05, p.z))
		var c := k.vary(k.shade(k.main, 0.80), 0.10); sheet(b, rows, c, PLATE, Vector3.UP); sheet(b, [rows[-1], e], k.shade(c, 0.45), HULL, Vector3.BACK)
	spine(b, Vector3(0, -0.345, -2), Vector3(0, -0.345, 2), 0.15, 0.27, 4, bone(k))
	for s: float in [-1.0, 1.0]:
		b.sweep([Vector3(s * 1.93, -0.165, -2), Vector3(s * 1.93, -0.165, 2)], 0.11, k.shade(k.trim, 1.35), SKIN, I, 8, 1)
		for j in 4: var z := j - 1.5; b.sweep([Vector3(s * 0.12, -0.32, z), Vector3(s * 0.8, -0.40, z - 0.05), Vector3(s * 1.5, -0.32, z - 0.02), Vector3(s * 1.97, -0.13, z)], [0.11, 0.085, 0.07, 0.05], bone(k), HULL, I, 7, 3)
	if v == 1: sacs(b, Vector3(0.7, -0.42, 0.4), 0.10, 3, k); ball(k.far, Vector3(0.7, -0.55, 0.4), 0.14, glow(LIFE, 1.15), ON, 1.2, 5)
	var f := k.far; Built.cube(f, I, Vector3(0, -0.05, 0), Vector3(3.96, 0.09, 4), k.shade(k.main, 0.80), PLATE); f.sweep([Vector3(0, -0.33, -2), Vector3(0, -0.33, 2)], 0.21, bone(k), HULL, I, 5, 1)
	for s: float in [-1.0, 1.0]:
		f.sweep([Vector3(s * 1.93, -0.13, -2), Vector3(s * 1.93, -0.13, 2)], 0.11, k.shade(k.trim, 1.35), SKIN, I, 5, 1)
		for j in 4: var z := j - 1.5; f.sweep([Vector3(s * 0.12, -0.32, z), Vector3(s * 1.1, -0.38, z), Vector3(s * 1.97, -0.13, z)], [0.10, 0.075, 0.05], bone(k), HULL, I, 4, 1)

static func stair(k: Kit) -> void: # two cells long, climbs towards +z
	var b := k.base; var n := 25; var a := atan2(T, 8.0); var L := Vector2(T, 8.0).length()
	for q in n: var y := (q + 1) * T / n; var z := (q + 0.5) * 8.0 / n; Built.cube(b, I, Vector3(0, y - 0.03, z), Vector3(3.3, 0.05, 0.36), k.vary(k.shade(k.main, 0.85), 0.10), PLATE); b.sweep([Vector3(-1.66, y - 0.035, z - 0.17), Vector3(0, y - 0.028, z - 0.185), Vector3(1.66, y - 0.035, z - 0.17)], 0.034, k.shade(Parts.solid(BONE), 0.8), HULL, I, 6, 2)
	for s: float in [-1.0, 1.0]:
		spine(b, Vector3(s * 1.72, -0.12, 0.05), Vector3(s * 1.72, T - 0.12, 7.98), 0.13, 0.20, 9, bone(k)); b.sweep([Vector3(s * 1.74, 0.98, 0.1), Vector3(s * 1.76, T * 0.5 + 0.93, 4.0), Vector3(s * 1.74, T + 0.98, 7.9)], 0.045, k.shade(k.trim, 1.7), SKIN, I, 7, 6)
		for q in 7: var z := 0.35 + q * 1.22; var y := z / 8.0 * T; b.sweep([Vector3(s * 1.72, y, z), Vector3(s * 1.84, y + 0.5, z), Vector3(s * 1.74, y + 1.14, z - 0.06)], [0.075, 0.055, 0.015], bone(k), HULL, I, 7, 3)
	Built.cube(b, I, Vector3(0, T * 0.5 - 0.30, 4.0), Vector3(3.3, 0.05, L), k.shade(k.trim, 0.7), HULL, Vector3(-a, 0, 0)); for q in 6: var z := 0.6 + q * 1.36; var y := z / 8.0 * T; b.sweep([Vector3(-1.66, y - 0.28, z), Vector3(0, y - 0.56, z), Vector3(1.66, y - 0.28, z)], [0.07, 0.10, 0.07], bone(k), HULL, I, 7, 4)
	sacs(b, Vector3(0, 4.68 / 8.0 * T - 0.62, 4.68), 0.11, 3, k); var f := k.far
	for q in n: var y := (q + 1) * T / n; var z := (q + 0.5) * 8.0 / n; Built.cube(f, I, Vector3(0, y - 0.03, z), Vector3(3.3, 0.05, 0.36), k.shade(k.main, 0.85), PLATE)
	Built.cube(f, I, Vector3(0, T * 0.5 - 0.30, 4.0), Vector3(3.3, 0.05, L), k.shade(k.trim, 0.7), HULL, Vector3(-a, 0, 0)); for q in 6: var z := 0.6 + q * 1.36; var y := z / 8.0 * T; f.sweep([Vector3(-1.66, y - 0.28, z), Vector3(0, y - 0.56, z), Vector3(1.66, y - 0.28, z)], 0.085, bone(k), HULL, I, 4, 1)
	for s: float in [-1.0, 1.0]:
		f.sweep([Vector3(s * 1.72, -0.12, 0.05), Vector3(s * 1.72, T - 0.12, 7.98)], 0.17, bone(k), HULL, I, 5, 1); f.sweep([Vector3(s * 1.74, 0.98, 0.1), Vector3(s * 1.74, T + 0.98, 7.9)], 0.045, k.shade(k.trim, 1.7), SKIN, I, 4, 1)
		for q in 7: var z := 0.35 + q * 1.22; var y := z / 8.0 * T; f.sweep([Vector3(s * 1.72, y, z), Vector3(s * 1.84, y + 0.5, z), Vector3(s * 1.74, y + 1.14, z - 0.06)], [0.075, 0.055, 0.015], bone(k), HULL, I, 4, 1)

static func lid(k: Kit) -> void:
	var b := k.base; Built.cube(b, I, Vector3(0, -0.30, 0), Vector3(4, 0.08, 4), k.shade(k.main, 0.55), HULL); for q in 3: var z := q * 1.33 - 1.33; b.sweep([Vector3(-2, -0.36, z), Vector3(-0.7, -0.52, z), Vector3(0.7, -0.52, z), Vector3(2, -0.36, z)], [0.12, 0.09, 0.09, 0.12], bone(k), HULL, I, 7, 3)

static func post(k: Kit) -> void: # a shin: knuckle under the walkway, claws in the floor
	var b := k.base; var c := bone(k); b.sweep([Vector3(0, -4.52, 0.10), Vector3(0, -4.2, 0.08), Vector3(0, -3.0, -0.05), Vector3(0, -1.2, -0.05), Vector3(0, -0.5, 0.06), Vector3(0, -0.24, 0.10), Vector3(0, -0.06, 0.10)], [0.25, 0.155, 0.10, 0.095, 0.15, 0.24, 0.20], c, HULL, I, 9, 3)
	for q in 4: var d := Vector3(cos(q * TAU / 4 + 0.6), 0, sin(q * TAU / 4 + 0.6)); var o := Vector3(0, 0, 0.09); b.sweep([o + d * 0.06 + Vector3.UP * -3.95, o + d * 0.22 + Vector3.UP * -4.28, o + d * 0.42 + Vector3.UP * -4.45, o + d * 0.62 + Vector3.UP * -4.53], [0.05, 0.085, 0.065, 0.02], c, HULL, I, 6, 2)
	b.sweep([Vector3(0.09, -4.3, 0.12), Vector3(0.11, -3.0, -0.02), Vector3(0.10, -1.2, -0.02), Vector3(0.16, -0.4, 0.10)], [0.03, 0.028, 0.028, 0.05], k.shade(k.trim, 1.6), SKIN, I, 5, 3)
	k.far.sweep([Vector3(0, -4.52, 0.10), Vector3(0, -4.0, 0.06), Vector3(0, -3.0, -0.05), Vector3(0, -1.2, -0.05), Vector3(0, -0.24, 0.10)], [0.42, 0.14, 0.10, 0.10, 0.23], c, HULL, I, 5, 1)

static func root(k: Kit) -> void: # rounds off the corner of an island
	var b := k.base; b.lathe([[-0.4, 1.75], [0.7, 1.42], [1.6, 1.18]], 16, k.shade(k.trim, 1.3), ROCK)
	for i in 3: var y := 0.9 + i * 1.15; b.lathe([[y - 0.12, 0.95], [y, 1.14 - i * 0.06], [y + 1.0, 0.86], [y + 1.35, 0.82]], 18, k.vary(k.shade(k.main, 0.75 + i * 0.12), 0.06), PLATE)
	b.lathe([[4.40, 0.80], [4.56, 0.70], [4.62, 0.40], [4.62, 0.0]], 18, k.shade(k.main, 1.05), HULL)
	for q in 5: var d := Vector3(cos(q * TAU / 5 + 0.4), 0, sin(q * TAU / 5 + 0.4)); b.sweep([d * 0.62 + Vector3.UP * 3.3, d * 0.92 + Vector3.UP * 3.95, d * 1.13 + Vector3.UP * 4.5, d * 1.08 + Vector3.UP * 5.12], [0.03, 0.12, 0.10, 0.006], bone(k), HULL, I, 8, 4)
	ball(b, Vector3(0, 4.66, 0), 0.20, glow(LIFE, 1.1), ON, 0.8, 12)
static func stalk(k: Kit) -> void: # holds a walkway up over the melt
	var b := k.base; b.sweep([Vector3(0, -4.9, 0.12), Vector3(0, -3.2, 0.02), Vector3(0, -1.6, -0.04), Vector3(0, -0.45, 0.0), Vector3(0, -0.07, 0.0)], [0.95, 0.40, 0.33, 0.46, 0.30], k.shade(k.main, 0.85), PLATE, I, 14, 5)
	for q in 5: var d := Vector3(cos(q * TAU / 5), 0, sin(q * TAU / 5)); b.sweep([d * 1.25 + Vector3.UP * -4.6, d * 0.62 + Vector3.UP * -3.3, d * 0.42 + Vector3.UP * -1.8, d * 0.66 + Vector3.UP * -0.05], [0.20, 0.12, 0.09, 0.05], bone(k), HULL, I, 7, 3); k.far.sweep([d * 1.25 + Vector3.UP * -4.6, d * 0.52 + Vector3.UP * -2.6, d * 0.62 + Vector3.UP * -0.42], [0.20, 0.11, 0.05], bone(k), HULL, I, 4, 1)
	k.far.sweep([Vector3(0, -4.9, 0.12), Vector3(0, -3.2, 0.02), Vector3(0, -0.45, 0.0)], [0.95, 0.40, 0.44], k.shade(k.main, 0.85), PLATE, I, 7, 1)

# ---------------------------------------------------------------- the big things

const ARCH := [Vector3(0, -0.3, 0.25), Vector3(0, 4.0, -0.40), Vector3(0, 9.0, -1.35), Vector3(0, 15.0, -0.9), Vector3(0, 21.0, 2.8), Vector3(0, 26.0, 9.0), Vector3(0, 29.0, 16.3)]
## Half an arch: stands at the edge of an island, leans out, and comes in overhead towards +z, where its twin meets it on the spine.
static func rib(k: Kit) -> void:
	var b := k.base; var c := bone(k); b.sweep(ARCH, [0.72, 0.52, 0.50, 0.46, 0.42, 0.36, 0.30], c, HULL, I, 14, 6, 0.72)
	b.sweep([Vector3(0, 0.1, 0.25), Vector3(0, -1.5, 0.45), Vector3(0, -3.2, 0.52), Vector3(0, -4.7, 0.62)], [0.74, 0.60, 0.56, 0.74], k.shade(c, 0.8), HULL, I, 12, 4, 0.72) # and goes on down the wall to the melt
	b.lathe([[-0.75, 0.55], [-0.30, 0.98], [-0.02, 1.15], [0.35, 1.0], [0.75, 0.66]], 14, k.shade(k.main, 0.85), PLATE); for q in 6: var d := Vector3(cos(q * TAU / 6), 0, sin(q * TAU / 6)); horn(b, d * 1.05 + Vector3(0, 0.05, 0), d * 0.84 + Vector3.UP * 0.55, d * 0.55 + Vector3.UP * 1.15, 0.15, k.shade(k.main, 1.1)) # it grows out of the floor
	b.sweep(ARCH.map(func(p: Vector3) -> Vector3: return p + Vector3(0.40, 0.0, 0.10)), [0.16, 0.13, 0.12, 0.11, 0.10, 0.08, 0.06], k.shade(k.trim, 1.6), SKIN, I, 7, 6)
	for e: Array in [[2, 0.5], [3, 0.4], [4, 0.45], [5, 0.3]]: var p: Vector3 = (ARCH[e[0]] as Vector3).lerp(ARCH[int(e[0]) + 1], e[1]); var t: Vector3 = ((ARCH[int(e[0]) + 1] as Vector3) - (ARCH[e[0]] as Vector3)).normalized(); var o := t.cross(Vector3.RIGHT); horn(b, p + o * 0.25, p + o * 1.1 + t * 0.5, p + o * 1.5 + t * 1.5, 0.26, c) # thorns along its back

## The heart: eight petals of shell round a core of light, and four gutters that carry what it pumps out over the walkway.
static func heart(k: Kit) -> void:
	var b := k.base; var S := [[0.0, 4.75, 1.0], [1.2, 4.55, 1.0], [3.0, 4.62, 1.0], [5.0, 5.05, 1.0], [7.0, 5.25, 0.97], [9.0, 4.75, 0.88], [11.0, 4.05, 0.70], [12.4, 4.30, 0.45], [13.6, 5.15, 0.10]]
	b.lathe([[0.0, 4.35], [3.0, 4.25], [5.0, 4.65], [7.0, 4.85], [9.0, 4.30], [10.4, 3.75]], 32, glow(LIFE, 0.62), ON)
	for q in 8:
		var a0 := (q + 0.5) * TAU / 8; var rows := []; var keel := []
		for e: Array in S:
			var row := PackedVector3Array(); var half := TAU / 16.0 * 0.955 * float(e[2])
			for i in 9: var w := i / 4.0 - 1.0; var a := a0 + w * half; row.append(Vector3(cos(a), 0, sin(a)) * (float(e[1]) + 0.16 * (1.0 - w * w)) + Vector3.UP * float(e[0]))
			rows.append(row); keel.append(Vector3(cos(a0), 0, sin(a0)) * (float(e[1]) + 0.20) + Vector3.UP * float(e[0]))
		var out := Vector3(cos(a0), 0.1, sin(a0)); both(b, rows, k.vary(k.shade(k.main, 0.95), 0.10), k.shade(k.main, 0.55), PLATE, out, I, 0.10); b.sweep(keel, [0.34, 0.24, 0.20, 0.20, 0.19, 0.17, 0.15, 0.12, 0.03], bone(k), HULL, I, 9, 3)
		for e: Array in [[3, 0.55], [5, 0.5]]: for s: float in [-1.0, 1.0]: var r: PackedVector3Array = rows[e[0]]; var p: Vector3 = keel[e[0]]; b.sweep([p, p.lerp(r[4 + int(s) * 2], 0.6) + out * 0.12 + Vector3.UP * 0.5, r[4 + int(s) * 4] + Vector3.UP * 0.9 + out * 0.02], [0.10, 0.07, 0.03], bone(k), HULL, I, 6, 3)
	b.lathe([[-0.05, 5.6], [0.5, 5.15], [0.95, 4.7]], 32, k.shade(k.trim, 1.25), PLATE) # its foot
	for q in 16: var a := (q + 0.25) * TAU / 16; if absf(wrapf(a, -PI * 0.25, PI * 0.25)) > 0.16: var d := Vector3(cos(a), 0, sin(a)); b.sweep([d * 4.36 + Vector3.UP * 1.95, d * 4.80 + Vector3.UP * 1.30, d * 5.25 + Vector3.UP * 0.55, d * 5.7 + Vector3.UP * 0.08, d * 6.2 + Vector3.UP * -0.06], [0.07, 0.13, 0.16, 0.14, 0.06], k.vary(k.shade(k.trim, 1.5), 0.1), SKIN, I, 8, 3)
	for q in 4: # the gutters
		var f := Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO); var rows := []; var inner := []
		for i in 9:
			var z := 4.4 + i * 0.985; var row := PackedVector3Array(); var r2 := PackedVector3Array(); var bump := 0.05 if i % 2 else 0.0
			for e in 9: var a := PI + e * PI / 8; row.append(Vector3(cos(a) * (0.62 + bump), 3.22 + sin(a) * (0.55 + bump), z)); r2.append(Vector3(cos(a) * 0.50, 3.22 + sin(a) * 0.40, z)); if e == 8: rows.append(row); inner.append(r2)
		sheet(b, rows, k.shade(k.main, 0.9), PLATE, Vector3.DOWN, f); sheet(b, inner, k.shade(k.trim, 0.8), HULL, Vector3.UP, f)
		for s: float in [-1.0, 1.0]: b.sweep([f * Vector3(s * 0.57, 3.24, 4.4), f * Vector3(s * 0.57, 3.24, 8.4), f * Vector3(s * 0.57, 3.24, 12.35)], [0.10, 0.09, 0.08], bone(k), HULL, I, 8, 4)
		for z: float in [7.6, 11.2]: for s: float in [-1.0, 1.0]: b.sweep([f * Vector3(s * 1.17, -0.08, z), f * Vector3(s * 1.13, 0.16, z), f * Vector3(s * 1.07, 0.55, z), f * Vector3(s * 0.95, 1.5, z), f * Vector3(s * 0.75, 2.6, z), f * Vector3(s * 0.35, 2.80, z)], [0.30, 0.17, 0.11, 0.09, 0.08, 0.05], bone(k), HULL, I, 7, 3)

static func husk(k: Kit, f: Transform3D) -> void: # half a pod, open at the front, with somebody in it
	var b := k.base; var rows := []; var S := [[0.0, 0.46], [0.25, 0.56], [0.9, 0.66], [1.6, 0.64], [2.1, 0.52], [2.5, 0.30], [2.75, 0.06]]
	for e: Array in S:
		var row := PackedVector3Array(); var y: float = e[0]; var open_ := lerpf(0.60, 0.42, clampf(y / 2.6, 0.0, 1.0)) * PI
		for i in 13: var a := -PI * 0.5 + (i / 6.0 - 1.0) * open_; row.append(Vector3(cos(a) * float(e[1]), y, sin(a) * float(e[1]) * 0.85 - 0.02 + 0.30 * pow(y / 2.75, 3.0)))
		rows.append(row)
	both(b, rows, k.vary(k.shade(k.main, 1.0), 0.08), k.shade(k.trim, 1.1), PLATE, Vector3(0, 0, -1), f, -0.05)
	for i: int in [0, 12]: b.sweep(rows.map(func(r: PackedVector3Array) -> Vector3: return f * r[i]), [0.07, 0.075, 0.07, 0.065, 0.055, 0.04, 0.02], bone(k), HULL, I, 7, 3)
	for i: int in [4, 8]: b.sweep(rows.slice(0, 6).map(func(r: PackedVector3Array) -> Vector3: return f * (r[i] * Vector3(0.90, 1, 0.90))), [0.03, 0.035, 0.03, 0.03, 0.025, 0.015], glow(LIFE, 0.8), ON, I, 6, 3)
	b.lathe([[-0.02, 0.72], [0.06, 0.66], [0.09, 0.50], [0.09, 0.0]], 16, k.shade(k.trim, 1.3), HULL, f)
	for q in 4: var a := PI * (1.1 + q * 0.27); var d := Vector3(cos(a), 0, sin(a)); b.sweep([f * (d * 0.55 + Vector3.UP * 0.5), f * (d * 0.85 + Vector3.UP * 0.12), f * (d * 1.1 - Vector3.UP * 0.03)], [0.05, 0.075, 0.03], k.shade(k.trim, 1.6), SKIN, I, 7, 3)

static func eggs(k: Kit) -> void: # chest-high to a robot
	var b := k.base; var S := Transform3D(Basis.from_scale(Vector3(1, 1, 0.70)), Vector3.ZERO); b.lathe([[0.0, 1.22], [0.10, 1.05], [0.15, 0.6], [0.15, 0.0]], 24, k.shade(k.trim, 1.2), HULL, S)
	for q in 13: # the nest: strands wound round it, and some that hold on to the floor
		var a := q * TAU / 13; var w := 0.62 + 0.1 * (q % 3); var p := []; for i in 4: var u := a + i * w / 3.0; p.append(S * (Vector3(cos(u), 0, sin(u)) * (1.24 - 0.05 * (q % 2) + 0.03 * i) + Vector3.UP * (0.02 + 0.09 * sin(i * PI / 3.0) + 0.03 * (q % 3))))
		b.sweep(p, [0.03, 0.075, 0.07, 0.02], k.vary(k.shade(k.trim, 1.7), 0.15), SKIN, I, 6, 2)
	for q in 6: var a := q * TAU / 6 + 0.3; var d := Vector3(cos(a), 0, sin(a)); var o := Vector3(-d.z, 0, d.x); b.sweep([S * (d * 1.0 + Vector3.UP * 0.12), S * (d * 1.42 + o * 0.08 + Vector3.UP * 0.05), S * (d * 1.85 + o * 0.22), S * (d * 2.2 + o * 0.15 - Vector3.UP * 0.03)], [0.07, 0.065, 0.045, 0.015], k.shade(k.trim, 1.6), SKIN, I, 6, 2)
	for q in 7:
		var p: Vector3 = [Vector3(-0.78, 0.40, 0.12), Vector3(0.02, 0.46, 0.22), Vector3(0.78, 0.38, 0.10), Vector3(-0.40, 0.42, -0.36), Vector3(0.42, 0.44, -0.34), Vector3(-0.30, 0.88, -0.05), Vector3(0.34, 0.84, 0.02)][q]; var r: float = [0.40, 0.44, 0.39, 0.38, 0.40, 0.33, 0.31][q]; var c := k.vary(k.shade(k.main, 1.15), 0.12); egg(b, k, p, r, q * 1.3, c)
## Four leaves of leather that have begun to part at the top, light in the gap, ridges down the sides.
static func egg(b: Parts.Builder, k: Kit, at: Vector3, r: float, turn: float, col: Color) -> void:
	var rows := []; var S := [[-0.92, 0.30], [-0.70, 0.72], [-0.30, 0.98], [0.15, 0.97], [0.55, 0.76], [0.85, 0.47], [1.08, 0.27], [1.16, 0.17], [1.08, 0.10]]; var n := 24
	for e: Array in S:
		var row := PackedVector3Array(); var u: float = clampf((float(e[0]) - 0.2) / 0.9, 0.0, 1.0)
		for q in n: var a := q * TAU / n + turn; var part := absf(cos(2.0 * (a - turn))); var d := float(e[1]) * (1.0 + 0.025 * cos(a * 12.0)) * (1.0 - 0.34 * u * pow(1.0 - part, 3.0)); row.append(at + Vector3(cos(a) * d, float(e[0]) - 0.20 * u * pow(1.0 - part, 2.0), sin(a) * d) * r)
		rows.append(row)
	b.skin(rows, col, PLATE); var top := at + Vector3.UP * r * 0.86; for q in 8: var a := q * TAU / 8 + turn; var e := a + TAU / 8; b.tri(top, top + Vector3(cos(a), 0, sin(a)) * r * 0.40, top + Vector3(cos(e), 0, sin(e)) * r * 0.40, top - Vector3.UP * 9.0, I, glow(LIFE, 0.8), ON)
	for q in 4: # the seams
		var a := turn + (q + 0.5) * PI * 0.5; var o := Vector3(cos(a), 0, sin(a)); b.sweep([at + (o * 0.36 + Vector3.UP * 0.86) * r, at + (o * 0.60 + Vector3.UP * 0.58) * r, at + (o * 0.87 + Vector3.UP * 0.15) * r, at + (o * 0.955 - Vector3.UP * 0.15) * r], [0.035 * r, 0.05 * r, 0.03 * r, 0.004], glow(LIFE, 0.65), ON, I, 5, 2)

static func basin(k: Kit) -> void: # melt in a bowl of shell, held up by three claws; the melt itself is put in by furnish()
	var b := k.base; var rows := []; for e: Array in [[0.55, 0.30], [0.62, 0.85], [0.95, 1.35], [1.45, 1.70], [1.86, 1.78]]: var row := PackedVector3Array(); for q in 24: row.append(Vector3(cos(q * TAU / 24), 0, sin(q * TAU / 24)) * float(e[1]) * (1.0 + 0.03 * cos(q * TAU / 4)) + Vector3.UP * float(e[0])); if q == 23: rows.append(row)
	b.skin(rows, k.main, PLATE, I, false); b.lathe([[1.86, 1.80], [1.93, 1.70], [1.86, 1.58], [1.3, 1.45]], 24, bone(k), HULL)
	for q in 3: var a := q * TAU / 3 + 0.5; var d := Vector3(cos(a), 0, sin(a)); b.sweep([d * 1.75 + Vector3.UP * -0.05, d * 1.55 + Vector3.UP * 0.65, d * 1.80 + Vector3.UP * 1.4, d * 1.90 + Vector3.UP * 2.05, d * 1.50 + Vector3.UP * 2.42], [0.24, 0.13, 0.11, 0.075, 0.006], bone(k), HULL, I, 9, 4); for t in 3: for s: float in [-1.0, 1.0]: var o := Vector3(-d.z, 0, d.x) * s; var h := 0.45 + t * 0.52; var r: float = [1.60, 1.78, 1.96][t]; horn(b, d * r + o * 0.05 + Vector3.UP * h, d * (r + 0.05) + o * 0.24 + Vector3.UP * (h + 0.10), d * (r + 0.02) + o * 0.34 + Vector3.UP * (h + 0.30), 0.055, bone(k)); if t == 0 and s > 0.0: b.sweep([d * 1.75 + Vector3.UP * 0.1, d * 2.05 + Vector3.UP * 0.05, d * 2.35 - Vector3.UP * 0.02], [0.12, 0.09, 0.02], bone(k), HULL, I, 7, 2)
static func gill(k: Kit) -> void: # where the island breathes
	var b := k.base; for i in 3: b.lathe([[i * 0.5 - 0.02 - (0.10 if i else 0.0), 1.62 - i * 0.40 + (0.06 if i else 0.0)], [i * 0.5 + 0.18, 1.50 - i * 0.40], [i * 0.5 + 0.62, [0.95, 0.70, 0.35][i]]], 16, k.vary(k.shade(k.main, 0.8 + i * 0.12), 0.05), PLATE)
	b.lathe([[1.24, 0.66], [1.40, 0.62], [1.56, 0.50], [1.48, 0.36]], 14, bone(k), HULL); b.lathe([[1.46, 0.40], [1.461, 0.01]], 14, glow(LIFE, 0.8), ON); for q in 7: var d := Vector3(cos(q * TAU / 7), 0, sin(q * TAU / 7)); horn(b, d * 0.52 + Vector3.UP * 1.35, d * 0.66 + Vector3.UP * 1.72, d * 0.45 + Vector3.UP * 2.0, 0.07, bone(k))

# ---------------------------------------------------------------- the lines

## What stands still of one section of a line: a low ribbed body to carry the belt, a maw at either end, and three legs over the station.
static func _line(k: Kit, job: String) -> void:
	var b := k.base; var y := AssemblyLine.TOP; var L := AssemblyLine.LONG; var mid := AssemblyLine.at(AssemblyLine.MID).origin.x
	Built.cube(b, I, Vector3(L * 0.5, 0.26, 0), Vector3(L - 0.2, 0.44, 1.40), k.shade(k.trim, 0.5), HULL)
	for s: float in [-1.0, 1.0]:
		for q in 12: # one fold of the body each
			var x0 := 0.1 + q * (L - 0.2) / 12.0; var rows := []
			for e: Array in [[-0.02, 0.80, 0.0], [0.16, 0.93, 0.05], [0.40, 0.88, 0.03], [0.55, 0.78, 0.0]]: var row := PackedVector3Array(); for i in 7: var u := i / 6.0; row.append(Vector3(x0 + u * 1.36, e[0], s * (float(e[1]) - 0.09 + 0.10 * pow(u, 0.7) + float(e[2]) * sin(u * PI)))); if i == 6: rows.append(row)
			sheet(b, rows, k.vary(k.shade(k.main, 0.95), 0.08), PLATE, Vector3(0, 0, s))
			if q % 2: ball(b, Vector3(x0 + 0.65, 0.30, s * 0.90), 0.06, glow(LIFE, 0.9), ON, 1.0, 8)
		b.sweep([Vector3(0.1, y - 0.03, s * 0.80), Vector3(L - 0.1, y - 0.03, s * 0.80)], 0.055, bone(k), HULL, I, 8, 1)
	maw(k, 0.98, -1.0); maw(k, L - 0.98, 1.0)
	for e: Array in [[-1.45, 1.42], [1.45, 1.42], [0.0, -1.42]]:
		var p := Vector3(mid + float(e[0]), 0, e[1]); var o := Vector3(e[0], 0, e[1]).normalized(); b.sweep([p, p + o * 0.10 + Vector3.UP * 1.2, p + o * 0.28 + Vector3.UP * 2.6, p.lerp(Vector3(mid, 0, 0), 0.30) + Vector3.UP * 3.85, Vector3(mid, 4.35, 0)], [0.10, 0.13, 0.17, 0.13, 0.20], bone(k), HULL, I, 9, 4)
		horn(b, p + o * 0.30 + Vector3.UP * 2.55, p + o * 0.62 + Vector3.UP * 3.0, p + o * 0.70 + Vector3.UP * 3.55, 0.12, bone(k)); b.lathe([[-0.02, 0.34], [0.10, 0.24], [0.22, 0.12]], 12, k.shade(k.main, 0.9), HULL, Transform3D(Basis(), p))
	b.lathe([[3.96, 0.10], [4.02, 0.42], [4.30, 0.58], [4.62, 0.50], [4.86, 0.22], [4.90, 0.0]], 18, k.shade(k.main, 0.95), PLATE, Transform3D(Basis(), Vector3(mid, 0, 0))); for s: float in [-1.0, 1.0]: sacs(b, Vector3(mid + s * 0.62, 3.98, 0.55), 0.10, 3, k)
	var rows := []; for j in 5: var row := PackedVector3Array(); for i in 13: var u := i / 6.0 - 1.0; row.append(Vector3(mid + u * 1.52, 4.50 + (j - 2) * 0.165 * (1.0 - 0.45 * u * u * u * u), 1.50 - 0.05 * u * u - 0.02 * absf(j - 2))); if i == 12: rows.append(row)
	both(b, rows, Parts.solid("17111f"), k.trim, SKIN, Vector3(0, 0, 1), I, 0.06); for j: int in [0, 4]: b.sweep(Array(rows[j]).filter(func(_p: Vector3) -> bool: return true), 0.035, bone(k), HULL, I, 7, 1)
	for s: float in [-1.0, 1.0]: b.sweep([Vector3(mid + s * 0.35, 4.35, 0.3), Vector3(mid + s * 0.7, 4.60, 0.95), Vector3(mid + s * 0.9, 4.50, 1.46)], [0.08, 0.06, 0.05], bone(k), HULL, I, 7, 3)
	for s: float in [-1.0, 1.0]: # the stumps the legs grow from
		var o := Vector3(mid + s * 1.36, 0, -1.42); b.lathe([[-0.03, 0.52], [0.06, 0.44], [0.22, 0.31], [0.40, 0.29], [0.53, 0.36], [0.56, 0.0]], 14, k.shade(k.main, 0.9), PLATE, Transform3D(Basis(), o))
		for q in 5: var d := Vector3(cos(q * TAU / 5 + 0.3), 0, sin(q * TAU / 5 + 0.3)); b.sweep([o + d * 0.30 + Vector3.UP * 0.46, o + d * 0.40 + Vector3.UP * 0.20, o + d * 0.62 + Vector3.UP * -0.02], [0.05, 0.065, 0.02], bone(k), HULL, I, 7, 3)
	var nub := Vector3(mid + 2.5, 0, 1.42); b.lathe([[-0.03, 0.36], [0.10, 0.27], [0.55, 0.17], [0.85, 0.24], [0.98, 0.20], [1.02, 0.0]], 12, k.shade(k.main, 0.95), PLATE, Transform3D(Basis(), nub)); for q in 3: ball(b, nub + Vector3(cos(q * TAU / 3) * 0.10, 1.03, sin(q * TAU / 3) * 0.10), 0.055, glow(LIFE, 0.9), ON, 1.0, 8) # somebody's idea of a desk
	for x: float in Plant.RACKS: shelf(k, Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -1.47)))
	if job == "wake": for s: float in [-1.0, 1.0]: b.sweep([Vector3(mid + s * 0.2, 4.2, -0.2), Vector3(mid + s * 0.62, 3.6, -0.3), Vector3(mid + s * 0.52, 3.0, -0.3)], [0.09, 0.07, 0.03], glow(SPARK, 0.8), ON, I, 7, 4)

static func maw(k: Kit, x: float, side: float) -> void: # hides what goes in and what comes out; side: which end is shut
	var b := k.base; var half := 0.96; var prof := func(u: float, r: float) -> Vector3: # a pointed arch, u from -1 to 1
		var a := absf(u); return Vector3(0, 3.42 * r * (1.0 - pow(a, 2.7)) + 0.0, signf(u) * 1.24 * r * pow(a, 0.62))
	for i in 3: # three hoods, each a little over the next, towards the open end
		var rows := []; var x0 := x + side * (half - i * 0.62); var x1 := x + side * (half - i * 0.62 - 0.86); var r0 := 0.90 + i * 0.030; var r1 := 0.975 + i * 0.030
		for j in 5: var u := j / 4.0; var row := PackedVector3Array(); for q in 17: var p: Vector3 = prof.call(q / 8.0 - 1.0, lerpf(r0, r1, pow(u, 1.5))); row.append(Vector3(lerpf(x0, x1, u), p.y, p.z)); if q == 16: rows.append(row)
		sheet(b, rows, k.vary(k.shade(k.main, 0.85 + 0.10 * i), 0.05), PLATE, Vector3(0, 1, 0)); var lining := []
		for r: PackedVector3Array in rows:
			var n := PackedVector3Array(); for p in r: n.append(Vector3(p.x, p.y - 0.06, p.z * 0.955))
			lining.append(n)
		sheet(b, lining, k.shade(k.trim, 0.35), HULL, Vector3(0, -1, 0))
	var rim := []; for q in 17: var p: Vector3 = prof.call(q / 8.0 - 1.0, 1.03); rim.append(Vector3(x - side * half, p.y, p.z)); if q == 16: b.sweep(rim, 0.085, bone(k), HULL, I, 8, 2)
	for q in 13: var u := (q - 6) / 6.6; var p: Vector3 = prof.call(u, 1.0); var c := Vector3(0, 1.5, 0); var d := (c - p).normalized(); if p.y > 0.75: horn(b, Vector3(x - side * half, p.y, p.z), Vector3(x - side * (half + 0.05), p.y, p.z) + d * 0.24, Vector3(x - side * (half - 0.05), p.y, p.z) + d * (0.46 if q % 2 else 0.62), 0.065, bone(k)) # teeth
	var back := []; for j in 5: var r := lerpf(0.02, 0.90, j / 4.0); var row := PackedVector3Array(); for q in 17: var p: Vector3 = prof.call(q / 8.0 - 1.0, r); row.append(Vector3(x + side * (half - 0.02 - 0.16 * sin(j * PI / 4.0) * 0.0 + 0.10 * (1.0 - j / 4.0)), p.y + 1.1 * (1.0 - r), p.z)); if q == 16: back.append(row)
	both(b, back, k.shade(k.main, 0.65), k.shade(k.trim, 0.3), PLATE, Vector3(side, 0, 0)); for q in 5: var p: Vector3 = prof.call((q - 2) * 0.36, 0.84); b.sweep([Vector3(x + side * (half + 0.10), 1.12, 0), Vector3(x + side * (half + 0.09), (p.y + 1.2) * 0.5, p.z * 0.5), Vector3(x + side * (half + 0.02), p.y, p.z)], [0.09, 0.07, 0.05], bone(k), HULL, I, 7, 3)

static func shelf(k: Kit, f: Transform3D) -> void: # the same heights as Plant's rack, so the same spare parts lie on it
	var b := k.base; for y: float in [0.16, 0.86, 1.56, 2.26]: Built.cube(b, f, Vector3(0, y, 0), Vector3(2.94, 0.035, 0.78), k.shade(k.trim, 1.5), PLATE); for s: float in [-1.0, 1.0]: b.sweep([f * Vector3(-1.5, y - 0.01, s * 0.40), f * Vector3(0, y - 0.03, s * 0.42), f * Vector3(1.5, y - 0.01, s * 0.40)], 0.04, bone(k), HULL, I, 7, 2)
	for x: float in [-1.46, 0.0, 1.46]: for s: float in [-1.0, 1.0]: b.sweep([f * Vector3(x, -0.03, s * 0.42), f * Vector3(x, 0.8, s * 0.50), f * Vector3(x, 1.7, s * 0.49), f * Vector3(x, 2.42, s * 0.34)], [0.075, 0.05, 0.05, 0.02], bone(k), HULL, I, 7, 3)

## The moving parts of AssemblyLine, in this place's style.
static func slats(k: Kit) -> ArrayMesh:
	var b := Parts.Builder.new(); var S := AssemblyLine.SLAT; var y := AssemblyLine.TOP; for i in int((AssemblyLine.LONG - 1.4) / S): var x := 0.6 + i * S; var rows := []; for r in 3: var u := r / 2.0; var row := PackedVector3Array(); for q in 5: var w := q / 2.0 - 1.0; row.append(Vector3(x - S * 0.5 + u * (S + 0.03), y - 0.050 + 0.040 * u, w * 0.71)); if q == 4: rows.append(row); if r == 2: sheet(b, rows, k.vary(k.shade(k.trim, 1.9), 0.12), PLATE, Vector3.UP)
	return b.done()
static func cradle(k: Kit) -> ArrayMesh: # under every robot
	var b := Parts.Builder.new(); b.lathe([[-0.05, 0.50], [-0.01, 0.46], [0.0, 0.30], [0.0, 0.0]], 16, k.shade(k.main, 1.0), PLATE); for q in 6: var a := q * TAU / 6 + 0.52; var d := Vector3(cos(a), 0, sin(a)); horn(b, d * 0.44 + Vector3.UP * -0.03, d * 0.50 + Vector3.UP * 0.15, d * 0.36 + Vector3.UP * 0.27, 0.05, Parts.solid(BONE))
	spine(b, Vector3(0, 0.0, 0.40), Vector3(0, 0.95, 0.30), 0.040, 0.070, 5, Parts.solid(BONE)); for s: float in [-1.0, 1.0]: b.sweep([Vector3(0, 0.92, 0.30), Vector3(s * 0.20, 0.95, 0.24), Vector3(s * 0.24, 0.94, 0.08)], [0.04, 0.03, 0.008], Parts.solid(BONE), HULL, I, 6, 3)
	return b.done()
static func leg(k: Kit, tool_: String) -> Array: # an insect's, without the insect: hip, thigh, shin, tip
	var c := Parts.solid(BONE); var d := k.shade(k.main, 1.05); var R := AssemblyLine.REACH; var out := []
	var b := Parts.Builder.new(); b.lathe([[-0.02, 0.36], [0.10, 0.30], [0.28, 0.20], [0.42, 0.16]], 14, d, PLATE); ball(b, Vector3(0, 0.42, 0), 0.17, k.shade(k.trim, 1.4), SKIN, 1.0, 12); out.append(b.done())
	b = Parts.Builder.new(); b.sweep([Vector3(0, -0.08, 0), Vector3(0, 0.22, 0.035), Vector3(0, 0.62, 0.03), Vector3(0, R[0], 0)], [0.09, 0.115, 0.085, 0.065], d, PLATE, I, 10, 4, 0.8); horn(b, Vector3(0, R[0] - 0.05, -0.02), Vector3(0, R[0] + 0.14, -0.10), Vector3(0, R[0] + 0.30, -0.05), 0.06, c); for q in 3: horn(b, Vector3(0, 0.28 + q * 0.2, 0.09), Vector3(0, 0.33 + q * 0.2, 0.17), Vector3(0, 0.42 + q * 0.2, 0.20), 0.025, c); if q == 2: out.append(b.done())
	b = Parts.Builder.new(); ball(b, Vector3.ZERO, 0.075, k.shade(k.trim, 1.4), SKIN, 1.0, 10); b.sweep([Vector3(0, 0.0, 0), Vector3(0, 0.25, -0.03), Vector3(0, 0.6, -0.02), Vector3(0, R[1], 0)], [0.055, 0.070, 0.050, 0.035], c, HULL, I, 9, 4, 0.75); b.sweep([Vector3(0.05, 0.05, 0.03), Vector3(0.062, 0.4, 0.02), Vector3(0.035, R[1] - 0.05, 0.02)], 0.014, glow(LIFE, 0.7), ON, I, 5, 4); out.append(b.done())
	b = Parts.Builder.new(); ball(b, Vector3.ZERO, 0.048, k.shade(k.trim, 1.4), SKIN, 1.0, 9)
	if tool_ == "wake": for q in 3: var a := q * TAU / 3; b.sweep([Vector3(cos(a) * 0.02, 0.02, sin(a) * 0.02), Vector3(cos(a) * 0.07, 0.17, sin(a) * 0.07), Vector3(cos(a) * 0.012, R[2], sin(a) * 0.012)], [0.026, 0.020, 0.004], c, HULL, I, 7, 4)
	else: b.sweep([Vector3(0, 0, 0), Vector3(0, 0.14, 0.02), Vector3(0, R[2], 0)], [0.036, 0.030, 0.004], c, HULL, I, 8, 4)
	ball(b, Vector3(0, R[2] * 0.62, 0.035), 0.022, glow(LIFE, 1.4), ON, 1.2, 8); out.append(b.done()); return out
static func hook(k: Kit) -> ArrayMesh: # what a part hangs from, under the tendon that goes round
	var b := Parts.Builder.new(); ball(b, Vector3(0, 0.03, 0), 0.09, k.shade(k.main, 1.1), PLATE, 1.0, 10); b.sweep([Vector3(0, 0.0, 0), Vector3(0, -0.16, 0.02), Vector3(0, -0.36, 0)], [0.05, 0.022, 0.03], k.shade(k.trim, 1.8), SKIN, I, 7, 3); for s: float in [-1.0, 1.0]: horn(b, Vector3(0, -0.34, 0), Vector3(s * 0.13, -0.40, 0), Vector3(s * 0.10, -0.54, 0), 0.028, Parts.solid(BONE)); b.sweep([Vector3(s * 0.03, -0.20, 0.02), Vector3(s * 0.16, -0.27, 0.05), Vector3(s * 0.21, -0.42, 0.05), Vector3(s * 0.17, -0.60, 0.08)], [0.016, 0.022, 0.02, 0.012], k.shade(k.trim, 1.6), SKIN, I, 6, 3)
	return b.done()

# ---------------------------------------------------------------- putting it all where it goes

static func furnish(y: City) -> void:
	var a := y.a; var W := y.W
	for i in W * y.H: # corners of the islands
		var c := Vector2i(i % W, i / W); if y.rock[0][i] == 0: continue
		for w: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			if not y.solid(0, c + Vector2i(w.x, 0)) and not y.solid(0, c + Vector2i(0, w.y)): a._structure("city_b_root", Transform3D(Basis(), y.at(0, c.x + w.x * 0.5, c.y + w.y * 0.5)), "", 1)
	_props(y)
	for op: Array in y.P.ops:
		if op[0] == "furnace":
			var at := y.at(1, op[1], op[2]); a._structure("city_b_heart", Transform3D(Basis(), at), "", 1); for q in 4: Plant.pour(y, Transform3D(Basis(Vector3.UP, q * PI * 0.5), at), 4.3, 12.45, 2.98)
			Plant.pool(a, at + Vector3.UP * 9.8, 3.9); a._lamp(at + Vector3.UP * 12.5, Color(LIFE), 3.0, 12.0)
		elif op[0] == "line": _set_line(y, op)
		elif op[0] == "thing":
			var f := Transform3D(Basis(Vector3.UP, op[5] * PI * 0.5), y.at(op[2], op[3], op[4]))
			match op[1]:
				"husks": for q in 3: Plant.finished(a, y, f * Transform3D(Basis(Vector3.UP, PI), Vector3((q - 1) * 1.5, 0.10, -0.06)), true)
				"basin": Plant.pool(a, f.origin + Vector3.UP * 1.62, 1.56); a._lamp(f.origin + Vector3.UP * 2.6, Color(LIFE), 1.8, 8.0)
				"gill": Plant.plume(a, f.origin + Vector3.UP * 1.6, 1.0, 9.0, 0.30, op[3] * 1.7, 0.05)
		elif op[0] == "rib": # x, z of the foot, and which way it leans over: 1 south, -1 north
			a._structure("city_b_rib", Transform3D(Basis(Vector3.UP, 0.0 if op[3] > 0 else PI), y.at(1, op[1], op[2])), "", 1)
	_nave(y); _tendon(y); Plant.world(y); _horizon(y)

static func _set_line(y: City, op: Array) -> void:
	var a := y.a; var f := Transform3D(Basis(), y.at(1, float(op[1]) - 0.5, op[3])) if op[4] > 0 else Transform3D(Basis(Vector3.UP, PI), y.at(1, float(op[2]) + 0.5, op[3])); a._structure("city_f_line_" + op[5], f, "", 1)
	for i in 2: Plant.spares(a, y, f * Transform3D(Basis(Vector3.UP, PI), Vector3(Plant.RACKS[i], 0, -1.47)), {body = ["bodies", "bodies"], arms = ["limbs", "limbs"], head = ["heads", "heads"], wake = ["limbs", "bodies"]}[op[5]][i])
	var n := AssemblyLine.new(); n.transform = f; a.add_child(n); n.setup(a, op[5], "xeno", float(op[1]) * 0.37 + float(op[3])); var mid := AssemblyLine.at(AssemblyLine.MID).origin.x
	Plant.words(a, f * Transform3D(Basis(), Vector3(mid, 4.50, 1.515)), SIGNS[op[5]], 0.32, "c8ffb0", 1.2, 60.0); a._lamp(f * Vector3(mid, 3.2, 0.75), Color("c4ff9a"), 1.2, 7.0)

## Whatever holds the walkways up where no wall does.
static func _props(y: City) -> void:
	var a := y.a
	for l in range(1, 4):
		for i in y.W * y.H:
			if y.on[l][i] != City.DECK: continue
			var c := Vector2i(i % y.W, i / y.W); var side := false; for w: Vector2i in City.WAYS: side = side or y.solid(l - 1, c + w)
			if side or l == 3 and (c.x + c.y) % 3: continue
			var ns := y.stands(l, c + Vector2i(0, 1)) != City.AIR and y.stands(l, c + Vector2i(0, -1)) != City.AIR and y.stands(l, c + Vector2i(1, 0)) == City.AIR; var o := Vector3(1.55, 0, 0) if ns else Vector3(0, 0, 1.55); var under: int = y.stands(l - 1, c)
			if under == City.LAVA or l == 2 and y.stands(1, c) == City.AIR and y.on[0][i] == City.LAVA:
				if (c.x + c.y) % 2 and l == 2: continue
				for s: float in [-1.0, 1.0]: a._structure("city_b_stalk", Transform3D(Basis(), y.pos(1, c) + o * s + Vector3.UP * (0.10 if l == 2 else 0.0)), "", 1)
				if l == 2: for s: float in [-1.0, 1.0]: a._structure("city_b_leg", Transform3D(Basis(), y.pos(2, c) + o * s), "", 1)
			elif under in [City.ROOF, City.DECK]: for s: float in [-1.0, 1.0]: a._structure("city_b_leg", Transform3D(Basis(), y.pos(l, c) + o * s * 1.1), "", 1)

## The spine the ribs meet on, and skin still stretched between some of them.
static func _nave(y: City) -> void:
	var a := y.a; var b := Parts.Builder.new(); var k := Kit.new(a._theme(""), 5); var F: Array = y.P.ops.filter(func(op: Array) -> bool: return op[0] == "rib" and op[3] > 0); if F.is_empty(): return
	var X: Array = F.map(func(op: Array) -> float: return y.at(1, op[1], 0).x); var z0 := y.at(1, 0, F[0][2]).z; var zm: float = z0 + ARCH[-1].z; var top: float = T + ARCH[-1].y; var x0: float = X[0]; var x1: float = X[-1]; var pts := []; var rad := []
	for i in 61: var u := i / 60.0; pts.append(Vector3(lerpf(x0 - 13.0, x1 + 13.0, u), top + 0.5 - 7.0 * pow(absf(u * 2.0 - 1.0), 3.2), zm)); rad.append((0.92 if i % 2 else 0.48) * (1.0 - 0.75 * pow(absf(u * 2.0 - 1.0), 2.5)))
	b.sweep(pts, rad, Parts.solid(BONE), HULL, I, 12, 3)
	for i in range(3, 58, 2): var p: Vector3 = pts[i]; var r: float = rad[i]; horn(b, p + Vector3.UP * r * 0.8, p + Vector3(-0.1, r * 1.0 + 0.9, 0), p + Vector3(-0.8, r + 2.0, 0), r * 0.42, Parts.solid(BONE))
	for i in X.size() - 1:
		for s: float in [-1.0, 1.0]:
			if (i * 2 + int(s > 0.0)) % 3 == 0: continue
			var rows := []
			for j in 9: # torn along its lower edge
				var row := PackedVector3Array()
				for q in 13:
					var w := q / 12.0; var low := 3.15 + 0.55 * sin(w * PI) + 0.35 * sin(w * 17.0 + i * 3.0 + s) * sin(w * PI); var u := lerpf(low, 5.9, j / 8.0); var e := int(u); var p: Vector3 = (ARCH[e] as Vector3).lerp(ARCH[mini(e + 1, 6)], u - e); p += (Vector3(0, 1, 0) if e > 3 else Vector3(0, 0.3, 0)) * -0.9 * sin(w * PI) * (1.0 - 0.3 * j / 8.0); row.append(Vector3(lerpf(X[i], X[i + 1], w), T + p.y, zm - s * (ARCH[-1].z - p.z)))
				rows.append(row)
			both(b, rows, k.shade(k.main, 0.75), k.shade(k.main, 0.95), SKIN, Vector3(0, 1, -s * 0.5), I, 0.05); for q: int in [3, 6, 9]: b.sweep(rows.map(func(r: PackedVector3Array) -> Vector3: return r[q] - Vector3.UP * 0.06), [0.03, 0.05, 0.06, 0.07, 0.08, 0.08, 0.09, 0.09, 0.10], k.shade(k.trim, 1.7), SKIN, I, 6, 1)
	Plant.show(a, b, "", true)

## The tendon that carries parts round the heart, and the threads it hangs on.
static func _tendon(y: City) -> void:
	if not y.P.has("loop"): return
	var a := y.a; var b := Parts.Builder.new(); var k := Kit.new(a._theme(""), 9); var o := Overhead.new(); a.add_child(o); o.setup(y, k); var S := []
	for i in 4: for e in 7: S.append(o.corner(i, e / 6.0))
	S.append(S[0]); b.sweep(S.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * 0.14), 0.085, k.shade(k.trim, 1.7), SKIN, I, 8, 1); b.sweep(S.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * 0.30), 0.045, Parts.solid(BONE), HULL, I, 7, 1)
	for i in int(o.long / 4.0): var p := o.along(i * 4.0 + 1.0).origin; var c := (o.lo + o.hi) * 0.5; var q := Vector3(p.x + (p.x - c.x) * 0.10, T + 24.0, c.z + (p.z - c.z) * 0.55); b.sweep([p + Vector3.UP * 0.1, p + Vector3.UP * 0.9, p.lerp(q, 0.5), q], [0.10, 0.045, 0.032, 0.06], k.shade(k.trim, 1.8), SKIN, I, 6, 3)
	Plant.show(a, b, "")

## Far out: mountains that bleed, and the ribs and mounds of other broods.
static func _horizon(y: City) -> void:
	var a := y.a; var r := RandomNumberGenerator.new(); r.seed = a.cfg.seed + 3; var b := Parts.Builder.new(); var c := Parts.solid(a.cfg.magma.crust); var k := Kit.new(a._theme(""), 11); var base: float = a.cfg.lava; var far := Parts.solid("8d8372"); var sh := k.shade(k.main, 0.9)
	var peaks := []
	for q in 9:
		var u := (q + r.randf_range(-0.22, 0.22)) / 9.0 * TAU; var d := r.randf_range(420.0, 860.0); var h := r.randf_range(0.17, 0.32) * d; var R := h * r.randf_range(1.5, 2.1); Plant.mountain(b, Vector3(sin(u) * d, base - 4.0, cos(u) * d), h, R, k.shade(c, 0.9), r, c, a); peaks.append(Vector3(sin(u) * d, cos(u) * d, R))
		if q % 3 != 1: Plant.plume(a, Vector3(sin(u) * d, base + h * 0.93, cos(u) * d), h * 0.55, h * r.randf_range(1.5, 2.4), r.randf_range(0.2, 0.45), r.randf() * 9.0, 0.012)
	for q in 10:
		var u := (q + 0.5 + r.randf_range(-0.25, 0.25)) / 10.0 * TAU; var d := Plant.clear_of(peaks, u, r.randf_range(110.0, 330.0) + maxf(y.W, y.H) * 2.0, maxf(y.W, y.H) * 2.0 + 80.0); var f := Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(sin(u) * d, base, cos(u) * d)); var s := r.randf_range(0.8, 1.6)
		for i in 3: b.lathe([[i * 4.0 * s - 1.0, (26.0 - i * 6.5) * s], [i * 4.0 * s + 1.4, (24.5 - i * 6.5) * s], [i * 4.0 * s + 5.0, (17.0 - i * 5.0) * s]], 18, k.vary(sh, 0.08), Kit.CONC, f)
		for i in 7: var e := i * TAU / 7 + r.randf(); var o := Vector3(cos(e) * 14.0, 5.0 + r.randf() * 5.0, sin(e) * 11.0) * s; Built.cube(b, f, o * Vector3(1.0, 1.0, 1.0), Vector3(1.6, 2.2, 1.6) * s, glow(LIFE, 0.9), ON)
		for i in 4: # the ribs of something like the one overhead
			for e: float in [-1.0, 1.0]: b.sweep([f * (Vector3((i - 1.5) * 11.0, 0, e * 15.0) * s), f * (Vector3((i - 1.5) * 11.0, 17.0, e * 18.5) * s), f * (Vector3((i - 1.5) * 11.0, 31.0, e * 12.0) * s), f * (Vector3((i - 1.5) * 11.0, 38.0, e * 1.0) * s)], [1.5 * s, 1.2 * s, 1.0 * s, 0.6 * s], far, HULL, I, 7, 4)
		b.sweep([f * (Vector3(-24.0, 33.0, 0) * s), f * (Vector3(-8.0, 38.5, 0) * s), f * (Vector3(8.0, 38.5, 0) * s), f * (Vector3(24.0, 33.0, 0) * s)], [0.5 * s, 1.5 * s, 1.5 * s, 0.5 * s], far, HULL, I, 7, 4)
	Plant.ridge(a, b, base)
