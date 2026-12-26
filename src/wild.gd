class_name Wild
## Growing things, water, and the landmarks from the sketchbook: helix towers, solar petals, giant mushrooms, the stepped
## bunker, twin obelisks and blast walls. `solid` says what you bump into, `draw` what you see.

const KINDS := ["helix", "dish", "mushroom", "keep", "obelisk", "twall", "islet", "spire", "rockarch"]
const ROCK := Kit.ROCK; const SLAB := Kit.SLAB; const CLEAN := Kit.CLEAN; const STEEL := Kit.STEEL; const LIT := Kit.LIT
const CELLS := Vector2(11, 0.16)

# ---------------------------------------------------------------- what you bump into

static func _cyl(rec: Dictionary, at: Vector3, r: float, h: float) -> void:
	var s := CylinderShape3D.new(); s.radius = r; s.height = h; rec.boxes.append([s, Transform3D(Basis(), at)])
static func _cube(rec: Dictionary, at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var s := BoxShape3D.new(); s.size = size; rec.boxes.append([s, Transform3D(Basis.from_euler(rot), at)])
static func _hull(rec: Dictionary, pts: Array) -> void:
	var s := ConvexPolygonShape3D.new(); s.points = PackedVector3Array(pts); rec.boxes.append([s, Transform3D.IDENTITY])
## Block with sloping sides: x0..x1 and z0..z1 at the foot, drawn in by l, r, b, f at the top.
static func corners(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, l := 0.0, r := 0.0, b := 0.0, f := 0.0) -> Array:
	return [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0 + l, y1, z0 + b), Vector3(x1 - r, y1, z0 + b), Vector3(x1 - r, y1, z1 - f), Vector3(x0 + l, y1, z1 - f)]

const CAPS := [[Vector3(0, 0, 0), 5.7, 4.3], [Vector3(4.6, 0, 1.6), 3.7, 2.7], [Vector3(2.6, 0, 5.4), 1.9, 2.1]] # foot, height, radius: a staircase
static func _keep_parts() -> Array: # the bunker is hollow: two flanks, a back wall and a roof
	return [corners(-7, -2.5, -5, 5, -1.5, 3.7, 0.9, -0.45, 0.9, 0.9), corners(2.5, 7, -5, 5, -1.5, 3.7, -0.45, 0.9, 0.9, 0.9), corners(-2.6, 2.6, -5, -3.4, -1.5, 3.7, 0.0, 0.0, 0.9, 0.0), corners(-6.9, 6.9, -4.9, 4.9, 3.7, 4.2)]

static func solid(rec: Dictionary, what: String) -> void:
	match what:
		"helix":
			for k in 3: _cyl(rec, Vector3(0, -0.8 + k * 0.45, 0), 6.0 - k * 1.1, 2.5)
			_cyl(rec, Vector3(0, 13, 0), 2.7, 27); rec.spots.append(Vector3(5.0, 0.8, 0))
		"dish":
			_cyl(rec, Vector3(0, 0, 0), 1.9, 2.2); _cyl(rec, Vector3(0, 4, 0), 0.42, 8); rec.spots.append(Vector3(0, 0.3, 3.6))
		"mushroom":
			for c: Array in CAPS:
				_cyl(rec, c[0] + Vector3(0, c[1] * 0.5 - 0.8, 0), 0.24 * c[2], c[1] + 1.0); var p := []
				for q in 12: var a := q * TAU / 12; var d := Vector3(cos(a), 0, sin(a)); p.append(c[0] + d * c[2] + Vector3(0, c[1] - 0.55, 0)); p.append(c[0] + d * c[2] * 0.62 + Vector3(0, c[1] - 0.06, 0))
				p.append(c[0] + Vector3(0, c[1] + 0.05, 0)); _hull(rec, p)
			rec.spots.append(Vector3(0, 6.1, 0)); rec.spots.append(Vector3(-2.4, 0.3, 0))
		"keep":
			for p: Array in _keep_parts(): _hull(rec, p)
			_hull(rec, corners(-4.4, 4.4, -3.6, 2.6, 4.2, 6.9, 0.55, 0.55, 0.55, 0.55)); var s := SphereShape3D.new(); s.radius = 2.5; rec.boxes.append([s, Transform3D(Basis(), Vector3(0, 6.6, -0.5))])
			_cube(rec, Vector3(8.4, 1.45, 0.4), Vector3(2.8, 0.5, 10.4), Vector3(0.52, 0, 0)); rec.spots.append(Vector3(0, 0.3, 0)); rec.spots.append(Vector3(0, 4.5, 3.9)); rec.spots.append(Vector3(-5.6, 4.5, 0))
		"obelisk":
			for s in [-1, 1]: _hull(rec, corners(s * 3.6 - 1.3, s * 3.6 + 1.3, -1.3, 1.3, -1.5, 15.5, 0.72, 0.72, 0.72, 0.72)); _cube(rec, Vector3(s * 3.6, -0.6, 0), Vector3(3.8, 2.0, 3.8))
			for k in 4: _cube(rec, Vector3(0, 3.4 + k * 3.0, 0), Vector3(5.8, 0.42, 0.9))
			rec.spots.append(Vector3(0, 0.3, 0)); rec.spots.append(Vector3(0, 12.9, 0))
		"twall":
			for k in 4: _cube(rec, Vector3(k * 1.9 - 2.85, 1.4, (k % 2) * 0.05), Vector3(1.84, 4.4, 0.5)); _cube(rec, Vector3(k * 1.9 - 2.85, 0.0, 0), Vector3(1.84, 1.3, 1.3))
			_cube(rec, Vector3(2.9, 0.45, 1.6), Vector3(1.6, 0.9, 1.0)); _cube(rec, Vector3(2.7, 1.2, 1.6), Vector3(1.2, 0.6, 0.8))

# ---------------------------------------------------------------- what you see

static func slab(k: Kit, P: Array, col: Color, m := Vector2(10, 0.0)) -> void:
	var mid := Vector3.ZERO; for p: Vector3 in P: mid += p / 8.0
	for q: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]: k.base.tri(P[q[0]], P[q[1]], P[q[2]], mid, Transform3D.IDENTITY, col, m); k.base.tri(P[q[0]], P[q[2]], P[q[3]], mid, Transform3D.IDENTITY, col, m)

## The plane of one sloping side, z outwards, origin at the middle of its foot.
static func face(a: Vector3, b: Vector3, c: Vector3) -> Transform3D: # foot left, foot right, any point above
	var x := (b - a).normalized(); var y := (c - a) - x * (c - a).dot(x); y = y.normalized(); return Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)

static func quad(b: Parts.Builder, xf: Transform3D, x0: float, x1: float, t0: float, t1: float, y0: float, y1: float, z: float, col: Color, m: Vector2) -> void: # trapezoid: x0..x1 at y0, t0..t1 at y1
	var P := [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(t1, y1, z), Vector3(t0, y1, z)]; var mid := Vector3((x0 + x1) / 2, (y0 + y1) / 2, z - 1.0); b.tri(P[0], P[1], P[2], mid, xf, col, m); b.tri(P[0], P[2], P[3], mid, xf, col, m)

static func green(k: Kit, at: Vector3, n: int, r: float, size: float) -> void:
	for q in n: var a := k.rng.randf() * TAU; var d := sqrt(k.rng.randf()) * r; k.leaf(at + Vector3(cos(a) * d, k.rng.randf() * size * 0.5, sin(a) * d), size * k.rng.randf_range(0.7, 1.3), Basis.from_euler(Vector3(k.rng.randf_range(-1.2, 0.0), k.rng.randf() * TAU, 0)), k.rng.randf_range(0.5, 1.0))

static func creeper(k: Kit, from: Vector3, len_: float, out_: Vector3, size := 0.5) -> void:
	var f := Basis.looking_at(-out_, Vector3.UP); for q in 2: k.strand(from + out_ * (0.06 + q * 0.09) + f.x * k.rng.randf_range(-0.2, 0.2), size * 2.6, len_ * (1.1 - q * 0.25), f * Basis(Vector3.UP, k.rng.randf_range(-0.35, 0.35)), 1.0 - q * 0.2)
	k.leaf(from + out_ * 0.08, size, f * Basis.from_euler(Vector3(-0.5, 0, k.rng.randf() * TAU)), 0.9)

## Rings of rock along a path, bulging and layered like sandstone.
static func crag(k: Kit, pts: Array, radii: Array, col: Color, seed_ := 1, squash := 1.0, rough := 0.34, seg := 18, sub := 5) -> void:
	var nz := FastNoiseLite.new(); nz.seed = seed_; nz.frequency = 0.35; var rows := []; var L := pts.size(); var run := 0.0; var last: Vector3 = pts[0]
	for i in L - 1:
		for u in sub + (1 if i == L - 2 else 0):
			var t := u / float(sub); var a: Vector3 = pts[maxi(i - 1, 0)]; var e: Vector3 = pts[mini(i + 2, L - 1)]; var p := Parts.Builder._cat(a, pts[i], pts[i + 1], e, t); var d := (Parts.Builder._cat(a, pts[i], pts[i + 1], e, minf(1.0, t + 0.05)) - Parts.Builder._cat(a, pts[i], pts[i + 1], e, maxf(0.0, t - 0.05))).normalized()
			var x := (Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD); x = (x - d * x.dot(d)).normalized() if absf(d.z) < 0.9 else Vector3.UP.cross(d).normalized(); var z := x.cross(d); run += p.distance_to(last); last = p
			var r: float = lerpf(radii[i], radii[i + 1], t) * (1.0 + 0.10 * sin(run * 2.6 + seed_) + 0.07 * sin(run * 6.1)); var row := PackedVector3Array()
			for q in seg: var an := q * TAU / seg; var o := x * cos(an) + z * sin(an) * squash; var g: float = nz.get_noise_3dv((p + o * r) * 1.3) + 0.5 * nz.get_noise_3dv((p + o * r) * 3.4); row.append(p + o * r * (1.0 + rough * g * 1.6))
			rows.append(row)
	k.base.skin(rows, col, ROCK)

static func draw(k: Kit, what: String) -> void:
	var I := Transform3D.IDENTITY; var b := k.base; var white := Parts.solid("ece4d2"); var gold := Parts.solid("b98d48"); var dark := Parts.solid("23282a"); var glass := Parts.solid("2c6a66"); var cell := Parts.solid("1b3a6c"); var bark := Parts.solid("8a7a62")
	match what:
		"helix": # white ribbons wound round a glass core, with a sun wheel at the top
			for q in 3: var r := 6.0 - q * 1.1; var y := 0.45 * q; b.lathe([[-2.0, r], [y + 0.34, r], [y + 0.45, r - 0.10], [y + 0.45, 0.1]], 40, k.vary(white, 0.05), SLAB); b.lathe([[y + 0.44, r - 0.16], [y + 0.50, r - 0.22], [y + 0.50, r - 0.86], [y + 0.44, r - 0.92]], 40, Parts.solid("5c4a34"), ROCK)
			for q in 26: var a := q * TAU / 26; var tier := q % 3; var r := 6.0 - tier * 1.1 - 0.52; green(k, Vector3(cos(a) * r, 0.62 + tier * 0.45, sin(a) * r), 4, 0.35, 0.62)
			var R := func(y: float) -> float: var t: float = y / 25.0; return 2.05 + 1.15 * sin(clampf(t * 1.12, 0.0, 1.0) * PI) * (1.0 - t * 0.35) - t * 1.0
			var rows := []; for q in 14: var y := 1.2 + q * 1.75; var row := PackedVector3Array(); for i in 20: var a := i * TAU / 20; row.append(Vector3(cos(a), 0, sin(a)) * (R.call(y) - 0.42) + Vector3(0, y, 0)); if i == 19: rows.append(row)
			b.skin(rows, glass, CELLS)
			for q in 12: var y := 2.4 + q * 1.9; var r: float = R.call(y) - 0.34; b.lathe([[y - 0.07, r - 0.12], [y - 0.07, r + 0.03], [y + 0.07, r + 0.03], [y + 0.07, r - 0.12]], 24, gold, STEEL); if q % 3 == 1: b.lathe([[y + 0.30, r - 0.06], [y + 0.44, r - 0.06]], 24, k.lit, LIT)
			for s in 4:
				var P := []; var W := []
				for q in 19: var y := 0.6 + q * 1.36; var a := s * TAU / 4 + q * 0.27; var r: float = R.call(y); P.append(Vector3(cos(a) * r, y, sin(a) * r)); W.append(lerpf(0.62, 0.20, q / 18.0))
				b.sweep(P, W, k.vary(white, 0.04), CLEAN, I, 10, 2, 0.5)
			for s in 2: var P := []; for q in 19: var y := 0.8 + q * 1.36; var a := s * PI + 0.7 - q * 0.21; var r: float = R.call(y) - 0.12; P.append(Vector3(cos(a) * r, y, sin(a) * r)); if q == 18: b.sweep(P, 0.13, gold, STEEL, I, 7, 2)
			var w := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 27.4, 0)); b.lathe([[-0.10, 2.15], [-0.10, 2.4], [0.10, 2.4], [0.10, 2.15], [-0.10, 2.15]], 40, gold, STEEL, w); b.lathe([[-0.16, 0.05], [-0.10, 0.5], [0.10, 0.5], [0.16, 0.05]], 18, k.lit, LIT, w)
			for q in 8: var a := q * TAU / 8; Models.bar(b, Vector3(cos(a) * 0.4, 27.4 + sin(a) * 0.4, 0), Vector3(cos(a) * 2.2, 27.4 + sin(a) * 2.2, 0), 0.10, 0.10, gold, STEEL)
			b.sweep([Vector3(0, 24.6, 0), Vector3(0, 27.0, 0), Vector3(0, 33.0, 0)], [0.34, 0.22, 0.03], white, CLEAN, I, 8, 2)
		"dish": # solar petals on one stem, planted round the foot
			b.lathe([[-1.5, 2.0], [0.95, 1.9], [1.1, 1.75], [1.1, 1.5], [0.9, 1.45], [0.9, 0.05]], 28, white, SLAB); green(k, Vector3(0, 1.0, 0), 34, 1.4, 0.75); for q in 9: var a := q * TAU / 9 + 0.2; creeper(k, Vector3(cos(a) * 1.95, 1.05, sin(a) * 1.95), k.rng.randf_range(0.5, 1.2), Vector3(cos(a), 0, sin(a)), 0.42)
			b.sweep([Vector3(0, 0.8, 0), Vector3(0, 3.0, 0), Vector3(0.1, 5.4, 0), Vector3(0, 7.6, 0)], [0.42, 0.30, 0.26, 0.22], white, CLEAN, I, 12, 3); b.lathe([[1.0, 0.56], [1.4, 0.50], [1.4, 0.36]], 14, gold, STEEL)
			for s in 3:
				var a := (s - 1) * 0.85; var root := Vector3(sin(a) * 0.4, 5.6 + (s % 2) * 1.3, cos(a) * 0.2); var tip := root + Vector3(sin(a) * 2.4, 1.2 + (s % 2) * 0.7, 0.5)
				b.sweep([root - Vector3(sin(a) * 0.4, 0.5, 0), root + Vector3(sin(a) * 1.0, 0.2, 0.1), tip], [0.18, 0.13, 0.12], gold, STEEL, I, 8, 3)
				var f := Transform3D(Basis(Vector3.BACK, -a * 0.62) * Basis(Vector3.RIGHT, -0.62), tip); var E := []; for q in 13: var t := q / 12.0; E.append(Vector2(sin(pow(t, 0.8) * PI) * 1.75 + 0.03, t * 7.0 - 2.4))
				for q in 12:
					for sg: float in [-1.0, 1.0]:
						var p: Vector2 = E[q]; var n: Vector2 = E[q + 1]; var bow := func(x: float) -> float: return -0.10 + x * x * 0.10
						for h in 2: # two columns of cells each side, bowed like a leaf
							var u0 := h * 0.5; var u1 := u0 + 0.5; var V := [Vector3(sg * (p.x * u0 + 0.03), p.y + 0.03, bow.call(p.x * u0)), Vector3(sg * (p.x * u1 - 0.03), p.y + 0.03, bow.call(p.x * u1)), Vector3(sg * (n.x * u1 - 0.03), n.y - 0.03, bow.call(n.x * u1)), Vector3(sg * (n.x * u0 + 0.03), n.y - 0.03, bow.call(n.x * u0))]
							if minf(p.x, n.x) * 0.5 > 0.07: b.tri(V[0], V[1], V[2], Vector3(0, V[0].y, -9), f, k.vary(cell, 0.18), CELLS); b.tri(V[0], V[2], V[3], Vector3(0, V[0].y, -9), f, k.vary(cell, 0.18), CELLS)
						var A := Vector3(0, p.y, -0.14); var B := Vector3(sg * p.x * 1.04, p.y, bow.call(p.x) - 0.03); var C := Vector3(sg * n.x * 1.04, n.y, bow.call(n.x) - 0.03); var D := Vector3(0, n.y, -0.14)
						for z in [9.0, -9.0]: b.tri(A, B, C, Vector3(0, p.y, z), f, white if z > 0 else gold, CLEAN if z > 0 else STEEL); b.tri(A, C, D, Vector3(0, p.y, z), f, white if z > 0 else gold, CLEAN if z > 0 else STEEL)
				b.sweep([Vector3(0, -2.4, -0.2), Vector3(0, 0, -0.26), Vector3(0, 4.6, -0.12)], [0.05, 0.12, 0.03], gold, STEEL, f, 6, 3)
		"mushroom":
			var alien := k.style == "alien"; var cap := Parts.solid("a8745a" if not alien else "8a5cd0"); var edge := Parts.solid("8f9a5c" if not alien else "4fc8c0"); var gill := Parts.solid("c9b08a" if not alien else "e0b8f0")
			for c: Array in CAPS:
				var o: Vector3 = c[0]; var h: float = c[1]; var r: float = c[2]; var lean := Vector3(0.12 * r, 0, -0.06 * r)
				b.sweep([o + Vector3(0, -1.0, 0) - lean, o + Vector3(0, h * 0.2, 0) - lean * 0.4, o + Vector3(0, h * 0.6, 0) + lean * 0.5, o + Vector3(0, h - r * 0.10, 0)], [r * 0.34, r * 0.20, r * 0.15, r * 0.22], Parts.solid("b8a988" if not alien else "7a68a8"), ROCK, I, 14, 5)
				var top := []; for q in 9: var t := q / 8.0; var row := PackedVector3Array(); for i in 30: var a := i * TAU / 30; var wob := 1.0 + 0.045 * sin(a * 5.0 + r) + 0.03 * sin(a * 9.0); var rr := r * sin(t * PI * 0.5) * wob; row.append(o + Vector3(cos(a) * rr, h + 0.04 - (1.0 - cos(t * PI * 0.5)) * r * 0.24 + 0.05 * sin(a * 5.0 + r) * t, sin(a) * rr)); if i == 29: top.append(row)
				var n0 := b.v.size(); b.skin(top.slice(0, 7), k.vary(cap), ROCK, I, false); b.skin(top.slice(6), edge, ROCK, I, false); for i in range(n0, b.v.size()): b.uv2[i] = Vector2(b.v[i].x, b.v[i].z) # mossy rim, grain laid flat
				for i in 44: # gills
					var a := i * TAU / 44; var d := Vector3(cos(a), 0, sin(a)); var y1 := h - r * 0.20; b.tri(o + d * r * 0.20 + Vector3(0, h - r * 0.13, 0), o + d * r * 0.95 + Vector3(0, y1 + 0.03, 0), o + d * r * 0.55 + Vector3(0, y1 - r * 0.07, 0), o + d.rotated(Vector3.UP, 0.5) * r, I, gill, ROCK); b.tri(o + d * r * 0.20 + Vector3(0, h - r * 0.13, 0), o + d * r * 0.95 + Vector3(0, y1 + 0.03, 0), o + d * r * 0.55 + Vector3(0, y1 - r * 0.07, 0), o + d.rotated(Vector3.UP, -0.5) * r, I, gill, ROCK)
				b.lathe([[h - r * 0.205, r * 0.96], [h - r * 0.15, r * 0.24]], 30, k.shade(gill, 0.55), ROCK, Transform3D(Basis(), o))
				for q in 9: var a := q * 2.4; var d := 0.30 + 0.5 * fmod(q * 0.37, 1.0); Models.ball(b, o + Vector3(cos(a) * r * d, h + 0.02 - (1.0 - cos(asin(d))) * r * 0.24, sin(a) * r * d), r * 0.055, Parts.solid("e8d8b4") if not alien else k.lit, ROCK if not alien else LIT, 9, 0.5)
				green(k, o, 14, r * 0.45, 0.6); for q in 5: var a := q * 1.3 + r; creeper(k, o + Vector3(cos(a) * r * 0.92, h - r * 0.2, sin(a) * r * 0.92), k.rng.randf_range(0.6, h * 0.5), Vector3(cos(a), 0, sin(a)), 0.34)
			if alien: k.lamps.append([Vector3(0, 3.4, 1.4), 1.0])
		"keep": # sketch three: two sloped tiers, a wide trapezoid door, two windows and a dome
			var con := k.main.lerp(Parts.solid("c9b899"), 0.8); con.a = 0.0; var rust := Parts.solid("8a5638"); var P := _keep_parts()
			for q in 4: slab(k, P[q], k.vary(con if q < 3 else k.shade(con, 1.08), 0.05)); 
			slab(k, corners(-7.15, 7.15, -5.15, 5.15, 3.86, 4.06), k.shade(con, 0.7)); slab(k, corners(-4.4, 4.4, -3.6, 2.6, 4.2, 6.9, 0.55, 0.55, 0.55, 0.55), k.vary(con, 0.04)); slab(k, corners(-4.2, 4.2, -3.4, 2.4, 6.75, 7.0), k.shade(con, 0.8))
			var dome := []; for q in 9: var a := q / 8.0 * PI * 0.5; dome.append([7.0 + sin(a) * 2.1, maxf(cos(a) * 2.5, 0.02)])
			var D := Transform3D(Basis(), Vector3(0, 0, -0.5)); var drows := []; for e: Array in dome: var row := PackedVector3Array(); for i in 28: var an := i * TAU / 28; row.append(Vector3(cos(an) * e[1], e[0], sin(an) * e[1])); if i == 27: drows.append(row)
			b.skin(drows, k.shade(con, 1.1), SLAB, D, false); b.lathe([[6.95, 2.66], [7.18, 2.66], [7.18, 2.48]], 28, rust, STEEL, D); for q in 8: var a := q * TAU / 8; b.sweep([Vector3(cos(a) * 2.52, 7.1, sin(a) * 2.52), Vector3(cos(a) * 2.0, 8.4, sin(a) * 2.0), Vector3(cos(a) * 0.3, 9.13, sin(a) * 0.3)], 0.07, k.shade(con, 0.75), SLAB, D, 6, 3)
			b.sweep([Vector3(0.0, 9.0, 0), Vector3(0, 11.4, 0)], [0.06, 0.015], dark, STEEL, D, 6, 1)
			for sg in [-1, 1]: # door jambs, windows, lamps
				Models.bar(b, Vector3(sg * 2.55, -0.4, 4.98), Vector3(sg * 2.05, 3.75, 4.16), 0.34, 0.24, rust, STEEL)
				var w := face(Vector3(-4.4, 4.2, 2.6), Vector3(4.4, 4.2, 2.6), Vector3(-3.85, 6.9, 2.05)); var x: float = sg * 1.9; quad(b, w, x - 1.15, x + 1.15, x - 0.85, x + 0.85, 0.75, 2.0, 0.03, rust, STEEL); quad(b, w, x - 0.98, x + 0.98, x - 0.74, x + 0.74, 0.85, 1.9, 0.05, Parts.solid("0c1012"), CELLS); quad(b, w, x - 0.9, x + 0.9, x - 0.84, x + 0.84, 0.95, 1.15, 0.06, k.shade(k.lit, 0.7), LIT)
				k.flood(I, Vector3(sg * 3.3, 3.2, 4.75), PI, 0.7)
			Models.bar(b, Vector3(-2.3, 3.72, 4.3), Vector3(2.3, 3.72, 4.3), 0.5, 0.3, rust, STEEL)
			for f: Array in [[Vector3(-7, -1.5, -5), Vector3(-7, -1.5, 5), Vector3(-6.1, 3.7, -4.1)], [Vector3(7, -1.5, 5), Vector3(7, -1.5, -5), Vector3(6.1, 3.7, 4.1)], [Vector3(7, -1.5, -5), Vector3(-7, -1.5, -5), Vector3(6.1, 3.7, -4.1)]]:
				var t := face(f[0], f[1], f[2]); var wd: float = f[0].distance_to(f[1])
				for i in 3: var cx := (i - 1) * wd * 0.29; quad(b, t, cx - wd * 0.13, cx + wd * 0.13, cx - wd * 0.12, cx + wd * 0.12, 1.5, 4.9, 0.045, k.vary(con, 0.12), SLAB); for q in 4: k.det.bolt(Vector3(cx + (q % 2 - 0.5) * wd * 0.19, 2.1 + (q / 2) * 2.2, 0.05), 0.07, dark, STEEL, t)
				k.decal(k.rng.randi() % 4, -wd * 0.29, 3.6, 1.7, 1.7, t, Color(0.25, 0.23, 0.2), 0.06); for i in 2: b.sweep([Vector3(wd * 0.44 + i * 0.2 - 0.2, 0.6, 0.12), Vector3(wd * 0.42 + i * 0.2 - 0.2, 5.0, 0.12)], 0.08, rust if i else dark, STEEL, t, 7, 1)
			k.bx(b, I, Vector3(8.4, 1.45, 0.4), Vector3(2.8, 0.5, 10.4), k.shade(con, 0.9), SLAB, 0.05, Vector3(0.52, 0, 0)); for q in 14: k.bx(k.det, Transform3D(Basis(Vector3.RIGHT, 0.52), Vector3(8.4, 1.45, 0.4)), Vector3(0, 0.27, q * 0.75 - 4.9), Vector3(2.4, 0.05, 0.10), rust, STEEL, 0.01)
			k.bx(b, I, Vector3(-3.6, 7.3, 1.2), Vector3(1.0, 0.7, 1.0), k.trim, STEEL, 0.05); k.lamps.append([Vector3(0, 3.0, 0), 1.1]); k.rubble(I, 5, 7.6, 0.6)
		"obelisk": # sketch three: a ladder of beams between two needles, their points floating just clear
			var con := k.main.lerp(Parts.solid("cdbd9f"), 0.75); con.a = 0.0; var band := k.extra
			for s in [-1, 1]:
				slab(k, corners(s * 3.6 - 1.3, s * 3.6 + 1.3, -1.3, 1.3, -1.5, 15.5, 0.72, 0.72, 0.72, 0.72), k.vary(con, 0.05)); k.bx(b, I, Vector3(s * 3.6, -0.6, 0), Vector3(3.8, 2.0, 3.8), k.shade(con, 0.8), SLAB, 0.12)
				slab(k, corners(s * 3.6 - 0.66, s * 3.6 + 0.66, -0.66, 0.66, 15.95, 18.9, 0.64, 0.64, 0.64, 0.64), k.shade(con, 1.1)); k.bx(b, I, Vector3(s * 3.6, 15.72, 0), Vector3(0.7, 0.5, 0.7), k.lit, LIT, 0.0)
				for y: float in [1.2, 6.2, 11.0]: var w: float = 2.6 - 1.44 * (y + 1.5) / 17.0; k.bx(b, I, Vector3(s * 3.6, y, 0), Vector3(w + 0.14, 0.34, w + 0.14), k.vary(band), STEEL if k.style == "human" else SLAB, 0.05)
				for q in 4: var t := Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3(s * 3.6, 0, 0)); var f := t * face(Vector3(-1.3, -1.5, 1.3), Vector3(1.3, -1.5, 1.3), Vector3(-0.58, 15.5, 0.58)); quad(b, f, -0.42, 0.42, -0.2, 0.2, 3.4, 15.4, 0.02, k.shade(con, 0.62), SLAB); for i in 5: k.decal(15 if i % 2 else 11, 0, 4.4 + i * 2.2, 0.62 - i * 0.07, 0.62 - i * 0.07, f, Color(k.lit.r, k.lit.g, k.lit.b).lerp(Color(0.2, 0.17, 0.13), 0.3), 0.05)
			for q in 4: var y := 3.4 + q * 3.0; k.bx(b, I, Vector3(0, y, 0), Vector3(5.9, 0.42, 0.9), k.vary(k.shade(con, 0.9)), SLAB, 0.06); k.bx(b, I, Vector3(0, y - 0.24, 0), Vector3(4.6, 0.06, 0.16), k.lit, LIT, 0.0); for s in [-1, 1]: k.bx(b, I, Vector3(s * 2.45, y, 0), Vector3(0.3, 0.6, 1.1), k.vary(band), STEEL if k.style == "human" else SLAB, 0.04)
			k.lamps.append([Vector3(0, 5.4, 0), 0.9]); k.rubble(I, 6, 5.8, 0.6)
			if k.leafy > 0.0: for q in 7: creeper(k, Vector3(k.rng.randf_range(-2.4, 2.4), 3.2 + (q % 4) * 3.0, 0.46), k.rng.randf_range(0.8, 2.4), Vector3.BACK, 0.45)
		"twall": # concrete blast walls, lifting eyes and all
			for q in 4:
				var con := k.vary(Parts.solid("c4b698"), 0.09); var x := q * 1.9 - 2.85; var z := (q % 2) * 0.05
				slab(k, corners(x - 0.92, x + 0.92, z - 0.26, z + 0.26, 0.9, 3.6, 0.03, 0.03, 0.06, 0.06), con); slab(k, corners(x - 0.92, x + 0.92, z - 0.66, z + 0.66, -1.0, 0.45), con); slab(k, corners(x - 0.92, x + 0.92, z - 0.66, z + 0.66, 0.45, 0.95, 0.0, 0.0, 0.40, 0.40), con)
				for s in [-1, 1]: b.sweep([Vector3(x + s * 0.5 - 0.10, 3.56, z), Vector3(x + s * 0.5 - 0.09, 3.76, z), Vector3(x + s * 0.5 + 0.09, 3.76, z), Vector3(x + s * 0.5 + 0.10, 3.56, z)], 0.022, dark, STEEL, I, 6, 3)
				for s in 2:
					var t := Transform3D(Basis(Vector3.UP, s * PI), Vector3(x, 0, z)) * face(Vector3(-0.92, 0.9, 0.26), Vector3(0.92, 0.9, 0.26), Vector3(-0.89, 3.6, 0.20)); quad(b, t, -0.78, 0.78, -0.76, 0.76, 0.16, 2.52, 0.012, k.vary(con, 0.14), SLAB); quad(b, t, -0.90, -0.84, -0.88, -0.84, 0.0, 2.6, 0.014, k.shade(con, 0.35), SLAB)
					for e in 4: k.det.bolt(Vector3((e % 2 - 0.5) * 1.1, 0.7 + (e / 2) * 1.3, 0.012), 0.045, dark, STEEL, t)
					for e in 3: var sx := k.rng.randf_range(-0.7, 0.7); quad(b, t, sx - 0.05, sx + 0.07, sx - 0.09, sx + 0.10, k.rng.randf_range(0.4, 1.4), 2.5, 0.016, k.shade(con, 0.62), SLAB) # rain streaks
					if (q + s) % 2 == 0: k.decal([0, 2, 5, 3][k.rng.randi() % 4], 0, 1.45, 1.15, 1.15, t, Color(0.30, 0.28, 0.25), 0.03)
			var od := Parts.solid("5c6648"); k.bx(b, I, Vector3(2.9, 0.45, 1.6), Vector3(1.6, 0.9, 1.0), od, STEEL, 0.05); k.bx(b, I, Vector3(2.7, 1.2, 1.6), Vector3(1.2, 0.6, 0.8), k.shade(od, 0.8), STEEL, 0.05); for s in [-1, 1]: k.bx(k.det, I, Vector3(2.9 + s * 0.5, 0.62, 2.12), Vector3(0.12, 0.2, 0.06), dark, STEEL, 0.01); k.bx(k.det, I, Vector3(2.7 + s * 0.35, 1.28, 2.02), Vector3(0.1, 0.16, 0.05), dark, STEEL, 0.01)
			k.decal(5, 2.9, 0.4, 0.6, 0.6, Transform3D(Basis(), Vector3(0, 0, 2.1)), Color.WHITE, 0.02)
		"islet": # a floating garden, spilling its river into the clouds
			var c := k.main.lerp(Parts.solid("8a7f92"), 0.55); c.a = 0.0; crag(k, [Vector3(0.6, -11, 0.3), Vector3(0.2, -7, 0), Vector3(0, -3, 0), Vector3(0, -0.4, 0), Vector3(0, 0.3, 0)], [0.15, 1.9, 4.8, 6.6, 6.2], c, 5, 0.85, 0.42, 26, 5)
			b.lathe([[0.32, 6.4], [0.62, 5.9], [0.9, 3.4], [1.1, 0.05]], 26, Parts.solid("6f9a58") if k.style != "alien" else Parts.solid("5a4aa0"), Vector2(5, 0), Transform3D(Basis().scaled(Vector3(1, 1, 0.85)), Vector3.ZERO)); crag(k, [Vector3(-3.4, 0.4, 0), Vector3(-3.6, 3.4, 0), Vector3(-2.0, 5.8, 0), Vector3(0.6, 5.2, 0), Vector3(1.6, 2.6, 0), Vector3(1.8, 0.4, 0)], [1.1, 0.8, 0.7, 0.62, 0.7, 1.0], c, 9, 1.0, 0.4, 12, 4)
			for s in 3: var x := 3.0 + s * 0.8; b.sweep([Vector3(x, 0.9, 2.0), Vector3(x + 0.2, 0.7, 5.0), Vector3(x + 0.2, -1.4, 6.0), Vector3(x + 0.1, -7.0, 6.2), Vector3(x, -13.0, 6.1)], [0.25, 0.40, 0.32, 0.2, 0.03], Color(0.55, 0.80, 0.92, 0.10), LIT, I, 6, 4, 0.3)
			for q in 9: var a := q * 0.7; var r := 3.0 + (q % 3) * 0.9; b.sweep([Vector3(cos(a) * r, -1.8, sin(a) * r * 0.8), Vector3(cos(a) * r * 0.9, -5.0, sin(a) * r * 0.7), Vector3(cos(a) * r * 1.05, -8.0 - q % 4, sin(a) * r * 0.8)], [0.18, 0.10, 0.02], k.shade(bark, 0.7), ROCK, I, 6, 4)
			for q in 4: var p: Vector3 = [Vector3(-4.6, 0.6, 2.0), Vector3(3.8, 0.7, -1.8), Vector3(0.0, 0.9, 2.6), Vector3(-1.0, 0.8, -3.0)][q]; b.sweep([p, p + Vector3(0.1, 1.2, 0), p + Vector3(0.0, 2.2, 0.1)], [0.16, 0.1, 0.08], bark, ROCK, I, 6, 2); for i in 3: Models.ball(b, p + Vector3(cos(i * 2.1) * 0.6, 2.4 + i * 0.25, sin(i * 2.1) * 0.6), 0.85, k.vary(Parts.solid("c0509a") if k.style == "alien" else Parts.solid("5f8a3a"), 0.2), Vector2(5, 0), 10, 0.75)
		"spire", "rockarch":
			var c := k.extra.lerp(Parts.solid("b09478"), 0.4); c.a = 0.0; var turf := Parts.solid("6a8a48")
			if what == "spire":
				crag(k, [Vector3(0, -4, 0), Vector3(0.4, 2, 0), Vector3(-0.3, 7, 0.4), Vector3(0.5, 12, 0), Vector3(0.2, 15.5, 0)], [4.6, 3.4, 2.4, 2.7, 1.4], c, 3, 0.9, 0.45, 24, 6); crag(k, [Vector3(5.2, -4, 1.5), Vector3(5.0, 1, 1.5), Vector3(5.6, 5, 1.2), Vector3(5.3, 8.0, 1.4)], [2.6, 1.9, 1.3, 0.8], c, 8, 1.0, 0.45, 18, 5)
			else:
				crag(k, [Vector3(-9, -5, 0), Vector3(-7.6, 1.5, 0), Vector3(-5.4, 6.4, 0), Vector3(-0.6, 8.2, 0), Vector3(4.6, 6.8, 0), Vector3(7.4, 2.4, 0), Vector3(8.6, -5, 0)], [4.6, 3.0, 1.9, 1.4, 1.9, 2.8, 4.2], c, 12, 1.15, 0.42, 20, 6)
			if k.leafy > 0.0:
				for q in 12: var x := q * 1.3 - 7.0 if what == "rockarch" else cos(q * 2.4) * 1.5; var y := 8.9 - absf(x) * absf(x) * 0.055 if what == "rockarch" else 15.0 - (q % 4) * 1.2; Models.ball(b, Vector3(x, y, sin(q * 1.9) * 1.0), 0.9 + (q % 3) * 0.3, k.vary(turf, 0.2), Vector2(5, 0), 9, 0.55)

# ---------------------------------------------------------------- plants

## An arched frond: a photographed one laid along a rib, folded a little down the middle.
static func _frond(b: Parts.Builder, xf: Transform3D, L: float, w: float, droop: float, n: int, tone: float, cell := 5) -> void:
	var at := func(t: float) -> Vector3: return xf * Vector3(0, L * (0.55 * t - droop * t * t), L * t * (1.0 - 0.18 * t))
	var o := Vector2(cell % 4, cell / 4) * 0.25; var side := xf.basis.x.normalized()
	for q in n:
		for s: float in [-1.0, 1.0]:
			for e: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var t: float = (q + e[0]) / float(n); var p: Vector3 = at.call(t); var N := (Vector3.UP + side * s * 0.45).normalized()
				b.v.append(p + (side * s * w - Vector3.UP * w * 0.32) * e[1]); b.n.append(N); b.c.append(Color(tone * lerpf(0.55, 1.0, t), t, 0.0)); b.uv.append(o + Vector2(0.125 + s * 0.0265 * e[1], 0.248 - 0.246 * t)); b.uv2.append(Vector2.ZERO)

static func palm(k: float, twist := false) -> Array: # trunk, crown
	var w := Parts.Builder.new(); var l := Parts.Builder.new(); var bark := Parts.solid("8a765a"); var P := []; var R := []; var H := 8.5 * k
	for s in (3 if twist else 1):
		P = []; R = []
		for q in 9: var t := q / 8.0; var o := Vector3(cos(t * 9.0 + s * TAU / 3), 0, sin(t * 9.0 + s * TAU / 3)) * 0.34 * (1.0 - t * 0.6) if twist else Vector3.ZERO; P.append(Vector3(t * t * 1.9, t * (H + 0.8) - 0.8, t * 0.5) + o); R.append(lerpf(0.36, 0.17, pow(t, 0.6)) * (0.72 if twist else 1.0) * (1.0 + 0.08 * (q % 2)))
		w.sweep(P, R, bark, Kit.BARK, Transform3D.IDENTITY, 9, 3)
	var top := Vector3(1.9, H, 0.5); for q in 5: Models.ball(w, top + Vector3(cos(q * 1.3) * 0.26, -0.22, sin(q * 1.3) * 0.26), 0.16, Parts.solid("9a6a34"), Kit.ROCK, 8)
	for q in 17: var a := q * 2.4; var y := q / 16.0; _frond(l, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.55 - y * 1.1), top), 3.9, 0.62, 0.75 + (1.0 - y) * 0.25, 7, 0.62 + 0.38 * y, 5)
	return [w.done(), l.done()]

## A conifer: whorls of drooping boughs round a straight trunk, wide at the bottom, some of them broken off. v picks one of two.
static func pine(v: int) -> Array:
	var w := Parts.Builder.new(); var l := Parts.Builder.new(); var r := RandomNumberGenerator.new(); r.seed = 41 + v; var bark := Parts.solid("5e5044"); var H: float = [9.5, 7.6][v]; var P := []; var R := []
	for q in 7: var t := q / 6.0; P.append(Vector3(sin(t * 2.6 + v) * 0.10, t * (H + 0.6) - 0.6, cos(t * 3.1) * 0.08)); R.append(lerpf(0.24, 0.03, pow(t, 0.85)) + (0.10 if q == 0 else 0.0))
	w.sweep(P, R, bark, Kit.BARK, Transform3D.IDENTITY, 8, 3); var y: float = [1.7, 0.7][v]; var turn := 0.0
	while y < H - 0.25:
		var t := (y - 0.6) / (H - 0.6); var reach := lerpf([2.7, 2.3][v], 0.40, pow(t, 0.85)) * r.randf_range(0.85, 1.12); var n := int(lerpf(7.0, 4.0, t)); turn += 0.9
		for k in n:
			if r.randf() < 0.10: continue
			var a := turn + k * TAU / n + r.randf_range(-0.25, 0.25); var out := Vector3(cos(a), 0, sin(a)); var L := reach * r.randf_range(0.80, 1.15); var fall := lerpf(-0.42, 0.25, t) + r.randf_range(-0.12, 0.12)
			var dir := (out + Vector3.UP * fall).normalized(); var side := dir.cross(Vector3.UP).normalized(); var up := side.cross(dir).normalized(); var at := Vector3(0, y + r.randf_range(-0.15, 0.15), 0) + out * 0.05
			if t < 0.75: w.sweep([at, at + dir * L * 0.7], [0.045 * (1.0 - t) + 0.012, 0.008], bark, Kit.BARK, Transform3D.IDENTITY, 4, 1)
			for q in 2: var tilt := Basis(dir, r.randf_range(0.15, 0.5) * (1.0 if q else -1.0)); Arena._cards(l, Transform3D(tilt * Basis(side, dir, up), at + dir * L * 0.10 * q - up * 0.04 * q), L * 0.78, L * (1.0 - 0.15 * q), 0.55 + 0.35 * t - 0.12 * q, 0.0, 0.15, Arena.CARD.shrub, (out * 0.55 + Vector3.UP * 0.8).normalized())
		y += lerpf(0.62, 0.36, t)
	for k in 3: Arena._cards(l, Transform3D(Basis(Vector3.UP, k * PI / 3), Vector3(P[6].x, H - 0.75, P[6].z)), 0.55, 1.15, 0.9, 0.0, 0.1, Arena.CARD.shrub, Vector3.UP)
	return [w.done(), l.done()]

static func fern() -> ArrayMesh:
	var l := Parts.Builder.new(); for q in 11: _frond(l, Transform3D(Basis(Vector3.UP, q * 2.4) * Basis(Vector3.RIGHT, 0.1 - 0.25 * (q % 3)), Vector3(0, 0.02, 0)), 1.05, 0.15, 0.52, 4, 0.7 + 0.1 * (q % 4), 5)
	return l.done()

## Painted leaves with a fold down the middle, no picture needed. broad: a clump of big ones on stalks. spiky: a rosette of swords.
static func blades(spiky: bool) -> ArrayMesh:
	var b := Parts.Builder.new(); var n := 26 if spiky else 10
	for q in n:
		var u := q / float(n); var a := q * 2.39996; var L := lerpf(1.0, 0.55, u) if spiky else 0.95 + 0.35 * fmod(q * 0.37, 1.0); var w := 0.055 if spiky else 0.26 * L; var lift := lerpf(0.25, 1.35, u) if spiky else 0.75 + 0.35 * fmod(q * 0.61, 1.0); var fw := Vector3(cos(a), 0, sin(a)); var sd := Vector3.UP.cross(fw); var P := []; var W := []; var m := 5; var stalk := 0.0 if spiky else 0.55
		for k in m + 1:
			var t := k / float(m); var r := (stalk + t) * L * cos(lift) * (1.0 if spiky else 0.9); P.append(fw * (0.05 + r) + Vector3.UP * ((stalk + t) * L * sin(lift) - (0.10 if spiky else 0.62) * L * t * t - 0.04)); W.append(w * (pow(1.0 - t, 0.7) + (0.1 if k == 0 else 0.0) if spiky else sin(PI * pow(clampf(t * 0.94 + 0.05, 0.0, 1.0), 0.72))))
		if not spiky:
			var s0 := Vector3(fw.x * 0.05, -0.05, fw.z * 0.05); var top: Vector3 = P[0]
			for e: Array in [[s0 - sd * 0.02, s0 + sd * 0.02, top + sd * 0.012], [s0 - sd * 0.02, top + sd * 0.012, top - sd * 0.012]]: for v: Vector3 in e: b.v.append(v); b.n.append((fw + Vector3.UP).normalized()); b.c.append(Color(0.35, 0.3, 0.0)); b.uv.append(Vector2.ZERO); b.uv2.append(Vector2.ZERO)
		for k in m:
			for s: float in [-1.0, 1.0]:
				var rise := func(i: int) -> Vector3: var q2: Vector3 = (P[mini(i + 1, m)] - P[maxi(i - 1, 0)]).cross(sd).normalized(); return -q2 if q2.y < 0.0 else q2
				var g := func(i: int, o: float) -> Vector3: return P[i] + sd * s * W[i] * o + (rise.call(i) as Vector3) * absf(W[i]) * o * 0.28
				for e: Array in [[k, 0.0], [k, 1.0], [k + 1, 1.0], [k, 0.0], [k + 1, 1.0], [k + 1, 0.0]]: b.v.append(g.call(e[0], e[1])); b.n.append(((rise.call(e[0]) as Vector3) + sd * s * -0.35).normalized()); b.c.append(Color(clampf((0.34 + 0.5 * e[0] / float(m)) * (1.12 if s > 0.0 else 0.88) + (0.16 if float(e[1]) < 0.5 else 0.0), 0.0, 1.0), 0.3 + 0.7 * e[0] / float(m), 0.0)); b.uv.append(Vector2(s * float(e[1]), e[0] / float(m))); b.uv2.append(Vector2.ZERO)
	return b.done()

## A mushroom as tall as a house: ribbed stem, gills under a sagging cap, smaller ones at its foot.
static func shroom(v: int) -> ArrayMesh:
	var b := Parts.Builder.new(); var r := RandomNumberGenerator.new(); r.seed = 40 + v; var stem := Parts.solid("a08a66"); var cap := Parts.solid(["7c7a4e", "8a7450", "6e7a56"][v % 3]); var gill := Parts.solid("9a7c54"); var dim := Parts.solid("7c6240")
	for e: Array in [[Vector3.ZERO, 1.0, 0.9], [Vector3(1.25, 0, 0.55), 0.44, -0.5], [Vector3(-0.75, 0, 1.15), 0.30, 0.6]]:
		var s: float = e[1]; var at: Vector3 = e[0]; var H := 3.3 * s; var lean: float = float(e[2]) * 0.5 * s; var P := []; var R := []
		for q in 7: var t := q / 6.0; P.append(at + Vector3(lean * t * t, t * (H + 0.4) - 0.4, 0.12 * sin(t * 5.0) * s)); R.append(s * (0.30 + 0.20 * pow(1.0 - t, 2.0) + 0.16 * pow(t, 6.0)) * (1.0 + 0.05 * (q % 2)))
		b.sweep(P, R, stem, Kit.BARK, Transform3D.IDENTITY, 12, 3); var top: Vector3 = P[-1]; var W := 1.72 * s; var tilt := Basis(Vector3.BACK, -0.10 * signf(e[2])) * Basis(Vector3.RIGHT, 0.06)
		var rows := []; var C := 26
		var lip := func(an: float, x: float, y: float) -> Vector3: var wob := 1.0 + 0.07 * sin(an * 3.0 + v) * x + 0.035 * sin(an * 7.0 + v * 2.0) * x; return top + tilt * (Vector3(cos(an) * x * wob, y * 0.72 + 0.05 * sin(an * 5.0 + v) * x * x, sin(an) * x * wob) * W)
		for i in 7: # the cap, from the lip up to the middle
			var row := PackedVector3Array(); var pr: Vector2 = [Vector2(0.95, -0.10), Vector2(1.0, -0.05), Vector2(0.97, 0.06), Vector2(0.82, 0.27), Vector2(0.58, 0.46), Vector2(0.30, 0.58), Vector2(0.02, 0.62)][i]
			for k in C: row.append(lip.call(k * TAU / C, pr.x, pr.y))
			rows.append(row)
		b.skin(rows, cap, Kit.EARTH, Transform3D.IDENTITY, false); var over := top + Vector3.UP * W * 4.0
		for k in C * 3: # gills
			var a0 := k * TAU / (C * 3.0); var a1 := (k + 1) * TAU / (C * 3.0); var c := gill if k % 2 else dim; var P0: Vector3 = lip.call(a0, 0.95, -0.10); var P1: Vector3 = lip.call(a1, 0.95, -0.10); var Q0: Vector3 = lip.call(a0, 0.16, 0.03 + 0.03 * (k % 2)); var Q1: Vector3 = lip.call(a1, 0.16, 0.03 + 0.03 * ((k + 1) % 2))
			b.tri(P0, P1, Q1, over, Transform3D.IDENTITY, c, Kit.BARK); b.tri(P0, Q1, Q0, over, Transform3D.IDENTITY, c, Kit.BARK)
	return b.done_lod()

static func flower() -> ArrayMesh:
	var b := Parts.Builder.new(); var r := RandomNumberGenerator.new(); r.seed = 5 # a loose drift of small heads at different heights, not one bouquet
	for k in 7:
		var d := 0.12 + 0.17 * k; var a := k * 2.39996; var s := r.randf_range(0.26, 0.42)
		Arena._cards(b, Transform3D(Basis(Vector3.UP, r.randf() * PI) * Basis(Vector3.RIGHT, r.randf_range(-0.2, 0.2)), Vector3(cos(a) * d, r.randf_range(-0.03, 0.16), sin(a) * d)), s, s, r.randf_range(0.45, 0.75), 1.0, 0.6, Arena.CARD.bloom)
	return b.done()

# ---------------------------------------------------------------- water

static func water_mat(mode: int, cfg: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("mode", mode); var c: Array = cfg.get("water_col", ["7fd6c4", "0f4a54"]); m.set_shader_parameter("shallow", Color(c[0])); m.set_shader_parameter("deep", Color(c[1])); m.set_shader_parameter("still", float(cfg.get("still", 0.0))); m.render_priority = mode; return m

## Ribbon of falling water following the ground from the top of the cliff at `from`, heading `into` the valley.
static func fall(a: Arena, from: Vector3, into: Vector3, w: float, mat: Material) -> void:
	var side := Vector3.UP.cross(into).normalized(); var pts := []; var p := from; var step := 1.0; var flat_ := 0; var steep := []
	for k in 60:
		p += into * step; p.y = a.height(p.x, p.z); pts.append(p)
		if k > 4 and from.y - p.y > 5.0 and pts[k - 3].y - p.y < 2.2: flat_ += 1
		if flat_ > 9 or (k > 8 and pts[k - 4].y - p.y < 0.5): break # below the drop it runs on as a rill and is gone after a few steps
	var vy := 0.0
	for i in range(1, pts.size()): # it shoots over the ledges instead of clinging to them
		vy += 1.1; var y := maxf(pts[i].y, pts[i - 1].y - vy); if y <= pts[i].y + 0.01: vy = minf(vy, maxf(0.0, pts[i - 1].y - pts[i].y)) * 0.55
		pts[i].y = y
	Sfx.spot(a, "stream", p + Vector3.UP * 1.5, 1.0 + minf(w * 0.4, 5.0), 95.0)
	var st := Parts.Builder.new(); var n := 12; var run := 0.0; var rows := []; var uy := []; var ys := PackedFloat32Array(); var vs := PackedFloat32Array(); var fade := []; ys.resize(n + 1); vs.resize(n + 1) # every strand falls over the ledges under it
	for i in pts.size():
		if i: run += pts[i].distance_to(pts[i - 1])
		var row := []; var t := i / float(pts.size() - 1); var drop_: float = (pts[maxi(i - 1, 0)].y - pts[mini(i + 1, pts.size() - 1)].y) / float(mini(i + 1, pts.size() - 1) - maxi(i - 1, 0)); steep.append(clampf((drop_ - 0.35) / 0.9, 0.0, 1.0) if i == 0 else lerpf(steep[-1], clampf((drop_ - 0.35) / 0.9, 0.0, 1.0), 0.5)); var ww := w * lerpf(0.8, 1.15, t) * lerpf(0.30, 1.0, steep[-1])
		for q in n + 1:
			var x := (q / float(n) - 0.5) * ww; var g: Vector3 = pts[i] + side * x; var gr := a.height(g.x, g.z) + 0.10; vs[q] += 1.1; var was: float = ys[q] if i else gr; ys[q] = maxf(gr, was - vs[q]) if i else gr
			if ys[q] <= gr + 0.01: vs[q] = minf(vs[q], maxf(0.0, was - gr)) * 0.55
			row.append(1.0 - smoothstep(0.7, 2.6, ys[q] - pts[i].y))
		fade.append(row); row = []
		for q in n + 1: var x := (q / float(n) - 0.5) * ww; var g: Vector3 = pts[i] + side * x; g.y = lerpf(ys[q], (ys[maxi(q - 1, 0)] + ys[mini(q + 1, n)]) * 0.5, 0.35); row.append(g + (into * 0.9 + Vector3.UP * 0.55) * (1.0 - pow(absf(q / float(n) - 0.5) * 2.0, 3.0) * 0.8) * lerpf(0.16, 1.0, steep[-1]))
		rows.append(row); uy.append(run)
	for i in rows.size() - 1:
		for q in n:
			for e: Array in [[i, q], [i, q + 1], [i + 1, q + 1], [i, q], [i + 1, q + 1], [i + 1, q]]: st.v.append(rows[e[0]][e[1]]); st.n.append((into + Vector3.UP * 0.4).normalized()); st.uv.append(Vector2(e[1] / float(n), uy[e[0]])); st.uv2.append(Vector2(steep[e[0]], 0.0)); st.c.append(Color(1, 1, 1, smoothstep(0.0, 3.0, uy[e[0]]) * smoothstep(run, run - 3.0, uy[e[0]]) * float(fade[e[0]][e[1]])))
	var m := MeshInstance3D.new(); m.mesh = st.done(); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(m); mist(a, pts[-1] + Vector3.UP * 1.5, w * 0.55, 9, 7.0)

static func mist(a: Node3D, at: Vector3, spread: float, n: int, size_: float) -> void: # soft spray
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * size_; p.mesh = q; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.billboard_keep_scale = true; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(0.92, 0.96, 0.96, 0.22); sm.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.5, 0.0); gt.width = 32; gt.height = 32; gt.gradient = Gradient.new(); gt.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]; sm.albedo_texture = gt; p.material_override = sm
	var cr := Gradient.new(); cr.colors = [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)]; cr.offsets = [0.0, 0.35, 1.0]; p.color_ramp = cr; p.amount = n; p.lifetime = 5.0; p.preprocess = 5.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(spread, 0.8, spread); p.direction = Vector3.UP; p.spread = 50; p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.3; p.initial_velocity_max = 1.0; p.scale_amount_min = 0.7; p.scale_amount_max = 1.5; p.position = at; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(p)
