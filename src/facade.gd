class_name Facade
## What the streets City lays out are made of: walls with rooms behind the windows, shop fronts, walkways, stairs, roofs and what stands on
## them. Walls are 4 m wide and a storey high, stand on z = 0 and face +z; floors are centred on their cell.

const G := Vector2(28, 0.0); const ON := Vector2(29, 0.0); const FAR := Vector2(30, 0.0)
const STEEL := Kit.STEEL; const CLEAN := Kit.CLEAN; const DECK := Kit.DECK; const CONC := Kit.CONC; const FLOOR := Kit.FLOOR; const RUST := Kit.RUST; const IRON := Kit.IRON
const I := Transform3D.IDENTITY
const PALE := Vector2(31, 0.0); const DUST := Vector2(32, 0.0)
const T := 4.5; const SOLAR := "10203c"

static func has(what: String) -> bool: return what.begins_with("city_")
static func lamp(hex: String, e := 1.0) -> Color: return Parts.glow(hex, e)
static func off(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, a)

# ---------------------------------------------------------------- what you bump into, besides the blocks and floors City makes itself

static func solid(rec: Dictionary, what: String, v: int) -> void:
	match what: # what hangs overhead without being solid
		"city_door", "city_sill": Built.veil(rec, Vector3(0, (3.3 + T) * 0.5, 0.14), Vector3(4.0, T - 3.3, 0.44))
		"city_lid", "city_deck": Built.veil(rec, Vector3(0, -0.31, 0), Vector3(4.0, 0.62, 4.0))
	if Plant.solid(rec, what, v) or Citadel.solid(rec, what, v): return
	match what:
		"city_rail": Built.box(rec, Vector3(0, 0.52, -0.08), Vector3(4.0, 1.04, 0.12))
		"city_parapet": Built.box(rec, Vector3(0, 0.55, -0.22), Vector3(4.0, 1.1, 0.44))
		"city_tower": Built.drum(rec, Vector3.ZERO, 3.15, 13.2); Built.drum(rec, Vector3(0, 13.0, 0), 4.1, 0.5); Built.cone(rec, Vector3.ZERO, [[13.4, 3.3], [15.0, 2.6], [16.2, 0.4]])
		"city_dome": Built.cone(rec, Vector3.ZERO, [[0.0, 2.7], [1.2, 2.55], [2.2, 1.8], [2.9, 0.4]])
		"city_turret": Built.drum(rec, Vector3.ZERO, 0.95, 3.2); Built.drum(rec, Vector3(0, 3.1, 0), 1.5, 0.18); Built.cone(rec, Vector3.ZERO, [[3.2, 1.0], [4.0, 0.8], [4.4, 0.1]])
		"city_jars": Built.drum(rec, Vector3(-0.3, 0, 0), 0.55, 1.1); Built.drum(rec, Vector3(0.7, 0, 0.3), 0.42, 0.8)
		"city_ledge": Built.box(rec, Vector3(0, -0.15, 0.875), Vector3(3.96, 0.30, 1.75))
		"city_silo": Built.drum(rec, Vector3.ZERO, 4.55, 14.0); Built.drum(rec, Vector3(0, 13.7, 0), 5.5, 0.6); Built.cone(rec, Vector3.ZERO, [[14.3, 4.5], [16.2, 3.4], [17.4, 0.5]])
		"city_wall": Built.box(rec, Vector3(0, 0.55, 0), Vector3([3.9, 2.6][v], 1.1, 0.50))
		"city_spoil": Built.cone(rec, Vector3.ZERO, [[0.0, 2.9], [0.8, 1.9], [1.5, 0.9], [1.8, 0.2]])
		"city_curb": Built.box(rec, Vector3(0, 0.16, -0.14), Vector3(4.0, 0.36, 0.28))
		"city_door": for s in [-1, 1]: Built.box(rec, Vector3(s * 1.72, 1.65, 0.14), Vector3(0.56, 3.3, 0.28))
		"city_sill": Built.box(rec, Vector3(0, 0.42, 0.14), Vector3(4.0, 0.84, 0.28)); for s in [-1, 1]: Built.box(rec, Vector3(s * 1.82, 2.0, 0.14), Vector3(0.36, 2.6, 0.28))
		"city_stair":
			Built.box(rec, Vector3(0, T * 0.5 - 0.20, 4.0), Vector3(3.3, 0.40, 9.18), Vector3(-atan2(T, 8.0), 0, 0))
			for s in [-1, 1]: Built.box(rec, Vector3(s * 1.70, T * 0.5 + 0.35, 4.0), Vector3(0.10, 1.35, 9.18), Vector3(-atan2(T, 8.0), 0, 0))
		"city_crates":
			for e: Array in CRATES[v]: Built.box(rec, e[0] + Vector3.UP * float(e[1].y) * 0.5, e[1], Vector3(0, e[2], 0))
		"city_kiosk": Built.box(rec, Vector3(0, 1.25, -0.5), Vector3(2.6, 2.5, 1.4)); Built.box(rec, Vector3(0, 0.5, 0.45), Vector3(2.6, 1.0, 0.5)); Built.box(rec, Vector3(0, 2.62, 0.1), Vector3(3.2, 0.14, 2.8))
		"city_tub": Built.box(rec, Vector3(0, 0.30, 0), Vector3(1.7, 0.60, 1.7)); Wild._cyl(rec, Vector3(0, 1.8, 0), 0.14, 2.6)
		"city_bin": Built.box(rec, Vector3(0, 0.62, -0.9), Vector3(1.9, 1.24, 1.1))
		"city_tank": Built.drum(rec, Vector3(0, 1.0, 0), 1.25, 2.4); Built.cone(rec, Vector3.ZERO, [[3.4, 1.3], [3.9, 0.2]]); Built.box(rec, Vector3(0, 0.5, 0), Vector3(1.7, 1.0, 1.7))
		"city_solar": Built.box(rec, Vector3(0, 0.95, 0), Vector3(3.5, 0.10, 2.1), Vector3(0.42, 0, 0)); Built.box(rec, Vector3(0, 0.45, -0.2), Vector3(3.0, 0.9, 0.3))
		"city_vent": Built.box(rec, Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 1.6))
		"city_hut": Built.box(rec, Vector3(0, 1.35, 0), Vector3(2.6, 2.7, 2.4))

const FLUSH := ["city_in", "city_shop", "city_flat", "city_road", "city_tile", "city_roof", "city_lid", "city_dirt", "city_hewn0", "city_hewn1", "city_hewn2", "city_hewn3"] # these cast no shadow of their own: City has plain boxes for that
const WIDE := {"tower": 3.2, "dome": 2.7, "turret": 1.0, "silo": 4.6, "spoil": 2.4, "pod": 2.2, "husks": 2.3, "basin": 1.9, "gill": 1.6, "eggs": 1.3, "ladle": 1.2, "ingots": 1.2, "m_fin": 1.7} # things too big to stand in the middle of a cell
const CRATES := [[[Vector3(-0.55, 0, 0), Vector3(1.3, 1.2, 1.3), 0.12], [Vector3(0.85, 0, 0.25), Vector3(1.1, 0.95, 1.1), -0.35], [Vector3(-0.40, 1.2, 0.05), Vector3(1.05, 0.9, 1.05), 0.42]],
	[[Vector3(0, 0, 0), Vector3(2.4, 1.15, 1.1), 0.06], [Vector3(0.5, 1.15, 0), Vector3(1.0, 0.8, 0.9), -0.2]]]

# ---------------------------------------------------------------- tools

## A wall with square openings cut in it: [x0, x1, y0, y1, arched]. Their sides go `deep` metres in.
static func wall(k: Kit, holes: Array, col: Color, m: Vector2, deep := 0.24, y0 := 0.0, y1 := T, x0 := -2.0, x1 := 2.0) -> void:
	var b := k.base; var xs := [x0, x1]; var ys := [y0, y1]
	for h: Array in holes:
		for q: float in [h[0], h[1]]: if not xs.has(q): xs.append(q)
		for q: float in [h[2], h[3]]: if not ys.has(q): ys.append(q)
	xs.sort(); ys.sort(); var F := Vector3.BACK * 9.0
	for j in ys.size() - 1:
		var run := NAN
		for i in xs.size():
			var solid_ := false
			if i < xs.size() - 1:
				var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5); solid_ = true
				for h: Array in holes: if c.x > h[0] and c.x < h[1] and c.y > h[2] and c.y < h[3]: solid_ = false
			if solid_ and is_nan(run): run = xs[i]
			elif not solid_ and not is_nan(run):
				Built.quad(b, Vector3(run, ys[j], 0), Vector3(xs[i], ys[j], 0), Vector3(xs[i], ys[j + 1], 0), Vector3(run, ys[j + 1], 0), Vector3(0, 0, -1.0), col, m); run = NAN
	if deep <= 0.0: return
	var dark := k.shade(col, 0.72)
	for h: Array in holes:
		var a := Vector3(h[0], h[2], 0); var d := Vector3(h[1], h[3], 0); var back := Vector3(0, 0, -deep); var mid := (a + d) * 0.5
		var arch: float = (h[1] - h[0]) * 0.5 if h.size() > 4 and h[4] else 0.0; var spring: float = h[3] - arch
		for sx: float in [h[0], h[1]]: Built.quad(b, Vector3(sx, h[2], 0), Vector3(sx, spring, 0), Vector3(sx, spring, -deep), Vector3(sx, h[2], -deep), Vector3(sx * 2.0 - mid.x, mid.y, 0), dark, m)
		var y_: float = a.y - (0.006 if h[2] <= y0 else 0.0); Built.quad(b, Vector3(a.x, y_, 0), Vector3(d.x, y_, 0), Vector3(d.x, y_, -deep), Vector3(a.x, y_, -deep), Vector3(mid.x, a.y - 1.0, 0), k.shade(col, 0.9), m) # a doorway's lies just under the floor
		if arch <= 0.0: Built.quad(b, Vector3(a.x, d.y, 0), d, d + back, Vector3(a.x, d.y, 0) + back, Vector3(mid.x, d.y + 1.0, 0), k.shade(col, 0.55), m); continue
		var last := Vector3(h[1], spring, 0)
		for q in 9: # the round head: spandrels and the curved soffit
			var an := PI * q / 8.0; var p := Vector3(mid.x + cos(an) * arch, spring + sin(an) * arch, 0)
			if q > 0:
				var corner := Vector3(h[1] if q < 5 else h[0], h[3], 0); b.tri(last, p, corner, Vector3(0, 0, -1), I, col, m); Built.quad(b, last, p, p + back, last + back, (last + p) - Vector3(mid.x, spring, 0), dark, m)
			last = p

## Glass with a room behind it, set back in its opening, in a frame with bars. nx, ny: panes across and up.
static func pane(k: Kit, x0: float, x1: float, y0: float, y1: float, on := 0.4, nx := 1, ny := 1, tone := "ff8ad0", z := -0.18, frame := 0.07) -> void:
	var c := off(Parts.solid(tone), on); var b := k.base; var m := Vector2(28, k.rng.randf())
	for q: Vector2 in [Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y0), Vector2(x0, y0), Vector2(x0, y1), Vector2(x1, y1)]: b.v.append(Vector3(q.x, q.y, z)); b.n.append(Vector3.BACK); b.c.append(c); b.uv.append(m); b.uv2.append(Vector2(q.x + 2.0, q.y))
	var t := k.shade(k.trim, 0.8); var w := x1 - x0; var h := y1 - y0
	for i in nx + 1: Built.cube(b, I, Vector3(lerpf(x0, x1, i / float(nx)), y0 + h * 0.5, z + 0.03), Vector3(frame if i % nx else frame * 1.6, h, 0.08), t, STEEL)
	for j in ny + 1: Built.cube(b, I, Vector3(x0 + w * 0.5, lerpf(y0, y1, j / float(ny)), z + 0.03), Vector3(w, frame if j % ny else frame * 1.6, 0.075), t, STEEL)

static func bar(k: Kit, at: Vector3, s: Vector3, c: Color, m := STEEL, bev := 0.02, rot := Vector3.ZERO, b: Parts.Builder = null) -> void:
	if bev <= 0.0: Built.cube(b if b else k.base, I, at, s, c, m, rot)
	else: k.bx(b if b else k.base, I, at, s, c, m, bev, rot)
static func tube(k: Kit, pts: Array, r: Variant, c: Color, m := STEEL, segs := 8, sub := 2, b: Parts.Builder = null) -> void: (b if b else k.base).sweep(pts, r, c, m, I, segs, sub)

## Leaves out of a box or over an edge.
static func green(k: Kit, x: float, y: float, z: float, w: float, hang := 0.5) -> void:
	if k.barren: return
	for q in int(w / 0.28) + 1:
		var s := k.rng.randf_range(0.42, 0.85); var p := Vector3(x + k.rng.randf_range(-0.5, 0.5) * w, y + s * 0.38, z + k.rng.randf_range(-0.10, 0.12))
		k.grow([2, 7, 9, 6, 10][q % 5], p, s, s, Basis(Vector3.UP, k.rng.randf_range(-0.9, 0.9)) * Basis(Vector3.RIGHT, k.rng.randf_range(-0.1, 0.5)), k.rng.randf_range(0.5, 0.85))
	if hang > 0.0: for q in int(w / 0.6) + 1: k.strand(Vector3(x + k.rng.randf_range(-0.5, 0.5) * w, y + 0.06, z + 0.16 + k.rng.randf() * 0.05), k.rng.randf_range(0.5, 0.9), hang * k.rng.randf_range(0.6, 1.5), Basis(Vector3.UP, k.rng.randf_range(-0.4, 0.4)), k.rng.randf_range(0.6, 0.9))
static func planter(k: Kit, x: float, y: float, z: float, w: float, hang := 0.6) -> void:
	if k.barren: return
	bar(k, Vector3(x, y - 0.16, z), Vector3(w, 0.34, 0.32), k.vary(k.extra), STEEL, 0.03); bar(k, Vector3(x, y - 0.008, z), Vector3(w - 0.06, 0.06, 0.26), Parts.solid("2a1e14"), Kit.EARTH, 0.0)
	if z > 0.17: for s: float in [-1.0, 1.0]: # what it hangs from
		bar(k, Vector3(x + s * w * 0.36, y - 0.345, z * 0.5 + 0.04), Vector3(0.05, 0.045, z + 0.14), k.trim, STEEL, 0.0); bar(k, Vector3(x + s * w * 0.36, y - 0.40, 0.02), Vector3(0.05, 0.34, 0.05), k.trim, STEEL, 0.0); Built.strut(k.base, Vector3(x + s * w * 0.36, y - 0.55, 0.02), Vector3(x + s * w * 0.36, y - 0.35, z + 0.02), 0.03, k.trim)
	green(k, x, y, z, w - 0.2, hang)

static func cooler(k: Kit, x: float, y: float, z := 0.0) -> void: # the box that hums under every window
	var c := k.vary(Parts.solid("a9aca6"), 0.1); bar(k, Vector3(x, y, z + 0.20), Vector3(0.92, 0.66, 0.36), c, CLEAN, 0.03); var f := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x - 0.12, y, z + 0.385)); k.base.loft([[0.0, 0.25, 0.25, 0.1], [0.012, 0.25, 0.25, 0.1]], Parts.solid("16181a"), STEEL, f)
	for q in 4: bar(k, Vector3(x - 0.12, y - 0.21 + q * 0.14, z + 0.40), Vector3(0.50, 0.018, 0.012), c, CLEAN, 0.0, Vector3.ZERO, k.det)
	for q in 5: bar(k, Vector3(x + 0.33, y - 0.20 + q * 0.10, z + 0.385), Vector3(0.16, 0.03, 0.02), k.trim, STEEL, 0.0, Vector3.ZERO, k.det)
	for s in [-1, 1]: bar(k, Vector3(x + s * 0.34, y - 0.38, z + 0.18), Vector3(0.04, 0.10, 0.36), k.trim)
	tube(k, [Vector3(x + 0.40, y - 0.3, z + 0.1), Vector3(x + 0.46, y - 0.55, z + 0.07), Vector3(x + 0.46, y - 1.6, z + 0.05)], 0.022, k.trim, STEEL, 5, 2, k.det)

static func awning(k: Kit, x: float, y: float, w: float, out_: float, how: int, c: Color) -> void: # 0 cloth in stripes, 1 solar glass
	var drop := out_ * 0.38; var n := maxi(2, int(w / 0.42)); var tilt := atan2(drop, out_); var L := Vector2(out_, drop).length()
	if how == 1:
		bar(k, Vector3(x, y - drop * 0.5, out_ * 0.5), Vector3(w, 0.05, L), Parts.solid(SOLAR), Vector2(11, 0.2), 0.0, Vector3(tilt, 0, 0)); for s in [-1, 0, 1]: bar(k, Vector3(x + s * w * 0.5, y - drop * 0.5 - 0.02, out_ * 0.5), Vector3(0.05, 0.09, L), k.trim, STEEL, 0.0, Vector3(tilt, 0, 0))
	else:
		for q in n: bar(k, Vector3(x + ((q + 0.5) / n - 0.5) * w, y - drop * 0.5, out_ * 0.5), Vector3(w / n, 0.025, L), c if q % 2 else Parts.solid("c9c2b0"), Vector2(22, 0.0), 0.0, Vector3(tilt, 0, 0)); bar(k, Vector3(x + ((q + 0.5) / n - 0.5) * w, y - drop - 0.09, out_ + 0.0), Vector3(w / n, 0.20, 0.02), c if q % 2 else Parts.solid("c9c2b0"), Vector2(22, 0.0), 0.0)
	for s in [-1, 1]: Built.strut(k.base, Vector3(x + s * (w * 0.5 - 0.08), y - drop - 0.55, 0.0), Vector3(x + s * (w * 0.5 - 0.08), y - drop - 0.02, out_ - 0.06), 0.04, k.trim)

## Printed paper: a band of colour, a big shape and lines of something nobody reads.
static func poster(k: Kit, x: float, y: float, q: int) -> void:
	var r := k.rng; var f := Transform3D(Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)), Vector3(x, y, 0.012)); var ink: Array = [["d8cfb8", "a83a2a", "20242a"], ["1c2a3a", "e8a030", "d8cfb8"], ["c84a6a" if k.finish != "forge" else "c08a28", "f0e0c0", "1c2024"], ["2c6a62", "f0c890", "e8e0d0"]][(r.randi() + q) % 4]
	k.bx(k.base, f, Vector3.ZERO, Vector3(0.92, 1.30, 0.008), Parts.solid(ink[0]), Vector2(22, 0), 0.0); k.bx(k.det, f, Vector3(0, -0.46, 0.006), Vector3(0.92, 0.26, 0.004), Parts.solid(ink[1]), Vector2(22, 0), 0.0)
	var c := Parts.solid(ink[2]); k.det.loft([[0.0, 0.26, 0.26, 0.10], [0.004, 0.26, 0.26, 0.10]], c, Vector2(22, 0), f * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.16, 0.006))); for s in [-1, 1]: k.bx(k.det, f, Vector3(s * 0.10, 0.20, 0.012), Vector3(0.09, 0.09, 0.004), Parts.solid(ink[1]), Vector2(22, 0), 0.0) # a robot's face, always
	k.bx(k.det, f, Vector3(0, 0.02, 0.012), Vector3(0.24, 0.035, 0.004), Parts.solid(ink[1]), Vector2(22, 0), 0.0); for i in 2: k.bx(k.det, f, Vector3(0, -0.41 - i * 0.09, 0.010), Vector3(0.66 - i * 0.2, 0.045, 0.004), Parts.solid(ink[0]), Vector2(22, 0), 0.0)

# ---------------------------------------------------------------- outer walls

## Bands and piers that run on from piece to piece; what else a house has depends on its finish.
static func bones(k: Kit, l0: bool) -> void:
	var c := k.main; var t := k.trim; var F := k.face
	match k.finish:
		"iron": # sheet on a steel frame
			for y: float in [0.10, T - 0.10]: bar(k, Vector3(0, y, 0.07), Vector3(4.0, 0.22, 0.18), t); bar(k, Vector3(0, y, 0.15), Vector3(4.0, 0.03, 0.10), k.shade(t, 1.3), STEEL, 0.0)
			for s in [-1, 1]: bar(k, Vector3(s * 1.93, T * 0.5, 0.05), Vector3(0.15, T, 0.15), t, STEEL, 0.0); for y: float in [0.5, 2.25, 4.0]: k.det.bolt(Vector3(s * 1.93, y, 0.125), 0.035, k.extra, STEEL, I)
		"plaster": # a string course and a shallow plinth
			bar(k, Vector3(0, T - 0.105, 0.05), Vector3(4.0, 0.15, 0.20), k.shade(c, 1.12), F, 0.03); bar(k, Vector3(0, T - 0.24, 0.02), Vector3(4.0, 0.10, 0.12), k.shade(c, 0.92), F, 0.02)
			if l0: bar(k, Vector3(0, 0.34, 0.03), Vector3(4.0, 0.68, 0.12), k.shade(k.extra, 0.9), F, 0.03)
		"white": # pearl panels, a strip of light under each floor
			bar(k, Vector3(0, T - 0.155, 0.06), Vector3(4.0, 0.25, 0.24), t, STEEL, 0.02); bar(k, Vector3(0, T - 0.31, 0.10), Vector3(4.0, 0.035, 0.05), off(k.lit, 0.55), ON, 0.0)
		_: # cast frame
			bar(k, Vector3(0, T - 0.185, 0.09), Vector3(4.0, 0.31, 0.30), k.shade(c, 0.94), F, 0.03); for s in [-1, 1]: bar(k, Vector3(s * 1.86, T * 0.5 - 0.15, 0.05), Vector3(0.30, T - 0.3, 0.22), k.shade(c, 1.05), F, 0.03)
			if l0: bar(k, Vector3(0, 0.22, 0.06), Vector3(4.0, 0.44, 0.24), k.shade(c, 0.7), F, 0.03)

## A round thing from rings: [height, radius].
static func turn(k: Kit, at: Vector3, rings: Array, c: Color, m: Vector2, segs := 22) -> void:
	var P := []; var R := []; for e: Array in rings: P.append(at + Vector3.UP * float(e[0])); R.append(e[1])
	k.base.sweep(P, R, c, m, I, segs, 1)

## Walls cut out of the rock: courses, piers, blind arches with jars in them, and lattices where somebody lives.
static func cut(k: Kit, v: int, foot: bool) -> void:
	var c := k.main; var F := k.face; var r := k.rng; var B := k.shade(c, 1.06); var S := Kit.SLAB
	bar(k, Vector3(0, T - 0.175, 0.08), Vector3(4.0, 0.29, 0.30), B, S, 0.04); bar(k, Vector3(0, T - 0.40, 0.03), Vector3(4.0, 0.16, 0.16), k.shade(c, 0.86), S, 0.03)
	for s in [-1, 1]: bar(k, Vector3(s * 1.84, T * 0.5 - 0.2, 0.04), Vector3(0.34, T - 0.4, 0.20), k.shade(c, 0.97), S, 0.04); bar(k, Vector3(s * 1.84, 3.72, 0.08), Vector3(0.44, 0.18, 0.28), B, S, 0.03)
	bar(k, Vector3(0, 0.20 if foot else 0.10, 0.07), Vector3(4.0, 0.40 if foot else 0.20, 0.24), k.shade(c, 0.88), S, 0.04)
	match v:
		0, 6: # a blind arch, and what is kept in it
			wall(k, [[-0.95, 0.95, 0.55, 3.35, true]], c, F, 0.55); for q in 7: var a := PI * q / 6.0; bar(k, Vector3(cos(a) * 1.10, 2.40 + sin(a) * 1.10, 0.05), Vector3(0.34, 0.30, 0.18), k.vary(B, 0.08), S, 0.03, Vector3(0, 0, a - PI * 0.5))
			Built.quad(k.base, Vector3(-0.95, 0.55, -0.55), Vector3(0.95, 0.55, -0.55), Vector3(0.95, 3.35, -0.55), Vector3(-0.95, 3.35, -0.55), Vector3(0, 1, -2), k.shade(c, 0.62), F)
			if v == 0: jar(k, Vector3(-0.35, 0.55, -0.22), 0.9, 0.30); jar(k, Vector3(0.38, 0.55, -0.20), 0.6, 0.22)
			else: planter(k, 0, 0.92, -0.18, 1.7, 0.6); bar(k, Vector3(0, 2.2, -0.46), Vector3(0.10, 0.34, 0.08), lamp("ffb860", 1.6), ON, 0.0)
		1: # two slits with a light behind them
			wall(k, [[-1.15, -0.45, 1.0, 3.1, true], [0.45, 1.15, 1.0, 3.1, true]], c, F, 0.34); for s: float in [-0.8, 0.8]: pane(k, s - 0.35, s + 0.35, 1.0, 3.1, k.lamp_at, 2, 5, "ffb870", -0.30); bar(k, Vector3(s, 0.95, 0.06), Vector3(1.0, 0.12, 0.26), B, S, 0.02)
		2: # a spout, and what the water left
			wall(k, [], c, F); bar(k, Vector3(0, 3.0, 0.22), Vector3(0.44, 0.34, 0.60), B, S, 0.06); bar(k, Vector3(0, 3.06, 0.46), Vector3(0.22, 0.12, 0.16), Parts.solid("20180f"), S, 0.0); bar(k, Vector3(0, 1.45, 0.012), Vector3(0.5, 2.7, 0.012), k.shade(c, 0.55), F, 0.0)
			for q in 3: Wild.creeper(k, Vector3(q * 0.35 - 0.35, 2.75, 0.10), r.randf_range(1.4, 2.4), Vector3.BACK, 0.5)
		3: # a bay with a lattice in front
			wall(k, [[-1.0, 1.0, 0.9, 3.3, true]], c, F, 0.30); pane(k, -1.0, 1.0, 0.9, 3.3, minf(1.0, k.lamp_at + 0.3), 1, 1, "ffb870", -0.28); var wood := Parts.solid("4a8a86") if r.randf() < 0.6 else k.extra
			for q in 9: bar(k, Vector3(-0.96 + q * 0.24, 1.62, 0.02), Vector3(0.035, 1.40, 0.04), wood, CLEAN, 0.0); bar(k, Vector3(0, 0.95 + q * 0.17, 0.03), Vector3(1.96, 0.035, 0.04), wood, CLEAN, 0.0)
			bar(k, Vector3(0, 0.83, 0.14), Vector3(2.5, 0.16, 0.42), B, S, 0.03); for s in [-1, 1]: bar(k, Vector3(s * 0.9, 0.62, 0.10), Vector3(0.20, 0.30, 0.28), k.shade(c, 0.9), S, 0.04)
			green(k, 0.6, 0.9, 0.24, 0.8, 0.8)
		4: # three small niches
			wall(k, [[-1.45, -0.65, 1.5, 2.9, true], [-0.40, 0.40, 1.5, 2.9, true], [0.65, 1.45, 1.5, 2.9, true]], c, F, 0.42); for q in 3: var x := q * 1.05 - 1.05; Built.quad(k.base, Vector3(x - 0.4, 1.5, -0.42), Vector3(x + 0.4, 1.5, -0.42), Vector3(x + 0.4, 2.9, -0.42), Vector3(x - 0.4, 2.9, -0.42), Vector3(x, 2, -2), k.shade(c, 0.6), F); if q != r.randi() % 4: jar(k, Vector3(x, 1.5, -0.16), r.randf_range(0.5, 0.85), 0.20)
			bar(k, Vector3(0, 1.44, 0.06), Vector3(3.2, 0.14, 0.28), B, S, 0.03); bar(k, Vector3(0, 0.85, 0.02), Vector3(3.1, 0.5, 0.08), k.shade(c, 0.93), S, 0.02)
		5: # left as the pick left it
			wall(k, [], c, F); for q in 9: bar(k, Vector3(r.randf_range(-1.1, 1.1), r.randf_range(0.5, 3.6), 0.0), Vector3(r.randf_range(0.6, 1.5), r.randf_range(0.25, 0.5), r.randf_range(0.08, 0.30)), k.vary(c, 0.10), F, 0.05)
			for q in 2: Wild.creeper(k, Vector3(r.randf_range(-1.4, 1.4), 4.0, 0.18), r.randf_range(1.6, 3.2), Vector3.BACK, 0.7)
		7: # cloth, hung out for a bit of colour
			wall(k, [], c, F); var tone: Color = Parts.solid(["c8503a", "d8923a", "3a7a86", "8a4a7a"][r.randi() % 4]); tube(k, [Vector3(-1.2, 3.35, 0.24), Vector3(1.2, 3.35, 0.24)], 0.04, k.trim, STEEL, 6, 1); for q in 8: bar(k, Vector3(-0.98 + q * 0.28, 2.05, 0.20 + 0.05 * sin(q * 2.1)), Vector3(0.29, 2.55, 0.02), k.vary(tone if q % 4 else k.main, 0.06), Vector2(22, 0), 0.0, Vector3(0.02, 0.28 * cos(q * 2.1), 0))
			for s in [-1, 1]: bar(k, Vector3(s * 1.1, 3.35, 0.10), Vector3(0.08, 0.08, 0.30), k.trim)

static func jar(k: Kit, at: Vector3, h: float, w: float) -> void:
	var c := k.vary(Parts.solid(["a8583a", "c88a5a", "3a7078", "d8c8a8"][k.rng.randi() % 4]), 0.1); k.base.soft = true; turn(k, at, [[0.0, w * 0.55], [h * 0.12, w * 0.8], [h * 0.48, w], [h * 0.78, w * 0.68], [h * 0.90, w * 0.42], [h, w * 0.52]], c, CLEAN, 12); k.base.soft = false; bar(k, at + Vector3(0, h * 0.985, 0), Vector3(w * 0.7, 0.01, w * 0.7), Parts.solid("1a120c"), CLEAN, 0.0)

## Houses of plaster over mud brick: round heads, beam ends, blue shutters, nothing quite straight.
static func clay(k: Kit, v: int, foot: bool) -> void:
	var c := k.main; var F := k.face; var r := k.rng; var teal := Parts.solid(["3f8f8c", "4a7fae", "c8683a"][r.randi() % 3])
	bar(k, Vector3(0, T - 0.135, 0.08), Vector3(4.0, 0.21, 0.30), k.shade(c, 1.12), F, 0.08); bar(k, Vector3(0, T - 0.32, 0.03), Vector3(4.0, 0.12, 0.14), k.shade(c, 0.85), F, 0.04)
	for q in 5: tube(k, [Vector3(-1.6 + q * 0.8, T - 0.62, -0.1), Vector3(-1.6 + q * 0.8, T - 0.62, 0.42)], 0.075, k.trim, Kit.BARK, 8, 1); bar(k, Vector3(-1.6 + q * 0.8, T - 0.62, 0.425), Vector3(0.10, 0.10, 0.01), k.shade(k.trim, 1.5), CLEAN, 0.0)
	if foot: bar(k, Vector3(0, 0.30, 0.03), Vector3(4.0, 0.60, 0.14), k.shade(k.extra, 0.95), F, 0.05)
	if foot and v in [0, 3, 6]: # a door in a painted surround
		wall(k, [[-0.75, 0.75, 0.0, 2.7, true]], c, F, 0.38); bar(k, Vector3(0, 1.0, -0.33), Vector3(1.46, 2.0, 0.08), teal, CLEAN, 0.02); for q in 5: bar(k, Vector3(-0.6 + q * 0.3, 1.0, -0.28), Vector3(0.02, 1.9, 0.03), k.shade(teal, 0.6), CLEAN, 0.0); pane(k, -0.72, 0.72, 2.02, 2.7, 0.8, 3, 1, "ffb870", -0.32)
		bar(k, Vector3(1.25, 2.3, 0.14), Vector3(0.12, 0.30, 0.12), lamp("ffc070", 1.6), ON, 0.02); bar(k, Vector3(1.25, 2.5, 0.10), Vector3(0.20, 0.05, 0.24), k.trim); green(k, -1.4, 0.0, 0.30, 0.8, 0.0); return
	match v % 4:
		0: # two round-headed windows with shutters
			wall(k, [[-1.35, -0.45, 1.05, 3.0, true], [0.45, 1.35, 1.05, 3.0, true]], c, F, 0.32); for s: float in [-0.9, 0.9]: pane(k, s - 0.45, s + 0.45, 1.05, 3.0, k.lamp_at, 2, 3, "ffb870", -0.28); bar(k, Vector3(s, 1.01, 0.07), Vector3(1.15, 0.10, 0.28), k.shade(c, 1.1), F, 0.03); for e in [-1, 1]: bar(k, Vector3(s + e * 0.62, 1.82, 0.035), Vector3(0.30, 1.54, 0.05), teal, CLEAN, 0.01)
		1: # a round one
			wall(k, [[-0.70, 0.70, 1.35, 2.75, true]], c, F, 0.36); pane(k, -0.70, 0.70, 1.35, 2.75, minf(1.0, k.lamp_at + 0.2), 3, 3, "ffb870", -0.30); planter(k, 0, 1.22, 0.20, 1.6, 1.0)
		2: # blank, stained by the rain, with a bench
			wall(k, [], c, F); bar(k, Vector3(0, 0.28, 0.16), Vector3(2.8, 0.52, 0.36), k.shade(c, 0.95), F, 0.10); for q in 3: Wild.creeper(k, Vector3(-1.5 + q * 0.5, 3.7, 0.10), r.randf_range(1.0, 2.6), Vector3.BACK, 0.6)
		3: # a deep arch under a cloth
			wall(k, [[-1.15, 1.15, 0.9, 3.2, true]], c, F, 0.42); pane(k, -1.15, 1.15, 0.9, 3.2, minf(1.0, k.lamp_at + 0.3), 4, 3, "ffb870", -0.38); awning(k, 0, 3.55, 3.0, 1.0, 0, teal); jar(k, Vector3(-1.5, 0.0, 0.35), 0.8, 0.28); if not foot: bar(k, Vector3(-1.5, -0.05, 0.28), Vector3(0.74, 0.12, 0.72), k.shade(c, 0.95), F, 0.03)

static func flat(k: Kit, v: int) -> void:
	if k.finish == "cut": cut(k, v, false); return
	if k.finish == "clay": clay(k, v, false); return
	bones(k, false); var c := k.main; var F := k.face; var arched := k.finish == "plaster"; var r := k.rng; var glow := k.lamp_at # how many windows are lit
	match v:
		0: # two tall windows
			wall(k, [[-1.45, -0.30, 0.9, 3.4, arched], [0.30, 1.45, 0.9, 3.4, arched]], c, F)
			for s: float in [-0.875, 0.875]: pane(k, s - 0.575, s + 0.575, 0.9, 3.4, glow, 2, 3); bar(k, Vector3(s, 0.86, 0.07), Vector3(1.35, 0.09, 0.26), k.shade(c, 1.1), F)
			if not arched: cooler(k, r.randf_range(-0.9, 0.9), 0.46)
			else: for s: float in [-1.62, -0.13, 0.13, 1.62]: bar(k, Vector3(s, 1.85, 0.04), Vector3(0.28, 1.85, 0.06), k.vary(k.extra, 0.1), CLEAN, 0.01); for q in 9: bar(k, Vector3(s, 1.05 + q * 0.2, 0.075), Vector3(0.22, 0.05, 0.02), k.shade(k.extra, 0.7), CLEAN, 0.0, Vector3(0.5, 0, 0), k.det)
		1: # one wide window over a box of herbs
			wall(k, [[-1.5, 1.5, 1.25, 3.55]], c, F); pane(k, -1.5, 1.5, 1.25, 3.55, glow + 0.1, 4, 2); planter(k, 0, 1.18, 0.22, 2.9, 0.9)
			if k.finish == "white": bar(k, Vector3(0, 3.72, 0.26), Vector3(3.3, 0.04, 0.56), Parts.solid(SOLAR), Vector2(11, 0.2), 0.0, Vector3(0.45, 0, 0))
		2: # no window, but everything else
			wall(k, [], c, F); cooler(k, -0.9, 2.7); cooler(k, 0.35, 2.7); if r.randf() < 0.7: cooler(k, -0.3, 1.3)
			for q in 3: tube(k, [Vector3(1.25 + q * 0.16, 0, 0.12), Vector3(1.25 + q * 0.16, T, 0.12)], [0.055, 0.04, 0.065][q], k.vary([k.extra, k.trim, k.trim][q]), STEEL if q else RUST, 8, 1)
			for y: float in [0.8, 2.3, 3.8]: bar(k, Vector3(1.41, y, 0.10), Vector3(0.52, 0.06, 0.18), k.trim)
			tube(k, [Vector3(-0.5, 2.4, 0.1), Vector3(-0.2, 1.95, 0.14), Vector3(0.5, 2.0, 0.12), Vector3(1.2, 2.2, 0.12)], 0.02, Parts.solid("101214"), STEEL, 5, 4, k.det)
		3: # French window with a rail
			wall(k, [[-1.0, 1.0, 0.25, 3.35, arched]], c, F); pane(k, -1.0, 1.0, 0.25, 3.35, glow + 0.2, 2, 3); for y: float in [1.18, 0.30]: bar(k, Vector3(0, y, 0.24), Vector3(2.5, 0.05, 0.06), k.trim)
			for q in 11: bar(k, Vector3(-1.2 + q * 0.24, 0.74, 0.24), Vector3(0.022, 0.86, 0.022), k.trim, STEEL, 0.0)
			for s in [-1, 1]: bar(k, Vector3(s * 1.22, 0.74, 0.12), Vector3(0.04, 0.92, 0.26), k.trim, STEEL, 0.0)
			bar(k, Vector3(0, 0.22, 0.14), Vector3(2.6, 0.08, 0.32), k.shade(c, 0.9), F); if r.randf() < 0.6: green(k, r.randf_range(-0.6, 0.6), 0.3, 0.16, 1.0, 0.7)
		4: # a band of glass
			wall(k, [[-2.0, 2.0, 1.15, 3.35]], c, F); pane(k, -2.0, 2.0, 1.15, 3.35, glow + 0.1, 5, 1); bar(k, Vector3(0, 1.11, 0.05), Vector3(4.0, 0.10, 0.18), k.trim); bar(k, Vector3(0, 3.42, 0.10), Vector3(4.0, 0.08, 0.34), k.trim)
			if r.randf() < 0.5: for q in 4: bar(k, Vector3(0, 0.45 + q * 0.16, 0.035), Vector3(3.5, 0.05, 0.06), k.shade(c, 0.8), F, 0.01)
		5: # a duct, and a bathroom window beside it
			wall(k, [[0.55, 1.35, 2.1, 3.2]], c, F); pane(k, 0.55, 1.35, 2.1, 3.2, glow, 1, 2)
			bar(k, Vector3(-0.75, T * 0.5 - 0.02, 0.20), Vector3(0.80, T - 0.04, 0.40), k.vary(Parts.solid("7c8084"), 0.1), STEEL, 0.03); for y: float in [0.6, 2.1, 3.6]: bar(k, Vector3(-0.75, y, 0.20), Vector3(0.90, 0.07, 0.48), k.trim, STEEL, 0.01)
			for q in 6: bar(k, Vector3(-0.75, 1.0 + q * 0.12, 0.41), Vector3(0.56, 0.03, 0.05), k.trim, STEEL, 0.0, Vector3(0.6, 0, 0), k.det)
			tube(k, [Vector3(0.05, 0, 0.08), Vector3(0.05, 1.7, 0.08), Vector3(0.95, 1.8, 0.08), Vector3(0.95, 2.1, 0.02)], 0.045, k.extra, RUST, 7, 3)
		6: # somebody put a poster up
			wall(k, [], c, F); if k.finish == "iron": k.decal(r.randi() % 4, -0.3, 2.4, 1.9, 1.9, I, Color(0.92, 0.90, 0.86) * 0.7, 0.012)
			else: for q in 5: bar(k, Vector3(-0.35, 1.2 + q * 0.42, 0.05), Vector3(2.2, 0.05, 0.12), k.trim, STEEL, 0.0); tube(k, [Vector3(-1.3 + q * 0.45, 1.1, 0.10), Vector3(-1.3 + q * 0.45, 3.2, 0.10)], 0.03, k.trim, STEEL, 5, 1); Wild.creeper(k, Vector3(-1.3 + q * 0.45, 3.2, 0.12), r.randf_range(1.0, 2.2), Vector3.BACK, 0.45)
			bar(k, Vector3(1.45, 2.9, 0.12), Vector3(0.5, 0.7, 0.22), k.vary(k.trim, 0.2)); k.decal(5, 1.45, 2.9, 0.34, 0.34, I, Color.WHITE, 0.235)
			for q in 2: tube(k, [Vector3(1.35 + q * 0.18, 0, 0.06), Vector3(1.35 + q * 0.18, 2.6, 0.06)], 0.028, k.trim, STEEL, 6, 1, k.det)
			if r.randf() < 0.6: Wild.creeper(k, Vector3(-1.5, 4.1, 0.08), 2.6, Vector3.BACK, 0.6)
		7: # four small ones, and what grows over the edge above
			wall(k, [[-1.30, -0.35, 0.7, 1.75], [0.35, 1.30, 0.7, 1.75], [-1.30, -0.35, 2.35, 3.4], [0.35, 1.30, 2.35, 3.4]], c, F)
			for s: float in [-0.825, 0.825]: for y: float in [0.7, 2.35]: pane(k, s - 0.475, s + 0.475, y, y + 1.05, glow, 2, 1); bar(k, Vector3(s, y - 0.04, 0.05), Vector3(1.1, 0.07, 0.20), k.shade(c, 1.1), F, 0.01)
			for q in 4: Wild.creeper(k, Vector3(r.randf_range(-1.8, 1.8), 4.25, 0.16), r.randf_range(0.9, 2.4), Vector3.BACK, r.randf_range(0.4, 0.65))

static func shop(k: Kit, v: int) -> void:
	if k.finish == "cut": cut(k, v, true); return
	if k.finish == "clay": clay(k, v, true); return
	bones(k, true); var c := k.main; var F := k.face; var r := k.rng; var stripe: Color = Parts.solid(["b5452f", "2f6f6a", "c08a2c", "7a3a6a"][r.randi() % 4])
	match v:
		0: # shutter, down
			wall(k, [[-1.6, 1.6, 0.0, 3.2]], c, F); bar(k, Vector3(0, 3.05, -0.06), Vector3(3.2, 0.36, 0.34), k.trim); var tone := k.vary(k.extra, 0.2)
			bar(k, Vector3(0, 1.6, -0.22), Vector3(3.2, 3.2, 0.03), k.shade(tone, 0.3), STEEL, 0.0); for q in 14: bar(k, Vector3(0, 0.11 + q * 0.205, -0.15), Vector3(3.2, 0.19, 0.07), tone, STEEL, 0.03)
			bar(k, Vector3(0, 0.05, -0.12), Vector3(3.2, 0.10, 0.14), k.trim); k.decal(r.randi() % 4, 0.0, 1.55, 1.9, 1.9, I, Color(0.9, 0.9, 0.9), -0.09); awning(k, 0, 3.9, 3.5, 0.34, 1, stripe)
		1: # shop window, open late
			wall(k, [[-1.65, 0.45, 0.65, 3.1], [0.70, 1.65, 0.0, 3.1]], c, F); pane(k, -1.65, 0.45, 0.65, 3.1, 1.0, 2, 1, "ffd8a0"); pane(k, 0.70, 1.65, 0.05, 3.1, 1.0, 1, 1, "ffd8a0"); bar(k, Vector3(0.86, 1.25, -0.09), Vector3(0.035, 0.6, 0.035), k.extra); for y: float in [1.02, 1.48]: bar(k, Vector3(0.86, y, -0.135), Vector3(0.03, 0.03, 0.10), k.extra, STEEL, 0.0)
			awning(k, 0, 3.75, 3.6, 1.1, 0, stripe); bar(k, Vector3(-0.6, 0.30, 0.08), Vector3(2.0, 0.45, 0.14), k.vary(k.extra), CLEAN, 0.03); bar(k, Vector3(0, 3.93, 0.12), Vector3(3.4, 0.05, 0.08), lamp("ffc890", 1.1), ON, 0.0); bar(k, Vector3(0, 3.975, 0.08), Vector3(3.46, 0.045, 0.18), k.trim, STEEL, 0.0)
		2: # a door with a lamp over it
			wall(k, [[-0.65, 0.65, 0.0, 2.6]], c, F, 0.42); bar(k, Vector3(0, 1.28, -0.38), Vector3(1.24, 2.56, 0.08), k.vary(k.extra, 0.2), CLEAN, 0.02); bar(k, Vector3(0, 1.95, -0.33), Vector3(0.8, 0.7, 0.03), off(Parts.solid("ffc890"), 0.5), ON, 0.0); bar(k, Vector3(0.45, 1.1, -0.31), Vector3(0.05, 0.3, 0.06), k.trim)
			bar(k, Vector3(0, 2.86, 0.16), Vector3(0.9, 0.10, 0.34), k.trim); bar(k, Vector3(0, 2.79, 0.18), Vector3(0.7, 0.03, 0.20), lamp("ffdca8", 1.6), ON, 0.0); cooler(k, 1.35, 3.2); k.decal(4, -1.2, 1.7, 0.6, 0.6, I, Color.WHITE, 0.012)
			bar(k, Vector3(0, 0.05, 0.14), Vector3(1.7, 0.10, 0.30), k.shade(c, 0.8), F)
		3: # meters, valves, pipes
			wall(k, [], c, F); bar(k, Vector3(-0.9, 1.35, 0.16), Vector3(1.1, 1.7, 0.32), k.vary(k.trim, 0.2)); k.decal(6, -0.9, 1.6, 0.5, 0.5, I, Color.WHITE, 0.325); for q in 3: k.det.bolt(Vector3(-1.25 + q * 0.18, 0.75, 0.32), 0.03, lamp(["7dff5a", "ffb03a", "ff4a4a"][q], 1.2), ON, I)
			for q in 4: tube(k, [Vector3(-0.1 + q * 0.42, 0, 0.16), Vector3(-0.1 + q * 0.42, 2.6 + q * 0.3, 0.16), Vector3(1.62 - q * 0.12, 3.0 + q * 0.3, 0.16), Vector3(1.70 - q * 0.12, 3.02 + q * 0.3, -0.06)] if q < 3 else [Vector3(1.5, 0, 0.16), Vector3(1.5, T, 0.16)], [0.09, 0.06, 0.11, 0.07][q], k.vary([k.extra, k.trim, k.main, k.trim][q]), [RUST, STEEL, STEEL, STEEL][q], 9, 5)
			tube(k, [Vector3(-0.32, 1.2, 0.30), Vector3(-0.10, 1.42, 0.30), Vector3(0.12, 1.2, 0.30), Vector3(-0.10, 0.98, 0.30), Vector3(-0.32, 1.2, 0.30)], 0.018, Parts.solid("b03a2a"), STEEL, 5, 4, k.det); bar(k, Vector3(-0.10, 1.2, 0.27), Vector3(0.05, 0.05, 0.10), k.trim, STEEL, 0.0); for q in 2: bar(k, Vector3(-0.10, 1.2, 0.30), Vector3(0.40, 0.024, 0.02) if q else Vector3(0.024, 0.40, 0.02), Parts.solid("b03a2a"), STEEL, 0.0, Vector3.ZERO, k.det)
		4: # a counter in the wall
			wall(k, [[-1.6, 1.6, 1.05, 2.9]], c, F, 0.9); pane(k, -1.6, 1.6, 1.05, 2.9, 1.0, 3, 1, "ff9a50", -0.86); bar(k, Vector3(0, 1.0, -0.1), Vector3(3.4, 0.09, 1.0), k.vary(k.extra), CLEAN, 0.03)
			awning(k, 0, 3.55, 3.6, 1.25, 0, stripe); bar(k, Vector3(0, 2.86, -0.35), Vector3(2.9, 0.05, 0.10), lamp("ffb070", 1.5), ON, 0.0); for q in 5: bar(k, Vector3(-1.3 + q * 0.6 + r.randf() * 0.2, 1.14, -0.35 + r.randf() * 0.3), Vector3(0.16, 0.22, 0.16), k.vary(k.main, 0.3), CLEAN, 0.04, Vector3.ZERO, k.det)
			for q in 3: tube(k, [Vector3(-1.0 + q, 0, 0.42), Vector3(-1.0 + q, 0.62, 0.42)], 0.035, k.trim, STEEL, 6, 1); k.base.loft([[0.60, 0.19, 0.19, 0.07], [0.68, 0.19, 0.19, 0.07]], stripe, CLEAN, Transform3D(Basis(), Vector3(-1.0 + q, 0, 0.42)))
		5: # posters over posters, and a bed of ferns
			wall(k, [], c, F); for q in 3: poster(k, -1.2 + q * 1.15 + r.randf_range(-0.1, 0.1), 2.0 + r.randf_range(-0.15, 0.2), q)
			planter(k, 0, 0.52, 0.24, 3.2, 0.0); for q in 2: Wild.creeper(k, Vector3(-1.5 + q * 3.0, 4.0, 0.10), 2.2, Vector3.BACK, 0.6)
		6: # garage
			wall(k, [[-1.7, 1.7, 0.0, 3.5]], c, F, 0.34); bar(k, Vector3(0, 1.75, -0.33), Vector3(3.4, 3.5, 0.03), k.shade(k.trim, 0.3), STEEL, 0.0); for q in 4: bar(k, Vector3(0, 0.43 + q * 0.86, -0.28), Vector3(3.4, 0.82, 0.08), k.vary(k.trim, 0.1), CLEAN, 0.03)
			for q in 4: k.decal(8, -1.28 + q * 0.85, 0.36, 0.85, 0.6, I, Color.WHITE, -0.235); k.decal(1, 0, 2.1, 1.5, 1.5, I, Color(0.85, 0.85, 0.8), -0.235)
			for s in [-1, 1]: bar(k, Vector3(s * 1.78, 0.5, 0.16), Vector3(0.20, 1.0, 0.22), Parts.solid("c8a020"), CLEAN, 0.03)
			bar(k, Vector3(0, 3.72, 0.13), Vector3(2.4, 0.06, 0.12), lamp("ff7a30", 1.0), ON, 0.0); bar(k, Vector3(0, 3.77, 0.09), Vector3(2.5, 0.05, 0.22), k.trim, STEEL, 0.0)

# ---------------------------------------------------------------- inside

static func inner(k: Kit, v: int) -> void:
	if k.finish in ["cut", "clay"]: # whitewash, a painted band, niches
		var w := Parts.solid("ecdccb"); var h2 := T - 0.34; bar(k, Vector3(0, 0.45, 0.02), Vector3(3.984, 0.9, 0.05), k.shade(k.extra, 0.9), Vector2(22, 0), 0.0); bar(k, Vector3(0, 0.93, 0.03), Vector3(3.984, 0.05, 0.08), Parts.solid("3f8f8c"), CLEAN, 0.0)
		match v:
			0, 3: wall(k, [[-0.8, 0.8, 1.1, 2.9, true]], w, Vector2(22, 0), 0.4, 0.0, h2); Built.quad(k.base, Vector3(-0.8, 1.1, -0.4), Vector3(0.8, 1.1, -0.4), Vector3(0.8, 2.9, -0.4), Vector3(-0.8, 2.9, -0.4), Vector3(0, 2, -2), k.shade(w, 0.7), Vector2(22, 0)); jar(k, Vector3(-0.3, 1.1, -0.18), 0.8, 0.26); jar(k, Vector3(0.36, 1.1, -0.16), 0.5, 0.18); bar(k, Vector3(0, 2.6, -0.36), Vector3(0.5, 0.05, 0.05), lamp("ffc27a", 1.2), ON, 0.0)
			1:
				wall(k, [], w, Vector2(22, 0), 0.0, 0.0, h2); for q in 3: bar(k, Vector3(0, 1.5 + q * 0.7, 0.18), Vector3(3.0, 0.07, 0.34), k.trim, Kit.BARK, 0.0); for i in 4: jar(k, Vector3(-1.1 + i * 0.75, 1.54 + q * 0.7, 0.18), k.rng.randf_range(0.3, 0.5), 0.13)
			2: wall(k, [], w, Vector2(22, 0), 0.0, 0.0, h2); planter(k, 0, 1.6, 0.20, 2.4, 0.7); bar(k, Vector3(0, 2.9, 0.10), Vector3(2.0, 0.05, 0.08), lamp("ffc27a", 0.9), ON, 0.0); bar(k, Vector3(0, 2.945, 0.06), Vector3(2.1, 0.045, 0.16), k.trim, Kit.BARK, 0.0)
		return
	var c := k.shade(k.main, 1.05); var t := k.trim; var r := k.rng; var h := T - 0.34
	wall(k, [], c, CONC, 0.0, 0.0, h); bar(k, Vector3(0, 0.55, 0.03), Vector3(3.984, 1.1, 0.07), k.shade(k.extra, 0.8), CLEAN, 0.01); bar(k, Vector3(0, 1.13, 0.05), Vector3(3.984, 0.05, 0.10), t)
	for s in [-1, 1]: bar(k, Vector3(s * 1.902, h * 0.5, 0.08), Vector3(0.18, h, 0.20), t)
	match v:
		0: bar(k, Vector3(0, 2.9, 0.06), Vector3(2.6, 0.08, 0.14), t); bar(k, Vector3(0, 2.9, 0.14), Vector3(2.5, 0.045, 0.03), off(k.lit, 0.9), ON, 0.0); poster(k, r.randf_range(-0.8, 0.8), 2.05, r.randi()); k.decal(4 + r.randi() % 4, 1.35, 2.3, 0.4, 0.4, I, Color.WHITE, 0.012)
		1: # shelves
			for q in 3: bar(k, Vector3(0, 1.5 + q * 0.7, 0.20), Vector3(3.0, 0.04, 0.36), t); for i in 7: var s := r.randf_range(0.16, 0.42); bar(k, Vector3(-1.3 + i * 0.43, 1.52 + q * 0.7 + s * 0.5, 0.2), Vector3(r.randf_range(0.16, 0.36), s, 0.24), k.vary([k.main, k.extra, k.trim, Parts.solid("a8452c")][r.randi() % 4], 0.3), CLEAN, 0.02, Vector3.ZERO, k.det if i % 2 else k.base)
		2: for q in 3: tube(k, [Vector3(-1.99, 2.2 + q * 0.34, 0.16), Vector3(1.99, 2.2 + q * 0.34, 0.16)], [0.09, 0.06, 0.11][q], k.vary([k.extra, k.main, t][q]), RUST if q == 0 else STEEL, 9, 1); bar(k, Vector3(1.0, 1.7, 0.14), Vector3(0.7, 0.9, 0.24), t); bar(k, Vector3(1.0, 1.85, 0.27), Vector3(0.4, 0.26, 0.02), off(k.lit, 0.6), ON, 0.0)
		3: planter(k, 0, 1.45, 0.22, 2.6, 0.5); bar(k, Vector3(0, 3.0, 0.13), Vector3(2.4, 0.06, 0.30), t); bar(k, Vector3(0, 2.96, 0.20), Vector3(2.2, 0.03, 0.09), lamp("ff9ae0", 1.1), ON, 0.0)

static func door(k: Kit, sill: bool) -> void: # an opening in the outer wall, seen from both sides
	if k.finish == "cut": portal(k); return
	var c := k.main; var F := k.face; var t := k.trim; var h := T - 0.34; var hole: Array = [-1.64, 1.64, 0.84, 3.3] if sill else [-1.44, 1.44, 0.0, 3.3]
	wall(k, [hole], k.shade(c, 1.05), CONC, 0.0, 0.0, h) # inside face, then the outer one
	var n := k.base.v.size(); for q in n: k.base.v[q].z += 0.28
	wall(k, [hole], c, F, 0.0); for q in range(n, k.base.v.size()): var p := k.base.v[q]; k.base.v[q] = Vector3(-p.x, p.y, 0.0); k.base.n[q] = Vector3(-k.base.n[q].x, k.base.n[q].y, -k.base.n[q].z)
	for s in [-1, 1]: bar(k, Vector3(s * float(hole[1]), (hole[2] + hole[3]) * 0.5, 0.14), Vector3(0.12, hole[3] - hole[2], 0.36), t)
	bar(k, Vector3(0, hole[3], 0.14), Vector3(float(hole[1]) * 2.0 + 0.12, 0.14, 0.38), t); bar(k, Vector3(0, float(hole[3]) - 0.085, 0.14), Vector3(float(hole[1]) * 1.7, 0.03, 0.06), off(k.lit, 0.9), ON, 0.0)
	bar(k, Vector3(0, T - 0.1875, -0.08), Vector3(4.0, 0.315, 0.28), k.shade(c, 0.94) if k.finish != "iron" else t, F if k.finish != "iron" else STEEL, 0.03)
	if sill: bar(k, Vector3(0, 0.84, 0.14), Vector3(3.5, 0.08, 0.46), t); planter(k, 0, 0.70, -0.20, 2.8, 0.8)
	else: for q in 3: k.decal(8, -0.96 + q * 0.96, 0, 0.96, 0.5, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, 0.14)), Color.WHITE, 0.03)

# ---------------------------------------------------------------- underfoot

static func road(k: Kit, v: int) -> void:
	if k.finish == "timber": paving(k, v, Parts.solid("b09a84")); return
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); var c := k.shade(Parts.solid("5a5e64"), 1.0)
	k.base.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(c, 0.8), CONC, up)
	match v:
		0: for i in 2: for j in 2: k.base.plate(i * 2.0 - 1.0, j * 2.0 - 1.0, 1.96, 1.96, 0.012, 0.02, k.vary(c, 0.12), CONC, up)
		1:
			k.base.plate(0, 0, 0.7, 0.7, 0.014, 0.02, k.shade(k.trim, 0.9), DECK, up); for q in 18: bar(k, Vector3(q * 0.2 - 1.7, 0.004, 1.55), Vector3(0.07, 0.02, 0.42), k.trim, STEEL, 0.0)
		2: k.base.plate(-0.6, 0.5, 2.2, 1.7, 0.010, 0.03, k.shade(c, 0.62), Kit.STAIN, up); k.decal(8, 1.2, -1.2, 0.8, 0.5, up, Color(0.7, 0.7, 0.7), 0.012)

static func tile(k: Kit, v: int) -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); k.base.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(k.trim, 0.7), FLOOR, up)
	for i in 4: for j in 4: k.base.plate(i - 1.5, j - 1.5, 0.97, 0.97, 0.010, 0.014, k.vary(k.shade(k.main.lerp(k.trim, 0.25) if (i + j) % 2 else k.trim.lerp(k.extra, 0.35), 0.62 if (i + j) % 2 else 0.9), 0.08), FLOOR if v == 0 else CLEAN, up)

## Open ground: dust, and flags where somebody bothered.
static func yard(k: Kit, v: int) -> void:
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); var r := k.rng; k.base.plate(0, 0, 4, 4, 0.0, 0.0, Parts.solid(DUSTY), DUST, up)
	if v < 2: for q in [7, 4][v]: k.base.plate(-1.33 + (q % 3) * 1.33 + r.randf_range(-0.1, 0.1), -1.3 + (q / 3) * 1.3 + r.randf_range(-0.1, 0.1), r.randf_range(0.85, 1.22), r.randf_range(0.85, 1.18), r.randf_range(0.008, 0.020), 0.03, k.vary(Parts.solid("a8949c"), 0.09), Kit.SLAB, up)
	for q in 4: var s := r.randf_range(0.05, 0.16); bar(k, Vector3(r.randf_range(-1.9, 1.9), s * 0.2, r.randf_range(-1.9, 1.9)), Vector3(s * 1.3, s * 0.7, s), k.vary(Parts.solid("a4909a"), 0.1), PALE, 0.01, Vector3(0, r.randf() * TAU, 0))
	if v == 2: for q in 5: var s := r.randf_range(0.2, 0.36); k.grow([2, 12][q % 2], Vector3(r.randf_range(-1.7, 1.7), s * 0.42, r.randf_range(-1.7, 1.7)), s, s, Basis(Vector3.UP, r.randf() * TAU), 0.6)
const DUSTY := "a892a2"

static func paving(k: Kit, v: int, c: Color) -> void: # big flags, worn round at the edges
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); k.base.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(c, 0.55), Kit.EARTH, up); var r := k.rng; var y := -2.0
	while y < 1.99:
		var h := minf(2.0 - y, r.randf_range(0.7, 1.15)); if 2.0 - y - h < 0.4: h = 2.0 - y
		var x := -2.0
		while x < 1.99:
			var w := minf(2.0 - x, r.randf_range(0.8, 1.7)); if 2.0 - x - w < 0.5: w = 2.0 - x
			if r.randf() < 0.62: k.base.plate(x + w * 0.5, y + h * 0.5, w - 0.05, h - 0.05, r.randf_range(0.008, 0.025), 0.03, k.vary(k.shade(c, 0.85), 0.12), Kit.SLAB, up)
			x += w
		y += h
	if v == 2: for q in 7: var s := r.randf_range(0.2, 0.4); k.grow([2, 12][q % 2], Vector3(r.randf_range(-1.9, 1.9), s * 0.42, r.randf_range(-1.9, 1.9)), s, s, Basis(Vector3.UP, r.randf() * TAU), 0.6)

static func roof(k: Kit, v: int) -> void:
	if k.finish == "cut": yard(k, v); return
	if k.finish == "clay":
		var g := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); k.base.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(k.main, 0.84), k.face, g); if v == 1: tube(k, [Vector3(-2, 0.03, 0), Vector3(2, 0.03, 0)], 0.04, k.trim, Kit.BARK, 6, 1)
		return
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); k.base.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(Parts.solid("6a6c6a"), 0.9), CONC, up)
	match v:
		0: for i in 2: k.base.plate(i * 2.0 - 1.0, 0, 1.97, 3.97, 0.010, 0.02, k.vary(Parts.solid("5c5e5e"), 0.1), CONC, up)
		1: k.base.plate(0, 0, 2.6, 2.6, 0.03, 0.03, Parts.solid("3c5a2c"), Kit.EARTH, up); for q in 16: var s := k.rng.randf_range(0.25, 0.5); k.grow([2, 12, 7, 10][q % 4], Vector3(k.rng.randf_range(-1.15, 1.15), s * 0.42, k.rng.randf_range(-1.15, 1.15)), s, s, Basis(Vector3.UP, k.rng.randf() * TAU), 0.7)
		2: for s in [-1, 1]: tube(k, [Vector3(s * 0.2 - 1.2, 0.08, -2), Vector3(s * 0.2 - 1.2, 0.08, 2)], 0.05, k.trim, STEEL, 7, 1)

static func deck(k: Kit, v: int) -> void: # runs along z; beams on both long sides, plates on top, light underneath
	if k.finish == "timber":
		var c := Parts.solid("c08a5c"); for q in 13: bar(k, Vector3(k.rng.randf_range(-0.04, 0.04), -0.04 - k.rng.randf() * 0.008, (q + 0.5) * 4.0 / 13.0 - 2.0), Vector3(3.98, 0.08, 0.29), k.vary(c, 0.22), Kit.BARK, 0.012)
		for s in [-1, 0, 1]: bar(k, Vector3(s * 1.75, -0.21, 0), Vector3(0.20, 0.27, 4.0), k.trim, Kit.BARK, 0.02)
		if v == 1: for q in 2: bar(k, Vector3(0, -0.40, q * 2.0 - 1.0), Vector3(4.0, 0.16, 0.16), k.trim, Kit.BARK, 0.02)
		return
	var t := k.trim; var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -0.02, 0))
	for i in 2: for j in 2: k.base.plate(i * 2.0 - 1.0, j * 2.0 - 1.0, 1.98, 1.98, 0.02, 0.014, k.vary(k.shade(t, 1.25), 0.10), DECK, up)
	Built.cube(k.base, I, Vector3(0, -0.075, 0), Vector3(4, 0.08, 4), k.shade(t, 0.55), STEEL)
	for s in [-1, 1]: bar(k, Vector3(s * 1.905, -0.195, 0), Vector3(0.10, 0.34, 4.0), t, STEEL, 0.0); bar(k, Vector3(s * 1.90, -0.34, 0), Vector3(0.24, 0.04, 4.0), t, STEEL, 0.0)
	for q in 3: bar(k, Vector3(0, -0.20, q * 1.33 - 1.33), Vector3(3.7, 0.20, 0.10), k.shade(t, 0.85), STEEL, 0.0)
	if v == 1: for z: float in [-1.33, 0.0, 1.33]: bar(k, Vector3(-0.55, -0.385, z), Vector3(0.74, 0.20, 0.045), k.shade(t, 1.1), STEEL, 0.0)
	if v == 1: for q in 3: tube(k, [Vector3(-0.8 + q * 0.25, -0.38, -2), Vector3(-0.8 + q * 0.25, -0.38, 2)], [0.07, 0.05, 0.08][q], k.vary([k.extra, t, k.main][q]), RUST if q == 0 else STEEL, 8, 1)
	if v == 2: for q in 4: k.decal(8, q - 1.5, 1.72, 1.0, 0.45, up, Color(0.9, 0.9, 0.9), 0.024)

static func lid(k: Kit, v: int) -> void: # the ceiling of the room below, measured from the floor above
	if k.finish == "cut": # rock, held up by props somebody hopes are enough
		var r := k.rng; var Q := []
		for j in 6:
			var row := []; for i in 6: row.append(Vector3(i * 0.8 - 2.0, -0.34 - (r.randf() * 0.24 if i in [1, 2, 3, 4] and j in [1, 2, 3, 4] else 0.10), j * 0.8 - 2.0))
			Q.append(row)
		for j in 5: for i in 5: var c := k.vary(Parts.solid("bfaea8"), 0.10); k.base.tri(Q[j][i], Q[j][i + 1], Q[j + 1][i + 1], Vector3(0, 9, 0), I, c, PALE); k.base.tri(Q[j][i], Q[j + 1][i + 1], Q[j + 1][i], Vector3(0, 9, 0), I, c, PALE)
		for z: float in [-1.0, 1.0]: bar(k, Vector3(0, -0.62, z), Vector3(4.0, 0.24, 0.26), k.vary(Parts.solid("8a6040"), 0.2), Kit.BARK, 0.02)
		return
	if k.finish == "clay":
		Built.cube(k.base, I, Vector3(0, -0.30, 0), Vector3(4, 0.08, 4), Parts.solid("e4d2be"), Vector2(22, 0)); for q in 5: tube(k, [Vector3(-1.985, -0.44, q * 0.8 - 1.6), Vector3(1.985, -0.44, q * 0.8 - 1.6)], 0.10, k.vary(k.trim, 0.2), Kit.BARK, 8, 1)
		if v == 0: bar(k, Vector3(0, -0.80, 0), Vector3(0.02, 0.6, 0.02), k.trim, STEEL, 0.0); k.base.loft([[-0.30, 0.14, 0.14, 0.05], [-0.12, 0.24, 0.24, 0.08], [0.12, 0.24, 0.24, 0.08], [0.28, 0.10, 0.10, 0.04]], lamp("ffc27a", 1.5), ON, Transform3D(Basis(), Vector3(0, -1.15, 0))); bar(k, Vector3(0, -0.85, 0), Vector3(0.26, 0.05, 0.26), k.trim, STEEL, 0.0)
		return
	var t := k.trim; Built.cube(k.base, I, Vector3(0, -0.30, 0), Vector3(4, 0.08, 4), k.shade(k.main, 0.7), CONC)
	for s in [-1, 1]: bar(k, Vector3(s * 1.0, -0.44, 0), Vector3(0.18, 0.24, 3.97), t, STEEL, 0.0)
	bar(k, Vector3(0, -0.44, 0), Vector3(0.40, 0.12, 2.6), k.shade(t, 1.2)); bar(k, Vector3(0, -0.51, 0), Vector3(0.26, 0.03, 2.4), off(k.lit, 1.5), ON, 0.0)
	if v: tube(k, [Vector3(1.55, -0.55, -1.985), Vector3(1.55, -0.55, 1.985)], 0.17, k.vary(Parts.solid("8a8e90"), 0.1), STEEL, 12, 1); for q in 3: tube(k, [Vector3(1.55, -0.55, q * 1.3 - 1.35), Vector3(1.55, -0.55, q * 1.3 - 1.27)], 0.19, t, STEEL, 12, 1)

static func brace(k: Kit) -> void:
	if k.finish == "timber":
		for s: float in [-1.5, 1.5]:
			k.base.sweep([Vector3(s, -2.5, 0.05), Vector3(s, -0.35, 2.9)], 0.13, k.trim, Kit.BARK, I, 8, 1); k.base.sweep([Vector3(s, -1.55, 0.05), Vector3(s, -0.35, 1.5)], 0.09, k.trim, Kit.BARK, I, 8, 1); bar(k, Vector3(s, -1.45, 0.09), Vector3(0.24, 2.3, 0.18), k.trim, Kit.BARK, 0.02); bar(k, Vector3(s, -0.44, 1.9), Vector3(0.22, 0.20, 3.8), k.trim, Kit.BARK, 0.02)
			bar(k, Vector3(s, -2.62, 0.14), Vector3(0.44, 0.36, 0.30), Parts.solid("a89282"), Kit.SLAB, 0.05)
		return
	for s: float in [-1.55, 1.55]:
		Built.strut(k.base, Vector3(s, -2.35, 0.02), Vector3(s, -0.40, 2.75), 0.16, k.trim); bar(k, Vector3(s, -1.35, 0.06), Vector3(0.18, 2.3, 0.12), k.trim, STEEL, 0.0); bar(k, Vector3(s, -0.42, 1.9), Vector3(0.18, 0.14, 3.7), k.trim, STEEL, 0.0)
		bar(k, Vector3(s, -2.35, 0.08), Vector3(0.34, 0.40, 0.14), k.shade(k.trim, 0.8), STEEL, 0.02); for q in 4: k.det.bolt(Vector3(s + (0.11 if q % 2 else -0.11), -2.35 + (0.13 if q < 2 else -0.13), 0.15), 0.03, k.extra, STEEL, I)

static func rail(k: Kit, v: int) -> void: # +z is the drop
	var t := k.trim; for s: float in [-1.96, 0.0, 1.96]: bar(k, Vector3(s, 0.45, -0.08), Vector3(0.06, 1.24, 0.08), t, STEEL, 0.0)
	bar(k, Vector3(0, 1.05, -0.08), Vector3(4.0, 0.06, 0.09), k.shade(t, 1.3)); bar(k, Vector3(0, 0.07, -0.05), Vector3(4.0, 0.14, 0.03), t, STEEL, 0.0)
	if v == 1: bar(k, Vector3(0, 0.58, -0.08), Vector3(3.7, 0.74, 0.02), k.vary(k.extra, 0.1), CLEAN, 0.0); planter(k, 0, 0.92, 0.12, 3.5, 0.8)
	else: for q in 5: bar(k, Vector3(0, 0.26 + q * 0.145, -0.08), Vector3(4.0, 0.016, 0.016), k.shade(t, 1.5), STEEL, 0.0)

static func parapet(k: Kit) -> void:
	bar(k, Vector3(0, 0.50, -0.22), Vector3(4.0, 1.04, 0.36), k.main, k.face, 0.04); bar(k, Vector3(0, 1.06, -0.22), Vector3(4.0, 0.12, 0.50), k.shade(k.main, 1.08), Kit.SLAB, 0.03)
static func lip(k: Kit) -> void:
	if k.finish == "timber": bar(k, Vector3(0, -0.16, -0.05), Vector3(4.0, 0.30, 0.14), k.shade(k.trim, 1.15), Kit.BARK, 0.02); return
	bar(k, Vector3(0, -0.10, -0.022), Vector3(4.0, 0.24, 0.06), k.trim, STEEL, 0.0); for q in 4: k.decal(8, q - 1.5, -0.10, 1.0, 0.44, I, Color.WHITE, 0.016)
static func curb(k: Kit) -> void:
	if k.finish == "clay": # the roof is one slab, and hangs over
		var c := k.shade(k.main, 1.10); bar(k, Vector3(0, 0.12, 0.10), Vector3(5.5, 0.44, 1.30), c, k.face, 0.07); bar(k, Vector3(0, 0.36, 0.10), Vector3(5.3, 0.07, 1.10), k.shade(c, 1.06), k.face, 0.03); return
	bar(k, Vector3(0, 0.12, -0.134), Vector3(4.0, 0.42, 0.28), k.shade(k.main, 0.95), k.face, 0.03); bar(k, Vector3(0, 0.35, -0.14), Vector3(4.0, 0.05, 0.36), k.trim, STEEL, 0.01)

static func stair(k: Kit) -> void: # two cells long, climbs towards +z
	var t := k.trim; var n := 25
	for q in n: var y := (q + 1) * T / n; var z := (q + 0.5) * 8.0 / n; bar(k, Vector3(0, y - 0.03, z), Vector3(3.3, 0.05, 0.36), k.shade(t, 1.25), DECK, 0.0); bar(k, Vector3(0, y - 0.03, z - 0.175), Vector3(3.32, 0.07, 0.035), Parts.solid("c8a020") if q in [0, n - 1] else k.shade(t, 1.8), CLEAN, 0.0)
	var a := atan2(T, 8.0); var L := Vector2(T, 8.0).length()
	for s in [-1, 1]:
		bar(k, Vector3(s * 1.70, T * 0.5 - 0.10, 4.0), Vector3(0.10, 0.44, L), t, STEEL, 0.0, Vector3(-a, 0, 0)); bar(k, Vector3(s * 1.70, T * 0.5 + 1.0, 4.0), Vector3(0.07, 0.07, L), k.shade(t, 1.3), STEEL, 0.01, Vector3(-a, 0, 0)); bar(k, Vector3(s * 1.70, T * 0.5 + 0.58, 4.0), Vector3(0.03, 0.03, L), t, STEEL, 0.0, Vector3(-a, 0, 0))
		for q in 5: var z := 0.3 + q * 1.85; bar(k, Vector3(s * 1.70, z / 8.0 * T + 0.45, z), Vector3(0.06, 1.15, 0.06), t, STEEL, 0.0)
	Built.cube(k.base, I, Vector3(0, T * 0.5 - 0.30, 4.0), Vector3(3.3, 0.05, L), k.shade(t, 0.5), STEEL, Vector3(-a, 0, 0)); for q in 6: bar(k, Vector3(0, (0.6 + q * 1.36) / 8.0 * T - 0.42, 0.6 + q * 1.36), Vector3(3.3, 0.22, 0.10), k.shade(t, 0.8), STEEL, 0.0, Vector3(-a, 0, 0))
	bar(k, Vector3(0, T * 0.62 - 0.52, 5.0), Vector3(0.12, 0.05, 1.5), off(k.lit, 0.9), ON, 0.0, Vector3(-a, 0, 0))

# ---------------------------------------------------------------- things that stand about

static func thing(k: Kit, what: String, v: int) -> void:
	var t := k.trim; var r := k.rng; var F := k.face
	match what:
		"city_tower": # tall and round, with a brim and a cap, and two aerials
			var c := k.main; turn(k, Vector3.ZERO, [[0.0, 3.35], [0.7, 3.30], [0.72, 3.16], [6.0, 3.05], [12.6, 2.95], [12.8, 3.15], [13.1, 3.35]], c, F, 32); turn(k, Vector3.ZERO, [[13.0, 3.2], [13.08, 4.25], [13.36, 4.30], [13.46, 4.1], [13.5, 3.2]], k.shade(c, 1.12), F, 32); turn(k, Vector3.ZERO, [[13.4, 3.1], [14.3, 3.05], [14.35, 3.35], [14.55, 3.35], [14.6, 3.0]], k.shade(c, 0.95), F, 32)
			k.base.soft = true; turn(k, Vector3.ZERO, [[14.55, 3.0], [15.2, 2.75], [15.8, 2.2], [16.2, 1.4], [16.4, 0.05]], k.shade(k.extra, 1.1), F, 32); k.base.soft = false
			for q in 10: var a := q * TAU / 10.0; var f := Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 3.06, 0, cos(a) * 3.06)); k.bx(k.base, f, Vector3(0, 13.95, 0.0), Vector3(0.9, 0.34, 0.12), lamp("ffcf8a", 1.2), ON, 0.0); if q % 2 == v % 2: for y: float in [3.2, 6.4, 9.6]: var hy := y + (q % 4) * 0.4; var hr := remap(hy + 1.5, 0.7, 12.6, 3.14, 2.94); window(k, Transform3D(f.basis, Vector3(sin(a) * hr, hy, cos(a) * hr)), 0.55, 1.5)
			for q in 2: tube(k, [Vector3(0.3 + q * 0.5, 16.2, 0), Vector3(0.3 + q * 0.5, 19.6 - q * 1.2, 0)], 0.045, t, STEEL, 6, 1); bar(k, Vector3(0.3, 19.65, 0), Vector3(0.16, 0.16, 0.16), lamp("ff4a3a", 2.5), ON, 0.0)
			for y: float in [2.2, 11.6]: turn(k, Vector3.ZERO, [[y - 0.10, 3.0], [y - 0.09, 3.24], [y + 0.09, 3.22], [y + 0.10, 3.0]], k.shade(k.extra, 1.05), F, 32)
		"city_silo": # the big one: staves of clay under a brim and a cap, and two aerials
			var c := k.main; for q in 30: # it was painted once, and the sun got at it
				var a := q * TAU / 30.0; var f := Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 4.30, 0, cos(a) * 4.30)); k.bx(k.base, f, Vector3(0, 6.7, 0), Vector3(0.94, 13.4, 0.34), k.vary(c.lerp(k.extra, [0.0, 0.10, 0.85, 0.25, 0.0, 0.62][(q * 7 + q / 5) % 6]), 0.04), F, 0.05)
			turn(k, Vector3.ZERO, [[0.0, 4.95], [0.55, 4.90], [0.62, 4.5]], k.shade(c, 0.92), F, 36); for y: float in [4.5, 9.0]: turn(k, Vector3.ZERO, [[y - 0.13, 4.3], [y - 0.12, 4.64], [y + 0.12, 4.62], [y + 0.13, 4.3]], k.shade(c, 1.06), F, 36)
			turn(k, Vector3.ZERO, [[13.3, 4.4], [13.42, 5.62], [13.72, 5.70], [13.86, 5.5], [13.9, 4.6]], k.shade(c, 1.12), F, 36); turn(k, Vector3.ZERO, [[13.85, 4.55], [14.30, 4.50], [14.34, 4.95], [14.56, 4.95], [14.62, 4.4]], k.shade(c, 1.02), F, 36)
			k.base.soft = true; turn(k, Vector3.ZERO, [[14.55, 4.45], [15.3, 4.25], [16.1, 3.55], [16.8, 2.4], [17.2, 1.2], [17.35, 0.05]], k.shade(k.extra, 1.12), F, 36); k.base.soft = false
			for s in [-1, 1]: k.base.sweep([Vector3(s * 3.7, 15.5, 0.0), Vector3(s * 4.35, 15.62, 0.0)], 0.62, k.shade(c, 1.1), F, I, 16, 1); k.base.sweep([Vector3(s * 4.30, 15.61, 0.0), Vector3(s * 4.40, 15.63, 0.0)], 0.44, lamp("ffcf8a", 1.1), ON, I, 16, 1)
			for q in 12: var a := q * TAU / 12.0; k.bx(k.base, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 4.50, 14.08, cos(a) * 4.50)), Vector3.ZERO, Vector3(0.8, 0.22, 0.14), lamp("ffcf8a", 1.1), ON, 0.0)
			for q in 4: for y: float in [2.0, 6.0, 10.4]: var a := q * PI * 0.5 + y * 0.12; window(k, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 4.45, y, cos(a) * 4.45)), 0.62, 1.7)
			for q in 2: tube(k, [Vector3(-0.2 + q * 0.7, 17.1, 0), Vector3(-0.2 + q * 0.7, 21.4 - q * 1.5, 0)], 0.055, t, STEEL, 6, 1)
			bar(k, Vector3(-0.2, 21.45, 0), Vector3(0.18, 0.18, 0.18), lamp("ff4a3a", 2.5), ON, 0.0)
		"city_wall": # knee high to a house, chest high to a robot
			var L: float = [3.9, 2.6][v]; bar(k, Vector3(0, 0.50, 0), Vector3(L, 1.0, 0.44), k.vary(k.main), F, 0.08); bar(k, Vector3(0, 1.04, 0), Vector3(L + 0.1, 0.14, 0.58), k.shade(k.main, 1.10), F, 0.05); for q in 3: bar(k, Vector3((q - 1) * L * 0.33, 0.55, 0), Vector3(0.34, 0.34, 0.47), k.shade(k.main, 0.55), F, 0.0); if v == 1: jar(k, Vector3(-L * 0.5 - 0.4, 0, 0.1), 0.8, 0.32)
		"city_spoil": # what came out of the hole
			var P := []
			for j in 7:
				var row := []; var h: float = [-0.05, 0.42, 0.95, 1.38, 1.66, 1.80, 1.84][j]; var q: float = [3.3, 2.75, 2.15, 1.6, 1.05, 0.5, 0.02][j]
				for i in 18: var a := (i + 0.5 * (j % 2)) * TAU / 18.0; row.append(Vector3(cos(a), 0, sin(a) * 0.86) * q * (1.0 + 0.10 * sin(a * 2.0 + 0.8) + 0.05 * sin(a * 3.0 + j * 0.8) + r.randf_range(-0.025, 0.025)) + Vector3(0.25 * h, h + (r.randf_range(-0.05, 0.05) if j else 0.0), 0.12 * h))
				row.append(row[0]); P.append(row)
			for j in 6: for i in 18: var c := k.vary(Parts.solid("b8a2a4"), 0.02); Built.quad(k.base, P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i], Vector3(0, 0, 0), c, DUST)
			for q in 34: var a := r.randf() * TAU; var d := r.randf_range(0.6, 3.6); var s := r.randf_range(0.16, 0.52); var h := clampf(remap(d, 3.3, 2.15, -0.02, 0.95) if d > 2.15 else remap(d, 2.15, 0.5, 0.95, 1.80), 0.0, 1.8); bar(k, Vector3(cos(a), 0, sin(a) * 0.86) * d * (1.0 + 0.10 * sin(a * 2.0 + 0.8)) + Vector3(0.25 * h, h + s * 0.06, 0.12 * h), Vector3(s * 1.2, s * 0.7, s), k.vary(Parts.solid(STRATA[r.randi() % 8]), 0.1), PALE, 0.05, Vector3(r.randf(), r.randf() * TAU, r.randf()))
		"city_dome":
			var c := k.main; turn(k, Vector3.ZERO, [[0.0, 2.85], [0.4, 2.85], [0.42, 2.70]], k.shade(c, 1.1), F, 30); k.base.soft = true; turn(k, Vector3.ZERO, [[0.40, 2.70], [1.1, 2.62], [1.8, 2.25], [2.4, 1.55], [2.75, 0.7], [2.86, 0.03]], k.shade(k.extra if v else c, 1.05), F, 30); k.base.soft = false; turn(k, Vector3(0, 2.8, 0), [[0.0, 0.35], [0.4, 0.35], [0.42, 0.46], [0.5, 0.46], [0.9, 0.02]], k.shade(c, 1.1), F, 14)
			for q in 8: var a := q * TAU / 8.0; k.bx(k.base, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 2.62, 0.95, cos(a) * 2.62)), Vector3.ZERO, Vector3(0.36, 0.50, 0.14), lamp("ffcf8a", 0.9), ON, 0.02)
		"city_turret":
			var c := k.main; turn(k, Vector3.ZERO, [[0.0, 1.05], [3.0, 0.95], [3.05, 1.05]], c, F, 20); turn(k, Vector3.ZERO, [[3.05, 0.9], [3.08, 1.55], [3.22, 1.55], [3.26, 0.9]], k.shade(c, 1.1), F, 20); k.base.soft = true; turn(k, Vector3.ZERO, [[3.24, 0.98], [3.7, 0.92], [4.1, 0.66], [4.38, 0.05]], k.shade(k.extra, 1.05), F, 20); k.base.soft = false
			for q in 4: var a := q * PI * 0.5; window(k, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 1.01, 1.5, cos(a) * 1.01)), 0.42, 1.0)
		"city_jars": jar(k, Vector3(-0.3, 0, 0), 1.15, 0.52); jar(k, Vector3(0.7, 0, 0.3), 0.85, 0.40); jar(k, Vector3(0.25, 0, 0.75), 0.5, 0.24)
		"city_crates":
			for e: Array in CRATES[v]:
				var s: Vector3 = e[1]; var f := Transform3D(Basis(Vector3.UP, e[2]), e[0] + Vector3.UP * s.y * 0.5); var c := k.vary([Parts.solid("4a6a70"), Parts.solid("8a5a30"), Parts.solid("6a6e62")][r.randi() % 3], 0.1); k.bx(k.base, f, Vector3.ZERO, s - Vector3.ONE * 0.08, c, CLEAN, 0.03)
				for a in 4: var x := (0.5 if a % 2 else -0.5) * (s.x - 0.08); var z := (0.5 if a < 2 else -0.5) * (s.z - 0.08); k.bx(k.base, f, Vector3(x, 0, z), Vector3(0.10, s.y, 0.10), t, STEEL, 0.02)
				for y in [-1, 1]: for a in 2: k.bx(k.base, f, Vector3(0, y * (s.y * 0.5 - 0.05), (a - 0.5) * (s.z - 0.08)), Vector3(s.x, 0.10, 0.10), t, STEEL, 0.02); k.bx(k.base, f, Vector3((a - 0.5) * (s.x - 0.08), y * (s.y * 0.5 - 0.05), 0), Vector3(0.10, 0.10, s.z), t, STEEL, 0.02)
				k.decal([5, 6, 7][r.randi() % 3], 0, 0, 0.5, 0.5, f * Transform3D(Basis(), Vector3(0, 0, s.z * 0.5 - 0.04)), Color.WHITE, 0.012)
		"city_kiosk": # hot oil, two bolts a cup
			var c := Parts.solid(["a8402c", "2c6a66"][v]); bar(k, Vector3(0, 1.25, -1.15), Vector3(2.6, 2.5, 0.10), c, CLEAN, 0.02); for s in [-1, 1]: bar(k, Vector3(s * 1.25, 1.25, -0.5), Vector3(0.10, 2.5, 1.4), c, CLEAN, 0.02)
			bar(k, Vector3(0, 0.5, 0.45), Vector3(2.6, 1.0, 0.5), k.shade(c, 0.8), CLEAN, 0.04); bar(k, Vector3(0, 1.02, 0.45), Vector3(2.8, 0.06, 0.62), t); bar(k, Vector3(0, 1.4, -1.0), Vector3(2.3, 1.5, 0.2), k.shade(t, 0.8)); for q in 3: bar(k, Vector3(0, 1.0 + q * 0.5, -0.86), Vector3(2.2, 0.04, 0.3), t)
			for q in 12: bar(k, Vector3(-1.0 + (q % 6) * 0.4, 1.14 + (q / 6) * 0.5, -0.85), Vector3(0.16, 0.24, 0.16), k.vary(Parts.solid(["c8a020", "8a2a20", "3a6a70", "b0b0a0"][r.randi() % 4]), 0.2), CLEAN, 0.04, Vector3.ZERO, k.det)
			bar(k, Vector3(0, 2.58, 0.1), Vector3(3.2, 0.08, 2.8), t); bar(k, Vector3(0, 2.66, 0.1), Vector3(3.0, 0.05, 2.6), Parts.solid(SOLAR), Vector2(11, 0.2), 0.0); bar(k, Vector3(0, 2.50, 0.3), Vector3(2.2, 0.04, 0.08), lamp("ffc080", 1.8), ON, 0.0); bar(k, Vector3(0, 2.78, 1.44), Vector3(2.4, 0.44, 0.10), k.shade(c, 0.5), CLEAN)
			k.lamps.append([Vector3(0, 2.2, 0.8), 1.0, "ffb878"]); for q in 2: tube(k, [Vector3(-0.8 + q * 0.5, 1.05, 0.3), Vector3(-0.8 + q * 0.5, 1.45, 0.3)], 0.14, k.shade(t, 1.6), STEEL, 10, 1)
		"city_tub": # a tree in a box
			bar(k, Vector3(0, 0.30, 0), Vector3(1.7, 0.60, 1.7), k.vary(k.main), k.face, 0.05); bar(k, Vector3(0, 0.58, 0), Vector3(1.8, 0.08, 1.8), t); bar(k, Vector3(0, 0.60, 0), Vector3(1.5, 0.08, 1.5), Parts.solid("2a1e14"), Kit.EARTH, 0.0)
			var h := 2.7 if v else 2.2; tube(k, [Vector3(0, 0.5, 0), Vector3(0.08, h * 0.5, 0.05), Vector3(-0.04, h, 0)], [0.10, 0.075, 0.05], Parts.solid("5a4636"), Kit.BARK, 8, 4)
			for q in 26: var d := Vector3(r.randfn(), r.randfn() * 0.7, r.randfn()).normalized() * r.randf_range(0.35, 1.05); var s := r.randf_range(0.7, 1.2); k.grow([0, 4, 6][q % 3], Vector3(0, h + 0.35, 0) + d, s, s, Basis.looking_at(-d.normalized() if absf(d.normalized().y) < 0.95 else Vector3.BACK) * Basis(Vector3.BACK, r.randf() * TAU), r.randf_range(0.5, 1.0))
			green(k, 0, 0.62, 0.55, 1.3, 0.35)
		"city_bin":
			var c := k.vary(Parts.solid(["3a5a44", "5a4a3c"][v])); bar(k, Vector3(0, 0.66, -0.9), Vector3(1.9, 1.0, 1.1), c, CLEAN, 0.05); bar(k, Vector3(0, 1.20, -0.9), Vector3(1.96, 0.08, 1.16), k.shade(c, 0.7), STEEL, 0.02, Vector3(0.06, 0, 0)); for q in 4: bar(k, Vector3(-0.7 + q * 0.47, 0.66, -0.33), Vector3(0.07, 0.9, 0.06), k.shade(c, 0.8), STEEL, 0.01)
			for s in [-1, 1]: bar(k, Vector3(s * 0.8, 0.09, -0.9), Vector3(0.14, 0.18, 0.7), t); k.decal(7, 0, 0.7, 0.5, 0.5, Transform3D(Basis(), Vector3(0, 0, -0.35)), Color.WHITE, 0.03)
		"city_tank": # rain, kept for the gardens
			for q in 4: var a := q * PI * 0.5 + 0.785; bar(k, Vector3(cos(a) * 0.95, 0.5, sin(a) * 0.95), Vector3(0.14, 1.1, 0.14), t)
			bar(k, Vector3(0, 0.98, 0), Vector3(2.0, 0.10, 2.0), t); k.base.soft = true; k.base.sweep([Vector3(0, 1.02, 0), Vector3(0, 1.06, 0), Vector3(0, 3.36, 0), Vector3(0, 3.40, 0)], [1.0, 1.24, 1.24, 1.26], k.vary(Parts.solid("8a5a3c"), 0.1), RUST if v else Kit.BARK, I, 20, 1); k.base.soft = false
			for y: float in [1.35, 2.2, 3.05]: tube(k, [Vector3(0, y - 0.04, 0), Vector3(0, y + 0.04, 0)], 1.27, t, STEEL, 20, 1)
			k.base.sweep([Vector3(0, 3.38, 0), Vector3(0, 3.55, 0), Vector3(0, 3.98, 0)], [1.36, 1.10, 0.05], k.shade(t, 1.2), STEEL, I, 20, 1); tube(k, [Vector3(1.0, 1.0, 0.6), Vector3(1.2, 0.6, 0.7), Vector3(1.2, 0, 0.7)], 0.05, k.extra, RUST, 7, 3)
		"city_solar":
			var f := Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.95, 0)); for q in 3: k.bx(k.base, f, Vector3(q * 1.18 - 1.18, 0, 0), Vector3(1.12, 0.05, 2.1), Parts.solid(SOLAR), Vector2(11, 0.2), 0.0)
			for y: float in [-0.7, 0.7]: k.bx(k.base, f, Vector3(0, -0.06, y), Vector3(3.6, 0.07, 0.07), t, STEEL, 0.0)
			for s: float in [-1.2, 1.2]: Built.strut(k.base, Vector3(s, 0, -0.75), Vector3(s, 1.22, -0.64), 0.07, t); Built.strut(k.base, Vector3(s, 0, 0.65), Vector3(s, 0.62, 0.64), 0.07, t); Built.strut(k.base, Vector3(s, 0.05, 0.6), Vector3(s, 1.1, -0.62), 0.05, t)
		"city_vent":
			bar(k, Vector3(0, 0.80, 0), Vector3(2.2, 1.35, 1.6), k.vary(Parts.solid("8c9092"), 0.1), STEEL, 0.04); for s in [-1, 1]: bar(k, Vector3(s * 0.8, 0.08, 0), Vector3(0.16, 0.16, 1.7), t)
			for q in 9: bar(k, Vector3(0, 0.36 + q * 0.105, 0.81), Vector3(1.9, 0.04, 0.05), t, STEEL, 0.0, Vector3(0.6, 0, 0))
			tube(k, [Vector3(0, 1.46, 0), Vector3(0, 1.56, 0)], 0.62, t, STEEL, 16, 1); bar(k, Vector3(0, 1.565, 0), Vector3(1.05, 0.02, 0.10), k.shade(t, 1.6), STEEL, 0.0); bar(k, Vector3(0, 1.565, 0), Vector3(0.10, 0.02, 1.05), k.shade(t, 1.6), STEEL, 0.0)
		"city_hut": # the way up to the roof, locked
			bar(k, Vector3(0, 1.30, 0), Vector3(2.6, 2.6, 2.4), k.vary(k.main), k.face, 0.04); bar(k, Vector3(0, 2.66, 0), Vector3(2.9, 0.12, 2.7), t); bar(k, Vector3(0, 1.10, 1.21), Vector3(1.1, 2.1, 0.06), k.vary(k.extra), CLEAN, 0.02); bar(k, Vector3(0, 2.35, 1.28), Vector3(0.6, 0.08, 0.16), lamp("ffdca8", 1.6), ON, 0.0); k.decal(4, 0, 1.45, 0.5, 0.5, Transform3D(Basis(), Vector3(0, 0, 1.24)), Color.WHITE, 0.012)
			k.lamps.append([Vector3(0, 2.1, 1.9), 0.7, "ffdca8"]); tube(k, [Vector3(1.0, 2.7, -0.8), Vector3(1.0, 5.2, -0.8)], 0.03, t, STEEL, 5, 1); for y: float in [4.2, 4.7]: tube(k, [Vector3(0.5, y, -0.8), Vector3(1.5, y, -0.8)], 0.015, t, STEEL, 4, 1)

## A light under a ceiling or a walkway.
static func bulb(k: Kit) -> void:
	for s in [-1, 1]: bar(k, Vector3(s * 0.55, 0.13, 0), Vector3(0.03, 0.32, 0.03), k.trim, STEEL, 0.0)
	bar(k, Vector3(0, -0.02, 0), Vector3(1.5, 0.10, 0.26), k.trim, STEEL, 0.02); bar(k, Vector3(0, -0.085, 0), Vector3(1.36, 0.05, 0.16), off(k.lit, 1.9), ON, 0.0); for s in [-1, 1]: bar(k, Vector3(s * 0.72, -0.07, 0), Vector3(0.05, 0.12, 0.24), k.trim, STEEL, 0.0)

# ---------------------------------------------------------------- a hole in the ground

const STRATA := ["d9cdc4", "c6b0a6", "e6d9cc", "b79f98", "dcb698", "cfc2bd", "a88f8c", "e0c4b0"]
static var _beds: Array = [] # layers of the rock: [from, to, how far they stand out, colour]
static func beds() -> Array:
	if _beds.is_empty():
		var r := RandomNumberGenerator.new(); r.seed = 19; var y := 0.0; var last := -1
		while y < 40.0:
			var h: float = [0.22, 0.38, 0.60, 0.95, 1.30][r.randi() % 5]; var q := r.randi() % STRATA.size(); q = (q + 3) % STRATA.size() if q == last else q
			_beds.append([y, y + h, r.randf_range(0.02, 0.22) if h > 0.3 else r.randf_range(0.0, 0.05), q]); last = q; y += h
	return _beds

## Rock as it was cut: layers that run on round the shaft from piece to piece, storey by storey.
static func hewn(k: Kit, l: int, v: int) -> void:
	var r := k.rng; var y0 := l * T; var xs := []; for i in 8: xs.append(-2.0 + i * 4.0 / 7.0 + (r.randf_range(-0.16, 0.16) if i > 0 and i < 7 else 0.0))
	var line := func(y: float) -> Array:
		var o := []; for i in 8: o.append(y + (r.randf_range(-0.07, 0.07) if i > 0 and i < 7 and y > 0.05 and y < T - 0.05 else 0.0))
		return o
	var low: Array = line.call(0.0); var was := -1.0
	for e: Array in beds():
		if e[1] <= y0 + 0.001 or e[0] >= y0 + T - 0.001: continue
		var top: Array = line.call(minf(T if l < 3 else T - 0.05, float(e[1]) - y0)); var d := []; for i in 8: d.append(float(e[2]) + (r.randf_range(-0.04, 0.09) if i > 0 and i < 7 else 0.0))
		var c := Parts.solid(STRATA[e[3]]).lerp(k.main, 0.30)
		for i in 7:
			var a := Vector3(xs[i], low[i], d[i]); var b := Vector3(xs[i + 1], low[i + 1], d[i + 1]); var p := Vector3(xs[i + 1], top[i + 1], d[i + 1]); var q := Vector3(xs[i], top[i], d[i]); var t := k.vary(c, 0.07)
			Built.quad(k.base, a, b, p, q, Vector3(0, (a.y + p.y) * 0.5, -9), t, PALE)
			Built.quad(k.base, Vector3(a.x, a.y, -0.02), Vector3(b.x, b.y, -0.02), b, a, Vector3(0, a.y + 9.0, 0), k.shade(t, 0.7), PALE); Built.quad(k.base, Vector3(q.x, q.y, -0.02), Vector3(p.x, p.y, -0.02), p, q, Vector3(0, q.y - 9.0, 0), k.shade(t, 1.05), PALE)
		for i: int in [0, 7]: Built.quad(k.base, Vector3(xs[i], low[i], -0.02), Vector3(xs[i], low[i], d[i]), Vector3(xs[i], top[i], d[i]), Vector3(xs[i], top[i], -0.02), Vector3(0, low[i], 0), c, PALE)
		low = top
	match v: # what the diggers left
		1: for q in 5: var p := Vector3(r.randf_range(-1.6, 1.6), r.randf_range(0.7, 3.9), 0.13); bar(k, p, Vector3(0.05, r.randf_range(0.5, 1.1), 0.16), k.shade(k.main, 0.62), PALE, 0.0, Vector3(0, 0, r.randf_range(-0.5, 0.5))) # strokes of a pick
		2: Wild.creeper(k, Vector3(r.randf_range(-1.2, 1.2), 4.1, 0.20), r.randf_range(0.6, 1.2), Vector3.BACK, 0.45)
		3: for q in 3: Wild.creeper(k, Vector3(r.randf_range(-1.5, 1.5), r.randf_range(2.6, 4.2), 0.20), r.randf_range(0.8, 1.9), Vector3.BACK, 0.5)
		4: for q in 7: var w := r.randf_range(0.3, 1.0); bar(k, Vector3(r.randf_range(-1.4, 1.4), r.randf_range(0.4, 4.0), 0.10), Vector3(w, r.randf_range(0.16, 0.42), r.randf_range(0.14, 0.34)), k.vary(Parts.solid(STRATA[r.randi() % 8]).lerp(k.main, 0.3), 0.08), PALE, 0.06, Vector3(r.randf_range(-0.2, 0.2), r.randf_range(-0.2, 0.2), r.randf_range(-0.12, 0.12))) # lumps the pick went round
	if l == 3: # the collar at the top
		for q in 5: bar(k, Vector3(-1.6 + q * 0.8, T - 0.28, 0.10), Vector3(0.77, 0.54, 0.42), k.vary(k.shade(k.main, 0.92), 0.10), Kit.SLAB, 0.05)
		for q in 4: bar(k, Vector3(-1.5 + q * 1.0, T - 0.80, 0.08), Vector3(0.97, 0.46, 0.34), k.vary(k.shade(k.main, 0.84), 0.10), Kit.SLAB, 0.05)
		if v in [0, 3]: for q in 4: Wild.creeper(k, Vector3(r.randf_range(-1.8, 1.8), T + 0.05, 0.36), r.randf_range(1.2, 3.0), Vector3.BACK, 0.6)

## A way into the rock: two posts and a beam, and the wall round them.
static func portal(k: Kit) -> void:
	var c := Parts.solid(STRATA[0]).lerp(k.main, 0.4); var wood := Parts.solid("8a6040"); var h := T
	for s: float in [1.0, -1.0]: # both faces
		var n := k.base.v.size(); wall(k, [[-1.44, 1.44, 0.0, 3.3]], k.shade(c, 0.96), PALE, 0.0 if s < 0.0 else 0.30, 0.0, h)
		for i in range(n, k.base.v.size()):
			var p := k.base.v[i]
			if s > 0.0: k.base.v[i].z += 0.28
			else: k.base.v[i] = Vector3(-p.x, p.y, -0.02); k.base.n[i] = Vector3(-k.base.n[i].x, k.base.n[i].y, -k.base.n[i].z)
	for s in [-1, 1]: bar(k, Vector3(s * 1.50, 1.65, 0.13), Vector3(0.26, 3.3, 0.52), k.vary(wood, 0.15), Kit.BARK, 0.02); bar(k, Vector3(s * 1.15, 2.95, 0.13), Vector3(0.16, 0.95, 0.20), k.vary(wood, 0.15), Kit.BARK, 0.02, Vector3(0, 0, s * -0.80)); bar(k, Vector3(s * 1.5, 0.05, 0.13), Vector3(0.46, 0.12, 0.62), Parts.solid("a89a92"), Kit.SLAB, 0.03)
	bar(k, Vector3(0, 3.42, 0.13), Vector3(3.7, 0.28, 0.56), k.vary(wood, 0.15), Kit.BARK, 0.02); for q in 4: bar(k, Vector3(-1.4 + q * 0.95, 3.86 + k.rng.randf_range(-0.05, 0.05), 0.13), Vector3(0.9, 0.44, 0.50), k.vary(k.shade(c, 0.9), 0.12), PALE, 0.06)
	bar(k, Vector3(0, 3.24, -0.13), Vector3(0.44, 0.07, 0.10), lamp("ffc27a", 1.7), ON, 0.0); bar(k, Vector3(0, 3.24, 0.39), Vector3(0.44, 0.07, 0.10), lamp("ffc27a", 1.7), ON, 0.0)

static func dirt(k: Kit, v: int) -> void: # trodden floor of the diggings
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); var r := k.rng; var c := Parts.solid("b8a094"); k.base.plate(0, 0, 4, 4, 0.0, 0.0, c, DUST, up)
	for q in 5 + v * 3: var s := r.randf_range(0.10, 0.34); bar(k, Vector3(r.randf_range(-1.9, 1.9), s * 0.16, r.randf_range(-1.9, 1.9)), Vector3(s * 1.3, s * 0.6, s), k.vary(Parts.solid(STRATA[r.randi() % 8]), 0.1), PALE, 0.03, Vector3(r.randf_range(-0.2, 0.2), r.randf() * TAU, r.randf_range(-0.2, 0.2)))
	if v == 1: for q in 5: bar(k, Vector3(-0.9 + q * 0.42, 0.03, r.randf_range(-0.2, 0.2)), Vector3(0.36, 0.06, 3.6), k.vary(Parts.solid("9a7450"), 0.2), Kit.BARK, 0.01, Vector3(0, r.randf_range(-0.02, 0.02), 0)) # duckboards
	if v == 2: for q in 3: k.base.plate(r.randf_range(-1.1, 1.1), r.randf_range(-1.1, 1.1), r.randf_range(0.9, 1.5), r.randf_range(0.8, 1.2), 0.010 + q * 0.009, 0.02, k.vary(Parts.solid(STRATA[0]), 0.1), Kit.SLAB, up)

## Three planks on two brackets, a ledge to stand on. The wall is behind it, the drop at +z.
static func ledge(k: Kit, v: int) -> void:
	var r := k.rng; var wood := Parts.solid("a87a50"); var dark := Parts.solid("7a5236")
	for q in 5: bar(k, Vector3(r.randf_range(-0.05, 0.05), -0.05, 0.18 + q * 0.345), Vector3(3.94 - r.randf() * 0.14, 0.10, 0.32), k.vary(wood, 0.18), Kit.BARK, 0.015)
	bar(k, Vector3(0, -0.20, 1.60), Vector3(3.9, 0.20, 0.18), k.vary(dark, 0.1), Kit.BARK, 0.02); bar(k, Vector3(0, -0.05, 1.765), Vector3(3.9, 0.09, 0.03), Parts.solid("d8a030"), CLEAN, 0.0) # a painted edge, to be seen from below
	for s: float in [-1.45, 1.45]:
		bar(k, Vector3(s, -0.21, 0.84), Vector3(0.20, 0.22, 1.68), dark, Kit.BARK, 0.02); bar(k, Vector3(s, -1.18, 0.24), Vector3(0.22, 2.3, 0.18), dark, Kit.BARK, 0.02)
		k.base.sweep([Vector3(s, -2.05, 0.30), Vector3(s, -0.32, 1.52)], 0.095, k.vary(dark, 0.1), Kit.BARK, I, 7, 1); k.base.sweep([Vector3(s, -1.10, 0.28), Vector3(s, -0.32, 0.86)], 0.06, k.vary(dark, 0.1), Kit.BARK, I, 7, 1)
		for y: float in [-0.35, -1.95]: bar(k, Vector3(s, y, 0.28), Vector3(0.32, 0.12, 0.16), Parts.solid("4a443e"), RUST, 0.01); k.det.bolt(Vector3(s, y, 0.37), 0.04, Parts.solid("8a8078"), STEEL, I)
	if v == 1: tube(k, [Vector3(0.9, -0.02, 1.5), Vector3(1.0, -0.5, 1.78), Vector3(0.95, -1.4, 1.80)], 0.025, Parts.solid("c8b090"), Kit.BARK, 5, 4, k.det)
	if v == 2: jar(k, Vector3(-1.6, 0.0, 0.42), 0.5, 0.18)

## What hangs in the shaft and stands at its mouth: the hoist, painted arrows where the wall jumps start, pipes, lamps.
static func shaft(y: City) -> void:
	var wood := Parts.solid("7a5236"); var iron := Parts.solid("4a443e")
	for op: Array in y.P.ops:
		if not op[0] in ["hook", "mark", "pipe", "lantern"]: continue
		var k := Kit.new(y.a._theme("cut"), 3)
		if op[0] == "hook":
			var p := y.at(op[1], op[2], op[3]); var w: float = op[6]; var f := Transform3D(Basis(Vector3(-w, 0, 0), Vector3.UP, Vector3(0, 0, -w)), Vector3(p.x, y.R * y.T, p.z)); var L := y.R * y.T - p.y; var far := 4.0 # x runs out over the hole from the rim
			for z: float in [-0.42, 0.42]:
				k.bx(k.base, f, Vector3(-far - 1.6, 1.45, z), Vector3(0.24, 2.9, 0.24), wood, Kit.BARK, 0.02); k.bx(k.base, f, Vector3(-far + 0.6, 2.75, z), Vector3(7.2, 0.22, 0.20), wood, Kit.BARK, 0.02); Built.strut(k.base, f * Vector3(-far - 1.5, 0.9, z), f * Vector3(-1.6, 2.68, z), 0.16, wood); Built.strut(k.base, f * Vector3(-far - 4.2, 0.0, z), f * Vector3(-far - 1.7, 2.7, z), 0.16, wood)
				k.bx(k.base, f, Vector3(-far - 1.6, 0.10, z), Vector3(0.7, 0.24, 0.5), Parts.solid("a89a92"), Kit.SLAB, 0.04)
			y.a._hit(_boxed(Vector3(0.9, 2.9, 1.2)), f * Transform3D(Basis(), Vector3(-far - 1.6, 1.45, 0)))
			k.base.sweep([Vector3(-far - 3.0, 0.72, -0.75), Vector3(-far - 3.0, 0.72, 0.75)], 0.34, k.shade(wood, 1.2), Kit.BARK, f, 14, 1); for z: float in [-0.75, 0.75]: k.base.sweep([Vector3(-far - 3.0, 0.72, z - 0.04), Vector3(-far - 3.0, 0.72, z + 0.04)], 0.52, iron, RUST, f, 16, 1); k.bx(k.base, f, Vector3(-far - 3.0, 0.36, z * 1.15), Vector3(0.5, 0.72, 0.10), wood, Kit.BARK, 0.02)
			k.base.sweep([Vector3(0, 2.72, -0.10), Vector3(0, 2.72, 0.10)], 0.30, iron, RUST, f, 16, 1); k.base.sweep([Vector3(-far - 3.0, 1.05, 0), Vector3(-0.1, 3.0, 0)], 0.028, Parts.solid("2c2622"), STEEL, f, 5, 1); k.base.sweep([Vector3(0, 2.7, 0), Vector3(0, -L + 0.55, 0)], 0.030, Parts.solid("2c2622"), STEEL, f, 5, 1)
			var at := Vector3(0, -L, 0); k.bx(k.base, f, at + Vector3(0, 0.52, 0), Vector3(0.26, 0.34, 0.20), Parts.solid("d8a030"), CLEAN, 0.04) # the block, the hook and the ring one grabs
			k.base.sweep([at + Vector3(0, 0.38, 0), at + Vector3(0, 0.18, 0), at + Vector3(0.16, 0.02, 0), at + Vector3(0.10, -0.18, 0), at + Vector3(-0.10, -0.16, 0), at + Vector3(-0.17, 0.0, 0)], [0.055, 0.06, 0.06, 0.055, 0.045, 0.02], iron, STEEL, f, 8, 5)
			var ring := []; for q in 21: ring.append(at + Vector3(0.0, -0.52, 0) + Vector3(cos(q * TAU / 20.0) * 0.36, sin(q * TAU / 20.0) * 0.36, 0))
			k.base.sweep(ring, 0.045, lamp("ffb84a", 1.5), ON, f, 7, 1)
			y.glow_at(f * (at + Vector3(0, -0.5, 0)), Color("ffb84a"), 1.6, 9.0)
		elif op[0] == "mark": # chevrons, each a little fainter: ["mark", height in storeys, x, z, side]
			var w: Vector2i = City.SIDES[op[4]]; var f := Transform3D(City.turned(-w), y.at(op[1], op[2], op[3]) + Vector3(w.x, 0, w.y) * 2.0)
			for q in 3: for s: float in [-1.0, 1.0]: k.bx(k.base, f, Vector3(s * 0.27, 1.0 + q * 0.52, 0.27), Vector3(0.72, 0.17, 0.02), Parts.solid("e8a83a").lerp(k.main, q * 0.22), CLEAN, 0.0, Vector3(0, 0, -s * 0.62))
		elif op[0] == "pipe": # up a corner of the shaft, for the water there wasn't: ["pipe", x, z, dx, dz]
			for q in 2: var x := y.at(0, op[1], op[2]) + Vector3(op[3] * (1.66 - q * 0.26), 0, op[4] * (1.66 + q * 0.02)); var c: Color = [Parts.solid("8a4a34"), Parts.solid("6a6a60")][q]; var top := y.R * y.T + 0.9; k.base.sweep([x, x + Vector3.UP * top], [0.11, 0.07][q], c, RUST, I, 10, 1); for h in int(top / 2.2): k.base.sweep([x + Vector3.UP * (1.0 + h * 2.2), x + Vector3.UP * (1.16 + h * 2.2)], [0.15, 0.10][q], k.shade(c, 0.7), RUST, I, 10, 1)
		elif op[0] == "lantern": # on a bracket: ["lantern", height in storeys, x, z, side]
			var w: Vector2i = City.SIDES[op[4]]; var f := Transform3D(City.turned(-w), y.at(op[1], op[2], op[3]) + Vector3(w.x, 0, w.y) * 2.0); k.bx(k.base, f, Vector3(0, 2.75, 0.27), Vector3(0.06, 0.06, 0.78), iron, STEEL, 0.0); k.bx(k.base, f, Vector3(0, 2.52, 0.10), Vector3(0.16, 0.62, 0.30), iron, RUST, 0.02); Built.strut(k.base, f * Vector3(0, 2.36, 0.20), f * Vector3(0, 2.74, 0.50), 0.045, iron)
			k.bx(k.base, f, Vector3(0, 2.40, 0.58), Vector3(0.22, 0.34, 0.22), lamp("ffc27a", 1.9), ON, 0.02); for h: float in [2.20, 2.60]: k.bx(k.base, f, Vector3(0, h, 0.58), Vector3(0.30, 0.06, 0.30), iron, STEEL, 0.01); if op.size() > 5: y.glow_at(f * Vector3(0, 2.3, 0.9), Color("ffc07a"), op[5], 8.5)
		y.a._show(k, I, "")
static func _boxed(s: Vector3) -> BoxShape3D: var b := BoxShape3D.new(); b.size = s; return b

## Neon: a board that sticks out over the street with the words on both sides. what: words, storey, x, z, side the wall is on, shape, colour.
static func sign(y: City, op: Array) -> void:
	var words: String = op[1]; var w: Vector2i = City.SIDES[op[5]]; var tone := Color(op[7]); var glow := tone.srgb_to_linear() * 2.2; glow.a = 1.0; var tall: bool = op[6] == "tall"; var k := Kit.new(y.a.cfg, hash(words)); var out_ := Vector3(-w.x, 0, -w.y); var f := Transform3D(Basis(out_, Vector3.UP, out_.cross(Vector3.UP)), y.at(op[2], op[3], op[4]) - out_ * 2.0)
	var font: Font = load("res://fonts/Selawik-Bold.ttf"); var n := words.length(); var step := 0.78; var s := Vector2(0.92, n * step + 0.35) if tall else Vector2(minf(3.4, n * 0.34 + 0.5), 0.72); var mid := Vector3(0.35 + s.x * 0.5, 2.2 if tall else 3.62, 0)
	k.bx(k.base, I, mid, Vector3(s.x, s.y, 0.16), Parts.solid("101218"), STEEL, 0.02); var c := Parts.glow(op[7], 0.75)
	for q: Array in [[Vector3(0, s.y * 0.5, 0), Vector3(s.x + 0.05, 0.035, 0.20)], [Vector3(0, -s.y * 0.5, 0), Vector3(s.x + 0.05, 0.035, 0.20)], [Vector3(s.x * 0.5, 0, 0), Vector3(0.035, s.y, 0.20)], [Vector3(-s.x * 0.5, 0, 0), Vector3(0.035, s.y, 0.20)]]: k.bx(k.base, I, mid + q[0], q[1], c, Vector2(29, 0.7 if hash(words) % 4 == 0 else 0.0), 0.0)
	for q in ([-0.4, 0.4] if tall else [-0.3, 0.3]): k.bx(k.base, I, Vector3(0.2, mid.y + s.y * q, 0), Vector3(0.5, 0.06, 0.06), k.trim, STEEL, 0.0)
	y.a._show(k, f, ""); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = glow.lerp(Color(1.3, 1.3, 1.3), 0.16)
	var t := TextMesh.new(); t.font = font; t.font_size = 48; t.depth = 0.02; t.curve_step = 1.5; t.text = "\n".join(words.split("")) if tall else words; t.line_spacing = -14.0 if tall else 0.0; t.pixel_size = (0.66 if tall else 0.50) / 48.0; t.material = m
	for sg in [-1, 1]:
		var mi := MeshInstance3D.new(); mi.mesh = t; mi.transform = f * Transform3D(Basis(Vector3.UP, 0.0 if sg > 0 else PI), mid + Vector3(0, 0, sg * 0.10)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var b := t.get_aabb(); var room := s - Vector2(0.16, 0.12); var z := minf(1.0, minf(room.x / maxf(b.size.x, 0.01), room.y / maxf(b.size.y, 0.01))); mi.transform = mi.transform * Transform3D(Basis.from_scale(Vector3(z, z, 1.0)), Vector3.ZERO) * Transform3D(Basis(), -b.get_center() * Vector3(1, 1, 0)); mi.visibility_range_end = 90.0; y.a.add_child(mi)
	y.glow_at(f * (mid + Vector3(s.x * 0.5 + 0.5, 0, 0)), tone, 1.7, 10.0)

static func draw(k: Kit, what: String, v: int) -> void:
	if k.finish == "alloy": Citadel.draw(k, what, v); return
	if Plant.draw(k, what, v): return
	if what.begins_with("city_hewn"): hewn(k, int(what.right(1)), v); return
	match what:
		"city_dirt": dirt(k, v)
		"city_ledge": ledge(k, v)
		"city_flat": flat(k, v)
		"city_shop": shop(k, v)
		"city_in": inner(k, v)
		"city_door": door(k, false)
		"city_sill": door(k, true)
		"city_road": road(k, v)
		"city_tile": tile(k, v)
		"city_roof": roof(k, v)
		"city_deck": deck(k, v)
		"city_lid": lid(k, v)
		"city_brace": brace(k)
		"city_rail": rail(k, v)
		"city_lip": lip(k)
		"city_curb": curb(k)
		"city_parapet": parapet(k)
		"city_stair": stair(k)
		"city_bulb": bulb(k)
		_: thing(k, what, v)

# ---------------------------------------------------------------- across the street, and behind it all

## Cables from house to house with little lamps on them.
static func lines(y: City) -> void:
	var r := RandomNumberGenerator.new(); r.seed = y.a.cfg.seed + 5; var b := Parts.Builder.new(); var tones: Array = y.P.get("bulbs", ["ffb86a", "ffd8a0", "ff7a9a", "6ad8ff"]); var made := 0
	for l in range(maxi(1, y.R), y.L + 1):
		for z in y.H:
			for x in y.W:
				for w: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var c := Vector2i(x, z); if y.on[l][y.ix(c)] != City.AIR or not y.solid(l, c - w) or not y.inside(c - w) or r.randf() > 0.20: continue
					var n := 0; var e := c; while y.inside(e) and y.stands(l, e) == City.AIR and not y.solid(l, e): e += w; n += 1
					if n < 2 or n > 5 or not y.inside(e) or not y.solid(l, e): continue
					var side := Vector3(-w.y, 0, w.x) * r.randf_range(-1.4, 1.4); var out_ := Vector3(w.x, 0, w.y); var h := r.randf_range(1.2, 3.8); var p := y.pos(l, c) - out_ * 2.0 + side + Vector3.UP * h; var q := y.pos(l, e) - out_ * 2.0 + side * r.randf_range(-0.6, 1.0) + Vector3.UP * r.randf_range(1.4, 3.8); var sag := n * r.randf_range(0.16, 0.32); var pts := [p - out_ * 0.3 + Vector3.UP * 0.05]
					for i in 9: var t := i / 8.0; pts.append(p.lerp(q, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
					pts.append(q + out_ * 0.3 + Vector3.UP * 0.05); b.sweep(pts, 0.014, Parts.solid("0c0d10"), STEEL, I, 4, 1); made += 1; var tone: String = tones[r.randi() % tones.size()]
					if r.randf() < 0.62: for i in n * 4: # lanterns, or bare bulbs
						var t := (i + 0.5) / (n * 4.0); var at := p.lerp(q, t) + Vector3.DOWN * (sag * 4.0 * t * (1.0 - t) + 0.10); b.loft([[-0.07, 0.03, 0.03, 0.01], [-0.02, 0.055, 0.055, 0.02], [0.05, 0.03, 0.03, 0.01]], Parts.glow(tone, 1.6), ON, Transform3D(Basis(), at))
	if b.v.size(): var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = y.a._build_mat(""); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; y.a.add_child(mi)

static func window(k: Kit, f: Transform3D, w: float, h: float) -> void: # a small round-headed light in a curved wall
	k.bx(k.base, f, Vector3(0, h * 0.5 - w * 0.25, 0.0), Vector3(w, h - w * 0.5, 0.10), lamp("ffc27a", 0.75), ON, 0.0); k.base.loft([[-0.05, w * 0.5, w * 0.5, w * 0.3], [0.05, w * 0.5, w * 0.5, w * 0.3]], lamp("ffc27a", 0.75), ON, f * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, h - w * 0.5, 0))); k.bx(k.base, f, Vector3(0, -w * 0.05 - 0.06, 0.06), Vector3(w * 1.5, 0.10, 0.22), k.shade(k.main, 1.1), k.face, 0.02)
	k.bx(k.base, f, Vector3(0, h * 0.5, 0.06), Vector3(0.04, h, 0.04), k.trim, STEEL, 0.0); k.bx(k.base, f, Vector3(0, h * 0.45, 0.06), Vector3(w, 0.04, 0.04), k.trim, STEEL, 0.0)

## A lantern on a long chain, from an arm at the rim: ["hang", storey, x, z, side the arm is on, how far down].
static func hang(y: City, op: Array) -> void:
	var w: Vector2i = City.SIDES[op[4]]; var out_ := Vector3(-w.x, 0, -w.y); var f := Transform3D(Basis(out_, Vector3.UP, out_.cross(Vector3.UP)), y.at(op[1], op[2], op[3]) - out_ * 2.0); var k := Kit.new(y.a.cfg, 3); var L: float = op[5]; var wood := k.trim
	for z: float in [-0.35, 0.35]: k.bx(k.base, f, Vector3(1.4, 0.55, z), Vector3(5.2, 0.20, 0.18), wood, Kit.BARK, 0.02)
	k.bx(k.base, f, Vector3(-0.9, 0.2, 0), Vector3(0.5, 0.9, 1.1), Parts.solid("a89282"), Kit.SLAB, 0.05); k.base.sweep([Vector3(3.6, 0.55, -0.5), Vector3(3.6, 0.55, 0.5)], 0.24, k.shade(k.trim, 0.7), STEEL, f, 12, 1)
	for q in int(L / 0.22): k.bx(k.base, f, Vector3(3.84, 0.4 - q * 0.22, 0), Vector3(0.03, 0.20, 0.10) if q % 2 else Vector3(0.10, 0.20, 0.03), k.shade(k.trim, 0.6), STEEL, 0.0)
	var at := Vector3(3.84, 0.2 - L, 0); k.base.sweep([at + Vector3(0, 0.25, 0), at + Vector3(0.0, 0.0, 0), at + Vector3(0.18, -0.25, 0), at + Vector3(0.05, -0.48, 0), at + Vector3(-0.18, -0.36, 0)], [0.05, 0.06, 0.06, 0.05, 0.02], k.shade(k.trim, 0.8), STEEL, f, 8, 4)
	var g := f * Transform3D(Basis(), at + Vector3(0.05, -0.95, 0)); k.base.loft([[-0.42, 0.20, 0.20, 0.06], [-0.34, 0.26, 0.26, 0.06], [0.28, 0.26, 0.26, 0.06], [0.44, 0.08, 0.08, 0.02]], k.shade(k.trim, 0.7), STEEL, g); k.base.loft([[-0.30, 0.275, 0.22, 0.02], [0.24, 0.275, 0.22, 0.02]], lamp("ffb860", 2.2), ON, g); k.base.loft([[-0.30, 0.22, 0.275, 0.02], [0.24, 0.22, 0.275, 0.02]], lamp("ffb860", 2.2), ON, g)
	y.a._show(k, I, ""); y.glow_at(g.origin, Color("ffb860"), 2.4, 11.0)

## The ground the hole was dug in, and the town going on in the distance.
static func plain(y: City) -> void:
	if not y.P.has("rim"): return
	var h: float = int(y.P.rim) * y.T; var b := Parts.Builder.new(); var k := Kit.new(y.a._theme("cut"), 21); var X := y.W * 2.0; var Z := y.H * 2.0; var F := 900.0; var c := Parts.solid(DUSTY)
	for e: Array in [[-F, -F, F, -Z], [-F, Z, F, F], [-F, -Z, -X, Z], [X, -Z, F, Z]]: Built.quad(b, Vector3(e[0], h - 0.02, e[1]), Vector3(e[2], h - 0.02, e[1]), Vector3(e[2], h - 0.02, e[3]), Vector3(e[0], h - 0.02, e[3]), Vector3(0, -99, 0), c, DUST)
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = y.a._build_mat("cut"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; y.a.add_child(mi)
	var r := RandomNumberGenerator.new(); r.seed = 8
	for q in 34:
		var a := r.randf() * TAU; var d := 62.0 + 170.0 * pow(r.randf(), 1.4); var th: String = ["rosa", "ocker", "chalk"][r.randi() % 3]; var at := Vector3(sin(a) * d, h, cos(a) * d); var s := r.randf_range(1.0, 1.9); var f := Transform3D(Basis(Vector3.UP, r.randi() % 4 * PI * 0.5).scaled(Vector3.ONE * s), at); var what: String = ["tower", "house", "house", "dome"][r.randi() % 4]; var kk := Kit.new(y.a._theme(th), q)
		if what == "house":
			bar(kk, Vector3(0, 2.2, 0), Vector3(10, 4.4, 7), kk.main, kk.face, 0.1); bar(kk, Vector3(0, 4.5, 0), Vector3(11.4, 0.4, 8.4), kk.shade(kk.main, 1.1), kk.face, 0.08); for x in 4: window(kk, Transform3D(Basis(), Vector3(x * 2.4 - 3.6, 1.6, 3.52)), 0.7, 1.7)
			var n := kk.base.v.size(); thing(kk, "city_dome", q % 2); var m := kk.base.v.size(); thing(kk, "city_turret", 0); for i in range(n, kk.base.v.size()): kk.base.v[i] += Vector3(-2.2 if i < m else 3.6, 4.6, 0)
		else: thing(kk, "city_" + what, q % 2)
		y.a._show(kk, f, th, {base = kk.base.done(), det = null, dec = null, vine = null}, true)

## Towers all round, rows of lit windows, lamps on their tops.
static func skyline(y: City) -> void:
	if not y.P.has("towers"): return
	var t: Dictionary = y.P.towers; var r := RandomNumberGenerator.new(); r.seed = y.a.cfg.seed + 9; var b := Parts.Builder.new(); var near := maxf(y.W, y.H) * City.C * 0.5
	for q in int(t.n):
		var a := (q + r.randf_range(-0.3, 0.3)) / float(t.n) * TAU * 3.0; var d := near + 16.0 + (q / float(t.n)) * float(t.deep) + r.randf() * 10.0; var h := r.randf_range(t.high[0], t.high[1]) * (0.75 + 0.5 * q / float(t.n)); var w := r.randf_range(12.0, 24.0); var e := r.randf_range(12.0, 24.0); var f := Transform3D(Basis(Vector3.UP, roundf(a / (PI * 0.5)) * PI * 0.5 + r.randf_range(-0.12, 0.12)), Vector3(sin(a) * d, 0, cos(a) * d)); var c := off(Parts.solid(t.cols[q % t.cols.size()]), t.get("lit", 1.0)); var m := Vector2(30, r.randf())
		var y0 := 0.0
		for s in 1 + r.randi() % 3: # stepped back as they go up
			var hh: float = h * [1.0, 0.24, 0.16][s]; Built.cube(b, f, Vector3(0, y0 + hh * 0.5, 0), Vector3(w, hh, e), c, m); y0 += hh; w *= 0.72; e *= 0.72
		if r.randf() < 0.7: Built.cube(b, f, Vector3(0, y0 + 5.0, 0), Vector3(0.4, 10.0, 0.4), Parts.solid("20242a"), STEEL); Built.cube(b, f, Vector3(0, y0 + 10.2, 0), Vector3(0.9, 0.9, 0.9), Parts.glow("ff3a2a", 3.0), ON)
		if r.randf() < 0.45: Built.cube(b, f, Vector3(w * 0.7 + 0.1, h * r.randf_range(0.45, 0.8), 0), Vector3(0.9, r.randf_range(8.0, 18.0), 5.0), Parts.glow(["ff4a8a", "3affd0", "5ab8ff", "ffb03a"][r.randi() % 4], 0.9), ON)
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = y.a._build_mat(""); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; y.a.add_child(mi)
