extends SceneTree
## Dev only: the towers of the Vesper Spires (models/SM_Horn_<a..d>.res and a coarse copy to bump into). They flow into the ground and into each
## other, so they are drawn as one field and skinned (surface nets), not put together from pieces.
## Also what lies between them: domes, a saucer with a way up onto its roof, small round tables; and tables of layered rock.
## godot --headless --path . --script dev/forge_spires.gd -- [a]
## h: height in metres. cell: size of the net. wide, deep: half sizes of the blade against h. edge: where its straight side stands. arms: [points [x, y, z, radius]].
## slit: the open front: [foot, top, half width, how far across]. cut: [height, how far] a step in the straight side.
const V := {
	"a": {h = 54.0, wide = 0.098, deep = 0.060, edge = 0.120, flare = 0.185, slit = [0.02, 0.83, 0.040, 0.050], arms = [[[0.02, 0.50, 0.0, 0.052], [-0.10, 0.385, 0.0, 0.044], [-0.25, 0.300, 0.0, 0.036], [-0.40, 0.225, 0.0, 0.034], [-0.52, 0.120, 0.0, 0.040], [-0.60, -0.02, 0.0, 0.062], [-0.64, -0.16, 0.0, 0.080]], [[-0.02, 0.10, 0.0, 0.052], [-0.20, 0.085, 0.0, 0.030], [-0.36, 0.085, 0.0, 0.024], [-0.50, 0.060, 0.0, 0.036], [-0.60, -0.02, 0.0, 0.050]]], bones = 0.0},
	"b": {h = 36.0, wide = 0.120, deep = 0.078, edge = 0.140, flare = 0.170, slit = [0.06, 0.93, 0.052, 0.074], arms = [], bones = 1.0},
	"c": {h = 72.0, wide = 0.066, deep = 0.044, edge = 0.075, flare = 0.150, slit = [0.05, 0.42, 0.022, 0.024], cut = [0.50, 0.040], arms = [[[0.0, 0.26, 0.0, 0.040], [-0.10, 0.190, 0.0, 0.030], [-0.19, 0.130, 0.0, 0.028], [-0.26, 0.060, 0.0, 0.034], [-0.30, -0.08, 0.0, 0.050]], [[0.02, 0.20, 0.0, 0.034], [0.10, 0.130, 0.02, 0.028], [0.18, 0.070, 0.04, 0.030], [0.24, -0.08, 0.05, 0.046]]], bones = 0.5},
	"d": {h = 31.0, wide = 0.130, deep = 0.095, edge = 0.150, flare = 0.230, slit = [0.04, 0.72, 0.056, 0.070], arms = [[[0.03, 0.42, 0.0, 0.060], [0.16, 0.330, 0.0, 0.046], [0.30, 0.235, 0.0, 0.044], [0.40, 0.100, 0.0, 0.052], [0.45, -0.10, 0.0, 0.076]]], bones = 0.6},
	"e": {h = 6.4, wide = 0.230, deep = 0.150, edge = 0.240, flare = 0.050, slit = [0.02, 0.86, 0.105, 0.135], arms = [], bones = 0.0}}
var D: Dictionary; var busy := true; var n := 0
func _process(_d: float) -> bool: n += 1; return n > 3 and not busy
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	for k: String in V: if a.is_empty() or a[0] == k: D = V[k]; make(k, 0.66 if D.h > 40.0 else (0.50 if D.h > 20.0 else 0.17), ""); make(k, 1.6 if D.h > 20.0 else 0.5, "_hit")
	for k: String in LENSES: if a.is_empty() or a[0] == k: E = LENSES[k]; make_shell(k, E.cell, ""); make_shell(k, E.cell * 2.4, "_hit")
	for k: String in ROCKS: if a.is_empty() or a[0] == k: E = ROCKS[k]; make_rock(k, E.cell, ""); make_rock(k, E.cell * 1.9, "_hit")
	busy = false
func mid(y: float) -> Array: # the blade at a height: [middle, half width, half depth]
	var t := clampf(y, 0.0, 1.0); var body := pow(maxf(0.0, 1.0 - pow(t, 2.1)), 0.72); var fl := pow(maxf(0.0, 1.0 - y / 0.40), 2.3); var w: float = D.wide * body; var e: float = D.edge - 0.012 * sin(t * PI) - 0.018 * maxf(0.0, t - 0.75)
	if D.has("cut"): e -= float(D.cut[1]) * smoothstep(float(D.cut[0]) - 0.012, float(D.cut[0]) + 0.012, y); w *= lerpf(1.0, 0.80, smoothstep(float(D.cut[0]) - 0.012, float(D.cut[0]) + 0.012, y))
	return [e - w - fl * float(D.flare) * 0.10, w + fl * float(D.flare), float(D.deep) * (0.35 + 0.65 * body) * (1.0 if t < 1.0 else 0.0) + fl * float(D.flare) * 0.62]
var dark := 0.0; var groove := 0.0 # how far from the open side, sideways: the shader draws the edge from it
func field(p: Vector3) -> float: # below zero is inside; p in heights
	var m := mid(p.y); var q := Vector2((p.x - m[0]) / maxf(0.004, m[1]), p.z / maxf(0.004, m[2])); var fluted := 0.0
	if p.y < 0.30 and D.bones > 0.0: var an := atan2(p.z, p.x - m[0]); fluted = float(D.bones) * 0.0085 * pow(absf(sin(an * 7.0)), 0.6) * smoothstep(0.30, 0.10, p.y) * smoothstep(-0.05, 0.05, p.y)
	var d := (pow(pow(absf(q.x), 2.4) + pow(absf(q.y), 2.4), 1.0 / 2.4) - 1.0) * minf(m[1], m[2]) * 0.92 + fluted; d = Hide.smax(d, p.y - 0.995, 0.01)
	for l: Array in D.arms:
		var e := 1e9; for i in l.size() - 1: e = minf(e, Hide.cone(p, Vector3(l[i][0], l[i][1], l[i][2]), Vector3(l[i + 1][0], l[i + 1][1], l[i + 1][2]), l[i][3], l[i + 1][3], Vector3(1, 1, 0.80)))
		d = Hide.smin(d, e, 0.085)
	var s: Array = D.slit; var k := clampf((p.y - float(s[0])) / (float(s[1]) - float(s[0])), 0.0, 1.0); var gw: float = float(s[2]) * pow(sin(PI * pow(k, 0.62)), 0.55) if k > 0.0 and k < 1.0 else 0.0; dark = 0.0
	groove = 0.2
	if gw > 0.0:
		var gx: float = float(D.edge) - float(s[3]) - (float(D.cut[1]) if D.has("cut") and p.y > float(D.cut[0]) else 0.0) * 0.8; var g := maxf(absf(p.x - gx) - gw, p.z + float(m[2]) * 0.10); var o := d; d = Hide.smax(d, -g, 0.006)
		dark = 1.0 if -g > o - 0.004 and g < 0.010 else 0.0
		groove = absf(p.x - gx) - gw if p.z < 0.0 else 0.2
		if g < 0.0: d = minf(d, maxf(absf(fmod(p.y * float(D.h) / 5.2 + 50.0, 1.0) - 0.5) * 5.2 / float(D.h) - 0.006, absf(p.x - gx) - gw * 0.98) + (0.0 if p.z > -float(m[2]) * 0.44 else 1.0)) # a shelf across it now and then
	return d
func make(k: String, cell: float, tail: String) -> void:
	var h: float = D.h; var lo := Vector3(-0.30, -0.10, -0.24); var hi := Vector3(0.36, 1.02, 0.24)
	for l: Array in D.arms: for q: Array in l: lo.x = minf(lo.x, q[0] - q[3] - 0.03); hi.x = maxf(hi.x, q[0] + q[3] + 0.03)
	lo.x = minf(lo.x, D.edge - D.wide - D.flare * 1.2 - 0.05); hi.x = maxf(hi.x, D.edge + D.flare + 0.02); var s := Hide.net(field, lo, hi, cell / h); var P: PackedVector3Array = s[0]; var No: PackedVector3Array = s[2]
	var Co := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for i in P.size():
		var p := P[i]; field(p - No[i] * 0.002); var m := mid(p.y); Co.append(Color(0.34, 0.345, 0.50, 0.0)); U.append(Vector2(27, 0.0)); U2.append(Vector2(clampf(groove * h, -3.0, 3.0), atan2(p.z, p.x - m[0])))
		P[i] = Vector3(-p.x, p.y, p.z) * h; No[i].x = -No[i].x # drawn left-handed: seen from the front the open side is on the right
	Hide.face(P, s[1], No); Hide.save("res://models/SM_Horn_%s%s.res" % [k, tail], [P, s[1], No], Co, U, U2, tail != "")

# ---------------------------------------------------------------- domes
## lens: [height of its rim, radius, rise above it, drop below it]. drum: [from, to, radius], the dark band between two shells. ramp: a way up.
const LENSES := {
	"m": {cell = 0.55, lens = [[2.6, 24.0, 5.0, 2.2], [7.6, 17.5, 4.2, 1.5], [11.4, 11.5, 4.4, 1.3]], drum = [[-3.0, 3.0, 20.5], [5.0, 8.0, 14.6], [9.0, 12.0, 9.2]], stalk = []},
	"s": {cell = 0.34, lens = [[1.7, 13.4, 4.2, 1.7], [5.4, 6.2, 1.5, 0.8]], drum = [[-2.5, 2.0, 11.2], [4.5, 5.8, 4.9]], stalk = [], ramp = [Vector3(-18.0, -0.55, 0), Vector3(-7.0, 4.15, 0), 2.1, 0.42]},
	"t": {cell = 0.13, lens = [[1.95, 3.1, 0.42, 0.75]], drum = [], stalk = [[-0.6, 1.5, 0.55, 1.5]]},
	"f": {cell = 0.12, lens = [[0.0, 2.9, 0.26, 0.50], [-0.42, 1.25, 0.20, 0.42]], drum = [[-0.62, 0.0, 0.70]], stalk = []}} # hangs in the air over the rift
var E: Dictionary
func _lens(p: Vector3, l: Array) -> float:
	var r := Vector2(p.x, p.z).length(); var up: float = l[2]; var dn: float = l[3]; var R: float = l[1]; var a := (R * R + up * up) / (2.0 * up); var b := (R * R + dn * dn) / (2.0 * dn); var y: float = p.y - float(l[0])
	return Hide.smax(Vector2(r, y - up + a).length() - a, Vector2(r, y + dn - b).length() - b, 0.35 if R > 5.0 else 0.12)
func shell(p: Vector3) -> float:
	var d := 1e9; var r := Vector2(p.x, p.z).length()
	for l: Array in E.lens: d = minf(d, _lens(p, l))
	for l: Array in E.stalk: var t := clampf((p.y - float(l[0])) / (float(l[1]) - float(l[0])), 0.0, 1.0); d = Hide.smin(d, maxf(r - lerpf(l[3], l[2], smoothstep(0.0, 0.7, t)), maxf(float(l[0]) - p.y, p.y - float(l[1]) - 0.4)), 0.5)
	if E.has("ramp"):
		var A: Vector3 = E.ramp[0]; var B: Vector3 = E.ramp[1]; var x := (B - A).normalized(); var n := Vector3(-x.y, x.x, 0); var q := p - A; var u := q.dot(x); var v := q.dot(n)
		d = Hide.smin(d, Vector3(maxf(maxf(-u, u - A.distance_to(B)), 0.0), maxf(absf(v) - float(E.ramp[3]) * 0.5, 0.0), maxf(absf(q.z) - float(E.ramp[2]) * (1.0 + 0.35 * smoothstep(5.0, 0.0, u)), 0.0)).length() - 0.16, 0.7)
	groove = 1.0; var w := 1e9; for l: Array in E.drum: w = minf(w, maxf(r - float(l[2]), maxf(float(l[0]) - p.y, p.y - float(l[1]))))
	groove = clampf(w - d, -1.0, 1.0) * (0.8 if w > d else 1.0) + (0.0 if w < d else 0.05); return minf(d, w)
func make_shell(k: String, cell: float, tail: String) -> void:
	var R := 0.0; var H := 0.0; for l: Array in E.lens: R = maxf(R, l[1]); H = maxf(H, float(l[0]) + float(l[2]))
	var s := Hide.net(shell, Vector3(-R - (6.5 if E.has("ramp") else 0.6), -3.2 if R > 5.0 else -0.7, -R - 0.6), Vector3(R + 0.6, H + 0.5, R + 0.6), cell); var P: PackedVector3Array = s[0]; var Co := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	for i in P.size(): shell(P[i] - (s[2][i] as Vector3) * 0.05); Co.append(Color(0.34, 0.345, 0.50, 0.0)); U.append(Vector2(27, 0.0)); U2.append(Vector2(groove * 1.2, atan2(P[i].z, P[i].x) * (1.0 if R > 5.0 else 0.5)))
	Hide.save("res://models/SM_Horn_%s%s.res" % [k, tail], s, Co, U, U2, tail != "")

# ---------------------------------------------------------------- rock
## Flat-topped tables the wind has undercut, in beds a metre or so thick. h: height, r: radius, long: how much longer than wide, legs: how many thin columns.
const ROCKS := {
	"a": {cell = 0.36, h = 13.0, r = 6.4, long = 1.0, legs = 0, seed = 3}, "b": {cell = 0.30, h = 5.6, r = 5.6, long = 1.25, legs = 5, seed = 11}, "c": {cell = 0.42, h = 13.0, r = 6.0, long = 1.9, legs = 0, seed = 23}, "d": {cell = 0.26, h = 3.4, r = 3.6, long = 1.4, legs = 3, seed = 31}}
var nz := FastNoiseLite.new()
func rock(p: Vector3) -> float:
	var h: float = E.h; var R: float = E.r; var q := Vector3(p.x / float(E.long), p.y, p.z); var r := Vector2(q.x, q.z).length(); var dir := Vector3(q.x, 0, q.z) / maxf(r, 0.01); var sd: float = E.seed
	var by := p.y / 0.95 + 0.5 * nz.get_noise_2d(p.x * 3.0, p.z * 3.0) + 0.35 * sin(p.y * 0.9 + sd); var bed := floorf(by); var fr := by - bed; var t := clampf(p.y / h, 0.0, 1.0); var slab := smoothstep(h - 1.9, h - 1.5, p.y)
	var prof := lerpf(1.02, 0.66, smoothstep(0.0, 0.40, t)) + 0.16 * smoothstep(0.5, 0.86, t) if int(E.legs) == 0 else 0.30 + 0.16 * smoothstep(0.35, 0.0, t); prof = lerpf(prof, 1.0, slab)
	var rough := nz.get_noise_3dv(dir * 42.0 + Vector3(0, bed * 9.0 + sd * 31.0, 0)) * 0.26 + 0.11 * (fposmod(sin(bed * 12.9 + sd) * 43758.5, 1.0) - 0.5) * (1.0 - 0.6 * slab); var d := (r - R * (prof + rough * (0.5 + 0.5 * slab))) * 0.80 + 0.26 * smoothstep(0.30, 0.5, absf(fr - 0.5)) * (1.0 - 0.5 * slab)
	for i in int(E.legs): # thin columns the water has left standing
		var an := i * TAU / int(E.legs) + sd; var at := Vector3(cos(an) * float(E.long), 0, sin(an)) * R * 0.66; var w := (0.40 + 0.16 * sin(sd * i)) * (R / 5.0); var bend := Vector3(sin(i * 2.1), 0, cos(i * 3.3)) * 0.35 * sin(t * PI)
		d = Hide.smin(d, (Vector2(p.x - at.x - bend.x, p.z - at.z - bend.z).length() - w * (1.0 + 1.6 * pow(t, 5.0) + 0.9 * pow(1.0 - t, 4.0) + 0.20 * sin(bed * 2.7 + i))) * 0.85, 0.9)
	d += nz.get_noise_3dv(p * 14.0) * 0.16 + nz.get_noise_3dv(p * 38.0) * 0.05
	return Hide.smax(d, p.y - h + 0.10 * nz.get_noise_2d(p.x * 9.0, p.z * 9.0), 0.30)
func make_rock(k: String, cell: float, tail: String) -> void:
	nz.seed = int(E.seed); nz.frequency = 0.02; var R: float = E.r * 1.35; var s := Hide.net(rock, Vector3(-R * float(E.long), -2.0, -R), Vector3(R * float(E.long), float(E.h) + 0.6, R), cell); var P: PackedVector3Array = s[0]; var Co := PackedColorArray(); var U := PackedVector2Array(); U.resize(P.size()); var h: float = E.h
	for i in P.size():
		var n: Vector3 = s[2][i]; var shade := 1.0 if P[i].y > h - 0.3 else lerpf(0.50, 0.95, clampf(Vector2(P[i].x / float(E.long), P[i].z).length() / float(E.r) - 0.25, 0.0, 1.0)) * (0.75 + 0.25 * clampf(n.y + 0.6, 0.0, 1.0)); Co.append(Color(1.0 + 0.2 * nz.get_noise_3dv(P[i] * 6.0), 0.0, shade, smoothstep(0.55, 0.85, n.y)))
	Hide.save("res://models/SM_Table_%s%s.res" % [k, tail], s, Co, U, U, tail != "")
