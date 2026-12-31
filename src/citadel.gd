class_name Citadel
## Meridian: a fortress somebody hung over a gorge and never came back for. City lays it out from its plan; the pieces are drawn here: big
## slabs with cut corners, panels set back between them, and one thin line of light that says whose side this is.

const T := 4.5; const I := Transform3D.IDENTITY; const ON := Vector2(29, 0.0); const ALLOY := Vector2(33, 0.0); const DARK := Kit.STEEL
const WARD := 16 # the layer of the barriers of light: they stop robots, and nothing that is fired
const UP := Transform3D(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, Vector3.ZERO) # a plate laid flat, facing up

static func bar(k: Kit, at: Vector3, s: Vector3, c: Color, m := ALLOY, bev := 0.0, rot := Vector3.ZERO, b: Parts.Builder = null) -> void: Facade.bar(k, at, s, c, m, bev, rot, b)
static func lit(k: Kit, e := 1.0) -> Color: return Facade.off(k.lit, e)
## One section that runs on from piece to piece: points [y, z] from the bottom up, and what lies in front of them is outside.
static func run(b: Parts.Builder, sec: Array, x0: float, x1: float, c: Color, m := ALLOY, f := I) -> void:
	for i in sec.size() - 1:
		var p := Vector2(sec[i][0], sec[i][1]); var q := Vector2(sec[i + 1][0], sec[i + 1][1]); var d := (q - p).normalized(); var mid := (p + q) * 0.5 - Vector2(-d.y, d.x)
		Built.quad(b, Vector3(x0, p.x, p.y), Vector3(x1, p.x, p.y), Vector3(x1, q.x, q.y), Vector3(x0, q.x, q.y), Vector3((x0 + x1) * 0.5, mid.x, mid.y), c, m, f)

# ---------------------------------------------------------------- what you bump into

static func solid(rec: Dictionary, what: String, _v: int) -> bool:
	match what:
		"city_m_slab": Built.box(rec, Vector3(0, 0.55, 0), Vector3(3.1, 1.1, 0.80))
		"city_m_fin": Built.box(rec, Vector3(0, 2.0, 0), Vector3(3.3, 4.0, 0.80))
		"city_m_dais": pass
		_: return false
	return true

# ---------------------------------------------------------------- what is seen

static func draw(k: Kit, what: String, v: int) -> bool:
	match what:
		"city_flat": wall(k, v)
		"city_shop": pier(k, v)
		"city_in": inner(k, v)
		"city_door": door(k, false)
		"city_sill": door(k, true)
		"city_tile", "city_roof": floor_(k, v)
		"city_deck": deck(k)
		"city_lip": lip(k)
		"city_rail": rail(k)
		"city_curb": curb(k)
		"city_lid": lid(k)
		"city_brace": brace(k)
		"city_stair": stair(k)
		"city_bulb": bar(k, Vector3(0, -0.02, 0), Vector3(1.7, 0.10, 0.42), k.trim, DARK, 0.03); bar(k, Vector3(0, -0.08, 0), Vector3(1.5, 0.03, 0.26), Facade.lamp("e8f4ff", 1.5), ON)
		"city_m_slab": slab(k)
		"city_m_fin": fin(k)
		"city_m_dais": dais(k)
		_: return false
	return true

## A wall of the works above the floor: a foot, a panel set back, and a crown over it. What the panel carries changes, the rest runs on.
static func wall(k: Kit, v: int) -> void:
	var c := k.main; var b := k.base; var hi := k.shade(c, 1.12); var lo := k.shade(c, 0.70)
	run(b, [[0.0, 0.20], [0.56, 0.20], [0.86, 0.0]], -2.0, 2.0, hi); run(b, [[3.62, 0.0], [3.94, 0.22], [T, 0.22]], -2.0, 2.0, hi)
	if v != 3 and v != 4: Facade.wall(k, [], c, ALLOY, 0.0, 0.86, 3.62)
	match v:
		0: groove(k, [1.62, 3.0]); bar(k, Vector3(0, 2.31, 0.012), Vector3(0.05, 1.38, 0.02), lo, DARK)
		1: # a pier with a slot of light down its face
			b.loft([[0.0, 0.62, 0.30, 0.10], [0.50, 0.62, 0.30, 0.10], [0.95, 0.46, 0.17, 0.10], [3.55, 0.46, 0.17, 0.10], [3.95, 0.62, 0.30, 0.10], [T, 0.62, 0.30, 0.10]], hi, ALLOY); bar(k, Vector3(0, 2.25, 0.165), Vector3(0.20, 2.25, 0.02), lo, DARK); bar(k, Vector3(0, 2.25, 0.174), Vector3(0.055, 2.10, 0.02), lit(k, 0.9), ON)
		2: for s: float in [-1.0, 1.0]: b.loft([[0.80, 0.34, 0.05, 0.05, s * 1.15], [1.10, 0.26, 0.16, 0.06, s * 1.15], [3.35, 0.26, 0.16, 0.06, s * 1.15], [3.70, 0.34, 0.05, 0.05, s * 1.15]], hi, ALLOY)
		3: # a recess with light lying in it
			Facade.wall(k, [[-1.15, 1.15, 1.30, 3.20]], c, ALLOY, 0.34, 0.86, 3.62); Built.quad(b, Vector3(-1.15, 1.30, -0.34), Vector3(1.15, 1.30, -0.34), Vector3(1.15, 3.20, -0.34), Vector3(-1.15, 3.20, -0.34), Vector3(0, 2, -2), lo, DARK)
			bar(k, Vector3(0, 1.36, -0.26), Vector3(2.1, 0.05, 0.07), lit(k, 0.8), ON); for q in 3: bar(k, Vector3((q - 1) * 0.72, 2.28, -0.27), Vector3(0.16, 1.76, 0.14), c, ALLOY, 0.03)
		4: # slats
			Facade.wall(k, [[-1.40, 1.40, 1.15, 3.35]], c, ALLOY, 0.30, 0.86, 3.62); Built.quad(b, Vector3(-1.40, 1.15, -0.30), Vector3(1.40, 1.15, -0.30), Vector3(1.40, 3.35, -0.30), Vector3(-1.40, 3.35, -0.30), Vector3(0, 2, -2), k.shade(c, 0.35), DARK)
			for q in 5: bar(k, Vector3(0, 1.37 + q * 0.44, -0.12), Vector3(2.76, 0.10, 0.34), hi, ALLOY, 0.03, Vector3(0.55, 0, 0))
		5: groove(k, [2.31])
		6: glyph(k, Transform3D(Basis(), Vector3(0, 2.26, 0.004)), 1.12)
		7: groove(k, [1.62, 3.0]); for s: float in [-1.0, 1.0]: b.loft([[1.72, 0.44, 0.03, 0.02, s * 0.95], [1.78, 0.50, 0.07, 0.03, s * 0.95], [2.84, 0.50, 0.07, 0.03, s * 0.95], [2.90, 0.44, 0.03, 0.02, s * 0.95]], k.shade(c, 0.92), ALLOY)
static func groove(k: Kit, at: Array) -> void: for y: float in at: bar(k, Vector3(0, y, 0.006), Vector3(4.0, 0.035, 0.012), k.shade(k.main, 0.45), DARK)
## Rings and rays, cut into the metal by whoever built it. Nobody has worked out what they count.
static func glyph(k: Kit, f: Transform3D, r: float) -> void:
	var c := k.shade(k.main, 0.45); var b := k.base
	for e: Array in [[1.0, 0.030, 0.0, TAU], [0.78, 0.050, 0.6, 4.6], [0.52, 0.030, 2.4, TAU + 1.2], [0.24, 0.045, 0.0, TAU]]:
		var n := 28; for i in n:
			var a0 := lerpf(e[2], e[3], i / float(n)); var a1 := lerpf(e[2], e[3], (i + 1) / float(n)); var r0: float = r * e[0]; var r1: float = r0 - r * float(e[1])
			Built.quad(b, Vector3(cos(a0) * r0, sin(a0) * r0, 0), Vector3(cos(a1) * r0, sin(a1) * r0, 0), Vector3(cos(a1) * r1, sin(a1) * r1, 0), Vector3(cos(a0) * r1, sin(a0) * r1, 0), Vector3(0, 0, -1), c, DARK, f)
	for q in 5: var a := q * TAU / 5.0 + 0.31; k.bx(b, f * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r * 0.90), Vector3.ZERO, Vector3(r * 0.22, 0.045, 0.006), c, DARK, 0.0)
	b.loft([[0.0, r * 0.10, r * 0.10, r * 0.05], [0.006, r * 0.10, r * 0.10, r * 0.05]], lit(k, 0.7), ON, f * UP)

## The side of a pier, from the floor down to where the gorge begins.
static func pier(k: Kit, v: int) -> void:
	var c := k.main; var hi := k.shade(c, 1.08); run(k.base, [[0.0, 0.0], [3.25, 0.0], [3.70, 0.26], [T, 0.26]], -2.0, 2.0, c)
	bar(k, Vector3(0, 3.96, 0.262), Vector3(4.0, 0.05, 0.03), lit(k, 0.7), ON); groove(k, [1.1, 2.2])
	if v % 3 == 0: k.base.loft([[0.0, 0.70, 0.24, 0.16], [3.2, 0.70, 0.24, 0.16], [3.7, 0.86, 0.44, 0.16], [T, 0.86, 0.44, 0.16]], hi, ALLOY); bar(k, Vector3(0, 1.6, 0.236), Vector3(0.08, 2.9, 0.03), lit(k, 0.8), ON)
	elif v % 3 == 1: for s: float in [-1.0, 1.0]: k.base.loft([[0.0, 0.22, 0.14, 0.08, s * 1.3], [3.3, 0.22, 0.14, 0.08, s * 1.3], [3.6, 0.22, 0.26, 0.08, s * 1.3]], hi, ALLOY)

static func inner(k: Kit, v: int) -> void:
	var c := k.shade(k.main, 1.10); var h := T - 0.34; run(k.base, [[0.0, 0.14], [0.42, 0.14], [0.62, 0.0]], -2.0, 2.0, k.shade(c, 0.9)); Facade.wall(k, [], c, ALLOY, 0.0, 0.62, 3.40); run(k.base, [[3.40, 0.0], [3.62, 0.20], [h, 0.20]], -2.0, 2.0, k.shade(c, 0.9))
	bar(k, Vector3(0, 3.42, 0.055), Vector3(4.0, 0.045, 0.04), lit(k, 1.0), ON)
	if v % 2 == 0: glyph(k, Transform3D(Basis(), Vector3(0, 1.98, 0.004)), 0.95)
	else: for s: float in [-1.0, 1.0]: k.base.loft([[0.70, 0.30, 0.03, 0.02, s], [0.86, 0.34, 0.10, 0.05, s], [3.14, 0.34, 0.10, 0.05, s], [3.30, 0.30, 0.03, 0.02, s]], k.shade(c, 0.94), ALLOY)

## An opening with its upper corners cut off. The sill has a wall below.
static func door(k: Kit, sill: bool) -> void:
	var c := k.main; var hi := k.shade(c, 1.10); var b := k.base; var h := T - 0.34; var x := 1.64 if sill else 1.44; var cut := 0.62; var top := 3.3
	for s: float in [-1.0, 1.0]:
		bar(k, Vector3(s * (x + 2.0) * 0.5, h * 0.5, 0.14), Vector3(2.0 - x, h, 0.44), hi, ALLOY, 0.05)
		for z: float in [-0.08, 0.36]: b.tri(Vector3(s * x, top - cut, z), Vector3(s * x, top, z), Vector3(s * (x - cut), top, z), Vector3(s * x, top, 0.14), I, hi, ALLOY)
		Built.quad(b, Vector3(s * x, top - cut, -0.08), Vector3(s * x, top - cut, 0.36), Vector3(s * (x - cut), top, 0.36), Vector3(s * (x - cut), top, -0.08), Vector3(s * 2.0, top + 0.5, 0.14), k.shade(c, 0.8), ALLOY)
		Built.quad(b, Vector3(s * (x - 0.02), top - cut - 0.02, 0.10), Vector3(s * (x - 0.02), top - cut - 0.02, 0.18), Vector3(s * (x - cut - 0.02), top - 0.02, 0.18), Vector3(s * (x - cut - 0.02), top - 0.02, 0.10), Vector3(s * 2.0, top + 0.5, 0.14), lit(k, 1.0), ON)
	bar(k, Vector3(0, (top + h) * 0.5, 0.14), Vector3(4.0, h - top, 0.44), hi, ALLOY, 0.04); bar(k, Vector3(0, top - 0.012, 0.14), Vector3((x - cut) * 2.0, 0.02, 0.08), lit(k, 1.0), ON)
	bar(k, Vector3(0, T - 0.17, -0.09), Vector3(4.0, 0.34, 0.26), hi, ALLOY, 0.03)
	if sill: bar(k, Vector3(0, 0.42, 0.14), Vector3(x * 2.0, 0.84, 0.40), c, ALLOY, 0.06)

## Big slabs, with now and then something cut into one.
static func floor_(k: Kit, v: int) -> void:
	var b := k.base; var c := k.shade(k.main, 0.80); b.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(c, 0.4), DARK, UP)
	match v:
		0, 1, 2: b.plate(0, 0, 3.955, 3.955, 0.012, 0.03, k.vary(c, 0.05), ALLOY, UP)
		3: for s: float in [-1.0, 1.0]: b.plate(s, 0, 1.955, 3.955, 0.012, 0.03, k.vary(c, 0.05), ALLOY, UP)
		4: b.plate(0, 0, 3.955, 3.955, 0.012, 0.03, c, ALLOY, UP); glyph(k, Transform3D(UP.basis, Vector3(0, 0.0145, 0)), 1.35)
		_: b.plate(0, 0, 0.24, 3.955, 0.004, 0.0, k.shade(c, 0.6), DARK, UP); for s: float in [-1.0, 1.0]: b.plate(s * 1.09, 0, 1.78, 3.955, 0.012, 0.03, k.vary(c, 0.05), ALLOY, UP)

static func deck(k: Kit) -> void:
	var c := k.main; k.base.plate(0, 0, 3.97, 3.97, 0.012, 0.03, k.vary(k.shade(c, 0.86), 0.04), ALLOY, UP); Built.cube(k.base, I, Vector3(0, -0.15, 0), Vector3(4, 0.30, 4), k.shade(c, 0.62), ALLOY)
	k.base.loft([[-0.62, 0.62, 2.0, 0.0], [-0.30, 1.30, 2.0, 0.0]], k.shade(c, 0.74), ALLOY); bar(k, Vector3(0, -0.625, 0), Vector3(0.34, 0.02, 4.0), lit(k, 0.55), ON)
static func lip(k: Kit) -> void: run(k.base, [[-0.44, -0.10], [-0.30, 0.05], [-0.04, 0.05], [0.02, -0.02]], -2.0, 2.0, k.shade(k.main, 1.12)); bar(k, Vector3(0, -0.17, 0.052), Vector3(4.0, 0.05, 0.02), lit(k, 0.8), ON)
static func rail(k: Kit) -> void: # a breastwork; +z is the drop
	lip(k); bar(k, Vector3(0, 0.51, -0.08), Vector3(3.92, 1.04, 0.14), k.main, ALLOY, 0.05); for s: float in [-1.0, 1.0]: bar(k, Vector3(0, 0.80, -0.08 + s * 0.072), Vector3(3.3, 0.04, 0.012), lit(k, 0.7), ON)
	for s: float in [-1.0, 1.0]: k.base.loft([[0.0, 0.16, 0.15, 0.06, s * 1.84, -0.08], [0.9, 0.12, 0.13, 0.05, s * 1.84, -0.08], [1.12, 0.10, 0.10, 0.04, s * 1.84, -0.08]], k.shade(k.main, 1.15), ALLOY)
static func curb(k: Kit) -> void:
	run(k.base, [[-0.30, 0.06], [0.14, 0.06], [0.34, -0.10], [0.34, -0.18], [0.10, -0.30], [0.0, -0.30]], -2.0, 2.0, k.shade(k.main, 1.12)); bar(k, Vector3(0, 0.055, -0.302), Vector3(4.0, 0.045, 0.02), lit(k, 0.75), ON)
static func lid(k: Kit) -> void: # the ceiling below, measured from the floor above
	var c := k.main; Built.cube(k.base, I, Vector3(0, -0.31, 0), Vector3(4, 0.06, 4), k.shade(c, 0.55), ALLOY); for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 1.55, -0.42, 0), Vector3(0.62, 0.20, 4.0), k.shade(c, 0.85), ALLOY, 0.05)
	bar(k, Vector3(0, -0.36, 0), Vector3(1.10, 0.06, 3.0), k.shade(c, 0.5), DARK, 0.0); bar(k, Vector3(0, -0.395, 0), Vector3(0.34, 0.02, 2.6), Facade.lamp("e8f4ff", 1.3), ON)
static func brace(k: Kit) -> void: # what holds a gallery to its wall
	for s: float in [-1.35, 1.35]:
		var c := k.shade(k.main, 0.92); run(k.base, [[-2.5, 0.0], [-1.1, 0.75], [-0.62, 2.9], [-0.34, 2.9]], s - 0.2, s + 0.2, c)
		for e: float in [-0.2, 0.2]: for q: Array in [[Vector2(-2.5, 0.0), Vector2(-1.1, 0.75), Vector2(-0.34, 0.0)], [Vector2(-0.34, 0.0), Vector2(-1.1, 0.75), Vector2(-0.62, 2.9)], [Vector2(-0.34, 0.0), Vector2(-0.62, 2.9), Vector2(-0.34, 2.9)]]: k.base.tri(Vector3(s + e, q[0].x, q[0].y), Vector3(s + e, q[1].x, q[1].y), Vector3(s + e, q[2].x, q[2].y), Vector3(s, -1.0, 0.4), I, c, ALLOY)
static func stair(k: Kit) -> void: # two cells long, climbs towards +z
	var c := k.main; var n := 25; var a := atan2(T, 8.0); var L := Vector2(T, 8.0).length()
	for q in n: var y := (q + 1) * T / n; bar(k, Vector3(0, y - 0.10, (q + 0.5) * 8.0 / n), Vector3(3.3, 0.20, 0.34), k.shade(c, 0.84), ALLOY)
	for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 1.70, T * 0.5 + 0.28, 4.0), Vector3(0.16, 1.24, L), k.shade(c, 1.08), ALLOY, 0.04, Vector3(-a, 0, 0)); bar(k, Vector3(s * 1.612, T * 0.5 + 0.62, 4.0), Vector3(0.012, 0.045, L * 0.97), lit(k, 0.8), ON, 0.0, Vector3(-a, 0, 0))
	Built.cube(k.base, I, Vector3(0, T * 0.5 - 0.32, 4.0), Vector3(3.3, 0.08, L), k.shade(c, 0.6), ALLOY, Vector3(-a, 0, 0))

## Cover to the waist.
static func slab(k: Kit) -> void:
	var c := k.shade(k.main, 1.06); k.base.loft([[0.0, 1.62, 0.46, 0.20], [0.14, 1.62, 0.46, 0.20], [0.26, 1.54, 0.40, 0.18], [0.92, 1.54, 0.40, 0.18], [1.12, 1.40, 0.26, 0.14]], c, ALLOY)
	for s: float in [-1.0, 1.0]: bar(k, Vector3(0, 0.62, s * 0.402), Vector3(2.3, 0.05, 0.012), lit(k, 0.9), ON); for x: float in [-0.75, 0.75]: k.base.loft([[0.24, 0.16, 0.44, 0.06, x], [0.90, 0.16, 0.44, 0.06, x], [1.10, 0.12, 0.31, 0.05, x]], k.shade(c, 0.86), ALLOY)
## A blade twice as high as a robot: nobody looks past it.
static func fin(k: Kit) -> void:
	var c := k.shade(k.main, 1.04); k.base.loft([[0.0, 1.86, 0.52, 0.22], [0.40, 1.86, 0.52, 0.22], [0.70, 1.66, 0.40, 0.18], [2.90, 1.62, 0.36, 0.16, 0.04], [4.05, 1.10, 0.22, 0.10, 0.42]], c, ALLOY)
	for s: float in [-1.0, 1.0]: # +x is the side that goes up straight
		bar(k, Vector3(0.95, 1.95, s * 0.385), Vector3(0.06, 2.1, 0.03), lit(k, 0.9), ON); bar(k, Vector3(-0.45, 1.75, s * 0.388), Vector3(1.6, 0.04, 0.02), k.shade(c, 0.45), DARK); bar(k, Vector3(-0.30, 1.05, s * 0.398), Vector3(1.9, 0.04, 0.02), k.shade(c, 0.45), DARK)
## Where a heavy weapon lies: a ring in the floor that is seen from across the arena.
static func dais(k: Kit) -> void:
	k.base.lathe([[0.012, 0.0], [0.05, 1.10], [0.05, 1.22], [0.03, 1.24]], 8, k.shade(k.main, 0.9), ALLOY); k.base.lathe([[0.03, 1.26], [0.035, 1.26], [0.035, 1.38], [0.03, 1.38]], 40, Facade.lamp("ffc45a", 1.5), ON)
	k.base.lathe([[0.03, 1.40], [0.05, 1.42], [0.05, 1.66], [0.012, 1.80]], 8, k.shade(k.main, 0.9), ALLOY)

# ---------------------------------------------------------------- what stands round it

static func furnish(y: City) -> void:
	var a := y.a; var b := Parts.Builder.new(); var k := Kit.new(a._theme("alloy"), 7); var c := k.shade(k.main, 0.9)
	for r: Rect2i in y._rects(func(q: Vector2i) -> bool: return y.rock[0][y.ix(q)] == 1): # the piers go on down, narrower and narrower, until the haze has them
		var at := y.at(0, r.position.x + (r.size.x - 1) * 0.5, r.position.y + (r.size.y - 1) * 0.5); var hx := r.size.x * 2.0; var hz := r.size.y * 2.0
		b.loft([[-90.0, hx * 0.42, hz * 0.42, 0.8], [-34.0, hx * 0.62, hz * 0.62, 0.9], [-15.0, hx - 1.4, hz - 1.4, 0.9], [-3.0, hx - 0.5, hz - 0.5, 0.7], [0.0, hx - 0.02, hz - 0.02, 0.02]], c, ALLOY, Transform3D(Basis(), at))
	for r: Rect2i in y._rects(func(q: Vector2i) -> bool: return y.rock[y.L - 1][y.ix(q)] == 1): # towers nobody gets onto: a collar on each, and two blades on it that lean apart
		var at := y.at(y.L, r.position.x + (r.size.x - 1) * 0.5, r.position.y + (r.size.y - 1) * 0.5); var hx := r.size.x * 2.0; var hz := r.size.y * 2.0; var mine: String = y.coat[y.ix(r.position)]
		b.loft([[-0.9, hx, hz, 0.05], [-0.5, hx + 0.55, hz + 0.55, 0.5], [1.1, hx + 0.55, hz + 0.55, 0.5], [1.4, hx + 0.10, hz + 0.10, 0.4]], k.shade(k.main, 0.94), ALLOY, Transform3D(Basis(), at))
		var on_x := at.x if absf(at.x) > 1.0 else 1.0; for s: float in [-1.0, 1.0]: var out := s * signf(on_x) > 0.0; var tall := 5.2 if out else 2.6; b.loft([[1.2, 0.52, hz * 0.86, 0.16, s * (hx - 0.62)], [tall * 0.62, 0.46, hz * 0.80, 0.16, s * (hx - 0.50)], [tall, 0.12, hz * 0.42, 0.06, s * (hx + 0.12), hz * 0.22]], k.shade(k.main, 1.04), ALLOY, Transform3D(Basis(), at))
		b.loft([[0.24, hx + 0.58, hz + 0.58, 0.52], [0.36, hx + 0.58, hz + 0.58, 0.52]], Facade.off(Parts.glow(a._theme(mine).build[2]), 1.3), ON, Transform3D(Basis(), at))
	for op: Array in y.P.ops: if op[0] == "heavy": a._structure("city_m_dais", Transform3D(Basis(), y.at(op[1], op[2], op[3])), "alloy", 1)
	for e: Array in y.P.get("pylons", []): _pylon(y, b, k, e)
	var body := StaticBody3D.new(); body.collision_layer = WARD; body.collision_mask = 0; a.add_child(body)
	for op: Array in y.P.ops: if op[0] == "ward": _ward(y, b, k, body, op)
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = a._build_mat("alloy"); a.add_child(mi)
	_world(y)

## A barrier of light along an edge where the lifts put one down at full speed: ["ward", storey, x0, z0, x1, z1, side]. Shots go through.
const TALL := 2.6
static func _ward(y: City, b: Parts.Builder, k: Kit, body: StaticBody3D, op: Array) -> void:
	var w: Vector2i = City.SIDES[op[6]]; var n := Vector3(w.x, 0, w.y); var side := Vector3(-n.z, 0, n.x); var p := y.at(op[1], op[2], op[3]); var q := y.at(op[1], op[4], op[5]); var long := p.distance_to(q) + 4.0
	var at := (p + q) * 0.5 + n * 1.90; var f := Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), at); var tint: Color = y.a._theme(y.coat[y.ix(Vector2i(op[2], op[3]))]).build[2]
	var s := BoxShape3D.new(); s.size = Vector3(long, TALL + 1.4, 0.16); var cs := CollisionShape3D.new(); cs.shape = s; cs.transform = f * Transform3D(Basis(), Vector3(0, s.size.y * 0.5, 0)); body.add_child(cs)
	var m := QuadMesh.new(); m.size = Vector2(long - 0.5, TALL); var mi := MeshInstance3D.new(); mi.mesh = m; mi.transform = f * Transform3D(Basis(), Vector3(0, TALL * 0.5 + 0.06, 0)); mi.material_override = Fx.mat(6); mi.set_instance_shader_parameter("tint", tint); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; y.a.add_child(mi)
	for e: float in [-1.0, 1.0]: b.loft([[0.0, 0.30, 0.24, 0.10], [0.4, 0.24, 0.20, 0.09], [TALL * 0.9, 0.15, 0.14, 0.05], [TALL + 0.35, 0.05, 0.10, 0.02]], k.shade(k.main, 1.1), ALLOY, f * Transform3D(Basis(), Vector3(e * (long * 0.5 - 0.2), 0, 0)))

## A pillar beside the arena that comes up out of the gorge and leans away from it: [x, z, metres above the floor, half width, theme].
static func _pylon(y: City, b: Parts.Builder, k: Kit, e: Array) -> void:
	var at := y.at(1, e[0], e[1]); var out := Vector3(at.x / (y.W * 2.0), 0, at.z / (y.H * 2.0)); out = out.normalized(); var turn := Basis(Vector3.UP, atan2(out.x, out.z)); var f := Transform3D(turn, at); var h: float = e[2]; var w: float = e[3]; var c := k.shade(k.main, 1.0); var glow := Facade.off(Parts.glow(y.a._theme(e[4]).build[2]), 1.3)
	b.loft([[-90.0, w * 0.9, w * 0.7, w * 0.3, 0.0, -2.0], [-8.0, w, w * 0.8, w * 0.32], [2.0, w * 1.15, w * 0.95, w * 0.34], [5.0, w, w * 0.8, w * 0.3], [h * 0.72, w * 0.86, w * 0.66, w * 0.26, 0.0, h * 0.05], [h, w * 0.34, w * 0.46, w * 0.12, 0.0, h * 0.13]], c, ALLOY, f)
	for s: float in [-1.0, 1.0]: b.loft([[-12.0, w * 0.30, w * 0.50, w * 0.10, s * w * 1.22, -0.4], [6.0, w * 0.30, w * 0.62, w * 0.10, s * w * 1.24, -0.2], [h * 0.46, w * 0.22, w * 0.40, w * 0.08, s * w * 1.10, h * 0.02], [h * 0.52, w * 0.08, w * 0.20, w * 0.04, s * w * 1.0, h * 0.03]], k.shade(c, 0.86), ALLOY, f)
	var face := -w * 0.80; b.loft([[6.0, 0.16, 0.05, 0.0, 0.0, face], [h * 0.70, 0.16, 0.05, 0.0, 0.0, -w * 0.66 + h * 0.048]], glow, ON, f) # a line of light, all the way up
	var s := BoxShape3D.new(); s.size = Vector3(w * 2.6, h + 30.0, w * 1.9); y.a._hit(s, f * Transform3D(Basis(), Vector3(0, h * 0.5 - 15.0, 0)), false)

## A long way off: the valley under it all, the mountains round that, and what else those builders left standing.
static func _world(y: City) -> void:
	var a := y.a; var far := Parts.Builder.new(); var base := -210.0
	for e: Array in y.P.get("spires", []): # bearing in degrees, distance, height, half width
		var u := deg_to_rad(e[0]); var f := Transform3D(Basis(Vector3.UP, u), Vector3(sin(u) * e[1], base, cos(u) * e[1])); var h: float = e[2] - base * 0.6; var w: float = e[3]; var c := Parts.solid("8a929c")
		far.loft([[0.0, w * 1.5, w, w * 0.3], [h * 0.12, w, w * 0.7, w * 0.25], [h * 0.70, w * 0.72, w * 0.5, w * 0.2, w * 0.10], [h, w * 0.10, w * 0.2, w * 0.04, w * 0.60]], c, DARK, f); far.loft([[0.0, w * 0.5, w * 0.8, w * 0.15, w * 1.5], [h * 0.46, w * 0.34, w * 0.5, w * 0.12, w * 1.12], [h * 0.52, w * 0.06, w * 0.2, w * 0.02, w * 0.95]], Kit.new(a._theme("alloy"), 1).shade(c, 0.85), DARK, f)
		far.loft([[h * 0.10, w * 0.035, 0.4, 0.0, 0.0, -w * 0.76], [h * 0.66, w * 0.035, 0.4, 0.0, w * 0.08, -w * 0.56]], Parts.glow("7fdcff", 1.6), ON, f)
	var o: Dictionary = y.P.get("orbit", {}); if o: _orbit(far, o)
	var m := Plant.ridge(a, far, base); var mi := MeshInstance3D.new(); mi.mesh = _land(a, base); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## What is left of a ring that once went all the way round: ribs outside, a line of light inside, and pieces that have come loose at either end.
static func _orbit(b: Parts.Builder, o: Dictionary) -> void:
	var u := deg_to_rad(float(o.at)); var mid := Vector3(sin(u) * o.far, o.y, cos(u) * o.far); var turn := Basis(Vector3.UP, u + float(o.turn)) * Basis(Vector3.RIGHT, float(o.lean)); var R: float = o.r; var w: float = o.w; var n := 150; var c := Parts.solid("a4abb4"); var d := Parts.solid("6e7680"); var r := RandomNumberGenerator.new(); r.seed = 5
	var put := func(t0: float, t1: float, r0: float, r1: float, half: float, col: Color, mat: Vector2, slip: Vector3) -> void:
		var P := []; for t: float in [t0, t1]: for q: Vector2 in [Vector2(r0, -half), Vector2(r0, half), Vector2(r1, half), Vector2(r1, -half)]: P.append(mid + turn * (Vector3(cos(t) * q.x, sin(t) * q.x, q.y) + slip))
		var core := Vector3.ZERO; for p: Vector3 in P: core += p / 8.0
		for q in 4: var e := (q + 1) % 4; Built.quad(b, P[q], P[e], P[e + 4], P[q + 4], core, col, mat)
		Built.quad(b, P[0], P[1], P[2], P[3], core, col, mat); Built.quad(b, P[4], P[5], P[6], P[7], core, col, mat)
	for i in n:
		var t := i / float(n); var a0 := lerpf(o.from, o.to, t); var a1 := lerpf(o.from, o.to, (i + 1) / float(n)); var end := minf(t, 1.0 - t); var slip := Vector3.ZERO
		if end < 0.09: if r.randf() < 0.45: continue
		if end < 0.09: slip = Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * w * (0.09 - end) * 9.0; a1 = lerpf(a0, a1, 0.7)
		put.call(a0, a1, R, R + w * 0.30, w * 0.5, c, DARK, slip); if i % 5 == 0: put.call(a0, lerpf(a0, a1, 0.7), R - w * 0.10, R + w * 0.52, w * 0.58, d, DARK, slip)
		elif i % 5 != 4 and end > 0.09: put.call(a0, a1, R - w * 0.03, R, w * 0.05, Parts.glow(o.get("glow", "9fe6ff"), 1.4), ON, slip)
		if i % 15 < 6: put.call(a0, a1, R + w * 0.30, R + w * 0.44, w * 0.26, d, DARK, slip)

## The land itself: rings of points about the middle, further apart the further out.
static func _land(a: Arena, base: float) -> ArrayMesh:
	var fold := FastNoiseLite.new(); fold.seed = a.cfg.seed; fold.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fold.frequency = 0.00125; fold.fractal_type = FastNoiseLite.FRACTAL_RIDGED; fold.fractal_octaves = 4; fold.fractal_gain = 0.42
	var soft := FastNoiseLite.new(); soft.seed = fold.seed + 1; soft.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; soft.frequency = 0.0032; soft.fractal_octaves = 3
	var high := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length(); var up := smoothstep(230.0, 900.0, d + 170.0 * soft.get_noise_2d(x, z)); var k := fold.get_noise_2d(x, z) * 0.5 + 0.5; var river := absf(x + 90.0 * sin(z * 0.006) + 40.0) # it runs from north to south
		return base + 34.0 * soft.get_noise_2d(x * 2.0, z * 2.0) * smoothstep(10.0, 90.0, river) + 46.0 * pow(k, 2.0) * smoothstep(20.0, 160.0, river) + up * (60.0 + 560.0 * pow(k, 1.7)) * lerpf(0.42, 1.0, smoothstep(30.0, 420.0, river))
	var N := 256; var M := 64; var V := PackedVector3Array(); var O := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var X := PackedInt32Array(); var c := Parts.solid("737a86"); c.a = 0.0
	for m in M + 1:
		var d := lerpf(24.0, 1420.0, pow(m / float(M), 1.55))
		for i in N + 1:
			var e := i * TAU / N; var x := sin(e) * d; var z := cos(e) * d; var q := maxf(d * 0.012, 3.0); V.append(Vector3(x, high.call(x, z), z)); O.append(Vector3(high.call(x - q, z) - high.call(x + q, z), 2.0 * q, high.call(x, z - q) - high.call(x, z + q)).normalized()); C.append(c); U.append(Kit.ROCK)
	for m in M:
		for i in N: var p := m * (N + 1) + i; var q := p + N + 1; X.append_array([p, p + 1, q, p + 1, q + 1, q])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = O; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = X; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return mesh
