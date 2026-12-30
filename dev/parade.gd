extends SceneTree
## Dev only: all five sets of a kind in a row, arms hanging, seen without perspective, with lines at the crown, shoulders, hips and knees
## of the base set, to see whether they share its proportions.   SHEET=<folder> [SETS=base,scout] [PAINT=works] tool/gs.sh 2200x960 dev/parade.gd
const Look := preload("res://dev/look.gd")
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func stand(rig: Node3D, kind: String) -> void:
	rig.calm = 1.0; rig.live = false; rig.hold("rifle", {}, {}); for i in 90: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	rig.gun.visible = false; if rig.stem == null: rig.head.basis = Basis()
	for i in 2:
		var s := i * 2 - 1.0; var A: Basis = (rig.aim.global_transform.basis as Basis).orthonormalized().inverse() * rig.global_basis; rig.arms[i][0].basis = A * Basis(Vector3.BACK, s * 0.12) * Basis(Vector3.RIGHT, -0.06); rig.arms[i][1].basis = Basis(Vector3.RIGHT, 0.26)
		if kind == "anthro": for j in 3: rig.legs[i][j].basis = Basis(Vector3.BACK, s * 0.05) if j == 0 else (Basis() if j == 1 else Basis(Vector3.BACK, -s * 0.05))
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var w := Node3D.new(); root.add_child(w); root.msaa_3d = Viewport.MSAA_4X; var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("8b8f92"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.glow_enabled = true; e.ssao_enabled = true; e.ssao_radius = 0.3
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 150, 0); s.light_energy = 1.5; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 20.0; w.add_child(s)
	var c := Camera3D.new(); w.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.30; c.position = Vector3(0, 1.04, -8.0); c.rotation.y = PI; var sets := env("SETS", ",".join(PackedStringArray(M.SETS))).split(",")
	for kind: String in env("KIND", "anthro,xeno").split(","):
		var rigs := []; var gap := 1.05; var q: Dictionary = M.frame(M.whole(kind)); var knee: float = q.hips - q.thigh
		var bars := []
		for y: float in [0.0, knee, q.hips, q.hips + 0.04 + q.aim, q.height]: var b := MeshInstance3D.new(); b.mesh = BoxMesh.new(); b.mesh.size = Vector3(8, 0.004, 0.004); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("d8e4ea"); b.material_override = m; b.position = Vector3(0, y, 1.6); w.add_child(b); bars.append(b)
		for i in sets.size(): var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; w.add_child(rig); rig.build(Look.full("%s:%s" % [kind, sets[i]], env("PAINT", "works"))); stand(rig, kind); rig.position.x = ((sets.size() - 1) * 0.5 - i) * gap; rigs.append(rig)
		for v: Array in [["front", 0.0], ["side", PI / 2], ["three", 0.6]]:
			for r: Node3D in rigs: r.rotation.y = v[1]
			for k in 6: await process_frame
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%s.png" % [env("SHEET", "."), kind, v[0]])
		for r: Node3D in rigs: r.free()
		for b: Node3D in bars: b.free()
	quit()
