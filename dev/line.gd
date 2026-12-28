extends SceneTree
## Dev only: bakes the half-built robots of the two assembly lines, models/SM_Line_<Kind>_<stage>.res, out of the parts the real ones are made of.
## 0 legs, 1 and a torso, 2 and arms, 3 and a head, 4 the whole robot holding a rifle at ease (its place is in the mesh's meta "gun").
## XDG_DATA_HOME=... godot --headless --path . --script dev/line.gd
const DROP := 1 # which level of detail of the parts counts as close up
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var L: GDScript = load("res://dev/look.gd")
	for kind: String in ["anthro", "xeno"]:
		for st in 5:
			var rig: Node3D = load("res://src/rig.gd").new(); root.add_child(rig); rig.build(L.full(kind + ":base", "works", "ff8a30")); rig.calm = 1.0; rig.live = false
			rig.hold("rifle", {}, {}); for i in 90: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
			if st < 4: ease_off(rig, kind)
			var M: Array = []; pick(rig.pelvis, M)
			for l: Array in rig.legs: for m in l: pick(m, M)
			for m in rig.hocks: pick(m, M)
			if st > 0: pick(rig.torso, M); if rig.stem: pick(rig.stem, M)
			if st > 1: for a: Array in rig.arms: pick(a[0], M); pick(a[1], M)
			if st > 1: for m in rig.pads: pick(m, M)
			if st > 2: pick(rig.head, M)
			var out := bake(M); if st == 4: out.set_meta("gun", rig.gun.global_transform)
			out.set_meta("neck", rig.head.global_transform); out.set_meta("chest", rig.torso.global_transform); out.set_meta("arms", [rig.arms[0][0].global_transform, rig.arms[1][0].global_transform])
			var f := "res://models/SM_Line_%s_%d.res" % [kind.capitalize(), st]; ResourceSaver.save(out, f, ResourceSaver.FLAG_COMPRESS)
			var t := "LINE %s %d verts %d" % [kind, st, out.surface_get_array_len(0)]; for q in RenderingServer.mesh_get_surface(out.get_rid(), 0).get("lods", []): t += "  %.2f:%d" % [q.edge_length, q.index_data.size() / 6]
			print(t, "  tris ", out.surface_get_array_index_len(0) / 3, "  ", FileAccess.get_file_as_bytes(f).size() / 1024, " kB ", out.get_aabb()); rig.free()
	quit()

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
func pick(m: MeshInstance3D, M: Array) -> void: if m and m.mesh: M.append([m.mesh, m.global_transform])

func ints(d: PackedByteArray, wide: bool) -> PackedInt32Array:
	if wide: return d.to_int32_array()
	var o := PackedInt32Array(); o.resize(d.size() / 2); for i in o.size(): o[i] = d.decode_u16(i * 2)
	return o
func bake(M: Array) -> ArrayMesh:
	var V := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var W := PackedVector2Array(); var I := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for e: Array in M:
		var a: Array = e[0].surface_get_arrays(0); var x: Transform3D = e[1]; var s := RenderingServer.mesh_get_surface(e[0].get_rid(), 0); var levels := [a[Mesh.ARRAY_INDEX]]
		for q: Dictionary in s.get("lods", []): levels.append(ints(q.index_data, int(s.vertex_count) > 65535))
		var vs: PackedVector3Array = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array); var ns: PackedVector3Array = Transform3D(x.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array); var ts: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]; var map := {}; var B := x.basis.orthonormalized()
		for k in 3:
			var ix: PackedInt32Array = levels[mini(DROP + k, levels.size() - 1)]
			for i in ix:
				if not map.has(i):
					map[i] = V.size(); V.append(vs[i]); N.append(ns[i]); var t := B * Vector3(ts[i * 4], ts[i * 4 + 1], ts[i * 4 + 2]); T.append_array([t.x, t.y, t.z, ts[i * 4 + 3]]); C.append(a[Mesh.ARRAY_COLOR][i]); U.append(a[Mesh.ARRAY_TEX_UV][i]); W.append(a[Mesh.ARRAY_TEX_UV2][i])
				I[k].append(map[i])
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = V; g[Mesh.ARRAY_NORMAL] = N; g[Mesh.ARRAY_TANGENT] = T; g[Mesh.ARRAY_COLOR] = C; g[Mesh.ARRAY_TEX_UV] = U; g[Mesh.ARRAY_TEX_UV2] = W; g[Mesh.ARRAY_INDEX] = I[0]
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g, [], {0.030: I[1], 0.085: I[2]}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); return m
