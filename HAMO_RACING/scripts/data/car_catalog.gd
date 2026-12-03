class_name CarCatalog
extends RefCounted
## Export-safe catalog. Explicit paths are used instead of directory scanning so
## all cars remain available in packed Android/iOS/desktop exports.

const CAR_PATHS: Array[String] = [
	"res://resources/cars/hamo_gt.tres",
	"res://resources/cars/sand_fox.tres",
	"res://resources/cars/crimson_s.tres",
	"res://resources/cars/atlas_v8.tres",
	"res://resources/cars/nova_rs.tres",
	"res://resources/cars/mirage_x.tres",
	"res://resources/cars/pharaoh_p.tres",
	"res://resources/cars/falcon_xr.tres",
	"res://resources/cars/dune_v8.tres",
	"res://resources/cars/apex_one.tres",
]

static var _cache: Array[CarData] = []

static func all_cars() -> Array[CarData]:
	if _cache.is_empty():
		for path: String in CAR_PATHS:
			var car := load(path) as CarData
			if car != null:
				_cache.append(car)
			else:
				push_error("Missing car resource: " + path)
	return _cache

static func get_car(id: String) -> CarData:
	for car: CarData in all_cars():
		if car.id == id:
			return car
	return null

static func has_car(id: String) -> bool:
	return get_car(id) != null