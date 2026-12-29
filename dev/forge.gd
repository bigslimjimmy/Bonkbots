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
			for limb: String in M.LIMBS + ["armb"] + (["meta"] if kind == "xeno" else ["pad"]):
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
	var Hand: GDScript = load("res://dev/forge_melee.gd"); for e: Array in Hand.BAKE: both(Hand, "SM_Weapon_" + e[0], e[1], e[2], e[3])
	var Pods: GDScript = load("res://dev/forge_pods.gd"); for e: Array in [["SM_Crate_Anthro", "pod_anthro", 15000, 0.22, 0.45], ["SM_Crate_Anthro_Chute", "pod_anthro_chute", 6000, 0.07, 0.45], ["SM_Crate_Xeno", "pod_xeno", 17000, 0.22, 0.45], ["SM_Crate_Xeno_Cells", "pod_xeno_cells_soft", 0, 0.0, 0.0]]: crate(Pods, e)
	if want("SM_Crate_Mound"): mound()
	quit()
func want(n: String) -> bool: return only == "" or n.contains(only)
func put(n: String, f: Callable, most := 0) -> void: # most: about how many triangles to keep
	if not want(n): return
	var t := Time.get_ticks_msec(); var b = f.call(); var k: int = b.v.size() / 3; var m: ArrayMesh = (thin(b.finish(0.05, 0.05), most) if most else b.finish(0.05, 0.05)) if n.begins_with("SM_") else (b.bake(0.09, 0.17, 0.05) if n.contains("Proto") or n.contains("Xeno") and not n.contains("Heavy") else b.bake())
	ResourceSaver.save(m, "res://models/%s.res" % n, ResourceSaver.FLAG_COMPRESS); print("FORGE %-28s %6d made, %6d kept, %d ms" % [n, k, m.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])

## A weapon for both hands, or one of its lit parts. flip: its cutting side has to lead the blow. most 0: as it is.
func both(Hand: GDScript, n_: String, id: String, most: int, flip: bool) -> void:
	if not want(n_): return
	var t := Time.get_ticks_msec(); var b = Hand.make(id); var made: int = b.v.size() / 3
	if flip: for i in b.v.size(): var p: Vector3 = b.v[i]; b.v[i] = Vector3(-p.x, -p.y, p.z); p = b.n[i]; b.n[i] = Vector3(-p.x, -p.y, p.z)
	var solid := not id.contains("_"); var m: ArrayMesh = b.finish(0.085, 0.10) if solid else b.done(); var st := SurfaceTool.new(); st.create_from(m, 0); st.deindex(); st.index(); m = st.commit(); if most: m = thin(m, most)
	ResourceSaver.save(m, "res://models/%s.res" % n_, ResourceSaver.FLAG_COMPRESS); print("FORGE %-28s %6d made, %6d kept, %d ms" % [n_, made, m.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - t])

func crate(Pods: GDScript, e: Array) -> void: # [name, id, triangles to keep, how far and how strongly corners are darkened]
	if not want(e[0]): return
	var b = Pods.make(e[1]); var m: ArrayMesh = b.finish(e[3], e[4]) if e[3] else b.done(); var st := SurfaceTool.new(); st.create_from(m, 0); st.deindex(); st.index(); m = st.commit(); if e[2]: m = thin(m, e[2])
	ResourceSaver.save(m, "res://models/%s.res" % e[0], ResourceSaver.FLAG_COMPRESS); print("FORGE %-28s %6d made, %6d kept" % [e[0], b.v.size() / 3, m.surface_get_array_index_len(0) / 3])
## Earth thrown up in a ring round a crate, for the arena's own ground to be put on, higher on the side it slid toward, with clods.
func mound() -> void:
	var n := 72; var rr := []; var hh := []; for i in 16: var q := i / 15.0; rr.append(0.50 + 2.2 * pow(q, 1.35)); hh.append(exp(-pow((float(rr[-1]) - 1.02) / (0.30 if rr[-1] < 1.02 else 0.42), 2.0)) * smoothstep(1.0, 0.86, q))
	var ns := FastNoiseLite.new(); ns.seed = 3; ns.frequency = 1.0; ns.fractal_type = FastNoiseLite.FRACTAL_NONE; var fine := FastNoiseLite.new(); fine.seed = 4; fine.frequency = 5.0; fine.fractal_octaves = 3; var P := []; var C := []; var r0 := 0.62; var toward := Vector3(0.8, 0, 0.5).normalized()
	for i in rr.size():
		var row := PackedVector3Array(); var cr := PackedColorArray(); var dark := lerpf(0.70, 1.0, smoothstep(0.9, 2.4, float(rr[i])))
		for k in n: var a := k * TAU / n; var d := Vector3(cos(a), 0, sin(a)); var side := 0.55 + 0.75 * smoothstep(-0.6, 1.0, d.dot(toward)); var p: Vector3 = d * r0 * float(rr[i]) * (1.0 + 0.32 * ns.get_noise_2d(cos(a) * 1.3 + 7.0, sin(a) * 1.3)); var lump := 0.72 + 0.55 * ns.get_noise_3d(p.x * 1.9, 3.0, p.z * 1.9) + 0.16 * fine.get_noise_2d(p.x, p.z); row.append(p + Vector3.UP * (float(hh[i]) * 0.25 * side * lump - (0.05 if i == rr.size() - 1 else 0.0))); cr.append(Color(dark, 1.0, 1.0, 1.0))
		P.append(row); C.append(cr)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for i in rr.size() - 1: for k in n: for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]: st.set_color(C[q[0]][q[1] % n]); st.add_vertex(P[q[0]][q[1] % n])
	var r := RandomNumberGenerator.new(); r.seed = 3; var ico := SphereMesh.new(); ico.radial_segments = 5; ico.rings = 2; ico.radius = 0.5; ico.height = 1.0; var F := ico.get_faces(); st.set_smooth_group(-1)
	for i in 90: # clods
		var a := r.randf() * TAU; var d := Vector3(cos(a), 0, sin(a)); var far := r0 * r.randf_range(0.92, 1.7) + 1.5 * pow(r.randf(), 3.0); var s := (0.03 + 0.11 * pow(r.randf(), 2.6)) * (1.0 - 0.3 * far / 3.0); var B := Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * 6.0).scaled(Vector3(1.0, r.randf_range(0.6, 0.9), r.randf_range(0.7, 1.1)) * s); var at := d * far + Vector3.UP * (0.15 * exp(-pow((far / r0 - 1.02) / 0.42, 2.0)) + s * 0.2)
		for v: Vector3 in F: st.set_color(Color(0.9, 1.0, 1.0, 1.0)); st.add_vertex(B * v + at)
	st.generate_normals(false); st.index(); ResourceSaver.save(st.commit(), "res://models/SM_Crate_Mound.res", ResourceSaver.FLAG_COMPRESS); print("FORGE SM_Crate_Mound")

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
