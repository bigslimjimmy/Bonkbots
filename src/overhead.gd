class_name Overhead extends Node3D
## The conveyor over the aisle between the lines: robots on their way from one job to the next, hung from a rail that goes round for ever. They can be shot, see Dolls.
## Plant draws the rail.

const STEP := 3.4; const SPEED := 0.55; const TURN := 1.3
var lo: Vector3; var hi: Vector3; var high := 0.0; var long := 0.0
var items: Array[Node3D] = []
var _seen: Fx.Watcher
var _at: Array[Vector3] = []; var _to: Array[Vector3] = [] # where its straight pieces start, and which way they go

func setup(y: City, k: Kit) -> void:
	var h: Array = y.P.loop; lo = y.at(0, h[0], h[1]); hi = y.at(0, h[2], h[3]); high = float(h[4]); lo.y = high; hi.y = high; var a := y.a; var kind: String = y.P.get("makes", "anthro")
	_at = [Vector3(lo.x + TURN, high, lo.z), Vector3(hi.x, high, lo.z + TURN), Vector3(hi.x - TURN, high, hi.z), Vector3(lo.x, high, hi.z - TURN)]; _to = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	long = 2.0 * (hi.x - lo.x + hi.z - lo.z) - 8.0 * TURN + TAU * TURN; var n := int(long / STEP); var hook := _hook(k); var mat := a._build_mat("" if kind == "xeno" else "forge"); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var coat := Defs.coat(kind, "works", {head = "base", torso = "base", arms = "base", legs = "base"}); var D := Dolls.of(a); var G := D.group("hooks", AABB(lo - Vector3(1.2, 2.6, 1.2), hi - lo + Vector3(2.4, 2.8, 2.4)))
	for i in n:
		var p := Node3D.new(); add_child(p); items.append(p); var m := MeshInstance3D.new(); m.mesh = hook; m.material_override = mat; m.visibility_range_end = 55.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m)
		var st: int = [5, 5, 6, 5, 7, 5, 8][i % 7]; var body := MeshInstance3D.new(); body.mesh = AssemblyLine.stage(kind, st); body.lod_bias = 0.26; body.visibility_range_end = 70.0; body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(body)
		var dark := MeshInstance3D.new(); dark.mesh = AssemblyLine.shade(kind, st); dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; dark.visibility_range_end = 24.0; body.add_child(dark)
		var up := -Dolls.HOOK + (0.52 if st == 8 else 0.0); var d := D.add(G, kind, st, body, Transform3D(Basis(), Vector3(0, up, 0)), i); d.hook = -up
		d.paint = [Color(coat[0][1]), Color(coat[1][1]), Color.BLACK] if (i / 7) % 2 else [Color(AssemblyLine.PRIMER[0]), Color(AssemblyLine.PRIMER[1]), Color.BLACK]; Plant.paint(body, d.paint, Color.BLACK); d.place(); d.tell()
	_process(0.0); _seen = Fx.watcher(self, AABB(lo - Vector3(1.5, 2.5, 1.5), hi - lo + Vector3(3, 3.5, 3)))

## Where the rail is `s` metres along, x across and z back.
func along(s: float) -> Transform3D:
	s = fposmod(s, long); var X := hi.x - lo.x - 2.0 * TURN; var Z := hi.z - lo.z - 2.0 * TURN; var q := PI * 0.5 * TURN; var c := _at; var d := _to
	for i in 4:
		var L := X if i % 2 == 0 else Z; if s < L: return _face(c[i] + d[i] * s, d[i])
		s -= L; if s < q: var u := s / TURN; var n := d[(i + 1) % 4]; return _face(c[i] + d[i] * L + d[i] * sin(u) * TURN + n * (1.0 - cos(u)) * TURN, d[i] * cos(u) + n * sin(u))
		s -= q
	return _face(c[0], d[0])
## Round corner i, u from 0 to 1.
func corner(i: int, u: float) -> Vector3:
	var X := hi.x - lo.x - 2.0 * TURN; var Z := hi.z - lo.z - 2.0 * TURN; var s := 0.0; for j in i + 1: s += (X if j % 2 == 0 else Z) + (PI * 0.5 * TURN if j < i else 0.0)
	return along(s + u * PI * 0.5 * TURN * 0.999).origin
func _face(p: Vector3, d: Vector3) -> Transform3D: return Transform3D(Basis(d.cross(Vector3.UP), Vector3.UP, -d), p)

func _process(_dt: float) -> void:
	if _seen and not _seen.sees(): return
	var cam := get_viewport().get_camera_3d(); var eye := cam.global_position if cam else Vector3.INF; var t := Dolls.clock(); var n := items.size()
	for i in n:
		var f := along(t * SPEED + i * long / n); if cam and _seen and f.origin.distance_squared_to(eye) > 3600.0: continue # nothing on it shows from that far
		items[i].transform = Transform3D(f.basis * Basis(Vector3.BACK, 0.035 * sin(t * 1.3 + i * 1.7)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 1.7 + i * 2.3)), f.origin)

static func _hook(k: Kit) -> ArrayMesh: # a trolley on the rail, a rod, and a yoke
	if k.finish == "hive": return Brood.hook(k)
	var b := Parts.Builder.new(); var t := k.shade(k.trim, 1.5); var o := Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]: b.lathe([[-0.02, 0.0], [-0.02, 0.055], [0.02, 0.055], [0.02, 0.0]], 10, t, Kit.STEEL, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(s * 0.10, 0.05, 0))); Built.cube(b, o, Vector3(s * 0.13, -0.02, 0), Vector3(0.02, 0.22, 0.10), Parts.solid(Plant.SAFE), Kit.CLEAN)
	Built.cube(b, o, Vector3(0, -0.12, 0), Vector3(0.28, 0.04, 0.10), Parts.solid(Plant.SAFE), Kit.CLEAN); var y := Parts.solid(Plant.SAFE) # down behind the head, a bar across the back, and a claw over each shoulder
	b.sweep([Vector3(0, -0.12, 0), Vector3(0, -0.17, 0.04), Vector3(0, -0.21, 0.22), Vector3(0, -0.32, 0.31), Vector3(0, -0.60, 0.30)], 0.026, y, Kit.CLEAN, o, 8, 2); Built.cube(b, o, Vector3(0, -0.60, 0.29), Vector3(0.50, 0.075, 0.06), y, Kit.CLEAN); Built.cube(b, o, Vector3(0, -0.60, 0.33), Vector3(0.16, 0.13, 0.05), t, Kit.STEEL)
	for s: float in [-1.0, 1.0]: b.sweep([Vector3(s * 0.21, -0.60, 0.29), Vector3(s * 0.21, -0.46, 0.27), Vector3(s * 0.20, -0.40, 0.14), Vector3(s * 0.20, -0.42, 0.0), Vector3(s * 0.20, -0.50, -0.07)], 0.019, t, Kit.STEEL, o, 7, 2)
	return b.done()
