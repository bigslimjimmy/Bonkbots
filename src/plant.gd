class_name Plant
## The two places robots come from: a works on piers over a sea of melt, built by people, and the one the other side grew. City lays out the piers
## and walkways; this draws what they are made of, sets up the lines with half-built robots on them, and paints the world around.

const STEEL := Kit.STEEL; const CLEAN := Kit.CLEAN; const DECK := Kit.DECK; const CONC := Kit.CONC; const RUST := Kit.RUST; const IRON := Kit.IRON; const ROCK := Kit.ROCK; const OLD := Vector2(23, 0.0); const PLATED := Kit.PLATED
const ON := Vector2(29, 0.0); const I := Transform3D.IDENTITY; const UP := Transform3D(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP, Vector3.ZERO) # a plate laid flat, facing up
const T := 4.5; const ROOFY := 23.0 # where the roof of the hall begins, above the melt
const AMBER := "ffb45a"; const SAFE := "e8a01c"; const RIG := "e2661c"

static func solid(rec: Dictionary, what: String, v: int) -> bool:
	if Brood.solid(rec, what, v): return true
	if what.begins_with("city_f_"): _forge_solid(rec, what.substr(7), v); return true
	match what:
		"city_pod":
			Built.box(rec, Vector3(0, 0.12, 0), Vector3(4.4, 0.24, 1.7)); Built.box(rec, Vector3(0, 1.4, -0.78), Vector3(4.4, 2.8, 0.14)); Built.box(rec, Vector3(0, 2.74, 0), Vector3(4.4, 0.16, 1.7)); for s: float in [-1.0, 1.0]: Built.box(rec, Vector3(s * 2.13, 1.4, 0), Vector3(0.14, 2.8, 1.7))
		"city_ladle": Built.box(rec, Vector3(0, 0.45, 0), Vector3(3.3, 0.9, 1.7)); Built.cone(rec, Vector3.ZERO, [[0.9, 1.05], [1.3, 1.25], [3.0, 1.42]]); for s: float in [-1.0, 1.0]: Built.box(rec, Vector3(s * 1.55, 1.5, 0), Vector3(0.3, 1.6, 0.6))
		"city_ingots": Built.box(rec, Vector3(0, 0.55, 0), Vector3(2.3, 1.1, 1.3))
		_: return false
	return true
static func draw(k: Kit, what: String, v: int) -> bool:
	if k.finish == "hive": return Brood.draw(k, what, v)
	if what.begins_with("city_f_"): _forge_thing(k, what.substr(7), v); return true
	if k.finish != "forge": return false
	match what:
		"city_shop": pier(k, v)
		"city_roof": plates(k, v)
		"city_curb": edge(k)
		"city_rail": rail(k, v)
		"city_pod": _pod(k, v)
		"city_ladle": _ladle(k)
		"city_ingots": _ingots(k)
		_: return false
	return true

# ---------------------------------------------------------------- tools

static func bar(k: Kit, at: Vector3, s: Vector3, c: Color, m := STEEL, bev := 0.0, rot := Vector3.ZERO) -> void: Facade.bar(k, at, s, c, m, bev, rot)
static func tube(k: Kit, pts: Array, r: Variant, c: Color, m := STEEL, segs := 10, sub := 2) -> void: k.base.sweep(pts, r, c, m, I, segs, sub)
static func glow(hex: String, e := 1.0) -> Color: return Parts.glow(hex, e)
## Everything drawn since `from` gets darker towards y0: what stands in the heat is black with soot at the bottom.
static func scorch(b: Parts.Builder, from: int, y0: float, y1: float, low := 0.32) -> void:
	for i in range(from, b.v.size()): if b.c[i].a <= 0.0: var f := lerpf(low, 1.0, smoothstep(y0, y1, b.v[i].y)); var c := b.c[i]; b.c[i] = Color(c.r * f, c.g * f * lerpf(0.86, 1.0, f), c.b * f * lerpf(0.78, 1.0, f), c.a)
static func stripes(k: Kit, f: Transform3D, x0: float, x1: float, y: float, h: float, z := 0.02) -> void: # black and yellow
	var n := maxi(1, roundi((x1 - x0) / (h * 2.2))); var w := (x1 - x0) / n; for q in n: k.decal(8, x0 + (q + 0.5) * w, y, w, h, f, Color.WHITE, z)
## A flanged girder from p to q, `deep` tall and `wide` broad, standing upright.
static func girder(b: Parts.Builder, p: Vector3, q: Vector3, deep: float, wide: float, c: Color, m := STEEL, web := 0.35) -> void:
	var y := (q - p).normalized(); var L := p.distance_to(q); var up := Vector3.UP if absf(y.y) < 0.9 else Vector3.BACK; var x := y.cross(up).normalized(); up = x.cross(y); var f := Transform3D(Basis(x, up, -y), (p + q) * 0.5)
	for s: float in [-1.0, 1.0]: Built.cube(b, f, Vector3(0, s * (deep * 0.5 - 0.03), 0), Vector3(wide, 0.06, L), c, m)
	Built.cube(b, f, Vector3.ZERO, Vector3(wide * web * 0.3, deep - 0.12, L), Color(c.r * 0.85, c.g * 0.85, c.b * 0.85, c.a), m)
## Two chords and the zigzag between them.
static func truss(b: Parts.Builder, p: Vector3, q: Vector3, deep: float, n: int, w: float, c: Color) -> void:
	var d := Vector3.UP * deep; Built.strut(b, p, q, w * 1.35, c); Built.strut(b, p + d, q + d, w * 1.35, c)
	for i in n:
		var a := p.lerp(q, i / float(n)); var e := p.lerp(q, (i + 1.0) / n); var m := (a + e) * 0.5 + d; Built.strut(b, a, m, w * 0.8, c); Built.strut(b, m, e, w * 0.8, c)
		if i: Built.strut(b, a, a + d, w * 0.6, c)
static func ring(b: Parts.Builder, at: Vector3, r: float, thick: float, c: Color, m := STEEL, n := 36) -> void: # a pipe that goes all the way round
	var rows := []
	for q in n + 1: var a := q * TAU / n; var o := Vector3(cos(a), 0, sin(a)); var row := PackedVector3Array(); for e in 8: var u := e * TAU / 8; row.append(at + o * (r + cos(u) * thick) + Vector3.UP * sin(u) * thick); if e == 7: rows.append(row)
	b.skin(rows, c, m, I, false)
static func words(a: Node3D, f: Transform3D, text: String, size: float, tone: String, e := 0.0, reach := 80.0) -> void:
	var t := TextMesh.new(); t.font = load("res://fonts/Selawik-Bold.ttf"); t.font_size = 48; t.depth = 0.01; t.curve_step = 2.0; t.text = text; t.pixel_size = size / 48.0; var m := StandardMaterial3D.new(); m.albedo_color = Color(tone); m.roughness = 0.7
	if e > 0.0: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(tone).srgb_to_linear() * e; m.albedo_color.a = 1.0
	t.material = m; var mi := MeshInstance3D.new(); mi.mesh = t; mi.transform = f; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = reach; a.add_child(mi)

# ---------------------------------------------------------------- the works: piers

static func pier(k: Kit, v: int) -> void: # from the melt up to the floor; every wall brings half a buttress to either end
	var b := k.base; var t := k.trim; var c := k.main; var n0 := b.v.size(); v = v % 4
	b.plate(0, 2.25, 4, 4.5, 0.0, 0.0, c, k.face, I)
	for s: float in [-1.0, 1.0]:
		bar(k, Vector3(s * 1.814, 2.1, 0.24), Vector3(0.36, 4.2, 0.48), k.shade(c, 0.92), k.face)
		bar(k, Vector3(s * 1.82, 1.7, 0.49), Vector3(0.32, 2.9, 0.05), t, STEEL); for y: float in [0.6, 1.5, 2.4, 3.0]: k.det.bolt(Vector3(s * 1.76, y, 0.515), 0.045, k.extra, STEEL, I)
	bar(k, Vector3(0, 4.16, 0.26), Vector3(4.0, 0.44, 0.52), t, STEEL); bar(k, Vector3(0, 3.90, 0.30), Vector3(4.0, 0.08, 0.66), k.shade(t, 1.25), STEEL)
	tube(k, [Vector3(-2, 3.52, 0.66), Vector3(2, 3.52, 0.66)], 0.17, k.shade(k.extra, 0.9), RUST, 10, 1); tube(k, [Vector3(-2, 3.16, 0.62), Vector3(2, 3.16, 0.62)], 0.10, k.shade(t, 1.6), STEEL, 8, 1)
	for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 1.55, 3.36, 0.52), Vector3(0.12, 0.62, 0.42), k.shade(t, 1.2), STEEL)
	match v:
		0: # two bays with crossed ties
			for s: float in [-1.0, 1.0]:
				var x := s * 0.82; b.plate(x, 1.85, 1.44, 2.2, 0.05, 0.03, k.vary(c, 0.10), k.face, I)
			for s: float in [-1.0, 1.0]: Built.strut(b, Vector3(-1.62, 1.85 - s * 1.05, 0.20), Vector3(1.62, 1.85 + s * 1.05, 0.20), 0.13, k.shade(t, 1.3))
			bar(k, Vector3(0, 1.85, 0.24), Vector3(0.44, 0.44, 0.10), t, STEEL, 0.02)
		1: # where the slag comes out
			b.lathe([[0.0, 0.92], [0.34, 0.92], [0.34, 0.72], [0.0, 0.68]], 22, t, STEEL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.95, 0.0))); b.lathe([[0.01, 0.70], [0.012, 0.02]], 22, k.shade(t, 0.12), CONC, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.95, 0.0)))
			for q in 10: var a := q * TAU / 10; k.det.bolt(Vector3(cos(a) * 0.82, 1.95 + sin(a) * 0.82, 0.34), 0.05, k.extra, STEEL, I)
			for q in 5: bar(k, Vector3((q - 2) * 0.26, 1.95, 0.20), Vector3(0.05, 2.0 * sqrt(0.51 - pow((q - 2) * 0.26, 2.0)), 0.05), k.shade(t, 0.7), STEEL)
			b.sweep([Vector3(0.05, 1.34, 0.30), Vector3(0.12, 0.95, 0.48), Vector3(-0.04, 0.45, 0.50), Vector3(0.0, -0.1, 0.60)], [0.16, 0.24, 0.30, 0.46], k.shade(Parts.solid("4a3a34"), 0.8), ROCK, I, 9, 3, 0.55)
		2: # cooling fins
			bar(k, Vector3(0, 0.95, 0.12), Vector3(3.0, 0.16, 0.30), t, STEEL); bar(k, Vector3(0, 2.86, 0.12), Vector3(3.0, 0.16, 0.30), t, STEEL)
			for q in 13: bar(k, Vector3((q - 6) * 0.225, 1.9, 0.16), Vector3(0.045, 1.8, 0.30), k.shade(k.extra, 1.05 if q % 2 else 0.85), RUST if q % 3 == 0 else STEEL)
		3: # a heat shield, with somebody's opinion on it
			b.plate(0, 1.95, 2.9, 1.9, 0.09, 0.04, k.vary(k.shade(c, 1.15), 0.05), STEEL, I); for q in 12: k.det.bolt(Vector3([-1.36, 1.36][q % 2], 1.15 + (q / 2) * 0.32, 0.09), 0.04, k.extra, STEEL, I)
			for s: float in [-1.0, 1.0]: b.plate(s * 0.72, 1.95, 0.10, 1.9, 0.14, 0.02, t, STEEL, I)
			k.decal([5, 4, 7][k.rng.randi() % 3], 0, 2.05, 0.95, 0.95, I, Color(0.9, 0.86, 0.8), 0.10)
	# what splashed up and set
	b.sweep([Vector3(-2, 0.12, 0.40), Vector3(-1.1, 0.30, 0.56), Vector3(-0.2, 0.10, 0.44), Vector3(0.9, 0.36, 0.60), Vector3(2, 0.12, 0.40)], [0.46, 0.52 + 0.06 * v, 0.40, 0.60 - 0.05 * v, 0.46], Parts.solid("3e312c"), ROCK, I, 11, 4)
	scorch(b, n0, 0.2, 3.6)

static func plates(k: Kit, v: int) -> void: # the floor. 0 to 3 tread plate, 4 and 5 bare screed, 6 a grating over the glow, 7 a trench with cables
	var b := k.base; var t := k.trim; b.plate(0, 0, 4, 4, 0.0, 0.0, k.shade(k.main, 0.80), k.face, UP)
	match v:
		0, 1, 2, 3:
			for i in 2: for j in 2: b.plate(i * 2.0 - 1.0, j * 2.0 - 1.0, 1.985, 1.985, 0.018, 0.012, k.vary(k.shade(t, 1.55), 0.13), DECK, UP)
			for q in 16: k.det.bolt(Vector3([-1.9, -0.1, 0.1, 1.9][q % 4], [-1.9, -0.1, 0.1, 1.9][q / 4], 0.018), 0.022, k.shade(t, 2.0), STEEL, UP)
			if v == 1: stripes(k, UP, -2.0, 2.0, 1.86, 0.26, 0.022)
			if v == 3: k.decal(10, 0.95, 0.0, 1.1, 1.1, UP, Color(0.85, 0.8, 0.7, 0.8), 0.022)
		4, 5: # screed with a worn painted lane
			for s: float in [-1.0, 1.0]: b.plate(s * 1.78, 0, 0.12, 4.0, 0.004, 0.0, Parts.solid("b8862a"), CLEAN, UP) if v == 4 else null
			if v == 5: b.plate(0.3, 0.2, 1.5, 1.1, 0.012, 0.01, k.shade(t, 1.4), STEEL, UP); for q in 4: k.det.bolt(Vector3(0.3 + (0.66 if q % 2 else -0.66), 0.2 + (0.46 if q < 2 else -0.46), 0.012), 0.03, k.shade(t, 2.0), STEEL, UP)
		6:
			b.plate(0, 0, 3.98, 3.98, 0.012, 0.0, k.shade(t, 1.5), DECK, UP); b.plate(0, 0, 1.5, 3.3, 0.014, 0.0, glow("ff5a1a", 0.34), ON, UP)
			for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 0.80, 0.014, 0), Vector3(0.12, 0.06, 3.44), t, STEEL, 0.01); bar(k, Vector3(0, 0.014, s * 1.70), Vector3(1.72, 0.06, 0.12), t, STEEL, 0.01)
			for q in 15: bar(k, Vector3(0, 0.022, (q - 7) * 0.222), Vector3(1.5, 0.028, 0.115), k.shade(t, 0.8), STEEL)
			bar(k, Vector3(0, 0.026, 0), Vector3(0.08, 0.032, 3.3), k.shade(t, 0.9), STEEL)
		7:
			for s: float in [-1.0, 1.0]: b.plate(s * 1.22, 0, 1.52, 3.98, 0.016, 0.01, k.vary(k.shade(t, 1.55), 0.10), DECK, UP)
			for q in 4: b.plate(0, q - 1.5, 0.84, 0.97, 0.024, 0.012, k.vary(k.shade(t, 1.15), 0.16), STEEL, UP)
			for q in 8: k.det.bolt(Vector3([-0.36, 0.36][q % 2], (q / 2) - 1.5, 0.024), 0.026, k.extra, STEEL, UP)

static func edge(k: Kit) -> void: # a kerb in warning colours and a lamp, towards the drop at +z
	var t := k.trim; bar(k, Vector3(0, 0.13, -0.133), Vector3(4.0, 0.42, 0.28), k.shade(t, 1.1), STEEL, 0.02); bar(k, Vector3(0, 0.352, -0.14), Vector3(4.0, 0.03, 0.34), k.shade(t, 1.5), STEEL)
	stripes(k, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), -2.0, 2.0, 0.17, 0.30, 0.292); stripes(k, I, -2.0, 2.0, 0.12, 0.38, 0.018)
	bar(k, Vector3(0, 0.55, -0.14), Vector3(0.13, 0.44, 0.13), t, STEEL, 0.02); bar(k, Vector3(0, 0.80, -0.14), Vector3(0.17, 0.08, 0.17), glow(AMBER, 1.3), ON, 0.02); bar(k, Vector3(0, 0.86, -0.14), Vector3(0.20, 0.04, 0.20), t, STEEL, 0.01)

static func rail(k: Kit, v: int) -> void: # +z is the drop. 0 bars, 1 a panel of mesh with a plate wired to it
	var t := k.trim; for s: float in [-1.96, 0.0, 1.96]: bar(k, Vector3(s, 0.45, -0.08), Vector3(0.06, 1.24, 0.08), t, STEEL); bar(k, Vector3(s, 0.02, -0.10), Vector3(0.16, 0.03, 0.16), k.shade(t, 0.8), STEEL)
	k.base.sweep([Vector3(-2, 1.07, -0.08), Vector3(2, 1.07, -0.08)], 0.036, Parts.solid(SAFE), CLEAN, I, 8, 1); bar(k, Vector3(0, 0.08, -0.036), Vector3(4.0, 0.16, 0.025), Parts.solid(SAFE), CLEAN)
	if v == 0: for y: float in [0.38, 0.72]: k.base.sweep([Vector3(-2, y, -0.08), Vector3(2, y, -0.08)], 0.022, k.shade(t, 1.6), STEEL, I, 6, 1)
	else:
		for s: float in [-1.0, 1.0]:
			for q in 5: bar(k, Vector3(s * 0.98, 0.36 + q * 0.125, -0.08), Vector3(1.86, 0.012, 0.012), k.shade(t, 1.7), STEEL)
			for e: Array in [[0.24, 0], [0.98, 0]]: bar(k, Vector3(s * 0.98, e[0], -0.08), Vector3(1.86, 0.03, 0.03), k.shade(t, 1.4), STEEL)
			for q in 11: Built.strut(k.det, Vector3(s * 0.98 - 0.92 + q * 0.155, 0.24, -0.085), Vector3(s * 0.98 - 0.92 + (q + 2) * 0.155, 0.98, -0.085), 0.013, k.shade(t, 1.7)); Built.strut(k.det, Vector3(s * 0.98 - 0.92 + (q + 2) * 0.155, 0.24, -0.075), Vector3(s * 0.98 - 0.92 + q * 0.155, 0.98, -0.075), 0.013, k.shade(t, 1.7))
		var x := k.rng.randf_range(-1.2, 1.2); for s: float in [0.0, PI]: var f := Transform3D(Basis(Vector3.UP, s), Vector3(x, 0.60, -0.08)); k.bx(k.base, f, Vector3(0, 0, 0.022), Vector3(0.62, 0.40, 0.012), k.shade(k.main, 1.1), CLEAN, 0.0); k.decal([4, 5, 7][k.rng.randi() % 3], 0, 0, 0.42, 0.42, f, Color(0.95, 0.9, 0.85), 0.031)

# ---------------------------------------------------------------- the works: what stands on them

static func _forge_solid(rec: Dictionary, what: String, _v: int) -> void:
	if what.begins_with("line"):
		Built.box(rec, Vector3(8, 0.29, 0), Vector3(15.9, 0.58, 1.80)); for x: float in [0.98, 15.02]: Built.box(rec, Vector3(x, 1.65, 0), Vector3(1.92, 3.3, 2.5))
		var mid := AssemblyLine.at(AssemblyLine.MID).origin.x; for e: Array in [[-1.45, 1.42], [1.45, 1.42], [0.0, -1.42]]: Built.box(rec, Vector3(mid + float(e[0]), 2.0, e[1]), Vector3(0.34, 4.0, 0.30))
		if what == "line_gun": Built.box(rec, Vector3(mid, 1.65, 0), Vector3(1.9, 3.3, 2.5))
		else: for s: float in [-1.0, 1.0]: Built.box(rec, Vector3(mid + s * 1.36, 0.6, -1.42), Vector3(0.62, 1.2, 0.62))
		Built.box(rec, Vector3(mid + 2.5, 0.55, 1.42), Vector3(0.7, 1.1, 0.42)); for x: float in RACKS: Built.box(rec, Vector3(x, 1.15, -1.47), Vector3(3.0, 2.3, 0.86))
		return
	match what:
		"caisson": Built.drum(rec, Vector3.ZERO, 0.86, 4.62)
		"column": Built.box(rec, Vector3(0, 9.2, 0), Vector3(0.50, 18.6, 0.62))
		"furnace": Built.drum(rec, Vector3.ZERO, 4.5, 3.3); Built.cone(rec, Vector3.ZERO, [[3.2, 4.4], [6.6, 4.9], [15.0, 3.3], [18.6, 2.0]]); Built.box(rec, Vector3(0, 2.85, 6.9), Vector3(1.3, 0.75, 5.6))
		"leg": Built.box(rec, Vector3(0, -2.4, 0), Vector3(0.34, 4.2, 0.34))
		"pile": Built.drum(rec, Vector3(0, -4.6, 0), 0.62, 4.3)

static func _forge_thing(k: Kit, what: String, v: int) -> void:
	if what.begins_with("line"): _line(k, what.substr(5)); return
	match what:
		"caisson": _caisson(k)
		"column": _column(k)
		"furnace": _furnace(k, v)
		"leg": # under a walkway: one post, its foot and its shoe
			var t := k.trim; bar(k, Vector3(0, -2.35, 0), Vector3(0.24, 4.3, 0.24), k.shade(t, 1.15), STEEL, 0.02); bar(k, Vector3(0, -4.42, 0), Vector3(0.52, 0.12, 0.52), t, STEEL, 0.02); bar(k, Vector3(0, -0.42, 0), Vector3(0.44, 0.16, 0.44), t, STEEL, 0.02); bar(k, Vector3(0, -2.65, 0), Vector3(0.262, 1.2, 0.262), Parts.solid(SAFE), CLEAN, 0.02)
			for q in 4: k.det.bolt(Vector3(0.19 if q % 2 else -0.19, 0.19 if q < 2 else -0.19, -4.36), 0.03, k.extra, STEEL, UP)
		"squares": # where the finished ones wait, painted on the floor
			for q in 12: var x := (q % 6 - 2.5) * 1.25; var z := (q / 6 - 0.5) * 1.5; for s: float in [-1.0, 1.0]: k.base.plate(x + s * 0.46, -z, 0.07, 0.99, 0.024, 0.0, Parts.solid(SAFE), CLEAN, UP); k.base.plate(x, -z + s * 0.46, 0.85, 0.07, 0.024, 0.0, Parts.solid(SAFE), CLEAN, UP)
		"pile": # the same over the melt: a cased pile with a crust round its foot
			var b := k.base; var n0 := b.v.size(); b.lathe([[-4.6, 0.60], [-1.1, 0.60], [-1.1, 0.72], [-0.62, 0.72], [-0.62, 0.50], [-0.36, 0.50], [-0.36, 0.30], [-0.08, 0.30]], 18, k.main, OLD)
			for y: float in [-2.2, -1.5]: b.lathe([[y - 0.10, 0.62], [y - 0.10, 0.67], [y + 0.10, 0.67], [y + 0.10, 0.62]], 18, k.trim, STEEL)
			b.lathe([[-3.6, 1.10], [-3.1, 0.98], [-2.7, 0.76], [-2.45, 0.60]], 11, Parts.solid("3e312c"), ROCK); scorch(b, n0, -4.4, -1.4)

static func _caisson(k: Kit) -> void: # rounds off the corner of a pier
	var b := k.base; var n0 := b.v.size(); b.lathe([[-0.2, 0.84], [4.30, 0.84], [4.30, 0.95], [4.62, 0.95], [4.66, 0.88], [4.66, 0.0]], 24, k.shade(k.main, 0.95), k.face)
	for y: float in [0.9, 2.1, 3.3]: b.lathe([[y - 0.13, 0.85], [y - 0.13, 0.91], [y + 0.13, 0.91], [y + 0.13, 0.85]], 24, k.trim, STEEL)
	b.lathe([[-0.4, 1.55], [0.25, 1.38], [0.62, 1.12], [0.95, 0.85]], 13, Parts.solid("3e312c"), ROCK); scorch(b, n0, 0.2, 3.4)
	b.lathe([[4.66, 0.30], [4.98, 0.30], [5.02, 0.24], [5.02, 0.0]], 14, k.trim, STEEL); b.lathe([[4.80, 0.31], [4.80, 0.33], [4.90, 0.33], [4.90, 0.31]], 14, glow(AMBER, 1.2), ON)

static func _column(k: Kit) -> void: # carries the roof and the rails of the crane; flanges face across the hall
	var t := k.shade(k.trim, 1.25); var b := k.base; var H := ROOFY - T
	for s: float in [-1.0, 1.0]: bar(k, Vector3(0, H * 0.5, s * 0.27), Vector3(0.46, H, 0.05), t, STEEL)
	bar(k, Vector3(0, H * 0.5, 0), Vector3(0.05, H, 0.50), k.shade(t, 0.8), STEEL)
	for q in 9: bar(k, Vector3(0, 1.0 + q * 2.05, 0), Vector3(0.40, 0.05, 0.48), t, STEEL)
	bar(k, Vector3(0, 0.05, 0), Vector3(0.86, 0.10, 0.96), k.trim, STEEL, 0.02); bar(k, Vector3(0, 0.17, 0), Vector3(0.70, 0.16, 0.80), k.shade(k.main, 0.9), k.face, 0.03)
	for q in 4: k.det.bolt(Vector3(0.36 if q % 2 else -0.36, 0.40 if q < 2 else -0.40, 0.10), 0.04, k.extra, STEEL, UP)
	for s: float in [-1.0, 1.0]: # the bottom two metres are padded and striped: somebody always reverses into them
		bar(k, Vector3(0, 1.05, s * 0.315), Vector3(0.48, 1.6, 0.06), k.shade(t, 0.9), CLEAN, 0.02); var f := Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 1.05, 0)); for q in 3: k.decal(8, 0, (q - 1) * 0.52, 0.46, 0.52, f, Color.WHITE, 0.349)
	Built.cube(b, I, Vector3(0, 13.1, 0), Vector3(0.7, 0.5, 1.5), k.trim, STEEL); for s: float in [-1.0, 1.0]: Built.strut(b, Vector3(0, 12.0, s * 0.27), Vector3(0, 12.9, s * 0.72), 0.12, k.trim)
	tube(k, [Vector3(0.17, 0.3, 0.05), Vector3(0.17, H, 0.05)], 0.05, k.extra, STEEL, 6, 1); tube(k, [Vector3(0.13, 0.3, -0.10), Vector3(0.13, H, -0.10)], 0.035, Parts.solid("16181a"), STEEL, 6, 1)

static func _furnace(k: Kit, _v: int) -> void: # taps towards +z
	var b := k.base; var t := k.trim; var c := k.shade(k.main, 0.95); var rust := k.extra; var n0 := b.v.size()
	# hearth, belly, shaft and throat
	b.lathe([[0.0, 4.55], [0.5, 4.55], [0.5, 4.36], [3.0, 4.36], [3.0, 4.52], [3.25, 4.52], [3.5, 4.3], [4.6, 4.45], [6.4, 4.75], [6.6, 4.85], [7.0, 4.85], [7.2, 4.72], [15.2, 3.22], [15.4, 3.42], [15.8, 3.42], [16.0, 3.1], [17.6, 2.5], [18.4, 1.7], [18.4, 0.0]], 40, c, STEEL)
	for y: float in [1.1, 1.9, 2.6, 8.6, 10.2, 11.8, 13.4]: var r := 4.40 if y < 3.0 else lerpf(4.72, 3.22, (y - 7.2) / 8.0) + 0.03; b.lathe([[y - 0.09, r - 0.06], [y - 0.09, r + 0.05], [y + 0.09, r + 0.05 - (0.034 if y > 3 else 0.0)], [y + 0.09, r - 0.08]], 40, k.shade(t, 1.2), STEEL)
	for q in 20: var a := q * TAU / 20; var d := Vector3(cos(a), 0, sin(a)); Built.strut(b, d * 4.80 + Vector3.UP * 7.2, d * 3.28 + Vector3.UP * 15.2, 0.13, k.shade(t, 1.1)) # stiffeners up the shaft
	for q in 40: var a := (q + 0.5) * TAU / 40; k.det.bolt(Vector3.ZERO, 0.06, rust, STEEL, Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(cos(a), 0, sin(a)) * 4.52 + Vector3.UP * 3.12))
	# the hot blast: a ring main and the legs that carry it in, each with a peephole
	ring(b, Vector3(0, 6.0, 0), 5.75, 0.46, k.shade(rust, 0.95), RUST, 40)
	for q in 14:
		var a := (q + 0.5) * TAU / 14 + PI * 0.5; if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.36: continue
		var d := Vector3(cos(a), 0, sin(a)); tube(k, [d * 5.75 + Vector3.UP * 5.6, d * 5.75 + Vector3.UP * 4.6, d * 5.35 + Vector3.UP * 3.95, d * 4.25 + Vector3.UP * 3.62], [0.20, 0.20, 0.18, 0.15], k.shade(t, 1.4), STEEL, 9, 3)
		var f := Transform3D(Basis(Vector3.UP, PI * 0.5 - a), d * 5.62 + Vector3.UP * 4.25); k.bx(b, f, Vector3.ZERO, Vector3(0.34, 0.30, 0.30), t, STEEL, 0.03); k.bx(b, f, Vector3(0, 0, 0.16), Vector3(0.13, 0.13, 0.02), glow("ff8a2a", 2.4), ON, 0.0)
		if q % 2: Built.strut(b, d * 5.75 + Vector3.UP * 6.4, d * 4.6 + Vector3.UP * 7.6, 0.14, t)
	# round galleries
	for e: Array in [[7.9, 5.75, 4.6], [12.6, 4.95, 3.7], [15.9, 4.5, 3.2]]:
		b.lathe([[e[0], e[2]], [e[0], e[1]], [e[0] + 0.10, e[1]], [e[0] + 0.10, e[2]]], 40, k.shade(t, 1.3), DECK)
		for y: float in [0.62, 1.12]: ring(b, Vector3(0, e[0] + y, 0), e[1] - 0.08, 0.035, k.shade(t, 1.7), STEEL, 32)
		for q in 20: var a := q * TAU / 20; var d := Vector3(cos(a), 0, sin(a)); Built.cube(b, Transform3D(Basis(Vector3.UP, -a), d * (float(e[1]) - 0.08) + Vector3.UP * (float(e[0]) + 0.6)), Vector3.ZERO, Vector3(0.05, 1.1, 0.05), k.shade(t, 1.5), STEEL); if q % 2 == 0: Built.strut(b, d * (float(e[1]) - 0.15) + Vector3.UP * float(e[0]), d * float(e[2]) + Vector3.UP * (float(e[0]) - 1.0), 0.09, t)
	# gas off the top: four uptakes that meet in two, and one main that comes down behind
	for q in 4: var a := (q + 0.5) * TAU / 4; var d := Vector3(cos(a), 0, sin(a)); tube(k, [d * 1.9 + Vector3.UP * 17.2, d * 2.7 + Vector3.UP * 19.2, d * 2.5 + Vector3.UP * 22.0, Vector3(d.x * 1.6, 24.4, 0), Vector3(d.x * 0.5, 25.0, 0)], [0.5, 0.5, 0.5, 0.48, 0.46], k.shade(c, 1.05), STEEL, 12, 4)
	tube(k, [Vector3(0, 25.0, 0), Vector3(0, 25.3, -2.4), Vector3(0, 24.0, -5.4), Vector3(0, 20.0, -6.6), Vector3(0, 8.0, -6.8), Vector3(0, -4.6, -6.8)], [0.55, 0.72, 0.80, 0.80, 0.80, 0.80], k.shade(c, 0.98), STEEL, 14, 4); b.lathe([[24.6, 0.3], [25.6, 0.3], [25.6, 0.42], [26.3, 0.42], [26.3, 0.2]], 12, t, STEEL)
	for y: float in [3.0, 9.0, 15.0]: b.lathe([[y - 0.14, 0.78], [y - 0.14, 0.95], [y + 0.14, 0.95], [y + 0.14, 0.78]], 16, t, STEEL, Transform3D(Basis(), Vector3(0, 0, -6.8)))
	# skip hoist up the side
	for s: float in [-1.0, 1.0]: Built.strut(b, Vector3(-5.9 + s * 0.6, 0.0, -5.2), Vector3(-0.9 + s * 0.5, 19.0, -1.0), 0.22, k.shade(t, 1.1))
	for q in 15: var u := (q + 0.5) / 15.0; Built.strut(b, Vector3(-6.5, 0, -5.2).lerp(Vector3(-1.4, 19.0, -1.0), u), Vector3(-5.3, 0, -5.2).lerp(Vector3(-0.4, 19.0, -1.0), u + 0.03 * (1 if q % 2 else -1)), 0.10, t)
	# the tap hole, and the trough that takes it over the walkway to the channel
	k.bx(b, I, Vector3(0, 2.05, 4.4), Vector3(2.3, 2.9, 0.7), k.shade(t, 1.1), STEEL, 0.10); b.lathe([[0.0, 0.62], [0.22, 0.62], [0.22, 0.40], [0.06, 0.36]], 18, k.shade(t, 0.7), STEEL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 3.05, 4.75))); b.lathe([[0.07, 0.38], [0.075, 0.02]], 18, glow("ffb050", 2.6), ON, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 3.05, 4.75)))
	for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 0.52, 3.02, 6.95), Vector3(0.22, 0.52, 4.9), k.shade(c, 0.72), OLD, 0.03); bar(k, Vector3(s * 0.65, 2.98, 6.95), Vector3(0.05, 0.40, 4.8), t, STEEL)
	bar(k, Vector3(0, 2.72, 6.95), Vector3(1.26, 0.22, 4.9), k.shade(c, 0.6), OLD); bar(k, Vector3(0, 2.66, 9.42), Vector3(1.4, 0.34, 0.12), t, STEEL)
	for z: float in [5.6, 7.3, 9.0]: bar(k, Vector3(0, 2.56, z), Vector3(1.55, 0.12, 0.18), t, STEEL)
	for z: float in [9.0]: for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 0.86, 1.30, z), Vector3(0.16, 2.6, 0.16), k.shade(t, 1.2), STEEL, 0.02); bar(k, Vector3(s * 0.86, 0.06, z), Vector3(0.36, 0.12, 0.36), t, STEEL, 0.02)
	k.decal(4, 1.55, 2.0, 0.8, 0.8, Transform3D(Basis(Vector3.UP, 0.32), Vector3(0, 0, 0)), Color.WHITE, 4.40)
	scorch(b, n0, 1.0, 9.0, 0.5)

## What stands still of one section of a line, see AssemblyLine: the bed, a booth at either end, and the frame over the station.
static func _line(k: Kit, job: String) -> void:
	var b := k.base; var t := k.trim; var y := AssemblyLine.TOP; var L := AssemblyLine.LONG; var mid := AssemblyLine.at(AssemblyLine.MID).origin.x; var paint := k.shade(k.main, 1.25)
	Built.cube(b, I, Vector3(L * 0.5, 0.26, 0), Vector3(L - 0.2, 0.46, 1.30), k.shade(t, 0.35), STEEL)
	for s: float in [-1.0, 1.0]:
		bar(k, Vector3(L * 0.5, y - 0.13, s * 0.80), Vector3(L - 0.1, 0.26, 0.14), paint, CLEAN, 0.02); bar(k, Vector3(L * 0.5, y - 0.007, s * 0.80), Vector3(L - 0.1, 0.03, 0.16), k.shade(t, 1.8), STEEL); bar(k, Vector3(L * 0.5, 0.05, s * 0.80), Vector3(L - 0.1, 0.10, 0.18), t, STEEL)
		var f := Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(L * 0.5, 0, 0)); stripes(k, f, -6.0, 6.0, y - 0.13, 0.17, 0.872)
		for q in 9: bar(k, Vector3(0.4 + q * 1.9, 0.18, s * 0.80), Vector3(0.16, 0.30, 0.15), t, STEEL)
		for q in 5: bar(k, Vector3(FIRSTX + (q + 1) * AssemblyLine.PITCH, y - 0.13, s * 0.876), Vector3(0.42, 0.05, 0.012), glow("ffd9a8", 1.0) if s > 0 else k.shade(t, 1.6), ON if s > 0 else STEEL)
	for e: Array in [[0.98, -1.0], [L - 0.98, 1.0]]: _booth(k, e[0], e[1], 1.92)
	if job == "gun": _booth(k, mid, 0.0, 1.9)
	# the frame over the station, with the hoist in it
	for e: Array in [[-1.45, 1.42], [1.45, 1.42], [0.0, -1.42]]:
		var px: float = mid + float(e[0]); var pz: float = e[1]; bar(k, Vector3(px, 2.0, pz), Vector3(0.19, 4.0, 0.19), Parts.solid(SAFE), CLEAN, 0.02); bar(k, Vector3(px, 0.06, pz), Vector3(0.48, 0.12, 0.44), t, STEEL, 0.02); bar(k, Vector3(px, 0.72, pz), Vector3(0.202, 1.0, 0.202), k.shade(t, 0.6), CLEAN, 0.02)
		for q in 4: k.det.bolt(Vector3.ZERO, 0.028, k.extra, STEEL, Transform3D(UP.basis, Vector3(px + (0.18 if q % 2 else -0.18), 0.12, pz + (0.16 if q < 2 else -0.16))))
	bar(k, Vector3(mid, 4.05, 1.42), Vector3(3.10, 0.24, 0.20), Parts.solid(SAFE), CLEAN, 0.02); bar(k, Vector3(mid, 4.05, 0), Vector3(0.30, 0.30, 2.84), Parts.solid(SAFE), CLEAN, 0.02); for s: float in [-1.0, 1.0]: Built.strut(b, Vector3(mid + s * 1.40, 3.2, 1.42), Vector3(mid + s * 0.72, 3.95, 1.42), 0.11, Parts.solid(SAFE))
	bar(k, Vector3(mid, 4.50, 1.46), Vector3(3.0, 0.56, 0.08), Parts.solid("1b1c1e"), CLEAN, 0.02); for s: float in [-1.0, 1.0]: bar(k, Vector3(mid, 4.50 + s * 0.30, 1.47), Vector3(3.06, 0.05, 0.13), t, STEEL); bar(k, Vector3(mid + s * 1.0, 4.25, 1.42), Vector3(0.10, 0.2, 0.08), t, STEEL)
	bar(k, Vector3(mid, 4.84, 1.60), Vector3(2.4, 0.05, 0.10), t, STEEL); bar(k, Vector3(mid, 4.81, 1.60), Vector3(2.3, 0.02, 0.06), glow("fff0d8", 1.6), ON); for s: float in [-1.0, 1.0]: bar(k, Vector3(mid + s * 0.9, 4.82, 1.53), Vector3(0.04, 0.04, 0.16), t, STEEL)
	for x: float in RACKS: _rack(k, Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, -1.47)))
	if job != "gun": for s: float in [-1.0, 1.0]: # what the arms are bolted to
		var o := Vector3(mid + s * 1.36, 0, -1.42); bar(k, o + Vector3(0, 0.04, 0), Vector3(0.84, 0.08, 0.80), t, STEEL, 0.02); bar(k, o + Vector3(0, 0.29, 0), Vector3(0.52, 0.44, 0.52), paint, CLEAN, 0.03); bar(k, o + Vector3(0, 0.50, 0), Vector3(0.70, 0.05, 0.66), t, STEEL, 0.01)
		for q in 4: k.det.bolt(Vector3.ZERO, 0.032, k.extra, STEEL, Transform3D(UP.basis, o + Vector3(0.34 if q % 2 else -0.34, 0.08, 0.32 if q < 2 else -0.32)))
		stripes(k, Transform3D(Basis(), o), -0.24, 0.24, 0.29, 0.14, 0.265)
	if job in ["body", "arms", "head"]:
		for s: float in [-1.0, 1.0]: bar(k, Vector3(mid + s * 0.62, 4.0, 0), Vector3(0.06, 0.95, 1.1), paint, CLEAN, 0.02); bar(k, Vector3(mid, 4.0, s * 0.56), Vector3(1.28, 0.95, 0.06), paint, CLEAN, 0.02)
		bar(k, Vector3(mid, 4.52, 0), Vector3(1.36, 0.10, 1.22), t, STEEL, 0.02); b.lathe([[4.55, 0.20], [5.0, 0.20], [5.0, 0.0]], 14, t, STEEL, Transform3D(Basis(), Vector3(mid, 0, 0))); stripes(k, I, mid - 0.62, mid + 0.62, 3.62, 0.18, 0.592)
	elif job == "paint": # hoods either side that draw the mist away
		for z: float in [-0.75, 0.55]: bar(k, Vector3(mid, 3.92, z), Vector3(2.44, 0.09, 0.09), t, STEEL)
		for s: float in [-1.0, 1.0]: k.bx(b, I, Vector3(mid + s * 1.15, 3.35, -0.1), Vector3(0.10, 1.2, 1.9), k.shade(paint, 1.1), CLEAN, 0.02); tube(k, [Vector3(mid + s * 1.15, 3.9, -0.5), Vector3(mid + s * 1.15, 4.3, -0.5), Vector3(mid + s * 0.5, 4.5, -0.5), Vector3(mid, 4.5, -0.5)], 0.17, Parts.solid("a8aeb0"), STEEL, 12, 4)
	elif job == "wake": for s: float in [-1.0, 1.0]: b.lathe([[4.2, 0.10], [4.35, 0.30], [4.42, 0.12], [4.52, 0.30], [4.60, 0.12], [4.70, 0.30], [4.78, 0.12], [4.9, 0.22], [5.05, 0.0]], 16, Parts.solid("b06a38"), Vector2(0, 0.3), Transform3D(Basis(), Vector3(mid, 0, s * 0.75)))
	# a desk with a screen, for whoever still looks at it
	var x := mid + 2.5; bar(k, Vector3(x, 0.45, 1.42), Vector3(0.60, 0.90, 0.32), paint, CLEAN, 0.02); bar(k, Vector3(x, 0.97, 1.42), Vector3(0.68, 0.10, 0.44), t, STEEL, 0.02, Vector3(0.42, 0, 0)); bar(k, Vector3(x - 0.10, 1.035, 1.445), Vector3(0.36, 0.012, 0.26), glow("7fd8ff", 0.55), ON, 0.0, Vector3(0.42, 0, 0)); for q in 3: bar(k, Vector3(x + 0.22, 1.045 - q * 0.036, 1.37 + q * 0.08), Vector3(0.05, 0.03, 0.05), [glow("ff5a3a", 0.9), glow("ffd23a", 0.8), glow("7dff5a", 0.8)][q], ON, 0.0, Vector3(0.42, 0, 0))
const FIRSTX := 1.1
const RACKS := [3.9, 12.1] # along a line, behind it
static func _booth(k: Kit, x: float, side: float, w: float) -> void: # hides what goes in and what comes out; side: which end is shut, 0 neither
	var t := k.trim; var p := k.shade(k.main, 1.25); var b := k.base; var y := AssemblyLine.TOP; var black := Parts.solid("0a0a0b"); var n0 := b.v.size()
	for s: float in [-1.0, 1.0]:
		bar(k, Vector3(x, 1.66, s * 1.18), Vector3(w, 3.28, 0.12), p, CLEAN, 0.02); bar(k, Vector3(x, 1.75, s * 1.11), Vector3(w - 0.1, 2.9, 0.02), black, CONC)
		var f := Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(x, 0, 0)); b.plate(0, 1.75, w - 0.5, 1.5, 0.03, 0.02, k.shade(p, 0.85), CLEAN, f.translated_local(Vector3(0, 0, 1.24))); stripes(k, f, -w * 0.5 + 0.06, w * 0.5 - 0.06, 0.24, 0.30, 1.262)
		for e: float in [-1.0, 1.0]: k.bx(b, f, Vector3(e * w * 0.27, 1.75, 1.262), Vector3(0.05, 1.36, 0.03), k.shade(p, 0.6), CLEAN, 0.0)
		for q in 10: k.det.bolt(Vector3([-1.0, 1.0][q % 2] * (w * 0.5 - 0.17), 0.52 + (q / 2) * 0.62, 1.242), 0.024, k.extra, STEEL, f)
		k.decal(q_decal(x + s), 0.0, 1.75, 0.72, 0.72, f, Color(0.32, 0.31, 0.30, 0.9), 1.275); k.bx(b, f, Vector3(w * 0.5 - 0.30, 1.42, 1.29), Vector3(0.20, 0.34, 0.10), t, CLEAN, 0.02); k.bx(b, f, Vector3(w * 0.5 - 0.30, 1.50, 1.342), Vector3(0.05, 0.05, 0.02), glow("7dff5a", 1.0), ON, 0.0); tube(k, [f * Vector3(w * 0.5 - 0.30, 1.6, 1.28), f * Vector3(w * 0.5 - 0.30, 3.3, 1.28)], 0.025, black, STEEL, 6, 1)
		for q in 5: k.bx(k.det, f, Vector3(0, 2.72 + q * 0.07, 1.25), Vector3(w - 0.6, 0.03, 0.05), t, STEEL, 0.0, Vector3(0.6, 0, 0))
		for e: float in [-1.0, 1.0]: # the frame of each opening
			bar(k, Vector3(x + e * (w * 0.5 - 0.05), 1.66, s * 1.06), Vector3(0.18, 3.28, 0.20), Parts.solid(SAFE) if e * side <= 0.0 else t, CLEAN, 0.02)
	bar(k, Vector3(x, 3.32, 0), Vector3(w + 0.08, 0.16, 2.56), t, STEEL, 0.03); bar(k, Vector3(x, 3.22, 0), Vector3(w - 0.1, 0.02, 2.2), black, CONC); bar(k, Vector3(x, 3.52, 0.35), Vector3(w * 0.55, 0.30, 0.9), k.shade(p, 0.8), CLEAN, 0.03)
	b.lathe([[3.66, 0.26], [3.78, 0.26], [3.82, 0.20], [3.82, 0.0]], 16, t, STEEL, Transform3D(Basis(), Vector3(x, 0, 0.35))); tube(k, [Vector3(x - w * 0.27, 3.52, 0.35), Vector3(x - w * 0.42, 3.52, 0.35), Vector3(x - w * 0.42, 3.52, -0.5), Vector3(x - w * 0.42, 3.36, -0.7)], 0.10, k.shade(t, 1.6), STEEL, 9, 3); b.lathe([[3.40, 0.07], [3.44, 0.07], [3.44, 0.055], [3.58, 0.055], [3.60, 0.03], [3.60, 0.0]], 10, glow("ffb03a", 1.5), ON, Transform3D(Basis(), Vector3(x + w * 0.38, 0, -0.9)))
	for e: float in [-1.0, 1.0]:
		if e * side > 0.0: # the shut end
			bar(k, Vector3(x + e * (w * 0.5 - 0.02), 1.66, 0), Vector3(0.08, 3.26, 2.3), p, CLEAN, 0.02); var g := Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(x + e * (w * 0.5 + 0.02), 0, 0)); b.plate(0, 1.35, 1.1, 2.3, 0.03, 0.02, k.shade(t, 1.3), STEEL, g); k.decal(4, 0, 1.9, 0.6, 0.6, g, Color.WHITE, 0.035); bar(k, Vector3(x + e * (w * 0.5 + 0.05), 2.86, 0), Vector3(0.05, 0.07, 0.5), glow("7dff5a", 0.9), ON); bar(k, Vector3(x + e * (w * 0.5 + 0.07), 1.3, 0.42), Vector3(0.05, 0.05, 0.22), k.shade(t, 2.0), STEEL)
		else: # a curtain of rubber strips; the ones in the middle have been pushed aside
			for q in 9: if absi(q - 4) > 1: bar(k, Vector3(x + e * (w * 0.5 - 0.10), (y + 3.05) * 0.5, (q - 4) * 0.215), Vector3(0.02, 3.05 - y, 0.20), k.shade(t, 0.5), CLEAN, 0.0, Vector3(0, 0, 0))
			bar(k, Vector3(x + e * (w * 0.5 - 0.05), 3.10, 0), Vector3(0.19, 0.22, 1.94), Parts.solid(SAFE), CLEAN, 0.02)
	scorch(b, n0, -0.2, 3.0, 0.62)
static func q_decal(x: float) -> int: return absi(int(x * 7.0)) % 4

static func _rack(k: Kit, f: Transform3D) -> void: # shelves for spare parts; what lies on them is put there by furnish()
	var t := Parts.solid("3c5a78"); var b := k.base; for x: float in [-1.46, 0.0, 1.46]: for z: float in [-0.38, 0.38]: k.bx(b, f, Vector3(x, 1.15, z), Vector3(0.07, 2.3, 0.05), t, STEEL, 0.0); k.bx(b, f, Vector3(x, 0.02, z), Vector3(0.14, 0.04, 0.12), t, STEEL, 0.0)
	for y: float in [0.16, 0.86, 1.56, 2.26]:
		k.bx(b, f, Vector3(0, y, 0), Vector3(2.96, 0.035, 0.80), k.shade(k.trim, 1.5), STEEL, 0.0); for z: float in [-0.40, 0.40]: k.bx(b, f, Vector3(0, y - 0.03, z), Vector3(2.96, 0.10, 0.035), k.shade(Parts.solid(RIG), 0.85), CLEAN, 0.0)
	for s: float in [-1.0, 1.0]: Built.strut(b, f * Vector3(s * 1.46, 0.2, -0.38), f * Vector3(s * 1.46, 1.5, 0.38), 0.035, t); Built.strut(b, f * Vector3(s * 0.05, 0.2, -0.40), f * Vector3(s * 1.42, 2.2, -0.40), 0.03, t)

static func _pod(k: Kit, v: int) -> void: # a container with one side off and four finished robots in it, looking along +z
	var b := k.base; var t := k.trim; var c := k.vary(Parts.solid(["2f5668", "8a3f1e", "6a6f52"][(v + k.rng.randi()) % 3]), 0.08); var n0 := b.v.size()
	bar(k, Vector3(0, 0.12, 0), Vector3(4.4, 0.24, 1.7), t, STEEL, 0.02); b.plate(0, 0.02, 4.1, 1.5, 0.225, 0.0, k.shade(t, 1.6), DECK, UP)
	for q in 14: bar(k, Vector3((q - 6.5) * 0.305, 1.45, -0.77 + (0.03 if q % 2 else -0.03)), Vector3(0.30, 2.45, 0.05), k.shade(c, 1.0 if q % 2 else 0.9), CLEAN)
	for s: float in [-1.0, 1.0]:
		for q in 5: bar(k, Vector3(s * (2.13 + (0.02 if q % 2 else -0.02)), 1.45, (q - 2) * 0.31), Vector3(0.05, 2.45, 0.30), k.shade(c, 1.0 if q % 2 else 0.9), CLEAN)
		for z: float in [-0.80, 0.80]: bar(k, Vector3(s * 2.13, 1.42, z), Vector3(0.14, 2.78, 0.12), k.shade(c, 0.75), CLEAN, 0.01); bar(k, Vector3(s * 2.13, 0.10, z), Vector3(0.24, 0.22, 0.22), k.shade(t, 1.4), STEEL, 0.02); bar(k, Vector3(s * 2.13, 2.76, z), Vector3(0.24, 0.20, 0.22), k.shade(t, 1.4), STEEL, 0.02)
	for z: float in [-0.80, 0.80]: bar(k, Vector3(0, 2.72, z), Vector3(4.2, 0.16, 0.12), k.shade(c, 0.75), CLEAN, 0.01)
	bar(k, Vector3(0, 2.74, 0), Vector3(4.2, 0.06, 1.56), k.shade(c, 0.9), CLEAN); bar(k, Vector3(0, 2.66, 0.62), Vector3(3.6, 0.04, 0.10), glow("fff0d8", 1.3), ON)
	for q in 4: # a cradle each: a mast, a bar across the hips and one across the chest
		var x := (q - 1.5) * 1.0; bar(k, Vector3(x, 1.2, -0.62), Vector3(0.10, 2.1, 0.10), k.shade(t, 1.5), STEEL); bar(k, Vector3(x, 1.16, -0.48), Vector3(0.30, 0.08, 0.20), Parts.solid(SAFE), CLEAN); bar(k, Vector3(x, 0.26, -0.25), Vector3(0.62, 0.05, 0.5), Parts.solid(SAFE), CLEAN)
		for s: float in [-1.0, 1.0]: bar(k, Vector3(x + s * 0.5, 1.45, -0.55), Vector3(0.04, 2.4, 0.40), k.shade(t, 1.2), STEEL)
	k.decal(1, 0.9, 1.6, 0.9, 0.9, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Color(0.9, 0.88, 0.82), 0.835); scorch(b, n0, -0.3, 2.0, 0.6)

static func _ladle(k: Kit) -> void: # a pot of melt on a rail bogie, on its way somewhere
	var b := k.base; var t := k.trim; var c := k.shade(k.main, 0.8); var n0 := b.v.size()
	for z: float in [-0.62, 0.62]: bar(k, Vector3(0, 0.05, z), Vector3(4.0, 0.10, 0.10), k.shade(t, 1.8), STEEL)
	for q in 6: bar(k, Vector3((q - 2.5) * 0.7, 0.02, 0), Vector3(0.22, 0.04, 1.7), k.shade(t, 0.7), STEEL)
	bar(k, Vector3(0, 0.62, 0), Vector3(3.3, 0.36, 1.5), k.shade(t, 1.1), STEEL, 0.03); for s: float in [-1.0, 1.0]: for x: float in [-1.15, 1.15]: b.lathe([[-0.05, 0.0], [-0.05, 0.28], [0.03, 0.28], [0.03, 0.32], [0.06, 0.32], [0.06, 0.0]], 16, k.shade(t, 1.5), STEEL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * -s), Vector3(x, 0.40, s * 0.62)))
	b.lathe([[0.86, 0.0], [0.90, 0.95], [1.3, 1.16], [2.9, 1.36], [2.9, 1.46], [3.06, 1.46], [3.06, 1.18], [2.72, 1.14]], 32, c, OLD); for y: float in [1.45, 2.35]: b.lathe([[y - 0.08, 1.18], [y - 0.08, 1.33 + (y - 1.45) * 0.12], [y + 0.08, 1.33 + (y - 1.45) * 0.12], [y + 0.08, 1.18]], 32, t, STEEL)
	for s: float in [-1.0, 1.0]: bar(k, Vector3(s * 1.55, 1.5, 0), Vector3(0.18, 1.7, 0.5), k.shade(t, 1.2), STEEL, 0.03); b.lathe([[0.0, 0.0], [0.0, 0.20], [0.5, 0.20], [0.5, 0.0]], 16, k.shade(t, 1.6), STEEL, Transform3D(Basis(Vector3.BACK, PI * 0.5 * -s), Vector3(s * 1.20, 2.05, 0)))
	for s: float in [-1.0, 1.0]: for q in 3: k.decal(8, (q - 1) * 1.0, 0.62, 0.9, 0.30, Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO), Color.WHITE, 0.765)
	b.sweep([Vector3(0.7, 3.04, 1.15), Vector3(0.75, 2.4, 1.24), Vector3(0.68, 1.7, 1.16)], [0.16, 0.13, 0.05], Parts.solid("4a3a34"), ROCK, I, 8, 4, 0.6); scorch(b, n0, 0.2, 2.6, 0.45)

static func _ingots(k: Kit) -> void: # still hot
	var t := k.trim; for x: float in [-0.85, 0.85]: bar(k, Vector3(x, 0.09, 0), Vector3(0.16, 0.18, 1.3), k.shade(t, 1.3), STEEL, 0.01)
	for y in 4: for q in (4 if y % 2 == 0 else 5):
		var heat := clampf(0.16 + 0.22 * y + k.rng.randf_range(-0.12, 0.12), 0.05, 1.0); var c := Parts.glow("ff5a1a", 0.0).lerp(Parts.glow("ffa04a", 1.0), heat); c.a = heat * 1.1; var at := Vector3(0, 0.30 + y * 0.225, (q - 1.5) * 0.31) if y % 2 == 0 else Vector3((q - 2.0) * 0.43, 0.30 + y * 0.225, 0)
		bar(k, at, Vector3(2.15, 0.20, 0.24) if y % 2 == 0 else Vector3(0.24, 0.20, 1.24), c if heat > 0.45 else k.shade(Parts.solid("5a3a30"), 0.8 + heat), ON if heat > 0.45 else STEEL, 0.03)

# ---------------------------------------------------------------- putting it all where it goes

## Which cells the plan's lines and furnaces keep people off. Before the spawn points are picked.
static func site(y: City) -> void:
	for op: Array in y.P.ops:
		match op[0]:
			"line": for x in range(op[1], int(op[2]) + 1): y.shut(1, Vector2i(x, op[3]))
			"rib": y.shut(1, Vector2i(roundi(op[1]), roundi(op[2]))); y.a._taken.append([y.at(1, op[1], op[2]), 1.8])
			"parade": for k: Array in y.ids: var d := y.pos(1, k[1]) - y.at(1, op[1], op[2]); if k[0] == 1 and absf(d.x) < int(op[3]) * 0.62 + 0.7 and absf(d.z) < int(op[4]) * 0.75 + 0.7: y.shut(1, k[1])
			"furnace":
				var at := y.at(1, op[1], op[2]); y.a._taken.append([at, 6.0]); for k: Array in y.ids: if k[0] == 1 and y.pos(1, k[1]).distance_to(at) < 5.4: y.shut(1, k[1])

static func furnish(y: City) -> void:
	if y.P.get("makes", "anthro") == "xeno": Brood.furnish(y); return
	var a := y.a; var W := y.W; var H := y.H
	for i in W * H: # caissons at the outer corners of the piers
		var c := Vector2i(i % W, i / W); if y.rock[0][i] == 0: continue
		for w: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			if not y.solid(0, c + Vector2i(w.x, 0)) and not y.solid(0, c + Vector2i(0, w.y)): a._structure("city_f_caisson", Transform3D(Basis(), y.at(0, c.x + w.x * 0.5, c.y + w.y * 0.5)), "round", 1)
	props(y)
	for op: Array in y.P.ops:
		if op[0] == "furnace": a._structure("city_f_furnace", Transform3D(Basis(), y.at(1, op[1], op[2])), "round", 1); pour(y, Transform3D(Basis(), y.at(1, op[1], op[2])))
		elif op[0] == "line":
			var f := Transform3D(Basis(), y.at(1, float(op[1]) - 0.5, op[3])) if op[4] > 0 else Transform3D(Basis(Vector3.UP, PI), y.at(1, float(op[2]) + 0.5, op[3])); a._structure("city_f_line_" + op[5], f, "forge", 1)
			for i in RACKS.size(): spares(a, y, f * Transform3D(Basis(Vector3.UP, PI), Vector3(RACKS[i], 0, -1.47)), {body = ["bodies", "bodies"], arms = ["limbs", "limbs"], head = ["heads", "heads"], paint = ["heads", "limbs"], wake = ["limbs", "bodies"], gun = ["heads", "bodies"]}[op[5]][i])
			var n := AssemblyLine.new(); n.transform = f; a.add_child(n); n.setup(a, op[5], y.P.get("makes", "anthro"), float(op[1]) * 0.37 + float(op[3])); var mid := AssemblyLine.at(AssemblyLine.MID).origin.x
			words(a, f * Transform3D(Basis(), Vector3(mid, 4.50, 1.505)), SIGNS[op[5]], 0.32, "f4ead8", 1.1, 60.0); a._lamp(f * Vector3(mid, 3.0, 0.75), Color("e8f0ff"), 1.0, 6.5)
		elif op[0] == "thing" and op[1] == "pod": var o := Transform3D(Basis(Vector3.UP, op[5] * PI * 0.5), y.at(op[2], op[3], op[4])); for q in 4: finished(a, y, o * Transform3D(Basis(Vector3.UP, PI), Vector3((q - 1.5) * 1.0, 0.285, -0.22)), true)
		elif op[0] == "thing" and op[1] == "ladle": var top := y.at(op[2], op[3], op[4]) + Vector3.UP * 2.80; pool(a, top, 1.16); a._lamp(top + Vector3.UP * 1.0, Color("ff9a4a"), 2.2, 9.0)
		elif op[0] == "thing" and op[1] == "ingots": a._lamp(y.at(op[2], op[3], op[4]) + Vector3.UP * 1.7, Color("ff7a3a"), 1.3, 6.0)
		elif op[0] == "parade": # x, z, how many across, how many deep, quarter turns
			var o := Transform3D(Basis(Vector3.UP, op[5] * PI * 0.5), y.at(1, op[1], op[2])); for q in int(op[3]) * int(op[4]): var p := Vector3((q % int(op[3]) - (int(op[3]) - 1) * 0.5) * 1.25, 0.0, (q / int(op[3]) - (int(op[4]) - 1) * 0.5) * 1.5); if q != 4: finished(a, y, o * Transform3D(Basis(), p + Vector3.UP * 0.02), true)
			a._structure("city_f_squares", o, "", 1)
	hall(y); overhead(y); world(y); horizon(y)

const SIGNS := {body = "1  BODIES", arms = "2  ARMS", head = "3  HEADS", paint = "4  PAINT", wake = "5  WAKE UP", gun = "6  HAND IT A GUN"}

## Whatever holds the walkways up where no wall does: legs down to the floor, piles in the melt.
static func props(y: City) -> void:
	var a := y.a
	for l in range(1, 3):
		for i in y.W * y.H:
			if y.on[l][i] != City.DECK: continue
			var c := Vector2i(i % y.W, i / y.W); var side := y.solid(l - 1, c + Vector2i(1, 0)) or y.solid(l - 1, c + Vector2i(-1, 0)) or y.solid(l - 1, c + Vector2i(0, 1)) or y.solid(l - 1, c + Vector2i(0, -1))
			if side: continue
			var under: int = y.stands(l - 1, c); var ns := y.stands(l, c + Vector2i(0, 1)) != City.AIR and y.stands(l, c + Vector2i(0, -1)) != City.AIR and y.stands(l, c + Vector2i(1, 0)) == City.AIR
			if under == City.LAVA or l == 2 and y.stands(1, c) == City.AIR and y.on[0][i] == City.LAVA: # a pair of piles per cell
				for s: float in [-1.0, 1.0]: a._structure("city_f_pile", Transform3D(Basis(), y.pos(1, c) + Vector3.UP * (0.12 if l == 2 else 0.0) + (Vector3(s * 1.5, 0, 0) if ns else Vector3(0, 0, s * 1.5))), "round", 1)
				if l == 2: for s: float in [-1.0, 1.0]: a._structure("city_f_leg", Transform3D(Basis(), y.pos(2, c) + (Vector3(s * 1.5, 0, 0) if ns else Vector3(0, 0, s * 1.5))), "", 1)
			elif under in [City.ROOF, City.DECK] and (c.x + c.y) % 2 == 0: for s: float in [-1.0, 1.0]: a._structure("city_f_leg", Transform3D(Basis(), y.pos(l, c) + (Vector3(s * 1.72, 0, 0) if ns else Vector3(0, 0, s * 1.72))), "", 1)

## The stream off the end of a trough, the glow under it, and the trough's own filling.
static func pour(y: City, at: Transform3D, z0 := 4.6, z1 := 9.45, h := 3.04) -> void:
	var a := y.a; var b := Parts.Builder.new(); var run := Color(0, 0.0, 0, 1); var tone := Color(a.cfg.magma.get("light", "ff8a3a"))
	Built.quad(b, Vector3(-0.42, h + 0.06, z0), Vector3(0.42, h + 0.06, z0), Vector3(0.42, h, z1), Vector3(-0.42, h, z1), Vector3(0, -9, 0), run, Vector2.ZERO)
	for i in 6: var q := b.v.size() - 6 + i; b.uv[q] = Vector2((b.v[q].x + 0.42) / 0.84, b.v[q].z)
	var pts := []; for i in 9: var u := i / 8.0; pts.append(Vector3(0, h - 7.25 * u * u, z1 + 1.35 * u))
	for i in 8:
		var w0 := lerpf(0.42, 0.24, sqrt(i / 8.0)); var w1 := lerpf(0.42, 0.24, sqrt((i + 1) / 8.0)); var p: Vector3 = pts[i]; var q: Vector3 = pts[i + 1]; var th0 := lerpf(0.05, 0.16, i / 8.0); var th1 := lerpf(0.05, 0.16, (i + 1) / 8.0)
		for s: float in [-1.0, 1.0]: # two skins, bulging: front and back
			var n := Vector3(0, 0, s); var A := [p + Vector3(-w0, 0, 0), p + n * th0, p + Vector3(w0, 0, 0)]; var B := [q + Vector3(-w1, 0, 0), q + n * th1, q + Vector3(w1, 0, 0)]
			for e in 2:
				var from := b.v.size(); Built.quad(b, A[e], A[e + 1], B[e + 1], B[e], p - n * 9.0, Color(1, 0, 0, 1), Vector2.ZERO)
				for j in range(from, b.v.size()): b.uv[j] = Vector2(0.5 + b.v[j].x / (w0 * 2.2), -b.v[j].y * 1.0)
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = melt(a); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.transform = at; a.add_child(mi)
	a._lamp(at * Vector3(0, h - 0.4, z1 + 1.45), tone, 3.2, 12.0 if h > 3.0 else 10.0)
	if h > 3.0: a._lamp(at * Vector3(0, h + 1.2, lerpf(z0, z1, 0.33)), tone.lightened(0.1), 1.6, 7.0)

static func melt(a: Arena) -> ShaderMaterial:
	if not a._mats.has("melt"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/melt.gdshader"); var c: Dictionary = a.cfg.magma; m.set_shader_parameter("deep", Color(c.deep)); m.set_shader_parameter("hot", Color(c.get("pour", "ffc070"))); a._mats.melt = m
	return a._mats.melt

## The hall: columns down both sides, trusses, a roof with a gap along its ridge, rails and a crane.
static func hall(y: City) -> void:
	var a := y.a; var h: Array = y.P.hall; var b := Parts.Builder.new(); var k := Kit.new(a._theme("forge"), 5); var t := k.shade(k.trim, 1.2); var z0 := y.at(0, 0, float(h[2]) - 0.5).z; var z1 := y.at(0, 0, float(h[3]) + 0.5).z; var zm := (z0 + z1) * 0.5; var X := []
	for x: float in h[4]: X.append(y.at(0, x, 0).x)
	for x: float in X: for s: float in [-1.0, 1.0]: a._structure("city_f_column", Transform3D(Basis(), Vector3(x, T, (z1 - 0.45) if s > 0 else (z0 + 0.45))), "", 1)
	var x0: float = X[0]; var x1: float = X[-1]
	for x: float in X: # a truss from column to column, higher in the middle
		var p := Vector3(x, ROOFY, z0 + 0.45); var q := Vector3(x, ROOFY, z1 - 0.45); var top := ROOFY + 3.6; Built.strut(b, p, q, 0.22, t); var n := 10
		for s: int in [0, 1]:
			var e: Vector3 = [p, q][s]; var m := Vector3(x, top, zm); Built.strut(b, e + Vector3.UP * 0.8, m, 0.22, t)
			for i in n / 2: var u := i / (n * 0.5); var u1 := (i + 1) / (n * 0.5); var lo := e.lerp(Vector3(x, ROOFY, zm), u); var hi := (e + Vector3.UP * 0.8).lerp(m, u); var lo1 := e.lerp(Vector3(x, ROOFY, zm), u1); Built.strut(b, lo, hi, 0.10, t); Built.strut(b, hi, lo1, 0.12, t)
	for e: Array in [[z0 + 0.45, 0.8], [lerpf(z0, zm, 0.36), 1.75], [lerpf(z0, zm, 0.72), 2.8], [zm, 3.6], [lerpf(z1, zm, 0.72), 2.8], [lerpf(z1, zm, 0.36), 1.75], [z1 - 0.45, 0.8]]: girder(b, Vector3(x0 - 1.2, ROOFY + e[1] + 0.2, e[0]), Vector3(x1 + 1.2, ROOFY + e[1] + 0.2, e[0]), 0.26, 0.16, k.shade(t, 0.9))
	# sheets: every third bay is glass, and the ridge stays open for the heat
	var L := x1 - x0 + 2.4; var n := int(L / 3.0)
	for i in n:
		for s: float in [-1.0, 1.0]:
			var x := x0 - 1.2 + (i + 0.5) * L / n; var from := Vector3(x, ROOFY + 1.02, (z0 - 1.0) if s < 0 else (z1 + 1.0)); var to := Vector3(x, ROOFY + 3.45, zm + s * 1.7); var d := to - from; var len_ := d.length(); var f := Transform3D(Basis(Vector3.RIGHT, (d / len_).cross(Vector3.RIGHT) * s * -1.0, Vector3.ZERO), (from + to) * 0.5); f.basis.z = f.basis.x.cross(f.basis.y)
			if i % 3 == 1: # glazing bars, and most of the glass is gone
				for e in 6: Built.cube(b, f, Vector3(0, 0.05, (e - 2.5) * len_ / 6.0), Vector3(L / n, 0.05, 0.05), t, STEEL)
				for e: float in [-0.5, 0.0, 0.5]: Built.cube(b, f, Vector3(e * L / n, 0.05, 0), Vector3(0.05, 0.10, len_), t, STEEL)
				continue
			Built.cube(b, f, Vector3(0, 0.05, 0), Vector3(L / n - 0.02, 0.06, len_), k.vary(k.shade(k.extra, 0.8) if (i * 7 + int(s)) % 5 == 0 else k.shade(k.main, 0.7), 0.10), RUST if (i * 7 + int(s)) % 5 == 0 else IRON)
	# crane rails along both rows, the crane itself and its trolley
	for z: float in [z0 + 1.05, z1 - 1.05]: girder(b, Vector3(x0 - 1.0, T + 13.65, z), Vector3(x1 + 1.0, T + 13.65, z), 0.62, 0.34, k.shade(t, 1.1)); Built.cube(b, I, Vector3((x0 + x1) * 0.5, T + 14.0, z), Vector3(L, 0.10, 0.08), k.shade(t, 1.8), STEEL)
	var cx := lerpf(x0, x1, 0.27); var or_ := Parts.solid(SAFE)
	for s: float in [-1.0, 1.0]: girder(b, Vector3(cx + s * 1.0, T + 14.75, z0 + 0.8), Vector3(cx + s * 1.0, T + 14.75, z1 - 0.8), 0.95, 0.42, or_, CLEAN); Built.cube(b, I, Vector3(cx, T + 14.45, (z0 + 1.05) if s < 0 else (z1 - 1.05)), Vector3(3.2, 0.55, 0.42), or_, CLEAN); for e: float in [-1.25, 1.25]: b.lathe([[-0.10, 0.0], [-0.10, 0.20], [0.10, 0.20], [0.10, 0.0]], 16, k.trim, STEEL, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cx + e, T + 14.24, (z0 + 1.05) if s < 0 else (z1 - 1.05))))
	Built.cube(b, I, Vector3(cx, T + 15.6, zm - 3.0), Vector3(2.7, 0.7, 2.0), k.trim, STEEL); for s: float in [-0.3, 0.3]: Built.strut(b, Vector3(cx + s, T + 15.4, zm - 3.0), Vector3(cx + s * 0.5, T + 12.4, zm - 3.0), 0.035, Parts.solid("16181a"))
	Built.cube(b, I, Vector3(cx, T + 12.2, zm - 3.0), Vector3(0.6, 0.6, 0.35), or_, CLEAN); b.sweep([Vector3(cx, T + 11.95, zm - 3.0), Vector3(cx, T + 11.6, zm - 3.0), Vector3(cx + 0.22, T + 11.35, zm - 3.0), Vector3(cx, T + 11.12, zm - 3.0), Vector3(cx - 0.20, T + 11.3, zm - 3.0)], [0.06, 0.07, 0.08, 0.07, 0.03], k.trim, STEEL, I, 8, 4)
	show(a, b, "forge", true)
	for i in 3: a._lamp(Vector3(lerpf(x0, x1, [0.17, 0.5, 0.83][i]), T + 11.0, zm), Color("ffd2a0"), 2.0, 17.0)

## Spare parts on a rack, and one finished robot: works paint, eyes on, waiting to be told something.
static func paint(m: MeshInstance3D, c: Array, g: Variant) -> void: Models.dress(m, c[0], c[1], g); m.set_instance_shader_parameter("finish", 1.35); m.set_instance_shader_parameter("state", Vector4(0, 0, 0, 0.31))
static func spares(a: Arena, y: City, f: Transform3D, what: String) -> void:
	if y.P.get("makes", "anthro") == "anthro": f = f.translated_local(Vector3.DOWN * {heads = 0.072, bodies = 0.022, limbs = 0.0}[what]) # down onto the shelf
	var m := MeshInstance3D.new(); m.mesh = Models.mesh("SM_Line_%s_%s" % [String(y.P.get("makes", "anthro")).capitalize(), what]); m.transform = f; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 55.0; m.lod_bias = 0.3; a.add_child(m); paint(m, AssemblyLine.PRIMER, Color.BLACK)
static func finished(a: Arena, y: City, f: Transform3D, solid := false) -> void:
	var kind: String = y.P.get("makes", "anthro"); var c := Defs.coat(kind, "works", {head = "base", torso = "base", arms = "base", legs = "base"}); var m := MeshInstance3D.new(); m.mesh = AssemblyLine.stage(kind, 4); m.transform = f; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 90.0; m.lod_bias = 0.36; a.add_child(m); paint(m, [Color(c[0][1]), Color(c[1][1])], Color("ffb648"))
	var s := MeshInstance3D.new(); s.mesh = AssemblyLine.shade(kind, 4); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; s.visibility_range_end = 45.0; m.add_child(s)
	var r := MeshInstance3D.new(); r.mesh = Models.gun("rifle" if kind == "anthro" else "xeno_rifle"); Models.skin(r, Defs.SKINS[kind].factory); r.transform = AssemblyLine.stage(kind, 4).get_meta("gun"); r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; r.visibility_range_end = 45.0; r.lod_bias = 0.22; r.set_meta("falls", true); m.add_child(r)
	var D := Dolls.of(a); var g: Dolls.Group = null # one group for those that stand together
	for q in D.groups: if q.name == "floor" and q.box.grow(3.0).has_point(f.origin): g = q; break
	var room := AABB(f.origin - Vector3(0.9, 0.2, 0.9), Vector3(1.8, 2.4, 1.8)); if g: g.box = g.box.merge(room)
	else: g = D.group("floor", room)
	var d := D.add(g, kind, 4, m, f, g.dolls.size()); d.lit = true; d.paint = [Color(c[0][1]), Color(c[1][1]), Color("ffb648")]; d.more = [r]; d.own = 0.31; if solid: D.wall(d, f)
static func pool(a: Arena, at: Vector3, r: float) -> void: # melt in something round
	var b := Parts.Builder.new(); for q in 24: Built.quad(b, Vector3.ZERO, Vector3.ZERO, Vector3(sin(q * TAU / 24), 0, cos(q * TAU / 24)) * r, Vector3(sin((q + 1) * TAU / 24), 0, cos((q + 1) * TAU / 24)) * r, Vector3(0, -9, 0), Color(0, 0.25, 0, 1), Vector2.ZERO)
	for i in b.v.size(): b.uv[i] = Vector2(0.5 + b.v[i].x / (r * 2.6), b.v[i].z)
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = melt(a); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.position = at; a.add_child(mi)

## The conveyor over the middle aisle: a rail on rods, and the parts that hang from it (Overhead moves them). Signs on the walls.
static func overhead(y: City) -> void:
	var a := y.a; var b := Parts.Builder.new(); var k := Kit.new(a._theme("forge"), 9); var t := Parts.solid("3c5a78"); var o := Overhead.new(); a.add_child(o); o.setup(y, k); var Y := o.high
	var S := []; for i in 4: for e in 7: S.append(o.corner(i, e / 6.0))
	S.append(S[0]); for e: Array in [[0.21, 0.055], [0.05, 0.045]]: b.sweep(S.map(func(p: Vector3) -> Vector3: return p + Vector3.UP * float(e[0])), e[1], t if e[1] > 0.05 else k.shade(t, 1.3), STEEL, I, 8, 1)
	for i in int(o.long / 2.0): var p := o.along(i * 2.0).origin; Built.strut(b, p + Vector3.UP * 0.05, p + Vector3.UP * 0.21, 0.05, t)
	var z0 := o.lo.z; var z1 := o.hi.z
	for x: float in [6.6, 8.5, 11.5, 13.5, 16.5, 18.4]: girder(b, Vector3(y.at(0, x, 0).x, Y + 0.36, z0 - 0.3), Vector3(y.at(0, x, 0).x, Y + 0.36, z1 + 0.3), 0.20, 0.14, k.shade(k.trim, 1.3))
	for x: float in [6.6, 8.5, 11.5, 13.5, 16.5, 18.4]: var X := y.at(0, x, 0).x; for s: float in [-1.0, 1.0]: Built.strut(b, Vector3(X, Y + 0.4, z0 + 0.7 + s * 0.35), Vector3(X, 3.0 * y.T - 0.3, z0 + 0.7 + s * 0.8), 0.05, k.trim)
	for x: float in [11.5, 13.5, 16.5, 18.4]: var X := y.at(0, x, 0).x; Built.strut(b, Vector3(X, Y + 0.4, z1), Vector3(X, ROOFY + 0.1, z1), 0.05, k.trim)
	show(a, b, "forge")
	for e: Array in y.P.get("boards", []): # storey, cell, way it faces, what it says
		var w: Vector2i = City.SIDES[e[2]]; var f := Transform3D(City.turned(w), y.pos(e[0], e[1]) + Vector3(w.x, 0, w.y) * 2.0 + Vector3.UP * 2.9); var c := Kit.new(a._theme("works"), 3); var L: PackedStringArray = String(e[3]).split("|"); var W := 0.0; for s in L: W = maxf(W, s.length() * 0.21 + 0.5)
		var H := L.size() * 0.42 + 0.3; bar(c, Vector3(0, 0, 0.07), Vector3(W, H, 0.10), Parts.solid("20342c"), CLEAN, 0.02); bar(c, Vector3(0, H * 0.5 + 0.03, 0.09), Vector3(W + 0.1, 0.06, 0.16), c.trim, STEEL); for q in 4: c.base.bolt(Vector3((W * 0.5 - 0.1) * (1 if q % 2 else -1), (H * 0.5 - 0.1) * (1 if q < 2 else -1), 0.12), 0.03, c.extra, STEEL, I)
		var mi := show(a, c.base, "works"); mi.transform = f; for i in L.size(): words(a, f * Transform3D(Basis(), Vector3(0, (L.size() - 1) * 0.21 - i * 0.42, 0.128)), L[i], 0.30, "f0e8d0", 0.9, 60.0)

static func show(a: Arena, b: Parts.Builder, theme: String, shadow := false, reach := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = a._build_mat(theme); if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0: mi.visibility_range_end = reach
	a.add_child(mi); return mi

# ---------------------------------------------------------------- the world outside

static func world(y: City) -> void:
	var a := y.a; var c: Dictionary = a.cfg.magma; var im := Image.create(y.W + 2, y.H + 2, false, Image.FORMAT_R8)
	for i in y.W * y.H: if y.rock[0][i] == 1: im.set_pixel(i % y.W + 1, i / y.W + 1, Color.WHITE)
	im.resize((y.W + 2) * 4, (y.H + 2) * 4, Image.INTERPOLATE_BILINEAR); var m := ShaderMaterial.new(); m.shader = load("res://shaders/magma.gdshader"); m.set_shader_parameter("shore", ImageTexture.create_from_image(im)); m.set_shader_parameter("plan", Vector2(y.W + 2, y.H + 2) * City.C)
	for k: String in ["crust", "deep", "hot"]: m.set_shader_parameter(k, Color(c[k]))
	m.set_shader_parameter("gain", c.gain); var p := PlaneMesh.new(); p.size = Vector2(2600, 2600); var mi := MeshInstance3D.new(); mi.mesh = p; mi.material_override = m; mi.position.y = a.cfg.lava; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## What stands far out in the melt: other works like this one, mountains with fire in them, and smoke over all of it.
static func horizon(y: City) -> void:
	var a := y.a; var r := RandomNumberGenerator.new(); r.seed = a.cfg.seed + 3; var far := Parts.Builder.new(); var c := Parts.solid(a.cfg.magma.crust); var k := Kit.new(a._theme("forge"), 11); var base: float = a.cfg.lava; var peaks := []
	for q in 9: # mountains
		var u := (q + r.randf_range(-0.22, 0.22)) / 9.0 * TAU; var d := r.randf_range(420.0, 860.0); var h := r.randf_range(0.17, 0.32) * d; var R := h * r.randf_range(1.5, 2.1); mountain(far, Vector3(sin(u) * d, base - 4.0, cos(u) * d), h, R, k.shade(c, 0.75), r, c, a); peaks.append(Vector3(sin(u) * d, cos(u) * d, R))
		if q % 3 != 1: plume(a, Vector3(sin(u) * d, base + h * 0.93, cos(u) * d), h * 0.55, h * r.randf_range(1.5, 2.4), r.randf_range(0.2, 0.45), r.randf() * 9.0, 0.012)
	var X := y.W * 2.0; var Z := y.H * 2.0
	for q in 11: # and works
		var u := (q + 0.5 + r.randf_range(-0.25, 0.25)) / 11.0 * TAU; var d := clear_of(peaks, u, r.randf_range(120.0, 330.0) + maxf(X, Z), maxf(X, Z) + 90.0); outpost(a, far, k, Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(sin(u) * d, base, cos(u) * d)), r)
	ridge(a, far, base)
## How far out something can stand in this direction before a mountain has swallowed it.
static func clear_of(peaks: Array, u: float, d: float, near: float) -> float:
	while d > near:
		var p := Vector2(sin(u), cos(u)) * d; var ok := true
		for m: Vector3 in peaks: if p.distance_to(Vector2(m.x, m.y)) < m.z * 0.95 + 20.0: ok = false
		if ok: return d
		d -= 12.0
	return near

## Something far out, lit flat, with the air in front of it.
static func ridge(a: Arena, far: Parts.Builder, base: float) -> ShaderMaterial:
	var g: Dictionary = a.cfg.get("magma", a.cfg.get("far", {})); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ridge.gdshader"); m.set_shader_parameter("sun_dir", a.sun.global_basis.z); m.set_shader_parameter("sun", Color(a.cfg.sun) * 0.9); m.set_shader_parameter("under", Color(g.get("under", "ff5a1a"))); m.set_shader_parameter("air", Color(g.get("air", "5a3630"))); m.set_shader_parameter("foot", base); m.set_shader_parameter("thick", float(g.get("thick", 0.0016))); m.set_shader_parameter("alpine", float(g.get("snow", 0.0))); if g.has("shade"): m.set_shader_parameter("shade", Color(g.shade))
	var mi := MeshInstance3D.new(); mi.mesh = far.done(); mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi); return m

static func mountain(b: Parts.Builder, at: Vector3, h: float, R: float, c: Color, r: RandomNumberGenerator, _crust: Color, a: Arena) -> void:
	var N := 112; var M := 20; var rows := []; var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]; var tilt := r.randf() * TAU; var rim := r.randf_range(0.13, 0.20)
	var rough := FastNoiseLite.new(); rough.seed = r.randi() % 9999; rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; rough.frequency = 1.0; rough.fractal_octaves = 3
	var gully := FastNoiseLite.new(); gully.seed = rough.seed + 1; gully.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; gully.frequency = 1.0; gully.fractal_type = FastNoiseLite.FRACTAL_RIDGED; gully.fractal_octaves = 2
	var surf := func(i: int, w: float) -> Vector3: # w 0 at the foot, 1 on the rim
		var e := i * TAU / N; var rad := R * lerpf(1.0, rim, pow(w, 0.62)) * (1.0 + (1.0 - w * 0.7) * (0.13 * sin(e * 3.0 + ph[0]) + 0.08 * sin(e * 7.0 + ph[1])))
		rad *= 1.0 + 0.15 * gully.get_noise_3d(sin(e) * 3.4, w * 0.9, cos(e) * 3.4) * (1.0 - w * 0.45) + 0.09 * rough.get_noise_3d(sin(e) * 5.0, w * 6.0, cos(e) * 5.0) # what the rain cut into it, and what broke off
		return at + Vector3(sin(e) * rad, h * (w + w * (0.05 * sin(e + tilt) + 0.035 * rough.get_noise_2d(sin(e) * 2.6 + 9.0, cos(e) * 2.6))) + h * 0.030 * rough.get_noise_3d(sin(e) * 7.0, w * 9.0 + 4.0, cos(e) * 7.0), cos(e) * rad)
	for m in M + 1: # rows go round, one above the other; the last one is the lip, inside
		var row := PackedVector3Array(); for i in N: row.append(surf.call(i, m / float(M)))
		rows.append(row)
	var lip := PackedVector3Array(); for p: Vector3 in rows[-1]: lip.append(at + (p - at) * Vector3(0.7, 0.90, 0.7))
	rows.append(lip); b.skin(rows, c, ROCK, I, false)
	var hot := Parts.glow(String(a.cfg.magma.get("flow", "ff5a1a")), 0.55)
	for q in 5 + r.randi() % 4: # what runs down it, from hollow to hollow
		var i := r.randi() % N; var pts := []; var rad := []; var w := 1.0; var to := r.randf_range(0.02, 0.6); var wide := r.randf_range(0.6, 1.15)
		while w > to: # on the very rows the mountain is made of, or it dips in and out of the rock
			var p: Vector3 = surf.call(i, w); pts.append(p + (p - at) * Vector3(1, 0, 1) * 0.004 + Vector3.UP * h * 0.003); rad.append(h * lerpf(0.017, 0.0085, w) * wide * r.randf_range(0.7, 1.3)); w -= 1.0 / M
			var best := i; for o: int in [i - 1, i + 1]: # where the slope lets it go: the hollow next to it
				var n: Vector3 = surf.call(posmod(o, N), w); var bb: Vector3 = surf.call(best, w); if Vector2(n.x - at.x, n.z - at.z).length_squared() < Vector2(bb.x - at.x, bb.z - at.z).length_squared(): best = posmod(o, N)
			i = best
		if pts.size() > 2: b.sweep(pts, rad, hot, ON, I, 6, 2, 0.5)

static func outpost(a: Arena, b: Parts.Builder, k: Kit, f: Transform3D, r: RandomNumberGenerator) -> void:
	var W := r.randf_range(26.0, 48.0); var c := k.shade(k.main, 0.7); var t := k.shade(k.trim, 0.9); var win := glow("ffb05a", 1.1); Built.cube(b, f, Vector3(0, 2.4, 0), Vector3(W, 5.4, W * 0.55), t, CONC); Built.cube(b, f, Vector3(0, 5.2, 0), Vector3(W + 1.0, 0.5, W * 0.55 + 1.0), c, STEEL)
	for q in 3 + r.randi() % 3: # halls, with rows of lit windows
		var s := Vector3(r.randf_range(8.0, 16.0), r.randf_range(7.0, 16.0), r.randf_range(7.0, 12.0)); var p := Vector3(r.randf_range(-0.36, 0.36) * W, 5.2 + s.y * 0.5, r.randf_range(-0.14, 0.14) * W); Built.cube(b, f, p, s, k.vary(c, 0.2), IRON); Built.cube(b, f, p + Vector3(0, s.y * 0.5 + 0.7, 0), Vector3(s.x * 0.3, 1.4, s.z * 0.9), t, STEEL)
		for e: float in [-1.0, 1.0]: for i in int(s.x / 2.0): if r.randf() < 0.62: Built.cube(b, f, p + Vector3((i + 0.5) * 2.0 - s.x * 0.5, r.randf_range(-0.3, 0.3) * s.y, e * (s.z * 0.5 + 0.02)), Vector3(1.0, 1.4, 0.08), win, ON)
	for q in 1 + r.randi() % 3: # chimneys
		var p := Vector3(r.randf_range(-0.42, 0.42) * W, 5.0, r.randf_range(-0.2, 0.2) * W); var h := r.randf_range(26.0, 52.0); var R := r.randf_range(1.3, 2.3); b.lathe([[0.0, R * 1.25], [h * 0.5, R], [h, R * 0.8], [h, R * 0.95], [h + 1.0, R * 0.95], [h + 1.0, R * 0.5]], 16, k.vary(c, 0.15), RUST if q % 2 else CONC, f * Transform3D(Basis(), p))
		for e in 2: b.lathe([[h * (0.78 + e * 0.12), R * 0.9], [h * (0.78 + e * 0.12), R * 0.97], [h * (0.83 + e * 0.12), R * 0.95], [h * (0.83 + e * 0.12), R * 0.86]], 16, Parts.solid("8a2a1a"), CLEAN, f * Transform3D(Basis(), p)); Built.cube(b, f, p + Vector3(0, h + 1.4, 0), Vector3(0.7, 0.7, 0.7), glow("ff3a1a", 2.4), ON)
		if q < 2: plume(a, f * (p + Vector3.UP * (h + 0.8)), h * 0.32, h * r.randf_range(1.3, 2.0), r.randf_range(0.35, 0.6), r.randf() * 9.0, 0.03)
	var p := Vector3(-0.3 * W, 5.2, 0.0) # a furnace of its own
	b.lathe([[0.0, 5.0], [6.0, 5.4], [18.0, 3.4], [20.0, 2.0], [20.0, 0.0]], 20, k.shade(c, 0.85), STEEL, f * Transform3D(Basis(), p)); for y: float in [3.0, 8.0, 14.0]: b.lathe([[y, 5.2], [y, 6.2], [y + 0.3, 6.2], [y + 0.3, 5.0]], 20, t, STEEL, f * Transform3D(Basis(), p))
	b.sweep([f * (p + Vector3(0, 19, 0)), f * (p + Vector3(1, 27, 0)), f * (p + Vector3(8, 24, 0)), f * (p + Vector3(12, 6, 0))], 0.9, c, STEEL, I, 8, 5); Built.cube(b, f, p + Vector3(0, 2.0, 5.2), Vector3(1.6, 1.6, 0.6), glow("ffb050", 2.6), ON)
	truss(b, f * Vector3(W * 0.5, 6.0, 2.0), f * Vector3(W * 0.5 + 30.0, 6.0, 5.0), 2.4, 8, 0.35, t); for q in 3: b.lathe([[-6.0, 0.8], [6.0, 0.6]], 8, t, STEEL, f * Transform3D(Basis(), Vector3(W * 0.5 + 9.0 + q * 10.0, 0.4, 3.0 + q)))

static func plume(a: Arena, at: Vector3, half: float, high: float, lean: float, id: float, speed: float) -> void:
	if not a._mats.has("plume"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/plume.gdshader"); m.set_shader_parameter("smoke", Color(a.cfg.magma.get("smoke", "5a463f"))); m.set_shader_parameter("fire", Color(a.cfg.magma.get("flow", "ff5a1a"))); a._mats.plume = m
	if not a._mats.has("plume_card"):
		var g := []; g.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); for i in 13: for e in 2: v.append(Vector3(e, i / 12.0, 0)); u.append(Vector2(e, i / 12.0))
		for i in 12: ix.append_array([i * 2, i * 2 + 1, i * 2 + 3, i * 2, i * 2 + 3, i * 2 + 2])
		g[Mesh.ARRAY_VERTEX] = v; g[Mesh.ARRAY_TEX_UV] = u; g[Mesh.ARRAY_INDEX] = ix; var c := ArrayMesh.new(); c.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); a._mats.plume_card = c
	var mi := MeshInstance3D.new(); mi.mesh = a._mats.plume_card; mi.material_override = a._mats.plume; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.position = at; var w := high * (lean + 0.2) + half * 1.5; mi.custom_aabb = AABB(Vector3(-w, 0, -w), Vector3(w * 2, high, w * 2)); mi.set_instance_shader_parameter("shape", Vector4(half, high, lean, id)); mi.set_instance_shader_parameter("speed", speed); a.add_child(mi)
