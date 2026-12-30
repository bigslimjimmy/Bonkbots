class_name Models
## Robots and weapons. The meshes are modelled by the dev/forge_*.gd scripts after the armory sheets and baked
## into models/; here they are only looked up and painted.

const KINDS := ["anthro", "xeno"]
const SETS := ["base", "scout", "stealth", "proto", "heavy"]
const SLOTS := ["head", "torso", "arms", "legs"]
## What a robot measures, part by part, in metres. Any four parts of one kind make a whole robot between 1.5 and 2.0 tall; frame() adds
## them up. The rig, the hitboxes and the dev/forge scripts all read this table. legs: hips, the height of the hip joints standing straight;
## hipw, hip joint to the middle; thigh and shin. torso: neck, the neck joint above the torso's origin, which sits 4 cm above the hips; aim,
## the shoulder line above that origin; shoulder, shoulder joint to the middle; core, how wide the core is. Wide arms or legs push the joint out.
## Xenobots stoop and stand on their toes, so they have more: meta, the long bone between hock and toes; sole, how high the toe joint sits;
## back, how far the hips are behind the middle; aimz and neckz, how far shoulders and neck joint are ahead of the torso's origin; nape
## [height, z], the foot of the neck; heart, where the core burns; stoop, how much of everyone's hunch it adds; bow, how far it leans all the time.
## lift, of a head: how far above the end of the neck it sits.
## finish: 0 satin machine paint, 1 flat military paint, 2 polished shell.
## How much bigger or smaller than the base set each set of the Anthrobots is built. The heavy one has bones of its own.
const SCALE := {"base": {torso = 1, arms = 1, legs = 1}, "scout": {torso = 0.95, arms = 0.95, legs = 0.965}, "stealth": {torso = 0.955, arms = 0.96, legs = 0.975}, "proto": {torso = 1.07, arms = 1.06, legs = 1.045}}
const FRAME := {
	"anthro": {
		torso = {
			"base": {pocket = Vector3(0.168, 0.0, -0.134), neck = 0.5450, aim = 0.4370, shoulder = 0.2420, hipw = 0.0, core = 0.235, jaw = 0.060, finish = 1.25},
			"scout": {pocket = Vector3(0.160, 0.0, -0.122), neck = 0.5178, aim = 0.4152, shoulder = 0.2242, hipw = 0.0, core = 0.205, jaw = 0.070, finish = 1.5},
			"stealth": {pocket = Vector3(0.160, 0.0, -0.122), neck = 0.5205, aim = 0.4173, shoulder = 0.2254, hipw = 0.0, core = 0.205, jaw = 0.070, finish = 1.7},
			"proto": {pocket = Vector3(0.180, 0.0, -0.192), neck = 0.5832, aim = 0.4676, shoulder = 0.2525, hipw = 0.0, core = 0.262, jaw = 0.070, finish = 1.45},
			"heavy": {pocket = Vector3(0.196, 0.0, -0.168), neck = 0.6220, aim = 0.4778, shoulder = 0.2613, hipw = 0.0, core = 0.264, jaw = 0.085, finish = 1.1}},
		arms = {
			"base": {armu = 0.2600, arml = 0.3550, shoulder = 0.2420, finish = 1.25},
			"scout": {armu = 0.2489, arml = 0.3372, shoulder = 0.2242, finish = 1.5},
			"stealth": {armu = 0.2515, arml = 0.3408, shoulder = 0.2266, finish = 1.7},
			"proto": {armu = 0.2777, arml = 0.3763, shoulder = 0.2502, finish = 1.45},
			"heavy": {armu = 0.2925, arml = 0.3656, shoulder = 0.2613, finish = 1.1}},
		legs = {
			"base": {hips = 1.0000, thigh = 0.4150, shin = 0.4400, hipw = 0.1420, finish = 1.25},
			"scout": {hips = 0.9650, thigh = 0.4101, shin = 0.4487, hipw = 0.1332, finish = 1.5},
			"stealth": {hips = 0.9750, thigh = 0.4144, shin = 0.4534, hipw = 0.1346, finish = 1.7},
			"proto": {hips = 1.0450, thigh = 0.4441, shin = 0.4859, hipw = 0.1442, finish = 1.45},
			"heavy": {hips = 0.9945, thigh = 0.4436, shin = 0.4583, hipw = 0.1511, finish = 1.1}},
		head = {"base": {finish = 1.25}, "scout": {finish = 1.5}, "stealth": {finish = 1.7, lift = 0.008}, "proto": {finish = 1.45}, "heavy": {finish = 1.1, lift = -0.030}}},
	"xeno": {
		torso = {"base": XT1, "scout": XT, "stealth": XT, "proto": XT, "heavy": XT},
		arms = {"base": XA1, "scout": XA, "stealth": XA, "proto": XA, "heavy": XA},
		legs = {"base": XL1, "scout": XL, "stealth": XL, "proto": XL, "heavy": XL},
		head = {"base": {finish = 1.4}, "scout": {finish = 1.4}, "stealth": {finish = 2.0}, "proto": {finish = 1.2}, "heavy": {finish = 1.2}}},
}
const XT1 := {pocket = Vector3(0.178, 0.018, -0.150), neck = 0.575, neckz = -0.095, nape = [0.475, -0.012], aim = 0.440, aimz = 0.0, back = 0.060, stoop = 0.45, bow = 0.07, heart = Vector3(0, 0.330, -0.170), shoulder = 0.226, hipw = 0.0, core = 0.225, jaw = 0.080, finish = 1.6}
const XA1 := {armu = 0.265, arml = 0.350, shoulder = 0.226, finish = 1.6}
const XL1 := {hips = 1.045, thigh = 0.400, shin = 0.300, meta = 0.310, sole = 0.150, hipw = 0.136, finish = 1.6}
const XT := {pocket = Vector3(0.178, 0.014, -0.150), neck = 0.585, neckz = -0.115, nape = [0.490, -0.010], aim = 0.440, aimz = 0.0, back = 0.075, stoop = 0.45, bow = 0.09, heart = Vector3(0, 0.345, -0.170), shoulder = 0.226, hipw = 0.0, core = 0.225, jaw = 0.090, finish = 1.6}
const XA := {armu = 0.265, arml = 0.350, shoulder = 0.226, finish = 1.6}
const XL := {hips = 1.040, thigh = 0.405, shin = 0.330, meta = 0.355, sole = 0.078, hipw = 0.134, finish = 1.6}
## Every head is this tall above the neck joint, aerials apart, so any head on any body stands exactly `height`.
const CROWN := 0.275
static func whole(kind: String, set_ := "base") -> Dictionary: return {kind = kind, head = set_, torso = set_, arms = set_, legs = set_}
static var _frames := {}
static func frame(look: Dictionary) -> Dictionary:
	var kind: String = look.get("kind", "anthro"); if not FRAME.has(kind): kind = "anthro"
	var at := func(s: String) -> String: var q: String = str(look.get(s, "base")); return q if q in SETS else "base"
	var id := " ".join([kind, at.call("head"), at.call("torso"), at.call("arms"), at.call("legs")]); if _frames.has(id): return _frames[id]
	var F: Dictionary = FRAME[kind]; var R := {kind = kind, finish = []}; var P := {}
	for s: String in SLOTS: P[s] = F[s][at.call(s)]; R.finish.append(P[s].finish)
	for s: String in ["legs", "arms", "torso"]: for k: String in P[s]: if k != "finish": R[k] = P[s][k]
	R.neck += float(P.head.get("lift", 0.0)); R.shoulder = maxf(P.torso.shoulder, P.arms.shoulder); R.hipw = maxf(P.torso.hipw, P.legs.hipw)
	R.height = R.hips + 0.04 + R.neck + CROWN; R.chin = R.hips + 0.04 + R.neck - R.jaw; R.belt = R.hips + 0.010
	_frames[id] = R; return R
const LIMBS := ["armu", "arml", "legu", "legl", "foot"]
## How far behind its origin a long gun's butt plate is. It rests in the frame's pocket: a spot on the chest beside the right shoulder.
const BUTT := {"rifle": 0.368, "shotgun": 0.357, "sniper": 0.396, "lmg": 0.387, "smg": 0.346, "xeno_rifle": 0.349, "xeno_shotgun": 0.355, "xeno_sniper": 0.385, "xeno_lmg": 0.363, "xeno_smg": 0.324, "coil": 0.366, "pulse": 0.364, "thermal": 0.364, "chrono": 0.364}
## Where the hands go, where the barrel ends and how high it sits. sling: butt and forend rings. mount: where sights go: [height of the
## rail, z of the rear iron, z of the front one, z of an optic, small: 1 for sights cut into a slide]. Guns without a mount bring their own:
## sight, how high the eye looks through it; glass, where its window is, and its half size. The Xenobots' guns have the same names with
## xeno_ in front, and are held, aimed and fired from the same places.
const GUNS := {
	"rifle": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.022, -0.255), muz = -0.61, bore = 0.030, mount = [0.0695, 0.096, -0.402, -0.010, 0], sling = [0.33, -0.40]},
	"shotgun": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.048, -0.245), muz = -0.47, bore = 0.030, mount = [0.0615, 0.056, -0.425, -0.010, 0], sling = [0.32, -0.40]},
	"sniper": {grip = Vector3(0, -0.060, 0.105), fore = Vector3(0, -0.018, -0.300), muz = -0.92, bore = 0.030, mount = [0.0595, 0.060, -0.440, -0.020, 0], sling = [0.36, -0.40]},
	"lmg": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.074, -0.225), muz = -0.65, bore = 0.030, mount = [0.0695, 0.082, -0.433, 0.000, 0], sling = [0.36, -0.40]},
	"smg": {grip = Vector3(0, -0.060, 0.070), fore = Vector3(0, -0.050, -0.240), muz = -0.38, bore = 0.026, mount = [0.0610, 0.086, -0.284, -0.010, 0]},
	"pistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0.0, -0.075, 0.055), muz = -0.135, bore = 0.030, mount = [0.0480, 0.052, -0.114, 0.026, 1]},
	"magnum": {grip = Vector3(0, -0.055, 0.064), fore = Vector3(0.0, -0.080, 0.066), muz = -0.20, bore = 0.033, mount = [0.0590, 0.052, -0.178, 0.010, 1]},
	"machpistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0, -0.075, 0.055), muz = -0.19, bore = 0.030, mount = [0.0480, 0.052, -0.114, 0.026, 1]},
	"xeno_rifle": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.088, -0.235), muz = -0.61, bore = 0.030, mount = [0.0906, 0.018, -0.455, -0.030, 0]},
	"xeno_shotgun": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.086, -0.250), muz = -0.475, bore = 0.026, mount = [0.0876, 0.040, -0.205, 0.000, 0]},
	"xeno_sniper": {grip = Vector3(0, -0.060, 0.105), fore = Vector3(0, -0.087, -0.250), muz = -0.94, bore = 0.030, mount = [0.0806, 0.030, -0.160, -0.030, 0]},
	"xeno_lmg": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.101, -0.265), muz = -0.65, bore = 0.030, mount = [0.0886, 0.050, -0.510, -0.015, 0]},
	"xeno_smg": {grip = Vector3(0, -0.060, 0.070), fore = Vector3(0, -0.082, -0.232), muz = -0.38, bore = 0.026, mount = [0.0806, -0.016, -0.276, -0.060, 0]},
	"xeno_pistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0.0, -0.075, 0.055), muz = -0.137, bore = 0.030, mount = [0.0606, 0.038, -0.101, 0.024, 1]},
	"xeno_magnum": {grip = Vector3(0, -0.055, 0.064), fore = Vector3(0.0, -0.080, 0.066), muz = -0.240, bore = 0.033, mount = [0.0906, -0.036, -0.196, -0.052, 1]},
	"xeno_machpistol": {grip = Vector3(0, -0.052, 0.052), fore = Vector3(0, -0.075, 0.055), muz = -0.19, bore = 0.030, mount = [0.0606, 0.038, -0.109, 0.024, 1]},
	"missile": {grip = Vector3(0, -0.070, 0.085), fore = Vector3(0, -0.075, -0.275), sight = 0.16, muz = -0.62, bore = 0.050},
	"minigun": {grip = Vector3(0, -0.075, 0.125), fore = Vector3(0, 0.150, -0.02), sight = 0.12, muz = -0.69, bore = 0.0},
	"coil": {grip = Vector3(0, -0.062, 0.105), fore = Vector3(0, -0.050, -0.240), sight = 0.1275, muz = -0.648, bore = 0.030, glass = [0.1275, -0.020, 0.0188, 0.0188]},
	"pulse": {grip = Vector3(0, -0.058, 0.090), fore = Vector3(0, -0.056, -0.240), sight = 0.1400, muz = -0.430, bore = 0.030, glass = [0.1400, -0.013, 0.0165, 0.0120]},
	"thermal": {grip = Vector3(0, -0.050, 0.094), fore = Vector3(0, -0.052, -0.165), sight = 0.1250, muz = -0.500, bore = 0.030, glass = [0.1250, 0.0, 0.0260, 0.0180]},
	"chrono": {grip = Vector3(0, -0.060, 0.075), fore = Vector3(0, -0.060, -0.200), sight = 0.1440, muz = -0.427, bore = 0.062, glass = [0.1440, -0.020, 0.0180, 0.0150]},
	"gravity": {grip = Vector3(0, -0.062, 0.093), fore = Vector3(0, -0.110, -0.005), sight = 0.1225, muz = -0.270, bore = 0.030},
	"mallet": {grip = Vector3(0, 0.0, 0.10), fore = Vector3(0, 0.0, -0.17), sight = 0.1, muz = -0.9, bore = 0.0},
	"sword": {grip = Vector3(0, 0.0, 0.145), fore = Vector3(0, 0.0, -0.055), sight = 0.1, muz = -1.3, bore = 0.0},
	"hammer": {grip = Vector3(0, 0.0, 0.10), fore = Vector3(0, 0.0, -0.17), sight = 0.1, muz = -0.9, bore = 0.0},
	"xeno_sword": {grip = Vector3(0, 0.007, 0.145), fore = Vector3(0, 0.007, -0.085), sight = 0.1, muz = -1.3, bore = 0.0},
	"xeno_hammer": {grip = Vector3(0, -0.0143, 0.10), fore = Vector3(0, 0.0385, -0.17), sight = 0.1, muz = -0.9, bore = 0.0},
}
## What burns or flutters on a weapon for both hands: [mesh, shader, its settings]. The Xenobots' are of bone as well.
const LIT := {
	"sword": [["Sword_fill", "bladeglow", {tint = Color("ff3418"), power = 0.85, fall = 0.5, veins = 0.7, near = true, cover = 0.90}], ["Sword_rods", "blade", {core = Color("ffe0a2"), rim = Color("ee4a30"), power = 1.02, thin = 2.6, waver = 0.10}],
		["Sword_edge", "blade", {core = Color("ffc890"), rim = Color("ff6a34"), power = 1.3, thin = 1.0, waver = 0.2}], ["Sword_air", "bladeglow", {tint = Color("ff5c40"), power = 0.42, fall = 3.2, cover = 0.40}]],
	"xeno_sword": [["Xeno_Sword_fill", "plasma", {}], ["Xeno_Sword_edge", "blade", {core = Color("ff9cf2"), rim = Color("c23cf0"), power = 1.25, thin = 1.0, waver = 0.20}], ["Xeno_Sword_air", "bladeglow", {tint = Color("7a3cff"), power = 0.50, fall = 2.6, cover = 0.46}]],
	"xeno_hammer": [["Xeno_Hammer_cloth", "cloth", {}]],
}
const GLARE := {"sword": Color("ff5a30"), "xeno_sword": Color("8a40ff")} # and what light it throws on whoever stands near
## The colors of a blade: its hottest, its own, and its darkest. dye: one of Defs.BLADES.
static func blade(gun_key: String, dye := "works") -> Dictionary:
	var d: Dictionary = Defs.BLADES.get(dye, Defs.BLADES.works); if d.has("mid"): return {hot = Color(d.hot), mid = Color(d.mid), deep = Color(d.deep)}
	return {hot = Color("ffd8f8"), mid = GLARE.xeno_sword, deep = Color("3d1776")} if gun_key == "xeno_sword" else {hot = Color("ffd89a"), mid = GLARE.sword, deep = Color("c41e10")}
## The same settings in another color.
static func _dyed(gun_key: String, what: String, was: Dictionary, dye: String) -> Dictionary:
	if not Defs.BLADES.get(dye, {}).has("mid") or not GLARE.has(gun_key): return was
	var c := blade(gun_key, dye); var out := was.duplicate(); var dark: bool = Defs.BLADES[dye].has("dark")
	match what:
		"plasma": out.hot = c.hot; out.mid = c.deep.lerp(c.mid, 0.10) if dark else c.mid; out.deep = c.deep
		"blade": out.core = c.hot; out.rim = c.mid
		"bladeglow": out.tint = c.deep.lerp(c.mid, 0.05) if dark and was.get("near", false) else c.mid
	return out
static var _lit := {}
static func _burning(gun_key: String, i: int, view: bool, dye := "works") -> ShaderMaterial:
	var id := "%s%d%s%s" % [gun_key, i, view, dye]; if _lit.has(id): return _lit[id]
	var e: Array = LIT[gun_key][i]; var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % e[1]); Arena.textured(m); m.set_shader_parameter("view", view); var with := _dyed(gun_key, e[1], e[2], dye); for k: String in with: m.set_shader_parameter(k, with[k])
	_lit[id] = m; return m
static func _kindle(gun_: MeshInstance3D, gun_key: String, view: bool, dye := "works") -> void:
	if gun_key in ["xeno_sword", "xeno_hammer"]: gun_.material_override = Parts.material("bone_view" if view else "bone")
	if gun_.get_meta("lit", "") == gun_key + dye: return
	gun_.set_meta("lit", gun_key + dye); var was := gun_.get_node_or_null("lit"); if was: gun_.remove_child(was); was.queue_free()
	if not LIT.has(gun_key): return
	var n := Node3D.new(); n.name = "lit"; gun_.add_child(n); var l: Array = LIT[gun_key]
	for i in l.size(): var m := MeshInstance3D.new(); m.mesh = mesh("SM_Weapon_" + l[i][0]); m.material_override = _burning(gun_key, i, view, dye); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.lod_bias = gun_.lod_bias; m.layers = gun_.layers; n.add_child(m)
	if GLARE.has(gun_key): var o := OmniLight3D.new(); o.light_color = blade(gun_key, dye).mid; o.light_energy = 0.42; o.omni_range = 2.8; o.omni_attenuation = 1.5; o.position = Vector3(0, 0, -0.80); o.distance_fade_enabled = true; o.distance_fade_begin = 16.0; o.distance_fade_length = 6.0; n.add_child(o)

## The sights themselves, one of each for either kind. up: from the rail to the line of sight. glass: [height over the rail, z, half width,
## half height]. pane: 0 round, 1 square, 2 a triangle on its point. mark: 0 a dot, 1 a cross in a ring, 2 a dot and three ticks. On a slide everything is smaller.
const SIGHT := {
	"anthro": {"iron": {up = 0.0365}, "dot": {up = 0.0435, glass = [0.0437, 0.000, 0.0172, 0.0146], pane = 1, mark = 0}, "holo": {up = 0.0440, glass = [0.0440, -0.010, 0.0172, 0.0146], pane = 1, mark = 1}, "scope": {up = 0.0565}},
	"xeno": {"iron": {up = 0.0365}, "dot": {up = 0.0365, glass = [0.0365, 0.002, 0.0152, 0.0152], pane = 0, mark = 0}, "holo": {up = 0.0353, glass = [0.0353, 0.000, 0.0235, 0.0206], pane = 2, mark = 2}, "scope": {up = 0.0565}},
}
## What each gun's window lights up in: rifle, shotgun, sniper, lmg, smg, pistol, magnum, machpistol.
const INK := {
	"anthro": {"dot": ["7dff5a", "8cff5a", "ffb040", "ffd040", "ff4a3a", "ff4a3a", "ff4a3a", "ff4a3a"], "holo": ["6dff7a", "ff8a3a", "ff7a3a", "e8f060", "ff5a44", "7dff5a", "ff4a3a", "ff5a44"]},
	"xeno": {"dot": ["b8ff5a", "d8ff6a", "d8ff6a", "8cff5a", "b8ff5a", "5affb0", "8cff5a", "ffb060"], "holo": ["8cff5a", "d8c87a", "5affd0", "b8ff5a", "8cff5a", "5ae8ff", "c8ff5a", "ff6a5a"]}}
const SMALL := 0.62      # how much smaller an optic is on a slide
const SMALL_IRON := 0.0085
## The model of a gun: `make` is the kind of robot it was built for.
static func key(id: String, make := "") -> String: return "xeno_" + id if make == "xeno" and GUNS.has("xeno_" + id) else id
static func kind_of(gun_key: String) -> String: return "xeno" if gun_key.begins_with("xeno_") else "anthro"
## Where the eye looks along a gun with this sight.
static func eye(gun_key: String, with: String) -> float:
	var g: Dictionary = GUNS[gun_key]; if not g.has("mount"): return g.sight
	var m: Array = g.mount; if m[4] and with == "iron": return m[0] + SMALL_IRON
	return m[0] + float(SIGHT[kind_of(gun_key)].get(with, SIGHT.anthro.iron).up) * (SMALL if m[4] else 1.0)
## The window of its optic: [y, z, half width, half height, pane, mark, ink], or nothing.
static func pane(gun_key: String, with: String) -> Array:
	var g: Dictionary = GUNS[gun_key]; if g.has("glass"): return g.glass + [0 if gun_key == "coil" else 1, 1, "ff851f"]
	if not g.has("mount"): return []
	var e: Dictionary = SIGHT[kind_of(gun_key)].get(with, {}); if not e.has("glass"): return []
	var k: float = SMALL if g.mount[4] else 1.0; return [g.mount[0] + e.glass[0] * k, g.mount[3] + e.glass[1] * k, e.glass[2] * k, e.glass[3] * k, e.pane, e.mark, INK[kind_of(gun_key)][with][Defs.INKED.find(gun_key.trim_prefix("xeno_"))]]
## Bolts a sight on: up to two meshes under the gun, called sight0 and sight1. A slide carries them along, see slide().
static func fit(gun_: MeshInstance3D, gun_key: String, with: String, view := false, dye := "works") -> void:
	_kindle(gun_, gun_key, view, dye)
	var g: Dictionary = GUNS.get(gun_key, {}); var P := []; gun_.set_instance_shader_parameter("finish", 1.6 if kind_of(gun_key) == "xeno" else 0.6) # hide is polished, paint is flat
	if g.has("mount") and with != "" and kind_of(gun_key) == "xeno": P = [["SM_Sight_Xeno_%s_%s" % [gun_key.trim_prefix("xeno_").capitalize(), with.capitalize()], Vector3.ZERO, 1.0]] # cast in one piece with the gun
	elif g.has("mount") and with != "":
		var m: Array = g.mount; var n := "SM_Sight_%s_" % kind_of(gun_key).capitalize(); var k: float = SMALL if m[4] else 1.0
		if with == "iron": var s := "Notch" if m[4] else "Iron"; P = [[n + s, Vector3(0, m[0], m[1]), 1.0], [n + s + "_front", Vector3(0, m[0], m[2]), 1.0]]
		else: P = [[n + with.capitalize(), Vector3(0, m[0], m[3]), k]] + ([[n + "Iron_front", Vector3(0, m[0], m[2]), 0.74]] if view and not m[4] and with in ["dot", "holo"] else []) # its folding front sight stays up until it is aimed
	for i in 2:
		var q: MeshInstance3D = gun_.get_node_or_null("sight%d" % i)
		if i >= P.size():
			if q: q.visible = false
			continue
		if q == null: q = MeshInstance3D.new(); q.name = "sight%d" % i; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gun_.add_child(q)
		q.visible = true; q.mesh = mesh(P[i][0]); q.position = P[i][1]; q.scale = Vector3.ONE * P[i][2]; q.set_meta("z", P[i][1].z); q.lod_bias = gun_.lod_bias; q.visibility_range_end = 0.0 if view else 24.0
		q.material_override = gun_.material_override; for c: String in ["paint_a", "paint_b", "glow_c", "team_c", "finish"]: q.set_instance_shader_parameter(c, gun_.get_instance_shader_parameter(c))
static func slide(gun_: MeshInstance3D, gun_key: String, z: float) -> void:
	if not GUNS[gun_key].get("mount", [0, 0, 0, 0, 0])[4] or kind_of(gun_key) == "xeno": return
	for i in 2: var q: Node3D = gun_.get_node_or_null("sight%d" % i); if q: q.position.z = float(q.get_meta("z")) + z

static var _got := {}
static func mesh(id: String) -> ArrayMesh:
	if not _got.has(id): _got[id] = load("res://models/%s.res" % id) if ResourceLoader.exists("res://models/%s.res" % id) else null
	return _got[id]
## File names: SK_Bot_<Kind><Set>_<part>, SM_Weapon_<Type>, SM_Sight_<Kind>_<Sight>, SM_Grenade_<Kind>_<Type>. 1 unit is 1 metre, forward is -Z.
static func part(kind: String, set_: String, what: String) -> ArrayMesh: return mesh("SK_Bot_%s%s_%s" % [kind.capitalize(), set_.capitalize(), what])
static func gun(gun_key: String) -> ArrayMesh: return mesh("SM_Weapon_" + "_".join(Array(gun_key.split("_")).map(func(s: String) -> String: return s.capitalize())))
static func grenade(kind: String, what: String) -> ArrayMesh: return mesh("SM_Grenade_%s_%s" % [kind.capitalize(), what.capitalize()])
## Everything a robot of this look is made of, by part name. Limbs are [left, right].
static func robot(look: Dictionary) -> Dictionary:
	var k: String = frame(look).kind; var at := func(s: String) -> String: var q: String = str(look.get(s, "base")); return q if q in SETS else "base"
	var out := {torso = part(k, at.call("torso"), "torso"), head = part(k, at.call("head"), "head"), glass = part(k, at.call("head"), "glass")}
	if k == "xeno": out.neck = part(k, at.call("torso"), "neck"); out.meta = [part(k, at.call("legs"), "meta_l"), part(k, at.call("legs"), "meta_r")]
	out.pelvis = part(k, at.call("legs"), "pelvis")
	if k == "anthro": out.pad = [part(k, at.call("arms"), "pad_l"), part(k, at.call("arms"), "pad_r")]
	for l: String in LIMBS: var s: String = at.call("arms" if l.begins_with("arm") else "legs"); out[l] = [part(k, s, l + "_l"), part(k, s, l + "_r")]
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
