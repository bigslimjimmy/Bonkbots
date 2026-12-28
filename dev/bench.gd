extends RefCounted
## Dev only: parts of a robot set up like the pictures on the armory sheet: a head on its neck, a torso, an arm, a pair of legs, or all of it.
## get_ is asked for each mesh: (kind, set, part, left) -> Mesh.
const ROWS := ["head", "torso", "arms", "legs"]
static func dress(M: GDScript, n: Node3D, mesh: Mesh, o: Dictionary, slot: int, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.transform = at; M.dress(m, o.a[slot], o.b[slot], o.glow); m.set_instance_shader_parameter("finish", M.frame(o).finish[slot]); n.add_child(m); return m
static func row(M: GDScript, o: Dictionary, r: String, get_: Callable) -> Node3D:
	var n := Node3D.new(); var k: String = o.kind; var R: Dictionary = M.frame(o); var xeno := k == "xeno"
	match r:
		"head":
			if xeno: dress(M, n, get_.call(k, o.torso, "neck", false), o, 1, Transform3D(Basis(), -Vector3(0, float(R.neck) - float(R.nape[0]), float(R.neckz) - float(R.nape[1]))))
			dress(M, n, get_.call(k, o.head, "head", false), o, 0)
		"torso": dress(M, n, get_.call(k, o.torso, "torso", false), o, 1)
		"arms":
			var a := dress(M, n, get_.call(k, o.arms, "armu", xeno), o, 2, Transform3D(Basis.from_euler(Vector3(-0.25, 0, 0)), Vector3.ZERO)); dress(M, a, get_.call(k, o.arms, "claw" if xeno else "arml", xeno), o, 2, Transform3D(Basis.from_euler(Vector3(1.25, 0, 0)), Vector3(0, -R.armu, 0)))
		"legs":
			dress(M, n, get_.call(k, o.legs, "pelvis", false), o, 3)
			for i in 2: leg(M, n, o, R, i, get_)
	return n
static func leg(M: GDScript, n: Node3D, o: Dictionary, R: Dictionary, i: int, get_: Callable) -> void:
	var k: String = o.kind; var s := i * 2 - 1.0; var x := k == "xeno"; var t := (0.95 if i else 0.55) if x else (0.05 if i else 0.30); var kn := (-1.45 if i else -1.15) if x else (-0.06 if i else -0.42)
	var u := dress(M, n, get_.call(k, o.legs, "legu", i == 0), o, 3, Transform3D(Basis.from_euler(Vector3(t, 0, s * 0.07)), Vector3(s * float(R.hipw), 0, 0))); var l := dress(M, u, get_.call(k, o.legs, "legl", i == 0), o, 3, Transform3D(Basis.from_euler(Vector3(kn, 0, 0)), Vector3(0, -R.thigh, 0))); var e := t + kn; var at := Vector3(0, -R.shin, 0)
	if x: l = dress(M, l, get_.call(k, o.legs, "meta", i == 0), o, 3, Transform3D(Basis.from_euler(Vector3(0.80, 0, 0)), at)); e += 0.80; at = Vector3(0, -R.meta, 0)
	dress(M, l, get_.call(k, o.legs, "foot", i == 0), o, 3, Transform3D(Basis.from_euler(Vector3(-e, 0, 0)), at))
