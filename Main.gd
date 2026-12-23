extends Node3D

const DAY_SECONDS := 60.0
const SAWMILL_COST := 10
const STARTING_WOOD := 24
const STARTING_FOOD := 24
const STARTING_CRYSTALS := 0
const RESOURCE_RESPAWN := 32.0
const SETTINGS_PATH := "user://oskolki_mira_settings.cfg"
const SAVE_PATH := "user://oskolki_mira_save.cfg"
const SOUND_FILES := {
	"wood": "res://audio/sfx_wood.ogg",
	"stone": "res://audio/sfx_stone.ogg",
	"berries": "res://audio/sfx_berries.ogg",
	"crystal": "res://audio/sfx_crystal.ogg",
	"build": "res://audio/sfx_build.ogg",
	"deny": "res://audio/sfx_deny.ogg",
	"new_day": "res://audio/sfx_new_day.ogg"
}
const BUILD_COSTS := {
	"sawmill": {"wood": 10, "stone": 0, "crystals": 0},
	"farm": {"wood": 16, "stone": 5, "crystals": 0},
	"house": {"wood": 20, "stone": 8, "crystals": 0},
	"quarry": {"wood": 15, "stone": 10, "crystals": 0},
	"market": {"wood": 30, "stone": 20, "crystals": 3},
	"lighthouse": {"wood": 38, "stone": 32, "crystals": 6}
}
const BUILD_NAMES := {
	"sawmill": "Лесопилка",
	"farm": "Ферма",
	"house": "Жилой дом",
	"quarry": "Каменоломня",
	"market": "Торговая пристань",
	"lighthouse": "Маяк"
}

var wood := STARTING_WOOD
var stone := 0
var workers := 3
var worker_capacity := 5
var food := STARTING_FOOD
var crystals := STARTING_CRYSTALS
var morale := 75
var day := 1
var paused := false
var day_clock := 0.0
var sawmill_built := false
var farm_built := false
var house_built := false
var quarry_built := false
var market_built := false
var lighthouse_built := false
var selected_label := "Выберите лесной участок или камни"
var current_objective := "ЦЕЛЬ: соберите дерево и восстановите лесопилку."
var game_started := false
var game_won := false
var play_time := 0.0
var music_volume := 0.42
var sfx_volume := 0.72
var music_enabled := true
var sfx_enabled := true

var camera: Camera3D
var hud_label: Label
var message_label: Label
var pause_button: Button
var build_button: Button
var world_root: Node3D
var audio_player: AudioStreamPlayer
var camera_target := Vector3.ZERO
var camera_dragging := false
var last_pointer := Vector2.ZERO
var pointer_moved := false
var camera_zoom := 19.0
var ui_layer: CanvasLayer
var quest_label: Label
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var rng := RandomNumberGenerator.new()
var resource_nodes: Array[Node3D] = []
var main_menu_overlay: Control
var settings_overlay: Control
var pause_overlay: Control
var build_menu_overlay: Control
var victory_overlay: Control
var settings_return := "menu"

func _ready() -> void:
	rng.randomize()
	_load_settings()
	_build_world()
	_add_world_detail()
	_build_camera()
	_build_ui()
	_build_audio()
	_update_camera_transform()
	_update_quest()
	_update_ui()
	_show_main_menu()

func _process(delta: float) -> void:
	if not game_started or paused:
		return
	play_time += delta
	day_clock += delta
	_update_resource_regen()
	if day_clock >= DAY_SECONDS:
		day_clock -= DAY_SECONDS
		_advance_day()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.48, 0.68, 0.86)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.9
	env.environment = environment
	add_child(env)

	world_root = Node3D.new()
	world_root.name = "Island"
	resource_nodes.clear()
	add_child(world_root)

	_add_box("Остров", Vector3(0, -0.65, 0), Vector3(18, 1.2, 14), Color(0.24, 0.38, 0.27), false)
	_add_box("Скала острова", Vector3(0, -1.65, 0), Vector3(16.5, 1.2, 12.5), Color(0.28, 0.25, 0.23), false)

	for x in range(-7, 8, 2):
		for z in range(-5, 6, 2):
			if abs(x) < 2 and abs(z) < 2:
				continue
			var tile_color := Color(0.29, 0.43, 0.29) if ((x + z) % 4 == 0) else Color(0.32, 0.46, 0.31)
			_add_box("Трава", Vector3(x, 0.02, z), Vector3(1.92, 0.08, 1.92), tile_color, false)

	_add_resource("Лесной участок", Vector3(-4, 0.35, -2), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесной участок", Vector3(-5, 0.35, 2), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесной участок", Vector3(-2, 0.35, 4), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Каменный участок", Vector3(4, 0.3, -3), Color(0.42, 0.44, 0.48), "stone")
	_add_resource("Каменный участок", Vector3(5, 0.3, 2), Color(0.42, 0.44, 0.48), "stone")
	_add_box("Площадь поселения", Vector3(0, 0.12, 0), Vector3(3.2, 0.12, 3.2), Color(0.55, 0.43, 0.29), false)
	_add_box("Руины", Vector3(6, 0.25, 5), Vector3(1.6, 0.7, 1.2), Color(0.34, 0.34, 0.39), false)

func _add_box(label: String, pos: Vector3, size: Vector3, color: Color, collision: bool) -> Node3D:
	var body: Node3D
	if collision:
		body = StaticBody3D.new()
	else:
		body = MeshInstance3D.new()
	body.name = label
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	if body is MeshInstance3D:
		body.mesh = mesh
	else:
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		body.add_child(visual)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
	world_root.add_child(body)
	return body

func _add_resource(label: String, pos: Vector3, color: Color, kind: String) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.set_meta("resource_kind", kind)
	body.set_meta("depleted", false)
	body.set_meta("charges", 3 if kind == "forest" else 2)
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	body.add_child(visual)
	if kind == "forest":
		for i in range(3):
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.13
			trunk_mesh.bottom_radius = 0.18
			trunk_mesh.height = 0.8
			var trunk_mat := StandardMaterial3D.new()
			trunk_mat.albedo_color = Color(0.28, 0.16, 0.09)
			trunk_mesh.material = trunk_mat
			trunk.mesh = trunk_mesh
			trunk.position = Vector3((i - 1) * 0.42, 0.45, 0)
			visual.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 0.55
			crown_mesh.height = 1.1
			var crown_mat := StandardMaterial3D.new()
			crown_mat.albedo_color = color
			crown_mesh.material = crown_mat
			crown.mesh = crown_mesh
			crown.position = Vector3((i - 1) * 0.42, 1.15, 0)
			visual.add_child(crown)
	else:
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.65
		rock_mesh.height = 0.9
		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_color = color
		rock_mesh.material = rock_mat
		rock.mesh = rock_mesh
		rock.position.y = 0.45
		visual.add_child(rock)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.95
	collision.shape = shape
	collision.position.y = 0.7
	body.add_child(collision)
	world_root.add_child(body)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_zoom
	camera.near = 0.1
	camera.far = 200.0
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(410, 176)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 20)
	column.add_child(hud_label)
	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.text = selected_label
	column.add_child(message_label)
	quest_label = Label.new()
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.add_theme_font_size_override("font_size", 13)
	quest_label.add_theme_color_override("font_color", Color(0.72,0.87,0.75))
	column.add_child(quest_label)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	build_button = Button.new()
	build_button.text = "Постройки"
	build_button.pressed.connect(_open_build_menu)
	buttons.add_child(build_button)
	pause_button = Button.new()
	pause_button.text = "Пауза"
	pause_button.pressed.connect(_open_pause_menu)
	buttons.add_child(pause_button)
	var trade_button := Button.new()
	trade_button.text = "Торговля"
	trade_button.pressed.connect(_open_trade_menu)
	buttons.add_child(trade_button)
	var save_button := Button.new()
	save_button.text = "Сохранить"
	save_button.pressed.connect(_manual_save)
	buttons.add_child(save_button)
	var help := Label.new()
	help.text = "Сбор: дерево, камень, ягоды и кристаллы. Перетаскивайте остров; +/- — масштаб."
	help.position = Vector2(20, 194)
	layer.add_child(help)
	var zoom_controls := HBoxContainer.new()
	zoom_controls.anchor_left = 1.0
	zoom_controls.anchor_right = 1.0
	zoom_controls.offset_left = -188
	zoom_controls.offset_right = -16
	zoom_controls.offset_top = 18
	zoom_controls.offset_bottom = 64
	layer.add_child(zoom_controls)
	var zoom_out_button := Button.new()
	zoom_out_button.text = "−"
	zoom_out_button.custom_minimum_size = Vector2(48,44)
	zoom_out_button.pressed.connect(func(): _set_zoom(camera_zoom + 2.0))
	zoom_controls.add_child(zoom_out_button)
	var zoom_in_button := Button.new()
	zoom_in_button.text = "+"
	zoom_in_button.custom_minimum_size = Vector2(48,44)
	zoom_in_button.pressed.connect(func(): _set_zoom(camera_zoom - 2.0))
	zoom_controls.add_child(zoom_in_button)
	var settings_button := Button.new()
	settings_button.text = "⚙"
	settings_button.custom_minimum_size = Vector2(58,44)
	settings_button.pressed.connect(_open_settings_from_game)
	zoom_controls.add_child(settings_button)

func _unhandled_input(event: InputEvent) -> void:
	if paused or not game_started:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				camera_dragging = true
				pointer_moved = false
				last_pointer = event.position
			else:
				if camera_dragging and not pointer_moved:
					_handle_world_tap(event.position)
				camera_dragging = false
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(camera_zoom - 1.2)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera_zoom + 1.2)
	elif event is InputEventMouseMotion and camera_dragging:
		if (event.position - last_pointer).length() > 2.0:
			pointer_moved = true
		_pan_camera(event.position - last_pointer)
		last_pointer = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			last_pointer = event.position
			pointer_moved = false
			camera_dragging = true
		else:
			if camera_dragging and not pointer_moved:
				_handle_world_tap(event.position)
			camera_dragging = false
	elif event is InputEventScreenDrag:
		if event.relative.length() > 2.0:
			pointer_moved = true
		_pan_camera(event.relative)
	elif event is InputEventMagnifyGesture:
		_set_zoom(camera_zoom / event.factor)
