extends SceneTree
## Dev only: how deep each gun sinks into the robot that holds it, in millimetres, and whether both hands reach it.
## $G --headless --path . --script dev/clip.gd -- [anthro:base,xeno:base] [rifle,lmg] [ready,run,easy,rush,up,down,reload,calm]      also prints how far forward the chest is
const Look := preload("res://dev/look.gd"); const C := 0.005; const W := 120
var M: GDScript; var Df: GDScript
func _initialize() -> void: go.call_deferred()
func tris(m: Mesh) -> PackedVector3Array: return m.get_faces()
## The front of a body as seen from ahead: the nearest z in every cell of 5 mm, in the torso's space.
func front(rig: Node3D) -> PackedFloat32Array:
	var F := PackedFloat32Array(); F.resize(W * 2 * W * 2); F.fill(9.0); var inv: Transform3D = rig.torso.global_transform.affine_inverse()
	for n: MeshInstance3D in [rig.torso, rig.pelvis, rig.legs[0][0], rig.legs[1][0]]:
		if n == null: continue
		var T: Transform3D = inv * n.global_transform; var f := tris(n.mesh)
		for i in range(0, f.size(), 3):
			var a := T * f[i]; var b := T * f[i + 1]; var c := T * f[i + 2]; var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
			for p: Vector3 in [a, b, c]: put(F, p.x, p.y, p.z)
			if absf(d) < 1e-9: continue
			for x in range(int(ceilf(minf(a.x, minf(b.x, c.x)) / C)), int(floorf(maxf(a.x, maxf(b.x, c.x)) / C)) + 1):
				for y in range(int(ceilf(minf(a.y, minf(b.y, c.y)) / C)), int(floorf(maxf(a.y, maxf(b.y, c.y)) / C)) + 1):
					var u := ((b.y - c.y) * (x * C - c.x) + (c.x - b.x) * (y * C - c.y)) / d; var v := ((c.y - a.y) * (x * C - c.x) + (a.x - c.x) * (y * C - c.y)) / d
					if u >= -0.001 and v >= -0.001 and u + v <= 1.001: put(F, x * C, y * C, u * a.z + v * b.z + (1.0 - u - v) * c.z)
	return F
func at(x: float, y: float) -> int: var i := roundi(x / C) + W; var j := roundi(y / C) + W; return i * W * 2 + j if i >= 0 and j >= 0 and i < W * 2 and j < W * 2 else -1
func put(F: PackedFloat32Array, x: float, y: float, z: float) -> void:
	var k := at(x, y)
	if k >= 0 and z < F[k]: F[k] = z
func cuts(gun: MeshInstance3D, part: MeshInstance3D) -> int: # edges of the gun that pass through a part
	if part == null: return 0
	var T := part.mesh.generate_triangle_mesh(); var X := part.global_transform.affine_inverse() * gun.global_transform; var f := tris(gun.mesh); var box := part.mesh.get_aabb().grow(0.01); var n := 0
	for i in range(0, f.size(), 3): var a := X * f[i]; var b := X * f[i + 1]; if (box.has_point(a) or box.has_point(b)) and not T.intersect_segment(a, b).is_empty(): n += 1
	return n
func go() -> void:
	M = load("res://src/models.gd"); Df = load("res://src/defs.gd"); var A := OS.get_cmdline_user_args(); var bodies := (A[0] if A.size() > 0 else "anthro:base,xeno:base").split(","); var guns := (A[1] if A.size() > 1 else "rifle").split(","); var poses := (A[2] if A.size() > 2 else "ready,calm").split(",")
	for b: String in bodies:
		for g: String in guns:
			var k := b.get_slice(":", 0); var rig: Node3D = load("res://src/rig.gd").new(); root.add_child(rig); rig.build(Look.full(b, "works")); rig.hold(g, Df.SKINS[k].factory, {make = k, sight = Df.sight(g, "dot")}); var once := g == guns[0]
			for pose: String in poses:
				rig.calm = 1.0 if pose == "calm" else 0.0; rig.live = pose != "calm" and pose != "still"; rig.rush = pose == "rush"; rig.easy = pose == "easy"; rig.loading = 0.45 if pose == "reload" else -1.0
				for i in 40: rig._skip = 1.0; rig.animate(0.05, Vector3(0, 0, {"run": -4.5, "rush": -8.0}.get(pose, 0.0)), true, {"up": 0.7, "down": -0.7}.get(pose, 0.0), false, 0.0)
				var F := front(rig); var inv: Transform3D = rig.torso.global_transform.affine_inverse(); var T: Transform3D = inv * rig.gun.global_transform; var f := tris(rig.gun.mesh); var deep := 0.0; var where := Vector3.ZERO; var n := 0
				if once:
					once = false; var line := "CHEST %-14s" % b
					for y: float in [0.02, -0.03, -0.08, -0.14, -0.20, -0.26]: line += "  y%+.2f" % y; for x: float in [0.06, 0.10, 0.14, 0.17, 0.20]: var q := F[at(x, rig.R.aim + y)]; line += (" %4d" % roundi(q * 1000)) if q < 5.0 else "   --"
					print(line)
				for p: Vector3 in f:
					var q := T * p; var c := at(q.x, q.y); if c >= 0 and F[c] < 5.0 and q.z > F[c] + 0.004: n += 1; if q.z - F[c] > deep: deep = q.z - F[c]; where = T.affine_inverse() * q
				var hand := []; for i in 2: var w: Vector3 = rig.arms[i][1].global_transform * Vector3(0, -rig.R.arml, 0); var G: Dictionary = M.GUNS[rig.gun_key]; hand.append(roundi(w.distance_to(rig.gun.global_transform * (G.grip if i else G.fore)) * 1000))
				var box: AABB = rig.gun.mesh.get_aabb(); var pads: Array = rig.pads if "pads" in rig else []
				print("CLIP %-14s %-10s %-7s  %3d mm deep, %5d corners, at %s   arm cuts R %d L %d  pads %s   hands miss by L %d R %d   butt %.3f  shoulders %s" % [b, g, pose, roundi(deep * 1000), n, where.snappedf(0.01), cuts(rig.gun, rig.arms[1][0]), cuts(rig.gun, rig.arms[0][0]), pads.map(func(p: MeshInstance3D) -> int: return cuts(rig.gun, p)), hand[0], hand[1], box.end.z, (inv * rig.arms[1][0].global_position).snappedf(0.01)])
			rig.free()
	quit()
