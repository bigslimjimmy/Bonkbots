extends SceneTree
## Dev only: bakes tex/cracks.res, the broken plates of bare rock. SHEET=<preview folder> godot --path . --script dev/cracks.gd
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1024, 1024); v.transparent_bg = true; v.disable_3d = true; root.add_child(v)
	var c := ColorRect.new(); c.size = Vector2(1024, 1024); var m := ShaderMaterial.new(); m.shader = load("res://dev/cracks.gdshader"); c.material = m; v.add_child(c)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
	if OS.has_environment("SHEET"):
		var a := Image.create(2048, 1024, false, Image.FORMAT_RGB8); for y in 1024: for x in 1024: var q := im.get_pixel(x, y); var l := clampf((0.55 + 0.35 * q.g) * (1.0 - 0.85 * q.r) + (q.b - 0.5) * 0.9 - (q.a - 0.5) * 0.9, 0.0, 1.0); a.set_pixel(x, y, Color(l, l, l)); a.set_pixel(x + 1024, y, Color(q.r, q.g, q.b))
		a.save_png(OS.get_environment("SHEET") + "/cracks.png")
	im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); print("CRACKS ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/cracks.res", ResourceSaver.FLAG_COMPRESS)); quit()
