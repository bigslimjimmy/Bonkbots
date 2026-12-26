extends SceneTree
## Dev only: the energy weapons on a grey sweep, one by one, as a sheet, and in robots' hands.
## SHEET=<folder> tool/gs.sh 1600x1000 dev/armory.gd      ONLY=<weapon> SKIN=<paint> WHAT=one,sheet,hold,stand SIDE=-1 for the other side
var w: Node3D; var c: Camera3D; var n := 0; var busy := true
func _initialize() -> void: go.call_deferred()
func _process(_d: float) -> bool: n += 1; return n > 900 or not busy # a script error must not keep the GPU
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func gun(id: String, at: Vector3, yaw: float) -> MeshInstance3D:
	var M: GDScript = load("res://src/models.gd"); var E: GDScript = load("res://src/energy.gd"); var D: GDScript = load("res://src/defs.gd")
	var m := MeshInstance3D.new(); m.mesh = M.gun(id); var sk: Dictionary = D.SKINS[env("SKIN", "factory")]; M.skin(m, sk); w.add_child(m); m.position = at; m.rotation.y = yaw; E.fit(m, id, sk); return m
func go() -> void:
	w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("9b9d9f"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.ssao_enabled = true; e.ssao_radius = 0.3
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.light_energy = 1.9; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-20, -60, 0); r.light_color = Color("cfe0ff"); r.light_energy = 0.5; w.add_child(r)
	c = Camera3D.new(); c.fov = 30; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X
	var ids := Array(env("ONLY", "coil,pulse,thermal,chrono,gravity").split(",")); var what := env("WHAT", "one,sheet,hold"); var side := float(env("SIDE", "1"))
	if "one" in what:
		for id: String in ids:
			var m := gun(id, Vector3.ZERO, -PI / 2 * side); var f: Array = {"coil": [-0.20, 1.30, 0.55], "pulse": [-0.06, 0.92, 0.42], "thermal": [-0.08, 1.02, 0.42], "chrono": [-0.05, 0.92, 0.42], "gravity": [0.02, 0.66, 0.30]}[id] # muzzle left, seen a little from the front and above
			c.position = Vector3((f[0] - f[2]) * side, 0.40 * f[1], -f[1]); c.look_at(Vector3(f[0] * side, 0.025, 0)); await shot("one_" + id + ("" if side > 0.0 else "_r")); m.queue_free()
	if "sheet" in what:
		var ms := []; for i in ids.size(): ms.append(gun(ids[i], [Vector3(0.38, 0.40, 0), Vector3(-0.62, 0.40, 0), Vector3(0.38, 0.0, 0), Vector3(-0.62, 0.0, 0), Vector3(0.0, -0.40, 0)][i], -PI / 2))
		c.position = Vector3(-1.2, 1.1, -4.0); c.look_at(Vector3(-0.02, 0.0, 0)); c.fov = 19; await shot("sheet"); c.fov = 30; for m: Node in ms: m.queue_free()
	if "hold" in what:
		var i := 0; var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(30, 30); w.add_child(fl); var rigs := []
		for id: String in ids:
			var rig: Node3D = load("res://src/rig.gd").new(); w.add_child(rig); rig.position.x = (ids.size() * 0.5 - 0.5 - i) * 1.0
			rig.build({body = ["infantry", "service", "racer", "warden", "synth"][i % 5] if load("res://src/models.gd").RIG.has(["infantry", "service", "racer", "warden", "synth"][i % 5]) else "infantry", head = ["louver", "tinker", "sensor", "mirror", "visor"][i % 5], a = "d9d4c4", b = "3a3c3a", glow = "ffb020"}); rig.hold(id); rigs.append(rig); i += 1
			for k in 8: rig.animate(0.1, Vector3.ZERO, true, 0.0, false, 0.0)
		for v in 3:
			for rig: Node3D in rigs: rig.rotation.y = [0.45, 1.35, -0.9][v]
			c.position = Vector3(0, 1.55, -4.6); c.look_at(Vector3(0, 1.12, 0)); await shot("hold%d" % v)
	busy = false
func shot(k: String) -> void:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(env("SHEET", ".") + "/" + k + ".png")
