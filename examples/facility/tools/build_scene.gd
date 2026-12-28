extends SceneTree
## Builds facility.tscn, its materials and textures, and the input map. You only need this to start over:
##   godot --headless --path examples/facility --script tools/build_scene.gd
## Everything it makes is ordinary: open facility.tscn in the editor and change what you like.

const N := 1024
var root_: Node3D
var level: Node3D
var M := {}

func _initialize() -> void:
	for d: String in ["materials", "textures"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + d))
	_inputs(); _textures(); _materials(); _scene()
	print("built"); quit()

# ---------------------------------------------------------------- input map

func _inputs() -> void:
	var key := func(k: Key) -> InputEvent: var e := InputEventKey.new(); e.physical_keycode = k; return e
	var pad := func(b: JoyButton) -> InputEvent: var e := InputEventJoypadButton.new(); e.button_index = b; e.device = -1; return e
	var axis := func(a: JoyAxis, v: float) -> InputEvent: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; e.device = -1; return e
	var mouse := func(b: MouseButton) -> InputEvent: var e := InputEventMouseButton.new(); e.button_index = b; return e
	var map := {
		"move_left": [key.call(KEY_A), axis.call(JOY_AXIS_LEFT_X, -1.0)], "move_right": [key.call(KEY_D), axis.call(JOY_AXIS_LEFT_X, 1.0)],
		"move_forward": [key.call(KEY_W), axis.call(JOY_AXIS_LEFT_Y, -1.0)], "move_back": [key.call(KEY_S), axis.call(JOY_AXIS_LEFT_Y, 1.0)],
		"look_left": [axis.call(JOY_AXIS_RIGHT_X, -1.0)], "look_right": [axis.call(JOY_AXIS_RIGHT_X, 1.0)],
		"look_up": [axis.call(JOY_AXIS_RIGHT_Y, -1.0)], "look_down": [axis.call(JOY_AXIS_RIGHT_Y, 1.0)],
		"jump": [key.call(KEY_SPACE), pad.call(JOY_BUTTON_A)], "sprint": [key.call(KEY_SHIFT), pad.call(JOY_BUTTON_LEFT_STICK)],
		"fire": [mouse.call(MOUSE_BUTTON_LEFT), axis.call(JOY_AXIS_TRIGGER_RIGHT, 1.0)], "aim": [mouse.call(MOUSE_BUTTON_RIGHT), axis.call(JOY_AXIS_TRIGGER_LEFT, 1.0)],
	}
	for a: String in map:
		ProjectSettings.set_setting("input/" + a, {"deadzone": 0.12 if a.begins_with("move") or a.begins_with("look") else 0.4, "events": map[a]})
	ProjectSettings.save()

# ---------------------------------------------------------------- textures

func _noise(freq: float, oct: int, sd: int, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> PackedByteArray:
	var n := FastNoiseLite.new(); n.noise_type = kind; n.frequency = freq; n.fractal_octaves = oct; n.seed = sd
	return n.get_seamless_image(N, N).get_data()

func _keep(img: Image, name_: String, normal := false) -> void:
	if normal: img.bump_map_to_normal_map(6.0)
	img.generate_mipmaps(normal); ResourceSaver.save(ImageTexture.create_from_image(img), "res://textures/%s.res" % name_, ResourceSaver.FLAG_COMPRESS)

## Painted steel panels: seams, bolts, paint chipped to primer and metal along the edges, grime running down. 2 x 2 metres.
func _textures() -> void:
	var big := _noise(0.006, 5, 1); var fine := _noise(0.05, 4, 2); var chip := _noise(0.022, 5, 3); var drip := _noise(0.012, 3, 4)
	var col := Image.create(N, N, false, Image.FORMAT_RGB8); var orm := Image.create(N, N, false, Image.FORMAT_RGB8); var bump := Image.create(N, N, false, Image.FORMAT_L8)
	var paint := Color(0.42, 0.45, 0.42); var primer := Color(0.40, 0.21, 0.13); var steel := Color(0.56, 0.55, 0.53)
	var half := N / 2
	for y in N:
		for x in N:
			var i := y * N + x; var a := big[i] / 255.0; var f := fine[i] / 255.0; var c := chip[i] / 255.0
			var px := x % half; var py := y % N; var ex := mini(px, half - 1 - px); var ey := mini(py, N - 1 - py); var edge := mini(ex, ey) # distance to the seam, in pixels
			var bolt := Vector2(absf(ex - 26.0), absf(fmod(py + 0.0, N / 4.0) - N / 8.0)).length()
			var groove := 1.0 - smoothstep(2.0, 6.0, edge); var near := 1.0 - smoothstep(4.0, 60.0, edge)
			var wear := (c - 0.5) * 0.9 + (f - 0.5) * 0.35 + near * 0.42 + smoothstep(0.62, 0.80, a) * 0.20 # mostly along the edges, now and then a scuffed patch
			var bare := smoothstep(0.50, 0.58, wear); var prim := smoothstep(0.43, 0.50, wear)
			var run := drip[(y / 7) * N + x] / 255.0; var dirt := clampf(near * 0.35 + smoothstep(0.42, 0.85, run) * 0.45 + (a - 0.45) * 0.7 + (f - 0.5) * 0.25, 0.0, 0.85)
			var k := paint * (0.86 + a * 0.28); k = k.lerp(primer, prim).lerp(steel * (0.7 + f * 0.5), bare); k = k.lerp(Color(0.09, 0.075, 0.06), dirt * 0.7).lerp(Color(0.02, 0.02, 0.02), groove)
			var head := 1.0 - smoothstep(8.0, 10.0, bolt); if head > 0.5: k = steel * (0.55 + f * 0.3)
			var metal := maxf(bare, head) * (1.0 - dirt * 0.6) * (1.0 - groove)
			var rough := lerpf(lerpf(0.52, 0.74, a), 0.34 + f * 0.12, metal); rough = clampf(rough + dirt * 0.25, 0.05, 1.0)
			col.set_pixel(x, y, k); orm.set_pixel(x, y, Color(1.0 - groove * 0.8 - near * 0.12, rough, metal))
			bump.set_pixel(x, y, Color.WHITE * clampf(0.62 - groove * 0.5 + head * 0.22 - prim * 0.05 - bare * 0.05 + f * 0.05, 0.0, 1.0))
	_keep(col, "panel_albedo"); _keep(orm, "panel_orm"); _keep(bump, "panel_normal", true)
	# Worn concrete with cracks, oil, and puddles where the roughness drops to almost nothing. 3 x 3 metres.
	var crack := _noise(0.011, 3, 9, FastNoiseLite.TYPE_CELLULAR); var wet := _noise(0.004, 3, 11)
	for y in N:
		for x in N:
			var i := y * N + x; var a := big[i] / 255.0; var f := fine[i] / 255.0; var cr := smoothstep(0.90, 0.985, crack[i] / 255.0); var w := smoothstep(0.58, 0.74, wet[i] / 255.0 + (a - 0.5) * 0.35 + (f - 0.5) * 0.08); var jx := mini(x % half, half - 1 - x % half); var jy := mini(y % half, half - 1 - y % half); cr = maxf(cr * 0.6, 1.0 - smoothstep(1.0, 4.5, mini(jx, jy)))
			var stain := smoothstep(0.50, 0.75, drip[i] / 255.0 + (f - 0.5) * 0.2); var k := Color(0.30, 0.295, 0.28) * (0.86 + (a - 0.5) * 0.30 + (f - 0.5) * 0.30); k = k.lerp(Color(0.17, 0.155, 0.14), stain * 0.35).lerp(Color(0.05, 0.045, 0.04), cr * 0.8) * lerpf(1.0, 0.72, w)
			col.set_pixel(x, y, k); orm.set_pixel(x, y, Color(1.0 - cr * 0.6, lerpf(0.88 - f * 0.25 - stain * 0.2, 0.07, w), 0.0)); bump.set_pixel(x, y, Color.WHITE * lerpf(clampf(0.5 + (f - 0.5) * 0.5 + (a - 0.5) * 0.2 - cr * 0.35, 0, 1), 0.5, w))
	_keep(col, "floor_albedo"); _keep(orm, "floor_orm"); _keep(bump, "floor_normal", true)
	# Bullet hole: torn rim, dark middle.
	var h := Image.create(128, 128, false, Image.FORMAT_RGBA8); var hb := Image.create(128, 128, false, Image.FORMAT_L8)
	for y in 128:
		for x in 128:
			var p := Vector2(x - 63.5, y - 63.5) / 64.0; var r := p.length() * (1.0 + (fine[(int(p.angle() * 80.0 + 300.0) % N) * N + 40] / 255.0 - 0.5) * 0.5)
			var hole := 1.0 - smoothstep(0.16, 0.22, r); var rim := smoothstep(0.17, 0.24, r) * (1.0 - smoothstep(0.24, 0.42, r)); var soot := (1.0 - smoothstep(0.2, 0.95, r)) * 0.55
			var k := Color(0.05, 0.045, 0.04).lerp(Color(0.62, 0.60, 0.57), rim * 0.8); k = k.lerp(Color(0.005, 0.005, 0.005), hole); k.a = clampf(maxf(maxf(hole, rim), soot), 0.0, 1.0)
			h.set_pixel(x, y, k); hb.set_pixel(x, y, Color.WHITE * clampf(0.5 + rim * 0.4 - hole * 0.5, 0, 1))
	_keep(h, "hole_albedo"); _keep(hb, "hole_normal", true)

# ---------------------------------------------------------------- materials

func _save(m: Material, name_: String) -> Material:
	ResourceSaver.save(m, "res://materials/%s.tres" % name_); m.take_over_path("res://materials/%s.tres" % name_); M[name_] = m; return m
func _tex(n: String) -> Texture2D: return load("res://textures/%s.res" % n)

func _orm(name_: String, set_: String, metres: float, tint := Color.WHITE) -> void:
	var m := ORMMaterial3D.new(); m.albedo_texture = _tex(set_ + "_albedo"); m.albedo_color = tint; m.orm_texture = _tex(set_ + "_orm")
	m.normal_enabled = true; m.normal_texture = _tex(set_ + "_normal"); m.normal_scale = 1.0
	m.ao_enabled = true; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE / metres; m.uv1_triplanar_sharpness = 8.0
	_save(m, name_)

## The way to do it without any image files: noise straight into the material slots.
func _noisy(name_: String, albedo: Color, metal: float, rough: float, freq: float, depth: float) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = albedo; m.metallic = metal; m.metallic_specular = 0.5; m.roughness = rough
	var n := FastNoiseLite.new(); n.frequency = freq; n.fractal_octaves = 5; n.seed = hash(name_) % 999
	var r := NoiseTexture2D.new(); r.noise = n; r.seamless = true; r.width = 512; r.height = 512; r.generate_mipmaps = true
	var ramp := Gradient.new(); ramp.set_color(0, Color(0.55, 0.55, 0.55)); ramp.set_color(1, Color.WHITE); r.color_ramp = ramp
	m.roughness_texture = r; m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	var b := NoiseTexture2D.new(); b.noise = n; b.seamless = true; b.width = 512; b.height = 512; b.as_normal_map = true; b.bump_strength = depth
	m.normal_enabled = true; m.normal_texture = b; m.uv1_triplanar = true; m.uv1_world_triplanar = true; m.uv1_scale = Vector3.ONE * 0.7
	_save(m, name_)

func _glow(name_: String, c: Color, e: float) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = c * 0.3; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; m.roughness = 0.4; _save(m, name_)

func _shader(name_: String, file: String, set_ := {}) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % file)
	for k: String in set_: m.set_shader_parameter(k, set_[k])
	_save(m, name_)

func _materials() -> void:
	_orm("wall", "panel", 2.0); _orm("wall_dark", "panel", 2.0, Color(0.45, 0.45, 0.48)); _orm("hazard", "panel", 1.0, Color(1.7, 1.15, 0.28)); _orm("floor", "floor", 3.0)
	_noisy("pipe", Color(0.50, 0.30, 0.17), 0.75, 0.62, 0.03, 1.6); _noisy("steel", Color(0.42, 0.43, 0.45), 0.75, 0.45, 0.05, 0.5); _noisy("rubber", Color(0.025, 0.025, 0.027), 0.0, 0.85, 0.09, 0.8); _noisy("crate", Color(0.20, 0.24, 0.17), 0.15, 0.68, 0.04, 1.2); _orm("box", "panel", 1.1, Color(0.62, 0.72, 0.48))
	_shader("lamp", "lamp", {colour = Color("dfeaff"), power = 5.0}); _shader("lamp_amber", "lamp", {colour = Color("ff8a2a"), power = 4.0}); _glow("screen", Color("54e0c0"), 1.6)
	var smear := NoiseTexture2D.new(); var n := FastNoiseLite.new(); n.frequency = 0.012; n.fractal_octaves = 5; smear.noise = n; smear.seamless = true; smear.generate_mipmaps = true
	_shader("glass", "glass", {dirt = smear}); _shader("shield", "shield"); _shader("hologram", "hologram")
	# The gun: the same paint and steel, but drawn with its own field of view and squeezed towards the camera, so it never pokes into walls.
	for k: String in ["steel", "rubber", "crate"]:
		var g: StandardMaterial3D = M[k].duplicate(); g.uv1_world_triplanar = false; g.uv1_scale = Vector3.ONE * 3.0; g.use_z_clip_scale = true; g.z_clip_scale = 0.35; g.use_fov_override = true; g.fov_override = 58.0; _save(g, "gun_" + k)
	var fl := StandardMaterial3D.new(); fl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fl.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; fl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fl.albedo_color = Color(4.0, 2.4, 1.0); fl.cull_mode = BaseMaterial3D.CULL_DISABLED; fl.use_z_clip_scale = true; fl.z_clip_scale = 0.35; fl.use_fov_override = true; fl.fov_override = 58.0
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(0.35, Color(1, 1, 1, 0.35)); gt.gradient = gr; fl.albedo_texture = gt; _save(fl, "flash")

# ---------------------------------------------------------------- scene

func _put(n: Node, name_: String, parent: Node) -> Node: n.name = name_; parent.add_child(n); n.owner = root_; return n

func _box(name_: String, at: Vector3, size: Vector3, mat: String, parent: Node = null, turn := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); _put(b, name_, parent if parent else level); b.position = at; b.rotation.y = turn
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm; m.material_override = M[mat]; _put(m, "Mesh", b)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; _put(c, "Shape", b); return b
func _trim(name_: String, at: Vector3, size: Vector3, mat: String, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; m.mesh = bm; m.material_override = M[mat]; _put(m, name_, parent if parent else level); m.position = at; return m
func _pipe(name_: String, a: Vector3, b: Vector3, r: float, mat := "pipe") -> void:
	var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 20; c.rings = 1; m.mesh = c; m.material_override = M[mat]; _put(m, name_, level)
	var y := (b - a).normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized(); m.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	for t: float in [0.0, 0.5, 1.0]: var f := MeshInstance3D.new(); var fc := CylinderMesh.new(); fc.top_radius = r * 1.45; fc.bottom_radius = r * 1.45; fc.height = 0.07; fc.radial_segments = 20; f.mesh = fc; f.material_override = M.steel; _put(f, name_ + "Flange%d" % int(t * 2), level); f.transform = Transform3D(m.transform.basis, a.lerp(b, clampf(t, 0.02, 0.98)))

func _lamp(name_: String, at: Vector3, colour: Color, energy: float, reach: float, bad: bool, shadow: bool) -> void:
	var s := SpotLight3D.new(); _put(s, name_, root_.get_node("Lights")); s.position = at; s.rotation_degrees.x = -90
	s.light_color = colour; s.light_energy = energy; s.light_size = 0.12; s.spot_range = reach; s.spot_angle = 62.0; s.spot_angle_attenuation = 0.8; s.spot_attenuation = 1.1; s.shadow_enabled = shadow; s.shadow_blur = 1.4; s.light_volumetric_fog_energy = 1.6; s.distance_fade_enabled = true; s.distance_fade_begin = 28.0
	var tube := _trim(name_ + "Tube", at + Vector3(0, 0.06, 0), Vector3(1.3, 0.05, 0.10), "lamp" if colour.b > 0.6 else "lamp_amber", root_.get_node("Lights")); _trim(name_ + "Case", at + Vector3(0, 0.12, 0), Vector3(1.45, 0.08, 0.24), "steel", root_.get_node("Lights"))
	if bad: s.set_script(load("res://scripts/flicker.gd")); s.set("tube", tube)

func _scene() -> void:
	root_ = Node3D.new(); root_.name = "Facility"
	# Light in the air
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("05070a"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("6a7c8c"); e.ambient_light_energy = 1.0
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.45; e.tonemap_white = 6.0
	e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.ssao_enabled = true; e.ssao_radius = 1.2; e.ssao_intensity = 2.6; e.ssao_power = 1.5; e.ssao_light_affect = 0.2
	e.ssr_enabled = true; e.ssr_max_steps = 32; e.ssr_fade_in = 0.12; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.3
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.018; e.volumetric_fog_albedo = Color("c4ccd0"); e.volumetric_fog_anisotropy = 0.4; e.volumetric_fog_length = 40.0; e.volumetric_fog_ambient_inject = 0.3; e.volumetric_fog_temporal_reprojection_amount = 0.88
	e.adjustment_enabled = true; e.adjustment_contrast = 1.06; e.adjustment_saturation = 0.96
	var we := WorldEnvironment.new(); we.environment = e; _put(we, "WorldEnvironment", root_)
	var moon := DirectionalLight3D.new(); _put(moon, "Moonlight", root_); moon.rotation_degrees = Vector3(-58, 38, 0); moon.light_color = Color("9fc0e8"); moon.light_energy = 1.3; moon.light_angular_distance = 0.5; moon.shadow_enabled = true; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; moon.directional_shadow_max_distance = 45.0; moon.shadow_blur = 1.2; moon.light_volumetric_fog_energy = 2.2
	level = Node3D.new(); _put(level, "Level", root_); _put(Node3D.new(), "Lights", root_)
	# Corridor: 4 m wide, 3.2 m high, z from 22 to 6
	_box("CorridorFloor", Vector3(0, -0.1, 14), Vector3(4, 0.2, 16), "floor"); _box("CorridorRoof", Vector3(0, 3.3, 14), Vector3(4.6, 0.2, 16), "wall_dark"); _box("CorridorEnd", Vector3(0, 1.6, 22.1), Vector3(4.6, 3.4, 0.2), "wall")
	for s: float in [-1.0, 1.0]:
		_box("CorridorWall%s" % ("L" if s < 0 else "R"), Vector3(s * 2.1, 1.6, 14), Vector3(0.2, 3.4, 16), "wall")
		for k in 5: _box("Rib%s%d" % ["L" if s < 0 else "R", k], Vector3(s * 1.88, 1.6, 7.5 + k * 3.4), Vector3(0.26, 3.2, 0.34), "wall_dark")
		_trim("Kick%s" % ("L" if s < 0 else "R"), Vector3(s * 1.97, 0.16, 14), Vector3(0.06, 0.32, 15.9), "hazard")
	for k in 5: _box("Beam%d" % k, Vector3(0, 3.06, 7.5 + k * 3.4), Vector3(3.8, 0.28, 0.30), "wall_dark")
	_pipe("PipeA", Vector3(-1.62, 2.72, 21.9), Vector3(-1.62, 2.72, 6.1), 0.11); _pipe("PipeB", Vector3(-1.36, 2.84, 21.9), Vector3(-1.36, 2.84, 6.1), 0.06, "steel"); _pipe("PipeC", Vector3(1.66, 2.62, 21.9), Vector3(1.66, 2.62, 6.1), 0.16)
	# Arena: 20 x 24 m, 7 m high, with a mezzanine, a control room behind glass and a hole in the roof
	_box("ArenaFloor", Vector3(0, -0.1, -6), Vector3(20, 0.2, 24), "floor")
	_box("WallWest", Vector3(-10.1, 3.5, -6), Vector3(0.2, 7.2, 24), "wall"); _box("WallEast", Vector3(10.1, 3.5, -6), Vector3(0.2, 7.2, 24), "wall"); _box("WallNorth", Vector3(0, 3.5, -18.1), Vector3(20.4, 7.2, 0.2), "wall")
	for s: float in [-1.0, 1.0]: _box("WallSouth%s" % ("L" if s < 0 else "R"), Vector3(s * 6.1, 3.5, 6.0), Vector3(8.0, 7.2, 0.2), "wall")
	_box("WallSouthTop", Vector3(0, 5.2, 6.0), Vector3(4.2, 3.8, 0.2), "wall")
	for q: Array in [["A", -7.0, 6.0], ["B", 7.0, 6.0]]: _box("Roof" + q[0], Vector3(q[1], 7.1, -6), Vector3(q[2], 0.2, 24), "wall_dark")
	_box("RoofC", Vector3(0, 7.1, 1.5), Vector3(8, 0.2, 9), "wall_dark"); _box("RoofD", Vector3(0, 7.1, -14.5), Vector3(8, 0.2, 7), "wall_dark")
	for k in 5: _trim("SkylightBar%d" % k, Vector3(-4 + k * 2.0, 7.1, -7), Vector3(0.12, 0.16, 8), "steel")
	for s: float in [-1.0, 1.0]:
		for z: float in [1.0, -5.0, -11.0]:
			var n := "Column%s%d" % ["L" if s < 0 else "R", int(absf(z))]; _box(n, Vector3(s * 5.6, 3.5, z), Vector3(0.7, 7.0, 0.7), "wall_dark"); _trim(n + "Band", Vector3(s * 5.6, 1.1, z), Vector3(0.74, 0.35, 0.74), "hazard")
	_box("Mezzanine", Vector3(-8.0, 3.1, -9), Vector3(3.8, 0.2, 12), "steel"); _trim("MezzanineEdge", Vector3(-6.12, 3.1, -9), Vector3(0.06, 0.26, 12), "hazard")
	for k in 9: _trim("RailPost%d" % k, Vector3(-6.18, 3.75, -14.8 + k * 1.45), Vector3(0.05, 1.1, 0.05), "steel")
	_pipe("RailTop", Vector3(-6.18, 4.3, -15.0), Vector3(-6.18, 4.3, -3.0), 0.03, "steel"); _pipe("RailMid", Vector3(-6.18, 3.8, -15.0), Vector3(-6.18, 3.8, -3.0), 0.02, "steel")
	var ramp := _box("Ramp", Vector3(-8.0, 1.5, 0.3), Vector3(3.0, 0.2, 7.4), "steel"); ramp.rotation_degrees.x = 24.5
	for q: Array in [["CrateA", 2.6, 0.55, -1.2, 1.1, 0.2], ["CrateB", 3.5, 0.55, -2.3, 1.1, -0.15], ["CrateC", 2.9, 1.65, -1.7, 1.0, 0.5], ["CrateD", -2.4, 0.55, -8.5, 1.1, 0.1], ["CrateE", -1.0, 0.55, -13.2, 1.1, -0.4]]: _box(q[0], Vector3(q[1], q[2], q[3]), Vector3.ONE * float(q[4]), "box", null, q[5]); for s: float in [-1.0, 1.0]: _trim("Lid%d" % int(s + 1), Vector3(0, s * float(q[4]) * 0.46, 0), Vector3(float(q[4]) * 1.03, 0.06, float(q[4]) * 1.03), "steel", level.get_node(q[0]))
	for q: Array in [["BarrierA", -2.2, -2.5, 0.3], ["BarrierB", 1.6, -7.2, -0.2]]: _box(q[0], Vector3(q[1], 0.55, q[2]), Vector3(2.4, 1.1, 0.5), "wall_dark", null, q[3]); _box(q[0] + "Stripe", Vector3(q[1], 1.04, q[2]), Vector3(2.44, 0.14, 0.54), "hazard", null, q[3])
	_pipe("Main1", Vector3(9.4, 5.9, 5.8), Vector3(9.4, 5.9, -17.8), 0.28); _pipe("Main2", Vector3(9.5, 5.2, 5.8), Vector3(9.5, 5.2, -17.8), 0.16, "steel"); _pipe("Riser", Vector3(9.4, 0.0, -4.0), Vector3(9.4, 5.9, -4.0), 0.2); _pipe("Cross", Vector3(-9.8, 6.4, 3.0), Vector3(9.8, 6.4, 3.0), 0.12)
	# Control room
	_box("DeskWall", Vector3(7.0, 0.5, -12.0), Vector3(0.2, 1.0, 6.0), "wall_dark"); _box("DeskWallSide", Vector3(8.5, 0.5, -9.0), Vector3(3.0, 1.0, 0.2), "wall_dark"); _box("DeskTop", Vector3(7.0, 3.0, -12.0), Vector3(0.3, 0.3, 6.0), "wall_dark"); _box("DeskTopSide", Vector3(8.5, 3.0, -9.0), Vector3(3.2, 0.3, 0.3), "wall_dark")
	_box("GlassFront", Vector3(7.0, 1.95, -12.0), Vector3(0.05, 1.9, 6.0), "glass"); _box("GlassSide", Vector3(8.5, 1.95, -9.0), Vector3(3.0, 1.9, 0.05), "glass")
	_box("Console", Vector3(9.2, 0.5, -13.0), Vector3(1.0, 1.0, 3.6), "wall_dark"); _trim("Screens", Vector3(9.55, 1.7, -13.0), Vector3(0.06, 0.8, 3.0), "screen")
	# Hologram, barrier
	_box("Projector", Vector3(0, 0.15, -10.5), Vector3(1.6, 0.3, 1.6), "wall_dark"); var holo := MeshInstance3D.new(); var tm := TorusKnot.make(); holo.mesh = tm; holo.material_override = M.hologram; holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _put(holo, "Hologram", level); holo.position = Vector3(0, 1.6, -10.5)
	var gate := StaticBody3D.new(); gate.set_script(load("res://scripts/shield_gate.gd")); _put(gate, "ShieldGate", level); gate.position = Vector3(3.2, 1.5, -17.2)
	var skin := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(4.0, 3.0); skin.mesh = qm; skin.material_override = M.shield; skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _put(skin, "Skin", gate); var gs := CollisionShape3D.new(); var gb := BoxShape3D.new(); gb.size = Vector3(4, 3, 0.1); gs.shape = gb; _put(gs, "Shape", gate)
	for s: float in [-1.0, 1.0]: _box("GatePost%s" % ("L" if s < 0 else "R"), Vector3(3.2 + s * 2.15, 1.6, -17.2), Vector3(0.3, 3.2, 0.5), "hazard")
	# Lamps: two of the shadowed ones are about to fail
	_lamp("CorridorLamp1", Vector3(0, 2.86, 19.4), Color("dfe9ff"), 5.5, 6.5, false, true); _lamp("CorridorLamp2", Vector3(0, 2.86, 12.6), Color("dfe9ff"), 5.5, 6.5, true, true); _lamp("CorridorLamp3", Vector3(0, 2.86, 9.2), Color("ffb070"), 4.0, 6.0, false, false)
	_lamp("ArenaLamp1", Vector3(2.0, 6.7, 1.5), Color("dfe9ff"), 20.0, 12.0, false, true); _lamp("ArenaLamp2", Vector3(-3.0, 6.7, -13.5), Color("ffb070"), 20.0, 12.0, true, true); _lamp("MezzanineLamp", Vector3(-7.4, 6.7, -6.0), Color("ffd2a0"), 9.0, 9.0, false, false); _lamp("ArenaLamp4", Vector3(6.6, 6.7, -6.0), Color("dfe9ff"), 11.0, 11.0, false, false); _lamp("ArenaLamp5", Vector3(-7.6, 6.7, 3.0), Color("ffb070"), 11.0, 11.0, false, false); _lamp("ArenaLamp3", Vector3(7.6, 2.8, -11.5), Color("dfe9ff"), 6.0, 5.5, false, false)
	for q: Array in [["WarningL", Vector3(-1.7, 2.3, 6.6), Color("ff5a1a"), 1.6, 4.0], ["HoloGlow", Vector3(0, 1.6, -10.5), Color("58f0d0"), 1.4, 5.0], ["GateGlow", Vector3(3.2, 1.6, -16.4), Color("40b0ff"), 1.8, 5.0], ["UnderMezzanine", Vector3(-8.2, 2.7, -9.0), Color("ff8a2a"), 1.6, 6.0]]:
		var o := OmniLight3D.new(); _put(o, q[0], root_.get_node("Lights")); o.position = q[1]; o.light_color = q[2]; o.light_energy = q[3]; o.omni_range = q[4]; o.shadow_enabled = false; o.distance_fade_enabled = true; o.distance_fade_begin = 25.0
	# Steam leaking from the pipes
	var air := Node3D.new(); _put(air, "Steam", root_)
	for q: Array in [["LeakCorridor", Vector3(-1.3, 1.6, 10.6), Vector3(1.6, 3.0, 1.6), 0.7], ["LeakRiser", Vector3(8.6, 1.2, -4.0), Vector3(3.0, 3.4, 3.0), 0.6], ["FloorMist", Vector3(0, 0.25, -7), Vector3(18, 0.9, 20), 0.12]]:
		var f := FogVolume.new(); f.size = q[2]; f.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID if q[0] != "FloorMist" else RenderingServer.FOG_VOLUME_SHAPE_BOX; var fm := FogMaterial.new(); fm.density = q[3]; fm.albedo = Color("d8dde0"); fm.edge_fade = 0.5; fm.height_falloff = 0.6 if q[0] == "FloorMist" else 0.1; var n3 := NoiseTexture3D.new(); var fn := FastNoiseLite.new(); fn.frequency = 0.03; n3.noise = fn; n3.seamless = true; n3.width = 32; n3.height = 32; n3.depth = 32; fm.density_texture = n3; f.material = fm; _put(f, q[0], air); f.position = q[1]
	# Reflections that stay when the screen-space ones run out
	for q: Array in [["ProbeCorridor", Vector3(0, 1.7, 14), Vector3(4.2, 3.4, 16.2)], ["ProbeArena", Vector3(0, 3.2, -6), Vector3(20.2, 7.2, 24.2)]]:
		var p := ReflectionProbe.new(); p.size = q[2]; p.box_projection = true; p.interior = true; p.ambient_mode = ReflectionProbe.AMBIENT_COLOR; p.ambient_color = Color("6a7c8c"); p.ambient_color_energy = 0.9; p.enable_shadows = false; p.update_mode = ReflectionProbe.UPDATE_ONCE; _put(p, q[0], root_); p.position = q[1]
	_impacts(); _player()
	for l in root_.find_children("*", "GeometryInstance3D", true, false): (l as GeometryInstance3D).layers = 1
	for l in root_.get_node("Player").find_children("*", "GeometryInstance3D", true, false): (l as GeometryInstance3D).layers = 2; (l as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ps := PackedScene.new(); ps.pack(root_); ResourceSaver.save(ps, "res://facility.tscn")

func _impacts() -> void:
	var im := Node3D.new(); im.set_script(load("res://scripts/impacts.gd")); _put(im, "Impacts", root_)
	var p := GPUParticles3D.new(); p.amount = 14; p.lifetime = 0.45; p.one_shot = true; p.explosiveness = 1.0; p.emitting = false; p.fixed_fps = 60; p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 48.0; pm.initial_velocity_min = 2.0; pm.initial_velocity_max = 6.5; pm.gravity = Vector3(0, -9.8, 0); pm.scale_min = 0.5; pm.scale_max = 1.2; pm.particle_flag_align_y = true; var r := Gradient.new(); r.set_color(0, Color(6, 4.2, 2.0)); r.set_color(1, Color(2.0, 0.3, 0.05, 0.0)); var rt := GradientTexture1D.new(); rt.gradient = r; pm.color_ramp = rt; p.process_material = pm
	var bm := BoxMesh.new(); bm.size = Vector3(0.008, 0.075, 0.008); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.vertex_color_use_as_albedo = true; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.material = sm; p.draw_pass_1 = bm; _put(p, "Sparks", im)
	im.set("spark_scene", p); im.set("hole_albedo", _tex("hole_albedo")); im.set("hole_normal", _tex("hole_normal"))

func _player() -> void:
	var b := CharacterBody3D.new(); b.set_script(load("res://scripts/player.gd")); _put(b, "Player", root_); b.position = Vector3(0, 0.05, 20.5); b.floor_snap_length = 0.3
	var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = 0.35; cs.height = 1.8; c.shape = cs; _put(c, "Shape", b); c.position.y = 0.9
	var h := Node3D.new(); _put(h, "Head", b); h.position.y = 1.65; var cam := Camera3D.new(); _put(cam, "Camera3D", h); cam.near = 0.05; cam.far = 120.0; cam.current = true
	var ray := RayCast3D.new(); _put(ray, "Aim", cam); ray.target_position = Vector3(0, 0, -120); ray.enabled = false
	var g := Node3D.new(); _put(g, "Gun", cam); g.position = Vector3(0.125, -0.135, -0.25)
	# Boxes and tubes, so that the example has no model files. Put your own weapon here and give its materials the same two settings.
	for q: Array in [["Receiver", Vector3(0, 0, 0), Vector3(0.044, 0.062, 0.24), "gun_crate"], ["Upper", Vector3(0, 0.036, -0.01), Vector3(0.036, 0.022, 0.26), "gun_steel"], ["Handguard", Vector3(0, 0.014, -0.23), Vector3(0.040, 0.046, 0.22), "gun_crate"], ["Port", Vector3(0.0225, 0.014, -0.02), Vector3(0.002, 0.020, 0.07), "gun_rubber"], ["Magazine", Vector3(0, -0.090, -0.055), Vector3(0.026, 0.13, 0.055), "gun_rubber"], ["Grip", Vector3(0, -0.075, 0.085), Vector3(0.030, 0.10, 0.040), "gun_rubber"], ["Guard", Vector3(0, -0.048, 0.030), Vector3(0.010, 0.006, 0.07), "gun_steel"], ["StockTube", Vector3(0, 0.014, 0.17), Vector3(0.022, 0.022, 0.12), "gun_steel"], ["Stock", Vector3(0, -0.012, 0.235), Vector3(0.034, 0.090, 0.07), "gun_rubber"], ["Rail", Vector3(0, 0.050, -0.09), Vector3(0.020, 0.008, 0.40), "gun_steel"], ["SightL", Vector3(-0.016, 0.078, -0.02), Vector3(0.004, 0.040, 0.045), "gun_steel"], ["SightR", Vector3(0.016, 0.078, -0.02), Vector3(0.004, 0.040, 0.045), "gun_steel"], ["SightTop", Vector3(0, 0.100, -0.02), Vector3(0.036, 0.004, 0.045), "gun_steel"], ["FrontPost", Vector3(0, 0.066, -0.31), Vector3(0.003, 0.028, 0.004), "gun_steel"]]: _trim(q[0], q[1], q[2], q[3], g)
	for q: Array in [["Barrel", -0.40, 0.18, 0.0085], ["Gas Tube", -0.33, 0.10, 0.0055], ["Brake", -0.505, 0.05, 0.0145]]:
		var t := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = q[3]; cm.bottom_radius = q[3]; cm.height = q[2]; cm.radial_segments = 20; t.mesh = cm; t.material_override = M.gun_steel; _put(t, q[0], g); t.position = Vector3(0, 0.014 + (0.022 if q[0] == "Gas Tube" else 0.0), q[1]); t.rotation.x = PI / 2
	for k in 7: _trim("Slot%d" % k, Vector3(0.0205, 0.018, -0.145 - k * 0.028), Vector3(0.001, 0.014, 0.014), "gun_rubber", g)
	var l := OmniLight3D.new(); _put(l, "Muzzle", g); l.position = Vector3(0, 0.014, -0.56); l.light_color = Color("ffbf73"); l.light_energy = 0.0; l.omni_range = 7.0; l.shadow_enabled = false; l.light_cull_mask = 3
	var f := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.24, 0.24); f.mesh = qm; f.material_override = M.flash; f.visible = false; _put(f, "Flash", l)
	b.set("impacts", root_.get_node("Impacts"))

## A shape worth projecting: a torus knot, as a plain ArrayMesh.
class TorusKnot:
	static func make() -> ArrayMesh:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var A := 180; var B := 14
		var at := func(t: float) -> Vector3: var r := 0.55 + 0.22 * cos(3.0 * t); return Vector3(r * cos(2.0 * t), 0.30 * sin(3.0 * t), r * sin(2.0 * t))
		for i in A + 1:
			var t := i * TAU / A; var p: Vector3 = at.call(t); var d: Vector3 = (at.call(t + 0.01) - p).normalized(); var x := d.cross(Vector3.UP).normalized(); var y := x.cross(d)
			for j in B + 1: var q := j * TAU / B; var n := x * cos(q) + y * sin(q); st.set_normal(n); st.set_uv(Vector2(i / float(A), j / float(B))); st.add_vertex(p + n * 0.075)
		for i in A: for j in B: var a := i * (B + 1) + j; for k: int in [a, a + 1, a + B + 1, a + 1, a + B + 2, a + B + 1]: st.add_index(k)
		return st.commit()
