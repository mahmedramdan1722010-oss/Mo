class_name UpgradeCatalog
extends RefCounted

const PATHS: Array[String] = [
	"res://resources/upgrades/engine.tres",
	"res://resources/upgrades/turbo.tres",
	"res://resources/upgrades/brakes.tres",
	"res://resources/upgrades/tires.tres",
	"res://resources/upgrades/suspension.tres",
	"res://resources/upgrades/transmission.tres",
	"res://resources/upgrades/aerodynamics.tres",
]
const IDS: Array[String] = ["engine", "turbo", "brakes", "tires", "suspension", "transmission", "aerodynamics"]

static var _cache: Array[UpgradeData] = []

static func all_upgrades() -> Array[UpgradeData]:
	if _cache.is_empty():
		for path: String in PATHS:
			var upgrade := load(path) as UpgradeData
			if upgrade:
				_cache.append(upgrade)
	return _cache

static func get_upgrade(id: String) -> UpgradeData:
	for upgrade: UpgradeData in all_upgrades():
		if upgrade.id == id:
			return upgrade
	return null

static func default_levels() -> Dictionary:
	var result := {}
	for id: String in IDS:
		result[id] = 0
	return result