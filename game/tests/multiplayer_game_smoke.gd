extends SceneTree

var failures: Array[String] = []
var main_scene: Variant

func _initialize() -> void:
	call_deferred("_run_multiplayer_game_smoke")

func _run_multiplayer_game_smoke() -> void:
	set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath("/root"))
	main_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	await process_frame
	await process_frame

	var arguments := OS.get_cmdline_user_args()
	var role := arguments[0] if not arguments.is_empty() else ""

	if role == "server":
		await _run_server()
	elif role == "client":
		await _run_client()
	else:
		push_error("Expected test role: server or client.")
		quit(2)

func _run_server() -> void:
	_check(NetSession.host(), "LAN server starts.")
	main_scene._add_network_player(1)

	var frames := 0
	while main_scene.players_container.get_child_count() < 2 and frames < 360:
		await process_frame
		frames += 1
	_check(main_scene.players_container.get_child_count() == 2, "A second client joins and is spawned.")

	if main_scene.players_container.get_child_count() != 2:
		_finish_server()
		return

	main_scene._start_run()
	_check(main_scene.active_mode == "arena", "Server starts Rush Arena.")
	for peer_id in main_scene.arena_progress.keys():
		var runner := main_scene.players_container.get_node_or_null(str(peer_id)) as RushPlayer
		if runner == null:
			continue
		for gate_index in range(main_scene.checkpoint_total):
			main_scene._on_checkpoint_entered(runner, gate_index)
	_check(not main_scene.activity_active, "Server completes the Arena match after both players finish.")
	_check(main_scene.arena_finish_times.size() == 2, "Server records both Arena finishers.")
	await create_timer(0.25).timeout

	main_scene._return_to_hub()
	await create_timer(0.25).timeout
	main_scene._start_race()
	frames = 0
	while main_scene.vehicles_container.get_child_count() < 2 and frames < 180:
		await process_frame
		frames += 1
	_check(main_scene.vehicles_container.get_child_count() == 2, "Server spawns one hover pod per player.")
	for peer_id in main_scene.race_progress.keys():
		var pod := main_scene.vehicles_container.get_node_or_null(str(peer_id)) as RushHoverPod
		if pod == null:
			continue
		for gate_index in range(main_scene.RACE_CHECKPOINT_TOTAL):
			main_scene._on_race_checkpoint_entered(pod, gate_index)
	_check(not main_scene.activity_active, "Server completes the hover-pod race after both players finish.")
	_check(main_scene.race_finish_times.size() == 2, "Server records both race finishers.")
	await create_timer(0.25).timeout

	main_scene._return_to_hub()
	await create_timer(0.25).timeout
	main_scene._start_goal_rush()
	await process_frame
	main_scene._on_goal_entered(main_scene.sports_ball, 0)
	_check(main_scene.sports_blue_score == 1, "Server records a valid Goal Rush score.")
	await create_timer(1.0).timeout
	_finish_server()

func _run_client() -> void:
	_check(NetSession.join("127.0.0.1"), "LAN client begins connecting.")
	var frames := 0
	while root.root.multiplayer.get_peers().is_empty() and frames < 360:
		await process_frame
		frames += 1
	_check(not root.multiplayer.get_peers().is_empty(), "Client connects to the host.")
	if root.multiplayer.get_peers().is_empty():
		_finish_client()
		return

	frames = 0
	while main_scene.active_mode != "arena" and frames < 360:
		await process_frame
		frames += 1
	_check(main_scene.active_mode == "arena", "Client receives the Arena match start.")
	frames = 0
	while main_scene.activity_active and frames < 360:
		await process_frame
		frames += 1
	_check(not main_scene.activity_active and main_scene.hud_label.text.contains("RUSH ARENA COMPLETE"), "Client receives the Arena result.")
	_check(main_scene.arena_progress.get(root.root.multiplayer.get_unique_id(), 0) == main_scene.checkpoint_total, "Client receives its Arena checkpoint progress.")

	frames = 0
	while main_scene.active_mode != "" and frames < 360:
		await process_frame
		frames += 1
	frames = 0
	while main_scene.active_mode != "race" and frames < 360:
		await process_frame
		frames += 1
	_check(main_scene.active_mode == "race", "Client receives the hover-pod race start.")
	frames = 0
	while main_scene.activity_active and frames < 360:
		await process_frame
		frames += 1
	_check(not main_scene.activity_active and main_scene.hud_label.text.contains("HOVER-POD CIRCUIT COMPLETE"), "Client receives the hover-pod race result.")
	_check(main_scene.race_progress.get(root.multiplayer.get_unique_id(), 0) == main_scene.RACE_CHECKPOINT_TOTAL, "Client receives its race gate progress.")

	frames = 0
	while main_scene.active_mode != "" and frames < 360:
		await process_frame
		frames += 1
	frames = 0
	while main_scene.active_mode != "sports" and frames < 360:
		await process_frame
		frames += 1
	_check(main_scene.active_mode == "sports", "Client receives the Goal Rush match start.")
	frames = 0
	while main_scene.sports_blue_score < 1 and frames < 360:
		await process_frame
		frames += 1
	_check(main_scene.sports_blue_score == 1, "Client receives the Goal Rush score update.")
	_finish_client()

func _finish_server() -> void:
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
	else:
		print("MULTIPLAYER_GAME_SMOKE_PASS: two-client Arena, hover-pod race, and Goal Rush state replication.")
	NetSession.leave()
	quit(1 if not failures.is_empty() else 0)

func _finish_client() -> void:
	if not failures.is_empty():
		for failure in failures:
			push_error(failure)
	else:
		print("MULTIPLAYER_CLIENT_SMOKE_PASS: Arena, race, and Goal Rush updates received.")
	NetSession.leave()
	quit(1 if not failures.is_empty() else 0)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures.append("FAIL: " + description)
