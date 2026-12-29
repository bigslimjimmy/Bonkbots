extends SceneTree
## Dev only: photographs how robots go, stage by stage from the side, like the damage sheet: one strip of five per sequence.
## SHEET=<folder> [WHAT=core,head,leg,crawl,rise,limb,run,stairs] [BODY=anthro:base] [DIR=back|front|left] gs.sh 640x720 dev/deaths.gd
const STAGES := { # seconds after the hit, then how far away and how high the camera looks
	"core": [[0.12, 3.6, 1.0], [0.21, 3.9, 1.0], [0.42, 4.9, 0.9], [1.7, 5.3, 0.45], [6.2, 5.3, 0.45]],
	"head": [[0.0, 2.2, 1.45], [0.10, 2.4, 1.5], [0.62, 4.2, 0.95], [1.62, 3.8, 0.6], [4.6, 4.2, 0.45]],
	"leg": [[0.02, 3.7, 0.9], [0.13, 3.7, 0.85], [0.30, 3.8, 0.7], [0.50, 4.0, 0.5], [1.45, 4.2, 0.45]],
	"limb": [[0.02, 3.7, 0.9], [0.16, 3.7, 0.9], [0.36, 4.0, 0.7], [0.8, 4.3, 0.5], [4.0, 4.3, 0.45]],
	"crawl": [[0.05, 3.7, 0.9], [0.26, 3.7, 0.7], [0.48, 3.7, 0.5], [1.55, 3.4, 0.4], [1.95, 3.4, 0.4]],
	"rise": [[1.0, 3.6, 0.5], [2.15, 3.6, 0.6], [2.35, 3.6, 0.8], [2.5, 3.6, 0.9], [2.9, 3.6, 0.9]]}
var w: Node3D; var c: Camera3D; var fx: Node3D; var arena: Node3D; var M: GDScript
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func solid(size: Vector3, xf: Transform3D, col: String) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = size; b.add_child(s); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = size; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(col); mt.roughness = 0.85; m.material_override = mt; b.add_child(m); w.add_child(b); b.transform = xf
func robot(body: String, gun: String) -> Node3D:
	var rig: Node3D = load("res://src/rig.gd").new(); w.add_child(rig); rig.build(load("res://dev/look.gd").full(body, "works", "ff8a30")); rig.hold(gun, {}, {make = body.get_slice(":", 0), sight = "dot"}); rig.live = true; return rig

func go() -> void:
	M = load("res://src/models.gd"); w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(env("BACK", "8d9297")); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0; e.glow_enabled = true; e.glow_intensity = 0.8; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.05; e.ssao_enabled = true; e.ssao_radius = 0.3
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 60, 0); s.light_energy = 1.8; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-20, 150, 0); r.light_color = Color("cfe0ff"); r.light_energy = 0.4; w.add_child(r)
	solid(Vector3(60, 1, 60), Transform3D(Basis(), Vector3(0, -0.5, 0)), "6d6a65"); c = Camera3D.new(); c.fov = 30; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X
	arena = load("res://src/arena.gd").new(); arena.grav = 21.0; arena.kind = "halls"; arena.cfg = {id = "studio", sun = "fff2e2", amb = "9aa0a6", amb_e = 0.9, style = "human"}; fx = load("res://src/fx.gd").new(); fx.arena = arena; w.add_child(fx)
	for i in 20: await physics_frame
	for what: String in env("WHAT", "core,head,leg,crawl").split(","):
		if what in ["run", "stairs", "slope"]: await gait(what)
		elif what in ["reload", "toss", "blow", "kick", "draw"]: await busy(what)
		else: await sequence(what)
	quit()

func look(d: float, h: float, at: Vector3) -> void: c.position = at + Vector3(d, 0.0, -d * 0.34) + Vector3(0, h + d * 0.10, 0); c.look_at(at + Vector3(0, h, 0))

func sequence(what: String) -> void:
	var rig := robot(env("BODY", "anthro:base"), "pistol" if what in ["crawl", "rise"] else "rifle"); var alive := what in ["crawl", "rise"]; var dir: Vector3 = {"back": Vector3(0.1, 0.0, 1), "front": Vector3(0, 0, -1), "left": Vector3(1, 0, 0.1), "right": Vector3(-1, 0, 0.2)}[env("DIR", "left" if what in ["crawl", "leg", "rise"] else "back")].normalized()
	var run := Vector3(0, 0, -float(env("RUN", "3.5" if what in ["leg", "crawl"] else "0"))); look(3.7, 0.9, Vector3.ZERO)
	for i in 40: await process_frame; rig.animate(0.016, run, true, 0.0, false, 0.0)
	var shots: Array[Image] = []; var t := 0.0; var flat := 0.0; var lost := false; var gone := false; var at := Vector3.ZERO; var last := Time.get_ticks_usec(); var st: Array = STAGES[what]
	while shots.size() < st.size():
		var n: Array = st[shots.size()]; var now := Time.get_ticks_usec(); var dt := minf((now - last) / 1e6, 0.034); last = now; t += dt; look(n[1], n[2], at if alive else mid())
		if not alive:
			if not gone: gone = true; fx.wreck(rig, run, what, dir); rig.visible = false; t = 0.0
		else:
			if not lost: lost = true; fx.wrecks.leg(rig, 0, run, dir); rig.sever(0)
			if what == "rise" and t > 2.0:
				if rig.lost >= 0: rig.sever(-1)
				flat = maxf(0.0, flat - dt / 0.7); rig.crawl = smoothstep(0.0, 1.0, flat)
			else:
				var was := flat; flat = minf(1.0, flat + dt / 0.42); rig.crawl = flat * flat; if was < 1.0 and flat >= 1.0: fx.wrecks.thud(rig.global_position + Vector3(0, 0, -0.3), Vector3.UP, 1.0)
			var v := run * (1.0 - flat) if flat < 1.0 else Vector3(0, 0, -1.6 * (1.0 - 0.75 * sin((rig.beat - 0.02) * TAU))); if what == "rise" and t > 1.6: v = Vector3.ZERO
			if flat >= 1.0: rig.beat = fposmod(rig.beat + dt / 0.8, 1.0)
			at += v * dt; rig.position = at; rig.animate(dt, v, true, 0.10 if flat >= 1.0 else 0.0, false, 0.0)
			if flat > 0.8 and rig.lost >= 0:
				var k: Vector3 = rig.stump(0); if randf() < dt * 7.0: fx.wrecks.spit(k, Vector3(0, 0.6, 1).normalized(), Color("ffb060"))
				if randf() < dt * 8.0: fx.wrecks.arc(k, Vector3(randf_range(-0.6, 0.6), 0.6, 0.8).normalized(), 0.28, Color("8fd0ff"))
				fx.wrecks.plume(rig, at + Vector3(0, 0.34, 0.45), Vector3.UP, 0.62, false)
		await process_frame
		if t >= n[0]: await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	save(shots, what); rig.queue_free()
	for b in fx.wrecks.bodies: b.life = 0.0
	for q: Dictionary in fx.wrecks.loose: q.t = 0.0
	for q: Dictionary in fx.wrecks._sp: q.t = minf(q.t, 0.01)
	for i in 90: await process_frame

func mid() -> Vector3: # follow what is left, halfway between the halves
	if fx.wrecks.bodies.is_empty(): return Vector3.ZERO
	var b: Object = fx.wrecks.bodies.back(); var p: Vector3 = (b.p[13] + b.p[14]) * 0.5; return Vector3(p.x, 0, p.z)

func busy(what: String) -> void: # ten moments of what the arms do
	var gun := env("GUN", "rifle"); var rig := robot(env("BODY", "anthro:base"), gun); var sp := float(env("SPEED", "0")); var v := Vector3(0, 0, -sp); var shots: Array[Image] = []; var len_ := {reload = 2.0, toss = 0.62, blow = 0.44, kick = 0.30, draw = 0.34}[what] as float; look(3.0, 1.05, Vector3.ZERO)
	for i in 70: await process_frame; rig.animate(1.0 / 60.0, v, true, 0.0, false, 0.0)
	match what:
		"toss": rig.toss()
		"blow": rig.strike()
		"kick": rig.kick(float(env("KICK", "3.4")))
		"draw": rig.hold("smg"); rig.hold(gun)
	rig.dry = env("DRY", "") != ""; var t := 0.0
	for k in 10:
		while t < len_ * (k + 0.5) / 10.0: t += 1.0 / 120.0; rig.loading = t / len_ if what == "reload" else -1.0; rig.animate(1.0 / 120.0, v, true, 0.0, false, 0.0); if k % 4 == 0: await process_frame
		await process_frame; await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	save(shots, "%s_%s" % [what, env("NAME", "a")], 5); rig.queue_free()

func gait(what: String) -> void: # ten moments of one stride, or of walking up steps
	var rig := robot(env("BODY", "anthro:base"), env("GUN", "rifle")); rig.rush = env("RUSH", "") != ""; rig.easy = env("EASY", "") != ""; var sp := float(env("SPEED", "7.7")); var side := float(env("SIDE", "0")); var v := Vector3(sin(side), 0, -cos(side)) * sp; var shots: Array[Image] = []; var base := Vector3(0, 0, 8)
	if what == "stairs": for i in 5: solid(Vector3(2.0, 0.22 * (i + 1), 0.36), Transform3D(Basis(), Vector3(0, 0.11 * (i + 1), 6.0 - i * 0.36)), "8f8a84")
	if what == "slope": solid(Vector3(3, 0.4, 5), Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.62, 5.2)), "8f8a84")
	rig.position = base; look(3.9, 0.85, base); for i in 60: await process_frame; rig.animate(1.0 / 60.0, v if what == "run" else Vector3.ZERO, true, 0.0, false, 0.0)
	for k in 10:
		if what != "run": # stand at ten places on the way up, letting the feet settle
			rig.position = base + Vector3(0, 0, -0.42 * k); await physics_frame; var h := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(rig.position + Vector3.UP * 3, rig.position - Vector3.UP, 1)); rig.position.y = h.position.y; rig.rotation.y = 0.5 if k % 2 else 0.0
			for i in 40: await process_frame; rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
			look(3.6, 0.75, rig.position)
		else: 
			var one: float = rig.stride_at(sp) / sp / 10.0 / 4.0; for i in 4: await process_frame; rig.animate(one, v, true, 0.0, false, 0.0)
		await process_frame; await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	save(shots, "%s_%s" % [what, env("NAME", "a")], 5); rig.queue_free()

func save(l: Array[Image], n: String, cols := 5) -> void:
	var a := l[0].get_width(); var b := l[0].get_height(); var o := Image.create(a * cols, b * int(ceilf(l.size() / float(cols))), false, Image.FORMAT_RGB8)
	for i in l.size(): l[i].convert(Image.FORMAT_RGB8); o.blit_rect(l[i], Rect2i(0, 0, a, b), Vector2i(i % cols * a, i / cols * b))
	o.save_png("%s/%s.png" % [env("SHEET", "."), n]); print("DEATHS ", n)
