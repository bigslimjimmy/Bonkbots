extends RefCounted
## Dev only: the tailor. Every set is modelled in its own way and at its own size; here all of them, the base sets too, are cut to one build
## per kind, taken with ruler and outline from the owner's turnaround sheet: bones() for the heights, cut() for width and depth.
const Models := preload("res://src/models.gd")

## Where a part ends on each side at some heights: [height above the part's joint, inner, outer, front, back], in centimetres, from high to
## low. Torso, pelvis and head are the same on both sides. Between two heights the measures run over into each other.
const SHEET := {
	"anthro": {
		"head": [[23.5, 10.8, 10.8, 14.1, 13.4], [18.0, 12.5, 12.5, 14.8, 14.7], [12.0, 12.1, 12.1, 14.1, 13.7], [4.0, 7.5, 7.5, 12.9, 7.0]],
		"torso": [[59.0, 18.8, 18.8, 6.3, 26.1], [54.0, 19.1, 19.1, 12.8, 27.4], [47.0, 19.4, 19.4, 17.2, 28.1], [39.0, 19.1, 19.1, 20.2, 27.9], [30.0, 19.3, 19.3, 20.4, 25.5], [24.0, 18.0, 18.0, 16.8, 17.0], [17.0, 14.8, 14.8, 13.6, 13.0], [8.0, 14.4, 14.4, 11.6, 12.6]],
		"pelvis": [[13.0, 19.2, 19.2, 15.4, 17.4], [9.0, 18.4, 18.4, 15.4, 17.4], [3.0, 10.4, 10.4, 15.4, 16.4], [-5.0, 8.0, 8.0, 14.7, 15.5]],
		"pad": [[4.0, -2.1, 11.7, 6.9, 6.9], [-4.0, -5.2, 11.7, 6.7, 6.7]],
		"armu": [[-9.0, 4.9, 6.0, 6.7, 6.4], [-18.0, 4.8, 6.0, 6.7, 6.4]],
		"arml": [[-3.0, 6.6, 9.1, 6.8, 10.1], [-11.0, 6.5, 8.7, 6.8, 8.6], [-21.0, 5.7, 7.9, 6.1, 6.7]],
		"legu": [[2.0, 6.8, 8.7, 8.3, 8.9], [-7.0, 8.5, 8.6, 10.4, 9.7], [-17.0, 9.6, 8.7, 11.5, 9.9], [-26.0, 9.5, 8.7, 12.2, 9.4], [-33.0, 8.6, 8.5, 9.5, 6.6]],
		"legl": [[-2.0, 8.1, 8.1, 12.7, 8.0], [-11.0, 9.4, 9.4, 11.5, 10.0], [-21.0, 8.2, 8.3, 10.1, 10.3], [-30.0, 6.3, 6.3, 9.0, 6.9], [-36.0, 6.4, 6.4, 8.8, 5.9]],
		"foot": [[-5.0, 6.2, 6.2, 12.2, 8.3], [-9.0, 6.4, 6.4, 21.0, 9.4], [-14.5, 7.4, 7.4, 25.5, 10.7]]},
	"xeno": {
		"head": [[24.0, 10.1, 10.1, 8.1, 26.5], [18.5, 10.6, 10.6, 16.0, 19.7], [11.0, 10.2, 10.2, 16.9, 11.5], [2.0, 7.2, 7.2, 16.6, 8.7]],
		"torso": [[61.0, 16.8, 16.8, 7.0, 13.5], [54.0, 16.8, 16.8, 11.9, 20.5], [46.0, 17.6, 17.6, 17.8, 23.6], [38.0, 18.6, 18.6, 19.7, 22.6], [32.0, 19.2, 19.2, 18.6, 19.6], [26.0, 16.2, 16.2, 15.6, 13.6], [16.0, 12.4, 12.4, 12.8, 9.6], [8.0, 11.6, 11.6, 11.4, 9.0]],
		"pelvis": [[14.0, 16.3, 16.3, 14.2, 13.1], [2.0, 9.4, 9.4, 15.5, 14.2], [-6.0, 6.2, 6.2, 13.5, 12.1]],
		"armu": [[3.0, 4.0, 11.6, 8.3, 8.2], [-5.0, 4.0, 11.6, 7.9, 7.9], [-13.0, 4.2, 5.4, 5.9, 5.4], [-20.0, 4.0, 4.4, 5.7, 5.0]],
		"arml": [[-3.0, 5.7, 6.1, 5.8, 7.6], [-12.0, 5.5, 5.8, 5.9, 7.1], [-21.0, 4.2, 4.5, 4.5, 4.8]],
		"legu": [[5.0, 5.0, 8.2, 8.1, 7.3], [-3.0, 5.4, 8.7, 10.3, 9.2], [-9.0, 5.8, 8.5, 11.2, 9.5], [-19.0, 5.9, 8.3, 11.5, 9.4], [-27.0, 5.8, 7.9, 11.3, 8.1], [-33.0, 6.2, 7.0, 9.2, 6.5]],
		"legl": [[-6.0, 6.1, 6.1, 7.1, 6.3], [-15.0, 6.0, 6.0, 6.2, 6.4], [-24.0, 4.6, 4.6, 5.3, 5.0]],
		"meta": [[-2.0, 6.4, 6.5, 6.5, 6.5], [-14.0, 5.0, 5.0, 7.4, 4.3], [-24.0, 5.5, 5.6, 8.2, 3.6]],
		"foot": [[-4.0, 6.1, 6.1, 12.0, 8.9], [-10.0, 9.0, 9.0, 22.5, 13.6]]},
}

## The whole fitting of a part: [mesh, glass or null], modelled with the bones `was`.
static func fit(o: Array, kind: String, what: String, was: Dictionary) -> void:
	var R: Dictionary = Models.frame(Models.whole(kind)); var P := []; var limb := {"armu": "armu", "legu": "thigh", "legl": "shin", "meta": "meta"}
	if limb.has(what): var a: float = was[limb[what]]; var c: float = R[limb[what]]; P = [[-a, -c], [-a + 0.045, -c + 0.045], [-0.045, -0.045]] # the round joints at either end keep their shape
	elif what == "torso": P = [[0.0, 0.0], [was.aim, R.aim], [was.nape[0], R.nape[0]] if R.has("nape") else [was.neck, R.neck]]
	elif what == "foot": var a: float = was.sole if was.has("sole") else was.hips - was.thigh - was.shin; var c: float = R.sole if R.has("sole") else R.hips - R.thigh - R.shin; P = [[-a, -c], [-a + 0.030, -c + 0.030], [0.0, 0.0]]
	elif what == "pad": P = [[-0.12, -0.100], [0.0, 0.0], [0.10, 0.085]]
	elif what == "pelvis" and kind == "xeno": P = [[-0.04, -0.045], [0.03, 0.03], [0.13, 0.158]] # the V reaches higher up the waist
	if P: for b in o: if b: bones(b, P)
	if what != "neck" and not (kind == "xeno" and what == "foot"): cut(o, kind, what, Vector2(0.045, 0.060) if what == "head" else Vector2(0.0, 0.030))

## Heights: P holds [was, is] from low to high. Between two of them it stretches, past the ends it only shifts.
static func bones(b, P: Array) -> void:
	for i in b.v.size(): var p: Vector3 = b.v[i]; var n: Vector3 = b.n[i]; var y := rise(P, p.y); var k := (rise(P, p.y + 0.0004) - y) / 0.0004; b.v[i] = Vector3(p.x, y, p.z); n.y /= maxf(k, 0.05); b.n[i] = n.normalized()
static func rise(P: Array, y: float) -> float:
	if y <= P[0][0]: return y + P[0][1] - P[0][0]
	for i in P.size() - 1:
		if y <= P[i + 1][0]: return lerpf(P[i][1], P[i + 1][1], (y - P[i][0]) / (P[i + 1][0] - P[i][0]))
	return y + P[-1][1] - P[-1][0]

## Points strewn evenly over the surface; then where 96 of 100 of them end on each side: [inner, outer, front, back]. A slice with next to
## nothing in it gives nothing.
static func strew(F: PackedVector3Array, n := 24000) -> PackedVector3Array:
	var r := RandomNumberGenerator.new(); r.seed = 7; var out := PackedVector3Array(); var sum := PackedFloat32Array(); var a := 0.0
	for i in F.size() / 3: a += (F[i * 3 + 1] - F[i * 3]).cross(F[i * 3 + 2] - F[i * 3]).length(); sum.append(a)
	for k in n:
		var i := mini(sum.bsearch(r.randf() * a), sum.size() - 1); var u := r.randf(); var w := r.randf(); if u + w > 1.0: u = 1.0 - u; w = 1.0 - w
		out.append(F[i * 3] + (F[i * 3 + 1] - F[i * 3]) * u + (F[i * 3 + 2] - F[i * 3]) * w)
	return out
static func ends(P: PackedVector3Array, lo: float, hi: float) -> Array:
	var X := []; var Z := []; for p in P: if p.y >= lo and p.y < hi: X.append(p.x); Z.append(p.z)
	if X.size() < 150: return []
	X.sort(); Z.sort(); var a := int(X.size() * 0.02); return [-X[a], X[-1 - a], -Z[a], Z[-1 - a]]
## The slice that belongs to line i of the sheet.
static func slice(T: Array, i: int) -> Array:
	var y: float = T[i][0] * 0.01; return [y - (0.03 if i == T.size() - 1 else minf(0.045, (y - T[i + 1][0] * 0.01) * 0.5)), y + (0.03 if i == 0 else minf(0.045, (T[i - 1][0] * 0.01 - y) * 0.5))]

## bs: the part, and whatever else has to move along with it, such as its glass. keep: what is round and lies within this of the joint's
## axis, across and along, stays round. much: how far it goes, 1 all the way.
static func cut(bs: Array, kind: String, what: String, keep := Vector2(0.0, 0.030), much := 1.0) -> void:
	var T: Array = SHEET[kind]["arml" if what in ["armb", "claw"] else what]; var P := strew(PackedVector3Array(bs[0].v)); var K := []; var said := [] # K: how much each side is pulled, line by line
	var both := what in ["head", "torso", "pelvis"]
	for i in T.size():
		var s := slice(T, i); var o := ends(P, s[0], s[1]); var k := []
		if both and o: o[0] = maxf(o[0], o[1]); o[1] = o[0]
		for j in 4:
			var to: float = T[i][j + 1] * 0.01; var r: float = [keep.x, keep.x, keep.y, keep.y][j]; r = minf(r, minf(to, o[j] if o else to) * 0.6); k.append(lerpf(1.0, clampf((to - r) / (o[j] - r), 0.55, 1.8), much) if o and o[j] > 0.012 else -1.0)
		K.append(k); said.append("%.0f: %s" % [T[i][0], " ".join(range(4).map(func(j: int) -> String: return "%.0f>%.0f" % [(o[j] if o else 0.0) * 100.0, T[i][j + 1]]))])
	for j in 4: # where there was nothing to measure it goes by its neighbour
		for i in range(1, K.size()): if K[i][j] < 0.0: K[i][j] = K[i - 1][j]
		for i in range(K.size() - 2, -1, -1): if K[i][j] < 0.0: K[i][j] = K[i + 1][j]
		for i in K.size(): if K[i][j] < 0.0: K[i][j] = 1.0
	var last := T.size() - 1; var free := what in ["torso", "legu", "legl", "armu", "meta"]; var fore := what in ["arml", "claw"]; var wrist: float = -float(Models.frame(Models.whole(kind)).arml) + 0.105
	var at := func(y: float) -> Array: # the four pulls at a height; past the last line a joint begins, and is left as it is
		if y >= T[0][0] * 0.01: return K[0]
		for i in last:
			var y1: float = T[i + 1][0] * 0.01
			if y >= y1: var t := smoothstep(0.0, 1.0, (y - y1) / (T[i][0] * 0.01 - y1)); return range(4).map(func(j: int) -> float: return lerpf(K[i + 1][j], K[i][j], t))
		var g := smoothstep(0.015, 0.055, T[-1][0] * 0.01 - y) if free and what != "torso" else 0.0; return range(4).map(func(j: int) -> float: return lerpf(K[-1][j], 1.0, g))
	var L := PackedVector4Array(); var y0 := -0.60; for i in 700: var k: Array = at.call(y0 + i * 0.002); L.append(Vector4(k[0], k[1], k[2], k[3])) # looked up, not worked out, for every point
	var rx := keep.x; var rz := keep.y
	for b in bs:
		if not b: continue
		for i in b.v.size():
			var p: Vector3 = b.v[i]; var n: Vector3 = b.n[i]; var h := clampf((p.y - y0) * 500.0, 0.0, 698.0); var c := int(h); var k: Vector4 = L[c].lerp(L[c + 1], h - c); var up: Vector4 = (L[c + 1] - L[c]) * 500.0; var g := smoothstep(wrist - 0.030, wrist + 0.020, p.y) if fore else 1.0 # the hand is made to measure
			var ax := absf(p.x); var az := absf(p.z); var kx := 1.0; var kz := 1.0; var sx := 0.0; var sz := 0.0
			if ax > rx: kx = lerpf(1.0, k.y if p.x >= 0.0 else k.x, g); sx = (ax - rx) * (up.y if p.x >= 0.0 else up.x) * g * signf(p.x)
			if az > rz: kz = lerpf(1.0, k.w if p.z >= 0.0 else k.z, g); sz = (az - rz) * (up.w if p.z >= 0.0 else up.z) * g * signf(p.z)
			b.v[i] = Vector3(p.x if ax <= rx else signf(p.x) * (rx + (ax - rx) * kx), p.y, p.z if az <= rz else signf(p.z) * (rz + (az - rz) * kz))
			var m := Vector3(n.x / kx, 0.0, n.z / kz); m.y = n.y - m.x * sx - m.z * sz; if m.length_squared() > 1e-12: b.n[i] = m.normalized() # normals go by the inverse of the pull
	print("TAILOR %-6s %-7s %s" % [kind, what, "   ".join(said)])
