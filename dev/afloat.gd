extends SceneTree
## Dev only: looks for things in an arena that touch nothing: godot --headless --path . --script dev/afloat.gd -- map=6 [gap=0.05] [min=0.12]
## shots=FILE.png (needs a window) photographs one of each kind with a red box round it. skip=word,word leaves kinds out.
## Every mesh is cut into the pieces that hang together, pieces that touch are joined up, and whatever is not joined to the ground in the end is named.
const SOLID := ["build", "ground", "turf", "mech", "wreck", "brass"]
var gap := 0.05
var least := 0.12
var N := []       # nodes: [name, transform, inverse, piece, world box, anchored]
var up_ := []     # union-find
var cells := {}

func _initialize() -> void: go.call_deferred()
func find(i: int) -> int:
	while up_[i] != i: up_[i] = up_[up_[i]]; i = up_[i]
	return i

func shader(m: Material) -> String:
	if m is ShaderMaterial and m.shader: return String(m.shader.resource_path).get_file().get_basename()
	return ""

## The separate pieces of a mesh, joined where they touch: [{tm, pts, edges, box}]
var _parts := {}
func parts(mesh: Mesh) -> Array:
	var id := mesh.get_rid(); if _parts.has(id): return _parts[id]
	var F := mesh.get_faces(); var ids := {}; var U := PackedInt32Array(); var V := PackedInt32Array(); V.resize(F.size())
	for i in F.size():
		var q := Vector3i((F[i] * 500.0).round())
		if not ids.has(q): ids[q] = U.size(); U.append(U.size())
		V[i] = ids[q]
	var root_ := func(i: int) -> int:
		while U[i] != i: U[i] = U[U[i]]; i = U[i]
		return i
	for t in F.size() / 3:
		var a: int = root_.call(V[t * 3]); for e in [1, 2]: var b: int = root_.call(V[t * 3 + e]); U[b] = a
	var groups := {}
	for t in F.size() / 3:
		var r: int = root_.call(V[t * 3]); if not groups.has(r): groups[r] = PackedVector3Array()
		groups[r].append(F[t * 3]); groups[r].append(F[t * 3 + 1]); groups[r].append(F[t * 3 + 2])
	var P := []
	for r: int in groups: P.append(piece(groups[r]))
	# join what touches inside one mesh
	var J := range(P.size()); var jr := func(i: int) -> int:
		while J[i] != i: i = J[i]
		return i
	if P.size() < 700:
		for i in P.size():
			for j in range(i + 1, P.size()):
				if not P[i].box.grow(gap).intersects(P[j].box): continue
				var a: int = jr.call(i); var b: int = jr.call(j); if a == b: continue
				if touch(P[i], Transform3D.IDENTITY, P[j]) or touch(P[j], Transform3D.IDENTITY, P[i]): J[b] = a
	var out := {}
	for i in P.size(): var a: int = jr.call(i); var had: PackedVector3Array = out.get(a, PackedVector3Array()); had.append_array(P[i].faces); out[a] = had
	var L := []; for a: int in out: L.append(piece(out[a]))
	_parts[id] = L; return L

func piece(f: PackedVector3Array) -> Dictionary:
	var box := AABB(f[0], Vector3.ZERO); for p in f: box = box.expand(p)
	var tm := TriangleMesh.new(); tm.create_from_faces(f); return {faces = f, box = box, tm = tm}

## Whether a, seen through xf, comes within a hand's breadth of b.
func touch(a: Dictionary, xf: Transform3D, b: Dictionary) -> bool:
	var F: PackedVector3Array = a.faces; var T: TriangleMesh = b.tm; var B: AABB = b.box.grow(gap); var n := F.size() / 3; var step := maxi(1, n / 1500); var s := gap / maxf(0.001, xf.basis.get_scale().x) * xf.basis.get_scale().x
	for t in range(0, n, step):
		var p := xf * F[t * 3]; var q := xf * F[t * 3 + 1]; var r := xf * F[t * 3 + 2]
		if not B.intersects(AABB(p, Vector3.ZERO).expand(q).expand(r).grow(0.001)): continue
		if not T.intersect_segment(p, q).is_empty() or not T.intersect_segment(q, r).is_empty() or not T.intersect_segment(r, p).is_empty(): return true
		if near(T, B, (p + q + r) / 3.0, s): return true
		for e: Array in [[p, q], [q, r], [r, p]]:
			var m := clampi(int((e[0] as Vector3).distance_to(e[1]) / 0.08), 1, 80)
			for i in m: if near(T, B, (e[0] as Vector3).lerp(e[1], i / float(m)), s): return true
	return false

func near(T: TriangleMesh, B: AABB, v: Vector3, s: float) -> bool:
	if B.has_point(v): for d: Vector3 in [Vector3(s, 0, 0), Vector3(0, s, 0), Vector3(0, 0, s)]: if not T.intersect_segment(v - d, v + d).is_empty(): return true
	return false

func add(name_: String, mesh: Mesh, xf: Transform3D, ground: bool) -> void:
	var k := 0
	for p: Dictionary in parts(mesh):
		var box: AABB = xf * (p.box as AABB); var i := N.size(); k += 1
		N.append(["%s#%d" % [name_, k], xf, xf.affine_inverse(), p, box, ground or box.get_longest_axis_size() > 30.0]); up_.append(i)

func go() -> void:
	var a := {map = "6"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	gap = float(a.get("gap", 0.05)); least = float(a.get("min", 0.12))
	var D: GDScript = load("res://src/defs.gd"); var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(D.MAPS[int(a.map) - 1]); await process_frame
	var names := {}; for k: String in A._cache: for part: String in ["base", "det", "lod"]: if A._cache[k].get(part): names[(A._cache[k][part] as Mesh).get_rid()] = k + ":" + part
	var t0 := Time.get_ticks_msec()
	for m: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := m as GeometryInstance3D; if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		if g is MeshInstance3D and g.mesh:
			var mat: Material = g.material_override if g.material_override else (g.get_active_material(0) if g.mesh.get_surface_count() else null); var sh := shader(mat); if not sh in SOLID: continue
			if g.mesh is PrimitiveMesh and g.mesh.get_aabb().size.y < 0.001: add("plane", g.mesh, g.global_transform, true); continue
			add(names.get(g.mesh.get_rid(), String(g.mesh.resource_path).get_file() if g.mesh.resource_path else "%s %s" % [sh, g.mesh.get_aabb().size.snappedf(0.1)]), g.mesh, g.global_transform, sh in ["ground", "turf"] and g.mesh.get_aabb().get_longest_axis_size() > 12.0)
		elif g is MultiMeshInstance3D and g.multimesh and g.multimesh.mesh:
			var sh := shader(g.material_override); if not sh in SOLID: continue
			for i in g.multimesh.instance_count: add(names.get(g.multimesh.mesh.get_rid(), "many %s %s" % [sh, g.multimesh.mesh.get_aabb().size.snappedf(0.1)]), g.multimesh.mesh, g.global_transform * g.multimesh.get_instance_transform(i), false)
	print("AFLOAT map %s %s: %d pieces, %d ms" % [a.map, A.cfg.id, N.size(), Time.get_ticks_msec() - t0])
	var land: bool = A.kind == "terrain"; var S := 6.0; var big := []
	for i in N.size():
		var b: AABB = N[i][4]
		if N[i][5]: big.append(i); continue
		var lo := Vector3i((b.position / S).floor()); var hi := Vector3i((b.end / S).floor())
		for x in range(lo.x, hi.x + 1): for y in range(lo.y, hi.y + 1): for z in range(lo.z, hi.z + 1): cells.get_or_add(Vector3i(x, y, z), []).append(i)
	var G := N.size(); up_.append(G); for i: int in big: up_[find(i)] = G
	for i in N.size(): # what stands in the ground of a landscape
		if N[i][5]: continue
		var b: AABB = N[i][4]
		if land:
			for q in 9: var x := lerpf(b.position.x, b.end.x, (q % 3) * 0.5); var z := lerpf(b.position.z, b.end.z, (q / 3) * 0.5); if b.position.y < A.height(x, z) + gap: up_[find(i)] = find(G); break
	var tests := 0
	for c: Vector3i in cells:
		var L: Array = cells[c]
		for x in L.size():
			for y in range(x + 1, L.size()):
				var i: int = L[x]; var j: int = L[y]; if find(i) == find(j) or not (N[i][4] as AABB).grow(gap).intersects(N[j][4]): continue
				tests += 1; if touch(N[i][3], N[j][2] * N[i][1], N[j][3]) or touch(N[j][3], N[i][2] * N[j][1], N[i][3]): up_[find(j)] = find(i)
	for i: int in range(N.size()): # and the few big ones against everything
		if N[i][5] or find(i) == find(G): continue
		for j: int in big: if (N[i][4] as AABB).grow(gap).intersects(N[j][4]) and (touch(N[i][3], N[j][2] * N[i][1], N[j][3]) or touch(N[j][3], N[i][2] * N[j][1], N[i][3])): up_[find(i)] = find(G); break
	var whole := {} # whatever hangs together over a dozen metres is a place of its own, not a loose thing
	for i in N.size(): var r := find(i); whole[r] = (whole[r] as AABB).merge(N[i][4]) if whole.has(r) else N[i][4]
	for r: int in whole: if r != find(G) and (whole[r] as AABB).get_longest_axis_size() > float(a.get("place", 12.0)): up_[r] = find(G)
	var loose := {}; var seen := 0
	for i in N.size():
		if find(i) == find(G) or (N[i][4] as AABB).get_longest_axis_size() < least: continue
		seen += 1; var k: String = N[i][0]; loose.get_or_add(k, [0, (N[i][4] as AABB).get_center().snappedf(0.1), (N[i][4] as AABB).size.snappedf(0.01)])
		loose[k][0] += 1
	var K := loose.keys(); K.sort_custom(func(p, q): return (loose[p][2] as Vector3).length() > (loose[q][2] as Vector3).length())
	print("AFLOAT %s: %d loose pieces of %d kinds (%d tests, %d s)" % [A.cfg.id, seen, K.size(), tests, (Time.get_ticks_msec() - t0) / 1000])
	for k: String in K: print("AFLOAT   %4d x %-46s size %s  at %s" % [loose[k][0], k, loose[k][2], loose[k][1]])
	if a.has("shots"): await shoot(A, K, loose, a)
	quit()

func shoot(A: Node3D, K: Array, loose: Dictionary, a: Dictionary) -> void:
	var skip := str(a.get("skip", "~~~")).split(","); K = K.filter(func(k: String) -> bool: return not Array(skip).any(func(s: String) -> bool: return k.contains(s))).slice(int(a.get("from", 0)), int(a.get("from", 0)) + int(a.get("n", 32)))
	for l: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): l.visible = false
	var cam := Camera3D.new(); cam.far = 1600.0; cam.fov = 50.0; root.add_child(cam); cam.make_current(); var im := ImmediateMesh.new(); var mi := MeshInstance3D.new(); mi.mesh = im; var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color.RED; mi.material_override = mat; root.add_child(mi)
	var o := Image.create(1600, 250 * int(ceilf(K.size() / 4.0)), false, Image.FORMAT_RGB8); var sp := A.get_world_3d().direct_space_state; await physics_frame; await physics_frame
	for i in K.size():
		var b := AABB(loose[K[i]][1] - loose[K[i]][2] * 0.5, loose[K[i]][2]); var c := b.get_center(); var R := maxf(1.6, b.size.length() * 1.35); var best := Vector3(1, 0.4, 1); var far := -1.0
		for q in 16:
			var an := q * TAU / 8 + 0.3; var d := Vector3(cos(an), [0.12, 0.55][q / 8], sin(an)).normalized(); var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(c + d * R, c + d * 0.5 * b.size.length() * 0.8)); var free_ := R if hit.is_empty() else c.distance_to(hit.position) * 0.2
			if free_ > far + 0.01: far = free_; best = d
		cam.look_at_from_position(c + best * R, c, Vector3.UP); im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_LINES)
		for e in 12: var ax := e / 4; var u := Vector3(e % 2, (e / 2) % 2, 0); var p: Vector3 = [Vector3(0, u.x, u.y), Vector3(u.x, 0, u.y), Vector3(u.x, u.y, 0)][ax]; var q := p; q[ax] = 1.0; im.surface_add_vertex(b.position + p * b.size); im.surface_add_vertex(b.position + q * b.size)
		im.surface_end(); for k in 6: await process_frame
		await RenderingServer.frame_post_draw; var g := root.get_texture().get_image(); g.convert(Image.FORMAT_RGB8); g.resize(400, 250, Image.INTERPOLATE_LANCZOS); o.blit_rect(g, Rect2i(0, 0, 400, 250), Vector2i(i % 4 * 400, i / 4 * 250)); print("AFLOAT shot %d: %s" % [i, K[i]])
	o.save_png(a.shots)
