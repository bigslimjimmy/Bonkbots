extends SceneTree
## Dev only: prints what a many-storeyed arena came to: map=10 [show=1]. Lists places nobody can reach, or leave.
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "10", show = "0"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); var t0 := Time.get_ticks_msec(); A.cfg = D.MAPS[int(a.map) - 1]; A.kind = "stack"; A.setup(A.cfg)
	var C: RefCounted = A.city
	if a.show == "1": print(C.show_plan())
	print("PLAN %s: %d ms, %d places, %d nodes, %d lamps, %d pads of %d, spawns %d, items %d, heavies %d" % [A.cfg.id, Time.get_ticks_msec() - t0, C.ids.size(), A._solid.get_child_count(), C.lit.size(), A.pads.size(), C.P.ops.filter(func(o: Array) -> bool: return o[0] == "pad").size(), A.spawns.size(), A.item_spots.size(), A.heavy_spots.size()])
	print("PLAN bad: ", C.report())
	var tri := 0; var seen := {}
	for n in A._solid.get_children(): if n is MeshInstance3D: tri += n.mesh.surface_get_array_len(0) / 3 if n.mesh is ArrayMesh else 0; seen[n.mesh] = true
	print("PLAN %d meshes, %dk triangles all told" % [seen.size(), tri / 1000]); quit()
