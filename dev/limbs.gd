extends SceneTree
## Dev only: how deep arms, weapon and legs sink into the body and into each other, in millimetres, over whole strides, turns and blows; and how far an elbow, a
## knee or a hand jumps from one frame to the next. With PICS=<folder> and tool/gs.sh it takes pictures as well: a row for each pose, from in front and from behind.
## $G --headless --path . --script dev/limbs.gd -- [anthro:base,xeno:base] [poses, or groups: all, melee, legs, guns] [sword,hammer]
const Look := preload("res://dev/look.gd")
## v: which way and how fast in its own space, turning: how fast it turns, act: a blow, else what else is so.
const P := {
	"ready": {foe = true}, "carry": {}, "readyup": {foe = true, pitch = 0.5}, "readydown": {foe = true, pitch = -0.6}, "readyturn": {foe = true, turning = 3.0}, "readyrun": {foe = true, v = Vector3(0, 0, -6)}, "readyright": {foe = true, v = Vector3(5, 0, 0)}, "readyleft": {foe = true, v = Vector3(-5, 0, 0)}, "readyback": {foe = true, v = Vector3(0, 0, 4.5)},
	"runaway": {v = Vector3(0, 0, -7)}, "strollaway": {v = Vector3(0, 0, -3)}, "awayright": {v = Vector3(6, 0, 0)}, "awayleft": {v = Vector3(-6, 0, 0)}, "awayback": {v = Vector3(0, 0, 4.5)}, "awaywallleft": {v = Vector3(0, 0, -7), wall = -1.0}, "awaywallright": {v = Vector3(0, 0, -7), wall = 1.0}, "awayslide": {v = Vector3(0, 0, -9), slide = true}, "awaycrouch": {duck = 1.0}, "awayjump": {v = Vector3(0, 3, -7), air = true}, "slash": {act = "SLASH"}, "backslash": {act = "BACKSLASH"}, "smash": {act = "SMASH"}, "heavy": {act = "HEAVY"}, "sweep": {act = "SWEEP"}, "riposte": {act = "RIPOSTE"}, "guard": {act = "GUARD"}, "block": {act = "BLOCK"}, "parry": {act = "PARRY"}, "clash": {act = "CLASH"}, "flinch": {act = "FLINCH"}, "wind": {act = "WIND"},
	"standhigh": {foe = true, line = 1}, "standlow": {foe = true, line = 2}, "standleft": {foe = true, line = 3}, "standright": {foe = true, line = 4}, "wardhigh": {act = "GUARD", line = 1}, "wardlow": {act = "GUARD", line = 2}, "wardleft": {act = "GUARD", line = 3}, "wardright": {act = "GUARD", line = 4}, "windhigh": {act = "WIND", line = 1}, "windlow": {act = "WIND", line = 2}, "windleft": {act = "WIND", line = 3}, "windright": {act = "WIND", line = 4},
	"chop": {act = "CHOP", line = 1}, "poke": {act = "POKE"}, "hew": {act = "HEW", line = 4}, "hewback": {act = "HEWBACK", line = 3}, "rise": {act = "RISE", line = 2}, "cuthigh": {act = "SLASH", line = 4, to = 1}, "cutlow": {act = "SLASH", line = 4, to = 2}, "backhigh": {act = "BACKSLASH", line = 3, to = 1}, "backlow": {act = "BACKSLASH", line = 3, to = 2}, "drawing": {foe = true, drawn = true}, "setoff": {starts = true},
	"stand": {gun = true}, "easy": {gun = true, easy = true}, "run": {gun = true, v = Vector3(0, 0, -7)}, "rush": {gun = true, v = Vector3(0, 0, -7), rush = true}, "walk": {gun = true, v = Vector3(0, 0, -3)}, "right": {gun = true, v = Vector3(7, 0, 0)}, "left": {gun = true, v = Vector3(-7, 0, 0)}, "slowright": {gun = true, v = Vector3(3, 0, 0)}, "slowleft": {gun = true, v = Vector3(-3, 0, 0)}, "foreright": {gun = true, v = Vector3(5, 0, -5)}, "foreleft": {gun = true, v = Vector3(-5, 0, -5)}, "backright": {gun = true, v = Vector3(4, 0, 4)}, "backleft": {gun = true, v = Vector3(-4, 0, 4)}, "back": {gun = true, v = Vector3(0, 0, 6)},
	"wallleft": {gun = true, v = Vector3(0, 0, -7), wall = -1.0}, "wallright": {gun = true, v = Vector3(0, 0, -7), wall = 1.0}, "meleewallleft": {v = Vector3(0, 0, -7), wall = -1.0, foe = true}, "meleewallright": {v = Vector3(0, 0, -7), wall = 1.0, foe = true},
	"jump": {gun = true, v = Vector3(0, 3, -7), air = true}, "fall": {gun = true, v = Vector3(0, -5, -7), air = true}, "crouch": {gun = true, duck = 1.0}, "crouchwalk": {gun = true, duck = 1.0, v = Vector3(0, 0, -3)}, "crouchright": {gun = true, duck = 1.0, v = Vector3(3, 0, 0)}, "slide": {gun = true, v = Vector3(0, 0, -9), slide = true}}
const VIEWS := {"front": Vector3(1.9, 1.5, -4.3), "back": Vector3(0.7, 2.0, 4.6), "right": Vector3(4.7, 1.3, -0.5), "left": Vector3(-4.7, 1.3, -0.5), "top": Vector3(0.0, 5.0, 0.6), "ahead": Vector3(0.0, 1.3, -4.7), "wideright": Vector3(6.6, 1.5, -0.4), "wideahead": Vector3(0.5, 1.6, -6.4)} # the wide ones keep a whole blade in the picture
var many := 8; var views: Array[Vector3] = [] # MANY=<pictures in a row> VIEWS=front,back,right,left,top,ahead
var w := Node3D.new(); var r := RandomNumberGenerator.new(); var D: GDScript; var Df: GDScript; var cam: Camera3D; var pics := ""
var DIR: Array[Vector3] = []
func _initialize() -> void: go.call_deferred()
func env(n: String, d: String) -> String: return OS.get_environment(n) if OS.has_environment(n) else d
## A part as something that can be asked whether a point is inside: what most of the rays out of it meet first is the back of a face.
func solid(m: MeshInstance3D) -> Dictionary: return {t = m.mesh.generate_triangle_mesh(), f = m.mesh.get_faces(), box = m.mesh.get_aabb(), n = m}
func depth(S: Dictionary, p: Vector3) -> float:
	if not (S.box as AABB).has_point(p): return 0.0
	var T: TriangleMesh = S.t; var F: PackedVector3Array = S.f; var inside := 0; var near := 9.0
	for i in DIR.size():
		var h := T.intersect_ray(p, DIR[i]); if h.is_empty(): if i > 3 and inside < 2: return 0.0
		if h.is_empty(): continue
		var k: int = h.face_index * 3; var n := (F[k + 2] - F[k]).cross(F[k + 1] - F[k]); if n.dot(DIR[i]) > 0.0: inside += 1; near = minf(near, p.distance_to(h.position))
	return near if inside >= DIR.size() * 0.7 else 0.0
func strew(m: MeshInstance3D, n: int, from := -INF, to := INF) -> PackedVector3Array: # evenly over the surface, between two heights
	var out := PackedVector3Array(); var f := m.mesh.get_faces(); var sum := PackedFloat32Array(); var a := 0.0
	for i in f.size() / 3: a += (f[i * 3 + 1] - f[i * 3]).cross(f[i * 3 + 2] - f[i * 3]).length(); sum.append(a)
	for k in n * 12:
		if out.size() >= n: break
		var i := mini(sum.bsearch(r.randf() * a), sum.size() - 1); var u := r.randf(); var v := r.randf(); if u + v > 1.0: u = 1.0 - u; v = 1.0 - v
		var p := f[i * 3] + (f[i * 3 + 1] - f[i * 3]) * u + (f[i * 3 + 2] - f[i * 3]) * v; if p.y >= from and p.y <= to: out.append(p)
	return out
func deepest(pts: PackedVector3Array, m: MeshInstance3D, S: Dictionary) -> float:
	if not m.is_visible_in_tree(): return 0.0
	var X := (S.n as Node3D).global_transform.affine_inverse() * m.global_transform; var worst := 0.0; var box: AABB = (S.box as AABB).grow(0.0); if not (X * m.mesh.get_aabb()).intersects(box): return 0.0
	for p in pts: worst = maxf(worst, depth(S, X * p))
	return worst
func go() -> void:
	many = int(env("MANY", "8")); for v: String in env("VIEWS", "front,back").split(","): views.append(VIEWS[v])
	r.seed = 3; for i in 14: var y := 1.0 - 2.0 * (i + 0.5) / 14.0; var q := sqrt(1.0 - y * y); DIR.append(Vector3(cos(i * 2.39996) * q, y, sin(i * 2.39996) * q))
	D = load("res://src/duel.gd"); Df = load("res://src/defs.gd"); root.add_child(w); pics = env("PICS", ""); var A := OS.get_cmdline_user_args(); var bodies := (A[0] if A.size() > 0 else "anthro:base,xeno:base").split(","); var want := A[1] if A.size() > 1 else "all"; var arms := (A[2] if A.size() > 2 else "sword,hammer").split(",")
	var names: Array = P.keys(); if want == "melee": names = names.filter(func(n: String) -> bool: return not P[n].has("gun"))
	elif want == "legs": names = ["run", "right", "left", "slowright", "slowleft", "foreright", "foreleft", "backright", "backleft", "back", "wallleft", "wallright", "jump", "fall", "crouch", "crouchwalk", "crouchright", "slide"]
	elif want == "guns": names = names.filter(func(n: String) -> bool: return P[n].has("gun"))
	elif want != "all": names = Array(want.split(","))
	var b := StaticBody3D.new(); b.collision_layer = 1; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(60, 1, 60); b.add_child(cs); b.position.y = -0.5; w.add_child(b)
	if pics != "":
		var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = Vector3(60, 1, 60); var mt := StandardMaterial3D.new(); mt.albedo_color = Color("6d6a65"); m.material_override = mt; b.add_child(m)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d9297"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c4ccd6"); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_ACES; var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
		var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-46, 60, 0); s.light_energy = 1.8; s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; w.add_child(s); cam = Camera3D.new(); cam.fov = 26; w.add_child(cam); root.msaa_3d = Viewport.MSAA_4X
	for i in 10: await physics_frame
	for n in root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false # no song titles in the pictures
	for body: String in bodies:
		for n: String in names:
			for arm: String in (["rifle"] if P[n].has("gun") else arms): await one(body, n, arm)
	quit()
func one(body: String, name_: String, arm: String) -> void:
	var q: Dictionary = P[name_]; var o: Node3D = load("res://src/robot.gd").new(); o.look_def = Look.full(body); var fists: bool = arm in ["sword", "hammer"]; o.cur = "mallet" if fists else "main"; o.loadout = {melee = arm, blade = "works"} if fists else {main = arm}
	o.set_process(false); o.set_physics_process(false); w.add_child(o); o.set_process(false); o.set_physics_process(false); o.alive = true; var rig: Node3D = o.rig; rig.clean = true; rig.hold(o.weapon_id() if fists else arm, {}, o.gear() if fists else {}); rig.live = true; rig.fight = o.duel; var d: RefCounted = o.duel; d.line = q.get("line", 0); d.foe = o if q.get("foe", false) or q.has("act") else null; rig.easy = not q.get("foe", false) and not q.has("act") and (fists or q.get("easy", false)); rig.rush = q.get("rush", false); rig.duck = q.get("duck", 0.0)
	var body_ := {torso = solid(rig.torso), pelvis = solid(rig.pelvis), head = solid(rig.head)}; var L := []; var Lp := []; var Ap := []; var R: Dictionary = rig.R
	for i in 2:
		L.append([solid(rig.legs[i][0]), solid(rig.legs[i][1]), solid(rig.legs[i][2])]); Lp.append([[rig.legs[i][0], strew(rig.legs[i][0], 160, -INF, -float(R.thigh) * 0.45)], [rig.legs[i][1], strew(rig.legs[i][1], 200)], [rig.legs[i][2], strew(rig.legs[i][2], 120)]])
		if rig.hocks.size(): L[i].append(solid(rig.hocks[i])); Lp[i].append([rig.hocks[i], strew(rig.hocks[i], 120)])
		Ap.append([["upper arm", rig.arms[i][0], strew(rig.arms[i][0], 160, -INF, -float(R.armu) * 0.50)], ["forearm", rig.arms[i][1], strew(rig.arms[i][1], 240)]]); if fists: Ap[i].append(["hand", rig.hands[i], strew(rig.hands[i], 160)])
	var gun: PackedVector3Array = strew(rig.gun, 500); var worst := {}; var v: Vector3 = q.get("v", Vector3.ZERO); var sp := Vector2(v.x, v.z).length(); var jump := {}; var joint := {}; var last := {}; var low_ := 9.0; var F := 120.0; var act := int(D[q.act]) if q.has("act") else int(D.IDLE); var row: Dictionary = D.row(d.table(), act) if fists else {}
	var step := func(dt: float) -> void: rig._closet = 1.0; rig._close = true; rig._skip = 0.0; if q.has("turning"): o.rotation.y += float(q.turning) * dt
	var going := [v] # as it is now: a pose that sets off changes it
	var pose := func(dt: float) -> void: step.call(dt); rig.animate(dt, going[0], not q.get("air", false) and not q.has("wall"), q.get("pitch", 0.0), q.get("slide", false), q.get("wall", 0.0))
	for i in 90: await physics_frame; pose.call(1.0 / 60.0)
	if name_ in ["backslash", "smash"]: d.act = D.SLASH; d.t = 0.0; for i in 24: d.t += 1.0 / 60.0; pose.call(1.0 / 60.0)
	if act in D.HEAVIES: d.act = D.WIND; for i in 50: o.wind = i / 50.0; pose.call(1.0 / 60.0)
	d.act = act; d.t = 0.0; d.tall = float(D.level(act)); if q.has("to"): d.line = q.to
	var len_: float = 1.6 if q.has("drawn") else 3.0 if q.has("starts") else float(row.up) + float(row.down) + 0.25 if row.size() else (maxf(rig.stride_at(sp) / maxf(sp, 1.0), 0.4) if not q.has("act") else 0.5); var every := maxi(1, int(len_ * F / 26.0)); var n := 0; var shots: Array[Image] = []; var due := 0.0; var note := func(k: String, x: float) -> void: if x > float(worst.get(k, [0.0])[0]): worst[k] = [x, d.t]
	while n / F < len_:
		n += 1; d.t = n / F; if d.act != D.IDLE and row.size() and d.t > float(row.up) + float(row.down): d.act = D.IDLE
		if act in D.STRIKES and d.act == act and d.t < float(row.up): d._bend(1.0 / F)
		if q.has("starts"): going[0] = Vector3(0, 0, -2.4 * smoothstep(0.3, 0.6, d.t) - 4.6 * smoothstep(1.5, 1.8, d.t)) # stands, walks, runs
		if q.has("drawn"): d.line = [1, 2, 3, 4, 1, 3, 2, 4][int(d.t / 0.2) % 8] # from one to the next
		if act == D.WIND: o.wind = minf(1.0, n / F / 0.45)
		pose.call(1.0 / F)
		for i in 2:
			var s: String = "lr"[i]; var at := {"elbow " + s: rig.torso.global_transform.affine_inverse() * rig.arms[i][1].global_position, "knee " + s: rig.hips.global_transform.affine_inverse() * rig.legs[i][1].global_position, "ankle " + s: rig.global_transform.affine_inverse() * rig.legs[i][2].global_position}
			for k: String in at: if last.has(k): var m: float = (at[k] - last[k]).length() * F; if m > float(jump.get(k, [0.0])[0]): jump[k] = [m, n / F]
			last.merge(at, true)
			var up_: Vector3 = (rig.torso.global_basis.orthonormalized().inverse() * (rig.arms[i][1].global_position - rig.arms[i][0].global_position)).normalized(); var low: Vector3 = (rig.arms[i][1].global_position - rig.hands[i].global_position).normalized(); var top_: Vector3 = (rig.arms[i][0].global_position - rig.arms[i][1].global_position).normalized()
			var now := {flare = rad_to_deg(asin(clampf(up_.x * (i * 2 - 1), -1, 1))), high = rad_to_deg(asin(clampf(up_.y, -1, 1))), open = 180.0 - rad_to_deg(top_.angle_to(low)), wrist = rad_to_deg((rig.hands[i].global_basis.y as Vector3).angle_to(rig.arms[i][1].global_basis.y))}
			for k: String in now:
				var c: String = k + " " + s
				if not joint.has(c): joint[c] = [now[k], n / F, now[k], n / F]
				if now[k] < joint[c][0]: joint[c][0] = now[k]; joint[c][1] = n / F
				if now[k] > joint[c][2]: joint[c][2] = now[k]; joint[c][3] = n / F
		if n % every == 0:
			for p: Vector3 in [Vector3(0, 0, -1.40 if arm == "sword" else -0.8)] + Array(gun): low_ = minf(low_, (rig.gun.global_transform * p).y - o.global_position.y)
			for i in 2:
				for a: Array in Ap[i]:
					for k: String in body_: note.call("%s %s > %s" % [a[0], "lr"[i], k], deepest(a[2], a[1], body_[k]))
					for j in 2: for z in 2: note.call("%s %s > leg" % [a[0], "lr"[i]], deepest(a[2], a[1], L[j][z]))
				for a: Array in Lp[i]:
					for z: Dictionary in L[1 - i]: note.call("leg > leg", deepest(a[1], a[0], z))
					note.call("leg > torso", deepest(a[1], a[0], body_.torso))
			for k: String in body_: note.call("weapon > " + k, deepest(gun, rig.gun, body_[k]))
			for j in 2: for z in 2: note.call("weapon > leg", deepest(gun, rig.gun, L[j][z]))
		if pics != "" and n / F >= due and shots.size() < many * views.size():
			due += len_ / many; for view: Vector3 in views: cam.position = o.basis * view; cam.look_at(Vector3(0, 1.22 if view.length() > 6.0 else 0.92, 0)); await process_frame; await process_frame; await RenderingServer.frame_post_draw; shots.append(root.get_texture().get_image())
	var bad := worst.keys().filter(func(k: String) -> bool: return worst[k][0] > 0.004); bad.sort_custom(func(a: String, b: String) -> bool: return worst[a][0] > worst[b][0]); var j := jump.keys(); j.sort_custom(func(a: String, b: String) -> bool: return jump[a][0] > jump[b][0])
	var total := 0.0; for k: String in bad: total = maxf(total, worst[k][0])
	print("LIMBS %-8s %-14s %-7s deepest %3d mm  | %s | quickest %s" % [body.get_slice(":", 0) + (":" + body.get_slice(":", 1) if not body.ends_with(":base") else ""), name_, arm, roundi(total * 1000), ", ".join(bad.slice(0, 5).map(func(k: String) -> String: return "%s %d (%.2f s)" % [k, roundi(worst[k][0] * 1000), worst[k][1]])), ", ".join(j.slice(0, 2).map(func(k: String) -> String: return "%s %.1f m/s (%.2f)" % [k, jump[k][0], jump[k][1]]))])
	if fists and env("JOINTS", "") != "": # flare: how far the upper arm stands out to its side. high: over (+) or under the shoulder. open: 180 is a straight arm. wrist: how far that is bent
		print("LIMBS   weapon %d cm off the ground at the lowest; joints " % roundi(low_ * 100.0) + "  ".join(joint.keys().map(func(k: String) -> String: var q_: Array = joint[k]; return "%s %d..%d (%.2f, %.2f)" % [k, roundi(q_[0]), roundi(q_[2]), q_[1], q_[3]])))
	if pics != "":
		var a := shots[0].get_width(); var h := shots[0].get_height(); var c := shots.size() / views.size(); var im := Image.create(a * c, h * views.size(), false, Image.FORMAT_RGB8)
		for i in shots.size(): shots[i].convert(Image.FORMAT_RGB8); im.blit_rect(shots[i], Rect2i(0, 0, a, h), Vector2i(i / views.size() * a, (i % views.size()) * h))
		im.save_png("%s/%s_%s_%s.png" % [pics, body.replace(":", "-").replace("/", "-"), name_, arm])
	o.queue_free(); await process_frame
