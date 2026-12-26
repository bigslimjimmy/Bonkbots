extends CharacterBody3D
## First-person controller for a gamepad or mouse and keyboard, with a gun that has weight.

@export_group("Moving")
@export var walk := 4.6
@export var run := 7.4
@export var accel := 42.0
@export var brake := 52.0
@export var air_accel := 12.0
@export var jump_height := 1.1
@export_group("Looking")
@export var mouse_speed := 0.0018
@export var stick_speed := 3.4        ## Radians a second with the stick pushed all the way.
@export var stick_curve := 2.2        ## Above 1: finer control near the middle.
@export_group("Gun")
@export var rounds_per_minute := 620.0
@export var recoil_up := 0.011
@export var sway := 0.035
@export var hip := Vector3(0.125, -0.135, -0.25)
@export var aimed := Vector3(0.0, -0.080, -0.30)

@onready var head: Node3D = $Head
@onready var cam: Camera3D = $Head/Camera3D
@onready var gun: Node3D = $Head/Camera3D/Gun
@onready var muzzle: OmniLight3D = $Head/Camera3D/Gun/Muzzle
@onready var flash: MeshInstance3D = $Head/Camera3D/Gun/Muzzle/Flash
@onready var aim: RayCast3D = $Head/Camera3D/Aim
@export var impacts: Node3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _cool := 0.0
var _ads := 0.0
var _kick := 0.0          # gun pushed back, springs forward
var _climb := 0.0         # recoil the view still has to give back
var _lag := Vector2.ZERO  # how far the gun trails behind the view
var _lag_v := Vector2.ZERO
var _turned := Vector2.ZERO
var _bob := 0.0
var _dip := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	aim.add_exception(self)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * mouse_speed * lerpf(1.0, 0.6, _ads))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _look(by: Vector2) -> void:
	rotate_y(-by.x)
	head.rotation.x = clampf(head.rotation.x - by.y, -1.5, 1.5)
	_turned += by

func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := (basis * Vector3(stick.x, 0, stick.y)).limit_length(1.0)
	var top := run if Input.is_action_pressed("sprint") and stick.y < -0.5 and _ads < 0.5 else walk
	top *= lerpf(1.0, 0.6, _ads)
	var flat := Vector3(velocity.x, 0, velocity.z)
	var rate := accel if wish.length() > 0.1 else brake
	flat = flat.move_toward(wish * top, (rate if is_on_floor() else air_accel) * delta)
	var falling := velocity.y
	if is_on_floor():
		falling = -0.5
		if Input.is_action_just_pressed("jump"):
			falling = sqrt(2.0 * _gravity * jump_height)
	else:
		falling -= _gravity * delta
	var was_down := velocity.y
	var was_floor := is_on_floor()
	velocity = Vector3(flat.x, falling, flat.z)
	move_and_slide()
	if is_on_floor() and not was_floor:
		_dip = clampf(-was_down * 0.02, 0.0, 0.25)
	_cool -= delta
	if Input.is_action_pressed("fire") and _cool <= 0.0:
		_shoot()

func _shoot() -> void:
	_cool = 60.0 / rounds_per_minute
	_kick = 1.0
	var up := recoil_up * lerpf(1.0, 0.6, _ads)
	head.rotation.x = clampf(head.rotation.x + up, -1.5, 1.5)
	_climb += up * 0.6
	rotate_y(randf_range(-0.4, 0.4) * up)
	muzzle.light_energy = 5.0
	flash.visible = true
	flash.rotation.z = randf() * TAU
	aim.force_raycast_update()           # up to date this very tick
	if aim.is_colliding():
		var what := aim.get_collider()
		if what and what.has_method("struck"):
			what.struck(aim.get_collision_point())
		elif impacts:
			impacts.hit(aim.get_collision_point(), aim.get_collision_normal())

func _process(delta: float) -> void:
	# Right stick: round dead zone, then a curve, then speed.
	var s := Input.get_vector("look_left", "look_right", "look_up", "look_down", 0.12)
	if s.length() > 0.0:
		_look(s.normalized() * pow(s.length(), stick_curve) * stick_speed * delta * lerpf(1.0, 0.55, _ads))
	_ads = move_toward(_ads, 1.0 if Input.is_action_pressed("aim") else 0.0, delta * 6.5)
	cam.fov = lerpf(75.0, 55.0, smoothstep(0.0, 1.0, _ads))

	# The view comes back down after a burst.
	var back := _climb * minf(1.0, delta * 7.0)
	_climb -= back
	head.rotation.x -= back

	# The gun trails behind turns on a damped spring: heavy, but never where the shot goes.
	var pull := (-_turned / maxf(delta, 0.001)) * sway * 0.02
	_turned = Vector2.ZERO
	pull = pull.limit_length(0.06) * lerpf(1.0, 0.35, _ads)
	_lag_v += ((pull - _lag) * 190.0 - _lag_v * 19.0) * delta
	_lag += _lag_v * delta

	var speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		_bob += speed * delta * 1.55
	var steps := clampf(speed / run, 0.0, 1.0) * (1.0 - _ads * 0.85)
	_kick = lerpf(_kick, 0.0, minf(1.0, delta * 16.0))
	_dip = lerpf(_dip, 0.0, minf(1.0, delta * 9.0))
	var at := hip.lerp(aimed, smoothstep(0.0, 1.0, _ads))
	at += Vector3(sin(_bob) * 0.014, -absf(cos(_bob)) * 0.012, 0.0) * steps
	at += Vector3(_lag.x, -_lag.y, _kick * 0.05)
	at.y -= _dip * 0.3
	gun.position = at
	gun.rotation = Vector3(_kick * 0.035 - _lag.y * 1.5, _lag.x * 1.8, _lag.x * 1.2)
	cam.position.y = -_dip - absf(sin(_bob * 0.5)) * 0.02 * steps

	muzzle.light_energy = move_toward(muzzle.light_energy, 0.0, delta * 90.0)
	if muzzle.light_energy < 2.5:
		flash.visible = false
