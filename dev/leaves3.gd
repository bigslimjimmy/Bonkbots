extends SceneTree
## Dev only: third pass over tex/leaves.res, run once after dev/leaves2.gd. Cell 6 becomes a spray of small leaves on forking twigs, seen from outside
## a bush or a crown: what most of the greenery is made of. SHEET=<preview folder> godot --headless --path . --script dev/leaves3.gd
const S := 512
var r := RandomNumberGenerator.new(); var o: Image
func dot_(x: int, y: int, c: Color) -> void: if x >= 2 and y >= 2 and x < S - 2 and y < S - 2: o.set_pixel(x, y, c)
func leaf(p: Vector2, a: float, L: float, w: float, c: Color) -> void: # pointed oval, one half lighter than the other, a pale rib
	var d := Vector2.from_angle(a); var n := d.orthogonal()
	for s in int(L * 1.4):
		var f := s / (L * 1.4); var hw := w * 0.5 * pow(sin(PI * pow(f, 0.8)), 0.8)
		for z in range(-int(hw * 1.4) - 1, int(hw * 1.4) + 2):
			var v := z / 1.4; if absf(v) > hw: continue
			var q := p + d * f * L + n * v + d * 0.10 * v * v / maxf(w, 1.0); var k := (1.12 if v > 0.0 else 0.84) * lerpf(0.86, 1.12, f); if absf(v) < 0.6: k *= 1.16
			dot_(int(q.x), int(q.y), Color(c.r * k, c.g * k, c.b * k, 1.0))
func _initialize() -> void:
	var t: Texture2D = load("res://tex/leaves.res"); var im := t.get_image(); im.clear_mipmaps(); if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8); r.seed = 23; o = Image.create(S, S, false, Image.FORMAT_RGBA8)
	for lay in 4:
		var stack := []; var g: float = [0.66, 0.82, 1.0, 1.18][lay]; var n: int = [15, 13, 11, 8][lay]
		for k in n: stack.append([Vector2(256, 256) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0, 46), k * TAU / n + r.randf_range(-0.35, 0.35), r.randf_range(105, 226 - lay * 14) * (0.72 + 0.28 * sin(k * 2.7 + 1.0)), 3.0, 0])
		while stack.size():
			var e: Array = stack.pop_back(); var p: Vector2 = e[0]; var a: float = e[1]; var bend := r.randf_range(-0.006, 0.006); var pine := r.randf()
			for s in int(e[2]):
				a += bend + r.randf_range(-0.02, 0.02); p += Vector2.from_angle(a); var w: float = maxf(e[3] * (1.0 - 0.6 * s / e[2]), 0.8); var tw := Color(0.30, 0.24, 0.16) * (g * 0.8); tw.a = 1.0
				for z in range(int(-w * 0.5), int(w * 0.5) + 1): dot_(int(p.x + z), int(p.y), tw)
				if s > 12 and s % 5 == 0:
					var base := Color(0.33, 0.40, 0.15).lerp(Color(0.47, 0.46, 0.19), r.randf() * 0.7 + 0.3 * pine).lerp(Color(0.24, 0.33, 0.13), 0.35 * r.randf()); if r.randf() < 0.015: base = Color(0.60, 0.47, 0.20)
					for sg: float in [-1.0, 1.0]: leaf(p, a + sg * r.randf_range(0.45, 1.15), r.randf_range(12, 20), r.randf_range(6.0, 9.0), base * (g * r.randf_range(0.82, 1.16)))
			leaf(p, a, 18, 8, Color(0.42, 0.46, 0.18) * g)
			if int(e[4]) < 2 and float(e[2]) > 60.0: for q in 2: stack.append([p - Vector2.from_angle(a) * float(e[2]) * r.randf_range(0.25, 0.6), a + (0.65 if q else -0.65) * r.randf_range(0.7, 1.3), float(e[2]) * r.randf_range(0.4, 0.62), 1.8, int(e[4]) + 1])
	var c := bleed(o)
	im.blit_rect(c, Rect2i(0, 0, S, S), Vector2i(2, 1) * S)
	var pv := Image.create(S, S, false, Image.FORMAT_RGBA8); pv.fill(Color(0.55, 0.62, 0.7)); pv.blend_rect(o, Rect2i(0, 0, S, S), Vector2i.ZERO); pv.resize(900, 900); pv.save_png(OS.get_environment("SHEET") + "/spray.png")
	im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); print("LEAVES ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/leaves.res", ResourceSaver.FLAG_COMPRESS)); quit()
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
