extends Node
## Dev only: two or more copies of the game play each other without anyone at the controls. See dev/nettest.sh.
## --nettest --as=host|join|lan --n=2 --share=DIR (codes are swapped through files there) [--board=http://ip:port, else long codes both ways] --stun=ip:port,ip:port --secs=S --map= --mins= --rounds= --bots= --pals= --mode= --me=NAME [--quit=S] [--late=S: types the code in only then]
var a := {}
var t := 0.0
var log_t := 0.0
var out: FileAccess
var used := {}
var asked := false
var went := false
var was := ""
var said := ""
var shot_at := 0.0
var shots := 0
var spent := 0.0
var frames := 0
var worst := 0.0
func _snap(p: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(p)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args(): var p := s.trim_prefix("--").split("="); a[p[0]] = p[1] if p.size() > 1 else "1"
	if OS.get_name() == "Windows" and a.share.begins_with("/"): a.share = "Z:" + a.share # under Proton
	if a.has("stun"): Net.stun = Array(a.stun.split(",")).map(func(q: String) -> Array: return [q.get_slice(":", 0), int(q.get_slice(":", 1))])
	Net.meet.base = a.get("board", ""); Net.doors = a.has("doors"); Game.data.callsign = a.me; get_parent().net_ai = not a.has("idle"); out = FileAccess.open("%s/%s.log" % [a.share, a.me], FileAccess.WRITE)
	for k: String in ["map", "mode", "minutes", "rounds", "mallet", "arms", "start", "diff"]: if a.has(k): Game.data.rules[k] = float(a[k]) if k == "minutes" else int(a[k])
	for k: String in ["bots", "pals"]: if a.has(k): Game.data.net[k] = int(a[k])
	get_parent().to_menu(); get_parent().menu.open(Menu.FRIENDS)
	Net.ended.connect(func(w: String) -> void: note("ENDED " + w))
	await get_tree().create_timer(1.0).timeout
	match a.as:
		"host": Net.host()
		"join": if not a.has("board"): Net.prepare()

func note(s: String) -> void: print("RESULT %s %.1f %s" % [a.me, t, s])

func _physics_process(dt: float) -> void:
	t += dt
	if Net.status != said: said = Net.status; note("status: " + said)
	if Net.code != "" and not used.has("me"): used.me = 1; note("code ok strict=%s%s" % [Net.strict, " short" if Net.code == Net.room else ""]); var f := FileAccess.open("%s/%s.code" % [a.share, a.me], FileAccess.WRITE); f.store_string(Net.code)
	if a.as == "lan" and not asked and Net.nearby.size(): asked = true; var g: Dictionary = Net.nearby.values()[0]; note("found %s nearby" % g.name); Net.join(g.ip, g.port)
	if a.as != "lan" and not a.has("mute") and t > float(a.get("late", "0")) and (Net.conn or (a.has("board") and a.as == "join" and Net.role == "" and not used.has("host.code"))) and Engine.get_physics_frames() % 30 == 0:
		for f in DirAccess.get_files_at(a.share):
			if not f.ends_with(".code") or f == a.me + ".code" or used.has(f) or (a.as == "join" and not f.begins_with("host")) or (a.has("board") and a.as == "host"): continue
			used[f] = 1; note("typed %s: %s" % [f, Net.use_code(Net.pretty(FileAccess.get_file_as_string(a.share + "/" + f)).to_lower())])
	if a.as == "host" and not went and Net.people.size() >= int(a.get("n", "2")): went = true; note("all in, ping %d" % Net.ping(Net.peers.keys()[0])); await get_tree().create_timer(1.0).timeout; Net.begin()
	var g: Match = get_parent().game
	if g and g.state != was: was = g.state; note("state %s round %d %s" % [was, g.round_no, g.headline if was in ["over", "done"] else ""])
	if g and g.arena and g.state in ["live", "over", "done"] and t > log_t:
		log_t = t + 0.1; var row := {at = Time.get_unix_time_from_system(), st = g.state, clock = g.clock, tk = g.team_kills, items = g.pickups.filter(func(p: Dictionary) -> bool: return p.on).size(), r = g.robots.map(func(r: Robot) -> Array: var p := r.global_position; return [int(r.mine), int(r.alive), p.x, p.y, p.z, r.kills, r.deaths, ceili(r.hull), r.weapon_id() if r.slots else "", r.life, r.leg_code(), r.arm_code(), int(r.duck_k > 0.5)])}
		out.store_line(JSON.stringify(row))
	if g and g.arena and g.arena.lull and g.state == "live": # the same gravity on every Deck, and at the same time
		var L: Lull = g.arena.lull; var gone: bool = L._k < 0.5
		if used.get("plan", 0) != g.round_no: used.plan = g.round_no; note("gravity plan of round %d: %d" % [g.round_no, hash(str(L.plan))])
		if gone != used.get("gone", false): used.gone = gone; note("gravity %s at %s, clock %.2f" % ["out" if gone else "back", Vector3i(L._at), g.clock])
	if g and g.state == "over" and g.replay.on and used.get("again", 0) != g.round_no: used.again = g.round_no; var b: Dictionary = g.replay.best; note("replay of round %d: %s %s %s, worth %.1f, %d frames" % [g.round_no, b.a, b.verb, b.b, b.worth, b.kept.size()])
	if g: for q: Dictionary in g.toasts: if ("match" in q.text or "left" in q.text) and not used.has(q.text): used[q.text] = 1; note("toast: " + q.text)
	if a.has("fetch") and g and g.state == "live": # --fetch: supplies come down early, and every Deck puts its own robot next to them with nothing left to shoot
		if g.host and g._sky > 6.0 and not used.has("sky"): used.sky = 1; g._sky = 6.0
		for q: Dictionary in g.pickups:
			if q.kind != "drop": continue
			var id := "drop%d" % q.id; if not used.has(id): used[id] = 0; note("supplies %d (%s) on the way to %s" % [q.id, q.node.kind, q.pos])
			if q.node.t > Crate.DOWN + 1.0 and used[id] == 0 and g.player.alive: used[id] = 1; g.player.protect_t = 9.0; g.player.slots.main.res = 0; g.player.mun = 0; g.player.velocity = Vector3.ZERO; g.player.global_position = q.pos + q.node.global_basis.z * 1.2 + q.up * 0.2
			if used[id] == 1 and q.used.has(g.player.idx): used[id] = 2; note("supplied: %d in reserve, %d munitions, landed %s, spent %s" % [g.player.slots.main.res, g.player.mun, q.node.landed, q.node.spent])
	if a.has("dolls") and g and g.arena and g.arena.dolls and g.state == "live": # --dolls: every Deck shoots some of the robots in the works, and all must see the same ones go
		var D := g.arena.dolls; var mine: int = g.player.idx
		if Engine.get_physics_frames() % 90 == 0 and int(used.get("felled", 0)) < 8 and D.groups.size():
			var G: Dolls.Group = D.groups[(int(used.get("felled", 0)) + mine) % D.groups.size()]; var L := G.dolls.filter(func(d: Dolls.Doll) -> bool: return not d.down and is_instance_valid(d.body))
			if L.size(): var d: Dolls.Doll = L[(mine * 5 + int(used.get("felled", 0)) * 3) % L.size()]; used.felled = int(used.get("felled", 0)) + 1; D.hurt(d, 999.0, ["head", "core", "leg"][mine % 3], Vector3.FORWARD, g.player); note("shot doll %s.%d.%d down=%s" % [G.name, G.id, d.key, d.down])
		for d: Dolls.Doll in D._gone: var id := "%s.%d.%d" % [d.group.name, d.group.id, d.key]; if not used.has("d" + id): used["d" + id] = 1; note("doll gone %s" % id)
	if a.has("shots") and t > shot_at: # --shots=first,step
		if t > float(a.shots.get_slice(",", 0)): shots += 1; _snap("%s/%s_%02d.png" % [a.share, a.me, shots])
		shot_at = maxf(t + float(a.shots.get_slice(",", 1)) if shots else 0.0, float(a.shots.get_slice(",", 0)))
	if a.has("pad") and t > float(a.pad) and get_parent().menu and not is_instance_valid(get_parent().menu.keypad): a.erase("pad"); get_parent().menu._type("YOUR FRIEND'S CODE", "It's on their screen under HOST A GAME.", true, Net.use_code); get_parent().menu.keypad.text = "7KQ2M"; get_parent().menu.keypad._update()
	if t > 15.0: spent += dt; frames = Engine.get_frames_drawn() if frames == 0 else frames; worst = maxf(worst, Performance.get_monitor(Performance.TIME_PROCESS))
	if a.has("quit") and t > float(a.quit): note("pulls the plug"); OS.kill(OS.get_process_id())
	if t > float(a.get("secs", "60")) and not a.has("over"):
		a.over = "1"; set_physics_process(false)
		if spent > 1.0: note("average %.1f fps, slowest step %.1f ms" % [(Engine.get_frames_drawn() - frames) / spent, worst * 1000.0])
		if g: note("END state=%s round=%d kills=%s ping=%d fps=%d robots=%s" % [g.state, g.round_no, g.team_kills, Net.ping(1 if a.as != "host" else (Net.peers.keys()[0] if Net.peers.size() else 0)), Engine.get_frames_per_second(), g.robots.map(func(r: Robot) -> String: return "%s:%d/%d" % [r.callsign, r.kills, r.deaths])])
		else: note("END in the garage, role=%s people=%d" % [Net.role, Net.people.size()])
		out.close(); Net.close(); await get_tree().create_timer(0.3).timeout; get_tree().quit()
