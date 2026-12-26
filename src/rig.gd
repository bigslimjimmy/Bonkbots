class_name RobotRig extends Node3D
## The visible robot: jointed limbs, procedural run cycle, and whatever it is holding.

var meshes: Array = []
var style := "infantry"
var R := Models.rig("infantry") # this body's proportions
var hips: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var aim: Node3D
var gun: MeshInstance3D
var sling: MeshInstance3D
var arms: Array = []   # [upper, lower]
var legs: Array = []   # [thigh, shin, foot]
var swing := 0.0       # mallet pose: 1 wound up, -1 struck
var holding := "rifle"
var _hold := Vector3.ZERO
var _ph := 0.0
var _half := 0
var tread := Callable()      # called with the speed whenever a foot comes down
var _t := randf() * 9.0
var _air := 0.0
var _lean := Vector2.ZERO

var _look := {}
func _part(parent: Node3D, mesh: Mesh, at: Vector3, mud := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; Models.dress(m, _look.a, _look.b, _look.glow)
	m.set_instance_shader_parameter("mud", mud); m.set_instance_shader_parameter("finish", R.finish); m.set_instance_shader_parameter("state", _state)
	parent.add_child(m); meshes.append(m); return m

func build(look: Dictionary) -> void:
	for c in get_children(): c.free()
	hips = Node3D.new(); aim = Node3D.new(); gun = MeshInstance3D.new(); arms = []; legs = []; meshes = []
	var p := Models.robot(look); _look = look; style = look.body; R = Models.rig(style); tint = Color(look.glow).lightened(0.2); _sh = 0.0
	add_child(hips); hips.position.y = R.hips
	torso = _part(hips, p.torso, Vector3(0, 0.04, 0))
	head = _part(torso, p.head, Vector3(0, R.neck, 0))
	if p.glass: var gl := MeshInstance3D.new(); gl.mesh = p.glass; gl.material_override = Fx.mat(1); gl.set_instance_shader_parameter("tint", Color(0.75, 0.95, 1.0, 0.34)); gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; head.add_child(gl)
	aim.position = Vector3(0, R.aim, 0); torso.add_child(aim)
	for i in 2:
		var s := i * 2 - 1; var u := _part(aim, p.armu[i], Vector3(s * float(R.shoulder), 0, 0)); arms.append([u, _part(u, p.arml[i], Vector3(0, -R.armu, 0))])
		var l := _part(hips, p.legu[i], Vector3(s * float(R.hipw), 0, 0)); var k := _part(l, p.legl[i], Vector3(0, -R.thigh, 0), R.hips - R.thigh); legs.append([l, k, _part(k, p.foot[i], Vector3(0, -R.shin, 0), R.hips - R.thigh - R.shin)])
	sling = MeshInstance3D.new(); sling.mesh = Models.gun("sling"); gun.add_child(sling); aim.add_child(gun)
	hold(holding)

func hold(id: String, skin := {}) -> void:
	holding = id
	gun.mesh = Models.gun(id); Models.skin(gun, skin if skin else Defs.SKINS.factory); Models.skin(sling, Defs.SKINS.factory); var sl: Array = Models.GUNS[id].get("sling", []); sling.visible = sl.size() > 0
	if sling.visible: sling.position = Vector3(-0.012, 0.0, sl[0]); sling.scale = Vector3(1, 0.8, sl[0] - sl[1])
	Energy.fit(gun, id, skin if skin else Defs.SKINS.factory, false, get_parent() as Robot)
	_hold = {"missile": Vector3(0.27, 0.16, -0.22), "mallet": Vector3(0.05, -0.2, -0.45), "minigun": Vector3(0.18, -0.26, -0.40), "pistol": Vector3(0.05, 0.02, -0.52), "magnum": Vector3(0.05, 0.02, -0.52), "machpistol": Vector3(0.05, 0.02, -0.50), "sniper": Vector3(0.12, 0.02, -0.36), "gravity": Vector3(0.07, 0.02, -0.44)}.get(id, Vector3(0.13, 0.01, -0.36)); gun.position = _hold # stock in the shoulder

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

## Bends one arm so its hand closes on a point given in the aim node's space.
func _reach(i: int, to: Vector3, elbow: Vector3) -> void:
	var U: float = R.armu; var L: float = R.arml
	var u: MeshInstance3D = arms[i][0]; var d := to - u.position; var len_ := clampf(d.length(), 0.12, U + L - 0.004); var n := d.normalized()
	var a := (U * U - L * L + len_ * len_) / (2.0 * len_); var h := sqrt(maxf(0.0, U * U - a * a)); var side := (elbow - n * elbow.dot(n)).normalized(); var e := n * a + side * h
	var y1 := -e.normalized(); var x1 := y1.cross(side.cross(n).cross(y1)).normalized(); if x1.length_squared() < 0.5: x1 = Vector3.RIGHT
	var B1 := Basis(x1, y1, x1.cross(y1)); var y2 := -(n * len_ - e).normalized(); var x2 := (x1 - y2 * x1.dot(y2)).normalized(); var B2 := Basis(x2, y2, x2.cross(y2))
	u.basis = B1; arms[i][1].basis = B1.inverse() * B2

var calm := 0.0   # 1 = standing easy with the gun lowered, as on the garage turntable

# ---------------------------------------------------------------- how it moves
# The robot that wears this rig sets these. The garage leaves them alone.
var live := false         # stands in an arena: feet find the ground and stay where they were put
var crawl := 0.0          # 0 upright, 1 flat on its belly
var lost := -1            # the leg that ends at the knee, -1 for none
var beat := 0.0           # crawling: how far into the current pull, 0 to 1

const NEAR := 35.0        # metres from the camera within which feet feel for the ground
const KNEE := Vector3(0, 0.12, -1)
var _sink := 0.0          # knees giving after a landing
var _sinkv := 0.0
var _fall := 0.0
var _landed := true
var _knock := Vector3.ZERO # staggering from a heavy hit
var _knockv := Vector3.ZERO
var _yaw := 0.0
var _slid := 0.0
var _drag := 0.0
var _drop := 0.0
var _close := false
var _closet := randf() * 0.3
var _feelt := 0.0
var _foot := 0
var _skip := 0.0
var _gnd := PackedFloat32Array([0, 0])     # ground under each foot, above or below the robot's own
var _gwant := PackedFloat32Array([0, 0])
var _nrm := PackedVector3Array([Vector3.UP, Vector3.UP])
var _nwant := PackedVector3Array([Vector3.UP, Vector3.UP])
var _plant := PackedVector3Array([Vector3.ZERO, Vector3.ZERO]) # where each foot stands, in the world
var _from := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _face := PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD])
var _stept := PackedFloat32Array([-1, -1])

## A lost leg ends at the knee; -1 gives it back.
func sever(side: int) -> void:
	lost = side; for i in 2: legs[i][1].visible = i != side

## Pushed by a hit: along `dir`, in the world. 1 is a hard one.
func jolt(dir: Vector3, k: float) -> void:
	if dir.is_finite(): _knockv += (global_basis.inverse() * dir).limit_length(1.0) * clampf(k, 0.0, 1.4) * 4.2

## Where a leg ends: the ankle, or the knee it stops at.
func stump(i: int) -> Vector3: return legs[i][1].global_position

## Bends one leg so its ankle reaches `to` with the knee toward `pole` and the sole lying as `sole` says. All in the rig's own space.
func _leg(i: int, to: Vector3, pole: Vector3, sole: Basis) -> void:
	var T: float = R.thigh; var S: float = R.shin; var inv := hips.basis.transposed()
	var d: Vector3 = inv * (to - hips.position) - legs[i][0].position; var l := clampf(d.length(), absf(T - S) + 0.12, T + S - 0.003); var n := d.normalized(); pole = inv * pole
	var a := (T * T - S * S + l * l) / (2.0 * l); var side := (pole - n * pole.dot(n)).normalized(); var e := n * a + side * sqrt(maxf(0.0, T * T - a * a))
	var y1 := -e / T; var z1 := -(side - y1 * side.dot(y1)).normalized(); var B1 := Basis(y1.cross(z1), y1, z1)
	var y2 := -(n * l - e).normalized(); var x2 := (B1.x - y2 * B1.x.dot(y2)).normalized(); var B2 := Basis(x2, y2, x2.cross(y2))
	legs[i][0].basis = B1; legs[i][1].basis = B1.transposed() * B2; legs[i][2].basis = B2.transposed() * inv * sole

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
func animate(dt: float, vel: Vector3, floor_: bool, pitch: float, sliding: bool, wall: float) -> void:
	if live: # far away, every second frame will do
		_closet -= dt; _skip += dt
		if _closet <= 0.0: _closet = 0.3; var c := get_viewport().get_camera_3d(); _close = c != null and c.global_position.distance_squared_to(global_position) < NEAR * NEAR
		if not _close and _skip < 0.024: return
		dt = _skip; _skip = 0.0
	dt = minf(dt, 0.05); _t += dt; var sp := Vector2(vel.x, vel.z).length(); var size := float(R.hips) / 0.96; var A: float = R.hips - R.thigh - R.shin
	_air = move_toward(_air, 0.0 if floor_ or wall != 0.0 else 1.0, dt * 7.0); _slid = move_toward(_slid, 1.0 if sliding else 0.0, dt * 9.0)
	# springs: knees after a landing, the whole body after a hit
	if floor_ and not _landed: _sinkv += clampf(-_fall * 0.8, 0.0, 9.0)
	_landed = floor_; if not floor_: _fall = vel.y
	_sinkv += (-_sink * 190.0 - _sinkv * 20.0) * dt; _sink = clampf(_sink + _sinkv * dt, -0.05, 0.30)
	_knockv += (-_knock * 150.0 - _knockv * 13.0) * dt; _knock = (_knock + _knockv * dt).limit_length(0.5)
	# stride: while a foot is down it moves back exactly as fast as the robot goes forward
	var dx := vel.x / maxf(sp, 0.1); var dz := vel.z / maxf(sp, 0.1); var stride := clampf(0.9 + 0.5 * sp, 1.2, 5.2); if sp > 0.3: _ph = fposmod(_ph + dt * sp / stride, 1.0)
	var half := int(_ph * 2.0); if half != _half: _half = half; if tread.is_valid() and sp > 1.2 and _air < 0.3 and _slid < 0.3: tread.call(sp)
	var amp := clampf(sp / 7.0, 0.0, 1.0) * (1.0 - _air) * (1.0 - _slid); var go := smoothstep(0.35, 1.6, sp); var L := minf(stride * 0.62, lerpf(1.02, 0.66, absf(dx)) * size); var duty := L / stride
	_lean = _lean.lerp(Vector2(clampf(-vel.z * 0.028, -0.3, 0.3), clampf(-vel.x * 0.025, -0.25, 0.25)) * (1.0 - crawl), minf(1.0, dt * 8.0))
	_yaw = lerpf(_yaw, -atan2(dx, absf(dz) + 0.3) * (0.5 if dz < 0.3 else -0.5) * go * (1.0 - _air), minf(1.0, dt * 9.0))
	var still := (1.0 - clampf(sp / 3.0, 0.0, 1.0)) * (1.0 - _air) * (1.0 - _slid); var stance := still * (1.0 - calm) # planted, knees bent, weight over the front foot
	var breath := sin(_t * 1.7) * 0.006 * still; var bob := -cos((_ph - duty * 0.5) * TAU * 2.0) * 0.032 * amp
	_drop = lerpf(_drop, clampf(minf(_gnd[0], _gnd[1]), -0.34, 0.20) * (1.0 - _air) * (1.0 - _slid) * (1.0 - crawl), minf(1.0, dt * 16.0))
	hips.position = Vector3(_knock.x * 0.22, R.hips - stance * 0.115 * size - amp * 0.095 + bob - 0.42 * size * _slid - _sink * size + breath + _drop, _knock.z * 0.22)
	hips.rotation = Vector3(-_lean.x * 0.6 * (1.0 - _slid) + 0.5 * _slid + _knock.z * 0.5, stance * -0.18 + _yaw, _lean.y * (1.0 - _slid) + wall * 0.35 + calm * still * 0.035 - _knock.x * 0.5)
	var hunch := (0.20 * stance + 0.17 * amp + 0.10 * _air) * (0.0 if holding == "mallet" else 1.0) * (1.0 - _slid) + maxf(0.0, _sink) * 1.3; var swing_ := sin((_ph - duty * 0.5) * TAU + PI * 0.5) * amp
	torso.rotation = Vector3(-hunch + _knock.z * 0.9, swing_ * -0.12 + stance * 0.18 - _yaw * 0.85, -calm * still * 0.05 - _knock.x * 0.8)
	if crawl > 0.0: _belly(sp, dt)
	# legs
	var X := get_global_transform_interpolated() if live else Transform3D(); var H := hips.position; var q := clampf(vel.y / 9.0, -1.0, 1.0); var standing := live and go < 0.5 and _air < 0.3 and _slid < 0.3 and crawl <= 0.0
	for i in 2:
		var s := i * 2.0 - 1.0; var w: float = R.hipw
		# running
		var u := fposmod(_ph + i * 0.5, 1.0); var al: float; var lift := 0.0; var tip := 0.0; var onward := maxf(0.0, -dz)
		if u < duty: var k := u / duty; al = 0.43 - k; tip = -0.85 * smoothstep(0.55, 1.0, k) * onward; lift = -sin(tip) * 0.15
		else: var k := (u - duty) / (1.0 - duty); al = lerpf(-0.57, 0.43, k * k * (3.0 - 2.0 * k)); lift = sin(PI * pow(k, 0.72)) * lerpf(0.09, 0.40, smoothstep(1.5, 8.0, sp)) * lerpf(0.55, 1.0, onward) * size + 0.11 * (1.0 - smoothstep(0.0, 0.3, k)) * onward; tip = lerpf(-0.85, 0.22, smoothstep(0.1, 0.8, k)) * onward
		var a := Vector3(s * w * lerpf(1.12, 0.74, amp * absf(dz)) + dx * al * L, 0.0, dz * al * L + s * 0.07 * absf(dx)); var turn := _yaw * 0.8
		# standing
		var st := Vector3(s * (w + lerpf(0.105, 0.035, calm)), 0.0, lerpf(-0.27 if i == 0 else 0.30, -0.05 if i == 0 else 0.01, calm)) * size; var sturn := lerpf(0.05 if i == 0 else -0.50, -s * 0.14, calm)
		if standing:
			var hop := _stand(i, st, sturn, dt, X); var inv := X.affine_inverse(); st = inv * _plant[i]; st.y = 0.0; var f := inv.basis * _face[i]; sturn = atan2(-f.x, -f.z); lift = lerpf(hop, lift, go)
		elif live: _plant[i] = X * a; _face[i] = X.basis * Vector3(-sin(turn), 0, -cos(turn)); _stept[i] = -1.0
		else: lift *= go
		a = st.lerp(a, go); turn = lerp_angle(sturn, turn, go); tip *= go
		if live and _close and i == _foot:
			_feelt -= dt
			if _feelt <= 0.0: _feelt = 0.045; _foot = 1 - _foot; _feel(i, a if crawl < 0.5 else Vector3(-0.32, 0, -0.45) if i == 0 else Vector3(0, 0, 0.40))
		if not _close: _gwant[i] = 0.0; _nwant[i] = Vector3.UP
		var fast := 1.0 - exp(-dt * 22.0); _gnd[i] = lerpf(_gnd[i], _gwant[i], fast); _nrm[i] = _nrm[i].lerp(_nwant[i], fast)
		var top := _nrm[i].lerp(Vector3.UP, clampf(lift * 7.0 + _air + _slid, 0.0, 1.0)).normalized()
		a = Vector3(a.x, _gnd[i] + lift, a.z) + top * A; var pole := KNEE + Vector3(s * lerpf(0.16, 0.05, amp) - sin(turn) * 0.7, 0, 0)
		if _air > 0.0: # one knee up, the other trailing; reaching for the ground on the way down
			var f := Vector3(s * (w + 0.02), H.y - (0.83 + 0.02 * q if i == 0 else 0.735 - 0.08 * minf(q, 0.0)) * size, (0.10 + 0.14 * q if i == 0 else -0.18 - 0.10 * maxf(q, 0.0)) * size); a = a.lerp(f, _air); tip = lerpf(tip, -0.55 if i == 0 else -0.25, _air); turn *= 1.0 - _air
		if _slid > 0.0: a = a.lerp(Vector3(s * w, A + 0.02, (-0.34 if i == 0 else -0.82) * size), _slid); tip = lerpf(tip, 0.0 if i == 0 else 0.75, _slid); turn *= 1.0 - _slid
		if crawl > 0.0: # trailing behind; the good leg pushes
			var push := sin(beat * TAU) * 0.5 + 0.5; var good := i != lost; var f := Vector3(s * (w + (0.13 if good else 0.05)), 0.10 + _gnd[1], H.z + (lerpf(0.80, 0.56, push * _drag) if good else 0.84) * size); a = a.lerp(f, crawl); pole = pole.lerp(Vector3(s, 0.15, -0.25) if good else Vector3(s * 0.3, -1, 0), crawl)
		var z := Vector3(sin(turn), 0, cos(turn)); var x := top.cross(z).normalized(); _leg(i, a, pole, Basis(x, top, x.cross(top)) * Basis(Vector3.RIGHT, tip))
		if crawl > 0.0: legs[i][2].basis = legs[i][2].basis.orthonormalized().slerp(Basis(Vector3.RIGHT, -1.05), crawl)
	# head and arms
	var tilt := pitch - hips.rotation.x - torso.rotation.x; var G: Dictionary = Models.GUNS.get(holding, Models.GUNS.rifle)
	head.rotation = Vector3(clampf(tilt, -0.9, 0.9), 0.0, 0.0 if holding in ["mallet", "missile", "minigun"] else -0.10 * (1.0 - calm))
	if holding == "mallet":
		aim.rotation = Vector3(tilt * 0.6, 0, 0); var a := lerpf(0.5, 1.9, maxf(0.0, swing)) + minf(0.0, swing) * 1.1
		gun.rotation = Vector3(a, 0, 0)
	else:
		aim.rotation = Vector3(tilt - calm * 0.55, calm * 0.42 + _yaw * -0.15, 0); gun.rotation = Vector3(0, 0, -0.12 * calm); gun.position = _hold + Vector3(-0.03, -0.05, 0.15) * calm
	var fore: Vector3 = gun.transform * G.fore; var out := Vector3(-0.60, -1.0, 0.10)
	if crawl > 0.0: # looks ahead, one hand for the gun, the other claws at the ground
		var M := (hips.basis * torso.basis).orthonormalized(); var look := M.transposed() * Basis(Vector3.RIGHT, clampf(pitch, -1.0, 1.1)); head.basis = head.basis.orthonormalized().slerp(look, crawl); aim.basis = aim.basis.orthonormalized().slerp(M.transposed() * Basis(Vector3.RIGHT, pitch), crawl)
		if holding != "mallet": gun.position = gun.position.lerp(Vector3(0.15, -0.03, -0.50), crawl)
		var k := smoothstep(0.42, 1.0, beat); var claw := Vector3(-0.33, 0.045 + _gnd[0] + (sin(beat / 0.42 * PI) * 0.13 if beat < 0.42 else 0.0) * _drag, lerpf(lerpf(-0.14, -0.70, smoothstep(0.0, 0.42, beat)), -0.14, k) if _drag > 0.05 else -0.45)
		if crawl < 1.0: claw.z = lerpf(-0.75, claw.z, smoothstep(0.7, 1.0, crawl)) # hands out to break the fall
		var at := (hips.transform * torso.transform * aim.transform).affine_inverse() * claw; fore = (gun.transform * G.fore).lerp(at, smoothstep(0.1, 0.65, crawl)); out = out.lerp(Vector3(-1.0, 0.35, 0.3), crawl)
	_reach(1, gun.transform * G.grip, Vector3(0.55, -1.0, 0.35)); _reach(0, fore, out)

## Flat out: chest propped on the arms, hips dragging, rocking with every pull.
func _belly(sp: float, dt: float) -> void:
	_drag = move_toward(_drag, clampf(sp / 0.7, 0.0, 1.0), dt * 4.0); var rock := sin(beat * TAU) * _drag; var slope := clampf(atan2(_gnd[0] - _gnd[1], 0.85), -0.5, 0.5)
	hips.position = hips.position.lerp(Vector3(rock * 0.035, 0.165 + _gnd[1] + absf(rock) * 0.015, 0.36), crawl)
	hips.rotation = hips.rotation.lerp(Vector3(-1.12 + slope + sin(_t * 2.1) * 0.012, rock * 0.10, rock * 0.12), crawl)
	torso.rotation = torso.rotation.lerp(Vector3(-0.02 + cos(beat * TAU) * 0.05 * _drag, rock * -0.16, rock * -0.10), crawl)
