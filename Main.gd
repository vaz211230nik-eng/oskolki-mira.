extends Node3D

const GAME_VERSION := "1.3.0"
const DAY_SECONDS := 60.0
const SAWMILL_COST := 10
const STARTING_WOOD := 24
const STARTING_FOOD := 24
const RESOURCE_RESPAWN := 120.0
const MAIN_BUILD_PLOT_POINTS := [
	Vector2(-12.0, -9.0), Vector2(-4.0, -9.0), Vector2(4.0, -9.0), Vector2(12.0, -9.0),
	Vector2(-12.0, -1.0), Vector2(-4.0, -1.0), Vector2(4.0, -1.0), Vector2(12.0, -1.0),
	Vector2(-12.0, 7.0), Vector2(-4.0, 7.0), Vector2(4.0, 7.0), Vector2(12.0, 7.0),
	Vector2(0.0, 0.0)
]
const SAVE_PATH := "user://oskolki_mira_save.cfg"
const SETTINGS_PATH := "user://oskolki_mira_settings.cfg"
const SOUND_FILES := {
	"wood":"res://audio/sfx_wood.wav","stone":"res://audio/sfx_stone.wav",
	"berries":"res://audio/sfx_berries.wav","crystal":"res://audio/sfx_crystal.wav",
	"build":"res://audio/sfx_build.wav","deny":"res://audio/sfx_deny.wav",
	"new_day":"res://audio/sfx_new_day.wav"
}
const BUILD_COSTS := {
	"sawmill":{"wood":10,"stone":0,"crystals":0},
	"farm":{"wood":16,"stone":5,"crystals":0},
	"house":{"wood":20,"stone":8,"crystals":0},
	"quarry":{"wood":15,"stone":10,"crystals":0},
	"market":{"wood":30,"stone":20,"crystals":3},
	"lighthouse":{"wood":38,"stone":32,"crystals":6}
}
const BUILD_NAMES := {
	"sawmill":"Лесопилка","farm":"Ферма","house":"Жилой дом",
	"quarry":"Каменоломня","market":"Торговая пристань","lighthouse":"Маяк"
}

const TUTORIAL_STEPS := [
	{"title":"УПРАВЛЕНИЕ КАМЕРОЙ","body":"Перетаскивайте палец по экрану, чтобы перемещать обзор вокруг острова. Двумя пальцами можно менять угол и масштаб. На компьютере используйте колесо мыши для приближения и отдаления. Короткое касание объекта собирает ресурс, а движение пальца перемещает камеру."},
	{"title":"СБОР РЕСУРСОВ","body":"Касайтесь деревьев, кустов с ягодами, каменных выходов, железных жил и кристаллов. За один сбор вы получаете древесину, еду, камень, железо или кристаллы. У каждого участка несколько запасов; истощённый участок восстановится через 120 секунд игрового времени."},
	{"title":"СТРОИТЕЛЬСТВО","body":"Откройте «СТРОИТЬ», выберите категорию и здание. Перемещайте полупрозрачную модель на площадку с золотой рамкой. Кнопкой «ПОВОРОТ» меняйте ориентацию, затем нажмите «ПОСТРОИТЬ». Если площадка подсвечена красным, выберите другое место."},
	{"title":"ЭКОНОМИКА И ПРОИЗВОДСТВО","body":"Запасы ресурсов и состояние жителей видны в верхней панели. Производственные здания постепенно накапливают продукцию и автоматически пополняют ваши запасы. В начале каждого игрового дня казна получает налоги, а жители потребляют провиант. Кнопка «ЭКОНОМ.» открывает справочник с цифрами и советами."},
	{"title":"ТОРГОВЛЯ И ЭКСПЕДИЦИИ","body":"Постройте пристань, чтобы открыть торговлю и флот. Обменивайте излишки ресурсов на монеты и отправляйте корабли за материалами и редкими кристаллами. Экспедиции продолжаются, даже когда игра закрыта. Развивайте поселение постепенно и следите за запасом еды."},
	{"title":"СОХРАНЕНИЕ И ПОМОЩЬ","body":"Игра автоматически сохраняет важные изменения. Через меню «ПАУЗА» можно сохранить прогресс вручную, открыть настройки или повторить обучение. В справочнике экономики собраны затраты, скорость производства, обмен и маршруты экспедиций."}
]


var wood := STARTING_WOOD
var stone := 0
var iron := 0
var workers := 3
var worker_capacity := 5
var food := STARTING_FOOD
var crystals := 0
var coins := 20
var morale := 75
var day := 1
var paused := false
var day_clock := 0.0
var sawmill_built := false
var farm_built := false
var house_built := false
var quarry_built := false
var mine_built := false
var forge_built := false
var market_built := false
var lighthouse_built := false
var selected_label := "Выберите лесной участок или камни"
var current_objective := "ЦЕЛЬ: соберите ресурсы и восстановите остров."
var game_started := false
var game_won := false
var play_time := 0.0
var music_volume := 0.42
var sfx_volume := 0.72
var music_enabled := true
var sfx_enabled := true
var tutorial_completed := false
var tutorial_overlay: Control
var tutorial_step_label: Label
var tutorial_body_label: Label
var tutorial_next_button: Button
var tutorial_step := 0
var resource_regen_accumulator := 0.0
var grass_batch_transforms: Array[Transform3D] = []
var flower_stem_transforms: Array[Transform3D] = []
var flower_head_transforms: Array[Transform3D] = []
var flower_head_colors: Array[Color] = []
var graphics_quality := "balanced"
var texture_quality := "medium"
var lighting_update_timer := 0.0
var water_surface: MeshInstance3D
var water_shader_material: ShaderMaterial
var water_simple_material: StandardMaterial3D
var terrain_texture_cache: Dictionary = {}
var graphics_materials: Array[BaseMaterial3D] = []

var camera: Camera3D
var hud_label: Label
var resource_value_labels: Dictionary = {}
var message_label: Label
var pause_button: Button
var build_button: Button
var action_bar_ui: PanelContainer
var camera_help_label: Label
var world_root: Node3D
var sun_light: DirectionalLight3D
var world_environment: WorldEnvironment
var visual_clock := 0.0
var audio_player: AudioStreamPlayer
var camera_target := Vector3.ZERO
var camera_dragging := false
var last_pointer := Vector2.ZERO
var pointer_moved := false
var active_touches: Dictionary = {}
var touch_start_positions: Dictionary = {}
var pinch_last_distance := 0.0
var camera_zoom := 29.0
var ui_layer: CanvasLayer
var quest_label: Label
var story_label: Label
var quest_card: PanelContainer
var quest_toggle_button: Button
var quest_expanded := false
var economy_overlay: Control
var expedition_overlay: Control
var expedition_status_label: Label
var expedition_active := false
var expedition_kind := ""
var expedition_remaining := 0.0
var expedition_duration := 0.0
var expedition_reward: Dictionary = {}
var expedition_count := 0
var territory_east_owned := false
var territory_quiet_owned := false
var territory_north_owned := false
var expedition_ship_root: Node3D
var expedition_save_clock := 0.0
var saved_buildings: Array = []
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var rng := RandomNumberGenerator.new()
var resource_nodes: Array[Node3D] = []
var nature_scene_cache: Dictionary = {}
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
	_apply_graphics_settings()
	_update_camera_transform()
	_update_quest()
	_update_ui()
	_show_main_menu()

func _process(delta: float) -> void:
	visual_clock += delta
	lighting_update_timer += delta
	if lighting_update_timer >= 0.25:
		lighting_update_timer = 0.0
		_update_ambient_lighting()
	if is_instance_valid(action_bar_ui):
		var action_bar_visible := not (is_instance_valid(UnrealSystems) and UnrealSystems.is_placing())
		if action_bar_ui.visible != action_bar_visible:
			action_bar_ui.visible = action_bar_visible
	if is_instance_valid(camera_help_label) and camera_help_label.visible:
		camera_help_label.visible = false
	if not game_started or paused:
		return
	play_time += delta
	day_clock += delta
	resource_regen_accumulator += delta
	if resource_regen_accumulator >= 0.5:
		_update_resource_regen()
		resource_regen_accumulator = 0.0
	if expedition_active:
		expedition_remaining = maxf(0.0, expedition_remaining - delta)
		expedition_save_clock += delta
		_update_expedition_hud()
		if expedition_remaining <= 0.0:
			_complete_expedition()
		elif expedition_save_clock >= 10.0:
			expedition_save_clock = 0.0
			_save_game(false)
	if day_clock >= DAY_SECONDS:
		day_clock -= DAY_SECONDS
		_advance_day()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 72.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.035
	add_child(sun)

	var env := WorldEnvironment.new()
	world_environment = env
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055,0.16,0.32)
	sky_material.sky_horizon_color = Color(0.83,0.72,0.56)
	sky_material.ground_bottom_color = Color(0.055,0.12,0.16)
	sky_material.ground_horizon_color = Color(0.48,0.57,0.54)
	sky_material.sky_energy_multiplier = 0.95
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66,0.75,0.86)
	environment.ambient_light_energy = 0.92
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.42
	environment.glow_bloom = 0.08
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.03
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.13
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.62,0.73,0.78)
	environment.fog_density = 0.003
	env.environment = environment
	add_child(env)

	world_root = Node3D.new()
	world_root.name = "Island"
	resource_nodes.clear()
	graphics_materials.clear()
	add_child(world_root)

	_add_box("Остров", Vector3(0, -0.65, 0), Vector3(40, 1.2, 32), Color(0.24, 0.38, 0.27), false)
	_add_box("Скала острова", Vector3(0, -1.65, 0), Vector3(38, 1.2, 30), Color(0.28, 0.25, 0.23), false)

	_add_box("Песчаный берег", Vector3(0.0, 0.055, -15.05), Vector3(39.2, 0.07, 1.18), Color(0.78, 0.69, 0.48), false)
	_add_box("Песчаный берег", Vector3(0.0, 0.055, 15.05), Vector3(39.2, 0.07, 1.18), Color(0.78, 0.69, 0.48), false)
	_add_box("Песчаный берег", Vector3(-19.05, 0.055, 0.0), Vector3(1.18, 0.07, 30.0), Color(0.78, 0.69, 0.48), false)
	_add_box("Песчаный берег", Vector3(19.05, 0.055, 0.0), Vector3(1.18, 0.07, 30.0), Color(0.78, 0.69, 0.48), false)

	_add_box("Площадь поселения", Vector3(0, 0.12, 0), Vector3(3.2, 0.12, 3.2), Color(0.55, 0.43, 0.29), false)
	_add_main_build_plot_markers()
	_add_resource("Лесная роща", Vector3(-16.5, 0.35, -5.0), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесная роща", Vector3(-16.5, 0.35, 0.0), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесная роща", Vector3(-16.5, 0.35, 5.0), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Каменная гряда", Vector3(16.5, 0.3, -5.0), Color(0.42, 0.44, 0.48), "stone")
	_add_resource("Каменная гряда", Vector3(16.5, 0.3, 5.0), Color(0.42, 0.44, 0.48), "stone")
	_add_resource("Железная жила", Vector3(0.0, 0.35, -13.0), Color(0.48, 0.28, 0.18), "iron")
	_add_resource("Железная жила", Vector3(0.0, 0.35, 13.0), Color(0.48, 0.28, 0.18), "iron")
	_add_box("Руины", Vector3(-6, 0.25, 11), Vector3(1.6, 0.7, 1.2), Color(0.34, 0.34, 0.39), false)

func _update_ambient_lighting() -> void:
	if not is_instance_valid(sun_light) or not is_instance_valid(world_environment):
		return
	var phase := fposmod(visual_clock, 240.0) / 240.0
	var daylight := clampf(0.12 + 0.88 * maxf(0.0, sin(phase * TAU)), 0.12, 1.0)
	sun_light.rotation_degrees = Vector3(lerpf(-8.0, -66.0, daylight), -32.0 + phase * 360.0, 0.0)
	sun_light.light_energy = lerpf(0.16, 1.62, daylight)
	sun_light.light_color = Color(0.36, 0.52, 0.78).lerp(Color(1.0, 0.88, 0.72), daylight)
	if world_environment.environment != null:
		world_environment.environment.ambient_light_energy = lerpf(0.28, 0.94, daylight)
		world_environment.environment.fog_light_color = Color(0.20, 0.34, 0.48).lerp(Color(0.62, 0.73, 0.78), daylight)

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
	var material := _new_graphics_material()
	material.albedo_color = color
	var terrain_texture_path := ""
	match label:
		"Трава", "Остров":
			terrain_texture_path = "res://assets/textures/grass_mottled.svg"
		"Скала острова":
			terrain_texture_path = "res://assets/textures/cliff_layers.svg"
		"Песчаный берег":
			terrain_texture_path = "res://assets/textures/sand_silt.svg"
	if not terrain_texture_path.is_empty():
		var terrain_texture := terrain_texture_cache.get(terrain_texture_path) as Texture2D
		if terrain_texture == null:
			terrain_texture = load(terrain_texture_path) as Texture2D
			if terrain_texture != null:
				terrain_texture_cache[terrain_texture_path] = terrain_texture
		if terrain_texture != null:
			material.albedo_texture = terrain_texture
			material.uv1_triplanar = true
			material.uv1_scale = Vector3(0.34, 0.34, 0.34)
			material.roughness = 0.92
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
	body.set_meta("charges", 8 if kind == "forest" else (5 if kind == "iron" else 7))
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var loaded_models := 0
	var visual_parts := 1 if graphics_quality == "low" else (2 if graphics_quality == "balanced" else 3)
	if kind == "forest" and graphics_quality != "low":
		for i in range(visual_parts):
			var asset_name := "q-stylized-nature-commontree-1" if rng.randf() < 0.68 else "q-stylized-nature-pine-2"
			if _add_nature_asset_to_parent(visual, asset_name, Vector3((i - 1) * 0.68, 0.0, rng.randf_range(-0.18, 0.18)), rng.randf_range(0.48, 0.62), rng.randf_range(0.0, TAU)):
				loaded_models += 1
	elif (kind == "stone" or kind == "iron") and graphics_quality != "low":
		for i in range(visual_parts):
			var rock_scale := rng.randf_range(0.38, 0.54) if kind == "stone" else rng.randf_range(0.42, 0.58)
			if _add_nature_asset_to_parent(visual, "q-stylized-nature-rock-medium-1", Vector3((i - 1) * 0.55, 0.0, rng.randf_range(-0.18, 0.18)), rock_scale, rng.randf_range(0.0, TAU)):
				loaded_models += 1
		if kind == "iron":
			for i in range(0 if graphics_quality == "low" else 3):
				var ore := MeshInstance3D.new()
				var ore_mesh := CylinderMesh.new()
				ore_mesh.top_radius = 0.025
				ore_mesh.bottom_radius = 0.13
				ore_mesh.height = rng.randf_range(0.38, 0.62)
				ore_mesh.radial_segments = 5
				var ore_material := _new_graphics_material()
				ore_material.albedo_color = Color(0.48, 0.28, 0.18)
				ore_material.metallic = 0.62
				ore_material.roughness = 0.34
				ore_mesh.material = ore_material
				ore.mesh = ore_mesh
				ore.position = Vector3(rng.randf_range(-0.42, 0.42), 0.32, rng.randf_range(-0.32, 0.32))
				ore.rotation.z = rng.randf_range(-0.24, 0.24)
				visual.add_child(ore)
	if loaded_models == 0:
		if kind == "forest":
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.10
			trunk_mesh.bottom_radius = 0.16
			trunk_mesh.height = 1.15
			trunk_mesh.radial_segments = 6
			var trunk_material := _new_graphics_material()
			trunk_material.albedo_color = Color(0.28, 0.16, 0.09)
			trunk_mesh.material = trunk_material
			trunk.mesh = trunk_mesh
			trunk.position.y = 0.56
			visual.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 0.48
			crown_mesh.height = 0.92
			crown_mesh.radial_segments = 8
			crown_mesh.rings = 4
			var crown_material := _new_graphics_material()
			crown_material.albedo_color = Color(0.09, 0.30, 0.15)
			crown_mesh.material = crown_material
			crown.mesh = crown_mesh
			crown.position.y = 1.15
			visual.add_child(crown)
		else:
			var fallback := MeshInstance3D.new()
			var fallback_mesh := SphereMesh.new()
			fallback_mesh.radius = 0.65
			fallback_mesh.height = 0.9
			fallback_mesh.radial_segments = 8
			fallback_mesh.rings = 4
			var fallback_material := _new_graphics_material()
			fallback_material.albedo_color = color
			fallback_mesh.material = fallback_material
			fallback.mesh = fallback_mesh
			fallback.position.y = 0.45
			visual.add_child(fallback)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.25 if kind == "forest" else 1.05
	collision.shape = shape
	collision.position.y = 0.72
	body.add_child(collision)
	world_root.add_child(body)
	resource_nodes.append(body)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_zoom
	camera.near = 0.1
	camera.far = 200.0
	camera.position = Vector3(12.0, 14.0, 16.0)
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	ui_layer = layer
	layer.layer = 5
	add_child(layer)

	var top := PanelContainer.new()
	top.anchor_left = 0.02
	top.anchor_right = 0.98
	top.offset_top = 7
	top.offset_bottom = 60
	var top_style := StyleBoxFlat.new()
	top_style.bg_color = Color(0.025, 0.065, 0.075, 0.95)
	top_style.border_color = Color(0.44, 0.70, 0.62, 0.9)
	top_style.set_border_width_all(1)
	top_style.set_corner_radius_all(15)
	top_style.shadow_color = Color(0.0, 0.02, 0.025, 0.42)
	top_style.shadow_size = 5
	top_style.content_margin_left = 5
	top_style.content_margin_right = 5
	top_style.content_margin_top = 3
	top_style.content_margin_bottom = 3
	top.add_theme_stylebox_override("panel", top_style)
	layer.add_child(top)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 5)
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_row)

	resource_value_labels.clear()
	var day_card := PanelContainer.new()
	day_card.custom_minimum_size = Vector2(52, 42)
	var day_style := StyleBoxFlat.new()
	day_style.bg_color = Color(0.31, 0.22, 0.13, 0.98)
	day_style.border_color = Color(0.82, 0.66, 0.38, 0.9)
	day_style.set_border_width_all(1)
	day_style.set_corner_radius_all(10)
	day_style.content_margin_left = 2
	day_style.content_margin_right = 2
	day_style.content_margin_top = 1
	day_style.content_margin_bottom = 1
	day_card.add_theme_stylebox_override("panel", day_style)
	top_row.add_child(day_card)
	var day_column := VBoxContainer.new()
	day_column.alignment = BoxContainer.ALIGNMENT_CENTER
	day_column.add_theme_constant_override("separation", 0)
	day_card.add_child(day_column)
	var day_title := Label.new()
	day_title.text = "ДЕНЬ"
	day_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_title.add_theme_font_size_override("font_size", 8)
	day_title.add_theme_color_override("font_color", Color(0.98, 0.83, 0.56))
	day_column.add_child(day_title)
	var day_value := Label.new()
	day_value.text = str(day)
	day_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_value.add_theme_font_size_override("font_size", 15)
	day_value.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	day_column.add_child(day_value)
	resource_value_labels["day"] = day_value

	var resource_scroll := ScrollContainer.new()
	resource_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	resource_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	resource_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_row.add_child(resource_scroll)
	var resource_row := HBoxContainer.new()
	resource_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	resource_row.add_theme_constant_override("separation", 5)
	resource_scroll.add_child(resource_row)

	var hud_items := [
		{"key":"wood","title":"ДЕРЕВО","value":"0","accent":Color(0.43,0.72,0.39)},
		{"key":"stone","title":"КАМЕНЬ","value":"0","accent":Color(0.65,0.72,0.77)},
		{"key":"iron","title":"ЖЕЛЕЗО","value":"0","accent":Color(0.82,0.48,0.31)},
		{"key":"food","title":"ПРОВИАНТ","value":"0","accent":Color(0.90,0.61,0.34)},
		{"key":"crystals","title":"КРИСТАЛЛЫ","value":"0","accent":Color(0.35,0.76,0.92)},
		{"key":"coins","title":"КАЗНА","value":"0","accent":Color(0.91,0.73,0.34)},
		{"key":"workers","title":"ЖИТЕЛИ","value":"0/0","accent":Color(0.78,0.69,0.53)},
		{"key":"morale","title":"НАСТРОЙ","value":"0%","accent":Color(0.78,0.58,0.72)}
	]
	for item in hud_items:
		var resource_card := PanelContainer.new()
		resource_card.custom_minimum_size = Vector2(70, 42)
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.045, 0.105, 0.12, 0.97)
		card_style.border_color = item.accent
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(10)
		card_style.content_margin_left = 2
		card_style.content_margin_right = 2
		card_style.content_margin_top = 1
		card_style.content_margin_bottom = 1
		resource_card.add_theme_stylebox_override("panel", card_style)
		resource_row.add_child(resource_card)
		var card_column := VBoxContainer.new()
		card_column.alignment = BoxContainer.ALIGNMENT_CENTER
		card_column.add_theme_constant_override("separation", 0)
		resource_card.add_child(card_column)
		var title_label := Label.new()
		title_label.text = str(item.title)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", 7)
		title_label.add_theme_color_override("font_color", item.accent)
		card_column.add_child(title_label)
		var value_label := Label.new()
		value_label.text = str(item.value)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.add_theme_font_size_override("font_size", 13)
		value_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.83))
		card_column.add_child(value_label)
		resource_value_labels[str(item.key)] = value_label

	quest_card = PanelContainer.new()
	quest_card.anchor_left = 0.025
	quest_card.anchor_right = 0.975
	quest_card.offset_top = 66
	quest_card.offset_bottom = 110
	var quest_style := StyleBoxFlat.new()
	quest_style.bg_color = Color(0.025, 0.068, 0.078, 0.90)
	quest_style.border_color = Color(0.69, 0.57, 0.36, 0.88)
	quest_style.set_border_width_all(1)
	quest_style.set_corner_radius_all(12)
	quest_style.shadow_color = Color(0.0, 0.02, 0.025, 0.32)
	quest_style.shadow_size = 4
	quest_style.content_margin_left = 8
	quest_style.content_margin_right = 6
	quest_style.content_margin_top = 3
	quest_style.content_margin_bottom = 3
	quest_card.add_theme_stylebox_override("panel", quest_style)
	layer.add_child(quest_card)

	var quest_column := VBoxContainer.new()
	quest_column.add_theme_constant_override("separation", 2)
	quest_card.add_child(quest_column)
	var quest_header := HBoxContainer.new()
	quest_header.add_theme_constant_override("separation", 5)
	quest_column.add_child(quest_header)
	var quest_mark := Label.new()
	quest_mark.text = "ПЛАН"
	quest_mark.add_theme_font_size_override("font_size", 8)
	quest_mark.add_theme_color_override("font_color", Color(0.82, 0.67, 0.41))
	quest_header.add_child(quest_mark)
	quest_label = Label.new()
	quest_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.add_theme_font_size_override("font_size", 9)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.65))
	quest_header.add_child(quest_label)
	quest_toggle_button = Button.new()
	quest_toggle_button.text = "i"
	quest_toggle_button.custom_minimum_size = Vector2(30, 26)
	quest_toggle_button.focus_mode = Control.FOCUS_NONE
	quest_toggle_button.add_theme_font_size_override("font_size", 12)
	quest_toggle_button.pressed.connect(_toggle_quest_details)
	quest_header.add_child(quest_toggle_button)

	expedition_status_label = Label.new()
	expedition_status_label.text = ""
	expedition_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expedition_status_label.add_theme_font_size_override("font_size", 8)
	expedition_status_label.add_theme_color_override("font_color", Color(0.57, 0.82, 0.91))
	expedition_status_label.visible = false
	quest_column.add_child(expedition_status_label)

	story_label = Label.new()
	story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story_label.add_theme_font_size_override("font_size", 9)
	story_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.79))
	story_label.visible = false
	quest_column.add_child(story_label)

	message_label = Label.new()
	message_label.anchor_left = 0.04
	message_label.anchor_right = 0.96
	message_label.anchor_top = 1.0
	message_label.anchor_bottom = 1.0
	message_label.offset_top = -91
	message_label.offset_bottom = -60
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.text = selected_label
	message_label.add_theme_font_size_override("font_size", 9)
	message_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.86))
	layer.add_child(message_label)

	var action_bar := PanelContainer.new()
	action_bar_ui = action_bar
	action_bar.anchor_left = 0.02
	action_bar.anchor_right = 0.98
	action_bar.anchor_top = 1.0
	action_bar.anchor_bottom = 1.0
	action_bar.offset_top = -55
	action_bar.offset_bottom = -5
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color = Color(0.018, 0.050, 0.063, 0.97)
	bar_style.border_color = Color(0.43, 0.68, 0.61, 0.90)
	bar_style.set_border_width_all(1)
	bar_style.set_corner_radius_all(15)
	bar_style.shadow_color = Color(0.0, 0.02, 0.03, 0.42)
	bar_style.shadow_size = 5
	bar_style.content_margin_left = 4
	bar_style.content_margin_right = 4
	bar_style.content_margin_top = 2
	bar_style.content_margin_bottom = 2
	action_bar.add_theme_stylebox_override("panel", bar_style)
	layer.add_child(action_bar)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 4)
	action_bar.add_child(buttons)
	build_button = _make_action_button("СТРОЙ")
	build_button.custom_minimum_size = Vector2(66, 38)
	build_button.pressed.connect(_open_build_menu)
	buttons.add_child(build_button)
	var trade_button := _make_action_button("ТОРГ")
	trade_button.pressed.connect(_open_trade_menu)
	buttons.add_child(trade_button)
	var expedition_button := _make_action_button("ФЛОТ")
	expedition_button.pressed.connect(_open_expedition_menu)
	buttons.add_child(expedition_button)
	var economy_button := _make_action_button("ЭКОНОМ.")
	economy_button.pressed.connect(_open_economy_guide)
	buttons.add_child(economy_button)
	pause_button = _make_action_button("ПАУЗА")
	pause_button.pressed.connect(_open_pause_menu)
	buttons.add_child(pause_button)
	var settings_button := _make_action_button("НАСТР.")
	settings_button.pressed.connect(_open_settings_from_game)
	buttons.add_child(settings_button)

	var help := Label.new()
	camera_help_label = help
	help.visible = false
	help.text = "Перетаскивание — обзор • двумя пальцами — поворот и масштаб"
	layer.add_child(help)

func _make_action_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(54, 38)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 8)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.075, 0.16, 0.18, 1.0)
	normal.border_color = Color(0.32, 0.55, 0.52, 0.92)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 2
	normal.content_margin_right = 2
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.15, 0.29, 0.30, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.20, 0.36, 0.35, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if paused or not game_started:
		return
	if is_instance_valid(UnrealSystems) and UnrealSystems.has_method("is_catalog_open") and UnrealSystems.is_catalog_open():
		return
	if is_instance_valid(UnrealSystems) and UnrealSystems.is_placing():
		if event is InputEventScreenTouch and event.pressed:
			UnrealSystems.update_placement_pointer(event.position)
		elif event is InputEventScreenDrag or event is InputEventMouseMotion:
			UnrealSystems.update_placement_pointer(event.position)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			UnrealSystems.update_placement_pointer(event.position)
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
			_set_zoom(camera_zoom - 1.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera_zoom + 1.0)
	elif event is InputEventMouseMotion and camera_dragging:
		var mouse_delta: Vector2 = event.position - last_pointer
		if mouse_delta.length() >= 9.0:
			pointer_moved = true
		if pointer_moved:
			_pan_camera(mouse_delta)
		last_pointer = event.position
	elif event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)
	elif event is InputEventMagnifyGesture:
		_set_zoom(camera_zoom / maxf(event.factor, 0.1))

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	var touch_id: int = event.index
	if event.pressed:
		active_touches[touch_id] = event.position
		touch_start_positions[touch_id] = event.position
		if active_touches.size() >= 2:
			pointer_moved = true
			camera_dragging = false
			pinch_last_distance = _touch_distance()
		elif active_touches.size() == 1:
			camera_dragging = true
			pointer_moved = false
			last_pointer = event.position
	else:
		var was_single_tap: bool = active_touches.size() == 1 and not pointer_moved
		active_touches.erase(touch_id)
		touch_start_positions.erase(touch_id)
		if was_single_tap and active_touches.is_empty():
			_handle_world_tap(event.position)
		if active_touches.is_empty():
			camera_dragging = false
			pointer_moved = false
			pinch_last_distance = 0.0
		elif active_touches.size() == 1:
			var remaining_id: int = int(active_touches.keys()[0])
			touch_start_positions[remaining_id] = active_touches[remaining_id]
			last_pointer = active_touches[remaining_id]
			pointer_moved = true
			camera_dragging = true
			pinch_last_distance = 0.0

func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	var touch_id: int = event.index
	if not active_touches.has(touch_id):
		return
	active_touches[touch_id] = event.position
	if active_touches.size() >= 2:
		var current_distance: float = _touch_distance()
		if pinch_last_distance > 1.0 and current_distance > 1.0:
			var zoom_factor: float = pinch_last_distance / current_distance
			_set_zoom(camera_zoom * zoom_factor)
		pinch_last_distance = current_distance
		pointer_moved = true
		camera_dragging = false
		return
	var start_position: Vector2 = touch_start_positions.get(touch_id, event.position)
	if (event.position - start_position).length() >= 10.0:
		pointer_moved = true
	if pointer_moved:
		_pan_camera(event.relative)

func _touch_distance() -> float:
	if active_touches.size() < 2:
		return 0.0
	var ids: Array = active_touches.keys()
	var first: Vector2 = active_touches[ids[0]]
	var second: Vector2 = active_touches[ids[1]]
	return first.distance_to(second)

func _handle_world_tap(screen_pos: Vector2) -> void:
	if paused or not game_started:
		return
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 110.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if not collider is Node:
		return
	if collider.has_meta("building_type") and is_instance_valid(UnrealSystems):
		_show_message(UnrealSystems.get_building_status(collider))
		return
	if not collider.has_meta("resource_kind"):
		return
	if collider.get_meta("depleted", false):
		_show_message("Этот участок истощён. Он восстановится позже.")
		_play_sfx("deny")
		return
	var kind: String = collider.get_meta("resource_kind")
	var amount := 0
	var popup_text := ""
	var tint := Color.WHITE
	match kind:
		"forest":
			amount = 12
			wood += amount
			popup_text = "+12 ДЕРЕВА"
			tint = Color(0.48,0.93,0.50)
			_show_message("Собрано 12 дерева. Деревья восстанавливаются медленно — собирайте с каждого участка несколько раз.")
			_play_sfx("wood")
		"stone":
			amount = 9
			stone += amount
			popup_text = "+9 КАМНЯ"
			tint = Color(0.78,0.87,1.0)
			_show_message("Собрано 9 камня.")
			_play_sfx("stone")
		"iron":
			amount = 6
			iron += amount
			popup_text = "+6 ЖЕЛЕЗА"
			tint = Color(0.88,0.61,0.43)
			_show_message("Добыто 6 железа из рудной жилы. Рудник затем будет производить его автоматически.")
			_play_sfx("stone")
		"berries":
			amount = 10
			food += amount
			popup_text = "+10 ЕДЫ"
			tint = Color(1.0,0.66,0.57)
			_show_message("Собрано 10 еды.")
			_play_sfx("berries")
		"crystal":
			amount = 2
			crystals += amount
			popup_text = "+2 КРИСТАЛЛА"
			tint = Color(0.50,0.90,1.0)
			_show_message("Найдено 2 кристалла.")
			_play_sfx("crystal")
	_spawn_feedback(collider.global_position + Vector3.UP*2.4,popup_text,tint)
	_spawn_pickup_sparks(collider.global_position + Vector3.UP*0.75,tint)
	var charges: int = int(collider.get_meta("charges",2))-1
	collider.set_meta("charges",charges)
	if charges<=0:
		collider.set_meta("depleted",true)
		collider.set_meta("depleted_until",play_time+RESOURCE_RESPAWN)
		var visual: Node = collider.get_node_or_null("Visual")
		if visual != null:
			visual.visible = false
		_show_message("Участок исчерпан. Он восстановится через 120 секунд.")
	else:
		var resource_names := {"forest":"лесном участке", "stone":"каменной гряде", "iron":"железной жиле", "berries":"ягодном кусте", "crystal":"кристальном выступе"}
		_show_message("На %s осталось сборов: %d." % [str(resource_names.get(kind, "ресурсном участке")), charges])
	_update_ui()
	_save_game(false)

func _pan_camera(delta: Vector2) -> void:
	if not is_instance_valid(camera):
		return
	var right := camera.global_transform.basis.x
	var backward := camera.global_transform.basis.z
	right.y = 0.0
	backward.y = 0.0
	right = right.normalized()
	backward = backward.normalized()
	var sensitivity := camera_zoom / 2350.0
	# Inverted drag: the world follows the finger instead of moving against it.
	# Keep the corrected vertical drag direction; invert horizontal drag independently.
	camera_target += (-right * delta.x - backward * delta.y) * sensitivity
	camera_target.x = clampf(camera_target.x, -29.0, 29.0)
	camera_target.z = clampf(camera_target.z, -29.0, 29.0)
	_update_camera_transform()
func _set_zoom(value: float) -> void:
	camera_zoom = clampf(value, 7.0, 30.0)
	camera.size = camera_zoom
	_update_camera_transform()

func _update_camera_transform() -> void:
	if not is_instance_valid(camera):
		return
	camera.position = camera_target + Vector3(12, 14, 16)
	camera.look_at(camera_target, Vector3.UP)

func _spawn_feedback(world_position: Vector3, text_value: String, tint: Color) -> void:
	var popup := Label3D.new()
	popup.text = text_value
	popup.font_size = 64
	popup.pixel_size = 0.006
	popup.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	popup.modulate = tint
	popup.outline_size = 10
	popup.outline_modulate = Color(0.08, 0.1, 0.12, 1)
	popup.position = world_position
	world_root.add_child(popup)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", world_position.y + 1.2, 0.9)
	tween.tween_property(popup, "modulate:a", 0.0, 0.9)
	tween.chain().tween_callback(popup.queue_free)

func _build_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "IslandMusic"
	music_player.volume_db = linear_to_db(maxf(music_volume,0.001))
	add_child(music_player)
	for i in range(4):
		var player := AudioStreamPlayer.new()
		player.name = "SFX_"+str(i)
		player.volume_db = linear_to_db(maxf(sfx_volume,0.001))
		add_child(player)
		sfx_players.append(player)
	var theme := load("res://audio/island_theme.wav") as AudioStreamWAV
	if theme:
		theme.loop_mode = AudioStreamWAV.LOOP_FORWARD
		theme.loop_begin = 0
		theme.loop_end = 1587600
		music_player.stream = theme
	if music_enabled and music_player.stream != null:
		music_player.play()

func _play_sfx(kind: String) -> void:
	if not sfx_enabled or sfx_players.is_empty():
		return
	var player := sfx_players[sfx_index]
	sfx_index = (sfx_index+1)%sfx_players.size()
	player.stop()
	var sound := load(SOUND_FILES.get(kind,SOUND_FILES["deny"])) as AudioStream
	if sound == null:
		return
	player.stream = sound
	player.volume_db = linear_to_db(maxf(sfx_volume,0.001))
	player.play()

func _build_sawmill() -> void:
	if paused:
		return
	if sawmill_built:
		_show_message("Лесопилка уже построена.")
		return
	if wood < SAWMILL_COST:
		_show_message("Недостаточно дерева: нужно 10.")
		return
	if workers <= 0:
		_show_message("Нет свободных рабочих.")
		return
	wood -= SAWMILL_COST
	workers -= 1
	sawmill_built = true
	_add_box("Лесопилка", Vector3(0, 0.75, -1.2), Vector3(1.8, 1.5, 1.5), Color(0.48, 0.29, 0.16), false)
	_show_message("Лесопилка построена. Назначен 1 рабочий.")
	_play_sfx("build")
	_update_ui()

func _toggle_pause() -> void:
	paused = not paused
	pause_button.text = "Продолжить" if paused else "Пауза"
	_show_message("Игра на паузе." if paused else "Игра продолжается.")
	_play_sfx("deny" if paused else "build")

func _show_message(value: String) -> void:
	selected_label = value
	if is_instance_valid(message_label):
		message_label.text = value

func _update_ui() -> void:
	var values := {
		"day": str(day),
		"wood": str(wood),
		"stone": str(stone),
		"iron": str(iron),
		"food": str(food),
		"crystals": str(crystals),
		"coins": str(coins),
		"workers": "%d/%d" % [workers, worker_capacity],
		"morale": "%d%%" % morale
	}
	for key in resource_value_labels:
		var value_label: Label = resource_value_labels[key]
		if is_instance_valid(value_label):
			value_label.text = str(values.get(key, ""))
	if is_instance_valid(quest_label):
		quest_label.text = current_objective
	_update_expedition_hud()


func _add_world_detail() -> void:
	var water := MeshInstance3D.new()
	water_surface = water
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(180,180)
	var water_subdivisions := 8 if graphics_quality == "low" else (14 if graphics_quality == "balanced" else 24)
	water_mesh.subdivide_width = water_subdivisions
	water_mesh.subdivide_depth = water_subdivisions
	water.mesh = water_mesh
	water.position = Vector3(0,-2.35,0)
	if graphics_quality == "high":
		water_shader_material = _create_water_shader_material()
		water.material_override = water_shader_material
	else:
		water_simple_material = _new_graphics_material()
		water_simple_material.albedo_color = Color(0.035, 0.22, 0.31) if graphics_quality == "low" else Color(0.045, 0.30, 0.39)
		water_simple_material.roughness = 0.46
		water_simple_material.metallic = 0.04
		water.material_override = water_simple_material
	world_root.add_child(water)
	var sand := Color(0.67,0.55,0.36)
	_add_box("Песчаный берег",Vector3(0,-0.02,-15.7),Vector3(40,0.10,0.55),sand,false)
	_add_box("Песчаный берег",Vector3(0,-0.02,15.7),Vector3(40,0.10,0.55),sand,false)
	_add_box("Песчаный берег",Vector3(-19.7,-0.02,0),Vector3(0.55,0.10,31),sand,false)
	_add_box("Песчаный берег",Vector3(19.7,-0.02,0),Vector3(0.55,0.10,31),sand,false)
	for i in range(6):
		_add_box("Плита тропы",Vector3(-0.2+i*0.85,0.12,2.2-i*0.82),Vector3(0.68,0.10,0.64),Color(0.59,0.50,0.36),false)
	_add_special_resource("berries",Vector3(-9.0,0.35,-12.2))
	_add_special_resource("berries",Vector3(9.0,0.35,12.2))
	_add_special_resource("crystal",Vector3(-16.0,0.35,12.0))
	_add_special_resource("crystal",Vector3(16.0,0.35,-12.0))
	for i in range(8):
		var tree_pos := Vector3(rng.randf_range(-18.0,18.0), 0.0, rng.randf_range(-14.0,14.0))
		if not _is_near_main_build_plot(tree_pos, 2.7) and _is_resource_spot_clear(tree_pos, 2.3):
			_add_decorative_tree(tree_pos, rng.randf_range(0.82, 1.18))
	grass_batch_transforms.clear()
	flower_stem_transforms.clear()
	flower_head_transforms.clear()
	flower_head_colors.clear()
	for i in range(5 if graphics_quality == "low" else (12 if graphics_quality == "balanced" else 22)):
		var p := Vector3(rng.randf_range(-18.0,18.0),0.05,rng.randf_range(-14.0,14.0))
		if not _is_near_main_build_plot(p, 2.4):
			_add_grass_clump(p)
	for i in range(8):
		var p := Vector3(rng.randf_range(-18.0,18.0),0.0,rng.randf_range(-14.0,14.0))
		if not _is_near_main_build_plot(p, 2.7) and _is_resource_spot_clear(p, 2.1):
			_add_small_bush(p)
	for i in range(0 if graphics_quality == "low" else (5 if graphics_quality == "balanced" else 14)):
		var p := Vector3(rng.randf_range(-18.0,18.0),0.0,rng.randf_range(-14.0,14.0))
		if not _is_near_main_build_plot(p, 2.4):
			_add_small_flower(p)
	for i in range(6):
		var rock_pos := Vector3(rng.randf_range(-18.0,18.0), 0.0, rng.randf_range(-14.0,14.0))
		if not _is_near_main_build_plot(rock_pos, 2.7) and _is_resource_spot_clear(rock_pos, 2.0):
			_add_decorative_rock(rock_pos)
	_flush_decorative_multimeshes()

func _add_special_resource(kind: String, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Resource_"+kind
	body.position = pos
	body.set_meta("resource_kind",kind)
	body.set_meta("depleted",false)
	body.set_meta("charges",6 if kind=="berries" else 3)
	body.set_meta("depleted_until",0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	if kind=="berries":
		var bush_loaded := _add_nature_asset_to_parent(visual, "q-stylized-nature-bush-common", Vector3.ZERO, 0.68, rng.randf_range(0.0, TAU))
		if not bush_loaded:
			for i in range(7):
				var leaf := MeshInstance3D.new()
				var mesh := SphereMesh.new()
				mesh.radius = 0.32
				mesh.height = 0.48
				var mat := _new_graphics_material()
				mat.albedo_color = Color(0.12+rng.randf_range(0,0.06),0.34+rng.randf_range(0,0.12),0.16)
				mesh.material = mat
				leaf.mesh = mesh
				leaf.position = Vector3(rng.randf_range(-0.4,0.4),rng.randf_range(0.25,0.58),rng.randf_range(-0.4,0.4))
				visual.add_child(leaf)
		for i in range(4 if graphics_quality == "low" else 9):
			var berry := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = 0.075
			var mat := _new_graphics_material()
			mat.albedo_color = Color(0.83,0.12,0.18)
			mesh.material = mat
			berry.mesh = mesh
			berry.position = Vector3(rng.randf_range(-0.42,0.42),rng.randf_range(0.35,0.68),rng.randf_range(-0.42,0.42))
			visual.add_child(berry)
	else:
		for i in range(2 if graphics_quality == "low" else 4):
			var crystal := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.0
			mesh.bottom_radius = rng.randf_range(0.18,0.28)
			mesh.height = rng.randf_range(0.8,1.35)
			mesh.radial_segments = 5
			var mat := _new_graphics_material()
			mat.albedo_color = Color(0.29,0.78,0.94)
			mat.metallic = 0.18
			mat.roughness = 0.2
			mat.emission_enabled = true
			mat.emission = Color(0.04,0.35,0.58)
			mat.emission_energy_multiplier = 0.5
			mesh.material = mat
			crystal.mesh = mesh
			crystal.position = Vector3(rng.randf_range(-0.35,0.35),0.42,rng.randf_range(-0.3,0.3))
			crystal.rotation.z = rng.randf_range(-0.2,0.2)
			visual.add_child(crystal)
	var shape := SphereShape3D.new()
	shape.radius = 0.92
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.68
	body.add_child(collision)
	world_root.add_child(body)
	resource_nodes.append(body)

func _get_nature_scene(asset_name: String) -> PackedScene:
	var path := "res://assets/nature/%s.glb" % asset_name
	var packed := nature_scene_cache.get(path) as PackedScene
	if packed == null:
		packed = load(path) as PackedScene
		if packed == null:
			push_warning("Не удалось загрузить природный ассет: " + path)
			return null
		nature_scene_cache[path] = packed
	return packed

func _add_nature_asset_to_parent(parent: Node3D, asset_name: String, local_pos: Vector3, scale_factor: float, rotation_y: float = 0.0, detail_level: int = 0) -> bool:
	var packed := _get_nature_scene(asset_name)
	if packed == null:
		return false
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return false
	instance.position = local_pos
	instance.scale = Vector3.ONE * scale_factor
	instance.rotation.y = rotation_y
	if detail_level > 0:
		instance.set_meta("graphics_detail_level", detail_level)
	parent.add_child(instance)
	return true

func _spawn_nature_asset(asset_name: String, pos: Vector3, scale_factor: float, rotation_y: float = 0.0, detail_level: int = 0) -> bool:
	if not is_instance_valid(world_root):
		return false
	return _add_nature_asset_to_parent(world_root, asset_name, pos, scale_factor, rotation_y, detail_level)

func _add_decorative_tree(pos: Vector3, scale_factor: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Собираемое дерево"
	body.position = pos
	body.set_meta("resource_kind", "forest")
	body.set_meta("depleted", false)
	body.set_meta("charges", 8)
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var asset_name := "q-stylized-nature-commontree-1" if rng.randf() < 0.68 else "q-stylized-nature-pine-2"
	if graphics_quality == "low" or not _add_nature_asset_to_parent(visual, asset_name, Vector3.ZERO, scale_factor * 0.56, rng.randf_range(0.0, TAU)):
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.10 * scale_factor
		trunk_mesh.bottom_radius = 0.16 * scale_factor
		trunk_mesh.height = 1.15 * scale_factor
		var trunk_mat := _new_graphics_material()
		trunk_mat.albedo_color = Color(0.28, 0.16, 0.09)
		trunk_mesh.material = trunk_mat
		trunk.mesh = trunk_mesh
		trunk.position.y = 0.56 * scale_factor
		visual.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 0.48 * scale_factor
		crown_mesh.height = 0.92 * scale_factor
		var crown_mat := _new_graphics_material()
		crown_mat.albedo_color = Color(0.09, 0.30, 0.15)
		crown_mesh.material = crown_mat
		crown.mesh = crown_mesh
		crown.position.y = 1.15 * scale_factor
		visual.add_child(crown)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = maxf(0.82, scale_factor * 1.05)
	collision.shape = shape
	collision.position.y = maxf(0.72, scale_factor * 0.9)
	body.add_child(collision)
	world_root.add_child(body)
	resource_nodes.append(body)

func _add_grass_clump(pos: Vector3) -> void:
	for i in range(3):
		var height := rng.randf_range(0.22, 0.38)
		var offset := Vector3(rng.randf_range(-0.10, 0.10), height * 0.5, rng.randf_range(-0.10, 0.10))
		var basis := Basis().scaled(Vector3(1.0, height, 1.0)).rotated(Vector3.UP, rng.randf_range(0.0, TAU))
		basis = basis.rotated(Vector3.FORWARD, rng.randf_range(-0.25, 0.25))
		grass_batch_transforms.append(Transform3D(basis, pos + offset))

func _add_small_flower(pos: Vector3) -> void:
	var flower_scale := rng.randf_range(0.85, 1.15)
	flower_stem_transforms.append(Transform3D(Basis(), pos + Vector3(0, 0.16, 0)))
	flower_head_transforms.append(Transform3D(Basis().scaled(Vector3.ONE * flower_scale), pos + Vector3(0, 0.36, 0)))
	flower_head_colors.append([Color(0.95,0.82,0.44), Color(0.91,0.54,0.66), Color(0.85,0.89,0.82)][rng.randi_range(0, 2)])

func _flush_decorative_multimeshes() -> void:
	if not grass_batch_transforms.is_empty():
		var grass_mesh := BoxMesh.new()
		grass_mesh.size = Vector3(0.045, 1.0, 0.035)
		var grass_material := _new_graphics_material()
		grass_material.albedo_color = Color(0.19, 0.42, 0.17)
		grass_material.roughness = 0.96
		grass_mesh.material = grass_material
		var grass_multi := MultiMesh.new()
		grass_multi.transform_format = MultiMesh.TRANSFORM_3D
		grass_multi.mesh = grass_mesh
		grass_multi.instance_count = grass_batch_transforms.size()
		for i in range(grass_batch_transforms.size()):
			grass_multi.set_instance_transform(i, grass_batch_transforms[i])
		var grass_instance := MultiMeshInstance3D.new()
		grass_instance.name = "Батч травы"
		grass_instance.multimesh = grass_multi
		world_root.add_child(grass_instance)
	if not flower_stem_transforms.is_empty():
		var stem_mesh := CylinderMesh.new()
		stem_mesh.top_radius = 0.015
		stem_mesh.bottom_radius = 0.025
		stem_mesh.height = 0.32
		stem_mesh.radial_segments = 5
		var stem_material := _new_graphics_material()
		stem_material.albedo_color = Color(0.18, 0.36, 0.16)
		stem_material.roughness = 0.95
		stem_mesh.material = stem_material
		var stems := MultiMesh.new()
		stems.transform_format = MultiMesh.TRANSFORM_3D
		stems.mesh = stem_mesh
		stems.instance_count = flower_stem_transforms.size()
		for i in range(flower_stem_transforms.size()):
			stems.set_instance_transform(i, flower_stem_transforms[i])
		var stem_instance := MultiMeshInstance3D.new()
		stem_instance.name = "Батч стеблей"
		stem_instance.multimesh = stems
		world_root.add_child(stem_instance)
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.11
		head_mesh.height = 0.11
		head_mesh.radial_segments = 6
		head_mesh.rings = 3
		var head_material := _new_graphics_material()
		head_material.vertex_color_use_as_albedo = true
		head_material.roughness = 0.9
		head_mesh.material = head_material
		var heads := MultiMesh.new()
		heads.transform_format = MultiMesh.TRANSFORM_3D
		heads.use_colors = true
		heads.mesh = head_mesh
		heads.instance_count = flower_head_transforms.size()
		for i in range(flower_head_transforms.size()):
			heads.set_instance_transform(i, flower_head_transforms[i])
			heads.set_instance_color(i, flower_head_colors[i])
		var head_instance := MultiMeshInstance3D.new()
		head_instance.name = "Батч цветков"
		head_instance.multimesh = heads
		world_root.add_child(head_instance)


func _add_small_bush(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Собираемый ягодный куст"
	body.position = pos
	body.set_meta("resource_kind", "berries")
	body.set_meta("depleted", false)
	body.set_meta("charges", 6)
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var bush_scale := rng.randf_range(0.48, 0.72)
	if graphics_quality == "low" or not _add_nature_asset_to_parent(visual, "q-stylized-nature-bush-common", Vector3.ZERO, bush_scale, rng.randf_range(0.0, TAU)):
		for i in range(1 if graphics_quality == "low" else 3):
			var leaf := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = rng.randf_range(0.2, 0.32)
			mesh.height = mesh.radius * 1.35
			var mat := _new_graphics_material()
			mat.albedo_color = Color(0.12, rng.randf_range(0.28, 0.42), 0.15)
			mesh.material = mat
			leaf.mesh = mesh
			leaf.position = Vector3(rng.randf_range(-0.22, 0.22), mesh.radius * 0.7, rng.randf_range(-0.22, 0.22))
			visual.add_child(leaf)
	for i in range(2 if graphics_quality == "low" else 5):
		var berry := MeshInstance3D.new()
		var berry_mesh := SphereMesh.new()
		berry_mesh.radius = 0.065
		var berry_material := _new_graphics_material()
		berry_material.albedo_color = Color(0.83, 0.12, 0.18)
		berry_mesh.material = berry_material
		berry.mesh = berry_mesh
		berry.position = Vector3(rng.randf_range(-0.30, 0.30), rng.randf_range(0.22, 0.52), rng.randf_range(-0.30, 0.30))
		visual.add_child(berry)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.76
	collision.shape = shape
	collision.position.y = 0.45
	body.add_child(collision)
	world_root.add_child(body)
	resource_nodes.append(body)

func _add_decorative_rock(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Собираемый каменный участок"
	body.position = pos
	body.set_meta("resource_kind", "stone")
	body.set_meta("depleted", false)
	body.set_meta("charges", 7)
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var rock_scale := rng.randf_range(0.28, 0.58)
	if graphics_quality == "low" or not _add_nature_asset_to_parent(visual, "q-stylized-nature-rock-medium-1", Vector3.ZERO, rock_scale, rng.randf_range(0.0, TAU)):
		var fallback := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.55
		mesh.height = 0.75
		var material := _new_graphics_material()
		material.albedo_color = Color(0.42, 0.45, 0.48)
		mesh.material = material
		fallback.mesh = mesh
		fallback.position.y = 0.28
		visual.add_child(fallback)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.78
	collision.shape = shape
	collision.position.y = 0.32
	body.add_child(collision)
	world_root.add_child(body)
	resource_nodes.append(body)

func _add_small_flower(pos: Vector3) -> void:
	var stem := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.015
	sm.bottom_radius = 0.025
	sm.height = 0.32
	var smat := _new_graphics_material()
	smat.albedo_color = Color(0.18,0.36,0.16)
	sm.material = smat
	stem.mesh = sm
	stem.position = pos+Vector3(0,0.16,0)
	stem.set_meta("graphics_detail_level", 2)
	world_root.add_child(stem)
	var head := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.11
	fm.height = 0.11
	var fmat := _new_graphics_material()
	fmat.albedo_color = [Color(0.95,0.82,0.44),Color(0.91,0.54,0.66),Color(0.85,0.89,0.82)][rng.randi_range(0,2)]
	fm.material = fmat
	head.mesh = fm
	head.position = pos+Vector3(0,0.36,0)
	head.set_meta("graphics_detail_level", 2)
	world_root.add_child(head)

func _spawn_pickup_sparks(pos: Vector3, tint: Color) -> void:
	for i in range(7):
		var spark := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.055
		mesh.height = 0.11
		var mat := _new_graphics_material()
		mat.albedo_color = tint
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 0.8
		mesh.material = mat
		spark.mesh = mesh
		spark.position = pos
		world_root.add_child(spark)
		var target := pos+Vector3(rng.randf_range(-0.65,0.65),rng.randf_range(0.4,1.1),rng.randf_range(-0.65,0.65))
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark,"position",target,0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark,"scale",Vector3.ZERO,0.55)
		tween.chain().tween_callback(spark.queue_free)

func _toggle_quest_details() -> void:
	quest_expanded = not quest_expanded
	if is_instance_valid(quest_card):
		quest_card.offset_bottom = 188 if quest_expanded else (126 if expedition_active else 110)
	if is_instance_valid(story_label):
		story_label.visible = quest_expanded
	if is_instance_valid(quest_toggle_button):
		quest_toggle_button.text = "СВЕРНУТЬ" if quest_expanded else "ИНФО"

func _register_resource_node(node: Node3D) -> void:
	if is_instance_valid(node) and not resource_nodes.has(node):
		resource_nodes.append(node)

func _is_near_main_build_plot(point: Vector3, padding: float = 2.5) -> bool:
	for plot in MAIN_BUILD_PLOT_POINTS:
		if Vector2(point.x, point.z).distance_to(plot) <= padding:
			return true
	return false

func _is_resource_spot_clear(point: Vector3, min_distance: float = 2.0) -> bool:
	for node in resource_nodes:
		if not is_instance_valid(node):
			continue
		if Vector2(node.global_position.x, node.global_position.z).distance_to(Vector2(point.x, point.z)) < min_distance:
			return false
	return true

func _add_main_build_plot_markers() -> void:
	var floors: Array[Transform3D] = []
	var corners: Array[Transform3D] = []
	var strips: Array[Transform3D] = []
	var size := 3.5
	var half := size * 0.5
	for plot in MAIN_BUILD_PLOT_POINTS:
		var center := Vector3(plot.x, 0.0, plot.y)
		floors.append(Transform3D(Basis(), center + Vector3(0.0, 0.045, 0.0)))
		for corner_x in [-half, half]:
			for corner_z in [-half, half]:
				corners.append(Transform3D(Basis(), center + Vector3(corner_x, 0.14, corner_z)))
		strips.append(Transform3D(Basis().scaled(Vector3(size, 0.085, 0.12)), center + Vector3(0.0, 0.09, -half)))
		strips.append(Transform3D(Basis().scaled(Vector3(size, 0.085, 0.12)), center + Vector3(0.0, 0.09, half)))
		strips.append(Transform3D(Basis().scaled(Vector3(0.12, 0.085, size)), center + Vector3(-half, 0.09, 0.0)))
		strips.append(Transform3D(Basis().scaled(Vector3(0.12, 0.085, size)), center + Vector3(half, 0.09, 0.0)))
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(size - 0.20, 0.035, size - 0.20)
	var floor_material := _new_graphics_material()
	floor_material.albedo_color = Color(0.66, 0.61, 0.49, 0.94)
	floor_material.roughness = 0.94
	var paving_texture := load("res://assets/textures/stone_blocks.svg") as Texture2D
	if paving_texture != null:
		floor_material.albedo_texture = paving_texture
		floor_material.uv1_triplanar = true
		floor_material.uv1_scale = Vector3(0.32, 0.32, 0.32)
	_add_multimesh_batch(world_root, floor_mesh, floor_material, floors, "Площадки строительства")
	var corner_mesh := BoxMesh.new()
	corner_mesh.size = Vector3(0.18, 0.18, 0.18)
	var border_material := _new_graphics_material()
	border_material.albedo_color = Color(0.77, 0.67, 0.43, 0.96)
	border_material.metallic = 0.38
	border_material.roughness = 0.60
	_add_multimesh_batch(world_root, corner_mesh, border_material, corners, "Угловые маркеры площадок")
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3.ONE
	_add_multimesh_batch(world_root, strip_mesh, border_material, strips, "Рамки площадок")

func _add_multimesh_batch(parent: Node3D, mesh: Mesh, material: Material, transforms: Array[Transform3D], node_name: String) -> void:
	if transforms.is_empty():
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	instance.material_override = material
	parent.add_child(instance)


func _update_resource_regen() -> void:
	for node in resource_nodes:
		if not is_instance_valid(node) or not node.get_meta("depleted",false):
			continue
		if play_time >= float(node.get_meta("depleted_until",0.0)):
			node.set_meta("depleted",false)
			var kind := str(node.get_meta("resource_kind", ""))
			var restored_charges := 8 if kind == "forest" else (6 if kind == "berries" else (7 if kind == "stone" else (5 if kind == "iron" else 3)))
			node.set_meta("charges", restored_charges)
			var visual := node.get_node_or_null("Visual")
			if visual != null: visual.visible = true
			_spawn_feedback(node.global_position+Vector3.UP*1.7,"ВОССТАНОВЛЕНО",Color(0.66,0.92,0.74))

func _advance_day() -> void:
	day += 1
	coins += 2
	# Regular building production is handled by UnrealSystems; daily production is not duplicated here.
	food -= workers
	var shortage := food < 0
	if shortage:
		food = 0
		morale = maxi(0,morale-12)
		if morale <= 20 and workers > 1:
			workers -= 1
			_show_message("Житель покинул остров из-за нехватки еды.")
		else:
			_show_message("Не хватает еды! Настроение жителей падает.")
	else:
		morale = mini(100,morale+3)
	if market_built: morale = mini(100,morale+2)
	if day % 4 == 0:
		food += 2
		if not shortage: _show_message("На берег выбросило припасы: +2 еды.")
	if day % 5 == 0:
		crystals += 1
		if not shortage: _show_message("После шторма найден кристалл: +1.")
	if not shortage and (sawmill_built or farm_built or quarry_built):
		_show_message("День %d: производство завершено. Жители потребили %d еды." % [day,workers])
	match day:
		2:
			_show_message("Из-под обломков ратуши найден дневник смотрителя: «Маяк погас не сам. Кто-то увёз сердечник...»")
		4:
			_show_message("На стене старого дома обнаружена карта подземного склада. На ней отмечена торговая пристань.")
		7:
			_show_message("Ночью в тумане вспыхнул далёкий огонь. Возможно, на соседнем берегу тоже кто-то выжил.")
		10:
			_show_message("В дневнике последняя запись: «Когда маяк загорится вновь, море ответит».")
		12:
			_show_message("Глава IV • За горизонтом. Сигнал маяка привлёк торговое судно. Капитан предлагает наладить постоянную торговлю.")
		15:
			_show_message("Рыбаки нашли обломок карты: на дальних островах есть залежи редкой руды и старые поселения.")
		20:
			_show_message("Глава V • Архипелаг надежды. Теперь задача — превратить остров в процветающий портовый город.")
		25:
			_show_message("К острову прибывают первые переселенцы. Развивайте жильё, ремесло, рыболовство и торговлю.")
		28:
			_show_message("Глава VI • РУДНЫЙ ПЕРЕВАЛ. Картографы отмечают железные жилы на соседних берегах. Не забывайте осваивать маленькие острова.")
		32:
			_show_message("Кузнец предлагает новый договор: железо можно превращать в монеты, но для работы кузницы нужен постоянный запас руды.")
		38:
			_show_message("На горизонте замечен караванный корабль. Торговая пристань теперь связывает поселение с дальними рынками.")
		42:
			_show_message("Глава V • Карта морей. Капитан просит провиант и древесину для первого дальнего рейса. В меню «Флот» доступны три маршрута.")
		48:
			_show_message("С картой экспедиции найден старый маячный журнал. В нём указаны координаты башни, которую можно восстановить.")
		55:
			_show_message("Из дальнего плавания вернулись вести о других поселениях. Теперь остров может стать настоящим центром архипелага.")
		60:
			_show_message("Глава VII • Второе дыхание. Маячный сигнал услышан на дальних берегах. Старый чертёж верфи найден в портовом архиве.")
		68:
			_show_message("Картографы описали звёздный маршрут через северные рифы. Обсерватория позволит безопасно прокладывать путь.")
		76:
			_show_message("На остров прибывают семьи с детьми. Лекарственный сад поможет поселению расти без потери здоровья и настроения.")

	_update_quest()
	_update_ui()
	_play_sfx("new_day")
	_save_game(false)
	if lighthouse_built and not game_won:
		game_won = true
		_show_victory()

func _has_building(kind: String) -> bool:
	return is_instance_valid(UnrealSystems) and UnrealSystems.has_method("has_building_kind") and bool(UnrealSystems.call("has_building_kind", kind))

func _update_quest() -> void:
	if not sawmill_built:
		current_objective = "ЦЕЛЬ: восстановите лесопилку и запустите производство дерева."
	elif not farm_built:
		current_objective = "ЦЕЛЬ: постройте ферму, чтобы обеспечить жителей едой."
	elif not house_built:
		current_objective = "ЦЕЛЬ: постройте жилой дом и увеличьте население."
	elif not quarry_built:
		current_objective = "ЦЕЛЬ: восстановите каменоломню."
	elif not mine_built:
		current_objective = "ЦЕЛЬ: найдите железную жилу и постройте рудник."
	elif not forge_built:
		current_objective = "ЦЕЛЬ: добудьте железо и постройте кузницу."
	elif not market_built:
		current_objective = "ЦЕЛЬ: соберите кристаллы и постройте торговую пристань."
	elif expedition_count < 1:
		current_objective = "ЦЕЛЬ: отправьте первую морскую экспедицию и откройте карту архипелага."
	elif not lighthouse_built:
		current_objective = "ЦЕЛЬ: восстановите маяк и верните свет кораблям."
	elif not _has_building("shipyard"):
		current_objective = "ГЛАВА II: постройте верфь, чтобы отправлять корабли к дальним землям."
	elif not _has_building("observatory"):
		current_objective = "ГЛАВА II: возведите обсерваторию и изучите звёздные маршруты."
	elif not _has_building("herbal_garden"):
		current_objective = "ГЛАВА II: разбейте лекарственный сад для новых жителей."
	else:
		current_objective = "АРХИПЕЛАГ ВОЗРОЖДЁН. Открыты дальние экспедиции и освоение трёх новых земель."
	if is_instance_valid(quest_label):
		quest_label.text = current_objective
	if is_instance_valid(story_label):
		if not sawmill_built:
			story_label.text = "ГЛАВА I • ПОСЛЕДНИЙ ОГОНЬ\nВ руинах ещё тлеют угли. На каменной плите найден знак маяка — остров когда-то был сердцем торгового пути."
		elif not house_built:
			story_label.text = "ГЛАВА I • НОВЫЙ ПРИЮТ\nВыжившие укрываются в развалинах. Дом станет первым доказательством, что поселение может жить не только ради выживания."
		elif not quarry_built:
			story_label.text = "ГЛАВА II • СЛЕДЫ ПРОШЛОГО\nПод слоем мха обнаружены каменные блоки старого порта. Карьер даст материал для восстановления причалов."
		elif not mine_built:
			story_label.text = "ГЛАВА III • ЖИЛА ПОД ЗЕМЛЁЙ\nВ скалах обнаружены железные прожилки. На старой карте отмечены штольни, ведущие к руде."
		elif not forge_built:
			story_label.text = "ГЛАВА III • ОГОНЬ И МЕТАЛЛ\nКузнец узнаёт клеймо на найденном слитке. Оно принадлежит мастерской, которая снабжала весь архипелаг."
		elif not market_built:
			story_label.text = "ГЛАВА IV • ПОРТ ПАМЯТИ\nКристаллы нужны не только для торговли: они питали маячный линзовый механизм. Пристань снова свяжет острова."
		elif expedition_count < 1:
			story_label.text = "ГЛАВА V • КАРТА МОРЕЙ\nКапитан узнаёт очертания бухт на потрёпанном листе. Первое плавание должно подтвердить, что за туманом есть другие выжившие."
		elif not lighthouse_built:
			story_label.text = "ГЛАВА VI • СИГНАЛ\nНа борту вернувшегося судна найден журнал смотрителя. Маяк погас во время шторма, когда его сердечник увезли на север."
		elif not _has_building("shipyard"):
			story_label.text = "ГЛАВА VII • ВТОРОЕ ДЫХАНИЕ\nСвет маяка ответили огоньки далёких берегов. Для дальних маршрутов нужна настоящая верфь — с сухим доком и подъёмным краном."
		elif not _has_building("observatory"):
			story_label.text = "ГЛАВА VII • ЗВЁЗДНЫЙ КОМПАС\nВ старой башне обнаружены записи астронома. Обсерватория поможет находить безопасные пути между рифами."
		elif not _has_building("herbal_garden"):
			story_label.text = "ГЛАВА VIII • САД НАД МОРЕМ\nК острову прибывают новые семьи. Лекарственный сад станет местом отдыха, даст пищу и вернёт людям надежду."
		else:
			story_label.text = "ЭПИЛОГ • ОСКОЛКИ СОБРАНЫ\nМаяк горит, верфь принимает корабли, звёздная карта открыта. Архипелаг снова стал домом, а не цепью пустых островов."

func _make_overlay(title: String) -> Dictionary:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015,0.035,0.045,0.95)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(450, 300)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.026, 0.073, 0.083, 0.985)
	style.border_color = Color(0.72, 0.60, 0.38, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0.0, 0.015, 0.025, 0.72)
	style.shadow_size = 12
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 14
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var crest := Label.new()
	crest.text = "◆     ОСКОЛКИ МИРА     ◆"
	crest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crest.add_theme_font_size_override("font_size", 8)
	crest.add_theme_color_override("font_color", Color(0.66, 0.76, 0.68))
	column.add_child(crest)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color(0.98, 0.84, 0.56))
	heading.add_theme_color_override("font_outline_color", Color(0.08, 0.11, 0.11, 1.0))
	heading.add_theme_constant_override("outline_size", 2)
	column.add_child(heading)
	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(220, 2)
	divider.color = Color(0.65, 0.51, 0.30, 0.9)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(divider)
	return {"overlay":overlay,"column":column,"panel":panel}

func _menu_button(parent: Node, title: String, callback: Callable, size := Vector2(300, 44)) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.96, 0.93, 0.82))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.68))
	button.add_theme_color_override("font_pressed_color", Color(0.82, 0.90, 0.81))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.075, 0.17, 0.18, 0.98)
	normal.border_color = Color(0.38, 0.63, 0.56, 0.94)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(11)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.13, 0.27, 0.26, 1.0)
	hover.border_color = Color(0.84, 0.69, 0.43, 0.98)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.21, 0.34, 0.29, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.055, 0.09, 0.095, 0.8)
	disabled.border_color = Color(0.25, 0.32, 0.30, 0.7)
	button.add_theme_stylebox_override("disabled", disabled)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _show_main_menu() -> void:
	if is_instance_valid(main_menu_overlay): main_menu_overlay.queue_free()
	var ui := _make_overlay("ОСКОЛКИ МИРА")
	main_menu_overlay = ui.overlay
	var column: VBoxContainer = ui.column
	var subtitle := Label.new()
	subtitle.text = "ВОССТАНОВИТЕ АРХИПЕЛАГ  •  ВЕРСИЯ " + GAME_VERSION
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color",Color(0.78,0.84,0.78))
	column.add_child(subtitle)
	var continue_button := _menu_button(column,"Продолжить",Callable(self,"_continue_game"))
	continue_button.disabled = not _has_save()
	_menu_button(column,"Новая игра",Callable(self,"_start_new_game"))
	_menu_button(column,"Настройки",Callable(self,"_open_settings_from_menu"))
	game_started = false
	paused = true

func _start_new_game() -> void:
	wood = STARTING_WOOD
	stone = 0
	iron = 0
	food = STARTING_FOOD
	crystals = 0
	workers = 3
	worker_capacity = 5
	morale = 75
	day = 1
	day_clock = 0.0
	play_time = 0.0
	game_won = false
	sawmill_built = false
	farm_built = false
	house_built = false
	quarry_built = false
	mine_built = false
	forge_built = false
	market_built = false
	lighthouse_built = false
	saved_buildings.clear()
	expedition_active = false
	expedition_kind = ""
	expedition_remaining = 0.0
	expedition_duration = 0.0
	expedition_reward.clear()
	expedition_count = 0
	territory_east_owned = false
	territory_quiet_owned = false
	territory_north_owned = false
	if is_instance_valid(expedition_ship_root):
		expedition_ship_root.queue_free()
	expedition_ship_root = null
	_rebuild_world()
	if is_instance_valid(main_menu_overlay):
		main_menu_overlay.queue_free()
		main_menu_overlay = null
	game_started = true
	paused = false
	_update_quest()
	_update_ui()
	_show_message("Вы прибыли на остров. Соберите первые ресурсы и восстановите поселение.")
	_save_game(false)
	call_deferred("_open_tutorial_if_needed")

func _continue_game() -> void:
	if not _load_game():
		_start_new_game()
		return
	_rebuild_world()
	if expedition_active:
		_spawn_expedition_ship()
	if is_instance_valid(main_menu_overlay):
		main_menu_overlay.queue_free()
		main_menu_overlay = null
	game_started = true
	paused = false
	_update_quest()
	_update_ui()
	_show_message("Сохранение загружено. Продолжайте развитие острова.")
	call_deferred("_open_tutorial_if_needed")

func _rebuild_world() -> void:
	if is_instance_valid(world_root): world_root.queue_free()
	expedition_ship_root = null
	sun_light = null
	world_environment = null
	for child in get_children():
		if child is DirectionalLight3D or child is WorldEnvironment:
			child.queue_free()
	water_surface = null
	water_shader_material = null
	water_simple_material = null
	resource_nodes.clear()
	graphics_materials.clear()
	_build_world()
	_add_world_detail()
	_apply_graphics_settings()

func _open_pause_menu() -> void:
	if paused or not game_started: return
	paused = true
	var ui := _make_overlay("ПАУЗА")
	pause_overlay = ui.overlay
	var column: VBoxContainer = ui.column
	_menu_button(column,"Продолжить",Callable(self,"_close_pause_menu"))
	_menu_button(column,"Сохранить игру",Callable(self,"_manual_save"))
	_menu_button(column,"Обучение",Callable(self,"_open_tutorial"))
	_menu_button(column,"Настройки",Callable(self,"_open_settings_from_pause"))
	_menu_button(column,"В главное меню",Callable(self,"_return_to_menu"))

func _close_pause_menu() -> void:
	if is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
		pause_overlay = null
	paused = false

func _open_build_menu() -> void:
	if paused or not game_started:
		return
	if is_instance_valid(UnrealSystems):
		UnrealSystems.open_catalog()
func _close_build_menu() -> void:
	if is_instance_valid(build_menu_overlay):
		build_menu_overlay.queue_free()
		build_menu_overlay = null

func _building_exists(kind: String) -> bool:
	match kind:
		"sawmill": return sawmill_built
		"farm": return farm_built
		"house": return house_built
		"quarry": return quarry_built
		"market": return market_built
		"lighthouse": return lighthouse_built
	return false

func _can_afford(kind: String) -> bool:
	var cost: Dictionary = BUILD_COSTS[kind]
	return wood >= int(cost.get("wood",0)) and stone >= int(cost.get("stone",0)) and crystals >= int(cost.get("crystals",0))

func _try_build(kind: String) -> void:
	if paused or _building_exists(kind): return
	if not _can_afford(kind):
		_show_message("Недостаточно ресурсов для постройки.")
		_play_sfx("deny")
		return
	var cost: Dictionary = BUILD_COSTS[kind]
	wood -= int(cost.get("wood",0))
	stone -= int(cost.get("stone",0))
	crystals -= int(cost.get("crystals",0))
	match kind:
		"sawmill": sawmill_built = true
		"farm": farm_built = true
		"house":
			house_built = true
			worker_capacity += 2
			workers = mini(worker_capacity,workers+1)
		"quarry": quarry_built = true
		"market": market_built = true
		"lighthouse": lighthouse_built = true
	_spawn_building(kind)
	_spawn_feedback(_building_position(kind)+Vector3.UP*2.0,"ПОСТРОЕНО!",Color(1.0,0.84,0.48))
	_show_message(BUILD_NAMES[kind]+" построена.")
	_play_sfx("build")
	_close_build_menu()
	_update_quest()
	_update_ui()
	if lighthouse_built:
		game_won = true
		_show_victory()
	_save_game(false)

func _building_position(kind: String) -> Vector3:
	match kind:
		"sawmill": return Vector3(-1.0,0.2,-1.8)
		"farm": return Vector3(3.4,0.2,2.5)
		"house": return Vector3(-3.3,0.2,0.2)
		"quarry": return Vector3(4.5,0.2,-4.4)
		"market": return Vector3(-5.1,0.2,3.7)
		"lighthouse": return Vector3(6.7,0.2,3.1)
	return Vector3.ZERO

func _model_part(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := _new_graphics_material()
	mat.albedo_color = color
	mat.roughness = 0.85
	mesh.material = mat
	part.mesh = mesh
	part.position = pos
	parent.add_child(part)
	return part

func _spawn_building(kind: String) -> void:
	var root := Node3D.new()
	root.name = BUILD_NAMES[kind]
	root.position = _building_position(kind)
	world_root.add_child(root)
	var wood_mat := Color(0.40,0.24,0.13)
	var dark_mat := Color(0.24,0.15,0.09)
	var roof_mat := Color(0.30,0.23,0.17)
	var stone_mat := Color(0.43,0.45,0.44)
	match kind:
		"sawmill":
			_model_part(root,Vector3(0,0.15,0),Vector3(2.25,0.25,1.8),dark_mat)
			_model_part(root,Vector3(0,0.9,0),Vector3(1.75,1.25,1.35),wood_mat)
			var roof := _model_part(root,Vector3(0,1.6,0),Vector3(2.05,0.18,1.7),roof_mat)
			roof.rotation.z = -0.08
			for i in range(3):
				var log := MeshInstance3D.new()
				var mesh := CylinderMesh.new()
				mesh.top_radius = 0.10
				mesh.bottom_radius = 0.11
				mesh.height = 0.95
				var mat := _new_graphics_material()
				mat.albedo_color = Color(0.47,0.29,0.15)
				mesh.material = mat
				log.mesh = mesh
				log.position = Vector3(-0.4+i*0.4,0.25,1.0)
				log.rotation.x = PI/2
				root.add_child(log)
		"farm":
			_model_part(root,Vector3(0,0.10,0),Vector3(2.7,0.15,2.3),Color(0.35,0.28,0.17))
			for row in range(3):
				for col in range(4):
					_model_part(root,Vector3(-0.9+col*0.58,0.35,-0.7+row*0.55),Vector3(0.11,0.45,0.11),Color(0.38,0.62,0.23))
		"house":
			_model_part(root,Vector3(0,0.15,0),Vector3(2.2,0.22,1.9),stone_mat)
			_model_part(root,Vector3(0,0.95,0),Vector3(1.9,1.35,1.55),wood_mat)
			var r1 := _model_part(root,Vector3(-0.43,1.72,0),Vector3(1.2,0.18,1.75),roof_mat)
			r1.rotation.z = -0.48
			var r2 := _model_part(root,Vector3(0.43,1.72,0),Vector3(1.2,0.18,1.75),roof_mat)
			r2.rotation.z = 0.48
			_model_part(root,Vector3(0,0.62,0.82),Vector3(0.4,0.8,0.1),dark_mat)
		"quarry":
			_model_part(root,Vector3(0,0.12,0),Vector3(2.7,0.18,2.2),stone_mat)
			for i in range(7):
				var pile := MeshInstance3D.new()
				var mesh := SphereMesh.new()
				mesh.radius = rng.randf_range(0.25,0.47)
				mesh.height = mesh.radius*1.3
				var mat := _new_graphics_material()
				mat.albedo_color = Color(0.39+rng.randf_range(0,0.08),0.42,0.44)
				mesh.material = mat
				pile.mesh = mesh
				pile.position = Vector3(rng.randf_range(-1,1),mesh.radius*0.65,rng.randf_range(-0.8,0.8))
				root.add_child(pile)
		"market":
			_model_part(root,Vector3(0,0.1,0),Vector3(2.5,0.18,2.0),dark_mat)
			_model_part(root,Vector3(0,0.9,0),Vector3(2.1,1.25,1.6),wood_mat)
			_model_part(root,Vector3(0,1.65,0),Vector3(2.55,0.18,2.1),Color(0.65,0.38,0.20))
			for x in [-0.8,0,0.8]:
				_model_part(root,Vector3(x,0.7,0.88),Vector3(0.1,1.1,0.1),dark_mat)
		"lighthouse":
			var tower := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.55
			mesh.bottom_radius = 0.9
			mesh.height = 4.5
			mesh.radial_segments = 10
			var mat := _new_graphics_material()
			mat.albedo_color = Color(0.82,0.76,0.63)
			mesh.material = mat
			tower.mesh = mesh
			tower.position = Vector3(0,2.45,0)
			root.add_child(tower)
			_model_part(root,Vector3(0,4.8,0),Vector3(1.4,0.2,1.4),dark_mat)
			var glow := OmniLight3D.new()
			glow.position = Vector3(0,5.1,0)
			glow.light_color = Color(0.55,0.85,1.0)
			glow.light_energy = 2.0
			glow.omni_range = 12.0
			root.add_child(glow)

func _get_expedition_missions() -> Dictionary:
	return {
		"coast": {
			"title": "Картографическая разведка",
			"description": "Исследовать ближайшие бухты и старые причалы. Небольшой риск, надёжный запас камня.",
			"food": 8, "wood": 6, "duration": 75.0,
			"reward": {"stone": 12, "coins": 14}
		},
		"wreck": {
			"title": "Затонувший караван",
			"description": "Поднять металлические слитки с кораблекрушения. Нужна подготовленная команда.",
			"food": 12, "wood": 10, "duration": 125.0,
			"reward": {"iron": 10, "coins": 20}
		},
		"reef": {
			"title": "Кристальный риф",
			"description": "Дальний рейс к сияющим скалам. Самая дорогая экспедиция, но редкие кристаллы стоят риска.",
			"food": 18, "wood": 14, "duration": 180.0,
			"reward": {"crystals": 3, "coins": 30}
		},
		"far_isles": {
			"title": "За дальним горизонтом",
			"description": "Долгий поход к забытым поселениям. Верфь ускоряет подготовку судна, а груз богат железом и кристаллами.",
			"food": 26, "wood": 22, "duration": 240.0,
			"reward": {"iron": 14, "crystals": 4, "coins": 55}
		}
	}

func _open_expedition_menu() -> void:
	if paused or not game_started:
		return
	if not market_built:
		_show_message("Для дальних рейсов сначала постройте пристань. Она станет базой морских экспедиций.")
		_play_sfx("deny")
		return
	paused = true
	var ui := _make_overlay("МОРСКИЕ ЭКСПЕДИЦИИ")
	expedition_overlay = ui.overlay
	ui.panel.custom_minimum_size = Vector2(500, 450)
	var column: VBoxContainer = ui.column
	var intro := Label.new()
	intro.text = "Снаряжайте корабль провиантом и древесиной. Команда вернётся с добычей автоматически."
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 11)
	intro.add_theme_color_override("font_color", Color(0.74, 0.86, 0.84))
	column.add_child(intro)
	if expedition_active:
		var mission: Dictionary = _get_expedition_missions().get(expedition_kind, {})
		var active_title := Label.new()
		active_title.text = "В МОРЕ: " + str(mission.get("title", "Экспедиция"))
		active_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		active_title.add_theme_font_size_override("font_size", 16)
		active_title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
		column.add_child(active_title)
		var remaining_label := Label.new()
		remaining_label.text = "До возвращения: %s" % _format_time(expedition_remaining)
		remaining_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		remaining_label.add_theme_font_size_override("font_size", 14)
		column.add_child(remaining_label)
		var progress := ProgressBar.new()
		progress.min_value = 0.0
		progress.max_value = maxf(1.0, expedition_duration)
		progress.value = maxf(0.0, expedition_duration - expedition_remaining)
		progress.show_percentage = false
		progress.custom_minimum_size = Vector2(300, 14)
		column.add_child(progress)
		var reward_label := Label.new()
		reward_label.text = "Ожидаемая добыча: " + _format_resource_reward(expedition_reward)
		reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reward_label.add_theme_color_override("font_color", Color(0.73, 0.87, 0.88))
		column.add_child(reward_label)
		var note := Label.new()
		note.text = "Корабль уже покинул гавань. Пока рейс продолжается, время идёт в обычном режиме."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_font_size_override("font_size", 10)
		column.add_child(note)
	else:
		var mission_scroll := ScrollContainer.new()
		mission_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mission_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column.add_child(mission_scroll)
		var mission_list := VBoxContainer.new()
		mission_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mission_list.add_theme_constant_override("separation", 7)
		mission_scroll.add_child(mission_list)
		var missions := _get_expedition_missions()
		var mission_keys := ["coast", "wreck", "reef"]
		if is_instance_valid(UnrealSystems) and UnrealSystems.has_method("has_building_kind") and UnrealSystems.has_building_kind("shipyard"):
			mission_keys.append("far_isles")
		for key in mission_keys:
			var mission: Dictionary = missions[key]
			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(0, 88)
			var card_style := StyleBoxFlat.new()
			card_style.bg_color = Color(0.06, 0.14, 0.16, 0.98)
			card_style.border_color = Color(0.29, 0.53, 0.54, 0.84)
			card_style.set_border_width_all(1)
			card_style.set_corner_radius_all(10)
			card.add_theme_stylebox_override("panel", card_style)
			mission_list.add_child(card)
			var card_column := VBoxContainer.new()
			card_column.add_theme_constant_override("separation", 2)
			card.add_child(card_column)
			var title := Label.new()
			title.text = str(mission.title)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title.add_theme_font_size_override("font_size", 13)
			title.add_theme_color_override("font_color", Color(0.94, 0.82, 0.58))
			card_column.add_child(title)
			var details := Label.new()
			details.text = str(mission.description)
			details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			details.add_theme_font_size_override("font_size", 9)
			details.add_theme_color_override("font_color", Color(0.80, 0.87, 0.83))
			card_column.add_child(details)
			var cost := Label.new()
			cost.text = "Провиант %d • Дерево %d • %s • Награда: %s" % [int(mission.food), int(mission.wood), _format_time(float(mission.duration)), _format_resource_reward(mission.reward)]
			cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cost.add_theme_font_size_override("font_size", 9)
			cost.add_theme_color_override("font_color", Color(0.73, 0.84, 0.86))
			card_column.add_child(cost)
			var send := Button.new()
			send.text = "Снарядить корабль"
			send.custom_minimum_size = Vector2(0, 30)
			send.focus_mode = Control.FOCUS_NONE
			send.add_theme_font_size_override("font_size", 10)
			send.pressed.connect(Callable(self, "_start_expedition").bind(key))
			card_column.add_child(send)
	_menu_button(column, "ВЕРНУТЬСЯ В ПОСЕЛЕНИЕ", Callable(self, "_close_expedition_menu"), Vector2(300, 38))

func _close_expedition_menu() -> void:
	if is_instance_valid(expedition_overlay):
		expedition_overlay.queue_free()
		expedition_overlay = null
	paused = false
	_update_expedition_hud()

func _start_expedition(kind: String) -> void:
	if expedition_active:
		_show_message("Корабль уже находится в море. Дождитесь его возвращения.")
		return
	var missions := _get_expedition_missions()
	if kind == "far_isles" and (not is_instance_valid(UnrealSystems) or not UnrealSystems.has_method("has_building_kind") or not UnrealSystems.has_building_kind("shipyard")):
		_show_message("Для дальнего похода сначала постройте верфь.")
		return
	if not missions.has(kind):
		return
	var mission: Dictionary = missions[kind]
	var food_cost := int(mission.food)
	var wood_cost := int(mission.wood)
	if food < food_cost or wood < wood_cost:
		_show_message("Не хватает припасов. Нужно %d провианта и %d древесины." % [food_cost, wood_cost])
		_play_sfx("deny")
		return
	food -= food_cost
	wood -= wood_cost
	expedition_active = true
	expedition_kind = kind
	expedition_duration = float(mission.duration)
	if is_instance_valid(UnrealSystems) and UnrealSystems.has_method("has_building_kind") and UnrealSystems.has_building_kind("shipyard"):
		expedition_duration *= 0.8
	expedition_remaining = expedition_duration
	var mission_rewards: Dictionary = mission.get("reward", {})
	expedition_reward = mission_rewards.duplicate(true)
	expedition_save_clock = 0.0
	_close_expedition_menu()
	_spawn_expedition_ship()
	_update_ui()
	_show_message("Экспедиция «%s» вышла из гавани. Корабль вернётся через %s." % [str(mission.title), _format_time(expedition_remaining)])
	_play_sfx("build")
	_save_game(false)

func _complete_expedition() -> void:
	if not expedition_active:
		return
	var mission: Dictionary = _get_expedition_missions().get(expedition_kind, {})
	var mission_title := str(mission.get("title", "Экспедиция"))
	var gained: Dictionary = expedition_reward.duplicate(true)
	for key in gained.keys():
		var amount := int(gained[key])
		match str(key):
			"wood": wood += amount
			"stone": stone += amount
			"iron": iron += amount
			"food": food += amount
			"crystals": crystals += amount
			"coins": coins += amount
	expedition_active = false
	expedition_kind = ""
	expedition_remaining = 0.0
	expedition_duration = 0.0
	expedition_reward.clear()
	expedition_save_clock = 0.0
	expedition_count += 1
	_clear_expedition_ship()
	if expedition_count == 1:
		_show_message("Экспедиция вернулась! Вместе с грузом капитан привёз старую карту морских путей. Теперь архипелаг открыт для дальних рейсов.")
	else:
		_show_message("Экспедиция «%s» вернулась. Добыча доставлена: %s." % [mission_title, _format_resource_reward(gained)])
	_update_expedition_hud()
	_update_ui()
	_update_quest()
	_play_sfx("new_day")
	_save_game(false)

func _update_expedition_hud() -> void:
	if is_instance_valid(expedition_status_label):
		expedition_status_label.visible = expedition_active
		if expedition_active:
			var mission: Dictionary = _get_expedition_missions().get(expedition_kind, {})
			expedition_status_label.text = "ФЛОТ • %s • до возвращения %s" % [str(mission.get("title", "В море")), _format_time(expedition_remaining)]
	if is_instance_valid(quest_card):
		quest_card.offset_bottom = 188 if quest_expanded else (126 if expedition_active else 110)

func _format_time(seconds: float) -> String:
	var total := maxi(0, int(ceil(seconds)))
	return "%d:%02d" % [int(total / 60), total % 60]

func _format_resource_reward(reward: Dictionary) -> String:
	var parts: Array[String] = []
	var labels := {"wood":"древесины", "stone":"камня", "iron":"железа", "food":"провианта", "crystals":"кристаллов", "coins":"монет"}
	for key in reward.keys():
		parts.append("%d %s" % [int(reward[key]), str(labels.get(str(key), key))])
	var result := ""
	for part in parts:
		if not result.is_empty():
			result += ", "
		result += part
	return result

func _spawn_expedition_ship() -> void:
	if not is_instance_valid(world_root) or is_instance_valid(expedition_ship_root):
		return
	var ship := Node3D.new()
	ship.name = "Экспедиционный корабль"
	ship.position = Vector3(19.2, -2.05, -17.2)
	world_root.add_child(ship)
	expedition_ship_root = ship
	_add_ship_part(ship, Vector3(0.0, 0.0, 0.0), Vector3(2.8, 0.38, 0.92), Color(0.31, 0.18, 0.11), "wood")
	_add_ship_part(ship, Vector3(0.0, 0.22, -0.02), Vector3(2.48, 0.12, 0.78), Color(0.58, 0.37, 0.20), "wood")
	_add_ship_part(ship, Vector3(-0.02, 0.36, 0.0), Vector3(1.62, 0.20, 0.56), Color(0.46, 0.28, 0.16), "wood")
	_add_ship_part(ship, Vector3(0.0, 1.18, 0.0), Vector3(0.10, 1.78, 0.10), Color(0.29, 0.18, 0.11), "wood")
	_add_ship_part(ship, Vector3(-0.46, 1.10, 0.02), Vector3(0.82, 1.05, 0.045), Color(0.84, 0.79, 0.65), "canvas")
	_add_ship_part(ship, Vector3(0.48, 1.02, 0.02), Vector3(0.70, 0.86, 0.045), Color(0.79, 0.34, 0.24), "canvas")
	_add_ship_part(ship, Vector3(0.0, 2.10, 0.0), Vector3(0.58, 0.16, 0.05), Color(0.74, 0.26, 0.18), "canvas")
	_add_ship_part(ship, Vector3(0.0, 0.58, 0.30), Vector3(0.36, 0.28, 0.30), Color(0.54, 0.34, 0.20), "wood")
	_add_ship_part(ship, Vector3(-0.44, 0.48, -0.26), Vector3(0.36, 0.24, 0.30), Color(0.49, 0.31, 0.17), "wood")
	for x in [-1.12, 1.12]:
		_add_ship_part(ship, Vector3(x, 0.48, 0.0), Vector3(0.09, 0.22, 0.09), Color(0.27, 0.18, 0.11), "wood")
	var tween := create_tween().set_loops()
	tween.tween_property(ship, "position", Vector3(30.0, -2.05, -24.0), 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ship, "position", Vector3(19.2, -2.05, -17.2), 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _add_ship_part(parent: Node3D, position: Vector3, size: Vector3, color: Color, surface: String) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = position
	var material := _new_graphics_material()
	material.albedo_color = color
	var texture_path := "res://assets/textures/wood_planks.svg" if surface == "wood" else "res://assets/textures/market_canvas.svg"
	var texture := load(texture_path) as Texture2D
	if texture != null:
		material.albedo_texture = texture
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(0.4, 0.4, 0.4)
	part.material_override = material
	parent.add_child(part)

func _clear_expedition_ship() -> void:
	if is_instance_valid(expedition_ship_root):
		expedition_ship_root.queue_free()
	expedition_ship_root = null

func _open_trade_menu() -> void:
	if paused or not game_started: return
	if not market_built:
		_show_message("Сначала постройте торговую пристань.")
		_play_sfx("deny")
		return
	var ui := _make_overlay("ТОРГОВАЯ ПРИСТАНЬ")
	build_menu_overlay = ui.overlay
	ui.panel.custom_minimum_size = Vector2(480, 420)
	var column: VBoxContainer = ui.column
	var note := Label.new()
	note.text = "Обменивайте излишки ресурсов на монеты или материалы."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	column.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	_menu_button(grid,"10 еды → 5 дерева",Callable(self,"_trade").bind("food_wood"),Vector2(190,38))
	_menu_button(grid,"10 дерева → 5 камня",Callable(self,"_trade").bind("wood_stone"),Vector2(190,38))
	_menu_button(grid,"5 камня → 1 кристалл",Callable(self,"_trade").bind("stone_crystal"),Vector2(190,38))
	_menu_button(grid,"2 кристалла → 12 дерева",Callable(self,"_trade").bind("crystal_wood"),Vector2(190,38))
	_menu_button(grid,"10 еды → 4 монеты",Callable(self,"_trade").bind("food_coins"),Vector2(190,38))
	_menu_button(grid,"10 дерева → 6 монет",Callable(self,"_trade").bind("wood_coins"),Vector2(190,38))
	_menu_button(grid,"10 камня → 8 монет",Callable(self,"_trade").bind("stone_coins"),Vector2(190,38))
	_menu_button(grid,"5 железа → 15 монет",Callable(self,"_trade").bind("iron_coins"),Vector2(190,38))
	_menu_button(column,"Закрыть",Callable(self,"_close_build_menu"),Vector2(300,38))

func _trade(kind: String) -> void:
	match kind:
		"food_wood":
			if food < 10:
				_show_message("Нужно 10 еды.")
				return
			food -= 10
			wood += 5
		"wood_stone":
			if wood < 10:
				_show_message("Нужно 10 дерева.")
				return
			wood -= 10
			stone += 5
		"stone_crystal":
			if stone < 5:
				_show_message("Нужно 5 камня.")
				return
			stone -= 5
			crystals += 1
		"crystal_wood":
			if crystals < 2:
				_show_message("Нужно 2 кристалла.")
				return
			crystals -= 2
			wood += 12
		"food_coins":
			if food < 10:
				_show_message("Нужно 10 еды.")
				return
			food -= 10
			coins += 4
		"wood_coins":
			if wood < 10:
				_show_message("Нужно 10 дерева.")
				return
			wood -= 10
			coins += 6
		"stone_coins":
			if stone < 10:
				_show_message("Нужно 10 камня.")
				return
			stone -= 10
			coins += 8
		"iron_coins":
			if iron < 5:
				_show_message("Нужно 5 железа.")
				return
			iron -= 5
			coins += 15
	_show_message("Обмен завершён. Монеты зачислены в казну.")
	_play_sfx("build")
	_update_ui()
	_save_game(false)
	_close_build_menu()

func _open_economy_guide() -> void:
	if paused or not game_started:
		return
	paused = true
	var ui := _make_overlay("ЭКОНОМИКА И РЕСУРСЫ")
	economy_overlay = ui.overlay
	var viewport_size := get_viewport_rect().size
	ui.panel.custom_minimum_size = Vector2(minf(viewport_size.x * 0.94, 760.0), minf(viewport_size.y * 0.90, 460.0))
	var column: VBoxContainer = ui.column
	var intro := Label.new()
	intro.text = "Краткий справочник по сбору, производству и торговле"
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 11)
	intro.add_theme_color_override("font_color", Color(0.72, 0.83, 0.79))
	column.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2 if viewport_size.x >= 620.0 else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	_add_economy_card(grid, "СБОР РЕСУРСОВ", "Деревья — +12 древесины за нажатие, 8 сборов.\nЯгодные кусты — +10 еды, 6 сборов.\nКаменные выходы — +9 камня, 7 сборов.\nЖелезные жилы — +6 железа, 5 сборов.\nКристаллы — +2 кристалла, 3 сбора.\nИстощённые участки восстанавливаются через 120 секунд.")
	_add_economy_card(grid, "ПРОИЗВОДСТВО", "Лесопилка: +2 дерева / 8 сек.\nКаменоломня: +1 камень / 12 сек.\nФерма: +3 еды / 10 сек.\nРудник: +2 железа / 25 сек.\nМастерская: +3 дерева / 24 сек.\nЛекарственный сад: +2 еды / 22 сек.\nОбсерватория: +1 кристалл / 75 сек.")
	_add_economy_card(grid, "МОНЕТЫ И ПОСЕЛЕНИЕ", "Казна получает +2 монеты в начале каждого игрового дня.\nРыбацкая хижина: +4 монеты / 16 сек.\nТорговые ряды: +5 / 22 сек.\nТаверна: +8 / 30 сек.\nПристань: +2 / 35 сек.\nВерфь: +4 / 35 сек.\nКузница тратит 1 железо и даёт 8 монет / 32 сек.\nДома увеличивают вместимость и привлекают жителей.")
	_add_economy_card(grid, "ОБМЕН НА ПРИСТАНИ", "10 еды → 5 дерева или 4 монеты.\n10 дерева → 5 камня или 6 монет.\n5 камня → 1 кристалл.\n2 кристалла → 12 дерева.\n10 камня → 8 монет.\n5 железа → 15 монет.\nОставляйте материалы для строительства и экспедиций.")
	_add_economy_card(grid, "МОРСКИЕ ЭКСПЕДИЦИИ", "Разведка берега: 8 провианта и 6 дерева, 1:15. Награда — 12 камня и 14 монет.\nЗатонувший караван: 12 провианта и 10 дерева, 2:05. Награда — 10 железа и 20 монет.\nКристальный риф: 18 провианта и 14 дерева, 3:00. Награда — 3 кристалла и 30 монет.\nЗа дальним горизонтом (после верфи): 26 провианта и 22 дерева, 4:00. Награда — 14 железа, 4 кристалла и 55 монет. Верфь сокращает время всех рейсов на 20%.")
	_add_economy_card(grid, "ПЛАН РАЗВИТИЯ", "Сначала собирайте дерево, камень и железо вручную. Постройте ферму, чтобы покрывать ежедневное потребление еды. Затем развивайте рудник и кузницу для монет. Перед экспедицией проверьте запас провианта. Для маяка нужны 42 дерева, 38 камня, 4 кристалла и 30 монет. Производственные здания размещаются на площадках с золотой рамкой.")
	_menu_button(column, "Вернуться в игру", Callable(self, "_close_economy_guide"), Vector2(300, 40))

func _add_economy_card(parent: GridContainer, heading: String, description: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.12, 0.14, 0.98)
	style.border_color = Color(0.34, 0.56, 0.51, 0.88)
	style.set_border_width_all(1)
	style.set_corner_radius_all(11)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	card.add_child(content)
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.54))
	content.add_child(title)
	var body := Label.new()
	body.text = description
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 11)
	body.add_theme_color_override("font_color", Color(0.86, 0.90, 0.84))
	content.add_child(body)

func _close_economy_guide() -> void:
	if is_instance_valid(economy_overlay):
		economy_overlay.queue_free()
		economy_overlay = null
	paused = false

func _open_tutorial() -> void:
	if not game_started:
		return
	if is_instance_valid(pause_overlay):
		pause_overlay.queue_free()
		pause_overlay = null
	if is_instance_valid(tutorial_overlay):
		tutorial_overlay.queue_free()
	paused = true
	tutorial_step = 0
	var ui := _make_overlay("ОБУЧЕНИЕ")
	tutorial_overlay = ui.overlay
	var viewport_size := get_viewport_rect().size
	ui.panel.custom_minimum_size = Vector2(minf(viewport_size.x * 0.92, 620.0), minf(viewport_size.y * 0.88, 420.0))
	var column: VBoxContainer = ui.column
	tutorial_step_label = Label.new()
	tutorial_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_step_label.add_theme_font_size_override("font_size", 10)
	tutorial_step_label.add_theme_color_override("font_color", Color(0.68, 0.80, 0.75))
	column.add_child(tutorial_step_label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	tutorial_body_label = Label.new()
	tutorial_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial_body_label.add_theme_font_size_override("font_size", 14)
	tutorial_body_label.add_theme_color_override("font_color", Color(0.91, 0.92, 0.84))
	scroll.add_child(tutorial_body_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	_menu_button(buttons, "Пропустить", Callable(self, "_finish_tutorial"), Vector2(130, 42))
	tutorial_next_button = _menu_button(buttons, "Далее", Callable(self, "_tutorial_next"), Vector2(160, 42))
	_update_tutorial_step()

func _update_tutorial_step() -> void:
	if tutorial_step_label == null or tutorial_body_label == null or tutorial_next_button == null:
		return
	var data: Dictionary = TUTORIAL_STEPS[clampi(tutorial_step, 0, TUTORIAL_STEPS.size() - 1)]
	tutorial_step_label.text = "ШАГ %d ИЗ %d  •  %s" % [tutorial_step + 1, TUTORIAL_STEPS.size(), str(data.title)]
	tutorial_body_label.text = str(data.body)
	tutorial_next_button.text = "Завершить" if tutorial_step >= TUTORIAL_STEPS.size() - 1 else "Далее"

func _tutorial_next() -> void:
	if tutorial_step < TUTORIAL_STEPS.size() - 1:
		tutorial_step += 1
		_update_tutorial_step()
	else:
		_finish_tutorial()

func _finish_tutorial() -> void:
	tutorial_completed = true
	_save_settings()
	if is_instance_valid(tutorial_overlay):
		tutorial_overlay.queue_free()
	tutorial_overlay = null
	tutorial_step_label = null
	tutorial_body_label = null
	tutorial_next_button = null
	paused = false
	_show_message("Обучение завершено. Его можно повторить через меню паузы.")

func _open_tutorial_if_needed() -> void:
	if not tutorial_completed and game_started:
		_open_tutorial()

func _open_settings_from_game() -> void:
	paused = true
	settings_return = "game"
	_open_settings()

func _open_settings_from_menu() -> void:
	settings_return = "menu"
	_open_settings()

func _open_settings_from_pause() -> void:
	settings_return = "pause"
	if is_instance_valid(pause_overlay):
		pause_overlay.visible = false
	_open_settings()

func _open_settings() -> void:
	if is_instance_valid(settings_overlay): settings_overlay.queue_free()
	var ui := _make_overlay("НАСТРОЙКИ")
	settings_overlay = ui.overlay
	var column: VBoxContainer = ui.column
	column.add_theme_constant_override("separation",6)
	var music_check := CheckButton.new()
	music_check.text = "Фоновая музыка"
	music_check.button_pressed = music_enabled
	music_check.toggled.connect(_toggle_music)
	column.add_child(music_check)
	var music_text := Label.new()
	music_text.text = "Громкость музыки"
	column.add_child(music_text)
	var music_slider := HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.01
	music_slider.value = music_volume
	music_slider.custom_minimum_size = Vector2(300,24)
	music_slider.value_changed.connect(_on_music_volume)
	column.add_child(music_slider)
	var sfx_check := CheckButton.new()
	sfx_check.text = "Звуковые эффекты"
	sfx_check.button_pressed = sfx_enabled
	sfx_check.toggled.connect(_toggle_sfx)
	column.add_child(sfx_check)
	var sfx_text := Label.new()
	sfx_text.text = "Громкость эффектов"
	column.add_child(sfx_text)
	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.01
	sfx_slider.value = sfx_volume
	sfx_slider.custom_minimum_size = Vector2(300,24)
	sfx_slider.value_changed.connect(_on_sfx_volume)
	column.add_child(sfx_slider)
	var graphics_label := Label.new()
	graphics_label.text = "Качество графики"
	column.add_child(graphics_label)
	var graphics_option := OptionButton.new()
	graphics_option.add_item("Низкое — для слабых телефонов")
	graphics_option.add_item("Сбалансированное")
	graphics_option.add_item("Высокое")
	graphics_option.selected = 0 if graphics_quality == "low" else (2 if graphics_quality == "high" else 1)
	graphics_option.item_selected.connect(_on_graphics_quality_selected)
	column.add_child(graphics_option)
	var texture_label := Label.new()
	texture_label.text = "Качество фильтрации текстур"
	column.add_child(texture_label)
	var texture_option := OptionButton.new()
	texture_option.add_item("Экономное")
	texture_option.add_item("Стандартное")
	texture_option.add_item("Высокое")
	texture_option.selected = 0 if texture_quality == "low" else (2 if texture_quality == "high" else 1)
	texture_option.item_selected.connect(_on_texture_quality_selected)
	column.add_child(texture_option)
	_menu_button(column,"Назад",Callable(self,"_close_settings"),Vector2(300,42))

func _close_settings() -> void:
	if is_instance_valid(settings_overlay):
		settings_overlay.queue_free()
		settings_overlay = null
	match settings_return:
		"pause":
			if is_instance_valid(pause_overlay): pause_overlay.visible = true
			paused = true
		"game":
			paused = false
		"menu":
			paused = true

func _toggle_music(value: bool) -> void:
	music_enabled = value
	if value:
		if is_instance_valid(music_player) and not music_player.playing:
			music_player.play()
	else:
		if is_instance_valid(music_player): music_player.stop()
	_save_settings()

func _toggle_sfx(value: bool) -> void:
	sfx_enabled = value
	_save_settings()

func _on_music_volume(value: float) -> void:
	music_volume = value
	if is_instance_valid(music_player):
		music_player.volume_db = linear_to_db(maxf(value,0.001))
	_save_settings()

func _on_sfx_volume(value: float) -> void:
	sfx_volume = value
	for player in sfx_players:
		player.volume_db = linear_to_db(maxf(value,0.001))
	_save_settings()

func _return_to_menu() -> void:
	_save_game(false)
	game_started = false
	paused = true
	for item in [pause_overlay,build_menu_overlay,settings_overlay,victory_overlay,expedition_overlay,economy_overlay]:
		if is_instance_valid(item): item.queue_free()
	pause_overlay = null
	build_menu_overlay = null
	settings_overlay = null
	victory_overlay = null
	expedition_overlay = null
	economy_overlay = null
	_show_main_menu()

func _show_victory() -> void:
	paused = true
	var ui := _make_overlay("МАЯК СНОВА ГОРИТ")
	victory_overlay = ui.overlay
	var column: VBoxContainer = ui.column
	var text := Label.new()
	text.text = "Сигнал замечен в открытом море.\nПервая глава восстановления острова завершена!"
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	_menu_button(column,"Продолжить развитие",Callable(self,"_close_victory"))
	_menu_button(column,"В главное меню",Callable(self,"_return_to_menu"))
	_save_game(false)

func _close_victory() -> void:
	if is_instance_valid(victory_overlay):
		victory_overlay.queue_free()
		victory_overlay = null
	paused = false

func _manual_save() -> void:
	_save_game(true)
	_show_message("Игра сохранена.")

func _save_game(show_feedback := false) -> void:
	if not game_started and not show_feedback: return
	var cfg := ConfigFile.new()
	cfg.set_value("game","wood",wood)
	cfg.set_value("game","stone",stone)
	cfg.set_value("game","iron",iron)
	cfg.set_value("game","food",food)
	cfg.set_value("game","crystals",crystals)
	cfg.set_value("game","coins",coins)
	cfg.set_value("game","workers",workers)
	cfg.set_value("game","worker_capacity",worker_capacity)
	cfg.set_value("game","morale",morale)
	cfg.set_value("game","day",day)
	cfg.set_value("game","day_clock",day_clock)
	cfg.set_value("game","sawmill",sawmill_built)
	cfg.set_value("game","farm",farm_built)
	cfg.set_value("game","house",house_built)
	cfg.set_value("game","quarry",quarry_built)
	cfg.set_value("game","mine",mine_built)
	cfg.set_value("game","forge",forge_built)
	cfg.set_value("game","market",market_built)
	cfg.set_value("game","lighthouse",lighthouse_built)
	cfg.set_value("game","game_won",game_won)
	cfg.set_value("game","expedition_active", expedition_active)
	cfg.set_value("game","expedition_kind", expedition_kind)
	cfg.set_value("game","expedition_remaining", expedition_remaining)
	cfg.set_value("game","expedition_duration", expedition_duration)
	cfg.set_value("game","expedition_reward", expedition_reward)
	cfg.set_value("game","expedition_count", expedition_count)
	cfg.set_value("game","territory_east_owned", territory_east_owned)
	cfg.set_value("game","territory_quiet_owned", territory_quiet_owned)
	cfg.set_value("game","territory_north_owned", territory_north_owned)
	if is_instance_valid(UnrealSystems) and UnrealSystems.has_method("get_building_save_data"):
		cfg.set_value("game","buildings", UnrealSystems.get_building_save_data())
	else:
		cfg.set_value("game","buildings", saved_buildings)
	cfg.save(SAVE_PATH)
	if show_feedback: _show_message("Сохранение выполнено.")

func _load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK: return false
	wood = int(cfg.get_value("game","wood",STARTING_WOOD))
	stone = int(cfg.get_value("game","stone",0))
	iron = int(cfg.get_value("game","iron",0))
	food = int(cfg.get_value("game","food",STARTING_FOOD))
	crystals = int(cfg.get_value("game","crystals",0))
	coins = int(cfg.get_value("game","coins",20))
	workers = int(cfg.get_value("game","workers",3))
	worker_capacity = int(cfg.get_value("game","worker_capacity",5))
	morale = int(cfg.get_value("game","morale",75))
	day = int(cfg.get_value("game","day",1))
	day_clock = float(cfg.get_value("game","day_clock",0.0))
	sawmill_built = bool(cfg.get_value("game","sawmill",false))
	farm_built = bool(cfg.get_value("game","farm",false))
	house_built = bool(cfg.get_value("game","house",false))
	quarry_built = bool(cfg.get_value("game","quarry",false))
	mine_built = bool(cfg.get_value("game","mine",false))
	forge_built = bool(cfg.get_value("game","forge",false))
	market_built = bool(cfg.get_value("game","market",false))
	lighthouse_built = bool(cfg.get_value("game","lighthouse",false))
	game_won = bool(cfg.get_value("game","game_won",false))
	expedition_active = bool(cfg.get_value("game","expedition_active", false))
	expedition_kind = str(cfg.get_value("game","expedition_kind", ""))
	expedition_remaining = maxf(0.0, float(cfg.get_value("game","expedition_remaining", 0.0)))
	expedition_duration = maxf(0.0, float(cfg.get_value("game","expedition_duration", 0.0)))
	var loaded_reward = cfg.get_value("game","expedition_reward", {})
	expedition_reward = loaded_reward if loaded_reward is Dictionary else {}
	expedition_count = int(cfg.get_value("game","expedition_count", 0))
	territory_east_owned = bool(cfg.get_value("game","territory_east_owned", expedition_count >= 1))
	territory_quiet_owned = bool(cfg.get_value("game","territory_quiet_owned", expedition_count >= 2))
	territory_north_owned = bool(cfg.get_value("game","territory_north_owned", lighthouse_built))
	var loaded_buildings = cfg.get_value("game","buildings", [])
	saved_buildings = loaded_buildings if loaded_buildings is Array else []
	return true

func _has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		music_volume = float(cfg.get_value("audio","music_volume",0.42))
		sfx_volume = float(cfg.get_value("audio","sfx_volume",0.72))
		music_enabled = bool(cfg.get_value("audio","music_enabled",true))
		sfx_enabled = bool(cfg.get_value("audio","sfx_enabled",true))
		graphics_quality = str(cfg.get_value("video","graphics_quality","balanced"))
		texture_quality = str(cfg.get_value("video","texture_quality","medium"))
		tutorial_completed = bool(cfg.get_value("general","tutorial_completed",false))
	if not ["low", "balanced", "high"].has(graphics_quality): graphics_quality = "balanced"
	if not ["low", "medium", "high"].has(texture_quality): texture_quality = "medium"

func _on_graphics_quality_selected(index: int) -> void:
	graphics_quality = ["low", "balanced", "high"][clampi(index, 0, 2)]
	_apply_graphics_settings()
	_save_settings()

func _on_texture_quality_selected(index: int) -> void:
	texture_quality = ["low", "medium", "high"][clampi(index, 0, 2)]
	_apply_graphics_settings()
	_save_settings()

func _create_water_shader_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """ 
shader_type spatial;
render_mode cull_back, depth_draw_opaque;
uniform vec4 deep_tint : source_color = vec4(0.018, 0.105, 0.20, 1.0);
uniform vec4 shallow_tint : source_color = vec4(0.055, 0.39, 0.43, 1.0);
uniform vec4 sun_glint : source_color = vec4(0.72, 0.86, 0.78, 1.0);
void vertex() {
	float a = sin(VERTEX.x * 0.19 + TIME * 0.72) * 0.075;
	float b = cos(VERTEX.z * 0.23 - TIME * 0.57) * 0.045;
	float c = sin((VERTEX.x + VERTEX.z) * 0.11 + TIME * 0.38) * 0.035;
	VERTEX.y += a + b + c;
}
void fragment() {
	vec2 p = UV * 34.0;
	float wave_a = sin(p.x * 1.1 + TIME * 0.42);
	float wave_b = cos(p.y * 1.35 - TIME * 0.34);
	float ripples = smoothstep(-0.2, 0.9, (wave_a + wave_b) * 0.5);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_tint.rgb, shallow_tint.rgb, 0.30 + ripples * 0.32);
	ALBEDO += sun_glint.rgb * fresnel * 0.12;
	ROUGHNESS = 0.19;
	METALLIC = 0.18;
	SPECULAR = 0.88;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _apply_graphics_settings() -> void:
	Engine.max_fps = 30 if graphics_quality == "low" else (45 if graphics_quality == "balanced" else 60)
	var viewport := get_viewport()
	if is_instance_valid(viewport):
		viewport.scaling_3d_scale = 0.65 if graphics_quality == "low" else (0.82 if graphics_quality == "balanced" else 1.0)
	if is_instance_valid(sun_light):
		sun_light.shadow_enabled = graphics_quality == "high"
		sun_light.directional_shadow_max_distance = 30.0 if graphics_quality == "low" else (44.0 if graphics_quality == "balanced" else 72.0)
	if is_instance_valid(world_environment) and world_environment.environment != null:
		var environment := world_environment.environment
		environment.background_mode = Environment.BG_SKY if graphics_quality == "high" else Environment.BG_COLOR
		environment.background_color = Color(0.16, 0.31, 0.40)
		environment.glow_enabled = graphics_quality == "high"
		environment.fog_enabled = graphics_quality == "high"
	if is_instance_valid(water_surface):
		var water_mesh := PlaneMesh.new()
		water_mesh.size = Vector2(180, 180)
		var subdivisions := 8 if graphics_quality == "low" else (14 if graphics_quality == "balanced" else 24)
		water_mesh.subdivide_width = subdivisions
		water_mesh.subdivide_depth = subdivisions
		water_surface.mesh = water_mesh
		if graphics_quality == "high":
			if not is_instance_valid(water_shader_material):
				water_shader_material = _create_water_shader_material()
			water_surface.material_override = water_shader_material
		else:
			if not is_instance_valid(water_simple_material):
				water_simple_material = _new_graphics_material()
			water_simple_material.albedo_color = Color(0.035, 0.22, 0.31) if graphics_quality == "low" else Color(0.045, 0.30, 0.39)
			water_simple_material.roughness = 0.46
			water_simple_material.metallic = 0.04
			water_surface.material_override = water_simple_material
	var filter_mode := _get_texture_filter_mode()
	for material in graphics_materials:
		if is_instance_valid(material):
			material.texture_filter = filter_mode
	if is_instance_valid(UnrealSystems) and UnrealSystems.has_method("apply_texture_filter"):
		UnrealSystems.call("apply_texture_filter", filter_mode)
 
func _get_texture_filter_mode() -> int:
	if texture_quality == "medium":
		return BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if texture_quality == "high":
		return BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return BaseMaterial3D.TEXTURE_FILTER_LINEAR

func _new_graphics_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.texture_filter = _get_texture_filter_mode()
	graphics_materials.append(material)
	return material

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","sfx_volume",sfx_volume)
	cfg.set_value("audio","music_enabled",music_enabled)
	cfg.set_value("audio","sfx_enabled",sfx_enabled)
	cfg.set_value("video","graphics_quality",graphics_quality)
	cfg.set_value("video","texture_quality",texture_quality)
	cfg.set_value("general","tutorial_completed",tutorial_completed)
	cfg.save(SETTINGS_PATH)
