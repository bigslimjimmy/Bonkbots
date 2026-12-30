class_name Archive extends Control
## The armory database and the chassis archive: two pages of one old terminal, with everything either kind of robot can carry or wear.
## The Anthrobot's things on the left, the Xenobot's on the right, each in the same place as its counterpart. Both sides can be
## shopped on at any time, each with its own tokens; whose turn it is in the arena is another matter (press on its picture).

const LEFT := [218.0, 650.0]    # where the two tables start, and how wide they are
const WIDE := 412.0
const SIDE := [32.0, 1076.0]    # the columns beside them
const SLIM := 172.0
const LINE := Color("4f7480")
const TEXT := Color("e4eff0")
const HEAD := Color("9fd6de")
const INK := Color("060d12")
var menu: Menu
var page := 0
var P: Dictionary
var ox := 0.0                   # on a wider screen the page stays in the middle
var booths := {}
var _ground: GradientTexture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
	_ground = GradientTexture2D.new(); _ground.fill = GradientTexture2D.FILL_RADIAL; _ground.fill_from = Vector2(0.5, 0.45); _ground.fill_to = Vector2(1.1, 0.95); _ground.width = 128; _ground.height = 128; var g := Gradient.new(); g.set_color(0, Color("17323d")); g.set_color(1, Color("060e14")); g.add_point(0.5, Color("0f222b")); _ground.gradient = g

## Dresses the page again. Which cell had the focus is the menu's business.
func show_page(i: int) -> void:
	page = i; visible = true; ox = (size.x - 1280.0) * 0.5; P = Style.palette(Color(Style.KIN.anthro) if Game.data.set.visor == "robot" else Style.tint(menu.place)); for c in get_children(): remove_child(c); c.queue_free()
	booths = {}; asking = null
	for k in 2:
		var kind: String = Defs.KINDS.keys()[k]; _side(kind, k)
		if page == Menu.LOADOUT: _guns(kind, k)
		else: _parts(kind, k)
	_map(); queue_redraw()

# ---------------------------------------------------------------- what is drawn once

static func say(ci: CanvasItem, p: Vector2, s: String, k: int, col: Color, al := 0.0, room := 9999.0, w := "-Narrow") -> float:
	var f := Style.font(w); while k > 10 and Style.wide(f, s, k) > room: k -= 1
	var l := Style.wide(f, s, k); ci.draw_string(f, p - Vector2(l * al, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, k, col); return l

func _draw() -> void:
	var W := size.x; var H := size.y; var L: Color = P.line; draw_rect(Rect2(0, 0, W, H), Color("2e3538")); var c0 := Color("4a5356"); var c1 := Color("1d2224"); draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 14), Vector2(0, 14)]), PackedColorArray([c1, c1, c0, c0])); draw_polygon(PackedVector2Array([Vector2(0, H - 14), Vector2(W, H - 14), Vector2(W, H), Vector2(0, H)]), PackedColorArray([c0, c0, c1, c1]))
	# the tube, let into its housing
	var b := StyleBoxFlat.new(); b.bg_color = Color("04080b"); b.set_corner_radius_all(40); b.corner_detail = 12; draw_style_box(b, Rect2(10, 8, W - 20, H - 16)); b = StyleBoxFlat.new(); b.bg_color = Color("0b1a21"); b.set_corner_radius_all(34); b.corner_detail = 12; draw_style_box(b, Rect2(16, 13, W - 32, H - 26)); draw_texture_rect(_ground, Rect2(26, 23, W - 52, H - 46), false)
	for q in range(1, 13): draw_line(Vector2(26 + q * (W - 52) / 13.0, 24), Vector2(26 + q * (W - 52) / 13.0, H - 24), Style.soft(L, 0.045), 1.0)
	for q in range(1, 8): draw_line(Vector2(26, 23 + q * (H - 46) / 8.0), Vector2(W - 26, 23 + q * (H - 46) / 8.0), Style.soft(L, 0.045), 1.0)
	b = StyleBoxFlat.new(); b.draw_center = false; b.border_color = Style.soft(L, 0.30); b.set_border_width_all(1); b.set_corner_radius_all(24); b.corner_detail = 10; draw_style_box(b, Rect2(22, 19, W - 44, H - 38))
	draw_set_transform(Vector2(ox, 0))
	if page == Menu.LOADOUT: _draw_guns(L, H)
	else: _draw_parts(L, H)
	_small_print(H); draw_set_transform(Vector2.ZERO)
	# the strip at the foot, where the hints come up
	var x := W * 0.5; var y := H - 86.0; var strip := PackedVector2Array([Vector2(x - 330, y), Vector2(x + 330, y), Vector2(x + 352, y + 22), Vector2(x + 352, y + 44), Vector2(x - 352, y + 44), Vector2(x - 352, y + 22)]); draw_colored_polygon(strip, Color("0d1f27")); strip.append(strip[0]); draw_polyline(strip, Style.soft(L, 0.6), 1.5, true)

func _draw_guns(L: Color, _H: float) -> void:
	Style.logo(self, Vector2(640, 26), 47.0, P); say(self, Vector2(640, 93), "ARMORY DATABASE // WEAPON ASSET BREAKDOWN - ANTHRO VS XENO ARSENAL", 17, HEAD, 0.5); draw_line(Vector2(640, 134), Vector2(640, 706), Style.soft(L, 0.5), 1.0)
	for k in 2:
		var x: float = LEFT[k]; var kind: String = Defs.KINDS.keys()[k]; draw_rect(Rect2(x, 134, WIDE, 572), Color("0f242e", 0.85)); draw_rect(Rect2(x, 134, WIDE, 22), Color("12303b")); draw_rect(Rect2(x, 156, WIDE, 16), Color("23454f"))
		say(self, Vector2(x + 7, 151), "%s ARSENAL // %s" % [String(Defs.KINDS[kind].name).to_upper(), Defs.KINDS[kind].arms], 18, TEXT); say(self, Vector2(x + WIDE - 75, 169), "SIGHT VARIANTS", 14, TEXT, 0.5); say(self, Vector2(x + ROOM + TWIN_ * 0.5, 169), "%s MAKE" % Game.other(kind).to_upper(), 14, TEXT, 0.5, TWIN_ - 4.0)
		draw_rect(Rect2(x, 134, WIDE, 572), LINE, false, 2.0); draw_line(Vector2(x, 156), Vector2(x + WIDE, 156), LINE, 1.0); draw_line(Vector2(x, 172), Vector2(x + WIDE, 172), LINE, 1.0); for q: float in [150.0, 150.0 + TWIN_]: draw_line(Vector2(x + WIDE - q, 156), Vector2(x + WIDE - q, 172), LINE, 1.0)
		say(self, Vector2(x + 7, 645), "GRENADES", 14, TEXT); draw_line(Vector2(x, 662), Vector2(x + WIDE, 662), LINE, 1.0); say(self, Vector2(x + 7, 688), "SWORD BLADE", 14, TEXT)

func _draw_parts(L: Color, _H: float) -> void:
	# the title in its cut-cornered frame
	for f: Array in [[0.0, Color("0c2029"), 0.75, 2.0], [7.0, Color("0f2832"), 0.40, 1.0]]:
		var r := Rect2(360, 20, 560, 82).grow(-f[0]); var c: float = 16.0 - f[0]; var o := PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y - c), r.end - Vector2(c, 0), Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)]); draw_colored_polygon(o, f[1]); o.append(o[0]); draw_polyline(o, Style.soft(L, f[2]), f[3], true)
	for s: float in [-1.0, 1.0]: # its thick corners, and the traces running off to the sides
		var e := 640 + s * 280; draw_polyline(PackedVector2Array([Vector2(e - s * 62, 21), Vector2(e - s * 17, 21), Vector2(e - s * 1, 37), Vector2(e - s * 1, 85), Vector2(e - s * 17, 101), Vector2(e - s * 62, 101)]), Style.soft(L, 0.62), 5.0, true)
		draw_polyline(PackedVector2Array([Vector2(e + s * 6, 78), Vector2(e + s * 40, 78), Vector2(e + s * 66, 52), Vector2(e + s * 150, 52)]), Style.soft(L, 0.35), 1.0, true); draw_polyline(PackedVector2Array([Vector2(e + s * 6, 86), Vector2(e + s * 46, 86), Vector2(e + s * 72, 60), Vector2(e + s * 130, 60)]), Style.soft(L, 0.22), 1.0, true); for q in 4: draw_rect(Rect2(e + s * (12 + q * 7) - 2, 40, 4, 7), Style.soft(L, 0.45 - q * 0.08))
	Style.logo(self, Vector2(640, 32), 35.0, P); say(self, Vector2(640, 88), "ARMORY & CHASSIS ARCHIVE // MODULAR COMPONENT VARIATION MATRIX", 16, HEAD, 0.5); draw_line(Vector2(640, 142), Vector2(640, 700), Style.soft(L, 0.5), 1.0)
	for k in 2:
		var x: float = LEFT[k]; var kind: String = Defs.KINDS.keys()[k]; say(self, Vector2(x + 2, 151), "%s COMPONENT VARIATIONS" % String(Defs.KINDS[kind].name).to_upper(), 20, HEAD); draw_line(Vector2(x, 157), Vector2(x + WIDE, 157), LINE, 1.0)
		for i in 4: say(self, Vector2(x + 2, 171 + i * 120), "%s VARIATIONS" % String(Defs.SLOTS.values()[i]).to_upper().trim_suffix("S"), 14, HEAD)
		say(self, Vector2(x + 2, 650), "PAINT", 14, HEAD)

## Rulers, and print too small to matter: the numbers are the guns' own.
func _small_print(H: float) -> void:
	var L: Color = P.line; var rows := []; for id: String in Menu.GUNS: var w: Dictionary = Defs.WEAPONS[id]; rows.append("%s %d.%d %03d/%02d" % [String(Defs.GUN_CLASS[id]).to_upper().left(16), w.dmg, w.pellets, w.rpm, w.mag])
	for s in 2:
		var e := 36.0 if s == 0 else 1244.0; var d := 1.0 - s * 2.0
		for q in 24: draw_line(Vector2(e, 392 + q * 13), Vector2(e + d * (9 if q % 4 == 0 else 5), 392 + q * 13), Style.soft(L, 0.30), 1.0)
		draw_line(Vector2(e, 392), Vector2(e, 691), Style.soft(L, 0.30), 1.0); draw_colored_polygon(PackedVector2Array([Vector2(e - d * 9, 430), Vector2(e - d * 3, 434), Vector2(e - d * 9, 438)]), Style.soft(L, 0.5))
		if page == Menu.LOADOUT: for q in rows.size(): draw_string(Style.font(), Vector2(224 if s == 0 else 966, 36 + q * 8), rows[q], HORIZONTAL_ALIGNMENT_LEFT if s == 0 else HORIZONTAL_ALIGNMENT_RIGHT, 90, 7, Style.soft(L, 0.42))
		draw_line(Vector2(e + d * 4, H - 74), Vector2(e + d * 170, H - 74), Style.soft(L, 0.30), 1.0); for q in 12: draw_line(Vector2(e + d * (10 + q * 14), H - 74), Vector2(e + d * (10 + q * 14), H - (80 if q % 3 else 84)), Style.soft(L, 0.30), 1.0)

# ---------------------------------------------------------------- what can be selected

func _put(c: Control, r: Rect2) -> void: c.position = r.position + Vector2(ox, 0); c.size = r.size; add_child(c)
## press gets the cell. look: how its robot shows it off. how: sets down how matters stand with it, again after every change.
func _cell(k: int, r: Rect2, cap: String, about: String, press: Callable, look := Callable(), how := Callable()) -> Cell:
	var c := Cell.new(); c.page = self; c.kind = Defs.KINDS.keys()[k]; c.cap = cap.to_upper(); c.about = about; c.look = look; c.how = how; if how.is_valid(): how.call(c)
	c.focus_entered.connect(func() -> void: _here(c); asking = null; menu.say(c.about + c.more); Sfx.nav(); _try(c))
	c.pressed.connect(func() -> void: press.call(c)); _put(c, r); return c
## How an item stands: bought or not, worn or not.
func _stand(c: Cell, group: String, id: String, d: Dictionary, on: bool) -> void:
	c.own = Game.has_item(group, id, d, c.kind); c.on = on; c.cost = -1; c.more = ""
	if not c.own: c.cost = 0 if d.has("ach") else int(d.cost); c.more = " Unlock: %s." % Defs.ach_note(d.ach, c.kind) if d.has("ach") else " Costs %d token%s." % [d.cost, "" if d.cost == 1 else "s"]
## Pays for something if that's still to be done, at the second press. False: it stays in the shop.
var asking: Cell
func _own(c: Cell, group: String, id: String, d: Dictionary) -> bool:
	if Game.has_item(group, id, d, c.kind): return true
	if d.has("ach") or Game.data.lines[c.kind].tokens < d.cost: Sfx.play("deny"); menu.say("Unlock: %s." % Defs.ach_note(d.ach, c.kind) if d.has("ach") else "Not enough tokens: this costs %d and your %s has %d." % [d.cost, Defs.KINDS[c.kind].name, Game.data.lines[c.kind].tokens]); return false
	if asking != c: asking = c; Sfx.nav("ui", -3.0); menu.say("Buy it for %d token%s? Press %s once more." % [d.cost, "" if d.cost == 1 else "s", "A" if Game.pad else "Enter"]); c.queue_redraw(); return false
	Game.buy(group, id, d, c.kind); Sfx.play("buy"); return true
## Something has been chosen. Nothing is laid out again: the cells look up how they stand now, and the other robot never blinks.
func _done() -> void: Game.save(); Sfx.nav("ui_ok", -5.0); fresh()
func fresh() -> void:
	asking = null; for c: Control in get_children(): if c is Cell and c.how.is_valid(): c.how.call(c)
	for c: Control in get_children(): c.queue_redraw()
	var f := get_viewport().gui_get_focus_owner(); if f is Cell and f.page == self: _try(f); if menu.note.text != f.about + f.more: menu.say(f.about + f.more)

## Shows off on its own robot whatever the selection is on. That is all it does: the robot is back to normal as soon as the selection
## moves on, and the other one stays the way it is.
func _try(c: Control) -> void:
	for kind: String in booths: if kind != c.kind or not c is Cell or not c.look.is_valid(): _plain(kind)
	if c is Cell and c.look.is_valid(): c.look.call()
func _plain(kind: String) -> void: _wear(kind, Game.data.lines[kind].look)

const TALL := 50.0     # a gun, then the same one from the other works, then what can be put on it
const ROOM := 202.0
const TWIN_ := 60.0
func _guns(kind: String, k: int) -> void:
	var l: Dictionary = Game.data.lines[kind].loadout; var T := Menu.pictures(kind); var x: float = LEFT[k]; var y := 172.0
	for id: String in Menu.GUNS:
		var w: Dictionary = Defs.WEAPONS[id]; var slot := "side" if id in Defs.SIDES else "main"; var S := Defs.sights(id); var put := func(make: String) -> void: l[slot] = id; l.made[id] = make; Sfx.play("pickup"); _done()
		var c := _cell(k, Rect2(x, y, ROOM, TALL), {"rifle": "Assault rifle / carbine", "lmg": "Light machine gun (LMG)", "smg": "Submachine gun (SMG)"}.get(id, Defs.GUN_CLASS[id]), "%s: %s. %d damage%s, %d a minute, %d in the magazine." % [Defs.gun_name(id, kind), w.note, w.dmg, " x %d" % w.pellets if w.pellets > 1 else "", w.rpm, w.mag], func(_c: Cell) -> void: put.call(kind),
			func() -> void: _hold(kind, id, "", {}, kind), func(q: Cell) -> void: q.on = l[slot] == id and Game.made(id, kind) == kind; q.tag = ("MAIN" if slot == "main" else "SIDEARM") if q.on else "")
		c.shape = Cell.GUN; c.pic = T; c.at = Menu.thumb("gun", Menu.GUNS.find(id)); _twin(kind, k, Rect2(x + ROOM, y, TWIN_, TALL), id, slot, put)
		for s: String in S: # the base sight, then what there is to buy: the sniper's scope takes the room of two
			var d: Dictionary = Defs.SIGHTS[s]; var n: int = {"dot": 1, "holo": 2}.get(s, 0); var q := _cell(k, Rect2(x + ROOM + TWIN_ + n * 50.0, y, 100 if s == "scope" else 50, TALL), d.name, "%s, for the %s. %s." % [d.name, Defs.gun_name(id, kind), d.note], func(c_: Cell) -> void:
				if _own(c_, "sight", "%s:%s" % [id, s], d): l.sights[id] = s; _done(), func() -> void: _hold(kind, id, s), func(c_: Cell) -> void: _stand(c_, "sight", "%s:%s" % [id, s], d, Game.sight(id, kind) == s))
			q.shape = Cell.SMALL; q.pic = T; q.at = Menu.thumb("small", Menu.SMALLS.find("notch" if s == "iron" and id in Defs.SIDES else s)); if s in ["dot", "holo"]: q.mark = Models.INK[kind][s][Menu.GUNS.find(id)]; q.lit = Models.SIGHT[kind][s].mark
		y += TALL
	for i in 2: # what it brings to a round without guns
		var id: String = Defs.ARMS[i]; var w: Dictionary = Defs.MELEE[id]; var put := func(make: String) -> void: l.arm = id; l.made[id] = make; Sfx.play("pickup"); _done()
		var c := _cell(k, Rect2(x + i * WIDE * 0.5, y, WIDE * 0.5 - TWIN_, 48), Defs.GUN_CLASS[id].replace("Two-handed sword", "Sword"), "%s, for mallet rounds. %s" % [Defs.gun_name(id, kind), "Slow and heavy: it goes through a guard and sends people flying." if id == "hammer" else "Quicker and longer than a hammer, and lighter when it lands."], func(_c: Cell) -> void: put.call(kind),
			func() -> void: _hold(kind, id, "", {}, kind), func(q: Cell) -> void: q.on = l.arm == id and Game.made(id, kind) == kind; q.tag = "MELEE" if q.on else "")
		c.shape = Cell.GUN; c.pic = T; c.at = Menu.thumb("arm", i); _twin(kind, k, Rect2(x + (i + 1) * WIDE * 0.5 - TWIN_, y, TWIN_, 48), id, "arm", put)
	y += 48.0
	for i in 2:
		var id: String = ["stun", "explosive"][i]; var c := _cell(k, Rect2(x + 92 + i * 160.0, y, 160, 42), Defs.MUNITIONS[id], ("Blows up." if id == "explosive" else "Jams nearby pilots' links for a couple of seconds.") + " You start with 2 and can carry 4.", func(_c: Cell) -> void: l.mun = id; Sfx.play("pickup"); _done(), Callable(), func(q: Cell) -> void: q.on = l.mun == id); c.shape = Cell.WIDE_; c.pic = T; c.at = Menu.thumb("small", Menu.SMALLS.find(id))
	y += 42.0; var n := 0; var step_ := (WIDE - 92.0) / Defs.BLADES.size()
	for id: String in Defs.BLADES:
		var d: Dictionary = Defs.BLADES[id]; var g := Models.blade(Models.key("sword", kind), id); var c := _cell(k, Rect2(x + 92 + n * step_ + 1.0, y + 4.0, step_ - 3.0, 36), "", "%s blade: %s." % [d.name, d.note], func(c_: Cell) -> void:
			if _own(c_, "blade", id, d): l.blade = id; _done(), func() -> void: _hold(kind, "sword", "", {}, "", id), func(c_: Cell) -> void: _stand(c_, "blade", id, d, l.blade == id))
		c.shape = Cell.COAT; c.coats = [(g.mid as Color).to_html(false), (g.deep as Color).to_html(false), (g.hot as Color).to_html(false)]; n += 1
	n = 0; var sx: float = SIDE[k] + 14.0; var gap_ := 152.4 / Defs.GLOWS.size()
	for id: String in Defs.SKINS[kind]:
		var d: Dictionary = Defs.SKINS[kind][id]; var c := _cell(k, Rect2(sx + n % 4 * 38.0, 614 + n / 4 * 38, 35, 35), "", "%s: %s." % [d.name, d.get("note", "On every gun")], func(c_: Cell) -> void:
			if _own(c_, "skin", id, d): Game.data.lines[kind].skin = id; _done(), func() -> void: _hold(kind, "", "", Defs.finish(id, kind, l.main, Game.made(l.main, kind))), func(c_: Cell) -> void: _stand(c_, "skin", id, d, Game.data.lines[kind].skin == id))
		c.shape = Cell.COAT; c.coats = [d.a, d.b, d.g]; n += 1

## The same weapon as the other kind makes it. It has to be learnt first.
func _twin(kind: String, k: int, r: Rect2, id: String, slot: String, put: Callable) -> void:
	var l: Dictionary = Game.data.lines[kind].loadout; var them := Game.other(kind); var those: String = Defs.KINDS[them].name + "s"
	var c := _cell(k, r, "", "%s: the %s' version. Shoots the same, looks like theirs." % [Defs.gun_name(id, them), those] if slot != "arm" else "%s: the %s' version. Hits the same, looks like theirs." % [Defs.gun_name(id, them), those], func(c_: Cell) -> void:
		if c_.own: put.call(them)
		else: Sfx.play("deny"); menu.say("Scrap %d more %s with your %s to be able to use theirs." % [Defs.LEARN - Game.learnt(id, kind), those, Defs.gun_name(id, kind)]),
		func() -> void: _hold(kind, id, "", {}, them), func(q: Cell) -> void: q.own = Game.may(id, them, kind); q.on = l[slot] == id and Game.made(id, kind) == them; q.cost = 0; q.tag = "%d/%d" % [Game.learnt(id, kind), Defs.LEARN]; q.more = "" if q.own else " Unlock: %d %s scrapped with your %s, %d so far." % [Defs.LEARN, those, Defs.gun_name(id, kind), Game.learnt(id, kind)])
	c.shape = Cell.TWIN; c.cap = them.to_upper(); c.pic = Menu.pictures(them); c.at = Menu.thumb("gun", Menu.GUNS.find(id)) if id in Menu.GUNS else Menu.thumb("arm", Defs.ARMS.find(id))

func _parts(kind: String, k: int) -> void:
	var o: Dictionary = Game.data.lines[kind].look; var T := Menu.pictures(kind); var x: float = LEFT[k]; var row := 0; const A := 77.6; const B := 83.6
	for s: String in Defs.SLOTS:
		var col := 0
		for q: String in Defs.SETS:
			var d: Dictionary = Defs.SETS[q]; var c := _cell(k, Rect2(x + col * B, 175 + row * 120, A, 101), d.name, "%s." % Defs.PART_NOTES[kind][s][q], func(c_: Cell) -> void:
				if _own(c_, s, q, d): o[s] = q; _done(), func() -> void: var look := o.duplicate(); look[s] = q; _wear(kind, look), func(c_: Cell) -> void: _stand(c_, s, q, d, o[s] == q))
			c.shape = Cell.PART; c.pic = T; c.at = Menu.thumb("part", row, col); col += 1
		row += 1
	var n := 0; var step_: float = 414.0 / Defs.PAINTS[kind].size()
	for id: String in Defs.PAINTS[kind]:
		var d: Dictionary = Defs.PAINTS[kind][id]; var c := _cell(k, Rect2(x + n * step_, 655, step_ - 2.0, 40), "", "%s: %s." % [d.name, d.get("note", "On every plate")], func(c_: Cell) -> void:
			if _own(c_, "paint", id, d): o.paint = id; _done(), func() -> void: var look := o.duplicate(); look.paint = id; _wear(kind, look), func(c_: Cell) -> void: _stand(c_, "paint", id, d, o.paint == id); var base: Array = Defs.COATS[kind][o.torso]; c_.coats = [d.a if d.a != "" else base[0], d.b if d.b != "" else base[1]])
		c.shape = Cell.COAT; n += 1
	n = 0; var sx: float = SIDE[k] + 14.0; var gap_ := 152.4 / Defs.GLOWS.size()
	for id: String in Defs.GLOWS:
		var c := _cell(k, Rect2(sx + n * gap_, 655, gap_ - 3.4, 40), "", "%s lights. In Red v Blue they show your team color." % id.capitalize(), func(_c: Cell) -> void: o.glow = id; Sfx.play("pickup"); _done(), func() -> void: var look := o.duplicate(); look.glow = id; _wear(kind, look), func(c_: Cell) -> void: c_.on = o.glow == id)
		c.shape = Cell.COAT; c.coats = [Defs.GLOWS[id]]; n += 1

# ---------------------------------------------------------------- the d-pad

## Where a press goes is laid down here and not left to the engine, which looks for whatever is nearest and jumped about. The rows of both
## tables run on into one another, so left and right walk along a row from one robot to the other. Up and down keep to their column, also
## across rows with fewer cells. Past either end of a row are the things in the side column: the robot in its window and the coats below it.
var _rows: Array = []        # of both tables, from the top: cells from left to right
var _sides: Array = [[], []] # of either side column: rows of coats
var _col := 0.0              # the column that up and down keep to
var _row := [0, 0]           # the row of the table last left for the side column, on either side
var _keep := false

func _map() -> void:
	_rows = []; _sides = [[], []]; var by := [{}, {}, {}]; var span := [LEFT[0] + ox, LEFT[1] + ox + WIDE]
	for c: Control in get_children(): if c is Cell: (by[2 if c.position.x > span[0] - 1.0 and c.position.x < span[1] else Defs.KINDS.keys().find(c.kind)] as Dictionary).get_or_add(roundi(c.position.y), []).append(c)
	for g in 3:
		var ys: Array = by[g].keys(); ys.sort(); for y: int in ys: var r: Array = by[g][y]; r.sort_custom(func(a: Control, b: Control) -> bool: return a.position.x < b.position.x); (_rows if g == 2 else _sides[g]).append(r)
func _mid(c: Control) -> Vector2: return c.position + c.size * 0.5
## The selection has come to c, by whatever way.
func _here(c: Control) -> void: if not _keep: _col = _mid(c).x
static func _at(rows: Array, c: Control) -> int: return rows.find_custom(func(r: Array) -> bool: return c in r)
## The cell of a row that is in this column, or else the one closest to it.
static func _under(r: Array, x: float) -> Control:
	var best: Control = r[0]; var d := INF
	for c: Control in r: var o := maxf(maxf(c.position.x - x, x - c.position.x - c.size.x), 0.0); if o < d: d = o; best = c
	return best
static func _level(rows: Array, y: float) -> int: # the row closest to this height
	var b := 0; for i in rows.size(): if absf(rows[i][0].position.y + rows[i][0].size.y * 0.5 - y) < absf(rows[b][0].position.y + rows[b][0].size.y * 0.5 - y): b = i
	return b
## What lies in this direction. The same thing again where the page ends.
func beyond(from: Control, d: Vector2i) -> Control:
	var i := _at(_rows, from)
	if i >= 0:
		var r: Array = _rows[i]
		if d.y: return _under(_rows[i + d.y], _col) if i + d.y >= 0 and i + d.y < _rows.size() else from
		var j := r.find(from) + d.x
		if j >= 0 and j < r.size():
			if r[j].kind != from.kind and r[j].shape in [Cell.PART, Cell.COAT]: for c: Cell in r: if c.kind != from.kind and c.on: return c # over to the other robot: to what it wears already
			return r[j]
		var k := 0 if d.x < 0 else 1; var y := _mid(from).y; var b: Control = booths[Defs.KINDS.keys()[k]]; _row[k] = i
		var s: Array = _sides[k][_level(_sides[k], y)]; return b if y < b.position.y + b.size.y or y - b.position.y - b.size.y < absf(_mid(s[0]).y - y) else s[-1 if k == 0 else 0]
	var side := 0 if _mid(from).x < size.x * 0.5 else 1; var S: Array = _sides[side]; var inward := 1 if side == 0 else -1; var edge := func(q: int) -> Control: return _rows[q][0 if side == 0 else -1]
	if from is Booth: return edge.call(_row[side] if edge.call(_row[side]).position.y < from.position.y + from.size.y + 200.0 else 0) if d.x == inward else (_under(S[0], _col) if d.y > 0 else from)
	var h := _at(S, from); if h < 0: return from
	if d.y: return (booths[Defs.KINDS.keys()[side]] if h + d.y < 0 else (_under(S[h + d.y], _col) if h + d.y < S.size() else from))
	var m: int = S[h].find(from) + d.x; return S[h][m] if m >= 0 and m < S[h].size() else (edge.call(_level(_rows, _mid(from).y)) if d.x == inward else from)
const WAYS := {"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT, "ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN}
func steer(from: Control, e: InputEvent) -> void:
	for a: String in WAYS:
		if not e.is_action_pressed(a, true): continue
		from.accept_event(); var to := beyond(from, WAYS[a]); if to == from: return
		_keep = WAYS[a].y != 0; to.grab_focus(); _keep = false; return

# ---------------------------------------------------------------- the columns at the sides

func _side(kind: String, k: int) -> void:
	var tall := page == Menu.CHASSIS; var r := Rect2(SIDE[k], 118 if tall else 48, SLIM, 452 if tall else 290); var b := Booth.new(); b.page = self; b.kind = kind; b.k = k; b.tall = tall; booths[kind] = b
	b.focus_entered.connect(func() -> void: _here(b); menu.say("%s. Its levels, tokens and parts are its own.%s" % [Defs.KINDS[kind].note, "" if Game.data.kind == kind else " Press to pilot it."]); Sfx.nav(); asking = null; _try(b)); b.pressed.connect(func() -> void: menu.become(kind); Sfx.nav("ui_ok", -5.0)); _put(b, r)
	var i := Info.new(); i.page = self; i.kind = kind; i.k = k; i.mouse_filter = MOUSE_FILTER_IGNORE; _put(i, Rect2(SIDE[k], r.end.y, SLIM, 700 - r.end.y))
func _hold(kind: String, id := "", sight := "", skin := {}, make := "", dye := "") -> void:
	var l: Dictionary = Game.data.lines[kind]; var b: Booth = booths[kind]; var g: String = id if id != "" else l.loadout.main; var m := make if make != "" else Game.made(g, kind); var coat: Dictionary = skin if skin.size() else Defs.finish(l.skin, kind, g, m)
	b.take(g, coat, {make = m, sight = sight if sight != "" else Game.sight(g, kind), blade = dye if dye != "" else l.loadout.blade})
## Shows the robot in parts and paint that needn't have been paid for.
func _wear(kind: String, o: Dictionary) -> void: booths[kind].wear(o)

## A robot standing in its own small room, seen through a window.
class Booth extends Button:
	var page: Archive; var kind := ""; var k := 0; var tall := false; var rig: RobotRig; var _t := 0.0; var _cam: Camera3D; var _now := ""; var _has := ""; var _stand_in: Robot # whose hands a hammer is in: the rig wants to know how the fight is going
	func _ready() -> void:
		gui_input.connect(func(e: InputEvent) -> void: page.steer(self, e)); for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i((size - Vector2(4, 24)) * 1.5); add_child(v); var w := Node3D.new(); v.add_child(w)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.sky = page.menu._env.sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.8; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.tonemap_white = 3.0; var we := WorldEnvironment.new(); we.environment = e; w.add_child(we)
		for q: Array in [[Vector3(-40, -28, 0), 1.9, "fff2e0", true], [Vector3(-24, 150, 0), 1.3, "9fe6ff", false], [Vector3(-8, 70, 0), 0.5, "a8c8ff", false]]: var d := DirectionalLight3D.new(); d.rotation_degrees = q[0]; d.light_energy = q[1]; d.light_color = Color(q[2]); d.shadow_enabled = q[3]; d.directional_shadow_max_distance = 9.0; w.add_child(d)
		_cam = Camera3D.new(); _cam.fov = 20.4 if not tall else 22.6; w.add_child(_cam); var off := 0.07 if k == 1 and not tall else 0.0; _cam.position = Vector3(off, 1.12, 5.35 if not tall else 6.4); _cam.look_at_from_position(_cam.position, Vector3(off, 0.96 if tall else 0.91, 0)); rig = RobotRig.new(); rig.calm = 1.0; rig.clean = true; rig.way = "stalk" if k == 1 and not tall else ""; w.add_child(rig)
		var t := TextureRect.new(); t.texture = v.get_texture(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.position = Vector2(2, 22); t.size = size - Vector2(4, 24); t.flip_h = rig.way != ""; t.mouse_filter = MOUSE_FILTER_IGNORE; add_child(t); wear(Game.data.lines[kind].look)
	func wear(o: Dictionary) -> void:
		var c := Defs.coat(kind, o.paint, o); var look := {kind = kind, head = o.head, torso = o.torso, arms = o.arms, legs = o.legs, a = c[0], b = c[1], glow = Defs.GLOWS[o.glow]}; var s := var_to_str(look); if s != _now: _now = s; rig.build(look); _has = ""
		page._hold.call(kind)
	func take(id: String, coat: Dictionary, gear: Dictionary) -> void:
		var s := var_to_str([id, coat, gear]); if s == _has: return
		_has = s; var arm := Defs.MELEE.has(id); if arm and _stand_in == null: _stand_in = Robot.new(); _stand_in.cur = "mallet"
		if arm: _stand_in.loadout = {melee = id}
		rig.fight = _stand_in.duel if arm else null; rig.easy = arm; rig.hold(id, coat, gear); queue_redraw()
	func _exit_tree() -> void: if _stand_in: _stand_in.rig.free(); _stand_in.free(); _stand_in = null
	func _process(dt: float) -> void:
		_t += dt; rig.rotation.y = PI + (-0.28 if k == 0 else (-0.24 if tall else 0.22)) + sin(_t * 0.5 + k) * 0.10 + page.menu.spin * (-1.0 if rig.way != "" else 1.0) * (1.0 if kind == page.menu.near else 0.0); rig.animate(dt, Vector3.ZERO, true, sin(_t * 0.7) * 0.04, false, 0.0)
	func _draw() -> void:
		var L: Color = page.P.line; var mine: bool = Game.data.kind == kind; var r := Rect2(Vector2.ZERO, size); draw_rect(r, Color("1a3643", 0.75)); for q in 5: draw_line(Vector2(0, 60.0 + q * (size.y - 60.0) / 5.0), Vector2(size.x, 60.0 + q * (size.y - 60.0) / 5.0), Style.soft(L, 0.06), 1.0)
		draw_rect(Rect2(0, 0, size.x, 22), L if mine else Color("14303b")); Archive.say(self, Vector2(size.x * 0.5, 16), "%s COMBAT UNIT" % String(Defs.KINDS[kind].name).to_upper(), 15, INK if mine else TEXT, 0.5); draw_rect(r, P_(), false, 3.0 if has_focus() else 1.5); draw_line(Vector2(0, 22), Vector2(size.x, 22), LINE, 1.0)
	func P_() -> Color: return TEXT if has_focus() else LINE

## Under it: how far that robot has got, and what it takes into a match.
class Info extends Control:
	var page: Archive; var kind := ""; var k := 0
	func _draw() -> void:
		var L: Color = page.P.line; var l: Dictionary = Game.data.lines[kind]; var x := 14.0; var w := size.x - 20.0; var y := 18.0; if page.page == Menu.CHASSIS: Archive.say(self, Vector2(size.x * 0.5, 15), "FULL BODY REFERENCE", 14, TEXT, 0.5); y = 40.0
		Archive.say(self, Vector2(x, y), "LVL %02d" % (1 + int(l.xp / 1000)), 18, TEXT, 0.0, 99, "-Bold"); Archive.say(self, Vector2(x + w, y), "%d TOKENS" % l.tokens, 18, page.P.pop, 1.0, 110, "-Bold"); Style.cells(self, Vector2(x, y + 6), Vector2(w, 5), fmod(l.xp, 1000.0) / 1000.0, L, 20)
		if page.page == Menu.CHASSIS: Archive.say(self, Vector2(x, 80), "LIGHTS", 14, HEAD); return
		var o: Dictionary = l.loadout; var q := y + 34.0
		for e: Array in [["MAIN", Defs.gun_name(o.main, Game.made(o.main, kind)), Defs.SIGHTS[Game.sight(o.main, kind)].name + " sight"], ["SIDEARM", Defs.gun_name(o.side, Game.made(o.side, kind)), Defs.SIGHTS[Game.sight(o.side, kind)].name + " sight"], ["MELEE", Defs.gun_name(o.arm, Game.made(o.arm, kind)), Defs.BLADES[o.blade].name if o.arm == "sword" else ""], ["GRENADES", "2 stun" if o.mun == "stun" else "2 explosive", ""]]:
			Archive.say(self, Vector2(x, q), e[0], 13, HEAD); Archive.say(self, Vector2(x + w, q), String(e[2]).to_upper(), 13, HEAD, 1.0); Archive.say(self, Vector2(x, q + 19), String(e[1]).to_upper(), 18, TEXT, 0.0, w, "-Bold"); draw_line(Vector2(x, q + 27), Vector2(x + w, q + 27), Style.soft(L, 0.22), 1.0); q += 45.0
		Archive.say(self, Vector2(x, 270), "WEAPON FINISH", 14, HEAD)

## One square of a table: a picture of the thing, its name, and how matters stand with it.
class Cell extends Button:
	enum {GUN, SMALL, PART, WIDE_, COAT, TWIN}
	var page: Archive; var kind := ""; var pic: Texture2D; var at := Rect2(); var cap := ""; var about := ""; var more := ""; var look: Callable; var how: Callable; var tag := ""; var on := false; var own := true; var cost := -1; var coats := []; var shape := GUN; var mark := ""; var lit := 0 # lit: which mark, as in Models.SIGHT
	func _ready() -> void:
		for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseMotion and e.relative.length() > 0.5 and not has_focus(): grab_focus()
			page.steer(self, e)) # only a real movement: not the page changing under a still cursor
	func show_pic(room: Rect2) -> Rect2: # keeps its shape inside room
		var k := minf(room.size.x / at.size.x, room.size.y / at.size.y); var r := Rect2(room.get_center() - at.size * k * 0.5, at.size * k); draw_texture_rect_region(pic, r, at, Color.WHITE if own else Color(0.60, 0.68, 0.74, 0.92)); return r
	func price(p: Vector2) -> void: # a token and a number, or a lock
		if own: return
		var c: Color = page.P.pop; if cost > 0: Archive.say(self, p, "%d" % cost, 13, c, 1.0, 99, "-Bold"); var h := PackedVector2Array([p + Vector2(-17, -4.5), p + Vector2(-12.5, -9.5), p + Vector2(-8, -4.5), p + Vector2(-12.5, 0.5)]); draw_colored_polygon(h, c)
		else: draw_rect(Rect2(p + Vector2(-9, -7), Vector2(9, 7)), c); draw_arc(p + Vector2(-4.5, -7), 3.0, PI, TAU, 8, c, 1.5, true)
	## A swatch of a pattern.
	func _patches(r: Rect2, c: String) -> void:
		var violet := c.right(2) in ["b2", "70"]; var l := [Color("3f2768"), Color("a08bc6"), Color("1a1426")] if violet else [Color("4a3420"), Color("8f7f58"), Color("1d1e19")]
		if c.right(2) in ["90", "70"]:
			for k in 4: var y := r.position.y + r.size.y * (0.14 + k * 0.24); draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, y + 2), Vector2(r.position.x + r.size.x * 0.5, y - 2.0), Vector2(r.end.x, y + 1), Vector2(r.end.x, y + 3), Vector2(r.position.x + r.size.x * 0.5, y + 1.5)]), l[[0, 2, 0, 1][k]])
			return
		for e: Array in [[0.10, 0.12, 0.46, 0.26, 0], [0.55, 0.42, 0.40, 0.24, 0], [0.12, 0.62, 0.36, 0.22, 1], [0.58, 0.08, 0.34, 0.18, 2], [0.42, 0.76, 0.40, 0.16, 2]]:
			var q := r.position + Vector2(e[0], e[1]) * r.size; var z := Vector2(e[2], e[3]) * r.size; draw_colored_polygon(PackedVector2Array([q + z * Vector2(0.2, 0), q + z * Vector2(0.8, 0.1), q + z * Vector2(1, 0.6), q + z * Vector2(0.6, 1), q + z * Vector2(0.1, 0.8)]), l[e[4]])
	func _draw() -> void:
		var L: Color = page.P.line; var f := has_focus(); var r := Rect2(Vector2.ZERO, size); var ink: Color = INK if on else TEXT
		if shape == COAT:
			var i := r.grow(-3.0); var h := i.size.y * (1.0 if coats.size() == 1 else 0.62); draw_rect(Rect2(i.position, Vector2(i.size.x, h)), Color(String(coats[0]).left(6))); if String(coats[0]).length() > 6: _patches(Rect2(i.position, Vector2(i.size.x, h)), coats[0])
			if coats.size() > 1: draw_rect(Rect2(i.position + Vector2(0, h), Vector2(i.size.x, i.size.y - h)), Color(coats[1])); if coats.size() > 2: draw_rect(Rect2(i.position + Vector2(0, h - 1), Vector2(i.size.x, 3)), Color(coats[2]))
			draw_colored_polygon(PackedVector2Array([i.position, i.position + Vector2(i.size.x * 0.7, 0), i.position + Vector2(0, h * 0.7)]), Color(1, 1, 1, 0.10)); if not own: draw_rect(i, Color(INK, 0.55)); price(r.end - Vector2(5, 6))
			if on: draw_rect(r.grow(-1), L, false, 2.0); draw_rect(Rect2(r.position.x + 3, r.end.y - 6, r.size.x - 6, 3), L)
			elif not f: draw_rect(r.grow(-2.5), LINE, false, 1.0)
			if page.asking == self: draw_rect(i, Color(page.P.pop, 0.9)); Archive.say(self, r.get_center() + Vector2(0, 5), "?", 18, INK, 0.5, 40, "-Bold")
			if f: draw_rect(r.grow(0.5), TEXT, false, 2.5)
			return
		if shape == PART: draw_rect(r, Color("1d3d4b", 0.9))
		if on: draw_rect(r, Color(L, 0.17))
		if f: draw_rect(r, Color(L, 0.20))
		match shape:
			GUN: show_pic(Rect2(4, 12, size.x - 8, size.y - 13)); draw_line(Vector2(0, size.y), size, LINE, 1.0); if on: draw_rect(Rect2(1, 1, 4, size.y - 2), L); var w := 58.0 if tag.length() > 4 else 40.0; draw_rect(Rect2(size.x - w, size.y - 17, w, 16), L); Archive.say(self, Vector2(size.x - w * 0.5, size.y - 4), tag, 13, INK, 0.5)
			SMALL:
				var i := show_pic(Rect2(3, 2, size.x - 6, size.y - 18)); draw_line(Vector2(0, 0), Vector2(0, size.y), LINE, 1.0); draw_line(Vector2(0, size.y), size, LINE, 1.0)
				if mark != "": # what lights up in the window
					var c := Color(mark); var q: Vector2 = i.position + (pic.get_meta("marks") as Dictionary)["holo" if lit > 0 else "dot"] * i.size; if not own: c = c.darkened(0.3)
					if lit == 1: for v: Vector2 in [Vector2(5, 0), Vector2(0, 5)]: draw_line(q - v, q + v, Color(c, 0.35), 3.0); draw_line(q - v, q + v, c, 1.2, true)
					elif lit == 2: draw_circle(q, 2.4, Color(c, 0.3)); draw_circle(q, 1.1, c); for v: Vector2 in [Vector2(0, -1), Vector2(0.866, 0.5), Vector2(-0.866, 0.5)]: draw_line(q + v * 2.8, q + v * 5.6, c, 1.2, true)
					else: draw_circle(q, 3.6, Color(c, 0.28)); draw_circle(q, 1.8, c)
				if on: draw_rect(Rect2(1, size.y - 15, size.x - 2, 14), L)
				Archive.say(self, Vector2(size.x * 0.5, size.y - 4), cap, 13, ink, 0.5); price(Vector2(size.x - 3, 13))
			PART:
				show_pic(Rect2(3, 3, size.x - 6, size.y - 22)); if on: draw_rect(Rect2(1, size.y - 18, size.x - 2, 17), L)
				Archive.say(self, Vector2(size.x * 0.5, size.y - 5), cap, 15, ink, 0.5); price(Vector2(size.x - 5, 15)); draw_rect(r, LINE, false, 1.5)
			WIDE_:
				show_pic(Rect2(4, 4, 46, size.y - 8)); var t := cap.split(" "); Archive.say(self, Vector2(56, size.y * 0.5 - 3), t[0], 15, TEXT); Archive.say(self, Vector2(56, size.y * 0.5 + 13), t[1], 15, TEXT); draw_line(Vector2.ZERO, Vector2(0, size.y), Style.soft(LINE, 0.5), 1.0); if on: draw_rect(Rect2(1, 1, 4, size.y - 2), L); draw_rect(Rect2(size.x - 34, size.y - 18, 34, 17), L); Archive.say(self, Vector2(size.x - 17, size.y - 5), "2 x", 13, INK, 0.5)
			TWIN:
				draw_rect(r, Color(INK, 0.35)); draw_line(Vector2.ZERO, Vector2(0, size.y), LINE, 1.0); draw_line(Vector2(0, size.y), size, LINE, 1.0); show_pic(Rect2(3, 4, size.x - 6, size.y - 25)); if on: draw_rect(Rect2(1, size.y - 15, size.x - 2, 14), L)
				if own: Archive.say(self, Vector2(size.x * 0.5, size.y - 4), cap, 13, ink, 0.5)
				else: Archive.say(self, Vector2(size.x * 0.5 - 6, size.y - 7), tag, 13, HEAD, 0.5); price(Vector2(size.x - 6, size.y - 7)); Style.cells(self, Vector2(5, size.y - 5), Vector2(size.x - 10, 3), clampf(float(tag.get_slice("/", 0)) / Defs.LEARN, 0.0, 1.0), L, 10)
		if page.asking == self: var q := Rect2(size.x * 0.5 - 21, size.y * 0.5 - 9, 42, 18); draw_rect(q, page.P.pop); Archive.say(self, Vector2(size.x * 0.5, q.end.y - 4), "BUY?", 15, INK, 0.5, 40, "-Bold")
		if shape == GUN or shape == WIDE_: Archive.say(self, Vector2(8, 14), cap if shape == GUN else "", 14, TEXT)
		if f: draw_rect(r.grow(-1), TEXT, false, 2.5)
