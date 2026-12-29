class_name Radio extends Node
## The soundtrack: slower tunes in the hangar, drum and bass in the arena, shuffled, so that nothing comes round again before the rest
## has been heard. A round starts its tune so far ahead that the beat drops on GO. Where they come from: mus/README.md.

const HANGAR := 1; const ARENA := 2
## file in mus/ -> [title, who made it, licence, seconds until the beat drops, where it is played: 1 hangar, 2 arena, 3 both]
const LIST := {
	"system_daemon": ["System Daemon", "congusbongus", "CC BY 3.0", 22.55, 2], "null_function": ["Null Function", "congusbongus", "CC BY 4.0", 14.60, 2],
	"final_hour": ["Final Hour", "isaiah658", "CC0", 0.0, 2], "shortcuts": ["Shortcuts", "Zane Little Music", "CC0", 11.50, 2],
	"petrolgirl": ["petrolgirl", "DREADNOUGHT", "CC BY 3.0", 20.10, 2], "kolskaya": ["kol'skaya sverkhglubokaya skvazhina (instrumental)", "DREADNOUGHT", "CC BY 3.0", 69.40, 2],
	"krull_dimension": ["krull dimension (instrumental)", "1thermidor226", "CC BY 3.0", 43.85, 2], "c_algebra": ["c* algebra", "1thermidor226", "CC BY 3.0", 45.75, 2],
	"hammer": ["Hammer", "Yubatake", "CC BY 4.0", 21.70, 2], "antennas_to_kevin": ["Like Antennas To Kevin", "AndyGun11", "CC BY 4.0", 0.0, 2],
	"glory_days": ["Glory Days", "Tricks & Traps", "CC0", 65.20, 2], "passing_timeline": ["Passing Timeline", "Tricks & Traps", "CC0", 41.90, 2], "psychic": ["Psychic", "Tricks & Traps", "CC0", 5.05, 2],
	"hyper_ultra": ["Hyper Ultra-Racing", "cynicmusic", "CC0", 11.25, 2], "loop_47": ["Drum and bass", "bertsz", "CC0", 0.0, 2], "donuordame": ["Donuordame", "Sudocolon", "CC0", 0.0, 2],
	"surf_riot": ["Surf Riot", "joeBaxterWebb", "CC BY 4.0", 12.70, 2], "perfect_time": ["Perfect time for run (remastered)", "Android128", "CC BY 3.0", 18.60, 2],
	"bright_glitch": ["bright glitch d'n'b theme piano", "obscure music", "CC0", 34.20, 3], "old_broken_radio": ["Lo-fi chiptune glitch D'n'B", "obscure music", "CC0", 1.30, 3],
	"another_step_back": ["Another Step Back", "Of Far Different Nature", "CC BY 4.0", 22.75, 3], "five_twenty_seven": ["Strange d'n'b piano theme", "obscure music", "CC0", 0.0, 1],
	"hypnotic_chill": ["Hypnotic Chill", "cynicmusic", "CC0", 0.0, 1], "black_diamond": ["Black Diamond", "Joth", "CC0", 0.0, 1],
}
var now := ""                # what is playing
var where := 0               # HANGAR or ARENA
var slim := false            # one thin line only: the page has something else in that corner
var rush := false            # the last half minute: the music comes up
var _p: Array[AudioStreamPlayer] = []
var _vol := [0.0, 0.0]       # of either player: one comes, the other goes
var _i := 0
var _bag := {HANGAR: [], ARENA: []}
var _want := ""              # on its way from the disk
var _drop := 0               # when the beat should drop, in ticks; 0: from the start, at once
var _level := 0.0
var _card: Card

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Music"; p.volume_db = -80.0; add_child(p); _p.append(p)
	var l := CanvasLayer.new(); l.layer = 60; add_child(l); _card = Card.new(); _card.radio = self; l.add_child(_card)

static func skipped(id: String) -> bool: return id in Game.data.set.skip
## The next tune for the hangar or the arena. Left out are the ones the pilot has switched off, unless that is all of them.
func pick(w: int) -> String:
	var fit := func(k: String) -> bool: return int(LIST[k][4]) & w and not skipped(k)
	var b: Array = _bag[w].filter(fit)
	if b.is_empty(): b = LIST.keys().filter(fit); b.shuffle(); if b.size() > 1 and b[-1] == now: b.push_front(b.pop_back())
	var id: String = b.pop_back() if b.size() else ""; _bag[w] = b; return id

## Plays one, from the start, or with its beat dropping so many seconds from now.
func tune(id: String, drop := -1.0) -> void:
	_want = id; _drop = Time.get_ticks_msec() + int(drop * 1000.0) if drop >= 0.0 else 0
	if id == "": _vol[_i] = minf(_vol[_i], 0.999); now = ""; return
	ResourceLoader.load_threaded_request("res://mus/%s.ogg" % id)
func round_(sec: float) -> void: where = ARENA; tune(pick(ARENA), sec)
func home() -> void: where = HANGAR; tune(pick(HANGAR))

func _process(dt: float) -> void:
	if _want != "":
		var path := "res://mus/%s.ogg" % _want; var st := ResourceLoader.load_threaded_get_status(path); var wait := maxf(0.0, (_drop - Time.get_ticks_msec()) / 1000.0) if _drop else 0.0; var beat: float = LIST[_want][3] if _drop else 0.0
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			if wait <= beat + dt * 0.5: # not before there is just enough time left
				_i = 1 - _i; var p := _p[_i]; p.stream = ResourceLoader.load_threaded_get(path); p.play(maxf(0.0, beat - wait)); _vol[_i] = 1.0 if beat - wait < 0.1 else 0.0; now = _want; _want = ""; _card.show_for(now)
		elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS: _want = ""
	_level = move_toward(_level, 0.0 if where != ARENA else (-1.0 if rush else -4.0), dt * 6.0)
	for i in 2:
		var on := i == _i and now != "" and _want == "" or (i == _i and _want != "" and _drop == 0 and _p[i].playing)
		_vol[i] = move_toward(_vol[i], 1.0 if on else 0.0, dt / (0.6 if on else 1.4)); var p := _p[i]
		if p.playing: p.volume_db = linear_to_db(maxf(0.0001, _vol[i])) + _level; if _vol[i] <= 0.0: p.stop(); p.stream = null
	if now != "" and _want == "" and (not _p[_i].playing or _p[_i].get_playback_position() > _p[_i].stream.get_length() - 1.3): tune(pick(where) if where else "")

## What is playing, and who made it: in the top right corner of the hangar, at the foot of the screen in the arena, for a few seconds.
class Card extends Control:
	var radio: Radio
	var t := 99.0
	var title := ""; var by := ""; var P := {}
	func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
	func show_for(id: String) -> void: var e: Array = Radio.LIST[id]; title = e[0]; by = e[1]; t = 0.0; P = Style.palette(Style.tint()); visible = AudioServer.get_bus_volume_db(2) > -60.0
	func _process(dt: float) -> void: if visible: t += dt; queue_redraw(); visible = t < 6.0
	func _draw() -> void:
		var a := smoothstep(0.0, 0.35, t) * smoothstep(6.0, 5.2, t); var F := Style.font("-Bold"); var G := Style.font("-Semibold"); var s := title.to_upper(); var u := "   " + by; var w := Style.wide(F, s, 17) + Style.wide(G, u, 16) + 58.0
		if radio.where == Radio.HANGAR and radio.slim:
			var n := Style.wide(F, s, 14) + Style.wide(G, u, 14) + 12.0; var e := size.x - 34.0 - n; draw_rect(Rect2(e, 22, n, 22), Color(P.dark, 0.8 * a)); draw_rect(Rect2(e, 22, 3, 22), Color(P.line, a))
			draw_string(F, Vector2(e + 9, 38), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(P.ink, a)); draw_string(G, Vector2(e + 9 + Style.wide(F, s, 14), 38), u, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(P.line, a)); return
		if radio.where == Radio.HANGAR: # there is room for two lines there
			w = maxf(Style.wide(F, s, 17), Style.wide(G, by, 15)) + 60.0; var e := maxf(size.x - 46.0 - w, minf(size.x * 0.5 + 296.0, size.x - 14.0 - w)); draw_rect(Rect2(e, 44, w, 46), Color(P.dark, 0.72 * a)); draw_rect(Rect2(e, 44, 3, 46), Color(P.line, a)); for i in 5: var h := 5.0 + 24.0 * absf(sin(t * (5.1 + i * 1.7) + i * 1.3)); draw_rect(Rect2(e + 14 + i * 5, 81.0 - h, 3, h), Color(P.line, 0.9 * a))
			draw_string(F, Vector2(e + 48, 64), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(P.ink, a)); draw_string(G, Vector2(e + 48, 82), by, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(P.line, a)); return
		var x := size.x - w - 34.0; var y := size.y - 40.0; draw_rect(Rect2(x, y, w, 27), Color(P.dark, 0.72 * a)); draw_rect(Rect2(x, y, 3, 27), Color(P.line, a))
		for i in 5: var h := 4.0 + 13.0 * absf(sin(t * (5.1 + i * 1.7) + i * 1.3)); draw_rect(Rect2(x + 14 + i * 5, y + 22.0 - h, 3, h), Color(P.line, 0.9 * a))
		draw_string(F, Vector2(x + 46, y + 19), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(P.ink, a)); draw_string(G, Vector2(x + 46 + Style.wide(F, s, 17), y + 19), u, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(P.line, a))
