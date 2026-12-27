class_name Rim extends Control
## The edge of the helmet, round everything the pilot sees. An Anthrobot looks out of machined plate and a pane of glass, a plain black
## visor ("arcs") or an old monitor ("tube"), see dials.gd; a Xenobot out of something that grew. Drawn once and kept: it is one mesh and a handful of lines.

var kind := "anthro"
var P := {}
var _m: ArrayMesh
var _v := PackedVector2Array(); var _c := PackedColorArray(); var _i := PackedInt32Array()

func show_for(k: String, pal: Dictionary) -> void: kind = k; P = pal; _m = null; queue_redraw()
func _ready() -> void: size = get_viewport_rect().size; mouse_filter = MOUSE_FILTER_IGNORE; get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size; _m = null; queue_redraw())

## A point on the inner edge, a turn being 0 to 1 from the right, clockwise; `out` pushes it towards the frame, in pixels.
static func edge(k: String, s: Vector2, t: float, out := 0.0) -> Vector2:
	var a := t * TAU; var c := cos(a); var d := sin(a); var xeno := k == "xeno"; var n: float = {"xeno": 3.7, "arcs": 4.0, "tube": 13.0}.get(k, 4.4); var r := pow(pow(absf(c), n) + pow(absf(d), n), -1.0 / n); var w := Vector2(c, d) * r; var q: Vector2 = w * (s * 0.5 + {"xeno": Vector2(-7, -9), "arcs": Vector2(6, -3), "tube": Vector2(-25, -23)}.get(k, Vector2(2, -7)))
	if xeno: # nothing about it is quite straight
		q += w * (4.0 * sin(a * 6.0 + 0.7) + 2.6 * sin(a * 14.0) - 17.0 * exp(-pow(wrapf(a + PI / 2, -PI, PI) / 0.32, 2.0)) - 13.0 * exp(-pow(wrapf(a - PI / 2, -PI, PI) / 0.38, 2.0)))
	return s * 0.5 + q + w.normalized() * out

func _strip(f: Callable, g: Callable, a: Callable, b: Callable, n := 160, t0 := 0.0, t1 := 1.0) -> void: # a ribbon between two lines, with a colour along each
	var o := _v.size()
	for i in n + 1: var t := lerpf(t0, t1, i / float(n)); _v.append(f.call(t)); _c.append(a.call(t)); _v.append(g.call(t)); _c.append(b.call(t)); if i: var k := o + i * 2; _i.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
## A thin light along the edge, `o` pixels in or out, with a halo that dies away on both sides.
func _glow(o: float, t0: float, t1: float, col: Color, w: float, halo: float, n := 80) -> void:
	var at := func(q: float) -> Callable: return func(t: float) -> Vector2: return edge(kind, size, t, q)
	var a := func(k: float) -> Callable: return func(t: float) -> Color: var u := (t - t0) / (t1 - t0); return Color(col, col.a * k * (1.0 if t1 - t0 > 0.99 else smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)))
	for s: float in [-1.0, 1.0]: _strip(at.call(o), at.call(o + s * halo), a.call(0.30), a.call(0.0), n, t0, t1); _strip(at.call(o + s * w * 0.5), at.call(o + s * (w * 0.5 + 1.0)), a.call(1.0), a.call(0.0), n, t0, t1)
	_strip(at.call(o - w * 0.5), at.call(o + w * 0.5), a.call(1.0), a.call(1.0), n, t0, t1)
func _flat(pts: Array, cols: Array) -> void: var o := _v.size(); for i in pts.size(): _v.append(pts[i]); _c.append(cols[i % cols.size()]); if i > 1: _i.append_array([o, o + i - 1, o + i])
func _blob(at: Vector2, r: Vector2, turn: float, mid: Color, rim: Color, n := 22, skew := Vector2.ZERO) -> void:
	var o := _v.size(); _v.append(at + skew.rotated(turn)); _c.append(mid); for i in n + 1: _v.append(at + (Vector2.from_angle(i * TAU / n) * r).rotated(turn)); _c.append(rim); if i: _i.append_array([o, o + i, o + i + 1])

func _draw() -> void:
	if P.is_empty(): return
	if _m == null:
		_v.clear(); _c.clear(); _i.clear(); if kind == "xeno": _grown()
		else: call({"arcs": "_dark", "tube": "_box"}.get(kind, "_plate"))
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = _v; A[Mesh.ARRAY_COLOR] = _c; A[Mesh.ARRAY_INDEX] = _i; _m = ArrayMesh.new(); _m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	draw_mesh(_m, null); var L: Color = P.line; var W := size.x; var H := size.y
	if kind == "xeno":
		for s: float in [-1.0, 1.0]: # thin light following the edge, and a scale down each side
			var mid := 0.0 if s > 0.0 else 0.5; var l := PackedVector2Array(); for i in 41: l.append(edge(kind, size, mid - 0.055 + i * 0.11 / 40, -17.0))
			draw_polyline(l, Style.soft(P.alt, 0.6), 1.2, true)
			var t := PackedVector2Array(); for i in 34: var u := mid - 0.052 + i * 0.104 / 33; t.append(edge(kind, size, u, -17.0)); t.append(edge(kind, size, u, -24.0 if i % 5 else -31.0))
			draw_multiline(t, Style.soft(P.alt, 0.30), 1.0)
		return
	if kind == "arcs": # thin lines that follow the brow and the chin
		for s: float in [-1.0, 1.0]:
			var x := W * 0.5; for w: Array in [[1.5, 0.55], [6.0, 0.08]]:
				draw_polyline(PackedVector2Array([Vector2(x + s * 602, 78), Vector2(x + s * 470, 40), Vector2(x + s * 258, 62), Vector2(x + s * 208, 30), Vector2(x + s * 152, 30)]), Style.soft(L, w[1] * 0.55), w[0], true); draw_polyline(PackedVector2Array([Vector2(x + s * 560, H - 66), Vector2(x + s * 330, H - 30), Vector2(x + s * 262, H - 44), Vector2(x + s * 214, H - 22), Vector2(x + s * 150, H - 22)]), Style.soft(L, w[1] * 0.45), w[0], true)
			draw_line(Vector2(x, 37), Vector2(x + s * 104, 37), Style.soft(L, 0.85), 2.0, true); draw_line(Vector2(x, 38), Vector2(x + s * 104, 38), Style.soft(L, 0.13), 8.0, true); draw_line(Vector2(x, H - 25), Vector2(x + s * 128, H - 25), Style.soft(L, 0.6), 1.6, true)
		return
	if kind == "tube": # a line drawn on the glass, heavier at the corners, open where the plates are
		for e: Array in [[0.045, 0.205, 1.4, 0.45], [0.295, 0.455, 1.4, 0.45], [0.500, 0.690, 1.4, 0.45], [0.810, 0.975, 1.4, 0.45], [0.60, 0.655, 3.0, 0.8], [0.845, 0.90, 3.0, 0.8], [0.345, 0.40, 3.0, 0.8], [0.44, 0.485, 3.0, 0.5]]:
			var l := PackedVector2Array(); for i in 49: l.append(edge(kind, size, lerpf(e[0], e[1], i / 48.0), -19.0))
			draw_polyline(l, Style.soft(L, e[3]), e[2], true)
		for s: float in [-1.0, 1.0]:
			var x := W * 0.5; draw_polyline(PackedVector2Array([Vector2(x, 84), Vector2(x + s * 232, 84), Vector2(x + s * 282, 24)]), Style.soft(L, 0.85), 1.8, true); draw_polyline(PackedVector2Array([Vector2(x, H - 58), Vector2(x + s * 176, H - 58), Vector2(x + s * 206, H - 24)]), Style.soft(L, 0.75), 1.6, true)
		var micro := PackedVector2Array(); for q in 26: var y := 100.0 + (q % 5) * 4.0; var x0 := 70.0 + q / 5 * 16.0; micro.append(Vector2(x0, y)); micro.append(Vector2(x0 + 5.0 + float(absi(hash(q * 7))) / 4294967296.0 * 9.0, y))
		draw_multiline(micro, Style.soft(L, 0.30), 1.4); return
	for s: float in [-1.0, 1.0]:
		var x := W * 0.5
		for w: Array in [[1.8, 0.85], [7.0, 0.12]]:
			draw_polyline(PackedVector2Array([Vector2(x + s * 252, 9), Vector2(x + s * 196, 9), Vector2(x + s * 158, 60), Vector2(x, 60)]), Style.soft(L, w[1]), w[0], true); draw_polyline(PackedVector2Array([Vector2(x + s * 210, H - 9), Vector2(x + s * 186, H - 32), Vector2(x, H - 32)]), Style.soft(L, w[1] * 0.8), w[0], true)
			draw_polyline(PackedVector2Array([Vector2(x + s * 172, 66), Vector2(x + s * 208, 24), Vector2(x + s * 420, 34)]), Style.soft(L, w[1] * 0.45), w[0] * 0.8, true)
		var e := (W - 16.0) if s > 0.0 else 16.0; draw_polyline(PackedVector2Array([Vector2(e - s * 4, H * 0.27), Vector2(e - s * 24, H * 0.32), Vector2(e - s * 20, H * 0.64), Vector2(e - s * 2, H * 0.69)]), Style.soft(L, 0.42), 1.4, true); draw_line(Vector2(e - s * 27, H * 0.40), Vector2(e - s * 26, H * 0.55), Style.soft(L, 0.7), 3.0, true)
	var hex := PackedVector2Array(); var R := 13.0 # the pane shows its lattice where the light catches it
	for q in 22:
		for k in 15:
			for m in 4:
				var c := Vector2(q * R * 1.5, (k + 0.5 * (q % 2)) * R * 1.732); if c.x / 300.0 + c.y / 190.0 > 1.0 or hash(Vector3i(q, k, m)) % 7 == 0: continue
				if m & 1: c.x = W - c.x
				if m & 2: c.y = H - c.y
				for i in 3: hex.append(c + Vector2.from_angle(i * TAU / 6) * R); hex.append(c + Vector2.from_angle((i + 1) * TAU / 6) * R)
	draw_multiline(hex, Style.soft(L, 0.055), 1.0)

func _plate() -> void: # machined: a dark shell, a bevel, seams
	var L: Color = P.line; var S := size; var deep := Color(0.030, 0.050, 0.058); var on := func(o: float) -> Callable: return func(t: float) -> Vector2: return edge("anthro", S, t, o)
	var tone := func(v: float, a := 1.0) -> Callable: return func(t: float) -> Color: var c := deep.lerp(L, v * (0.55 + 0.45 * sin(t * TAU - 1.9))); c.a = a; return c
	_strip(on.call(-46.0), on.call(0.0), tone.call(0.35, 0.0), tone.call(0.35, 0.16)); _strip(on.call(-1.2), on.call(0.0), tone.call(0.1, 0.0), tone.call(0.1)); _strip(on.call(0.0), on.call(7.0), tone.call(0.05), tone.call(0.16)); _strip(on.call(7.0), on.call(10.0), tone.call(0.46), tone.call(0.40)); _strip(on.call(10.0), on.call(26.0), tone.call(0.22), tone.call(0.10)); _strip(on.call(26.0), on.call(29.0), tone.call(0.02), tone.call(0.02)); _strip(on.call(29.0), on.call(190.0), tone.call(0.15), tone.call(0.02)); _glow(1.0, 0.0, 1.0, Style.soft(L, 0.60), 1.2, 9.0, 200)
	for t: float in [0.045, 0.118, 0.140, 0.36, 0.382, 0.455, 0.545, 0.618, 0.640, 0.86, 0.882, 0.955]: var a := edge("anthro", S, t, 6.0); var b := edge("anthro", S, t, 70.0); var n := (b - a).orthogonal().normalized() * 1.2; _flat([a - n, b - n, b + n, a + n], [Color(0, 0.005, 0.01)]); _flat([a + n, b + n, b + n * 1.7, a + n * 1.7], [Style.soft(L, 0.16)])
	var x := S.x * 0.5; var c0 := deep.lerp(L, 0.10); var c1 := Color(deep.lerp(L, 0.22), 0.93); var lip := deep.lerp(L, 0.30) # the plate above, and the small one below
	_flat([Vector2(x - 206, 0), Vector2(x + 206, 0), Vector2(x + 166, 66), Vector2(x - 166, 66)], [deep]); _flat([Vector2(x - 196, 2), Vector2(x + 196, 2), Vector2(x + 158, 60), Vector2(x - 158, 60)], [c0, c0, c1, c1]); _flat([Vector2(x - 206, 0), Vector2(x - 196, 2), Vector2(x - 158, 60), Vector2(x - 166, 66)], [lip]); _flat([Vector2(x + 196, 2), Vector2(x + 206, 0), Vector2(x + 166, 66), Vector2(x + 158, 60)], [lip])
	_flat([Vector2(x - 212, S.y), Vector2(x - 184, S.y - 32), Vector2(x + 184, S.y - 32), Vector2(x + 212, S.y)], [c0, c1, c1, c0])

func _dark() -> void: # a black shell that shows only where light runs along it
	var L: Color = P.line; var S := size; var deep := Color(0.011, 0.015, 0.018); var x := S.x * 0.5; var on := func(o: float) -> Callable: return func(t: float) -> Vector2: return edge(kind, S, t, o)
	var tone := func(v: float, a := 1.0) -> Callable: return func(t: float) -> Color: var c := deep.lerp(L.lerp(Color(0.7, 0.75, 0.8), 0.6), v * (0.45 + 0.55 * absf(sin(t * TAU * 1.5 - 0.6)))); c.a = a; return c
	_strip(on.call(-70.0), on.call(0.0), tone.call(0.0, 0.0), tone.call(0.0, 0.34)); _strip(on.call(-1.2), on.call(0.0), tone.call(0.1, 0.0), tone.call(0.1)); _strip(on.call(0.0), on.call(6.0), tone.call(0.03), tone.call(0.07)); _strip(on.call(6.0), on.call(9.0), tone.call(0.26), tone.call(0.20)); _strip(on.call(9.0), on.call(30.0), tone.call(0.10), tone.call(0.02)); _strip(on.call(30.0), on.call(33.0), tone.call(0.13), tone.call(0.10)); _strip(on.call(33.0), on.call(200.0), tone.call(0.05), tone.call(0.0)); _glow(1.0, 0.0, 1.0, Style.soft(L, 0.38), 1.0, 12.0, 200)
	for t: float in [0.05, 0.128, 0.372, 0.45, 0.55, 0.628, 0.872, 0.95]: var a := edge(kind, S, t, 8.0); var b := edge(kind, S, t, 60.0); var n := (b - a).orthogonal().normalized() * 1.4; _flat([a - n, b - n, b + n, a + n], [Color.BLACK]); _flat([a + n, b + n, b + n * 1.6, a + n * 1.6], [Style.soft(L, 0.12)])
	for e: Array in [[0.0, 1.0], [S.y, -1.0]]: # brow and chin
		var y: float = e[0]; var d: float = e[1]; var h := 34.0 if d > 0.0 else 23.0; _flat([Vector2(x - 196, y), Vector2(x + 196, y), Vector2(x + 150, y + d * h), Vector2(x - 150, y + d * h)], [deep.lightened(0.045), deep.lightened(0.045), deep, deep]); _flat([Vector2(x - 158, y + d * (h - 2)), Vector2(x + 158, y + d * (h - 2)), Vector2(x + 150, y + d * h), Vector2(x - 150, y + d * h)], [Color(0.16, 0.18, 0.19)])
		for s: float in [-1.0, 1.0]: _flat([Vector2(x + s * 210, y), Vector2(x + s * 330, y), Vector2(x + s * 322, y + d * 11), Vector2(x + s * 216, y + d * 13)], [Color(0.055, 0.062, 0.066), Color(0.03, 0.035, 0.038), Color(0.10, 0.11, 0.115), Color(0.10, 0.11, 0.115)])

func _box() -> void: # the case of a monitor: grey plastic, a deep lip, glass that bulges a little
	var L: Color = P.line; var S := size; var x := S.x * 0.5; var grey := Color(0.115, 0.132, 0.135); var on := func(o: float) -> Callable: return func(t: float) -> Vector2: return edge(kind, S, t, o)
	var lit := func(v: float, a := 1.0) -> Callable: return func(t: float) -> Color: var c := grey * (v * (0.80 + 0.34 * -sin(t * TAU))); c.a = a; return c # the light comes from above
	_strip(on.call(-54.0), on.call(0.0), lit.call(0.0, 0.0), lit.call(0.0, 0.42), 240); _strip(on.call(-1.2), on.call(0.0), lit.call(0.1, 0.0), lit.call(0.1), 240); _strip(on.call(0.0), on.call(7.0), lit.call(0.10), lit.call(0.34), 240); _strip(on.call(7.0), on.call(11.0), lit.call(1.0), lit.call(1.75), 240); _strip(on.call(11.0), on.call(13.0), lit.call(1.75), lit.call(0.95), 240); _strip(on.call(13.0), on.call(120.0), lit.call(0.86), lit.call(0.50), 240); _glow(-1.0, 0.0, 1.0, Style.soft(L, 0.22), 1.0, 14.0, 240)
	var c0 := Color(grey.lerp(L, 0.10), 0.90); var c1 := Color(Color(0.03, 0.05, 0.055).lerp(L, 0.10), 0.86)
	_flat([Vector2(x - 282, 24), Vector2(x + 282, 24), Vector2(x + 232, 84), Vector2(x - 232, 84)], [c0, c0, c1, c1]); _flat([Vector2(x - 206, S.y - 24), Vector2(x - 176, S.y - 58), Vector2(x + 176, S.y - 58), Vector2(x + 206, S.y - 24)], [c0, c1, c1, c0])

func _grown() -> void: # sinew and shell wound round the opening, with something alight in the corners
	var L: Color = P.line; var S := size; var deep := Color(0.016, 0.012, 0.022); var horn := Color(0.560, 0.490, 0.560); var on := func(o: float, w := 0.0, f := 0.0, p := 0.0) -> Callable: return func(t: float) -> Vector2: return edge("xeno", S, t, o + w * sin(t * TAU * f + p))
	var tone := func(v: float, f: float, p: float, a := 1.0) -> Callable: return func(t: float) -> Color: var c := deep.lerp(horn, v * (0.62 + 0.38 * sin(t * TAU * f + p)) * (0.75 + 0.35 * cos(t * TAU + 1.9))); c.a = a; return c
	_strip(on.call(-60.0), on.call(0.0), func(_t: float) -> Color: return Color(L, 0.0), func(_t: float) -> Color: return Color(L, 0.10)); _strip(on.call(9.0), on.call(210.0), tone.call(0.05, 9.0, 0.0), tone.call(0.0, 1.0, 0.0), 220)
	_strip(on.call(-1.3), on.call(0.0), tone.call(0.8, 23.0, 0.0, 0.0), tone.call(0.8, 23.0, 0.0), 260); _strip(on.call(0.0), on.call(4.0, 1.5, 19.0), tone.call(0.95, 23.0, 0.0), tone.call(0.55, 23.0, 1.0), 260); _strip(on.call(4.0, 1.5, 19.0), on.call(12.0, 2.0, 11.0), tone.call(0.42, 11.0, 0.0), tone.call(0.05, 11.0, 0.0), 260)
	for k in 5: var b := 16.0 + k * 13.0; var w := 5.0 + k * 1.2; _strip(on.call(b, w, 7.0 + k, k * 1.9), on.call(b + 5.0, w, 7.0 + k, k * 1.9), tone.call(0.08, 31.0, k), tone.call(0.62 - k * 0.07, 31.0, k), 300); _strip(on.call(b + 5.0, w, 7.0 + k, k * 1.9), on.call(b + 11.0, w, 7.0 + k, k * 1.9), tone.call(0.62 - k * 0.07, 31.0, k), tone.call(0.04, 31.0, k), 300)
	for i in 150: # ribs across it, close together
		var t := i / 150.0; if fmod(t * 8.0 + 0.5, 1.0) > 0.62: continue
		var a := edge("xeno", S, t, 7.0); var b := edge("xeno", S, t + 0.003, 26.0); var n := (b - a).orthogonal().normalized() * 1.5; _flat([a - n, b - n * 0.4, b + n * 0.4, a + n], [deep.lerp(horn, 0.75), deep, deep, deep.lerp(horn, 0.75)])
	for q: Array in [[0.125, 1.0], [0.375, 1.0], [0.625, 1.0], [0.875, 1.0], [0.093, 0.42], [0.407, 0.42], [0.593, 0.42], [0.907, 0.42]]: # the pods
		var t: float = q[0]; var k: float = q[1]; _glow(-6.0, t - 0.040 * k, t + 0.034 * k, Color(L.lightened(0.25), 0.9), 1.6, 9.0, 40); var at := edge("xeno", S, t, 24.0 * k + 6.0); var tan_ := (edge("xeno", S, t + 0.01) - edge("xeno", S, t - 0.01)).angle(); var r := Vector2(43, 17) * k
		_blob(at, r * 1.7, tan_, Color(L, 0.42), Color(L, 0.0)); _blob(at, r * 1.24, tan_, deep, deep.lerp(horn, 0.95)); _blob(at, r * 1.06, tan_, Color("2a0a52"), Color("0c0418")); _blob(at, r * 0.94, tan_, Color("ffe8ff"), Color("5a1cc0"), 26, Vector2(-7, 2) * k); _blob(at + Vector2(9, -2).rotated(tan_) * k, r * Vector2(0.62, 0.66), tan_, Color("ff9cf0", 0.85), Color("8a3cff", 0.0), 22); _blob(at + Vector2(-16, 4).rotated(tan_) * k, r * Vector2(0.40, 0.42), tan_, Color("9cc4ff", 0.75), Color("7a3cff", 0.0), 18)
		for i in 9: var u := Vector2.from_angle(i * 2.4) * r * (0.25 + 0.07 * i); _blob(at + u.rotated(tan_), Vector2(1.5, 1.2) * (1.0 + 0.5 * (i % 3)) * (0.5 + 0.5 * k), 0.0, Color(1, 0.92, 1, 0.95), Color(0.9, 0.6, 1, 0.0), 8)
		_blob(at + Vector2(-r.x * 0.3, -r.y * 0.45).rotated(tan_), Vector2(r.x * 0.36, r.y * 0.16), tan_, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0), 14)
