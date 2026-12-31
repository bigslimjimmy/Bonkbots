extends SceneTree
## Dev only: one robot straight from the forge, without the shade baked in, for a quick look: dev/turn.gd shows what lies in FROM.
##   TO=<folder> godot --headless --path . --script dev/fresh.gd -- anthro:scout [bare]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var Bots: GDScript = load("res://dev/forge_bots.gd"); var Under: GDScript = load("res://dev/underharness.gd"); var A := OS.get_cmdline_user_args(); var kd := A[0].get_slice(":", 0); var st := A[0].get_slice(":", 1); var bare := "bare" in A
	var l: float = M.frame(M.whole(kd)).arml; var n := 0
	for what: String in ["torso", "head", "pelvis"] + (["neck", "armu", "arml", "legu", "legl", "meta", "foot"] if kd == "xeno" else ["armu", "arml", "legu", "legl", "foot", "pad"]):
		var b; var o := []
		if bare and (Under.has(kd, what) or what in ["pad", "head"]):
			b = Under.part(kd, what)
			if what == "arml" and kd == "anthro": Bots.hand(b, l, 1.0, Under.FR, 1.0)
			elif what == "arml": Bots.hand(b, l, 0.98, Under.BONE, 0.92); load("res://dev/forge_xeno.gd").claws(b, l, 0.98)
		else: o = Bots.part(kd, st, what); b = o[0]
		var bot := "%s/SK_Bot_%s%s" % [OS.get_environment("TO"), kd.capitalize(), st.capitalize()]; n += b.v.size() / 3 * (1 if what in ["torso", "head", "pelvis", "neck"] else 2)
		if what in ["torso", "head", "pelvis", "neck"]: save(b, "%s_%s" % [bot, what])
		else: save(b, "%s_%s_r" % [bot, what]); save(b.mirrored(), "%s_%s_l" % [bot, what])
		if o.size() > 1 and o[1]: ResourceSaver.save(o[1].done(), bot + "_glass.res")
	print("FRESH ", A[0], " ", n); quit()
func save(b, to: String) -> void: ResourceSaver.save(b.finish(0.05, 0.05) if b.v.size() else ArrayMesh.new(), to + ".res")
