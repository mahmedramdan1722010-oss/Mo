extends Node
## Persistent player profile, garage, economy, settings and progression.
## All values are local and every mutation that matters is saved.

signal coins_changed(value: int)
signal profile_changed
signal garage_changed(car_id: String)
signal settings_changed
signal toast_requested(message: String)
signal level_up(new_level: int)

const DEFAULT_DATA := {
	"profile": {"name": "HAMO DRIVER", "level": 1, "xp": 0, "coins": 8000},
	"selected_car": "hamo_gt",
	"owned_cars": {},
	"best_times": {},
	"career_completed": [],
	"championships": {},
	"achievements": {},
	"daily": {"date": "", "completed": false, "progress": 0},
	"stats": {"races": 0, "wins": 0, "podiums": 0, "distance_km": 0.0, "overtakes": 0, "drift_points": 0},
	"settings": {
		"quality": "high", "master": 0.9, "music": 0.55, "engine": 0.8, "sfx": 0.8,
		"touch": "auto", "touch_scale": 1.0, "touch_left_handed": false,
		"sensitivity": 1.0, "assists": true, "vibration": true,
		"unit": "kmh", "fps": 60, "language": "en", "weather": "clear", "time": "day",
	},
}

var data: Dictionary = {}
var next_race_config: Dictionary = {}
var last_race_summary: Dictionary = {}
var active_championship: Dictionary = {}
var garage_mode := "garage"
var world_spawn_zone := "city"
var save_notice := ""

func _ready() -> void:
	load_or_create()
	SaveSystem.recovery_performed.connect(func(message: String): save_notice = message)
	apply_settings()

func load_or_create() -> void:
	var loaded := SaveSystem.load_game()
	data = DEFAULT_DATA.duplicate(true)
	_ensure_car_state("hamo_gt")["owned"] = true
	if loaded.is_empty():
		data["selected_car"] = "hamo_gt"
	else:
		_merge(data, loaded)
		_sanitize()
	Localization.set_language(str(data["settings"].get("language", "en")))
	if SaveSystem.recovered_from_backup:
		save_notice = Localization.t("save_recovered")

func _sanitize() -> void:
	var profile: Dictionary = data["profile"]
	profile["name"] = str(profile.get("name", "HAMO DRIVER")).substr(0, 18).strip_edges()
	if str(profile["name"]).is_empty():
		profile["name"] = "HAMO DRIVER"
	profile["level"] = clampi(int(profile.get("level", 1)), 1, 100)
	profile["xp"] = maxi(0, int(profile.get("xp", 0)))
	profile["coins"] = maxi(0, int(profile.get("coins", 0)))
	if not data["owned_cars"] is Dictionary:
		data["owned_cars"] = {}
	for car_id: String in data["owned_cars"].keys():
		if not CarCatalog.has_car(car_id):
			data["owned_cars"].erase(car_id)
			continue
		_ensure_car_state(car_id)
	_ensure_car_state("hamo_gt")["owned"] = true
	if not owns_car(str(data.get("selected_car", "hamo_gt"))):
		data["selected_car"] = "hamo_gt"
	var settings: Dictionary = data["settings"]
	settings["quality"] = str(settings.get("quality", "high"))
	if not settings["quality"] in ["low", "medium", "high", "ultra"]:
		settings["quality"] = "high"
	for key: String in ["master", "music", "engine", "sfx"]:
		settings[key] = clampf(float(settings.get(key, 0.8)), 0.0, 1.0)
	settings["sensitivity"] = clampf(float(settings.get("sensitivity", 1.0)), 0.5, 1.8)
	settings["touch_scale"] = clampf(float(settings.get("touch_scale", 1.0)), 0.75, 1.35)
	settings["fps"] = 30 if int(settings.get("fps", 60)) == 30 else 60
	settings["unit"] = "mph" if str(settings.get("unit", "kmh")) == "mph" else "kmh"
	if not str(settings.get("language", "en")) in Localization.LANGUAGES:
		settings["language"] = "en"

func _merge(target: Dictionary, source: Dictionary) -> void:
	for key: Variant in source:
		if target.has(key) and target[key] is Dictionary and source[key] is Dictionary:
			_merge(target[key], source[key])
		else:
			target[key] = source[key]

func _ensure_car_state(car_id: String) -> Dictionary:
	if not data["owned_cars"].has(car_id):
		data["owned_cars"][car_id] = {
			"owned": false, "paint": "d9081c", "wheel": 0,
			"upgrades": UpgradeCatalog.default_levels(),
		}
	var state: Dictionary = data["owned_cars"][car_id]
	state["owned"] = bool(state.get("owned", false))
	state["wheel"] = clampi(int(state.get("wheel", 0)), 0, 3)
	state["paint"] = str(state.get("paint", "d9081c"))
	if not state.get("upgrades", {}) is Dictionary:
		state["upgrades"] = UpgradeCatalog.default_levels()
	for upgrade_id: String in UpgradeCatalog.IDS:
		state["upgrades"][upgrade_id] = clampi(int(state["upgrades"].get(upgrade_id, 0)), 0, 4)
	return state

func save() -> bool:
	return SaveSystem.save_game(data)

func owns_car(car_id: String) -> bool:
	return data["owned_cars"].has(car_id) and bool(data["owned_cars"][car_id].get("owned", false))

func get_car_state(car_id: String) -> Dictionary:
	return _ensure_car_state(car_id)

func selected_car_id() -> String:
	return str(data.get("selected_car", "hamo_gt"))

func selected_car() -> CarData:
	return CarCatalog.get_car(selected_car_id())

func select_car(car_id: String) -> bool:
	if not owns_car(car_id):
		return false
	data["selected_car"] = car_id
	save()
	garage_changed.emit(car_id)
	return true

func purchase_car(car_id: String) -> bool:
	var car := CarCatalog.get_car(car_id)
	if car == null:
		return false
	if owns_car(car_id):
		return select_car(car_id)
	if int(data["profile"]["level"]) < car.unlock_level:
		toast_requested.emit("%s %d" % [Localization.t("unlock_level"), car.unlock_level])
		return false
	if not spend_coins(car.price):
		toast_requested.emit(Localization.t("not_enough_coins"))
		return false
	var state := _ensure_car_state(car_id)
	state["owned"] = true
	state["paint"] = car.paint_color.to_html(false)
	data["selected_car"] = car_id
	_unlock_achievement("collector")
	save()
	garage_changed.emit(car_id)
	toast_requested.emit(Localization.t("purchase_complete"))
	return true

func set_car_paint(car_id: String, color: Color) -> void:
	if not owns_car(car_id):
		return
	_ensure_car_state(car_id)["paint"] = color.to_html(false)
	save()
	garage_changed.emit(car_id)

func set_car_wheel(car_id: String, wheel_index: int) -> void:
	if not owns_car(car_id):
		return
	_ensure_car_state(car_id)["wheel"] = clampi(wheel_index, 0, 3)
	save()
	garage_changed.emit(car_id)

func get_upgrade_level(car_id: String, upgrade_id: String) -> int:
	return int(_ensure_car_state(car_id)["upgrades"].get(upgrade_id, 0))

func upgrade_cost(car_id: String, upgrade_id: String) -> int:
	var car := CarCatalog.get_car(car_id)
	var upgrade := UpgradeCatalog.get_upgrade(upgrade_id)
	if car == null or upgrade == null:
		return 0
	return upgrade.cost_for_level(get_upgrade_level(car_id, upgrade_id), car.price)

func purchase_upgrade(car_id: String, upgrade_id: String) -> bool:
	if not owns_car(car_id) or not upgrade_id in UpgradeCatalog.IDS:
		return false
	var level := get_upgrade_level(car_id, upgrade_id)
	if level >= 4:
		return false
	var cost := upgrade_cost(car_id, upgrade_id)
	if not spend_coins(cost):
		toast_requested.emit(Localization.t("not_enough_coins"))
		return false
	_ensure_car_state(car_id)["upgrades"][upgrade_id] = level + 1
	_unlock_achievement("tuner")
	save()
	garage_changed.emit(car_id)
	toast_requested.emit(Localization.t("upgrade_complete"))
	return true

func effective_stats(car_id: String) -> Dictionary:
	var car := CarCatalog.get_car(car_id)
	if car == null:
		return {}
	var engine := get_upgrade_level(car_id, "engine")
	var turbo := get_upgrade_level(car_id, "turbo")
	var brakes := get_upgrade_level(car_id, "brakes")
	var tires := get_upgrade_level(car_id, "tires")
	var suspension := get_upgrade_level(car_id, "suspension")
	var transmission := get_upgrade_level(car_id, "transmission")
	var aero := get_upgrade_level(car_id, "aerodynamics")
	return {
		"max_speed": car.max_speed_kmh * (1.0 + engine * 0.015 + transmission * 0.01),
		"acceleration": car.acceleration * (1.0 + engine * 0.04 + turbo * 0.06 + transmission * 0.03),
		"braking": car.braking * (1.0 + brakes * 0.08),
		"handling": car.handling * (1.0 + tires * 0.025 + aero * 0.02),
		"stability": car.stability * (1.0 + suspension * 0.06 + aero * 0.04),
		"grip": 1.0 + tires * 0.05,
		"mass": car.mass_kg,
		"horsepower": int(round(car.horsepower * (1.0 + engine * 0.055 + turbo * 0.065))),
	}

func add_coins(amount: int) -> void:
	data["profile"]["coins"] = maxi(0, int(data["profile"]["coins"]) + amount)
	coins_changed.emit(int(data["profile"]["coins"]))

func spend_coins(amount: int) -> bool:
	if amount < 0 or int(data["profile"]["coins"]) < amount:
		return false
	data["profile"]["coins"] = int(data["profile"]["coins"]) - amount
	coins_changed.emit(int(data["profile"]["coins"]))
	return true

func xp_to_next() -> int:
	return 500 + (int(data["profile"]["level"]) - 1) * 350

func add_xp(amount: int) -> void:
	data["profile"]["xp"] = int(data["profile"]["xp"]) + maxi(0, amount)
	while int(data["profile"]["xp"]) >= xp_to_next() and int(data["profile"]["level"]) < 100:
		data["profile"]["xp"] = int(data["profile"]["xp"]) - xp_to_next()
		data["profile"]["level"] = int(data["profile"]["level"]) + 1
		add_coins(250 * int(data["profile"]["level"]))
		level_up.emit(int(data["profile"]["level"]))
	profile_changed.emit()

func calculate_reward(position: int, difficulty: String, mode: String) -> int:
	const PLACES := [1400, 1050, 800, 620, 480, 360, 260, 180]
	const DIFFICULTY := {"easy": 0.8, "normal": 1.0, "hard": 1.25, "pro": 1.55}
	const MODE := {"circuit": 1.0, "sprint": 0.85, "time_trial": 0.65, "elimination": 1.15, "championship": 1.2}
	var base: int = PLACES[clampi(position - 1, 0, PLACES.size() - 1)]
	return int(round(base * float(DIFFICULTY.get(difficulty, 1.0)) * float(MODE.get(mode, 1.0))))

func award_race(summary: Dictionary) -> Dictionary:
	var position := int(summary.get("position", 8))
	var difficulty := str(summary.get("difficulty", "normal"))
	var mode := str(summary.get("mode", "circuit"))
	var reward := calculate_reward(position, difficulty, mode)
	var xp_reward := 100 + (9 - clampi(position, 1, 8)) * 35
	if bool(summary.get("new_record", false)):
		reward += 400
		xp_reward += 150
	add_coins(reward)
	add_xp(xp_reward)
	var stats: Dictionary = data["stats"]
	stats["races"] = int(stats.get("races", 0)) + 1
	if position == 1:
		stats["wins"] = int(stats.get("wins", 0)) + 1
		_unlock_achievement("first_win")
	if position <= 3:
		stats["podiums"] = int(stats.get("podiums", 0)) + 1
	stats["overtakes"] = int(stats.get("overtakes", 0)) + int(summary.get("overtakes", 0))
	stats["drift_points"] = int(stats.get("drift_points", 0)) + int(summary.get("drift_points", 0))
	stats["distance_km"] = float(stats.get("distance_km", 0.0)) + float(summary.get("distance_km", 0.0))
	var track_id := str(summary.get("track_id", ""))
	var best_lap := float(summary.get("best_lap", 0.0))
	var new_record := false
	if not track_id.is_empty() and best_lap > 0.0:
		var old := float(data["best_times"].get(track_id, 0.0))
		if old <= 0.0 or best_lap < old:
			data["best_times"][track_id] = best_lap
			new_record = true
	var event_id := str(summary.get("event_id", ""))
	if not event_id.is_empty() and position <= int(summary.get("target_position", 3)):
		if not event_id in data["career_completed"]:
			data["career_completed"].append(event_id)
			reward += int(summary.get("event_bonus", 0))
			add_coins(int(summary.get("event_bonus", 0)))
	var championship_id := str(summary.get("championship_id", ""))
	if not championship_id.is_empty():
		var championship: Dictionary = data["championships"].get(championship_id, {"race_index": 0, "points": 0, "history": [], "completed": false})
		const POINTS := [10, 8, 6, 5, 4, 3, 2, 1]
		championship["points"] = int(championship.get("points", 0)) + POINTS[clampi(position - 1, 0, 7)]
		championship["race_index"] = maxi(int(championship.get("race_index", 0)), int(summary.get("championship_race_index", 0)) + 1)
		championship["history"].append({"track": track_id, "position": position, "time": best_lap})
		if bool(summary.get("championship_final", false)):
			championship["completed"] = true
			var championship_bonus := int(summary.get("championship_bonus", 0))
			reward += championship_bonus
			add_coins(championship_bonus)
			summary["championship_bonus"] = championship_bonus
		data["championships"][championship_id] = championship
	_update_daily(summary)
	_unlock_achievement("first_race")
	if int(stats.get("wins", 0)) >= 10:
		_unlock_achievement("champion")
	summary["reward"] = reward
	summary["xp_reward"] = xp_reward
	summary["new_record"] = new_record
	last_race_summary = summary.duplicate(true)
	save()
	profile_changed.emit()
	return summary

func _unlock_achievement(id: String) -> void:
	if bool(data["achievements"].get(id, false)):
		return
	data["achievements"][id] = true
	var reward: int = {"first_race": 200, "first_win": 1000, "collector": 500, "tuner": 300, "champion": 2500}.get(id, 100)
	add_coins(reward)
	toast_requested.emit("ACHIEVEMENT: %s  +%d HC" % [id.replace("_", " ").to_upper(), reward])

func get_daily_challenge() -> Dictionary:
	var today := Time.get_date_string_from_system(false)
	if str(data["daily"].get("date", "")) != today:
		data["daily"] = {"date": today, "completed": false, "progress": 0, "type": _daily_type(today)}
		save()
	return data["daily"]

func _daily_type(date_text: String) -> String:
	return ["finish_race", "top_three", "drift_points"][abs(hash(date_text)) % 3]

func _update_daily(summary: Dictionary) -> void:
	var daily := get_daily_challenge()
	if bool(daily.get("completed", false)):
		return
	match str(daily.get("type", "finish_race")):
		"finish_race": daily["progress"] = 1
		"top_three": daily["progress"] = 1 if int(summary.get("position", 8)) <= 3 else 0
		"drift_points": daily["progress"] = mini(1500, int(daily.get("progress", 0)) + int(summary.get("drift_points", 0)))
	var target := 1500 if str(daily.get("type", "")) == "drift_points" else 1
	if int(daily.get("progress", 0)) >= target:
		daily["completed"] = true
		add_coins(750)
		toast_requested.emit("DAILY CHALLENGE  +750 HC")

func career_unlocked(event_index: int) -> bool:
	if event_index <= 0:
		return true
	return data["career_completed"].size() >= event_index

func apply_settings() -> void:
	if data.is_empty():
		return
	var settings: Dictionary = data["settings"]
	Localization.set_language(str(settings.get("language", "en")))
	Engine.max_fps = int(settings.get("fps", 60))
	for bus_name: String in ["Master", "Engine", "Music", "SFX"]:
		var bus := AudioServer.get_bus_index(bus_name)
		if bus >= 0:
			var key := "master" if bus_name == "Master" else bus_name.to_lower()
			var volume := float(settings.get(key, 0.8))
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
			AudioServer.set_bus_mute(bus, volume <= 0.001)
	settings_changed.emit()

func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	_sanitize()
	apply_settings()
	save()

func set_player_name(value: String) -> void:
	data["profile"]["name"] = value.strip_edges().substr(0, 18)
	if str(data["profile"]["name"]).is_empty():
		data["profile"]["name"] = "HAMO DRIVER"
	save()
	profile_changed.emit()

func reset_all_progress() -> void:
	SaveSystem.reset_save()
	data = DEFAULT_DATA.duplicate(true)
	_ensure_car_state("hamo_gt")["owned"] = true
	data["selected_car"] = "hamo_gt"
	apply_settings()
	save()
	profile_changed.emit()
	garage_changed.emit("hamo_gt")