extends SceneTree
## Dev only: the towers of the Vesper Spires (models/SM_Horn_<a..d>.res and a coarse copy to bump into). They flow into the ground and into each
## other, so they are drawn as one field and skinned (surface nets), not put together from pieces.
## godot --headless --path . --script dev/forge_spires.gd -- [a]
const F3 := 0.0
## h: height in metres. cell: size of the net. wide, deep: half sizes of the blade against h. edge: where its straight side stands. arms: [points [x, y, z, radius]].
## slit: the open front: [foot, top, half width, how far across]. cut: [height, how far] a step in the straight side.
const V := {
	"a": {h = 46.0, wide = 0.098, deep = 0.060, edge = 0.120, flare = 0.185, slit = [0.02, 0.83, 0.040, 0.050], arms = [[[0.02, 0.50, 0.0, 0.052], [-0.10, 0.385, 0.0, 0.044], [-0.25, 0.300, 0.0, 0.036], [-0.40, 0.225, 0.0, 0.034], [-0.52, 0.120, 0.0, 0.040], [-0.60, -0.02, 0.0, 0.062], [-0.64, -0.16, 0.0, 0.080]], [[-0.02, 0.10, 0.0, 0.052], [-0.20, 0.085, 0.0, 0.030], [-0.36, 0.085, 0.0, 0.024], [-0.50, 0.060, 0.0, 0.036], [-0.60, -0.02, 0.0, 0.050]]], bones = 0.0},
	"b": {h = 36.0, wide = 0.120, deep = 0.078, edge = 0.140, flare = 0.170, slit = [0.06, 0.93, 0.052, 0.074], arms = [], bones = 1.0},
	"c": {h = 58.0, wide = 0.066, deep = 0.044, edge = 0.075, flare = 0.150, slit = [0.05, 0.42, 0.022, 0.024], cut = [0.50, 0.040], arms = [[[0.0, 0.26, 0.0, 0.040], [-0.10, 0.190, 0.0, 0.030], [-0.19, 0.130, 0.0, 0.028], [-0.26, 0.060, 0.0, 0.034], [-0.30, -0.08, 0.0, 0.050]], [[0.02, 0.20, 0.0, 0.034], [0.10, 0.130, 0.02, 0.028], [0.18, 0.070, 0.04, 0.030], [0.24, -0.08, 0.05, 0.046]]], bones = 0.5},
	"d": {h = 27.0, wide = 0.130, deep = 0.095, edge = 0.150, flare = 0.230, slit = [0.04, 0.72, 0.056, 0.070], arms = [[[0.03, 0.42, 0.0, 0.060], [0.16, 0.330, 0.0, 0.046], [0.30, 0.235, 0.0, 0.044], [0.40, 0.100, 0.0, 0.052], [0.45, -0.10, 0.0, 0.076]]], bones = 0.6}}
var D: Dictionary; var busy := true; var n := 0
func _process(_d: float) -> bool: n += 1; return n > 3 and not busy
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	for k: String in V: if a.is_empty() or a[0] == k: D = V[k]; make(k, 0.62 if D.h > 40.0 else 0.50, ""); make(k, 1.5, "_hit")
	busy = false
static func smin(a: float, b: float, k: float) -> float: var h := maxf(k - absf(a - b), 0.0) / k; return minf(a, b) - h * h * k * 0.25
static func smax(a: float, b: float, k: float) -> float: return -smin(-a, -b, k)
static func cone(p: Vector3, a: Array, b: Array) -> float: # a limb between two points, thicker at one end; a little flat
	var A := Vector3(a[0], a[1], a[2]); var B := Vector3(b[0], b[1], b[2]); var d := B - A; var t := clampf((p - A).dot(d) / d.length_squared(), 0.0, 1.0); return ((p - A - d * t) * Vector3(1, 1, 0.80)).length() - lerpf(a[3], b[3], smoothstep(0.0, 1.0, t))
func mid(y: float) -> Array: # the blade at a height: [middle, half width, half depth]
	var t := clampf(y, 0.0, 1.0); var body := pow(maxf(0.0, 1.0 - pow(t, 2.1)), 0.72); var fl := pow(maxf(0.0, 1.0 - y / 0.40), 2.3); var w: float = D.wide * body; var e: float = D.edge - 0.012 * sin(t * PI) - 0.018 * maxf(0.0, t - 0.75)
	if D.has("cut"): e -= float(D.cut[1]) * smoothstep(float(D.cut[0]) - 0.012, float(D.cut[0]) + 0.012, y); w *= lerpf(1.0, 0.80, smoothstep(float(D.cut[0]) - 0.012, float(D.cut[0]) + 0.012, y))
	return [e - w - fl * float(D.flare) * 0.10, w + fl * float(D.flare), float(D.deep) * (0.35 + 0.65 * body) * (1.0 if t < 1.0 else 0.0) + fl * float(D.flare) * 0.62]
var dark := 0.0; var groove := 0.0 # how far from the open side, sideways: the shader draws the edge from it
func field(p: Vector3) -> float: # below zero is inside; p in heights
	var m := mid(p.y); var q := Vector2((p.x - m[0]) / maxf(0.004, m[1]), p.z / maxf(0.004, m[2])); var fluted := 0.0
	if p.y < 0.30 and D.bones > 0.0: var an := atan2(p.z, p.x - m[0]); fluted = float(D.bones) * 0.0085 * pow(absf(sin(an * 7.0)), 0.6) * smoothstep(0.30, 0.10, p.y) * smoothstep(-0.05, 0.05, p.y)
	var d := (pow(pow(absf(q.x), 2.4) + pow(absf(q.y), 2.4), 1.0 / 2.4) - 1.0) * minf(m[1], m[2]) * 0.92 + fluted; d = smax(d, p.y - 0.995, 0.01)
	for l: Array in D.arms:
		var e := 1e9; for i in l.size() - 1: e = minf(e, cone(p, l[i], l[i + 1]))
		d = smin(d, e, 0.085)
	var s: Array = D.slit; var k := clampf((p.y - float(s[0])) / (float(s[1]) - float(s[0])), 0.0, 1.0); var gw: float = float(s[2]) * pow(sin(PI * pow(k, 0.62)), 0.55) if k > 0.0 and k < 1.0 else 0.0; dark = 0.0
	groove = 0.2
	if gw > 0.0:
		var gx: float = float(D.edge) - float(s[3]) - (float(D.cut[1]) if D.has("cut") and p.y > float(D.cut[0]) else 0.0) * 0.8; var g := maxf(absf(p.x - gx) - gw, p.z + float(m[2]) * 0.10); var o := d; d = smax(d, -g, 0.006)
		dark = 1.0 if -g > o - 0.004 and g < 0.010 else 0.0
		groove = absf(p.x - gx) - gw if p.z < 0.0 else 0.2
		if g < 0.0: d = minf(d, maxf(absf(fmod(p.y * float(D.h) / 5.2 + 50.0, 1.0) - 0.5) * 5.2 / float(D.h) - 0.006, absf(p.x - gx) - gw * 0.98) + (0.0 if p.z > -float(m[2]) * 0.44 else 1.0)) # a shelf across it now and then
	return d
func make(k: String, cell: float, tail: String) -> void:
	var t0 := Time.get_ticks_msec(); var h: float = D.h; var lo := Vector3(-0.30, -0.10, -0.24); var hi := Vector3(0.36, 1.02, 0.24)
	for l: Array in D.arms: for q: Array in l: lo.x = minf(lo.x, q[0] - q[3] - 0.03); hi.x = maxf(hi.x, q[0] + q[3] + 0.03)
	lo.x = minf(lo.x, D.edge - D.wide - D.flare * 1.2 - 0.05); hi.x = maxf(hi.x, D.edge + D.flare + 0.02); var c := cell / h; var N := Vector3i(((hi - lo) / c).ceil()) + Vector3i.ONE * 2; var S := PackedFloat32Array(); S.resize(N.x * N.y * N.z)
	for y in N.y: for z in N.z: for x in N.x: S[x + N.x * (z + N.z * y)] = field(lo + Vector3(x, y, z) * c)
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
			if s0: q.reverse()
			I.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var No := PackedVector3Array(); var Co := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var e_ := c * 0.35
	for p in P:
		var g := Vector3(field(p + Vector3(e_, 0, 0)) - field(p - Vector3(e_, 0, 0)), field(p + Vector3(0, e_, 0)) - field(p - Vector3(0, e_, 0)), field(p + Vector3(0, 0, e_)) - field(p - Vector3(0, 0, e_))).normalized(); No.append(g); field(p - g * 0.002); var dk := groove
		var m := mid(p.y); Co.append(Color(0.34, 0.345, 0.50, 0.0)); U.append(Vector2(27, 0.0)); U2.append(Vector2(clampf(dk * h, -3.0, 3.0), atan2(p.z, p.x - m[0])))
	for i in P.size(): P[i] = P[i] * h
	for t in range(0, I.size(), 3): # wound so that it faces out
		var a := P[I[t]]; if (P[I[t + 1]] - a).cross(P[I[t + 2]] - a).dot(No[I[t]] + No[I[t + 1]] + No[I[t + 2]]) > 0.0: var w := I[t + 1]; I[t + 1] = I[t + 2]; I[t + 2] = w
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = No; A[Mesh.ARRAY_COLOR] = Co; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_INDEX] = I; var out: ArrayMesh
	if tail == "": var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A); im.generate_lods(25, 60, []); out = im.get_mesh()
	else: out = ArrayMesh.new(); var B := []; B.resize(Mesh.ARRAY_MAX); B[Mesh.ARRAY_VERTEX] = P; B[Mesh.ARRAY_INDEX] = I; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B)
	ResourceSaver.save(out, "res://models/SM_Horn_%s%s.res" % [k, tail], ResourceSaver.FLAG_COMPRESS); print("FORGE SM_Horn_%s%s %d triangles, %d ms" % [k, tail, I.size() / 3, Time.get_ticks_msec() - t0])
const O := Vector3i.ZERO
const EDGES := [[Vector3i(0, 0, 0), Vector3i(1, 0, 0)], [Vector3i(0, 1, 0), Vector3i(1, 1, 0)], [Vector3i(0, 0, 1), Vector3i(1, 0, 1)], [Vector3i(0, 1, 1), Vector3i(1, 1, 1)], [Vector3i(0, 0, 0), Vector3i(0, 1, 0)], [Vector3i(1, 0, 0), Vector3i(1, 1, 0)], [Vector3i(0, 0, 1), Vector3i(0, 1, 1)], [Vector3i(1, 0, 1), Vector3i(1, 1, 1)], [Vector3i(0, 0, 0), Vector3i(0, 0, 1)], [Vector3i(1, 0, 0), Vector3i(1, 0, 1)], [Vector3i(0, 1, 0), Vector3i(0, 1, 1)], [Vector3i(1, 1, 0), Vector3i(1, 1, 1)]]
