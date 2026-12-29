extends SceneTree
## Dev only: looks for open undersides. Paints the back of every solid surface red, looks round from many places a robot can stand, and saves the worst views.
## A sheet with a second skin facing the other way is no hole: front faces win by a hair.
## map=6 out=DIR [n=120] [at="x,y,z;..." more places]
const PAINT := "shader_type spatial; render_mode unshaded, cull_disabled; instance uniform vec3 id = vec3(0.0); uniform float who = 0.0; varying vec3 w; void vertex() { w = mat3(MODEL_MATRIX) * NORMAL; } void fragment() { if (!FRONT_FACING && (abs(UV.x - 26.0) < 0.5 || COLOR.a > 0.2 && COLOR.a < 0.9 && UV.x < 0.5)) discard; DEPTH = FRAGCOORD.z * (FRONT_FACING ? 1.004 : 1.0); float s = 0.35 + 0.35 * normalize(w).y + 0.15 * normalize(w).x; vec3 q = id; q = mix(q / 12.92, pow((q + 0.055) / 1.055, vec3(2.4)), step(0.04045, q)); ALBEDO = who > 0.5 ? (FRONT_FACING ? vec3(0.0) : q) : (FRONT_FACING ? vec3(s * 0.5, s * 0.8, s) : vec3(1.0, 0.0, 0.0)); }"
var A: Node3D
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", out = ".", n = "120", top = "8", name = "h"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); A = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); A.set_process(false)
	var sh := Shader.new(); sh.code = PAINT; var m := ShaderMaterial.new(); m.shader = sh; var skip := 0; var names := {}; var ids := [null]; var totals := {}
	for k: String in A._cache: for q: String in ["base", "det", "lod"]: if A._cache[k].get(q): names[A._cache[k][q]] = k + "." + q
	for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D; var o: Material = g.material_override; var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
		if o == null and mesh and mesh.get_surface_count(): o = mesh.surface_get_material(0)
		if o is ShaderMaterial and o.shader and o.shader.resource_path.get_file() in ["build.gdshader", "ground.gdshader"]: g.material_override = m; ids.append("%s %s" % [names.get(mesh, g.name), mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)]); var n := ids.size() - 1; g.set_instance_shader_parameter("id", Vector3((n / 225) % 15 + 1, (n / 15) % 15 + 1, n % 15 + 1) * 17.0 / 255.0)
		else: g.visible = false; skip += 1
	for x: Node in A.find_children("*", "WorldEnvironment", true, false): x.environment.glow_enabled = false; x.environment.fog_enabled = false; x.environment.volumetric_fog_enabled = false; x.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR; x.environment.adjustment_enabled = false; x.environment.tonemap_exposure = 1.0; x.environment.ssao_enabled = false; x.environment.ssr_enabled = false; x.environment.background_mode = Environment.BG_COLOR; x.environment.background_color = Color(0.05, 0.05, 0.05)
	var c := Camera3D.new(); c.far = 900.0; c.fov = 90.0; root.add_child(c); c.make_current(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; await process_frame; await physics_frame
	var P: Array = []
	for s: Dictionary in A.spawns + A.item_spots + A.heavy_spots: P.append([s.pos, s.up])
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in int(a.n):
		var s: Dictionary = A.random_spot(); P.append([s.pos, s.up])
	for s: String in str(a.get("at", "")).split(";", false): var q := s.split_floats(","); P.append([Vector3(q[0], q[1] + (A.height(q[0], q[2]) if A.kind == "terrain" else 0.0), q[2]), Vector3.UP])
	var best := []; var bad := 0; var views := 0; var sp := root.world_3d.direct_space_state; var qs := PhysicsShapeQueryParameters3D.new(); var ball := SphereShape3D.new(); ball.radius = 0.42; qs.shape = ball; var Q := []
	for e: Array in P: # beside it, on whatever is there, if a robot fits
		for k in 3:
			var up: Vector3 = e[1]; var side := up.cross(Vector3(0.3, 0.2, 0.9)).normalized().rotated(up, k * 2.1 + 0.4); var o: Vector3 = e[0] + up * 1.2 + side * 1.9; var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - up * 9.0))
			if hit.is_empty(): continue
			var ok := true; for y: float in [0.75, 1.65]: qs.transform = Transform3D(Basis(), hit.position + up * y); ok = ok and sp.intersect_shape(qs, 1).is_empty()
			if ok: Q.append([hit.position, up]); break
	for e: Array in Q:
		var up: Vector3 = e[1]; var eye: Vector3 = e[0] + up * 1.7; var t := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var f0 := up.cross(t)
		for b in 4: for el: float in [8.0, 50.0]:
			var f := f0.rotated(up, b * PI / 2 + 0.3); f = f * cos(deg_to_rad(el)) + up * sin(deg_to_rad(el)); c.global_transform = Transform3D(Basis(), eye).looking_at(eye + f, up); await process_frame; await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image(); im.resize(160, 100, Image.INTERPOLATE_NEAREST); im.convert(Image.FORMAT_RGB8); var d := im.get_data(); var red := 0; views += 1
			for i in range(0, d.size(), 3): if d[i] > 200 and d[i + 1] < 40: red += 1
			if red > 12: bad += 1; best.append([red, c.global_transform, eye]);
	best.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("HOLES %s: %d of %d views show a back face, worst %s pixels of 16000" % [A.cfg.id, bad, views, best[0][0] if best.size() else 0])
	for i in mini(best.size(), 24): if best[i][0] > 6000: print("HOLES     inside something at ", (best[i][2] as Vector3).snapped(Vector3.ONE * 0.1))
	var keep := []; for e: Array in best: # different places
		var near := false; for k: Array in keep: near = near or (k[2] as Vector3).distance_to(e[2]) < 9.0
		if not near and keep.size() < int(a.top): keep.append(e)
	var o := Image.create(480 * 4, 300 * 2, false, Image.FORMAT_RGB8)
	for i in keep.size(): c.global_transform = keep[i][1]; for k in 3: await process_frame; 
	for i in keep.size():
		c.global_transform = keep[i][1]; await process_frame; await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(478, 298, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, 478, 298), Vector2i(i % 4 * 480, i / 4 * 300)); print("HOLES  %d at %s looking %s" % [keep[i][0], keep[i][2].snapped(Vector3.ONE * 0.1), (-keep[i][1].basis.z).snapped(Vector3.ONE * 0.1)])
	m.set_shader_parameter("who", 1.0); var top_ := {}
	for i in mini(best.size(), 700): # who is it? the worst views vote
		var here := {}
		c.global_transform = best[i][1]; await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.resize(160, 100, Image.INTERPOLATE_NEAREST); im.convert(Image.FORMAT_RGB8); var d := im.get_data()
		for k in range(0, d.size(), 3):
			if d[k] < 9 or d[k + 1] < 9 or d[k + 2] < 9: continue
			var n := (roundi(d[k] / 17.0) - 1) * 225 + (roundi(d[k + 1] / 17.0) - 1) * 15 + roundi(d[k + 2] / 17.0) - 1; if n > 0 and n < ids.size(): totals[ids[n]] = totals.get(ids[n], 0) + 1; here[ids[n]] = here.get(ids[n], 0) + 1
		for k: String in here: if here[k] > top_.get(k, [0])[0]: top_[k] = [here[k], best[i][1], best[i][2]]
	var T := totals.keys(); T.sort_custom(func(x: String, y: String) -> bool: return totals[x] > totals[y])
	for k: String in T.slice(0, 26): if totals[k] > 25: print("HOLES     %6d  %s" % [totals[k], k])
	m.set_shader_parameter("who", 0.0); T = T.filter(func(x: String) -> bool: return totals[x] > 60).slice(0, 16); o = Image.create(480 * 4, 300 * 4, false, Image.FORMAT_RGB8)
	for i in T.size():
		c.global_transform = top_[T[i]][1]; await process_frame; await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(478, 298, Image.INTERPOLATE_LANCZOS); o.blit_rect(im, Rect2i(0, 0, 478, 298), Vector2i(i % 4 * 480, i / 4 * 300)); var fw: Vector3 = -(top_[T[i]][1] as Transform3D).basis.z; var ey: Vector3 = top_[T[i]][2]; print("HOLES     pic %d %s at %.1f,%.1f,%.1f,%d,%d" % [i, T[i], ey.x, ey.y, ey.z, roundi(rad_to_deg(atan2(fw.x, fw.z))), roundi(rad_to_deg(asin(fw.y)))])
	o.save_png("%s/%s%s.png" % [a.out, a.name, a.map]); quit()
