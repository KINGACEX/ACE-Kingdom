extends CharacterBody3D
class_name RushHoverPod

@export var maximum_speed: float = 28.0
@export var reverse_speed: float = 10.0
@export var thrust_strength: float = 20.0
@export var rolling_drag: float = 3.8
@export var brake_strength: float = 28.0
@export var steering_rate: float = 2.5
@export var hover_height: float = 0.9
@export var hover_strength: float = 18.0
@export var hover_damping: float = 6.0

var player_id: int = 1
var current_speed: float = 0.0
var touch_input: Vector2 = Vector2.ZERO
var brake_requested: bool = false
var server_move_input: Vector2 = Vector2.ZERO
var server_brake_requested: bool = false
var state_sync_timer: float = 0.0
var _hover_phase: float = 0.0
var _visual_rest_positions: Dictionary = {}

func _ready() -> void:
	for node_path in ["Body", "Canopy", "HoverPodFrontLeft", "HoverPodFrontRight", "HoverPodRearLeft", "HoverPodRearRight", "EnergySkid"]:
		var visual_node := get_node_or_null(node_path) as Node3D
		if visual_node != null:
			_visual_rest_positions[node_path] = visual_node.position

	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.06, 0.68, 0.9)
	body_material.metallic = 0.32
	body_material.roughness = 0.28
	$Body.material_override = body_material

	var canopy_material := StandardMaterial3D.new()
	canopy_material.albedo_color = Color(0.025, 0.08, 0.15)
	canopy_material.metallic = 0.35
	canopy_material.roughness = 0.18
	$Canopy.material_override = canopy_material

	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(0.05, 0.82, 1.0)
	glow_material.emission_enabled = true
	glow_material.emission = Color(0.02, 0.52, 0.9)
	for pod_name in ["HoverPodFrontLeft", "HoverPodFrontRight", "HoverPodRearLeft", "HoverPodRearRight", "EnergySkid"]:
		(get_node(pod_name) as MeshInstance3D).material_override = glow_material

func _process(delta: float) -> void:
	_hover_phase += delta * (4.0 + absf(current_speed) * 0.12)
	var bob := sin(_hover_phase) * 0.045
	for node_path in _visual_rest_positions.keys():
		var visual_node := get_node_or_null(str(node_path)) as Node3D
		if visual_node == null:
			continue
		var rest_position: Vector3 = _visual_rest_positions[node_path]
		var bob_scale := 0.65 if str(node_path) == "EnergySkid" else 1.0
		visual_node.position.y = rest_position.y + bob * bob_scale

	var body := get_node_or_null("Body") as Node3D
	if body != null:
		var steering_amount := server_move_input.x * clampf(absf(current_speed) / maximum_speed, 0.0, 1.0)
		body.rotation.z = move_toward(body.rotation.z, -steering_amount * 0.075, delta * 2.8)

func setup_vehicle(id: int) -> void:
	player_id = id
	var camera := get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera != null:
		var local_peer_id := 1
		if multiplayer != null:
			local_peer_id = multiplayer.get_unique_id()
		camera.current = player_id == local_peer_id

func set_touch_input(value: Vector2) -> void:
	touch_input = value.limit_length(1.0)

func request_brake() -> void:
	brake_requested = true

func _physics_process(delta: float) -> void:
	var networked := not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	var is_local_vehicle := player_id == multiplayer.get_unique_id()

	if networked and not multiplayer.is_server():
		if is_local_vehicle:
			server_move_input = _read_input()
			server_brake_requested = _read_brake_input()
			rpc_id(1, "submit_vehicle_input", server_move_input, server_brake_requested)
			_simulate_hover_motion(delta, server_move_input, server_brake_requested)
		return

	if networked:
		if player_id == 1:
			server_move_input = _read_input()
			server_brake_requested = _read_brake_input()
	else:
		server_move_input = _read_input()
		server_brake_requested = _read_brake_input()

	_simulate_hover_motion(delta, server_move_input, server_brake_requested)

	if networked and multiplayer.is_server():
		state_sync_timer += delta
		if state_sync_timer >= 0.05:
			state_sync_timer = 0.0
			rpc("receive_vehicle_state", global_position, rotation.y, velocity, current_speed)

func _simulate_hover_motion(delta: float, input_vector: Vector2, wants_brake: bool) -> void:
	var throttle := -input_vector.y
	var steering := input_vector.x

	if throttle > 0.0:
		current_speed = move_toward(current_speed, maximum_speed, thrust_strength * delta)
	elif throttle < 0.0:
		current_speed = move_toward(current_speed, -reverse_speed, thrust_strength * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, rolling_drag * delta)

	if wants_brake:
		current_speed = move_toward(current_speed, 0.0, brake_strength * delta)

	var steering_factor := clampf(absf(current_speed) / maximum_speed, 0.2, 1.0)
	if absf(current_speed) > 0.2:
		rotation.y -= steering * steering_rate * steering_factor * delta * signf(current_speed)

	var forward := -global_transform.basis.z
	velocity.x = move_toward(velocity.x, forward.x * current_speed, thrust_strength * delta)
	velocity.z = move_toward(velocity.z, forward.z * current_speed, thrust_strength * delta)
	var hover_error := hover_height - global_position.y
	velocity.y = clampf(hover_error * hover_strength - velocity.y * hover_damping, -5.0, 5.0)
	move_and_slide()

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

func _read_brake_input() -> bool:
	var wants_brake := brake_requested or Input.is_key_pressed(KEY_SPACE)
	brake_requested = false
	return wants_brake

@rpc("any_peer", "unreliable_ordered")
func submit_vehicle_input(move_input: Vector2, wants_brake: bool) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != player_id:
		return
	server_move_input = move_input.limit_length(1.0)
	server_brake_requested = wants_brake

@rpc("authority", "unreliable_ordered")
func receive_vehicle_state(server_position: Vector3, server_rotation_y: float, server_velocity: Vector3, server_speed: float) -> void:
	if multiplayer.is_server():
		return
	if player_id == multiplayer.get_unique_id():
		var correction := server_position - global_position
		if correction.length() > 2.5:
			global_position = server_position
		else:
			global_position = global_position.lerp(server_position, 0.22)
		rotation.y = lerp_angle(rotation.y, server_rotation_y, 0.22)
	else:
		global_position = global_position.lerp(server_position, 0.65)
		rotation.y = lerp_angle(rotation.y, server_rotation_y, 0.65)
	velocity = server_velocity
	current_speed = server_speed
