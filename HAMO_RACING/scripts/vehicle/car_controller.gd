class_name CarController
extends VehicleBody3D
## Arcade-simulation vehicle model built on Godot's raycast vehicle physics.
## The same physical controller is used by the player and AI; AI never teleports
## or receives impossible top speeds.

signal drift_scored(points: int)
signal collision_impact(strength: float)

@export var car_id := "hamo_gt"
@export var racer_id := "player"
@export var driver_name := "HAMO DRIVER"
@export var is_player := false
@export var ai_controlled := false
@export var night_mode := false

var car_data: CarData
var stats := {}
var controls_enabled := false
var ai_throttle := 0.0
var ai_brake := 0.0
var ai_steering := 0.0
var ai_handbrake := false
var throttle := 0.0
var brake_input := 0.0
var steer_input := 0.0
var handbrake := false
var speed_kmh := 0.0
var forward_speed := 0.0
var lateral_speed := 0.0
var rpm_ratio := 0.15
var gear := 1
var is_drifting := false
var drift_score := 0
var drift_bank := 0.0
var camera_shake := 0.0
var distance_m := 0.0
var weather_grip := 1.0
var ai_speed_factor := 1.0
var track_builder: Node = null

var _wheels: Array[VehicleWheel3D] = []
var _front_wheels: Array[VehicleWheel3D] = []
var _rear_wheels: Array[VehicleWheel3D] = []
var _wheel_pivots: Array[Node3D] = []
var _engine_player: AudioStreamPlayer3D
var _skid_player: AudioStreamPlayer3D
var _brake_material: StandardMaterial3D
var _last_position := Vector3.ZERO
var _last_collision_ms := 0
var _visual_root: Node3D

func _ready() -> void:
	_setup_vehicle()

func _setup_vehicle() -> void:
	car_data = CarCatalog.get_car(car_id)
	if car_data == null:
		car_data = CarCatalog.get_car("hamo_gt")
	if is_player:
		stats = GameState.effective_stats(car_data.id)
	else:
		stats = {
			"max_speed": car_data.max_speed_kmh, "acceleration": car_data.acceleration,
			"braking": car_data.braking, "handling": car_data.handling,
			"stability": car_data.stability, "grip": 1.0, "mass": car_data.mass_kg,
		}
	mass = float(stats.get("mass", 1350.0))
	center_of_mass_mode = VehicleBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.18, 0.03)
	contact_monitor = true
	max_contacts_reported = 5
	body_entered.connect(_on_body_entered)
	add_to_group("race_vehicles")
	set_meta("racer_id", racer_id)
	set_meta("car_id", car_data.id)
	var collision := CollisionShape3D.new()
	collision.name = "BodyCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.72, 0.72, 3.75) * car_data.model_scale
	collision.shape = shape
	collision.position = Vector3(0, 0.46, 0)
	add_child(collision)
	_visual_root = CarVisuals.build_body(car_data, _paint_color(), is_player, night_mode)
	add_child(_visual_root)
	_brake_material = _visual_root.get_meta("brake_material") as StandardMaterial3D
	_create_wheels()
	_create_audio()
	_last_position = global_position

func _paint_color() -> Color:
	if is_player:
		var html := str(GameState.get_car_state(car_data.id).get("paint", car_data.paint_color.to_html(false)))
		return Color.html(html)
	return car_data.paint_color

func wheel_style() -> int:
	if is_player:
		return int(GameState.get_car_state(car_data.id).get("wheel", 0))
	return 0

func _create_wheels() -> void:
	var radius := 0.36 * car_data.model_scale
	var width := 0.25
	var x := 0.84 * car_data.model_scale
	var front_z := -1.36 * car_data.model_scale
	var rear_z := 1.34 * car_data.model_scale
	var grip := float(stats.get("grip", 1.0))
	for spec: Dictionary in [
		{"name": "WheelFL", "pos": Vector3(-x, 0.0, front_z), "front": true},
		{"name": "WheelFR", "pos": Vector3(x, 0.0, front_z), "front": true},
		{"name": "WheelRL", "pos": Vector3(-x, 0.0, rear_z), "front": false},
		{"name": "WheelRR", "pos": Vector3(x, 0.0, rear_z), "front": false},
	]:
		var wheel := VehicleWheel3D.new()
		wheel.name = spec["name"]
		wheel.position = spec["pos"]
		wheel.wheel_radius = radius
		wheel.wheel_rest_length = 0.23
		wheel.wheel_friction_slip = 3.25 * grip
		wheel.wheel_roll_influence = 0.12
		wheel.suspension_travel = 0.18
		# Godot's raycast suspension force is stiffness * compression * mass, and it
		# is capped by suspension_max_force (6000 N by default). This project uses a
		# heavier gravity of 18 m/s^2, so both values must be raised or the chassis
		# sinks onto its bump stops and scrapes the road.
		wheel.suspension_stiffness = 78.0 + float(stats.get("stability", 7.0)) * 3.0
		wheel.suspension_max_force = mass * 9.0
		wheel.damping_compression = 6.4
		wheel.damping_relaxation = 7.2
		wheel.use_as_steering = bool(spec["front"])
		wheel.use_as_traction = not bool(spec["front"])
		add_child(wheel)
		_wheels.append(wheel)
		if bool(spec["front"]):
			_front_wheels.append(wheel)
		else:
			_rear_wheels.append(wheel)
		var pivot := CarVisuals.add_wheel_visual(wheel, wheel_style(), radius, width)
		_wheel_pivots.append(pivot)

func _create_audio() -> void:
	_engine_player = AudioStreamPlayer3D.new()
	_engine_player.name = "EngineAudio"
	_engine_player.stream = Audio.engine_stream()
	_engine_player.bus = "Engine"
	_engine_player.unit_size = 7.0
	_engine_player.max_distance = 95.0
	_engine_player.volume_db = -12.0
	add_child(_engine_player)
	_engine_player.play()
	_skid_player = AudioStreamPlayer3D.new()
	_skid_player.name = "TyreAudio"
	_skid_player.stream = Audio.skid_stream()
	_skid_player.bus = "SFX"
	_skid_player.unit_size = 5.0
	_skid_player.max_distance = 45.0
	_skid_player.volume_db = -30.0
	add_child(_skid_player)
	_skid_player.play()

func set_ai_inputs(new_throttle: float, new_brake: float, new_steering: float, new_handbrake: bool = false) -> void:
	ai_throttle = clampf(new_throttle, 0.0, 1.0)
	ai_brake = clampf(new_brake, 0.0, 1.0)
	ai_steering = clampf(new_steering, -1.0, 1.0)
	ai_handbrake = new_handbrake

func _physics_process(delta: float) -> void:
	if car_data == null:
		return
	_read_inputs(delta)
	_update_vehicle_physics(delta)
	_update_telemetry(delta)
	_update_audio_visuals()
	camera_shake = maxf(0.0, camera_shake - delta * 1.8)

func _read_inputs(delta: float) -> void:
	var target_throttle := 0.0
	var target_brake := 0.0
	var target_steering := 0.0
	var target_handbrake := false
	if controls_enabled:
		if ai_controlled:
			target_throttle = ai_throttle
			target_brake = ai_brake
			target_steering = ai_steering
			target_handbrake = ai_handbrake
		else:
			target_throttle = Input.get_action_strength("accelerate")
			target_brake = Input.get_action_strength("brake_reverse")
			target_steering = Input.get_axis("steer_right", "steer_left")
			target_handbrake = Input.is_action_pressed("handbrake")
		if not is_player and ai_controlled:
			target_throttle *= 1.0
	var assists := bool(GameState.data["settings"].get("assists", true)) if is_player else true
	var sensitivity := float(GameState.data["settings"].get("sensitivity", 1.0)) if is_player else 1.0
	throttle = move_toward(throttle, target_throttle, delta * 2.8)
	brake_input = move_toward(brake_input, target_brake, delta * 4.5)
	steer_input = move_toward(steer_input, target_steering * sensitivity, delta * (3.8 if assists else 2.8))
	handbrake = target_handbrake

func _update_vehicle_physics(_delta: float) -> void:
	var max_speed := float(stats.get("max_speed", 260.0)) * (ai_speed_factor if ai_controlled else 1.0)
	var speed_ratio := clampf(speed_kmh / maxf(max_speed, 1.0), 0.0, 1.2)
	var low_speed_steer := lerpf(0.56, 0.17, clampf(speed_kmh / 230.0, 0.0, 1.0))
	low_speed_steer *= clampf(float(stats.get("handling", 7.5)) / 7.5, 0.82, 1.18)
	for wheel: VehicleWheel3D in _front_wheels:
		wheel.steering = steer_input * low_speed_steer
	var acceleration := float(stats.get("acceleration", 7.5))
	# Force is shared by two driven wheels. This preserves car mass in handling.
	var force_per_wheel := mass * acceleration * 0.5
	var drive_factor := maxf(0.0, 1.0 - pow(speed_ratio, 1.35))
	if speed_ratio >= 1.0:
		drive_factor = 0.0
	var reverse := forward_speed < -1.0
	var wants_reverse := brake_input > 0.05 and forward_speed <= 1.0
	var engine_force := 0.0
	var service_brake := 0.0
	# VehicleBody3D pushes along local +Z for a positive engine force, while the
	# car model and all gameplay code treat local -Z as forward, so the sign is
	# inverted here instead of mirroring every mesh.
	if wants_reverse:
		engine_force = force_per_wheel * 0.52 * brake_input * maxf(0.0, 1.0 - absf(forward_speed) / 24.0)
		gear = -1
	elif brake_input > 0.05 and forward_speed > 1.0:
		service_brake = brake_input * (36.0 + float(stats.get("braking", 8.0)) * 2.8)
	else:
		engine_force = -throttle * force_per_wheel * drive_factor
		if reverse:
			service_brake = brake_input * 25.0
	if handbrake:
		service_brake = maxf(service_brake, 24.0)
	for wheel: VehicleWheel3D in _wheels:
		wheel.engine_force = engine_force if wheel.use_as_traction else 0.0
		wheel.brake = service_brake
	var rear_grip := 3.25 * float(stats.get("grip", 1.0)) * weather_grip
	for wheel: VehicleWheel3D in _rear_wheels:
		wheel.wheel_friction_slip = rear_grip * (0.42 if handbrake else 1.0)
	for wheel: VehicleWheel3D in _front_wheels:
		wheel.wheel_friction_slip = 3.25 * float(stats.get("grip", 1.0)) * weather_grip
	# Aero downforce and a gentle anti-roll torque improve stability without
	# making the vehicle feel like it is glued to the road.
	var velocity_ms := linear_velocity.length()
	if velocity_ms > 3.0:
		var downforce := minf(velocity_ms * velocity_ms * 0.055, mass * 4.5)
		downforce *= clampf(float(stats.get("stability", 7.5)) / 8.0, 0.75, 1.3)
		apply_central_force(-global_transform.basis.y * downforce)
		var local_angular := global_transform.basis.inverse() * angular_velocity
		apply_torque(-global_transform.basis.x * local_angular.x * mass * 0.08)
	if is_drifting and controls_enabled:
		drift_bank += absf(lateral_speed) * get_physics_process_delta_time() * 8.0

func _update_telemetry(delta: float) -> void:
	forward_speed = -global_transform.basis.z.dot(linear_velocity)
	lateral_speed = global_transform.basis.x.dot(linear_velocity)
	speed_kmh = linear_velocity.length() * 3.6
	if absf(forward_speed) > 0.3:
		distance_m += global_position.distance_to(_last_position)
	_last_position = global_position
	var slip_angle := absf(atan2(lateral_speed, absf(forward_speed) + 0.5))
	is_drifting = speed_kmh > 32.0 and slip_angle > 0.17 and (handbrake or absf(steer_input) > 0.45)
	if not is_drifting and drift_bank >= 100.0:
		var scored := int(drift_bank)
		drift_score += scored
		drift_scored.emit(scored)
		drift_bank = 0.0
	elif not is_drifting:
		drift_bank = maxf(0.0, drift_bank - delta * 30.0)
	if gear >= 1:
		var ratio := clampf(speed_kmh / maxf(float(stats.get("max_speed", 260.0)), 1.0), 0.0, 0.999)
		var gear_position := ratio * 6.0
		gear = clampi(int(gear_position) + 1, 1, 6)
		var in_gear := fmod(gear_position, 1.0)
		rpm_ratio = lerpf(0.28, 0.96, in_gear) + throttle * 0.08
		if speed_kmh < 2.0:
			rpm_ratio = 0.16 + throttle * 0.48
	elif gear == -1:
		rpm_ratio = clampf(absf(forward_speed) / 24.0, 0.18, 0.8)
	rpm_ratio = clampf(rpm_ratio, 0.1, 1.0)
	# VehicleWheel3D already receives the solved steering and roll transform from
	# the physics server, so wheel meshes parented to it follow the suspension
	# without any extra visual rotation (which would double the steering angle).

func _update_audio_visuals() -> void:
	Audio.update_engine(_engine_player, rpm_ratio, throttle if controls_enabled else 0.0, car_data.engine_pitch)
	var skid_target := -30.0
	if is_drifting or (handbrake and speed_kmh > 15.0):
		skid_target = -8.0
	_skid_player.volume_db = move_toward(_skid_player.volume_db, skid_target, 1.5)
	_skid_player.pitch_scale = lerpf(0.8, 1.25, clampf(speed_kmh / 180.0, 0.0, 1.0))
	if _brake_material:
		_brake_material.emission_energy_multiplier = 4.5 if brake_input > 0.1 or handbrake else 1.6

func _on_body_entered(body: Node) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_collision_ms < 250:
		return
	_last_collision_ms = now
	var relative_speed := linear_velocity.length()
	if body is RigidBody3D:
		relative_speed = (linear_velocity - (body as RigidBody3D).linear_velocity).length()
	var strength := clampf(relative_speed / 28.0, 0.1, 1.0)
	camera_shake = maxf(camera_shake, strength)
	collision_impact.emit(strength)
	Audio.play_collision(strength)
	if is_player and bool(GameState.data["settings"].get("vibration", true)):
		Input.vibrate_handheld(int(lerpf(20.0, 90.0, strength)))

func reset_to_track() -> void:
	if track_builder == null or not track_builder.has_method("closest_transform"):
		return
	var reset_transform: Transform3D = track_builder.call("closest_transform", global_position)
	global_transform = reset_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	throttle = 0.0
	brake_input = 0.0
	steer_input = 0.0
	camera_shake = 0.5

func speed_in_unit() -> int:
	if str(GameState.data["settings"].get("unit", "kmh")) == "mph" and is_player:
		return int(round(speed_kmh * 0.621371))
	return int(round(speed_kmh))

func speed_unit_text() -> String:
	return "MPH" if str(GameState.data["settings"].get("unit", "kmh")) == "mph" and is_player else Localization.t("speed")