class_name City
## Narrow arenas many storeys high. A plan in Plans says which 4 m cells of which storey are building, room, deck or air; this works out
## the walls, railings, braces, ceilings and stairs between them, what is solid, and how the bots get about.
## The pieces themselves are drawn in Facade.

const C := 4.0          # metres to a cell
const AIR := 0; const STREET := 1; const DECK := 2; const ROOM := 3; const ROOF := 4; const STAIR := 5; const LAVA := 6 # what one stands on in a cell
const SIDES := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "w": Vector2i(-1, 0)}
const WAYS := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]

var a: Arena
var P: Dictionary       # the plan
var W: int; var H: int; var L: int
var T := 4.5            # metres to a storey
var rock: Array = []    # [storey][cell]: 1 where a building is
var on: Array = []      # [storey][cell]: what one stands on there
var coat: Array = []    # per column: which finish its building has
var full: Dictionary = {} # cells something already stands in
var flights: Array = [] # stairs: [storey, cell, way]
var ids: Dictionary = {} # path points by storey and cell
var lit: Array = []     # where lamps hang already
var bare: Dictionary = {} # edges left without a railing: [storey, cell, way]
var R := 0              # the storey the ground is on, where the arena starts at the bottom of a hole
var holes: Dictionary = {} # cells of a room without a floor: nothing stands between them and the rest of it
var perch: Dictionary = {} # braced ledges: [storey, cell, side its wall is on] -> path point
var leaps: Dictionary = {} # path steps that take a wall jump: (from, to) -> {foot, n, to}
const OUT := 1.75       # how far a ledge sticks out

func _init(arena: Arena) -> void: a = arena
func ix(c: Vector2i) -> int: return c.y * W + c.x
func inside(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H
func coat_at(l: int, i: int) -> String: return P.coats[0] if l < int(P.get("rim", P.get("sea", 0))) else coat[i] # below ground every house is rock, and a pier in the melt is a pier
func hue(i: int) -> String: return coat[i] if P.has("abyss") else "" # walkways are one colour everywhere, except where a colour says whose they are
func solid(l: int, c: Vector2i) -> bool: return not inside(c) or (l >= 0 and l < L and rock[l][ix(c)] == 1) or l < 0
func stands(l: int, c: Vector2i) -> int: return on[l][ix(c)] if inside(c) and l >= 0 and l <= L else AIR
func at(l: float, x: float, z: float) -> Vector3: return Vector3((x - W * 0.5 + 0.5) * C, l * T, (z - H * 0.5 + 0.5) * C)
func pos(l: int, c: Vector2i) -> Vector3: return at(l, c.x, c.y)
static func turned(w: Vector2i) -> Basis: return Basis(Vector3.UP, atan2(w.x, w.y)) # +z of a piece looks that way

# ---------------------------------------------------------------- reading the plan

func build() -> void:
	P = Plans.ALL[a.cfg.plan]; W = P.size[0]; H = P.size[1]; L = P.size[2]; T = P.get("tall", 4.5); R = P.get("rim", 0)
	for l in L + 1:
		var r := PackedByteArray(); r.resize(W * H); r.fill(0); rock.append(r); on.append(r.duplicate())
	coat.resize(W * H); coat.fill(P.coats[0])
	for op: Array in P.ops: _op(op)
	for c in W * H: # the ground, and every roof
		var q := Vector2i(c % W, c / W)
		if rock[0][c] == 0 and on[0][c] == AIR: on[0][c] = LAVA if P.has("sea") else STREET
		for l in range(1, L + 1): if (rock[l - 1][c] == 1 or on[l - 1][c] == ROOM) and (l == L or rock[l][c] == 0) and on[l][c] == AIR and not holes.has([l, q]) and not q.x in [0, W - 1] and not q.y in [0, H - 1]: on[l][c] = ROOF
	a.half = Vector2(W, H) * C * 0.5; a.limit = maxf(W, H) * C; a.roof = L * T + float(P.get("sky", 12.0)); if P.has("abyss"): a.half += Vector2.ONE * float(P.room); a.bottom = P.abyss; a.deadly = true
	_shapes(); _faces(); _floors(); _paths(); _launchers(); _climbs(); if P.has("sea"): Plant.site(self)
	_things(); _spots(); _lamps(); _rain()
	if P.has("abyss"): Citadel.furnish(self)
	elif P.has("sea"): Plant.furnish(self)
	else: Facade.lines(self)
	if R > 0: Facade.shaft(self)
	Facade.skyline(self); Facade.plain(self)

func _each(op: Array, from: int, f: Callable) -> void: # x0, z0, x1, z1 starting at op[from]
	for z in range(op[from + 1], op[from + 3] + 1): for x in range(op[from], op[from + 2] + 1): if x >= 0 and z >= 0 and x < W and z < H: f.call(z * W + x)
func _op(op: Array) -> void:
	match op[0]:
		"block": _each(op, 2, func(c: int) -> void: # storeys, rectangle, finish
			for l in mini(op[1], L + 1): rock[l][c] = 1; on[l][c] = AIR
			coat[c] = op[6])
		"dig": for l in range(op[1], op[2] + 1): _each(op, 3, func(c: int) -> void: rock[l][c] = 0; on[l][c] = AIR)
		"room": _each(op, 2, func(c: int) -> void: rock[op[1]][c] = 0; on[op[1]][c] = ROOM)
		"deck": _each(op, 2, func(c: int) -> void: rock[op[1]][c] = 0; on[op[1]][c] = DECK; if op.size() > 6: coat[c] = op[6])
		"stair":
			var w: Vector2i = SIDES[op[4]]; var c := Vector2i(op[2], op[3]); flights.append([op[1], c, w])
			for q: Vector2i in [c, c + w]: on[op[1]][ix(q)] = STAIR; rock[op[1]][ix(q)] = 0; on[op[1] + 1][ix(q)] = AIR; rock[op[1] + 1][ix(q)] = 0
		"bare": bare[[op[1], Vector2i(op[2], op[3])]] = true
		"hole": for l in range(op[1], op[2] + 1): rock[l][ix(Vector2i(op[3], op[4]))] = 0; on[l][ix(Vector2i(op[3], op[4]))] = AIR; holes[[l, Vector2i(op[3], op[4])]] = true
		"ledge": perch[[op[1], Vector2i(op[2], op[3]), SIDES[op[4]]]] = -1

# ---------------------------------------------------------------- what is solid

## Rectangles that cover every marked cell of a storey, big ones first come first served.
func _rects(mark: Callable) -> Array:
	var used := {}; var out := []
	for z in H:
		for x in W:
			var c := Vector2i(x, z)
			if used.has(c) or not mark.call(c): continue
			var w := 1; while x + w < W and not used.has(Vector2i(x + w, z)) and mark.call(Vector2i(x + w, z)): w += 1
			var h := 1; var ok := true
			while ok and z + h < H:
				for i in w: if used.has(Vector2i(x + i, z + h)) or not mark.call(Vector2i(x + i, z + h)): ok = false
				if ok: h += 1
			for i in w: for j in h: used[Vector2i(x + i, z + j)] = true
			out.append(Rect2i(x, z, w, h))
	return out
func _hitbox(r: Rect2i, y0: float, y1: float, shrink := 0.0) -> void:
	var s := BoxShape3D.new(); s.size = Vector3(r.size.x * C - shrink, y1 - y0, r.size.y * C - shrink)
	a._hit(s, Transform3D(Basis(), Vector3((r.position.x + r.size.x * 0.5 - W * 0.5) * C, (y0 + y1) * 0.5, (r.position.y + r.size.y * 0.5 - H * 0.5) * C)))

var _shade := Parts.Builder.new() # plain boxes that throw the shadows of all the walls
func _dark(r: Rect2i, y0: float, y1: float, in_: float) -> void: Built.cube(_shade, Built.I, Vector3((r.position.x + r.size.x * 0.5 - W * 0.5) * C, (y0 + y1) * 0.5, (r.position.y + r.size.y * 0.5 - H * 0.5) * C), Vector3(r.size.x * C - in_, y1 - y0, r.size.y * C - in_), Color.WHITE, Vector2.ZERO)
func _shapes() -> void:
	if not P.has("abyss"): _hitbox(Rect2i(-1, -1, W + 2, H + 2), -3.0, 0.0 if not P.has("sea") else float(a.cfg.lava) - 0.42) # wading depth: from there a jump and a haul reach the edge
	var up := {} # blocks that are the same on several storeys make one tall box
	for l in L + 1:
		var now := {}
		for r: Rect2i in _rects(func(c: Vector2i) -> bool: return rock[l][ix(c)] == 1): now[r] = up.get(r, l); up.erase(r)
		for r: Rect2i in up: _hitbox(r, up[r] * T, l * T); _dark(r, up[r] * T - 0.6, l * T - 0.05, 1.0)
		up = now
	for r: Rect2i in up: _hitbox(r, up[r] * T, (L + 1) * T); _dark(r, up[r] * T - 0.6, (L + 1) * T, 1.0)
	for l in range(1, L + 1):
		for r: Rect2i in _rects(func(c: Vector2i) -> bool: return on[l][ix(c)] in [DECK, ROOM, ROOF] and rock[l - 1][ix(c)] == 0): _hitbox(r, l * T - 0.34, l * T); _dark(r, l * T - 0.30, l * T - 0.06, 0.1)
	var mi := MeshInstance3D.new(); mi.mesh = _shade.done(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; a.add_child(mi)
	# the same blocks hide what is behind them
	var v := PackedVector3Array(); var i := PackedInt32Array()
	for l in L:
		for r: Rect2i in _rects(func(c: Vector2i) -> bool: return rock[l][ix(c)] == 1):
			var o := Vector3((r.position.x - W * 0.5) * C + 0.6, l * T, (r.position.y - H * 0.5) * C + 0.6); var s := Vector3(r.size.x * C - 1.2, T, r.size.y * C - 1.2); var n := v.size()
			for q in 8: v.append(o + Vector3(s.x if q & 1 else 0.0, s.y if q & 2 else 0.0, s.z if q & 4 else 0.0))
			for q: int in [0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3]: i.append(n + q)
	var oc := ArrayOccluder3D.new(); oc.set_arrays(v, i); var oi := OccluderInstance3D.new(); oi.occluder = oc; a.add_child(oi); a.get_viewport().use_occlusion_culling = true

# ---------------------------------------------------------------- what is seen

func put(what: String, l: float, c: Vector2i, b: Basis, off := Vector3.ZERO, theme := "", variants := 1) -> void:
	a._structure(what, Transform3D(b, at(l, c.x, c.y) + b * off), theme, variants)

func _faces() -> void:
	for l in L + 1:
		for i in W * H:
			var c := Vector2i(i % W, i / W)
			if rock[l][i] == 1: continue
			var room: bool = on[l][i] == ROOM
			for w: Vector2i in WAYS:
				var n := c + w; var b := turned(-w); var off := Vector3(0, 0, -C * 0.5)
				if inside(n) and rock[l][ix(n)] == 1:
					var th: String = coat_at(l, ix(n))
					if l < R: put("city_hewn%d" % l, l, c, b, off, th, 5)
					elif room: put("city_in", l, c, b, off, th, 4)
					elif l == R: put("city_shop", l, c, b, off, th, 7)
					else: put("city_flat", l, c, b, off, th, 8)
				elif room and inside(n) and on[l][ix(n)] != ROOM and not holes.has([l, n]): # out of doors: a doorway where there is something to step onto, a window where there is not
					put("city_door" if perch.has([l, n, -w]) or (on[l][ix(n)] != AIR and on[l][ix(n)] != STAIR) else "city_sill", l, c, b, off, coat_at(l, i), 2)

func edge_open(l: int, c: Vector2i, w: Vector2i) -> bool: # a drop with nothing in the way
	var n := c + w
	return inside(n) and not solid(l, n) and stands(l, n) == AIR
## Where a flight of stairs arrives: nothing may stand across it.
func landing(l: int, c: Vector2i, w: Vector2i) -> bool:
	for f: Array in flights: if f[0] + 1 == l and c == f[1] + f[2] * 2 and w == -f[2]: return true
	return false
func railed(l: int, c: Vector2i, w: Vector2i) -> bool:
	if stands(l, c) != DECK or bare.has([l, c]): return false
	return (hash([l, c, w, 5]) % 100) >= int(P.get("gaps", 38))

func _floors() -> void:
	for l in L + 1:
		for i in W * H:
			if on[l][i] == LAVA: continue
			var c := Vector2i(i % W, i / W); var k: int = on[l][i]; var th: String = coat_at(l - (1 if k == ROOF else 0), i)
			if l > 0 and k == AIR and rock[l][i] == 0 and rock[l - 1][i] == 1: # the tops of the outermost houses, where nobody has any business
				put("city_roof", l, c, Basis(), Vector3.ZERO, th, 3)
				for w: Vector2i in WAYS: if not inside(c + w): put("city_parapet", l, c, turned(w), Vector3(0, 0, C * 0.5), th, 1)
			if k != ROOM and rock[l][i] == 0 and l < L and rock[l + 1][i] == 1: var dice := a.rng.state; put("city_lid", l + 1, c, Basis() if hash(c) % 2 else Basis(Vector3.UP, PI * 0.5), Vector3.ZERO, coat_at(l + 1, i), 2); a.rng.state = dice # a house that starts higher up has an underside; the dice are put back so that nothing else on the map moves
			if k == AIR or k == STAIR:
				if k == STAIR and l != R and l > 0 and (rock[l - 1][i] == 1 or on[l - 1][i] == ROOM): var dice := a.rng.state; put("city_roof", l, c, Basis(), Vector3.ZERO, coat_at(l - 1, i), P.get("floors", 3)); a.rng.state = dice # what one sees through the steps and beside them
				if k == STAIR and l == R: put("city_road" if R == 0 else "city_roof", l, c, Basis(), Vector3.ZERO, "" if R == 0 else th, 3)
				continue
			var turn := Basis(Vector3.UP, (hash([l, c]) % 4) * PI * 0.5)
			if l < R and k != ROOF: put("city_dirt", l, c, turn, Vector3.ZERO, th, 4)
			else: match k:
				STREET: put("city_road", l, c, turn, Vector3.ZERO, "", 3)
				ROOM: put("city_tile", l, c, turn, Vector3.ZERO, th, 2)
				ROOF: put("city_roof", l, c, turn, Vector3.ZERO, th, P.get("floors", 3))
				DECK: put("city_deck", l, c, Basis(Vector3.UP, PI * 0.5) if solid(l, c + Vector2i(1, 0)) or solid(l, c + Vector2i(-1, 0)) else Basis(), Vector3.ZERO, hue(i), 3)
			if k == ROOM and (l + 1 > L or solid(l + 1, c) or on[l + 1][i] != AIR): put("city_lid", l + 1, c, Basis() if hash(c) % 2 else Basis(Vector3.UP, PI * 0.5), Vector3.ZERO, th, 2)
			for w: Vector2i in WAYS:
				var n := c + w; var b := turned(w); var off := Vector3(0, 0, C * 0.5)
				if k == DECK and l > 0 and solid(l - 1, n): put("city_brace", l, c, turned(-w), Vector3(0, 0, -C * 0.5), hue(i), 1)
				if not edge_open(l, c, w) or perch.has([l, n, -w]): continue
				if landing(l, c, w): # the stairs come up here
					if k == DECK: put("city_lip", l, c, b, off, hue(i), 2)
					elif k == ROOF: a.rng.randi()
					continue
				if k == DECK: put("city_rail" if railed(l, c, w) else "city_lip", l, c, b, off, hue(i), 2)
				elif k == ROOF: put("city_curb", l, c, b, off, th, 1)
	for f: Array in flights: put("city_stair", f[0], f[1], turned(f[2]), Vector3(0, 0, -C * 0.5), hue(ix(f[1])), 1)
	for e: Array in perch: put("city_ledge", e[0], e[1], turned(-e[2]), Vector3(0, 0, -C * 0.5), "", 3)

## Something as wide as a post stands where four cells meet, so nobody cuts that corner.
func post(l: int, x: int, z: int) -> void: # the corner north-west of cell x, z
	var q := [Vector2i(x - 1, z - 1), Vector2i(x, z), Vector2i(x, z - 1), Vector2i(x - 1, z)]
	for i: int in [0, 2]: if ids.has([l, q[i]]) and ids.has([l, q[i + 1]]) and a.grid.are_points_connected(ids[[l, q[i]]], ids[[l, q[i + 1]]]): a.grid.disconnect_points(ids[[l, q[i]]], ids[[l, q[i + 1]]])
## Nobody walks here.
func shut(l: int, c: Vector2i) -> void: full[[l, c]] = true; if ids.has([l, c]): a.grid.set_point_disabled(ids[[l, c]], true)

# ---------------------------------------------------------------- getting about

func _paths() -> void:
	a.grid = AStar3D.new(); var g := a.grid; var n := 0
	for l in L + 1:
		for i in W * H:
			if on[l][i] in [AIR, LAVA]: continue
			var c := Vector2i(i % W, i / W); var p := pos(l, c)
			if on[l][i] == STAIR:
				for f: Array in flights:
					if f[0] == l and c == f[1]: p.y += T * 0.25
					elif f[0] == l and c == f[1] + f[2]: p.y += T * 0.75
			ids[[l, c]] = n; g.add_point(n, p); n += 1
	for key: Array in ids:
		var l: int = key[0]; var c: Vector2i = key[1]; var i: int = ids[key]
		if stands(l, c) == STAIR: continue
		for w: Vector2i in WAYS:
			var k := [l, c + w]
			if ids.has(k) and stands(l, c + w) != STAIR: g.connect_points(i, ids[k])
			elif edge_open(l, c, w) and not railed(l, c, w): # step off
				for q in range(l - 1, -1, -1):
					if solid(q, c + w): break
					if ids.has([q, c + w]): if stands(q, c + w) != STAIR: g.connect_points(i, ids[[q, c + w]], false)
					if ids.has([q, c + w]): break
		for w: Vector2i in [Vector2i(1, 1), Vector2i(1, -1)]: # corners, where both sides are open floor
			if ids.has([l, c + w]) and ids.has([l, c + Vector2i(w.x, 0)]) and ids.has([l, c + Vector2i(0, w.y)]) and not STAIR in [stands(l, c + w), stands(l, c + Vector2i(w.x, 0)), stands(l, c + Vector2i(0, w.y))]: g.connect_points(i, ids[[l, c + w]])
	for f: Array in flights:
		var c: Vector2i = f[1]; var w: Vector2i = f[2]; var l: int = f[0]; g.connect_points(ids[[l, c]], ids[[l, c + w]])
		if ids.has([l, c - w]): g.connect_points(ids[[l, c - w]], ids[[l, c]])
		if ids.has([l + 1, c + w * 2]): g.connect_points(ids[[l, c + w]], ids[[l + 1, c + w * 2]])

## Ledges, and the wall jumps that lead from one to the next: back to a wall, up, off it, and across to what is on the other side.
func _climbs() -> void:
	var g := a.grid; var n := g.get_point_count()
	for e: Array in perch: perch[e] = n; g.add_point(n, pos(e[0], e[1]) + Vector3(e[2].x, 0, e[2].y) * (C - OUT) * 0.5); n += 1
	for e: Array in perch:
		var l: int = e[0]; var c: Vector2i = e[1]; var w: Vector2i = e[2]; var i: int = perch[e]; var along := Vector2i(w.y, w.x).abs()
		if perch.has([l, c + along, w]): g.connect_points(i, perch[[l, c + along, w]])
		if ids.has([l, c + w]): g.connect_points(i, ids[[l, c + w]])
		for s: int in [-1, 1]: if ids.has([l, c + along * s]): g.connect_points(i, ids[[l, c + along * s]])
		for q in range(l - 1, -1, -1): # or drop
			if perch.has([q, c, w]): g.connect_points(i, perch[[q, c, w]], false); break
			if ids.has([q, c]): g.connect_points(i, ids[[q, c]], false); break
	if R <= 0: return
	for l in range(1, R + 1):
		for x in W * H:
			var c := Vector2i(x % W, x / W); if rock[l][x] == 1 or on[l][x] != AIR: continue
			for w: Vector2i in WAYS:
				var to: int = perch.get([l, c, w], -1); var far := to >= 0
				if to < 0 and holes.has([l, c]): to = ids.get([l, c + w], -1) # over the edge of a floor, in a chimney
				if to < 0: continue
				var f := c; var k := 1; while not solid(l - 1, f - w) and k < 4: f -= w; k += 1
				var from: int = perch.get([l - 1, f, -w], ids.get([l - 1, f], -1)); if k > 2 or from < 0 or (k > 1 and not far): continue
				var wall := pos(l - 1, f) - Vector3(w.x, 0, w.y) * (C * 0.5 - 0.62); g.connect_points(from, to, false); leaps[Vector2i(from, to)] = {foot = wall, n = Vector3(w.x, 0, w.y), to = g.get_point_position(to)}
	for op: Array in P.ops: # a hook on a line, that a winch pulls up: ["hook", height in storeys, x, z, cell it throws you to]
		if op[0] != "hook": continue
		var p := at(op[1], op[2], op[3]); var to := pos(R, Vector2i(op[4], op[5])); var flat := to - p; flat.y = 0.0; var rise := to.y + 2.6 - (p.y - 2.0); var vy := sqrt(2.0 * a.grav * rise); var t := vy / a.grav + sqrt(2.0 * 2.6 / a.grav)
		a.pads.append({pos = p, up = Vector3.UP, vel = flat / t + Vector3.UP * vy, land = to, hook = true})
		for e: Array in perch:
			var w: Vector2i = e[2]; var s := pos(e[0], e[1]) + Vector3(w.x, 0, w.y) * (C * 0.5 - 0.62); var d := p - s; var way := Vector3(-w.x, 0, -w.y)
			if solid(e[0], e[1] + w) and d.y > 3.5 and d.y < 6.0 and d.dot(way) > 1.5 and absf(d.dot(way.cross(Vector3.UP))) < 3.0: var j: int = ids[[R, Vector2i(op[4], op[5])]]; g.connect_points(perch[e], j, false); leaps[Vector2i(perch[e], j)] = {foot = s, n = way, to = p, land = to, hook = true}

## Is a robot flying through p in the way of anything?
func _blocked(p: Vector3, floor_from: float) -> bool:
	for dx: float in [-0.55, 0.55]:
		for dz: float in [-0.55, 0.55]:
			for dy: float in [0.1, 1.9]:
				var q := p + Vector3(dx, dy, dz); var c := Vector2i(int(floorf(q.x / C + W * 0.5)), int(floorf(q.z / C + H * 0.5))); var l := int(floorf(q.y / T))
				if not inside(c): return true
				if l <= L and l >= 0 and rock[l][ix(c)] == 1: return true
				var up := int(roundf(q.y / T)); if up > 0 and up <= L and absf(q.y - up * T + 0.17) < 0.30 and on[up][ix(c)] in [DECK, ROOM, ROOF] and absf(up * T - floor_from) > 0.5: return true
	return false

func _launchers() -> void:
	for op: Array in P.ops:
		if op[0] != "pad": continue
		var from := at(op[1], op[2], op[3]); var to := at(op[4], op[5], op[6]); full[[op[1], Vector2i(op[2], op[3])]] = true; var done := false
		for lift: float in [1.7, 2.4, 3.2, 4.2, 5.4, 6.8, 8.4, 10.5]:
			var top := maxf(from.y, to.y) + lift; var s := from + Vector3.UP * 0.4; var g := a.grav; var vy := sqrt(2.0 * g * (top - s.y)); var t := vy / g + sqrt(2.0 * (top - to.y) / g); var flat := to - s; flat.y = 0.0; var ok := top < a.roof - 1.0
			for q in range(1, 40): var u := t * q / 40.0; var p := s + flat * (u / t) + Vector3.UP * (vy * u - 0.5 * g * u * u); if ok and p.distance_to(to) > 1.5 and p.distance_to(from) > 1.0 and _blocked(p, to.y if u > vy / g else from.y): ok = false
			if ok: a._pad(from + Vector3.UP * 0.1, Vector3.UP, flat / t + Vector3.UP * vy, to); done = true; break
		if not done: print("CITY pad %s has no clear way" % [op]); continue
		var i: int = ids.get([op[1], Vector2i(op[2], op[3])], -1); var j: int = ids.get([op[4], Vector2i(op[5], op[6])], -1)
		if i >= 0 and j >= 0: a.grid.connect_points(i, j, false)
		else: print("CITY pad %s starts or ends in the air" % [op])

## Things that stand about, from the plan: ["thing", what, storey, x, z, quarter turns]
func _things() -> void:
	for op: Array in P.ops:
		match op[0]:
			"thing":
				var c := Vector2i(roundi(op[3]), roundi(op[4])); full[[op[2], c]] = true; a._taken.append([at(op[2], op[3], op[4]), 1.4]); a._structure("city_" + op[1], Transform3D(Basis(Vector3.UP, op[5] * PI * 0.5), at(op[2], op[3], op[4])), coat_at(op[2] - (1 if stands(op[2], c) == ROOF else 0), ix(c)) if op.size() < 7 else String(op[6]), 2); var wide: float = Facade.WIDE.get(op[1], 0.0)
				for k: Array in ids: if wide > 0.0 and k[0] == op[2] and pos(k[0], k[1]).distance_to(at(op[2], op[3], op[4])) < wide + 0.9: a.grid.set_point_disabled(ids[k], true); full[k] = true
				if ids.has([op[2], c]): a.grid.set_point_weight_scale(ids[[op[2], c]], 2.5)
			"heavy": a.heavy_spots.append({pos = at(op[1], op[2], op[3]) + Vector3.UP * 0.2, up = Vector3.UP}); full[[op[1], Vector2i(op[2], op[3])]] = true

func _spots() -> void:
	var r := RandomNumberGenerator.new(); r.seed = a.cfg.seed; var all := ids.keys().filter(func(k: Array) -> bool: return not full.has(k) and stands(k[0], k[1]) != STAIR)
	for i in range(all.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t: Array = all[i]; all[i] = all[j]; all[j] = t
	if R > 0: # everybody starts at the bottom, and most of what is worth having is not there
		var top := all.filter(func(k: Array) -> bool: return k[0] >= R); var low := all.filter(func(k: Array) -> bool: return k[0] == 0); a.rim = R * T; a.places.append_array((top + low.slice(0, top.size() / 8)).map(func(k: Array) -> Dictionary: return {pos = pos(k[0], k[1]), up = Vector3.UP}))
		for k: Array in low: a.spawns.append({pos = pos(k[0], k[1]) + Vector3.UP * 0.3, up = Vector3.UP})
		all = low.slice(0, 8) + top.slice(0, 40)
	for i in all.size():
		var p := pos(all[i][0], all[i][1])
		if i < 90 and R == 0: a.spawns.append({pos = p + Vector3.UP * 0.3, up = Vector3.UP})
		if i < 48: a.item_spots.append({pos = p + Vector3.UP * 0.2, up = Vector3.UP})

## Lamps: the signs first, then under ceilings and walkways wherever it would be dark.
func glow_at(p: Vector3, c: Color, e: float, r: float) -> void: lit.append(p); a._lamp(p, c, e, r)
func _lamps() -> void:
	for op: Array in P.ops:
		if op[0] == "sign": Facade.sign(self, op)
		elif op[0] == "hang": Facade.hang(self, op)
	var gap: float = P.get("lamp_gap", 8.0); var tones: Array = P.get("lamps", ["ffc890"])
	for k: int in [ROOM, DECK]:
		for l in L:
			for i in W * H:
				var c := Vector2i(i % W, i / W); var roofed: bool = on[l + 1][i] in [DECK, ROOM, ROOF] or rock[l + 1][i] == 1
				if on[l][i] in [AIR, STAIR, LAVA] or not roofed or (on[l][i] == ROOM) != (k == ROOM): continue
				var p := at(l + 1, c.x, c.y) - Vector3.UP * 0.95; var near := false
				for q: Vector3 in lit: if q.distance_to(p) < gap: near = true; break
				if near: continue
				var tone: String = tones[hash([l, c]) % tones.size()] if k == DECK else String(a._theme(coat_at(l, i)).build[2])
				if k == DECK: a._structure("city_bulb", Transform3D(turned(WAYS[hash(c) % 2 * 2]), at(l + 1, c.x, c.y) - Vector3.UP * 0.38), "", 1)
				glow_at(p, Color(tone), P.get("lamp_e", 1.6), P.get("lamp_r", 9.0))

## How high the topmost floor of every cell is: above it, it rains.
func _rain() -> void:
	if float(a.cfg.get("pour", 0.0)) <= 0.0: return
	var im := Image.create(W, H, false, Image.FORMAT_RF)
	for i in W * H:
		var top := 0.0
		for l in L + 1:
			if rock[l][i] == 1: top = (l + 1) * T
			elif on[l][i] in [DECK, ROOM, ROOF]: top = l * T
		im.set_pixel(i % W, i / W, Color(top, 0, 0))
	var r := RandomNumberGenerator.new(); r.seed = 5; var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var x := PackedInt32Array()
	for q in int(1500 * float(a.cfg.pour)):
		var p := Vector3(r.randf() * 26.0, r.randf() * 18.0, r.randf() * 26.0); var e := Vector2(r.randf(), r.randf())
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(p); u.append(c); w.append(e)
		for c: int in [0, 1, 2, 0, 2, 3]: x.append(q * 4 + c)
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = v; g[Mesh.ARRAY_TEX_UV] = u; g[Mesh.ARRAY_TEX_UV2] = w; g[Mesh.ARRAY_INDEX] = x; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g)
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/rain.gdshader"); s.set_shader_parameter("cover", ImageTexture.create_from_image(im)); s.set_shader_parameter("cells", Vector2(W, H))
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = s; mi.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; a.add_child(mi)

## For the dev tools: which standing places can't be reached from the street, or not be left again.
func report() -> Array:
	var bad := []; var g := a.grid; var root: int = ids[[int(P.get("sea", 0)), Vector2i(P.root[0], P.root[1])]]; var into := a._flood(root, []); var rev := []
	for i in g.get_point_count(): rev.append([])
	for i in g.get_point_count(): for j in g.get_point_connections(i): rev[j].append(i)
	var out := a._flood(root, rev)
	for k: Array in ids:
		if g.is_point_disabled(ids[k]): continue
		if not into.has(ids[k]) or not out.has(ids[k]): bad.append("%d:%s,%s%s" % [k[0], k[1].x, k[1].y, "" if into.has(ids[k]) else " cut off"])
	for e: Array in perch: if not into.has(perch[e]) or not out.has(perch[e]): bad.append("ledge %d:%s,%s%s" % [e[0], e[1].x, e[1].y, "" if into.has(perch[e]) else " cut off"])
	for op: Array in P.ops: # nothing hangs in the air or stands in a wall
		if op[0] in ["thing", "heavy"]:
			var n := 1 if op[0] == "heavy" else 2; var c := Vector2i(roundi(op[n + 1]), roundi(op[n + 2])); if stands(op[n], c) in [AIR, LAVA, STAIR] or solid(op[n], c): bad.append("%s %s stands on nothing" % [op[0], op.slice(1, 5)])
	return bad
func show_plan() -> String:
	var s := ""
	for l in L + 1:
		s += "storey %d\n" % l
		for z in H:
			var t := ""
			for x in W: var c := Vector2i(x, z); t += "#" if rock[l][ix(c)] else [" ", ".", "=", "o", "^", "/", "~"][on[l][ix(c)]]
			s += "  %2d %s\n" % [z, t]
	return s
