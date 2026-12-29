extends SceneTree
## Dev only: builds drafts from dev/forge_melee.gd and dev/forge_pods.gd and keeps them in out/drafts, not in models/.
## godot --headless --path . --script dev/drafts_make.gd -- out=DIR brand shear_edge pod_anthro ...
func _initialize() -> void:
	var out := ""; var ids := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		else: ids.append(a)
	for id: String in ids:
		var t := Time.get_ticks_msec(); var src := "res://dev/forge_pods.gd" if id.begins_with("pod") else "res://dev/forge_melee.gd"; var b = load(src).make(id); var n: int = b.v.size() / 3
		var big := id.begins_with("pod"); var m: ArrayMesh = b.done() if id.contains("_edge") or id.contains("_fill") or id.contains("_rods") or id.contains("_soft") else b.finish(0.07 if id.contains("chute") else 0.22 if big else 0.085, 0.45 if big else 0.10)
		ResourceSaver.save(m, "%s/%s.res" % [out, id], ResourceSaver.FLAG_COMPRESS); print("MADE %-14s %6d triangles  %s  %.1f s" % [id, n, m.get_aabb(), (Time.get_ticks_msec() - t) / 1000.0])
	quit()
