class_name TrackCatalog
extends RefCounted

const TRACK_PATHS: Array[String] = [
	"res://resources/tracks/city_gp.tres",
	"res://resources/tracks/mountain_pass.tres",
	"res://resources/tracks/pro_circuit.tres",
	"res://resources/tracks/coastal_sprint.tres",
]

static var _cache: Array[TrackData] = []

static func all_tracks() -> Array[TrackData]:
	if _cache.is_empty():
		for path: String in TRACK_PATHS:
			var track := load(path) as TrackData
			if track != null:
				_cache.append(track)
			else:
				push_error("Missing track resource: " + path)
	return _cache

static func get_track(id: String) -> TrackData:
	for track: TrackData in all_tracks():
		if track.id == id:
			return track
	return null

static func first_track() -> TrackData:
	return all_tracks()[0]