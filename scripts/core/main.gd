extends Node

const WorldScript = preload("res://scripts/world/world.gd")
const SaveManager = preload("res://scripts/save/save_manager.gd")
const SettingsManager = preload("res://scripts/save/settings_manager.gd")
const Config = preload("res://scripts/core/config.gd")

var world: MicroverseWorld
var camera: Camera3D
var hud: CanvasLayer
var menu: Panel
var palette: Panel
var context: Panel
var status_label: Label
var population_label: Label
var nature_label: Label
var biodiversity_label: Label
var world_name_label: Label
var pause_button: Button
var settings: Dictionary
var paused := false
var sim_speed := 1.0
var sim_timer := 0.0
var autosave_timer := 0.0
var discovery_label: Label
var ambient_player: AudioStreamPlayer
var water_player: AudioStreamPlayer
var ui_player: AudioStreamPlayer
var discovery_count := 0
var touches: Dictionary = {}
var pinch_distance := 0.0
var touch_pan_start := Vector2.ZERO
var long_press_timer := 0.0
var long_press_pos := Vector2.ZERO
var last_tap_time := 0.0
var last_tap_pos := Vector2.ZERO
var camera_target := Vector3(0, 0, 0)
var zoom_target := 19.0
var active_category := "nature"
var speed_label: Label

var catalogs := {
	"terrain": ["grass", "meadow", "sand", "stone", "shallow_water", "deep_water", "forest", "elevated"],
	"nature": ["oak", "pine", "flower", "bush", "mushroom", "pond", "rock"],
	"buildings": ["house", "farm", "windmill", "workshop", "nature_center", "village"],
	"decorations": ["path", "bridge", "fountain", "statue", "lights"]
}

func _ready() -> void:
	settings = SettingsManager.load_settings()
	sim_speed = float(settings["speed"]) if settings["speed"] > 0 else 1.0
	_setup_world()
	_setup_camera()
	_setup_lighting()
	_setup_ui()
	world.generate_world(randi())
	_setup_audio()

func _setup_world() -> void:
	world = MicroverseWorld.new()
	world.name = "World"
	add_child(world)
	world.tile_selected.connect(_on_tile_selected)
	world.object_selected.connect(_on_object_selected)
	world.discovery_found.connect(_on_discovery_found)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(18, 18, 18)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = zoom_target
	add_child(camera)
	camera.look_at(Vector3.ZERO)

func _setup_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#79b7c9")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#bcd5d7")
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = environment
	add_child(env)

func _setup_ui() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	var top := Panel.new()
	top.name = "TopBar"
	top.position = Vector2(20, 18)
	top.size = Vector2(1326, 70)
	top.modulate = Color(1, 1, 1, 0.94)
	hud.add_child(top)

	world_name_label = _label("MICROVERSE", 24)
	world_name_label.position = Vector2(24, 13)
	top.add_child(world_name_label)
	population_label = _label("Lumis 12", 16)
	population_label.position = Vector2(330, 20)
	top.add_child(population_label)
	nature_label = _label("Nature 38", 16)
	nature_label.position = Vector2(470, 20)
	top.add_child(nature_label)
	biodiversity_label = _label("Biodiversity 38", 16)
	biodiversity_label.position = Vector2(610, 20)
	top.add_child(biodiversity_label)
	discovery_label = _label("Discoveries 0", 16)
	discovery_label.position = Vector2(760, 20)
	top.add_child(discovery_label)

	speed_label = _label("Speed 1x", 16)
	speed_label.position = Vector2(900, 20)
	top.add_child(speed_label)
	var save_button := Button.new()
	save_button.text = "Save"
	save_button.position = Vector2(940, 12)
	save_button.size = Vector2(100, 46)
	save_button.pressed.connect(_save_now)
	top.add_child(save_button)
	var speed_button := Button.new()
	speed_button.text = "Speed"
	speed_button.position = Vector2(1048, 12)
	speed_button.size = Vector2(100, 46)
	speed_button.pressed.connect(_cycle_speed)
	top.add_child(speed_button)

	pause_button = Button.new()
	pause_button.text = "II Pause"
	pause_button.position = Vector2(1190, 12)
	pause_button.size = Vector2(112, 46)
	pause_button.pressed.connect(_toggle_pause)
	top.add_child(pause_button)

	status_label = _label("Tap a tile to inspect it", 17)
	status_label.position = Vector2(20, 930)
	status_label.size = Vector2(900, 40)
	hud.add_child(status_label)

	var toolbar := Panel.new()
	toolbar.position = Vector2(20, 850)
	toolbar.size = Vector2(1326, 78)
	hud.add_child(toolbar)
	var categories := ["terrain", "nature", "buildings", "decorations", "discoveries"]
	for i in categories.size():
		var button := Button.new()
		button.text = categories[i].capitalize()
		button.position = Vector2(18 + i * 250, 13)
		button.size = Vector2(230, 52)
		var category: String = categories[i]
		button.pressed.connect(func(): _open_category(category))
		toolbar.add_child(button)

	palette = Panel.new()
	palette.position = Vector2(1030, 108)
	palette.size = Vector2(316, 720)
	palette.visible = false
	hud.add_child(palette)

	context = Panel.new()
	context.position = Vector2(880, 300)
	context.size = Vector2(250, 220)
	context.visible = false
	hud.add_child(context)

	_create_main_menu()

func _create_main_menu() -> void:
	menu = Panel.new()
	menu.position = Vector2(0, 0)
	menu.size = Vector2(1366, 1024)
	menu.z_index = 10
	hud.add_child(menu)
	var background := TextureRect.new()
	background.position = Vector2.ZERO
	background.size = Vector2(1366, 1024)
	background.texture = load("res://assets/branding/menu-background.svg")
	background.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	menu.add_child(background)
	var logo := TextureRect.new()
	logo.position = Vector2(594, 78)
	logo.size = Vector2(178, 178)
	logo.texture = load("res://assets/branding/icon.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu.add_child(logo)
	var title := _label("MICROVERSE", 54)
	title.position = Vector2(490, 270)
	menu.add_child(title)
	var subtitle := _label("A living world in your hands", 22)
	subtitle.position = Vector2(540, 340)
	menu.add_child(subtitle)
	var names := ["Play", "Continue", "New World", "World Gallery", "Settings", "Credits"]
	for i in names.size():
		var button := Button.new()
		button.text = names[i]
		button.position = Vector2(520, 400 + i * 66)
		button.size = Vector2(326, 58)
		var action: String = names[i]
		button.pressed.connect(func(): _menu_action(action))
		menu.add_child(button)

func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label

func _menu_action(action: String) -> void:
	match action:
		"Play":
			menu.visible = false
		"Continue":
			menu.visible = false
			_continue_world()
		"New World":
			menu.visible = false
			world.generate_world(randi())
			world_name_label.text = "My Microverse"
		"World Gallery":
			_show_slots()
		"Settings":
			_show_settings()
		"Credits":
			status_label.text = "MICROVERSE - original procedural game project"

func _show_slots() -> void:
	palette.visible = true
	_clear_palette()
	var title := _label("World Gallery", 24)
	title.position = Vector2(20, 16)
	palette.add_child(title)
	var slots: Array = SaveManager.list_slots()
	if slots.is_empty():
		slots = ["No saved worlds"]
	for i in slots.size():
		var button := Button.new()
		button.text = str(slots[i])
		button.position = Vector2(20, 70 + i * 64)
		button.size = Vector2(276, 52)
		var slot_name: String = str(slots[i])
		button.pressed.connect(func(): _load_slot(slot_name))
		palette.add_child(button)

func _show_settings() -> void:
	palette.visible = true
	_clear_palette()
	var title := _label("Settings", 24)
	title.position = Vector2(20, 16)
	palette.add_child(title)
	var language := OptionButton.new()
	language.position = Vector2(20, 70)
	language.size = Vector2(276, 52)
	language.add_item("English")
	language.add_item("Deutsch")
	language.select(0 if settings["language"] == "en" else 1)
	palette.add_child(language)
	var scale_button := CheckButton.new()
	scale_button.text = "Autosave"
	scale_button.position = Vector2(20, 136)
	scale_button.size = Vector2(276, 52)
	scale_button.button_pressed = bool(settings["autosave"])
	scale_button.toggled.connect(func(on): settings["autosave"] = on)
	palette.add_child(scale_button)
	var close := Button.new()
	close.text = "Save & Close"
	close.position = Vector2(20, 200)
	close.size = Vector2(276, 52)
	close.pressed.connect(func():
		settings["language"] = "de" if language.selected == 1 else "en"
		SettingsManager.save_settings(settings)
		palette.visible = false)
	palette.add_child(close)

func _clear_palette() -> void:
	for child in palette.get_children():
		child.queue_free()

func _open_category(category: String) -> void:
	if category == "discoveries":
		palette.visible = true
		_clear_palette()
		var title := _label("Discoveries", 24)
		title.position = Vector2(20, 16)
		palette.add_child(title)
		var names: Array = world.discovered_items.keys()
		names.sort()
		var summary: String = "No discoveries yet"
		if not names.is_empty():
			summary = "\n".join(names.map(func(name): return str(name).capitalize().replace("_", " ")))
		var info := _label(summary, 18)
		info.position = Vector2(20, 80)
		palette.add_child(info)
		return
	active_category = category
	world.active_tool = category
	world.active_item = ""
	palette.visible = true
	_clear_palette()
	var title := _label(category.capitalize(), 24)
	title.position = Vector2(20, 16)
	palette.add_child(title)
	var items: Array = catalogs.get(category, [])
	for i in items.size():
		var item: String = items[i]
		var button := Button.new()
		button.text = item.capitalize().replace("_", " ")
		button.position = Vector2(20, 70 + i * 62)
		button.size = Vector2(276, 52)
		button.pressed.connect(func(): _select_item(category, item))
		palette.add_child(button)

func _select_item(category: String, item: String) -> void:
	world.active_tool = category
	world.active_item = item
	status_label.text = "%s selected - tap or drag across the world" % item.capitalize()
	_play_ui()

func _on_tile_selected(tile: Dictionary) -> void:
	status_label.text = "%s | %s | fertility %d%%" % [str(tile.terrain).capitalize(), str(tile.biome).capitalize(), int(tile.fertility * 100)]
	context.visible = true
	_clear_context()
	var name_label := _label(str(tile.terrain).capitalize(), 20)
	name_label.position = Vector2(18, 14)
	context.add_child(name_label)
	var detail := _label("Elevation %.1f\nMoisture %d%%" % [tile.elevation, int(tile.moisture * 100)], 16)
	detail.position = Vector2(18, 55)
	context.add_child(detail)
	var remove := Button.new()
	remove.text = "Remove object"
	remove.position = Vector2(18, 150)
	remove.size = Vector2(214, 48)
	remove.pressed.connect(func(): world.remove_selected_object())
	context.add_child(remove)

func _clear_context() -> void:
	for child in context.get_children():
		child.queue_free()

func _on_object_selected(object_id: String) -> void:
	status_label.text = "Placed %s" % object_id
	palette.visible = false
	discovery_count += 1
	discovery_label.text = "Discoveries %d" % discovery_count
	_play_discovery()

func _on_discovery_found(item_id: String) -> void:
	discovery_count = world.discovered_items.size()
	discovery_label.text = "Discoveries %d" % discovery_count
	status_label.text = "Discovery found: %s" % item_id.capitalize().replace("_", " ")

func _toggle_pause() -> void:
	paused = not paused
	pause_button.text = "▶ Resume" if paused else "II Pause"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_touch_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				world.active_tool = ""
				world.active_item = ""
				palette.visible = false
			KEY_P:
				_toggle_pause()
			KEY_S:
				_save_now()
			KEY_R:
				world.generate_world(randi())

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		touches[event.index] = event.position
		if touches.size() == 1:
			long_press_pos = event.position
			long_press_timer = 0.55
			touch_pan_start = event.position
		if touches.size() == 2:
			pinch_distance = _touch_distance()
	else:
		if touches.has(event.index):
			touches.erase(event.index)
		if touches.is_empty():
			_process_tap(event.position)
			long_press_timer = 0

func _handle_touch_drag(event: InputEventScreenDrag) -> void:
	touches[event.index] = event.position
	if touches.size() == 2:
		var new_distance: float = _touch_distance()
		zoom_target = clamp(zoom_target - (new_distance - pinch_distance) * 0.025, Config.MIN_ZOOM, Config.MAX_ZOOM)
		pinch_distance = new_distance
		var center: Vector2 = _touch_center()
		var pan: Vector2 = center - touch_pan_start
		_pan_camera(pan * 0.018)
		touch_pan_start = center
	elif touches.size() == 1:
		# Camera drag when no placement tool is active.
		if world.active_tool == "":
			_pan_camera(event.relative * 0.018)
		else:
			_select_from_screen(event.position)

func _touch_distance() -> float:
	if touches.size() < 2:
		return 0
	var points: Array = touches.values()
	return points[0].distance_to(points[1])

func _touch_center() -> Vector2:
	var sum := Vector2.ZERO
	for point in touches.values():
		sum += point
	return sum / touches.size()

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom_target = clamp(zoom_target - 1.2, Config.MIN_ZOOM, Config.MAX_ZOOM)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_target = clamp(zoom_target + 1.2, Config.MIN_ZOOM, Config.MAX_ZOOM)
	elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_process_tap(event.position)

func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_pan_camera(event.relative * 0.018)

func _process_tap(screen_pos: Vector2) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - last_tap_time < 0.32 and screen_pos.distance_to(last_tap_pos) < 40:
		_focus_camera(screen_pos)
	last_tap_time = now
	last_tap_pos = screen_pos
	_select_from_screen(screen_pos)

func _select_from_screen(screen_pos: Vector2) -> void:
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var normal: Vector3 = camera.project_ray_normal(screen_pos)
	var distance: float = abs(origin.y - 0.0) / max(abs(normal.y), 0.001)
	var point: Vector3 = origin + normal * distance
	var closest_key: String = ""
	var closest: float = 1e9
	for key in world.tile_nodes:
		var d: float = world.tile_nodes[key].global_position.distance_to(point)
		if d < closest:
			closest = d
			closest_key = key
	if closest < 2.0:
		if world.active_item != "":
			world.set_placement_preview(closest_key, world.active_item)
		if not world.select_tile(closest_key):
			status_label.text = "This placement is not valid on the selected tile"

func _pan_camera(delta: Vector2) -> void:
	var right: Vector3 = camera.global_transform.basis.x
	var forward: Vector3 = Vector3(-right.z, 0, right.x).normalized()
	camera_target += right * -delta.x * settings["sensitivity"] + forward * delta.y * settings["sensitivity"]

func _focus_camera(screen_pos: Vector2) -> void:
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var normal: Vector3 = camera.project_ray_normal(screen_pos)
	var distance: float = abs(origin.y) / max(abs(normal.y), 0.001)
	var point: Vector3 = origin + normal * distance
	camera_target = Vector3(point.x, 0, point.z)

func _save_now() -> void:
	var tile_data: Dictionary = {}
	for key in world.tiles:
		tile_data[key] = world.tiles[key]
	var object_data: Dictionary = {}
	for name in world.objects:
		var placed: Dictionary = world.objects[name]
		object_data[name] = {"id": placed.id, "key": placed.key}
	SaveManager.save_world("World 1", {
		"world_name": "My Microverse", "seed": world.world_seed, "tiles": tile_data,
		"objects": object_data, "progression": {}, "ecosystem": {}
	})
	status_label.text = "World saved locally"

func _continue_world() -> void:
	var slots: Array = SaveManager.list_slots()
	if slots.is_empty():
		status_label.text = "No saved world yet - created a new world"
		world.generate_world(randi())
		world_name_label.text = "My Microverse"
		return
	_load_slot(str(slots[slots.size() - 1]))

func _load_slot(slot_name: String) -> void:
	var data: Dictionary = SaveManager.load_world(slot_name)
	if data.is_empty():
		status_label.text = "Could not load saved world"
		return
	world.load_world(data)
	world_name_label.text = str(data.get("world_name", "My Microverse"))
	palette.visible = false
	status_label.text = "Loaded %s" % slot_name

func _cycle_speed() -> void:
	if sim_speed == 0.5:
		sim_speed = 1.0
	elif sim_speed == 1.0:
		sim_speed = 2.0
	else:
		sim_speed = 0.5
	speed_label.text = "Speed %.1gx" % sim_speed

func _setup_audio() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = load("res://assets/audio/ambient.wav")
	ambient_player.volume_db = -16.0
	ambient_player.autoplay = true
	add_child(ambient_player)
	water_player = AudioStreamPlayer.new()
	water_player.stream = load("res://assets/audio/water.wav")
	water_player.volume_db = -20.0
	water_player.autoplay = true
	add_child(water_player)
	ui_player = AudioStreamPlayer.new()
	ui_player.stream = load("res://assets/audio/ui.wav")
	add_child(ui_player)

func _play_ui() -> void:
	if is_instance_valid(ui_player):
		ui_player.stop()
		ui_player.play()

func _play_discovery() -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/audio/discovery.wav")
	player.volume_db = -8.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _process(delta: float) -> void:
	var target_position: Vector3 = camera_target + Vector3(18, 18, 18).normalized() * zoom_target
	camera.position = camera.position.lerp(target_position, 1.0 - exp(-delta * 5.0))
	camera.look_at(camera_target)
	camera.size = lerp(camera.size, zoom_target, 1.0 - exp(-delta * 7.0))
	if long_press_timer > 0:
		long_press_timer -= delta
		if long_press_timer <= 0:
			context.visible = true
			status_label.text = "Tile actions"
			_select_from_screen(long_press_pos)
	if not paused:
		sim_timer += delta * sim_speed
		if sim_timer >= 0.35:
			sim_timer = 0
			var stats: Dictionary = world.ecosystem_tick(delta)
			population_label.text = "Lumis %d" % stats.population
			nature_label.text = "Nature %d" % stats.nature
			biodiversity_label.text = "Biodiversity %d" % stats.biodiversity
	autosave_timer += delta
	if bool(settings["autosave"]) and autosave_timer >= 180:
		autosave_timer = 0
		_save_now()
