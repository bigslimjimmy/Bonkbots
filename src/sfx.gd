extends Node
## Autoload "Sfx". The sounds lie in snd/, several takes of each, made by dev/sound.py out of recordings and physics; the music is
## synthesised here at startup. Loud things are heard the way they would be: near ones crack, far ones thump and arrive late,
## what is behind a wall comes dull or round the corner, and the place itself goes quiet under gunfire.

const RATE := 22050
const SPEED := 343.0         # of sound, metres a second
var bank := {}               # name -> its takes
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _own: Array[AudioStreamPlayer] = []  # the pilot's own shots
var _i3 := 0
var _i2 := 0
var _io := 0
var _music: AudioStreamPlayer
var _task := -1
var _last := {}              # name -> the take played last, so that none is heard twice running
var _due: Array = []         # [seconds until, what to do]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Effects", "Music"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for b: Array in [["Edge", 2600.0, -3.0], ["Behind", 750.0, -9.0]]: # around a corner, and through a wall
		var i := AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, "Effects"); AudioServer.set_bus_volume_db(i, b[2])
		var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = b[1]; lp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(i, lp)
	var air := AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(air, "Air") # wind and water make way for shots
	var duck := AudioEffectCompressor.new(); duck.sidechain = "Effects"; duck.threshold = -26.0; duck.ratio = 5.0; duck.attack_us = 4000.0; duck.release_ms = 700.0; AudioServer.add_bus_effect(air, duck)
	_room = AudioEffectReverb.new(); _room.wet = 0.0; _room.dry = 1.0; _room.room_size = 0.3; _room.damping = 0.6; _room.hipass = 0.15; AudioServer.add_bus_effect(1, _room)
	for i in 44: _p3.append(_ear(260.0))
	for i in 10:
		var p := AudioStreamPlayer.new(); p.bus = "Effects"; add_child(p); _p2.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new(); p.bus = "Effects"; add_child(p); _own.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	_bed = AudioStreamPlayer.new(); _bed.bus = "Air"; _bed.volume_db = -60.0; add_child(_bed)
	volumes()
	_task = WorkerThreadPool.add_task(_load)

func _ear(reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = "Effects"; p.unit_size = 14.0; p.max_distance = reach; p.attenuation_filter_cutoff_hz = 9000; p.panning_strength = 1.4; p.area_mask = 0; add_child(p); return p

func _exit_tree() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)

func volumes() -> void:
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(0.0001, Game.data.set.sfx)) - 3.0) # headroom: many things are loud at once
	AudioServer.set_bus_volume_db(2, linear_to_db(maxf(0.0001, Game.data.set.music * 0.5)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Air"), linear_to_db(maxf(0.0001, Game.data.set.sfx)))

func _load() -> void:
	var b := {}
	for f: String in ResourceLoader.list_directory("res://snd"):
		if not f.get_extension() in ["wav", "ogg"]: continue
		var s: AudioStream = load("res://snd/" + f)
		if s == null: continue
		var n := f.get_basename(); var id := n.trim_prefix("loop_"); var i := id.rfind("_")
		if i > 0 and id.substr(i + 1).is_valid_int(): id = id.left(i)
		if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = true
		elif n.begins_with("loop_"): var w := s as AudioStreamWAV; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = roundi(w.get_length() * w.mix_rate)
		if not b.has(id): b[id] = []
		b[id].append(s)
	(func() -> void: bank = b).call_deferred()
	_song()

# ---------------------------------------------------------------- walls between you and the noise

var _room: AudioEffectReverb
var _probe := 0
var _walls := 0.0            # 0 out in the open, 1 shut in a small room
const PROBES := [Vector3(1, 0.1, 0), Vector3(-1, 0.1, 0), Vector3(0, 0.1, 1), Vector3(0, 0.1, -1), Vector3(0.2, 1, 0.1), Vector3(-0.3, 0.8, -0.3)]

func _blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool: return not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

## How a sound gets from there to the ear: [bus, where it seems to come from, extra dB]. In the open it's simply there. Behind a
## wall it comes, duller, from the nearest opening: over the top or round either side. With no way round, only the thud is left.
func hears(from: Vector3) -> Array:
	var vp := get_viewport(); var cam := vp.get_camera_3d() if vp else null
	if cam == null or not cam.is_inside_tree(): return ["Effects", from, 0.0]
	var ear := cam.global_position; var to := from - ear; var d := to.length()
	if d < 1.5 or d > 200.0: return ["Effects", from, 0.0]
	var space := cam.get_world_3d().direct_space_state; var n := to / d; var aim := from - n * minf(0.4, d * 0.2) # not into the wall it hit
	if not _blocked(space, ear, aim): return ["Effects", from, 0.0]
	var side := n.cross(cam.global_basis.y); side = side.normalized() if side.length() > 0.1 else cam.global_basis.x; var over := side.cross(n)
	for reach: float in [1.6, 4.0, 8.0]:
		for way: Vector3 in [side, -side, over]:
			var gap: Vector3 = ear + n * minf(d * 0.5, reach * 1.5) + way * reach
			if not _blocked(space, ear, gap) and not _blocked(space, gap, aim):
				var far := ear.distance_to(gap) + gap.distance_to(aim)
				return ["Edge", ear + (gap - ear).normalized() * far, -reach * 0.35]
	return ["Behind", from, 0.0]

## Feels out the size of the room around the camera, one ray a tick, for the echo.
func _physics_process(_dt: float) -> void:
	if Engine.get_physics_frames() % 6 != 0: return
	var cam := get_viewport().get_camera_3d(); if cam == null or Game.menu_open: _walls = lerpf(_walls, 0.0, 0.1); _room.wet = _walls * 0.22; return
	_probe = (_probe + 1) % PROBES.size(); var v: Vector3 = PROBES[_probe].normalized() * 26.0; var h := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + v, 1))
	var near := 1.0 - cam.global_position.distance_to(h.position) / 26.0 if h else 0.0
	_walls = lerpf(_walls, near, 0.10); _room.wet = clampf(_walls - 0.25, 0.0, 0.6) * 0.45; _room.room_size = lerpf(0.75, 0.25, _walls)

## One of the takes, never the same twice running.
func _take(id: String) -> AudioStream:
	var l: Array = bank[id]; var i := 0
	if l.size() > 1: i = randi() % (l.size() - 1); if i >= int(_last.get(id, l.size())): i += 1
	_last[id] = i; return l[i]

## A free voice, or else the one that has been talking longest.
func _voice() -> AudioStreamPlayer3D:
	for k in _p3.size():
		_i3 = (_i3 + 1) % _p3.size()
		if not _p3[_i3].playing: return _p3[_i3]
	_i3 = (_i3 + 1) % _p3.size(); return _p3[_i3]

func _at(id: String, way: Array, db: float, pitch: float) -> void:
	var p := _voice(); p.bus = way[0]; p.global_position = way[1]; p.reset_physics_interpolation(); p.stream = _take(id); p.volume_db = db + float(way[2]); p.max_db = minf(0.0, p.volume_db + 3.0); p.pitch_scale = pitch * randf_range(0.97, 1.03); p.play()

func play(id: String, pos: Variant = null, db := 0.0, pitch := 1.0) -> void:
	if not bank.has(id) or (pos != null and not (pos as Vector3).is_finite()): return
	if pos != null: _at(id, hears(pos), db, pitch); return
	_i2 = (_i2 + 1) % _p2.size(); var p := _p2[_i2]; p.stream = _take(id); p.volume_db = db; p.pitch_scale = pitch * randf_range(0.98, 1.02); p.play()

func later(sec: float, what: Callable) -> void:
	if _due.size() < 80: _due.append([sec, what])

func _camera() -> Camera3D: var vp := get_viewport(); var c := vp.get_camera_3d() if vp else null; return c if c and c.is_inside_tree() else null

# ---------------------------------------------------------------- gunfire

const LOUD := {"rifle": -6.5, "smg": -8.5, "lmg": -5.5, "shotgun": -2.5, "sniper": -1.5, "pistol": -6.5, "magnum": -3.0, "machpistol": -8.5, "minigun": -8.0, "missile": -3.0}
const BIG := ["lmg", "shotgun", "sniper", "magnum", "missile", "minigun"]
var _heard := {}             # whose -> [when, how it gets here]
var _run := 0                # own shots in this burst
var _run_t := 0.0

## The pilot's own weapon: in both ears, and the hills answer when the burst is over. left: how full the magazine still is.
func mine(id: String, left := 1.0, alien := false) -> void:
	var n := "x_" + id if alien and bank.has("my_x_" + id) else id
	if not bank.has("my_" + n): play(id, null, float(LOUD.get(id, -4.0))); return
	_io = (_io + 1) % _own.size(); var p := _own[_io]; p.stream = _take("my_" + n); p.volume_db = float(LOUD.get(id, -6.0)) - (3.5 if alien else 0.0); p.pitch_scale = randf_range(0.985, 1.015); p.play()
	_run = _run + 1 if _run_t > 0.0 else 1; _run_t = 0.17
	if left < 0.2 and left > 0.0 and not id in BIG: play("empty", null, -13.0, 1.25) # the magazine sounds hollow

## Somebody else's. key: who, so that where the sound gets through is not worked out afresh for every round.
func shot(id: String, pos: Vector3, key := -1, alien := false) -> void:
	var c := _camera()
	if c == null or not pos.is_finite() or not bank.has(id): return
	var d := c.global_position.distance_to(pos)
	if d > 240.0: return
	var h: Array = _heard.get(key, []); var now := Time.get_ticks_msec()
	if h.is_empty() or now - int(h[0]) > 130 or key < 0: h = [now, hears(pos)]; _heard[key] = h
	var way: Array = h[1]; if way[0] != "Edge": way = [way[0], pos, way[2]]
	var db: float = float(LOUD.get(id, -4.0)) - (6.5 if alien else 3.0); var k := smoothstep(28.0, 95.0, d); var wait := d / SPEED if d > 10.0 else 0.0
	if k < 0.97: var v := db + linear_to_db(cos(k * PI * 0.5)); _soon(wait, "x_" + id if alien and bank.has("x_" + id) else id, way, v)
	if k > 0.04 and way[0] == "Effects": var v := db + 5.0 + linear_to_db(sin(k * PI * 0.5)); _soon(wait, "far_heavy" if id in BIG else "far_light", way, v)

func _soon(wait: float, id: String, way: Array, db: float, pitch := 1.0) -> void:
	if not bank.has(id): return
	if wait < 0.02: _at(id, way, db, pitch)
	else: later(wait, _at.bind(id, way, db, pitch))

## An explosion: seen first, heard after.
func bang(id: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var c := _camera()
	if c == null or not pos.is_finite(): play(id, pos, db, pitch); return
	var d := c.global_position.distance_to(pos); var way := hears(pos); var k := smoothstep(35.0, 120.0, d) if way[0] == "Effects" else 0.0; var wait := d / SPEED if d > 10.0 else 0.0
	if k < 0.97: _soon(wait, id, way, db - 4.0 + linear_to_db(cos(k * PI * 0.5)), pitch)
	if k > 0.04: _soon(wait, "boom_far", way, db + linear_to_db(sin(k * PI * 0.5)), pitch)

## A round goes past the ear.
func passes(a: Vector3, b: Vector3) -> void:
	var c := _camera()
	if c == null: return
	var e := c.global_position; var q := Geometry3D.get_closest_point_to_segment(e, a, b); var d := e.distance_to(q)
	if d < 3.2 and d > 0.15 and q.distance_to(a) > 5.0 and q.distance_to(b) > 0.6: _spare("snap", q, lerpf(-8.0, -18.0, d / 3.2), 4, 1.0)

# ---------------------------------------------------------------- the small stuff: impacts, cases, feet

var _budget := {}            # name -> how many have been heard lately
func _spare(id: String, pos: Vector3, db: float, most: int, pitch := 1.0) -> void:
	var n: float = _budget.get(id, 0.0)
	if n >= most or not bank.has(id): return
	_budget[id] = n + 1.0; _at(id, ["Effects", pos, 0.0], db, pitch)

func _close(p: Vector3, r: float) -> bool: var c := _camera(); return c != null and p.is_finite() and c.global_position.distance_squared_to(p) < r * r

## A round lands in the scenery. on: "earth", "snow", "stone" or "metal"; k: how hard the weapon hits.
func lands(on: String, p: Vector3, k: float, small := false) -> void:
	if not _close(p, 75.0): return
	_spare("hit_" + (on if bank.has("hit_" + on) else "stone"), p, -14.0 + 5.0 * (k - 1.0) - (6.0 if small else 0.0), 3)
	if on in ["metal", "stone"] and not small and randf() < 0.13: _spare("ricochet", p, -17.0, 1, randf_range(0.85, 1.2))
## A round finds armour. mine: it was the pilot who fired it.
func clank(p: Vector3, small := false) -> void:
	if _close(p, 75.0) and not _close(p, 1.4): _spare("armour", p, -11.0 - (6.0 if small else 0.0), 3)
func drops(id: String, p: Vector3, sec: float, on: String) -> void:
	if not _close(p, 9.0): return
	var soft := on in ["earth", "snow"]
	later(sec, func() -> void: _spare("shell" if id == "shotgun" else "case", p, -24.0 if soft else -14.0, 3, (0.7 if id in ["sniper", "lmg"] else 1.0) * (0.75 if soft else 1.0)))
## A foot comes down.
func step(on: String, p: Vector3, own: bool, speed: float) -> void:
	if not own and not _close(p, 48.0): return
	var id := "step_" + on; if not bank.has(id): id = "step_stone"
	var db := lerpf(-9.0, 0.0, clampf((speed - 2.0) / 8.0, 0.0, 1.0)); if not bank.has(id): return
	if own: play(id, null, db - 15.0)
	else: _at(id, hears(p), db - 12.0, 1.0)

# ---------------------------------------------------------------- the place

var _bed: AudioStreamPlayer
var _place := ""
var rush := false            # the last half minute: the music comes back up
const PLACES := {"verdant": "valley", "spindle": "valley", "overgrowth": "valley", "redline": "desert", "whiteout": "blizzard", "cinder": "fire", "shatterbelt": "valley", "quarantine": "ward", "narrows": "rain", "longdrop": "desert", "vesper": "space"}
## What the arena sounds like when nobody is shooting. "" for silence.
func place(id: String) -> void: _place = ("amb_" + str(PLACES.get(id, "valley"))) if id != "" else ""
## Something in the arena that makes a noise of its own, such as falling water.
func spot(on: Node3D, id: String, p: Vector3, db: float, reach: float) -> void:
	var s := AudioStreamPlayer3D.new(); s.bus = "Air"; s.unit_size = reach * 0.16; s.max_distance = reach; s.volume_db = db; s.area_mask = 0; s.attenuation_filter_cutoff_hz = 4500; s.position = p; s.set_meta("snd", id); on.add_child(s); _spots.append(s)
var _spots: Array = []

func _air(dt: float) -> void:
	var want: AudioStream = bank[_place][0] if bank.has(_place) else null
	if _bed.stream != want:
		_bed.volume_db -= dt * 60.0
		if _bed.volume_db < -50.0 or not _bed.playing: _bed.stream = want; _bed.volume_db = -50.0; if want: _bed.play(randf() * 8.0)
	elif want: _bed.volume_db = move_toward(_bed.volume_db, -15.0, dt * 22.0)
	for i in range(_spots.size() - 1, -1, -1):
		var s: Variant = _spots[i]
		if not is_instance_valid(s): _spots.remove_at(i); continue
		var id: String = s.get_meta("snd"); if s.stream == null and bank.has(id) and s.is_inside_tree(): s.stream = bank[id][0]; s.play(randf() * 3.0)

# ---------------------------------------------------------------- lasting sounds

## A sound that lasts as long as somebody keeps asking for it: charging, beams. key says whose it is.
var _hums: Array = []       # [player, key, seconds left]
func hum(key: int, id: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not bank.has(id) or not pos.is_finite(): return
	var h: Array = []; var s: AudioStream = bank[id][0]
	for e: Array in _hums: if e[2] > 0.0 and e[1] == key: h = e; break
	if h.is_empty():
		for e: Array in _hums: if e[2] <= 0.0: h = e; break
		if h.is_empty():
			if _hums.size() >= 10: return
			h = [_ear(200.0), key, 0.0]; _hums.append(h)
		h[1] = key; h[0].stream = s; h[0].global_position = pos; h[0].reset_physics_interpolation(); h[0].play()
	elif h[0].stream != s: h[0].stream = s; h[0].play()
	h[2] = 0.12; h[0].global_position = pos; h[0].volume_db = db; h[0].max_db = minf(0.0, db + 3.0); h[0].pitch_scale = clampf(pitch, 0.1, 4.0)

func _process(dt: float) -> void:
	for h: Array in _hums: if h[2] > 0.0: h[2] -= dt; if h[2] <= 0.0: h[0].stop()
	for k: String in _budget: _budget[k] = maxf(0.0, float(_budget[k]) - dt * 28.0)
	if _due.size():
		var now := []; var keep := []
		for e: Array in _due: e[0] -= dt; (now if e[0] <= 0.0 else keep).append(e)
		_due = keep; for e: Array in now: if (e[1] as Callable).is_valid(): e[1].call()
	if _run_t > 0.0:
		_run_t -= dt
		if _run_t <= 0.0 and _run >= 3 and _walls < 0.6: play("tail", null, -15.0 + minf(_run, 12.0) * 0.4 - _walls * 10.0)
	_air(dt)
	_music.volume_db = move_toward(_music.volume_db, 0.0 if _place == "" else (-3.0 if rush else -10.0), dt * 6.0)

func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var b := PackedByteArray(); b.resize(s.size() * 2)
	for i in s.size(): b.encode_s16(i * 2, int(clampf(s[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = s.size()
	return w

func _song() -> void:
	var bpm := 132.0; var st := 60.0 / bpm / 4.0; var steps := 128
	var n := int(steps * st * RATE); var s := PackedFloat32Array(); s.resize(n)
	var root := [55.0, 55.0, 65.41, 49.0]; var arp := [1.0, 1.5, 2.0, 2.378, 3.0, 2.378, 2.0, 1.5]
	var saw := 0.0; var a := 0.0; var lp := 0.0; var ph := 0.0; var ln := 0.0
	for i in n:
		var t := i / float(RATE); var k := int(t / st); var f := t / st - k; var bar := (k / 32) % 4; var r: float = root[bar]
		var beat := fmod(t, st * 4.0)
		ph = fmod(48.0 * beat + 9.0 * (1.0 - exp(-beat * 38.0)), 1.0)
		var kick := sin(ph * TAU) * exp(-beat * 9.0)
		saw = fmod(saw + r * (2.0 if k % 8 in [3, 6] else 1.0) / RATE, 1.0)
		var cut := 0.05 + 0.16 * exp(-f * 3.0) * (0.6 + 0.4 * sin(t * 0.8))
		lp += ((saw * 2.0 - 1.0) - lp) * cut
		a = fmod(a + r * 4.0 * arp[(k + bar) % 8] / RATE, 1.0)
		var pl := (1.0 if a < 0.3 else -1.0) * exp(-f * 4.0) * (0.09 if k >= 32 else 0.03)
		var w := randf() * 2.0 - 1.0
		var hat := (w - ln) * exp(-f * (7.0 if k % 4 == 2 else 22.0)) * (0.09 if k % 2 == 0 else 0.05); ln = w
		var sn := w * exp(-fmod(t + st * 4.0, st * 8.0) * 14.0) * 0.28
		s[i] = kick * 0.6 + lp * 0.55 * minf(1.0, beat * 6.0 + 0.25) + pl + hat + sn
	var wav := _wav(s, true)
	(func(): _music.stream = wav; _music.play()).call_deferred()
