class_name Kit
## Draws buildings. The arena says "a block this big goes here"; the kit decides what that looks like:
## bolted human steel, alien enamel, or ancient masonry. Each design is built once and then instanced.
## Material is Vector2(layer in tex/, extra gloss).

const STEEL := Vector2(0, 0.0); const RUST := Vector2(1, 0.0); const STONE := Vector2(2, 0.0); const SCALE := Vector2(3, 0.1); const ROCK := Vector2(4, 0.0)
const DECK := Vector2(7, 0.0); const PEARL := Vector2(9, 0.0); const SLAB := Vector2(10, 0.0); const CLEAN := Vector2(11, 0.0); const LIT := Vector2(0, 0)
const CONC := Vector2(12, 0.0); const TRACK := Vector2(13, 0.0); const CLIFF := Vector2(14, 0.0); const DRYWALL := Vector2(15, 0.0); const BARK := Vector2(16, 0.0); const FLOOR := Vector2(17, 0.0); const IRON := Vector2(18, 0.0); const PLATED := Vector2(19, 0.0); const EARTH := Vector2(20, 0.0); const STAIN := Vector2(21, 0.0)

var style: String
var main: Color      # wall
var trim: Color      # structure, slabs
var lit: Color       # light
var whole: Mesh      # a finished mesh that stands in for `base`
var extra: Color     # third colour: gold on alien work, rust on human, dark stone on ancient
var face := Vector2(12, 0.0) # what outer walls are made of, in the cities
var finish := ""     # and how they are dressed
var lamp_at := 0.4   # how many windows have a light on
var clean := false   # laboratories: no rust, no dents
var base := Parts.Builder.new()
var det := Parts.Builder.new()   # small parts, only drawn close up
var dec := Parts.Builder.new()   # stencils
var vine := Parts.Builder.new()
var far := Parts.Builder.new()   # what stands in for `base` a long way off, for small things there are many of
var leafy := 0.0
var barren := false       # nothing grows here
var pool := "3c7d78"      # still water in a channel
var shell_col := "bfa9c9" # tendrils
var root_col := "c8a488"  # arches of living rock
var cast := "b9ab9c"  # colour of old concrete
var growth := "8c8a3a"  # colour of whatever grows on the ledges
var lamps: Array = []
var strewn := []           # loose stones, laid on the ground where the thing is put: [position, size, colour, material, turn]
var loose := false        # whether there is uneven ground to lay them on
var rng := RandomNumberGenerator.new()
var droop := 1.0          # how long moss hangs. On a small planet half of it points at the sky, and long hair doesn't do that

func _init(c: Dictionary, s: int) -> void:
	style = c.style; clean = c.get("clean", false); face = Vector2(c.get("face", 12), 0.0); finish = c.get("finish", ""); lamp_at = c.get("windows", 0.4); leafy = c.get("leafy", 0.0); barren = c.get("barren", false); cast = c.get("cast", cast); pool = c.water_col[0] if c.has("still") else pool; shell_col = c.get("shell_col", shell_col); root_col = c.get("root_col", root_col); growth = c.get("growth", growth); rng.seed = s; droop = 0.32 if c.get("kind", "") == "belt" else 1.0
	main = Parts.solid(c.build[0]); trim = Parts.solid(c.build[1]); lit = Parts.glow(c.build[2]); extra = Parts.solid(c.get("third", {"human": "7a4a2c", "alien": "c9a04a", "stone": "8d8473"}[style]))

static func sides(s: Vector3) -> Array:
	return [[Transform3D(Basis(), Vector3(0, 0, s.z / 2)), s.x, s.y], [Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -s.z / 2)), s.x, s.y],
		[Transform3D(Basis(Vector3.UP, PI / 2), Vector3(s.x / 2, 0, 0)), s.z, s.y], [Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-s.x / 2, 0, 0)), s.z, s.y]]
static func top(s: Vector3, sgn := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, -sgn * PI / 2), Vector3(0, sgn * s.y / 2, 0))

func moss_tone() -> Color: return vary(Parts.solid(growth), 0.18)
func shade(c: Color, k: float) -> Color: return Color(c.r * k, c.g * k, c.b * k, c.a)
func vary(c: Color, k := 0.12) -> Color: return shade(c, 1.0 + rng.randf_range(-k, k))
func bx(b: Parts.Builder, xf: Transform3D, at: Vector3, s: Vector3, c: Color, m: Vector2, bev := 0.03, rot := Vector3.ZERO) -> void:
	var h := s * 0.5; bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.6); var i0 := b.v.size(); var f := xf * Transform3D(Basis.from_euler(rot), at)
	b.loft([[-h.y, h.x - bev, h.z - bev, bev], [-h.y + bev, h.x, h.z, bev], [h.y - bev, h.x, h.z, bev], [h.y, h.x - bev, h.z - bev, bev]], c, m, f)
	if bev < 0.13: b.fine_box(i0, f.basis, s, bev * 1.2)
func decal(cell: int, cx: float, cy: float, w: float, h: float, xf: Transform3D, c := Color.WHITE, z := 0.075) -> void:
	var u := Vector2(cell % 4, cell / 4) * 0.25; var P := [Vector3(cx - w / 2, cy + h / 2, z), Vector3(cx + w / 2, cy + h / 2, z), Vector3(cx + w / 2, cy - h / 2, z), Vector3(cx - w / 2, cy - h / 2, z)]
	var U := [u, u + Vector2(0.25, 0), u + Vector2(0.25, 0.25), u + Vector2(0, 0.25)]
	for i: int in [0, 1, 2, 0, 2, 3]: dec.v.append(xf * P[i]); dec.n.append(xf.basis.z.normalized()); dec.c.append(c); dec.uv.append(U[i]); dec.uv2.append(Vector2.ZERO)
func leaf(at: Vector3, size: float, b: Basis, tone := 1.0) -> void: _card(at, size * 1.5, size * 1.5, b, tone, Vector2(0.0, 0.25)) # a patch of ivy
## Any cell of the leaf sheet, standing or hanging where it is put.
func grow(cell: int, at: Vector3, w: float, h: float, b := Basis(), tone := 0.8) -> void: _card(at, w, h, b, tone, Vector2(cell % 4, cell / 4) * 0.25)
func strand(at: Vector3, w: float, h: float, b: Basis, tone := 0.9) -> void: _card(at - Vector3.UP * h * 0.5, w, h, b, tone, Vector2(0.75, 0.0)) # creepers hanging from `at`
func _card(at: Vector3, w: float, h: float, b: Basis, tone: float, o: Vector2) -> void:
	if barren: return
	for i: int in [0, 1, 2, 0, 2, 3]:
		var q := Vector2([-0.5, 0.5, 0.5, -0.5][i], [0.5, 0.5, -0.5, -0.5][i]); vine.v.append(at + b * Vector3(q.x * w, q.y * h, 0)); vine.n.append((b.z + Vector3.UP * 0.6).normalized()); vine.c.append(Color(tone, 0.4 * (0.5 - q.y), 0.0)); vine.uv.append(o + Vector2(q.x + 0.5, 0.5 - q.y) * 0.246 + Vector2(0.002, 0.002)); vine.uv2.append(Vector2.ZERO)

## A solid block of the given size centred on xf. role: 0 wall, 1 structure or slab, 2 light. floor_y is the ground in block space.
func block(xf: Transform3D, s: Vector3, role: int, floor_y := -99.0) -> void:
	if role == 2: _light(xf, s); return
	match style:
		"human": _human(xf, s, role)
		"alien": _alien(xf, s, role)
		_: _stone(xf, s, role, floor_y)

func _light(xf: Transform3D, s: Vector3) -> void:
	var ax := s.max_axis_index(); var L: float = s[ax]; var th := maxf(0.05, (s.x + s.y + s.z - L) * 0.5); var dir := Vector3.ZERO; dir[ax] = 1.0
	if L > 40.0 or minf(s.x, s.z) > 1.0: base.loft([[-s.y / 2, s.x / 2, s.z / 2, 0.1], [s.y / 2, s.x / 2, s.z / 2, 0.1]], lit, LIT, xf); return
	match style:
		"alien": base.sweep([-dir * L * 0.5, -dir * L * 0.44, dir * L * 0.44, dir * L * 0.5], [th * 0.15, th * 0.75, th * 0.75, th * 0.15], lit, LIT, xf, 8, 3)
		_:
			var in_ := Vector3.ONE * 1.02; in_[ax] = 0.96; bx(base, xf, Vector3.ZERO, s * in_, lit, LIT, 0.0)
			var n := int(L / 0.55) + 1
			for k in n + 1:
				var cl := Vector3.ONE * th * 1.9; cl[ax] = 0.07 if k % n else 0.16; bx(det, xf, dir * (k / float(n) - 0.5) * L, cl, trim if style == "human" else extra, STEEL if style == "human" else SLAB, 0.01)

# ---------------------------------------------------------------- human: plate, bolts, vents, conduit

func _human(xf: Transform3D, s: Vector3, role: int) -> void:
	var PAINT := CLEAN if clean else STEEL
	var c := main if role == 0 else trim
	bx(base, xf, Vector3.ZERO, s, shade(trim, 0.7), STEEL, 0.05)
	for sg: float in [1.0, -1.0]: # decks
		var t := xf * top(s, sg); var nx := maxi(1, int(roundf(s.x / 2.0))); var nz := maxi(1, int(roundf(s.z / 2.0)))
		if nx * nz > 60: nx = 6; nz = 6
		for i in nx: for j in nz: base.plate((i + 0.5) / nx * s.x - s.x / 2, (j + 0.5) / nz * s.z - s.z / 2, s.x / nx - 0.05, s.z / nz - 0.05, 0.025, 0.02, vary(trim if role == 1 else shade(c, 0.85)), DECK, t)
	for f: Array in sides(s):
		var t: Transform3D = xf * f[0]; var w: float = f[1]; var h: float = f[2]
		if w < 0.35: continue
		if h < 0.9: # edge of a slab: channel, stripes
			base.plate(0, 0, w - 0.04, h * 0.7, 0.05, 0.03, vary(c), STEEL, t)
			for k in int(w / 0.8): det.bolt(Vector3((k + 0.5) / int(w / 0.8) * w - w / 2, 0, 0.05), 0.035, extra, STEEL, t)
			if w > 2.5: for k in int(w / 1.1): decal(8, (k + 0.5) / int(w / 1.1) * w - w / 2, -h * 0.02, 1.05, h * 2.0, t, Color(0.85, 0.85, 0.85), 0.06)
			continue
		for sg in [-1, 1]: base.plate(sg * (w / 2 - 0.09), 0, 0.18, h, 0.075, 0.03, vary(trim), STEEL, t) # corner irons
		var iw := w - 0.36
		if iw < 0.4: continue
		var nx := maxi(1, int(roundf(iw / 1.8))); var ny := maxi(1, int(roundf(h / 1.9)))
		for j in ny + 1: base.plate(0, clampf(j / float(ny) * h - h / 2, -h / 2 + 0.06, h / 2 - 0.06), iw, 0.12, 0.085, 0.03, vary(trim), STEEL, t)
		for i in nx: for j in ny:
			var cx := (i + 0.5) / nx * iw - iw / 2; var cy := (j + 0.5) / ny * h - h / 2; var pw := iw / nx - 0.04; var ph := h / ny - 0.15; var r := rng.randf()
			if r < (0.07 if clean else 0.14) and pw > 0.7: # louvred vent
				base.plate(cx, cy, pw, ph, 0.03, 0.02, shade(trim, 0.5), STEEL, t); base.plate(cx, cy + ph * 0.42, pw * 0.9, 0.08, 0.09, 0.02, c, STEEL, t); base.plate(cx, cy - ph * 0.42, pw * 0.9, 0.08, 0.09, 0.02, c, STEEL, t)
				for k in 7: bx(det, t, Vector3(cx, cy + (k - 3) * ph * 0.11, 0.05), Vector3(pw * 0.84, 0.03, 0.11), vary(c), STEEL, 0.008, Vector3(0.6, 0, 0))
			elif r < 0.32 and not clean: base.plate(cx, cy, pw, ph, 0.055, 0.02, vary(Color(1, 1, 1, 0) * 0.75, 0.2), RUST, t)
			elif r < 0.44 and pw > 0.9 and ph > 0.9: # hatch
				base.plate(cx, cy, pw, ph, 0.045, 0.03, vary(c), PAINT, t); base.plate(cx, cy, pw * 0.66, ph * 0.72, 0.10, 0.05, vary(c), PAINT, t)
				det.sweep([Vector3(cx + pw * 0.18, cy - 0.16, 0.1), Vector3(cx + pw * 0.18, cy - 0.12, 0.17), Vector3(cx + pw * 0.18, cy + 0.12, 0.17), Vector3(cx + pw * 0.18, cy + 0.16, 0.1)], 0.016, extra, STEEL, t, 6, 3)
				for k in [-1, 1]: bx(det, t, Vector3(cx - pw * 0.33, cy + k * ph * 0.22, 0.09), Vector3(0.08, 0.2, 0.08), trim, STEEL)
			else:
				base.plate(cx, cy, pw, ph, 0.05, 0.03, vary(c), PAINT, t)
				if r > 0.88 and pw > 0.8: decal([4, 5, 6, 7][rng.randi() % 4], cx, cy + ph * 0.12, 0.62, 0.62, t)
				elif r > 0.80 and pw > 1.1: decal(rng.randi() % 4, cx, cy, 1.0, 1.0, t, Color(0.9, 0.9, 0.86))
				elif r > 0.72: base.plate(cx, cy, pw * 0.5, ph * 0.4, 0.08, 0.02, vary(c, 0.2), PAINT, t)
			for q in 4: det.bolt(Vector3(cx + (pw / 2 - 0.08) * (1 if q % 2 else -1), cy + (ph / 2 - 0.08) * (1 if q < 2 else -1), 0.048), 0.032, extra, STEEL, t)
		if h > 5.0 and w > 3.0: # conduit up the wall
			for k in 2: base.sweep([Vector3(w * 0.32 + k * 0.17, -h / 2, 0.16), Vector3(w * 0.32 + k * 0.17, h / 2 - 0.5, 0.16), Vector3(w * 0.32 + k * 0.17, h / 2 - 0.2, 0.08)], 0.065, vary(extra if k else trim), STEEL, t, 7, 2)
			for k in int(h / 1.5): bx(det, t, Vector3(w * 0.32 + 0.085, k * 1.5 - h / 2 + 0.8, 0.14), Vector3(0.38, 0.07, 0.2), trim, STEEL, 0.02)

# ---------------------------------------------------------------- alien: swept enamel, ribs, plasma

func _shell(xf: Transform3D, s: Vector3, c: Color, m: Vector2, b := base) -> void:
	var h := s * 0.5; var k := minf(0.55, minf(h.x, h.z) * 0.75); var e := minf(0.22, h.y * 0.6)
	b.soft = true; b.fine_ = 2; b.loft([[-h.y, h.x - e * 0.5, h.z - e * 0.5, k], [-h.y + e, h.x, h.z, k], [h.y - e, h.x, h.z, k], [h.y - e * 0.25, h.x - e * 0.25, h.z - e * 0.25, k], [h.y, h.x - e, h.z - e, k]], c, m, xf); b.soft = false

func _alien(xf: Transform3D, s: Vector3, role: int) -> void:
	var c := main if role == 0 else trim
	if s.y < 1.3:
		_shell(xf, s, vary(c, 0.06), PEARL)
		var h := s * 0.5; var o := 0.02; var ring := [Vector3(h.x + o, 0, 0), Vector3(h.x + o, 0, h.z * 0.7), Vector3(h.x * 0.9, 0, h.z + o - minf(0.3, h.z) * 0.3), Vector3(0, 0, h.z + o), Vector3(-h.x * 0.9, 0, h.z + o - minf(0.3, h.z) * 0.3), Vector3(-h.x - o, 0, h.z * 0.7), Vector3(-h.x - o, 0, -h.z * 0.7), Vector3(-h.x * 0.9, 0, -h.z - o + minf(0.3, h.z) * 0.3), Vector3(0, 0, -h.z - o), Vector3(h.x * 0.9, 0, -h.z - o + minf(0.3, h.z) * 0.3), Vector3(h.x + o, 0, -h.z * 0.7), Vector3(h.x + o, 0, 0)]
		base.sweep(ring, 0.05, extra, PEARL, xf, 6, 3); return
	_shell(xf, s, vary(c, 0.06), SCALE if role == 0 else PEARL)
	for f: Array in sides(s):
		var t: Transform3D = xf * f[0]; var w: float = f[1]; var h: float = f[2]
		if w < 1.3: continue
		var n := maxi(1, int(roundf(w / 2.1)))
		for i in n + 1: # ribs, thick at the root and curling over the top
			var x := (i / float(n) - 0.5) * (w - 0.5); var lean := x / w * 0.5
			base.sweep([Vector3(x * 1.02, -h / 2, 0.02), Vector3(x, -h * 0.3, 0.07), Vector3(x - lean * 0.6, h * 0.15, 0.03), Vector3(x - lean * 1.4, h / 2 - 0.2, 0.05), Vector3(x - lean * 1.8, h / 2 + 0.02, -0.12)], [0.17, 0.14, 0.09, 0.08, 0.04], vary(trim, 0.08), PEARL, t, 7, 4)
			if i < n and h > 2.5: # arched frame with a plasma line inside
				var m := x + (w - 0.5) / n * 0.5; var hw := (w - 0.5) / n * 0.34; var y0 := -h * 0.32; var y1 := minf(h * 0.30, y0 + 3.6); var A := []; var B := []
				for q in 9: var a := PI * q / 8.0; A.append(Vector3(m + cos(a) * hw, y1 - hw + sin(a) * hw * 1.5, 0.05)); B.append(Vector3(m + cos(a) * hw * 0.72, y1 - hw + sin(a) * hw * 1.1, 0.03))
				A.push_front(Vector3(m + hw, y0, 0.05)); A.append(Vector3(m - hw, y0, 0.05)); B.push_front(Vector3(m + hw * 0.72, y0 + 0.2, 0.03)); B.append(Vector3(m - hw * 0.72, y0 + 0.2, 0.03))
				base.sweep(A, 0.05, extra, PEARL, t, 6, 2)
				if (i + int(w)) % 2 == 0: base.sweep(B, 0.028, lit, LIT, t, 5, 2)
				else: decal(14 if hw > 0.5 else 15, m, (y0 + y1) * 0.5, hw * 1.3, hw * 1.3, t, Color(lit.r, lit.g, lit.b) * 0.8, 0.05)

# ---------------------------------------------------------------- stone: plinths, courses, cornices, breakage

func _stone(xf: Transform3D, s: Vector3, role: int, floor_y: float) -> void:
	var c := main if role == 0 else shade(main.lerp(extra, 0.45), 0.95)
	bx(base, xf, Vector3.ZERO, s, vary(c, 0.05), STONE if s.y > 0.7 else SLAB, 0.07)
	if s.y < 0.9: # paving with a moulded edge
		var t := xf * top(s); var nx := maxi(1, int(roundf(s.x / 1.3))); var nz := maxi(1, int(roundf(s.z / 1.3)))
		if nx * nz > 80: nx = 8; nz = 8
		for i in nx: for j in nz: base.plate((i + 0.5) / nx * s.x - s.x / 2, (j + 0.5) / nz * s.z - s.z / 2, s.x / nx - 0.04, s.z / nz - 0.04, rng.randf_range(0.01, 0.045), 0.03, vary(c, 0.14), SLAB, t)
		for f: Array in sides(s): base.plate(0, s.y * 0.18, f[1], s.y * 0.5, 0.08, 0.04, vary(c), SLAB, xf * f[0])
		return
	var cor := minf(0.36, s.y * 0.12)
	for f: Array in sides(s):
		var t: Transform3D = xf * f[0]; var w: float = f[1]; var h: float = f[2]
		base.plate(0, h / 2 - cor * 0.5, w + 0.10, cor, 0.13, 0.05, vary(c), SLAB, t); base.plate(0, h / 2 - cor * 1.25, w + 0.05, cor * 0.4, 0.07, 0.03, vary(extra), SLAB, t)
		if floor_y > -h / 2 and floor_y < h / 2 - 1.2: base.plate(0, floor_y + 0.2, w + 0.08, 0.55, 0.10, 0.06, vary(extra), SLAB, t)
		var y0 := maxf(-h / 2, floor_y + 0.5); var y1 := h / 2 - cor * 1.6
		if w < 1.0 or y1 - y0 < 1.0: continue
		var rows := int((y1 - y0) / 0.44)
		for k in rows: # quoins at the corners, plus a few proud or eroded stones
			var y := y0 + (k + 0.5) * (y1 - y0) / rows; var qw := 0.62 if k % 2 else 0.4
			for sg in [-1, 1]: base.plate(sg * (w / 2 - qw / 2), y, qw, 0.41, rng.randf_range(0.03, 0.065), 0.03, vary(c, 0.12), SLAB, t)
			if w > 2.4: for q in int(w / 1.6): if rng.randf() < 0.16: base.plate(rng.randf_range(-w / 2 + 0.9, w / 2 - 0.9), y, rng.randf_range(0.4, 0.95), 0.41, rng.randf_range(0.015, 0.055), 0.025, vary(c, 0.16), SLAB, t)
		if y1 - y0 > 2.6 and w > 2.4: # blind arches with a carved glyph
			var n := maxi(1, int(w / 2.7)); var hw := minf(0.85, w / n * 0.3); var top_ := minf(y1 - 0.3, y0 + 3.4)
			for i in n:
				var m := ((i + 0.5) / n - 0.5) * w; base.plate(m, (y0 + top_ - hw) * 0.5, hw * 1.7, top_ - hw - y0, 0.07, 0.02, shade(extra, 0.62), SLAB, t)
				for q in 9: var a := PI * (q + 0.5) / 9.0; bx(base, t, Vector3(m + cos(a) * hw * 1.05, top_ - hw + sin(a) * hw * 1.05, 0.06), Vector3(0.36, 0.30, 0.16), vary(c, 0.14), SLAB, 0.03, Vector3(0, 0, a))
				for sg in [-1, 1]: bx(base, t, Vector3(m + sg * hw * 1.05, (y0 + top_ - hw) * 0.5, 0.06), Vector3(0.3, top_ - hw - y0, 0.14), vary(c), SLAB, 0.03)
				decal(15 if i % 2 else 11, m, (y0 + top_ - hw) * 0.52, hw * 1.3, hw * 1.3, t, Color(lit.r, lit.g, lit.b).lerp(Color(0.2, 0.17, 0.13), 0.35), 0.085)
		if leafy > 0.0:
			for q in int(w * leafy * 1.4): # creepers spilling over the top
				var x := rng.randf_range(-w / 2, w / 2); var len_ := rng.randf_range(0.6, minf(3.6, h * 0.5))
				for k in int(len_ / 0.32): leaf(t * Vector3(x + rng.randf_range(-0.15, 0.15), h / 2 + 0.05 - k * 0.32, 0.12 + rng.randf() * 0.14), rng.randf_range(0.42, 0.75), t.basis * Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.1), rng.randf_range(-0.6, 0.6), rng.randf() * TAU)), rng.randf_range(0.5, 1.0) * (1.0 - k * 0.05))

# ---------------------------------------------------------------- dressing: what makes a pile of blocks a place

func rubble(f: Transform3D, n: int, r: float, big := 0.5) -> void:
	for k in n:
		var a := rng.randf() * TAU; var s := Vector3(rng.randf_range(0.4, 1.3), rng.randf_range(0.3, 0.8), rng.randf_range(0.4, 1.1)) * big
		var e := [f * (Vector3(cos(a) * r, -s.y * 0.1, sin(a) * r) * Vector3(rng.randf_range(0.8, 1.15), 1, rng.randf_range(0.8, 1.15))), s, vary(main, 0.2) if style == "stone" else vary(trim, 0.2), SLAB if style == "stone" else STEEL, Vector3(rng.randf() * 0.6, rng.randf() * 3.0, rng.randf() * 0.6)]
		if loose: strewn.append(e)
		else: bx(base, Transform3D(f.basis, e[0]), Vector3.ZERO, s, e[2], e[3], 0.06, e[4])

func flood(f: Transform3D, at: Vector3, yaw: float, tilt := 0.5, arm := Vector3.ZERO) -> void: # floodlight on a yoke, and the arm that holds it
	var x := f * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt), at)
	bx(base, x, Vector3(0, 0, 0.12), Vector3(0.62, 0.42, 0.24), trim, STEEL, 0.05); bx(base, x, Vector3(0, 0, -0.015), Vector3(0.52, 0.32, 0.04), lit, LIT, 0.0)
	for k in 4: bx(det, x, Vector3(0, (k - 1.5) * 0.09, 0.27), Vector3(0.5, 0.025, 0.09), trim, STEEL, 0.0)
	for sg in [-1, 1]: bx(base, x, Vector3(sg * 0.35, 0.0, 0.08), Vector3(0.05, 0.5, 0.1), extra, STEEL, 0.01)
	if arm: var y := at + Vector3.UP * signf(arm.y) * 0.29; Built.strut(base, f * y, f * (at + arm), 0.07, extra, STEEL); bx(base, f * Transform3D(Basis(Vector3.UP, yaw), y), Vector3(0, 0, 0.05), Vector3(0.78, 0.07, 0.14), extra, STEEL, 0.01)
	lamps.append([f * at, 1.0])

func dress(what: String) -> void:
	if what == "tank": _tank(); return
	if Built.has(what): Built.draw(self, what); return
	if Relic.has(what): Relic.draw(self, what); return
	if Wild.KINDS.has(what): Wild.draw(self, what); return
	match style:
		"human": _dress_human(what)
		"alien": _dress_alien(what)
		_: _dress_stone(what)

func _dress_human(what: String) -> void:
	var I := Transform3D.IDENTITY
	match what:
		"cover":
			for s in [-1, 1]: base.sweep([Vector3(s * 2.0, 1.25, 0), Vector3(s * 2.0, 1.55, 0), Vector3(s * 1.7, 1.62, 0), Vector3(s * 0.6, 1.62, 0), Vector3(s * 0.5, 1.3, 0)], 0.035, extra, STEEL, I, 7, 3)
			for s in [-1, 1]: for k in 3: bx(base, I, Vector3((k - 1) * 1.6, 0.25, s * 0.62), Vector3(0.16, 1.5, 0.3), trim, STEEL, 0.04, Vector3(s * -0.22, 0, 0))
			decal(6, 2.6, 0.15, 0.9, 0.9, Transform3D(Basis(), Vector3(0, 0, 2.0)), Color.WHITE, 0.083)
		"alley":
			for s in [-1, 1]:
				for k in 3: base.sweep([Vector3(s * 2.32, 4.4 + k * 0.24, -5.5), Vector3(s * 2.28, 4.4 + k * 0.24, -2), Vector3(s * 2.28, 4.4 + k * 0.24, 2), Vector3(s * 2.32, 4.4 + k * 0.24, 5.5)], 0.085, vary([main, extra, trim][k]), STEEL if k != 1 else RUST, I, 8, 1)
				for k in 5: bx(det, I, Vector3(s * 2.34, 4.64, k * 2.4 - 4.8), Vector3(0.24, 0.85, 0.12), trim, STEEL, 0.02)
				flood(I, Vector3(s * 2.2, 7.1, 4.6), PI / 2 * -s, 0.8)
			for k in 4: base.sweep([Vector3(-2.4, 6.6, k * 2.6 - 4.0), Vector3(-0.8, 5.9 + k * 0.1, k * 2.3 - 3.5), Vector3(1.0, 5.8, k * 2.5 - 3.8), Vector3(2.4, 6.7, k * 2.6 - 3.2)], 0.035, Parts.solid("16181a"), STEEL, I, 6, 4)
		"tower":
			for a in 4:
				var t := Transform3D(Basis(Vector3.UP, a * PI / 2 + PI / 4), Vector3.ZERO); bx(base, t, Vector3(0, 11.6, 3.3), Vector3(0.5, 1.6, 0.5), trim, STEEL, 0.08); base.sweep([Vector3(0, -1, 4.3), Vector3(0, 1.2, 3.75), Vector3(0, 3.0, 3.45)], [0.3, 0.2, 0.12], extra, STEEL, t, 6, 3)
			base.lathe([[11.0, 0.9], [11.3, 0.9], [11.3, 0.45], [12.4, 0.3], [12.4, 0.5], [12.6, 0.5], [12.6, 0.1]], 14, trim, STEEL)
			var d := Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(-1.4, 12.7, -1.2)); base.lathe([[-0.1, 0.1], [0.05, 0.7], [0.35, 1.25], [0.38, 1.25], [0.08, 0.66], [0.0, 0.05]], 18, main, STEEL, d); base.sweep([Vector3(0, 0, 0), Vector3(0, 0.9, 0)], 0.03, extra, STEEL, d, 6, 1)
			for k in 20: bx(det, I, Vector3(-2.62, k * 0.55, 1.2), Vector3(0.09, 0.05, 0.62), extra, STEEL, 0.01)
			for s in [-1, 1]: bx(base, I, Vector3(-2.64, 5.4, 1.2 + s * 0.33), Vector3(0.09, 11, 0.06), extra, STEEL, 0.01)
			decal(1, 0, 8.6, 3.2, 3.2, sides(Vector3(5, 8, 5))[0][0], Color(0.9, 0.9, 0.85), 0.12); decal(3, 0, 9.4, 3.0, 3.0, sides(Vector3(5, 8, 5))[1][0], Color(0.9, 0.9, 0.85), 0.12)
			flood(I, Vector3(2.2, 11.5, 2.4), PI, 0.6); flood(I, Vector3(-2.2, 11.5, -2.4), 0, 0.6)
		"bunker":
			for s in [-1, 1]: bx(base, I, Vector3(s * 4.85, 4.32, 0), Vector3(0.22, 0.24, 8.8), trim, STEEL)
			bx(base, I, Vector3(-3.2, 4.65, -2.6), Vector3(1.8, 0.9, 1.5), main, STEEL, 0.06); base.lathe([[5.1, 0.55], [5.2, 0.55], [5.2, 0.48], [5.14, 0.1]], 16, trim, STEEL, Transform3D(Basis(), Vector3(-3.2, 0, -2.6)))
			for k in 3: base.sweep([Vector3(-4.7 - k * 0.0, 0.4 + k * 0.3, -3.6), Vector3(-4.78, 0.4 + k * 0.3, 0), Vector3(-4.78, 0.4 + k * 0.3, 2.6), Vector3(-4.78, -0.6, 3.1)], 0.1, vary([extra, main, trim][k]), RUST if k == 0 else STEEL, I, 8, 2)
			lamps.append([Vector3(0, 3.2, -2.4), 1.0]); decal(0, 0, 1.6, 2.2, 2.2, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -4.4)), Color.WHITE, 0.12)
		"arch":
			for s in [-1, 1]: # lattice bracing
				for k in 5: bx(base, I, Vector3(s * 4.95, 0.4 + k * 1.55, 0), Vector3(2.0, 0.14, 0.14), extra, RUST if not clean else STEEL, 0.02, Vector3(0, 0, 0.7 if k % 2 else -0.7)); bx(base, I, Vector3(s * 4.95, 0.4 + k * 1.55, 1.22), Vector3(2.0, 0.12, 0.12), extra, STEEL, 0.02, Vector3(0, 0, -0.7 if k % 2 else 0.7))
				flood(I, Vector3(s * 2.6, 7.05, 1.2), PI, 0.9, Vector3(0, 0.6, 0))
				for k in 7: bx(base, I, Vector3(k * 1.6 - 4.8, 8.92, s * 0.9), Vector3(0.12, 1.36, 0.12), extra, STEEL, 0.02, Vector3(0, 0, 0.75 if k % 2 else -0.75))
			for x: float in [-5.4, -2.7, 0.0, 2.7, 5.4]: # the parapet stands on posts, tied across
				for s in [-1, 1]: bx(base, I, Vector3(x, 8.92, s * 0.9), Vector3(0.15, 1.1, 0.15), trim, STEEL, 0.02)
				bx(base, I, Vector3(x, 9.44, 0), Vector3(0.10, 0.10, 1.9), trim, STEEL, 0.02)
			for s in [-1, 1]: bx(base, I, Vector3(0, 9.45, s * 0.9), Vector3(11.0, 0.18, 0.18), trim, STEEL)
			for k in 8: decal(8, k * 1.25 - 4.4, 8.0, 1.25, 1.8, Transform3D(Basis(), Vector3(0, 0, 1.4)), Color.WHITE, 0.1)
		"viaduct":
			for s in [-1, 1]:
				for k in 7: bx(base, I, Vector3(s * 2.15, 4.1, k * 2.8 - 8.6), Vector3(0.07, 0.95, 0.07), extra, STEEL, 0.01) if absf(k * 2.8 - 6.0) > 4.4 else null
				for k in 6: bx(base, I, Vector3(s * 1.95, 2.3, k * 2.9 - 7.2), Vector3(0.12, 2.6, 0.12), extra, RUST, 0.02, Vector3(0.95 if k % 2 else -0.95, 0, 0))
			for k in 2: base.sweep([Vector3(k * 0.5 - 0.2, 2.75, -9), Vector3(k * 0.5 - 0.2, 2.7, 0), Vector3(k * 0.5 - 0.2, 2.75, 9)], 0.14, vary(extra if k else main), RUST if k else STEEL, I, 9, 2)
			lamps.append([Vector3(0, 2.4, 3.8), 0.9])
		"catwalk":
			for s in [-1, 1]:
				for y: float in [4.05, 4.5]: base.sweep([Vector3(s * 2.7, y, -2.7), Vector3(s * 2.7, y, 2.7)], 0.03, extra, STEEL, I, 6, 1)
				for k in 4: bx(base, I, Vector3(s * 2.7, 4.05, k * 1.8 - 2.7), Vector3(0.06, 0.95, 0.06), extra, STEEL, 0.01)
			flood(I, Vector3(0, 3.0, -2.4), 0, 0.7)
		"crates": decal(6, 0, 0, 0.9, 0.9, Transform3D(Basis(), Vector3(-0.7, 0.7, 0.85)), Color.WHITE, 0.083); decal(2, 0, 0, 0.8, 0.8, Transform3D(Basis(), Vector3(1.1, 0.5, 1.0)), Color.WHITE, 0.083)
		"fins":
			for k in 4: base.sweep([Vector3((k - 1.5) * 3.4 + 0.9, -0.3, (k % 2) * 2.2 + 1.5), Vector3((k - 1.5) * 3.4 + 0.15, 2.4, (k % 2) * 2.2 + 0.2)], [0.13, 0.08], extra, STEEL, I, 8, 1); base.sweep([Vector3((k - 1.5) * 3.4 + 0.7, 0.45, (k % 2) * 2.2 + 1.15), Vector3((k - 1.5) * 3.4 + 0.9, -0.3, (k % 2) * 2.2 + 1.5)], 0.18, trim, STEEL, I, 8, 1)
		"podium":
			for k in 4: var a := k * PI / 2 + PI / 4; flood(I, Vector3(cos(a) * 4.35, 4.4, sin(a) * 4.35), atan2(cos(a), sin(a)), 0.7); base.sweep([Vector3(cos(a) * 4.4, 1.0, sin(a) * 4.4), Vector3(cos(a) * 3.3, 0.8, sin(a) * 3.3), Vector3(cos(a) * 2.2, 1.0, sin(a) * 2.2)], 0.09, Parts.solid("1b1c1e"), STEEL, I, 7, 4)
			for k in 12: decal(8, 0, 0, 0.9, 0.5, Transform3D(Basis(Vector3.UP, (k / 3) * PI / 2), Vector3.ZERO) * Transform3D(Basis(), Vector3((k % 3 - 1) * 1.4, 0.35, 3.0)), Color.WHITE, 0.06)

func _blade(pts: Array, w: Array, c: Color, xf := Transform3D.IDENTITY) -> void: base.sweep(pts, w, c, PEARL, xf, 8, 6, 0.42)

func _dress_alien(what: String) -> void:
	var I := Transform3D.IDENTITY
	match what:
		"cover":
			for s in [-1, 1]: _blade([Vector3(s * 2.1, -0.8, 0), Vector3(s * 2.6, 0.7, 0), Vector3(s * 2.2, 1.9, 0), Vector3(s * 1.2, 2.5, 0)], [0.42, 0.36, 0.2, 0.02], trim)
			lamps.append([Vector3(0, 1.2, 1.2), 0.6])
		"alley":
			for k in 4: # vaulted ribs like a nave
				var z := k * 3.2 - 4.8
				for s in [-1, 1]: _blade([Vector3(s * 3.5, 5.0, z), Vector3(s * 3.8, 8.4, z), Vector3(s * 2.6, 11.0, z), Vector3(s * 0.7, 12.6, z), Vector3(0, 13.6 if k in [1, 2] else 12.9, z)], [0.5, 0.42, 0.3, 0.2, 0.03], trim)
			for s in [-1, 1]: base.sweep([Vector3(s * 2.75, 10.8, -5.2), Vector3(s * 2.9, 11.2, 0), Vector3(s * 2.75, 10.8, 5.2)], 0.07, lit, LIT, I, 7, 6)
			lamps.append([Vector3(0, 5.5, 0), 1.0])
		"tower":
			for k in 5: # crown of petals
				var t := Transform3D(Basis(Vector3.UP, k * TAU / 5), Vector3.ZERO); _blade([Vector3(0, 10.6, 2.2), Vector3(0, 12.6, 3.4), Vector3(0, 15.4, 3.0), Vector3(0, 18.6, 1.0)], [0.6, 0.75, 0.45, 0.03], main if k % 2 else trim, t)
				base.sweep([Vector3(0, 11.0, 2.0), Vector3(0, 12.7, 3.05), Vector3(0, 15.3, 2.7), Vector3(0, 17.8, 1.2)], 0.05, lit, LIT, t, 6, 4)
			base.lathe([[11.0, 0.7], [11.4, 0.9], [12.0, 0.35], [15.0, 0.12], [16.5, 0.02]], 16, extra, PEARL); var sp := []
			for k in 26: var a := k * 0.62; sp.append(Vector3(cos(a) * 0.55, 11.2 + k * 0.2, sin(a) * 0.55) * Vector3(1.0 - k * 0.022, 1, 1.0 - k * 0.022))
			base.sweep(sp, 0.05, lit, LIT, I, 6, 3); lamps.append([Vector3(0, 13.0, 0), 1.5])
		"bunker":
			for s in [-1, 1]: for k in 3: _blade([Vector3(s * 4.7, -1.0, k * 3.0 - 3.4), Vector3(s * 5.5, 2.0, k * 3.0 - 3.4), Vector3(s * 5.2, 4.6, k * 3.0 - 3.4), Vector3(s * 3.9, 6.4, k * 3.0 - 3.4)], [0.4, 0.42, 0.28, 0.02], trim) if s < 0 or k == 0 else null
			var A := []; for q in 13: var a := PI * q / 12.0; A.append(Vector3(cos(a) * 4.4, 4.0 + sin(a) * 3.6, -4.1))
			base.sweep(A, 0.16, extra, PEARL, I, 8, 2); lamps.append([Vector3(0, 2.8, 0), 1.0])
		"arch": # stained glass on a warship's prow
			for s in [-1, 1]:
				_blade([Vector3(s * 5.9, -1.0, 0), Vector3(s * 6.6, 4.0, 0), Vector3(s * 5.9, 9.0, 0), Vector3(s * 3.6, 13.2, 0), Vector3(0, 16.4, 0)], [0.9, 0.8, 0.62, 0.42, 0.05], main)
				base.sweep([Vector3(s * 5.6, 0.0, 0), Vector3(s * 6.0, 4.5, 0), Vector3(s * 5.2, 9.0, 0), Vector3(s * 3.1, 12.4, 0), Vector3(0, 15.0, 0)], 0.08, lit, LIT, I, 7, 6)
			var hues := [Color(0.02, 0.55, 0.62, 0.30), Color(0.35, 0.05, 0.85, 0.34), Color(0.85, 0.25, 0.03, 0.26), Color(0.04, 0.2, 0.85, 0.34)]
			for k in 10: # fan of glass panes
				var a0 := PI * (0.06 + k * 0.088); var a1 := a0 + PI * 0.082; var o := Vector3(0, 8.4, 0)
				for r in 2:
					var r0 := 1.0 + r * 2.3; var r1 := r0 + 2.2; var P := []
					for e: Array in [[a0, r0], [a1, r0], [a1, r1], [a0, r1]]: var rr: float = e[1]; P.append(o + Vector3(cos(e[0]) * rr * 0.92, sin(e[0]) * rr * 1.1, 0))
					for z in [-0.03, 0.03]: base.tri(P[0], P[1], P[2], Vector3(0, 10, -z * 40), I, hues[(k + r * 2) % 4], LIT); base.tri(P[0], P[2], P[3], Vector3(0, 10, -z * 40), I, hues[(k + r * 2) % 4], LIT)
				base.sweep([o, o + Vector3(cos(a0) * 5.2, sin(a0) * 6.3, 0)], [0.05, 0.04], extra, PEARL, I, 6, 1)
			lamps.append([Vector3(0, 9.6, 0), 1.8])
		"viaduct":
			for s in [-1, 1]:
				for k in 3: _blade([Vector3(s * 1.7, -1.5, (k - 1) * 7.6), Vector3(s * 3.0, 1.4, (k - 1) * 7.6), Vector3(s * 2.7, 4.2, (k - 1) * 7.6), Vector3(s * 3.3, 6.2, (k - 1) * 7.6)], [0.5, 0.42, 0.3, 0.02], main)
				base.sweep([Vector3(s * 2.24, 3.4, -9), Vector3(s * 2.24, 3.4, 9)], 0.05, lit, LIT, I, 6, 1)
			lamps.append([Vector3(0, 2.4, 3.8), 1.0])
		"fins":
			for k in 4: _blade([Vector3((k - 1.5) * 3.4, 2.4, (k % 2) * 2.2 - 1.6), Vector3((k - 1.5) * 3.4, 5.0 + (k % 2), (k % 2) * 2.2 + 0.4), Vector3((k - 1.5) * 3.4 + 0.3, 7.2 + (k % 2) * 2, (k % 2) * 2.2 + 3.0)], [0.9, 0.6, 0.02], trim)
		"podium":
			var H := []; for q in 25: var a := TAU * q / 24.0; H.append(Vector3(cos(a) * 3.4, 6.2 + sin(a * 2.0) * 0.25, sin(a) * 3.4))
			base.sweep(H, 0.13, extra, PEARL, I, 8, 2); var H2 := []; for p: Vector3 in H: H2.append(p * Vector3(0.93, 1, 0.93))
			base.sweep(H2, 0.05, lit, LIT, I, 6, 2)
			for k in 4: var a := k * PI / 2 + PI / 4; _blade([Vector3(cos(a) * 4.6, 3.6, sin(a) * 4.6), Vector3(cos(a) * 5.1, 5.6, sin(a) * 5.1), Vector3(cos(a) * 4.0, 7.8, sin(a) * 4.0)], [0.5, 0.4, 0.02], main)
			lamps.append([Vector3(0, 4.6, 0), 1.6])

func _dress_stone(what: String) -> void:
	var I := Transform3D.IDENTITY
	match what:
		"cover": rubble(I, 6, 3.0, 0.5); bx(base, I, Vector3(-1.4, 1.42, 0), Vector3(1.0, 0.36, 0.8), vary(main), SLAB, 0.06, Vector3(0, 0.12, 0)); bx(base, I, Vector3(0.7, 1.38, 0), Vector3(0.7, 0.28, 0.8), vary(main), SLAB, 0.06, Vector3(0, -0.1, 0))
		"alley":
			for s in [-1, 1]: for k in 3: _column(Transform3D(Basis(), Vector3(s * 3.7, 0, k * 4.0 - 4.0)), 7.6, 0.42)
			for k in 2: _vault(Vector3(0, 8.4, k * 8.6 - 4.3), 2.9, 0.7, 11 if k == 0 else 7)
			rubble(I, 7, 5.4, 0.7)
		"tower":
			for a in 4: _column(Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO) * Transform3D(Basis(), Vector3(2.35, 11.0, 2.35)), 2.8 - (a % 3) * 0.8, 0.3)
			for a in 4: bx(base, Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO), Vector3(0, -0.6, 2.9), Vector3(3.4, 1.4, 0.8), vary(extra), SLAB, 0.1)
			lamps.append([Vector3(0, 12.5, 0), 1.0]); rubble(I, 6, 4.6, 0.6)
		"bunker":
			for s in [-1, 1]: _column(Transform3D(Basis(), Vector3(s * 4.7, 0, 4.2)), 3.6, 0.34)
			for k in 5: bx(base, I, Vector3(k * 2.1 - 4.2, 4.5, -4.2), Vector3(1.1, 0.7 + (k % 2) * 0.35, 0.5), vary(main), SLAB, 0.06)
			rubble(I, 5, 6.2, 0.6); lamps.append([Vector3(0, 2.8, 0), 0.8])
		"arch":
			_vault(Vector3(0, 8.3, 0), 4.6, 1.1, 17); for s in [-1, 1]: _column(Transform3D(Basis(), Vector3(s * 5.0, 0, 1.6)), 7.4, 0.36); _column(Transform3D(Basis(), Vector3(s * 5.0, 0, -1.6)), 7.4, 0.36)
			rubble(I, 8, 6.8, 0.8)
		"viaduct":
			for k in 2:
				for s in [-1, 1]: # arches between the piers
					for q in 13: var a := PI * (q + 0.5) / 13.0; bx(base, I, Vector3(s * 1.75, 0.35 + sin(a) * 2.55, (k - 0.5) * 7.6 + cos(a) * 2.95), Vector3(0.55, 0.74, 0.6), vary(main if q % 2 else extra, 0.12), SLAB, 0.05, Vector3(PI / 2 - a, 0, 0))
			for s in [-1, 1]: for k in 5: bx(base, I, Vector3(s * 2.0, 3.95, k * 1.9 - 8.4), Vector3(0.3, 0.6 if k % 3 else 0.35, 0.5), vary(main, 0.15), SLAB, 0.05) if k < 4 else null
			rubble(I, 5, 4.6, 0.6)
		"fins": rubble(I, 9, 5.6, 0.7)
		"podium":
			for k in 4: var a := k * PI / 2 + PI / 4; base.lathe([[4.2, 0.62], [4.35, 0.62], [4.35, 0.3], [4.6, 0.5], [4.95, 0.62], [5.0, 0.62], [4.8, 0.3]], 16, extra, SLAB, Transform3D(Basis(), Vector3(cos(a) * 4.6, 0, sin(a) * 4.6))); base.lathe([[4.82, 0.4], [5.1, 0.32], [5.45, 0.05]], 10, lit, LIT, Transform3D(Basis(), Vector3(cos(a) * 4.6, 0, sin(a) * 4.6)))
			lamps.append([Vector3(0, 4.6, 0), 1.4])

func _column(f: Transform3D, h: float, r: float) -> void: # fluted drum column
	base.lathe([[-1.0, r * 1.55], [0.15, r * 1.55], [0.15, r * 1.3], [0.35, r * 1.2], [0.35, r]], 16, vary(extra), SLAB, f); var n := maxi(1, int(h / 1.4))
	for k in n:
		var y0 := 0.35 + k * (h - 0.9) / n; var y1 := 0.35 + (k + 1) * (h - 0.9) / n - 0.03; var rows := []
		for y: float in [y0, y1]:
			var row := PackedVector3Array(); for q in 24: var a := q * TAU / 24; var rr := r * (0.98 if q % 2 else 0.88) * (1.0 - 0.1 * y / h); row.append(Vector3(cos(a) * rr, y, sin(a) * rr))
			rows.append(row)
		base.skin(rows, vary(main, 0.1), SLAB, f * Transform3D(Basis(Vector3.UP, rng.randf() * 0.2), Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))))
	base.lathe([[h - 0.56, r * 0.92], [h - 0.35, r * 1.25], [h - 0.22, r * 1.5], [h - 0.22, r * 1.6], [h, r * 1.6], [h, 0.01]], 16, vary(extra), SLAB, f)

func _vault(at: Vector3, r: float, d: float, stones: int) -> void: # ring of wedge stones, broken off after `stones` of 17
	for q in stones: var a := PI * (q + 0.5) / 17.0; bx(base, Transform3D.IDENTITY, at + Vector3(cos(a) * r, sin(a) * r, 0), Vector3(0.95 + rng.randf() * 0.12, PI * r / 17.0 * 0.97, d * 1.6), vary(main if q % 2 else extra, 0.12), SLAB, 0.05, Vector3(0, 0, a))

# ---------------------------------------------------------------- interiors

func _tank() -> void: # something was kept in here
	var I := Transform3D.IDENTITY; var low := Parts.solid("6fb48a"); var high := Parts.solid("12221a")
	base.lathe([[0.7, 1.25], [0.95, 1.25], [0.95, 1.05]], 24, trim, STEEL); base.lathe([[3.75, 1.05], [3.75, 1.25], [4.05, 1.25]], 24, trim, STEEL)
	var n0 := base.v.size(); base.lathe([[0.95, 1.0], [1.35, 1.0], [1.85, 1.0], [2.4, 1.0], [3.0, 1.0], [3.75, 1.0]], 24, low, Vector2(0, 0.85)) # cloudy water, lit from the foot
	for i in range(n0, base.v.size()): var t := clampf((base.v[i].y - 0.95) / 2.8, 0.0, 1.0); var c := low.lerp(high, pow(t, 0.6)); c.a = lerpf(0.42, 0.03, pow(t, 0.55)); base.c[i] = c
	for k in 15: var a := k * TAU / 15 + rng.randf() * 0.4; var o := Vector3(cos(a), 0, sin(a)); var s := rng.randf_range(0.6, 1.5); grow([7, 5, 15, 7, 6][k % 5], o * 1.03 + Vector3.UP * (0.92 + s * 0.70), minf(0.85, s * 0.9), s * 1.4, Basis.looking_at(-o, Vector3.UP), rng.randf_range(0.18, 0.4)) # whatever was in there has had time
	for k in 6: var a := k * TAU / 6; bx(base, I, Vector3(cos(a) * 1.08, 2.35, sin(a) * 1.08), Vector3(0.1, 2.9, 0.1), extra, STEEL, 0.02)
	for k in 9: var a := rng.randf() * TAU; var q := rng.randf_range(0.012, 0.030); det.lathe([[-q, 0.003], [-q * 0.6, q * 0.8], [0, q], [q * 0.6, q * 0.8], [q, 0.003]], 8, Color(lit.r, lit.g, lit.b, 0.12), LIT, Transform3D(Basis(), Vector3(cos(a), 1.3 + rng.randf() * 2.2, sin(a))))
	for k in 3: base.sweep([Vector3(0.3 * k - 0.3, 4.5, 0.2), Vector3(0.5 * k - 0.5, 5.2, 0.5), Vector3(0.9 * k - 0.9, 5.0, 1.2), Vector3(1.0 * k - 1.0, 0.3, 1.5)], 0.055, Parts.solid("1b1d20"), STEEL, I, 7, 5)
	decal(6, 0, 0, 0.7, 0.7, Transform3D(Basis(), Vector3(0, 0.3, 1.36))); lamps.append([Vector3(0, 1.5, 0), 0.7])

## Six metres of greenhouse roof: beams, glazing bars, some panes still in, some frosted with dirt, the rest gone.
func _skylight(t: Transform3D, v: int) -> void:
	var I := Transform3D.IDENTITY
	for k in 3: bx(base, I, Vector3(0, -0.16, k * 2.0 - 2.0), Vector3(6.0, 0.32, 0.16), trim, STEEL, 0.03)
	for k in 5: bx(base, I, Vector3(k * 1.2 - 2.4, -0.05, 0), Vector3(0.07, 0.10, 6.0), shade(trim, 1.2), STEEL, 0.015)
	for i in 5: for j in 3:
		var r := rng.randf(); var x := i * 1.2 - 1.8 if i < 4 else 2.7; var z := j * 2.0 - 1.0 if j < 2 else 2.5 - 5.0 * float(i % 2); var w := 1.13 if i < 4 else 0.52; var d := 1.8 if j < 2 else 0.86
		if r < 0.34: base.plate(x, z, w, d, 0.0, 0.0, Color(0.42, 0.44, 0.36, rng.randf_range(0.16, 0.30)), LIT, t) # daylight behind dirty glass
		elif r < 0.46: base.plate(x, z, w, d, 0.0, 0.0, vary(Parts.solid("4a5638"), 0.2), CLEAN, t); base.plate(x, -z, w, d, 0.0, 0.0, trim, STEEL, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.02))
	for q in 2 + v * 2: strand(Vector3(rng.randf_range(-2.8, 2.8), -0.1, float(rng.randi() % 3) * 2.0 - 2.0), rng.randf_range(0.7, 1.4), rng.randf_range(0.8, 1.9), Basis(Vector3.UP, rng.randf() * TAU), 0.75)
	if v == 1: for k in 2: base.sweep([Vector3(k * 0.42 + 1.4, -0.46, -3), Vector3(k * 0.42 + 1.4, -0.46, 3)], 0.13 - 0.04 * k, vary([extra, trim][k]), STEEL, I, 10, 1)

## Wall, floor and ceiling pieces 6 m wide. Origin at floor level on the wall line, facing +z.
func panel(what: String, v: int) -> void:
	var I := Transform3D.IDENTITY; var dark := shade(trim, 0.6)
	if what == "lid_floor":
		var t := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.03, 0)); base.plate(0, 0, 6, 6, 0.0, 0.0, dark, DECK, t)
		if clean: for i in 2: for j in 2: base.plate(i * 3 - 1.5, j * 3 - 1.5, 2.95, 2.95, 0.03, 0.012, vary(shade(main, 0.62), 0.10), CLEAN, t)
		else:
			for i in 3: for j in 3: base.plate(i * 2 - 2, j * 2 - 2, 1.95, 1.95, 0.03, 0.02, vary(trim, 0.2), DECK, t)
		if v == 1: # drain grate
			for k in 12: bx(det, I, Vector3(k * 0.16 - 0.9, 0.005, 0), Vector3(0.05, 0.03, 0.8), extra, STEEL, 0.0)
		if v == 2: decal(8 if not clean else 10, 0, 1.6, 1.6, 1.0, t, Color.WHITE, 0.034); decal(8 if not clean else 10, 1.6, 1.6, 1.6, 1.0, t, Color.WHITE, 0.034)
		return
	if what == "lid_roof":
		var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); var up := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 0.05)
		if clean and v > 0: _skylight(t, v); return
		base.plate(0, 0, 6, 6, 0.0, 0.0, dark, STEEL, t); if v < 2: base.plate(0, 0, 6, 6, 0.0, 0.0, dark, STEEL, up) # this side keeps the sun out
		for k in 3: bx(base, I, Vector3(0, -0.16, k * 2.0 - 2.0), Vector3(6.0, 0.32, 0.26), trim, STEEL, 0.03)
		for k in 3: base.sweep([Vector3(k * 0.42 + 1.4, -0.42, -3), Vector3(k * 0.42 + 1.4, -0.42, 3)], 0.13 if k != 1 else 0.17, vary([main, extra, trim][k]), STEEL if clean or k != 1 else RUST, I, 10, 1)
		if clean:
			bx(base, I, Vector3(-0.4, -0.12, 0), Vector3(1.5, 0.2, 5.0), trim, STEEL, 0.04); bx(base, I, Vector3(-0.4, -0.23, 0), Vector3(1.2, 0.04, 4.6), Parts.glow("fff2dc", 0.42), LIT, 0.0)
		else:
			for q in 2: bx(base, I, Vector3(-1.0, -0.4, q * 3.0 - 1.5), Vector3(0.34, 0.22, 1.2), extra, STEEL, 0.03); bx(base, I, Vector3(-1.0, -0.52, q * 3.0 - 1.5), Vector3(0.24, 0.05, 1.05), Color(lit.r, lit.g, lit.b, 1.0 if v != 1 or q else 0.1), LIT, 0.0)
			if v: base.sweep([Vector3(-2.4, -0.1, -3), Vector3(-2.0, -0.9, -0.6), Vector3(-2.5, -0.1, 1.4), Vector3(-2.2, -0.6, 3)], 0.035, Parts.solid("121314"), STEEL, I, 6, 5)
		return
	var h := float(what.get_slice("_", what.get_slice_count("_") - 1)) / 10.0
	if clean and v % 2 == 1: for q in 3 + v: Wild.creeper(self, Vector3(rng.randf_range(-2.7, 2.7), h - rng.randf_range(0.0, 0.3), 0.10), minf(h * 0.8, rng.randf_range(0.7, 1.4 + v * 0.9)), Vector3.BACK, rng.randf_range(0.35, 0.6))
	base.plate(0, h / 2, 6, h, 0.0, 0.0, dark, STEEL, I)
	for sg in [-1, 1]: # ribs at the joints
		bx(base, I, Vector3(sg * 2.86, h / 2, 0.14), Vector3(0.28, h, 0.3), trim, STEEL, 0.05)
		if not what.contains("top"): bx(base, I, Vector3(sg * 2.86, 0.35, 0.22), Vector3(0.36, 0.7, 0.4), trim if clean else extra, STEEL, 0.06); bx(base, I, Vector3(sg * 2.80, h - 0.35, 0.3), Vector3(0.22, 0.24, 0.7), trim, STEEL, 0.04, Vector3(-0.7, 0, 0))
	if what.contains("top"):
		for i in 2: base.plate(i * 2.7 - 1.35, h / 2, 2.6, h - 0.1, 0.06, 0.04, vary(main), CLEAN if clean else RUST, I)
		for k in 5: decal(8, k * 1.1 - 2.2, 0.25, 1.1, 0.9, I, Color.WHITE, 0.08)
		return
	if clean:
		base.plate(0, 0.32, 5.4, 0.64, 0.14, 0.05, trim, STEEL, I); bx(base, I, Vector3(0, 0.69, 0.042), Vector3(5.44, 0.115, 0.096), trim, STEEL, 0.0); for q in 3: bx(base, I, Vector3(q * 1.8 - 1.8, 0.72, 0.1), Vector3(1.7, 0.035, 0.04), Color(lit.r, lit.g, lit.b, 0.30 if rng.randf() < 0.55 else 0.015), LIT, 0.0) # half the strips have given up
		for y in int((h - 0.8) / 1.95):
			for i in 3:
				var cx := i * 1.8 - 1.8; var cy := 1.78 + y * 1.95
				if y == 0 and v == 1 and i == 1: # specimen window
					base.plate(cx, cy, 1.74, 1.86, 0.02, 0.0, Parts.solid("2c3a30"), CLEAN, I); base.plate(cx, cy - 0.62, 1.5, 0.34, 0.10, 0.04, Parts.solid("3a2c1e"), Kit.EARTH, I) # a planting box behind a frame, the glass long gone
					for s in [-1, 1]: bx(base, I, Vector3(cx + s * 0.81, cy, 0.13), Vector3(0.12, 1.86, 0.26), trim, STEEL, 0.03); bx(base, I, Vector3(cx, cy + s * 0.87, 0.13), Vector3(1.74, 0.12, 0.26), trim, STEEL, 0.03)
					bx(base, I, Vector3(cx, cy + 0.76, 0.16), Vector3(1.2, 0.04, 0.08), Parts.glow("ffe8c8", 0.55), LIT, 0.0)
					for k in 11: var s := rng.randf_range(0.55, 1.0); grow([9, 6, 7, 2, 10][k % 5], Vector3(cx + rng.randf_range(-0.55, 0.55), cy - 0.50 + s * 0.45, 0.10 + k * 0.022), s, s, Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, k * 0.045), 0.45 + k * 0.05)
				elif y == 0 and v == 2 and i != 1: # equipment bay
					base.plate(cx, cy, 1.74, 1.86, 0.03, 0.02, trim, STEEL, I)
					for k in 5: base.plate(cx, cy - 0.7 + k * 0.35, 1.5, 0.29, 0.10, 0.02, vary(trim, 0.2), STEEL, I); det.box(Vector3(cx - 0.55 + rng.randf() * 0.3, cy - 0.7 + k * 0.35, 0.105), Vector3(0.22, 0.04, 0.02), lit, LIT, 0.0)
				else:
					base.plate(cx, cy, 1.74, 1.86, 0.09, 0.05, vary(main, 0.05), CLEAN, I); if rng.randf() < 0.18: decal([4, 5, 6][rng.randi() % 3], cx, cy, 0.6, 0.6, I, Color.WHITE, 0.095)
				for q in 4: det.bolt(Vector3(cx + (0.78 if q % 2 else -0.78), cy + (0.84 if q < 2 else -0.84), 0.088), 0.03, trim, STEEL, I)
		if v == 3: decal(1, 0, 1.9, 1.7, 1.7, I, Color(0.1, 0.12, 0.14), 0.097)
	else:
		base.plate(0, 0.45, 5.4, 0.9, 0.10, 0.06, vary(extra), RUST, I)
		for i in 3:
			for y in int((h - 0.9) / 1.9):
				var cx := i * 1.8 - 1.8; var cy := 1.9 + y * 1.9; var r := rng.randf()
				base.plate(cx, cy, 1.72, 1.82, 0.05, 0.03, vary(main if r < 0.6 else Color(0.8, 0.8, 0.8, 0), 0.2), STEEL if r < 0.6 else RUST, I)
				if r > 0.9: for k in 7: bx(det, I, Vector3(cx, cy + (k - 3) * 0.2, 0.09), Vector3(1.4, 0.04, 0.13), trim, STEEL, 0.0, Vector3(0.6, 0, 0))
				elif r > 0.82: decal(rng.randi() % 8, cx, cy, 1.1, 1.1, I, Color(0.8, 0.78, 0.72), 0.058)
		if v == 1 or v == 3: # pipe run
			for k in 3: base.sweep([Vector3(-2.994, 1.3 + k * 0.42, 0.24), Vector3(2.994, 1.3 + k * 0.42, 0.24)], [0.15, 0.11, 0.17][k], vary([extra, main, trim][k]), RUST if k == 0 else STEEL, I, 10, 1)
			for q in 3: bx(base, I, Vector3(q * 2.0 - 2.0, 1.75, 0.22), Vector3(0.12, 1.3, 0.42), trim, STEEL, 0.02)
			base.lathe([[-0.03, 0.26], [0.03, 0.26], [0.03, 0.2], [-0.03, 0.2]], 14, Parts.solid("8a2015"), STEEL, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.9, 2.14, 0.52))); bx(base, I, Vector3(0.9, 2.14, 0.45), Vector3(0.07, 0.07, 0.18), trim, STEEL, 0.0); for q in 2: bx(base, I, Vector3(0.9, 2.14, 0.52), Vector3(0.44, 0.035, 0.025) if q else Vector3(0.035, 0.44, 0.025), Parts.solid("8a2015"), STEEL, 0.0)
		elif v == 2: # caged lamp
			bx(base, I, Vector3(0, 2.6, 0.12), Vector3(1.3, 0.34, 0.2), trim, STEEL, 0.05); bx(base, I, Vector3(0, 2.6, 0.23), Vector3(1.1, 0.16, 0.05), lit, LIT, 0.0)
			for k in 6: bx(det, I, Vector3(k * 0.2 - 0.5, 2.6, 0.27), Vector3(0.03, 0.3, 0.06), extra, STEEL, 0.0)
