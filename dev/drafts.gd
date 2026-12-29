extends SceneTree
## Dev only: photographs drafts (dev/drafts_make.gd) beside the user's sketch.   tool/ds.sh SHOT [args]
## shot=swords|hammers|sword1|...  out=DIR  bg=dark|light  turn=0.3 (radians about the long axis)  from=DIR with the .res files
var a := {shot = "swords", out = ".", from = "/home/deck/Projects/bonk-bots-work/out/drafts", bg = "dark", turn = "0.0", name = ""}
var w: Node3D; var c: Camera3D; var M: GDScript; var P: GDScript; var env: Environment; var sun: DirectionalLight3D; var fillin: DirectionalLight3D
const ANTHRO := {a = "686a53", b = "43545d", g = "ff9a2e"}; const XENO := {a = "bdb09b", b = "453758", g = "ad50ff"}
const SAGE := {a = "7f8e80", b = "43545d", g = "ff9a2e"}; const SHELL := {a = "cbbd9f", b = "4b3f60", g = "ad50ff"}
const HOT := {"brand": [["brand_fill", "fire"], ["brand_rods", "rod"], ["brand_edge", "spark"]], "shear": [["shear_fill", "fill"], ["shear_edge", "edge"]]}
func _initialize() -> void: go.call_deferred()
var _n := 0; var kept := [] # a shader nobody holds forgets its noise
func _process(_d: float) -> bool: _n += 1; return _n > 1500
func go() -> void:
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	M = load("res://src/models.gd"); P = load("res://src/parts.gd"); w = Node3D.new(); root.add_child(w); c = Camera3D.new(); w.add_child(c); root.msaa_3d = Viewport.MSAA_4X; root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var Ar: GDScript = load("res://src/arena.gd"); Ar._noise3(); for n: String in ["blade", "bladeglow", "plasma", "wisp", "bone"]: kept.append(load("res://shaders/%s.gdshader" % n)); (kept[-1] as Shader).set_default_texture_parameter("noise3", (Ar._nz[0] as Shader).get_default_texture_parameter("noise3"))
	if a.has("map"): place()
	else: light()
	await call(a.shot)
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	for i in 40: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a.out, a.name if a.name else a.shot]); quit()
func light() -> void:
	var dark: bool = a.bg == "dark"; env = Environment.new(); var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color("8f959b"); pm.sky_horizon_color = Color("e8eaec"); pm.ground_horizon_color = Color("c8c9ca"); pm.ground_bottom_color = Color("6f6d6a"); sk.sky_material = pm
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("16181d") if dark else Color("c9ccce"); env.sky = sk; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.ambient_light_energy = 0.28 if dark else 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.glow_enabled = true; env.glow_intensity = 0.7; env.glow_bloom = 0.05; env.ssao_enabled = true; env.ssao_radius = 0.12; env.ssao_intensity = 1.6
	var we := WorldEnvironment.new(); we.environment = env; w.add_child(we); sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, -32, 0); sun.light_energy = 1.1 if dark else 1.15; sun.light_color = Color("fff0de"); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 9.0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; RenderingServer.directional_shadow_atlas_set_size(8192, true); w.add_child(sun)
	fillin = DirectionalLight3D.new(); fillin.rotation_degrees = Vector3(-12, 118, 0); fillin.light_color = Color("bcd4ff"); fillin.light_energy = 0.9 if dark else 0.5; w.add_child(fillin)
func res(id: String) -> Mesh: return load("%s/%s.res" % [a.from, id])
func shade(id: String, d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % id)
	for k: String in d: m.set_shader_parameter(k, d[k])
	return m
func lit(what: String) -> ShaderMaterial:
	match what:
		"rod": return shade("blade", {core = Color("ffe0a2"), rim = Color("ee4a30"), power = 1.02, thin = 2.6, waver = 0.10})
		"fire": return shade("bladeglow", {tint = Color("ff3418"), power = 0.85, fall = 0.5, veins = 0.7, near = true, cover = 0.90})
		"spark": return shade("blade", {core = Color("ffc890"), rim = Color("ff6a34"), power = 1.3, thin = 1.0, waver = 0.2})
		"edge": return shade("blade", {core = Color("ff9cf2"), rim = Color("c23cf0"), power = 1.25, thin = 1.0, waver = 0.20})
		"fill": return shade("plasma", {})
	return null
## A draft as one node: its solid part in the kind's paint, its lit parts and the glow round it.
## The same thing in bone: only what wears the first paint changes.  size: how much finer its grain is than on something as big as a robot
func bone(m: MeshInstance3D, size := 1.0, along := Vector3.UP) -> void:
	var old := m.material_override if m.material_override else m.get_active_material(0); var b := shade("bone", {size = size, along = along})
	if size > 2.0: b.set_shader_parameter("stain", Vector3(0.57, 0.425, 0.365)); b.set_shader_parameter("cracks", 0.22)
	if old is ShaderMaterial: for k: String in ["stencil", "tex_c", "tex_n"]: var t: Variant = (old as ShaderMaterial).get_shader_parameter(k); if t: b.set_shader_parameter(k, t)
	m.material_override = b
## A whole robot and what it holds, unless plain=1.
func boned(n: Node) -> void:
	if a.has("plain"): return
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader.resource_path.get_file() == "mech.gdshader": bone(m, 1.5)
func item(id: String, s: Dictionary, glow := true) -> Node3D:
	var n := Node3D.new(); w.add_child(n); var m := MeshInstance3D.new(); m.mesh = res(id); n.add_child(m); M.skin(m, s); m.set_instance_shader_parameter("finish", 1.6 if s == XENO else 0.0); if s == XENO: bone(m, 2.4, Vector3.BACK)
	for h: Array in HOT.get(id, []): var g := MeshInstance3D.new(); g.mesh = res(h[0]); g.material_override = lit(h[1]); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g)
	if glow and HOT.has(id):
		var hx: bool = id == "shear"; var g := MeshInstance3D.new(); g.mesh = res(id + "_air_soft"); g.material_override = shade("bladeglow", {tint = Color("ff5c40") if not hx else Color("7a3cff"), power = 0.42 if not hx else 0.50, fall = 3.2 if not hx else 2.6, cover = 0.40 if not hx else 0.46}); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g)
		if not hx: embers(n, 46)
	return n
## The blade also lights what is near it.
func shine(n: Node3D, col: Color, e: float) -> void: for z: float in [-0.45, -1.05]: var o := OmniLight3D.new(); o.light_color = col; o.light_energy = e; o.omni_range = 2.6; o.omni_attenuation = 1.4; o.position = Vector3(0, 0, z); n.add_child(o)
func embers(n: Node3D, k: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in k:
		var g := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 8; sm.rings = 5; g.mesh = sm; var s := 0.0022 + 0.0062 * pow(r.randf(), 3.0); var side := 1.0 if r.randf() < 0.55 else -1.0; g.scale = Vector3(s, s, s * r.randf_range(1.0, 2.0)); g.position = Vector3(r.randf_range(-0.03, 0.03), side * (0.066 + 0.085 * pow(r.randf(), 1.6)), r.randf_range(-1.34, -0.24)); g.material_override = shade("blade", {core = Color("ffb27a"), rim = Color("ff3a1a"), power = 2.2}); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g)
## Stands it up as drawn: tip up, the wide side across the picture, leaning `lean` to the left, turned `t` about itself.
func stand(n: Node3D, at: Vector3, lean: float, t := 0.0, flip := false) -> void:
	var b := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)); if flip: b = Basis(Vector3(0, 1, 0), PI) * b
	n.transform = Transform3D(Basis(Vector3(0, 0, 1), lean) * Basis(Vector3(0, 1, 0), t) * b, at)
func look(from: Vector3, to: Vector3, fov := 20.0) -> void: c.fov = fov; c.position = from; c.look_at(to)

func swords() -> void:
	var t := float(a.turn); stand(item("brand", ANTHRO), Vector3(-0.30, -0.62, 0), 0.29, t); stand(item("shear", XENO), Vector3(0.42, -0.62, 0), 0.29, t); look(Vector3(-0.10, -0.05, 6.4), Vector3(-0.10, -0.05, 0), 17.5)
func hammers() -> void:
	var t := float(a.turn); stand(item("talon", XENO), Vector3(-0.55, -0.45, 0), 0.0, t); stand(item("maul", ANTHRO), Vector3(0.45, -0.38, 0), 0.0, t)
	if a.has("free"): var q := MeshInstance3D.new(); q.mesh = res("talon_free"); w.add_child(q); M.skin(q, XENO); stand(q, Vector3(-0.55, -0.45, 0), 0.0, t)
	look(Vector3(0, 0.02, 6.4), Vector3(0, 0.02, 0), 15.5)
## One thing close up: id=  at=x,y,z (in its own metres)  zoom=metres across  turn  lean
func close() -> void:
	var x: bool = a.id in ["shear", "talon"]; var n := item(a.id, XENO if x else ANTHRO); var p := Vector3(a.get("at", "0,0,0").split_floats(",")[0], a.get("at", "0,0,0").split_floats(",")[1], a.get("at", "0,0,0").split_floats(",")[2]); stand(n, Vector3.ZERO, float(a.get("lean", "0")), float(a.turn))
	if a.id == "talon": var q := MeshInstance3D.new(); q.mesh = res("talon_free"); n.add_child(q); M.skin(q, XENO)
	var m := n.transform * p; look(m + Vector3(0, float(a.get("up", "0")), 3.0), m, rad_to_deg(2.0 * atan(float(a.get("zoom", "0.5")) * 0.5 / 3.0)))

# ---------------------------------------------------------------- out in an arena
var A: Node3D; var here := Vector3.ZERO; var face := 0.0
func place() -> void: # map=2 at=x,z yaw=degrees
	A = load("res://src/arena.gd").new(); w.add_child(A); A.setup(load("res://src/defs.gd").MAPS[int(a.map) - 1]); var q: PackedFloat64Array = a.get("spot", "0,0").split_floats(","); here = down(Vector3(q[0], 60, q[1])); face = deg_to_rad(float(a.get("yaw", "0"))); if a.has("sun"):
		var best: DirectionalLight3D; for l in A.find_children("*", "DirectionalLight3D", true, false): if l.shadow_enabled and (best == null or l.light_energy > best.light_energy): best = l
		var z := best.global_basis.z; face = atan2(z.x, z.z) + deg_to_rad(float(a.sun))
	c.far = 1600.0; c.make_current()
	if a.has("find"): spots()
func down(p: Vector3) -> Vector3: return Vector3(p.x, A.height(p.x, p.z), p.z) if A.kind == "terrain" else p
func spots() -> void: # flat, open places: where nothing stands within four metres
	await physics_frame; await physics_frame; var sp := A.get_world_3d().direct_space_state; var out := []
	for x in range(-120, 121, 8): for z in range(-120, 121, 8):
		var p := down(Vector3(x, 0, z)); var rough := 0.0; var free := true
		for k in 12: var d := Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)); rough = maxf(rough, absf(down(p + d * 2.5).y - p.y)); free = free and sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.4, p + Vector3.UP * 1.4 + d * 5.0, 1)).is_empty()
		if free and rough < 0.35: out.append([rough, x, z, snappedf(p.y, 0.1)])
	out.sort(); print("SPOTS ", out.slice(0, 30))
func prop(m: Mesh, s: Dictionary, x: Transform3D, on: Node3D, finish := 0.0) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.transform = x; on.add_child(i); M.skin(i, s); i.set_instance_shader_parameter("finish", finish); return i
func smoke(p: Vector3, half: float, high: float, lean: float, id: float, col := Color(0.66, 0.63, 0.61)) -> void:
	var g := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(1, 1); q.subdivide_depth = 14; q.subdivide_width = 1; var arr := q.get_mesh_arrays(); var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in uv.size(): uv[i] = Vector2(V[i].x + 0.5, V[i].z + 0.5)
	arr[Mesh.ARRAY_TEX_UV] = uv; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); g.mesh = am; g.position = p; g.custom_aabb = AABB(Vector3(-4, 0, -4), Vector3(8, high + 1, 8)); g.material_override = shade("wisp", {smoke = col}); g.set_instance_shader_parameter("shape", Vector4(half, high, lean, id)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.add_child(g)
## Earth thrown up in a ring round the place where it came down, in the ground's own material, higher on the side it slid toward.
func crater(X: Transform3D, r0: float, high: float, seed_: int, toward: Vector3) -> void:
	var n := 144; var rr := []; var hh := []; for i in 26: var q := i / 25.0; rr.append(0.50 + 2.2 * pow(q, 1.35)); hh.append(exp(-pow((float(rr[-1]) - 1.02) / (0.30 if rr[-1] < 1.02 else 0.42), 2.0)) * smoothstep(1.0, 0.86, q))
	var ns := FastNoiseLite.new(); ns.seed = seed_; ns.frequency = 1.0; ns.fractal_type = FastNoiseLite.FRACTAL_NONE; var fine := FastNoiseLite.new(); fine.seed = seed_ + 1; fine.frequency = 5.0; fine.fractal_octaves = 3; var P := []; var C := []
	for i in rr.size():
		var row := PackedVector3Array(); var cr := PackedColorArray()
		for k in n:
			var t := k * TAU / n; var d := Vector3(cos(t), 0, sin(t)); var side := 0.55 + 0.75 * smoothstep(-0.6, 1.0, d.dot(toward)); var wob := 1.0 + 0.16 * ns.get_noise_2d(cos(t) * 1.3 + 7.0, sin(t) * 1.3) * 2.0; var p: Vector3 = X * (d * r0 * float(rr[i]) * wob); var g := down(p); var lump := 0.72 + 0.55 * ns.get_noise_3d(p.x * 1.9, 3.0, p.z * 1.9) + 0.16 * fine.get_noise_2d(p.x, p.z)
			row.append(g + Vector3.UP * (float(hh[i]) * high * side * lump - (0.04 if i == rr.size() - 1 else 0.0))); var dark := lerpf(0.70, 1.0, smoothstep(0.9, 2.4, float(rr[i]))); cr.append(Color(dark, 1.0, 1.0, 1.0))
		P.append(row); C.append(cr)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for i in rr.size() - 1: for k in n: for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]: st.set_color(C[q[0]][q[1] % n]); st.add_vertex(P[q[0]][q[1] % n])
	st.generate_normals(false); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = A._ground_mat(); w.add_child(m); var r := RandomNumberGenerator.new(); r.seed = seed_; var Rk: GDScript = load("res://src/rock.gd")
	for i in 170: # clods
		var t := r.randf() * TAU; var d := Vector3(cos(t), 0, sin(t)); var far := r0 * r.randf_range(0.92, 1.7) + 1.5 * pow(r.randf(), 3.0); var p := down(X * (d * far)); var s := (0.025 + 0.12 * pow(r.randf(), 2.6)) * (1.0 - 0.3 * far / 3.0); var k := MeshInstance3D.new(); k.mesh = Rk.design("rubble", i % 3)[0]; var ab := k.mesh.get_aabb().size.length() * 0.5; k.transform = Transform3D(Basis.from_euler(Vector3(r.randf() * 6, r.randf() * 6, r.randf() * 6)).scaled(Vector3.ONE * s / ab), p + Vector3.UP * (high * 0.62 * exp(-pow((far / r0 - 1.02) / 0.42, 2.0)) + s * 0.15)); k.material_override = A._ground_mat(); w.add_child(k)
## The crate as it lies there.  kind=anthro|xeno  cam=x,y,z,tx,ty,tz[,fov] in the crate's own ground frame  bot=1: somebody beside it, for size
func crash() -> void:
	var kind: String = a.get("kind", "anthro"); var x := kind == "xeno"; var S := SHELL if x else SAGE; var X := Transform3D(Basis(Vector3.UP, face), here); var F: GDScript = load("res://dev/forge_pods.gd"); var N := Node3D.new(); w.add_child(N); N.transform = X * F.tilt(kind)
	var pod := prop(res("pod_" + kind), S, Transform3D.IDENTITY, N, 2.0 if x else 0.0); var lamp := OmniLight3D.new(); lamp.omni_range = 0.8 if not x else 0.55; lamp.light_energy = 1.3 if not x else 0.55; lamp.light_color = Color("ffbe7a") if not x else Color("7af0ff"); lamp.position = Vector3(0, 1.02, 0.36) if not x else Vector3(-0.135, 0.80, 0.36); N.add_child(lamp)
	if not x:
		prop(res("pod_anthro_chute"), S, X, w); for q in 4: prop(M.grenade("anthro", ["explosive", "stun"][q % 2]), S, Transform3D(Basis.from_euler(Vector3(float(a.get("gx", "1.5708")), 0, 0)).scaled(Vector3.ONE * 1.25), Vector3([-0.245, -0.095][q % 2], [0.700, 0.535][q / 2], 0.300)), N)
		prop(M.gun("pistol"), S, Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * 1.2), Vector3(0.125, 0.655, 0.302)), N)
		smoke(N.transform * Vector3(-0.50, 0.80, -0.15), 0.55, 3.2, 0.10, 1.0); smoke(N.transform * Vector3(0.10, 1.70, -0.25), 0.60, 3.4, 0.14, 4.0); smoke(N.transform * Vector3(0.44, 0.55, -0.32), 0.50, 2.8, 0.12, 7.0)
	else:
		bone(pod, 1.0); var cells := MeshInstance3D.new(); cells.mesh = res("pod_xeno_cells_soft"); cells.material_override = shade("blade", {core = Color("9af6ff"), rim = Color("0f9cc4"), power = 1.15, thin = 1.6}); N.add_child(cells)
		for q in 4: prop(M.grenade("xeno", ["explosive", "stun"][q % 2]), S, Transform3D(Basis.from_euler(Vector3(float(a.get("gx", "1.5708")), 0, 0)).scaled(Vector3.ONE * 1.42), Vector3([-0.338, -0.192][q % 2], [0.480, 0.315][q / 2], 0.200)), N, 1.6).set_meta("bone", 2.4)
		prop(M.gun("xeno_pistol"), S, Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * 1.32), Vector3(-0.045, 0.415, 0.235)), N, 1.6).set_meta("bone", 2.4); for m: MeshInstance3D in N.find_children("*", "MeshInstance3D", true, false): if m.has_meta("bone"): bone(m, m.get_meta("bone"), Vector3.BACK)
		for q in 3: smoke(X * [Vector3(-0.58, 0.02, -0.34), Vector3(0.10, 0.05, -0.62), Vector3(0.74, 0.02, -0.30)][q], [0.42, 0.50, 0.44][q], [2.8, 3.3, 2.9][q], 0.12, q * 3.0, Color(0.74, 0.71, 0.80)) # off the hot ground, not out of the pod
	crater(X, 0.62, 0.24 if not x else 0.28, 3, X.basis * Vector3(0.8, 0, 0.5))
	if a.has("bot"): await bystander(kind, X * down_in(X, Vector3(float(a.bot), 0, 0.35)))
	var q: PackedFloat64Array = a.get("cam", "0.1,1.35,4.6,0.25,0.95,0,34").split_floats(","); var up := X.origin; look(X * Vector3(q[0], q[1], q[2]), X * Vector3(q[3], q[4], q[5]), q[6] if q.size() > 6 else 34.0)
	var g0 := down(c.position).y + 0.25; if c.position.y < g0: c.position.y = g0; c.look_at(X * Vector3(q[3], q[4], q[5]))
func down_in(X: Transform3D, p: Vector3) -> Vector3: var g := down(X * p); return X.affine_inverse() * g
func bystander(kind: String, at: Vector3) -> void:
	var rig: Node3D = load("res://src/rig.gd").new(); w.add_child(rig); rig.build(load("res://dev/look.gd").full(kind + ":base", "works")); rig.hold("rifle", {}, {make = kind, sight = "dot"}); rig.position = at; rig.rotation.y = face + PI + float(a.get("botyaw", "-0.7")); rig.calm = 1.0; for k in 8: rig.animate(0.1, Vector3.ZERO, true, 0.0, false, 0.0)
	if kind == "xeno": boned(rig)

# ---------------------------------------------------------------- in somebody's hands
## A robot in one moment of the hand-to-hand fight, as the game itself shows it. id: mallet, sword or hammer
func fighter(body: String, id: String, act: String, when: float, at: Vector3, yaw: float) -> Node3D:
	var D: GDScript = load("res://src/duel.gd"); var kind := body.get_slice(":", 0); var r: Node3D = load("res://src/robot.gd").new(); r.look_def = load("res://dev/look.gd").full(body, "works", "ff8a30" if kind == "anthro" else "b060ff"); r.cur = "mallet"; r.loadout = {melee = id}; w.add_child(r); r.set_process(false); r.set_physics_process(false); r.alive = true; r.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var rig: Node3D = r.rig; rig.hold(r.weapon_id(), load("res://src/defs.gd").SKINS[kind].factory, r.gear()); rig.live = true; rig.fight = r.duel; var d: RefCounted = r.duel; var easy := act == "carry"; d.foe = null if easy else r; rig.easy = easy; for i in 60: await process_frame; rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	var acts := {slash = D.SLASH, backslash = D.BACKSLASH, smash = D.SMASH, heavy = D.HEAVY, riposte = D.RIPOSTE, guard = D.GUARD, parry = D.PARRY, carry = D.IDLE, clash = D.CLASH}; var row: Dictionary = D.row(d.table(), acts[act]); d.act = acts[act]; d.t = 0.0; var to: float = (float(row.up) + float(row.down)) * when if row.size() else 0.5 * when
	while d.t < to: d.t += 1.0 / 120.0; rig.animate(1.0 / 120.0, Vector3.ZERO, true, 0.0, false, 0.0)
	if act == "guard" or easy: for i in 40: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
	if not a.has("wake"): for m: Node in r.find_children("*", "MeshInstance3D", true, false): if m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader.resource_path.get_file() in ["fx.gdshader", "zap.gdshader"]: m.visible = false; m.set_process(false)
	return r
## a=body:weapon:move:when  b=likewise, face to face  gap=metres  open=radians each turns to the camera  cam=x,y,z,tx,ty,tz,fov
func duel() -> void:
	var X := Transform3D(Basis(Vector3.UP, face), here) if A else Transform3D.IDENTITY; var gap := float(a.get("gap", "1.9")) * 0.5
	for i in 2:
		var s := str(a.get(["a", "b"][i], "")).split("/"); if s.size() < 4: continue
		var at := X * Vector3((-gap if i == 0 else gap) if a.has("b") else 0.0, 0, 0); if A: at = down(at)
		await fighter(s[0], s[1], s[2], float(s[3]), at, face + (-PI * 0.5 if i == 0 else PI * 0.5) + float(a.get("turn", "0")) + (-1.0 if i == 0 else 1.0) * float(a.get("open", "0")))
	var q: PackedFloat64Array = a.get("cam", "0,1.4,5.0,0,1.05,0,34").split_floats(","); look(X * Vector3(q[0], q[1], q[2]), X * Vector3(q[3], q[4], q[5]), q[6] if q.size() > 6 else 34.0)
	if not A: var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(40, 40); var fm := StandardMaterial3D.new(); fm.albedo_color = Color("2a2c30") if a.bg == "dark" else Color("8f9194"); fm.roughness = 0.55; fl.material_override = fm; w.add_child(fl)
