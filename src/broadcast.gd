class_name Broadcast
extends Node3D
## How a round opens for everybody who watches: one look over the arena at the world it stands in, one at the machine that is about to fight, and then the
## pilot's link closes and it is their own eyes. War is a sport here, and this is the channel it is on. Any of jump and fire cuts it short.
const WIDE := 2.0; const HERO := 1.7
var game: Match; var on := false
var _cam := Camera3D.new(); var _t := 0.0; var _round := -1; var _shot: Array = []; var _card := Card.new(); var _left := false

func _ready() -> void:
	top_level = true; process_priority = 20; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _cam.near = 0.05; _cam.far = 9000.0; _cam.fov = 62.0; add_child(_cam)
	var l := CanvasLayer.new(); l.layer = 3; add_child(l); l.add_child(_card); _card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE; _card.visible = false

func _process(dt: float) -> void:
	if game == null or not is_instance_valid(game) or game.player == null: return
	if not on:
		if game.state == "intro" and _round != game.round_no and game.player.alive and game.clock > HERO + 1.0: _begin()
		return
	_t += minf(dt, 0.05); var r := game.player # the first frames after loading are long ones, and nobody has seen anything yet
	if game.state != "intro" or not r.alive or (_t > 0.4 and not Game.menu_open and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("fire"))): _end(); return
	var wide := WIDE if _shot.size() else 0.0
	if _t < wide:
		var k := _t / wide; _cam.global_transform = (_shot[0] as Transform3D).interpolate_with(_shot[1], k * (1.35 - 0.35 * k)); _card.show_for("world", _t, wide, game); return
	if _t >= wide + HERO: _end(); return
	_hero(r, (_t - wide) / HERO); _card.show_for("robot", _t - wide, HERO, game)

func _begin() -> void:
	_round = game.round_no; _t = 0.0; on = true; _shot = _over(game.arena) if game.clock > WIDE + HERO + 0.8 else []; _cam.current = true; _card.visible = true; game.aired = _shot.size() > 0; _left = _round % 2 == 0
func _end() -> void:
	on = false; _card.visible = false; var r := game.player; var p := r.pilot; p.cam.current = true
	if not r.alive: return
	r.rig.visible = p._out; p.held.visible = not p._out; p.glitch = 1.0; Sfx.play("aim_in", null, -2.0, 0.7)

## Round the robot from its face to the back of its head, and in.
func _hero(r: Robot, k: float) -> void:
	var p := r.pilot; r.rig.visible = true; p.held.visible = false; var c := r.chest() + r.up * 0.12; var e := smoothstep(0.0, 1.0, k); var s := 1.0 if _left else -1.0
	var a := lerpf(0.42, PI, pow(e, 1.6)) * s; var far := lerpf(3.3, 2.3, e); var at := c - r.aim_basis.z.rotated(r.up, a) * far + r.up * lerpf(-0.45, 0.42, e); var h := r._ray(c, at); if h: at = (h.position as Vector3) + (h.normal as Vector3) * 0.25
	var see := Transform3D(Basis.looking_at(c + r.up * lerpf(0.10, 0.30, e) - r.aim_basis.z * lerpf(0.0, 3.0, pow(e, 3.0)) - at, r.up), at); var into := smoothstep(0.74, 1.0, k); var to := p.cam.global_transform
	_cam.global_transform = see.interpolate_with(to, into * into); _cam.fov = lerpf(48.0, p.cam.fov, into); if not p._out: r.rig.visible = _cam.global_position.distance_to(r.eye()) > 0.75

## Where to stand for the first look: above the arena, with the biggest ruin in the picture, the sun not in the lens and nothing in the way.
func _over(A: Arena) -> Array:
	if not A.cfg.has("vista") or A.kind not in ["terrain", "isles", "belt"]: return []
	_cam.fov = 62.0; var rng := RandomNumberGenerator.new(); rng.randomize(); var space := get_world_3d().direct_space_state; var best: Array = []; var top := -1e9; var ruins: Array = Archon.around(A.cfg.vista) + A.cfg.vista.get("ruins", []); var sun := A.sun.global_basis.z if A.sun else Vector3.UP
	for i in 72:
		var b := (i % 24) * TAU / 24.0 + rng.randf() * 0.2; var d := Vector3(sin(b), 0, cos(b)); var away: float = [62.0, 88.0, 40.0][i / 24]; var p: Vector3 = -d * away + Vector3.UP * ([26.0, 38.0, 17.0][i / 24]); var s := rng.randf() * 0.25
		var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 120.0, 1); var g := space.intersect_ray(q)
		if g: p.y = (g.position as Vector3).y + [20.0, 30.0, 14.0][i / 24]
		var clear := true; for o: Vector3 in [d * 70.0, Vector3.UP * 30.0, d * 40.0 + d.cross(Vector3.UP) * 18.0, d * 40.0 - d.cross(Vector3.UP) * 18.0, -d * 6.0]: q = PhysicsRayQueryParameters3D.create(p, p + o, 1); if space.intersect_ray(q): clear = false; break
		if not clear: continue
		for e: Array in ruins: var to := Vector2(float(e[1]) - p.x, float(e[2]) - p.z); var off := absf(angle_difference(atan2(to.x, to.y), b)); s += float(e[4]) * 300.0 / maxf(to.length(), 60.0) * exp(-pow((off - 0.14) / 0.24, 2.0))
		for h: Dictionary in A.cfg.vista.get("homes", []): var to := Vector2(float(h.at[0]) - p.x, float(h.at[1]) - p.z); s += 1.3 * exp(-pow((absf(angle_difference(atan2(to.x, to.y), b)) - 0.1) / 0.24, 2.0)) # people like to see where somebody lives
		for k: float in [-14.0, 0.0, 14.0]: q = PhysicsRayQueryParameters3D.create(p, p + d * 42.0 + d.cross(Vector3.UP) * k + Vector3.DOWN * 11.0, 1); if space.intersect_ray(q): s -= 0.35 # a rock in front of everything
		s -= 0.9 * pow(maxf(d.dot(Vector3(sun.x, 0, sun.z).normalized()), 0.0), 6.0) * (1.0 if sun.y < 0.45 else 0.3)
		if s > top: top = s; best = [p, d]
	if best.is_empty(): return []
	var at: Vector3 = best[0]; var look: Vector3 = best[1]; var side := look.cross(Vector3.UP) * (1.0 if _left else -1.0); var go := look + Vector3.DOWN * 0.035
	return [Transform3D(Basis.looking_at(go - side * 0.05, Vector3.UP), at - side * 4.0 + Vector3.UP * 2.0), Transform3D(Basis.looking_at(go + side * 0.05 + Vector3.UP * 0.03, Vector3.UP), at + side * 4.0 + look * 9.0 - Vector3.UP * 1.0)]

## What the channel writes over the picture: bottom left, like any broadcast.
class Card extends Control:
	var _what := ""; var _k := 0.0; var _long := 1.0; var _m: Match; var _b := {}
	func show_for(what: String, t: float, long: float, m: Match, b := {}) -> void: _what = what; _k = t; _long = long; _m = m; _b = b; queue_redraw()
	func _draw() -> void:
		if _m == null or not is_instance_valid(_m) or _m.arena == null: return
		var P := Style.palette(Style.tint(_m.arena.cfg.id)); var big := Style.title(); var bold := Style.font("-Bold"); var font := Style.font(); var x := 64.0 - 26.0 * pow(1.0 - clampf(_k * 4.0, 0.0, 1.0), 3.0); var y := size.y - 92.0; var al := clampf(_k * 5.0, 0.0, 1.0) * clampf((_long - _k) * 7.0, 0.0, 1.0); var ink := Color(1, 1, 1, al)
		draw_polygon([Vector2(0, size.y - 260), Vector2(size.x, size.y - 260), Vector2(size.x, size.y), Vector2(0, size.y)], [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.42 * al), Color(0, 0, 0, 0.62 * al)])
		if _what == "world" and _k < 0.55: draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf((0.55 - _k) / 0.35, 0.0, 1.0))) # while the effects are rehearsed (Fx.rehearse), and because a programme fades in
		var head := ""; var sub := ""; var chip := "LIVE"; var line := "Round %d of %d, %s, %s watching" % [_m.round_no, _m.rules.rounds, String(Defs.MODES[clampi(int(_m.rules.mode), 0, 2)]).to_lower(), _thousands(int(_m.watching))]
		if _what == "world":
			head = _m.arena.cfg.name; sub = _m.arena.cfg.note
			if _m.mallet: sub = ("%ss only. " % _m.forced().capitalize() if _m.forced() != "" else "Melee only. ") + sub
			elif _m.start.has("main"): sub = "%s for everybody. " % Defs.STARTS[int(_m.rules.start)][0] + sub
		elif _what == "over": head = _m.headline; sub = "Round %d of %d" % [_m.round_no, _m.rules.rounds]; line = "%s watching" % _thousands(int(_m.watching))
		elif _what == "replay":
			chip = "REPLAY"; line = "Bonk of the round"; head = String(_b.a).to_upper(); sub = "%s %s" % [{"caught in the blast of": "went off next to"}.get(_b.verb, _b.verb), _b.b]; if _b.far > 20.0: sub += ", %d m away" % roundi(_b.far)
			if _b.row > 1: sub += ", %d in a row" % _b.row
		else:
			var r := _m.player; head = r.callsign.to_upper(); var gun := "" if _m.mallet else String(Defs.WEAPONS.get(r.weapon_id(), {}).get("name", "")); sub = "%s, %s" % ["Xenobot" if r.build.get("kind", "anthro") == "xeno" else "Anthrobot", gun] if gun != "" else ("Xenobot" if r.build.get("kind", "anthro") == "xeno" else "Anthrobot")
		draw_string(big, Vector2(x, y), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, ink); draw_string(font, Vector2(x + 2, y + 32), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - x * 2.0, 23, Color(1, 1, 1, al * 0.86))
		var w := Style.wide(bold, chip, 20) + 20.0; draw_rect(Rect2(x, y - 92, w, 27), Color(P.hot, al)); draw_string(bold, Vector2(x + 10, y - 71), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.05, 0.05, 0.06, al)); draw_string(bold, Vector2(x + w + 12, y - 71), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	static func _thousands(n: int) -> String: return str(n) if n < 1000 else "%s,%03d" % [_thousands(n / 1000), n % 1000]
