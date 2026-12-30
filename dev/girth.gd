extends SceneTree
## Dev only: how high, wide and deep every set of parts is, against the base set of its kind. Aerials, cables and spikes hardly count: a
## measure is what holds 96 of 100 parts of the surface.   godot --headless --path . --script dev/girth.gd [-- raw]
const Look := preload("res://dev/look.gd")
var r := RandomNumberGenerator.new()
func _initialize() -> void: go.call_deferred()
## Points strewn evenly over the surface of a mesh.
func strew(m: MeshInstance3D, to: Node3D, n := 6000) -> PackedVector3Array:
	var out := PackedVector3Array(); var x := to.global_transform.affine_inverse() * m.global_transform; var f := m.mesh.get_faces(); var sum := PackedFloat32Array(); var a := 0.0; r.seed = 7
	for i in f.size() / 3: a += (f[i * 3 + 1] - f[i * 3]).cross(f[i * 3 + 2] - f[i * 3]).length(); sum.append(a)
	for k in n:
		var i := mini(sum.bsearch(r.randf() * a), sum.size() - 1); var u := r.randf(); var v := r.randf(); if u + v > 1.0: u = 1.0 - u; v = 1.0 - v
		out.append(x * (f[i * 3] + (f[i * 3 + 1] - f[i * 3]) * u + (f[i * 3 + 2] - f[i * 3]) * v))
	return out
func wide(P: PackedVector3Array, ax: int, lo := -INF, hi := INF, cut := 0.02) -> Array:
	var l := []
	for p in P: if p.y >= lo and p.y < hi: l.append(p[ax])
	if l.size() < 60: return [0.0, 0.0]
	l.sort(); return [l[int(l.size() * cut)], l[int((l.size() - 1) * (1.0 - cut))]]
func span(P: PackedVector3Array, ax: int, lo := -INF, hi := INF, cut := 0.02) -> float: var e := wide(P, ax, lo, hi, cut); return e[1] - e[0]
func go() -> void:
	var M: GDScript = load("res://src/models.gd"); var raw := "raw" in OS.get_cmdline_user_args()
	for kind: String in M.KINDS:
		var rows := {}; var names := []
		for s: String in M.SETS:
			var rig: Node3D = load("res://src/rig.gd").new(); rig.clean = true; root.add_child(rig); rig.build(Look.full("%s:%s" % [kind, s])); rig.calm = 1.0; rig.live = false; rig.hold("rifle", {}, {}); for i in 60: rig.animate(1.0 / 60.0, Vector3.ZERO, true, 0.0, false, 0.0)
			var q: Dictionary = M.frame(M.whole(kind, s)); var d := {}
			d["height, crown"] = q.height; d["hips"] = q.hips; d["shoulder line"] = q.hips + 0.04 + q.aim
			var h := strew(rig.head, rig.head); d["head h"] = span(h, 1); d["head w"] = span(h, 0); d["head d"] = span(h, 2); d["head top"] = wide(h, 1)[1]
			var t := strew(rig.torso, rig.torso, 14000); var a: float = q.aim
			d["chest w"] = span(t, 0, a * 0.62, a * 1.05); d["chest d"] = span(t, 2, a * 0.62, a * 1.05); d["waist w"] = span(t, 0, a * 0.12, a * 0.34); d["waist d"] = span(t, 2, a * 0.12, a * 0.34)
			var p := strew(rig.pelvis, rig.pelvis); d["pelvis w"] = span(p, 0); d["pelvis d"] = span(p, 2); d["pelvis h"] = span(p, 1)
			d["joint to joint"] = q.shoulder * 2.0; d["hip to hip"] = q.hipw * 2.0
			var U := strew(rig.arms[1][0], rig.arms[1][0]); var L := strew(rig.arms[1][1], rig.arms[1][1]); d["upper arm l"] = q.armu; d["upper arm w"] = span(U, 0); d["upper arm d"] = span(U, 2)
			d["forearm l"] = q.arml; d["forearm w"] = span(L, 0, -q.arml * 0.72, 0.0); d["forearm d"] = span(L, 2, -q.arml * 0.72, 0.0)
			if rig.pads.size(): var S := strew(rig.pads[1], rig.arms[1][0]); d["shoulder pad w"] = span(S, 0); d["shoulder pad d"] = span(S, 2); d["shoulder pad h"] = span(S, 1)
			var T := strew(rig.legs[1][0], rig.legs[1][0]); d["thigh l"] = q.thigh; d["thigh w"] = span(T, 0); d["thigh d"] = span(T, 2)
			var C := strew(rig.legs[1][1], rig.legs[1][1]); d["shin l"] = q.shin; d["shin w"] = span(C, 0); d["shin d"] = span(C, 2)
			if rig.hocks.size(): var K := strew(rig.hocks[1], rig.hocks[1]); d["hock l"] = q.meta; d["hock w"] = span(K, 0); d["hock d"] = span(K, 2)
			var ft: MeshInstance3D = rig.legs[1][2]; var B := strew(ft, ft); d["foot w"] = span(B, 0); d["foot l"] = span(B, 2); d["foot h"] = span(B, 1)
			rows[s] = d; names = d.keys(); rig.free()
		print("GIRTH %-16s %8s  %s" % [kind, "base cm", "  ".join(M.SETS.slice(1).map(func(s: String) -> String: return "%8s" % s))])
		for n: String in names:
			var b: float = rows.base[n]; var l := "GIRTH %-16s %8.1f  " % [n, b * 100.0]
			for s: String in M.SETS.slice(1): var x: float = rows[s].get(n, 0.0); l += "%8s  " % ("%.1f" % (x * 100.0) if raw else "%+d%%" % roundi((x / b - 1.0) * 100.0))
			print(l)
	quit()
