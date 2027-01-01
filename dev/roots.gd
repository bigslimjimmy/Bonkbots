extends SceneTree
## Dev only: lets trees take root on the ledges of a ruin and their roots crawl down over it, and keeps the result in models/ruin/<what>_roots.res, in the ruin's own metres.
## T=300 tool/gs.sh 320x200 dev/roots.gd [only=needle,hollow]. Run again after dev/ruins.gd. Thicket.build() puts them where cfg.vista.roots asks for them.
## what: [how many trees, roots from each, size of a tree]
const WANT := {needle = [8, 11, 1.5], hollow = [8, 9, 1.0], comb = [9, 9, 1.1], shard_a = [7, 9, 0.8], shard_b = [7, 9, 0.8], shard_c = [7, 9, 0.8], yoke = [9, 8, 1.1], span = [8, 8, 1.1]}
var space: PhysicsDirectSpaceState3D; var rng := RandomNumberGenerator.new(); var W: Object; var H: Object
func _initialize() -> void: go.call_deferred()
func ray(p: Vector3, q: Vector3) -> Dictionary: var r := PhysicsRayQueryParameters3D.create(p, q); r.hit_back_faces = false; return space.intersect_ray(r)
func go() -> void:
	var only: PackedStringArray = []; for s in OS.get_cmdline_user_args(): if s.trim_prefix("--").begins_with("only="): only = s.get_slice("=", 1).split(",")
	W = load("res://src/thicket.gd"); H = load("res://src/homes.gd")
	for what: String in WANT:
		if only.size() and not what in only: continue
		var t0 := Time.get_ticks_msec(); rng.seed = hash(what) + 3; var mesh: Mesh = load("res://models/ruin/%s.res" % what); var bb := mesh.get_aabb(); var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = mesh.create_trimesh_shape(); body.add_child(cs); root.add_child(body); await physics_frame; await physics_frame; space = root.world_3d.direct_space_state
		var b: Variant = load("res://src/parts.gd").Builder.new(); var cfg: Array = WANT[what]; var at: Array[Vector3] = []; var size: float = cfg[2]; var tries := 0; var float_ := what.begins_with("shard"); var low := maxf(bb.position.y, 0.0 if not float_ else -1e5) + (bb.size.y * 0.10 if not float_ else 0.0)
		while at.size() < int(cfg[0]) and tries < 6000: # a ledge with room on it and an edge not far away
			tries += 1; var p := Vector3(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(lerpf(low, bb.end.y, 0.10), bb.end.y + 5.0), rng.randf_range(bb.position.z, bb.end.z)); var h := ray(p, p + Vector3.DOWN * bb.size.y * 0.35)
			if h.is_empty() or (h.normal as Vector3).y < 0.80 or (h.position as Vector3).y < lerpf(low, bb.end.y, 0.06): continue
			var g: Vector3 = h.position; if ray(g + Vector3.UP * 0.5, g + Vector3.UP * 14.0 * size).size(): continue
			if at.any(func(o: Vector3) -> bool: return o.distance_to(g) < bb.size.y * (0.10 if tries < 3000 else 0.05)): continue
			var edge := false; for i in 8: var d := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)); if ray(g + d * 9.0 * size + Vector3.UP * 3.0, g + d * 9.0 * size + Vector3.DOWN * 8.0).is_empty() and ray(g + Vector3.UP * 2.0, g + d * 9.0 * size + Vector3.UP * 2.0).is_empty(): edge = true
			if edge: at.append(g)
		for g in at: _tree(b, g, int(cfg[1]), size * rng.randf_range(0.8, 1.25), low if not float_ else bb.position.y - 60.0, float_)
		var st := SurfaceTool.new(); st.create_from(H.mesh(b), 0); st.index(); st.optimize_indices_for_cache(); ResourceSaver.save(st.commit(), "res://models/ruin/%s_roots.res" % what, ResourceSaver.FLAG_COMPRESS); print("ROOTS %s: %d trees of %d, %d tris, %d ms, box %s at %s" % [what, at.size(), cfg[0], b.v.size() / 3, Time.get_ticks_msec() - t0, bb.size.snapped(Vector3.ONE), bb.position.snapped(Vector3.ONE)]); body.free()
	quit()
func _tree(b: Variant, g: Vector3, n: int, s: float, low: float, floats: bool) -> void:
	var lean := Vector3(rng.randfn(), 0, rng.randfn()) * 1.3 * s; var fork := g + Vector3.UP * 5.0 * s + lean; W.limb(b, rng, g - Vector3.UP * 0.5, fork, 1.5 * s, 0.9 * s, 0.0, "6e6252", 5, 8)
	for i in 9:
		var a := i * 2.4 + rng.randf() * 0.4; var l := rng.randf_range(2.5, 8.0) * s; var tip := fork + Vector3(cos(a) * l, rng.randf_range(3.0, 7.5) * s - l * 0.25, sin(a) * l) + lean * 0.4; W.limb(b, rng, fork - Vector3.UP * rng.randf() * 1.5 * s, tip, 0.55 * s, 0.16 * s, l * 0.10, "6e6252")
		H.tuft(b, rng, tip, Vector3(4.4, 2.3, 4.4) * s * rng.randf_range(0.8, 1.15), fork, 14, [6, 0, 4], 0.80)
		for k in 2: var e := a + rng.randf_range(-1.1, 1.1); var h := rng.randf_range(4.0, 9.0) * s; var o := tip + Vector3(cos(e), 0, sin(e)) * rng.randf_range(1.2, 3.6) * s; H.card(b, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), o - Vector3.UP * h * 0.5), h * 0.5, h, [11, 3][k], Vector3(cos(e), 0.3, sin(e)).normalized(), Color(0.80, 0.84, 0.74, 0.6))
	for i in n: var a := (i + rng.randf() * 0.7) * TAU / n; _root(b, g + Vector3.UP * 0.9 * s, Vector3(cos(a), 0, sin(a)), rng.randf_range(0.60, 1.35) * s, low, floats, 0)
## One root: it keeps to the stone, goes down where it can, hangs where there is nothing to hold, and now and then becomes two.
func _root(b: Variant, from: Vector3, out: Vector3, r0: float, low: float, floats: bool, gen: int) -> void:
	var P := [from]; var n := Vector3.UP; var p := from; var d := out; var bend := 0.0; var long := rng.randf_range(60.0, 190.0) * (0.45 if gen else 1.0) * (0.5 if floats else 1.0); var gone := 0.0; var kids := []
	while gone < long and p.y > low - 3.0 and P.size() < 90:
		bend = bend * 0.72 + rng.randfn() * 0.34; var step := rng.randf_range(2.0, 3.2); var want := Vector3.DOWN * (1.15 if n.y < 0.75 else 0.0) + d * 0.55 + n.cross(Vector3.UP if absf(n.y) < 0.9 else out) * bend; want = (want - n * want.dot(n)).normalized(); var r := lerpf(r0, r0 * 0.25, gone / long)
		var wall := ray(p + n * 0.4, p + n * 0.4 + want * step)
		if wall.size():
			p = (wall.position as Vector3) + (wall.normal as Vector3) * r * 0.3; d = (want - (wall.normal as Vector3) * want.dot(wall.normal)).normalized(); n = wall.normal
			if d.length() < 0.5: d = Vector3.DOWN
		else:
			var q := p + want * step; var hold := ray(q + n * 1.5, q - n * 3.0)
			if hold.size(): p = (hold.position as Vector3) + (hold.normal as Vector3) * r * 0.3; n = hold.normal; d = want
			else: # over an edge: round it if the stone goes on there, else straight down
				var back := ray(q - n * 2.0, q - n * 2.0 - want * (step + 2.0))
				if back.size(): P.append(q - n * 0.3); p = (back.position as Vector3) + (back.normal as Vector3) * r * 0.3; n = back.normal; d = (Vector3.DOWN - n * Vector3.DOWN.dot(n)).normalized()
				else:
					var drop := ray(q, q + Vector3.DOWN * 26.0); var to: Vector3 = drop.position if drop.size() else q + Vector3.DOWN * rng.randf_range(8.0, 24.0); var m := int(q.distance_to(to) / 4.0) + 1
					for k in m: P.append(q.lerp(to, (k + 1.0) / (m + 1.0)) + Vector3(rng.randfn(), 0, rng.randfn()) * 0.25)
					gone += q.distance_to(to); p = to; if drop.is_empty(): P.append(p); break
					n = drop.normal; d = out
		P.append(p); gone += step
		if gen < 1 and P.size() > 6 and rng.randf() < 0.07: kids.append([p, n.cross(d) * (1.0 if rng.randf() < 0.5 else -1.0) + d, r * 0.75])
	if P.size() < 4: return
	var L := [P[0]]; for i in range(1, P.size() - 1): if i % 2 == 0 or (P[i] as Vector3).distance_to(L[-1]) > 5.0: L.append(P[i]) # seen from hundreds of metres away: every second bend will do
	L.append(P[-1]); P = L
	var R := []; for i in P.size(): R.append(maxf(lerpf(r0, r0 * 0.16, pow(i / float(P.size() - 1), 0.8)), 0.10))
	b.sweep(P, R, H.c("6e6252"), Vector2(H.BARK, 0), Transform3D.IDENTITY, 5, 1)
	for k: Array in kids: _root(b, k[0], (k[1] as Vector3).normalized(), k[2], low, floats, gen + 1)
