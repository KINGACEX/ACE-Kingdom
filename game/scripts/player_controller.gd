extends CharacterBody3D
class_name RushPlayer

@export var walk_speed: float = 7.0
@export var sprint_speed: float = 10.5
@export var acceleration: float = 32.0
@export var jump_velocity: float = 8.0

var player_id: int = 1
var team_id: int = 0
var touch_move: Vector2 = Vector2.ZERO
var jump_requested: bool = false
var server_move_input: Vector2 = Vector2.ZERO
var server_jump_requested: bool = false
var server_sprint: bool = false
var state_sync_timer: float = 0.0

func setup_player(id: int) -> void:
	player_id = id
	team_id = 0 if id % 2 == 1 else 1
	var camera := get_node_or_null("CameraPivot/Camera3D") as Camera3D
	if camera != null:
		var local_peer_id := 1
		if multiplayer != null:
			local_peer_id = multiplayer.get_unique_id()
		camera.current = player_id == local_peer_id
	apply_appearance()

func apply_appearance() -> void:
	var torso := get_node_or_null("Visual/Torso") as MeshInstance3D
	if torso == null:
		return
	var suit_color: Color
	if NetSession.is_online():
		suit_color = Color(0.08, 0.42, 0.98) if team_id == 0 else Color(0.96, 0.24, 0.16)
	else:
		var cosmetic_id := str(ProfileManager.profile.get("equipped_cosmetic", "rush_blue"))
		suit_color = ProfileManager.get_cosmetic_color(cosmetic_id)

	var suit_material := StandardMaterial3D.new()
	suit_material.albedo_color = suit_color
	suit_material.metallic = 0.12
	suit_material.roughness = 0.5
	torso.material_override = suit_material

	var accent := get_node_or_null("Visual/ChestAccent") as MeshInstance3D
	if accent != null:
		var accent_material := StandardMaterial3D.new()
		accent_material.albedo_color = suit_color.lightened(0.28)
		accent_material.emission_enabled = true
		accent_material.emission = suit_color * 0.22
		accent.material_override = accent_material

	var head := get_node_or_null("Visual/Head") as MeshInstance3D
	if head != null:
		var head_material := StandardMaterial3D.new()
		head_material.albedo_color = Color(0.12, 0.18, 0.27)
		head_material.metallic = 0.2
		head_material.roughness = 0.42
		head.material_override = head_material

	var visor := get_node_or_null("Visual/Visor") as MeshInstance3D
	if visor != null:
		var visor_material := StandardMaterial3D.new()
		visor_material.albedo_color = Color(0.08, 0.86, 1.0)
		visor_material.emission_enabled = true
		visor_material.emission = Color(0.04, 0.55, 0.8)
		visor_material.metallic = 0.45
		visor.material_override = visor_material

	var limb_material := StandardMaterial3D.new()
	limb_material.albedo_color = Color(0.035, 0.065, 0.11)
	limb_material.roughness = 0.72
	for limb_path in ["Visual/LeftArm", "Visual/RightArm", "Visual/LeftLeg", "Visual/RightLeg"]:
		var limb := get_node_or_null(limb_path) as MeshInstance3D
		if limb != null:
			limb.material_override = limb_material

func set_touch_move(value: Vector2) -> void:
	touch_move = value.limit_length(1.0)

func request_jump() -> void:
	jump_requested = true

func _physics_process(delta: float) -> void:
	var networked := not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	var is_local_player := player_id == multiplayer.get_unique_id()

	if networked and not multiplayer.is_server():
		if is_local_player:
			server_move_input = _read_move_input()
			server_jump_requested = _read_jump_input()
			server_sprint = Input.is_key_pressed(KEY_SHIFT)
			rpc_id(1, "submit_input", server_move_input, server_jump_requested, server_sprint)
			_simulate_authoritative_movement(delta)
		return

	if networked:
		if player_id == 1:
			server_move_input = _read_move_input()
			server_jump_requested = _read_jump_input()
			server_sprint = Input.is_key_pressed(KEY_SHIFT)
	else:
		server_move_input = _read_move_input()
		server_jump_requested = _read_jump_input()
		server_sprint = Input.is_key_pressed(KEY_SHIFT)

	_simulate_authoritative_movement(delta)

	if networked and multiplayer.is_server():
		state_sync_timer += delta
		if state_sync_timer >= 0.05:
			state_sync_timer = 0.0
			rpc("receive_state", global_position, velocity)

func _read_move_input() -> Vector2:
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0
	return (keyboard + touch_move).limit_length(1.0)

func _read_jump_input() -> bool:
	var wants_jump := Input.is_key_pressed(KEY_SPACE) or jump_requested
	jump_requested = false
	return wants_jump

func _simulate_authoritative_movement(delta: float) -> void:
	var local_direction := Vector3(server_move_input.x, 0.0, server_move_input.y)
	var direction := (global_transform.basis * local_direction).normalized()
	var current_speed := sprint_speed if server_sprint else walk_speed
	var target_velocity := direction * current_speed

	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if is_on_floor() and server_jump_requested:
		velocity.y = jump_velocity
	server_jump_requested = false

	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting("physics/3d/default_gravity")) * delta

	move_and_slide()

@rpc("any_peer", "unreliable_ordered")
func submit_input(move_input: Vector2, wants_jump: bool, wants_sprint: bool) -> void:
	if not multiplayer.is_server():
		return
	if multiplayer.get_remote_sender_id() != player_id:
		return
	server_move_input = move_input.limit_length(1.0)
	server_jump_requested = wants_jump
	server_sprint = wants_sprint

@rpc("authority", "unreliable_ordered")
func receive_state(server_position: Vector3, server_velocity: Vector3) -> void:
	if multiplayer.is_server():
		return
	if player_id == multiplayer.get_unique_id():
		var correction := server_position - global_position
		if correction.length() > 2.0:
			global_position = server_position
		else:
			global_position = global_position.lerp(server_position, 0.22)
	else:
		global_position = global_position.lerp(server_position, 0.65)
	velocity = server_velocity
