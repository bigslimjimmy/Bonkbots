extends Node
## Dev only: godot --path . -- --dev --sandbox [--map=N] [--mode=0|1] [--mallet=0|1|2] [--secs=S] [--shots=DIR] [--every=S] [--menu] [--speed=X] [--rounds=N] [--bots=N]
const Look := preload("res://dev/look.gd")
var a := {}
var t := 0.0
var shot := 0
var next := 0.0
var frames := 0
var worst := 0.0
var falls := 0
var travel := {}
var last := {}
var log_t := 0.0
var cam_hold := 0.0
var cam: Camera3D
var samples: Array = []
var gpu := 0.0
var cpu := 0.0
var phys := 0.0
var slow := []
var cpus := []

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("="); a[p[0]] = p[1] if p.size() > 1 else "1"
	var m := get_parent()
	if a.has("menu"):
		if a.has("place"): Game.data.rules.map = int(a.place)
		if a.has("body"): Look.wear(Game, a.body, a.get("paint", "works"))
		if a.has("as"): Game.data.kind = a.as
		m.to_menu(); if a.has("tab"): m.menu.open.call_deferred(int(a.tab))
		if a.has("bay"): get_tree().create_timer(3.0).timeout.connect(func() -> void: # --bay=<folder>: the launch bay without its terminal, and the wordmark: pictures for the launcher (Launcher look: launcher/look.gd)
			for c: CanvasItem in [m.menu._lens, m.menu.glass, Sfx.radio._card]: c.visible = false
			for i in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(a.bay + "/bay.jpg", 0.86)
			var s: Image = (load("res://tex/logo.res") as Texture2D).get_image(); if s.is_compressed(): s.decompress()
			s.convert(Image.FORMAT_RGBA8); var o := Image.create(1376, 270, false, Image.FORMAT_RGBA8); var P := Style.palette(Color(Style.KIN.anthro)); var g: Color = P.line.lightened(0.1)
			for y in 270: for x in 1376: var i: Color = s.get_pixel(x, y); var b: Color = s.get_pixel(x, y + 270); var ga := b.a * 0.62; var al := i.a + ga * (1.0 - i.a); var c: Color = Color(g.r * b.r, g.g * b.g, g.b * b.b).lerp(Color(P.ink.r * i.r, P.ink.g * i.g, P.ink.b * i.b), i.a / maxf(al, 0.001)); o.set_pixel(x, y, Color(c, al))
			o.resize(688, 135, Image.INTERPOLATE_LANCZOS); o.save_png(a.bay + "/logo.png"); print("RESULT bay"))
		if a.has("row"): get_tree().create_timer(1.5).timeout.connect(func() -> void: var B: Array = m.menu.buttons(); (B[posmod(int(a.row), B.size())] as Button).grab_focus()) # --row=-3: the third from the end
		if a.has("press"): get_tree().create_timer(2.0).timeout.connect(func() -> void: # --press="Your name": presses that row
			for b: Button in m.menu.find_children("*", "Button", true, false): if b.text.strip_edges() == a.press or str(b.get("cap")) == a.press or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == a.press): b.grab_focus(); b.pressed.emit(); return
			print("RESULT ERROR no such row"))
	else:
		if a.has("body"): Look.wear(Game, a.body, a.get("paint", "works"))
		Game.data.set.gun_view = int(a.has("over")) # --over: with a gun, seen over the shoulder
		Game.data.set.melee_view = int(a.has("eyes")) # --eyes: a mallet round through the robot's own eyes
		Engine.time_scale = float(a.get("speed", "1")); Engine.max_physics_steps_per_frame = 32
		m.start({mode = int(a.get("mode", "0")), bots = int(a.get("bots", "7")), minutes = float(a.get("mins", "5")), rounds = int(a.get("rounds", "1")), cap = 0, diff = int(a.get("diff", "1")), map = int(a.get("map", "1")), arms = int(a.get("arms", "0")), mallet = int(a.get("mallet", "1")), start = int(a.get("start", "0"))}, true)
	next = float(a.get("first", "5"))
	if a.has("hear"): _rec = AudioEffectRecord.new(); AudioServer.add_bus_effect(0, _rec); _rec.set_recording_active(true)

var jit := {}
var pup := {}
var prot := {}
func _physics_process(_dt: float) -> void: # counts how often a robot's "up" swings back and forth: that is what you see as shaking
	var g: Match = get_parent().game
	if g == null or g.state != "live": return
	for r: Robot in g.robots:
		if r.alive and pup.has(r):
			var rot: Vector3 = pup[r].cross(r.up)
			if rot.length() > 0.004 and prot.has(r) and prot[r].length() > 0.004 and rot.normalized().dot(prot[r].normalized()) < -0.5: jit[r] = jit.get(r, 0) + 1
			prot[r] = rot
		pup[r] = r.up

var _rec: AudioEffectRecord
var _loud := {}
## Who makes the noise: adds up the power of everything playing, by name, louder ones first.
func _weigh(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	for p in Sfx.get_children():
		if not p.get("playing") or p.stream == null: continue
		var v: float = p.volume_db
		if p is AudioStreamPlayer3D: v = minf(p.max_db, v + linear_to_db(p.unit_size / maxf(0.1, c.global_position.distance_to(p.global_position))))
		var id: String = (p.stream as AudioStream).resource_path.get_file().get_basename() if p.stream.resource_path != "" else "music"; id = id.rstrip("0123456789").trim_suffix("_"); _loud[id] = _loud.get(id, 0.0) + db_to_linear(v) * db_to_linear(v) * dt
func _process(dt: float) -> void:
	if _rec: _weigh(dt)
	if _rec and t > float(a.get("secs", "14")) - 0.6: _rec.set_recording_active(false); var w := _rec.get_recording(); w.save_to_wav(a.hear); var ks := _loud.keys(); ks.sort_custom(func(x: String, y: String) -> bool: return _loud[x] > _loud[y]); print("RESULT LOUD " + "  ".join(ks.slice(0, 22).map(func(x: String) -> String: return "%s:%.0f" % [x, linear_to_db(sqrt(_loud[x] / 30.0))]))); print("RESULT HEARD %.1f s -> %s" % [w.get_length(), a.hear]); _rec = null
	t += dt; frames += 1; var g: Match = get_parent().game
	var vp := get_viewport().get_viewport_rid()
	if frames == 1: RenderingServer.viewport_set_measure_render_time(vp, true)
	if t > 6.0:
		worst = maxf(worst, dt); samples.append(dt); if dt > 0.024: slow.append("%.1f:%d" % [t, dt * 1000.0])
		cpus.append([Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp)]); gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000; phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000
	if g and g.state == "live":
		if a.has("log") and t > log_t:
			log_t = t + float(a.log); var k := 0; var vis := 0; var dry := 0; var near := []; var lo := 0; var fl := 0
			for r: Robot in g.robots:
				k += r.kills; if not r.alive: continue
				vis += int(r.brain.visible_); dry += int(r.cur != "mallet" and r.slots.main.mag + r.slots.main.res + r.slots.side.mag + r.slots.side.res == 0); fl += int(r.on_floor); lo += int(r.slots.main.mag + r.slots.main.res == 0)
				var nd := 999.0
				for o: Robot in g.robots: if o.alive and r.enemy_of(o): nd = minf(nd, o.global_position.distance_to(r.global_position))
				near.append(int(nd))
			if a.has("bots_log"):
				for r: Robot in g.robots:
					var goal: Vector3 = r.brain.goal; var pa: PackedVector3Array = r.brain.memo.get("path", PackedVector3Array())
					print("RESULT   %-13s alive=%s pos=%s v=%.1f floor=%s mv=%.1f stun=%.1f vis=%s goal=%s d=%d path=%d step=%s next=%s hull=%d ammo=%d/%d" % [r.callsign, r.alive, Vector3i(r.global_position), r.velocity.length(), r.on_floor, r.mv.length(), r.stun_t, r.brain.visible_, Vector3i(goal), goal.distance_to(r.global_position), pa.size(), r.brain.memo.get("step", -1), Vector3i(pa[r.brain.memo.step]) if pa.size() > int(r.brain.memo.get("step", 0)) else "-", r.hull, r.slots[r.cur].mag, r.slots[r.cur].res])
			print("RESULT t=%d kills=%d seeing=%d main_empty=%d all_empty=%d on_floor=%d nearest=%s" % [t, k, vis, lo, dry, fl, near])
		for r: Robot in g.robots:
			if r.alive and last.has(r): travel[r] = travel.get(r, 0.0) + minf(3.0, last[r].distance_to(r.global_position))
			last[r] = r.global_position
	if a.has("board") and g: Input.action_press("board")
	if a.has("pause") and g and g.state == "live" and t > float(a.pause): a.erase("pause"); get_parent()._pause()
	if a.has("drop") and g and g.state == "live" and t > float(a.drop): # --drop=S [--make=xeno]: supplies come down near the player, who goes to fetch them
		if not has_meta("drop"):
			var l: Array = (g.arena.item_spots + g.arena.spawns).filter(func(s: Dictionary) -> bool: return g._open(s) and s.pos.distance_to(g.player.global_position) > 9.0); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.pos.distance_squared_to(g.player.global_position) < y.pos.distance_squared_to(g.player.global_position)); set_meta("drop", l[0] if l else {}); print("RESULT drop at %s" % [l[0] if l else "nowhere"]); if l: g.drop_in(l[0], str(a.get("make", ""))); g.player.slots.main.res = 3; g.player.mun = 0
		elif not get_meta("drop").is_empty():
			var pl: Robot = g.player; var to: Vector3 = get_meta("drop").pos + pl.up * 1.2 - pl.eye(); pl.brain = null; pl.protect_t = 1.0; pl.pitch = asin(clampf(to.normalized().dot(pl.up), -1.0, 1.0)); to = to.slide(pl.up); pl.aim_basis = Basis.looking_at(to, pl.up); if to.length() > 1.0 and t > float(a.drop) + 2.0: Input.action_press("fwd")
			else: Input.action_release("fwd")
	if a.has("off"): Game.data.set.feed = false
	if a.has("hud"): Game.data.set.hud = a.hud # rig, arcs, tube
	if a.has("crt"): Game.data.set.crt = a.crt == "1"
	if a.has("die") and g and g.state == "live" and t > float(a.die): a.die = str(t + 9.0); g.player.protect_t = 0.0; g.player.shield = 0.0; g.player.hurt(400.0, g.robots.filter(func(x: Robot) -> bool: return g.player.enemy_of(x))[0], "rifle", String(a.get("zone", "core")), Vector3.FORWARD)
	if a.has("split") and g and g.state == "live" and t > float(a.split): a.erase("split"); _split(g)
	if a.has("sights") and g and g.state == "live": # a new gun for each photograph, aimed unless --hip
		var ids := Array(String(a.get("guns", "rifle,shotgun,sniper,lmg,smg,pistol,magnum,machpistol,missile,minigun")).split(",")); var pl: Robot = g.player; var id: String = ids[(shot + int(a.sights)) % ids.size()]
		for r: Robot in g.robots: r.brain = null; r.mv = Vector2.ZERO; r.fire = false
		if pl.slots.has(pl.cur) and (pl.slots[pl.cur].id != id or pl.slots[pl.cur].get("sight") != Defs.sight(id, a.get("sight", "dot")) or pl.slots[pl.cur].get("make") != a.get("make", pl.build.kind)): pl.slots[pl.cur] = {id = id, mag = Defs.WEAPONS[id].mag, res = 60, make = a.get("make", pl.build.kind), sight = Defs.sight(id, a.get("sight", "dot"))}; pl.pilot.show_gun()
		pl.protect_t = 5.0; pl.pitch = 0.0; pl.pilot._zoom = not a.has("hip"); var foe: Robot = g.robots.filter(func(x: Robot) -> bool: return pl.enemy_of(x))[0]
		foe.global_position = pl.global_position + pl.view_dir() * float(a.get("foe", "13")) + pl.up * 0.1; foe.velocity = Vector3.ZERO
		if a.has("rel"): var ks := str(a.rel).split_floats(","); pl.slots[pl.cur].mag = 0 if a.has("dry") else 3; pl.reload_t = pl.weapon().reload * (1.0 - (ks[mini(shot, ks.size() - 1)] if t > float(a.get("first", "5")) - 0.5 else 0.0)); pl.slots[pl.cur].id = ids[0] # stages of a reload, one a photograph
		if a.has("run"): pl.pilot._runp = 1.0; pl.pilot._bob += dt * 9.0
		if a.has("act") and t > float(a.get("first", "5")) - 0.5: # stages of a throw, a blow or a mallet swing, one a photograph: --act=throw --at=0.1,0.3,0.6
			var ks := str(a.at).split_floats(","); var k: float = ks[mini(shot, ks.size() - 1)]
			match str(a.act):
				"throw": pl.throw_t = 0.3 * (1.0 - k)
				"blow": pl.pilot.held._strike = 1.0 - k
				"wind": pl.cur = "mallet"; pl.wind = k; pl.duel.act = Duel.WIND
				"swing": pl.cur = "mallet"; pl.wind = 0.0; pl.duel.act = Duel.SLASH; pl.duel.t = k * 0.7
				"guard": pl.cur = "mallet"; pl.duel.guard = true; pl.duel.act = Duel.GUARD; pl.duel.t = k
		if a.has("fire"): Input.action_press("fire") if fmod(t, 1.5) < float(a.fire) else Input.action_release("fire"); foe.hull = 100.0; foe.shield = 100.0; pl.slots[pl.cur].mag = 50 # hold the trigger for so much of every 1.5 seconds
	if a.has("lines") and g and g.state == "live": # hand to hand, locked on, one photograph each: --lines=1,4,2 where one's own weapon is held (0 to 4: middle, up, down, left, right) --theirs=3,0,1 and theirs, --guards=1 with the guards up, --theirs_act=1 a blow of theirs under way, --gap=2.6
		var pl: Robot = g.player; var k := maxi(0, shot); var mine := str(a.lines).split(","); var th := str(a.get("theirs", "0")).split(","); var foe: Robot = g.robots.filter(func(x: Robot) -> bool: return pl.enemy_of(x))[0]
		for r: Robot in g.robots: r.brain = null; r.mv = Vector2.ZERO; r.fire = false; r.protect_t = 0.0; r.shield = r.shield_max
		if not has_meta("spot"): set_meta("spot", pl.global_position); for i in 24: var f := Basis(Vector3.UP, i * TAU / 24.0); if not pl._ray(pl.chest(), pl.chest() - f.z * 9.0, 1) and not pl._ray(pl.chest(), pl.chest() + f.z * 4.0, 1): pl.aim_basis = f; pl.pilot.view = f; break
		pl.global_position = get_meta("spot"); pl.velocity = Vector3.ZERO; pl.duel.foe = foe; pl.pilot._brush = [Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)][int(mine[k % mine.size()])]; pl.pilot._brush_t = 0.0
		var f := pl.aim_basis; foe.global_position = pl.global_position - f.z * float(a.get("gap", "2.6")) + pl.up * 0.02; foe.velocity = Vector3.ZERO; foe.aim_basis = f.rotated(pl.up, PI); foe.duel.foe = pl; foe.duel.line = int(th[k % th.size()]); foe.duel.guard = a.has("guards")
		if a.has("guards"): pl.duel.act = Duel.GUARD; pl.duel.t = 1.0
		if a.has("theirs_act"): foe.duel.act = int(a.theirs_act); foe.duel.t = 0.18; foe.duel.tall = float(Duel.level(foe.duel.act))
	if a.has("light") and g and g.state == "live": g.player.light_t = 5.0
	if a.has("hull") and g and g.state == "live" and t > 4.0: g.player.hull = g.player.hull_max * float(a.hull); g.player.shield = 0.0; g.player.hurt_t = 0.0 # hold the robot at so much of its hull
	if a.has("foes") and g and g.state in ["intro", "live"]: # every bot in one chassis: --foes=xeno:base
		for r: Robot in g.robots:
			if r != g.player: r.look_def.merge(Look.full(a.foes), true); r.build = Models.frame(r.look_def); r._lie(false); r.rig.build(r.look_def); r.arm()
		a.erase("foes")
	if a.has("stage") and g and g.state in ["intro", "live"]: # a posed picture: --stage=x,z,bearing,pitch  --cast=kind:set/paint,right,ahead,turn[,gun]|...   (metres from the player; turn 0 = facing the player)
		var P := str(a.stage).split_floats(","); var pl: Robot = g.player; var A: Arena = g.arena; var stand := func(r: Robot, x: float, z: float) -> void:
			var h := r._ray(Vector3(x, 90.0, z), Vector3(x, -60.0, z), 1); r.global_position = (h.position if h else Vector3(x, A.land.at(x, z), z)) + Vector3.UP * 0.03; r.velocity = Vector3.ZERO; r.reset_physics_interpolation()
		if not has_meta("set"):
			set_meta("set", true); var gun_ := str(a.get("gun", "rifle")); var held_ := {id = gun_, mag = 28, res = 90, make = pl.look_def.kind, sight = str(a.get("sight", "holo"))}; pl.slots.main = held_; pl.cur = "main"; pl.arm(); pl.pilot.show_gun()
			stand.call(pl, P[0], P[1]); var C := str(a.get("cast", "")).split("|", false); var out := []
			for r: Robot in g.robots:
				r.brain = null; r.mv = Vector2.ZERO; r.fire = false
				if r == pl: continue
				if out.size() >= C.size(): r.global_position = Vector3(0, -400, 0); r.visible = false; continue
				var q := C[out.size()].split(","); r.look_def.merge(Look.full(q[0].get_slice("/", 0), q[0].get_slice("/", 1) if "/" in q[0] else "works"), true); r.build = Models.frame(r.look_def); r.rig.build(r.look_def); r.arm(); if q.size() > 4: r.slots.main = {id = q[4], mag = 30, res = 90, make = r.look_def.kind, sight = "dot"}; r.cur = "main"; r.rig.hold(q[4], {}, {make = r.look_def.kind, sight = "dot"})
				var f := Basis(Vector3.UP, deg_to_rad(P[2])); var at := pl.global_position + f * Vector3(float(q[1]), 0, -float(q[2])); stand.call(r, at.x, at.z); r.set_meta("turn", P[2] + 180.0 + float(q[3])); out.append(r)
		if g.state == "live":
			for r: Robot in g.robots:
				var y: float = P[2] if r == pl else r.get_meta("turn", 0.0); r.aim_basis = Basis(Vector3.UP, deg_to_rad(y)); r.protect_t = 0.0; r.shield = r.shield_max if r.get("shield_max") else 100.0
				if r == pl: r.protect_t = 5.0; r.hull = r.hull_max * float(a.get("hull", "1")); r.pilot.glitch = 0.0; r.pilot.hurts.clear(); r.pilot._shake = 0.0; r.pitch = deg_to_rad(P[3] if P.size() > 3 else 0.0); _trigger(a.has("shoot") and fmod(t, 0.5) < 0.3)
				elif r.visible: r.pitch = 0.0; r.fire = a.has("shoot") and fmod(t + r.idx * 0.37, 1.4) < 0.5
	if a.has("pop") and g and g.state == "live" and t > float(a.pop): # stage a head shot in front of the chase camera
		var v: Robot = g.robots[int(a.get("chase", "2"))]; a.erase("pop")
		if v.alive: v.protect_t = 0.0; v.hull = 1.0; cam_hold = 2.0; v.hurt(50.0, g.player, "sniper", a.get("zone", "head"), -v.aim_basis.z * -1.0)
	if a.has("fly") and g and g.arena: # still photographs of the arena: from beside a spawn point, looking at the nearest landmark
		if not cam: cam = Camera3D.new(); add_child(cam); cam.fov = 74; cam.far = 1600.0
		cam.current = true; get_parent().hud.visible = false; get_parent().feed.visible = false
		var A: Arena = g.arena; var s: Dictionary = A.spawns[(shot * 7 + int(a.fly)) % A.spawns.size()]; var look: Vector3 = s.pos + s.up.cross(Vector3(0.3, 0.2, 0.9)).normalized() * 9.0; var bd := 1e9
		for q: Array in A._taken: var d: float = q[0].distance_to(s.pos); if q[1] > 3.0 and d > float(a.get("near", "9")) and d < bd and (q[0] - s.pos).normalized().dot(s.up) > -0.3: bd = d; look = q[0]
		cam.global_transform = Transform3D(Basis(), s.pos + s.up * float(a.get("up", "2.2"))).looking_at(look + s.up * float(a.get("tilt", "4")), s.up)
		if a.has("say"): print("RESULT FLY %d at %s bearing %.0f" % [shot, s.pos.round(), rad_to_deg(atan2(-(look - s.pos).x, -(look - s.pos).z))])
		if a.has("face"): var fd := A.sky_dir(float(a.face) + shot * float(a.get("turn", "0")), float(a.get("tilt", "8"))); cam.global_transform = Transform3D(Basis(), s.pos + s.up * float(a.get("up", "2.2"))).looking_at(s.pos + s.up * float(a.get("up", "2.2")) + fd * 50.0, s.up)
	cam_hold -= dt
	if a.has("chase") and cam_hold <= 0.0 and g and g.state in ["intro", "live"]:
		var r: Robot = g.robots[int(a.chase)]
		if not cam: cam = Camera3D.new(); add_child(cam); cam.fov = 55
		cam.current = true; get_parent().hud.visible = false; get_parent().feed.visible = false
		var b := r.aim_basis; cam.global_transform = Transform3D(Basis(), r.chest() + (-b.z * 2.6 + b.x * 1.6 + b.y * 0.5) if a.get("side", "0") == "0" else r.chest() + b.z * 3.4 + b.x * 0.9 + b.y * 0.8).looking_at(r.chest(), b.y)
	if a.has("shots") and t >= next and not (a.has("shoot") and a.has("stage") and g and g.player.fired_t > 0.02 and t < next + 2.0): # a posed shot waits for the flash
		next = t + float(a.get("every", "4")); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [a.shots, a.get("name", "s"), shot]); shot += 1
	if t >= float(a.get("secs", "30")) or (g and g.state == "done"):
		if samples.size() > 10:
			var n := samples.size(); var sum := 0.0
			for x in samples: sum += x
			samples.sort(); var q := func(i: int, k: float) -> float: var l := cpus.map(func(x: Array) -> float: return x[i]); l.sort(); return l[int(n * k)]
			print("RESULT FRAME p50=%.1f p90=%.1f p95=%.1f  gpu p50=%.1f p90=%.1f p99=%.1f  render cpu p50=%.1f p90=%.1f p99=%.1f" % [samples[n / 2] * 1000, samples[int(n * 0.9)] * 1000, samples[int(n * 0.95)] * 1000, q.call(2, 0.5), q.call(2, 0.9), q.call(2, 0.99), q.call(1, 0.5), q.call(1, 0.9), q.call(1, 0.99)]); print("RESULT SLOW ", " ".join(slow))
			print("RESULT PERF avg=%.1ffps p99=%.1fms gpu=%.1fms process=%.1fms physics=%.1fms" % [n / sum, samples[int(n * 0.99)] * 1000, gpu / n, cpu / n, phys / n])
		if g and g.arena:
			print("RESULT LOAD %s %d ms" % [g.arena.cfg.id, g.load_ms]); print("RESULT map=%s state=%s round=%d wins=%s fps=%d worst=%.0fms objs=%d draws=%d tris=%d spawns=%d items=%d pads=%d heavies=%d" % [g.arena.cfg.id, g.state, g.round_no, g.team_wins, Engine.get_frames_per_second(), worst * 1000, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), g.arena.spawns.size(), g.arena.item_spots.size(), g.arena.pads.size(), g.arena.heavy_spots.size()])
			var js := 0
			for r in jit: js += jit[r]
			print("RESULT SHAKE %s reversals=%d" % [g.arena.cfg.id, js])
			for r: Robot in g.robots: print("  %-14s team=%d K=%d D=%d total=%d travel=%dm %s" % [r.callsign, r.team, r.kills, r.deaths, r.total, travel.get(r, 0.0), r.loadout.main])
		get_tree().quit()

## --split=S: S seconds into the match the picture is frozen and the layers on top of it are switched off in turn; prints what each one costs the GPU.
func _split(g: Match) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; get_tree().paused = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var m := get_parent(); var glass: CanvasGroup = m.glass; var feed: ColorRect = m.feed; var mat: ShaderMaterial = glass.material; var ways := {
		"all on": func() -> void: pass,
		"with the sun in the lens": func() -> void: (feed.material as ShaderMaterial).set_shader_parameter("flare", 1.0),
		"badly damaged": func() -> void: for q: ShaderMaterial in [mat, feed.material]: q.set_shader_parameter("wear", 0.9),
		"no glass, no read-outs": func() -> void: glass.visible = false,
		"no feed": func() -> void: feed.visible = false,
		"neither": func() -> void: glass.visible = false; feed.visible = false}
	var sum := {}; m.set_process(false)
	for q: ShaderMaterial in [mat, feed.material]: q.set_shader_parameter("wear", 0.0); q.set_shader_parameter("glitch", 0.0); q.set_shader_parameter("hit", 0.0)
	if a.has("old"): # the shaders as they were, from a folder outside the game
		for q: Array in [[mat, "visor"], [feed.material, "feed"]]: var sh := Shader.new(); sh.code = FileAccess.get_file_as_string("%s/%s_old.gdshader" % [a.old, q[1]]); q[0].shader = sh
	if a.has("same"): await _same(String(a.same), mat, feed.material); return
	for turn in 3:
		for k: String in ways:
			glass.visible = true; feed.visible = true; (feed.material as ShaderMaterial).set_shader_parameter("flare", 0.0)
			for q: ShaderMaterial in [mat, feed.material]: q.set_shader_parameter("wear", 0.0)
			(ways[k] as Callable).call()
			sum[k] = sum.get(k, 0.0) + await _gpu() / 3.0
	for k: String in sum: print("RESULT SPLIT %-26s %.2f ms (%+.2f)" % [k, sum[k], sum[k] - sum["all on"]])
	get_tree().quit()
func _gpu() -> float:
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var t := 0.0
	for k in 14: await get_tree().process_frame
	for k in 60: await get_tree().process_frame; t += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 60.0
	return t
## --split=S --same=DIR: does the picture stay the same with the shaders in DIR (x_old.gdshader)? Time stands still; counts the pixels that differ.
func _same(dir: String, gm: ShaderMaterial, fm: ShaderMaterial) -> void:
	Engine.time_scale = 0.0; var fresh := [gm.shader, fm.shader]; var old := []
	for n: String in ["visor", "feed"]: var sh := Shader.new(); sh.code = FileAccess.get_file_as_string("%s/%s_old.gdshader" % [dir, n]); old.append(sh)
	for w: Vector3 in [Vector3.ZERO, Vector3(0.3, 0.0, 0.3), Vector3(0.6, 0.0, 0.6), Vector3(0.95, 0.0, 0.9), Vector3(0.95, 0.6, 0.9), Vector3(0.0, 0.8, 0.0)]:
		for q: ShaderMaterial in [gm, fm]: q.set_shader_parameter("wear", w.x); q.set_shader_parameter("glitch", w.y); q.set_shader_parameter("hit", w.y); q.set_shader_parameter("hurt", w.z)
		var pics := []
		for set_: Array in [old, old, fresh]:
			gm.shader = set_[0]; fm.shader = set_[1]
			for k in 6: await get_tree().process_frame
			await RenderingServer.frame_post_draw; pics.append(get_viewport().get_texture().get_image())
		var out := []
		for j in [1, 2]:
			var x: PackedByteArray = pics[0].get_data(); var y: PackedByteArray = pics[j].get_data(); var n := 0; var most := 0
			for i in x.size(): var d := absi(x[i] - y[i]); most = maxi(most, d); n += int(d > 2)
			out.append("%d values differ (most %d)" % [n, most])
		print("RESULT SAME wear %.2f hit %.1f: old/old %s, old/new %s" % [w.x, w.y, out[0], out[1]])
	get_tree().quit()

func _trigger(on: bool) -> void:
	if on: Input.action_press("fire")
	elif Input.is_action_pressed("fire"): Input.action_release("fire")
