extends Node
## Switches between the garage and a match, and owns the pause menu.

var menu: Menu
var game: Match
var hud: Hud
var layer: CanvasLayer
var feed: ColorRect
var pause: Control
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
	if "--walk" in OS.get_cmdline_user_args(): add_child(load("res://dev/walk.gd").new()); return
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
	Sfx.place(""); game = null; layer = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.menu_open = true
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
	hud = Hud.new(); hud.game = game; layer.add_child(hud); pause = null
	add_child(game)
	await get_tree().process_frame; await get_tree().process_frame
	if game and game.host and game.round_no == 0: game.begin_round()

func _process(dt: float) -> void:
	if game == null or not is_instance_valid(game): return
	var p := game.player.pilot; hud.board = Input.is_action_pressed("board"); feed.visible = Game.data.set.feed
	feed.material.set_shader_parameter("glitch", p.glitch); feed.material.set_shader_parameter("dead", 0.0 if game.player.alive or game.state != "live" else 1.0); feed.material.set_shader_parameter("emf", clampf(game.player.light_t * 2.0, 0.0, 1.0) if game.player.alive else 0.0)
	feed.material.set_shader_parameter("zoom", p._ads if game.player.alive else 0.0); feed.material.set_shader_parameter("hurt", clampf(1.0 - game.player.hull / game.player.hull_max, 0.0, 1.0) if game.player.alive and game.player.shield <= 0.0 else 0.0); _flare(dt)
	if game.state == "done": done_t += dt
	if done_t > 1.5 and Input.is_action_just_pressed("jump"): to_menu(); return
	if pause and Input.is_action_just_pressed("ui_cancel"): _pause(); return
	if Input.is_action_just_pressed("pause") and game.state != "loading": _pause()

## Sun flare: where the sun is on screen, and how much of it gets past whatever is in the way.
var _fl := 0.0
var _flt := 0.0
var _flw := 0.0
func _flare(dt: float) -> void:
	if game.arena == null or game.arena.sun == null or game.arena.kind == "cyl": feed.material.set_shader_parameter("flare", 0.0); return
	var c := get_viewport().get_camera_3d(); if c == null: return
	var d := game.arena.sun.global_basis.z; var at := c.global_position + d * 900.0; _flt -= dt
	if _flt <= 0.0:
		_flt = 0.05; _flw = 0.0
		if not c.is_position_behind(at):
			var q := PhysicsRayQueryParameters3D.create(c.global_position + d * 0.3, c.global_position + d * 700.0, 1); _flw = 0.0 if c.get_world_3d().direct_space_state.intersect_ray(q) else 1.0
	_fl = move_toward(_fl, _flw, dt * 7.0); feed.material.set_shader_parameter("flare", _fl * float(game.arena.cfg.get("flare", 1.0)))
	if _fl > 0.0 and not c.is_position_behind(at): feed.material.set_shader_parameter("sun", c.unproject_position(at) / get_viewport().get_visible_rect().size); feed.material.set_shader_parameter("sun_col", game.arena.sun.light_color)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and game and game.link == null and pause == null and game.state == "live" and not game.use_ai_player: _pause()

func _pause() -> void:
	if pause: pause.queue_free(); pause = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Game.menu_open = false; return
	get_tree().paused = game.link == null; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Game.menu_open = true
	pause = ColorRect.new(); pause.color = Color(0.03, 0.06, 0.05, 0.80); pause.theme = Style.theme(); pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); layer.add_child(pause)
	pause.draw.connect(func():
		var c := pause.size * 0.5; Style.panes(pause, c + Vector2(0, 40), 230, 620, PI * 1.08, PI * 1.92, 11, ["2f8f83", "d99a3c", "6f9a44", "b8553a", "3d6fa0"], 0.13, Style.soft(Style.SUN.line, 0.18)); Style.sun(pause, c - Vector2(0, 262), 20, Style.SUN.line, 2.0)
		var f := Style.title(); var w := f.get_string_size("PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x; pause.draw_string(f, c + Vector2(3 - w * 0.5, -186), "PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.SUN.ink); if game and game.link: pause.draw_string(Style.font(), c + Vector2(-190, -146), "Your friends are still playing. Watch your back.", HORIZONTAL_ALIGNMENT_CENTER, 380, 17, Style.SUN.pop); for s: float in [-1.0, 1.0]: Style.vine(pause, c + Vector2(s * 20, -166), Vector2(s, 0), 190, Style.soft(Style.SUN.line, 0.9), 7, 12.0))
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 10); pause.add_child(v)
	for e: Array in [["Resume", _pause], ["Leave match", func(): Game.save(); to_menu()]]:
		var b := Button.new(); b.text = e[0]; b.custom_minimum_size = Vector2(320, 56); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.add_theme_font_size_override("font_size", 23); b.pressed.connect(e[1]); v.add_child(b)
	v.get_child(0).grab_focus.call_deferred()
	var h := Label.new(); h.add_theme_font_size_override("font_size", 18); h.modulate = Color(1, 1, 1, 0.85); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var L := func(k: String) -> String: return Game.label(k)
	h.text = "%s   %s jump, again off walls   %s sprint%s\n%s fire   %s munition   %s melee lunge   %s zoom   %s reload\n%s swap weapon   %s pick up a weapon   %s tactic   %s choose tactic\n%s self-destruct" % ["Left stick move" if Game.pad else "WASD move", L.call("jump"), L.call("sprint"), (", press again to slide" + ("" if Game.data.set.layout == 0 else " or B")) if Game.pad else "   Ctrl slide", L.call("fire"), L.call("throw"), L.call("melee"), L.call("zoom"), L.call("reload"), L.call("swap"), L.call("interact"), L.call("tactic"), L.call("next"), L.call("sd")]
	v.add_child(h)
