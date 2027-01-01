extends SceneTree
## Dev only: where a village behind the fence would be seen from inside an arena. Each figure: from how many of nine places (0-9) the roof of a house there shows; "-" too steep for one.
## T=100 tool/gs.sh 320x200 dev/sight.gd map=6 [near=170] [far=620]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var q := {map = "6", near = "170", far = "620"}
	for s in OS.get_cmdline_user_args(): var p := s.split("=", true, 1); q[p[0]] = p[1] if p.size() > 1 else "1"
	var A: Node3D = load("res://src/arena.gd").new(); root.add_child(A); A.setup(load("res://src/defs.gd").MAPS[int(q.map) - 1]); var v: Dictionary = A.cfg.vista; var g: Object = load("res://src/homes.gd").Ground.new(A, v)
	var eyes := []; for x: float in [-60.0, 0.0, 60.0]: for z: float in [-60.0, 0.0, 60.0]: eyes.append(Vector3(x, g.land(x, z) + 3.0, z))
	var head := "bearing"; var D := []; var d := float(q.near)
	while d <= float(q.far): D.append(d); head += "%5d" % int(d); d += 30.0
	print("SIGHT " + head)
	for b in range(0, 360, 10):
		var l := "SIGHT %5d  " % b; var w := deg_to_rad(b)
		for r: float in D:
			var p := Vector3(sin(w) * r, 0, cos(w) * r); p.y = g.land(p.x, p.z); var lo := 1e9; var hi := -1e9; for o: Vector2 in [Vector2(9, 0), Vector2(-9, 0), Vector2(0, 9), Vector2(0, -9)]: var y: float = g.land(p.x + o.x, p.z + o.y); lo = minf(lo, y); hi = maxf(hi, y)
			var n := 0
			for e: Vector3 in eyes:
				var t := p + Vector3.UP * 4.5; var ok := true; var k := 0.1
				while k < 0.97: var m := e.lerp(t, k); k += 0.015; if g.land(m.x, m.z) > m.y: ok = false
				if ok: n += 1
			l += "  %s%d%s" % [" " if absf(p.y) < 100 else "", n, "  " if hi - lo < 7.0 else "- "]
		print(l)
	quit()
