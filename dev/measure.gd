extends SceneTree
## Dev only: where the shells of the base robots end, slice by slice: the table SHEET in dev/tailor.gd, that every other armour is cut to.
##   godot --headless --path . --script dev/measure.gd
func _initialize() -> void:
	var T: GDScript = load("res://dev/tailor.gd"); var Bots: GDScript = load("res://dev/forge_bots.gd"); var Under: GDScript = load("res://dev/underharness.gd")
	for kind: String in ["anthro", "xeno"]:
		print("ROW 	\"", kind, "\": {")
		for what: String in T.SHEET[kind]:
			var b = Bots.part(kind, "base", what)[0]; var S := PackedVector3Array(b.v); if Under.has(kind, what): S.resize(b.v.size() - Under.part(kind, what).v.size())
			var P: PackedVector3Array = T.strew(S, 60000); var L: Array = T.SHEET[kind][what]; var row := []
			for i in L.size():
				var s: Array = T.slice(L, i); var o: Array = T.ends(P, s[0], s[1]); if o and what in ["head", "torso", "pelvis"]: o[0] = maxf(o[0], o[1]); o[1] = o[0]
				row.append("[%.1f, %s]" % [L[i][0], ", ".join(o.map(func(x: float) -> String: return "%.1f" % (x * 100.0))) if o else "NONE " + ", ".join(L[i].slice(1))])
			print("ROW 		\"", what, "\": [", ", ".join(row), "],")
	quit()
