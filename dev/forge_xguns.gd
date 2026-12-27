extends RefCounted
## Dev only: the Xenobots' eight guns, grown rather than built: a hide of the first paint in overlapping scales over dark flesh of the
## second, holes where a stock would be solid, eyes along the flanks, and a block of teal ammunition under the belly. Every one is held, aimed
## and fired from the same places as its human counterpart (Models.GUNS). Metres, muzzle toward -z. See dev/forge.gd.
const Smith := preload("res://dev/smith.gd")
const F := Vector3.FORWARD
const Z := Vector3.BACK
const X := Vector3.RIGHT
const Y := Vector3.UP
const GG := [-1.0, 1.0]
const I := Transform3D.IDENTITY
const LIST := ["rifle", "shotgun", "sniper", "lmg", "smg", "pistol", "magnum", "machpistol"]
## Lying down: a Soft shape's sections run forward: [distance ahead, half width, underside, top, squareness]. u 0 is the belly, 0.5 the back.
const LAST := Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
static var A: Array = Smith.A; static var A2: Array = Smith.A2; static var B: Array = Smith.B; static var G: Array = Smith.G; static var D: Array = Smith.D; static var D2: Array = Smith.D2; static var K: Array = Smith.K; static var S: Array = Smith.S
static var HORN: Array = Smith.mt("2b2830", 0.35, 0.30)
static var SINEW: Array = Smith.mt("4a3a4c", 0.0, 0.55)
static var GEM: Array = Smith.mt("2c3fa8", 0.45, 0.10)      # the iris of an eye, polished
static var HOLE: Array = Smith.mt("050506", 0.0, 0.9)
static var AMMO: Array = Smith.mt("0a9c80", 0.0, 0.5, 3) # the same teal on every one of them
static var VIOLET: Array = Smith.mt("7a24e8", 0.0, 0.5, 3)
static func v(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
static func u(x: float, y: float) -> Vector2: return Vector2(x, y)
static func make(id: String) -> RefCounted: var b = Smith.new(); Callable(load("res://dev/forge_xguns.gd"), "_" + id).call(b); return b

# ---- what they are all grown from
static func horn(b, P: Array, R: Array, m: Array, segs := 12, flat := 1.0) -> void: b.sweep(P, R, m[0], m[1], I, segs, 4, flat)
static func core(b, Q, m: Array, n := 24, nu := 26) -> void: var a: float = Q.s[0][0]; var c: float = Q.s[-1][0]; b.body(Q, range(n + 1).map(func(i: int) -> float: return lerpf(a, c, 0.5 - 0.5 * cos(PI * i / n))), nu, m, LAST)
## A scale: rounded at f0, running to a point at f1. mid, half: where it sits round the body, in turns.
static func scale(b, Q, f0: float, f1: float, mid: float, half: float, t: float, m: Array, nu := 16, sharp := 0.16) -> void:
	var V := []; for e: Array in [[0.0, 0.62], [0.05, 0.88], [0.22, 1.0], [0.50, 0.94], [0.76, 0.66], [0.93, 0.34], [1.0, sharp]]: var w: float = half * e[1]; V.append([lerpf(f0, f1, e[0]), mid - w, mid + w])
	if f1 < f0: V.reverse()
	b.shell(Q, V, nu, t, m, 0.007, LAST, 0.0026)
static func almond(l: float, h: float) -> Array: return range(18).map(func(i: int) -> Vector2: var a := i * TAU / 18; return u(sin(a) * pow(absf(sin(a)), 0.30) * h, cos(a) * l))
## An eye in the flank: dark lid, lit iris, a slit across it.
static func eye(b, Q, uu: float, f: float, l: float, h: float, t: float, m := G) -> void:
	var o: Vector3 = Q.out(uu, f); var fr: Transform3D = LAST * b.face(Q.at(uu, f) + o * t, o); eye_at(b, fr, l, h, m)
static func eye_at(b, fr: Transform3D, l: float, h: float, m := G) -> void:
	b.ext(almond(l * 1.26, h * 1.62), -0.004, 0.0014, HORN, 0.0010, fr, 0.96); b.ext(almond(l, h), 0.0, 0.0024, GEM, 0.0009, fr, 0.86); b.ext(almond(l * 0.66, h * 0.34), 0.0020, 0.0029, m, 0.0, fr); b.ext(almond(l * 0.30, h * 0.10), 0.0026, 0.0032, HOLE, 0.0, fr)
static func spots(b, Q, uu: float, P: Array, r: float, t: float, m := VIOLET) -> void: for f: float in P: var o: Vector3 = Q.out(uu, f); b.ext(range(10).map(func(k: int) -> Vector2: return u(cos(k * TAU / 10), sin(k * TAU / 10)) * r), -0.002, 0.0011, m, 0.0002, LAST * b.face(Q.at(uu, f) + o * t, o))
## Pistol grip, trigger and a guard that grows out of the belly.
static func grip(b, z: float, z0: float, z1: float, y := -0.052, l := 0.112, w := 0.0215) -> void:
	b.sweep([v(0, 0.012, z - 0.014), v(0, -0.018, z - 0.006), v(0, -l * 0.55, z + 0.014), v(0, -l, z + 0.036), v(0, -l - 0.012, z + 0.046)], [w * 1.10, w * 1.04, w * 0.98, w * 1.06, w * 0.5], B[0], B[1], I, 16, 4, 0.66)
	for g: float in GG:
		horn(b, [v(g * 0.0110, -0.006, z - 0.012), v(g * 0.0145, -l * 0.35, z + 0.006), v(g * 0.0142, -l * 0.70, z + 0.020), v(g * 0.0100, -l * 1.0, z + 0.034)], [0.0030, 0.0130, 0.0125, 0.0020], A, 10, 0.30); for i in 4: b.ext(b.rect(0, 0, 0.014 - i * 0.0012, 0.0022, 0.0008), 0.0, 0.0008, HOLE, 0.0, b.face(v(g * 0.0182, -l * 0.36 - i * 0.0100, z + 0.005 + i * 0.0036), X * g, v(0, 1, -0.32)))
	horn(b, [v(0, 0.004, z0 - 0.014), v(0, y * 0.62, z0 + 0.000), v(0, y * 1.02, z0 + 0.026), v(0, y * 1.04, z1 - 0.022), v(0, y * 0.70, z1 + 0.010)], [0.0088, 0.0066, 0.0052, 0.0054, 0.0080], A, 11, 0.85)
	var m := (z0 + z1) / 2 + 0.004; horn(b, [v(0, 0.000, m + 0.002), v(0, y * 0.35, m - 0.006), v(0, y * 0.80, m - 0.001)], [0.0048, 0.0042, 0.0014], S, 9)
## The ammunition: a block of lit resin between two rows of teeth. It comes out when reloading.
static func ammo(b, p: Vector3, size: Vector3, lean := 0.0) -> void:
	var q: int = b.v.size(); var f := Transform3D(Basis(X, lean), p); b.ext(b.rect(0, 0, size.z * 0.90, size.y * 0.88, size.y * 0.24), -size.x * 0.44, size.x * 0.44, AMMO, 0.0030, f * Transform3D(Basis(Y, PI / 2), Vector3.ZERO)); for e: float in GG: b.ext(b.rect(0, 0, size.x * 1.04, size.y * 0.30, size.y * 0.12), -size.z * 0.5, size.z * 0.5, B, 0.0035, f * Transform3D(Basis(), v(0, e * size.y * 0.42, 0)))
	for g: float in GG:
		for i in 3: var z := (i - 1) * size.z * 0.30; var a := [v(g * size.x * 0.42, -size.y * 0.52, z), v(g * size.x * 0.60, -size.y * 0.28, z), v(g * size.x * 0.60, size.y * 0.06, z), v(g * size.x * 0.48, size.y * 0.30, z)].map(func(w: Vector3) -> Vector3: return f * w); horn(b, a, [0.0050, 0.0046, 0.0032, 0.0005], A, 9, 0.8)
	b.tag(q, 1)
static func mouth(b, y: float, z: float, r: float, m := G) -> void: b.hoop(v(0, y, z + 0.006), Z, r * 1.62, r * 0.60, 0.014, HORN, 22, 0.0014); b.hoop(v(0, y, z + 0.001), Z, r * 1.22, r * 0.20, 0.0016, m, 22, 0.0); b.cyl(v(0, y, z + 0.002), v(0, y, z + 0.0002), r * 1.02, HOLE, 18, 0.0)
## A level pad on the back, for a sight to bite into.
static func pad(b, y: float, z0: float, z1: float, w := 0.0095) -> void:
	b.ext(b.rect(0, y - 0.0050, w * 2.0, 0.0100, 0.0035), minf(z0, z1), maxf(z0, z1), HORN, 0.0014); var n := int(absf(z1 - z0) / 0.017)
	for i in n: b.ext(b.rect(0, 0, w * 1.5, 0.0042, 0.0014), -0.0010, 0.0006, D2, 0.0004, b.face(v(0, y, minf(z0, z1) + (i + 0.5) * absf(z1 - z0) / n), Y, F))
## Stock: a comb and a lower spar joined by ribs, so that it is mostly holes. ribs: where each one stands, from the grip back.
static func stock(b, z0: float, y0: float, z1: float, yt: float, yb: float, low: Vector3, ribs: Array, k := 1.0) -> void:
	var top := [v(0, y0, z0), v(0, lerpf(y0, yt, 0.35) + 0.004, lerpf(z0, z1, 0.35)), v(0, yt + 0.004, lerpf(z0, z1, 0.75)), v(0, yt - 0.004, z1 - 0.004)]; var bot := [low, v(0, lerpf(low.y, yb, 0.45) - 0.006, lerpf(low.z, z1, 0.40)), v(0, yb + 0.004, z1 - 0.036), v(0, yb, z1 - 0.004)]
	horn(b, top, [0.0185 * k, 0.0150 * k, 0.0165 * k, 0.0150 * k], A, 16, 1.36); horn(b, bot, [0.0125 * k, 0.0110 * k, 0.0135 * k, 0.0120 * k], A, 14, 1.30)
	for g: float in GG: horn(b, [v(g * 0.0120 * k, y0 - 0.012, z0 + 0.010), v(g * 0.0125 * k, lerpf(y0, yt, 0.4) - 0.016, lerpf(z0, z1, 0.40)), v(g * 0.0120 * k, yt - 0.016, lerpf(z0, z1, 0.80))], [0.0010, 0.0085 * k, 0.0010], B, 9, 0.8) # flesh along the underside of the comb
	b.sweep([v(0, yt + 0.006, z1 - 0.010), v(0, lerpf(yt, yb, 0.33), z1 - 0.002), v(0, lerpf(yt, yb, 0.70), z1 + 0.002), v(0, yb - 0.006, z1 - 0.008)], [0.0230 * k, 0.0270 * k, 0.0240 * k, 0.0140 * k], A2[0], A2[1], I, 16, 4, 0.60)
	b.sweep([v(0, yt + 0.004, z1 + 0.006), v(0, lerpf(yt, yb, 0.33), z1 + 0.016), v(0, lerpf(yt, yb, 0.70), z1 + 0.018), v(0, yb - 0.004, z1 + 0.004)], [0.0120 * k, 0.0150 * k, 0.0140 * k, 0.0070 * k], K[0], K[1], I, 12, 4, 0.95)
	for r: float in ribs:
		var a: Vector3 = b._cat(top[0], top[1], top[2], top[3], clampf((r - 0.35) / 0.40, 0.0, 1.0)) if r > 0.35 else (top[0] as Vector3).lerp(top[1], r / 0.35); var c: Vector3 = b._cat(bot[0], bot[1], bot[2], bot[3], clampf((r - 0.30) / 0.5, 0.0, 1.0)); horn(b, [a + v(0, 0, 0.010), a.lerp(c, 0.22), a.lerp(c, 0.50) + v(0, 0, -0.010), a.lerp(c, 0.80) + v(0, 0, -0.004), c + v(0, 0, 0.012)], [0.0260 * k, 0.0145 * k, 0.0098 * k, 0.0130 * k, 0.0240 * k], A2, 12, 0.62)
	for g: float in GG: horn(b, [v(g * 0.0135 * k, y0 + 0.006, z0 + 0.004), v(g * 0.0165 * k, lerpf(y0, yt, 0.5) + 0.012, lerpf(z0, z1, 0.42)), v(g * 0.0125 * k, yt + 0.012, lerpf(z0, z1, 0.88))], [0.0010, 0.0062 * k, 0.0006], B, 9, 0.5)

# ---------------------------------------------------------------- the rack
static func _rifle(b) -> void: # XA-6 Marrow: a long spearhead
	var Q = Smith.Soft.new([[-0.165, 0.010, 0.028, 0.060, 2.1], [-0.120, 0.0185, 0.006, 0.070, 2.3], [-0.040, 0.0250, -0.014, 0.0745, 2.5], [0.060, 0.0275, -0.018, 0.0745, 2.5], [0.170, 0.0270, -0.018, 0.0735, 2.4], [0.280, 0.0245, -0.016, 0.0720, 2.3], [0.370, 0.0205, -0.008, 0.0680, 2.2], [0.450, 0.0150, 0.006, 0.0540, 2.1], [0.520, 0.0085, 0.018, 0.0420, 2.0]]); core(b, Q, B)
	scale(b, Q, -0.140, 0.120, 0.5, 0.315, 0.0050, A); scale(b, Q, 0.040, 0.330, 0.5, 0.300, 0.0036, A2); scale(b, Q, 0.230, 0.515, 0.5, 0.300, 0.0024, A); pad(b, 0.0780, 0.086, -0.056); pad(b, 0.0780, -0.312, -0.348)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.235, 0.012, 0.030, 0.0088, 0.0052); eye(b, Q, 0.5 - g * 0.235, 0.138, 0.024, 0.0072, 0.0038); eye(b, Q, 0.5 - g * 0.230, 0.232, 0.018, 0.0056, 0.0038); eye(b, Q, 0.5 - g * 0.225, 0.352, 0.014, 0.0046, 0.0026)
		horn(b, [v(g * 0.0150, -0.012, -0.060), v(g * 0.0215, -0.020, -0.160), v(g * 0.0190, -0.018, -0.280), v(g * 0.0125, 0.002, -0.420), v(g * 0.0100, 0.022, -0.560), v(g * 0.0050, 0.030, -0.624)], [0.0020, 0.0105, 0.0100, 0.0080, 0.0050, 0.0006], A, 12, 0.62) # the lower jaw
		b.wire([v(g * 0.0235, 0.004, 0.090), v(g * 0.0285, -0.004, 0.010), v(g * 0.0280, 0.000, -0.110), v(g * 0.0225, 0.004, -0.230)], [0.0030, 0.0044, 0.0040, 0.0020], SINEW, 8, 4)
	horn(b, [v(0, 0.058, -0.440), v(0, 0.052, -0.500), v(0, 0.045, -0.570), v(0, 0.036, -0.640)], [0.0090, 0.0085, 0.0060, 0.0006], A, 12, 0.70); b.cyl(v(0, 0.030, -0.440), v(0, 0.030, -0.590), 0.0092, D2, 16, 0.001, 0.0076); for i in 4: b.hoop(v(0, 0.030, -0.500 - i * 0.016), Z, 0.0112 - i * 0.0004, 0.003, 0.005, HORN, 16, 0.0008)
	mouth(b, 0.030, -0.594, 0.0064); stock(b, 0.128, 0.046, 0.336, 0.050, -0.078, v(0, -0.104, 0.124), [0.26, 0.64]); grip(b, 0.082, -0.030, 0.076); ammo(b, v(0, -0.044, -0.078), v(0.038, 0.050, 0.082))
	for i in 3: horn(b, [v(0, -0.010, -0.150 - i * 0.052), v(0, -0.024, -0.162 - i * 0.052), v(0, -0.026, -0.186 - i * 0.052)], [0.0100, 0.0075, 0.0008], A2, 10, 1.25)
static func _shotgun(b) -> void: # XC-14 Maw: all jaw
	var Q = Smith.Soft.new([[-0.160, 0.012, 0.022, 0.062, 2.1], [-0.110, 0.0220, 0.000, 0.0740, 2.3], [-0.030, 0.0290, -0.020, 0.0775, 2.5], [0.080, 0.0310, -0.034, 0.0775, 2.5], [0.190, 0.0310, -0.050, 0.0770, 2.4], [0.290, 0.0300, -0.052, 0.0750, 2.3], [0.360, 0.0270, -0.042, 0.0720, 2.2], [0.410, 0.0225, -0.026, 0.0640, 2.1]]); core(b, Q, B, 24, 28)
	scale(b, Q, -0.135, 0.130, 0.5, 0.320, 0.0056, A, 18); scale(b, Q, 0.050, 0.300, 0.5, 0.310, 0.0040, A2, 18); scale(b, Q, 0.200, 0.455, 0.5, 0.300, 0.0026, A, 18); scale(b, Q, 0.120, 0.400, 0.0, 0.170, 0.0040, A, 16); pad(b, 0.0800, 0.086, -0.046); pad(b, 0.0800, -0.272, -0.308)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.240, 0.030, 0.036, 0.0110, 0.0058); eye(b, Q, 0.5 - g * 0.240, 0.250, 0.020, 0.0064, 0.0042)
		horn(b, [v(g * 0.0180, 0.052, -0.340), v(g * 0.0270, 0.050, -0.400), v(g * 0.0240, 0.046, -0.456), v(g * 0.0100, 0.040, -0.512)], [0.0110, 0.0110, 0.0080, 0.0007], A, 12, 0.60); horn(b, [v(g * 0.0170, -0.034, -0.320), v(g * 0.0250, -0.034, -0.390), v(g * 0.0210, -0.020, -0.450), v(g * 0.0080, -0.002, -0.500)], [0.0120, 0.0120, 0.0085, 0.0007], A, 12, 0.60) # four jaws
		for i in 4: horn(b, [v(g * (0.0250 - i * 0.0028), 0.036, -0.418 - i * 0.017), v(g * (0.0235 - i * 0.0030), 0.026 - i * 0.001, -0.422 - i * 0.017)], [0.0036, 0.0004], HORN, 7); horn(b, [v(g * (0.0240 - i * 0.0034), -0.018 + i * 0.003, -0.414 - i * 0.017), v(g * (0.0225 - i * 0.0036), -0.006 + i * 0.003, -0.418 - i * 0.017)], [0.0036, 0.0004], HORN, 7)
		b.wire([v(g * 0.0270, 0.000, 0.090), v(g * 0.0320, -0.012, 0.000), v(g * 0.0330, -0.014, -0.120), v(g * 0.0300, -0.010, -0.250), v(g * 0.0240, -0.004, -0.350)], [0.0030, 0.0050, 0.0050, 0.0044, 0.0026], SINEW, 8, 4)
		for i in 5: b.ext(almond(0.0125, 0.0028), 0.0, 0.0012, HOLE, 0.0, LAST * b.face(Q.at(0.5 - g * 0.13, 0.140 + i * 0.030) + Q.out(0.5 - g * 0.13, 0.140) * 0.0044, Q.out(0.5 - g * 0.13, 0.140 + i * 0.030), v(0.55 * g, 1, 0))) # gills
	b.cyl(v(0, 0.030, -0.380), v(0, 0.030, -0.440), 0.0165, D2, 22, 0.002); mouth(b, 0.030, -0.446, 0.0118); horn(b, [v(0, 0.076, -0.330), v(0, 0.086, -0.385), v(0, 0.082, -0.440), v(0, 0.070, -0.492)], [0.0080, 0.0100, 0.0065, 0.0006], A2, 11, 0.8)
	for i in 5: horn(b, [v(0, -0.050 + absf(i - 1.5) * 0.002, -0.186 - i * 0.034), v(0, -0.068 + absf(i - 1.5) * 0.002, -0.196 - i * 0.034), v(0, -0.068 + absf(i - 1.5) * 0.002, -0.212 - i * 0.034)], [0.0130, 0.0085, 0.0010], A2, 11, 1.35)
	stock(b, 0.126, 0.044, 0.340, 0.050, -0.076, v(0, -0.104, 0.124), [0.44], 1.16); grip(b, 0.082, -0.022, 0.076); ammo(b, v(0, -0.056, -0.066), v(0.046, 0.046, 0.074))
static func _sniper(b) -> void: # XL-9 Longtooth: a spine with a two-pronged tongue
	var Q = Smith.Soft.new([[-0.170, 0.010, 0.022, 0.050, 2.1], [-0.120, 0.0190, 0.002, 0.0600, 2.3], [-0.030, 0.0250, -0.022, 0.0635, 2.5], [0.060, 0.0265, -0.032, 0.0635, 2.4], [0.160, 0.0255, -0.018, 0.0630, 2.3], [0.290, 0.0235, -0.014, 0.0620, 2.3], [0.400, 0.0200, -0.004, 0.0580, 2.2], [0.500, 0.0150, 0.008, 0.0500, 2.1], [0.620, 0.0105, 0.017, 0.0430, 2.0], [0.800, 0.0085, 0.021, 0.0390, 2.0], [0.930, 0.0080, 0.022, 0.0380, 2.0]]); core(b, Q, B, 34, 24)
	scale(b, Q, -0.140, 0.110, 0.5, 0.310, 0.0050, A); scale(b, Q, 0.030, 0.300, 0.5, 0.300, 0.0036, A2); scale(b, Q, 0.210, 0.520, 0.5, 0.300, 0.0026, A); scale(b, Q, 0.420, 0.700, 0.5, 0.330, 0.0022, A2); scale(b, Q, 0.600, 0.900, 0.5, 0.340, 0.0018, A); pad(b, 0.0660, 0.096, -0.080); pad(b, 0.0660, -0.362, -0.398)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.235, 0.000, 0.034, 0.0092, 0.0052); eye(b, Q, 0.5 - g * 0.232, 0.176, 0.022, 0.0062, 0.0038); eye(b, Q, 0.5 - g * 0.230, 0.350, 0.016, 0.0044, 0.0028); spots(b, Q, 0.5 - g * 0.250, [0.470, 0.500, 0.526, 0.549, 0.570], 0.0026, 0.0024)
		horn(b, [v(0, 0.030, -0.900), v(g * 0.0050, 0.030, -0.930), v(g * 0.0170, 0.030, -0.958), v(g * 0.0160, 0.030, -1.010), v(g * 0.0085, 0.030, -1.072)], [0.0100, 0.0094, 0.0076, 0.0058, 0.0006], A, 12, 0.80); b.ext(almond(0.020, 0.0016), 0.0, 0.0010, G, 0.0, b.face(v(g * 0.0112, 0.030, -0.992), -X * g, F)) # the fork, lit on the inside
		horn(b, [v(g * 0.0140, -0.018, -0.070), v(g * 0.0200, -0.022, -0.180), v(g * 0.0170, -0.018, -0.310), v(g * 0.0110, 0.000, -0.440), v(g * 0.0075, 0.016, -0.580)], [0.0020, 0.0100, 0.0100, 0.0070, 0.0006], A, 12, 0.60)
		b.wire([v(g * 0.0230, 0.000, 0.090), v(g * 0.0275, -0.010, 0.010), v(g * 0.0265, -0.006, -0.120), v(g * 0.0215, 0.002, -0.260)], [0.0030, 0.0044, 0.0040, 0.0020], SINEW, 8, 4)
		horn(b, [v(g * 0.0120, 0.000, -0.400), v(g * 0.0200, -0.016, -0.430), v(g * 0.0215, -0.026, -0.500), v(g * 0.0190, -0.030, -0.590)], [0.0070, 0.0068, 0.0050, 0.0008], HORN, 10, 0.75) # folded forelegs
	b.cyl(v(0, 0.030, -0.900), v(0, 0.030, -0.972), 0.0082, D2, 16, 0.001); mouth(b, 0.030, -0.978, 0.0056)
	stock(b, 0.130, 0.038, 0.380, 0.042, -0.084, v(0, -0.100, 0.122), [0.24, 0.62], 1.05); horn(b, [v(0, 0.050, 0.200), v(0, 0.066, 0.250), v(0, 0.068, 0.320), v(0, 0.056, 0.366)], [0.0060, 0.0140, 0.0140, 0.0040], K, 12, 0.9); grip(b, 0.082, 0.004, 0.076, -0.056, 0.104); ammo(b, v(0, -0.058, -0.050), v(0.036, 0.052, 0.078)) # a rest for the cheek
	var bo: int = b.v.size(); horn(b, [v(0.020, 0.040, 0.094), v(0.040, 0.034, 0.100), v(0.052, 0.018, 0.112), v(0.054, 0.004, 0.126)], [0.0062, 0.0056, 0.0050, 0.0010], HORN, 10); b.tag(bo, 2)
static func _lmg(b) -> void: # XH-24 Carapace: an armoured back over a drum
	var Q = Smith.Soft.new([[-0.165, 0.013, 0.018, 0.062, 2.2], [-0.115, 0.0240, -0.002, 0.0740, 2.5], [-0.030, 0.0310, -0.018, 0.0775, 2.8], [0.090, 0.0330, -0.022, 0.0775, 2.8], [0.200, 0.0320, -0.030, 0.0770, 2.7], [0.310, 0.0300, -0.032, 0.0755, 2.6], [0.400, 0.0255, -0.018, 0.0710, 2.4], [0.470, 0.0190, 0.002, 0.0600, 2.2], [0.530, 0.0130, 0.014, 0.0480, 2.0]]); core(b, Q, B, 26, 28)
	for i in 6: scale(b, Q, -0.140 + i * 0.105, 0.020 + i * 0.105, 0.5, 0.325 - i * 0.006, 0.0062 - i * 0.0005, A if i % 2 == 0 else A2, 18, 0.45)
	pad(b, 0.0800, 0.090, -0.060); pad(b, 0.0800, -0.342, -0.378)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.255, 0.010, 0.032, 0.0100, 0.0066); eye(b, Q, 0.5 - g * 0.255, 0.330, 0.020, 0.0066, 0.0046)
		for i in 6: b.ext([u(-0.0036, -0.013), u(0.0036, -0.010), u(0.0036, 0.013), u(-0.0036, 0.010)], 0.0, 0.0013, HOLE, 0.0, LAST * b.face(Q.at(0.5 - g * 0.150, 0.118 + i * 0.036) + Q.out(0.5 - g * 0.150, 0.118 + i * 0.036) * 0.0056, Q.out(0.5 - g * 0.150, 0.118 + i * 0.036), v(-0.9 * g, 1, 0))) # a row of gills along the top
		horn(b, [v(g * 0.0180, -0.020, -0.130), v(g * 0.0260, -0.034, -0.210), v(g * 0.0240, -0.036, -0.320), v(g * 0.0160, -0.010, -0.460), v(g * 0.0100, 0.010, -0.560)], [0.0020, 0.0130, 0.0130, 0.0095, 0.0008], A, 12, 0.62)
		b.wire([v(g * 0.0290, 0.002, 0.090), v(g * 0.0345, -0.004, 0.000), v(g * 0.0350, -0.004, -0.120), v(g * 0.0320, -0.006, -0.270), v(g * 0.0240, 0.004, -0.400)], [0.0030, 0.0052, 0.0052, 0.0046, 0.0024], SINEW, 8, 4)
	for i in 5: horn(b, [v(0, -0.026, -0.186 - i * 0.040), v(0, -0.042, -0.198 - i * 0.040), v(0, -0.043, -0.218 - i * 0.040)], [0.0130, 0.0090, 0.0010], A2, 11, 1.40)
	b.cyl(v(0, 0.030, -0.480), v(0, 0.030, -0.625), 0.0130, D2, 18, 0.0015); for i in 6: b.hoop(v(0, 0.030, -0.530 - i * 0.014), Z, 0.0165, 0.005, 0.0070, HORN if i % 2 else D2, 18, 0.0012)
	for i in 3: var a := PI / 2 + i * TAU / 3; var d := v(cos(a), sin(a), 0); horn(b, [d * 0.0150 + v(0, 0.030, -0.520), d * 0.0230 + v(0, 0.030, -0.580), d * 0.0200 + v(0, 0.030, -0.630), d * 0.0120 + v(0, 0.030, -0.680)], [0.0050, 0.0066, 0.0050, 0.0005], A, 10, 0.8)
	mouth(b, 0.030, -0.632, 0.0086); stock(b, 0.128, 0.044, 0.366, 0.052, -0.084, v(0, -0.104, 0.124), [0.28, 0.66], 1.20); grip(b, 0.082, -0.022, 0.076)
	var mg: int = b.v.size(); var c := v(0, -0.084, -0.090); b.cyl(c + Z * 0.050, c - Z * 0.050, 0.0440, AMMO, 30, 0.0) # the drum: lobes of hide with the light between them
	for i in 10: var a := i * TAU / 10; var d := v(cos(a), sin(a), 0); b.sweep([c + d * 0.0400 + Z * 0.0580, c + d * 0.0500 + Z * 0.0400, c + d * 0.0520, c + d * 0.0500 - Z * 0.0400, c + d * 0.0400 - Z * 0.0580], [0.0060, 0.0118, 0.0126, 0.0118, 0.0060], (A if i % 2 else A2)[0], A[1], I, 11, 3, 0.75)
	for e: float in GG: b.turn([[0.044, 0.0], [0.044, 0.0440], [0.056, 0.0420], [0.064, 0.0300], [0.064, 0.0]], B, b.along(c, c + Z * e), 28, 0.0020); eye_at(b, b.face(c + Z * e * 0.064, Z * e, X), 0.018, 0.0080, AMMO)
	horn(b, [c + v(0, 0.034, 0.030), c + v(0, 0.058, 0.026)], [0.0170, 0.0200], B, 12, 0.8); horn(b, [c + v(0, 0.034, -0.030), c + v(0, 0.058, -0.026)], [0.0170, 0.0200], B, 12, 0.8); b.tag(mg, 1)
static func _smg(b) -> void: # XS-4 Stinger: one long curl
	var Q = Smith.Soft.new([[-0.130, 0.010, 0.024, 0.052, 2.1], [-0.090, 0.0180, 0.004, 0.0610, 2.3], [-0.020, 0.0235, -0.010, 0.0650, 2.4], [0.060, 0.0250, -0.012, 0.0650, 2.4], [0.150, 0.0240, -0.013, 0.0640, 2.3], [0.230, 0.0205, -0.008, 0.0620, 2.2], [0.290, 0.0155, 0.004, 0.0540, 2.1], [0.330, 0.0100, 0.014, 0.0420, 2.0]]); core(b, Q, B)
	scale(b, Q, -0.110, 0.110, 0.5, 0.315, 0.0046, A); scale(b, Q, 0.030, 0.250, 0.5, 0.300, 0.0034, A2); scale(b, Q, 0.150, 0.345, 0.5, 0.300, 0.0024, A); pad(b, 0.0680, 0.078, -0.050); pad(b, 0.0680, -0.232, -0.268)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.235, 0.020, 0.032, 0.0100, 0.0048); eye(b, Q, 0.5 - g * 0.232, 0.160, 0.018, 0.0058, 0.0036); spots(b, Q, 0.5 - g * 0.240, [0.214, 0.232, 0.248], 0.0028, 0.0028)
		horn(b, [v(g * 0.0130, -0.010, -0.060), v(g * 0.0190, -0.016, -0.140), v(g * 0.0165, -0.014, -0.230), v(g * 0.0100, 0.004, -0.320), v(g * 0.0040, 0.020, -0.396)], [0.0020, 0.0095, 0.0092, 0.0066, 0.0006], A, 12, 0.62); b.wire([v(g * 0.0215, 0.004, 0.070), v(g * 0.0260, -0.003, 0.000), v(g * 0.0250, 0.000, -0.100), v(g * 0.0200, 0.004, -0.190)], [0.0028, 0.0040, 0.0036, 0.0020], SINEW, 8, 4)
	horn(b, [v(0, 0.056, -0.260), v(0, 0.050, -0.320), v(0, 0.040, -0.372), v(0, 0.030, -0.410)], [0.0090, 0.0085, 0.0055, 0.0006], A, 12, 0.72); b.cyl(v(0, 0.026, -0.300), v(0, 0.026, -0.366), 0.0090, D2, 16, 0.001); mouth(b, 0.026, -0.368, 0.0062)
	horn(b, [v(0, -0.004, -0.190), v(0, -0.026, -0.224), v(0, -0.052, -0.236), v(0, -0.078, -0.226), v(0, -0.090, -0.208)], [0.0130, 0.0110, 0.0092, 0.0066, 0.0006], A, 12, 0.85) # the hook under the chin
	stock(b, 0.098, 0.040, 0.312, 0.042, -0.072, v(0, -0.098, 0.092), [0.52], 0.92); grip(b, 0.050, -0.046, 0.044, -0.050, 0.106, 0.0205); ammo(b, v(0, -0.046, -0.088), v(0.034, 0.060, 0.058), -0.12)

# ---- the ones for one hand: everything over the grip slides back with each shot
static func _sidearm(b, tip: float, P: Array, w := 1.0) -> Object: # the upper shell, tip: how far ahead it ends
	var Q = Smith.Soft.new([[-0.074, 0.0060 * w, 0.018, 0.0430, 2.1], [-0.055, 0.0125 * w, 0.008, 0.0470, 2.3], [-0.015, 0.0160 * w, 0.004, 0.0480, 2.5], [tip * 0.45, 0.0165 * w, 0.006, 0.0480, 2.5], [tip * 0.80, 0.0140 * w, 0.012, 0.0450, 2.3], [tip, 0.0085 * w, 0.020, 0.0380, 2.0]]); var bo: int = b.v.size(); core(b, Q, B, 16, 24); for e: Array in P: scale(b, Q, e[0], e[1], 0.5, e[2], e[3], A if e[4] else A2, 14)
	pad(b, 0.0500, 0.056, 0.010, 0.0066); pad(b, 0.0500, -tip * 0.88, -tip * 0.60, 0.0056); b.tag(bo, 2); return Q
static func _frame(b, tip: float) -> void: # the lower half, grip and guard
	var Q = Smith.Soft.new([[-0.066, 0.0070, -0.004, 0.0160, 2.1], [-0.030, 0.0130, -0.014, 0.0180, 2.3], [tip * 0.35, 0.0135, -0.012, 0.0180, 2.3], [tip * 0.75, 0.0110, -0.006, 0.0190, 2.2], [tip * 0.96, 0.0060, 0.006, 0.0220, 2.0]]); core(b, Q, B, 14, 20); scale(b, Q, -0.010, tip * 1.02, 0.0, 0.250, 0.0022, A, 12)
	horn(b, [v(0, 0.022, 0.050), v(0, 0.018, 0.078), v(0, 0.006, 0.098)], [0.0100, 0.0080, 0.0006], A, 11, 1.1) # the web of the hand rests under this
static func _pistol(b) -> void: # XP-8 Talon
	var Q = _sidearm(b, 0.122, [[-0.066, 0.060, 0.320, 0.0024, true], [0.006, 0.130, 0.300, 0.0016, false]]); _frame(b, 0.112); var bo: int = b.v.size()
	for g: float in GG: eye(b, Q, 0.5 - g * 0.255, 0.002, 0.024, 0.0070, 0.0026); eye(b, Q, 0.5 - g * 0.255, 0.076, 0.012, 0.0036, 0.0020)
	horn(b, [v(0, 0.043, -0.096), v(0, 0.041, -0.124), v(0, 0.034, -0.152)], [0.0068, 0.0060, 0.0005], A, 11, 0.8); b.tag(bo, 2); b.cyl(v(0, 0.030, -0.060), v(0, 0.030, -0.126), 0.0078, D2, 14, 0.001); mouth(b, 0.030, -0.129, 0.0052)
	grip(b, 0.030, -0.042, 0.020, -0.040, 0.104, 0.0200); ammo(b, v(0, -0.112, 0.068), v(0.030, 0.022, 0.044), -0.26)
static func _magnum(b) -> void: # XM-12 Gorgon: scales upon scales, and it watches you while you aim
	var Q = Smith.Soft.new([[-0.070, 0.0100, 0.010, 0.0520, 2.1], [-0.040, 0.0215, -0.004, 0.0600, 2.4], [0.030, 0.0270, -0.012, 0.0625, 2.5], [0.110, 0.0270, -0.012, 0.0620, 2.5], [0.190, 0.0235, -0.004, 0.0600, 2.3], [0.240, 0.0170, 0.008, 0.0520, 2.1], [0.268, 0.0100, 0.018, 0.0430, 2.0]]); core(b, Q, B, 20, 28)
	for r in 5: # rows of scales, the ones in front lying under the ones behind
		var f := -0.060 + r * 0.056
		for g: float in GG: scale(b, Q, f + 0.026, f + 0.098, 0.5 - g * 0.245, 0.078, 0.0040 - r * 0.0004, A2 if r % 2 else A, 8, 0.22); scale(b, Q, f, f + 0.076, 0.5 - g * 0.118, 0.080, 0.0056 - r * 0.0006, A if r % 2 else A2, 8, 0.22)
	pad(b, 0.0640, 0.044, -0.046, 0.0070); pad(b, 0.0640, -0.232, -0.262, 0.0056)
	for g: float in GG:
		eye(b, Q, 0.5 - g * 0.300, 0.004, 0.026, 0.0082, 0.0014); eye(b, Q, 0.5 - g * 0.300, 0.066, 0.017, 0.0060, 0.0014); eye(b, Q, 0.5 - g * 0.298, 0.112, 0.013, 0.0048, 0.0014); eye(b, Q, 0.5 - g * 0.296, 0.150, 0.010, 0.0038, 0.0014)
		horn(b, [v(g * 0.0140, 0.056, -0.012), v(g * 0.0230, 0.066, 0.020), v(g * 0.0240, 0.072, 0.056)], [0.0080, 0.0068, 0.0005], A, 10, 0.6); horn(b, [v(g * 0.0150, 0.000, -0.150), v(g * 0.0170, 0.004, -0.220), v(g * 0.0100, 0.016, -0.288)], [0.0100, 0.0090, 0.0006], A, 11, 0.65)
	horn(b, [v(0, 0.054, -0.210), v(0, 0.053, -0.262), v(0, 0.042, -0.306)], [0.0110, 0.0095, 0.0006], A, 12, 0.75); b.cyl(v(0, 0.033, -0.200), v(0, 0.033, -0.272), 0.0118, D2, 18, 0.001); mouth(b, 0.033, -0.276, 0.0080)
	horn(b, [v(0, 0.030, 0.052), v(0, 0.024, 0.082), v(0, 0.010, 0.106)], [0.0140, 0.0100, 0.0006], A, 12, 1.0); grip(b, 0.042, -0.046, 0.034, -0.044, 0.112, 0.0230); ammo(b, v(0, -0.022, -0.082), v(0.038, 0.030, 0.052))
	var bo: int = b.v.size(); horn(b, [v(0, 0.050, 0.050), v(0, 0.064, 0.066), v(0, 0.062, 0.084)], [0.0060, 0.0050, 0.0010], HORN, 9); b.tag(bo, 2)
static func _machpistol(b) -> void: # XT-8A Chitter: the Talon with a longer tail and a second claw
	var Q = _sidearm(b, 0.140, [[-0.068, 0.050, 0.320, 0.0024, true], [0.000, 0.104, 0.305, 0.0018, false], [0.060, 0.150, 0.300, 0.0014, true]], 1.06); _frame(b, 0.128); var bo: int = b.v.size()
	for g: float in GG: eye(b, Q, 0.5 - g * 0.255, -0.004, 0.022, 0.0066, 0.0026); spots(b, Q, 0.5 - g * 0.255, [0.044, 0.060, 0.075, 0.089], 0.0032, 0.0020, G)
	b.tag(bo, 2); b.cyl(v(0, 0.030, -0.070), v(0, 0.030, -0.176), 0.0098, D2, 16, 0.001); for i in 3: b.hoop(v(0, 0.030, -0.150 - i * 0.010), Z, 0.0118, 0.003, 0.004, HORN, 16, 0.0008)
	for g: float in GG: horn(b, [v(g * 0.0095, 0.038, -0.120), v(g * 0.0135, 0.038, -0.158), v(g * 0.0070, 0.034, -0.204)], [0.0052, 0.0050, 0.0004], A, 10, 0.7)
	mouth(b, 0.030, -0.180, 0.0060); horn(b, [v(0, 0.006, -0.082), v(0, -0.022, -0.090), v(0, -0.056, -0.090), v(0, -0.084, -0.080), v(0, -0.096, -0.066)], [0.0140, 0.0130, 0.0118, 0.0090, 0.0006], A, 12, 0.82) # the front claw, for the other hand
	grip(b, 0.030, -0.042, 0.020, -0.040, 0.104, 0.0200); var mg: int = b.v.size(); b.sweep([v(0, -0.096, 0.060), v(0, -0.130, 0.069), v(0, -0.170, 0.084), v(0, -0.206, 0.104)], [0.0170, 0.0185, 0.0185, 0.0170], AMMO[0], AMMO[1], I, 14, 4, 0.60); for i in 5: var t := i / 4.0; b.hoop(v(0, lerpf(-0.112, -0.204, t), lerpf(0.064, 0.103, t)), v(0, -0.95, 0.30 + t * 0.15).normalized(), 0.0168, 0.0050, 0.0060, A if i % 2 else A2, 20, 0.0012)
	b.sweep([v(0, -0.200, 0.100), v(0, -0.212, 0.107), v(0, -0.222, 0.112)], [0.0195, 0.0200, 0.0080], B[0], B[1], I, 14, 2, 0.70); b.tag(mg, 1)
