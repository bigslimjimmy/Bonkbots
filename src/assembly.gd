class_name AssemblyLine extends Node3D
## One section of a line: half-built robots on pallets that move on by one place at a time, and the station in the middle that gives them their next
## part. It runs by the clock, and what one bumps into are still shapes where the robots stand. They can be shot, see Dolls: then the place stays empty
## until the belt has carried it out. Local x is the way it runs, and the robots look along local z. Plant draws what doesn't move.

const LONG := 16.0; const PITCH := 2.3; const FIRST := 1.1; const BOTS := 6; const MID := 3 # the place where the work is done
const BEAT := 5.4; const GO := 1.35; const TOP := 0.56 # seconds from one move to the next, how long a move takes, and how high the belt is
const JOBS := {body = [0, 1], arms = [1, 2], head = [2, 3], paint = [3, 3], wake = [3, 3], gun = [3, 4]} # which stage goes in, and which comes out
const PRIMER := ["a39c90", "6a655c"]
const REACH := [0.98, 0.92, 0.36] # the bones of a robot's robot

var job := "body"; var kind := "anthro"; var late := 0.0
var trays: Array[Node3D] = []; var walls: Array[CollisionShape3D] = []; var group: Dolls.Group; var _beat := -1
var bots: Array[MeshInstance3D] = []; var dark: Array[MeshInstance3D] = []; var glass: Array = []; var guns: Array = []; var slats: MeshInstance3D; var held: Array = []; var lift: Node3D; var arms: Array = []; var weld: MeshInstance3D; var flash: OmniLight3D
var coat: Array = [Color.WHITE, Color.WHITE]; var eyes := Color("ffb648")
var _was := -1; var _go := -1.0
var _seen: Fx.Watcher # it runs by the clock, so nobody has to turn it while nobody looks

static func stage(kind_: String, i: int) -> ArrayMesh: return Models.mesh("SM_Line_%s_%d" % [kind_.capitalize(), i])
## What throws the shadow of one: one of its coarse versions, so that forty of them don't cost what forty of them would.
static var _shades := {}
static func shade(kind_: String, i: int) -> ArrayMesh:
	var id := "%s%d" % [kind_, i]
	if not _shades.has(id):
		var m := stage(kind_, i); var s := RenderingServer.mesh_get_surface(m.get_rid(), 0); var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]; var L: Array = s.get("lods", [])
		if L.size(): var d: PackedByteArray = L[mini(2, L.size() - 1)].index_data; ix = PackedInt32Array(); var w := 4 if int(s.vertex_count) > 65535 else 2; ix.resize(d.size() / w); for q in ix.size(): ix[q] = d.decode_u32(q * 4) if w == 4 else d.decode_u16(q * 2)
		g[Mesh.ARRAY_INDEX] = ix; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); _shades[id] = o
	return _shades[id]
static func at(s: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI), Vector3(FIRST + s * PITCH, TOP + 0.05, 0))

func setup(a: Arena, job_: String, kind_: String, phase: float) -> void:
	job = job_; kind = kind_; late = phase; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var c := Defs.coat(kind, "works", {head = "base", torso = "base", arms = "base", legs = "base"}); coat = [Color(c[0][1]), Color(c[1][1])]
	var th := "" if kind == "xeno" else "forge"; var k := Kit.new(a._theme(th), 7); var pm := a._build_mat(th); slats = _mesh(_slat_mesh(k), pm); var pal := _pallet(k)
	for i in BOTS:
		var tray := Node3D.new(); add_child(tray); trays.append(tray); var m := MeshInstance3D.new(); tray.add_child(m); bots.append(m); m.lod_bias = 0.26; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var q := MeshInstance3D.new(); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; q.visibility_range_end = 45.0; m.add_child(q); dark.append(q); var p := _mesh(pal, pm); remove_child(p); tray.add_child(p)
		var g := MeshInstance3D.new(); g.mesh = Models.part(kind, "base", "glass"); g.material_override = Fx.mat(1); g.set_instance_shader_parameter("tint", Color(0.75, 0.95, 1.0, 0.34)); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.transform = stage(kind, 3).get_meta("neck"); g.visibility_range_end = 26.0; m.add_child(g); glass.append(g)
		if job == "gun": var r := MeshInstance3D.new(); r.mesh = Models.gun("rifle" if kind == "anthro" else "xeno_rifle"); Models.skin(r, Defs.SKINS[kind].factory); r.transform = stage(kind, 4).get_meta("gun"); r.lod_bias = 0.22; r.visibility_range_end = 45.0; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(r); guns.append(r)
	var D := Dolls.of(a); group = D.group("belt", transform * AABB(Vector3(-0.5, 0.3, -0.9), Vector3(LONG + 1.0, 2.9, 1.8))); _turnover(int((Dolls.clock() + late) / BEAT), D)
	if job in ["body", "arms", "head"]: _carrier(k, pm)
	if job != "gun": for s: float in [-1.0, 1.0]: arms.append(Hand.new(self, k, pm, Vector3(FIRST + MID * PITCH + s * 1.36, 0.52, -1.42), job))
	if job != "gun":
		weld = MeshInstance3D.new(); weld.mesh = _sparks(); var w := ShaderMaterial.new(); w.shader = load("res://shaders/weld.gdshader"); weld.material_override = w; weld.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4)); weld.visibility_range_end = 60.0; add_child(weld)
		if job in ["paint", "wake"]: weld.set_instance_shader_parameter("tint", Color("ffffff") if job == "paint" else eyes); weld.visible = job == "wake"
		flash = OmniLight3D.new(); flash.light_color = Color("cfe4ff" if kind != "xeno" else "a8ff8a") if job != "wake" else eyes; flash.omni_range = 5.0; flash.light_energy = 0.0; flash.distance_fade_enabled = true; flash.distance_fade_begin = 30.0; flash.distance_fade_length = 8.0; add_child(flash)
	_process(0.0); _seen = Fx.watcher(self, AABB(Vector3(-4, -1, -5), Vector3(LONG + 8, 8, 10)))

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; add_child(i); return i
func _dress(i: int, st: int, a: Color, b: Color, g: Color) -> void:
	var m := bots[i]; var q := stage(kind, st); if m.mesh != q: m.mesh = q; dark[i].mesh = shade(kind, st)
	var d := group.dolls[i]; d.stage = st; d.paint = [a, b, g]; d.lit = g.get_luminance() > 0.3
	Models.dress(m, a, b, g); m.set_instance_shader_parameter("finish", 1.35); d.tell(); (glass[i] as MeshInstance3D).visible = st >= 3
	if guns: guns[i].visible = st == 4

## The belt has moved on: everybody is one place further, and at the front there is a new one. Its number is the beat it came in on.
func _turnover(n: int, D: Dolls = null) -> void:
	var L := group.dolls; var keep := {}; for d in L: keep[d.key] = d
	var now: Array[Dolls.Doll] = []; L.clear()
	for i in BOTS:
		var d: Dolls.Doll = keep.get(n - i); if d == null: d = Dolls.Doll.new(); d.kind = kind; d.key = n - i; d.group = group; d.own = 0.31; d.stage = JOBS[job][0]
		if D and i < BOTS - 1: D.wall(d, transform * at(i + 1)); walls.append(d.wall)
		d.wall = walls[i] if i < walls.size() else null; if d.wall: d.wall.set_deferred("disabled", d.down)
		d.body = bots[i]; d.more = [glass[i]] + ([guns[i]] if guns else []); bots[i].visible = not d.down; d.place(); now.append(d)
	L.assign(now); _beat = n

func _process(_dt: float) -> void:
	if _seen and not _seen.sees(): return
	var cam := get_viewport().get_camera_3d(); if cam and _was >= 0 and cam.global_position.distance_squared_to(global_position + global_basis.x * 8.0) > 8100.0: return
	var clock := Dolls.clock() + late; var n := int(clock / BEAT); if n != _beat: _turnover(n)
	var t := clock - n * BEAT; var go := smoothstep(0.0, 1.0, minf(1.0, t / GO)); go = go * go * (3.0 - 2.0 * go) * 0.5 + go * 0.5
	if go != _go: # it stands still most of the time
		_go = go; for i in BOTS: trays[i].transform = at(i + go)
		slats.position.x = fposmod((n + go) * PITCH, SLAT)
	var done := t > GO + 1.25; var J: Array = JOBS[job]; var made := n * 2 + int(done)
	if made != _was or job in ["paint", "wake"]:
		_was = made; var prim := [Color(PRIMER[0]), Color(PRIMER[1])]; var out := Color.BLACK; var u := smoothstep(GO + 0.6, BEAT - 1.3, t)
		for i in BOTS:
			var past := i >= MID or (i == MID - 1 and done); var painted: bool = job in ["wake", "gun"] or (job == "paint" and i >= MID); var a: Color = coat[0] if painted else prim[0]; var b: Color = coat[1] if painted else prim[1]; var g := eyes if job == "gun" or (job == "wake" and i >= MID) else out
			if i == MID - 1 and job == "paint": a = prim[0].lerp(coat[0], u); b = prim[1].lerp(coat[1], u)
			if i == MID - 1 and job == "wake": g = out.lerp(eyes, u)
			_dress(i, J[1] if past else J[0], a, b, g)
	if lift: # the next part comes down from the hoist, and stays
		var down := smoothstep(GO - 0.15, GO + 1.15, t) * (1.0 - smoothstep(GO + 1.55, GO + 2.5, t)); lift.position.y = lerpf(HIGH, 0.0, down); for h: MeshInstance3D in held: h.visible = not done
	if arms.is_empty(): return
	var on := smoothstep(GO + 0.55, GO + 1.2, t) * (1.0 - smoothstep(BEAT - 0.75, BEAT - 0.1, t)); var spots: Array = SPOTS[job]; var w := clampf((t - GO - 1.2) / (BEAT - 0.75 - GO - 1.2), 0.0, 0.999) * spots.size(); var q := int(w); var o := at(MID).origin
	for i in 2:
		var s := i * 2 - 1.0; var p0: Vector3 = spots[q]; var p1: Vector3 = spots[mini(q + 1, spots.size() - 1)]; var p := p0.lerp(p1, smoothstep(0.72, 1.0, w - q)); p.x *= s; arms[i].aim(o + p, on, s)
	var hot := on * float(t > GO + 1.2) * float(t < BEAT - 0.75) * smoothstep(0.0, 0.08, w - q) * smoothstep(0.78, 0.70, w - q); var tip: Vector3 = arms[n % 2].tip; weld.position = tip; weld.set_instance_shader_parameter("on", hot); weld.visible = hot > 0.01 and job != "paint"; flash.position = tip + Vector3(0, 0.12, 0.25); flash.light_energy = hot * (1.5 + 0.35 * sin(clock * 21.0) * sin(clock * 13.0)) if job != "paint" else on * 0.7; flash.visible = flash.light_energy > 0.02

const SPOTS := {body = [Vector3(0.21, 1.02, -0.13), Vector3(0.16, 1.12, -0.17), Vector3(0.23, 1.06, 0.02)], arms = [Vector3(0.25, 1.44, -0.10), Vector3(0.27, 1.32, -0.09), Vector3(0.22, 1.47, 0.0)], head = [Vector3(0.09, 1.56, -0.09), Vector3(0.12, 1.53, -0.02)],
	paint = [Vector3(0.52, 1.75, -0.32), Vector3(0.56, 0.35, -0.32), Vector3(0.50, 1.20, -0.36), Vector3(0.54, 1.60, -0.30)], wake = [Vector3(0.13, 1.40, -0.21), Vector3(0.13, 1.40, -0.21)]}
const HIGH := 1.95 # how far up a part starts, inside the housing of the hoist
const SLAT := 0.46

func _carrier(k: Kit, mat: Material) -> void:
	lift = Node3D.new(); add_child(lift); var o := at(MID); var b := Parts.Builder.new(); var y0: float = o.origin.y + {body = 1.66, arms = 1.62, head = 1.92}[job]; var t := k.shade(k.trim, 1.6)
	if kind == "xeno": for s: float in [-1.0, 0.0, 1.0]: b.sweep([Vector3(o.origin.x + s * 0.05, y0 + 3.2, 0), Vector3(o.origin.x + s * 0.07, y0 + 0.9, s * 0.05), Vector3(o.origin.x + s * 0.20, y0 + 0.22, 0), Vector3(o.origin.x + s * 0.29, y0 - 0.12, 0.04)], [0.05, 0.035, 0.045, 0.012], k.shade(k.trim, 1.8) if s == 0.0 else Parts.solid(Brood.BONE), Brood.HULL, Transform3D.IDENTITY, 7, 4)
	else:
		b.lathe([[y0 + 0.16, 0.055], [y0 + 3.2, 0.055]], 12, Parts.solid("b8bcc0"), Vector2(0, 0.35), Transform3D(Basis(), Vector3(o.origin.x, 0, 0))); Built.cube(b, Transform3D.IDENTITY, Vector3(o.origin.x, y0 + 0.12, 0), Vector3(0.62, 0.12, 0.20), Parts.solid(Plant.RIG), Kit.CLEAN); for s: float in [-1.0, 1.0]: Built.cube(b, Transform3D.IDENTITY, Vector3(o.origin.x + s * 0.29, y0 - 0.02, 0), Vector3(0.05, 0.26, 0.14), t, Kit.STEEL)
	var m := _mesh(b.done(), mat); remove_child(m); lift.add_child(m); var S := stage(kind, 3); var P := Models.robot({kind = kind}); var parts := []
	match job:
		"body": parts = [[P.torso, S.get_meta("chest")]]
		"head": parts = [[P.head, S.get_meta("neck")]]
		"arms": for i in 2: var f: Transform3D = S.get_meta("arms")[i]; parts.append([P.armu[i], f]); parts.append([P.arml[i], f * Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0, -float(Models.frame({kind = kind}).armu), 0))])
	for e: Array in parts: if e[0]: var h := MeshInstance3D.new(); h.mesh = e[0]; Models.dress(h, PRIMER[0], PRIMER[1], Color.BLACK); h.set_instance_shader_parameter("finish", 1.35); h.set_instance_shader_parameter("state", Vector4(0, 0, 0, 0.31)); h.transform = o * (e[1] as Transform3D); lift.add_child(h); held.append(h)

static func _slat_mesh(k: Kit) -> ArrayMesh:
	if k.finish == "hive": return Brood.slats(k)
	var b := Parts.Builder.new(); var n := int((LONG - 1.4) / SLAT); for i in n: Built.cube(b, Transform3D.IDENTITY, Vector3(0.6 + i * SLAT, TOP - 0.035, 0), Vector3(SLAT - 0.05, 0.05, 1.42), k.vary(k.shade(k.trim, 1.35), 0.12), Kit.STEEL); Built.cube(b, Transform3D.IDENTITY, Vector3(0.6 + i * SLAT, TOP - 0.004, 0), Vector3(0.07, 0.022, 1.30), k.shade(k.trim, 0.6), Kit.STEEL)
	return b.done()
static func _pallet(k: Kit) -> ArrayMesh: # under every robot: a plate with clamps round the feet, and a mast that holds it by the back of the hips
	if k.finish == "hive": return Brood.cradle(k)
	var b := Parts.Builder.new(); var f := Transform3D(); var y := Parts.solid(Plant.SAFE); var t := k.shade(k.trim, 1.5); Built.cube(b, f, Vector3(0, -0.028, 0), Vector3(0.98, 0.055, 0.92), t, Kit.DECK)
	for s: float in [-1.0, 1.0]: Built.cube(b, f, Vector3(s * 0.45, 0.012, 0), Vector3(0.06, 0.035, 0.92), y, Kit.CLEAN); Built.cube(b, f, Vector3(s * 0.135, 0.05, 0.19), Vector3(0.17, 0.10, 0.05), k.trim, Kit.STEEL); Built.cube(b, f, Vector3(s * 0.135 + s * 0.10, 0.045, -0.05), Vector3(0.03, 0.09, 0.26), k.trim, Kit.STEEL)
	Built.cube(b, f, Vector3(0, 0.44, 0.36), Vector3(0.09, 0.90, 0.07), y, Kit.CLEAN); Built.strut(b, Vector3(0, 0.05, 0.42), Vector3(0, 0.62, 0.38), 0.05, k.trim); Built.cube(b, f, Vector3(0, 0.92, 0.27), Vector3(0.07, 0.06, 0.22), k.trim, Kit.STEEL); Built.cube(b, f, Vector3(0, 0.93, 0.165), Vector3(0.24, 0.10, 0.04), t, Kit.STEEL); return b.done()
static func _sparks() -> ArrayMesh:
	var g := []; g.resize(Mesh.ARRAY_MAX); var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var r := RandomNumberGenerator.new(); r.seed = 3
	for q in 34: var e := Vector2(r.randf(), r.randf()); for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: v.append(Vector3.ZERO); u.append(c); w.append(e)
	g[Mesh.ARRAY_VERTEX] = v; g[Mesh.ARRAY_TEX_UV] = u; g[Mesh.ARRAY_TEX_UV2] = w; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); return m

## A robot that builds robots: a turret, two bones and a tool.
class Hand:
	var foot: Vector3; var bits: Array = []; var tip := Vector3.ZERO
	static var _made := {}
	func _init(on: Node3D, k: Kit, mat: Material, at_: Vector3, job_: String) -> void:
		foot = at_; var id := "%s %s" % [job_ if job_ in ["paint", "wake"] else "weld", k.finish]; if not _made.has(id): _made[id] = draw(k, id.get_slice(" ", 0))
		for m: ArrayMesh in _made[id]: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.visibility_range_end = 90.0; on.add_child(i); bits.append(i)
	static func draw(k: Kit, tool_: String) -> Array:
		if k.finish == "hive": return Brood.leg(k, tool_)
		var o := Parts.solid(Plant.RIG); var d := k.shade(k.trim, 0.9); var s := Parts.solid("9aa0a4"); var X := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO); var out := []; var I := Transform3D.IDENTITY; var R := AssemblyLine.REACH
		var b := Parts.Builder.new(); b.lathe([[0.0, 0.31], [0.10, 0.31], [0.13, 0.26], [0.26, 0.24], [0.26, 0.0]], 20, o, Kit.CLEAN); for q: float in [-1.0, 1.0]: Built.cube(b, I, Vector3(q * 0.17, 0.36, 0), Vector3(0.07, 0.34, 0.30), o, Kit.CLEAN)
		b.lathe([[-0.24, 0.0], [-0.24, 0.13], [0.24, 0.13], [0.24, 0.0]], 18, d, Kit.STEEL, X.translated(Vector3(0, 0.42, 0))); b.lathe([[-0.42, 0.0], [-0.42, 0.09], [-0.24, 0.11]], 14, d, Kit.STEEL, X.translated(Vector3(0, 0.42, 0))); out.append(b.done())
		b = Parts.Builder.new(); b.soft = true; b.loft([[-0.12, 0.09, 0.13, 0.08], [0.10, 0.10, 0.15, 0.08], [R[0] * 0.5, 0.085, 0.11, 0.07], [R[0] - 0.06, 0.08, 0.11, 0.07], [R[0] + 0.10, 0.07, 0.10, 0.06]], o, Kit.CLEAN); b.soft = false
		b.sweep([Vector3(0.13, 0.05, 0.10), Vector3(0.15, 0.45, 0.17), Vector3(0.13, R[0], 0.12)], 0.028, Parts.solid("17191b"), Kit.STEEL, I, 7, 5); b.lathe([[-0.16, 0.0], [-0.16, 0.115], [0.16, 0.115], [0.16, 0.0]], 18, d, Kit.STEEL, X.translated(Vector3(0, R[0], 0))); out.append(b.done())
		b = Parts.Builder.new(); b.soft = true; b.loft([[-0.22, 0.09, 0.10, 0.06], [-0.05, 0.10, 0.12, 0.07], [0.20, 0.085, 0.09, 0.06], [R[1] - 0.12, 0.055, 0.06, 0.04]], o, Kit.CLEAN); b.soft = false; b.lathe([[-0.10, 0.0], [-0.10, 0.075], [0.10, 0.075], [0.10, 0.0]], 14, d, Kit.STEEL, X.translated(Vector3(0, R[1], 0)))
		b.sweep([Vector3(0.10, -0.10, 0.10), Vector3(0.12, 0.32, 0.14), Vector3(0.05, R[1] - 0.1, 0.09)], 0.022, Parts.solid("17191b"), Kit.STEEL, I, 7, 4); Built.cube(b, I, Vector3(0, -0.20, 0.0), Vector3(0.15, 0.14, 0.24), d, Kit.STEEL); out.append(b.done())
		b = Parts.Builder.new(); b.lathe([[0.0, 0.07], [0.07, 0.07], [0.07, 0.045], [0.13, 0.045]], 14, d, Kit.STEEL)
		match tool_:
			"paint": b.lathe([[0.12, 0.05], [0.24, 0.055], [0.30, 0.035], [0.34, 0.012]], 14, s, Vector2(0, 0.3)); b.lathe([[0.05, 0.05], [0.05, 0.10], [0.24, 0.10], [0.26, 0.05]], 14, Parts.solid("e8ecee"), Kit.CLEAN, Transform3D(Basis(), Vector3(0, 0, 0.12)))
			"wake": Built.cube(b, I, Vector3(0, 0.18, 0), Vector3(0.12, 0.14, 0.09), s, Kit.STEEL); for q in 3: b.lathe([[0.24, 0.016], [0.36, 0.012], [0.36, 0.0]], 8, Parts.solid("d0a040"), Vector2(0, 0.4), Transform3D(Basis(), Vector3((q - 1) * 0.036, 0, 0)))
			_: b.lathe([[0.12, 0.032], [0.20, 0.036], [0.27, 0.026], [0.30, 0.016], [0.36, 0.010], [0.36, 0.0]], 12, Parts.solid("c08a4a"), Vector2(0, 0.35)); Built.cube(b, I, Vector3(0, 0.12, 0.07), Vector3(0.06, 0.14, 0.05), d, Kit.STEEL)
		out.append(b.done()); return out
	func aim(at_: Vector3, on_: float, side: float) -> void:
		var rest := foot + Vector3(side * 0.18, 1.30, 0.42); var p := rest.lerp(at_, on_); p.y += sin(on_ * PI) * 0.16; var d := Vector3(side * -0.42, -0.34, 1.0).normalized().slerp((at_ - foot - Vector3(0, 0.62, 0)).normalized(), 0.35 * on_); tip = p
		var S := foot + Vector3(0, 0.42, 0); var W := p - d * REACH[2]; var flat := Vector3(W.x - S.x, 0, W.z - S.z); var r := maxf(flat.length(), 0.05); var f := flat / r; var h := W.y - S.y; var a: float = REACH[0]; var b: float = REACH[1]; var l := clampf(sqrt(r * r + h * h), 0.35, a + b - 0.01)
		var th := atan2(h, r) + acos(clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0)); var E := S + (f * cos(th) + Vector3.UP * sin(th)) * a; var x := Vector3.UP.cross(f).normalized()
		bits[0].transform = Transform3D(Basis(x, Vector3.UP, f), foot); bits[1].transform = _bone(S, E, x); bits[2].transform = _bone(E, W, x); bits[3].transform = _bone(W, p, x)
	func _bone(p: Vector3, q: Vector3, x: Vector3) -> Transform3D: var y := (q - p).normalized(); var z := x.cross(y).normalized(); return Transform3D(Basis(y.cross(z), y, z), p)
