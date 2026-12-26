class_name Rock
## Loose stone and running water: boulders, broken courses of cliff, rubble, natural arches, streams and falls.
## Stone is drawn with the ground's own material, so it is cut from the same cliff. COLOR.a = 0 tells the shader it is rock.

const SIZES := [0.45, 0.75, 1.1, 1.6, 2.3]

## A lump of sandstone: planes close to square, corners knocked off, edges worn round. m is the detail, beds the number of courses.
static func lump(b: Parts.Builder, r: RandomNumberGenerator, m: int, size: Vector3, cuts: int, beds := 0.0, at := Vector3.ZERO, turn := Basis()) -> void:
	var P := []; var V := PackedVector3Array(); var N := {}; var I := PackedInt32Array(); var nz := FastNoiseLite.new(); nz.seed = r.randi() % 9999; nz.frequency = 0.55 / size.x
	for q in 6 + cuts:
		var n := Vector3.ZERO
		if q < 6: n[q / 2] = 1.0 if q % 2 else -1.0; n = (n + Vector3(r.randfn(), r.randfn() * 0.5, r.randfn()) * 0.15).normalized()
		else: n = Vector3(r.randfn(), absf(r.randfn()) * 0.8, r.randfn()).normalized()
		P.append([n, (n * size).length() * (r.randf_range(0.86, 1.0) if q < 6 else r.randf_range(0.74, 0.98))])
	for f in 6:
		for y in m + 1:
			for x in m + 1:
				var u := tan((x * 2.0 / m - 1.0) * PI / 4); var v := tan((y * 2.0 / m - 1.0) * PI / 4); var d: Vector3 = ([Vector3(1, v, -u), Vector3(-1, v, u), Vector3(u, 1, -v), Vector3(u, -1, v), Vector3(u, v, 1), Vector3(-u, v, -1)][f] as Vector3).normalized(); var s := 0.0
				for e: Array in P: var k: float = d.dot(e[0]) / float(e[1]); if k > 0.0: s += pow(k, 13.0)
				var p := d * pow(s, -1.0 / 13.0); p *= 1.0 + 0.10 * nz.get_noise_3dv(p) + 0.05 * nz.get_noise_3dv(p * 3.1)
				if beds > 0.0: var c := (p.y / size.y + 1.0) * beds * 0.5 + 0.15 * nz.get_noise_3dv(p * Vector3(1, 0, 1)); var w := 0.93 + 0.13 * sin(floorf(c) * 4.7 + P[0][1]) - 0.10 * smoothstep(0.30, 0.5, absf(c - floorf(c) - 0.5)); p.x *= w; p.z *= w
				V.append(p)
		for y in m:
			for x in m: var i := f * (m + 1) * (m + 1) + y * (m + 1) + x; I.append_array([i, i + m + 1, i + m + 2, i, i + m + 2, i + 1])
	for t in I.size() / 3:
		var a := V[I[t * 3]]; var g := (V[I[t * 3 + 2]] - a).cross(V[I[t * 3 + 1]] - a)
		for k in 3: var key := Vector3i((V[I[t * 3 + k]] * 500.0).round()); N[key] = N.get(key, Vector3.ZERO) + g
	for i in I: var p := V[i]; var n: Vector3 = (N[Vector3i((p * 500.0).round())] as Vector3).normalized(); b.v.append(at + turn * p); b.n.append(turn * n); b.c.append(Color(0.96 + 0.16 * nz.get_noise_3dv(p * 2.0), 0.0, clampf(0.62 + 0.42 * p.y / size.y, 0.3, 1.0), 0.0)); b.uv.append(Vector2.ZERO); b.uv2.append(Vector2.ZERO)

static var _shapes := {} # [mesh, {size: hull}] per design, the same for every arena
static func design(what: String, v: int) -> Array:
	var key := "%s%d" % [what, v]
	if not _shapes.has(key):
		var r := RandomNumberGenerator.new(); r.seed = hash(key); var b := Parts.Builder.new(); var h := PackedVector3Array()
		match what:
			"boulder": lump(b, r, 7, Vector3(1.0, r.randf_range(0.62, 0.95), r.randf_range(0.75, 0.95)), 6)
			"ledge": lump(b, r, 10, Vector3(2.3, r.randf_range(0.8, 1.15), r.randf_range(1.3, 1.7)), 3, 3.0)
			"rubble": for k in 9: var s := 0.07 + 0.24 * pow(r.randf(), 2.2); lump(b, r, 2, Vector3(s, s * 0.6, s * 0.8), 3, 0.0, Vector3(r.randfn() * 0.65, s * 0.22, r.randfn() * 0.65), Basis(Vector3.UP, r.randf() * TAU))
		if what != "rubble": for i in range(0, b.v.size(), 7): h.append(b.v[i])
		_shapes[key] = [b.done_lod(), h, {}]
	return _shapes[key]

static func hull(what: String, v: int, s: float) -> ConvexPolygonShape3D:
	var d := design(what, v)
	if not d[2].has(s): var h := ConvexPolygonShape3D.new(); var P := PackedVector3Array(); for p: Vector3 in d[1]: P.append(p * s); h.points = P; d[2][s] = h
	return d[2][s]

## Rocks where rocks would be: at the foot of cliffs, breaking out of the faces, along the banks and beside the tracks.
static func strew(a: Arena, much := 1.0) -> void:
	var L := a.land; var g := L.g; var W := L.W; var st := L.step; var r := a.rng; var wet: float = a.cfg.get("water", -99.0); var busy := {}; var near := ceili(4.5 / st); var piles := {}
	for t: Array in a._taken:
		var q: Vector3 = t[0]; var R: float = float(t[1]) + 0.6
		for cx in range(floori((q.x - R) / 3.0), floori((q.x + R) / 3.0) + 1): for cz in range(floori((q.z - R) / 3.0), floori((q.z + R) / 3.0) + 1): busy[Vector2i(cx, cz)] = true
	var put := func(what: String, vs: int, p: Vector3, s: float, sink: float, turn: Basis) -> void:
		var v := r.randi() % vs; var x := Transform3D(turn, p - Vector3.UP * sink * s); piles.get_or_add("%s/%d" % [what, v], []).append(x.scaled_local(Vector3.ONE * s))
		if what != "rubble":
			a._hit(hull(what, v, s), x)
			if s > 0.7: a._taken.append([p, s * (1.8 if what == "ledge" else 0.9)]); busy[Vector2i(floori(p.x / 3.0), floori(p.z / 3.0))] = true
	for z in range(near + 1, W - near - 1, 2):
		for x in range(near + 1, W - near - 1, 2):
			var i := z * W + x; var u := r.randf(); var tr := L.track[i]; var p := g[i] + Vector3(r.randf_range(-1.2, 1.2), 0, r.randf_range(-1.2, 1.2)); var yaw := Basis(Vector3.UP, r.randf() * TAU); p.y = L.at(p.x, p.z)
			if busy.has(Vector2i(floori(p.x / 3.0), floori(p.z / 3.0))): continue
			if tr > 0.02:
				if tr < 0.75 and u < 0.16 * much: put.call("rubble", 3, p, r.randf_range(0.6, 1.0), 0.0, yaw)
				continue
			var lo := p.y; var hi := p.y; var gx := (g[i + 1].y - g[i - 1].y) / (2.0 * st); var gz := (g[i + W].y - g[i - W].y) / (2.0 * st); var slope := Vector2(gx, gz).length()
			for o: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]: var y := g[i + (o.y * W + o.x) * near].y; lo = minf(lo, y); hi = maxf(hi, y)
			var tilt := Basis(Vector3.UP, atan2(-gx, -gz)) # +z looks down the slope
			var free := func(R: float) -> bool: # no track underneath
				for k in 6: if L.worn(p.x + cos(k * TAU / 6) * R, p.z + sin(k * TAU / 6) * R) > 0.05: return false
				return true
			if slope > 1.15:
				if u < 0.17 * much and free.call(4.0): put.call("ledge", 4, p, SIZES[r.randi_range(1, 3)], 0.10, tilt * Basis.from_euler(Vector3(r.randf_range(-0.10, 0.16), r.randf_range(-0.3, 0.3), r.randf_range(-0.07, 0.07))))
			elif hi - p.y > 2.4 and slope < 0.8:
				if u < 0.20 * much: var s: float = SIZES[mini(4, int(absf(r.randfn()) * 1.6))]; if free.call(s + 0.5): put.call("boulder", 5, p, s, 0.12, yaw * Basis(Vector3.RIGHT, r.randf_range(-0.5, 0.5)))
				if u < 0.55 * much: put.call("rubble", 3, p + Vector3(gx, 0, gz).limit_length(1.0) * 0.4, r.randf_range(0.8, 1.7), 0.02, yaw)
			elif p.y - lo > 2.4 and slope < 0.7:
				if u < 0.10 * much and free.call(3.0): put.call("ledge", 4, p, SIZES[r.randi_range(0, 2)], 0.45, tilt * Basis(Vector3.UP, r.randf_range(-0.4, 0.4)))
			elif absf(p.y - wet - 0.1) < 0.5:
				if u < 0.09 * much: put.call("boulder", 5, p, SIZES[r.randi_range(0, 2)], 0.2, yaw * Basis(Vector3.RIGHT, r.randf_range(-0.4, 0.4)))
				elif u < 0.28 * much: put.call("rubble", 3, p, r.randf_range(0.7, 1.5), 0.02, yaw)
			elif p.y > wet:
				if u < 0.012 * much and free.call(2.2): put.call("boulder", 5, p, SIZES[r.randi_range(0, 3)], 0.2, yaw * Basis(Vector3.RIGHT, r.randf_range(-0.4, 0.4)))
				elif u < 0.05 * much: put.call("rubble", 3, p, r.randf_range(0.6, 1.3), 0.02, yaw)
	for k: String in piles: var what := k.get_slice("/", 0); a._multi(design(what, int(k.get_slice("/", 1)))[0], a._ground_mat(), piles[k], {"rubble": 42.0, "boulder": 150.0}.get(what, 330.0), what != "rubble")

## A natural arch: [kind, x, z, bearing, scale, height of the ground].
static func arch(a: Arena, q: Array, solid := true) -> void:
	var s: float = q[4]; var f := Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), Vector3(q[1], q[5], q[2])); var rows := []; var n := 30; var C := 26; var nz := a.noise
	for i in n + 1:
		var t := i / float(n); var an := PI * (t * 1.16 - 0.08); var top := maxf(0.0, sin(an)); var foot := smoothstep(0.35, 0.0, top)
		var c := Vector3(-cos(an) * (8.4 + 1.6 * foot), 9.0 * pow(top, 0.72) - 4.0 * foot * (1.0 - top), 0.0); var out := Vector3(-cos(an) * 0.8, maxf(0.15, sin(an)), 0).normalized().lerp(Vector3(-signf(cos(an)), 0.0, 0), foot * 0.8).normalized()
		var rt := lerpf(2.0, 3.7, foot) * (1.0 + 0.16 * sin(t * 9.0 + 1.0)); var rz := lerpf(2.5, 4.3, foot) * (1.0 + 0.14 * sin(t * 7.0 + 4.0)); var row := PackedVector3Array()
		for k in C:
			var b := k * TAU / C; var cc := cos(b); var ss := sin(b); var e := pow(pow(absf(cc), 4.0) + pow(absf(ss), 4.0), -0.25); var p := c + out * cc * e * rt + Vector3(0, 0, ss * e * rz); var w := f * (p * s)
			var bed := (w.y + nz.get_noise_2d(w.x * 2.0, w.z * 2.0) * 1.5) * 0.62; var gr := 0.12 * sin(floorf(bed) * 5.1) - 0.14 * smoothstep(0.32, 0.5, absf(bed - floorf(bed) - 0.5)); var lump_ := nz.get_noise_3dv(w * 4.0) * 0.9 + nz.get_noise_3dv(w * 11.0) * 0.45
			p += (out * cc * minf(1.0, 0.3 + 0.7 * foot + (1.0 if cc > 0.0 else 0.0)) + Vector3(0, 0, ss)) * (gr * 1.5 + lump_); row.append(p * s)
		rows.append(row)
	var b := Parts.Builder.new(); b.skin(rows, Color(1, 0, 1, 0), Vector2.ZERO, f, false)
	for i in b.v.size(): b.c[i] = Color(1.0 + 0.2 * nz.get_noise_3dv(b.v[i] * 6.0), 0.0, clampf(0.75 + 0.35 * b.n[i].y, 0.35, 1.0), 0.0)
	var mi := MeshInstance3D.new(); mi.mesh = b.done_lod(); mi.material_override = a._ground_mat(); a._solid.add_child(mi)
	if not solid: return
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(b.v); a._hit(sh, Transform3D.IDENTITY)
	for e: float in [-1.0, 1.0]: a._taken.append([f * Vector3(e * 9.6 * s, 0, 0), 4.6 * s])
	a._taken.append([f.origin, 3.0])
	if float(a.cfg.get("leafy", 0.0)) < 0.5: return
	var l := []
	for k in 22: var i := 6 + (k * 7) % 19; var row: PackedVector3Array = rows[i]; var side := 1.0 if k % 2 else -1.0; var u: Vector3 = f * row[(int(C * 0.25) if side > 0.0 else int(C * 0.75))]; l.append([u, 1.8 + 4.4 * fmod(k * 0.41, 1.0), f.basis.z.normalized() * side])
	hang(a, l); for k in 3: a.perches.append(f * (rows[11 + k * 4] as PackedVector3Array)[0] - Vector3.UP * 0.5)

## A tall stack of rock left standing far out in the valley, for the view only: foot, height, thickness.
static func stack(a: Arena, foot: Vector3, H: float, R: float, seed_: float, head := 0.0) -> void: # head > 0: near enough to touch, and top-heavy
	var rows := []; var n := 46; var C := 30; var nz := a.noise; var lean := Vector3(nz.get_noise_1d(seed_ * 90.0), 0, nz.get_noise_1d(seed_ * 90.0 + 50.0)) * R
	for i in n + 1:
		var t := i / float(n); var r := R * (lerpf(1.25, 0.46, pow(t, 0.6)) if head <= 0.0 else 1.30 - 0.62 * smoothstep(0.0, 0.34, t) + head * smoothstep(0.34, 0.74, t)) * (1.0 + 0.22 * nz.get_noise_2d(t * 160.0, seed_ * 70.0)) * sqrt(maxf(0.0, 1.0 - pow(t, 14.0))); var row := PackedVector3Array()
		for k in C:
			var an := k * TAU / C; var d := Vector3(cos(an), 0, sin(an)); var e := pow(pow(absf(d.x), 3.0) + pow(absf(d.z), 3.0), -0.33); var w := foot + d * R + Vector3.UP * t * H; var bed := t * H * 0.16 + nz.get_noise_2d(w.x, w.z) * 0.8
			row.append(d * (r * e * (1.0 + 0.10 * sin(floorf(bed) * 5.1) - 0.10 * smoothstep(0.34, 0.5, absf(bed - floorf(bed) - 0.5)) + nz.get_noise_3dv(w * 3.0 + Vector3(seed_ * 40.0, 0, 0)) * 0.55 + nz.get_noise_3dv(w * 9.0) * 0.20)) + lean * t * t + Vector3.UP * t * H)
		rows.append(row)
	var b := Parts.Builder.new(); b.skin(rows, Color(1, 0, 1, 0), Vector2.ZERO, Transform3D(Basis(), foot), false)
	for i in b.v.size(): b.c[i] = Color(1.0 + 0.2 * nz.get_noise_3dv(b.v[i] * 3.0), 0.0, clampf(0.75 + 0.35 * b.n[i].y, 0.35, 1.0), 0.0)
	var mi := MeshInstance3D.new(); mi.mesh = b.done_lod(); mi.material_override = a._ground_mat(); a._solid.add_child(mi)
	if head <= 0.0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(b.v); a._hit(sh, Transform3D.IDENTITY); a._taken.append([Vector3(foot.x, a.height(foot.x, foot.z), foot.z), R * 1.35]); var l := []
	for k in 16: var an := k * 2.4; var t := 0.62 + 0.30 * fmod(k * 0.37, 1.0); var c: PackedVector3Array = rows[int(t * n)]; var q := foot + c[int(an / TAU * C) % C]; l.append([q, 2.0 + 5.0 * fmod(k * 0.61, 1.0), Vector3(cos(an), 0, sin(an))])
	hang(a, l); for k in 5: var an := k * 1.9; a.perches.append(foot + lean + Vector3(cos(an) * R * 0.34, H * 0.985 - 0.6, sin(an) * R * 0.34))

## Creepers hanging free: [where from, how long, which way out].
static func hang(a: Arena, L: Array) -> void:
	var b := Parts.Builder.new()
	for e: Array in L:
		var free: float = (e[0] as Vector3).y - a.height(e[0].x, e[0].z) - 0.5; if free < 1.4: continue # nothing hangs into the ground
		e[1] = minf(e[1], free); var w: float = 0.7 + float(e[1]) * 0.26; var out: Vector3 = e[2]
		for k in 2: Arena._cards(b, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z) + (0.35 if k else -0.35)), (e[0] as Vector3) + out * (0.15 + 0.2 * k) - Vector3.UP * (float(e[1]) - 0.4)), w, e[1], 0.62 + 0.2 * k, 0.0, 0.0, Arena.CARD.vine, (out + Vector3.UP * 0.4).normalized())
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = a._leaf_mat(true, "20300f", a.cfg.get("ivy", "e8f0d8"), 0.03, 400.0); mi.visibility_range_end = 170.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## Water running over the ground along P: calm where it is level, white where it drops. COLOR.r is how steep.
static func stream(a: Arena, P: PackedVector3Array, wide: float, mat: Material) -> void:
	var b := Parts.Builder.new(); var n := 6; var rows := []; var run := 0.0; var R := PackedFloat32Array(); var S := PackedFloat32Array(); var foam := []
	for i in P.size():
		var d := P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]; var fl := Vector3(d.x, 0, d.z).normalized(); var side := Vector3.UP.cross(fl); var steep := smoothstep(0.35, 1.3, -d.y / maxf(0.2, Vector2(d.x, d.z).length())); var row := []; run += P[i].distance_to(P[maxi(i - 1, 0)]); R.append(run); S.append(steep)
		for q in n + 1: var u := q / float(n) - 0.5; var w := P[i] + side * u * wide; var y := a.height(w.x, w.z); row.append(Vector3(w.x, lerpf(P[i].y + 0.34, maxf(P[i].y, lerpf(P[i].y, y, 0.5)) + 0.5 * (1.0 - 1.6 * absf(u)), steep), w.z) + fl * steep * 0.75 * (1.0 - 1.4 * absf(u)))
		rows.append(row)
		if i > 3 and S[i - 1] > 0.5 and steep <= 0.5: foam.append(P[i])
	for i in rows.size() - 1:
		for q in n:
			for e: Array in [[i, q], [i, q + 1], [i + 1, q + 1], [i, q], [i + 1, q + 1], [i + 1, q]]: b.v.append(rows[e[0]][e[1]]); b.n.append(Vector3.UP); b.uv.append(Vector2(e[1] / float(n), R[e[0]])); b.uv2.append(Vector2(wide, 0)); b.c.append(Color(S[e[0]], 1, 1, smoothstep(0.0, 2.0, R[e[0]]) * smoothstep(run, run - 1.5, R[e[0]])))
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 260.0; a.add_child(m)
	for p: Vector3 in foam: Wild.mist(a, p + Vector3.UP * 0.9, wide * 0.4, 6, wide * 0.8)

## Downhill from a point, straight on, until the water at the bottom.
static func drop(a: Arena, from: Vector3, into: Vector3) -> PackedVector3Array:
	var P := PackedVector3Array(); var p := from; var wet: float = a.cfg.get("water", -0.6); var low := INF
	for k in 90:
		p.y = a.height(p.x, p.z); low = minf(low, p.y); p.y = maxf(low, wet - 0.3); P.append(p); p += into * 0.75
		if p.y <= wet - 0.2 or (P.size() > 12 and P[-9].y - p.y < 0.5 and P[0].y - p.y > 6.0): break
	return P

static func water(a: Arena) -> void:
	var p := a.land.p; var mat := Wild.water_mat(1, a.cfg)
	for f: Array in p.get("falls", []): stream(a, drop(a, Vector3(f[0], 0, f[1]), Vector3(f[2], 0, f[3]).normalized()), f[4], mat)
	for q: Array in p.get("brooks", []):
		var P := a.land.line(q, 1.0); var low := INF
		for i in P.size(): low = minf(low, a.height(P[i].x, P[i].z)); P[i].y = low # water never climbs
		var end := P.size(); for i in P.size(): if P[i].y < float(a.cfg.get("water", -0.6)) - 0.3: end = i + 1; break
		stream(a, P.slice(0, end), 3.4, mat)
