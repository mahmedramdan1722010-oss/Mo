extends Node

func _ready() -> void:
	_run()

func _run() -> void:
	GameState.data["settings"]["quality"] = "low"
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(0.5).timeout
	var player: CarController = world.player
	print("WORLD spawn=%.1f chunks=%d nodes=%d" % [player.global_position.z, (world.chunks as Dictionary).size(), world.get_child_count()])
	var space := get_viewport().world_3d.direct_space_state
	for distance: float in [400.0, 900.0, 1600.0, 2600.0, 4200.0]:
		var z: float = float(world._spawn_z("highway")) - distance
		var x: float = float(world.road_center(z))
		var y: float = float(world.road_height(z))
		player.global_position = Vector3(x, y + 2.0, z)
		player.linear_velocity = Vector3.ZERO
		await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
		var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 6, 0), player.global_position + Vector3(0, -12, 0))
		var hit: Dictionary = space.intersect_ray(query)
		print("WORLD z=%.0f center=%.1f ground=%s chunks=%d nodes=%d zone=%s" % [z, x, str(hit.get("position", "MISS")), (world.chunks as Dictionary).size(), world.get_child_count(), str(world.zone_at(z))])
	await get_tree().create_timer(0.5).timeout
	print("WORLD final chunks=%d nodes=%d" % [(world.chunks as Dictionary).size(), world.get_child_count()])
	world.queue_free()
	print("WORLD PROBE DONE")
	get_tree().quit(0)
