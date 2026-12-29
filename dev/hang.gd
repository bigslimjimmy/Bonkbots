extends SceneTree
## Dev only: corners of solid blocks that stick out over falling ground. map=5 out=FILE.png [n=12]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "5", out = "hang.png", n = "12", least = "0.12"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var F: GDScript = load("res://src/footing.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); var M: Dictionary = D.MAPS[int(a.map) - 1].duplicate(true); if a.has("bare"): M.bank = 0.0
	A.setup(M)
	for x: Node in root.find_children("*", "CanvasLayer", true, false): x.visible = false
	var L := []; var seen := {}
	for e: Array in A._feet:
		if not e[0] is BoxShape3D: continue
		var h: Vector3 = e[0].size * 0.5; var up: Vector3 = F.under(A, (e[1] as Transform3D).origin)[1]; var ds := []; var ps := []
		if h.x < 0.2 and h.z < 0.2: continue
		for q in 8: var p: Vector3 = (e[1] as Transform3D) * (h * Vector3(1 if q & 1 else -1, 1 if q & 2 else -1, 1 if q & 4 else -1)); var g: Array = F.under(A, p); ds.append((p - (g[0] as Vector3)).dot(g[1])); ps.append(p)
		var o := range(8); o.sort_custom(func(x, y): return ps[x].dot(up) < ps[y].dot(up)) # the four lowest corners
		var lo := INF; var hi := -INF; var at := Vector3.ZERO
		for k in 4: lo = minf(lo, ds[o[k]]); if ds[o[k]] > hi: hi = ds[o[k]]; at = ps[o[k]]
		if lo > 0.02 or hi < float(a.least): continue
		L.append([hi, at, e[1].origin, up, e[0].size])
	L.sort_custom(func(x, y): return x[0] > y[0]); print("HANG %s: %d corners" % [A.cfg.id, L.size()])
	var c := Camera3D.new(); c.near = 0.05; c.far = 1600.0; c.fov = 60.0; root.add_child(c); c.make_current(); for k in 3: await physics_frame
	var n := mini(int(a.n), L.size()); var O := Image.create(1920, 400 * maxi(1, ceili(n / 3.0)), false, Image.FORMAT_RGB8)
	for k in n:
		var e: Array = L[k]; var up: Vector3 = e[3]; var out: Vector3 = (e[1] as Vector3) - (e[2] as Vector3); out = (out - up * out.dot(up)).normalized(); var side := out.rotated(up, 0.5)
		var eye: Vector3 = (e[1] as Vector3) + side * 5.0 + up * 1.2; var g: Array = F.under(A, eye); if (eye - (g[0] as Vector3)).dot(g[1]) < 0.8: eye = (g[0] as Vector3) + (g[1] as Vector3) * 1.0
		print("  %d: %.2f m, block %s" % [k + 1, e[0], e[4]]); c.global_transform = Transform3D(Basis(), eye).looking_at(e[1], up); for q in 6: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(636, 397); O.blit_rect(im, Rect2i(0, 0, 636, 397), Vector2i(k % 3 * 640, k / 3 * 400))
	O.save_png(a.out); quit()
