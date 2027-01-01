extends SceneTree
## Dev only: where something could stand on the ruins of a panel, as figures on a grid. tool/gs.sh 320x200 dev/ledges.gd panel=10 x=-60 z=620 r=300 step=25
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var q := {panel = "10", x = "0", z = "0", r = "200", step = "20", top = "400"}
	for s in OS.get_cmdline_user_args(): var p := s.split("=", true, 1); q[p[0]] = p[1]
	var k := int(q.panel); var A: Node3D = load("res://src/arena.gd").new(); A.set_process(false); root.add_child(A); var c: Dictionary = load("res://dev/panels.gd").P[k].duplicate(true); c.vista.map = "panel%02d" % k; A.cfg = c
	var g: Object = load("res://src/homes.gd").Ground.new(A, c.vista); var R := int(float(q.r) / float(q.step)); var st := float(q.step)
	for top: float in [float(q.top), float(q.top) * 0.5, float(q.top) * 0.25]:
		print("from %d m down; x falls from left to right, as the camera sees it" % top)
		for i in range(R, -R - 1, -1):
			var l := "z%5d " % int(float(q.z) + i * st)
			for j in range(R, -R - 1, -1): var f: Array = g.at(float(q.x) + j * st, top, float(q.z) + i * st); l += "   ." if not f[2] else "%4d" % int(f[0]) if float(f[0]) > -900 else "   #"
			print(l)
		var l := "       "; for j in range(R, -R - 1, -1): l += "%4d" % int(float(q.x) + j * st)
		print(l)
	quit()
