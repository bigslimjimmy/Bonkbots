extends SceneTree
## Dev only: the wordmark, drawn from straight strokes: godot --headless --path . --script dev/logo.gd -> tex/logo.res
## The upper half is the letters, the lower half the light they throw. Style.logo() draws both.
const W := 1376; const H := 270; const PAD := 60; const T := 150.0
var add := []; var cut := [] # each: ["r", x0, y0, x1, y1, radii(tl,tr,br,bl)] or ["p", points]
func box(l: Array, x0: float, y0: float, x1: float, y1: float, r := Vector4.ZERO) -> void: l.append(["r", x0, y0, x1, y1, r])
func poly(l: Array, p: Array) -> void: l.append(["p", PackedVector2Array(p)])
func inside(l: Array, p: Vector2) -> bool:
	for s: Array in l:
		if s[0] == "p":
			if Geometry2D.is_point_in_polygon(p, s[1]): return true
			continue
		if p.x < s[1] or p.x > s[3] or p.y < s[2] or p.y > s[4]: continue
		var r: Vector4 = s[5]; var c := Vector2((s[1] + s[3]) * 0.5, (s[2] + s[4]) * 0.5); var k := (r.x if p.y < c.y else r.w) if p.x < c.x else (r.y if p.y < c.y else r.z)
		var q := (p - c).abs() - Vector2(s[3] - s[1], s[4] - s[2]) * 0.5 + Vector2(k, k); if k <= 0.0 or Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() <= k: return true
	return false
func _initialize() -> void:
	const V := 36.0; const Z := 31.0 # how thick strokes are, standing and lying
	for x: float in [0.0, 648.0]: # B, with the notch in its back
		box(add, x, 0, x + 134, 80, Vector4(3, 26, 20, 0)); box(add, x, 60, x + 138, T, Vector4(0, 20, 28, 3)); box(cut, x + V, Z, x + 98, 59, Vector4(0, 9, 9, 0)); box(cut, x + V, 90, x + 101, T - Z, Vector4(0, 9, 9, 0)); poly(cut, [Vector2(x - 2, 44), Vector2(x + V + 2, 44), Vector2(x + V + 2, 51), Vector2(x - 2, 51)])
	for x: float in [158.0, 808.0]: box(add, x, 0, x + 142, T, Vector4(32, 32, 32, 32)); box(cut, x + V, Z, x + 142 - V, T - Z, Vector4(9, 9, 9, 9))
	var n := 325.0; box(add, n, 0, n + 35, T, Vector4(3, 0, 0, 3)); box(add, n + 110, 0, n + 145, T, Vector4(0, 3, 3, 0)); poly(add, [Vector2(n, 0), Vector2(n + 42, 0), Vector2(n + 145, T), Vector2(n + 103, T)])
	var k := 492.0; box(add, k, 0, k + 36, T, Vector4(3, 0, 0, 3)); poly(add, [Vector2(k + 30, 60), Vector2(k + 56, 60), Vector2(k + 100, 0), Vector2(k + 145, 0), Vector2(k + 90, 74), Vector2(k + 148, T), Vector2(k + 103, T), Vector2(k + 56, 90), Vector2(k + 30, 90)])
	var t := 965.0; box(add, t, 0, t + 136, 33, Vector4(3, 3, 3, 3)); box(add, t + 50, 0, t + 86, T, Vector4(0, 0, 3, 3))
	var s := 1115.0; box(add, s, 0, s + 141, 90, Vector4(28, 3, 0, 24)); box(add, s, 60, s + 141, T, Vector4(0, 24, 28, 3)); box(cut, s + V, Z, s + 145, 60, Vector4(9, 0, 0, 9)); box(cut, s - 4, 90, s + 141 - V, T - Z, Vector4(0, 9, 9, 0))
	var a := PackedFloat32Array(); a.resize(W * H)
	for y in H: for x in W:
		var c := 0
		for q in 9: var p := Vector2(x - PAD + (q % 3) / 3.0 + 0.17, y - PAD + (q / 3) / 3.0 + 0.17); if inside(add, p) and not inside(cut, p): c += 1
		a[y * W + x] = c / 9.0
	var wide_ := _blur(_blur(_blur(a, 17), 17), 17); var near := _blur(_blur(a, 5), 5); var im := Image.create(W, H * 2, false, Image.FORMAT_RGBA8)
	for y in H: for x in W: im.set_pixel(x, y, Color(1, 1, 1, a[y * W + x])); im.set_pixel(x, y + H, Color(1, 1, 1, clampf(wide_[y * W + x] * 0.80 + near[y * W + x] * 0.55, 0.0, 1.0)))
	im.save_png("user://logo.png"); im.generate_mipmaps(); var tx := PortableCompressedTexture2D.new(); tx.keep_compressed_buffer = true; tx.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS); print("LOGO ", ResourceSaver.save(tx, "res://tex/logo.res"), " ", ProjectSettings.globalize_path("user://logo.png")); quit()
func _blur(a: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var b := PackedFloat32Array(); b.resize(W * H); var o := PackedFloat32Array(); o.resize(W * H); var n := 2.0 * r + 1.0
	for y in H:
		var s := 0.0; for x in range(-r, W): s += (a[y * W + x + r] if x + r < W else 0.0) - (a[y * W + x - r - 1] if x - r - 1 >= 0 else 0.0); if x >= 0: b[y * W + x] = s / n
	for x in W:
		var s := 0.0; for y in range(-r, H): s += (b[(y + r) * W + x] if y + r < H else 0.0) - (b[(y - r - 1) * W + x] if y - r - 1 >= 0 else 0.0); if y >= 0: o[y * W + x] = s / n
	return o
