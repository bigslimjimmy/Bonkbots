class_name Crate extends Node3D
## A pod of supplies out of the sky: a canister on a parachute that opened too late, or something grown that didn't bother with one. It comes down hard,
## stands there for a while and tops everybody up once. Who gets what is decided in match.gd; here it only looks and sounds the part.
const HIGH := 80.0         # metres it is seen falling, where there is that much sky
const LOW := 22.0          # and the least it takes
const DOWN := 2.2          # seconds it takes
const STAYS := 45.0        # seconds it is good for
const LEAN := {"anthro": Vector3(-0.10, 0.0, -0.27), "xeno": Vector3(-0.10, 0.0, -0.30)}
const COAT := {"anthro": {a = Color("7f8e80"), b = Color("43545d"), g = Color("ff9a2e")}, "xeno": {a = Color("cbbd9f"), b = Color("4b3f60"), g = Color("ad50ff")}}
const AMBER := Color("ffb35a")
var g: Match
var kind := "anthro"
var up := Vector3.UP
var t := 0.0
var landed := false
var spent := false          # for the one at these controls
var _pod := Node3D.new()
var _column: MeshInstance3D
var _lamp := OmniLight3D.new()
var _smoke: Array = []
var _puff := 0.0
var _floor := Vector3.ZERO
var _from := HIGH

## Everything it is made of, fetched while the arena loads: off the disk in the middle of a fight it would cost a frame.
static var _kept: Array = []
static func warm() -> void:
	if _kept.size(): return
	for n: String in ["Anthro", "Anthro_Chute", "Xeno", "Xeno_Cells", "Mound"]: _kept.append(Models.mesh("SM_Crate_" + n))
	for k: String in LEAN: _kept.append_array([Models.grenade(k, "explosive"), Models.grenade(k, "stun")])
	_kept.append_array([Models.gun("pistol"), Models.gun("xeno_pistol"), Parts.material("bone_pod"), load("res://shaders/blade.gdshader"), load("res://shaders/wisp.gdshader"), Fx.mat(5), _sheet()])

## Every mesh of it with what it is painted with, for Fx.rehearse().
static func looks() -> Array:
	warm(); var b := ShaderMaterial.new(); b.shader = load("res://shaders/blade.gdshader"); var w := ShaderMaterial.new(); w.shader = load("res://shaders/wisp.gdshader"); var mech := Parts.material("mech")
	return [[_kept[0], mech], [_kept[1], mech], [_kept[2], Parts.material("bone_pod")], [_kept[3], b], [_kept[5], mech], [Models.gun("pistol"), mech], [Models.gun("xeno_pistol"), mech], [_sheet(), w]]

func _init(m: Match, kind_: String, pos: Vector3, up_: Vector3) -> void:
	g = m; kind = kind_ if LEAN.has(kind_) else "anthro"; up = up_; _floor = pos; position = pos; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	var h := _ray(_floor + up * 0.8, _floor - up * 2.5); if h: _floor = h.position
	transform = Transform3D(_facing(), _floor); add_child(_pod); _pod.basis = Basis.from_euler(LEAN[kind]); _from = maxf(LOW, g._clear({pos = _floor, up = up})) - (0.0 if g._clear({pos = _floor, up = up}) >= HIGH else 3.0); _pod.position.y = _from; var x := kind == "xeno"; var S: Dictionary = COAT[kind]
	var pod := _thing(Models.mesh("SM_Crate_" + kind.capitalize()), Transform3D.IDENTITY, S, 2.0 if x else 0.0); if x: pod.material_override = Parts.material("bone_pod")
	if x: var c := MeshInstance3D.new(); c.mesh = Models.mesh("SM_Crate_Xeno_Cells"); var q := ShaderMaterial.new(); q.shader = load("res://shaders/blade.gdshader"); c.material_override = q; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.visibility_range_end = 40.0; _pod.add_child(c); for e: Array in [["core", Color("9af6ff")], ["rim", Color("0f9cc4")], ["power", 1.15], ["thin", 1.6]]: q.set_shader_parameter(e[0], e[1])
	for i in 4:
		var at := Vector3([-0.338, -0.192][i % 2], [0.480, 0.315][i / 2], 0.200) if x else Vector3([-0.245, -0.095][i % 2], [0.700, 0.535][i / 2], 0.300)
		_small(_thing(Models.grenade(kind, ["explosive", "stun"][i % 2]), Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * (1.42 if x else 1.25)), at), S, 1.6 if x else 0.0))
	_small(_thing(Models.gun("xeno_pistol" if x else "pistol"), Transform3D(Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * (1.32 if x else 1.2)), Vector3(-0.045, 0.415, 0.235) if x else Vector3(0.125, 0.655, 0.302)), S, 1.6 if x else 0.0))
	_lamp.position = Vector3(-0.135, 0.80, 0.42) if x else Vector3(0, 1.02, 0.42); _lamp.light_color = Color("7af0ff") if x else Color("ffbe7a"); _lamp.omni_range = 1.6; _lamp.light_energy = 0.8 if x else 1.3; _lamp.distance_fade_enabled = true; _lamp.distance_fade_begin = 25.0; _lamp.distance_fade_length = 8.0; _pod.add_child(_lamp)
	var c := CylinderMesh.new(); c.top_radius = 0.13; c.bottom_radius = 0.13; c.height = 24.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 14; c.rings = 1; _column = MeshInstance3D.new(); _column.mesh = c; _column.material_override = Fx.mat(5); _column.set_instance_shader_parameter("tint", AMBER); _column.position.y = 14.3; _column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_column)
	Sfx.play("fall", _floor + up * 6.0, 4.0)

## The open side looks where there is most room.
func _facing() -> Basis:
	var B := Arena.frame(Vector3.ZERO, up).basis.orthonormalized(); var best := 0.0; var most := -1.0
	for i in 8: var a := i * TAU / 8.0; var d := B * Vector3(sin(a), 0, cos(a)); var h := _ray(_floor + up * 1.1, _floor + up * 1.1 + d * 14.0); var far: float = _floor.distance_to(h.position) if h else 14.0 + i * 0.01; if far > most: most = far; best = a
	return B * Basis(Vector3.UP, best)
func _ray(a: Vector3, b: Vector3) -> Dictionary: return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
func _thing(m: Mesh, x: Transform3D, s: Dictionary, finish := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.transform = x; _pod.add_child(i); Models.skin(i, s); i.set_instance_shader_parameter("finish", finish); return i
func _small(m: MeshInstance3D) -> void: m.visibility_range_end = 24.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt: float) -> void:
	t += dt
	if not landed:
		var was := _pod.global_position; _pod.position.y = _from * maxf(0.0, 1.0 - t / DOWN); _puff -= dt
		g.fx.ribbon(_pod.global_position + up * 1.6, was + up * 9.0, Color(1.0, 0.62, 0.30, 0.55), 0.34, 0.16, 0.0, int(get_instance_id() % 9973) + 7)
		if _puff <= 0.0: _puff = 0.07; g.fx.cloud.puff(_pod.global_position + up * 2.0, up * 2.0, 0.5, 1.7, 1.5, Color(0.42, 0.39, 0.37, 0.45), Cloud.SMOKE, up * 0.2, 1.6); if fmod(t, 0.42) < 0.07: g.fx.disc(_floor + up * 0.08, up, 1.7, Color(AMBER, 0.8), 0.4)
		if t >= DOWN: _land()
		return
	if _smoke.size() and t > DOWN + 12.0: for s: Node3D in _smoke: s.queue_free()
	if t > DOWN + 12.0: _smoke = []
	var left := DOWN + STAYS - t; var on := not spent and (left > 6.0 or fmod(left, 0.5) < 0.3); _column.visible = on; _lamp.visible = on # the last few seconds it blinks

func _land() -> void:
	landed = true; _pod.position.y = 0.0; var s := g.arena.surface(_floor, up); var dust: Color = s[1]; var x := kind == "xeno"
	Sfx.play("thud", _floor + up * 0.5, 6.0, 0.92 if x else 1.0); g.fx.sparks(_floor + up * 0.2, up, Color("ffc27a"), true); g.fx.light(_floor + up * 0.6, Color("ffc48a"), 7.0, 9.0, 0.16)
	for i in 9: var a := i * TAU / 9.0 + randf() * 0.4; var o := global_basis * Vector3(cos(a), 0, sin(a)); g.fx.cloud.puff(_floor + o * 0.5 + up * 0.2, o * randf_range(3.0, 6.0) + up * 0.7, 0.4, randf_range(1.2, 2.0), randf_range(1.2, 2.4), Color(dust.r, dust.g, dust.b, 0.5), Cloud.SMOKE, up * 0.25, 2.4)
	for i in 6: var a := i * TAU / 6.0 + randf() * 0.5; var o := global_basis * Vector3(cos(a), 0, sin(a)); g.fx.cloud.puff(_floor + o * 0.3, up * 1.0 + o * 0.6, 0.5, randf_range(1.3, 2.0), randf_range(0.7, 1.1), Color(dust.r * 0.8, dust.g * 0.8, dust.b * 0.8, 0.9), Cloud.FAN)
	var b := StaticBody3D.new(); b.collision_layer = 1 | 8; b.collision_mask = 0; var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.50; cy.height = 1.7; cs.shape = cy; cs.position.y = 0.85; b.add_child(cs); _pod.add_child(b); b.reset_physics_interpolation()
	for r: Robot in g.robots: # nobody likes one on the head
		if not r.alive or not r.mine: continue
		var d := r.global_position - _floor; var far := d.length(); if far > 3.2: continue
		d = d.slide(up); d = d.normalized() if d.length() > 0.1 else global_basis.z; if far < 1.0: r.global_position = _floor + d * 1.05 + up * 0.1
		r.shove((d * 9.0 + up * 3.5) * (1.0 - far / 4.0))
	if g.player and g.player.pilot and g.player.alive: var far := g.player.global_position.distance_to(_floor); if far < 26.0: g.player.pilot.shake(0.9 * (1.0 - far / 26.0))
	_settle(s[0] in ["earth", "snow"])

## What belongs round it, if the ground is flat enough for it: earth thrown up, the parachute, and smoke.
func _settle(soft: bool) -> void:
	var flat := func(at: Vector3, r: float, most: float) -> bool:
		for i in 6: var o := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * r; var p := global_transform * (at + o); var h := _ray(p + up * 1.2, p - up * 1.2); if h.is_empty() or absf((h.position as Vector3 - _floor).dot(up)) > most: return false
		return true
	if soft and flat.call(Vector3.ZERO, 1.05, 0.13): var m := MeshInstance3D.new(); m.mesh = Models.mesh("SM_Crate_Mound"); m.material_override = g.arena._ground_mat(); m.visibility_range_end = 60.0; add_child(m)
	if kind == "anthro" and flat.call(Vector3(1.75, 0, 0.35), 0.75, 0.10): var m := MeshInstance3D.new(); m.mesh = Models.mesh("SM_Crate_Anthro_Chute"); add_child(m); Models.skin(m, COAT.anthro); m.visibility_range_end = 70.0
	for e: Array in ([[Vector3(-0.50, 0.80, -0.15), 0.55, 3.2, 1.0], [Vector3(0.10, 1.70, -0.25), 0.60, 3.4, 4.0]] if kind == "anthro" else [[Vector3(-0.58, 0.02, -0.34), 0.45, 2.8, 0.0], [Vector3(0.74, 0.02, -0.30), 0.44, 2.9, 6.0]]): _smoke.append(_wisp(e[0], e[1], e[2], e[3]))
static var _card: ArrayMesh
static func _sheet() -> ArrayMesh:
	if _card == null: # one plane that stands up and turns to whoever looks
		var q := PlaneMesh.new(); q.size = Vector2.ONE; q.subdivide_depth = 14; q.subdivide_width = 1; var a := q.get_mesh_arrays(); var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in uv.size(): uv[i] = Vector2(V[i].x + 0.5, V[i].z + 0.5)
		a[Mesh.ARRAY_TEX_UV] = uv; _card = ArrayMesh.new(); _card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _card
func _wisp(at: Vector3, half: float, high: float, id: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = _sheet(); m.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, high + 0.5, 4)); var s := ShaderMaterial.new(); s.shader = load("res://shaders/wisp.gdshader"); m.material_override = s; m.set_instance_shader_parameter("shape", Vector4(half, high, 0.12, id)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 50.0; add_child(m); m.position = at; return m

## Somebody helped themselves.
func serve(r: Robot) -> void:
	Sfx.play("mag_in", _floor + up, 0.0, 0.9); g.fx.light(_floor + up * 1.0 + global_basis.z * 0.6, _lamp.light_color, 3.0, 5.0, 0.2); if r == g.player: spent = true
## Its time is up.
func leave() -> void:
	if g.fx and landed: g.fx.smoke(_floor, up, Color(0.5, 0.48, 0.46, 0.8), 1.6); g.fx.smoke(_floor + up * 0.8, up, Color(0.5, 0.48, 0.46, 0.8), 1.3)
	queue_free()
