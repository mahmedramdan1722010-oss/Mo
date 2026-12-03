@tool
class_name UpgradeData
extends Resource

@export var id := "engine"
@export var display_name := "ENGINE"
@export_multiline var description := ""
@export var base_cost := 800
@export var cost_growth := 1.55
@export var max_level := 5
@export var effect_summary := ""

func cost_for_level(current_level: int, car_price: int) -> int:
	var vehicle_factor := 1.0 + float(car_price) / 35000.0
	return int(round(float(base_cost) * pow(cost_growth, current_level) * vehicle_factor / 50.0) * 50)

static func level_name(level: int) -> String:
	match clampi(level, 0, 4):
		0: return "STOCK"
		1: return "STREET"
		2: return "SPORT"
		3: return "PRO"
		4: return "MAX"
		_: return "MAX"