extends SceneTree
## Turns a photograph of an arena (dev/view.gd) into the menu's view: godot --headless --path . --script dev/backdrop.gd -- in.png tex/menu_view.res
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var im := Image.load_from_file(a[0]); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps()
	var t := PortableCompressedTexture2D.new(); t.keep_compressed_buffer = true; t.create_from_image(im, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.92); print("SAVED ", ResourceSaver.save(t, a[1]), " ", im.get_size()); quit()
