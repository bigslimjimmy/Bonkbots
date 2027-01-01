class_name Lull extends Node3D
## What still works in the ruins, after two million years and badly: every now and then gravity gives out round one of the places where the heavy weapons
## lie. The ground trembles for three seconds first. Then whoever jumps goes up nine metres instead of two, grenades fly flat, wreckage hangs in the air, until
## it all comes down again at once. Nothing glows: it shows in the loose stones and the dust, and in who is up there.
## When and where is worked out from the round alone, so every Deck has the same without a word about it. Where: a circle R metres wide round arena.heavy_spots.
const R := 15.0; const EDGE := 4.0             # metres; over the last EDGE of them it gets back to normal
const WARN := 3.2; const WEAK := 0.2; const BACK := 1.5 # seconds of trembling; what is left of the pull; how hard it comes back
const LAST := [7.0, 12.0]; const GAP := [22.0, 48.0]; const FIRST := [16.0, 30.0]
const PILE := 46; const SLABS := 11             # loose stones at each place, and pieces of old paving
var age := -1.0                                # seconds since the round began, set by the match and by the replay
var spots: Array = []                          # where: on the ground
var plan: Array = []                           # [when, how long, which place, how long it trembles before]
var _a: Arena; var _g: Match; var _mats: Array[ShaderMaterial] = []; var _high: Array = []; var _k := 1.0; var _at := Vector3.ZERO; var _was := -1.0; var _puff := 0.0; var _said := false; var _dust := Color.WHITE

func _init(a: Arena) -> void:
	_a = a; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var r := RandomNumberGenerator.new(); r.seed = hash(a.cfg.id); var mesh := [_stone(r, Vector3(1.0, 0.72, 0.84)), _slab(r)]
	for h: Dictionary in a.heavy_spots: if _open(h.pos): spots.append(_pile(_ground(h.pos), mesh, r)); mesh[1] = _slab(r)

## round_: anything that is the same on every Deck and different next time.
func begin(round_: int, secs: float) -> void:
	plan.clear(); age = -1.0; _was = -1.0; _k = 1.0; _said = false; if spots.is_empty(): return
	var r := RandomNumberGenerator.new(); r.seed = hash([_a.cfg.id, round_]); var t := r.randf_range(FIRST[0], FIRST[1]); var last := -1
	while t < secs - 6.0:
		var n := r.randi() % spots.size(); if n == last: n = (n + 1) % spots.size()
		var l := r.randf_range(LAST[0], LAST[1]); last = n; plan.append([t, l, n, WARN]); t += l
		if r.randf() < 0.3: l = r.randf_range(2.5, 5.0); plan.append([t + 1.1, l, n, 0.0]); t += 1.1 + l # it catches, and slips again
		t += r.randf_range(GAP[0], GAP[1])

## How much of the pull is left at p.
func k(p: Vector3) -> float: return 1.0 if _k == 1.0 else lerpf(_k, 1.0, smoothstep(R - EDGE, R, Vector2(p.x - _at.x, p.z - _at.z).length()))
## The place that is out right now, or about to be: [where, seconds until it starts, seconds until it is over]. [] if none is.
func next() -> Array:
	for e: Array in plan: if age >= e[0] - e[3] and age < e[0] + e[1]: return [spots[e[2]], e[0] - age, e[0] + e[1] - age]
	return []

static func pull(s: float, l: float) -> float: # s: seconds since it went, l: how long it lasts
	if s < 0.0 or s > l + 0.6: return 1.0
	if s > l: return BACK
	return lerpf(1.0, WEAK * (1.0 + 0.8 * maxf(0.0, sin(s * 2.3) * sin(s * 3.7))), smoothstep(0.0, 0.5, s))

func _process(dt: float) -> void:
	var now: Array = []; var turn := 0.0; _k = 1.0
	for e: Array in plan:
		if age < e[0] - e[3]: break
		now = e; if age >= e[0]: turn += minf(age - e[0], e[1])
	if now.is_empty(): return
	var s: float = age - now[0]; var l: float = now[1]; _at = spots[now[2]]; _k = pull(s, l)
	if s > l + 4.0: _was = age; return
	var m := _mats[now[2]]; var grow := smoothstep(-float(now[3]), -0.2, s) if s < 0.0 else (0.25 if s < l else 0.0)
	m.set_shader_parameter("shake", grow); m.set_shader_parameter("lift", clampf(s / 2.8, 0.0, 1.0)); m.set_shader_parameter("turn", turn)
	m.set_shader_parameter("fell", 0.5 * _a.grav * BACK * (s - l) * (s - l) if s > l else 0.0)
	if _g == null: _g = _a.get_parent() as Match
	if _g == null or _g.fx == null: return
	var back: bool = age >= now[0] + l and _was < now[0] + l and age - _was < 0.5; var gone: bool = s >= 0.0 and _was < now[0] and age - _was < 0.5; _was = age
	var c := get_viewport().get_camera_3d(); if c == null or c.global_position.distance_to(_at) > 140.0: return
	_show(dt, s, l, grow, gone, back)

func _show(dt: float, s: float, l: float, grow: float, gone: bool, back: bool) -> void:
	var cl: Cloud = _g.fx.cloud; var p := _g.player; var here := p != null and p.alive and Vector2(p.global_position.x - _at.x, p.global_position.z - _at.z).length() < R
	if s < l: Sfx.hum(7000, "stream", _at + Vector3.UP, lerpf(-22.0, -2.0, grow) if s < 0.0 else -13.0, 0.26 if s < 0.0 else 0.17)
	if s < 0.0 and here and p.pilot: p.pilot.shake(dt * 1.5 * grow)
	if gone:
		Sfx.play("gravity", _at + Vector3.UP * 2.0, 2.0, 0.42)
		if not _said and _g.state == "live": _said = true; _g.toast("GRAVITY IS OUT", "Right where you are: jump" if here else "Look for the floating stones", 2.6)
	if back: # down it all comes
		Sfx.bang("slam", _at, 4.0, 0.55); _g.fx.later(0.28, func() -> void: Sfx.bang("boom_far", _at, 0.0, 0.7)); if here and p.pilot: p.pilot.shake(0.5)
		_g.fx.later(0.34, _ring.bind(cl)); return
	_puff -= dt; if _puff > 0.0 or s > l: return
	_puff = 0.11 if s > 0.0 else lerpf(0.20, 0.05, grow); var at := _any(); var d := _dust; d.a = 0.24 if s > 0.0 else 0.12 + 0.16 * grow
	cl.puff(at + Vector3.UP * 0.1, Vector3(randfn(0, 0.25), randf_range(0.9, 2.0) if s > 0.0 else 0.5, randfn(0, 0.25)), 0.5, randf_range(1.8, 3.4), randf_range(2.8, 4.4) if s > 0.0 else 1.3, d, Cloud.SMOKE, Vector3.UP * (0.35 if s > 0.0 else 0.0), 0.5)
func _ring(cl: Cloud) -> void:
	for i in 26:
		var a := i * TAU / 26.0 + randf() * 0.2; var w := Vector3(cos(a), 0, sin(a)); var at := _top(_at + w * randf_range(3.5, 11.0)); var d := _dust; d.a = 0.34
		cl.puff(at + Vector3.UP * 0.15, w * randf_range(2.0, 4.5) + Vector3.UP * 0.7, 0.5, randf_range(2.0, 3.6), randf_range(1.1, 2.2), d, Cloud.SMOKE, Vector3.ZERO, 2.4)
func _any() -> Vector3: var a := randf() * TAU; var w := sqrt(randf()) * (R - 2.0); return _top(_at + Vector3(cos(a) * w, 0, sin(a) * w))
func _ground(p: Vector3) -> Vector3: p.y = _a.height(p.x, p.z); return p
func _top(p: Vector3) -> Vector3: p.y = maxf(_a.height(p.x, p.z), float(_a.cfg.get("water", -99.0))); return p # or the water on it

# ---------------------------------------------------------------- the stones

## A piece of cut paving: square once, with one corner gone and a bite out of the edge.
static func _slab(r: RandomNumberGenerator) -> ArrayMesh:
	var b := Parts.Builder.new(); var w := r.randf_range(0.62, 0.80); var c := r.randf_range(0.25, 0.5); var h := 0.11; var e := 0.035; var v := r.randf_range(-0.3, 0.3)
	var P := [Vector2(-1, -w), Vector2(1, -w * 0.97), Vector2(0.98, w - c), Vector2(0.98 - c * 0.35, w - c * 0.62), Vector2(1.0 - c * 1.15, w), Vector2(v + 0.16, w), Vector2(v, w - 0.13), Vector2(v - 0.20, w * 0.99), Vector2(-0.98, w)]; var n := P.size(); var g := Parts.solid("ffffff")
	for i in n:
		var p: Vector2 = P[i]; var q: Vector2 = P[(i + 1) % n]; var p1 := p * (1.0 - e); var q1 := q * (1.0 - e); var at := func(a: Vector2, y: float) -> Vector3: return Vector3(a.x, y, a.y)
		Built.quad(b, at.call(p, h - e), at.call(q, h - e), at.call(q, -h), at.call(p, -h), Vector3.ZERO, g, Vector2.ZERO); Built.quad(b, at.call(p1, h), at.call(q1, h), at.call(q, h - e), at.call(p, h - e), Vector3.ZERO, g, Vector2.ZERO)
		b.tri(Vector3(0, h, 0), at.call(p1, h), at.call(q1, h), Vector3.ZERO, Transform3D.IDENTITY, g, Vector2.ZERO); b.tri(Vector3(0, -h, 0), at.call(p, -h), at.call(q, -h), Vector3.ZERO, Transform3D.IDENTITY, g, Vector2.ZERO)
	return b.done()
static func _stone(r: RandomNumberGenerator, size: Vector3) -> ArrayMesh: var b := Parts.Builder.new(); Rock.lump(b, r, 3, size, 5); return b.done()

func _pile(at: Vector3, meshes: Array, r: RandomNumberGenerator) -> Vector3:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/lull.gdshader"); Arena.textured(m); _mats.append(m); var t: Dictionary = _a.cfg.vista.get("tones", {}) # they fell off the ruins
	m.set_shader_parameter("stone", Color(t.get("stone", "a4968a"))); m.set_shader_parameter("raw", Color(t.get("raw", t.get("stone", "8a7c74"))))
	var lie: Array = [[], []]; var slab := func() -> Color: return Color(-r.randf_range(1.6, 5.5), r.randf() * 0.5, r.randf_range(0.25, 0.6), r.randf())
	for kind: int in 2:
		var tries := 0; var want: int = PILE if kind == 0 else SLABS
		while lie[kind].size() < want and tries < 400:
			tries += 1; var a := r.randf() * TAU; var w := lerpf(4.2, R - 2.5, r.randf()); var p := _ground(at + Vector3(cos(a) * w, 0, sin(a) * w)); var big := 0.07 + 0.36 * pow(r.randf(), 2.2) if kind == 0 else r.randf_range(0.55, 1.05)
			if absf(p.y - at.y) > 3.5 or not _a._lies(Transform3D(Basis(), p)) or _inside(p, big): continue
			if kind == 1 and lie[1].any(func(e: Array) -> bool: return (e[0].origin as Vector3).distance_to(p) < 2.1): continue
			var n := Vector3(_a.height(p.x - 0.5, p.z) - _a.height(p.x + 0.5, p.z), 1.0, _a.height(p.x, p.z - 0.5) - _a.height(p.x, p.z + 0.5)).normalized() if kind == 1 else Vector3.UP
			lie[kind].append([Transform3D((Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, r.randf() * TAU)).scaled(Vector3.ONE * big), p + n * big * (0.30 if kind == 0 else -0.05)), slab.call() if kind == 1 else Color(lerpf(1.0, 8.5, pow(r.randf(), 1.4)) * (1.0 - big), r.randf(), r.randf_range(-1.1, 1.1) * (1.0 - big), r.randf())])
		var xs: Array = lie[kind]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = meshes[kind]; mm.instance_count = xs.size()
		for i in xs.size(): mm.set_instance_transform(i, Transform3D(xs[i][0].basis, xs[i][0].origin - at)); mm.set_instance_custom_data(i, xs[i][1])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.position = at; mi.custom_aabb = AABB(Vector3(-R, -4, -R), Vector3(R * 2, 15, R * 2)); mi.visibility_range_end = 150.0; mi.visibility_range_end_margin = 3.0; add_child(mi)
	_dust = (_a.surface(at + Vector3(6, 0.0, 0), Vector3.UP)[1] as Color).darkened(0.15); return at
func _open(p: Vector3) -> bool: return not _a.is_inside_tree() or _a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.UP * 16.0, 1)).is_empty() # no room to fly under a roof
func _inside(p: Vector3, big: float) -> bool: # a wall, a plinth
	if not _a.is_inside_tree(): return false
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = big + 0.15; q.shape = s; q.transform.origin = p + Vector3.UP * (big + 0.45); q.collision_mask = 1; return not _a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
