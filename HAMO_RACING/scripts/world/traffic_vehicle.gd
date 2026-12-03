class_name TrafficVehicle
extends AnimatableBody3D
## Lightweight ambient traffic. It follows the real streamed road geometry and
## has collision; it is not a decorative sprite or a fake background loop.

var world
var direction := 1.0
var lane := 0.0
var speed := 20.0
var travel_z := 0.0
var car_id := "hamo_gt"

func setup(world_manager: Node, start_z: float, new_direction: float, new_lane: float, id: String) -> void:
	world = world_manager
	travel_z = start_z
	direction = new_direction
	lane = new_lane
	car_id = id
	speed = randf_range(15.0, 24.0)

func _ready() -> void:
	sync_to_physics = true
	collision_layer = 2
	collision_mask = 3
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.2, 4.0)
	collision.shape = box
	collision.position.y = 0.7
	add_child(collision)
	var car_data := CarCatalog.get_car(car_id)
	if car_data == null:
		car_data = CarCatalog.get_car("hamo_gt")
	var visual := CarVisuals.build_body(car_data, car_data.paint_color, false, false)
	add_child(visual)
	if world != null:
		_update_transform()

func _physics_process(delta: float) -> void:
	if world == null:
		return
	travel_z += direction * speed * delta
	var player: Node3D = world.player
	if player:
		if travel_z > player.global_position.z + 600.0:
			travel_z = player.global_position.z - 600.0
		elif travel_z < player.global_position.z - 600.0:
			travel_z = player.global_position.z + 600.0
	_update_transform()

func _update_transform() -> void:
	if world == null:
		return
	var x: float = world.road_center(travel_z) + lane
	var y: float = world.road_height(travel_z) + 0.55
	global_position = Vector3(x, y, travel_z)
	rotation.y = 0.0 if direction < 0.0 else PI
	# Match the road's slope while avoiding expensive wheel raycasts for traffic.
	var ahead: float = world.road_height(travel_z + direction * 2.0)
	rotation.x = atan2(y - ahead, 2.0) * direction