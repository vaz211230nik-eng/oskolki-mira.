extends Node3D

enum BuildTool {
	ROAD,
	RESIDENTIAL,
	COMMERCIAL,
	INDUSTRIAL,
	BULLDOZER
}

const GRID_SIZE: int = 40
const CELL_SIZE: float = 2.0
const STARTING_CASH: int = 30000
const SIMULATION_INTERVAL: float = 8.0
const TOOL_COSTS: Dictionary = {
	BuildTool.ROAD: 80,
	BuildTool.RESIDENTIAL: 180,
	BuildTool.COMMERCIAL: 260,
	BuildTool.INDUSTRIAL: 240,
	BuildTool.BULLDOZER: 0
}

var cells: Dictionary = {}
var cash: int = STARTING_CASH
var population: int = 0
var happiness: int = 72
var current_tool: int = BuildTool.ROAD
var simulation_elapsed: float = 0.0

var camera: Camera3D
var world_root: Node3D
var stats_label: Label
var status_label: Label

var pointer_down: bool = false
var pointer_moved: bool = false
var pointer_start: Vector2 = Vector2.ZERO
var active_pointer_id: int = -1


func _ready() -> void:
	_build_world()
	_build_camera()
	_build_lighting()
	_build_hud()
	_update_hud()
	_set_status("Постройте дорогу, затем размещайте жилые, торговые и промышленные зоны.")


func _process(delta: float) -> void:
	simulation_elapsed += delta
	if simulation_elapsed >= SIMULATION_INTERVAL:
		simulation_elapsed = 0.0
		_simulate_city()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start_pointer(event.position, -1)
			else:
				_finish_pointer(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_camera(-3.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_camera(3.0)
	elif event is InputEventMouseMotion and pointer_down and active_pointer_id == -1:
		_drag_pointer(event.position, event.relative)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_start_pointer(event.position, event.index)
		elif event.index == active_pointer_id:
			_finish_pointer(event.position)
	elif event is InputEventScreenDrag and event.index == active_pointer_id:
		_drag_pointer(event.position, event.relative)


func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)

	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(GRID_SIZE * CELL_SIZE, GRID_SIZE * CELL_SIZE)
	ground.mesh = ground_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.38, 0.48, 0.34)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	world_root.add_child(ground)

	var grid_mesh := ImmediateMesh.new()
	var grid_material := StandardMaterial3D.new()
	grid_material.albedo_color = Color(0.18, 0.25, 0.19, 0.55)
	grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grid_mesh.surface_begin(Mesh.PRIMITIVE_LINES, grid_material)
	var half_extent: float = GRID_SIZE * CELL_SIZE * 0.5
	for i in range(GRID_SIZE + 1):
		var line_position: float = -half_extent + float(i) * CELL_SIZE
		grid_mesh.surface_add_vertex(Vector3(line_position, 0.055, -half_extent))
		grid_mesh.surface_add_vertex(Vector3(line_position, 0.055, half_extent))
		grid_mesh.surface_add_vertex(Vector3(-half_extent, 0.055, line_position))
		grid_mesh.surface_add_vertex(Vector3(half_extent, 0.055, line_position))
	grid_mesh.surface_end()

	var grid_instance := MeshInstance3D.new()
	grid_instance.name = "BuildGrid"
	grid_instance.mesh = grid_mesh
	world_root.add_child(grid_instance)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "CityCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 58.0
	camera.position = Vector3(47.0, 52.0, 47.0)
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true


func _build_lighting() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.075, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.88)
	environment.ambient_light_energy = 0.8
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 16.0
	top_panel.offset_top = 14.0
	top_panel.offset_right = -16.0
	top_panel.offset_bottom = 112.0
	top_panel.add_theme_stylebox_override("panel", _make_panel_style())
	layer.add_child(top_panel)

	var top_column := VBoxContainer.new()
	top_column.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_column)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top_column.add_child(top_row)

	var title := Label.new()
	title.text = "SKYLINE MOBILE"
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	top_row.add_child(title)

	stats_label = Label.new()
	stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 20)
	stats_label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98))
	top_row.add_child(stats_label)

	status_label = Label.new()
	status_label.text = ""
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.9))
	top_column.add_child(status_label)

	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 16.0
	bottom_panel.offset_top = -100.0
	bottom_panel.offset_right = -16.0
	bottom_panel.offset_bottom = -14.0
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style())
	layer.add_child(bottom_panel)

	var tools_row := HBoxContainer.new()
	tools_row.add_theme_constant_override("separation", 8)
	bottom_panel.add_child(tools_row)

	tools_row.add_child(_make_tool_button("ДОРОГА", BuildTool.ROAD))
	tools_row.add_child(_make_tool_button("ЖИЛЬЁ", BuildTool.RESIDENTIAL))
	tools_row.add_child(_make_tool_button("ТОРГОВЛЯ", BuildTool.COMMERCIAL))
	tools_row.add_child(_make_tool_button("ЗАВОД", BuildTool.INDUSTRIAL))
	tools_row.add_child(_make_tool_button("СНОС", BuildTool.BULLDOZER))


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.07, 0.095, 0.94)
	style.border_color = Color(0.25, 0.38, 0.46, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _make_tool_button(caption: String, tool: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(130.0, 62.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 18)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_select_tool.bind(tool))
	return button


func _select_tool(tool: int) -> void:
	current_tool = tool
	match current_tool:
		BuildTool.ROAD:
			_set_status("Дороги соединяют районы и открывают возможность застройки.")
		BuildTool.RESIDENTIAL:
			_set_status("Жилые зоны дают население. Размещайте их рядом с дорогами.")
		BuildTool.COMMERCIAL:
			_set_status("Торговые зоны увеличивают доход бюджета.")
		BuildTool.INDUSTRIAL:
			_set_status("Промышленные зоны дают доход, но немного снижают счастье.")
		BuildTool.BULLDOZER:
			_set_status("Нажмите на занятую клетку, чтобы удалить объект.")


func _start_pointer(position: Vector2, pointer_id: int) -> void:
	pointer_down = true
	pointer_moved = false
	pointer_start = position
	active_pointer_id = pointer_id


func _drag_pointer(position: Vector2, relative: Vector2) -> void:
	if not pointer_moved and position.distance_to(pointer_start) > 10.0:
		pointer_moved = true
	if pointer_moved:
		var factor: float = camera.size * 0.0015
		camera.position.x -= relative.x * factor
		camera.position.z -= relative.y * factor


func _finish_pointer(position: Vector2) -> void:
	if pointer_down and not pointer_moved:
		_handle_build(position)
	pointer_down = false
	pointer_moved = false
	active_pointer_id = -1


func _zoom_camera(amount: float) -> void:
	camera.size = clampf(camera.size + amount, 26.0, 96.0)


func _screen_to_ground(screen_position: Vector2) -> Variant:
	var ray_origin: Vector3 = camera.project_ray_origin(screen_position)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_position)
	if absf(ray_direction.y) < 0.0001:
		return null
	var distance: float = -ray_origin.y / ray_direction.y
	if distance < 0.0:
		return null
	return ray_origin + ray_direction * distance


func _handle_build(screen_position: Vector2) -> void:
	var world_position: Variant = _screen_to_ground(screen_position)
	if world_position == null:
		return

	var cell: Vector2i = _world_to_cell(world_position)
	if not _is_inside_grid(cell):
		_set_status("За пределами строительной области.")
		return

	if current_tool == BuildTool.BULLDOZER:
		if cells.has(cell):
			_remove_cell(cell)
			_set_status("Объект удалён.")
			_update_hud()
		else:
			_set_status("На этой клетке нет объекта.")
		return

	if cells.has(cell):
		_set_status("Клетка уже занята.")
		return

	if current_tool != BuildTool.ROAD and not _has_adjacent_road(cell):
		_set_status("Сначала проведите дорогу рядом с этой зоной.")
		return

	var cost: int = int(TOOL_COSTS[current_tool])
	if cash < cost:
		_set_status("Недостаточно средств. Требуется €%d." % cost)
		return

	cash -= cost
	var tile: MeshInstance3D = _make_tile(cell, current_tool)
	cells[cell] = {
		"type": current_tool,
		"tile": tile,
		"building": null,
		"growth": 0
	}
	_set_status("Построено: %s. Стоимость €%d." % [_tool_name(current_tool), cost])
	_update_hud()


func _make_tile(cell: Vector2i, tool: int) -> MeshInstance3D:
	var tile := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CELL_SIZE * 0.94, 0.1, CELL_SIZE * 0.94)
	tile.mesh = box

	var material := StandardMaterial3D.new()
	material.roughness = 0.95
	match tool:
		BuildTool.ROAD:
			material.albedo_color = Color(0.16, 0.18, 0.2)
		BuildTool.RESIDENTIAL:
			material.albedo_color = Color(0.32, 0.62, 0.32)
		BuildTool.COMMERCIAL:
			material.albedo_color = Color(0.25, 0.48, 0.75)
		BuildTool.INDUSTRIAL:
			material.albedo_color = Color(0.78, 0.58, 0.22)
	tile.material_override = material
	tile.position = _cell_to_world(cell) + Vector3(0.0, 0.075, 0.0)
	tile.name = "Tile_%d_%d" % [cell.x, cell.y]
	world_root.add_child(tile)
	return tile


func _create_building(cell: Vector2i, kind: int, growth: int) -> Node3D:
	var building := Node3D.new()
	building.name = "Building_%d_%d" % [cell.x, cell.y]
	building.position = _cell_to_world(cell) + Vector3(0.0, 0.13, 0.0)

	var height: float = 0.8 + float(growth) * 0.75
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.05, height, 1.05)
	body.mesh = body_mesh

	var body_material := StandardMaterial3D.new()
	match kind:
		BuildTool.RESIDENTIAL:
			body_material.albedo_color = Color(0.78, 0.69, 0.52)
		BuildTool.COMMERCIAL:
			body_material.albedo_color = Color(0.55, 0.72, 0.83)
		BuildTool.INDUSTRIAL:
			body_material.albedo_color = Color(0.62, 0.64, 0.62)
	body.material_override = body_material
	body.position.y = height * 0.5
	building.add_child(body)

	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(1.14, 0.14, 1.14)
	roof.mesh = roof_mesh
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.22, 0.25, 0.28)
	roof.material_override = roof_material
	roof.position.y = height + 0.07
	building.add_child(roof)

	world_root.add_child(building)
	return building


func _simulate_city() -> void:
	var roads: int = 0
	var commercial_levels: int = 0
	var industrial_levels: int = 0
	var residents: int = 0

	for cell_variant in cells.keys():
		var cell: Vector2i = cell_variant
		var entry: Dictionary = cells[cell]
		var kind: int = int(entry["type"])

		if kind == BuildTool.ROAD:
			roads += 1
			continue
		if not _has_adjacent_road(cell):
			continue

		var growth: int = int(entry.get("growth", 0))
		if growth < 3:
			growth += 1
			entry["growth"] = growth
			var previous_building: Node3D = entry.get("building")
			if previous_building != null:
				previous_building.queue_free()
			entry["building"] = _create_building(cell, kind, growth)
			cells[cell] = entry

		match kind:
			BuildTool.RESIDENTIAL:
				residents += growth * 18
			BuildTool.COMMERCIAL:
				commercial_levels += growth
			BuildTool.INDUSTRIAL:
				industrial_levels += growth

	population = residents
	var income: int = int(float(population) * 0.4) + commercial_levels * 75 + industrial_levels * 60
	var upkeep: int = roads * 3 + int(float(population) * 0.12) + 100
	var balance: int = income - upkeep
	cash += balance
	happiness = clampi(70 + commercial_levels * 2 - industrial_levels * 2 - int(maxi(0, roads - 25) / 5), 25, 98)

	_set_status("Экономика обновлена: %s%d€ за цикл." % ["+" if balance >= 0 else "", abs(balance)])
	_update_hud()


func _remove_cell(cell: Vector2i) -> void:
	var entry: Dictionary = cells[cell]
	var tile: Node = entry.get("tile")
	var building: Node = entry.get("building")
	if tile != null:
		tile.queue_free()
	if building != null:
		building.queue_free()
	cells.erase(cell)


func _has_adjacent_road(cell: Vector2i) -> bool:
	var directions: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]
	for direction in directions:
		var neighbour: Vector2i = cell + direction
		if cells.has(neighbour) and int(cells[neighbour]["type"]) == BuildTool.ROAD:
			return true
	return false


func _world_to_cell(position: Vector3) -> Vector2i:
	var x: int = floori(position.x / CELL_SIZE + float(GRID_SIZE) * 0.5)
	var y: int = floori(position.z / CELL_SIZE + float(GRID_SIZE) * 0.5)
	return Vector2i(x, y)


func _cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(
		(float(cell.x) - float(GRID_SIZE) * 0.5 + 0.5) * CELL_SIZE,
		0.0,
		(float(cell.y) - float(GRID_SIZE) * 0.5 + 0.5) * CELL_SIZE
	)


func _is_inside_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < GRID_SIZE and cell.y < GRID_SIZE


func _tool_name(tool: int) -> String:
	match tool:
		BuildTool.ROAD:
			return "дорога"
		BuildTool.RESIDENTIAL:
			return "жилая зона"
		BuildTool.COMMERCIAL:
			return "торговая зона"
		BuildTool.INDUSTRIAL:
			return "промышленная зона"
	return "объект"


func _update_hud() -> void:
	if stats_label != null:
		stats_label.text = "Бюджет: €%d    Жители: %d    Счастье: %d%%" % [cash, population, happiness]


func _set_status(message: String) -> void:
	if status_label != null:
		status_label.text = message
