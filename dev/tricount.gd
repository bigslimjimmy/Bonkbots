extends SceneTree
## Dev only: where the triangles of a robot go. -- anthro:base xeno:proto
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var M = load("res://src/models.gd")
	for body: String in OS.get_cmdline_user_args():
		var tot := [0, 0, 0, 0]; var P: Dictionary = M.robot(M.whole(body.get_slice(":", 0), body.get_slice(":", 1)))
		for k: String in P: for m: Variant in (P[k] if P[k] is Array else [P[k]]): if m: tot = add(tot, m, body + "_" + k)
		print("TOTAL ", body, " ", tot)
	quit()
func add(t: Array, m: ArrayMesh, n: String) -> Array:
	var o := [m.surface_get_array_index_len(0) / 3]; var wide: int = 4 if m.surface_get_array_len(0) > 65535 else 2
	for l: Dictionary in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []): o.append(l.index_data.size() / wide / 3)
	print("%-24s %s" % [n, o]); while o.size() < 4: o.append(o[-1])
	return [t[0] + o[0], t[1] + o[1], t[2] + o[2], t[3] + o[3]]
