class_name WeatherSystem
extends Node
## Local weather/time controller. Rain reduces tyre grip and changes the
## environment; it is visual and physical, not just a settings label.

static var wetness := 0.0

var track: TrackBuilder
var target: Node3D
var weather := "clear"
var time_of_day := "day"
var rain: GPUParticles3D
var _rain_material: ParticleProcessMaterial

func configure(track_builder: TrackBuilder, new_weather: String, new_time: String, follow_target: Node3D) -> void:
	track = track_builder
	weather = new_weather
	time_of_day = new_time
	target = follow_target
	_apply_time()
	_apply_weather()

func _process(_delta: float) -> void:
	if rain and target and is_instance_valid(target):
		rain.global_position = target.global_position + Vector3.UP * 13.0

func _apply_time() -> void:
	if track == null or track.sun == null:
		return
	match time_of_day:
		"night":
			track.sun.rotation_degrees = Vector3(-24, 35, 0)
			track.sun.light_color = Color(0.45, 0.58, 0.9)
			track.sun.light_energy = 0.35
			if track.world_environment.environment:
				track.world_environment.environment.ambient_light_energy = 0.22
				track.world_environment.environment.tonemap_exposure = 0.82
		"sunset":
			track.sun.rotation_degrees = Vector3(-10, -38, 0)
			track.sun.light_color = Color(1.0, 0.42, 0.18)
			track.sun.light_energy = 1.1
			track.world_environment.environment.ambient_light_energy = 0.48
			track.world_environment.environment.tonemap_exposure = 1.0
		"sunrise":
			track.sun.rotation_degrees = Vector3(-15, 52, 0)
			track.sun.light_color = Color(1.0, 0.67, 0.42)
			track.sun.light_energy = 0.95
			track.world_environment.environment.ambient_light_energy = 0.52
		_: # day
			track.sun.rotation_degrees = Vector3(-52, -28, 0)
			track.sun.light_color = Color(1.0, 0.94, 0.85)
			track.sun.light_energy = 1.25
			track.world_environment.environment.ambient_light_energy = 0.65
			track.world_environment.environment.tonemap_exposure = 1.05

func _apply_weather() -> void:
	wetness = 1.0 if weather == "rain" else 0.0
	if track and track.world_environment and track.world_environment.environment:
		var environment := track.world_environment.environment
		environment.fog_enabled = weather == "rain" or track.data.environment == "mountain"
		if weather == "rain":
			environment.fog_density = 0.006
			environment.fog_light_color = Color(0.3, 0.35, 0.4)
			environment.ambient_light_energy *= 0.65
			track.sun.light_energy *= 0.45
			track.road_material.albedo_color = Color(0.025, 0.03, 0.038)
			track.road_material.roughness = 0.38
			track.road_material.metallic = 0.18
			_create_rain()
	elif weather == "cloudy":
		track.sun.light_energy *= 0.65
		track.world_environment.environment.ambient_light_energy *= 0.8
	else:
		track.road_material.albedo_color = Color(0.055, 0.058, 0.064)
		track.road_material.roughness = 0.92
		track.road_material.metallic = 0.02

func _create_rain() -> void:
	if rain:
		rain.queue_free()
	rain = GPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = {"low": 350, "medium": 700, "high": 1200, "ultra": 1800}.get(str(GameState.data["settings"].get("quality", "high")), 1000)
	rain.lifetime = 1.25
	rain.visibility_aabb = AABB(Vector3(-35, -15, -35), Vector3(70, 30, 70))
	_rain_material = ParticleProcessMaterial.new()
	_rain_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_material.emission_box_extents = Vector3(28, 0.5, 28)
	_rain_material.direction = Vector3(0, -1, 0)
	_rain_material.spread = 4.0
	_rain_material.initial_velocity_min = 17.0
	_rain_material.initial_velocity_max = 24.0
	_rain_material.gravity = Vector3(0, -9.8, 0)
	_rain_material.scale_min = 0.7
	_rain_material.scale_max = 1.2
	rain.process_material = _rain_material
	var drop := QuadMesh.new()
	drop.size = Vector2(0.025, 0.7)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.62, 0.76, 0.95, 0.48)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	drop.material = material
	rain.draw_pass_1 = drop
	add_child(rain)
	if target:
		rain.global_position = target.global_position + Vector3.UP * 13.0

func grip_multiplier() -> float:
	return 1.0 - wetness * 0.32