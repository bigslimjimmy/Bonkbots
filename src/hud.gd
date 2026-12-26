class_name Hud extends Control
## Everything the pilot sees on top of the video link. Drawn by hand each frame, in the palette of the world outside.

var game: Match
var font := Style.font("-Semibold")
var bold := Style.font("-Bold")
var wide := Style.title()
var board := false
var P: Dictionary = Style.TECH      # palette
var solar := false
var INK := Color.WHITE
var DIM := Color.WHITE
var chart: ColorRect
var _seen := ""
var _range := -1.0
var _age := 0.0
const FOE := Color("ff5a4a")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	chart = ColorRect.new(); chart.mouse_filter = MOUSE_FILTER_IGNORE; chart.show_behind_parent = true; chart.position = Vector2(36, 40); chart.size = Vector2(168, 168); var m := ShaderMaterial.new(); m.shader = load("res://shaders/chart.gdshader"); chart.material = m; add_child(chart)

func _process(d: float) -> void:
	_age += d; queue_redraw(); chart.visible = game != null and game.player != null and game.arena != null and game.player.alive and game.state in ["intro", "live"] and not board
	if game and game.arena and _seen != game.arena.cfg.id: _arrive()

func _arrive() -> void: # new world: its palette, and a survey of its ground
	var a := game.arena; _seen = a.cfg.id; _age = 0.0; solar = a.cfg.get("hud", "tech") == "sun"; P = Style.SUN if solar else Style.TECH; INK = P.ink; DIM = P.dim
	var m: ShaderMaterial = chart.material; m.set_shader_parameter("line", P.line); m.set_shader_parameter("back", Color(P.panel, 0.72)); m.set_shader_parameter("flat_", 1.0 if a.kind == "terrain" else 0.0); m.set_shader_parameter("water", float(a.cfg.get("water", -99.0)))
	if a.kind == "terrain":
		var n := 128; var im := Image.create(n, n, false, Image.FORMAT_RF); var s: float = a.cfg.size
		for y in n: for x in n: im.set_pixel(x, y, Color(a.height((x / float(n - 1) - 0.5) * s, (y / float(n - 1) - 0.5) * s), 0, 0))
		m.set_shader_parameter("land", ImageTexture.create_from_image(im))

func _physics_process(_d: float) -> void: # rangefinder
	if game == null or game.player == null or not game.player.alive or game.arena == null or Engine.get_physics_frames() % 5: return
	var c := game.player.pilot.cam; var o := c.global_position; var q := PhysicsRayQueryParameters3D.create(o, o - c.global_basis.z * 600.0, 3); q.exclude = [game.player.get_rid()]; var h := c.get_world_3d().direct_space_state.intersect_ray(q); _range = o.distance_to(h.position) if h else -1.0

func text(p: Vector2, s: String, size_ := 20, col := INK, align := 0, f: Font = null) -> float:
	f = f if f else font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var at := p - Vector2(w * [0.0, 0.5, 1.0][align], 0)
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 4, Color(0.02, 0.05, 0.05, 0.45 * col.a)); draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)
	return w

## Label and value on one line, right- or left-aligned, the value in its own colour.
func pair(p: Vector2, a: String, b: String, size_: int, col: Color, right := false) -> void:
	if right: var w := text(p, b, size_, col, 2, bold); text(p - Vector2(w + 7, 0), a, size_, DIM, 2)
	else: var w := text(p, a, size_, DIM); text(p + Vector2(w + 7, 0), b, size_, col, 0, bold)

func bar(p: Vector2, sz: Vector2, k: float, col: Color, seg := 0) -> void:
	draw_rect(Rect2(p, sz), Color(0, 0, 0, 0.42)); draw_rect(Rect2(p, Vector2(sz.x * clampf(k, 0, 1), sz.y)), col); draw_line(p + Vector2(0, sz.y + 2), p + sz + Vector2(0, 2), Style.soft(P.line, 0.35), 1.0)
	for i in range(1, seg): draw_rect(Rect2(p + Vector2(sz.x * i / seg - 1, 0), Vector2(2, sz.y)), Color(0, 0, 0, 0.6))

## A sheet of dark glass that leans with the visor: s is the slope, positive climbs to the right.
func tilt(o: Vector2, s: float) -> void: draw_set_transform_matrix(Transform2D(Vector2(1, -s), Vector2(0, 1), o))
func panel(r: Rect2, a := 1.0) -> void:
	var c0 := Style.soft(P.panel, 1.25 * a); var c1 := Style.soft(P.panel, 0.55 * a); draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([c0, c0, c1, c1]))
	draw_line(r.position, r.position + Vector2(0, r.size.y), Style.soft(INK, 0.35 * a), 1.0, true); draw_line(r.position, r.position + Vector2(r.size.x, 0), Style.soft(INK, 0.14 * a), 1.0, true)
func ticks(p: Vector2, sz: Vector2, k: float, col: Color, n: int) -> void: # a gauge made of small cells
	var w := sz.x / n; for i in n: draw_rect(Rect2(p + Vector2(i * w, 0), Vector2(w - 2.0, sz.y)), col if (i + 0.5) / n < k else Style.soft(INK, 0.16))

func key(k: String) -> String: return Game.label(k)

func team_col(t: int) -> Color:
	if t < 0: return INK
	return INK if game.ffa else Defs.TEAM_COL[t].lightened(0.25)

func _loading() -> String:
	if game.link == null or game.arena == null or game.arena.spawns.is_empty(): return "MOVING TO THE NEXT ARENA"
	return "WAITING FOR %s" % game.link.who_waits().to_upper() if game.host and game.link.who_waits() != "" else "WAITING FOR THE OTHERS"

func _draw() -> void:
	if game == null or game.player == null: return
	var W := size.x; var H := size.y; var c := size * 0.5; var r := game.player; var p := r.pilot
	if game.state == "loading":
		draw_rect(Rect2(Vector2.ZERO, size), Color("0d1512")); Style.panes(self, c + Vector2(0, 190), 150, 420, PI * 1.12, PI * 1.88, 9, ["2f8f83", "d99a3c", "6f9a44", "b8553a", "3d6fa0"], 0.16, Color(0.95, 0.8, 0.5, 0.3)); Style.sun(self, c + Vector2(0, 190), 60, Style.SUN.line, 2.0, _age * 0.3); text(c + Vector2(0, 40), _loading(), 30, Style.SUN.ink, 1, wide); return
	if game.state in ["over", "done"] or board: _board(c, W, H); return
	_top(W, r); _feed(W)
	if game.state == "intro": _intro(c, W); _sights(p)
	if r.alive and game.state in ["intro", "live"]:
		_tags(r, p); _cross(c, r, p); _status(H, r); _ammo(W, H, r); _radar(chart.position + chart.size * 0.5, r)
		for h: Dictionary in p.hurts:
			var l: Vector3 = r.aim_basis.inverse() * -h.dir; var a := atan2(l.x, -l.z) - PI / 2
			draw_arc(c, 150, a - 0.28, a + 0.28, 14, Color(1, 0.30, 0.2, minf(1.0, h.t)), 8, true); draw_arc(c, 162, a - 0.20, a + 0.20, 12, Color(1, 0.30, 0.2, minf(1.0, h.t) * 0.5), 2, true)
		if r.sd_hold > 0.0 or r.sd_fuse > 0.0: text(c + Vector2(0, 130), "SELF-DESTRUCT", 30, P.hot, 1, wide); bar(c + Vector2(-130, 145), Vector2(260, 8), r.sd_hold / 0.7 if r.sd_fuse < 0.0 else 1.0, P.hot)
		if r.stun_t > 0.0: text(c + Vector2(0, -90), "LINK JAMMED", 28, Color("d8b0ff"), 1, wide)
		elif r.slow_t > 0.0: text(c + Vector2(0, -90), "CLOCK SLOWED", 22, Color("d8b0ff"), 1, wide)
	elif game.state == "live":
		text(Vector2(c.x, 230), "SIGNAL LOST", 46, P.hot, 1, wide)
		if r.nemesis and r.nemesis != r: text(Vector2(c.x, 264), "Scrapped by %s" % r.nemesis.callsign, 22, INK, 1)
		text(Vector2(c.x, H - 120), "New robot in %d" % ceili(maxf(0.0, r.respawn_t)), 24, INK, 1, bold)
	var y := H * 0.31
	for t: Dictionary in game.toasts:
		var col: Color = t.col; col.a = clampf(t.t * 3.0, 0, 1); var sub := INK; sub.a = col.a
		text(Vector2(c.x, y), t.text, 28, col, 1, bold); y -= 24 if t.sub else 0
		if t.sub: text(Vector2(c.x, y + 48), t.sub, 18, sub, 1)
		y -= 40

## Heading along the top, with pins for the heavy weapons lying about.
func _heading(v: Vector3, r: Robot) -> float:
	var up := r.up; var n := Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP; n = (n - up * n.dot(up)).normalized(); return atan2(v.dot(n.cross(up)), v.dot(n))

func _top(W: float, r: Robot) -> void:
	var x := W * 0.5; var y := 28.0; var half := 178.0; var fov := deg_to_rad(80.0); var h := _heading(-r.aim_basis.z, r); var cl := Style.soft(P.panel, 1.2); var no := Style.soft(P.panel, 0.0)
	for s: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + s * half * 0.7, y), Vector2(x + s * half, y), Vector2(x + s * half, y + 26), Vector2(x + s * half * 0.7, y + 26), Vector2(x, y + 26)]), PackedColorArray([cl, cl, no, no, cl, cl])); draw_line(Vector2(x, y + 26), Vector2(x + s * half * 0.85, y + 26), Style.soft(INK, 0.22), 1.0)
	for k in 72:
		var d := wrapf(deg_to_rad(k * 5.0) - h, -PI, PI); if absf(d) > fov * 0.5: continue
		var X := x + d / (fov * 0.5) * half; var a := 1.0 - pow(absf(d) / (fov * 0.5), 3.0)
		if k % 9 == 0: text(Vector2(X, y + 18), ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][k / 9], 17 if k % 18 == 0 else 14, Style.soft(INK, a), 1, bold)
		elif k % 3 == 0: text(Vector2(X, y + 17), "%03d" % (k * 5), 13, Style.soft(DIM, a), 1)
		else: draw_line(Vector2(X, y + 20), Vector2(X, y + 25), Style.soft(INK, 0.5 * a), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x, y + 27), Vector2(x - 5, y + 34), Vector2(x + 5, y + 34)]), INK)
	var near: Node3D = null; var best := 1e9 # the heavy weapons lying about are what everyone runs for
	for it: Node3D in game.get_heavies():
		var l := it.global_position - r.global_position; if l.length() < best: best = l.length(); near = it
		var d := wrapf(_heading(l, r) - h, -PI, PI); if absf(d) < fov * 0.5: _pin(Vector2(x + d / (fov * 0.5) * half, y - 7), 6.0)
	if near and game.state == "live": var s := "%dm: %s" % [best, String(Defs.WEAPONS[near.get_meta("kind")].name).to_upper()]; var w := text(Vector2(x + 9, y + 51), s, 14, P.pop, 1, bold); _pin(Vector2(x - w * 0.5 - 3, y + 46), 6.0)
	# score and clock, top right
	var t := int(ceilf(maxf(0, game.clock))) if game.state == "live" else (int(game.rules.minutes * 60) if game.state == "intro" else 0); var X := W - 34.0
	text(Vector2(X - 72, 52), "%d:%02d" % [t / 60, t % 60], 26, P.hot if t <= 10 and game.state == "live" else INK, 1, bold)
	if game.ffa:
		var l := game.ranking(); var lead: Robot = l[0]
		if lead == r and l.size() > 1: lead = l[1]
		for e: Array in [[-136.0, r, P.ok], [-8.0, lead, P.pop]]: text(Vector2(X + e[0], 52), str(e[1].kills), 24, e[2], 1, bold)
		text(Vector2(X, 72), "YOU // %s" % lead.callsign.to_upper(), 13, DIM, 2)
	else:
		for i in 2:
			var cx := X + (-136.0 if i == 0 else -8.0); text(Vector2(cx, 52), str(game.team_kills[i]), 24, Defs.TEAM_COL[i].lightened(0.3), 1, bold); var n := int(game.rules.rounds / 2) + 1
			for k in n: draw_rect(Rect2(cx + (k - n * 0.5) * 9 + 1, 58, 7, 3), Defs.TEAM_COL[i].lightened(0.2) if k < game.team_wins[i] else Style.soft(INK, 0.25))
	draw_circle(Vector2(X - 3, 87), 3.5, FOE); text(Vector2(X - 12, 92), "%s // %s // ROUND %d OF %d" % ["LIVE" if game.link == null else "PING %d" % Net.ping(1 if not game.host else (Net.peers.keys()[0] if Net.peers.size() else 0)), _big(game.watching), game.round_no, game.rules.rounds], 13, DIM, 2)

func _pin(q: Vector2, k: float) -> void: var H := PackedVector2Array(); for i in 7: H.append(q + Vector2.from_angle(i * TAU / 6 + PI / 6) * k); if i == 6: draw_polyline(H, P.pop, 1.4, true); draw_line(q + Vector2(0, -k * 0.4), q + Vector2(0, k * 0.1), P.pop, 1.6); draw_circle(q + Vector2(0, k * 0.45), 0.9, P.pop)

func _big(n: float) -> String: return "%.1fM" % (n / 1e6) if n >= 1e6 else "%dK" % int(n / 1000)

func _feed(W: float) -> void:
	var y := 122.0
	for f: Dictionary in game.feed:
		var a := clampf(f.t, 0, 1); var x := W - 38.0; var bw := font.get_string_size(f.a + " " + f.verb + " " + f.b, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if f.mine: draw_colored_polygon(Style.slab(Rect2(x - bw - 20, y - 18, bw + 30, 25), 5), Color(P.line, 0.20 * a))
		var c1 := team_col(f.at); var c2 := team_col(f.bt); c1.a = a; c2.a = a; var mid := DIM; mid.a = DIM.a * a
		if f.own: x -= text(Vector2(x, y), f.verb, 16, mid, 2) + 5; text(Vector2(x, y), f.b, 16, c2, 2)
		else: x -= text(Vector2(x, y), f.b, 16, c2, 2) + 5; x -= text(Vector2(x, y), f.verb, 16, mid, 2) + 5; text(Vector2(x, y), f.a, 16, c1, 2)
		y += 28

func _intro(c: Vector2, W: float) -> void:
	var y := c.y - 118.0; var hw := maxf(340.0, font.get_string_size(game.arena.cfg.note, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x * 0.5 + 52.0); draw_colored_polygon(Style.slab(Rect2(c.x - hw, y - 62, hw * 2, 138), 26), Style.soft(P.panel, 1.2)); draw_polyline(Style.loop(Style.slab(Rect2(c.x - hw, y - 62, hw * 2, 138), 26)), Style.soft(P.line, 0.7), 1.6, true)
	if solar: for s: float in [-1.0, 1.0]: Style.vine(self, Vector2(c.x + s * hw, y + 74), Vector2(s, -0.25).normalized(), 130, P.line, 6, 17.0)
	text(Vector2(c.x + 3, y), game.arena.cfg.name, 44, INK, 1, wide); text(Vector2(c.x, y + 30), game.arena.cfg.note, 19, DIM, 1)
	text(Vector2(c.x + 2, y + 60), "MALLETS ONLY" if game.mallet else ("FREE FOR ALL" if game.ffa else "RED V BLUE"), 18, P.hot if game.mallet else P.pop, 1, wide)
	text(Vector2(c.x, c.y + 130), str(ceili(game.clock)), 72, INK, 1, bold)
	if game.mallet: text(Vector2(c.x, c.y + 172), "Hold %s to wind up, let go to bonk. Bonk the ground to bounce." % key("fire"), 20, INK, 1)

## Brackets round the moons while you wait.
func _sights(p: Pilot) -> void:
	for s: Array in game.arena.sights:
		var at: Vector3 = p.cam.global_position + s[0] * 900.0; if p.cam.is_position_behind(at): continue
		var q := p.cam.unproject_position(at); var R: float = clampf(tan(s[1]) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5 * 0.8, 16.0, 120.0)
		if Rect2(0, 0, 230, 250).grow(R).has_point(q) or Rect2(size.x * 0.5 - 380, 0, 760, 120).has_point(q): continue # not over the map or the clock
		for k in 4: var d := Vector2(1 if k % 2 else -1, 1 if k < 2 else -1); draw_polyline(PackedVector2Array([q + d * R - Vector2(d.x * 13, 0), q + d * R, q + d * R - Vector2(0, d.y * 13)]), Style.soft(P.line, 0.8), 1.5, true)
		text(q + Vector2(R + 10, -R + 12), "%s // %s" % [s[2], "RINGED" if s[1] > 0.06 and s[1] < 0.15 else "ORBITAL"], 14, DIM)

func _tags(r: Robot, p: Pilot) -> void:
	if r.light_t > 0.0: # Light-Sight: mark enemies through walls
		for o: Robot in game.robots:
			if not o.alive or not r.enemy_of(o) or p.cam.is_position_behind(o.chest()): continue
			var s := p.cam.unproject_position(o.chest())
			if not Rect2(-50, -50, size.x + 100, size.y + 100).has_point(s): continue
			var d := o.global_position.distance_to(r.global_position); var beat := fmod(Time.get_ticks_msec() / 900.0, 1.0); var R := clampf(900.0 / maxf(d, 1.0), 13.0, 90.0)
			draw_arc(s, R, 0, TAU, 28, P.line, 2.5); draw_arc(s, R * (1.0 + beat * 0.8), 0, TAU, 28, Style.soft(P.line, 1.0 - beat), 2)
			text(s + Vector2(0, R + 20), "%d m" % d, 15, INK, 1)
	if game.ffa: return
	for o: Robot in game.robots:
		if o == r or not o.alive or o.team != r.team: continue
		var at := o.global_position + o.up * 2.25
		if p.cam.is_position_behind(at): continue
		var s := p.cam.unproject_position(at)
		if not Rect2(-50, -50, size.x + 100, size.y + 100).has_point(s): continue
		draw_colored_polygon(PackedVector2Array([s + Vector2(-7, -9), s + Vector2(7, -9), s]), team_col(o.team))
		if at.distance_to(r.global_position) < 45.0: text(s + Vector2(0, -14), o.callsign, 15, team_col(o.team), 1)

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
	if id == "sniper" and p._ads > 0.75: # scope: a chevron on a post, with three dots of hold-off
		var R := size.y * 0.46; var L: Color = P.line; draw_arc(c, R + 500, 0, TAU, 96, Color(0.01, 0.02, 0.02, 0.95), 1000); draw_arc(c, R, 0, TAU, 96, L, 2.5, true); draw_arc(c, R - 9, 0, TAU, 96, Style.soft(L, 0.35), 1.0, true)
		for k in 36: var d := Vector2.from_angle(k * TAU / 36); draw_line(c + d * (R - 9), c + d * (R - (26 if k % 9 == 0 else 16)), Style.soft(L, 0.7), 1.2, true)
		var red := FOE if p.on_target else INK
		for s: float in [-1.0, 1.0]: draw_line(c + Vector2(s * 15, 19), c, Color(0, 0, 0, 0.5), 5.0, true); draw_line(c + Vector2(s * 15, 19), c, red, 2.6, true); draw_line(c + Vector2(s * R * 0.42, 0), c + Vector2(s * (R - 26), 0), Style.soft(INK, 0.8), 1.2, true)
		draw_line(c + Vector2(0, 19), c + Vector2(0, R - 26), Style.soft(INK, 0.9), 1.6, true)
		for q in 3: draw_circle(c + Vector2(-24 - q * 21, 32 + q * 25), 3.0 - q * 0.4, INK, true, -1, true)
		text(c + Vector2(R * 0.42, -12), "%.1f×" % w.zoom, 16, DIM); if _range > 0.0: text(c + Vector2(R * 0.42, 26), "%d m" % _range, 18, INK, 0, bold)
	elif id == "mallet":
		draw_arc(c, 26, 0, TAU, 32, Style.soft(P.line, 0.4), 2, true)
		if r.wind > 0.0: draw_arc(c, 26, -PI / 2, -PI / 2 + TAU * r.wind, 32, P.hot if r.wind >= 1.0 else P.pop, 6, true)
		draw_circle(c, 3, INK, true, -1, true)
	else:
		var sp: float = lerpf(w.spread, w.ads, p._ads) + r.bloom * (0.5 if r.ads else 1.0); var ret: Color = FOE if p.on_target else (P.ok if p._ads < 0.5 else INK)
		var g := 6.0 + tan(deg_to_rad(sp)) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5; var far := _range > 0.0 and game.state == "live"
		if p.through_glass(): # the glass carries its own mark; the visor only adds the distance
			text(c + Vector2(0, 46), "[%s // %s]" % ["LOCK" if p.on_target else "RANGE", "%dm" % _range if far else "---"], 13, Color("ffcf8a") if p.on_target else Style.soft(INK, 0.85), 1, bold)
		else:
			_mark(c, id, maxf(g, 9.0), ret); if far: text(c + Vector2(0, maxf(g, 9.0) + 36), "%dm" % _range, 14, Style.soft(INK, 0.8), 1)
		if r.reload_t > 0.0: draw_arc(c, 40, -PI / 2, -PI / 2 + TAU * (1.0 - r.reload_t / w.reload), 40, P.pop, 3, true)
	if Energy.is_one(id): Energy.hud(self, c, r, p)
	if p.marker.t > 0.0:
		var m: Color = P.hot if p.marker.dead else (P.pop if p.marker.zone == "head" else INK); var k := 22.0 if p.marker.dead else 16.0
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * 10, c + d * k, m, 4 if p.marker.dead else 3, true)

## The robot itself, drawn in line. The colour of each part says how it is doing.
func _body(o: Vector2, k: float, hull: float, shield: float) -> void:
	var col: Color = P.line if hull > 0.6 else (P.pop if hull > 0.3 else P.hot); var L := Style.soft(col, 0.95); var fill := Style.soft(col, 0.16)
	var quad := func(a: Array) -> void: var q := PackedVector2Array(a.map(func(v): return o + v * k)); draw_colored_polygon(q, fill); draw_polyline(Style.loop(q), L, 1.3, true)
	quad.call([Vector2(-7, -60), Vector2(7, -60), Vector2(8, -51), Vector2(5, -46), Vector2(-5, -46), Vector2(-8, -51)]); draw_line(o + Vector2(-5, -54) * k, o + Vector2(5, -54) * k, L, 2.0); draw_line(o + Vector2(-6, -60) * k, o + Vector2(-9, -71) * k, L, 1.2, true)
	quad.call([Vector2(-15, -43), Vector2(15, -43), Vector2(11, -20), Vector2(-11, -20)]); draw_circle(o + Vector2(0, -32) * k, 3.6 * k, L, false, 1.3, true); quad.call([Vector2(-5, -18), Vector2(5, -18), Vector2(4, -10), Vector2(-4, -10)]); quad.call([Vector2(-10, -8), Vector2(10, -8), Vector2(6, 0), Vector2(-6, 0)])
	for s: float in [-1.0, 1.0]:
		quad.call([Vector2(s * 18, -43), Vector2(s * 24, -41), Vector2(s * 23, -24), Vector2(s * 19, -24)]); quad.call([Vector2(s * 19, -22), Vector2(s * 24, -22), Vector2(s * 23, -4), Vector2(s * 20, -4)])
		quad.call([Vector2(s * 4, 2), Vector2(s * 12, 2), Vector2(s * 11, 25), Vector2(s * 6, 25)]); quad.call([Vector2(s * 6, 28), Vector2(s * 12, 28), Vector2(s * 9, 52), Vector2(s * 7, 52)]); quad.call([Vector2(s * 5, 53), Vector2(s * 11, 53), Vector2(s * 15, 59), Vector2(s * 5, 59)])
	if shield > 0.0: draw_arc(o + Vector2(0, -4 * k), 70 * k, PI * 0.5 - PI * shield, PI * 0.5 + PI * shield, 48, Style.soft(P.bar, 0.75), 2.0, true)

func _status(H: float, r: Robot) -> void:
	var blink := fmod(Time.get_ticks_msec() / 260.0, 1.0) < 0.55; var up := r.shield > 0.0; var filling := r.hurt_t > Defs.SHIELD_WAIT and r.shield < r.shield_max; var k := r.hull / r.hull_max; var hc: Color = INK if k > 0.6 else (P.pop if k > 0.3 else P.hot)
	tilt(Vector2(34, H - 150), 0.030); panel(Rect2(0, 0, 372, 116)); _body(Vector2(36, 60), 0.72, k, 0.0)
	var x := 78.0; var w := 280.0; var bw := text(Vector2(x, 21), "%d%%" % ceili(k * 100.0), 17, hc, 0, bold); text(Vector2(x + bw + 6, 21), "BATTERY / " + ("SOLAR HARVEST ACTIVE" if filling or k > 0.95 else "HULL DAMAGED"), 14, INK if k > 0.3 or blink else P.hot)
	draw_rect(Rect2(x, 28, w, 4), Style.soft(INK, 0.18)); draw_rect(Rect2(x, 28, w * k, 4), hc)
	var blue := Color("7fb8f0"); text(Vector2(x, 50), "SHIELD", 13, DIM if up else (P.hot if blink else Style.soft(P.hot, 0.4))); ticks(Vector2(x + 92, 40), Vector2(188, 10), r.shield / r.shield_max, blue.lightened(0.3) if filling else blue, 20)
	var t: Dictionary = Defs.TACTICS[r.tactic_id()]; var ok: bool = r.band >= t.cost; text(Vector2(x, 67), "BANDWIDTH", 13, DIM); ticks(Vector2(x + 92, 57), Vector2(188, 10), r.band / r.band_max, P.pop, 20)
	var aw := text(Vector2(x, 88), "ACTUATORS:", 13, DIM); text(Vector2(x + aw + 5, 88), "JAMMED" if r.stun_t > 0.0 else "NOMINAL", 13, P.hot if r.stun_t > 0.0 else P.ok, 0, bold)
	text(Vector2(x + w, 88), "DESTRUCT %s" % ("OFF" if game.mallet else ("USED" if r.sd_used else key("sd").to_upper())), 13, DIM, 2)
	var tw := text(Vector2(x, 107), "[%s]" % key("tactic"), 14, P.pop if ok else DIM, 0, bold); text(Vector2(x + tw + 6, 107), String(t.name).to_upper(), 14, INK if ok else DIM, 0, bold); text(Vector2(x + w, 107), "swap %s" % key("next"), 13, DIM, 2)
	draw_set_transform(Vector2.ZERO); var by := H - 178.0
	for b: Array in [[r.light_t, "LIGHT-SIGHT", "light", 9.0 + r.lvl("perception") * 1.5], [r.boost_t, "BOOSTER", "booster", 12.0], [r.jump_t, "JUMP PACK, hold %s" % key("jump"), "jump", 12.0], [r.over_t, "OVERCLOCK", "ammo", 6.0]]:
		if b[0] > 0.0: text(Vector2(38, by), b[1], 15, Defs.PICKUPS[b[2]].col, 0, bold); bar(Vector2(38, by + 6), Vector2(190, 3), b[0] / b[3], Defs.PICKUPS[b[2]].col); by -= 32.0

func _ammo(W: float, H: float, r: Robot) -> void:
	var w := r.weapon(); tilt(Vector2(W - 314, H - 130), -0.030); panel(Rect2(0, 0, 280, 96)); var x := 264.0
	if r.cur == "mallet": text(Vector2(x, 32), "H-90 MALLET", 18, INK, 2, bold); text(Vector2(x, 74), "BONK", 36, P.hot, 2, wide); draw_set_transform(Vector2.ZERO); return
	var s: Dictionary = r.slots[r.cur]; var low: bool = s.mag <= w.mag * 0.25
	var rw := text(Vector2(x, 32), "/ %d" % s.res if w.slot != "heavy" else "/ --", 17, DIM, 2); rw += text(Vector2(x - rw - 6, 32), str(s.mag), 28, P.hot if low else INK, 2, bold) + 6; text(Vector2(x - rw - 8, 32), String(w.name).to_upper() + " //", 16, INK, 2, bold)
	var heat := clampf(r.bloom / 3.0 + (0.12 if r.fire else 0.0), 0.0, 1.0); text(Vector2(14, 56), "[AUTO]" if w.auto else "[SEMI]", 13, INK, 0, bold); var f := Vector2(76, 51); draw_colored_polygon(PackedVector2Array([f + Vector2(0, -7), f + Vector2(4, -1), f + Vector2(3, 5), f + Vector2(-3, 5), f + Vector2(-4, 0), f + Vector2(-1.5, -2)]), Color("ff8a3a"))
	draw_rect(Rect2(88, 45, x - 88, 11), Style.soft(INK, 0.10)); draw_rect(Rect2(88, 45, x - 88, 11), Style.soft(INK, 0.30), false, 1.0); var L: float = (x - 90) * s.mag / float(w.mag); var c0 := Color("ff5a26"); var c1 := Color("ffc24a").lerp(Color("ff5a26"), heat); draw_polygon(PackedVector2Array([Vector2(89, 46), Vector2(89 + L, 46), Vector2(89 + L, 55), Vector2(89, 55)]), PackedColorArray([c0, c1, c1, c0])) if L > 1.0 else null
	text(Vector2(x, 78), "[%s] %s (%d)" % [key("throw"), "PULSE GRENADE" if r.loadout.mun == "stun" else "FRAG GRENADE", r.mun], 13, INK if r.mun > 0 else DIM, 2)
	var o: Dictionary = r.slots["side" if r.cur == "main" else "main"]; text(Vector2(14, 78), "[%s]" % key("swap"), 13, DIM); text(Vector2(14, 92), "", 13)
	draw_set_transform(Vector2.ZERO); text(Vector2(W - 50, H - 140), String(Defs.WEAPONS[o.id].name).to_upper(), 13, Style.soft(DIM, 0.8), 2)
	if r.near: text(Vector2(size.x / 2, H / 2 + 124), "%s   Swap %s for %s" % [key("interact"), w.name, Defs.WEAPONS[r.near.gun.id if r.near.kind == "gun" else r.near.kind].name], 19, P.pop, 1, bold)
	if low and s.res > 0 and r.reload_t <= 0.0: text(Vector2(size.x / 2, H / 2 + 92), "%s to reload" % key("reload"), 17, INK, 1)

func _radar(c: Vector2, r: Robot) -> void: # the chart sits underneath; this draws what moves
	var R := chart.size.x * 0.5; var reach := 38.0 + r.lvl("perception") * 14.0; var f3 := -r.aim_basis.z; var m: ShaderMaterial = chart.material
	if game.arena.kind == "terrain": var s: float = game.arena.cfg.size; m.set_shader_parameter("at", Vector2(r.global_position.x, r.global_position.z) / s + Vector2(0.5, 0.5)); m.set_shader_parameter("turn", atan2(f3.x, -f3.z)); m.set_shader_parameter("span", reach / s)
	draw_arc(c, R, 0, TAU, 64, Style.soft(INK, 0.75), 1.6, true); draw_arc(c, R + 4, 0, TAU, 64, Color(0, 0, 0, 0.35), 5.0, true); draw_line(c - Vector2(R, 0), c + Vector2(R, 0), Style.soft(INK, 0.10), 1); draw_line(c - Vector2(0, R), c + Vector2(0, R), Style.soft(INK, 0.10), 1); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R - 9), c + Vector2(5, -R - 1), c + Vector2(-5, -R - 1)]), INK)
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
	_pin(Vector2(c.x - R + 6, c.y + R + 21), 6.0); text(Vector2(c.x - R + 18, c.y + R + 26), "MAIN: " + ("BONK EVERYONE" if game.mallet else ("SCRAP THE MOST ROBOTS" if game.ffa else "SCRAP %s TEAM" % String(Defs.TEAM_NAME[1 - r.team]).to_upper())), 14, P.pop, 0, bold); text(Vector2(c.x - R + 18, c.y + R + 44), "[%s] SCOREBOARD" % key("board"), 13, DIM)

func _board(c: Vector2, W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.06, 0.05, 0.80)); var over: bool = game.state in ["over", "done"]; var top := 184.0
	Style.panes(self, Vector2(c.x, 150), 150, 700, PI * 1.06, PI * 1.94, 13, ["2f8f83", "d99a3c", "6f9a44", "b8553a", "3d6fa0"] if solar else ["2f7f93", "8a96a0", "3d6fa0", "b8703a", "4f8a8a"], 0.10, Style.soft(P.line, 0.12))
	text(Vector2(c.x + 3, 118), (game.headline if over else game.arena.cfg.name).to_upper(), 40, INK, 1, wide); for s: float in [-1.0, 1.0]: Style.vine(self, Vector2(c.x + s * 20, 142), Vector2(s, 0), 230, Style.soft(P.line, 0.9), 8, 12.0)
	var row := func(r: Robot, x: float, w: float, y: float):
		if r == game.player: draw_colored_polygon(Style.slab(Rect2(x, y - 25, w, 34), 6), Style.soft(P.line, 0.22))
		draw_line(Vector2(x + 6, y + 10), Vector2(x + w - 6, y + 10), Style.soft(P.line, 0.12), 1.0)
		text(Vector2(x + 18, y), r.callsign, 20, INK if r.alive else DIM); text(Vector2(x + w - 92, y), str(r.kills), 21, INK, 2, bold); text(Vector2(x + w - 20, y), str(r.deaths), 20, DIM, 2)
	if game.ffa:
		var x := c.x - 300; text(Vector2(x + 508, top + 24), "KILLS", 14, DIM, 2); text(Vector2(x + 580, top + 24), "LOST", 14, DIM, 2); var y := top + 60
		for r: Robot in game.ranking(): row.call(r, x, 600.0, y); y += 36
	else:
		for t in 2:
			var x := c.x - 470 if t == 0 else c.x + 20; var q := Style.slab(Rect2(x, top - 8, 450, 46), 10); draw_colored_polygon(q, Color(Defs.TEAM_COL[t], 0.42)); draw_polyline(Style.loop(q), Style.soft(P.line, 0.5), 1.4, true); text(Vector2(x + 22, top + 24), Defs.TEAM_NAME[t], 24, INK, 0, wide); text(Vector2(x + 428, top + 24), "%d kills, %d rounds" % [game.team_kills[t], game.team_wins[t]], 18, INK, 2)
			var y := top + 72
			for r: Robot in game.ranking(): if r.team == t: row.call(r, x, 450.0, y); y += 36
	if over:
		text(Vector2(c.x, H - 112), "+%d XP this match  ·  +%d tokens" % [game.xp_match, game.tokens_match], 22, P.pop, 1, bold)
		text(Vector2(c.x, H - 76), ("Press %s to return to the garage" % ("A" if Game.pad else "Space")) if game.state == "done" else "Next arena in %d" % ceili(maxf(0, game.clock)), 19, INK, 1)
