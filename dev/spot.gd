extends SceneTree
## Dev only: one place in an arena, looked at from wherever you like. bash dev/spot.sh OUT.png MAP "x,y,z" "tx,ty,tz" [fov]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "13", out = "spot.png", at = "0,20,40", to = "0,5,0", fov = "60"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1])
	var c := Camera3D.new(); c.far = 1600.0; root.add_child(c); c.make_current(); root.msaa_3d = Viewport.MSAA_4X; root.use_occlusion_culling = false
	var e := str(a.at).split_floats(","); var t := str(a.to).split_floats(","); c.position = Vector3(e[0], e[1], e[2]); c.look_at(Vector3(t[0], t[1], t[2])); c.fov = float(a.fov)
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a.out); print("SPOT ", a.out); quit()
