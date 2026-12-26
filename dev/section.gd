extends SceneTree
## Dev only: heights across the valley. godot --headless --path . --script dev/section.gd -- map=6 z=-30,-10,20 [step=4]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {map = "6", z = "0", step = "4", from = "-116", to = "116"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1]
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1])
	for z in str(a.z).split_floats(","):
		var l := "z %4d | " % int(z); var x := float(a.from)
		while x <= float(a.to): l += "%d:%.1f%s " % [int(x), A.height(x, z), "r" if A.land.worn(x, z) > 0.3 else ""]; x += float(a.step)
		print(l)
	quit()
