extends SceneTree
## Dev only: a robot on the turntable, posed like the owner's sheet (requests/2026-12-30-turnaround.jpg): front, rear and side without
## perspective, arms down and up, 600 pixels to the metre, the ground 60 pixels above the lower edge.
##   SHEET=<folder> BODY=anthro:base,xeno:base [PAINT=works] [CROP=1 a plain key colour, for tool/sil.py] tool/gs.sh 1200x1280 dev/turn.gd
const Look := preload("res://dev/look.gd")
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
func _initialize() -> void: go.call_deferred()
func pose(rig: Node3D, kind: String, up: bool) -> void:
	rig.gun.visible = false; var R: Dictionary = rig.R
	rig.torso.basis = Basis(); if rig.stem: rig.stem.basis = Basis()
	rig.hips.basis = Basis(); rig.hips.position = Vector3(0, R.hips, 0); rig.head.global_basis = rig.global_basis
	for i in 2:
		var s := i * 2 - 1.0; var A: Basis = rig.arms[i][0].get_parent().global_basis.orthonormalized().inverse() * rig.global_basis.orthonormalized()
		rig.arms[i][0].basis = A * (Basis(Vector3.BACK, s * PI * 0.5) if up else Basis(Vector3.BACK, s * 0.30) * Basis(Vector3.RIGHT, -0.14)); rig.arms[i][1].basis = Basis() if up else Basis(Vector3.BACK, -s * 0.16) * Basis(Vector3.RIGHT, 0.40)
		if kind == "anthro": # legs a little apart, toes out, the shin leaning back
			var out := Basis(Vector3.UP, -s * 0.22); rig.legs[i][0].basis = Basis(Vector3.BACK, s * 0.078) * out; rig.legs[i][1].basis = Basis(Vector3.RIGHT, -0.13); rig.legs[i][2].basis = (rig.legs[i][0].basis * rig.legs[i][1].basis).inverse() * out
		else: rig._leg(i, Vector3(s * 0.246, R.sole, 0.026), Vector3(s * 0.12, 0.10, -1), Basis(Vector3.UP, -s * 0.20))
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var w := Node3D.new(); root.add_child(w); root.msaa_3d = Viewport.MSAA_4X; var crop := env("CROP", "") != ""; var e := Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("ff00c8") if crop else Color("55585a"); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR if crop else Environment.TONE_MAPPER_ACES; e.ssao_enabled = not crop; e.ssao_radius = 0.3
	var we := WorldEnvironment.new(); we.environment = e; w.add_child(we); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 150, 0); s.light_energy = 1.5; s.light_color = Color("fff2e2"); s.shadow_enabled = true; s.directional_shadow_max_distance = 20.0; w.add_child(s)
	for i in 12: await process_frame # until the window has its size
	var size := root.get_texture().get_image().get_size(); var c := Camera3D.new(); w.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = size.y / 600.0; c.position = Vector3(0, c.size * 0.5 - 0.1, -8.0); c.rotation.y = PI
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	if env("FROM", ""): for f: String in DirAccess.get_files_at(env("FROM", "")): M._got[f.get_basename()] = load(env("FROM", "").path_join(f)) # unbaked parts of dev/fresh.gd
	for body: String in env("BODY", "anthro:base,xeno:base").split(","):
		var kind := body.get_slice(":", 0); var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; w.add_child(rig); rig.build(Look.full(body, env("PAINT", "works"))); rig.calm = 1.0; rig.live = false; rig.hold("rifle", {}, {})
		for i in 30: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
		for up: bool in [false, true]:
			for v: Array in [["front", 0.0], ["rear", PI], ["side", -PI / 2]]:
				rig.rotation.y = v[1]; pose(rig, kind, up)
				for k in 5: await process_frame; pose(rig, kind, up)
				await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%s%s.png" % [env("SHEET", "."), body.replace(":", "_"), v[0], "_up" if up else ""])
		rig.free()
	quit()
