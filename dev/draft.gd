extends SceneTree
## Dev only: parts straight from the modelling scripts, not baked, laid out like the armory sheet. Takes seconds.
## SHEET=<folder> tool/gs.sh 1600x1000 dev/draft.gd      SETS=anthro:base,anthro:scout  ROWS=head,torso,arms,legs  YAW=0.6  PAINT=works  OUT=draft  ZOOM=1
const Bench := preload("res://dev/bench.gd"); const Look := preload("res://dev/look.gd")
var M: GDScript; var Bots: GDScript; var made := {}
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
var _n := 0; var busy := false
func _process(_d: float) -> bool: _n += 1; return _n > 90 and not busy # a script error must not leave the engine running
func _initialize() -> void: go.call_deferred()
func got(kind: String, set_: String, what: String, left: bool) -> Mesh:
	if env("BAKED", "") != "": return M.part(kind, set_, what + ("" if what in ["head", "torso", "neck", "pelvis"] else ("_l" if left else "_r")))
	var id := "%s %s %s %s" % [kind, set_, what, left]; if made.has(id): return made[id]
	var b = Bots.part(kind, set_, what, left)[0]; print("DRAFT %-28s %6d" % [id, b.v.size() / 3]); made[id] = (b.mirrored() if left else b).done(); return made[id]
func wear(o: Dictionary) -> void:
	var id := "SK_Bot_%s%s_"; for e: Array in [["head", o.head], ["torso", o.torso], ["neck", o.torso], ["pelvis", o.legs]]: if e[0] != "neck" or o.kind == "xeno": M._got[id % [String(o.kind).capitalize(), String(e[1]).capitalize()] + e[0]] = got(o.kind, e[1], e[0], false)
	for l: String in ["armu", "arml", "legu", "legl", "foot"] + (["meta"] if o.kind == "xeno" else ["pad"]): for q in 2: var s: String = o.arms if l.begins_with("arm") or l == "pad" else o.legs; M._got[id % [String(o.kind).capitalize(), s.capitalize()] + l + ["_l", "_r"][q]] = got(o.kind, s, l, q == 0)
func go() -> void:
	M = load("res://src/models.gd"); if env("BAKED", "") == "": Bots = load("res://dev/forge_bots.gd")
	var w := Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("b8c4cc"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("7a8890"); pm.ground_bottom_color = Color("2c3a42"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("1d3b48"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ssao_enabled = true; e.ssao_radius = 0.06; e.ssao_intensity = 3.0
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 205, 0); s.light_energy = 1.5; s.shadow_enabled = true; s.directional_shadow_max_distance = 20.0; w.add_child(s); var f := DirectionalLight3D.new(); f.rotation_degrees = Vector3(-10, 95, 0); f.light_energy = 0.35; w.add_child(f)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; var S := env("SETS", "anthro:base").split(","); var Q := env("ROWS", "head,torso,arms,legs").split(","); var yaw := float(env("YAW", "0.6")); var z := float(env("ZOOM", "1"))
	var H := {"head": 0.46, "torso": 0.66, "arms": 0.80, "legs": 1.18, "body": 2.0}; var MID := {"head": 0.10, "torso": 0.26, "arms": -0.22, "legs": -0.44, "body": 0.95}
	var W := root.size; c.size = 1.0; c.position = Vector3(0, 0, -10); c.rotation.y = PI; var asp := W.x / float(W.y); var cw := asp / S.size(); var ch := 1.0 / Q.size()
	for i in S.size():
		for j in Q.size():
			var o := Look.full(S[i], env("PAINT", "works")); var n: Node3D
			if Q[j] == "body":
				if env("BAKED", "") == "": wear(o)
				n = load("res://src/rig.gd").new(); w.add_child(n); n.build(o); n.calm = 1.0; n.hold(OS.get_environment("HOLD") if OS.has_environment("HOLD") else "rifle", {}, {make = o.kind, sight = "dot"})
				for k_ in 8: n.animate(0.1, Vector3.ZERO, true, 0.0, false, 0.0)
			else: n = Bench.row(M, o, Q[j], got); w.add_child(n)
			var turn := -yaw if not (Q[j] == "arms") else (1.30 if o.kind == "anthro" else -1.30) + float(env("ATURN", "0")); if env("YAW", "") == "" and Q[j] == "legs": turn = -0.45
			var k := minf(ch / H[Q[j]], cw / (H[Q[j]] * 0.95)) * z; n.transform = Transform3D(Basis.from_euler(Vector3(float(env("PITCH", "-0.10")), 0, 0)) * Basis.from_euler(Vector3(0, turn, 0)), Vector3.ZERO).scaled(Vector3.ONE * k)
			n.position = Vector3(asp * 0.5 - (i + 0.5) * cw, 0.5 - (j + 0.5) * ch, 0) - n.transform.basis * Vector3(0, MID[Q[j]], 0)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [env("SHEET", "/tmp"), env("OUT", "draft")]); quit()
