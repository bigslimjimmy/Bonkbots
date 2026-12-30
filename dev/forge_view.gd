extends SceneTree
## Dev only: the pilot's own arms for the first-person view (models/SK_Bot_<Kind><Set>_view_l/r.res), and how they lie on every weapon (src/holds.gd).
## godot --headless --path . --script dev/forge_view.gd -- [arms] [holds] [AnthroBase]      See src/arm.gd for the bones.
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
var Smith: GDScript; var Bots: GDScript; var M: GDScript; var R: GDScript
var n := 0; var busy := true
func _process(_d: float) -> bool: n += 1; return n > 3 and not busy
func _initialize() -> void: go.call_deferred()
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)

func go() -> void:
	Smith = load("res://dev/smith.gd"); Bots = load("res://dev/forge_bots.gd"); M = load("res://src/models.gd"); R = load("res://src/arm.gd"); var a := OS.get_cmdline_user_args()
	if "arms" in a:
		for kind: String in M.KINDS: for set_: String in M.SETS:
			var n_ := kind.capitalize() + set_.capitalize(); if a.size() > 1 and not a[-1] in ["arms", "holds"] and not n_.contains(a[-1]): continue
			for left: bool in [false, true]: arm(kind, set_, left)
	if "holds" in a: holds()
	if "grips" in a: grips()
	busy = false

# ---------------------------------------------------------------- the arms
func arm(kind: String, set_: String, left: bool) -> void:
	var t := Time.get_ticks_msec(); var P := parts(kind, set_, left); var all := {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), uv = PackedVector2Array(), uv2 = PackedVector2Array(), b = PackedInt32Array(), w = PackedFloat32Array(), i = PackedInt32Array()}
	for k: int in P:
		var b = P[k]; if left: b = b.mirrored()
		var ar: Array = b.bake(0.05, 0.14, 0.016).surface_get_arrays(0); var base: int = all.v.size(); all.v.append_array(ar[Mesh.ARRAY_VERTEX]); all.n.append_array(ar[Mesh.ARRAY_NORMAL]); all.c.append_array(ar[Mesh.ARRAY_COLOR]); all.uv.append_array(ar[Mesh.ARRAY_TEX_UV]); all.uv2.append_array(ar[Mesh.ARRAY_TEX_UV2])
		for q in ar[Mesh.ARRAY_VERTEX].size(): all.b.append_array([k, 0, 0, 0]); all.w.append_array([1.0, 0.0, 0.0, 0.0])
		for q: int in ar[Mesh.ARRAY_INDEX]: all.i.append(q + base)
	var o := []; o.resize(Mesh.ARRAY_MAX); o[Mesh.ARRAY_VERTEX] = all.v; o[Mesh.ARRAY_NORMAL] = all.n; o[Mesh.ARRAY_COLOR] = all.c; o[Mesh.ARRAY_TEX_UV] = all.uv; o[Mesh.ARRAY_TEX_UV2] = all.uv2; o[Mesh.ARRAY_BONES] = all.b; o[Mesh.ARRAY_WEIGHTS] = all.w; o[Mesh.ARRAY_INDEX] = all.i
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); var id := "SK_Bot_%s%s_view_%s" % [kind.capitalize(), set_.capitalize(), "l" if left else "r"]
	ResourceSaver.save(m, "res://models/%s.res" % id, ResourceSaver.FLAG_COMPRESS); print("FORGE %s %d triangles, %d ms" % [id, all.i.size() / 3, Time.get_ticks_msec() - t])

## bone -> builder, each in its bone's own frame, as a right arm.
func parts(kind: String, set_: String, left: bool) -> Dictionary:
	var S := Smith; var plate: Array = S.A; var plate2: Array = S.A2; var out := {}
	if set_ == "base":
		out[0] = sheet(kind)
		if kind == "xeno": var Q: GDScript = load("res://dev/forge_xrcu.gd"); plate = Smith.mt("a29ea8", 0.0, 0.52, 1); plate2 = Smith.mt("8a8690", 0.0, 0.58, 1)
	elif kind == "xeno" and set_ != "heavy": return bones(set_)
	else: out[0] = forearm(kind, set_, left)
	out[1] = palm(plate, plate2, left)
	for f in 4:
		for j in 3: var b = S.new(); phalanx(b, R.BONE[f][j], R.THICK[j] * (1.0 if f < 3 else 0.92), j, plate, left and f == 0 and j == 0); out[2 + f * 3 + j] = b
	for j in 3: var b = S.new(); thumb(b, j, plate); out[14 + j] = b
	return out

## The forearms of the two base robots are the very ones they are seen with, slid up until the wrist is where the hand starts.
func sheet(kind: String) -> RefCounted:
	var b = Smith.new(); var q = Smith.new(); var X_ := kind == "xeno"; var w := 0.245 if X_ else 0.250; load("res://dev/forge_%s.gd" % ("xrcu" if X_ else "rcu")).fore(q, w); var up := v(-0.002, w + 0.036, 0.0)
	for i in q.v.size(): q.v[i] += up
	if X_: for i in q.c.size(): var c: Color = q.c[i]; q.c[i] = Color(c.r * 0.66, c.g * 0.64, c.b * 0.68, c.a) # this close to the eye the sun would burn the pale shell out
	b.v.append_array(q.v); b.n.append_array(q.n); b.c.append_array(q.c); b.uv.append_array(q.uv); b.uv2.append_array(q.uv2); fork(b)
	Bots.boot(b, v(0, 0.044, 0), v(0, 0.012, 0), 0.0235, 0.0195, 3); for i in 3: b.hoop(v(0, 0.0075 + i * 0.0090, 0), Y, 0.0262 + i * 0.0014, 0.0100, 0.0084, Smith.K if i % 2 == 0 else Smith.U, 30, 0.0032)
	return b

## A Xenobot's: bone over gristle, sinew between, a claw on every finger.
func bones(set_: String) -> Dictionary:
	var Q: GDScript = load("res://dev/forge_xeno.gd"); var grown := set_ == "proto"; var m: Array = Q.B if grown else Q.A; var out := {}; var lit: Array = Q.VIOLET if grown else Q.B
	out[0] = limb(Q, set_, m, Q.VIOLET)
	var p = Smith.new(); var S = Q.soft([[-0.0960, 0.0085, -0.0420, 0.0420, 2.6, 0.001], [-0.0840, 0.0130, -0.0465, 0.0465, 2.7, 0.0], [-0.0500, 0.0150, -0.0405, 0.0405, 2.6, -0.001], [-0.0200, 0.0140, -0.0270, 0.0270, 2.4, -0.001], [-0.0020, 0.0110, -0.0180, 0.0180, 2.2, 0.0]])
	p.body(S, [-0.0960, -0.0900, -0.0840, -0.0670, -0.0500, -0.0350, -0.0200, -0.0100, -0.0020], 24, Q.HIDE); p.shell(S, [[-0.0820, 0.06, 0.44], [-0.0700, 0.01, 0.49], [-0.0480, -0.02, 0.52], [-0.0280, 0.00, 0.50], [-0.0130, 0.06, 0.44]], 18, 0.0028, m, 0.005, Transform3D.IDENTITY, 0.0020)
	p.shell(S, [[-0.0740, 0.62, 0.89], [-0.0640, 0.58, 0.93], [-0.0450, 0.56, 0.94], [-0.0280, 0.58, 0.92], [-0.0150, 0.63, 0.87]], 14, 0.0022, m, 0.004, Transform3D.IDENTITY, 0.0016) # and one on the inside
	Q.pit(p, Q.on(p, S, 0.25, -0.0460, 0.0032), 0.0105, 0.0190, lit, Q.B2 if grown else Q.RING); for g: float in [-1.0, 1.0]: Q.pit(p, Q.on(p, S, 0.25 + g * 0.135, -0.0560, 0.0032), 0.0042, 0.0110, Q.HIDE, m)
	for i in 4: # what pulls each finger, and its knuckle
		var k: Vector3 = R.KNUCKLE[i]; Q.horn(p, [v(0.0120, -0.0640, k.z * 0.82), v(0.0142, -0.0760, k.z * 0.94), k + v(0.0050, 0.0060, 0)], [0.0045, 0.0078, 0.0070], m, 10); p.ball_(k, 0.0112, Q.RING, 1.0, 14, 8)
	p.ball_(R.THUMB, 0.0165, Q.HIDE, 1.0, 16, 9); Q.horn(p, [v(0.002, -0.014, -0.016), R.THUMB + v(0.008, 0.012, 0.002), R.THUMB + v(0.007, -0.004, 0.0)], [0.0070, 0.0095, 0.0060], m, 10); p.blk(v(-0.0135, -0.062, 0.004), v(0.006, 0.040, 0.062), Q.HIDE, 0.0024); p.paint(p.rect(0, 0, 0.0040, 0.0120), Q.C, Q.on(p, S, 0.19, -0.0240, 0.0030), 0.0005); out[1] = p
	for f in 4: for j in 3: var b = Smith.new(); joint(b, Q, R.BONE[f][j], R.THICK[j] * (1.0 if f < 3 else 0.92), j == 2, m, j < 2); out[2 + f * 3 + j] = b
	for j in 3: var b = Smith.new(); joint(b, Q, R.THUMB_BONE[j], R.THUMB_THICK[j], j == 2, m, j == 1); out[14 + j] = b
	return out
## Its forearm: two long bones with sinew between them and something alight in it, and a round hinge at the wrist.
func limb(Q: GDScript, set_: String, m: Array, lit: Array) -> RefCounted:
	var a = Smith.new(); var S = Q.soft([[0.012, 0.0225, -0.0235, 0.0235, 2.2, 0.0], [0.030, 0.0300, -0.0315, 0.0315, 2.2, 0.001], [0.052, 0.0285, -0.0300, 0.0300, 2.2, 0.002], [0.095, 0.0320, -0.0350, 0.0350, 2.2, 0.003], [0.160, 0.0385, -0.0420, 0.0440, 2.2, 0.004], [0.212, 0.0430, -0.0480, 0.0560, 2.2, 0.004], [0.250, 0.0380, -0.0360, 0.0560, 2.2, 0.002], [0.281, 0.0260, -0.0140, 0.0460, 2.1, 0.0]])
	var C = Q.soft([[0.004, 0.0165, -0.0170, 0.0170, 2.0, 0.0], [0.060, 0.0210, -0.0235, 0.0235, 2.0, 0.002], [0.160, 0.0290, -0.0330, 0.0340, 2.0, 0.003], [0.230, 0.0320, -0.0340, 0.0440, 2.0, 0.003], [0.278, 0.0200, -0.0100, 0.0360, 2.0, 0.0]]); a.body(C, [0.004, 0.030, 0.060, 0.100, 0.160, 0.210, 0.250, 0.278], 20, Q.HIDE)
	var slim := set_ == "scout"; var o := 0.022 if slim else 0.0
	a.shell(S, [[0.016, 0.835, 1.215], [0.026, 0.810 + o, 1.250], [0.060, 0.800 + o, 1.268], [0.120, 0.795 + o, 1.272], [0.180, 0.800 + o, 1.265], [0.232, 0.830, 1.235], [0.262, 0.870, 1.180]], 20, 0.0046, m, 0.006, Transform3D.IDENTITY, 0.0026)
	a.shell(S, [[0.026, 0.330, 0.612], [0.038, 0.312, 0.640 - o], [0.090, 0.306, 0.652 - o], [0.150, 0.308, 0.650 - o], [0.205, 0.322, 0.630 - o], [0.236, 0.350, 0.600]], 16, 0.0046, m, 0.006, Transform3D.IDENTITY, 0.0026)
	for k: Array in [[0.655, 0.0034, Q.HIDE], [0.690, 0.0030, Q.RING], [0.755, 0.0030, Q.RING], [0.792, 0.0034, Q.HIDE], [0.290, 0.0034, Q.RING]]: # cords, and between them what lights it from inside
		var P := []; for i in 9: var y := lerpf(0.018, 0.246, i / 8.0); var w: float = k[0] + 0.012 * sin(i * 1.7 + k[0] * 40.0); P.append(C.at(w, y) + C.out(w, y) * 0.0012)
		Q.horn(a, P, P.map(func(_e: Vector3) -> float: return k[1]), k[2], 7)
	var L := []; for i in 11: var y := lerpf(0.034, 0.218, i / 10.0); var w := 0.722 + 0.007 * sin(i * 2.1); L.append(C.at(w, y) + C.out(w, y) * 0.0026)
	Q.horn(a, L, L.map(func(p: Vector3) -> float: return 0.0066 * pow(sin(clampf((p.y - 0.026) / 0.200, 0.05, 0.95) * PI), 0.6)), Q.HIDE if set_ == "stealth" else lit, 8)
	for i in 4: # nicks where the glow comes through the outer bone, near the elbow
		if set_ != "stealth": Q.pit(a, Q.on(a, S, 0.905 + i * 0.004, 0.176 + i * 0.0145, 0.0052), 0.0032, 0.0120 - i * 0.0012, lit, Q.RING)
	if set_ == "proto": for i in 4: var P := []; for t in 6: var g := 0.86 + i * 0.10 + t * 0.03; var y := lerpf(0.240, 0.040, t / 5.0); P.append(S.at(g, y) + S.out(g, y) * 0.0060); if t == 5: Q.horn(a, P, [0.0050, 0.0062, 0.0060, 0.0054, 0.0046, 0.0024], Q.B2, 8)
	Q.horn(a, [v(0.004, 0.215, 0.044), v(0.004, 0.265, 0.062), v(0.003, 0.321, 0.086), v(0.002, 0.377, 0.122)], [0.0230, 0.0210, 0.0135, 0.0012], Q.CLAW if grown_(set_) else m, 14, 0.62)
	# the wrist: a ball in a socket, and a round cap over its pin
	a.ball_(v(0, 0.002, 0), 0.0195, Q.RING, 1.0, 20, 11); a.hoop(v(0, 0.0135, 0), Y, 0.0225, 0.0060, 0.0075, Q.HIDE, 24, 0.0022)
	for g: float in [-1.0, 1.0]: a.cyl(v(g * 0.012, 0.001, 0), v(g * 0.0225, 0.001, 0), 0.0142, Q.HIDE, 22, 0.0018); a.hoop(v(g * 0.0226, 0.001, 0), X, 0.0118, 0.0034, 0.0034, Q.RING, 24, 0.0009); a.ball_(v(g * 0.0205, 0.001, 0), 0.0062, Q.JET, 1.0, 12, 7)
	return a
static func grown_(s: String) -> bool: return s == "proto"
func joint(b, Q: GDScript, l: float, r: float, tip: bool, m: Array, gem := false) -> void: # a long plate from joint to joint, square at the ends; the hinge shows between them
	b.ball_(Vector3.ZERO, r * 0.86, Q.RING, 1.0, 14, 8); Q.horn(b, [v(0, 0, 0), v(0, -l * 0.5, 0), v(-r * 0.1, -l * (0.75 if tip else 1.0), 0)], [r * 0.74, r * 0.68, r * 0.66], Q.HIDE, 11)
	for g: float in [-1.0, 1.0]: b.cyl(v(0, 0, g * r * 0.60), v(0, 0, g * r * 0.94), r * 0.46, Q.HIDE, 12, r * 0.08)
	if tip: Q.horn(b, [v(r * 0.12, -r * 0.42, 0), v(r * 0.24, -l * 0.42, 0), v(r * 0.10, -l * 0.92, 0), v(-r * 0.70, -l - r * 1.35, 0)], [r * 0.86, r * 0.95, r * 0.62, r * 0.05], m, 14, 0.94); return
	var T = Q.soft([[-l + r * 0.42, r * 0.94, -r * 0.98, r * 0.98, 2.7, r * 0.10], [-l * 0.62, r * 0.86, -r * 0.90, r * 0.90, 2.6, r * 0.16], [-r * 0.95, r * 1.00, -r * 1.04, r * 1.04, 2.7, r * 0.14], [-r * 0.30, r * 0.90, -r * 0.94, r * 0.94, 2.6, r * 0.10]])
	b.shell(T, [[-l + r * 0.46, -0.04, 0.54], [-l * 0.62, -0.09, 0.59], [-r * 0.95, -0.09, 0.59], [-r * 0.36, -0.02, 0.52]], 14, r * 0.16, m, r * 0.30, Transform3D.IDENTITY, r * 0.14)
	b.blk(v(-r * 0.72, -l * 0.5, 0), v(r * 0.40, l * 0.50, r * 1.05), Q.HIDE, 0.0010)
	if gem: b.ext(Q.man().ring(1.0, 16).map(func(p: Vector2) -> Vector2: return u(p.x * r * 0.74, p.y * r * 0.92)), -0.003, r * 0.10, Q.HIDE, 0.0006, b.face(v(r * 0.98, r * 0.04, 0), X)); Q.pit(b, b.face(v(r * 1.00, r * 0.04, 0), X), r * 0.56, r * 0.72, Smith.mt("52307e", 0.30, 0.14), Q.HIDE, 0.85)

## One finger bone: hinge, core, plate on the back, rubber on the inside.
func phalanx(b, l: float, r: float, j: int, m: Array, _chip := false) -> void:
	var S := Smith; var tip := j == 2; var e := l + (r * 0.55 if tip else 0.0)
	b.cyl(v(0, 0, -r * 1.02), v(0, 0, r * 1.02), r * 0.86, S.D2, 14); b.hoop(v(0, 0, -r * 0.62), Z, r * 0.95, r * 0.2, r * 0.22, S.D, 14, 0.0004); b.hoop(v(0, 0, r * 0.62), Z, r * 0.95, r * 0.2, r * 0.22, S.D, 14, 0.0004)
	for g: float in [-1.0, 1.0]: b.cap(v(0, 0, g * r * 1.0), Z * g, r * 0.46, S.S)
	if not tip: b.hull([v(-r * 0.62, -r * 0.3, -r * 0.62), v(r * 0.5, -r * 0.3, -r * 0.62), v(-r * 0.62, -r * 0.3, r * 0.62), v(r * 0.5, -r * 0.3, r * 0.62), v(-r * 0.62, -l + r * 0.3, -r * 0.62), v(r * 0.5, -l + r * 0.3, -r * 0.62), v(-r * 0.62, -l + r * 0.3, r * 0.62), v(r * 0.5, -l + r * 0.3, r * 0.62)], S.D, 0.0008)
	# the plate: a trough over the back and flanks, chamfered at both ends
	var a := -r * (0.66 if j else 0.50); var c := -(l - r * 0.72) if not tip else -(e - r * 0.35); var ring := func(y: float, k: float, h: float) -> Array: return [v(-r * 0.22, y, -r * 1.06 * k), v(r * 0.56 * h, y, -r * 1.08 * k), v(r * 1.10 * h, y, -r * 0.60 * k), v(r * 1.10 * h, y, r * 0.60 * k), v(r * 0.56 * h, y, r * 1.08 * k), v(-r * 0.22, y, r * 1.06 * k)]
	if tip: b.hull(ring.call(a, 1.0, 1.0) + ring.call(lerpf(a, c, 0.62), 0.94, 0.92) + ring.call(c, 0.62, 0.40), m, 0.0012)
	else:
		b.hull(ring.call(a, 0.94, 0.84) + ring.call(a - r * 0.30, 1.02, 1.0) + ring.call(c + r * 0.34, 1.0, 1.0) + ring.call(c, 0.92, 0.80), m, 0.0011)
		var mid := (a + c) / 2.0; var hl := absf(a - c) * 0.27; b.ext([u(-r * 0.36, -hl), u(r * 0.36, -hl), u(r * 0.46, -hl * 0.4), u(r * 0.46, hl * 0.5), u(r * 0.30, hl), u(-r * 0.30, hl), u(-r * 0.46, hl * 0.5), u(-r * 0.46, -hl * 0.4)], -0.001, r * 0.16, S.A2 if j == 0 else S.D2, 0.0005, b.face(v(r * 1.09, mid, 0), X), 0.86)
		for g: float in [-1.0, 1.0]: b.seam(v(r * 0.20, a - 0.001, g * r * 1.075), v(r * 0.20, c + 0.001, g * r * 1.075), Z * g, 0.0010)
	# grip pad
	var k0 := -r * 0.72; var k1 := -(l - r * 0.62) if not tip else -(e - r * 0.10)
	b.hull([v(-r * 0.10, k0, -r * 0.90), v(-r * 0.10, k0, r * 0.90), v(-r * 0.72, k0, -r * 0.66), v(-r * 0.72, k0, r * 0.66), v(-r * 0.10, k1, -r * (0.55 if tip else 0.88)), v(-r * 0.10, k1, r * (0.55 if tip else 0.88)), v(-r * 0.98, k0 - r * 0.35, -r * 0.55), v(-r * 0.98, k0 - r * 0.35, r * 0.55), v(-r * (0.98 if not tip else 0.90), k1 + r * 0.50, -r * 0.55), v(-r * (0.98 if not tip else 0.90), k1 + r * 0.50, r * 0.55), v(-r * 0.55, k1, -r * 0.50), v(-r * 0.55, k1, r * 0.50)], S.K, 0.0010)
	var ribs := 3 if l > 0.032 else 2
	for i in ribs: b.blk(v(-r * 0.98, lerpf(k0 - r * 0.45, k1 + r * 0.60, (i + 0.5) / ribs), 0), v(r * 0.16, r * 0.20, r * 1.04), S.K, 0.0003)

func thumb(b, j: int, m: Array) -> void:
	var S := Smith; var l: float = R.THUMB_BONE[j]; var r: float = R.THUMB_THICK[j]
	if j == 0:
		b.ball_(Vector3.ZERO, r * 1.22, S.D2, 1.0, 16, 9); b.cyl(v(0, 0, 0), v(0, -l, 0), r * 0.74, S.D, 12)
		var ring := func(y: float, k: float) -> Array: return [v(-r * 0.4 * k, y, -r * 1.02 * k), v(r * 0.62 * k, y, -r * 1.02 * k), v(r * 1.16 * k, y, -r * 0.52 * k), v(r * 1.16 * k, y, r * 0.52 * k), v(r * 0.62 * k, y, r * 1.02 * k), v(-r * 0.4 * k, y, r * 1.02 * k)]
		b.hull(ring.call(-r * 0.86, 0.84) + ring.call(-r * 1.25, 1.0) + ring.call(-l + r * 1.10, 0.98) + ring.call(-l + r * 0.80, 0.84), m, 0.0012); b.cap(v(r * 1.16, -l * 0.52, 0), X, r * 0.26, S.D2)
		b.hull(ring.call(r * 0.98, 0.70) + ring.call(r * 0.52, 1.18) + ring.call(-r * 0.46, 1.24) + ring.call(-r * 0.76, 1.08), m, 0.0014); b.cap(v(r * 1.43, 0, 0), X, r * 0.24, S.D2) # a cup over the ball
	else: phalanx(b, l, r, j, m)

## Palm and the back of the hand, wrist at the origin.
func palm(m: Array, m2: Array, _left: bool) -> RefCounted:
	var S := Smith; var b = S.new(); var oct := func(y: float, xi: float, xo: float, w: float) -> Array: var c := 0.007; return [v(xi + c, y, -w), v(xo - c * 0.5, y, -w + 0.002), v(xo, y, -w + c), v(xo, y, w - c), v(xo - c * 0.5, y, w - 0.002), v(xi + c, y, w), v(xi, y, w - c), v(xi, y, c - w)]
	# wrist: a cross pin in a dark barrel, with a bright cap on either side
	b.cyl(v(0, 0, -0.0225), v(0, 0, 0.0225), 0.0165, S.D2, 20, 0.0016); b.hoop(v(0, 0, -0.012), Z, 0.0176, 0.003, 0.004, S.D, 20, 0.0008); b.hoop(v(0, 0, 0.012), Z, 0.0176, 0.003, 0.004, S.D, 20, 0.0008)
	b.ball_(Vector3.ZERO, 0.0272, S.K, 1.0, 26, 14); for i in 3: b.hoop(v(0, -0.0045 - i * 0.0088, 0), Y, 0.0276 + i * 0.0008, 0.0100, 0.0084, S.U if i % 2 == 0 else S.K, 30, 0.0032) # rubber bellows over it; the other half is the forearm's
	b.hull(oct.call(-0.010, -0.0115, 0.0100, 0.0210) + oct.call(-0.040, -0.0150, 0.0110, 0.0370) + oct.call(-0.086, -0.0135, 0.0105, 0.0455) + oct.call(-0.0955, -0.0070, 0.0085, 0.0450), S.D, 0.0024)
	for i in 4: # knuckle forks
		var k: Vector3 = R.KNUCKLE[i]; b.blk(k + v(-0.001, 0.012, 0), v(0.0160, 0.020, 0.0200), S.D2, 0.0022); for g: float in [-1.0, 1.0]: b.blk(k + v(0.0, 0.002, g * 0.01195), v(0.0150, 0.0180, 0.0022), S.D, 0.0008)
	# armour on the back: a broad plate, a raised spine, and one guard a knuckle
	var f: Transform3D = b.face(v(0.0105, -0.052, 0), X)
	b.ext([u(-0.0395, -0.0190), u(-0.0260, -0.0245), u(0.0260, -0.0290), u(0.0420, -0.0255), u(0.0450, -0.0120), u(0.0360, 0.0190), u(0.0190, 0.0290), u(-0.0190, 0.0290), u(-0.0370, 0.0140)], -0.002, 0.0072, m, 0.0022, f, 0.93)
	b.ext([u(-0.0250, -0.0165), u(0.0290, -0.0200), u(0.0320, -0.0090), u(0.0190, 0.0190), u(-0.0150, 0.0190), u(-0.0270, 0.0040)], 0.0060, 0.0112, m2, 0.0018, f, 0.92)
	b.vents(f * b.at(v(0.0015, 0.0085, 0.0100)), 0.0220, 0.0130, 3); b.ext(b.rect(0.0020, -0.0085, 0.0260, 0.0042, 0.001), 0.0108, 0.0118, S.C, 0.0004, f)
	for q: Vector2 in [u(-0.0310, -0.0140), u(0.0355, -0.0185), u(0.0270, 0.0165), u(-0.0270, 0.0160)]: b.cap(f * v(q.x, q.y, 0.0070), X, 0.0024, S.D2)
	b.seam(f * v(-0.0375, 0.0030, 0.0074), f * v(-0.0268, 0.0040, 0.0074), X, 0.0011); b.seam(f * v(0.0330, -0.0060, 0.0074), f * v(0.0425, -0.0080, 0.0074), X, 0.0011); b.sten(24, f * v(0.0, -0.0170, 0.0108), X, 0.034)
	for i in 4:
		var k: Vector3 = R.KNUCKLE[i]; var w: float = 0.0098 if i < 3 else 0.0090; var g: Transform3D = b.face(k + v(0.0112, 0.0050, 0), v(1, -0.16, 0)); b.ext([u(-w, -0.0098), u(w, -0.0098), u(w, 0.0050), u(w * 0.62, 0.0095), u(-w * 0.62, 0.0095), u(-w, 0.0050)], -0.006, 0.0052, m if i % 2 == 0 else m2, 0.0016, g, 0.84); b.cap(g * v(0, 0.0010, 0.0050), g.basis.z, 0.0021, S.S)
	for i in 4: var z := (i - 1.5) * 0.0095; b.wire([v(0.0100, 0.0060, z * 0.75), v(0.0155, -0.0060, z * 0.9), v(0.0120, -0.0230, z * 1.25)], 0.0021, S.H if i % 2 else S.K, 6, 3)
	# edge of the hand, heel and palm
	b.hull([v(-0.006, -0.030, 0.034), v(0.008, -0.030, 0.034), v(-0.006, -0.030, 0.0405), v(0.007, -0.030, 0.0405), v(-0.007, -0.080, 0.043), v(0.008, -0.080, 0.043), v(-0.006, -0.078, 0.0495), v(0.006, -0.078, 0.0495)], m2, 0.0018); b.hull([v(-0.012, -0.018, 0.004), v(-0.019, -0.026, 0.006), v(-0.012, -0.018, 0.026), v(-0.018, -0.026, 0.026), v(-0.019, -0.058, 0.010), v(-0.018, -0.058, 0.036), v(-0.012, -0.066, 0.008), v(-0.012, -0.066, 0.040)], S.K, 0.0022)
	b.blk(v(-0.0135, -0.080, -0.002), v(0.006, 0.018, 0.078), S.K, 0.0020); b.ball_(R.THUMB, 0.0172, S.D, 1.0, 18, 10); b.hoop(R.THUMB + v(0.002, 0.004, -0.001), v(0.2, 0.6, 0.5).normalized(), 0.0168, 0.0036, 0.007, S.D2, 18, 0.0010)
	return b

func fork(b) -> void: # of the wrist
	var S := Smith
	for g: float in [-1.0, 1.0]:
		b.hull([v(-0.0125, 0.030, g * 0.0235), v(0.0125, 0.030, g * 0.0235), v(-0.0125, 0.030, g * 0.0305), v(0.0125, 0.030, g * 0.0305), v(-0.0120, 0.0, g * 0.0235), v(0.0120, 0.0, g * 0.0235), v(-0.0110, 0.0, g * 0.0295), v(0.0110, 0.0, g * 0.0295), v(-0.006, -0.0125, g * 0.0235), v(0.006, -0.0125, g * 0.0235), v(-0.0055, -0.0120, g * 0.0285), v(0.0055, -0.0120, g * 0.0285)], S.D2, 0.0016)
		b.cyl(v(0, 0, g * 0.0285), v(0, 0, g * 0.0325), 0.0100, S.D, 18, 0.0010); b.cap(v(0, 0, g * 0.0322), Z * g, 0.0056, S.S)

## Forearm, wrist at the origin, elbow up +y, as in the pictures: a rounded shell with a rail along the top, and a broad cuff over a ribbed neck.
## The set changes how it is finished, not how it is held.
const CUT := {"base": 0.94, "scout": 0.88, "stealth": 0.87, "proto": 1.0}
func forearm(kind: String, set_: String, left: bool) -> RefCounted:
	var S := Smith; var b = S.new(); if set_ == "heavy": load("res://dev/forge_%s.gd" % ("mk2" if kind == "xeno" else "loader")).view(b, left); fork(b); return b
	var k: float = CUT[set_]; var sq := 2.2 if set_ == "stealth" else 2.7; fork(b); for i in 4: b.hoop(v(0, 0.0055 + i * 0.0088, 0), Y, 0.0282 + i * 0.0010, 0.0100, 0.0084, S.K if i % 2 == 0 else S.U, 30, 0.0032)
	# the neck: four fat ribs of rubber that run into the cuff
	Bots.boot(b, v(0, 0.030, 0), v(0, 0.012, 0), 0.0245, 0.0200, 2); for i in 4: b.hoop(v(0, 0.036 + i * 0.0105, 0), Y, 0.0250 + i * (0.0400 * k - 0.0250) / 3.0, 0.012, 0.0098, S.K if i % 2 == 0 else S.D2, 28, 0.0034)
	# the shell
	var sh = S.Soft.new([[0.080, 0.0385 * k, -0.0430 * k, 0.0430 * k, sq], [0.110, 0.0435 * k, -0.0490 * k, 0.0490 * k, sq], [0.150, 0.0490 * k, -0.0560 * k, 0.0560 * k, sq], [0.205, 0.0540 * k, -0.0620 * k, 0.0630 * k, sq], [0.255, 0.0530 * k, -0.0610 * k, 0.0630 * k, sq], [0.285, 0.0470 * k, -0.0540 * k, 0.0570 * k, sq]])
	b.body(sh, [0.080, 0.110, 0.150, 0.205, 0.255, 0.285], 24, S.D2); var hide: Array = S.A
	b.shell(sh, [[0.096, -0.5, 0.5], [0.110, -0.5, 0.5], [0.130, -0.5, 0.5], [0.152, -0.5, 0.5], [0.176, -0.5, 0.5], [0.192, -0.5, 0.5]], 44, 0.0040, hide, 0.006, Transform3D.IDENTITY, 0.0020)
	b.shell(sh, [[0.1955, -0.5, 0.5], [0.215, -0.5, 0.5], [0.240, -0.5, 0.5], [0.262, -0.5, 0.5], [0.276, -0.5, 0.5]], 44, 0.0040, hide, 0.006, Transform3D.IDENTITY, 0.0020)
	# the cuff: a thick band with a rounded lip, open to the hand
	var cu = S.Soft.new([[0.044, 0.0465 * k, -0.0520 * k, 0.0520 * k, sq + 0.3], [0.056, 0.0490 * k, -0.0545 * k, 0.0545 * k, sq + 0.3], [0.078, 0.0500 * k, -0.0560 * k, 0.0560 * k, sq + 0.3], [0.098, 0.0480 * k, -0.0545 * k, 0.0545 * k, sq + 0.3]])
	b.shell(cu, [[0.046, -0.5, 0.5], [0.053, -0.5, 0.5], [0.066, -0.5, 0.5], [0.082, -0.5, 0.5], [0.094, -0.5, 0.5]], 48, 0.0050, S.A, 0.011, Transform3D.IDENTITY, 0.0032)
	b.shell(cu, [[0.0958, -0.5, 0.5], [0.0975, -0.5, 0.5]], 40, 0.0006, S.K, 0.004, Transform3D.IDENTITY, 0.0004)
	# lines pressed into it: a tab in the cuff, a hatch in the shell, a split down the side
	var line := func(q: Object, P: Array, t: float, w: float) -> void:
		var L := []
		for i in P.size() - 1:
			var n := maxi(2, int(((P[i + 1] as Vector2) - (P[i] as Vector2)).length() * 60.0) + 2); for j in n: var e: Vector2 = (P[i] as Vector2).lerp(P[i + 1], j / float(n)); L.append(q.at(e.x, e.y) + q.out(e.x, e.y) * t)
		var z: Vector2 = P[-1]; L.append(q.at(z.x, z.y) + q.out(z.x, z.y) * t); b.sweep(L, L.map(func(_e: Vector3) -> float: return w), S.D2[0], S.D2[1], Transform3D.IDENTITY, 5, 1)
	for c: float in [-0.27, 0.16]:
		line.call(cu, [u(c - 0.050, 0.0475), u(c - 0.050, 0.066), u(c - 0.036, 0.073), u(c + 0.030, 0.073), u(c + 0.044, 0.066), u(c + 0.044, 0.0475)], 0.0049, 0.0011)
		line.call(sh, [u(c - 0.045, 0.104), u(c - 0.045, 0.124), u(c - 0.034, 0.130), u(c + 0.040, 0.130), u(c + 0.040, 0.104), u(c - 0.045, 0.104)], 0.0039, 0.0010)
	if set_ != "stealth": line.call(sh, [u(-0.300, 0.130), u(-0.300, 0.158), u(-0.200, 0.168), u(-0.150, 0.190)], 0.0039, 0.0010); line.call(sh, [u(-0.225, 0.198), u(-0.225, 0.230), u(-0.280, 0.240), u(-0.280, 0.270)], 0.0039, 0.0010)
	for e: Array in [[-0.318, 0.0610], [-0.222, 0.0610], [-0.235, 0.1170]]: var o: Transform3D = Bots._on(b, cu if e[1] < 0.09 else sh, e[0], e[1], 0.0049 if e[1] < 0.09 else 0.0039); b.cap(o.origin, o.basis.z, 0.0022, S.D2)
	# the rail: a raised strip from the cuff to the elbow, along what the pilot sees as the upper edge
	var strip: Array = S.A2
	for c: float in [-0.415, 0.085]:
		b.shell(sh, [[0.1000, c - 0.040, c + 0.040], [0.1060, c - 0.048, c + 0.048], [0.150, c - 0.050, c + 0.050], [0.196, c - 0.050, c + 0.050], [0.222, c - 0.060, c + 0.060]], 10, 0.0085, strip, 0.007, Transform3D.IDENTITY, 0.0024)
		b.shell(sh, [[0.2250, c - 0.074, c + 0.074], [0.2320, c - 0.082, c + 0.082], [0.262, c - 0.080, c + 0.080], [0.276, c - 0.066, c + 0.066]], 12, 0.0115, S.A if set_ != "stealth" else strip, 0.009, Transform3D.IDENTITY, 0.0028)
		for y: float in [0.114, 0.188]: var o: Transform3D = Bots._on(b, sh, c, y, 0.0085); b.cap(o.origin, o.basis.z, 0.0026, S.D2)
	var t_: Transform3D = Bots._on(b, sh, -0.18, 0.150, 0.0042); b.paint(b.rect(0, 0, 0.0050, 0.0190), S.C, t_, 0.0004); b.sten(15, (Bots._on(b, sh, -0.205, 0.215, 0.0043) as Transform3D).origin, sh.out(-0.205, 0.215), 0.026)
	match set_:
		"scout": # a range finder let into the cuff
			var o: Transform3D = Bots._on(b, cu, -0.20, 0.070, 0.0040); b.turn([[0.0, 0.0125], [0.0060, 0.0125], [0.0078, 0.0105], [0.0050, 0.0088], [0.0050, 0.0]], S.D2, b.along(o.origin, o * v(0, 0, 1)), 24, 0.0008); b.turn([[0.0052, 0.0], [0.0052, 0.0060], [0.0058, 0.0040], [0.0062, 0.0]].map(func(q: Array) -> Array: return q), S.G, b.along(o.origin, o * v(0, 0, 1)), 18, 0.0)
		"stealth": # one line of light along the side
			line.call(sh, [u(-0.255, 0.112), u(-0.255, 0.182)], 0.0038, 0.0013); line.call(sh, [u(-0.255, 0.202), u(-0.255, 0.262)], 0.0038, 0.0013)
		"proto": # its wiring runs outside, clipped down
			for i in 3:
				var L := []; for j in 9: var y := lerpf(0.106, 0.276, j / 8.0); var c := -0.150 + i * 0.026; L.append(sh.at(c, y) + sh.out(c, y) * (0.0080 + 0.0016 * sin(j * 1.9 + i)))
				b.wire(L, 0.0044, [S.mt("7a2a26", 0.0, 0.45), S.K, S.H][i], 8, 3)
			for y: float in [0.122, 0.180, 0.240]: b.shell(sh, [[y - 0.005, -0.185, -0.065], [y + 0.005, -0.185, -0.065]], 10, 0.0145, S.D, 0.012, Transform3D.IDENTITY, 0.0014)
	return b

# ---------------------------------------------------------------- how they hold things
## Axis of the grip, trigger, and the forend, per weapon. post: held like a pistol grip. fore: from below. top: a carrying handle.
const TRIG := {"rifle": 0.041, "shotgun": 0.041, "sniper": 0.050, "lmg": 0.042, "smg": 0.013, "xeno_rifle": 0.031, "xeno_shotgun": 0.054, "xeno_sniper": 0.033, "xeno_lmg": 0.034, "xeno_smg": 0.002, "xeno_pistol": -0.006, "xeno_machpistol": -0.015, "xeno_magnum": -0.016, "pistol": -0.010, "machpistol": -0.010, "magnum": -0.014, "missile": 0.006, "minigun": 0.060, "coil": 0.030, "pulse": 0.032, "thermal": 0.028, "chrono": 0.040, "gravity": 0.030}
const LEFT := {"missile": "post", "smg": "post", "machpistol": "cup", "gravity": "fore", "pistol": "cup", "magnum": "cup"}
const MAG := {"rifle": [Vector3(0, -0.118, -0.082), 0.19], "shotgun": [Vector3(0, -0.020, -0.020), 0.0], "sniper": [Vector3(0, -0.076, -0.067), 0.03], "lmg": [Vector3(0, -0.130, -0.066), 0.0], "smg": [Vector3(0, -0.130, -0.110), 0.20], "pistol": [Vector3(0, -0.130, 0.072), 0.22], "machpistol": [Vector3(0, -0.150, 0.072), 0.22], "magnum": [Vector3(0, -0.150, 0.082), 0.24]}
const XMAG := {"xeno_rifle": [Vector3(0, -0.028, -0.102), 0.0], "xeno_shotgun": [Vector3(0, -0.044, -0.074), 0.0], "xeno_sniper": [Vector3(0, -0.060, -0.085), 0.0], "xeno_smg": [Vector3(0, -0.027, -0.133), 0.0], "xeno_pistol": [Vector3(0, -0.100, 0.045), 0.12], "xeno_machpistol": [Vector3(0, -0.075, -0.075), -0.30], "xeno_magnum": [Vector3(0, -0.112, 0.045), 0.12]}
var tri: TriangleMesh
func hit(a: Vector3, d: Vector3) -> bool: var h := tri.intersect_segment(a, a + d); return not h.is_empty()
func frame(back: Vector3, z: Vector3, left: bool) -> Basis: # the hand's axes in the gun's space
	z = z.normalized(); var x := (back - z * back.dot(z)).normalized() * (-1.0 if left else 1.0); return Basis(x, z.cross(x), z)
## Moves a palm in along its own normal until it touches, then shuts each finger, joint by joint, until it does.
func seize(b: Basis, at: Vector3, left: bool, thumb_: Array, skip_index := false, far := 0.07) -> Array:
	var s := -1.0 if left else 1.0; var out := b.x * s; var o := at - b * v(-0.0190 * s, -0.062, 0.0); var k := far
	while k > -0.03:
		var stop := false
		for y: float in [-0.036, -0.055, -0.078]: for z: float in [-0.028, -0.010, 0.010, 0.030]: if hit(o + out * k + b * v(0, y, z), -out * 0.0205): stop = true
		if stop: break
		k -= 0.001
	o += out * k; var H := Transform3D(b, o); var P := {f = PackedFloat32Array(), t = Quaternion.IDENTITY, tb = Vector2.ZERO}; P.f.resize(16); for i in 4: P.f[i * 4] = [-0.05, -0.015, 0.02, 0.07][i]; P.f[i * 4 + 1] = -0.25
	var inv := b.inverse(); var d: Vector3 = inv * (thumb_[0] as Vector3); var bk: Vector3 = inv * (thumb_[1] as Vector3); if left: d.x = -d.x; bk.x = -bk.x
	P.t = R.thumb_dir(d, bk)
	for f in 5:
		if f == 0 and skip_index: P.f[1] = 0.35; P.f[2] = 0.75; P.f[3] = 0.45; continue
		for j in 3:
			if f == 4 and j == 0: continue
			var top: float = [1.45, 1.80, 1.25][j] if f < 4 else [0.0, 1.25, 1.2][j]; var bent := 0.0
			while not touches(H, P, f, j, left):
				bent += 0.04; if f < 4: P.f[f * 4 + 1 + j] += 0.04
				elif j == 1: P.tb.x += 0.04
				else: P.tb.y += 0.04
				if bent > top: break
	return [H, P]
func world(H: Transform3D, P: Dictionary, left: bool) -> Array[Transform3D]:
	var j: Array[Transform3D] = R.joints(P); var o: Array[Transform3D] = []
	for i in 15: var l: Transform3D = R.flip(j[i]) if left else j[i]; o.append((H if i % 3 == 0 else o[i - 1]) * l)
	return o
func touches(H: Transform3D, P: Dictionary, f: int, j: int, left: bool) -> bool:
	var s := -1.0 if left else 1.0; var W := world(H, P, left); var r: float = R.THICK[j] if f < 4 else R.THUMB_THICK[j]
	for q in range(j, 3): # the bones beyond this joint swing with it
		var t: Transform3D = W[f * 3 + q]; var l: float = R.BONE[f][q] if f < 4 else R.THUMB_BONE[q]
		for a: float in [0.35, 0.65, 0.95]:
			for z: float in [-0.5, 0.5]:
				var c := t * v(0, -l * a, z * r); if hit(c, -t.basis.x * s * r * 0.98): return q == j or hit(c, -t.basis.x * s * r * 0.5)
	return false
## Lays the forefinger's pad on the trigger.
func trigger(H: Transform3D, P: Dictionary, at: Vector3) -> void:
	var best := 1e9; var keep := []
	for sp in 7: for a0 in 12: for a1 in 14: for a2 in 7:
		P.f[0] = -0.36 + sp * 0.10; P.f[1] = a0 * 0.11; P.f[2] = a1 * 0.12; P.f[3] = 0.1 + a2 * 0.13; var j: Array[Transform3D] = R.joints(P); var a := H * j[0]; var b := a * j[1]; var c := b * j[2]; var pad := c * v(-0.0050, -0.0190, 0); var e := pad.distance_to(at) + absf(P.f[2] - P.f[3] * 1.5) * 0.0012
		if e < best:
			var inside := false
			for q: Array in [[a, 0.046], [b, 0.030], [c, 0.012]]: for k: float in [0.4, 0.9]: if hit(q[0] * v(0.012, -q[1] * k, 0), -q[0].basis.x * 0.0145): inside = true
			if inside: e += 0.006
			if e < best: best = e; keep = [P.f[0], P.f[1], P.f[2], P.f[3]]
	for i in 4: P.f[i] = keep[i]
	print("    trigger missed by %.1f mm" % (best * 1000.0))
func lean_of(m: ArrayMesh, g: Vector3) -> float:
	var c := [Vector2.ZERO, Vector2.ZERO]; var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in 2: var lo := 1e9; var hi := -1e9; var y := -0.045 - i * 0.045; for p in vs: if absf(p.y - y) < 0.008 and absf(p.x) < 0.020 and absf(p.z - g.z - i * 0.012) < 0.042: lo = minf(lo, p.z); hi = maxf(hi, p.z); c[i] = Vector2(lo, hi)
	return clampf((c[1].x + c[1].y - c[0].x - c[0].y) * 0.5 / 0.045, 0.0, 0.42)
func posed(H: Transform3D, P: Dictionary, m: ArrayMesh) -> PackedVector3Array: # the other hand, as something to hold on to
	var ar := m.surface_get_arrays(0); var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var W := world(H, P, false); var o := PackedVector3Array()
	for i: int in ar[Mesh.ARRAY_INDEX]: var k := bo[i * 4]; o.append(Vector3.ZERO if k == 0 else (H if k == 1 else W[k - 2]) * vs[i])
	return o
func txt(H: Transform3D, P: Dictionary) -> String:
	var q := H.basis.get_rotation_quaternion(); var f := []; for x: float in P.f: f.append("%.2f" % x)
	return "{o = Vector3(%.4f, %.4f, %.4f), q = Quaternion(%.4f, %.4f, %.4f, %.4f), f = [%s], t = Quaternion(%.4f, %.4f, %.4f, %.4f), tb = Vector2(%.2f, %.2f)}" % [H.origin.x, H.origin.y, H.origin.z, q.x, q.y, q.z, q.w, ", ".join(f), P.t.x, P.t.y, P.t.z, P.t.w, P.tb.x, P.tb.y]
## A fist round a straight handle of this radius along z, its head toward -z: the handle lies across the palm, a little aslant, every finger goes round it
## until it can't, joint by joint, and the thumb comes over from the other side, next to the forefinger. [the hand in the handle's space, its pose]
const SLANT := 0.24
func clench(rad: float, left: bool) -> Array:
	var cx := -0.0160 - rad; var f := []; var cy := func(z: float) -> float: return -0.0770 + tan(SLANT) * z
	for i in 4:
		var p := Vector2(R.KNUCKLE[i].x, R.KNUCKLE[i].y); var c := Vector2(cx, cy.call(R.KNUCKLE[i].z)); var was := 0.0; f.append(0.0)
		for j in 3:
			var far: float = rad + R.THICK[j] * (1.0 if i < 3 else 0.92) - 0.0012; var d := c - p; var a := atan2(d.y, -d.x) + acos(clampf(far / d.length(), -1.0, 1.0)); a = clampf(a, was, was + (1.62 if j else 1.35)); f.append(a - was); was = a; p += Vector2(-sin(a), -cos(a)) * float(R.BONE[i][j])
	var p := Vector2(R.THUMB.x, R.THUMB.y); var c := Vector2(cx, cy.call(-0.048)); var b := []
	for j in 3: var d := c - p; var a := atan2(d.x, -d.y) + acos(clampf((rad + R.THUMB_THICK[j] - 0.0010) / d.length(), -1.0, 1.0)); a = clampf(a, b[-1] if j else -0.4, b[-1] + 1.3 if j else 1.2); b.append(a); p += Vector2(-cos(a), -sin(a)) * float(R.THUMB_BONE[j])
	var t: Quaternion = R.thumb_dir(v(-cos(b[0]), -sin(b[0]), -0.25), v(-sin(b[0]), cos(b[0]), 0)); var B := Basis(X, SLANT); var H := Transform3D(B, -(B * v(cx, cy.call(0.0), 0)))
	print("    clench %.4f  fingers %s  thumb %s" % [rad, f.map(func(q: float) -> float: return snappedf(q, 0.01)), b.map(func(q: float) -> float: return snappedf(q, 0.01))])
	if left: H = R.flip(H)
	return [H, R.pose(f, t, Vector2(b[1] - b[0], b[2] - b[1]))]
## The same fists for whoever is seen from outside: models/SK_Bot_<Kind><Set>_grip_l/r.res, the wrist at the origin.
func grips() -> void:
	var Fo: Object = load("res://dev/forge.gd").new()
	for kind: String in M.KINDS: for set_: String in M.SETS: for left: bool in [false, true]:
		var id := "SK_Bot_%s%s_" % [kind.capitalize(), set_.capitalize()]; var m: ArrayMesh = load("res://models/%sview_%s.res" % [id, "l" if left else "r"]); var a := m.surface_get_arrays(0); var W := world(Transform3D(), clench(0.0255, left)[1], left); var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]; var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var I := PackedInt32Array(); var src: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in V.size(): var k := bo[i * 4]; if k > 1: V[i] = W[k - 2] * V[i]; N[i] = W[k - 2].basis * N[i]
		for i in range(0, src.size(), 3): if bo[src[i] * 4] > 0: I.append_array([src[i], src[i + 1], src[i + 2]])
		a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = I; a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; a[Mesh.ARRAY_TANGENT] = null
		var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var st := SurfaceTool.new(); st.create_from(o, 0); st.deindex(); st.index(); o = Fo.thin(st.commit(), 3200)
		ResourceSaver.save(o, "res://models/%sgrip_%s.res" % [id, "l" if left else "r"], ResourceSaver.FLAG_COMPRESS); print("GRIP %s%s %d of %d triangles" % [id, "l" if left else "r", o.surface_get_array_index_len(0) / 3, I.size() / 3])
	Fo.free()

func holds() -> void:
	var Mv: GDScript = load("res://src/moves.gd")
	var out := "class_name Holds\n## Where the pilot's hands go on each weapon and how the fingers lie. Written by dev/forge_view.gd, which closes them on the real models. Do not edit.\n## o, q: the wrist in the weapon's space. f, t, tb: see Arm.pose().\nconst R := {\n"; var ls := ""; var ms := ""; var hand: ArrayMesh = load("res://models/SK_Bot_AnthroBase_view_r.res")
	for id: String in M.GUNS:
		var m: ArrayMesh = M.gun(id); if m == null: continue
		var own: String = id; id = id.trim_prefix("xeno_"); tri = m.generate_triangle_mesh(); var g: Dictionary = M.GUNS[own]; print(own)
		if id in ["mallet", "sword", "hammer"]:
			var zr := 0.10; var zl := -0.17; if Mv.GRIP.has(own): zr = Mv.GRIP[own][0]; zl = Mv.GRIP[own][1] # held anywhere along it, so what is kept is measured from the middle of the handle
			var rad: float = {"hammer": 0.0232}.get(own, 0.0270); var g1 := clench(rad, false); var g2 := clench(rad, true); g1[0].origin.z += zr; g2[0].origin.z += zl
			out += "\t%s = %s,\n" % [own, txt(g1[0], g1[1])]; ls += "\t%s = %s,\n" % [own, txt(g2[0], g2[1])]; continue
		var lean := lean_of(m, g.grip); var down := v(0, -1, lean).normalized(); var behind := v(0, lean, 1).normalized(); print("    lean %.2f" % lean)
		var back := X * cos(0.42) + behind * sin(0.42); var r := seize(frame(back, down, false), g.grip + down * 0.004, false, [v(-0.93, 0.02, -0.36), v(-0.30, 0.55, 0.78)], true)
		trigger(r[0], r[1], v(0.001, -0.026, TRIG.get(own, TRIG.get(id, g.grip.z - 0.07)))); out += "\t%s = %s,\n" % [own, txt(r[0], r[1])]
		var how: String = LEFT.get(own, LEFT.get(id, "fore")); var l := []
		match how:
			"fore": l = seize(frame(v(0.16, -0.98, 0.0), v(0.52, -0.16, 0.84), true), v(-0.02, -0.095, -0.165) if id == "minigun" else g.fore, true, [v(-0.10, 0.50, -0.86), v(-0.96, 0.10, 0.10)])
			"post": l = seize(frame(v(-0.90, 0, 0.42), v(0, -1, 0.06), true), g.fore, true, [v(0.80, 0.05, -0.55), v(0.35, 0.50, 0.80)])
			"top": l = seize(frame(v(-0.96, 0.28, 0), v(0, 0, 1), true), v(0, 0.146, -0.02), true, [v(0.55, -0.55, -0.6), v(-0.2, 0.8, -0.5)])
			"cup":
				var P2: PackedVector3Array = posed(r[0], r[1], hand); P2.append_array(tri.get_faces() if tri.has_method("get_faces") else m.get_faces()); tri = TriangleMesh.new(); tri.create_from_faces(P2)
				l = seize(frame(v(-0.93, -0.10, 0.34), v(0, -1, 0.30), true), g.grip + v(0, -0.018, -0.010), true, [v(0.10, 0.30, -0.95), v(-0.95, 0.30, 0.0)])
		ls += "\t%s = %s,\n" % [own, txt(l[0], l[1])]
		if MAG.has(id):
			tri = m.generate_triangle_mesh(); var q: Array = XMAG.get(own, MAG[id]); var a := v(0, -1, -q[1]).normalized(); var h: Array = seize(frame(v(-0.90, 0, -0.42), a, true), q[0], true, [v(0.75, 0.10, 0.65), v(0.30, 0.60, 0.70)]) if id != "lmg" else seize(frame(v(-0.35, -0.93, 0.0), v(0.35, 0, 1), true), v(0, -0.148, -0.0755) if own == id else v(0, -0.150, -0.068), true, [v(-0.2, 0.75, -0.6), v(-0.9, -0.1, -0.2)])
			ms += "\t%s = %s,\n" % [own, txt(h[0], h[1])]
	out += "}\nconst L := {\n" + ls + "}\n## The left hand on the magazine.\nconst M := {\n" + ms + "}\n"
	var fl := FileAccess.open("res://src/holds.gd", FileAccess.WRITE); fl.store_string(out); fl.close(); print("HOLDS written")
