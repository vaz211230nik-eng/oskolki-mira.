extends Node3D

enum Mode { ROAD, ZONE, CAMERA, DEMOLISH, SERVICE }
enum ZoneDrawStyle { PARCELS, AREA }
const MAP_PRESETS := [
	{"name":"Зелёная долина","description":"Мягкие холмы и небольшое озеро","height_scale":0.65,"water_bodies":[{"center":Vector2(-50.0, -20.0),"radii":Vector2(68.0, 46.0),"level":-8.0,"shape":0}]},
	{"name":"Речная равнина","description":"Широкая низина и длинная извилистая протока","height_scale":0.42,"water_bodies":[{"center":Vector2(-35.0, 8.0),"radii":Vector2(30.0, 148.0),"level":-5.0,"shape":1}]},
	{"name":"Озёрное плато","description":"Более высокий рельеф и два отдельных озера","height_scale":0.85,"water_bodies":[{"center":Vector2(-78.0, 18.0),"radii":Vector2(48.0, 34.0),"level":-7.0,"shape":0},{"center":Vector2(112.0, -112.0),"radii":Vector2(36.0, 25.0),"level":-10.0,"shape":0}]}
]

const STARTING_CASH := 50000
const WORLD_SIZE := 5000.0
const SIMULATION_INTERVAL := 8.0
const SERVICE_ROAD_ACCESS_DISTANCE := 28.0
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

const SERVICE_TYPES := [
	{"name":"Электростанция","kind":"power","cost":9200,"upkeep":165,"radius":220.0,"color":Color(0.82,0.61,0.28)},
	{"name":"Водонапорная башня","kind":"water","cost":4800,"upkeep":75,"radius":190.0,"color":Color(0.28,0.64,0.82)},
	{"name":"Очистные сооружения","kind":"sewage","cost":6400,"upkeep":105,"radius":185.0,"color":Color(0.46,0.66,0.52)},
	{"name":"Начальная школа","kind":"education","cost":7200,"upkeep":125,"radius":165.0,"color":Color(0.82,0.72,0.40)},
	{"name":"Полицейский участок","kind":"police","cost":6800,"upkeep":130,"radius":160.0,"color":Color(0.25,0.48,0.78)},
	{"name":"Пожарная станция","kind":"fire","cost":6900,"upkeep":120,"radius":160.0,"color":Color(0.78,0.30,0.24)},
	{"name":"Медицинский центр","kind":"health","cost":6600,"upkeep":115,"radius":160.0,"color":Color(0.86,0.86,0.80)}
]

var mode: int = Mode.ROAD
var zone_draw_style: int = ZoneDrawStyle.PARCELS
var selected_map_index: int = 0
var active_map_height_scale: float = 1.0
var active_water_bodies: Array[Dictionary] = []
var zone_parcel_start: Dictionary = {}
var zone_parcel_current: Dictionary = {}
var zone_area_direction := Vector2.RIGHT
var zone_area_normal := Vector2.DOWN
var road_index := 0
var zone_index := 0
var cash := STARTING_CASH
var population := 0
var happiness := 72
var simulation_elapsed := 0.0

var camera_sensitivity := 1.5
var graphics_quality := 1
var graphics_quality_picker: OptionButton
var world_environment_node: WorldEnvironment
var sun_light: DirectionalLight3D
var terrain_material_instance: ShaderMaterial
var water_materials: Array[ShaderMaterial] = []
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
var camera_pitch := deg_to_rad(38.0)
var camera_distance := 185.0
var camera_distance_goal := 185.0
var camera_velocity := Vector3.ZERO

var roads: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var service_buildings: Array[Dictionary] = []
var service_index := 0
var traffic_root: Node3D
var pedestrian_root: Node3D
var traffic_vehicles: Array[Dictionary] = []
var walking_pedestrians: Array[Dictionary] = []
var facade_texture: Texture2D
var roof_texture: Texture2D
var zone_tools_container: Control
var stats_label: Label
var status_label: Label
var camera_info_label: Label
var mode_label: Label
var road_picker: OptionButton
var zone_picker: OptionButton
var service_picker: OptionButton
var service_mode_button: Button
var service_coverage_label: Label
var bottom_hud_panel: PanelContainer
var service_coverage_button: Button
var service_coverage_mode := false
var service_placement_preview: MeshInstance3D
var service_placement_material: StandardMaterial3D
var service_access_material: ShaderMaterial
var sensitivity_down_button: Button
var sensitivity_up_button: Button
var world_input_area: Control
var road_mode_button: Button
var zone_mode_button: Button
var camera_mode_button: Button
var demolish_mode_button: Button
var zoom_in_button: Button
var zoom_out_button: Button
var reset_camera_button: Button
var settings_button: Button
var map_button: Button
var game_controls: Control
var main_menu_overlay: Control
var parcel_mode_button: Button
var area_mode_button: Button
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
var draw_path_points: Array[Vector3] = []
var preview_mesh: MeshInstance3D
var pointers: Dictionary = {}

func _ready() -> void:
	_load_settings()
	_configure_map(0)
	_build_world()
	_build_camera()
	_build_lighting()
	_apply_graphics_quality()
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
	_update_traffic(delta)
	if drawing:
		_update_preview()
	if camera_info_label != null:
		camera_info_label.text = "Координаты: X %+.0f м  Z %+.0f м   |   Масштаб: %.0f м" % [camera_target.x, camera_target.z, camera_distance]

func _on_world_gui_input(event: InputEvent) -> void:
	# Handle native Android touch events directly; mouse input remains available
	# for desktop and automated tests without relying on touch emulation.
	if event is InputEventScreenTouch:
		var touch_id: int = int(event.index)
		if event.pressed:
			_pointer_down(touch_id, event.position)
		elif pointers.has(touch_id):
			_pointer_up(touch_id, event.position)
	elif event is InputEventScreenDrag:
		if pointers.has(event.index):
			_pointer_move(event.index, event.position)
	elif event is InputEventMouseButton:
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
	camera_target = Vector3.ZERO
	camera_distance_goal = 185.0
	camera_distance = camera_distance_goal
	camera_yaw = deg_to_rad(45.0)
	camera_pitch = deg_to_rad(38.0)
	_update_camera(0.0)
	_set_status("Обзор возвращён к стартовой точке.")

func _configure_map(map_index: int) -> void:
	selected_map_index = clampi(map_index, 0, MAP_PRESETS.size() - 1)
	var preset: Dictionary = MAP_PRESETS[selected_map_index]
	active_map_height_scale = float(preset.get("height_scale", 1.0))
	active_water_bodies.clear()
	for body_value in preset.get("water_bodies", []):
		var body: Dictionary = body_value
		active_water_bodies.append(body.duplicate(true))

func _choose_map(map_index: int) -> void:
	var next_index := clampi(map_index, 0, MAP_PRESETS.size() - 1)
	if next_index != selected_map_index:
		_configure_map(next_index)
		if world_root != null and is_instance_valid(world_root):
			world_root.free()
		roads.clear()
		zones.clear()
		service_buildings.clear()
		traffic_vehicles.clear()
		walking_pedestrians.clear()
		cash = STARTING_CASH
		population = 0
		happiness = 72
		_build_world()
	world_root.visible = true
	game_controls.visible = true
	main_menu_overlay.visible = false
	camera_target = Vector3.ZERO
	camera_target_goal = Vector3.ZERO
	camera_distance = 185.0
	camera_distance_goal = 185.0
	_update_camera(0.0)
	_set_status("Карта «%s» загружена. Выберите инструмент строительства." % MAP_PRESETS[selected_map_index].name)
	_update_hud()
func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	world_root.visible = false
	add_child(world_root)
	var terrain := MeshInstance3D.new()
	terrain.name = "ProceduralTerrain"
	terrain.mesh = _make_terrain_mesh()
	terrain_material_instance = _make_terrain_material()
	terrain.material_override = terrain_material_instance
	water_materials.clear()
	world_root.add_child(terrain)
	facade_texture = _make_facade_texture()
	roof_texture = _make_roof_texture()
	traffic_root = Node3D.new()
	traffic_root.name = "Traffic"
	world_root.add_child(traffic_root)
	pedestrian_root = Node3D.new()
	pedestrian_root.name = "Pedestrians"
	world_root.add_child(pedestrian_root)
	_add_lake()
	_add_tree_clusters()
	preview_mesh = MeshInstance3D.new()
	preview_mesh.name = "BuildPreview"
	preview_mesh.visible = false
	world_root.add_child(preview_mesh)
	service_placement_preview = MeshInstance3D.new()
	service_placement_preview.name = "ServicePlacementCoveragePreview"
	service_placement_preview.visible = false
	service_placement_material = StandardMaterial3D.new()
	service_placement_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	service_placement_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	service_placement_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	service_placement_material.albedo_color = Color(0.20, 0.82, 0.46, 0.30)
	service_placement_preview.material_override = service_placement_material
	world_root.add_child(service_placement_preview)
	service_access_material = _make_road_material(Color(0.24, 0.25, 0.26))

func _terrain_height(x: float, z: float) -> float:
	var rolling := sin(x * 0.004 + 0.4) * cos(z * 0.0037 - 0.2) * 0.42
	var hill_a := 19.0 * exp(-0.5 * (pow((x - 55.0) / 92.0, 2.0) + pow((z + 105.0) / 92.0, 2.0))) * active_map_height_scale
	var hill_b := 15.0 * exp(-0.5 * (pow((x + 105.0) / 98.0, 2.0) + pow((z - 55.0) / 98.0, 2.0))) * active_map_height_scale
	var hill_c := 6.0 * exp(-0.5 * (pow((x + 35.0) / 90.0, 2.0) + pow((z + 150.0) / 90.0, 2.0))) * active_map_height_scale
	var gentle_ripples := sin(x * 0.021 + cos(z * 0.017)) * 0.14 + sin(z * 0.043 + x * 0.031) * 0.045
	var water_basin := 0.0
	for body in active_water_bodies:
		var center: Vector2 = body.center
		var radii: Vector2 = body.radii
		water_basin += 34.0 * exp(-0.5 * (pow((x - center.x) / (radii.x * 1.24), 2.0) + pow((z - center.y) / (radii.y * 1.24), 2.0)))
	var relief := rolling + hill_a + hill_b + hill_c + gentle_ripples
	var central_flattening := 1.0 - smoothstep(105.0, 590.0, Vector2(x, z).length())
	return relief * (1.0 - central_flattening * 0.84) - water_basin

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
	var subdivisions := 176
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
			indices.append(a)
			indices.append(c)
			indices.append(d)
			indices.append(a)
			indices.append(d)
			indices.append(b)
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
	var size := 128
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

func _make_terrain_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float detail_strength = 1.0;
uniform sampler2D grass_detail_texture : source_color, repeat_enable;
varying float terrain_slope;
void vertex() {
	terrain_slope = 1.0 - clamp(NORMAL.y, 0.0, 1.0);
}
void fragment() {
	float broad = sin(UV.x * 4.7 + cos(UV.y * 3.2)) * cos(UV.y * 5.1 - UV.x * 1.8);
	float patch = sin(UV.x * 17.0 + UV.y * 9.0) * cos(UV.y * 13.0 - UV.x * 6.0);
	vec3 deep_grass = vec3(0.055, 0.145, 0.072);
	vec3 fresh_grass = vec3(0.17, 0.31, 0.12);
	vec3 sunlit_grass = vec3(0.31, 0.40, 0.17);
	vec3 grass = mix(deep_grass, fresh_grass, clamp(0.48 + broad * 0.20 + patch * 0.10, 0.0, 1.0));
	grass = mix(grass, sunlit_grass, smoothstep(0.28, 0.78, patch) * 0.22);
	vec3 tile_detail = texture(grass_detail_texture, UV * 34.0).rgb;
	grass = mix(grass, grass * (tile_detail * 1.12), 0.34 * detail_strength);
	vec3 soil = vec3(0.22, 0.18, 0.12);
	grass = mix(grass, soil, smoothstep(0.38, 0.72, abs(patch)) * 0.12 * detail_strength);
	vec3 exposed_rock = vec3(0.30, 0.31, 0.28);
	grass = mix(grass, exposed_rock, smoothstep(0.20, 0.48, terrain_slope) * 0.78);
	ALBEDO = mix(grass, COLOR.rgb, 0.20);
	ROUGHNESS = 0.98;
	METALLIC = 0.0;
	SPECULAR = 0.025;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("detail_strength", 1.0)
	material.set_shader_parameter("grass_detail_texture", _make_grass_texture())
	return material

func _make_facade_texture() -> Texture2D:
	var size := 512
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var hash_value := sin(float(x) * 127.1 + float(y) * 311.7) * 43758.5453
			var grain: float = hash_value - floor(hash_value)
			var course := posmod(y + int(floor(float(x) / 64.0)) * 13, 48)
			var vertical_joint := posmod(x, 64) < 2 and course < 45
			var horizontal_joint := course < 2
			var panel_line := posmod(x, 128) < 2 or posmod(y, 96) < 2
			var broad_weather := sin(float(x) * 0.018 + cos(float(y) * 0.024)) * 0.045
			var block_variation := sin(float(x) * 0.052) * cos(float(y) * 0.037) * 0.035
			var value := 0.80 + (grain - 0.5) * 0.12 + broad_weather + block_variation
			if vertical_joint or horizontal_joint:
				value -= 0.22
			if panel_line:
				value -= 0.10
			var warm := 0.98 + sin(float(x) * 0.009) * 0.025
			image.set_pixel(x, y, Color(value * warm, value, value * (0.94 + grain * 0.035), 1.0))
	return ImageTexture.create_from_image(image)

func _make_roof_texture() -> Texture2D:
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var row := posmod(y + int(floor(float(x) / 32.0)) * 9, 24)
			var seam := row < 2 or posmod(x, 32) < 2
			var hash_value := sin(float(x) * 41.7 + float(y) * 91.3) * 15731.7
			var grain: float = hash_value - floor(hash_value)
			var value := 0.72 + (grain - 0.5) * 0.12
			if seam:
				value -= 0.24
			image.set_pixel(x, y, Color(value, value * 0.96, value * 0.92, 1.0))
	return ImageTexture.create_from_image(image)

func _make_road_material(base_color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform vec4 road_color : source_color = vec4(0.2, 0.22, 0.24, 1.0);
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float aggregate = noise21(UV * 31.0);
	float patches = noise21(UV * 2.7);
	float wear = noise21(UV * 7.0);
	vec3 asphalt = road_color.rgb * (0.88 + aggregate * 0.13 + patches * 0.06);
	asphalt *= 0.985 + wear * 0.025;
	ALBEDO = asphalt;
	ROUGHNESS = 0.94;
	SPECULAR = 0.12;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("road_color", base_color)
	return material

func _make_water_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float detail_strength = 1.0;
void vertex() {
	float swell = sin(UV.x * 31.0 + TIME * 0.72) * 0.045;
	swell += cos(UV.y * 37.0 - TIME * 0.58) * 0.035;
	swell += sin((UV.x + UV.y) * 76.0 + TIME * 1.15) * 0.012 * detail_strength;
	VERTEX.y += swell;
}
void fragment() {
	float radial = clamp(length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	float wave_a = sin(UV.x * 88.0 + TIME * 0.55) * 0.5 + 0.5;
	float wave_b = cos(UV.y * 103.0 - TIME * 0.43) * 0.5 + 0.5;
	float fine_wave = sin((UV.x + UV.y) * 180.0 + TIME * 1.4) * 0.5 + 0.5;
	float shimmer = (wave_a * 0.48 + wave_b * 0.38 + fine_wave * 0.14) * detail_strength;
	float shoreline_foam = smoothstep(0.86, 1.0, radial) * (0.35 + wave_a * 0.65);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 shallow = vec3(0.12, 0.43, 0.48);
	vec3 deep = vec3(0.012, 0.075, 0.15);
	vec3 water_color = mix(shallow, deep, smoothstep(0.08, 0.94, radial));
	water_color += vec3(0.10, 0.18, 0.20) * shimmer * 0.22;
	water_color += vec3(0.20, 0.29, 0.27) * shoreline_foam * 0.22;
	water_color += vec3(0.08, 0.16, 0.19) * fresnel * 0.18;
	ALBEDO = water_color;
	ROUGHNESS = mix(0.29, 0.10, detail_strength);
	METALLIC = 0.10;
	SPECULAR = 0.88;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("detail_strength", 1.0)
	return material

func _apply_graphics_quality() -> void:
	var detail := 0.58 if graphics_quality == 0 else (0.78 if graphics_quality == 1 else 1.0)
	if sun_light != null:
		sun_light.shadow_enabled = graphics_quality == 2
		sun_light.light_energy = 1.05 if graphics_quality == 0 else (1.18 if graphics_quality == 1 else 1.30)
		sun_light.directional_shadow_max_distance = 300.0
	if terrain_material_instance != null:
		terrain_material_instance.set_shader_parameter("detail_strength", detail)
	for material in water_materials:
		if material != null:
			material.set_shader_parameter("detail_strength", detail)
	if world_root != null and is_instance_valid(world_root):
		var tree_trunks := world_root.get_node_or_null("TreeTrunks") as MultiMeshInstance3D
		var tree_crowns := world_root.get_node_or_null("TreeCrowns") as MultiMeshInstance3D
		var rocks := world_root.get_node_or_null("ScatteredRocks") as MultiMeshInstance3D
		var shrubs := world_root.get_node_or_null("LowVegetation") as MultiMeshInstance3D
		var conifers := world_root.get_node_or_null("TreeConifers") as MultiMeshInstance3D
		var branches := world_root.get_node_or_null("TreeBranches") as MultiMeshInstance3D
		var flowers := world_root.get_node_or_null("Wildflowers") as MultiMeshInstance3D
		var foliage_factor := 0.42 if graphics_quality == 0 else (0.66 if graphics_quality == 1 else 1.0)
		for instance in [tree_trunks, tree_crowns, conifers, branches, rocks, shrubs, flowers]:
			if instance != null and instance.multimesh != null:
				var factor := 0.32 if graphics_quality == 0 and instance == flowers else (0.52 if graphics_quality == 1 and instance == flowers else foliage_factor)
				instance.multimesh.visible_instance_count = int(round(float(instance.multimesh.instance_count) * factor))
		for road in roads:
			var road_node := road.get("node") as Node3D
			if road_node != null:
				var street_lights := road_node.get_node_or_null("StreetLights") as Node3D
				if street_lights != null:
					street_lights.visible = graphics_quality == 2

func _on_graphics_quality_selected(index: int) -> void:
	graphics_quality = clampi(index, 0, 2)
	_apply_graphics_quality()
	_save_settings()
	var labels: Array[String] = ["Низкое", "Среднее", "Высокое"]
	_set_status("Качество графики: %s." % labels[graphics_quality])

func _make_sidewalk_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.43, 0.47, 0.46)
	material.roughness = 0.96
	return material

func _lake_radius_factor(angle: float, shape: int = 0) -> float:
	if shape == 1:
		return 1.0 + 0.12 * sin(angle * 2.0 + 0.8) + 0.045 * cos(angle * 5.0 - 0.3)
	return 1.0 + 0.055 * sin(angle * 3.0 + 0.4) + 0.028 * cos(angle * 5.0 - 0.7)

func _add_lake() -> void:
	for body_index in range(active_water_bodies.size()):
		var body: Dictionary = active_water_bodies[body_index]
		var shore := MeshInstance3D.new()
		shore.name = "WaterShore_%d" % body_index
		shore.mesh = _make_lake_shore_mesh(body)
		var shore_material := StandardMaterial3D.new()
		shore_material.albedo_color = Color(0.57, 0.49, 0.32)
		shore_material.roughness = 1.0
		shore_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		shore.material_override = shore_material
		world_root.add_child(shore)

		var water := MeshInstance3D.new()
		water.name = "WaterBody_%d" % body_index
		var center: Vector2 = body.center
		var radii: Vector2 = body.radii
		water.mesh = _make_ellipse_mesh(center.x, center.y, radii.x, radii.y, float(body.level), int(body.shape))
		var water_material := _make_water_material()
		water.material_override = water_material
		water_materials.append(water_material)
		world_root.add_child(water)

func _make_lake_shore_mesh(body: Dictionary) -> ArrayMesh:
	var segments := 96
	var center: Vector2 = body.center
	var radii: Vector2 = body.radii
	var water_level: float = float(body.level)
	var shape: int = int(body.shape)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var factor := _lake_radius_factor(angle, shape)
		var inner_x := center.x + cos(angle) * radii.x * factor
		var inner_z := center.y + sin(angle) * radii.y * factor
		var outer_x := center.x + cos(angle) * (radii.x + 13.0) * factor
		var outer_z := center.y + sin(angle) * (radii.y + 10.0) * factor
		vertices.append(Vector3(inner_x, water_level + 0.08, inner_z))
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

func _make_ellipse_mesh(center_x: float, center_z: float, radius_x: float, radius_z: float, y: float, shape: int = 0) -> ArrayMesh:
	var segments := 128
	var vertices := PackedVector3Array([Vector3(center_x, y, center_z)])
	var normals := PackedVector3Array([Vector3.UP])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var factor := _lake_radius_factor(angle, shape)
		vertices.append(Vector3(center_x + cos(angle) * radius_x * factor, y, center_z + sin(angle) * radius_z * factor))
		normals.append(Vector3.UP)
		uvs.append(Vector2(0.5 + cos(angle) * 0.5, 0.5 + sin(angle) * 0.5))
	for i in range(segments):
		var current := i + 1
		var next := ((i + 1) % segments) + 1
		indices.append_array(PackedInt32Array([0, next, current]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

func _add_tree_clusters() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 918273 + selected_map_index * 7919
	var tree_positions: Array[Vector2] = [
		Vector2(-150, -105), Vector2(-175, -60), Vector2(-180, -5), Vector2(-140, 45),
		Vector2(-105, 85), Vector2(-55, 95), Vector2(5, 95), Vector2(75, 80),
		Vector2(125, 45), Vector2(165, 5), Vector2(175, -45), Vector2(160, -100),
		Vector2(130, -155), Vector2(85, -185), Vector2(25, -190), Vector2(-35, -180),
		Vector2(-90, -165), Vector2(-140, -145), Vector2(210, -105), Vector2(220, -55),
		Vector2(-210, 35), Vector2(-185, 105), Vector2(195, 95), Vector2(235, 25)
	]
	var attempts := 0
	while tree_positions.size() < 360 and attempts < 3600:
		attempts += 1
		var candidate := Vector2(rng.randf_range(-310.0, 310.0), rng.randf_range(-310.0, 310.0))
		if candidate.length() < 68.0 or _is_water_point(Vector3(candidate.x, 0.0, candidate.y)):
			continue
		var too_close := false
		for existing in tree_positions:
			if existing.distance_to(candidate) < 8.5:
				too_close = true
				break
		if not too_close:
			tree_positions.append(candidate)

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.48
	trunk_mesh.height = 4.5
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.26, 0.17, 0.10)
	trunk_material.roughness = 1.0
	var trunk_instances := MultiMesh.new()
	trunk_instances.transform_format = MultiMesh.TRANSFORM_3D
	trunk_instances.mesh = trunk_mesh
	trunk_instances.instance_count = tree_positions.size()
	for i in range(tree_positions.size()):
		var position_2d: Vector2 = tree_positions[i]
		var y := _terrain_height(position_2d.x, position_2d.y)
		var scale_x := rng.randf_range(0.78, 1.18)
		var scale_z := rng.randf_range(0.78, 1.18)
		var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_x, rng.randf_range(0.9, 1.2), scale_z)), Vector3(position_2d.x, y + 2.25, position_2d.y))
		trunk_instances.set_instance_transform(i, transform)
	var trunks := MultiMeshInstance3D.new()
	trunks.name = "TreeTrunks"
	trunks.multimesh = trunk_instances
	trunks.material_override = trunk_material
	trunks.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(trunks)

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.8
	crown_mesh.height = 5.6
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color.WHITE
	crown_material.vertex_color_use_as_albedo = true
	crown_material.roughness = 1.0
	var crown_instances := MultiMesh.new()
	crown_instances.transform_format = MultiMesh.TRANSFORM_3D
	crown_instances.use_colors = true
	crown_instances.mesh = crown_mesh
	crown_instances.instance_count = tree_positions.size() * 8
	var crown_colors: Array[Color] = [Color(0.075, 0.24, 0.13), Color(0.10, 0.31, 0.16), Color(0.16, 0.39, 0.20), Color(0.23, 0.45, 0.23), Color(0.31, 0.47, 0.26)]
	for i in range(tree_positions.size()):
		var position_2d: Vector2 = tree_positions[i]
		var y := _terrain_height(position_2d.x, position_2d.y)
		var base_scale := rng.randf_range(1.30, 1.75)
		for lobe in range(8):
			var angle := TAU * float(lobe) / 8.0 + rng.randf_range(-0.42, 0.42)
			var offset := Vector2(cos(angle), sin(angle)) * base_scale * rng.randf_range(0.48, 0.86)
			var scale_value := base_scale * rng.randf_range(0.58, 0.91)
			var scale := Vector3(scale_value, rng.randf_range(0.72, 1.05), scale_value * rng.randf_range(0.82, 1.16))
			var center := Vector3(position_2d.x + offset.x, y + 6.1 + rng.randf_range(-0.55, 0.85), position_2d.y + offset.y)
			var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(scale), center)
			var instance_index := i * 8 + lobe
			crown_instances.set_instance_transform(instance_index, transform)
			crown_instances.set_instance_color(instance_index, crown_colors[rng.randi_range(0, crown_colors.size() - 1)])
	# Visible structural branches break up the simple spherical tree silhouette.
	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.10
	branch_mesh.bottom_radius = 0.19
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 7
	var branch_material := StandardMaterial3D.new()
	branch_material.albedo_color = Color(0.24, 0.15, 0.085)
	branch_material.roughness = 1.0
	var branch_instances := MultiMesh.new()
	branch_instances.transform_format = MultiMesh.TRANSFORM_3D
	branch_instances.mesh = branch_mesh
	branch_instances.instance_count = tree_positions.size() * 4
	for i in range(tree_positions.size()):
		var position_2d: Vector2 = tree_positions[i]
		var y := _terrain_height(position_2d.x, position_2d.y)
		for branch_index in range(4):
			var angle := TAU * float(branch_index) / 4.0 + rng.randf_range(-0.22, 0.22)
			var direction := Vector3(cos(angle) * 0.78, 0.72 + rng.randf_range(-0.12, 0.25), sin(angle) * 0.78).normalized()
			var branch_length := rng.randf_range(2.1, 3.2)
			var branch_basis := Basis(Quaternion(Vector3.UP, direction)).scaled(Vector3(0.72, branch_length, 0.72))
			var branch_center := Vector3(position_2d.x, y + 3.1, position_2d.y) + direction * branch_length * 0.5
			branch_instances.set_instance_transform(i * 4 + branch_index, Transform3D(branch_basis, branch_center))
	var branches := MultiMeshInstance3D.new()
	branches.name = "TreeBranches"
	branches.multimesh = branch_instances
	branches.material_override = branch_material
	branches.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(branches)

	var crowns := MultiMeshInstance3D.new()
	crowns.name = "TreeCrowns"
	crowns.multimesh = crown_instances
	crowns.material_override = crown_material
	crowns.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(crowns)

	# Mixed conifer stands add a distinct silhouette alongside broadleaf crowns.
	var conifer_mesh := CylinderMesh.new()
	conifer_mesh.top_radius = 0.06
	conifer_mesh.bottom_radius = 2.0
	conifer_mesh.height = 6.8
	conifer_mesh.radial_segments = 9
	var conifer_material := StandardMaterial3D.new()
	conifer_material.albedo_color = Color(0.13, 0.30, 0.19)
	conifer_material.roughness = 1.0
	var conifer_instances := MultiMesh.new()
	conifer_instances.transform_format = MultiMesh.TRANSFORM_3D
	conifer_instances.mesh = conifer_mesh
	var conifer_indices: Array[int] = []
	for i in range(tree_positions.size()):
		if i % 4 == 1 or i % 7 == 0:
			conifer_indices.append(i)
	conifer_instances.instance_count = conifer_indices.size() * 4
	for n in range(conifer_indices.size()):
		var position_2d: Vector2 = tree_positions[conifer_indices[n]]
		var y := _terrain_height(position_2d.x, position_2d.y)
		var size := rng.randf_range(0.82, 1.22)
		for tier in range(4):
			var tier_scale := size * (1.0 - float(tier) * 0.18)
			var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(tier_scale, 0.58 + tier_scale * 0.11, tier_scale)), Vector3(position_2d.x, y + 1.9 + float(tier) * 1.25, position_2d.y))
			conifer_instances.set_instance_transform(n * 4 + tier, transform)
	var conifers := MultiMeshInstance3D.new()
	conifers.name = "TreeConifers"
	conifers.multimesh = conifer_instances
	conifers.material_override = conifer_material
	conifers.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(conifers)

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.15
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.39, 0.40, 0.38)
	rock_material.roughness = 1.0
	var rock_positions: Array[Vector2] = []
	attempts = 0
	while rock_positions.size() < 110 and attempts < 700:
		attempts += 1
		var candidate := Vector2(rng.randf_range(-300.0, 300.0), rng.randf_range(-300.0, 300.0))
		if candidate.length() < 62.0 or _is_water_point(Vector3(candidate.x, 0.0, candidate.y)):
			continue
		rock_positions.append(candidate)
	var rock_instances := MultiMesh.new()
	rock_instances.transform_format = MultiMesh.TRANSFORM_3D
	rock_instances.mesh = rock_mesh
	rock_instances.instance_count = rock_positions.size()
	for i in range(rock_positions.size()):
		var position_2d: Vector2 = rock_positions[i]
		var scale := Vector3(rng.randf_range(0.7, 1.8), rng.randf_range(0.45, 1.0), rng.randf_range(0.65, 1.45))
		var y := _terrain_height(position_2d.x, position_2d.y)
		var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(scale), Vector3(position_2d.x, y + 0.35, position_2d.y))
		rock_instances.set_instance_transform(i, transform)
	var rocks := MultiMeshInstance3D.new()
	rocks.name = "ScatteredRocks"
	rocks.multimesh = rock_instances
	rocks.material_override = rock_material
	rocks.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(rocks)

	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.75
	shrub_mesh.height = 1.05
	var shrub_material := StandardMaterial3D.new()
	shrub_material.albedo_color = Color(0.20, 0.38, 0.19)
	shrub_material.roughness = 1.0
	var shrub_positions: Array[Vector2] = []
	attempts = 0
	while shrub_positions.size() < 210 and attempts < 1000:
		attempts += 1
		var candidate := Vector2(rng.randf_range(-310.0, 310.0), rng.randf_range(-310.0, 310.0))
		if candidate.length() < 65.0 or _is_water_point(Vector3(candidate.x, 0.0, candidate.y)):
			continue
		shrub_positions.append(candidate)
	var shrub_instances := MultiMesh.new()
	shrub_instances.transform_format = MultiMesh.TRANSFORM_3D
	shrub_instances.mesh = shrub_mesh
	shrub_instances.instance_count = shrub_positions.size()
	for i in range(shrub_positions.size()):
		var position_2d: Vector2 = shrub_positions[i]
		var scale := Vector3(rng.randf_range(0.75, 1.3), rng.randf_range(0.55, 0.9), rng.randf_range(0.75, 1.3))
		var y := _terrain_height(position_2d.x, position_2d.y)
		shrub_instances.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(scale), Vector3(position_2d.x, y + 0.4, position_2d.y)))
	var shrubs := MultiMeshInstance3D.new()
	shrubs.name = "LowVegetation"
	shrubs.multimesh = shrub_instances
	shrubs.material_override = shrub_material
	shrubs.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(shrubs)

	# Fine meadow layer: colored flower heads scattered through clearings.
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.16
	flower_mesh.height = 0.24
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 4
	var flower_material := StandardMaterial3D.new()
	flower_material.albedo_color = Color.WHITE
	flower_material.vertex_color_use_as_albedo = true
	flower_material.roughness = 0.82
	var flower_instances := MultiMesh.new()
	flower_instances.transform_format = MultiMesh.TRANSFORM_3D
	flower_instances.use_colors = true
	flower_instances.mesh = flower_mesh
	var flower_count := 360
	flower_instances.instance_count = flower_count
	var flower_palette: Array[Color] = [Color(0.92, 0.79, 0.43), Color(0.84, 0.86, 0.72), Color(0.73, 0.49, 0.56), Color(0.67, 0.76, 0.82)]
	var placed_flowers := 0
	var flower_attempts := 0
	while placed_flowers < flower_count and flower_attempts < flower_count * 5:
		flower_attempts += 1
		var candidate := Vector2(rng.randf_range(-315.0, 315.0), rng.randf_range(-315.0, 315.0))
		if candidate.length() < 72.0 or _is_water_point(Vector3(candidate.x, 0.0, candidate.y)):
			continue
		var flower_y := _terrain_height(candidate.x, candidate.y)
		var flower_scale := rng.randf_range(0.65, 1.35)
		var flower_transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(flower_scale, flower_scale, flower_scale)), Vector3(candidate.x, flower_y + 0.12, candidate.y))
		flower_instances.set_instance_transform(placed_flowers, flower_transform)
		flower_instances.set_instance_color(placed_flowers, flower_palette[rng.randi_range(0, flower_palette.size() - 1)])
		placed_flowers += 1
	flower_instances.instance_count = placed_flowers
	var flowers := MultiMeshInstance3D.new()
	flowers.name = "Wildflowers"
	flowers.multimesh = flower_instances
	flowers.material_override = flower_material
	flowers.custom_aabb = AABB(Vector3(-360.0, -25.0, -360.0), Vector3(720.0, 150.0, 720.0))
	world_root.add_child(flowers)
func _is_water_point(point: Vector3) -> bool:
	for body in active_water_bodies:
		var center: Vector2 = body.center
		var radii: Vector2 = body.radii
		var normalized_x: float = (point.x - center.x) / radii.x
		var normalized_z: float = (point.z - center.y) / radii.y
		var angle := atan2(normalized_z, normalized_x)
		var radius_factor := _lake_radius_factor(angle, int(body.shape))
		if normalized_x * normalized_x + normalized_z * normalized_z <= radius_factor * radius_factor:
			return true
	return false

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
	world_environment_node = WorldEnvironment.new()
	var world_environment := world_environment_node
	var environment := Environment.new()
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.075, 0.19, 0.31)
	sky_material.sky_horizon_color = Color(0.66, 0.78, 0.84)
	sky_material.ground_bottom_color = Color(0.18, 0.23, 0.20)
	sky_material.ground_horizon_color = Color(0.57, 0.65, 0.60)
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.14
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.84, 0.92)
	environment.ambient_light_energy = 0.92
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.75, 0.79)
	environment.fog_density = 0.000075
	environment.fog_sun_scatter = 0.12
	world_environment.environment = environment
	add_child(world_environment)
	sun_light = DirectionalLight3D.new()
	var sun := sun_light
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.68
	sun.shadow_enabled = true
	sun.shadow_bias = 0.035
	sun.directional_shadow_max_distance = 520.0
	add_child(sun)
	_apply_graphics_quality()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	game_controls = Control.new()
	game_controls.name = "GameControls"
	game_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(game_controls)

	# Transparent full-screen input surface below all HUD controls.
	world_input_area = Control.new()
	world_input_area.name = "WorldInputArea"
	world_input_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_input_area.mouse_filter = Control.MOUSE_FILTER_STOP
	world_input_area.focus_mode = Control.FOCUS_NONE
	world_input_area.gui_input.connect(_on_world_gui_input)
	game_controls.add_child(world_input_area)

	var top := PanelContainer.new()
	top.name = "TopHUD"
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 12
	top.offset_top = 10
	top.offset_right = -12
	top.offset_bottom = 104
	top.add_theme_stylebox_override("panel", _panel_style())
	game_controls.add_child(top)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 3)
	top.add_child(top_box)
	var header := HBoxContainer.new()
	top_box.add_child(header)
	var title := Label.new()
	title.text = "SKYLINE MOBILE"
	title.add_theme_font_size_override("font_size", 19)
	header.add_child(title)
	stats_label = Label.new()
	stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_label.add_theme_font_size_override("font_size", 13)
	header.add_child(stats_label)
	map_button = _make_button("Карты", _open_map_menu)
	map_button.name = "MapMenuButton"
	map_button.custom_minimum_size = Vector2(70, 42)
	map_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(map_button)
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
	bottom_hud_panel = bottom
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 10
	bottom.offset_top = -172.0
	bottom.offset_right = -10
	bottom.offset_bottom = -8
	bottom.add_theme_stylebox_override("panel", _panel_style())
	game_controls.add_child(bottom)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	bottom.add_child(column)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 7)
	column.add_child(modes)
	road_mode_button = _make_button("Дороги", _set_mode.bind(Mode.ROAD))
	road_mode_button.name = "RoadModeButton"
	road_mode_button.toggle_mode = true
	modes.add_child(road_mode_button)
	zone_mode_button = _make_button("Зоны", _set_mode.bind(Mode.ZONE))
	zone_mode_button.name = "ZoneModeButton"
	zone_mode_button.toggle_mode = true
	modes.add_child(zone_mode_button)
	camera_mode_button = _make_button("Камера", _set_mode.bind(Mode.CAMERA))
	camera_mode_button.name = "CameraModeButton"
	camera_mode_button.toggle_mode = true
	modes.add_child(camera_mode_button)
	demolish_mode_button = _make_button("Снос", _set_mode.bind(Mode.DEMOLISH))
	demolish_mode_button.name = "DemolishModeButton"
	demolish_mode_button.toggle_mode = true
	modes.add_child(demolish_mode_button)
	service_mode_button = _make_button("Службы", _set_mode.bind(Mode.SERVICE))
	service_mode_button.name = "ServiceModeButton"
	service_mode_button.toggle_mode = true
	modes.add_child(service_mode_button)

	var zone_tools := HBoxContainer.new()
	zone_tools.name = "ZoneDrawTools"
	zone_tools_container = zone_tools
	zone_tools.add_theme_constant_override("separation", 7)
	column.add_child(zone_tools)
	parcel_mode_button = _make_button("Участки", _set_zone_draw_style.bind(ZoneDrawStyle.PARCELS))
	parcel_mode_button.name = "ParcelModeButton"
	parcel_mode_button.toggle_mode = true
	parcel_mode_button.button_pressed = true
	zone_tools.add_child(parcel_mode_button)
	area_mode_button = _make_button("Область", _set_zone_draw_style.bind(ZoneDrawStyle.AREA))
	area_mode_button.name = "AreaModeButton"
	area_mode_button.toggle_mode = true
	zone_tools.add_child(area_mode_button)

	var selectors := HBoxContainer.new()
	selectors.name = "ContextSelectors"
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
	service_picker = OptionButton.new()
	service_picker.name = "CityServicePicker"
	service_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for service in SERVICE_TYPES:
		service_picker.add_item("%s — €%d" % [service.name, int(service.cost)])
	service_picker.item_selected.connect(func(index: int):
		service_index = index
		if mode == Mode.SERVICE:
			_set_status("%s: стоимость €%d, содержание €%d за цикл, радиус %.0f м." % [SERVICE_TYPES[index].name, SERVICE_TYPES[index].cost, SERVICE_TYPES[index].upkeep, SERVICE_TYPES[index].radius])
	)
	selectors.add_child(service_picker)
	service_coverage_button = _make_button("Покрытие: выкл", _toggle_service_coverage)
	service_coverage_button.name = "ServiceCoverageModeButton"
	service_coverage_button.custom_minimum_size = Vector2(132.0, 38.0)
	selectors.add_child(service_coverage_button)
	service_coverage_label = Label.new()
	service_coverage_label.name = "ServiceCoverageInfo"
	service_coverage_label.add_theme_font_size_override("font_size", 12)
	service_coverage_label.add_theme_color_override("font_color", Color(0.68, 0.83, 0.86))
	column.add_child(service_coverage_label)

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
	_build_main_menu_overlay(layer)
	_update_hud()
	game_controls.visible = false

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
	var settings_viewport_size := get_viewport().get_visible_rect().size
	var settings_width := minf(440.0, settings_viewport_size.x - 24.0)
	var settings_height := minf(620.0, settings_viewport_size.y - 20.0)
	panel.offset_left = -settings_width * 0.5
	panel.offset_top = -settings_height * 0.5
	panel.offset_right = settings_width * 0.5
	panel.offset_bottom = settings_height * 0.5
	panel.add_theme_stylebox_override("panel", _panel_style())
	settings_overlay.add_child(panel)
	var settings_scroll := ScrollContainer.new()
	settings_scroll.name = "SettingsScroll"
	settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(settings_scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 5)
	settings_scroll.add_child(content)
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

	var graphics_section := Label.new()
	graphics_section.text = "КАЧЕСТВО ГРАФИКИ"
	graphics_section.add_theme_font_size_override("font_size", 14)
	graphics_section.add_theme_color_override("font_color", Color(0.55, 0.78, 0.91))
	content.add_child(graphics_section)
	graphics_quality_picker = OptionButton.new()
	graphics_quality_picker.name = "GraphicsQualityPicker"
	graphics_quality_picker.add_item("Низкое — для слабых телефонов", 0)
	graphics_quality_picker.add_item("Среднее — баланс качества и FPS", 1)
	graphics_quality_picker.add_item("Высокое — максимум деталей", 2)
	graphics_quality_picker.select(graphics_quality)
	graphics_quality_picker.item_selected.connect(_on_graphics_quality_selected)
	graphics_quality_picker.custom_minimum_size = Vector2(0, 40)
	content.add_child(graphics_quality_picker)
	var graphics_hint := Label.new()
	graphics_hint.text = "Меняет тени, детализацию воды и плотность зелени."
	graphics_hint.add_theme_font_size_override("font_size", 10)
	graphics_hint.add_theme_color_override("font_color", Color(0.65, 0.73, 0.78))
	content.add_child(graphics_hint)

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
	sensitivity_slider.max_value = 5.0
	sensitivity_slider.step = 0.05
	sensitivity_slider.value = camera_sensitivity
	var sensitivity_row := HBoxContainer.new()
	sensitivity_row.add_theme_constant_override("separation", 6)
	sensitivity_down_button = _make_button("−", _adjust_camera_sensitivity.bind(-0.25))
	sensitivity_down_button.custom_minimum_size = Vector2(42.0, 42.0)
	sensitivity_row.add_child(sensitivity_down_button)
	sensitivity_slider.custom_minimum_size = Vector2(0, 42)
	sensitivity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	sensitivity_slider.drag_ended.connect(_on_settings_slider_released)
	sensitivity_row.add_child(sensitivity_slider)
	sensitivity_up_button = _make_button("+", _adjust_camera_sensitivity.bind(0.25))
	sensitivity_up_button.custom_minimum_size = Vector2(42.0, 42.0)
	sensitivity_row.add_child(sensitivity_up_button)
	content.add_child(sensitivity_row)
	var sensitivity_hint := Label.new()
	sensitivity_hint.text = "0,5× — медленно     5,0× — быстро"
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
		camera_sensitivity = clampf(float(config.get_value("camera", "sensitivity", 1.5)), 0.5, 5.0)
		music_enabled = bool(config.get_value("audio", "music_enabled", true))
		effects_enabled = bool(config.get_value("audio", "effects_enabled", true))
		music_volume = clampf(float(config.get_value("audio", "music_volume", 0.42)), 0.0, 1.0)
		effects_volume = clampf(float(config.get_value("audio", "effects_volume", 0.72)), 0.0, 1.0)
		graphics_quality = clampi(int(config.get_value("graphics", "quality", 1)), 0, 2)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("camera", "sensitivity", camera_sensitivity)
	config.set_value("audio", "music_enabled", music_enabled)
	config.set_value("audio", "effects_enabled", effects_enabled)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.set_value("graphics", "quality", graphics_quality)
	var save_error := config.save("user://settings.cfg")
	if save_error != OK:
		push_warning("Could not save Skyline Mobile settings: %s" % error_string(save_error))

func _open_settings() -> void:
	settings_overlay.visible = true

func _close_settings() -> void:
	settings_overlay.visible = false

func _on_sensitivity_changed(value: float) -> void:
	camera_sensitivity = clampf(value, 0.5, 5.0)
	if sensitivity_value_label != null:
		sensitivity_value_label.text = "Чувствительность: %.2f×" % camera_sensitivity
	_save_settings()

func _on_settings_slider_released(_changed: bool) -> void:
	_save_settings()

func _adjust_camera_sensitivity(delta: float) -> void:
	_on_sensitivity_changed(camera_sensitivity + delta)
	if sensitivity_slider != null:
		sensitivity_slider.set_value_no_signal(camera_sensitivity)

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
	var duration := 16.0
	var sample_count := int(sample_rate * duration)
	var progression: Array = [
		[110.0, 164.81, 220.0, 261.63],
		[87.31, 130.81, 174.61, 220.0],
		[174.61, 220.0, 261.63, 329.63],
		[130.81, 164.81, 196.0, 261.63]
	]
	var bass_notes: Array[float] = [55.0, 43.65, 87.31, 65.41]
	var melody_notes: Array[float] = [440.0, 392.0, 349.23, 392.0, 523.25, 440.0, 392.0, 349.23, 392.0, 440.0, 523.25, 440.0, 392.0, 349.23, 329.63, 392.0]
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var bar_index := int(floor(time / 4.0)) % progression.size()
		var local_time := fmod(time, 4.0)
		var next_bar := (bar_index + 1) % progression.size()
		var transition := clampf((local_time - 3.55) / 0.45, 0.0, 1.0)
		transition = transition * transition * (3.0 - 2.0 * transition)
		var pad_current := _ambient_chord_sample(progression[bar_index], time)
		var pad_next := _ambient_chord_sample(progression[next_bar], time)
		var pad := lerpf(pad_current, pad_next, transition) * 0.22
		var bass_current := sin(TAU * bass_notes[bar_index] * time) * 0.10
		var bass_next := sin(TAU * bass_notes[next_bar] * time) * 0.10
		var bass := lerpf(bass_current, bass_next, transition)
		var note_slot := bar_index * 4 + clampi(int(floor(local_time)), 0, 3)
		var note_age := fmod(local_time, 1.0)
		var note_envelope := exp(-2.7 * note_age) * clampf(note_age / 0.045, 0.0, 1.0)
		var melody_frequency := melody_notes[note_slot]
		var melody := (sin(TAU * melody_frequency * time) + 0.22 * sin(TAU * melody_frequency * 2.0 * time)) * note_envelope * 0.045
		var slow_breath := 0.92 + 0.08 * sin(TAU * time / duration)
		var sample_value := int(round(clampf((pad + bass + melody) * slow_breath, -0.75, 0.75) * 32767.0))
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

func _ambient_chord_sample(chord: Array, time: float) -> float:
	var value := 0.0
	for note_index in range(chord.size()):
		var frequency: float = float(chord[note_index])
		var phase := float(note_index) * 0.11
		value += sin(TAU * frequency * time + phase) * 0.62
		value += sin(TAU * frequency * 2.0 * time + phase * 1.4) * 0.075
	return value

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
	style.bg_color = Color(0.035, 0.055, 0.075, 0.96)
	style.border_color = Color(0.30, 0.43, 0.50, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 3.0)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
func _make_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.88, 0.93, 0.94))
	button.add_theme_color_override("font_hover_color", Color(0.98, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	button.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.15, 0.18, 0.98)
	normal.border_color = Color(0.25, 0.37, 0.42, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.25, 0.28, 1.0)
	hover.border_color = Color(0.39, 0.64, 0.63)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.12, 0.34, 0.31, 1.0)
	pressed.border_color = Color(0.49, 0.78, 0.65)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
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
	draw_path_points.clear()
	zone_parcel_start.clear()
	zone_parcel_current.clear()
	preview_mesh.visible = false
	match mode:
		Mode.ROAD:
			_set_status("Дороги: проведите линию; соединения с дорогами создают закруглённые узлы.")
		Mode.ZONE:
			if zone_draw_style == ZoneDrawStyle.PARCELS:
				_set_status("Участки: нажмите на квадрат рядом с дорогой или проведите вдоль улицы.")
			else:
				_set_status("Область: зажмите карту и протяните прямоугольное выделение. Рядом с улицей оно ориентируется по дороге.")
		Mode.CAMERA:
			_set_status("Камера: перетаскивайте карту; направление движения инвертировано.")
		Mode.DEMOLISH:
			_set_status("Снос: коснитесь дороги, зоны или городской службы.")
		Mode.SERVICE:
			_set_status("Городские службы: удерживайте палец для предпросмотра, затем отпустите для установки. Радиусы скрыты — их можно включить кнопкой «Покрытие».")
	for service in service_buildings:
		var service_node := service.get("node") as Node3D
		if service_node != null and is_instance_valid(service_node):
			var coverage := service_node.get_node_or_null("ServiceCoverage") as MeshInstance3D
			if coverage != null:
				coverage.visible = mode == Mode.SERVICE and service_coverage_mode
	if service_placement_preview != null:
		service_placement_preview.visible = false
	if mode != Mode.SERVICE:
		service_coverage_mode = false
	_update_hud()

func _toggle_service_coverage() -> void:
	if mode != Mode.SERVICE:
		return
	service_coverage_mode = not service_coverage_mode
	for service in service_buildings:
		var service_node := service.get("node") as Node3D
		if service_node != null and is_instance_valid(service_node):
			var coverage := service_node.get_node_or_null("ServiceCoverage") as MeshInstance3D
			if coverage != null:
				coverage.visible = service_coverage_mode
	if service_coverage_button != null:
		service_coverage_button.text = "Покрытие: вкл" if service_coverage_mode else "Покрытие: выкл"
	_set_status("Отображение радиусов обслуживания %s." % ("включено" if service_coverage_mode else "выключено"))
	_update_hud()

func _set_zone_draw_style(next_style: int) -> void:
	zone_draw_style = next_style
	drawing = false
	draw_armed = false
	zone_parcel_start.clear()
	zone_parcel_current.clear()
	preview_mesh.visible = false
	if parcel_mode_button != null:
		parcel_mode_button.button_pressed = zone_draw_style == ZoneDrawStyle.PARCELS
	if area_mode_button != null:
		area_mode_button.button_pressed = zone_draw_style == ZoneDrawStyle.AREA
	if mode == Mode.ZONE:
		if zone_draw_style == ZoneDrawStyle.PARCELS:
			_set_status("Участки: нажмите на квадрат рядом с дорогой или проведите вдоль улицы.")
		else:
			_set_status("Область: начните рядом с дорогой и выделите участок по направлению улицы.")

func _pointer_down(id: int, screen: Vector2) -> void:
	pointers[id] = {"position": screen, "previous": screen}
	if mode == Mode.CAMERA:
		return
	var hit: Variant = _screen_to_ground(screen)
	if hit == null:
		if mode in [Mode.ROAD, Mode.ZONE]:
			_set_status("Не удалось определить поверхность. Коснитесь открытого участка карты.")
		return
	if mode in [Mode.ROAD, Mode.ZONE, Mode.SERVICE] and _is_water_point(hit):
		_set_status("Это водоём. Строительство на воде пока недоступно.")
		return
	if mode == Mode.SERVICE:
		drawing = true
		pointer_down_screen = screen
		draw_start = hit
		draw_current = hit
		_update_service_placement_preview(hit)
		return
	if mode == Mode.ZONE and zone_draw_style == ZoneDrawStyle.PARCELS:
		var parcel := _find_nearest_zoning_parcel(hit)
		if parcel.is_empty():
			_set_status("Выберите подсвеченный квадрат рядом с дорогой.")
			return
		drawing = true
		pointer_down_screen = screen
		zone_parcel_start = parcel
		zone_parcel_current = parcel
		draw_start = parcel.origin
		draw_current = parcel.origin
		_update_preview()
	elif mode in [Mode.ROAD, Mode.ZONE]:
		drawing = true
		pointer_down_screen = screen
		var adjusted_hit: Vector3 = Vector3(hit.x, hit.y, hit.z)
		if mode == Mode.ROAD:
			adjusted_hit = _snap_to_road_network(adjusted_hit)
			if not draw_armed:
				draw_path_points.clear()
				draw_path_points.append(adjusted_hit)
			elif draw_path_points.is_empty():
				draw_path_points.append(draw_start)
			elif draw_path_points[draw_path_points.size() - 1].distance_to(adjusted_hit) > 2.0:
				draw_path_points.append(adjusted_hit)
		elif mode == Mode.ZONE:
			if not draw_armed:
				# Keep the world point under the finger as the true selection origin.
				# A nearby road may orient the rectangle, but must never move its anchor.
				zone_area_direction = Vector2.RIGHT
				zone_area_normal = Vector2.DOWN
				var alignment := _nearest_road_alignment(adjusted_hit)
				if not alignment.is_empty() and float(alignment.distance) <= 28.0:
					zone_area_direction = alignment.direction
					zone_area_normal = alignment.normal
			else:
				adjusted_hit = _area_selection_endpoint(hit)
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
	elif drawing and mode == Mode.SERVICE:
		var service_hit: Variant = _screen_to_ground(screen)
		if service_hit != null:
			draw_current = service_hit
			_update_service_placement_preview(service_hit)
	elif drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			if mode == Mode.ROAD:
				draw_current = _snap_to_road_network(hit)
				if draw_path_points.is_empty():
					draw_path_points.append(draw_start)
				var last_point: Vector3 = draw_path_points[draw_path_points.size() - 1]
				if last_point.distance_to(draw_current) >= 3.2 and draw_path_points.size() < 128:
					draw_path_points.append(draw_current)
			elif zone_draw_style == ZoneDrawStyle.PARCELS:
				var parcel := _find_nearest_zoning_parcel(hit)
				if not parcel.is_empty() and int(parcel.road_index) == int(zone_parcel_start.road_index) and float(parcel.side_sign) == float(zone_parcel_start.side_sign):
					zone_parcel_current = parcel
					draw_current = parcel.origin
			else:
				draw_current = _area_selection_endpoint(hit)
			_update_preview()
func _pointer_up(id: int, screen: Vector2) -> void:
	if not pointers.has(id):
		return
	if drawing and mode == Mode.SERVICE:
		var service_hit: Variant = _screen_to_ground(screen)
		if service_hit != null:
			_build_service_building(service_hit)
		if service_placement_preview != null:
			service_placement_preview.visible = false
		drawing = false
	elif drawing and mode == Mode.ZONE and zone_draw_style == ZoneDrawStyle.PARCELS:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			var parcel := _find_nearest_zoning_parcel(hit)
			if not parcel.is_empty() and int(parcel.road_index) == int(zone_parcel_start.road_index) and float(parcel.side_sign) == float(zone_parcel_start.side_sign):
				zone_parcel_current = parcel
		_commit_parcel_zoning()
	elif drawing:
		var hit: Variant = _screen_to_ground(screen)
		if hit != null:
			if mode == Mode.ROAD:
				draw_current = _snap_to_road_network(hit)
				if draw_path_points.is_empty():
					draw_path_points.append(draw_start)
				var last_point: Vector3 = draw_path_points[draw_path_points.size() - 1]
				if last_point.distance_to(draw_current) > 0.75:
					draw_path_points.append(draw_current)
			elif mode == Mode.ZONE and zone_draw_style == ZoneDrawStyle.AREA:
				draw_current = _area_selection_endpoint(hit)
		var dragged := pointer_down_screen.distance_to(screen) >= 6.0
		if dragged or draw_armed:
			_commit_drawing()
		else:
			draw_armed = true
			drawing = false
			preview_mesh.visible = false
			_set_status("Начальная точка выбрана. Коснитесь конца выделения или протяните область.")
	pointers.erase(id)
	if pointers.is_empty():
		drawing = false
		preview_mesh.visible = false
func _pan_camera(screen_delta: Vector2) -> void:
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var forward := Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
	var scale := camera_distance_goal * 0.00075 * camera_sensitivity
	var movement := (-right * screen_delta.x - forward * screen_delta.y) * scale
	camera_target_goal += movement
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
	var current_distance := 4.0
	for sample_index in range(1400):
		var sample_point := origin + direction * current_distance
		if absf(sample_point.x) > WORLD_SIZE * 0.5 or absf(sample_point.z) > WORLD_SIZE * 0.5:
			return null
		if sample_point.y <= _terrain_height(sample_point.x, sample_point.z):
			var low := previous_distance
			var high := current_distance
			for refine_index in range(18):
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
		current_distance += 4.0
	return null

func _area_selection_endpoint(hit: Vector3) -> Vector3:
	var relative := Vector2(hit.x - draw_start.x, hit.z - draw_start.z)
	var along := relative.dot(zone_area_direction)
	var across := relative.dot(zone_area_normal)
	var endpoint_2d := Vector2(draw_start.x, draw_start.z) + zone_area_direction * along + zone_area_normal * across
	return Vector3(endpoint_2d.x, _terrain_height(endpoint_2d.x, endpoint_2d.y), endpoint_2d.y)

func _update_preview() -> void:
	if mode == Mode.ROAD:
		var preview_points: Array[Vector3] = draw_path_points.duplicate()
		if preview_points.is_empty():
			preview_points.append(draw_start)
		if preview_points[preview_points.size() - 1].distance_to(draw_current) > 0.2:
			preview_points.append(draw_current)
		var smooth_preview := _smooth_road_path(preview_points)
		preview_mesh.mesh = _make_road_path_mesh(smooth_preview, float(ROAD_TYPES[road_index].width), 1.45)
	elif zone_draw_style == ZoneDrawStyle.PARCELS and not zone_parcel_current.is_empty():
		var parcel_origin: Vector3 = zone_parcel_current.origin
		var parcel_direction: Vector2 = zone_parcel_current.direction
		var parcel_normal: Vector2 = zone_parcel_current.normal
		preview_mesh.mesh = _make_oriented_rectangle_mesh(parcel_origin, parcel_direction, parcel_normal, float(zone_parcel_current.length), float(zone_parcel_current.depth), 1.1)
	else:
		var delta := Vector2(draw_current.x - draw_start.x, draw_current.z - draw_start.z)
		var along := delta.dot(zone_area_direction)
		var across := delta.dot(zone_area_normal)
		preview_mesh.mesh = _make_oriented_rectangle_mesh(draw_start, zone_area_direction, zone_area_normal, along, across, 0.95)
	var material := StandardMaterial3D.new()
	var preview_color := Color(0.85, 0.9, 0.95)
	if mode == Mode.ZONE:
		var zone_type: Dictionary = ZONE_TYPES[zone_index]
		preview_color = zone_type.color
	material.albedo_color = Color(preview_color.r, preview_color.g, preview_color.b, 0.48)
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
		var raw_path: Array[Vector3] = draw_path_points.duplicate()
		if raw_path.is_empty():
			raw_path = [draw_start, draw_current]
		raw_path[0] = draw_start
		if raw_path.size() == 1:
			raw_path.append(draw_current)
		else:
			raw_path[raw_path.size() - 1] = draw_current
		var smooth_path := _smooth_road_path(raw_path)
		if _road_path_crosses_water(smooth_path):
			_set_status("Нельзя проложить дорогу через водоём. Мосты появятся в следующем этапе.")
			draw_path_points.clear()
			return
		var length := _road_path_length(smooth_path)
		if length < 2.0:
			_set_status("Протяните дорогу дальше.")
			draw_path_points.clear()
			return
		var road: Dictionary = ROAD_TYPES[road_index]
		var cost := int(ceil(length * float(road.cost) / 10.0))
		if cash < cost:
			_set_status("Недостаточно средств. Требуется €%d." % cost)
			draw_path_points.clear()
			return
		var road_root := Node3D.new()
		road_root.name = "Road_%d" % roads.size()
		var material := _make_road_material(road.color)
		var mesh := MeshInstance3D.new()
		mesh.name = "Asphalt"
		mesh.mesh = _make_road_path_mesh(smooth_path, float(road.width), 1.05)
		mesh.material_override = material
		road_root.add_child(mesh)
		if float(road.width) <= 10.0:
			var sidewalk_material := _make_sidewalk_material()
			for sidewalk_side in [-1.0, 1.0]:
				var sidewalk_offset: float = (float(road.width) * 0.5 + 1.0) * float(sidewalk_side)
				var sidewalk := MeshInstance3D.new()
				sidewalk.name = "SidewalkLeft" if sidewalk_side < 0.0 else "SidewalkRight"
				sidewalk.mesh = _make_road_path_mesh(_offset_road_path(smooth_path, sidewalk_offset), 1.8, 0.99)
				sidewalk.material_override = sidewalk_material
				road_root.add_child(sidewalk)
				var curb := MeshInstance3D.new()
				curb.name = "CurbLeft" if sidewalk_side < 0.0 else "CurbRight"
				curb.mesh = _make_road_path_mesh(_offset_road_path(smooth_path, (float(road.width) * 0.5 + 1.96) * sidewalk_side), 0.18, 1.08)
				var curb_material := StandardMaterial3D.new()
				curb_material.albedo_color = Color(0.65, 0.68, 0.66)
				curb_material.roughness = 0.88
				curb.material_override = curb_material
				road_root.add_child(curb)
		var marking := MeshInstance3D.new()
		marking.name = "CenterMarking"
		marking.mesh = _make_road_path_mesh(smooth_path, 0.24, 1.38)
		var marking_material := StandardMaterial3D.new()
		marking_material.albedo_color = Color(0.88, 0.82, 0.58, 0.88)
		marking_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marking_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		marking_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		marking.material_override = marking_material
		road_root.add_child(marking)
		_add_street_lighting(road_root, smooth_path, float(road.width))
		for endpoint_index in [0, smooth_path.size() - 1]:
			var cap := MeshInstance3D.new()
			cap.name = "RoundedEndCap_%d" % endpoint_index
			var endpoint: Vector3 = smooth_path[endpoint_index]
			cap.mesh = _make_junction_disc(endpoint, float(road.width) * 0.5)
			cap.material_override = material
			road_root.add_child(cap)
		world_root.add_child(road_root)
		var zoning_guides := Node3D.new()
		zoning_guides.name = "ZoningGuides"
		zoning_guides.visible = false
		for path_index in range(smooth_path.size() - 1):
			var guide_segment := _create_zoning_guides(smooth_path[path_index], smooth_path[path_index + 1], float(road.width))
			for guide_item in guide_segment.get_children():
				guide_segment.remove_child(guide_item)
				zoning_guides.add_child(guide_item)
			guide_segment.free()
		road_root.add_child(zoning_guides)
		zoning_guides.visible = mode == Mode.ZONE
		roads.append({"start":draw_start,"end":draw_current,"path":smooth_path,"width":float(road.width),"type":road_index,"cost":cost,"color":road.color,"node":road_root})
		_refresh_service_road_connections()
		_refresh_road_junctions()
		_refresh_traffic_agents()
		_refresh_pedestrian_agents()
		cash -= cost
		_set_status("%s построена. Длина %.0f м, закруглённые края и плавные повороты добавлены." % [road.name, length])
		_play_sfx(road_build_stream)
		draw_path_points.clear()
	elif mode == Mode.ZONE:
		var zone_type: Dictionary = ZONE_TYPES[zone_index]
		var delta := Vector2(draw_current.x - draw_start.x, draw_current.z - draw_start.z)
		var along := delta.dot(zone_area_direction)
		var across := delta.dot(zone_area_normal)
		var area := absf(along * across)
		var cost := int(ceil(area * float(zone_type.cost) / 100.0))
		if area < 16.0:
			_set_status("Участок слишком мал.")
			return
		if cash < cost:
			_set_status("Недостаточно средств. Требуется €%d." % cost)
			return
		var mesh := MeshInstance3D.new()
		mesh.name = "Zone_%d" % zones.size()
		mesh.mesh = _make_oriented_rectangle_mesh(draw_start, zone_area_direction, zone_area_normal, along, across, 0.85)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(zone_type.color.r, zone_type.color.g, zone_type.color.b, 0.38)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = material
		world_root.add_child(mesh)
		var center_2d := Vector2(draw_start.x, draw_start.z) + zone_area_direction * (along * 0.5) + zone_area_normal * (across * 0.5)
		var center := Vector3(center_2d.x, _terrain_height(center_2d.x, center_2d.y), center_2d.y)
		zones.append({"shape":"oriented","origin":draw_start,"direction":zone_area_direction,"normal":zone_area_normal,"length":along,"depth":across,"center":center,"start":draw_start,"end":draw_current,"data":zone_type,"cost":cost,"node":mesh,"buildings":[],"growth":0})
		cash -= cost
		_set_status("%s: участок %.0f м², €%d." % [zone_type.name, area, cost])
		_play_sfx(zone_build_stream)
	_update_hud()
	preview_mesh.visible = false
	drawing = false
func _smooth_road_path(points: Array[Vector3]) -> Array[Vector3]:
	if points.size() <= 2:
		return points.duplicate()
	var result: Array[Vector3] = [points[0]]
	var subdivisions := 4
	for segment_index in range(points.size() - 1):
		var p0: Vector3 = points[maxi(0, segment_index - 1)]
		var p1: Vector3 = points[segment_index]
		var p2: Vector3 = points[segment_index + 1]
		var p3: Vector3 = points[mini(points.size() - 1, segment_index + 2)]
		for step in range(1, subdivisions + 1):
			var t := float(step) / float(subdivisions)
			var t2 := t * t
			var t3 := t2 * t
			var sample := 0.5 * ((p1 * 2.0) + (-p0 + p2) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (-p0 + p1 * 3.0 - p2 * 3.0 + p3) * t3)
			result.append(sample)
	return result

func _road_path_length(path: Array[Vector3]) -> float:
	var length := 0.0
	for i in range(path.size() - 1):
		length += path[i].distance_to(path[i + 1])
	return length

func _road_path_crosses_water(path: Array[Vector3]) -> bool:
	for i in range(path.size() - 1):
		if _segment_crosses_water(path[i], path[i + 1]):
			return true
	return false

func _make_road_path_mesh(path: Array[Vector3], width: float, y_offset: float) -> ArrayMesh:
	if path.size() < 2:
		return _make_strip(Vector3.ZERO, Vector3(1.0, 0.0, 0.0), width, y_offset, Color.WHITE)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(path.size()):
		var previous: Vector3 = path[maxi(0, i - 1)]
		var next: Vector3 = path[mini(path.size() - 1, i + 1)]
		var tangent := Vector2(next.x - previous.x, next.z - previous.z)
		if tangent.length() < 0.001:
			tangent = Vector2.RIGHT
		tangent = tangent.normalized()
		var side := Vector2(-tangent.y, tangent.x) * width * 0.5
		var center: Vector3 = path[i]
		var left_x := center.x + side.x
		var left_z := center.z + side.y
		var right_x := center.x - side.x
		var right_z := center.z - side.y
		vertices.append(Vector3(left_x, _terrain_height(left_x, left_z) + y_offset, left_z))
		vertices.append(Vector3(right_x, _terrain_height(right_x, right_z) + y_offset, right_z))
		uvs.append(Vector2(left_x, left_z) * 0.12)
		uvs.append(Vector2(right_x, right_z) * 0.12)
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(path.size() - 1):
		var start := i * 2
		indices.append_array(PackedInt32Array([start, start + 2, start + 3, start, start + 3, start + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var road_mesh := ArrayMesh.new()
	road_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return road_mesh

func _offset_road_path(path: Array[Vector3], offset: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for i in range(path.size()):
		var previous: Vector3 = path[maxi(0, i - 1)]
		var next: Vector3 = path[mini(path.size() - 1, i + 1)]
		var tangent := Vector2(next.x - previous.x, next.z - previous.z).normalized()
		var side := Vector2(-tangent.y, tangent.x) * offset
		var x := path[i].x + side.x
		var z := path[i].z + side.y
		result.append(Vector3(x, _terrain_height(x, z), z))
	return result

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
	var parcel_length := 18.0
	var parcel_count := clampi(int(ceil(road_length / parcel_length)), 1, 36)
	var depth := 18.0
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

func _nearest_road_alignment(point: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	var point_2d := Vector2(point.x, point.z)
	for road_index_value in range(roads.size()):
		var road: Dictionary = roads[road_index_value]
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var segment_length_squared := segment.length_squared()
			if segment_length_squared < 0.01:
				continue
			var direction := segment.normalized()
			var normal := Vector2(-direction.y, direction.x)
			var relative := point_2d - Vector2(a.x, a.z)
			var t := clampf(relative.dot(segment) / segment_length_squared, 0.0, 1.0)
			var closest := Vector2(a.x, a.z) + segment * t
			var offset := point_2d - closest
			var distance := offset.length()
			if distance < best_distance:
				best_distance = distance
				var side_sign: float = 1.0 if offset.dot(normal) >= 0.0 else -1.0
				best = {"road_index":road_index_value,"segment_index":segment_index,"direction":direction,"normal":normal * side_sign,"side_sign":side_sign,"closest":closest,"distance":distance,"width":float(road.width),"along":segment.length() * t}
	return best
func _get_zoning_parcel_data(road_index_value: int, side_sign: float, parcel_index: int, segment_index: int = 0) -> Dictionary:
	if road_index_value < 0 or road_index_value >= roads.size():
		return {}
	var road: Dictionary = roads[road_index_value]
	var path: Array = road.get("path", [road.start, road.end])
	if segment_index < 0 or segment_index >= path.size() - 1:
		return {}
	var a: Vector3 = path[segment_index]
	var b: Vector3 = path[segment_index + 1]
	var segment := Vector2(b.x - a.x, b.z - a.z)
	var road_length := segment.length()
	if road_length < 2.0:
		return {}
	var direction := segment.normalized()
	var base_normal := Vector2(-direction.y, direction.x)
	var normal := base_normal * side_sign
	var parcel_length := 18.0
	var start_along := minf(float(parcel_index) * parcel_length, road_length)
	var end_along := minf(float(parcel_index + 1) * parcel_length, road_length)
	var actual_length := end_along - start_along
	var depth := 18.0
	var frontage_offset := float(road.width) * 0.5 + 2.5
	var origin_2d := Vector2(a.x, a.z) + direction * start_along + normal * frontage_offset
	var center_2d := origin_2d + direction * (actual_length * 0.5) + normal * (depth * 0.5)
	var origin := Vector3(origin_2d.x, _terrain_height(origin_2d.x, origin_2d.y), origin_2d.y)
	var center := Vector3(center_2d.x, _terrain_height(center_2d.x, center_2d.y), center_2d.y)
	return {"road_index":road_index_value,"segment_index":segment_index,"side_sign":side_sign,"parcel_index":parcel_index,"origin":origin,"center":center,"direction":direction,"normal":normal,"length":actual_length,"depth":depth,"area":actual_length * depth}
func _find_nearest_zoning_parcel(point: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	var point_2d := Vector2(point.x, point.z)
	for road_index_value in range(roads.size()):
		var road: Dictionary = roads[road_index_value]
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var road_length := segment.length()
			if road_length < 2.0:
				continue
			var direction := segment.normalized()
			var base_normal := Vector2(-direction.y, direction.x)
			var relative := point_2d - Vector2(a.x, a.z)
			var along := relative.dot(direction)
			if along < 0.0 or along > road_length:
				continue
			var side_distance := relative.dot(base_normal)
			var side_sign: float = 1.0 if side_distance >= 0.0 else -1.0
			var outward_distance := absf(side_distance)
			var frontage_offset := float(road.width) * 0.5 + 2.5
			var depth := 18.0
			var parcel_index := clampi(int(floor(along / 18.0)), 0, maxi(0, int(ceil(road_length / 18.0)) - 1))
			var parcel_start := float(parcel_index) * 18.0
			var parcel_end := minf(parcel_start + 18.0, road_length)
			var along_error := maxf(maxf(parcel_start - along, along - parcel_end), 0.0)
			var depth_error := maxf(maxf(frontage_offset - outward_distance, outward_distance - (frontage_offset + depth)), 0.0)
			var distance := Vector2(along_error, depth_error).length()
			if distance < best_distance:
				best_distance = distance
				best = _get_zoning_parcel_data(road_index_value, side_sign, parcel_index, segment_index)
	if best_distance > 10.0:
		return {}
	return best
func _make_oriented_rectangle_mesh(origin: Vector3, direction: Vector2, normal: Vector2, length: float, depth: float, y_offset: float) -> ArrayMesh:
	var base := Vector2(origin.x, origin.z)
	var p0 := base
	var p1 := base + direction * length
	var p2 := p1 + normal * depth
	var p3 := base + normal * depth
	var a := Vector3(p0.x, _terrain_height(p0.x, p0.y) + y_offset, p0.y)
	var b := Vector3(p1.x, _terrain_height(p1.x, p1.y) + y_offset, p1.y)
	var c := Vector3(p2.x, _terrain_height(p2.x, p2.y) + y_offset, p2.y)
	var d := Vector3(p3.x, _terrain_height(p3.x, p3.y) + y_offset, p3.y)
	return _quad_mesh(a, b, c, d)

func _commit_parcel_zoning() -> void:
	if zone_parcel_start.is_empty() or zone_parcel_current.is_empty():
		_set_status("Выберите подсвеченный участок рядом с дорогой.")
	else:
		var road_index_value := int(zone_parcel_start.road_index)
		var segment_index := int(zone_parcel_start.get("segment_index", 0))
		var side_sign := float(zone_parcel_start.side_sign)
		var start_index := int(zone_parcel_start.parcel_index)
		var end_index := int(zone_parcel_current.parcel_index)
		if int(zone_parcel_current.road_index) != road_index_value or int(zone_parcel_current.get("segment_index", 0)) != segment_index or float(zone_parcel_current.side_sign) != side_sign:
			end_index = start_index
		var low_index := mini(start_index, end_index)
		var high_index := maxi(start_index, end_index)
		var built_count := 0
		for parcel_index in range(low_index, high_index + 1):
			if _create_zoning_parcel(road_index_value, side_sign, parcel_index, segment_index):
				built_count += 1
		if built_count > 0:
			_set_status("Создано участков: %d." % built_count)
		_update_hud()
	zone_parcel_start.clear()
	zone_parcel_current.clear()
	drawing = false
	preview_mesh.visible = false
func _create_zoning_parcel(road_index_value: int, side_sign: float, parcel_index: int, segment_index: int = 0) -> bool:
	var parcel := _get_zoning_parcel_data(road_index_value, side_sign, parcel_index, segment_index)
	if parcel.is_empty():
		return false
	var center: Vector3 = parcel.center
	for existing_zone in zones:
		if existing_zone.has("center"):
			var existing_center: Vector3 = existing_zone.center
			if existing_center.distance_to(center) < 3.0:
				return false
	var zone_type: Dictionary = ZONE_TYPES[zone_index]
	var area: float = float(parcel.area)
	var cost := int(ceil(area * float(zone_type.cost) / 100.0))
	if cash < cost:
		_set_status("Недостаточно средств. Требуется €%d." % cost)
		return false
	var mesh := MeshInstance3D.new()
	mesh.name = "ZoneParcel_%d" % zones.size()
	mesh.mesh = _make_oriented_rectangle_mesh(parcel.origin, parcel.direction, parcel.normal, float(parcel.length), float(parcel.depth), 0.85)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(zone_type.color.r, zone_type.color.g, zone_type.color.b, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	world_root.add_child(mesh)
	zones.append({"shape":"parcel","origin":parcel.origin,"direction":parcel.direction,"normal":parcel.normal,"length":parcel.length,"depth":parcel.depth,"center":center,"start":parcel.origin,"end":center,"parcel_road_index":road_index_value,"parcel_segment_index":segment_index,"parcel_side":side_sign,"parcel_index":parcel_index,"data":zone_type,"cost":cost,"node":mesh,"buildings":[],"growth":0})
	cash -= cost
	_play_sfx(zone_build_stream)
	return true
func _refresh_road_junctions() -> void:
	if world_root == null:
		return
	var old_root := world_root.get_node_or_null("RoadJunctions")
	if old_root != null:
		old_root.free()
	var root_node := Node3D.new()
	root_node.name = "RoadJunctions"
	world_root.add_child(root_node)
	var junction_data: Array[Dictionary] = []
	for road_index_value in range(roads.size()):
		var road: Dictionary = roads[road_index_value]
		var road_path: Array = road.get("path", [road.start, road.end])
		if road_path.size() < 2:
			continue
		var endpoints: Array[Vector3] = [road_path[0], road_path[road_path.size() - 1]]
		for endpoint_index in range(endpoints.size()):
			var endpoint: Vector3 = endpoints[endpoint_index]
			for other_index in range(roads.size()):
				if other_index == road_index_value:
					continue
				var other: Dictionary = roads[other_index]
				var other_path: Array = other.get("path", [other.start, other.end])
				for segment_index in range(other_path.size() - 1):
					var other_start: Vector3 = other_path[segment_index]
					var other_end: Vector3 = other_path[segment_index + 1]
					var segment := Vector2(other_end.x - other_start.x, other_end.z - other_start.z)
					if segment.length_squared() < 0.01:
						continue
					var relative := Vector2(endpoint.x - other_start.x, endpoint.z - other_start.z)
					var t := clampf(relative.dot(segment) / segment.length_squared(), 0.0, 1.0)
					var closest_2d := Vector2(other_start.x, other_start.z) + segment * t
					if Vector2(endpoint.x, endpoint.z).distance_to(closest_2d) > 1.6:
						continue
					var center := Vector3(closest_2d.x, _terrain_height(closest_2d.x, closest_2d.y), closest_2d.y)
					var junction_index := -1
					for existing_index in range(junction_data.size()):
						var existing_center: Vector3 = junction_data[existing_index].center
						if Vector2(existing_center.x - center.x, existing_center.z - center.z).length() < 3.0:
							junction_index = existing_index
							break
					if junction_index < 0:
						junction_data.append({"center":center,"arms":[],"radius":maxf(float(road.width), float(other.width)) * 0.5 + 2.0,"color":road.get("color", Color(0.18, 0.20, 0.22))})
						junction_index = junction_data.size() - 1
					var arms: Array[Dictionary] = []
					for arm_value in junction_data[junction_index].arms:
						arms.append(arm_value)
					var opposite_endpoint: Vector3 = road_path[road_path.size() - 1] if endpoint_index == 0 else road_path[0]
					_add_unique_junction_arm(arms, Vector2(opposite_endpoint.x - center.x, opposite_endpoint.z - center.z), float(road.width))
					if t > 0.04:
						_add_unique_junction_arm(arms, Vector2(other_start.x - center.x, other_start.z - center.z), float(other.width))
					if t < 0.96:
						_add_unique_junction_arm(arms, Vector2(other_end.x - center.x, other_end.z - center.z), float(other.width))
					junction_data[junction_index].arms = arms
					junction_data[junction_index].radius = maxf(float(junction_data[junction_index].radius), maxf(float(road.width), float(other.width)) * 0.5 + 2.0)
	for junction_index in range(junction_data.size()):
		var data: Dictionary = junction_data[junction_index]
		var center: Vector3 = data.center
		var radius: float = float(data.radius)
		var patch := MeshInstance3D.new()
		patch.name = "RoundedJunction_%d" % (junction_index + 1)
		patch.mesh = _make_junction_disc(center, radius)
		var material := StandardMaterial3D.new()
		material.albedo_color = data.color
		material.roughness = 0.90
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		patch.material_override = material
		root_node.add_child(patch)
		_add_junction_markings(root_node, center, data.arms, radius, junction_index)

func _add_unique_junction_arm(arms: Array[Dictionary], direction: Vector2, width: float) -> void:
	if direction.length_squared() < 0.01:
		return
	var normalized_direction := direction.normalized()
	for index in range(arms.size()):
		var existing: Vector2 = arms[index].direction
		if existing.dot(normalized_direction) > 0.96:
			arms[index].width = maxf(float(arms[index].width), width)
			return
	arms.append({"direction":normalized_direction,"width":width})

func _add_junction_markings(parent: Node3D, center: Vector3, arms: Array[Dictionary], radius: float, junction_index: int) -> void:
	if arms.size() < 2:
		return
	var markings := Node3D.new()
	markings.name = "JunctionMarkings_%d" % (junction_index + 1)
	parent.add_child(markings)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.88, 0.88, 0.82)
	paint.roughness = 1.0
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for arm_index in range(arms.size()):
		var arm: Dictionary = arms[arm_index]
		var direction: Vector2 = arm.direction
		var road_width: float = maxf(3.5, float(arm.width) - 0.8)
		var angle := atan2(direction.y, direction.x) + PI * 0.5
		var crosswalk_center_distance := radius + 2.2
		for stripe_index in range(7):
			var offset := (float(stripe_index) - 3.0) * 0.82
			var stripe := MeshInstance3D.new()
			stripe.name = "Crosswalk_%d_%d" % [arm_index, stripe_index]
			var stripe_mesh := BoxMesh.new()
			stripe_mesh.size = Vector3(road_width, 0.12, 0.48)
			stripe.mesh = stripe_mesh
			stripe.material_override = paint
			stripe.rotation.y = angle
			var stripe_distance := crosswalk_center_distance + offset
			var stripe_x := center.x + direction.x * stripe_distance
			var stripe_z := center.z + direction.y * stripe_distance
			stripe.position = Vector3(stripe_x, _terrain_height(stripe_x, stripe_z) + 1.30, stripe_z)
			markings.add_child(stripe)
		var stop_line := MeshInstance3D.new()
		stop_line.name = "StopLine_%d" % arm_index
		var stop_mesh := BoxMesh.new()
		stop_mesh.size = Vector3(road_width, 0.13, 0.34)
		stop_line.mesh = stop_mesh
		stop_line.material_override = paint
		stop_line.rotation.y = angle
		var stop_distance := radius + 0.85
		var stop_x := center.x + direction.x * stop_distance
		var stop_z := center.z + direction.y * stop_distance
		stop_line.position = Vector3(stop_x, _terrain_height(stop_x, stop_z) + 1.31, stop_z)
		markings.add_child(stop_line)
func _make_junction_disc(center: Vector3, radius: float) -> ArrayMesh:
	var segments := 32
	var vertices := PackedVector3Array([Vector3(center.x, _terrain_height(center.x, center.z) + 1.13, center.z)])
	var normals := PackedVector3Array([Vector3.UP])
	var indices := PackedInt32Array()
	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		var x := center.x + cos(angle) * radius
		var z := center.z + sin(angle) * radius
		vertices.append(Vector3(x, _terrain_height(x, z) + 1.13, z))
		normals.append(Vector3.UP)
	for i in range(segments):
		var current := i + 1
		var next := ((i + 1) % segments) + 1
		indices.append_array(PackedInt32Array([0, current, next]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _snap_to_road_network(point: Vector3) -> Vector3:
	var best_point := point
	var best_distance := clampf(camera_distance_goal * 0.075, 12.0, 22.0)
	for road in roads:
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var p := Vector2(point.x - a.x, point.z - a.z)
			var t := clampf(p.dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
			var closest_2d := Vector2(a.x, a.z) + segment * t
			var candidate_points: Array[Vector2] = [closest_2d, Vector2(a.x, a.z), Vector2(b.x, b.z)]
			for candidate in candidate_points:
				var distance := Vector2(point.x, point.z).distance_to(candidate)
				if distance < best_distance:
					best_distance = distance
					best_point = Vector3(candidate.x, _terrain_height(candidate.x, candidate.y), candidate.y)
	return best_point
func _demolish_at(point: Vector3) -> void:
	var nearest_service_index := -1
	var nearest_service_distance := 15.0
	for service_index_value in range(service_buildings.size()):
		var service: Dictionary = service_buildings[service_index_value]
		var center: Vector3 = service.center
		var distance := Vector2(point.x - center.x, point.z - center.z).length()
		if distance < nearest_service_distance:
			nearest_service_distance = distance
			nearest_service_index = service_index_value
	if nearest_service_index >= 0:
		var service: Dictionary = service_buildings[nearest_service_index]
		var service_node := service.get("node") as Node3D
		var service_link := service.get("road_link_node") as MeshInstance3D
		if service_node != null and is_instance_valid(service_node):
			service_node.queue_free()
		if service_link != null and is_instance_valid(service_link):
			service_link.queue_free()
		cash += int(int(service.cost) * 0.35)
		service_buildings.remove_at(nearest_service_index)
		_set_status("%s демонтирован. Возвращено 35%% стоимости." % service.name)
		_update_hud()
		return
	var nearest_index := -1
	var nearest_distance := 12.0
	var nearest_is_road := false
	for i in range(roads.size()):
		var road: Dictionary = roads[i]
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var p := Vector2(point.x - a.x, point.z - a.z)
			var t := clampf(p.dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
			var closest := Vector2(a.x, a.z) + segment * t
			var distance := Vector2(point.x, point.z).distance_to(closest)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_index = i
				nearest_is_road = true
	for i in range(zones.size()):
		var zone: Dictionary = zones[i]
		var a: Vector3 = zone.start
		var b: Vector3 = zone.end
		var inside_zone := false
		if zone.get("shape", "") == "oriented" or zone.get("shape", "") == "parcel":
			var origin: Vector3 = zone.origin
			var direction: Vector2 = zone.direction
			var normal: Vector2 = zone.normal
			var relative := Vector2(point.x - origin.x, point.z - origin.z)
			var along := relative.dot(direction)
			var across := relative.dot(normal)
			inside_zone = along >= 0.0 and along <= float(zone.length) and across >= 0.0 and across <= float(zone.depth)
		else:
			inside_zone = point.x >= minf(a.x, b.x) and point.x <= maxf(a.x, b.x) and point.z >= minf(a.z, b.z) and point.z <= maxf(a.z, b.z)
		if inside_zone:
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
		_refresh_service_road_connections()
		_refresh_road_junctions()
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

func _refresh_traffic_agents() -> void:
	if not is_instance_valid(traffic_root):
		return
	for child in traffic_root.get_children():
		traffic_root.remove_child(child)
		child.free()
	traffic_vehicles.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 734219 + selected_map_index * 173
	var total := 0
	var car_colors: Array[Color] = [
		Color(0.72, 0.18, 0.14), Color(0.12, 0.35, 0.58), Color(0.78, 0.72, 0.58),
		Color(0.18, 0.20, 0.22), Color(0.72, 0.74, 0.72), Color(0.22, 0.43, 0.31),
		Color(0.68, 0.40, 0.17), Color(0.82, 0.82, 0.78)
	]
	for road_index_value in range(roads.size()):
		if total >= 22:
			break
		var road: Dictionary = roads[road_index_value]
		var path: Array[Vector3] = []
		for point_value in road.get("path", [road.start, road.end]):
			path.append(point_value)
		if path.size() < 2:
			continue
		var road_length := _road_path_length(path)
		if road_length < 28.0:
			continue
		var vehicle_count := clampi(int(road_length / 92.0), 1, 4)
		var road_type_index := clampi(int(road.get("type", 0)), 0, ROAD_TYPES.size() - 1)
		var speed_limit := float(ROAD_TYPES[road_type_index].speed)
		for vehicle_index in range(vehicle_count):
			if total >= 22:
				break
			var direction: float = 1.0 if vehicle_index % 2 == 0 else -1.0
			var lane_offset: float = -0.72 if vehicle_index % 2 == 0 else 0.72
			var car := _make_vehicle_model(car_colors[rng.randi_range(0, car_colors.size() - 1)])
			car.name = "Car_%02d" % total
			traffic_root.add_child(car)
			traffic_vehicles.append({
				"path":path,
				"length":road_length,
				"distance":road_length * (float(vehicle_index) + 0.45) / float(vehicle_count),
				"direction":direction,
				"lane_offset":lane_offset,
				"speed":maxf(2.8, speed_limit * 0.17) * rng.randf_range(0.78, 1.08),
				"node":car
			})
			total += 1
	_update_hud()

func _make_vehicle_model(paint_color: Color) -> Node3D:
	var vehicle := Node3D.new()
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = paint_color
	body_material.metallic = 0.24
	body_material.roughness = 0.34
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.075, 0.15, 0.20)
	glass_material.metallic = 0.28
	glass_material.roughness = 0.19
	var rubber_material := StandardMaterial3D.new()
	rubber_material.albedo_color = Color(0.025, 0.03, 0.035)
	rubber_material.roughness = 0.98
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(0.95, 0.86, 0.62)
	light_material.emission_enabled = true
	light_material.emission = Color(0.9, 0.72, 0.42)
	light_material.emission_energy_multiplier = 0.6
	var tail_material := StandardMaterial3D.new()
	tail_material.albedo_color = Color(0.68, 0.035, 0.025)
	tail_material.emission_enabled = true
	tail_material.emission = Color(0.42, 0.015, 0.008)
	tail_material.emission_energy_multiplier = 0.45
	var body := MeshInstance3D.new()
	body.name = "Body"
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.72, 0.64, 3.45)
	body.mesh = body_mesh
	body.position.y = 0.67
	body.material_override = body_material
	vehicle.add_child(body)
	var cabin := MeshInstance3D.new()
	cabin.name = "Cabin"
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.42, 0.60, 1.78)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.24, 0.05)
	cabin.material_override = glass_material
	vehicle.add_child(cabin)
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(1.34, 0.08, 1.25)
	roof.mesh = roof_mesh
	roof.position = Vector3(0.0, 1.57, 0.05)
	roof.material_override = body_material
	vehicle.add_child(roof)
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.32
	wheel_mesh.bottom_radius = 0.32
	wheel_mesh.height = 0.24
	for x_sign in [-1.0, 1.0]:
		for z_sign in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Wheel"
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x_sign * 0.86, 0.36, z_sign * 1.02)
			wheel.material_override = rubber_material
			vehicle.add_child(wheel)
	for x_sign in [-1.0, 1.0]:
		var headlight := MeshInstance3D.new()
		headlight.name = "Headlight"
		var light_mesh := BoxMesh.new()
		light_mesh.size = Vector3(0.32, 0.16, 0.08)
		headlight.mesh = light_mesh
		headlight.position = Vector3(x_sign * 0.57, 0.72, -1.75)
		headlight.material_override = light_material
		vehicle.add_child(headlight)
		var tail_light := MeshInstance3D.new()
		tail_light.name = "TailLight"
		var tail_mesh := BoxMesh.new()
		tail_mesh.size = Vector3(0.30, 0.15, 0.08)
		tail_light.mesh = tail_mesh
		tail_light.position = Vector3(x_sign * 0.57, 0.72, 1.75)
		tail_light.material_override = tail_material
		vehicle.add_child(tail_light)
	return vehicle

func _refresh_pedestrian_agents() -> void:
	if not is_instance_valid(pedestrian_root):
		return
	for child in pedestrian_root.get_children():
		pedestrian_root.remove_child(child)
		child.free()
	walking_pedestrians.clear()
	if roads.is_empty() or zones.is_empty():
		_update_hud()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 482951 + selected_map_index * 101
	var total := 0
	var clothing: Array[Color] = [
		Color(0.20, 0.40, 0.68), Color(0.72, 0.32, 0.18), Color(0.22, 0.48, 0.34),
		Color(0.68, 0.63, 0.48), Color(0.40, 0.28, 0.55), Color(0.80, 0.78, 0.68)
	]
	for zone in zones:
		var zone_data: Dictionary = zone.data
		var kind := str(zone_data.get("kind", ""))
		if kind != "residential" and kind != "commercial" and kind != "office":
			continue
		var buildings: Array = zone.get("buildings", [])
		if buildings.is_empty():
			continue
		var zone_center: Vector3 = zone.get("center", zone.start.lerp(zone.end, 0.5))
		var nearest_road := -1
		var nearest_distance := 1000000.0
		for road_index_value in range(roads.size()):
			var road: Dictionary = roads[road_index_value]
			if float(road.width) > 10.0:
				continue
			var road_path: Array = road.get("path", [road.start, road.end])
			for segment_index in range(road_path.size() - 1):
				var a: Vector3 = road_path[segment_index]
				var b: Vector3 = road_path[segment_index + 1]
				var segment := Vector2(b.x - a.x, b.z - a.z)
				var relative := Vector2(zone_center.x - a.x, zone_center.z - a.z)
				var t := clampf(relative.dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
				var closest := Vector2(a.x, a.z) + segment * t
				var distance := Vector2(zone_center.x, zone_center.z).distance_to(closest)
				if distance < nearest_distance:
					nearest_distance = distance
					nearest_road = road_index_value
		if nearest_road < 0 or nearest_distance > 95.0:
			continue
		var road: Dictionary = roads[nearest_road]
		var road_path: Array[Vector3] = []
		for point_value in road.get("path", [road.start, road.end]):
			road_path.append(point_value)
		var road_length := _road_path_length(road_path)
		if road_length < 12.0:
			continue
		var pedestrian_count := clampi(2 + int(buildings.size() / 6), 2, 7)
		var sidewalk_offset := float(road.width) * 0.5 + 1.95
		for pedestrian_index in range(pedestrian_count):
			if total >= 30:
				break
			var side_sign: float = -1.0 if pedestrian_index % 2 == 0 else 1.0
			var walk_path := _offset_road_path(road_path, sidewalk_offset * side_sign)
			var person := _make_pedestrian_model(clothing[rng.randi_range(0, clothing.size() - 1)])
			person.name = "Pedestrian_%02d" % total
			pedestrian_root.add_child(person)
			walking_pedestrians.append({
				"path":walk_path,
				"length":road_length,
				"distance":fposmod(road_length * rng.randf() + float(pedestrian_index) * 3.5, road_length),
				"direction":1.0 if pedestrian_index % 2 == 0 else -1.0,
				"speed":rng.randf_range(0.78, 1.34),
				"node":person
			})
			total += 1
		if total >= 30:
			break
	_update_hud()

func _make_pedestrian_model(shirt_color: Color) -> Node3D:
	var person := Node3D.new()
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = shirt_color
	shirt.roughness = 0.86
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.54, 0.40)
	skin.roughness = 0.88
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color(0.10, 0.14, 0.19)
	trousers.roughness = 0.92
	var torso := MeshInstance3D.new()
	var torso_mesh := CylinderMesh.new()
	torso_mesh.top_radius = 0.16
	torso_mesh.bottom_radius = 0.23
	torso_mesh.height = 0.78
	torso.mesh = torso_mesh
	torso.position.y = 0.83
	torso.material_override = shirt
	person.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.17
	head_mesh.height = 0.34
	head.mesh = head_mesh
	head.position.y = 1.38
	head.material_override = skin
	person.add_child(head)
	var leg_mesh := BoxMesh.new()
	leg_mesh.size = Vector3(0.14, 0.48, 0.16)
	for leg_index in range(2):
		var leg := MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.position = Vector3(-0.11 if leg_index == 0 else 0.11, 0.28, 0.0)
		leg.material_override = trousers
		person.add_child(leg)
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.12, 0.56, 0.13)
	for arm_index in range(2):
		var arm := MeshInstance3D.new()
		arm.mesh = arm_mesh
		arm.position = Vector3(-0.27 if arm_index == 0 else 0.27, 0.88, 0.0)
		arm.material_override = shirt
		person.add_child(arm)
	return person

func _add_street_lighting(road_root: Node3D, path: Array[Vector3], road_width: float) -> void:
	if road_width > 12.0:
		return
	var total_length := _road_path_length(path)
	var light_pairs := int(floor(total_length / 32.0))
	if light_pairs < 1:
		return
	var lights_root := Node3D.new()
	lights_root.name = "StreetLights"
	lights_root.visible = graphics_quality > 0
	road_root.add_child(lights_root)

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.075
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 5.2
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.95, 0.12, 0.14)
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.72, 0.16, 0.36)
	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.12, 0.16, 0.17)
	pole_material.metallic = 0.48
	pole_material.roughness = 0.52
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color(0.82, 0.76, 0.59)
	head_material.metallic = 0.18
	head_material.roughness = 0.34
	head_material.emission_enabled = true
	head_material.emission = Color(1.0, 0.72, 0.40)
	head_material.emission_energy_multiplier = 0.16

	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = pole_mesh
	poles.instance_count = light_pairs * 2
	var arms := MultiMesh.new()
	arms.transform_format = MultiMesh.TRANSFORM_3D
	arms.mesh = arm_mesh
	arms.instance_count = light_pairs * 2
	var heads := MultiMesh.new()
	heads.transform_format = MultiMesh.TRANSFORM_3D
	heads.mesh = head_mesh
	heads.instance_count = light_pairs * 2
	var instance_index := 0
	for light_index in range(1, light_pairs + 1):
		var sample := _sample_road_path(path, minf(float(light_index) * 32.0, total_length - 5.0))
		var center: Vector3 = sample.position
		var tangent: Vector2 = sample.tangent
		var side_normal := Vector2(-tangent.y, tangent.x)
		for side in [-1.0, 1.0]:
			var road_offset: Vector2 = side_normal * side * (road_width * 0.5 + 2.7)
			var lamp_x: float = center.x + road_offset.x
			var lamp_z: float = center.z + road_offset.y
			var ground_y := _terrain_height(lamp_x, lamp_z)
			var inward: Vector2 = -side_normal * side
			var yaw := atan2(-inward.y, inward.x)
			var basis := Basis(Vector3.UP, yaw)
			poles.set_instance_transform(instance_index, Transform3D(Basis.IDENTITY, Vector3(lamp_x, ground_y + 2.6, lamp_z)))
			arms.set_instance_transform(instance_index, Transform3D(basis, Vector3(lamp_x + inward.x * 0.32, ground_y + 5.0, lamp_z + inward.y * 0.32)))
			heads.set_instance_transform(instance_index, Transform3D(basis, Vector3(lamp_x + inward.x * 0.78, ground_y + 5.0, lamp_z + inward.y * 0.78)))
			instance_index += 1
	var pole_instance := MultiMeshInstance3D.new()
	pole_instance.name = "LampPoles"
	pole_instance.multimesh = poles
	pole_instance.material_override = pole_material
	lights_root.add_child(pole_instance)
	var arm_instance := MultiMeshInstance3D.new()
	arm_instance.name = "LampArms"
	arm_instance.multimesh = arms
	arm_instance.material_override = pole_material
	lights_root.add_child(arm_instance)
	var head_instance := MultiMeshInstance3D.new()
	head_instance.name = "LampHeads"
	head_instance.multimesh = heads
	head_instance.material_override = head_material
	lights_root.add_child(head_instance)

func _sample_road_path(path: Array[Vector3], requested_distance: float) -> Dictionary:
	if path.size() < 2:
		return {"position":Vector3.ZERO,"tangent":Vector2.RIGHT}
	var remaining := clampf(requested_distance, 0.0, _road_path_length(path))
	for segment_index in range(path.size() - 1):
		var a: Vector3 = path[segment_index]
		var b: Vector3 = path[segment_index + 1]
		var delta := Vector2(b.x - a.x, b.z - a.z)
		var segment_length := delta.length()
		if segment_length < 0.001:
			continue
		if remaining <= segment_length or segment_index == path.size() - 2:
			var t := clampf(remaining / segment_length, 0.0, 1.0)
			return {"position":a.lerp(b, t),"tangent":delta / segment_length}
		remaining -= segment_length
	return {"position":path[path.size() - 1],"tangent":Vector2.RIGHT}

func _update_traffic(delta: float) -> void:
	for index in range(traffic_vehicles.size()):
		var vehicle: Dictionary = traffic_vehicles[index]
		var path: Array[Vector3] = []
		for point_value in vehicle.path:
			path.append(point_value)
		var path_length: float = maxf(0.1, float(vehicle.length))
		var direction: float = float(vehicle.direction)
		var distance := float(vehicle.distance) + float(vehicle.speed) * delta * direction
		if distance > path_length:
			distance = path_length - (distance - path_length)
			direction = -1.0
		elif distance < 0.0:
			distance = -distance
			direction = 1.0
		distance = clampf(distance, 0.0, path_length)
		vehicle.distance = distance
		vehicle.direction = direction
		traffic_vehicles[index] = vehicle
		var sample := _sample_road_path(path, distance)
		var point: Vector3 = sample.position
		var tangent: Vector2 = sample.tangent * direction
		var side := Vector2(-tangent.y, tangent.x) * float(vehicle.lane_offset)
		var x := point.x + side.x
		var z := point.z + side.y
		var position := Vector3(x, _terrain_height(x, z) + 1.06, z)
		var car := vehicle.node as Node3D
		if is_instance_valid(car):
			car.position = position
			car.look_at(position + Vector3(tangent.x, 0.0, tangent.y), Vector3.UP)
	for index in range(walking_pedestrians.size()):
		var pedestrian: Dictionary = walking_pedestrians[index]
		var path: Array[Vector3] = []
		for point_value in pedestrian.path:
			path.append(point_value)
		var path_length: float = maxf(0.1, float(pedestrian.length))
		var direction: float = float(pedestrian.direction)
		var distance := float(pedestrian.distance) + float(pedestrian.speed) * delta * direction
		if distance > path_length:
			distance = path_length - (distance - path_length)
			direction = -1.0
		elif distance < 0.0:
			distance = -distance
			direction = 1.0
		distance = clampf(distance, 0.0, path_length)
		pedestrian.distance = distance
		pedestrian.direction = direction
		walking_pedestrians[index] = pedestrian
		var sample := _sample_road_path(path, distance)
		var point: Vector3 = sample.position
		var tangent: Vector2 = sample.tangent * direction
		var position := Vector3(point.x, _terrain_height(point.x, point.z) + 1.0, point.z)
		var person := pedestrian.node as Node3D
		if is_instance_valid(person):
			person.position = position
			person.look_at(position + Vector3(tangent.x, 0.0, tangent.y), Vector3.UP)

func _simulate_city() -> void:
	_refresh_service_road_connections()
	var residents := 0
	var income := 0
	var uncovered_power := 0
	var uncovered_water := 0
	var uncovered_sewage := 0
	var optional_service_score := 0
	for index in range(zones.size()):
		var zone: Dictionary = zones[index]
		if not _zone_has_road_access(zone):
			continue
		var has_power := _zone_is_covered_by_service(zone, "power")
		var has_water := _zone_is_covered_by_service(zone, "water")
		var has_sewage := _zone_is_covered_by_service(zone, "sewage")
		if not has_power:
			uncovered_power += 1
		if not has_water:
			uncovered_water += 1
		if not has_sewage:
			uncovered_sewage += 1
		if not (has_power and has_water and has_sewage):
			zones[index] = zone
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
		for service_kind in ["education", "police", "fire", "health"]:
			if _zone_is_covered_by_service(zone, service_kind):
				optional_service_score += 3
	population = residents
	var service_upkeep := 0
	for service in service_buildings:
		service_upkeep += int(service.upkeep)
	var upkeep := roads.size() * 12 + int(population * 0.1) + 120 + service_upkeep
	var balance := income + int(population * 0.35) - upkeep
	cash += balance
	_refresh_pedestrian_agents()
	var service_bonus := int(round(float(optional_service_score) / float(maxi(1, zones.size()))))
	happiness = clampi(58 + mini(20, zones.size()) + service_bonus - int(roads.size() / 8), 25, 98)
	if uncovered_power + uncovered_water + uncovered_sewage > 0:
		_set_status("Инфраструктура: без электричества %d, воды %d, канализации %d район(ов). Рост приостановлен. Баланс %s%d€ за цикл." % [uncovered_power, uncovered_water, uncovered_sewage, "+" if balance >= 0 else "", abs(balance)])
	else:
		_set_status("Экономика: доходы города %s%d€ за цикл. Содержание служб €%d." % ["+" if balance >= 0 else "", abs(balance), service_upkeep])
	_update_hud()

func _find_nearest_road_connection(point: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var nearest_distance := INF
	for road_index_value in range(roads.size()):
		var road: Dictionary = roads[road_index_value]
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var p := Vector2(point.x - a.x, point.z - a.z)
			var t := clampf(p.dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
			var closest_2d := Vector2(a.x, a.z) + segment * t
			var distance := Vector2(point.x, point.z).distance_to(closest_2d)
			if distance < nearest_distance:
				nearest_distance = distance
				var closest_point := Vector3(closest_2d.x, _terrain_height(closest_2d.x, closest_2d.y), closest_2d.y)
				best = {
					"road_index": road_index_value,
					"point": closest_point,
					"distance": distance,
					"edge_distance": maxf(0.0, distance - float(road.width) * 0.5),
					"road_width": float(road.width)
				}
	return best

func _update_service_placement_preview(point: Vector3) -> void:
	if service_placement_preview == null or service_index < 0 or service_index >= SERVICE_TYPES.size():
		return
	var data: Dictionary = SERVICE_TYPES[service_index]
	var connection := _find_nearest_road_connection(point)
	var valid_connection := not connection.is_empty() and float(connection.edge_distance) <= SERVICE_ROAD_ACCESS_DISTANCE
	service_placement_preview.mesh = _make_ellipse_mesh(point.x, point.z, float(data.radius), float(data.radius), _terrain_height(point.x, point.z) + 1.48)
	var palette: Color = data.color
	var preview_color := Color(0.88, 0.26, 0.22, 0.27) if not valid_connection else Color(palette.r, palette.g, palette.b, 0.24)
	service_placement_material.albedo_color = preview_color
	service_placement_preview.visible = true
	if not valid_connection:
		_set_status("Красная зона: подведите объект ближе к дороге для подключения.")

func _refresh_service_road_connections() -> void:
	for service_index_value in range(service_buildings.size()):
		var service: Dictionary = service_buildings[service_index_value]
		var center: Vector3 = service.center
		var connection := _find_nearest_road_connection(center)
		var connected := not connection.is_empty() and float(connection.edge_distance) <= SERVICE_ROAD_ACCESS_DISTANCE
		service["connected"] = connected
		var service_node := service.get("node") as Node3D
		var link_node := service.get("road_link_node") as MeshInstance3D
		if link_node == null or not is_instance_valid(link_node):
			link_node = MeshInstance3D.new()
			link_node.name = "ServiceRoadLink_%d" % service_index_value
			link_node.material_override = service_access_material
			world_root.add_child(link_node)
			service["road_link_node"] = link_node
		link_node.visible = connected
		if connected:
			var road_point: Vector3 = connection.point
			var toward_road := Vector2(road_point.x - center.x, road_point.z - center.z).normalized()
			var entrance := Vector3(center.x + toward_road.x * 8.5, center.y, center.z + toward_road.y * 8.5)
			var access_path: Array[Vector3] = [entrance, road_point]
			link_node.mesh = _make_road_path_mesh(access_path, 4.0, 1.08)
			service["road_index"] = int(connection.road_index)
			service["road_point"] = road_point
			if service_node != null and is_instance_valid(service_node):
				service_node.rotation.y = atan2(toward_road.x, toward_road.y)
		var indicator := service_node.get_node_or_null("RoadConnectionIndicator") as MeshInstance3D if service_node != null and is_instance_valid(service_node) else null
		if indicator != null:
			var indicator_material := indicator.material_override as StandardMaterial3D
			if indicator_material != null:
				indicator_material.albedo_color = Color(0.20, 0.86, 0.43) if connected else Color(0.92, 0.22, 0.18)
				indicator_material.emission = indicator_material.albedo_color * 0.45
		service_buildings[service_index_value] = service

func _build_service_building(point: Vector3) -> bool:
	if service_index < 0 or service_index >= SERVICE_TYPES.size():
		return false
	if _is_water_point(point):
		_set_status("Городские службы нельзя размещать на воде.")
		return false
	var connection := _find_nearest_road_connection(point)
	if connection.is_empty() or float(connection.edge_distance) > SERVICE_ROAD_ACCESS_DISTANCE:
		_set_status("Нет подключения к дороге. Подведите объект ближе к проезжей части (не дальше 28 м от края).")
		return false
	var data: Dictionary = SERVICE_TYPES[service_index]
	var cost := int(data.cost)
	if cash < cost:
		_set_status("Недостаточно средств. Для объекта «%s» нужно €%d." % [data.name, cost])
		return false
	var toward_road := Vector2(connection.point.x - point.x, connection.point.z - point.z).normalized()
	var node := _create_service_building(point, data)
	node.rotation.y = atan2(toward_road.x, toward_road.y)
	world_root.add_child(node)
	var link_node := MeshInstance3D.new()
	link_node.name = "ServiceRoadLink_%d" % (service_buildings.size() + 1)
	link_node.material_override = service_access_material
	world_root.add_child(link_node)
	var indicator := MeshInstance3D.new()
	indicator.name = "RoadConnectionIndicator"
	var beacon := SphereMesh.new()
	beacon.radius = 0.65
	beacon.height = 1.3
	beacon.radial_segments = 12
	beacon.rings = 6
	indicator.mesh = beacon
	indicator.position = Vector3(8.0, 7.0, 0.0)
	var indicator_material := StandardMaterial3D.new()
	indicator_material.albedo_color = Color(0.20, 0.86, 0.43)
	indicator_material.emission_enabled = true
	indicator_material.emission = Color(0.09, 0.39, 0.19)
	indicator_material.roughness = 0.35
	indicator.material_override = indicator_material
	node.add_child(indicator)
	service_buildings.append({
		"name": data.name,
		"kind": data.kind,
		"center": point,
		"radius": float(data.radius),
		"cost": cost,
		"upkeep": int(data.upkeep),
		"node": node,
		"road_link_node": link_node,
		"connected": true,
		"road_index": int(connection.road_index),
		"road_point": connection.point
	})
	cash -= cost
	_refresh_service_road_connections()
	_set_status("%s построен. Подключение к дороге: РАБОТАЕТ. Зона действия — %.0f м; содержание — €%d за цикл." % [data.name, data.radius, data.upkeep])
	_update_hud()
	return true

func _create_service_building(point: Vector3, data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Service_%s_%d" % [str(data.kind), service_buildings.size() + 1]
	root.position = Vector3(point.x, point.y + 0.55, point.z)
	var palette: Color = data.color
	_add_service_box(root, "Foundation", Vector3(17.0, 0.55, 14.0), Vector3(0.0, 0.0, 0.0), Color(0.31, 0.33, 0.31))
	var coverage := MeshInstance3D.new()
	coverage.name = "ServiceCoverage"
	coverage.mesh = _make_ellipse_mesh(0.0, 0.0, float(data.radius), float(data.radius), 0.18)
	var coverage_material := StandardMaterial3D.new()
	coverage_material.albedo_color = Color(palette.r, palette.g, palette.b, 0.13)
	coverage_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	coverage_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coverage_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	coverage.material_override = coverage_material
	coverage.visible = mode == Mode.SERVICE and service_coverage_mode
	root.add_child(coverage)
	var roof_color := Color(0.18, 0.23, 0.26)
	match str(data.kind):
		"power":
			_add_service_box(root, "TurbineHall", Vector3(11.0, 6.0, 8.0), Vector3(0.0, 3.2, 0.0), Color(0.55, 0.60, 0.59))
			_add_service_box(root, "ControlWing", Vector3(5.0, 3.4, 6.0), Vector3(-5.0, 1.9, 1.0), Color(0.72, 0.74, 0.70))
			_add_service_cylinder(root, "StackNorth", 0.48, 0.62, 8.0, Vector3(-3.3, 6.8, -2.0), Color(0.58, 0.57, 0.52))
			_add_service_cylinder(root, "StackSouth", 0.48, 0.62, 8.0, Vector3(3.2, 6.8, -2.0), Color(0.58, 0.57, 0.52))
			_add_service_box(root, "CoolingRoof", Vector3(9.0, 0.35, 6.0), Vector3(0.0, 6.35, 0.0), roof_color)
		"water":
			for x in [-3.6, 3.6]:
				for z in [-3.4, 3.4]:
					_add_service_box(root, "TowerLeg", Vector3(0.42, 6.0, 0.42), Vector3(x, 3.2, z), Color(0.36, 0.43, 0.46))
			_add_service_cylinder(root, "WaterTank", 4.1, 4.4, 3.0, Vector3(0.0, 7.6, 0.0), Color(0.36, 0.62, 0.75))
			_add_service_cylinder(root, "TankCap", 3.9, 4.0, 0.45, Vector3(0.0, 9.25, 0.0), Color(0.22, 0.42, 0.54))
			_add_service_box(root, "PumpHouse", Vector3(5.0, 2.8, 4.0), Vector3(0.0, 1.65, 5.0), Color(0.75, 0.77, 0.72))
		"sewage":
			_add_service_cylinder(root, "SettlingBasin", 5.3, 5.6, 1.1, Vector3(-2.0, 1.0, 0.0), Color(0.48, 0.56, 0.51))
			_add_service_cylinder(root, "FilterTank", 3.4, 3.6, 1.0, Vector3(4.0, 0.95, 1.2), Color(0.62, 0.66, 0.61))
			_add_service_box(root, "ProcessBuilding", Vector3(5.5, 3.0, 5.0), Vector3(1.0, 1.8, -4.4), Color(0.72, 0.73, 0.68))
			_add_service_cylinder(root, "Vent", 0.25, 0.32, 4.0, Vector3(2.6, 3.3, -4.5), Color(0.40, 0.44, 0.42))
		"education":
			_add_service_box(root, "SchoolBlock", Vector3(12.0, 5.2, 8.0), Vector3(0.0, 2.8, 0.0), Color(0.82, 0.75, 0.58))
			_add_service_box(root, "SchoolWing", Vector3(5.0, 3.8, 6.0), Vector3(-4.2, 2.1, 5.0), Color(0.70, 0.70, 0.61))
			_add_service_box(root, "SchoolRoof", Vector3(13.0, 0.28, 8.8), Vector3(0.0, 5.5, 0.0), palette)
			_add_service_box(root, "SchoolSign", Vector3(1.8, 1.0, 0.16), Vector3(0.0, 4.0, 4.12), Color(0.93, 0.83, 0.49))
		"police":
			_add_service_box(root, "PoliceBlock", Vector3(10.0, 4.2, 8.0), Vector3(0.0, 2.3, 0.0), Color(0.72, 0.77, 0.82))
			_add_service_box(root, "PoliceRoof", Vector3(10.7, 0.35, 8.7), Vector3(0.0, 4.55, 0.0), palette)
			_add_service_box(root, "PoliceStripe", Vector3(10.1, 0.65, 0.16), Vector3(0.0, 2.1, 4.05), Color(0.18, 0.36, 0.66))
			_add_service_box(root, "PoliceGarage", Vector3(4.2, 2.8, 0.18), Vector3(2.2, 1.65, 4.12), Color(0.34, 0.46, 0.58))
		"fire":
			_add_service_box(root, "FireStation", Vector3(12.0, 4.6, 8.5), Vector3(0.0, 2.5, 0.0), Color(0.75, 0.72, 0.66))
			_add_service_box(root, "FireRoof", Vector3(12.6, 0.38, 9.0), Vector3(0.0, 4.95, 0.0), palette)
			_add_service_box(root, "FireDoorLeft", Vector3(3.0, 3.0, 0.18), Vector3(-3.0, 1.9, 4.34), Color(0.72, 0.25, 0.20))
			_add_service_box(root, "FireDoorRight", Vector3(3.0, 3.0, 0.18), Vector3(3.0, 1.9, 4.34), Color(0.72, 0.25, 0.20))
			_add_service_cylinder(root, "TrainingTower", 1.0, 1.2, 8.0, Vector3(5.8, 4.5, -4.0), Color(0.73, 0.31, 0.25))
		"health":
			_add_service_box(root, "ClinicBlock", Vector3(11.0, 4.8, 8.0), Vector3(0.0, 2.6, 0.0), Color(0.84, 0.86, 0.82))
			_add_service_box(root, "ClinicRoof", Vector3(11.6, 0.4, 8.6), Vector3(0.0, 5.05, 0.0), palette)
			_add_service_box(root, "CrossVertical", Vector3(0.55, 2.0, 0.28), Vector3(0.0, 4.7, 4.12), Color(0.79, 0.16, 0.15))
			_add_service_box(root, "CrossHorizontal", Vector3(2.0, 0.55, 0.28), Vector3(0.0, 4.7, 4.12), Color(0.79, 0.16, 0.15))
	return root

func _add_service_box(parent: Node3D, node_name: String, size: Vector3, offset: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.position = offset
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.84
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_service_cylinder(parent: Node3D, node_name: String, top_radius: float, bottom_radius: float, height: float, offset: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	cylinder.radial_segments = 20
	instance.mesh = cylinder
	instance.position = offset
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _zone_is_covered_by_service(zone: Dictionary, service_kind: String) -> bool:
	var center: Vector3 = zone.get("center", (zone.start + zone.end) * 0.5)
	for service in service_buildings:
		if str(service.kind) != service_kind or not bool(service.get("connected", false)):
			continue
		var service_center: Vector3 = service.center
		var distance := Vector2(center.x - service_center.x, center.z - service_center.z).length()
		if distance <= float(service.radius):
			return true
	return false

func _zone_has_essential_utilities(zone: Dictionary) -> bool:
	return _zone_is_covered_by_service(zone, "power") and _zone_is_covered_by_service(zone, "water") and _zone_is_covered_by_service(zone, "sewage")

func _utility_coverage_percent(service_kind: String) -> int:
	if zones.is_empty():
		return 0
	var covered := 0
	for zone in zones:
		if _zone_is_covered_by_service(zone, service_kind):
			covered += 1
	return int(round(100.0 * float(covered) / float(zones.size())))


func _spawn_zone_buildings(zone: Dictionary, growth: int) -> void:
	var a: Vector3 = zone.start
	var b: Vector3 = zone.end
	var origin_2d := Vector2(minf(a.x, b.x), minf(a.z, b.z))
	var axis := Vector2.RIGHT
	var cross_axis := Vector2.DOWN
	var size_along := absf(b.x - a.x)
	var size_across := absf(b.z - a.z)
	if zone.get("shape", "") == "oriented" or zone.get("shape", "") == "parcel":
		var origin: Vector3 = zone.origin
		origin_2d = Vector2(origin.x, origin.z)
		axis = zone.direction
		cross_axis = zone.normal
		size_along = absf(float(zone.length))
		size_across = absf(float(zone.depth))
	var data: Dictionary = zone.data
	var spacing := maxf(8.5, 11.5 / float(maxi(1, int(data.density))))
	var positions: Array[Vector3] = []
	var x := 3.2
	while x < size_along - 2.5:
		var z := 3.2
		while z < size_across - 2.5:
			var point_2d := origin_2d + axis * x + cross_axis * z
			var point := Vector3(point_2d.x, _terrain_height(point_2d.x, point_2d.y), point_2d.y)
			if _point_near_road(point, 30.0) and positions.size() < 28:
				positions.append(point)
			z += spacing
		x += spacing
	if positions.is_empty():
		return
	var buildings: Array = zone.buildings
	if growth == 1:
		for point in positions:
			var building := _create_building(point, data, growth, cross_axis)
			buildings.append(building)
	else:
		for building in buildings:
			if is_instance_valid(building):
				_building_set_height(building, 1.0 + float(growth) * 1.2)
	zone.buildings = buildings
func _create_building(point: Vector3, data: Dictionary, growth: int, orientation: Vector2 = Vector2.RIGHT) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(int(absf(point.x * 971.37 + point.z * 1931.73)) + int(str(data.kind).hash()))
	var kind := str(data.kind)
	var density := int(data.density)
	var floors := 2
	var width := 6.4 + rng.randf_range(-0.7, 1.1)
	var depth := 6.2 + rng.randf_range(-0.6, 1.0)
	var floor_height := 2.35
	var gable_roof := false
	var roof_height := 0.9
	var palette: Array[Color] = []
	match kind:
		"residential":
			if density == 1:
				floors = rng.randi_range(1, 2)
				width = rng.randf_range(5.4, 7.6)
				depth = rng.randf_range(5.2, 7.1)
				floor_height = 2.55
				gable_roof = true
				roof_height = rng.randf_range(1.7, 2.4)
				palette = [Color(0.78, 0.69, 0.56), Color(0.72, 0.75, 0.69), Color(0.83, 0.78, 0.66), Color(0.68, 0.70, 0.76)]
			elif density == 2:
				floors = rng.randi_range(3, 5)
				width = rng.randf_range(6.5, 8.5)
				depth = rng.randf_range(6.0, 8.0)
				palette = [Color(0.77, 0.73, 0.65), Color(0.68, 0.74, 0.72), Color(0.78, 0.69, 0.61)]
			else:
				floors = rng.randi_range(6, 10)
				width = rng.randf_range(7.5, 9.5)
				depth = rng.randf_range(6.5, 8.8)
				palette = [Color(0.68, 0.72, 0.76), Color(0.77, 0.75, 0.69), Color(0.62, 0.70, 0.72)]
		"commercial":
			floors = rng.randi_range(3, 5)
			width = rng.randf_range(8.0, 11.0)
			depth = rng.randf_range(6.8, 8.5)
			palette = [Color(0.76, 0.73, 0.65), Color(0.68, 0.72, 0.75), Color(0.78, 0.69, 0.57)]
		"office":
			floors = rng.randi_range(8, 13)
			width = rng.randf_range(7.6, 9.8)
			depth = rng.randf_range(7.2, 9.0)
			palette = [Color(0.46, 0.57, 0.65), Color(0.55, 0.63, 0.69), Color(0.65, 0.68, 0.70)]
		"industrial":
			floors = rng.randi_range(1, 2)
			width = rng.randf_range(9.0, 12.5)
			depth = rng.randf_range(8.0, 10.5)
			floor_height = 3.1
			gable_roof = true
			roof_height = rng.randf_range(1.5, 2.1)
			palette = [Color(0.67, 0.67, 0.63), Color(0.75, 0.70, 0.61), Color(0.59, 0.64, 0.66)]
		"farm":
			floors = 1
			width = rng.randf_range(8.0, 10.5)
			depth = rng.randf_range(7.0, 9.0)
			floor_height = 2.8
			gable_roof = true
			roof_height = rng.randf_range(2.0, 2.8)
			palette = [Color(0.64, 0.47, 0.32), Color(0.70, 0.59, 0.42), Color(0.57, 0.48, 0.38)]
	var body_height := float(floors) * floor_height
	var facade_color: Color = palette[rng.randi_range(0, palette.size() - 1)]
	facade_color = facade_color.lerp(data.color, 0.12)
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = facade_color
	body_material.roughness = 0.88
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.20, 0.23, 0.25) if not gable_roof else [Color(0.27, 0.23, 0.22), Color(0.34, 0.25, 0.21), Color(0.25, 0.29, 0.31)][rng.randi_range(0, 2)]
	roof_material.roughness = 0.94
	roof_material.albedo_texture = roof_texture
	roof_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.16, 0.27, 0.34)
	glass_material.metallic = 0.28
	glass_material.roughness = 0.16
	glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = facade_color.darkened(0.23)
	trim_material.roughness = 0.82
	var accent_material := StandardMaterial3D.new()
	accent_material.albedo_color = Color(0.72, 0.48, 0.25) if kind == "commercial" else facade_color.lightened(0.22)
	accent_material.roughness = 0.78

	var root := Node3D.new()
	root.name = "Building_%s" % kind
	root.position = Vector3(point.x, _terrain_height(point.x, point.z), point.z)
	root.rotation.y = atan2(orientation.x, orientation.y) + rng.randf_range(-0.045, 0.045)
	var architecture := Node3D.new()
	architecture.name = "Architecture"
	root.add_child(architecture)
	var body := MeshInstance3D.new()
	body.name = "Facade"
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(width, body_height, depth)
	body.mesh = body_mesh
	body.position.y = body_height * 0.5
	body_material.albedo_texture = facade_texture
	body_material.roughness = 0.80
	body_material.metallic = 0.035 if kind != "office" else 0.12
	body.material_override = body_material
	architecture.add_child(body)

	var windows: Array[Dictionary] = []
	var details: Array[Dictionary] = []
	var columns := clampi(int(floor(width / 2.15)), 2, 5)
	var window_width := minf(1.0, width / float(columns) * 0.46)
	for floor_index in range(floors):
		var window_y := 0.72 + float(floor_index) * floor_height + floor_height * 0.38
		for column_index in range(columns):
			var x_pos := (float(column_index) - float(columns - 1) * 0.5) * (width / float(columns))
			windows.append({"center":Vector3(x_pos, window_y, -depth * 0.5 - 0.075),"size":Vector3(window_width, 1.05, 0.14)})
			windows.append({"center":Vector3(x_pos, window_y, depth * 0.5 + 0.075),"size":Vector3(window_width, 1.05, 0.14)})
			for face_sign in [-1.0, 1.0]:
				var face_z: float = face_sign * (depth * 0.5 + 0.13)
				details.append({"center":Vector3(x_pos - window_width * 0.56, window_y, face_z),"size":Vector3(0.075, 1.18, 0.12)})
				details.append({"center":Vector3(x_pos + window_width * 0.56, window_y, face_z),"size":Vector3(0.075, 1.18, 0.12)})
				details.append({"center":Vector3(x_pos, window_y - 0.59, face_z),"size":Vector3(window_width + 0.15, 0.075, 0.12)})
				details.append({"center":Vector3(x_pos, window_y + 0.59, face_z),"size":Vector3(window_width + 0.15, 0.075, 0.12)})
		for side_index in range(2):
			var side_x: float = -width * 0.5 - 0.075 if side_index == 0 else width * 0.5 + 0.075
			var side_columns := maxi(2, int(floor(depth / 2.6)))
			for side_column in range(side_columns):
				var z_pos := (float(side_column) - float(side_columns - 1) * 0.5) * (depth / float(side_columns))
				windows.append({"center":Vector3(side_x, window_y, z_pos),"size":Vector3(0.14, 1.05, window_width)})
		if floor_index > 0 and kind == "residential" and density >= 2:
			var balcony_z := -depth * 0.5 - 0.36
			for column_index in range(columns):
				var x_pos := (float(column_index) - float(columns - 1) * 0.5) * (width / float(columns))
				details.append({"center":Vector3(x_pos, float(floor_index) * floor_height + 0.18, balcony_z),"size":Vector3(window_width * 1.35, 0.12, 0.48)})
				details.append({"center":Vector3(x_pos, float(floor_index) * floor_height + 0.68, balcony_z - 0.22),"size":Vector3(window_width * 1.35, 0.07, 0.07)})
		if floor_index < floors - 1:
			details.append({"center":Vector3(0.0, float(floor_index + 1) * floor_height, 0.0),"size":Vector3(width + 0.12, 0.12, depth + 0.12)})
	if kind == "commercial":
		windows.append({"center":Vector3(0.0, 1.25, -depth * 0.5 - 0.10),"size":Vector3(width * 0.68, 1.95, 0.16)})
		details.append({"center":Vector3(0.0, 2.45, -depth * 0.5 - 0.26),"size":Vector3(width * 0.82, 0.22, 0.72)})
		details.append({"center":Vector3(0.0, body_height - 0.45, -depth * 0.5 - 0.12),"size":Vector3(width * 0.72, 0.48, 0.18)})
		var sign_label := Label3D.new()
		sign_label.name = "ShopSign"
		sign_label.text = ["MARKET", "LOCAL", "CITY", "CAFE"][rng.randi_range(0, 3)]
		sign_label.font_size = 24
		sign_label.pixel_size = 0.006
		sign_label.position = Vector3(0.0, body_height - 0.52, -depth * 0.5 - 0.24)
		sign_label.modulate = Color(0.94, 0.88, 0.72)
		architecture.add_child(sign_label)
	elif kind == "industrial" or kind == "farm":
		var door_width := width * 0.42
		var door_height := minf(2.6, body_height * 0.72)
		details.append({"center":Vector3(0.0, door_height * 0.5, -depth * 0.5 - 0.095),"size":Vector3(door_width, door_height, 0.16)})
		details.append({"center":Vector3(0.0, door_height + 0.20, -depth * 0.5 - 0.12),"size":Vector3(door_width + 0.35, 0.16, 0.20)})
	else:
		details.append({"center":Vector3(0.0, 1.02, -depth * 0.5 - 0.14),"size":Vector3(0.95, 1.98, 0.18)})
		details.append({"center":Vector3(0.0, 2.08, -depth * 0.5 - 0.28),"size":Vector3(1.65, 0.14, 0.62)})
	if gable_roof:
		var roof := MeshInstance3D.new()
		roof.name = "PitchedRoof"
		roof.mesh = _make_gable_roof_mesh(width + 0.45, depth + 0.45, roof_height)
		roof.position.y = body_height
		roof.material_override = roof_material
		architecture.add_child(roof)
	else:
		var roof := MeshInstance3D.new()
		roof.name = "RoofCap"
		var roof_box := BoxMesh.new()
		roof_box.size = Vector3(width + 0.42, 0.38, depth + 0.42)
		roof.mesh = roof_box
		roof.position.y = body_height + 0.12
		roof.material_override = roof_material
		architecture.add_child(roof)
		details.append({"center":Vector3(0.0, body_height + 0.55, 0.0),"size":Vector3(width * 0.28, 0.72, depth * 0.26)})
		details.append({"center":Vector3(width * 0.25, body_height + 0.48, depth * 0.2),"size":Vector3(0.65, 0.42, 0.65)})
		for rooftop_unit in range(3):
			var unit_x := rng.randf_range(-width * 0.32, width * 0.32)
			var unit_z := rng.randf_range(-depth * 0.30, depth * 0.30)
			details.append({"center":Vector3(unit_x, body_height + 0.62, unit_z),"size":Vector3(rng.randf_range(0.55, 0.95), 0.48, rng.randf_range(0.55, 0.95))})
	# Architectural rhythm: vertical pilasters, window sills and a raised street plinth.
	if kind != "industrial" and kind != "farm":
		for column_index in range(columns + 1):
			var pilaster_x := (float(column_index) - float(columns) * 0.5) * (width / float(columns))
			details.append({"center":Vector3(pilaster_x, body_height * 0.5, -depth * 0.5 - 0.105),"size":Vector3(0.105, body_height, 0.12)})
			if column_index < columns:
				var sill_x := (float(column_index) - float(columns - 1) * 0.5) * (width / float(columns))
				for floor_index in range(floors):
					var sill_y := 0.72 + float(floor_index) * floor_height + floor_height * 0.38 - 0.59
					details.append({"center":Vector3(sill_x, sill_y, -depth * 0.5 - 0.14),"size":Vector3(window_width * 1.22, 0.10, 0.22)})
		details.append({"center":Vector3(0.0, 0.20, -depth * 0.5 - 0.12),"size":Vector3(width + 0.18, 0.34, 0.20)})
	if kind == "office":
		# Slim vertical glass fins distinguish office towers from apartment blocks.
		for column_index in range(columns + 1):
			var fin_x := (float(column_index) - float(columns) * 0.5) * (width / float(columns))
			details.append({"center":Vector3(fin_x, body_height * 0.5, -depth * 0.5 - 0.16),"size":Vector3(0.055, body_height, 0.08)})
	if not gable_roof:
		# Roof parapets and rooftop service boxes give flat-roof blocks a finished silhouette.
		for edge_sign in [-1.0, 1.0]:
			details.append({"center":Vector3(0.0, body_height + 0.36, edge_sign * (depth * 0.5 + 0.08)),"size":Vector3(width + 0.38, 0.32, 0.16)})
			details.append({"center":Vector3(edge_sign * (width * 0.5 + 0.08), body_height + 0.36, 0.0),"size":Vector3(0.16, 0.32, depth + 0.38)})
	if kind == "commercial":
		# A projecting canopy and side piers make the ground-floor shopfront readable.
		details.append({"center":Vector3(0.0, 2.38, -depth * 0.5 - 0.34),"size":Vector3(width * 0.88, 0.13, 0.72)})
		for side in [-1.0, 1.0]:
			details.append({"center":Vector3(side * width * 0.40, 1.35, -depth * 0.5 - 0.20),"size":Vector3(0.20, 2.55, 0.24)})
	if not windows.is_empty():
		var glass := MeshInstance3D.new()
		glass.name = "WindowGrid"
		glass.mesh = _make_box_batch(windows)
		glass.material_override = glass_material
		architecture.add_child(glass)
	if not details.is_empty():
		var trim := MeshInstance3D.new()
		trim.name = "ArchitecturalDetails"
		trim.mesh = _make_box_batch(details)
		trim.material_override = accent_material if kind == "commercial" else trim_material
		architecture.add_child(trim)
	architecture.set_meta("base_visual_height", body_height + roof_height)
	architecture.set_meta("growth", growth)
	world_root.add_child(root)
	return root

func _make_box_batch(boxes: Array[Dictionary]) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var corners := [
		Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5),
		Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, -0.5),
		Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5),
		Vector3(0.5, 0.5, 0.5), Vector3(-0.5, 0.5, 0.5)
	]
	var faces: Array[Dictionary] = [
		{"ids":[0,3,2,1],"normal":Vector3(0.0,0.0,-1.0)},
		{"ids":[4,5,6,7],"normal":Vector3(0.0,0.0,1.0)},
		{"ids":[0,4,7,3],"normal":Vector3(-1.0,0.0,0.0)},
		{"ids":[1,2,6,5],"normal":Vector3(1.0,0.0,0.0)},
		{"ids":[3,7,6,2],"normal":Vector3(0.0,1.0,0.0)},
		{"ids":[0,1,5,4],"normal":Vector3(0.0,-1.0,0.0)}
	]
	for box in boxes:
		var center: Vector3 = box.center
		var size: Vector3 = box.size
		var half := size * 0.5
		var box_corners: Array[Vector3] = []
		for corner in corners:
			box_corners.append(center + Vector3(corner.x * size.x, corner.y * size.y, corner.z * size.z))
		for face in faces:
			var face_ids: Array = face.ids
			var base_index := vertices.size()
			for corner_index in face_ids:
				vertices.append(box_corners[int(corner_index)])
				normals.append(face.normal)
			indices.append_array(PackedInt32Array([base_index, base_index + 1, base_index + 2, base_index, base_index + 2, base_index + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _make_gable_roof_mesh(width: float, depth: float, roof_height: float) -> ArrayMesh:
	var half_width := width * 0.5
	var half_depth := depth * 0.5
	var vertices := PackedVector3Array([
		Vector3(-half_width, 0.0, -half_depth),
		Vector3(half_width, 0.0, -half_depth),
		Vector3(0.0, roof_height, -half_depth),
		Vector3(-half_width, 0.0, half_depth),
		Vector3(half_width, 0.0, half_depth),
		Vector3(0.0, roof_height, half_depth)
	])
	var indices := PackedInt32Array([
		0, 1, 2, 3, 5, 4,
		0, 2, 5, 0, 5, 3,
		2, 1, 4, 2, 4, 5,
		0, 3, 4, 0, 4, 1
	])
	var normals := PackedVector3Array()
	for i in range(vertices.size()):
		normals.append(Vector3.UP)
	var uvs := PackedVector2Array()
	for vertex in vertices:
		uvs.append(Vector2(vertex.x / maxf(width, 0.001) + 0.5, vertex.z / maxf(depth, 0.001) + 0.5))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _building_set_height(root: Node3D, height: float) -> void:
	var architecture := root.get_node_or_null("Architecture") as Node3D
	if architecture == null:
		return
	var growth_scale := 1.0 + clampf((height - 2.2) * 0.075, 0.0, 0.18)
	architecture.scale.y = growth_scale
func _zone_has_road_access(zone: Dictionary) -> bool:
	var a: Vector3 = zone.start
	var b: Vector3 = zone.end
	var center := Vector3((a.x + b.x) * 0.5, 0.0, (a.z + b.z) * 0.5)
	if zone.has("center"):
		center = zone.center
	return _point_near_road(center, 55.0) or _point_near_road(Vector3(a.x, 0.0, a.z), 55.0) or _point_near_road(Vector3(b.x, 0.0, b.z), 55.0)
func _point_near_road(point: Vector3, max_distance: float) -> bool:
	for road in roads:
		var path: Array = road.get("path", [road.start, road.end])
		for segment_index in range(path.size() - 1):
			var a: Vector3 = path[segment_index]
			var b: Vector3 = path[segment_index + 1]
			var segment := Vector2(b.x - a.x, b.z - a.z)
			var p := Vector2(point.x - a.x, point.z - a.z)
			var t := clampf(p.dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
			var closest := Vector2(a.x, a.z) + segment * t
			if Vector2(point.x, point.z).distance_to(closest) <= max_distance + float(road.width) * 0.5:
				return true
	return false
func _make_map_thumbnail(map_index: int) -> Texture2D:
	var image := Image.create(192, 108, false, Image.FORMAT_RGBA8)
	var preset: Dictionary = MAP_PRESETS[clampi(map_index, 0, MAP_PRESETS.size() - 1)]
	var water_bodies: Array = preset.get("water_bodies", [])
	var height_scale := float(preset.get("height_scale", 1.0))
	for py in range(108):
		var world_z := (float(py) / 107.0 - 0.5) * 360.0
		for px in range(192):
			var world_x := (float(px) / 191.0 - 0.5) * 640.0
			var rolling := sin(world_x * 0.025) * cos(world_z * 0.022) * 1.3
			var hill := 13.0 * exp(-0.5 * (pow((world_x - 55.0) / 120.0, 2.0) + pow((world_z + 80.0) / 100.0, 2.0))) * height_scale
			var ridge := 8.0 * exp(-0.5 * (pow((world_x + 120.0) / 110.0, 2.0) + pow((world_z - 55.0) / 95.0, 2.0))) * height_scale
			var elevation := rolling + hill + ridge
			var color_noise := sin(world_x * 0.035 + cos(world_z * 0.028)) * 0.5 + cos(world_z * 0.045 - world_x * 0.018) * 0.5
			var green_mix := clampf(0.46 + color_noise * 0.16 + elevation * 0.005, 0.0, 1.0)
			var land := Color(0.15, 0.27, 0.17).lerp(Color(0.43, 0.49, 0.29), green_mix)
			var water_mask := 0.0
			for body_value in water_bodies:
				var body: Dictionary = body_value
				var center: Vector2 = body.center
				var radii: Vector2 = body.radii
				var dx := (world_x - center.x) / maxf(radii.x, 1.0)
				var dz := (world_z - center.y) / maxf(radii.y, 1.0)
				var ellipse_distance := sqrt(dx * dx + dz * dz)
				water_mask = maxf(water_mask, clampf((1.08 - ellipse_distance) * 7.0, 0.0, 1.0))
			var contour := 1.0 - clampf(absf(fmod(elevation + 60.0, 8.0) - 4.0) / 4.0, 0.0, 1.0)
			land = land.darkened(contour * 0.055)
			var water := Color(0.045, 0.25, 0.36).lerp(Color(0.12, 0.46, 0.55), clampf((world_z + 180.0) / 360.0, 0.0, 1.0))
			var result := land.lerp(water, water_mask)
			if water_mask > 0.0 and water_mask < 0.5:
				result = result.lerp(Color(0.66, 0.62, 0.39), 0.24)
			image.set_pixel(px, py, result)
	return ImageTexture.create_from_image(image)

func _build_main_menu_overlay(layer: CanvasLayer) -> void:
	main_menu_overlay = Control.new()
	main_menu_overlay.name = "MapSelectionMenu"
	main_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(main_menu_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.012, 0.022, 0.035, 0.94)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	main_menu_overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.name = "MapSelectionPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var menu_viewport_size := get_viewport().get_visible_rect().size
	var menu_width := minf(560.0, menu_viewport_size.x - 20.0)
	var menu_height := minf(430.0, menu_viewport_size.y - 20.0)
	panel.offset_left = -menu_width * 0.5
	panel.offset_top = -menu_height * 0.5
	panel.offset_right = menu_width * 0.5
	panel.offset_bottom = menu_height * 0.5
	panel.add_theme_stylebox_override("panel", _panel_style())
	main_menu_overlay.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.name = "MapSelectionScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	var title := Label.new()
	title.text = "SKYLINE MOBILE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	content.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Выберите карту по общему плану местности"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	content.add_child(subtitle)
	for map_index in range(MAP_PRESETS.size()):
		var preset: Dictionary = MAP_PRESETS[map_index]
		var card := PanelContainer.new()
		card.name = "MapCard_%d" % map_index
		card.custom_minimum_size = Vector2(0.0, 82.0)
		card.add_theme_stylebox_override("panel", _panel_style())
		content.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)
		var map_image := TextureRect.new()
		map_image.name = "MapOverview_%d" % map_index
		map_image.texture = _make_map_thumbnail(map_index)
		map_image.custom_minimum_size = Vector2(138.0, 72.0)
		map_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(map_image)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var map_title := Label.new()
		map_title.text = str(preset.name)
		map_title.add_theme_font_size_override("font_size", 14)
		info.add_child(map_title)
		var description := Label.new()
		description.text = str(preset.description)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.add_theme_font_size_override("font_size", 10)
		description.add_theme_color_override("font_color", Color(0.70, 0.78, 0.80))
		info.add_child(description)
		var map_button := _make_button("Начать город", _choose_map.bind(map_index))
		map_button.custom_minimum_size = Vector2(0.0, 34.0)
		map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(map_button)
	var footer := Label.new()
	footer.text = "Три карты · рельеф и водоёмы показаны на превью"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	content.add_child(footer)

func _open_map_menu() -> void:
	if settings_overlay != null:
		settings_overlay.visible = false
	main_menu_overlay.visible = true
	game_controls.visible = false

func _update_hud() -> void:
	if bottom_hud_panel != null:
		var bottom_height := 172.0
		if mode == Mode.ZONE:
			bottom_height = 210.0
		elif mode == Mode.SERVICE:
			bottom_height = 192.0
		bottom_hud_panel.offset_top = -bottom_height
	if road_mode_button != null:
		road_mode_button.button_pressed = mode == Mode.ROAD
	if zone_mode_button != null:
		zone_mode_button.button_pressed = mode == Mode.ZONE
	if camera_mode_button != null:
		camera_mode_button.button_pressed = mode == Mode.CAMERA
	if demolish_mode_button != null:
		demolish_mode_button.button_pressed = mode == Mode.DEMOLISH
	if service_mode_button != null:
		service_mode_button.button_pressed = mode == Mode.SERVICE
	if parcel_mode_button != null:
		parcel_mode_button.button_pressed = zone_draw_style == ZoneDrawStyle.PARCELS
	if area_mode_button != null:
		area_mode_button.button_pressed = zone_draw_style == ZoneDrawStyle.AREA
	if zone_tools_container != null:
		zone_tools_container.visible = mode == Mode.ZONE
	if road_picker != null:
		road_picker.visible = mode == Mode.ROAD
	if zone_picker != null:
		zone_picker.visible = mode == Mode.ZONE
	if service_picker != null:
		service_picker.visible = mode == Mode.SERVICE
	if service_coverage_button != null:
		service_coverage_button.visible = mode == Mode.SERVICE
		service_coverage_button.text = "Покрытие: вкл" if service_coverage_mode else "Покрытие: выкл"
	if service_coverage_label != null:
		service_coverage_label.visible = mode == Mode.SERVICE
		var connected_services := 0
		for service in service_buildings:
			if bool(service.get("connected", false)):
				connected_services += 1
		service_coverage_label.text = "Дорога: %d/%d подключено · Электро %d%% · Вода %d%% · Канализация %d%%" % [connected_services, service_buildings.size(), _utility_coverage_percent("power"), _utility_coverage_percent("water"), _utility_coverage_percent("sewage")]
	if stats_label != null:
		stats_label.text = "€%d  |  Жители %d  |  Счастье %d%%  |  Авто %d  |  Пешеходы %d  |  Службы %d" % [cash, population, happiness, traffic_vehicles.size(), walking_pedestrians.size(), service_buildings.size()]

func _set_status(message: String) -> void:
	if status_label != null:
		status_label.text = message
