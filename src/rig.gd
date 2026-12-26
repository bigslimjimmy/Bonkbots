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
	_hold = {"missile": Vector3(0.27, 0.16, -0.22), "mallet": Vector3(0.05, -0.2, -0.45), "minigun": Vector3(0.18, -0.26, -0.40), "pistol": Vector3(0.05, 0.02, -0.52), "magnum": Vector3(0.05, 0.02, -0.52), "machpistol": Vector3(0.05, 0.02, -0.50), "sniper": Vector3(0.12, 0.02, -0.36)}.get(id, Vector3(0.13, 0.01, -0.36)); gun.position = _hold # stock in the shoulder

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

## vel is in the robot's own space.
func animate(dt: float, vel: Vector3, floor_: bool, pitch: float, sliding: bool, wall: float) -> void:
	var sp := Vector2(vel.x, vel.z).length()
	_air = move_toward(_air, 0.0 if floor_ else 1.0, dt * 7.0)
	_ph = fmod(_ph + dt * (2.2 + sp * 1.3) * (1.0 if sp > 0.4 else 0.0), TAU); _t += dt
	var amp := clampf(sp / 7.0, 0.0, 1.0) * (1.0 - _air)
	var fwd := -vel.z / maxf(sp, 0.1); var side := vel.x / maxf(sp, 0.1)
	_lean = _lean.lerp(Vector2(clampf(-vel.z * 0.028, -0.3, 0.3), clampf(-vel.x * 0.025, -0.25, 0.25)), minf(1.0, dt * 8.0))
	var still := (1.0 - clampf(sp / 3.0, 0.0, 1.0)) * (1.0 - _air) * (0.0 if sliding else 1.0); var stance := still * (1.0 - calm) # planted, knees bent, weight over the front foot
	var breath := sin(_t * 1.7) * 0.006 * still
	hips.position.y = R.hips - stance * 0.115 - amp * 0.085 + absf(sin(_ph)) * amp * 0.07 - (0.42 if sliding else 0.0) + breath
	hips.rotation = Vector3(-_lean.x * 0.6 + (0.5 if sliding else 0.0), stance * -0.18, _lean.y + wall * 0.35 + calm * still * 0.035)
	var hunch := 0.0 if sliding else (0.20 * stance + 0.17 * amp + 0.10 * _air) * (0.0 if holding == "mallet" else 1.0)
	torso.rotation = Vector3(-hunch, sin(_ph) * 0.1 * amp + stance * 0.18, -calm * still * 0.05)
	for i in 2:
		var s := sin(_ph + i * PI); var c := cos(_ph + i * PI)
		var ux := (s * 0.85 * fwd + 0.20) * amp + _air * (0.75 if i else 0.2)
		var kn := (maxf(0.0, c) * 1.15 + 0.32) * amp + _air * (1.05 if i else 0.6)
		if sliding: ux = 1.35 if i else 0.9; kn = 0.2 if i else 1.1
		var spread := (0.13 if i else -0.13) * stance + (0.05 if i else -0.05) * calm * still
		ux += stance * (-0.10 if i else 0.72); kn += stance * (0.62 if i else 0.72); if i == 0: ux += calm * still * 0.10; kn += calm * still * 0.16
		legs[i][0].rotation = Vector3(ux + _lean.x * 0.6, 0, s * 0.45 * side * amp - _lean.y + spread); legs[i][1].rotation.x = -kn
		var lift := clampf(kn - 0.75, 0.0, 1.0) * amp + _air * 0.6; legs[i][2].rotation = Vector3(clampf((kn - ux - _lean.x * 0.6 - hips.rotation.x) * (1.0 - lift * 0.7) - lift * 0.35, -0.7, 0.9), 0, -(s * 0.45 * side * amp - _lean.y + spread) * 0.8) # soles stay flat on the ground
	var tilt := pitch - hips.rotation.x + hunch
	head.rotation = Vector3(clampf(tilt, -0.9, 0.9), 0.0, 0.0 if holding in ["mallet", "missile", "minigun"] else -0.10 * (1.0 - calm)); var H: Dictionary = Models.GUNS.get(holding, Models.GUNS.rifle)
	if holding == "mallet":
		aim.rotation = Vector3(tilt * 0.6, 0, 0); var a := lerpf(0.5, 1.9, maxf(0.0, swing)) + minf(0.0, swing) * 1.1
		gun.rotation = Vector3(a, 0, 0)
	else:
		aim.rotation = Vector3(tilt - calm * 0.55, calm * 0.42, 0); gun.rotation = Vector3(0, 0, -0.12 * calm); gun.position = _hold + Vector3(-0.03, -0.05, 0.15) * calm
	_reach(1, gun.transform * H.grip, Vector3(0.55, -1.0, 0.35)); _reach(0, gun.transform * H.fore, Vector3(-0.60, -1.0, 0.10))
