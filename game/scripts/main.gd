# ACE RUSHVERSE gameplay controller.
extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicle.tscn")

var player: RushPlayer
var vehicle: RushHoverPod
var sports_ball: RigidBody3D
var players_container: Node3D
var player_spawner: MultiplayerSpawner
var vehicles_container: Node3D
var vehicle_spawner: MultiplayerSpawner
var address_input: LineEdit
var name_input: LineEdit
var profile_label: Label
var cosmetic_label: Label
var action_button: Button
var checkpoint_index: int = 0
var race_checkpoint_index: int = 0
var race_progress: Dictionary = {}
var race_finish_times: Dictionary = {}
var arena_progress: Dictionary = {}
var arena_finish_times: Dictionary = {}
var sports_blue_score: int = 0
var sports_red_score: int = 0
var sports_sync_timer: float = 0.0
var elapsed: float = 0.0
var activity_active: bool = false
var active_mode: String = ""
var checkpoint_total: int = 5
const RACE_CHECKPOINT_TOTAL: int = 5
const RACE_SESSION_SECONDS: float = 180.0
const ARENA_SESSION_SECONDS: float = 180.0
const SPORTS_SESSION_SECONDS: float = 120.0
const SPORTS_GOAL_TARGET: int = 5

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
		if active_mode == "arena" and elapsed >= ARENA_SESSION_SECONDS and (not NetSession.is_online() or multiplayer.is_server()):
			_finish_arena_match()
		elif active_mode == "sports" and elapsed >= SPORTS_SESSION_SECONDS and (not NetSession.is_online() or multiplayer.is_server()):
			activity_active = false
			hud_label.text = "GOAL RUSH COMPLETE — BLUE %d : RED %d." % [sports_blue_score, sports_red_score]
			if NetSession.is_online():
				rpc("sync_sports_end", sports_blue_score, sports_red_score)
		elif active_mode == "race" and elapsed >= RACE_SESSION_SECONDS and (not NetSession.is_online() or multiplayer.is_server()):
			activity_active = false
			hud_label.text = "HOVER-POD CIRCUIT TIME LIMIT — match ended."
			if NetSession.is_online():
				rpc("sync_race_end", 0, elapsed)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(sports_ball):
		return
	if NetSession.is_online():
		if multiplayer.is_server():
			sports_ball.freeze = false
			if active_mode == "sports":
				sports_sync_timer += delta
				if sports_sync_timer >= 0.05:
					sports_sync_timer = 0.0
					rpc("sync_sports_ball_state", sports_ball.global_position, sports_ball.linear_velocity, sports_ball.angular_velocity)
		else:
			sports_ball.freeze = true
	else:
		sports_ball.freeze = false

func _setup_multiplayer() -> void:
	players_container = Node3D.new()
	players_container.name = "Players"
	add_child(players_container)

	player_spawner = MultiplayerSpawner.new()
	player_spawner.name = "PlayerSpawner"
	player_spawner.spawn_path = NodePath("../Players")
	player_spawner.spawn_function = _spawn_network_player
	add_child(player_spawner)

	vehicles_container = Node3D.new()
	vehicles_container.name = "Vehicles"
	add_child(vehicles_container)

	vehicle_spawner = MultiplayerSpawner.new()
	vehicle_spawner.name = "VehicleSpawner"
	vehicle_spawner.spawn_path = NodePath("../Vehicles")
	vehicle_spawner.spawn_function = _spawn_network_vehicle
	add_child(vehicle_spawner)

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
	spawned_player.position = Vector3(float((peer_id % 5) - 2) * 2.0, 0.2, 66.0 + float(peer_id / 5) * 2.0)
	if peer_id == multiplayer.get_unique_id():
		player = spawned_player
	return spawned_player

func _add_network_player(peer_id: int) -> void:
	if players_container.has_node(str(peer_id)):
		return
	player_spawner.spawn({"peer_id": peer_id})

func _spawn_network_vehicle(data: Variant) -> Node:
	var peer_id: int = int(data.get("peer_id", 1))
	var spawned_vehicle := VEHICLE_SCENE.instantiate() as RushHoverPod
	spawned_vehicle.name = str(peer_id)
	spawned_vehicle.setup_vehicle(peer_id)
	if peer_id == multiplayer.get_unique_id():
		vehicle = spawned_vehicle
	return spawned_vehicle

func _add_network_vehicle(peer_id: int) -> void:
	if vehicles_container.has_node(str(peer_id)):
		return
	vehicle_spawner.spawn({"peer_id": peer_id})

func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_add_network_player(peer_id)
		if active_mode == "sports":
			_place_sports_players()
			rpc_id(peer_id, "sync_sports_match_start")
			rpc_id(peer_id, "sync_sports_score", sports_blue_score, sports_red_score)
		elif active_mode == "arena":
			arena_progress[peer_id] = 0
			var late_arena_player := players_container.get_node_or_null(str(peer_id)) as RushPlayer
			if late_arena_player != null:
				late_arena_player.global_position = Vector3(float((peer_id % 5) - 2) * 2.4, 0.2, 10.0 + float(peer_id / 5) * 2.4)
				late_arena_player.velocity = Vector3.ZERO
			rpc_id(peer_id, "sync_arena_match_start")
		elif active_mode == "race":
			race_progress[peer_id] = 0
			var late_player := players_container.get_node_or_null(str(peer_id)) as RushPlayer
			if late_player != null:
				late_player.visible = false
				late_player.set_physics_process(false)
				late_player.collision_layer = 0
				late_player.collision_mask = 0
			_add_network_vehicle(peer_id)
			_place_race_vehicles()
			rpc_id(peer_id, "sync_race_match_start")
		_on_session_status_changed("Player %d joined the LAN session." % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	var departed := players_container.get_node_or_null(str(peer_id))
	if departed == player:
		player = null
	if departed != null:
		departed.queue_free()
	if vehicles_container != null:
		var departed_vehicle := vehicles_container.get_node_or_null(str(peer_id))
		if departed_vehicle != null:
			departed_vehicle.queue_free()
	race_progress.erase(peer_id)
	race_finish_times.erase(peer_id)
	arena_progress.erase(peer_id)
	arena_finish_times.erase(peer_id)
	if multiplayer.is_server() and active_mode == "arena" and not arena_progress.is_empty() and arena_finish_times.size() >= arena_progress.size():
		_finish_arena_match()
	if multiplayer.is_server() and active_mode == "race" and not race_progress.is_empty() and race_finish_times.size() >= race_progress.size():
		_finish_race_match()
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
	active_mode = ""
	player = null
	vehicle = null
	if players_container != null:
		for child in players_container.get_children():
			child.queue_free()
	if vehicles_container != null:
		for child in vehicles_container.get_children():
			child.queue_free()
	race_progress.clear()
	race_finish_times.clear()
	arena_progress.clear()
	arena_finish_times.clear()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.018, 0.055, 0.15)
	sky_material.sky_horizon_color = Color(0.16, 0.34, 0.5)
	sky_material.ground_bottom_color = Color(0.012, 0.022, 0.045)
	sky_material.ground_horizon_color = Color(0.08, 0.14, 0.2)
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.62
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(0.78, 0.88, 1.0)
	sun.shadow_enabled = false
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

	_build_race_track()
	_build_sports_field()
	_build_hub()

func _build_race_track() -> void:
	_add_box("Velocity Coast Ground", Vector3(48, -0.5, -12), Vector3(106, 1, 82), Color(0.07, 0.13, 0.19))
	_add_visual_box("North Road", Vector3(48, 0.015, 12), Vector3(84, 0.03, 14), Color(0.13, 0.17, 0.22))
	_add_visual_box("South Road", Vector3(48, 0.015, -36), Vector3(84, 0.03, 14), Color(0.13, 0.17, 0.22))
	_add_visual_box("West Road", Vector3(10, 0.015, -12), Vector3(14, 0.03, 48), Color(0.13, 0.17, 0.22))
	_add_visual_box("East Road", Vector3(86, 0.015, -12), Vector3(14, 0.03, 48), Color(0.13, 0.17, 0.22))

	_add_box("Race North Barrier", Vector3(48, 2, 30), Vector3(108, 4, 1), Color(0.08, 0.3, 0.42))
	_add_box("Race South Barrier", Vector3(48, 2, -54), Vector3(108, 4, 1), Color(0.08, 0.3, 0.42))
	_add_box("Race West Barrier", Vector3(-6, 2, -12), Vector3(1, 4, 84), Color(0.08, 0.3, 0.42))
	_add_box("Race East Barrier", Vector3(102, 2, -12), Vector3(1, 4, 84), Color(0.08, 0.3, 0.42))

	_add_visual_box("Start Stripe", Vector3(48, 0.04, 17), Vector3(8, 0.05, 0.7), Color(0.75, 0.94, 1.0))
	_add_race_checkpoint(0, Vector3(48, 1.5, -2))
	_add_race_checkpoint(1, Vector3(86, 1.5, -12))
	_add_race_checkpoint(2, Vector3(48, 1.5, -42))
	_add_race_checkpoint(3, Vector3(10, 1.5, -12))
	_add_race_checkpoint(4, Vector3(48, 1.5, 17))

func _build_sports_field() -> void:
	_add_box("Champions Park Pitch", Vector3(170, -0.5, -12), Vector3(40, 1, 64), Color(0.07, 0.32, 0.2))
	_add_visual_box("Pitch Centre Line", Vector3(170, 0.025, -12), Vector3(0.16, 0.05, 58), Color(0.82, 0.94, 0.83))
	_add_visual_box("Pitch Centre Circle", Vector3(170, 0.03, -12), Vector3(9, 0.04, 0.16), Color(0.82, 0.94, 0.83))
	_add_box("Pitch West Boundary", Vector3(149, 2, -12), Vector3(1, 4, 66), Color(0.08, 0.25, 0.3))
	_add_box("Pitch East Boundary", Vector3(191, 2, -12), Vector3(1, 4, 66), Color(0.08, 0.25, 0.3))
	_add_sports_goal("Blue Goal", Vector3(170, 1.5, -40), 0)
	_add_sports_goal("Red Goal", Vector3(170, 1.5, 16), 1)

	sports_ball = RigidBody3D.new()
	sports_ball.name = "GoalRushBall"
	sports_ball.position = Vector3(170, 0.72, -12)
	sports_ball.mass = 0.55
	sports_ball.linear_damp = 0.55
	sports_ball.angular_damp = 0.7
	var ball_mesh := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.62
	sphere_mesh.height = 1.24
	ball_mesh.mesh = sphere_mesh
	var ball_material := StandardMaterial3D.new()
	ball_material.albedo_color = Color(0.94, 0.97, 1.0)
	ball_material.roughness = 0.32
	ball_material.metallic = 0.08
	ball_mesh.material_override = ball_material
	sports_ball.add_child(ball_mesh)
	var ball_collision := CollisionShape3D.new()
	var ball_shape := SphereShape3D.new()
	ball_shape.radius = 0.62
	ball_collision.shape = ball_shape
	sports_ball.add_child(ball_collision)
	add_child(sports_ball)

func _add_sports_goal(goal_name: String, goal_position: Vector3, scoring_team: int) -> void:
	_add_box(goal_name + " Left Post", goal_position + Vector3(-5, 0, 0), Vector3(0.45, 3, 0.45), Color(0.92, 0.97, 1.0))
	_add_box(goal_name + " Right Post", goal_position + Vector3(5, 0, 0), Vector3(0.45, 3, 0.45), Color(0.92, 0.97, 1.0))
	_add_box(goal_name + " Crossbar", goal_position + Vector3(0, 1.5, 0), Vector3(10, 0.45, 0.45), Color(0.92, 0.97, 1.0))
	var goal_area := Area3D.new()
	goal_area.name = goal_name.replace(" ", "") + "ScoringArea"
	goal_area.position = goal_position
	var goal_collision := CollisionShape3D.new()
	var goal_shape := BoxShape3D.new()
	goal_shape.size = Vector3(9, 3.2, 2.5)
	goal_collision.shape = goal_shape
	goal_area.add_child(goal_collision)
	goal_area.body_entered.connect(_on_goal_entered.bind(scoring_team))
	add_child(goal_area)

func _build_hub() -> void:
	_add_box("Rush Central Plaza", Vector3(0, -0.5, 55), Vector3(42, 1, 42), Color(0.045, 0.11, 0.18))
	_add_visual_box("Hub Central Deck", Vector3(0, 0.025, 55), Vector3(32, 0.05, 32), Color(0.08, 0.2, 0.29))
	_add_hub_portal("Arena Portal", -10.0, Color(0.05, 0.7, 0.95), "arena")
	_add_hub_portal("Racing Portal", 0.0, Color(1.0, 0.48, 0.08), "racing")
	_add_hub_portal("Sports Portal", 10.0, Color(0.08, 0.85, 0.48), "sports")
	_add_visual_box("Hub Spawn Marker", Vector3(0, 0.06, 66), Vector3(5, 0.08, 5), Color(0.28, 0.58, 0.72))
	_add_visual_box("Rush Central Beacon", Vector3(0, 4.0, 32), Vector3(5, 8, 5), Color(0.08, 0.25, 0.42))
	_add_visual_box("Beacon Crown", Vector3(0, 8.4, 32), Vector3(7, 0.35, 7), Color(0.12, 0.72, 0.92))
	_add_visual_box("Skyline West Tower", Vector3(-28, 8, 48), Vector3(8, 16, 8), Color(0.06, 0.12, 0.23))
	_add_visual_box("Skyline East Tower", Vector3(28, 10, 54), Vector3(9, 20, 9), Color(0.08, 0.16, 0.28))
	_add_visual_box("Skyline Far Tower", Vector3(-24, 7, 76), Vector3(7, 14, 7), Color(0.05, 0.11, 0.2))

	# Low-cost plaza dressing: layered paths, planted islands, and beacon lamps.
	_add_visual_box("Arena Portal Plaza Pad", Vector3(-10, 0.09, 47), Vector3(5.4, 0.12, 5.4), Color(0.04, 0.28, 0.42))
	_add_visual_box("Racing Portal Plaza Pad", Vector3(0, 0.09, 47), Vector3(5.4, 0.12, 5.4), Color(0.38, 0.2, 0.06))
	_add_visual_box("Sports Portal Plaza Pad", Vector3(10, 0.09, 47), Vector3(5.4, 0.12, 5.4), Color(0.04, 0.34, 0.2))
	_add_visual_box("Beacon Approach Line", Vector3(0, 0.07, 60), Vector3(1.1, 0.06, 9), Color(0.12, 0.42, 0.55))
	_add_visual_box("Plaza West Walkway", Vector3(-14, 0.06, 55), Vector3(1.0, 0.05, 22), Color(0.12, 0.22, 0.3))
	_add_visual_box("Plaza East Walkway", Vector3(14, 0.06, 55), Vector3(1.0, 0.05, 22), Color(0.12, 0.22, 0.3))
	_add_hub_tree("West Garden North", Vector3(-16, 0.0, 70))
	_add_hub_tree("West Garden South", Vector3(-16, 0.0, 45))
	_add_hub_tree("East Garden North", Vector3(16, 0.0, 70))
	_add_hub_tree("East Garden South", Vector3(16, 0.0, 45))
	_add_hub_lamp("West Plaza Lamp", Vector3(-13, 0.0, 56))
	_add_hub_lamp("East Plaza Lamp", Vector3(13, 0.0, 56))
	_add_hub_lamp("Beacon Approach Lamp", Vector3(0, 0.0, 63))


func _add_hub_tree(tree_name: String, tree_position: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	trunk.name = tree_name + " Trunk"
	trunk.position = tree_position + Vector3(0, 1.0, 0)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 2.0
	trunk_mesh.radial_segments = 7
	trunk.mesh = trunk_mesh
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.22, 0.15, 0.1)
	trunk_material.roughness = 1.0
	trunk.material_override = trunk_material
	add_child(trunk)

	var crown := MeshInstance3D.new()
	crown.name = tree_name + " Crown"
	crown.position = tree_position + Vector3(0, 2.55, 0)
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.25
	crown_mesh.height = 2.2
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 4
	crown.mesh = crown_mesh
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color(0.035, 0.28, 0.22)
	crown_material.roughness = 0.92
	crown.material_override = crown_material
	add_child(crown)

func _add_hub_lamp(lamp_name: String, lamp_position: Vector3) -> void:
	var pole := MeshInstance3D.new()
	pole.name = lamp_name + " Pole"
	pole.position = lamp_position + Vector3(0, 2.3, 0)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.07
	pole_mesh.bottom_radius = 0.11
	pole_mesh.height = 4.6
	pole_mesh.radial_segments = 6
	pole.mesh = pole_mesh
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.08, 0.16, 0.22)
	pole_material.metallic = 0.55
	pole_material.roughness = 0.48
	pole.material_override = pole_material
	add_child(pole)

	var lamp := MeshInstance3D.new()
	lamp.name = lamp_name + " Emitter"
	lamp.position = lamp_position + Vector3(0, 4.55, 0)
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.3
	lamp_mesh.height = 0.6
	lamp_mesh.radial_segments = 8
	lamp_mesh.rings = 4
	lamp.mesh = lamp_mesh
	var lamp_material := StandardMaterial3D.new()
	lamp_material.albedo_color = Color(0.28, 0.82, 1.0)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(0.12, 0.58, 0.95)
	lamp.material_override = lamp_material
	add_child(lamp)

func _add_hub_portal(portal_name: String, center_x: float, tint: Color, activity_id: String) -> void:
	_add_box(portal_name + " Left Frame", Vector3(center_x - 1.7, 2.2, 42), Vector3(0.35, 4.4, 0.55), tint)
	_add_box(portal_name + " Right Frame", Vector3(center_x + 1.7, 2.2, 42), Vector3(0.35, 4.4, 0.55), tint)
	_add_box(portal_name + " Top Frame", Vector3(center_x, 4.25, 42), Vector3(3.75, 0.35, 0.55), tint)
	_add_visual_box(portal_name + " Portal Surface", Vector3(center_x, 2.2, 42.28), Vector3(2.9, 3.7, 0.06), tint)
	var trigger := Area3D.new()
	trigger.name = portal_name.replace(" ", "") + "Trigger"
	trigger.position = Vector3(center_x, 2.2, 42.5)
	var trigger_collision := CollisionShape3D.new()
	var trigger_shape := BoxShape3D.new()
	trigger_shape.size = Vector3(3.4, 4.5, 1.2)
	trigger_collision.shape = trigger_shape
	trigger.add_child(trigger_collision)
	trigger.body_entered.connect(_on_hub_portal_entered.bind(activity_id))
	add_child(trigger)

func _on_hub_portal_entered(body: Node3D, activity_id: String) -> void:
	if body != player or active_mode != "":
		return
	match activity_id:
		"arena":
			_start_run()
		"racing":
			_start_race()
		"sports":
			_start_goal_rush()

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

func _add_visual_box(box_name: String, box_position: Vector3, box_size: Vector3, tint: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = box_name
	mesh_instance.position = box_position
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.82
	if box_name.contains("Portal Surface") or box_name.contains("Beacon Crown"):
		material.emission_enabled = true
		material.emission = tint * 0.35
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _add_checkpoint(index: int, checkpoint_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "ArenaCheckpoint_%02d" % index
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

func _add_race_checkpoint(index: int, checkpoint_position: Vector3) -> void:
	var area := Area3D.new()
	area.name = "RaceCheckpoint_%02d" % index
	area.position = checkpoint_position

	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.82
	mesh.height = 1.64
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.65, 0.12)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.34, 0.04)
	mesh_instance.material_override = material
	area.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 4.5
	collision.shape = shape
	area.add_child(collision)
	area.body_entered.connect(_on_race_checkpoint_entered.bind(index))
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
	cosmetic_label = Label.new()
	cosmetic_label.position = Vector2(800, 104)
	cosmetic_label.size = Vector2(190, 30)
	cosmetic_label.add_theme_font_size_override("font_size", 14)
	root.add_child(cosmetic_label)
	_add_ui_button(root, "NEXT OUTFIT", Vector2(1000, 100), Vector2(120, 34), _cycle_cosmetic)

	var subtitle := Label.new()
	subtitle.text = "RUSH CENTRAL  /  PLAYABLE PROTOTYPE"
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
	hud_label.text = "PLAY SOLO for practice, or host/join a LAN session. Arena, hover-pod racing, and Goal Rush have LAN scoring prototypes; test with trusted devices."
	hud_label.position = Vector2(30, 148)
	hud_label.size = Vector2(850, 54)
	hud_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_label.add_theme_font_size_override("font_size", 14)
	root.add_child(hud_label)

	_add_ui_button(root, "PLAY SOLO", Vector2(30, 212), Vector2(145, 46), _start_solo)
	_add_ui_button(root, "HOST LAN", Vector2(185, 212), Vector2(130, 46), _host_session)
	_add_ui_button(root, "ARENA RUN", Vector2(325, 212), Vector2(145, 46), _start_run)
	_add_ui_button(root, "RUSH RACE", Vector2(480, 212), Vector2(145, 46), _start_race)
	_add_ui_button(root, "GOAL RUSH", Vector2(635, 212), Vector2(145, 46), _start_goal_rush)
	_add_ui_button(root, "RESET", Vector2(790, 212), Vector2(110, 46), _reset_run)
	_add_ui_button(root, "HUB", Vector2(910, 212), Vector2(100, 46), _return_to_hub)

	address_input = LineEdit.new()
	address_input.text = "127.0.0.1"
	address_input.placeholder_text = "Host LAN IP address"
	address_input.position = Vector2(30, 270)
	address_input.size = Vector2(220, 42)
	root.add_child(address_input)
	_add_ui_button(root, "JOIN LAN", Vector2(260, 270), Vector2(130, 42), _join_session)

	touch_hint = Label.new()
	touch_hint.text = "MOVE / STEER"
	touch_hint.position = Vector2(30, 575)
	touch_hint.add_theme_font_size_override("font_size", 13)
	root.add_child(touch_hint)

	_add_touch_button(root, "▲", Vector2(92, 600), Vector2(54, 54), Vector2(0, -1))
	_add_touch_button(root, "◀", Vector2(30, 654), Vector2(54, 54), Vector2(-1, 0))
	_add_touch_button(root, "▼", Vector2(92, 654), Vector2(54, 54), Vector2(0, 1))
	_add_touch_button(root, "▶", Vector2(154, 654), Vector2(54, 54), Vector2(1, 0))
	_add_action_button(root)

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
		if is_instance_valid(vehicle):
			vehicle.set_touch_input(touch_vector)
	)
	button.button_up.connect(func() -> void:
		touch_vector = Vector2.ZERO
		if is_instance_valid(player):
			player.set_touch_move(touch_vector)
		if is_instance_valid(vehicle):
			vehicle.set_touch_input(touch_vector)
	)
	parent.add_child(button)

func _add_action_button(parent: Control) -> void:
	action_button = Button.new()
	action_button.text = "JUMP"
	action_button.position = Vector2(1040, 620)
	action_button.size = Vector2(170, 72)
	action_button.add_theme_font_size_override("font_size", 20)
	action_button.pressed.connect(_on_action_pressed)
	parent.add_child(action_button)

func _on_action_pressed() -> void:
	if is_instance_valid(vehicle):
		vehicle.request_brake()
	elif active_mode == "sports":
		_kick_sports_ball()
	elif is_instance_valid(player):
		player.request_jump()

func _refresh_profile() -> void:
	if profile_label != null:
		profile_label.text = ProfileManager.get_profile_summary()
	if name_input != null:
		name_input.text = str(ProfileManager.profile.get("display_name", "Rusher"))
	if cosmetic_label != null:
		cosmetic_label.text = ProfileManager.get_cosmetic_summary()
	if is_instance_valid(player):
		player.apply_appearance()

func _cycle_cosmetic() -> void:
	if NetSession.is_online():
		_on_session_status_changed("Team colors are fixed during Goal Rush. Personal outfits apply in solo activities.")
		return
	var cosmetic_id := ProfileManager.cycle_cosmetic()
	if is_instance_valid(player):
		player.apply_appearance()
	_on_session_status_changed("Outfit equipped: " + ProfileManager.get_cosmetic_display_name(cosmetic_id))

func _save_display_name() -> void:
	if not ProfileManager.set_display_name(name_input.text):
		_on_session_status_changed("Display name must contain at least one non-space character.")

func _return_to_hub() -> void:
	if NetSession.is_online():
		if multiplayer.is_server():
			_move_players_to_hub()
			rpc("sync_return_to_hub")
		else:
			rpc_id(1, "request_return_to_hub")
		return
	if is_instance_valid(vehicle):
		vehicle.queue_free()
		vehicle = null
	if not is_instance_valid(player):
		var hub_player := PLAYER_SCENE.instantiate() as RushPlayer
		hub_player.name = "solo"
		hub_player.setup_player(1)
		players_container.add_child(hub_player)
		player = hub_player
	player.position = Vector3(0, 0.2, 66)
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	active_mode = ""
	activity_active = false
	action_button.text = "JUMP"
	progress_label.text = "RUSH CENTRAL  /  SELECT AN ACTIVITY"
	hud_label.text = "Welcome to Rush Central. Choose an activity from the menu."

func _move_players_to_hub() -> void:
	for child in vehicles_container.get_children():
		child.queue_free()
	vehicle = null
	race_progress.clear()
	race_finish_times.clear()
	arena_progress.clear()
	arena_finish_times.clear()
	var slot := 0
	for child in players_container.get_children():
		var hub_player := child as RushPlayer
		if hub_player == null:
			continue
		hub_player.visible = true
		hub_player.set_physics_process(true)
		hub_player.collision_layer = 1
		hub_player.collision_mask = 1
		hub_player.global_position = Vector3(float((slot % 5) - 2) * 2.0, 0.2, 66.0 + float(slot / 5) * 2.0)
		hub_player.rotation.y = 0.0
		hub_player.velocity = Vector3.ZERO
		slot += 1
	active_mode = ""
	activity_active = false
	_reset_sports_ball()
	action_button.text = "JUMP"
	progress_label.text = "RUSH CENTRAL  /  SELECT AN ACTIVITY"
	hud_label.text = "Back in Rush Central. Choose an activity."

@rpc("any_peer", "reliable")
func request_return_to_hub() -> void:
	if not multiplayer.is_server():
		return
	_move_players_to_hub()
	rpc("sync_return_to_hub")

@rpc("authority", "reliable")
func sync_return_to_hub() -> void:
	active_mode = ""
	activity_active = false
	vehicle = null
	race_progress.clear()
	race_finish_times.clear()
	arena_progress.clear()
	arena_finish_times.clear()
	for child in players_container.get_children():
		var hub_player := child as RushPlayer
		if hub_player != null:
			hub_player.visible = true
			hub_player.set_physics_process(true)
			hub_player.collision_layer = 1
			hub_player.collision_mask = 1
	action_button.text = "JUMP"
	progress_label.text = "RUSH CENTRAL  /  SELECT AN ACTIVITY"
	hud_label.text = "Back in Rush Central. Choose an activity."

func _start_solo() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	var solo_player := PLAYER_SCENE.instantiate() as RushPlayer
	solo_player.name = "solo"
	solo_player.setup_player(1)
	players_container.add_child(solo_player)
	player = solo_player
	player.position = Vector3(0, 0.2, 66)
	player.rotation.y = 0.0
	action_button.text = "JUMP"
	progress_label.text = "RUSH CENTRAL  /  SELECT AN ACTIVITY"
	_on_session_status_changed("Solo practice ready in Rush Central. Select an activity to begin.")

func _host_session() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	if NetSession.host():
		_add_network_player(1)
		action_button.text = "JUMP"

func _join_session() -> void:
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	NetSession.join(address_input.text)

func _start_run() -> void:
	if NetSession.is_online():
		if active_mode == "sports" or active_mode == "race":
			_on_session_status_changed("Return to Rush Central before switching activities.")
			return
		if multiplayer.is_server():
			_begin_arena_match()
			rpc("sync_arena_match_start")
		else:
			rpc_id(1, "request_start_arena_match")
			_on_session_status_changed("Requesting the host to start Rush Arena.")
		return
	if not is_instance_valid(player):
		_on_session_status_changed("Start solo practice or connect to a LAN host first.")
		return
	if is_instance_valid(vehicle):
		_on_session_status_changed("Return to the hub with PLAY SOLO before changing activities.")
		return
	checkpoint_index = 0
	elapsed = 0.0
	player.position = Vector3(0, 0.2, 10)
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	active_mode = "arena"
	activity_active = true
	action_button.text = "JUMP"
	hud_label.text = "RUSH ARENA — reach all five glowing checkpoints in order."
	_update_progress()

func _begin_arena_match() -> void:
	active_mode = "arena"
	activity_active = true
	elapsed = 0.0
	checkpoint_index = 0
	arena_progress.clear()
	arena_finish_times.clear()
	for child in players_container.get_children():
		var runner := child as RushPlayer
		if runner == null:
			continue
		var slot := maxi(0, runner.player_id - 1)
		runner.visible = true
		runner.set_physics_process(true)
		runner.collision_layer = 1
		runner.collision_mask = 1
		runner.global_position = Vector3(float((slot % 5) - 2) * 2.4, 0.2, 10.0 + float(slot / 5) * 2.4)
		runner.rotation.y = 0.0
		runner.velocity = Vector3.ZERO
		arena_progress[runner.player_id] = 0
	action_button.text = "JUMP"
	progress_label.text = "CHECKPOINTS  0 / %d" % checkpoint_total
	hud_label.text = "RUSH ARENA — multiplayer checkpoint run started. Reach all five checkpoints in order."

@rpc("any_peer", "reliable")
func request_start_arena_match() -> void:
	if not multiplayer.is_server():
		return
	if active_mode == "sports" or active_mode == "race":
		return
	_begin_arena_match()
	rpc("sync_arena_match_start")

@rpc("authority", "reliable")
func sync_arena_match_start() -> void:
	active_mode = "arena"
	activity_active = true
	elapsed = 0.0
	checkpoint_index = 0
	arena_progress[multiplayer.get_unique_id()] = 0
	arena_finish_times.clear()
	if is_instance_valid(player):
		player.set_physics_process(true)
	action_button.text = "JUMP"
	progress_label.text = "CHECKPOINTS  0 / %d" % checkpoint_total
	hud_label.text = "RUSH ARENA — multiplayer checkpoint run started. Reach all five checkpoints in order."

@rpc("authority", "reliable")
func sync_arena_progress(peer_id: int, checkpoint_count: int) -> void:
	arena_progress[peer_id] = checkpoint_count
	if peer_id == multiplayer.get_unique_id():
		checkpoint_index = checkpoint_count
		progress_label.text = "CHECKPOINTS  %d / %d" % [checkpoint_count, checkpoint_total]
		if checkpoint_count >= checkpoint_total and is_instance_valid(player):
			player.set_physics_process(false)
			player.velocity = Vector3.ZERO

func _finish_arena_match() -> void:
	var winner_id := 0
	var best_time := INF
	for key in arena_finish_times.keys():
		var finish_time := float(arena_finish_times[key])
		if finish_time < best_time:
			best_time = finish_time
			winner_id = int(key)
	activity_active = false
	if winner_id == 0:
		hud_label.text = "RUSH ARENA TIME LIMIT — match ended."
	else:
		hud_label.text = "RUSH ARENA COMPLETE — PLAYER %d WINS IN %s." % [winner_id, _format_time(best_time)]
	if NetSession.is_online():
		rpc("sync_arena_end", winner_id, best_time)
	else:
		ProfileManager.award_xp(100)
		ProfileManager.unlock_achievement("first_course_complete")

@rpc("authority", "reliable")
func sync_arena_end(winner_id: int, winning_time: float) -> void:
	activity_active = false
	if winner_id == 0:
		hud_label.text = "RUSH ARENA TIME LIMIT — match ended."
	else:
		hud_label.text = "RUSH ARENA COMPLETE — PLAYER %d WINS IN %s." % [winner_id, _format_time(winning_time)]

@rpc("authority", "reliable")
func sync_arena_reset() -> void:
	activity_active = false
	elapsed = 0.0
	arena_finish_times.clear()
	checkpoint_index = 0
	arena_progress[multiplayer.get_unique_id()] = 0
	if is_instance_valid(player):
		player.set_physics_process(true)
		player.velocity = Vector3.ZERO
	progress_label.text = "CHECKPOINTS  0 / %d" % checkpoint_total
	timer_label.text = "TIME  00:00.0"
	hud_label.text = "Rush Arena reset. Press ARENA RUN to start again."

func _place_arena_players() -> void:
	for child in players_container.get_children():
		var runner := child as RushPlayer
		if runner == null:
			continue
		var slot := maxi(0, runner.player_id - 1)
		runner.visible = true
		runner.set_physics_process(true)
		runner.collision_layer = 1
		runner.collision_mask = 1
		runner.global_position = Vector3(float((slot % 5) - 2) * 2.4, 0.2, 10.0 + float(slot / 5) * 2.4)
		runner.rotation.y = 0.0
		runner.velocity = Vector3.ZERO

func _start_race() -> void:
	if NetSession.is_online():
		if active_mode == "sports" or active_mode == "arena":
			_on_session_status_changed("Return to Rush Central before switching activities.")
			return
		if multiplayer.is_server():
			_begin_race_match()
			rpc("sync_race_match_start")
		else:
			rpc_id(1, "request_start_race_match")
			_on_session_status_changed("Requesting the host to start the hover-pod circuit.")
		return
	_clear_players()
	await get_tree().process_frame
	var new_vehicle := VEHICLE_SCENE.instantiate() as RushHoverPod
	new_vehicle.name = "solo_hover_pod"
	new_vehicle.setup_vehicle(1)
	vehicles_container.add_child(new_vehicle)
	vehicle = new_vehicle
	vehicle.position = Vector3(48, 0.9, 17)
	race_progress.clear()
	race_progress[1] = 0
	race_finish_times.clear()
	race_checkpoint_index = 0
	elapsed = 0.0
	active_mode = "race"
	activity_active = true
	action_button.text = "BRAKE"
	hud_label.text = "RUSH RACING — guide your hover pod through five energy gates and return to the start beacon."
	_update_progress()

func _begin_race_match() -> void:
	active_mode = "race"
	activity_active = true
	elapsed = 0.0
	race_progress.clear()
	race_finish_times.clear()
	race_progress[multiplayer.get_unique_id()] = 0
	for child in players_container.get_children():
		var race_player := child as RushPlayer
		if race_player == null:
			continue
		race_player.visible = false
		race_player.set_physics_process(false)
		race_player.collision_layer = 0
		race_player.collision_mask = 0
		race_progress[race_player.player_id] = 0
		_add_network_vehicle(race_player.player_id)
	_place_race_vehicles()
	action_button.text = "BRAKE"
	progress_label.text = "RACE GATES  0 / %d" % RACE_CHECKPOINT_TOTAL
	hud_label.text = "RUSH RACING — network hover-pod circuit started. Pass the five energy gates in order."

func _place_race_vehicles() -> void:
	for child in vehicles_container.get_children():
		var pod := child as RushHoverPod
		if pod == null:
			continue
		var slot := maxi(0, pod.player_id - 1)
		var lane_x := 48.0 + float((slot % 3) - 1) * 2.5
		var row_z := 17.0 + float(slot / 3) * 3.2
		pod.global_position = Vector3(lane_x, 0.9, row_z)
		pod.rotation = Vector3.ZERO
		pod.velocity = Vector3.ZERO
		pod.current_speed = 0.0
		pod.set_physics_process(true)

@rpc("any_peer", "reliable")
func request_start_race_match() -> void:
	if not multiplayer.is_server():
		return
	if active_mode == "sports" or active_mode == "arena":
		return
	_begin_race_match()
	rpc("sync_race_match_start")

@rpc("authority", "reliable")
func sync_race_match_start() -> void:
	active_mode = "race"
	activity_active = true
	elapsed = 0.0
	race_finish_times.clear()
	if is_instance_valid(vehicle):
		vehicle.set_physics_process(true)
	for child in players_container.get_children():
		var race_player := child as RushPlayer
		if race_player != null:
			race_player.visible = false
			race_player.set_physics_process(false)
			race_player.collision_layer = 0
			race_player.collision_mask = 0
	action_button.text = "BRAKE"
	progress_label.text = "RACE GATES  0 / %d" % RACE_CHECKPOINT_TOTAL
	hud_label.text = "RUSH RACING — network hover-pod circuit started. Pass the five energy gates in order."

@rpc("authority", "reliable")
func sync_race_progress(peer_id: int, checkpoint_count: int) -> void:
	race_progress[peer_id] = checkpoint_count
	if peer_id == multiplayer.get_unique_id():
		race_checkpoint_index = checkpoint_count
		progress_label.text = "RACE GATES  %d / %d" % [checkpoint_count, RACE_CHECKPOINT_TOTAL]
		if checkpoint_count >= RACE_CHECKPOINT_TOTAL and is_instance_valid(vehicle):
			vehicle.set_physics_process(false)
			vehicle.velocity = Vector3.ZERO

@rpc("authority", "reliable")
func sync_race_end(winner_id: int, winning_time: float) -> void:
	activity_active = false
	if winner_id == 0:
		hud_label.text = "CIRCUIT TIME LIMIT — match ended."
	else:
		hud_label.text = "HOVER-POD CIRCUIT COMPLETE — PLAYER %d WINS IN %s." % [winner_id, _format_time(winning_time)]

@rpc("authority", "reliable")
func sync_race_reset() -> void:
	activity_active = false
	elapsed = 0.0
	race_finish_times.clear()
	race_checkpoint_index = 0
	race_progress[multiplayer.get_unique_id()] = 0
	if is_instance_valid(vehicle):
		vehicle.set_physics_process(true)
		vehicle.velocity = Vector3.ZERO
		vehicle.current_speed = 0.0
	progress_label.text = "RACE GATES  0 / %d" % RACE_CHECKPOINT_TOTAL
	timer_label.text = "TIME  00:00.0"
	hud_label.text = "Circuit reset. Press RUSH RACE to start again."

func _start_goal_rush() -> void:
	if NetSession.is_online():
		if active_mode == "race" or active_mode == "arena":
			_on_session_status_changed("Return to Rush Central before switching activities.")
			return
		if multiplayer.is_server():
			_begin_sports_match()
			rpc("sync_sports_match_start")
		else:
			rpc_id(1, "request_start_sports_match")
			_on_session_status_changed("Requesting the host to start Goal Rush.")
		return
	NetSession.leave()
	_clear_players()
	await get_tree().process_frame
	var sports_player := PLAYER_SCENE.instantiate() as RushPlayer
	sports_player.name = "sports_player"
	sports_player.setup_player(1)
	players_container.add_child(sports_player)
	player = sports_player
	_begin_sports_match()

func _begin_sports_match() -> void:
	active_mode = "sports"
	activity_active = true
	elapsed = 0.0
	sports_blue_score = 0
	sports_red_score = 0
	sports_sync_timer = 0.0
	_place_sports_players()
	_reset_sports_ball()
	action_button.text = "KICK"
	progress_label.text = "BLUE  0  :  0  RED"
	hud_label.text = "GOAL RUSH — BLUE vs RED. Move near the ball and press KICK. Score five goals to win."

func _place_sports_players() -> void:
	var blue_slot := 0
	var red_slot := 0
	for child in players_container.get_children():
		var sports_player := child as RushPlayer
		if sports_player == null:
			continue
		var slot: int
		var spawn_z: float
		if sports_player.team_id == 0:
			slot = blue_slot
			blue_slot += 1
			spawn_z = 4.0 + float(slot / 3) * 2.6
		else:
			slot = red_slot
			red_slot += 1
			spawn_z = -28.0 - float(slot / 3) * 2.6
		var lane_x := 170.0 + float((slot % 3) - 1) * 3.2
		sports_player.global_position = Vector3(lane_x, 0.2, spawn_z)
		sports_player.rotation.y = 0.0 if sports_player.team_id == 0 else PI
		sports_player.velocity = Vector3.ZERO

func _kick_sports_ball() -> void:
	if not is_instance_valid(player) or not is_instance_valid(sports_ball):
		return
	if NetSession.is_online():
		if multiplayer.is_server():
			_apply_sports_kick(player)
		else:
			rpc_id(1, "request_sports_kick")
		return
	_apply_sports_kick(player)

func _apply_sports_kick(kicker: RushPlayer) -> void:
	if kicker == null or not is_instance_valid(sports_ball):
		return
	if kicker.global_position.distance_to(sports_ball.global_position) > 3.5:
		return
	var target_z := -40.0 if kicker.team_id == 0 else 16.0
	var target := Vector3(170, 0.7, target_z)
	var direction := (target - sports_ball.global_position).normalized()
	sports_ball.sleeping = false
	sports_ball.apply_central_impulse(direction * 17.0 + Vector3.UP * 2.8)

@rpc("any_peer", "reliable")
func request_start_sports_match() -> void:
	if not multiplayer.is_server():
		return
	if active_mode == "arena" or active_mode == "race":
		return
	_begin_sports_match()
	rpc("sync_sports_match_start")

@rpc("any_peer", "reliable")
func request_sports_kick() -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var kicker := players_container.get_node_or_null(str(sender_id)) as RushPlayer
	_apply_sports_kick(kicker)

@rpc("authority", "reliable")
func sync_sports_match_start() -> void:
	active_mode = "sports"
	activity_active = true
	elapsed = 0.0
	sports_blue_score = 0
	sports_red_score = 0
	action_button.text = "KICK"
	progress_label.text = "BLUE  0  :  0  RED"
	hud_label.text = "GOAL RUSH — BLUE vs RED. Move near the ball and press KICK. Score five goals to win."

@rpc("authority", "unreliable_ordered")
func sync_sports_ball_state(server_position: Vector3, server_velocity: Vector3, server_angular_velocity: Vector3) -> void:
	if multiplayer.is_server() or not is_instance_valid(sports_ball):
		return
	sports_ball.freeze = true
	sports_ball.global_position = server_position
	sports_ball.linear_velocity = server_velocity
	sports_ball.angular_velocity = server_angular_velocity

@rpc("authority", "reliable")
func sync_sports_score(blue_score: int, red_score: int) -> void:
	sports_blue_score = blue_score
	sports_red_score = red_score
	progress_label.text = "BLUE  %d  :  %d  RED" % [sports_blue_score, sports_red_score]

@rpc("authority", "reliable")
func sync_sports_end(blue_score: int, red_score: int) -> void:
	sports_blue_score = blue_score
	sports_red_score = red_score
	activity_active = false
	progress_label.text = "BLUE  %d  :  %d  RED" % [sports_blue_score, sports_red_score]
	hud_label.text = "GOAL RUSH COMPLETE — BLUE %d : RED %d." % [sports_blue_score, sports_red_score]

func _on_goal_entered(body: Node3D, scoring_team: int) -> void:
	if body != sports_ball or active_mode != "sports" or not activity_active:
		return
	if NetSession.is_online() and not multiplayer.is_server():
		return
	if scoring_team == 0:
		sports_blue_score += 1
	else:
		sports_red_score += 1
	progress_label.text = "BLUE  %d  :  %d  RED" % [sports_blue_score, sports_red_score]
	if not NetSession.is_online():
		ProfileManager.award_xp(40)
		ProfileManager.unlock_achievement("first_goal_scored")
	_reset_sports_ball()
	if NetSession.is_online():
		rpc("sync_sports_score", sports_blue_score, sports_red_score)
	if sports_blue_score >= SPORTS_GOAL_TARGET or sports_red_score >= SPORTS_GOAL_TARGET:
		activity_active = false
		hud_label.text = "GOAL RUSH COMPLETE — BLUE %d : RED %d." % [sports_blue_score, sports_red_score]
		if NetSession.is_online():
			rpc("sync_sports_end", sports_blue_score, sports_red_score)

func _reset_sports_ball() -> void:
	if not is_instance_valid(sports_ball):
		return
	sports_ball.freeze = true
	sports_ball.global_position = Vector3(170, 0.72, -12)
	sports_ball.linear_velocity = Vector3.ZERO
	sports_ball.angular_velocity = Vector3.ZERO
	sports_ball.freeze = false
	sports_ball.sleeping = true

func _reset_run() -> void:
	if active_mode == "arena":
		if NetSession.is_online() and not multiplayer.is_server():
			_on_session_status_changed("The host controls the live Arena reset.")
			return
		if NetSession.is_online():
			_place_arena_players()
			for peer_id in arena_progress.keys():
				arena_progress[peer_id] = 0
		elif is_instance_valid(player):
			player.position = Vector3(0, 0.2, 10)
			player.velocity = Vector3.ZERO
			player.set_physics_process(true)
			checkpoint_index = 0
		arena_finish_times.clear()
		checkpoint_index = 0
		elapsed = 0.0
		activity_active = false
		progress_label.text = "CHECKPOINTS  0 / %d" % checkpoint_total
		timer_label.text = "TIME  00:00.0"
		hud_label.text = "Rush Arena reset. Press ARENA RUN to start again."
		if NetSession.is_online():
			rpc("sync_arena_reset")
		return
	if active_mode == "race":
		if NetSession.is_online() and not multiplayer.is_server():
			_on_session_status_changed("The host controls the live circuit reset.")
			return
		_place_race_vehicles()
		for peer_id in race_progress.keys():
			race_progress[peer_id] = 0
		race_finish_times.clear()
		race_checkpoint_index = 0
		elapsed = 0.0
		activity_active = false
		hud_label.text = "Hover circuit reset. Press RUSH RACE to start again."
		timer_label.text = "TIME  00:00.0"
		progress_label.text = "RACE GATES  0 / %d" % RACE_CHECKPOINT_TOTAL
		if NetSession.is_online():
			rpc("sync_race_reset")
		return
	if active_mode == "sports":
		if NetSession.is_online() and not multiplayer.is_server():
			_on_session_status_changed("The host controls the live match reset.")
			return
		sports_blue_score = 0
		sports_red_score = 0
		elapsed = 0.0
		activity_active = false
		_place_sports_players()
		_reset_sports_ball()
		progress_label.text = "BLUE  0  :  0  RED"
		timer_label.text = "TIME  00:00.0"
		hud_label.text = "Goal Rush reset. Press GOAL RUSH to begin again."
		if NetSession.is_online():
			rpc("sync_sports_end", 0, 0)
		return
	if is_instance_valid(player):
		if active_mode == "arena":
			player.position = Vector3(0, 0.2, 10)
		else:
			player.position = Vector3(0, 0.2, 66)
		player.rotation.y = 0.0
		player.velocity = Vector3.ZERO
	checkpoint_index = 0
	elapsed = 0.0
	activity_active = false
	active_mode = ""
	timer_label.text = "TIME  00:00.0"
	hud_label.text = "Practice reset. Choose an activity when ready."
	_update_progress()

func _on_checkpoint_entered(body: Node3D, index: int) -> void:
	var runner := body as RushPlayer
	if runner == null or not activity_active or active_mode != "arena":
		return
	if NetSession.is_online() and not multiplayer.is_server():
		return
	if not NetSession.is_online() and runner != player:
		return
	var peer_id := runner.player_id
	var expected_index := int(arena_progress.get(peer_id, checkpoint_index))
	if index != expected_index:
		return
	var next_index := expected_index + 1
	if NetSession.is_online():
		arena_progress[peer_id] = next_index
	else:
		checkpoint_index = next_index
	if not NetSession.is_online() or peer_id == multiplayer.get_unique_id():
		checkpoint_index = next_index
		_update_progress()
	if NetSession.is_online():
		rpc("sync_arena_progress", peer_id, next_index)
	if next_index >= checkpoint_total:
		runner.set_physics_process(false)
		runner.velocity = Vector3.ZERO
		arena_finish_times[peer_id] = elapsed
		if not NetSession.is_online() or arena_finish_times.size() >= arena_progress.size():
			_finish_arena_match()

func _on_race_checkpoint_entered(body: Node3D, index: int) -> void:
	var pod := body as RushHoverPod
	if pod == null or not activity_active or active_mode != "race":
		return
	if NetSession.is_online() and not multiplayer.is_server():
		return
	var peer_id := pod.player_id
	var expected_index := int(race_progress.get(peer_id, 0))
	if index != expected_index:
		return
	var next_index := expected_index + 1
	race_progress[peer_id] = next_index
	if not NetSession.is_online() or peer_id == multiplayer.get_unique_id():
		race_checkpoint_index = next_index
		_update_progress()
	if NetSession.is_online():
		rpc("sync_race_progress", peer_id, next_index)
	if next_index >= RACE_CHECKPOINT_TOTAL:
		pod.set_physics_process(false)
		pod.velocity = Vector3.ZERO
		race_finish_times[peer_id] = elapsed
		if not NetSession.is_online() or race_finish_times.size() >= race_progress.size():
			_finish_race_match()

func _finish_race_match() -> void:
	var winner_id: int = 0
	var best_time: float = INF
	for key in race_finish_times.keys():
		var finish_time := float(race_finish_times[key])
		if finish_time < best_time:
			best_time = finish_time
			winner_id = int(key)
	activity_active = false
	if winner_id == 0:
		hud_label.text = "HOVER-POD CIRCUIT TIME LIMIT — match ended."
	else:
		hud_label.text = "HOVER-POD CIRCUIT COMPLETE — PLAYER %d WINS IN %s." % [winner_id, _format_time(best_time)]
	if NetSession.is_online():
		rpc("sync_race_end", winner_id, best_time)
	else:
		ProfileManager.award_xp(150)
		ProfileManager.unlock_achievement("first_race_complete")

func _update_progress() -> void:
	if active_mode == "race":
		var local_progress := int(race_progress.get(multiplayer.get_unique_id(), race_checkpoint_index))
		progress_label.text = "RACE GATES  %d / %d" % [local_progress, RACE_CHECKPOINT_TOTAL]
	elif active_mode == "sports":
		progress_label.text = "BLUE  %d  :  %d  RED" % [sports_blue_score, sports_red_score]
	else:
		progress_label.text = "CHECKPOINTS  %d / %d" % [checkpoint_index, checkpoint_total]

func _format_time(value: float) -> String:
	var whole_seconds: int = int(value)
	var minutes: int = floori(float(whole_seconds) / 60.0)
	var seconds: int = whole_seconds % 60
	var tenths: int = int((value - float(whole_seconds)) * 10.0)
	return "%02d:%02d.%d" % [minutes, seconds, tenths]
