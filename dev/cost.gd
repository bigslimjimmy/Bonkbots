extends SceneTree
## Dev only: what each part of a picture costs. Stands the camera still, switches one thing off at a time and prints the difference.
## T=200 tool/gs.sh 1280x800 dev/cost.gd map=6 cam="x,y,z,bearing,pitch"
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", cam = "14,2.2,-104,12,1"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var c := Camera3D.new(); c.far = 1600.0; root.add_child(c); c.make_current(); var q: PackedFloat64Array = str(a.cam).split_floats(","); var at := Vector3(q[0], q[1], q[2])
	if A.kind == "terrain": at.y += A.height(at.x, at.z)
	var b := deg_to_rad(q[3]); var e := deg_to_rad(q[4]); c.fov = 74.0; c.global_transform = Transform3D(Basis(), at).looking_at(at + Vector3(sin(b) * cos(e), sin(e), cos(b) * cos(e)))
	var env: Environment; for n in A.get_children(): if n is WorldEnvironment: env = n.environment
	var sun: DirectionalLight3D = A.sun; var kinds := {}
	for n in A.find_children("*", "GeometryInstance3D", true, false):
		var m: Material = n.material_override; var k := "other"
		if m is ShaderMaterial and m.shader: k = m.shader.resource_path.get_file().get_basename()
		elif n is CPUParticles3D: k = "particles"
		kinds.get_or_add(k, []).append(n)
	var base := await cost(); print("COST all on: %.2f ms" % base)
	for k: String in kinds:
		for n in kinds[k]: n.visible = false
		var t := await cost(); print("COST without %-10s (%4d): %+.2f ms" % [k, kinds[k].size(), t - base]); for n in kinds[k]: n.visible = true
	var om := A.find_children("*", "OmniLight3D", true, false); for l in om: l.visible = false
	print("COST without %d lamps: %+.2f" % [om.size(), await cost() - base]); for l in om: l.visible = true
	sun.visible = false; print("COST without the sun: %+.2f" % (await cost() - base)); sun.visible = true
	sun.shadow_enabled = false; print("COST without sun shadows: %+.2f" % (await cost() - base)); sun.shadow_enabled = true
	for k: String in ["ssao_enabled", "glow_enabled", "fog_enabled", "ssr_enabled", "volumetric_fog_enabled"]:
		if not env.get(k): continue
		env.set(k, false); print("COST without %s: %+.2f" % [k, await cost() - base]); env.set(k, true)
	RenderingServer.environment_glow_set_use_bicubic_upscale(false); print("COST glow plain upscale: %+.2f" % (await cost() - base)); RenderingServer.environment_glow_set_use_bicubic_upscale(true)
	for z in [2, 3, 4, 5]:
		for i in 7: env.set_glow_level(i, 1.0 if i == z or i == 2 else 0.0)
		print("COST glow up to level %d: %+.2f" % [z, await cost() - base])
	for z in [0.9, 0.8]: root.scaling_3d_scale = z; print("COST at %.1f of the pixels across: %+.2f" % [z, await cost() - base]); root.scaling_3d_scale = 1.0
	base = await cost(); print("COST base again: %.2f" % base)
	if env.ssr_enabled: for z in [12, 18]: env.ssr_max_steps = z; print("COST ssr %d steps: %+.2f" % [z, await cost() - base]); env.ssr_max_steps = 28
	for z in [0, 2, 3]: RenderingServer.directional_soft_shadow_filter_set_quality(z); await create_timer(4.0).timeout; print("COST shadow filter %d: %+.2f" % [z, await cost() - base])
	RenderingServer.directional_soft_shadow_filter_set_quality(1)
	for z in [4096]: RenderingServer.directional_shadow_atlas_set_size(z, true); print("COST shadow size %d: %+.2f" % [z, await cost() - base])
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	if env.ssao_enabled: for z: Array in [["very low", 0, 0.5, 2, 50.0, 300.0], ["very low, one blur", 0, 0.5, 1, 50.0, 300.0], ["low, one blur", 1, 0.5, 1, 50.0, 300.0], ["very low, near only", 0, 0.5, 1, 15.0, 45.0]]:
			RenderingServer.environment_set_ssao_quality(z[1], true, z[2], z[3], z[4], z[5]); print("COST ssao %s: %+.2f" % [z[0], await cost() - base])
	root.msaa_3d = Viewport.MSAA_DISABLED; print("COST without msaa: %+.2f" % (await cost() - base)); root.msaa_3d = Viewport.MSAA_2X
	root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; print("COST unshaded: %+.2f" % (await cost() - base)); root.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	base = await cost(); print("COST all on again: %.2f ms" % base); quit()
func cost() -> float:
	var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var g := 0.0
	for k in 12: await process_frame
	for k in 40: await process_frame; g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 40.0
	return g
