class_name Hide
## Dev only: a skin for anything given as a distance field (below zero is inside). Surface nets: one point in every cell the surface crosses.
const O := Vector3i.ZERO
const EDGES := [[Vector3i(0, 0, 0), Vector3i(1, 0, 0)], [Vector3i(0, 1, 0), Vector3i(1, 1, 0)], [Vector3i(0, 0, 1), Vector3i(1, 0, 1)], [Vector3i(0, 1, 1), Vector3i(1, 1, 1)], [Vector3i(0, 0, 0), Vector3i(0, 1, 0)], [Vector3i(1, 0, 0), Vector3i(1, 1, 0)], [Vector3i(0, 0, 1), Vector3i(0, 1, 1)], [Vector3i(1, 0, 1), Vector3i(1, 1, 1)], [Vector3i(0, 0, 0), Vector3i(0, 0, 1)], [Vector3i(1, 0, 0), Vector3i(1, 0, 1)], [Vector3i(0, 1, 0), Vector3i(0, 1, 1)], [Vector3i(1, 1, 0), Vector3i(1, 1, 1)]]

static func smin(a: float, b: float, k: float) -> float: var h := maxf(k - absf(a - b), 0.0) / k; return minf(a, b) - h * h * k * 0.25
static func smax(a: float, b: float, k: float) -> float: return -smin(-a, -b, k)
static func cone(p: Vector3, A: Vector3, B: Vector3, r0: float, r1: float, squash := Vector3.ONE) -> float: # a limb between two points
	var d := B - A; var t := clampf((p - A).dot(d) / d.length_squared(), 0.0, 1.0); return ((p - A - d * t) * squash).length() - lerpf(r0, r1, smoothstep(0.0, 1.0, t))

## Points, triangles (facing out) and normals of the surface of `f` between lo and hi, in cells of size c.
static func net(f: Callable, lo: Vector3, hi: Vector3, c: float, soft := 0.35) -> Array: # soft: how far apart, in cells, the slope is taken for the normals
	var N := Vector3i(((hi - lo) / c).ceil()) + Vector3i.ONE * 2; var S := PackedFloat32Array(); S.resize(N.x * N.y * N.z)
	for y in N.y: for z in N.z: for x in N.x: S[x + N.x * (z + N.z * y)] = f.call(lo + Vector3(x, y, z) * c)
	var id := {}; var P := PackedVector3Array(); var st := [1, N.x * N.z, N.x]
	for y in N.y - 1: for z in N.z - 1: for x in N.x - 1:
		var i := x + N.x * (z + N.z * y); var sum := Vector3.ZERO; var cnt := 0; var s0 := S[i] < 0.0; var any := false
		for q in range(1, 8): if (S[i + (q & 1) + (st[1] if q & 2 else 0) + (st[2] if q & 4 else 0)] < 0.0) != s0: any = true; break
		if not any: continue
		for e: Array in EDGES:
			var a: Vector3i = e[0]; var b: Vector3i = e[1]; var sa := S[i + a.x + a.y * st[1] + a.z * st[2]]; var sb := S[i + b.x + b.y * st[1] + b.z * st[2]]
			if (sa < 0.0) != (sb < 0.0): sum += Vector3(a).lerp(Vector3(b), sa / (sa - sb)); cnt += 1
		id[i] = P.size(); P.append(lo + (Vector3(x, y, z) + sum / cnt) * c)
	var I := PackedInt32Array()
	for y in range(1, N.y - 1): for z in range(1, N.z - 1): for x in range(1, N.x - 1):
		var i := x + N.x * (z + N.z * y); var s0 := S[i] < 0.0
		for ax in 3: # one quad for every edge the skin crosses
			var j: int = i + st[ax]
			if (S[j] < 0.0) == s0: continue
			var u: int = st[(ax + 1) % 3]; var w: int = st[(ax + 2) % 3]; var q := [id.get(i, -1), id.get(i - u, -1), id.get(i - u - w, -1), id.get(i - w, -1)]
			if q.has(-1): continue
			I.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var No := PackedVector3Array(); var e_ := c * soft
	for p in P: No.append(Vector3(f.call(p + Vector3(e_, 0, 0)) - f.call(p - Vector3(e_, 0, 0)), f.call(p + Vector3(0, e_, 0)) - f.call(p - Vector3(0, e_, 0)), f.call(p + Vector3(0, 0, e_)) - f.call(p - Vector3(0, 0, e_))).normalized())
	return [P, face(P, I, No), No]
## Winds every triangle the way its normals look.
static func face(P: PackedVector3Array, I: PackedInt32Array, No: PackedVector3Array) -> PackedInt32Array:
	for t in range(0, I.size(), 3): var a := P[I[t]]; if (P[I[t + 1]] - a).cross(P[I[t + 2]] - a).dot(No[I[t]] + No[I[t + 1]] + No[I[t + 2]]) > 0.0: var w := I[t + 1]; I[t + 1] = I[t + 2]; I[t + 2] = w
	return I
## Saves it, with lighter copies for a distance, or bare for bumping into.
static func save(path: String, s: Array, C: PackedColorArray, U: PackedVector2Array, U2: PackedVector2Array, bare := false) -> void:
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = s[0]; A[Mesh.ARRAY_INDEX] = s[1]; var out: ArrayMesh
	if not bare:
		A[Mesh.ARRAY_NORMAL] = s[2]; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A); im.generate_lods(25, 60, []); out = im.get_mesh()
	else: out = ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS); print("FORGE %s %d triangles" % [path.get_file().get_basename(), (s[1] as PackedInt32Array).size() / 3])
