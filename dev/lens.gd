extends Node
## Dev only: does the camera behind the robot ever get into a wall, or behind one? godot --headless --path . -- --test --lens --map=8 [--gun] [--secs=40]
## A robot runs off every spawn point in turn and looks about wildly, half of the time locked on to somebody who circles it.
func run(t: Node, m: Node) -> void:
	var a := {}; for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("="); a[q[0]] = q[1] if q.size() > 1 else "1"
	m.start({mode = 1, bots = 1, minutes = 60, rounds = 1, cap = 0, diff = 1, map = int(a.get("map", "1")), mallet = 0 if a.has("gun") else 2}); await t.ready_(m); var g: Match = m.game; var p := g.player; var v: Robot = g.robots[1]; v.brain = null; if g.state != "live": g.begin_play()
	if a.has("gun"): Game.data.set.gun_view = 1
	if a.has("bare"): g.arena._seen.collision_layer = 0 # as if only what is solid were there
	var L := p.pilot; L.set_process(false); p.traits = {}; var S := p.get_world_3d().direct_space_state; var dice := RandomNumberGenerator.new(); dice.seed = 4
	var ball := SphereShape3D.new(); ball.radius = 0.09; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.collision_mask = 1
	# everything of the arena that is drawn, as something a ray can meet: what hides the robot need not be solid
	var drawn := 0; var names := {}; var kinds := {}
	for key: String in g.arena._cache:
		for part: String in ["base", "det", "dec", "vine"]: if g.arena._cache[key].get(part): kinds[g.arena._cache[key][part]] = key.get_slice("/", 0) + " " + part
	for part: String in ["dec", "vine"]:
		for dd: Dictionary in g.arena._cache.values(): if dd.get(part): kinds[dd[part]] = "-"
	for o: Node in g.arena.find_children("*", "MeshInstance3D", true, false):
		var mi := o as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or kinds.get(mi.mesh, "") == "-": continue
		var mat := mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() else null)
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader and ((mat as ShaderMaterial).shader.code.contains("blend_add") or (mat as ShaderMaterial).shader.code.contains("ALPHA")): continue
		var ts := mi.mesh.create_trimesh_shape(); if ts == null: continue
		var sb := StaticBody3D.new(); sb.collision_layer = 1 << 20; sb.collision_mask = 0; var cs := CollisionShape3D.new(); cs.shape = ts; sb.add_child(cs); g.arena.add_child(sb); sb.global_transform = mi.global_transform; sb.name = "drawn_%d" % drawn; names[sb.name] = kinds.get(mi.mesh, "size %s" % mi.get_aabb().size.snapped(Vector3.ONE * 0.1)); drawn += 1
	if a.has("sizes"): # how far what is drawn stands out from what is solid, per kind of structure
		for key: String in g.arena._cache:
			var dd: Dictionary = g.arena._cache[key]; if dd.base == null: continue
			var box: AABB = (dd.base as Mesh).get_aabb(); var firm := AABB(); for bx: Array in dd.boxes: var bb: AABB = bx[1] * (bx[0] as Shape3D).get_debug_mesh().get_aabb(); firm = bb if firm.size == Vector3.ZERO else firm.merge(bb)
			print("RESULT SIZE %s drawn %s..%s solid %s..%s" % [key, box.position.snapped(Vector3.ONE * 0.01), box.end.snapped(Vector3.ONE * 0.01), firm.position.snapped(Vector3.ONE * 0.01), firm.end.snapped(Vector3.ONE * 0.01)])
	await t.ticks(2)
	var n := {looks = 0, inside = 0, behind = 0, close = 0, veiled = 0}; var veils := []; var tally := {}; var nears := []; var worst := []; var turn := 0.0; var nod := 0.0; var jump := 0.0; var was := Vector3.ZERO; var jumps := 0
	for i in int(float(a.get("secs", "40")) * 60.0):
		if i % 120 == 0 or not p.alive:
			var s: Dictionary = g.arena.spawns[dice.randi() % g.arena.spawns.size()]; p.alive = true; p.spawn(s); p.protect_t = 999.0; v.alive = true; v.spawn(s); v.protect_t = 999.0; v.collision_layer = 0; was = Vector3.ZERO
			p.aim_basis = Arena.frame(Vector3.ZERO, p.up, dice.randf() * TAU).basis.orthonormalized(); L.view = p.aim_basis; p.duel.foe = v if (i / 120) % 2 and not a.has("gun") else null
		if i % 20 == 0: turn = dice.randf_range(-4.5, 4.5); nod = dice.randf_range(-1.1, 0.7) if not a.has("calm") else dice.randf_range(-0.5, 0.3)
		p.mv = Vector2(0.3 * signf(turn), 1); p.jump = i % 47 == 0
		if a.has("gun"): p.look(turn / 60.0, (nod - p.pitch) * 0.1)
		elif p.duel.foe == null: L.view = (L.view * Basis(p.up * 0.0 + Vector3.UP, turn / 60.0)).orthonormalized(); L.tilt = lerpf(L.tilt, nod, 0.1); p.aim_basis = L.view
		v.global_position = p.global_position + p.aim_basis * (Vector3(cos(i * 0.05), 0.0, sin(i * 0.05)) * 3.0)
		await t.ticks(1); if not p.alive: continue
		if a.has("gun"): L._place_over(1.0 / 60.0, p.global_transform)
		else: L._place_out(1.0 / 60.0, p.global_transform)
		var c := L.cam.global_position; n.looks += 1; q.transform = Transform3D(Basis(), c); var mid := p.global_position + p.up * 1.0
		if S.intersect_shape(q, 1).size(): n.inside += 1; worst.append(["in", c.snapped(Vector3.ONE * 0.1), mid.snapped(Vector3.ONE * 0.1)])
		var h := S.intersect_ray(PhysicsRayQueryParameters3D.create(mid, c, 1)); if h: n.behind += 1; worst.append(["behind", c.snapped(Vector3.ONE * 0.1), mid.snapped(Vector3.ONE * 0.1), snappedf(c.distance_to(h.position), 0.01)])
		n.close += int(c.distance_to(mid) < 1.0)
		if c.distance_to(mid) < 1.0: nears.append([mid.snapped(Vector3.ONE * 0.1), "over the floor", snappedf(p.global_position.y - floorf(p.global_position.y / 4.5) * 4.5, 0.1), "boom", (L._boom - mid).snapped(Vector3.ONE * 0.01), "camera", (c - mid).snapped(Vector3.ONE * 0.01), "looks", (-L.cam.global_basis.z).snapped(Vector3.ONE * 0.01), snappedf(L._duck, 0.01)])
		if not h:
			var u := S.intersect_ray(PhysicsRayQueryParameters3D.create(c, mid, 1 << 20)); if u:
				var where := "robot in it" if u.position.distance_to(mid) < 0.40 else ("camera in it" if u.position.distance_to(c) < 0.30 else "between"); n.veiled += int(where != "robot in it"); var key := "%s: %s" % [where, names[u.collider.name]]; tally[key] = tally.get(key, 0) + 1
				if where != "robot in it": veils.append([c.snapped(Vector3.ONE * 0.1), mid.snapped(Vector3.ONE * 0.1), u.position.snapped(Vector3.ONE * 0.01), names[u.collider.name]])
	print("RESULT LENS %s %s inside %.2f%% behind %.2f%% veiled %.2f%% closer than a metre %.1f%% of %d %s" % [g.arena.cfg.id, "gun" if a.has("gun") else "melee", 100.0 * n.inside / n.looks, 100.0 * n.behind / n.looks, 100.0 * n.veiled / n.looks, 100.0 * n.close / n.looks, n.looks, worst.slice(0, 2)])
	var order := tally.keys(); order.sort_custom(func(x: String, y: String) -> bool: return tally[x] > tally[y])
	for k: String in order.slice(0, 9): print("RESULT   %5.2f%% %s" % [100.0 * tally[k] / n.looks, k])
	for i in range(0, veils.size(), maxi(1, veils.size() / 3)): print("RESULT   e.g. ", veils[i])
	if a.has("nears"): for i in range(0, nears.size(), maxi(1, nears.size() / 12)): print("RESULT   near ", nears[i])
