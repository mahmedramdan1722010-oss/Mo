extends Node
## Records transforms (not video), so replay remains small and fully offline.

const SAMPLE_RATE := 20.0

var recording := {}
var _sample_accumulator := 0.0

func begin(track_id: String, mode: String) -> void:
	recording = {
		"track_id": track_id, "mode": mode, "duration": 0.0,
		"cars": {}, "frames": [], "events": [],
	}
	_sample_accumulator = 0.0

func register_car(racer_id: String, car_id: String, driver_name: String, color: Color, wheel: int, player: bool) -> void:
	if recording.is_empty():
		return
	recording["cars"][racer_id] = {
		"car_id": car_id, "name": driver_name, "color": color.to_html(false),
		"wheel": wheel, "player": player,
	}

func capture(delta: float, race_time: float, racer_nodes: Dictionary) -> void:
	if recording.is_empty():
		return
	_sample_accumulator += delta
	if _sample_accumulator < 1.0 / SAMPLE_RATE:
		return
	_sample_accumulator = fmod(_sample_accumulator, 1.0 / SAMPLE_RATE)
	var frame := {"t": race_time, "cars": {}}
	for racer_id: String in racer_nodes:
		var node := racer_nodes[racer_id] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var q := node.global_transform.basis.get_rotation_quaternion()
		frame["cars"][racer_id] = {
			"p": node.global_position,
			"q": Quaternion(q.x, q.y, q.z, q.w),
		}
	recording["frames"].append(frame)
	recording["duration"] = race_time

func add_event(race_time: float, kind: String, description: String) -> void:
	if recording.is_empty():
		return
	recording["events"].append({"t": race_time, "kind": kind, "description": description})

func has_replay() -> bool:
	return not recording.is_empty() and recording.get("frames", []).size() > 1

func clear() -> void:
	recording = {}

func sample_at(time_seconds: float) -> Dictionary:
	var frames: Array = recording.get("frames", [])
	if frames.is_empty():
		return {}
	var clamped := clampf(time_seconds, 0.0, float(recording.get("duration", 0.0)))
	var low := 0
	var high := frames.size() - 1
	while low <= high:
		var middle := (low + high) / 2
		if float(frames[middle]["t"]) < clamped:
			low = middle + 1
		else:
			high = middle - 1
	var next_index := clampi(low, 0, frames.size() - 1)
	var previous_index := clampi(next_index - 1, 0, frames.size() - 1)
	var a: Dictionary = frames[previous_index]
	var b: Dictionary = frames[next_index]
	var span := float(b["t"]) - float(a["t"])
	var weight := 0.0 if span <= 0.0001 else clampf((clamped - float(a["t"])) / span, 0.0, 1.0)
	var result := {}
	for racer_id: String in a["cars"]:
		if not b["cars"].has(racer_id):
			continue
		var car_a: Dictionary = a["cars"][racer_id]
		var car_b: Dictionary = b["cars"][racer_id]
		result[racer_id] = {
			"position": (car_a["p"] as Vector3).lerp(car_b["p"], weight),
			"quaternion": (car_a["q"] as Quaternion).slerp(car_b["q"], weight),
		}
	return result