extends SceneTree
## Dev only: what a robot does with its body, one of each, like the action sheets.   KIND=xeno SHEET=<folder> tool/gs.sh 2000x1100 dev/poses.gd [names]
## A pose: velocity in its own space, on the ground, pitch, sliding, wall (side), then what else is so.
const P := {
	"run": {v = Vector3(0, 0, -9.0)}, "stride": {v = Vector3(0, 0, -9.0), rush = true}, "jump": {v = Vector3(0, 3.2, -7.7), air = true}, "fall": {v = Vector3(0, -5.0, -7.7), air = true}, "wallrun": {v = Vector3(0, 0, -7.0), air = true, wall = -1.0}, "wallright": {v = Vector3(0, 0, -7.0), air = true, wall = 1.0, front = true}, "walljump": {v = Vector3(4.5, 5.0, -5.0), air = true, leap = 0.10, front = true},
	"slide": {v = Vector3(0, 0, -9.0), slide = true}, "haul": {v = Vector3(0, 5.0, -1.5), air = true, haul = true}, "throw": {toss = 0.80}, "reload": {load = 0.30}, "stand": {}, "heavy": {hold = "missile"}, "heavyrun": {hold = "missile", v = Vector3(0, 0, -7.7)}, "pistolrun": {hold = "pistol", v = Vector3(0, 0, -7.7)}, "pistoljump": {hold = "pistol", v = Vector3(0, 3.2, -7.0), air = true}, "crouch": {duck = 1.0}, "crouchwalk": {duck = 1.0, v = Vector3(0, 0, -3.3)}, "crouchaim": {duck = 1.0, tense = true},
	"hop": {limp = 0, v = Vector3(0, 0, -4.5), hold = "rifle"}, "hopstand": {limp = 0, front = true}, "onearm": {hold = "pistol", armless = 1, front = true}, "noarms": {armless = 2, front = true}, "noarmsrun": {armless = 2, v = Vector3(0, 0, -7.7)}, "crawl": {crawl = 1.0, lost = 0, v = Vector3(0, 0, -0.9)}, "hopleft": {limp = 1, v = Vector3(0, 0, -4.5)}}
var w := Node3D.new()
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func box(p: Vector3, s: Vector3, c: Color) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = s; b.add_child(cs); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = s; var mt := StandardMaterial3D.new(); mt.albedo_color = c; mt.roughness = 0.9; m.material_override = mt; b.add_child(m); b.position = p; w.add_child(b)
func go() -> void:
	var Df: GDScript = load("res://src/defs.gd"); root.add_child(w); var names := OS.get_cmdline_user_args(); if names.is_empty(): names = PackedStringArray(P.keys())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("24384a"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aab6c4"); e.ambient_light_energy = 0.9; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.ssao_enabled = true; var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 28, 0); s.light_energy = 1.7; s.shadow_enabled = true; s.directional_shadow_max_distance = 40.0; w.add_child(s)
	var n := names.size(); var per := int(env("PER", "8")); var rows := ceili(n / float(per)); var c := Camera3D.new(); w.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; root.msaa_3d = Viewport.MSAA_4X; var gap := 1.75; var tall := 2.45; c.size = maxf(rows * tall, per * gap * root.size.y / float(root.size.x)); c.keep_aspect = Camera3D.KEEP_HEIGHT; c.position = Vector3(0, -(rows - 1) * tall * 0.5 + 1.0 + 1.6, 20); c.look_at(Vector3(0, -(rows - 1) * tall * 0.5 + 1.0, 0)); c.current = true
	var rigs := []; var kind := env("KIND", "anthro")
	for i in n:
		var q: Dictionary = P[names[i]]; var at := Vector3((i % per - (per - 1) * 0.5) * gap, -(i / per) * tall, 0); var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; w.add_child(rig); rig.build(load("res://dev/look.gd").full(kind + ":" + env("SET", "base"))); var id: String = q.get("hold", "rifle"); rig.hold(id, Df.SKINS[kind].factory, {make = kind, sight = Df.sight(id, "dot")}); rig.live = true
		rig.position = at + Vector3(0, 0.55 if q.get("air", false) else 0.0, 0); rig.rotation.y = float(env("YAW", str(PI + 0.55 if q.get("front", false) else -PI * 0.5 - 0.42))); box(at - Vector3(0, 0.05, 0), Vector3(gap * 0.94, 0.1, 1.6), Color("31475c")); rigs.append([rig, q])
		var side: float = q.get("wall", -1.0 if q.has("leap") else 0.0); if side != 0.0: var X: Vector3 = rig.basis.x * side; var b := StaticBody3D.new(); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = Vector3(0.06, 1.9, 1.3); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.55, 0.62, 0.68, 0.45); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override = mt; b.add_child(m); b.basis = rig.basis; b.position = rig.position + X * 0.45 + Vector3(0, 0.7, 0); w.add_child(b)
	for t in 80:
		await physics_frame; await process_frame
		for r: Array in rigs:
			var rig: Node3D = r[0]; var q: Dictionary = r[1]; var v: Vector3 = q.get("v", Vector3.ZERO); rig.rush = q.get("rush", false); rig.crawl = q.get("crawl", 0.0); rig.beat = fposmod(t / 60.0 * 1.1, 1.0)
			if t == 0: rig.sever(q.get("limp", -1), q.get("lost", -1)); rig.unhand(q.get("armless", 0))
			if q.has("toss"): rig._toss = q.toss
			if q.has("load"): rig.loading = q.load
			for k: String in ["haul", "duck"]: if q.has(k) and k in rig: rig.set(k, q[k])
			if q.has("leap") and "leapt" in rig: rig.leapt = q.leap; rig.leap_side = -1.0
			rig._skip = 0.0; rig._closet = 1.0; rig._close = true; rig._ph = fposmod(float(env("PH", "0.12")) - 1.0 / 60.0 * Vector2(v.x, v.z).length() / rig.stride_at(Vector2(v.x, v.z).length()), 1.0) if t > 60 else rig._ph; rig.animate(1.0 / 60.0, v, not q.get("air", false), 0.0, q.get("slide", false), q.get("wall", 0.0))
	await process_frame; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.save_png(env("SHEET", "/tmp") + "/poses_%s%s.png" % [kind, env("TAG", "")]); print("POSES ", names); quit()
