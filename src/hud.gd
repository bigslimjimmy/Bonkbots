class_name Hud extends Control
## Everything the pilot sees on top of the video link: read-outs of a terminal, drawn by hand each frame in the visor's colour.
## It is drawn on glass of its own (shaders/visor.gdshader), which comes apart as the robot does.

var game: Match
var font := Style.font("-Semibold")
var bold := Style.font("-Bold")
var wide := Style.title()
var board := false
var P: Dictionary = Style.palette(Style.tint())
var INK := Color.WHITE
var DIM := Color.WHITE
var chart: ColorRect
var wear := 0.0              # how far gone the robot is, 0 to 1. Set by main.gd, like hit
var hit := 0.0
var _seen := ""
var _range := -1.0
var _age := 0.0
var _up := 0.0               # seconds since the link to this robot came up
var _log: Array = []         # what the robot has to say: [text, colour, seconds ago]
var _was := {}
const FOE := Color("ff5a4a")
const SMALL := 16
const RUBBISH := "#%&$*/<>=+?!0101░▒▓█"

func _ready() -> void:
	size = get_viewport_rect().size; get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size); mouse_filter = MOUSE_FILTER_IGNORE # its parent, the glass, has no size of its own
	chart = ColorRect.new(); chart.mouse_filter = MOUSE_FILTER_IGNORE; chart.show_behind_parent = true; chart.position = Vector2(36, 34); chart.size = Vector2(164, 164); var m := ShaderMaterial.new(); m.shader = load("res://shaders/chart.gdshader"); chart.material = m; add_child(chart)

func _process(d: float) -> void:
	_age += d; queue_redraw(); chart.visible = game != null and game.player != null and game.arena != null and game.player.alive and game.state in ["intro", "live"] and not board
	if game and game.arena and _seen != game.arena.cfg.id: _arrive()
	for e: Array in _log: e[2] += d
	_log = _log.filter(func(e: Array) -> bool: return e[2] < 4.5)
	if game and game.player: _watch(game.player, d)

func _arrive() -> void: # new world: its colour, and a survey of its ground
	var a := game.arena; _seen = a.cfg.id; _age = 0.0; P = Style.palette(Style.tint(_seen)); INK = P.ink; DIM = P.dim
	var m: ShaderMaterial = chart.material; m.set_shader_parameter("line", P.line); m.set_shader_parameter("back", Color(P.panel, 0.72)); m.set_shader_parameter("flat_", 1.0 if a.kind == "terrain" else 0.0); m.set_shader_parameter("water", float(a.cfg.get("water", -99.0)))
	if a.kind == "terrain":
		var n := 128; var im := Image.create(n, n, false, Image.FORMAT_RF); var s: float = a.cfg.size
		for y in n: for x in n: im.set_pixel(x, y, Color(a.height((x / float(n - 1) - 0.5) * s, (y / float(n - 1) - 0.5) * s), 0, 0))
		m.set_shader_parameter("land", ImageTexture.create_from_image(im))

## The robot's own log, down the left side: what it lost, what it found, what stopped working.
func say(t: String, col := Color.TRANSPARENT) -> void: _log.append([t, col if col.a > 0.0 else P.line, 0.0]); if _log.size() > 5: _log.pop_front()
func _watch(r: Robot, d: float) -> void:
	if not r.alive or game.state != "live": _was = {}; _up = 0.0; return
	_up += d; var now := {hull = r.hull, up = r.shield > 0.0, full = r.shield >= r.shield_max, jam = r.stun_t > 0.0, light = r.light_t > 0.0, boost = r.boost_t > 0.0, jump = r.jump_t > 0.0, over = r.over_t > 0.0, lost = r.lost >= 0}
	if _was.is_empty(): _log.clear(); say("LINK UP // %s" % String(Defs.KINDS[r.build.kind].name).to_upper())
	else:
		if _was.up and not now.up: say("SHIELD DOWN", P.hot)
		if now.full and not _was.full: say("SHIELD RESTORED", P.ok)
		var tenth := int(now.hull / r.hull_max * 5.0); if tenth < int(_was.hull / r.hull_max * 5.0): say("HULL BREACH // %d%%" % ceili(now.hull / r.hull_max * 100.0), P.hot if tenth < 2 else P.pop)
		if now.hull > _was.hull + 3.0: say("HULL PATCHED // %d%%" % ceili(now.hull / r.hull_max * 100.0), P.ok)
		for e: Array in [["jam", "LINK JAMMED", P.hot], ["lost", "ACTUATOR LOST", P.hot], ["light", "LIGHT-SIGHT ON", P.ok], ["boost", "BOOSTER ON", P.ok], ["jump", "JUMP PACK ON", P.ok], ["over", "OVERCLOCKED", P.ok]]: if now[e[0]] and not _was[e[0]]: say(e[1], e[2])
	_was = now

func _physics_process(_d: float) -> void: # rangefinder
	if game == null or game.player == null or not game.player.alive or game.arena == null or Engine.get_physics_frames() % 5: return
	var c := game.player.pilot.cam; var o := c.global_position; var q := PhysicsRayQueryParameters3D.create(o, o - c.global_basis.z * 600.0, 3); q.exclude = [game.player.get_rid()]; var h := c.get_world_3d().direct_space_state.intersect_ray(q); _range = o.distance_to(h.position) if h else -1.0

## Letters go wrong for a moment when the link is bad. Every glyph is as wide as every other, so nothing moves.
func _garble(s: String) -> String:
	var bad := wear * 0.10 + hit * 0.30; if bad < 0.02 or s.length() < 2: return s
	var slot := int(_age * 11.0); var k := hash(s) ^ (slot * 7919); if float(absi(k) % 1000) / 1000.0 > bad: return s
	for i in 1 + absi(k / 1000) % 3: var at := absi(hash(k + i * 31)) % s.length(); if s[at] != " ": s[at] = RUBBISH[absi(hash(k + i * 77)) % RUBBISH.length()]
	return s
func text(p: Vector2, s: String, size_ := 20, col := INK, align := 0, f: Font = null) -> float:
	f = f if f else font; if wear > 0.0 or hit > 0.0: s = _garble(s)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var at := p - Vector2(w * [0.0, 0.5, 1.0][align], 0)
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 6, Color(0.01, 0.02, 0.03, 0.72 * minf(1.0, col.a * 1.2))); draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)
	return w
func typed(s: String, t: float, speed := 46.0) -> String: var n := int(t * speed); return s if n >= s.length() else s.left(maxi(n, 0)) + "█"

func bar(p: Vector2, sz: Vector2, k: float, col: Color) -> void: draw_rect(Rect2(p, sz), Style.soft(P.panel, 1.2)); draw_rect(Rect2(p, Vector2(sz.x * clampf(k, 0, 1), sz.y)), col)

func key(k: String) -> String: return Game.label(k)

func team_col(t: int) -> Color:
	if t < 0: return INK
	return INK if game.ffa else Defs.TEAM_COL[t].lightened(0.25)

func _loading() -> String:
	if game.link == null or game.arena == null or game.arena.spawns.is_empty(): return "MOVING TO THE NEXT ARENA"
	return "WAITING FOR %s" % game.link.who_waits().to_upper() if game.host and game.link.who_waits() != "" else "WAITING FOR THE OTHERS"

func _load_page(c: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), P.dark.darkened(0.35)); Style.corners(self, Rect2(28, 28, size.x - 56, size.y - 56), Style.soft(P.line, 0.7), 26.0)
	text(c - Vector2(0, 34), "BONK BOTS", 74, INK, 1, wide); text(c + Vector2(0, 22), "> " + _loading(), 22, P.line, 1, bold); for i in 24: draw_rect(Rect2(c + Vector2(i * 14 - 168, 50), Vector2(11, 7)), Style.soft(P.line, 0.25 + 0.75 * maxf(0.0, 1.0 - absf(fposmod(_age * 26.0, 34.0) - i - 5.0) / 5.0)))

func _draw() -> void:
	if game == null or game.player == null: return
	var W := size.x; var H := size.y; var c := size * 0.5; var r := game.player; var p := r.pilot
	if game.state == "loading":
		_load_page(c); return
	if game.state in ["over", "done"] or board: _board(c, W, H); return
	var on := r.alive and game.state in ["intro", "live"]
	if on: _tags(r, p); _cross(c, r, p) # the scope blacks out the edges, so it goes under the read-outs
	_top(W, r); _feed(W)
	if game.state == "intro": _intro(c, W); _sights(p)
	if on:
		_status(H, r); _ammo(W, H, r); _radar(chart.position + chart.size * 0.5, r)
		for h: Dictionary in p.hurts:
			var l: Vector3 = r.aim_basis.inverse() * -h.dir; var a := atan2(l.x, -l.z) - PI / 2
			draw_arc(c, 150, a - 0.28, a + 0.28, 14, Color(1, 0.30, 0.2, minf(1.0, h.t)), 8, true); draw_arc(c, 162, a - 0.20, a + 0.20, 12, Color(1, 0.30, 0.2, minf(1.0, h.t) * 0.5), 2, true)
		if r.sd_hold > 0.0 or r.sd_fuse > 0.0: text(c + Vector2(0, 140), "SELF-DESTRUCT", 32, P.hot, 1, wide); bar(c + Vector2(-130, 153), Vector2(260, 9), r.sd_hold / 0.7 if r.sd_fuse < 0.0 else 1.0, P.hot)
		if r.stun_t > 0.0: text(c + Vector2(0, -90), "[ LINK JAMMED ]", 26, Color("d8b0ff"), 1, wide)
		elif r.slow_t > 0.0: text(c + Vector2(0, -90), "[ CLOCK SLOWED ]", 22, Color("d8b0ff"), 1, wide)
	elif game.state == "live":
		var left := maxf(0.0, r.respawn_t); text(Vector2(c.x, 236), "SIGNAL LOST", 60, P.hot, 1, wide)
		if r.nemesis and r.nemesis != r: text(Vector2(c.x, 272), "> SCRAPPED BY %s" % r.nemesis.callsign.to_upper(), 24, INK, 1, bold)
		text(Vector2(c.x, H - 128), "> SHIPPING NEW ROBOT // %d" % ceili(left), 24, INK, 1, bold); Style.cells(self, Vector2(c.x - 170, H - 112), Vector2(340, 8), 1.0 - left / maxf(0.1, 3.0), P.line, 24)
	var y := H * 0.31
	for t: Dictionary in game.toasts:
		var col: Color = t.col; col.a = clampf(t.t * 3.0, 0, 1); var sub := INK; sub.a = col.a
		text(Vector2(c.x, y), t.text, 32, col, 1, bold); y -= 26 if t.sub else 0
		if t.sub: text(Vector2(c.x, y + 50), t.sub, 20, sub, 1)
		y -= 42

## Heading along the top, with pins for the heavy weapons lying about.
func _heading(v: Vector3, r: Robot) -> float:
	var up := r.up; var n := Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP; n = (n - up * n.dot(up)).normalized(); return atan2(v.dot(n.cross(up)), v.dot(n))

func _top(W: float, r: Robot) -> void:
	var x := W * 0.5; var y := 26.0; var half := 190.0; var fov := deg_to_rad(80.0); var h := _heading(-r.aim_basis.z, r); var cl := Style.soft(P.panel, 0.95); var no := Style.soft(P.panel, 0.0)
	for s: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + s * half * 0.75, y), Vector2(x + s * half, y), Vector2(x + s * half, y + 32), Vector2(x + s * half * 0.75, y + 32), Vector2(x, y + 32)]), PackedColorArray([cl, cl, no, no, cl, cl]))
	for k in 72:
		var d := wrapf(deg_to_rad(k * 5.0) - h, -PI, PI); if absf(d) > fov * 0.5: continue
		var X := x + d / (fov * 0.5) * half; var a := 1.0 - pow(absf(d) / (fov * 0.5), 3.0)
		if k % 9 == 0: text(Vector2(X, y + 19), ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][k / 9], 21 if k % 18 == 0 else 17, Style.soft(INK, a), 1, bold)
		elif k % 3 == 0: text(Vector2(X, y + 18), "%03d" % (k * 5), SMALL, Style.soft(DIM, a), 1)
		draw_line(Vector2(X, y + (25 if k % 3 == 0 else 28)), Vector2(X, y + 32), Style.soft(P.line, 0.8 * a), 1.0 if k % 3 else 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x, y + 34), Vector2(x - 6, y + 43), Vector2(x + 6, y + 43)]), INK)
	var near: Node3D = null; var best := 1e9 # the heavy weapons lying about are what everyone runs for
	for it: Node3D in game.get_heavies():
		var l := it.global_position - r.global_position; if l.length() < best: best = l.length(); near = it
		var d := wrapf(_heading(l, r) - h, -PI, PI); if absf(d) < fov * 0.5: _pin(Vector2(x + d / (fov * 0.5) * half, y - 8), 6.5)
	if near and game.state == "live": var s := "%dm %s" % [best, String(Defs.WEAPONS[near.get_meta("kind")].name).to_upper()]; var w := text(Vector2(x + 10, y + 61), s, 17, P.pop, 1, bold); _pin(Vector2(x - w * 0.5 - 4, y + 56), 6.5)
	# score and clock, top right. Red is a diamond and blue a block, so nobody needs the colours to tell them apart
	var t := int(ceilf(maxf(0, game.clock))) if game.state == "live" else (int(game.rules.minutes * 60) if game.state == "intro" else 0); var X := W - 32.0; var mid := X - 122.0; Style.frame(self, Rect2(X - 244, 26, 244, 54), P)
	var last := t <= 10 and game.state == "live"; text(Vector2(mid, 62), "%d:%02d" % [t / 60, t % 60], 34, P.hot if last else INK, 1, bold)
	if game.ffa:
		var l := game.ranking(); var lead: Robot = l[0]
		if lead == r and l.size() > 1: lead = l[1]
		for e: Array in [[-82.0, r, INK, "YOU"], [82.0, lead, P.pop, lead.callsign.to_upper().left(6)]]: text(Vector2(mid + e[0], 56), "%02d" % e[1].kills, 27, e[2], 1, bold); text(Vector2(mid + e[0], 73), e[3], 14, DIM, 1)
	else:
		for i in 2:
			var cx := mid + (-82.0 if i == 0 else 82.0); var col: Color = Defs.TEAM_COL[i].lightened(0.32); text(Vector2(cx + 9, 57), "%02d" % game.team_kills[i], 29, col, 1, bold); badge(Vector2(cx - 21, 48), i, 7.0, col); var n := int(game.rules.rounds / 2) + 1
			for k in n: draw_rect(Rect2(cx + (k - n * 0.5) * 12 + 1, 66, 10, 5), col if k < game.team_wins[i] else Style.soft(col, 0.28))
	if fmod(_age, 1.2) < 0.8: draw_circle(Vector2(X - 5, 94), 4.0, FOE)
	text(Vector2(X - 15, 99), "%s  %s  RND %d/%d" % ["LIVE" if game.link == null else "PING %d" % Net.ping(1 if not game.host else (Net.peers.keys()[0] if Net.peers.size() else 0)), _big(game.watching), game.round_no, game.rules.rounds], SMALL, DIM, 2)

## A team's sign: a diamond for red, a block for blue.
func badge(q: Vector2, team: int, k: float, col: Color) -> void:
	if team == 0: draw_colored_polygon(PackedVector2Array([q + Vector2(0, -k * 1.3), q + Vector2(k * 1.1, 0), q + Vector2(0, k * 1.3), q + Vector2(-k * 1.1, 0)]), col)
	else: draw_rect(Rect2(q - Vector2(k, k) * 0.92, Vector2(k, k) * 1.84), col)

func _pin(q: Vector2, k: float) -> void: var H := PackedVector2Array(); for i in 7: H.append(q + Vector2.from_angle(i * TAU / 6 + PI / 6) * k); if i == 6: draw_polyline(H, P.pop, 1.4, true); draw_line(q + Vector2(0, -k * 0.4), q + Vector2(0, k * 0.1), P.pop, 1.6); draw_circle(q + Vector2(0, k * 0.45), 0.9, P.pop)

func _big(n: float) -> String: return "%.1fM" % (n / 1e6) if n >= 1e6 else "%dK" % int(n / 1000)

func _feed(W: float) -> void:
	var y := 130.0
	for f: Dictionary in game.feed:
		var a := clampf(f.t, 0, 1); var x := W - 40.0; var verb := String(f.verb).to_upper(); var A := String(f.a).to_upper(); var B := String(f.b).to_upper(); var bw := Style.wide(font, verb + " " + B if f.own else A + " " + verb + " " + B, 17)
		draw_rect(Rect2(x - bw - 10, y - 17, bw + 18, 23), Style.soft(P.panel, 0.85 * a)); if f.mine: draw_rect(Rect2(x - bw - 14, y - 17, 4, 23), Style.soft(P.line, a))
		var c1 := team_col(f.at); var c2 := team_col(f.bt); c1.a = a; c2.a = a; var mid := DIM; mid.a = DIM.a * a; x -= text(Vector2(x, y), B, 17, c2, 2, bold) + 8.5; x -= text(Vector2(x, y), verb, 17, mid, 2) + 8.5; if not f.own: text(Vector2(x, y), A, 17, c1, 2, bold)
		y += 27

func _intro(c: Vector2, _W: float) -> void:
	var note: String = game.arena.cfg.note; var nm: String = game.arena.cfg.name; var hw := maxf(maxf(300.0, Style.wide(wide, nm, 58) * 0.5 + 40.0), Style.wide(font, note, 21) * 0.5 + 40.0); var R := Rect2(c.x - hw, c.y - 200, hw * 2, 158); Style.frame(self, R, P, 1.0, 22.0)
	text(Vector2(c.x - Style.wide(wide, nm, 58) * 0.5, R.position.y + 58), typed(nm, _age - 0.2, 26.0), 58, INK, 0, wide); text(Vector2(c.x - Style.wide(font, note, 21) * 0.5, R.position.y + 92), typed(note, _age - 0.7, 70.0), 21, DIM)
	var k := "MALLETS ONLY" if game.mallet else ("FREE FOR ALL" if game.ffa else "RED V BLUE"); var kw := Style.wide(bold, k, 21) + 26; draw_rect(Rect2(c.x - kw * 0.5, R.position.y + 113, kw, 28), P.hot if game.mallet else P.line); draw_string(bold, Vector2(c.x - kw * 0.5 + 13, R.position.y + 134), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, P.dark)
	text(Vector2(c.x, c.y + 140), str(ceili(game.clock)), 104, INK, 1, bold)
	if game.mallet: text(Vector2(c.x, c.y + 180), "Hold %s to wind up, let go to bonk. Bonk the ground to bounce." % key("fire"), 21, INK, 1)

## Brackets round the moons while you wait.
func _sights(p: Pilot) -> void:
	for s: Array in game.arena.sights:
		var at: Vector3 = p.cam.global_position + s[0] * 900.0; if p.cam.is_position_behind(at): continue
		var q := p.cam.unproject_position(at); var R: float = clampf(tan(s[1]) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5 * 0.8, 16.0, 120.0)
		if Rect2(0, 0, 230, 250).grow(R).has_point(q) or Rect2(size.x * 0.5 - 380, 0, 760, 120).has_point(q): continue # not over the map or the clock
		for k in 4: var d := Vector2(1 if k % 2 else -1, 1 if k < 2 else -1); draw_polyline(PackedVector2Array([q + d * R - Vector2(d.x * 13, 0), q + d * R, q + d * R - Vector2(0, d.y * 13)]), Style.soft(P.line, 0.8), 1.5, true)
		text(q + Vector2(R + 10, -R + 12), String(s[2]).to_upper(), 17, DIM)

func _tags(r: Robot, p: Pilot) -> void:
	if r.light_t > 0.0: # Light-Sight: mark enemies through walls
		for o: Robot in game.robots:
			if not o.alive or not r.enemy_of(o) or p.cam.is_position_behind(o.chest()): continue
			var s := p.cam.unproject_position(o.chest())
			if not Rect2(-50, -50, size.x + 100, size.y + 100).has_point(s): continue
			var d := o.global_position.distance_to(r.global_position); var beat := fmod(Time.get_ticks_msec() / 900.0, 1.0); var R := clampf(900.0 / maxf(d, 1.0), 13.0, 90.0)
			draw_arc(s, R, 0, TAU, 28, P.line, 2.5); draw_arc(s, R * (1.0 + beat * 0.8), 0, TAU, 28, Style.soft(P.line, 1.0 - beat), 2)
			text(s + Vector2(0, R + 20), "%dm" % d, 17, INK, 1, bold)
	if game.ffa: return
	for o: Robot in game.robots:
		if o == r or not o.alive or o.team != r.team: continue
		var at := o.global_position + o.up * 2.25
		if p.cam.is_position_behind(at): continue
		var s := p.cam.unproject_position(at)
		if not Rect2(-50, -50, size.x + 100, size.y + 100).has_point(s): continue
		badge(s + Vector2(0, -7), o.team, 6.0, team_col(o.team)); if at.distance_to(r.global_position) < 45.0: text(s + Vector2(0, -20), o.callsign.to_upper(), 17, team_col(o.team), 1, bold)

## What each gun shows from the hip. g is how far the shots can stray, in pixels: the marks open with it.
func _mark(c: Vector2, id: String, g: float, col: Color) -> void:
	var sh := Color(0, 0, 0, 0.35 * col.a); var ln := func(a: Vector2, b: Vector2, w := 1.6) -> void: draw_line(c + a, c + b, sh, w + 1.6, true); draw_line(c + a, c + b, col, w, true)
	match id:
		"shotgun": for q in 4: var a := q * PI / 2; draw_arc(c, g, a + 0.35, a + PI / 2 - 0.35, 14, sh, 3.4, true); draw_arc(c, g, a + 0.35, a + PI / 2 - 0.35, 14, col, 1.7, true)
		"sniper": ln.call(Vector2(-7, 9), Vector2.ZERO); ln.call(Vector2(7, 9), Vector2.ZERO); ln.call(Vector2(0, 14), Vector2(0, 22))
		"smg", "machpistol": for a: float in [PI * 0.5, PI * 1.17, PI * 1.83]: var d := Vector2.from_angle(a); ln.call(d * g, d * (g + 10))
		"coil", "pulse", "thermal", "chrono", "gravity": Energy.mark(self, c, id, g, col); return
		"pistol", "magnum": for s: float in [-1.0, 1.0]: ln.call(Vector2(s * g, 0), Vector2(s * (g + 9), 0)); ln.call(Vector2(0, g), Vector2(0, g + 9)) if s > 0.0 else null
		_: for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: ln.call(d * g, d * (g + 15)); ln.call(d * (g + 15) - d.orthogonal() * 3.0, d * (g + 15) + d.orthogonal() * 3.0, 1.2)
	if id != "shotgun": draw_circle(c, 2.2, sh, true, -1, true); draw_circle(c, 1.3, col, true, -1, true)

func _cross(c: Vector2, r: Robot, p: Pilot) -> void:
	var w := r.weapon(); var id := r.weapon_id()
	if r.sight() == "scope" and p._ads > 0.75: # scope: a chevron on a post, with three dots of hold-off
		var R := size.y * 0.46; var L: Color = P.line; draw_arc(c, R + 500, 0, TAU, 96, Color(0.01, 0.02, 0.02, 0.95), 1000); draw_arc(c, R, 0, TAU, 96, L, 2.5, true); draw_arc(c, R - 9, 0, TAU, 96, Style.soft(L, 0.35), 1.0, true)
		for k in 36: var d := Vector2.from_angle(k * TAU / 36); draw_line(c + d * (R - 9), c + d * (R - (26 if k % 9 == 0 else 16)), Style.soft(L, 0.7), 1.2, true)
		var red := FOE if p.on_target else INK
		for s: float in [-1.0, 1.0]: draw_line(c + Vector2(s * 15, 19), c, Color(0, 0, 0, 0.5), 5.0, true); draw_line(c + Vector2(s * 15, 19), c, red, 2.6, true); draw_line(c + Vector2(s * R * 0.42, 0), c + Vector2(s * (R - 26), 0), Style.soft(INK, 0.8), 1.2, true)
		draw_line(c + Vector2(0, 19), c + Vector2(0, R - 26), Style.soft(INK, 0.9), 1.6, true)
		for q in 3: draw_circle(c + Vector2(-24 - q * 21, 32 + q * 25), 3.0 - q * 0.4, INK, true, -1, true)
		text(c + Vector2(R * 0.42, -12), "x%.1f" % r.zoom(), 18, DIM); if _range > 0.0: text(c + Vector2(R * 0.42, 26), "%dm" % _range, 22, INK, 0, bold)
	elif id == "mallet":
		draw_arc(c, 26, 0, TAU, 32, Style.soft(P.line, 0.4), 2, true)
		if r.wind > 0.0: draw_arc(c, 26, -PI / 2, -PI / 2 + TAU * r.wind, 32, P.hot if r.wind >= 1.0 else P.pop, 6, true)
		draw_circle(c, 3, INK, true, -1, true)
	else:
		var sp: float = lerpf(w.spread, w.ads, p._ads) + r.bloom * (0.5 if r.ads else 1.0); var ret: Color = FOE if p.on_target else (P.ok if p._ads < 0.5 else INK)
		var g := 6.0 + tan(deg_to_rad(sp)) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5; var far := _range > 0.0 and game.state == "live"
		if p.through_glass(): # the glass carries its own mark; the visor only adds the distance
			text(c + Vector2(0, 46), "[%s %s]" % ["LOCK" if p.on_target else "RNG", "%dm" % _range if far else "---"], 16, Color("ffcf8a") if p.on_target else Style.soft(INK, 0.85), 1, bold)
		else:
			_mark(c, id, maxf(g, 9.0), ret); if far: text(c + Vector2(0, maxf(g, 9.0) + 36), "%dm" % _range, 16, Style.soft(INK, 0.85), 1)
		if r.reload_t > 0.0: draw_arc(c, 40, -PI / 2, -PI / 2 + TAU * (1.0 - r.reload_t / w.reload), 40, P.pop, 3, true)
	if Energy.is_one(id): Energy.hud(self, c, r, p)
	if p.marker.t > 0.0:
		var m: Color = P.hot if p.marker.dead else (P.pop if p.marker.zone == "head" else INK); var k := 22.0 if p.marker.dead else 16.0
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * 10, c + d * k, m, 4 if p.marker.dead else 3, true)

## The robot itself, drawn in line. The colour of each part says how it is doing.
func _body(o: Vector2, k: float, hull: float, kind: String, lost: int) -> void:
	var col: Color = P.line if hull > 0.6 else (P.pop if hull > 0.3 else P.hot); if hull <= 0.3 and fmod(_age, 0.5) < 0.2: col = Style.soft(col, 0.4)
	var L := Style.soft(col, 0.95); var fill := Style.soft(col, 0.22); var quad := func(a: Array, on := true) -> void: var q := PackedVector2Array(a.map(func(v): return o + v * k)); if on: draw_colored_polygon(q, fill); q.append(q[0]); draw_polyline(q, L if on else Style.soft(P.hot, 0.5), 1.4, true)
	if kind == "xeno": # from the side: it is all in the profile
		for f: float in [1.0, 0.0]: # the far leg first
			var d := Vector2(13, -2) * f; var there := lost != int(f); quad.call([Vector2(-15, -7) + d, Vector2(-5, -8) + d, Vector2(5, 8) + d, Vector2(0, 13) + d, Vector2(-11, 5) + d]); quad.call([Vector2(0, 14) + d, Vector2(5, 10) + d, Vector2(-8, 29) + d, Vector2(-13, 26) + d], there); quad.call([Vector2(-13, 28) + d, Vector2(-8, 30) + d, Vector2(-4, 50) + d, Vector2(-8, 51) + d], there); quad.call([Vector2(-9, 52) + d, Vector2(-3, 51) + d, Vector2(8, 58) + d, Vector2(-9, 58) + d], there)
		quad.call([Vector2(-16, -71), Vector2(4, -68), Vector2(19, -57), Vector2(18, -52), Vector2(5, -52), Vector2(-8, -60)]); quad.call([Vector2(4, -51), Vector2(9, -50), Vector2(4, -41), Vector2(-3, -34), Vector2(-7, -38), Vector2(0, -43)])
		quad.call([Vector2(-3, -35), Vector2(4, -26), Vector2(2, -14), Vector2(-7, -8), Vector2(-16, -11), Vector2(-17, -24), Vector2(-9, -35)]); quad.call([Vector2(0, -30), Vector2(5, -29), Vector2(9, -16), Vector2(5, -14)]); quad.call([Vector2(6, -13), Vector2(10, -16), Vector2(22, -22), Vector2(21, -17)]); return
	quad.call([Vector2(-7, -60), Vector2(7, -60), Vector2(8, -51), Vector2(5, -46), Vector2(-5, -46), Vector2(-8, -51)]); draw_line(o + Vector2(-5, -54) * k, o + Vector2(5, -54) * k, L, 2.0); draw_line(o + Vector2(-6, -60) * k, o + Vector2(-9, -71) * k, L, 1.2, true)
	quad.call([Vector2(-15, -43), Vector2(15, -43), Vector2(11, -20), Vector2(-11, -20)]); draw_circle(o + Vector2(0, -32) * k, 3.6 * k, L, false, 1.3, true); quad.call([Vector2(-5, -18), Vector2(5, -18), Vector2(4, -10), Vector2(-4, -10)]); quad.call([Vector2(-10, -8), Vector2(10, -8), Vector2(6, 0), Vector2(-6, 0)])
	for i in 2:
		var s := i * 2.0 - 1.0; var there := lost != i
		quad.call([Vector2(s * 18, -43), Vector2(s * 24, -41), Vector2(s * 23, -24), Vector2(s * 19, -24)]); quad.call([Vector2(s * 19, -22), Vector2(s * 24, -22), Vector2(s * 23, -4), Vector2(s * 20, -4)])
		quad.call([Vector2(s * 4, 2), Vector2(s * 12, 2), Vector2(s * 11, 25), Vector2(s * 6, 25)]); quad.call([Vector2(s * 6, 28), Vector2(s * 12, 28), Vector2(s * 9, 52), Vector2(s * 7, 52)], there); quad.call([Vector2(s * 5, 53), Vector2(s * 11, 53), Vector2(s * 15, 59), Vector2(s * 5, 59)], there)

func _status(H: float, r: Robot) -> void:
	var blink := fmod(_age, 0.5) < 0.28; var up := r.shield > 0.0; var filling := r.hurt_t > Defs.SHIELD_WAIT and r.shield < r.shield_max; var k := clampf(r.hull / r.hull_max, 0.0, 1.0); var hc: Color = INK if k > 0.6 else (P.pop if k > 0.3 else P.hot)
	var o := Vector2(30, H - 152); Style.frame(self, Rect2(o, Vector2(382, 122)), P); _body(o + Vector2(42, 65), 0.80, k, r.build.kind, r.lost); draw_line(o + Vector2(80, 12), o + Vector2(80, 110), Style.soft(P.line, 0.25), 1.0)
	var x := o.x + 94; var e := o.x + 368; var w := e - x; var lab := 46.0
	text(Vector2(x, o.y + 28), "HULL", 18, DIM if k > 0.3 or blink else P.hot); text(Vector2(e, o.y + 31), "%d%%" % ceili(k * 100.0), 32, hc, 2, bold); Style.cells(self, Vector2(x + lab, o.y + 13), Vector2(w - lab - 70, 18), k, hc, 16)
	var blue := Color("7fc0ff"); text(Vector2(x, o.y + 55), "SHLD", 18, DIM if up else (P.hot if blink else Style.soft(P.hot, 0.4))); Style.cells(self, Vector2(x + lab, o.y + 43), Vector2(w - lab, 12), r.shield / r.shield_max, blue.lightened(0.35) if filling else blue, 25)
	var t: Dictionary = Defs.TACTICS[r.tactic_id()]; var ok: bool = r.band >= t.cost; text(Vector2(x, o.y + 78), "BAND", 18, DIM); Style.cells(self, Vector2(x + lab, o.y + 66), Vector2(w - lab, 12), r.band / r.band_max, P.line, 25)
	var tw := text(Vector2(x, o.y + 106), "[%s]" % key("tactic"), 18, P.pop if ok else DIM, 0, bold); text(Vector2(x + tw + 8, o.y + 106), String(t.name).to_upper(), 18, INK if ok else DIM, 0, bold); text(Vector2(e, o.y + 106), "%s NEXT" % key("next"), SMALL, DIM, 2)
	var by := o.y - 16.0
	if k <= 0.3 or r.stun_t > 0.0 or r.lost >= 0:
		var warn := "LINK JAMMED" if r.stun_t > 0.0 else ("ACTUATOR LOST" if r.lost >= 0 else "HULL CRITICAL"); var ww := Style.wide(bold, warn, 21) + 24; draw_rect(Rect2(30, by - 20, ww, 28), Style.soft(P.hot, 1.0 if blink else 0.35)); draw_string(bold, Vector2(42, by + 1), warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, P.dark if blink else INK); by -= 40.0
	elif not game.mallet: text(Vector2(32, by), "[%s] SELF-DESTRUCT %s" % [key("sd").to_upper(), "USED" if r.sd_used else "READY"], SMALL, Style.soft(DIM, 0.55 if r.sd_used else 1.0)); by -= 28.0
	for b: Array in [[r.light_t, "LIGHT-SIGHT", "light", 9.0 + r.lvl("perception") * 1.5], [r.boost_t, "BOOSTER", "booster", 12.0], [r.jump_t, "JUMP PACK, HOLD %s" % key("jump").to_upper(), "jump", 12.0], [r.over_t, "OVERCLOCK", "ammo", 6.0]]:
		if b[0] > 0.0: text(Vector2(32, by), b[1], 18, Defs.PICKUPS[b[2]].col, 0, bold); Style.cells(self, Vector2(32, by + 7), Vector2(200, 6), b[0] / b[3], Defs.PICKUPS[b[2]].col, 20); by -= 36.0
	var y := 292.0 # what it has to say
	for q: Array in _log: var a := minf(1.0, (4.5 - q[2]) * 1.5); text(Vector2(36, y), "> " + typed(q[0], q[2], 60.0), 17, Style.soft(q[1], a)); y += 22.0

func _ammo(W: float, H: float, r: Robot) -> void:
	var w := r.weapon(); var o := Vector2(W - 336, H - 152); Style.frame(self, Rect2(o, Vector2(306, 122)), P); var x := o.x + 292; var l := o.x + 14
	if r.cur == "mallet": text(Vector2(l, o.y + 28), "H-90 MALLET", 20, INK, 0, bold); text(Vector2(x, o.y + 92), "BONK", 64, P.hot, 2, wide); return
	var s: Dictionary = r.slots[r.cur]; var low: bool = s.mag <= w.mag * 0.25; var mag: int = s.mag; var full: int = w.mag; var col: Color = (P.hot if fmod(_age, 0.4) < 0.26 or mag > 0 else Style.soft(P.hot, 0.35)) if low else INK
	text(Vector2(l, o.y + 49), ("AUTO" if w.auto else "SEMI") + (" // RELOADING" if r.reload_t > 0.0 else ""), SMALL, P.pop if r.reload_t > 0.0 else DIM)
	var rw := text(Vector2(x, o.y + 50), "/%s" % ("---" if w.slot == "heavy" else "%03d" % s.res), 22, DIM, 2); rw += text(Vector2(x - rw - 3, o.y + 51), "%02d" % mag, 56 if mag < 100 else 46, col, 2, bold)
	var nm := Defs.gun_name(s.id, s.get("make", "")).to_upper(); var ns := 20; while ns > 13 and Style.wide(bold, nm, ns) > x - l - rw - 16: ns -= 1
	text(Vector2(l, o.y + 28), nm, ns, INK, 0, bold) # a long name gives way to the number
	var n := mini(full, 40); var k: float = float(mag) / full if r.reload_t <= 0.0 else 1.0 - r.reload_t / float(w.reload); Style.cells(self, Vector2(l, o.y + 62), Vector2(x - l, 14), k, P.pop if r.reload_t > 0.0 else col, n, 1.0 if n > 24 else 2.0) # one cell a round
	var tw := text(Vector2(l, o.y + 106), "[%s]" % key("throw"), 18, P.pop if r.mun > 0 else DIM, 0, bold); tw += text(Vector2(l + tw + 8, o.y + 106), "STUN" if r.loadout.mun == "stun" else "FRAG", 18, INK if r.mun > 0 else DIM, 0, bold) + 16
	for i in 4: draw_rect(Rect2(l + tw + 4 + i * 12, o.y + 94, 8, 12), P.pop if i < r.mun else Style.soft(P.line, 0.20))
	var b: Dictionary = r.slots["side" if r.cur == "main" else "main"]; text(Vector2(x, o.y + 106), "[%s] %s" % [key("swap"), Defs.gun_name(b.id, b.get("make", "")).to_upper().get_slice(" ", 0)], SMALL, DIM, 2)
	var c := size * 0.5
	if r.near: text(Vector2(c.x, c.y + 146), "[%s] SWAP %s FOR %s" % [key("interact"), Defs.gun_name(r.weapon_id(), r.slots[r.cur].get("make", "")).to_upper(), (Defs.gun_name(r.near.gun.id, r.near.gun.get("make", "")) if r.near.kind == "gun" else Defs.gun_name(r.near.kind)).to_upper()], 21, P.pop, 1, bold)
	if low and s.res > 0 and r.reload_t <= 0.0: text(Vector2(c.x, c.y + 112), "[%s] RELOAD" % key("reload"), 20, P.hot if fmod(_age, 0.6) < 0.36 else INK, 1, bold)

func _radar(c: Vector2, r: Robot) -> void: # the chart sits underneath; this draws what moves
	var R := chart.size.x * 0.5; var reach := 38.0 + r.lvl("perception") * 14.0; var f3 := -r.aim_basis.z; var m: ShaderMaterial = chart.material
	if game.arena.kind == "terrain": var s: float = game.arena.cfg.size; m.set_shader_parameter("at", Vector2(r.global_position.x, r.global_position.z) / s + Vector2(0.5, 0.5)); m.set_shader_parameter("turn", atan2(f3.x, -f3.z)); m.set_shader_parameter("span", reach / s)
	draw_arc(c, R, 0, TAU, 72, Style.soft(P.line, 0.9), 2.0, true); draw_line(c - Vector2(R, 0), c + Vector2(R, 0), Style.soft(P.line, 0.14), 1); draw_line(c - Vector2(0, R), c + Vector2(0, R), Style.soft(P.line, 0.14), 1); draw_arc(c, R * 0.5, 0, TAU, 40, Style.soft(P.line, 0.14), 1.0, true); Style.corners(self, Rect2(c - Vector2(R + 6, R + 6), Vector2(R + 6, R + 6) * 2.0), Style.soft(P.line, 0.9), 15.0)
	var sweep := fmod(_age * 1.6, TAU); for q in 7: draw_line(c, c + Vector2.from_angle(sweep - q * 0.045) * R, Style.soft(P.line, 0.26 * (1.0 - q / 7.0)), 1.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(0, 3), c + Vector2(-6, 7)]), INK); var inv := r.aim_basis.inverse()
	for it: Node3D in game.get_heavies(): var l := inv * (it.global_position - r.global_position); var f := Vector2(l.x, l.z) / reach * R; f = f.normalized() * minf(f.length(), R); draw_circle(c + f, 8, Style.soft(P.panel, 1.6), true, -1, true); _pin(c + f, 6.0) # beyond the edge they sit on the rim
	for o: Robot in game.robots:
		if o == r or not o.alive: continue
		var foe := r.enemy_of(o); var l := inv * (o.global_position - r.global_position); var d := l.length()
		if d > reach or (foe and o.fired_t > 2.0 and d > 10.0 + r.lvl("perception") * 6.0 and r.light_t <= 0.0): continue
		var f := Vector2(l.x, l.z); f = f.normalized() * minf(f.length() / reach, 1.0) * (R - 8)
		var col := FOE if game.ffa else team_col(o.team)
		if l.y > 5.0: draw_colored_polygon(PackedVector2Array([c + f + Vector2(0, -6), c + f + Vector2(5, 4), c + f + Vector2(-5, 4)]), col)
		elif l.y < -5.0: draw_colored_polygon(PackedVector2Array([c + f + Vector2(0, 6), c + f + Vector2(5, -4), c + f + Vector2(-5, -4)]), col)
		else: draw_circle(c + f, 5, col, true, -1, true)
	var x := c.x - R - 4; text(Vector2(x, c.y + R + 30), "> " + ("BONK EVERYONE" if game.mallet else ("SCRAP THE MOST ROBOTS" if game.ffa else "SCRAP %s TEAM" % String(Defs.TEAM_NAME[1 - r.team]).to_upper())), 19, P.pop, 0, bold); text(Vector2(x, c.y + R + 50), "[%s] SCORES" % key("board").to_upper(), SMALL, DIM)

func _board(c: Vector2, W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.soft(P.dark.darkened(0.4), 0.86)); var over: bool = game.state in ["over", "done"]; var top := 178.0; Style.corners(self, Rect2(28, 28, W - 56, H - 56), Style.soft(P.line, 0.7), 26.0)
	text(Vector2(c.x, 104), (game.headline if over else game.arena.cfg.name).to_upper(), 54, INK, 1, wide); text(Vector2(c.x, 136), "ROUND %d OF %d // %s" % [game.round_no, game.rules.rounds, "FREE FOR ALL" if game.ffa else "RED V BLUE"], 20, DIM, 1)
	var row := func(r: Robot, x: float, w: float, y: float, n: int):
		var me := r == game.player; if me: draw_rect(Rect2(x, y - 24, w, 34), P.line)
		elif n % 2 == 0: draw_rect(Rect2(x, y - 24, w, 34), Style.soft(P.line, 0.06))
		var a: Color = P.dark if me else (INK if r.alive else Style.soft(DIM, 0.7)); var say_ := func(q: Vector2, t: String, al: int, f: Font) -> void: if me: draw_string(f, q - Vector2(Style.wide(f, t, 23) * al * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, a) else: text(q, t, 23, a, al, f)
		say_.call(Vector2(x + 14, y), "%02d  %s" % [n + 1, r.callsign.to_upper()], 0, bold if me else font); say_.call(Vector2(x + w - 96, y), str(r.kills), 2, bold); say_.call(Vector2(x + w - 20, y), str(r.deaths), 2, font)
	if game.ffa:
		var x := c.x - 300; Style.frame(self, Rect2(x - 14, top - 20, 628, 60 + game.robots.size() * 34), P); text(Vector2(x + 14, top + 10), "##  PILOT", 18, P.line); text(Vector2(x + 504, top + 10), "KILLS", 18, P.line, 2); text(Vector2(x + 580, top + 10), "LOST", 18, P.line, 2); var y := top + 46; var n := 0
		for r: Robot in game.ranking(): row.call(r, x, 600.0, y, n); y += 34; n += 1
	else:
		for t in 2:
			var x := c.x - 494 if t == 0 else c.x + 24; var col: Color = Defs.TEAM_COL[t].lightened(0.25); Style.frame(self, Rect2(x - 10, top - 14, 490, 98 + 34 * maxi(2, game.robots.reduce(func(m: Dictionary, r: Robot) -> Dictionary: m[r.team] = m.get(r.team, 0) + 1; return m, {}).values().max())), P); badge(Vector2(x + 22, top + 15), t, 10.0, col); text(Vector2(x + 44, top + 25), Defs.TEAM_NAME[t].to_upper(), 30, col, 0, wide); text(Vector2(x + 456, top + 23), "%d KILLS  %d ROUNDS" % [game.team_kills[t], game.team_wins[t]], 19, INK, 2, bold)
			draw_line(Vector2(x, top + 40), Vector2(x + 470, top + 40), Style.soft(col, 0.8), 2.0); text(Vector2(x + 14, top + 62), "##  PILOT", 18, P.line); text(Vector2(x + 374, top + 62), "KILLS", 18, P.line, 2); text(Vector2(x + 450, top + 62), "LOST", 18, P.line, 2)
			var y := top + 96; var n := 0
			for r: Robot in game.ranking(): if r.team == t: row.call(r, x, 470.0, y, n); y += 34; n += 1
	if over:
		text(Vector2(c.x, H - 104), "+%d XP   +%d TOKENS" % [game.xp_match, game.tokens_match], 28, P.pop, 1, bold)
		text(Vector2(c.x, H - 66), ("[%s] BACK TO THE GARAGE" % ("A" if Game.pad else "SPACE")) if game.state == "done" else "NEXT ARENA IN %d" % ceili(maxf(0, game.clock)), 21, INK, 1)
