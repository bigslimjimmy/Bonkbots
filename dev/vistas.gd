extends SceneTree
## Dev only: makes the height maps of every arena that has a country of its own. T=200 tool/gs.sh 640x400 dev/vistas.gd [only=verdant]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var only := ""; for s in OS.get_cmdline_user_args(): if s.begins_with("only="): only = s.substr(5)
	for c: Dictionary in (load("res://src/defs.gd") as GDScript).MAPS: if c.has("vista") and c.vista.has("map") and only in ["", c.id]: await load("res://dev/lands.gd").bake(self, c.vista.map, c.vista); print("LAND ", c.id)
	quit()
