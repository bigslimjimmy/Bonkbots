extends SceneTree
## Dev only: builds every arena and lists what has been put in it left for right (such a part is lit from the wrong side, or black).
## tool: godot --headless --path . -s dev/mirror.gd -- [map=N]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var only := 0
	for s in OS.get_cmdline_user_args(): if s.begins_with("map="): only = int(s.trim_prefix("map="))
	var D: GDScript = load("res://src/defs.gd"); var bad := 0
	for m in D.MAPS.size():
		if only and m + 1 != only: continue
		var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[m]); await process_frame; await process_frame
		var n := 0; var got := {}
		for g: GeometryInstance3D in A.find_children("*", "GeometryInstance3D", true, false):
			n += 1; var flip := g.global_basis.determinant() < 0.0; var c := 1 if flip else 0
			if g is MultiMeshInstance3D and g.multimesh:
				c = 0
				for i in g.multimesh.instance_count: if (g.global_basis * g.multimesh.get_instance_transform(i).basis).determinant() < 0.0: c += 1
			if c: var k := "%s in %s" % [g.get_class(), g.get_parent().get_script().resource_path.get_file() if g.get_parent().get_script() else g.get_parent().name]; got[k] = int(got.get(k, 0)) + c
		print("MIRROR map %d %s: %d drawn, %s" % [m + 1, A.cfg.id, n, got if got.size() else "none turned inside out"]); bad += got.size(); A.queue_free(); await process_frame
	print("MIRROR ", "PASS" if bad == 0 else "FAIL"); quit()
