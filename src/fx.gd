class_name Fx extends Node3D
## Pooled visual effects: tracers, sparks, blasts and flashes. Robot wreckage lives in wreck.gd.

static var _m := {}
## Says whether any of the box can be seen, for things that needn't move while nobody looks. Without a screen everything counts as seen.
class Watcher extends VisibleOnScreenNotifier3D:
	static var blind := DisplayServer.get_name() == "headless"
	var born := Engine.get_process_frames()
	func sees() -> bool: return blind or is_on_screen() or Engine.get_process_frames() < born + 6 # it hasn't had the time to look yet
static func watcher(on: Node3D, box: AABB) -> Watcher: var w := Watcher.new(); w.aabb = box; on.add_child(w); return w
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
var cloud := Cloud.new()    # smoke, sparks, spent cases, marks
var _flames: Array = []     # [node, seconds left, how long]
var _discs: Array = []
var _later: Array = []      # [seconds, what]

func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	process_priority = 20 # after the pilot has put the gun where it is seen (10)
	var bm := BoxMesh.new(); bm.size = Vector3(1, 1, 1)
	for i in 56: _beams.append({n = _mi(bm, 0), t = 0.0, d = 0.1, w = 0.02, c = Color.WHITE, b = Vector3.ZERO, who = null, gun = ""})
	var sm := SphereMesh.new(); sm.radius = 1; sm.height = 2; sm.radial_segments = 40; sm.rings = 20
	for i in 12: _shells.append({n = _mi(sm, 1), t = 0.0, d = 0.4, r = 5.0, c = Color.WHITE})
	for i in 8:
		var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; add_child(l); _lights.append({n = l, t = 0.0, d = 0.1, e = 1.0})
	var tm := TorusMesh.new(); tm.inner_radius = 0.975; tm.outer_radius = 1.0; tm.rings = 36; tm.ring_segments = 5
	for i in 8: _discs.append({n = _mi(tm, 0), t = 0.0, d = 0.4, r = 1.0, c = Color.WHITE, who = null, gun = "", to = Vector3.ZERO, on = 0.0})
	add_child(cloud); var e := arena.daylight(); cloud.daylight(e[0], e[1], e[2], e[3]); wrecks.arena = arena; add_child(wrecks)

	_energy()

func _energy() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); st.set_normal(Vector3.UP); for i in 81: for x: float in [0.0, 1.0]: st.set_uv(Vector2(x, i / 80.0)); st.add_vertex(Vector3(x * 2.0 - 1.0, 0, i / 80.0))
	var strip := st.commit(); strip.custom_aabb = AABB(Vector3(-1, -1, 0), Vector3(2, 2, 1))
	for i in 40: var n := _mi(strip, 0); n.material_override = zap(0); _ribbons.append({n = n, t = 0.0, d = 0.1, w = 0.05, c = Color.WHITE, wild = 0.0, key = 0, b = Vector3.ZERO, who = null, gun = ""})
	var q := QuadMesh.new(); q.size = Vector2(2, 2); _burns = MultiMesh.new(); _burns.transform_format = MultiMesh.TRANSFORM_3D; _burns.use_custom_data = true; _burns.mesh = q; _burns.instance_count = 72; _burns.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	var mm := MultiMeshInstance3D.new(); mm.multimesh = _burns; mm.material_override = zap(2); mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mm)
	for i in 72: _burn.append([0.0, randf()]); _burns.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))

## A lit band from a to b. wild over 0 makes it lightning, under 0 a helix of that radius. The same key moves the band instead of adding one.
## who: whose shot it was. As long as it glows it starts at the barrel of the gun, wherever that has got to.
func ribbon(a: Vector3, b: Vector3, c: Color, w := 0.05, d := 0.1, wild := 0.0, key := 0, who: Robot = null) -> void:
	if not a.is_finite() or not b.is_finite() or a.distance_squared_to(b) < 0.01: return
	var e: Dictionary = {}; if key: for q: Dictionary in _ribbons: if q.key == key and q.t > 0.0: e = q; break
	if e.is_empty(): _ri = (_ri + 1) % _ribbons.size(); e = _ribbons[_ri]; e.n.set_instance_shader_parameter("shape", Vector4(w, wild, randf() * 9.0, 0.0))
	elif e.w != w or e.wild != wild: e.n.set_instance_shader_parameter("shape", Vector4(w, wild, float(key % 97), 0.0))
	e.t = d; e.d = d; e.w = w; e.c = c; e.wild = wild; e.key = key; e.b = b; e.who = who; e.gun = who.gun_key() if who else ""
	_lay(e.n, a, b); e.n.visible = true; e.n.set_instance_shader_parameter("tint", c)

static func _lay(n: Node3D, a: Vector3, b: Vector3) -> void:
	var z := b - a; var x := z.cross(Vector3.UP if absf(z.normalized().y) < 0.95 else Vector3.RIGHT).normalized(); n.transform = Transform3D(Basis(x, z.cross(x).normalized(), z), a)
## Where the shot of `e` starts now. INF: nobody holds that gun any more, it stays where it is.
static func _barrel(e: Dictionary) -> Vector3:
	var o: Robot = e.who if is_instance_valid(e.who) else null; if o == null or not o.alive or not o.is_inside_tree() or o.gun_key() != e.gun: e.who = null; return Vector3.INF
	return Energy.muzzle(o)

## A glowing burn that cools to soot and fades.
func scorch(p: Vector3, n: Vector3, size: float) -> void:
	if not p.is_finite() or n.length_squared() < 0.5: return
	_bui = (_bui + 1) % _burn.size(); _burn[_bui][0] = 5.0; var y := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT; var x := y.cross(n).normalized()
	_burns.set_instance_transform(_bui, Transform3D(Basis(x, n.cross(x), n).rotated(n, randf() * TAU).scaled_local(Vector3(size, size, 1.0)), p + n * 0.012)); _burns.set_instance_custom_data(_bui, Color(0.0, _burn[_bui][1], 0, 0))

## A flat ring racing outwards, square to `up`.
## who, to, on: a ring round the shot of `who` that ends at `to`, so many metres from the barrel. It goes where the barrel goes.
func disc(p: Vector3, up: Vector3, r: float, c: Color, d := 0.4, who: Robot = null, to := Vector3.ZERO, on := 0.0) -> void:
	var e: Dictionary = _discs.pop_front(); _discs.append(e); e.who = who; e.gun = who.gun_key() if who else ""; e.to = to; e.on = on; e.t = d; e.d = d; e.r = r; e.c = c; e.n.position = p; e.b = Arena.frame(Vector3.ZERO, up, randf()).basis.orthonormalized(); e.n.basis = e.b * 0.05; e.n.visible = true

## A column of smoke. size 1 is a robot's worth.
func smoke(p: Vector3, up: Vector3, col: Color, size := 1.0, _stem := true) -> void:
	for i in 6: cloud.puff(p + up * i * 0.16 * size + _any() * 0.12 * size, up * randf_range(0.7, 2.2) + _any() * 0.7, 0.35 * size, randf_range(1.2, 2.0) * size, randf_range(1.6, 3.0), Color(col.r, col.g, col.b, col.a * 0.75), Cloud.EMBER if i < 3 else Cloud.SMOKE, up * 0.5, 1.6, i * 0.03)

static func _any() -> Vector3: return Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).limit_length(2.0) * 0.6

func later(t: float, what: Callable) -> void: _later.append([t, what])

func _mi(m: Mesh, mode: int) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mat(mode); n.visible = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n

func beam(a: Vector3, b: Vector3, c: Color, w := 0.025, d := 0.07, who: Robot = null) -> void:
	var len_ := a.distance_to(b)
	if not (len_ >= 0.5 and len_ < 5000.0): return # also catches broken numbers
	_bi = (_bi + 1) % _beams.size(); var e: Dictionary = _beams[_bi]
	_span(e, a, b); e.t = d; e.d = d; e.w = w; e.b = b; e.who = who; e.gun = who.gun_key() if who else ""
	e.n.visible = true; e.n.set_instance_shader_parameter("tint", c)
	e.n.basis = e.basis * Basis.from_scale(Vector3(w, w, len_))

static func _span(e: Dictionary, a: Vector3, b: Vector3) -> void:
	var len_ := maxf(a.distance_to(b), 0.01); var z := (a - b) / len_; var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized(); e.basis = Basis(x, z.cross(x), z); e.len = len_; e.n.position = (a + b) * 0.5

## A Packet Dash: streaks along the way it goes and a ring where it pushed off. No sphere, that is what mending looks like.
const DASH := [Color("63e6ff"), Color("b06bff")]
## inside: seen out of the robot that does it. Then the streaks go by around the view and never through it.
func dash(p: Vector3, way: Vector3, up: Vector3, alien: bool, inside := false) -> void:
	if not p.is_finite() or way.length_squared() < 0.1: return
	var c: Color = DASH[int(alien)]; var x := way.cross(up).normalized(); disc(p + up * 0.12, up, 1.7, c, 0.32); light(p + up, c, 2.5, 6.0, 0.16)
	var wild := 0.3 if alien else 0.0
	if inside:
		for i in 11: var a := (i + randf()) * TAU / 11.0; var o := (x * cos(a) + up * sin(a) * 0.8) * randf_range(1.05, 1.7) + up * 1.6; var from := randf_range(1.6, 3.0); ribbon(p + o + way * from, p + o + way * (from + randf_range(1.6, 3.4)), Color(c, 0.9), 0.02, randf_range(0.14, 0.26), wild * 0.4)
		return
	for i in 8: var o := x * (0.30 if i % 2 else -0.30) * randf_range(0.5, 1.4) + up * (0.2 + i * 0.22); ribbon(p + o - way * randf_range(0.2, 0.9), p + o + way * randf_range(2.0, 4.0), c, 0.03, randf_range(0.20, 0.36), wild)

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
	var g := arena.gravity_at(p) * 0.5; cloud.shower(p, n, 34 if big else 9, 13.0 if big else 8.0, 0.9 if big else 0.5, 0.7 if big else 0.4, c, g, 3.0, 0.007)

## Gravity at a point, and how far it is to the ground from there.
func _below(p: Vector3) -> Array:
	var g := arena.gravity_at(p); if g.length() < 0.1: return [Vector3.ZERO, 90.0]
	var d := g.normalized(); var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p - d * 0.05, p + d * 9.0, 1)); return [g, p.distance_to(h.position) if h else 90.0]

## A round hits scenery. d: the way it was going.
func hit(p: Vector3, n: Vector3, d: Vector3, id: String, small := false, alien := false) -> void:
	if not p.is_finite() or not n.is_finite() or n.length_squared() < 0.5: return
	var s := arena.surface(p, n); Sfx.lands(s[0], p, float({"sniper": 1.7, "magnum": 1.35, "lmg": 1.15}.get(id, 1.0)), small); var k: float = {"sniper": 1.7, "magnum": 1.35, "shotgun": 0.75, "lmg": 1.15, "minigun": 1.0, "pistol": 0.8, "smg": 0.75, "machpistol": 0.7}.get(id, 1.0); var off := (n * 1.1 + d.bounce(n)).normalized(); var g := arena.gravity_at(p); var c: Color = s[1]
	if alien: _splash(p, n, off, k, small)
	match s[0]:
		"metal":
			cloud.shower(p, off, 5 if small else int(11 * k), 15.0, 0.42, 0.42, Color("ffb868"), g * 0.6, 2.5, 0.005); cloud.mark(p, n, randf_range(0.10, 0.14) * k, Cloud.METAL)
			if not small: cloud.puff(p + n * 0.03, n * 1.2, 0.05, 0.42 * k, 0.5, Color(0.5, 0.5, 0.5, 0.30))
		"earth", "snow":
			cloud.puff(p, n, 0.16, randf_range(0.8, 1.25) * k, randf_range(0.45, 0.7), Color(c.r, c.g, c.b, 0.85), Cloud.FAN); cloud.mark(p, n, randf_range(0.16, 0.26) * k, Cloud.EARTH)
			if not small: cloud.puff(p + n * 0.15, n * 1.4 + _any() * 0.4, 0.2, 1.1 * k, 1.5, Color(c.r, c.g, c.b, 0.34)); wrecks.shards(p + n * 0.05, off * 3.0, 3, 0.0, 1.6, 0.4)
		_:
			cloud.puff(p, n, 0.10, randf_range(0.55, 0.85) * k, randf_range(0.35, 0.55), Color(c.r, c.g, c.b, 0.85), Cloud.FAN); cloud.shower(p, off, 2 if small else 4, 11.0, 0.45, 0.22, Color("ffc890"), g * 0.6, 2.5, 0.004); cloud.mark(p, n, randf_range(0.13, 0.20) * k, Cloud.STONE)
			if not small: cloud.puff(p + n * 0.08, n * 1.6 + _any() * 0.3, 0.12, 0.85 * k, 1.1, Color(c.r, c.g, c.b, 0.36)); wrecks.shards(p + n * 0.05, off * 3.4, 2, 0.0, 1.8, 0.35)

## What a Xenobot's gun throws leaves light behind where it lands.
const VIOLET := Color("b45cff")
func _splash(p: Vector3, n: Vector3, off: Vector3, k: float, small: bool) -> void:
	cloud.shower(p, off, 4 if small else 9, 8.0, 0.7, 0.34, Color("d9a4ff"), Vector3.ZERO, 90.0, 0.006); cloud.puff(p + n * 0.04, n * 0.5, 0.08, 0.55 * k, 0.22, Color(0.62, 0.26, 1.0, 0.85), Cloud.EMBER)
	if not small: light(p + n * 0.25, VIOLET, 2.4, 4.0, 0.12)

## A round hits a robot: paint, sparks and a wisp of smoke.
func strike(p: Vector3, n: Vector3, d: Vector3, small := false, alien := false) -> void:
	if not p.is_finite() or not n.is_finite(): return
	Sfx.clank(p, small)
	var off := (n + d.bounce(n) * 0.6).normalized() if n.length_squared() > 0.5 else -d
	if alien: _splash(p, off, off, 0.8, small)
	cloud.shower(p, off, 5 if small else 13, 12.0, 0.5, 0.40, Color("ffb35c"), arena.gravity_at(p) * 0.6, 1.6, 0.006)
	if not small: cloud.puff(p + off * 0.04, off * 1.4, 0.06, 0.45, 0.45, Color(0.35, 0.34, 0.33, 0.4)); cloud.puff(p, off * 0.6, 0.10, 0.34, 0.13, Color(0.5, 0.4, 0.3, 0.8), Cloud.FIRE)

## The round itself, seen as a streak on its way, and what the longest rifle leaves in the air.
func tracer(a: Vector3, b: Vector3, c: Color, id: String, alien := false, who: Robot = null) -> void:
	var l := a.distance_to(b); if not (l > 1.0 and l < 5000.0): return
	Sfx.passes(a, b)
	if alien: # a bolt of light, and the line it burns in the air
		var w: float = {"sniper": 2.0, "magnum": 1.5, "lmg": 1.2, "shotgun": 0.7, "smg": 0.8, "machpistol": 0.75, "pistol": 0.9}.get(id, 1.0); var v := 420.0 if id == "sniper" else 230.0; var u := (b - a) / l
		cloud.spark(a, u * v, l / v, Color("d79bff"), 0.026 * w, Vector3.ZERO, 90.0, 0.01, 3.2 / v); cloud.spark(a, u * v, l / v, Color("fff2ff"), 0.010 * w, Vector3.ZERO, 90.0, 0.01, 2.6 / v)
		ribbon(a, a + u * minf(l, 60.0), Color(0.70, 0.34, 1.0, 0.55), 0.030 * w, 0.40 if id == "sniper" else 0.075, 0.03 + 0.05 * w, 0, who); return
	var fast := 620.0 if id == "sniper" else 340.0; cloud.spark(a, (b - a) / l * fast, l / fast, c, 0.020 if id == "sniper" else 0.011, Vector3.ZERO, 90.0, 0.01, (9.0 if id == "sniper" else 4.5) / fast)
	if id == "sniper": beam(a, b, Color(c.r, c.g, c.b, 0.16), 0.016, 0.5, who)

const FLAME := {"rifle": [0.44, 0.17], "smg": [0.30, 0.13], "lmg": [0.58, 0.22], "shotgun": [0.62, 0.34], "sniper": [0.85, 0.34], "pistol": [0.26, 0.13], "magnum": [0.48, 0.25], "machpistol": [0.26, 0.12], "minigun": [0.50, 0.21], "missile": [0.95, 0.55]}
const FIRE_A := Color(1.0, 0.55, 0.22)
const FIRE_X := Color(0.60, 0.16, 1.0)
static var _flame_mesh: ArrayMesh
static func _fire() -> ArrayMesh:
	if _flame_mesh == null:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 2: for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_uv(c); st.set_uv2(Vector2(k, 0)); st.add_vertex(Vector3(c.x - 0.5, c.y - 0.5, 0))
		_flame_mesh = st.commit(); _flame_mesh.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	if not _m.has("flame"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/flame.gdshader"); m.set_shader_parameter("tex", load("res://tex/flame.res")); m.render_priority = 4; _m.flame = m
	return _flame_mesh
## Fire at the end of the barrel, for three frames. gun: the node that carries it, at: the muzzle in its space.
func muzzle(gun: Node3D, at: Vector3, dir: Vector3, id: String, mine := false, alien := false) -> void:
	if not FLAME.has(id) or not gun.is_inside_tree(): return
	var f: MeshInstance3D = gun.get_meta("flame") if gun.has_meta("flame") else null
	if f == null:
		f = MeshInstance3D.new(); f.mesh = _fire(); f.material_override = _m.flame; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.set_meta("part", true); gun.add_child(f); gun.set_meta("flame", f)
	var s: Array = FLAME[id]; var k := randf_range(0.8, 1.2); f.position = at; f.visible = true; f.set_instance_shader_parameter("hue", FIRE_X if alien else FIRE_A); k *= 1.45 if alien else 1.25
	f.set_instance_shader_parameter("shot", Vector4(randi() % 4 + randf() * 0.9, 0.0, s[0] * k, s[1] * k * 1.35)); f.set_meta("shot", Vector4(randi() % 4 + randf() * 0.9, 0.0, s[0] * k, s[1] * k * 1.35))
	_flames.append([f, 0.055, 0.055]); var p := gun.global_transform * at; light(p + dir * 0.25, VIOLET if alien else Color("ffb466"), 3.2 if mine else 2.6, 7.5, 0.055)
	if alien: cloud.shower(p + dir * 0.05, dir, 5, 5.0, 0.55, 0.20, Color("e0b0ff"), Vector3.ZERO, 90.0, 0.004); return
	var w: float = s[1]; cloud.puff(p + dir * 0.10, dir * randf_range(1.5, 3.0) + _any() * 0.25, w * 0.5, w * randf_range(2.2, 3.4), randf_range(0.45, 0.8), Color(0.62, 0.60, 0.58, 0.16 if mine else 0.24), Cloud.SMOKE, arena.gravity_at(p) * -0.02, 3.0)

const CASE := {"rifle": [0.045, 0.011], "smg": [0.024, 0.011], "lmg": [0.050, 0.013], "sniper": [0.085, 0.018], "pistol": [0.022, 0.011], "magnum": [0.034, 0.014], "machpistol": [0.022, 0.011], "shotgun": [0.065, 0.021]}
func case_out(gun: Node3D, id: String, v: Vector3) -> void:
	if not CASE.has(id): return
	var X := gun.global_transform.orthonormalized(); var p := X * Vector3(0.035, 0.030, 0.03); var b := _below(p); var s: Array = CASE[id]
	cloud.brass(p, v + X.basis * Vector3(randf_range(1.6, 2.6), randf_range(1.0, 1.9), randf_range(-0.2, 0.6)), (b[0] as Vector3) * 0.55, b[1], s[0], s[1], Color(0.45, 0.06, 0.03) if id == "shotgun" else Color(0.78, 0.53, 0.20))
	var g: Vector3 = b[0]; var low: float = b[1]; if g.length() > 0.1 and low < 6.0: var q := p + g.normalized() * low + X.basis.x * 1.2; Sfx.drops(id, q, sqrt(2.0 * (low + 0.1) / (g.length() * 0.55)) + 0.12, arena.surface(q, -g.normalized())[0])

func blast(p: Vector3, r: float, c: Color) -> void:
	if not p.is_finite(): return
	var b := _below(p); var g: Vector3 = b[0]; var low: float = b[1]; var up := -g.normalized() if g.length() > 0.1 else Vector3.UP
	if c.b > c.r * 0.9: # not a fire: a charge letting go
		shell(p, r, Color(c.r, c.g, c.b, 0.6), 0.40); shell(p, r * 0.4, c.lightened(0.5), 0.16); light(p, c, 9.0, r * 2.5, 0.30); cloud.shower(p, up, 40, r * 3.0, 1.0, 0.6, c.lightened(0.35), g * 0.4, low, 0.008)
		for i in 12: var q := p + _any().normalized() * r * randf_range(0.35, 0.9); ribbon(p, q, c.lightened(0.3), 0.035, randf_range(0.12, 0.35), 0.30)
		return
	var s := arena.surface(p, up); var dust: Color = s[1]; var k := r / 7.0
	shell(p, r * 1.25, Color(1.0, 0.94, 0.86, 0.10), 0.15); light(p + up * 0.6, Color("ffc48a"), 14.0, r * 3.2, 0.14); light(p + up * 1.2, Color("ff7a34"), 4.5, r * 2.4, 0.75)
	for i in 5: cloud.puff(p + _any() * r * 0.16 * minf(i, 1) + up * r * 0.12, _any() * r * 0.45 + up * r * 0.18, 0.0, r * (1.15 if i == 0 else randf_range(0.55, 0.9)), randf_range(1.0, 1.6), Color(0.26, 0.235, 0.22, 0.95), Cloud.FIRE, up * 0.9, 2.6, i * 0.035)
	for i in 9: cloud.puff(p + _any() * r * 0.2 + up * r * 0.15, _any() * r * 0.7 + up * r * randf_range(0.2, 0.7), r * 0.22, r * randf_range(0.5, 0.9), randf_range(1.8, 3.6), Color(0.27, 0.25, 0.24, 0.62), Cloud.SMOKE, up * 0.55, 2.2, 0.10 + i * 0.03)
	cloud.shower(p, up, int(56 * minf(k, 1.4)), r * 3.6, 0.82, 1.0, Color("ffa54a"), g * 0.55, low, 0.009); cloud.shower(p, up, 12, r * 2.2, 0.7, 1.7, Color("ff8a34"), g * 0.6, low, 0.020)
	if low < 1.6:
		var e := p - up * (low - 0.05); cloud.mark(e, up, r * 0.62, Cloud.SCORCH, 40.0); var x := Arena.frame(Vector3.ZERO, up).basis
		for i in 7: var a := i * TAU / 7 + randf() * 0.6; var o := x * Vector3(cos(a), 0, sin(a)); cloud.puff(e + o * r * 0.10, up * 1.0 + o * 0.55, r * 0.25, r * randf_range(0.55, 0.85), randf_range(0.7, 1.15), Color(dust.r * 0.8, dust.g * 0.8, dust.b * 0.8, 0.9), Cloud.FAN)
		for i in 10: var a := i * TAU / 10 + randf() * 0.4; var o := x * Vector3(cos(a), 0, sin(a)); cloud.puff(e + o * r * 0.2 + up * 0.25, o * r * randf_range(1.0, 1.8) + up * 0.4, r * 0.14, r * randf_range(0.36, 0.55), randf_range(1.2, 2.4), Color(dust.r, dust.g, dust.b, 0.42), Cloud.SMOKE, up * 0.25, 2.4)
	wrecks.shards(p, up * r * 0.6, 16, 0.8, r * 0.9)

## How a robot goes: see wreck.gd. "head", "core", "leg" or "limb", or "burst" for a core that has done its waiting.
var wrecks := Wreck.new(self)
func wreck(rig: RobotRig, vel: Vector3, how: String, dir: Vector3) -> void: wrecks.add(rig, vel, how, dir)

func _process(dt: float) -> void:
	if arena.kind == "cyl" and Engine.get_process_frames() % 12 == 0: var sky := arena.daylight(); cloud.daylight(sky[0], sky[1], sky[2], sky[3]) # there the light comes from the middle
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] <= 0.0: var e: Array = _later[i]; _later.remove_at(i); e[1].call()
	for i in range(_flames.size() - 1, -1, -1):
		var e: Array = _flames[i]; e[1] -= dt; var f: MeshInstance3D = e[0] if is_instance_valid(e[0]) else null
		if f == null or e[1] <= 0.0:
			_flames.remove_at(i); if f and not _flames.any(func(q: Array) -> bool: return q[0] == f): f.visible = false
		else: var s: Vector4 = f.get_meta("shot"); s.y = 1.0 - e[1] / e[2]; f.set_instance_shader_parameter("shot", s)
	for e: Dictionary in _discs:
		if e.t > 0.0:
			e.t -= dt; var k: float = 1.0 - maxf(0.0, e.t / e.d); if e.who != null: var m := _barrel(e); if m.is_finite(): var f: Vector3 = (e.to - m).normalized(); e.n.position = m + f * e.on; e.b = Arena.frame(Vector3.ZERO, f, 0.0).basis.orthonormalized()
			e.n.basis = e.b * Basis.from_scale(Vector3(1, 0.25, 1) * (0.05 + e.r * (1.0 - pow(1.0 - k, 2.5)))); var c: Color = e.c; c.a = 0.38 * pow(1.0 - k, 1.6); e.n.set_instance_shader_parameter("tint", c); if e.t <= 0.0: e.n.visible = false
	for e: Dictionary in _beams:
		if e.t > 0.0:
			e.t -= dt; var k: float = maxf(0.0, e.t / e.d); if e.who != null: var m := _barrel(e); if m.is_finite(): _span(e, m, e.b)
			if e.t <= 0.0: e.n.visible = false
			else: e.n.basis = e.basis * Basis.from_scale(Vector3(e.w * k + 0.001, e.w * k + 0.001, e.len))
	for e: Dictionary in _ribbons:
		if e.t > 0.0:
			e.t -= dt; if e.who != null: var m := _barrel(e); if m.is_finite() and m.distance_squared_to(e.b) > 0.01: _lay(e.n, m, e.b)
			if e.t <= 0.0: e.n.visible = false; e.key = 0; e.who = null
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

## Everything that would be seen for the first time in the middle of a fight is drawn once while the arena is new, far too small to notice: the graphics
## card has to be taught every kind of thing, and the first time on a Deck some of them take it a quarter of a second.
class Rehearsal extends Node3D:
	var left := 6
	func _process(_dt: float) -> void:
		var c := get_viewport().get_camera_3d(); if c == null: return
		global_transform = Transform3D(c.global_basis.orthonormalized(), c.global_position - c.global_basis.z.normalized() * 0.6); left -= 1; if left < 0: queue_free()
func rehearse() -> void:
	var R := Rehearsal.new(); R.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(R); var had := {}
	var show_ := func(m: Mesh, k: Material, shadow := false) -> void:
		if m == null or m.get_surface_count() == 0: return
		if k == null: k = m.surface_get_material(0)
		var id := [(k as ShaderMaterial).shader if k is ShaderMaterial else k, (m as ArrayMesh).surface_get_format(0) if m is ArrayMesh else 0, (m as ArrayMesh).surface_get_primitive_type(0) if m is ArrayMesh else (-2 if m is ImmediateMesh else -1), shadow]; if had.has(id): return
		had[id] = true; var n := MeshInstance3D.new(); n.mesh = m; n.material_override = k; n.scale = Vector3.ONE * 0.0004; n.ignore_occlusion_culling = true; n.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0); R.add_child(n)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): show_.call(n.mesh, n.material_override)
	show_.call(_fire(), _m.flame); for k: String in ["ball", "quad"]: show_.call(Energy._part(k), zap(1))
	var air := ImmediateMesh.new(); air.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP) # what a blade leaves behind it (Rig._streak)
	for i in 4: air.surface_set_uv(Vector2(i >> 1, i & 1)); air.surface_add_vertex(Vector3(i >> 1, i & 1, 0))
	air.surface_end(); show_.call(air, mat(4))
	for l: Array in Crate.looks(): show_.call(l[0], l[1], true); show_.call(l[0], l[1])
	for kind: String in ["anthro", "xeno"]: for part: String in ["torso", "head"]: show_.call(Models.part(kind, "base", part), Wreck.mat(), true); show_.call(Models.part(kind, "base", part), Parts.material("emf")) # the glow that shows robots through walls
