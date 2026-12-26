extends Node3D
## Bullet holes and sparks. Everything is made once and reused, so shooting never allocates anything.

@export var holes := 32
@export var bursts := 8
@export var hole_albedo: Texture2D
@export var hole_normal: Texture2D
@export var spark_scene: GPUParticles3D   ## The one in the scene is the pattern the others are copied from.
var _holes: Array[Decal] = []
var _sparks: Array[GPUParticles3D] = []
var _h := 0
var _s := 0

func _ready() -> void:
	for i in holes:
		var d := Decal.new()
		d.size = Vector3(0.16, 0.12, 0.16)
		d.texture_albedo = hole_albedo
		d.texture_normal = hole_normal
		d.distance_fade_enabled = true
		d.distance_fade_begin = 18.0
		d.distance_fade_length = 6.0
		d.cull_mask = 1          # layer 1 is the level: robots, players and the gun are on layer 2
		d.visible = false
		add_child(d)
		_holes.append(d)
	_sparks.append(spark_scene)
	for i in bursts - 1:
		var p := spark_scene.duplicate() as GPUParticles3D
		add_child(p)
		_sparks.append(p)

func hit(at: Vector3, normal: Vector3) -> void:
	if not at.is_finite() or normal.length_squared() < 0.5:
		return
	# A decal projects along its own -Y, so its Y axis has to be the surface normal.
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var facing := Basis(side, normal, side.cross(normal)).orthonormalized()
	var d := _holes[_h]
	_h = (_h + 1) % _holes.size()
	d.global_transform = Transform3D(facing * Basis(Vector3.UP, randf() * TAU), at)
	d.visible = true
	var p := _sparks[_s]
	_s = (_s + 1) % _sparks.size()
	p.global_transform = Transform3D(facing, at + normal * 0.02)
	p.restart()
