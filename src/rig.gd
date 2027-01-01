class_name RobotRig extends Node3D
## The visible robot: jointed limbs, procedural run cycle, and whatever it is holding.

var meshes: Array = []
var style := "anthro"  # its kind
var R := Models.frame({}) # this body's proportions
var hips: Node3D
var torso: MeshInstance3D
var pelvis: MeshInstance3D
var head: MeshInstance3D
var aim: Node3D
var gun: MeshInstance3D
var sling: MeshInstance3D
var pads: Array = []      # the plates over the shoulder joints, where the arms have them
var arms: Array = []   # [upper, lower]
var hands: Array = []  # [left, right]: a fist of its own, closed round whatever is for hand to hand. Hidden while there is a gun
var _fore: Array = []  # the forearms with the fist they hold guns with, and without one
var legs: Array = []   # [thigh, shin, foot]
var hocks: Array = []  # the third bone of a leg that stands on its toes, for those that have one
var stem: MeshInstance3D # a neck that moves, likewise
var fight: Duel        # whose fight it shows, if the thing in its hands is for hitting people
var moves := Moves.new()
var _wake: MeshInstance3D # the streak behind the head of a swung weapon
var _been: Array = []     # where it has been: [end, middle, seconds ago]
var holding := "rifle"
var _hold := Vector3.ZERO
var _butt := 0.0       # long guns: from the grip's origin back to the butt plate, which stays in the pocket of the shoulder
var _ph := 0.0
var _half := 0
var tread := Callable()      # called with the speed whenever a foot comes down
var _t := randf() * 9.0
var _air := 0.0
var _lean := Vector2.ZERO

var _look := {}
var clean := false        # straight from the works: no dust on the boots
var thin := 1.0           # below 1 its parts change to their lighter versions sooner as it gets farther away
func _part(parent: Node3D, mesh: Mesh, at: Vector3, slot: int, mud := 0.0) -> MeshInstance3D: # slot: which of the four coats of paint
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; Models.dress(m, _look.a[slot], _look.b[slot], _look.glow)
	m.set_instance_shader_parameter("mud", mud if not clean else 0.0); m.set_instance_shader_parameter("finish", R.finish[slot]); m.set_instance_shader_parameter("state", _state)
	m.lod_bias = thin; parent.add_child(m); meshes.append(m); return m

func build(look: Dictionary) -> void:
	for c in get_children(): c.free()
	hips = Node3D.new(); aim = Node3D.new(); gun = MeshInstance3D.new(); arms = []; hands = []; pads = []; legs = []; hocks = []; stem = null; pelvis = null; meshes = []
	var p := Models.robot(look); _look = look; R = Models.frame(look); style = R.kind; tint = Color(look.glow).lightened(0.2); _sh = 0.0
	add_child(hips); hips.position.y = R.hips
	torso = _part(hips, p.torso, Vector3(0, 0.04, 0), 1)
	if p.pelvis: pelvis = _part(hips, p.pelvis, Vector3.ZERO, 3)
	if p.get("neck"): stem = _part(torso, p.neck, Vector3(0, R.nape[0], R.nape[1]), 1); head = _part(stem, p.head, Vector3(0, float(R.neck) - float(R.nape[0]), float(R.neckz) - float(R.nape[1])), 0)
	else: head = _part(torso, p.head, Vector3(0, R.neck, 0), 0)
	if p.glass: var gl := MeshInstance3D.new(); gl.mesh = p.glass; gl.material_override = Fx.mat(1); gl.set_instance_shader_parameter("tint", Color(0.75, 0.95, 1.0, 0.34)); gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; head.add_child(gl)
	aim.position = Vector3(0, R.aim, R.get("aimz", 0.0)); torso.add_child(aim)
	for i in 2:
		var s := i * 2 - 1; var u := _part(aim, p.armu[i], Vector3(s * float(R.shoulder), 0, 0), 2); arms.append([u, _part(u, p.arml[i], Vector3(0, -R.armu, 0), 2)])
		var f := Models.part(R.kind, look.get("arms", "base"), "grip_" + "lr"[i]); hands.append(_part(arms[i][1], f, Vector3(0, -float(R.arml) * WRIST, 0), 2)); hands[i].visible = false
		if p.get("pad"): pads.append(_part(torso, p.pad[i], aim.position + Vector3(s * float(R.shoulder), 0, 0), 2))
		var l := _part(hips, p.legu[i], Vector3(s * float(R.hipw), 0, 0), 3); var k := _part(l, p.legl[i], Vector3(0, -R.thigh, 0), 3, R.hips - R.thigh); var a: Node3D = k; var at := Vector3(0, -R.shin, 0); var low: float = R.hips - R.thigh - R.shin
		if p.get("meta"): a = _part(k, p.meta[i], at, 3, R.sole + R.meta); hocks.append(a); at = Vector3(0, -R.meta, 0); low = R.sole + 0.11
		legs.append([l, k, _part(a, p.foot[i], at, 3, low)])
	var t: PackedFloat32Array = Bulk.T["%s %s torso" % [R.kind, _suit("torso")]]; var h: PackedFloat32Array = Bulk.T["%s %s pelvis" % [R.kind, _suit("legs")]]; _bulk = t.duplicate(); _skull = Vector3(0.0, float(R.neck) + 0.11, float(R.get("neckz", 0.0)))
	for i in t.size(): _bulk[i] = minf(t[i], h[i]) if i % 3 == 1 else maxf(t[i], h[i])
	sling = MeshInstance3D.new(); sling.mesh = Models.gun("sling"); gun.add_child(sling); aim.add_child(gun)
	_fore = [p.arml, ["l", "r"].map(func(s: String) -> ArrayMesh: return Models.part(R.kind, look.get("arms", "base"), "armb_" + s))]
	hold(holding)

func _suit(what: String) -> String: var q := str(_look.get(what, "base")); return q if q in Models.SETS else "base"

## gear: {make, sight, blade}, as in a robot's slots.
var gun_key := "rifle"
var dye := "works"         # what its blade glows in
var both := false          # something for hand to hand, held in both of them
func hold(id: String, skin := {}, gear := {}) -> void:
	if live and id != holding: _draw = 0.0; _back = Vector3.ZERO; _climb = Vector3.ZERO
	holding = id; both = Defs.MELEE.has(id); if _mag != Vector4.ZERO: _mag = Vector4.ZERO; gun.set_instance_shader_parameter("mag", _mag)
	_side.fill(Vector3.ZERO); for i in 2: arms[i][1].mesh = _fore[1 if both else 0][i]; hands[i].visible = both; _round[i] = NAN
	gun_key = Models.key(id, gear.get("make", style)); if skin.is_empty(): skin = Defs.SKINS[Models.kind_of(gun_key)].factory
	gun.mesh = Models.gun(gun_key); _rear = gun.mesh.get_aabb().end.z if both else 0.0; Models.skin(gun, skin); dye = gear.get("blade", "works"); Models.fit(gun, gun_key, Defs.sight(id, gear.get("sight")), false, dye); Models.skin(sling, Defs.SKINS.anthro.factory); var sl: Array = Models.GUNS[gun_key].get("sling", []); sling.visible = sl.size() > 0
	if sling.visible: sling.position = Vector3(-0.012, 0.0, sl[0]); sling.scale = Vector3(1, 0.8, sl[0] - sl[1])
	Energy.fit(gun, id, skin, false, get_parent() as Robot)
	_hold = {"missile": Vector3(0.27, 0.16, -0.22), "minigun": Vector3(0.18, -0.26, -0.40), "pistol": Vector3(0.05, 0.02, -0.52), "magnum": Vector3(0.05, 0.02, -0.52), "machpistol": Vector3(0.05, 0.02, -0.50), "sniper": Vector3(0.12, 0.02, -0.36), "gravity": Vector3(0.07, 0.02, -0.44)}.get(id, Vector3(0.13, 0.01, -0.36) if not both else Vector3(0.05, -0.2, -0.45)); gun.position = _hold; _butt = Models.BUTT.get(gun_key, 0.0)

func emf(on: bool) -> void:
	for m: MeshInstance3D in meshes: m.material_overlay = Parts.material("emf") if on else null

var tint := Color("63e6ff")
var _sh := 0.0
func shield(v: float) -> void:
	if absf(v - _sh) < 0.02: return
	_sh = v
	for m: MeshInstance3D in meshes: m.set_instance_shader_parameter("shield", v); m.set_instance_shader_parameter("shield_col", tint)

func flash(v: float) -> void:
	for m: MeshInstance3D in meshes: m.set_instance_shader_parameter("flash", v)

## What its lights and its paint say about it. Cheap to call every frame: nothing is sent unless something changed.
var _state := Vector4(0, 0, 0, randf()) # mood, damage, hit, its own number
func _tell(k: String, v: Variant) -> void:
	for m: MeshInstance3D in meshes: m.set_instance_shader_parameter(k, v)
## Colour of the eyes and the little chips of armour. build() takes the look's glow, which is the team's colour in Red v Blue.
func badge(c: Color) -> void: _tell("team_c", c)
## 0 calm, 1 enemy seen, 2 hurt, 3 about to go off.
func mood(alert: int) -> void:
	if int(_state.x) != alert: _state.x = alert; _tell("state", _state)
## 0 fresh to 1 falling apart: loose lights, scorch, bare metal, embers.
func damage(v: float) -> void:
	v = snappedf(clampf(v, 0.0, 1.0), 0.05)
	if v != _state.y: _state.y = v; _tell("state", _state)
## Lights up for a tenth of a second: that one landed.
func blip() -> void: _state.z = 1.0; _tell("state", _state); set_process(true)
func _process(dt: float) -> void:
	if _state.z <= 0.0: set_process(false); return
	_state.z = maxf(0.0, _state.z - dt * 9.0); _tell("state", _state)

## How a shoulder plate lies when the arm under it points along d, both in the chest's space: it gives way, but less than half as far.
static func lie(d: Vector3, give := 0.45) -> Basis: return Basis(Quaternion().slerp(Quaternion(Vector3.DOWN, d), give)) if d.y < 0.999 and d.length_squared() > 0.5 else Basis()

## Bends one arm so its hand closes on a point given in the aim node's space.
func _reach(i: int, to: Vector3, elbow: Vector3) -> void:
	var U: float = R.armu; var L: float = R.arml
	var u: MeshInstance3D = arms[i][0]; var d := to - u.position; var len_ := clampf(d.length(), 0.12, U + L - 0.004); var n := d.normalized()
	var a := (U * U - L * L + len_ * len_) / (2.0 * len_); var h := sqrt(maxf(0.0, U * U - a * a)); var side := (elbow - n * elbow.dot(n)).normalized()
	if h > 0.02: side = _clear(i, u.position, u.position + n * len_, n * a, side, h)
	var e := n * a + side * h
	var y1 := -e.normalized(); var x1 := y1.cross(side.cross(n).cross(y1)).normalized(); if x1.length_squared() < 0.5: x1 = Vector3.RIGHT
	var B1 := Basis(x1, y1, x1.cross(y1)); var y2 := -(n * len_ - e).normalized(); var x2 := (x1 - y2 * x1.dot(y2)).normalized(); var B2 := Basis(x2, y2, x2.cross(y2))
	u.basis = B1; arms[i][1].basis = B1.inverse() * B2

var _skull := Vector3.ZERO # the middle of its head, in the same space
var _bulk := PackedFloat32Array() # the outline of its own chest and hips: see Bulk
const EDGE := 0.05        # how round the corners of that are
const GIVE := 0.065       # how far a shoulder goes after a hand that is nearly out of reach
const ARM := {"anthro": [0.075 + EDGE, 0.070 + EDGE, 0.062 + EDGE], "xeno": [0.062 + EDGE, 0.055 + EDGE, 0.058 + EDGE]} # the room an elbow, a forearm and an upper arm want
const QUICK := 20.0       # how fast an elbow gets round its arm, in radians a second
var _side := PackedVector3Array([Vector3.ZERO, Vector3.ZERO]) # which way each elbow points, in the space of the chest
var _aside := PackedFloat32Array([0.0, 0.0]) # how far each elbow had to go round to be clear of the body
var _again: Array[float] = [0.0, 0.0] # when it looks for a better way the next time, and how tight the one it has was when it found it
var _kept: Array[float] = [0.0, 0.0]
var _even := false
var _dt := 0.0
## The shortest way out of its own body for a point that wants r of room, in the space of the chest. Nothing where there is room.
func _out(p: Vector3, r: float) -> Vector3:
	var j := (p.y - Bulk.LOW) / Bulk.STEP; if j < 0.0 or j >= Bulk.N - 1: return Vector3.ZERO
	var k := int(j); var f := j - k; k *= 3; var wide := lerpf(_bulk[k], _bulk[k + 3], f); if wide < 0.04: return Vector3.ZERO
	var front := lerpf(_bulk[k + 1], _bulk[k + 4], f); var rear := lerpf(_bulk[k + 2], _bulk[k + 5], f); var mid := (front + rear) * 0.5; var need := r + EDGE; var x := absf(p.x) - wide + EDGE; var z := absf(p.z - mid) - (rear - front) * 0.5 + EDGE
	if x >= need or z >= need: return Vector3.ZERO
	var sx := -1.0 if p.x < 0.0 else 1.0; var sz := -1.0 if p.z < mid else 1.0
	if x > 0.0 and z > 0.0: var l := sqrt(x * x + z * z); return Vector3.ZERO if l >= need else Vector3(sx * x, 0.0, sz * z) * ((need - l) / l)
	return Vector3(0.0, 0.0, sz * (need - z)) if z > x - (0.10 if sz < 0.0 else 0.0) else Vector3(sx * (need - x), 0.0, 0.0)
## The same as a length: how much of its room is missing. Asked very often, so it looks at the cheapest thing first.
func _deep(p: Vector3, need: float) -> float:
	var j := (p.y - Bulk.LOW) / Bulk.STEP; if j < 0.0 or j >= Bulk.N - 1: return 0.0
	var k := int(j); var f := j - k; k *= 3; var wide := lerpf(_bulk[k], _bulk[k + 3], f); if wide < 0.04: return 0.0
	var x := absf(p.x) - wide + EDGE; if x >= need: return 0.0
	var front := lerpf(_bulk[k + 1], _bulk[k + 4], f); var rear := lerpf(_bulk[k + 2], _bulk[k + 5], f); var mid := (front + rear) * 0.5; var z := absf(p.z - mid) - (rear - front) * 0.5 + EDGE; if z >= need: return 0.0
	if x > 0.0 and z > 0.0: return maxf(0.0, need - sqrt(x * x + z * z))
	return need - z if z > x - (0.10 if p.z < mid else 0.0) else need - x
## How deep an arm is in the body with its elbow at e. All in the space of the arms.
func _press(T: Transform3D, S: Vector3, e: Vector3, w: Vector3, A: Array) -> float:
	var a := T * e; var b := T * S.lerp(e, 0.60)
	return _deep(a, A[0]) + _deep(T * e.lerp(w, 0.5), A[1]) + _deep(b, A[2]) + maxf(0.0, 0.215 - a.distance_to(_skull)) + maxf(0.0, 0.205 - b.distance_to(_skull))
## Which way the elbow goes from the line between shoulder and wrist: where it is asked to, or as near to that as the body leaves room for, and no faster than an arm moves.
func _clear(i: int, S: Vector3, w: Vector3, along: Vector3, u: Vector3, h: float, a := Vector3.ZERO, c := 0.0) -> Vector3: # a, c: as for _elbow, so that no wrist breaks over it
	if live and not _close: _side[i] = aim.basis * u; return u # from that far off nobody sees an elbow in a chest
	var T := aim.transform; var A: Array = ARM[R.kind]; var m := S + along; var n := (w - S).normalized(); var best := u; var least := _press(T, S, m + u * h, w, A)
	var held := live and both and fight != null and fight.act == Duel.IDLE # a weapon that is only carried: the elbows keep still and low. In a blow they go where they must
	if least <= (0.001 if held and _aside[i] != 0.0 else 0.004): _aside[i] = 0.0 # once aside it stays there until there is room to spare: else an elbow on the brink twitches
	elif live and _even == bool(i) and _aside[i] != 0.0: best = u.rotated(n, _aside[i]) # looks for a better way with one arm at a time, the other stays with what it has found
	elif held and _aside[i] != 0.0 and _t < _again[i] and _press(T, S, m + u.rotated(n, _aside[i]) * h, w, A) < _kept[i] + 0.002: best = u.rotated(n, _aside[i]) # carried along it sits as well as it did: no need to look all the way round every time
	else:
		var v := n.cross(u); var had := _aside[i]; var stay := 0.004 if held and had != 0.0 else 0.0; var rise := h * 0.08 if held else 0.0; least += absf(had) * stay; _aside[i] = 0.0 # it would rather stay where it is than swap between two ways that are as good
		for q in 14:
			var th := (q / 2 + 1) * (0.25 if q % 2 else -0.25); if least <= absf(th) * 0.006: break # nothing further round can be better
			var d := u * cos(th) + v * sin(th); var b := _press(T, S, m + d * h, w, A) + absf(th) * 0.006 + absf(th - had) * stay + maxf(0.0, (T.basis * (d - u)).y) * rise; # an elbow goes up only for a good reason
			if a != Vector3.ZERO: b += maxf(0.0, absf((m + d * h - w).angle_to(a) - acos(c)) - STIFF) * 0.05
			if b < least: least = b; best = d; _aside[i] = th
		_again[i] = _t + 0.2; if _aside[i] != 0.0: _kept[i] = _press(T, S, m + best * h, w, A)
	if live and _side[i] != Vector3.ZERO:
		var was := T.basis.inverse() * _side[i]; was -= n * was.dot(n)
		if was.length_squared() > 0.02: was = was.normalized(); var turn := was.signed_angle_to(best, n); if absf(turn) > _dt * QUICK: best = was.rotated(n, signf(turn) * _dt * QUICK)
	_side[i] = T.basis * best; return best

## Which way an elbow points of its own accord, for a wrist at w: down, a little out and back while the hands are before the chest; straight back when they hang;
## forward and out when they are over the head. Never out to the side like a wing.
func _lazy(i: int, w: Vector3) -> Vector3:
	var T := aim.basis.orthonormalized(); var s := i * 2.0 - 1.0; var d := (T * (w - (arms[i][0].position as Vector3))).normalized()
	var to := Vector3(s * 0.26, -1.0, 0.30).lerp(Vector3(s * 0.10, -0.2, 1.0), smoothstep(0.45, 0.95, -d.y)); return T.inverse() * to.lerp(Vector3(s * 0.80, -0.25, -0.60), smoothstep(0.10, 0.85, d.y))

## A hand round the handle of something for hand to hand. The hand stays on the handle, at `at` in its space, and may turn about it as it likes: so it turns until the
## forearm comes straight into it. What is left the wrist bends, and past STIFF the elbow gives way. off: how far it has let go, to `there` instead.
const WRIST := 0.703      # of the way from the elbow to the middle of a fist
const STIFF := 0.42
var _round: Array[float] = [NAN, NAN]
func _clasp(i: int, at: Vector3, pole: Vector3, dt: float, off := 0.0, there := Vector3.ZERO) -> void:
	var h: Dictionary = (Holds.R if i else Holds.L)[gun_key]; var t := Transform3D(Basis(h.q as Quaternion), h.o); t.origin.z = at.z; var X := gun.transform * Transform3D(Basis(), Vector3(at.x, at.y, 0)); var a := X.basis.z; var c := t.basis.y.z
	var was := atan2(-t.basis.y.x, t.basis.y.y); var want := 0.0 if is_nan(_round[i]) else _round[i]; var w := Vector3.ZERO; var e := Vector3.ZERO; var asked := pole; if live and _side[i] != Vector3.ZERO: pole = aim.basis.inverse() * _side[i] # the hand turns to where the elbow really is
	for q in (2 if _close or not live else 1):
		var had := want; w = X * (Transform3D(Basis(Vector3.BACK, want), Vector3.ZERO) * t).origin; e = _elbow(i, w, pole, a, c); var y := X.basis.inverse() * (e - w).normalized(); if Vector2(y.x, y.y).length() > 0.12: want = atan2(-y.x, y.y) - was
		if absf(angle_difference(had, want)) < 0.02: break # it sits as it did a frame ago
	var sure := Transform3D(Basis(Vector3.BACK, want), Vector3.ZERO) * t; w = X * sure.origin; e = _elbow(i, w, pole, a, c); var worst := (X.basis * sure.basis.y).angle_to(e - w)
	if worst > 0.85: # close to the shoulder that doesn't settle: look all the way round
		var from := want; var base := 0.0 if is_nan(_round[i]) else _round[i]; worst += 0.12 * absf(angle_difference(base, want))
		for q in 12:
			var f := from + (q + 1) * TAU / 13.0; var s := Transform3D(Basis(Vector3.BACK, f), Vector3.ZERO) * t; w = X * s.origin; e = _elbow(i, w, pole, a, c); var b := (X.basis * s.basis.y).angle_to(e - w) + 0.12 * absf(angle_difference(base, f)); if b < worst: worst = b; want = f
	_round[i] = want if is_nan(_round[i]) or dt <= 0.0 else wrapf(_round[i] + clampf(angle_difference(_round[i], want) * (1.0 - exp(-dt * 45.0)), -dt * 32.0, dt * 32.0), -PI, PI); var lag := angle_difference(want, _round[i]); if absf(lag) > 0.6: _round[i] = wrapf(want + signf(lag) * 0.6, -PI, PI)
	var H := X * (Transform3D(Basis(Vector3.BACK, _round[i]), Vector3.ZERO) * t); if off > 0.0: H.origin = H.origin.lerp(there, off)
	w = H.origin; e = _elbow(i, w, asked, a, c, off); var u: MeshInstance3D = arms[i][0]; var S := u.position; var n := (w - S).normalized(); var along := n * (e - S).dot(n); var bow := e - S - along; if bow.length() > 0.02: e = S + along + _clear(i, S, w, along, bow.normalized(), bow.length(), a, c) * bow.length()
	var y1 := (S - e).normalized(); var y2 := (e - w).normalized(); var x1 := y1.cross(y2).normalized()
	x1 = Vector3.RIGHT if x1.length_squared() < 0.5 else x1; u.basis = Basis(x1, y1, x1.cross(y1)); var x2 := (x1 - y2 * x1.dot(y2)).normalized(); var hx := H.basis.x - y2 * H.basis.x.dot(y2)
	x2 = x2.rotated(y2, clampf(x2.signed_angle_to(hx.normalized(), y2) * 0.75, -2.0, 2.0)); var F := Transform3D(Basis(x2, y2, x2.cross(y2)), e); if off > 0.0: H.basis = H.basis.orthonormalized().slerp(F.basis.orthonormalized(), off)
	arms[i][1].basis = u.basis.transposed() * F.basis; hands[i].transform = F.affine_inverse() * H
## Puts the weapon where both hands can get to it, and as far out as it takes to keep the hands and the end of the handle off the body. A shoulder goes along a little.
func _within(at: Array[Vector3], off: float) -> void:
	var most := (float(R.armu) + float(R.arml) * WRIST) * 0.985; var T := aim.transform; var home := T.basis.inverse(); var o: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]; var one := off > 0.3; var hilt := Vector3(0.0, at[0].y, _rear - 0.02)
	for i in 2: var h: Dictionary = (Holds.R if i else Holds.L)[gun_key]; o[i] = h.o; o[i].z = 0.0; if not is_nan(_round[i]): o[i] = o[i].rotated(Vector3.BACK, _round[i])
	for i in 2: if i == 1 or not one: var d: Vector3 = gun.transform * (at[i] + o[i]) - (arms[i][0].position as Vector3); var l := d.length(); if l > most * 0.80: arms[i][0].position += home * (T.basis * d * Vector3(0.25, 0.6, 1.0)).normalized() * minf(l - most * 0.80, GIVE)
	for q in 4:
		var stood := gun.transform
		for i in 2: if i == 1 or not one: gun.position += home * _out(T * (gun.transform * at[i]), 0.080)
		if not one and q < 3: # the end of the handle goes aside: the weapon turns about the hands
			var tail := gun.transform * hilt; var push := home * _out(T * tail, 0.030)
			if push != Vector3.ZERO: var c := gun.transform * ((at[0] + at[1]) * 0.5); var B := Basis(Quaternion((tail - c).normalized(), (tail + push - c).normalized())); gun.transform = Transform3D(B * gun.basis, c + B * (gun.position - c))
		for i in 2: if i == 1 or not one: var d: Vector3 = gun.transform * (at[i] + o[i]) - (arms[i][0].position as Vector3); var l := d.length(); if l > most: gun.position -= d * ((l - most) / l)
		if gun.transform == stood: break
var _rear := 0.3          # how far behind its middle the handle ends
## Where the elbow is while the wrist is at w: as far toward the pole as the wrist allows. a: the handle, c: the cosine the hand wants between it and the forearm.
func _elbow(i: int, w: Vector3, pole: Vector3, a: Vector3, c: float, off := 0.0) -> Vector3:
	var S: Vector3 = arms[i][0].position; var U: float = R.armu; var L := float(R.arml) * WRIST; var d := w - S; var far := clampf(d.length(), 0.10, U + L - 0.002); var n := d.normalized(); var k := (U * U - L * L + far * far) / (2.0 * far); var h := sqrt(maxf(0.0, U * U - k * k))
	var u := (pole - n * pole.dot(n)).normalized(); var m := S + n * k; var A := (m - w).dot(a) / L; var B := h * u.dot(a) / L; var got := acos(clampf(A + B, -1.0, 1.0)); var ok := acos(c); if absf(got - ok) <= STIFF or off > 0.5: return m + u * h
	var v := n.cross(u); var C := h * v.dot(a) / L; var far_ := sqrt(B * B + C * C); if far_ < 0.02: return m + u * h
	var y := acos(clampf((cos(clampf(got, ok - STIFF, ok + STIFF)) - A) / far_, -1.0, 1.0)); var p := atan2(C, B); var t1 := wrapf(p + y, -PI, PI); var t2 := wrapf(p - y, -PI, PI); var th := clampf(t1 if absf(t1) < absf(t2) else t2, -1.9, 1.9) * (1.0 - off)
	return m + (u * cos(th) + v * sin(th)) * h

var calm := 0.0   # 1 = standing easy with the gun lowered, as on the garage turntable

# ---------------------------------------------------------------- how it moves
# The robot that wears this rig sets these. The garage leaves them alone.
var live := false         # stands in an arena: feet find the ground and stay where they were put
var crawl := 0.0          # 0 upright, 1 flat on its belly
var limp := -1            # the leg that ends at the knee while it hops on the other, -1 for none
var lost := -1            # crawling because both of them do, -1 when not
var beat := 0.0           # crawling: how far into the current pull, 0 to 1
var haul := false         # pulling itself up onto a ledge
var duck := 0.0           # down on one knee, 0 to 1
var leapt := 0.0          # seconds left of pushing off a wall, and which side that was on
var leap_side := -1.0
const LEAP := 0.42
## Off a wall: the near foot and the near hand stay on it for as long as they reach.
func leap(side: float) -> void: leapt = LEAP; leap_side = signf(side)
var _wl := 0.0            # the wall it runs along, faded: -1 on its left, 1 on its right
var _hl := 0.0
var _dk := 0.0
var _hop := 0.0           # on one leg

const NEAR := 35.0        # metres from the camera within which feet feel for the ground
const KNEE := Vector3(0, 0.12, -1)
var _sink := 0.0          # knees giving after a landing
var _sinkv := 0.0
var _fall := 0.0
var _landed := true
var _knock := Vector3.ZERO # staggering from a heavy hit
var _knockv := Vector3.ZERO
var _yaw := 0.0
var _hind := false         # goes back rather than ahead
const WAIST := 1.05       # how far the hips turn away from the chest to run where it goes
const TILT := 0.60        # how far it leans out from a wall it runs along
var _slid := 0.0
var _drag := 0.0
var _drop := 0.0
var _close := false
var _closet := randf() * 0.3
var _feelt := 0.0
var _foot := 0
var _skip := 0.0
var _seen: Fx.Watcher # with room around it, for its shadow
var _gnd := PackedFloat32Array([0, 0])     # ground under each foot, above or below the robot's own
var _gwant := PackedFloat32Array([0, 0])
var _nrm := PackedVector3Array([Vector3.UP, Vector3.UP])
var _nwant := PackedVector3Array([Vector3.UP, Vector3.UP])
var _plant := PackedVector3Array([Vector3.ZERO, Vector3.ZERO]) # where each foot stands, in the world
var _from := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _face := PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD])
var _stept := PackedFloat32Array([-1, -1])

# ---- what the upper body is busy with. The robot sets these too.
var rush := false         # striding along with nobody to shoot at: the gun comes across the chest and the shoulders work
var easy := false         # nobody about: the gun is carried low
var loading := -1.0       # how far through a reload, 0 to 1
var dry := false          # that reload began with an empty gun
var _rush := 0.0
var _ease := 0.0
var _draw := 1.0          # bringing up another weapon
var _toss := 0.0          # throwing, 1 to 0
var _blow := 0.0          # striking with the gun, 1 to 0
var _back := Vector3.ZERO # the gun's kick: how far it was pushed, and how far it climbed
var _backv := Vector3.ZERO
var _climb := Vector3.ZERO
var _climbv := Vector3.ZERO
var _rate := 0.0          # how fast the whole robot turns
var _was_yaw := 0.0
var _busy := 0.0          # reloading, faded in and out
var _twist := 0.0         # the shoulders against the hips
## Standing easy, measured off the pilot's sheets: which way a long gun points, where its butt is from the middle of the shoulders, which way the
## elbows hang, where each foot stands (out, back, turned; the left one first), and how far the chest and the head bow.
const REST := {
	"anthro": {dir = Vector3(-0.80, -0.44, -0.38), butt = Vector3(0.290, -0.095, -0.185), out = Vector3(-1.0, -0.55, 0.30), elbow = Vector3(1.0, -0.45, 0.25), feet = [Vector3(0.055, -0.075, 0.12), Vector3(0.060, 0.050, -0.50)], bow = 0.01, nod = 0.03, turn = 0.12, low = 0.018},
	"xeno": {dir = Vector3(-0.82, -0.40, -0.36), butt = Vector3(0.310, -0.130, -0.170), out = Vector3(-1.0, -0.35, 0.30), elbow = Vector3(1.0, -0.12, 0.10), feet = [Vector3(0.050, -0.110, 0.10), Vector3(0.080, 0.080, -0.70)], bow = 0.01, nod = 0.02, turn = 0.30, low = 0.030},
	"stalk": {dir = Vector3(-0.78, -0.42, -0.46), butt = Vector3(0.300, -0.130, -0.170), out = Vector3(-1.0, -0.35, 0.30), elbow = Vector3(1.0, -0.20, 0.20), feet = [Vector3(0.120, -0.060, 0.55), Vector3(0.060, -0.020, -0.12)], bow = 0.05, nod = 0.06, turn = -0.42, low = 0.040}} # the Xenobot of the armory page, which that sheet shows mirrored
var way := "" # which of these, if not its own kind's
const SMALL := ["pistol", "magnum", "machpistol"]

## One shot's worth of recoil. 1 is a rifle's.
func kick(k: float) -> void:
	k = clampf(k, 0.0, 5.0); var heavy := 1.35 if holding in SMALL else 1.0
	_backv += Vector3(randf_range(-0.15, 0.15), 0.12, 1.5) * k; _climbv += Vector3(2.0 * heavy, randf_range(-0.7, 0.7), randf_range(-0.6, 0.6)) * k; _knockv.z += 0.10 * k
func toss() -> void: _toss = 1.0
func strike() -> void: _blow = 1.0

## Timers and springs of the arms, before anything is posed.
func _acts(dt: float) -> void:
	_rush = move_toward(_rush, 1.0 if rush and crawl <= 0.0 else 0.0, dt / (0.24 if rush else 0.12)); _ease = move_toward(_ease, 1.0 if easy and not rush and loading < 0.0 and crawl <= 0.0 else 0.0, dt / (0.55 if easy else 0.15))
	_draw = minf(1.0, _draw + dt / 0.32); _toss = maxf(0.0, _toss - dt / 0.62); _blow = maxf(0.0, _blow - dt / 0.44); _busy = move_toward(_busy, 1.0 if loading >= 0.0 and loading < 0.90 else 0.0, dt / 0.20)
	var n := clampi(int(ceilf(dt / 0.010)), 1, 5); var h := dt / n
	for i in n: _backv += (-_back * 900.0 - _backv * 40.0) * h; _back += _backv * h; _climbv += (-_climb * 420.0 - _climbv * 27.0) * h; _climb += _climbv * h
	_back.z = clampf(_back.z, -0.03, 0.11); _climb = _climb.limit_length(0.45)
	var y := global_rotation.y; _rate = lerpf(_rate, clampf(angle_difference(_was_yaw, y) / maxf(dt, 0.001), -9.0, 9.0), minf(1.0, dt * 14.0)); _was_yaw = y
	var k := 1.0 - _toss; var want := 0.0
	if _toss > 0.0: want = lerpf(lerpf(0.42 * smoothstep(0.0, 0.14, k), -0.46, smoothstep(0.14, 0.36, k)), 0.0, smoothstep(0.45, 0.95, k))
	if _blow > 0.0: want += sin(pow(1.0 - _blow, 0.6) * PI) * 0.55
	_twist = lerpf(_twist, want, minf(1.0, dt * 30.0))

## Where the left hand takes hold: at the forend, which lies in the palm, or as far out along the gun as the arm goes.
func _along(T: Transform3D, fore: Vector3) -> Vector3:
	var p := T * (fore + Vector3(0, 0.020, 0)); if _butt <= 0.0: return p
	var d: Vector3 = p - arms[0][0].position; var far: float = R.armu + R.arml - 0.016; var b := d.dot(T.basis.z); var c := d.length_squared() - far * far
	return p if c <= 0.0 or b * b < c else p + T.basis.z * clampf(-b - sqrt(b * b - c), 0.0, 0.15)

## Where the gun and the free hand are while all that goes on. Gives back where the left hand should be, in the arms' own space.
func _carry(G: Dictionary, s: float, amp: float) -> Vector3:
	var small := holding in SMALL; var big := holding in ["missile", "minigun"]; var p := gun.position; var q := gun.rotation; var r := smoothstep(0.0, 1.0, _rush); var e := smoothstep(0.0, 1.0, _ease) * (1.0 - r)
	var pin := (1.0 - r) if _butt > 0.0 else 0.0 # how much the gun turns about its butt rather than its grip
	# low: the butt stays near the shoulder and the muzzle hangs; at a run it rocks with the steps
	if e > 0.0: p += (Vector3(-0.055, -0.115, 0.075) if _butt <= 0.0 else Vector3(-0.004, -0.050, -0.028)) * e if not small else Vector3.ZERO; p += (Vector3.ZERO if not small else Vector3(-0.03, -0.24, 0.14)) * e * (0.5 if big else 1.0) + Vector3(0.012 * s, 0.0, 0.0) * amp * e; q += (Vector3(-0.52, 0.34, 0.16) if not small else Vector3(-0.70, 0.12, 0.0)) * e * (0.35 if big else 1.0) + Vector3(0.0, 0.05 * s, 0.03 * s) * amp * e
	if r > 0.0:
		if small: # the arms pump; the pistol goes with its hand
			var f := 0.5 - 0.5 * s; var a := lerpf(-0.95, 0.30, f); var h := Vector3(0.27, -0.50, 0.12).lerp(Vector3(0.17, -0.24, -0.36), f) + Vector3(0.0, -0.05 * sin(f * PI), 0.0); q = q.lerp(Vector3(a, 0.10 + 0.25 * f, 0.10), r); p = p.lerp(h - Basis.from_euler(q) * (G.grip as Vector3), r)
		elif big: p += Vector3(0.018 * s, -0.05, 0.03) * r; q += Vector3(-0.16, 0.14 + 0.06 * s, 0.05 * s) * r
		else: p = p.lerp(Vector3(0.055 + 0.030 * s, -0.205 + 0.012 * absf(s), -0.275), r); q = q.lerp(Vector3(-0.30, 0.86 + 0.13 * s, 0.34 + 0.05 * s), r)
	var d := 1.0 - smoothstep(0.0, 1.0, _draw); if d > 0.0: pin *= 1.0 - d; p += Vector3(-0.02, -0.26, 0.12) * d; q += Vector3(-0.95, 0.30, 0.25) * d
	# turning: the muzzle trails a little behind the shoulders
	q.y -= clampf(_rate * 0.016, -0.10, 0.10); q.z += clampf(_rate * 0.018, -0.12, 0.12)
	if _blow > 0.0: var b := sin(pow(1.0 - _blow, 0.6) * PI); pin *= 1.0 - b; p += Vector3(-0.13, 0.06, -0.20) * b; q += Vector3(-0.10, 1.05, 0.70) * b
	if _toss > 0.0: var b := smoothstep(0.0, 0.2, _toss) * smoothstep(0.0, 0.1, 1.0 - _toss); p += Vector3(0.02, -0.07, 0.07 if _butt <= 0.0 else -0.01) * b; q += Vector3(-0.30, 0.10, 0.0) * b
	var b2 := smoothstep(0.0, 1.0, _busy); if b2 > 0.0: p += (Vector3(-0.055, -0.035, 0.065) if _butt <= 0.0 else Vector3(-0.020, -0.030, -0.052)) * b2 * (0.4 if big else 1.0) if not small else Vector3.ZERO; p += (Vector3.ZERO if not small else Vector3(-0.045, 0.02, 0.13)) * b2 * (0.4 if big else 1.0); q += (Vector3(0.28, 0.26, -0.52) if not small else Vector3(0.42, 0.20, -0.36)) * b2 * (0.3 if big else 1.0)
	gun.rotation = q + _climb; gun.position = p + _back + (Vector3(0, 0, _butt) - gun.basis * Vector3(0, 0, _butt)) * pin
	# the left hand
	var T := gun.transform; var hand := _along(T, G.fore); var m := Vector4.ZERO
	if small and r > 0.0: var f := 0.5 + 0.5 * s; hand = hand.lerp(Vector3(-0.29, -0.50, 0.12).lerp(Vector3(-0.15, -0.20, -0.36), f) + Vector3(0.0, -0.05 * sin(f * PI), 0.0), r)
	if small and e > 0.0: hand = hand.lerp(T * (G.fore as Vector3) + Vector3(-0.02, 0.0, 0.0), e)
	if loading >= 0.0 and loading < 1.0:
		var k := loading
		if Holds.M.has(gun_key): # out with the old one, down to the belt, up with the next
			var M: Dictionary = Holds.M[gun_key]; var grab: Vector3 = (M.o as Vector3) - Basis(M.q as Quaternion).y * 0.075; var at := T * grab; var belt := Vector3(-0.21, -0.53, -0.04); var away := smoothstep(0.15, 0.36, k) * (1.0 - smoothstep(0.42, 0.62, k)); var seat := smoothstep(0.14, 0.18, k) * (1.0 - smoothstep(0.62, 0.68, k)) * 0.045
			var to := at.lerp(belt, away) + Vector3(-0.07, 0.0, -0.05) * sin(away * PI) - T.basis.y * seat
			if k > 0.14 and k < 0.70: var off := T.affine_inverse() * to - grab; var a := 0.35 * away; m = Vector4(off.x, off.y - (cos(a) - 1.0) * grab.y + sin(a) * grab.z, off.z - sin(a) * grab.y - (cos(a) - 1.0) * grab.z, a)
			hand = hand.lerp(to, smoothstep(0.02, 0.12, k) * (1.0 - smoothstep(0.72, 0.84 if not dry else 0.78, k)))
			if dry: hand = hand.lerp(T * Vector3(-0.045, 0.055, 0.10 - 0.05 * smoothstep(0.80, 0.86, k)), smoothstep(0.71, 0.79, k) * (1.0 - smoothstep(0.87, 0.99, k)))
		else: hand = hand.lerp(T * Vector3(-0.07, 0.03, 0.02) + Vector3(0.0, 0.02 * sin(k * 40.0), 0.0), smoothstep(0.05, 0.25, k) * (1.0 - smoothstep(0.75, 0.97, k)))
	if m != _mag: _mag = m; gun.set_instance_shader_parameter("mag", m)
	if _toss > 0.0:
		var k := 1.0 - _toss; var cock := Vector3(-0.38, 0.17, 0.14); var free := Vector3(-0.17, 0.24, -0.50); var down := Vector3(-0.02, -0.22, -0.46); hand = hand.lerp(cock, smoothstep(0.0, 0.14, k)).lerp(free, smoothstep(0.14, 0.34, k)).lerp(down, smoothstep(0.34, 0.60, k)).lerp(hand, smoothstep(0.60, 1.0, k))
	return hand
var _mag := Vector4.ZERO

## A lost leg ends at the knee. side: the one that is missing while it still stands; all: not -1 if they both are.
func sever(side: int, all := -1) -> void:
	limp = side; lost = all; for i in 2: legs[i][1].visible = i != side and all < 0

## How many arms end at the elbow: the left one first. Without either there is nothing to hold a weapon with.
var armless := 0
func unhand(gone: int) -> void:
	armless = gone; if arms.size(): arms[0][1].visible = gone < 1; arms[1][1].visible = gone < 2; gun.visible = gone < 2
## Where an arm hangs that has nothing to do any more.
func _dangle(i: int, swing: float) -> Vector3: var l := (float(R.armu) + float(R.arml)) * 0.97; var a := 0.30 + 0.03 * sin(_t * 2.3 + i); return arms[i][0].position + aim.basis.orthonormalized().inverse() * Vector3((i * 2 - 1) * sin(a) * l, -cos(a) * l, 0.06 + swing * (0.34 if i else -0.34)) # no elbow left to bend: the stump just hangs and swings

## Pushed by a hit: along `dir`, in the world. 1 is a hard one.
func jolt(dir: Vector3, k: float) -> void:
	if dir.is_finite(): _knockv += (global_basis.inverse() * dir).limit_length(1.0) * clampf(k, 0.0, 1.4) * 4.2

## Where a leg ends: the ankle, or the knee it stops at.
func stump(i: int) -> Vector3: return legs[i][1].global_position

## Bends one leg so its ankle reaches `to` with the knee toward `pole` and the sole lying as `sole` says. All in the rig's own space.
func _leg(i: int, to: Vector3, pole: Vector3, sole: Basis) -> void:
	var T: float = R.thigh; var S: float = R.shin; var inv := hips.basis.transposed(); var B3 := Basis()
	if hocks: # on its toes: the more room there is, the further back the hock goes; stretched out, all three bones line up
		var h: Vector3 = hips.position + hips.basis * legs[i][0].position - to; var M: float = R.meta; var room := clampf((T + S + M - h.length()) / 0.40, 0.04, 1.0)
		var up := (h.normalized() + sole.z.lerp(Vector3.UP, crawl) * 0.80 * room).normalized(); var x := (sole.x - up * sole.x.dot(up)).normalized(); B3 = Basis(x, up, x.cross(up)); to += up * M
	var d: Vector3 = inv * (to - hips.position) - legs[i][0].position; var l := clampf(d.length(), absf(T - S) + 0.12, T + S - 0.003); var n := d.normalized(); pole = inv * pole
	var a := (T * T - S * S + l * l) / (2.0 * l); var side := (pole - n * pole.dot(n)).normalized(); var e := n * a + side * sqrt(maxf(0.0, T * T - a * a))
	var y1 := -e / T; var z1 := -(side - y1 * side.dot(y1)).normalized(); var B1 := Basis(y1.cross(z1), y1, z1)
	var y2 := -(n * l - e).normalized(); var x2 := (B1.x - y2 * B1.x.dot(y2)).normalized(); var B2 := Basis(x2, y2, x2.cross(y2))
	legs[i][0].basis = B1; legs[i][1].basis = B1.transposed() * B2
	if hocks: hocks[i].basis = B2.transposed() * inv * B3; legs[i][2].basis = B3.transposed() * sole
	else: legs[i][2].basis = B2.transposed() * inv * sole

## How high the ground is under a point beside the robot, and which way it leans.
func _feel(i: int, at: Vector3) -> void:
	var X := global_transform; if not X.is_finite(): return
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(X * Vector3(at.x, 0.55, at.z), X * Vector3(at.x, -0.50, at.z), 1))
	if h.is_empty(): _gwant[i] = -0.10; _nwant[i] = Vector3.UP; return # over an edge: the foot hangs a little
	_gwant[i] = (X.basis.y.normalized()).dot(h.position - X.origin); var n: Vector3 = X.basis.inverse() * (h.normal as Vector3); _nwant[i] = n if n.y > 0.55 else Vector3.UP

## Keeps a standing foot where it was put down until the body has turned or drifted too far, then takes a step.
func _stand(i: int, want: Vector3, turn: float, dt: float, X: Transform3D) -> float:
	var goal := X * want; var face := X.basis * Vector3(-sin(turn), 0, -cos(turn)); var up := 0.0
	if _stept[i] < 0.0:
		var off := _plant[i].distance_to(goal)
		if off > 1.1: _plant[i] = goal; _face[i] = face
		elif (off > 0.15 or _face[i].dot(face) < 0.86) and _stept[1 - i] < 0.0: _stept[i] = 0.0; _from[i] = _plant[i]
	if _stept[i] >= 0.0:
		_stept[i] += dt / 0.21; var k := smoothstep(0.0, 1.0, _stept[i]); _plant[i] = _from[i].lerp(goal, k); _face[i] = (_face[i].lerp(face, k) + face * 0.001).normalized(); up = sin(k * PI) * 0.075
		if _stept[i] >= 1.0: _stept[i] = -1.0
	return up

## vel is in the robot's own space.
## How far it gets in one full stride, both feet.
func stride_at(sp: float) -> float: return clampf(0.9 + 0.5 * sp, 1.2, 5.2)

func animate(dt: float, vel: Vector3, floor_: bool, pitch: float, sliding: bool, wall: float) -> void:
	if live: # far away every second frame will do, and out of sight every third
		_closet -= dt; _skip += dt; if _seen == null: _seen = Fx.watcher(self, AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6)))
		if _closet <= 0.0: _closet = 0.3; var c := get_viewport().get_camera_3d(); _close = c != null and c.global_position.distance_squared_to(global_position) < NEAR * NEAR
		if _skip < (0.040 if _seen and not _seen.sees() else (0.0 if _close else 0.024)): return
		dt = _skip; _skip = 0.0
	dt = minf(dt, 0.05); _dt = dt; _even = not _even; _t += dt; if live: _acts(dt)
	var duel := fight != null and fight.on() and crawl <= 0.0; var mv := moves; var ball := 0.0
	mv.key = gun_key; if duel: mv.step_on(dt, fight, easy or rush, clampf(-vel.z / 8.0, 0.0, 1.0), global_basis.orthonormalized().inverse() * transform.basis.orthonormalized(), clampf(Vector2(vel.x, vel.z).length() / 7.0, 0.0, 1.0), smoothstep(0.0, 1.0, absf(_wl)), smoothstep(0.0, 1.0, maxf(_slid, _dk))); ball = smoothstep(0.0, 1.0, mv.tuck); _twist = 0.0
	if ball <= 0.0 and _balled: transform = Transform3D(); _balled = false # only after a roll: in the menu the robots stand where they were put
	var sp := Vector2(vel.x, vel.z).length(); var size := float(R.hips) / 0.96; var toes := not hocks.is_empty(); var A: float = R.sole if toes else R.hips - R.thigh - R.shin
	_wl = move_toward(_wl, wall if ball <= 0.0 else 0.0, dt * 8.0); _hl = move_toward(_hl, 1.0 if haul and crawl <= 0.0 else 0.0, dt * 8.0); _dk = move_toward(_dk, duck if floor_ and ball <= 0.0 else 0.0, dt * 7.0); leapt = maxf(0.0, leapt - dt); _hop = move_toward(_hop, 1.0 if limp >= 0 and crawl <= 0.0 else 0.0, dt * 5.0)
	var side := absf(_wl); var off_ := smoothstep(0.0, 0.10, leapt) * (1.0 - side); var up_side := _wl if side > 0.0 else 0.0; var kneel := smoothstep(0.0, 1.0, _dk)
	_air = move_toward(_air, 0.0 if floor_ or wall != 0.0 else 1.0, dt * 7.0); _slid = move_toward(_slid, 1.0 if sliding else 0.0, dt * 9.0)
	# springs: knees after a landing, the whole body after a hit
	if floor_ and not _landed: _sinkv += clampf(-_fall * 0.8, 0.0, 9.0)
	_landed = floor_; if not floor_: _fall = vel.y
	_sinkv += (-_sink * 190.0 - _sinkv * 20.0) * dt; _sink = clampf(_sink + _sinkv * dt, -0.05, 0.30)
	_knockv += (-_knock * 150.0 - _knockv * 13.0) * dt; _knock = (_knock + _knockv * dt).limit_length(0.5)
	# stride: while a foot is down it moves back exactly as fast as the robot goes forward
	var dx := vel.x / maxf(sp, 0.1); var dz := vel.z / maxf(sp, 0.1); var stride := stride_at(sp); if sp > 0.3: _ph = fposmod(_ph + dt * sp / stride, 1.0)
	var half := int(_ph * 2.0); if half != _half: _half = half; if tread.is_valid() and sp > 1.2 and _air < 0.3 and _slid < 0.3: tread.call(sp)
	var amp := clampf(sp / 7.0, 0.0, 1.0) * (1.0 - _air) * (1.0 - _slid); var go := smoothstep(0.35, 1.6, sp); 	# the legs run where the robot goes and the chest looks where it aims: the hips turn most of the way toward the first, ahead or, going back, tail first
	if sp > 0.3: _hind = dz > (0.20 if _hind else 0.50)
	var off_way := atan2(-dx, dz) if _hind else atan2(dx, -dz); _yaw = lerpf(_yaw, -clampf(off_way, -WAIST, WAIST) * go * (1.0 - _air), minf(1.0, dt * 9.0))
	var fx := -sin(_yaw); var fz := -cos(_yaw); var ex := -fz; var ez := fx; var on_ := dx * fx + dz * fz; var by_ := absf(dx * ex + dz * ez) # ahead and to the right of the hips, and how much of the way is along each
	_lean = _lean.lerp(Vector2(clampf((vel.x * fx + vel.z * fz) * 0.028, -0.3, 0.3), clampf(-(vel.x * ex + vel.z * ez) * 0.025, -0.25, 0.25)) * (1.0 - crawl), minf(1.0, dt * 8.0))
	var L := minf(stride * 0.62, lerpf(lerpf(0.90, 1.02, smoothstep(2.3, 5.2, sp)), 0.66, by_) * size); var duty := L / stride
	var still := (1.0 - clampf(sp / 3.0, 0.0, 1.0)) * (1.0 - _air) * (1.0 - _slid); var stance := still * (1.0 - calm) # planted, knees bent, weight over the front foot
	var breath := sin(_t * 1.7) * 0.006 * still; var runs := smoothstep(2.3, 5.2, sp); var ground := (1.0 - _air) * (1.0 - _slid)
	# walking, the hips vault over the leg that stands and are highest right above it; running, that leg gives like a spring and they are lowest there
	var over := cos((_ph - duty * 0.5) * TAU * 2.0); var bob := over * lerpf(0.042 * smoothstep(0.4, 1.8, sp), -0.046 - 0.014 * _rush, runs) * size * ground
	# on one leg it goes in hops, two to the stride: down on the foot, and up off it
	var hop_ := fposmod(_ph * 2.0, 1.0); var spring := -0.075 * sin(PI * hop_ / 0.42) if hop_ < 0.42 else 0.125 * sin(PI * (hop_ - 0.42) / 0.58); bob = lerpf(bob, spring * size * go * ground, _hop)
	var beat_ := (_ph - duty * 0.5) * TAU; var c := cos(beat_) * amp * (1.0 - _hop); var s_ := sin(beat_) * amp * (1.0 - 0.6 * _hop); var rl := _rush * (1.0 - crawl) # c: 1 with all the weight on the left foot, -1 on the right. s_: -1 with the left foot foremost, 1 with the right
	var shy := absf(on_) * (1.0 - 0.35 * by_)
	_drop = lerpf(_drop, clampf(minf(_gnd[0], _gnd[1]), -0.34, 0.20) * (1.0 - _air) * (1.0 - _slid) * (1.0 - crawl), minf(1.0, dt * 16.0))
	var ease_ := calm * still; var rest: Dictionary = REST[way if way != "" else style]
	var lowly := mv.sink if duel else 0.0; var weight := -c * lerpf(0.085, 0.022, runs) * (1.5 if toes else 1.0) * shy; hips.position = Vector3(_knock.x * 0.22 + weight * ex, R.hips - lowly * size - (stance * (1.0 - go) * (0.055 if toes else 0.115) + ease_ * float(rest.low)) * size - lerpf(0.047 * go, 0.100, runs) * ground * size * (1.0 - 0.7 * _hop) + bob - 0.52 * size * _slid - (0.44 if not toes else 0.46) * size * kneel * (1.0 - 0.28 * go) - _sink * size + breath + _drop, _knock.z * 0.22 + weight * ez + float(R.get("back", 0.0)) * (1.0 - 0.5 * _slid))
	var wq := Basis(Vector3.BACK, signf(_wl) * TILT); var foot_ := Vector3(signf(_wl) * 0.42, 0.24 * size, 0.0) # along a wall it runs as it does on the ground, only leaning out from it
	if side > 0.0: hips.position = hips.position.lerp(foot_ + wq * Vector3(0.0, (hips.position.y + lowly * size) * 0.94, 0.0) + Vector3(0.0, 0.0, hips.position.z), smoothstep(0.0, 1.0, side))
	var bank := clampf(_rate * sp * 0.0045, -0.16, 0.16) * (1.0 - _slid) * (1.0 - crawl) if live else 0.0 # into a turn, as anyone at speed
	var drop := -c * lerpf(0.17, 0.065, runs) * shy; var turn_ := s_ * lerpf(lerpf(0.30, 0.13, runs), 0.16, rl) * shy # the hip over the free leg sinks; the hip of the leading leg goes ahead
	hips.rotation = Vector3(-_lean.x * lerpf(0.60, 0.95, runs) * (1.0 - _slid) + 0.66 * _slid + _knock.z * 0.5 - 0.16 * _air * clampf(-vel.z / 7.0, 0.0, 1.0) + 0.10 * _hl, stance * -0.18 * (1.0 - kneel) + _yaw + turn_ - 0.30 * _slid, _lean.y * (1.0 - _slid) + up_side * TILT + leap_side * 0.50 * off_ - _knock.x * 0.5 + drop + bank + 0.10 * _slid)
	if _hop > 0.0: var g := 1.0 if limp == 0 else -1.0; hips.position.x += g * (0.070 + 0.010 * sin(_t * 2.6)) * _hop; hips.rotation.z += -g * (0.10 + 0.035 * sin(_t * 2.6) * (1.0 - go)) * _hop # its weight over the foot that is left
	var hunch := float(R.get("stoop", 1.0)) * (0.20 * stance * (1.0 - kneel) + 0.21 * amp + 0.13 * _air + 0.16 * kneel) * (0.0 if both else 1.0) * (1.0 - _slid) + maxf(0.0, _sink) * 1.3 + 0.18 * rl + 0.10 * _hop + 0.012 * cos(beat_ * 2.0) * amp - 0.05 * _ease * still
	var sway := -s_ * lerpf(lerpf(0.34, 0.17, runs), 0.24, rl) * lerpf(0.45, 1.0, maxf(_ease, rl)) * shy # the shoulders go against the hips
	hunch += (float(R.get("bow", 0.0)) + ease_ * float(rest.bow)) * (1.0 - _slid)
	# a long gun wants its shoulder back and the other one forward, so the butt sits on the chest and not in it
	var blade := (0.46 * (1.0 - _rush) * (1.0 - 0.25 * _ease) * (1.0 - 0.6 * smoothstep(0.0, 0.3, _toss)) * (1.0 - calm)) * (1.0 - 0.3 * clampf(_yaw, 0.0, 1.0)) if _butt > 0.0 else 0.0
	if duel: hips.position.z -= mv.step; hunch += mv.bend; hips.rotation.y += mv.twist * 0.30 * (1.0 - ball); hips.rotation.x -= 0.45 * ball
	torso.rotation = Vector3(-hunch + _knock.z * 0.9, stance * 0.18 - blade - _yaw * 0.85 - turn_ + sway + _twist + (mv.twist * 0.70 if duel else 0.0), -_knock.x * 0.8 - drop * 1.25 - bank * 0.35 - up_side * TILT * 0.30)
	if crawl > 0.0: _belly(sp, dt)
	# legs
	var X := get_global_transform_interpolated() if live else Transform3D(); var H := hips.position; var q := clampf(vel.y / 9.0, -1.0, 1.0); var standing := live and go < 0.5 and _air < 0.3 and _slid < 0.3 and crawl <= 0.0 and ball <= 0.0
	var front := lerpf(0.43, 0.42 if toes else 0.33, runs * maxf(0.0, on_)) # a runner sets the foot down close under the body and pushes a long way back
	for i in 2:
		var s := i * 2.0 - 1.0; var w: float = R.hipw
		# running
		var u := fposmod(_ph + i * 0.5, 1.0); var al: float; var lift := 0.0; var tip := 0.0; var onward := maxf(0.0, on_)
		if u < duty: var k := u / duty; al = front - k; tip = (0.22 * (1.0 - smoothstep(0.0, 0.22, k)) - 0.85 * smoothstep(0.55, 1.0, k)) * onward; lift = -sin(tip) * 0.15 if tip < 0.0 else sin(tip) * 0.055 # down on the heel, off on the toes
		else: var k := (u - duty) / (1.0 - duty); al = lerpf(front - 1.0, front, k * k * (3.0 - 2.0 * k)); lift = sin(PI * pow(k, 0.72)) * lerpf(0.09, 0.27 if toes else 0.40, smoothstep(1.5, 8.0, sp)) * lerpf(0.55, 1.0, onward) * size + 0.11 * (1.0 - smoothstep(0.0, 0.3, k)) * onward + 0.012 * smoothstep(0.7, 1.0, k) * onward; tip = lerpf(-0.85, 0.22, smoothstep(0.1, 0.8, k)) * onward - 0.38 * (1.0 - onward) * sin(PI * k) # backward and sideways the toes hang and come down first
		if toes: lift *= 1.0 - 0.70 * kneel # there is little room under it when it is down
		if toes and u < duty: lift = 0.0; tip *= 0.18 # the toes lie flat until they leave; the long bone above them does the rolling
		var out_ := s * w * (lerpf(1.12, 0.74, amp * absf(on_)) + 0.22 * by_ * amp); var a := Vector3(ex * out_ + dx * al * L, 0.0, ez * out_ + dz * al * L); var turn := _yaw - clampf(off_way + _yaw, -0.7, 0.7) * 0.5 * go
		# standing
		var ft: Vector3 = rest.feet[i]; var st := Vector3(s * (w + lerpf(0.105, ft.x, calm)), 0.0, lerpf(-0.27 if i == 0 else 0.30, ft.y, calm)) * size; if toes: st.z = lerpf(-0.17 if i == 0 else 0.25, ft.y, calm)
		var sturn := lerpf(0.05 if i == 0 else -0.50, ft.z, calm)
		if standing:
			var hop := _stand(i, st, sturn, dt, X); var inv := X.affine_inverse(); st = inv * _plant[i]; st.y = 0.0; var f := inv.basis * _face[i]; sturn = atan2(-f.x, -f.z); lift = lerpf(hop, lift, go)
		elif live: _plant[i] = X * a; _face[i] = X.basis * Vector3(-sin(turn), 0, -cos(turn)); _stept[i] = -1.0
		else: lift *= go
		a = st.lerp(a, go); turn = lerp_angle(sturn, turn, go); tip *= go
		if live and _close and i == _foot and ball <= 0.0:
			_feelt -= dt
			if _feelt <= 0.0: _feelt = 0.045; _foot = 1 - _foot; _feel(i, a if crawl < 0.5 else Vector3(-0.32, 0, -0.45) if i == 0 else Vector3(0, 0, 0.40))
		if not _close: _gwant[i] = 0.0; _nwant[i] = Vector3.UP
		var fast := 1.0 - exp(-dt * 22.0); _gnd[i] = lerpf(_gnd[i], _gwant[i], fast); _nrm[i] = _nrm[i].lerp(_nwant[i], fast)
		var top := _nrm[i].lerp(Vector3.UP, clampf(lift * 7.0 + _air + _slid, 0.0, 1.0)).normalized()
		a = Vector3(a.x, _gnd[i] + lift, a.z) + top * A; var pole := Basis(Vector3.UP, turn) * (KNEE + Vector3(s * lerpf(0.16, 0.05, amp), 0, 0))
		if _air > 0.0: # one knee up, the other trailing; reaching for the ground on the way down
			var up := smoothstep(-0.45, 0.25, q); var fwd := clampf(-vel.z / 7.0, -0.6, 1.0); var f := Vector3(s * (w + 0.02), H.y - (lerpf(0.78, 0.66, up) if i == 0 else lerpf(0.74, 0.46, up)) * size, (lerpf(0.14, 0.44, up) * (0.45 + 0.55 * fwd) if i == 0 else lerpf(-0.26, -0.20, up) * (0.6 + 0.4 * fwd)) * size); a = a.lerp(f, _air); tip = lerpf(tip, lerpf(-0.35, -1.15, up) if i == 0 else lerpf(-0.10, -0.35, up), _air); turn *= 1.0 - _air
		if side > 0.0: # up on the wall: the same stride, the soles against it, the far foot a little lower
			var n := wq.y.lerp(Vector3(-signf(_wl), 0.0, 0.0), 0.60).normalized(); var k := smoothstep(0.0, 1.0, side)
			a = a.lerp(foot_ + Vector3(0.0, s * signf(_wl) * w * 0.95, dz * al * L) + wq.y * lift + wq.x * (s * minf(lift * 0.9, 0.11)) + n * A, k); top = top.lerp(n, k).normalized(); pole = pole.lerp(wq * (KNEE + Vector3(s * 0.28, 0.0, 0.0)), k)
		if off_ > 0.0: # and off it again
			var gone := 1.0 - leapt / LEAP; var n := Vector3(-leap_side, 0.30, 0).normalized()
			if s * leap_side > 0.0: a = a.lerp(Vector3(leap_side * (0.45 + 0.9 * gone), 0.30 + 0.15 * gone, 0.20 + 0.25 * gone) + n * A, off_); top = top.lerp(n, off_ * 0.85).normalized(); tip = lerpf(tip, -0.35 * gone, off_); pole = pole.lerp(Vector3(0, 0.2, -1), off_)
			else: a = a.lerp(H + Vector3(s * (w + 0.10), -0.52 * size, -0.24), off_); tip = lerpf(tip, -0.4, off_)
		if _hl > 0.0: a = a.lerp(H + (Vector3(s * w, -0.40 * size, -0.34) if i == 1 else Vector3(s * w, -0.82 * size, 0.10)), _hl); tip = lerpf(tip, -0.15 if i == 1 else -0.9, _hl); turn *= 1.0 - _hl # one knee up on it already
		if kneel * (1.0 - go) > 0.0: # down on the right knee, or up on bent legs to get along
			a = a.lerp(Vector3(s * (w + 0.03), _gnd[i], -0.30 * size) + top * A if i == 0 else Vector3(s * (w + 0.05), 0.085 + _gnd[i], 0.44 * size), kneel * (1.0 - go)); tip = lerpf(tip, 0.0 if i == 0 else -1.15, kneel * (1.0 - go)); pole = pole.lerp(Vector3(-0.15, 0.9, -1) if i == 0 else Vector3(0.10, -0.55, -1), kneel * (1.0 - go))
		if _hop > 0.0:
			if i == limp: a = a.lerp(H + Vector3(s * (w + 0.03), -0.52 * size, (0.20 + 0.05 * sin(hop_ * TAU) * go + 0.02 * sin(_t * 2.6)) * size), _hop) # what is left of the other one is held up in front
			elif _air < 0.5 and _slid < 0.5:
				var al_ := lerpf(0.42, -0.58, hop_ / 0.42) if hop_ < 0.42 else lerpf(-0.58, 0.42, smoothstep(0.0, 1.0, (hop_ - 0.42) / 0.58)); var up := 0.0 if hop_ < 0.42 else sin(PI * (hop_ - 0.42) / 0.58) * 0.20 * size; var reach := 0.42 * stride * 0.5
				var f := Vector3(s * 0.045 + dx * al_ * reach, _gnd[i] + up, dz * al_ * reach) + top * A; a = a.lerp(Vector3(s * 0.050, _gnd[i], -0.02) + top * A if go < 0.05 else (Vector3(s * 0.050, _gnd[i], -0.02) + top * A).lerp(f, go), _hop); tip = lerpf(tip, (-0.55 * smoothstep(0.28, 0.42, hop_) if hop_ < 0.42 else lerpf(-0.55, 0.12, (hop_ - 0.42) / 0.58)) * maxf(0.0, -dz) * go, _hop); turn *= 1.0 - _hop * (1.0 - go)
		if _slid > 0.0: a = a.lerp(Vector3(s * (w + (0.10 if i == 0 else 0.0)), A + 0.02, (-0.36 if i == 0 else -0.86) * size), _slid); tip = lerpf(tip, 0.0 if i == 0 else 0.85, _slid); turn *= 1.0 - _slid
		if ball > 0.0: a = a.lerp(H + Vector3(s * (w + 0.03), -0.24 * size, -0.30 * size), ball); tip = lerpf(tip, -0.5, ball); turn *= 1.0 - ball; pole = pole.lerp(Vector3(s * 0.1, 0.9, -1.0), ball); top = top.lerp(Vector3.UP, ball).normalized() # knees to the chest
		if crawl > 0.0: # trailing behind; the good leg pushes
			var push := sin(beat * TAU) * 0.5 + 0.5; var good := false; var f := Vector3(s * (w + (0.13 if good else 0.05)), 0.10 + _gnd[1], H.z + (lerpf(0.80, 0.56, push * _drag) if good else 0.84) * size); a = a.lerp(f, crawl); pole = pole.lerp(Vector3(s, 0.15, -0.25) if good else Vector3(s * 0.3, -1, 0), crawl)
		var z := Vector3(sin(turn), 0, cos(turn)); var x := top.cross(z).normalized(); _leg(i, a, pole, Basis(x, top, x.cross(top)) * Basis(Vector3.RIGHT, tip))
		if crawl > 0.0: legs[i][2].basis = legs[i][2].basis.orthonormalized().slerp(Basis(Vector3.RIGHT, -1.05), crawl)
	# head and arms
	if stem: stem.basis = Basis()
	var tilt := pitch - hips.rotation.x - torso.rotation.x; var G: Dictionary = Models.GUNS.get(gun_key, Models.GUNS.rifle)
	var M := (hips.basis * torso.basis).orthonormalized(); var back := M.transposed(); var E := (back * Basis(Vector3.RIGHT, pitch)).get_euler() # the eyes stay level and on the target whatever the body does under them
	var level := E.y; var up_ := E.z * 0.8 * (1.0 - calm); var nod := lerpf(E.x, tilt, calm)
	var to_gun := smoothstep(0.0, 1.0, _busy) * (1.0 - smoothstep(0.62, 0.80, maxf(loading, 0.0)))
	head.rotation = Vector3(clampf(nod - 0.34 * to_gun - ease_ * float(rest.nod), -0.9, 0.9), clampf(level * (1.0 - calm) + _rate * 0.03, -0.7, 0.7) - 0.16 * to_gun - ease_ * float(rest.turn), clampf(up_, -0.4, 0.4) + (0.0 if both or holding in ["missile", "minigun"] else -0.10 * (1.0 - calm) * (1.0 - _rush) * (1.0 - _ease)))
	if not stem: head.rotation.x = maxf(head.rotation.x, -0.55); var dn := clampf(-head.rotation.x / 0.55, 0.0, 1.0); head.position = Vector3(0, R.neck + 0.008 * dn, -0.020 * dn) # looking down, the chin goes out over the collar
	if stem: # the long neck does part of the turning, and keeps the head where it was while the body works under it
		stem.rotation = Vector3(clampf(nod * 0.34, -0.42, 0.34) - 0.13 * (1.0 - 0.5 * calm) + 0.035 * sin(_t * 1.15) * still + 0.055 * sin((_ph - duty * 0.5) * TAU * 2.0) * minf(1.0, sp / 3.0) * ground - 0.10 * rl, clampf(level * 0.45 * (1.0 - calm), -0.35, 0.35) + 0.05 * sin(_t * 0.62) * still, clampf(up_ * 0.5, -0.2, 0.2))
	if both:
		aim.rotation = Vector3(clampf(tilt, -0.6, 0.6) * 0.5 * (1.0 - ball) if duel else tilt * 0.6, 0, 0)
		if duel:
			gun.transform = mv.X; head.rotation *= 1.0 - ball * 0.6; head.rotation.x -= 0.5 * ball - 0.35 * mv.free
			if mv.loose > 0.0: var late := cos((_ph - duty * 0.5) * TAU * 2.0 - 0.9); gun.position.y -= late * 0.014 * mv.loose; gun.basis = Basis(Vector3.BACK, (late * 0.030 + maxf(0.0, -_lean.y) * 1.1) * mv.loose) * Basis(Vector3.UP, sin(beat_ - 0.7) * 0.040 * mv.loose) * gun.basis # its weight comes a little after every step; and leaning over to the right it stays off the ground
		else: var W: Array = Moves.way(holding).carry; gun.transform = Moves.put(W[0], Moves.turned(W[1], W[2]), Moves._apart(W), gun_key) # on show
	else:
		aim.basis = (back * Basis.from_euler(Vector3(pitch, _twist * 0.55, up_side * TILT * 0.45))).slerp(Basis.from_euler(Vector3(tilt * 0.25, level * 0.2 + _twist * 0.55, 0.0)), _rush)
		if calm > 0.0: aim.basis = aim.basis.orthonormalized().slerp(Basis.from_euler(Vector3(tilt - 0.55, 0.42, 0.0)) if _butt <= 0.0 else Basis(), calm)
		var P: Vector3 = R.pocket; gun.rotation = Vector3(0, 0, -0.12 * calm); gun.position = _hold + Vector3(-0.03, -0.17, 0.06) * calm if _butt <= 0.0 else aim.basis.inverse() * P - Vector3(0, 0, _butt + 0.030 * clampf(-pitch, 0.0, 1.0))
		if calm > 0.0 and _butt > 0.0: var B := back * Basis.looking_at(rest.dir, Vector3.UP); gun.transform = gun.transform.interpolate_with(Transform3D(B, back * (rest.butt as Vector3) - B * Vector3(0, 0, _butt)), calm) # across the chest, as on the sheets
	if live and not both and calm <= 0.0 and crawl <= 0.0: # the weapon has weight: it rides on the chest and lags a little behind every step. Taking aim holds it still
		var free_ := lerpf(0.25, 1.0, maxf(_ease, rl)) * smoothstep(0.4, 2.5, sp) * ground; var late := cos((_ph - duty * 0.5) * TAU * 2.0 - 0.9)
		aim.basis = aim.basis.orthonormalized().slerp(Basis.from_euler(Vector3(tilt * 0.75, level * 0.35 + _twist * 0.55, E.z * 0.4)), 0.60 * _ease * (1.0 - rl) * smoothstep(0.4, 2.5, sp) * ground)
		gun.position += Vector3(sin(beat_ - 0.5) * 0.020, late * lerpf(0.010, -0.022, runs), absf(sin(beat_)) * 0.010) * free_; gun.rotation += Vector3(-late * lerpf(0.012, -0.035, runs), sin(beat_ - 0.7) * 0.030, sin(beat_ - 0.4) * 0.045) * free_
	var home := aim.basis.orthonormalized().inverse(); for i in 2: arms[i][0].position = home * Vector3((i * 2 - 1) * float(R.shoulder), 0, 0) # the joints belong to the chest, wherever the gun points
	var apart := mv.wide if duel else 1.0; var fore := _along(gun.transform, G.fore) if not both else gun.transform * Moves.on_handle(1, apart, gun_key); var grip: Vector3 = gun.transform * (G.grip if not both else Moves.on_handle(0, apart, gun_key)); var out := Vector3(-0.60, -1.0, 0.10); var elbow := Vector3(0.55, -1.0, 0.35)
	if calm > 0.0 and not both: var down := aim.basis.inverse(); elbow = elbow.lerp(down * (rest.elbow as Vector3), calm); out = out.lerp(down * (rest.out as Vector3), calm) # standing easy, the elbows hang
	if live and not both:
		fore = _carry(G, sin(beat_) * amp if _rush > 0.0 else s_, amp)
		if _butt > 0.0: # neither the hand on the grip nor the receiver goes into the chest, and the left shoulder comes forward to the forend
			var T := aim.transform; var off := _out(T * (gun.transform * (G.grip as Vector3)), 0.050); var at := _out(T * (gun.transform * Vector3(0.0, -0.045, _butt * 0.62)), 0.024); if at.length_squared() > off.length_squared(): off = at
			if off != Vector3.ZERO: off = home * off.limit_length(0.05); gun.position += off; fore += off
			arms[0][0].position += home * Vector3(0.020, 0.0, -0.045) * (1.0 - maxf(_rush, maxf(_slid, side)))
		if _rush > 0.0 and holding in SMALL: out = out.lerp(Vector3(-0.35, -0.7, 0.9), _rush); elbow = elbow.lerp(Vector3(0.35, -0.7, 0.9), _rush)
		if _toss > 0.0: out = out.lerp(Vector3(-1.0, -0.2, 0.3), smoothstep(0.0, 0.3, _toss))
		# the left hand on whatever the body leans on: the ground in a slide, a wall on that side, the edge it pulls itself up by
		var free := (1.0 - smoothstep(0.0, 0.15, _busy)) * (1.0 - smoothstep(0.0, 0.2, _toss)); var where := Vector3(-0.58, 0.06 + _gnd[0], 0.28); var how := _slid * (1.0 - side); var bent := Vector3(-0.7, 0.1, 1.0)
		if _wl < 0.0 or (off_ > 0.0 and leap_side < 0.0): how = maxf(-_wl, off_); where = Vector3(-0.50 - 0.5 * (1.0 - leapt / LEAP if _wl >= 0.0 else 0.0), 1.42, -0.16 + 0.05 * sin(_ph * TAU)); bent = Vector3(-0.4, -1.0, 0.4)
		if _hl > how: how = _hl; where = Vector3(-0.24, 1.72, -0.46); bent = Vector3(-1.0, -0.5, 0.0)
		how = smoothstep(0.0, 1.0, how) * free
		if how > 0.0 and armless < 1: fore = fore.lerp((hips.transform * torso.transform * aim.transform).affine_inverse() * where, how); out = out.lerp((M * aim.basis.orthonormalized()).inverse() * bent, how)
	if crawl > 0.0: # looks ahead, one hand for the gun, the other claws at the ground
		var look := M.transposed() * Basis(Vector3.RIGHT, clampf(pitch, -1.0, 1.1)); head.basis = head.basis.orthonormalized().slerp(look, crawl); aim.basis = aim.basis.orthonormalized().slerp(M.transposed() * Basis(Vector3.RIGHT, pitch), crawl)
		if not both: gun.position = gun.position.lerp(Vector3(0.15, -0.03, -0.50), crawl)
		var k := smoothstep(0.42, 1.0, beat); var claw := Vector3(-0.33, 0.045 + _gnd[0] + (sin(beat / 0.42 * PI) * 0.13 if beat < 0.42 else 0.0) * _drag, lerpf(lerpf(-0.14, -0.70, smoothstep(0.0, 0.42, beat)), -0.14, k) if _drag > 0.05 else -0.45)
		if crawl < 1.0: claw.z = lerpf(-0.75, claw.z, smoothstep(0.7, 1.0, crawl)) # hands out to break the fall
		var at := (hips.transform * torso.transform * aim.transform).affine_inverse() * claw; fore = (gun.transform * G.fore).lerp(at, smoothstep(0.1, 0.65, crawl)); out = out.lerp(Vector3(-1.0, 0.35, 0.3), crawl)
		for i in 2: arms[i][0].position = aim.basis.orthonormalized().inverse() * Vector3((i * 2 - 1) * float(R.shoulder), 0, 0)
	if both:
		var on: Array[Vector3] = [Moves.on_handle(1, apart, gun_key), Moves.on_handle(0, apart, gun_key)]; var off := smoothstep(0.0, 1.0, mv.free) if duel else 0.0; var there := Vector3(-0.44, -0.16 + 0.05 * sin(_t * 9.0), 0.02)
		_within(on, off)
		if armless < 2: _clasp(1, on[1], _lazy(1, gun.transform * on[1]), dt)
		if armless < 1: _clasp(0, on[0], _lazy(0, (gun.transform * on[0]).lerp(there, off)), dt, off, there)
	else: _reach(1, grip, elbow); _reach(0, fore, out)
	for i in armless: _reach(i, _dangle(i, s_), Vector3(i * 2.0 - 1.0, -0.6, 0.8))
	for i in pads.size(): pads[i].basis = lie((aim.basis * arms[i][0].basis * Vector3.DOWN).normalized(), lerpf(0.45, 0.10, calm)) # at ease the plates sit level
	if stem: head.basis = stem.basis.orthonormalized().transposed() * head.basis.orthonormalized()
	if ball > 0.0: _over(mv.roll, ball)
	if live and (duel or _been.size()): _streak(dt, duel)

## The air behind the head of the weapon, for as long as a blow is coming round.
func _streak(dt: float, duel: bool) -> void:
	for q: Array in _been: q[2] += dt
	while _been.size() and _been[0][2] > 0.13: _been.pop_front()
	var on := duel and fight.striking() and visible; if on: var up := float(Duel.row(fight.table(), fight.act).up); on = fight.t > up * 0.55 and fight.t < up + 0.14
	if on: var X := gun.global_transform; _been.append([X * Vector3(0, 0, -1.40), X * Vector3(0, 0, -0.45), 0.0] if holding == "sword" else [X * Vector3(0, 0, -1.02), X * Vector3(0, 0, -0.62), 0.0])
	if _been.size() < 3:
		if not on: _been.clear()
		if _wake: _wake.visible = false
		return
	if _wake == null: _wake = MeshInstance3D.new(); _wake.mesh = ImmediateMesh.new(); _wake.top_level = true; _wake.material_override = Fx.mat(4); _wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _wake.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _wake.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0); add_child(_wake)
	var n := _been.size(); var at: Vector3 = _been[n - 1][1]; _wake.visible = true; _wake.global_transform = Transform3D(Basis(), at); var k_ := 0.30 if fight.act in Duel.HEAVIES or fight.act in [Duel.RIPOSTE, Duel.SMASH] else (0.12 if fight.act == Duel.POKE else 0.20); _wake.set_instance_shader_parameter("tint", Color(1.0, 0.86, 0.62, k_) if holding != "sword" else Color(_glow_(), k_ * 1.9))
	var m: ImmediateMesh = _wake.mesh; m.clear_surfaces(); m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n - 1: # rounded off between one frame and the next
		var a: Array = _been[maxi(0, i - 1)]; var b: Array = _been[i]; var c: Array = _been[i + 1]; var d: Array = _been[mini(n - 1, i + 2)]
		for k in (4 if i == n - 2 else 3):
			var u := k / 3.0; var age := 1.0 - lerpf(b[2], c[2], u) / 0.13
			for j in 2: m.surface_set_uv(Vector2(age, 1.0 - j)); m.surface_add_vertex((b[j] as Vector3).cubic_interpolate(c[j], a[j], d[j], u) - at)
	m.surface_end()

func _glow_() -> Color: return Models.blade(gun_key, dye).mid if Defs.BLADES.get(dye, {}).has("mid") else (Color(0.62, 0.30, 1.0) if gun_key == "xeno_sword" else Color(1.0, 0.32, 0.16))

## Rolls over the ground: turns about its own middle, and whatever is lowest at the moment touches the floor.
var _balled := false
func _over(turn: Basis, k: float) -> void:
	_balled = true
	var T := hips.transform; var C := T * torso.transform; var nape := C * (stem.transform if stem else Transform3D()); var pts: Array[Vector3] = [T.origin, C * aim.position, nape * head.position, nape * head.transform * Vector3(0, 0.16, 0)]
	for i in 2:
		var a: Transform3D = T * legs[i][0].transform; pts.append(a * legs[i][1].position); a = a * legs[i][1].transform
		if hocks: a = a * hocks[i].transform
		pts.append(a * legs[i][2].position)
	var c := Vector3.ZERO; for p in pts: c += p / pts.size()
	var low := 9.0; for p in pts: low = minf(low, (turn * (p - c)).y)
	transform = Transform3D().interpolate_with(Transform3D(turn, Vector3(c.x, 0.12 - low, c.z) - turn * c), k)

## Flat out: chest propped on the arms, hips dragging, rocking with every pull.
func _belly(sp: float, dt: float) -> void:
	_drag = move_toward(_drag, clampf(sp / 0.7, 0.0, 1.0), dt * 4.0); var rock := sin(beat * TAU) * _drag; var slope := clampf(atan2(_gnd[0] - _gnd[1], 0.85), -0.5, 0.5)
	hips.position = hips.position.lerp(Vector3(rock * 0.035, 0.165 + _gnd[1] + absf(rock) * 0.015, 0.36), crawl)
	hips.rotation = hips.rotation.lerp(Vector3(-1.12 + slope + sin(_t * 2.1) * 0.012, rock * 0.10, rock * 0.12), crawl)
	torso.rotation = torso.rotation.lerp(Vector3(-0.02 + cos(beat * TAU) * 0.05 * _drag, rock * -0.16, rock * -0.10), crawl)
