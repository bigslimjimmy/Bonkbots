class_name Built
## What people put up in the valleys: aqueducts, terraces of solar panels, lattice towers, dome houses, pods, dry-stone walls,
## pipes and poles. `solid` says what you bump into, `draw` what you see, `lay_out` puts it all where the plan in Land says.

const KINDS := ["aqueduct", "dome", "pods", "lattice", "pylons", "citadel", "solar", "wall11", "wall16", "bank", "slabs", "pole", "ruin", "vat"]
const PLASTER := Vector2(22, 0.0); const GLASS := Vector2(11, 0.16); const STONE := Kit.STONE; const SLAB := Kit.SLAB; const STEEL := Kit.STEEL; const CONC := Kit.CONC; const STAIN := Kit.STAIN; const DRY := Kit.DRYWALL; const LIT := Kit.LIT
const I := Transform3D.IDENTITY
const DECK_W := 6.0   # an aqueduct, parapets included
const GAP := 1.1      # half a gap in its parapet

static func has(what: String) -> bool: return what.get_slice("_", 0) in KINDS

# ---------------------------------------------------------------- tools

static func box(rec: Dictionary, at: Vector3, s: Vector3, rot := Vector3.ZERO) -> void: Wild._cube(rec, at, s, rot)
static func veil(rec: Dictionary, at: Vector3, s: Vector3) -> void: var b := BoxShape3D.new(); b.size = s; rec.veils.append([b, Transform3D(Basis(), at)]) # there to look at, in nobody's way: only a camera keeps out of it
static func drum(rec: Dictionary, at: Vector3, r: float, h: float) -> void: Wild._cyl(rec, at + Vector3.UP * h * 0.5, r, h) # `at` is the middle of its foot
static func mesh(rec: Dictionary, b: Parts.Builder) -> void: var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(b.v); rec.boxes.append([s, I])

## A plain block, twelve triangles, textured in metres so that courses line up from one block to the next.
static func cube(b: Parts.Builder, xf: Transform3D, at: Vector3, s: Vector3, col: Color, m: Vector2, rot := Vector3.ZERO) -> void:
	var f := xf * Transform3D(Basis.from_euler(rot) if rot != Vector3.ZERO else Basis(), at); var h := s * 0.5
	for e: Array in [[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]:
		var o: Vector3 = e[0] * h; var u: Vector3 = e[1] * h; var v: Vector3 = e[2] * h; var nn := (f.basis * (e[0] as Vector3)).normalized(); var P := [o - u - v, o + u + v, o + u - v, o - u - v, o - u + v, o + u + v]
		for q: Vector3 in P: var w := f * q; b.v.append(w); b.n.append(nn); b.c.append(col); b.uv.append(m); b.uv2.append(Vector2((at + q).dot(e[1]), (at + q).dot(e[2])))

static func quad(b: Parts.Builder, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, away: Vector3, col: Color, m: Vector2, xf := I) -> void: b.tri(p0, p1, p2, away, xf, col, m); b.tri(p0, p2, p3, away, xf, col, m)

## A round wall with openings. holes: [middle angle, half width in metres, foot, top].
static func shell(k: Kit, r: float, thick: float, y0: float, y1: float, segs: int, holes: Array, col: Color, m: Vector2, at := Vector3.ZERO, inside := true) -> void:
	var b := k.base; var ri := r - thick; var cuts := [y0, y1]
	for h: Array in holes: for y: float in [h[2], h[3]]: if y > y0 and y < y1 and not cuts.has(y): cuts.append(y)
	cuts.sort(); var mid := at + Vector3(0, (y0 + y1) * 0.5, 0)
	for q in segs:
		var a0 := q * TAU / segs; var a1 := (q + 1) * TAU / segs; var am := (a0 + a1) * 0.5; var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1)); var dm := Vector3(cos(am), 0, sin(am))
		for c in cuts.size() - 1:
			var lo: float = cuts[c]; var hi: float = cuts[c + 1]; var open := false
			for h: Array in holes: open = open or (absf(wrapf(am - float(h[0]), -PI, PI)) * r < float(h[1]) and lo >= float(h[2]) - 0.01 and hi <= float(h[3]) + 0.01)
			if open: # the cut edges of the wall
				quad(b, at + d0 * r + Vector3.UP * hi, at + d1 * r + Vector3.UP * hi, at + d1 * ri + Vector3.UP * hi, at + d0 * ri + Vector3.UP * hi, at + dm * r + Vector3.UP * (hi + 1.0), k.shade(col, 0.8), m); continue
			var u0 := a0 * r; var u1 := a1 * r
			for e: Array in ([[r, 1.0], [ri, -1.0]] if inside else [[r, 1.0]]):
				var rr: float = e[0]; var P := [at + d0 * rr + Vector3.UP * lo, at + d1 * rr + Vector3.UP * lo, at + d1 * rr + Vector3.UP * hi, at + d0 * rr + Vector3.UP * hi]; var T := [Vector2(u0, lo), Vector2(u1, lo), Vector2(u1, hi), Vector2(u0, hi)]; var N := [d0, d1, d1, d0]
				for i: int in ([0, 1, 2, 0, 2, 3] if e[1] > 0.0 else [0, 2, 1, 0, 3, 2]): b.v.append(P[i]); b.n.append((N[i] as Vector3) * e[1]); b.c.append(col); b.uv.append(m); b.uv2.append(T[i])
		for h: Array in holes: # jambs, where a cut piece stands next to a whole one
			if absf(wrapf(am - float(h[0]), -PI, PI)) * r >= float(h[1]): continue
			for sg: float in [-1.0, 1.0]:
				if absf(wrapf(am + sg * TAU / segs - float(h[0]), -PI, PI)) * r < float(h[1]): continue
				var d := d1 if sg > 0.0 else d0; quad(b, at + d * r + Vector3.UP * float(h[2]), at + d * ri + Vector3.UP * float(h[2]), at + d * ri + Vector3.UP * float(h[3]), at + d * r + Vector3.UP * float(h[3]), at + d * r + (d - dm) * 9.0, k.shade(col, 0.75), m)

static func ring_solid(rec: Dictionary, r: float, thick: float, y0: float, y1: float, segs: int, holes: Array) -> void:
	var w := 2.0 * r * tan(PI / segs) + 0.02
	for q in segs:
		var am := (q + 0.5) * TAU / segs; var lo := y0
		for h: Array in holes: if absf(wrapf(am - float(h[0]), -PI, PI)) * r < float(h[1]) and float(h[2]) <= y0 + 0.01: lo = h[3]
		if lo < y1 - 0.05: box(rec, Vector3(cos(am) * (r - thick * 0.5), (lo + y1) * 0.5, sin(am) * (r - thick * 0.5)), Vector3(thick, y1 - lo, w), Vector3(0, -am, 0))

## Round slab with sloping shoulders as one convex piece: [height, radius] rings.
static func cone(rec: Dictionary, at: Vector3, rings: Array, segs := 14) -> void:
	var p := []; for e: Array in rings: for q in segs: var a := q * TAU / segs; p.append(at + Vector3(cos(a) * e[1], e[0], sin(a) * e[1]))
	Wild._hull(rec, p)

static func strut(b: Parts.Builder, p: Vector3, q: Vector3, w: float, col: Color, m := STEEL, xf := I) -> void: # four-sided bar, no ends
	var y := (q - p).normalized(); var x := (Vector3.UP if absf(y.y) < 0.85 else Vector3.RIGHT); x = (x - y * x.dot(y)).normalized(); var z := x.cross(y); var h := w * 0.5; var c := (p + q) * 0.5
	for e: Array in [[x, z], [z, x], [-x, z], [-z, x]]: var o: Vector3 = e[0] * h; var s: Vector3 = e[1] * h; quad(b, p + o - s, p + o + s, q + o + s, q + o - s, c, col, m, xf)

# ---------------------------------------------------------------- what you bump into

static func bridge(what: String) -> Dictionary: # aqueduct_<arches>_<span>_<height>, span and height in decimetres
	var N := int(what.get_slice("_", 1)); var S := float(what.get_slice("_", 2)) * 0.1; var H := float(what.get_slice("_", 3)) * 0.1; var pw := clampf(S * 0.18, 1.5, 2.4); var r := (S - pw) * 0.5; var gaps := []
	for q in N: if q % 2 == N / 2 % 2: gaps.append((q - (N - 1) * 0.5) * S)
	return {n = N, s = S, h = H, pw = pw, r = r, rise = minf(r, H - 3.4), len = N * S + 6.0, gaps = gaps}

static func rails(B: Dictionary) -> Array: # the runs of parapet between the gaps: [from, to]
	var o := []; var x: float = -B.len * 0.5
	for g: float in B.gaps: o.append([x, g - GAP]); x = g + GAP
	o.append([x, B.len * 0.5]); return o

static func solid(rec: Dictionary, what: String) -> void:
	match what.get_slice("_", 0):
		"aqueduct":
			var B := bridge(what); var L: float = B.len; var H: float = B.h
			for s in [-1, 1]:
				box(rec, Vector3(0, -0.45, s * 1.95), Vector3(L, 0.9, 2.0)); for e: Array in rails(B): box(rec, Vector3((e[0] + e[1]) * 0.5, 0.55, s * 2.8), Vector3(e[1] - e[0], 1.1, 0.4))
				box(rec, Vector3(s * (L * 0.5 - 1.5 - B.pw * 0.25), -H * 0.5 - 2.6, 0), Vector3(3.0 + B.pw * 0.5, H + 3.6, DECK_W - 0.2))
			box(rec, Vector3(0, -0.62, 0), Vector3(L, 0.6, 1.9))
			for q in B.n + 1: if q > 0 and q < B.n: box(rec, Vector3((q - B.n * 0.5) * B.s, -H * 0.5 - 2.6, 0), Vector3(B.pw, H + 3.6, DECK_W - 0.2))
			for q in B.n: # the masonry over each arch, in eight wedges
				var cx: float = (q - (B.n - 1) * 0.5) * B.s
				for i in 8:
					var a0 := PI * i / 8.0; var a1 := PI * (i + 1) / 8.0; var P := []
					for a: float in [a0, a1]: for z: float in [-2.9, 2.9]: P.append(Vector3(cx + cos(a) * B.r, -1.3 - B.rise + sin(a) * B.rise, z)); P.append(Vector3(cx + cos(a) * B.r, -0.8, z))
					Wild._hull(rec, P)
			var way := []; for q in int(L / 5.0) + 1: way.append(Vector3((q / float(int(L / 5.0)) - 0.5) * (L + 3.0), 0, 0))
			rec.trails = [way]; rec.spots.append(Vector3(B.s * (0.5 if B.n % 2 == 0 else 1.0), 0.2, 1.9))
		"dome":
			drum(rec, Vector3(0, -1.6, 0), 7.2, 1.8); ring_solid(rec, 6.0, 0.45, 0.2, 3.75, 36, [[PI * 0.5, 1.05, 0.2, 2.85], [-PI * 0.5, 1.05, 0.2, 2.85]])
			cone(rec, Vector3.ZERO, [[3.62, 6.4], [3.6, 8.05], [3.95, 8.1], [4.32, 3.6]], 20); drum(rec, Vector3(0, 4.2, 0), 3.45, 2.3); drum(rec, Vector3(0, 6.45, 0), 4.25, 0.3); cone(rec, Vector3.ZERO, [[6.7, 3.0], [7.6, 2.55], [8.3, 1.5], [8.6, 0.4]])
			box(rec, Vector3(9.3, 1.88, 2.55), Vector3(2.2, 0.3, 9.3), Vector3(0.448, 0, 0)); box(rec, Vector3(9.0, 3.78, -3.0), Vector3(2.8, 0.36, 3.0)); drum(rec, Vector3(0, 0.2, 0), 0.8, 1.0)
			for s in [-1, 1]: box(rec, Vector3(s * 1.35, 1.7, 6.35), Vector3(0.3, 3.0, 0.7)); box(rec, Vector3(s * 1.35, 1.7, -6.35), Vector3(0.3, 3.0, 0.7))
			box(rec, Vector3(-4.2, 0.65, 2.0), Vector3(1.3, 0.9, 1.3), Vector3(0, 0.5, 0)); rec.spots.append(Vector3(2.6, 0.4, 0)); rec.spots.append(Vector3(-5.6, 4.3, 0))
			rec.trails = [[Vector3(0, 0, 10.5), Vector3(0, 0.2, 6.0), Vector3(2.0, 0.2, 0), Vector3(0, 0.2, -6.0), Vector3(0, 0, -10.5)], [Vector3(9.3, 0, 8.6), Vector3(9.3, 1.9, 2.6), Vector3(9.0, 4.0, -3.0), Vector3(4.6, 4.2, -4.0), Vector3(-5.6, 4.1, 0)]]
		"pods":
			for e: Array in PODS: drum(rec, e[0] + Vector3(0, -1.5, 0), e[1] + 0.35, 1.75); drum(rec, e[0], e[1], e[2]); cone(rec, e[0], [[e[2] - 0.12, e[1]], [e[2] + 0.05, e[1] + 0.75], [e[2] + 0.22, e[1] + 0.75], [e[2] + 0.62, e[1] * 0.45]])
			rec.spots.append(Vector3(2.4, 0.3, 3.2)); rec.spots.append(Vector3(0, 4.2, 0))
		"lattice":
			drum(rec, Vector3(0, -1.6, 0), 5.4, 1.9); drum(rec, Vector3(0, 0.3, 0), 4.3, 3.3); cone(rec, Vector3.ZERO, [[3.5, 5.0], [3.8, 5.05], [4.2, 3.4], [6.2, 2.4]]); drum(rec, Vector3(0, 6.0, 0), 2.1, 25.0); rec.spots.append(Vector3(4.9, 0.5, 0)); rec.spots.append(Vector3(0, 31.6, 0))
		"pylons":
			for s in [-1, 1]: Wild._hull(rec, Wild.corners(s * 5.2 - 2.0, s * 5.2 + 2.0, -2.0, 2.0, -2.0, 17.5, 0.75, 0.75, 0.75, 0.75)); box(rec, Vector3(s * 5.2, -0.4, 0), Vector3(5.2, 1.8, 5.2))
			for y: float in [6.0, 11.0, 15.6]: box(rec, Vector3(0, y, 0), Vector3(8.0, 0.24, 1.8)); for s in [-1, 1]: box(rec, Vector3(0, y + 0.95, s * 0.84), Vector3(8.0, 0.1, 0.1))
			rec.spots.append(Vector3(0, 0.3, 0)); rec.spots.append(Vector3(0, 6.3, 0))
		"citadel": _citadel_solid(rec)
		"solar": box(rec, Vector3(0, 1.45, 0), Vector3(3.9, 0.1, 2.3), Vector3(0.56, 0, 0)); box(rec, Vector3(0, 0.5, 0.25), Vector3(3.2, 1.4, 0.16))
		"wall11": box(rec, Vector3(0, 0.25, 0), Vector3(3.05, 1.7, 0.55))
		"wall16": box(rec, Vector3(0, 0.5, 0), Vector3(3.05, 2.2, 0.62))
		"bank": box(rec, Vector3(0, 0.7, -0.2), Vector3(3.05, 2.5, 0.6))
		"pole": Wild._cyl(rec, Vector3(0, 3.4, 0), 0.17, 8.0)
		"ruin":
			for e: Array in RUIN: box(rec, e[0], e[1])
			rec.spots.append(Vector3(0.6, 0.3, 0.6))
		"vat": drum(rec, Vector3(0, -1.0, 0), 2.7, 1.3); drum(rec, Vector3(0, 0.3, 0), 2.2, 3.4); cone(rec, Vector3.ZERO, [[3.7, 2.35], [3.85, 2.3], [4.4, 0.5]]); box(rec, Vector3(3.1, 0.6, 0.4), Vector3(1.2, 1.6, 1.4)); rec.spots.append(Vector3(0, 4.7, 0))

const PODS := [[Vector3(0, 0, 0), 3.0, 3.3], [Vector3(5.6, 0, 1.6), 2.3, 2.7], [Vector3(1.2, 0, 6.0), 1.9, 2.4]] # foot, radius, height
const RUIN := [[Vector3(-3.6, 1.0, -0.8), Vector3(0.6, 3.6, 4.4)], [Vector3(-2.5, 1.0, -3.0), Vector3(2.8, 3.6, 0.6)], [Vector3(2.2, 0.55, -3.0), Vector3(2.8, 2.7, 0.6)], [Vector3(-0.1, 2.55, -3.0), Vector3(2.0, 0.5, 0.6)], [Vector3(-2.2, 0.15, 3.0), Vector3(3.4, 1.9, 0.6)], [Vector3(3.6, 0.15, 1.0), Vector3(0.6, 1.9, 3.0)]]

# ---------------------------------------------------------------- what you see

static func draw(k: Kit, what: String) -> void:
	var b := k.base; var dark := Parts.solid("26292a"); var rust := Parts.solid("8a5a3c"); var glass := Parts.solid("1f2a28"); var sand := k.main.lerp(Parts.solid("cbb48e"), 0.6); sand.a = 0.0
	match what.get_slice("_", 0):
		"aqueduct": _aqueduct(k, bridge(what), sand, what.ends_with("_"))
		"dome": _dome(k)
		"pods":
			for q in PODS.size(): var e: Array = PODS[q]; _pod(k, Transform3D(Basis(Vector3.UP, [0.4, 2.2, 3.6][q]), e[0]), e[1], e[2], q)
			for q in 5: cube(b, I, Vector3(3.0 + q * 0.35, 0.02, 4.4 - q * 0.75), Vector3(1.1, 0.14, 0.62), k.vary(sand, 0.15), SLAB, Vector3(0, 0.5 + 0.1 * (q % 3), 0))
			k.lamps.append([Vector3(2.6, 2.4, 2.8), 0.5])
		"lattice": _lattice(k)
		"pylons": _pylons(k)
		"citadel": _citadel(k)
		"solar": # one rack: cells under glass on a tilted steel frame
			var f := Transform3D(Basis(Vector3.RIGHT, 0.56), Vector3(0, 1.45, 0)); var frame := Parts.solid("b9bdbd"); var cell := Parts.solid("16305c")
			cube(b, f, Vector3(0, 0, 0), Vector3(3.9, 0.07, 2.3), k.shade(frame, 0.55), STEEL)
			for i in 6: for j in 3: b.plate(i * 0.635 - 1.5875, j * 0.74 - 0.74, 0.60, 0.70, 0.012, 0.01, k.vary(cell, 0.16), GLASS, f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.036, 0)))
			for s in [-1, 1]:
				strut(b, Vector3(s * 1.35, -0.5, -0.55), Vector3(s * 1.35, 1.72, -0.55), 0.09, frame); strut(b, Vector3(s * 1.35, -0.5, 0.6), Vector3(s * 1.35, 1.04, 0.6), 0.09, frame); strut(b, Vector3(s * 1.35, 0.1, 0.6), Vector3(s * 1.35, 1.45, -0.55), 0.05, frame); cube(b, f, Vector3(s * 1.95, 0.01, 0), Vector3(0.05, 0.10, 2.3), frame, STEEL)
				cube(k.det, I, Vector3(s * 1.35, 0.04, -0.55), Vector3(0.3, 0.12, 0.3), Parts.solid("9a948a"), CONC); cube(k.det, I, Vector3(s * 1.35, 0.04, 0.6), Vector3(0.3, 0.12, 0.3), Parts.solid("9a948a"), CONC); cube(b, f, Vector3(0, 0.01, s * 1.15), Vector3(3.9, 0.10, 0.05), frame, STEEL)
			cube(b, I, Vector3(0, 0.62, 0.25), Vector3(3.2, 0.7, 0.12), k.shade(frame, 0.7), STEEL); cube(k.det, I, Vector3(0.9, 0.72, 0.36), Vector3(0.5, 0.4, 0.14), k.main, STEEL); k.det.sweep([Vector3(0.9, 0.55, 0.36), Vector3(0.9, 0.2, 0.42), Vector3(0.9, -0.2, 0.36)], 0.03, dark, STEEL, I, 5, 3)
		"wall11", "wall16": _drywall(k, 1.1 if what.begins_with("wall11") else 1.6, 0.5, sand)
		"bank": _bank(k, sand)
		"slabs": # a row of worn stones across a path
			var x := -2.2
			while x < 2.1:
				var w := k.rng.randf_range(0.6, 1.35); var d := k.rng.randf_range(0.42, 0.72); var o := k.rng.randf_range(-0.12, 0.12); var P := []; var y := k.rng.randf_range(0.03, 0.07); var c := k.vary(k.shade(sand, 0.86), 0.16)
				for q in 7: var an := q * TAU / 7 + k.rng.randf_range(-0.2, 0.2); P.append(Vector3(x + w * 0.5 + cos(an) * w * 0.52 * k.rng.randf_range(0.9, 1.08), y, o + sin(an) * d * 0.55 * k.rng.randf_range(0.88, 1.1)))
				for q in 7: var A: Vector3 = P[q]; var B: Vector3 = P[(q + 1) % 7]; var mid := Vector3(x + w * 0.5, y + k.rng.randf_range(0.0, 0.015), o); b.tri(A, B, mid, mid - Vector3.UP, I, c, SLAB); quad(b, A, B, B + (B - mid) * 0.12 - Vector3.UP * 0.2, A + (A - mid) * 0.12 - Vector3.UP * 0.2, mid - Vector3.UP * 0.1, k.shade(c, 0.8), SLAB)
				x += w + 0.05
		"pole": # timber, a cross arm, insulators, a transformer on every other one
			var wood := Parts.solid("8a705a"); b.sweep([Vector3(0, -1.0, 0), Vector3(0, 3.4, 0), Vector3(0.02, 7.4, 0)], [0.17, 0.15, 0.11], wood, Kit.BARK, I, 8, 1); b.lathe([[-0.8, 0.26], [0.55, 0.24], [0.62, 0.18]], 8, rust, Kit.RUST)
			cube(b, I, Vector3(0, 6.75, 0.13), Vector3(2.3, 0.13, 0.11), wood, Kit.BARK); for s in [-1, 1]: strut(b, Vector3(s * 0.75, 6.72, 0.14), Vector3(0, 6.1, 0.1), 0.05, dark)
			for x: float in [-1.05, 0.0, 1.05]: b.lathe([[0.0, 0.05], [0.09, 0.055], [0.11, 0.03], [0.17, 0.045], [0.22, 0.01]], 7, Parts.solid("5a6a66"), GLASS, Transform3D(Basis(), Vector3(x, 6.82 if x != 0.0 else 7.4, 0.13 if x != 0.0 else 0.0)))
			if what.ends_with("_1"): cube(b, I, Vector3(0, 5.2, 0.34), Vector3(0.5, 0.72, 0.4), Parts.solid("8a928c"), STEEL); cube(k.det, I, Vector3(0, 5.6, 0.34), Vector3(0.56, 0.05, 0.46), rust, STEEL); for y: float in [4.9, 5.5]: cube(b, I, Vector3(0, y, 0.1), Vector3(0.36, 0.06, 0.2), dark, STEEL)
			for q in 9: cube(k.det, I, Vector3(0.17 * (1 if q % 2 else -1), 1.6 + q * 0.42, 0), Vector3(0.16, 0.03, 0.03), dark, STEEL)
		"ruin":
			for e: Array in RUIN:
				var s: Vector3 = e[1]; var along := s.x >= s.z; var L := s.x if along else s.z; var f := Transform3D(Basis() if along else Basis(Vector3.UP, PI / 2), e[0]); var top := s.y * 0.5
				cube(b, f, Vector3.ZERO, Vector3(L - 0.02, s.y, 0.46), k.shade(sand, 0.6), SLAB)
				for sd in 2: masonry(k, f * Transform3D(Basis(Vector3.UP, sd * PI), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, 0.24)), -L * 0.5, L * 0.5, -s.y * 0.5, s.y * 0.5, sand, 1.2)
				if (e[0] as Vector3).y < 2.0: var x := -L * 0.5; while x < L * 0.5 - 0.1: var w := minf(k.rng.randf_range(0.35, 0.8), L * 0.5 - x); k.bx(b, f, Vector3(x + w * 0.5, top + 0.02, 0), Vector3(w - 0.03, k.rng.randf_range(0.14, 0.34), 0.66), k.vary(sand, 0.18), SLAB, 0.04, Vector3(0, k.rng.randf_range(-0.1, 0.1), 0)); x += w
			for s in [-1, 1]: cube(b, I, Vector3(s * 1.02 - 0.1, 0.9, -3.0), Vector3(0.245, 2.9, 0.7), k.vary(sand, 0.1), SLAB)
			k.rubble(I, 9, 3.4, 0.45); if k.leafy > 0.0: for q in 7: Wild.creeper(k, Vector3(-3.4 + 0.2 * q, 2.7, -2.68), k.rng.randf_range(0.8, 1.9), Vector3.BACK, 0.5)
		"vat": # water tank
			var st := Parts.solid("9aa39c"); b.lathe([[-1.2, 2.75], [0.22, 2.7], [0.3, 2.6], [0.3, 0.5]], 24, sand, CONC); b.lathe([[0.3, 2.2], [3.7, 2.2]], 24, st, Kit.PLATED); for y: float in [0.5, 1.6, 2.7, 3.6]: b.lathe([[y - 0.06, 2.21], [y - 0.06, 2.28], [y + 0.06, 2.28], [y + 0.06, 2.21]], 24, k.shade(rust, 0.9), Kit.RUST)
			b.lathe([[3.68, 2.2], [3.72, 2.38], [3.85, 2.36], [4.38, 0.55], [4.45, 0.55], [4.6, 0.3], [4.6, 0.02]], 24, k.shade(st, 0.9), STEEL); cube(b, I, Vector3(3.1, 0.6, 0.4), Vector3(1.2, 1.6, 1.4), k.main, STEEL); cube(b, I, Vector3(3.1, 1.43, 0.4), Vector3(1.3, 0.08, 1.5), rust, STEEL)
			b.sweep([Vector3(2.0, 1.0, 0.4), Vector3(2.7, 1.0, 0.4)], 0.16, rust, Kit.RUST, I, 10, 1); b.sweep([Vector3(3.1, 0.7, 1.0), Vector3(3.1, 0.7, 1.7), Vector3(3.1, 0.2, 2.0), Vector3(3.1, -0.8, 2.0)], 0.13, rust, Kit.RUST, I, 9, 3); wheel(b, Transform3D(Basis(), Vector3(3.1, 1.0, 1.24)), 0.2)
			for s in [-1, 1]: strut(b, Vector3(s * 0.24, -0.2, 2.42), Vector3(s * 0.24, 4.2, 2.42), 0.05, dark); for q in 13: cube(k.det, I, Vector3(0, 0.1 + q * 0.32, 2.42), Vector3(0.48, 0.03, 0.03), dark, STEEL)
			k.decal(1, 0, 2.1, 1.6, 1.6, Transform3D(Basis(Vector3.UP, 2.4), Vector3(sin(2.4), 0, cos(2.4)) * 2.2), Color(0.2, 0.2, 0.19), 0.03)

static func wheel(b: Parts.Builder, f: Transform3D, r: float, stem := 0.18) -> void: # valve handwheel facing +z
	var red := Parts.solid("9a2a1c"); var P := []; for q in 13: var a := q * TAU / 12; P.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	b.sweep(P, r * 0.11, red, STEEL, f, 5, 1); for q in 2: strut(b, Vector3(cos(q * PI / 2) * r, sin(q * PI / 2) * r, 0), -Vector3(cos(q * PI / 2) * r, sin(q * PI / 2) * r, 0), r * 0.14, red, STEEL, f)
	strut(b, Vector3(0, 0, -stem), Vector3(0, 0, 0.03), r * 0.2, Parts.solid("55534e"), STEEL, f)

## Rough courses of squared stone on a face of t (looking along +z, foot at y0): every stone its own size, depth and shade.
static func masonry(k: Kit, t: Transform3D, x0: float, x1: float, y0: float, y1: float, sand: Color, big := 1.0) -> void:
	var r := k.rng; var y := y0; var grey := Color(0.52, 0.50, 0.45, sand.a); var pits := k.shade(sand, 0.42)
	quad(k.base, Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, -9), pits, SLAB, t)
	while y < y1 - 0.05:
		var h := minf(r.randf_range(0.13, 0.34) * big, y1 - y); var x := x0
		if y1 - y - h < 0.12: h = y1 - y
		while x < x1 - 0.02:
			var w := minf(r.randf_range(0.16, 0.40 + h * 1.1) * big, x1 - x)
			if x1 - x - w < 0.14: w = x1 - x
			var c := k.vary(sand.lerp(grey, r.randf() * 0.45).lerp(Color(0.40, 0.29, 0.19, sand.a), r.randf() * r.randf() * 0.6), 0.24); var split := h > 0.22 * big and r.randf() < 0.34 # two thin ones in place of a thick one
			for q in (2 if split else 1): var hh := h * (0.5 if split else 1.0); k.base.plate(0, 0, w - r.randf_range(0.005, 0.05), hh - r.randf_range(0.0, 0.05), r.randf_range(0.03, 0.15), r.randf_range(0.03, 0.085), k.vary(c, 0.10), SLAB, t * Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.10, 0.10), r.randf_range(-0.10, 0.10), r.randf_range(-0.07, 0.07))), Vector3(x + w * 0.5, y + hh * (0.5 + q), 0)))
			x += w
		y += h

## Three metres of dry-stone wall: a face of small stones, some of them proud, under a row of big rough copes.
static func _drywall(k: Kit, H: float, T: float, sand: Color) -> void:
	cube(k.far, I, Vector3(0, H * 0.5 - 0.44, 0), Vector3(3.05, H + 0.52, T - 0.06), k.shade(sand, 0.80), STONE); cube(k.far, I, Vector3(0, H - 0.10, 0), Vector3(3.05, 0.17, T + 0.08), k.shade(sand, 0.96), SLAB)
	var b := k.base; var top := H - 0.17; cube(b, I, Vector3(0, top * 0.5 - 0.35, 0), Vector3(3.04, top + 0.7, T - 0.20), k.shade(sand, 0.42), SLAB); var x := -1.52
	while x < 1.45: # copes
		var w := minf(k.rng.randf_range(0.42, 0.86), 1.54 - x); var h := k.rng.randf_range(0.15, 0.24); k.bx(b, I, Vector3(x + w * 0.5, top + h * 0.42, k.rng.randf_range(-0.03, 0.03)), Vector3(w - 0.025, h, T + k.rng.randf_range(0.02, 0.14)), k.vary(sand, 0.16), SLAB, 0.05, Vector3(k.rng.randf_range(-0.04, 0.04), k.rng.randf_range(-0.07, 0.07), k.rng.randf_range(-0.05, 0.05))); x += w
	for s in 2:
		var t := Transform3D(Basis(Vector3.UP, s * PI), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, T * 0.5 - 0.09)); masonry(k, t, -1.52, 1.52, -0.45, top, sand)

static func _bank(k: Kit, sand: Color) -> void: # the retaining wall of a terrace, seen from below; its foot is at y 0 and the field behind at 1.7
	cube(k.far, I, Vector3(0, 0.55, -0.10), Vector3(3.06, 2.5, 0.44), k.shade(sand, 0.80), STONE); cube(k.far, I, Vector3(0, 1.87, -0.12), Vector3(3.06, 0.17, 0.56), k.shade(sand, 0.96), SLAB)
	var b := k.base; cube(b, I, Vector3(0, 0.55, -0.14), Vector3(3.06, 2.5, 0.40), k.shade(sand, 0.45), SLAB); var x := -1.53
	while x < 1.46: var w := minf(k.rng.randf_range(0.5, 1.0), 1.55 - x); var h := k.rng.randf_range(0.14, 0.22); k.bx(b, I, Vector3(x + w * 0.5, 1.8 + h * 0.4, -0.12), Vector3(w - 0.02, h, k.rng.randf_range(0.50, 0.62)), k.vary(sand, 0.16), SLAB, 0.05, Vector3(0, k.rng.randf_range(-0.06, 0.06), k.rng.randf_range(-0.03, 0.03))); x += w
	masonry(k, Transform3D(Basis(), Vector3(0, 0, 0.07)), -1.53, 1.53, -0.5, 1.8, sand, 1.15)

static func _aqueduct(k: Kit, B: Dictionary, sand: Color, _far: bool) -> void:
	var b := k.base; var L: float = B.len; var H: float = B.h; var S: float = B.s; var pw: float = B.pw; var r: float = B.r; var ys: float = -1.3 - B.rise; var deep := -H - 4.4; var M := 16; var pale := k.shade(sand, 1.12); var worn := k.shade(sand, 0.86); var Z := DECK_W * 0.5 - 0.1
	for q in B.n + 1: # piers and abutments
		var x: float = (q - B.n * 0.5) * S; var w := pw; if q == 0 or q == B.n: w = pw * 0.5 + 3.0; x += (-1.0 if q == 0 else 1.0) * (1.5 - pw * 0.25)
		cube(b, I, Vector3(x, (ys + deep) * 0.5, 0), Vector3(w, ys - deep, Z * 2.0), k.vary(sand, 0.05), STONE); k.bx(b, I, Vector3(x, ys - 0.12, 0), Vector3(w + 0.34, 0.34, Z * 2.0 + 0.34), k.vary(pale, 0.05), SLAB, 0.05)
		if q > 0 and q < B.n: k.bx(b, I, Vector3(x, -H - 1.1, 0), Vector3(w + 0.9, 3.6, Z * 2.0 + 1.1), k.vary(worn, 0.06), STONE, 0.18)
		for s in [-1, 1]: cube(b, I, Vector3(x, (ys - 0.6) * 0.5, s * (Z + 0.07)), Vector3(minf(w, pw) * 0.62, -ys - 0.6, 0.18), k.vary(sand, 0.08), STONE); k.bx(b, I, Vector3(x, 0.62, s * 2.8), Vector3(0.72, 1.36, 0.62), k.vary(pale, 0.08), SLAB, 0.06); k.bx(b, I, Vector3(x, 1.36, s * 2.8), Vector3(0.88, 0.18, 0.78), k.vary(pale, 0.08), SLAB, 0.05)
		if q == 0 or q == B.n: for s in [-1, 1]: quad(b, Vector3(x - w * 0.5, ys, s * Z), Vector3(x + w * 0.5, ys, s * Z), Vector3(x + w * 0.5, -0.5, s * Z), Vector3(x - w * 0.5, -0.5, s * Z), Vector3(x, -2, 0), sand, STONE)
	for q in B.n:
		var cx: float = (q - (B.n - 1) * 0.5) * S
		for i in M:
			var a0 := PI * i / M; var a1 := PI * (i + 1) / M; var p0 := Vector2(cx + cos(a0) * r, ys + sin(a0) * B.rise); var p1 := Vector2(cx + cos(a1) * r, ys + sin(a1) * B.rise)
			for s in [-1, 1]: quad(b, Vector3(p0.x, p0.y, s * Z), Vector3(p1.x, p1.y, s * Z), Vector3(p1.x, -0.5, s * Z), Vector3(p0.x, -0.5, s * Z), Vector3(cx, -1, 0), sand, STONE)
			var n0 := -Vector3(cos(a0) * B.rise, sin(a0) * r, 0).normalized(); var n1 := -Vector3(cos(a1) * B.rise, sin(a1) * r, 0).normalized() # underside, smooth
			for e: Array in [[p0, -Z, n0], [p1, -Z, n1], [p1, Z, n1], [p0, -Z, n0], [p1, Z, n1], [p0, Z, n0]]: b.v.append(Vector3(e[0].x, e[0].y, e[1])); b.n.append(e[2]); b.c.append(k.shade(sand, 0.8)); b.uv.append(STONE); b.uv2.append(Vector2(e[1], (a0 if e[0] == p0 else a1) * r))
		for i in 15:
			var a := PI * (i + 0.5) / 15.0; var c := Vector3(cx + cos(a) * (r + 0.24), ys + sin(a) * (B.rise + 0.24), 0); var tilt := atan2(sin(a) * r, cos(a) * B.rise)
			for s in [-1, 1]: cube(b, I, c + Vector3(0, 0, s * (Z + 0.02)), Vector3(0.56 if i != 7 else 0.8, PI * r / 15.0 * 0.94, 0.25 if i == 7 else 0.16 if i % 2 else 0.145), k.vary(pale if i % 2 else worn, 0.10), SLAB, Vector3(0, 0, tilt))
	k.bx(b, I, Vector3(0, -0.42, 0), Vector3(L, 0.30, Z * 2.0 + 0.5), pale, SLAB, 0.06); cube(b, I, Vector3(0, -0.68, 0), Vector3(L, 0.2, Z * 2.0 + 0.2), worn, SLAB); cube(b, I, Vector3(0, -0.45, 0), Vector3(L, 0.24, Z * 2.0 - 0.1), worn, SLAB)
	for s in [-1, 1]:
		cube(b, I, Vector3(0, -0.16, s * 1.96), Vector3(L, 0.30, 2.02), worn, SLAB); var t := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.02, 0)); var x := -L * 0.5
		while x < L * 0.5 - 0.2: # paving
			var w := minf(k.rng.randf_range(0.9, 1.6), L * 0.5 - x); var cut := k.rng.randf_range(0.7, 1.05)
			b.plate(x + w * 0.5, -s * (0.98 + cut * 0.5), w - 0.03, cut - 0.03, k.rng.randf_range(0.015, 0.05), 0.025, k.vary(sand, 0.15), SLAB, t); b.plate(x + w * 0.5, -s * (0.98 + cut + (1.70 - cut) * 0.5), w - 0.03, 1.70 - cut - 0.03, k.rng.randf_range(0.015, 0.05), 0.025, k.vary(sand, 0.15), SLAB, t); x += w
		for e: Array in rails(B): # parapet: small stones under long copes
			var w: float = e[1] - e[0]; cube(b, I, Vector3((e[0] + e[1]) * 0.5, 0.44, s * 2.8), Vector3(w, 1.0, 0.28), k.vary(sand, 0.06), STONE); masonry(k, Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), Vector3(0, 0, s * 2.65)), e[0] if s < 0 else -e[1], e[1] if s < 0 else -e[0], -0.02, 0.94, sand, 1.15); var cxx: float = e[0]
			while cxx < e[1] - 0.05: var cw := minf(k.rng.randf_range(0.8, 1.5), e[1] - cxx); k.bx(b, I, Vector3(cxx + cw * 0.5, 1.02, s * 2.8), Vector3(cw - 0.02, 0.19, k.rng.randf_range(0.48, 0.56)), k.vary(pale, 0.12), SLAB, 0.05, Vector3(0, k.rng.randf_range(-0.02, 0.02), k.rng.randf_range(-0.015, 0.015))); cxx += cw
			if k.leafy > 0.0: for q in int(w / 1.6): if k.rng.randf() < 0.55: Wild.creeper(k, Vector3(k.rng.randf_range(e[0], e[1]), 0.9, s * 2.98), k.rng.randf_range(0.9, 3.2), Vector3(0, 0, s), 0.6)
	cube(b, I, Vector3(0, -0.36, 0), Vector3(L, 0.12, 1.96), k.shade(worn, 0.5), SLAB); var wet: Color = Parts.solid(k.pool) if k.leafy > 0.0 else k.shade(worn, 0.62) # the channel; dry where there is no water to bring
	if k.leafy > 0.0: quad(b, Vector3(-L * 0.5, -0.12, -0.96), Vector3(L * 0.5, -0.12, -0.96), Vector3(L * 0.5, -0.12, 0.96), Vector3(-L * 0.5, -0.12, 0.96), Vector3(0, -5, 0), wet, GLASS)

## A pale round house: a drum under a wide saucer of a roof, a smaller drum with a band of glass, a dome and a lantern.
static func _dome(k: Kit) -> void:
	var b := k.base; var wall := Parts.solid("e6dcc6"); var roof := Parts.solid("b7ae9c"); var rust := Parts.solid("8a5a3c"); var glass := Parts.solid("1b2624"); var dark := Parts.solid("2a2d2d"); var warm := Color(1.0, 0.62, 0.28, 0.35)
	b.lathe([[-1.6, 7.3], [0.10, 7.25], [0.2, 7.12], [0.2, 0.05]], 36, Parts.solid("a89c88"), CONC); var doors := [[PI * 0.5, 1.05, 0.2, 2.85], [-PI * 0.5, 1.05, 0.2, 2.85]]; var holes := doors.duplicate()
	for a: float in [0.0, 0.62, -0.62, PI, PI - 0.62, PI + 0.62]: holes.append([a, 1.3, 1.45, 2.6])
	shell(k, 6.0, 0.45, 0.2, 3.7, 36, holes, wall, PLASTER)
	for h: Array in holes.slice(2): # windows: glass set back, frame, mullions, sill
		for q in 5:
			var a: float = h[0] + (q - 2) * 0.087; var d := Vector3(cos(a), 0, sin(a)); var f := Transform3D(Basis(Vector3.UP, PI / 2 - a), d * 5.78)
			b.plate(0, 2.02, 0.52, 1.16, 0.0, 0.0, glass, GLASS, f); b.plate(0, 2.02, 0.52, 1.16, 0.0, 0.0, k.shade(glass, 0.8), GLASS, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, PI / 2 - a), -d * 5.74)); cube(b, f, Vector3(0.26, 2.02, 0.06), Vector3(0.06, 1.16, 0.14), rust, STEEL)
		var F := Transform3D(Basis(Vector3.UP, PI / 2 - float(h[0])), Vector3(cos(h[0]), 0, sin(h[0])) * 5.92); k.bx(b, F, Vector3(0, 1.38, 0.10), Vector3(2.7, 0.13, 0.42), roof, CONC, 0.03); k.bx(b, F, Vector3(0, 2.72, 0.06), Vector3(2.7, 0.16, 0.34), roof, CONC, 0.03)
	for s in [-1, 1]: # doorways: jambs, lintel, a lamp, a worn step
		var F := Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 0, s * 6.0)); for e in [-1, 1]: k.bx(b, F, Vector3(e * 1.35, 1.6, 0.28), Vector3(0.36, 3.2, 0.72), k.vary(roof, 0.05), CONC, 0.06); cube(b, F, Vector3(e * 1.14, 1.55, 0.2), Vector3(0.08, 2.6, 0.3), rust, Kit.RUST)
		k.bx(b, F, Vector3(0, 3.05, 0.34), Vector3(3.3, 0.36, 0.95), k.vary(roof, 0.05), CONC, 0.06); cube(b, F, Vector3(0, 2.84, 0.5), Vector3(1.3, 0.05, 0.12), k.lit, LIT); k.bx(b, F, Vector3(0, -0.12, 1.75), Vector3(3.4, 0.3, 1.5), roof, SLAB, 0.05); k.decal(5 if s > 0 else 2, 0, 3.05, 0.3, 0.3, F, Color.WHITE, 0.83); k.lamps.append([Vector3(0, 2.4, s * 6.9), 0.5])
	b.lathe([[3.7, 5.9], [3.56, 7.9]], 36, k.shade(roof, 0.62), CONC); b.lathe([[3.56, 7.9], [3.60, 8.10], [3.88, 8.14], [3.96, 7.95], [4.05, 6.4]], 36, wall, PLASTER); b.lathe([[4.05, 6.4], [4.34, 3.5]], 36, roof, CONC)
	for q in 18: var a := q * TAU / 18; strut(b, Vector3(cos(a) * 6.0, 3.35, sin(a) * 6.0), Vector3(cos(a) * 7.7, 3.62, sin(a) * 7.7), 0.16, rust, STEEL)
	b.lathe([[4.2, 3.72], [4.62, 3.66], [4.62, 3.5]], 30, roof, CONC); b.lathe([[4.62, 3.45], [5.1, 3.45]], 30, wall, PLASTER); b.lathe([[5.1, 3.36], [5.85, 3.36]], 30, glass, GLASS); b.lathe([[5.85, 3.45], [6.4, 3.45]], 30, wall, PLASTER); for q in 20: var a := q * TAU / 20; strut(b, Vector3(cos(a) * 3.40, 5.05, sin(a) * 3.40), Vector3(cos(a) * 3.40, 5.9, sin(a) * 3.40), 0.09, rust)
	b.lathe([[5.06, 3.42], [5.06, 3.56], [5.12, 3.56], [5.12, 3.42]], 30, roof, CONC); b.lathe([[6.42, 3.4], [6.34, 4.2], [6.42, 4.36], [6.62, 4.36], [6.74, 4.2], [6.84, 3.0]], 30, roof, CONC); var D := []
	for q in 9: var a := q / 8.0 * PI * 0.5; D.append([6.8 + sin(a) * 1.85, maxf(cos(a) * 3.0, 0.02)])
	var rows := []; for e: Array in D: var row := PackedVector3Array(); for i in 28: var an := i * TAU / 28; row.append(Vector3(cos(an) * e[1], e[0], sin(an) * e[1])); if i == 27: rows.append(row)
	b.skin(rows, wall, PLASTER, I, false); for q in 8: var a := q * TAU / 8; b.sweep([Vector3(cos(a) * 3.0, 6.85, sin(a) * 3.0), Vector3(cos(a) * 2.15, 8.12, sin(a) * 2.15), Vector3(cos(a) * 0.5, 8.66, sin(a) * 0.5)], 0.07, roof, CONC, I, 5, 3)
	b.lathe([[8.5, 0.75], [9.0, 0.7], [9.0, 0.82], [9.12, 0.82], [9.7, 0.25], [9.8, 0.12], [11.6, 0.02]], 14, dark, STEEL); b.lathe([[8.62, 0.76], [8.92, 0.73]], 14, warm, LIT)
	var deck := Parts.solid("9a938a"); k.bx(b, I, Vector3(9.3, 1.88, 2.55), Vector3(2.2, 0.3, 9.3), deck, CONC, 0.04, Vector3(0.448, 0, 0)); k.bx(b, I, Vector3(9.0, 3.78, -3.0), Vector3(2.8, 0.36, 3.0), deck, CONC, 0.05) # the way up to the roof
	for q in 11: cube(k.det, Transform3D(Basis(Vector3.RIGHT, 0.448), Vector3(9.3, 1.88, 2.55)), Vector3(0, 0.16, q * 0.82 - 4.1), Vector3(1.9, 0.05, 0.09), rust, STEEL)
	for e: Vector3 in [Vector3(8.4, 1.3, 0.2), Vector3(10.2, 1.3, 0.2), Vector3(8.4, 1.5, -4.0), Vector3(10.2, 1.5, -4.0)]: k.bx(b, I, e, Vector3(0.36, 4.4, 0.36), k.shade(deck, 0.8), CONC, 0.05)
	b.lathe([[0.2, 0.78], [0.9, 0.7], [1.06, 0.86], [1.2, 0.84], [1.2, 0.02]], 18, dark, STEEL); b.lathe([[1.21, 0.62], [1.21, 0.02]], 18, k.lit, LIT); k.lamps.append([Vector3(0, 2.7, 0), 1.3]) # inside: a chart table, crates, pipes, a ring of light
	b.lathe([[3.40, 2.2], [3.32, 2.2], [3.32, 2.5], [3.40, 2.5]], 24, Color(1.0, 0.78, 0.5, 0.9), LIT); k.bx(b, I, Vector3(-4.2, 0.65, 2.0), Vector3(1.3, 0.9, 1.3), k.main, STEEL, 0.05, Vector3(0, 0.5, 0)); k.decal(6, 0, 0, 0.7, 0.7, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-4.2, 0.65, 2.0)), Color.WHITE, 0.67); b.lathe([[3.68, 0.02], [3.68, 5.6]], 24, k.shade(roof, 0.7), CONC)
	for q in 3: b.sweep([Vector3(-5.3, 0.3 + q * 0.3, -1.4), Vector3(-5.35, 0.3 + q * 0.3, 0.4), Vector3(-5.0, 0.3 + q * 0.3, 1.4)], 0.08, rust if q % 2 else dark, STEEL, I, 7, 2)
	for e: Array in [[0.35, 0.3], [2.4, 0.9], [4.1, 0.5]]: var a: float = e[0]; b.sweep([Vector3(cos(a) * 6.12, -0.4, sin(a) * 6.12), Vector3(cos(a) * 6.12, 3.4, sin(a) * 6.12), Vector3(cos(a) * 6.6, 3.62, sin(a) * 6.6)], 0.09, rust, Kit.RUST, I, 7, 2)
	b.sweep([Vector3(-3.6, 4.2, 2.2), Vector3(-3.6, 8.6, 2.2)], [0.05, 0.02], dark, STEEL, I, 5, 1); k.bx(b, I, Vector3(-4.6, 4.5, 2.6), Vector3(1.2, 0.8, 0.9), dark, STEEL, 0.05, Vector3(0, 0.6, 0))
	if k.leafy > 0.0: for q in 9: var a := q * 0.71 + 0.3; Wild.creeper(k, Vector3(cos(a) * 8.0, 3.75, sin(a) * 8.0), k.rng.randf_range(0.7, 2.2), Vector3(cos(a), 0, sin(a)), 0.55)

static func _pod(k: Kit, f: Transform3D, r: float, h: float, v: int) -> void:
	var b := k.base; var wall := k.vary(Parts.solid("e2d8c2"), 0.04); var roof := k.vary(Parts.solid("ada392"), 0.05); var rust := Parts.solid("8a5a3c"); var dark := Parts.solid("262a2a"); var glass := Parts.solid("192422")
	b.lathe([[-1.5, r + 0.4], [0.12, r + 0.36], [0.2, r + 0.2]], 24, Parts.solid("a89c88"), CONC, f); b.lathe([[0.2, r + 0.36], [0.2, r - 0.3]], 24, Parts.solid("a89c88"), CONC, f); var rows := []
	for q in 7: var t := q / 6.0; var rr := r * (0.93 + 0.07 * sin(t * PI)); var row := PackedVector3Array(); for i in 24: var a := i * TAU / 24; row.append(Vector3(cos(a) * rr, 0.15 + t * (h - 0.2), sin(a) * rr)); if i == 23: rows.append(row)
	b.skin(rows, wall, PLASTER, f, false); b.lathe([[h - 0.1, r * 0.9], [h - 0.02, r + 0.66]], 24, k.shade(roof, 0.6), CONC, f); b.lathe([[h - 0.02, r + 0.66], [h + 0.02, r + 0.78], [h + 0.18, r + 0.78], [h + 0.26, r + 0.62], [h + 0.62, r * 0.45]], 24, roof, CONC, f)
	b.lathe([[h + 0.6, r * 0.46], [h + 0.95, r * 0.42], [h + 1.0, r * 0.5], [h + 1.1, r * 0.48], [h + 1.32, r * 0.2], [h + 1.36, 0.02]], 18, wall if v != 1 else rust, PLASTER if v != 1 else STEEL, f); b.lathe([[h + 0.68, r * 0.465], [h + 0.88, r * 0.445]], 18, glass, GLASS, f)
	var D := f * Transform3D(Basis(), Vector3(0, 0, r - 0.10)); var P := [] # the round door, shut
	for q in 21: var a := q * TAU / 20; P.append(Vector3(cos(a) * 0.98, 1.22 + sin(a) * 0.98, 0.10))
	b.sweep(P, 0.15, roof, CONC, D, 7, 1); b.lathe([[0.06, 0.95], [0.06, 0.02]], 20, rust, Kit.RUST, D * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.22, 0.05))); for q in 3: cube(b, D, Vector3(0, 0.72 + q * 0.5, 0.13), Vector3(1.5 - 0.3 * absf(q - 1), 0.10, 0.06), dark, STEEL)
	cube(b, D, Vector3(0, 2.36, 0.2), Vector3(0.5, 0.06, 0.12), k.lit, LIT); k.bx(b, D, Vector3(0, 0.05, 0.75), Vector3(1.9, 0.28, 1.0), roof, SLAB, 0.05)
	for a: float in [1.25, 2.3, -1.25, -2.3]: # portholes
		var W := f * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (r - 0.03)); var R := []; for q in 13: var an := q * TAU / 12; R.append(Vector3(cos(an) * 0.44, h * 0.56 + sin(an) * 0.44, 0.03))
		b.sweep(R, 0.09, rust, STEEL, W, 5, 1); b.lathe([[0.02, 0.44], [0.02, 0.02]], 14, glass, GLASS, W * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, h * 0.56, 0.0)))
	b.sweep([Vector3(r * 0.75, 0.2, -r * 0.72), Vector3(r * 0.75, h * 0.7, -r * 0.72), Vector3(r * 0.95, h, -r * 0.9)], 0.07, rust, Kit.RUST, f, 6, 2); if v == 0: b.sweep([Vector3(0, h + 1.3, 0), Vector3(0, h + 3.6, 0)], [0.05, 0.015], dark, STEEL, f, 5, 1)
	if k.leafy > 0.0: for q in 4: var a := q * 1.7 + r; Wild.creeper(k, f * Vector3(cos(a) * (r + 0.7), h + 0.1, sin(a) * (r + 0.7)), k.rng.randf_range(0.6, 1.6), f.basis * Vector3(cos(a), 0, sin(a)), 0.45)

## The landmark: ribbons of white steel winding both ways round a mast, on top of a round machine house.
static func _lattice(k: Kit) -> void:
	var b := k.base; var white := Parts.solid("e4e2da"); var grey := Parts.solid("9ea19c"); var wall := Parts.solid("e6dcc6"); var roof := Parts.solid("b7ae9c"); var dark := Parts.solid("2a2d2d"); var glass := Parts.solid("1b2624")
	b.lathe([[-1.6, 5.5], [0.18, 5.4], [0.3, 5.25], [0.3, 4.0]], 28, Parts.solid("a89c88"), CONC); b.lathe([[0.3, 4.3], [1.5, 4.3]], 28, wall, PLASTER); b.lathe([[1.5, 4.18], [2.5, 4.18]], 28, glass, GLASS); b.lathe([[2.5, 4.3], [3.5, 4.3]], 28, wall, PLASTER); for q in 14: var a := q * TAU / 14; k.bx(b, Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO), Vector3(4.28, 1.9, 0), Vector3(0.26, 3.2, 0.3), roof, CONC, 0.05)
	b.lathe([[3.5, 4.2], [3.42, 4.9], [3.5, 5.08], [3.78, 5.08], [3.9, 4.8], [4.25, 3.3]], 28, roof, CONC); b.lathe([[4.25, 3.3], [5.2, 2.75], [6.3, 2.45], [6.3, 0.3]], 28, wall, PLASTER)
	var R := func(y: float) -> float: var t: float = (y - 6.0) / 25.0; return lerpf(2.35, 1.35, smoothstep(0.0, 0.42, t)) + 1.15 * smoothstep(0.42, 0.88, t) - 0.75 * smoothstep(0.88, 1.0, t)
	for dir: float in [1.0, -1.0]:
		for s in 3:
			var P := []; for q in 19: var y := 6.0 + q * 25.0 / 18.0; var a := s * TAU / 3 + dir * q * 0.235 + (0.0 if dir > 0 else 0.5); var r: float = R.call(y); P.append(Vector3(cos(a) * r, y, sin(a) * r))
			b.sweep(P, 0.17 if dir > 0 else 0.12, white if dir > 0 else grey, Kit.CLEAN, I, 6, 1, 0.55)
	for q in 11: # hoops, and spokes to the mast
		var y := 7.0 + q * 2.3; var r: float = R.call(y); var P := []; for i in 17: var a := i * TAU / 16; P.append(Vector3(cos(a) * r, y, sin(a) * r))
		b.sweep(P, 0.075, white, Kit.CLEAN, I, 4, 1); for i in 3: var a := i * TAU / 3 + q * 0.5; strut(b, Vector3(0, y - 0.5, 0), Vector3(cos(a) * r, y, sin(a) * r), 0.07, grey)
	b.sweep([Vector3(0, 6.0, 0), Vector3(0, 31.4, 0)], [0.24, 0.16], grey, STEEL, I, 8, 1); b.lathe([[31.0, 1.0], [30.9, 1.9], [31.05, 2.1], [31.3, 2.1], [31.3, 0.1]], 20, white, Kit.CLEAN); b.lathe([[31.3, 0.55], [32.6, 0.5], [32.9, 0.2], [33.0, 0.12], [38.0, 0.02]], 10, dark, STEEL); b.lathe([[32.0, 0.56], [32.3, 0.55]], 10, k.lit, LIT)
	for q in 3: var a := q * TAU / 3 + 0.4; strut(b, Vector3(cos(a) * 1.5, 31.3, sin(a) * 1.5), Vector3(cos(a) * 1.7, 34.0 + q * 0.6, sin(a) * 1.7), 0.06, dark)
	k.lamps.append([Vector3(0, 2.2, 5.0), 0.6]); var F := Transform3D(Basis(), Vector3(0, 0, 4.3)); k.bx(b, F, Vector3(0, 1.45, 0.08), Vector3(1.9, 2.4, 0.3), Parts.solid("8a5a3c"), Kit.RUST, 0.05); k.bx(b, F, Vector3(0, 2.76, 0.22), Vector3(2.4, 0.26, 0.6), roof, CONC, 0.05)
	if k.leafy > 0.0: for q in 7: var a := q * 0.9; Wild.creeper(k, Vector3(cos(a) * 4.98, 3.6, sin(a) * 4.98), k.rng.randf_range(0.7, 2.0), Vector3(cos(a), 0, sin(a)), 0.5)

## Twin concrete pylons tied together by three trusses; the lowest is a sniper's gallery.
static func _pylons(k: Kit) -> void:
	var b := k.base; var con := Parts.solid("b8a894"); var rust := Parts.solid("8a5a3c"); var dark := Parts.solid("2c2c2a")
	for s in [-1, 1]:
		Wild.slab(k, Wild.corners(s * 5.2 - 2.0, s * 5.2 + 2.0, -2.0, 2.0, -2.0, 17.5, 0.75, 0.75, 0.75, 0.75), con, STAIN); k.bx(b, I, Vector3(s * 5.2, -0.4, 0), Vector3(5.2, 1.8, 5.2), k.shade(con, 0.85), STAIN, 0.15); k.bx(b, I, Vector3(s * 5.2, 17.6, 0), Vector3(3.0, 0.5, 3.0), k.shade(con, 0.8), STAIN, 0.08)
		for q in 4: # buttress fins, recesses and a cable run up each face
			var t := Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3(s * 5.2, 0, 0)); var f := t * Wild.face(Vector3(-2.0, -2.0, 2.0), Vector3(2.0, -2.0, 2.0), Vector3(-1.25, 17.5, 1.25))
			for e in [-1, 1]: Models.bar(b, t * Vector3(e * 1.55, -1.0, 2.05), t * Vector3(e * 0.92, 17.2, 1.32), 0.42, 0.42, k.vary(con, 0.05), STAIN)
			for i in 5: Wild.quad(b, f, -0.62 + i * 0.05, 0.62 - i * 0.05, -0.6 + i * 0.05, 0.6 - i * 0.05, 3.2 + i * 3.1, 5.7 + i * 3.1, 0.03, k.shade(con, 0.55 if i % 2 else 0.7), Kit.PLATED if i % 2 else STAIN)
			b.sweep([f * Vector3(1.0, 0.6, 0.12), f * Vector3(0.75, 18.5, 0.10)], 0.07, rust if q % 2 else dark, STEEL, I, 6, 1); k.decal(1 if q % 2 else 3, 0, 4.6, 1.1, 1.1, f, Color(0.2, 0.18, 0.16), 0.05)
		var m := Vector3(s * 5.2, 17.8, 0); for e in 4: var o := Vector3((e % 2 - 0.5) * 0.9, 0, (e / 2 - 0.5) * 0.9); strut(b, m + o, m + o * 0.3 + Vector3.UP * 6.4, 0.09, rust) # aerial mast
		for q in 7: var y := q * 0.95; var w0 := 0.9 * (1.0 - q * 0.105); var w1 := 0.9 * (1.0 - (q + 1) * 0.105); for e in 4: var t := Transform3D(Basis(Vector3.UP, e * PI / 2), m); strut(b, Vector3(-w0 * 0.5, y, w0 * 0.5), Vector3(w1 * 0.5, y + 0.95, w1 * 0.5), 0.05, rust, STEEL, t)
		b.sweep([m + Vector3.UP * 6.2, m + Vector3.UP * 10.5], [0.07, 0.02], dark, STEEL, I, 6, 1); cube(b, I, m + Vector3(0, 6.6, 0), Vector3(0.14, 0.26, 0.14), Color(1.0, 0.16, 0.08, 1.0), LIT)
		for q in 2: var d := Transform3D(Basis(Vector3.UP, s * 1.2 + q * 2.0) * Basis(Vector3.RIGHT, PI / 2 - 0.2), Vector3(s * (6.9 - q * 0.3), 9.0 + q * 4.4, 1.0 + q * 0.4)); b.lathe([[-0.2, 0.1], [0.0, 0.6], [0.25, 1.0], [0.28, 1.0], [0.04, 0.56], [-0.1, 0.05]], 16, Parts.solid("c8c2b6"), STEEL, d); strut(b, Vector3(0, -0.6, 0), Vector3(0, 0.1, 0), 0.1, dark, STEEL, d)
	for y: float in [6.0, 11.0, 15.6]:
		cube(b, I, Vector3(0, y, 0), Vector3(8.0, 0.16, 1.7), k.shade(rust, 0.8), Kit.DECK); for s in [-1, 1]:
			for e: float in [0.0, 1.0]: cube(b, I, Vector3(0, y + e * 0.95, s * 0.84), Vector3(8.0, 0.14, 0.14), rust, STEEL)
			for q in 8: var x := q * 0.98 - 3.45; strut(b, Vector3(x - 0.45, y if q % 2 else y + 0.95, s * 0.84), Vector3(x + 0.45, y + 0.95 if q % 2 else y, s * 0.84), 0.08, rust)
			cube(b, I, Vector3(0, y - 0.7, s * 0.6), Vector3(7.8, 0.16, 0.16), rust, STEEL); for q in 6: var x := q * 1.3 - 3.25; strut(b, Vector3(x - 0.6, y - 0.7 if q % 2 else y, s * 0.6), Vector3(x + 0.6, y if q % 2 else y - 0.7, s * 0.6), 0.07, rust)
	b.sweep([Vector3(-4.0, 11.9, 0), Vector3(0, 10.9, 0.3), Vector3(4.0, 14.4, 0)], 0.04, dark, STEEL, I, 5, 5); k.lamps.append([Vector3(0, 5.2, 0), 0.9]); k.rubble(I, 5, 5.0, 0.5)

# the great stepped bunker: two halves with a tunnel between, an upper block, a ribbed dome of steel you can climb into
const CIT := [[-17.0, -2.4, -11.0, 11.0], [2.4, 17.0, -11.0, 11.0]]
static func _citadel_parts() -> Array:
	return [Wild.corners(-17, -2.4, -11, 11, -2.5, 7.0, 2.0, 0.0, 2.0, 2.0), Wild.corners(2.4, 17, -11, 11, -2.5, 7.0, 0.0, 2.0, 2.0, 2.0), Wild.corners(-2.6, 2.6, -9.9, 9.9, 4.6, 7.0, 0.0, 0.0, 0.5, 0.5), Wild.corners(-11, 11, -6.6, 6.6, 7.0, 11.6, 1.2, 1.2, 1.2, 1.2)]
static func _geo(b: Parts.Builder, col: Color, r: float, y: float, w: float) -> void: # half a geodesic ball of bars
	var P := []; var rows := [1, 5, 10, 15]; for i in rows.size(): var el := PI * 0.5 * (1.0 - i / 3.0); for q: int in range(rows[i]): var a := (q + 0.5 * (i % 2)) * TAU / float(rows[i]); P.append(Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el)))
	var seen := {}
	for i in P.size():
		var near: Array = range(P.size()); near.sort_custom(func(m: int, o: int) -> bool: return P[i].distance_squared_to(P[m]) < P[i].distance_squared_to(P[o]))
		for j: int in near.slice(1, 7): if P[i].distance_to(P[j]) < 0.72: var key := Vector2i(mini(i, j), maxi(i, j)); if not seen.has(key): seen[key] = true; strut(b, P[i] * r + Vector3.UP * y, P[j] * r + Vector3.UP * y, w, col)
static func _citadel_solid(rec: Dictionary) -> void:
	for p: Array in _citadel_parts(): Wild._hull(rec, p)
	for s in [-1, 1]: box(rec, Vector3(s * 18.4, 3.05, 1.2), Vector3(2.8, 0.5, 15.6), Vector3(0.48, 0, 0)); box(rec, Vector3(s * 16.8, 6.75, -7.6), Vector3(5.4, 0.5, 3.4)); box(rec, Vector3(s * 3.0, 2.0, 11.2), Vector3(1.0, 7.0, 1.6)); box(rec, Vector3(s * 3.0, 2.0, -11.2), Vector3(1.0, 7.0, 1.6))
	box(rec, Vector3(6.4, 7.7, -7.6), Vector3(1.6, 1.4, 1.0)); box(rec, Vector3(-6.4, 7.7, 7.6), Vector3(1.6, 1.4, 1.0)); box(rec, Vector3(0, -0.3, 0), Vector3(5.0, 0.7, 24.0)); drum(rec, Vector3(0, 11.6, 0), 1.6, 0.8)
	var b := Parts.Builder.new(); _geo(b, Color.WHITE, 5.6, 11.6, 0.16); mesh(rec, b); rec.heavy.append(Vector3(0, 12.5, 0)); rec.spots.append(Vector3(0, 0.3, 0)); rec.spots.append(Vector3(8.0, 7.3, 8.0)); rec.spots.append(Vector3(-8.0, 7.3, -8.0))
	rec.trails = [[Vector3(0, 0, 15), Vector3(0, 0.1, 9), Vector3(0, 0.1, 3), Vector3(0, 0.1, -3), Vector3(0, 0.1, -9), Vector3(0, 0, -15)]]
	for s in [-1, 1]: rec.trails.append([Vector3(s * 18.4, 0, 9.6), Vector3(s * 18.4, 3.0, 1.2), Vector3(s * 17.6, 7.0, -7.4), Vector3(s * 12.6, 7.1, -7.6), Vector3(s * 12.8, 7.1, 0), Vector3(s * 8.0, 7.1, 8.0), Vector3(0, 7.1, 8.0)])
static func _citadel(k: Kit) -> void:
	var b := k.base; var con := Parts.solid("c4b096"); var rust := Parts.solid("8a5636"); var dark := Parts.solid("26282a"); var P := _citadel_parts()
	for q in 4: Wild.slab(k, P[q], k.vary(con, 0.04) if q < 3 else k.shade(con, 0.95), STAIN)
	Wild.slab(k, Wild.corners(-15.4, 15.4, -9.4, 9.4, 6.86, 7.02), k.shade(con, 0.62), STAIN); Wild.slab(k, Wild.corners(-10.1, 10.1, -5.7, 5.7, 11.5, 11.72), k.shade(con, 0.7), STAIN)
	for side: float in [1.0, -1.0]: # the long fronts: ribs, recesses, vents, pipes, lettering
		var t := Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI), Vector3.ZERO)
		for q in 6: var x: float = [-15.0, -11.4, -7.4, 7.4, 11.4, 15.0][q]; Models.bar(b, t * Vector3(x, -1.6, 11.0), t * Vector3(x * 0.95, 7.5, 9.0), 1.0, 1.1, k.vary(con, 0.06), STAIN, 0.8, 0.8)
		for e: Array in [[-13.2, 2.5], [-9.4, 2.5], [9.4, 2.5], [13.2, 2.5]]:
			var f := t * Wild.face(Vector3(e[0] - 1, -2.5, 11), Vector3(e[0] + 1, -2.5, 11), Vector3(e[0] - 1, 7, 9)); Wild.quad(b, f, -1.2, 1.2, -1.2, 1.2, 4.0, 8.2, 0.04, k.shade(con, 0.6), STAIN); Wild.quad(b, f, -0.9, 0.9, -0.9, 0.9, 6.6, 7.8, 0.07, dark, Kit.PLATED); for i in 5: cube(k.det, f, Vector3(0, 4.5 + i * 0.36, 0.09), Vector3(1.9, 0.09, 0.12), rust, STEEL)
			b.sweep([f * Vector3(1.5, 2.4, 0.2), f * Vector3(1.5, 9.4, 0.2)], 0.12, rust, Kit.RUST, I, 7, 1); k.decal(0 if e[0] > 0 else 2, 0, 5.4, 1.5, 1.5, f, Color(0.18, 0.15, 0.13), 0.06)
		for q in 5: var x := q * 4.2 - 8.4; var f := t * Wild.face(Vector3(x - 1, 7.0, 6.6), Vector3(x + 1, 7.0, 6.6), Vector3(x - 1, 11.6, 5.4)); Wild.quad(b, f, -1.35, 1.35, -1.25, 1.25, 1.5, 3.4, 0.04, dark, GLASS); for i in 4: cube(b, f, Vector3(i * 0.86 - 1.29, 2.45, 0.08), Vector3(0.10, 2.0, 0.12), rust, STEEL); cube(b, f, Vector3(0, 3.55, 0.2), Vector3(3.0, 0.2, 0.5), con, STAIN)
		for s in [-1, 1]: k.bx(b, t, Vector3(s * 3.0, 2.0, 11.2), Vector3(1.0, 7.0, 1.6), k.vary(con, 0.05), STAIN, 0.1); cube(b, t, Vector3(s * 2.46, 2.1, 11.3), Vector3(0.12, 4.4, 1.0), rust, Kit.RUST); k.flood(t, Vector3(s * 3.0, 5.7, 12.0), PI, 0.8)
		k.bx(b, t, Vector3(0, 5.2, 11.1), Vector3(7.0, 1.1, 1.9), k.vary(con, 0.05), STAIN, 0.1); cube(b, t, Vector3(0, 4.58, 11.4), Vector3(4.0, 0.06, 0.2), k.lit, LIT); k.decal(1, 0, 5.2, 1.0, 1.0, t, Color(0.16, 0.14, 0.12), 12.08); for q in 6: k.decal(8, q * 0.75 - 1.9, 4.72, 0.8, 0.5, t, Color.WHITE, 12.07)
	for s in [-1, 1]:
		var deck := k.shade(con, 0.85); k.bx(b, I, Vector3(s * 18.4, 3.05, 1.2), Vector3(2.8, 0.5, 15.6), deck, STAIN, 0.05, Vector3(0.48, 0, 0)); k.bx(b, I, Vector3(s * 16.8, 6.75, -7.6), Vector3(5.4, 0.5, 3.4), deck, STAIN, 0.06); for q in 18: cube(k.det, Transform3D(Basis(Vector3.RIGHT, 0.48), Vector3(s * 18.4, 3.05, 1.2)), Vector3(0, 0.27, q * 0.84 - 7.2), Vector3(2.4, 0.05, 0.1), rust, STEEL)
		for q in 5:
			cube(b, I, Vector3(s * 2.36, 3.6, q * 4.0 - 8.0), Vector3(0.12, 0.2, 1.4), k.lit, LIT)
			if q % 2 == (s + 1) / 2: k.lamps.append([Vector3(s * 1.6, 3.8, q * 4.0 - 8.0), 0.9])
			if q < 4: k.bx(b, I, Vector3(s * 2.25, 2.0, q * 4.0 - 6.0), Vector3(0.34, 5.2, 0.4), rust, Kit.RUST, 0.05)
		b.sweep([Vector3(s * 2.2, 1.2, -10), Vector3(s * 2.2, 1.2, 10)], 0.13, rust, STEEL, I, 8, 1); b.sweep([Vector3(s * 9.0, 11.6, 3.8), Vector3(s * 9.0, 16.5, 3.8)], [0.07, 0.02], dark, STEEL, I, 6, 1); k.bx(b, I, Vector3(s * 8.0, 12.1, -2.0), Vector3(2.0, 1.0, 2.6), Parts.solid("8a8a7a"), Kit.PLATED, 0.06)
	cube(b, I, Vector3(0, -0.3, 0), Vector3(4.9, 0.7, 24.0), k.shade(con, 0.6), Kit.FLOOR); k.bx(b, I, Vector3(6.4, 7.7, -7.6), Vector3(1.6, 1.4, 1.0), k.main, STEEL, 0.05); k.bx(b, I, Vector3(-6.4, 7.7, 7.6), Vector3(1.6, 1.4, 1.0), k.main, STEEL, 0.05); b.lathe([[11.6, 1.7], [12.3, 1.6], [12.4, 1.45], [12.4, 0.02]], 20, dark, STEEL); b.lathe([[12.41, 1.2], [12.41, 0.02]], 20, k.lit, LIT)
	b.lathe([[11.6, 6.0], [12.0, 5.95], [12.0, 5.4], [11.6, 5.35]], 30, k.shade(con, 0.9), STAIN); _geo(b, Parts.solid("a8a69e"), 5.6, 11.6, 0.16); k.lamps.append([Vector3(0, 13.4, 0), 1.2]); k.rubble(I, 9, 15.0, 0.8)

# ---------------------------------------------------------------- where it goes

static func mat_for(a: Arena, part: String) -> Material: return a._build_mat("") if part in ["base", "det"] else (a._decal_mat() if part == "dec" else a._leaf_mat(true, "20300f", a.cfg.get("ivy", "e8f0d8"), 0.05, 90.0))

## Many copies of one small design. xs: [transform to draw it with, transform for its solid parts].
static func lot(a: Arena, what: String, variant: int, xs: Array, reach: float, shadow := true) -> void:
	if xs.is_empty(): return
	var d := a._design(what, variant, ""); var T := xs.map(func(x: Array) -> Transform3D: return x[0]); var mat := mat_for(a, "base")
	a._later(a, func() -> Array[Node]:
		a._drawn(d)
		if not d.has("lod"): d.lod = d.kit.base.done_far(d.kit.far, 0.075) if d.kit.far.v.size() else (d.kit.base.done() if what == "slabs" else d.kit.base.done_lod()) # thinned out by machine, a wall comes apart: walls bring their own far version
		var out := a._many(d.lod, mat, T, reach, shadow); if d.det: out.append_array(a._many(d.det, mat, T, 38.0))
		return out)
	for x: Array in xs: for s: Array in d.boxes: a._hit(s[0], x[1] * s[1])

static func trail(a: Arena, f: Transform3D, d: Dictionary) -> void:
	if a.land == null: return # out in the belt there are no footpaths
	for t: Array in d.get("trails", []): var w := PackedVector3Array(); for q: Vector3 in t: w.append(f * q); if w.size() == t.size(): a.land.trails.append(w)

## Nobody starts, and nothing grows, inside the foot of something that reaches out beyond its own site.
static func _feet(a: Arena, what: String, bearing: float, at: Vector3) -> void:
	var T := []
	if what.begins_with("tendril"): T = Relic._tendril_tubes(what)
	elif what.begins_with("root"): T = Relic._root_tubes(what)
	elif what.begins_with("fin_"): T = Relic._fin_feet(float(Relic.num(what, 1, 40)))
	for e: Array in T:
		for i: int in e[0].size():
			var w: Vector3 = Basis(Vector3.UP, deg_to_rad(bearing)) * (e[0][i] as Vector3) + at; var y := a.height(w.x, w.z)
			if w.y < y + 2.8 and w.y > y - 4.0: a._taken.append([Vector3(w.x, y, w.z), float(e[1][i]) + 1.4])

static func lay_out(a: Arena) -> void:
	var L := a.land; var p := L.p; var wet: float = a.cfg.get("water", -0.6); var sun := a.sky_dir(0.0, 0.0)
	for s: Array in p.sites:
		var at := Vector3(s[1], s[5], s[2]); a._taken.append([at, float(s[4]) - 0.5]); a._structure(s[0], Transform3D(Basis(Vector3.UP, deg_to_rad(s[3])), at), "", 1); _feet(a, s[0], s[3], at)
	for q: Array in p.bridges:
		var A := Vector3(q[1], q[5], q[2]); var B := Vector3(q[3], q[5], q[4]); var N: int = q[0]; var x := (B - A).normalized(); var what := "%s_%d_%d_%d" % [p.get("bridge", "aqueduct"), N, roundi(((B - A).length() - 6.0) / N * 10.0), roundi((float(q[5]) - wet) * 10.0)]
		if what.begins_with("slim"): what = "slim_%d" % roundi((A.distance_to(B) + 2.0) * 10.0)
		a._structure(what, Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), (A + B) * 0.5), "", 1); for k in N + 1: a._taken.append([Vector3(lerpf(A.x, B.x, k / float(N)), wet, lerpf(A.z, B.z, k / float(N))), 2.6])
	for q: Array in p.get("trusses", []): # footbridges: [x0, z0, x1, z1, height at one end, at the other]
		var A := Vector3(q[0], q[4], q[1]); var B := Vector3(q[2], q[5], q[3]); var x := (B - A).normalized(); var z := x.cross(Vector3.UP).normalized(); a._structure("%s_%d" % [q[6] if q.size() > 6 else "truss", roundi((B - A).length() * 10.0)], Transform3D(Basis(x, z.cross(x), z), (A + B) * 0.5), "", 1); a._taken.append([A, 2.0]); a._taken.append([B, 2.0])
	for q: Array in p.get("props", []): # [design, x, z, bearing, height or nothing for the ground there]
		var at := Vector3(q[1], q[4] if q.size() > 4 else a.height(q[1], q[2]) - 0.3, q[2]); a._structure(q[0], Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), at), "", 1)
		_feet(a, q[0], q[3], at)
	_walls(a); _terraces(a); _slabs(a); _poles(a); _pipes(a, sun)
	for q: Array in p.get("rows", []): # solar panels in rows across the slope, all leaning the same way, with gaps to run through
		var A := Vector3(q[0], 0, q[1]); var B := Vector3(q[2], 0, q[3]); var n := int(A.distance_to(B) / 4.1); var xs := []; var yaw := atan2(sun.x, sun.z)
		if absf((B - A).normalized().dot(sun)) > 0.6: yaw += PI / 2 if absf(sun.x) < absf(sun.z) else -PI / 2 # rows that point at the sun turn aside instead
		for i in n:
			if i % (int(q[4]) + 1) == int(q[4]): continue
			var at := A.lerp(B, (i + 0.5) / n); at.y = a.height(at.x, at.z); if L.worn(at.x, at.z) > 0.05 or not a._free(at, 2.0): continue
			xs.append([Transform3D(Basis(Vector3.UP, yaw), at), Transform3D(Basis(Vector3.UP, yaw), at)]); a._taken.append([at, 1.9])
		lot(a, "solar", 0, xs, 230.0)
	for q: Array in p.get("far", []): # [design, x, z, bearing, height, scale]
		var d := a._design(q[0], 0, ""); a._show_design(d, Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])).scaled(Vector3.ONE * float(q[5])), Vector3(q[1], q[4], q[2])), "", true)

## Runs of wall modules along a line, following the ground.
static func _run(a: Arena, P: PackedVector3Array, ends := true) -> Array: # [drawn, solid] every three metres
	var o := []; var i := 0
	while i + 3 < P.size() + (1 if ends else 0):
		var j := mini(i + 3, P.size() - 1); var A := P[i]; var B := P[j]; A.y = a.height(A.x, A.z); B.y = a.height(B.x, B.z); var d := B - A; i += 3
		if d.length() < 1.2: continue
		var c := (A + B) * 0.5; if a.land.worn(c.x, c.z) > 0.25 or a.land.worn(A.x, A.z) > 0.55 or a.land.worn(B.x, B.z) > 0.55 or absf(d.y) > 2.2: continue
		var x := d / 3.0; var z := Vector3(d.x, 0, d.z).normalized().cross(Vector3.UP); o.append([Transform3D(Basis(x, Vector3.UP, z), c), Transform3D(Basis(d.normalized(), z.cross(d.normalized()), z), c)])
	return o

static func _walls(a: Arena) -> void:
	var piles := {}
	for w: Array in a.land.p.walls:
		var what := "wall11" if w[0] < 1.3 else "wall16"
		for x: Array in _run(a, a.land.line(w.slice(1))):
			var c: Vector3 = x[0].origin; if not a._free(c, 1.0): continue
			piles.get_or_add(what + "/%d" % (a.rng.randi() % 3), []).append(x); a._taken.append([c, 1.5])
	for k: String in piles: lot(a, k.get_slice("/", 0), int(k.get_slice("/", 1)), piles[k], 160.0)

## A retaining wall along the foot of every terrace, and rows of something green on the lower ones.
static func _terraces(a: Arena) -> void:
	var L := a.land; var p := L.p; if not p.shapes.has("terrace"): return
	var piles := [[], [], []]; var z0 := -1e9; var z1 := 1e9
	for i in p.east.size(): if p.east[i][1] == "terrace": z0 = float(p.east[i][0]) + 12.0; z1 = float(p.east[i + 1][0]) - 12.0
	for e: Array in p.shapes.terrace:
		var line := PackedVector3Array(); var z := z0
		while z < z1: # walk down the valley, looking for the step at each point
			var c := L.river(z); var x := c.x + c.y + float(e[0]) - 6.0; var best := INF; var x0 := 0.0
			for k in 26: var xx := x + k * 0.5; var lo := a.height(xx, z); var hi := a.height(xx + 1.8, z); var miss := absf(hi - lo - 1.7); if hi - lo > 1.1 and miss < best: best = miss; x0 = xx
			if best < 0.6: line.append(Vector3(x0 + 0.25, 0, z))
			elif line.size(): for w: Array in _run(a, line): piles[a.rng.randi() % 3].append(w)
			if best >= 0.6: line = PackedVector3Array()
			z += 1.0
		for w: Array in _run(a, line): piles[a.rng.randi() % 3].append(w)
	for v in 3:
		for w: Array in piles[v]: for t in 2: var f: Transform3D = w[t]; var out := f.basis.z.normalized(); if out.x > 0.0: f.basis.z = -f.basis.z; f.basis.x = -f.basis.x; w[t] = f # face down the slope
		lot(a, "bank", v, piles[v], 170.0, false)

static func _slabs(a: Arena) -> void:
	if a.cfg.id == "vesper": return
	var piles := [[], [], [], []]; var last := Vector3.INF
	for r: Array in a.land.p.roads:
		var P := a.land.line(r.slice(1)); var i := 3
		while i < P.size() - 3:
			var c := P[i]; c.y = a.height(c.x, c.z); var d := P[i + 1] - P[i - 1]; d.y = a.height(P[i + 1].x, P[i + 1].z) - a.height(P[i - 1].x, P[i - 1].z); var side := Vector3.UP.cross(d).normalized(); var f := d.normalized(); i += a.rng.randi_range(2, 6)
			if c.distance_to(last) < 2.0 or not a._free(c, 1.0): continue
			var yaw := a.rng.randf_range(-0.22, 0.22); var up := f.cross(side); var x := Transform3D(Basis(side, up, side.cross(up)) * Basis(Vector3.UP, yaw + (PI if a.rng.randf() < 0.5 else 0.0)), c + side * a.rng.randf_range(-0.5, 0.5)); piles[a.rng.randi() % 4].append([x.scaled_local(Vector3(float(r[0]) / 2.4, 1.0, 1.0)), x]); last = c
	for v in 4: lot(a, "slabs", v, piles[v], 75.0, false)

static func _poles(a: Arena) -> void:
	var P: Array = a.land.p.poles; var at := []; var piles := [[], []]
	for q: Array in P: at.append(Vector3(q[0], a.height(q[0], q[1]), q[1]))
	var F := []
	for i in at.size(): var d: Vector3 = at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]; var f := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.BACK, a.rng.randf_range(-0.03, 0.03)), at[i]); F.append(f); piles[int(i % 3 == 1)].append([f, f]); a._taken.append([at[i], 0.8])
	for v in 2: lot(a, "pole_%d" % v, 0, piles[v], 170.0)
	var b := Parts.Builder.new(); var dark := Parts.solid("17191a") # cables: three to a span, sagging
	for i in F.size() - 1:
		for o: Vector3 in [Vector3(-1.05, 7.02, 0.13), Vector3(0, 7.6, 0), Vector3(1.05, 7.02, 0.13)]:
			var A: Vector3 = F[i] * o; var B: Vector3 = F[i + 1] * o; var sag := A.distance_to(B) * 0.045; var w := []; for q in 9: var t := q / 8.0; w.append(A.lerp(B, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t))
			b.sweep(w, 0.022, dark, STEEL, I, 3, 1)
	_mesh(a, b, 130.0, false)

static func _mesh(a: Arena, b: Parts.Builder, reach: float, shadow := true) -> void:
	if b.v.is_empty(): return
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = a._build_mat(""); m.visibility_range_end = reach; m.visibility_range_end_margin = 2.0; if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a._solid.add_child(m)

## Rusty mains on concrete feet: flanges, valves, and an elbow into the ground at each end.
static func _pipes(a: Arena, _sun: Vector3) -> void:
	for e: Array in a.land.p.pipes:
		var r: float = e[0]; var P := a.land.line(e.slice(1), 3.0); var b := Parts.Builder.new(); var k := Kit.new(a.cfg, 7); var rust := Parts.solid("a87456"); var pale := Parts.solid("9a948a"); var W := []
		for q in P.size(): W.append(Vector3(P[q].x, a.height(P[q].x, P[q].z) + 0.42 + r, P[q].z))
		for q in range(1, W.size() - 1): W[q].y = maxf(W[q].y, (W[q - 1].y + W[q + 1].y) * 0.5 - 0.3)
		if W.size() < 3: continue
		var d0: Vector3 = (W[0] - W[1]).normalized(); var d1: Vector3 = (W[-1] - W[-2]).normalized(); var full := [W[0] + d0 * 0.5 - Vector3.UP * 1.6, W[0] + d0 * 0.45 - Vector3.UP * 0.4] + W + [W[-1] + d1 * 0.45 - Vector3.UP * 0.4, W[-1] + d1 * 0.5 - Vector3.UP * 1.6]
		b.sweep(full, r, rust, Kit.RUST, I, 10, 2)
		for q in W.size():
			var d: Vector3 = (W[mini(q + 1, W.size() - 1)] - W[maxi(q - 1, 0)]).normalized(); var side := d.cross(Vector3.UP).normalized(); var f := Transform3D(Basis(side, d, side.cross(d)), W[q]); b.lathe([[-0.10, r], [-0.10, r * 1.42], [-0.02, r * 1.42], [-0.02, r * 1.3], [0.02, r * 1.3], [0.02, r * 1.42], [0.10, r * 1.42], [0.10, r]], 12, Parts.solid("7a5644"), STEEL, f)
			var up := Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), W[q] - Vector3.UP * (r + 0.42)); if q % 2 == 0: k.bx(b, up, Vector3(0, 0.05, 0.45), Vector3(r * 2.6, 0.80, 0.34), pale, CONC, 0.04)
			if q % 5 == 2: b.lathe([[r * 0.8, r * 0.5], [r * 1.9, r * 0.5], [r * 1.9, r * 0.7], [r * 2.1, r * 0.7], [r * 2.1, 0.02]], 10, Parts.solid("5a5a52"), STEEL, Transform3D(Basis(), W[q])); wheel(b, Transform3D(Basis(Vector3.RIGHT, -PI / 2), W[q] + Vector3.UP * r * 3.0), r * 1.1, r * 0.95)
			if q: var A: Vector3 = W[q - 1]; var x: Vector3 = (W[q] - A).normalized(); var z := x.cross(Vector3.UP).normalized(); var s := BoxShape3D.new(); s.size = Vector3(A.distance_to(W[q]), r * 2.0 + 0.45, r * 2.0); a._hit(s, Transform3D(Basis(x, z.cross(x), z), (A + W[q]) * 0.5 - Vector3.UP * 0.22), false); a._taken.append([(A + W[q]) * 0.5 - Vector3.UP * (r + 0.42), 1.3])
		_mesh(a, b, 120.0)
