extends SceneTree
## Dev only: the models an illustrator works from: single robots and pairs in hard, coloured studio light on nothing at all.
## OUT=<folder> [ONLY=duel,…] tool/gs.sh 1280x800 dev/cutouts.gd  -> cut_<name>.png with a clear background
const Look := preload("res://dev/look.gd")
## bots: [body, what it does, how far into it, where, which way it faces in degrees (0 away from us, 180 at us), what it holds]. key and rim: colours of the light from the front and from behind.
const CUTS := {
	"duel": {size = Vector2i(1500, 1700), cam = Vector3(0.0, 0.70, -6.0), look = Vector3(-0.10, 1.42, 0), fov = 31.0, bare = 1,
		bots = [["anthro:base", "RIPOSTE", 0.46, Vector3(0.42, 0, 0.0), 168.0, "hammer"], ["xeno:base", "REEL", 0.16, Vector3(-0.66, 0, 0.35), -112.0, ""]]},
	"anthro": {size = Vector2i(1300, 1300), cam = Vector3(0.55, 1.62, -2.1), look = Vector3(0.05, 1.63, 0), fov = 27.0, bots = [["anthro:base", "stand", 0, Vector3.ZERO, 205.0, ""]]},
	"head": {size = Vector2i(1100, 1100), cam = Vector3(-0.10, -0.12, -1.25), look = Vector3.ZERO, fov = 27.0, turn = Vector3(0.16, -0.40, 0.46), bots = [["xeno:base", "stand", 0, Vector3(0, -60, 0), 158.0, ""]]},
	"xeno": {size = Vector2i(1300, 1300), cam = Vector3(-0.75, 1.55, -2.1), look = Vector3(-0.02, 1.64, 0), fov = 27.0, bots = [["xeno:base", "stand", 0, Vector3.ZERO, 158.0, ""]]},
	"jump": {size = Vector2i(1200, 1200), cam = Vector3(0.0, 0.6, -5.4), look = Vector3(0, 1.05, 0), fov = 29.0, bots = [["xeno:scout", "jump", 0, Vector3.ZERO, 128.0, "rifle"]]},
	"run": {size = Vector2i(1200, 1200), cam = Vector3(0.0, 0.8, -5.4), look = Vector3(0, 1.0, 0), fov = 27.0, bots = [["anthro:scout", "run", 0, Vector3.ZERO, -128.0, "rifle"]]},
	"heavy": {size = Vector2i(1200, 1200), cam = Vector3(0.0, 0.7, -5.4), look = Vector3(0, 1.05, 0), fov = 27.0, bots = [["anthro:heavy", "stand", 0, Vector3.ZERO, 215.0, "missile"]]},
	"proto": {size = Vector2i(1200, 1200), cam = Vector3(0.0, 0.7, -5.4), look = Vector3(0, 1.05, 0), fov = 27.0, bots = [["xeno:proto", "run", 0, Vector3.ZERO, 135.0, "rifle"]]},
}
const MOVES := {"stand": {}, "jump": {v = Vector3(0, 3.2, -7.7), air = true}, "run": {v = Vector3(0, 0, -7.7)}}
var w: Node3D; var D: GDScript; var Df: GDScript
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func go() -> void:
	D = load("res://src/duel.gd"); Df = load("res://src/defs.gd"); for n: String in env("ONLY", ",".join(PackedStringArray(CUTS.keys()))).split(","): await cut(n, CUTS[n])
	quit()
func lamp(vp: Node, dir: Vector3, c: String, e: float, shade: bool) -> void:
	var l := DirectionalLight3D.new(); l.light_color = Color(c); l.light_energy = e; l.shadow_enabled = shade; l.directional_shadow_max_distance = 16.0; l.light_angular_distance = 0.5; vp.add_child(l); l.look_at_from_position(dir, Vector3.ZERO)
func cut(n: String, S: Dictionary) -> void:
	var vp := SubViewport.new(); vp.own_world_3d = true; vp.transparent_bg = true; vp.size = S.size; vp.msaa_3d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); w = Node3D.new(); vp.add_child(w)
	var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("7a5a9c"); e.ambient_light_energy = 0.55; var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("c85a28"); pm.sky_horizon_color = Color("ffd9a0"); pm.ground_horizon_color = Color("b0508a"); pm.ground_bottom_color = Color("3a2458"); sk.sky_material = pm; e.sky = sk; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.ssao_enabled = true; e.ssao_radius = 0.25; e.ssao_intensity = 3.0
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); lamp(w, Vector3(-3.0, 4.2, -4.0), "fff0d0", 2.6, true); lamp(w, Vector3(4.0, 1.6, 2.6), "ff5a9a", 2.2, false); lamp(w, Vector3(-3.4, 1.0, 3.6), "4ab8ff", 1.6, false)
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(60, 1, 60); b.add_child(cs); b.position.y = -0.5; w.add_child(b)
	var c := Camera3D.new(); c.fov = S.fov; w.add_child(c); c.position = S.cam; c.look_at(S.look); c.make_current(); for i in 5: await physics_frame
	var rigs := []
	for q: Array in S.bots: rigs.append(await bot(q))
	if S.has("bare"): rigs[S.bare].head.visible = false
	if S.has("turn"): # the head alone, on its way
		var h: MeshInstance3D = rigs[0].head; var m: MeshInstance3D = h.duplicate(); w.add_child(m); rigs[0].visible = false; var ab := h.get_aabb(); var b3 := Basis.from_euler(S.turn); m.global_transform = Transform3D(b3, -(b3 * ab.get_center()))
		for k: String in ["mud", "finish", "state", "paint_a", "paint_b", "team_c"]: var v: Variant = h.get_instance_shader_parameter(k); if v != null: m.set_instance_shader_parameter(k, v)
	for k in 30: await process_frame
	await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/cut_%s.png" % [env("OUT", "."), n]); print("CUT ", n, " ", vp.size); vp.free()
func bot(q: Array) -> Node3D:
	if q[1] == q[1].to_upper(): # a move of the fight
		var r: Node3D = load("res://src/robot.gd").new(); r.look_def = Look.full(q[0], "works"); r.cur = "mallet"; r.loadout = {melee = "hammer", blade = "works", make_hammer = "anthro"}; r.set_process(false); r.set_physics_process(false); w.add_child(r); r.set_process(false); r.set_physics_process(false); r.alive = true; r.position = q[3]; r.rotation.y = PI - deg_to_rad(float(q[4]))
		var g: Node3D = r.rig; g.hold(r.weapon_id(), {}, r.gear()); g.live = true; g.fight = r.duel; var d: RefCounted = r.duel; d.foe = r; if q[5] == "": g.gun.visible = false
		for i in 60: await process_frame; g.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
		d.act = D.get_script_constant_map()[q[1]]; d.t = 0.0; d.way = Vector3.FORWARD; var row: Dictionary = D.row(d.table(), d.act); var len_: float = float(row.up) + float(row.down) if row.size() else 1.6; var t := 0.0
		while t < len_ * float(q[2]): t += 1.0 / 240.0; d.t = t; g.animate(1.0 / 240.0, Vector3.ZERO, true, 0.0, false, 0.0)
		if g._wake: g._wake.visible = false
		return g
	var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; w.add_child(rig); rig.build(Look.full(q[0], "works")); var kind := String(q[0]).get_slice(":", 0); var M: Dictionary = MOVES[q[1]]; rig.position = q[3]; rig.rotation.y = PI - deg_to_rad(float(q[4])); if q[5] != "": rig.hold(q[5], Df.SKINS[kind].factory, {make = kind, sight = Df.sight(q[5], "dot")})
	else: rig.hold("rifle", {}, {}); rig.gun.visible = false; rig.calm = 1.0
	for t in 80: var v: Vector3 = M.get("v", Vector3.ZERO); await physics_frame; await process_frame; rig._ph = fposmod(0.12 - 1.0 / 60.0 * Vector2(v.x, v.z).length() / rig.stride_at(Vector2(v.x, v.z).length()), 1.0) if t > 60 else rig._ph; rig.animate(1.0 / 60.0, v, not M.get("air", false), 0.0, false, 0.0)
	return rig
