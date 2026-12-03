extends Node

func _ready() -> void:
	_run()

func _run() -> void:
	GameState.data["settings"]["quality"] = "low"
	for difficulty: String in ["easy", "normal", "hard", "pro"]:
		Engine.time_scale = 4.0
		GameState.next_race_config = {"track_id": "pro_circuit", "mode": "circuit", "difficulty": difficulty, "opponents": 1, "laps": 3, "weather": "clear", "time": "day"}
		var race: Node = load("res://scenes/racing/race.tscn").instantiate()
		add_child(race)
		await get_tree().process_frame
		var brain := AIDriver.new()
		race.player.add_child(brain)
		brain.setup(race.player, race.track, "pro", race)
		race.player.ai_controlled = true
		race.countdown = 0.05
		var waited := 0.0
		while waited < 9.0 and not race.results_shown:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		var opponent_id := ""
		for id: String in race.racers:
			if id != "player":
				opponent_id = id
		var opp: Dictionary = race.racers[opponent_id]
		var car: CarController = opp["node"]
		print("BALANCE %-6s opp_score=%.1f opp_speed=%.1f player_score=%.1f opp_cp=%d opp_lap=%d" % [difficulty, float(opp["score"]), car.linear_velocity.length() * 3.6, float(race.racers["player"]["score"]), int(opp["next_checkpoint"]), int(opp["lap"])])
		Engine.time_scale = 1.0
		race.queue_free()
		await get_tree().process_frame
	print("BALANCE PROBE DONE")
	get_tree().quit(0)
