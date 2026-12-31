extends SceneTree
## Dev only: photographs the moves of hand-to-hand fighting from the side, ten moments each.
## SHEET=<folder> [WHAT=slash,backslash,smash,heavy,riposte,guard,parry,dodge,side,reel,carry] [BODY=anthro:base] [WITH=hammer|sword] [MAKE=anthro|xeno] [DYE=<blade>] [VIEW=side|front|back] gs.sh 480x560 dev/spar.gd
var w: Node3D; var c: Camera3D; var D: GDScript; var Df: GDScript
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func go() -> void:
	D = load("res://src/duel.gd"); Df = load("res://src/defs.gd"); w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d9297"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 60, 0); s.light_energy = 1.8; s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s)
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(60, 1, 60); b.add_child(cs); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = Vector3(60, 1, 60); var mt := StandardMaterial3D.new(); mt.albedo_color = Color("6d6a65"); m.material_override = mt; b.add_child(m); b.position.y = -0.5; w.add_child(b)
	c = Camera3D.new(); c.fov = 30; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; for i in 20: await physics_frame
	for what: String in env("WHAT", "slash,backslash,smash,heavy,riposte,guard,dodge,side,reel,carry").split(","): await strip(what)
	quit()
func strip(what: String) -> void:
	var body := env("BODY", "anthro:base"); var r: Node3D = load("res://src/robot.gd").new(); r.look_def = load("res://dev/look.gd").full(body, "works", "ff8a30"); r.cur = "mallet"; r.loadout = {melee = env("WITH", "hammer"), blade = env("DYE", "works")}; if env("MAKE", "") != "": r.loadout["make_" + env("WITH", "hammer")] = env("MAKE", "")
	r.set_process(false); r.set_physics_process(false); w.add_child(r); r.set_process(false); r.set_physics_process(false); r.alive = true
	var rig: Node3D = r.rig; rig.hold(r.weapon_id(), {}, r.gear()); rig.live = true; rig.fight = r.duel; var d: RefCounted = r.duel; var sp := 0.0; var shots: Array[Image] = []
	var acts := {slash = D.SLASH, backslash = D.BACKSLASH, smash = D.SMASH, heavy = D.HEAVY, riposte = D.RIPOSTE, guard = D.GUARD, parry = D.PARRY, dodge = D.DODGE, side = D.DODGE, back = D.DODGE, reel = D.REEL, carry = D.IDLE, clash = D.CLASH, flinch = D.FLINCH, block = D.BLOCK, run = D.IDLE, sweep = D.SWEEP, chop = D.CHOP, poke = D.POKE, hew = D.HEW, hewback = D.HEWBACK, rise = D.RISE, cuthigh = D.SLASH, cutlow = D.SLASH}
	var V: Vector3 = {"side": Vector3(4.6, 1.5, -1.2), "front": Vector3(1.2, 1.5, -4.8), "back": Vector3(1.0, 1.9, 4.8)}[env("VIEW", "side")]; c.position = V; c.look_at(Vector3(0, 0.98, -0.3))
	d.foe = r if what not in ["carry", "run"] else null; rig.easy = what in ["carry", "run"]; sp = 7.7 if what == "run" else 0.0
	for i in 60: await process_frame; rig.animate(1.0 / 60.0, Vector3(0, 0, -sp), true, 0.0, false, 0.0)
	if what in ["backslash", "smash"]: d.act = D.SLASH; d.t = 0.0; for i in 24: d.t += 1.0 / 60.0; rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	var line_: int = {chop = 1, hew = 4, hewback = 3, rise = 2, cuthigh = 4, cutlow = 4, slash = int(env("LINE", "0"))}.get(what, 0); d.line = line_; if line_: for i in 40: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	if acts[what] in D.HEAVIES: d.act = D.WIND; for i in 50: r.wind = i / 50.0; rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	d.act = acts[what]; d.t = 0.0; d.tall = float(D.level(d.act)); d.line = {cuthigh = 1, cutlow = 2}.get(what, line_); d.way = {"side": Vector3.RIGHT, "back": Vector3(0, 0, 1)}.get(what, Vector3.FORWARD); var row: Dictionary = D.row(d.table(), d.act); var len_: float = float(row.up) + float(row.down) if row.size() else {"dodge": 0.60, "side": 0.60, "back": 0.6, "reel": 1.6, "parry": 0.4, "clash": 0.4, "flinch": 0.4, "block": 0.3}.get(what, 0.5)
	var n := 10; var t := 0.0; var bent := [0.0, 0.0]; var gap := [0.0, 0.0]; var twist := [0.0, 0.0]; var rnd := [0.0, 0.0]; var wrs: Array = [rig._round[0], rig._round[1]]; var at := [0, 0]; var over := [[0, 0, 0], [0, 0, 0]]
	var measure := func() -> void:
		for i in 2:
			var F: Transform3D = rig.arms[i][1].global_transform; var H: Transform3D = rig.hands[i].global_transform; var b := rad_to_deg(F.basis.y.normalized().angle_to(H.basis.y.normalized())); for e in 3: if b > 45.0 + e * 20.0: over[i][e] += 1
			if b > bent[i]: bent[i] = b; at[i] = int(d.t * 1000)
			gap[i] = maxf(gap[i], 1000.0 * H.origin.distance_to(F * Vector3(0, -float(rig.R.arml) * rig.WRIST, 0)))
			var hx := H.basis.x - F.basis.y * H.basis.x.dot(F.basis.y); twist[i] = maxf(twist[i], rad_to_deg(hx.angle_to(F.basis.x))); rnd[i] = maxf(rnd[i], rad_to_deg(absf(angle_difference(wrs[i], rig._round[i])))); wrs[i] = rig._round[i]
	for k in n:
		var to: float = float(row.up) * (0.35 + 0.65 * k / 5.0) if row.size() and k < 6 else (float(row.up) + float(row.down) * (k - 5) / 5.0 if row.size() else len_ * (k + 0.5) / n)
		while t < to:
			t += 1.0 / 120.0; d.t = t; if d.striking() and d.due() > 0.0: d._bend(1.0 / 120.0)
			if d.act == D.DODGE and t > 0.52: d.act = D.IDLE
			rig.animate(1.0 / 120.0, Vector3(0, 0, -sp), true, 0.0, false, 0.0); measure.call()
		await process_frame; await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	var a := shots[0].get_width(); var h := shots[0].get_height(); var o := Image.create(a * n, h, false, Image.FORMAT_RGB8); for i in n: shots[i].convert(Image.FORMAT_RGB8); o.blit_rect(shots[i], Rect2i(0, 0, a, h), Vector2i(i * a, 0))
	o.save_png("%s/%s.png" % [env("SHEET", "."), what]); print("SPAR %-10s of %3d steps over 45, 65, 85 degrees: l %-14s r %-14s wrist bend at most l %3d (%4d ms) r %3d (%4d ms)  gap mm l %3d r %3d   forearm to hand twist l %3d r %3d   turn a step l %3d r %3d" % [what, int(t * 120), over[0], over[1], bent[0], at[0], bent[1], at[1], gap[0], gap[1], twist[0], twist[1], rnd[0], rnd[1]]); r.queue_free(); await process_frame
