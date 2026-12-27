class_name Rim extends Control
## What little there is to see of the visor itself. It is clear glass from edge to edge and has no frame: thin lights near the rim, and a lattice
## that shows in the corners. The glass also bends and tints the picture a little out there, see shaders/feed.gdshader. Drawn once and kept.

var kind := "anthro"
var P := {}
var _m: ArrayMesh
var _v := PackedVector2Array(); var _c := PackedColorArray(); var _i := PackedInt32Array()

func show_for(k: String, pal: Dictionary) -> void: kind = k; P = pal; _m = null; queue_redraw()
func _ready() -> void: size = get_viewport_rect().size; mouse_filter = MOUSE_FILTER_IGNORE; get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size; _m = null; queue_redraw())

## A point on the line the lights follow, a turn being 0 to 1 from the right, clockwise; `out` pushes it towards the rim, in pixels.
static func edge(k: String, s: Vector2, t: float, out := 0.0) -> Vector2:
	var a := t * TAU; var c := cos(a); var d := sin(a); var n: float = {"xeno": 8.0, "arcs": 8.0, "tube": 14.0}.get(k, 10.0); var r := pow(pow(absf(c), n) + pow(absf(d), n), -1.0 / n)
	var w := Vector2(c, d) * r; return s * 0.5 + w * (s * 0.5 - Vector2(17, 14)) + w.normalized() * out

func _strip(f: Callable, g: Callable, a: Callable, b: Callable, n := 160, t0 := 0.0, t1 := 1.0) -> void: # a ribbon between two lines, with a colour along each
	var o := _v.size()
	for i in n + 1: var t := lerpf(t0, t1, i / float(n)); _v.append(f.call(t)); _c.append(a.call(t)); _v.append(g.call(t)); _c.append(b.call(t)); if i: var k := o + i * 2; _i.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
## A thin light along the line, `o` pixels in or out, that thins out to nothing at both ends, in a halo of its own.
func _glow(o: float, t0: float, t1: float, col: Color, w: float, halo: float, n := 80) -> void:
	var thick := func(t: float) -> float: var u := (t - t0) / (t1 - t0); return w * 0.5 * pow(sin(u * PI), 0.6)
	var at := func(s: float, k: float, q: float) -> Callable: return func(t: float) -> Vector2: return edge(kind, size, t, o + s * (thick.call(t) * k + q))
	var a := func(k: float) -> Callable: return func(t: float) -> Color: var u := (t - t0) / (t1 - t0); return Color(col, col.a * k * smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.75, u))
	for s: float in [-1.0, 1.0]: _strip(at.call(s, 0.0, 0.0), at.call(s, 0.0, halo), a.call(0.26), a.call(0.0), n, t0, t1); _strip(at.call(s, 1.0, 0.0), at.call(s, 1.0, 1.0), a.call(1.0), a.call(0.0), n, t0, t1)
	_strip(at.call(-1.0, 1.0, 0.0), at.call(1.0, 1.0, 0.0), a.call(1.0), a.call(1.0), n, t0, t1)
func _flat(pts: Array, cols: Array) -> void: var o := _v.size(); for i in pts.size(): _v.append(pts[i]); _c.append(cols[i % cols.size()]); if i > 1: _i.append_array([o, o + i - 1, o + i])
## A pane for figures at the top or the bottom: clear where it meets the rim, darker behind the figures. y0 is the clear side.
func _pane(w0: float, y0: float, w1: float, y1: float, a := 0.55) -> void: var x := size.x * 0.5; var c := Color(P.panel, 0.0); var d := Color(P.panel, a); _flat([Vector2(x - w0, y0), Vector2(x + w0, y0), Vector2(x + w1, y1), Vector2(x - w1, y1)], [c, c, d, d])

func _draw() -> void:
	if P.is_empty(): return
	var L: Color = P.line; var W := size.x; var H := size.y; var x := W * 0.5
	if _m == null:
		_v.clear(); _c.clear(); _i.clear()
		match kind:
			"xeno": # a light in each corner, a long one and a short one beside it
				for q: Array in [[0.125, 1.0], [0.375, -1.0], [0.625, 1.0], [0.875, -1.0]]: _glow(0.0, q[0] - 0.052, q[0] + 0.052, Color(L.lightened(0.25), 0.66), 2.2, 10.0); _glow(-9.0, q[0] + q[1] * 0.006 - 0.022, q[0] + q[1] * 0.006 + 0.022, Color(P.alt, 0.42), 1.2, 5.0, 40)
			"arcs": for q: float in [0.125, 0.375, 0.625, 0.875]: _glow(0.0, q - 0.040, q + 0.040, Color(L, 0.42), 1.4, 8.0)
			"tube": _pane(282.0, 14.0, 232.0, 84.0, 0.62); _pane(206.0, H - 14.0, 176.0, H - 58.0)
			_: _pane(204.0, 0.0, 158.0, 60.0, 0.62); _pane(204.0, H, 184.0, H - 32.0); for q: float in [0.125, 0.375, 0.625, 0.875]: _glow(0.0, q - 0.030, q + 0.030, Color(L, 0.50), 1.6, 8.0)
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = _v; A[Mesh.ARRAY_COLOR] = _c; A[Mesh.ARRAY_INDEX] = _i; _m = ArrayMesh.new(); _m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	draw_mesh(_m, null)
	match kind:
		"xeno": for s: float in [-1.0, 1.0]: # a scale down each side
			var mid := 0.0 if s > 0.0 else 0.5; var l := PackedVector2Array(); var t := PackedVector2Array(); for i in 41: l.append(edge(kind, size, mid - 0.055 + i * 0.11 / 40, 2.0))
			draw_polyline(l, Style.soft(P.alt, 0.50), 1.2, true)
			for i in 34: var u := mid - 0.052 + i * 0.104 / 33; t.append(edge(kind, size, u, 2.0)); t.append(edge(kind, size, u, -4.0 if i % 5 else -10.0))
			draw_multiline(t, Style.soft(P.alt, 0.32), 1.0)
		"arcs": for s: float in [-1.0, 1.0]: # one line at the brow and one at the chin
			draw_polyline(PackedVector2Array([Vector2(x + s * 330, 14), Vector2(x + s * 214, 20), Vector2(x + s * 196, 30), Vector2(x + s * 112, 30)]), Style.soft(L, 0.34), 1.3, true); draw_line(Vector2(x, 30), Vector2(x + s * 104, 30), Style.soft(L, 0.80), 2.0, true); draw_line(Vector2(x, 31), Vector2(x + s * 104, 31), Style.soft(L, 0.13), 8.0, true); draw_line(Vector2(x, H - 25), Vector2(x + s * 128, H - 25), Style.soft(L, 0.5), 1.4, true)
		"tube": # heavier corners, and figures in the plates
			for e: Array in [[0.045, 0.165, 1.2, 0.36], [0.335, 0.455, 1.2, 0.36], [0.545, 0.665, 1.2, 0.36], [0.835, 0.955, 1.2, 0.36], [0.60, 0.655, 3.0, 0.75], [0.845, 0.90, 3.0, 0.75], [0.345, 0.40, 3.0, 0.75], [0.10, 0.155, 3.0, 0.75]]: var l := PackedVector2Array(); for i in 49: l.append(edge(kind, size, lerpf(e[0], e[1], i / 48.0))); if i == 48: draw_polyline(l, Style.soft(L, e[3]), e[2], true)
			for s: float in [-1.0, 1.0]: draw_polyline(PackedVector2Array([Vector2(x, 84), Vector2(x + s * 232, 84), Vector2(x + s * 274, 34)]), Style.soft(L, 0.80), 1.8, true); draw_polyline(PackedVector2Array([Vector2(x, H - 58), Vector2(x + s * 176, H - 58), Vector2(x + s * 200, H - 30)]), Style.soft(L, 0.65), 1.6, true)
			var micro := PackedVector2Array(); for q in 26: var y := 36.0 + (q % 5) * 4.0; var x0 := 52.0 + q / 5 * 16.0; micro.append(Vector2(x0, y)); micro.append(Vector2(x0 + 5.0 + float(absi(hash(q * 7))) / 4294967296.0 * 9.0, y))
			draw_multiline(micro, Style.soft(L, 0.30), 1.4)
		_: _rig(L, W, H, x)

func _rig(L: Color, W: float, H: float, x: float) -> void:
	for s: float in [-1.0, 1.0]:
		for w: Array in [[1.8, 0.80], [7.0, 0.11]]: draw_polyline(PackedVector2Array([Vector2(x + s * 180, 32), Vector2(x + s * 158, 60), Vector2(x, 60)]), Style.soft(L, w[1]), w[0], true); draw_polyline(PackedVector2Array([Vector2(x + s * 194, H - 16), Vector2(x + s * 184, H - 32), Vector2(x, H - 32)]), Style.soft(L, w[1] * 0.7), w[0], true)
		var e := (W - 10.0) if s > 0.0 else 10.0; draw_polyline(PackedVector2Array([Vector2(e, H * 0.30), Vector2(e - s * 14, H * 0.34), Vector2(e - s * 14, H * 0.62), Vector2(e, H * 0.66)]), Style.soft(L, 0.40), 1.4, true); draw_line(Vector2(e - s * 18, H * 0.41), Vector2(e - s * 18, H * 0.55), Style.soft(L, 0.65), 3.0, true)
	var hex := PackedVector2Array(); var cols := PackedColorArray(); var R := 13.0 # the lattice in the glass, where the light catches it
	for q in 20:
		for k in 13:
			for m in 4:
				var c := Vector2(q * R * 1.5, (k + 0.5 * (q % 2)) * R * 1.732); var far := c.x / 290.0 + c.y / 180.0; if far > 1.0 or hash(Vector3i(q, k, m)) % 7 == 0: continue
				if m & 1: c.x = W - c.x
				if m & 2: c.y = H - c.y
				for i in 3: hex.append(c + Vector2.from_angle(i * TAU / 6) * R); hex.append(c + Vector2.from_angle((i + 1) * TAU / 6) * R); cols.append(Style.soft(L, 0.13 * (1.0 - far)))
	draw_multiline_colors(hex, cols, 1.0)
