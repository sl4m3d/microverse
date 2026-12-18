extends SceneTree

const WorldGenerator = preload("res://scripts/world/world_generator.gd")
const SaveManager = preload("res://scripts/save/save_manager.gd")
const SettingsManager = preload("res://scripts/save/settings_manager.gd")

var failures: Array = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_world_generation()
	_check_save_settings()
	print("MICROVERSE TESTS: %d failure(s)" % failures.size())
	for failure in failures:
		print("FAIL: " + str(failure))
	quit(1 if failures.size() else 0)

func _check_world_generation() -> void:
	var a: Dictionary = WorldGenerator.generate(4242)
	var b: Dictionary = WorldGenerator.generate(4242)
	_assert(a.tiles == b.tiles, "same seed must generate identical worlds")
	_assert(a.tiles.size() >= 300 and a.tiles.size() <= 400, "world must contain 300-400 hex cells")
	var pos_a: Vector3 = WorldGenerator.axial_to_world(3, -2)
	var pos_b: Vector3 = WorldGenerator.axial_to_world(3, -2)
	_assert(pos_a == pos_b, "hex coordinate conversion must be deterministic")
	for key in a.tiles:
		var tile: Dictionary = a.tiles[key]
		_assert(tile.has("q") and tile.has("r"), "tile must contain grid coordinates")
		_assert(tile.has("terrain") and tile.has("biome"), "tile must contain terrain and biome")
		_assert(tile.has("elevation") and tile.has("moisture"), "tile must contain elevation and moisture")
		_assert(tile.has("occupied") and tile.has("object_id"), "tile must contain occupation data")
		break

func _check_save_settings() -> void:
	var data: Dictionary = {"world_name": "Test", "seed": 42, "tiles": {"0,0": {"q": 0, "r": 0, "terrain": "grass", "occupied": true, "object_id": "oak"}}, "objects": {"oak_0,0": {"id": "oak", "key": "0,0"}}}
	_assert(SaveManager.save_world("__test__", data), "save_world must write data")
	var loaded: Dictionary = SaveManager.load_world("__test__")
	_assert(loaded.get("seed", -1) == 42, "save/load must preserve seed")
	_assert(bool(loaded.get("tiles", {}).get("0,0", {}).get("occupied", false)), "save/load must preserve placed objects")
	SaveManager.delete_world("__test__")
	var settings: Dictionary = SettingsManager.defaults()
	settings["language"] = "de"
	_assert(SettingsManager.save_settings(settings), "settings must persist")

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
