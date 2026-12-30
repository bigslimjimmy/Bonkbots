extends SceneTree
## Dev only: the wordmark in two lines for the outside world (Steam, GitHub), out of the same strokes as dev/logo.gd, sharp at any size.
## Each O holds an eye, one of either kind, and the Xenobot's has just been hit.   OUT=<folder> [WIDE=1260] godot --headless --path . --script dev/wordmark.gd
const V := 36.0; const Z := 31.0; const T := 150.0 # how thick strokes are, standing and lying, and how tall the letters
const INK := "#141a30"
var _solid := false # what lies behind the letters has no holes
func _initialize() -> void:
	var out := OS.get_environment("OUT"); var k := (float(OS.get_environment("WIDE")) if OS.has_environment("WIDE") else 1260.0) / 680.0
	for v: String in ["logo", "shade"]: var im := Image.new(); var err := im.load_svg_from_string(svg(v == "shade"), k); im.save_png("%s/%s.png" % [out, v]); print("WORDMARK ", v, " ", err, " ", im.get_size())
	quit()
## A rectangle with round corners (tl, tr, br, bl); a hole goes round the other way.
func box(x0: float, y0: float, x1: float, y1: float, r := Vector4.ZERO, hole := false) -> String:
	if hole and _solid: return ""
	var p: Array[Vector2] = []; var c := [[Vector2(x0 + r.x, y0 + r.x), r.x, PI], [Vector2(x1 - r.y, y0 + r.y), r.y, PI * 1.5], [Vector2(x1 - r.z, y1 - r.z), r.z, 0.0], [Vector2(x0 + r.w, y1 - r.w), r.w, PI * 0.5]]
	for q: Array in c: for i in (13 if q[1] > 0.0 else 1): p.append(q[0] + Vector2.from_angle(q[2] + i * PI / 24.0) * q[1])
	if hole: p.reverse()
	return poly(p)
func poly(p: Array) -> String:
	var s := ""; for i in p.size(): s += "%s%.2f %.2f" % ["L" if i else "M", p[i].x, p[i].y]
	return s + "Z"
func letter(c: String) -> String:
	match c:
		"B": return box(0, 0, 134, 80, Vector4(3, 26, 20, 0)) + box(0, 60, 138, T, Vector4(0, 20, 28, 3)) + box(V, Z, 98, 59, Vector4(0, 9, 9, 0), true) + box(V, 90, 101, T - Z, Vector4(0, 9, 9, 0), true)
		"O": return box(0, 0, 142, T, Vector4(32, 32, 32, 32)) + box(V, Z, 142 - V, T - Z, Vector4(9, 9, 9, 9), true)
		"N": return box(0, 0, 35, T, Vector4(3, 0, 0, 3)) + box(110, 0, 145, T, Vector4(0, 3, 3, 0)) + poly([Vector2(0, 0), Vector2(42, 0), Vector2(145, T), Vector2(103, T)])
		"K": return box(0, 0, 36, T, Vector4(3, 0, 0, 3)) + poly([Vector2(30, 60), Vector2(56, 60), Vector2(100, 0), Vector2(145, 0), Vector2(90, 74), Vector2(148, T), Vector2(103, T), Vector2(56, 90), Vector2(30, 90)])
		"T": return box(0, 0, 136, 33, Vector4(3, 3, 3, 3)) + box(50, 0, 86, T, Vector4(0, 0, 3, 3))
	return box(0, 0, 141, 90, Vector4(28, 3, 0, 24)) + box(0, 60, 141, T, Vector4(0, 24, 28, 3)) + box(V, Z, 141, 60, Vector4(9, 0, 0, 9), true) + box(0, 90, 141 - V, T - Z, Vector4(0, 9, 9, 0), true)
func svg(shade: bool) -> String:
	var one := 640.0; var s2 := one / 608.0; var L := [] # [letter, transform, eye]
	for q: Array in [["B", 0.0], ["O", 158.0], ["N", 325.0], ["K", 492.0]]: L.append([q[0], "translate(%.2f 38)" % (20.0 + q[1]) if q[0] != "O" else "translate(182 20) rotate(12 71 75)", "x" if q[0] == "O" else ""])
	for q: Array in [["B", 0.0], ["O", 160.0], ["T", 317.0], ["S", 467.0]]: L.append([q[0], "translate(%.2f 211) scale(%.4f)" % [20.0 + q[1] * s2, s2], "a" if q[0] == "O" else ""])
	var o := '<svg xmlns="http://www.w3.org/2000/svg" width="680" height="388" viewBox="0 0 680 388"><defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.55" stop-color="#f3f1ea"/><stop offset="1" stop-color="#c9d3e2"/></linearGradient>'
	o += '<radialGradient id="a" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#f4ffe6"/><stop offset="0.35" stop-color="#a6ff7a"/><stop offset="0.8" stop-color="#3fdc3a"/><stop offset="1" stop-color="#1d8a2c"/></radialGradient><radialGradient id="x" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#fff2ff"/><stop offset="0.35" stop-color="#dcaaff"/><stop offset="0.8" stop-color="#9a56ff"/><stop offset="1" stop-color="#5a28c8"/></radialGradient></defs>'
	_solid = true
	for d in ([0] if shade else [6, 4, 2, 0]): for q: Array in L: o += '<g transform="translate(0 %d)"><path transform="%s" d="%s" fill="%s" stroke="%s" stroke-width="%d" stroke-linejoin="round"/></g>' % [d, q[1], letter(q[0]), INK, INK, 9]
	_solid = false
	if not shade:
		for q: Array in L:
			if q[2] != "": o += '<g transform="%s"><rect x="34" y="29" width="74" height="92" rx="10" fill="#10162b"/><circle cx="71" cy="75" r="30" fill="#2b3558"/><circle cx="71" cy="75" r="25" fill="url(#%s)"/><circle cx="62" cy="65" r="5" fill="#ffffff" fill-opacity="0.9"/></g>' % [q[1], q[2]]
			o += '<path transform="%s" d="%s" fill="url(#f)"/>' % [q[1], letter(q[0])]
			if q[0] == "B": o += '<path transform="%s" d="%s" fill="%s"/>' % [q[1], box(-1, 44, V + 1, 50), INK] # the notch in its back
	return o + "</svg>"
