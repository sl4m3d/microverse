class_name SaveManager
extends RefCounted

const Config = preload("res://scripts/core/config.gd")

static func _base() -> String:
	return "user://microverse/saves"

static func save_world(slot: String, data: Dictionary) -> bool:
	var dir := DirAccess.open("user://")
	if dir == null:
		return false
	dir.make_dir_recursive("microverse/saves")
	data["save_version"] = Config.SAVE_VERSION
	data["updated_at"] = Time.get_datetime_string_from_system()
	var path: String = "%s/%s.json" % [_base(), slot.validate_filename()]
	var json_text: String = JSON.stringify(data, "\t")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(json_text)
	file.close()
	var backup := FileAccess.open(path + ".backup", FileAccess.WRITE)
	if backup != null:
		backup.store_string(json_text)
		backup.close()
	return true

static func load_world(slot: String) -> Dictionary:
	var path: String = "%s/%s.json" % [_base(), slot.validate_filename()]
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed := JSON.new()
	if parsed.parse(file.get_as_text()) != OK:
		file.close()
		return {}
	file.close()
	var data: Variant = parsed.data
	if not data is Dictionary:
		return {}
	if int(data.get("save_version", 0)) != Config.SAVE_VERSION:
		return {}
	return data

static func delete_world(slot: String) -> bool:
	var path: String = "%s/%s.json" % [_base(), slot.validate_filename()]
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return true

static func list_slots() -> Array:
	var dir := DirAccess.open(_base())
	if dir == null:
		return []
	var slots: Array = []
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.ends_with(".json"):
			slots.append(name.trim_suffix(".json"))
		name = dir.get_next()
	dir.list_dir_end()
	slots.sort()
	return slots
