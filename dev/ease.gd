extends SceneTree
## Dev only: takes every pose of the sword (or the hammer) as it is drawn in moves.gd and looks near it for one that a body holds with ease: elbows low and by the
## side, wrists nearly straight, arms clear of the chest. Prints how each does now and what it would rather be. Nothing is changed: copy what looks right.
## $G --headless --path . --script dev/ease.gd -- [sword|hammer] [names, or all] [how many tries]        POSE="x,y,z,..." tries out others
const Look := preload("res://dev/look.gd")
var rigs: Array[Node3D] = []; var way: Dictionary; var D: GDScript
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var A := OS.get_cmdline_user_args(); var arm := A[0] if A.size() > 0 else "sword"; var want := A[1] if A.size() > 1 else "all"; var tries := int(A[2]) if A.size() > 2 else 260; var w := Node3D.new(); root.add_child(w); var M: GDScript = load("res://src/moves.gd"); D = load("res://src/duel.gd"); way = M.way(arm)
	for i in 4: await physics_frame
	for body: String in ["anthro:base", "xeno:base", "anthro:heavy"]:
		var o: Node3D = load("res://src/robot.gd").new(); o.look_def = Look.full(body); o.cur = "mallet"; o.loadout = {melee = arm, blade = "works"}; o.set_process(false); o.set_physics_process(false); w.add_child(o); o.set_process(false); o.set_physics_process(false); o.alive = true; var rig: Node3D = o.rig; rig.clean = true; rig.hold(o.weapon_id(), {}, o.gear()); rig.live = true; rig.fight = o.duel; o.duel.foe = o; rig.easy = false; rigs.append(rig); o.position.x = rigs.size() * 4.0
	var keep: Array = way.ready; var all := {}
	for k: String in way: if way[k] is Array and k not in ["dazed", "carry"]: all[k] = way[k]
	for k: String in ["stand", "ward", "cocks"]: for l: int in way[k]: if l != D.MID: all["%s.%s" % [k, ["MID", "HIGH", "LOW", "LEFT", "RIGHT"][l]]] = way[k][l]
	for a: int in way.blows: for i in (way.blows[a] as Array).size(): if i > 0 and i < (way.blows[a] as Array).size() - 1: all["%s.%s" % [["", "SLASH", "BACKSLASH", "SMASH", "HEAVY", "SWEEP", "RIPOSTE", "CHOP", "POKE", "HEW", "HEWBACK", "RISE"][[-1, D.SLASH, D.BACKSLASH, D.SMASH, D.HEAVY, D.SWEEP, D.RIPOSTE, D.CHOP, D.POKE, D.HEW, D.HEWBACK, D.RISE].find(a)], way.blows[a][i][0]]] = way.blows[a][i][1]
	if OS.has_environment("POSE"): # some of one's own instead: thirteen numbers each (and a fourteenth, how wide the hands are apart), a ; between them
		all.clear(); want = "all"; for one: String in OS.get_environment("POSE").split(";", false): var f := one.split_floats(","); all["(%d)" % all.size()] = [Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]).normalized(), Vector3(f[6], f[7], f[8]), f[9], f[10], f[11], f[12], f[13] if f.size() > 13 else 0.0]
	var r := RandomNumberGenerator.new(); r.seed = 5
	for n: String in all:
		if want != "all" and not Array(want.split(",")).any(func(x: String) -> bool: return n.begins_with(x)): continue
		var from: Array = all[n]; var best := from.duplicate(); var first := cost(from, from); var least: float = first[0]; var said: String = first[1]; var wide := 1.0
		for t in tries:
			var c := best.duplicate(); wide = lerpf(1.0, 0.15, float(t) / tries); c[0] = (best[0] as Vector3) + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.035 * wide; c[1] = ((best[1] as Vector3).normalized() + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.16 * wide).normalized()
			var q := cost(c, from); if q[0] < least: least = q[0]; best = c; said = q[1]
		var p: Vector3 = best[0]; var d: Vector3 = best[1]; print("EASE %-15s %5.1f %s\n     -> %5.1f %s  Vector3(%.2f, %.2f, %.2f), Vector3(%.2f, %.2f, %.2f)" % [n, first[0], first[1], least, said, p.x, p.y, p.z, d.x, d.y, d.z])
	way.ready = keep; quit()
## What a pose costs all three bodies together, and what of it goes where.
func cost(c: Array, from: Array) -> Array:
	way.ready = c; var sum := 0.0; var most := {press = 0.0, high = -90.0, flare = 0.0, wrist = 0.0}
	for rig: Variant in rigs:
		var m: Variant = rig.moves; m._p = c[0]; m._q = m.turned(c[1], c[2]); m.twist = c[3]; m.bend = c[4]; m.sink = c[5]; m.step = c[6]; m.wide = c[7] if c.size() > 7 else 0.0; m.heat = 1.0; m.free = 0.0; rig.set(&"_side", PackedVector3Array([Vector3.ZERO, Vector3.ZERO]))
		for i in 3: rig._closet = 1.0; rig._close = true; rig._skip = 0.0; rig.animate(0.05, Vector3.ZERO, true, 0.0, false, 0.0)
		var T: Transform3D = rig.aim.transform; var A: Array = rig.ARM[rig.R.kind]
		for i in 2:
			var S: Vector3 = rig.arms[i][0].position; var e: Vector3 = rig.arms[i][0].transform * (rig.arms[i][1].position as Vector3); var h: Vector3 = rig.arms[i][0].transform * ((rig.arms[i][1].transform as Transform3D) * (rig.hands[i].position as Vector3)); var up_ := (T.basis.orthonormalized() * (e - S)).normalized()
			var press: float = rig._press(T, S, e, h, A) * 1000.0; var high := rad_to_deg(asin(clampf(up_.y, -1, 1))); var flare := rad_to_deg(asin(clampf(up_.x * (i * 2 - 1), -1, 1))); var wrist := rad_to_deg((rig.hands[i].transform.basis.y as Vector3).angle_to(Vector3.UP)); var lift := clampf(rad_to_deg(asin(clampf((T.basis.orthonormalized() * (h - S)).normalized().y, -1, 1))), -40.0, 90.0)
			sum += maxf(0.0, press - 6.0) * 0.8 + maxf(0.0, high - maxf(-15.0, lift + 5.0)) * 0.7 + maxf(0.0, flare - 32.0) * 0.6 + maxf(0.0, -12.0 - flare) * 0.4 + maxf(0.0, wrist - 32.0) * 0.6
			most.press = maxf(most.press, press); most.high = maxf(most.high, high); most.flare = flare if absf(flare) > absf(most.flare) else most.flare; most.wrist = maxf(most.wrist, wrist)
	var off: Vector3 = c[0] - from[0]; sum += off.length() * 100.0 * 1.1 + rad_to_deg((c[1] as Vector3).angle_to(from[1])) * 0.45
	return [sum, "press %3d high %3d flare %3d wrist %3d" % [most.press, most.high, most.flare, most.wrist]]
