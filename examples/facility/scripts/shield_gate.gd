extends StaticBody3D
## Tells its shader where and how long ago it was hit.

@onready var skin: MeshInstance3D = $Skin
var _age := 9.0

func struck(at: Vector3) -> void:
	_age = 0.0
	skin.set_instance_shader_parameter("hit_at", skin.to_local(at))

func _process(delta: float) -> void:
	_age += delta
	skin.set_instance_shader_parameter("hit_age", minf(_age, 9.0))
