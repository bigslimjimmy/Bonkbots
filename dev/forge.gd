extends SceneTree
## Dev only: bakes every robot part and weapon into models/*.res, and the stencil atlas into tex/stencil.res.
## godot --headless --path . --script dev/forge.gd -- [name filter]     (the atlas needs a GPU: add --atlas)
var Bots: GDScript; var Guns: GDScript; var Smith: GDScript; var M: GDScript # loaded late, once the game's own singletons exist
var only := ""; var busy := false; var n := 0
func _process(_d: float) -> bool: n += 1; return n > 3 and not busy # a script error must not leave the engine idling
func _initialize() -> void: go.call_deferred()
func go() -> void:
	Bots = load("res://dev/forge_bots.gd"); Guns = load("res://dev/forge_guns.gd"); Smith = load("res://dev/smith.gd"); M = load("res://src/models.gd")
	for a in OS.get_cmdline_user_args(): if not a.begins_with("--"): only = a
	if "--atlas" in OS.get_cmdline_user_args(): busy = true; atlas.call_deferred(); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://models"))
	for kind: String in M.KINDS:
		for set_: String in M.SETS:
			var bot := "SK_Bot_%s%s_" % [kind.capitalize(), set_.capitalize()]
			for what: String in ["torso", "head", "pelvis"] + (["neck"] if kind == "xeno" else []):
				if not want(bot + what): continue
				var e: Array = Bots.part(kind, set_, what); put(bot + what, func(): return e[0]); if e[1]: ResourceSaver.save(e[1].done(), "res://models/%sglass.res" % bot, ResourceSaver.FLAG_COMPRESS)
			for limb: String in M.LIMBS + (["meta"] if kind == "xeno" else ["pad"]):
				for left: bool in [false, true]: put("%s%s_%s" % [bot, limb, "l" if left else "r"], func(): var b = Bots.part(kind, set_, limb, left)[0]; return b.mirrored() if left else b)
	var Arms: GDScript = load("res://dev/forge_arms.gd"); for g: String in Arms.LIST: put("SM_Weapon_" + g.capitalize(), func(): return Arms.make(g))
	for g: String in Guns.LIST: if not g in Arms.LIST: put("SM_Weapon_" + g.capitalize(), func(): return Guns.make(g))
	var Grown: GDScript = load("res://dev/forge_xguns.gd"); for g: String in Grown.LIST: put("SM_Weapon_Xeno_" + g.capitalize(), func(): return Grown.make(g), 15000 if g in ["pistol", "magnum", "machpistol"] else 24000)
	for g: String in Grown.LIST: for s: String in Grown.sights(g): put("SM_Sight_Xeno_%s_%s" % [g.capitalize(), s.capitalize()], func(): return Grown.cast(g, s), 6000)
	var Sights: GDScript = load("res://dev/forge_sights.gd")
	for kind: String in M.KINDS:
		if kind == "anthro": for s: String in Sights.LIST: put("SM_Sight_Anthro_" + s, func(): return Sights.sight(kind, s))
		for g: String in ["stun", "explosive"]: put("SM_Grenade_%s_%s" % [kind.capitalize(), g.capitalize()], func(): return Sights.grenade(kind, g))
	load("res://dev/forge_energy.gd").bake(put)
	quit()
func want(n: String) -> bool: return only == "" or n.contains(only)
func put(n: String, f: Callable, most := 0) -> void: # most: about how many triangles to keep
	if not want(n): return
	var t := Time.get_ticks_msec(); var b = f.call(); var k: int = b.v.size() / 3; var m: ArrayMesh = (thin(b.finish(0.05, 0.05), most) if most else b.finish(0.05, 0.05)) if n.begins_with("SM_") else (b.bake(0.09, 0.17, 0.05) if n.contains("Proto") or n.contains("Xeno") and not n.contains("Heavy") else b.bake())
	ResourceSaver.save(m, "res://models/%s.res" % n, ResourceSaver.FLAG_COMPRESS); print("FORGE %-28s %6d made, %6d kept, %d ms" % [n, k, m.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])

## What is grown has far more triangles than it needs where it is smooth: this keeps about `most` of them.
func thin(m: ArrayMesh, most: int) -> ArrayMesh:
	var A := m.surface_get_arrays(0); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A); im.generate_lods(20.0, 0.0, []); var best: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	for i in im.get_surface_lod_count(0): var I: PackedInt32Array = im.get_surface_lod_indices(0, i); print("   ", I.size() / 3, "  ", im.get_surface_lod_size(0, i)); if best.size() / 3 > most * 1.5 and I.size() / 3 > most * 0.5: best = I
	A[Mesh.ARRAY_INDEX] = best; var a := ArrayMesh.new(); a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); var st := SurfaceTool.new(); st.create_from(a, 0); st.deindex(); st.index(); st.optimize_indices_for_cache(); var o := ImporterMesh.new(); o.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); o.generate_lods(40.0, 25.0, []); return o.get_mesh()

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
	var sv := SubViewport.new(); sv.size = Vector2i(2048, 1024); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(sv); var bg := ColorRect.new(); bg.color = Color.BLACK; bg.size = Vector2(2048, 1024); sv.add_child(bg); var sh := Sheet.new(); sh.T = Smith.TEXT; sv.add_child(sh)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; var im := sv.get_texture().get_image(); im.convert(Image.FORMAT_R8); im.generate_mipmaps(); ResourceSaver.save(ImageTexture.create_from_image(im), "res://tex/stencil.res", ResourceSaver.FLAG_COMPRESS); im.save_png(OS.get_environment("SHEET") + "/stencil.png"); quit()
