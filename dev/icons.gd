extends SceneTree
## Dev only: the guns in outline for the HUD, from the menu's pictures. godot --headless --path . --script dev/icons.gd -> tex/icon_<kind>.res
func _initialize() -> void:
	for kind: String in ["anthro", "xeno"]:
		var im: Image = (load("res://tex/thumb_%s.res" % kind) as Texture2D).get_image(); im.decompress(); im = im.get_region(Rect2i(0, 680, 800, 400)); im.convert(Image.FORMAT_RGBA8); var o := Image.create(800, 400, false, Image.FORMAT_RGBA8)
		for cell in 8: # every gun by its own light: what is dark on it becomes a line
			var X := cell % 2 * 400; var Y := cell / 2 * 100; var top := 0.05
			for y in 100: for x in 400: var p := im.get_pixel(X + x, Y + y); if p.a > 0.9: top = maxf(top, p.get_luminance())
			for y in 100: for x in 400: var p := im.get_pixel(X + x, Y + y); var l := p.get_luminance() / top; o.set_pixel(X + x, Y + y, Color(1, 1, 1, smoothstep(0.55, 0.95, p.a) * lerpf(0.30, 1.0, smoothstep(0.10, 0.42, l))))
		o.resize(400, 200, Image.INTERPOLATE_LANCZOS); o.generate_mipmaps(); print("SAVED ", kind, " ", ResourceSaver.save(ImageTexture.create_from_image(o), "res://tex/icon_%s.res" % kind)); o.save_png("user://icon_%s.png" % kind)
	quit()
