extends SceneTree
## Dev only: writes the engine's own licence texts to a file. Godot is free to pass on as long as these go with it.
func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); if f == null: quit(1); return
	f.store_line("Bonk Bots runs on Godot Engine %s (godotengine.org).\n\n%s\n\nGodot contains work by others:\n" % [Engine.get_version_info().string, Engine.get_license_text()])
	for c: Dictionary in Engine.get_copyright_info():
		f.store_line("- " + String(c.name))
		for p: Dictionary in c.parts: f.store_line("    (c) %s\n    Licence: %s" % ["\n    (c) ".join(PackedStringArray(p.copyright)), p.license])
	var all := Engine.get_license_info()
	for k: String in all: f.store_line("\n---- %s ----\n%s" % [k, all[k]])
	f.close(); quit(0)
