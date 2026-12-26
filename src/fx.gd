class_name Fx extends Node3D
## Pooled visual effects: tracers, sparks, blasts and flashes. Robot wreckage lives in wreck.gd.

static var _m := {}
static func mat(mode: int) -> ShaderMaterial:
	if not _m.has(mode):
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/fx.gdshader"); s.set_shader_parameter("mode", mode); _m[mode] = s
	return _m[mode]

var arena: Arena
var _beams: Array = []
var _bi := 0
var _shells: Array = []
var _si := 0
var _lights: Array = []
var _li := 0
var _sparks: Array = []
var _pi := 0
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
	wrecks.arena = arena; add_child(wrecks)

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

## How a robot goes: see wreck.gd. "head", "core", "leg" or "limb", or "burst" for a core that has done its waiting.
var wrecks := Wreck.new(self)
func wreck(rig: RobotRig, vel: Vector3, how: String, dir: Vector3) -> void: wrecks.add(rig, vel, how, dir)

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
