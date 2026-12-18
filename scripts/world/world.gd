class_name MicroverseWorld
extends Node3D

signal tile_selected(tile: Dictionary)
signal object_selected(object_id: String)
signal discovery_found(item_id: String)

const Config = preload("res://scripts/core/config.gd")
const WorldGenerator = preload("res://scripts/world/world_generator.gd")

var world_seed: int = 8675309
var tiles: Dictionary = {}
var tile_nodes: Dictionary = {}
var objects: Dictionary = {}
var lumis: Array = []
var selected_key: String = ""
var active_tool: String = ""
var active_item: String = ""
var discovered_items: Dictionary = {}
var placement_preview: Node3D

var terrain_colors := {
	"grass": Color("#78b85a"), "meadow": Color("#9bc76b"), "sand": Color("#d9c27a"),
	"stone": Color("#7d8588"), "shallow_water": Color("#64b7cf"), "deep_water": Color("#397dba"),
	"forest": Color("#4d8e48"), "elevated": Color("#8da36a")
}

func _ready() -> void:
	if tiles.is_empty():
		generate_world(world_seed)

func generate_world(seed_value: int) -> void:
	world_seed = seed_value
	for child in get_children():
		child.queue_free()
	await get_tree().process_frame
	tile_nodes.clear()
	objects.clear()
	lumis.clear()
	tiles = WorldGenerator.generate(seed_value)["tiles"]
	for key in tiles:
		_create_tile(key, tiles[key])
	_spawn_lumis()

func load_world(data: Dictionary) -> bool:
	if not data.has("seed") or not data.has("tiles"):
		return false
	world_seed = int(data["seed"])
	for child in get_children():
		child.queue_free()
	await get_tree().process_frame
	tile_nodes.clear()
	objects.clear()
	lumis.clear()
	tiles = data["tiles"].duplicate(true)
	for key in tiles:
		_create_tile(key, tiles[key])
	for key in tiles:
		var tile: Dictionary = tiles[key]
		if bool(tile.get("occupied", false)) and str(tile.get("object_id", "")) != "":
			_restore_object(key, str(tile["object_id"]))
	_spawn_lumis()
	return true

func _restore_object(key: String, item_id: String) -> void:
	if not tile_nodes.has(key):
		return
	var pos: Vector3 = tile_nodes[key].global_position + Vector3(0, 0.55, 0)
	var root := Node3D.new()
	root.name = item_id + "_" + key
	root.position = pos
	_create_object_mesh(root, item_id)
	add_child(root)
	objects[root.name] = {"id": item_id, "key": key, "node": root}
	_register_discovery(item_id)

func _create_tile(key: String, tile: Dictionary) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = Config.HEX_RADIUS
	mesh.bottom_radius = Config.HEX_RADIUS
	mesh.height = 0.22
	mesh.radial_segments = 6
	var instance := MeshInstance3D.new()
	instance.name = "Tile_" + key
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = terrain_colors.get(tile.terrain, Color.WHITE)
	material.roughness = 0.85
	instance.material_override = material
	var pos: Vector3 = WorldGenerator.axial_to_world(tile.q, tile.r)
	pos.y = tile.elevation * 0.18
	instance.position = pos
	instance.rotation.y = deg_to_rad(30)
	add_child(instance)
	tile_nodes[key] = instance

func ray_to_key(origin: Vector3, direction: Vector3) -> String:
	var best_key: String = ""
	var best_dist: float = 1e9
	for key in tile_nodes:
		var p: Vector3 = tile_nodes[key].global_position
		var t: float = (p - origin).dot(direction)
		var point: Vector3 = origin + direction * t
		var d: float = point.distance_to(p)
		if d < 0.72 and t > 0 and d < best_dist:
			best_dist = d
			best_key = key
	return best_key

func select_tile(key: String) -> bool:
	if key.is_empty() or not tiles.has(key):
		return false
	selected_key = key
	tile_selected.emit(tiles[key])
	if active_tool == "terrain" and active_item != "":
		paint_terrain(key, active_item)
		return true
	elif active_tool != "" and active_item != "":
		return place_object(key, active_item)
	return true

func paint_terrain(key: String, terrain: String) -> void:
	if not tiles.has(key):
		return
	tiles[key].terrain = terrain
	tiles[key].elevation = 0.8 if terrain == "elevated" else tiles[key].elevation
	if tiles[key].occupied:
		return
	_update_tile_visual(key)

func _update_tile_visual(key: String) -> void:
	if not tile_nodes.has(key):
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = terrain_colors.get(tiles[key].terrain, Color.WHITE)
	material.roughness = 0.85
	tile_nodes[key].material_override = material

func place_object(key: String, item_id: String) -> bool:
	if not tiles.has(key) or tiles[key].occupied:
		return false
	var tile: Dictionary = tiles[key]
	if tile.terrain in ["deep_water", "shallow_water"] and item_id not in ["pond", "bridge", "fountain"]:
		return false
	if item_id in ["oak", "pine", "flower", "bush", "mushroom"] and tile.terrain not in ["grass", "meadow", "forest", "elevated"]:
		return false
	var pos: Vector3 = tile_nodes[key].global_position + Vector3(0, 0.55, 0)
	var root := Node3D.new()
	root.name = item_id + "_" + key
	root.position = pos
	_create_object_mesh(root, item_id)
	add_child(root)
	tiles[key].occupied = true
	tiles[key].object_id = item_id
	objects[root.name] = {"id": item_id, "key": key, "node": root}
	clear_placement_preview()
	object_selected.emit(root.name)
	_register_discovery(item_id)
	return true

func set_placement_preview(key: String, item_id: String) -> bool:
	clear_placement_preview()
	if key.is_empty() or not tiles.has(key) or item_id.is_empty():
		return false
	var tile: Dictionary = tiles[key]
	if bool(tile.occupied):
		return false
	if tile.terrain in ["deep_water", "shallow_water"] and item_id not in ["pond", "bridge", "fountain"]:
		return false
	if item_id in ["oak", "pine", "flower", "bush", "mushroom"] and tile.terrain not in ["grass", "meadow", "forest", "elevated"]:
		return false
	placement_preview = Node3D.new()
	placement_preview.name = "PlacementPreview"
	placement_preview.position = tile_nodes[key].global_position + Vector3(0, 0.55, 0)
	placement_preview.scale = Vector3(0.9, 0.9, 0.9)
	_create_object_mesh(placement_preview, item_id)
	add_child(placement_preview)
	return true

func clear_placement_preview() -> void:
	if is_instance_valid(placement_preview):
		placement_preview.queue_free()
	placement_preview = null

func _register_discovery(item_id: String) -> void:
	if discovered_items.has(item_id):
		return
	discovered_items[item_id] = true
	discovery_found.emit(item_id)

func _create_object_mesh(root: Node3D, item_id: String) -> void:
	var body := MeshInstance3D.new()
	if item_id in ["oak", "pine"]:
		var trunk := CylinderMesh.new()
		trunk.height = 0.75
		trunk.top_radius = 0.10
		trunk.bottom_radius = 0.16
		body.mesh = trunk
		body.position.y = 0.38
		body.material_override = _material(Color("#765137"))
		root.add_child(body)
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.48 if item_id == "oak" else 0.38
		sphere.height = 0.82
		crown.mesh = sphere
		crown.position.y = 1.0
		crown.material_override = _material(Color("#4f9b47") if item_id == "oak" else Color("#2f7653"))
		root.add_child(crown)
	elif item_id in ["house", "farm", "workshop", "nature_center", "village"]:
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.65, 0.7)
		body.mesh = box
		body.position.y = 0.33
		body.material_override = _material(Color("#e6b86b") if item_id != "nature_center" else Color("#65a894"))
		root.add_child(body)
		var roof := MeshInstance3D.new()
		roof.mesh = box
		roof.scale = Vector3(1.08, 0.18, 1.08)
		roof.position.y = 0.78
		roof.rotation.z = deg_to_rad(8)
		roof.material_override = _material(Color("#b85d45"))
		root.add_child(roof)
	elif item_id in ["fountain", "pond", "bridge", "rock", "flower", "bush", "mushroom", "windmill", "path", "statue", "lights"]:
		var box := BoxMesh.new()
		box.size = Vector3(0.62, 0.12, 0.62) if item_id in ["fountain", "pond", "bridge", "path"] else Vector3(0.28, 0.28, 0.28)
		body.mesh = box
		body.position.y = 0.12
		var color: Color = Color("#58b9ca") if item_id in ["fountain", "pond"] else Color("#d4b77d")
		body.material_override = _material(color)
		root.add_child(body)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material

func remove_selected_object() -> void:
	if selected_key.is_empty():
		return
	var tile: Dictionary = tiles[selected_key]
	if not tile.occupied:
		return
	for name in objects:
		if objects[name].key == selected_key:
			objects[name].node.queue_free()
			objects.erase(name)
			break
	tile.occupied = false
	tile.object_id = ""

func _spawn_lumis() -> void:
	var positions: Array = tiles.keys()
	var count: int = 12
	for i in count:
		var key: String = positions[(i * 29 + int(world_seed) % positions.size()) % positions.size()]
		var tile: Dictionary = tiles[key]
		if tile.terrain in ["deep_water", "shallow_water", "stone"]:
			continue
		var lumi := Node3D.new()
		lumi.name = "Lumi_%d" % i
		lumi.position = tile_nodes[key].global_position + Vector3(0, 0.65, 0)
		var body := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.32
		body.mesh = mesh
		body.material_override = _material(Color("#d8f65a") if i % 2 == 0 else Color("#62d8cb"))
		lumi.add_child(body)
		add_child(lumi)
		lumis.append({"node": lumi, "key": key, "timer": randf_range(1.0, 4.0)})

func ecosystem_tick(delta: float) -> Dictionary:
	var moved: int = 0
	for lumi in lumis:
		lumi.timer -= delta
		if lumi.timer <= 0:
			lumi.timer = randf_range(2.0, 5.0)
			var q: int = tiles[lumi.key].q
			var r: int = tiles[lumi.key].r
			var neighbors: Array = ["%d,%d" % [q + 1, r], "%d,%d" % [q - 1, r], "%d,%d" % [q, r + 1], "%d,%d" % [q, r - 1]]
			var candidates: Array = []
			var preferred: Array = []
			for neighbor in neighbors:
				if tiles.has(neighbor) and tiles[neighbor].terrain not in ["deep_water", "shallow_water", "stone"]:
					candidates.append(neighbor)
					if tiles[neighbor].terrain in ["grass", "meadow", "forest"]:
						preferred.append(neighbor)
			if not candidates.is_empty():
				var choices: Array = preferred if not preferred.is_empty() else candidates
				lumi.key = choices[randi() % choices.size()]
				var destination: Vector3 = tile_nodes[lumi.key].global_position + Vector3(0, 0.65, 0)
				var tween := create_tween()
				tween.tween_property(lumi.node, "position", destination, 0.9).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
				moved += 1
	var population: int = lumis.size()
	var nature: int = clamp(objects.size() * 3 + lumis.size() * 2, 0, 100)
	return {"population": population, "nature": nature, "biodiversity": clamp(population + objects.size(), 0, 100), "happiness": clamp(nature - moved, 20, 100)}
