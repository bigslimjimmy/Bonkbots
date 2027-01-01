class_name Footing
## Where things stand: soil, sand or snow banked up along the foot of everything that comes out of the ground, a little darker where it touches.
## Drawn with the ground's own material, which goes by place and not by mesh, so there is no seam where it runs out.

const OFF := [-0.12, 0.10, 0.36, 0.70, 1.0] # how far out, of the width of the bank; the first one is inside the wall
const RISE := [1.0, 0.66, 0.26, 0.05, 0.0]
const DARK := [0.62, 0.78, 0.94, 1.0, 1.0]
const CELL := 24.0

static func under(a: Arena, p: Vector3) -> Array: # [the ground below p, which way is up there]
	if a.kind == "belt": var i := a.body_at(p); var u: Vector3 = (p - a.bodies[i].c).normalized(); return [a._surf(i, u), u]
	if a.kind == "cyl": var an := atan2(p.y, p.x); return [a._cyl(an, p.z), -Vector3(cos(an), sin(an), 0)]
	return [Vector3(p.x, a.height(p.x, p.z) if a.isles == null else a.isles.wide(p.x, p.z), p.z), Vector3.UP]

## The line in which a solid shape meets the ground, as closed rings of points.
static func rings(a: Arena, s: Shape3D, xf: Transform3D) -> Array:
	var P := PackedVector3Array(); var h := Vector3.ZERO
	if s is BoxShape3D: h = s.size * 0.5; for q in 8: P.append(xf * (h * Vector3(1 if q & 1 else -1, 1 if q & 2 else -1, 1 if q & 4 else -1)))
	elif s is CylinderShape3D or s is CapsuleShape3D: for q in 20: P.append(xf * Vector3(cos(q * TAU / 10) * s.radius, s.height * (0.5 if q < 10 else -0.5), sin(q * TAU / 10) * s.radius))
	elif s is ConvexPolygonShape3D: for q: Vector3 in s.points: P.append(xf * q)
	elif s is ConcavePolygonShape3D: return _cut(a, s, xf)
	else: return []
	var D := PackedFloat32Array(); var lo := INF; var hi := -INF
	for p in P: var g := under(a, p); var d: float = (p - (g[0] as Vector3)).dot(g[1]); D.append(d); lo = minf(lo, d); hi = maxf(hi, d)
	if lo > (0.1 if h != Vector3.ZERO else -0.03) or hi < 0.12: return [] # stands on it, or lies buried in it
	var f := Arena.frame(P[0], under(a, xf.origin)[1]); var inv := f.affine_inverse(); var F := PackedVector2Array(); var whole := {}
	for i in P.size(): for j in P.size(): if D[i] > 0.0 and D[j] <= 0.0: var w := P[i].lerp(P[j], D[i] / (D[i] - D[j])); var q := inv * w; F.append(Vector2(q.x, q.z)); whole[F[-1]] = w
	var sole := [] # the underside of a block: where the ground falls away under a corner, the bank reaches up to it
	if h != Vector3.ZERO:
		var up := f.basis.y; var ax := 0; for k in 3: if absf(xf.basis[k].normalized().dot(up)) > absf(xf.basis[ax].normalized().dot(up)): ax = k
		var n := xf.basis[ax].normalized() * signf(xf.basis[ax].dot(up)); sole = [xf.origin - n * h[ax] * xf.basis[ax].length(), n]
		if n.dot(up) < 0.75 or h[ax] < 0.25: sole = []
		if sole.size(): for i in P.size(): if D[i] > 0.0 and D[i] < 2.0 and (P[i] - xf.origin).dot(n) < 0.0: var q := inv * P[i]; F.append(Vector2(q.x, q.z)); whole[F[-1]] = P[i]
	if F.size() < 3: return []
	var H := Geometry2D.convex_hull(F); var o := PackedVector3Array(); for i in H.size() - 1: o.append(whole[H[i]])
	return [[o, minf(hi, 2.0), sole]] if o.size() > 2 else []

static func _cut(a: Arena, s: ConcavePolygonShape3D, xf: Transform3D) -> Array:
	var F := s.get_faces(); var next := {}; var at := {}; var D := {}
	for t in F.size() / 3:
		var d := [0.0, 0.0, 0.0]; var w := [xf * F[t * 3], xf * F[t * 3 + 1], xf * F[t * 3 + 2]]
		for k in 3:
			var key := Vector3i((w[k] * 50.0 as Vector3).round())
			if not D.has(key): var g := under(a, w[k]); D[key] = ((w[k] as Vector3) - (g[0] as Vector3)).dot(g[1])
			d[k] = D[key]
		if (d[0] > 0.0) == (d[1] > 0.0) and (d[1] > 0.0) == (d[2] > 0.0): continue
		var A := []; for k in 3: var j := (k + 1) % 3; if (d[k] > 0.0) != (d[j] > 0.0): A.append([(w[k] as Vector3).lerp(w[j], d[k] / (d[k] - d[j])), d[k] > 0.0])
		if A.size() != 2: continue
		var p: Vector3 = A[0][0] if A[0][1] else A[1][0]; var q: Vector3 = A[1][0] if A[0][1] else A[0][0]; var kp := Vector3i((p * 25.0).round()); var kq := Vector3i((q * 25.0).round()) # always the same way round
		if kp != kq: next[kp] = kq; at[kp] = p; at[kq] = q
	var O := []
	while next.size():
		var k: Vector3i = next.keys()[0]; var o := PackedVector3Array()
		while next.has(k): var j: Vector3i = next[k]; o.append(at[k]); next.erase(k); k = j
		if o.size() > 5: O.append([o, 2.0, []])
	return O

static func lay(a: Arena) -> void:
	var high: float = a.cfg.get("bank", 0.16); if high <= 0.0: return
	var strips := Arena.begin(a._feet.size(), _strips.bind(a, high), 2); var place := [a.get_child_count()]
	a._laid = func() -> void: _lay(a, strips.call(), place[0])

## The banks round a few of the feet: [where, which patch of ground they belong to, points, ways up, colours, whether left is right, high enough to stand on] each.
static func _strips(from: int, to: int, a: Arena, high: float) -> Array:
	var out := []; var nz := FastNoiseLite.new(); nz.seed = int(a.cfg.seed); nz.frequency = 0.22; var snow := 1.0 if float(a.cfg.get("snow", 0.0)) > 0.0 else 0.0; var n := OFF.size()
	for k_ in range(from, to):
		var e: Array = a._feet[k_]
		for ring: Array in rings(a, e[0], e[1]):
			var R: PackedVector3Array = ring[0]; if a.isles and range(R.size() * 8).any(func(q: int) -> bool: var p := R[q / 8].lerp(R[(q / 8 + 1) % R.size()], q % 8 / 8.0); return a.isles.on(p.x, p.z, -1.0) < 0): continue # it reaches out over the edge
			var c := Vector3.ZERO; var wide := 0.0; for p in R: c += p / R.size()
			for p in R: wide = maxf(wide, p.distance_to(c))
			if wide < 0.16: continue
			var up: Vector3 = under(a, c)[1]; var turn := 0.0; for i in R.size(): turn += (R[i] - c).cross(R[(i + 1) % R.size()] - c).dot(up)
			var sg := 1.0 if turn > 0.0 else -1.0; var S := [] # [where, which way is out]
			for i in R.size():
				var p := R[i]; var q := R[(i + 1) % R.size()]; var l := p.distance_to(q); if l < 0.02: continue
				var o := (q - p).cross(up).normalized() * sg; var m := maxi(1, ceili(l / 0.6))
				if S.size() and (S[-1][1] as Vector3).angle_to(o) > 0.7: S.append([p, ((S[-1][1] as Vector3) + o).normalized()])
				for k in m: S.append([p.lerp(q, k / float(m)), o])
				if m == 1 and l > 0.25 or m > 1: S.append([p.lerp(q, 1.0 - 0.02 / l), o])
			if S.size() < 3: continue
			var big := minf(1.0, 0.25 + float(ring[1]) * 0.55) * minf(1.0, 0.35 + wide * 0.4); var V := []; var C := []; var N := []; var tall := false
			for s: Array in S:
				var h: float = 0.035 + high * big * clampf(0.42 + 1.5 * nz.get_noise_3dv(s[0]), 0.0, 1.25)
				if ring[2].size(): var g0 := under(a, s[0]); var gap: float = ((ring[2][0] as Vector3) - (g0[0] as Vector3)).dot(ring[2][1]) / (g0[1] as Vector3).dot(ring[2][1]); if gap > 0.0 and gap < 2.1: h = maxf(h, gap + 0.07); tall = tall or gap > 0.2
				var w := 0.30 + minf(h * 2.6, 0.9 + h * 0.8); var rv := PackedVector3Array(); var rc := PackedColorArray()
				for j in n:
					var g := under(a, (s[0] as Vector3) + (s[1] as Vector3) * (OFF[j] * w if j else OFF[0])); var p: Vector3 = (g[0] as Vector3) + (g[1] as Vector3) * (h * RISE[j] - (0.03 if j == n - 1 else 0.0)); rv.append(p)
					var t := tone(a, g[0]); t.g *= 1.0 - (0.9 if snow > 0.0 else 0.35) * RISE[j]; t.b *= DARK[j]; t.r *= lerpf(lerpf(DARK[j], 1.0, 0.45), 1.0, snow); rc.append(t)
				V.append(rv); C.append(rc)
			var m := V.size()
			for i in m:
				var rn := PackedVector3Array()
				for j in n:
					var nn := ((V[(i + 1) % m][j] as Vector3) - (V[(i + m - 1) % m][j] as Vector3)).cross((V[i][mini(j + 1, n - 1)] as Vector3) - (V[i][maxi(j - 1, 0)] as Vector3)).normalized()
					if nn.dot(up) < 0.0: nn = -nn
					rn.append(nn if nn.dot(up) > 0.2 else up)
				N.append(rn)
			out.append([Vector3i((c / CELL).floor()) if a.kind != "belt" else Vector3i(a.body_at(c), signi(int(c.x)), signi(int(c.y))), V, N, C, sg, tall])
	return out

static func _lay(a: Arena, parts: Array, place: int) -> void:
	var firm := PackedVector3Array(); var cells := {}; var n := OFF.size(); var out: Array[Node] = []
	for part: Array in parts:
		for s: Array in part:
			var V: Array = s[1]; var N: Array = s[2]; var C: Array = s[3]; var m := V.size()
			var b: Dictionary = cells.get_or_add(s[0], {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()})
			var at: int = b.v.size(); for i in m: b.v.append_array(V[i]); b.n.append_array(N[i]); b.c.append_array(C[i])
			for i in m:
				for j in n - 1:
					var q0 := at + i * n + j; var q1 := at + ((i + 1) % m) * n + j; var T := [q0, q1, q1 + 1, q0, q1 + 1, q0 + 1]; if s[4] < 0.0: T.reverse()
					b.i.append_array(PackedInt32Array(T)); if s[5]: for t: int in T: firm.append(b.v[t])
	if firm.size(): var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(firm); a._hit(sh, Transform3D.IDENTITY) # the high ones can be stood on
	for k: Vector3i in cells:
		var b: Dictionary = cells[k]; var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_VERTEX] = b.v; r[Mesh.ARRAY_NORMAL] = b.n; r[Mesh.ARRAY_COLOR] = b.c; r[Mesh.ARRAY_INDEX] = b.i; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
		var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = a._ground_mat(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 85.0; mi.visibility_range_end_margin = 3.0
		if a.kind == "belt": mi.set_instance_shader_parameter("core", a.bodies[k.x].c)
		out.append(mi)
	a._late.append([a, place, func() -> Array[Node]: return out])

## How the ground is coloured at a point: brightness, how trodden, how open to the sky.
static func tone(a: Arena, p: Vector3) -> Color:
	if a.land == null or a.land.tone.is_empty(): var c := a._shade(p, Vector3.UP); c.b = 0.92; return c
	var L := a.land; var W := L.n + 1; var fx := clampf((p.x + L.half) / L.step, 0.0, L.n - 0.001); var fz := clampf((p.z + L.half) / L.step, 0.0, L.n - 0.001); var x := int(fx); var z := int(fz); var i := z * W + x
	return L.tone[i].lerp(L.tone[i + 1], fx - x).lerp(L.tone[i + W].lerp(L.tone[i + W + 1], fx - x), fz - z)
