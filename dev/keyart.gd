extends SceneTree
## Dev only: the picture on the box. Real robots in the real garden above the clouds, held still in the middle of a swing.
## OUT=<folder> SHOT=box,wide,hero tool/gs.sh <size> dev/keyart.gd      then dev/wordmark.gd and dev/keyart.sh put the name on
const Look := preload("res://dev/look.gd")
## bots: [body, move, how far into it 0..1, metres right, metres on, which way it faces (0 away from us), weapon, make]. head: [metres right, up, on, turn, tip, roll] of the one that comes off.
const SHOTS := {
	"box": {at = Vector3(-20.5, 0, -14.5), face = 342.0, cam = Vector3(0.0, 0.62, -4.3), look = Vector3(0.05, 1.16, 0), fov = 42.0, roll = 4.0,
		bots = [["anthro:base", "RIPOSTE", 0.46, -0.42, 0.10, 170.0, "hammer", "anthro"], ["xeno:base", "REEL", 0.16, 0.55, 0.60, -110.0, "", ""]], head = [0.34, 1.79, -1.50, 200.0, -12.0, 24.0]},
	"wide": {at = Vector3(-20.5, 0, -14.5), face = 338.0, cam = Vector3(-0.15, 0.95, -4.4), look = Vector3(-0.75, 1.36, 0), fov = 34.0, roll = 3.0,
		bots = [["anthro:base", "RIPOSTE", 0.46, 0.05, 0.10, 170.0, "hammer", "anthro"], ["xeno:base", "REEL", 0.16, 1.10, 0.60, -110.0, "", ""]], head = [0.98, 1.86, -1.0, 200.0, -12.0, 24.0]},
	"hero": {at = Vector3(-20.5, 0, -14.5), face = 338.0, cam = Vector3(0.0, 0.90, -4.7), look = Vector3(-0.15, 1.44, 0), fov = 32.0, roll = 2.0,
		bots = [["anthro:base", "RIPOSTE", 0.46, 0.35, 0.10, 170.0, "hammer", "anthro"], ["xeno:base", "REEL", 0.16, 1.45, 0.60, -110.0, "", ""]], head = [1.30, 2.12, -0.8, 200.0, -12.0, 24.0]},
}
var w: Node3D; var c: Camera3D; var A: Node3D; var D: GDScript
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func go() -> void:
	D = load("res://src/duel.gd"); var Df: GDScript = load("res://src/defs.gd"); A = load("res://src/arena.gd").new(); root.add_child(A); var cfg: Dictionary = (Df.MAPS[13] as Dictionary).duplicate(true); cfg.clouds = float(env("CLOUDS", "0.16")); cfg.fog = 0.0010; cfg.sky[0] = "2a62b4"; cfg.sky[1] = "e8bccb"; cfg.aerial = 0.25; cfg.backs.remove_at(4); A.setup(cfg); root.msaa_3d = Viewport.MSAA_8X
	c = Camera3D.new(); c.far = 1600.0; c.near = 0.05; root.add_child(c); c.make_current(); for i in 20: await physics_frame
	for n: String in env("SHOT", "box").split(","):
		var i := 0
		for f: String in env("TRY", "").split(";"): # how far into the blow, which way it faces, the bearing;…
			var S: Dictionary = SHOTS[n].duplicate(true)
			if f != "": var q := f.split_floats(","); S.bots[0][2] = q[0]; S.bots[0][5] = q[1]; S.face = q[2]
			await shot(n + ("" if f == "" else "_%d" % i), S); i += 1
	quit()
func ground(p: Vector3) -> float: return A.height(p.x, p.z)
func shot(n: String, S: Dictionary) -> void:
	w = Node3D.new(); root.add_child(w); var o: Vector3 = S.at; o.y = ground(o); var B := Basis(Vector3.UP, PI + deg_to_rad(S.face)) # -z of it looks along the bearing
	var P := func(q: Vector3) -> Vector3: return o + B * Vector3(q.x, q.y, -q.z)
	c.fov = S.fov; c.position = P.call(S.cam); c.look_at(P.call(S.look)); c.rotate_object_local(Vector3.BACK, deg_to_rad(S.roll)); var rigs := []
	for q: Array in S.bots:
		var r: Node3D = load("res://src/robot.gd").new(); r.look_def = Look.full(q[0], S.get("paint", "works")); r.cur = "mallet"; r.loadout = {melee = "hammer", blade = "works"}; if q[7] != "": r.loadout.make_hammer = q[7]
		r.set_process(false); r.set_physics_process(false); w.add_child(r); r.set_process(false); r.set_physics_process(false); r.alive = true; var at: Vector3 = P.call(Vector3(q[3], 0, q[4])); at.y = ground(at); r.global_position = at; r.basis = B * Basis(Vector3.UP, deg_to_rad(-float(q[5])))
		var rig: Node3D = r.rig; rig.hold(r.weapon_id(), {}, r.gear()); rig.live = true; rig.fight = r.duel; var d: RefCounted = r.duel; d.foe = r; if q[6] == "": rig.gun.visible = false
		for i in 60: await process_frame; rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
		d.act = D.get_script_constant_map()[q[1]]; d.t = 0.0; d.way = Vector3.FORWARD; var row: Dictionary = D.row(d.table(), d.act); var len_: float = float(row.up) + float(row.down) if row.size() else 1.6; var t := 0.0
		while t < len_ * float(q[2]): t += 1.0 / 240.0; d.t = t; rig.animate(1.0 / 240.0, Vector3.ZERO, true, 0.0, false, 0.0)
		if rig._wake: rig._wake.visible = false # from here the streak behind the hammer is only a pale blot
		rigs.append(rig)
	if S.has("head"): pop(rigs[1], P, B, S.head)
	lamps(P, S)
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	for k in 40: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [env("OUT", "."), n]); print("KEYART ", n, " ", root.size); w.free()
## Off it comes: the head itself in the air, sparks from the neck, and what a head trails behind it.
func pop(rig: Node3D, P: Callable, B: Basis, h: Array) -> void:
	var neck: Vector3 = rig.head.global_position; var m: MeshInstance3D = rig.head.duplicate(); rig.head.visible = false; w.add_child(m); m.global_transform = Transform3D(B * Basis.from_euler(Vector3(deg_to_rad(h[4]), deg_to_rad(-float(h[3])), deg_to_rad(h[5]))), P.call(Vector3(h[0], h[1], h[2])))
	for k: String in ["mud", "finish", "state", "paint_a", "paint_b", "team_c"]: var v: Variant = rig.head.get_instance_shader_parameter(k); if v != null: m.set_instance_shader_parameter(k, v)
	var R := RandomNumberGenerator.new(); R.seed = int(env("SEED", "4")); var to: Vector3 = (m.global_position - neck).normalized()
	for i in 80: # sparks
		var d := (to * 0.9 + Vector3(R.randfn(0, 0.55), R.randfn(0.15, 0.55), R.randfn(0, 0.55))).normalized(); var far := absf(R.randfn(0.0, 0.75)) + 0.08; var q := MeshInstance3D.new(); q.mesh = BoxMesh.new(); var s := R.randf_range(0.004, 0.010); q.mesh.size = Vector3(s, s, R.randf_range(0.03, 0.16)); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(2.6, 1.5, 0.55) if R.randf() < 0.75 else Color(1.5, 0.9, 2.8); q.material_override = mt; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.add_child(q); var p := neck + d * far + Vector3.DOWN * far * far * 0.25; q.look_at_from_position(p, p + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	var L := OmniLight3D.new(); L.light_color = Color("ffb066"); L.light_energy = 1.2; L.omni_range = 3.2; w.add_child(L); L.global_position = neck + Vector3.UP * 0.1
func lamps(P: Callable, S: Dictionary) -> void: # what a photographer would bring: a warm light from the front left, a cool one from behind right
	for q: Array in S.get("lamps", [[Vector3(-3.2, 3.4, -4.2), "fff0dc", 9.0], [Vector3(3.6, 2.6, -2.6), "cfe0ff", 4.0]]):
		var s := SpotLight3D.new(); s.light_color = Color(q[1]); s.light_energy = q[2]; s.spot_range = 14.0; s.spot_angle = 32.0; s.spot_angle_attenuation = 0.6; s.shadow_enabled = true; w.add_child(s); s.position = P.call(q[0]); s.look_at(P.call(Vector3(0, 1.2, 0)))
