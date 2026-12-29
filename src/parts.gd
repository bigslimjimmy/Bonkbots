class_name Parts
## Builds pickups, shells, props and buildings from code. One vertex-coloured material:
## colour alpha is glow, UV is (metal, roughness), UV2 is size in metres for panel lines.

const ARMOR := Vector2(0.25, 0.42)
const METAL := Vector2(0.55, 0.38)
const GLOW := Vector2(0.0, 0.6)

class Builder:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func tri(a: Vector3, b: Vector3, d: Vector3, mid: Vector3, xf: Transform3D, col: Color, m: Vector2) -> void:
		var nn := (b - a).cross(d - a)
		if nn.length_squared() < 1e-12: return
		nn = nn.normalized()
		if nn.dot((a + b + d) / 3.0 - mid) < 0.0: nn = -nn
		else:
			var t := b; b = d; d = t
		var wn := (xf.basis * nn).normalized()
		var an := nn.abs()
		for p: Vector3 in [a, b, d]:
			v.append(xf * p); n.append(wn); c.append(col); uv.append(m)
			uv2.append(Vector2(p.z, p.y) if an.x > an.y and an.x > an.z else (Vector2(p.x, p.z) if an.y > an.z else Vector2(p.x, p.y)))

	## Sections are [y, half width, half depth, corner cut, offset x, offset z].
	func loft(secs: Array, col: Color, m := ARMOR, xf := Transform3D.IDENTITY) -> void:
		if soft: _round(secs, col, m, xf); return
		var rings: Array = []
		var mid := Vector3.ZERO
		for s: Array in secs:
			var w: float = s[1]; var d: float = s[2]
			var k: float = minf(s[3] if s.size() > 3 else minf(w, d) * 0.3, minf(w, d) * 0.98)
			var o := Vector3(s[4] if s.size() > 4 else 0.0, s[0], s[5] if s.size() > 5 else 0.0)
			mid += o / secs.size()
			var r := PackedVector3Array()
			for p: Vector2 in [Vector2(w - k, d), Vector2(w, d - k), Vector2(w, k - d), Vector2(w - k, -d), Vector2(k - w, -d), Vector2(-w, k - d), Vector2(-w, d - k), Vector2(k - w, d)]:
				r.append(o + Vector3(p.x, 0, p.y))
			rings.append(r)
		for i in rings.size() - 1:
			var c0 := Vector3(0, 0, 0)
			for q in 8: c0 += (rings[i][q] + rings[i + 1][q]) / 16.0
			for q in 8:
				var e := (q + 1) % 8
				tri(rings[i][q], rings[i][e], rings[i + 1][e], c0, xf, col, m)
				tri(rings[i][q], rings[i + 1][e], rings[i + 1][q], c0, xf, col, m)
		for q in range(1, 7):
			tri(rings[0][0], rings[0][q], rings[0][q + 1], mid, xf, col, m)
			tri(rings[-1][0], rings[-1][q], rings[-1][q + 1], mid, xf, col, m)

	func box(at: Vector3, size: Vector3, col: Color, m := ARMOR, bevel := -1.0, rot := Vector3.ZERO) -> void:
		var h := size * 0.5
		var b := bevel if bevel >= 0.0 else minf(h.x, minf(h.y, h.z)) * 0.3
		var xf := Transform3D(Basis.from_euler(rot), at)
		if b < 0.001: loft([[-h.y, h.x, h.z, 0.0], [h.y, h.x, h.z, 0.0]], col, m, xf)
		else: loft([[-h.y, h.x - b, h.z - b, b], [-h.y + b, h.x, h.z, b], [h.y - b, h.x, h.z, b], [h.y, h.x - b, h.z - b, b]], col, m, xf)

	## Tube along local Z.
	func tube(at: Vector3, r: float, length: float, col: Color, m := METAL, r2 := -1.0) -> void:
		if r2 < 0.0: r2 = r
		lathe([[-length / 2, 0.0], [-length / 2, r2], [length / 2, r], [length / 2, 0.0]], 14, col, m, Transform3D(Basis(Vector3.RIGHT, PI / 2), at))

	var soft := false   # lofts become rounded and smooth-shaded
	var fine_ := 3      # smooth subdivisions between loft sections

	static func _cat(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
		return 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)

	## Smooth-shaded skin over rows of points. Every row is a closed ring.
	func skin(rows: Array, col: Color, m: Vector2, xf := Transform3D.IDENTITY, caps := true, inward := false) -> void:
		var R := rows.size(); var C: int = rows[0].size(); var P := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedVector2Array(); var mids := []
		for r in R:
			var c := Vector3.ZERO
			for q: Vector3 in rows[r]: c += q / C
			mids.append(c)
		var along := 0.0; var out := 0.0
		for r in R:
			if r: along += rows[r][0].distance_to(rows[r - 1][0])
			var around := 0.0
			for q in C + 1:
				var i := q % C; var p: Vector3 = rows[r][i]
				if q: around += p.distance_to(rows[r][(i + C - 1) % C])
				var a: Vector3 = rows[r][(i + 1) % C] - rows[r][(i + C - 1) % C]; var b: Vector3 = rows[mini(r + 1, R - 1)][i] - rows[maxi(r - 1, 0)][i]
				var nn := a.cross(b)
				if nn.length_squared() < 1e-14: nn = p - mids[r]
				out += nn.dot(p - mids[r]); P.append(xf * p); N.append((xf.basis * nn).normalized()); T.append(Vector2(around, along))
		if (out < 0.0) != inward: # one answer for the whole surface: a nearly flat top may lean inwards and still be an outside
			for i in N.size(): N[i] = -N[i]
		for r in R - 1:
			for q in C:
				var i := r * (C + 1) + q; _face(P, N, T, i, i + 1, i + C + 2, col, m); _face(P, N, T, i, i + C + 2, i + C + 1, col, m)
		if caps:
			var mid: Vector3 = (mids[0] + mids[-1]) * 0.5
			for e: int in [0, R - 1]:
				for q in range(1, C - 1): tri(rows[e][0], rows[e][q], rows[e][q + 1], mid, xf, col, m)

	func _face(P: PackedVector3Array, N: PackedVector3Array, T: PackedVector2Array, a: int, b_: int, d: int, col: Color, m: Vector2) -> void:
		var g := (P[b_] - P[a]).cross(P[d] - P[a])
		if g.length_squared() < 1e-14: return
		if g.dot(N[a] + N[b_] + N[d]) > 0.0: var t := b_; b_ = d; d = t
		for i: int in [a, b_, d]: v.append(P[i]); n.append(N[i]); c.append(col); uv.append(m); uv2.append(T[i])

	func _round(secs: Array, col: Color, m: Vector2, xf: Transform3D) -> void:
		var rings := []
		for s: Array in secs:
			var w: float = s[1]; var d: float = s[2]; var k: float = minf(s[3] if s.size() > 3 else minf(w, d) * 0.3, minf(w, d) * 0.98); k = minf(k * 1.5, minf(w, d) * 0.98)
			var o := Vector3(s[4] if s.size() > 4 else 0.0, s[0], s[5] if s.size() > 5 else 0.0); var ring := PackedVector3Array()
			for cn: Array in [[1, 1, 0], [1, -1, 1], [-1, -1, 0], [-1, 1, 1]]:
				var a := Vector2((w - k) * cn[0], d * cn[1]); var b := Vector2(w * cn[0], (d - k) * cn[1]); var ct := Vector2(w * cn[0], d * cn[1])
				if cn[2]: var t := a; a = b; b = t
				for q in 5: var t := q / 4.0; var p := a.lerp(ct, t).lerp(ct.lerp(b, t), t); ring.append(o + Vector3(p.x, 0, p.y))
			rings.append(ring)
		var rows := []; var L := rings.size()
		for i in L - 1:
			for u in fine_:
				var row := PackedVector3Array(); var t := u / float(fine_)
				for q in 20: row.append(_cat(rings[maxi(i - 1, 0)][q], rings[i][q], rings[i + 1][q], rings[mini(i + 2, L - 1)][q], t))
				rows.append(row)
		rows.append(rings[-1]); skin(rows, col, m, xf)

	## Turned shape: profile is [[y, radius], ...]. Going up it shows its outside, going down its inside, so list a bowl from the foot to the rim and back down into it.
	func lathe(profile: Array, segs: int, col: Color, m := METAL, xf := Transform3D.IDENTITY) -> void:
		for i in profile.size() - 1: # each step gets its own hard edge
			var rows := []
			for k in 2:
				var row := PackedVector3Array()
				for q in segs: var a := q * TAU / segs; row.append(Vector3(cos(a) * profile[i + k][1], profile[i + k][0], sin(a) * profile[i + k][1]))
				rows.append(row)
			if absf(profile[i][0] - profile[i + 1][0]) < 0.0005:
				var up := signf(profile[i][1] - profile[i + 1][1]) * (1.0 if profile[i][0] >= 0.0 or true else -1.0); var ref := Vector3(0, profile[i][0] - up * 9.0, 0)
				for q in segs: var e := (q + 1) % segs; tri(rows[0][q], rows[0][e], rows[1][e], ref, xf, col, m); tri(rows[0][q], rows[1][e], rows[1][q], ref, xf, col, m)
			else: skin(rows, col, m, xf, false, profile[i + 1][0] < profile[i][0])

	## Round tube along a smooth curve. radii may be one number or one per point.
	func sweep(pts: Array, radii: Variant, col: Color, m := METAL, xf := Transform3D.IDENTITY, segs := 8, sub := 4, flat := 1.0) -> void:
		var rows := []; var L := pts.size(); var side := Vector3.ZERO
		for i in L - 1:
			for u in sub + (1 if i == L - 2 else 0):
				var t := u / float(sub); var a: Vector3 = pts[maxi(i - 1, 0)]; var e: Vector3 = pts[mini(i + 2, L - 1)]
				var p := _cat(a, pts[i], pts[i + 1], e, t); var dir := (_cat(a, pts[i], pts[i + 1], e, minf(t + 0.05, 1.0)) - _cat(a, pts[i], pts[i + 1], e, maxf(t - 0.05, 0.0))).normalized()
				if side == Vector3.ZERO: side = dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
				side = (side - dir * side.dot(dir)).normalized(); var o := dir.cross(side); var r: float = lerpf(radii[i], radii[i + 1], t) if radii is Array else radii; var row := PackedVector3Array()
				for q in segs: var an := q * TAU / segs; row.append(p + side * cos(an) * r + o * sin(an) * r * flat)
				rows.append(row)
		skin(rows, col, m, xf)

	## Raised plate on the local z = 0 plane, facing +z. Its rim starts a little below that plane, so it stays shut where it hangs over a chamfered edge.
	func plate(cx: float, cy: float, w: float, h_: float, t: float, bev: float, col: Color, m: Vector2, xf: Transform3D) -> void:
		var o := [Vector3(cx - w / 2, cy - h_ / 2, 0), Vector3(cx + w / 2, cy - h_ / 2, 0), Vector3(cx + w / 2, cy + h_ / 2, 0), Vector3(cx - w / 2, cy + h_ / 2, 0)]; var i_ := []; bev = minf(bev, minf(w, h_) * 0.4)
		for q in 4: i_.append(o[q] + Vector3(bev if q in [0, 3] else -bev, bev if q < 2 else -bev, t))
		if t > 0.0:
			for q in 4: o[q].z = -0.06
		var mid := Vector3(cx, cy, -1.0); var i0 := v.size()
		tri(i_[0], i_[1], i_[2], mid, xf, col, m); tri(i_[0], i_[2], i_[3], mid, xf, col, m)
		for q in 4: var e := (q + 1) % 4; tri(o[q], o[e], i_[e], mid, xf, col, m); tri(o[q], i_[e], i_[q], mid, xf, col, m)
		fine(i0, xf.basis.z.normalized(), bev + maxf(t, 0.0) * 0.4)

	func bolt(at: Vector3, r: float, col: Color, m: Vector2, xf: Transform3D) -> void: # hex head, facing +z
		var a := PackedVector3Array(); var b := PackedVector3Array(); var i0 := v.size()
		for q in 6: var an := q * TAU / 6; var p := Vector3(cos(an), sin(an), 0) * r; a.append(at + p); b.append(at + p * 0.8 + Vector3(0, 0, r * 0.6))
		var mid := at - Vector3(0, 0, r)
		for q in 6: var e := (q + 1) % 6; tri(a[q], a[e], b[e], mid, xf, col, m); tri(a[q], b[e], b[q], mid, xf, col, m)
		for q in range(1, 5): tri(b[0], b[q], b[q + 1], mid, xf, col, m)
		fine(i0, xf.basis.z.normalized(), r * 0.6)

	## A bevel finer than a pixel turns into a row of sparkling dots. So thin ones carry the direction of the face beside them, and their width in the fraction of UV.x: build.gdshader draws them as bevels close up and as part of the face from further off.
	func fine(i0: int, face: Vector3, w: float) -> void:
		var f := clampf(w * 3.5, 0.02, 0.45)
		for q in range(i0, v.size()):
			if n[q].dot(face) < 0.999: n[q] = face; uv[q].x += f
	func fine_box(i0: int, basis: Basis, s: Vector3, w: float) -> void:
		var X := [basis.x.normalized(), basis.y.normalized(), basis.z.normalized()]; var f := clampf(w * 3.5, 0.02, 0.45)
		for q in range(i0, v.size()):
			var best := -1; var many := 0
			for e in 3:
				if absf(n[q].dot(X[e])) > 0.15:
					many += 1
					if best < 0 or s[e] < s[best]: best = e
			if many < 2: continue
			uv[q].x += f; var square := false # two posts in one corner share their bevel: there the shader decides, the same way for both
			for e in 3: square = square or (e != best and absf(n[q].dot(X[e])) > 0.15 and s[e] < s[best] * 1.25)
			if not square: n[q] = X[best] * signf(n[q].dot(X[best]))

	## Same mesh with automatic simpler versions for when it is small on screen.
	func done_lod() -> ArrayMesh:
		var st := SurfaceTool.new(); st.create_from(done(), 0); st.index(); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); im.generate_lods(50.0, 25.0, []); return im.get_mesh()

	## Same mesh with a plain hand-made version for far away. `size` is how much detail that one leaves out, in metres: about distance / 530 is where it takes over.
	func done_far(far: Builder, size: float) -> ArrayMesh:
		var n0 := v.size(); var a := []; a.resize(Mesh.ARRAY_MAX); var near_i := PackedInt32Array(range(n0)); var far_i := PackedInt32Array(range(n0, n0 + far.v.size()))
		a[Mesh.ARRAY_VERTEX] = v + far.v; a[Mesh.ARRAY_NORMAL] = n + far.n; a[Mesh.ARRAY_COLOR] = c + far.c; a[Mesh.ARRAY_TEX_UV] = uv + far.uv; a[Mesh.ARRAY_TEX_UV2] = uv2 + far.uv2; a[Mesh.ARRAY_INDEX] = near_i
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {size: far_i}); return mesh

	func done() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return mesh

static var _mats := {}
## Bone the size of something held in two hands: fine in the grain, with few cracks.
const BONE := {size = 2.4, along = Vector3.BACK, stain = Vector3(0.57, 0.425, 0.365), cracks = 0.22}
static func material(which := "body") -> ShaderMaterial:
	if not _mats.has(which):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % which.get_slice("_", 0))
		if which in ["body", "mech", "mechview"] or which.begins_with("bone"): Arena.textured(m)
		if which.begins_with("mech") or which.begins_with("bone"): m.set_shader_parameter("stencil", load("res://tex/stencil.res"))
		if which.begins_with("bone"): for k: String in BONE: m.set_shader_parameter(k, BONE[k])
		if which == "bone_view": m.set_shader_parameter("view", true)
		if which == "bone_pod": m.set_shader_parameter("size", 1.0); m.set_shader_parameter("along", Vector3.UP); m.set_shader_parameter("stain", Vector3(0.62, 0.465, 0.295)); m.set_shader_parameter("cracks", 0.80)
		_mats[which] = m
	return _mats[which]

static func glow(hex_or_col: Variant, e := 1.0) -> Color:
	var c: Color = Color(hex_or_col).srgb_to_linear()
	c.a = e
	return c

static func solid(hex: Variant) -> Color:
	var c: Color = Color(hex).srgb_to_linear()
	c.a = 0.0
	return c
