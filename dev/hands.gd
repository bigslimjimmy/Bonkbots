extends SceneTree
## Dev only: the pilot's hands on a grey sweep.  SHEET=<folder> tool/gs.sh 1280x960 dev/hands.gd      WHAT=arm,hold,mag  GUNS=rifle,...  BODY=infantry
var w: Node3D; var c: Camera3D; var n := 0; var busy := true; var files := []
func _initialize() -> void: go.call_deferred()
func _process(_d: float) -> bool: n += 1; return n > 2400 or not busy
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func shot(k: String) -> void:
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw; var f := env("SHEET", ".") + "/" + k + ".png"; root.get_texture().get_image().save_png(f); files.append(f)
func go() -> void:
	w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("7b7d7f"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-48, -35, 0); s.light_energy = 2.0; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 6.0; w.add_child(s)
	c = Camera3D.new(); c.fov = 26; c.near = 0.02; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X
	var M: GDScript = load("res://src/models.gd"); var A: GDScript = load("res://src/arm.gd"); var D: GDScript = load("res://src/defs.gd"); var body := env("BODY", "infantry"); var what := env("WHAT", "arm").split(",")
	if "arm" in what:
		for q in 2:
			var arms := []
			for i in 3:
				var a: Skeleton3D = A.new(i == 2); w.add_child(a); a.wear(body, Color("e6e3da"), Color("33363a"), Color("4aa3ff")); a.want = [A.open_hand(), A.fist(), A.open_hand()][i]
				a.place(Transform3D(Basis(Vector3.UP, [0.0, PI * 0.5][q] - PI / 2) * Basis(), Vector3(-0.24 + i * 0.24, 0, 0)), Vector3(-0.24 + i * 0.24, 0.55, 0.05), Vector3(0, 0, 1), 0.0); arms.append(a); a.mesh.material_override = M_flat(M, a)
			c.position = Vector3(0, 0.12, 1.15); c.look_at(Vector3(0, 0.06, 0)); await shot("arm%d" % q)
			for a: Node in arms: a.queue_free()
	if "hold" in what or "mag" in what:
		var H: GDScript = load("res://src/holds.gd")
		for id: String in env("GUNS", "rifle").split(","):
			var g := MeshInstance3D.new(); g.mesh = M.gun(id); w.add_child(g); M.skin(g, D.SKINS.factory); var arms := []
			for i in 2:
				var a: Skeleton3D = A.new(i == 1); w.add_child(a); a.wear(body, Color("e6e3da"), Color("33363a"), Color("4aa3ff")); var h: Dictionary = H.R[id] if i == 0 else (H.M[id] if "mag" in what else H.L[id])
				a.want = {f = PackedFloat32Array(h.f), t = h.t, tb = h.tb}; a.place(Transform3D(Basis(h.q as Quaternion), h.o), Vector3(0.10 if i == 0 else -0.24, -0.16, 0.42), Vector3(0.3 if i == 0 else -0.3, -1, 0), 0.0); arms.append(a); a.mesh.material_override = M_flat(M, a)
			var k := 0
			for v: Array in [[Vector3(-0.55, 0.22, 0.45), Vector3(0, -0.02, -0.05)], [Vector3(-0.75, 0.0, -0.05), Vector3(0, -0.03, -0.05)], [Vector3(0.62, 0.08, -0.45), Vector3(0, -0.03, -0.05)], [Vector3(-0.15, -0.75, 0.1), Vector3(0, -0.03, -0.05)]]:
				c.position = v[0] * 1.15; c.look_at(v[1]); c.fov = 38; await shot("%s_%d" % [id, k]); k += 1
			g.queue_free(); for a: Node in arms: a.queue_free()
	var col := int(env("COLS", "2")); var W := 900; var Hh := 675; var o := Image.create(W * col, Hh * int(ceilf(files.size() / float(col))), false, Image.FORMAT_RGB8)
	for i in files.size(): var im := Image.load_from_file(files[i]); im.convert(Image.FORMAT_RGB8); im.resize(W, Hh, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, W, Hh), Vector2i(i % col * W, i / col * Hh))
	o.save_png(env("SHEET", ".") + "/" + env("NAME", "sheet") + ".png"); busy = false
func M_flat(_M: GDScript, a: Skeleton3D) -> Material: # the first-person shader squeezes depth and bends things near the lens; not here
	var P: GDScript = load("res://src/parts.gd"); return P.material("mech") if a else null
