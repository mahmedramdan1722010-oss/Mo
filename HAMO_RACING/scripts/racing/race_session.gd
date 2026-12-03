extends Node3D
## Complete race state machine: grid, countdown, checkpoints, laps, timing,
## positions, elimination, rewards and replay recording.

const CAR_SCENE := preload("res://scenes/vehicles/car.tscn")
const HUD_SCRIPT := preload("res://scripts/ui/hud.gd")
const PAUSE_SCRIPT := preload("res://scripts/ui/pause_menu.gd")
const RESULTS_SCRIPT := preload("res://scripts/ui/results_screen.gd")

var config := {}
var track_data: TrackData
var track: TrackBuilder
var player: CarController
var camera: ChaseCamera
var hud
var weather_system: WeatherSystem
var racers := {}
var racer_nodes := {}
var grid_slots := 1
var race_time := 0.0
var countdown := 3.999
var race_started := false
var race_finished := false
var results_shown := false
var total_laps := 3
var finished_count := 0
var player_overtakes := 0
var previous_player_position := 1
var elimination_timer := 30.0
var _position_timer := 0.0
var _finish_delay := -1.0
var _last_countdown_number := 4
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	config = GameState.next_race_config.duplicate(true)
	if config.is_empty():
		config = {"track_id": "city_gp", "mode": "circuit", "difficulty": "normal", "opponents": 5}
	track_data = TrackCatalog.get_track(str(config.get("track_id", "city_gp")))
	if track_data == null:
		track_data = TrackCatalog.first_track()
	total_laps = int(config.get("laps", track_data.default_laps))
	if str(config.get("mode", "circuit")) in ["sprint", "time_trial"] and not config.has("laps"):
		total_laps = 1 if str(config.get("mode")) == "sprint" else track_data.default_laps
	_rng.seed = hash("%s-%s-%d" % [track_data.id, str(config.get("mode", "circuit")), Time.get_ticks_msec()])
	track = TrackBuilder.new()
	track.name = "Track"
	add_child(track)
	track.build(track_data)
	track.checkpoint_entered.connect(_on_checkpoint_entered)
	track.set_quality(str(GameState.data["settings"].get("quality", "high")))
	_apply_quality()
	_spawn_grid()
	_create_weather()
	_create_camera_and_hud()
	Replay.begin(track_data.id, str(config.get("mode", "circuit")))
	for racer_id: String in racers:
		var state: Dictionary = racers[racer_id]
		Replay.register_car(racer_id, state["car_id"], state["name"], state["color"], state["wheel"], state["is_player"])
	_update_positions()
	previous_player_position = int(racers["player"]["position"])

func _apply_quality() -> void:
	var quality := str(GameState.data["settings"].get("quality", "high"))
	var viewport := get_viewport()
	viewport.scaling_3d_scale = {"low": 0.65, "medium": 0.8, "high": 1.0, "ultra": 1.0}.get(quality, 1.0)
	viewport.msaa_3d = Viewport.MSAA_DISABLED if quality == "low" else (Viewport.MSAA_2X if quality in ["medium", "high"] else Viewport.MSAA_4X)

func _spawn_grid() -> void:
	var mode := str(config.get("mode", "circuit"))
	var opponent_count := 0 if mode == "time_trial" else clampi(int(config.get("opponents", 5)), 0, 7)
	grid_slots = opponent_count + 1
	var player_car_id := GameState.selected_car_id()
	var player_state := GameState.get_car_state(player_car_id)
	_spawn_racer("player", player_car_id, str(GameState.data["profile"]["name"]), opponent_count, true, Color.html(str(player_state.get("paint", "d9081c"))), int(player_state.get("wheel", 0)))
	player = racers["player"]["node"]
	var ai_names := ["ZEIN", "NOVA", "OMAR", "LYLA", "KAI", "RANEEM", "ATLAS"]
	var available := _ai_car_ids(player_car_id)
	for i: int in opponent_count:
		var car_id: String = available[i % available.size()]
		_spawn_racer("ai_%d" % i, car_id, ai_names[i % ai_names.size()], opponent_count - i - 1, false, CarCatalog.get_car(car_id).paint_color, i % 4)
	for racer_id: String in racers:
		var state: Dictionary = racers[racer_id]
		state["next_checkpoint"] = 1
		state["lap"] = 0
		state["best_lap"] = 0.0
		state["lap_start"] = 0.0
		state["finished"] = false
		state["eliminated"] = false
		state["finish_time"] = 0.0
		state["position"] = 1
		state["score"] = 0.0

func _ai_car_ids(player_car_id: String) -> Array[String]:
	var player_car := CarCatalog.get_car(player_car_id)
	var target_pi := player_car.performance_index()
	var sorted := CarCatalog.all_cars().duplicate()
	sorted.sort_custom(func(a: CarData, b: CarData): return abs(a.performance_index() - target_pi) < abs(b.performance_index() - target_pi))
	var ids: Array[String] = []
	for car: CarData in sorted:
		if car.id != player_car_id:
			ids.append(car.id)
	if ids.is_empty():
		ids.append(player_car_id)
	return ids

func _spawn_racer(racer_id: String, car_id: String, driver_name: String, grid_index: int, is_player: bool, color: Color, wheel: int) -> void:
	var car := CAR_SCENE.instantiate() as CarController
	car.car_id = car_id
	car.racer_id = racer_id
	car.driver_name = driver_name
	car.is_player = is_player
	car.ai_controlled = not is_player
	car.night_mode = str(GameState.data["settings"].get("time", "day")) in ["night", "sunset"]
	car.collision_layer = 2
	car.collision_mask = 3
	add_child(car)
	car.track_builder = track
	# Grid slot 0 is the front of the grid; the last slot is the back. Higher grid
	# indices therefore sit further along the road, and the player starts last.
	var row := grid_index / 2
	var column := grid_index % 2
	var total_rows := int(ceil(float(grid_slots) / 2.0))
	var distance := 5.0 + float(total_rows - 1 - row) * 5.5
	var lateral := (-2.25 if column == 0 else 2.25)
	car.global_transform = track.transform_at_distance(distance, lateral)
	car.controls_enabled = false
	racers[racer_id] = {
		"node": car, "car_id": car_id, "name": driver_name, "color": color,
		"wheel": wheel, "is_player": is_player, "score": 0.0,
	}
	racer_nodes[racer_id] = car
	if not is_player:
		var ai := AIDriver.new()
		ai.name = "AIDriver"
		car.add_child(ai)
		ai.setup(car, track, str(config.get("difficulty", "normal")), self)

func _create_weather() -> void:
	weather_system = WeatherSystem.new()
	weather_system.name = "Weather"
	add_child(weather_system)
	weather_system.configure(track, str(config.get("weather", GameState.data["settings"].get("weather", "clear"))), str(config.get("time", GameState.data["settings"].get("time", "day"))), player)
	for racer_id: String in racer_nodes:
		(racer_nodes[racer_id] as CarController).weather_grip = weather_system.grip_multiplier()

func _create_camera_and_hud() -> void:
	camera = ChaseCamera.new()
	camera.name = "RaceCamera"
	camera.target = player
	add_child(camera)
	camera.global_position = track.transform_at_distance(0, 0).origin + Vector3.UP * 3.0
	camera.make_current()
	hud = HUD_SCRIPT.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self, player, track, camera)
	camera.camera_changed.connect(func(mode_name: String): hud.show_toast(mode_name))

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if race_started and not race_finished:
		Replay.capture(delta, race_time, racer_nodes)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if not race_started:
		countdown -= delta
		var number := ceili(countdown)
		if number != _last_countdown_number and number > 0:
			_last_countdown_number = number
			hud.show_countdown(str(number))
			Audio.play_ui()
		if countdown <= 0.0:
			race_started = true
			for racer_id: String in racers:
				(racers[racer_id]["node"] as CarController).controls_enabled = true
			hud.show_countdown("GO!")
			Audio.play_win()
		return
	if not race_finished:
		race_time += delta
		_update_race_logic(delta)
	elif _finish_delay > 0.0:
		_finish_delay -= delta
		if _finish_delay <= 0.0 and not results_shown:
			_show_results()

func _update_race_logic(delta: float) -> void:
	_position_timer -= delta
	if _position_timer <= 0.0:
		_position_timer = 0.2
		_update_positions()
	var mode := str(config.get("mode", "circuit"))
	if mode == "elimination":
		elimination_timer -= delta
		if elimination_timer <= 0.0:
			elimination_timer = 25.0
			_eliminate_last()
	var player_state: Dictionary = racers["player"]
	var offset := track.closest_offset(player.global_position)
	var tangent := track.tangent_at(offset)
	player_state["wrong_way"] = player.linear_velocity.dot(tangent) < -2.0 and player.speed_kmh > 10.0
	if not player_state["finished"]:
		var current_position := int(player_state["position"])
		if current_position < previous_player_position:
			var gained := previous_player_position - current_position
			player_overtakes += gained
			Replay.add_event(race_time, "overtake", "Player gained %d position(s)" % gained)
		previous_player_position = current_position
	hud.update_race(self)
	if Input.is_action_just_pressed("reset_vehicle") and player.controls_enabled:
		player.reset_to_track()

func _on_checkpoint_entered(body: Node, checkpoint_index: int) -> void:
	if not race_started or race_finished:
		return
	var racer_id := ""
	for id: String in racers:
		if racers[id]["node"] == body:
			racer_id = id
			break
	if racer_id.is_empty():
		return
	var state: Dictionary = racers[racer_id]
	if state["finished"] or state["eliminated"]:
		return
	var mode := str(config.get("mode", "circuit"))
	if not track_data.closed:
		if checkpoint_index == int(state["next_checkpoint"]):
			if checkpoint_index == track_data.checkpoints - 1:
				if float(state["best_lap"]) <= 0.0 or race_time < float(state["best_lap"]):
					state["best_lap"] = race_time
				_finish_racer(racer_id)
			else:
				state["next_checkpoint"] = checkpoint_index + 1
			if racer_id == "player":
				hud.show_toast("%s %d/%d" % [Localization.t("next_checkpoint"), checkpoint_index, track_data.checkpoints - 1])
		return
	if checkpoint_index == 0 and int(state["next_checkpoint"]) == 0:
		var lap_time := race_time - float(state["lap_start"])
		state["lap_start"] = race_time
		if float(state["best_lap"]) <= 0.0 or lap_time < float(state["best_lap"]):
			state["best_lap"] = lap_time
		state["lap"] = int(state["lap"]) + 1
		if int(state["lap"]) >= total_laps:
			_finish_racer(racer_id)
		else:
			state["next_checkpoint"] = 1
			if racer_id == "player":
				hud.show_toast("%s %d/%d" % [Localization.t("lap"), int(state["lap"]) + 1, total_laps])
				Audio.play_ui()
	elif checkpoint_index == int(state["next_checkpoint"]) and checkpoint_index > 0:
		state["next_checkpoint"] = checkpoint_index + 1
		if int(state["next_checkpoint"]) >= track_data.checkpoints:
			state["next_checkpoint"] = 0
		if racer_id == "player":
			hud.show_toast("%s %d/%d" % [Localization.t("next_checkpoint"), checkpoint_index, track_data.checkpoints - 1])

func _update_positions() -> void:
	var active: Array[String] = []
	for racer_id: String in racers:
		var state: Dictionary = racers[racer_id]
		if state["eliminated"]:
			continue
		if state["finished"]:
			state["score"] = 1.0e9 - float(state["finish_time"])
		else:
			var node := state["node"] as CarController
			var offset := track.closest_offset(node.global_position)
			state["score"] = float(state["lap"]) * track.track_length + offset
		active.append(racer_id)
	active.sort_custom(func(a: String, b: String): return float(racers[a]["score"]) > float(racers[b]["score"]))
	for i: int in active.size():
		racers[active[i]]["position"] = i + 1

func _finish_racer(racer_id: String) -> void:
	var state: Dictionary = racers[racer_id]
	if state["finished"]:
		return
	state["finished"] = true
	state["finish_time"] = race_time
	finished_count += 1
	state["position"] = finished_count
	Replay.add_event(race_time, "finish", "%s finished P%d" % [state["name"], finished_count])
	if racer_id == "player":
		race_finished = true
		player.ai_controlled = true
		player.set_ai_inputs(0, 0.5, 0)
		player.controls_enabled = true
		_finish_delay = 2.4
		if finished_count == 1:
			Audio.play_win()
	else:
		var ai_car := state["node"] as CarController
		var ai_brain := ai_car.get_node_or_null("AIDriver")
		if ai_brain:
			ai_brain.set_physics_process(false)
		ai_car.ai_controlled = true
		ai_car.controls_enabled = true
		ai_car.set_ai_inputs(0, 0.45, 0)
	_update_positions()

func _eliminate_last() -> void:
	_update_positions()
	var active: Array[String] = []
	for racer_id: String in racers:
		if not racers[racer_id]["finished"] and not racers[racer_id]["eliminated"]:
			active.append(racer_id)
	if active.size() <= 1:
		if active.size() == 1:
			_finish_racer(active[0])
		if not bool(racers["player"]["finished"]):
			_finish_racer("player")
		return
	active.sort_custom(func(a: String, b: String): return float(racers[a]["score"]) < float(racers[b]["score"]))
	var eliminated_id: String = active[0]
	if eliminated_id == "player":
		var state: Dictionary = racers["player"]
		var place := finished_count + active.size()
		state["eliminated"] = true
		_finish_racer("player")
		state["position"] = place
		Replay.add_event(race_time, "elimination", "Player eliminated in P%d" % place)
		hud.show_toast("ELIMINATED")
		return
	racers[eliminated_id]["eliminated"] = true
	var car := racers[eliminated_id]["node"] as CarController
	car.controls_enabled = false
	car.visible = false
	car.freeze = true
	hud.show_toast("%s ELIMINATED" % racers[eliminated_id]["name"])

func gap_to_player(racer_id: String) -> float:
	if not racers.has(racer_id) or not racers.has("player"):
		return 0.0
	return float(racers["player"]["score"]) - float(racers[racer_id]["score"])

func _show_results() -> void:
	if results_shown:
		return
	results_shown = true
	_update_positions()
	var state: Dictionary = racers["player"]
	var summary := {
		"position": int(state["position"]), "track_id": track_data.id,
		"track_name": track_data.display_name, "mode": str(config.get("mode", "circuit")),
		"difficulty": str(config.get("difficulty", "normal")),
		"time": float(state["finish_time"]), "best_lap": float(state["best_lap"]),
		"overtakes": player_overtakes, "drift_points": player.drift_score,
		"distance_km": player.distance_m / 1000.0,
		"event_id": str(config.get("event_id", "")),
		"target_position": int(config.get("target_position", 3)),
		"event_bonus": int(config.get("event_bonus", 0)),
		"championship_id": str(config.get("championship_id", "")),
		"championship_race_index": int(config.get("championship_race_index", 0)),
		"championship_final": bool(config.get("championship_final", false)),
		"championship_bonus": int(config.get("championship_bonus", 0)),
	}
	summary = GameState.award_race(summary)
	var results := RESULTS_SCRIPT.new()
	results.name = "Results"
	add_child(results)
	results.setup(summary, config)

func toggle_pause() -> void:
	if results_shown:
		return
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		var pause_menu := PAUSE_SCRIPT.new()
		pause_menu.name = "PauseMenu"
		add_child(pause_menu)
		pause_menu.setup(self)
	else:
		var pause_menu := get_node_or_null("PauseMenu")
		if pause_menu:
			pause_menu.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_cycle") and camera:
		camera.cycle_mode()
	elif event.is_action_pressed("toggle_hud") and hud:
		hud.toggle_visibility()

func format_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "--:--.---"
	var minutes := int(seconds) / 60
	var secs := int(seconds) % 60
	var millis := int(fmod(seconds, 1.0) * 1000.0)
	return "%02d:%02d.%03d" % [minutes, secs, millis]

func restart() -> void:
	get_tree().paused = false
	GameState.next_race_config = config.duplicate(true)
	var app = get_tree().root.get_node_or_null("App")
	if app:
		app.goto_race()

func quit_to_menu() -> void:
	get_tree().paused = false
	var app = get_tree().root.get_node_or_null("App")
	if app:
		app.goto_main_menu()