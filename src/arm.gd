class_name Arm extends Skeleton3D
## One of the pilot's own forearms: a jointed hand on a wrist, drawn as a single mesh. dev/forge_view.gd models it and works out
## how the fingers lie on every weapon (src/holds.gd); here it is only posed.
## The hand's frame: the origin is the wrist, fingers toward -y, the back of the hand is +x on the right hand and -x on the left,
## the forefinger's side is -z. Bones: 0 forearm, 1 palm, 2 to 13 four fingers of three, 14 to 16 the thumb.

const KNUCKLE := [Vector3(0.0040, -0.0940, -0.0362), Vector3(0.0050, -0.0985, -0.0120), Vector3(0.0045, -0.0960, 0.0122), Vector3(0.0030, -0.0885, 0.0355)]
const BONE := [[0.046, 0.030, 0.025], [0.050, 0.033, 0.026], [0.047, 0.031, 0.025], [0.037, 0.025, 0.022]]
const THICK := [0.0112, 0.0102, 0.0092]
const THUMB := Vector3(-0.0090, -0.0300, -0.0330)
const THUMB_BONE := [0.040, 0.034, 0.028]
const THUMB_THICK := [0.0132, 0.0116, 0.0104]
const FORE := 0.285 # wrist to elbow
const UPPER := 0.300

## A pose: f = 16 angles, four a finger: splay, then how far each joint is bent. t = the thumb's root, tb = its two joints.
static func pose(f: Array, t: Quaternion, tb: Vector2) -> Dictionary: return {f = PackedFloat32Array(f), t = t, tb = tb}
static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var f := PackedFloat32Array(); f.resize(16)
	for i in 16: f[i] = lerpf(a.f[i], b.f[i], k)
	return {f = f, t = (a.t as Quaternion).slerp(b.t, k), tb = (a.tb as Vector2).lerp(b.tb, k)}
## The thumb's root turned so that it points along `d` with its nail toward `back`.
static func thumb_dir(d: Vector3, back: Vector3) -> Quaternion:
	var y := -d.normalized(); var x := (back - y * back.dot(y)).normalized(); return Basis(x, y, x.cross(y)).get_rotation_quaternion()
static func open_hand() -> Dictionary: return pose([-0.10, 0.20, 0.28, 0.20, -0.02, 0.18, 0.26, 0.20, 0.05, 0.22, 0.30, 0.22, 0.13, 0.28, 0.34, 0.25], thumb_dir(Vector3(-0.35, -0.55, -0.70), Vector3(0.3, 0.4, -0.5)), Vector2(0.15, 0.20))
static func fist() -> Dictionary: return pose([0, 1.35, 1.65, 0.9, 0, 1.35, 1.65, 0.9, 0, 1.35, 1.65, 0.9, 0, 1.35, 1.65, 0.9], thumb_dir(Vector3(-0.75, -0.50, -0.30), Vector3(-0.2, 0.7, -0.6)), Vector2(0.65, 0.7))

## Every moving bone relative to the one before it, fingers first, as on the right hand.
static func joints(p: Dictionary) -> Array[Transform3D]:
	var o: Array[Transform3D] = []; var f: PackedFloat32Array = p.f
	for i in 4:
		o.append(Transform3D(Basis(Vector3.RIGHT, f[i * 4]) * Basis(Vector3.BACK, -f[i * 4 + 1]), KNUCKLE[i]))
		o.append(Transform3D(Basis(Vector3.BACK, -f[i * 4 + 2]), Vector3(0, -BONE[i][0], 0)))
		o.append(Transform3D(Basis(Vector3.BACK, -f[i * 4 + 3]), Vector3(0, -BONE[i][1], 0)))
	o.append(Transform3D(Basis(p.t as Quaternion), THUMB))
	o.append(Transform3D(Basis(Vector3.BACK, -p.tb.x), Vector3(0, -THUMB_BONE[0], 0)))
	o.append(Transform3D(Basis(Vector3.BACK, -p.tb.y), Vector3(0, -THUMB_BONE[1], 0)))
	return o
## The same thing on the other hand.
static func flip(t: Transform3D) -> Transform3D:
	var b := t.basis; return Transform3D(Basis(Vector3(b.x.x, -b.x.y, -b.x.z), Vector3(-b.y.x, b.y.y, b.y.z), Vector3(-b.z.x, b.z.y, b.z.z)), Vector3(-t.origin.x, t.origin.y, t.origin.z))

var left := false
var mesh := MeshInstance3D.new()
var upper := MeshInstance3D.new() # only hand to hand: raised arms would show where the forearm ends
var now := {}
var want := {}

func _init(is_left: bool) -> void:
	left = is_left; now = fist(); want = now
	var sk := Skin.new()
	for i in 17: add_bone(str(i)); sk.add_bind(i, Transform3D.IDENTITY)
	for i in range(2, 17): set_bone_parent(i, 1 if (i - 2) % 3 == 0 else i - 1)
	add_child(mesh); mesh.skin = sk; mesh.skeleton = NodePath(".."); mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mesh.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)); mesh.lod_bias = 8.0
	add_child(upper); upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; upper.visible = false

func wear(look: Dictionary) -> void:
	var R := Models.frame(look); mesh.mesh = Models.part(R.kind, look.get("arms", "base"), "view_" + ("l" if left else "r")); if mesh.mesh == null: mesh.mesh = Models.part("anthro", "base", "view_" + ("l" if left else "r"))
	Models.dress(mesh, look.a[2], look.b[2], look.glow, true); mesh.set_instance_shader_parameter("finish", R.finish[2])
	upper.mesh = Models.part(R.kind, look.get("arms", "base"), "armu_" + ("l" if left else "r")); if upper.mesh == null: upper.mesh = Models.part("anthro", "base", "armu_" + ("l" if left else "r"))
	Models.dress(upper, look.a[2], look.b[2], look.glow, true); upper.set_instance_shader_parameter("finish", R.finish[2])

## Which way the forearm goes from the wrist, for a wrist at w.
static func fore_dir(w: Vector3, shoulder: Vector3, pole: Vector3) -> Vector3:
	var to := shoulder - w; var d := clampf(to.length(), 0.06, FORE + UPPER - 0.004); to = to.normalized(); var a := (FORE * FORE + d * d - UPPER * UPPER) / (2.0 * d); return (to * a + (pole - to * pole.dot(to)).normalized() * sqrt(maxf(0.0, FORE * FORE - a * a))).normalized()
## Puts the wrist at `hand`, both in this node's space, with the elbow hanging between it and the shoulder. stiff: no wrist bends further
## than this; the elbow gives way instead. whole: with the upper arm, which hangs on the elbow and points at the shoulder.
func place(hand: Transform3D, shoulder: Vector3, pole: Vector3, dt: float, quick := 18.0, stiff := PI, whole := false) -> void:
	now = blend(now, want, 1.0 - exp(-dt * quick)) if dt > 0.0 else want
	var w := hand.origin; var y := fore_dir(w, shoulder, pole); var by := hand.basis.y.normalized(); var off := by.angle_to(y); if off > stiff: y = by.slerp(y, stiff / off)
	var x := hand.basis.x - y * hand.basis.x.dot(y); x = (x if x.length() > 0.05 else hand.basis.z.cross(y)).normalized()
	upper.visible = whole
	if whole:
		var e := w + y * FORE; var u := (shoulder - e).normalized(); var r := Vector3.RIGHT - u * u.x; if r.length() < 0.1: r = u.cross(Vector3.BACK)
		r = r.normalized(); upper.transform = Transform3D(Basis(r, u, r.cross(u)), e + u * UPPER)
	set_bone_pose(0, Transform3D(Basis(x, y, x.cross(y)), w)); set_bone_pose(1, hand); var j := joints(now)
	for i in 15: set_bone_pose(i + 2, flip(j[i]) if left else j[i])
