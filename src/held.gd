class_name Held extends Node3D
## The weapon in the pilot's hands and the two arms that carry it. This node is the lens: it is stretched so the weapon always looks as
## if seen through the same 50 degree lens, whatever the camera does. Weight comes from two springs, one for place and one for angle:
## turning, running, landing and firing push them, and heavier weapons answer slower.

const LENS := 50.0
## Where the weapon sits from the hip: place and angle. The rest use the first.
const HIP := {"": [Vector3(0.127, -0.121, -0.500), Vector3(0.012, 0.085, 0.0)], "sniper": [Vector3(0.130, -0.124, -0.470), Vector3(0.012, 0.075, 0.0)], "lmg": [Vector3(0.134, -0.124, -0.490), Vector3(0.010, 0.080, 0.0)], "smg": [Vector3(0.120, -0.116, -0.465), Vector3(0.012, 0.100, 0.0)],
	"pistol": [Vector3(0.088, -0.104, -0.440), Vector3(0.020, 0.090, 0.0)], "machpistol": [Vector3(0.090, -0.100, -0.430), Vector3(0.020, 0.095, 0.0)], "magnum": [Vector3(0.095, -0.108, -0.420), Vector3(0.020, 0.090, 0.0)],
	"missile": [Vector3(0.200, -0.190, -0.420), Vector3(0.0, 0.050, 0.0)], "minigun": [Vector3(0.285, -0.265, -0.700), Vector3(0.070, 0.270, 0.04)], "gravity": [Vector3(0.135, -0.140, -0.440), Vector3(0.010, 0.080, 0.0)]}
## How far in front of the eye the weapon's middle is held when aiming.
const AIM := {"rifle": -0.325, "lmg": -0.350, "smg": -0.350, "shotgun": -0.370, "sniper": -0.340, "coil": -0.360, "pulse": -0.380, "thermal": -0.380, "chrono": -0.390, "gravity": -0.410}
const HEFT := {"pistol": 0.45, "machpistol": 0.45, "magnum": 0.65, "smg": 0.7, "rifle": 1.0, "shotgun": 1.1, "sniper": 1.35, "lmg": 1.5, "missile": 1.8, "minigun": 2.2, "mallet": 1.4, "sword": 1.0, "hammer": 1.7, "coil": 1.4, "thermal": 1.4, "chrono": 1.3, "gravity": 1.2}
const TRAVEL := {"pistol": 0.034, "machpistol": 0.034, "magnum": 0.042, "rifle": 0.026, "shotgun": 0.028, "smg": 0.034, "lmg": 0.026, "sniper": 0.072}

const REST_L := Vector3(-0.160, -0.450, -0.150); const REST_R := Vector3(0.250, -0.480, 0.020); const BEND_L := Vector3(-0.55, -1.0, 0.0); const BEND_R := Vector3(0.9, -1.0, 0.1) # where the shoulders are, and which way the elbows go

var r: Robot
var hand := Node3D.new()
var gun := MeshInstance3D.new()
var arms: Array[Arm] = []       # left, right
var _p := Vector3.ZERO; var _pv := Vector3.ZERO # springs
var _q := Vector3.ZERO; var _qv := Vector3.ZERO
var _turn := Vector2.ZERO
var _last := Basis()
var _step := 0
var _bolt := 0.0; var _shot_t := 9.0
var _full := 0.0; var _was := 0.0; var _dry := false; var _said := 0
var _strike := 0.0
var _guard := 0.0          # a mallet held across, and one that hangs because its owner reels
var _limp := 0.0
var _apart := 1.0          # how far the hands are apart on its handle
var _id := ""
var key := "rifle" # the model in hand, see Models.key()
var _t := 0.0

func _init(robot: Robot) -> void:
	r = robot; add_child(hand); hand.add_child(gun); gun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gun.lod_bias = 8.0
	for i in 2: var a := Arm.new(i == 0); a.wear(r.look_def); add_child(a); arms.append(a)

static func _pose(h: Dictionary) -> Dictionary: return {f = PackedFloat32Array(h.f), t = h.t, tb = h.tb}
static func _at(h: Dictionary) -> Transform3D: return Transform3D(Basis(h.q as Quaternion), h.o)
static func _mix(a: Transform3D, b: Transform3D, k: float) -> Transform3D: return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)), a.origin.lerp(b.origin, k))
## A big hammer by where the two hands are, and a hand somewhere along its handle.
static func _span(right: Vector3, left: Vector3, face: Vector3) -> Transform3D: var h := Moves.hold(right, left, face, 0.0, 0.0, 0.0, 0.0); return Transform3D(Basis(Moves.turned(h[1], h[2])), h[0])
## A hand round its handle, turned the way its forearm comes from: that keeps the wrist straight. The right one ends up under it, palm up,
## and the left one over it, so the closed fingers of both face the pilot.
var _round := [0.0, 0.0]
func _wrap(X: Transform3D, h: Dictionary, i: int, shoulder: Vector3, pole: Vector3, dt: float) -> Transform3D:
	var t := _at(h); var on := Moves.along_handle(i, _apart, key); t.origin.z = on.z; X = X * Transform3D(Basis(), Vector3(0, on.y, 0)); var was := atan2(-t.basis.y.x, t.basis.y.y); var want: float = _round[i]
	for q in 2: var w := X * (Transform3D(Basis(Vector3.BACK, want), Vector3.ZERO) * t).origin; var y := X.basis.inverse() * Arm.fore_dir(w, shoulder, pole); if Vector2(y.x, y.y).length() > 0.12: want = atan2(-y.x, y.y) - was
	_round[i] = wrapf(_round[i] + clampf(angle_difference(_round[i], want) * (1.0 - exp(-dt * 26.0)), -dt * 13.0, dt * 13.0), -PI, PI) if dt > 0.0 else want
	return Transform3D(Basis(Vector3.BACK, _round[i]), Vector3(0, on.y, 0)) * t
static func _s(a: float, b: float, k: float) -> float: return smoothstep(a, b, k)

func show_gun() -> void:
	var id := r.weapon_id(); if id != _id: _bolt = 0.0; _shot_t = 9.0; _said = 0; _full = 0.0
	_id = id; key = r.gun_key(); gun.mesh = Models.gun(key); var coat := r.paint(); Models.skin(gun, grown(coat) if Models.kind_of(key) == "xeno" else oiled(coat), true); Models.fit(gun, key, r.sight(), true, r.gear().get("blade", "works")); _worn(); gun.set_instance_shader_parameter("mag", Vector4.ZERO); gun.set_instance_shader_parameter("bolt", 0.0)
	arms[1].want = _pose(Holds.R[key]); arms[1].now = arms[1].want; arms[0].want = _pose(Holds.L[key])

## A gun that has been carried: satin, and rubbed bright along its edges.
func _worn() -> void:
	_flip = gun.get_node_or_null("sight1") if r.sight() in ["dot", "holo"] and Models.kind_of(key) == "anthro" else null; if _flip and not _flip.visible: _flip = null
	if Models.kind_of(key) != "anthro": gun.set_instance_shader_parameter("state", Vector4.ZERO); return
	for m: Node in [gun, gun.get_node_or_null("sight0"), gun.get_node_or_null("sight1")]: if m: m.set_instance_shader_parameter("state", Vector4(0.0, 0.17, 0.0, 0.47)); m.set_instance_shader_parameter("finish", 1.75 if Models.kind_of(key) == "xeno" else 0.15)
var _flip: Node3D
## Up close, and out in the sun, gunmetal has to be darker than on the shelf to look like itself.
static func oiled(s: Dictionary) -> Dictionary: return {a = _deep(s.a, 0.62), b = _deep(s.b, 0.40), g = s.g}
static func grown(s: Dictionary) -> Dictionary: var a := _deep(s.a, 1.12); var b := _deep(s.b, 0.26); return {a = Color(a.r, a.g * 0.995, a.b * 0.955), b = Color(b.r * 1.12, b.g * 0.96, b.b * 0.86), g = s.g} # and sinew browner
static func _deep(c: Variant, k: float) -> Color: var q := Color(c).srgb_to_linear(); return Color(q.r * k, q.g * k, q.b * k).linear_to_srgb()
func shot(a: float) -> void:
	var k := lerpf(1.0, 0.50, _aim); _pv.z += (0.30 + a * 0.62) * k; _pv.y += a * 0.10 * k; _qv += Vector3(0.35 + a * 1.55, randf_range(-0.55, 0.55) * a, randf_range(-0.9, 0.9) * a) * k; _shot_t = 0.0
func strike() -> void: _strike = 1.0
func jolt(v: Vector3, w: Vector3) -> void: _pv += v; _qv += w
var _aim := 0.0

## b: the camera's axes, fov: its angle now. aim, run, dip: 0 to 1. bob: the stride, half a turn a step.
func place(dt: float, b: Basis, fov: float, aim: float, run: float, dip: float, bob: float) -> void:
	_aim = aim; _t += dt; var id := r.weapon_id(); if id != _id or r.gun_key() != key: show_gun()
	var s := tan(deg_to_rad(fov) * 0.5) / tan(deg_to_rad(LENS) * 0.5); scale = Vector3(s, s, 1.0)
	var heft: float = HEFT.get(id, 1.0); var free := 1.0 - aim; var mallet: bool = r.cur == "mallet"
	# what pushes it about
	var d := (_last.inverse() * b).orthonormalized().get_euler() if dt > 0.0 else Vector3.ZERO; _last = b
	if dt > 0.0: _turn = _turn.lerp(Vector2(clampf(d.y / dt, -7.0, 7.0), clampf(d.x / dt, -5.0, 5.0)), 1.0 - exp(-dt * 24.0))
	var v := b.inverse() * r.velocity; var speed := v.length() if r.on_floor else 0.0; var go := clampf(speed / 7.0, 0.0, 1.4); var lag := lerpf(1.0, 0.22, aim) * heft; var trail := (1.0 - aim) * heft # aimed, it may tilt with its weight, but the sight stays on the line of fire
	var pt := Vector3(_turn.x * 0.0042 - v.x * 0.0021, -_turn.y * 0.0036 - clampf(v.y, -9.0, 9.0) * 0.0030, clampf(-v.z, -8.0, 8.0) * 0.0014) * trail
	var qt := Vector3(-_turn.y * 0.0105 - clampf(v.y, -9.0, 9.0) * 0.006, -_turn.x * 0.0125, _turn.x * 0.012 - v.x * 0.0055 * free) * lag
	var foot := int(floorf(bob / PI - 0.25)); if foot != _step: _step = foot; if speed > 2.0: r.trod(speed); jolt(Vector3((0.030 if foot % 2 else -0.030), -0.085, 0.020) * go * (1.0 - aim * 0.92), Vector3(-0.22, 0.0, 0.26 if foot % 2 else -0.26) * go * (1.0 - aim * 0.85))
	var n := clampi(int(ceilf(dt / 0.008)), 1, 6); var h := minf(dt, 0.05) / n; var om := TAU * 4.4 / pow(heft, 0.35)
	for i in n: _pv += ((pt - _p) * om * om - _pv * 1.25 * om) * h; _p += _pv * h; _qv += ((qt - _q) * om * om - _qv * 1.05 * om) * h; _q += _qv * h
	# where it is held
	var hip: Array = HIP.get(id, HIP[""]); var pos: Vector3 = hip[0]; var rot: Vector3 = hip[1]
	if aim > 0.0: var a := smoothstep(0.0, 1.0, aim); var to := Vector3(0, -Models.eye(key, r.sight()), AIM.get(id, -0.50)) if not id in ["missile", "minigun"] else (Vector3(0.17, -0.25, -0.50) if id == "missile" else Vector3(0.250, -0.255, -0.700)); pos = pos.lerp(to, a) + Vector3(0.0, -0.012, 0.0) * sin(a * PI); rot = rot.lerp(Vector3.ZERO, a if id != "minigun" else a * 0.4) + Vector3(0, 0, -0.10) * sin(a * PI)
	pos += Vector3(sin(bob) * 0.0075, -absf(cos(bob)) * 0.0050, 0.0) * go * lerpf(1.0, 0.06, aim) + Vector3(sin(_t * 0.9) * 0.0010, sin(_t * 1.7) * 0.0014, 0.0) * lerpf(1.0, 0.15, aim)
	rot += Vector3(sin(bob * 2.0) * 0.006, sin(bob) * 0.010, sin(bob) * 0.010) * go * free
	if run > 0.0: var k := smoothstep(0.0, 1.0, run); pos += (Vector3(-0.050, -0.030, 0.050) + Vector3(sin(bob) * 0.026, absf(cos(bob)) * 0.018, 0.0)) * k; rot += (Vector3(-0.22, 0.62, 0.30) + Vector3(0.0, sin(bob) * 0.06, sin(bob) * 0.05)) * k
	pos.y -= dip * 0.26; rot += Vector3(-0.75, 0.25, 0.35) * dip; rot.z -= r.wall_side * 0.10
	_strike = move_toward(_strike, 0.0, dt * 3.2); if _strike > 0.0: var k := sin(pow(1.0 - _strike, 0.55) * PI); pos += Vector3(-0.10, 0.045, -0.20) * k; rot += Vector3(-0.10, 0.85, 0.55) * k
	var L := _at(Holds.L[key]); var left_want := _pose(Holds.L[key]); var m := Vector4.ZERO
	# reloading: the left hand drops the magazine, fetches another, seats it, and lets the bolt go
	if r.reload_t > _was + 0.05: _full = r.reload_t; _dry = r.slots[r.cur].mag == 0; _said = 0
	_was = r.reload_t
	var busy := 0.0
	if r.reload_t > 0.0 and _full > 0.0:
		var k := clampf(1.0 - r.reload_t / _full, 0.0, 1.0); busy = _s(0.0, 0.10, k) * (1.0 - _s(0.88, 1.0, k)); var tall: bool = id in ["pistol", "machpistol", "magnum"]
		rot += (Vector3(0.26, 0.10, -0.50) if not tall else Vector3(0.34, 0.16, -0.32)) * busy; pos += (Vector3(-0.034, 0.012, 0.020) if not tall else Vector3(-0.030, 0.085, -0.010)) * busy
		if Holds.M.has(key):
			var M := _at(Holds.M[key]); var out := _s(0.15, 0.34, k) * (1.0 - _s(0.42, 0.60, k)); var last := 1.0 - _s(0.62, 0.685, k); var seat := _s(0.15, 0.18, k) * last * (1.0 - out)
			var tip := 0.30 * out + 0.06 * seat; var off := Vector3(-0.11, -0.30, 0.13) * out + Vector3(0.0, -0.045, -0.004) * seat; var X := Transform3D(Basis(Vector3.RIGHT, tip), off)
			if k > 0.14 and k < 0.70: m = Vector4(off.x, off.y, off.z, tip)
			var hold := _s(0.02, 0.12, k) * (1.0 - _s(0.72, 0.80, k)); left_want = Arm.blend(left_want, _pose(Holds.M[key]), hold); if k < 0.10: left_want = Arm.blend(left_want, Arm.open_hand(), sin(clampf(k / 0.10, 0.0, 1.0) * PI) * 0.8)
			var home := L; L = _mix(L, X * M, hold)
			if k > 0.72: # over to the bolt when the gun ran dry, else a slap on the magazine and back
				var slap := Transform3D(M.basis, Vector3(-0.030, 0.052, 0.16) + M.basis * Vector3(0.0, 0.09, 0.0)) if not tall else Transform3D(M.basis, Vector3(-0.020, 0.070, 0.050) + M.basis * Vector3(0.0, 0.09, 0.0))
				var far := _s(0.72, 0.80, k) * (1.0 - _s(0.88, 1.0, k)) * (1.0 if _dry else 0.0); L = _mix(home if k > 0.80 else L, slap, far) if _dry else _mix(X * M, home, _s(0.72, 0.92, k)); if _dry: left_want = Arm.blend(left_want, Arm.open_hand(), far); if k > 0.80 and k < 0.86: _bolt = 1.0; _shot_t = 0.0 if k < 0.855 else _shot_t
			for e: Array in [[1, 0.155, "mag_out", Vector3(0, -0.10, 0.0), Vector3(0.4, 0, -0.5)], [2, 0.665, "mag_in", Vector3(0, 0.42, 0.0), Vector3(1.1, 0, 0.7)], [3, 0.855, "bolt", Vector3(0, 0, -0.34), Vector3(-0.8, 0.0, -0.5)]]:
				if k > e[1] and _said < e[0]:
					_said = e[0]; if e[0] == 3 and not _dry: continue
					Sfx.play("slide" if tall and e[2] == "bolt" else e[2], null, -5.0, 1.12 if tall else (0.86 if id in ["lmg", "sniper"] else 1.0)); jolt(e[3], e[4])
		else:
			var a := sin(k * PI); L = _mix(L, Transform3D(L.basis, L.origin + Vector3(-0.04, -0.12, 0.10)), a)
	gun.set_instance_shader_parameter("mag", m); if _flip: _flip.rotation.x = -1.5 * smoothstep(0.25, 0.8, aim)
	if mallet:
		var du := r.duel; var m2 := Duel.row(du.table(), du.act); var up := 0.0; var hit := 0.0; var across := -1.0 if du.act in [Duel.BACKSLASH, Duel.HEWBACK] else (0.0 if du.act in [Duel.SMASH, Duel.HEAVY, Duel.WIND, Duel.CHOP, Duel.RISE] else 1.0)
		if m2.size():
			var a := float(m2.up); up = _s(0.0, a * 0.55, du.t) * (1.0 - _s(a * 0.62, a, du.t)); hit = _s(a * 0.62, a, du.t) * (1.0 - _s(a + 0.06, a + float(m2.down) * 0.85, du.t)); if du.act in Duel.HEAVIES: up = 1.0 - _s(a * 0.4, a, du.t)
		elif du.act == Duel.WIND: up = minf(1.0, r.wind * 1.2 + 0.1)
		_guard = move_toward(_guard, 1.0 if du.guarding() or du.act == Duel.PARRY else 0.0, dt * 9.0); _limp = move_toward(_limp, 1.0 if du.act in [Duel.REEL, Duel.FLINCH, Duel.DODGE, Duel.TRIP] else 0.0, dt * 6.0); var g := _s(0.0, 1.0, _guard); var w := _s(0.0, 1.0, _limp)
		if du.act == Duel.SWEEP: g = 0.0
		pos = Vector3(0.20, -0.215, -0.36) + Vector3(0.07 * across, 0.06, 0.05) * up + Vector3(-0.13 * across, 0.03, -0.20) * hit; rot = Vector3(0.62, 0.16, -0.35) + Vector3(0.75 - 0.55 * absf(across), -0.55 * across, -0.75 * across) * up + Vector3(-1.05 + 0.35 * absf(across), 0.85 * across, 0.75 * across) * hit
		_apart = 1.0 - clampf(up + hit, 0.0, 1.0); var sway := Vector3(sin(bob) * 0.012, absf(cos(bob)) * 0.010, 0.0) * go # held across the body, hands wide apart; the blow draws them together
		var lift := 0.07 if du.act == Duel.PARRY else 0.0; var give := 0.08 if du.act == Duel.BLOCK else 0.0; var A: Transform3D; var B: Transform3D
		if id == "sword": A = Transform3D(Basis(Moves.turned(Vector3(-0.28, 0.56, -0.78), Vector3(0.0, -0.8, -0.6))), Vector3(0.115, -0.275, -0.47) + sway); B = Transform3D(Basis(Moves.turned(Vector3(-0.90, 0.36, -0.24), Vector3(0.0, 0.0, -1.0))), Vector3(0.23, -0.165 + lift, -0.52 + give))
		else: A = _span(Vector3(0.105, -0.185, -0.60) + sway, Vector3(-0.235, -0.285, -0.50) + sway * 0.6, Vector3(-0.4, 0.70, -0.7)); B = _span(Vector3(0.20, -0.10 + lift, -0.56 + give), Vector3(-0.27, -0.185, -0.50), Vector3(0.0, 0.3, -1.0))
		var X := _mix(_mix(A, B, g), Transform3D(Basis.from_euler(rot), pos), 1.0 - _apart); pos = X.origin; rot = X.basis.get_euler()
		pos += Vector3(0.02, -0.11, 0.05) * w; rot += Vector3(-0.22, 0.08, -0.22) * w
		if r.wind >= 1.0 and du.act == Duel.WIND: pos += Vector3(randfn(0.0, 0.002), randfn(0.0, 0.002), 0)
		pos.y -= dip * 0.2
	hand.position = pos + _p; hand.rotation = rot + _q
	hand.visible = not (r.sight() == "scope" and aim > 0.75) and not r.handless; arms[0].visible = hand.visible and not r.armless; arms[1].visible = hand.visible
	# the bolt runs back in a flash and home a little slower
	_shot_t += dt; var tr: float = TRAVEL.get(id, 0.0); var pump: bool = key == "shotgun"; if pump: tr = 0.072 # the hand goes with it
	if tr > 0.0:
		var c := _shot_t; if id == "sniper": _bolt = _s(0.22, 0.42, c) * (1.0 - _s(0.55, 0.75, c)) if busy == 0.0 else _bolt * exp(-dt * 20.0)
		elif pump: _bolt = _s(0.16, 0.27, c) * (1.0 - _s(0.33, 0.47, c)) if busy == 0.0 else _bolt * exp(-dt * 20.0)
		else: _bolt = clampf(1.0 - (c - 0.018) / 0.055, 0.0, 1.0)
		if not pump and TRAVEL.has(id) and r.slots.has(r.cur) and r.slots[r.cur].mag == 0 and id != "sniper": _bolt = maxf(_bolt, 0.92) if not (busy > 0.0 and _said >= 3) else _bolt
		gun.set_instance_shader_parameter("bolt", _bolt * tr); Models.slide(gun, key, _bolt * tr)
		if pump and busy < 0.5: L.origin.z += _bolt * tr
	# hands
	var worn := Vector4(0.0, 0.05 + 0.40 * clampf(1.0 - r.hull / maxf(r.hull_max, 1.0), 0.0, 1.0), 0.0, 0.31); for a: Arm in arms: a.mesh.set_instance_shader_parameter("state", worn)
	var G := hand.transform; var RH := G * _at(Holds.R[key]); var LH := G * L
	if mallet: RH = G * _wrap(G, Holds.R[key], 0, REST_R, BEND_R, dt); LH = G * _wrap(G, Holds.L[key], 1, REST_L, BEND_L, dt)
	arms[1].want = _pose(Holds.R[key]); if r.fire and arms[1].want.f.size() and not Energy.is_one(id) and _shot_t < 0.07: arms[1].want.f[2] += 0.16; arms[1].want.f[3] += 0.12
	if r.throw_t > 0.0: # the left arm lobs it
		var k := 1.0 - clampf(r.throw_t / 0.3, 0.0, 1.0); var a := Transform3D(Basis.from_euler(Vector3(-1.1, 0.4, 0.9)), Vector3(-0.22, -0.16, -0.22)); var z := Transform3D(Basis.from_euler(Vector3(-2.2, 0.1, 0.6)), Vector3(-0.07, -0.01, -0.50)); LH = _mix(_mix(LH, a, _s(0.0, 0.25, k)), z, _s(0.20, 0.55, k)) if k < 0.6 else _mix(z, LH, _s(0.6, 1.0, k)); left_want = Arm.open_hand() if k > 0.3 and k < 0.9 else Arm.fist()
	if r.lost >= 0 and r.reload_t <= 0.0 and r.throw_t <= 0.0: LH = Transform3D(Basis.from_euler(Vector3(-0.6, 0.5, 0.3)), Vector3(-0.24, -0.34, -0.30)); left_want = Arm.open_hand() # it is dragging the rest along
	arms[0].want = left_want; arms[0].place(LH.orthonormalized(), REST_L if id != "minigun" else Vector3(-0.260, -0.560, -0.300), BEND_L, dt, 26.0, 0.62 if mallet else PI); arms[1].place(RH.orthonormalized(), REST_R, BEND_R, dt, 40.0, 0.62 if mallet else PI)
