extends SceneTree
## Dev only: second pass over tex/leaves.res, run once after dev/leaves.gd. Bleeds leaf colour far outside every leaf (no dark rims at a distance), makes
## ivy and creepers greener and smaller-leaved, and fills the spare cells: 11 willow strands, 12 meadow mix, 13 seed heads, 14 clover, 15 bare twigs.
## SHEET=<preview folder> godot --headless --path . --script dev/leaves2.gd
const S := 512
var r := RandomNumberGenerator.new()
func cell(im: Image, i: int) -> Image: return im.get_region(Rect2i(i % 4 * S, i / 4 * S, S, S))
func tint(im: Image, m: Color, sat := 1.0) -> Image:
	var d := im.get_data(); for i in range(0, d.size(), 4):
		if d[i + 3] == 0: continue
		var g := (d[i] * 0.3 + d[i + 1] * 0.59 + d[i + 2] * 0.11); for q in 3: d[i + q] = clampi(int((g + (d[i + q] - g) * sat) * m[q]), 0, 255)
	return Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, d)
func small(im: Image, w: int, h: int) -> Image: var o := im.duplicate() as Image; o.resize(w, h, Image.INTERPOLATE_LANCZOS); return o
func empty() -> Image: return Image.create(S, S, false, Image.FORMAT_RGBA8)
func put(o: Image, im: Image, x: int, y: int) -> void: o.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
func blade(o: Image, x: float, h: float, lean: float, w: float, c: Color, head := 0) -> void:
	for s in int(h): 
		var f := s / h; var cx := x + lean * f * f; var hw := maxf(w * (1.0 - pow(f, 2.0)), 0.7); var y := S - 1 - s
		for q in range(int(cx - hw), int(cx + hw) + 1): if q >= 0 and q < S: var k := lerpf(0.55, 1.15, f) * (0.86 if q < cx else 1.08); o.set_pixel(q, y, Color(c.r * k, c.g * k, c.b * k, 1.0))
	if head: for k in head: var yy := int(S - h + k * 1.9); var ww := 3.4 * sin(PI * (k + 0.5) / head) + 1.0; for q in range(int(x + lean - ww), int(x + lean + ww) + 1): if q >= 0 and q < S and yy >= 0 and (k + q) % 3: o.set_pixel(q, yy, c * (0.9 + 0.35 * r.randf()) + Color(0.10, 0.06, 0.0, 1)); if yy + 1 < S: o.set_pixel(q, yy + 1, c * (0.8 + 0.3 * r.randf()) + Color(0.08, 0.05, 0.0, 1))
func _initialize() -> void:
	var t: Texture2D = load("res://tex/leaves.res"); var im := t.get_image(); im.clear_mipmaps(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8); r.seed = 5
	var c := []; for i in 11: c.append(clean(cell(im, i)))
	c[0] = tint(c[0], Color(1.12, 1.0, 0.72), 1.0); c[7] = tint(c[7], Color(0.86, 1.0, 0.74), 1.0)
	var vine := tint(c[3], Color(0.66, 0.90, 0.95), 1.0); var mat := tint(c[4], Color(0.64, 0.88, 0.95), 1.0); c[10] = tint(c[10], Color(0.94, 1.0, 1.0), 1.0)
	var o := empty()
	for q in 7:
		var s := small(vine, 280, 300)
		if q % 2: s.flip_x()
		put(o, tint(s, Color.WHITE * (0.72 + 0.05 * q)), int(r.randf_range(-40, 262)), -6 if q > 2 else int(r.randf_range(100, 205)))
	c[3] = o; o = empty()
	for q in 26:
		var a := q * 2.39996; var rr := sqrt((q + 0.5) / 26.0) * 165.0; var z := int(r.randf_range(150, 215)); var s := small(mat, z, z)
		if q % 2: s.flip_x()
		if q % 3 == 0: s.flip_y()
		put(o, tint(s, Color.WHITE * (0.62 + 0.4 * q / 26.0)), int(256 + cos(a) * rr - z / 2), int(256 + sin(a) * rr - z / 2))
	c[4] = o
	o = empty() # 11 willow: long thin curtains of slim leaves
	for lay in 3:
		for k in 15:
			var x := r.randf_range(16, 496); var L := r.randf_range(330, 505); var g := 0.55 + lay * 0.22 + r.randf() * 0.15
			for q in int(L / 7.0):
				var y := q * 7.0; x += r.randf_range(-1.2, 1.2)
				for sg: float in [-1.0, 1.0]:
					var len_ := r.randf_range(12, 21) * (1.0 - 0.45 * y / L); for s in int(len_): var f := s / len_; var w := 2.0 * sin(PI * clampf(f + 0.12, 0, 1)) + 0.6; for z in range(int(-w * 0.5), int(w * 0.5) + 1): var px := int(x + sg * s * 0.42 + z); var py := int(y + s * 0.92); if px >= 0 and px < S and py < S: o.set_pixel(px, py, Color(0.40, 0.50, 0.17) * (g * (0.85 + 0.3 * f)) + Color(0, 0, 0, 1))
	for i in range(0, 1): c.append(o)
	o = empty() # 12 meadow: many fine blades of several greens and a few straws, low and even: the ground cover
	for lay in 4: for k in 64: var x := r.randf_range(10, 502); var hh := r.randf_range(0.35, 1.0) * (470 - lay * 95); var dryb := r.randf(); var col := Color(0.36, 0.44, 0.15).lerp(Color(0.52, 0.54, 0.23), r.randf()) if dryb > 0.16 else Color(0.66, 0.58, 0.34); blade(o, x, hh, r.randfn() * 60.0, r.randf_range(1.8, 3.6), col * (0.50 + lay * 0.17 + r.randf() * 0.14))
	c.append(o); o = empty() # 13 seed heads on stalks over short blades
	for k in 26: blade(o, r.randf_range(90, 420), r.randf_range(280, 495), r.randfn() * 50.0, 1.5, Color(0.55, 0.50, 0.26) * (0.75 + r.randf() * 0.4), 22)
	for k in 60: blade(o, r.randf_range(60, 452), r.randf_range(110, 260), r.randfn() * 44.0, 2.8, Color(0.38, 0.44, 0.16) * (0.65 + r.randf() * 0.4))
	c.append(o); o = empty() # 14 clover and small weeds, seen from above
	for q in 60: var a := q * 2.39996; var rr := sqrt((q + 0.5) / 60.0) * 205.0; var z := int(r.randf_range(56, 92)); var s := small(mat, z, z); put(o, tint(s, Color(0.95, 1.05, 0.95) * (0.60 + 0.42 * q / 60.0)), int(256 + cos(a) * rr - z / 2), int(256 + sin(a) * rr - z / 2))
	c.append(o); o = empty() # 15 a dry thorn bush: branching twigs
	var stack := []; for k in 11: stack.append([Vector2(256 + (k - 5) * 5, 511), -PI / 2 + (k - 5) * 0.17, r.randf_range(90, 150), 4.2, 0])
	while stack.size():
		var e: Array = stack.pop_back(); var p: Vector2 = e[0]; var a: float = e[1]; var col := Color(0.44, 0.36, 0.26) * r.randf_range(0.6, 1.15)
		for s in int(e[2]): a += r.randf_range(-0.035, 0.035); p += Vector2.from_angle(a); var w: float = maxf(e[3] * (1.0 - 0.45 * s / e[2]), 0.8); for z in range(int(-w * 0.5), int(w * 0.5) + 1): var x := int(p.x + z); if x >= 0 and x < S and p.y >= 0 and p.y < S: var k := 0.8 if z < 0 else 1.1; o.set_pixel(x, int(p.y), Color(col.r * k, col.g * k, col.b * k, 1.0))
		if int(e[4]) < 4: for q in 3: stack.append([p, a + r.randf_range(-0.75, 0.75), float(e[2]) * r.randf_range(0.45, 0.8), float(e[3]) * 0.62, int(e[4]) + 1])
	c.append(o)
	for i in 16: im.blit_rect(bleed(c[i]), Rect2i(0, 0, S, S), Vector2i(i % 4, i / 4) * S)
	var pv := Image.create(2048, 2048, false, Image.FORMAT_RGBA8); pv.fill(Color(0.45, 0.42, 0.36)); pv.blend_rect(im, Rect2i(0, 0, 2048, 2048), Vector2i.ZERO); pv.resize(1400, 1400); pv.save_png(OS.get_environment("SHEET") + "/leaves.png")
	im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); print("LEAVES ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/leaves.res", ResourceSaver.FLAG_COMPRESS)); quit()
## The half-covered rim of a leaf was mixed with black: take its colour from inside the leaf.
func clean(im: Image) -> Image:
	var d := im.get_data(); for i in range(0, d.size(), 4): if d[i + 3] < 235: d[i] = 0; d[i + 1] = 0; d[i + 2] = 0
	var solid := d.duplicate(); for i in range(3, solid.size(), 4): if solid[i] < 235: solid[i] = 0
	var b := bleed(Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, solid)).get_data()
	for i in range(0, d.size(), 4): d[i] = b[i]; d[i + 1] = b[i + 1]; d[i + 2] = b[i + 2]
	return Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, d)
## Fills everything outside the leaves with the colour of the nearest ones, alpha kept: averages of ever larger blocks.
func bleed(im: Image) -> Image:
	var n := S; var a := PackedFloat32Array(); a.resize(S * S * 4); var d := im.get_data()
	for i in range(0, d.size(), 4): var w := d[i + 3] / 255.0; a[i] = d[i] * w; a[i + 1] = d[i + 1] * w; a[i + 2] = d[i + 2] * w; a[i + 3] = w
	var lv := [a]
	while n > 1:
		var h := n / 2; var p: PackedFloat32Array = lv[-1]; var u := PackedFloat32Array(); u.resize(h * h * 4)
		for y in h: for x in h: for q in 4: u[(y * h + x) * 4 + q] = p[(y * 2 * n + x * 2) * 4 + q] + p[(y * 2 * n + x * 2 + 1) * 4 + q] + p[((y * 2 + 1) * n + x * 2) * 4 + q] + p[((y * 2 + 1) * n + x * 2 + 1) * 4 + q]
		lv.append(u); n = h
	for y in S: for x in S:
		var i := (y * S + x) * 4
		if d[i + 3] > 200: continue
		for l in lv.size(): var m: int = S >> l; var u: PackedFloat32Array = lv[l]; var j: int = ((y >> l) * m + (x >> l)) * 4; if u[j + 3] > 0.6: d[i] = int(u[j] / u[j + 3]); d[i + 1] = int(u[j + 1] / u[j + 3]); d[i + 2] = int(u[j + 2] / u[j + 3]); break
	return Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, d)
