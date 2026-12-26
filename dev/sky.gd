extends SceneTree
## Dev only: turns HDR sky photographs (Poly Haven, CC0) into tex/sky_*.res: the upper half, sun clipped, BC6H.
## SKIES=<folder> SHEET=<preview folder> godot --headless --path . --script dev/sky.gd -- name=asset_id ...
func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var im := Image.load_from_file("%s/%s/sky.hdr" % [OS.get_environment("SKIES"), a.get_slice("=", 1)]); im.convert(Image.FORMAT_RGBF); var w := im.get_width(); var h := im.get_height(); var best := 0.0; var at := Vector2i.ZERO
		var sm: Image = im.duplicate(); sm.resize(w / 4, h / 4, Image.INTERPOLATE_BILINEAR)
		for y in h / 8: for x in w / 4: var c := sm.get_pixel(x, y); var l := c.r + c.g + c.b; if l > best: best = l; at = Vector2i(x, y)
		var hd := im.get_region(Rect2i(0, 0, w, h / 2)); var d := hd.get_data().to_float32_array(); var avg := 0.0
		for i in range(0, d.size(), 97): avg += minf(d[i], 4.0)
		avg /= d.size() / 97.0; var k := 0.42 / avg
		for i in d.size(): var v := d[i] * k; d[i] = v if v < 2.0 else 2.0 + 1.5 * (1.0 - exp((2.0 - v) * 0.4)) # leave the sun itself to the light
		hd = Image.create_from_data(w, h / 2, false, Image.FORMAT_RGBF, d.to_byte_array())
		var pv: Image = hd.duplicate(); pv.resize(2048, 512, Image.INTERPOLATE_BILINEAR); pv.linear_to_srgb(); pv.convert(Image.FORMAT_RGB8); pv.save_png(OS.get_environment("SHEET") + "/sky_%s.png" % a.get_slice("=", 0))
		hd.generate_mipmaps(); hd.compress(Image.COMPRESS_BPTC); var t := ImageTexture.create_from_image(hd)
		print("SCAN %s sun u=%.4f elevation=%.1f mean=%.2f fmt=%d saved=%d" % [a, (at.x + 0.5) / (w / 4), 90.0 - (at.y + 0.5) / (h / 4) * 180.0, avg, hd.get_format(), ResourceSaver.save(t, "res://tex/sky_%s.res" % a.get_slice("=", 0), ResourceSaver.FLAG_COMPRESS)])
	quit()
