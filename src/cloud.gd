class_name Cloud extends Node3D
## Smoke, dust, fire, sparks, tracer rounds, spent cases and the marks that hits leave. Everything here is written once, when it is made;
## the shaders work out where it has got to, so a thousand sparks in the air cost the processor nothing.

enum {SMOKE, FAN, FIRE, EMBER}               # kinds of puff
enum {STONE, METAL, EARTH, SCORCH}           # kinds of mark
var now := 0.0
var _sets := {}                              # name: [MultiMesh, material, next, how many]

func _init() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var line := QuadMesh.new(); line.size = Vector2(1, 1); line.center_offset = Vector3(0, 0.5, 0)
	var case_ := CylinderMesh.new(); case_.top_radius = 0.40; case_.bottom_radius = 0.5; case_.height = 1.0; case_.radial_segments = 7; case_.rings = 0
	var flat_ := QuadMesh.new(); flat_.size = Vector2(1, 1)
	_add("mark", flat_, "mark", 140, 0); _add("brass", case_, "brass", 72, 0); _add("puff", q, "puff", 288, 2); _add("spark", line, "spark", 640, 3)
	var m: ShaderMaterial = _sets.puff[1]; m.set_shader_parameter("smoke_t", load("res://tex/smoke.res")); m.set_shader_parameter("blast_t", load("res://tex/blast.res"))

func _add(id: String, mesh: Mesh, shader: String, n: int, order: int) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n
	for i in n: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0))); mm.set_instance_color(i, Color(0, 0, 0, 0)); mm.set_instance_custom_data(i, Color(-99.0, 0.01, 0, 0))
	var k := ShaderMaterial.new(); k.shader = load("res://shaders/%s.gdshader" % shader); k.render_priority = order
	var node := MultiMeshInstance3D.new(); node.multimesh = mm; node.material_override = k; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0); node.ignore_occlusion_culling = true; add_child(node)
	_sets[id] = [mm, k, 0, n]

## The light smoke stands in: the way to the sun, its colour, and the colour of the shade.
func daylight(to_sun: Vector3, sun: Color, shade: Color, haze := Color(0, 0, 0, 0)) -> void:
	(_sets.puff[1] as ShaderMaterial).set_shader_parameter("haze", Vector4(haze.r, haze.g, haze.b, haze.a))
	var m: ShaderMaterial = _sets.puff[1]; m.set_shader_parameter("sun_dir", to_sun.normalized()); m.set_shader_parameter("sun_col", Vector3(sun.r, sun.g, sun.b)); m.set_shader_parameter("amb", Vector3(shade.r, shade.g, shade.b))

func _process(dt: float) -> void:
	now += dt
	for k: String in _sets: (_sets[k][1] as ShaderMaterial).set_shader_parameter("now", now)

func _put(id: String, x: Vector3, y: Vector3, z: Vector3, p: Vector3, c: Color, own: Color) -> void:
	if not (p.is_finite() and x.is_finite() and z.is_finite()): return
	var e: Array = _sets[id]; var i: int = e[2]; e[2] = (i + 1) % int(e[3]); var mm: MultiMesh = e[0]
	mm.set_instance_transform(i, Transform3D(Basis(x, y, z), p)); mm.set_instance_color(i, c.srgb_to_linear()); mm.set_instance_custom_data(i, own)

## One puff. a and b: how wide it is at first and in the end. wait: seconds before it shows.
func puff(p: Vector3, v: Vector3, a: float, b: float, life: float, c: Color, kind := SMOKE, pull := Vector3.ZERO, drag := 2.0, wait := 0.0) -> void:
	_put("puff", v, Vector3(a, b, drag), pull, p, c, Color(now + wait, life, float(kind), randf() * 0.999))

## One spark. g: gravity where it flies, h: how far it can fall before it hits the ground.
func spark(p: Vector3, v: Vector3, life: float, c: Color, w := 0.006, g := Vector3.ZERO, h := 90.0, drag := 1.5, shutter := 0.022, wait := 0.0) -> void:
	_put("spark", v, Vector3(w, shutter, drag), g, p, c, Color(now + wait, life, h, randf()))

func brass(p: Vector3, v: Vector3, g: Vector3, h: float, long_: float, thick: float, c: Color) -> void:
	_put("brass", v, Vector3(long_, thick, randf_range(22.0, 46.0)), g, p, c, Color(now, 5.0, maxf(h, 0.05), randf()))

## size: how wide the mark is. n: straight out of the surface.
func mark(p: Vector3, n: Vector3, size: float, kind: int, life := 30.0) -> void:
	if n.length_squared() < 0.5: return
	n = n.normalized(); var y := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT; var x := y.cross(n).normalized().rotated(n, randf() * TAU)
	_put("mark", x * size, n.cross(x) * size, n * size, p + n * (0.006 + randf() * 0.004), Color.WHITE, Color(now, life, float(kind), randf()))

## A handful of sparks thrown out along d. wide: 0 a jet, 1 all round.
func shower(p: Vector3, d: Vector3, n: int, fast: float, wide: float, life: float, c: Color, g := Vector3.ZERO, h := 90.0, w := 0.006) -> void:
	for i in n:
		var u := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(); var k := randf(); var v := (d * (1.0 - wide) + u * wide).normalized() * fast * lerpf(0.15, 1.0, k * k)
		spark(p + u * 0.02, v, life * randf_range(0.35, 1.0), c, w * randf_range(0.6, 1.4), g, h, randf_range(1.2, 3.2), randf_range(0.014, 0.030))
