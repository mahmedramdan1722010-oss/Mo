class_name ChaseCamera
extends Camera3D
## Smooth, collision-safe chase camera with five gameplay/replay views.

signal camera_changed(mode_name: String)

const MODE_NAMES := ["CHASE", "CLOSE", "FAR", "CINEMATIC", "SIDE"]
const DISTANCES := [6.4, 4.5, 9.2, 7.5, 8.0]
const HEIGHTS := [2.7, 1.9, 4.2, 3.1, 2.2]

var target: Node3D
var mode := 0
var responsiveness := 6.5
var _cinematic_angle := 0.0
var _shake_seed := 0.0

func _ready() -> void:
	current = true
	far = 700.0
	near = 0.12
	fov = 66.0

func cycle_mode() -> void:
	mode = (mode + 1) % MODE_NAMES.size()
	camera_changed.emit(MODE_NAMES[mode])

func set_mode(value: int) -> void:
	mode = clampi(value, 0, MODE_NAMES.size() - 1)
	camera_changed.emit(MODE_NAMES[mode])

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var forward := -target.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var desired := Vector3.ZERO
	if mode == 3:
		_cinematic_angle += delta * 0.24
		var orbit: Vector3 = Vector3(sin(_cinematic_angle), 0, cos(_cinematic_angle)) * DISTANCES[mode]
		desired = target.global_position + orbit + Vector3.UP * HEIGHTS[mode]
	elif mode == 4:
		desired = target.global_position + target.global_transform.basis.x * 7.5 + Vector3.UP * 2.1 - forward * 1.2
	else:
		desired = target.global_position - forward * DISTANCES[mode] + Vector3.UP * HEIGHTS[mode]
	# Prevent the camera from crossing walls, barriers and terrain.
	var origin := target.global_position + Vector3.UP * 0.85
	var query := PhysicsRayQueryParameters3D.create(origin, desired, 1)
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		desired = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.22
	var blend := 1.0 - exp(-responsiveness * delta)
	global_position = global_position.lerp(desired, blend)
	var speed_ratio := 0.0
	var shake := 0.0
	if target is CarController:
		speed_ratio = clampf((target as CarController).speed_kmh / 320.0, 0.0, 1.0)
		shake = (target as CarController).camera_shake
	_shake_seed += delta * 39.0
	var shake_offset := Vector3(sin(_shake_seed * 2.1), cos(_shake_seed * 2.7), 0) * shake * 0.08
	var look_target := target.global_position + forward * lerpf(2.5, 7.0, speed_ratio) + Vector3.UP * 0.75
	look_at(look_target + shake_offset, Vector3.UP)
	fov = lerpf(fov, 65.0 + speed_ratio * 17.0, 1.0 - exp(-3.0 * delta))