extends SceneTree
## Dev only: portraits of every body, head and weapon on a grey sweep, like the reference sheets.
## SHEET=<folder> gamescope --backend headless -W 1600 -H 1000 -- godot --path . --resolution 1600x1000 --script dev/studio.gd      TURN, RUN, CALM, SKIN are optional
var w: Node3D; var c: Camera3D
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var Df: GDScript = load("res://src/defs.gd"); w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("c9cbcd"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.ssao_enabled = true; e.ssao_radius = 0.3
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.light_energy = 1.9; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-20, -60, 0); r.light_color = Color("cfe0ff"); r.light_energy = 0.5; w.add_child(r)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(30, 30); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("a9a8a6"); fm.roughness = 0.8; fl.material_override = fm; w.add_child(fl)
	c = Camera3D.new(); c.fov = 30; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; var rigs := []; var tris := 0; var i := 0
	for b: String in M.RIG:
		var rig: Node3D = load("res://src/rig.gd").new(); w.add_child(rig); rigs.append(rig); rig.position.x = (2.0 - i) * 0.98; rig.build({body = b, head = env("HEADS", "louver,tinker,sensor,mirror,visor").split(",")[i], a = ["d9d4c4", "e0a81c", "68705a", "eef0f0", "6d7276"][i], b = ["3a3c3a", "26282a", "2c302a", "b8bcc0", "c8641e"][i], glow = ["ffb020", "6fc8ff", "ffb020", "3ea8ff", "ff5a2a"][i]}); rig.hold(["rifle", "smg", "shotgun", "sniper"][i])
		rig.calm = float(env("CALM", "0")); for k in 8: rig.animate(0.1, Vector3(0, 0, -float(env("RUN", "0"))), true, 0.0, false, 0.0)
		rig.rotation.y = 0.35 + float(env("TURN", "0")); i += 1
		for m in rig.meshes: tris += m.mesh.get_faces().size() / 3
	print("STUDIO average robot triangles ", tris / 4)
	c.position = Vector3(0, 1.25, -5.0); c.look_at(Vector3(0, 0.98, 0)); await shot("robots")
	c.position = rigs[0].position + Vector3(-0.3, 1.35, -2.3); c.look_at(rigs[0].position + Vector3(0, 1.22, 0)); await shot("torso")
	c.position = rigs[0].position + Vector3(-0.3, 0.7, -2.3); c.look_at(rigs[0].position + Vector3(0, 0.42, 0)); await shot("legs")
	for g in rigs: g.queue_free()
	var props := []; i = 0
	for h: String in M.HEADS:
		var m := MeshInstance3D.new(); m.mesh = M.part("head", h.capitalize()); M.dress(m, "68705a", "2c302a", "ffb020"); w.add_child(m); m.position = Vector3(0.5 - (i % 3) * 0.5, 1.45 - (i / 3) * 0.5, 0); m.rotation.y = -0.6; props.append(m); i += 1
	c.position = Vector3(0, 1.35, -2.4); c.look_at(Vector3(0, 1.35, 0)); await shot("heads")
	for g in props: g.queue_free()
	i = 0; props = []; var sk_: Dictionary = Df.SKINS[env("SKIN", "factory")]; fl.visible = false
	for g: String in ["rifle", "pistol", "shotgun", "magnum", "sniper", "machpistol", "lmg", "smg", "missile", "minigun", "mallet"]:
		var m := MeshInstance3D.new(); m.mesh = M.gun(g); M.skin(m, sk_); w.add_child(m); m.position = Vector3(0.62 if i % 2 == 0 else -0.72, 1.05 - (i / 2) * 0.40, 0); m.rotation.y = PI / 2 * float(env("SIDE", "1")); props.append(m); i += 1
		if g == "mallet": m.scale = Vector3.ONE * 0.6
		if g == "sniper": m.position.x += 0.1
	c.position = Vector3(0, 0, -4.6); c.look_at(Vector3.ZERO); await shot("guns")
	for g in props: g.queue_free()
	var gm := MeshInstance3D.new(); gm.mesh = M.gun(env("GUN", "rifle")); M.skin(gm, sk_); w.add_child(gm); gm.rotation.y = PI / 2; c.position = Vector3(0, 0.12, -1.25); c.look_at(Vector3(0.10, 0, 0)); await shot("gun1"); quit()
func shot(n: String) -> void:
	for k in 6: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(env("SHEET", ".") + "/" + n + ".png")
