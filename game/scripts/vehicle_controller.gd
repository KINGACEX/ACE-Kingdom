extends CharacterBody3D
class_name RushVehicle

@export var maximum_speed: float = 24.0
@export var reverse_speed: float = 8.0
@export var acceleration: float = 15.0
@export var rolling_drag: float = 5.0
@export var brake_strength: float = 26.0
@export var steering_rate: float = 2.1

var current_speed: float = 0.0
var touch_input: Vector2 = Vector2.ZERO
var brake_requested: bool = false

func set_touch_input(value: Vector2) -> void:
	touch_input = value.limit_length(1.0)

func request_brake() -> void:
	brake_requested = true

func _physics_process(delta: float) -> void:
	var input_vector := _read_input()
	var throttle := -input_vector.y
	var steering := input_vector.x

	if throttle > 0.0:
		current_speed = move_toward(current_speed, maximum_speed, acceleration * delta)
	elif throttle < 0.0:
		current_speed = move_toward(current_speed, -reverse_speed, acceleration * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, rolling_drag * delta)

	if brake_requested or Input.is_key_pressed(KEY_SPACE):
		current_speed = move_toward(current_speed, 0.0, brake_strength * delta)
	brake_requested = false

	var steering_factor := clampf(absf(current_speed) / maximum_speed, 0.18, 1.0)
	if absf(current_speed) > 0.25:
		rotation.y -= steering * steering_rate * steering_factor * delta * signf(current_speed)

	var forward := -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta
	else:
		velocity.y = 0.0

	move_and_slide()
	if is_on_wall():
		current_speed *= 0.72

func _read_input() -> Vector2:
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0
	return (keyboard + touch_input).limit_length(1.0)
