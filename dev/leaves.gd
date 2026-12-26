extends SceneTree
## Dev only: arranges photographed leaves (Poly Haven, CC0) into branch, frond, ivy and grass cards: tex/leaves.res, 4 x 4 cells.
## MODELS=<folder> SHEET=<preview folder> gamescope --backend headless -- godot --path . --script dev/leaves.gd
var T := {}
class Card extends Control:
	var t: Dictionary; var only := 0; var r := RandomNumberGenerator.new(); var o := Vector2.ZERO
	func put(tex: String, src: Rect2, at: Vector2, size: float, ang: float, pivot: Vector2, k: float, warm := 0.0) -> void: # src in 0..1 of the atlas; pivot 0..1 of the piece
		var im: Texture2D = t[tex]; var s := im.get_size(); var px := Rect2(src.position * s, src.size * s); var sc := size / px.size.y
		draw_set_transform(o + at, ang, Vector2.ONE * sc); draw_texture_rect_region(im, Rect2(-px.size * pivot, px.size), px, Color(k * (1.0 + warm), k, k * (1.0 - warm * 0.8))); draw_set_transform(Vector2.ZERO)
	func twig(a: Vector2, b: Vector2, w: float) -> void: draw_line(o + a, o + b, Color(0.23, 0.18, 0.12), w)
	func _draw() -> void:
		var C := func(i: int) -> void: o = Vector2.ZERO if i == only else Vector2(9999, 9999); r.seed = 40 + i
		var u := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x / 660.0, y / 660.0, w / 660.0, h / 660.0)
		var broad := [u.call(20, 110, 100, 78), u.call(38, 208, 96, 66), u.call(38, 303, 88, 52), u.call(26, 390, 100, 68), u.call(46, 478, 100, 64), u.call(160, 270, 104, 62), u.call(168, 345, 110, 70), u.call(172, 498, 112, 64), u.call(184, 580, 108, 64), u.call(48, 573, 78, 52)] # each leaf points left, stalk on the right
		C.call(0) # broadleaf bough: twigs fanning from the middle, leaves along them, dark at the back
		for lay in 6:
			for k in 13:
				var a := k * TAU / 13 + lay * 0.37 + r.randf() * 0.3; var L := r.randf_range(110, 236); var d := Vector2.from_angle(a); var c := Vector2(256, 256) + Vector2(r.randfn(), r.randfn()) * 14.0; if lay > 2: twig(c + d * 20, c + d * L * 0.9, 1.8)
				for q in 10: var f := 0.06 + q * 0.102; for sg: float in [-1.0, 1.0]: put("tree", broad[r.randi() % broad.size()], c + d * L * f + Vector2(r.randfn(), r.randfn()) * 5.0, r.randf_range(12, 20), a + PI + sg * r.randf_range(0.5, 1.1) * (1.0 if q < 9 else 0.3), Vector2(1.0, 0.5), 0.40 + lay * 0.13 + r.randf() * 0.18, r.randf() * 0.2)
		C.call(1) # feathered bough
		var fr := [[u.call(188, 14, 467, 300), 0.0, Vector2(0.0, 0.53)], [u.call(160, 385, 470, 275), PI, Vector2(1.0, 0.52)]]
		for lay in 5:
			for k in 15: var a := r.randf() * TAU; var rr := sqrt(r.randf()) * 165.0; var e: Array = fr[r.randi() % 2]; put("jaca", e[0], Vector2(256, 256) + Vector2.from_angle(a) * rr * 0.75, r.randf_range(62, 84), a + r.randf_range(-0.7, 0.7) + e[1], e[2], 0.42 + lay * 0.15 + r.randf() * 0.14, r.randf() * 0.14)
		var tufts := [u.call(150, 501, 170, 80), u.call(395, 505, 120, 60), u.call(28, 585, 90, 62), u.call(160, 588, 165, 60), u.call(388, 588, 120, 66)]
		for cell: int in [2, 8]: # grass, green then dry: single blades standing out of photographed tufts
			C.call(cell)
			for lay in 3:
				for k in 34:
					var x := 256 + r.randfn() * 74.0; var hh := r.randf_range(0.45, 1.0) * (480 - lay * 95); var lean := (x - 256) * 0.55 + r.randfn() * 42.0; var w := r.randf_range(2.6, 5.2); var g := 0.42 + lay * 0.20 + r.randf() * 0.22; var base := Color(0.40, 0.50, 0.17).lerp(Color(0.62, 0.60, 0.28), r.randf() * 0.6) if cell == 2 else Color(0.66, 0.56, 0.32).lerp(Color(0.52, 0.52, 0.24), r.randf() * 0.5)
					var pts := []; for q in 9: var f := q / 8.0; pts.append(o + Vector2(clampf(x + lean * f * f, 4, 508), 512 - hh * (f - 0.16 * f * f * absf(lean) / 90.0)))
					for q in 8:
						var f0 := q / 8.0; var f1 := (q + 1) / 8.0; var c0 := base * (g * lerpf(0.62, 1.12, f0)); var c1 := base * (g * lerpf(0.62, 1.12, f1)); c0.a = 1.0; c1.a = 1.0; var w0 := w * (1.0 - pow(f0, 2.2)); var w1 := maxf(w * (1.0 - pow(f1, 2.2)), 0.3)
						draw_polygon(PackedVector2Array([pts[q] - Vector2(w0, 0), pts[q] + Vector2(w0 * 0.2, 0), pts[q + 1] + Vector2(w1 * 0.2, 0), pts[q + 1] - Vector2(w1, 0)]), PackedColorArray([c0 * 0.8 + Color(0, 0, 0, 0.2), c0, c1, c1 * 0.8 + Color(0, 0, 0, 0.2)])); draw_polygon(PackedVector2Array([pts[q] + Vector2(w0 * 0.2, 0), pts[q] + Vector2(w0, 0), pts[q + 1] + Vector2(w1, 0), pts[q + 1] + Vector2(w1 * 0.2, 0)]), PackedColorArray([c0 * 1.12, c0 * 0.95, c1 * 0.95, c1 * 1.12]))
				for k in 4: var e: Rect2 = tufts[r.randi() % 5]; e.position.x += e.size.x * r.randf() * 0.6; e.size.x *= 0.4; put("grass", e, Vector2(256 + r.randfn() * 70.0, 516), r.randf_range(90, 170), r.randf_range(-0.2, 0.2), Vector2(0.5, 0.97), 0.6 + lay * 0.2, 0.05 if cell == 2 else 0.45)
		var heart := [u.call(1356 - 1320, 30, 138, 165), u.call(1530 - 1320, 80, 128, 152), u.call(1340 - 1320, 205, 186, 225), u.call(1625 - 1320, 250, 85, 130), u.call(1635 - 1320, 400, 180, 215)] # tip up, stalk down
		C.call(3) # hanging creeper, a curtain of strands
		for k in 9: var x := r.randf_range(50, 462); var len_ := r.randf_range(280, 505); var p := Vector2(x, 0); for q in int(len_ / 15.0): p += Vector2(r.randf_range(-6, 6), 15); if q % 2: twig(p, p - Vector2(0, 26), 2.0); put("heart", heart[r.randi() % 5], p, r.randf_range(26, 50) * (1.1 - 0.5 * p.y / 512.0), PI + r.randf_range(-0.9, 0.9), Vector2(0.5, 0.95), 0.40 + 0.055 * k + r.randf() * 0.14, r.randf() * 0.1)
		C.call(4) # ivy mat
		for q in 260: var rr := sqrt(r.randf()) * 226.0; var p := Vector2(256, 256) + Vector2.from_angle(r.randf() * TAU) * rr; put("heart", heart[r.randi() % 5], p, r.randf_range(38, 66), PI + r.randf_range(-1.2, 1.2), Vector2(0.5, 0.6), 0.34 + 0.62 * q / 260.0 + r.randf() * 0.08, r.randf() * 0.1)
		var ferns := [u.call(56, 70, 100, 560), u.call(202, 10, 100, 495), u.call(470, 70, 86, 520)] # tip up
		for q in 2: C.call(5 + q); put("fern", ferns[q], Vector2(256, 510), 505, 0.0, Vector2(0.5, 1.0), 1.0)
		C.call(7) # slim-leaved shrub
		var slim := [u.call(115, 195, 90, 345), u.call(345, 205, 70, 340), u.call(450, 270, 80, 275), u.call(548, 265, 80, 280)]
		for lay in 5:
			for k in 13:
				var a := -PI * 0.5 + (k - 6) * 0.20 + r.randf_range(-0.12, 0.12); var L := r.randf_range(230, 480); var d := Vector2.from_angle(a); var c := Vector2(256, 508); twig(c, c + d * L * 0.9, 2.0)
				for q in 15: var f := 0.26 + q * 0.05; for sg: float in [-1.0, 1.0]: put("slim", slim[r.randi() % 4], c + d * L * f, r.randf_range(28, 46), a + PI * 0.5 + sg * r.randf_range(0.4, 0.95), Vector2(0.5, 1.0), 0.40 + lay * 0.15 + r.randf() * 0.16, r.randf() * 0.1)
		C.call(9); put("jaca", u.call(188, 14, 467, 300), Vector2(256, 508), 318, -PI / 2, Vector2(0.0, 0.53), 1.0) # one feathery frond
		C.call(10) # flowering weeds: heart leaves below, daisies above
		for k in 26: put("heart", heart[r.randi() % 5], Vector2(r.randf_range(60, 452), r.randf_range(330, 505)), r.randf_range(60, 105), r.randf_range(-1.3, 1.3), Vector2(0.5, 0.9), 0.4 + k * 0.022)
		for k in 15: var p := Vector2(r.randf_range(50, 462), r.randf_range(40, 300)); draw_line(o + p, o + Vector2(lerpf(p.x, 256, 0.45), 470), Color(0.24, 0.34, 0.12), 3.0); for q in 12: var a := q * TAU / 12 + k; var d := Vector2.from_angle(a) * Vector2(1.0, 0.72); draw_colored_polygon(PackedVector2Array([o + p, o + p + d.rotated(-0.18) * 24, o + p + d * 32, o + p + d.rotated(0.18) * 24]), Color(0.93, 0.92, 0.88) * (0.78 + 0.22 * (q % 2)) + Color(0, 0, 0, 1)); if q == 11: draw_circle(o + p, 8, Color(0.86, 0.62, 0.10))
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var src := OS.get_environment("MODELS")
	for e: Array in [["tree", "tree_small_02"], ["jaca", "jacaranda_tree"], ["heart", "shrub_03"], ["grass", "grass_medium_01"], ["slim", "shrub_02"], ["fern", "fern_02"]]:
		var d := Image.load_from_file("%s/%s/hi_d.jpg" % [src, e[1]]); var a := Image.load_from_file("%s/%s/hi_a.png" % [src, e[1]]); d.convert(Image.FORMAT_RGBA8); a.convert(Image.FORMAT_L8); if a.get_size() != d.get_size(): a.resize(d.get_width(), d.get_height())
		var db := d.get_data(); var ab := a.get_data(); for i in ab.size(): db[i * 4 + 3] = ab[i]
		d = Image.create_from_data(d.get_width(), d.get_height(), false, Image.FORMAT_RGBA8, db)
		if e[0] == "tree": # the photograph smears each leaf's edge colour outwards: keep the leaves only
			for y in d.get_height(): for x in d.get_width(): var c := d.get_pixel(x, y); var u := x * 660.0 / d.get_width(); if c.a > 0.0 and (c.g < 0.24 or u > 340.0): d.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
		for y in d.get_height(): for x in d.get_width(): var c := d.get_pixel(x, y); if c.a > 0.0 and c.a < 0.35: d.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
		d.fix_alpha_edges(); d.generate_mipmaps(); T[e[0]] = ImageTexture.create_from_image(d)
	var v := SubViewport.new(); v.size = Vector2i(2048, 2048); v.transparent_bg = true; v.disable_3d = true; root.add_child(v); 
	for i in 16: var c := Card.new(); c.t = T; c.only = i; c.position = Vector2(i % 4, i / 4) * 512.0; c.size = Vector2(512, 512); c.clip_contents = true; c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; v.add_child(c)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; for i in 4: await process_frame
	await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); var pv := Image.create(2048, 2048, false, Image.FORMAT_RGBA8); pv.fill(Color(0.55, 0.62, 0.7)); pv.blend_rect(im, Rect2i(0, 0, 2048, 2048), Vector2i.ZERO); pv.resize(1400, 1400); pv.save_png(OS.get_environment("SHEET") + "/leaves.png")
	for k in 3: im.fix_alpha_edges()
	im.generate_mipmaps() # keep the same leaf cover in every smaller version, or distant trees go bald
	im.compress(Image.COMPRESS_BPTC); print("SCAN leaves ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/leaves.res", ResourceSaver.FLAG_COMPRESS)); quit()
