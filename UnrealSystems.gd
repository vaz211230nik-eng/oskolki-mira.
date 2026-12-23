extends Node
## Перенос систем из Unreal-прототипа в рабочую Godot-ветку.
## Не заменяет существующий сюжет/сохранения: подключает архипелаг, орбитальную камеру,
## свободное размещение и циклическое производство поверх существующего Main.gd.

const BUILD_PLOT_POSITIONS := [
	Vector3(-12.0, 0.0, -9.0), Vector3(-4.0, 0.0, -9.0), Vector3(4.0, 0.0, -9.0), Vector3(12.0, 0.0, -9.0),
	Vector3(-12.0, 0.0, -1.0), Vector3(-4.0, 0.0, -1.0), Vector3(4.0, 0.0, -1.0), Vector3(12.0, 0.0, -1.0),
	Vector3(-12.0, 0.0, 7.0), Vector3(-4.0, 0.0, 7.0), Vector3(4.0, 0.0, 7.0), Vector3(12.0, 0.0, 7.0),
	Vector3(0.0, 0.0, 0.0), Vector3(25.0, 0.0, 1.5), Vector3(-25.0, 0.0, 6.0), Vector3(2.0, 0.0, -25.0)
]

const BUILDINGS := {
	"sawmill": {"title": "Лесопилка", "description": "Производит 2 древесины каждые 8 секунд.", "wood": 10, "stone": 0, "crystals": 0, "coins": 0, "amount": 2, "interval": 8.0, "capacity": 60},
	"quarry": {"title": "Каменоломня", "description": "Добывает 1 камень каждые 12 секунд.", "wood": 15, "stone": 10, "crystals": 0, "coins": 0, "amount": 1, "interval": 12.0, "capacity": 45},
	"farm": {"title": "Ферма", "description": "Выращивает 3 еды каждые 10 секунд.", "wood": 16, "stone": 5, "crystals": 0, "coins": 0, "amount": 3, "interval": 10.0, "capacity": 75},
	"house": {"title": "Жилой дом", "description": "Увеличивает вместимость поселения и со временем привлекает жителя.", "wood": 18, "stone": 8, "crystals": 0, "coins": 0, "amount": 1, "interval": 45.0, "capacity": 1},
	"fishing_hut": {"title": "Рыбацкая хижина", "description": "Приносит 4 монеты каждые 16 секунд за улов.", "wood": 14, "stone": 3, "crystals": 0, "coins": 0, "amount": 4, "interval": 16.0, "capacity": 40},
	"workshop": {"title": "Мастерская", "description": "Обрабатывает сырьё и возвращает 3 древесины каждые 24 секунды.", "wood": 24, "stone": 12, "crystals": 1, "coins": 0, "amount": 3, "interval": 24.0, "capacity": 45},
	"iron_mine": {"title": "Железный рудник", "description": "Добывает 2 железа каждые 25 секунд.", "wood": 30, "stone": 22, "crystals": 2, "coins": 16, "iron": 0, "amount": 2, "interval": 25.0, "capacity": 50},
	"forge": {"title": "Кузница", "description": "Расходует 1 железо и выпускает 8 монет каждые 32 секунды.", "wood": 24, "stone": 16, "crystals": 1, "coins": 18, "iron": 4, "amount": 8, "interval": 32.0, "capacity": 64},
	"market_stall": {"title": "Торговые ряды", "description": "Приносят 5 монет каждые 22 секунды от торговли.", "wood": 20, "stone": 8, "crystals": 0, "coins": 12, "amount": 5, "interval": 22.0, "capacity": 50},
	"inn": {"title": "Прибрежная таверна", "description": "Приносит 8 монет каждые 30 секунд за услуги.", "wood": 30, "stone": 14, "crystals": 1, "coins": 25, "amount": 8, "interval": 30.0, "capacity": 80},
	"dock": {"title": "Пристань", "description": "Приносит 2 монеты каждые 35 секунд и открывает обмен.", "wood": 26, "stone": 10, "crystals": 0, "coins": 18, "amount": 2, "interval": 35.0, "capacity": 20}
}

const WATER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 shallow_color : source_color = vec4(0.10, 0.48, 0.54, 1.0);
uniform vec4 deep_color : source_color = vec4(0.025, 0.16, 0.27, 1.0);
void vertex() {
	float wave_a = sin(VERTEX.x * 0.22 + TIME * 0.72) * 0.035;
	float wave_b = cos(VERTEX.z * 0.19 + TIME * 0.58) * 0.028;
	VERTEX.y += wave_a + wave_b;
}
void fragment() {
	float pattern = 0.5 + 0.5 * sin(UV.x * 28.0 + UV.y * 19.0 + TIME * 0.35);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, 0.48 + pattern * 0.12);
	METALLIC = 0.22;
	ROUGHNESS = 0.24;
	SPECULAR = 0.82;
}
"""

var game: Node3D
var world_root: Node3D
var camera: Camera3D
var build_layer: CanvasLayer
var build_panel: PanelContainer
var catalog_panel: PanelContainer
var catalog_list: GridContainer
var catalog_category := "Ресурсы"
var placement_preview: Node3D
var placement_kind := ""
var placement_valid := false
var preview_material: StandardMaterial3D
var pointer_position := Vector2.ZERO
var orbit_yaw := 34.0
var orbit_pitch := -43.0
var last_midpoint := Vector2.ZERO
var has_last_midpoint := false
var placed_buildings: Array[Node3D] = []
var economy_accumulator := 0.0
var resource_accumulator := 0.0
var generated_world: Node3D
var nature_scene_cache: Dictionary = {}

func _ready() -> void:
	process_priority = 100
	call_deferred("_attach_to_game")

func _process(delta: float) -> void:
	if not is_instance_valid(game):
		_attach_to_game()
		return
	_sync_world()
	_update_orbit_from_touches()
	_update_orbit_camera()
	if is_instance_valid(build_panel):
		build_panel.visible = is_placing() and bool(game.get("game_started"))
	if is_instance_valid(catalog_panel):
		catalog_panel.visible = not is_placing() and catalog_panel.visible and bool(game.get("game_started"))
	if is_instance_valid(placement_preview):
		_update_placement_preview()
	_tick_production(delta)
func is_placing() -> bool:
	return placement_kind != "" and is_instance_valid(placement_preview)

func update_placement_pointer(position: Vector2) -> void:
	if is_placing():
		pointer_position = position

func _attach_to_game() -> void:
	var candidate := get_tree().current_scene
	if candidate is Node3D and candidate.has_method("_build_world"):
		game = candidate
		_sync_world()
		_build_placement_ui()

func _sync_world() -> void:
	if not is_instance_valid(game):
		return
	var candidate = game.get("world_root")
	if not candidate is Node3D:
		return
	if candidate == world_root:
		return
	world_root = candidate
	placed_buildings.clear()
	placement_preview = null
	placement_kind = ""
	_build_archipelago()
	_build_placement_ui()
	var saved_data = game.get("saved_buildings")
	if saved_data is Array and not saved_data.is_empty():
		_restore_saved_buildings(saved_data)

func _build_archipelago() -> void:
	if not is_instance_valid(world_root):
		return
	generated_world = Node3D.new()
	generated_world.name = "UnrealSystems_Archipelago"
	world_root.add_child(generated_world)

	_make_island(Vector3(25.0, -0.22, 1.5), 5.6, 41, 4)
	_make_island(Vector3(-25.0, -0.35, 6.0), 4.8, 73, 3)
	_make_island(Vector3(2.0, -0.45, -25.0), 5.2, 97, 4)

func _make_island(center: Vector3, radius: float, seed: int, tree_count: int) -> void:
	var island := Node3D.new()
	island.name = "SatelliteIsland"
	island.position = center
	generated_world.add_child(island)
	var island_name := "Восточный мыс" if center.x > 10.0 else ("Тихая бухта" if center.x < -10.0 else "Северный риф")
	var landmark := Label3D.new()
	landmark.text = island_name.to_upper()
	landmark.font_size = 42
	landmark.pixel_size = 0.009
	landmark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	landmark.modulate = Color(0.96, 0.84, 0.61, 0.92)
	landmark.outline_size = 8
	landmark.outline_modulate = Color(0.06, 0.12, 0.14, 0.95)
	landmark.position = Vector3(0.0, 2.8, 0.0)
	island.add_child(landmark)

	var rock_mesh := CylinderMesh.new()
	rock_mesh.top_radius = radius * 0.82
	rock_mesh.bottom_radius = radius
	rock_mesh.height = 2.25
	rock_mesh.radial_segments = 12
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.31, 0.29, 0.25)
	rock_material.roughness = 0.94
	rock_mesh.material = rock_material
	var rock := MeshInstance3D.new()
	rock.mesh = rock_mesh
	rock.position.y = -0.92
	island.add_child(rock)

	var turf_mesh := CylinderMesh.new()
	turf_mesh.top_radius = radius * 0.82
	turf_mesh.bottom_radius = radius * 0.82
	turf_mesh.height = 0.28
	turf_mesh.radial_segments = 12
	var turf_material := StandardMaterial3D.new()
	turf_material.albedo_color = Color(0.28, 0.43, 0.27)
	turf_material.roughness = 0.96
	turf_mesh.material = turf_material
	var turf := MeshInstance3D.new()
	turf.mesh = turf_mesh
	turf.position.y = 0.19
	island.add_child(turf)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_add_island_build_plot_marker(island, Vector3(0.0, 0.20, 0.0), 3.35)
	for i in range(tree_count):
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(radius * 0.18, radius * 0.67)
		var tree_pos := Vector3(cos(angle) * distance, 0.34, sin(angle) * distance)
		_add_tree(island, tree_pos, rng.randf_range(0.78, 1.22), rng)

	for i in range(2):
		var pebble_position := Vector3(rng.randf_range(-radius * 0.62, radius * 0.62), 0.35, rng.randf_range(-radius * 0.62, radius * 0.62))
		if Vector2(pebble_position.x, pebble_position.z).length() < 2.45:
			continue
		var pebble_body := StaticBody3D.new()
		pebble_body.name = "Собираемый камень на острове"
		pebble_body.position = pebble_position
		pebble_body.set_meta("resource_kind", "stone")
		pebble_body.set_meta("depleted", false)
		pebble_body.set_meta("charges", 7)
		pebble_body.set_meta("depleted_until", 0.0)
		var pebble_visual := Node3D.new()
		pebble_visual.name = "Visual"
		pebble_body.add_child(pebble_visual)
		var added_rock := bool(game.call("_add_nature_asset_to_parent", pebble_visual, "q-stylized-nature-rock-medium-1", Vector3.ZERO, rng.randf_range(0.38, 0.55), rng.randf_range(0.0, TAU)))
		if not added_rock:
			var fallback_pebble := MeshInstance3D.new()
			var pebble_mesh := SphereMesh.new()
			pebble_mesh.radius = 0.3
			pebble_mesh.height = 0.42
			var pebble_material := StandardMaterial3D.new()
			pebble_material.albedo_color = Color(0.42, 0.43, 0.40)
			pebble_mesh.material = pebble_material
			fallback_pebble.mesh = pebble_mesh
			fallback_pebble.position.y = 0.28
			pebble_visual.add_child(fallback_pebble)
		var pebble_collision := CollisionShape3D.new()
		var pebble_shape := SphereShape3D.new()
		pebble_shape.radius = 0.68
		pebble_collision.shape = pebble_shape
		pebble_collision.position.y = 0.36
		pebble_body.add_child(pebble_collision)
		island.add_child(pebble_body)
		game.call("_register_resource_node", pebble_body)

func _add_tree(parent: Node3D, position: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
	if Vector2(position.x, position.z).length() < 2.45:
		return
	var body := StaticBody3D.new()
	body.name = "Собираемое дерево соседнего острова"
	body.position = position
	body.set_meta("resource_kind", "forest")
	body.set_meta("depleted", false)
	body.set_meta("charges", 8)
	body.set_meta("depleted_until", 0.0)
	var visual := Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	var asset_name := "q-stylized-nature-commontree-1" if rng.randf() < 0.68 else "q-stylized-nature-pine-2"
	var path := "res://assets/nature/%s.glb" % asset_name
	var packed := nature_scene_cache.get(path) as PackedScene
	if packed == null:
		packed = load(path) as PackedScene
		if packed != null:
			nature_scene_cache[path] = packed
	if packed != null:
		var instance := packed.instantiate() as Node3D
		if instance != null:
			instance.scale = Vector3.ONE * scale_factor * 0.56
			instance.rotation.y = rng.randf_range(0.0, TAU)
			visual.add_child(instance)
	else:
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.10 * scale_factor
		trunk_mesh.bottom_radius = 0.15 * scale_factor
		trunk_mesh.height = 1.0 * scale_factor
		var trunk_material := StandardMaterial3D.new()
		trunk_material.albedo_color = Color(0.29, 0.17, 0.10)
		trunk_mesh.material = trunk_material
		trunk.mesh = trunk_mesh
		trunk.position.y = 0.48 * scale_factor
		visual.add_child(trunk)
		for layer in range(3):
			var crown := MeshInstance3D.new()
			var crown_mesh := CylinderMesh.new()
			crown_mesh.top_radius = 0.025 * scale_factor
			crown_mesh.bottom_radius = (0.52 - layer * 0.065) * scale_factor
			crown_mesh.height = (0.82 - layer * 0.06) * scale_factor
			crown_mesh.radial_segments = 9
			var crown_material := StandardMaterial3D.new()
			crown_material.albedo_color = Color(rng.randf_range(0.10, 0.16), rng.randf_range(0.30, 0.43), rng.randf_range(0.14, 0.20))
			crown_material.roughness = 0.92
			crown_mesh.material = crown_material
			crown.mesh = crown_mesh
			crown.position = Vector3(rng.randf_range(-0.12, 0.12), (1.08 + layer * 0.22) * scale_factor, rng.randf_range(-0.12, 0.12))
			visual.add_child(crown)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = maxf(0.72, scale_factor * 0.78)
	collision.shape = shape
	collision.position.y = 0.72 * scale_factor
	body.add_child(collision)
	parent.add_child(body)
	game.call("_register_resource_node", body)

func _add_island_build_plot_marker(parent: Node3D, center: Vector3, size: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.77, 0.67, 0.43, 0.96)
	material.roughness = 0.9
	var half := size * 0.5
	for edge in range(4):
		var strip := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(size, 0.09, 0.12) if edge < 2 else Vector3(0.12, 0.09, size)
		strip.mesh = mesh
		strip.material_override = material
		if edge == 0:
			strip.position = center + Vector3(0, 0.09, -half)
		elif edge == 1:
			strip.position = center + Vector3(0, 0.09, half)
		elif edge == 2:
			strip.position = center + Vector3(-half, 0.09, 0)
		else:
			strip.position = center + Vector3(half, 0.09, 0)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(strip)

func _update_orbit_from_touches() -> void:
	if not is_instance_valid(game) or is_placing():
		has_last_midpoint = false
		return
	var touches: Dictionary = game.get("active_touches")
	if touches.size() < 2:
		has_last_midpoint = false
		return
	var ids := touches.keys()
	var first: Vector2 = touches[ids[0]]
	var second: Vector2 = touches[ids[1]]
	var midpoint := (first + second) * 0.5
	if has_last_midpoint:
		var delta := midpoint - last_midpoint
		orbit_yaw = wrapf(orbit_yaw - delta.x * 0.045, -180.0, 180.0)
		orbit_pitch = clampf(orbit_pitch + delta.y * 0.032, -62.0, -30.0)
	last_midpoint = midpoint
	has_last_midpoint = true
func _update_orbit_camera() -> void:
	if not is_instance_valid(game):
		return
	var candidate = game.get("camera")
	if not candidate is Camera3D:
		return
	camera = candidate
	var target: Vector3 = game.get("camera_target")
	var yaw := deg_to_rad(orbit_yaw)
	var pitch := deg_to_rad(orbit_pitch)
	var distance := 34.0
	var offset := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw)) * distance
	camera.global_position = target + offset
	camera.look_at(target, Vector3.UP)
func _build_placement_ui() -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.get("ui_layer")):
		return
	if is_instance_valid(build_layer):
		build_layer.queue_free()
	build_layer = CanvasLayer.new()
	build_layer.name = "IslandConstructionUI"
	build_layer.layer = 12
	game.get("ui_layer").add_child(build_layer)

	build_panel = PanelContainer.new()
	build_panel.anchor_left = 0.03
	build_panel.anchor_right = 0.97
	build_panel.anchor_top = 1.0
	build_panel.anchor_bottom = 1.0
	build_panel.offset_left = 0
	build_panel.offset_right = 0
	build_panel.offset_top = -68
	build_panel.offset_bottom = -8
	var placement_style := StyleBoxFlat.new()
	placement_style.bg_color = Color(0.018, 0.055, 0.07, 0.97)
	placement_style.border_color = Color(0.55, 0.78, 0.61, 0.95)
	placement_style.set_border_width_all(1)
	placement_style.set_corner_radius_all(16)
	placement_style.content_margin_left = 8
	placement_style.content_margin_right = 8
	placement_style.content_margin_top = 6
	placement_style.content_margin_bottom = 6
	build_panel.add_theme_stylebox_override("panel", placement_style)
	build_layer.add_child(build_panel)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 4)
	build_panel.add_child(controls)
	_add_build_button(controls, "↻ ПОВОРОТ", Callable(self, "_rotate_preview"), Vector2(88, 44))
	_add_build_button(controls, "✓ ПОСТРОИТЬ", Callable(self, "_confirm_placement"), Vector2(124, 44))
	_add_build_button(controls, "ОТМЕНА", Callable(self, "_cancel_placement"), Vector2(76, 44))
	build_panel.visible = false

	catalog_panel = PanelContainer.new()
	catalog_panel.anchor_left = 0.04
	catalog_panel.anchor_right = 0.96
	catalog_panel.anchor_top = 0.12
	catalog_panel.anchor_bottom = 0.88
	catalog_panel.offset_left = 0
	catalog_panel.offset_right = 0
	catalog_panel.offset_top = 0
	catalog_panel.offset_bottom = 0
	var catalog_style := StyleBoxFlat.new()
	catalog_style.bg_color = Color(0.018, 0.045, 0.065, 0.97)
	catalog_style.border_color = Color(0.42, 0.72, 0.67, 0.95)
	catalog_style.set_border_width_all(1)
	catalog_style.set_corner_radius_all(18)
	catalog_style.content_margin_left = 12
	catalog_style.content_margin_right = 12
	catalog_style.content_margin_top = 10
	catalog_style.content_margin_bottom = 10
	catalog_panel.add_theme_stylebox_override("panel", catalog_style)
	build_layer.add_child(catalog_panel)
	var catalog_column := VBoxContainer.new()
	catalog_column.add_theme_constant_override("separation", 8)
	catalog_panel.add_child(catalog_column)
	var heading := Label.new()
	heading.text = "АРХИТЕКТУРНОЕ БЮРО"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(0.91, 0.82, 0.59))
	catalog_column.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "Размещайте здания на свободных площадках с золотой рамкой"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.82, 0.81))
	catalog_column.add_child(subtitle)
	var categories := HBoxContainer.new()
	categories.alignment = BoxContainer.ALIGNMENT_CENTER
	categories.add_theme_constant_override("separation", 5)
	catalog_column.add_child(categories)
	for category in ["Ресурсы", "Поселение", "Торговля"]:
		_add_build_button(categories, category, Callable(self, "_populate_catalog").bind(category), Vector2(92, 36))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog_column.add_child(scroll)
	catalog_list = GridContainer.new()
	catalog_list.columns = 1
	catalog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_list.add_theme_constant_override("h_separation", 8)
	catalog_list.add_theme_constant_override("v_separation", 8)
	scroll.add_child(catalog_list)
	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	catalog_column.add_child(close_row)
	_add_build_button(close_row, "ЗАКРЫТЬ БЮРО", Callable(self, "_close_catalog"), Vector2(220, 38))
	catalog_panel.visible = false
	_populate_catalog(catalog_category)

func open_catalog() -> void:
	if not is_instance_valid(game) or bool(game.get("paused")) or not bool(game.get("game_started")):
		return
	if is_placing():
		_cancel_placement()
	if is_instance_valid(catalog_panel):
		catalog_panel.visible = true
		_populate_catalog(catalog_category)

func _close_catalog() -> void:
	if is_instance_valid(catalog_panel):
		catalog_panel.visible = false

func _populate_catalog(category: String) -> void:
	catalog_category = category
	if not is_instance_valid(catalog_list):
		return
	for child in catalog_list.get_children():
		child.queue_free()
	var groups := {
		"Ресурсы": ["sawmill", "quarry", "farm", "workshop", "iron_mine"],
		"Поселение": ["house", "inn"],
		"Торговля": ["fishing_hut", "market_stall", "dock", "forge"]
	}
	for kind in groups.get(category, []):
		var data: Dictionary = BUILDINGS[kind]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 96)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.075, 0.14, 0.16, 0.96)
		card_style.border_color = Color(0.27, 0.48, 0.46, 0.85)
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(10)
		card.add_theme_stylebox_override("panel", card_style)
		catalog_list.add_child(card)
		var item_column := VBoxContainer.new()
		item_column.add_theme_constant_override("separation", 2)
		card.add_child(item_column)
		var name_label := Label.new()
		name_label.text = str(data.title)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", Color(0.94, 0.85, 0.65))
		item_column.add_child(name_label)
		var description_label := Label.new()
		description_label.text = str(data.get("description", ""))
		description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description_label.add_theme_font_size_override("font_size", 9)
		description_label.add_theme_color_override("font_color", Color(0.85, 0.88, 0.73))
		item_column.add_child(description_label)
		var cost_label := Label.new()
		cost_label.text = "Дерево %d • Камень %d • Кристалл %d • Железо %d • Монеты %d" % [int(data.wood), int(data.stone), int(data.crystals), int(data.get("iron", 0)), int(data.coins)]
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.add_theme_font_size_override("font_size", 9)
		cost_label.add_theme_color_override("font_color", Color(0.75, 0.83, 0.81))
		item_column.add_child(cost_label)
		var choose := Button.new()
		choose.text = "Выбрать постройку"
		choose.custom_minimum_size = Vector2(0, 30)
		choose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choose.focus_mode = Control.FOCUS_NONE
		choose.add_theme_font_size_override("font_size", 10)
		choose.pressed.connect(Callable(self, "_begin_placement").bind(kind))
		item_column.add_child(choose)
func _add_build_button(parent: Node, caption: String, callback: Callable, min_size: Vector2 = Vector2(112, 42)) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	button.pressed.connect(callback)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.19, 0.21, 1.0)
	normal.border_color = Color(0.29, 0.54, 0.52, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.14, 0.29, 0.30, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	parent.add_child(button)
func _begin_placement(kind: String) -> void:
	if not is_instance_valid(game) or not BUILDINGS.has(kind) or bool(game.get("paused")):
		return
	var data: Dictionary = BUILDINGS[kind]
	if int(game.get("wood")) < int(data.wood) or int(game.get("stone")) < int(data.stone) or int(game.get("crystals")) < int(data.crystals) or int(game.get("coins")) < int(data.coins) or int(game.get("iron")) < int(data.get("iron", 0)):
		game.call("_show_message", "Недостаточно ресурсов для этой постройки.")
		game.call("_play_sfx", "deny")
		return
	_close_catalog()
	_cancel_placement()
	placement_kind = kind
	game.set("camera_dragging", false)
	game.set("pointer_moved", true)
	pointer_position = get_viewport().get_visible_rect().size * 0.5
	placement_preview = _make_building_model(kind, true)
	placement_preview.name = "BuildingPlacementPreview"
	world_root.add_child(placement_preview)
	if is_instance_valid(build_panel):
		build_panel.visible = true
	_update_placement_preview()
	game.call("_show_message", "Наведите призрак на свободный квадрат с золотой рамкой и нажмите «ПОСТРОИТЬ».")
func _make_building_model(kind: String, preview: bool) -> Node3D:
	var root := Node3D.new()
	root.name = str(BUILDINGS[kind].title)
	var wood := Color(0.43, 0.27, 0.15)
	var dark_wood := Color(0.25, 0.16, 0.10)
	var roof := Color(0.34, 0.24, 0.18)
	var stone := Color(0.47, 0.49, 0.47)
	match kind:
		"sawmill":
			_add_box_part(root, Vector3(0, 0.16, 0), Vector3(2.1, 0.28, 1.8), dark_wood)
			_add_box_part(root, Vector3(0, 0.88, 0), Vector3(1.65, 1.15, 1.35), wood)
			_add_box_part(root, Vector3(0, 1.52, 0), Vector3(1.95, 0.18, 1.62), roof)
			for i in range(3):
				_add_cylinder_part(root, Vector3(-0.42 + i * 0.42, 0.25, 0.95), 0.11, 0.95, Color(0.55, 0.34, 0.18))
		"quarry":
			_add_box_part(root, Vector3(0, 0.12, 0), Vector3(2.5, 0.2, 2.0), stone)
			for i in range(7):
				var angle := float(i) * TAU / 7.0
				_add_sphere_part(root, Vector3(cos(angle) * 0.65, 0.42, sin(angle) * 0.55), 0.35, Color(0.48, 0.51, 0.52))
		"farm":
			_add_box_part(root, Vector3(0, 0.08, 0), Vector3(2.6, 0.16, 2.25), Color(0.35, 0.28, 0.17))
			for r in range(3):
				for c in range(4):
					_add_box_part(root, Vector3(-0.88 + c * 0.58, 0.34, -0.68 + r * 0.56), Vector3(0.13, 0.42, 0.13), Color(0.35, 0.62, 0.24))
		"house":
			_add_box_part(root, Vector3(0, 0.72, 0), Vector3(1.9, 1.35, 1.7), Color(0.72, 0.57, 0.38))
			_add_box_part(root, Vector3(0, 1.55, 0), Vector3(2.15, 0.22, 1.95), Color(0.38, 0.20, 0.15))
			_add_box_part(root, Vector3(0, 1.95, 0), Vector3(0.18, 0.9, 1.95), Color(0.38, 0.20, 0.15))
		"fishing_hut":
			_add_box_part(root, Vector3(0, 0.48, 0), Vector3(1.7, 0.8, 1.35), Color(0.52, 0.34, 0.20))
			_add_box_part(root, Vector3(0, 1.0, 0), Vector3(2.0, 0.16, 1.6), Color(0.32, 0.22, 0.15))
			_add_cylinder_part(root, Vector3(0.65, 0.7, 0.95), 0.06, 1.5, Color(0.25, 0.17, 0.11))
		"workshop":
			_add_box_part(root, Vector3(0, 0.65, 0), Vector3(2.2, 1.1, 1.8), Color(0.43, 0.31, 0.22))
			_add_box_part(root, Vector3(0, 1.28, 0), Vector3(2.45, 0.18, 2.0), Color(0.27, 0.25, 0.23))
		"iron_mine":
			_add_box_part(root, Vector3(0, 0.12, 0), Vector3(2.6, 0.2, 2.1), Color(0.36, 0.34, 0.30))
			_add_box_part(root, Vector3(0, 0.82, -0.62), Vector3(1.8, 1.25, 0.22), Color(0.24, 0.20, 0.17))
			_add_box_part(root, Vector3(0, 0.62, -0.76), Vector3(1.08, 0.88, 0.12), Color(0.06, 0.08, 0.09))
			_add_cylinder_part(root, Vector3(-0.88, 0.92, 0.2), 0.10, 1.7, Color(0.25, 0.22, 0.19))
			_add_cylinder_part(root, Vector3(0.88, 0.92, 0.2), 0.10, 1.7, Color(0.25, 0.22, 0.19))
			_add_box_part(root, Vector3(0, 1.78, 0.2), Vector3(2.1, 0.16, 1.75), Color(0.28, 0.20, 0.15))
		"forge":
			_add_box_part(root, Vector3(0, 0.56, 0), Vector3(2.2, 0.95, 1.8), Color(0.35, 0.31, 0.28))
			_add_box_part(root, Vector3(0, 1.15, 0), Vector3(2.35, 0.18, 1.95), Color(0.23, 0.19, 0.16))
			_add_box_part(root, Vector3(0.55, 1.0, -0.28), Vector3(0.58, 0.72, 0.62), Color(0.67, 0.24, 0.10))
			_add_cylinder_part(root, Vector3(0.55, 1.55, -0.28), 0.15, 0.9, Color(0.22, 0.20, 0.18))
			_add_box_part(root, Vector3(-0.55, 0.46, 0.72), Vector3(0.72, 0.24, 0.55), Color(0.52, 0.52, 0.53))
		"market_stall":
			_add_box_part(root, Vector3(0, 0.45, 0), Vector3(2.2, 0.12, 1.35), Color(0.42, 0.27, 0.16))
			_add_cylinder_part(root, Vector3(-0.85, 1.0, -0.45), 0.07, 1.2, Color(0.30, 0.20, 0.12))
			_add_cylinder_part(root, Vector3(0.85, 1.0, -0.45), 0.07, 1.2, Color(0.30, 0.20, 0.12))
			_add_box_part(root, Vector3(0, 1.55, -0.45), Vector3(2.1, 0.12, 1.25), Color(0.72, 0.32, 0.20))
		"inn":
			_add_box_part(root, Vector3(0, 0.8, 0), Vector3(2.5, 1.5, 2.0), Color(0.52, 0.34, 0.22))
			_add_box_part(root, Vector3(0, 1.65, 0), Vector3(2.8, 0.2, 2.3), Color(0.26, 0.18, 0.14))
		"dock":
			_add_box_part(root, Vector3(0, 0.1, 0), Vector3(2.8, 0.22, 2.4), Color(0.39, 0.27, 0.17))
			for i in range(4):
				_add_box_part(root, Vector3(-1.0 + i * 0.66, 0.42, 0), Vector3(0.12, 0.55, 0.12), Color(0.28, 0.18, 0.11))
	if preview:
		_set_preview_material(root, Color(0.20, 0.92, 0.53, 0.48))
	return root

func _add_box_part(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	var channel_min := minf(color.r, minf(color.g, color.b))
	var channel_max := maxf(color.r, maxf(color.g, color.b))
	var texture_path := "res://assets/textures/stone_blocks.svg" if channel_max - channel_min < 0.13 else "res://assets/textures/wood_planks.svg"
	var surface_texture := load(texture_path) as Texture2D
	if surface_texture != null:
		material.albedo_texture = surface_texture
		material.uv1_triplanar = true
		material.uv1_scale = Vector3(0.42, 0.42, 0.42)
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)

func _add_cylinder_part(parent: Node3D, position: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.9
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 9
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation.x = PI * 0.5
	parent.add_child(mesh_instance)

func _add_sphere_part(parent: Node3D, position: Vector3, radius: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.35
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	mesh_instance.position = position
	parent.add_child(mesh_instance)

func _set_preview_material(root: Node3D, tint: Color) -> void:
	if not is_instance_valid(preview_material):
		preview_material = StandardMaterial3D.new()
		preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		preview_material.no_depth_test = false
	preview_material.albedo_color = tint
	for child in root.get_children():
		if child is MeshInstance3D:
			child.material_override = preview_material
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _update_placement_preview() -> void:
	if not is_instance_valid(placement_preview) or not is_instance_valid(camera):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if pointer_position == Vector2.ZERO:
		pointer_position = viewport_size * 0.5
	var origin := camera.project_ray_origin(pointer_position)
	var direction := camera.project_ray_normal(pointer_position)
	var intersection = Plane(Vector3.UP, 0.0).intersects_ray(origin, direction)
	if intersection == null:
		placement_valid = false
		_set_preview_material(placement_preview, Color(0.95, 0.18, 0.16, 0.48))
		return
	var point: Vector3 = intersection
	var island_name := _island_name_at(point)
	var surface_height := 0.04
	match island_name:
		"Восточный мыс": surface_height = 0.13
		"Тихая бухта": surface_height = 0.0
		"Северный риф": surface_height = -0.10
	var nearest_plot = _nearest_build_plot(point)
	if nearest_plot == null:
		placement_preview.position = Vector3(point.x, surface_height, point.z)
		placement_valid = false
	else:
		placement_preview.position = Vector3(nearest_plot.x, surface_height, nearest_plot.z)
		placement_valid = _is_valid_placement(nearest_plot)
	_set_preview_material(placement_preview, Color(0.18, 0.92, 0.45, 0.55) if placement_valid else Color(0.95, 0.18, 0.16, 0.55))
func _island_name_at(point: Vector3) -> String:
	if absf(point.x) <= 17.0 and absf(point.z) <= 13.0:
		return "Центральный остров"
	if Vector2(point.x - 25.0, point.z - 1.5).length() <= 4.25:
		return "Восточный мыс"
	if Vector2(point.x + 25.0, point.z - 6.0).length() <= 3.65:
		return "Тихая бухта"
	if Vector2(point.x - 2.0, point.z + 25.0).length() <= 4.0:
		return "Северный риф"
	return ""

func _nearest_build_plot(point: Vector3) -> Variant:
	var nearest: Variant = null
	var best_distance := 2.65
	for plot in BUILD_PLOT_POSITIONS:
		var distance := Vector2(point.x, point.z).distance_to(Vector2(plot.x, plot.z))
		if distance <= best_distance:
			best_distance = distance
			nearest = plot
	return nearest

func _is_valid_placement(point: Vector3) -> bool:
	if _nearest_build_plot(point) == null or _island_name_at(point) == "":
		return false
	for building in placed_buildings:
		if is_instance_valid(building) and Vector2(building.position.x, building.position.z).distance_to(Vector2(point.x, point.z)) < 3.35:
			return false
	var resources: Array = game.get("resource_nodes")
	for resource in resources:
		if is_instance_valid(resource) and Vector2(resource.global_position.x, resource.global_position.z).distance_to(Vector2(point.x, point.z)) < 2.0:
			return false
	return true
func _rotate_preview() -> void:
	if is_instance_valid(placement_preview):
		placement_preview.rotate_y(deg_to_rad(15.0))

func _confirm_placement() -> void:
	if not is_instance_valid(placement_preview) or placement_kind == "":
		return
	if not placement_valid:
		if is_instance_valid(game):
			game.call("_show_message", "Выберите свободную площадку с золотой рамкой. На занятом квадрате строить нельзя.")
			game.call("_play_sfx", "deny")
		return
	var settlement_name := _island_name_at(placement_preview.position)
	var data: Dictionary = BUILDINGS[placement_kind]
	if int(game.get("wood")) < int(data.wood) or int(game.get("stone")) < int(data.stone) or int(game.get("crystals")) < int(data.crystals) or int(game.get("coins")) < int(data.coins) or int(game.get("iron")) < int(data.get("iron", 0)):
		game.call("_show_message", "Ресурсов уже недостаточно.")
		_cancel_placement()
		return
	game.set("wood", int(game.get("wood")) - int(data.wood))
	game.set("stone", int(game.get("stone")) - int(data.stone))
	game.set("crystals", int(game.get("crystals")) - int(data.crystals))
	game.set("coins", int(game.get("coins")) - int(data.coins))
	game.set("iron", int(game.get("iron")) - int(data.get("iron", 0)))
	var building := _make_building_model(placement_kind, false)
	building.position = placement_preview.position
	building.rotation = placement_preview.rotation
	building.set_meta("building_type", placement_kind)
	building.set_meta("production_amount", int(data.amount))
	building.set_meta("production_interval", float(data.interval))
	building.set_meta("storage_capacity", int(data.capacity))
	building.set_meta("stored_output", 0)
	building.set_meta("production_progress", 0.0)
	_attach_building_interaction(building, placement_kind)
	world_root.add_child(building)
	placed_buildings.append(building)
	_set_story_flag(placement_kind)
	var title: String = str(data.title)
	if settlement_name != "Центральный остров":
		var island_meta := "settled_" + settlement_name.to_lower().replace(" ", "_")
		if not game.has_meta(island_meta):
			game.set_meta(island_meta, true)
			game.call("_show_message", "Экспедиция основала поселение на территории «" + settlement_name + "». Архипелаг открыт для освоения.")
	placement_preview.queue_free()
	placement_preview = null
	placement_kind = ""
	placement_valid = false
	if is_instance_valid(build_panel):
		build_panel.visible = false
	game.call("_show_message", title + " построена. Производство началось.")
	game.call("_play_sfx", "build")
	game.call("_update_quest")
	game.call("_update_ui")
	game.call("_save_game", false)
func _set_story_flag(kind: String) -> void:
	match kind:
		"sawmill": game.set("sawmill_built", true)
		"quarry": game.set("quarry_built", true)
		"farm": game.set("farm_built", true)
		"house":
			if not bool(game.get("house_built")):
				game.set("worker_capacity", int(game.get("worker_capacity")) + 4)
			game.set("house_built", true)
		"iron_mine": game.set("mine_built", true)
		"forge": game.set("forge_built", true)
		"dock": game.set("market_built", true)

func _cancel_placement() -> void:
	if is_instance_valid(placement_preview):
		placement_preview.queue_free()
	placement_preview = null
	placement_kind = ""
	placement_valid = false
	if is_instance_valid(build_panel):
		build_panel.visible = false
	if is_instance_valid(game):
		game.set("camera_dragging", false)
		game.set("pointer_moved", false)
func _tick_production(delta: float) -> void:
	if not is_instance_valid(game) or bool(game.get("paused")) or not bool(game.get("game_started")):
		return
	for building in placed_buildings:
		if not is_instance_valid(building):
			continue
		if int(building.get_meta("stored_output", 0)) >= int(building.get_meta("storage_capacity", 0)):
			continue
		var progress := float(building.get_meta("production_progress", 0.0)) + delta
		var interval := float(building.get_meta("production_interval", 10.0))
		var stored := int(building.get_meta("stored_output", 0))
		var production_kind := str(building.get_meta("building_type", ""))
		while progress >= interval and stored < int(building.get_meta("storage_capacity", 0)):
			if production_kind == "forge":
				var available_iron := int(game.get("iron"))
				if available_iron <= 0:
					break
				game.set("iron", available_iron - 1)
			progress -= interval
			stored = mini(int(building.get_meta("storage_capacity", 0)), stored + int(building.get_meta("production_amount", 1)))
		building.set_meta("production_progress", progress)
		building.set_meta("stored_output", stored)

	economy_accumulator += delta
	if economy_accumulator < 1.0:
		return
	economy_accumulator = 0.0
	var changed := false
	for building in placed_buildings:
		if not is_instance_valid(building):
			continue
		var stored := int(building.get_meta("stored_output", 0))
		if stored <= 0:
			continue
		var kind := str(building.get_meta("building_type", ""))
		match kind:
			"sawmill":
				game.set("wood", mini(9999, int(game.get("wood")) + stored))
			"quarry":
				game.set("stone", mini(9999, int(game.get("stone")) + stored))
			"iron_mine":
				game.set("iron", mini(9999, int(game.get("iron")) + stored))
			"farm":
				game.set("food", mini(9999, int(game.get("food")) + stored))
			"fishing_hut", "market_stall", "inn", "dock", "forge":
				game.set("coins", mini(999999, int(game.get("coins")) + stored))
			"workshop":
				game.set("wood", mini(9999, int(game.get("wood")) + stored))
			"house":
				game.set("workers", mini(int(game.get("worker_capacity")), int(game.get("workers")) + stored))
		building.set_meta("stored_output", 0)
		changed = true
	if changed:
		game.call("_update_ui")
		game.call("_save_game", false)

func _attach_building_interaction(building: Node3D, kind: String) -> void:
	var interaction_body := StaticBody3D.new()
	interaction_body.name = "BuildingInteraction"
	interaction_body.set_meta("building_type", kind)
	var interaction_shape := CollisionShape3D.new()
	var interaction_box := BoxShape3D.new()
	interaction_box.size = Vector3(2.8, 2.8, 2.8)
	interaction_shape.shape = interaction_box
	interaction_shape.position.y = 1.25
	interaction_body.add_child(interaction_shape)
	building.add_child(interaction_body)

func get_building_save_data() -> Array:
	var result: Array = []
	for building in placed_buildings:
		if not is_instance_valid(building):
			continue
		result.append({
			"kind": str(building.get_meta("building_type", "")),
			"x": building.position.x,
			"y": building.position.y,
			"z": building.position.z,
			"rotation_y": building.rotation.y,
			"stored_output": int(building.get_meta("stored_output", 0)),
			"production_progress": float(building.get_meta("production_progress", 0.0))
		})
	return result

func _restore_saved_buildings(entries: Array) -> void:
	for entry in entries:
		if not entry is Dictionary:
			continue
		var kind := str(entry.get("kind", ""))
		if not BUILDINGS.has(kind):
			continue
		var data: Dictionary = BUILDINGS[kind]
		var building := _make_building_model(kind, false)
		building.position = Vector3(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)), float(entry.get("z", 0.0)))
		building.rotation.y = float(entry.get("rotation_y", 0.0))
		building.set_meta("building_type", kind)
		building.set_meta("production_amount", int(data.amount))
		building.set_meta("production_interval", float(data.interval))
		building.set_meta("storage_capacity", int(data.capacity))
		building.set_meta("stored_output", clampi(int(entry.get("stored_output", 0)), 0, int(data.capacity)))
		building.set_meta("production_progress", maxf(0.0, float(entry.get("production_progress", 0.0))))
		_attach_building_interaction(building, kind)
		world_root.add_child(building)
		placed_buildings.append(building)

func get_building_status(collider: Node) -> String:
	if not is_instance_valid(collider):
		return "Поселение"
	var kind := str(collider.get_meta("building_type", ""))
	var data: Dictionary = BUILDINGS.get(kind, {})
	if data.is_empty():
		return "Постройка"
	var building := collider.get_parent()
	var stored := int(building.get_meta("stored_output", 0)) if is_instance_valid(building) else 0
	var title := str(data.get("title", "Постройка"))
	var amount := int(data.get("amount", 1))
	var interval := float(data.get("interval", 10.0))
	var capacity := int(data.get("capacity", 0))
	var output_resource := "древесины"
	match kind:
		"quarry": output_resource = "камня"
		"farm": output_resource = "еды"
		"iron_mine": output_resource = "железа"
		"forge", "fishing_hut", "market_stall", "inn", "dock": output_resource = "монет"
		"house": output_resource = "жителей"
	var input_note := " • расходует 1 железо за цикл" if kind == "forge" else ""
	return "%s • +%d %s каждые %.0f сек.%s • запас %d/%d" % [title, amount, output_resource, interval, input_note, stored, capacity]
