extends Light3D
## A lamp that is about to give up. Works on SpotLight3D and OmniLight3D.

@export var steady := 0.75          ## Share of the time it behaves.
@export var tube: MeshInstance3D    ## Glowing part that should flicker along.
@export var hum: AudioStreamPlayer3D
var _full := 1.0
var _left := 0.0
var _level := 1.0

func _ready() -> void:
	_full = light_energy
	_left = randf() * 2.0

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		var good := randf() < steady
		_level = 1.0 if good else randf_range(0.0, 0.5)
		_left = randf_range(0.6, 4.0) if good else randf_range(0.03, 0.14)
	light_energy = lerpf(light_energy, _full * _level, minf(1.0, delta * 40.0))
	if tube:
		tube.set_instance_shader_parameter("level", _level)
	if hum:
		hum.volume_db = linear_to_db(0.2 + 0.8 * _level)
