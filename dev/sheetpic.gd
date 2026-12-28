extends SceneTree
## Dev only: saves a packed texture as a picture: tex=leaves out=/abs/file.png
func _initialize() -> void:
	var a := {tex = "leaves", out = "sheet.png"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1]
	var t: Resource = load("res://tex/%s.res" % a.tex); var im: Image = t.get_image(); if im.is_compressed(): im.decompress()
	im.clear_mipmaps(); im.convert(Image.FORMAT_RGBA8); var o := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8); o.fill(Color(0.4, 0.2, 0.4)); o.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO); o.resize(1024, 1024 * im.get_height() / im.get_width()); o.save_png(a.out); quit()
