extends Node
## Versioned local save with checksum, atomic writes and a rolling backup.
## No account, network service or cloud dependency is used.

signal recovery_performed(message: String)

const SAVE_PATH := "user://hamo_racing_save.json"
const BACKUP_PATH := "user://hamo_racing_save.bak"
const TEMP_PATH := "user://hamo_racing_save.tmp"
const SAVE_VERSION := 1

var recovered_from_backup := false
var last_error := ""
var save_path := SAVE_PATH
var backup_path := BACKUP_PATH
var temp_path := TEMP_PATH

func save_game(payload: Dictionary) -> bool:
	var document := {
		"format": "HAMO_RACING_SAVE",
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(true),
		"payload": payload,
	}
	document["checksum"] = _checksum(payload)
	var text := JSON.stringify(document, "\t")
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		last_error = "Cannot open temporary save: %s" % error_string(FileAccess.get_open_error())
		return false
	file.store_string(text)
	file.flush()
	file.close()
	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		var backup_result := DirAccess.rename_absolute(save_path, backup_path)
		if backup_result != OK:
			last_error = "Cannot rotate backup (%s)" % error_string(backup_result)
			return false
	var result := DirAccess.rename_absolute(temp_path, save_path)
	if result != OK:
		last_error = "Cannot commit save (%s)" % error_string(result)
		return false
	last_error = ""
	return true

func load_game() -> Dictionary:
	recovered_from_backup = false
	var primary := _read_document(save_path)
	if not primary.is_empty():
		return primary
	var backup := _read_document(backup_path)
	if not backup.is_empty():
		recovered_from_backup = true
		recovery_performed.emit("A valid backup save was restored.")
		return backup
	return {}

func _read_document(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		last_error = "Save is not valid JSON."
		return {}
	if parsed.get("format", "") != "HAMO_RACING_SAVE":
		last_error = "Unknown save format."
		return {}
	if int(parsed.get("version", 0)) > SAVE_VERSION:
		last_error = "Save was created by a newer game version."
		return {}
	var payload: Variant = parsed.get("payload", {})
	if not payload is Dictionary:
		last_error = "Save payload is invalid."
		return {}
	if str(parsed.get("checksum", "")) != _checksum(payload):
		last_error = "Save checksum mismatch."
		return {}
	return payload

func _checksum(payload: Dictionary) -> String:
	return str(JSON.stringify(_canonical(payload), "", true).sha256_text())

func _canonical(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key: Variant in value:
			result[key] = _canonical(value[key])
		return result
	if value is Array:
		var result := []
		for item: Variant in value:
			result.append(_canonical(item))
		return result
	if value is float:
		if is_equal_approx(value, round(value)) and absf(value) < 1.0e12:
			return int(round(value))
		return snappedf(value, 0.000001)
	return value

func reset_save() -> void:
	for path: String in [save_path, backup_path, temp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	last_error = ""
	recovered_from_backup = false