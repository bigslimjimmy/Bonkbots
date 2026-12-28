extends SceneTree
## Dev only: the lowest point of every separate thing in a mesh, to see how far off a shelf it lies.
func _initialize() -> void:
	for f in OS.get_cmdline_user_args():
		var m: Mesh = load(f); var F := m.get_faces(); var by := {}
		for p in F: var k := Vector2i(int(floor((p.y + 0.02) / 0.35)), 0); by[k] = minf(by.get(k, 9.0), p.y)
		var K := by.keys(); K.sort(); print("LOW ", f.get_file(), " ", m.get_aabb(), " ", K.map(func(k: Vector2i) -> String: return "%.3f" % by[k]))
	quit()
