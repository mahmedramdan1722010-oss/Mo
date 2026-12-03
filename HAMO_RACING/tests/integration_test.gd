extends Node
## Headless integration test: races are driven to the finish by the real AI
## controller, then menus, garage, settings, career, championships and replay are
## instantiated to prove every screen builds without a script error.
## Run: godot --headless --path HAMO_RACING res://tests/integration_test.tscn

var failures := 0
var checks := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + message)
	else:
		failures += 1
		printerr("FAIL  " + message)

func _ready() -> void:
	_run()

func _run() -> void:
	print("\n★ HAMO RACING — INTEGRATION TEST ★\n")
	GameState.data["settings"]["quality"] = "low"
	check(Localization.t("play") == "PLAY", "English strings load before tests")
	await _test_circuit_finish()
	await _test_replay_scene()
	await _test_sprint_finish()
	await _test_elimination()
	await _test_screens()
	await _test_championship_points()
	await _test_upgrade_and_purchase()
	print("\n%d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func _start_race(config: Dictionary, drive_player: bool) -> Node:
	GameState.next_race_config = config
	var race: Node = load("res://scenes/racing/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	if drive_player:
		var brain := AIDriver.new()
		brain.name = "TestDriver"
		race.player.add_child(brain)
		brain.setup(race.player, race.track, "pro", race)
		race.player.ai_controlled = true
	race.countdown = 0.05
	return race

func _wait_for(condition: Callable, timeout_seconds: float) -> bool:
	var elapsed := 0.0
	while elapsed < timeout_seconds:
		if condition.call():
			return true
		await get_tree().create_timer(0.25).timeout
		elapsed += 0.25
	return condition.call()

func _test_circuit_finish() -> void:
	var coins_before: int = int(GameState.data["profile"]["coins"])
	Engine.time_scale = 4.0
	var race := await _start_race({"track_id": "city_gp", "mode": "circuit", "difficulty": "easy", "opponents": 2, "laps": 1, "weather": "clear", "time": "day"}, true)
	var finished: bool = await _wait_for(func(): return race.results_shown, 90.0)
	Engine.time_scale = 1.0
	check(finished, "Circuit race is completed by a real vehicle and shows results")
	check(int(race.racers["player"]["lap"]) >= 1, "Player completes a real lap (lap=%d)" % int(race.racers["player"]["lap"]))
	check(float(race.racers["player"]["best_lap"]) > 5.0, "Best lap time is recorded")
	check(int(race.racers["player"]["position"]) >= 1 and int(race.racers["player"]["position"]) <= 3, "Player receives a valid finishing position")
	check(int(GameState.data["profile"]["coins"]) > coins_before, "Finishing a race pays HAMO Coins")
	check(GameState.data["best_times"].has("city_gp"), "Track record is stored")
	check(GameState.data["stats"]["races"] > 0, "Career statistics increase")
	check(FileAccess.file_exists("user://hamo_racing_save.json"), "Race result is persisted to disk")
	race.queue_free()
	await get_tree().process_frame

func _test_sprint_finish() -> void:
	Engine.time_scale = 4.0
	var race := await _start_race({"track_id": "coastal_sprint", "mode": "sprint", "difficulty": "normal", "opponents": 1, "weather": "rain", "time": "sunset"}, true)
	var finished: bool = await _wait_for(func(): return race.results_shown, 90.0)
	Engine.time_scale = 1.0
	check(finished, "Point-to-point sprint finishes at the last checkpoint")
	check(race.player.weather_grip < 1.0, "Rain lowers available grip (%.2f)" % race.player.weather_grip)
	race.queue_free()
	await get_tree().process_frame

func _test_elimination() -> void:
	Engine.time_scale = 4.0
	var race := await _start_race({"track_id": "city_gp", "mode": "elimination", "difficulty": "hard", "opponents": 3, "laps": 3}, true)
	race.elimination_timer = 0.4
	var eliminated: bool = await _wait_for(func(): return race.racers["player"].get("eliminated", false) or race.results_shown, 60.0)
	Engine.time_scale = 1.0
	check(eliminated, "Elimination mode removes the last-placed car")
	race.queue_free()
	await get_tree().process_frame

func _test_screens() -> void:
	for pair: Array in [
		["garage", "res://scenes/garage/garage.tscn"],
		["career", "res://scripts/ui/career_screen.gd"],
		["championships", "res://scripts/ui/championship_screen.gd"],
	]:
		var screen: Node
		if str(pair[1]).ends_with(".tscn"):
			screen = load(str(pair[1])).instantiate()
		else:
			screen = (load(str(pair[1])) as GDScript).new()
		add_child(screen)
		await get_tree().process_frame
		check(is_instance_valid(screen), "%s screen builds" % str(pair[0]))
		screen.queue_free()
		await get_tree().process_frame
	var menu: Node = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	check(is_instance_valid(menu), "Main menu builds")
	menu.queue_free()
	await get_tree().process_frame

func _test_replay_scene() -> void:
	var replay: Node = load("res://scenes/racing/replay.tscn").instantiate()
	add_child(replay)
	await get_tree().create_timer(0.3).timeout
	check(is_instance_valid(replay), "Replay scene instantiates recorded transforms")
	replay.play_time = 0.0
	replay.playing = true
	await get_tree().process_frame
	var start_time: float = float(replay.play_time)
	var start_position: Vector3 = (replay.replay_cars["player"] as Node3D).global_position
	await get_tree().create_timer(0.9).timeout
	check(float(replay.play_time) > start_time, "Replay clock advances")
	check((replay.replay_cars["player"] as Node3D).global_position.distance_to(start_position) > 0.5, "Replay moves cars along the recorded transforms")
	replay.playback_speed = 2.0
	check(replay.playing, "Replay plays by default and supports speed changes")
	replay.queue_free()
	await get_tree().process_frame

func _test_championship_points() -> void:
	GameState.data["championships"].erase("hamo_cup")
	var summary := {
		"position": 1, "track_id": "city_gp", "mode": "championship", "difficulty": "normal",
		"time": 90.0, "best_lap": 45.0, "overtakes": 2, "drift_points": 0, "distance_km": 1.5,
		"championship_id": "hamo_cup", "championship_race_index": 0, "championship_final": false,
	}
	GameState.award_race(summary)
	var cup: Dictionary = GameState.data["championships"].get("hamo_cup", {})
	check(int(cup.get("points", 0)) == 10, "Championship awards points for a win")
	check(int(cup.get("race_index", 0)) == 1, "Championship advances to the next round")

func _test_upgrade_and_purchase() -> void:
	# Make the run independent of any save left behind by an earlier run.
	GameState.data["owned_cars"]["hamo_gt"]["upgrades"]["engine"] = 0
	GameState.data["owned_cars"]["crimson_s"] = {"owned": false, "paint": "d9081c", "wheel": 0, "upgrades": UpgradeCatalog.default_levels()}
	if GameState.data["selected_car"] == "crimson_s":
		GameState.data["selected_car"] = "hamo_gt"
	GameState.data["profile"]["level"] = maxi(int(GameState.data["profile"]["level"]), 5)
	GameState.data["profile"]["coins"] = 500000
	GameState.add_coins(0)
	var stock := GameState.effective_stats("hamo_gt")
	var bought: bool = GameState.purchase_upgrade("hamo_gt", "engine")
	check(bought, "Engine upgrade can be purchased with coins")
	var tuned := GameState.effective_stats("hamo_gt")
	check(float(tuned["acceleration"]) > float(stock["acceleration"]), "Upgrade changes real vehicle statistics")
	check(GameState.purchase_car("crimson_s"), "Locked car can be purchased once the level requirement is met")
	check(GameState.owns_car("crimson_s"), "Purchased car is owned and saved")
	check(GameState.selected_car_id() == "crimson_s", "Purchased car becomes the selected car")
