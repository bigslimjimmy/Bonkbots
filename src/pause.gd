class_name Pause extends Rows
## What comes up over a match: go on, pack something else for the next robot, the settings, or leave. Between two robots it opens on the
## loadout alone, and the next one waits until that is done.

signal done                  # back to the match
signal leave
signal tuned                 # the visor has another color now
enum {FRONT, KIT, SETTINGS}
const TITLES := ["PAUSED", "LOADOUT", "SETTINGS"]
var game: Match
var page := FRONT
var quick := false           # opened between two robots
var keys: Label
var help: Label              # the list of buttons on the first page
var _show := ["main", ""]    # what the card beside the loadout is about
var _choices: Array = []     # rows whose value can change when another one does
var _said := ""
var _pics: Texture2D        # kept here: a picture only a function knows is gone again before it is drawn

func _init(g: Match, quick_ := false) -> void: game = g; quick = quick_

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); P = Style.palette(Style.tint(game.arena.cfg.id if game.arena else "")); theme = Style.theme(P)
	scroll = ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; add_child(scroll)
	list = VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 4); scroll.add_child(list)
	note = Label.new(); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; note.add_theme_font_override("font", Style.font()); note.add_theme_font_size_override("font_size", 17); note.add_theme_constant_override("line_spacing", -6); note.add_theme_color_override("font_color", P.ink); add_child(note)
	keys = Label.new(); keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; keys.add_theme_font_size_override("font_size", 15); keys.add_theme_color_override("font_color", P.dim); add_child(keys)
	help = Label.new(); help.add_theme_font_size_override("font_size", 18); help.add_theme_constant_override("line_spacing", -1); help.add_theme_color_override("font_color", P.ink); help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; help.text = _buttons(); add_child(help)
	resized.connect(_lay); open(KIT if quick else FRONT)

func open(i: int) -> void:
	page = i; note.text = ""; _choices.clear(); for c in list.get_children(): list.remove_child(c); c.queue_free()
	[_front, _kit, _settings][i].call(); help.visible = i == FRONT; note.visible = i != FRONT; scroll.scroll_vertical = 0
	var on := "A" if Game.pad else "ENTER"; var off := "B" if Game.pad else "ESC"; keys.text = "" if i == FRONT else ("[%s] %s   [\u2039 \u203a] CHANGE   [%s] %s" % [on, "SELECT", off, "BACK TO THE FIGHT" if quick else "BACK"])
	_lay(); var all := list.find_children("*", "Button", true, false); if all.size(): (all[mini(_came, all.size() - 1) if i == FRONT else 0] as Button).grab_focus.call_deferred()
var _came := 0               # which of the first page's buttons one went in by

func _lay() -> void:
	var c := size * 0.5; var top := {FRONT: -146.0, KIT: -184.0, SETTINGS: -184.0}[page] as float; var w: float = {FRONT: 380.0, KIT: 440.0, SETTINGS: 640.0}[page]; var x := c.x - w * 0.5 if page != KIT else c.x - 392.0
	scroll.position = Vector2(x, c.y + top); scroll.size = Vector2(w, 206.0 if page == FRONT else 388.0); help.position = Vector2(c.x - 400, c.y + 66); help.size = Vector2(800, 200)
	note.position = Vector2(c.x - 390, c.y + 206); note.size = Vector2(780, 46); keys.position = Vector2(c.x - 390, c.y + 254); keys.size = Vector2(780, 22); queue_redraw()

func _retune() -> void:
	tuned.emit(); P = Style.palette(Style.tint(game.arena.cfg.id if game.arena else "")); theme = Style.theme(P); for l: Label in [note, help, keys]: l.add_theme_color_override("font_color", P.dim if l == keys else P.ink)
	for b: Node in list.find_children("v", "Label", true, false): (b as Label).add_theme_color_override("font_color", P.dark if (b.get_parent() as Control).has_focus() else P.line)
	queue_redraw()

func _process(dt: float) -> void:
	_note_t += dt; if note.text != _said: _said = note.text; _note_t = 0.0; queue_redraw()
	note.visible_characters = int(_note_t * 90.0) if _note_t * 90.0 < note.text.length() else -1

## Back one page, or back to the match.
func back() -> void:
	if quick or page == FRONT: done.emit()
	else: Sfx.nav("ui_back", -5.0); open(FRONT)

func _front() -> void:
	var l := [["Resume", func() -> void: done.emit()], ["Loadout", func() -> void: _came = 1; open(KIT)], ["Settings", func() -> void: _came = 2; open(SETTINGS)], ["Leave match", func() -> void: leave.emit()]]
	for e: Array in l:
		var b := Button.new(); b.text = e[0]; b.custom_minimum_size = Vector2(360, 47); b.size_flags_horizontal = SIZE_SHRINK_CENTER; b.add_theme_font_size_override("font_size", 25); b.focus_entered.connect(func() -> void: Sfx.nav()); b.pressed.connect(func() -> void: Sfx.nav("ui_ok", -5.0); (e[1] as Callable).call()); list.add_child(b)

## The buttons, for whatever is in the robot's hands.
func _buttons() -> String:
	var pad := Game.pad; var rows := []; var L := func(k: String) -> String: return Game.label(k).replace("hold ", "")
	var l := [["Left stick" if pad else "WASD", "move"], [L.call("fire"), "fire"], [L.call("jump"), "jump, again off walls"], [L.call("zoom"), "zoom"], [L.call("reload"), "reload"], [L.call("low"), "slide, standing: crouch"], [L.call("swap"), "swap weapon"], [L.call("melee"), "melee lunge"], [L.call("interact") + " hold" if pad else L.call("interact"), "pick up a weapon"], [L.call("dash"), "Packet Dash"], [L.call("kit"), "Part Kit: new limbs"], [L.call("tactic"), "tactic"], [L.call("throw"), "munition"], [L.call("next"), "choose tactic"], [L.call("sd"), "self-destruct, hold"], ["View" if pad else "B", "first / third person"], ["+ hold" if pad else "Tab", "scores"]]
	if game and game.player and game.player.duel.on(): l = [["Left stick" if pad else "WASD", "move"], [L.call("lock"), "lock on, let go"], [L.call("poke"), "thrust"], ["Right stick" if pad else "Mouse", "locked%s: aim the weapon" % (" or on guard" if int(Game.data.set.get("melee_view", 0)) == 1 else "")], [L.call("light"), "light blow, 3 in a row"], [L.call("heavy"), "hold: heavy blow"], [L.call("guard"), "guard"], [L.call("guard") + " late", "parry"], [L.call("dodge"), "dodge"], [L.call("sweep"), "leg sweep"], [L.call("dash"), "Packet Dash"], [L.call("kit"), "Part Kit: new limbs"], [L.call("jump"), "jump"], [L.call("tactic"), "tactic"], [L.call("other"), "locked: next opponent"], [L.call("low") + " running" if pad else "", "not locked: slide" if pad else ""], ["View" if pad else "B", "first / third person"], ["+ hold" if pad else "Tab", "scores"]]
	l = l.filter(func(e: Array) -> bool: return e[0] != "") # not everything has a key of its own
	var wide := [0, 0, 0, 0]; for i in l.size(): for q in 2: wide[i % 2 * 2 + q] = maxi(wide[i % 2 * 2 + q], String(l[i][q]).length()) # each column as wide as the longest thing in it
	if l.size() % 2: l.append(["", ""]) # they stand in pairs
	for i in range(0, l.size(), 2): rows.append("%s  %s   %s  %s" % [String(l[i][0]).lpad(wide[0]), String(l[i][1]).rpad(wide[1]), String(l[i + 1][0]).lpad(wide[2]), String(l[i + 1][1]).rpad(wide[3])])
	return "\n".join(rows)

# ---------------------------------------------------------------- what the next robot carries

## A row whose choices are worked out afresh every time. all: [[value, its name], ...]. now: the value it has. put: takes another. about: what the card shows.
func _choice(label: String, hint: Callable, all: Callable, now: Callable, put: Callable, about: Array) -> void:
	var say_ := func() -> String:
		var l: Array = all.call(); var v: Variant = now.call(); for e: Array in l: if e[0] == v: return "\u2039  %s  \u203a" % e[1] if l.size() > 1 else str(e[1])
		return "-"
	var b := _row(label, "", "", Callable(), func(s: int) -> void:
		var l: Array = all.call(); var i := l.find_custom(func(e: Array) -> bool: return e[0] == now.call())
		if l.size() < 2: Sfx.play("deny", null, -8.0); return
		put.call(l[posmod(i + s, l.size())][0]); Sfx.nav("ui", -5.0); Game.save(); _again(); note.text = hint.call())
	b.custom_minimum_size.y = 45; b.focus_entered.connect(func() -> void: note.text = hint.call(); _show = about; queue_redraw()); _choices.append([b, say_]); b.get_node("v").text = say_.call()
func _again() -> void:
	for e: Array in _choices: e[0].get_node("v").text = e[1].call()
	queue_redraw()

func _kit() -> void:
	var k: String = Game.data.kind; var l: Dictionary = Game.line.loadout; var both: Array = [k, Game.other(k)]
	var given: bool = game != null and game.start.has("main"); if given: _tell("In this match everybody starts with the %s and a pistol." % Defs.gun_name(game.start.main, k))
	for s: String in ["main", "side"]:
		if given: break
		var ids: Array = Defs.MAINS if s == "main" else Defs.SIDES
		_choice("Main weapon" if s == "main" else "Sidearm", func() -> String: return "%s. %s." % [Defs.GUN_CLASS[l[s]], Defs.WEAPONS[l[s]].note], func() -> Array:
			var o := []; for id: String in ids: for m: String in both: if Game.may(id, m): o.append(["%s:%s" % [id, m], Defs.gun_name(id, m)])
			return o, func() -> String: return "%s:%s" % [l[s], Game.made(l[s])], func(v: String) -> void: l[s] = v.get_slice(":", 0); l.made[l[s]] = v.get_slice(":", 1), [s, ""])
		_choice("    its sight", func() -> String: return "%s. More of them are in the garage, on the LOADOUT page." % Defs.SIGHTS[Game.sight(l[s])].note, func() -> Array:
			return Defs.sights(l[s]).filter(func(q: String) -> bool: return Game.has_item("sight", "%s:%s" % [l[s], q], Defs.SIGHTS[q])).map(func(q: String) -> Array: return [q, Defs.SIGHTS[q].name]), func() -> String: return Game.sight(l[s]), func(v: String) -> void: l.sights[l[s]] = v, [s, ""])
	_choice("Grenades", func() -> String: return "Blows up." if l.mun == "explosive" else "Jams nearby pilots' links for a couple of seconds.", func() -> Array: return Defs.MUNITIONS.keys().map(func(q: String) -> Array: return [q, String(Defs.MUNITIONS[q]).get_slice(" ", 0)]), func() -> String: return l.mun, func(v: String) -> void: l.mun = v, ["mun", ""])
	_choice("Mallet round", func() -> String: return ("%s. %s." % [Defs.GUN_CLASS[l.arm], Defs.MELEE[l.arm].note]) + (" In this match everybody has a %s." % game.forced() if game.forced() != "" else ""), func() -> Array:
		var o := []; for id: String in Defs.ARMS: for m: String in both: if Game.may(id, m): o.append(["%s:%s" % [id, m], Defs.gun_name(id, m)])
		return o, func() -> String: return "%s:%s" % [l.arm, Game.made(l.arm)], func(v: String) -> void: l.arm = v.get_slice(":", 0); l.made[l.arm] = v.get_slice(":", 1), ["arm", ""])
	_choice("    its blade", func() -> String: return Defs.BLADES[l.blade].note + "." if l.arm == "sword" else "A hammer has no blade. Swords glow in the color you pick here.", func() -> Array:
		return Defs.BLADES.keys().filter(func(q: String) -> bool: return Game.has_item("blade", q, Defs.BLADES[q])).map(func(q: String) -> Array: return [q, Defs.BLADES[q].name]), func() -> String: return l.blade, func(v: String) -> void: l.blade = v, ["arm", ""])
	var b := _row("Back into the fight" if quick else "Back", "", "", back); b.custom_minimum_size.y = 45; b.focus_entered.connect(func() -> void: note.text = "Your next robot leaves the works with this." if quick else "Counts from your next robot on.")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.soft(P.dark.darkened(0.4), 0.84)); var c := size * 0.5; Style.frame(self, Rect2(c.x - 420, c.y - 290, 840, 580), P, 1.0, 26.0)
	var f := Style.title(); var k := 54 if page == FRONT else 40; var t: String = TITLES[page]; draw_string(f, Vector2(c.x - Style.wide(f, t, k) * 0.5, c.y - (222 if page == FRONT else 238)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, k, P.ink)
	var s: String = ["YOUR FRIENDS ARE STILL PLAYING. WATCH YOUR BACK." if game and game.link else "THE ROBOT CAN WAIT", "YOUR NEXT ROBOT WAITS FOR YOU" if quick else "COUNTS FROM YOUR NEXT ROBOT ON", "THEY COUNT AT ONCE"][page]; draw_string(Style.font(), Vector2(c.x - 400, c.y - (188 if page == FRONT else 208)), s, HORIZONTAL_ALIGNMENT_CENTER, 800, 18, P.line)
	if page == KIT: _card(Rect2(c.x + 66, c.y - 184, 326, 388))

## A picture of what the row is about, and its numbers.
func _card(r: Rect2) -> void:
	draw_rect(r, Color(P.dark, 0.72)); draw_rect(r, Style.soft(P.line, 0.42), false, 1.5); Style.corners(self, r, P.line, 16.0, 3.0)
	var k: String = Game.data.kind; var l: Dictionary = Game.line.loadout; var what: String = _show[0]; var id: String = l[what]; var make: String = Game.made(id) if what != "mun" else k; _pics = Menu.pictures(make); var at := Rect2()
	if what == "mun": at = Menu.thumb("small", Menu.SMALLS.find(id))
	else: at = Menu.thumb("gun", Menu.GUNS.find(id)) if id in Menu.GUNS else Menu.thumb("arm", Defs.ARMS.find(id))
	var room := Rect2(r.position + Vector2(12, 34), Vector2(r.size.x - 24, 108)); var z := minf(room.size.x / at.size.x, room.size.y / at.size.y); if _pics: draw_texture_rect_region(_pics, Rect2(room.get_center() - at.size * z * 0.5, at.size * z), at)
	var x := r.position.x + 16.0; var w := r.size.x - 32.0; var y := r.position.y + 168.0; var mine := make == k; draw_string(Style.font("-Semibold"), Vector2(x, r.position.y + 24), ("%s WORKS" % String(Defs.KINDS[make].name).to_upper()) if what != "mun" else "GRENADES", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, P.line if mine else P.pop)
	var n := String(Defs.gun_name(id, make) if what != "mun" else Defs.MUNITIONS[id]).to_upper(); var q := 28; while q > 14 and Style.wide(bold, n, q) > w: q -= 1
	draw_string(bold, Vector2(x, y), n, HORIZONTAL_ALIGNMENT_LEFT, -1, q, P.ink); y += 34.0; var rows := []
	if what in ["main", "side"]:
		var g: Dictionary = Defs.WEAPONS[id]; rows = [["DAMAGE", "%d%s" % [g.dmg, " x %d" % g.pellets if g.pellets > 1 else ""], g.dmg * g.pellets / 130.0], ["SHOTS A MINUTE", "%d" % g.rpm, g.rpm / 950.0], ["MAGAZINE", "%d" % g.mag, g.mag / 80.0], ["RELOAD", "%.1f s" % g.reload, 1.0 - g.reload / 4.5], ["SIGHT", Defs.SIGHTS[Game.sight(id)].name, -1.0]]
	elif what == "arm": var g: Dictionary = Defs.MELEE[id].duel; rows = [["LIGHT BLOW", "%d" % g.light[0].dmg, g.light[0].dmg / 60.0], ["HEAVY BLOW", "%d" % g.heavy.dmg[1], g.heavy.dmg[1] / 180.0], ["QUICKNESS", "%.2f s" % g.light[0].up, 1.0 - g.light[0].up / 0.6], ["REACH", "%.1f m" % g.reach, g.reach / 3.2]]
	else: rows = [["YOU START WITH", "2", -1.0], ["YOU CAN CARRY", "%d" % Defs.MUN_MAX, -1.0]]
	for e: Array in rows:
		draw_string(Style.font("-Semibold"), Vector2(x, y), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, P.dim); draw_string(bold, Vector2(x, y), String(e[1]).to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, w, 17, P.ink)
		if e[2] >= 0.0: Style.cells(self, Vector2(x, y + 6), Vector2(w, 5), clampf(e[2], 0.03, 1.0), P.line, 26)
		y += 36.0
	if what == "arm" and id == "sword": # its color
		var b: Dictionary = Defs.BLADES[l.blade]; var g := Models.blade(Models.key("sword", make), l.blade); draw_string(Style.font("-Semibold"), Vector2(x, y), "BLADE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, P.dim); draw_string(bold, Vector2(x, y), String(b.name).to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, w - 40.0, 17, P.ink)
		draw_rect(Rect2(x + w - 32, y - 13, 32, 16), g.deep); draw_rect(Rect2(x + w - 32, y - 10, 32, 10), g.mid); draw_rect(Rect2(x + w - 32, y - 7, 32, 4), g.hot)
