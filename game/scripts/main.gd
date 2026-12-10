extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

var player: RushPlayer
var players_container: Node3D
var player_spawner: MultiplayerSpawner
var address_input: LineEdit
var name_input: LineEdit
var profile_label: Label
var checkpoint_index: int = 0
var elapsed: float = 0.0
var activity_active: bool = false
var checkpoint_total: int = 5

var hud_label: Label
var timer_label: Label
var progress_label: Label
var touch_hint: Label
var touch_vector: Vector2 = Vector2.ZERO

func _ready() -> void:
	_build_environment()
	_build_arena()
	_setup_multiplayer()
	_build_hud()
	ProfileManager.profile_changed.connect(_refresh_profile)
	_refresh_profile()

func _process(delta: float) -> void:
	if activity_active:
		elapsed += delta
		timer_label.text = "TIME  " + _format_time(elapsed)

func _setup_multiplayer() -> void:
	players_container = Node3D.new()
	players_container.name = "Players"
	add_child(players_container)

	player_spawner = MultiplayerSpawner.new()
	player_spawner.name = "PlayerSpawner"
	player_spawner.spawn_path = NodePath("../Players")
	player_spawner.spawn_function = _spawn_network_player
	add_child(player_spawner)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	NetSession.session_status_changed.connect(_on_session_status_changed)

func _spawn_network_player(data: Variant) -> Node:
	var peer_id: int = int(data.get("peer_id", 1))
	var spawned_player := PLAYER_SCENE.instantiate() as RushPlayer
	spawned_player.name = str(peer_id)
	spawned_player.setup_player(peer_id)
	if peer_id == multiplayer.get_unique_id():
		player = spawned_player
	return spawned_player

func _add_network_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		return
	player_spawner.spawn({"peer_id": peer_id})

func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_add_network_player(peer_id)
		_on_session_status_changed("Player %d joined the LAN session." % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	var departed := players_container.get_node_or_null(str(peer_id))
	if departed == player:
		player = null
	if departed != null:
		departed.queue_free()
	_on_session_status_changed("Player %d left the session." % peer_id)

func _on_connected_to_server() -> void:
	_on_session_status_changed("Connected. Your character is being added to the session.")

func _on_connection_failed() -> void:
	NetSession.leave()
	_on_session_status_changed("Connection failed. Check the host IP and ensure both devices are on the same network.")

func _on_server_disconnected() -> void:
	_clear_players()
	_on_session_status_changed("The host closed the session.")

func _on_session_status_changed(message: String) -> void:
	if hud_label != null:
		hud_label.text = message

func _clear_players() -> void:
	activity_active = false
	player = null
	if players_container != null:
		for child in players_container.get_children():
			child.queue_free()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.025, 0.045, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.72, 0.9)
	environment.ambient_light_energy = 0.7
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

func _build_arena() -> void:
	_add_box("Arena Floor", Vector3(0, -0.5, -12), Vector3(34, 1, 70), Color(0.09, 0.16, 0.23))
	_add_box("Left Boundary", Vector3(-17, 2, -12), Vector3(1, 4, 70), Color(0.08, 0.22, 0.3))
	_add_box("Right Boundary", Vector3(17, 2, -12), Vector3(1, 4, 70), Color(0.08, 0.22, 0.3))

	_add_box("Start Platform", Vector3(0, 0.15, 8), Vector3(12, 0.3, 8), Color(0.08, 0.55, 0.72))
	_add_box("Jump Block A", Vector3(0, 0.65, -2), Vector3(5, 1.3, 1.2), Color(0.18, 0.55, 0.78))
	_add_box("Jump Block B", Vector3(-3.5, 1.1, -10), Vector3(1.4, 2.2, 4), Color(0.35, 0.38, 0.82))
	_add_box("Jump Block C", Vector3(3.5, 1.1, -17), Vector3(1.4, 2.2, 4), Color(0.35, 0.38, 0.82))
	_add_box("Final Ramp", Vector3(0, 0.45, -25), Vector3(7, 0.9, 2), Color(0.08, 0.65, 0.58))
	_add_box("Finish Deck", Vector3(0, 0.15, -34), Vector3(12, 0.3, 6), Color(0.08, 0.55, 0.72))

	for i in range(checkpoint_total):
		var z_position := 4.0 - float(i) * 8.0
		_add_checkpoint(i, Vector3(0, 1.5, z_position))

func _add_box(box_name: String, box_position: Vector3, box_size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = box_position

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.72
	mesh_instance.material_override = material
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_checkpoint(index: int, checkpoint_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "Checkpoint_%02d" % index
	area.position = checkpoint_position

	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.48
	mesh.height = 0.96
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.95, 0.8)
	material.emission_enabled = true
	material.emission = Color(0.05, 0.8, 0.65)
	mesh_instance.material_override = material
	area.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.5
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_checkpoint_entered.bind(index))
	add_child(area)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	var title := Label.new()
	title.text = "ACE RUSHVERSE"
	title.position = Vector2(28, 18)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	root.add_child(title)

	profile_label = Label.new()
	profile_label.position = Vector2(800, 22)
	profile_label.size = Vector2(440, 30)
	profile_label.add_theme_font_size_override("font_size", 15)
	profile_label.add_theme_color_override("font_color", Color(0.8, 0.94, 1.0))
	root.add_child(profile_label)

	name_input = LineEdit.new()
	name_input.position = Vector2(800, 58)
	name_input.size = Vector2(190, 36)
	name_input.max_length = 16
	root.add_child(name_input)
	_add_ui_button(root, "SAVE NAME", Vector2(1000, 58), Vector2(120, 36), _save_display_name)

	var subtitle := Label.new()
	subtitle.text = "RUSH ARENA  /  MOVEMENT + LAN NETWORK TEST"
	subtitle.position = Vector2(30, 56)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.86, 0.95))
	root.add_child(subtitle)

	timer_label = Label.new()
	timer_label.text = "TIME  00:00.0"
	timer_label.position = Vector2(30, 88)
	timer_label.add_theme_font_size_override("font_size", 20)
	root.add_child(timer_label)

	progress_label = Label.new()
	progress_label.text = "CHECKPOINTS  0 / %d" % checkpoint_total
	progress_label.position = Vector2(30, 116)
	progress_label.add_theme_font_size_override("font_size", 16)
	root.add_child(progress_label)

	hud_label = Label.new()
	hud_label.text = "Choose PLAY SOLO or host/join a LAN session. Online movement is server-authoritative; course scoring is still local prototype logic."
	hud_label.position = Vector2(30, 148)
	hud_label.size = Vector2(850, 54)
	hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_label.add_theme_font_size_override("font_size", 14)
	root.add_child(hud_label)

	_add_ui_button(root, "PLAY SOLO", Vector2(30, 212), Vector2(145, 46), _start_solo)
	_add_ui_button(root, "HOST LAN", Vector2(185, 212), Vector2(130, 46), _host_session)
	_add_ui_button(root, "START RUN", Vector2(325, 212), Vector2(145, 46), _start_run)
	_add_ui_button(root, "RESET", Vector2(480, 212), Vector2(110, 46), _reset_run)

	address_input = LineEdit.new()
	address_input.text = "127.0.0.1"
	address_input.placeholder_text = "Host LAN IP address"
	address_input.position = Vector2(30, 270)
	address_input.size = Vector2(220, 42)
	root.add_child(address_input)
	_add_ui_button(root, "JOIN LAN", Vector2(260, 270), Vector2(130, 42), _join_session)

	touch_hint = Label.new()
	touch_hint.text = "MOVE"
	touch_hint.position = Vector2(30, 575)
	touch_hint.add_theme_font_size_override("font_size", 13)
	root.add_child(touch_hint)

	_add_touch_button(root, "▲", Vector2(92, 600), Vector2(54, 54), Vector2(0, -1))
	_add_touch_button(root, "◀", Vector2(30, 654), Vector2(54, 54), Vector2(-1, 0))
	_add_touch_button(root, "▼", Vector2(92, 654), Vector2(54, 54), Vector2(0, 1))
	_add_touch_button(root, "▶", Vector2(154, 654), Vector2(54, 54), Vector2(1, 0))
	_add_jump_button(root)

func _add_ui_button(parent: Control, caption: String, button_position: Vector2, button_size: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.position = button_position
	button.size = button_size
	button.pressed.connect(action)
	parent.add_child(button)

func _add_touch_button(parent: Control, caption: String, button_position: Vector2, button_size: Vector2, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.position = button_position
	button.size = button_size
	button.add_theme_font_size_override("font_size", 20)
	button.button_down.connect(func() -> void:
		touch_vector = direction
		if is_instance_valid(player):
			player.set_touch_move(touch_vector)
	)
	button.button_up.connect(func() -> void:
		touch_vector = Vector2.ZERO
		if is_instance_valid(player):
			player.set_touch_move(touch_vector)
	)
	parent.add_child(button)

func _add_jump_button(parent: Control) -> void:
	var button := Button.new()
	button.text = "JUMP"
	button.position = Vector2(1040, 620)
	button.size = Vector2(170, 72)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(func() -> void:
		if is_instance_valid(player):
			player.request_jump()
	)
	parent.add_child(button)

func _refresh_profile() -> void:
	if profile_label != null:
		profile_label.text = ProfileManager.get_profile_summary()
	if name_input != null:
		name_input.text = str(ProfileManager.profile.get("display_name", "Rusher"))

func _save_display_name() -> void:
	if not ProfileManager.set_display_name(name_input.text):
		_on_session_status_changed("Display name must contain at least one non-space character.")

func _start_solo() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	var solo_player := PLAYER_SCENE.instantiate() as RushPlayer
	solo_player.name = "solo"
	solo_player.setup_player(1)
	players_container.add_child(solo_player)
	player = solo_player
	player.position = Vector3(0, 0.2, 10)
	_on_session_status_changed("Solo practice ready. Use WASD/arrows or touch controls; SPACE/JUMP to jump.")

func _host_session() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	if NetSession.host():
		_add_network_player(1)

func _join_session() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	NetSession.join(address_input.text)

func _start_run() -> void:
	if not is_instance_valid(player):
		_on_session_status_changed("Start solo practice or connect to a LAN host first.")
		return
	checkpoint_index = 0
	elapsed = 0.0
	activity_active = true
	if NetSession.is_online():
		hud_label.text = "NETWORK MOVEMENT TEST — movement is server-authoritative; checkpoint scoring remains local-only in this prototype."
	else:
		hud_label.text = "RUN ACTIVE — follow the glowing checkpoints. WASD/arrows or touch controls; SPACE/JUMP."
	_update_progress()

func _reset_run() -> void:
	if not is_instance_valid(player):
		return
	checkpoint_index = 0
	elapsed = 0.0
	activity_active = false
	player.position = Vector3(0, 0.2, 10)
	player.velocity = Vector3.ZERO
	timer_label.text = "TIME  00:00.0"
	hud_label.text = "Practice reset. Start another run when ready."
	_update_progress()

func _on_checkpoint_entered(body: Node3D, index: int) -> void:
	if body != player or not activity_active:
		return
	if index != checkpoint_index:
		return
	checkpoint_index += 1
	_update_progress()
	if checkpoint_index >= checkpoint_total:
		activity_active = false
		hud_label.text = "COURSE COMPLETE — %s seconds. Press RESET to run again." % _format_time(elapsed)
		if not NetSession.is_online():
			ProfileManager.award_xp(100)
			ProfileManager.unlock_achievement("first_course_complete")

func _update_progress() -> void:
	progress_label.text = "CHECKPOINTS  %d / %d" % [checkpoint_index, checkpoint_total]

func _format_time(value: float) -> String:
	var whole_seconds: int = int(value)
	var minutes: int = floori(float(whole_seconds) / 60.0)
	var seconds: int = whole_seconds % 60
	var tenths: int = int((value - float(whole_seconds)) * 10.0)
	return "%02d:%02d.%d" % [minutes, seconds, tenths]
