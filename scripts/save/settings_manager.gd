class_name SettingsManager
extends RefCounted

const PATH := "user://microverse/settings.cfg"

static func load_settings() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return defaults()
	return {
		"music": config.get_value("audio", "music", 0.65),
		"effects": config.get_value("audio", "effects", 0.8),
		"quality": config.get_value("graphics", "quality", 1),
		"sensitivity": config.get_value("camera", "sensitivity", 1.0),
		"invert": config.get_value("camera", "invert", false),
		"speed": config.get_value("simulation", "speed", 1),
		"ui_scale": config.get_value("ui", "scale", 1.0),
		"reduced_motion": config.get_value("ui", "reduced_motion", false),
		"language": config.get_value("ui", "language", "en"),
		"autosave": config.get_value("save", "autosave", true)
	}

static func defaults() -> Dictionary:
	return {"music": 0.65, "effects": 0.8, "quality": 1, "sensitivity": 1.0,
		"invert": false, "speed": 1, "ui_scale": 1.0, "reduced_motion": false,
		"language": "en", "autosave": true}

static func save_settings(data: Dictionary) -> bool:
	var dir := DirAccess.open("user://")
	if dir != null:
		dir.make_dir_recursive("microverse")
	var config := ConfigFile.new()
	config.set_value("audio", "music", data["music"])
	config.set_value("audio", "effects", data["effects"])
	config.set_value("graphics", "quality", data["quality"])
	config.set_value("camera", "sensitivity", data["sensitivity"])
	config.set_value("camera", "invert", data["invert"])
	config.set_value("simulation", "speed", data["speed"])
	config.set_value("ui", "scale", data["ui_scale"])
	config.set_value("ui", "reduced_motion", data["reduced_motion"])
	config.set_value("ui", "language", data["language"])
	config.set_value("save", "autosave", data["autosave"])
	return config.save(PATH) == OK
