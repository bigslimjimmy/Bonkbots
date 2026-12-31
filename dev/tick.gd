extends SceneTree
## Dev only: how many microseconds one robot's movements take a frame, in a few of the things it does all the time.
## $G --headless --path . --script dev/tick.gd -- [bodies]
const Look := preload("res://dev/look.gd")
const P := [["rifle", "stands", Vector3.ZERO], ["rifle", "runs", Vector3(0, 0, -7)], ["rifle", "strafes", Vector3(7, 0, 0)], ["smg", "runs", Vector3(0, 0, -7)], ["sword", "ready", Vector3.ZERO], ["sword", "runs", Vector3(0, 0, -7)], ["hammer", "runs", Vector3(0, 0, -7)]]
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var w := Node3D.new(); root.add_child(w); var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(60, 1, 60); b.add_child(cs); b.position.y = -0.5; w.add_child(b)
	for i in 10: await physics_frame
	var A := OS.get_cmdline_user_args(); var all := 0.0; var n := 0
	for body: String in (A[0] if A.size() else "anthro:base,xeno:base,anthro:heavy").split(","):
		var out := PackedStringArray()
		for q: Array in P:
			var o: Node3D = load("res://src/robot.gd").new(); o.look_def = Look.full(body); var fists: bool = q[0] in ["sword", "hammer"]; o.cur = "mallet" if fists else "main"; o.loadout = {melee = q[0], blade = "works"} if fists else {main = q[0]}
			w.add_child(o); o.set_process(false); o.set_physics_process(false); o.alive = true; var rig: Node3D = o.rig; rig.hold(o.weapon_id() if fists else q[0], {}, o.gear() if fists else {}); rig.live = true; rig.fight = o.duel; o.duel.foe = o if q[1] == "ready" else null; rig.easy = false
			for i in 60: await physics_frame; rig._closet = 1.0; rig._close = true; rig._skip = 0.0; rig.animate(1.0 / 60.0, q[2], true, 0.0, false, 0.0)
			var t := Time.get_ticks_usec(); for i in 600: rig._closet = 1.0; rig._close = true; rig._skip = 0.0; rig.animate(1.0 / 60.0, q[2], true, 0.0, false, 0.0)
			var us := (Time.get_ticks_usec() - t) / 600.0; all += us; n += 1; out.append("%s %s %d" % [q[0], q[1], roundi(us)]); o.free()
		print("TICK %-13s %s" % [body, "  ".join(out)])
	print("TICK mean %.0f us" % (all / n)); quit()
