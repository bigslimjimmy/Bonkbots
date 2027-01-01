class_name Isles
## Pieces of a garden that hang in the open air, near enough to each other to jump across, to cross on a bridge or to be thrown over.
## Underneath there is nothing: whoever falls past the last of them is out.

## isles: [x, y, z, radius, how hilly, what is left of the soil: 1 green, 0 bare rock]. bridges: [from, to, kind]. pads: [from, to].
## put: [isle, structure, metres right, metres on, bearing]. falls: [isle, bearing]: water running over the edge.
const PLANS := {
	"cloudbreak": {
		isles = [[0, 0, 0, 18.5, 1.0, 1], [2, 2.4, -38, 13.0, 1.0, 1], [40, -1.6, -7, 13.5, 1.0, 1], [-5, 1.6, 39.5, 14.0, 1.2, 1], [-41, 3.2, 5, 13.0, 1.0, 1],
			[31, 6.6, -38, 9.0, 0.6, 1], [32, 0.6, 28.5, 10.5, 0.8, 1], [-35, -2.2, 34, 10.0, 0.8, 1], [-30, 7.6, -31, 10.0, 0.6, 1],
			[17.3, 0.4, -16.8, 6.6, 0.3, 1], [-19.5, 1.0, 21.0, 5.6, 0.3, 1], [17.0, 0.4, 20.0, 5.0, 0.3, 1], [-20.5, 0.8, -14.5, 5.6, 0.3, 1], [16.6, 4.2, -39.0, 3.6, 0.2, 0], [37.5, -0.6, 11.8, 4.0, 0.2, 0], [-42.0, 0.6, 21.5, 3.8, 0.2, 0], [13.5, 1.2, 36.0, 4.6, 0.2, 1], [-15.0, 5.4, -36.0, 3.8, 0.2, 0]],
		bridges = [[0, 1, "rope"], [0, 2, "truss"], [0, 3, "rope"], [0, 4, "truss"]],
		pads = [[1, 5], [2, 5], [2, 6], [3, 7], [4, 8], [1, 8], [6, 3], [7, 4], [5, 0], [8, 0]],
		put = [[0, "podium", 0, 0, 0.5], [0, "arch", 0, -9.0, 0.0], [0, "cover", 9.5, 5.5, 0.9], [0, "cover", -9.5, 4.0, -0.8], [1, "ruin", 0, 1.5, 0.3], [2, "flare_24", 2.0, 0, 1.2], [3, "alley", 0, 2.0, 1.57], [4, "ruin", -1.0, 0, 1.7], [5, "podium", 0, 0, 0.2], [6, "cover", 1.0, 1.0, 0.6], [7, "arch", 0, 0, 0.8], [8, "cover", -1.5, 0.5, 0.2], [6, "cover", -5.0, -3.0, 2.1]],
		falls = [[0, 2.3], [3, 1.4], [8, 3.6], [5, 0.2]]},
}
const N := 256
var a: Arena; var p: Dictionary; var L: Array[Dictionary] = []
var nz := FastNoiseLite.new()

func _init(arena: Arena) -> void:
	a = arena; p = (PLANS[a.cfg.plan] as Dictionary).duplicate(true); nz.seed = int(a.cfg.seed); nz.frequency = 0.012; nz.fractal_octaves = 3
	for q: Array in p.isles:
		var k := L.size(); var o := Vector3(k * 61.0 + 13.0, k * 23.0, k * 47.0); var R := float(q[3]); var E := PackedFloat32Array(); var most := 0.0
		for i in N: var d := Vector3(cos(i * TAU / N), 0, sin(i * TAU / N)); E.append(R * clampf(0.95 + 0.70 * nz.get_noise_3dv(d * 30.0 + o) + 0.22 * nz.get_noise_3dv(d * 105.0 + o), 0.74, 1.10)); most = maxf(most, E[i])
		L.append({c = Vector3(q[0], q[1], q[2]), R = R, hill = float(q[4]), green = float(q[5]), o = o, E = E, most = most, C = clampi(int(R * 7.5), 40, 132), T = clampi(int(R * 1.3), 8, 22), H = PackedFloat32Array()})
		for i in int(L[k].T) + 1: for u in int(L[k].C): var an: float = u * TAU / int(L[k].C); var t := ring(k, i); var e := edge(k, an) * t; L[k].H.append(_top(k, cos(an) * e, sin(an) * e, t))

# ---------------------------------------------------------------- the shape of the land

func edge(k: int, an: float) -> float:
	var f := fposmod(an / TAU, 1.0) * N; var i := int(f) % N; return lerpf(L[k].E[i], L[k].E[(i + 1) % N], f - floorf(f))
## Height of isle k at a place on it, however far out.
func _top(k: int, x: float, z: float, t: float) -> float:
	var I := L[k]; var q := Vector3(x, 0, z); var o: Vector3 = I.o; var hill: float = I.hill
	return float(I.c.y) + hill * (1.9 * nz.get_noise_3dv(q * 3.4 + o) + 0.35 * nz.get_noise_3dv(q * 15.0 - o)) * (1.0 - 0.55 * t * t) + 0.10 * nz.get_noise_3dv(q * 40.0) - 0.22 * smoothstep(0.93, 1.0, t)
## How far out ring i of the surface lies, counted from the rim inwards.
func ring(k: int, i: int) -> float: return 1.0 - pow(i / float(L[k].T), 1.25)
## The same height on the flat faces that are really there to be stood on: between two rings and two spokes, in two triangles.
func _lay(k: int, x: float, z: float, t: float) -> float:
	var I := L[k]; var C: int = I.C; var H: PackedFloat32Array = I.H; var f := fposmod(atan2(z, x) / TAU, 1.0) * C; var q := int(f) % C; var w := (q + 1) % C; var u := f - floorf(f)
	var i := clampi(int(int(I.T) * pow(maxf(0.0, 1.0 - t), 0.8)), 0, int(I.T) - 1); var v := clampf((ring(k, i) - t) / (ring(k, i) - ring(k, i + 1)), 0.0, 1.0); var m := i * C; var n := m + C
	return H[m + q] + u * (H[m + w] - H[m + q]) + v * (H[n + q] - H[m + q]) if u + v < 1.0 else H[n + w] + (1.0 - u) * (H[n + q] - H[n + w]) + (1.0 - v) * (H[m + w] - H[n + w])
## The isle that is under (or over) a place, or -1.
func on(x: float, z: float, slack := 0.0) -> int:
	for k in L.size():
		var dx: float = x - L[k].c.x; var dz: float = z - L[k].c.z; var d := dx * dx + dz * dz; var m: float = float(L[k].most) + slack
		if d < m * m and d < pow(edge(k, atan2(dz, dx)) + slack, 2.0): return k
	return -1
func at(x: float, z: float) -> float:
	var k := on(x, z); if k < 0: return -99.0
	var dx: float = x - L[k].c.x; var dz: float = z - L[k].c.z; return _lay(k, dx, dz, sqrt(dx * dx + dz * dz) / edge(k, atan2(dz, dx)))
## The same with the rim carried on outwards a little, for whatever samples it coarsely.
func wide(x: float, z: float) -> float:
	var k := on(x, z)
	if k < 0: # the one whose rim is nearest, or a tuft at one edge would reach for another isle's
		var best := 5.0
		for i in L.size(): var u: float = x - L[i].c.x; var w: float = z - L[i].c.z; var d := sqrt(u * u + w * w); if d - float(L[i].most) < best: var gap := d - edge(i, atan2(w, u)); if gap < best: best = gap; k = i
	if k < 0: return -99.0
	var dx: float = x - L[k].c.x; var dz: float = z - L[k].c.z; return _lay(k, dx, dz, minf(1.0, sqrt(dx * dx + dz * dz) / edge(k, atan2(dz, dx))))
## How well things grow there: not on the bare ones, and not on the last half metre.
func lush(x: float, z: float) -> float:
	var k := on(x, z); if k < 0 or L[k].green < 0.5: return 0.0
	var dx: float = x - L[k].c.x; var dz: float = z - L[k].c.z; return smoothstep(0.35, 1.1, edge(k, atan2(dz, dx)) - sqrt(dx * dx + dz * dz))
## Both for rows z0 to z1 of a square of n by n places, each `st` metres wide: the same numbers, without looking everything up again for each of them.
func strip(z0: int, z1: int, n: int, st: float, size: float) -> Array:
	var Y := PackedFloat32Array(); var G := PackedFloat64Array(); Y.resize((z1 - z0) * n); Y.fill(-99.0); G.resize((z1 - z0) * n); var m := 0
	for z in range(z0, z1):
		var wz := (z + 0.5) * st - size * 0.5; var row: Array[PackedFloat64Array] = [] # the isles this row comes near: [which, where, how far they reach]
		for k in L.size(): var I := L[k]; if absf(wz - I.c.z) < float(I.most) + 5.1: row.append(PackedFloat64Array([k, I.c.x, wz - I.c.z, I.most]))
		for x in n:
			var wx := (x + 0.5) * st - size * 0.5; var k := -1; var e := 0.0; var r := 0.0
			for q in row:
				var dx := wx - q[1]; var dz := q[2]; var d := dx * dx + dz * dz; var far := q[3]
				if d < far * far: e = edge(int(q[0]), atan2(dz, dx)); if d < pow(e, 2.0): k = int(q[0]); r = sqrt(d); break
			if k >= 0:
				Y[m] = _lay(k, wx - L[k].c.x, wz - L[k].c.z, minf(1.0, r / e)); if L[k].green >= 0.5: G[m] = smoothstep(0.35, 1.1, e - r)
			else:
				var best := 5.0
				for q in row: var u := wx - q[1]; var w := q[2]; var d := sqrt(u * u + w * w); if d - q[3] < best: var far := edge(int(q[0]), atan2(w, u)); if d - far < best: best = d - far; k = int(q[0]); e = far; r = d
				if k >= 0: Y[m] = _lay(k, wx - L[k].c.x, wz - L[k].c.z, minf(1.0, r / e))
			m += 1
	return [Y, G]
## A place on isle k: bearing, and how far out of the way to the rim.
func spot(k: int, an: float, t: float) -> Vector3: var r := edge(k, an) * t; var x := cos(an) * r; var z := sin(an) * r; return Vector3(L[k].c.x + x, _lay(k, x, z, t), L[k].c.z + z)
## The same, so many metres in from the rim.
func rim(k: int, an: float, inside: float) -> Vector3: return spot(k, an, 1.0 - inside / edge(k, an))
func bearing(k: int, to: Vector3) -> float: return atan2(to.z - L[k].c.z, to.x - L[k].c.x)
func nearest(q: Vector3) -> int:
	var best := 0; var bd := INF
	for k in L.size(): var d: float = Vector2(q.x - L[k].c.x, q.z - L[k].c.z).length() - float(L[k].R) + maxf(0.0, float(L[k].c.y) - q.y) * 2.0; if d < bd: bd = d; best = k
	return best
## Where somebody who moves like this comes down: true if that is on something.
func lands(q: Vector3, v: Vector3) -> bool:
	for i in 34:
		q += v * 0.1; v.y -= a.grav * 0.1; if q.y < -24.0: return false
		if v.y < 0.0: var h := at(q.x, q.z); if h > -90.0 and q.y < h + 0.2: return q.y > h - 1.9
	return false

# ---------------------------------------------------------------- building it

func build() -> void:
	for k in L.size(): _isle(k)
	for q: Array in p.bridges: _bridge(q)
	for q: Array in p.pads: _pad(q)
	for q: Array in p.put: var c: Vector3 = L[q[0]].c; var w := Vector3(c.x + q[2], 0, c.z + q[3]); w.y = _low(w, 2.0); a._taken.append([w, float(Arena.ROOM.get(q[1], 7.5)) * 0.8]); a._structure(q[1], Arena.frame(w, Vector3.UP, q[4]))

func _low(w: Vector3, r: float) -> float: # the lowest ground round about, so nothing stands on stilts
	var y := at(w.x, w.z); for i in 6: var h := at(w.x + cos(i * TAU / 6) * r, w.z + sin(i * TAU / 6) * r); if h > -90.0: y = minf(y, h)
	return y

func _isle(k: int) -> void:
	var I := L[k]; var R: float = I.R; var o: Vector3 = I.o; var C: int = I.C; var U := 22; var T: int = I.T; var deep := R * (0.95 + 0.6 * nz.get_noise_3dv(o * 1.7)) + 2.0; var lean := Vector3(nz.get_noise_1d(k * 80.0 + 9.0), 0, nz.get_noise_1d(k * 130.0 + 5.0)) * R * 0.7
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var F := PackedVector3Array(); var P := PackedVector3Array(); var c: Vector3 = I.c
	for i in U + T + 1: # from the tip up to the rim, then over it to the middle
		for q in C:
			var an := q * TAU / C; var e := edge(k, an); var d := Vector3(cos(an), 0, sin(an)); var w: Vector3
			if i >= U:
				var t := ring(k, i - U); w = d * e * t; w.y = _top(k, w.x, w.z, t) - c.y
				var bare := smoothstep(0.93, 0.985, t + 0.05 * nz.get_noise_3dv(d * 160.0 + o)) if I.green > 0.5 else 1.0
				st.set_color(Color(1.0 + 0.16 * nz.get_noise_3dv((w + c) * 9.0), a.path_at(w + c) if I.green > 0.5 else 0.0, 0.96, 1.0 - bare))
			else:
				var t := 1.0 - i / float(U); var y := -deep * pow(t, 0.92); var rough := nz.get_noise_3dv(Vector3(d.x * 70.0, y * 5.0, d.z * 70.0) + o); var ridge := absf(nz.get_noise_3dv(Vector3(d.x * 130.0, y * 1.3, d.z * 130.0) - o)); var step_ := nz.get_noise_1d(y * 26.0 + k * 40.0)
				var in_ := (1.0 - pow(t, 1.25)) * (1.0 + 0.07 * smoothstep(0.0, 0.06, t) * smoothstep(0.30, 0.1, t) + rough * 0.72 * smoothstep(0.02, 0.22, t) - ridge * 0.85 * smoothstep(0.06, 0.4, t) + step_ * 0.16 * smoothstep(0.02, 0.10, t))
				w = d * e * maxf(in_, 0.012) + lean * t * t; w.y = y * (1.0 + 0.45 * lerpf(rough, nz.get_noise_3dv(Vector3(0, y * 5.0, 0) + o), smoothstep(0.45, 0.9, t))) + (_top(k, d.x * e, d.z * e, 1.0) - c.y) * (1.0 - t); st.set_color(Color(1.0 + 0.5 * rough, 0.0, clampf(0.88 - ridge * 1.2 - 0.25 * t, 0.2, 1.0), 0.0))
			P.append(w); st.add_vertex(w)
	for i in U + T:
		for q in C:
			var w := i * C + q; var x := i * C + (q + 1) % C
			for v: int in [w, x, w + C, x, x + C, w + C]: st.add_index(v); F.append(P[v])
	I.P = P; st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = a._ground_mat(); mi.position = c; a._solid.add_child(mi)
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(F); var cs := CollisionShape3D.new(); cs.shape = sh; cs.position = c; a._solid.add_child(cs)

func _bridge(q: Array) -> void:
	var i: int = q[0]; var j: int = q[1]; var x := bearing(i, L[j].c); var y := bearing(j, L[i].c); var A := rim(i, x, 1.3); var B := rim(j, y, 1.3); q.resize(5); q[3] = A; q[4] = B
	var way := (B - A).normalized(); var side := way.cross(Vector3.UP).normalized(); var up := side.cross(way)
	a._structure("%s_%d" % [q[2], roundi((B - A).length() * 10.0)], Transform3D(Basis(way, up, side), (A + B) * 0.5)); a._taken.append([A, 3.2]); a._taken.append([B, 3.2])

func _pad(q: Array) -> void:
	var i: int = q[0]; var j: int = q[1]; var from := Vector3.INF; var to := Vector3.INF
	for k in 40: # beside whatever else wants to go that way
		var an := bearing(i, L[j].c) + ceilf(k * 0.5) * (0.16 if k % 2 else -0.16); var w := rim(i, an, 3.4); if a._free(w, 1.5) and _even(w): from = w; break
	for k in 60:
		var an := bearing(j, L[i].c) + ceilf(k * 0.5) * (0.21 if k % 2 else -0.21); var w := spot(j, an, 0.62 - 0.004 * k); if a._free(w, 0.5) and _even(w): to = w; break
	if from.is_finite() and to.is_finite(): a._throw(from, to); a._taken.append([to, 2.4])
	else: Game.note("no room for a pad from isle %d to %d" % [i, j])
func _even(w: Vector3, r := 2.0) -> bool:
	for i in 6: if absf(at(w.x + cos(i * TAU / 6) * r, w.z + sin(i * TAU / 6) * r) - w.y) > 0.8: return false
	return true

## A random place on any of them, bigger ones more often. `inside`: metres kept from the rim.
func any(r: RandomNumberGenerator, inside: float, bare := false) -> Dictionary:
	var sum := 0.0; for I in L: sum += float(I.R) * float(I.R)
	var x := r.randf() * sum; var k := 0
	while k < L.size() - 1 and x > float(L[k].R) * float(L[k].R): x -= float(L[k].R) * float(L[k].R); k += 1
	var an := r.randf() * TAU; var far := 1.0 - inside / edge(k, an); var t := sqrt(r.randf()); if far <= 0.0 or (L[k].green < 0.5 and not bare): return {}
	return {pos = spot(k, an, t * far), up = Vector3.UP, isle = k}

# ---------------------------------------------------------------- getting about

## Paths for the robots that fly themselves: over the ground, over the bridges, by pad, and over gaps that a jump clears.
func roads() -> void:
	var g := AStar3D.new(); a.grid = g; var step := 2.4; var own: Array[PackedInt32Array] = []; var n := 0; var ids := {}
	for k in L.size():
		var l := PackedInt32Array(); var m := int(ceilf(float(L[k].most) / step))
		for z in range(-m, m + 1):
			for x in range(-m, m + 1):
				var d := Vector2(x, z) * step; var e := edge(k, d.angle()); if d.length() > e - 1.5: continue
				var w := Vector3(L[k].c.x + d.x, 0, L[k].c.z + d.y); w.y = _top(k, d.x, d.y, d.length() / e)
				g.add_point(n, w, 1.0 if a._free(w, 0.0) else 4.0); ids[[k, x, z]] = n; l.append(n); n += 1
		own.append(l)
		for z in range(-m, m + 1): for x in range(-m, m + 1): if ids.has([k, x, z]): for o: Array in [[1, 0], [0, 1], [1, 1], [-1, 1]]: if ids.has([k, x + o[0], z + o[1]]): g.connect_points(ids[[k, x, z]], ids[[k, x + o[0], z + o[1]]])
	var near := func(k: int, w: Vector3, r: float) -> Array: return Array(own[k]).filter(func(i: int) -> bool: return g.get_point_position(i).distance_to(w) < r)
	for q: Array in p.bridges:
		var A: Vector3 = q[3]; var B: Vector3 = q[4]; var m := ceili(A.distance_to(B) / 2.6); var last := -1
		for i in m + 1:
			g.add_point(n, A.lerp(B, i / float(m))); if last >= 0: g.connect_points(last, n)
			if i == 0 or i == m: for c: int in near.call(q[0] if i == 0 else q[1], g.get_point_position(n), 3.6): g.connect_points(n, c)
			last = n; n += 1
	for i in L.size():
		for j in L.size():
			if i == j: continue
			var d: float = Vector2(L[i].c.x - L[j].c.x, L[i].c.z - L[j].c.z).length(); if d > float(L[i].most) + float(L[j].most) + 6.0: continue
			var best := 99.0; var x := bearing(i, L[j].c); var A := Vector3.ZERO; var B := Vector3.ZERO # where they are closest
			for u in range(-8, 9):
				var w := rim(i, x + u * 0.11, 0.0); var h := rim(j, bearing(j, w), 0.0); var gap := Vector2(w.x - h.x, w.z - h.z).length() + maxf(0.0, h.y - w.y) * 1.5
				if gap < best and not a.pads.any(func(q: Dictionary) -> bool: return (q.pos as Vector3).distance_to(w) < 4.5): best = gap; A = rim(i, x + u * 0.11, 0.9); B = rim(j, bearing(j, w), 1.7)
			if best > 5.6 or B.y - A.y > 1.7: continue
			g.add_point(n, A); g.add_point(n + 1, B); for c: int in near.call(i, A, 3.4): g.connect_points(n, c)
			for c: int in near.call(j, B, 3.4): g.connect_points(n + 1, c)
			g.connect_points(n, n + 1, false); a.leaps[Vector2i(n, n + 1)] = {foot = A, to = B, gap = true}; n += 2
	for q: Dictionary in a.pads: a._link(q)

## Every isle must be within reach of every other: returns those that are not, for the tests.
func cut_off() -> Array:
	var out := []; var from := a.grid.get_closest_point(L[0].c)
	for k in L.size():
		var i := a.grid.get_closest_point(L[k].c); if i != from and (a.grid.get_id_path(from, i).is_empty() or a.grid.get_id_path(i, from).is_empty()): out.append(k)
	return out

# ---------------------------------------------------------------- what is only there to be looked at

func dress() -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(a.cfg.seed) + 5; var V := []
	for k in L.size(): # creepers over the edge
		for i in int(float(L[k].R) * (1.5 if L[k].green > 0.5 else 0.5)): var an := r.randf() * TAU; _creeper(V, k, an, r.randf_range(1.2, 4.2))
	_drape(V); _crumbs(r)
	for q: Array in p.falls: _fall(q)

## One creeper, as two strips: rooted in the turf, over the lip, down along the rock as far as that bulges and then straight on.
func _creeper(V: Array, k: int, an: float, long: float) -> void:
	var w := 0.7 + long * 0.26; var e := edge(k, an)
	for i in 2:
		var mid := an + i * 0.35 * w / e; var l := long * (1.0 if i == 0 else 0.8); var off := 0.05 + 0.11 * i
		V.append([_trail(k, mid - w * 0.5 / e, l, off), _trail(k, mid + w * 0.5 / e, l, off), l, 0.62 + 0.2 * i, Vector3(cos(mid), 0.4, sin(mid)).normalized()])
## Where one edge of it runs: [place, how far along] each.
func _trail(k: int, an: float, long: float, off: float) -> Array:
	var I := L[k]; var c: Vector3 = I.c; var out := Vector3(cos(an), 0, sin(an)); var C: int = I.C; var f := fposmod(an / TAU, 1.0) * C; var q := int(f) % C; var P: PackedVector3Array = I.P; var far := edge(k, an) + off
	var T := [[rim(k, an, 0.70) + Vector3.DOWN * 0.12, 0.0], [rim(k, an, 0.35) + Vector3.UP * off * 0.8, 0.0], [rim(k, an, 0.0) + out * off + Vector3.UP * off * 0.5, 0.0]]
	for row in range(21, 0, -1):
		var w := P[row * C + q].lerp(P[row * C + (q + 1) % C], f - floorf(f)); far = maxf(far, Vector2(w.x, w.z).length() + off); T.append([Vector3(c.x + out.x * far, c.y + w.y, c.z + out.z * far), 0.0])
		if T[-1][0].y < T[2][0].y - long: break
	for i in range(1, T.size()): T[i][1] = T[i - 1][1] + (T[i][0] as Vector3).distance_to(T[i - 1][0])
	return T
func _drape(V: Array) -> void:
	var b := Parts.Builder.new(); var o := Vector2(Arena.CARD.vine % 4, Arena.CARD.vine / 4) * 0.25
	for s: Array in V:
		var A: Array = s[0]; var B: Array = s[1]; var long: float = s[2]
		for i in mini(A.size(), B.size()) - 1:
			if A[i][1] >= long or B[i][1] >= long: break
			for e: Array in [[A, i, 0.0], [B, i, 1.0], [B, i + 1, 1.0], [A, i, 0.0], [B, i + 1, 1.0], [A, i + 1, 0.0]]:
				var q: Array = e[0][e[1]]; var w: Vector3 = q[0]; var y: float = q[1]
				if y > long: var z: Array = e[0][e[1] - 1]; w = (z[0] as Vector3).lerp(w, (long - float(z[1])) / (y - float(z[1]))); y = long
				b.v.append(w); b.n.append(s[4]); b.uv.append(o + Vector2(e[2], y / long) * 0.246 + Vector2(0.002, 0.002)); b.uv2.append(Vector2.ZERO); b.c.append(Color(float(s[3]) * lerpf(1.0, 0.72, y / long), 0.0, 0.0))
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = a._leaf_mat(true, "20300f", a.cfg.get("ivy", "e8f0d8"), 0.03, 400.0); mi.visibility_range_end = 170.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## Splinters that never came down, around and below the big pieces.
func _crumbs(r: RandomNumberGenerator) -> void:
	var piles := [[], [], []]
	for i in 150:
		var k := r.randi() % L.size(); var an := r.randf() * TAU; var far := edge(k, an) * r.randf_range(0.75, 1.5) + 1.0; var c: Vector3 = L[k].c; var w := c + Vector3(cos(an) * far, -r.randf_range(4.0, 9.0 + float(L[k].R) * 0.9), sin(an) * far)
		piles[i % 3].append(Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * TAU).scaled(Vector3(1, r.randf_range(0.7, 1.4), 1) * (0.14 + 0.95 * pow(r.randf(), 3.0))), w))
	for v in 3: a._multi(Rock.design("block", v)[0], a._ground_mat(), piles[v], 170.0)

func _fall(q: Array) -> void: # over the lip and down until the wind has it
	var k: int = q[0]; var an: float = q[1]; var R: float = L[k].R; var wide := 1.3 + R * 0.06; var out := Vector3(cos(an), 0, sin(an)); var side := Vector3(-out.z, 0, out.x); var lip := rim(k, an, 0.0); var b := Parts.Builder.new(); var rows := []; var H := 24.0
	for i in 26:
		var row := []; var y := -1.0
		if i < 6: # from a spring a little way in
			for u in 5: var w := rim(k, an, (6 - i) * 0.75) + side * (u / 4.0 - 0.5) * wide * (0.55 + 0.075 * i); w.y = maxf(at(w.x, w.z), lip.y - 0.4) + 0.05; row.append(w)
		else:
			y = pow((i - 6) / 19.0, 1.5) * H; for u in 5: var x := u / 4.0 - 0.5; row.append(lip + out * (0.12 + sqrt(y) * 0.55 - absf(x) * 0.5) + side * x * wide * (1.0 + y * 0.03) + Vector3.UP * (0.06 - y))
		rows.append([row, y if y >= 0.0 else -float(6 - i) * 0.75])
	for i in 25:
		for u in 4:
			for e: Array in [[i, u], [i, u + 1], [i + 1, u + 1], [i, u], [i + 1, u + 1], [i + 1, u]]:
				var y: float = rows[e[0]][1]; b.v.append(rows[e[0]][0][e[1]]); b.n.append((out + Vector3.UP * (0.5 if y > 0.0 else 4.0)).normalized()); b.uv.append(Vector2(e[1] / 4.0, y * 0.6 + 9.0)); b.uv2.append(Vector2(smoothstep(-0.8, 1.0, y), (y + 6.0) * 0.12)); b.c.append(Color(1, 1, 1, smoothstep(1.0, 0.35, e[0] / 25.0) * smoothstep(0.0, 1.5, float(e[0]))))
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = Wild.water_mat(1, a.cfg); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(m)
	for i in 6: a._wet.append([rim(k, an, i * 0.75), wide * 0.5 + 0.5, true])
