extends Node
## Switches between the garage and a match, and owns the pause menu.

var menu: Menu
var game: Match
var hud: Hud
var layer: CanvasLayer
var feed: ColorRect
var glass: CanvasGroup          # what the read-outs are drawn on; it cracks up with the robot
var _wear := 0.0
var rim: Rim                   # the lights in the visor
var air: Broadcast              # the opening of a round, as the people at home see it
var _rimmed := ""
var pause: Pause
var done_t := 0.0
var net_ai := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Game.box.where = _where
	Net.started.connect(func(p: Dictionary) -> void: start(p.rules, net_ai, p))
	Net.ended.connect(func(_why: String) -> void: if game: to_menu(true))
	Net.heard.connect(func(k: String, _a: Array, from: int) -> void: if k == "lobby" and game and not Net.hosting() and from == 1: to_menu(true))
	if "--test" in OS.get_cmdline_user_args(): add_child(load("res://dev/test.gd").new()); return
	if "--nettest" in OS.get_cmdline_user_args(): add_child(load("res://dev/nettest.gd").new()); if "--torture" in OS.get_cmdline_user_args(): add_child(load("res://dev/soak.gd").new())
	if "--nettest" in OS.get_cmdline_user_args(): return
	if "--duel" in OS.get_cmdline_user_args(): add_child(load("res://dev/duel.gd").new()); return
	if "--soak" in OS.get_cmdline_user_args(): add_child(load("res://dev/soak.gd").new()); return
	if "--flights" in OS.get_cmdline_user_args(): add_child(load("res://dev/flights.gd").new()); return
	if "--trial" in OS.get_cmdline_user_args(): add_child(load("res://dev/trial.gd").new()); return
	if "--crates" in OS.get_cmdline_user_args(): add_child(load("res://dev/crates.gd").new()); return
	if "--stress" in OS.get_cmdline_user_args(): add_child(load("res://dev/stress.gd").new()); return
	if "--readouts" in OS.get_cmdline_user_args(): add_child(load("res://dev/readouts.gd").new()); return
	if "--walk" in OS.get_cmdline_user_args(): add_child(load("res://dev/walk.gd").new()); return
	if "--opening" in OS.get_cmdline_user_args(): add_child(load("res://dev/opening.gd").new()); return
	if "--again" in OS.get_cmdline_user_args(): add_child(load("res://dev/again.gd").new()); return
	if "--lull" in OS.get_cmdline_user_args(): add_child(load("res://dev/lull.gd").new()); return
	if "--eyes" in OS.get_cmdline_user_args(): add_child(load("res://dev/eyes.gd").new()); return
	if "--dev" in OS.get_cmdline_user_args(): add_child(load("res://dev/harness.gd").new()); return
	to_menu()

## One line for the black box: where the game is right now.
func _where() -> String:
	if not is_instance_valid(game) or game.arena == null or game.player == null or not game.player.is_inside_tree(): return "garage" if is_instance_valid(menu) else "between"
	var p := game.player.global_position
	return "%s round %d %s, %s, at %.0f %.0f %.0f going %.0f m/s, %d friends" % [game.arena.cfg.id, game.round_no, game.state, "host" if Net.hosting() else ("guest" if game.link else "alone"), p.x, p.y, p.z, game.player.velocity.length(), Net.peers.size()]

## told: the host ended the match, or is gone; nobody needs to hear that we left.
func to_menu(told := false) -> void:
	var friends: bool = Net.on() or told
	if game and Net.hosting(): Net.over()
	elif game and Net.on() and not told: Net.send("gone", [], 1); Net.playing = false
	elif told: Net.playing = false
	for n: Node in [game, layer]: if n and is_instance_valid(n): n.queue_free()
	Sfx.place(""); game = null; layer = null; pause = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.menu_open = true
	if Net.on() and not Net.playing: Net.refresh() # the loadout may have changed on the way
	menu = Menu.new(); menu.play.connect(start); add_child(menu)
	if friends: menu.open(Menu.FRIENDS)

func start(rules: Dictionary, ai := false, pack := {}) -> void:
	for n: Node in [game, layer]: if n and is_instance_valid(n): n.queue_free()
	get_tree().paused = false
	if menu: menu.queue_free(); menu = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.menu_open = false; done_t = 0.0
	game = Match.new(); game.process_mode = PROCESS_MODE_PAUSABLE; game.use_ai_player = ai; game.setup(rules, pack)
	layer = CanvasLayer.new(); add_child(layer)
	feed = ColorRect.new(); feed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); feed.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/feed.gdshader"); feed.material = m; layer.add_child(feed)
	rim = Rim.new(); layer.add_child(rim); _rimmed = ""
	glass = CanvasGroup.new(); glass.fit_margin = 0.0; glass.clear_margin = 0.0; m = ShaderMaterial.new(); m.shader = load("res://shaders/visor.gdshader"); glass.material = m; layer.add_child(glass)
	hud = Hud.new(); hud.game = game; glass.add_child(hud); if pause: pause.queue_free()
	pause = null; _wear = 0.0
	add_child(game); air = Broadcast.new(); air.game = game; game.add_child(air)
	await get_tree().process_frame; await get_tree().process_frame
	if game and game.host and game.round_no == 0: game.begin_round()

## View held down: the scores. Tapped: the other view.
var _down := 0.0
func _peek(r: Robot, p: Pilot, dt: float) -> void:
	var on := Input.is_action_pressed("board"); if on: _down += dt
	elif _down > 0.0:
		if _down < 0.25 and Game.pad and r.alive and not Game.menu_open and game.state in ["live", "intro"]: p.flip_view()
		_down = 0.0
	hud.board = on and (_down > 0.2 or not Game.pad); if Input.is_action_just_pressed("view") and r.alive and not Game.menu_open: p.flip_view()

func _process(dt: float) -> void:
	if game == null or not is_instance_valid(game): return
	var r := game.player; var p := r.pilot; _peek(r, p, dt); var on: bool = Game.data.set.feed; var fm: ShaderMaterial = feed.material; var gm: ShaderMaterial = glass.material
	var gone := clampf((0.92 - r.hull / maxf(r.hull_max, 1.0)) / 0.80, 0.0, 1.0) if r.alive else 0.75; if game.state in ["over", "done", "loading"] or hud.board: gone = 0.0
	_wear = move_toward(_wear, gone, dt * 1.6); var jolt := p.glitch if on and game.state != "loading" else 0.0; hud.wear = _wear if on else 0.0; hud.hit = jolt; var c := Style.tint(game.arena.cfg.id if game.arena else "")
	fm.set_shader_parameter("tint", c); fm.set_shader_parameter("wear", hud.wear); fm.set_shader_parameter("glitch", jolt); fm.set_shader_parameter("dead", 0.0 if r.alive or game.state != "live" else 1.0); fm.set_shader_parameter("emf", clampf(r.light_t * 2.0, 0.0, 1.0) if r.alive else 0.0)
	fm.set_shader_parameter("zoom", p._ads if r.alive else 0.0); fm.set_shader_parameter("hurt", 0.0 if game.replay.on else (clampf(1.0 - r.hull / r.hull_max, 0.0, 1.0) if r.alive else 0.6)); _flare(dt)
	var f := r.view_dir() if not p._out else -p.cam.global_basis.z; var tv := 1.0 if Game.data.set.get("crt", true) else 0.0; fm.set_shader_parameter("crt", tv); gm.set_shader_parameter("crt", tv); fm.set_shader_parameter("look", Vector2(atan2(f.x, f.z), f.y * 1.4)); gm.set_shader_parameter("tint", c); gm.set_shader_parameter("wear", hud.wear); gm.set_shader_parameter("hit", jolt)
	var kin: String = r.build.get("kind", "anthro"); if kin == "anthro" and Game.data.set.get("hud", "rig") != "rig": kin = Game.data.set.hud
	if _rimmed != kin + c.to_html(): _rimmed = kin + c.to_html(); rim.show_for(kin, Style.palette(c))
	var aired := air != null and is_instance_valid(air) and air.on or game.replay.airing or game.replay.soon(); rim.visible = game.state != "loading" and not aired; glass.visible = not aired
	if game.state == "done": done_t += dt
	if done_t > 1.5 and Input.is_action_just_pressed("jump"): to_menu(); return
	if pause and pause.quick and (game.state != "live" or r.alive): _resume(); return # too late for this one
	if pause and Input.is_action_just_pressed("ui_cancel"): pause.back(); return
	if Input.is_action_just_pressed("pause") and game.state != "loading": _pause(); return
	if pause == null and not r.alive and game.state == "live" and game.round_no > 0 and not Game.menu_open and Input.is_action_just_pressed("swap"): _pause(true) # between two robots: straight to the loadout

## Sun flare: where the sun is on screen, and how much of it gets past whatever is in the way.
var _fl := 0.0
var _flt := 0.0
var _flw := 0.0
func _flare(dt: float) -> void:
	if game.arena == null or game.arena.sun == null or game.arena.kind == "cyl": feed.material.set_shader_parameter("flare", 0.0); feed.material.set_shader_parameter("rays", 0.0); return
	var c := get_viewport().get_camera_3d(); if c == null: return
	var d := game.arena.sun.global_basis.z; var at := c.global_position + d * 900.0; _flt -= dt
	if _flt <= 0.0:
		_flt = 0.05; _flw = 0.0
		if not c.is_position_behind(at):
			var q := PhysicsRayQueryParameters3D.create(c.global_position + d * 0.3, c.global_position + d * 700.0, 1); _flw = 0.0 if c.get_world_3d().direct_space_state.intersect_ray(q) else 1.0
	_fl = move_toward(_fl, _flw, dt * 7.0); feed.material.set_shader_parameter("flare", _fl * float(game.arena.cfg.get("flare", 1.0)))
	var ray := 0.0; var fm: ShaderMaterial = feed.material
	if not c.is_position_behind(at): var p := c.unproject_position(at) / get_viewport().get_visible_rect().size; ray = clampf(1.75 - (p - Vector2(0.5, 0.5)).length() * 1.75, 0.0, 1.0); fm.set_shader_parameter("sun", p)
	fm.set_shader_parameter("rays", ray * float(game.arena.cfg.get("rays", 0.8)))
	if _tones != game.arena.cfg.id: # what the dark and the bright parts lean towards: the sky and the sun, unless the arena says otherwise
		_tones = game.arena.cfg.id; var q: Array = game.arena.cfg.get("tones", [Color("4a72a0"), game.arena.sun.light_color]); fm.set_shader_parameter("shade", Color(q[0])); fm.set_shader_parameter("light", Color(q[1])); fm.set_shader_parameter("sun_col", game.arena.sun.light_color)
var _tones := ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.link == null and pause == null and game.state == "live" and not game.use_ai_player: _pause()

## quick: only the loadout, between two robots. The arena goes on without the player, whose next robot waits.
func _pause(quick := false) -> void:
	if pause: _resume(); return
	get_tree().paused = game.link == null and not quick; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.menu_open = true; game.choosing = quick
	pause = Pause.new(game, quick); pause.done.connect(_resume); pause.leave.connect(func() -> void: Game.save(); to_menu()); pause.tuned.connect(hud.retune); layer.add_child(pause)
func _resume() -> void:
	if pause: pause.queue_free()
	pause = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.menu_open = false; game.choosing = false; Game.save(); game.refit()
