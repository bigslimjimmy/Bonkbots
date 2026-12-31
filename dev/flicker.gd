extends SceneTree
## Dev only: walks a camera through an arena and saves every frame, for tool/flick.sh, which marks each pixel that jumps for one frame and jumps back.
## map=6 out=DIR cam="x,y,z,bearing,pitch,fov;..." n=30 speed=5 [calm=1 no sway] [shadow=0]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", out = ".", n = "30", speed = "5", set = ""}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1])
	var c := Camera3D.new(); c.far = 1600.0; root.add_child(c); c.make_current(); var k := 0
	if a.has("shadow"): A.sun.shadow_enabled = a.shadow == "1"
	for e: String in str(a.set).split(",", false): var q := e.split("="); if q[1] == "true" or q[1] == "false": A.sun.set(q[0], q[1] == "true") 
	for e: String in str(a.set).split(",", false): var q := e.split("="); if q[1].is_valid_float(): A.sun.set(q[0], q[1].to_float())
	if a.has("calm"): for m: Material in A._mats.values(): if m is ShaderMaterial and m.get_shader_parameter("sway") != null: m.set_shader_parameter("sway", 0.0)
	if a.has("atlas"): RenderingServer.directional_shadow_atlas_set_size(int(a.atlas), a.get("bits", "16") == "16")
	if a.has("q"): RenderingServer.directional_soft_shadow_filter_set_quality(int(a.q))
	if a.has("white"): # nothing but light and shadow: solids in plain white, leaves only cast
		var w := StandardMaterial3D.new(); w.albedo_color = Color(0.7, 0.7, 0.7); w.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
			var g := x as GeometryInstance3D; var o := g.material_override as ShaderMaterial
			if o and o.shader.resource_path.get_file() == "ground.gdshader": if not has_meta("gw"): var gs := Shader.new(); gs.code = "shader_type spatial; render_mode specular_disabled; void vertex() { if (IN_SHADOW_PASS) VERTEX -= NORMAL * 0.14; } void fragment() { ALBEDO = vec3(0.45); }"; var gm := ShaderMaterial.new(); gm.shader = gs; set_meta("gw", gm)
			if o and o.shader.resource_path.get_file() == "ground.gdshader": g.material_override = get_meta("gw")
			elif o and o.shader.resource_path.get_file() == "build.gdshader": g.material_override = w
			elif g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			else: g.visible = false
	if a.has("limit"): var l := str(a.limit).split_floats(","); RenderingServer.screen_space_roughness_limiter_set_active(l[0] > 0.0, l[0], l[1])
	if a.has("msaa"): root.msaa_3d = int(a.msaa) as Viewport.MSAA
	if a.has("scale"): root.scaling_3d_scale = float(a.scale)
	if a.has("aa"): root.screen_space_aa = int(a.aa) as Viewport.ScreenSpaceAA
	if a.has("a2c"): # leaves and grass share out their edge between the samples instead of all or nothing
		for f: String in ["leaf", "meadow", "turf"]: var sh: Shader = load("res://shaders/%s.gdshader" % f); sh.code = sh.code.replace("ALPHA_SCISSOR_THRESHOLD = 0.42;", "ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));").replace("ALPHA_SCISSOR_THRESHOLD = 0.45;", "ALPHA_SCISSOR_THRESHOLD = 0.45; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));").replace("render_mode ", "render_mode alpha_to_coverage, ")
	if a.has("light"): root.debug_draw = Viewport.DEBUG_DRAW_LIGHTING
	for s: String in str(a.cam).split(";"):
		var q := s.split_floats(","); var at := Vector3(q[0], q[1], q[2]); var b := deg_to_rad(q[3]); var e := deg_to_rad(q[4]); var f := Vector3(sin(b) * cos(e), sin(e), cos(b) * cos(e)); var go_ := Vector3(sin(b), 0, cos(b)); var up := Vector3.UP
		if A.kind == "terrain": at.y += A.height(at.x, at.z)
		elif A.kind == "cyl": at = A._cyl(q[0] / float(A.cfg.radius), q[2]); up = -Vector3(at.x, at.y, 0).normalized(); at += up * q[1]
		elif A.kind == "belt": var sp: Dictionary = A.spawns[(k * 7) % A.spawns.size()]; up = sp.up; at = sp.pos + up * 2.0
		if up != Vector3.UP: var r := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); go_ = up.cross(r).rotated(up, b); f = go_ * cos(e) + up * sin(e)
		c.fov = q[5] if q.size() > 5 else 74.0
		for i in 12 + int(a.n):
			c.global_transform = Transform3D(Basis(), at + go_ * float(a.speed) / 60.0 * i).looking_at(at + go_ * float(a.speed) / 60.0 * i + f, up); await process_frame; await RenderingServer.frame_post_draw
			if i >= 12: var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/f%d_%03d.png" % [a.out, k, i - 12])
		k += 1
	print("FLICK frames done"); quit()
