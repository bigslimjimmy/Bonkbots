class_name Thicket
## What grows on the ruins and round them, and what steams between them. Scenery like everything else beyond the fence: a few MultiMeshes, no scripts of its own.
##
## cfg.vista.roots: ["needle", ...]: every ruin of that kind carries the trees and the roots that dev/roots.gd let crawl over it (models/ruin/<what>_roots.res).
## cfg.vista.grows: [{what, n, at, r, lo, hi, size, seed, on}]: n plants within r metres of `at` (r may be [from, to]) where the land lies between lo and hi; on = "water" lays them on it.
## cfg.vista.vapor: [{n, at, r, y, wide, high, seed, much}]: soft sheets of steam or mist that always face whoever looks.

const I := Transform3D.IDENTITY

static func build(a: Arena, v: Dictionary, mats: Array[ShaderMaterial], cast: Array) -> void:
	if not v.has("roots") and not v.has("grows") and not v.has("vapor"): return
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/home.gdshader"); Arena.textured(m); m.set_shader_parameter("leaves", Arena._tex("leaves")); var t: Dictionary = v.get("tones", {})
	for k: String in ["leaf_a", "leaf_b"]: if t.has(k): m.set_shader_parameter(k, Color(t[k]))
	mats.append(m); var ruins: Array = v.get("ruins", []) + Archon.around(v)
	for e: Array in ruins:
		if not e[0] in v.get("roots", []) or Vector2(e[1], e[2]).length() > float(v.get("roots_to", 700.0)): continue # further out nobody could tell
		var r: ArrayMesh = load("res://models/ruin/%s_roots.res" % e[0]); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = r; mm.instance_count = 1; mm.set_instance_transform(0, I); mm.set_instance_custom_data(0, Color(1, 1, 1, fposmod(float(e[1]) * 0.37, 1.0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.transform = Archon.place(e); _quiet(a, mi, m); cast.append([mm, mi.transform])
	var feet := ruins.map(func(e: Array) -> Array: return [Archon.place(e).affine_inverse(), (load("res://models/ruin/%s.res" % e[0]) as Mesh).get_aabb()])
	for g: Dictionary in v.get("grows", []):
		var L := spots(v, g, feet); if L.is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Homes.model(g.what); mm.instance_count = L.size(); for i in L.size(): mm.set_instance_transform(i, L[i]); mm.set_instance_custom_data(i, Color(1, 1, 1, fposmod(i * 0.618, 1.0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; _quiet(a, mi, m); if g.get("shade", true): cast.append([mm, I])
	for g: Dictionary in v.get("vapor", []):
		var s := ShaderMaterial.new(); s.shader = load("res://shaders/vapor.gdshader"); Arena.textured(s); mats.append(s); var rng := RandomNumberGenerator.new(); rng.seed = int(g.get("seed", 1)); var q := QuadMesh.new(); q.size = Vector2.ONE
		for k: String in ["tint", "under"]: if g.has(k): s.set_shader_parameter(k, Color(g[k]))
		for k: String in ["much", "under_on", "rise", "curl", "plume"]: if g.has(k): s.set_shader_parameter(k, float(g[k]))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = int(g.n)
		for i in int(g.n):
			var r: Array = g.r; var at := Vector2(g.at[0], g.at[1]) + Vector2.from_angle(rng.randf() * TAU) * sqrt(lerpf(float(r[0]) * float(r[0]), float(r[1]) * float(r[1]), rng.randf())); var k := rng.randf_range(0.7, 1.4); var w := float(g.wide) * k; var h := float(g.high) * k
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(w, h, w)), Vector3(at.x, Archon.height(v, at.x, at.y) + float(g.get("y", 0.0)) + h * 0.46, at.y))); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf_range(0.6, 1.0)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.sorting_offset = 0.0; _quiet(a, mi, s)

static func _quiet(a: Node3D, mi: GeometryInstance3D, m: Material) -> void: mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; a.add_child(mi)

## Where one kind of plant stands. Clumps: two thirds of them keep near one that is already there, because that is how a seed travels.
static func spots(v: Dictionary, g: Dictionary, feet: Array) -> Array[Transform3D]:
	var L: Array[Transform3D] = []; var rng := RandomNumberGenerator.new(); rng.seed = int(g.get("seed", 1)); var mid := Vector2(g.at[0], g.at[1]) if g.has("at") else Vector2.ZERO; var r: Array = g.r if g.r is Array else [0.0, g.r]; var S: Array = g.get("size", [0.8, 1.25]); var lo := float(g.get("lo", -1e5)); var hi := float(g.get("hi", 1e5)); var wet: bool = g.get("on", "") == "water"; var clump := float(g.get("clump", 0.0)); var steep := float(g.get("steep", 0.6)); var tries := 0
	while L.size() < int(g.n) and tries < int(g.n) * 12:
		tries += 1; var p: Vector2
		if clump > 0.0 and L.size() > 6 and rng.randf() < 0.72: var o := L[rng.randi() % L.size()].origin; p = Vector2(o.x, o.z) + Vector2(rng.randfn(), rng.randfn()) * clump
		else: p = mid + Vector2.from_angle(rng.randf() * TAU) * sqrt(lerpf(float(r[0]) * float(r[0]), float(r[1]) * float(r[1]), rng.randf()))
		if g.has("out") and p.distance_to(Vector2(g.out[0], g.out[1])) < float(g.out[2]): continue
		var y := Archon.height(v, p.x, p.y); if y < lo or y > hi: continue
		if absf(Archon.height(v, p.x + 2.0, p.y) - y) + absf(Archon.height(v, p.x, p.y + 2.0) - y) > steep * 2.0: continue
		var s := rng.randf_range(S[0], S[1]); var at := Vector3(p.x, float(v.water) + 0.04 + 0.03 * rng.randf() if wet else y - 0.1 * s, p.y); var free := true
		for f: Array in feet:
			var q: Vector3 = f[0] * at; var b: AABB = f[1]; if b.grow(-b.size.x * 0.06).has_point(Vector3(q.x, b.get_center().y, q.z)): free = false; break
		if free: L.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 0.0 if wet else rng.randfn() * 0.06), at).scaled_local(Vector3(s, s * (1.0 if wet else rng.randf_range(0.85, 1.2)), s)))
	return L

# ---------------------------------------------------------------- what stands in a swamp. Built like the trees of a village (Homes._tree), kept like them.

const BARKS := "5e5244"
## A root or a limb: thick here, thin there, and never quite straight.
static func limb(b: Parts.Builder, rng: RandomNumberGenerator, p: Vector3, q: Vector3, r0: float, r1: float, sag := 0.0, col := BARKS, n := 4, segs := 6) -> void:
	var P := []; var R := []; var l := p.distance_to(q)
	for i in n + 1: var t := i / float(n); var w := Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()) * l * 0.045 * (0.0 if i == 0 or i == n else 1.0); P.append(p.lerp(q, t) + w - Vector3.UP * sag * sin(t * PI)); R.append(lerpf(r0, r1, pow(t, 0.8)))
	b.sweep(P, R, Homes.c(col), Vector2(Homes.BARK, 0), I, segs, 2)
static func tree(b: Parts.Builder, rng: RandomNumberGenerator, what: String) -> void:
	match what:
		"stilt", "stilt2", "stilt3": # stands on its roots, which the water has washed bare
			var H := 13.0 if what == "stilt" else (17.0 if what == "stilt2" else 10.0); var lean := Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)); var knot := Vector3(0, 2.6, 0); var fork := knot + Vector3.UP * H * 0.50 + lean * 0.5
			for i in 11: var a := i * TAU / 11.0 + rng.randf() * 0.4; var l := rng.randf_range(1.9, 3.9); var d := Vector3(cos(a), 0, sin(a)); limb(b, rng, knot + Vector3.UP * rng.randf_range(-0.6, 1.3) + d * 0.3, d * l - Vector3.UP * 1.6, 0.30, 0.15, -rng.randf_range(0.5, 1.1))
			limb(b, rng, knot - Vector3.UP * 0.8, fork, 0.62, 0.40, 0.0, BARKS, 5, 8)
			for i in 7:
				var a := i * 2.4 + rng.randf() * 0.4; var l := rng.randf_range(0.20, 0.46) * H; var tip := fork + Vector3(cos(a) * l, H * rng.randf_range(0.20, 0.38) - l * 0.12, sin(a) * l) + lean * 0.3; limb(b, rng, fork - Vector3.UP * rng.randf() * 1.6, tip, 0.26, 0.08, l * 0.10)
				Homes.tuft(b, rng, tip, Vector3(2.9, 1.15, 2.9) * rng.randf_range(0.8, 1.15), fork, 11, [6, 1, 0], 0.85)
				for k in 5: var e := a + rng.randf_range(-1.4, 1.4); var at := tip + Vector3(cos(e), 0, sin(e)) * rng.randf_range(0.8, 2.5); var h := rng.randf_range(1.6, 4.8); Homes.card(b, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at - Vector3.UP * (h * 0.5 + 0.1)), h * rng.randf_range(0.20, 0.42), h, [11, 3][k % 2], Vector3(cos(e), 0.3, sin(e)).normalized(), Color(0.80, 0.84, 0.74, 0.62))
		"snag": # dead a long time and still standing
			var top := Vector3(rng.randf_range(-1, 1), 9.0, rng.randf_range(-1, 1)); for i in 7: var a := i * TAU / 7.0; var d := Vector3(cos(a), 0, sin(a)); limb(b, rng, Vector3.UP * 1.4 + d * 0.2, d * rng.randf_range(1.3, 2.4) - Vector3.UP * 1.2, 0.26, 0.10, -0.4, "6e675c")
			limb(b, rng, Vector3(0, -1, 0), top, 0.50, 0.16, 0.0, "6e675c", 6, 7)
			for i in 6:
				var t := 0.45 + i * 0.09; var p := Vector3(0, -1, 0).lerp(top, t); var a := i * 2.4; var l := 3.2 - i * 0.35; var q := p + Vector3(cos(a) * l, l * 0.5, sin(a) * l); limb(b, rng, p, q, 0.15, 0.04, -0.3, "6e675c")
				for k in 5: var h := rng.randf_range(0.9, 3.6); Homes.card(b, Transform3D(Basis(Vector3.UP, a + 1.57 + rng.randf_range(-0.8, 0.8)), p.lerp(q, 0.30 + k * 0.16) + Vector3.UP * (l * 0.03 - h * 0.49)), h * rng.randf_range(0.16, 0.34), h, [3, 11][k % 2], Vector3(cos(a), 0.4, sin(a)).normalized(), Color(0.85, 0.88, 0.80, 0.7))
		"reeds": for i in 7: var a := i * 2.4; var h := rng.randf_range(1.5, 2.7); var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.9); Homes.card(b, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), at + Vector3.UP * h * 0.48), h * 0.95, h, [13, 2, 12, 13][i % 4], Vector3(cos(a) * 0.35, 1, sin(a) * 0.35).normalized(), Color(0.86, 0.90, 0.78, 0.78))
		"fern": for i in 11: var a := i * 2.4; var d := Vector3(cos(a), 0, sin(a)); var l := rng.randf_range(1.1, 2.1); Homes.card(b, Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.RIGHT, 0.75), d * l * 0.34 + Vector3.UP * l * 0.34), l * 0.9, l, [9, 7, 9][i % 3], (d * 0.35 + Vector3.UP).normalized(), Color(0.80, 0.86, 0.72, 0.72))
		"pads": for i in 9: var a := i * 2.4; var r := 0.55 * sqrt(float(i)) * 1.5; var s := rng.randf_range(1.0, 2.2); Homes.card(b, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(cos(a) * r, i * 0.004, sin(a) * r)), s, s, [14, 4, 14][i % 3], Vector3.UP, Color(0.62, 0.72, 0.50, 0.95))
