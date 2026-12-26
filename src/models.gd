class_name Models
## Robots and weapons. The meshes are modelled in dev/forge_bots.gd and dev/forge_guns.gd after the M-09 sheets and baked
## into models/; here they are only looked up and painted.

const HEADS := ["recon", "cyclops", "helmet", "mask", "riot", "sensor", "louver", "tinker", "visor", "mirror", "garden", "xeno"]
const HEAD_FOR := {"scout": "recon", "loader": "cyclops", "infantry": "helmet", "synth": "mask", "enforcer": "riot", "xeno": "xeno"}
## One skeleton, six people. Metres. Everybody is between 1.5 and 2.0 tall. The rig, the hitboxes and dev/forge_bots.gd all
## read this table. hips: height of the hip joints standing straight. hipw: hip joint to the middle. neck: neck joint above
## the torso's origin, which sits 4 cm above the hips. aim: shoulder line above the torso's origin. shoulder: shoulder joint
## to the middle. chin and belt: where the head and the core begin, for hits. core: how wide the core is.
## The Xeno stoops and stands on its toes, so it has more: meta, the long bone between hock and toes; sole, how high the toe joint
## sits; back, how far the hips are behind the middle; aimz and neckz, how far shoulders and neck joint are ahead of the torso's
## origin; nape [height, z], the foot of the neck; heart, where the core burns; stoop, how much of everyone's hunch it adds; bow, how far it leans all the time.
## finish: 0 satin machine paint, 1 flat military paint, 2 polished shell.
const RIG := {
	"scout": {height = 1.74, hips = 0.935, thigh = 0.425, shin = 0.425, hipw = 0.120, neck = 0.490, aim = 0.435, shoulder = 0.205, armu = 0.275, arml = 0.340, chin = 1.40, belt = 0.95, core = 0.20, finish = 0.0},
	"loader": {height = 1.94, hips = 1.020, thigh = 0.455, shin = 0.470, hipw = 0.155, neck = 0.605, aim = 0.490, shoulder = 0.268, armu = 0.300, arml = 0.375, chin = 1.58, belt = 1.05, core = 0.27, finish = 0.0},
	"infantry": {height = 1.84, hips = 0.970, thigh = 0.440, shin = 0.435, hipw = 0.135, neck = 0.555, aim = 0.440, shoulder = 0.225, armu = 0.285, arml = 0.355, chin = 1.48, belt = 0.98, core = 0.235, finish = 1.0},
	"synth": {height = 1.78, hips = 0.945, thigh = 0.430, shin = 0.435, hipw = 0.112, neck = 0.520, aim = 0.415, shoulder = 0.195, armu = 0.275, arml = 0.340, chin = 1.43, belt = 0.96, core = 0.19, finish = 2.0},
	"enforcer": {height = 1.98, hips = 1.035, thigh = 0.460, shin = 0.475, hipw = 0.165, neck = 0.630, aim = 0.500, shoulder = 0.285, armu = 0.305, arml = 0.385, chin = 1.62, belt = 1.07, core = 0.29, finish = 0.4},
	"xeno": {height = 1.99, hips = 1.010, thigh = 0.400, shin = 0.425, meta = 0.365, sole = 0.075, hipw = 0.135, neck = 0.665, neckz = -0.400, nape = [0.400, -0.130], aim = 0.300, aimz = -0.130, back = 0.300, stoop = 0.45, bow = 0.20, heart = Vector3(0, 0.300, -0.235), shoulder = 0.190, armu = 0.285, arml = 0.350, chin = 1.61, belt = 1.00, core = 0.22, finish = 2.0},
}
## Every head is this tall above the neck joint, aerials apart, so any head on any body stands exactly `height`.
const CROWN := 0.275
static func rig(body: String) -> Dictionary: return RIG.get(body, RIG.infantry)
const LIMBS := ["armu", "arml", "legu", "legl", "foot"]
## Where the hands go, how high the eye looks through the sight, where the barrel ends and how high it sits.
## glass: where the reflex sight's window is, and its half size. sling: butt and forend rings.
const GUNS := {
	"rifle": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.020, -0.255), sight = 0.1125, muz = -0.61, bore = 0.030, glass = [0.1125, -0.010, 0.0190, 0.0190], sling = [0.33, -0.38]},
	"shotgun": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.075, -0.270), sight = 0.1060, muz = -0.47, bore = 0.030, sling = [0.33, -0.32]},
	"sniper": {grip = Vector3(0, -0.060, 0.105), fore = Vector3(0, -0.018, -0.300), sight = 0.1160, muz = -1.06, bore = 0.030, sling = [0.37, -0.40]},
	"lmg": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.046, -0.290), sight = 0.1110, muz = -0.65, bore = 0.030, glass = [0.1080, -0.008, 0.0180, 0.0165], sling = [0.36, -0.40]},
	"smg": {grip = Vector3(0, -0.060, 0.070), fore = Vector3(0, -0.016, -0.210), sight = 0.0990, muz = -0.38, bore = 0.026, glass = [0.0975, -0.018, 0.0180, 0.0150]},
	"pistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0.0, -0.075, 0.055), sight = 0.0500, muz = -0.135, bore = 0.030},
	"magnum": {grip = Vector3(0, -0.055, 0.064), fore = Vector3(0.0, -0.080, 0.066), sight = 0.0640, muz = -0.355, bore = 0.033},
	"machpistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0, -0.040, -0.088), sight = 0.0500, muz = -0.19, bore = 0.030},
	"missile": {grip = Vector3(0, -0.070, 0.085), fore = Vector3(0, -0.075, -0.275), sight = 0.16, muz = -0.62, bore = 0.050},
	"minigun": {grip = Vector3(0, -0.075, 0.125), fore = Vector3(0, 0.150, -0.02), sight = 0.12, muz = -0.69, bore = 0.0},
	"coil": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.050, -0.240), sight = 0.1275, muz = -0.648, bore = 0.030, glass = [0.1275, -0.020, 0.0188, 0.0188]},
	"pulse": {grip = Vector3(0, -0.058, 0.090), fore = Vector3(0, -0.056, -0.240), sight = 0.1400, muz = -0.430, bore = 0.030, glass = [0.1400, -0.013, 0.0165, 0.0120]},
	"thermal": {grip = Vector3(0, -0.050, 0.094), fore = Vector3(0, -0.052, -0.165), sight = 0.1250, muz = -0.500, bore = 0.030, glass = [0.1250, 0.0, 0.0260, 0.0180]},
	"chrono": {grip = Vector3(0, -0.060, 0.075), fore = Vector3(0, -0.060, -0.200), sight = 0.1440, muz = -0.427, bore = 0.062, glass = [0.1440, -0.020, 0.0180, 0.0150]},
	"gravity": {grip = Vector3(0, -0.062, 0.093), fore = Vector3(0, -0.110, -0.005), sight = 0.1225, muz = -0.270, bore = 0.030},
	"mallet": {grip = Vector3(0, 0.0, 0.10), fore = Vector3(0, 0.0, -0.17), sight = 0.1, muz = -0.9, bore = 0.0},
}

static var _got := {}
static func mesh(id: String) -> ArrayMesh:
	if not _got.has(id): _got[id] = load("res://models/%s.res" % id) if ResourceLoader.exists("res://models/%s.res" % id) else null
	return _got[id]
## File names: SK_Bot_<Archetype>_<part>, SK_Bot_Head_<Head>, SM_Weapon_<Type>. 1 unit is 1 metre, forward is -Z.
static func part(body: String, what: String) -> ArrayMesh: return mesh("SK_Bot_%s_%s" % [body.capitalize(), what])
static func gun(id: String) -> ArrayMesh: return mesh("SM_Weapon_" + id.capitalize())
## Everything a robot of this look is made of, by part name. Limbs are [left, right].
static func robot(look: Dictionary) -> Dictionary:
	var body: String = look.body; var h: String = look.get("head", ""); if not h in HEADS: h = HEAD_FOR.get(body, "sensor")
	var out := {torso = part(body, "torso"), head = part("head", h.capitalize()), glass = part("head", h.capitalize() + "_glass")}
	if RIG.get(body, {}).has("meta"): out.neck = part(body, "neck"); out.meta = [part(body, "meta_l"), part(body, "meta_r")]
	for l: String in LIMBS: out[l] = [part(body, l + "_l"), part(body, l + "_r")]
	return out

## Paint for one mesh: two coats and the colour of its lights.
static func dress(m: MeshInstance3D, a: Variant, b: Variant, g: Variant, view := false) -> void:
	m.material_override = Parts.material("mechview" if view else "mech")
	m.set_instance_shader_parameter("paint_a", Color(a)); m.set_instance_shader_parameter("paint_b", Color(b)); m.set_instance_shader_parameter("glow_c", Color(g)); m.set_instance_shader_parameter("team_c", Color(g))
static func skin(m: MeshInstance3D, s: Dictionary, view := false) -> void: dress(m, s.a, s.b, s.g, view)
static func copy_paint(from: MeshInstance3D, to: MeshInstance3D) -> void: for k: String in ["paint_a", "paint_b", "glow_c", "team_c", "mud", "finish", "state"]: to.set_instance_shader_parameter(k, from.get_instance_shader_parameter(k))

# ---------------------------------------------------------------- shapes shared with the buildings

## Straight bar from a to c, w wide sideways and t thick.
static func bar(b: Parts.Builder, a: Vector3, c: Vector3, w: float, t: float, col: Color, m := Parts.METAL, w2 := -1.0, t2 := -1.0) -> void:
	var y := (c - a).normalized(); var x := Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.FORWARD
	x = (x - y * x.dot(y)).normalized(); var was := b.soft; b.soft = false; if w2 < 0.0: w2 = w
	if t2 < 0.0: t2 = t
	b.loft([[0.0, w / 2, t / 2, minf(w, t) * 0.16], [a.distance_to(c), w2 / 2, t2 / 2, minf(w2, t2) * 0.16]], col, m, Transform3D(Basis(x, y, x.cross(y)), a)); b.soft = was

static func ball(b: Parts.Builder, at: Vector3, r: float, col: Color, m := Parts.METAL, segs := 14, sq := 1.0) -> void:
	var rows := []
	for q in 8: var a := (q / 7.0 - 0.5) * PI * 0.985; var row := PackedVector3Array(); for i in segs: var c := i * TAU / segs; row.append(Vector3(cos(c) * cos(a) * r, sin(a) * r * sq, sin(c) * cos(a) * r)); if i == segs - 1: rows.append(row)
	b.skin(rows, col, m, Transform3D(Basis(), at))
