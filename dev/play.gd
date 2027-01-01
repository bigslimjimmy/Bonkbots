extends RefCounted
## Dev only, part of dev/test.gd: how it runs and jumps, the dash, kits and lost arms, sweeps and poise, tokens, Rocket Bonk.
## godot --headless --path . -- --test --play [--only=moves,kits]
var T: Node      # the checks count there
var g: Match
var p: Robot
var v: Robot
var at := Vector3.ZERO
var fl: StaticBody3D

func ticks(k: int) -> void: await T.ticks(k)
func ok(what: String, yes: bool, extra: Variant = "") -> void: T.ok(what, yes, extra)
func note(what: String, x: Variant) -> void: print("RESULT note  %s %s" % [what, x])

func run(t: Node, m: Node) -> void:
	T = t; var only := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.substr(7)
	for part: String in ["moves", "ground", "limbs", "blows", "lines", "carry", "hands", "pay", "notes", "looks", "frames"]:
		if (only == "" and part in ["looks", "frames"]) or (only != "" and not part in only.split(",")): continue
		await call("_" + part, m); m.to_menu(); await ticks(3)

## A match without anybody's hands on the controls, on a floor of its own high over the arena.
func floor_(m: Node, more := {}) -> void:
	var rules := {mode = 1, bots = 3, minutes = 60, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 0}; rules.merge(more, true); m.start(rules); await T.ready_(m); g = m.game; p = g.player; v = g.robots[1]
	for r: Robot in g.robots: if r != p: r.brain = null
	g._sky = 1e9; if g.state != "live": g.begin_play()
	at = g.arena.global_position + Vector3(0, 260, 0); while at.y > 20.0 and g.arena.contain(at + Vector3.UP * 14.0, Vector3.ZERO)[0] != at + Vector3.UP * 14.0: at.y -= 2.0
	fl = StaticBody3D.new(); fl.collision_layer = 1; g.add_child(fl); fl.global_position = at; box(Vector3(90, 1, 90), Vector3(0, -0.5, 0)); await ticks(2)
func box(size: Vector3, pos: Vector3) -> CollisionShape3D: var b := BoxShape3D.new(); b.size = size; var c := CollisionShape3D.new(); c.shape = b; fl.add_child(c); c.position = pos; return c
func put(o: Robot, q: Vector3, face := 0.0) -> void:
	o.duel.reset(); o.wind = 0.0; o.fire = false; o.stun_t = 0.0; o.global_position = at + q; o.velocity = Vector3.ZERO; o.aim_basis = Basis(Vector3.UP, face); o.up = Vector3.UP; o.pitch = 0.0; o.shield = o.shield_max; o.hull = o.hull_max; o.protect_t = 0.0; o.mv = Vector2.ZERO; o._flung = false; o.reset_physics_interpolation()

func _moves(m: Node) -> void:
	await floor_(m); var L := p.pilot; L.set_process(false); put(v, Vector3(40, 0, 40)); p.traits = {}; p.boost_t = 0.0; p.over_t = 0.0; p.light_t = 0.0; p.jump_t = 0.0; var dt := 1.0 / 60.0; var top := float(Defs.MOVE.run)
	var go := func(stick: Vector2, k: int, f: Callable) -> void: for i in k: p.mv = stick; await ticks(1); if f.call(i): return
	# from standing
	put(p, Vector3(0, 0.02, 30)); await ticks(6); var full := {t = 0.0, at = []}
	await go.call(Vector2(0, 1), 60, func(i: int) -> bool: full.at.append(snappedf(-p.velocity.z, 0.1)); full.t = (i + 1) * dt; return -p.velocity.z > top * 0.97)
	note("a run-up takes", [snappedf(full.t, 0.01), full.at]); ok("getting to full speed takes a short moment", full.t > 0.15 and full.t < 0.30, full)
	await go.call(Vector2(0, 1), 20, func(_i: int) -> bool: return false); var z := p.global_position.z; var stop := {t = 0.0}
	await go.call(Vector2.ZERO, 60, func(i: int) -> bool: stop.t = (i + 1) * dt; return p.velocity.length() < 0.3); note("and stopping", [snappedf(stop.t, 0.01), snappedf(z - p.global_position.z, 0.01)]); ok("it stops within a metre", z - p.global_position.z < 1.0 and stop.t < 0.3, [stop.t, z - p.global_position.z])
	# there and back
	await go.call(Vector2(1, 0), 40, func(_i: int) -> bool: return false); var x0 := p.global_position.x; var back := {t = 0.0, far = 0.0, turn = 0.0}
	await go.call(Vector2(-1, 0), 90, func(i: int) -> bool: back.t = (i + 1) * dt; back.far = maxf(back.far, p.global_position.x - x0); back.turn += dt * float(p.velocity.x > 0.0); return p.velocity.x < -top * 0.97)
	note("turning round", [snappedf(back.turn, 0.01), snappedf(back.t, 0.01), snappedf(back.far, 0.01)]); ok("turning round at a run it slides on for a moment", back.far > 0.4 and back.far < 1.2 and back.t < 0.45, back)
	# up
	put(p, Vector3(0, 0.02, 0)); await ticks(10); var y0 := p.global_position.y; var j := {top = 0.0, t = 0.0, hang = 0.0, y = []}; p.jump = true
	for i in 120: await ticks(1); var y := p.global_position.y - y0; j.y.append(y); j.top = maxf(j.top, y); if i > 4 and p.on_floor: j.t = (i + 1) * dt; break
	j.hang = j.y.filter(func(y: float) -> bool: return y > j.top * 0.85).size() * dt; var plain := 2.0 * sqrt(2.0 * j.top / g.arena.grav)
	note("a jump: height, seconds, of those near the top, and without the float", [snappedf(j.top, 0.01), snappedf(j.t, 0.01), snappedf(j.hang, 0.01), snappedf(plain, 0.01)]); ok("a jump gets as high as it says", absf(j.top - float(Defs.MOVE.jump)) < 0.12, j.top); ok("and hangs up there", j.t > plain * 1.08 and j.hang > 0.36, j)
	put(p, Vector3(0, 0.02, 38)); await go.call(Vector2(0, 1), 60, func(_i: int) -> bool: return false); var from := p.global_position; p.jump = true; await go.call(Vector2(0, 1), 100, func(i: int) -> bool: return i > 6 and p.on_floor); note("a jump at a run goes", snappedf(from.distance_to(p.global_position), 0.1))
	for way: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(-0.7071, -0.7071)]: put(p, Vector3(0, 0.02, 0)); await go.call(way, 30, func(_i: int) -> bool: return false); ok("full speed that way too: %s" % way, p.velocity.length() > top * 0.97, p.velocity.length())
	put(p, Vector3(0, 0.02, 0)); await ticks(10); p.jump = true; await go.call(Vector2(1, 0), 100, func(i: int) -> bool: return i > 6 and p.on_floor); var drift := p.global_position.x - at.x; note("steering in the air from standing", snappedf(drift, 0.01)); ok("the air can be steered in, a little", drift > 3.0 and drift < 7.5, drift)
	# off an edge
	put(p, Vector3(0, 0.02, 43.0), PI); await go.call(Vector2(0, 1), 120, func(_i: int) -> bool: return not p.on_floor); await go.call(Vector2(0, 1), 7, func(_i: int) -> bool: return false); p.jump = true; await ticks(2); ok("a jump a tenth of a second after the edge still counts", p.velocity.y > 4.0, p.velocity.y)
	L.set_process(true)

## What lies underfoot: ramps, stairs, seams between tiles, panels along a wall. And how far a blast throws somebody.
func slab(size: Vector3, xf: Transform3D) -> CollisionShape3D: var c := box(size, Vector3.ZERO); c.transform = xf; return c
func _ground(m: Node) -> void:
	await floor_(m); var L := p.pilot; L.set_process(false); put(v, Vector3(40, 0, 40)); p.traits = {}; p.boost_t = 0.0; var top := float(Defs.MOVE.run) * float(p.weapon().move); var dt := 1.0 / 60.0; var bits := []
	var drive := func(from: Vector3, face: float, stick: Vector2, k: int) -> Dictionary: # runs and notes the speed over the ground, how often the feet left it, and how the height jerks
		put(p, from, face); await ticks(4); var o := {v = [], air = 0, jerk = 0.0, end = Vector3.ZERO, y = []}; var vy := 0.0; var was := p.global_position
		for i in k:
			p.mv = stick; await ticks(1); var d := p.global_position - was; was = p.global_position; o.v.append(d.length() / dt); o.y.append(p.global_position.y - at.y); if i > 20: o.air += int(not p.on_floor); o.jerk = maxf(o.jerk, absf(d.y - vy));
			vy = d.y
		o.end = p.global_position - at; p.mv = Vector2.ZERO; return o
	# ramps, up and over the crest, and down again
	for deg: float in [15.0, 25.0, 35.0, 45.0]:
		var a := deg_to_rad(deg); var len_ := 9.0; var h := len_ * sin(a); var run := len_ * cos(a)
		var c := slab(Vector3(6, 1, len_), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, h * 0.5, -run * 0.5) - Basis(Vector3.RIGHT, a).y * 0.5)); var f := slab(Vector3(6, 1, 12), Transform3D(Basis(), Vector3(0, h - 0.5, -run - 6.0)))
		await ticks(2); var o: Dictionary = await drive.call(Vector3(0, 0.02, 6.0), 0.0, Vector2(0, 1), 150); var on: Array = o.v.slice(int(o.y.find_custom(func(y: float) -> bool: return y > h * 0.3)), int(o.y.find_custom(func(y: float) -> bool: return y > h * 0.8)))
		var up_v: float = on.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxi(1, on.size())
		var q: Dictionary = await drive.call(Vector3(0, h + 0.02, -run - 5.0), PI, Vector2(0, 1), 110); bits.append([deg, "up %.1f, off the floor %d" % [up_v, o.air], "down off the floor %d of %d" % [q.air, 90]]); ok("a ramp of %d degrees is run up at full speed" % deg, up_v > top * 0.93, up_v)
		c.free(); f.free()
	note("ramps", bits); bits = []
	# tiles that don't quite meet
	var tiles := []; for i in 24: tiles.append(slab(Vector3(5, 0.5, 1.0), Transform3D(Basis(Vector3.RIGHT, 0.02 * float(i % 3 - 1)), Vector3(0, -0.23 + 0.05 * float(i % 2) + 0.015 * float(i % 3), 20.0 - i * 1.02))))
	await ticks(2); var s: Dictionary = await drive.call(Vector3(0, 0.1, 27.0), 0.0, Vector2(0, 1), 200); var tail: Array = s.v.slice(25, 170); note("uneven tiles: slowest, off the floor, worst jerk in mm a tick", [snappedf(tail.min(), 0.1), s.air, snappedf(s.jerk * 1000.0, 1.0)]); ok("seams between tiles cost no speed", tail.min() > top * 0.85, tail.min()); for c: Node in tiles: c.free()
	# along a wall of panels, pushing into it
	var wall := []; for i in 20: wall.append(slab(Vector3(1, 4, 1.98), Transform3D(Basis(), Vector3(-1.2 - 0.04 * float(i % 2), 2, 20.0 - i * 2.0))))
	await ticks(2); s = await drive.call(Vector3(0, 0.02, 20.0), 0.0, Vector2(-0.5, 0.866), 150); tail = s.v.slice(40, 140); note("along panels, thirty degrees into them: mean and slowest, of %.1f" % (top * 0.866), [snappedf(tail.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / tail.size(), 0.1), snappedf(tail.min(), 0.1)]); ok("the edges of panels don't catch", tail.min() > top * 0.6, tail.min()); for c: Node in wall: c.free()
	# stairs
	var steps := []; for i in 14: steps.append(slab(Vector3(4, 0.25 * (i + 1), 0.42), Transform3D(Basis(), Vector3(0, 0.125 * (i + 1), -0.42 * i))))
	steps.append(slab(Vector3(4, 3.5, 12), Transform3D(Basis(), Vector3(0, 1.75, -0.42 * 13.5 - 6.0)))); await ticks(2); s = await drive.call(Vector3(0, 0.02, 8.0), 0.0, Vector2(0, 1), 170); var a0 := int(s.y.find_custom(func(y: float) -> bool: return y > 0.1)); var a1 := int(s.y.find_custom(func(y: float) -> bool: return y > 3.4))
	var d2: Dictionary = await drive.call(Vector3(0, 3.52, -14.0), PI, Vector2(0, 1), 130); note("14 steps: ticks up (at full speed %d), off the floor, down off the floor" % int(0.42 * 13 / top * 60.0), [a1 - a0, s.air, d2.air]); if "--trace" in OS.get_cmdline_user_args(): print("RESULT trace ", s.v.slice(a0 - 3, a0 + 40).map(func(x: float) -> float: return snappedf(x, 0.1)), s.y.slice(a0 - 3, a0 + 40).map(func(x: float) -> float: return snappedf(x, 0.01)))
	ok("stairs are run up without losing much", a0 >= 0 and a1 > a0 and a1 - a0 < 0.42 * 13 / top * 60.0 * 1.25, [a0, a1])
	var hung := [] # and from wherever one starts, however gently: nobody comes to a stop against a riser
	for push_: float in [1.0, 0.3]:
		for i in 5: var c := await drive.call(Vector3(0, 0.02, 0.75 + 0.03 * i), 0.0, Vector2(0, push_), int(30 + 35 / push_)) as Dictionary; if c.y[-1] < 0.9: hung.append([push_, i, snappedf(c.y[-1], 0.01)])
	ok("stairs can be started on from close by, at any pace", hung.is_empty(), hung)
	for c: Node in steps: c.free()
	# in the air
	put(p, Vector3(0, 0.02, 30)); for i in 40: p.mv = Vector2(0, 1); await ticks(1)
	var x0 := p.global_position.x; p.jump = true; var air := 0
	for i in 100:
		p.mv = Vector2(1, 0); await ticks(1); air += 1
		if i > 4 and p.on_floor: break
	note("a running jump, then hard to the side: metres across, forward speed left, seconds up", [snappedf(p.global_position.x - x0, 0.1), snappedf(-p.velocity.z, 0.1), snappedf(air * dt, 0.01)])
	put(p, Vector3(0, 0.02, 30)); for i in 40: p.mv = Vector2(1, 0); await ticks(1)
	p.jump = true; var cancel := 0
	for i in 100: p.mv = Vector2(-1, 0); await ticks(1); if p.velocity.x <= 0.0: cancel = i; break
	note("in the air, seconds until a strafe is turned round", snappedf(cancel * dt, 0.01)); await ticks(60)
	# blasts
	bits = []
	for flying: bool in [false, true]:
		for d: float in [1.0, 2.5, 4.0, 5.5]:
			put(p, Vector3(0, 0.02, 0)); await ticks(6); p.hull = 1e6; p.hull_max = 1e6; if flying: p.global_position.y += 2.0; p.on_floor = false; await ticks(1)
			g.explode(p.global_position + Vector3(d, 0.1, 0), 7.0, 1.0, v, "explosive", 0.45); var hi := 0.0; var vel := p.velocity
			for i in 150: await ticks(1); hi = maxf(hi, p.global_position.y - at.y); if i > 4 and p.on_floor: break
			await ticks(30); bits.append("%s %.1f m off: speed %.1f, up %.1f, lands %.1f m away" % ["flying" if flying else "standing", d, vel.length(), hi, (p.global_position - at).length()])
	for b: String in bits: note("blast", b)
	p.hull_max = p.tough(); p.hull = p.hull_max; L.set_process(true)

## What was asked for after 0.14.0: weight, three dashes, thirteen slots, the same start for all, names over heads.
func _notes(m: Node) -> void:
	await floor_(m); var top := {}; p.pilot.set_process(false)
	for l: int in [1, 5]:
		p.traits = Defs.levels(l); put(p, Vector3(0, 0.02, 20)); await T.ticks(4); for i in 50: p.mv = Vector2(0, 1); await T.ticks(1)
		top[l] = p.velocity.length(); p.mv = Vector2.ZERO; await T.ticks(30)
	note("metres a second at a run, without and with all of Speed", [snappedf(top[1], 0.01), snappedf(top[5], 0.01)]); ok("it runs slower than it used to, and Speed is worth a quarter more", top[1] < 7.2 and top[5] > top[1] * 1.24 and top[5] < 9.0, top)
	var blade: Dictionary = Defs.MELEE.sword; ok("and with a sword or a hammer hardly faster", blade.move < 1.08 and Defs.MELEE.hammer.move == blade.move, blade.move)
	for l: int in range(1, 6): # as many as the cells say, and then a wait
		p.traits = Defs.levels(1); p.traits.agility = l; put(p, Vector3(0, 0.02, 0)); await T.ticks(4); p.dashes = p.cells(); var n := 0
		for i in 6: p.dash_wait = 0.0; p.dash_t = 0.0; p._climb = 0.0; var was := p.dashes; p.mv = Vector2(0, 1 if i % 2 else -1); p.dash(); n += int(p.dashes < was - 0.5); await T.ticks(14)
		ok("Agility %d: %d dashes in a row" % [l, [1, 1, 2, 2, 3][l - 1]], n == [1, 1, 2, 2, 3][l - 1], [n, p.dashes])
	p.dashes = 0.0; await T.ticks(int(float(Defs.DASH.full) * 60.0) + 4); ok("a cell is back after %s seconds" % Defs.DASH.full, p.dashes >= 1.0 and p.dashes < 1.2, p.dashes); var b0 := p.band; p.dash_wait = 0.0; p.dash(); ok("and it is not paid with bandwidth", p.band == b0)
	# slots
	var all := Defs.fitted(Defs.levels(5)); ok("nobody has more than thirteen", Defs.slots_in(all) == Defs.TRAIT_SLOTS and all.values().min() >= 2 and all.values().max() == 3, all)
	var one := Defs.fitted({speed = 5, perception = 2, agility = 2, strength = 2, software = 2}); ok("five in one leaves two for each of the others", one.speed == 5 and Defs.slots_in(one) == 13, one); ok("the same for all is thirteen as well", Defs.slots_in(Defs.EVEN) == Defs.TRAIT_SLOTS and Defs.EVEN.size() == Defs.TRAITS.size())
	var far := Net.safe({traits = {speed = 5, perception = 5, agility = 5, strength = 5, software = 5}}); ok("nor does anybody who comes in from outside", Defs.slots_in(far.traits) == Defs.TRAIT_SLOTS, far.traits)
	for d in Defs.TIERS.size(): var R: Array = Match.pack({mode = 1, bots = 11, minutes = 5, rounds = 1, cap = 0, diff = d, map = 2, mallet = 1}, [Net.card()]).roster; ok("nor a bot: %s" % Defs.DIFFS[d], R.all(func(e: Dictionary) -> bool: return Defs.slots_in(e.traits) <= Defs.TRAIT_SLOTS), R.map(func(e: Dictionary) -> int: return Defs.slots_in(e.traits)))
	var was: Dictionary = Game.data.duplicate(true); var A: Dictionary = Game.data.lines.anthro; var X: Dictionary = Game.data.lines.xeno
	A.traits = Defs.levels(5); A.tokens = 40; A.slots = -1; X.traits = {speed = 4, perception = 4, agility = 3, strength = 3, software = 3}; X.tokens = 1; X.slots = -1; Game._modernise(); A = Game.data.lines.anthro; X = Game.data.lines.xeno
	ok("a career with everything keeps eight bought slots and gets the rest of its tokens back", A.slots == 8 and A.tokens == 40 + 140 - 52 and Defs.slots_in(A.traits) == 13, A); ok("and so does one with a lot", X.slots == 8 and X.tokens == 1 + 66 - 52 and Defs.slots_in(X.traits) == 13, X)
	var again: int = A.tokens; Game._modernise(); ok("but only once", Game.data.lines.anthro.tokens == again); Game.data = was
	# the page for it
	m.to_menu(); await T.ticks(3); Game.line.traits = {speed = 3, perception = 2, agility = 3, strength = 3, software = 2}; Game.line.slots = 8; Game.line.tokens = 99; m.menu.open(Menu.UPGRADES); await T.ticks(2); var press := func(i: int, way: String) -> void:
		var e := InputEventAction.new(); e.action = way; e.pressed = true; var b: Button = m.menu.buttons()[i]; b.grab_focus(); b.gui_input.emit(e); await T.ticks(2)
	await press.call(0, "ui_right"); ok("all thirteen in use: no more goes in, however many tokens there are", Game.line.traits.speed == 3 and Game.line.tokens == 99, Game.line.traits)
	await press.call(3, "ui_left"); await press.call(0, "ui_right"); ok("one taken out of Strength goes into Speed, for nothing", Game.line.traits.strength == 2 and Game.line.traits.speed == 4 and Game.line.tokens == 99, Game.line.traits)
	Game.data = was
	# everybody starts with the same
	for i in range(1, Defs.STARTS.size()):
		var give: Dictionary = Defs.STARTS[i][1]; m.start({mode = 0, bots = 7, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 1, start = i}); await T.ready_(m); g = m.game
		if give.has("arm"): ok("%s: a hammer in every hand" % Defs.STARTS[i][0], g.mallet and g.robots.all(func(r: Robot) -> bool: return r.cur == "mallet" and r.bat() == "hammer"), g.robots.map(func(r: Robot) -> String: return r.bat())); continue
		ok("%s: one in every hand, and a pistol" % Defs.STARTS[i][0], not g.mallet and g.robots.all(func(r: Robot) -> bool: return r.cur == "main" and r.slots.main.id == give.main and r.slots.side.id == "pistol" and r.slots.main.mag > 0 and r.slots.main.res > 0), g.robots.map(func(r: Robot) -> Array: return [r.slots.main, r.slots.side.id]))
		p = g.player; if g.state != "live": g.begin_play()
		p.protect_t = 99.0; p.slots.main.mag = 0; p.reload(); await T.ticks(200); ok("and it can be loaded again", p.slots.main.mag > 0, p.slots.main); g._take(p, "ammo"); ok("with what an ammo crate has for it", p.slots.main.res > 0, p.slots.main)
		p.die(null, "fist", "limb", Vector3.ZERO); await T.ticks(400); ok("the next robot starts with it as well", p.slots.main.id == give.main, p.slots.main)
	ok("Rocket Bonk stays what it is", int(Match.pack({mode = 2, bots = 3, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 0, mallet = 0, start = 1}, [Net.card()]).rules.start) == 0); ok("and nonsense from outside is no start", int(Net.safe_pack({rules = {start = 77}, order = [1], roster = [Net.card()]}).rules.start) < Defs.STARTS.size())

## Only photographs, in a real arena with a window: --only=looks --pics=DIR
func _looks(m: Node) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): T._dir = a.substr(7)
	var rules := {mode = 1, bots = 3, minutes = 60, rounds = 1, cap = 0, diff = 1, map = 6, mallet = 0}; m.start(rules); await T.ready_(m); g = m.game; p = g.player; v = g.robots[1]; var L := p.pilot
	for r: Robot in g.robots: if r != p: r.brain = null
	g._sky = 1e9; if g.state != "live": g.begin_play()
	var home: Vector3 = p.global_position; at = home; var face := p.aim_basis.get_euler().y; L.set_process(true); var pic := func(n_: String, k := 20) -> void: await ticks(k); await T._pic(n_)
	var stand := func(o: Robot, ahead: float, side: float, turn: float) -> void:
		var q: Vector3 = home + Basis(Vector3.UP, face) * Vector3(side, 0, -ahead); q.y = g.arena.height(q.x, q.z) + 0.05; o.spawn({pos = q, up = Vector3.UP, yaw = face + turn}); o.protect_t = 0.0
	stand.call(p, 0.0, 0.0, 0.0); stand.call(v, 4.5, 0.6, PI); L.view = p.aim_basis; await pic.call("look_whole", 120)
	p.shield = 0.0; v.shield = 0.0; v.lose_arm(p, "rifle", Vector3.RIGHT); await pic.call("look_their_arm", 14); p.lose_arm(v, "rifle", Vector3.RIGHT); await pic.call("look_my_arm", 40)
	p.kits = 2; p.use_kit(); await pic.call("look_kit", 30); await ticks(160); p.lose_leg(v, "rifle", Vector3.RIGHT, 1); await pic.call("look_my_leg", 40); p.regrow(); await ticks(40)
	Game.data.set.gun_view = 1; p.crouch = true; await pic.call("look_crouch", 50); p.crouch = false; p.lose_arm(v, "rifle", Vector3.RIGHT); await pic.call("look_arm_over", 50); p.regrow_arm(); Game.data.set.gun_view = 0
	for o: Robot in [p, v]: o.cur = "mallet"; o.arm()
	stand.call(p, 0.0, 0.0, 0.0); stand.call(v, 2.2, 0.0, PI); for o: Robot in [p, v]: o.cur = "mallet"; o.arm()
	p.duel.foe = v; await ticks(60); p.duel.sweep = true; for i in 6: await pic.call("look_sweep%d" % i, 9)

## Only photographs: how the two views from outside frame the robot. --only=frames --pics=DIR
func _frames(m: Node) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): T._dir = a.substr(7)
	if "--xeno" in OS.get_cmdline_user_args(): Game.data.kind = "xeno"
	m.start({mode = 1, bots = 3, minutes = 60, rounds = 1, cap = 0, diff = 1, map = 15, mallet = 0}); await T.ready_(m); g = m.game; p = g.player; v = g.robots[1]; var L := p.pilot
	for r: Robot in g.robots: if r != p: r.brain = null
	g._sky = 1e9; if g.state != "live": g.begin_play()
	L.set_process(true); var stand := func(o: Robot, ahead: float, side: float, turn: float) -> void: o.spawn({pos = Vector3(-34 + ahead, 4.55, 6.0 + side), up = Vector3.UP, yaw = -PI / 2 + turn}); o.protect_t = 0.0
	var pic := func(n_: String, k := 20) -> void: await ticks(k); await T._pic(n_)
	Game.data.set.gun_view = 1; stand.call(p, 0.0, 0.0, 0.0); stand.call(v, 12.0, 0.0, PI); await pic.call("frame_gun", 90); p.ads = true; await pic.call("frame_gun_zoom", 50); p.ads = false
	p.mv = Vector2(0, 1); await pic.call("frame_gun_run", 40); p.mv = Vector2.ZERO; Game.data.set.gun_view = 0
	for o: Robot in [p, v]: o.cur = "mallet"; o.arm()
	for q: Array in [["free", 9.0, false], ["near", 2.6, true], ["mid", 5.5, true], ["far", 8.6, true]]:
		stand.call(p, 0.0, 0.0, 0.0); stand.call(v, q[1], 0.0, PI); for o: Robot in [p, v]: o.cur = "mallet"; o.arm()
		L.view = p.aim_basis; p.duel.foe = v if q[2] else null; await pic.call("frame_" + q[0], 80)
	p.duel.foe = null # a heavy weapon that is about to come back, and one that lies there
	for q: Dictionary in g.pickups:
		if not q.kind in Defs.HEAVIES: continue
		q.on = false; q.t = 5.0; var B := Arena.frame(Vector3.ZERO, q.up, 0.0).basis; p.spawn({pos = q.pos + B.z * 7.0, up = q.up, yaw = 0.0}); p.protect_t = 0.0; L.view = p.aim_basis; L.tilt = -0.1; await pic.call("heavy_soon", 60); break

## Arms and legs that come off, one after the other, and the kit that puts them back.
func _limbs(m: Node) -> void:
	await floor_(m); var L := p.pilot; L.set_process(false); p.traits = {}; v.traits = {}
	put(p, Vector3(0, 0.02, 0)); put(v, Vector3(0, 0.02, -8)); p.kits = 1; p.mun = 2; await ticks(6); var side := p.global_basis * Vector3.RIGHT
	ok("a shot at the left arm is a shot at the arm", p.zone_at(p.global_position + Vector3(-0.42, 1.2, 0.0), Vector3(0, 0, 1)) == "arm" and p.zone_at(p.global_position + Vector3(0.42, 1.2, 0.0), Vector3(0, 0, 1)) == "limb", [p.zone_at(p.global_position + Vector3(-0.42, 1.2, 0.0), Vector3(0, 0, 1)), p.build.core])
	p.shield = 0.0; p.hull = p.hull_max * 0.5 + 30.0; p.hurt(30.0, v, "rifle", "arm", Vector3.BACK); await ticks(2)
	ok("enough of them take it off", p.armless and not p.handless and p.alive and p.cur == "side", [p.armless, p.hull, p.arm_dmg, p.cur]); ok("the big gun falls, the grenades stay in the belt", g.pickups.any(func(q: Dictionary) -> bool: return q.kind == "gun" and q.pos.distance_to(p.global_position) < 2.0))
	var had := p.mun; p.throw_munition(); p.swap(); ok("one hand throws nothing and swaps nothing", p.mun == had and p.cur == "side"); ok("now the other arm counts as one", p.zone_at(p.global_position + Vector3(0.42, 1.2, 0.0), Vector3(0, 0, 1)) == "arm")
	p.hull = p.hull_max * 0.4 + 26.0; p.hurt(26.0, v, "rifle", "arm", Vector3.BACK); await ticks(2); var mag: int = p.slots.side.mag; p.fire = true; await ticks(20); p.fire = false; ok("and off it comes: nothing to shoot with", p.handless and p.slots.side.mag == mag, [p.handless, p.slots.side.mag, mag])
	p.hurt_t = 9.0; p.use_kit(); await ticks(10); ok("a kit takes a moment", p.kit_t > 0.0 and p.armless); p.hurt(5.0, v, "rifle", "limb", Vector3.BACK); ok("a hit breaks that off, the kit is still there", p.kit_t <= 0.0 and p.kits == 1)
	var hull := p.hull; p.use_kit(); await ticks(54); ok("both arms are back, for one kit", not p.armless and not p.handless and p.kits == 0, [p.armless, p.kits]); ok("and it mended nothing else", p.hull <= hull + 0.5, [hull, p.hull]); p.use_kit(); ok("no kit, no nothing", p.kit_t <= 0.0)
	# legs
	put(p, Vector3(0, 0.02, 30)); p.kits = 2; await ticks(4); p.shield = 0.0; p.hull = p.hull_max * 0.55 + 24.0; p.leg_dmg = 0.0; p.hurt(24.0, v, "rifle", "leg", Vector3.BACK); await ticks(3); ok("a leg goes and it still stands", p.limp >= 0 and p.lost < 0 and p.alive and p.low_k <= 0.0, [p.limp, p.lost, p.hull])
	for i in 60: p.mv = Vector2(0, 1); await ticks(1)
	var sp := -p.velocity.z; note("hopping, metres a second", snappedf(sp, 0.1)); ok("it hops along, slowly", sp > 3.0 and sp < 5.0, sp); p.shield = 0.0; p.hull = 20.0; p.hurt(30.0, v, "rifle", "leg", Vector3.BACK); await ticks(40)
	ok("what would have finished it takes the other one", p.lost >= 0 and p.alive and p.low_k >= 1.0, [p.lost, p.alive, p.low_k]); p.hurt_t = 9.0; p.use_kit(); await ticks(56); await ticks(50); ok("and a kit has it back on its feet", p.lost < 0 and p.limp < 0 and p.low_k <= 0.0 and p.kits == 1, [p.lost, p.limp, p.low_k, p.kits])
	put(p, Vector3(0, 0.02, 0)); p.shield = 0.0; p.hull = 36.0; p.hurt(46.0, v, "rifle", "leg", Vector3.BACK); ok("so does one that is lethal straight away", p.lost >= 0 and p.alive); p.regrow(); await ticks(50)
	put(p, Vector3(0, 0.02, 0)); p.shield = 0.0; p.hull = 30.0; p.hurt_t = 0.0; var t := 0.0
	while p.hull <= 30.5 and t < 12.0: await ticks(1); t += 1.0 / 60.0
	note("seconds until the hull starts to mend", snappedf(t, 0.1)); ok("the hull mends by itself after a while", t > 4.0 and t < 7.0, t); for i in 5: g._take(p, "kit")
	ok("three kits is the limit", p.kits == int(Defs.KIT.most), p.kits); g._take(p, "ammo"); L.set_process(true)

## Hand to hand: poise, sweeps, the spine, cleaving, severing, rolling.
func _blows(m: Node) -> void:
	await floor_(m, {mallet = 2}); var L := p.pilot; L.set_process(false); p.traits = {}; v.traits = {}; var w: Robot = g.robots[2]; w.traits = {}
	var dress := func(o: Robot, arm: String) -> void: o.loadout.arm = arm; o.arm()
	var strike := func(o: Robot, a: String) -> void:
		match a:
			"light": o.duel.light = true
			"sweep": o.duel.sweep = true
			"heavy":
				o.fire = true
				for i in 70: await ticks(1); if o.wind >= 0.98: break
				o.fire = false
	var face := func(gap: float, turned := 0.0) -> void: put(p, Vector3(0, 0.02, 0)); put(v, Vector3(0, 0.02, -gap), PI + turned); put(w, Vector3(30, 0.02, 30)); for o: Robot in [p, v, w]: o.regrow_arm(); o.kits = 1; o.steady = 0.0; o.trip_t = 0.0
	for id: String in ["hammer", "sword"]:
		dress.call(p, id); dress.call(v, id); await face.call(2.1); await ticks(12)
		var hp := v.shield + v.hull; await strike.call(p, "sweep"); var fell := false
		for i in 60: await ticks(1); if v.trip_t > 0.0: fell = true; break
		ok("%s: a low sweep takes the feet away" % id, fell and v.duel.act == Duel.TRIP, [v.duel.act, v.trip_t]); note("%s: sweep damage" % id, snappedf(hp - v.shield - v.hull, 0.1)); await ticks(30); ok("and it lies there", v.low_k > 0.9, v.low_k); await ticks(60); ok("and gets up again", v.low_k <= 0.01 and v.duel.act == Duel.IDLE, [v.low_k, v.duel.act])
		await face.call(2.1); v.duel.guard = true
		for i in 40: v.duel.guard = true; await ticks(1)
		p.duel.sweep = true
		for i in 60: v.duel.guard = true; await ticks(1); if v.trip_t > 0.0: break
		ok("%s: a guard that is held up doesn't stop it" % id, v.trip_t > 0.0, v.duel.act); v.duel.guard = false; await ticks(130)
		await face.call(2.1); await ticks(10); p.duel.sweep = true; await ticks(16); v.jump = true; await ticks(2)
		var trip := false
		for i in 40: await ticks(1); trip = trip or v.trip_t > 0.0
		ok("%s: jumping over it does" % id, not trip)
		# from behind
		await face.call(2.1); await ticks(10); hp = v.shield + v.hull; await strike.call(p, "light"); await ticks(60); var front := hp - v.shield - v.hull; await face.call(2.1, PI); await ticks(10); hp = v.shield + v.hull; await strike.call(p, "light"); await ticks(60); var rear := hp - v.shield - v.hull
		await face.call(2.1, PI * 0.72); await ticks(10); hp = v.shield + v.hull; await strike.call(p, "light"); await ticks(60); var flank := hp - v.shield - v.hull
		note("%s: a light blow from the front, straight from behind, half from behind" % id, [snappedf(front, 0.1), snappedf(rear, 0.1), snappedf(flank, 0.1)]); ok("%s: only the spine itself is worth more" % id, rear > front * 1.9 and flank < front * 1.2, [front, rear, flank])
		# heavy, at two of them
		await face.call(2.2); put(w, Vector3(0.9, 0.02, -2.0), PI); await ticks(10); var h1 := v.shield + v.hull; var h2 := w.shield + w.hull; await strike.call(p, "heavy"); await ticks(70); note("%s: a full heavy blow at two" % id, [snappedf(h1 - v.shield - v.hull, 0.1), snappedf(h2 - w.shield - w.hull, 0.1)])
		ok("%s: heavy %s" % [id, "takes both along" if id == "hammer" else "meets one"], (h1 - v.shield - v.hull > 20.0 and h2 - w.shield - w.hull > 20.0) == (id == "hammer"), [h1 - v.shield - v.hull, h2 - w.shield - w.hull])
	# poise: a light blow into the middle of a wind-up
	for id: String in ["hammer", "sword"]:
		dress.call(p, id); dress.call(v, "sword"); await face.call(2.1); await ticks(10); p.fire = true
		for i in 60: await ticks(1); if p.wind > 0.5: break
		p.duel.struck(v, Duel.SLASH, 0.0, 10.0, Vector3(0, 0, 1)); await ticks(2); var once := p.duel.act; p.duel.struck(v, Duel.SLASH, 0.0, 10.0, Vector3(0, 0, 1)); await ticks(2); var twice := p.duel.act; p.fire = false
		note("%s wound up, after one light blow of a sword and after two" % id, [once, twice, Duel.WIND]); ok("%s: %s" % [id, "one doesn't stop it, two do" if id == "hammer" else "one stops it"], once == Duel.WIND and twice == Duel.FLINCH if id == "hammer" else once == Duel.FLINCH, [once, twice]); await ticks(60)
	# standing firm: enough weight in a row and it staggers, and is open for as long as that lasts
	for id: String in ["hammer", "sword"]:
		dress.call(p, id); dress.call(v, id); await face.call(2.1); await ticks(10); var row: Array = v.duel.table().light; var took := 0; var pool := v.duel.poise; var seen := []
		for i in 9: v.shield = v.shield_max; v.hull = v.hull_max; v.duel.struck(p, Duel.SLASH, 0.0, 5.0, (v.chest() - p.chest()).normalized()); seen.append(snappedf(v.duel.poise, 1.0)); await ticks(22); took += 1; if v.duel.open(): break
		note("%s: poise after each light blow, from %d" % [id, pool], seen); ok("%s: light blows without a pause make it stagger, but not one or two" % id, v.duel.open() and took >= 4 and took <= 7, [took, row.size()]); ok("and it stands firm again afterwards", v.duel.poise > pool - 1.0, v.duel.poise); await ticks(70); ok("and comes out of it", v.duel.act == Duel.IDLE, v.duel.act)
	await face.call(2.1); await ticks(10); v.duel.struck(p, Duel.SLASH, 0.0, 5.0, Vector3(0, 0, -1)); var dent := v.duel.poise; await ticks(120); ok("left alone for two seconds nothing has come back yet", is_equal_approx(v.duel.poise, dent) and dent < v.duel.steady(), [dent, v.duel.poise]); await ticks(70); ok("and after three all of it has", v.duel.poise > v.duel.steady() - 0.1, v.duel.poise)
	# the moment of contact
	var held_ := {}
	for a: String in ["light", "heavy"]:
		dress.call(p, "hammer"); dress.call(v, "hammer"); await face.call(2.1); await ticks(10); await strike.call(p, a); for i in 80: await ticks(1); if p.duel._hit: break
		var n0 := 0; var q0 := v.global_position; while (p.duel.stop > 0.0 or v.duel.stop > 0.0) and n0 < 30: n0 += 1; await ticks(1)
		held_[a] = n0; note("%s blow: ticks both stand still, how far it was moved by then, and how fast it leaves" % a, [n0, snappedf(v.global_position.distance_to(q0), 0.01), snappedf(v.velocity.length(), 0.1)]); ok("%s: the weapon bites for 40 to 70 ms before anything flies" % a, n0 >= 2 and n0 <= 5 and v.velocity.length() > 2.0, [n0, v.velocity])
	ok("and a heavy blow longer than a light one", held_.heavy > held_.light, held_)
	# getting its breath back
	var back := {}
	for w0: String in ["resting", "guarding"]:
		await face.call(12.0); p.duel.servo = 0.0; p.duel._rest = float(Defs.DUEL.rest); p.duel._calm = 0.0; var half := 0; var all := 0
		for i in 900: p.duel.guard = w0 == "guarding"; await ticks(1); all = i; half = i if half == 0 and p.duel.servo > p.duel.most() * 0.5 else half; if p.duel.servo >= p.duel.most() - 0.1: break
		back[w0] = [snappedf(half / 60.0, 0.01), snappedf(all / 60.0, 0.01)]; p.duel.guard = false; await ticks(10)
	note("servo power from nothing: seconds to half, and to all of it", back); ok("a pause of two and a half seconds is a full one, behind the guard it takes twice that", back.resting[1] < 2.7 and back.guarding[1] > back.resting[1] * 1.8, back)
	# arms
	dress.call(p, "sword"); dress.call(v, "sword"); await face.call(2.1); await ticks(10); v.shield = 0.0; v.hull = v.hull_max * 0.6; var right := v.aim_basis.x
	v.duel.struck(p, Duel.SLASH if (-p.aim_basis.x).dot(right) > 0.0 else Duel.BACKSLASH, 0.0, 12.0, (v.chest() - p.chest()).normalized()); await ticks(3); ok("a cut from the side of the free hand takes that arm", v.armless and v.alive and not v.handless, [v.armless, v.hull])
	v.duel.guard = true; await ticks(20); ok("and there is no guard without it", not v.duel.guarding(), v.duel.act); v.duel.guard = false
	# rolling
	var far := {}
	for id: String in ["hammer", "sword"]: dress.call(p, id); await face.call(12.0); await ticks(10); p.mv = Vector2(1, 0); p.duel.dodge = true; await ticks(50); far[id] = p.global_position.x - at.x; p.mv = Vector2.ZERO; await ticks(10)
	p.traits = {agility = 5}; dress.call(p, "sword"); await face.call(12.0); await ticks(10); p.mv = Vector2(1, 0); p.duel.dodge = true; await ticks(50); far["light"] = p.global_position.x - at.x; p.mv = Vector2.ZERO; note("how far a dodge goes", far); ok("the heavier, the shorter", far.hammer < far.sword and far.sword < far.light, far); L.set_process(true)

## Locked on, the right stick draws: where a blow comes from, where it goes, and what a guard keeps out.
func _lines(m: Node) -> void:
	await floor_(m, {mallet = 2}); var L := p.pilot; var d := p.duel; var e := v.duel; p.traits = {}; v.traits = {}; var w: Robot = g.robots[2]; var N := ["middle", "up", "down", "left", "right"]; var S := [Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
	var pads := [Game.pad_dev, Game.pad]; Game.pad_dev = 6; Game.pad = true; Game.bind()
	var rs := func(x: Vector2) -> void: for k in 2: var q := InputEventJoypadMotion.new(); q.device = 6; q.axis = [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y][k]; q.axis_value = x[k]; Input.parse_input_event(q)
	var dress := func(o: Robot, arm: String) -> void: o.loadout.arm = arm; o.arm()
	var face := func(gap: float) -> void:
		rs.call(Vector2.ZERO); put(p, Vector3(0, 0.02, 0)); put(v, Vector3(0, 0.02, -gap), PI); put(w, Vector3(30, 0.02, 30)); L.view = Basis(); for o: Robot in [p, v, w]: o.regrow_arm(); o.kits = 1; o.steady = 0.0; o.trip_t = 0.0; o.duel.guard = false
		await ticks(30); d.foe = v; await ticks(2)
	var full := func(o: Robot) -> float: return o.shield + o.hull
	# where it is held
	dress.call(p, "sword"); dress.call(v, "sword"); await face.call(5.0); var view := L.view; var got := []
	for i in 5: rs.call(S[i]); await ticks(6 if i else 40); got.append(d.line)
	ok("locked on, the stick says where the blade is held", got == [Duel.MID, Duel.HIGH, Duel.LOW, Duel.LEFT, Duel.RIGHT], got); ok("and the picture stays where it is", L.view.z.angle_to(view.z) < 0.02 and d.foe == v, L.view.z.angle_to(view.z))
	rs.call(Vector2.ZERO); await ticks(6); var after := d.line; await ticks(30); ok("let go of, it counts for a moment and then comes back to the middle", after == Duel.RIGHT and d.line == Duel.MID, [after, d.line])
	ok("on the way from one to the next it doesn't flicker", Pilot._drawn(Vector2(0.72, -0.68), Duel.HIGH, false) == Duel.HIGH and Pilot._drawn(Vector2(0.72, -0.68), Duel.RIGHT, false) == Duel.RIGHT and Pilot._drawn(Vector2(0.9, -0.4), Duel.HIGH, false) == Duel.RIGHT)
	L._brush = Vector2(0.9, 0.1); L._brush_t = 0.0; await ticks(3); after = d.line; await ticks(120); ok("so does the mouse", after == Duel.RIGHT and d.line == Duel.MID, [after, d.line])
	d.foe = null; rs.call(S[4]); await ticks(6); ok("without anybody locked on to the stick looks round as ever", d.line == Duel.MID and L.view.z.angle_to(view.z) > 0.03, L.view.z.angle_to(view.z)); rs.call(Vector2.ZERO); await ticks(20)
	# what comes of it
	for id: String in ["sword", "hammer"]:
		dress.call(p, id); dress.call(v, id); var T_: Dictionary = d.table(); var light := {}; var heavy := {}; var dealt := {}
		for i in 5:
			await face.call(2.1); rs.call(S[i]); await ticks(8); var hp: float = full.call(v); Input.action_press("light"); await ticks(3); Input.action_release("light"); await ticks(2); light[N[i]] = d.act; for k in 60: await ticks(1); if d._hit: break
			await ticks(2); dealt[N[i]] = [snappedf(hp - full.call(v), 0.1), d.height()]; await ticks(50)
			await face.call(2.1); rs.call(S[i]); await ticks(8); Input.action_press("fire"); await ticks(65); Input.action_release("fire"); await ticks(3); heavy[N[i]] = d.act; hp = full.call(v); for k in 60: await ticks(1); if d._hit: break
			await ticks(2); dealt[N[i]].append(snappedf(hp - full.call(v), 0.1)); await ticks(60)
		ok("%s: a light blow comes from where it was held" % id, light.values() == [Duel.SLASH, Duel.CHOP, Duel.SWEEP, Duel.BACKSLASH, Duel.SLASH], light); ok("%s: and so does a heavy one" % id, heavy.values() == [Duel.HEAVY, Duel.HEAVY, Duel.RISE, Duel.HEWBACK, Duel.HEW], heavy)
		note("%s: light, how high, heavy" % id, dealt); ok("%s: all of them land" % id, dealt.values().all(func(x: Array) -> bool: return x[0] > 15.0 and x[2] > 80.0), dealt)
		# steered on its way
		var bent := {}
		for i in [0, 1, 2]:
			await face.call(2.1); rs.call(S[4]); await ticks(8); var hp: float = full.call(v); Input.action_press("light"); await ticks(3); Input.action_release("light"); rs.call(S[i]) if i else rs.call(S[4]); for k in 60: await ticks(1); if d._hit: break
			await ticks(2); bent[N[i]] = [d.act, d.height(), snappedf(hp - full.call(v), 0.1)]; await ticks(50)
		note("%s: a cut from the right, as it is, brought up, brought down" % id, bent); var base := float(T_.light[0].dmg); ok("%s: the stick brings a cut up to the head or down to the feet" % id, bent.middle[1] == 0 and bent.up[1] == 1 and bent.down[1] == -1 and bent.values().all(func(x: Array) -> bool: return x[0] == Duel.SLASH), bent)
		ok("%s: the head is worth more, the feet less" % id, absf(bent.up[2] - base * 1.15) < 1.5 and absf(bent.down[2] - base * 0.85) < 1.5, bent)
		await face.call(2.1); rs.call(S[2]); await ticks(8); Input.action_press("light"); await ticks(3); Input.action_release("light"); rs.call(S[1]); for k in 60: await ticks(1); if d._hit: break
		await ticks(3); ok("%s: a sweep brought up off the ground trips nobody" % id, d.act == Duel.SWEEP and d.height() > 0 and v.trip_t <= 0.0 and full.call(v) < v.shield_max + v.hull_max - 20.0, [d.act, d.height(), v.trip_t]); await ticks(50)
	# against a guard, held in each of the five ways. Their left is where a cut from one's own right comes in
	dress.call(p, "sword"); dress.call(v, "sword"); var want := {Duel.SLASH: [0, 3], Duel.BACKSLASH: [0, 4], Duel.CHOP: [0, 1], Duel.SWEEP: [2], Duel.POKE: [0]}; var wrong := []; var cost := {}
	for a: int in want:
		for i in 5:
			await face.call(2.1); L.set_process(false); d.line = {Duel.CHOP: Duel.HIGH, Duel.SWEEP: Duel.LOW}.get(a, Duel.MID); e.foe = p
			for k in 30: e.guard = true; e.line = i; await ticks(1)
			var hp: float = full.call(v); var sv := e.servo; d._strike(d.table(), a)
			for k in 60: e.guard = true; e.line = i; await ticks(1); if d._hit: break
			await ticks(1); var kept := e.act == Duel.BLOCK; if kept != (i in want[a]): wrong.append([a, N[i], e.act])
			if a == Duel.SLASH and kept: cost[N[i]] = [snappedf(sv - e.servo, 0.1), snappedf(hp - full.call(v), 0.1)]
			e.guard = false; e.foe = null; L.set_process(true); await ticks(30)
	ok("a guard keeps out what comes from where it is held, in the middle everything but a sweep, and only there a thrust", wrong.is_empty(), wrong); note("what a cut takes out of a guard in the middle, and of one held right there: servo power, hull", cost); ok("held right there it takes half as much and lets nothing through", cost.left[0] < cost.middle[0] * 0.6 and cost.left[1] == 0.0 and cost.middle[1] > 0.0, cost)
	var thrown := {}
	for i in [0, 3]:
		await face.call(2.1); L.set_process(false); e.foe = p; e._strike(e.table(), Duel.SLASH); d.line = i
		for k in 60:
			if e.due() < 0.235: d.guard = true; d.line = i
			await ticks(1); if e._hit: break
		await ticks(1); thrown[N[i]] = [e.act == Duel.REEL, d.act]; d.guard = false; L.set_process(true); await ticks(110)
	ok("a guard raised a quarter of a second ahead throws the blow back if it is held right there", thrown.left[0] and not thrown.middle[0], thrown)
	# the thrust
	var l3 := func(down: bool) -> void: var b_ := InputEventJoypadButton.new(); b_.button_index = JOY_BUTTON_LEFT_STICK; b_.device = maxi(Game.pad_dev, 0); b_.pressed = down; Input.parse_input_event(b_)
	var click := func() -> void: l3.call(true); await ticks(3); await T.get_tree().process_frame; l3.call(false); await ticks(1)
	await face.call(2.1); await click.call(); var act := d.act; for k in 60: await ticks(1); if d._hit: break
	await ticks(2); ok("locked on, a click of the left stick thrusts", act == Duel.POKE and d.foe == v and full.call(v) < v.shield_max + v.hull_max - 20.0, [act, full.call(v)]); await ticks(50)
	await face.call(2.1); await T.tap("lock"); ok("the lock button only lets go of them", d.foe == null and d.act == Duel.IDLE, d.act); await T.tap("lock"); ok("and pressed again it locks on", d.foe == v and d.act == Duel.IDLE, d.act)
	await face.call(2.1); await T.tap("lock"); await click.call(); ok("with nobody locked on it thrusts as well", d.foe == null and d.act == Duel.POKE and p.sliding <= 0.0, d.act); await ticks(60)
	await face.call(2.1); await T.tap("lock"); put(v, Vector3(30, 0.02, -30)); p.velocity = Vector3(0, 0, -7); Input.action_press("fwd"); await ticks(40); await click.call(); ok("but at a run it slides", p.sliding > 0.0 and d.act == Duel.IDLE, [p.sliding, d.act, p.velocity.length()]); Input.action_release("fwd"); await ticks(60); await face.call(2.1)
	# the others
	put(w, Vector3(2.5, 0.02, -5), PI); await ticks(20); await T.tap("foe_r"); var one := d.foe; await T.tap("foe_l"); ok("left and right on the pad take the next one over", one == w and d.foe == v, [one, d.foe])
	# online: one byte
	rs.call(S[3]); await ticks(6); d.act = Duel.RISE; var b := d.told(); d.act = Duel.IDLE; e.seen(mini(b & 31, Duel.LAST), 0.0, 0.0, b >> 5); v.mine = false; ok("one byte tells another Deck what it does and where it holds its weapon", b <= 255 and e.act == Duel.RISE and e.line == Duel.LEFT and e.locked(), [b, e.act, e.line]); v.mine = true; e.reset()
	rs.call(Vector2.ZERO); Game.pad_dev = pads[0]; Game.pad = pads[1]; Game.bind()

## A sword is carried in both hands, whatever its robot does with nobody about, and looks the same on both kinds.
func _carry(m: Node) -> void:
	await floor_(m); var how := {}
	for kind: String in ["anthro:base", "xeno:base"]:
		var o := Robot.new(); o.look_def = preload("res://dev/look.gd").full(kind); o.cur = "mallet"; o.loadout = {melee = "sword", blade = "works"}; o.set_process(false); o.set_physics_process(false); g.add_child(o); o.set_process(false); o.set_physics_process(false); o.global_position = at + Vector3(0, 0.02, 0); o.alive = true; o.duel.foe = null
		var rig := o.rig; rig.hold(o.weapon_id(), {}, o.gear()); rig.live = true; rig.fight = o.duel; rig.easy = true; var far := {}; var low := {}; var still := 0.0; var turned := {}; var points := {}
		for q: Array in [["standing", Vector3.ZERO], ["walking", Vector3(0, 0, -3)], ["running", Vector3(0, 0, -7)], ["dashing", Vector3(0, 0, -9)], ["to the right", Vector3(6, 0, 0)], ["to the left", Vector3(-6, 0, 0)], ["back", Vector3(0, 0, 4.5)], ["along a wall", Vector3(0, 0, -7)], ["sliding", Vector3(0, 0, -9)], ["ducking", Vector3.ZERO]]:
			var n: String = q[0]; rig.rush = n == "dashing"; rig.duck = 1.0 if n == "ducking" else 0.0; far[n] = 0.0; low[n] = 9.0; var was := Vector3.ZERO
			for i in 150:
				rig._closet = 1.0; rig._close = true; rig._skip = 0.0; rig.animate(1.0 / 60.0, q[1], n != "along a wall", 0.0, n == "sliding", 1.0 if n == "along a wall" else 0.0); if i < 60: continue
				var X := rig.gun.global_transform; for k in 2: far[n] = maxf(far[n], (rig.hands[k] as Node3D).global_position.distance_to(X * Moves.on_handle(1 - k, 0.0, rig.gun_key)))
				low[n] = minf(low[n], (X * Vector3(0, 0, -1.40)).y - at.y); var e: Vector3 = (rig.arms[1][1] as Node3D).global_position; if n == "standing" and was != Vector3.ZERO: still = maxf(still, e.distance_to(was))
				was = e
			turned[n] = snappedf(rad_to_deg(rig.moves.twist), 0.1); points[n] = snappedf(rad_to_deg(asin((-rig.gun.global_basis.z.normalized()).y)), 1.0)
		how[kind] = turned; note("%s: hands off the hilt, the point over the ground, shoulders" % kind, [far, low, turned])
		ok("%s: both hands stay on the hilt of a sword" % kind, far.values().max() < 0.13, far); ok("%s: its point stays off the ground" % kind, low.values().min() > 0.02, low); ok("%s: standing, the elbow keeps still" % kind, still < 0.002, still)
		ok("%s: on the run the shoulders are turned a little toward it" % kind, turned.running < -12.0 and turned.running > -35.0, turned.running)
		note("%s: how steeply the blade points up" % kind, points); ok("%s: standing and walking it is upright" % kind, points.standing > 60.0 and points.walking > 60.0, points); ok("%s: running and dashing it trails behind, low" % kind, points.running < -15.0 and points.dashing < -15.0, points); o.free()
	ok("both kinds carry it alike", how["anthro:base"] == how["xeno:base"], how)

## From the gun to the throw to the fist and back, as fast as a thumb goes.
func _hands(m: Node) -> void:
	await floor_(m); var L := p.pilot; p.traits = {}; v.traits = {}; var press := func(k: String) -> void: Input.action_press(k); await T.get_tree().process_frame; await ticks(1); Input.action_release(k); await T.get_tree().process_frame
	put(p, Vector3(0, 0.02, 0)); put(v, Vector3(0, 0.02, -1.7), PI); await ticks(20); var had := p.mun
	await press.call("throw"); ok("a throw leaves at once", p.mun == had - 1 or p.mun == Defs.MUN_MAX - 1, [had, p.mun]); await press.call("melee"); ok("a punch pressed right after it is not lost", L._next == "melee" or p.swing_t > 0.0, [L._next, p.swing_t, p.throw_t])
	var hp := v.shield + v.hull; var n0 := 0; for i in 40: await ticks(1); n0 = i; if v.shield + v.hull < hp: break
	note("ticks from throw to fist in the face", n0); ok("and lands as soon as the hand is back", v.shield + v.hull < hp and n0 < 20, [n0, hp - v.shield - v.hull]); ok("the fist bites as well", v.duel.stop > 0.0, v.duel.stop)
	n0 = 0; for i in 60: await ticks(1); n0 = i; if p.cool <= 0.0 and p.swing_t <= 0.30 and p.throw_t <= 0.0: break
	note("ticks until the gun fires again", n0); ok("the gun is back within a third of a second", n0 <= 21, n0)
	# what the crosshair says
	put(v, Vector3(0, 0.02, -8), PI); v.shield = 50.0; v.hurt(10.0, p, "rifle", "core", Vector3.FORWARD); ok("into the shield", L.marker.plate == 1 and L.marker.t > 0.0, L.marker); v.hurt(45.0, p, "rifle", "core", Vector3.FORWARD); ok("and through it", L.marker.plate == 2, L.marker); v.hurt(5.0, p, "rifle", "core", Vector3.FORWARD); ok("which stays up for a moment", L.marker.plate == 2, L.marker); await ticks(30); v.hurt(5.0, p, "rifle", "core", Vector3.FORWARD); ok("then metal", L.marker.plate == 0, L.marker); v.hurt(500.0, p, "rifle", "core", Vector3.FORWARD); ok("and gone", L.marker.dead, L.marker)
	# what was meant for the hands with the gun is forgotten once something to hit with is in them
	await ticks(60); p.spawn(g._spawn_for(p)); await ticks(10); had = p.mun; var gun: String = p.cur; p.swing_t = 0.55; await press.call("throw"); ok("a throw waits for the hand", L._next == "throw" and p.mun == had, [L._next, p.mun]); p.loadout.arm = "sword"; p.arm(); p.cur = "mallet"; await ticks(4); ok("not through a change to a blade", L._next == "" and p.duel.on(), [L._next, p.duel.on()]); p.cur = gun; p.swing_t = 0.0; await ticks(30); ok("and it is not made up for later", p.mun == had, [had, p.mun])
	p.swing_t = 0.55; await press.call("throw"); p.spawn(g._spawn_for(p)); ok("nor by the next body", L._next == "", L._next); await ticks(20)

## Tokens: one a kill, none for the rest, and none at all alone against rookies.
func _pay(m: Node) -> void:
	for skill: int in [1, 0]:
		await floor_(m, {diff = skill}); p.pilot.set_process(false); var t0: int = Game.line.tokens; Game.line.done = {}; Game.line.stats = {kills = 50.0, best_streak = 9.0}; for id: String in Defs.ACHIEVEMENTS: if skill > 0: Game.line.done[id] = true
		for i in 3: put(v, Vector3(0, 0.02, -6)); await ticks(2); v.shield = 0.0; v.hull = 1.0; v.hurt(50.0, p, "rifle", "limb", Vector3.FORWARD); await ticks(2); v.spawn(g._spawn_for(v)); await ticks(2)
		var paid: int = Game.line.tokens - t0; ok("three kills %s" % ("against regulars pay three tokens" if skill > 0 else "against rookies pay nothing, achievements included"), paid == (3 if skill > 0 else 0) and g.tokens_match == paid, [paid, g.tokens_match, p.kills])
		v.die(null, "the void", "limb", Vector3.ZERO); await ticks(2); ok("one that falls by itself pays nobody", Game.line.tokens - t0 == paid); g.apply_match("", -1); ok("nor does the end of a match", Game.line.tokens - t0 == paid)
		if skill > 0: m.to_menu(); await ticks(3)
