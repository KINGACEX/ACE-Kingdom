extends CharacterBody3D
class_name RushPlayer

@export var walk_speed: float = 7.0
@export var sprint_speed: float = 10.5
@export var acceleration: float = 32.0
@export var jump_velocity: float = 8.0

var touch_move: Vector2 = Vector2.ZERO
var jump_requested: bool = false

func set_touch_move(value: Vector2) -> void:
	touch_move = value.limit_length(1.0)

func request_jump() -> void:
	jump_requested = true

func _physics_process(delta: float) -> void:
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0

	var input_vector := (keyboard + touch_move).limit_length(1.0)
	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var current_speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	var target_velocity := direction * current_speed

	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if is_on_floor() and (Input.is_key_pressed(KEY_SPACE) or jump_requested):
		velocity.y = jump_velocity
	jump_requested = false

	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta

	move_and_slide()
