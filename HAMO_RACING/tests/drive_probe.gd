extends Node
## Manual diagnostic: logs the player's speed, position and gear every 0.5 s of a
## straight-line acceleration run, so real throttle response can be verified.
## Run: godot --headless --path HAMO_RACING res://tests/drive_probe.tscn

func _ready() -> void:
	_run()

func _run() -> void:
	GameState.data["settings"]["quality"] = "low"
	GameState.next_race_config = {
		"track_id": "city_gp", "mode": "time_trial", "difficulty": "normal",
		"opponents": 0, "laps": 1, "weather": "clear", "time": "day",
	}
	var race: Node = load("res://scenes/racing/race.tscn").instantiate()
	add_child(race)
	await get_tree().process_frame
	race.countdown = 0.05
	await get_tree().create_timer(0.3).timeout
	race.player.body_entered.connect(func(body: Node): print("HIT ", body.name, " class=", body.get_class(), " layer=", (body as CollisionObject3D).collision_layer if body is CollisionObject3D else -1))
	race.player.collision_impact.connect(func(strength: float): print("IMPACT %.2f" % strength))
	Input.action_press("accelerate")
	for i: int in 12:
		await get_tree().create_timer(0.5).timeout
		var car: CarController = race.player
		print("t=%.1fs speed=%.1f fwd=%.1f gear=%d pos=(%.1f, %.2f, %.1f) up=%.2f ang=%.1f" % [
			(i + 1) * 0.5, car.speed_kmh, car.forward_speed, car.gear,
			car.global_position.x, car.global_position.y, car.global_position.z,
			car.global_transform.basis.y.dot(Vector3.UP), car.angular_velocity.length()])
	Input.action_release("accelerate")
	print("PROBE DONE")
	get_tree().quit(0)
