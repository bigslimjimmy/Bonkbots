extends Node
## Dev only: how an arena plays, in numbers. godot --headless --path . -- --test --flow --map=8 [--secs=60 --bots=11]
## First the place itself: how wide the ways are, where they end, how far one sees and from where one is seen. Then a match of bots: where they come in and how that goes.
func run(t: Node, m: Node) -> void:
	var a := {}; for s in OS.get_cmdline_user_args(): var q := s.trim_prefix("--").split("="); a[q[0]] = q[1] if q.size() > 1 else "1"
	var secs := float(a.get("secs", "60")); m.start({mode = int(a.get("mode", "1")), bots = int(a.get("bots", "11")), minutes = 60, rounds = 1, cap = 0, diff = 2, map = int(a.get("map", "1")), mallet = int(a.get("mallet", "0"))}); await t.ready_(m); var g: Match = m.game; if g.state != "live": g.begin_play()
	var A := g.arena; var S := A.get_world_3d().direct_space_state; var ray := func(o: Vector3, e: Vector3) -> Dictionary: return S.intersect_ray(PhysicsRayQueryParameters3D.create(o, e, 1))
	print("RESULT FLOW %s  %d places to come in, %d for items, %d for heavy weapons, %d pads, play field %s" % [A.cfg.id, A.spawns.size(), A.item_spots.size(), A.heavy_spots.size(), A.pads.size(), A.half * 2.0 if A.flat() else A.limit])
	# coming in
	var edge := 0; var tight := []; for s: Dictionary in A.spawns:
		var least := 99.0; var b := Arena.frame(Vector3.ZERO, s.up).basis; for i in 16: var d := b * Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0)); var h: Dictionary = ray.call(s.pos + s.up * 0.9, s.pos + s.up * 0.9 + d * 6.0); if h: least = minf(least, h.position.distance_to(s.pos + s.up * 0.9))
		if A.flat() and (absf(s.pos.x) > A.half.x - 0.9 or absf(s.pos.z) > A.half.y - 0.9): edge += 1
		if least < 0.7: tight.append([(s.pos as Vector3).snapped(Vector3.ONE * 0.1), snappedf(least, 0.01)])
	print("RESULT   on the very edge of the field %d, less than 0.7 m from a wall %d %s" % [edge, tight.size(), tight.slice(0, 4)])
	if A.grid:
		var pts := []; for i in A.grid.get_point_ids(): if not A.grid.is_point_disabled(i) and A.grid.get_point_connections(i).size() > 0: pts.append(i)
		var dice := RandomNumberGenerator.new(); dice.seed = 5; var P: Array[Vector3] = []; for k in mini(260, pts.size()): P.append(A.grid.get_point_position(pts[dice.randi() % pts.size()]) + Vector3.UP * 1.6)
		# how wide: the narrowest way across, over eight directions
		var wide := []; var slim := []; for p: Vector3 in P:
			var w := 99.0; for i in 8: var d := Vector3(cos(i * PI / 8.0), 0, sin(i * PI / 8.0)); var c := p - Vector3.UP * 0.7; var x: Dictionary = ray.call(c, c + d * 9.0); var y: Dictionary = ray.call(c, c - d * 9.0); w = minf(w, (x.position.distance_to(c) if x else 9.0) + (y.position.distance_to(c) if y else 9.0))
			wide.append(w); if w < 3.5: slim.append([snappedf(w, 0.1), p.snapped(Vector3.ONE)])
		wide.sort(); slim.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); print("RESULT   width of the ways: p5 %.1f p25 %.1f p50 %.1f m, narrower than 3.5 m: %d%%  %s" % [wide[wide.size() / 20], wide[wide.size() / 4], wide[wide.size() / 2], 100 * slim.size() / P.size(), slim.slice(0, 5)])
		# how far one sees
		var seen := 0; var all := 0; var far := []; var open := []; for i in P.size():
			var n := 0; var k := 0; for j in P.size(): if i != j: k += 1; if P[i].distance_to(P[j]) < 160.0 and not ray.call(P[i], P[j]): n += 1; if j > i: far.append(P[i].distance_to(P[j]))
			open.append(float(n) / k); seen += n; all += k
		far.sort(); open.sort(); print("RESULT   sightlines: %.0f%% of all pairs of places see each other, p50 %.0f p95 %.0f longest %.0f m; the most open place is seen from %.0f%%, the middle one from %.0f%%" % [100.0 * seen / maxi(all, 1), far[far.size() / 2] if far else 0.0, far[far.size() * 95 / 100] if far else 0.0, far[-1] if far else 0.0, 100.0 * open[-1], 100.0 * open[open.size() / 2]])
		# ways round: places that are a dead end, and places everybody has to pass
		var dead := 0; var near := {}
		for i: int in pts:
			var c := {}; for j in A.grid.get_point_connections(i): c[j] = true
			near[i] = c
		for i: int in pts: for j: int in near[i].keys(): if near.has(j): near[j][i] = true
		for i: int in pts: dead += int(near[i].size() <= 1)
		print("RESULT   %d places to walk on, %d dead ends, %d necks everybody has to pass (the smaller side at least a twentieth)" % [pts.size(), dead, _necks(pts, near).size()])
		for h: Dictionary in A.heavy_spots:
			var n := 0; var near_ := 1e9
			for q: Vector3 in P: n += int(not ray.call(h.pos + h.up * 1.0, q))
			for s: Dictionary in A.spawns: near_ = minf(near_, s.pos.distance_to(h.pos))
			print("RESULT   heavy at %s: seen from %.0f%%, nearest way in %.0f m, height %.0f" % [(h.pos as Vector3).snapped(Vector3.ONE), 100.0 * n / P.size(), near_, h.pos.y])
	# and with somebody in it
	var born := {}; var stat := {n = 0, sight = 0, near = 0, quick = 0, hit = 0, d = []}; var lives := []; var deaths := {}; var was := {}; var hulls := {}; g.player.pilot.set_process(false)
	for r: Robot in g.robots: was[r] = r.alive
	for i in int(secs * 60.0):
		await t.ticks(1); if not is_instance_valid(g) or g.state != "live": break
		for r: Robot in g.robots:
			if r == g.player: continue
			if r.alive and not was[r]:
				stat.n += 1; born[r] = [g.clock, false]; hulls[r] = r.hull + r.shield; var near := 1e9; var seen := false
				for o: Robot in g.robots: if o.alive and r.enemy_of(o) and o != g.player: near = minf(near, o.global_position.distance_to(r.global_position)); seen = seen or (o.global_position.distance_to(r.global_position) < 90.0 and not ray.call(o.eye(), r.chest()))
				stat.sight += int(seen); stat.near += int(near < 18.0); stat.d.append(near)
			if born.has(r) and r.alive and not born[r][1] and r.hurt_t < 0.05: born[r][1] = true; stat.hit += int(born[r][0] - g.clock < 3.0)
			if not r.alive and was[r]:
				if born.has(r): lives.append(born[r][0] - g.clock); stat.quick += int(lives[-1] < 4.0)
			was[r] = r.alive
	stat.d.sort(); lives.sort(); var n: int = maxi(stat.n, 1)
	print("RESULT   %d came in during %d s: an enemy had them in sight at once %d%%, one within 18 m %d%%, nearest enemy p50 %.0f m; hit within 3 s %d%%, dead within 4 s %d%%; a life lasts %.0f s (p50)" % [stat.n, secs, 100 * stat.sight / n, 100 * stat.near / n, stat.d[stat.d.size() / 2] if stat.d else 0.0, 100 * stat.hit / n, 100 * stat.quick / n, lives[lives.size() / 2] if lives else 0.0])

## Places without which the arena falls into pieces.
func _necks(pts: Array, near: Dictionary) -> Array:
	var num := {}; var low := {}; var size := {}; var up := {}; var out := []; var count := 0
	for root: int in pts:
		if num.has(root): continue
		var stack := [[root, near[root].keys(), 0]]; num[root] = count; low[root] = count; size[root] = 1; up[root] = -1; count += 1
		while stack.size():
			var f: Array = stack[-1]
			if f[2] < f[1].size():
				var j: int = f[1][f[2]]; f[2] += 1
				if not near.has(j): continue
				if not num.has(j): num[j] = count; low[j] = count; size[j] = 1; up[j] = f[0]; count += 1; stack.append([j, near[j].keys(), 0])
				elif j != up[f[0]]: low[f[0]] = mini(low[f[0]], num[j])
			else:
				stack.pop_back(); var p: int = up[f[0]]
				if p >= 0:
					low[p] = mini(low[p], low[f[0]]); size[p] += size[f[0]]
					if low[f[0]] >= num[p] and mini(size[f[0]], pts.size() - size[f[0]]) * 20 >= pts.size() and p != root: out.append(p)
	return out
