class_name Arena extends Node3D
## Generates a map from its Defs entry. Answers three questions for everything else:
## which way is down (gravity_at), where can things stand (spots), and how do I get there (nav_dir).

var cfg: Dictionary
var kind: String
var grav: float
var rng := RandomNumberGenerator.new()
var bodies: Array = []      # belt: {c, r, flats, noise}
var links: Array = []       # belt: per body {other index: pad position}
var hop: Array = []
var pads: Array = []        # {pos, vel}
var spawns: Array = []      # {pos, up}
var item_spots: Array = []
var places: Array = []      # where bots like to go, when that is not where everybody starts
var rim := 0.0              # and how high that is
var heavy_spots: Array = []
var limit := 400.0
var half := Vector2(400, 400) # flat worlds: the fence, measured from the middle
var roof := 1e9             # flat worlds: nobody flies higher than this
var noise := FastNoiseLite.new()
var grid: AStar3D
var motes: CPUParticles3D
var lull: Lull             # where gravity gives out now and then, if there are ruins that do that
var dolls: Dolls           # robots that only stand around, where there are any
var sun: DirectionalLight3D
var grid_n := 0
var grid_step := 6.0
var _solid: StaticBody3D
const SEEN := 32 # the layer of what is there to look at and stops nobody: the heads of doors, the ribs of a ceiling. A camera behind a robot keeps out of it
var _seen: StaticBody3D
var _loose: Kit             # one-off blocks that aren't part of a structure
var _cache: Dictionary = {} # structure design -> {boxes, spots, heavy, base, det, dec, vine, lamps}
var _rec: Variant = null    # design being recorded
var _mats: Dictionary = {}
var perches: Array = [] # high places where something could take root
var _open: Dictionary = {}  # halls: open cells
var _taken: Array = []      # [position, radius]
var _feet: Array = []       # [shape, where] of everything solid but the ground
var _wet: Array = []        # the same for running water: [position, radius, true]
var sights: Array = []      # moons and planets: [direction, angular radius, name]
var land: Land              # terrain: the baked ground
var city: City              # stack: storeys, rooms and streets
var isles: Isles            # isles: what hangs in the air, and nothing under it
var leaps: Dictionary = {}  # path steps that take a jump: (from, to) -> {foot, to, and n: off which wall, or gap: over nothing}
var deadly := false         # a wrong step is the last one
var bottom := -30.0         # flat worlds: whoever is below this is out

## How many of the screen's pixels the arena is drawn with. A chip that shares its memory with the processor, like the Deck's, was
## made for a small screen: on a monitor it draws about as many pixels as on its own and FSR fills in the rest. Graphics cards draw them all.
func fit() -> void:
	var sc: float = 0.72 if Game.data.set.detail == 0 else cfg.get("scale", 1.0); var px := Vector2(get_window().size)
	if int(Game.data.set.get("full", 0)) == 0 and RenderingServer.get_video_adapter_type() != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: var n := maxf(px.x * px.y, 1.0) / (1280.0 * 800.0); sc *= clampf(sqrt(clampf(1.04 - 0.19 * (n - 1.0), 0.7, 1.04) / n), 0.4, 1.0) # the picture as a whole costs more too, so a little less stays for the arena
	if sc > 0.97: sc = 1.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sc < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR; get_viewport().scaling_3d_scale = sc

func setup(c: Dictionary) -> void:
	cfg = c; kind = c.kind; grav = c.grav; _worn = 0.0 if kind == "halls" else float(cfg.get("paths", 1.0)); deadly = cfg.has("burn")
	get_viewport().use_occlusion_culling = false; get_viewport().fsr_sharpness = 0.25; fit(); get_window().size_changed.connect(fit)
	rng.seed = c.seed
	noise.seed = c.seed; noise.frequency = 0.012; noise.fractal_octaves = 3
	_solid = StaticBody3D.new(); _solid.collision_layer = 1; _solid.collision_mask = 0
	_solid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_seen = StaticBody3D.new(); _seen.collision_layer = SEEN; _seen.collision_mask = 0; _seen.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # both are put together before the world sees them: many times quicker
	_loose = Kit.new(cfg, c.seed)
	_environment()
	match kind:
		"belt": _make_belt()
		"cyl": _make_cyl()
		"halls": _make_halls()
		"stack": city = City.new(self); city.build(); leaps = city.leaps
		"isles": _make_isles()
		_: _make_terrain()
	_show(_loose, Transform3D.IDENTITY, "")
	if not kind in ["halls", "stack"]: _backdrop(); Footing.lay(self)
	Archon.build(self)
	_motes()
	for p: Dictionary in pads: if not p.has("hook"): _pad_visual(p)
	spawns = spawns.filter(func(s: Dictionary) -> bool: return pads.all(func(q: Dictionary) -> bool: return (q.pos as Vector3).distance_to(s.pos) > 2.5)) # whoever comes in beside a launch pad is thrown at once: a pad catches at 1.9
	_gather()
	if kind == "terrain" and cfg.has("vista") and not heavy_spots.is_empty(): lull = Lull.new(self); add_child(lull) # it asks what stands where

## Work for all of the processor's cores at once: f(from, to) for each stretch of 0..n, and what they return, in order.
## Only for what looks things up and changes nothing that others can see. Never dice: they have to fall in the same order on every Deck.
static func share(n: int, f: Callable, least := 16) -> Array:
	var k := clampi(n / least, 1, OS.get_processor_count() * 3); var out := []; out.resize(k)
	if k == 1: out[0] = f.call(0, n); return out
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: out[i] = f.call(n * i / k, n * (i + 1) / k), k, -1, true)); return out
## The same without waiting: what it returns has to be called to get the results.
static func begin(n: int, f: Callable, least := 16) -> Callable:
	var k := clampi(n / least, 1, OS.get_processor_count() * 3); var out := []; out.resize(k)
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: out[i] = f.call(n * i / k, n * (i + 1) / k), k, -1, true)
	var open := [true]; return func() -> Array:
		if open[0]: open[0] = false; WorkerThreadPool.wait_for_group_task_completion(job)
		return out

var _late: Array = [] # what is still being worked on: [whose children they will be, before which of them, what hands over the finished nodes]
var _banks: Array = []; var _banked := 0 # banks of soil being worked out, and how many feet they cover
var _laid := func() -> void: pass # the banks of soil, which are also stood on
var _soon: Array = [] # solid shapes whose faces are still being worked out: [shape, what hands them over]
var _heaps: Array = [] # bodies with so many shapes that the world takes its time over them
## For what other cores are working on: the nodes that `make` returns go where they would have gone if they had been ready by now.
func _later(home: Node, make: Callable) -> void: _late.append([home, home.get_child_count(), make])

func _faces() -> void:
	for e: Array in _soon: e[0].set_faces(e[1].call()[0])
	_soon.clear()

## The last step: the world takes in the big heaps of shapes while the others finish, then everything gets its place.
func _gather() -> void:
	_faces()
	for b: Node in _heaps: add_child(b)
	_laid.call()
	var homes := [_solid, self]; for e: Array in _late: if not e[0] in homes: homes.push_front(e[0])
	for home: Node in homes:
		var more := 0
		for e: Array in _late:
			if e[0] != home: continue
			for n: Node in e[2].call():
				if n.get_parent() == null: home.add_child(n)
				home.move_child(n, e[1] + more); more += 1
	add_child(_solid); move_child(_solid, 0); add_child(_seen); move_child(_seen, 1); _late.clear(); _heaps.clear(); _banks.clear(); _laid = func() -> void: pass

# ---------------------------------------------------------------- questions

func body_at(p: Vector3) -> int:
	var best := 0; var bd := INF
	if _ball.size():
		for i in _ball.size(): var d := p.distance_to(_ball[i]) - _ball_r[i]; if d < bd: bd = d; best = i
		return best
	for i in bodies.size():
		var d: float = p.distance_to(bodies[i].c) - bodies[i].r
		if d < bd: bd = d; best = i
	return best

## Nearest body, but only lets go of the current one once another is clearly closer.
func hold_body(p: Vector3, now: int) -> int:
	var n := body_at(p)
	if now < 0 or now >= bodies.size() or n == now: return n
	return n if (p.distance_to(bodies[now].c) - bodies[now].r) - (p.distance_to(bodies[n].c) - bodies[n].r) > 2.5 else now

func gravity_at(p: Vector3, held := -1) -> Vector3:
	match kind:
		"belt":
			if held >= 0: return ((bodies[held].c as Vector3) - p).normalized() * grav
			# Every body pulls, the nearer by far the harder. Close to one it is that one alone. Halfway to the next they
			# cancel out, so the pull dies away and turns round instead of flipping over from one moment to the next.
			var sum := 0.0; var g := Vector3.ZERO; var n: Dictionary = bodies[body_at(p)]; var least := maxf(p.distance_to(n.c) - n.r, 0.5)
			for b: Dictionary in bodies: var to: Vector3 = b.c - p; var l := to.length(); var w := pow(least / maxf(l - b.r, 0.5), 4.0); sum += w; g += to / maxf(l, 0.1) * w
			return g / sum * grav
		"cyl":
			var o := Vector3(p.x, p.y, 0); var r := o.length()
			if r < 0.1: return Vector3.ZERO
			return o / r * grav * minf(1.0, r / 15.0)
	return Vector3.DOWN * grav * (lull.k(p) if lull else 1.0)

## Worlds with one fixed down and a path grid.
func flat() -> bool: return kind in ["terrain", "halls", "stack", "isles"]
## Ground that is simply so high at any place.
func _level() -> bool: return kind in ["terrain", "isles"]

## The play volume. Flat worlds are a box with a fence and a roof; the others are a ball of space.
func outside(p: Vector3, slack := 0.0) -> bool:
	if not p.is_finite(): return true
	if flat(): return p.y < bottom or p.y > roof + 1.0 + slack or absf(p.x) > half.x + 1.0 + slack or absf(p.z) > half.y + 1.0 + slack
	return p.length() > limit + slack

## Keeps something that moves inside the play volume. Returns [position, velocity, touched]. Climbing gets slower and
## slower under the roof, and the fence gives like a trampoline, so nobody is ever stopped dead or squeezed.
func contain(p: Vector3, v: Vector3) -> Array:
	if not flat(): return [p, v, false]
	var hit := false; var room := roof - p.y
	if v.y > 0.0 and room < 14.0: v.y = minf(v.y, maxf(0.0, room) * 2.2)
	if room < 0.0: p.y = roof; hit = v.y > 1.0; v.y = minf(v.y, 0.0)
	if absf(p.x) > half.x: p.x = signf(p.x) * half.x; hit = hit or v.x * p.x > 0.0; if v.x * p.x > 0.0: v.x *= -0.35
	if absf(p.z) > half.y: p.z = signf(p.z) * half.y; hit = hit or v.z * p.z > 0.0; if v.z * p.z > 0.0: v.z *= -0.35
	return [p, v, hit]

func pad_at(p: Vector3) -> Dictionary:
	for d: Dictionary in pads:
		if (p + Vector3.UP * 2.0 if d.has("hook") else p).distance_squared_to(d.pos) < 3.6: return d
	return {}

## World direction to walk from a to b. `memo` holds the caller's cached path.
func nav_dir(a: Vector3, b: Vector3, up: Vector3, memo: Dictionary) -> Vector3:
	if not a.is_finite() or not b.is_finite(): return Vector3.ZERO
	var goal := b
	match kind:
		"belt":
			var i := body_at(a); var j := body_at(b)
			if i != j and hop[i][j] >= 0: goal = links[i][hop[i][j]]
		"cyl":
			var aa := atan2(a.y, a.x)
			var da := wrapf(atan2(b.y, b.x) - aa, -PI, PI)
			return (Vector3(-sin(aa), cos(aa), 0) * da * float(cfg.radius) + Vector3(0, 0, b.z - a.z)).normalized()
		"terrain", "halls", "stack", "isles":
			var now := Time.get_ticks_msec()
			if not memo.has("path") or now > memo.until or b.distance_to(memo.goal) > 14.0:
				var from := grid.get_closest_point(a.limit_length(2000.0)); var to := grid.get_closest_point(b.limit_length(2000.0)); memo.path = grid.get_point_path(from, to, true) if from >= 0 and to >= 0 else PackedVector3Array()
				if leaps.size(): memo.ids = grid.get_id_path(from, to, true) if from >= 0 and to >= 0 else PackedInt64Array()
				memo.goal = b; memo.step = 1; memo.until = now + 2500
			var path: PackedVector3Array = memo.path
			while memo.step < path.size() and Vector2(path[memo.step].x - a.x, path[memo.step].z - a.z).length() < (1.3 if kind in ["stack", "isles"] else 2.6) and (not kind in ["stack", "isles"] or absf(path[memo.step].y - a.y) < 2.4): memo.step += 1
			if memo.step < path.size(): goal = path[memo.step]
			if memo.has("ids"): memo.leap = leaps.get(Vector2i(memo.ids[memo.step - 1], memo.ids[memo.step]), {}) if memo.step < path.size() else {}
	var d := goal - a
	d -= up * d.dot(up)
	return d.normalized() if d.length() > 0.05 else Vector3.ZERO

## A bot made no headway: make the next stretch of its path expensive so everyone routes around it.
func avoid(memo: Dictionary) -> void:
	if not flat() or not memo.has("path") or memo.step >= memo.path.size(): return
	for k in range(memo.step, mini(memo.step + 2, memo.path.size())):
		var i := grid.get_closest_point(memo.path[k]); grid.set_point_weight_scale(i, minf(60.0, grid.get_point_weight_scale(i) * 3.0 + 4.0))

## The same number on every Deck that built the same arena.
func fingerprint() -> int:
	var l := []; for a: Array in [spawns, item_spots, heavy_spots, pads]: for s: Dictionary in a: l.append(Vector3i((s.pos as Vector3 * 8.0).round())); if s == a[0]: l.append(a.size())
	return hash(l)

func random_spot() -> Dictionary:
	if places.size(): return places[randi() % places.size()]
	return spawns[randi() % spawns.size()]

# ---------------------------------------------------------------- scenery

static func _tex(which: String) -> Texture: return load("res://tex/%s.res" % which)

static var _nz: Array = []  # shaders that read their noise from a texture, kept alive with it
static func _noise3() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77; var l: Array[Image] = []
	for z in 32: var d := PackedByteArray(); d.resize(1024); for i in 1024: d[i] = r.randi() & 255; if i == 1023: l.append(Image.create_from_data(32, 32, false, Image.FORMAT_R8, d))
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_R8, 32, 32, 32, false, l)
	for n: String in ["ground", "build", "leaf", "water", "lava", "magma", "melt", "ridge", "plume", "pad", "aurora", "bone", "plasma", "blade", "bladeglow", "cloth", "ruin", "vista", "home", "globe", "vapor"]: var s: Shader = load("res://shaders/%s.gdshader" % n); s.set_default_texture_parameter("noise3", t); _nz.append(s)

static func textured(m: ShaderMaterial) -> ShaderMaterial:
	if _nz.is_empty(): _noise3()
	m.set_shader_parameter("tex_c", _tex("color")); m.set_shader_parameter("tex_n", _tex("normal")); return m

## A direction in the sky, by bearing from the sun and elevation, in degrees.
func sky_dir(az: float, el: float) -> Vector3:
	var a := deg_to_rad(float(cfg.get("sun_az", 35.0 + cfg.seed * 20.0)) + az); var e := deg_to_rad(el); return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))

func _environment() -> void:
	var sky_m := ShaderMaterial.new(); sky_m.shader = load("res://shaders/space.gdshader")
	var s: Array = cfg.sky
	for k: Array in [["zenith", s[0]], ["horizon", s[1]], ["neb_a", s[2]], ["neb_b", s[3]], ["cloud_col", cfg.get("cloud_col", "ffffff")]]:
		sky_m.set_shader_parameter(k[0], Color(k[1]))
	for k: Array in [["stars", 1.0], ["clouds", 0.0], ["ring", 0.0], ["air", 0.0 if not flat() else 0.85], ["tilt", 0.45], ["body", 0.0], ["veil_amt", 0.55], ["rise", 0.45], ["deep", 0.0], ["paint", 0.0], ["glare", 1.0], ["lift", 1.0]]: sky_m.set_shader_parameter(k[0], float(cfg.get(k[0], k[1])))
	sky_m.set_shader_parameter("flat_world", 1.0 if flat() and kind != "isles" else 0.0)
	for k: String in ["moon", "giant", "moonlet"]: # bearing from the sun, elevation, angular radius, colour
		if not cfg.has(k): continue
		var q: Array = cfg[k]; var d := sky_dir(q[0], q[1]); sky_m.set_shader_parameter(k, Vector4(d.x, d.y, d.z, q[2])); sky_m.set_shader_parameter(k + "_col", Color(q[3])); sights.append([d, q[2], q[4]])
	for i in cfg.get("suns", []).size(): var q: Array = cfg.suns[i]; var d := sky_dir(q[0], q[1]); sky_m.set_shader_parameter("sun_" + "ab"[i], Vector4(d.x, d.y, d.z, q[2])); sky_m.set_shader_parameter("sun_%s_col" % "ab"[i], Color(q[3])); sights.append([d, q[2], q[4]])
	if cfg.has("arc"): # a planet's ring overhead: [bearing and elevation of its axis, where it starts (cosine), width, colour]
		var q: Array = cfg.arc; var d := sky_dir(q[0], q[1]); sky_m.set_shader_parameter("arc", Vector4(d.x, d.y, d.z, q[2])); sky_m.set_shader_parameter("arc_w", q[3]); sky_m.set_shader_parameter("arc_col", Color(q[4])); sky_m.set_shader_parameter("arc_solid", q[5] if q.size() > 5 else 0.0)
	if cfg.has("photo"): # [name, bearing of its sun, brightness, tint]
		var ph: Array = cfg.photo; sky_m.set_shader_parameter("photo", _tex("sky_" + ph[0])); sky_m.set_shader_parameter("photo_on", 1.0); sky_m.set_shader_parameter("photo_u", ph[1]); sky_m.set_shader_parameter("photo_gain", ph[2]); sky_m.set_shader_parameter("photo_tint", Color(ph[3]))
	sky_m.set_shader_parameter("floor_col", Color(cfg.get("bounce", "3a3630")))
	var sky := Sky.new(); sky.sky_material = sky_m; sky.radiance_size = Sky.RADIANCE_SIZE_128
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = cfg.get("amb_sky", 0.0)
	e.ambient_light_color = Color(cfg.amb); e.ambient_light_energy = cfg.amb_e
	e.tonemap_mode = Environment.TONE_MAPPER_AGX if cfg.has("agx") else Environment.TONE_MAPPER_ACES; e.tonemap_white = 6.0; e.tonemap_exposure = cfg.get("expose", 1.0) * float(cfg.get("agx", 1.0))
	e.glow_enabled = true; e.glow_intensity = 0.8; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.0; for i in 7: e.set_glow_level(i, [0.0, 0.55, 0.60, 0.45, 0.45, 0.35, 0.0][i]) # a tight edge of light and a wide soft one
	var gr: Array = cfg.get("grade", [1.0, 1.06, 1.08])
	e.adjustment_enabled = true; e.adjustment_brightness = gr[0]; e.adjustment_contrast = gr[1]; e.adjustment_saturation = gr[2]
	e.ssao_enabled = Game.data.set.get("detail", 1) > 0 and bool(cfg.get("ssao", kind != "terrain")); # outdoors it costs 3 ms and hardly shows: grass and dirt ground things there
	e.ssao_radius = 1.6; e.ssao_intensity = 2.4; e.ssao_power = 1.4; e.ssao_light_affect = 0.15
	if cfg.fog > 0.0:
		e.fog_enabled = true; e.fog_density = cfg.fog; e.fog_aerial_perspective = cfg.get("aerial", 0.35); e.fog_sun_scatter = cfg.get("scatter_sun", 0.10)
		e.fog_light_color = Color(cfg.get("fog_col", s[1])); e.fog_sky_affect = 0.0; e.fog_light_energy = 0.8
		if cfg.has("mist"): e.fog_height = cfg.mist[0]; e.fog_height_density = cfg.mist[1]
	if cfg.has("vol") and Game.data.set.get("detail", 1) > 0: # lit air: [density, colour, how much it scatters forward]
		e.volumetric_fog_enabled = true; e.volumetric_fog_density = cfg.vol[0]; e.volumetric_fog_albedo = Color(cfg.vol[1]); e.volumetric_fog_anisotropy = cfg.vol[2]; e.volumetric_fog_length = 42.0; e.volumetric_fog_ambient_inject = 0.25; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_temporal_reprojection_amount = 0.85
	if cfg.get("ssr", false) and Game.data.set.get("detail", 1) > 0: e.ssr_enabled = true; e.ssr_max_steps = 28; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.5; e.ssr_depth_tolerance = 0.35
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(cfg.sun); sun.light_energy = cfg.sun_e; sun.light_angular_distance = 0.0
	sun.rotation_degrees = Vector3(-float(cfg.get("sun_up", 38.0)), float(cfg.get("sun_az", 35.0 + cfg.seed * 20.0)), 0)
	sun.shadow_enabled = kind != "cyl"; sun.shadow_blur = 1.2; sun.shadow_normal_bias = 2.6; sun.shadow_bias = 0.06
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_split_1 = 0.07; sun.directional_shadow_split_2 = 0.20; sun.directional_shadow_split_3 = 0.45 # with two, the far one was too coarse: its pattern crawled over the ground
	sun.directional_shadow_max_distance = cfg.get("shade", 110.0); sun.directional_shadow_fade_start = 0.86
	if cfg.get("shade", 110.0) < 60.0: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_split_1 = 0.28 # moonlight between houses: nobody sees the far end
	if kind == "cyl": sun.visible = false # the axis lamps do the work
	add_child(sun)

const ROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
static func _sheet_rows(y0: int, y1: int, P: PackedVector3Array, nx: int, ny: int, flip: bool, shade: Callable) -> Array:
	var W := nx + 3; var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var sg := -1.0 if flip else 1.0
	for y in range(y0, y1):
		for x in nx + 1:
			var i := (y + 1) * W + x + 1; var p := P[i]; var n := (P[i + W] - P[i - W]).cross(P[i + 1] - P[i - 1]).normalized() * sg
			V.append(p); N.append(n); var c: Color = shade.call(p, n); var open := 0.0 # how much sky this point can see past its neighbours
			for o in ROUND:
				var worst := 0.0; var d := P[(clampi(y + o.y, -1, ny + 1) + 1) * W + clampi(x + o.x, -1, nx + 1) + 1] - p; worst = maxf(worst, d.dot(n) / maxf(d.length(), 0.01))
				d = P[(clampi(y + o.y * 3, -1, ny + 1) + 1) * W + clampi(x + o.x * 3, -1, nx + 1) + 1] - p; worst = maxf(worst, d.dot(n) / maxf(d.length(), 0.01))
				d = P[(clampi(y + o.y * 6, -1, ny + 1) + 1) * W + clampi(x + o.x * 6, -1, nx + 1) + 1] - p; worst = maxf(worst, d.dot(n) / maxf(d.length(), 0.01))
				open += (1.0 - worst) * 0.125
			c.b = clampf(open * 1.15 - 0.10, 0.0, 1.0); C.append(c)
	return [V, N, C]

## Adds one grid of points (with a border of one extra point all round, for clean normals) to a landscape.
func _sheet(st: Dictionary, P: PackedVector3Array, nx: int, ny: int, flip: bool, shade: Callable) -> void:
	var W := nx + 3; var at: int = st.v.size(); var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var F := PackedVector3Array()
	for r: Array in share(ny + 1, _sheet_rows.bind(P, nx, ny, flip, shade), maxi(1, 1500 / (nx + 1))): V.append_array(r[0]); N.append_array(r[1]); C.append_array(r[2])
	for r: Array in share(ny, _sheet_faces.bind(at, V, nx, flip), maxi(1, 1500 / (nx + 1))): I.append_array(r[0]); F.append_array(r[1])
	st.v.append_array(V); st.n.append_array(N); st.c.append_array(C); st.i.append_array(I); st.f.append_array(F)

static func _sheet_faces(y0: int, y1: int, at: int, V: PackedVector3Array, nx: int, flip: bool) -> Array:
	var I := PackedInt32Array(); var F := PackedVector3Array(); I.resize(nx * (y1 - y0) * 6); F.resize(nx * (y1 - y0) * 6); var j := 0
	for y in range(y0, y1):
		for x in nx:
			var a := y * (nx + 1) + x; var b := a + 1; var d := a + nx + 1; var c := d + 1
			var q := [a, b, c, a, c, d] if (x + y) % 2 else [a, b, d, b, c, d]
			if flip: q = [a, c, b, a, d, c] if (x + y) % 2 else [a, d, b, b, d, c]
			for k: int in q: I[j] = at + k; F[j] = V[k]; j += 1
	return [I, F]

func _land(st: Dictionary, twosided := false, core := Vector3.ZERO) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = st.v; a[Mesh.ARRAY_NORMAL] = st.n; a[Mesh.ARRAY_COLOR] = st.c; a[Mesh.ARRAY_INDEX] = st.i
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = _ground_mat(); mi.set_instance_shader_parameter("core", core); _solid.add_child(mi)
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = twosided; sh.set_faces(st.f)
	var cs := CollisionShape3D.new(); cs.shape = sh; _solid.add_child(cs)

func _fresh() -> Dictionary: return {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array(), f = PackedVector3Array()}

func _ground_mat() -> ShaderMaterial:
	if _mats.has("ground"): return _mats.ground
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/ground.gdshader"); textured(mat)
	mat.set_shader_parameter("vein", Color(cfg.vein)); mat.set_shader_parameter("vein_power", float(cfg.get("veinp", 0.0)))
	mat.set_shader_parameter("mode", {"belt": 1, "cyl": 2}.get(kind, 0)); mat.set_shader_parameter("wet", float(cfg.get("wet", 0.0))); mat.set_shader_parameter("hue", float(cfg.get("hue", 0.2))); mat.set_shader_parameter("patchy", float(cfg.get("patchy", 0.5)))
	mat.set_shader_parameter("strata", float(cfg.get("strata", 0.0))); mat.set_shader_parameter("ledge", float(cfg.get("ledge", 0.0))); mat.set_shader_parameter("ledge_col", Color(cfg.get("ledge_col", "47602c"))); mat.set_shader_parameter("vivid", float(cfg.get("vivid", 1.0))); mat.set_shader_parameter("sere", float(cfg.get("sere", 0.0))); mat.set_shader_parameter("snow", float(cfg.get("snow_b", 0.0))); mat.set_shader_parameter("lawns", 1.0 if cfg.has("turf") else 0.0)
	mat.set_shader_parameter("l_path", float(cfg.soil[3] if cfg.soil.size() > 3 else 10)); mat.set_shader_parameter("t_path", Color(cfg.get("path_col", "ffffff"))); mat.set_shader_parameter("lava_y", float(cfg.get("lava", -99.0))); mat.set_shader_parameter("wet_y", float(cfg.get("water", -99.0)))
	for i in 3: mat.set_shader_parameter(["l_top", "l_mix", "l_cliff"][i], float(cfg.soil[i])); mat.set_shader_parameter(["t_top", "t_mix", "t_cliff"][i], Color(cfg.ground[i]))
	if cfg.has("slabs"): mat.set_shader_parameter("slabs", float(cfg.slabs)); mat.set_shader_parameter("tex_k", _tex("cracks"))
	_mats.ground = mat; return mat

func _build_mat(theme: String) -> ShaderMaterial:
	if _mats.has(theme): return _mats[theme]
	var c := _theme(theme); var m := ShaderMaterial.new(); m.shader = load("res://shaders/build.gdshader"); textured(m)
	for k in ["moss", "soot", "wet", "snow", "aged", "flush", "rain", "grown"]: m.set_shader_parameter(k, float(c.get(k + "_b", c.get(k, 0.0))))
	if cfg.has("magma"): m.set_shader_parameter("under", Color(cfg.magma.get("under", "ff5a1a")) * 1.5); m.set_shader_parameter("under_y", float(cfg.lava)); m.set_shader_parameter("under_h", 1.7)
	m.set_shader_parameter("moss_col", Color(c.get("moss_col", "44521f"))); _mats[theme] = m; return m

func _theme(theme: String) -> Dictionary: return cfg if theme == "" else cfg.merged(cfg.themes[theme], true)

## Foliage. Photographed cards keep their own colour, tinted by `high`, unless this world dyes its leaves.
func _leaf_mat(cards: bool, low: String, high: String, sway: float, reach: float, dye := -1.0) -> ShaderMaterial:
	var key := "%s%s%s%s%s%s" % [cards, low, high, reach, sway, dye]
	if not _mats.has(key):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/leaf.gdshader"); m.set_shader_parameter("tex", _tex("leaves")); m.set_shader_parameter("cards", 1.0 if cards else 0.0); m.set_shader_parameter("dye", dye if dye >= 0.0 else float(cfg.get("dye", 0.0))); m.set_shader_parameter("calm", float(cfg.get("calm", 0.0))); m.set_shader_parameter("snow", float(cfg.get("snow_b", 0.0)))
		m.set_shader_parameter("low", Color(low)); m.set_shader_parameter("high", Color(high)); m.set_shader_parameter("sway", sway); m.set_shader_parameter("reach", reach); _mats[key] = m
	return _mats[key]

func _decal_mat() -> ShaderMaterial:
	if not _mats.has("decal"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/decal.gdshader"); m.set_shader_parameter("tex", _tex("decals")); _mats.decal = m
	return _mats.decal

## Trodden ground: a web of tracks, 1 in the middle of one.
var _worn := 1.0 # how much there is of paths
func path_at(p: Vector3) -> float:
	if _worn <= 0.0: return 0.0
	if _track.size(): return _track[(clampi(roundi((p.z + _reach) / _step), -1, _wide - 2) + 1) * _wide + clampi(roundi((p.x + _reach) / _step), -1, _wide - 2) + 1] # see Land.worn
	if land and land.p.size(): return land.worn(p.x, p.z)
	var q := p * 0.5 if not _level() else Vector3(p.x, 0, p.z) * 0.36; return smoothstep(0.085 if _level() else 0.05, 0.012, absf(noise.get_noise_3dv(q + Vector3(700, 0, 700))) + 0.012 * noise.get_noise_3dv(p * 7.0)) * _worn

func _shade(p: Vector3, _n: Vector3) -> Color:
	return Color(1.0 + 0.16 * noise.get_noise_3dv(p * 9.0), path_at(p), 1.0)

## What a point on a surface is made of, for dust, marks and sounds: "earth", "snow", "stone" or "metal", and the colour of its dust.
func surface(p: Vector3, n: Vector3) -> Array:
	var ground := false; var dust := Color(cfg.get("path_col", cfg.get("fog_col", "a09a90")))
	match kind:
		"terrain": ground = p.y - height(p.x, p.z) < 0.16
		"isles": ground = p.y - height(p.x, p.z) < 0.16 and n.y > 0.5; if n.y < 0.3 and absf(p.y) < 90.0 and isles.on(p.x, p.z, 0.6) >= 0: return ["stone", dust.lerp(Color("cfc4ae"), 0.5)]
		"belt": if bodies.size(): var b: Dictionary = bodies[body_at(p)]; ground = p.distance_to(b.c) < float(b.r) + 0.6 and n.dot((p - (b.c as Vector3)).normalized()) > 0.6
		"cyl": ground = Vector2(p.x, p.y).length() > float(cfg.get("radius", 56.0)) - 0.4
	if ground: return ["snow", Color("e8eef4")] if cfg.id == "whiteout" else ["earth", Color(cfg.get("dirt", "6a5238")).lerp(dust, 0.10 + 0.55 * path_at(p))] # soil flies up from under turf, dust from a path
	if kind == "halls": return ["metal" if hash(Vector3i((p * 0.5).round())) % 5 < 2 else "stone", Color("b8b6b0")]
	if cfg.get("style", "human") == "stone": return ["stone", dust.lerp(Color("cfc4ae"), 0.5)]
	return ["metal" if hash(Vector3i((p * 0.4).round())) % 5 < 3 else "stone", Color("b4aea4")]

## A breath of wind, where there is air to blow.
func wind(_p: Vector3) -> Vector3: return Vector3(0.8, 0, 0.35) if _level() else Vector3.ZERO

## The way to the sun, its light, and the light of the shade, for whatever is drawn without the engine's own lamps.
func daylight() -> Array:
	var h := Color(cfg.get("fog_col", "808080")).srgb_to_linear() * 0.8; h.a = float(cfg.get("fog", 0.0))
	var s := Color(cfg.get("sun", "ffffff")).srgb_to_linear(); var a := Color(cfg.get("amb", "909090")).srgb_to_linear(); var e: float = (sun.light_energy if sun else 1.0) * (0.22 if kind == "halls" else 0.85)
	var to := sun.global_basis.z if sun else Vector3.UP
	if kind == "cyl" and is_inside_tree(): var c := get_viewport().get_camera_3d(); if c: to = -Vector3(c.global_position.x, c.global_position.y, 0.0001).normalized(); e *= 0.8
	return [to, Color(s.r * e, s.g * e, s.b * e), Color(a.r, a.g, a.b) * float(cfg.get("amb_e", 1.0)) * (0.9 if kind == "halls" else 1.1), h]

static func frame(pos: Vector3, up: Vector3, yaw := 0.0) -> Transform3D:
	var r := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(r, up, r.cross(up)) * Basis(Vector3.UP, yaw), pos)

func _box(f: Transform3D, at: Vector3, size: Vector3, col := 0, rot := Vector3.ZERO, solid := true) -> void:
	var xf := f * Transform3D(Basis.from_euler(rot), at)
	if _rec != null:
		_rec.blocks.append([xf, size, col, -at.y if rot == Vector3.ZERO else -99.0])
		if solid: var s := BoxShape3D.new(); s.size = size; _rec.boxes.append([s, xf])
		return
	_loose.block(xf, size, col)
	if solid: var s := BoxShape3D.new(); s.size = size; _hit(s, xf)

func _hit(s: Shape3D, xf: Transform3D, foot := true) -> void: # foot: the ground is banked up where this comes out of it
	var cs := CollisionShape3D.new(); cs.shape = s; cs.transform = xf; _solid.add_child(cs)
	if foot and (not s is ConcavePolygonShape3D or xf != Transform3D.IDENTITY): _feet.append([s, xf])

func _wallbox(size: Vector3, at: Vector3) -> void:
	var s := BoxShape3D.new(); s.size = size; _rec.boxes.append([s, Transform3D(Basis(), at)])

func _spot(f: Transform3D, at: Vector3) -> void:
	if _rec != null: _rec.spots.append(at)
	else: item_spots.append({pos = f * at, up = f.basis.y})

func _show(k: Kit, f: Transform3D, theme: String, d := {}, far := false) -> void: for n in _shown(k, f, theme, d, far): _solid.add_child(n)
## The same for a design that may still be on the drawing board.
func _show_design(d: Dictionary, f: Transform3D, theme: String, far := false) -> void: _build_mat(theme); _later(_solid, func() -> Array[Node]: return _shown(d.kit, f, theme, d, far))
func _shown(k: Kit, f: Transform3D, theme: String, d := {}, far := false) -> Array[Node]:
	var out: Array[Node] = []; _drawn(d)
	if d.is_empty():
		for part: String in ["base", "det", "dec", "vine"]: d[part] = k.get(part).done() if k.get(part).v.size() else null
	for part: String in ["base", "det", "dec", "vine"]:
		if d[part] == null or (far and part != "base"): continue
		var mi := MeshInstance3D.new(); mi.mesh = d[part]; mi.transform = f
		if part in ["base", "det"]: mi.material_override = _build_mat(theme)
		elif part == "dec": mi.material_override = _decal_mat()
		else: mi.material_override = _leaf_mat(true, "20300f", cfg.get("ivy", "e8f0d8"), 0.05, 90.0)
		if part != "base" or far or d.get("plain", false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == "det": mi.visibility_range_end = 42.0; mi.visibility_range_end_margin = 2.0 # so nothing blinks for somebody who stands right at the edge
		elif part != "base": mi.visibility_range_end = 75.0; mi.visibility_range_end_margin = 2.0
		out.append(mi)
	return out

func _design(what: String, variant: int, theme: String) -> Dictionary:
	var key := "%s/%d/%s" % [what, variant, theme]
	if not _cache.has(key):
		var d := {blocks = [], boxes = [], veils = [], spots = [], heavy = [], soon = [], kit = Kit.new(_theme(theme), hash(key) + int(cfg.seed))}
		d.kit.loose = kind in ["terrain", "belt", "isles"]
		var city := Facade.has(what); _rec = d; if city: Facade.solid(d, what, variant)
		if not city: _blocks(what, Transform3D.IDENTITY)
		_rec = null; _soon.append_array(d.soon); d.plain = what in Facade.FLUSH; _cache[key] = d
		if city or what.begins_with("horn"): _draw(d.kit, d.blocks, what, variant); d.job = -1 # these bring finished meshes, which is nothing for another core
		else: d.job = WorkerThreadPool.add_task(_draw.bind(d.kit, d.blocks, what, variant), true)
	return _cache[key]

## What a design looks like. It has dice of its own and touches nothing but its kit, so any core can do it.
static func _draw(k: Kit, blocks: Array, what: String, variant: int) -> void:
	for b: Array in blocks: k.block(b[0], b[1], b[2], b[3])
	if Facade.has(what): Facade.draw(k, what, variant)
	elif not what.begins_with("wall_") and not what.begins_with("lid_"): k.dress(what)
	else: k.panel(what, variant)

## Waits for the drawing of a design, if need be, and makes its meshes.
func _drawn(d: Dictionary) -> void:
	if not d.has("job"): return
	if d.job >= 0: WorkerThreadPool.wait_for_task_completion(d.job)
	d.erase("job"); d.lamps = d.kit.lamps
	for part: String in ["base", "det", "dec", "vine"]: d[part] = d.kit.get(part).done() if d.kit.get(part).v.size() else null
	if d.kit.whole: d.base = d.kit.whole

## Places one structure. Its design is drawn the first time and shared after that.
func _structure(what: String, f: Transform3D, theme := "", variants := 2) -> void:
	var d := _design(what, rng.randi() % variants, theme); _show_design(d, f, theme)
	for b: Array in d.boxes: _hit(b[0], f * b[1])
	for b: Array in d.veils: var cs := CollisionShape3D.new(); cs.shape = b[0]; cs.transform = f * b[1]; _seen.add_child(cs)
	for p: Vector3 in d.spots: item_spots.append({pos = f * p, up = f.basis.y})
	for p: Vector3 in d.heavy: heavy_spots.append({pos = f * p, up = f.basis.y})
	if d.has("trails"): Built.trail(self, f, d)
	_later(_solid, func() -> Array[Node]: return _settle(d.kit, f, theme) if d.kit.strewn.size() else ([] as Array[Node]))
	_later(self, func() -> Array[Node]:
		var out: Array[Node] = []
		for l: Array in d.lamps: out.append(_light(f * l[0], Color(l[2] if l.size() > 2 else _theme(theme).build[2]), l[1], 11.0 if kind != "stack" else 8.0))
		return out)

## Loose stones round a structure, each one a little way into the ground that is really under it.
func _settle(k: Kit, f: Transform3D, theme: String) -> Array[Node]:
	var b := Parts.Builder.new(); var inv := f.affine_inverse()
	for e: Array in k.strewn:
		var p: Vector3 = f * (e[0] as Vector3); var up := Vector3.UP; var s: Vector3 = e[1]
		if kind == "belt":
			var i := 0; for q in bodies.size(): if p.distance_to(bodies[q].c) - bodies[q].r < p.distance_to(bodies[i].c) - bodies[i].r: i = q
			up = (p - bodies[i].c).normalized(); p = _surf(i, up)
		else:
			p.y = height(p.x, p.z); if p.y < -90.0: continue
			up = Vector3(height(p.x - 0.5, p.z) - height(p.x + 0.5, p.z), 1.0, height(p.x, p.z - 0.5) - height(p.x, p.z + 0.5)).normalized()
		if up.dot(f.basis.y.normalized()) < 0.8: continue # nothing lies on the face of a cliff
		k.bx(b, Transform3D(Basis(Quaternion(Vector3.UP, inv.basis * up)), inv * p), Vector3(0, s.y * 0.2, 0), s, e[2], e[3], 0.06, e[4])
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.transform = f; mi.material_override = _build_mat(theme); mi.visibility_range_end = 110.0; mi.visibility_range_end_margin = 3.0; return [mi]

func _lamp(p: Vector3, c: Color, e: float, r: float) -> void: add_child(_light(p, c, e, r))
func _light(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e * 1.6; l.omni_range = r; l.omni_attenuation = 1.2; l.light_specular = 1.2 if kind != "halls" else 0.35
	l.distance_fade_enabled = true; l.distance_fade_begin = cfg.get("lamp_far", 38.0); l.distance_fade_length = l.distance_fade_begin * 0.37; return l

func _blocks(what: String, f: Transform3D) -> void:
	match what:
		"cover":
			_box(f, Vector3(0, -0.3, 0), Vector3(4.6, 3.2, 1.0))
			_box(f, Vector3(0, 0.9, 0.52), Vector3(3.4, 0.1, 0.06), 2, Vector3.ZERO, false)
			_box(f, Vector3(0, 0.9, -0.52), Vector3(3.4, 0.1, 0.06), 2, Vector3.ZERO, false)
			_box(f, Vector3(2.6, -0.8, 1.2), Vector3(1.6, 3.4, 1.6), 1)
		"alley": # two walls for wall jumps, prize on the bridge
			for s in [-1, 1]:
				_box(f, Vector3(s * 2.9, 2.5, 0), Vector3(1.0, 11, 11))
				_box(f, Vector3(s * 2.38, 3.2, 0), Vector3(0.06, 0.14, 9.5), 2, Vector3.ZERO, false)
				_box(f, Vector3(s * 3.42, 6.2, 0), Vector3(0.06, 0.14, 9.5), 2, Vector3.ZERO, false)
			_box(f, Vector3(0, 7.7, 0), Vector3(6.6, 0.5, 4), 1)
			_spot(f, Vector3(0, 8.0, 0)); _spot(f, Vector3(0, 0.3, 0))
		"tower":
			_box(f, Vector3(0, 4, 0), Vector3(5, 14, 5))
			_box(f, Vector3(0, 2.4, 3.6), Vector3(5, 0.5, 2.4), 1)
			_box(f, Vector3(3.6, 5.6, 0), Vector3(2.4, 0.5, 5), 1)
			_box(f, Vector3(0, 8.4, -3.6), Vector3(5, 0.5, 2.4), 1)
			for s in [-1, 1]:
				_box(f, Vector3(s * 2.53, 6, 2.0), Vector3(0.06, 9, 0.14), 2, Vector3.ZERO, false)
				_box(f, Vector3(s * 2.0, 6, -2.53), Vector3(0.14, 9, 0.06), 2, Vector3.ZERO, false)
			_box(f, Vector3(0, 13.5, 0), Vector3(0.3, 5, 0.3), 2, Vector3.ZERO, false)
			_spot(f, Vector3(1.4, 11.3, 1.4))
		"bunker":
			_box(f, Vector3(0, 0.7, -4), Vector3(9, 6, 0.8))
			_box(f, Vector3(-4.2, 0.7, 0), Vector3(0.8, 6, 7.4))
			_box(f, Vector3(4.2, 0.7, -1.6), Vector3(0.8, 6, 4.4))
			_box(f, Vector3(0, 3.9, 0), Vector3(10, 0.6, 9), 1)
			_box(f, Vector3(-2.6, -0.4, 4), Vector3(3.6, 3.4, 0.7))
			_box(f, Vector3(0, 3.55, -3.5), Vector3(6, 0.08, 0.1), 2, Vector3.ZERO, false)
			_box(f, Vector3(6.6, 1.2, 2), Vector3(3.2, 0.5, 9.4), 1, Vector3(0.56, 0, 0))
			_spot(f, Vector3(0, 0.3, 0)); _spot(f, Vector3(0, 4.3, 0))
		"arch":
			for s in [-1, 1]:
				_box(f, Vector3(s * 5, 2.5, 0), Vector3(1.8, 11, 2.4), 0, Vector3(0, 0, s * 0.12))
			_box(f, Vector3(0, 8.0, 0), Vector3(11.5, 1.0, 2.8), 1)
			_box(f, Vector3(0, 7.45, 0), Vector3(8, 0.1, 0.3), 2, Vector3.ZERO, false)
			_spot(f, Vector3(0, 0.3, 0))
		"fins":
			for k in 4: _box(f, Vector3((k - 1.5) * 3.4, 0.6 + (k % 2) * 0.9, (k % 2) * 2.2), Vector3(0.7, 6 + (k % 2) * 2, 4.4), k % 2, Vector3(0, 0.25, 0))
			_spot(f, Vector3(0, 0.3, 4))
		"podium": # heavy weapons live here, in the open
			_box(f, Vector3(0, -0.7, 0), Vector3(6, 2.6, 6), 1)
			_box(f, Vector3(0, 0.0, 0), Vector3(4, 2.2, 4))
			_box(f, Vector3(0, 1.13, 0), Vector3(2.6, 0.08, 2.6), 2, Vector3.ZERO, false)
			for s in 4:
				var a := s * PI / 2 + PI / 4
				_box(f, Vector3(cos(a) * 4.6, 1.2, sin(a) * 4.6), Vector3(0.9, 6, 0.9))
			_rec.heavy.append(Vector3(0, 1.3, 0))
		"viaduct": # raised causeway, open underneath
			_box(f, Vector3(0, 3.3, 0), Vector3(4.4, 0.7, 18), 1)
			for k in 3: _box(f, Vector3(0, 0.2, (k - 1) * 7.6), Vector3(3.2, 5.6, 1.5))
			_box(f, Vector3(0, 1.3, 12.6), Vector3(3.8, 0.5, 9.0), 1, Vector3(0.48, 0, 0))
			for s in [-1, 1]: _box(f, Vector3(s * 2.0, 4.0, 2.6), Vector3(0.35, 0.8, 9.0))
			_spot(f, Vector3(0, 3.8, -6)); _spot(f, Vector3(0, 0.3, 3.8))
		"lid_floor": _wallbox(Vector3(6, 0.6, 6), Vector3(0, -0.3, 0))
		"lid_roof": _wallbox(Vector3(6, 0.6, 6), Vector3(0, 0.3, 0)); Built.veil(_rec, Vector3(0, -0.30, 0), Vector3(6, 0.60, 6))
		"wall_48", "wall_90", "wall_108", "wall_top_42", "wall_top_60", "wall_top_18": var h := float(what.get_slice("_", what.get_slice_count("_") - 1)) / 10.0; _wallbox(Vector3(6, h, 0.6), Vector3(0, h / 2, -0.3))
		"crates":
			_box(f, Vector3(-0.7, 0.7, 0), Vector3(1.7, 1.4, 1.7)); _box(f, Vector3(1.1, 0.5, 0.3), Vector3(1.4, 1.0, 1.4), 1); _box(f, Vector3(-0.6, 1.85, 0.1), Vector3(1.2, 0.9, 1.2), 1, Vector3(0, 0.3, 0))
		"tank": # containment cylinder
			_box(f, Vector3(0, 0.25, 0), Vector3(2.8, 0.9, 2.8), 1); _box(f, Vector3(0, 4.3, 0), Vector3(2.6, 0.6, 2.6), 1)
			var cy := CylinderShape3D.new(); cy.radius = 1.05; cy.height = 4.0; _rec.boxes.append([cy, Transform3D(Basis(), Vector3(0, 2.4, 0))])
		"catwalk":
			_box(f, Vector3(0, 3.4, 0), Vector3(5.6, 0.4, 5.6), 1); _box(f, Vector3(0, 1.55, 5.9), Vector3(2.8, 0.35, 7.4), 1, Vector3(0.52, 0, 0))
			for s in 4: _box(f, Vector3((s % 2 - 0.5) * 4.8, 1.5, (s / 2 - 0.5) * 4.8), Vector3(0.45, 3.4, 0.45))
			_spot(f, Vector3(0, 3.8, 0))
		_:
			if Built.has(what): Built.solid(_rec, what)
			elif Relic.has(what): Relic.solid(_rec, what)
			elif Wild.KINDS.has(what) and _rec != null: Wild.solid(_rec, what)

## Room each kind of structure needs around it.
const ROOM := {"horn_e": 4.0, "horn_t": 4.5, "horn_s": 14.0, "monolith_38_0": 15.0, "flare_24": 7.0, "flare_26": 7.5, "saucer": 13.0, "ledge": 8.0, "gate": 9.0, "cover": 4.0, "twall": 5.0, "viaduct": 10.0, "keep": 11.0, "helix": 8.0, "mushroom": 7.5, "dish": 5.0, "obelisk": 7.5}

func _free(p: Vector3, r: float) -> bool:
	for t: Array in _taken:
		if p.distance_to(t[0]) < r + t[1]: return false
	return true

func _pad(pos: Vector3, up: Vector3, vel: Vector3, land := Vector3.INF) -> void:
	pads.append({pos = pos, up = up, vel = vel, land = land})
	_taken.append([pos, 5.0])
	var f := frame(pos, up); var go := vel - up * vel.dot(up); var how: String = cfg.get("pad", "ring")
	if how == "ramp" and go.length() > 1.0: # a tilted plate, facing where it throws you
		f = Transform3D(Basis(up.cross(go.normalized()), up, go.normalized()), pos); var P := PackedVector3Array()
		for x: float in [-1.75, 1.75]: P.append_array([Vector3(x, -1.0, -2.0), Vector3(x, 0.12, -2.0), Vector3(x, 1.16, 1.9), Vector3(x, 0.8, 2.0), Vector3(x, -1.0, 2.0)])
		var h := ConvexPolygonShape3D.new(); h.points = P; _hit(h, f)
	else: var c := CylinderShape3D.new(); c.radius = 1.9; c.height = 1.2; _hit(c, f.translated_local(Vector3(0, -0.5, 0)))
	pads[-1].f = f

static var _pad_mesh := {}
## Launch pads look the same wherever the sport goes: a dark plate, a lit face, a column of light. What differs is the rim.
func _pad_visual(p: Dictionary) -> void:
	var how: String = cfg.get("pad", "ring"); var hue := Color(cfg.get("pad_col", "35b8ff")); var f: Transform3D = p.f
	if not _pad_mesh.has(how): _pad_mesh[how] = _pad_shape(how)
	var body := MeshInstance3D.new(); body.mesh = _pad_mesh[how][0]; body.material_override = _build_mat(""); body.transform = f; body.visibility_range_end = 160.0; add_child(body)
	var face := MeshInstance3D.new(); face.mesh = _pad_mesh[how][1]; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/pad.gdshader"); sm.set_shader_parameter("mode", {"ramp": 1, "octa": 2}.get(how, 0)); sm.set_shader_parameter("hue", hue); face.material_override = sm; face.transform = f; face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(face)
	var c := CylinderMesh.new(); c.top_radius = 1.15; c.bottom_radius = 1.0; c.height = 6.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 24; c.rings = 1
	var m := MeshInstance3D.new(); m.mesh = c; m.material_override = Fx.mat(2); m.set_instance_shader_parameter("tint", hue); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = frame(p.pos + p.up * (3.1 if how != "ramp" else 3.6), p.up); add_child(m); _lamp(p.pos + p.up * 1.2, hue, 0.8, 7.0)

static func _pad_shape(how: String) -> Array: # [frame, lit face with UV -1..1]
	var b := Parts.Builder.new(); var g := Parts.Builder.new(); var dark := Parts.solid("2b3034"); var mid := Parts.solid("565c5e"); var pale := Parts.solid("8d9290"); var I := Transform3D.IDENTITY; var lit := Parts.glow("35b8ff", 0.9)
	var fan := func(R: Array) -> void: # the lit face, a flat fan
		for q in R.size(): for v: Vector3 in [Vector3.ZERO, R[q], R[(q + 1) % R.size()]]: g.v.append(Vector3(v.x, 0.115, v.z)); g.n.append(Vector3.UP); g.c.append(Color.WHITE); g.uv.append(Vector2(v.x, v.z) / R[0].length()); g.uv2.append(Vector2.ZERO)
	if how == "ramp":
		var t := Transform3D(Basis(Vector3.RIGHT, -0.26), Vector3(0, 0.62, 0)) # up towards +z
		Built.cube(b, t, Vector3(0, -0.10, 0), Vector3(3.3, 0.14, 3.9), dark, Kit.STEEL)
		for s: float in [-1.0, 1.0]:
			Built.cube(b, t, Vector3(s * 1.62, 0.02, 0), Vector3(0.26, 0.30, 4.1), mid, Kit.PLATED); Built.cube(b, t, Vector3(0, 0.0, s * 1.94), Vector3(3.1, 0.24, 0.22), mid, Kit.PLATED); Built.cube(b, t, Vector3(s * 1.62, 0.18, 0), Vector3(0.08, 0.04, 3.7), lit, Kit.LIT)
			Built.cube(b, I, Vector3(s * 1.45, 0.05, 1.7), Vector3(0.24, 2.0, 0.24), dark, Kit.STEEL); Built.strut(b, Vector3(s * 1.45, -0.6, 0.0), Vector3(s * 1.45, 0.9, 1.6), 0.12, mid, Kit.STEEL); Built.cube(b, I, Vector3(s * 1.45, -0.02, 1.7), Vector3(0.6, 0.14, 0.7), pale, Kit.STEEL)
			for q in 4: b.bolt(Vector3.ZERO, 0.05, pale, Kit.STEEL, t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * 1.62, 0.17, -1.8 + q * 1.2)))
		var P := [Vector3(-1.46, -0.015, -1.82), Vector3(1.46, -0.015, -1.82), Vector3(1.46, -0.015, 1.82), Vector3(-1.46, -0.015, 1.82)]
		for i: int in [0, 1, 2, 0, 2, 3]: g.v.append(t * P[i]); g.n.append(t.basis.y); g.c.append(Color.WHITE); g.uv.append(Vector2(P[i].x / 1.46, P[i].z / 1.82)); g.uv2.append(Vector2.ZERO)
	else:
		var n := 8 if how == "octa" else 40; var turn := Transform3D(Basis(Vector3.UP, PI / n), Vector3.ZERO); var R := []; var r1 := 1.42 if how == "octa" else 1.12
		b.lathe([[-1.1, 1.96], [-0.10, 1.96], [0.02, 1.90], [0.02, r1 + 0.02], [0.10, r1 + 0.02], [0.10, r1 - 0.06], [0.02, r1 - 0.08]], n, dark, Kit.STEEL, turn)
		if how == "octa":
			for q in 8: var a := q * TAU / 8; Built.cube(b, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(0, 0.05, 1.61), Vector3(1.20, 0.12, 0.28), mid, Kit.PLATED); Built.cube(b, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(0, 0.10, 1.47), Vector3(1.14, 0.05, 0.05), lit, Kit.LIT)
		else:
			for q in 16: # plates round the rim
				var a0 := (q + 0.06) * TAU / 16; var a1 := (q + 0.94) * TAU / 16; var warn := how == "hazard"; var col := (Parts.solid("d9a51c") if q % 2 else Parts.solid("1d1e1e")) if warn else (pale if q % 4 == 0 else mid); var y := 0.09
				for k in 2:
					var u0 := lerpf(a0, a1, k / 2.0); var u1 := lerpf(a0, a1, (k + 1) / 2.0); var C := [Vector3(cos(u0), 0, sin(u0)), Vector3(cos(u1), 0, sin(u1))]; var up := Vector3.UP * y
					Built.quad(b, C[0] * 1.42 + up, C[1] * 1.42 + up, C[1] * 1.88 + up, C[0] * 1.88 + up, Vector3(0, -9, 0), col, Kit.PLATED); Built.quad(b, C[0] * 1.88 + up, C[1] * 1.88 + up, C[1] * 1.97 - Vector3.UP * 0.08, C[0] * 1.97 - Vector3.UP * 0.08, (C[0] + C[1]) * 0.5, col, Kit.PLATED); Built.quad(b, C[0] * 1.42 + up, C[1] * 1.42 + up, C[1] * 1.40, C[0] * 1.40, (C[0] + C[1]) * 1.5, col, Kit.PLATED)
			b.lathe([[0.03, 1.36], [0.07, 1.34], [0.07, 1.24], [0.03, 1.22]], 40, lit, Kit.LIT)
			for q in 4: var a := (q + 0.5) * TAU / 4; Built.cube(b, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(0, -0.12, 2.02), Vector3(0.5, 0.30, 0.34), mid, Kit.STEEL); Built.cube(b, Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(0, 0.04, 2.04), Vector3(0.28, 0.05, 0.18), lit, Kit.LIT)
		for q in n: var a := (q + 0.5) * TAU / n; R.append(Vector3(cos(a), 0, sin(a)) * r1)
		fan.call(R)
	if (g.v[1] - g.v[0]).cross(g.v[2] - g.v[0]).dot(g.n[0]) > 0.0: # clockwise is the front
		for i in range(0, g.v.size(), 3): var t := g.v[i + 1]; g.v[i + 1] = g.v[i + 2]; g.v[i + 2] = t; var u := g.uv[i + 1]; g.uv[i + 1] = g.uv[i + 2]; g.uv[i + 2] = u
	return [b.done(), g.done()]

## Is this knee-deep in lava?
func hot(p: Vector3) -> bool: return p.y < float(cfg.get("lava", -99.0)) + 0.25 if city else cfg.has("lava") and p.y < float(cfg.lava) + 0.25 and absf(p.x - land.molten(p.z)) < Land.MOLTEN + 1.2

func _multi(mesh: Mesh, mat: Material, xs: Array, reach: float, shadow := false) -> void: for n in _many(mesh, mat, xs, reach, shadow): add_child(n)
func _many(mesh: Mesh, mat: Material, xs: Array, reach: float, shadow := false) -> Array[Node]:
	var out: Array[Node] = []
	var cells := {} # split by area so whole patches can be skipped
	for x: Transform3D in xs: cells.get_or_add(Vector3i((x.origin / 24.0).floor()), []).append(x)
	for c: Vector3i in cells:
		var l: Array = cells[c]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = l.size()
		var mid: Vector3 = (Vector3(c) + Vector3.ONE * 0.5) * 24.0
		for i in l.size(): mm.set_instance_transform(i, Transform3D(l[i].basis, l[i].origin - mid))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.position = mid; mi.visibility_range_end = reach; mi.visibility_range_end_margin = 2.0
		if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(mi)
	return out

func _place_at(s: Dictionary, k0: float, k1: float) -> Transform3D:
	var f := frame(s.pos, s.up, rng.randf() * TAU); return Transform3D(f.basis.scaled(Vector3.ONE * rng.randf_range(k0, k1)), f.origin)

const CARD := {bough = 0, feather = 1, grass = 2, vine = 3, ivy = 4, fern = 5, spray = 6, shrub = 7, hay = 8, frond = 9, bloom = 10, willow = 11, meadow = 12, seeds = 13, clover = 14, thorn = 15}
static func _cards(b: Parts.Builder, xf: Transform3D, w: float, h: float, tone: float, shrink: float, bend := 1.0, cell := 0, normal := Vector3.ZERO) -> void:
	var o := Vector2(cell % 4, cell / 4) * 0.25; var flip := (b.v.size() / 6) % 2 == 1
	for i: int in [0, 1, 2, 0, 2, 3]:
		var q := Vector2([-0.5, 0.5, 0.5, -0.5][i], [1, 1, 0, 0][i]); b.v.append(xf * Vector3(q.x * w, q.y * h, 0)); b.n.append(normal if normal != Vector3.ZERO else (xf.basis.z * 0.35 + Vector3.UP).normalized()); b.uv.append(o + Vector2(0.5 - q.x if flip else q.x + 0.5, 1.0 - q.y) * 0.246 + Vector2(0.002, 0.002)); b.uv2.append(Vector2.ZERO)
		b.c.append(Color(tone * lerpf(0.72, 1.0, q.y), bend * q.y, shrink))

## Boulders, crystals and shards lying about.
## Whether a loose stone would stay where it is, or roll off down a cliff.
func _lies(x: Transform3D) -> bool:
	var p := x.origin; return Vector2(height(p.x + 0.7, p.z) - height(p.x - 0.7, p.z), height(p.x, p.z + 0.7) - height(p.x, p.z - 0.7)).length() < 1.1

func _scatter(spots: Array) -> void:
	var b := Parts.Builder.new(); var cr := Parts.glow(cfg.vein, 0.7); var tint: Color = Parts.solid(cfg.ground[2]) * 1.1; tint.a = 0.0
	match cfg.scatter:
		"crystal":
			for k in 6: b.loft([[-0.5, 0.09, 0.09, 0.04], [0.5 + k * 0.22, 0.16, 0.13, 0.06], [0.95 + k * 0.34, 0.01, 0.01, 0.004]], cr if k % 3 == 0 else Parts.solid(cfg.build[1]), Kit.LIT if k % 3 == 0 else Kit.PEARL, Transform3D(Basis.from_euler(Vector3(0.45 * cos(k * 1.7), 0, 0.5 * sin(k * 1.7))), Vector3(cos(k * 1.1), 0, sin(k * 1.1)) * 0.24))
		_:
			if cfg.has("slabs"): # splinters of the same rock
				for k in 3: _multi(Rock.design("block", k)[0], _ground_mat(), spots.map(func(s): var x := _place_at(s, 0.18, 0.62); var q := x * (Vector3(cos(k * 2.0), 0, sin(k * 2.0)) * 1.3 * k); x.origin = Vector3(q.x, height(q.x, q.z), q.z); x.basis *= Basis.from_euler(Vector3(k * 0.3, k * 2.0, k * 0.25)); return x).filter(_lies), 130.0, true)
				return
			for k in 3:
				var rows := [] # lumpy boulder
				for y in 9:
					var row := PackedVector3Array(); var v := y / 8.0
					for q in 14:
						var a := q * TAU / 14; var rr := pow(sin(clampf(0.10 + v * 0.86, 0, 1) * PI), 0.62) * (0.66 + 0.55 * noise.get_noise_3d(cos(a) * 60.0 + k * 90.0, v * 70.0, sin(a) * 60.0) + 0.22 * noise.get_noise_3d(cos(a) * 190.0 + k * 40.0, v * 210.0, sin(a) * 190.0))
						rr *= 1.0 - 0.16 * smoothstep(0.25, 0.9, cos(a * 2.0 + k * 1.9)) # split faces
						row.append(Vector3(cos(a) * rr, (v - 0.35) * 1.1 + 0.07 * noise.get_noise_3d(cos(a) * 120.0, v * 90.0, sin(a) * 120.0 + k * 50.0), sin(a) * rr))
					rows.append(row)
				var tall := 1.0 if cfg.scatter == "rock" else 1.9
				b.skin(rows, tint, Kit.ROCK, Transform3D(Basis.from_euler(Vector3(k * 0.3, k * 2.0, k * 0.25)).scaled(Vector3(1, tall, 1) * (0.75 - k * 0.2))))
				if _level(): # each stone finds its own footing
					_multi(b.done(), _build_mat(""), spots.map(func(s): var x := _place_at(s, 0.45, 1.7); var q := x * (Vector3(cos(k * 2.0), 0, sin(k * 2.0)) * 0.6 * k); x.origin = Vector3(q.x, height(q.x, q.z), q.z); return x).filter(_lies), 130.0); b = Parts.Builder.new()
			if _level(): return
	_multi(b.done(), _build_mat(""), spots.map(func(s): return _place_at(s, 0.45, 1.7)), 130.0)

func _grass(spots: Array) -> void:
	var g: Dictionary = cfg.grass; var dry: float = g.get("dry", 0.0); var mat := _leaf_mat(true, g.low, g.high, 0.10, 46.0); var piles := [[], [], []]
	for s: Dictionary in spots: piles[2 if rng.randf() < dry else rng.randi() % 2].append(_place_at(s, 0.6, 1.35))
	for v in 3: # three tufts, one of them dry
		var b := Parts.Builder.new()
		for k in 3: _cards(b, Transform3D(Basis(Vector3.UP, k * PI / 3 + 0.2 + v) * Basis(Vector3.RIGHT, 0.14 * (k - 1)), Vector3(cos(k * 2.1 + v), -0.07, sin(k * 2.1 + v)) * 0.17), 0.80 + 0.10 * k, [0.66, 0.50, 0.74][v] + k * 0.06, 0.8 + k * 0.1, 1.0, 1.0, CARD.hay if v == 2 else CARD.grass)
		_multi(b.done(), mat, piles[v], 62.0)

func _meadow_rows(z0: int, z1: int, n: int, st: float, size: float, wet: float, y: PackedFloat32Array, lush: PackedFloat64Array, full: Array) -> PackedFloat32Array:
	var d := PackedFloat32Array(); d.resize((z1 - z0) * n * 2); var k := 0; var last := n * n - 1; var green := lush.size() > 0
	for z in range(z0, z1):
		for x in n:
			var i := z * n + x; var h := y[i]; d[k] = h; k += 2
			if green and lush[i] == 0.0 or h <= wet + 0.25: continue # nothing grows here, whatever else is true of it
			var gx := (y[mini(i + 1, last)] - y[maxi(i - 1, 0)]) / (2.0 * st); var gz := (y[mini(i + n, last)] - y[maxi(i - n, 0)]) / (2.0 * st); var flat_ := smoothstep(1.05, 0.55, sqrt(gx * gx + gz * gz))
			if flat_ == 0.0: continue
			d[k - 1] = clampf(1.0 - path_at(Vector3((x + 0.5) * st - size * 0.5, h, (z + 0.5) * st - size * 0.5)) * 1.5, 0.0, 1.0) * flat_ * smoothstep(wet + 0.25, wet + 0.7, h) * (lush[i] if green else 1.0)
	for t: Array in full: # nothing grows through a floor
		var r: float = float(t[1]) * (0.72 if t.size() < 3 else 1.0)
		if r < 2.2 and t.size() < 3: continue
		var a: Vector3 = (Vector3(t[0].x, 0, t[0].z) + Vector3(1, 0, 1) * size * 0.5) / st
		for z in range(maxi(z0, int(a.z - r / st)), mini(z1, int(a.z + r / st) + 2)): for x in range(maxi(0, int(a.x - r / st)), mini(n, int(a.x + r / st) + 2)): d[((z - z0) * n + x) * 2 + 1] *= smoothstep(r * 0.75, r, Vector2(x + 0.5 - a.x, z + 0.5 - a.z).length() * st)
	return d

## Dense low cover around the camera (terrain only): see shaders/meadow.gdshader.
func _meadow() -> void:
	if not cfg.has("meadow"): return
	var g: Dictionary = cfg.meadow; var n := 384; var size: float = half.x * 2.0 + 5.0; var d := PackedFloat32Array(); d.resize(n * n * 2); var st := size / n; var wet: float = cfg.get("water", -99.0); var y := PackedFloat32Array(); y.resize(n * n)
	var lush := PackedFloat64Array(); y.clear()
	for r: Array in share(n, (isles.strip if isles else land.strip).bind(n, st, size)): y.append_array(r[0]); if isles: lush.append_array(r[1])
	var rows := begin(n, _meadow_rows.bind(n, st, size, wet, y, lush, _taken.duplicate())); var walls := []
	for k: String in _mats: if _mats[k] is ShaderMaterial and _mats[k].shader.resource_path.ends_with("build.gdshader"): walls.append(_mats[k])
	_later(self, func() -> Array[Node]:
		d.clear(); for r: PackedFloat32Array in rows.call(): d.append_array(r)
		var tx := ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGF, d.to_byte_array()))
		for m: ShaderMaterial in walls: m.set_shader_parameter("land", tx); m.set_shader_parameter("land_size", size); m.set_shader_parameter("soil", Color(cfg.get("dirt", "6a5238")))
		return [_meadow_show(tx, size)])

## The same on the inside of a cylinder: around it, and along it.
func _meadow_round() -> void:
	var R: float = cfg.radius; var L: float = cfg.length; var na := 512; var nz := 320; var d := PackedFloat32Array(); d.resize(na * nz * 2)
	d.clear(); for r: PackedFloat32Array in share(nz, func(z0: int, z1: int) -> PackedFloat32Array:
		var d_ := PackedFloat32Array(); d_.resize((z1 - z0) * na * 2)
		for z in range(z0, z1): for x in na: var p := _cyl((x + 0.5) * TAU / na, ((z + 0.5) / nz - 0.5) * L); var i := ((z - z0) * na + x) * 2; d_[i] = R - Vector2(p.x, p.y).length(); d_[i + 1] = clampf(1.0 - path_at(p) * 1.5, 0.0, 1.0) * smoothstep(0.5, 0.485, absf((z + 0.5) / nz - 0.5))
		return d_): d.append_array(r)
	for t: Array in _taken:
		var r: float = float(t[1]) * 0.72; if r < 2.2: continue
		var q: Vector3 = t[0]; var ax := (q.z / L + 0.5) * nz; var cx := fposmod(atan2(q.y, q.x), TAU) / TAU * na; var sx := TAU * R / na; var sz := L / nz
		for z in range(maxi(0, int(ax - r / sz)), mini(nz, int(ax + r / sz) + 2)): for x in range(int(cx - r / sx) - 1, int(cx + r / sx) + 2): d[(z * na + posmod(x, na)) * 2 + 1] *= smoothstep(r * 0.75, r, Vector2((x + 0.5 - cx) * sx, (z + 0.5 - ax) * sz).length())
	var mi := _meadow_show(ImageTexture.create_from_image(Image.create_from_data(na, nz, false, Image.FORMAT_RGF, d.to_byte_array())), L * 2.0); var c: float = cfg.meadow.get("cell", 0.40); var m: ShaderMaterial = mi.material_override; add_child(mi)
	m.set_shader_parameter("round_r", R); m.set_shader_parameter("long_", L); m.set_shader_parameter("cell", TAU * R / roundf(TAU * R / c))

func _meadow_show(tx: Texture2D, size: float) -> MultiMeshInstance3D:
	var g: Dictionary = cfg.meadow
	var side: int = 84 if Game.data.set.get("detail", 1) == 0 else int(g.get("side", 124))
	var st2 := SurfaceTool.new(); st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		for q: Vector2 in [Vector2(-0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 0)]: st2.set_uv(Vector2(q.x + 0.5, 1.0 - q.y)); st2.set_uv2(Vector2(0, q.y)); st2.set_normal(Vector3.UP); st2.add_vertex(Vector3(q.x if k == 0 else 0.0, q.y, q.x if k == 1 else 0.12))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/meadow.gdshader"); m.set_shader_parameter("tex", _tex("leaves")); m.set_shader_parameter("ground", tx); m.set_shader_parameter("half_size", size * 0.5); m.set_shader_parameter("side", side); m.set_shader_parameter("cell", float(g.get("cell", 0.40)))
	for k: String in ["tall", "dry", "bloom", "lay", "much", "desert", "sere"]: if g.has(k): m.set_shader_parameter(k, float(g[k]))
	for k: String in ["high", "straw"]: if g.has(k): m.set_shader_parameter(k, Color(g[k]))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = st2.commit(); mm.instance_count = side * side; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.custom_aabb = AABB(Vector3(-size, -60, -size), Vector3(size * 2, 160, size * 2)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return mi

## Two kinds of tree: a round broadleaf hung with creepers, and a flat-topped feathery one.
func _trees(spots: Array) -> void:
	var t: Dictionary = cfg.trees; var r := RandomNumberGenerator.new(); r.seed = 5; var bark := Parts.solid(t.bark); var piles := [[], []]
	for s: Dictionary in spots: piles[1 if s.has("bush") else rng.randi() % 2].append(_place_at(s, 0.34, 0.6) if s.has("bush") else _place_at(s, 0.75, float(t.get("big", 1.5))))
	for v in 2:
		var w := Parts.Builder.new(); var l := Parts.Builder.new(); var ends := []; var H: float = [6.2, 7.4][v]; var mid := Vector3(0.2, [5.6, 7.6][v], 0.1)
		var P := []; var R := []; for q in 7: var f := q / 6.0; P.append(Vector3(sin(f * 4.0 + v) * 0.28 * f, f * (H + 0.8) - 0.8, cos(f * 3.0) * 0.22 * f)); R.append(lerpf([0.42, 0.34][v], 0.09, pow(f, 0.7)) + (0.24 if q == 0 else 0.0))
		w.sweep(P, R, bark, Kit.BARK, Transform3D.IDENTITY, 11, 3); ends.append(P[6])
		for k in 6: var a := k * TAU / 6 + 0.3 * sin(k * 3.0); w.sweep([Vector3(cos(a) * 1.15, -0.4, sin(a) * 1.15), Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), Vector3(cos(a) * 0.14, 1.0, sin(a) * 0.14)], [0.06, 0.15, 0.15], bark, Kit.BARK, Transform3D.IDENTITY, 6, 3)
		for k in 9: # boughs, each forking once
			var a := k * 2.4 + r.randf() * 0.4; var f := 0.42 + k * 0.058; var root: Vector3 = (P[int(f * 6)] as Vector3).lerp(P[mini(6, int(f * 6) + 1)], fmod(f * 6, 1.0)); var L: float = [2.9 - k * 0.13, 2.3 + k * 0.18][v]; var up: float = [1.3, 2.3 - k * 0.12][v]; var e := root + Vector3(cos(a) * L, up, sin(a) * L)
			var bend := root + Vector3(cos(a) * L * 0.5, up * [0.28, 0.62][v], sin(a) * L * 0.5); w.sweep([root, bend, e], [0.15, 0.09, 0.03], bark, Kit.BARK, Transform3D.IDENTITY, 7, 4); ends.append(e)
			var e2 := bend + Vector3(cos(a + 0.9) * L * 0.45, up * 0.5, sin(a + 0.9) * L * 0.45); w.sweep([bend, bend.lerp(e2, 0.5) + Vector3.UP * 0.1, e2], [0.07, 0.05, 0.02], bark, Kit.BARK, Transform3D.IDENTITY, 5, 2); ends.append(e2)
		for e: Vector3 in ends:
			for k in [6, 4][v]:
				var o: Vector3 = Vector3(r.randfn(), r.randfn() * [0.55, 0.22][v], r.randfn()) * [0.62, 0.52][v]; var s: float = r.randf_range(1.15, 1.9) if v == 0 else r.randf_range(1.7, 2.6); var at := e + o; var n := ((at - mid) * Vector3(1, 1.3, 1)).normalized()
				var bs := Basis.from_euler(Vector3(r.randf_range(-1.3, 0.3), r.randf() * TAU, r.randf() * TAU)) if v == 0 else Basis.from_euler(Vector3(r.randf_range(-1.5, -0.9), r.randf() * TAU, 0))
				_cards(l, Transform3D(bs, at - bs.y * s * 0.5), s, s, clampf(0.62 + n.y * 0.25 + (at - mid).length() * 0.10, 0.3, 1.0), 0.0, 0.35, (CARD.bough if k % 4 == 2 else CARD.spray) if v == 0 else (CARD.feather if k % 2 else CARD.spray), (n + Vector3.UP * 0.35).normalized())
		if v == 0 and t.get("vines", 0.0) > 0.0:
			for k in 14: var e: Vector3 = ends[k % ends.size()]; var s := r.randf_range(1.0, 1.9); _cards(l, Transform3D(Basis(Vector3.UP, r.randf() * TAU), e * Vector3(0.85, 1, 0.85) + Vector3(0, 0.1 - s * 1.35, 0)), s * 0.8, s * 1.35, 0.75, 0.0, 0.0, CARD.vine, Vector3.UP)
			for k in 15: # creepers that lie against the trunk, and tufts where they take hold
				var y := 0.30 + k * 0.29; var a := k * 2.2; var out := Vector3(sin(a), 0, cos(a)); var f := clampf((y + 0.8) / (H + 0.8) * 6.0, 0.0, 5.99); var c := (P[int(f)] as Vector3).lerp(P[int(f) + 1], fmod(f, 1.0)); var rr := lerpf(R[int(f)], R[int(f) + 1], fmod(f, 1.0)); var n := (out + Vector3.UP * 0.4).normalized()
				if k % 2: var s := r.randf_range(0.9, 1.4); _cards(l, Transform3D(Basis(Vector3.UP, a), c + out * (rr + 0.03) - Vector3.UP * s * 0.5), 0.40, s, 0.50, 0.0, 0.0, CARD.vine, n)
				var s2 := r.randf_range(0.34, 0.60); _cards(l, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.BACK, k * 1.7), c + out * (rr + 0.05)), s2, s2, 0.42 + 0.05 * (k % 4), 0.0, 0.0, CARD.spray, n)
		_multi(w.done(), _build_mat(""), piles[v], 220.0, true); _multi(l.done(), _leaf_mat(true, t.low, t.high, 0.08, 400.0, float(t.get("dye", -1.0))), piles[v], 260.0, true)
		for x: Transform3D in piles[v]: var c := CapsuleShape3D.new(); c.radius = 0.4 * x.basis.x.length(); c.height = 5.0; _hit(c, Transform3D(x.basis.orthonormalized(), x * Vector3(0.05, 1.8, 0.1)))

func _plant(e: Array, spots: Array) -> void:
	var xs := spots.map(func(s): return _place_at(s, e[2], e[3])); var mat := _leaf_mat(not e[0] in ["broad", "rosette"], e[4], e[5], 0.16 if e[0] in ["palm", "twist"] else 0.05, 70.0, float(e[6]) if e.size() > 6 else -1.0)
	match e[0]:
		"pine":
			for v in 2:
				var ys := xs.filter(func(x: Transform3D): return int(absf(x.origin.x * 3.7) + absf(x.origin.z)) % 2 == v); var m := Wild.pine(v); _multi(m[0], _build_mat(""), ys, 240.0, true); _multi(m[1], _leaf_mat(true, e[4], e[5], 0.05, 400.0), ys, 300.0, true)
			for x: Transform3D in xs: var c := CapsuleShape3D.new(); c.radius = 0.24 * x.basis.x.length(); c.height = 4.0; _hit(c, Transform3D(x.basis.orthonormalized(), x * Vector3(0, 1.5, 0)))
		"palm", "twist":
			var m := Wild.palm(1.0, e[0] == "twist"); _multi(m[0], _build_mat(""), xs, 220.0, true); _multi(m[1], mat, xs, 260.0, true)
			for x: Transform3D in xs: var c := CapsuleShape3D.new(); c.radius = 0.32 * x.basis.x.length(); c.height = 4.0; _hit(c, Transform3D(x.basis.orthonormalized(), x * Vector3(0.08, 1.4, 0.04)))
		"shroom":
			for v in 3:
				var ys := xs.filter(func(x: Transform3D): return int(absf(x.origin.x * 3.7) + absf(x.origin.z)) % 3 == v); _multi(Wild.shroom(v), _build_mat(""), ys, 200.0, true)
				for x: Transform3D in ys:
					var k := x.basis.x.length(); var f := x.basis.orthonormalized(); var c := CapsuleShape3D.new(); c.radius = 0.40 * k; c.height = 3.4 * k; _hit(c, Transform3D(f, x * Vector3(0.12, 1.5, 0))); var cap := CylinderShape3D.new(); cap.radius = 1.45 * k; cap.height = 0.62 * k; _hit(cap, Transform3D(f, x * Vector3(0.45, 3.52, 0)))
		"broad": _multi(Wild.blades(false), mat, xs, 70.0)
		"rosette": _multi(Wild.blades(true), mat, xs, 70.0)
		"fern": _multi(Wild.fern(), mat, xs, 62.0)
		"shrub":
			# small sprays over uneven heads, darker inside and underneath, a few twigs sticking out
			for v in 2: # one broad-leaved, one with fine leaves on bare twigs
				var b := Parts.Builder.new(); var r := RandomNumberGenerator.new(); r.seed = 11 + v; var cell: int = CARD.spray
				for c: Array in [[Vector3(0, 0.24, 0), 0.46, 0.62, 12], [Vector3(0.44, 0.12, 0.16), 0.32, 0.40, 7], [Vector3(-0.28, 0.10, -0.36), 0.36, 0.46, 8]]: # three heads of different height make an uneven outline
					for k in int(c[3]):
						var yaw := k * 2.39996 + v; var el := asin(clampf(-0.10 + 1.08 * (k + 0.5) / float(c[3]), -0.2, 1.0)); var n := Vector3(sin(yaw) * cos(el), sin(el), cos(yaw) * cos(el)); var s: float = r.randf_range(0.50, 0.80) * [1.0, 0.72][v]
						var at: Vector3 = c[0] + n * Vector3(c[1], c[2], c[1]) * r.randf_range(0.72, 1.12); var bs := frame(Vector3.ZERO, n).basis * Basis(Vector3.RIGHT, PI * 0.5 + r.randf_range(-0.75, 0.75)) * Basis(Vector3.UP, r.randf_range(-0.75, 0.75)) * Basis(Vector3.BACK, r.randf() * TAU)
						_cards(b, Transform3D(bs, at - bs.y * s * 0.5), s, s, clampf(0.40 + (at.y - 0.1) * 0.62 + r.randf_range(-0.08, 0.16), 0.30, 1.0), 0.0, 0.3, cell, (n + Vector3.UP * 0.5).normalized())
				for k in 4: var yaw := k * TAU / 4 + 0.4; _cards(b, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.30 - 0.1 * (k % 2)), Vector3(sin(yaw), -0.05, cos(yaw)) * 0.14), 1.15, 1.10 + 0.22 * (k % 2), 0.55, 0.0, 0.6, CARD.thorn if v else CARD.shrub)
				_multi(b.done(), mat, xs.filter(func(x: Transform3D): return int(absf(x.origin.x * 3.7) + absf(x.origin.z)) % 2 == v), 85.0)
		"thorn": # bare branching scrub
			var b := Parts.Builder.new(); for k in 4: _cards(b, Transform3D(Basis(Vector3.UP, k * PI / 4) * Basis(Vector3.RIGHT, 0.12 * (k % 2)), Vector3(0, -0.06, 0)), 1.5, 1.05 + 0.12 * (k % 3), 0.85 + 0.05 * k, 0.0, 0.25, CARD.thorn)
			_multi(b.done(), mat, xs, 75.0)
		"flower":
			_multi(Wild.flower(), mat, xs, 50.0)

func _water(half: float) -> void:
	if cfg.has("water"):
		var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2.ONE * half * 1.86; m.mesh = q; m.position.y = cfg.water; m.material_override = Wild.water_mat(0, cfg); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)

## Northern lights: [bearing it starts at, where it ends, distance, height of the hem at either end, how tall, colour below, colour above, strength].
func _aurora() -> void:
	for i in cfg.get("aurora", []).size():
		var q: Array = cfg.aurora[i]; var b := Parts.Builder.new(); var n := 220; var P := []; var wide := absf(float(q[1]) - float(q[0]))
		for k in n + 1: var u := k / float(n); var an := deg_to_rad(lerpf(q[0], q[1], u) + wide * 0.054 * sin(u * 21.0 + i * 1.3) + wide * 0.010 * sin(u * 57.0 + i)); var r: float = float(q[2]) * (1.0 + 0.10 * sin(u * 11.0 + i * 2.0)); P.append([Vector3(sin(an) * r, lerpf(q[3], q[4], smoothstep(0.0, 1.0, u) * 0.5 + u * 0.5) + float(q[2]) * 0.042 * sin(u * 15.0 + 1.2 + i * 2.6), cos(an) * r), u, an])
		for k in n:
			for e: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]: b.v.append((P[e[0]][0] as Vector3) * (1.0 + 0.06 * e[1]) + Vector3.UP * float(q[5]) * e[1]); b.n.append(Vector3.UP); b.c.append(Color.WHITE); b.uv.append(Vector2(P[e[0]][1], e[1])); b.uv2.append(Vector2(clampf(absf(P[mini(e[0] + 1, n)][2] - P[maxi(e[0] - 1, 0)][2]) * n / (2.0 * deg_to_rad(wide)), 0.0, 1.0), 0)) # how much of it faces us
		var m := MeshInstance3D.new(); m.mesh = b.done(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 80.0
		var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/aurora.gdshader"); sm.set_shader_parameter("low", Color(q[6])); sm.set_shader_parameter("high", Color(q[7])); sm.set_shader_parameter("power", q[8]); sm.set_shader_parameter("seed", i * 3.7); m.material_override = sm; add_child(m)

## Lit mist and far lamps along the horizon: how far out, foot, height, two colours, strength.
func _haze() -> void:
	for q: Array in cfg.get("haze", []):
		var b := Parts.Builder.new(); var n := 72; var r := float(q[0]); var at := func(k: int, e: int) -> void: var a := k * TAU / n; b.v.append(Vector3(sin(a) * r, float(q[1]) + float(q[2]) * e, cos(a) * r)); b.n.append(Vector3.UP); b.c.append(Color.WHITE); b.uv.append(Vector2(a * r, e)); b.uv2.append(Vector2.ZERO)
		for k in n: for e: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]: at.call(e[0], e[1])
		var m := MeshInstance3D.new(); m.mesh = b.done(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/haze.gdshader"); sm.set_shader_parameter("col", Color(q[3])); sm.set_shader_parameter("warm", Color(q[4])); sm.set_shader_parameter("power", q[5]); m.material_override = sm; add_child(m)

const UNLIT := 1 << 11
func _backdrop() -> void:
	_aurora(); _haze()
	for e: Array in cfg.get("backs", []): # kind, bearing, distance, height, scale, roll, pitch
		var a: float = e[1]
		if e[0] == "islet" and kind in ["belt", "isles"]:
			var was := get_children() + _solid.get_children(); var late := _late.size(); Rock.shard(self, Vector3(sin(a) * e[2], e[3], cos(a) * e[2]), 7.5 * float(e[4]), e[1] * 3.0, Basis(Vector3.RIGHT, e[6]) * Basis(Vector3.BACK, e[5]))
			if kind == "isles" and Vector3(sin(a), 0, cos(a)).dot(Vector3(sun.global_basis.z.x, 0, sun.global_basis.z.z).normalized()) > 0.5: # it hangs in front of the sun, and shadows don't reach that far: the light would come out on this side in patches
				sun.light_cull_mask &= ~UNLIT; for m: Node in get_children() + _solid.get_children(): if m is GeometryInstance3D and not m in was: m.layers = UNLIT
				for l: Array in _late.slice(late): var make: Callable = l[2]; l[2] = func() -> Array[Node]: return _unlit(make.call())
			continue
		if kind == "terrain" and e[0] == "rockarch": Rock.arch(self, ["natural", sin(a) * e[2], cos(a) * e[2], rad_to_deg(a), float(e[4]) * 1.1, float(e[3]) * 0.25 - 4.0], false); continue
		if kind == "terrain" and e[0] == "spire":
			for k in 3: Rock.stack(self, Vector3(sin(a + k * 0.09) * (float(e[2]) + k * 14.0), -6.0, cos(a + k * 0.09) * (float(e[2]) + k * 14.0)), [15.5, 9.0, 6.5][k] * float(e[4]) + 6.0, [2.5, 1.7, 2.6][k] * float(e[4]), a + k)
			continue
		var d := _design(e[0], 0, ""); var at := Vector3(sin(a) * e[2], e[3], cos(a) * e[2])
		_show_design(d, Transform3D((Basis(Vector3.UP, a + PI + float(e[7] if e.size() > 7 else 0.0)) * Basis(Vector3.RIGHT, e[6]) * Basis(Vector3.BACK, e[5])).scaled_local(Vector3.ONE * float(e[4])), at), "", true)

func _unlit(l: Array[Node]) -> Array[Node]:
	for m: GeometryInstance3D in l: m.layers = UNLIT
	return l

func _motes() -> void: # pollen, snow, embers: whatever is in the air
	if not cfg.has("motes"): return
	var m: Dictionary = cfg.motes; motes = CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * float(m.size); motes.mesh = q
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(m.col) * float(m.get("glow", 1.0)); sm.albedo_color.a = m.get("a", 0.7)
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.5, 0.0); gt.width = 16; gt.height = 16; gt.gradient = Gradient.new(); gt.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]; sm.albedo_texture = gt
	motes.material_override = sm; motes.amount = m.n; motes.lifetime = 6.0; motes.preprocess = 6.0; motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; motes.emission_box_extents = Vector3(17, 9, 17); motes.local_coords = false
	motes.direction = Vector3(1, 0, 0.3); motes.spread = 40; motes.initial_velocity_min = m.drift * 0.4; motes.initial_velocity_max = m.drift; motes.gravity = Vector3(0, -float(m.fall) * 0.2, 0); motes.scale_amount_min = 0.4; motes.scale_amount_max = 1.4
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(motes)

var _axis: Array[OmniLight3D] = [] # the lamps along the middle of the Spindle; only the nearest casts shadows, the next one takes over gently
func _process(_dt: float) -> void:
	if motes: var c := get_viewport().get_camera_3d(); if c: motes.global_position = c.global_position
	if _axis.size() > 1:
		var c := get_viewport().get_camera_3d(); var gap := absf(_axis[1].position.z - _axis[0].position.z) * 0.5
		if c: for l in _axis: var near := smoothstep(gap + 3.0, gap - 3.0, absf(c.global_position.z - l.position.z)); l.shadow_enabled = near > 0.0; l.shadow_opacity = near

# ---------------------------------------------------------------- belt

func _surf(i: int, dir: Vector3) -> Vector3:
	if _ball.size(): # the same from tables, see height
		var R := _ball_r[i]; var even := 1.0; var c := _ball[i]
		for k in range(_even[i], _even[i + 1]): even = minf(even, smoothstep(3.0, 9.0, dir.angle_to(_evens[k]) * R))
		return c + dir * (R + noise.get_noise_3dv(dir * R * 2.6 + c) * R * _amp * 2.4 * even)
	var b: Dictionary = bodies[i]; var r: float = b.r
	var flat := 1.0
	for q: Vector3 in b.flats: flat = minf(flat, smoothstep(3.0, 9.0, dir.angle_to(q) * r))
	return b.c + dir * (r + noise.get_noise_3dv(dir * r * 2.6 + b.c) * r * cfg.amp * 2.4 * flat)

## The throw from a pad to `land` on body j: just enough to get over the middle at a good pace, so there is time to turn round.
const OVER := 7.5 # m/s in the middle
func _lob(from: Vector3, land: Vector3, j: int) -> Vector3:
	var way := (land - from).normalized(); var p := from; var up_hill := 0.0; var aim := land
	for i in 400:
		var a := -gravity_at(p).dot(way); if a <= 0.0: break
		up_hill += a * 0.1; p += way * 0.1
	var v := sqrt(2.0 * up_hill + OVER * OVER)
	for i in 8: # where it comes down is not quite where it was aimed at
		p = from; var u := (aim - from).normalized() * v
		for k in 400:
			u += gravity_at(p) / 60.0; p += u / 60.0; if p.distance_to(bodies[j].c) < float(bodies[j].r) + 0.95: break
		if p.distance_to(land) < 0.6: break
		aim += (land - p) * 0.7
	return (aim - from).normalized() * v

func _make_belt() -> void:
	var sizes: Array = cfg.sizes
	bodies.append({c = Vector3.ZERO, r = float(sizes[0]), flats = []})
	for i in range(1, sizes.size()):
		for attempt in 400:
			var pb: Dictionary = bodies[rng.randi_range(maxi(0, bodies.size() - 5), bodies.size() - 1)]
			var d := Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()).normalized()
			var c: Vector3 = pb.c + d * (pb.r + sizes[i] + rng.randf_range(13, 20))
			if bodies.all(func(o): return c.distance_to(o.c) > o.r + sizes[i] + 12.0):
				bodies.append({c = c, r = float(sizes[i]), flats = []}); break
	var mid := Vector3.ZERO
	for b in bodies: mid += b.c / bodies.size()
	for b in bodies: b.c -= mid; limit = maxf(limit, b.c.length() + b.r + 120.0)
	var n := bodies.size()
	for i in n: links.append({})
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = bodies[i]; var b: Dictionary = bodies[j]
			var gap: float = a.c.distance_to(b.c) - a.r - b.r
			if gap > 27.0: continue
			var dir: Vector3 = (b.c - a.c).normalized()
			# Pads sit to one side of the line between the bodies, and throw you to the other side of
			# the neighbour's own pad, so landing never fires you straight back.
			var ax := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
			for e: Array in [[i, j, dir, a, b], [j, i, -dir, b, a]]:
				var up_: Vector3 = e[2].rotated(ax, 5.0 / e[3].r); var p: Vector3 = e[3].c + up_ * (e[3].r + 0.1)
				var land: Vector3 = e[4].c + (-e[2]).rotated(ax, -5.0 / e[4].r) * e[4].r
				e[3].flats.append(up_); links[e[0]][e[1]] = p; _pad(p, up_, _lob(p + up_ * 1.25, land, e[1]))
	_take_bodies()
	for i in n: # hop table by breadth-first search
		var from := []; from.resize(n); from.fill(-1); from[i] = i
		var q := [i]
		while q.size():
			var x: int = q.pop_front()
			for y: int in links[x]: if from[y] < 0: from[y] = x; q.append(y)
		var row := []
		for j in n:
			var x := j
			while x != i and from[x] >= 0 and from[x] != i: x = from[x]
			row.append(-1 if j == i or from[j] < 0 else x)
		hop.append(row)
	var scatter := []
	for i in n:
		var b: Dictionary = bodies[i]; var r: float = b.r
		_sphere(i, clampi(int(r * 1.05), 14, 44))
		var kinds := ["cover", "alley", "cover", "tower", "bunker", "arch", "fins", "cover"] if r > 17.0 else ["cover", "fins", "cover"]
		if cfg.has("kinds"): kinds = cfg.kinds if r > 17.0 else cfg.get("kinds_small", kinds)
		if r >= 24.0: _place_on(i, "podium", 8.0)
		for k in int(r * r / 58.0) + 1: _place_on(i, kinds[k % kinds.size()], ROOM.get(kinds[k % kinds.size()], 7.5))
		for k in int(r * r / 45.0) + 3:
			var d := _rand_dir(); var p := _surf(i, d)
			if _free(p, 2.0): spawns.append({pos = p + d * 0.4, up = d}); if k % 3 == 0: item_spots.append({pos = p + d * 0.3, up = d})
		for k in int(r * 2.2):
			var d := _rand_dir(); var p := _surf(i, d)
			if _free(p, 0.5): scatter.append({pos = p, up = d})
	Footing.start(self); _scatter(scatter); _flora(func():
		var i := rng.randi() % n; if rng.randf() > pow(float(bodies[i].r) / float(bodies[0].r), 2.0): return {}
		var d := _rand_dir(); return {pos = _surf(i, d), up = d})
	if cfg.has("turf"): _turf()

## Short grass all over the planetoids, evenly strewn. Drawn in patches, so only what is near costs anything.
func _turf() -> void:
	var g: Dictionary = cfg.turf; var per: float = float(g.per) * (0.55 if Game.data.set.get("detail", 1) == 0 else 1.0); var r := RandomNumberGenerator.new(); r.seed = 9
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/turf.gdshader"); mat.set_shader_parameter("tex", _tex("leaves"))
	for k: String in ["tall", "dry", "bloom", "sere", "reach"]: if g.has(k): mat.set_shader_parameter(k, float(g[k]))
	for k: String in ["high", "straw"]: if g.has(k): mat.set_shader_parameter(k, Color(g[k]))
	var tuft := _tuft(); var cell := 11.0; var rows := begin(1, _turf_at.bind(r, per, cell, _taken.duplicate()))
	_later(self, func() -> Array[Node]:
		var out: Array[Node] = []
		for e: Array in rows.call()[0]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = tuft; mm.instance_count = e[1].size() / 12; mm.buffer = e[1]
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.position = e[0]; mi.visibility_range_end = float(g.get("reach", 46.0)) + cell; mi.visibility_range_end_margin = 2.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; out.append(mi)
		return out)

## Where it stands: [middle of a patch, its tufts] each. One throw of the dice hangs on the one before, so a single core does it all.
func _turf_at(_from: int, _to: int, r: RandomNumberGenerator, per: float, cell: float, full: Array) -> Array:
	var out := []
	for i in bodies.size():
		var c: Vector3 = bodies[i].c; var R: float = bodies[i].r; var n := int(12.566 * R * R * per); var near := full.filter(func(t): return float(t[1]) > 2.0 and (t[0] as Vector3).distance_to(c) < R * 1.4); var cells := {}; var loose := 0.8 / (R * sqrt(per))
		for k in n:
			var y := 1.0 - 2.0 * (k + 0.5) / n; var q := sqrt(1.0 - y * y); var th := k * 2.39996323; var d := (Vector3(cos(th) * q, y, sin(th) * q) + Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5) * loose).normalized(); var p := _surf(i, d); var grow := 1.0 - path_at(p) * 1.5
			if grow < 0.3 or noise.get_noise_3dv(p * 1.7) + r.randf() * 0.5 < 0.02: continue
			var ok := true
			for t: Array in near: if p.distance_squared_to(t[0]) < float(t[1]) * float(t[1]) * 0.42: ok = false; break
			if not ok: continue
			var w := Vector3i(((p - c) / cell).floor()); if not cells.has(w): cells[w] = [c + (Vector3(w) + Vector3.ONE * 0.5) * cell, PackedFloat32Array()]
			var f := frame(p - (cells[w][0] as Vector3), d, r.randf() * TAU); var x := f.basis.x; var u := f.basis.y; var z := f.basis.z; cells[w][1].append_array(PackedFloat32Array([x.x, u.x, z.x, f.origin.x, x.y, u.y, z.y, f.origin.y, x.z, u.z, z.z, f.origin.z]))
		out.append_array(cells.values())
	return out

func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		for q: Vector2 in [Vector2(-0.5, 1), Vector2(0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 0), Vector2(-0.5, 0)]: st.set_uv(Vector2(q.x + 0.5, 1.0 - q.y)); st.set_uv2(Vector2(0, q.y)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(q.x if k == 0 else 0.0, q.y, q.x if k == 1 else 0.12))
	return st.commit()

## pick returns a random point on the ground, or nothing.
var _pick: Callable
func _flora(pick: Callable) -> void:
	_pick = pick; var bed := {} # square metres with running water over them
	for t: Array in _wet:
		var p: Vector3 = t[0]; var r: float = t[1]
		for x in range(floori(p.x - r), ceili(p.x + r)): for z in range(floori(p.z - r), ceili(p.z + r)): if Vector2(x + 0.5 - p.x, z + 0.5 - p.z).length() < r: bed[Vector2i(x, z)] = true
	var dry := func(s: Dictionary) -> bool: return not bed.has(Vector2i(floori(s.pos.x), floori(s.pos.z))) and pads.all(func(q): return q.pos.distance_to(s.pos) > 2.7)
	if cfg.has("trees"):
		var l := []
		for k in int(cfg.trees.n) * 6:
			if l.size() >= int(cfg.trees.n): break
			var s: Dictionary = pick.call()
			if s.size() and cfg.trees.has("groves") and noise.get_noise_3dv((s.pos as Vector3) * 1.1) < float(cfg.trees.groves): continue # woods and clearings
			if s.size() and _free(s.pos, 3.4) and spawns.all(func(q): return q.pos.distance_to(s.pos) > 2.5): l.append(s); _taken.append([s.pos, 1.0])
		for q in perches: l.append({pos = q, up = Vector3.UP, bush = true})
		_trees(l)
	for e: Array in cfg.get("plants", []): # [kind, how many, smallest, largest, low colour, high colour]
		var l := []
		for k in int(e[1]) * 5:
			if l.size() >= int(e[1]): break
			var s: Dictionary = pick.call()
			if s.is_empty(): continue
			if e[0] in ["palm", "twist", "shroom", "pine"]:
				if not _free(s.pos, 2.6 if e[0] == "shroom" else 1.8) or not spawns.all(func(q): return q.pos.distance_to(s.pos) > 2.5): continue
				_taken.append([s.pos, 0.6])
			l.append(s)
		_plant(e, l.filter(dry))
	if cfg.has("grass"):
		var l := []
		for k in int(cfg.grass.n):
			var s: Dictionary = pick.call()
			if s.size(): l.append(s)
		_grass(l.filter(dry))

func _rand_dir() -> Vector3: return Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()

func _place_on(i: int, what: String, r: float) -> void:
	for t in 24:
		var d := _rand_dir(); var p := _surf(i, d)
		if _free(p, r):
			_taken.append([p, r]); _structure(what, frame(p, d, rng.randf() * TAU)); return

func _sphere(i: int, n: int) -> void:
	var st := _fresh()
	for ax: Basis in [Basis(), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2)]:
		var g := PackedVector3Array()
		for r: PackedVector3Array in share(n + 3, func(from: int, to: int) -> PackedVector3Array:
			var o := PackedVector3Array()
			for y in range(from - 1, to - 1):
				for x in range(-1, n + 2):
					o.append(_surf(i, (ax * Vector3(tan((x * 2.0 / n - 1.0) * PI / 4), tan((y * 2.0 / n - 1.0) * PI / 4), 1.0)).normalized()))
			return o, 6): g.append_array(r)
		_sheet(st, g, n, n, true, _shade)
	_land(st, false, bodies[i].c)

# ---------------------------------------------------------------- terrain

func height(x: float, z: float) -> float:
	if _wide == 0: return land.at(x, z) if land else (isles.at(x, z) if isles else 0.0)
	var n := _wide - 3; var fx := clampf((x + _reach) / _step, -1.0, n + 0.999); var fz := clampf((z + _reach) / _step, -1.0, n + 0.999); var ix := floori(fx); var iz := floori(fz); fx -= ix; fz -= iz # see Land.at
	var i := (iz + 1) * _wide + ix + 1; var A := _high[i].y; var B := _high[i + 1].y; var D := _high[i + _wide].y; var C := _high[i + _wide + 1].y
	if (ix + iz) & 1: return A + fx * (B - A) + fz * (C - B) if fx >= fz else A + fx * (C - D) + fz * (D - A)
	return A + fx * (B - A) + fz * (D - A) if fx + fz <= 1.0 else C + (1.0 - fx) * (D - C) + (1.0 - fz) * (B - C)

## The landscape's own tables, kept here as well. Everything that is asked of a RefCounted object, of a dictionary or of a small array made on the spot
## counts references in memory that all cores share, and then four of them are slower than one. A node, and packed arrays of its own, are free of that.
var _high := PackedVector3Array(); var _track := PackedFloat32Array(); var _tone := PackedColorArray(); var _wide := 0; var _step := 1.0; var _reach := 0.0
var _ball := PackedVector3Array(); var _ball_r := PackedFloat64Array(); var _even := PackedInt32Array(); var _evens := PackedVector3Array(); var _amp := 0.0 # the same for the bodies of a belt
func _take_bodies() -> void:
	_amp = cfg.amp; _even.append(0)
	for b: Dictionary in bodies: _ball_r.append(b.r); _evens.append_array(PackedVector3Array(b.flats)); _even.append(_evens.size())
	for b: Dictionary in bodies: _ball.append(b.c)
func _take_land() -> void: _high = land.g; _wide = land.W; _step = land.step; _reach = land.half; if land.p.size(): _track = land.track

func _make_terrain() -> void:
	var size: float = cfg.size; var half := size * 0.5; var m: float = cfg.mesa
	limit = half + 30.0; self.half = Vector2.ONE * (half - 2.5); roof = 46.0 + float(cfg.mesa) + 24.0
	land = Land.new(self); _take_land(); land.show(); _tone = land.tone
	var pt := func(r: float) -> Vector3:
		var x := rng.randf_range(-half * r, half * r); var z := rng.randf_range(-half * r, half * r)
		return Vector3(x, height(x, z), z)
	var wet_y: float = cfg.get("water", -99.0)
	var level := func(p: Vector3, r: float) -> bool:
		if p.y < wet_y + 0.15: return false
		for k in 6: if absf(height(p.x + cos(k * TAU / 6) * r, p.z + sin(k * TAU / 6) * r) - p.y) > 1.6: return false
		return true
	if land.p.size():
		var big := []; for q: Array in land.p.get("arches", []): big.append(Rock.arch_job(self, q))
		var tall := land.p.get("stacks", []).map(func(q: Array) -> Array: return [Vector3(q[0], height(q[0], q[1]) - 2.5, q[1]), q[2], q[3], float(q[0]) * 0.137, q[4]]) as Array; var far := tall.map(func(q: Array) -> Callable: return Rock.stack_job(self, q[0], q[1], q[2], q[3], q[4]))
		for k in big.size(): Rock.arch(self, land.p.arches[k], true, big[k])
		for q: Array in land.p.get("tables", []): Rock.table(self, q)
		for k in tall.size(): var q: Array = tall[k]; Rock.stack(self, q[0], q[1], q[2], q[3], q[4], far[k])
		Built.lay_out(self); Rock.water(self)
		var firm := _solid; _solid = StaticBody3D.new(); _solid.collision_layer = 1; _solid.collision_mask = 0; _solid.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # a body of their own, put together before the world sees it: many times quicker
		Rock.terrace(self); Rock.strew(self, float(cfg.get("rocks", 1.0))); var heap := _solid; _solid = firm; _heaps.append(heap); _later(self, func() -> Array[Node]: return [heap])
	var made := 0
	for t in 900: # launchers that throw you up to the high ground
		if made >= int(land.p.get("pads", 12)): break
		var p: Vector3 = pt.call(0.75)
		if p.y > m * 0.5 or not _free(p, 10.0) or not level.call(p, 3.0): continue
		var away := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 34.0
		var q := Vector3(p.x + away.x, height(p.x + away.x, p.z + away.z), p.z + away.z)
		if q.y < m * 0.8 or maxf(absf(q.x), absf(q.z)) > half * 0.8 or not level.call(q, 3.0): continue
		_throw(p, q); made += 1
	var kinds: Array = cfg.get("kinds", ["podium", "tower", "alley", "viaduct", "cover", "arch", "bunker", "cover", "fins", "cover"])
	for k in int(land.p.get("fill", 78)):
		var what: String = kinds[k % kinds.size()]
		if what == "podium" and k >= 40: what = "tower"
		var r: float = ROOM.get(what, 8.0)
		for t in 60:
			var p: Vector3 = pt.call(0.82)
			if _free(p, r) and level.call(p, r * 0.75):
				_taken.append([p, r]); _structure(what, frame(p, Vector3.UP, rng.randf() * TAU)); break
	for t in 400:
		if spawns.size() >= 60: break
		var p: Vector3 = pt.call(0.8)
		if _free(p, 2.0) and level.call(p, 1.5):
			spawns.append({pos = p + Vector3.UP * 0.4, up = Vector3.UP}); if t % 3 == 0: item_spots.append({pos = p + Vector3.UP * 0.3, up = Vector3.UP})
	Footing.start(self); _water(half); _taken.append_array(_wet); var sc := [] # nothing grows in the bed of a stream or a fall
	for k in 420:
		var p: Vector3 = pt.call(0.9)
		if _free(p, 0.5): sc.append({pos = p, up = Vector3.UP})
	_scatter(sc)
	_flora(func():
		var x := rng.randf_range(-half * 0.92, half * 0.92); var z := rng.randf_range(-half * 0.92, half * 0.92)
		if maxf(absf(height(x + 1.0, z) - height(x - 1.0, z)), absf(height(x, z + 1.0) - height(x, z - 1.0))) > 1.3: return {}
		var y := height(x, z); return {} if y < wet_y + 0.05 or (cfg.has("lava") and y < float(cfg.lava) + 0.5) else {pos = Vector3(x, y, z), up = Vector3.UP})
	_meadow()
	grid = AStar3D.new(); grid_n = int(size * 0.88 / grid_step)
	var at := PackedVector3Array(); var cost := PackedFloat32Array()
	for r: Array in share(grid_n, _grid_points, 4):
		at.append_array(r[0]); cost.append_array(r[1])
	for t: Array in _taken: # whoever walks there has to go round something
		var c: Vector3 = t[0]; var r: float = t[1]; var x0 := c.x / grid_step + grid_n * 0.5; var z0 := c.z / grid_step + grid_n * 0.5; var w := r / grid_step
		for z in range(maxi(0, floori(z0 - w)), mini(grid_n, ceili(z0 + w) + 1)):
			for x in range(maxi(0, floori(x0 - w)), mini(grid_n, ceili(x0 + w) + 1)): var i := z * grid_n + x; if cost[i] == 1.0 and at[i].distance_to(c) < r: cost[i] = 4.0
	for i in at.size(): grid.add_point(i, at[i], cost[i])
	for r: PackedInt32Array in share(grid_n, _grid_ways.bind(at), 4): for k in range(0, r.size(), 2): grid.connect_points(r[k], r[k + 1], false)
	for p: Dictionary in pads: _link(p) # let paths use launchers
	_join_up(level)

## Some rows of the path grid: [where, how unwelcome the ground itself is].
func _grid_points(from: int, to: int) -> Array:
	var at := PackedVector3Array(); var cost := PackedFloat32Array(); var lava: bool = cfg.has("lava")
	for z in range(from, to):
		for x in grid_n:
			var wx := (x - grid_n * 0.5) * grid_step; var wz := (z - grid_n * 0.5) * grid_step
			var p := Vector3(wx, height(wx, wz), wz); at.append(p); cost.append(45.0 if lava and hot(p) else 1.0)
	return [at, cost]

## Which neighbours can be walked to from there: from, to, from, to.
func _grid_ways(from: int, to: int, at: PackedVector3Array) -> PackedInt32Array:
	var out := PackedInt32Array(); var ways := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]
	for z in range(from, to):
		for x in grid_n:
			for o: Vector2i in ways:
				var q := Vector2i(x, z) + o
				if q.x < 0 or q.y < 0 or q.x >= grid_n or q.y >= grid_n: continue
				var i := z * grid_n + x; var j := q.y * grid_n + q.x
				if _walkable(at[i], at[j]): out.append(i); out.append(j)
	return out

## Launch pad at a that lands exactly on b, clearing whatever is in between.
func _throw(a: Vector3, b: Vector3) -> void:
	var top := maxf(a.y, b.y)
	for k in range(1, 12): var c := a.lerp(b, k / 12.0); top = maxf(top, height(c.x, c.z))
	var from := a + Vector3.UP * 0.4; top += 5.0
	var vy := sqrt(2.0 * grav * (top - from.y)); var t := vy / grav + sqrt(2.0 * (top - b.y) / grav); var flat := b - from; flat.y = 0.0
	_pad(a + Vector3.UP * 0.1, Vector3.UP, flat / t + Vector3.UP * vy, b)

func _link(p: Dictionary) -> Array: # [from, to], or nothing if it is the same point
	var i := grid.get_closest_point(p.pos); var j := grid.get_closest_point(p.land); if i == j: return []
	grid.connect_points(i, j, false); return [i, j]

func _flood(root: int, reverse: Array) -> Dictionary:
	var seen := {root: true}; var q := [root]
	while q.size():
		var i: int = q.pop_back()
		for j: int in (reverse[i] if reverse.size() else grid.get_point_connections(i)):
			if not seen.has(j): seen[j] = true; q.append(j)
	return seen

## Every place robots can end up must be reachable, and must have a way out. Adds launch pads where walking won't do.
func _join_up(level: Callable) -> void:
	var root := -1; var most := 0
	for l: Array in share(8, func(from: int, to: int) -> Array: return range(from, to).map(func(k: int) -> Array: var c := grid.get_closest_point(spawns[k * spawns.size() / 8].pos); return [c, _flood(c, []).size()]), 1):
		for e: Array in l: if e[1] > most: most = e[1]; root = e[0]
	var rev := []; for i in grid.get_point_count(): rev.append([])
	for i in grid.get_point_count(): for j in grid.get_point_connections(i): rev[j].append(i)
	for attempt in 40:
		var both := share(2, func(from: int, _to: int) -> Dictionary: return _flood(root, rev if from else []), 1); var into: Dictionary = both[0]; var out: Dictionary = both[1]; var fixed := false
		for s: Dictionary in spawns + item_spots + heavy_spots:
			var c := grid.get_closest_point(s.pos); var cut: bool = not into.has(c)
			if not cut and out.has(c): continue
			# cut off: throw from the main area to here. No way out: throw from here to the main area.
			var region := _flood(c, []) if cut else _flood(c, []); var best := []; var bd := 1e9
			var starts: Dictionary = into if cut else region; var ends: Array = [c] if cut else out.keys()
			for i: int in starts:
				var a := grid.get_point_position(i)
				if absf(a.x) > cfg.size * 0.42 or absf(a.z) > cfg.size * 0.42 or not _free(a, 5.0 if attempt < 16 else 2.5) or (attempt < 16 and not level.call(a, 2.5)): continue
				for j: int in ends:
					var d := a.distance_to(grid.get_point_position(j))
					if d > 16.0 and d < bd: bd = d; best = [i, j]
			if best.is_empty(): continue
			_throw(grid.get_point_position(best[0]), grid.get_point_position(best[1])); var way := _link(pads[-1]); fixed = true
			if way.size() and not rev[way[1]].has(way[0]): rev[way[1]].append(way[0]); rev[way[1]].sort()
			break
		if not fixed: # nothing left to join: don't use the spots that are still cut off
			var joined := func(s): var c := grid.get_closest_point(s.pos); return into.has(c) and out.has(c)
			spawns = spawns.filter(joined); item_spots = item_spots.filter(joined); heavy_spots = heavy_spots.filter(joined); return

## Dropping down is always fine; climbing needs every short step of the way to be walkable.
func _walkable(a: Vector3, b: Vector3) -> bool:
	var n := int(ceilf(Vector2(b.x - a.x, b.z - a.z).length() / 1.5)); var run := Vector2(b.x - a.x, b.z - a.z).length() / n; var last := a.y
	for i in range(1, n + 1):
		var p := a.lerp(b, i / float(n)); var h := height(p.x, p.z)
		if h - last > run * 0.85: return false
		last = h
	return true

# ---------------------------------------------------------------- isles

func _make_isles() -> void:
	limit = 150.0; half = Vector2.ONE * float(cfg.size) * 0.5; roof = 58.0; bottom = -26.0; deadly = true
	isles = Isles.new(self); isles.build()
	for t in 900:
		if spawns.size() >= 56: break
		var s := isles.any(rng, 2.8, true)
		if s.size() and _free(s.pos, 1.9) and isles._even(s.pos, 1.3) and spawns.all(func(q: Dictionary) -> bool: return (q.pos as Vector3).distance_to(s.pos) > 2.6): spawns.append({pos = s.pos + Vector3.UP * 0.4, up = Vector3.UP})
	for k in isles.L.size(): # something worth the trip on every one of them
		var c: Vector3 = isles.L[k].c
		for t in 40:
			var w := isles.spot(k, rng.randf() * TAU, rng.randf_range(0.0, 0.55)); if not _free(w, 1.2): continue
			item_spots.append({pos = w + Vector3.UP * 0.3, up = Vector3.UP}); _taken.append([w, 1.4]); break
	var sc := []; for k in 260: var s := isles.any(rng, 0.7, true); if s.size() and _free(s.pos, 0.5): sc.append(s)
	Footing.start(self); _scatter(sc); _flora(func() -> Dictionary: return isles.any(rng, 1.0)); _meadow(); isles.roads(); isles.dress()

# ---------------------------------------------------------------- cylinder

func _cyl(a: float, z: float) -> Vector3:
	var r: float = cfg.radius
	r -= maxf(0.0, noise.get_noise_3d(cos(a) * r * 1.6, sin(a) * r * 1.6, z * 1.6)) * 5.0
	return Vector3(cos(a) * r, sin(a) * r, z)

## The end of the drum: rings of hull plates in several makes, girders, rows of lit ports and a round hub.
func _bulkhead(R: float, z0: float, in_: float) -> void:
	var b := Parts.Builder.new(); var up := Vector3(0, 300, 0); var P := func(r: float, a: float, d: float) -> Vector3: return Vector3(cos(a) * r, sin(a) * r, z0 + in_ * d) + up # kept high in its own space, where the dirt near a floor does not reach
	var greys := [Parts.solid("8f9896"), Parts.solid("7c8684"), Parts.solid("a3a89f"), Parts.solid("66706f"), Parts.solid("86776a")]; var h := RandomNumberGenerator.new(); h.seed = 77 + int(in_)
	var rings := []; var r0 := 8.0
	while r0 < R + 1.0: rings.append(r0); r0 += 4.6 + 1.8 * fmod(rings.size() * 0.62, 1.0)
	rings.append(R + 2.0)
	for j in rings.size() - 1:
		var a0: float = rings[j]; var a1: float = rings[j + 1]; var n := maxi(8, int(TAU * a0 / 7.0) / 8 * 8); var ports := j % 3 == 1
		for q in n:
			var g := 0.05 / a0; var x0 := q * TAU / n + g; var x1 := (q + 1) * TAU / n - g; var d := 0.10 + 0.34 * h.randf(); var col: Color = greys[h.randi() % (5 if h.randf() < 0.3 else 3)]; var m: Vector2 = [Kit.PLATED, Kit.STEEL, Kit.PLATED, Kit.PLATED][h.randi() % 4]
			var o := [P.call(a0 + 0.05, x0, 0.0), P.call(a0 + 0.05, x1, 0.0), P.call(a1 - 0.05, x1, 0.0), P.call(a1 - 0.05, x0, 0.0)]; var bev := 0.10; var bx := bev / a0
			var i_ := [P.call(a0 + 0.05 + bev, x0 + bx, d), P.call(a0 + 0.05 + bev, x1 - bx, d), P.call(a1 - 0.05 - bev, x1 - bx, d), P.call(a1 - 0.05 - bev, x0 + bx, d)]; var mid: Vector3 = (o[0] + o[2]) * 0.5 - Vector3(0, 0, in_ * 3.0)
			b.tri(i_[0], i_[1], i_[2], mid, Transform3D.IDENTITY, col, m); b.tri(i_[0], i_[2], i_[3], mid, Transform3D.IDENTITY, col, m)
			for e in 4: var w := (e + 1) % 4; b.tri(o[e], o[w], i_[w], mid, Transform3D.IDENTITY, col, m); b.tri(o[e], i_[w], i_[e], mid, Transform3D.IDENTITY, col, m)
			if ports: for e in 2: var ax := lerpf(x0, x1, 0.32 + 0.36 * e); var rr := lerpf(a0, a1, 0.5); var c: Vector3 = P.call(rr, ax, d + 0.02); var X := Vector3(-sin(ax), cos(ax), 0) * 0.42; var Y := Vector3(cos(ax), sin(ax), 0) * 0.85; var lit := h.randf() < 0.62; var cc: Color = Parts.glow("ffdcae", 0.5) if lit else Parts.solid("12181c"); b.tri(c - X - Y, c + X - Y, c + X + Y, mid, Transform3D.IDENTITY, cc, Kit.LIT if lit else Kit.CLEAN); b.tri(c - X - Y, c + X + Y, c - X + Y, mid, Transform3D.IDENTITY, cc, Kit.LIT if lit else Kit.CLEAN)
		if j % 2 == 0:
			var ring := []
			for q in 73: ring.append(P.call(a0, q * TAU / 72, 0.42))
			b.sweep(ring, 0.34, Parts.solid("4c5556"), Kit.STEEL, Transform3D.IDENTITY, 6, 1)
	for q in 16: var a := (q + 0.5) * TAU / 16; b.sweep([P.call(8.0, a, 0.5), P.call(R * 0.5, a, 0.62), P.call(R + 1.0, a, 0.5)], 0.42, Parts.solid("5a6463"), Kit.STEEL, Transform3D.IDENTITY, 4, 1)
	b.lathe([[0.0, 8.4], [1.2, 8.2], [1.5, 7.6], [1.5, 6.4], [0.9, 6.1], [0.9, 2.6], [2.4, 2.2], [2.6, 0.05]], 48, Parts.solid("99a19c"), Kit.PLATED, Transform3D(Basis(Vector3.RIGHT, PI / 2 * in_), Vector3(0, 300, z0)))
	var mi := MeshInstance3D.new(); mi.mesh = b.done(); mi.material_override = _build_mat(""); mi.position = -up; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _make_cyl() -> void:
	var R: float = cfg.radius; var L: float = cfg.length; limit = L
	var na := 160; var nz := 100; var g := PackedVector3Array(); var st := _fresh()
	for z in range(-1, nz + 2):
		for k in range(-1, na + 2): g.append(_cyl(k * TAU / na, (z * 1.0 / nz - 0.5) * L))
	_sheet(st, g, na, nz, false, _shade); _land(st, true)
	for s in [-1, 1]:
		var f := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, s * (L / 2 + 0.5)))
		_box(f, Vector3.ZERO, Vector3(R * 2.2, 2, R * 2.2), 1)
		for k in 8: _box(f * Transform3D(Basis(Vector3.UP, k * TAU / 8), Vector3.ZERO), Vector3(R * 0.55, -s * 1.1, 0), Vector3(R * 0.7, 0.3, 0.5), 2, Vector3.ZERO, false)
		_bulkhead(R, s * (L / 2 - 0.5), -s)
	var rod := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.7; cm.bottom_radius = 0.7; cm.height = L
	rod.mesh = cm; rod.rotation.x = PI / 2; rod.material_override = Fx.mat(0); rod.set_instance_shader_parameter("tint", Color(cfg.sun)); rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rod)
	for k in 5:
		var l := OmniLight3D.new(); l.position.z = (k - 2) * L / 5; l.omni_range = 71; l.omni_attenuation = 0.42; l.light_energy = 4.4 * float(cfg.sun_e); l.light_color = Color(cfg.sun); l.light_specular = 0.3; l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; l.shadow_bias = 0.10; l.shadow_normal_bias = 2.0; l.shadow_blur = 1.0
		add_child(l); _axis.append(l)
	for k in 14:
		var a := k * 2.4 + 0.3; var z := (k / 13.0 - 0.5) * L * 0.85; var p := _cyl(a, z); var up := -Vector3(cos(a), sin(a), 0)
		_pad(p + up * 0.1, up, up * sqrt(2.0 * grav * (R - 6.0)) * 1.06)
	var place := func(what: String, r: float) -> void:
		for t in 40:
			var a := rng.randf() * TAU; var z := rng.randf_range(-0.46, 0.46) * L; var p := _cyl(a, z)
			if _free(p, r):
				_taken.append([p, r]); _structure(what, frame(p, -Vector3(cos(a), sin(a), 0), rng.randf() * TAU)); return
	var kinds: Array = cfg.get("kinds", ["tower", "alley", "cover", "bunker", "arch", "cover", "fins", "alley", "cover", "podium"])
	for k in 76:
		var what: String = kinds[k % kinds.size()]
		if what == "podium" and k > 45: what = "bunker"
		place.call(what, ROOM.get(what, 7.5))
	var sc := []
	for k in 700:
		var a := rng.randf() * TAU; var z := rng.randf_range(-0.47, 0.47) * L; var p := _cyl(a, z); var up := -Vector3(cos(a), sin(a), 0)
		if not _free(p, 2.0): continue
		if k < 60:
			spawns.append({pos = p + up * 0.4, up = up}); if k % 3 == 0: item_spots.append({pos = p + up * 0.3, up = up})
		elif k > 160: sc.append({pos = p, up = up})
	Footing.start(self); _scatter(sc)
	_flora(func():
		var a := rng.randf() * TAU; var z := rng.randf_range(-0.48, 0.48) * L; return {pos = _cyl(a, z), up = -Vector3(cos(a), sin(a), 0)})
	if cfg.has("meadow"): _meadow_round()

# ---------------------------------------------------------------- halls

const CELL := 6.0
const TALL := {"a": 4.8, "b": 9.0, "c": 4.8, "d": 10.8, "o": 10.8}

func _cell(x: int, y: int) -> String:
	var L: Array = cfg.layout; return L[y][x] if y >= 0 and y < L.size() and x >= 0 and x < L[y].length() else "#"

## The laboratories' plants have had the place to themselves: along the foot of the walls, and palms where the roof is high.
func _overgrow(open: Array, at: Callable) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77; var got := {fern = [], broad = [], rosette = [], shrub = [], palm = []}
	for c: Vector2i in open:
		var k := _cell(c.x, c.y); if not k in "ab": continue
		var p: Vector3 = at.call(c.x, c.y); var walls := []
		for o: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]: if _cell(c.x + o.x, c.y + o.y) == "#": walls.append(Vector3(o.x, 0, o.y))
		for w: Vector3 in walls:
			var side := Vector3.UP.cross(w); var mid := r.randf_range(-1.8, 1.8)
			for q in r.randi_range(1, 6): # they grow in company, not in rows
				var s := {pos = p + w * r.randf_range(1.9, 2.55) + side * clampf(mid + r.randfn() * 0.7, -2.6, 2.6), up = Vector3.UP}; if _free(s.pos, -0.2): got[["fern", "fern", "broad", "shrub", "rosette", "fern"][r.randi() % 6]].append(s)
		if k == "b" and walls.size() == 2 and walls[0].dot(walls[1]) == 0.0 and r.randf() < 0.6: var s := {pos = p + (walls[0] + walls[1]) * 1.5, up = Vector3.UP}; if _free(s.pos, 1.0): got.palm.append(s); _taken.append([s.pos, 0.8])
	for e: Array in [["fern", 1, 0.8, 1.7, "1d3014", "dce2c0"], ["broad", 1, 0.45, 0.95, "16280f", "6c7c40"], ["rosette", 1, 0.5, 1.0, "1c3018", "7c8c58"], ["shrub", 1, 0.45, 0.95, "1d3014", "d8dcb8"], ["palm", 1, 0.75, 1.15, "24401a", "eaf4cc"]]:
		if got[e[0]].size(): _plant(e, got[e[0]])

func _make_halls() -> void:
	var L: Array = cfg.layout; var W: int = L[0].length(); var H: int = L.size(); limit = maxf(W, H) * CELL; half = Vector2(W, H) * CELL * 0.5; roof = 10.3 # below the top of the walls, so the open yard isn't a way out
	var at := func(x: float, y: float) -> Vector3: return Vector3((x - W * 0.5 + 0.5) * CELL, 0, (y - H * 0.5 + 0.5) * CELL)
	var occ_v := PackedVector3Array(); var occ_i := PackedInt32Array(); var open := []; var g := {}
	for y in H: for x in W: if _cell(x, y) != "#": open.append(Vector2i(x, y))
	for c: Vector2i in open:
		var k := _cell(c.x, c.y); var th := "lab" if k in "ab" else "soot"; var p: Vector3 = at.call(c.x, c.y); var h: float = TALL[k]
		_structure("lid_floor", Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI / 2), p), th, 3)
		if k != "o":
			_structure("lid_roof", Transform3D(Basis(Vector3.UP, PI / 2 if _cell(c.x - 1, c.y) == "#" else 0.0), p + Vector3.UP * h), th, 3)
			if h < 6.0 and (c.x + c.y) % 2 == 0: _lamp(p + Vector3.UP * (h - 0.9), Color(_theme(th).lamp), 0.9 if th == "lab" else 1.5, 8.5)
			elif h > 6.0 and c.x % 2 == 0 and c.y % 2 == 0: _lamp(p + Vector3.UP * (h - 2.2), Color(_theme(th).lamp), 1.8 if th == "lab" else 3.2, 13.5)
		for o: Array in [[Vector2i(0, 1), PI], [Vector2i(0, -1), 0.0], [Vector2i(1, 0), -PI / 2], [Vector2i(-1, 0), PI / 2]]:
			var q := _cell(c.x + o[0].x, c.y + o[0].y); var f := Transform3D(Basis(Vector3.UP, o[1]), p + Vector3(o[0].x, 0, o[0].y) * CELL * 0.5)
			if q == "#":
				_structure("wall_%d" % int(h * 10), f, th, 4); var i0 := occ_v.size()
				for v: Vector3 in [Vector3(-CELL / 2 + 0.4, 0, -0.6), Vector3(CELL / 2 - 0.4, 0, -0.6), Vector3(CELL / 2 - 0.4, h - 0.4, -0.6), Vector3(-CELL / 2 + 0.4, h - 0.4, -0.6)]: occ_v.append(f * v)
				occ_i.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
			elif TALL[q] < h: _structure("wall_top_%d" % int((h - TALL[q]) * 10), Transform3D(f.basis, f.origin + Vector3.UP * TALL[q]), th, 2)
	var oc := ArrayOccluder3D.new(); oc.set_arrays(occ_v, occ_i); var oi := OccluderInstance3D.new(); oi.occluder = oc; add_child(oi); get_viewport().use_occlusion_culling = true
	for e: Array in cfg.furnish: var p: Vector3 = at.call(e[1], e[2]); _taken.append([p, 3.4 if e[0] in ["podium", "catwalk", "bunker"] else 1.7]); _structure(e[0], Transform3D(Basis(Vector3.UP, e[3]), p), "lab" if _cell(roundi(e[1]), roundi(e[2])) in "ab" else "soot")
	_overgrow(open, at)
	for c: Vector2i in open:
		var k := _cell(c.x, c.y); var p: Vector3 = at.call(c.x, c.y) + Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6)); var r := rng.randf()
		if r < 0.16 and _free(p, 2.2): var side := _cell(c.x + 1, c.y) == "#"; p = at.call(c.x, c.y) + Vector3(1.9 if side else -1.9, 0, 0); _taken.append([p, 1.6]); _structure("crates", Transform3D(Basis(Vector3.UP, r * 30.0), p), "lab" if k in "ab" else "soot")
		elif r < 0.62 and _free(p, 1.2): spawns.append({pos = p + Vector3.UP * 0.3, up = Vector3.UP}); if spawns.size() % 2: item_spots.append({pos = p + Vector3.UP * 0.2, up = Vector3.UP})
	grid = AStar3D.new(); var id := 0
	for c: Vector2i in open: # four path points to a cell
		for q in 4:
			var u := Vector2i(c.x * 2 + q % 2, c.y * 2 + q / 2); var p: Vector3 = at.call(c.x + (q % 2 - 0.5) * 0.5, c.y + (q / 2 - 0.5) * 0.5); g[u] = id; grid.add_point(id, p, 1.0 if _free(p, 0.6) else 12.0); id += 1
	for u: Vector2i in g:
		for o: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			if g.has(u + o) and (o.x == 0 or o.y == 0 or (g.has(u + Vector2i(o.x, 0)) and g.has(u + Vector2i(0, o.y)))): grid.connect_points(g[u], g[u + o])
