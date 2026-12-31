extends Parts.Builder
## Dev only: solid-modelling kit used by dev/forge.gd. Everything is a bevelled solid, so edges catch the light.
## A material is [tint, Vector2(metal + 2 * code, roughness)]. code: 1 first paint, 2 second paint, 3 glow, +4 worn edge, +8 stencil.
## Two codes are special: 7 is a light that shows the team (eyes, visors), 11 a chip of armour in the team's colour, 15 lit glass.
## Tints are stored as square roots; the vertex alpha is baked ambient occlusion.

const TEXT := ["M-09 COMBAT", "CAUTION: ACTUATOR", "T4-COMBAT", "AN-04 CARBINE", "C-14 BREACHER", "LR-9", "H-24 HEAVY", "SMG-4", "P-8", "M-12", "NO STEP", "HYD. PRESSURE 210 BAR", "SERVICE HATCH 04", "WARNING: MOVING PARTS", "LIFT HERE", "SN 0934-771-B",
	"UNIT 07", "SAFE  SEMI  AUTO", "5.56 SOLAR CELL", "DO NOT PAINT", "BATT. 48V", "EXHAUST - HOT", "SECTOR 4", "MADE UNDER THE SUN", "H-90 INDUSTRIAL", "COMET", "TEMPEST", "||| |||| | ||| ||", "/////////////", "CELL A", "CELL B", "OPTICS - CLEAN DAILY",
	"SCL-8", "PAR-4", "TBR-12", "CPB-6", "GAP-1", "SOLARIS COIL-LANCE", "PULSE-ARC", "THERMAL RUPTURER", "CHRONO-PLASMA", "GRAVITY-ARC", "KEEP RINGS CLEAR", "PLASMA: DO NOT DRINK", "CORE 4200 K", "THIS PART SPINS", "CRYSTAL - KEEP DRY", "CHARGE BEFORE USE"]

## While this is on, big dark pieces are left out: armour is made as shells alone, the underharness (dev/underharness.gd) brings what lies below.
## Screws, slots and vents stay. keep(): a material that stays whatever its size.
static var bare := false
static func keep(m: Array) -> Array: return [m[0], m[1], true]
static func gone(m: Variant, size: float) -> bool: return bare and m is Array and m.size() < 3 and size > 0.078 and m[1].x < 1.5 and maxf(m[0].r, maxf(m[0].g, m[0].b)) < 0.30
static func far(p: Vector3) -> bool: return p.z > 0.185 or p.y > 0.545 # aerials, spines, tanks: what stands off the body stays
static func span(P: Array) -> float: # how long the box round some points is, from corner to corner
	var lo := Vector3(9, 9, 9); var hi := -lo; for p: Vector3 in P: lo = lo.min(p); hi = hi.max(p)
	return lo.distance_to(hi)
static func mt(hex: Variant, metal: float, rough: float, code := 0) -> Array: var c: Color = Color(hex).srgb_to_linear(); return [Color(sqrt(c.r), sqrt(c.g), sqrt(c.b), 1.0), Vector2(metal * 0.98 + 2.0 * code, rough)]
static var A := mt("ffffff", 0.0, 0.60, 1)
static var A2 := mt("dedede", 0.0, 0.64, 1) # same paint, another batch
static var B := mt("ffffff", 0.0, 0.62, 2)
static var G := mt("ffffff", 0.0, 0.5, 3)
static var D := mt("26282b", 0.55, 0.46)    # blackened steel
static var D2 := mt("3a3d40", 0.65, 0.42)
static var K := mt("141415", 0.0, 0.80)     # rubber and polymer
static var S := mt("8b8e90", 0.92, 0.36)    # machined steel
static var H := mt("c4c8cc", 1.0, 0.14)     # hydraulic rod
static var Y := mt("8a6236", 0.85, 0.42)    # bronze
static var T := mt("7a6a48", 0.0, 0.92)     # webbing
static var L := mt("0a1018", 0.45, 0.05)    # lens glass
static var E := mt("ffffff", 0.0, 0.5, 7)    # eyes and visors, lit in the team's colour
static var C := mt("ffffff", 0.0, 0.55, 11)  # small chips of armour in the team's colour
static var W := mt("d8cba6", 0.0, 0.95, 1)   # cloth dyed to go with the first paint
static var U := mt("1b1c1f", 0.0, 0.86)      # ribbed undersuit
static var AE := mt("1a1a1b", 0.0, 0.77)     # aerials: dev/test.gd tells them from the body by this roughness
static var P1 := mt("0d1a33", 0.5, 0.14)    # solar cells
static var P2 := mt("132646", 0.5, 0.16)

static func code(m: Array) -> int: return int((m[1].x + 0.1) * 0.5)
static var calm := false # edges a little lighter instead of worn bright: the underharness
static func edge(m: Array) -> Array: return [Color(m[0].r * 1.16, m[0].g * 1.16, m[0].b * 1.16, m[0].a), m[1]] if calm and code(m) & 7 < 3 else ([m[0], m[1] + Vector2(8.0, 0.0)] if code(m) & 7 < 3 else m)
static func at(p: Vector3, rot := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(rot), p)
## Frame with +z along `z`, and +y as close to `up` as it goes.
static func face(p: Vector3, z: Vector3, up := Vector3.UP) -> Transform3D:
	z = z.normalized(); if absf(z.dot(up)) > 0.98: up = Vector3.FORWARD
	var x := up.cross(z).normalized(); return Transform3D(Basis(x, z.cross(x), z), p)
static func along(a: Vector3, b: Vector3) -> Transform3D: # +y runs from a to b
	var y := (b - a).normalized(); var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized(); return Transform3D(Basis(x, y, x.cross(y)), a)

func emit(p: Array, nn: Array, outward: Vector3, m: Array, xf: Transform3D, t := []) -> void: # convex polygon
	var an := outward.abs(); var U := []
	for q: Vector3 in p: U.append(Vector2(q.z, q.y) if an.x > an.y and an.x > an.z else (Vector2(q.x, q.z) if an.y > an.z else Vector2(q.x, q.y)))
	if t: U = t
	for i in range(1, p.size() - 1):
		var g: Vector3 = (p[i] - p[0]).cross(p[i + 1] - p[0]); if g.length_squared() < 1e-16: continue
		var o := [0, i + 1, i] if g.dot(outward) > 0.0 else [0, i, i + 1]
		for q: int in o: v.append(xf * p[q]); n.append((xf.basis * nn[q]).normalized()); c.append(m[0]); uv.append(m[1]); uv2.append(U[q])

## Convex hull of the points with every sharp edge cut back by `bev`.
func hull(P: Array, m: Array, bev := 0.004, xf := Transform3D.IDENTITY) -> void:
	if gone(m, span(P)) and not far(xf * ((P[0] + P[-1]) * 0.5)): return
	var pts: Array[Vector3] = []; var mid := Vector3.ZERO
	for p: Vector3 in P:
		var dup := false; for q in pts: if q.distance_squared_to(p) < 1e-9: dup = true; break
		if not dup: pts.append(p); mid += p
	mid /= pts.size(); var N := pts.size(); var F := []
	for i in N:
		for j in range(i + 1, N):
			for k in range(j + 1, N):
				var g := (pts[j] - pts[i]).cross(pts[k] - pts[i]); if g.length_squared() < 1e-13: continue
				g = g.normalized(); var d := g.dot(pts[i]); if g.dot(mid) > d: g = -g; d = -d
				var ok := true; for f: Array in F: if f[0].dot(g) > 0.9999 and absf(f[1] - d) < 2e-4: ok = false; break
				if not ok: continue
				for q in pts: if g.dot(q) > d + 5e-5: ok = false; break
				if ok: F.append([g, d])
	var main := F.size(); var on := []; for f: Array in F: on.append(range(N).filter(func(q): return f[0].dot(pts[q]) > f[1] - 1.5e-4))
	if bev > 0.0:
		for a in main:
			for b in range(a + 1, main):
				var na: Vector3 = F[a][0]; var nb: Vector3 = F[b][0]; if na.dot(nb) > 0.965: continue
				var sh: Array = on[a].filter(func(q): return q in on[b]); if sh.size() < 2: continue
				var e: Vector3 = (pts[sh[1]] - pts[sh[0]]).normalized(); var o: Vector3 = pts[sh[0]]; var w := bev; var ta := Vector3.ZERO
				for s: Array in [[na, on[a]], [nb, on[b]]]:
					var t: Vector3 = s[0].cross(e); var ext := 0.0; for q: int in s[1]: var h := t.dot(pts[q] - o); if absf(h) > absf(ext): ext = h
					w = minf(w, absf(ext) * 0.32); if ta == Vector3.ZERO: ta = t * signf(ext)
				var nn := (na + nb).normalized(); F.append([nn, nn.dot(o) + nn.dot(ta) * w])
	for f in F.size():
		var fn: Vector3 = F[f][0]; var fr := face(fn * F[f][1], fn); var poly: Array = [fr * Vector3(-3, -3, 0), fr * Vector3(3, -3, 0), fr * Vector3(3, 3, 0), fr * Vector3(-3, 3, 0)]
		for h in F.size():
			if h == f: continue
			var hn: Vector3 = F[h][0]; var hd: float = F[h][1]; var out := []; var c_ := poly.size()
			for q in c_:
				var a: Vector3 = poly[q]; var b: Vector3 = poly[(q + 1) % c_]; var da := hn.dot(a) - hd; var db := hn.dot(b) - hd
				if da <= 1e-6: out.append(a)
				if (da < -1e-6 and db > 1e-6) or (da > 1e-6 and db < -1e-6): out.append(a.lerp(b, da / (da - db)))
			poly = out; if poly.size() < 3: break
		if poly.size() < 3: continue
		var ns := []
		if f < main: for q in poly: ns.append(fn)
		else:
			for q: Vector3 in poly:
				var s := Vector3.ZERO; for h in main: if absf(F[h][0].dot(q) - F[h][1]) < 3e-5: s = F[h][0]; break
				if s == Vector3.ZERO: for h in range(main, F.size()): if absf(F[h][0].dot(q) - F[h][1]) < 3e-5: s += F[h][0]
				ns.append(s.normalized() if s != Vector3.ZERO else fn)
		emit(poly, ns, fn, m if f < main else edge(m), xf)

## Eight-sided sections: [y, half width, front z, back z, corner cut in x, corner cut in z, x offset].
static func octo(secs: Array) -> Array:
	var P := []
	for s: Array in secs:
		var w: float = s[1]; var f: float = s[2]; var b: float = s[3]; var cx: float = minf(s[4], w * 0.98); var cz: float = minf(s[5] if s.size() > 5 else s[4], (b - f) * 0.49); var ox: float = s[6] if s.size() > 6 else 0.0
		for q: Array in [[w, f + cz], [w, b - cz], [w - cx, b], [cx - w, b], [-w, b - cz], [-w, f + cz], [cx - w, f], [w - cx, f]]: P.append(Vector3(q[0] + ox, s[0], q[1]))
	return P
func secs_(s: Array, m: Array, bev := 0.004, xf := Transform3D.IDENTITY) -> void: hull(octo(s), m, bev, xf)
func blk(p: Vector3, size: Vector3, m: Array, bev := 0.003, rot := Vector3.ZERO, taper := Vector2.ONE) -> void: # taper narrows the top (+y)
	var h := size * 0.5; var P := []; for y: float in [-1.0, 1.0]: for x: float in [-1.0, 1.0]: for z: float in [-1.0, 1.0]: var k := taper if y > 0.0 else Vector2.ONE; P.append(Vector3(x * h.x * k.x, y * h.y, z * h.z * k.y))
	hull(P, m, bev, at(p, rot))
## Outline in the frame's x, y pushed from z0 to z1. The far side is scaled by `k`.
func ext(poly: Array, z0: float, z1: float, m: Array, bev := 0.003, xf := Transform3D.IDENTITY, k := 1.0) -> void:
	var P := []; var mid := Vector2.ZERO; for p: Vector2 in poly: mid += p / poly.size()
	for p: Vector2 in poly: var q := mid + (p - mid) * k; P.append(Vector3(p.x, p.y, z0)); P.append(Vector3(q.x, q.y, z1))
	hull(P, m, bev, xf)
## Outline in (z, y), pushed w to each side: gun parts.
func side(poly: Array, w: float, m: Array, bev := 0.003, x := 0.0) -> void:
	var P := []; for p: Vector2 in poly: P.append(Vector3(x - w, p.y, p.x)); P.append(Vector3(x + w, p.y, p.x))
	hull(P, m, bev)
static func rect(cx: float, cy: float, w: float, h: float, cut := 0.0) -> Array:
	var x := w / 2; var y := h / 2
	if cut <= 0.0: return [Vector2(cx - x, cy - y), Vector2(cx + x, cy - y), Vector2(cx + x, cy + y), Vector2(cx - x, cy + y)]
	return [Vector2(cx - x + cut, cy - y), Vector2(cx + x - cut, cy - y), Vector2(cx + x, cy - y + cut), Vector2(cx + x, cy + y - cut), Vector2(cx + x - cut, cy + y), Vector2(cx - x + cut, cy + y), Vector2(cx - x, cy + y - cut), Vector2(cx - x, cy - y + cut)]

## Turned part: corners of the profile [[y, r], ...] are rounded over.
func turn(pr: Array, m: Array, xf := Transform3D.IDENTITY, segs := 20, bev := 0.0015) -> void:
	if bare and gone(m, Vector2(absf(pr[-1][0] - pr[0][0]), 2.0 * pr.reduce(func(a: float, p: Array) -> float: return maxf(a, p[1]), 0.0)).length()) and not far(xf * Vector3(0, (pr[0][0] + pr[-1][0]) * 0.5, 0)): return
	if calm: segs = clampi(int(segs * 0.70), 8, 22); bev = bev if bev > 0.0025 else 0.0 # below the armour nobody counts the sides of a ring
	if bev <= 0.0: bev = 1e-9
	var L := pr.size(); var E := [] # [y0, r0, y1, r1, normal0, normal1, edge]
	var P := []; for p: Array in pr: P.append(Vector2(p[1], p[0]))
	var nrm := func(a: Vector2, b: Vector2) -> Vector2: var d := (b - a).normalized(); return Vector2(d.y, -d.x)
	var S0 := []; var E0 := []
	for i in L - 1:
		var l: float = P[i].distance_to(P[i + 1]); var k := minf(bev, l * 0.3); var d: Vector2 = (P[i + 1] - P[i]).normalized()
		S0.append(P[i] + d * (k if i else 0.0)); E0.append(P[i + 1] - d * (k if i < L - 2 else 0.0))
	for i in L - 1:
		var a: Vector2 = nrm.call(P[i], P[i + 1]); E.append([S0[i], E0[i], a, a, false])
		if i < L - 2: var b: Vector2 = nrm.call(P[i + 1], P[i + 2]); E.append([E0[i], S0[i + 1], a, b, true])
	var y0: float = pr[0][0]; var y1: float = pr[-1][0]; var flip := -1.0 if y1 < y0 else 1.0
	for e: Array in E:
		var a: Vector2 = e[0]; var b: Vector2 = e[1]; if a.distance_squared_to(b) < 1e-11: continue
		var na: Vector2 = e[2] * flip; var nb: Vector2 = e[3] * flip; var mm := edge(m) if e[4] else m
		for q in segs:
			var t0 := q * TAU / segs; var t1 := (q + 1) * TAU / segs; var d0 := Vector3(cos(t0), 0, sin(t0)); var d1 := Vector3(cos(t1), 0, sin(t1)); var u := Vector3.UP
			emit([d0 * a.x + u * a.y, d1 * a.x + u * a.y, d1 * b.x + u * b.y, d0 * b.x + u * b.y], [d0 * na.x + u * na.y, d1 * na.x + u * na.y, d1 * nb.x + u * nb.y, d0 * nb.x + u * nb.y], (d0 + d1) * (na.x + nb.x) * 0.5 + u * (na.y + nb.y), mm, xf,
				[Vector2(t0 * a.x, a.y + a.x), Vector2(t1 * a.x, a.y + a.x), Vector2(t1 * b.x, b.y + b.x), Vector2(t0 * b.x, b.y + b.x)])
func cyl(a: Vector3, b: Vector3, r: float, m: Array, segs := 18, bev := 0.0015, r2 := -1.0) -> void:
	var l := a.distance_to(b); if r < 0.013: segs = mini(segs, 10); bev = 0.0
	turn([[0.0, 0.0], [0.0, r], [l, r if r2 < 0.0 else r2], [l, 0.0]], m, along(a, b), segs, bev)
func hoop(p: Vector3, axis: Vector3, r: float, w: float, l: float, m: Array, segs := 22, bev := 0.0012) -> void: var x := along(p, p + axis); turn([[-l / 2, r - w], [-l / 2, r], [l / 2, r], [l / 2, r - w], [-l / 2, r - w]], m, x, segs, bev)
func wire(pts: Array, r: Variant, m: Array, segs := 7, sub := 5, flat := 1.0) -> void: sweep(pts, r, m[0], m[1], Transform3D.IDENTITY, mini(segs, 7), mini(sub, 4), flat)

func skin(rows: Array, col: Color, m: Vector2, xf := Transform3D.IDENTITY, caps := true, inward := false) -> void:
	if bare: var P := []; for r: PackedVector3Array in rows: P.append_array(Array(r)); if r == rows[-1] and gone([col, m], span(P)): return
	super(rows, col, m, xf, caps, inward)
func sweep(pts: Array, radii: Variant, col: Color, m := Vector2(0.9, 0.4), xf := Transform3D.IDENTITY, segs := 8, sub := 4, flat := 1.0) -> void: if not (bare and gone([col, m], span(pts)) and not far(xf * pts[pts.size() / 2])): super(pts, radii, col, m, xf, maxi(6, int(segs * 0.8)) if calm else segs, mini(sub, 3) if calm else sub, flat)

## Marks what was made since `from` as a moving part: 1 comes out with the magazine, 2 slides with the bolt. shaders/mechview.gdshader moves it.
func tag(from: int, k: int) -> void: for i in range(from, v.size()): uv[i].x += 32.0 * k
func cap(p: Vector3, z: Vector3, r := 0.005, m := D2) -> void: # socket-head screw
	var f := along(p, p + z); turn([[0.0, r], [r * 0.5, r * 0.90], [r * 0.5, r * 0.50], [r * 0.12, 0.0]], m, f, 7, 0.0)
func caps(P: Array, z: Vector3, r := 0.005, m := D2) -> void: for p: Vector3 in P: cap(p, z, r, m)
func seam(a: Vector3, b: Vector3, z: Vector3, w := 0.0022) -> void: # dark gap between two panels
	z = z.normalized(); var y := (b - a).normalized(); var x := y.cross(z).normalized() * w * 0.5; var u := z * 0.0004
	emit([a - x + u, a + x + u, b + x + u, b - x + u], [z, z, z, z], z, mt("050505", 0.0, 0.9), Transform3D.IDENTITY)
func seams(P: Array, z: Vector3, w := 0.0022) -> void: for i in P.size() - 1: seam(P[i], P[i + 1], z, w)
func sten(row: int, p: Vector3, z: Vector3, w: float, up := Vector3.UP, m := A) -> void: # line of stencilled text, 8 : 1
	var f := face(p + z.normalized() * 0.0005, z, up); var h := w / 8.0; var o := Vector2(row / 16 * 0.5, (row % 16) / 16.0); var s := Vector2(0.5, 1.0 / 16.0)
	emit([Vector3(-w / 2, -h / 2, 0), Vector3(w / 2, -h / 2, 0), Vector3(w / 2, h / 2, 0), Vector3(-w / 2, h / 2, 0)], [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], Vector3.BACK, [m[0], m[1] + Vector2(16.0, 0)], f, [o + Vector2(0, s.y), o + s, o + Vector2(s.x, 0), o])
func solar(f: Transform3D, w: float, h: float, nx: int, ny: int, fr := D) -> void: # framed cells, facing +z
	ext(rect(0, 0, w + 0.008, h + 0.008), 0.0, 0.004, fr, 0.0012, f); var g := 0.0012
	for i in nx: for j in ny: var cw := w / nx; var ch := h / ny; ext(rect((i + 0.5) * cw - w / 2, (j + 0.5) * ch - h / 2, cw - g, ch - g), 0.004, 0.0052, P1 if (i + j) % 2 else P2, 0.0, f)
func optic(p: Vector3, z: Vector3, r: float, m := D, lit := 0.0, lamp := G) -> void: # lens in its barrel, looking along z
	var f := along(p, p + z); turn([[-r * 0.9, r * 1.18], [0.0, r * 1.18], [0.0, r * 0.90], [-r * 0.35, r * 0.82], [-r * 0.35, r * 0.60], [-r * 0.5, r * 0.55]], m, f, 18, r * 0.08)
	var rows := []; for q in 5: var a := q / 4.0 * PI * 0.48; var row := PackedVector3Array(); for i in 16: var t := i * TAU / 16; row.append(Vector3(cos(t) * cos(a) * r * 0.80, sin(a) * r * 0.22 - r * 0.32, sin(t) * cos(a) * r * 0.80)); if i == 15: rows.append(row)
	skin(rows, L[0], L[1], f)
	if lit > 0.0: turn([[-r * 0.09, 0.0], [-r * 0.09, r * lit], [-r * 0.06, r * lit * 0.5], [-r * 0.06, 0.0]], lamp, f, 10, 0.0)
func disc(p: Vector3, ax: Vector3, r: float, w: float, m := D, hub := A) -> void: # joint cover: rim, groove, hub and screws, facing along ax
	var f := along(p, p + ax); turn([[0.0, r], [w, r], [w, r * 0.80], [w * 0.62, r * 0.76], [w * 0.62, r * 0.66]], m, f, 22, r * 0.05); turn([[w * 0.4, r * 0.67], [w * 0.92, r * 0.62], [w * 0.92, r * 0.30], [w * 0.7, r * 0.26], [w * 0.7, 0.0]], hub, f, 20, r * 0.04)
	for q in 5: var t := q * TAU / 5; cap(f * Vector3(cos(t) * r * 0.46, w * 0.92, sin(t) * r * 0.46), ax, r * 0.075)
func ram(a: Vector3, b: Vector3, r: float, split := 0.55) -> void: # hydraulic cylinder and rod
	if bare and a.distance_to(b) > 0.078 and not far((a + b) * 0.5): return
	var m := a.lerp(b, split); cyl(a, m, r, D, 12); cyl(m.lerp(a, 0.12), m, r * 1.2, D2, 12, 0.0); cyl(m, b, r * 0.52, H, 8, 0.0); for p: Vector3 in [a, b]: ball_(p, r * 1.05, D2, 1.0, 8, 5)
func ball_(p: Vector3, r: float, m: Array, sq := 1.0, segs := 14, k := 8) -> void:
	var rows := []; for q in k + 1: var a := (q / float(k) - 0.5) * PI * 0.985; var row := PackedVector3Array(); for i in segs: var t := i * TAU / segs; row.append(Vector3(cos(t) * cos(a) * r, sin(a) * r * sq, sin(t) * cos(a) * r)); if i == segs - 1: rows.append(row)
	skin(rows, m[0], m[1], at(p))
func vents(f: Transform3D, w: float, h: float, k: int, m := K) -> void: # dark slots in a recessed frame, facing +z
	ext(rect(0, 0, w, h, minf(w, h) * 0.12), 0.0, 0.003, D, 0.0012, f)
	for q in k: ext(rect(0, (q + 0.5 - k * 0.5) * h * 0.84 / k, w * 0.84, h * 0.84 / k * 0.45), 0.003, 0.0055, m, 0.0008, f * at(Vector3.ZERO, Vector3(0.0, 0, 0)))
func loop_(p: Vector3, up: Vector3, w: float, h: float, r: float, m := D, ax := Vector3.RIGHT) -> void: wire([p - ax * w / 2 - up * h * 0.1, p - ax * w / 2 + up * h * 0.7, p - ax * w * 0.32 + up * h, p + ax * w * 0.32 + up * h, p + ax * w / 2 + up * h * 0.7, p + ax * w / 2 - up * h * 0.1], r, m, 7, 3)

func grow(k: float) -> void: for i in v.size(): v[i] *= k
## The pieces it is made of, what hangs together: [first corner of each corner's piece, {piece: [box, nothing on it is painted]}].
func pieces() -> Array:
	var id := {}; var up := PackedInt32Array(); var at := PackedInt32Array()
	var root := func(k: int) -> int:
		while up[k] != k: up[k] = up[up[k]]; k = up[k]
		return k
	for i in v.size():
		var k := Vector3i((v[i] * 20000.0).round()); if not id.has(k): id[k] = up.size(); up.append(up.size())
		at.append(id[k]); if i % 3: up[root.call(at[i])] = root.call(at[i - 1])
	var out := {}
	for i in v.size():
		var r: int = root.call(at[i]); at[i] = r; var plain: bool = code([c[i], uv[i]]) & 7 == 0
		if out.has(r): out[r][0] = (out[r][0] as AABB).expand(v[i]); out[r][1] = out[r][1] and plain
		else: out[r] = [AABB(v[i], Vector3.ZERO), plain]
	return [at, out]
## Leaves out the pieces for which test(box, unpainted) is true.
func prune(test: Callable) -> void:
	var p := pieces(); var bad := {}; for r: int in p[1]: if test.call(p[1][r][0], p[1][r][1]): bad[r] = true
	if bad.is_empty(): return
	var o: RefCounted = get_script().new(); for i in v.size(): if not bad.has(p[0][i]): o._copy(self, i)
	v = o.v; n = o.n; c = o.c; uv = o.uv; uv2 = o.uv2
func merge(o: RefCounted) -> void: v.append_array(o.v); n.append_array(o.n); c.append_array(o.c); uv.append_array(o.uv); uv2.append_array(o.uv2)
func mirrored() -> RefCounted:
	var b = get_script().new(); var F := Vector3(-1, 1, 1)
	for i in range(0, v.size(), 3):
		var txt := int((uv[i].x + 0.1) * 0.5) in [8, 9, 10]; var cell := floorf((uv2[i].x + uv2[i + 1].x + uv2[i + 2].x) / 1.5) * 0.5 # lettering is turned round again so it stays readable
		for q: int in [i, i + 2, i + 1]: b.v.append(v[q] * F); b.n.append(n[q] * F); b.c.append(c[q]); b.uv.append(uv[q]); b.uv2.append(Vector2(cell * 2.0 + 0.5 - uv2[q].x, uv2[q].y) if txt else uv2[q])
	return b

## Splits long triangles, bakes occlusion into the vertex alpha, builds levels of detail.
var near: RefCounted # what it grows out of: that throws shade on it too, without being part of it
var own: Callable    # and how far it has got from there, 0 to 1: where the two meet it is shaded as the other one is, so there is no edge
func finish(split := 0.085, reach := 0.10) -> ArrayMesh:
	for pass_ in 4:
		var w: RefCounted = get_script().new(); var any := false
		for i in range(0, v.size(), 3):
			var k := 0; var best := 0.0; for q in 3: var l := v[i + q].distance_to(v[i + (q + 1) % 3]); if l > best: best = l; k = q
			var a := i + k; var b := i + (k + 1) % 3; var d := i + (k + 2) % 3
			if best <= split or int(fmod(uv[i].x, 32.0) * 0.5) >= 8: for q: int in [i, i + 1, i + 2]: w.v.append(v[q]); w.n.append(n[q]); w.c.append(c[q]); w.uv.append(uv[q]); w.uv2.append(uv2[q])
			else:
				any = true; var mv := (v[a] + v[b]) / 2; var mn := (n[a] + n[b]).normalized(); var mu := (uv2[a] + uv2[b]) / 2
				for t: Array in [[a, -1, d], [-1, b, d]]: for q: int in t: w.v.append(v[q] if q >= 0 else mv); w.n.append(n[q] if q >= 0 else mn); w.c.append(c[a]); w.uv.append(uv[a]); w.uv2.append(uv2[q] if q >= 0 else mu)
		v = w.v; n = w.n; c = w.c; uv = w.uv; uv2 = w.uv2; if not any: break
	var all: RefCounted = self; if near: all = get_script().new(); all.merge(self); all.merge(near)
	var tm: TriangleMesh = all.done().generate_triangle_mesh(); var under: TriangleMesh = near.done().generate_triangle_mesh() if near else null; var seen := {}; var dirs := []
	for q in 26: var y := 1.0 - (q + 0.5) / 26.0; var t := q * 2.39996; dirs.append(Vector3(cos(t) * sqrt(1.0 - y * y), y, sin(t) * sqrt(1.0 - y * y)))
	for i in v.size():
		var key := [v[i].snappedf(0.0004), n[i].snappedf(0.05)]
		if not seen.has(key):
			var o := v[i] + n[i] * 0.0012; var f := Basis(n[i].cross(Vector3.UP if absf(n[i].y) < 0.9 else Vector3.RIGHT).normalized(), n[i], Vector3.ZERO); f.z = f.x.cross(f.y); var s := 0.0; var sum := 0.0; var mine: float = own.call(v[i]) if near else 1.0
			for d: Vector3 in dirs:
				var w: float = d.y + 0.15; sum += w; var h := tm.intersect_ray(o, f * d) if mine > 0.0 else {}; if h: s += w * mine * clampf(1.0 - o.distance_to(h.position) / reach, 0.0, 1.0)
				if mine < 1.0: h = under.intersect_ray(o, f * d); if h: s += w * (1.0 - mine) * clampf(1.0 - o.distance_to(h.position) / reach, 0.0, 1.0)
			seen[key] = 1.0 - s / sum
		c[i].a = seen[key]
	var st := SurfaceTool.new(); st.create_from(done(), 0); st.index(); st.optimize_indices_for_cache(); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); im.generate_lods(40.0, 25.0, []); return im.get_mesh()

# ---------------------------------------------------------------- robots only

## Any closed solid: points, and faces as [loop of point numbers, material]. Convex edges are cut back by `bev` and shaded round;
## a null material leaves a face out. Hollows are fine, unlike in hull().
func solid(P: Array, faces: Array, bev := 0.003, xf := Transform3D.IDENTITY) -> void:
	if bare and faces.all(func(f: Array) -> bool: return f[1] == null or gone(f[1], 9.0)) and span(P) > 0.078: return
	var same := []
	for i in P.size(): # points in the same place are one point
		var k := i
		for j in i:
			if P[j].distance_squared_to(P[i]) < 1e-9: k = same[j]; break
		same.append(k)
	var L := []; var M := []; var N := []; var vol := 0.0
	for f: Array in faces:
		var l := []
		for i: int in f[0]:
			if l.is_empty() or same[i] != l[-1]: l.append(same[i])
		if l.size() > 1 and l[0] == l[-1]: l.pop_back()
		if l.size() < 3: continue
		var nn := Vector3.ZERO
		for i in l.size(): nn += P[l[i]].cross(P[l[(i + 1) % l.size()]])
		if nn.length_squared() < 1e-14: continue
		vol += nn.dot(P[l[0]]); L.append(l); M.append(f[1]); N.append(nn.normalized())
	if vol < 0.0:
		for i in L.size(): L[i].reverse(); N[i] = -N[i]
	var own := {} # directed edge: the face it belongs to
	for f in L.size():
		for i in L[f].size(): own[Vector2i(L[f][i], L[f][(i + 1) % L[f].size()])] = f
	var W := {} # how far each edge is cut back
	for e: Vector2i in own:
		if W.has(e): continue
		var w := 0.0; var f: int = own[e]; var g: int = own.get(Vector2i(e.y, e.x), -1)
		if g >= 0 and bev > 0.0 and M[f] != null and M[g] != null and N[f].dot(N[g]) < 0.955:
			var d: Vector3 = (P[e.y] - P[e.x]).normalized(); var cg := Vector3.ZERO
			for i: int in L[g]: cg += (P[i] - P[e.x]) / L[g].size()
			if N[f].dot(cg) < 0.0:
				w = minf(bev, P[e.x].distance_to(P[e.y]) * 0.4)
				for h: int in [f, g]:
					var t: Vector3 = N[h].cross(d); var x := 0.0
					for i: int in L[h]: x = maxf(x, absf(t.dot(P[i] - P[e.x])))
					w = minf(w, x * 0.36)
		W[e] = w; W[Vector2i(e.y, e.x)] = w
	var In := [] # each face's own corners, pulled in
	for f in L.size():
		var o := []; var cn: int = L[f].size()
		for i in cn:
			var a: int = L[f][(i + cn - 1) % cn]; var b: int = L[f][i]; var d: int = L[f][(i + 1) % cn]; var m1: Vector3 = N[f].cross(P[b] - P[a]).normalized(); var m2: Vector3 = N[f].cross(P[d] - P[b]).normalized()
			var w1: float = W[Vector2i(a, b)]; var w2: float = W[Vector2i(b, d)]; var k := m1.dot(m2); var det := 1.0 - k * k
			o.append(P[b] + (m1 * maxf(w1, w2) if det < 0.004 else m1 * ((w1 - k * w2) / det) + m2 * ((w2 - k * w1) / det)))
		In.append(o)
		if M[f] == null: continue
		var nf: Vector3 = N[f]
		if cn <= 4: emit(o, o.map(func(_q: Vector3) -> Vector3: return nf), nf, M[f], xf); continue
		var fr := face(Vector3.ZERO, nf).basis.inverse(); var flat := PackedVector2Array()
		for q: Vector3 in o: var z := fr * q; flat.append(Vector2(z.x, z.y))
		var t := Geometry2D.triangulate_polygon(flat)
		for i in range(0, t.size(), 3): emit([o[t[i]], o[t[i + 1]], o[t[i + 2]]], [nf, nf, nf], nf, M[f], xf)
	for e: Vector2i in own:
		if e.x > e.y or W[e] <= 0.0: continue
		var f: int = own[e]; var g: int = own[Vector2i(e.y, e.x)]
		emit([In[f][L[f].find(e.x)], In[f][L[f].find(e.y)], In[g][L[g].find(e.y)], In[g][L[g].find(e.x)]], [N[f], N[f], N[g], N[g]], N[f] + N[g], edge(M[f]), xf)
	for p in P.size(): # and the little faces that close the corners
		var f0 := -1
		for f in L.size():
			if p in L[f]: f0 = f; break
		if f0 < 0: continue
		var ring := []; var rn := []; var f := f0; var mm = null; var out := Vector3.ZERO
		for guard in 16:
			var i: int = L[f].find(p); var q: Vector3 = In[f][i]; if M[f] != null: mm = M[f]
			if ring.is_empty() or (ring[-1].distance_squared_to(q) > 1e-10 and ring[0].distance_squared_to(q) > 1e-10): ring.append(q); rn.append(N[f]); out += N[f]
			f = own.get(Vector2i(p, L[f][(i + L[f].size() - 1) % L[f].size()]), -1)
			if f < 0 or f == f0: break
		if ring.size() > 2 and mm != null: emit(ring, rn, out, edge(mm), xf)

## Solid through a stack of rings with the same number of points. m: one material, or one for every step between rings.
## ends: materials for the first and last ring, null for none, 0 for the same as next to it.
func form(R: Array, m: Array, bev := 0.003, xf := Transform3D.IDENTITY, ends := [0, 0]) -> void:
	var P := []; var F := []; var k: int = R[0].size(); var one: bool = m[0] is Color
	for r in R: P.append_array(Array(r))
	for i in R.size() - 1:
		for q in k: var e := (q + 1) % k; F.append([[i * k + q, i * k + e, (i + 1) * k + e, (i + 1) * k + q], m if one else m[i]])
	for e in 2:
		var mm = ends[e]; if mm is int: mm = m if one else m[-e]
		F.append([range(k - 1, -1, -1) if e == 0 else range((R.size() - 1) * k, R.size() * k), mm])
	solid(P, F, bev, xf)

## Level ring, the same on both sides. H runs down the right side from front to back: [x, z] or [x, z, rise].
static func rg(y: float, H: Array) -> Array:
	var o := []
	for p: Array in H: o.append(Vector3(p[0], y + (p[2] if p.size() > 2 else 0.0), p[1]))
	for i in range(H.size() - 1, -1, -1): var p: Array = H[i]; o.append(Vector3(-p[0], y + (p[2] if p.size() > 2 else 0.0), p[1]))
	return o
## Eight-sided level rings as in octo(): [y, half width, front z, back z, corner cut in x, corner cut in z, x offset].
func octs(secs: Array, m: Array, bev := 0.004, xf := Transform3D.IDENTITY, ends := [0, 0]) -> void: form(secs.map(func(q: Array) -> Array: return octo([q])), m, bev, xf, ends)
## Hull of points given as [half width, y, z] on both sides.
func pair(H: Array, m: Array, bev := 0.004, xf := Transform3D.IDENTITY) -> void:
	var o := []
	for p: Array in H: o.append(Vector3(p[0], p[1], p[2])); o.append(Vector3(-p[0], p[1], p[2]))
	hull(o, m, bev, xf)

## Paint on a flat face: outline in the frame's x, y.
func paint(poly: Array, m: Array, f: Transform3D, lift := 0.0005) -> void:
	var fl := PackedVector2Array(poly); var t := Geometry2D.triangulate_polygon(fl); var u3 := [Vector3.BACK, Vector3.BACK, Vector3.BACK]
	for i in range(0, t.size(), 3): emit(range(3).map(func(q: int) -> Vector3: return Vector3(fl[t[i + q]].x, fl[t[i + q]].y, lift)), u3, Vector3.BACK, m, f)
func hazard(poly: Array, m: Array, f: Transform3D, step := 0.05, tilt := 0.8) -> void: # slanted stripes cut to an outline
	var box := Rect2(poly[0], Vector2.ZERO)
	for p: Vector2 in poly: box = box.expand(p)
	var x := box.position.x - box.size.y * tilt; var y0 := box.position.y; var y1 := box.end.y
	while x < box.end.x:
		for q: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array(poly), PackedVector2Array([Vector2(x, y0), Vector2(x + step * 0.5, y0), Vector2(x + step * 0.5 + box.size.y * tilt, y1), Vector2(x + box.size.y * tilt, y1)])): paint(Array(q), m, f)
		x += step

## Smooth shape: sections [y, half width, front z, back z, squareness (2 round, 4 boxy), x offset], asked for a point with an angle
## in turns (0 is front, 0.25 the right side) and a height. Everything curved on the synth and the helmets is cut from one of these.
class Soft:
	var s: Array
	func _init(secs: Array) -> void: s = secs
	func at(u: float, y: float) -> Vector3:
		var i := 0
		while i < s.size() - 2 and y > s[i + 1][0]: i += 1
		var h: float = s[i + 1][0] - s[i][0]; var t := clampf((y - s[i][0]) / h, 0.0, 1.0); var g := []
		for k in range(1, 6):
			var p := []
			for j: int in [maxi(i - 1, 0), i, i + 1, mini(i + 2, s.size() - 1)]: p.append(float(s[j][k]) if s[j].size() > k else (2.4 if k == 4 else 0.0))
			var m0: float = (p[2] - p[0]) / maxf(1e-4, s[i + 1][0] - s[maxi(i - 1, 0)][0]) * h; var m1: float = (p[3] - p[1]) / maxf(1e-4, s[mini(i + 2, s.size() - 1)][0] - s[i][0]) * h # Hermite, so uneven spacing doesn't ripple
			g.append(p[1] * (2 * t * t * t - 3 * t * t + 1) + m0 * (t * t * t - 2 * t * t + t) + p[2] * (3 * t * t - 2 * t * t * t) + m1 * (t * t * t - t * t))
		var ca := -cos(u * TAU); var sa := sin(u * TAU); var e: float = 2.0 / g[3]; var mid: float = (g[1] + g[2]) * 0.5; var d: float = (g[2] - g[1]) * 0.5
		return Vector3(signf(sa) * pow(absf(sa), e) * g[0] + g[4], y, mid + signf(ca) * pow(absf(ca), e) * d)
	func out(u: float, y: float) -> Vector3:
		var e := 0.004; var y0 := maxf(y - e, s[0][0]); var y1 := minf(y + e, s[-1][0])
		return (at(u + e, y) - at(u - e, y)).cross(at(u, y1) - at(u, y0)).normalized() * -1.0

## A sheet of armour lying on a Soft shape. V: rows [height, first angle, last angle, rise in the middle] from bottom to top. t: how far it stands
## off the shape, sink: how deep its edge folds back. The rim is rounded and worn.
func shell(S: Soft, V: Array, nu: int, t: float, m: Array, sink := 0.004, xf := Transform3D.IDENTITY, rim := 0.0022) -> void:
	if gone(m, 9.0): return
	var R := V.size(); var full := V.map(func(q: Array) -> bool: return absf(absf(q[2] - q[1]) - 1.0) < 1e-4); var top := []; var nn := []; var In := []; var T := []
	for r in R:
		var a := []; var b := []; var c_ := []; var run := 0.0
		for q in nu + 1:
			var k := q / float(nu); var u := lerpf(V[r][1], V[r][2], k); var y: float = V[r][0] + (V[r][3] * (1.0 - pow(2.0 * k - 1.0, 2.0)) if V[r].size() > 3 else 0.0)
			var o := S.out(u, y); a.append(S.at(u, y) + o * t); b.append(o); if q: run += a[q].distance_to(a[q - 1])
			c_.append(Vector2(run, y))
		top.append(a); nn.append(b); T.append(c_)
	for r in R: # the rim is pulled in a little and rounded over
		var a := []
		for q in nu + 1:
			var p: Vector3 = top[r][q]
			if r == 0: p += (top[1][q] - p).normalized() * rim
			if r == R - 1: p += (top[R - 2][q] - p).normalized() * rim
			if not full[r] and q == 0: p += (top[r][1] - p).normalized() * rim
			if not full[r] and q == nu: p += (top[r][nu - 1] - p).normalized() * rim
			a.append(p)
		In.append(a)
	for r in R - 1:
		for q in nu: emit([In[r][q], In[r][q + 1], In[r + 1][q + 1], In[r + 1][q]], [nn[r][q], nn[r][q + 1], nn[r + 1][q + 1], nn[r + 1][q]], nn[r][q] + nn[r + 1][q + 1], m, xf, [T[r][q], T[r][q + 1], T[r + 1][q + 1], T[r + 1][q]])
	var loop := [] # two ends of a piece of rim, and a point further in
	for q in nu: loop.append([[0, q], [0, q + 1], [1, q]]); loop.append([[R - 1, q], [R - 1, q + 1], [R - 2, q]])
	for r in R - 1:
		if not (full[r] and full[r + 1]): loop.append([[r, 0], [r + 1, 0], [r, 1]]); loop.append([[r, nu], [r + 1, nu], [r, nu - 1]])
	for e: Array in loop:
		var a: Array = e[0]; var b: Array = e[1]; var pa: Vector3 = top[a[0]][a[1]]; var pb: Vector3 = top[b[0]][b[1]]; var na: Vector3 = nn[a[0]][a[1]]; var nb: Vector3 = nn[b[0]][b[1]]
		var sd: Vector3 = pa - top[e[2][0]][e[2][1]]; var al := (pb - pa).normalized(); sd = (sd - na * sd.dot(na) - al * sd.dot(al)).normalized(); pa -= na * rim; pb -= nb * rim
		emit([In[a[0]][a[1]], In[b[0]][b[1]], pb, pa], [na, nb, (nb + sd * 1.4).normalized(), (na + sd * 1.4).normalized()], na + sd, edge(m), xf); emit([pa, pb, pb - nb * sink, pa - na * sink], [sd, sd, sd, sd], sd, m, xf)
## Closed smooth body with rings at the given heights.
func body(S: Soft, ys: Array, nu: int, m: Array, xf := Transform3D.IDENTITY, caps_ := true) -> void: skin(ys.map(func(y: float) -> PackedVector3Array: return PackedVector3Array(range(nu).map(func(q: int) -> Vector3: return S.at(q / float(nu), y)))), m[0], m[1], xf, caps_)

func _copy(w: RefCounted, q: int) -> void: v.append(w.v[q]); n.append(w.n[q]); c.append(w.c[q]); uv.append(w.uv[q]); uv2.append(w.uv2[q])
static func _key(a: Vector3, b: Vector3) -> Array: a = a.snappedf(0.0002); b = b.snappedf(0.0002); return [a, b] if a < b else [b, a]
func _mix(w: RefCounted, i: int, q: int, shade: Callable) -> void: # 0 to 2 are corners, 3 to 5 the middles of the sides after them
	if q < 3: _copy(w, i + q); return
	var a := i + q - 3; var b := i + (q - 2) % 3; var p: Vector3 = (w.v[a] + w.v[b]) * 0.5; var nn: Vector3 = (w.n[a] + w.n[b]).normalized(); var k: Color = w.c[a]; k.a = shade.call(p, nn)
	v.append(p); n.append(nn); c.append(k); uv.append(w.uv[a]); uv2.append((w.uv2[a] + w.uv2[b]) * 0.5)

## finish() for robots: takes out every triangle that other pieces of the same part hide, darkens the hollows, and cuts a triangle
## only where the shade changes along its side.
func bake(reach := 0.09, tol := 0.10, fine := 0.035) -> ArrayMesh:
	var tm := done().generate_triangle_mesh(); var seen := {}; var dirs := []
	for q in 30: var y := 1.0 - (q + 0.5) / 30.0; var t := q * 2.39996; dirs.append(Vector3(cos(t) * sqrt(1.0 - y * y), y, sin(t) * sqrt(1.0 - y * y)))
	var frame := func(nn: Vector3) -> Basis: var f := Basis(nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized(), nn, Vector3.ZERO); f.z = f.x.cross(f.y); return f
	var w: RefCounted = get_script().new()
	for i in range(0, v.size(), 3):
		var g := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized(); var f: Basis = frame.call(g); var free := false; var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		for o: Vector3 in [mid, mid.lerp(v[i], 0.9), mid.lerp(v[i + 1], 0.9), mid.lerp(v[i + 2], 0.9), mid.lerp((v[i] + v[i + 1]) / 2, 0.8), mid.lerp((v[i + 1] + v[i + 2]) / 2, 0.8), mid.lerp((v[i] + v[i + 2]) / 2, 0.8), mid.lerp(v[i], 0.45), mid.lerp(v[i + 1], 0.45), mid.lerp(v[i + 2], 0.45)]:
			for d: Vector3 in dirs:
				if not tm.intersect_ray(o + g * 0.0006, f * d): free = true; break
			if free: break
		if free: w._copy(self, i); w._copy(self, i + 1); w._copy(self, i + 2)
	var shade := func(p: Vector3, nn: Vector3) -> float:
		var key := [p.snappedf(0.0004), nn.snappedf(0.05)]
		if not seen.has(key):
			var o := p + nn * 0.0012; var f: Basis = frame.call(nn); var s := 0.0; var sum := 0.0
			for d: Vector3 in dirs:
				var k: float = d.y + 0.15; sum += k; var h := tm.intersect_ray(o, f * d); if h: s += k * clampf(1.0 - o.distance_to(h.position) / reach, 0.0, 1.0)
			seen[key] = 1.0 - s / sum
		return seen[key]
	for i in w.v.size(): var k: Color = w.c[i]; k.a = shade.call(w.v[i], w.n[i]); w.c[i] = k
	for pass_ in 3:
		var cut := {}; var x: RefCounted = get_script().new()
		for i in range(0, w.v.size(), 3):
			if int((w.uv[i].x + 0.1) * 0.5) >= 8: continue
			for q in 3:
				var a: int = i + q; var b: int = i + (q + 1) % 3
				if w.v[a].distance_to(w.v[b]) < fine: continue
				var key := _key(w.v[a], w.v[b])
				if not cut.has(key) and absf(shade.call((w.v[a] + w.v[b]) * 0.5, (w.n[a] + w.n[b]).normalized()) - (w.c[a].a + w.c[b].a) * 0.5) > tol: cut[key] = true
		if cut.is_empty(): break
		for i in range(0, w.v.size(), 3):
			var on := [cut.has(_key(w.v[i], w.v[i + 1])), cut.has(_key(w.v[i + 1], w.v[i + 2])), cut.has(_key(w.v[i + 2], w.v[i]))]; var k := on.count(true); var t := [[0, 1, 2]]
			if k == 3: t = [[0, 3, 5], [3, 1, 4], [5, 4, 2], [3, 4, 5]]
			elif k == 1: var s := on.find(true); t = [[s, 3 + s, (s + 2) % 3], [3 + s, (s + 1) % 3, (s + 2) % 3]]
			elif k == 2: var s := (on.find(false) + 1) % 3; var e := (s + 1) % 3; t = [[3 + s, e, 3 + e], [s, 3 + s, 3 + e], [s, 3 + e, (s + 2) % 3]]
			for l: Array in t: for q: int in l: x._mix(w, i, q, shade)
		w = x
	v = w.v; n = w.n; c = w.c; uv = w.uv; uv2 = w.uv2
	var st := SurfaceTool.new(); st.create_from(done(), 0); st.index(); st.optimize_indices_for_cache(); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays()); im.generate_lods(40.0, 25.0, []); return im.get_mesh()

# ---------------------------------------------------------------- armour from a cage

const MIRROR := Vector3(-1, 1, 1)
static func pick(V: Array, i: int) -> Vector3: return V[i] if i >= 0 else V[~i] * MIRROR
## Armour cut from a cage of points. V: points of the right half. F: facets, as lists of point numbers; ~i is point i on the left. The plate
## keeps `gap` from its own outline, stands `lift` off the cage and is `t` thick. sub 0 leaves the facets flat with worked edges; 1 or more
## rounds them over, `hold` (0 to 1) saying how much of the cage's corners survives. mid: a point inside, to tell out from in.
func slab(V: Array, F: Array, m: Array, gap := 0.0022, t := 0.012, bev := 0.003, lift := 0.0, sub := 0, hold := 0.35, mid := Vector3.INF) -> void:
	var P := []; var id := {}; var L := []
	for f: Array in F:
		var l := []
		for i: int in f:
			if i < 0 and absf(V[~i].x) < 1e-5: i = ~i
			if not id.has(i): id[i] = P.size(); P.append(pick(V, i))
			if l.is_empty() or l[-1] != id[i]: l.append(id[i])
		if l[0] == l[-1]: l.pop_back()
		if l.size() > 2: L.append(l)
	if mid == Vector3.INF: mid = Vector3.ZERO; for p: Vector3 in P: mid.y += p.y / P.size()
	for l: Array in L:
		var nn := Vector3.ZERO; var c_ := Vector3.ZERO
		for i in l.size(): nn += P[l[i]].cross(P[l[(i + 1) % l.size()]]); c_ += P[l[i]] / l.size()
		if nn.dot(c_ - mid) < 0.0: l.reverse()
	for s in sub: var q := _soften(P, L, hold); P = q[0]; L = q[1]
	var N := []; for p in P: N.append(Vector3.ZERO)
	var E := {}
	for l: Array in L:
		var nn := Vector3.ZERO; for i in l.size(): nn += P[l[i]].cross(P[l[(i + 1) % l.size()]])
		for i in l.size(): N[l[i]] += nn; E[Vector2i(l[i], l[(i + 1) % l.size()])] = true
	for i in N.size(): N[i] = N[i].normalized()
	var nxt := {}; var prv := {}
	for e: Vector2i in E: if not E.has(Vector2i(e.y, e.x)): nxt[e.x] = e.y; prv[e.y] = e.x
	var In := {} # which way is inwards along the outline
	for i: int in nxt:
		if not prv.has(i): In[i] = Vector3.ZERO; continue
		var m1: Vector3 = N[i].cross(P[i] - P[prv[i]]).normalized(); var m2: Vector3 = N[i].cross(P[nxt[i]] - P[i]).normalized(); In[i] = (m1 + m2) / maxf(0.5, 1.0 + m1.dot(m2))
	var top := []; for i in P.size(): top.append(P[i] + N[i] * lift + In.get(i, Vector3.ZERO) * gap)
	if sub == 0:
		var Q := top.duplicate(); var lo := {}; var S := []; for l: Array in L: S.append([l, m])
		for i in P.size(): lo[i] = Q.size(); Q.append(P[i] + N[i] * (lift - t) + In.get(i, Vector3.ZERO) * gap)
		for l: Array in L: var k := l.map(func(i: int) -> int: return lo[i]); k.reverse(); S.append([k, null])
		for i: int in nxt: S.append([[nxt[i], i, lo[i], lo[nxt[i]]], m])
		solid(Q, S, bev); return
	var top2 := []; for i in P.size(): top2.append(top[i] + In.get(i, Vector3.ZERO) * bev)
	for l: Array in L:
		var o := l.map(func(i: int) -> Vector3: return top2[i]); var on := l.map(func(i: int) -> Vector3: return N[i]); var s := Vector3.ZERO; for k: Vector3 in on: s += k
		emit(o, on, s, m, Transform3D.IDENTITY)
	for i: int in nxt:
		var k: int = nxt[i]; var a: Vector3 = top[i] - N[i] * bev; var b: Vector3 = top[k] - N[k] * bev; var sa: Vector3 = -In[i].normalized(); var sb: Vector3 = -In[k].normalized()
		emit([top2[i], top2[k], b, a], [N[i], N[k], (N[k] + sb * 1.4).normalized(), (N[i] + sa * 1.4).normalized()], N[i] + sa, edge(m), Transform3D.IDENTITY); emit([a, b, b - N[k] * t, a - N[i] * t], [sa, sb, sb, sa], sa + sb, m, Transform3D.IDENTITY)
## Several plates of one form: the cage is rounded over as a whole and only then cut apart, so the plates run into each other.
## Gr: [facets, material, lift] for each plate. Afterwards `hit` finds points on it.
var form_ := []
func plates(V: Array, Gr: Array, gap := 0.0014, t := 0.016, bev := 0.004, sub := 2, hold := 0.3, mid := Vector3.INF) -> void:
	var P := []; var id := {}; var L := []; var own := []
	for g in Gr.size():
		for f: Array in Gr[g][0]:
			var l := []
			for i: int in f:
				if i < 0 and absf(V[~i].x) < 1e-5: i = ~i
				if not id.has(i): id[i] = P.size(); P.append(pick(V, i))
				l.append(id[i])
			L.append(l); own.append(g)
	if mid == Vector3.INF: mid = Vector3.ZERO; for p: Vector3 in P: mid.y += p.y / P.size()
	for l: Array in L:
		var nn := Vector3.ZERO; var c_ := Vector3.ZERO
		for i in l.size(): nn += P[l[i]].cross(P[l[(i + 1) % l.size()]]); c_ += P[l[i]] / l.size()
		if nn.dot(c_ - mid) < 0.0: l.reverse()
	for s in sub:
		var o2 := []; for f in L.size(): for i in L[f].size(): o2.append(own[f])
		var q := _soften(P, L, hold); P = q[0]; L = q[1]; own = o2
	var N := []; for p in P: N.append(Vector3.ZERO)
	for l: Array in L:
		var nn := Vector3.ZERO; for i in l.size(): nn += P[l[i]].cross(P[l[(i + 1) % l.size()]])
		for i: int in l: N[i] += nn
	for i in N.size(): N[i] = N[i].normalized()
	form_ = [P, L, N]
	for g in Gr.size(): _plate(P, L.filter(func(_l: Array) -> bool: return true) if Gr.size() == 1 else range(L.size()).filter(func(f: int) -> bool: return own[f] == g).map(func(f: int) -> Array: return L[f]), N, Gr[g][1], gap, t, bev, Gr[g][2])
## Where a line from `o` along `d` first meets the last form made by `plates`, as a frame looking out.
func hit(o: Vector3, d: Vector3, lift := 0.0) -> Transform3D:
	var best := INF; var at := Transform3D(Basis(), o); d = d.normalized()
	for l: Array in form_[1]:
		for i in range(1, l.size() - 1):
			var a: Vector3 = form_[0][l[0]]; var b: Vector3 = form_[0][l[i]]; var c_: Vector3 = form_[0][l[i + 1]]; var h: Variant = Geometry3D.ray_intersects_triangle(o, d, a, b, c_)
			if h == null: continue
			var k: float = o.distance_to(h)
			if k >= best: continue
			best = k; var w := Geometry3D.get_triangle_barycentric_coords(h, a, b, c_); var nn: Vector3 = (form_[2][l[0]] * w.x + form_[2][l[i]] * w.y + form_[2][l[i + 1]] * w.z).normalized(); at = face(h + nn * lift, nn)
	return at
func move(p: Vector3) -> void: for i in v.size(): v[i] += p
func _plate(P: Array, L: Array, N: Array, m: Array, gap: float, t: float, bev: float, lift: float) -> void:
	var E := {}; var used := {}
	for l: Array in L: for i in l.size(): E[Vector2i(l[i], l[(i + 1) % l.size()])] = true; used[l[i]] = true
	var nxt := {}; var prv := {}
	for e: Vector2i in E: if not E.has(Vector2i(e.y, e.x)): nxt[e.x] = e.y; prv[e.y] = e.x
	var In := {}
	for i: int in nxt:
		if not prv.has(i): In[i] = Vector3.ZERO; continue
		var m1: Vector3 = N[i].cross(P[i] - P[prv[i]]).normalized(); var m2: Vector3 = N[i].cross(P[nxt[i]] - P[i]).normalized(); In[i] = (m1 + m2) / maxf(0.5, 1.0 + m1.dot(m2))
	var top := {}; var top2 := {}; for i: int in used: top[i] = P[i] + N[i] * lift + In.get(i, Vector3.ZERO) * gap; top2[i] = top[i] + In.get(i, Vector3.ZERO) * bev
	for l: Array in L:
		var o := l.map(func(i: int) -> Vector3: return top2[i]); var on := l.map(func(i: int) -> Vector3: return N[i]); var s := Vector3.ZERO; for k: Vector3 in on: s += k
		emit(o, on, s, m, Transform3D.IDENTITY)
	for i: int in nxt:
		var k: int = nxt[i]; var a: Vector3 = top[i] - N[i] * bev; var b: Vector3 = top[k] - N[k] * bev; var sa: Vector3 = -In[i].normalized(); var sb: Vector3 = -In[k].normalized()
		emit([top2[i], top2[k], b, a], [N[i], N[k], (N[k] + sb * 1.4).normalized(), (N[i] + sa * 1.4).normalized()], N[i] + sa, edge(m), Transform3D.IDENTITY); emit([a, b, b - N[k] * t, a - N[i] * t], [sa, sb, sb, sa], sa + sb, m, Transform3D.IDENTITY)
## One round of smoothing after Catmull and Clark. Sharp corners of the outline stay where they are.
func _soften(P: Array, L: Array, hold: float) -> Array:
	var O := []; var FP := []; var EF := {}; var VF := {}
	for f in L.size():
		var c_ := Vector3.ZERO; for i: int in L[f]: c_ += P[i] / L[f].size(); VF.get_or_add(i, []).append(f)
		FP.append(c_); for i in L[f].size(): var a: int = L[f][i]; var b: int = L[f][(i + 1) % L[f].size()]; EF.get_or_add(Vector2i(mini(a, b), maxi(a, b)), []).append(f)
	var nb := {}; var rim := {}
	for e: Vector2i in EF:
		nb.get_or_add(e.x, []).append(e.y); nb.get_or_add(e.y, []).append(e.x)
		if EF[e].size() == 1: rim.get_or_add(e.x, []).append(e.y); rim.get_or_add(e.y, []).append(e.x)
	for i in P.size():
		var p: Vector3 = P[i]
		if rim.has(i):
			var a: Vector3 = P[rim[i][0]]; var b: Vector3 = P[rim[i][-1]]
			O.append(p if rim[i].size() != 2 or (p - a).normalized().dot((b - p).normalized()) < 0.55 else (p * 6.0 + a + b) / 8.0); continue
		var n_ := float(nb[i].size()); var fs := Vector3.ZERO; var es := Vector3.ZERO; for f: int in VF[i]: fs += FP[f] / n_
		for k: int in nb[i]: es += (P[k] + p) * 0.5 / n_
		O.append(((fs + es * 2.0 + p * (n_ - 3.0)) / n_).lerp(p, hold))
	var ei := {}
	for e: Vector2i in EF:
		ei[e] = O.size(); var h: Vector3 = (P[e.x] + P[e.y]) * 0.5; O.append(h if EF[e].size() == 1 else ((h * 2.0 + FP[EF[e][0]] + FP[EF[e][1]]) / 4.0).lerp(h, hold))
	var o0 := O.size(); O.append_array(FP); var out := []
	for f in L.size():
		var l: Array = L[f]; var k := l.size()
		for i in k: var a: int = l[(i + k - 1) % k]; var b: int = l[i]; var d: int = l[(i + 1) % k]; out.append([b, ei[Vector2i(mini(b, d), maxi(b, d))], o0 + f, ei[Vector2i(mini(a, b), maxi(a, b))]])
	return [O, out]
## The same plate on both sides.
func slabs(V: Array, F: Array, m: Array, gap := 0.0022, t := 0.012, bev := 0.003, lift := 0.0, sub := 0, hold := 0.35, mid := Vector3.INF) -> void:
	slab(V, F, m, gap, t, bev, lift, sub, hold, mid); slab(V, F.map(func(l: Array) -> Array: return l.map(func(i: int) -> int: return ~i)), m, gap, t, bev, lift, sub, hold, mid * MIRROR if mid != Vector3.INF else mid)
## A frame on a facet of the cage: x and y from -1 to 1 across it, first corner bottom left, going round. z looks out, away from `mid`.
static func spot(V: Array, q: Array, x := 0.0, y := 0.0, lift := 0.0, mid := Vector3.ZERO) -> Transform3D:
	var a := pick(V, q[0]); var b := pick(V, q[1]); var c_ := pick(V, q[2]); var d := pick(V, q[3 % q.size()]); x = x * 0.5 + 0.5; y = y * 0.5 + 0.5
	var p := a.lerp(b, x).lerp(d.lerp(c_, x), y); var n_ := (c_ - a).cross(d - b).normalized(); if n_.dot(p - mid) < 0.0: n_ = -n_
	return face(p + n_ * lift, n_)
## Cut from plate: any outline in (z, y), hollows and holes and all, `w` to each side (a number, or a Callable that takes the point), with a
## rounded edge `bev` wide. Corners may carry their own radius as a third number, else they get `r`.
static func rounded(P: Array, r := 0.004, step := 0.38, least := 0.0) -> Array: # least: for the corners that stick out
	var o := []; var n := P.size(); var way := -1.0 if Geometry2D.is_polygon_clockwise(PackedVector2Array(P.map(func(e: Variant) -> Vector2: return Vector2(e.x, e.y)))) else 1.0
	for i in n:
		var p := Vector2(P[i].x, P[i].y); var a := Vector2(P[i - 1].x, P[i - 1].y) - p; var c := Vector2(P[(i + 1) % n].x, P[(i + 1) % n].y) - p; var rr: float = P[i].z if P[i] is Vector3 else r; if (-a).cross(c) * way * signf(least) > 0.0: rr = maxf(rr, absf(least))
		var turn_ := PI - absf(a.angle_to(c)); var k := minf(rr * tan(turn_ / 2.0), minf(a.length(), c.length()) * 0.47); if k < 0.0003 or turn_ < 0.05: o.append(p); continue
		var q0 := p + a.normalized() * k; var q1 := p + c.normalized() * k; var m := maxi(2, int(ceilf(turn_ / step)))
		for j in m + 1: var t := j / float(m); o.append(q0.lerp(p, t).lerp(p.lerp(q1, t), t))
	return o
func cut(P: Array, w: Variant, m: Array, bev := 0.003, holes := [], r := 0.004, xf := Transform3D.IDENTITY, steps := 2) -> void:
	var rim: Array = edge(m); var loops := []; var wide: Callable = w if w is Callable else func(_p: Vector2) -> float: return w
	for h in holes.size() + 1:
		var O := rounded(P if h == 0 else holes[h - 1], r, 0.38, bev * (1.04 if h == 0 else -1.04)); if Geometry2D.is_polygon_clockwise(PackedVector2Array(O)) == (h == 0): O.reverse()
		var N := []; var I := []; var n := O.size()
		for i in n:
			var e0: Vector2 = (O[i] - O[i - 1]).normalized(); var e1: Vector2 = (O[(i + 1) % n] - O[i]).normalized(); var n0 := Vector2(e0.y, -e0.x); var nn := (n0 + Vector2(e1.y, -e1.x)).normalized(); N.append(nn); I.append(nn / maxf(0.55, nn.dot(n0)))
		for pass_ in 3: for i in n: var k := (i + 1) % n; var a: Vector2 = O[i] - I[i] * bev; var c_: Vector2 = O[k] - I[k] * bev; if (c_ - a).dot(O[k] - O[i]) < 0.0: var t := (a + c_) / 2.0; I[i] = (O[i] - t) / bev; I[k] = (O[k] - t) / bev # where the edge is wider than the corner is round
		var R := []
		for g: float in [-1.0, 1.0]:
			for j in steps + 1:
				var f := j / float(steps) * PI / 2.0; var ring := []; for i in n: var q: Vector2 = O[i] - I[i] * bev * (1.0 - cos(f)); ring.append([Vector3(g * (wide.call(O[i]) - bev * (1.0 - sin(f))), q.y, q.x), Vector3(g * sin(f), N[i].y * cos(f), N[i].x * cos(f)), q])
				R.append(ring)
			for j in steps:
				var a: Array = R[R.size() - steps - 1 + j]; var c_: Array = R[R.size() - steps + j]
				for i in n: var k := (i + 1) % n; emit([a[i][0], a[k][0], c_[k][0], c_[i][0]], [a[i][1], a[k][1], c_[k][1], c_[i][1]], a[i][1] + c_[k][1], rim, xf)
		for i in n: var k := (i + 1) % n; var a: Array = R[0]; var c_: Array = R[steps + 1]; emit([a[i][0], a[k][0], c_[k][0], c_[i][0]], [a[i][1], a[k][1], c_[k][1], c_[i][1]], a[i][1] + a[k][1], m, xf)
		loops.append([R[steps], R[steps * 2 + 1]])
	for s in 2:
		var L: Array = loops[0][s].duplicate()
		for h in range(1, loops.size()):
			var H: Array = loops[h][s]; var bi := 0; var bj := 0; var best := INF
			for i in L.size(): for j in H.size(): var d: float = (L[i][2] as Vector2).distance_squared_to(H[j][2]); if d < best: best = d; bi = i; bj = j
			L = L.slice(0, bi + 1) + H.slice(bj) + H.slice(0, bj + 1) + L.slice(bi)
		for i in range(L.size() - 1, -1, -1): if (L[i][2] as Vector2).distance_squared_to(L[i - 1][2]) < 1e-12: L.remove_at(i)
		var x := Vector3(-1.0 if s == 0 else 1.0, 0, 0); var T_ := Geometry2D.triangulate_polygon(PackedVector2Array(L.map(func(e: Array) -> Vector2: return e[2]))); if T_.is_empty(): T_ = Geometry2D.triangulate_delaunay(PackedVector2Array(L.map(func(e: Array) -> Vector2: return e[2])))
		if T_.is_empty(): push_error("cut: no faces, %s" % str(P[0]))
		for i in range(0, T_.size(), 3): emit([L[T_[i]][0], L[T_[i + 1]][0], L[T_[i + 2]][0]], [x, x, x], x, m, xf)
