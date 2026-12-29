extends SceneTree
## Dev only: photographs where things meet the ground, as a robot sees them. map=6 out=FILE.png [n=12] [seed=1] [only=3,7] [fov=60] [down=0.7]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", out = "feet.png", n = "12", seed = "1", only = "", fov = "60", down = "0.7"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); var M: Dictionary = D.MAPS[int(a.map) - 1].duplicate(true); if a.has("bare"): M.bank = 0.0
	A.setup(M)
	for x: Node in root.find_children("*", "CanvasLayer", true, false): x.visible = false
	var c := Camera3D.new(); c.near = 0.05; c.far = 1600.0; c.fov = float(a.fov); root.add_child(c); c.make_current()
	for k in 3: await physics_frame
	var r := RandomNumberGenerator.new(); r.seed = int(a.seed); var S := []; var space := A.get_world_3d().direct_space_state
	for t: Array in A._taken: if float(t[1]) > 1.4 and float(t[1]) < 9.0: S.append(t)
	if S.is_empty(): for q: Dictionary in A.item_spots + A.spawns: S.append([q.pos, 1.0])
	var n := int(a.n); var only: PackedStringArray = str(a.only).split(",", false); var O := Image.create(1920, 400 * ceili((only.size() if only.size() else n) / 3.0), false, Image.FORMAT_RGB8); var k := 0; var tries := 0; var put := 0
	while k < n and tries < 400:
		tries += 1; var t: Array = S[r.randi() % S.size()]; var up := Vector3.UP
		if A.kind == "belt": var b: Dictionary = A.bodies[0]; for q: Dictionary in A.bodies: b = q if (t[0] as Vector3).distance_to(q.c) - q.r < (t[0] as Vector3).distance_to(b.c) - b.r else b; up = ((t[0] as Vector3) - b.c).normalized()
		elif A.kind == "cyl": up = -Vector3(t[0].x, t[0].y, 0).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized().rotated(up, r.randf() * TAU); var d: float = float(t[1]) + r.randf_range(2.5, 4.5)
		var from: Vector3 = t[0] + side * d; var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + up * 6.0, from - up * 6.0, 1)); if h.is_empty(): continue
		var eye: Vector3 = h.position + up * 1.5; var at: Vector3 = t[0] + up * float(a.down); var g := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, 1)); if not g.is_empty() and eye.distance_to(g.position) < 1.6: continue
		if only.size() and not str(k + 1) in only: k += 1; continue
		c.global_transform = Transform3D(Basis(), eye).looking_at(at, up); var w := at - eye; print("FOOT %d  %.1f,%.1f,%.1f,%.0f,%.0f" % [k + 1, eye.x, eye.y, eye.z, rad_to_deg(atan2(w.x, w.z)), rad_to_deg(asin(w.normalized().y))]); for q in 6: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(636, 397); O.blit_rect(im, Rect2i(0, 0, 636, 397), Vector2i(put % 3 * 640, put / 3 * 400)); k += 1; put += 1
	O.save_png(a.out); quit()
