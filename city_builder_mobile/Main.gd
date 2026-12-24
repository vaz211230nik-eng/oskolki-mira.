extends Node3D

enum Mode { ROAD, ZONE, CAMERA, DEMOLISH }

const STARTING_CASH := 50000
const WORLD_SIZE := 5000.0
const SIMULATION_INTERVAL := 8.0
const WATER_LEVEL := 0.45
const LAKE_CENTER := Vector2(-310.0, 140.0)
const LAKE_RADII := Vector2(145.0, 100.0)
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

var world_root: Node3D
var camera: Camera3D
var camera_target := Vector3.ZERO
var camera_target_goal := Vector3.ZERO
var camera_yaw := deg_to_rad(45.0)
var camera_pitch := deg_to_rad(55.0)
var camera_distance := 130.0
var camera_distance_goal := 130.0
var camera_velocity := Vector3.ZERO

var roads: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var stats_label: Label
var status_label: Label
var camera_info_label: Label
var mode_label: Label
var road_picker: OptionButton
var zone_picker: OptionButton
var drawing := false
var draw_armed := false
var pointer_down_screen := Vector2.ZERO
var draw_start := Vector3.ZERO
var draw_current := Vector3.ZERO
var preview_mesh: MeshInstance3D
var pointers: Dictionary = {}
var gesture_previous_center := Vector2.ZERO
var gesture_previous_distance := 0.0
var gesture_previous_angle := 0.0
var last_tap_time := 0
var last_tap_position := Vector2.ZERO

func _ready() -> void:
	_build_world()
	_build_camera()
	_build_lighting()
	_build_hud()
	_update_camera(0.0)
	_update_hud()
	_set_status("Выберите инструмент. Дороги и районы строятся протягиванием пальца.")

func _process(delta: float) -> void:
	simulation_elapsed += delta
	if simulation_elapsed >= SIMULATION_INTERVAL:
		simulation_elapsed = 0.0
		_simulate_city()
	var camera_blend := 1.0 - exp(-delta * 5.0)
	camera_target = camera_target.lerp(camera_target_goal, camera_blend)
	camera_distance = lerpf(camera_distance, camera_distance_goal, camera_blend)
	_update_camera(delta)
	if drawing:
		_update_preview()
	if camera_info_label != null:
		camera_info_label.text = "Координаты: X %+.0f м  Z %+.0f м   |   Масштаб: %.0f м" % [camera_target.x, camera_target.z, camera_distance]

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			# UI touches must pass through BOTH press and release so Buttons can emit pressed.
			if _is_hud_touch(event.position):
				return
			_pointer_down(event.index, event.position)
			get_viewport().set_input_as_handled()
		else:
			# Only consume the release when this script owns the active world pointer.
			if pointers.has(event.index):
				_pointer_up(event.index, event.position)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if pointers.has(event.index):
			_pointer_move(event.index, event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _is_hud_touch(event.position):
				return
			if event.pressed:
				_pointer_down(-1, event.position)
			else:
				_pointer_up(-1, event.position)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(0.88)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.12)
	elif event is InputEventMouseMotion and pointers.has(-1):
		_pointer_move(-1, event.position)

func _is_hud_touch(screen: Vector2) -> bool:
	var viewport_height := get_viewport().get_visible_rect().size.y
	return screen.y < 108.0 or screen.y > viewport_height - 190.0

func _zoom_camera(factor: float) -> void:
	camera_distance_goal = clampf(camera_distance_goal * factor, 24.0, 420.0)
	_set_status("Масштаб камеры: %.0f м" % camera_distance_goal)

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
	preview_mesh = MeshInstance3D.new()
	preview_mesh.name = "BuildPreview"
	preview_mesh.visible = false
	world_root.add_child(preview_mesh)

func _terrain_height(x: float, z: float) -> float:
	var rolling := sin(x * 0.0031 + 0.4) * cos(z * 0.0027 - 0.2) * 1.4
	var hill_a := 68.0 * exp(-0.5 * (pow((x - 390.0) / 210.0, 2.0) + pow((z + 350.0) / 175.0, 2.0)))
	var hill_b := 54.0 * exp(-0.5 * (pow((x + 620.0) / 235.0, 2.0) + pow((z + 430.0) / 180.0, 2.0)))
	var hill_c := 43.0 * exp(-0.5 * (pow((x - 560.0) / 250.0, 2.0) + pow((z - 520.0) / 210.0, 2.0)))
	var lake_basin := 19.0 * exp(-0.5 * (pow((x - LAKE_CENTER.x) / 190.0, 2.0) + pow((z - LAKE_CENTER.y) / 140.0, 2.0)))
	return rolling + hill_a + hill_b + hill_c - lake_basin

func _make_terrain_mesh() -> ArrayMesh:
	var subdivisions := 120
	var step := WORLD_SIZE / float(subdivisions)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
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
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return terrain_mesh

func _add_lake() -> void:
	var water := MeshInstance3D.new()
	water.name = "BlueLake"
	water.mesh = _make_ellipse_mesh(LAKE_CENTER.x, LAKE_CENTER.y, LAKE_RADII.x, LAKE_RADII.y, WATER_LEVEL)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.10, 0.39, 0.56, 0.90)
	material.roughness = 0.24
	material.metallic = 0.12
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water.material_override = material
	world_root.add_child(water)

func _make_ellipse_mesh(center_x: float, center_z: float, radius_x: float, radius_z: float, y: float) -> ArrayMesh:
	var segments := 72
	var vertices := PackedVector3Array([Vector3(center_x, y, center_z)])
	var normals := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		vertices.append(Vector3(center_x + cos(angle) * radius_x, y, center_z + sin(angle) * radius_z))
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

func _is_water_point(point: Vector3) -> bool:
	var normalized_x := (point.x - LAKE_CENTER.x) / LAKE_RADII.x
	var normalized_z := (point.z - LAKE_CENTER.y) / LAKE_RADII.y
	return normalized_x * normalized_x + normalized_z * normalized_z <= 1.0

func _segment_crosses_water(a: Vector3, b: Vector3) -> bool:
	var sample_count := maxi(2, int(ceil(a.distance_to(b) / 12.0)))
	for i in range(sample_count + 1):
		if _is_water_point(a.lerp(b, float(i) / float(sample_count))):
			return true
	return false

func _make_terrain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode cull_back, diffuse_burley, specular_schlick_ggx;\nvarying vec3 world_position;\nfloat hash2(vec2 p) {\n    p = fract(p * vec2(123.34, 456.21));\n    p += dot(p, p + 45.32);\n    return fract(p.x * p.y);\n}\nfloat noise2(vec2 p) {\n    vec2 i = floor(p);\n    vec2 f = fract(p);\n    f = f * f * (3.0 - 2.0 * f);\n    return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),\n        mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);\n}\nvoid vertex() {\n    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n}\nvoid fragment() {\n    vec2 p = world_position.xz * 0.010;\n    float broad = noise2(p * 0.18);\n    float patch = noise2(p * 1.2);\n    float grain = noise2(p * 10.0);\n    float elevation = clamp(world_position.y / 78.0, 0.0, 1.0);\n    vec3 dark_grass = vec3(0.18, 0.30, 0.22);\n    vec3 meadow = vec3(0.30, 0.43, 0.28);\n    vec3 light_grass = vec3(0.43, 0.53, 0.34);\n    vec3 rock = vec3(0.39, 0.42, 0.39);\n    vec3 base = mix(dark_grass, light_grass, smoothstep(0.18, 0.82, broad));\n    base = mix(base, meadow, smoothstep(0.24, 0.78, patch) * 0.42);\n    base = mix(base, rock, smoothstep(0.42, 0.86, elevation) * 0.88);\n    base *= 0.94 + grain * 0.10;\n    ALBEDO = base;\n    ROUGHNESS = 1.0;\n}"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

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
	environment.ambient_light_energy = 0.8
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 10
	top.offset_right = -12
	top.offset_bottom = 92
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
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 14)
	top_box.add_child(status_label)
	camera_info_label = Label.new()
	camera_info_label.add_theme_font_size_override("font_size", 12)
	camera_info_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.82))
	top_box.add_child(camera_info_label)

	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_top = -174
	bottom.offset_right = -10
	bottom.offset_bottom = -10
	bottom.add_theme_stylebox_override("panel", _panel_style())
	layer.add_child(bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	bottom.add_child(column)
	var modes := HBoxContainer.new()
	column.add_child(modes)
	modes.add_child(_make_button("Дороги", _set_mode.bind(Mode.ROAD)))
	modes.add_child(_make_button("Зоны", _set_mode.bind(Mode.ZONE)))
	modes.add_child(_make_button("Камера", _set_mode.bind(Mode.CAMERA)))
	modes.add_child(_make_button("Снос", _set_mode.bind(Mode.DEMOLISH)))
	var selectors := HBoxContainer.new()
	column.add_child(selectors)
	road_picker = OptionButton.new()
	road_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for road in ROAD_TYPES:
		road_picker.add_item(road.name)
	road_picker.item_selected.connect(func(index: int): road_index = index)
	selectors.add_child(road_picker)
	zone_picker = OptionButton.new()
	zone_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for zone in ZONE_TYPES:
		zone_picker.add_item(zone.name)
	zone_picker.item_selected.connect(func(index: int): zone_index = index)
	selectors.add_child(zone_picker)
	var camera_controls := HBoxContainer.new()
	camera_controls.add_theme_constant_override("separation", 8)
	column.add_child(camera_controls)
	camera_controls.add_child(_make_button("−  Отдалить", _zoom_camera.bind(1.22)))
	camera_controls.add_child(_make_button("+  Приблизить", _zoom_camera.bind(0.82)))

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
	button.pressed.connect(callback)
	return button

func _set_mode(next_mode: int) -> void:
	mode = next_mode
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
	if pointers.size() == 1:
		if mode == Mode.CAMERA:
			gesture_previous_center = screen
		else:
			var hit: Variant = _screen_to_ground(screen)
			if hit != null and mode in [Mode.ROAD, Mode.ZONE] and _is_water_point(hit):
				_set_status("Это водоём. Строительство на воде пока недоступно.")
			elif hit != null and mode in [Mode.ROAD, Mode.ZONE]:
				drawing = true
				pointer_down_screen = screen
				if not draw_armed:
					draw_start = hit
				draw_current = hit
				_update_preview()
			elif hit != null and mode == Mode.DEMOLISH:
				_demolish_at(hit)
	elif pointers.size() == 2:
		drawing = false
		preview_mesh.visible = false
		_reset_two_finger_gesture()

func _pointer_move(id: int, screen: Vector2) -> void:
	if not pointers.has(id):
		return
	var pointer: Dictionary = pointers[id]
	pointer["previous"] = pointer["position"]
	pointer["position"] = screen
	pointers[id] = pointer
	if pointers.size() >= 2:
		_update_two_finger_gesture()
	elif mode == Mode.CAMERA:
		var delta: Vector2 = screen - pointer["previous"]
		_pan_camera(delta)
	elif drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			draw_current = hit
			_update_preview()

func _pointer_up(id: int, screen: Vector2) -> void:
	if not pointers.has(id):
		return
	if pointers.size() == 1 and drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			draw_current = hit
		var dragged := pointer_down_screen.distance_to(screen) >= 18.0
		if dragged or draw_armed:
			_commit_drawing()
		else:
			draw_armed = true
			drawing = false
			preview_mesh.visible = false
			_set_status("Начальная точка выбрана. Коснитесь конечной точки или протяните линию.")
	pointers.erase(id)
	if pointers.size() == 1:
		var remaining_id = pointers.keys()[0]
		var remaining: Dictionary = pointers[remaining_id]
		remaining["previous"] = remaining["position"]
		pointers[remaining_id] = remaining
		gesture_previous_center = remaining["position"]
	elif pointers.is_empty():
		drawing = false
		preview_mesh.visible = false

func _reset_two_finger_gesture() -> void:
	var values: Array = pointers.values()
	if values.size() < 2:
		return
	var a: Vector2 = values[0]["position"]
	var b: Vector2 = values[1]["position"]
	gesture_previous_center = (a + b) * 0.5
	gesture_previous_distance = a.distance_to(b)
	gesture_previous_angle = (b - a).angle()

func _update_two_finger_gesture() -> void:
	var values: Array = pointers.values()
	if values.size() < 2:
		return
	var a: Vector2 = values[0]["position"]
	var b: Vector2 = values[1]["position"]
	var center := (a + b) * 0.5
	var distance := a.distance_to(b)
	var angle := (b - a).angle()
	if gesture_previous_distance > 1.0:
		camera_distance_goal = clampf(camera_distance_goal * gesture_previous_distance / maxf(distance, 1.0), 24.0, 420.0)
		camera_yaw += wrapf(angle - gesture_previous_angle, -PI, PI) * 0.45
		_pan_camera(center - gesture_previous_center)
	gesture_previous_center = center
	gesture_previous_distance = distance
	gesture_previous_angle = angle

func _pan_camera(screen_delta: Vector2) -> void:
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var forward := Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
	var scale := camera_distance_goal * 0.00042
	var movement := (-right * screen_delta.x + forward * screen_delta.y) * scale
	camera_target_goal += movement * 0.48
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
		preview_mesh.mesh = _make_strip(draw_start, draw_current, float(ROAD_TYPES[road_index].width), 0.10, Color(0.85, 0.88, 0.9, 0.65))
	else:
		preview_mesh.mesh = _make_rectangle(draw_start, draw_current, 0.12, Color(0.3, 0.85, 0.5, 0.35))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.9, 0.95, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
		var mesh := MeshInstance3D.new()
		mesh.name = "Road_%d" % roads.size()
		mesh.mesh = _make_strip(draw_start, draw_current, float(road.width), 0.06, road.color)
		var material := StandardMaterial3D.new()
		material.albedo_color = road.color
		material.roughness = 0.95
		mesh.material_override = material
		world_root.add_child(mesh)
		roads.append({"start":draw_start,"end":draw_current,"width":float(road.width),"type":road_index,"cost":cost,"node":mesh})
		cash -= cost
		_set_status("%s построена. Длина %.0f м, стоимость €%d." % [road.name, length, cost])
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
		mesh.mesh = _make_rectangle(draw_start, draw_current, 0.035, zone_type.color)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(zone_type.color.r, zone_type.color.g, zone_type.color.b, 0.38)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
		world_root.add_child(mesh)
		zones.append({"start":draw_start,"end":draw_current,"data":zone_type,"cost":cost,"node":mesh,"buildings":[],"growth":0})
		cash -= cost
		_set_status("%s: участок %.0f м², €%d." % [zone_type.name, area, cost])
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
	var subdivisions := 12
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


func _snap_to_road_network(point: Vector3) -> Vector3:
	var best_point := point
	var best_distance := 9.0
	for road in roads:
		var a: Vector3 = road.start
		var b: Vector3 = road.end
		var segment := Vector2(b.x-a.x,b.z-a.z)
		var p := Vector2(point.x-a.x,point.z-a.z)
		var t := clampf(p.dot(segment) / maxf(segment.length_squared(),0.001),0.0,1.0)
		var closest_2d := Vector2(a.x,a.z) + segment*t
		var distance := Vector2(point.x,point.z).distance_to(closest_2d)
		if distance < best_distance:
			best_distance = distance
			best_point = Vector3(closest_2d.x, _terrain_height(closest_2d.x, closest_2d.y), closest_2d.y)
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
