@tool
class_name TrackData
extends Resource
## Data-driven circuit definition. Points are sampled by TrackBuilder.

@export var id := "city_gp"
@export var display_name := "CITY GRAND PRIX"
@export_multiline var description := ""
@export_enum("city", "highway", "mountain", "pro") var environment := "city"
@export var control_points := PackedVector3Array()
@export var road_width := 14.0
@export var default_laps := 3
@export var checkpoints := 10
@export var difficulty := 1
@export var unlock_level := 1
@export var closed := true
@export var elevation_amplitude := 0.0
@export var elevation_frequency := 0.008
@export var author_time := 90.0

func estimated_length() -> float:
	if control_points.size() < 2:
		return 0.0
	var length := 0.0
	for i: int in range(1, control_points.size()):
		length += control_points[i - 1].distance_to(control_points[i])
	if closed:
		length += control_points[-1].distance_to(control_points[0])
	return length