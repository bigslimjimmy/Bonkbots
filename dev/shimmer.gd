extends SceneTree
## Dev only: walks through an arena the way a player would, from its own spawn points, and saves every frame for tool/shim.sh, which finds pixels that jump and jump back.
## map=6 out=DIR [shots=5] [n=24] [speed=5] [only=2] [off=omni,det,dec,vine,sun,occ,ssao,glow,leaf,range] [msaa=2]
var A: Node3D
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", out = ".", n = "24", speed = "5", shots = "5", only = "", off = "", seed = "1"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); A = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1])
	var c := Camera3D.new(); c.near = 0.05; c.far = 1600.0; c.fov = 74.0; root.add_child(c); c.make_current()
	if a.has("rough"): var q: PackedFloat64Array = a.rough.split_floats(","); RenderingServer.screen_space_roughness_limiter_set_active(q[0] > 0.0, q[0], q[1])
	if a.has("ssaa"): root.screen_space_aa = int(a.ssaa)
	if a.has("taa"): root.use_taa = true
	if a.has("msaa"): root.msaa_3d = {"0": Viewport.MSAA_DISABLED, "2": Viewport.MSAA_2X, "4": Viewport.MSAA_4X, "8": Viewport.MSAA_8X}[a.msaa]
	_off(a.off.split(",", false))
	for x: Node in root.find_children("*", "CanvasLayer", true, false): x.visible = false
	await physics_frame; await physics_frame
	var r := RandomNumberGenerator.new(); r.seed = int(a.seed); var space := A.get_world_3d().direct_space_state
	for k in int(a.shots):
		var best := -1.0; var eye := Vector3.ZERO; var up := Vector3.UP; var dir := Vector3.FORWARD
		for t in 14: # where one sees far, over something busy
			var s: Dictionary = A.spawns[r.randi() % A.spawns.size()]; var u: Vector3 = s.up; var e: Vector3 = s.pos + u * 1.6; var side := u.cross(Vector3(0.31, 0.2, 0.93)).normalized().rotated(u, r.randf() * TAU)
			var far := 0.0
			for q: float in [-0.35, 0.0, 0.35]: var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + side.rotated(u, q) * 60.0, 1)); far += minf(e.distance_to(h.position) if h else 34.0, 34.0) * (1.4 if h else 1.0)
			var ahead := space.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + side * 6.0, 1)); if ahead: far *= 0.3
			if far > best: best = far; eye = e; up = u; dir = side
		if a.only != "" and int(a.only) != k: continue
		var right := dir.cross(up).normalized(); var walk := dir * 0.9 + right * 0.45
		for i in 10 + int(a.n):
			var at := eye + walk * float(a.speed) / 60.0 * i; c.global_transform = Transform3D(Basis(), at).looking_at(at + dir, up); await process_frame; await RenderingServer.frame_post_draw
			if i >= 10: var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/f%d_%03d.png" % [a.out, k, i - 10])
	print("FLICK frames done"); quit()
func _off(l: PackedStringArray) -> void:
	for x: Node in A.find_children("*", "GeometryInstance3D", true, false):
		var g := x as GeometryInstance3D; var o := g.material_override as ShaderMaterial; var f := o.shader.resource_path.get_file().get_basename() if o and o.shader else "none"
		if f in l or ("calm" in l and (x is CPUParticles3D or x is GPUParticles3D or f in ["rain", "puff", "spark", "lava", "water", "falls"])): g.visible = false
		if "det" in l and g.visibility_range_end == 42.0: g.visible = false
		if "range" in l: g.visibility_range_end = 0.0
		if "lod" in l: g.lod_bias = 128.0
	for x: Node in A.find_children("*", "Light3D", true, false): if ("omni" in l and not x is DirectionalLight3D): x.visible = false
	for x: Node in A.find_children("*", "Light3D", true, false): if "shade" in l: x.shadow_enabled = false
	for x: Node in A.find_children("*", "Decal", true, false): if "decal" in l: x.visible = false
	if "occ" in l: root.use_occlusion_culling = false
	for x: Node in A.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = x.environment
		if "ssao" in l: e.ssao_enabled = false
		if "glow" in l: e.glow_enabled = false
		if "vfog" in l: e.volumetric_fog_enabled = false
		if "ssr" in l: e.ssr_enabled = false
	if "calm" in l: for m: Material in A._mats.values(): if m is ShaderMaterial and m.get_shader_parameter("sway") != null: m.set_shader_parameter("sway", 0.0)
	if "scale" in l: root.scaling_3d_scale = 1.0
