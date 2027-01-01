class_name Archon
## What the first ones left, and the world it stands in. Two million years ago somebody built on the scale of mountains; stone and steel are
## all there is of it. The ruins give no light and make no sound. Anything that shines was brought here since, and is small.
##
## cfg.vista: {land, base, high, seed, from, ruins: [[what, x, z, y, scale, turn, lean, roll]], air: {...}, tones: {...}, shade: metres}
## Everything here is scenery beyond the fence: nobody can touch it, it is drawn with its own light (shaders/far.gdshaderinc) and costs few draws.

const I := Transform3D.IDENTITY
const FAR := 7000.0
static func lin(c: Variant, k := 1.0) -> Vector3: var q := (Color(c) if c is String else c as Color).srgb_to_linear(); return Vector3(q.r, q.g, q.b) * k

static func build(a: Arena) -> void:
	if not a.cfg.has("vista"): return
	var v: Dictionary = a.cfg.vista; var mats: Array[ShaderMaterial] = []; var cast := [] # [mesh, where] of everything that throws a shadow
	for e: Array in v.get("ruins", []) + around(v):
		var m := ruin(a, v, e[0]); var x := place(e)
		_put(a, m[0], m[1], x); if not mats.has(m[1]): mats.append(m[1])
		cast.append([m[0], x])
	if v.has("land"):
		var m := _ground(v); var x := Transform3D(Basis(), Vector3(0, float(v.get("base", 0.0)), 0)); _put(a, net(), m, x); mats.append(m); if v.land != "sea": cast.append([net(), x, m])
	if v.has("globe"): _globe(a, v, mats, cast)
	if v.has("water"): var w := v.duplicate(); w.land = "sea"; w.still = true; w.erase("map"); var m := _ground(w); _put(a, net(), m, Transform3D(Basis(), Vector3(0, float(v.water), 0))); mats.append(m)
	Thicket.build(a, v, mats, cast); air(a, v, mats, cast, Homes.build(a, v, mats, cast))

## A small world from above: globe = {r, at, land, high, low, rim, clouds}, and what stands out from it: on = [[what, bearing from +z, degrees away, scale, turn, lean, roll]].
static func _globe(a: Arena, v: Dictionary, mats: Array[ShaderMaterial], cast: Array) -> void:
	var g: Dictionary = v.globe; var R: float = g.r; var at: Vector3 = g.at; var m := ShaderMaterial.new(); m.shader = load("res://shaders/globe.gdshader"); Arena.textured(m); var s := SphereMesh.new(); s.radius = R; s.height = R * 2.0; s.radial_segments = 320; s.rings = 160; m.set_shader_parameter("R", R)
	for k: String in ["land", "high", "low", "rim"]: if g.has(k): m.set_shader_parameter(k, Color(g[k]))
	m.set_shader_parameter("cloudy", float(g.get("clouds", 0.5))); var x := Transform3D(Basis.from_euler(Vector3(0.9, 0.4, 0.2)), at); _put(a, s, m, x); mats.append(m); cast.append([s, x])
	var e := ShaderMaterial.new(); e.shader = load("res://shaders/rim.gdshader"); var s2 := SphereMesh.new(); s2.radius = R * 1.06; s2.height = R * 2.12; s2.radial_segments = 64; s2.rings = 32; for k: Array in [["mid", at], ["R", R], ["rim", Color(g.get("rim", "73a6ff"))]]: e.set_shader_parameter(k[0], k[1])
	_put(a, s2, e, Transform3D(Basis(), at)); mats.append(e)
	for q: Array in g.get("on", []):
		var b := deg_to_rad(q[1]); var w := deg_to_rad(q[2]); var up := Vector3(sin(b) * sin(w), cos(w), cos(b) * sin(w)); var side := up.cross(Vector3(0.1, 0.2, 1.0)).normalized(); var f := Basis(side, up, side.cross(up)); var r := ruin(a, v, q[0]); var k: float = q[3]
		var t := Transform3D((f * Basis(Vector3.UP, deg_to_rad(q[4])) * Basis(Vector3.RIGHT, deg_to_rad(q[5])) * Basis(Vector3.BACK, deg_to_rad(q[6]))).scaled_local(Vector3.ONE * k), at + up * R); _put(a, r[0], r[1], t); cast.append([r[0], t]); if not mats.has(r[1]): mats.append(r[1])

## Where one entry of the list stands.
static func place(e: Array) -> Transform3D:
	var s: float = e[4]; return Transform3D((Basis(Vector3.UP, deg_to_rad(e[5])) * Basis(Vector3.RIGHT, deg_to_rad(e[6] if e.size() > 6 else 0.0)) * Basis(Vector3.BACK, deg_to_rad(e[7] if e.size() > 7 else 0.0))).scaled_local(Vector3.ONE * s), Vector3(e[1], e[3], e[2]))

## The same list by bearing and distance from the middle of an arena: [what, bearing, metres, y, scale, turn, lean, roll]; turn 0 shows its face.
static func around(v: Dictionary) -> Array: return v.get("ring", []).map(func(e: Array) -> Array: var b := deg_to_rad(e[1]); var o := e.duplicate(); o[1] = sin(b) * float(e[2]); o[2] = cos(b) * float(e[2]); o[5] = float(e[1]) + 180.0 + float(e[5]); return o)

static func _put(a: Node3D, mesh: Mesh, mat: Material, x: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat; mi.transform = x; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; a.add_child(mi); return mi

## Mesh and material of one kind of ruin, in this world's colours.
static func ruin(a: Arena, v: Dictionary, what: String) -> Array:
	var key := "ruin/" + what; if a._cache.has(key): return a._cache[key]
	var mesh: Mesh = load("res://models/ruin/%s.res" % what); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ruin.gdshader"); Arena.textured(m); var t: Dictionary = v.get("tones", {})
	if ResourceLoader.exists("res://models/ruin/%s_ao.res" % what): var o: Texture3D = load("res://models/ruin/%s_ao.res" % what); m.set_shader_parameter("ao", o); m.set_shader_parameter("ao_from", o.get_meta("from")); m.set_shader_parameter("ao_size", o.get_meta("size")); m.set_shader_parameter("ao_on", 1.0)
	for k: String in ["stone", "inner", "raw", "steel", "cap", "hang", "dust", "under"]: if t.has(k): m.set_shader_parameter(k, Color(t[k]))
	for k: String in ["cap_on", "hang_on", "dust_h", "under_h"]: if t.has(k): m.set_shader_parameter(k, float(t[k]))
	m.set_shader_parameter("foot_y", float(v.get("base", 0.0))); a._cache[key] = [mesh, m]; return a._cache[key]

static func _ground(v: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/vista.gdshader"); Arena.textured(m); var t: Dictionary = v.get("tones", {})
	for k: String in ["flat_col", "steep_col", "green", "snow", "deep", "foam", "hot", "glow"]: if t.has(k): m.set_shader_parameter(k, Color(t[k]))
	for k: String in ["lay_flat", "lay_steep", "green_on", "green_top", "snow_y", "strata", "drift", "steep_at", "swell", "melt", "melt_y", "gain"]: if t.has(k): m.set_shader_parameter(k, float(t[k]))
	m.set_shader_parameter("p_from", float(v.get("from", 0.0))); if v.has("map"): m.set_shader_parameter("heights", ImageTexture.create_from_image(heights(v))); m.set_shader_parameter("relief", 1.0)
	m.set_shader_parameter("sea", 1.0 if v.land == "sea" else 0.0); m.set_shader_parameter("still", 1.0 if v.get("still", false) else 0.0); return m

# ---------------------------------------------------------------- the lie of the land

const NEAR := 71.0; const BEND := 5.2   # the same as in shaders/polar.gdshaderinc
static func out(t: float, from: float) -> float: return from + NEAR * t + (FAR - from) * (exp(t * BEND) - 1.0) / (exp(BEND) - 1.0)
static var _lie := [] # [map, its picture]: the last one asked for, or every question would read the file again
static func heights(v: Dictionary) -> Image:
	if not v.has("map"): return null
	if _lie.is_empty() or _lie[0] != v.map: _lie = [v.map, load("res://models/vista/%s.res" % v.map)]
	return _lie[1]
## Height of the land at a place. For a picture or a plan; nothing in a match asks for it.
static func height(v: Dictionary, x: float, z: float) -> float:
	var im := heights(v); if im == null: return float(v.get("base", 0.0))
	var r := sqrt(x * x + z * z); var lo := 0.0; var hi := 1.0; 
	for i in 24:
		var m := (lo + hi) * 0.5
		if out(m, float(v.get("from", 0.0))) < r: lo = m
		else: hi = m
	return im.get_pixel(int(fposmod(atan2(z, x) / TAU, 1.0) * im.get_width()) % im.get_width(), clampi(int(lo * im.get_height()), 0, im.get_height() - 1)).r + float(v.get("base", 0.0))

## Rings and spokes, flat: the picture of the heights lifts them where they are drawn. One for every world.
static var _net: ArrayMesh
static func net() -> ArrayMesh:
	if _net: return _net
	const S := 512; const R := 224; var V := PackedVector3Array(); var U := PackedVector2Array(); var X := PackedInt32Array()
	for i in R + 1: for q in S + 1: U.append(Vector2(q / float(S), i / float(R))); V.append(Vector3.ZERO)
	for i in R: for q in S: var w := i * (S + 1) + q; for k: int in [w, w + S + 1, w + 1, w + 1, w + S + 1, w + S + 2]: X.append(k)
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = X; _net = ArrayMesh.new(); _net.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); _net.custom_aabb = AABB(Vector3(-FAR, -400, -FAR), Vector3(FAR * 2, 3400, FAR * 2)); return _net

# ---------------------------------------------------------------- light and air

## Hands the sun, the sky and the haze of this world to everything far away, and draws once what stands in the light.
static func air(a: Arena, v: Dictionary, mats: Array[ShaderMaterial], cast: Array, close := []) -> void:
	var c := a.cfg; var q: Dictionary = v.get("air", {}); var sd := a.sun.global_basis.z.normalized(); var P := {}
	P.sun_dir = sd; P.sun_col = lin(c.sun, float(c.sun_e)); P.sky_top = lin(c.amb, float(c.amb_e) * float(q.get("top", 0.9))); P.sky_low = lin(c.amb, float(c.amb_e) * float(q.get("low", 0.55))); P.ground = lin(c.get("bounce", "4a4640"), float(c.amb_e) * 0.55)
	P.air_col = lin(q.get("col", c.sky[1]), float(q.get("gain", 0.85))); P.air_high = lin(q.get("high", c.sky[0]), float(q.get("gain", 0.85))); P.air_rise = float(c.get("rise", 0.45)); P.air_sun = lin(q.get("sun", c.sun), float(q.get("glow", 0.30))); P.air_thick = float(q.get("thick", 0.0005)); P.air_h = float(q.get("h", 320.0)); P.air_y = float(q.get("y", v.get("base", 0.0))); P.shafts = float(q.get("shafts", 1.0))
	var R := float(v.get("shade", 1800.0)); var s := _shade(a, cast, sd, R, v.get("shade_at", Vector3(0, 150, 0))); P.shade_map = s[0]; P.shade_xf = s[1]; P.shade_on = 1.0
	if close.size() and v.has("homes"): # a village gets a finer picture of its own
		var h: Dictionary = v.homes[0]; var r := float(h.r) * 1.5; var n := _shade(a, close, sd, r, Vector3(h.at[0], float(h.get("y", 20.0)), h.at[1])); P.near_map = n[0]; P.near_xf = n[1]; P.near_on = 1.0
	if v.has("sun2"): # [bearing from the first one, height, colour, strength]
		var e: Array = v.sun2; var d2 := a.sky_dir(e[0], e[1]); P.sun2_dir = d2; P.sun2_col = lin(e[2], e[3]); var s2 := _shade(a, cast, d2, R, v.get("shade_at", Vector3(0, 150, 0))); P.shade2_map = s2[0]; P.shade2_xf = s2[1]; P.shade2_on = 1.0
	for m in mats:
		for k: String in P: m.set_shader_parameter(k, P[k])
		if Homes._hazy and m.shader == Homes._hazy: m.set_shader_parameter("air_thick", 0.0)

## A picture of everything from the sun's side, in which each dot is how far away it is. Taken once.
static func _shade(a: Arena, cast: Array, sd: Vector3, R: float, mid: Vector3) -> Array:
	var vp := SubViewport.new(); vp.size = Vector2i(2048, 2048); vp.own_world_3d = true; vp.use_hdr_2d = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.positional_shadow_atlas_size = 0; a.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.WHITE; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var near := 10.0; var far := R * 3.4; var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = R * 2.0; cam.near = near; cam.far = far; vp.add_child(cam)
	var x := Transform3D(Basis(), mid + sd * R * 1.7).looking_at(mid, Vector3.UP if absf(sd.y) < 0.98 else Vector3.RIGHT); cam.transform = x; cam.current = true
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/depth.gdshader"); m.set_shader_parameter("near", near); m.set_shader_parameter("far", far)
	var w := m.duplicate() as ShaderMaterial; w.set_shader_parameter("twigs", 1.0); w.set_shader_parameter("leaves", Arena._tex("leaves"))
	for k: Array in cast:
		if k[0] is MultiMesh: var many := MultiMeshInstance3D.new(); many.multimesh = k[0]; many.transform = k[1]; many.material_override = w; vp.add_child(many); continue
		var mi := MeshInstance3D.new(); mi.mesh = k[0]; mi.transform = k[1]; mi.material_override = m; vp.add_child(mi); if k.size() < 3: continue
		var g := m.duplicate() as ShaderMaterial; for q: String in ["p_from", "heights", "relief"]: g.set_shader_parameter(q, k[2].get_shader_parameter(q))
		mi.material_override = g
	var inv := x.affine_inverse(); var fit := Transform3D(Basis(Vector3(1.0 / (R * 2.0), 0, 0), Vector3(0, -1.0 / (R * 2.0), 0), Vector3(0, 0, -1.0 / (far - near))), Vector3(0.5, 0.5, -near / (far - near)))
	return [vp.get_texture(), fit * inv]
