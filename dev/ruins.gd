extends SceneTree
## Dev only: carves what the Archons left out of solid blocks and saves it in models/ruin/. Everything is in metres, the ground is y = 0.
## T=900 tool/gs.sh 1280x800 dev/ruins.gd [only=sill,yoke] [ao=0]
## The language they built in, and every piece keeps to it: masses taper, no void sits in the middle, every mass has a thinner slab
## standing off it at a fixed gap, sockets come in the order one, two, one, three, and nothing says what any of it was for.
const OUT := "res://models/ruin/"
const RHYTHM := [1, 2, 1, 3]
var mats := {}                 # what a face is: stone the builders left smooth, a cut they made, a break, steel
const TAGS := ["stone", "cut", "break", "steel"]
var nz := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
const I := Transform3D.IDENTITY

func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := {only = "", ao = "1"}
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("=", true, 1); a[p[0]] = p[1] if p.size() > 1 else "1"
	for t: String in TAGS: var m := StandardMaterial3D.new(); m.resource_name = t; mats[t] = m
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; nz.fractal_octaves = 5; nz.frequency = 1.0
	DirAccess.make_dir_recursive_absolute(OUT)
	var only: PackedStringArray = str(a.only).split(",", false)
	for what: String in ["sill", "yoke", "comb", "bore", "bank", "hollow", "span", "needle", "shard_a", "shard_b", "shard_c", "world_a", "world_b"]:
		if only.size() and not what in only: continue
		var t0 := Time.get_ticks_msec(); rng.seed = hash(what); nz.seed = hash(what) % 9999
		var root_ := CSGCombiner3D.new(); root.add_child(root_); call("_" + what.get_slice("_", 0), root_, what)
		await process_frame; var m := await _finish(root_, what)
		print("RUIN %s: %d tris, %s, %d ms" % [what, m.surface_get_array_len(0) / 3, m.get_aabb().size.snapped(Vector3.ONE), Time.get_ticks_msec() - t0]); root_.free()
		if a.ao == "1": t0 = Time.get_ticks_msec(); await _occlude(m, what); print("     shade of %s: %d ms" % [what, Time.get_ticks_msec() - t0])
	quit()

# ---------------------------------------------------------------- tools

func _mesh(T: PackedVector3Array, op: int, tag: String, to: Node, xf := I) -> CSGMesh3D:
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = T; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var c := CSGMesh3D.new(); c.mesh = m; c.operation = op; c.material = mats[tag]; c.transform = xf; to.add_child(c); return c
## A block with eight corners of its own: four below, four above, each going round the same way.
func hexa(to: Node, P: Array, tag := "stone", cut := false, xf := I) -> void:
	var T := PackedVector3Array()
	for q: Array in [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]: for i: int in [0, 1, 2, 0, 2, 3]: T.append(P[q[i]])
	_mesh(_outward(T), CSGShape3D.OPERATION_SUBTRACTION if cut else CSGShape3D.OPERATION_UNION, tag, to, xf)
func _outward(T: PackedVector3Array) -> PackedVector3Array: # the modeller wants every face wound the same way
	var v := 0.0; for i in range(0, T.size(), 3): v += T[i].dot(T[i + 1].cross(T[i + 2]))
	if v > 0.0: for i in range(0, T.size(), 3): var s := T[i + 1]; T[i + 1] = T[i + 2]; T[i + 2] = s
	return T
## A battered mass: so wide and deep at the foot, so much at the head, the head moved over by `lean`.
func mass(to: Node, at: Vector3, foot: Vector2, head: Vector2, h: float, lean := Vector2.ZERO, tag := "stone", cut := false, xf := I) -> void:
	var P := []; for e: Array in [[foot, 0.0, Vector2.ZERO], [head, h, lean]]: for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: P.append(at + Vector3(s.x * e[0].x * 0.5 + e[2].x, e[1], s.y * e[0].y * 0.5 + e[2].y))
	hexa(to, P, tag, cut, xf)
func box(to: Node, at: Vector3, s: Vector3, tag := "stone", cut := false, rot := Vector3.ZERO, xf := I) -> void: mass(to, Vector3(0, -s.y * 0.5, 0), Vector2(s.x, s.z), Vector2(s.x, s.z), s.y, Vector2.ZERO, tag, cut, xf * Transform3D(Basis.from_euler(rot), at))
## An outline with a thickness.
func poly(to: Node, L: Array, z0: float, z1: float, tag := "stone", cut := false, xf := I) -> void:
	var P := PackedVector2Array(L); var K := Geometry2D.triangulate_polygon(P); var T := PackedVector3Array(); var n := P.size()
	if K.is_empty(): push_error("bad outline %s" % [L]); return
	var back := 1 if Geometry2D.is_polygon_clockwise(P) else 0
	for i in range(0, K.size(), 3):
		var a := P[K[i]]; var b := P[K[i + 1]]; var c := P[K[i + 2]]; if (b - a).cross(c - a) < 0.0: var s := b; b = c; c = s
		for p: Vector2 in [a, b, c]: T.append(Vector3(p.x, p.y, z1))
		for p: Vector2 in [a, c, b]: T.append(Vector3(p.x, p.y, z0))
	for i in n:
		var a := P[i]; var b := P[(i + 1) % n]; if back: var s := a; a = b; b = s
		for p: Vector3 in [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)]: T.append(p)
	_mesh(_outward(T), CSGShape3D.OPERATION_SUBTRACTION if cut else CSGShape3D.OPERATION_UNION, tag, to, xf)
## Takes away everything on the far side of a rough break. The same break with `near` takes the other half, so two halves fit each other.
func snap(to: Node, at: Vector3, out: Vector3, size: float, rough := 0.06, near := false, salt := 0.0, n := 44) -> void:
	var up := out.normalized(); var x := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized(); var xf := Transform3D(Basis(x, up, x.cross(up)), at); var H := []; var far := -size if near else size
	for k in n + 1: for i in n + 1: var u := i / float(n) - 0.5; var v := k / float(n) - 0.5; H.append(Vector3(u * size, size * rough * (1.5 * nz.get_noise_3d(u * 3.0, v * 3.0, salt) + 1.1 * (0.5 - absf(nz.get_noise_3d(u * 7.0, v * 7.0, salt + 9.0)) * 2.0) * 0.6 + 0.35 * nz.get_noise_3d(floorf(u * 13.0), floorf(v * 9.0), salt + 3.0)), v * size))
	var T := PackedVector3Array(); var m := n + 1; var lid := func(p: Vector3) -> Vector3: return Vector3(p.x, far, p.z)
	for k in n: for i in n:
		var a: Vector3 = H[k * m + i]; var b: Vector3 = H[k * m + i + 1]; var c: Vector3 = H[(k + 1) * m + i + 1]; var d: Vector3 = H[(k + 1) * m + i]
		for p: Vector3 in [a, b, c, a, c, d]: T.append(p)
		for p: Vector3 in [a, c, b, a, d, c]: T.append(lid.call(p))
	for i in n:
		for e: Array in [[i + 1, i], [n * m + i, n * m + i + 1], [i * m, (i + 1) * m], [(i + 1) * m + n, i * m + n]]:
			var a: Vector3 = H[e[0]]; var b: Vector3 = H[e[1]]; for p: Vector3 in [a, b, lid.call(b), a, lid.call(b), lid.call(a)]: T.append(p)
	_mesh(_outward(T), CSGShape3D.OPERATION_SUBTRACTION, "break", to, xf)
## Builds the same thing twice and leaves one half of it on either side of a break, the second moved by `slip`.
func shear(to: Node, make: Callable, at: Vector3, out: Vector3, size: float, slip: Transform3D, rough := 0.05, salt := 0.0) -> void:
	for half in 2:
		var c := CSGCombiner3D.new(); to.add_child(c); make.call(c); snap(c, at, out, size, rough, half == 1, salt)
		if half == 1: c.transform = Transform3D(slip.basis, at + slip.origin - slip.basis * at)
## A socket: a mouth with a step in it, and a deeper hole that is not in the middle of the mouth. f: on the face, z out of the wall.
func socket(to: Node, f: Transform3D, w: float, h: float, deep: float) -> void:
	box(to, Vector3(0, 0, 0), Vector3(w, h, deep * 0.5), "cut", true, Vector3.ZERO, f)
	poly(to, [Vector2(-w * 0.34, -h * 0.30), Vector2(w * 0.20, -h * 0.30), Vector2(w * 0.36, -h * 0.12), Vector2(w * 0.36, h * 0.38), Vector2(-w * 0.34, h * 0.38)], -deep, 0.5, "steel" if rng.randf() < 0.4 else "cut", true, f)
## Sockets up an edge, one, two, one, three.
func row(to: Node, f: Transform3D, n: int, pitch: float, w: float, h: float, deep: float) -> void:
	var y := 0.0
	for i in n:
		for q: int in RHYTHM[i % 4]: socket(to, f * Transform3D(Basis(), Vector3(0, y, 0)), w, h, deep); y += h * 1.35
		y += pitch

## Corners knocked off by two million winters.
func _chips(src: ArrayMesh, to: Node, n: int, r0: float, r1: float) -> void:
	var F := src.surface_get_arrays(0); var V: PackedVector3Array = F[Mesh.ARRAY_VERTEX]; var C: PackedColorArray = F[Mesh.ARRAY_COLOR]; var E := {}; var L := []; var sum := 0.0
	for i in range(0, V.size(), 3):
		if C[i].r > 0.6 and C[i].r < 0.7: continue # not off a break
		var nn := (V[i + 2] - V[i]).cross(V[i + 1] - V[i]).normalized()
		for q in 3:
			var a := V[i + q]; var b := V[i + (q + 1) % 3]; var k := [a.snapped(Vector3.ONE * 0.05), b.snapped(Vector3.ONE * 0.05)]; var o := [k[1], k[0]]
			if not E.has(o): E[k] = [nn]; continue
			var e: Array = E[o]; var mid: Vector3 = V[i + (q + 2) % 3]
			if nn.dot(e[0]) < 0.5 and (mid - a).dot(e[0]) < -0.01 and a.y > -5.0: var l := a.distance_to(b); sum += l; L.append([a, b, (nn + e[0]).normalized(), sum])
	if L.is_empty(): return
	for i in n:
		var x := rng.randf() * sum; var e: Array = L[0]; for q: Array in L: if q[3] >= x: e = q; break
		var r := lerpf(r0, r1, pow(rng.randf(), 2.5)); r = minf(r, (e[0] as Vector3).distance_to(e[1]) * 0.6 + r0); var p: Vector3 = (e[0] as Vector3).lerp(e[1], rng.randf()); var T := PackedVector3Array(); var R := {}
		var along := ((e[1] as Vector3) - (e[0] as Vector3)).normalized(); var z: Vector3 = e[2]; var bs := Basis(along, z.cross(along).normalized(), z) * Basis.from_scale(Vector3(rng.randf_range(1.0, 2.6), rng.randf_range(0.7, 1.2), 0.75) * r)
		var ico := _ico(); for q: Vector3 in ico: if not R.has(q): R[q] = q * rng.randf_range(0.72, 1.20)
		for q: Vector3 in ico: T.append(R[q])
		_mesh(_outward(T), CSGShape3D.OPERATION_SUBTRACTION, "break", to, Transform3D(bs, p + z * r * 0.28))
static var _icos: Array = []
static func _ico() -> Array:
	if _icos.size(): return _icos
	var t := (1.0 + sqrt(5.0)) / 2.0; var V := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var a: Vector3 = V[f[0]].normalized(); var b: Vector3 = V[f[1]].normalized(); var c: Vector3 = V[f[2]].normalized(); var ab := (a + b).normalized().snapped(Vector3.ONE * 1e-5); var bc := (b + c).normalized().snapped(Vector3.ONE * 1e-5); var ca := (c + a).normalized().snapped(Vector3.ONE * 1e-5)
		_icos.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
	return _icos

## One mesh out of what the modeller hands back: flat faces, breaks smoothed, COLOR.r which kind of face, COLOR.g a number of its own for each plane.
func _gather(c: CSGCombiner3D) -> ArrayMesh:
	var m: ArrayMesh = c.bake_static_mesh(); var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var S := {}
	for s in m.get_surface_count():
		var ar := m.surface_get_arrays(s); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var x: Variant = ar[Mesh.ARRAY_INDEX]; var name_ := (m.surface_get_material(s).resource_name if m.surface_get_material(s) else "stone"); var tag := TAGS.find(name_) / 3.0
		if x != null and (x as PackedInt32Array).size(): var o := PackedVector3Array(); for i: int in x: o.append(v[i]); v = o
		for i in range(0, v.size(), 3):
			var nn := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]); if nn.length() < 1e-5: continue
			var un := nn.normalized(); var id := fposmod(un.dot(Vector3(3.7, 11.3, 7.1)) + roundf(un.dot(v[i])) * 0.377, 1.0)
			for q in 3: V.append(v[i + q]); N.append(un); C.append(Color(tag, id, 0, 1))
			if name_ == "break": for q in 3: var k := v[i + q].snapped(Vector3.ONE * 0.05); S[k] = (S.get(k, Vector3.ZERO) as Vector3) + nn
	for i in V.size(): if absf(C[i].r - 2.0 / 3.0) < 0.01: var sm: Vector3 = S[V[i].snapped(Vector3.ONE * 0.05)]; sm = sm.normalized(); if sm.dot(N[i]) > 0.55: N[i] = sm
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return r

func _finish(c: CSGCombiner3D, what: String) -> ArrayMesh:
	await process_frame; var w: Array = c.get_meta("wear", [60, 2.0, 9.0]); _chips(_gather(c), c, w[0], w[1], w[2]); await process_frame; await process_frame
	var m := _gather(c); var st := SurfaceTool.new(); st.create_from(m, 0); st.index(); m = st.commit(); ResourceSaver.save(m, OUT + what + ".res", ResourceSaver.FLAG_COMPRESS); return m

## How much of the sky each place round a ruin can see, in a small block of numbers that the picture reads.
func _occlude(m: ArrayMesh, what: String) -> void:
	var body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(m.get_faces()); cs.shape = sh; body.add_child(cs); root.add_child(body)
	await physics_frame; await physics_frame
	var bb := m.get_aabb(); var cell := maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) / 72.0; bb = bb.grow(cell * 1.5); var D := Vector3i((bb.size / cell).ceil()); var space := root.world_3d.direct_space_state; var reach := cell * 26.0; var dirs := []
	var floats := what.get_slice("_", 0) in ["shard", "world"] # no ground under these: the light comes from below as well
	for i in 30: var y := 1.0 - (i + 0.5) / 30.0 * (2.0 if floats else 1.55); var a := i * 2.39996; var r := sqrt(1.0 - y * y); dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var G := PackedFloat32Array(); G.resize(D.x * D.y * D.z); var q := PhysicsRayQueryParameters3D.new(); q.hit_back_faces = true; var all := 0.0; for d: Vector3 in dirs: all += 0.45 + maxf(d.y, 0.0)
	for z in D.z: for y in D.y: for x in D.x:
		var p := bb.position + (Vector3(x, y, z) + Vector3.ONE * 0.5) * cell; var sum := 0.0; var in_ := 0; var i := (z * D.y + y) * D.x + x; q.from = p
		if p.y < -cell * 2.0 and not floats: G[i] = 0.25; continue
		for d: Vector3 in dirs:
			q.to = p + d * reach; var h := space.intersect_ray(q); var w := 0.45 + maxf(d.y, 0.0)
			if h.is_empty(): sum += w * (0.5 if d.y < 0.0 and p.y + d.y * reach < 0.0 and not floats else 1.0)
			elif (h.normal as Vector3).dot(d) > 0.0: in_ += 1
			else: sum += w * pow(p.distance_to(h.position) / reach, 1.5) * 0.8
		G[i] = -1.0 if in_ > 11 else sum / all
	for pass_ in 3: # what lies inside the stone takes the light of the air next to it
		var H := G.duplicate()
		for z in D.z: for y in D.y: for x in D.x:
			var i := (z * D.y + y) * D.x + x; if G[i] >= 0.0: continue
			var s := 0.0; var n := 0
			for o: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]: var u := Vector3i(x, y, z) + o; if u.x >= 0 and u.y >= 0 and u.z >= 0 and u.x < D.x and u.y < D.y and u.z < D.z: var g := G[(u.z * D.y + u.y) * D.x + u.x]; if g >= 0.0: s += g; n += 1
			if n: H[i] = s / n
		G = H
	var im: Array[Image] = []
	for z in D.z:
		var b := PackedByteArray(); b.resize(D.x * D.y); for i in D.x * D.y: b[i] = clampi(int(maxf(G[z * D.x * D.y + i], 0.12) * 255.0), 0, 255)
		im.append(Image.create_from_data(D.x, D.y, false, Image.FORMAT_L8, b))
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_L8, D.x, D.y, D.z, false, im); t.set_meta("from", bb.position); t.set_meta("size", Vector3(D) * cell); ResourceSaver.save(t, OUT + what + "_ao.res", ResourceSaver.FLAG_COMPRESS); body.free()

# ---------------------------------------------------------------- the pieces

## A colossal slab on edge, with its thinner twin standing off it. 560 m and more, most of it meant to go into a mountain.
func _sill(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [90, 2.5, 13.0])
	var make := func(to: Node) -> void:
		poly(to, [Vector2(-84, -120), Vector2(80, -120), Vector2(66, 372), Vector2(40, 540), Vector2(-46, 470), Vector2(-62, 250), Vector2(-78, 232)], -19, 19)
		poly(to, [Vector2(-52, -120), Vector2(92, -120), Vector2(84, 236), Vector2(58, 262), Vector2(50, 388), Vector2(-40, 340)], -44, -34)                       # the twin
		for e: Array in [[-22.0, 60.0, 30.0], [34.0, 148.0, 18.0], [-10.0, 236.0, 22.0], [18.0, 318.0, 16.0]]: box(to, Vector3(e[0], e[1], -27), Vector3(e[2], 13, 26))          # what holds them apart
		poly(to, [Vector2(-16, 40), Vector2(4, 40), Vector2(4, 300), Vector2(14, 316), Vector2(14, 452), Vector2(-4, 436), Vector2(-4, 330), Vector2(-16, 314)], 6, 30, "cut", true) # a channel that steps aside
		poly(to, [Vector2(-12, 118), Vector2(0, 118), Vector2(0, 214), Vector2(-12, 196)], -60, 30, "cut", true)
		box(to, Vector3(-66, 120, 19), Vector3(9, 420, 9), "cut", true); box(to, Vector3(30, 200, 19), Vector3(3.2, 640, 7), "steel", true); box(to, Vector3(37, 200, 19), Vector3(3.2, 640, 4), "steel", true)
		row(to, Transform3D(Basis(), Vector3(54, 30, 19)), 7, 26.0, 15.0, 11.0, 20.0)
		row(to, Transform3D(Basis(Vector3.UP, PI), Vector3(40, 40, -44)), 4, 34.0, 20.0, 13.0, 7.0)
		for y: float in [22.0, 92.0, 103.0, 121.0, 210.0, 228.0, 347.0]: box(to, Vector3(-38, y, 19), Vector3(34, 2.2, 5.0), "steel", true)
		box(to, Vector3(-44, 401, 0), Vector3(60, 22, 90), "cut", true, Vector3(0, 0, 0.12))
		snap(to, Vector3(34, 486, 0), Vector3(0.75, 0.65, 0.2), 360.0, 0.05, false, 4.0)
	shear(c, make, Vector3(0, 292, 0), Vector3(0.24, 1, 0.1), 420.0, Transform3D(Basis(Vector3(0, 0, 1), -0.035) * Basis(Vector3.RIGHT, 0.03), Vector3(13, 7, 5)), 0.045, 1.0)

## An immense beam on two unequal legs, most of it out over nothing, and a slab hung from its far end that is taller than the beam.
func _yoke(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [90, 2.0, 10.0])
	mass(c, Vector3(-96, -60, 0), Vector2(74, 104), Vector2(50, 82), 290.0, Vector2(6, 0)); mass(c, Vector3(26, -60, 6), Vector2(46, 66), Vector2(30, 54), 290.0, Vector2(-6, -4)); mass(c, Vector3(26, -60, -47), Vector2(46, 10), Vector2(30, 8), 262.0, Vector2(-6, 2))
	var make := func(to: Node) -> void:
		poly(to, [Vector2(-148, 206), Vector2(-140, 318), Vector2(318, 306), Vector2(318, 246), Vector2(120, 236), Vector2(92, 210), Vector2(60, 196), Vector2(-60, 196)], -37, 37)
		poly(to, [Vector2(232, 340), Vector2(300, 336), Vector2(286, 96), Vector2(246, 124)], -50, 30); poly(to, [Vector2(310, 322), Vector2(322, 322), Vector2(312, 150), Vector2(304, 156)], -44, 22)      # what hangs from the end, and its twin
		poly(to, [Vector2(-132, 314), Vector2(-124, 342), Vector2(196, 330), Vector2(196, 306)], -26, -14); box(to, Vector3(80, 322, 14), Vector3(250, 30, 16), "cut", true, Vector3(0, 0, -0.026))
		box(to, Vector3(150, 272, 37), Vector3(300, 9, 16), "cut", true, Vector3(0, 0, -0.026)); box(to, Vector3(40, 258, 37), Vector3(200, 2.5, 9), "steel", true, Vector3(0, 0, -0.026)); box(to, Vector3(262, 226, 30), Vector3(14, 190, 22), "cut", true); box(to, Vector3(280, 210, 30), Vector3(3, 260, 12), "steel", true)
		poly(to, [Vector2(-122, 226), Vector2(-60, 226), Vector2(-50, 244), Vector2(-50, 292), Vector2(-122, 292)], 10, 60, "cut", true); poly(to, [Vector2(-110, 234), Vector2(-76, 234), Vector2(-66, 250), Vector2(-66, 282), Vector2(-110, 282)], -60, 60, "cut", true)
		box(to, Vector3(176, 236, 0), Vector3(96, 26, 44), "cut", true); box(to, Vector3(-6, 318, 0), Vector3(36, 34, 120), "cut", true)
		row(to, Transform3D(Basis(Vector3.UP, PI), Vector3(60, 262, -37)) * Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), Vector3.ZERO), 4, 20.0, 15.0, 10.0, 16.0)
	shear(c, make, Vector3(132, 262, 0), Vector3(1, 0.22, 0.12), 420.0, Transform3D(Basis(Vector3(0, 0, 1), -0.030), Vector3(5, -7, 3)), 0.04, 2.0)
	box(c, Vector3(-98, 90, 50), Vector3(16, 190, 26), "cut", true); box(c, Vector3(-74, 60, 52), Vector3(4, 250, 20), "steel", true); box(c, Vector3(-128, 120, 4), Vector3(26, 150, 34), "cut", true); box(c, Vector3(20, 60, 36), Vector3(9, 170, 14), "cut", true)
	poly(c, [Vector2(-40, -70), Vector2(-16, -70), Vector2(-26, 92), Vector2(-44, 60)], -40, 52, "stone")                                                   # a third leg that never got there, or did not stay
	snap(c, Vector3(270, 128, -8), Vector3(-0.35, -1, 0.2), 300.0, 0.06, false, 5.0)

## Blades in a rank, sunk to different depths, a channel running through all of them at one height.
func _comb(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [110, 1.5, 8.0]); var S := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3.ZERO)
	var H := [150, 236, 212, 268, 180, 246, 128]; var X := [-96, -66, -30, 0, 36, 60, 102]
	for i in 7:
		var h: float = H[i]; var t := 6.0 if i % 2 else 10.0; var k := CSGCombiner3D.new(); c.add_child(k); var back := -62.0 - 10.0 * (i % 3); var d := S.translated(Vector3(X[i], 0, 0)); if i == 4: d = d * Transform3D(Basis(Vector3.UP, 0.05) * Basis(Vector3(0, 0, 1), 0.02), Vector3.ZERO)
		poly(k, [Vector2(back, -60), Vector2(84, -60), Vector2(66 - i * 2.0, h * 0.62), Vector2(40, h * 0.70), Vector2(28, h), Vector2(back + 34, h * 0.93), Vector2(back + 14, h * 0.4)], -t, t, "stone", false, d)
		poly(k, [Vector2(-22, 62), Vector2(14, 62), Vector2(24, 76), Vector2(24, 104), Vector2(-22, 98)], -30, 30, "cut", true, d)
		if i % 2 == 0: poly(k, [Vector2(-34, h * 0.60), Vector2(6, h * 0.66), Vector2(6, h * 0.78), Vector2(-28, h * 0.74)], -3, 30, "steel", true, d)
		row(k, d * Transform3D(Basis(), Vector3(46, 10, t)), 3, 20.0, 12.0, 9.0, 7.0)
		if i in [0, 3, 6]: snap(k, Vector3(X[i], h * [0.72, 0, 0, 0.88, 0, 0, 0.66][i], 8), Vector3(0.3, 1, -0.45 + i * 0.12), 240.0, 0.09, false, i * 3.0)
	mass(c, Vector3(4, -60, 4), Vector2(250, 176), Vector2(226, 150), 84.0); box(c, Vector3(4, 22, 62), Vector3(240, 14, 26), "cut", true); box(c, Vector3(-60, 26, 80), Vector3(44, 60, 40), "cut", true)
	for i in 6: box(c, Vector3(-82 + i * 33.0, 132, -34), Vector3(40, 9, 7), "steel")                                                                       # ties between them

## A trapezoid block with one vast opening right through it, its steps closing in on a hole that is not round, not square and not in the middle.
func _bore(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [120, 2.5, 14.0])
	var make := func(to: Node) -> void:
		mass(to, Vector3(0, -70, 0), Vector2(424, 200), Vector2(262, 126), 340.0, Vector2(18, -8)); mass(to, Vector3(214, -70, -12), Vector2(26, 170), Vector2(18, 120), 250.0, Vector2(-50, 0))
		var hole := [Vector2(-46, 52), Vector2(22, 52), Vector2(58, 84), Vector2(58, 138), Vector2(30, 176), Vector2(30, 226), Vector2(6, 226), Vector2(6, 184), Vector2(-46, 166), Vector2(-66, 122), Vector2(-66, 84)]
		for e: Array in [[1.55, 62.0], [1.30, 44.0], [1.12, 24.0], [0.84, -200.0]]:
			var L: Array = hole.map(func(p: Vector2) -> Vector2: return (p - Vector2(-4, 118)) * float(e[0]) + Vector2(-4, 118))
			if float(e[0]) > 1.4: L = [Vector2(-110, 30), Vector2(40, 30), Vector2(88, 66), Vector2(88, 158), Vector2(52, 214), Vector2(-70, 214), Vector2(-110, 150)]
			poly(to, L, e[1], 140, "cut" if float(e[0]) != 1.12 else "steel", true)
		for x: float in [-168.0, -146.0, 112.0, 126.0, 158.0]: poly(to, [Vector2(x - 5, -20), Vector2(x + 5, -20), Vector2(x * 0.80 + 4, 250), Vector2(x * 0.80 - 4, 250)], 50 if x < 0.0 else 40, 140, "cut", true)
		box(to, Vector3(-60, 262, 0), Vector3(40, 46, 300), "cut", true); box(to, Vector3(70, 270, 20), Vector3(90, 30, 60), "cut", true); box(to, Vector3(0, 6, 90), Vector3(500, 5, 60), "steel", true)
		for s: float in [-1.0, 1.0]: row(to, Transform3D(Basis(Vector3.RIGHT, -0.11) , Vector3(s * 96 + 6, 196, 70)), 2, 14.0, 20.0, 12.0, 24.0)
		row(to, Transform3D(Basis(Vector3.UP, PI), Vector3(-90, 20, -78)), 5, 20.0, 24.0, 15.0, 40.0)
	shear(c, make, Vector3(96, 130, 0), Vector3(0.92, 0.38, 0.12), 520.0, Transform3D(Basis(Vector3(0, 0, 1), -0.05), Vector3(16, -22, 7)), 0.05, 6.0)

## Three terraces with leaning walls, seven hundred metres of them, cut by recesses nobody can reach.
func _bank(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [140, 3.0, 16.0])
	mass(c, Vector3(0, -60, 0), Vector2(740, 380), Vector2(664, 310), 124.0, Vector2(0, -8)); mass(c, Vector3(-36, 60, -24), Vector2(560, 250), Vector2(508, 204), 62.0, Vector2(-8, -8)); mass(c, Vector3(-70, 118, -36), Vector2(360, 170), Vector2(300, 126), 78.0, Vector2(-14, -6)); mass(c, Vector3(148, 118, -30), Vector2(60, 150), Vector2(40, 130), 118.0, Vector2(4, 0))
	mass(c, Vector3(0, -60, 196), Vector2(620, 16), Vector2(590, 12), 92.0, Vector2(0, -20))                                                                   # the twin, out in front
	var x := -330.0; var i := 0
	while x < 320.0:
		var w: float = [18.0, 34.0, 12.0, 46.0, 22.0][i % 5]; var y: float = [-20.0, 8.0, -30.0, 14.0, 4.0][(i * 2) % 5]; mass(c, Vector3(x + w * 0.5, y, 190), Vector2(w, 110), Vector2(w * 0.86, 110), 44.0 - y * 0.4, Vector2(0, -14), "cut", true)
		if i % 3 == 1: poly(c, [Vector2(x - 8, 70), Vector2(x + 20, 70), Vector2(x + 20, 104), Vector2(x, 112)], 62, 160, "cut", true)
		x += w + [14.0, 9.0, 24.0][i % 3]; i += 1
	hexa(c, [Vector3(36, -30, 260), Vector3(36, 122, -60), Vector3(92, 122, -60), Vector3(92, -30, 260), Vector3(30, 300, 260), Vector3(30, 300, -60), Vector3(98, 300, -60), Vector3(98, 300, 260)], "cut", true)         # a trench that climbs to the third terrace
	for q in 5: box(c, Vector3(-210 + q * 62.0, 158, 60), Vector3(26, 40 + (q % 2) * 16, 70), "cut", true)
	box(c, Vector3(-60, 205, -36), Vector3(190, 34, 30), "cut", true); box(c, Vector3(-150, 196, -36), Vector3(34, 60, 90), "cut", true)
	for z: float in [22.0, 46.0]: box(c, Vector3(0, z, 180), Vector3(800, 2.4, 66), "steel", true)
	snap(c, Vector3(292, 34, 60), Vector3(0.9, 0.42, 0.5), 620.0, 0.05, false, 3.0)

## Floors, piers and a hole down the middle: a building with nothing in it and no sign that there ever was. Sixteen metres to the storey.
func _hollow(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [150, 1.2, 7.0])
	var make := func(to: Node) -> void:
		for s in 11:
			var y := -32.0 + s * 17.0; var k := 1.0 - s * 0.026; var out := 9.0 if s in [5, 8] else 0.0
			box(to, Vector3(out * 0.5, y, 0), Vector3(168 * k + out, 4.2, 112 * k), "stone")
			if s == 10: break
			for ix in 6:
				if s in [4, 5] and ix in [2, 3]: continue
				for iz in 4: if not (ix in [1, 4] and iz in [1, 2] and s % 2): mass(to, Vector3((-70 + ix * 28.0) * k, y, (-46 + iz * 30.6) * k), Vector2(9.0, 7.0), Vector2(7.6, 6.0), 17.5)
			if s % 3 == 1: box(to, Vector3(-30, y + 8.5, -44 * k), Vector3(74, 14, 5))                                                             # a wall here and there
			if s % 4 == 2: box(to, Vector3(46, y + 8.5, 50 * k), Vector3(40, 14, 4))
		for s: float in [-1.0, 1.0]: poly(to, [Vector2(-78, -60), Vector2(-52, -60), Vector2(-60, 152), Vector2(-74, 152)], s * 52 - 4, s * 52 + 4); poly(to, [Vector2(92, -60), Vector2(104, -60), Vector2(88, 118), Vector2(80, 118)], s * 30 - 5, s * 30 + 5)
		mass(to, Vector3(8, -60, -4), Vector2(38, 40), Vector2(32, 34), 236.0); box(to, Vector3(8, 70, -4), Vector3(22, 300, 24), "cut", true); for s in 9: box(to, Vector3(8, -20 + s * 17.0, 16), Vector3(12, 9, 14), "cut", true)
		box(to, Vector3(-36, 90, 10), Vector3(40, 130, 46), "cut", true); box(to, Vector3(60, 104, -60), Vector3(70, 24, 70), "cut", true)
		for s in 10: box(to, Vector3(0, -32 + s * 17.0, 54), Vector3(190, 1.2, 8), "steel", true)
	var kit := CSGCombiner3D.new(); c.add_child(kit); shear(kit, make, Vector3(38, 80, 0), Vector3(0.96, 0.22, 0.1), 330.0, Transform3D(Basis(Vector3(0, 0, 1), -0.07) * Basis(Vector3.UP, 0.02), Vector3(9, -10, 3)), 0.05, 2.0)
	snap(c, Vector3(-58, 128, 20), Vector3(-0.62, 0.75, 0.35), 330.0, 0.10, false, 7.0)

## What is left of an arch: six straight pieces to a half circle, ribs down its back, broken off where it was highest.
func _span(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [110, 2.5, 12.0]); var A := []; var B := []; var R := [Vector2(300, 244), Vector2(238, 176)]
	for i in 8: var a := PI - i * PI / 7.0; A.append(Vector2(cos(a) * R[0].x, sin(a) * R[0].y)); B.append(Vector2(cos(a) * R[1].x + 6, sin(a) * R[1].y))
	var k := CSGCombiner3D.new(); c.add_child(k)
	for i in 7: var L := [A[i], A[i + 1], B[i + 1], B[i]]; poly(k, L, -40, 40)
	for e: Array in [[-1, -300], [1, 300]]: mass(k, Vector3(float(e[1]) * 0.90, -140, 0), Vector2(128, 150), Vector2(66, 92), 190.0, Vector2(-e[0] * 2.0, 0))
	for z: float in [-22.0, 6.0, 24.0]:
		var wide := 7.0 if z != 6.0 else 13.0
		for i in 7: var a0: Vector2 = (A[i] as Vector2).lerp(B[i], -0.1); var a1: Vector2 = (A[i + 1] as Vector2).lerp(B[i + 1], -0.1); var b0: Vector2 = (A[i] as Vector2).lerp(B[i], 0.26); var b1: Vector2 = (A[i + 1] as Vector2).lerp(B[i + 1], 0.26); poly(k, [a0, a1, b1, b0], z - wide * 0.5, z + wide * 0.5, "cut", true)
	for i: int in [0, 5]: var p: Vector2 = ((A[i] as Vector2) + (A[i + 1] as Vector2) + (B[i] as Vector2) + (B[i + 1] as Vector2)) * 0.25; var d: Vector2 = (A[i + 1] as Vector2) - (A[i] as Vector2); for s: float in [-1.0, 1.0]: row(k, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(p.x, p.y, s * 40)) * Transform3D(Basis(Vector3(0, 0, 1), d.angle() * s), Vector3(-40, 4, 0)) * Transform3D(Basis(Vector3(0, 0, 1), -PI / 2), Vector3.ZERO), 3, 6.0, 17.0, 9.0, 16.0)
	for i in 7: var m0: Vector2 = (A[i] as Vector2).lerp(B[i], 0.52); var m1: Vector2 = (A[i + 1] as Vector2).lerp(B[i + 1], 0.52); var l0: Vector2 = (A[i] as Vector2).lerp(B[i], 0.60); var l1: Vector2 = (A[i + 1] as Vector2).lerp(B[i + 1], 0.60); for z: float in [-43.0, 37.0]: poly(k, [m0, m1, l1, l0], z, z + 6.0, "steel", true)
	var gone := CSGCombiner3D.new(); gone.operation = CSGShape3D.OPERATION_SUBTRACTION; c.add_child(gone); box(gone, Vector3(118, 260, 0), Vector3(420, 520, 400), "break"); snap(gone, Vector3(16, 200, 0), Vector3(-1, -0.05, 0.28), 720.0, 0.05, false, 1.0); snap(gone, Vector3(196, 92, 0), Vector3(0.55, -1, 0.15), 720.0, 0.05, false, 5.0)
	var core := CSGCombiner3D.new(); c.add_child(core) # the plates inside held on longer than the stone round them
	for z: float in [-19.0, 15.0]:
		for i in 7: poly(core, [(A[i] as Vector2).lerp(B[i], 0.34), (A[i + 1] as Vector2).lerp(B[i + 1], 0.34), (A[i + 1] as Vector2).lerp(B[i + 1], 0.86), (A[i] as Vector2).lerp(B[i], 0.86)], z, z + 5.0, "steel")
	var off := CSGCombiner3D.new(); off.operation = CSGShape3D.OPERATION_SUBTRACTION; core.add_child(off); box(off, Vector3(170, 260, 0), Vector3(320, 520, 400), "steel"); snap(off, Vector3(66, 200, 0), Vector3(-1, 0.25, -0.5), 720.0, 0.05, false, 8.0); snap(off, Vector3(212, 92, 0), Vector3(0.45, -1, -0.2), 720.0, 0.05, false, 9.0)

## A tower for wet ground: two leaves and a slot, windows that are none.
func _needle(c: CSGCombiner3D, _w: String) -> void:
	c.set_meta("wear", [90, 0.9, 5.0])
	var make := func(to: Node) -> void:
		mass(to, Vector3(-11, -40, 0), Vector2(26, 40), Vector2(15, 27), 262.0, Vector2(3, 2)); mass(to, Vector3(13, -40, -3), Vector2(15, 34), Vector2(9, 21), 214.0, Vector2(-4, 0)); mass(to, Vector3(27, -40, 0), Vector2(5, 30), Vector2(4, 18), 128.0, Vector2(-6, 0))
		for y: float in [8.0, 46.0, 74.0, 118.0, 150.0]: box(to, Vector3(3, y, -2), Vector3(18, 5.5, 17))
		for y: float in [34.0, 131.0]: mass(to, Vector3(-8, y, 15), Vector2(20, 18), Vector2(22, 34), 14.0, Vector2(0, 6)); 
		box(to, Vector3(-13, 90, 19), Vector3(6, 176, 14), "cut", true); box(to, Vector3(-20, 120, 0), Vector3(12, 60, 9), "cut", true); row(to, Transform3D(Basis(), Vector3(-5, 20, 17)), 6, 12.0, 5.0, 4.0, 12.0); row(to, Transform3D(Basis(Vector3.UP, PI), Vector3(-10, 10, -16)), 7, 10.0, 8.0, 5.0, 9.0)
		box(to, Vector3(-9, 196, 0), Vector3(30, 9, 11), "cut", true)
	shear(c, make, Vector3(0, 104, 0), Vector3(-0.2, 1, 0.25), 130.0, Transform3D(Basis(Vector3(0, 0, 1), 0.06) * Basis(Vector3.RIGHT, 0.03), Vector3(-5, 1, 2)), 0.06, 3.0)
	snap(c, Vector3(-2, 206, 0), Vector3(0.5, 0.8, 0.2), 120.0, 0.09, false, 2.0)

## Pieces that came off something and never came down: smooth where it was built, rough where it broke.
func _shard(c: CSGCombiner3D, w: String) -> void:
	c.set_meta("wear", [60, 1.5, 9.0]); var v := "abc".find(w.get_slice("_", 1)); var k := CSGCombiner3D.new(); c.add_child(k)
	match v:
		0: _bank(k, ""); k.position = Vector3(20, -96, -40)
		1: _hollow(k, ""); k.position = Vector3(20, -84, 0)
		2: _sill(k, ""); k.transform = Transform3D(Basis(Vector3(0, 0, 1), 1.35), Vector3(210, -6, 0))
	var R: Vector3 = [Vector3(150, 62, 96), Vector3(74, 52, 58), Vector3(120, 52, 40)][v]; var salt := v * 11.0
	for e: Array in [[Vector3(1, 0.1, 0.2), R.x], [Vector3(-1, -0.2, 0.15), R.x], [Vector3(0.1, -1, 0.1), R.y], [Vector3(0.1, -0.5, 1), R.z], [Vector3(-0.1, -0.4, -1), R.z], [Vector3(0.7, -0.7, 0.1), R.y * 1.25], [Vector3(-0.6, -0.8, -0.1), R.y * 1.2]]: var d: Vector3 = (e[0] as Vector3).normalized(); salt += 2.0; snap(c, d * float(e[1]), d, 760.0, 0.035, false, salt, 64)

## A planetoid: so much of it came to rest in one place that it pulls. Broken stone in the middle, and whatever fell towards it stuck in from every side.
func _world(c: CSGCombiner3D, w: String) -> void:
	c.set_meta("wear", [150, 2.0, 10.0]); var v := 0 if w.ends_with("a") else 1; var T := PackedVector3Array(); var at := {}; var F: Array = []
	for i in range(0, _ico().size(), 3): # the lump itself: an icosahedron cut up twice more, and pushed about
		var a: Vector3 = _ico()[i]; var b: Vector3 = _ico()[i + 1]; var d: Vector3 = _ico()[i + 2]; F.append([a, b, d])
	for pass_ in 2:
		var G: Array = []; for f: Array in F: var ab: Vector3 = ((f[0] + f[1]) as Vector3).normalized().snapped(Vector3.ONE * 1e-5); var bc: Vector3 = ((f[1] + f[2]) as Vector3).normalized().snapped(Vector3.ONE * 1e-5); var ca: Vector3 = ((f[2] + f[0]) as Vector3).normalized().snapped(Vector3.ONE * 1e-5); G.append_array([[f[0], ab, ca], [f[1], bc, ab], [f[2], ca, bc], [ab, bc, ca]])
		F = G
	for f: Array in F: for q: Vector3 in f:
		if not at.has(q): at[q] = q * Vector3(104, 86, 98) * (1.0 + 0.26 * nz.get_noise_3d(q.x * 1.1, q.y * 1.1, q.z * 1.1 + v * 9.0) + 0.16 * (0.5 - absf(nz.get_noise_3d(q.x * 2.9, q.y * 2.9, q.z * 2.9 + v * 9.0)) * 2.0) + 0.05 * nz.get_noise_3d(q.x * 9.0, q.y * 9.0, q.z * 9.0))
		T.append(at[q])
	_mesh(_outward(T), CSGShape3D.OPERATION_UNION, "break", c)
	var whole: Array = [["_hollow", Vector3(-0.35, 0.95, 0.1), 74.0, 0.58, 0.4], ["_yoke", Vector3(0.95, 0.25, 0.25), 84.0, 0.30, 1.2], ["_sill", Vector3(0.1, -0.4, 0.95), 40.0, 0.26, 0.3]] if v == 0 else [["_needle", Vector3(0.25, 1.0, 0.0), 86.0, 0.80, 0.2], ["_comb", Vector3(-0.9, 0.35, 0.3), 76.0, 0.50, 0.9], ["_bore", Vector3(0.6, -0.2, 0.85), 70.0, 0.34, 2.0]]
	for e: Array in whole:
		var up: Vector3 = (e[1] as Vector3).normalized(); var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); var k := CSGCombiner3D.new(); c.add_child(k); call(e[0], k, ""); k.transform = Transform3D((Basis(x, up, x.cross(up)) * Basis(Vector3.UP, e[4])).scaled_local(Vector3.ONE * float(e[3])), up * float(e[2]))
	for i in 17: # slabs and stumps, standing off it the way each of them came down
		var y := 1.0 - 2.0 * (i + 0.5) / 17.0; var a := i * 2.39996 + v * 1.1; var up := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)); var x := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized(); var h: float = [46.0, 88.0, 30.0, 64.0, 112.0][(i * 3 + v) % 5]; var f := Vector2([34.0, 52.0, 70.0, 24.0][i % 4], [22.0, 14.0, 40.0, 30.0, 12.0][i % 5])
		var xf := Transform3D(Basis(x, up, x.cross(up)) * Basis(Vector3.UP, [0.0, 0.3, 1.57, 1.2][i % 4]) * Basis(Vector3.RIGHT, rng.randf_range(-0.32, 0.32)), up * 58.0); mass(c, Vector3.ZERO, f, f * Vector2(0.78, 0.82), h, Vector2(rng.randf_range(-6, 6), 0), "stone", false, xf)
		if i % 2 == 0: mass(c, Vector3(f.x * 0.62, 0, 0), Vector2(5, f.y * 0.9), Vector2(4, f.y * 0.7), h * 0.82, Vector2(-f.x * 0.08, 0), "stone", false, xf)
		if h > 60.0: row(c, xf * Transform3D(Basis(), Vector3(-f.x * 0.14, 50.0, f.y * 0.44)), 3, 9.0, 7.0, 4.5, 9.0)
	for e: Array in ([[14.0, 0.0, 292.0, 120.0, 8.0], [-26.0, 0.5, 236.0, 150.0, 12.0]] if v == 0 else [[-6.0, 0.9, 310.0, 96.0, 10.0], [34.0, 0.2, 190.0, 140.0, 7.0]]): # the great floors, still level with each other after all this time
		var k := CSGCombiner3D.new(); c.add_child(k); box(k, Vector3.ZERO, Vector3(e[2], e[4], e[3])); box(k, Vector3(float(e[2]) * 0.16, 0, float(e[3]) * 0.42), Vector3(float(e[2]) * 0.34, 60, 26), "cut", true); k.transform = Transform3D(Basis(Vector3.UP, e[1]), Vector3(0, e[0], 0))
		for s: float in [-1.0, 1.0]: snap(k, Vector3(s * float(e[2]) * 0.44, 0, 0), Vector3(s, 0.1, 0.3 * s), 380.0, 0.06, false, float(e[0]) + s * 3.0)
