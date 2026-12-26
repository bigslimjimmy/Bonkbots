class_name Fx extends Node3D
## Pooled visual effects: tracers, sparks, blasts, flashes and robot wreckage.

static var _m := {}
static func mat(mode: int) -> ShaderMaterial:
	if not _m.has(mode):
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/fx.gdshader"); s.set_shader_parameter("mode", mode); _m[mode] = s
	return _m[mode]

static func zap(mode: int) -> ShaderMaterial: # what the energy weapons are drawn with
	if not _m.has(100 + mode):
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/zap.gdshader"); s.set_shader_parameter("mode", mode); _m[100 + mode] = s
	return _m[100 + mode]

var arena: Arena
var _ribbons: Array = []    # lightning, beams and helices, see zap.gdshader
var _ri := 0
var _burns: MultiMesh       # scorch marks, all in one draw
var _burn: Array = []
var _bui := 0
var _beams: Array = []
var _bi := 0
var _shells: Array = []
var _si := 0
var _lights: Array = []
var _li := 0
var _sparks: Array = []
var _pi := 0
var _wreck: Array = []
var _smoke: Array = []
var _mi_ := 0
var _discs: Array = []
var _later: Array = []      # [seconds, what]

func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	var bm := BoxMesh.new(); bm.size = Vector3(1, 1, 1)
	for i in 56: _beams.append({n = _mi(bm, 0), t = 0.0, d = 0.1, w = 0.02, c = Color.WHITE})
	var sm := SphereMesh.new(); sm.radius = 1; sm.height = 2; sm.radial_segments = 24; sm.rings = 12
	for i in 12: _shells.append({n = _mi(sm, 1), t = 0.0, d = 0.4, r = 5.0, c = Color.WHITE})
	for i in 8:
		var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; add_child(l); _lights.append({n = l, t = 0.0, d = 0.1, e = 1.0})
	for i in 26:
		var p := CPUParticles3D.new(); var q := BoxMesh.new(); q.size = Vector3(0.035, 0.035, 0.16)
		p.mesh = q; p.material_override = mat(0); p.emitting = false; p.one_shot = true; p.explosiveness = 1.0; p.amount = 10 if i < 20 else 60
		p.lifetime = 0.35 if i < 20 else 0.8; p.spread = 60 if i < 20 else 180; p.initial_velocity_min = 2 if i < 20 else 5; p.initial_velocity_max = 9 if i < 20 else 22
		p.gravity = Vector3.ZERO; p.damping_min = 6; p.damping_max = 12; p.particle_flag_align_y = false; p.direction = Vector3.UP
		p.scale_amount_min = 0.6; p.scale_amount_max = 1.4 if i < 20 else 1.9
		var cv := Curve.new(); cv.add_point(Vector2(0, 1)); cv.add_point(Vector2(1, 0)); p.scale_amount_curve = cv
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p); _sparks.append(p)

	var pm := ShaderMaterial.new(); pm.shader = load("res://shaders/puff.gdshader"); var qm := QuadMesh.new(); qm.size = Vector2(1, 1)
	for i in 14: # smoke: even ones rise in a stem, odd ones roll outwards into a cap
		var p := CPUParticles3D.new(); p.mesh = qm; p.material_override = pm; p.emitting = false; p.one_shot = true; p.local_coords = false; p.amount = 12 if i % 2 else 9; p.lifetime = 2.3 if i % 2 else 1.7; p.explosiveness = 0.88 if i % 2 else 0.55
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.32 if i % 2 else 0.14; p.gravity = Vector3.ZERO; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.spread = 62 if i % 2 else 9; p.initial_velocity_min = 2.6 if i % 2 else 1.4; p.initial_velocity_max = 5.0 if i % 2 else 4.6; p.damping_min = 2.6; p.damping_max = 4.2
		var cv := Curve.new(); cv.add_point(Vector2(0, 0.35)); cv.add_point(Vector2(0.25, 0.9)); cv.add_point(Vector2(1, 1.0)); p.scale_amount_curve = cv; p.scale_amount_min = 0.9 if i % 2 else 0.55; p.scale_amount_max = 1.9 if i % 2 else 1.0; add_child(p); _smoke.append(p)
	var tm := TorusMesh.new(); tm.inner_radius = 0.90; tm.outer_radius = 1.0; tm.rings = 36; tm.ring_segments = 5
	for i in 8: _discs.append({n = _mi(tm, 0), t = 0.0, d = 0.4, r = 1.0, c = Color.WHITE})

	_energy()

func _energy() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); st.set_normal(Vector3.UP); for i in 81: for x: float in [0.0, 1.0]: st.set_uv(Vector2(x, i / 80.0)); st.add_vertex(Vector3(x * 2.0 - 1.0, 0, i / 80.0))
	var strip := st.commit(); strip.custom_aabb = AABB(Vector3(-1, -1, 0), Vector3(2, 2, 1))
	for i in 40: var n := _mi(strip, 0); n.material_override = zap(0); _ribbons.append({n = n, t = 0.0, d = 0.1, w = 0.05, c = Color.WHITE, wild = 0.0, key = 0})
	var q := QuadMesh.new(); q.size = Vector2(2, 2); _burns = MultiMesh.new(); _burns.transform_format = MultiMesh.TRANSFORM_3D; _burns.use_custom_data = true; _burns.mesh = q; _burns.instance_count = 72; _burns.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	var mm := MultiMeshInstance3D.new(); mm.multimesh = _burns; mm.material_override = zap(2); mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mm)
	for i in 72: _burn.append([0.0, randf()]); _burns.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))

## A lit band from a to b. wild over 0 makes it lightning, under 0 a helix of that radius. The same key moves the band instead of adding one.
func ribbon(a: Vector3, b: Vector3, c: Color, w := 0.05, d := 0.1, wild := 0.0, key := 0) -> void:
	if not a.is_finite() or not b.is_finite() or a.distance_squared_to(b) < 0.01: return
	var e: Dictionary = {}; if key: for q: Dictionary in _ribbons: if q.key == key and q.t > 0.0: e = q; break
	if e.is_empty(): _ri = (_ri + 1) % _ribbons.size(); e = _ribbons[_ri]; e.n.set_instance_shader_parameter("shape", Vector4(w, wild, randf() * 9.0, 0.0))
	elif e.w != w or e.wild != wild: e.n.set_instance_shader_parameter("shape", Vector4(w, wild, float(key % 97), 0.0))
	e.t = d; e.d = d; e.w = w; e.c = c; e.wild = wild; e.key = key; var z := b - a; var x := z.cross(Vector3.UP if absf(z.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	e.n.transform = Transform3D(Basis(x, z.cross(x).normalized(), z), a); e.n.visible = true; e.n.set_instance_shader_parameter("tint", c)

## A glowing burn that cools to soot and fades.
func scorch(p: Vector3, n: Vector3, size: float) -> void:
	if not p.is_finite() or n.length_squared() < 0.5: return
	_bui = (_bui + 1) % _burn.size(); _burn[_bui][0] = 5.0; var y := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT; var x := y.cross(n).normalized()
	_burns.set_instance_transform(_bui, Transform3D(Basis(x, n.cross(x), n).rotated(n, randf() * TAU).scaled_local(Vector3(size, size, 1.0)), p + n * 0.012)); _burns.set_instance_custom_data(_bui, Color(0.0, _burn[_bui][1], 0, 0))

## A flat ring racing outwards, square to `up`.
func disc(p: Vector3, up: Vector3, r: float, c: Color, d := 0.4) -> void:
	var e: Dictionary = _discs.pop_front(); _discs.append(e); e.t = d; e.d = d; e.r = r; e.c = c; e.n.position = p; e.b = Arena.frame(Vector3.ZERO, up, randf()).basis.orthonormalized(); e.n.basis = e.b * 0.05; e.n.visible = true

## size 1 is a robot's worth: a stem and a cap, like the drawing.
func smoke(p: Vector3, up: Vector3, col: Color, size := 1.0, stem := true) -> void:
	_mi_ = (_mi_ + 1) % (_smoke.size() / 2)
	for i in 2:
		if i == 0 and not stem: continue
		var s: CPUParticles3D = _smoke[_mi_ * 2 + i]; s.position = p + up * (1.5 * size if i and stem else 0.1); s.direction = up; s.color = col; s.scale = Vector3.ONE * size; s.restart()

func later(t: float, what: Callable) -> void: _later.append([t, what])

func _mi(m: Mesh, mode: int) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mat(mode); n.visible = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n

func beam(a: Vector3, b: Vector3, c: Color, w := 0.025, d := 0.07) -> void:
	var len_ := a.distance_to(b)
	if not (len_ >= 0.5 and len_ < 5000.0): return # also catches broken numbers
	_bi = (_bi + 1) % _beams.size(); var e: Dictionary = _beams[_bi]
	var z := (a - b) / len_
	var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
	e.basis = Basis(x, z.cross(x), z); e.len = len_; e.t = d; e.d = d; e.w = w
	e.n.position = (a + b) * 0.5; e.n.visible = true; e.n.set_instance_shader_parameter("tint", c)
	e.n.basis = e.basis * Basis.from_scale(Vector3(w, w, len_))

func shell(p: Vector3, r: float, c: Color, d := 0.4) -> void:
	if not p.is_finite(): return
	_si = (_si + 1) % _shells.size(); var e: Dictionary = _shells[_si]
	e.t = d; e.d = d; e.r = r; e.c = c; e.n.position = p; e.n.scale = Vector3.ONE * 0.1; e.n.visible = true

func light(p: Vector3, c: Color, e := 3.0, r := 8.0, d := 0.08) -> void:
	if not p.is_finite(): return
	_li = (_li + 1) % _lights.size(); var o: Dictionary = _lights[_li]
	o.t = d; o.d = d; o.e = e; o.n.position = p; o.n.light_color = c; o.n.omni_range = r; o.n.light_energy = e; o.n.visible = true

func sparks(p: Vector3, n: Vector3, c: Color, big := false) -> void:
	if not p.is_finite() or not n.is_finite(): return
	var s: CPUParticles3D
	if big: s = _sparks[20 + randi() % 6]
	else: _pi = (_pi + 1) % 20; s = _sparks[_pi]
	s.position = p; s.direction = n; s.set_instance_shader_parameter("tint", c); s.restart()

func blast(p: Vector3, r: float, c: Color) -> void:
	if not p.is_finite(): return
	shell(p, r, c, 0.45); shell(p, r * 0.45, Color.WHITE, 0.2); light(p, c, 9.0, r * 2.5, 0.35); sparks(p, Vector3.UP, c, true)
	if r > 3.0: var g := arena.gravity_at(p); smoke(p, -g.normalized() if g.length() > 0.1 else Vector3.UP, Color(0.40, 0.36, 0.33, 0.9), clampf(r / 5.5, 0.6, 1.3), false)

## How a robot goes, after the storyboard. "head": the head tips off its neck in a ring of sparks and the body stands
## there a moment before it notices. "core": the chest bursts, arms leave sideways, smoke climbs off the hips, and the legs
## stay standing. "limb": it folds up.
func wreck(rig: RobotRig, vel: Vector3, how: String, dir: Vector3) -> void:
	if not rig.global_transform.is_finite() or not vel.is_finite(): return
	var up := rig.global_basis.y; var chest := rig.torso.global_transform * Vector3(0, 0.36, 0); var neck := rig.head.global_position; var ash := Color(0.42, 0.38, 0.35, 0.95)
	var legs_ := []; for l: Array in rig.legs: legs_.append_array(l)
	for m: MeshInstance3D in rig.meshes:
		var c := MeshInstance3D.new(); c.mesh = m.mesh; c.material_override = Parts.material("mech"); Models.copy_paint(m, c)
		add_child(c); c.global_transform = m.global_transform.orthonormalized()
		var w := {n = c, a = Vector3(randfn(0, 1), randfn(0, 1), 0.1).normalized(), s = randf_range(2, 6), t = randf_range(2.8, 3.8), hold = 0.0}; var out := (c.global_position - rig.global_position); out = (out - up * out.dot(up)).normalized()
		w.v = vel * 0.5 + Vector3(randfn(0, 1.4), randfn(0, 1.4), randfn(0, 1.4)) + up * 1.5 + dir * 2.0
		match how:
			"core":
				if m in legs_: w.hold = randf_range(0.75, 0.85); w.v = out * 0.7 + dir * 0.8; w.s = 1.6; w.a = up.cross(out + dir * 0.6).normalized(); w.t += 1.0
				elif m == rig.torso: w.v = vel * 0.3 + up * 4.5 - rig.global_basis.z * -3.0 + dir * 2.0; w.s = 7.0; w.a = rig.global_basis.x
				elif m == rig.head: w.v = vel * 0.3 + up * 12.0 + dir * 1.5; w.s = 11.0; w.pop = true
				else: w.v = vel * 0.3 + out * randf_range(7, 11) + up * randf_range(5, 8); w.s = randf_range(9, 15); w.trail = true
			"head":
				if m == rig.head: w.v = vel * 0.4 + up * 10.5 + dir * 5.0 + rig.global_basis.z * 1.5; w.s = 12.0; w.a = rig.global_basis.x; w.t = 4.5; w.pop = true
				else: w.hold = 0.62 + (0.0 if m in legs_ else 0.05); w.v = dir * 1.6 + out * 0.8; w.s = randf_range(1.5, 3.5); w.t += 0.8
		_wreck.append(w)
	match how:
		"head":
			sparks(neck, up, Color("ffd166"), true); light(neck, Color("ffd166"), 5.0, 8.0, 0.25); disc(neck, up, 1.25, Color("fff0c0"), 0.32); disc(neck + up * 0.22, (up + dir * 0.25).normalized(), 0.8, Color("63e6d0"), 0.45); smoke(neck + up * 0.1, (up - dir * 0.5).normalized(), ash, 0.42, false)
			for k in 3: later(0.16 + k * 0.17, func(): sparks(neck, up, Color("9fe8ff")); light(neck, Color("9fe8ff"), 2.0, 4.0, 0.06))
		"core":
			smoke(chest, up, ash, 1.0); disc(chest, (up + dir * 0.3).normalized(), 3.4, Color("ffb050"), 0.4); var f := Arena.frame(chest, up)
			for k in 9: var a := k * TAU / 9.0 + randf() * 0.4; var d := (f.basis.x * cos(a) + f.basis.z * sin(a) + up * randf_range(0.1, 1.1)).normalized(); beam(chest + d * 0.7, chest + d * randf_range(2.4, 4.6), Color("ffe0a0"), 0.035, 0.22)
			later(0.4, func(): sparks(rig_hip(chest, up), up, Color("ffb060")))
		_: smoke(chest, up, ash, 0.45, false)

static func rig_hip(chest: Vector3, up: Vector3) -> Vector3: return chest - up * 0.45

func _process(dt: float) -> void:
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] <= 0.0: var e: Array = _later[i]; _later.remove_at(i); e[1].call()
	for e: Dictionary in _discs:
		if e.t > 0.0:
			e.t -= dt; var k: float = 1.0 - maxf(0.0, e.t / e.d); e.n.basis = e.b * Basis.from_scale(Vector3(1, 0.25, 1) * (0.05 + e.r * (1.0 - pow(1.0 - k, 2.5)))); var c: Color = e.c; c.a = 1.0 - k; e.n.set_instance_shader_parameter("tint", c); if e.t <= 0.0: e.n.visible = false
	for e: Dictionary in _beams:
		if e.t > 0.0:
			e.t -= dt; var k: float = maxf(0.0, e.t / e.d)
			if e.t <= 0.0: e.n.visible = false
			else: e.n.basis = e.basis * Basis.from_scale(Vector3(e.w * k + 0.001, e.w * k + 0.001, e.len))
	for e: Dictionary in _ribbons:
		if e.t > 0.0:
			e.t -= dt
			if e.t <= 0.0: e.n.visible = false; e.key = 0
			elif e.key == 0: var c: Color = e.c; c.a *= e.t / e.d; e.n.set_instance_shader_parameter("tint", c)
	for i in _burn.size():
		if _burn[i][0] > 0.0: _burn[i][0] -= dt; _burns.set_instance_custom_data(i, Color(1.0 - maxf(0.0, _burn[i][0]) / 5.0, _burn[i][1], 0, 0)); if _burn[i][0] <= 0.0: _burns.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	for e: Dictionary in _shells:
		if e.t > 0.0:
			e.t -= dt; var k: float = 1.0 - maxf(0.0, e.t / e.d)
			e.n.scale = Vector3.ONE * (0.1 + e.r * (1.0 - pow(1.0 - k, 3.0))); var c: Color = e.c; c.a = 1.0 - k
			e.n.set_instance_shader_parameter("tint", c)
			if e.t <= 0.0: e.n.visible = false
	for e: Dictionary in _lights:
		if e.t > 0.0:
			e.t -= dt; e.n.light_energy = e.e * maxf(0.0, e.t / e.d)
			if e.t <= 0.0: e.n.visible = false
	for i in range(_wreck.size() - 1, -1, -1):
		var w: Dictionary = _wreck[i]; w.t -= dt
		if w.hold > 0.0: w.hold -= dt; w.n.rotate(w.a, sin(w.hold * 31.0) * 0.12 * dt); continue
		if w.has("trail") and randf() < dt * 14.0: sparks(w.n.position, -w.v.normalized(), Color("ffb060"))
		if w.t <= 0.0: w.n.queue_free(); _wreck.remove_at(i); continue
		if w.s > 0.0:
			var g := arena.gravity_at(w.n.position); var nv: Vector3 = w.v + g * dt
			var q := PhysicsRayQueryParameters3D.create(w.n.position, w.n.position + nv * dt + g.normalized() * 0.12, 1)
			var h := get_world_3d().direct_space_state.intersect_ray(q) if Engine.get_process_frames() % 2 == 0 else {}
			if h: nv = nv.bounce(h.normal) * (0.7 if w.has("pop") else 0.4); if w.has("pop") and nv.length() > 3.0: Sfx.play("boing", w.n.position, -8.0, 1.5)
			if h: w.s *= 0.5; if nv.length() < 1.0: w.s = 0.0
			w.v = nv; w.n.position += nv * dt; w.n.rotate(w.a, w.s * dt)
		if w.t < 0.4: w.n.scale = Vector3.ONE * maxf(0.01, w.t / 0.4)
