extends SceneTree
## Dev only: portraits of every body, head and weapon on a grey sweep, like the reference sheets.
## SHEET=<folder> tool/gs.sh 1600x1000 dev/studio.gd      Everything below is optional:
## SHOTS=robots,back,side,body,torso,hands,legs,feet,heads,swap,guns,gun1,mood,wear,sleeve   BODY=anthro:scout,xeno:base   TURN RUN CALM SKIN HOLD GUN MAKE SIGHT SIDE SUN PAINT
var w: Node3D; var c: Camera3D; var M: GDScript; var Df: GDScript
const Look := preload("res://dev/look.gd")
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func want(n: String) -> bool: return n in env("SHOTS", "robots,back,side,body,torso,hands,legs,feet,heads,guns,gun1").split(",")
func bot(b: String, i := 0) -> Node3D:
	var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = env("CLEAN", "") != ""; w.add_child(rig); var h := env("HOLD", "rifle").split(","); var g := h[i % h.size()]
	rig.build(Look.full(b, env("PAINT", "works"))); var k := b.get_slice(":", 0); rig.hold(g, Df.SKINS[k][env("SKIN", "factory")], {make = env("MAKE", k), sight = Df.sight(g, env("SIGHT", "dot"))}); pose(rig); return rig
func pose(rig: Node3D) -> void: rig.calm = float(env("CALM", "0")); for k in 8: rig.animate(0.1, Vector3(0, 0, -float(env("RUN", "0"))), true, 0.0, false, 0.0)
func look(from: Vector3, to: Vector3, fov := 30.0) -> void: c.fov = fov; c.position = from; c.look_at(to)
func go() -> void:
	M = load("res://src/models.gd"); Df = load("res://src/defs.gd"); w = Node3D.new(); root.add_child(w); var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("8b8f92"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.ssao_enabled = true; e.ssao_radius = 0.3
	if env("SUN", "") != "": pm.sky_top_color = Color("3f6fae"); pm.sky_horizon_color = Color("cfd8de"); pm.ground_horizon_color = Color("a89878"); pm.ground_bottom_color = Color("6a5a40"); e.background_color = Color("8fa3b4"); e.ambient_light_energy = 0.6
	if env("DARK", "") != "": e.background_color = Color("202224"); e.ambient_light_energy = 0.12
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-42, 150, 0); s.light_energy = 0.25 if env("DARK", "") != "" else 1.5; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s); var r := DirectionalLight3D.new(); r.rotation_degrees = Vector3(-20, -60, 0); r.light_color = Color("cfe0ff"); r.light_energy = 0.1 if env("DARK", "") != "" else 0.5; w.add_child(r)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(30, 30); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("8d7a5e") if env("SUN", "") != "" else Color("6f6e6c"); fm.roughness = 0.8; fl.material_override = fm; w.add_child(fl)
	c = Camera3D.new(); w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; var rigs := []; var all := 0; var i := 0; var turn := float(env("TURN", "0"))
	var bodies: Array = Array(env("BODY", ",".join(PackedStringArray(Look.all()))).split(","))
	for b: String in bodies:
		var rig := bot(b, i); rigs.append(rig); rig.position.x = ((bodies.size() - 1) * 0.5 - i) * 1.02; rig.rotation.y = 0.35 + turn; i += 1; var tris := [0, 0, 0, 0]; var parts := ""
		for m in rig.meshes: var k := lods(m.mesh); parts += " %d" % k[0]; for q in 4: tris[q] += k[q]
		all += tris[0]; print("STUDIO %-14s triangles at LOD 0 to 3: %s   by part:%s" % [b, tris, parts])
	print("STUDIO average robot triangles at LOD 0: ", all / rigs.size()); var wide := look.bind(Vector3(0, 1.0, 0), 30.0); var dist := 6.6 * maxf(0.42, bodies.size() / 5.0)
	if want("robots"): wide.call(Vector3(0, 1.25, -dist)); await shot("robots")
	for v: Array in [["back", PI], ["side", PI / 2 - 0.35]]:
		if not want(v[0]): continue
		for g in rigs: g.rotation.y += v[1]
		wide.call(Vector3(0, 1.25, -dist)); await shot(v[0]); for g in rigs: g.rotation.y -= v[1]
	for q in rigs.size():
		var g: Node3D = rigs[q]; var b: String = String(bodies[q]).replace(":", "_").replace("/", "-"); var H: float = g.R.height; for o in rigs: o.visible = o == g
		var p := g.position; var n: Vector3 = g.arms[1][1].global_transform * Vector3(0, -0.30, 0); var n2: Vector3 = g.arms[0][1].global_transform * Vector3(0, -0.30, 0)
		if want("full"): for k in 4: g.rotation.y = [0.45, PI / 2, PI + 0.5, 0.0][k]; look(p + Vector3(0, 1.10, -5.2), p + Vector3(0, 1.0, 0), 27.0); await shot("full%d_%s" % [k, b])
		if want("body"): look(p + Vector3(-0.4, 1.15, -4.2), p + Vector3(0, H * 0.5, 0)); await shot("body_" + b)
		if want("torso"): look(p + Vector3(-0.35, H * 0.80, -2.2), p + Vector3(0, H * 0.70, 0), 26.0); await shot("torso_" + b)
		if want("muzzle"): var hd: Vector3 = g.head.global_position + g.global_basis * Vector3(0, 0.10, -0.03); for k in 2: look(hd + g.global_basis * [Vector3(-0.75, 0.05, -1.25), Vector3(1.4, 0.10, -0.10)][k], hd, 24.0); await shot("muzzle%d_%s" % [k, b])
		if want("face"): look(p + Vector3(-0.25, H * 0.92, -1.3), p + Vector3(0, H * 0.86, -0.08), 20.0); await shot("face_" + b)
		if want("skull"): for k in 4: g.rotation.y = [-0.80, PI / 2, 0.0, PI + 0.6][k]; var at_: Vector3 = g.head.global_position + Vector3(0, 0.07, 0); look(at_ + Vector3(0, 0.10, -2.2), at_, 21.0); await shot("skull%d_%s" % [k, b])
		if want("hands"): look((n + n2) * 0.5 + Vector3(-0.5, 0.05, -1.3), (n + n2) * 0.5, 30.0); await shot("hands_" + b)
		if want("legs"): look(p + Vector3(-0.3, H * 0.36, -2.3), p + Vector3(0, H * 0.24, 0)); await shot("legs_" + b)
		if want("feet"): look(p + Vector3(-0.35, 0.50, -1.35), p + Vector3(0, 0.14, 0)); await shot("feet_" + b)
	for g in rigs: g.queue_free()
	var props := []; i = 0
	if want("heads"):
		for h: String in Look.all(): var o := Look.full(h, env("PAINT", "works")); var m := prop(M.part(o.kind, o.head, "head"), [o.a[0], o.b[0], o.glow]); m.position = Vector3(0.84 - (i % 4) * 0.56, 1.62 - (i / 4) * 0.55, 0); m.rotation.y = -0.6 + turn; props.append(m); i += 1
		look(Vector3(0, 1.5, -3.2), Vector3(0, 1.45, 0)); await shot("heads"); for g in props: g.queue_free()
	if want("swap"): # any four parts together
		for k: String in ["anthro", "xeno"]:
			var Q: Array = M.SETS; props = []; i = 0
			for n_ in 6: var g := bot("%s:%s/%s/%s/%s" % [k, Q[(n_ * 3 + 4) % 5], Q[n_ % 5], Q[(n_ * 7 + 2) % 5], Q[(n_ * 4 + 3) % 5]]); g.position.x = 2.4 - i * 0.96; g.rotation.y = 0.35 + turn; props.append(g); i += 1
			look(Vector3(0, 1.15, -6.0), Vector3(0, 0.98, 0), 26.0); await shot("swap_" + k); for g in props: g.free()
	if want("mood"): # calm, enemy seen, hurt, about to go off; then damage in steps; then a hit
		for b: String in bodies:
			props = []; for q in 4: var g := bot(b, 0); g.position.x = 1.5 - q; g.rotation.y = 0.35 + turn; g.badge(Color(Df.TEAM_COL[q % 2])); g.mood(q); props.append(g)
			look(Vector3(0, 1.15, -4.4), Vector3(0, 0.98, 0)); await shot("mood_" + b.replace(":", "_"))
			for q in 4: props[q].mood(0 if q < 2 else 2); props[q].damage(q / 3.0)
			await shot("wear_" + b.replace(":", "_"))
			for q in 4: props[q].damage(0.0); props[q].mood(0)
			for q in 4: props[q].blip() if q % 2 else props[q].shield(0.8)
			await shot("blip_" + b.replace(":", "_"), 1); for g in props: g.free()
	i = 0; props = []; fl.visible = false
	if want("guns"): # both arsenals, one beside the other, each gun with its three sights in turn
		for g: String in ["rifle", "shotgun", "sniper", "lmg", "smg", "pistol", "magnum", "machpistol"]:
			for k: String in ["anthro", "xeno"]: var m := gun(g, k, Df.sight(g, ["iron", "dot", "holo"][i % 3])); m.position = Vector3(1.55 if k == "anthro" else 0.0, 1.05 - i * 0.30, 0); m.rotation.y = PI / 2 * float(env("SIDE", "1")); props.append(m)
			i += 1
		look(Vector3(0.8, 0, -4.6), Vector3(0.8, 0, 0)); await shot("guns"); for g in props: g.queue_free()
	if want("gun1"):
		for id: String in env("GUN", "rifle").split(","):
			var k := env("MAKE", "xeno" if id.begins_with("xeno_") else "anthro"); var gm := gun(id.trim_prefix("xeno_"), k, Df.sight(id.trim_prefix("xeno_"), env("SIGHT", "dot"))); gm.rotation.y = PI / 2 * float(env("SIDE", "1")); var small: bool = id.trim_prefix("xeno_") in Df.SIDES
			look(Vector3(0, 0.10, -0.62 if small else -1.45), Vector3(0.05 if small else (0.24 if id.ends_with("sniper") else 0.10), 0.0, 0)); await shot("gun1_%s_%s" % [k, id.trim_prefix("xeno_")]); gm.free()
	quit()
func gun(id: String, kind: String, sight: String) -> MeshInstance3D: var k: String = M.key(id, kind); var s_: Dictionary = Df.SKINS[kind][env("SKIN", "factory")]; var m := prop(M.gun(k), [s_.a, s_.b, s_.g]); M.fit(m, k, sight, true); return m
func prop(mesh: Mesh, l: Array) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = mesh; M.dress(m, l[0], l[1], l[2]); w.add_child(m); return m
func shot(n: String, wait := 6) -> void:
	for k in wait: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(env("SHEET", ".") + "/" + n + ".png")
func lods(m: Mesh) -> Array: # triangles at full detail and in the first three simpler versions; a part that runs out keeps its last one
	var o := [m.surface_get_array_index_len(0) / 3]; var wide: int = 4 if m.surface_get_array_len(0) > 65535 else 2
	for l: Dictionary in RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []): o.append(l.index_data.size() / wide / 3)
	while o.size() < 4: o.append(o[-1])
	return o.slice(0, 4)
