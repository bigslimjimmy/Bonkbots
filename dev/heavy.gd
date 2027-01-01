extends SceneTree
## Dev only: stands at twelve places of an arena, looks four ways from each, and says which views cost the graphics card most. The same places every time, so
## two versions can be put side by side: HZ=240 tool/gs.sh 1280x800 dev/heavy.gd map=12 [n=12] [set=what=value;...]   (set: see _try)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "12", n = "12", top = "3"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var c := Camera3D.new(); c.far = 1600.0; c.fov = 74.0; root.add_child(c); var vp := root.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for m: String in str(a.map).split(","):
		var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(m) - 1]); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; c.make_current(); var W := RenderingServer
		for k in 40: await process_frame
		var out := []; var S: Array = A.spawns; var n := int(a.n)
		for way: String in str(a.get("set", "as it is")).split(";"):
			var back := _try(A, way); out = []
			for k in 20: await process_frame
			for i in n * 4:
				var s: Dictionary = S[(i / 4) * S.size() / n]; var up: Vector3 = s.up; var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var f := side.rotated(up, (i % 4) * PI * 0.5 + 0.4); var at: Vector3 = s.pos + up * 1.7
				c.global_transform = Transform3D(Basis(), at).looking_at(at + f, up); var g := 0.0; var q := 0.0; var cy := 0.0
				for k in 5: await process_frame
				for k in 8: await process_frame; var ms := W.viewport_get_measured_render_time_gpu(vp); g += ms / 8.0; cy += ms * _ghz() / 8.0; q += W.viewport_get_measured_render_time_cpu(vp) / 8.0
				var inf := func(t: int, k: int) -> int: return W.viewport_get_render_info(vp, t, k)
				out.append([g, inf.call(0, 1) / 1000, inf.call(1, 1) / 1000, inf.call(0, 2), inf.call(1, 2), q, at.round(), rad_to_deg(atan2(f.x, f.z)), cy])
			out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); var mean := func(k: int) -> float: return out.reduce(func(t: float, x: Array) -> float: return t + float(x[k]), 0.0) / out.size()
			print("HEAVY %s %s [%s]: gpu mean %.2f  one in ten %.2f  worst %.2f ms   thousand triangles seen %.0f, in shadows %.0f   draws %.0f + %.0f   cpu %.2f   at 1.6 GHz %.2f ms" % [m, A.cfg.id, way, mean.call(0), out[out.size() / 10][0], out[0][0], mean.call(1), mean.call(2), mean.call(3), mean.call(4), mean.call(5), mean.call(8) / 1.6])
			for x: Array in out.slice(0, int(a.top)): print("HEAVY      %.2f ms  %dk + %dk triangles, %d + %d draws  at %s bearing %.0f" % [x[0], x[1], x[2], x[3], x[4], x[6], x[7]])
			back.call()
		A.queue_free(); await process_frame; await process_frame
	quit()

## Tries something out, and hands back the way to undo it.
func _try(A: Node3D, way: String) -> Callable:
	var k := way.get_slice("=", 0); var v := way.get_slice("=", 1); var sun: DirectionalLight3D = A.sun
	match k:
		"shade": var was := sun.directional_shadow_max_distance; sun.directional_shadow_max_distance = float(v); return func() -> void: sun.directional_shadow_max_distance = was
		"noshade": sun.shadow_enabled = false; return func() -> void: sun.shadow_enabled = true
		"lodpx": var was := root.mesh_lod_threshold; root.mesh_lod_threshold = float(v); return func() -> void: root.mesh_lod_threshold = was
		"scale": root.scaling_3d_scale = float(v); return func() -> void: root.scaling_3d_scale = 1.0
		"msaa": var was := root.msaa_3d; root.msaa_3d = int(v) as Viewport.MSAA; return func() -> void: root.msaa_3d = was
		"atlas": RenderingServer.directional_shadow_atlas_set_size(int(v), true); return func() -> void: RenderingServer.directional_shadow_atlas_set_size(3072, true)
		"soft": RenderingServer.directional_soft_shadow_filter_set_quality(int(v)); RenderingServer.positional_soft_shadow_filter_set_quality(int(v)); return func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(3); RenderingServer.positional_soft_shadow_filter_set_quality(3)
		"aniso": root.anisotropic_filtering_level = int(v) as Viewport.AnisotropicFiltering; return func() -> void: root.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
		"glow": var e: Environment = A.find_children("*", "WorldEnvironment", true, false)[0].environment; e.glow_enabled = false; return func() -> void: e.glow_enabled = true
		"env": var e: Environment = A.find_children("*", "WorldEnvironment", true, false)[0].environment; var was: Variant = e.get(v); e.set(v, false); return func() -> void: e.set(v, was)
		"without": var L := _kind(A, v); for n in L: n.visible = false
		"lamps": var L := A.find_children("*", "OmniLight3D", true, false); for l in L: l.visible = false
		"unlit": root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; return func() -> void: root.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	return func() -> void: for l in A.find_children("*", "OmniLight3D", true, false) + _kind(A, v): l.visible = true

## Everything in the arena that is drawn with this shader (its file name), or with no shader of ours: "other".
func _kind(A: Node3D, v: String) -> Array:
	return A.find_children("*", "GeometryInstance3D", true, false).filter(func(n: GeometryInstance3D) -> bool: return _shader(n) == v)
func _shader(n: GeometryInstance3D) -> String:
	var m := n.material_override; if m == null and n is MeshInstance3D and n.mesh and n.mesh.get_surface_count(): m = n.get_active_material(0)
	if m == null and n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh and n.multimesh.mesh.get_surface_count(): m = n.multimesh.mesh.surface_get_material(0)
	return m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial and m.shader else "other"
## How fast the graphics chip runs right now. The times above shrink and grow with it; the last figure of a line doesn't.
const Still := preload("res://dev/chip.gd")
var _clock := ""
func _ghz() -> float:
	if _clock == "": _clock = Still.chip()
	return Still.ghz(_clock)
