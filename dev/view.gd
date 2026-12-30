extends SceneTree
## Dev only: photographs an arena from fixed points and prints what each picture costs.
## T=100 tool/gs.sh 1280x800 dev/view.gd map=6 out=DIR name=v [cams="x,y,z,bearing,pitch[,fov];..."] [grid=2]   y is metres above the ground, bearing 0 looks along +z, 90 along +x
const SHOTS := {
	2: "8,2.2,-104,8,2;-34,3,40,60,2;40,3,-30,-50,4;-6,2,96,200,3;30,12,60,215,-6;-52,2,-52,60,0;60,2,20,-80,2;0,40,0,20,-22",
	3: "0,2,0,0,5;40,2,40,60,5;-30,2,-60,120,5;20,2,80,200,5", 4: "0,2,0,0,5;60,2,40,120,3;-60,2,-40,45,3;40,2,-80,300,3",
	6: "14,2.2,-104,12,1;44,2.2,-8,-14,2;36,3,30,-95,3;60,2,10,60,3;-44,2.0,52,150,1;4,2.5,96,195,4;6,2.4,-46,10,-3;100,3,-20,-60,-6"}
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", out = ".", name = "v", grid = "2"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); var m := int(a.map); var t0 := Time.get_ticks_msec(); A.setup(D.MAPS[m - 1])
	print("VIEW built %s in %d ms, print %d" % [A.cfg.id, Time.get_ticks_msec() - t0, A.fingerprint()]); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	if a.has("noao"): for n in A.get_children(): if n is WorldEnvironment: n.environment.ssao_enabled = false
	var c := Camera3D.new(); c.far = 1600.0; root.add_child(c); c.make_current(); var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var i := 0; var files := []; var sum := 0.0
	for s: String in str(a.get("cams", SHOTS.get(m, "0,2,0,0,0"))).split(";"):
		var q := s.split_floats(","); var at := Vector3(q[0], q[1], q[2]); var up := Vector3.UP
		if a.has("abs"): pass # y as it is
		elif A.kind in ["terrain", "isles"]: at.y += maxf(0.0, A.height(at.x, at.z))
		elif A.kind == "cyl": at = A._cyl(q[0] / float(A.cfg.radius), q[2]); up = -Vector3(at.x, at.y, 0).normalized(); at += up * q[1]
		elif A.kind == "stack": pass # y is the height above the street
		elif A.spawns.size(): var sp: Dictionary = A.spawns[(i * 7) % A.spawns.size()]; up = sp.up; at = sp.pos + up * 2.0
		var b := deg_to_rad(q[3]); var e := deg_to_rad(q[4]); var f: Vector3 = Vector3(sin(b) * cos(e), sin(e), cos(b) * cos(e)) if up == Vector3.UP else Arena_frame(up, b, e)
		c.fov = q[5] if q.size() > 5 else 74.0; c.global_transform = Transform3D(Basis(), at).looking_at(at + f, up); var g := 0.0
		for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
		for k in 14: await process_frame
		for k in 30: await process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 30.0
		await RenderingServer.frame_post_draw; var fn := "%s/%s_%02d.png" % [a.out, a.name, i]; root.get_texture().get_image().save_png(fn); files.append(fn); sum += g
		print("VIEW %s_%02d gpu %.1f ms  draws %d  tris %dk" % [a.name, i, g, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); i += 1
	var n := int(a.grid); var o := Image.create(800 * n, 500 * int(ceilf(i / float(n))), false, Image.FORMAT_RGB8)
	for k in i: var im := Image.load_from_file(files[k]); im.convert(Image.FORMAT_RGB8); im.resize(800, 500, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, 800, 500), Vector2i(k % n * 800, k / n * 500))
	o.save_png("%s/%s_sheet.png" % [a.out, a.name]); print("VIEW mean gpu %.1f ms" % (sum / i)); quit()
func Arena_frame(up: Vector3, b: float, e: float) -> Vector3:
	var r := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var f := up.cross(r).rotated(up, b); return f * cos(e) + up * sin(e)
