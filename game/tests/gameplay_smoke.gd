extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run_gameplay_smoke")

func _run_gameplay_smoke() -> void:
	set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath("/root"))
	var main_scene: Variant = load("res://scenes/main.tscn").instantiate()
	root.add_child(main_scene)
	await process_frame
	await process_frame

	_check(main_scene.players_container != null, "Players container is created.")
	_check(main_scene.vehicles_container != null, "Vehicles container is created.")
	_check(is_instance_valid(main_scene.sports_ball), "Goal Rush ball is created.")

	await main_scene._start_solo()
	_check(is_instance_valid(main_scene.player), "Solo player spawns in Rush Central.")

	main_scene._start_run()
	_check(main_scene.active_mode == "arena", "Rush Arena starts in solo mode.")
	for arena_gate in range(main_scene.checkpoint_total):
		main_scene._on_checkpoint_entered(main_scene.player, arena_gate)
	_check(not main_scene.activity_active, "Passing all ordered Arena checkpoints completes the course.")
	_check(main_scene.checkpoint_index == main_scene.checkpoint_total, "All Arena checkpoints are recorded.")

	await main_scene._start_race()
	_check(main_scene.active_mode == "race", "Rush Racing starts.")
	_check(is_instance_valid(main_scene.vehicle), "Solo hover pod spawns.")
	_check(main_scene.race_progress.get(1, -1) == 0, "Race progress initializes.")

	if is_instance_valid(main_scene.vehicle):
		for gate_index in range(main_scene.RACE_CHECKPOINT_TOTAL):
			main_scene._on_race_checkpoint_entered(main_scene.vehicle, gate_index)
	_check(not main_scene.activity_active, "Passing all ordered gates completes the solo circuit.")
	_check(main_scene.race_progress.get(1, 0) == main_scene.RACE_CHECKPOINT_TOTAL, "All five race gates are recorded.")

	await main_scene._start_goal_rush()
	_check(main_scene.active_mode == "sports", "Goal Rush starts.")
	_check(is_instance_valid(main_scene.player), "Sports player spawns.")
	_check(is_instance_valid(main_scene.sports_ball), "Sports ball remains available.")

	if is_instance_valid(main_scene.sports_ball):
		main_scene._on_goal_entered(main_scene.sports_ball, 0)
	_check(main_scene.sports_blue_score == 1, "A valid Blue goal increments the score.")
	_check(main_scene.sports_red_score == 0, "A Blue goal does not change the Red score.")

	main_scene._return_to_hub()
	_check(main_scene.active_mode.is_empty(), "Returning to Rush Central clears the activity.")
	_check(is_instance_valid(main_scene.player), "Returning to Rush Central retains the player.")

	if failures.is_empty():
		print("GAMEPLAY_SMOKE_PASS: hub, solo spawn, five-gate race, Goal Rush scoring, and hub return.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		failures.append("FAIL: " + description)
