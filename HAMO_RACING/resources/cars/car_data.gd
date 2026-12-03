@tool
class_name CarData
extends Resource
## Data-driven definition for an original HAMO vehicle.

@export var id := "hamo_gt"
@export var display_name := "HAMO GT"
@export_enum("Sport", "Supercar", "Hypercar", "Muscle", "Performance", "Racing") var category := "Sport"
@export_multiline var description := "Balanced original sports car."
@export var price := 0
@export var unlock_level := 1
@export var horsepower := 320
@export var max_speed_kmh := 265.0
@export var acceleration := 7.2
@export var braking := 8.0
@export var handling := 7.4
@export var stability := 7.0
@export var mass_kg := 1320.0
@export var drag := 0.34
@export var engine_pitch := 1.0
@export var paint_color := Color(0.82, 0.025, 0.07, 1.0)
@export var secondary_color := Color(0.035, 0.035, 0.045, 1.0)
@export_enum("coupe", "roadster", "muscle", "hyper", "prototype") var body_style := "coupe"
@export var model_scale := 1.0

func performance_index() -> int:
	var speed_score := clampf(max_speed_kmh / 3.6, 0.0, 100.0)
	var accel_score := clampf(acceleration * 9.0, 0.0, 100.0)
	var handling_score := clampf(handling * 10.0, 0.0, 100.0)
	return int(round(speed_score * 0.42 + accel_score * 0.33 + handling_score * 0.25))

func to_dictionary() -> Dictionary:
	return {
		"id": id, "name": display_name, "category": category, "price": price,
		"unlock_level": unlock_level, "horsepower": horsepower,
		"max_speed": max_speed_kmh, "acceleration": acceleration,
		"braking": braking, "handling": handling, "stability": stability,
		"mass": mass_kg, "performance_index": performance_index(),
	}