extends Node3D

enum Mode { ROAD, ZONE, CAMERA, DEMOLISH }

const STARTING_CASH := 50000
const WORLD_SIZE := 5000.0
const SIMULATION_INTERVAL := 8.0
const WATER_LEVEL := -8.0
const LAKE_CENTER := Vector2(-50.0, -20.0)
const LAKE_RADII := Vector2(68.0, 46.0)
const ROAD_TYPES := [
	{"name":"Местная 2 полосы","width":6.0,"cost":95,"speed":30,"color":Color(0.20,0.22,0.24)},
	{"name":"Улица 4 полосы","width":10.0,"cost":155,"speed":40,"color":Color(0.18,0.20,0.22)},
	{"name":"Проспект 6 полос","width":14.0,"cost":230,"speed":50,"color":Color(0.16,0.18,0.20)},
	{"name":"Магистраль 4 полосы","width":12.0,"cost":260,"speed":80,"color":Color(0.13,0.15,0.17)},
	{"name":"Шоссе 6 полос","width":18.0,"cost":390,"speed":100,"color":Color(0.11,0.13,0.15)},
	{"name":"Односторонняя","width":4.5,"cost":85,"speed":40,"color":Color(0.22,0.23,0.24)},
	{"name":"Просёлочная","width":4.0,"cost":45,"speed":20,"color":Color(0.36,0.31,0.23)}
]
const ZONE_TYPES := [
	{"name":"Жилая низкая плотность","kind":"residential","density":1,"cost":22,"color":Color(0.34,0.62,0.34)},
	{"name":"Жилая средняя плотность","kind":"residential","density":2,"cost":38,"color":Color(0.25,0.53,0.31)},
	{"name":"Жилая высокая плотность","kind":"residential","density":3,"cost":58,"color":Color(0.18,0.43,0.27)},
	{"name":"Коммерческая низкая плотность","kind":"commercial","density":1,"cost":32,"color":Color(0.28,0.48,0.78)},
	{"name":"Коммерческая высокая плотность","kind":"commercial","density":3,"cost":55,"color":Color(0.20,0.36,0.72)},
	{"name":"Офисная застройка","kind":"office","density":3,"cost":62,"color":Color(0.40,0.52,0.78)},
	{"name":"Промышленная зона","kind":"industrial","density":1,"cost":30,"color":Color(0.76,0.58,0.25)},
	{"name":"Промышленность высокой плотности","kind":"industrial","density":2,"cost":46,"color":Color(0.68,0.43,0.19)},
	{"name":"Складская зона","kind":"industrial","density":1,"cost":28,"color":Color(0.55,0.53,0.47)},
	{"name":"Сельское хозяйство","kind":"farm","density":1,"cost":18,"color":Color(0.63,0.67,0.32)}
]

var mode: int = Mode.ROAD
var road_index := 0
var zone_index := 0
var cash := STARTING_CASH
var population := 0
var happiness := 72
var simulation_elapsed := 0.0

var camera_sensitivity := 1.5
var music_enabled := true
var effects_enabled := true
var music_volume := 0.42
var effects_volume := 0.72
var music_player: AudioStreamPlayer
var effects_player: AudioStreamPlayer
var music_stream: AudioStreamWAV
var ui_click_stream: AudioStreamWAV
var road_build_stream: AudioStreamWAV
var zone_build_stream: AudioStreamWAV

var world_root: Node3D
var camera: Camera3D
var camera_target := Vector3.ZERO
var camera_target_goal := Vector3.ZERO
var camera_yaw := deg_to_rad(45.0)
var camera_pitch := deg_to_rad(45.0)
var camera_distance := 220.0
var camera_distance_goal := 220.0
var camera_velocity := Vector3.ZERO

var roads: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var stats_label: Label
var status_label: Label
var camera_info_label: Label
var mode_label: Label
var road_picker: OptionButton
var zone_picker: OptionButton
var world_input_area: Control
var road_mode_button: Button
var zone_mode_button: Button
var camera_mode_button: Button
var demolish_mode_button: Button
var zoom_in_button: Button
var zoom_out_button: Button
var reset_camera_button: Button
var settings_button: Button
var settings_overlay: Control
var settings_close_button: Button
var sensitivity_slider: HSlider
var sensitivity_value_label: Label
var music_toggle: CheckBox
var effects_toggle: CheckBox
var music_volume_slider: HSlider
var effects_volume_slider: HSlider
var music_volume_label: Label
var effects_volume_label: Label
var drawing := false
var draw_armed := false
var pointer_down_screen := Vector2.ZERO
var draw_start := Vector3.ZERO
var draw_current := Vector3.ZERO
var preview_mesh: MeshInstance3D
var pointers: Dictionary = {}

func _ready() -> void:
	_load_settings()
	_build_world()
	_build_camera()
	_build_lighting()
	_build_audio()
	_build_hud()
	_update_camera(0.0)
	_update_hud()
	_set_status("Выберите инструмент. Дороги и районы строятся протягиванием пальца.")

func _process(delta: float) -> void:
	simulation_elapsed += delta
	if simulation_elapsed >= SIMULATION_INTERVAL:
		simulation_elapsed = 0.0
		_simulate_city()
	var camera_blend := 1.0 - exp(-delta * 2.2)
	camera_target = camera_target.lerp(camera_target_goal, camera_blend)
	camera_distance = lerpf(camera_distance, camera_distance_goal, camera_blend)
	_update_camera(delta)
	if drawing:
		_update_preview()
	if camera_info_label != null:
		camera_info_label.text = "Координаты: X %+.0f м  Z %+.0f м   |   Масштаб: %.0f м" % [camera_target.x, camera_target.z, camera_distance]

func _on_world_gui_input(event: InputEvent) -> void:
	# Full-screen transparent Control sits below the HUD. Only world-area
	# mouse events (including Android touch-to-mouse emulation) arrive here.
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pointer_down(-1, event.position)
			elif pointers.has(-1):
				_pointer_up(-1, event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(0.88)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.12)
	elif event is InputEventMouseMotion and pointers.has(-1):
		_pointer_move(-1, event.position)
	if world_input_area != null:
		world_input_area.accept_event()

func _zoom_camera(factor: float) -> void:
	camera_distance_goal = clampf(camera_distance_goal * factor, 45.0, 520.0)
	_set_status("Масштаб камеры: %.0f м" % camera_distance_goal)

func _reset_camera() -> void:
	camera_target_goal = Vector3.ZERO
	camera_distance_goal = 220.0
	camera_yaw = deg_to_rad(45.0)
	camera_pitch = deg_to_rad(45.0)
	_set_status("Обзор возвращён к стартовой точке.")

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	var terrain := MeshInstance3D.new()
	terrain.name = "ProceduralTerrain"
	terrain.mesh = _make_terrain_mesh()
	terrain.material_override = _make_terrain_material()
	world_root.add_child(terrain)
	_add_lake()
	_add_tree_clusters()
	preview_mesh = MeshInstance3D.new()
	preview_mesh.name = "BuildPreview"
	preview_mesh.visible = false
	world_root.add_child(preview_mesh)

func _terrain_height(x: float, z: float) -> float:
	var rolling := sin(x * 0.004 + 0.4) * cos(z * 0.0037 - 0.2) * 1.2
	var hill_a := 44.0 * exp(-0.5 * (pow((x - 55.0) / 75.0, 2.0) + pow((z + 105.0) / 75.0, 2.0)))
	var hill_b := 36.0 * exp(-0.5 * (pow((x + 105.0) / 75.0, 2.0) + pow((z - 55.0) / 75.0, 2.0)))
	var hill_c := 14.0 * exp(-0.5 * (pow((x + 35.0) / 70.0, 2.0) + pow((z + 150.0) / 70.0, 2.0)))
	var lake_basin := 40.0 * exp(-0.5 * (pow((x - LAKE_CENTER.x) / 84.0, 2.0) + pow((z - LAKE_CENTER.y) / 58.0, 2.0)))
	return rolling + hill_a + hill_b + hill_c - lake_basin

func _terrain_color_at(x: float, z: float, elevation: float) -> Color:
	var broad := sin(x * 0.0058 + sin(z * 0.0031)) * 0.5 + cos(z * 0.0064 - sin(x * 0.0028)) * 0.5
	var patch := sin(x * 0.021 + z * 0.012) * cos(z * 0.018 - x * 0.009)
	var blend := clampf(0.50 + broad * 0.34 + patch * 0.16, 0.0, 1.0)
	var color := Color(0.22, 0.34, 0.19).lerp(Color(0.52, 0.63, 0.36), blend)
	if elevation > 15.0:
		var rocky := clampf((elevation - 15.0) / 46.0, 0.0, 0.82)
		color = color.lerp(Color(0.48, 0.48, 0.43), rocky)
	return color

func _make_terrain_mesh() -> ArrayMesh:
	var subdivisions := 240
	var step := WORLD_SIZE / float(subdivisions)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for z_index in range(subdivisions + 1):
		for x_index in range(subdivisions + 1):
			var x := -WORLD_SIZE * 0.5 + float(x_index) * step
			var z := -WORLD_SIZE * 0.5 + float(z_index) * step
			var height := _terrain_height(x, z)
			vertices.append(Vector3(x, height, z))
			var slope_x := (_terrain_height(x + 2.0, z) - _terrain_height(x - 2.0, z)) / 4.0
			var slope_z := (_terrain_height(x, z + 2.0) - _terrain_height(x, z - 2.0)) / 4.0
			normals.append(Vector3(-slope_x, 1.0, -slope_z).normalized())
			colors.append(_terrain_color_at(x, z, height))
			uvs.append(Vector2(float(x_index) / float(subdivisions) * 16.0, float(z_index) / float(subdivisions) * 16.0))
	for z_index in range(subdivisions):
		for x_index in range(subdivisions):
			var a := z_index * (subdivisions + 1) + x_index
			var b := a + 1
			var c := a + subdivisions + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a, c, d, a, d, b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return terrain_mesh

func _make_grass_texture() -> Texture2D:
	# Small seamless RGBA tile: the vertex colors supply broad land patches,
	# while this tile adds fine grass grain without a custom mobile shader.
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var u := TAU * float(x) / float(size - 1)
			var v := TAU * float(y) / float(size - 1)
			# Periodic hash keeps the tile seamless while avoiding a visible grid.
			var wrapped_x := float(posmod(x, size - 1))
			var wrapped_y := float(posmod(y, size - 1))
			var hash_value := sin(wrapped_x * 127.1 + wrapped_y * 311.7) * 43758.5453
			var grain: float = hash_value - floor(hash_value)
			var broad := sin(u * 3.0 + cos(v * 2.0)) * cos(v * 4.0 + sin(u * 2.0))
			var value := 0.93 + broad * 0.025 + (grain - 0.5) * 0.07
			image.set_pixel(x, y, Color(value * 0.94, value, value * 0.82, 1.0))
	return ImageTexture.create_from_image(image)

func _make_terrain_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _make_grass_texture()
	material.roughness = 1.0
	# Procedural terrain indices use a generated grid; keep both sides visible
	# on mobile renderers and rely on the explicit upward vertex normals.
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _lake_radius_factor(angle: float) -> float:
	return 1.0 + 0.055 * sin(angle * 3.0 + 0.4) + 0.028 * cos(angle * 5.0 - 0.7)

func _add_lake() -> void:
	var shore := MeshInstance3D.new()
	shore.name = "NaturalLakeShore"
	shore.mesh = _make_lake_shore_mesh()
	var shore_material := StandardMaterial3D.new()
	shore_material.albedo_color = Color(0.57, 0.49, 0.32)
	shore_material.roughness = 1.0
	shore_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shore.material_override = shore_material
	world_root.add_child(shore)

	var water := MeshInstance3D.new()
	water.name = "PondWater"
	water.mesh = _make_ellipse_mesh(LAKE_CENTER.x, LAKE_CENTER.y, LAKE_RADII.x, LAKE_RADII.y, WATER_LEVEL)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.075, 0.29, 0.40)
	water_material.roughness = 0.20
	water_material.metallic = 0.0
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.material_override = water_material
	world_root.add_child(water)

func _make_lake_shore_mesh() -> ArrayMesh:
	var segments := 96
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var factor := _lake_radius_factor(angle)
		var inner_x := LAKE_CENTER.x + cos(angle) * LAKE_RADII.x * factor
		var inner_z := LAKE_CENTER.y + sin(angle) * LAKE_RADII.y * factor
		var outer_x := LAKE_CENTER.x + cos(angle) * (LAKE_RADII.x + 13.0) * factor
		var outer_z := LAKE_CENTER.y + sin(angle) * (LAKE_RADII.y + 10.0) * factor
		vertices.append(Vector3(inner_x, WATER_LEVEL + 0.08, inner_z))
		vertices.append(Vector3(outer_x, _terrain_height(outer_x, outer_z) + 0.25, outer_z))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(segments):
		var current := i * 2
		var next := ((i + 1) % segments) * 2
		indices.append_array(PackedInt32Array([current, next, next + 1, current, next + 1, current + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _make_ellipse_mesh(center_x: float, center_z: float, radius_x: float, radius_z: float, y: float) -> ArrayMesh:
	var segments := 96
	var vertices := PackedVector3Array([Vector3(center_x, y, center_z)])
	var normals := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var factor := _lake_radius_factor(angle)
		vertices.append(Vector3(center_x + cos(angle) * radius_x * factor, y, center_z + sin(angle) * radius_z * factor))
		normals.append(Vector3.UP)
	for i in range(segments):
		var current := i + 1
		var next := ((i + 1) % segments) + 1
		indices.append_array(PackedInt32Array([0, next, current]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

func _add_tree_clusters() -> void:
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.26, 0.17, 0.10)
	var leaf_materials: Array[StandardMaterial3D] = []
	for leaf_color in [Color(0.10, 0.29, 0.16), Color(0.16, 0.38, 0.20), Color(0.24, 0.43, 0.22)]:
		var leaf_material := StandardMaterial3D.new()
		leaf_material.albedo_color = leaf_color
		leaf_material.roughness = 1.0
		leaf_materials.append(leaf_material)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.28
	trunk_mesh.bottom_radius = 0.42
	trunk_mesh.height = 3.8
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.15
	crown_mesh.height = 4.2
	var tree_positions := [
		Vector2(-150, -105), Vector2(-175, -60), Vector2(-180, -5), Vector2(-140, 45),
		Vector2(-105, 85), Vector2(-55, 95), Vector2(5, 95), Vector2(75, 80),
		Vector2(125, 45), Vector2(165, 5), Vector2(175, -45), Vector2(160, -100),
		Vector2(130, -155), Vector2(85, -185), Vector2(25, -190), Vector2(-35, -180),
		Vector2(-90, -165), Vector2(-140, -145), Vector2(210, -105), Vector2(220, -55),
		Vector2(-210, 35), Vector2(-185, 105), Vector2(195, 95), Vector2(235, 25)
	]
	for i in range(tree_positions.size()):
		var position_2d: Vector2 = tree_positions[i]
		if _is_water_point(Vector3(position_2d.x, 0.0, position_2d.y)):
			continue
		var tree := Node3D.new()
		tree.position = Vector3(position_2d.x, _terrain_height(position_2d.x, position_2d.y), position_2d.y)
		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.9
		trunk.material_override = trunk_material
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		crown.mesh = crown_mesh
		crown.position.y = 4.7
		crown.scale = Vector3(1.0 + float(i % 3) * 0.13, 1.0 + float(i % 2) * 0.18, 1.0 + float(i % 4) * 0.08)
		crown.material_override = leaf_materials[i % leaf_materials.size()]
		tree.add_child(crown)
		world_root.add_child(tree)

func _is_water_point(point: Vector3) -> bool:
	var normalized_x := (point.x - LAKE_CENTER.x) / LAKE_RADII.x
	var normalized_z := (point.z - LAKE_CENTER.y) / LAKE_RADII.y
	return normalized_x * normalized_x + normalized_z * normalized_z <= 1.0

func _segment_crosses_water(a: Vector3, b: Vector3) -> bool:
	var sample_count := maxi(2, int(ceil(a.distance_to(b) / 8.0)))
	for i in range(sample_count + 1):
		if _is_water_point(a.lerp(b, float(i) / float(sample_count))):
			return true
	return false

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "OrbitCamera"
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 6000.0
	add_child(camera)
	camera.make_current()

func _build_lighting() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.075, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.82, 0.88)
	environment.ambient_light_energy = 1.0
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	# Transparent full-screen input surface below all HUD controls.
	world_input_area = Control.new()
	world_input_area.name = "WorldInputArea"
	world_input_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_input_area.mouse_filter = Control.MOUSE_FILTER_STOP
	world_input_area.focus_mode = Control.FOCUS_NONE
	world_input_area.gui_input.connect(_on_world_gui_input)
	layer.add_child(world_input_area)

	var top := PanelContainer.new()
	top.name = "TopHUD"
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 10
	top.offset_right = -12
	top.offset_bottom = 98
	top.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(top)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 3)
	top.add_child(top_box)
	var header := HBoxContainer.new()
	top_box.add_child(header)
	var title := Label.new()
	title.text = "SKYLINE MOBILE"
	title.add_theme_font_size_override("font_size", 22)
	header.add_child(title)
	stats_label = Label.new()
	stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label.add_theme_font_size_override("font_size", 16)
	header.add_child(stats_label)
	settings_button = _make_button("⚙", _open_settings)
	settings_button.name = "SettingsButton"
	settings_button.custom_minimum_size = Vector2(48, 42)
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(settings_button)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	top_box.add_child(status_label)
	camera_info_label = Label.new()
	camera_info_label.add_theme_font_size_override("font_size", 12)
	camera_info_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.82))
	top_box.add_child(camera_info_label)

	var bottom := PanelContainer.new()
	bottom.name = "BottomHUD"
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_top = -198
	bottom.offset_right = -10
	bottom.offset_bottom = -10
	bottom.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	bottom.add_child(column)
	var modes := HBoxContainer.new()
	column.add_child(modes)
	road_mode_button = _make_button("Дороги", _set_mode.bind(Mode.ROAD))
	road_mode_button.name = "RoadModeButton"
	modes.add_child(road_mode_button)
	zone_mode_button = _make_button("Зоны", _set_mode.bind(Mode.ZONE))
	zone_mode_button.name = "ZoneModeButton"
	modes.add_child(zone_mode_button)
	camera_mode_button = _make_button("Камера", _set_mode.bind(Mode.CAMERA))
	camera_mode_button.name = "CameraModeButton"
	modes.add_child(camera_mode_button)
	demolish_mode_button = _make_button("Снос", _set_mode.bind(Mode.DEMOLISH))
	demolish_mode_button.name = "DemolishModeButton"
	modes.add_child(demolish_mode_button)

	var selectors := HBoxContainer.new()
	column.add_child(selectors)
	road_picker = OptionButton.new()
	road_picker.name = "RoadTypePicker"
	road_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for road in ROAD_TYPES:
		road_picker.add_item(road.name)
	road_picker.item_selected.connect(func(index: int): road_index = index)
	selectors.add_child(road_picker)
	zone_picker = OptionButton.new()
	zone_picker.name = "ZoneTypePicker"
	zone_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for zone in ZONE_TYPES:
		zone_picker.add_item(zone.name)
	zone_picker.item_selected.connect(func(index: int): zone_index = index)
	selectors.add_child(zone_picker)

	var camera_controls := HBoxContainer.new()
	camera_controls.add_theme_constant_override("separation", 8)
	column.add_child(camera_controls)
	zoom_out_button = _make_button("−  Отдалить", _zoom_camera.bind(1.22))
	zoom_out_button.name = "ZoomOutButton"
	camera_controls.add_child(zoom_out_button)
	zoom_in_button = _make_button("+  Приблизить", _zoom_camera.bind(0.82))
	zoom_in_button.name = "ZoomInButton"
	camera_controls.add_child(zoom_in_button)
	reset_camera_button = _make_button("Сброс обзора", _reset_camera)
	reset_camera_button.name = "ResetCameraButton"
	camera_controls.add_child(reset_camera_button)

	_build_settings_overlay(layer)

func _build_settings_overlay(layer: CanvasLayer) -> void:
	settings_overlay = Control.new()
	settings_overlay.name = "SettingsOverlay"
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_overlay.visible = false
	layer.add_child(settings_overlay)

	var shade := ColorRect.new()
	shade.name = "DimBackground"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.025, 0.04, 0.76)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_overlay.add_child(shade)

	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -220
	panel.offset_top = -235
	panel.offset_right = 220
	panel.offset_bottom = 235
	panel.add_theme_stylebox_override("panel", _panel_style())
	settings_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	panel.add_child(content)
	var heading := HBoxContainer.new()
	content.add_child(heading)
	var heading_label := Label.new()
	heading_label.text = "НАСТРОЙКИ"
	heading_label.add_theme_font_size_override("font_size", 21)
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_label)
	settings_close_button = _make_button("✕", _close_settings)
	settings_close_button.name = "SettingsCloseButton"
	settings_close_button.custom_minimum_size = Vector2(48, 40)
	settings_close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	heading.add_child(settings_close_button)

	var camera_section := Label.new()
	camera_section.text = "КАМЕРА"
	camera_section.add_theme_font_size_override("font_size", 14)
	camera_section.add_theme_color_override("font_color", Color(0.55, 0.78, 0.91))
	content.add_child(camera_section)
	sensitivity_value_label = Label.new()
	sensitivity_value_label.text = "Чувствительность: %.2f×" % camera_sensitivity
	content.add_child(sensitivity_value_label)
	sensitivity_slider = HSlider.new()
	sensitivity_slider.name = "CameraSensitivitySlider"
	sensitivity_slider.min_value = 0.5
	sensitivity_slider.max_value = 2.5
	sensitivity_slider.step = 0.05
	sensitivity_slider.value = camera_sensitivity
	sensitivity_slider.custom_minimum_size = Vector2(0, 28)
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	sensitivity_slider.drag_ended.connect(_on_settings_slider_released)
	content.add_child(sensitivity_slider)
	var sensitivity_hint := Label.new()
	sensitivity_hint.text = "0,5× — медленно     2,5× — быстро"
	sensitivity_hint.add_theme_font_size_override("font_size", 11)
	sensitivity_hint.add_theme_color_override("font_color", Color(0.65, 0.73, 0.78))
	content.add_child(sensitivity_hint)

	var audio_section := Label.new()
	audio_section.text = "ЗВУК"
	audio_section.add_theme_font_size_override("font_size", 14)
	audio_section.add_theme_color_override("font_color", Color(0.55, 0.78, 0.91))
	content.add_child(audio_section)
	music_toggle = CheckBox.new()
	music_toggle.text = "Фоновая музыка"
	music_toggle.button_pressed = music_enabled
	music_toggle.toggled.connect(_on_music_toggled)
	content.add_child(music_toggle)
	music_volume_label = Label.new()
	music_volume_label.text = "Громкость музыки: %d%%" % int(round(music_volume * 100.0))
	content.add_child(music_volume_label)
	music_volume_slider = HSlider.new()
	music_volume_slider.name = "MusicVolumeSlider"
	music_volume_slider.min_value = 0.0
	music_volume_slider.max_value = 1.0
	music_volume_slider.step = 0.05
	music_volume_slider.value = music_volume
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	music_volume_slider.drag_ended.connect(_on_settings_slider_released)
	content.add_child(music_volume_slider)

	effects_toggle = CheckBox.new()
	effects_toggle.text = "Звуковые эффекты"
	effects_toggle.button_pressed = effects_enabled
	effects_toggle.toggled.connect(_on_effects_toggled)
	content.add_child(effects_toggle)
	effects_volume_label = Label.new()
	effects_volume_label.text = "Громкость эффектов: %d%%" % int(round(effects_volume * 100.0))
	content.add_child(effects_volume_label)
	effects_volume_slider = HSlider.new()
	effects_volume_slider.name = "EffectsVolumeSlider"
	effects_volume_slider.min_value = 0.0
	effects_volume_slider.max_value = 1.0
	effects_volume_slider.step = 0.05
	effects_volume_slider.value = effects_volume
	effects_volume_slider.value_changed.connect(_on_effects_volume_changed)
	effects_volume_slider.drag_ended.connect(_on_settings_slider_released)
	content.add_child(effects_volume_slider)

	var footer := Label.new()
	footer.text = "Настройки сохраняются автоматически."
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.65, 0.73, 0.78))
	content.add_child(footer)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		camera_sensitivity = clampf(float(config.get_value("camera", "sensitivity", 1.5)), 0.5, 2.5)
		music_enabled = bool(config.get_value("audio", "music_enabled", true))
		effects_enabled = bool(config.get_value("audio", "effects_enabled", true))
		music_volume = clampf(float(config.get_value("audio", "music_volume", 0.42)), 0.0, 1.0)
		effects_volume = clampf(float(config.get_value("audio", "effects_volume", 0.72)), 0.0, 1.0)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("camera", "sensitivity", camera_sensitivity)
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "effects_enabled", effects_enabled)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	var save_error := config.save("user://settings.cfg")
	if save_error != OK:
		push_warning("Could not save Skyline Mobile settings: %s" % error_string(save_error))

func _open_settings() -> void:
	settings_overlay.visible = true

func _close_settings() -> void:
	settings_overlay.visible = false

func _on_sensitivity_changed(value: float) -> void:
	camera_sensitivity = clampf(value, 0.5, 2.5)
	if sensitivity_value_label != null:
		sensitivity_value_label.text = "Чувствительность: %.2f×" % camera_sensitivity
	_save_settings()

func _on_settings_slider_released(_changed: bool) -> void:
	_save_settings()

func _on_music_toggled(enabled: bool) -> void:
	music_enabled = enabled
	_apply_audio_settings()
	_save_settings()
	if effects_enabled:
		_play_sfx(ui_click_stream)

func _on_effects_toggled(enabled: bool) -> void:
	effects_enabled = enabled
	_apply_audio_settings()
	_save_settings()
	if enabled:
		_play_sfx(ui_click_stream)

func _on_music_volume_changed(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	if music_volume_label != null:
		music_volume_label.text = "Громкость музыки: %d%%" % int(round(music_volume * 100.0))
	_apply_audio_settings()
	_save_settings()

func _on_effects_volume_changed(value: float) -> void:
	effects_volume = clampf(value, 0.0, 1.0)
	if effects_volume_label != null:
		effects_volume_label.text = "Громкость эффектов: %d%%" % int(round(effects_volume * 100.0))
	_apply_audio_settings()
	_save_settings()

func _apply_audio_settings() -> void:
	if music_player != null:
		music_player.volume_db = linear_to_db(maxf(music_volume, 0.001))
		if music_enabled and not music_player.playing:
			music_player.play()
		elif not music_enabled and music_player.playing:
			music_player.stop()
	if effects_player != null:
		effects_player.volume_db = linear_to_db(maxf(effects_volume, 0.001))

func _build_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusic"
	music_stream = _make_ambient_music()
	music_player.stream = music_stream
	add_child(music_player)

	effects_player = AudioStreamPlayer.new()
	effects_player.name = "SoundEffects"
	ui_click_stream = _make_effect_stream(560.0, 760.0, 0.11, 0.16)
	road_build_stream = _make_effect_stream(120.0, 185.0, 0.30, 0.22)
	zone_build_stream = _make_effect_stream(340.0, 520.0, 0.20, 0.14)
	add_child(effects_player)
	_apply_audio_settings()

func _make_ambient_music() -> AudioStreamWAV:
	var sample_rate := 11025
	var duration := 8.0
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var slow_breath := 0.86 + 0.14 * sin(TAU * time / duration)
		var low := sin(TAU * 55.0 * time) * 0.20
		var tone_a := sin(TAU * 110.0 * time) * 0.26
		var tone_b := sin(TAU * 137.5 * time) * 0.14
		var tone_c := sin(TAU * 165.0 * time) * 0.12
		var tone_d := sin(TAU * 220.0 * time) * 0.07
		var sample_value := int(round(clampf((low + tone_a + tone_b + tone_c + tone_d) * slow_breath * 0.15, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 2, sample_value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	stream.data = data
	return stream

func _make_effect_stream(start_frequency: float, end_frequency: float, duration: float, amplitude: float) -> AudioStreamWAV:
	var sample_rate := 11025
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var phase := TAU * (start_frequency * time + (end_frequency - start_frequency) * time * time / (2.0 * duration))
		var envelope := pow(1.0 - float(i) / float(sample_count), 2.0)
		var sample_value := int(round(sin(phase) * envelope * amplitude * 32767.0))
		data.encode_s16(i * 2, sample_value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _play_sfx(stream: AudioStreamWAV) -> void:
	if not effects_enabled or effects_player == null or stream == null:
		return
	effects_player.stream = stream
	effects_player.volume_db = linear_to_db(maxf(effects_volume, 0.001))
	effects_player.play()

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.07, 0.095, 0.94)
	style.border_color = Color(0.25, 0.38, 0.46, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _make_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 16)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_play_button_sfx)
	button.pressed.connect(callback)
	return button

func _play_button_sfx() -> void:
	_play_sfx(ui_click_stream)

func _set_mode(next_mode: int) -> void:
	mode = next_mode
	for road in roads:
		var road_node: Node = road.node
		if is_instance_valid(road_node):
			var guides := road_node.get_node_or_null("ZoningGuides") as Node3D
			if guides != null:
				guides.visible = mode == Mode.ZONE
	drawing = false
	draw_armed = false
	preview_mesh.visible = false
	match mode:
		Mode.ROAD:
			_set_status("Дороги: протяните линию или коснитесь начала, затем конца дороги.")
		Mode.ZONE:
			_set_status("Зоны: протяните прямоугольник или коснитесь двух его противоположных углов.")
		Mode.CAMERA:
			_set_status("Камера: медленное движение одним пальцем; масштаб двумя пальцами или кнопками ниже.")
		Mode.DEMOLISH:
			_set_status("Снос: коснитесь дороги или зоны.")
	_update_hud()

func _pointer_down(id: int, screen: Vector2) -> void:
	pointers[id] = {"position": screen, "previous": screen}
	if mode == Mode.CAMERA:
		return
	var hit: Variant = _screen_to_ground(screen)
	if hit == null:
		if mode in [Mode.ROAD, Mode.ZONE]:
			_set_status("Не удалось определить поверхность. Коснитесь открытого участка карты.")
		return
	if mode in [Mode.ROAD, Mode.ZONE] and _is_water_point(hit):
		_set_status("Это водоём. Строительство на воде пока недоступно.")
		return
	if mode in [Mode.ROAD, Mode.ZONE]:
		drawing = true
		pointer_down_screen = screen
		var adjusted_hit: Vector3 = Vector3(hit.x, hit.y, hit.z)
		if mode == Mode.ROAD:
			adjusted_hit = _snap_to_road_network(adjusted_hit)
		if not draw_armed:
			draw_start = adjusted_hit
		draw_current = adjusted_hit
		_update_preview()
	elif mode == Mode.DEMOLISH:
		_demolish_at(hit)

func _pointer_move(id: int, screen: Vector2) -> void:
	if not pointers.has(id):
		return
	var pointer: Dictionary = pointers[id]
	var previous: Vector2 = pointer["position"]
	pointer["previous"] = previous
	pointer["position"] = screen
	pointers[id] = pointer
	if mode == Mode.CAMERA:
		_pan_camera(screen - previous)
	elif drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			draw_current = _snap_to_road_network(hit) if mode == Mode.ROAD else hit
			_update_preview()

func _pointer_up(id: int, screen: Vector2) -> void:
	if not pointers.has(id):
		return
	if drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			draw_current = _snap_to_road_network(hit) if mode == Mode.ROAD else hit
		var dragged := pointer_down_screen.distance_to(screen) >= 14.0
		if dragged or draw_armed:
			_commit_drawing()
		else:
			draw_armed = true
			drawing = false
			preview_mesh.visible = false
			_set_status("Начальная точка выбрана. Коснитесь конечной точки или протяните линию.")
	pointers.erase(id)
	if pointers.is_empty():
		drawing = false
		preview_mesh.visible = false

func _pan_camera(screen_delta: Vector2) -> void:
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var forward := Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
	var scale := camera_distance_goal * 0.00045 * camera_sensitivity
	var movement := (-right * screen_delta.x + forward * screen_delta.y) * scale
	camera_target_goal += movement * 0.50
	camera_velocity = Vector3.ZERO

func _update_camera(_delta: float) -> void:
	var horizontal := camera_distance * cos(camera_pitch)
	var offset := Vector3(
		sin(camera_yaw) * horizontal,
		camera_distance * sin(camera_pitch),
		cos(camera_yaw) * horizontal
	)
	camera.position = camera_target + offset
	camera.look_at(camera_target, Vector3.UP)

func _screen_to_ground(screen: Vector2) -> Variant:
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	if direction.y >= -0.00001:
		return null
	var previous_distance := 0.0
	var current_distance := 8.0
	for sample_index in range(700):
		var sample_point := origin + direction * current_distance
		if absf(sample_point.x) > WORLD_SIZE * 0.5 or absf(sample_point.z) > WORLD_SIZE * 0.5:
			return null
		if sample_point.y <= _terrain_height(sample_point.x, sample_point.z):
			var low := previous_distance
			var high := current_distance
			for refine_index in range(14):
				var middle := (low + high) * 0.5
				var candidate := origin + direction * middle
				if candidate.y > _terrain_height(candidate.x, candidate.z):
					low = middle
				else:
					high = middle
			var hit := origin + direction * high
			hit.y = _terrain_height(hit.x, hit.z)
			return hit
		previous_distance = current_distance
		current_distance += 8.0
	return null

func _update_preview() -> void:
	if mode == Mode.ROAD:
		preview_mesh.mesh = _make_strip(draw_start, draw_current, float(ROAD_TYPES[road_index].width), 1.45, Color(0.85, 0.88, 0.9, 0.65))
	else:
		preview_mesh.mesh = _make_rectangle(draw_start, draw_current, 0.95, Color(0.3, 0.85, 0.5, 0.35))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.9, 0.95, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	preview_mesh.material_override = material
	preview_mesh.visible = true

func _commit_drawing() -> void:
	draw_armed = false
	if mode == Mode.ROAD:
		draw_start = _snap_to_road_network(draw_start)
		draw_current = _snap_to_road_network(draw_current)
		if _segment_crosses_water(draw_start, draw_current):
			_set_status("Нельзя проложить дорогу через водоём. Мосты появятся в следующем этапе.")
			return
	elif mode == Mode.ZONE and (_is_water_point(draw_start) or _is_water_point(draw_current)):
		_set_status("Нельзя разместить участок на воде.")
		return
	if draw_start.distance_to(draw_current) < 2.0:
		_set_status("Протяните линию или выделите участок большего размера.")
		return
	if mode == Mode.ROAD:
		var road: Dictionary = ROAD_TYPES[road_index]
		var length := draw_start.distance_to(draw_current)
		var cost := int(ceil(length * float(road.cost) / 10.0))
		if cash < cost:
			_set_status("Недостаточно средств. Требуется €%d." % cost)
			return
		var road_root := Node3D.new()
		road_root.name = "Road_%d" % roads.size()
		var mesh := MeshInstance3D.new()
		mesh.name = "Asphalt"
		mesh.mesh = _make_strip(draw_start, draw_current, float(road.width), 1.05, road.color)
		var material := StandardMaterial3D.new()
		material.albedo_color = road.color
		material.roughness = 0.95
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material
		road_root.add_child(mesh)
		var marking := MeshInstance3D.new()
		marking.name = "CenterMarking"
		marking.mesh = _make_strip(draw_start, draw_current, 0.28, 1.38, Color(0.88, 0.82, 0.58))
		var marking_material := StandardMaterial3D.new()
		marking_material.albedo_color = Color(0.88, 0.82, 0.58)
		marking_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marking_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		marking.material_override = marking_material
		road_root.add_child(marking)
		world_root.add_child(road_root)
		var zoning_guides := _create_zoning_guides(draw_start, draw_current, float(road.width))
		road_root.add_child(zoning_guides)
		zoning_guides.visible = mode == Mode.ZONE
		roads.append({"start":draw_start,"end":draw_current,"width":float(road.width),"type":road_index,"cost":cost,"node":road_root})
		cash -= cost
		_set_status("%s построена. Длина %.0f м, стоимость €%d." % [road.name, length, cost])
		_play_sfx(road_build_stream)
	elif mode == Mode.ZONE:
		var zone_type: Dictionary = ZONE_TYPES[zone_index]
		var area := absf(draw_current.x - draw_start.x) * absf(draw_current.z - draw_start.z)
		var cost := int(ceil(area * float(zone_type.cost) / 100.0))
		if area < 16.0:
			_set_status("Участок слишком мал.")
			return
		if cash < cost:
			_set_status("Недостаточно средств. Требуется €%d." % cost)
			return
		var mesh := MeshInstance3D.new()
		mesh.name = "Zone_%d" % zones.size()
		mesh.mesh = _make_rectangle(draw_start, draw_current, 0.85, zone_type.color)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(zone_type.color.r, zone_type.color.g, zone_type.color.b, 0.38)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material
		world_root.add_child(mesh)
		zones.append({"start":draw_start,"end":draw_current,"data":zone_type,"cost":cost,"node":mesh,"buildings":[],"growth":0})
		cash -= cost
		_set_status("%s: участок %.0f м², €%d." % [zone_type.name, area, cost])
		_play_sfx(zone_build_stream)
	_update_hud()
	preview_mesh.visible = false
	drawing = false

func _make_strip(a: Vector3, b: Vector3, width: float, y: float, _color: Color) -> ArrayMesh:
	var direction := Vector2(b.x - a.x, b.z - a.z)
	if direction.length() < 0.01:
		direction = Vector2(0.01, 0.0)
	var length := direction.length()
	direction = direction.normalized()
	var side := Vector2(-direction.y, direction.x) * width * 0.5
	var sections := clampi(int(ceil(length / 10.0)), 1, 320)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(sections + 1):
		var t := float(i) / float(sections)
		var center := a.lerp(b, t)
		var left_x := center.x + side.x
		var left_z := center.z + side.y
		var right_x := center.x - side.x
		var right_z := center.z - side.y
		vertices.append(Vector3(left_x, _terrain_height(left_x, left_z) + y, left_z))
		vertices.append(Vector3(right_x, _terrain_height(right_x, right_z) + y, right_z))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(sections):
		var start := i * 2
		indices.append_array(PackedInt32Array([start, start + 2, start + 3, start, start + 3, start + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var road_mesh := ArrayMesh.new()
	road_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return road_mesh

func _make_rectangle(a: Vector3, b: Vector3, y: float, _color: Color) -> ArrayMesh:
	var min_x := minf(a.x, b.x)
	var max_x := maxf(a.x, b.x)
	var min_z := minf(a.z, b.z)
	var max_z := maxf(a.z, b.z)
	var subdivisions := 18
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for z_index in range(subdivisions + 1):
		for x_index in range(subdivisions + 1):
			var x := lerpf(min_x, max_x, float(x_index) / float(subdivisions))
			var z := lerpf(min_z, max_z, float(z_index) / float(subdivisions))
			vertices.append(Vector3(x, _terrain_height(x, z) + y, z))
			normals.append(Vector3.UP)
	for z_index in range(subdivisions):
		for x_index in range(subdivisions):
			var index := z_index * (subdivisions + 1) + x_index
			var next_row := index + subdivisions + 1
			indices.append_array(PackedInt32Array([index, next_row, next_row + 1, index, next_row + 1, index + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var zone_mesh := ArrayMesh.new()
	zone_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return zone_mesh

func _quad_mesh(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a,d,c,a,c,b])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _create_zoning_guides(road_start: Vector3, road_end: Vector3, road_width: float) -> Node3D:
	var guides := Node3D.new()
	guides.name = "ZoningGuides"
	guides.visible = false
	var direction := Vector2(road_end.x - road_start.x, road_end.z - road_start.z)
	var road_length := direction.length()
	if road_length < 2.0:
		return guides
	direction = direction.normalized()
	var normal := Vector2(-direction.y, direction.x)
	var parcel_length := 20.0
	var parcel_count := clampi(int(ceil(road_length / parcel_length)), 1, 36)
	var depth := 20.0
	var offset := road_width * 0.5 + 2.5
	var guide_material := StandardMaterial3D.new()
	guide_material.albedo_color = Color(0.34, 0.72, 0.40, 0.24)
	guide_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	guide_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	guide_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var divider_material := StandardMaterial3D.new()
	divider_material.albedo_color = Color(0.78, 0.88, 0.68, 0.60)
	divider_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	divider_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	divider_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side_index in range(2):
		var side_sign: float = -1.0 if side_index == 0 else 1.0
		var side_offset: Vector2 = normal * (offset * side_sign)
		for parcel_index in range(parcel_count):
			var along_start: float = minf(float(parcel_index) * parcel_length, road_length)
			var along_end: float = minf(float(parcel_index + 1) * parcel_length, road_length)
			var near_start_2d: Vector2 = Vector2(road_start.x, road_start.z) + direction * along_start + side_offset
			var near_end_2d: Vector2 = Vector2(road_start.x, road_start.z) + direction * along_end + side_offset
			var far_start_2d: Vector2 = near_start_2d + normal * (depth * side_sign)
			var far_end_2d: Vector2 = near_end_2d + normal * (depth * side_sign)
			var near_start: Vector3 = Vector3(near_start_2d.x, _terrain_height(near_start_2d.x, near_start_2d.y) + 1.25, near_start_2d.y)
			var near_end: Vector3 = Vector3(near_end_2d.x, _terrain_height(near_end_2d.x, near_end_2d.y) + 1.25, near_end_2d.y)
			var far_start: Vector3 = Vector3(far_start_2d.x, _terrain_height(far_start_2d.x, far_start_2d.y) + 1.25, far_start_2d.y)
			var far_end: Vector3 = Vector3(far_end_2d.x, _terrain_height(far_end_2d.x, far_end_2d.y) + 1.25, far_end_2d.y)
			var lot := MeshInstance3D.new()
			lot.name = "Parcel_%d_%d" % [side_index, parcel_index]
			lot.mesh = _quad_mesh(near_start, near_end, far_end, far_start)
			lot.material_override = guide_material
			guides.add_child(lot)
			var divider := MeshInstance3D.new()
			divider.name = "ParcelDivider_%d_%d" % [side_index, parcel_index]
			divider.mesh = _make_strip(near_start, far_start, 0.28, 1.45, Color.WHITE)
			divider.material_override = divider_material
			guides.add_child(divider)
	return guides

func _snap_to_road_network(point: Vector3) -> Vector3:
	var best_point := point
	var best_distance := clampf(camera_distance_goal * 0.075, 12.0, 22.0)
	for road in roads:
		var a: Vector3 = road.start
		var b: Vector3 = road.end
		var segment := Vector2(b.x-a.x,b.z-a.z)
		var p := Vector2(point.x-a.x,point.z-a.z)
		var t := clampf(p.dot(segment) / maxf(segment.length_squared(),0.001),0.0,1.0)
		var closest_2d := Vector2(a.x,a.z) + segment*t
		var candidate_points: Array[Vector2] = [closest_2d, Vector2(a.x, a.z), Vector2(b.x, b.z)]
		for candidate in candidate_points:
			var distance := Vector2(point.x,point.z).distance_to(candidate)
			if distance < best_distance:
				best_distance = distance
				best_point = Vector3(candidate.x, _terrain_height(candidate.x, candidate.y), candidate.y)
	return best_point

func _demolish_at(point: Vector3) -> void:
	var nearest_index := -1
	var nearest_distance := 12.0
	var nearest_is_road := false
	for i in range(roads.size()):
		var road: Dictionary = roads[i]
		var a: Vector3 = road.start
		var b: Vector3 = road.end
		var segment := Vector2(b.x-a.x,b.z-a.z)
		var p := Vector2(point.x-a.x,point.z-a.z)
		var t := clampf(p.dot(segment) / maxf(segment.length_squared(),0.001),0.0,1.0)
		var closest := Vector2(a.x,a.z) + segment*t
		var distance := Vector2(point.x,point.z).distance_to(closest)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = i
			nearest_is_road = true
	for i in range(zones.size()):
		var zone: Dictionary = zones[i]
		var a: Vector3 = zone.start
		var b: Vector3 = zone.end
		if point.x >= minf(a.x,b.x) and point.x <= maxf(a.x,b.x) and point.z >= minf(a.z,b.z) and point.z <= maxf(a.z,b.z):
			nearest_index = i
			nearest_is_road = false
			break
	if nearest_index < 0:
		_set_status("Рядом нет объекта для сноса.")
		return
	if nearest_is_road:
		var road: Dictionary = roads[nearest_index]
		var road_node: Node = road.node
		if is_instance_valid(road_node):
			road_node.queue_free()
		cash += int(road.cost * 0.35)
		roads.remove_at(nearest_index)
	else:
		var zone: Dictionary = zones[nearest_index]
		if is_instance_valid(zone.node):
			zone.node.queue_free()
		for building in zone.buildings:
			if is_instance_valid(building):
				building.queue_free()
		cash += int(zone.cost * 0.35)
		zones.remove_at(nearest_index)
	_set_status("Объект демонтирован. Возвращено 35% стоимости.")
	_update_hud()

func _simulate_city() -> void:
	var residents := 0
	var income := 0
	for index in range(zones.size()):
		var zone: Dictionary = zones[index]
		if not _zone_has_road_access(zone):
			continue
		var growth: int = int(zone.growth)
		if growth < 3:
			growth += 1
			zone.growth = growth
			_spawn_zone_buildings(zone, growth)
			zones[index] = zone
		var data: Dictionary = zone.data
		match data.kind:
			"residential":
				residents += growth * int(data.density) * 35
			"commercial":
				income += growth * int(data.density) * 180
			"office":
				income += growth * 260
				residents += growth * 12
			"industrial":
				income += growth * int(data.density) * 150
			"farm":
				income += growth * 75
	population = residents
	var upkeep := roads.size() * 12 + int(population * 0.1) + 120
	var balance := income + int(population * 0.35) - upkeep
	cash += balance
	happiness = clampi(70 + mini(20, zones.size()) - int(roads.size() / 8), 25, 98)
	_set_status("Экономика: %s%d€ за цикл." % ["+" if balance >= 0 else "", abs(balance)])
	_update_hud()

func _spawn_zone_buildings(zone: Dictionary, growth: int) -> void:
	var a: Vector3 = zone.start
	var b: Vector3 = zone.end
	var min_x := minf(a.x,b.x)
	var max_x := maxf(a.x,b.x)
	var min_z := minf(a.z,b.z)
	var max_z := maxf(a.z,b.z)
	var data: Dictionary = zone.data
	var spacing := 8.0 / float(maxi(1,int(data.density)))
	var positions: Array[Vector3] = []
	var x := min_x + 3.0
	while x < max_x - 2.0:
		var z := min_z + 3.0
		while z < max_z - 2.0:
			var point := Vector3(x, _terrain_height(x, z), z)
			if _point_near_road(point, 30.0) and positions.size() < 80:
				positions.append(point)
			z += spacing
		x += spacing
	if positions.is_empty():
		return
	var buildings: Array = zone.buildings
	if growth == 1:
		for point in positions:
			var building := _create_building(point,data,growth)
			buildings.append(building)
	else:
		for building in buildings:
			if is_instance_valid(building):
				_building_set_height(building, 1.0 + float(growth) * 1.2)
	zone.buildings = buildings

func _create_building(point: Vector3, data: Dictionary, growth: int) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(point.x, _terrain_height(point.x, point.z), point.z)
	var height := 1.0 + float(growth) * 1.2
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.0, height, 3.0)
	body.mesh = box
	body.position.y = height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = data.color.lightened(0.22)
	body.material_override = material
	root.add_child(body)
	world_root.add_child(root)
	return root

func _building_set_height(root: Node3D, height: float) -> void:
	if root.get_child_count() == 0:
		return
	var body := root.get_child(0) as MeshInstance3D
	if body == null:
		return
	var box := body.mesh as BoxMesh
	if box != null:
		box.size.y = height
	body.position.y = height * 0.5

func _zone_has_road_access(zone: Dictionary) -> bool:
	var a: Vector3 = zone.start
	var b: Vector3 = zone.end
	var center := Vector3((a.x+b.x)*0.5,0.0,(a.z+b.z)*0.5)
	return _point_near_road(center, 55.0) or _point_near_road(Vector3(a.x,0,a.z),55.0) or _point_near_road(Vector3(b.x,0,b.z),55.0)

func _point_near_road(point: Vector3, max_distance: float) -> bool:
	for road in roads:
		var a: Vector3 = road.start
		var b: Vector3 = road.end
		var segment := Vector2(b.x-a.x,b.z-a.z)
		var p := Vector2(point.x-a.x,point.z-a.z)
		var t := clampf(p.dot(segment) / maxf(segment.length_squared(),0.001),0.0,1.0)
		var closest := Vector2(a.x,a.z) + segment*t
		if Vector2(point.x,point.z).distance_to(closest) <= max_distance + float(road.width)*0.5:
			return true
	return false

func _update_hud() -> void:
	if stats_label != null:
		stats_label.text = "€%d  |  Жители %d  |  Счастье %d%%" % [cash,population,happiness]

func _set_status(message: String) -> void:
	if status_label != null:
		status_label.text = message
