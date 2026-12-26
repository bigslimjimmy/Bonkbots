extends SceneTree
func _initialize() -> void: # args: out cols files...
	var a := OS.get_cmdline_user_args(); var c := int(a[1]); var f := a.slice(2); var w := 800; var h := 500; var o := Image.create(w * c, h * int(ceilf(f.size() / float(c))), false, Image.FORMAT_RGB8)
	for i in f.size(): var im := Image.load_from_file(f[i]); im.convert(Image.FORMAT_RGB8); im.resize(w, h, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i % c * w, i / c * h))
	o.save_png(a[0]); quit()
