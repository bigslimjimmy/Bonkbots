extends SceneTree
## Dev only: finds surfaces that lie in the same plane and fight over who is in front. Every material becomes a flat colour, the camera creeps a hair at a time,
## and a pixel that changes and changes back has two owners. Also compares each view with occlusion culling on and off: what differs was hidden by mistake.
## map=6 out=DIR [n=36] [top=8] [pic=1 pictures of the worst places]
const PAINT := """shader_type spatial; render_mode unshaded, cull_back; instance uniform float id = 0.0; uniform float who = 0.0; varying flat vec3 q; uniform sampler2D tex; uniform float cut = 0.0; uniform float many = 0.0;
float h(float n) { return fract(sin(n) * 43758.5453); }
void vertex() { float k = floor(UV.x + 0.5) * 7.7 * (1.0 - cut) + dot(floor(COLOR.rgb * 24.0 + 0.5), vec3(0.71, 1.93, 5.17)); vec3 n = abs(NORMAL);
	q = who < 0.5 ? vec3(h(k), h(k + 11.3), h(k + 27.9)) * 0.8 + 0.1 : (who < 1.5 ? vec3(floor(id / 225.0) + 1.0, mod(floor(id / 15.0), 15.0) + 1.0, mod(id, 15.0) + 1.0) / 15.0 : vec3(floor(UV.x * (1.0 - cut) + 0.5) * 8.0 / 255.0, floor(COLOR.g * 30.0 + 0.5) * 8.0 / 255.0, floor(COLOR.r * 30.0 + 0.5) * 8.0 / 255.0)); }
void fragment() { if (cut > 0.5 && texture(tex, UV).a < 0.5) discard; ALBEDO = mix(q / 12.92, pow((q + 0.055) / 1.055, vec3(2.4)), step(0.04045, q)); }"""
var A: Node3D
func _initialize() -> void: go.call_deferred()
func grab() -> Image:
	await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); return im
func go() -> void:
	var a := {map = "6", out = ".", n = "36", top = "8", seed = "5"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); A = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); A.process_mode = Node.PROCESS_MODE_DISABLED
	for x: Node in root.find_children("*", "CanvasLayer", true, false): x.visible = false
	var sh := Shader.new(); sh.code = PAINT; var m := ShaderMaterial.new(); m.shader = sh; var mm := ShaderMaterial.new(); mm.shader = sh; mm.set_shader_parameter("many", 1.0); var md := ShaderMaterial.new(); md.shader = sh; md.set_shader_parameter("cut", 1.0); md.set_shader_parameter("tex", A._tex("decals")); var ids := [""]; var names := {}; var real := []
	for k: String in A._cache: for q: String in ["base", "det", "dec", "lod"]: if A._cache[k].get(q): names[A._cache[k][q]] = k + "." + q
	for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D; var o: Material = g.material_override; var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
		if o == null and mesh and mesh.get_surface_count(): o = mesh.surface_get_material(0)
		var f: String = o.shader.resource_path.get_file().get_basename() if o is ShaderMaterial and o.shader else ("plain" if o is StandardMaterial3D and o.transparency == 0 else "")
		if not g.visible or not f in ["build", "ground", "decal", "plain", "pad"]: g.visible = false; continue
		real.append([g, g.material_override]); g.material_override = md if f == "decal" else (mm if g is MultiMeshInstance3D else m); ids.append("%s [%s]" % [names.get(mesh, "%s %s" % [g.name, mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)]), f]); g.set_instance_shader_parameter("id", float(ids.size() - 1))
	var envs := []
	for x: Node in A.find_children("*", "WorldEnvironment", true, false): envs.append([x, x.environment]); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; x.environment = e
	var c := Camera3D.new(); c.near = 0.05; c.far = 1600.0; c.fov = 74.0; root.add_child(c); c.make_current(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; root.msaa_3d = Viewport.MSAA_DISABLED; root.scaling_3d_scale = 1.0
	await physics_frame; await physics_frame
	var occ := root.use_occlusion_culling; var P: Array = []; var r := RandomNumberGenerator.new(); r.seed = int(a.seed); seed(int(a.seed))
	for s: Dictionary in A.spawns + A.item_spots: P.append([s.pos, s.up])
	for i in range(P.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t: Array = P[i]; P[i] = P[j]; P[j] = t
	P = P.slice(0, int(a.n)); var fights := []; var gone := []; var W := 0; var total := 0; var views := 0
	for e: Array in P:
		var up: Vector3 = e[1]; var eye: Vector3 = e[0] + up * 1.65; var t := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var f0 := up.cross(t)
		for b in 4:
			var f := f0.rotated(up, b * PI / 2 + r.randf() * 1.2).rotated(t, 0.0); var tilt := r.randf_range(-0.22, 0.18); f = f * cos(tilt) + up * sin(tilt); var side := f.cross(up).normalized() * 0.0004 + up * 0.0003 + f * 0.0005; var F: Array[PackedInt32Array] = []
			for i in 4:
				c.global_transform = Transform3D(Basis(), eye + side * i).looking_at(eye + side * i + f, up); if i == 0: await process_frame
				var im: Image = await grab(); W = im.get_width(); F.append(im.get_data().to_int32_array())
			var n := 0; var where := PackedInt32Array(); var f1 := F[0]; var f2 := F[1]; var f3 := F[2]; var f4 := F[3]; views += 1
			if f1 != f2 or f2 != f3: for i in f1.size(): if f2[i] != f1[i] and (f3[i] == f1[i] or f4[i] == f1[i]) or f3[i] != f2[i] and f4[i] == f2[i]: n += 1; where.append(i)
			total += n; if n > 30: fights.append([n, eye, f, up, side, where])
			if occ:
				root.use_occlusion_culling = false; await process_frame; await process_frame; var im: Image = await grab(); var g := im.get_data().to_int32_array(); var d := 0; root.use_occlusion_culling = true; await process_frame
				if g != f4: for i in g.size(): if g[i] != f4[i]: d += 1
				if d > 20: gone.append([d, eye, f, up, side * 3.0])
	print("ZF %s: %d views, %.1f fighting pixels a view of %d; occlusion %s: %d views with something missing, worst %s" % [A.cfg.id, views, float(total) / views, root.size.x * root.size.y, "on" if occ else "off", gone.size(), gone.map(func(x: Array) -> int: return x[0]).max() if gone.size() else 0])
	fights.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); gone.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var pairs := {}; var at := {}
	for e: Array in fights.slice(0, 60): # who are they?
		var G := []
		for w in 2:
			for q: ShaderMaterial in [m, mm, md]: q.set_shader_parameter("who", 1.0 + w)
			var H: Array[PackedInt32Array] = []
			for i in 4: c.global_transform = Transform3D(Basis(), e[1] + e[4] * i).looking_at(e[1] + e[4] * i + e[2], e[3]); if i == 0: await process_frame
			for i in 4: c.global_transform = Transform3D(Basis(), e[1] + e[4] * i).looking_at(e[1] + e[4] * i + e[2], e[3]); var im: Image = await grab(); H.append(im.get_data().to_int32_array())
			G.append(H)
		for i: int in e[5]:
			var set_ := {}
			for k in 4:
				var v: int = G[0][k][i]; var u: int = G[1][k][i]; var n := (roundi((v & 255) / 17.0) - 1) * 225 + (roundi((v >> 8 & 255) / 17.0) - 1) * 15 + roundi((v >> 16 & 255) / 17.0) - 1
				set_["%s layer %d col %d" % [ids[n] if n > 0 and n < ids.size() else "?", roundi((u & 255) / 8.0), roundi((u >> 8 & 255) / 8.0)]] = 1
			var l := set_.keys(); l.sort(); if l.size() < 2: continue
			var key := "  <->  ".join(l); pairs[key] = pairs.get(key, 0) + 1
			if not at.has(key): at[key] = {}
			at[key][e] = at[key].get(e, 0) + 1
	for q: ShaderMaterial in [m, mm, md]: q.set_shader_parameter("who", 0.0)
	var K := pairs.keys(); K.sort_custom(func(x: String, y: String) -> bool: return pairs[x] > pairs[y])
	for k: String in K.slice(0, 40): if pairs[k] > 25: print("ZF   %6d  %s" % [pairs[k], k])
	for e: Array in gone.slice(0, 6): print("ZF   missing %d at %s looking %s" % [e[0], e[1].snapped(Vector3.ONE * 0.1), e[2].snapped(Vector3.ONE * 0.01)])
	if a.has("pic"): # the real picture, the painted one beside it and the fighting pixels in white
		var L := []
		for q: Array in fights: # different places, and what does it
			if L.size() < 6 and not L.any(func(z: Array) -> bool: return z[1] == q[1]): L.append(q)
		for i in L.size():
			var best := ""; var n := 0
			for q: String in at:
				if at[q].get(L[i], 0) > n: n = at[q][L[i]]; best = q
			print("ZF   picture %d: %d  %s" % [i, L[i][0], best])
		var o := Image.create(800 * 2, 500 * 3, false, Image.FORMAT_RGB8); for q: Array in real: q[0].material_override = q[1]
		for q: Array in envs: q[0].environment = q[1]
		for i in L.size():
			var e: Array = L[i]; c.global_transform = Transform3D(Basis(), e[1]).looking_at(e[1] + e[2], e[3]); for k in 4: await process_frame
			var im: Image = await grab()
			for q: int in e[5]:
				im.set_pixel(q % W, q / W, Color(1, 0, 1))
			im.convert(Image.FORMAT_RGB8); im.resize(796, 497); o.blit_rect(im, Rect2i(0, 0, 796, 497), Vector2i(i % 2 * 800, i / 2 * 500))
		o.save_png("%s/zf_%s.png" % [a.out, A.cfg.id])
		o = Image.create(800 * 2, 500 * mini(4, gone.size()) + 1, false, Image.FORMAT_RGB8) # what was hidden by mistake: with and without
		for i in mini(4, gone.size()):
			var e: Array = gone[i]; c.global_transform = Transform3D(Basis(), e[1] + e[4]).looking_at(e[1] + e[4] + e[2], e[3])
			for w in 2: root.use_occlusion_culling = w == 0; for q in 4: await process_frame; if q == 3: var im: Image = await grab(); im.convert(Image.FORMAT_RGB8); im.resize(796, 497); o.blit_rect(im, Rect2i(0, 0, 796, 497), Vector2i(w * 800, i * 500))
		if gone.size(): o.save_png("%s/gone_%s.png" % [a.out, A.cfg.id])
		o.fill(Color.BLACK) # and what was hidden by mistake, with culling on the left and without on the right
		for i in mini(gone.size(), 3): for w in 2:
			var e: Array = gone[i]; root.use_occlusion_culling = w == 0; c.global_transform = Transform3D(Basis(), e[1] + e[4]).looking_at(e[1] + e[4] + e[2], e[3])
			for k in 14: await process_frame
			var im: Image = await grab(); im.convert(Image.FORMAT_RGB8); im.resize(796, 497); o.blit_rect(im, Rect2i(0, 0, 796, 497), Vector2i(w * 800, i * 500))
		if gone.size(): o.save_png("%s/occ_%s.png" % [a.out, A.cfg.id])
	quit()
