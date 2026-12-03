class_name AIDriver
extends Node
## Fair path-following AI using the same CarController physics as the player.
## Difficulty changes anticipation and consistency, not vehicle mass or grip.

const DIFFICULTY := {
	"easy": {"speed": 0.84, "look": 0.88, "brake": 1.16, "reaction": 0.32, "line": 0.75},
	"normal": {"speed": 0.92, "look": 1.0, "brake": 1.04, "reaction": 0.18, "line": 0.55},
	"hard": {"speed": 0.98, "look": 1.08, "brake": 0.96, "reaction": 0.1, "line": 0.38},
	"pro": {"speed": 1.02, "look": 1.15, "brake": 0.9, "reaction": 0.055, "line": 0.25},
}

var car: CarController
var track: TrackBuilder
var race_session
var difficulty := "normal"
var lane_offset := 0.0
var target_lane := 0.0
var _think_timer := 0.0
var _reaction_timer := 0.0
var _stuck_timer := 0.0
var _avoid_timer := 0.0
var _throttle := 0.0
var _brake := 0.0
var _steering := 0.0
var _rubberband := 0.0

func setup(vehicle: CarController, track_builder: TrackBuilder, level: String, session: Node = null) -> void:
	car = vehicle
	track = track_builder
	difficulty = level if DIFFICULTY.has(level) else "normal"
	race_session = session
	process_physics_priority = -10

func _physics_process(delta: float) -> void:
	if car == null or track == null or not car.controls_enabled:
		return
	_think_timer -= delta
	_reaction_timer -= delta
	_avoid_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.08
		_update_plan()
	if _avoid_timer <= 0.0:
		_avoid_timer = 0.35
		_update_traffic_avoidance()
	if _reaction_timer <= 0.0:
		_reaction_timer = float(DIFFICULTY[difficulty]["reaction"])
		_update_controls()
	car.set_ai_inputs(_throttle, _brake, _steering, false)
	_update_recovery(delta)

func _update_plan() -> void:
	var speed_factor := float(DIFFICULTY[difficulty]["speed"])
	# Tiny, bounded race craft adjustment only; never a large speed cheat.
	_rubberband = 0.0
	if race_session and race_session.has_method("gap_to_player"):
		var gap := float(race_session.gap_to_player(car.racer_id))
		_rubberband = clampf(gap / 5000.0, -0.02, 0.02)
	car.ai_speed_factor = speed_factor + _rubberband
	lane_offset = move_toward(lane_offset, target_lane, 0.12)

func _update_controls() -> void:
	var offset := track.closest_offset(car.global_position)
	var speed_ms := car.speed_kmh / 3.6
	var look_base := 9.0 + speed_ms * 0.34
	var look_distance := look_base * float(DIFFICULTY[difficulty]["look"])
	var target_transform := track.transform_at_distance(offset + look_distance, lane_offset)
	var local_target := car.global_transform.affine_inverse() * target_transform.origin
	var steering_angle := atan2(local_target.x, maxf(0.5, -local_target.z))
	_steering = clampf(-steering_angle * 1.85, -1.0, 1.0)
	var near_tangent := track.tangent_at(offset)
	var far_tangent := track.tangent_at(offset + look_distance * 1.5)
	var bend := acos(clampf(near_tangent.dot(far_tangent), -1.0, 1.0))
	var bend_factor := clampf(bend / 1.1, 0.0, 1.0)
	var max_corner_speed := lerpf(car.stats.get("max_speed", 260.0), 62.0, pow(bend_factor, 1.25))
	var difficulty_speed := max_corner_speed * float(DIFFICULTY[difficulty]["speed"])
	# Early braking is the main difficulty distinction; all cars obey the same grip.
	var braking_bias := float(DIFFICULTY[difficulty]["brake"])
	if car.speed_kmh > difficulty_speed * braking_bias + 6.0:
		_brake = clampf((car.speed_kmh - difficulty_speed) / 42.0, 0.25, 1.0)
		_throttle = 0.0
	else:
		_brake = 0.0
		_throttle = clampf((difficulty_speed - car.speed_kmh) / 24.0 + 0.25, 0.15, 1.0)
	if absf(local_target.x) > 6.0 and car.speed_kmh > 80.0:
		_brake = maxf(_brake, 0.35)
		_throttle = minf(_throttle, 0.35)

func _update_traffic_avoidance() -> void:
	var nearest_distance := 18.0
	var avoid_side := 0.0
	var my_forward := -car.global_transform.basis.z
	for other: Node in get_tree().get_nodes_in_group("race_vehicles"):
		if other == car or not other is CarController:
			continue
		var other_car := other as CarController
		var delta: Vector3 = other_car.global_position - car.global_position
		var ahead := delta.dot(my_forward)
		var lateral := delta.dot(car.global_transform.basis.x)
		if ahead > 0.0 and ahead < nearest_distance and absf(lateral) < 3.2:
			nearest_distance = ahead
			avoid_side = -signf(lateral) if absf(lateral) > 0.25 else (-1.0 if randf() > 0.5 else 1.0)
	if nearest_distance < 17.0:
		# Stay within the road's usable width and commit to the chosen side.
		target_lane = clampf(avoid_side * (track.data.road_width * 0.29), -track.data.road_width * 0.32, track.data.road_width * 0.32)
		_avoid_timer = 0.7
	else:
		target_lane = move_toward(target_lane, 0.0, 0.5)

func _update_recovery(delta: float) -> void:
	if car.speed_kmh < 2.0 and car.controls_enabled:
		_stuck_timer += delta
	else:
		_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)
	var offset := track.closest_offset(car.global_position)
	var nearest := track.transform_at_distance(offset).origin
	var off_track := Vector2(car.global_position.x - nearest.x, car.global_position.z - nearest.z).length()
	var upside_down := car.global_transform.basis.y.dot(Vector3.UP) < 0.15
	if _stuck_timer > 4.0 or off_track > 28.0 or upside_down:
		car.reset_to_track()
		_stuck_timer = 0.0
		target_lane = 0.0