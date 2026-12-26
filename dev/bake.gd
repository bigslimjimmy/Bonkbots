extends SceneTree
## Dev only: renders the material library to tex/. Needs a GPU: gamescope --backend headless -- godot --path . --script dev/bake.gd
const N := 9
class Decals extends Control:
	func _draw() -> void:
		var f := FontVariation.new(); f.base_font = ThemeDB.fallback_font; f.variation_embolden = 1.4; f.spacing_glyph = 4
		var W := Color(0.92, 0.9, 0.84); var A := Color(1.0, 0.66, 0.08); var R := Color(0.85, 0.16, 0.1)
		var cell := func(i: int) -> Vector2: return Vector2(i % 4, i / 4) * 256.0
		for e: Array in [[0, "BAY", "07", W], [1, "DECK", "C-12", W], [2, "PUMP", "03", W], [3, "HULL", "K-9", W]]:
			var o: Vector2 = cell.call(e[0]); draw_string(f, o + Vector2(0, 88), e[1], HORIZONTAL_ALIGNMENT_CENTER, 256, 62, e[3]); draw_string(f, o + Vector2(0, 214), e[2], HORIZONTAL_ALIGNMENT_CENTER, 256, 116 if e[2].length() < 3 else 84, e[3])
		for e: Array in [[4, "HIGH VOLTAGE"], [5, "PRESSURE LOCK"], [6, "BIOHAZARD"], [7, "NO STEP"]]:
			var o: Vector2 = cell.call(e[0]); draw_rect(Rect2(o + Vector2(10, 40), Vector2(236, 176)), A); draw_rect(Rect2(o + Vector2(20, 50), Vector2(216, 156)), Color(0.07, 0.07, 0.07), false, 6)
			draw_colored_polygon(PackedVector2Array([o + Vector2(128, 58), o + Vector2(176, 142), o + Vector2(80, 142)]), Color(0.07, 0.07, 0.07)); draw_string(f, o + Vector2(0, 134), "!", HORIZONTAL_ALIGNMENT_CENTER, 256, 62, A); draw_string(f, o + Vector2(0, 188), e[1], HORIZONTAL_ALIGNMENT_CENTER, 256, 18, Color(0.07, 0.07, 0.07))
		for k in 2: # hazard stripes, two rows wide
			var o: Vector2 = cell.call(8 + k)
			for x in range(8, 200, 48): draw_colored_polygon(PackedVector2Array([o + Vector2(x, 160), o + Vector2(x + 24, 160), o + Vector2(x + 56, 96), o + Vector2(x + 32, 96)]), A if k == 0 else R)
		var o1: Vector2 = cell.call(10); for s in 3: draw_colored_polygon(PackedVector2Array([o1 + Vector2(20 + s * 74, 60), o1 + Vector2(56 + s * 74, 60), o1 + Vector2(96 + s * 74 - 6, 128), o1 + Vector2(56 + s * 74, 196), o1 + Vector2(20 + s * 74, 196), o1 + Vector2(58 + s * 74, 128)]), W)
		var o2: Vector2 = cell.call(11); draw_arc(o2 + Vector2(128, 128), 96, 0, TAU, 64, W, 14); draw_rect(Rect2(o2 + Vector2(118, 20), Vector2(20, 216)), W); draw_rect(Rect2(o2 + Vector2(20, 118), Vector2(216, 20)), W)
		var o3: Vector2 = cell.call(12) # leaf spray card
		for i in 90: var a := randf() * TAU; var d := sqrt(randf()) * 104.0; var c := o3 + Vector2(128, 128) + Vector2(cos(a), sin(a)) * d; var t := randf() * TAU; var L := randf_range(12, 24); var v := Vector2(cos(t), sin(t)); var w := v.orthogonal() * L * 0.36; var g := randf_range(0.45, 1.0); draw_colored_polygon(PackedVector2Array([c - v * L, c + w, c + v * L, c - w]), Color(g, g, g)); draw_line(c - v * L, c + v * L, Color(g * 0.7, g * 0.7, g * 0.7), 1.5)
		var o4: Vector2 = cell.call(13) # grass tuft card
		for i in 34: var x := randf_range(30, 226); var tip := x + randf_range(-46, 46); var hh := randf_range(110, 236); var g := randf_range(0.5, 1.0); var w := randf_range(4, 8); draw_colored_polygon(PackedVector2Array([o4 + Vector2(x - w, 255), o4 + Vector2(x + w, 255), o4 + Vector2(lerpf(x, tip, 0.45) + w * 0.7, 255 - hh * 0.6), o4 + Vector2(tip, 255 - hh), o4 + Vector2(lerpf(x, tip, 0.45) - w * 0.7, 255 - hh * 0.6)]), Color(g, g, g))
		var o5: Vector2 = cell.call(14); for k in 7: draw_arc(o5 + Vector2(128, 250), 40.0 + k * 30, PI * 1.12, PI * 1.88, 40, W, 7 if k % 2 else 3); draw_line(o5 + Vector2(128, 250), o5 + Vector2(128, 250) + Vector2.from_angle(PI * (1.12 + k * 0.127)) * 220, W, 3)
		var o6: Vector2 = cell.call(15); for k in 5: draw_arc(o6 + Vector2(128, 128), 24.0 + k * 22, k * 1.3, k * 1.3 + 4.2, 48, W, 6); draw_circle(o6 + Vector2(128, 128), 12, W)

func _initialize() -> void: go.call_deferred()
func grab(v: SubViewport) -> Image:
	v.render_target_update_mode = SubViewport.UPDATE_ONCE; await process_frame; await RenderingServer.frame_post_draw; await process_frame
	return v.get_texture().get_image()
func go() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1024, 1024); v.transparent_bg = true; v.disable_3d = true; root.add_child(v)
	var r := ColorRect.new(); r.size = v.size; var m := ShaderMaterial.new(); m.shader = load("res://dev/bake.gdshader"); r.material = m; v.add_child(r); await process_frame
	var sheet := Image.create(1024 * 5, 1024 * 2, false, Image.FORMAT_RGBA8)
	for p in 2:
		var l: Array[Image] = []
		for i in N:
			m.set_shader_parameter("layer", i); m.set_shader_parameter("pass_", p); await grab(v); var im: Image = await grab(v); im.convert(Image.FORMAT_RGBA8)
			if p == 0: sheet.blit_rect(im, Rect2i(0, 0, 1024, 1024), Vector2i(i % 5, i / 5) * 1024)
			im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); l.append(im)
		var t := Texture2DArray.new(); t.create_from_images(l); print("BAKE ", ["color", "normal"][p], " ", ResourceSaver.save(t, "res://tex/%s.res" % ["color", "normal"][p], ResourceSaver.FLAG_COMPRESS), " ", l[0].get_format(), " ", l[0].has_mipmaps())
	r.queue_free(); seed(4); var d := Decals.new(); d.size = v.size; v.add_child(d); await process_frame; await grab(v); var im: Image = await grab(v); im.fix_alpha_edges(); im.save_png(OS.get_environment("SHEET") + "/decals.png"); im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); var dt := ImageTexture.create_from_image(im); print("BAKE decals ", ResourceSaver.save(dt, "res://tex/decals.res", ResourceSaver.FLAG_COMPRESS))
	sheet.convert(Image.FORMAT_RGB8); sheet.resize(2000, 800, Image.INTERPOLATE_LANCZOS); sheet.save_png(OS.get_environment("SHEET") + "/sheet.png"); quit()
