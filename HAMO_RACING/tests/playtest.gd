extends Node
## Automated smoke playtest. Run with:
## godot --headless --path HAMO_RACING res://tests/playtest.tscn

var failures := 0

func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  " + message)
	else:
		failures += 1
		printerr("FAIL  " + message)

func _ready() -> void:
	_run()

func _run() -> void:
	print("\n★ HAMO RACING — HEADLESS PLAYTEST ★\n")
	GameState.data["settings"]["quality"] = "low"
	GameState.data["settings"]["weather"] = "clear"
	await _test_player_vehicle()
	await _test_ai_race()
	await _test_world_streaming()
	print("\nPlaytest failures: %d" % failures)
	get_tree().quit(1 if failures else 0)

func _load_race(config: Dictionary) -> Node:
	GameState.next_race_config = config
	var race: Node = load("res://scenes/racing/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	race.countdown = 0.05
	await get_tree().create_timer(0.5).timeout
	return race

func _test_player_vehicle() -> void:
	var race := await _load_race({"track_id": "city_gp", "mode": "time_trial", "difficulty": "normal", "opponents": 0, "laps": 1, "weather": "clear", "time": "day"})
	check(race.player != null, "Player vehicle spawns in time trial")
	check(race.racers.size() == 1, "Time trial has one real vehicle")
	Input.action_press("accelerate")
	var peak_speed := 0.0
	for i: int in 20:
		await get_tree().create_timer(0.2).timeout
		peak_speed = maxf(peak_speed, race.player.speed_kmh)
	Input.action_release("accelerate")
	check(peak_speed > 40.0, "Player accelerates under physics (peak %.1f km/h)" % peak_speed)
	check(race.player.global_position.y > 0.3, "Chassis rides on the suspension, not the road (y=%.2f)" % race.player.global_position.y)
	check(race.player.distance_m > 10.0, "Player travels real distance (%.1f m)" % race.player.distance_m)
	check(race.player.global_position.y > -3.0 and race.player.global_position.y < 8.0, "Player remains on the road/terrain")
	check(race.player.rpm_ratio > 0.1, "RPM telemetry responds")
	check(race.track.checkpoint_areas.size() == race.track_data.checkpoints, "Race creates physical checkpoint areas")
	race.queue_free()
	await get_tree().process_frame

func _test_ai_race() -> void:
	var race := await _load_race({"track_id": "city_gp", "mode": "circuit", "difficulty": "normal", "opponents": 2, "laps": 1, "weather": "clear", "time": "day"})
	check(race.racers.size() == 3, "Circuit spawns player and two AI vehicles")
	await get_tree().create_timer(13.0).timeout
	var ai_moved := 0
	var ai_progressed := 0
	for racer_id: String in ["ai_0", "ai_1"]:
		var car: CarController = race.racers[racer_id]["node"]
		if car.speed_kmh > 8.0 or car.distance_m > 25.0:
			ai_moved += 1
		if int(race.racers[racer_id]["next_checkpoint"]) > 1:
			ai_progressed += 1
	check(ai_moved == 2, "Both AI cars drive under vehicle physics")
	check(ai_progressed >= 1, "AI reaches real checkpoints")
	check(race.race_time > 12.0, "Race clock advances")
	check(Replay.recording.get("frames", []).size() > 20, "Replay records live race transforms")
	GameState.next_race_config = race.config.duplicate(true)
	race.queue_free()
	await get_tree().process_frame

func _test_world_streaming() -> void:
	GameState.world_spawn_zone = "city"
	var world: Node3D = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(1.0).timeout
	check(world.player != null, "Free-roam player vehicle spawns")
	check(world.chunks.size() >= 3, "Open-world chunks stream around player")
	check(world.zone_at(-520.0) == "highway", "Coastal highway region exists")
	check(world.zone_at(610.0) == "mountain", "Mountain region exists")
	world.player.global_position = Vector3(0, 2, -520.0)
	world._update_chunks(-520.0, true)
	await get_tree().create_timer(0.5).timeout
	check(world.chunks.has(-3), "Driving region loads the highway chunk")
	world.queue_free()
	await get_tree().process_frame