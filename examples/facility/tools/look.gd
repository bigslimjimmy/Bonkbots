extends SceneTree
## Photographs the level from a few places, or measures what each effect costs:
##   godot --path . --script tools/look.gd -- OUTDIR
##   godot --path . --script tools/look.gd -- OUTDIR --cost
var w: Node3D; var cam: Camera3D; var out := ""
const SPOTS := {"corridor": [Vector3(0.5, 1.65, 20.6), Vector3(-0.4, 1.4, 8)], "arena": [Vector3(-1.2, 1.7, 4.6), Vector3(2.0, 1.6, -12)], "mezzanine": [Vector3(-7.0, 4.85, -3.6), Vector3(4, 3.0, -14)], "control": [Vector3(4.6, 1.65, -8.0), Vector3(9.0, 1.4, -13)], "barrier": [Vector3(0.6, 1.6, -12.8), Vector3(3.4, 1.3, -17.2)]}
func _initialize() -> void: go.call_deferred()
func go() -> void:
	out = OS.get_cmdline_user_args()[0]; w = load("res://facility.tscn").instantiate(); root.add_child(w); await wait(30)
	var pl: CharacterBody3D = w.get_node("Player"); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if "--cost" in OS.get_cmdline_user_args(): await cost(pl); quit(); return
	for k: String in SPOTS:
		var at: Vector3 = SPOTS[k][0]; var to: Vector3 = SPOTS[k][1] - at; pl.set_physics_process(false); pl.global_position = at - Vector3.UP * 1.65; pl.rotation.y = atan2(-to.x, -to.z); pl.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length()); pl.reset_physics_interpolation(); await wait(50); await snap(k)
	pl.global_position = Vector3(0.5, 0.05, 0.5); pl.rotation.y = -0.35; pl.head.rotation.x = 0.0; pl.reset_physics_interpolation(); await wait(20)
	for i in 9: pl._cool = 0.0; pl._shoot(); await wait(5)
	pl._cool = 0.0; pl._shoot(); await wait(1); await snap("firing")
	pl.global_position = Vector3(-2.4, 0.05, -14.2); pl.rotation.y = 0.0; pl.head.rotation.x = 0.0; pl.reset_physics_interpolation(); await wait(20)
	for i in 7: pl._cool = 0.0; pl._shoot(); await wait(5)
	await wait(50); await snap("holes"); quit()
func wait(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func ms(n := 60) -> float:
	var v := root.get_viewport_rid(); await wait(25); var s := []
	for i in n: await process_frame; s.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	s.sort(); return s[n / 2]
## Runs with and without in turn, four times, and takes the middle difference: the chip changes its clock while you measure.
func pair(label: String, with: Callable, without: Callable, settle := 0) -> void:
	var d := []; var on := []
	for k in 4:
		with.call(); await wait(settle); var a: float = await ms(); without.call(); await wait(settle); var b: float = await ms(); d.append(a - b); on.append(a)
	d.sort(); on.sort(); print("COST %-34s %5.2f ms  (from %.2f to %.2f)" % [label, (d[1] + d[2]) * 0.5, d[0], d[3]])
func cost(pl: CharacterBody3D) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	pl.set_physics_process(false); pl.global_position = Vector3(-1.2, 0.05, 4.6); pl.rotation.y = -0.18; pl.reset_physics_interpolation(); await wait(200)
	var t := []; for k in 5: t.append(await ms())
	t.sort(); print("COST %-34s %5.2f ms  (from %.2f to %.2f)" % ["the whole picture, as shipped", t[2], t[0], t[4]])
	var e: Environment = w.get_node("WorldEnvironment").environment
	for q: Array in [["SSAO", "ssao_enabled"], ["screen-space reflections", "ssr_enabled"], ["volumetric fog", "volumetric_fog_enabled"], ["glow", "glow_enabled"]]:
		await pair(q[0], func() -> void: e.set(q[1], true), func() -> void: e.set(q[1], false)); e.set(q[1], true)
	var lamps := w.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	var shade := func(on: bool) -> void: for l: Light3D in lamps: l.shadow_enabled = on
	await pair("shadows of %d lights" % lamps.size(), shade.bind(true), shade.bind(false)); shade.call(true)
	var msaa := func(m: Viewport.MSAA) -> void: root.msaa_3d = m
	await pair("MSAA 2x", msaa.bind(Viewport.MSAA_2X), msaa.bind(Viewport.MSAA_DISABLED)); await pair("MSAA 4x instead of 2x, extra", msaa.bind(Viewport.MSAA_4X), msaa.bind(Viewport.MSAA_2X)); msaa.call(Viewport.MSAA_2X)
	e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = 0.2; e.sdfgi_use_occlusion = true
	await pair("SDFGI, 4 cascades, half size, extra", func() -> void: e.sdfgi_enabled = true, func() -> void: e.sdfgi_enabled = false, 60); e.sdfgi_enabled = false
	var v := VoxelGI.new(); v.size = Vector3(24, 9, 44); v.position = Vector3(0, 3.5, 2); v.subdiv = VoxelGI.SUBDIV_128; w.add_child(v); v.bake(w)
	await pair("VoxelGI, 128, half size, extra", func() -> void: v.visible = true, func() -> void: v.visible = false, 30); v.queue_free()
	for q: Array in [["FSR 1 at 77 %, saves", Viewport.SCALING_3D_MODE_FSR, 0.77], ["FSR 1 at 67 %, saves", Viewport.SCALING_3D_MODE_FSR, 0.67], ["FSR 1 at 59 %, saves", Viewport.SCALING_3D_MODE_FSR, 0.59], ["FSR 2 at 67 %, saves", Viewport.SCALING_3D_MODE_FSR2, 0.67]]:
		await pair(q[0], func() -> void: root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; root.scaling_3d_scale = 1.0, func() -> void: root.scaling_3d_mode = q[1]; root.scaling_3d_scale = q[2], 10)
