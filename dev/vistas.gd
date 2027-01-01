extends SceneTree
## Dev only: makes the height maps of every arena that has a country of its own. T=200 tool/gs.sh 640x400 dev/vistas.gd [only=verdant] [homes]  (homes: leaves the heights alone and only places the villages)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var only := ""; for s in OS.get_cmdline_user_args(): if s.begins_with("only="): only = s.substr(5)
	for c: Dictionary in (load("res://src/defs.gd") as GDScript).MAPS: if c.has("vista") and c.vista.has("map") and only in ["", c.id]: 
		if not OS.get_cmdline_user_args().has("homes"): await load("res://dev/lands.gd").bake(self, c.vista.map, c.vista); print("LAND ", c.id)
		if not (c.vista.has("homes") or c.vista.has("craft")): continue
		var H: GDScript = load("res://src/homes.gd"); H.fresh = true; var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(c); for i in 3: await physics_frame
		var t := Time.get_ticks_msec(); var o: Dictionary = H.plan(A, c.vista); var r := Resource.new(); r.set_meta("plan", o)
		ResourceSaver.save(r, "res://models/vista/%s_homes.res" % c.vista.map, ResourceSaver.FLAG_COMPRESS); print("HOMES %s: %d ms" % [c.id, Time.get_ticks_msec() - t]); A.free()
	quit()
