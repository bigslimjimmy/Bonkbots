extends SceneTree
## Dev only: packs photo-scanned materials (Poly Haven, CC0) into tex/color.res and tex/normal.res.
## SCANS=<folder of downloads> SHEET=<folder for the preview> gamescope --backend headless -- godot --path . --script dev/scan.gd
## Each entry: id, neutral (1 = grey it so the game can paint it), calm (0-1, less contrast), wanted mean colour, roughness range.
const LAYERS := [
	["green_metal_rust", 1.0, 0.0, "b4b4b4", [0.25, 0.95]], ["rusty_metal_04", 0.0, 0.0, "", [0.35, 1.0]], ["large_sandstone_blocks_01", 0.75, 0.0, "a8a296", [0.0, 1.0]], ["", 0.0, 0.0, "", []],
	["rock_face_03", 0.8, 0.0, "9c948a", [0.0, 1.0]], ["forrest_ground_01", 0.45, 0.0, "76804e", [0.2, 1.0]], ["brown_mud_rocks_01", 0.7, 0.0, "8a8078", [0.0, 1.0]], ["metal_plate", 0.85, 0.0, "9a9894", [0.1, 0.9]], ["snow_02", 0.8, 0.72, "dfe4ea", [0.0, 1.0]],
	["concrete_wall_008", 0.35, 0.0, "a8a498", [0.0, 1.0]], ["rocky_trail", 0.0, 0.0, "", [0.0, 1.0]], ["cliff_side", 0.0, 0.0, "", [0.0, 1.0]], ["rustic_stone_wall_02", 0.0, 0.0, "", [0.0, 1.0]], ["bark_brown_02", 0.3, 0.0, "8a7a66", [0.0, 1.0]],
	["hangar_concrete_floor", 0.6, 0.0, "807c76", [0.0, 0.85]], ["worn_corrugated_iron", 0.6, 0.0, "a0a09c", [0.0, 1.0]], ["metal_plate_02", 0.6, 0.0, "8c8a86", [0.0, 1.0]], ["dry_ground_rocks", 0.2, 0.0, "a8825e", [0.0, 1.0]], ["concrete_wall_006", 0.5, 0.0, "8c8680", [0.0, 1.0]]]

func _initialize() -> void: go.call_deferred()
func grab(v: SubViewport) -> Image:
	v.render_target_update_mode = SubViewport.UPDATE_ONCE; await process_frame; await RenderingServer.frame_post_draw; await process_frame
	return v.get_texture().get_image()
static func mean(im: Image) -> Color:
	var q: Image = im.duplicate(); q.resize(1, 1, Image.INTERPOLATE_TRILINEAR); q.resize(1, 1); return q.get_pixel(0, 0)
func go() -> void:
	var src := OS.get_environment("SCANS"); var v := SubViewport.new(); v.size = Vector2i(1024, 1024); v.transparent_bg = true; v.disable_3d = true; root.add_child(v)
	var r := ColorRect.new(); r.size = v.size; var scan := ShaderMaterial.new(); scan.shader = load("res://dev/scan.gdshader"); var made := ShaderMaterial.new(); made.shader = load("res://dev/bake.gdshader"); r.material = scan; v.add_child(r); await process_frame
	var out := [[] as Array[Image], [] as Array[Image]]; var sheet := Image.create(1024 * 7, 1024 * 3, false, Image.FORMAT_RGBA8)
	for i in LAYERS.size():
		var e: Array = LAYERS[i]; var m := scan if e[0] != "" else made; r.material = m
		if e[0] == "": made.set_shader_parameter("layer", i) # the alien scales are drawn, not photographed
		else:
			var tx := {}; for k: String in ["Diffuse", "nor_gl", "arm", "Displacement"]: tx[k] = Image.load_from_file("%s/%s/%s.jpg" % [src, e[0], k])
			var c := mean(tx.Diffuse); var h: Image = tx.Displacement; h.convert(Image.FORMAT_L8); var lo := 1.0; var hi := 0.0; var hs: Image = h.duplicate(); hs.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			for q in 4096: var z := hs.get_pixel(q % 64, q / 64).r; lo = minf(lo, z); hi = maxf(hi, z)
			for k: Array in [["diff", "Diffuse"], ["nor", "nor_gl"], ["arm", "arm"], ["disp", "Displacement"]]: scan.set_shader_parameter(k[0], ImageTexture.create_from_image(tx[k[1]]))
			scan.set_shader_parameter("mean_", Vector3(c.r, c.g, c.b)); var w := Color(e[3]) if e[3] != "" else c; scan.set_shader_parameter("want", Vector3(w.r, w.g, w.b)); scan.set_shader_parameter("neutral", e[1]); scan.set_shader_parameter("calm", e[2]); scan.set_shader_parameter("span", Vector2(lo, hi)); scan.set_shader_parameter("rough", Vector2(e[4][0], e[4][1]))
			print("%d %s mean %s height %.2f-%.2f rough %.2f metal %.2f" % [i, e[0], c.to_html(false), lo, hi, mean(tx.arm).g, mean(tx.arm).b])
		for p in 2:
			m.set_shader_parameter("pass_", p); await grab(v); var im: Image = await grab(v); im.convert(Image.FORMAT_RGBA8)
			if p == 0: sheet.blit_rect(im, Rect2i(0, 0, 1024, 1024), Vector2i(i % 7, i / 7) * 1024)
			im.generate_mipmaps(p == 1); im.compress(Image.COMPRESS_BPTC); out[p].append(im)
	for p in 2:
		var l: Array[Image] = []; l.assign(out[p]); var t := Texture2DArray.new(); t.create_from_images(l); var n: String = ["color", "normal"][p]; print("SCAN ", n, " ", ResourceSaver.save(t, "res://tex/%s.res" % n, ResourceSaver.FLAG_COMPRESS))
	sheet.convert(Image.FORMAT_RGB8); sheet.resize(2100, 900, Image.INTERPOLATE_LANCZOS); sheet.save_png(OS.get_environment("SHEET") + "/scan.png"); quit()
