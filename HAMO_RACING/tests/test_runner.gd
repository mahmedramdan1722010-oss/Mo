extends Node
## Headless logic tests. Run:
## godot --headless --path HAMO_RACING res://tests/test_runner.tscn

var checks := 0
var failures := 0

func _ready() -> void:
	_run()

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS  " + message)
	else:
		failures += 1
		printerr("FAIL  " + message)

func _run() -> void:
	print("\n★ HAMO RACING — LOGIC TEST SUITE ★\n")
	_test_catalogs()
	_test_upgrades_and_progression()
	_test_tracks()
	_test_save_system()
	_test_replay()
	_test_localization_and_input()
	print("\n%d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func _test_catalogs() -> void:
	var cars := CarCatalog.all_cars()
	check(cars.size() == 10, "Exactly 10 original cars are registered")
	var ids := {}
	for car: CarData in cars:
		check(not ids.has(car.id), "Unique car id: " + car.id)
		ids[car.id] = true
		check(car.max_speed_kmh >= 250.0 and car.max_speed_kmh <= 400.0, car.id + " top speed is plausible")
		check(car.performance_index() > 0, car.id + " performance index is computed")
		check(ResourceLoader.exists("res://resources/cars/" + car.id + ".tres"), car.id + " resource exists")
	check(CarCatalog.get_car("missing") == null, "Unknown car lookup returns null")

func _test_upgrades_and_progression() -> void:
	var levels := UpgradeCatalog.default_levels()
	check(levels.size() == 7, "Seven independent upgrade systems")
	for id: String in UpgradeCatalog.IDS:
		check(levels[id] == 0, id + " starts at stock level")
		check(UpgradeCatalog.get_upgrade(id) != null, id + " resource loads")
	var stock := GameState.effective_stats("hamo_gt")
	check(float(stock["max_speed"]) >= 265.0, "Starter car effective speed is valid")
	check(int(stock["horsepower"]) >= 320, "Starter car effective power is valid")
	var original_coins := int(GameState.data["profile"]["coins"])
	var reward := GameState.calculate_reward(1, "normal", "circuit")
	check(reward == 1400, "Race reward uses position/difficulty/mode")
	check(GameState.calculate_reward(1, "pro", "championship") > reward, "Harder championship pays more")
	check(int(GameState.data["profile"]["coins"]) == original_coins, "Reward calculation has no side effects")
	check(GameState.xp_to_next() >= 500, "XP curve is valid")

func _test_tracks() -> void:
	var tracks := TrackCatalog.all_tracks()
	check(tracks.size() == 4, "Four track resources are registered")
	for data: TrackData in tracks:
		check(data.control_points.size() >= 5, data.id + " has a real 3D spline")
		check(data.estimated_length() > 400.0, data.id + " has meaningful length")
		check(data.checkpoints >= 6, data.id + " has checkpoint coverage")
	var track: TrackBuilder = TrackBuilder.new()
	add_child(track)
	track.build(TrackCatalog.get_track("city_gp"))
	check(track.track_length > 500.0, "Built track has baked road length")
	check(track.checkpoint_areas.size() == track.data.checkpoints, "Checkpoint Area3D nodes are created")
	check(track.minimap_points.size() > 20, "Minimap uses actual track samples")
	var start := track.transform_at_distance(5.0, 0.0)
	check(start.origin.y > 0.5 and start.origin.y < 2.0, "Grid transform sits above the road")
	check(track.tangent_at(20.0).length() > 0.99, "Track tangent is normalized")
	track.queue_free()

func _test_save_system() -> void:
	var save: Node = (load("res://scripts/systems/save_system.gd") as GDScript).new()
	save.save_path = "user://hamo_test_save.json"
	save.backup_path = "user://hamo_test_save.bak"
	save.temp_path = "user://hamo_test_save.tmp"
	save.reset_save()
	check(save.save_game({"coins": 42, "name": "TEST"}), "Atomic save writes a document")
	check(save.load_game().get("coins", 0) == 42, "Saved payload round-trips")
	check(save.save_game({"coins": 43, "name": "TEST"}), "Second save rotates backup")
	var corrupt := FileAccess.open(save.save_path, FileAccess.WRITE)
	corrupt.store_string("{broken json")
	corrupt.close()
	var recovered: Dictionary = save.load_game()
	check(recovered.get("coins", 0) == 42, "Corrupt primary recovers valid backup")
	check(save.recovered_from_backup, "Recovery is reported honestly")
	save.reset_save()
	save.free()

func _test_replay() -> void:
	Replay.begin("city_gp", "circuit")
	Replay.recording["duration"] = 1.0
	Replay.recording["frames"] = [
		{"t": 0.0, "cars": {"player": {"p": Vector3.ZERO, "q": Quaternion.IDENTITY}}},
		{"t": 1.0, "cars": {"player": {"p": Vector3(10, 0, 0), "q": Quaternion.IDENTITY}}},
	]
	var sample := Replay.sample_at(0.5)
	check(sample.has("player"), "Replay sample contains registered car")
	check(sample["player"]["position"].distance_to(Vector3(5, 0, 0)) < 0.01, "Replay interpolates transforms")
	check(Replay.sample_at(99.0)["player"]["position"].distance_to(Vector3(10, 0, 0)) < 0.01, "Replay clamps to final frame")
	Replay.clear()

func _test_localization_and_input() -> void:
	check(Localization.t("play") == "PLAY", "English localization loads")
	Localization.set_language("ar")
	check(Localization.t("play") == "العب", "Arabic localization loads")
	check(Localization.is_rtl(), "Arabic uses RTL layout")
	Localization.set_language("en")
	for action: String in ["accelerate", "brake_reverse", "steer_left", "steer_right", "handbrake", "camera_cycle", "pause"]:
		check(InputMap.has_action(action), "Input action exists: " + action)