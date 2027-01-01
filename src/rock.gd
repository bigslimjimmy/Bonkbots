class_name Rock
## Loose stone and running water: boulders, broken courses of cliff, rubble, natural arches, streams and falls.
## Stone is drawn with the ground's own material, so it is cut from the same cliff. COLOR.a = 0 tells the shader it is rock.

const SIZES := [0.45, 0.75, 1.1, 1.6, 2.3]
const PLATES := [0.10, 0.13, 0.17, 0.12, 0.15, 0.20] # how thick each broken plate is, by its size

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

## One broken plate of rock, a metre from the middle to the rim: a flat top, a chipped lip, a sheer edge that draws in underneath. Its top lies at y = 0.
static func plate(b: Parts.Builder, r: RandomNumberGenerator, thick: float, far: Parts.Builder) -> void:
	var P := []; var n := 33; var rows := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]; var nz := FastNoiseLite.new(); nz.seed = r.randi() % 9999; nz.frequency = 1.6; var notch := 0.0; var long := r.randf_range(0.78, 1.0)
	for k in 9: var a := (k + r.randf_range(-0.3, 0.3)) * TAU / 9.0; P.append([Vector2(cos(a), sin(a)), r.randf_range(0.80, 1.0)])
	for i in n:
		var a := (i + r.randf_range(-0.28, 0.28)) * TAU / n; var d := Vector2(cos(a), sin(a)); var s := 0.0
		for e: Array in P: var k: float = d.dot(e[0]) / float(e[1]); if k > 0.0: s = maxf(s, k)
		if r.randf() < 0.34: notch = r.randf_range(0.0, 0.10)
		var q := d / s * (1.0 - notch); q.y *= long; var v := Vector3(q.x, 0, q.y); var j := r.randf_range(-0.012, 0.012); var hang := r.randf_range(0.80, 0.93)
		rows[0].append(v * 0.55 + Vector3.UP * 0.014 * nz.get_noise_2d(q.x, q.y)); rows[1].append(v * 0.965 + Vector3.UP * (j * 0.4)); rows[2].append(v + Vector3.UP * (j - thick * 0.13)); rows[3].append(v * r.randf_range(0.965, 1.0) - Vector3.UP * thick * r.randf_range(0.52, 0.70)); rows[4].append(v * hang - Vector3.UP * thick)
	var tri := func(b_: Parts.Builder, p: Vector3, q: Vector3, s: Vector3, up_: bool, lo: float, hi: float) -> void:
		var g := Vector3.UP if up_ else (s - p).cross(q - p).normalized(); var shade := 0.94 + 0.12 * nz.get_noise_3dv(p * 1.3)
		for v: Vector3 in [p, q, s]: b_.v.append(v); b_.n.append(g); b_.c.append(Color(shade, 0.0, 1.0 if up_ else lerpf(lo, hi, clampf(1.0 + v.y / thick, 0.0, 1.0)), 0.0)); b_.uv.append(Vector2.ZERO); b_.uv2.append(Vector2.ZERO)
	for i in n:
		var j := (i + 1) % n; tri.call(b, Vector3.ZERO, rows[0][i], rows[0][j], true, 1.0, 1.0)
		for k in 4: tri.call(b, rows[k][i], rows[k + 1][i], rows[k + 1][j], k == 0, 0.25, 0.95); tri.call(b, rows[k][i], rows[k + 1][j], rows[k][j], k == 0, 0.25, 0.95)
	for i in range(0, n, 3): var j := (i + 3) % n; tri.call(far, Vector3.ZERO, rows[1][i], rows[1][j], true, 1.0, 1.0); tri.call(far, rows[1][i], rows[4][i], rows[4][j], false, 0.25, 0.95); tri.call(far, rows[1][i], rows[4][j], rows[1][j], false, 0.25, 0.95)

static var _shapes := {} # [mesh, {size: hull}] per design, the same for every arena
static func design(what: String, v: int) -> Array:
	var key := "%s%d" % [what, v]
	if not _shapes.has(key):
		var r := RandomNumberGenerator.new(); r.seed = hash(key); var b := Parts.Builder.new(); var h := PackedVector3Array(); var far := Parts.Builder.new()
		match what:
			"boulder": lump(b, r, 7, Vector3(1.0, r.randf_range(0.62, 0.95), r.randf_range(0.75, 0.95)), 6)
			"ledge": lump(b, r, 10, Vector3(2.3, r.randf_range(0.8, 1.15), r.randf_range(1.3, 1.7)), 3, 3.0)
			"rubble": for k in 9: var s := 0.07 + 0.24 * pow(r.randf(), 2.2); lump(b, r, 2, Vector3(s, s * 0.6, s * 0.8), 3, 0.0, Vector3(clampf(r.randfn() * 0.55, -1.0, 1.0), s * 0.18, clampf(r.randfn() * 0.55, -1.0, 1.0)), Basis(Vector3.UP, r.randf() * TAU))
			"block": lump(b, r, 9, Vector3(1.0, r.randf_range(0.50, 0.66), r.randf_range(0.34, 0.46)), 1 + v % 3)
			"plate": plate(b, r, PLATES[v % 6], far)
		if what != "rubble": for i in range(0, b.v.size(), 7 if what != "plate" else 3): h.append(b.v[i])
		_shapes[key] = [b.done_far(far, 0.022) if what == "plate" else b.done_lod(), h, {}]
	return _shapes[key]

static func hull(what: String, v: int, s: float) -> ConvexPolygonShape3D:
	var d := design(what, v)
	if not d[2].has(s): var h := ConvexPolygonShape3D.new(); h.points = Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3.ZERO) * (d[1] as PackedVector3Array); d[2][s] = h
	return d[2][s]

## Rocks where rocks would be: at the foot of cliffs, breaking out of the faces, along the banks and beside the tracks.
static func strew(a: Arena, much := 1.0) -> void:
	var L := a.land; var g := L.g; var W := L.W; var st := L.step; var r := a.rng; var wet: float = a.cfg.get("water", -99.0); var busy := {}; var near := ceili(4.5 / st); var piles := {}
	for t: Array in a._taken:
		var q: Vector3 = t[0]; var R: float = float(t[1]) + 0.6
		for cx in range(floori((q.x - R) / 3.0), floori((q.x + R) / 3.0) + 1): for cz in range(floori((q.z - R) / 3.0), floori((q.z + R) / 3.0) + 1): busy[Vector2i(cx, cz)] = true
	var broken := float(a.cfg.get("slabs", 0.0)) > 0.0
	var put := func(what: String, vs: int, p: Vector3, s: float, sink: float, turn: Basis) -> void:
		if broken and what == "boulder": what = "block"; s *= 1.15 # nothing here has been rolled round by water
		var v := r.randi() % vs
		if what == "rubble": # it lies along the slope it is on, and not across an edge
			p.y = L.at(p.x, p.z); var fits := false; var up := Vector3.UP
			for t in 3: # a smaller heap where a big one would hang over
				var e := s * 0.8; up = Vector3(L.at(p.x - e, p.z) - L.at(p.x + e, p.z), 2.0 * e, L.at(p.x, p.z - e) - L.at(p.x, p.z + e)).normalized(); fits = true
				for q in 8: var o := Vector3(cos(q * TAU / 8), 0, sin(q * TAU / 8)) * e; if absf(L.at(p.x + o.x, p.z + o.z) - p.y + (o.x * up.x + o.z * up.z) / up.y) > 0.05 + s * 0.07: fits = false; break
				if fits: break
				s *= 0.62
			if not fits: return
			turn = Basis(Quaternion(Vector3.UP, up)) * turn; sink += 0.03
		var x := Transform3D(turn, p - Vector3.UP * sink * s); piles.get_or_add("%s/%d" % [what, v], []).append(x.scaled_local(Vector3.ONE * s))
		if what != "rubble":
			a._hit(hull(what, v, s), x, false)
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
	for k: String in piles: var what := k.get_slice("/", 0); a._multi(design(what, int(k.get_slice("/", 1)))[0], a._ground_mat(), piles[k], {"rubble": 42.0, "boulder": 150.0, "block": 150.0}.get(what, 330.0), what != "rubble")

## Bare rock breaking off in courses: steps of flat plates along every rim, low stacks of them in the open, broken lumps of wall standing on some.
static func terrace(a: Arena) -> void:
	var much: float = a.cfg.get("slabs", 0.0); if much <= 0.0: return
	var L := a.land; var g := L.g; var W := L.W; var st := L.step; var r := RandomNumberGenerator.new(); r.seed = int(a.cfg.seed) * 31 + 7; var piles := {}; var busy := {}
	for t: Array in a._taken:
		var q: Vector3 = t[0]; var R: float = float(t[1]) + 0.3
		for cx in range(floori((q.x - R) / 2.0), floori((q.x + R) / 2.0) + 1): for cz in range(floori((q.z - R) / 2.0), floori((q.z + R) / 2.0) + 1): busy[Vector2i(cx, cz)] = true
	var free := func(p: Vector3, R: float) -> bool: # nothing standing here and no track underneath
		if busy.has(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))): return false
		for k in 8: if L.worn(p.x + cos(k * TAU / 8) * R, p.z + sin(k * TAU / 8) * R) > 0.05 or busy.has(Vector2i(floori((p.x + cos(k * TAU / 8) * R) / 2.0), floori((p.z + sin(k * TAU / 8) * R) / 2.0))): return false
		return true
	var pick := func(s: float, least: float, most: float) -> int: # which plate, at this size, is about as thick as it should be
		var v := r.randi() % 6; for k in 6: if PLATES[(v + k) % 6] * s >= least and PLATES[(v + k) % 6] * s <= most: return (v + k) % 6
		return 5
	var slab := func(v: int, p: Vector3, s: float, turn: Basis) -> void: # its top lies at p
		var x := Transform3D(turn, p); piles.get_or_add("plate/%d" % v, []).append(x.scaled_local(Vector3.ONE * s)); a._hit(hull("plate", v, s), x, false)
	var put := func(what: String, vs: int, p: Vector3, s: float, turn: Basis) -> void:
		var v := r.randi() % vs; var x := Transform3D(turn, p); piles.get_or_add("%s/%d" % [what, v], []).append(x.scaled_local(Vector3.ONE * s)); a._hit(hull(what, v, s), x, false)
	var spin := func() -> Basis: return Basis.from_euler(Vector3(r.randf_range(-0.012, 0.012), r.randf() * TAU, r.randf_range(-0.012, 0.012)))
	var near := 5
	for z in range(near, W - near, 2):
		for x in range(near, W - near, 2):
			var i := z * W + x; if L.track[i] > 0.6: continue
			var on := L.track[i] > 0.02; var gx := (g[i + 2].y - g[i - 2].y) / (4.0 * st); var gz := (g[i + 2 * W].y - g[i - 2 * W].y) / (4.0 * st); var slope := Vector2(gx, gz).length(); var p := g[i] + Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6)); p.y = L.at(p.x, p.z)
			if slope > 0.25:
				var o := -Vector3(gx, 0, gz).normalized(); var out := p + o * 3.0; var back := p - o * 2.4; if p.y - L.at(out.x, out.z) < 1.5 or absf(L.at(back.x, back.z) - p.y) > 1.15 or r.randf() > 0.85 * much: continue
				var y := maxf(p.y, L.at(back.x, back.z)) + r.randf_range(0.08, 0.16); var side := Vector3(-o.z, 0, o.x)
				if on or not free.call(p, 2.0): # beside a track: only where it runs level, and never in the way
					if busy.has(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))) or absf(L.at(p.x + side.x * 2.4, p.z + side.z * 2.4) - p.y) > 0.4 or absf(L.at(p.x - side.x * 2.4, p.z - side.z * 2.4) - p.y) > 0.4: continue
					y = maxf(p.y, L.at(back.x, back.z)) + 0.06; on = true
				var deep := y
				for k in 3 + r.randi() % 2: # each course carries the one above it, and none reaches further out than the cliff under it
					var s := r.randf_range(2.1, 3.3); var far_ := 0.2 + k * r.randf_range(0.65, 1.0); var c := p + side * r.randf_range(-1.1, 1.1)
					while far_ > -0.6 and L.at(c.x + o.x * (far_ + 0.5), c.z + o.z * (far_ + 0.5)) < deep - 0.6: far_ -= 0.25
					var v: int = pick.call(s, 0.22, 0.46); c += o * far_; c.y = deep; deep -= PLATES[v] * s - 0.035; slab.call(v, c, s, spin.call())
				if r.randf() < 0.16 and not on: put.call("block", 5, Vector3(p.x, y + 0.42, p.z) - o * 0.9, r.randf_range(1.0, 1.5), Basis(Vector3.UP, atan2(o.x, o.z) + r.randf_range(-0.5, 0.5)))
				busy[Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))] = true
			elif not on and r.randf() < 0.075 * much and free.call(p, 3.8):
				var c := p; var s := r.randf_range(2.8, 3.8); var e := s * 0.8; var up := Vector3(L.at(p.x - e, p.z) - L.at(p.x + e, p.z), 2.0 * e, L.at(p.x, p.z - e) - L.at(p.x, p.z + e)).normalized(); var hi := -INF; var lo := INF
				for k in 16: var q := Vector3(cos(k * TAU / 8), 0, sin(k * TAU / 8)) * s * (0.95 if k < 8 else 0.5); var d := L.at(p.x + q.x, p.z + q.z) - p.y + (q.x * up.x + q.z * up.z) / up.y; hi = maxf(hi, d); lo = minf(lo, d)
				if hi - lo > 0.5: continue
				c.y += maxf(hi, 0.0) + 0.09; var lean := Basis(Quaternion(Vector3.UP, up)); slab.call(pick.call(s, hi - lo + 0.17, 0.8), c, s, lean * (spin.call() as Basis)) # the bottom plate lies along the ground and starts below it
				for k in r.randi() % 3: # and each one after it lies on the one before
					var wide := s; s *= r.randf_range(0.62, 0.80); var v: int = pick.call(s, 0.2, 0.42); c += lean * (Vector3(r.randf_range(-0.7, 0.7), 0, r.randf_range(-0.7, 0.7)).limit_length(maxf(0.1, wide * 0.9 - s)) + Vector3.UP * (PLATES[v] * s - 0.035)); slab.call(v, c, s, lean * (spin.call() as Basis))
				if r.randf() < 0.30: var yaw := r.randf() * TAU; var q := p + Vector3(cos(yaw), 0, sin(yaw)) * 3.6; q.y = L.at(q.x, q.z) + 0.3; put.call("block", 5, q, r.randf_range(1.0, 1.6), Basis(Vector3.UP, yaw + PI / 2 + r.randf_range(-0.4, 0.4)))
				a._taken.append([p, 3.4]); for cx in range(-2, 3): for cz in range(-2, 3): busy[Vector2i(floori(p.x / 2.0) + cx, floori(p.z / 2.0) + cz)] = true
	var sum := 0
	for k: String in piles: sum += piles[k].size(); a._multi(design(k.get_slice("/", 0), int(k.get_slice("/", 1)))[0], a._ground_mat(), piles[k], 210.0, true)
	if OS.has_environment("SLABS"): push_warning("SLABS %d %s" % [sum, piles.keys()])

## A natural arch: [kind, x, z, bearing, scale, height of the ground].
static func arch(a: Arena, q: Array, solid := true, ready := Callable()) -> void: # ready: the same arch, begun earlier with arch_job
	if not ready.is_valid(): ready = arch_job(a, q)
	var mat := a._ground_mat(); a._later(a._solid, func() -> Array[Node]: return [_big(ready.call()[0][0], mat)])
	if not solid: return
	var s: float = q[4]; var b: Parts.Builder = ready.call()[0][0]; var f: Transform3D = ready.call()[0][1]; var rows: Array = ready.call()[0][2]; var C: int = rows[0].size()
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(b.v); a._hit(sh, Transform3D.IDENTITY)
	for e: float in [-1.0, 1.0]: a._taken.append([f * Vector3(e * 9.6 * s, 0, 0), 4.6 * s])
	a._taken.append([f.origin, 3.0])
	if float(a.cfg.get("leafy", 0.0)) < 0.5: return
	var l := []
	for k in 22: var i := 6 + (k * 7) % 19; var row: PackedVector3Array = rows[i]; var side := 1.0 if k % 2 else -1.0; var u: Vector3 = f * row[(int(C * 0.25) if side > 0.0 else int(C * 0.75))]; l.append([u, 1.8 + 4.4 * fmod(k * 0.41, 1.0), f.basis.z.normalized() * side])
	hang(a, l); for k in 3: a.perches.append(f * (rows[11 + k * 4] as PackedVector3Array)[0] - Vector3.UP * 0.5)

static func _big(b: Parts.Builder, mat: Material, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = b.done_lod(); mi.material_override = mat; if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func arch_job(a: Arena, q: Array) -> Callable: return Arena.begin(1, _arch_at.bind(a, q))
static func _arch_at(_from: int, _to: int, a: Arena, q: Array) -> Array:
	var s: float = q[4]; var low: float = q[5] if a.land == null else maxf(q[5], a.height(q[1], q[2]) - 1.5 * s) # never swallowed by the slope it stands on
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])), Vector3(q[1], low, q[2])); var rows := []; var n := 30; var C := 26; var nz := a.noise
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
	return [b, f, rows]

## A tall stack of rock left standing far out in the valley, for the view only: foot, height, thickness.
static func stack(a: Arena, foot: Vector3, H: float, R: float, seed_: float, head := 0.0, ready := Callable()) -> void: # head > 0: near enough to touch, and top-heavy. ready: the same rock, begun earlier with stack_job
	if not ready.is_valid(): ready = stack_job(a, foot, H, R, seed_, head)
	var mat := a._ground_mat(); a._later(a._solid, func() -> Array[Node]: return [_big(ready.call()[0][0], mat, head > 0.0)])
	if head <= 0.0: return
	var b: Parts.Builder = ready.call()[0][0]; var rows: Array = ready.call()[0][1]; var lean: Vector3 = ready.call()[0][2]; var n := rows.size() - 1; var C: int = rows[0].size()
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(b.v); a._hit(sh, Transform3D.IDENTITY); a._taken.append([Vector3(foot.x, a.height(foot.x, foot.z), foot.z), R * 1.35]); var l := []
	for k in 16: var an := k * 2.4; var t := 0.62 + 0.30 * fmod(k * 0.37, 1.0); var c: PackedVector3Array = rows[int(t * n)]; var q := foot + c[int(an / TAU * C) % C]; l.append([q, 2.0 + 5.0 * fmod(k * 0.61, 1.0), Vector3(cos(an), 0, sin(an))])
	hang(a, l); for k in 5: var an := k * 1.9; a.perches.append(foot + lean + Vector3(cos(an) * R * 0.34, H * 0.985 - 0.6, sin(an) * R * 0.34))

static func stack_job(a: Arena, foot: Vector3, H: float, R: float, seed_: float, head: float) -> Callable: return Arena.begin(1, _stack_at.bind(a, foot, H, R, seed_, head))
static func _stack_at(_from: int, _to: int, a: Arena, foot: Vector3, H: float, R: float, seed_: float, head: float) -> Array:
	var rows := []; var n := 46; var C := 30; var nz := a.noise; var lean := Vector3(nz.get_noise_1d(seed_ * 90.0), 0, nz.get_noise_1d(seed_ * 90.0 + 50.0)) * R
	for i in n + 1:
		var t := i / float(n); var r := R * (lerpf(1.25, 0.46, pow(t, 0.6)) if head <= 0.0 else 1.30 - 0.62 * smoothstep(0.0, 0.34, t) + head * smoothstep(0.34, 0.74, t)) * (1.0 + 0.22 * nz.get_noise_2d(t * 160.0, seed_ * 70.0)) * sqrt(maxf(0.0, 1.0 - pow(t, 14.0))); var row := PackedVector3Array()
		for k in C:
			var an := k * TAU / C; var d := Vector3(cos(an), 0, sin(an)); var e := pow(pow(absf(d.x), 3.0) + pow(absf(d.z), 3.0), -0.33); var w := foot + d * R + Vector3.UP * t * H; var bed := t * H * 0.16 + nz.get_noise_2d(w.x, w.z) * 0.8
			row.append(d * (r * e * (1.0 + 0.10 * sin(floorf(bed) * 5.1) - 0.10 * smoothstep(0.34, 0.5, absf(bed - floorf(bed) - 0.5)) + nz.get_noise_3dv(w * 3.0 + Vector3(seed_ * 40.0, 0, 0)) * 0.55 + nz.get_noise_3dv(w * 9.0) * 0.20)) + lean * t * t + Vector3.UP * t * H)
		rows.append(row)
	var b := Parts.Builder.new(); b.skin(rows, Color(1, 0, 1, 0), Vector2.ZERO, Transform3D(Basis(), foot), false)
	for i in b.v.size(): b.c[i] = Color(1.0 + 0.2 * nz.get_noise_3dv(b.v[i] * 3.0), 0.0, clampf(0.75 + 0.35 * b.n[i].y, 0.35, 1.0), 0.0)
	return [b, rows, lean]

## A flat-topped rock from dev/forge_spires.gd, its top at a given height.
static func table(a: Arena, q: Array) -> void:
	var path := "res://models/SM_Table_%s%s.res"; var h: float = {"a": 13.0, "b": 5.6, "c": 13.0, "d": 3.4}[q[0]]; var f := Transform3D(Basis(Vector3.UP, deg_to_rad(q[4])), Vector3(q[1], float(q[3]) - h, q[2]))
	var mi := MeshInstance3D.new(); mi.mesh = load(path % [q[0], ""]); mi.material_override = a._ground_mat(); mi.transform = f; a._solid.add_child(mi); a._taken.append([Vector3(q[1], a.height(q[1], q[2]), q[2]), {"a": 6.0, "b": 6.0, "c": 7.5, "d": 4.5}[q[0]]])
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces((load(path % [q[0], "_hit"]) as Mesh).get_faces()); a._hit(sh, f); a.item_spots.append({pos = Vector3(q[1], float(q[3]) + 0.3, q[2]), up = Vector3.UP})

## Creepers hanging free: [where from, how long, which way out].
static func hang(a: Arena, L: Array) -> void:
	var b := Parts.Builder.new()
	for e: Array in L:
		var free: float = (e[0] as Vector3).y - a.height(e[0].x, e[0].z) - 0.5; if free < 1.4: continue # nothing hangs into the ground
		e[1] = minf(e[1], free); var w: float = 0.7 + float(e[1]) * 0.26; var out: Vector3 = e[2]
		for k in 2: Arena._cards(b, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z) + (0.35 if k else -0.35)), (e[0] as Vector3) + out * (0.15 + 0.2 * k) - Vector3.UP * (float(e[1]) - 0.4)), w, e[1], 0.62 + 0.2 * k, 0.0, 0.0, Arena.CARD.vine, (out + Vector3.UP * 0.4).normalized())
	if b.v.is_empty(): return
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = a._leaf_mat(true, "20300f", a.cfg.get("ivy", "e8f0d8"), 0.03, 400.0); mi.visibility_range_end = 170.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## Water running over the ground along P: calm where it is level, white where it drops. COLOR.r is how steep.
static func stream(a: Arena, P: PackedVector3Array, wide: float, mat: Material) -> void:
	var b := Parts.Builder.new(); var n := 6; var rows := []; var run := 0.0; var R := PackedFloat32Array(); var S := PackedFloat32Array(); var W := PackedFloat32Array(); var foam := [] # W: how long the water has been on its way
	for i in P.size():
		var d := P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]; var fl := Vector3(d.x, 0, d.z).normalized(); var side := Vector3.UP.cross(fl); var steep := smoothstep(0.35, 1.3, -d.y / maxf(0.2, Vector2(d.x, d.z).length())); var row := []; run += P[i].distance_to(P[maxi(i - 1, 0)]); R.append(run); S.append(steep); W.append((W[-1] if i else 0.0) + P[i].distance_to(P[maxi(i - 1, 0)]) / lerpf(1.8, 7.0, steep))
		for q in n + 1: var u := q / float(n) - 0.5; var w := P[i] + side * u * wide; var y := a.height(w.x, w.z); row.append(Vector3(w.x, lerpf(P[i].y + 0.34, maxf(P[i].y, lerpf(P[i].y, y, 0.5)) + 0.5 * (1.0 - 1.6 * absf(u)), steep), w.z) + fl * steep * 0.75 * (1.0 - 1.4 * absf(u)))
		rows.append(row); if i % 2 == 0: a._wet.append([Vector3(P[i].x, a.height(P[i].x, P[i].z), P[i].z), wide * 0.5 + 0.9, true])
		if i > 3 and S[i - 1] > 0.5 and steep <= 0.5 and (foam[-1] if foam else P[0]).y - P[i].y > 2.5: foam.append(P[i])
	for i in rows.size() - 1:
		for q in n:
			for e: Array in [[i, q], [i, q + 1], [i + 1, q + 1], [i, q], [i + 1, q + 1], [i + 1, q]]: b.v.append(rows[e[0]][e[1]]); b.n.append(Vector3.UP); b.uv.append(Vector2(e[1] / float(n), R[e[0]])); b.uv2.append(Vector2(S[e[0]], W[e[0]])); b.c.append(Color(wide * 0.1, 1, 1, smoothstep(0.0, 2.0, R[e[0]]) * smoothstep(run, run - 1.5, R[e[0]])))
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

## A piece of broken moon adrift far out, for the view only: garden on top, torn rock below, now and then a river running off the edge.
static func shard(a: Arena, at: Vector3, R: float, seed_: float, turn: Basis) -> void:
	var nz := a.noise; var o := Vector3(seed_ * 61.0, seed_ * 23.0, seed_ * 47.0); var C := 72; var U := 26; var T := 14; var f := Transform3D(turn, at)
	var edge := func(an: float) -> float: var q := Vector3(cos(an), 0, sin(an)); return R * (0.86 + 0.85 * nz.get_noise_3dv(q * 26.0 + o) + 0.30 * nz.get_noise_3dv(q * 90.0 + o))
	var top := func(an: float, t: float) -> Vector3: var e: float = edge.call(an) * t; var q := Vector3(cos(an) * e, 0, sin(an) * e); var k := 60.0 / R; q.y = R * ((0.30 * nz.get_noise_3dv(q * k + o) + 0.22 * maxf(0.0, nz.get_noise_3dv(q * k * 0.7 - o))) * (1.0 - t * t * 0.8) + 0.03 * nz.get_noise_3dv(q * k * 5.0)); return q
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for i in U + T + 1:
		for q in C:
			var an := q * TAU / C; var p: Vector3
			if i >= U: p = top.call(an, 1.0 - (i - U) / float(T)); st.set_color(Color(1.0 + 0.2 * nz.get_noise_3dv(p * 3.0 + o), 0.0, 0.95, 1.0))
			else:
				var t := 1.0 - i / float(U); var e: float = edge.call(an); var d := Vector3(cos(an), 0, sin(an)); var deep := R * (0.95 + 0.7 * nz.get_noise_3dv(o * 1.7)); var y := -deep * pow(t, 0.85); var rough := nz.get_noise_3dv(Vector3(d.x * 70.0, y * 90.0 / R, d.z * 70.0) + o); var ridge := absf(nz.get_noise_3dv(Vector3(d.x * 120.0, y * 24.0 / R, d.z * 120.0) - o))
				p = d * e * (1.0 - pow(t, 1.35)) * (1.0 + 0.05 * smoothstep(0.0, 0.08, t) + rough * 0.75 * smoothstep(0.0, 0.2, t) - ridge * 0.9 * smoothstep(0.05, 0.4, t)); p.y = y * (1.0 + 0.5 * rough) + top.call(an, 1.0).y * (1.0 - t) - R * 0.05 * smoothstep(0.0, 0.05, t); p += Vector3(nz.get_noise_1d(seed_ * 80.0), 0, nz.get_noise_1d(seed_ * 130.0)) * R * 0.8 * t * t
				st.set_color(Color(1.0 + 0.5 * rough, 0.0, clampf(0.80 - ridge * 1.2, 0.2, 1.0), smoothstep(0.06, 0.0, t)))
			st.add_vertex(f * p)
	for i in U + T:
		for q in C:
			var w := i * C + q; var x := i * C + (q + 1) % C
			for v: int in [w, x, w + C, x, x + C, w + C]: st.add_index(v)
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = a._ground_mat(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a._solid.add_child(mi); mi.set_instance_shader_parameter("core", at - turn.y * 4000.0)
	var r := RandomNumberGenerator.new(); r.seed = int(seed_ * 1000.0); var trees := []; var t0: Dictionary = a.cfg.trees; var vines := Parts.Builder.new()
	for k in int(R * 3.4):
		var an := r.randf() * TAU; var t := sqrt(r.randf()) * 0.96; var p: Vector3 = top.call(an, t); if nz.get_noise_3dv(p * 90.0 / R + o) < -0.03: continue # groves and glades
		trees.append(Transform3D((turn * Basis(Vector3.UP, r.randf() * TAU)).scaled(Vector3.ONE * r.randf_range(0.8, 1.5) * (0.7 + R * 0.011)), f * p))
	for k in int(R * 2.6): # creepers over the edge
		var an := r.randf() * TAU; var p: Vector3 = top.call(an, 0.99); var L := r.randf_range(0.10, 0.34) * R; var out := Vector3(cos(an), 0, sin(an)); Arena._cards(vines, f * Transform3D(Basis(Vector3.UP, PI / 2 - an + r.randf_range(-0.4, 0.4)), p + out * R * 0.035 - Vector3.UP * L * 0.94), L * 0.55, L, 0.62 + 0.2 * r.randf(), 0.0, 0.0, Arena.CARD.vine, (turn * (out + Vector3.UP * 0.6)).normalized())
	var vm := MeshInstance3D.new(); vm.mesh = vines.done(); vm.material_override = a._leaf_mat(true, t0.low, t0.high, 0.0, 2000.0); vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(vm)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _crown(); mm.instance_count = trees.size(); for i in trees.size(): mm.set_instance_transform(i, trees[i])
	var tm := MultiMeshInstance3D.new(); tm.multimesh = mm; tm.material_override = a._leaf_mat(true, t0.low, t0.high, 0.0, 2000.0); tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(tm)
	for k in 2: # what somebody built there
		var an := r.randf() * TAU; var p: Vector3 = top.call(an, r.randf_range(0.2, 0.6)); var d := a._design(["tower", "ruin", "arch", "obelisk"][int(seed_ * 7.0 + k) % 4], 0, ""); a._show_design(d, f * Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * (0.7 + R * 0.016)), p), "", true)
	if int(seed_ * 10.0) % 3 != 2: # the river
		var an := seed_ * 2.0; var wide := R * 0.13; var b := Parts.Builder.new(); var rows := []; var side := Vector3(-sin(an), 0, cos(an)); var lip: Vector3 = top.call(an, 1.0); var out := Vector3(cos(an), 0, sin(an))
		for i in 22:
			var y := pow(i / 21.0, 1.4) * R * 2.3; var row := []
			for q in 5: var u := q / 4.0 - 0.5; row.append(lip + out * (R * 0.03 + sqrt(y) * 0.42 - absf(u) * 0.6) + side * u * wide * (1.0 + y / R * 0.35) + Vector3.UP * (R * 0.015 - y))
			rows.append([row, y])
		for i in 21:
			for q in 4:
				for e: Array in [[i, q], [i, q + 1], [i + 1, q + 1], [i, q], [i + 1, q + 1], [i + 1, q]]: b.v.append(f * (rows[e[0]][0][e[1]] as Vector3)); b.n.append(turn * (out + Vector3.UP * 0.5).normalized()); b.uv.append(Vector2(e[1] / 4.0, float(rows[e[0]][1]) * 0.6)); b.uv2.append(Vector2(1, float(rows[e[0]][1]) * 0.09)); b.c.append(Color(1, 1, 1, smoothstep(1.0, 0.25, e[0] / 21.0)))
		var fm := MeshInstance3D.new(); fm.mesh = b.done(); fm.material_override = Wild.water_mat(1, a.cfg); fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(fm)

static var _crown_mesh: ArrayMesh
## A tree seen from very far away: a heap of sprays and the hint of a trunk.
static func _crown() -> ArrayMesh:
	if _crown_mesh: return _crown_mesh
	var b := Parts.Builder.new(); var r := RandomNumberGenerator.new(); r.seed = 4
	for k in 26:
		var y := 1.0 - 1.7 * (k + 0.5) / 26.0; var q := sqrt(maxf(0.0, 1.0 - y * y)); var n := Vector3(cos(k * 2.4) * q, y, sin(k * 2.4) * q); var s := r.randf_range(2.4, 3.6)
		var bs := Basis.from_euler(Vector3(r.randf_range(-0.9, 0.4), r.randf() * TAU, r.randf() * TAU)); Arena._cards(b, Transform3D(bs, Vector3(0, 5.4, 0) + n * Vector3(2.7, 1.8, 2.7) * r.randf_range(0.6, 1.0) - bs.y * s * 0.5), s, s, clampf(0.66 + y * 0.32, 0.3, 1.0), 0.0, 0.0, Arena.CARD.spray if k % 3 else Arena.CARD.bough, (n + Vector3.UP * 0.4).normalized())
	_crown_mesh = b.done(); return _crown_mesh
