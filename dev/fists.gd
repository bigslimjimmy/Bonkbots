extends SceneTree
## Dev only: photographs the pilot's own hands on the mallet, ten moments of each move, with the HUD's corner marked.
## SHEET=<folder> [WHAT=carry,slash,…] [BODY=anthro:base] gs.sh 512x320 dev/fists.gd   Also prints the sharpest bend of each wrist, in degrees.
var w: Node3D; var c: Camera3D; var D: GDScript; var Df: GDScript
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func go() -> void:
	D = load("res://src/duel.gd"); Df = load("res://src/defs.gd"); w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d9297"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 40, 0); s.light_energy = 1.8; w.add_child(s)
	c = Camera3D.new(); c.fov = 72; c.near = 0.03; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; for i in 20: await physics_frame
	var u := CanvasLayer.new(); root.add_child(u); var z := root.get_visible_rect().size; var f := ReferenceRect.new(); f.border_color = Color("59d6d0"); f.editor_only = false; f.position = z * Vector2(0.705, 0.80); f.size = z * Vector2(0.24, 0.10); u.add_child(f)
	for what: String in env("WHAT", "carry,run,guard,parry,slash,backslash,smash,heavy,riposte,reel").split(","): await strip(what)
	quit()
func strip(what: String) -> void:
	var r: Node3D = load("res://src/robot.gd").new(); r.look_def = load("res://dev/look.gd").full(env("BODY", "anthro:base"), "works", "ff8a30"); r.cur = "mallet"; r.loadout = {melee = env("WITH", "mallet")}; r.skin = {a = Color("8a8f94"), b = Color("3a3d42"), g = Color("ff8a30")}; r.set_process(false); r.set_physics_process(false); w.add_child(r); root.get_node("Sfx").set_process(false) if root.has_node("Sfx") else null; r.set_process(false); r.set_physics_process(false); r.alive = true; r.visible = false; r.on_floor = true
	var h: Node3D = load("res://src/held.gd").new(r); c.add_child(h); var d: RefCounted = r.duel; var run := what == "run"; r.velocity = Vector3(0, 0, -7.7) if run else Vector3.ZERO; var bob := 0.0
	var acts := {slash = D.SLASH, backslash = D.BACKSLASH, smash = D.SMASH, heavy = D.HEAVY, riposte = D.RIPOSTE, guard = D.GUARD, parry = D.PARRY, dodge = D.DODGE, reel = D.REEL, carry = D.IDLE, clash = D.CLASH, flinch = D.FLINCH, block = D.BLOCK, run = D.IDLE, wind = D.WIND}
	for i in 90: h.place(1.0 / 60.0, Basis(), 72.0, 0.0, 0.0, 0.0, 0.0)
	if what == "heavy": d.act = D.WIND; for i in 50: r.wind = i / 50.0; h.place(1.0 / 60.0, Basis(), 72.0, 0.0, 0.0, 0.0, 0.0)
	d.act = acts[what]; d.t = 0.0; var row: Dictionary = D.row(d.table(), d.act); var len_: float = float(row.up) + float(row.down) if row.size() else {"reel": 1.2, "parry": 0.4, "clash": 0.4, "flinch": 0.4, "block": 0.3}.get(what, 0.6)
	var n := 10; var t := 0.0; var shots: Array[Image] = []; var worst := [0.0, 0.0]; var flip := [0.0, 0.0]; var was := [0.0, 0.0]
	for k in n:
		var to: float = float(row.up) * (0.35 + 0.65 * k / 5.0) if row.size() and k < 6 else (float(row.up) + float(row.down) * (k - 5) / 5.0 if row.size() else len_ * (k + 0.5) / n)
		while t < to:
			t += 1.0 / 120.0; d.t = t; bob += (PI * 7.7 / 1.9 / 120.0 if run else 0.0); h.place(1.0 / 120.0, Basis(), 72.0, 0.0, 0.0, 0.0, bob)
			for i in 2: var a: Skeleton3D = h.arms[i]; var bend: float = rad_to_deg(a.get_bone_pose(0).basis.y.normalized().angle_to(a.get_bone_pose(1).basis.y.normalized())); worst[i] = maxf(worst[i], bend); flip[i] = maxf(flip[i], absf(angle_difference(was[i], h._round[i])) if t > 0.02 else 0.0); was[i] = h._round[i]
		await process_frame; await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	var a := shots[0].get_width(); var b := shots[0].get_height(); var o := Image.create(a * 5, b * 2, false, Image.FORMAT_RGB8); for i in n: shots[i].convert(Image.FORMAT_RGB8); o.blit_rect(shots[i], Rect2i(0, 0, a, b), Vector2i((i % 5) * a, (i / 5) * b))
	o.save_png("%s/%s.png" % [env("SHEET", "."), what]); print("FISTS %-10s wrist bend at most: left %3d right %3d   quickest turn round the handle per 1/120 s: %3d %3d" % [what, worst[0], worst[1], rad_to_deg(flip[0]), rad_to_deg(flip[1])]); h.queue_free(); r.queue_free(); await process_frame
