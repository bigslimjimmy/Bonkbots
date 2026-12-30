extends SceneTree
## Dev only: the wordmark of the main menu for the outside world (Steam, GitHub): the strokes of dev/logo.gd on one line, sharp at any size, on nothing.
## OUT=<folder> [WIDE=2752] godot --headless --path . --script dev/wordmark.gd   -> mark.png (white letters with room for their light); dev/keyart.sh colours it and adds the light
const V := 36.0; const Z := 31.0; const T := 150.0; const PAD := 60.0 # how thick strokes are, standing and lying; how tall the letters; the room round them
const AT := [["B", 0.0], ["O", 158.0], ["N", 325.0], ["K", 492.0], ["B", 648.0], ["O", 808.0], ["T", 965.0], ["S", 1115.0]]
func _initialize() -> void:
	var k := (float(OS.get_environment("WIDE")) if OS.has_environment("WIDE") else 2752.0) / 1376.0; var im := Image.new(); var err := im.load_svg_from_string(svg(), k)
	im.save_png(OS.get_environment("OUT") + "/mark.png"); print("WORDMARK ", err, " ", im.get_size()); quit()
## A rectangle with round corners (tl, tr, br, bl); a hole goes round the other way.
func box(x0: float, y0: float, x1: float, y1: float, r := Vector4.ZERO, hole := false) -> String:
	var p: Array[Vector2] = []; var c := [[Vector2(x0 + r.x, y0 + r.x), r.x, PI], [Vector2(x1 - r.y, y0 + r.y), r.y, PI * 1.5], [Vector2(x1 - r.z, y1 - r.z), r.z, 0.0], [Vector2(x0 + r.w, y1 - r.w), r.w, PI * 0.5]]
	for q: Array in c: for i in (13 if q[1] > 0.0 else 1): p.append(q[0] + Vector2.from_angle(q[2] + i * PI / 24.0) * q[1])
	if hole: p.reverse()
	return poly(p)
func poly(p: Array) -> String:
	var s := ""
	for i in p.size(): s += "%s%.2f %.2f" % ["L" if i else "M", p[i].x, p[i].y]
	return s + "Z"
func letter(c: String) -> String:
	match c:
		"B": return poly([Vector2(3, 0), Vector2(60, 0), Vector2(60, Z), Vector2(V, Z), Vector2(V, 44), Vector2(0, 44), Vector2(0, 3)]) + poly([Vector2(0, 51), Vector2(V, 51), Vector2(V, T - Z), Vector2(60, T - Z), Vector2(60, T), Vector2(3, T), Vector2(0, T - 3)]) + right(134, 80, 26, 20, 98, 59, 0) + right(138, T, 20, 28, 101, T - Z, 60) + box(V - 1, 59, 80, 90) # the notch in its back
		"O": return box(0, 0, 142, T, Vector4(32, 32, 32, 32)) + box(V, Z, 142 - V, T - Z, Vector4(9, 9, 9, 9), true)
		"N": return box(0, 0, 35, T, Vector4(3, 0, 0, 3)) + box(110, 0, 145, T, Vector4(0, 3, 3, 0)) + poly([Vector2(0, 0), Vector2(42, 0), Vector2(145, T), Vector2(103, T)])
		"K": return box(0, 0, 36, T, Vector4(3, 0, 0, 3)) + poly([Vector2(30, 60), Vector2(56, 60), Vector2(100, 0), Vector2(145, 0), Vector2(90, 74), Vector2(148, T), Vector2(103, T), Vector2(56, 90), Vector2(30, 90)])
		"T": return box(0, 0, 136, 33, Vector4(3, 3, 3, 3)) + box(50, 0, 86, T, Vector4(0, 0, 3, 3))
	return box(0, 0, 141, 90, Vector4(28, 3, 0, 24)) + box(0, 60, 141, T, Vector4(0, 24, 28, 3)) + box(V, Z, 141, 60, Vector4(9, 0, 0, 9), true) + box(0, 90, 141 - V, T - Z, Vector4(0, 9, 9, 0), true)
## One of the two bows of the B: from x 50 to x1, y0 to y1, round outside (top, bottom) with a room inside that ends at xi, yi.
func right(x1: float, y1: float, rt: float, rb: float, xi: float, yi: float, y0: float) -> String: return box(50, y0, x1, y1, Vector4(0, rt, rb, 0)) + box(50, y0 + (Z if y0 == 0.0 else 30.0), xi, yi, Vector4(0, 9, 9, 0), true)
func svg() -> String:
	var o := '<svg xmlns="http://www.w3.org/2000/svg" width="1376" height="270" viewBox="%.0f %.0f 1376 270">' % [-PAD, -PAD]
	for q: Array in AT: o += '<path transform="translate(%.1f 0)" d="%s" fill="#ffffff"/>' % [q[1], letter(q[0])]
	return o + "</svg>"
