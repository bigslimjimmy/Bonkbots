extends SceneTree
## Dev only: renders smoke, dust, fire and muzzle flames into tex/blast.res (6 x 6, one life), tex/smoke.res (4 x 4: twelve puffs, four fans of dust)
## and tex/flame.res (4 x 2: from the side, from the front). Needs a GPU: tool/gs.sh 512x512 dev/burst.gd [-- picture folder]
const T := 256
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var v := SubViewport.new(); v.size = Vector2i(T, T); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var r := ColorRect.new(); r.size = v.size; var m := ShaderMaterial.new(); m.shader = load("res://dev/burst.gdshader"); r.material = m; v.add_child(r); await process_frame
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	for e: Array in [["blast", 6, 6], ["smoke", 4, 4], ["flame", 4, 2]]:
		var im := Image.create(T * e[1], T * e[2], false, Image.FORMAT_RGBA8)
		for i in e[1] * e[2]:
			var n: int = e[1] * e[2]; m.set_shader_parameter("what", 0 if e[0] == "blast" else (3 if e[0] == "flame" else (1 if i < 12 else 2))); m.set_shader_parameter("age", i / float(n - 1)); m.set_shader_parameter("seed", 1.0 if e[0] == "blast" else float(i))
			for k in 3: await process_frame
			await RenderingServer.frame_post_draw; var t := v.get_texture().get_image(); t.convert(Image.FORMAT_RGBA8); im.blit_rect(t, Rect2i(0, 0, T, T), Vector2i(i % int(e[1]), i / int(e[1])) * T)
		if out != "": im.save_png("%s/%s.png" % [out, e[0]])
		im.generate_mipmaps(); im.compress(Image.COMPRESS_BPTC); print("BURST ", e[0], " ", ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/%s.res" % e[0], ResourceSaver.FLAG_COMPRESS), " ", im.get_format())
	quit()
