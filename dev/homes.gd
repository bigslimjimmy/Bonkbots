extends SceneTree
## Dev only: every house, tree and craft of src/homes.gd on its own, in the light of an afternoon. T=200 tool/gs.sh 1280x800 dev/homes.gd out=DIR [only=pavilion,dome] [name=h] [high=0.35] [turn=35] [keep]
const ALL := ["pavilion", "butterfly", "stack", "aframe", "patio", "hall", "glasshouse", "mill", "pine", "oak", "cypress", "bush", "dome", "domes", "pod", "pyramid", "terrace", "temple", "parasol", "fan", "stilt", "stilt2", "stilt3", "snag", "reeds", "fern", "pads", "stalk", "hopper", "ray", "hauler", "crown", "figure"]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {out = ".", only = "", name = "h", high = "0.35", turn = "35"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var only: Array = Array(str(a.only).split(",", false)); if only.is_empty(): only = ALL
	var A: Node3D = load("res://src/arena.gd").new(); A.set_process(false); root.add_child(A); var P: Dictionary = load("res://dev/panels.gd").BASE.merged({sun_up = 34.0, sun_az = 62.0, sky = ["3a74b4", "dfe6ea", "3a6a98", "6a90b0"], vista = {air = {thick = 0.0002, h = 200.0, col = "c4d8e4"}, shade = 120.0, shade_at = Vector3.ZERO}}, true); A.cfg = P; A.kind = "terrain"; A._environment()
	var H: Variant = load("res://src/homes.gd"); var m := ShaderMaterial.new(); m.shader = load("res://shaders/home.gdshader"); load("res://src/arena.gd").textured(m); m.set_shader_parameter("leaves", load("res://tex/leaves.res")); var mats: Array[ShaderMaterial] = [m]; var sheet: Array[Image] = []
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	var b: Variant = load("res://src/parts.gd").Builder.new(); H.box(b, Vector3(0, -0.5, 0), Vector3(400, 1, 400), H.SEDUM, Color(1, 1, 1, 0)); var floor_: ArrayMesh = H.mesh(b); var cam := Camera3D.new(); cam.far = 3000.0; root.add_child(cam); cam.make_current(); cam.fov = 42.0
	if a.has("keep"): # what the game loads instead of making it: models/home/
		DirAccess.make_dir_recursive_absolute("res://models/home"); H.fresh = true
		for what: String in ALL: ResourceSaver.save(H.model(what), "res://models/home/%s.res" % what, ResourceSaver.FLAG_COMPRESS)
		print("HOME kept"); quit(); return
	for what: String in only:
		var t0 := Time.get_ticks_usec(); var me: ArrayMesh = H.model(what); var ms := (Time.get_ticks_usec() - t0) / 1000.0; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = 1; var fly: bool = what in ["hopper", "ray", "hauler", "crown"]; var bb := me.get_aabb(); var R := bb.size.length() * 0.5 if fly else Vector2(maxf(absf(bb.position.x), bb.end.x), maxf(absf(bb.position.z), bb.end.z)).length() * 0.86 + bb.end.y * 0.35
		mm.set_instance_transform(0, Transform3D(Basis(), Vector3(0, 60.0 if fly else 0.0, 0))); mm.set_instance_custom_data(0, Color("c8512c").srgb_to_linear() * Color(1, 1, 1, 0.37)); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; A.add_child(mi); var g := MeshInstance3D.new(); g.mesh = floor_; g.material_override = m; A.add_child(g)
		var v: Dictionary = P.vista; v.homes = [{at = [0, 0], r = R * 1.4, y = 60.0 if fly else 0.0}]; load("res://src/archon.gd").air(A, v, mats, [], [[mm, Transform3D()], [floor_, Transform3D()]])
		var mid := Vector3(0, 60.0 if fly else maxf(bb.end.y, 1.0) * 0.42, 0); var e := deg_to_rad(float(a.turn)); var d := R / tan(deg_to_rad(21.0)) * 0.95; cam.global_transform = Transform3D(Basis(), mid + Vector3(sin(e), float(a.high), cos(e)).normalized() * d).looking_at(mid, Vector3.UP)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if only.size() < 3: im.save_png("%s/%s_%s.png" % [a.out, a.name, what])
		im.resize(640, 400, Image.INTERPOLATE_LANCZOS); sheet.append(im); print("HOME %s: %d tris, %.0f ms" % [what, me.surface_get_array_len(0) / 3, ms]); mi.free(); g.free()
		for vp: Node in A.get_children(): if vp is SubViewport: vp.queue_free()
	var C := 3; var k := 0
	while k * 12 < sheet.size():
		var n := mini(12, sheet.size() - k * 12); var o := Image.create(640 * C, 400 * ((n + C - 1) / C), false, Image.FORMAT_RGB8); for i in n: o.blit_rect(sheet[k * 12 + i], Rect2i(0, 0, 640, 400), Vector2i(i % C * 640, i / C * 400))
		o.save_png("%s/%s_sheet%d.png" % [a.out, a.name, k]); k += 1
	quit()
