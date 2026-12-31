extends SceneTree
## Dev only: bakes the half-built robots of the two assembly lines, models/SM_Line_<Kind>_<stage>.res, out of the parts the real ones are made of.
## 0 legs, 1 and a torso, 2 and arms, 3 and a head, 4 the whole robot holding a rifle at ease (its place is in the mesh's meta "gun"). Hanging limp from a hook: 5 a whole
## one, 6 without its head, 7 without its legs, 8 legs alone. How the parts lie is in the meta "lay", so that Dolls can put a real robot in its place when one is shot down.
## XDG_DATA_HOME=... godot --headless --path . --script dev/line.gd
const HAS := [1, 3, 7, 15, 15, 15, 7, 14, 1] # which parts are there: 1 legs, 2 torso, 4 arms, 8 head
const DROP := 1 # which level of detail of the parts counts as close up
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var L: GDScript = load("res://dev/look.gd")
	for kind: String in ["anthro", "xeno"]:
		for st in HAS.size():
			var rig: Node3D = load("res://src/rig.gd").new(); root.add_child(rig); rig.build(L.full(kind + ":base", "works", "ff8a30")); rig.calm = 1.0; rig.live = false
			rig.hold("rifle", {}, {}); for i in 90: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
			if st < 4: ease_off(rig, kind)
			elif st > 4: limp(rig, kind)
			var M: Array = []; var has: int = HAS[st]
			if has & 1:
				pick(rig.pelvis, M)
				for l: Array in rig.legs: for m in l: pick(m, M)
				for m in rig.hocks: pick(m, M)
			if has & 2: pick(rig.torso, M); if rig.stem: pick(rig.stem, M)
			if has & 4: for a: Array in rig.arms: pick(a[0], M); pick(a[1], M)
			if has & 4: for m in rig.pads: pick(m, M)
			if has & 8: pick(rig.head, M)
			var out := bake(M); out.set_meta("lay", [rig.hips.transform, rig.aim.transform] + rig.meshes.map(func(m: MeshInstance3D) -> Transform3D: return m.transform)); if st == 4: out.set_meta("gun", rig.gun.global_transform)
			out.set_meta("neck", rig.head.global_transform); out.set_meta("chest", rig.torso.global_transform); out.set_meta("arms", [rig.arms[0][0].global_transform, rig.arms[1][0].global_transform])
			var f := "res://models/SM_Line_%s_%d.res" % [kind.capitalize(), st]; ResourceSaver.save(out, f, ResourceSaver.FLAG_COMPRESS)
			var t := "LINE %s %d verts %d" % [kind, st, out.surface_get_array_len(0)]; for q in RenderingServer.mesh_get_surface(out.get_rid(), 0).get("lods", []): t += "  %.2f:%d" % [q.edge_length, q.index_data.size() / (12 if out.surface_get_array_len(0) > 65535 else 6)]
			print(t, "  tris ", out.surface_get_array_index_len(0) / 3, "  ", FileAccess.get_file_as_bytes(f).size() / 1024, " kB ", out.get_aabb()); rig.free()
		racks(kind)
	quit()

## Shelves full of parts, see Plant._rack: the shelf boards are at 0.18, 0.88 and 1.58 m.
func racks(kind: String) -> void:
	var P: Dictionary = load("res://src/models.gd").robot({kind = kind}); var r := RandomNumberGenerator.new(); r.seed = 5
	for what: String in ["heads", "limbs", "bodies"]:
		var M := []
		for s in 3:
			var y: float = [0.18, 0.88, 1.58][s]
			match what:
				"heads": for q in 7: if r.randf() < 0.86: M.append(lie(P.head, Basis(Vector3.UP, r.randf_range(-0.35, 0.35)), Vector3((q - 3) * 0.40, y, -0.10 + r.randf_range(-0.05, 0.05)), 1))
				"bodies": for q in 4: if r.randf() < 0.85: M.append(lie(P.torso, Basis(Vector3.UP, r.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3((q - 1.5) * 0.70, y, 0.0), 2))
				"limbs": for q in 11: if r.randf() < 0.88: M.append(lie(([P.arml, P.armu, P.shin if P.has("shin") else P.arml][s])[q % 2], Basis(Vector3.UP, r.randf_range(-0.08, 0.08)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3((q - 5) * 0.262, y, 0.0), 2))
		var out := bake(M.filter(func(e: Variant) -> bool: return e != null), 0.016); var f := "res://models/SM_Line_%s_%s.res" % [kind.capitalize(), what]; ResourceSaver.save(out, f, ResourceSaver.FLAG_COMPRESS)
		print("LINE rack %s %s verts %d tris %d, %d kB" % [kind, what, out.surface_get_array_len(0), out.surface_get_array_index_len(0) / 3, FileAccess.get_file_as_bytes(f).size() / 1024])
func lie(m: Mesh, b: Basis, at: Vector3, drop: int) -> Variant: # put down on its lowest point, its middle over `at`
	if m == null: return null
	var bb := Transform3D(b, Vector3.ZERO) * m.get_aabb(); return [m, Transform3D(b, at - Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)), drop]

## Nothing in its hands: arms hanging, knees straight.
func ease_off(rig: Node3D, kind: String) -> void:
	rig.hips.position = Vector3(0, rig.R.hips, 0) if kind == "anthro" else Vector3(0, rig.R.hips * 0.965, 0.06); rig.hips.basis = Basis()
	if kind == "anthro": rig.torso.basis = Basis(); rig.head.basis = Basis()
	for i in 2:
		if kind == "anthro": for m in rig.legs[i]: m.basis = Basis()
		else: rig._leg(i, Vector3((i * 2 - 1) * 0.135, rig.R.sole, -0.02), Vector3(0, 0.12, -1), Basis())
	for i in 2:
		var s := i * 2 - 1.0; var A: Basis = (rig.aim.global_transform.basis as Basis).orthonormalized().inverse()
		var up := Basis(Vector3.BACK, s * 0.16) * Basis(Vector3.RIGHT, -0.10 if kind == "anthro" else 0.16); rig.arms[i][0].basis = A * up; rig.arms[i][1].basis = Basis(Vector3.RIGHT, 0.24 if kind == "anthro" else 0.42)
		if i < rig.pads.size(): rig.pads[i].basis = Basis(Vector3.BACK, s * 0.07)
## Hung up by the shoulders: the legs hang and swing a little apart, the toes point down, the head has dropped on the chest.
func limp(rig: Node3D, kind: String) -> void:
	ease_off(rig, kind); var X := func(a: float) -> Basis: return Basis(Vector3.RIGHT, a)
	if kind == "anthro":
		rig.head.basis = Basis(Vector3.UP, 0.10) * X.call(-0.34)
		for i in 2: rig.legs[i][0].basis = Basis(Vector3.BACK, (i * 2 - 1) * 0.035) * X.call([0.13, 0.05][i]); rig.legs[i][1].basis = X.call([-0.26, -0.15][i]); rig.legs[i][2].basis = X.call(-0.42)
	else:
		rig.hips.basis = X.call(-0.10); rig.head.basis = X.call(-0.30) * rig.head.basis
		for i in 2: rig._leg(i, Vector3((i * 2 - 1) * 0.125, rig.R.sole - 0.09, [-0.02, 0.05][i]), Vector3(0, 0.12, -1), X.call(-0.75))
	for i in 2: var s := i * 2 - 1.0; var A: Basis = (rig.aim.global_transform.basis as Basis).orthonormalized().inverse(); rig.arms[i][0].basis = A * Basis(Vector3.BACK, s * 0.10) * X.call([0.10, 0.03][i]); rig.arms[i][1].basis = X.call([0.20, 0.30][i])
func pick(m: MeshInstance3D, M: Array) -> void: if m and m.mesh: M.append([m.mesh, m.global_transform])

func ints(d: PackedByteArray, wide: bool) -> PackedInt32Array:
	if wide: return d.to_int32_array()
	var o := PackedInt32Array(); o.resize(d.size() / 2); for i in o.size(): o[i] = d.decode_u16(i * 2)
	return o
func bake(M: Array, near := 0.030) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var W := PackedVector2Array(); var I := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for e: Array in M:
		var a: Array = e[0].surface_get_arrays(0); var x: Transform3D = e[1]; var s := RenderingServer.mesh_get_surface(e[0].get_rid(), 0); var levels := [a[Mesh.ARRAY_INDEX]]
		for q: Dictionary in s.get("lods", []): levels.append(ints(q.index_data, int(s.vertex_count) > 65535))
		var vs: PackedVector3Array = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); var ns: PackedVector3Array = Transform3D(x.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array); var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]; var map := {}; var B := x.basis.orthonormalized()
		for k in 3:
			var ix: PackedInt32Array = levels[mini(DROP + k + (int(e[2]) if e.size() > 2 else 0), levels.size() - 1)]
			for i in ix:
				if not map.has(i):
					map[i] = V.size(); V.append(vs[i]); N.append(ns[i]); var t := B * Vector3(ts[i * 4], ts[i * 4 + 1], ts[i * 4 + 2]); T.append_array([t.x, t.y, t.z, ts[i * 4 + 3]]); C.append(a[Mesh.ARRAY_COLOR][i]); U.append(a[Mesh.ARRAY_TEX_UV][i]); W.append(a[Mesh.ARRAY_TEX_UV2][i])
				I[k].append(map[i])
	var last: PackedInt32Array = I[2] if I[2].size() < I[1].size() else (I[1] if I[1].size() < I[0].size() else I[0]); var far := {}
	for q: Array in FAR: var ix := melt(last, float(q[0]), V, N, T, C, U, W); if ix.size() < last.size() * 0.8: far[float(q[1])] = ix; last = ix
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = V; g[Mesh.ARRAY_NORMAL] = N; g[Mesh.ARRAY_TANGENT] = T; g[Mesh.ARRAY_COLOR] = C; g[Mesh.ARRAY_TEX_UV] = U; g[Mesh.ARRAY_TEX_UV2] = W; g[Mesh.ARRAY_INDEX] = I[0]
	var lods := {}; if I[1].size() < I[0].size(): lods[near] = I[1]
	if I[2].size() < I[1].size(): lods[near * 2.8] = I[2]
	for z: float in far: if z > near * 2.9: lods[z] = far[z]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return m

## Versions for far away, where the parts' own coarsest ones are still ten thousand triangles on a robot that is fifty pixels high: everything within a cell
## becomes one point. The point is the same for all sides of a corner, so nothing gapes; every side keeps a normal of its own. [cell, detail left out], metres
const FAR := [[0.045, 0.13], [0.085, 0.24]]
func melt(ix: PackedInt32Array, cell: float, V: PackedVector3Array, N: PackedVector3Array, T: PackedFloat32Array, C: PackedColorArray, U: PackedVector2Array, W: PackedVector2Array) -> PackedInt32Array:
	var sum := {}; var many := {}; var used := {}
	for i in ix: used[i] = Vector3i((V[i] / cell).floor())
	for i: int in used: var c: Vector3i = used[i]; sum[c] = sum.get(c, Vector3.ZERO) + V[i]; many[c] = many.get(c, 0) + 1
	var made := {}; var out := PackedInt32Array(); var had := {}
	for t in range(0, ix.size(), 3):
		var A: Vector3i = used[ix[t]]; var B: Vector3i = used[ix[t + 1]]; var D: Vector3i = used[ix[t + 2]]
		if A == B or B == D or A == D: continue
		var pa: Vector3 = sum[A] / many[A]; var pb: Vector3 = sum[B] / many[B]; var pd: Vector3 = sum[D] / many[D]; var n := (pd - pa).cross(pb - pa); if n.length() < 1e-7: continue
		var side := absf(n.x) > absf(n.y) and absf(n.x) > absf(n.z); var ax := 0 if side else (1 if absf(n.y) > absf(n.z) else 2); var way := ax * 2 + int(n[ax] > 0.0)
		var l := [A, B, D]; l.sort(); var key := [l, way]; if had.has(key): continue
		had[key] = true
		for q in 3:
			var i := ix[t + q]; var id := [used[i], way]
			if not made.has(id):
				made[id] = V.size(); V.append(sum[used[i]] / many[used[i]]); N.append(n.normalized()); T.append_array(T.slice(i * 4, i * 4 + 4)); C.append(C[i]); U.append(U[i]); W.append(W[i])
			out.append(made[id])
	return out
