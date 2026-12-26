extends Node
## Autoload "Sfx": every sound is synthesised at startup, so there are no audio files.

const RATE := 22050
var bank := {}
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _i3 := 0
var _i2 := 0
var _music: AudioStreamPlayer
var _task := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Effects", "Music"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for b: Array in [["Edge", 2600.0, -3.0], ["Behind", 750.0, -9.0]]: # around a corner, and through a wall
		var i := AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, "Effects"); AudioServer.set_bus_volume_db(i, b[2])
		var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = b[1]; lp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(i, lp)
	_room = AudioEffectReverb.new(); _room.wet = 0.0; _room.dry = 1.0; _room.room_size = 0.3; _room.damping = 0.6; _room.hipass = 0.15; AudioServer.add_bus_effect(1, _room)
	for i in 28:
		var p := AudioStreamPlayer3D.new(); p.bus = "Effects"; p.unit_size = 14.0; p.max_distance = 260.0; p.attenuation_filter_cutoff_hz = 9000; p.panning_strength = 1.4
		add_child(p); _p3.append(p)
	for i in 10:
		var p := AudioStreamPlayer.new(); p.bus = "Effects"; add_child(p); _p2.append(p)
	_music = AudioStreamPlayer.new(); _music.bus = "Music"; add_child(_music)
	volumes()
	_task = WorkerThreadPool.add_task(_synth)

func _exit_tree() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)

func volumes() -> void:
	AudioServer.set_bus_volume_db(1, linear_to_db(maxf(0.0001, Game.data.set.sfx)))
	AudioServer.set_bus_volume_db(2, linear_to_db(maxf(0.0001, Game.data.set.music * 0.5)))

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

func play(id: String, pos: Variant = null, db := 0.0, pitch := 1.0) -> void:
	if not bank.has(id) or (pos != null and not (pos as Vector3).is_finite()): return
	var p: Node
	if pos == null: _i2 = (_i2 + 1) % _p2.size(); p = _p2[_i2]
	else: _i3 = (_i3 + 1) % _p3.size(); p = _p3[_i3]; var way := hears(pos); p.bus = way[0]; db += way[2]; p.global_position = way[1]; p.reset_physics_interpolation()
	p.stream = bank[id]; p.volume_db = db; p.pitch_scale = pitch * randf_range(0.96, 1.04); p.play()

## A sound that lasts as long as somebody keeps asking for it: charging, beams. key says whose it is.
var _hums: Array = []       # [player, key, seconds left]
func hum(key: int, id: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not bank.has(id) or not pos.is_finite(): return
	var h: Array = []
	for e: Array in _hums: if e[2] > 0.0 and e[1] == key: h = e; break
	if h.is_empty():
		for e: Array in _hums: if e[2] <= 0.0: h = e; break
		if h.is_empty():
			if _hums.size() >= 6: return
			var p := AudioStreamPlayer3D.new(); p.bus = "Effects"; p.unit_size = 14.0; p.max_distance = 200.0; p.attenuation_filter_cutoff_hz = 9000; p.panning_strength = 1.4; add_child(p); h = [p, key, 0.0]; _hums.append(h)
		h[1] = key; h[0].stream = bank[id]; h[0].global_position = pos; h[0].reset_physics_interpolation(); h[0].play()
	elif h[0].stream != bank[id]: h[0].stream = bank[id]; h[0].play()
	h[2] = 0.12; h[0].global_position = pos; h[0].volume_db = db; h[0].pitch_scale = clampf(pitch, 0.1, 4.0)
func _process(dt: float) -> void:
	for h: Array in _hums: if h[2] > 0.0: h[2] -= dt; if h[2] <= 0.0: h[0].stop()

func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var b := PackedByteArray(); b.resize(s.size() * 2)
	for i in s.size(): b.encode_s16(i * 2, int(clampf(s[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = s.size()
	return w

## noise burst + falling tone: covers most weapons. lp is noise dullness 0..1.
func _hit(id: String, dur: float, f0: float, f1: float, tone: float, nz: float, lp: float, decay: float, sq := 0.0) -> void:
	var n := int(dur * RATE); var s := PackedFloat32Array(); s.resize(n)
	var ph := 0.0; var l := 0.0
	for i in n:
		var t := i / float(n); var env := exp(-t * decay) * minf(1.0, i / 30.0) * (1.0 - t)
		ph += lerpf(f0, f1, sqrt(t)) / RATE
		l = lerpf(randf() * 2.0 - 1.0, l, lp)
		var w := sin(ph * TAU); if sq > 0.0: w = lerpf(w, signf(w), sq)
		s[i] = (w * tone + l * nz * (1.0 + lp * 1.5)) * env
	bank[id] = _wav(s)

func _notes(id: String, seq: Array, step: float, decay: float, vol := 0.35) -> void:
	var n := int((seq.size() * step + 0.25) * RATE); var s := PackedFloat32Array(); s.resize(n)
	for k in seq.size():
		var st := int(k * step * RATE); var ph := 0.0
		for i in mini(int(0.3 * RATE), n - st):
			ph += seq[k] / RATE
			s[st + i] += (sin(ph * TAU) + 0.3 * signf(sin(ph * TAU * 2.0))) * exp(-i * decay / RATE) * vol * minf(1.0, i / 40.0)
	bank[id] = _wav(s)

func _boing(id: String, dur: float, f: float, wob: float) -> void:
	var n := int(dur * RATE); var s := PackedFloat32Array(); s.resize(n); var ph := 0.0
	for i in n:
		var t := i / float(RATE)
		ph += f * (1.0 + 0.9 * t / dur + 0.35 * sin(t * wob * TAU) * exp(-t * 3.0)) / RATE
		s[i] = (sin(ph * TAU) + 0.35 * sin(ph * TAU * 3.0)) * 0.6 * exp(-t * 5.0 / dur) * minf(1.0, i / 40.0)
	bank[id] = _wav(s)

func _synth() -> void:
	_hit("rifle", 0.22, 420, 70, 0.5, 0.7, 0.35, 9.0, 0.5)
	_hit("smg", 0.13, 620, 130, 0.45, 0.6, 0.2, 8.0, 0.5)
	_hit("lmg", 0.26, 260, 50, 0.7, 0.7, 0.55, 9.0, 0.5)
	_hit("shotgun", 0.5, 200, 38, 0.8, 1.0, 0.6, 9.0, 0.3)
	_hit("sniper", 0.8, 900, 40, 0.8, 0.8, 0.5, 8.0, 0.4)
	_hit("pistol", 0.2, 700, 120, 0.6, 0.6, 0.3, 9.0, 0.3)
	_hit("magnum", 0.42, 340, 45, 0.8, 0.9, 0.5, 9.0, 0.4)
	_hit("machpistol", 0.11, 800, 200, 0.4, 0.6, 0.15, 8.0, 0.5)
	_hit("minigun", 0.12, 300, 90, 0.6, 0.6, 0.35, 7.0, 0.6)
	_hit("missile", 0.9, 160, 320, 0.4, 0.8, 0.8, 4.0)
	_hit("boom", 1.5, 95, 24, 1.0, 1.0, 0.86, 6.0)
	_hit("shield_hit", 0.12, 1900, 1300, 0.4, 0.25, 0.1, 7.0); _hit("shield_down", 0.55, 1500, 140, 0.6, 0.5, 0.25, 4.5, 0.3); _hit("shield_up", 1.1, 260, 980, 0.45, 0.05, 0.6, 1.2)
	_hit("clang", 0.18, 1500, 900, 0.35, 0.35, 0.1, 10.0)
	_hit("step", 0.09, 150, 60, 0.6, 0.35, 0.7, 7.0)
	_hit("land", 0.24, 110, 40, 0.8, 0.4, 0.8, 7.0)
	_hit("jump", 0.2, 180, 420, 0.35, 0.3, 0.6, 5.0)
	_hit("pad", 0.7, 120, 900, 0.5, 0.3, 0.6, 4.0, 0.2)
	_hit("dash", 0.3, 900, 150, 0.3, 0.7, 0.5, 5.0)
	_hit("melee", 0.2, 220, 70, 0.6, 0.8, 0.6, 6.0)
	_hit("stun", 0.9, 2400, 200, 0.5, 0.5, 0.1, 5.0, 0.8)
	_hit("bounce", 0.08, 1100, 800, 0.4, 0.1, 0.2, 7.0)
	_hit("empty", 0.05, 1800, 1500, 0.3, 0.2, 0.0, 6.0)
	_hit("hit", 0.06, 2100, 1700, 0.5, 0.1, 0.0, 6.0)
	_hit("hithead", 0.14, 3000, 2400, 0.6, 0.05, 0.0, 6.0)
	_hit("hurt", 0.2, 140, 60, 0.6, 0.6, 0.6, 6.0, 0.8)
	_hit("bonk", 0.45, 520, 130, 1.0, 0.25, 0.7, 6.0)
	_hit("swing", 0.25, 180, 320, 0.15, 0.6, 0.75, 3.0)
	_boing("boing", 0.6, 170, 9.0); _boing("pop", 0.7, 420, 14.0)
	_energies()
	_notes("reload", [900, 0.0, 700, 1200], 0.05, 60.0, 0.25)
	_notes("kill", [880, 1320, 1760], 0.055, 16.0)
	_notes("pickup", [660, 990], 0.07, 14.0)
	_notes("beep", [1400], 0.06, 30.0)
	_notes("tell", [620, 0.0, 930], 0.055, 26.0, 0.3)
	_notes("ui", [760], 0.03, 45.0, 0.2)
	_notes("buy", [523, 659, 784, 1046], 0.06, 12.0)
	_notes("deny", [220, 180], 0.09, 16.0)
	_notes("start", [440, 440, 880], 0.16, 7.0)
	_notes("win", [523, 659, 784, 1046, 784, 1046], 0.12, 7.0)
	_notes("lose", [392, 330, 262, 196], 0.17, 6.0)
	_song()

## The energy weapons. Layers of detuned sines, a bit of ring modulation and noise.
func _energies() -> void:
	_mix("coil", 0.95, func(t: float, u: float, z: float) -> float: return (sin(TAU * (1500.0 * exp(-t * 16.0) + 62.0) * t) * 0.9 + sin(TAU * 2380.0 * t + 3.0 * sin(TAU * 91.0 * t)) * 0.22 * exp(-t * 7.0) + z * 0.9 * exp(-t * 22.0) + sin(TAU * 118.0 * t) * 0.35) * exp(-t * 4.2) * (1.0 - u))
	_mix("coil_tap", 0.22, func(t: float, u: float, z: float) -> float: return (sin(TAU * (900.0 - 1900.0 * t) * t) * 0.5 + z * 0.25 * exp(-t * 40.0)) * exp(-t * 16.0) * (1.0 - u))
	_mix("coil_up", 1.0, func(t: float, _u: float, _z: float) -> float: return sin(TAU * 220.0 * t) * 0.35 + sin(TAU * 330.0 * t + 1.4 * sin(TAU * 11.0 * t)) * 0.25 + signf(sin(TAU * 110.0 * t)) * 0.06 + sin(TAU * 880.0 * t) * 0.10 * (0.5 + 0.5 * sin(TAU * 22.0 * t)), true)
	_mix("pulse", 0.17, func(t: float, u: float, z: float) -> float: return (z * 0.55 * signf(sin(TAU * 63.0 * t + 4.0 * sin(TAU * 17.0 * t))) + sin(TAU * 520.0 * t + 6.0 * sin(TAU * 210.0 * t)) * 0.5) * exp(-t * 13.0) * (1.0 - u))
	_mix("pulse_idle", 0.14, func(t: float, u: float, z: float) -> float: return z * 0.35 * maxf(0.0, signf(sin(TAU * 47.0 * t + 5.0 * sin(TAU * 13.0 * t)))) * exp(-t * 14.0) * (1.0 - u))
	_mix("thermal", 1.0, func(t: float, _u: float, z: float) -> float: return signf(sin(TAU * 88.0 * t)) * 0.13 + sin(TAU * 176.0 * t + 2.0 * sin(TAU * 7.0 * t)) * 0.34 + sin(TAU * 1056.0 * t + 3.0 * sin(TAU * 44.0 * t)) * 0.13 + z * 0.10, true)
	_mix("vent", 1.3, func(t: float, u: float, z: float) -> float: return z * 0.75 * exp(-t * 2.1) * (0.7 + 0.3 * sin(TAU * (13.0 - 6.0 * t) * t)) * (1.0 - u) + sin(TAU * (420.0 - 230.0 * u) * t) * 0.18 * exp(-t * 3.0))
	_mix("chrono", 0.26, func(t: float, u: float, z: float) -> float: return (sin(TAU * (310.0 + 520.0 * exp(-t * 26.0)) * t) * 0.65 + sin(TAU * 77.0 * t) * 0.5 + z * 0.22 * exp(-t * 34.0)) * exp(-t * 10.0) * (1.0 - u))
	_mix("chrono_up", 1.0, func(t: float, _u: float, _z: float) -> float: return sin(TAU * 96.0 * t) * 0.4 * (0.6 + 0.4 * sin(TAU * 24.0 * t)) + sin(TAU * 288.0 * t) * 0.14 + sin(TAU * 1152.0 * t) * 0.05, true)
	_mix("chrono_hit", 0.5, func(t: float, u: float, z: float) -> float: return (sin(TAU * (260.0 - 170.0 * u) * t + 5.0 * sin(TAU * (30.0 - 22.0 * u) * t)) * 0.6 + z * 0.35 * exp(-t * 30.0)) * exp(-t * 6.0) * (1.0 - u))
	_mix("gravity", 0.6, func(t: float, u: float, z: float) -> float: return (sin(TAU * (55.0 + 210.0 * exp(-t * 9.0)) * t) * 0.95 + z * 0.3 * exp(-t * 18.0)) * exp(-t * 4.5) * (1.0 - u))
	_mix("well", 1.5, func(t: float, u: float, z: float) -> float: return (sin(TAU * (44.0 + 30.0 * u * u) * t) * 0.6 + sin(TAU * (92.0 + 260.0 * u * u * u) * t + 2.0 * sin(TAU * 6.0 * t)) * 0.4 + z * 0.16 * u) * minf(1.0, t * 14.0) * (0.55 + 0.45 * u) * minf(1.0, (1.0 - u) * 30.0))
	_mix("implode", 1.1, func(t: float, u: float, z: float) -> float: return (sin(TAU * (38.0 + 190.0 * exp(-t * 14.0)) * t) * 1.0 + z * 0.9 * exp(-t * 15.0) + sin(TAU * 700.0 * t + 8.0 * sin(TAU * 55.0 * t)) * 0.16 * exp(-t * 6.0)) * exp(-t * 3.6) * (1.0 - u))
## f(seconds, share of the length, soft noise) -> loudness. Loops must fit whole waves into their length.
func _mix(id: String, dur: float, f: Callable, loop := false) -> void:
	var n := int(dur * RATE); var s := PackedFloat32Array(); s.resize(n); var l := 0.0
	for i in n: l = lerpf(randf() * 2.0 - 1.0, l, 0.45); var x: float = f.call(i / float(RATE), i / float(n), l * 1.6); s[i] = x if loop else x * minf(1.0, i / 24.0)
	bank[id] = _wav(s, loop)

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
