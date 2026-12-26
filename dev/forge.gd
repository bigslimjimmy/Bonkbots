extends SceneTree
## Dev only: bakes every robot part and weapon into models/*.res, and the stencil atlas into tex/stencil.res.
## godot --headless --path . --script dev/forge.gd -- [name filter]     (the atlas needs a GPU: add --atlas)
var Bots: GDScript; var Guns: GDScript; var Smith: GDScript # loaded late, once the game's own singletons exist
var only := ""; var busy := false; var n := 0
func _process(_d: float) -> bool: n += 1; return n > 3 and not busy # a script error must not leave the engine idling
func _initialize() -> void: go.call_deferred()
func go() -> void:
	Bots = load("res://dev/forge_bots.gd"); Guns = load("res://dev/forge_guns.gd"); Smith = load("res://dev/smith.gd")
	for a in OS.get_cmdline_user_args(): if not a.begins_with("--"): only = a
	if "--atlas" in OS.get_cmdline_user_args(): busy = true; atlas.call_deferred(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://models"))
	for body: String in Bots.ST:
		put("%s_torso" % body, func(): return Bots.torso(body))
		for limb: String in ["armu", "arml", "legu", "legl", "foot"]:
			if want("%s_%s" % [body, limb]): var b = Callable(Bots, limb).call(body); put("%s_%s_r" % [body, limb], func(): return b); put("%s_%s_l" % [body, limb], func(): return b.mirrored())
	put("pouch", func(): var b = Smith.new(); Bots.pouch(b, 1.10); return b)
	for h: String in ["sensor", "louver", "tinker", "visor", "garden", "mirror"]:
		if not want("head_" + h): continue
		var e: Array = Bots.head(h); put("head_" + h, func(): return e[0]); if e[1]: ResourceSaver.save(e[1].done(), "res://models/head_%s_glass.res" % h, ResourceSaver.FLAG_COMPRESS)
	for g in 2: put("sleeve_" + ["l", "r"][g], func(): return Bots.sleeve(g == 0))
	for g: String in Guns.LIST: put("gun_" + g, func(): return Guns.make(g))
	quit()
func want(n: String) -> bool: return only == "" or n.contains(only)
func put(n: String, f: Callable) -> void:
	if not want(n): return
	var t := Time.get_ticks_msec(); var b = f.call(); var k: int = b.v.size() / 3; var m: ArrayMesh = b.finish(0.05 if n.begins_with("gun") or n.begins_with("sleeve") else 0.085, 0.05 if n.begins_with("gun") else 0.09); ResourceSaver.save(m, "res://models/%s.res" % n, ResourceSaver.FLAG_COMPRESS); print("FORGE %-18s %6d tris, %6d split, %d ms" % [n, k, m.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])

class Sheet extends Control:
	var T: Array; var f := FontFile.new() # kept: a font freed before the frame is drawn leaves white boxes
	func _draw() -> void:
		f.load_dynamic_font("res://fonts/Selawik-Bold.ttf")
		for i in T.size():
			var o := Vector2(i / 16 * 512, i % 16 * 64); var s: String = T[i]
			if s.begins_with("|"):
				var x := o.x + 60.0
				for q in 40:
					var w: float = [4, 7, 3, 10][(q * 7 + q / 3) % 4]
					if q % 2 == 0: draw_rect(Rect2(x, o.y + 8, w, 48), Color.WHITE)
					x += w
			elif s.begins_with("/"):
				for q in 11: var x := o.x + q * 46.0; draw_colored_polygon(PackedVector2Array([Vector2(x, o.y + 58), Vector2(x + 23, o.y + 58), Vector2(x + 46, o.y + 6), Vector2(x + 23, o.y + 6)]), Color.WHITE)
			else:
				var fs := mini(46, int(46.0 * 486.0 / maxf(486.0, f.get_string_size(s, 0, -1, 46).x))); draw_string(f, o + Vector2(256 - f.get_string_size(s, 0, -1, fs).x / 2, 32 + fs * 0.36), s, 0, -1, fs)
func atlas() -> void:
	var sv := SubViewport.new(); sv.size = Vector2i(1024, 1024); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv); var bg := ColorRect.new(); bg.color = Color.BLACK; bg.size = Vector2(1024, 1024); sv.add_child(bg); var sh := Sheet.new(); sh.T = Smith.TEXT; sv.add_child(sh)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_R8); im.generate_mipmaps(); ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/stencil.res", ResourceSaver.FLAG_COMPRESS); im.save_png(OS.get_environment("SHEET") + "/stencil.png"); quit()
