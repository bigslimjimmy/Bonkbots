extends Node
## Dev only: godot --headless --fixed-fps 120 --path . -- --test   (run with XDG_DATA_HOME pointing somewhere disposable)
## Without --fixed-fps it checks the same and takes as long as the game would. Wait for ticks, never for seconds.
var bad := 0
var n := 0
func ok(what: String, yes: bool, extra: Variant = "") -> void:
	n += 1
	if not yes: bad += 1
	print("RESULT %s  %s %s" % ["pass" if yes else "FAIL", what, extra if not yes else ""])
func ticks(k: int) -> void: for i in k: await get_tree().physics_frame
func frames(k: int) -> void: for i in k: await get_tree().process_frame # the menu looks at the buttons once a picture, however long that takes
func hush() -> void: while Time.get_ticks_msec() - Sfx._said <= 120: await get_tree().process_frame # one press makes one sound, by the clock on the wall: with --fixed-fps the next press would come too soon
func tap(a: String, k := 3) -> void: Input.action_press(a); await get_tree().process_frame; await ticks(k); Input.action_release(a); await get_tree().process_frame; await ticks(1)

## The left trigger of a real controller, pulled this far. The guard asks the devices, not the actions.
func lt(v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 6; e.axis = JOY_AXIS_TRIGGER_LEFT; e.axis_value = v; Input.parse_input_event(e)

## The arena is up and everybody stands in it, however slow the machine is.
func ready_(m: Node) -> void:
	while m.game == null or m.game.arena == null or m.game.state == "loading" or not m.game.player.alive: await get_tree().process_frame
	await ticks(8)

## The bonk of the round: the best one is kept, shown with puppets, and changes nothing.
func _again(m: Node) -> void:
	m.start({mode = 1, bots = 2, minutes = 5, rounds = 2, cap = 0, diff = 0, map = 6, mallet = 0}); await ready_(m); var g: Match = m.game; var p: Robot = g.player; for r: Robot in g.robots: if r != p: r.brain = null
	g.clock = 0.01; await ticks(100); ok("no bonk, no replay", g.replay.best.is_empty() and g.replay.lasts() == 0.0)
	var v: Robot = g.robots[1]; var w: Robot = g.robots[2]; v.protect_t = 0.0; w.protect_t = 0.0; v.hurt(999.0, p, "mallet", "head", Vector3.FORWARD); await ticks(100); w.protect_t = 0.0; w.hurt(999.0, p, "rifle", "limb", Vector3.FORWARD); await ticks(100)
	var b: Dictionary = g.replay.best; ok("a hammer to the head beats a rifle", b.get("v", -1) == v.idx and b.kept.size() > 60 and b.notes.any(func(e: Array) -> bool: return e[1] == "die"), [b.get("v"), b.get("worth"), b.get("kept", []).size()])
	var k := p.kills; var d := v.deaths; g.clock = 0.01; await ticks(4); ok("the round lasts as long as its replay", g.state == "over" and g.clock > Replay.BOARD + 4.0 and g.replay.soon(), g.clock)
	await ticks(150); ok("the robots are puppets, and it is standing again", g.replay.on and g.robots.all(func(r: Robot) -> bool: return not r.mine) and v.alive, [g.replay.on, v.alive])
	await ticks(190); ok("down it goes, and nobody scores twice", not v.alive and p.kills == k and v.deaths == d and g.fx.wrecks.bodies.size() > 0, [v.alive, p.kills, k, v.deaths, d])
	g.clock = 0.01; await ticks(3); while g.state == "loading": await get_tree().process_frame
	ok("after it everybody has their own robot back", g.round_no == 2 and not g.replay.on and g.robots.all(func(r: Robot) -> bool: return r.mine and r.alive) and p.pilot.process_mode == Node.PROCESS_MODE_INHERIT and Engine.time_scale == 1.0, [g.round_no, g.state, g.replay.on]); m.to_menu(); await ticks(3)

## Gravity gives out near the ruins (src/lull.gd): the same for everybody, up you go, and it comes back.
func _lull(m: Node) -> void:
	m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 0, map = 6, mallet = 0}); await ready_(m); var g: Match = m.game; var p: Robot = g.player; var L := g.arena.lull; for r: Robot in g.robots: if r != p: r.brain = null
	ok("there are places where gravity gives out", L != null and L.spots.size() > 2 and L.plan.size() > 3); if L == null: return
	var was := L.plan.duplicate(true); L.begin(5, 300.0); var a := L.plan.duplicate(true); L.begin(6, 300.0); var b := L.plan.duplicate(true); L.begin(5, 300.0); ok("the same on every Deck, another one every round", a == L.plan and a != b and was.size() > 0)
	while g.state != "live": await get_tree().process_frame
	var c: Vector3 = L.spots[0]; var hop := func() -> float:
		p.pilot.process_mode = Node.PROCESS_MODE_DISABLED; p.mv = Vector2.ZERO; p.velocity = Vector3.ZERO; p.global_position = Vector3(c.x + 6.0, g.arena.height(c.x + 6.0, c.z + 3.0) + 0.2, c.z + 3.0); await ticks(30)
		var y := p.global_position.y; var top := 0.0; p.jump = true; await ticks(3); p.jump = false
		for i in 300: await ticks(1); top = maxf(top, p.global_position.y - y); if p.on_floor: break
		return top
	L.plan = []; await ticks(3); var low: float = await hop.call(); L.plan = [[L.age, 9.0, 0, 0.0]]; await ticks(40); var high: float = await hop.call()
	ok("a jump there goes several times as high", low > 1.3 and low < 2.6 and high > low * 3.0 and high < 14.0, [low, high]); ok("but only there", absf(g.arena.gravity_at(c + Vector3(L.R + 1.0, 2, 0)).length() - g.arena.grav) < 0.01)
	L.plan = [[L.age - 9.0, 5.0, 0, 0.0]]; await ticks(3); ok("and it comes back", absf(g.arena.gravity_at(c).length() - g.arena.grav) < 0.01); p.pilot.process_mode = Node.PROCESS_MODE_INHERIT

func _crates(g: Match) -> void:
	var p := g.player; var v: Robot = g.robots.filter(func(r: Robot) -> bool: return r != p and r.alive)[0]; g._sky = 1e9; p.protect_t = 99.0; var full: int = Defs.WEAPONS[p.slots.main.id].reserve
	ok("supplies find a clear bit of sky", g.drop_in()); var d: Dictionary = g.pickups[-1]; var c: Crate = d.node; var empty := func(r: Robot) -> void: r.slots.main.res = 0; r.slots.side.res = 0; r.mun = 0
	empty.call(p); p.velocity = Vector3.ZERO; p.global_position = d.pos + d.up * 0.2; await ticks(60); ok("nothing to be had while it is still falling", d.kind == "drop" and not c.landed and p.slots.main.res == 0)
	await ticks(90); ok("it lands, and nobody is left inside it", c.landed and p.alive and p.global_position.distance_to(c._floor) > 0.6, [c.t, p.global_position.distance_to(c._floor)])
	empty.call(p); d.used.erase(p.idx); p.velocity = Vector3.ZERO; p.global_position = c._floor + c.global_basis.z * 1.2 + d.up * 0.1; await ticks(12); ok("everything loaded again", p.slots.main.res == full and p.slots.side.res > 0 and p.mun == Defs.MUN_MAX, [p.slots, p.mun])
	empty.call(p); await ticks(20); ok("once each", p.slots.main.res == 0 and c.spent); empty.call(v); p.global_position = c._floor + d.up * 12.0; await ticks(2); v.velocity = Vector3.ZERO; v.global_position = c._floor + c.global_basis.z * 1.2 + d.up * 0.1; await ticks(12); ok("the next one still gets theirs", d.used.has(v.idx), [v.alive, v.global_position.distance_to(d.pos), v.global_position, d.pos, v.hull, d.used, d.on, v.is_physics_processing()])
	for i in 40: if g._spawn_for(p).pos.distance_to(d.pos) < 1.0: ok("nobody starts inside a crate", false)
	d.t = -99.0; await ticks(12); ok("and then it is gone", not g.pickups.has(d) and not is_instance_valid(c)); p.slots.main.res = full; p.slots.side.res = 60; p.mun = 2; g._sky = 1e9

## The robots of the two works can be shot to pieces, and new ones come. --test --dolls [--pics=DIR, with a window]
## Every page of the menu with the buttons of a controller and nothing else: everything can be reached, is on the screen when it is, and there is a way back.
func _only_menus(m: Node) -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): _dir = a.trim_prefix("--pics=")
	m.to_menu(); await ticks(6); Game.pad_dev = 6; Game.pad = true; Game.bind()
	var press := func(b: int, wait := 3) -> void:
		for down: bool in [true, false]:
			var e := InputEventJoypadButton.new(); e.device = 6; e.button_index = b; e.pressed = down; Input.parse_input_event(e); for i in wait: await get_tree().process_frame
	var on := func() -> Control: return m.get_viewport().gui_get_focus_owner()
	var seen_ := func(c: Control) -> bool: var r := c.get_global_rect(); return m.get_viewport().get_visible_rect().grow(1.0).encloses(r) and (not m.menu.scroll.is_visible_in_tree() or m.menu.scroll.get_global_rect().grow(1.0).encloses(r))
	var name_ := func(c: Control) -> String: return "nothing" if c == null else (str(c.cap) if c is Archive.Cell else str(c.get("text")))
	for kind: String in Defs.KINDS:
		m.menu.open(0); m.menu.become(kind); await ticks(3)
		for t in Menu.TABS.size():
			await ticks(3); var what := "%s, %s" % [Menu.TABS[t], kind]; ok("%s: that's the page" % what, m.menu.tab == t, m.menu.tab)
			ok("%s: something is selected" % what, on.call() != null and on.call() in m.menu.buttons(), name_.call(on.call())); await _pic("%s_%d" % [kind, t])
			if m.menu.scroll.visible:
				var all: Array = m.menu.buttons(); var was := {}; var off := []; var stuck := []
				for i in all.size() + 1:
					var c: Control = on.call(); if c == null: stuck.append(i); break
					was[name_.call(c)] = true; await ticks(2); if not seen_.call(c): off.append(name_.call(c))
					if c.has_node("v") and "\u2039" in c.get_node("v").text and c.is_visible_in_tree():
						var v0: String = c.get_node("v").text; var many := all.size(); var me: String = c.text
						await press.call(JOY_BUTTON_DPAD_RIGHT); var c1: Control = on.call(); if c1 == null or name_.call(c1) != me: stuck.append("%s goes to %s" % [me, name_.call(c1)])
						await press.call(JOY_BUTTON_DPAD_LEFT); all = m.menu.buttons(); c = on.call(); if c == null or c.get_node_or_null("v") == null or c.get_node("v").text != v0 or all.size() != many: stuck.append("%s: %s" % [me, v0])
						if c: was[name_.call(c)] = true
					await press.call(JOY_BUTTON_DPAD_DOWN)
				ok("%s: down goes through all of it" % what, all.all(func(b: Button) -> bool: return was.has(b.text)), all.filter(func(b: Button) -> bool: return not was.has(b.text)).map(name_)); ok("%s: what is selected is on the screen" % what, off.is_empty(), off); ok("%s: a step changes that row and stays there" % what, stuck.is_empty(), stuck)
				await _pic("%s_%db" % [kind, t])
				for i in all.size() + 2: await press.call(JOY_BUTTON_DPAD_UP)
				ok("%s: and up again" % what, on.call() == all[0] or on.call() == all[-1], name_.call(on.call()))
			else: ok("%s: what is selected is on the screen" % what, m.menu.buttons().filter(func(b: Button) -> bool: return not m.get_viewport().get_visible_rect().grow(1.0).encloses(b.get_global_rect())).is_empty())
			await press.call(JOY_BUTTON_RIGHT_SHOULDER)
		ok("%s: after the last page comes the first" % kind, m.menu.tab == 0, m.menu.tab)
		for t in range(1, Menu.TABS.size()):
			m.menu.open(t); await ticks(3); await press.call(JOY_BUTTON_Y); await ticks(3); ok("%s: the other robot, same page" % Menu.TABS[t], m.menu.tab == t and Game.data.kind != kind and on.call() != null, [m.menu.tab, Game.data.kind]); await press.call(JOY_BUTTON_Y); await ticks(3)
			await press.call(JOY_BUTTON_B); await ticks(3); ok("%s: B goes back" % Menu.TABS[t], m.menu.tab == 0 and Game.data.kind == kind and on.call() != null, m.menu.tab)
	await _choosing(m, press, on)
	Net.role = "host"; Net.me = 1; Net.people = [Net.card()]; Net._open(Net.MAX); m.menu.open(Menu.FRIENDS); await ticks(4); var up_: Array = m.menu.buttons().filter(func(b: Button) -> bool: return name_.call(b) == "Upgrades"); ok("the host can make upgrades the same for all", up_.size() == 1, [Net.role, m.menu.tab, m.menu.buttons().map(func(b: Button) -> String: return name_.call(b))])
	if up_.size(): up_[0].grab_focus(); await ticks(2); await press.call(JOY_BUTTON_DPAD_RIGHT); ok("and it takes", int(Net._rules().get("even", 0)) == 1, Net._rules()); await ticks(40); await _pic("host")
	Game.data.net.even = 0; Net.close(); m.menu.open(0); await ticks(3)
	m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 12, mallet = 0}); await ready_(m); await ticks(10)
	await press.call(JOY_BUTTON_START); await ticks(4); ok("Start pauses", m.pause != null and get_tree().paused); await _pic("pause"); ok("Resume is selected", name_.call(on.call()) == "Resume", name_.call(on.call()))
	await press.call(JOY_BUTTON_DPAD_DOWN); await ticks(2); await press.call(JOY_BUTTON_DPAD_DOWN); await press.call(JOY_BUTTON_DPAD_DOWN); ok("down to Leave match", name_.call(on.call()) == "Leave match", name_.call(on.call())); for i in 3: await press.call(JOY_BUTTON_DPAD_UP)
	await ticks(2); await press.call(JOY_BUTTON_A); await ticks(4); ok("A on Resume goes on", m.pause == null and not get_tree().paused)
	await press.call(JOY_BUTTON_START); await ticks(4); await press.call(JOY_BUTTON_B); await ticks(4); ok("B leaves the pause too", m.pause == null and not get_tree().paused); if m.pause: await press.call(JOY_BUTTON_START); await ticks(3)
	await _between(m, press, on)
	await press.call(JOY_BUTTON_START); await ticks(4); for i in 3: await press.call(JOY_BUTTON_DPAD_DOWN)
	await ticks(2); await press.call(JOY_BUTTON_A); await ticks(8); ok("Leave match leads to the menu", m.game == null and m.menu != null and m.menu.tab == 0 and on.call() != null)
## The robots as buttons, and trying things on: looking changes nothing, least of all the other robot.
func _choosing(m: Node, press: Callable, on: Callable) -> void:
	m.menu.open(0); m.menu.become("anthro"); await ticks(4); await press.call(JOY_BUTTON_DPAD_RIGHT); await ticks(20); ok("from START MATCH it is over to the Xenobot", m.menu.hovered() == "xeno" and Game.data.kind == "anthro", m.menu.hovered()); await _pic("pod")
	await press.call(JOY_BUTTON_DPAD_LEFT); await ticks(2); ok("and back to the row", on.call() == m.menu.buttons()[0]); await press.call(JOY_BUTTON_DPAD_RIGHT); await press.call(JOY_BUTTON_B); await ticks(2); ok("B leaves everything as it was", Game.data.kind == "anthro" and on.call() == m.menu.buttons()[0])
	await press.call(JOY_BUTTON_DPAD_RIGHT); await press.call(JOY_BUTTON_A); await ticks(6); ok("A picks the robot, and it is back to START MATCH", Game.data.kind == "xeno" and on.call() == m.menu.buttons()[0], Game.data.kind); await _pic("picked")
	await press.call(JOY_BUTTON_DPAD_LEFT); await press.call(JOY_BUTTON_A); await ticks(6); ok("the same on the other side", Game.data.kind == "anthro" and on.call() == m.menu.buttons()[0], Game.data.kind)
	for t: int in [Menu.LOADOUT, Menu.CHASSIS]:
		m.menu.open(t); await ticks(4); var A: Archive = m.menu.page; var plain := {}; var saved := JSON.stringify(Game.data); var odd := []; for k: String in A.booths: plain[k] = A.booths[k]._now + A.booths[k]._has
		for c: Control in m.menu.buttons():
			c.grab_focus(); await get_tree().process_frame; var o: String = Game.other(c.kind); if A.booths[o]._now + A.booths[o]._has != plain[o]: odd.append("%s changes the %s" % [c.get("cap"), o])
		(A.booths.anthro as Control).grab_focus(); await ticks(2); ok("page %d: trying things on one robot never shows on the other" % t, odd.is_empty(), odd.slice(0, 4)); ok("page %d: and nothing stays on by itself" % t, saved == JSON.stringify(Game.data) and A.booths.keys().all(func(k: String) -> bool: return A.booths[k]._now + A.booths[k]._has == plain[k]))
	var L: Dictionary = Game.data.lines.anthro; var cells := func(kind: String, cap: String) -> Array: return m.menu.buttons().filter(func(b: Button) -> bool: return b is Archive.Cell and b.kind == kind and b.cap == cap)
	var room: Archive.Booth = m.menu.page.booths.xeno; var coat: Array = m.menu.buttons().filter(func(b: Button) -> bool: return b is Archive.Cell and b.kind == "anthro" and b.about.begins_with(Defs.PAINTS.anthro[Defs.PAINTS.anthro.keys()[1]].name)); L.owned["paint:" + Defs.PAINTS.anthro.keys()[1]] = true; m.menu.page.fresh(); coat[0].grab_focus(); await ticks(2); await press.call(JOY_BUTTON_A); await ticks(2)
	ok("paint goes on without the page being laid out again", L.look.paint == Defs.PAINTS.anthro.keys()[1] and is_instance_valid(room) and room == m.menu.page.booths.xeno and on.call() == coat[0] and coat[0].on, L.look.paint); L.look.paint = "works"
	m.menu.open(Menu.LOADOUT); await ticks(4); L.stats.vs_shotgun = Defs.LEARN - 1; m.menu.page.fresh(); var twin: Control = cells.call("anthro", "XENO")[1]; twin.grab_focus(); await ticks(30); await _pic("twin"); await press.call(JOY_BUTTON_A); await ticks(2); ok("49 of them are not enough", L.loadout.main == "rifle" and not twin.own)
	L.stats.vs_shotgun = Defs.LEARN; m.menu.page.fresh(); await press.call(JOY_BUTTON_A); await ticks(2); ok("50 are: the Anthrobot carries a Xenobot's shotgun", L.loadout.main == "shotgun" and Game.my_loadout().make_main == "xeno" and twin.on, Game.my_loadout()); ok("and nothing else is unlocked with it", not Game.may("rifle", "xeno", "anthro") and not Game.may("shotgun", "anthro", "xeno")); await ticks(20); await _pic("learnt")
	var sword: Array = cells.call("anthro", "SWORD"); sword[0].grab_focus(); await ticks(50); await _pic("sword"); await press.call(JOY_BUTTON_A); await ticks(2); ok("a sword for the mallet rounds", Game.my_loadout().arm == "sword")
	L.done.erase("bonk"); m.menu.page.fresh(); var blue: Control = m.menu.buttons().filter(func(b: Button) -> bool: return b is Archive.Cell and b.kind == "anthro" and b.about.begins_with("Azure"))[0]; blue.grab_focus(); await ticks(50); await _pic("blade"); await press.call(JOY_BUTTON_A); await ticks(2); ok("a blade has to be won", Game.my_loadout().blade == "works")
	L.stats.bonks = 10; Game.check_achievements(); m.menu.page.fresh(); await press.call(JOY_BUTTON_A); await ticks(2); ok("ten kills with it, and it is blue", Game.my_loadout().blade == "azure", Game.my_loadout()); L.loadout = Game.fresh("anthro").loadout; L.stats = {}; L.done = {}; L.tokens = 6; m.menu.open(0); await ticks(3)

## The pause menu: something else for the next robot, the settings, and the loadout between two robots.
func _between(m: Node, press: Callable, on: Callable) -> void:
	var g: Match = m.game; var p := g.player; Game.line.loadout = Game.fresh(Game.data.kind).loadout; g.refit(); g.state = "live"; g.clock = 300.0; await ticks(3); await press.call(JOY_BUTTON_START); await ticks(4); await press.call(JOY_BUTTON_DPAD_DOWN); await press.call(JOY_BUTTON_A); await ticks(12); ok("the loadout is in the pause menu", m.pause.page == Pause.KIT and on.call() != null); await _pic("kit")
	var had: String = p.weapon_id(); await press.call(JOY_BUTTON_DPAD_RIGHT); await ticks(2); ok("left and right go through the guns", Game.line.loadout.main == "shotgun", Game.line.loadout.main); for i in 4: await press.call(JOY_BUTTON_DPAD_DOWN)
	await ticks(20); await _pic("kit_nade"); await press.call(JOY_BUTTON_DPAD_DOWN); await press.call(JOY_BUTTON_DPAD_RIGHT); await ticks(20); ok("and through what there is for a mallet round", Game.line.loadout.arm == "sword", Game.line.loadout); await _pic("kit_arm")
	await press.call(JOY_BUTTON_B); await ticks(3); ok("B goes back to the first page", m.pause != null and m.pause.page == Pause.FRONT); await press.call(JOY_BUTTON_DPAD_DOWN); await press.call(JOY_BUTTON_A); await ticks(4); var pad0: float = Game.data.set.pad; ok("the settings are there too", m.pause.page == Pause.SETTINGS)
	await press.call(JOY_BUTTON_DPAD_RIGHT); await ticks(12); ok("and take effect", Game.data.set.pad > pad0, Game.data.set.pad); await _pic("pause_set"); Game.data.set.pad = pad0; var all: Array = m.pause.list.find_children("*", "Button", true, false); var off := []
	for b: Control in all: b.grab_focus(); await ticks(2); if not m.pause.scroll.get_global_rect().grow(1.0).encloses(b.get_global_rect()): off.append(b.get("text"))
	ok("every setting can be got to", all.size() > 20 and off.is_empty(), [all.size(), off]); await press.call(JOY_BUTTON_B); await ticks(2); await press.call(JOY_BUTTON_B); await ticks(4); ok("this robot keeps what it has", m.pause == null and p.weapon_id() == had and p.loadout.main == "shotgun", [p.weapon_id(), p.loadout])
	p.protect_t = 0.0; p.die(null, "fist", "limb", Vector3.ZERO); await ticks(10); await _pic("dead"); await press.call(JOY_BUTTON_Y); await ticks(6); ok("scrapped, Y opens the loadout and the arena goes on", m.pause != null and m.pause.page == Pause.KIT and not get_tree().paused, m.pause); await ticks(40); await _pic("kit_quick")
	await ticks(220); ok("the next robot waits until that is done", not p.alive and p.respawn_t < -0.5 and m.pause != null, p.respawn_t); await press.call(JOY_BUTTON_B); await ticks(6); ok("and then comes with the new gun", p.alive and p.weapon_id() == "shotgun" and m.pause == null, [p.alive, p.weapon_id()]); await ticks(10)
	Game.line.loadout = Game.fresh(Game.data.kind).loadout; g.refit()

func _only_dolls(m: Node) -> void:
	for map in [12, 13]:
		m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = map, mallet = 0}); await ready_(m); await _dolls(m.game, map)
var _dir := ""
func _pic(name_: String) -> void: if _dir != "": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, name_])
func _dolls(g: Match, map: int) -> void:
	var p := g.player; for r: Robot in g.robots: if r != p: r.brain = null; r.global_position = Vector3(0, 300, 0); r.set_physics_process(false)
	if g.state != "live": g.begin_play()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): _dir = a.substr(7)
	var D := g.arena.dolls; var by := {}; for q in D.groups: by[q.name] = by.get(q.name, 0) + q.dolls.size()
	ok("there are robots on belts, on hooks and on the floor of map %d" % map, by.get("belt", 0) >= 20 and by.get("hooks", 0) >= 10 and by.get("floor", 0) >= 10, by); p.protect_t = 999.0; p.set_physics_process(false)
	if _dir != "": await ticks(200)
	var stand := func(at: Vector3, to: Vector3) -> void: # somewhere, looking at something
		var d := to - at; p.aim_basis = Basis(Vector3.UP, atan2(-d.x, -d.z)); p.global_transform = Transform3D(p.aim_basis, at - Vector3.UP * p.eye_h()); d = to - p.eye(); p.pitch = asin(clampf(d.normalized().y, -1, 1)); p.pilot.cam.global_transform = Transform3D(p.aim_basis * Basis(Vector3.RIGHT, p.pitch), p.eye()); p.reset_physics_interpolation()
	var shoot := func(shots: int) -> void:
		for q in shots: p.slots[p.cur].mag = 9; p.bloom = 0.0; p.ads = true; p.cool = 0.0; p._shoot(p.weapon(), p.slots[p.cur]); await ticks(4)
	for kind: String in ["floor", "belt", "hooks"]:
		var q: Dolls.Group = D.groups.filter(func(e: Dolls.Group) -> bool: return e.name == kind)[0]; var d: Dolls.Doll = null
		if kind == "belt": for l in g.arena.get_children(): if l is AssemblyLine and l.group == q: Dolls.since += fposmod(Dolls.clock() + l.late, AssemblyLine.BEAT) - 1.6; await ticks(6) # just come to rest
		for e in q.dolls: # one with room in front of it
			var c := Dolls.chest(e); var f := -e.body.global_basis.z.normalized(); if e.down or (kind == "belt" and not e in q.dolls.slice(2, 4)): continue
			for w: Vector3 in [f, f.rotated(Vector3.UP, 0.6), f.rotated(Vector3.UP, -0.6), f.rotated(Vector3.UP, 1.2)]:
				var from := c + w * 4.0 + Vector3.UP * (0.3 if kind != "hooks" else -1.4); if p._ray(from, c, 1).is_empty() and D.ray(from, c).get("doll") == e: d = e; stand.call(from, c); break
			if d: break
		ok("%s %d: one of them can be seen" % [kind, map], d != null); if d == null: continue
		var off := p.eye() - Dolls.chest(d); await ticks(4); await _pic("%d_%s_0" % [map, kind]); var c := Dolls.chest(d); stand.call(c + off, c); var was := d.hp; await shoot.call(1)
		ok("%s %d: a shot hurts it and it rocks" % [kind, map], d.hp < was and d.busy, [was, d.hp, d.stage]); await ticks(3); await _pic("%d_%s_1" % [map, kind])
		for i in 14: if not d.down: stand.call(p.eye() if i < 6 or kind != "hooks" else Dolls.chest(d) + Vector3(0, -1.5, 0.6), Dolls.chest(d)); await shoot.call(1)
		ok("%s %d: enough of them and it comes apart" % [kind, map], d.down and not d.body.visible and g.fx.wrecks.bodies.size() > 0, [d.hp, g.fx.wrecks.bodies.size()]); await ticks(10); await _pic("%d_%s_2" % [map, kind]); await ticks(34); await _pic("%d_%s_3" % [map, kind])
		if d.wall: ok("%s %d: and nothing is in the way there any more" % [kind, map], d.wall.disabled)
		if kind == "floor":
			var o: Dolls.Doll = null; for e in q.dolls: if not e.down: o = e
			var H := D.form(o.kind, o.stage).filter(func(e: Array) -> bool: return e[0] == "head"); var h: Vector3 = o.body.global_transform * ((H[0][1] + H[0][2]) * 0.5); var hit := D.ray(h + Vector3(0, 0.1, 3), h); ok("a line to its head finds the head", hit.get("zone", "") == "head" or hit.get("doll") != o, hit.get("zone"))
			D.hurt(o, 999.0, "head", Vector3.FORWARD, p); await ticks(12); await _pic("%d_head" % map); ok("a head comes off", o.down)
			var left := q.dolls.filter(func(e: Dolls.Doll) -> bool: return not e.down).size(); g.explode(Dolls.chest(d) - d.body.global_basis.z.normalized() * 1.2, 7.0, 190.0, p, "missile", 0.0); await ticks(14); await _pic("%d_blast" % map); await ticks(40)
			ok("a blast takes some of them", q.dolls.filter(func(e: Dolls.Doll) -> bool: return not e.down).size() < left, left)
			d.t = Dolls.AGAIN * 2.1; stand.call(Dolls.chest(d) + Vector3(30, 20, 0), Dolls.chest(d)); await ticks(3); ok("after a while there is a new one", not d.down and d.body.visible and (d.wall == null or not d.wall.disabled))
		if kind == "belt":
			var L: Array = []; for e in q.dolls: L.append(e.key)
			Dolls.since -= AssemblyLine.BEAT; stand.call(Dolls.chest(q.dolls[3]) + Vector3(0, 1, 3), Dolls.chest(q.dolls[3])); await ticks(20); ok("the belt moves on: the gap goes along and a new one comes in", d in q.dolls and d.down and q.dolls[0].key == L[0] + 1, [L, q.dolls[0].key, d.down])
			Dolls.since -= AssemblyLine.BEAT * 7; await ticks(20); ok("and some beats later they are all new", q.dolls.all(func(e: Dolls.Doll) -> bool: return not e.down))
	var before := p.global_position; ok("nobody went anywhere", before.is_finite())

func _only_dash(m: Node) -> void: # --test --dash
	m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 0}); await ready_(m); await _dashes(m.game)

## A Packet Dash always goes somewhere, whatever is in the way; and when it can't, it costs nothing.
## --planets: over to the next planetoid the feet come first, the gaze stays where it was, and behind the shoulder a zoom stays behind it.
func _planets(m: Node) -> void:
	var worst := 0.0
	for i in 400: # turning over never moves what is looked at, and always gets there
		var b := Arena.frame(Vector3.ZERO, Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(), randf() * TAU).basis.orthonormalized(); var t := randf_range(-1.5, 1.5); var want := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() if i % 3 else -b.y; var side := 0.0; var d := -(b * Basis(Vector3.RIGHT, t)).z
		for k in 400: var a := Robot.roll_over(b, t, want, 0.05, side); b = a[0]; t = a[1]; side = a[2]; worst = maxf(worst, d.angle_to(-(b * Basis(Vector3.RIGHT, t)).z)); if a[3] < 0.05: break
		worst = maxf(worst, b.y.angle_to(want) - 0.12)
	ok("turned over in the air the gaze stays and the feet get there", worst < 0.02, worst)
	m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 1, mallet = 0}); await ready_(m); var g: Match = m.game; var p := g.player; var L := p.pilot; g.robots[1].brain = null; if g.state != "live": g.begin_play()
	var tip := 0.0; var fast := 0.0; var sway := 0.0; var got := 0; var long := 0.0; var pads: Array = g.arena.pads.slice(0, 8)
	for q: Dictionary in pads:
		p.spawn({pos = q.pos + q.up * 0.2, up = q.up, yaw = randf() * TAU}); p._padcool = 0.0; p.protect_t = 99.0; var to := g.arena.body_at(q.pos + q.vel); await ticks(3); await frames(3); var was := L.cam.global_basis.orthonormalized(); var gaze := -was.z; var turn := 0.0; var span := 0.0 # over 30 ms: a frame's turn does not always belong to that frame's time
		for k in 900:
			await frames(1); var now := L.cam.global_basis.orthonormalized(); var took := get_process_delta_time(); long += took; var by := (now * was.transposed()).get_rotation_quaternion().get_angle()
			if not p.on_floor and p._air_t > 0.05:
				turn += minf(by, TAU - by); span += took; sway = maxf(sway, gaze.angle_to(-now.z))
				if span >= 0.03: fast = maxf(fast, turn / span); turn = 0.0; span = 0.0
			was = now; if p.get_slide_collision_count() and p._air_t > 0.3: tip = maxf(tip, p.up.angle_to(-g.arena.gravity_at(p.global_position, to))); break
		await ticks(20); got += int(p.on_floor and g.arena.body_at(p.global_position) == to)
	ok("thrown to another planetoid it lands on its feet", got == pads.size() and tip < 0.1, [got, pads.size(), tip]); ok("the picture turns gently and keeps to what it showed", fast < 5.5 and sway < 0.05, [fast, sway]); ok("with time to look around on the way", long / pads.size() > 1.2, long / pads.size())
	Game.data.set.gun_view = 1; await ticks(20); var far := L.cam.global_position.distance_to(p.eye()); L._zoom = true; await ticks(50); var near_ := L.cam.global_position.distance_to(p.eye())
	ok("zooming in from behind the shoulder stays there and comes closer", L.outside() and L._out and p.ads and not L.held.visible and p.rig.visible and near_ < far * 0.75 and near_ > 0.7 and L.nearer() > 1.05, [far, near_, L.nearer()]); L._zoom = false; Game.data.set.gun_view = 0; await ticks(20)

func _dashes(g: Match) -> void:
	var p := g.player; var L := p.pilot; L.set_process(false); for r: Robot in g.robots: if r != p: r.brain = null
	var at := g.arena.global_position + Vector3(0, 260, 0); while at.y > 20.0 and g.arena.contain(at + Vector3.UP * 14.0, Vector3.ZERO)[0] != at + Vector3.UP * 14.0: at.y -= 2.0
	var fl := StaticBody3D.new(); fl.collision_layer = 1; g.add_child(fl); fl.global_position = at
	var box := func(size: Vector3, pos: Vector3, tip := 0.0) -> CollisionShape3D: var b := BoxShape3D.new(); b.size = size; var c := CollisionShape3D.new(); c.shape = b; fl.add_child(c); c.position = pos; c.rotation.x = tip; return c
	box.call(Vector3(90, 1, 90), Vector3(0, -0.5, 0))
	var go := func(stick: Vector2, pitch_ := 0.0) -> Array: # how far in a third of a second, and what it cost
		p.velocity = Vector3.ZERO; p.global_position = at + Vector3.UP * 0.05; p.aim_basis = Basis(); p.pitch = pitch_; p.dash_t = 0.0; p.dash_wait = 0.0; p._climb = 0.0; p.protect_t = 99.0; p.stun_t = 0.0
		p.mv = Vector2.ZERO; await ticks(8); p.dashes = 1.0; p.mv = stick; var from := p.global_position; p.velocity = Vector3.ZERO; p.dash()
		for i in 20: p.mv = stick; await ticks(1)
		var v := p.global_position - from; return [Vector2(v.x, v.z).length(), 1.0 - p.dashes, v]
	var a: Array = await go.call(Vector2.ZERO); ok("a dash straight on from standing", a[0] > 3.0 and a[1] > 0.8, a)
	a = await go.call(Vector2.ZERO, -1.2); ok("looking at the floor doesn't aim it into the floor", a[0] > 3.0, a)
	for s: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0.6, 0.6)]: a = await go.call(s); ok("a dash any way the stick goes", a[0] > 3.0 and Vector2(a[2].x, -a[2].z).normalized().dot(s.normalized()) > 0.95, [s, a])
	var c: CollisionShape3D = box.call(Vector3(30, 0.7, 30), Vector3(0, 0, -16.4)); a = await go.call(Vector2(0, 1)); ok("over a kerb", a[0] > 3.0, a); c.free()
	c = box.call(Vector3(30, 1.2, 0.4), Vector3(0, 0, -2.2)); a = await go.call(Vector2(0, 1)); ok("a low wall two metres off: it goes at least that far", a[0] > 1.3, a); c.free()
	c = box.call(Vector3(30, 1, 30), Vector3(0, 2.6, -16.0), 0.35); a = await go.call(Vector2(0, 1)); ok("up a slope", a[0] > 2.5, a); c.free()
	c = box.call(Vector3(30, 6, 1), Vector3(0, 3, -1.0)); a = await go.call(Vector2(0.5, 1)); ok("along a wall that is in the way", a[0] > 2.0, a)
	a = await go.call(Vector2(0, 1)); ok("face to a wall it costs nothing", a[1] < 0.01, a); a = await go.call(Vector2(0, -1)); ok("and away from it, it goes", a[0] > 3.0, a); c.free()
	# without legs there is no dash; mended, or with the next robot, there is
	for how: String in ["mended", "scrapped"]:
		p.global_position = at + Vector3.UP * 0.05; p.velocity = Vector3.ZERO; await ticks(4); p.lose_leg(g.robots[1], "rifle", Vector3.FORWARD, -2); await ticks(2); p.dashes = 1.0; p.dash_wait = 0.0; p.dash(); var lying := p.dashes
		if how == "mended": p.regrow()
		else: p.spawn({pos = at + Vector3.UP * 0.05, up = Vector3.UP, yaw = 0.0})
		await ticks(4); ok("no legs, then %s: no dash until then" % how, lying >= 0.99 and p.lost < 0, [lying, p.lost])
	a = await go.call(Vector2(0, 1)); ok("and it dashes", a[0] > 3.0, a)
	if _dir != "": # what it looks like: another one's from the side, then one's own
		var o: Robot = g.robots[1]; L.set_process(true); var plate := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(90, 1, 90); plate.mesh = pm; plate.position.y = -0.5; var grey := StandardMaterial3D.new(); grey.albedo_color = Color("6d7278"); plate.material_override = grey; fl.add_child(plate)
		for alien: bool in [false, true]:
			p.spawn({pos = at + Vector3(0, 0.05, 0), up = Vector3.UP, yaw = 0.0}); o.spawn({pos = at + Vector3(2.6, 0.05, 6.0), up = Vector3.UP, yaw = -PI * 0.5}); L.view = Basis(); L.tilt = -0.05; await ticks(50); L.view = Basis(); L.tilt = -0.05; await ticks(6); var n_: String = ["anthro", "xeno"][int(alien)]
			o.build.kind = n_; o.dashes = 1.0; o.mv = Vector2(0, 1); o.dash(); await ticks(5); await _pic("dash_%s_seen" % n_); await ticks(5); await _pic("dash_%s_seen2" % n_); await ticks(60)
			p.build.kind = n_; p.dashes = 1.0; p.dash_wait = 0.0; p.dash(); await ticks(4); await _pic("dash_%s_own" % n_); await ticks(40)
		plate.queue_free()
		L.set_process(false)
	await _nades(g, at, box)
	L.set_process(true); p.mv = Vector2.ZERO; fl.queue_free()

## The islands, and Rocket Bonk on them. --test --isles
func _isles(m: Node) -> void:
	m.start({mode = 2, bots = 3, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 0, mallet = 1}); await ready_(m); var g: Match = m.game; var p := g.player; var I: Isles = g.arena.isles; if g.state != "live": g.begin_play()
	for r: Robot in g.robots: r.brain = null; r.protect_t = 0.0; r.mv = Vector2.ZERO
	ok("Rocket Bonk goes to the islands, and the mallets stay at home", g.arena.kind == "isles" and g.rockets and not g.mallet and g.ffa, [g.arena.kind, g.mallet]); ok("everybody holds a launcher that never runs dry", g.robots.all(func(r: Robot) -> bool: return r.weapon().slot == "rocket" and r.weapon().get("endless", false)))
	ok("nothing else to pick up a gun from", g.pickups.all(func(d: Dictionary) -> bool: return d.kind in ["booster", "jump", "light"]), g.pickups.map(func(d: Dictionary) -> String: return d.kind)); ok("there is a way to every island", I.cut_off().is_empty(), I.cut_off())
	var off := g.arena.spawns.filter(func(s: Dictionary) -> bool: return I.on(s.pos.x, s.pos.z) < 0 or g.arena.height(s.pos.x, s.pos.z) < -40.0); ok("everybody starts on solid ground", off.is_empty(), off.size())
	var missed := []; var L := p.pilot; L.set_process(false)
	for d: Dictionary in g.arena.pads: # thrown without touching the stick
		p.spawn({pos = d.pos + d.up * 0.3, up = d.up, yaw = 0.0}); p._padcool = 0.0; p.protect_t = 99.0; var flew := false
		for k in 420: await ticks(1); flew = flew or p._air_t > 0.5; if flew and p.on_floor or not p.alive: break
		if not p.alive or Vector2(p.global_position.x - d.land.x, p.global_position.z - d.land.z).length() > 4.5: missed.append([d.pos, d.land, p.global_position, p.alive])
	ok("the pads throw you onto the island they point at", missed.is_empty(), missed)
	# a jump just after the edge still counts, one too late does not
	var foot := func(late: float) -> bool:
		p.spawn({pos = Vector3(0, 40, 0), up = Vector3.UP, yaw = 0.0}); var fl := StaticBody3D.new(); fl.collision_layer = 1; var bs := BoxShape3D.new(); bs.size = Vector3(4, 1, 4); var cs := CollisionShape3D.new(); cs.shape = bs; fl.add_child(cs); g.add_child(fl); fl.global_position = Vector3(0, 34, 0); p.global_position = Vector3(0, 34.55, 0); p.velocity = Vector3.ZERO; await ticks(12); p.mv = Vector2(0, 1)
		for k in 120: await ticks(1); if not p.on_floor: break
		await ticks(int(late * 60.0)); p.jump = true; await ticks(1); p.jump = false; var up_ := p.velocity.y > 1.0; p.mv = Vector2.ZERO; fl.queue_free(); return up_
	ok("a jump a fifth of a second after the edge still counts", await foot.call(0.18)); ok("half a second after it does not", not await foot.call(0.5)); p.mv = Vector2.ZERO
	# down on one knee: smaller, slower, and up again by itself to run or jump
	var on: Dictionary = g.arena.spawns.filter(func(s: Dictionary) -> bool: return I.on(s.pos.x, s.pos.z) == 0)[0]; p.spawn(on); await ticks(30); var tall_: float = p.eye_h(); var body: float = (p._col.shape as CapsuleShape3D).height; p.crouch = true; await ticks(20); var h_: float = (p._col.shape as CapsuleShape3D).height
	ok("crouching makes a robot smaller", p.duck_k == 1.0 and p.eye_h() < tall_ - 0.4 and h_ < body - 0.4, [p.duck_k, tall_, p.eye_h(), body, h_]); p.mv = Vector2(0, 0.7); await ticks(30); var slow_: float = p.velocity.slide(p.up).length(); ok("and slower", p.duck_k == 1.0 and slow_ > 0.8 and slow_ < 3.6, slow_)
	p.mv = Vector2.ZERO; await ticks(10); p.jump = true; await ticks(1); p.jump = false; await ticks(14); ok("a jump gets it up again", not p.crouch and p.duck_k == 0.0 and absf((p._col.shape as CapsuleShape3D).height - body) < 0.01, [p.crouch, p.duck_k]); await ticks(40)
	# rockets: straight, always as fast; pushed further in the air than on the ground; one's own takes little and lifts
	var v: Robot = g.robots[1]; var there: Dictionary = g.arena.spawns.filter(func(s: Dictionary) -> bool: return I.on(s.pos.x, s.pos.z) == 0)[0]
	p.spawn(there); await ticks(20); p.pitch = 1.2; p.fire = true; await ticks(2); p.fire = false; var s_: Array = g.find_children("*", "Node3D", true, false).filter(func(q: Node) -> bool: return q is Shell and not q.is_queued_for_deletion()); ok("the trigger sends a rocket", s_.size() == 1, s_.size())
	if s_.size(): var a: Vector3 = s_[0].global_position; var w0: Vector3 = s_[0].vel; await ticks(30); if is_instance_valid(s_[0]): ok("it flies straight, at its own speed", s_[0].vel.is_equal_approx(w0) and absf(w0.length() - float(Defs.ROCKET.speed)) < 0.5 and absf(s_[0].global_position.distance_to(a) - w0.length() * 0.5) < 1.5, [w0.length(), s_[0].vel.length()])
	p.spawn(there); await ticks(20); p.protect_t = 0.0; var h0 := p.hull + p.shield; g.explode(p.global_position, Defs.ROCKET.wide, Defs.ROCKET.dmg, p, "missile", Defs.ROCKET.own, Defs.ROCKET.push, Defs.ROCKET.juggle); var rise := p.velocity.y; ok("a rocket at your own feet is a way up, and costs little", rise > 9.0 and h0 - p.hull - p.shield < 12.0, [rise, h0 - p.hull - p.shield]); await ticks(120)
	var shove := func(high: bool) -> float: v.spawn(there); v.protect_t = 0.0; await ticks(20); v.velocity = Vector3.ZERO; v.on_floor = not high; g.explode(v.chest() - Vector3(1.5, 0, 0), Defs.ROCKET.wide, 1.0, p, "missile", 0.1, Defs.ROCKET.push, Defs.ROCKET.juggle); var q := v.velocity.length(); await ticks(4); return q
	var low_: float = await shove.call(false); var high_: float = await shove.call(true); ok("who is in the air already flies further", high_ > low_ * 1.15 and low_ > 7.0, [low_, high_])
	# over the edge: the one who pushed gets it, and nobody does for a step too far
	var k0 := p.kills; v.spawn(there); v.protect_t = 0.0; await ticks(6); v.hurt(5.0, p, "missile", "limb", Vector3.RIGHT); v.global_position = Vector3(300, -20, 0); v.velocity = Vector3(9, -14, 0); await ticks(40); ok("knocked over the edge: gone at once, and the push counts", not v.alive and p.kills == k0 + 1, [v.alive, p.kills - k0])
	var t0: int = Game.line.tokens; k0 = p.kills; var all0 := g.robots.map(func(r: Robot) -> int: return r.kills); p.spawn(there); await ticks(6); p._hitter = null; p.global_position = Vector3(300, -20, 0); p.velocity = Vector3(0, -14, 0); await ticks(40); ok("stepping off by yourself pays nobody", not p.alive and p.kills <= k0 and Game.line.tokens == t0 and g.robots.map(func(r: Robot) -> int: return r.kills).slice(1) == all0.slice(1), [p.alive, p.kills - k0, Game.line.tokens - t0])
	v.spawn(there); v.protect_t = 0.0; await ticks(6); for i in 6: v.hurt(24.0, p, "missile", "leg", Vector3.RIGHT)
	ok("no limbs come off here", v.lost < 0 and not v.armless, [v.lost, v.armless]); L.set_process(true); await ticks(10)

## Grenades skip, roll and go off a moment after the first touch. `at`: a floor of 90 x 90 m; box: puts something on it.
func _nades(g: Match, at: Vector3, box: Callable) -> void:
	var p := g.player; var foe: Robot = g.robots[1]; p.global_position = at + Vector3(0, 0.05, 30); foe.global_position = at + Vector3(40, 0.05, 40); g.state = "live"; await ticks(3)
	var toss := func(from: Vector3, v: Vector3, who: Robot = p) -> Dictionary: # follows one until it goes off
		var s := g.launch("explosive", at + from, v, who); var o := {hops = [], tops = [], first = -1.0, t = 0.0, low = 99.0, end = Vector3.ZERO, roll = 0.0, robot = false}; var was := 0; var top := 0.0
		while is_instance_valid(s) and not s.is_queued_for_deletion() and o.t < 7.0:
			await ticks(1); if not is_instance_valid(s) or s.is_queued_for_deletion(): break
			o.t += 1.0 / 60.0; var q := s.global_position - at; o.low = minf(o.low, q.y); top = maxf(top, q.y); o.end = q
			if s.hops != was: was = s.hops; o.hops.append(q); o.tops.append(top); top = 0.0; if o.first < 0.0: o.first = o.t
			if was > 0 and q.y < 0.12: o.roll += Vector2(s.vel.x, s.vel.z).length() / 60.0
		return o
	var a: Dictionary = await toss.call(Vector3(0, 1.7, 30), Vector3(0, 3, -21)); var bits := [a.hops.size(), snappedf(a.first, 0.01), snappedf(a.t, 0.01), a.end, a.tops.map(func(x: float) -> float: return snappedf(x, 0.01)), snappedf(a.roll, 0.1)]; print("RESULT note  a flat throw ", bits)
	ok("a grenade skips at least twice, lower every time", a.hops.size() >= 2 and a.tops[1] < a.tops[0] and a.tops[1] > 0.25, bits); ok("it keeps going after the first touch", a.end.z < a.hops[0].z - 6.0, bits)
	ok("the fuse is short and starts with the first touch", absf(a.t - maxf(a.first + Shell.FUSE, Shell.SOONEST)) < 0.06, bits); ok("it never sinks into the floor", a.low > 0.05, a.low)
	a = await toss.call(Vector3(0, 0.6, 0), Vector3(0, 0, -4)); ok("a short one doesn't go off in your face", a.t >= Shell.SOONEST - 0.03, a.t); ok("and rolls out", a.roll > 0.3, a.roll)
	var c: CollisionShape3D = box.call(Vector3(30, 8, 1), Vector3(0, 4, -10.5)); a = await toss.call(Vector3(0, 1.7, 4), Vector3(8, 3, -18)); ok("off a wall it comes back, and goes on along it", a.end.z > -9.0 and a.end.x > a.hops[0].x + 3.0, [a.hops, a.end])
	c.free(); foe.spawn({pos = at + Vector3(0, 0.05, -6), up = Vector3.UP, yaw = 0.0}); foe.protect_t = 0.0; await ticks(3); var full := foe.hull + foe.shield; var s := g.launch("explosive", at + Vector3(0, 1.3, 2), Vector3(0, 0, -16), p); var hit := -1; var still := 0.0
	for i in 200:
		if not is_instance_valid(s) or s.is_queued_for_deletion(): break
		if hit < 0 and s.hops > 0: hit = i; still = foe.hull + foe.shield
		foe.velocity = Vector3.ZERO; await ticks(1)
	await ticks(3); ok("it knocks against a robot and goes off at its feet", hit > 0 and still == full and (not foe.alive or foe.hull + foe.shield < full - 40.0), [hit, still, full, foe.hull + foe.shield])

func _play(m: Node) -> void: var q: RefCounted = load("res://dev/play.gd").new(); await q.run(self, m) # --test --play
## The same duel out of one's own eyes: lock on, aim the weapon, hold it against what comes.
func _inside(p: Robot, v: Robot, set_up: Callable, put: Callable, lt: Callable) -> void:
	var L := p.pilot; var d := p.duel; var pads := [Game.pad_dev, Game.pad]; Game.pad_dev = 6; Game.pad = true; Game.bind()
	var rs := func(x: float, y: float) -> void: for q: Array in [[JOY_AXIS_RIGHT_X, x], [JOY_AXIS_RIGHT_Y, y]]: var e := InputEventJoypadMotion.new(); e.device = 6; e.axis = q[0]; e.axis_value = q[1]; Input.parse_input_event(e)
	var ahead := func() -> float: return (-L.cam.global_basis.z).dot((v.chest() - L.cam.global_position).normalized())
	await set_up.call(5.0); L._lock(null); await ticks(4); var a0 := -L.cam.global_basis.z; rs.call(0.9, 0.0); await ticks(20); rs.call(0.0, 0.0); await ticks(3); ok("first person, not locked on: the right stick looks round", a0.angle_to(-L.cam.global_basis.z) > 0.15 and d.line == Duel.MID, a0.angle_to(-L.cam.global_basis.z))
	await set_up.call(5.0); await tap("lock"); ok("first person: the lock button locks on", d.foe == v, d.foe); put.call(v, Vector3(4, 0, -1.5), PI * 0.5); await ticks(50); ok("and the eyes stay on who it is", d.foe == v and ahead.call() > 0.97, ahead.call())
	var seen := [L.held._fp]
	for e: Array in [[Vector2(0.9, 0), Duel.RIGHT], [Vector2(-0.9, 0), Duel.LEFT], [Vector2(0, -0.9), Duel.HIGH], [Vector2(0, 0.9), Duel.LOW]]:
		rs.call(e[0].x, e[0].y); await ticks(30); ok("locked on, the right stick holds the weapon to that side, %d" % e[1], d.line == e[1] and ahead.call() > 0.97 and seen.all(func(o: Vector3) -> bool: return o.distance_to(L.held._fp) > 0.03), [d.line, ahead.call(), L.held._fp]); seen.append(L.held._fp)
	rs.call(0.9, 0.0); await ticks(4); await tap("light"); ok("and the blow comes from there", d.act == Duel.SLASH, d.act); rs.call(0.0, 0.0); await ticks(90)
	Game.data.set.melee_view = 0; await ticks(6); ok("changing the view keeps the lock", d.foe == v and L._out, d.foe); Game.data.set.melee_view = 1; await ticks(20); ok("both ways", d.foe == v and not L._out and ahead.call() > 0.97, ahead.call())
	await tap("lock"); await ticks(3); ok("the same button lets go, and nothing jumps", d.foe == null and ahead.call() > 0.95, ahead.call())
	await set_up.call(5.0); L._lock(null); lt.call(1.0); await ticks(10); a0 = -L.cam.global_basis.z; rs.call(-0.9, 0.0); await ticks(20); ok("a guard can be aimed without a lock", d.act == Duel.GUARD and d.line == Duel.LEFT and a0.angle_to(-L.cam.global_basis.z) < 0.02, [d.act, d.line, a0.angle_to(-L.cam.global_basis.z)])
	rs.call(0.0, 0.0); await ticks(60); ok("and comes back to the middle", d.line == Duel.MID and d.act == Duel.GUARD, d.line); lt.call(0.0); await ticks(10); rs.call(0.9, 0.0); await ticks(20); ok("with the guard down one looks round again", a0.angle_to(-L.cam.global_basis.z) > 0.15 and d.line == Duel.MID, d.line)
	rs.call(0.0, 0.0); await ticks(3)
	if DisplayServer.get_name() != "headless": # the same with a mouse; that takes a window which can hold on to it
		Game.pad_dev = -1; Game.pad = false; Game.bind(); var was := Input.mouse_mode; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; await ticks(3)
		var push := func(by: Vector2, k := 8) -> void: for i in k: var e := InputEventMouseMotion.new(); e.screen_relative = by; e.relative = by; Input.parse_input_event(e); await get_tree().process_frame
		var rmb := func(on: bool) -> void: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_RIGHT; e.pressed = on; Input.parse_input_event(e)
		await set_up.call(5.0); L._lock(null); await ticks(4); a0 = -L.cam.global_basis.z; await push.call(Vector2(30, 0)); await ticks(4); ok("mouse, first person, not locked on: it looks round", a0.angle_to(-L.cam.global_basis.z) > 0.15 and d.line == Duel.MID, a0.angle_to(-L.cam.global_basis.z))
		await set_up.call(5.0); await tap("lock"); await ticks(20)
		for e: Array in [[Vector2(20, 0), Duel.RIGHT], [Vector2(-20, 0), Duel.LEFT], [Vector2(0, -20), Duel.HIGH], [Vector2(0, 20), Duel.LOW]]: await push.call(e[0]); await ticks(3); ok("mouse: locked on, it holds the weapon to that side, %d" % e[1], d.foe == v and d.line == e[1] and ahead.call() > 0.97, [d.foe, d.line, ahead.call()])
		await tap("lock"); await set_up.call(5.0); L._lock(null); rmb.call(true); await ticks(10); a0 = -L.cam.global_basis.z; await push.call(Vector2(-20, 0)); await ticks(3); ok("mouse: a guard can be aimed without a lock", d.act == Duel.GUARD and d.line == Duel.LEFT and a0.angle_to(-L.cam.global_basis.z) < 0.02, [d.act, d.line, a0.angle_to(-L.cam.global_basis.z)])
		rmb.call(false); await ticks(16); rmb.call(true); await ticks(6); ok("mouse: raised again it starts in the middle", d.act == Duel.GUARD and d.line == Duel.MID, [d.act, d.line]); rmb.call(false); await ticks(10); Input.mouse_mode = was
	Game.pad_dev = pads[0]; Game.pad = pads[1]; Game.bind()

func _only_mallets(m: Node) -> void: # --test --mallets
	await _mallets(m)

## Hand to hand: one rule after the other, on a floor of its own high over the arena.
func _mallets(m: Node) -> void:
	m.start({mode = 1, bots = 3, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 2}); await ready_(m); var g: Match = m.game; var p := g.player; var v: Robot = g.robots[1]; var w: Robot = g.robots[2]; var x: Robot = g.robots[3]; var L := p.pilot; var d := p.duel; var D := Defs.DUEL; var T: Dictionary = Defs.MALLET.duel; p.traits = {}
	for r: Robot in g.robots: if r != p: r.brain = null
	g.clock = 0.01; await ticks(4); ok("a mallet round is seen from behind the robot", L.outside() and L._out and p.rig.visible and not L.held.visible and L.cam.global_position.distance_to(p.chest()) > 1.2, L.cam.global_position.distance_to(p.chest()))
	var at := g.arena.global_position + Vector3(0, 260, 0); while at.y > 20.0 and g.arena.contain(at + Vector3.UP * 14.0, Vector3.ZERO)[0] != at + Vector3.UP * 14.0: at.y -= 2.0
	var fl := StaticBody3D.new(); fl.collision_layer = 1; var bx := BoxShape3D.new(); bx.size = Vector3(90, 1, 90); var cs := CollisionShape3D.new(); cs.shape = bx; fl.add_child(cs); g.add_child(fl); fl.global_position = at - Vector3(0, 0.5, 0); await ticks(2)
	var put := func(o: Robot, q: Vector3, face: float) -> void: o.duel.reset(); o.wind = 0.0; o.fire = false; o.stun_t = 0.0; o.global_position = at + q; o.velocity = Vector3.ZERO; o.aim_basis = Basis(Vector3.UP, face); o.pitch = 0.0; o.shield = o.shield_max; o.hull = o.hull_max; o.protect_t = 0.0
	var set_up := func(gap := 2.0) -> void:
		put.call(p, Vector3.ZERO, 0.0); put.call(v, Vector3(0, 0, -gap), PI); put.call(w, Vector3(30, 0, 30), 0.0); put.call(x, Vector3(-30, 0, 30), 0.0); L.view = Basis(); L.tilt = -0.16; for o: Robot in [p, v]: o.regrow_arm(); o.regrow(); o.arm_dmg = 0.0; o.leg_dmg = 0.0
		await ticks(12)
	var left := func(o: Robot) -> float: return o.hull + o.shield
	var until := func(f: Callable, most := 120) -> int: 
		for i in most:
			if f.call(): return i
			await get_tree().physics_frame
		return -1
	await set_up.call(6.0); await tap("lock"); ok("the lock button locks on to who is in front", d.foe == v, d.foe); await ticks(40)
	var q := L.cam.unproject_position(v.chest()); var S := L.cam.get_viewport().get_visible_rect().size; ok("and keeps them in the picture", not L.cam.is_position_behind(v.chest()) and absf(q.x / S.x - 0.5) < 0.2 and absf(q.y / S.y - 0.5) < 0.3, q / S)
	put.call(v, Vector3(6, 0, 0), PI * 0.5); await ticks(45); ok("robot and camera follow the one they are locked on to", (-p.aim_basis.z).dot((v.chest() - p.chest()).normalized()) > 0.95 and (-L.view.z).dot(Vector3.RIGHT) > 0.95, [p.aim_basis.z, L.view.z])
	put.call(w, Vector3(6, 0, 3), PI * 0.5); await ticks(4); L._switch(1.0); ok("to the right there is the next one", d.foe == w, d.foe); L._switch(-1.0); ok("and to the left the one before", d.foe == v); await tap("lock"); ok("the same button lets go", d.foe == null)
	# blows
	await set_up.call(); await tap("light"); ok("a light blow starts", d.act == Duel.SLASH, d.act); await until.call(func() -> bool: return d._hit); await ticks(2); var full: float = v.hull_max + v.shield_max; ok("and lands for what it says", absf(full - left.call(v) - float(T.light[0].dmg)) < 1.0 and v.duel.act == Duel.FLINCH, [full - left.call(v), v.duel.act]); ok("the first one hit is locked on to", d.foe == v)
	await set_up.call(); var acts := []; for i in 90: Input.action_press("light") if i % 6 == 0 else Input.action_release("light"); await get_tree().process_frame; await get_tree().physics_frame; if d.striking() and (acts.is_empty() or acts[-1] != d.act): acts.append(d.act)
	Input.action_release("light"); ok("three light blows make a combination", acts.slice(0, 3) == [Duel.SLASH, Duel.BACKSLASH, Duel.SMASH], acts)
	await set_up.call(); Input.action_press("fire"); await ticks(60); ok("holding fire winds up", d.act == Duel.WIND and p.wind >= 1.0, p.wind); Input.action_release("fire"); await ticks(3); ok("letting go lets it fly", d.act == Duel.HEAVY, d.act); await until.call(func() -> bool: return d._hit); await ticks(2); ok("a full heavy blow is worth four light ones", full - left.call(v) > 130.0 and v.velocity.length() > 8.0, [full - left.call(v), v.velocity.length()])
	await set_up.call(); await tap("fire", 4); await ticks(2); ok("a tap of the same button is a light blow", d.act == Duel.SLASH, d.act)
	await set_up.call(); put.call(v, Vector3(0, 0, -2), 0.0); await ticks(1); await tap("light"); await until.call(func() -> bool: return d._hit); await ticks(2); ok("from behind it hurts more", full - left.call(v) > float(T.light[0].dmg) * 1.6, full - left.call(v))
	# guard
	await set_up.call(); v.duel.guard = true; await ticks(30); await tap("light"); await until.call(func() -> bool: return d._hit); await ticks(2); ok("a guard lets next to nothing through, and costs servo power", full - left.call(v) < 8.0 and v.duel.servo < v.duel.most() - 5.0, [full - left.call(v), v.duel.servo]); ok("a light blow bounces off it", d.act == Duel.CLASH, d.act)
	await set_up.call(); v.duel.guard = true; await ticks(30); v.duel.servo = 5.0; await tap("light"); await until.call(func() -> bool: return d._hit); await ticks(2); ok("without servo power the guard breaks", v.duel.open(), v.duel.act); v.duel.guard = false
	await set_up.call(); v.duel.guard = true; put.call(v, Vector3(0, 0, -2), 0.0); v.duel.guard = true; await ticks(20); await tap("light"); await until.call(func() -> bool: return d._hit); await ticks(2); ok("a guard covers the front only", full - left.call(v) > 30.0, full - left.call(v)); v.duel.guard = false
	# parry
	var pads := [Game.pad_dev, Game.pad]; Game.pad_dev = 6; Game.pad = true; Game.bind(); await set_up.call(); v.duel.light = true; await until.call(func() -> bool: return v.duel.striking()); await until.call(func() -> bool: return v.duel.due() < 0.13); lt(1.0); await ticks(9); lt(0.0); await ticks(2); ok("a guard raised just before the blow parries it", v.duel.open() and left.call(p) >= p.hull_max + p.shield_max - 0.1 and L.word == "PARRIED", [v.duel.act, left.call(p), L.word])
	await set_up.call(); v.duel.light = true; await until.call(func() -> bool: return v.duel.striking()); await until.call(func() -> bool: return v.duel.due() < 0.13); lt(1.0); await ticks(4); lt(0.0); await ticks(8); ok("a short tap on the guard parries as well", v.duel.open() and left.call(p) >= p.hull_max + p.shield_max - 0.1, [v.duel.act, left.call(p)])
	await tap("light"); ok("who was parried can be finished", d.act == Duel.RIPOSTE, d.act); await until.call(func() -> bool: return d._hit); await ticks(2); ok("and flies", full - left.call(v) > 120.0 and v.velocity.length() > 10.0, [full - left.call(v), v.velocity.length()])
	await set_up.call(); v.duel.light = true; await until.call(func() -> bool: return v.duel.striking()); lt(1.0); await until.call(func() -> bool: return v.duel._hit); await ticks(3); ok("raised too early it is only a guard", not v.duel.open() and d.act in [Duel.BLOCK, Duel.GUARD], [v.duel.act, d.act])
	await set_up.call(); v.duel.light = true; await until.call(func() -> bool: return v.duel.striking()); for i in 60: lt(1.0 if i % 6 < 3 else 0.0); await get_tree().process_frame; await get_tree().physics_frame; if v.duel._hit: break
	lt(0.0); await ticks(3); ok("hammering the button does not parry", not v.duel.open(), v.duel.act)
	var key := func(on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = KEY_J; e.keycode = KEY_J; e.pressed = on; Input.parse_input_event(e)
	var stick_ := func(x_: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 6; e.axis = JOY_AXIS_LEFT_Y; e.axis_value = x_; Input.parse_input_event(e)
	var up := func() -> bool: return d.guard or d.act == Duel.GUARD
	await set_up.call(); put.call(v, Vector3(20, 0, 20), 0.0); await ticks(20); lt(1.0); await ticks(8); ok("the trigger raises the guard", d.guard and d.act == Duel.GUARD, [d.guard, d.act]); lt(0.55); var n: int = await until.call(func() -> bool: return not up.call(), 30); ok("half let go is let go", n >= 0 and n <= 8, n); lt(0.95); await ticks(6); ok("and pulled again it is up again", up.call(), d.act); lt(0.0); await ticks(8); ok("and down", not up.call(), d.act)
	var stuck := []
	for i in 6: # the keyboard and the controller take turns while the trigger is held, and it comes up at another moment every time
		Game._switched = -1000; lt(1.0); await ticks(5); if i % 2: key.call(true); await ticks(1 + i)
		if i % 3 == 1: stick_.call(-0.8); await ticks(2)
		lt(0.0); key.call(false); stick_.call(0.0); await ticks(8); if up.call(): stuck.append(i)
	ok("the guard never stays up behind the finger, whatever takes turns", stuck.is_empty(), stuck)
	for b: bool in [true, false]: var e := InputEventJoypadButton.new(); e.device = 6; e.button_index = JOY_BUTTON_LEFT_SHOULDER; e.pressed = b; Input.parse_input_event(e); await ticks(5); ok("the left bumper is for the dash: no guard%s" % ("" if b else ", nor when it is let go"), not up.call(), d.act); await ticks(20)
	Game.pad_dev = pads[0]; Game.pad = pads[1]; Game.bind()
	# dodge
	await set_up.call(); v.duel.light = true; await until.call(func() -> bool: return v.duel.striking()); await until.call(func() -> bool: return v.duel.due() < 0.12); await tap("dodge"); await until.call(func() -> bool: return v.duel._hit); await ticks(3); ok("a dodge goes through the blow", left.call(p) >= p.hull_max + p.shield_max - 0.1 and d.act == Duel.DODGE, [left.call(p), d.act])
	await set_up.call(); Input.action_press("right"); await ticks(2); await tap("dodge"); await ticks(36); Input.action_release("right"); ok("and four metres to the side, on the ground", p.global_position.x - at.x > 2.5 and absf(p.global_position.y - at.y) < 0.4, p.global_position - at)
	await set_up.call(); d.servo = 0.0; d._rest = 1.0; await tap("dodge"); ok("not without servo power", d.act == Duel.IDLE, d.act); await tap("light"); ok("nor a blow", d.act == Duel.IDLE, d.act); await ticks(130); ok("which comes back", d.servo > 40.0, d.servo)
	Game.data.set.melee_view = 1; await ticks(4); await _inside(p, v, set_up, put, lt); Game.data.set.melee_view = 0; await ticks(4)
	# the ones that are left
	await set_up.call(); put.call(w, Vector3(5, 0, -5), PI); await ticks(2); L._lock(v); v.shield = 0.0; v.hull = 1.0; v.hurt(50.0, p, "mallet", "core", Vector3.FORWARD); await ticks(12); ok("when one falls the lock goes on to the next", d.foe == w, d.foe)
	var sounded := [L._told.size()]; await set_up.call(); put.call(w, Vector3(0, 0, -2), PI); w.duel.light = true; await until.call(func() -> bool: return w.duel._hit); ok("a blow on its way glints", L._told.size() > sounded[0] or L._told.has(w), L._told)
	Game.data.set.melee_view = 1; await ticks(4); ok("or look out of its eyes", not L._out and L.held.visible and not p.rig.visible); Game.data.set.melee_view = 0; await ticks(4); ok("and back", L._out and p.rig.visible)
	for r: Robot in [p]: r.shield = 0.0; r.hull = 1.0; r.hurt(90.0, w, "mallet", "core", Vector3.FORWARD); await ticks(4)
	ok("the lock ends with the robot", d.foe == null and not L._out); fl.queue_free(); m.to_menu(); await ticks(3)

func _only_energy(m: Node) -> void: # --test --energy
	m.start({mode = 1, bots = 3, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 1}); await ready_(m); var g: Match = m.game; for r: Robot in g.robots: if r != g.player: r.brain = null
	g.clock = 0.01; await ticks(4); var p := g.player; var v: Robot = g.robots[1]; var w: Robot = g.robots[2]; var pad: Dictionary = g.arena.spawns[0]
	await _energy(g, func(gap: float) -> void:
		for o: Robot in [p, v, w]: o.spawn(pad); o.aim_basis = Basis(); o.up = Vector3.UP; o.protect_t = 0.0; o.set_physics_process(false)
		p.global_position = pad.pos + Vector3.UP * 60.0; v.global_position = p.global_position + Vector3(0, 0, -gap); w.global_position = v.global_position + Vector3(2, 0, 0); for o: Robot in [p, v, w]: o.global_basis = Basis(); o.force_update_transform()
		p.ads = true)

## The energy weapons, one rule after the other, with three robots hung in the air.
func _energy(g: Match, set_up: Callable) -> void:
	var p := g.player; var v: Robot = g.robots[1]; var w: Robot = g.robots[2]; var e := p.energy; var D: Dictionary = Defs.WEAPONS
	var arm := func(id: String, gap: float) -> void:
		set_up.call(gap); p.slots.main = {id = id, mag = int(D[id].mag), res = 0}; p.cur = "main"; p.swap_t = 0.0; p.wind = 0.0; p.fire = false; p._fire_was = false; p.energy = Energy.new(p); p.rig.hold(id, p.skin); p.pilot.show_gun(); p.pitch = asin((v.chest() - p.eye()).normalized().y)
	var hold := func(on: bool, k: int) -> void: for i in k: p.fire = on; p.cool = maxf(0.0, p.cool - 1.0 / 60.0); p._combat(1.0 / 60.0)
	var lost := func(o: Robot) -> float: return o.shield_max + o.hull_max - o.shield - o.hull if o.alive else 999.0
	var tough := func(o: Robot) -> void: o.shield = 0.0; o.hull = 5000.0
	# coil: charge, pierce
	arm.call("coil", 8.0); w.global_position = v.global_position + p.view_dir() * 6.0; w.force_update_transform(); await ticks(2); hold.call(true, 8); hold.call(false, 1); ok("coil: a tap barely stings, and stops at the first", lost.call(v) > 1.0 and lost.call(v) < 50.0 and lost.call(w) == 0.0, [lost.call(v), lost.call(w)])
	arm.call("coil", 8.0); w.global_position = v.global_position + p.view_dir() * 6.0; w.force_update_transform(); await ticks(2); hold.call(true, 48); ok("coil: nothing leaves before you let go", lost.call(v) == 0.0 and p.wind >= 1.0, [lost.call(v), p.wind]); hold.call(false, 1)
	ok("coil: a charged lance scraps both, one behind the other", not v.alive and not w.alive and p.slots.main.mag == 7, [lost.call(v), lost.call(w), p.slots.main.mag])
	arm.call("coil", 8.0); var wall := StaticBody3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4, 4, 0.3); var wc := CollisionShape3D.new(); wc.shape = bx; wall.add_child(wc); g.add_child(wall); wall.global_position = p.global_position + Vector3(0, 1, -5); await ticks(3); hold.call(true, 48); hold.call(false, 1); ok("coil: walls stop it", lost.call(v) == 0.0, lost.call(v))
	# pulse: jumps, eats shields, short
	arm.call("pulse", 8.0); hold.call(true, 1); ok("pulse: doesn't reach through a wall", lost.call(v) == 0.0, lost.call(v)); wall.global_position.y -= 40.0; await ticks(3)
	arm.call("pulse", 8.0); await ticks(2); hold.call(true, 1); var a1: float = lost.call(v); var a2: float = lost.call(w); ok("pulse: jumps from one to the next", a1 > 0.0 and a2 > 0.0 and a2 < a1, [a1, a2]); v.shield = 0.0; var h0 := v.hull; hold.call(true, 7); ok("pulse: takes shields off twice as fast as it takes metal", h0 - v.hull > 0.0 and a1 > (h0 - v.hull) * 2.0, [a1, h0 - v.hull])
	arm.call("pulse", 22.0); await ticks(2); hold.call(true, 12); ok("pulse: too short for this", lost.call(v) == 0.0 and p.slots.main.mag < int(D.pulse.mag), lost.call(v))
	# thermal: climbs, overheats, cools
	arm.call("thermal", 8.0); await ticks(2); tough.call(v); hold.call(true, 24); var c1 := 5000.0 - v.hull; hold.call(true, 96); var h1 := v.hull; hold.call(true, 24); var c2 := h1 - v.hull; ok("thermal: hurts more the longer it stays on you", c1 > 0.0 and c2 > c1 * 1.5, [c1, c2])
	hold.call(true, 96); var h2 := v.hull; ok("thermal: overheats", p.slots.main.get("over", false), p.wind); hold.call(true, 30); ok("thermal: and then does nothing", v.hull == h2); hold.call(false, 95); hold.call(true, 12); ok("thermal: works again once it has cooled", v.hull < h2 and h2 - v.hull < c2, [h2 - v.hull, c2])
	wall.global_position = p.global_position + Vector3(0, 1, -5); await ticks(3); g.fx._bui = 0; hold.call(true, 10); await ticks(2); ok("thermal: scorches the wall", g.fx._bui > 0, g.fx._bui); wall.queue_free()
	# chrono: spins up, three at a time, slows
	arm.call("chrono", 8.0); await ticks(2); hold.call(true, 12); ok("chrono: the drum has to spin up", p.slots.main.mag == int(D.chrono.mag), p.slots.main.mag); hold.call(true, 9); hold.call(false, 30); ok("chrono: three bolts, even if you let go", p.slots.main.mag == int(D.chrono.mag) - 3, p.slots.main.mag)
	ok("chrono: they take their time", lost.call(v) == 0.0); await ticks(24); ok("chrono: a hit hurts and slows", lost.call(v) > 20.0 and v.slow_t > 0.0 and v.slow_k < 0.7, [lost.call(v), v.slow_t]); ok("chrono: the bolts are gone", not g.get_children().any(func(q: Node) -> bool: return q is Energy.Orb and not q.is_queued_for_deletion()))
	v.set_physics_process(true); v.mv = Vector2(0, 1); v.global_position = g.arena.spawns[0].pos; v.velocity = Vector3.ZERO; v.slow(0.7, 0.5); await ticks(32); var s1 := v.velocity.length(); await ticks(45); ok("chrono: legs slow down and recover", s1 < v.velocity.length() * 0.7, [s1, v.velocity.length()]); v.mv = Vector2.ZERO
	# gravity: pulls everyone, collapse hurts only the others
	arm.call("gravity", 8.0); await ticks(2); hold.call(true, 1); ok("gravity: lobs a sphere", g.get_children().any(func(q: Node) -> bool: return q is Energy.Orb) and p.slots.main.mag == 5); await ticks(30); ok("gravity: it opens up where it hits", g.get_children().any(func(q: Node) -> bool: return q is Energy.Well)); await ticks(100)
	var pad: Vector3 = g.arena.spawns[0].pos; var mid := pad + Vector3.UP * 2.0; var ffa := g.ffa; var team := w.team; g.ffa = false; v.team = 1 - p.team; w.team = p.team; var full := {}; var i := 0
	var spots := range(16).map(func(q: int) -> Vector3: return pad + Vector3.FORWARD.rotated(Vector3.UP, q * TAU / 16.0) * 4.0 + Vector3.UP * 0.4).filter(func(q: Vector3) -> bool: return p._ray(q, q - Vector3.UP * 1.2) and not p._ray(mid, q + Vector3.UP))
	for o: Robot in [p, v, w]: o.global_position = spots[i * spots.size() / 3]; o.force_update_transform(); o.velocity = Vector3.ZERO; o.hull = o.hull_max; o.shield = o.shield_max; o.protect_t = 0.0; o.set_physics_process(true); full[o] = o.hull + o.shield; i += 1
	await ticks(20); Energy.land(g, p, "gravity", mid); await ticks(75); var near := [p, v, w].map(func(o: Robot) -> float: return o.chest().distance_to(mid)); ok("gravity: draws everybody in, the thrower too", near.max() < 3.2, near)
	await ticks(18); ok("gravity: then throws them off", [p, v, w].all(func(o: Robot) -> bool: return not o.alive or (o.chest() - mid).dot(o.velocity) > 0.0)); ok("gravity: only the other side is hurt", v.hull + v.shield < full[v] - 30.0 and p.hull + p.shield == full[p] and w.hull + w.shield == full[w], [v.hull + v.shield, p.hull + p.shield, w.hull + w.shield])
	g.ffa = ffa; w.team = team; await ticks(60); p.energy = e; p.slots.main = {id = "rifle", mag = 32, res = 128}; p.rig.hold("rifle", p.skin); p.pilot.show_gun(); p.fire = false; p.wind = 0.0; p.ads = false

## Anthrobots and Xenobots: two careers that share nothing, and two lists that match line for line.
func _two_kinds(m: Node) -> void:
	var K := Defs.KINDS.keys(); var A: Dictionary = Game.data.lines.anthro; var X: Dictionary = Game.data.lines.xeno
	for t: Dictionary in [Defs.PAINTS, Defs.SKINS]: ok("both kinds have the same goods at the same prices", t.anthro.keys() == t.xeno.keys() and t.anthro.keys().all(func(q: String) -> bool: return t.anthro[q].cost == t.xeno[q].cost and t.anthro[q].get("ach") == t.xeno[q].get("ach")))
	ok("every part has its counterpart", Defs.COATS.anthro.keys() == Defs.SETS.keys() and Defs.COATS.xeno.keys() == Defs.SETS.keys() and K.all(func(k: String) -> bool: return Defs.SLOTS.keys().all(func(s: String) -> bool: return Models.FINISH[k].keys() == Defs.SETS.keys() and Defs.PART_NOTES[k][s].keys() == Defs.SETS.keys())))
	ok("whatever a robot wears, its build is the same", K.all(func(k: String) -> bool: return Defs.SETS.keys().all(func(s: String) -> bool: var a := Models.frame(Models.whole(k)); var b := Models.frame(Models.whole(k, s)); return a.keys().all(func(e: String) -> bool: return e == "finish" or a[e] == b[e]))))
	var bad_ := []; var tall := []
	for k: String in K:
		for s: String in Defs.SETS:
			var P := Models.robot(Models.whole(k, s)); for w: String in P: if w != "glass" and (P[w].has(null) if P[w] is Array else P[w] == null): bad_.append("%s %s %s" % [k, s, w])
			for q: String in ["view_l", "view_r"]: if Models.part(k, s, q) == null: bad_.append("%s %s %s" % [k, s, q])
			for t: String in Defs.SETS: var h: float = Models.frame({kind = k, head = s, torso = t, arms = s, legs = s}).height; if h < 1.5 or h > 2.0: tall.append([k, s, t, h])
		for id: String in Defs.MAINS + Defs.SIDES:
			var key := Models.key(id, k); if Models.gun(key) == null or (k == "xeno") != key.begins_with("xeno_"): bad_.append("%s %s" % [k, id])
			for s: String in Defs.sights(id): var g := MeshInstance3D.new(); Models.fit(g, key, s); if g.get_child_count() == 0 or g.get_children().any(func(q: Node) -> bool: return q.mesh == null): bad_.append("%s %s %s" % [k, id, s]); g.free()
		for mu: String in Defs.MUNITIONS: if Models.grenade(k, mu) == null: bad_.append("%s %s" % [k, mu])
	ok("every part, gun, sight and grenade has a model", bad_.is_empty(), bad_); ok("any four parts stand between 1.5 and 2 metres", tall.is_empty(), tall)
	ok("every weapon has a model and hand positions", Models.GUNS.keys().all(func(q: String) -> bool: return Models.gun(q) != null and Holds.R.has(q) and Holds.L.has(q)))
	Game.data.kind = "anthro"; var x0 := JSON.stringify(X); A.tokens = 50; m.menu.open(Menu.CHASSIS); await ticks(2)
	var cells := func(kind: String, cap: String) -> Array: return m.menu.buttons().filter(func(b: Button) -> bool: return b is Archive.Cell and b.kind == kind and b.cap == cap)
	var buy := func(c: Archive.Cell) -> void: c.grab_focus(); await ticks(1); c.pressed.emit(); await ticks(1); c.pressed.emit(); await ticks(2)
	cells.call("anthro", "STEALTH")[0].grab_focus(); await ticks(1); cells.call("anthro", "STEALTH")[0].pressed.emit(); await ticks(1); ok("one press asks first", A.tokens == 50 and A.look.head == "base", A.tokens)
	await buy.call(cells.call("anthro", "STEALTH")[0]); ok("a stealth head costs 4 tokens and goes on", A.tokens == 46 and A.look.head == "stealth" and A.owned.has("head:stealth"), A)
	Game.add_xp(500); Game.bump("kills"); Game.check_achievements(); ok("the Xenobot gets none of it", JSON.stringify(X) == x0 and A.xp >= 500 and A.done.has("first"), X)
	m.menu.become("xeno"); await ticks(3); ok("switching over shows the other career", Game.line == X and m.menu.rig.R.kind == "xeno" and m.menu.shown.head == "base", m.menu.shown); m.menu.open(Menu.LOADOUT); await ticks(2)
	X.tokens = 1; var dots: Array = cells.call("xeno", "DOT"); await buy.call(dots[0]); ok("a sight is bought for one gun and fitted", X.tokens == 0 and Game.sight("rifle") == "dot" and Game.sight("smg") == "iron", X.loadout)
	dots = cells.call("xeno", "HOLO"); await buy.call(dots[0]); ok("and not without tokens", Game.sight("rifle") == "dot")
	var t1: int = A.tokens; await buy.call(cells.call("anthro", "HOLO")[1]); ok("the other side of the page shops with its own tokens, and nobody changes places", A.tokens == t1 - 2 and X.tokens == 0 and Game.sight("shotgun", "anthro") == "holo" and Game.sight("shotgun", "xeno") == "iron" and Game.data.kind == "xeno", [A.tokens, X.tokens])
	ok("sights change how far a gun looks in", Defs.zoom("rifle", "holo") > Defs.zoom("rifle", "dot") and Defs.zoom("rifle", "dot") > Defs.zoom("rifle", "iron") and Defs.zoom("sniper", "scope") > 3.0 and Defs.zoom("sniper", "holo") < 3.0)
	ok("the sniper has its scope or the holo and nothing else", Defs.sights("sniper") == ["scope", "holo"] and Defs.sight("sniper", "dot") == "scope" and Defs.sight("sniper", null) == "scope")
	m.menu.become("anthro"); for l: Dictionary in [A, X]: l.merge(Game.fresh("anthro" if l == A else "xeno"), true)
	# a save from before there were two kinds
	var was := Game.data.duplicate(true); Game.data.v = 6; Game.data.merge({xp = 22369, tokens = 87, traits = {speed = 2, agility = 2}, owned = {"body:loader": true, "paint:midnight": true}, done = {ace = true, sharp = true}, stats = {kills = 140}, look = {body = "infantry", head = "louver", paint = "midnight", glow = "white"}, skin = "void", loadout = {main = "lmg", side = "pistol", mun = "stun"}}, true); Game._modernise(); A = Game.data.lines.anthro
	ok("an old career moves into the Anthrobot", A.xp == 22369 and A.tokens == 88 and A.look.torso == "base" and A.look.paint == "midnight" and A.skin == "void" and A.loadout.main == "lmg" and A.traits.speed == 2 and A.owned.has("torso:proto") and A.owned.has("paint:midnight") and Game.sight("lmg") == "holo" and not Game.data.has("look"), A)
	ok("and the Xenobot starts from nothing", Game.data.lines.xeno.xp == 0 and Game.data.lines.xeno.done.is_empty(), Game.data.lines.xeno); Game.data = was; Game.line.traits.speed = 1; Game.line.tokens = 0

## Every cell of both full pages with the d-pad: the next one is really in that direction, and all of them can be got to.
func _map_of_pages(m: Node, btn: Callable, held_: Callable) -> void:
	for tab: int in [Menu.LOADOUT, Menu.CHASSIS]:
		m.menu.open(tab); await ticks(4); var A: Archive = m.menu.page; var all: Array = m.menu.buttons(); var seen := {}; var odd := []; var todo := [held_.call()]; seen[todo[0]] = true
		var name_ := func(c: Control) -> String: return "%s %s %s" % [c.get("kind"), "window" if c is Archive.Booth else str(c.get("cap")), c.position]
		while todo.size():
			var c: Control = todo.pop_back(); A._col = A._mid(c).x
			for d: Vector2i in Archive.WAYS.values():
				var to := A.beyond(c, d); if not seen.has(to): seen[to] = true; todo.append(to)
				if to == c: continue
				var g := A._mid(to) - A._mid(c); if g.x * d.x + g.y * d.y <= 0.0: odd.append([name_.call(c), d, name_.call(to)])
				if d.x and to is Archive.Cell and c is Archive.Cell and A._at(A._rows, c) >= 0 and A._at(A._rows, to) >= 0 and (c.kind == to.kind or not c.shape in [Archive.Cell.PART, Archive.Cell.COAT]) and A.beyond(to, -d) != c: odd.append(["no way back", name_.call(c), d, name_.call(to)])
		ok("page %d: every step goes where it is pushed" % tab, odd.is_empty(), odd.slice(0, 4)); ok("page %d: the d-pad gets everywhere" % tab, seen.size() == all.size(), [seen.size(), all.size()])
	m.menu.open(Menu.LOADOUT); await ticks(4); var tap := func(b: int) -> void: btn.call(b, true); await ticks(3); await frames(2); btn.call(b, false); await ticks(3); await frames(1)
	(m.menu.page.booths.anthro as Control).grab_focus(); await ticks(2); for i in 5: await tap.call(JOY_BUTTON_DPAD_RIGHT)
	ok("window, gun, the other make, iron, dot, holo", held_.call().cap == "HOLO" and held_.call().kind == "anthro", held_.call().get("cap"))
	var top_: Control = held_.call(); var trail := []; var low: Control = top_
	for i in 14: # to the first of the wide ones, and as many steps back
		await tap.call(JOY_BUTTON_DPAD_DOWN); low = held_.call(); trail.append([low.cap, low.position.y]); if low.shape == Archive.Cell.WIDE_: break
	for i in trail.size(): await tap.call(JOY_BUTTON_DPAD_UP)
	ok("down to the grenades and back up in the same column", low.shape == Archive.Cell.WIDE_ and held_.call() == top_, [low.cap, held_.call().cap, held_.call().position, trail])

## --feel: guns, legs and fists work together: an early pull still counts, a reload gives way, and a gun breaks the shield for the fist.
func _feel(m: Node) -> void:
	Game.line.traits = Defs.levels(1); m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 6, mallet = 0}); await ready_(m); var g: Match = m.game; var p := g.player; var v: Robot = g.robots[1]; v.brain = null; if g.state != "live": g.begin_play()
	var give := func(id: String, mag: int) -> void: var sl := "side" if id in Defs.SIDES else "main"; p.slots[sl] = {id = id, mag = mag, res = 60, make = "anthro", sight = "iron"}; p.cur = sl; p.arm(); p.reload_t = 0.0; p.cool = 0.0; p.swap_t = 0.0; p.fire = false; p._fire_was = false; p._want = 0.0; p.bloom = 0.0
	var step := func(k: int, on: bool) -> void: for i in k: p.cool = maxf(0.0, p.cool - 1.0 / 60.0); p.fire = on; p.ads = true; p._combat(1.0 / 60.0)
	p.set_physics_process(false); v.set_physics_process(false)
	give.call("magnum", 6); step.call(1, true); step.call(19, false); step.call(1, true); step.call(10, false); ok("a pull a moment too early still fires", p.slots.side.mag == 4, p.slots.side.mag)
	give.call("magnum", 6); step.call(1, true); step.call(4, false); step.call(1, true); step.call(40, false); ok("one far too early does not", p.slots.side.mag == 5, p.slots.side.mag)
	give.call("rifle", 12); p.reload(); step.call(6, false); step.call(2, true); ok("shooting breaks off a reload while there are rounds left", p.slots.main.mag < 12 and p.reload_t <= 0.0, [p.slots.main.mag, p.reload_t])
	give.call("rifle", 0); p.reload(); step.call(6, false); step.call(2, true); ok("an empty gun finishes its reload first", p.reload_t > 0.0, p.reload_t)
	var stand := func(d: float, side := 0.0) -> void: p.pitch = 0.0; v.alive = true; v.shield = v.shield_max; v.hull = v.tough(); v.protect_t = 0.0; v.leg_dmg = 0.0; v.global_position = p.global_position + p.view_dir() * d + p.aim_basis.x * side + p.up * 0.6; v.velocity = Vector3.ZERO; v.force_update_transform()
	p.global_position += p.up * 40.0; p.force_update_transform(); p.traits = Defs.levels(1); v.traits = Defs.levels(5)
	give.call("sniper", 5); p.ads = true; var clear := func(d: float) -> bool: return p._ray(p.eye(), p.eye() + p.view_dir() * d).is_empty()
	for i in 12: if not clear.call(30.0): p.aim_basis = p.aim_basis.rotated(p.up, 0.5)
	stand.call(20.0); await ticks(2); step.call(1, true); var one := v.alive; step.call(80, false); step.call(1, true); ok("sniper: two anywhere scrap a robot with every upgrade", one and not v.alive, [one, v.alive, v.shield, v.hull])
	ok("and so do two in an arm or a leg", 2.0 * 0.85 * float(Defs.WEAPONS.sniper.dmg) >= v.shield_max + v.tough(), v.tough())
	v.spawn({pos = p.global_position + p.view_dir() * 20.0, up = p.up}); stand.call(20.0, 0.47); give.call("sniper", 5); p.ads = true; await ticks(2); step.call(1, true); var near := v.shield < v.shield_max; stand.call(20.0, 0.80); step.call(80, false); await ticks(2); step.call(1, true); ok("sniper: shaving the paint off is a hit, a hand's breadth further is not", near and v.shield == v.shield_max, [near, v.shield])
	stand.call(3.0); await ticks(2); ok("no call to finish somebody who still has a shield", p.punchable(true) == null and p.punchable() == v); v.shield = 0.0; ok("but once it is gone there is", p.punchable(true) == v); v.set_physics_process(true); p._strike(v); ok("and a punch does it, whatever the hull is made of", not v.alive, v.hull)
	if _dir != "": # what it looks like: the call to finish it, through the scope, and running while it reloads
		for how: String in ["finish", "scope", "run"]:
			p.spawn(g.arena.spawns[3]); p.set_physics_process(true); await ticks(30)
			for i in 24: var o := p.eye() + p.view_dir() * 4.0; var h := p._ray(o, o - p.up * 3.0); if h.is_empty() or absf(h.position.y - p.global_position.y) > 0.3 or not p._ray(p.eye() - p.up * 0.6, o - p.up * 0.6).is_empty(): p.aim_basis = p.aim_basis.rotated(p.up, 0.26)
			v.spawn({pos = p.global_position + p.view_dir() * (4.0 if how == "finish" else 34.0) + p.up * 0.3, up = p.up}); v.set_physics_process(true); await ticks(20); v.protect_t = 0.0; v.shield = 0.0; v.hurt_t = 0.0
			give.call("sniper" if how == "scope" else "rifle", 5); if how == "scope": p.slots.main.sight = "scope"; p.arm(); p.pilot.show_gun(); p.pilot._zoom = true
			if how == "run": p.reload(); Input.action_press("fwd"); await ticks(3)
			await ticks(24); await _pic("feel_" + how); Input.action_release("fwd"); p.pilot._zoom = false
	give.call("lmg", 80); p.set_physics_process(true); m.to_menu(); await ticks(3)

## Every flight of stairs of the arenas with storeys, up in three lanes and down again, without a jump.
func _stairs(m: Node) -> void:
	var maps: Array = range(10, 14); for a: String in OS.get_cmdline_user_args(): if a.begins_with("--brood="): maps = range(int(a.substr(8))).map(func(_i: int) -> int: return 13)
	for map: int in maps:
		m.start({mode = 1, bots = 15, minutes = 60, rounds = 1, cap = 0, diff = 1, map = map, mallet = 0}); await ready_(m); var g: Match = m.game; if g.state != "live": g.begin_play()
		var c: City = g.arena.city; var jobs := []; var stuck := []; var rs: Array = g.robots.filter(func(r: Robot) -> bool: return r.pilot == null)
		for r: Robot in rs: r.brain = null; r.collision_layer = 0; r.collision_mask = 1
		for f: Array in c.flights:
			var side := Vector3(f[2].y, 0, f[2].x).abs()
			for lane: float in [-1.0, 0.0, 1.0]: jobs.append([f, c.pos(f[0], f[1] - f[2]) + side * lane, c.pos(f[0] + 1, f[1] + f[2] * 2) + side * lane, "up", lane])
			jobs.append([f, c.pos(f[0] + 1, f[1] + f[2] * 2), c.pos(f[0], f[1] - f[2]), "down", 0.0])
		while jobs.size():
			var now := []
			for r: Robot in rs:
				if jobs.is_empty(): break
				var j: Array = jobs.pop_back(); r.alive = true; r.spawn({pos = j[1] + Vector3.UP * 0.2, up = Vector3.UP}); r.protect_t = 999.0; r.traits = {}; var d: Vector3 = j[2] - j[1]; d.y = 0.0; r.aim_basis = Basis.looking_at(d.normalized(), Vector3.UP); now.append([r, j, d.normalized(), false, []])
			for i in 260:
				for n: Array in now: n[0].mv = Vector2.ZERO if n[3] else Vector2(0, 1)
				await get_tree().physics_frame
				for n: Array in now: var e: Vector3 = n[1][2] - n[0].global_position; if absf(e.y) < 0.5 and e.dot(n[2]) < 0.6 and n[0].on_floor: n[3] = true # on its feet: two flights once ended over the melt, and whoever fell past the place had been there too
				if i % 8 == 0: for n: Array in now: n[4].append("%s %s%s" % [n[0].global_position.snapped(Vector3.ONE * 0.1), snappedf(n[0].velocity.length(), 0.1), "" if n[0].on_floor else " air"])
			for n: Array in now: if not n[3]: print("TRACE ", n[0].kind if "kind" in n[0] else "", " boost ", n[0].boost_t, " ", n[4])
			for n: Array in now: if not n[3]: stuck.append("%s %s %s lane %d stopped at %s" % [n[1][0][0], n[1][0][1], n[1][3], n[1][4], n[0].global_position.snapped(Vector3.ONE * 0.1)])
		for f: Array in c.flights: for e: Array in [[f[0], f[1] - f[2]], [f[0] + 1, f[1] + f[2] * 2]]: if c.stands(e[0], e[1]) in [City.AIR, City.LAVA]: stuck.append("%s %s has nothing at %s" % [f[0], f[1], e])
		ok("%s: all %d flights of stairs can be walked up and down, and every one has floor at both ends" % [g.arena.cfg.id, c.flights.size()], stuck.is_empty(), "%d ways do not: %s" % [stuck.size(), stuck])

## --barrels: where on the screen every shot starts, measured from the light itself, against where the barrel of the gun in hand is.
func _only_barrels(m: Node) -> void:
	var only := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): _dir = a.substr(7)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--guns="): only = a.substr(7)
	for kind: String in ["anthro", "xeno"]:
		Game.data.kind = kind; m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 0}); await ready_(m); var g: Match = m.game; var p := g.player; var cam := p.pilot.cam; var mid := cam.get_viewport().get_visible_rect().size * 0.5
		for r: Robot in g.robots: if r != p: r.brain = null; r.global_position = Vector3(0, 300, 0); r.set_physics_process(false)
		if g.state != "live": g.begin_play()
		var own: Array = Defs.MAINS + Defs.SIDES
		for id: String in own + Defs.HEAVIES:
			if only != "" and not id in only.split(","): continue
			for how: String in ["hip", "aim", "turn", "over"]:
				p.reload_t = 0.0; p.cool = 0.0; p.wind = 0.0; p.protect_t = 9.0; p.pitch = 0.0; Game.data.set.gun_view = 1 if how == "over" else 0
				var slot := "heavy" if id in Defs.HEAVIES else ("side" if id in Defs.SIDES else "main"); p.slots[slot] = {id = id, mag = 60, res = 90, make = kind, sight = "iron"}; p.cur = slot; p.arm(); p.pilot.show_gun(); p.pilot._zoom = how == "aim"; await ticks(40)
				for q: Dictionary in g.fx._ribbons: q.t = 0.0
				var far := 0.0; var at := Vector2.ZERO; var tip := Vector2.ZERO; var seen_ := 0; Input.action_press("fire")
				for i in 90:
					if i == 60 and id == "coil": Input.action_release("fire")
					if how == "turn": p.pilot.look(0.05, 0.0)
					await get_tree().process_frame; var o := p.pilot._out; var gun: MeshInstance3D = p.rig.gun if o else p.pilot.gun; var box := gun.get_aabb(); var gk: Dictionary = Models.GUNS[p.gun_key()]
					var real := cam.unproject_position(gun.global_transform * Vector3(0.0, gk.bore, box.position.z)) - mid
					for q: Dictionary in g.fx._ribbons:
						if q.t < q.d * 0.7 or q.key == 77: continue
						var a: Vector3 = q.n.global_position; if a.distance_to(cam.global_position) > 6.0: continue
						var s := cam.unproject_position(a) - mid; seen_ += 1; if s.distance_to(real) > far: far = s.distance_to(real); at = s; tip = real
					if i == (66 if id == "coil" else 30): await _pic("%s_%s_%s" % [kind, id, how])
				Input.action_release("fire"); await ticks(6)
				print("RESULT barrel %-6s %-10s %-4s  light starts at %4d,%4d  barrel at %4d,%4d  off by %3d px (%d seen)" % [kind, id, how, at.x, at.y, tip.x, tip.y, far, seen_])

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; await get_tree().process_frame
	var m := get_parent()
	if "--mallets" in OS.get_cmdline_user_args(): await _only_mallets(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--dolls" in OS.get_cmdline_user_args(): await _only_dolls(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--menus" in OS.get_cmdline_user_args(): await _only_menus(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--dash" in OS.get_cmdline_user_args(): for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): _dir = a.substr(7)
	if "--slips" in OS.get_cmdline_user_args(): await _lull(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--isles" in OS.get_cmdline_user_args(): await _isles(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--dash" in OS.get_cmdline_user_args(): await _only_dash(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--feel" in OS.get_cmdline_user_args(): for a in OS.get_cmdline_user_args(): if a.begins_with("--pics="): _dir = a.substr(7)
	if "--probe" in OS.get_cmdline_user_args(): await load("res://dev/probe.gd").new().run(self, m); get_tree().quit(); return
	if "--flow" in OS.get_cmdline_user_args(): await load("res://dev/flow.gd").new().run(self, m); get_tree().quit(); return
	if "--lens" in OS.get_cmdline_user_args(): await load("res://dev/lens.gd").new().run(self, m); get_tree().quit(); return
	if "--play" in OS.get_cmdline_user_args(): await _play(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--planets" in OS.get_cmdline_user_args(): await _planets(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--feel" in OS.get_cmdline_user_args(): await _feel(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	if "--stairs" in OS.get_cmdline_user_args(): await _stairs(m); print("RESULT done"); get_tree().quit(); return
	if "--barrels" in OS.get_cmdline_user_args(): await _only_barrels(m); get_tree().quit(); return
	if "--energy" in OS.get_cmdline_user_args(): await _only_energy(m); print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit(); return
	# garage
	m.to_menu(); await ticks(2)
	for i in Menu.TABS.size(): m.menu.open(i); await get_tree().process_frame; ok("garage tab %s has rows" % Menu.TABS[i], m.menu.buttons().size() > 0)
	ok("both robots stand beside the page", Menu.AT.keys().all(func(k: String) -> bool: return absf(m.menu.rigs[k].position.x - Menu.AT[k]) < 0.01), Menu.AT.keys().map(func(k: String) -> Vector3: return m.menu.rigs[k].position))
	var t0: int = Game.line.tokens; m.menu.open(Menu.UPGRADES); await get_tree().process_frame
	var up_: Button = m.menu.buttons()[0]; up_.pressed.emit(); ok("the first new slot costs 3 tokens and goes into Speed", Game.line.traits.speed == 2 and Game.line.slots == 1 and Game.line.tokens == t0 - 3, Game.line)
	Game.line.tokens = 0; m.menu.open(Menu.UPGRADES); await get_tree().process_frame; m.menu.buttons()[0].pressed.emit(); ok("can't buy without tokens", Game.line.traits.speed == 2 and Game.line.tokens == 0)
	await _two_kinds(m)
	Game.save(); Game.line.tokens = 99; Game._load(); ok("profile saves and loads", Game.line.tokens == 0 and Game.line.traits.speed == 1 and Game.line.loadout.main == "rifle")
	Game.line.traits = {speed = 5, perception = 5, agility = 5, strength = 5, software = 5}
	# menus with real controller events, including the duplicates Steam's desktop layout sends
	Game.pad_dev = 6; Game.pad = true; Game.bind()
	var btn := func(b: int, down: bool): var e := InputEventJoypadButton.new(); e.device = 6; e.button_index = b; e.pressed = down; Input.parse_input_event(e)
	var keyb := func(kc: int, down: bool): var e := InputEventKey.new(); e.physical_keycode = kc; e.keycode = kc; e.pressed = down; Input.parse_input_event(e)
	var ax := func(axis: int, v: float): var e := InputEventJoypadMotion.new(); e.device = 6; e.axis = axis; e.axis_value = v; Input.parse_input_event(e)
	var where := func() -> int:
		var f: Control = m.get_viewport().gui_get_focus_owner(); return -1 if f == null else m.menu.list.get_children().filter(func(c): return c is Button).find(f)
	m.menu.open(0); await ticks(4); ok("garage starts on START MATCH", where.call() == 0, where.call())
	await get_tree().process_frame; btn.call(JOY_BUTTON_DPAD_DOWN, true); keyb.call(KEY_DOWN, true); await ticks(5); await get_tree().process_frame; await get_tree().process_frame; btn.call(JOY_BUTTON_DPAD_DOWN, false); keyb.call(KEY_DOWN, false); await ticks(3); ok("one D-pad press moves one row, duplicate arrow key ignored", where.call() == 1, where.call())
	# a key and a stick push in one frame once sent each other round for ever: the game froze with the music playing
	for first: bool in [true, false]:
		Game.pad = first; Game.bind(); Game._switched = -1000 # whoever comes first switches, the other one waits
		if first: keyb.call(KEY_F6, true); ax.call(JOY_AXIS_RIGHT_X, 0.9)
		else: ax.call(JOY_AXIS_RIGHT_X, 0.9); keyb.call(KEY_F6, true)
		await ticks(3); ok("key and stick in the same frame don't hang (%s first)" % ("key" if first else "stick"), Game.pad != first, Game.pad); keyb.call(KEY_F6, false); ax.call(JOY_AXIS_RIGHT_X, 0.0); await ticks(2)
	Game.pad = true; Game.bind(); Game._switched = -1000
	var md: int = Game.data.rules.mode
	for v: float in [0.3, 0.6, 0.7, 0.8, 0.9, 1.0, 0.98, 1.0, 0.97]: ax.call(0, v); await ticks(1)
	ax.call(0, 0.0); await ticks(3); ok("one stick push changes a value once", Game.data.rules.mode == 1 - md)
	ax.call(1, 1.0); await ticks(6); var w0: int = where.call(); await ticks(50); var w1: int = where.call(); ax.call(1, 0.0); await ticks(3); ok("held stick steps once, then repeats steadily", w0 == 2 and w1 >= 4 and w1 <= 7, [w0, w1])
	await ticks(12); await hush(); var s0: int = Sfx._i2; btn.call(JOY_BUTTON_DPAD_DOWN, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_DPAD_DOWN, false); await ticks(4); await frames(1); ok("a move down the list makes one sound", posmod(Sfx._i2 - s0, Sfx._p2.size()) == 1, Sfx._i2 - s0); await ticks(12); await hush(); s0 = Sfx._i2
	btn.call(JOY_BUTTON_RIGHT_SHOULDER, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_RIGHT_SHOULDER, false); await ticks(4); await frames(1); ok("RB opens the next page once", m.menu.tab == 1, m.menu.tab)
	ok("a new page makes one sound, not two", posmod(Sfx._i2 - s0, Sfx._p2.size()) == 1, Sfx._i2 - s0); ok("every menu sound is there", ["ui", "ui_ok", "ui_back", "buy", "deny"].all(func(n: String) -> bool: return Sfx.bank.has(n)))
	btn.call(JOY_BUTTON_DPAD_DOWN, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_DPAD_DOWN, false); await ticks(2); await frames(1); btn.call(JOY_BUTTON_A, true); keyb.call(KEY_ENTER, true); await ticks(2); btn.call(JOY_BUTTON_A, false); keyb.call(KEY_ENTER, false); await ticks(4)
	ok("A equips the selected weapon", Game.line.loadout.main == "shotgun", Game.line.loadout.main)
	var held_ := func() -> Control: return m.get_viewport().gui_get_focus_owner()
	ok("selection stays put after equipping", held_.call() is Archive.Cell and held_.call().cap == "SHOTGUN" and held_.call().kind == "anthro", held_.call()); Game.line.loadout.main = "rifle"
	for i in 5: btn.call(JOY_BUTTON_DPAD_RIGHT, true); await ticks(5); await frames(2); btn.call(JOY_BUTTON_DPAD_RIGHT, false); await ticks(5); await frames(1)
	ok("five steps to the right is the Xenobot's shotgun", held_.call() is Archive.Cell and held_.call().cap == "SHOTGUN" and held_.call().kind == "xeno", [held_.call().get("cap"), held_.call().get("kind")])
	await _map_of_pages(m, btn, held_)
	btn.call(JOY_BUTTON_B, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_B, false); await ticks(3); await frames(1); ok("B goes back to the first page", m.menu.tab == 0)
	# playing with friends
	var cd := Net.to_code("203.0.113.77", 51234); var back := Net.from_code(Net.pretty(cd).to_lower()); ok("a code carries an address and survives lower case and dashes", cd.length() == 12 and back.get("ip") == "203.0.113.77" and back.get("port") == 51234, [cd, back])
	var caught := 0; var tried := 0
	for i in 12: for ch in "3KZ": if cd[i] != ch: tried += 1; var w := cd; w[i] = ch; caught += int(Net.from_code(w).is_empty() or Net.from_code(w).has("old"))
	ok("nearly every mistyped letter is noticed", caught >= tried - 1, [caught, tried]); ok("nonsense isn't a code", Net.from_code("hello").is_empty() and Net.from_code("").is_empty())
	var odd := Net.safe({name = "x".repeat(500), look = {kind = "../../evil", head = 7, torso = "loader", a = "red; drop"}, skin = [], loadout = "no", traits = {speed = 900, hax = 1}}); ok("a stranger's nonsense becomes a plain robot", odd.look.kind == "anthro" and odd.look.head == "base" and odd.look.torso == "base" and odd.look.a.size() == 4 and odd.skin == "factory" and odd.loadout.main == "rifle" and odd.traits.speed == 5 and not odd.traits.has("hax") and odd.name.length() == 16, odd)
	ok("a broken match setup is refused", Net.safe_pack({rules = 3}).is_empty() and Net.safe_pack({rules = {}, order = [99], roster = []}).is_empty())
	for e: Array in [[2, 0, 6, [4, 4]], [2, 0, 0, [2, 2]], [2, 1, 0, [1, 1]], [3, 1, 4, [3, 4]], [4, 0, 10, [6, 6]]]:
		var pk := Match.pack({mode = 0, bots = e[2], rounds = 3, map = 0, mallet = 0, diff = 1, pals = e[1]}, range(e[0]).map(func(i: int) -> Dictionary: var c: Dictionary = Net.card(); c.id = i + 1; return c)); var tm: Array = [0, 0]; for q: Dictionary in pk.roster: tm[q.team] += 1
		tm.sort(); ok("%d friends %s, %d bots: %s" % [e[0], ["together", "split"][e[1]], e[2], e[3]], tm == e[3] and (e[1] == 1 or pk.roster.slice(0, e[0]).all(func(q: Dictionary) -> bool: return q.team == 1)), tm)
	m.menu.open(5); await ticks(4); var rows: Array = m.menu.buttons(); var songs: Array = rows.slice(-Radio.LIST.size()); songs[0].grab_focus(); await ticks(2); btn.call(JOY_BUTTON_DPAD_LEFT, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_DPAD_LEFT, false); await ticks(3); await frames(1); var out_: Array = Game.data.set.skip.duplicate(); var picks := []; for i in 80: picks.append(Sfx.radio.pick(Radio.ARENA))
	ok("a song can be taken out of the shuffle", out_ == [Radio.LIST.keys()[0]] and not out_[0] in picks and picks.size() == 80 and songs[0].has_focus(), out_); btn.call(JOY_BUTTON_DPAD_RIGHT, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_DPAD_RIGHT, false); await ticks(3); await frames(1); ok("and put back", Game.data.set.skip.is_empty(), Game.data.set.skip); m.menu.open(0); await ticks(3)
	btn.call(JOY_BUTTON_LEFT_SHOULDER, true); await ticks(2); await frames(2); btn.call(JOY_BUTTON_LEFT_SHOULDER, false); await ticks(3); await frames(1); ok("LB from PLAY opens FRIENDS", m.menu.tab == Menu.FRIENDS, m.menu.tab)
	var typed := [""]; m.menu._type("CODE", "", true, func(t: String) -> String: typed[0] = t; return "" if t.length() == 12 else "short"); await ticks(4)
	var press := func(b: int) -> void: btn.call(b, true); await ticks(3); await frames(2); btn.call(b, false); await ticks(3); await frames(1)
	await press.call(JOY_BUTTON_A); await press.call(JOY_BUTTON_DPAD_RIGHT); await press.call(JOY_BUTTON_A); await press.call(JOY_BUTTON_DPAD_DOWN); await press.call(JOY_BUTTON_A); ok("keypad types with the controller", m.menu.keypad.text == "019", m.menu.keypad.text)
	await press.call(JOY_BUTTON_B); ok("B deletes a letter", m.menu.keypad.text == "01", m.menu.keypad.text)
	m.menu.keypad.text = "01234567890"; await press.call(JOY_BUTTON_A); await press.call(JOY_BUTTON_A); await ticks(4); ok("twelve letters jump to Done, and A finishes", typed[0].length() == 12 and not is_instance_valid(m.menu.keypad), typed); ok("and the page is back", m.menu.scroll.visible and where.call() == 0, where.call())
	m.menu.open(0); await ticks(3)
	# match with inert bots
	m.start({mode = 1, bots = 3, minutes = 5, rounds = 1, cap = 0, diff = 1, map = 2, mallet = 1}); await ready_(m)
	var g: Match = m.game; var p := g.player
	for r: Robot in g.robots: if r != p: r.brain = null; r.set_physics_process(true)
	g.clock = 0.01; await ticks(4); ok("round goes live", g.state == "live"); g._sky = 1e9 # no crate on anybody's head in here
	for r: Robot in g.robots: r.protect_t = 0.0
	await ticks(60); ok("player lands on the ground", p.on_floor)
	ok("starts with 2 munitions, full guns", p.mun >= 2 and p.slots.main.mag == 32 and p.slots.main.res >= 160) # more if it lands on a pickup
	var stick := func(axis: int, v: float): var e := InputEventJoypadMotion.new(); e.device = 6; e.axis = axis; e.axis_value = v; Input.parse_input_event(e)
	var home := p.global_position
	for e: Array in [["stick forward", 1, -1.0, Vector3(0, 0, -1)], ["stick back", 1, 1.0, Vector3(0, 0, 1)], ["stick left", 0, -1.0, Vector3(-1, 0, 0)], ["stick right", 0, 1.0, Vector3(1, 0, 0)]]:
		p.global_position = home + p.up * 30.0; p.velocity = Vector3.ZERO; await ticks(2); stick.call(e[1], e[2]); await ticks(25); var got: Vector3 = p.aim_basis.inverse() * p.velocity; stick.call(e[1], 0.0); await ticks(3)
		ok(e[0], got.dot(e[3]) > 3.0, [got, p.mv])
	p.velocity = Vector3.ZERO; p.global_position = home + p.up * 0.1; await ticks(60); var a := p.global_position; var ky := InputEventKey.new(); ky.physical_keycode = KEY_W; ky.pressed = true; Input.parse_input_event(ky); await ticks(36); ok("W key runs", p.mv.y > 0.9 and a.distance_to(p.global_position) > 1.0, [p.mv, a.distance_to(p.global_position)]); ky = ky.duplicate(); ky.pressed = false; Input.parse_input_event(ky)
	var ab := p.aim_basis; stick.call(2, 1.0); await ticks(15); stick.call(2, 0.0); ok("right stick turns right", (ab.inverse() * -p.aim_basis.z).x > 0.2); var pp := p.pitch; stick.call(3, -1.0); await ticks(10); stick.call(3, 0.0); ok("right stick looks up", p.pitch > pp + 0.1); p.pitch = 0.0
	Game.use_pad(true); await ticks(20)
	# duplicates in play: B also sends Escape, Y also sends Space, right stick also moves the mouse
	btn.call(JOY_BUTTON_B, true); keyb.call(KEY_ESCAPE, true); await ticks(3); btn.call(JOY_BUTTON_B, false); keyb.call(KEY_ESCAPE, false); ok("B doesn't pause", not get_tree().paused); await ticks(20)
	btn.call(JOY_BUTTON_B, true); await ticks(2); ok("B is melee", p.swing_t > 0.0); btn.call(JOY_BUTTON_B, false); await ticks(60)
	btn.call(JOY_BUTTON_Y, true); keyb.call(KEY_SPACE, true); await ticks(4); btn.call(JOY_BUTTON_Y, false); keyb.call(KEY_SPACE, false); ok("Y swaps without jumping", p.cur == "side" and p.on_floor, [p.cur, p.on_floor]); await ticks(30); p.swap("main"); await ticks(30)
	var turn := func(amount: float, mouse: bool, k: int) -> float:
		p.pilot._turn = Vector2.ZERO; p.pilot._edge = 0.0; var sum := 0.0; stick.call(2, amount)
		for i in k:
			var before := p.aim_basis
			if mouse and i > 1: var e := InputEventMouseMotion.new(); e.screen_relative = Vector2(20, 0); e.relative = Vector2(20, 0); Input.parse_input_event(e)
			await get_tree().physics_frame; sum += before.z.signed_angle_to(p.aim_basis.z, -p.up)
		stick.call(2, 0.0); await ticks(20); return rad_to_deg(sum)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var plain: float = await turn.call(1.0, false, 60); var dup: float = await turn.call(1.0, true, 60); ok("right stick isn't doubled by mouse echo", absf(dup - plain) < plain * 0.12, [plain, dup])
	var half: float = await turn.call(0.5, false, 60); ok("full stick turns 170 to 235 degrees in a second", plain > 170.0 and plain < 235.0, plain); ok("half stick is fine control", half > 20.0 and half < 60.0, half)
	stick.call(2, 0.9); stick.call(3, -0.12); var lp := p.pitch; await ticks(25); stick.call(2, 0.0); stick.call(3, 0.0); ok("a sideways sweep stays level", absf(p.pitch - lp) < deg_to_rad(2.5), rad_to_deg(p.pitch - lp)); p.pitch = 0.0; await ticks(10); print("RESULT note stick full ", plain, " half ", half, " deg/s")
	# weight; from open, level ground so that a building in the way can't decide the result
	var clear := func() -> void:
		while not p.alive: await get_tree().physics_frame # it may have walked into the river on the way
		p.boost_t = 0.0; p.jump_t = 0.0; p.slow_t = 0.0; p.jump = false
		for q: Dictionary in g.pickups: if q.on and q.kind not in ["gun", "scrap", "drop"]: q.on = false; q.t = 60.0; q.node.visible = false # nor anything to pick up on the way
		var best := {}; var bs := 1e9
		for sp: Dictionary in g.arena.spawns:
			for d in 16:
				var b := Arena.frame(Vector3.ZERO, sp.up, d * TAU / 16.0).basis.orthonormalized(); var f := -b.z; var rough := 0.0; var y0 := INF; var bad := false
				for h: float in [0.6, 1.5]: bad = bad or not p._ray(sp.pos + sp.up * h, sp.pos + sp.up * h + f * 34.0).is_empty()
				if bad: continue
				for k in 17:
					var o: Vector3 = sp.pos + f * k * 2.0; var hit := p._ray(o + sp.up * 3.0, o - sp.up * 6.0)
					if hit.is_empty(): bad = true; break
					var y: float = hit.position.dot(sp.up); if y0 < INF: rough = maxf(rough, absf(y - y0)); 
					y0 = y
				if not bad and rough < bs: bs = rough; best = {pos = sp.pos, b = b}
		ok("found open ground", not best.is_empty())
		var far: Array = g.arena.spawns.duplicate(); far.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.pos.distance_squared_to(best.pos) > y.pos.distance_squared_to(best.pos)) # and none of the others stands in the way
		for o: Robot in g.robots: if o != p and o.global_position.distance_to(best.pos) < 45.0: o.velocity = Vector3.ZERO; o.global_position = far[o.idx].pos + far[o.idx].up * 0.1
		p.velocity = Vector3.ZERO; p.aim_basis = best.b; p.global_position = best.pos; p.pitch = 0.0; await ticks(30)
	await clear.call()
	ok("shield 100 over hull 70", p.shield_max == 100.0 and p.hull_max == 82.0, p.hull_max) # strength 5 in this test
	var tr0: Dictionary = p.traits; p.traits = {}; var foot := p.global_position; var top := 0.0; p.jump = true
	for i in 90: await get_tree().physics_frame; top = maxf(top, (p.global_position - foot).dot(p.up))
	if top > 1.95: print("RESULT note: a jump of %.2f m from %s, something lent a hand, once more" % [top, foot]); p.velocity = Vector3.ZERO; p.global_position = foot + p.up * 0.05; await ticks(60); await clear.call(); foot = p.global_position; top = 0.0; p.jump = true; for i in 90: await get_tree().physics_frame; top = maxf(top, (p.global_position - foot).dot(p.up))
	ok("jump is about 1.85 m", top > 1.6 and top < 1.95, top)
	stick.call(1, -1.0); await ticks(5); var early := p.velocity.length(); await ticks(30); var full := p.velocity.length(); ok("picks up speed fast, not instantly", early > 1.2 and early < full * 0.6 and full > 6.3, [early, full]); stick.call(1, 0.0); await ticks(5); ok("stops crisply", p.velocity.length() < full * 0.7, p.velocity.length()); await ticks(20); ok("then stands still", p.velocity.length() < 0.8, p.velocity.length())
	await clear.call()
	var kerb := StaticBody3D.new(); var kc := CollisionShape3D.new(); var kb := BoxShape3D.new(); kb.size = Vector3(6, 0.4, 1.0); kc.shape = kb; kerb.add_child(kc); g.add_child(kerb); kerb.global_transform = Transform3D(p.aim_basis, p.global_position + p.up * 0.2 - p.aim_basis.z * 3.0)
	var k0 := p.global_position; stick.call(1, -1.0); await ticks(60); stick.call(1, 0.0); ok("a 40 cm kerb doesn't stop a run", k0.distance_to(p.global_position) > 5.0, k0.distance_to(p.global_position)); kerb.queue_free(); await clear.call()
	# full speed is all there is, and firing costs none of it; L3 slides at a run and kneels when standing
	stick.call(1, -1.0); await ticks(30); ax.call(5, 1.0); await ticks(8); ok("firing takes nothing off the speed", p.velocity.length() > full * 0.97 and p.slots.main.mag < 32, [p.velocity.length(), full, p.slots.main.mag]); ax.call(5, 0.0); await ticks(5)
	btn.call(JOY_BUTTON_LEFT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_LEFT_STICK, false); await ticks(2); await frames(1); ok("L3 at a run slides", p.sliding > 0.0); stick.call(1, 0.0); await ticks(60)
	await clear.call(); btn.call(JOY_BUTTON_LEFT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_LEFT_STICK, false); await ticks(12); ok("L3 standing still kneels", p.duck_k > 0.9, p.duck_k); btn.call(JOY_BUTTON_LEFT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_LEFT_STICK, false); await ticks(14); ok("and stands up again", p.duck_k < 0.1, p.duck_k); p.slots.main.mag = 32
	await clear.call(); btn.call(JOY_BUTTON_RIGHT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_RIGHT_STICK, false); await ticks(10); await frames(1); ok("R3 zooms and stays zoomed", p.ads); stick.call(1, -1.0); await ticks(25); ok("zoom keeps full run speed", p.velocity.length() > full * 0.93, [p.velocity.length(), full]); stick.call(1, 0.0)
	btn.call(JOY_BUTTON_RIGHT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_RIGHT_STICK, false); await ticks(3); await frames(1); ok("R3 again zooms out", not p.ads); p.traits = tr0
	# the lit mark is painted on the middle of the glass, so that middle has to stay on the line of fire
	await clear.call(); var gear_: Dictionary = p.slots.main.duplicate(); p.slots.main.make = "xeno"; p.slots.main.sight = "holo"; p.pilot.show_gun(); btn.call(JOY_BUTTON_RIGHT_STICK, true); await ticks(3); await frames(2); btn.call(JOY_BUTTON_RIGHT_STICK, false); await ticks(60); await frames(1); var off_ := {}
	for e: Array in [["still", 0, 0.0], ["turning", 2, 0.6], ["strafing", 0, 1.0], ["walking", 1, -1.0]]:
		await clear.call(); stick.call(e[1], e[2]); await ticks(20); var most := 0.0
		for i in 30: await get_tree().process_frame; var q: Vector3 = p.pilot.cam.to_local(p.pilot.glass.global_position); most = maxf(most, 1000.0 * Vector2(q.x, q.y).length() / -q.z)
		stick.call(e[1], 0.0); await ticks(20); off_[e[0]] = snappedf(most, 0.1)
	ok("aimed, the middle of the glass stays on the line of fire", p.pilot.through_glass() and off_.values().max() < 3.0, off_); print("RESULT note glass off the line, in thousandths: ", off_)
	btn.call(JOY_BUTTON_RIGHT_STICK, true); await ticks(3); btn.call(JOY_BUTTON_RIGHT_STICK, false); p.slots.main = gear_; p.pilot.show_gun(); await ticks(30)
	await clear.call(); var m0 := p.mun; ax.call(4, 1.0); await ticks(4); ax.call(4, 0.0); await ticks(3); ok("LT throws a munition", p.mun == m0 - 1, p.mun); p.mun = 2; await ticks(140)
	Game.data.set.layout = 1; Game.bind(); ax.call(4, 1.0); await ticks(5); ok("Classic layout: LT aims", p.ads and p.mun == 2); ax.call(4, 0.0); await ticks(4); Game.data.set.layout = 0; Game.bind()
	await ticks(20); await tap("jump"); await ticks(6); ok("jump leaves the ground", not p.on_floor); await ticks(120)
	await tap("fire", 12); ok("fire uses ammo", p.slots.main.mag < 32, p.slots.main.mag)
	await tap("reload"); await ticks(110); ok("reload refills", p.slots.main.mag == 32, p.slots.main)
	await tap("swap"); await ticks(30); ok("swap draws the sidearm", p.cur == "side"); await tap("swap"); await ticks(30)
	await tap("throw"); ok("munition thrown", p.mun == 1); await ticks(150)
	await clear.call(); var b0 := p.band; await tap("tactic"); ok("tactic spends bandwidth", p.band < b0 - 15.0, [b0, p.band]); await ticks(90)
	# placing two robots on flat open ground
	var v: Robot = g.robots[1]; var w: Robot = g.robots[2]; var pad: Dictionary = g.arena.spawns[0]
	var set_up := func(gap: float):
		p.hull = p.hull_max; p.up = Vector3.UP; p.aim_basis = Basis(); p.pitch = 0.0; p.velocity = Vector3.ZERO; p.global_position = pad.pos + Vector3.UP * 60
		v.spawn(pad); v.aim_basis = Basis(); v.global_transform = Transform3D(Basis(), p.global_position + Vector3(0, 0, -gap)); v.protect_t = 0.0; v.velocity = Vector3.ZERO
		w.spawn(pad); w.aim_basis = Basis(); w.global_transform = Transform3D(Basis(), v.global_position + Vector3(2.0, 0, 0)); w.protect_t = 0.0; w.velocity = Vector3.ZERO
		for r: Robot in [p, v, w]: r.set_physics_process(false); r.force_update_transform()
		p.bloom = 0.0; p.cool = 0.0; p.ads = true
	var aim := func(y: float): p.pitch = asin((y - Robot.EYE) / Vector2(8.0, y - Robot.EYE).length())
	for e: Array in [["head", float(v.build.chin) + 0.12], ["core", (float(v.build.belt) + float(v.build.chin)) * 0.5], ["leg", 0.45], ["limb", float(v.build.belt) - 0.14]]: # bodies come in several heights
		set_up.call(8.0); await ticks(2); aim.call(e[1]); v.shield = 0.0; v.hull = 5.0; var wh := w.hull + w.shield; p.slots.main.mag = 32; p._shoot(Defs.WEAPONS.rifle, p.slots.main); await ticks(3)
		ok("%s shot scraps" % e[0], not v.alive, v.hull); ok("credited as %s" % e[0], g.feed and g.feed[0].verb == {"head": "popped", "core": "cored", "leg": "cut down", "limb": "scrapped"}[e[0]], g.feed)
		if e[0] == "core": await ticks(14) # the reactor takes a moment
		if e[0] == "head": await ticks(4); ok("head flies off", g.fx.wrecks.loose.any(func(x): return x.has("pop") and x.v.length() > 6.0))
		ok("neighbour %s" % ("caught in core blast" if e[0] == "core" else "unhurt"), (w.hull + w.shield < wh) == (e[0] == "core"), [wh, w.hull, w.shield])
	# shield
	set_up.call(8.0); await ticks(2); v.hurt(60.0, p, "rifle", "limb", Vector3.FORWARD); ok("shield soaks damage first", v.shield == 40.0 and v.hull == v.hull_max, [v.shield, v.hull]); v.hurt(60.0, p, "rifle", "limb", Vector3.FORWARD); ok("then the hull", v.shield == 0.0 and v.hull == v.hull_max - 20.0, [v.shield, v.hull])
	v.set_physics_process(true); v.global_position = pad.pos; await ticks(180); ok("no regeneration before 4 seconds", v.shield == 0.0, [v.shield, v.hull, v.alive, v.deaths, v.hurt_t, g.feed]); await ticks(190); ok("shield is back after six", v.alive and v.shield == 100.0, [v.alive, v.shield])
	# melee: lunge closes the gap, a hit from behind is fatal
	var had_: Dictionary = p.traits; p.traits = Defs.levels(1); set_up.call(4.2); await ticks(2); p.set_physics_process(true); p.cool = 0.0; p.swing_t = 0.0; p.melee(); await ticks(16); ok("a punch with a gun in the hands doesn't reach four metres", v.shield == 100.0, v.shield); p.traits = Defs.levels(5); set_up.call(4.2); await ticks(2); v.aim_basis = Basis(Vector3.UP, PI); p.set_physics_process(true); p.cool = 0.0; p.swing_t = 0.0; p.melee(); await ticks(16); ok("with all of Speed it does", v.shield < 30.0 and v.alive, [v.shield, v.hull]); p.traits = Defs.levels(1); set_up.call(2.9); await ticks(2); v.aim_basis = Basis(Vector3.UP, PI); p.set_physics_process(true); p.cool = 0.0; p.swing_t = 0.0; p.melee(); await ticks(16); ok("and from three it always lands", v.shield < 30.0 and v.alive, [v.shield, v.hull]); p.traits = had_
	set_up.call(1.8); await ticks(2); p.swing_t = 0.0; p.melee(); await ticks(2); ok("a strike from behind is fatal", not v.alive); p.set_physics_process(true)
	# Strength: every level hits harder and throws further
	var blows := []; var had: Dictionary = p.traits; p.set_physics_process(false)
	for s in [0, 2, 5]:
		p.traits = {strength = s}; set_up.call(1.8); await ticks(2); v.aim_basis = Basis(Vector3.UP, PI); v.velocity = Vector3.ZERO; v.shield = 100.0; v.hull = 70.0; p._strike(v); blows.append([snappedf(170.0 - v.shield - v.hull, 0.1), snappedf(v.velocity.length(), 0.1)])
	p.traits = had; p.set_physics_process(true)
	ok("a stock punch takes 90", is_equal_approx(blows[0][0], 90.0), blows); ok("Strength 2 breaks a full shield with one punch", blows[1][0] > 100.0, blows); ok("Strength 5 hits harder and throws twice as far, and a fresh robot survives it", blows[2][0] >= 115.0 and blows[2][0] < 170.0 and blows[2][1] > blows[0][1] * 2.0, blows)
	# a raised panel stands as high as it says, or it fights with the wall behind it
	var pb := Parts.Builder.new(); pb.plate(0, 0, 1, 1, 0.06, 0.02, Color.WHITE, Vector2(12, 0), Transform3D.IDENTITY); var high := -9.0; for q: Vector3 in pb.v: high = maxf(high, q.z)
	ok("panels stand proud of their wall", absf(high - 0.06) < 0.0001, high)
	# aim help follows a crossing enemy only while the stick or legs are moving
	set_up.call(10.0); await ticks(8); p.pilot._find_help(); ok("aim help sees the enemy", p.pilot._help == v)
	# self-destruct
	set_up.call(5.0); await ticks(2); v.hull = 60.0; p.protect_t = 0.0; p.sd_fuse = 0.01; p.sd_used = true; p._combat(0.02); await ticks(3); ok("self-destruct takes both", not p.alive and not v.alive)
	p.set_physics_process(true); await ticks(200); ok("respawns with a fresh loadout", p.alive and p.mun >= 2 and p.slots.main.mag == 32, [p.alive, p.respawn_t, p.mun, p.slots.main.mag]); Input.action_press("selfdestruct"); await ticks(70); Input.action_release("selfdestruct"); ok("only once per round", p.sd_fuse < 0.0 and p.alive)
	await _energy(g, set_up)
	# pickups
	for k: String in ["light", "booster", "jump"]: g._take(p, k)
	ok("light-sight, booster and jump pack run", p.light_t > 0 and p.boost_t > 0 and p.jump_t > 0); w.alive = true; await ticks(20); ok("light-sight outlines enemies", w.rig.meshes[0].material_overlay != null)
	p.set_physics_process(true); p.velocity = Vector3.ZERO; p.global_position = pad.pos + p.up * 0.5; await ticks(50); var mg: Dictionary = g._add_pickup("minigun", p.global_position, p.up); await ticks(8); ok("a heavy waits for a button press", p.near == mg and p.cur == "main" and p.slots.main.id == "rifle", [p.near, p.alive, p.global_position.distance_to(mg.pos), mg.on, g.state, p.cur, g.pickups.has(mg), p.brain]); btn.call(JOY_BUTTON_RIGHT_SHOULDER, true); await ticks(26); await frames(2); btn.call(JOY_BUTTON_RIGHT_SHOULDER, false); await ticks(6); await frames(1)
	ok("holding RB takes it and leaves your rifle", p.slots.main.id == "minigun" and p.slots.size() == 2 and p.near.get("kind") == "gun" and p.near.gun.id == "rifle", [p.slots, p.near]); await tap("swap"); ok("both weapons stay with you", p.cur == "side" and p.slots.main.id == "minigun"); await tap("swap"); await ticks(20); await tap("interact"); ok("and you can swap back", p.slots.main.id == "rifle", p.slots)
	for i in 5: g._take(p, "munition")
	ok("munitions cap at 4", p.mun == 4); await _crates(g)
	await tap("pause"); ok("pause works", get_tree().paused); m._pause(); ok("resume works", not get_tree().paused)
	# launch pads reach their target planetoid, wall jump, wall-run is short
	m.to_menu(); await ticks(3); await _again(m)
	m.to_menu(); await ticks(3); await _lull(m)
	Engine.time_scale = 5.0; Engine.max_physics_steps_per_frame = 24
	for mp: int in [1, 5]:
		m.start({mode = 1, bots = 1, minutes = 5, rounds = 1, cap = 0, diff = 0, map = mp, mallet = 1}); await ready_(m); g = m.game; p = g.player; g.robots[1].brain = null; g.clock = 0.01; await ticks(4)
		var good := 0; var all := 0; var A := g.arena; var seen := {}
		for i in A.links.size():
			for j: int in A.links[i]:
				all += 1; p.velocity = Vector3.ZERO; p._padcool = 0.0; p.on_floor = false; p.global_position = A.links[i][j] + (A.links[i][j] - A.bodies[i].c).normalized() * 0.5
				for q in 420:
					await get_tree().physics_frame
					if q > 20 and p.on_floor: break
				if A.body_at(p.global_position) == j: good += 1
		var q := [0]
		while q.size():
			var x: int = q.pop_front()
			if not seen.has(x): seen[x] = true; q.append_array(A.links[x].keys())
		ok("%s: every launch pad lands on its neighbour" % A.cfg.id, good == all, "%d of %d" % [good, all]); ok("%s: all planetoids connected" % A.cfg.id, seen.size() == A.bodies.size()); m.to_menu(); await ticks(3)
	Engine.time_scale = 1.0
	m.start({mode = 0, bots = 7, minutes = 5, rounds = 1, cap = 0, diff = 0, map = 4, mallet = 2}); await ready_(m); g = m.game; p = g.player; for r: Robot in g.robots: if r != p: r.brain = null
	while g.state == "loading": await get_tree().process_frame
	# sound goes round corners, and only thuds through a wall
	var cam := g.get_viewport().get_camera_3d(); var far_ := g.arena.global_position + Vector3(0, 400, 0); var cam_was := cam.get_parent(); var probe := Camera3D.new(); g.add_child(probe); probe.global_position = far_; probe.make_current(); await ticks(2)
	var wall := StaticBody3D.new(); wall.collision_layer = 1; var bx := BoxShape3D.new(); bx.size = Vector3(6, 6, 0.4); var wc := CollisionShape3D.new(); wc.shape = bx; wall.add_child(wc); g.add_child(wall); wall.global_position = far_ + Vector3(0, 0, -5); await ticks(3)
	var src := far_ + Vector3(0, 0, -12); var hr: Array = Sfx.hears(src); ok("a sound behind a wall is dull and comes round the side", hr[0] == "Edge" and hr[1].distance_to(src) > 2.0, hr); ok("a sound in the open is just there", Sfx.hears(far_ + Vector3(0, 0, 9))[0] == "Effects")
	bx.size = Vector3(90, 90, 0.4); await ticks(3); ok("with no way round only the thud is left", Sfx.hears(src)[0] == "Behind", Sfx.hears(src)); wall.queue_free(); probe.queue_free(); cam.make_current(); await ticks(2)
	g.clock = 0.01; await ticks(60); ok("mallet round: mallets, no munitions, no heavies", p.cur == "mallet" and p.mun == 0 and not g.pickups.any(func(x): return x.kind in ["missile", "minigun", "munition", "ammo"]))
	ok("teams are even", g.robots.filter(func(r): return r.team == 0).size() == 4)
	for mp: int in [2, 4, 6, 7, 8]: # can robots walk or launch between spawn points on the open maps?
		var A := Arena.new(); add_child(A); A.setup(Defs.MAPS[mp - 1]); var good := 0; var all := 0
		for i in A.spawns.size():
			for j in range(0, A.spawns.size(), 7):
				all += 1; var goal := A.grid.get_closest_point(A.spawns[j].pos); var path := A.grid.get_id_path(A.grid.get_closest_point(A.spawns[i].pos), goal, true)
				if path.size() and path[-1] == goal: good += 1
		ok("%s: spawn points reach each other" % A.cfg.id, good == all, "%d of %d" % [good, all])
		var at_pad: Array = A.spawns.filter(func(s: Dictionary) -> bool: return A.pads.any(func(q: Dictionary) -> bool: return (q.pos as Vector3).distance_to(s.pos) < 2.5)); ok("%s: nobody comes in on a launch pad" % A.cfg.id, at_pad.is_empty() and A.spawns.size() >= 16, [A.spawns.size(), at_pad]); A.queue_free()
	var uneven := func(s: Dictionary) -> float: # how much the ground rises and falls within two steps; 9 where some of it is missing
		var l := []
		for o: Vector3 in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]: var at: Vector3 = s.pos + o * 2.0; var h := p._ray(at + Vector3.UP, at + Vector3.DOWN * 4.0); l.append(h.position.y if h else s.pos.y - 9.0)
		return l.max() - l.min()
	await ticks(2); p.global_position = g.arena.spawns.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if uneven.call(b) < uneven.call(a) else a).pos; p.velocity = Vector3.ZERO; await ticks(20) # level ground: looking down an icy peak it is further off than a hammer reaches, and one start in sixty was like that
	for r: Robot in g.robots: if r != p: r.global_position = p.global_position + Vector3(20.0 + r.idx * 3.0, 40.0, 0) # nobody in reach, or it hits them instead
	p.pilot.tilt = -1.25; await ticks(12); Input.action_press("fire"); await ticks(50); Input.action_release("fire"); var leap := 0.0; for i in 40: await ticks(1); leap = maxf(leap, p.velocity.dot(p.up))
	ok("bonking the ground launches you", leap > 6.0, leap)
	m.to_menu(); await ticks(3); await _mallets(m); m.to_menu(); await ticks(3); await _stairs(m); m.to_menu(); await ticks(3); await _planets(m); m.to_menu(); await ticks(3); await _feel(m); m.to_menu(); await ticks(3); await _play(m)
	print("RESULT %d checks, %d failed" % [n, bad]); get_tree().quit()
