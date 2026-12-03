class_name HamoMinimap
extends Control
## Track minimap drawn from the real baked track spline and live racer positions.

var track: TrackBuilder
var session

func _draw() -> void:
	if track == null or track.minimap_points.size() < 2:
		return
	var bounds := Rect2(track.minimap_points[0], Vector2.ZERO)
	for point: Vector2 in track.minimap_points:
		bounds = bounds.expand(point)
	var available := size - Vector2(16, 16)
	var scale_factor := minf(available.x / maxf(bounds.size.x, 1.0), available.y / maxf(bounds.size.y, 1.0))
	var offset := size * 0.5 - bounds.get_center() * scale_factor
	var points := PackedVector2Array()
	for point: Vector2 in track.minimap_points:
		points.append(point * scale_factor + offset)
	if track.data.closed:
		points.append(points[0])
	draw_polyline(points, Color(0.08, 0.08, 0.09, 0.9), 7.0, true)
	draw_polyline(points, Color(0.82, 0.84, 0.88, 0.95), 2.0, true)
	if session == null:
		return
	for racer_id: String in session.racers:
		var state: Dictionary = session.racers[racer_id]
		var car := state["node"] as CarController
		if not is_instance_valid(car) or state["eliminated"]:
			continue
		var world_point := Vector2(car.global_position.x, car.global_position.z)
		var map_point := world_point * scale_factor + offset
		var color := UIStyle.RED if racer_id == "player" else Color(0.96, 0.75, 0.1)
		draw_circle(map_point, 4.0 if racer_id == "player" else 3.0, color)
