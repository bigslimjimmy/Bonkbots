class_name Hud extends Control
## Everything the pilot sees on top of the video link: read-outs of a terminal, drawn by hand in the visor's colour. What follows the eye (the marks
## in the middle, whoever is in sight) is drawn anew every frame; the rest are panes of their own, that are drawn again when what they show changes.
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
var xeno := false            # a Xenobot sees another instrument: grown, violet, everything at the left
var look := "rig"            # how an Anthrobot has its own laid out, see dials.gd
var _met := {}               # who has come into sight: robot -> [seconds in sight, seen at the last look]
var part := ""               # which pane this is; empty is the one that draws the middle and keeps the others
var _panes := {}
var _turns := {}
var _heavies: Array = []     # the heavy weapons lying about, and the nearest of them
var _near: Node3D
var _near_d := 1e9
var _shows: Variant          # what a pane showed when it was last drawn
var _kept := 0.0             # and how long ago that was
const FOE := Color("ff5a4a")
var _below := 58.0
var _small := {}             # what is carried about: marks on the chart, names over heads
var _stamp := 0
const PANES := ["tags", "cross", "rings", "ticks", "sweep", "N", "E", "S", "W", "pips", "top", "feed", "status", "ammo", "toasts"] # from back to front
const SMALL := 16
const RUBBISH := "#%&$*/<>=+?!0101░▒▓█"

func _ready() -> void:
	size = get_viewport_rect().size; get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size); mouse_filter = MOUSE_FILTER_IGNORE # its parent, the glass, has no size of its own
	if part != "": set_process(false); set_physics_process(false); return
	chart = ColorRect.new(); chart.mouse_filter = MOUSE_FILTER_IGNORE; chart.show_behind_parent = true; chart.size = Vector2(148, 148); var m := ShaderMaterial.new(); m.shader = load("res://shaders/chart.gdshader"); chart.material = m; add_child(chart)
	for k: String in PANES:
		var h := Hud.new(); h.part = k; h.game = game; h.chart = chart; h.visible = false; h.show_behind_parent = k in ["tags", "cross"]; _panes[k] = h
		if k in ["ticks", "sweep"]: _turns[k] = Node2D.new(); add_child(_turns[k]); _turns[k].add_child(h) # a Control that is turned is drawn anew each time
		else: add_child(h)

func _process(d: float) -> void:
	xeno = game != null and game.player != null and game.player.build.get("kind", "anthro") == "xeno"; look = "grown" if xeno else String(Game.data.set.get("hud", "rig")); chart.size = Vector2.ONE * {"grown": 132.0, "arcs": 136.0, "tube": 122.0}.get(look, 148.0); chart.position = {"grown": Vector2(size.x - 206.0, 78.0), "arcs": Vector2(108, size.y - 200.0), "tube": Vector2(70, size.y - 196.0)}.get(look, Vector2(72, 66))
	_age += d; queue_redraw(); chart.visible = game != null and game.player != null and game.arena != null and game.player.alive and game.state in ["intro", "live"] and not board
	if game and game.arena and _seen != game.arena.cfg.id: _arrive()
	for e: Array in _log: e[2] += d
	for e: Variant in _met: _met[e] += d
	_log = _log.filter(func(e: Array) -> bool: return e[2] < 4.5)
	if game and game.player: _watch(game.player, d); _keep(d)

## Decides which panes have to be drawn again. Each is told by what it shows, and to be on the safe side they are anyway every half second or so.
func _keep(d: float) -> void:
	var r := game.player; var up_: bool = not board and not game.state in ["loading", "over", "done"] and game.arena != null; var on: bool = up_ and r.alive
	if not up_: for k: String in PANES: _panes[k].visible = false
	if not up_: return
	var c := chart.position + chart.size * 0.5; var R := chart.size.x * 0.5; var hd := _heading(-r.pilot.frame().z, r); _heavies = game.get_heavies(); _near = null; _near_d = 1e9
	for it: Node3D in _heavies: var l := it.global_position.distance_to(r.global_position); if l < _near_d: _near_d = l; _near = it
	var any := [look, P.line, size, Game.pad, Game.data.set.layout, int(_age * 11.0) if wear * 0.10 + hit * 0.30 >= 0.02 else -1] # what all of them go by
	_pane("rings", on, d, [look, P.line]); _pane("ticks", on and not xeno, d, [look, P.line]); _pane("sweep", on, d, [look, P.line]); _pane("pips", on, d, [look, P.line]); _pane("tags", on, d, [look, P.line])
	_panes.rings.position = c; _turns.ticks.position = c; _turns.ticks.rotation = -hd; _turns.sweep.position = c; _turns.sweep.rotation = fmod(_age * 1.6, TAU)
	for k in 4: var n := "NESW"[k]; _pane(n, on, d, [look, P.line]); _panes[n].position = c + Vector2.from_angle(k * PI / 2 - PI / 2 - hd) * (R - 11 if xeno else R + 17)
	_pane("top", up_, d, [any, _top_key(r)]); _pane("feed", up_, d, [any, game.feed.map(func(f: Dictionary) -> Array: return [f.verb, f.a, f.b, int(clampf(f.t, 0, 1) * 30.0)])]); _pane("toasts", up_, d, [any, game.toasts.map(func(t: Dictionary) -> Array: return [t.text, t.sub, t.col, int(clampf(t.t * 3.0, 0, 1) * 30.0)])])
	if on: _pane("status", on, d, [any, _status_key(r)]); _pane("ammo", on, d, [any, _ammo_key(r)]); _pane("cross", _scoped(r) or not r.duel.on(), d, [any, _cross_key(r, r.pilot)]); _chart(c, r); _names(r, any[5])
	else: for k: String in ["status", "ammo", "cross"]: _panes[k].visible = false
	for k: String in _small: for h: Hud in _small[k]: if h.visible and h._stamp != Engine.get_process_frames(): h.visible = false
func _pane(k: String, on: bool, d: float, shows: Variant) -> void:
	var h: Hud = _panes[k]; h._kept += d; if h.visible != on: h.visible = on; h._shows = null
	if not on or (shows != null and h._shows == shows and (shows[0] is String or h._kept < 0.5 + 0.037 * h.get_index())): return # not all of them in the same frame
	h._kept = 0.0; h._log = _log; h._met = _met; h._near = _near; h._near_d = _near_d; h._range = _range; h._below = _below; _tell(h, shows)
func _tell(h: Hud, shows: Array) -> void: h._shows = shows; h.P = P; h.INK = INK; h.DIM = DIM; h.xeno = xeno; h.look = look; h._age = _age; h.wear = wear; h.hit = hit; h.queue_redraw()
## Something small that moves about: drawn once, and then only carried. i: its place among its kind.
func _carry(k: String, i: int, at: Vector2, shows: Array) -> void:
	var L: Array = _small.get_or_add(k, [])
	while L.size() <= i: var n := Hud.new(); n.part = k; n.game = game; n.chart = chart; _panes["tags" if k == "tag" else "pips"].add_child(n); n.rotation = 0.0 if k == "tag" else 0.0001; L.append(n) # turned by nothing worth mentioning: only what stands straight is rounded to whole points
	var h: Hud = L[i]; h._stamp = Engine.get_process_frames(); h.position = at; if not h.visible: h.visible = true
	if h._shows != shows: _tell(h, shows)

func _top_key(r: Robot) -> Array:
	var foe := 0; for e: Variant in _met: if is_instance_valid(e) and (e as Robot).alive: foe |= 2 if (e as Robot).build.get("kind", "anthro") == "xeno" else 1
	return [game.state, ceili(maxf(0.0, game.clock)), game.team_kills.duplicate(), game.team_wins.duplicate(), game.robots.map(func(o: Robot) -> int: return o.kills * 1000 + o.deaths) if game.ffa else [], int(_near_d) if _near else -1, _near.get_meta("kind") if _near else "", foe, game.round_no, _big(game.watching), 0 if game.link == null else Net.ping(1 if not game.host else (Net.peers.keys()[0] if Net.peers.size() else 0)), fmod(_age, 1.2) < 0.8, _age < 14.0, game.mallet, game.ffa, r.pilot.third(), Game.pad]
func _status_key(r: Robot) -> Array:
	var W: float = {"grown": 160.0, "arcs": 352.0, "tube": 88.0}.get(look, 268.0) # how long the longest gauge is: less than a point's worth of change doesn't show
	var k := r.hull / r.hull_max; var bad := k <= 0.3 or r.shield <= 0.0 or r.stun_t > 0.0 or r.maimed()
	return [r.kits, r.leg_code() * 3 + r.arm_code(), int(r.kit_t * 40.0), r.dash_wait > 0.0, int(r.dashes * 10.0), ceili(r.hull), roundi(k * W), roundi(r.shield), roundi(r.shield / maxf(1.0, r.shield_max) * W), r.hurt_t > Defs.SHIELD_WAIT and r.shield < r.shield_max, roundi(r.band / r.band_max * 268.0), k > 0.6, k > 0.3, r.tactic_id(), r.stun_t > 0.0, r.lost >= 0, bad and fmod(_age, 0.5) < 0.28, r.sd_used, game.mallet, r.mun, r.duel.on(), int(r.light_t * 17.0), int(r.boost_t * 17.0), int(r.jump_t * 17.0), int(r.over_t * 33.0), _log.map(func(q: Array) -> Array: return [q[0], mini(int(q[2] * 60.0), String(q[0]).length()), int(minf(1.0, (4.5 - q[2]) * 1.5) * 30.0)])]
func _ammo_key(r: Robot) -> Array:
	var s: Dictionary = r.slots.get(r.cur, {}); var b: Dictionary = r.slots.get("side" if r.cur == "main" else "main", {}); var few: bool = r.cur != "mallet" and s.get("mag", 0) <= maxi(1, int(r.weapon().get("mag", 1))) * 0.25; var k := r.hull / maxf(r.hull_max, 1.0)
	return [r.leg_code() * 3 + r.arm_code(), r.kits if r.maimed() else 0, int(r.kit_t * 60.0), r.maimed() and fmod(_age, 0.6) < 0.40, r.cur, s.get("id", ""), s.get("make", ""), s.get("mag", 0), s.get("res", 0), int(r.reload_t * 200.0), b.get("id", ""), b.get("make", ""), r.mun, r.loadout.get("mun", ""), r.near.get("kind", ""), r.near.get("gun", {}).get("id", ""), r.near.get("gun", {}).get("make", ""), few and fmod(_age, 0.4) < 0.26, few and fmod(_age, 0.6) < 0.36, k > 0.6, k > 0.3]

func _scoped(r: Robot) -> bool: return r.sight() == "scope" and r.pilot._ads > 0.75 and not r.pilot._out
func _open(r: Robot, p: Pilot) -> float: var w := r.weapon(); return 6.0 + tan(deg_to_rad(lerpf(w.spread, w.ads, p._ads) + r.bloom * (0.5 if r.ads else 1.0))) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5 # how far the marks stand open, in points
func _see(id: String, p: Pilot) -> float: return 1.0 if id in ["missile", "minigun"] or p._out else 1.0 - smoothstep(0.15, 0.55, p._ads) # a gun with a sight is aimed by it: the marks go as it comes up. Two of the heavies have none
func _cross_key(r: Robot, p: Pilot) -> Array:
	var id := r.weapon_id(); var far := int(_range) if _range > 0.0 and game.state == "live" else -1
	if _scoped(r): return ["scope", p.on_target, "%.1f" % r.zoom(), int(_range) if _range > 0.0 else -1]
	var see := _see(id, p); var glassed := see <= 0.0 and p.through_glass(); if glassed: _below = p.below_glass()
	return [id, p.on_target, p._ads < 0.5, roundi(see * 40.0), glassed, roundi(_below) if glassed else 0, roundi(_open(r, p) * 4.0) if see > 0.0 else 0, far, int(r.reload_t / r.weapon().reload * 240.0) if r.reload_t > 0.0 else -1]

## The visor glows in another color from now on.
func retune() -> void: if game and game.arena: P = Style.palette(Style.tint(_seen)); INK = P.ink; DIM = P.dim; (chart.material as ShaderMaterial).set_shader_parameter("line", P.line); (chart.material as ShaderMaterial).set_shader_parameter("back", Color(P.panel, 0.72))

func _arrive() -> void: # new world: its colour, and a survey of its ground
	var a := game.arena; _seen = a.cfg.id; _age = 0.0; P = Style.palette(Style.tint(_seen)); INK = P.ink; DIM = P.dim
	var m: ShaderMaterial = chart.material; m.set_shader_parameter("line", P.line); m.set_shader_parameter("back", Color(P.panel, 0.72)); m.set_shader_parameter("flat_", 1.0 if a.kind == "terrain" else 0.0); m.set_shader_parameter("water", float(a.cfg.get("water", -99.0)))
	m.set_shader_parameter("wet", Color(0.3, 0.8, 0.8, 0.5) if a.isles == null else Color(P.panel.darkened(0.6), 0.0)); if a.isles: m.set_shader_parameter("flat_", 1.0); m.set_shader_parameter("water", -40.0)
	if a.kind == "terrain" or a.isles:
		var n := 128 if a.isles == null else 256; var im := Image.create(n, n, false, Image.FORMAT_RF); var s: float = a.cfg.size
		for y in n: for x in n: im.set_pixel(x, y, Color(a.height((x / float(n - 1) - 0.5) * s, (y / float(n - 1) - 0.5) * s), 0, 0))
		m.set_shader_parameter("land", ImageTexture.create_from_image(im))

## The robot's own log, down the left side: what it lost, what it found, what stopped working.
func say(t: String, col := Color.TRANSPARENT) -> void: _log.append([t, col if col.a > 0.0 else P.line, 0.0]); if _log.size() > 5: _log.pop_front()
func _watch(r: Robot, d: float) -> void:
	if not r.alive or game.state != "live": _was = {}; _up = 0.0; return
	_up += d; var now := {hull = r.hull, up = r.shield > 0.0, full = r.shield >= r.shield_max, jam = r.stun_t > 0.0, light = r.light_t > 0.0, boost = r.boost_t > 0.0, jump = r.jump_t > 0.0, over = r.over_t > 0.0, leg = r.leg_code() > 0, legs = r.leg_code() > 2, arm = r.armless, arms = r.handless, kits = r.kits}
	if _was.is_empty(): _log.clear(); say("LINK UP // %s" % String(Defs.KINDS[r.build.kind].name).to_upper())
	else:
		if _was.up and not now.up: say("SHIELD DOWN", P.hot)
		if now.full and not _was.full: say("SHIELD RESTORED", P.ok)
		var tenth := int(now.hull / r.hull_max * 5.0); if tenth < int(_was.hull / r.hull_max * 5.0): say("HULL BREACH // %d%%" % ceili(now.hull / r.hull_max * 100.0), P.hot if tenth < 2 else P.pop)
		if now.hull > _was.hull + 3.0: say("HULL MENDING // %d%%" % ceili(now.hull / r.hull_max * 100.0), P.ok)
		for e: Array in [["jam", "LINK JAMMED", P.hot], ["leg", "ACTUATOR LOST // LEG", P.hot], ["legs", "ACTUATORS LOST // BOTH LEGS", P.hot], ["arm", "ACTUATOR LOST // LEFT ARM", P.hot], ["arms", "ACTUATORS LOST // BOTH ARMS", P.hot], ["light", "LIGHT-SIGHT ON", P.ok], ["boost", "BOOSTER ON", P.ok], ["jump", "JUMP PACK ON", P.ok], ["over", "OVERCLOCKED", P.ok]]: if now[e[0]] and not _was[e[0]]: say(e[1], e[2])
	_was = now

func _physics_process(_d: float) -> void: # rangefinder
	if game == null or game.player == null or not game.player.alive or game.arena == null or Engine.get_physics_frames() % 5: return
	var c := game.player.pilot.cam; var o := c.global_position; var q := PhysicsRayQueryParameters3D.create(o, o - c.global_basis.z * 600.0, 3); q.exclude = [game.player.get_rid()]; var sp := c.get_world_3d().direct_space_state; var h := sp.intersect_ray(q); _range = o.distance_to(h.position) if h else -1.0
	var seen := {} # who is in plain sight
	for e: Robot in game.robots:
		if not e.alive or not e.visible or not game.player.enemy_of(e) or c.is_position_behind(e.chest()) or o.distance_to(e.chest()) > 90.0 or not Rect2(60, 60, size.x - 120, size.y - 120).has_point(c.unproject_position(e.chest())): continue
		var w := PhysicsRayQueryParameters3D.create(o, e.chest(), 1); if sp.intersect_ray(w).is_empty(): seen[e] = float(_met.get(e, 0.0))
	_met = seen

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
	match part:
		"": pass
		"tags": return
		"cross": _cross(c, r, p); return
		"top": _top(W, r); return
		"feed": _feed(W); return
		"status": _status(H, r); return
		"ammo": _ammo(W, H, r); return
		"toasts": _toasts(c, H); return
		_: _radar(chart.position + chart.size * 0.5, r); return
	if game.state == "loading":
		_load_page(c); return
	if game.state in ["over", "done"] or board: _board(c, W, H); return
	var on := r.alive and game.state in ["intro", "live"]
	if on: _tags(r, p); _aim(c, r, p)
	if on: _callouts(p)
	if game.state == "intro": _intro(c, W); _sights(p)
	if on:
		for h: Dictionary in p.hurts:
			var l: Vector3 = p.frame().inverse() * -h.dir; var a := atan2(l.x, -l.z) - PI / 2
			draw_arc(c, 150, a - 0.28, a + 0.28, 14, Color(1, 0.30, 0.2, minf(1.0, h.t)), 8, true); draw_arc(c, 162, a - 0.20, a + 0.20, 12, Color(1, 0.30, 0.2, minf(1.0, h.t) * 0.5), 2, true)
		if r.sd_hold > 0.0 or r.sd_fuse > 0.0: text(c + Vector2(0, 140), "SELF-DESTRUCT", 32, P.hot, 1, wide); bar(c + Vector2(-130, 153), Vector2(260, 9), r.sd_hold / 0.7 if r.sd_fuse < 0.0 else 1.0, P.hot)
		if r.stun_t > 0.0: text(c + Vector2(0, -90), "[ LINK JAMMED ]", 26, Color("d8b0ff"), 1, wide)
		elif r.slow_t > 0.0: text(c + Vector2(0, -90), "[ CLOCK SLOWED ]", 22, Color("d8b0ff"), 1, wide)
	elif game.state == "live":
		var left := maxf(0.0, r.respawn_t); text(Vector2(c.x, 236), "SIGNAL LOST", 60, P.hot, 1, wide)
		if r.nemesis and r.nemesis != r: text(Vector2(c.x, 272), "> SCRAPPED BY %s" % r.nemesis.callsign.to_upper(), 24, INK, 1, bold)
		text(Vector2(c.x, H - 128), "> SHIPPING NEW ROBOT // %d" % ceili(left) if not game.choosing else "> THE WORKS IS WAITING FOR YOU", 24, INK, 1, bold); text(Vector2(c.x, H - 82), "[%s] CHANGE LOADOUT" % key("swap").to_upper(), 19, P.pop, 1, bold); Style.cells(self, Vector2(c.x - 170, H - 112), Vector2(340, 8), 1.0 - left / maxf(0.1, 3.0), P.line, 24)

func _toasts(c: Vector2, H: float) -> void:
	var y := H * 0.31
	for t: Dictionary in game.toasts:
		var col: Color = t.col; col.a = clampf(t.t * 3.0, 0, 1); var sub := INK; sub.a = col.a
		_shade(Vector2(c.x, y - 11.0 + (12.0 if t.sub else 0.0)), Vector2(maxf(bold.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x, font.get_string_size(t.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) * 0.5 + 90.0, 34.0 if t.sub else 22.0), 0.5 * col.a)
		text(Vector2(c.x, y), t.text, 32, col, 1, bold); y -= 26 if t.sub else 0
		if t.sub: text(Vector2(c.x, y + 50), t.sub, 20, sub, 1)
		y -= 42

## A soft dark patch behind words that have to be read in front of a bright sky.
func _shade(c: Vector2, h: Vector2, a: float) -> void:
	var on := Color(P.dark, a); var off := Color(P.dark, 0.0); var L := h.x; var m := L * 0.45; var y := h.y; var e := y * 0.35
	for q: Array in [[-L, -m, off, on], [-m, m, on, on], [m, L, on, off]]:
		draw_polygon(PackedVector2Array([c + Vector2(q[0], -y + e), c + Vector2(q[1], -y + e), c + Vector2(q[1], y - e), c + Vector2(q[0], y - e)]), PackedColorArray([q[2], q[3], q[3], q[2]]))
		for s: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([c + Vector2(q[0], s * (y - e)), c + Vector2(q[1], s * (y - e)), c + Vector2(q[1], s * y), c + Vector2(q[0], s * y)]), PackedColorArray([q[2], q[3], off, off]))

## Heading of a direction, a turn being two pi and north nought.
func _heading(v: Vector3, r: Robot) -> float:
	var up := r.up; var n := Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP; n = (n - up * n.dot(up)).normalized(); return atan2(v.dot(n.cross(up)), v.dot(n))

## Score and clock in the plate at the top, what kind of trouble one is in at the top corner, and what to do at the bottom.
func _top(W: float, r: Robot) -> void:
	var x := W * 0.5; var y := 44.0 if xeno else 42.0; var t := int(ceilf(maxf(0, game.clock))) if game.state == "live" else (int(game.rules.minutes * 60) if game.state == "intro" else 0); var last := t <= 10 and game.state == "live"
	if look == "arcs": draw_set_transform(Vector2(x * 0.30, -3), 0.0, Vector2(0.70, 0.70))
	elif look == "tube": draw_set_transform(Vector2(166.0 - x * 0.66, 58), 0.0, Vector2(0.66, 0.66))
	if xeno: for s: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([Vector2(x, 20), Vector2(x + s * 110, 22), Vector2(x + s * 158, 36), Vector2(x + s * 118, 56), Vector2(x, 62)]), PackedColorArray([Style.soft(P.panel, 1.2), P.panel, Style.soft(P.panel, 0.0), P.panel, Style.soft(P.panel, 1.2)]))
	text(Vector2(x, y + 2), "%d:%02d" % [t / 60, t % 60], 34, P.hot if last else INK, 1, bold)
	if game.ffa:
		var l := game.ranking(); var lead: Robot = l[0]
		if lead == r and l.size() > 1: lead = l[1]
		for e: Array in [[-94.0, r, INK, "YOU"], [94.0, lead, P.pop, lead.callsign.to_upper().left(6)]]: text(Vector2(x + e[0], y - 6), "%02d" % e[1].kills, 25, e[2], 1, bold); text(Vector2(x + e[0], y + 9), e[3], 13, DIM, 1)
	else:
		for i in 2: # red is a diamond and blue a block, so nobody needs the colours to tell them apart
			var s := i * 2.0 - 1.0; var col: Color = Defs.TEAM_COL[i].lightened(0.32); text(Vector2(x + s * 82, y), "%02d" % game.team_kills[i], 28, col, 1, bold); badge(Vector2(x + s * 116, y - 9), i, 6.5, col); var n := int(game.rules.rounds / 2) + 1
			for k in n: draw_rect(Rect2(x + s * 82 + (k - n * 0.5) * 11 + 1, y + 6, 9, 4), col if k < game.team_wins[i] else Style.soft(col, 0.28))
	draw_set_transform(Vector2.ZERO)
	if is_instance_valid(_near) and game.state == "live": # the heavy weapons lying about are what everyone runs for
		var s := "%dm %s" % [_near_d, String(Defs.WEAPONS[_near.get_meta("kind")].name).to_upper()]; var yy: float = {"arcs": 64.0, "tube": 104.0}.get(look, 86.0); var w := text(Vector2(x + 10, yy), s, 15, Style.soft(P.pop, 0.9), 1, bold); _pin(Vector2(x - w * 0.5 - 4, yy - 5))
	var foe := false; for e: Variant in _met: foe = foe or (is_instance_valid(e) and (e as Robot).alive)
	var al := 0 if xeno else 2; var X := 118.0 if xeno else W - 74.0; var Y := 84.0
	if foe: text(Vector2(X, Y), "THREAT DETECTED:", 14, DIM, al); text(Vector2(X, Y + 19), _force(), 18, Color("ffb0a4"), al, bold)
	else: text(Vector2(X, Y), "ROUND %d/%d" % [game.round_no, game.rules.rounds], 14, DIM, al); text(Vector2(X, Y + 19), ("LIVE" if game.link == null else "PING %d" % Net.ping(1 if not game.host else (Net.peers.keys()[0] if Net.peers.size() else 0))) + " // %s WATCHING" % _big(game.watching), 15, INK, al)
	if fmod(_age, 1.2) < 0.8: draw_circle(Vector2(X - (10.0 if xeno else -10.0), Y - 5), 3.0, FOE)
	var other := "FIRST PERSON" if r.pilot.third() else "THIRD PERSON"
	var goal := String(Defs.MELEE[r.bat()].shout) + " EVERYONE" if game.mallet else ("BONK EVERYONE OFF THE EDGE" if game.rockets else "SCRAP THE MOST ROBOTS" if game.ffa else "SCRAP %s TEAM" % String(Defs.TEAM_NAME[1 - r.team]).to_upper())
	if game.state == "live" and _age < 14.0: text(Vector2(x, size.y - (62.0 if look == "tube" else 40.0)), "[%s] %s" % [key("view").to_upper(), other], 15, Style.soft(INK, 0.85), 1, bold)
	text(Vector2(x, size.y - {"grown": 18.0, "arcs": 9.0, "tube": 36.0}.get(look, 11.0)), goal if game.state == "live" and _age < 14.0 else ("HUD V1.0 // " if look == "tube" else "") + "[%s] %s // [%s] SCORES" % [key("view").to_upper(), other, Game.label("board", true).to_upper()], 13 if look == "arcs" else 15, Style.soft(INK, 0.9), 1, bold)

func _force() -> String: # what one is up against
	var k := {}; for e: Variant in _met: if is_instance_valid(e): k[(e as Robot).build.get("kind", "anthro")] = true
	return "MIXED FORCE" if k.size() > 1 else ("XENO-FORCE" if k.has("xeno") else "ANTHRO-FORCE")

## A label for whoever has just walked into sight, and for whoever one is looking at. Nothing marks what cannot be seen.
func _callouts(p: Pilot) -> void:
	if game.state != "live": return
	for e: Variant in _met:
		if not is_instance_valid(e) or not (e as Robot).alive or game.player.duel.foe == e: continue # whoever one is locked on to has a name already
		var o: Robot = e; if game.link != null and o.pid != 0: continue # a friend is called by name, see _names
		var head := o.global_position + o.up * 1.95; if p.cam.is_position_behind(head): continue
		var s := p.cam.unproject_position(head); var a := clampf(3.2 - float(_met[e]), 0.0, 1.0); if s.distance_to(size * 0.5) < 90.0 and p._ads < 0.5: a = 1.0
		if a <= 0.0: continue
		var k: String = o.build.get("kind", "anthro"); var col := Style.soft(Color("ff8a78"), a); var d := head.distance_to(p.cam.global_position); var up := clampf(500.0 / maxf(d, 4.0), 14.0, 60.0); var set_: String = String(Defs.SETS[o.look_def.get("torso", "base")].name).to_upper() if Defs.SETS.has(o.look_def.get("torso", "base")) else "UNIT"
		if xeno: # an eye in a ring, two short lines
			var q := s + Vector2(-34, -up); draw_circle(q, 9.0, Style.soft(col, 0.28), true, -1, true); draw_arc(q, 9.0, 0, TAU, 24, col, 1.6, true); draw_circle(q, 3.4, col, true, -1, true); draw_polyline(PackedVector2Array([s + Vector2(-2, -6), s + Vector2(-10, -up + 10), q + Vector2(10, 4)]), Style.soft(col, 0.6), 1.2, true)
			text(q + Vector2(15, -2), "%s-UNIT" % k.to_upper(), 14, col, 0, bold); text(q + Vector2(15, 12), "DETECTED", 14, col, 0, bold)
		else:
			var q := s + Vector2(26, -up); var t := "%sBOT - %s" % [k.to_upper(), set_]; var w := Style.wide(bold, t, 14); draw_polyline(PackedVector2Array([s + Vector2(2, -4), q, q + Vector2(w + 6, 0)]), Style.soft(Color("ff5a4a"), a * 0.85), 1.3, true); text(q + Vector2(5, -5), t, 14, Style.soft(INK, a), 0, bold)

## A team's sign: a diamond for red, a block for blue.
func badge(q: Vector2, team: int, k: float, col: Color) -> void:
	if team == 0: draw_colored_polygon(PackedVector2Array([q + Vector2(0, -k * 1.3), q + Vector2(k * 1.1, 0), q + Vector2(0, k * 1.3), q + Vector2(-k * 1.1, 0)]), col)
	else: draw_rect(Rect2(q - Vector2(k, k) * 0.92, Vector2(k, k) * 1.84), col)

static var HEX := PackedVector2Array(range(7).map(func(i: int) -> Vector2: return Vector2.from_angle(i * TAU / 6 + PI / 6) * 6.0))
func _pin(q: Vector2) -> void: draw_set_transform(q); draw_polyline(HEX, P.pop, 1.4, true); draw_line(Vector2(0, -2.4), Vector2(0, 0.6), P.pop, 1.6); draw_circle(Vector2(0, 2.7), 0.9, P.pop); draw_set_transform(Vector2.ZERO)

func _big(n: float) -> String: return "%.1fM" % (n / 1e6) if n >= 1e6 else "%dK" % int(n / 1000)

func _feed(W: float) -> void:
	var y := 276.0 if xeno else 140.0
	for f: Dictionary in game.feed:
		var a := clampf(f.t, 0, 1); var x := W - 84.0; var verb := String(f.verb).to_upper(); var A := String(f.a).to_upper(); var B := String(f.b).to_upper(); var bw := Style.wide(font, B + " " + verb if f.own else A + " " + verb + " " + B, 17)
		draw_rect(Rect2(x - bw - 10, y - 17, bw + 18, 23), Style.soft(P.panel, 0.85 * a)); if f.mine: draw_rect(Rect2(x - bw - 14, y - 17, 4, 23), Style.soft(P.line, a))
		var c1 := team_col(f.at); var c2 := team_col(f.bt); c1.a = a; c2.a = a; var mid := DIM; mid.a = DIM.a * a
		if f.own: x -= text(Vector2(x, y), verb, 17, mid, 2) + 8.5; text(Vector2(x, y), B, 17, c2, 2, bold); y += 27; continue
		x -= text(Vector2(x, y), B, 17, c2, 2, bold) + 8.5; x -= text(Vector2(x, y), verb, 17, mid, 2) + 8.5; text(Vector2(x, y), A, 17, c1, 2, bold)
		y += 27

func _intro(c: Vector2, _W: float) -> void:
	if not game.aired: _place_name(c) # the broadcast has just said it
	text(Vector2(c.x, c.y + 140), str(ceili(game.clock)), 104, INK, 1, bold)
	if game.mallet: # what the hands have to know, before it starts
		var one := [["lock", "lock on"], ["light", String(Defs.MELEE[game.player.bat()].shout).to_lower()], ["heavy", "wind up"], ["guard", "guard, late = parry"], ["dodge", "dodge"]]; var two := [["", "locked on:"], ["draw", "aim the " + ("blade" if game.player.bat() == "sword" else "hammer")], ["poke", "thrust"]]
		for l: Array in [one, two]:
			var w := 0.0; for e: Array in l: w += (Style.wide(bold, key(e[0]).to_upper(), 19) + 7.0 if e[0] != "" else 0.0) + Style.wide(font, e[1], 19) + 27.0
			var x := c.x - (w - 27.0) * 0.5; var y := c.y + (184.0 if l == one else 214.0)
			for e: Array in l:
				if e[0] != "": x += text(Vector2(x, y), key(e[0]).to_upper(), 19, P.pop, 0, bold) + 7.0
				x += text(Vector2(x, y), e[1], 19, INK if e[0] != "" else DIM) + 27.0
func _place_name(c: Vector2) -> void:
	var note: String = game.arena.cfg.note; var nm: String = game.arena.cfg.name; var hw := maxf(maxf(300.0, Style.wide(wide, nm, 58) * 0.5 + 40.0), Style.wide(font, note, 21) * 0.5 + 40.0); var R := Rect2(c.x - hw, c.y - 200, hw * 2, 158); Style.frame(self, R, P, 1.0, 22.0)
	text(Vector2(c.x - Style.wide(wide, nm, 58) * 0.5, R.position.y + 58), typed(nm, _age - 0.2, 26.0), 58, INK, 0, wide); text(Vector2(c.x - Style.wide(font, note, 21) * 0.5, R.position.y + 92), typed(note, _age - 0.7, 70.0), 21, DIM)
	var k := (game.forced().to_upper() + "S ONLY" if game.forced() != "" else "MELEE ONLY") if game.mallet else String(Defs.MODES[clampi(int(game.rules.mode), 0, 2)]).to_upper() + (" // ALL %s" % String(Defs.STARTS[int(game.rules.start)][0]).to_upper() if game.start.has("main") else ""); var kw := Style.wide(bold, k, 21) + 26; draw_rect(Rect2(c.x - kw * 0.5, R.position.y + 113, kw, 28), P.hot if game.mallet or game.rockets else P.line); draw_string(bold, Vector2(c.x - kw * 0.5 + 13, R.position.y + 134), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, P.dark)

## Brackets round the moons while you wait.
func _sights(p: Pilot) -> void:
	for s: Array in game.arena.sights:
		var at: Vector3 = p.cam.global_position + s[0] * 900.0; if p.cam.is_position_behind(at): continue
		var q := p.cam.unproject_position(at); var R: float = clampf(tan(s[1]) / tan(deg_to_rad(p.cam.fov * 0.5)) * size.y * 0.5 * 0.8, 16.0, 120.0)
		if Rect2(size.x - 250 if xeno else 0.0, 0, 250, 270).grow(R).has_point(q) or Rect2(size.x * 0.5 - 380, 0, 760, 120).has_point(q): continue # not over the map or the clock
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

## What each gun shows from the hip. g is how far the shots can stray, in pixels: the marks open with it.
func _mark(c: Vector2, id: String, g: float, col: Color) -> void:
	var sh := Color(0, 0, 0, 0.35 * col.a); var ln := func(a: Vector2, b: Vector2, w := 1.6) -> void: draw_line(c + a, c + b, sh, w + 1.6, true); draw_line(c + a, c + b, col, w, true)
	if xeno and not Energy.is_one(id) and id != "sniper": # a ring that breathes, and two horns that close on the target
		for s: float in [-1.0, 1.0]:
			var R := maxf(g + 6.0, 16.0); for e: Array in [[sh, 3.6], [col, 1.7]]: draw_arc(c, R, PI * 0.5 - s * PI * 0.5 - 1.05, PI * 0.5 - s * PI * 0.5 + 1.05, 24, e[0], e[1], true); draw_arc(c, R + 7.0, PI * 0.5 - s * PI * 0.5 - 0.42, PI * 0.5 - s * PI * 0.5 + 0.42, 12, e[0], e[1] * 0.7, true)
			for q in 5: var d := Vector2.from_angle(PI * 0.5 - s * PI * 0.5 + (q - 2) * 0.40); draw_line(c + d * (R - 5.0), c + d * R, Style.soft(col, 0.8), 1.2, true)
			draw_polyline(PackedVector2Array([c + Vector2(s * 4, R + 2), c + Vector2(s * 11, R + 8), c + Vector2(s * 9, R + 1)]), col, 1.4, true)
		draw_arc(c, 5.0, 0, TAU, 18, sh, 3.2, true); draw_arc(c, 5.0, 0, TAU, 18, col, 1.4, true); draw_circle(c, 1.4, col, true, -1, true); return
	match id:
		"rifle", "lmg" when look == "tube": Dials.mark(self, c, g, col); return
		"rifle", "lmg" when look == "rig": # eight strokes, and brackets round them
			for q in 8: var d := Vector2.from_angle(q * PI / 4); ln.call(d * (g + (3.0 if q % 2 else 0.0)), d * (g + (10.0 if q % 2 else 13.0)), 1.5)
			var R := g + 22.0; var warm := Color("ff9a78").lerp(col, 0.25); for q in 4: var d := Vector2(1 if q % 2 else -1, 1 if q < 2 else -1); var e := PackedVector2Array([c + d * R - Vector2(d.x * 12, 0), c + d * R, c + d * R - Vector2(0, d.y * 12)]); draw_polyline(e, sh, 3.4); draw_polyline(e, warm, 1.7)
		"shotgun": for q in 4: var a := q * PI / 2; draw_arc(c, g, a + 0.35, a + PI / 2 - 0.35, 14, sh, 3.4, true); draw_arc(c, g, a + 0.35, a + PI / 2 - 0.35, 14, col, 1.7, true)
		"sniper": ln.call(Vector2(-7, 9), Vector2.ZERO); ln.call(Vector2(7, 9), Vector2.ZERO); ln.call(Vector2(0, 14), Vector2(0, 22))
		"smg", "machpistol": for a: float in [PI * 0.5, PI * 1.17, PI * 1.83]: var d := Vector2.from_angle(a); ln.call(d * g, d * (g + 10))
		"coil", "pulse", "thermal", "chrono", "gravity": Energy.mark(self, c, id, g, col); return
		"pistol", "magnum": for s: float in [-1.0, 1.0]: ln.call(Vector2(s * g, 0), Vector2(s * (g + 9), 0)); ln.call(Vector2(0, g), Vector2(0, g + 9)) if s > 0.0 else null
		_: for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: ln.call(d * g, d * (g + 15)); ln.call(d * (g + 15) - d.orthogonal() * 3.0, d * (g + 15) + d.orthogonal() * 3.0, 1.2)
	if id != "shotgun": draw_circle(c, 2.2, sh, true, -1, true); draw_circle(c, 1.3, col, true, -1, true)

func _cross(c: Vector2, r: Robot, p: Pilot) -> void:
	var w := r.weapon(); var id := r.weapon_id()
	if _scoped(r): # scope: a chevron on a post, with three dots of hold-off
		var R := size.y * 0.46; var L: Color = P.line; draw_arc(c, R + 500, 0, TAU, 96, Color(0.01, 0.02, 0.02, 0.95), 1000); draw_arc(c, R, 0, TAU, 96, L, 2.5, true); draw_arc(c, R - 9, 0, TAU, 96, Style.soft(L, 0.35), 1.0, true)
		for k in 36: var d := Vector2.from_angle(k * TAU / 36); draw_line(c + d * (R - 9), c + d * (R - (26 if k % 9 == 0 else 16)), Style.soft(L, 0.7), 1.2, true)
		var red := FOE if p.on_target else INK
		for s: float in [-1.0, 1.0]: draw_line(c + Vector2(s * 15, 19), c, Color(0, 0, 0, 0.5), 5.0, true); draw_line(c + Vector2(s * 15, 19), c, red, 2.6, true); draw_line(c + Vector2(s * R * 0.42, 0), c + Vector2(s * (R - 26), 0), Style.soft(INK, 0.8), 1.2, true)
		draw_line(c + Vector2(0, 19), c + Vector2(0, R - 26), Style.soft(INK, 0.9), 1.6, true)
		for q in 3: draw_circle(c + Vector2(-24 - q * 21, 32 + q * 25), 3.0 - q * 0.4, INK, true, -1, true)
		text(c + Vector2(R * 0.42, -12), "x%.1f" % r.zoom(), 18, DIM); if _range > 0.0: text(c + Vector2(R * 0.42, 26), "%dm" % _range, 22, INK, 0, bold)
	else:
		var ret: Color = FOE if p.on_target else ((P.line.lightened(0.35) if xeno else P.ink) if p._ads < 0.5 else INK)
		var see := _see(id, p); var g := _open(r, p); var far := _range > 0.0 and game.state == "live"
		if see <= 0.0: # the visor only adds the distance
			text(c + Vector2(0, _below if p.through_glass() else 96.0), "[%s %s]" % ["LOCK" if p.on_target else "RNG", "%dm" % _range if far else "---"], 16, Color("ffcf8a") if p.on_target else Style.soft(INK, 0.85), 1, bold)
		else:
			_mark(c, id, maxf(g, 9.0), Style.soft(ret, see)); if far: text(c + Vector2(0, maxf(g, 9.0) + (44 if look == "rig" else 36)), "%dm" % _range, 16, Style.soft(INK, 0.85 * see), 1)
		if r.reload_t > 0.0: draw_arc(c, 40, -PI / 2, -PI / 2 + TAU * (1.0 - r.reload_t / w.reload), 40, P.pop, 3, true)

## And what comes on top of them: the duel, the read-out of an energy weapon, and a cross when a shot went home.
func _aim(c: Vector2, r: Robot, p: Pilot) -> void:
	var id := r.weapon_id(); if r.duel.on() and not _scoped(r): _duel(c, r, p)
	if Energy.is_one(id): Energy.hud(self, c, r, p)
	if is_instance_valid(p.finish) and p.finish.alive and game.state == "live" and not p.cam.is_position_behind(p.finish.chest()): # its shield is gone and it is within reach
		var s := "[%s] FINISH IT" % key("melee").to_upper(); var w := Style.wide(bold, s, 18) + 16; var a := c + Vector2(-w * 0.5, -92); draw_rect(Rect2(a, Vector2(w, 25)), P.pop); draw_string(bold, a + Vector2(8, 19), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, P.dark)
	if p.marker.t > 0.0 and not r.duel.on():
		# blue while it goes into a shield, a burst when that gives way, white on metal, and the kill larger than all of them. It snaps in and settles
		var M := p.marker; var fresh := clampf((M.t - (0.30 if M.dead else (0.22 if M.plate == 2 else 0.10))) / 0.08, 0.0, 1.0); var m: Color = P.hot if M.dead else (Color("7fd0ff") if M.plate > 0 else (P.pop if M.zone == "head" else INK)); var near := 9.0 + 4.0 * fresh; var k := near + (13.0 if M.dead else (10.0 if M.plate == 2 else 6.5)); var fade := clampf(M.t * 12.0, 0.0, 1.0)
		for e: Array in [[Color(0, 0, 0, 0.45 * fade), 2.4], [Style.soft(m, fade), 0.0]]: for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * near, c + d * k, e[0], (4.0 if M.dead else (3.4 if M.plate == 2 else 2.6)) + e[1], true)
		if M.plate == 2 and not M.dead: for i in 4: var g := lerpf(34.0, 21.0, clampf(M.t / 0.30, 0.0, 1.0)); draw_arc(c, g, i * PI * 0.5 - 0.32, i * PI * 0.5 + 0.32, 6, Style.soft(m, fade), 2.4, true)

## Hand to hand: who one is locked on to and how they are doing, one's own servo power, and what just happened.
func _duel(c: Vector2, r: Robot, p: Pilot) -> void:
	var d := r.duel; var o := d.foe; if o and (not is_instance_valid(o) or not o.alive): o = null
	if not p._out and o == null and not d.freely: draw_circle(c, 2.6, Color(0, 0, 0, 0.4), true, -1, true); draw_circle(c, 1.6, INK, true, -1, true)
	if o and not p.cam.is_position_behind(o.chest()):
		var od := o.duel; var q := p.cam.unproject_position(o.get_global_transform_interpolated().origin + o.up * 1.12); var open := od.open(); var col: Color = P.pop if open else INK; var R := 9.0 + (4.0 * absf(sin(_age * 9.0)) if open else 0.0)
		for e: Array in [[Color(0, 0, 0, 0.45), 3.4], [col, 1.6]]: for k in 4: draw_arc(q, R, k * PI * 0.5 + 0.30, (k + 1) * PI * 0.5 - 0.30, 7, e[0], e[1], true)
		draw_circle(q, 3.2, Color(0, 0, 0, 0.45), true, -1, true); draw_circle(q, 2.0, col, true, -1, true)
		_lines(q, d, od)
		var at := o.get_global_transform_interpolated().origin + o.up * 2.18
		if not p.cam.is_position_behind(at): # over its head: name, shield and hull in one bar, and how much guard it has left
			var a := p.cam.unproject_position(at); a = Vector2(clampf(a.x, 130.0, size.x - 130.0), clampf(a.y, 118.0, size.y - 220.0)); var W := 132.0; var tc := team_col(o.team) if not game.ffa else FOE.lightened(0.35)
			text(a + Vector2(0, -16), o.callsign.to_upper(), 16, tc, 1, bold); draw_rect(Rect2(a + Vector2(-W * 0.5 - 2, -11), Vector2(W + 4, 18)), Color(0, 0.01, 0.02, 0.6))
			for e: Array in [[-9, 3, o.shield / maxf(o.shield_max, 1.0), Color("5fb0ff")], [-5, 5, o.hull / maxf(o.hull_max, 1.0), P.life if o.hull > o.hull_max * 0.4 else P.hot], [1, 2, od.servo / od.most(), Style.soft(INK, 0.85)], [4, 1.5, od.poise / od.steady(), Color("ffb15a")]]: draw_rect(Rect2(a + Vector2(-W * 0.5, e[0]), Vector2(W * clampf(e[2], 0.0, 1.0), e[1])), e[3])
			if open and o.global_position.distance_to(r.global_position) < 4.6: var s := "[%s] FINISH IT" % key("light").to_upper(); var w := Style.wide(bold, s, 20) + 18; draw_rect(Rect2(a + Vector2(-w * 0.5, -62), Vector2(w, 27)), P.pop); draw_string(bold, a + Vector2(-w * 0.5 + 9, -42), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, P.dark)
	if o == null and d.freely: _lines(c, d, null)
	# one's own servos: under the middle, where the eyes are anyway, and gone while they are full
	var k := clampf(d.servo / d.most(), 0.0, 1.0); _servo = move_toward(_servo, 1.0 if k < 0.995 or d.act != Duel.IDLE or d.poise < d.steady() - 0.5 else 0.0, 0.08); var y := size.y - 118.0
	if _servo > 0.0:
		var w := 250.0; var col: Color = (P.hot if fmod(_age, 0.16) < 0.08 else INK) if d.tired > 0.0 else (P.hot if k < 0.18 else (P.life if not xeno else P.line.lightened(0.3)))
		draw_rect(Rect2(c.x - w * 0.5 - 3, y - 3, w + 6, 12), Color(0, 0.01, 0.02, 0.5 * _servo)); draw_rect(Rect2(c.x - w * 0.5, y, w * k, 6), Style.soft(col, _servo)); text(Vector2(c.x - w * 0.5 - 12, y + 9), "SINEW" if xeno else "SERVO", 14, Style.soft(INK, 0.8 * _servo), 2, bold)
		var n := clampf(d.poise / d.steady(), 0.0, 1.0); if n < 0.995: draw_rect(Rect2(c.x - w * 0.5 - 3, y + 9, w + 6, 5), Color(0, 0.01, 0.02, 0.5 * _servo)); draw_rect(Rect2(c.x - w * 0.5, y + 10, w * n, 2.5), Style.soft(P.hot if n < 0.3 else Color("ffb15a"), _servo)) # and how much more of that it can take before it staggers
	if d.act == Duel.WIND and r.wind > 0.02: draw_rect(Rect2(c.x - 63, y - 17, 126, 8), Color(0, 0.01, 0.02, 0.5)); draw_rect(Rect2(c.x - 60, y - 15, 120 * r.wind, 4), P.hot if r.wind >= 1.0 else P.pop)
	if p.word_t > 0.0: var a := clampf(p.word_t * 2.5, 0.0, 1.0); var z := 30 + int(10.0 * clampf((p.word_t - 0.95) / 0.15, 0.0, 1.0)); text(Vector2(c.x, y - 44), p.word, z, Style.soft(p.word_c, a), 1, bold)
var _servo := 0.0

## Round the one it is locked on to: where one's own weapon is held, as a wedge, and outside of that where theirs is or where their blow is coming from, in red.
const WAYS := {Duel.HIGH: -PI * 0.5, Duel.RIGHT: 0.0, Duel.LOW: PI * 0.5, Duel.LEFT: PI}
var _shown := {}
func _lines(q: Vector2, d: Duel, od: Duel) -> void:
	var theirs := []; var hit := od != null and od.striking() and od.due() > 0.0
	if hit: theirs = d.arrives(od.r, od.act, od.height())
	elif od != null and od.line != Duel.MID: theirs = [{Duel.LEFT: Duel.RIGHT, Duel.RIGHT: Duel.LEFT}.get(od.line, od.line)] # their right is one's own left
	for w: int in WAYS:
		var a: float = WAYS[w]; var u := Vector2.from_angle(a); var v := u.orthogonal(); var mine := d.line == w; _shown[w] = move_toward(_shown.get(w, 0.0), 1.0 if mine else 0.0, 0.16); var k: float = _shown[w]
		var at := q + u * (29.0 + 6.0 * k); var c: Color = Style.soft(INK, 0.30).lerp(P.pop, k); var big := 5.0 + 7.0 * k; var tri := PackedVector2Array([at + u * big, at + v * big * 1.15 - u * big * 0.35, at - v * big * 1.15 - u * big * 0.35])
		var dark := PackedVector2Array(); for t: Vector2 in tri: dark.append(at + (t - at) * 1.45)
		draw_colored_polygon(dark, Color(0, 0, 0, 0.18 + 0.32 * k)); draw_colored_polygon(tri, c)
		if w in theirs: for e: Array in [[Color(0, 0, 0, 0.5), 9.0], [P.hot if not hit or fmod(_age, 0.10) < 0.06 else INK, 6.0 if hit else 3.6]]: draw_arc(q, 55.0, a - 0.46, a + 0.46, 10, e[0], e[1], true)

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
	var blink := fmod(_age, 0.5) < 0.28; var up := r.shield > 0.0; var filling := r.hurt_t > Defs.SHIELD_WAIT and r.shield < r.shield_max; var k := clampf(r.hull / r.hull_max, 0.0, 1.0); var kc: Color = P.life if k > 0.6 else (P.pop.lerp(Color("ffb03a"), 0.6) if k > 0.3 else (P.hot if blink else Style.soft(P.hot, 0.55)))
	var blue := Color("5fb0ff"); var sk := r.shield / maxf(1.0, r.shield_max); var t: Dictionary = Defs.TACTICS[r.tactic_id()]; var ok: bool = r.band >= t.cost; var by := H - 190.0
	var bx := 78.0
	if xeno: _grown_status(H, r, k, kc, sk, blink, t, ok); by = H - 330.0
	elif look == "arcs": Dials.arcs(self, r, k, kc, sk, up, blink, t, ok); by = H - 74.0; bx = 268.0
	elif look == "tube": Dials.tube(self, r, k, kc, sk, up, blink, t, ok); by = H - 236.0
	else:
		draw_set_transform(Vector2(78, H - 156), -0.030); var F := PackedVector2Array([Vector2(0, 4), Vector2(10, -2), Vector2(222, -2), Vector2(238, 14), Vector2(322, 14), Vector2(316, 80), Vector2(4, 80)]); draw_colored_polygon(F, Style.soft(P.panel, 1.15)); F.append(F[0]); draw_polyline(F, Style.soft(P.line, 0.75), 1.5, true); draw_line(Vector2(-7, 4), Vector2(-3, 80), Style.soft(P.line, 0.8), 3.0, true)
		for q: Array in [[Vector2(22, 12), INK], [Vector2(22, 33), P.life]]: draw_rect(Rect2(q[0] - Vector2(7, 2.2), Vector2(14, 4.4)), q[1]); draw_rect(Rect2(q[0] - Vector2(2.2, 7), Vector2(4.4, 14)), q[1])
		_shield(Vector2(22, 54), 8.0, blue.lightened(0.3) if up else P.hot); var w := text(Vector2(38, 19), "HP: %d" % ceili(r.hull), 19, INK if k > 0.3 else kc, 0, bold); w += text(Vector2(38 + w + 9, 19), "|", 19, DIM) + 18.0; text(Vector2(38 + w, 19), "SHIELD: %d" % roundi(r.shield), 19, INK if up else (P.hot if blink else DIM), 0, bold)
		_slab(Vector2(38, 26), Vector2(268, 15), k, kc); _slab(Vector2(38, 47), Vector2(268, 12), sk, blue.lightened(0.35) if filling else blue); _slab(Vector2(38, 65), Vector2(268, 6), r.band / r.band_max, P.line)
		var tw := text(Vector2(8, 100), "[%s]" % key("tactic"), 16, P.pop if ok else DIM, 0, bold); text(Vector2(8 + tw + 8, 100), String(t.name).to_upper(), 16, INK if ok else DIM, 0, bold); text(Vector2(312, 100), "%s NEXT" % key("next"), 14, DIM, 2); _extras(r, Vector2(8, 121), 16); draw_set_transform(Vector2.ZERO)
	if k <= 0.3 or r.stun_t > 0.0 or r.maimed():
		var warn := "LINK JAMMED" if r.stun_t > 0.0 else (("BOTH LEGS LOST" if r.lost >= 0 else ("BOTH ARMS LOST" if r.handless else ("LEG LOST" if r.limp >= 0 else "ARM LOST"))) if r.maimed() else ("CARAPACE FAILING" if xeno else "HULL CRITICAL")); var ww := Style.wide(bold, warn, 19) + 22; draw_rect(Rect2(bx - 2, by - 18, ww, 25), Style.soft(P.hot, 1.0 if blink else 0.35)); draw_string(bold, Vector2(bx + 9, by + 1), warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, P.dark if blink else INK); by -= 34.0
	elif not game.mallet: text(Vector2(bx, by), "[%s] SELF-DESTRUCT %s" % [key("sd").to_upper(), "USED" if r.sd_used else "READY"], 14, Style.soft(DIM, 0.55 if r.sd_used else 0.9)); by -= 26.0
	for b: Array in [[r.light_t, "LIGHT-SIGHT", "light", 9.0 + r.gain("perception", "light")], [r.boost_t, "BOOSTER", "booster", 12.0], [r.jump_t, "JUMP PACK, HOLD %s" % key("jump").to_upper(), "jump", 12.0], [r.over_t, "OVERCLOCK", "ammo", 6.0]]:
		if b[0] > 0.0: text(Vector2(bx, by), b[1], 17, Defs.PICKUPS[b[2]].col, 0, bold); Style.cells(self, Vector2(bx, by + 7), Vector2(200, 6), b[0] / b[3], Defs.PICKUPS[b[2]].col, 20); by -= 34.0
	var y: float = {"arcs": 316.0, "tube": 150.0}.get(look, 272.0) # what it has to say
	for q: Array in _log: var a := minf(1.0, (4.5 - q[2]) * 1.5); text(Vector2(88 if look == "arcs" else 66, y), "> " + typed(q[0], q[2], 60.0), 15, Style.soft(q[1], a)); y += 20.0

## The two things that have a button to themselves: the Packet Dash and the Part Kits, one box each.
func _extras(r: Robot, at: Vector2, z: int, apart := 16.0) -> void:
	var can: bool = r.dashes >= 1.0 and r.dash_wait <= 0.0 and r.lost < 0; var x := text(at, "[%s]" % key("dash"), z, P.pop if can else DIM, 0, bold) + 6.0; x += text(at + Vector2(x, 0), "DASH", z, INK if can else DIM, 0, bold) + 8.0
	for i in r.cells(): # a cell each, and how far the next one is
		var box := Rect2(at + Vector2(x, -z * 0.68), Vector2(8, z * 0.7)); var k := clampf(r.dashes - i, 0.0, 1.0); draw_rect(box, Style.soft(P.line, 0.20)); x += 11.0
		if k > 0.0: draw_rect(Rect2(box.position + Vector2(0, box.size.y * (1.0 - k)), Vector2(8, box.size.y * k)), P.pop if k >= 1.0 else Style.soft(P.pop, 0.45))
	x += apart - 3.0
	var want := r.maimed() and r.kits > 0; var kc: Color = Defs.PICKUPS.kit.col; x += text(at + Vector2(x, 0), "[%s]" % key("kit"), z, (kc if fmod(_age, 0.5) < 0.28 else INK) if want else (P.pop if r.kits > 0 else DIM), 0, bold) + 6.0; x += text(at + Vector2(x, 0), "KIT", z, INK if r.kits > 0 else DIM, 0, bold) + 8.0
	for i in int(Defs.KIT.most): draw_rect(Rect2(at + Vector2(x + i * 11, -z * 0.68), Vector2(8, z * 0.7)), kc if i < r.kits else Style.soft(P.line, 0.20))
## In the middle, below the marks: what to press when something has come off, and how far that has got.
func _mending(r: Robot, c: Vector2) -> void:
	if not r.maimed(): return
	var kc: Color = Defs.PICKUPS.kit.col; var at := c + Vector2(0, 190)
	if r.kit_t > 0.0: text(at, "FITTING NEW PARTS", 18, kc, 1, bold); draw_rect(Rect2(at + Vector2(-90, 9), Vector2(180, 7)), Color(0, 0.01, 0.02, 0.55)); draw_rect(Rect2(at + Vector2(-88, 11), Vector2(176 * clampf(1.0 - r.kit_t / float(Defs.KIT.t), 0.0, 1.0), 3)), kc)
	elif r.kits > 0: text(at, "[%s] FIT A PART KIT" % key("kit").to_upper(), 20, kc if fmod(_age, 0.6) < 0.40 else INK, 1, bold)
	else: text(at, "NO PART KIT // FIND ONE", 16, Style.soft(INK, 0.8), 1, bold)

## A gauge cut on the slant, and the little shield that stands for one.
func _slab(p: Vector2, sz: Vector2, k: float, col: Color, edge := Color.TRANSPARENT) -> void:
	var s := sz.y * (0.9 if xeno else 0.25); var f := func(w: float) -> PackedVector2Array: return PackedVector2Array([p, p + Vector2(w, 0), p + Vector2(w + s, sz.y), p + Vector2(s, sz.y)])
	draw_colored_polygon(f.call(sz.x), Color(0, 0.01, 0.02, 0.55)); k = clampf(k, 0.0, 1.0); if k > 0.004: draw_polygon(f.call(sz.x * k), PackedColorArray([col.lerp(Color.WHITE, 0.18), col.lerp(Color.WHITE, 0.30), col, col.darkened(0.12)]))
	var o: PackedVector2Array = f.call(sz.x); o.append(o[0]); draw_polyline(o, edge if edge.a > 0.0 else Style.soft(P.line, 0.35), 1.0, true)
func _shield(c: Vector2, k: float, col: Color) -> void: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k * 0.9, -k * 0.6), c + Vector2(k * 0.8, k * 0.3), c + Vector2(0, k * 1.1), c + Vector2(-k * 0.8, k * 0.3), c + Vector2(-k * 0.9, -k * 0.6)]), col)

## The Xenobot keeps everything in one place, one under the other.
func _grown_status(H: float, r: Robot, k: float, kc: Color, sk: float, blink: bool, t: Dictionary, ok: bool) -> void:
	var o := Vector2(76, H - 304); var F := PackedVector2Array([o + Vector2(-8, 0), o + Vector2(176, 0), o + Vector2(196, 14), o + Vector2(262, 196), o + Vector2(248, 228), o + Vector2(30, 228), o + Vector2(-8, 196)]); draw_colored_polygon(F, Style.soft(P.panel, 0.85)); F.append(F[0]); draw_polyline(F.slice(1, 6), Style.soft(P.alt, 0.55), 1.4, true); draw_polyline(PackedVector2Array([o + Vector2(204, 34), o + Vector2(254, 172)]), Style.soft(P.alt, 0.35), 1.0, true)
	var up := r.shield > 0.0; _shield(o + Vector2(12, 24), 12.0, Style.soft(P.line, 0.55)); _shield(o + Vector2(12, 24), 8.0, P.line.lightened(0.45) if up else P.hot)
	text(o + Vector2(32, 24), "BIO-SHIELD: %d%%" % roundi(sk * 100.0), 18, INK if up else (P.hot if blink else DIM), 0, bold); _slab(o + Vector2(32, 31), Vector2(148, 10), sk, P.line.lightened(0.28), Style.soft(P.alt, 0.6))
	text(o + Vector2(40, 66), "CARAPACE: %d%%" % ceili(k * 100.0), 18, INK if k > 0.3 else kc, 0, bold); _slab(o + Vector2(40, 73), Vector2(156, 10), k, kc, Style.soft(P.alt, 0.6))
	text(o + Vector2(48, 108), "ENERGY: %d%%" % roundi(r.band / r.band_max * 100.0), 18, INK, 0, bold); _slab(o + Vector2(48, 115), Vector2(160, 8), r.band / r.band_max, P.alt, Style.soft(P.alt, 0.6))
	var tw := text(o + Vector2(2, 214), "[%s]" % key("tactic"), 15, P.pop if ok else DIM, 0, bold); text(o + Vector2(2 + tw + 7, 214), String(t.name).to_upper(), 15, INK if ok else DIM, 0, bold); _extras(r, o + Vector2(2, 270), 15)

func _ammo(W: float, H: float, r: Robot) -> void:
	var w := r.weapon(); var bonk := r.cur == "mallet" or w.has("endless"); var s: Dictionary = {} if bonk else r.slots[r.cur]; var mag: int = s.get("mag", 0); var res: int = s.get("res", 0); var full: int = maxi(1, int(w.get("mag", 1))); var low := not bonk and mag <= full * 0.25; var col: Color = (P.hot if fmod(_age, 0.4) < 0.26 or mag > 0 else Style.soft(P.hot, 0.35)) if low else INK
	var nm := Defs.gun_name(r.weapon_id(), r.gear().get("make", "")).to_upper(); var shout := String(w.get("shout", "")); var rest := "---" if w.get("slot", "") == "heavy" else str(res); var wait: bool = r.reload_t > 0.0; var how := "REGROWING" if xeno and wait else ("RELOADING" if wait else (shout if bonk else (String({"shotgun": "PUMP", "sniper": "BOLT"}[s.id]) if s.id in ["shotgun", "sniper"] and s.get("make", "") != "xeno" else ("AUTO" if w.get("auto", false) else "SEMI")))); var frac: float = float(mag) / full if not wait else 1.0 - r.reload_t / maxf(0.01, float(w.reload)); var n := mini(full, 40); var o: Vector2
	var mun := func(at: Vector2, z: int) -> void: var tw := text(at, "[%s]" % key("throw"), z, P.pop if r.mun > 0 else DIM, 0, bold); tw += text(at + Vector2(tw + 7, 0), "STUN" if r.loadout.mun == "stun" else "FRAG", z, INK if r.mun > 0 else DIM, 0, bold) + 14; for i in 4: draw_rect(Rect2(at + Vector2(tw + 3 + i * 10, -z * 0.68), Vector2(7, z * 0.7)), P.pop if i < r.mun else Style.soft(P.line, 0.20))
	var hands := func(at: Vector2, z: int) -> void: # with a mallet: what the two buttons one lives by are
		if r.cur != "mallet": return
		var l := [["light", "HIT"], ["guard", "GUARD"], ["dodge", "DODGE"]]; if r.duel.foe == null: l.push_front(["lock", "LOCK"]) # until it is locked on to somebody
		else: l[2] = ["poke", "THRUST"]
		var gap := 12.0 if l.size() < 4 else 8.0; var x := 0.0; for e: Array in l: x += text(at + Vector2(x, 0), "[%s]" % key(e[0]).to_upper(), z, P.pop, 0, bold) + 4.0; x += text(at + Vector2(x, 0), e[1], z, INK, 0, bold) + gap
	if xeno: # goes on where the gauges leave off
		o = Vector2(76, H - 304); for q: Array in [[Vector2(14, 158), 10.0], [Vector2(25, 146), 6.5], [Vector2(6, 143), 4.5]]: draw_circle(o + q[0], q[1], Style.soft(P.line, 0.35), true, -1, true); draw_circle(o + q[0], q[1] * 0.62, P.line.lightened(0.5) if not low else P.hot, true, -1, true)
		text(o + Vector2(56, 146), "IN HAND:" if bonk else "PLASMA CELL:", 18, INK, 0, bold); var x := text(o + Vector2(56, 168), shout if bonk else "%02d / %s" % [mag, rest], 22, col, 0, bold); text(o + Vector2(62 + x, 167), "" if bonk else how if wait else ("LOW" if low else ("OVERCHARGE" if mag == full else how)), 16, Color("ffc27a") if not low else P.hot, 0, bold)
		text(o + Vector2(56, 188), nm, 14, DIM, 0, bold)
		if bonk: hands.call(o + Vector2(30, 246), 14)
		else: mun.call(o + Vector2(30, 246), 15)
		if not bonk: var b: Dictionary = r.slots["side" if r.cur == "main" else "main"]; text(o + Vector2(170, 246), "[%s] %s" % [key("swap"), Defs.gun_name(b.id, b.get("make", "")).to_upper().get_slice(" ", 0)], 14, DIM)
	elif look != "rig":
		var b: Dictionary = {} if bonk else r.slots["side" if r.cur == "main" else "main"]; Callable(Dials, look + "_gun").call(self, r, {id = "" if bonk else s.id, make = s.get("make", ""), nm = nm, bonk = bonk, shout = shout, mode = how if not wait else "", mag = mag, rest = rest, wait = wait, how = how, frac = frac, n = n, col = col, other = "" if bonk else Defs.gun_name(b.id, b.get("make", "")).to_upper().get_slice(" ", 0)})
	else:
		draw_set_transform(Vector2(W - 78, H - 156), 0.030); var F := PackedVector2Array([Vector2(0, 0), Vector2(-196, -4), Vector2(-214, 14), Vector2(-300, 16), Vector2(-294, 80), Vector2(-4, 80)]); draw_colored_polygon(F, Style.soft(P.panel, 1.15)); F.append(F[0]); draw_polyline(F, Style.soft(P.line, 0.75), 1.5, true); draw_line(Vector2(7, 2), Vector2(3, 80), Style.soft(P.line, 0.8), 3.0, true)
		var ns := 17; while ns > 12 and Style.wide(bold, nm + " //", ns) > 186: ns -= 1
		text(Vector2(-12, 17), nm + " //", ns, INK, 2, bold); var x := -284.0
		if bonk: text(Vector2(x, 62), shout, 44, P.hot, 0, wide)
		else: x += text(Vector2(x, 58), "%02d" % mag, 42 if mag < 100 else 36, col, 0, bold) + 8; x += text(Vector2(x, 57), "/ %s" % rest, 23, DIM, 0, bold) + 16; text(Vector2(maxf(x, -126.0), 56), "// " + how, 21 if not wait else 16, P.pop if wait else INK, 0, bold); Style.cells(self, Vector2(-284, 66), Vector2(270, 7), frac, P.pop if wait else col, n, 1.0 if n > 24 else 2.0) # one cell a round
		if bonk: hands.call(Vector2(-292, 100), 15)
		else: mun.call(Vector2(-292, 100), 16)
		if not bonk: var b: Dictionary = r.slots["side" if r.cur == "main" else "main"]; text(Vector2(-6, 100), "[%s] %s" % [key("swap"), Defs.gun_name(b.id, b.get("make", "")).to_upper().get_slice(" ", 0)], 14, DIM, 2)
		draw_set_transform(Vector2.ZERO)
	_mending(r, size * 0.5); if r.cur == "mallet": return
	var c := size * 0.5
	if r.near: text(Vector2(c.x, c.y + 146), "[%s] SWAP %s FOR %s" % [key("interact"), Defs.gun_name(r.weapon_id(), r.slots[r.cur].get("make", "")).to_upper(), (Defs.gun_name(r.near.gun.id, r.near.gun.get("make", "")) if r.near.kind == "gun" else Defs.gun_name(r.near.kind)).to_upper()], 21, P.pop, 1, bold)
	if low and s.res > 0 and r.reload_t <= 0.0: text(Vector2(c.x, c.y + 112), "[%s] RELOAD" % key("reload"), 20, P.hot if fmod(_age, 0.6) < 0.36 else INK, 1, bold)

## The chart sits underneath; this draws what turns with the view and what moves. Everything but the last pane is laid round its own middle.
func _radar(c: Vector2, r: Robot) -> void:
	var R := chart.size.x * 0.5; var O := Vector2.ZERO
	match part:
		"rings":
			draw_arc(O, R, 0, TAU, 72, Style.soft(P.line, 0.9), 2.0, true); draw_line(Vector2(-R, 0), Vector2(R, 0), Style.soft(P.line, 0.14), 1); draw_line(Vector2(0, -R), Vector2(0, R), Style.soft(P.line, 0.14), 1); draw_arc(O, R * 0.5, 0, TAU, 40, Style.soft(P.line, 0.14), 1.0, true)
			if xeno: for e: Array in [[R + 9, -1.2, 0.5, 2.6], [R + 9, 1.9, 3.3, 2.6], [R + 14, -0.9, 0.2, 1.0], [R + 5, 3.5, 4.6, 1.0]]: draw_arc(O, e[0], e[1], e[2], 30, Style.soft(P.alt, 0.8), e[3], true)
			return
		"ticks":
			for k in 72: var d := Vector2.from_angle(k * TAU / 72); draw_line(d * (R + 3), d * (R + (9 if k % 18 == 0 else 6)), Style.soft(P.line, 0.7 if k % 6 == 0 else 0.3), 1.2)
			return
		"sweep":
			for q in 7: draw_line(O, Vector2.from_angle(-q * 0.045) * R, Style.soft(P.line, 0.26 * (1.0 - q / 7.0)), 1.5)
			return
		"N", "E", "S", "W": text(Vector2(0, 5), part, 17 if part == "N" else 14, INK if part == "N" else DIM, 1, bold); return
	match part:
		"pips": draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(0, 3), c + Vector2(-6, 7)]), INK)
		"pin": draw_circle(O, 8, Style.soft(P.panel, 1.6), true, -1, true); _pin(O)
		"pip":
			match int(_shows[0]):
				1: draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(5, 4), Vector2(-5, 4)]), _shows[1])
				-1: draw_colored_polygon(PackedVector2Array([Vector2(0, 6), Vector2(5, -4), Vector2(-5, -4)]), _shows[1])
				_: draw_circle(O, 5, _shows[1], true, -1, true)
		"box": var t := Defs.PICKUPS.drop.col as Color; draw_rect(Rect2(-5, -5, 10, 10), Style.soft(P.panel, 1.6)); draw_rect(Rect2(-5, -5, 10, 10), t, false, 2.0); draw_line(Vector2(-5, 0), Vector2(5, 0), t, 1.6)
		"drop": var t := Defs.PICKUPS.drop.col as Color; text(Vector2(0, -17), "%dm" % _shows[0], 16, t, 1, bold); for e: Array in [[Color(0, 0, 0, 0.4), 4.6], [t, 2.2]]: draw_polyline(PackedVector2Array([Vector2(-8, -9), Vector2(0, -1), Vector2(8, -9)]), e[0], e[1], true)
		"tag":
			if _shows[0] >= 0: badge(Vector2(0, -7), _shows[0], 6.0, _shows[1])
			if _shows[2] != "": text(Vector2(0, -20), _shows[2], _shows[4], _shows[1], 1, bold)

func _chart(c: Vector2, r: Robot) -> void: # what is on it, and where
	var R := chart.size.x * 0.5; var hears := 14.0 + r.gain("perception", "ear"); var reach := 46.0 + r.gain("perception", "radar"); var f3 := -r.pilot.frame().z; var m: ShaderMaterial = chart.material; var inv := r.pilot.frame().inverse(); var i := 0
	if game.arena.kind == "terrain" or game.arena.isles: var s: float = game.arena.cfg.size; m.set_shader_parameter("at", Vector2(r.global_position.x, r.global_position.z) / s + Vector2(0.5, 0.5)); m.set_shader_parameter("turn", atan2(f3.x, -f3.z)); m.set_shader_parameter("span", reach / s)
	for it: Node3D in _heavies: var l := inv * (it.global_position - r.global_position); var f := Vector2(l.x, l.z) / reach * R; _carry("pin", i, c + f.normalized() * minf(f.length(), R), [look, P.line]); i += 1 # beyond the edge they sit on the rim
	for q: Dictionary in game.pickups: # supplies, until one has had some
		if q.kind != "drop" or not is_instance_valid(q.node) or q.node.spent: continue
		var l: Vector3 = inv * (q.pos - r.global_position); var f := Vector2(l.x, l.z) / reach * R; _carry("box", 0, c + f.normalized() * minf(f.length(), R), [look, P.line]); var at: Vector3 = q.pos + q.up * 2.35; var cam := r.pilot.cam; if cam.is_position_behind(at): continue
		var s := cam.unproject_position(at); if Rect2(-50, -50, size.x + 100, size.y + 100).has_point(s): _carry("drop", 0, s, [int(l.length()), look, P.line])
	for o: Robot in game.robots:
		if o == r or not o.alive: continue
		var foe := r.enemy_of(o); var l := inv * (o.global_position - r.global_position); var d := l.length()
		if d > reach or (foe and o.fired_t > 2.0 and d > hears and r.light_t <= 0.0): continue
		var f := Vector2(l.x, l.z); _carry("pip", o.idx, c + f.normalized() * minf(f.length() / reach, 1.0) * (R - 8), [1 if l.y > 5.0 else (-1 if l.y < -5.0 else 0), FOE if game.ffa else team_col(o.team)])

## Over one's mates, through walls and all, and over every other person in the match, whatever side they are on, for as long as they can be seen.
func _names(r: Robot, slot: int) -> void:
	if game.ffa and game.link == null: return
	var cam := r.pilot.cam; var on := Rect2(-50, -50, size.x + 100, size.y + 100)
	for o: Robot in game.robots:
		var mate: bool = not game.ffa and o.team == r.team; var person := o.pid != 0
		if o == r or not o.alive or r.duel.foe == o or not (mate or (person and _sighted(r, o, cam))): continue # whoever one is locked on to has a name over the bars already
		var at := o.global_position + o.up * 2.25; if cam.is_position_behind(at): continue
		var q := cam.unproject_position(at); if on.has_point(q): _carry("tag", o.idx, q, [o.team if not game.ffa else -1, team_col(o.team) if mate else FOE if game.ffa else team_col(o.team).lerp(INK, 0.25), o.callsign.to_upper() if person or at.distance_to(r.global_position) < 45.0 else "", slot, 21 if person else 17])
var _spotted := {} # who was in sight, and until when that holds: a name doesn't flicker behind every lamp post
func _sighted(r: Robot, o: Robot, cam: Camera3D) -> bool:
	var now := Time.get_ticks_msec(); var s: Array = _spotted.get(o.idx, [0, 0])
	if now >= int(s[1]): s = [now + 450 if r._ray(cam.global_position, o.eye()).is_empty() or r._ray(cam.global_position, o.chest()).is_empty() else s[0], now + 110]; _spotted[o.idx] = s
	return now < int(s[0])

func _board(c: Vector2, W: float, H: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.soft(P.dark.darkened(0.4), 0.86)); var over: bool = game.state in ["over", "done"]; var top := 178.0; Style.corners(self, Rect2(28, 28, W - 56, H - 56), Style.soft(P.line, 0.7), 26.0)
	text(Vector2(c.x, 104), (game.headline if over else game.arena.cfg.name).to_upper(), 54, INK, 1, wide); text(Vector2(c.x, 136), "ROUND %d OF %d // %s" % [game.round_no, game.rules.rounds, String(Defs.MODES[clampi(int(game.rules.mode), 0, 2)]).to_upper()], 20, DIM, 1)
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
		text(Vector2(c.x, H - 104), "+%d XP   +%d TOKENS" % [game.xp_match, game.tokens_match] if game.pays() else "+%d XP   //   NO TOKENS AGAINST ROOKIES" % game.xp_match, 28, P.pop, 1, bold)
		text(Vector2(c.x, H - 66), ("[%s] BACK TO THE GARAGE" % ("A" if Game.pad else "SPACE")) if game.state == "done" else "NEXT ARENA IN %d" % ceili(maxf(0, game.clock)), 21, INK, 1)
