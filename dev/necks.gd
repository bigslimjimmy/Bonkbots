extends SceneTree
## Dev only: every head on every torso, close up, to see that none of them touch.   KIND=anthro SHEET=<folder> [CALM=1] [NOD=0.5] [LOOK=0.8] tool/gs.sh 1600x420 dev/necks.gd
const Look := preload("res://dev/look.gd")
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var w := Node3D.new(); root.add_child(w); var kind := env("KIND", "anthro"); root.msaa_3d = Viewport.MSAA_4X
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("9ba0a4"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c8ccd0"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 150, 0); s.light_energy = 1.6; s.shadow_enabled = true; s.directional_shadow_max_distance = 12.0; w.add_child(s)
	var c := Camera3D.new(); w.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 0.80; c.position = Vector3(0, 1.62, -4.0); c.rotation.y = PI
	for h: String in env("HEADS", ",".join(PackedStringArray(M.SETS))).split(","):
		var rigs := []; var i := 0
		for t: String in M.SETS:
			var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; w.add_child(rig); rig.build(Look.full("%s:%s/%s/%s/%s" % [kind, h, t, t, t], env("PAINT", "works"))); rig.hold("rifle", load("res://src/defs.gd").SKINS[kind].factory, {make = kind, sight = "dot"}); rig.calm = float(env("CALM", "1"))
			for k in 8: rig.animate(0.1, Vector3.ZERO, true, float(env("NOD", "0")), false, 0.0)
			if env("LOOK", "") != "": rig.head.rotation.y += float(env("LOOK", "0"))
			var top: float = rig.head.global_position.y + 0.10; rig.position = Vector3((2 - i) * 0.61, 1.56 - top, 0); rigs.append(rig); i += 1
		var a := 0
		for turn: float in [0.5, PI / 2, PI - 0.6]:
			for g: Node3D in rigs: g.rotation.y = turn
			for k in 5: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/neck_%s_%d.png" % [env("SHEET", "."), h, a]); a += 1
		for g: Node3D in rigs: g.free()
	quit()
