extends SceneTree
## Dev only: looks for slits in the floor. Everything solid is painted grey in front of pink nothing, the camera looks down from where robots stand,
## and pink that is only a few pixels wide with floor on both sides is a slit. map=13 out=DIR [n=40]
const PAINT := """shader_type spatial; render_mode unshaded, cull_back; varying vec3 p; varying vec3 n; void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() { vec3 q = vec3(step(0.9, n.y) * 0.4, fract(p.y / 16.0), 0.0); ALBEDO = mix(q / 12.92, pow((q + 0.055) / 1.055, vec3(2.4)), step(0.04045, q)); }"""
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "13", out = ".", n = "40", seed = "7"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); A.process_mode = Node.PROCESS_MODE_DISABLED
	for x: Node in root.find_children("*", "CanvasLayer", true, false): x.visible = false
	var sh := Shader.new(); sh.code = PAINT; var m := ShaderMaterial.new(); m.shader = sh; var real := []; var off := []
	for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D; if not g.visible: continue
		var o: Material = g.material_override; var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
		if o == null and mesh and mesh.get_surface_count(): o = mesh.surface_get_material(0)
		var f: String = o.shader.resource_path.get_file().get_basename() if o is ShaderMaterial and o.shader else ("plain" if o is StandardMaterial3D and o.transparency == 0 else "")
		if f in ["build", "ground", "plain", "pad", "robot"]: real.append([g, g.material_override]); g.material_override = m
		else: off.append(g); g.visible = false
	var envs := []
	for x: Node in A.find_children("*", "WorldEnvironment", true, false): envs.append([x, x.environment]); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(1, 0, 1); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; x.environment = e
	var c := Camera3D.new(); c.near = 0.05; c.far = 1600.0; c.fov = 74.0; root.add_child(c); c.make_current(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.msaa_3d = Viewport.MSAA_DISABLED; root.scaling_3d_scale = 1.0; root.use_occlusion_culling = false
	await physics_frame; await physics_frame
	var P: Array = []; var r := RandomNumberGenerator.new(); r.seed = int(a.seed); for s: Dictionary in A.spawns + A.item_spots: P.append([s.pos, s.up])
	for i in range(P.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t: Array = P[i]; P[i] = P[j]; P[j] = t
	var found := []; var W := root.size.x; var H := root.size.y; var sum := 0; var views := 0
	for e: Array in P.slice(0, int(a.n)):
		var up: Vector3 = e[1]; var eye: Vector3 = e[0] + up * 1.65; var t := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var f0 := up.cross(t)
		for b in 6:
			var f := f0.rotated(up, b * PI / 3 + r.randf()); var tilt := r.randf_range(-0.95, -0.45); f = f * cos(tilt) + up * sin(tilt); c.global_transform = Transform3D(Basis(), eye).looking_at(eye + f, up)
			await process_frame; await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); var d := im.get_data().to_int32_array(); var bg := {}; var pix := []; views += 1
			for i in d.size(): if (d[i] & 255) > 200: bg[i] = true
			for i: int in bg:
				var x := i % W; var y := i / W; if x < 5 or y < 5 or x > W - 6 or y > H - 6: continue
				for s: int in [1, W]: # floor at the same height on both sides?
					var A0 := 0; var A1 := 0
					for k in range(1, 5):
						if A0 == 0 and not bg.has(i - k * s): A0 = d[i - k * s]
						if A1 == 0 and not bg.has(i + k * s): A1 = d[i + k * s]
					if A0 and A1 and (A0 & 255) > 60 and (A1 & 255) > 60 and absi((A0 >> 8 & 255) - (A1 >> 8 & 255)) < 3: pix.append(i); break
			sum += pix.size(); if pix.size() > 12: found.append([pix.size(), eye, f, up, pix])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); print("LEAK %s: %.1f slit pixels a view, %d of %d views" % [A.cfg.id, float(sum) / views, found.size(), views])
	var O := Image.create(1600, 1500, false, Image.FORMAT_RGB8); for q: Array in real: q[0].material_override = q[1]
	for g: GeometryInstance3D in off: g.visible = true
	for q: Array in envs: q[0].environment = q[1]
	var L := []
	for q: Array in found: if L.size() < 6 and not L.any(func(z: Array) -> bool: return z[1] == q[1]): L.append(q)
	for i in L.size():
		var e: Array = L[i]; c.global_transform = Transform3D(Basis(), e[1]).looking_at(e[1] + e[2], e[3]); for k in 4: await process_frame
		await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); for q: int in e[4]: im.set_pixel(q % W, q / W, Color(1, 0, 1))
		im.resize(796, 497); O.blit_rect(im, Rect2i(0, 0, 796, 497), Vector2i(i % 2 * 800, i / 2 * 500)); print("LEAK picture %d: %d at %s looking %s" % [i, e[0], e[1].snapped(Vector3.ONE * 0.1), e[2].snapped(Vector3.ONE * 0.01)])
	O.save_png("%s/leak_%s.png" % [a.out, A.cfg.id]); quit()
