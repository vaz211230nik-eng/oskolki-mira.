extends Node
## Перенос систем из Unreal-прототипа в рабочую Godot-ветку.
## Не заменяет существующий сюжет/сохранения: подключает архипелаг, орбитальную камеру,
## свободное размещение и циклическое производство поверх существующего Main.gd.

const BUILD_PLOT_POSITIONS := [
	Vector3(-12.0, 0.0, -9.0), Vector3(-4.0, 0.0, -9.0), Vector3(4.0, 0.0, -9.0), Vector3(12.0, 0.0, -9.0),
	Vector3(-12.0, 0.0, -1.0), Vector3(-4.0, 0.0, -1.0), Vector3(4.0, 0.0, -1.0), Vector3(12.0, 0.0, -1.0),
	Vector3(-12.0, 0.0, 7.0), Vector3(-4.0, 0.0, 7.0), Vector3(4.0, 0.0, 7.0), Vector3(12.0, 0.0, 7.0),
	Vector3(0.0, 0.0, 0.0),
	Vector3(25.0, 0.0, 1.5), Vector3(21.65, 0.0, 1.5), Vector3(28.35, 0.0, 1.5), Vector3(25.0, 0.0, -1.85), Vector3(25.0, 0.0, 4.85),
	Vector3(-25.0, 0.0, 6.0), Vector3(-21.65, 0.0, 6.0), Vector3(-28.35, 0.0, 6.0), Vector3(-25.0, 0.0, 2.65), Vector3(-25.0, 0.0, 9.35),
	Vector3(2.0, 0.0, -25.0), Vector3(-1.35, 0.0, -25.0), Vector3(5.35, 0.0, -25.0), Vector3(2.0, 0.0, -28.35), Vector3(2.0, 0.0, -21.65)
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
	"dock": {"title": "Пристань", "description": "Приносит 2 монеты каждые 35 секунд и открывает торговлю и морские экспедиции.", "wood": 26, "stone": 10, "crystals": 0, "coins": 18, "amount": 2, "interval": 35.0, "capacity": 20},
	"lighthouse": {"title": "Маяк", "description": "Открывает дальние морские маршруты и завершает первую главу восстановления архипелага.", "wood": 42, "stone": 38, "crystals": 4, "coins": 30, "amount": 0, "interval": 9999.0, "capacity": 1},

	"herbal_garden": {"title": "Лекарственный сад", "description": "Собирает 2 припаса каждые 22 секунды. На новых грядках растут целебные травы.", "wood": 24, "stone": 14, "crystals": 1, "coins": 10, "amount": 2, "interval": 22.0, "capacity": 40},
	"observatory": {"title": "Обсерватория", "description": "Находит 1 редкий кристалл каждые 75 секунд по звёздной карте.", "wood": 32, "stone": 24, "crystals": 3, "coins": 20, "amount": 1, "interval": 75.0, "capacity": 12},
	"shipyard": {"title": "Верфь", "description": "Приносит 4 монеты каждые 35 секунд и сокращает время морских экспедиций на 20%.", "wood": 48, "stone": 32, "crystals": 2, "coins": 45, "iron": 10, "amount": 4, "interval": 35.0, "capacity": 48}
}


const TERRITORIES := {
	"east": {"title": "Восточный мыс", "description": "Пять площадок у старого маячного мыса. Открывается после первой экспедиции.", "wood": 20, "stone": 15, "crystals": 0, "coins": 45, "flag": "territory_east_owned", "expeditions": 1},
	"quiet": {"title": "Тихая бухта", "description": "Укрытая бухта с местом под жилой квартал и ремесленные мастерские. Нужны две экспедиции.", "wood": 32, "stone": 22, "crystals": 1, "coins": 70, "flag": "territory_quiet_owned", "expeditions": 2},
	"north": {"title": "Северный риф", "description": "Высокий риф рядом с забытым астрономическим постом. Доступен после восстановления маяка.", "wood": 28, "stone": 30, "crystals": 3, "coins": 95, "flag": "territory_north_owned", "requires_lighthouse": true}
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
var catalog_scroll: ScrollContainer
var catalog_category := "Ресурсы"
var catalog_pointer_active := false
var catalog_pointer_is_touch := false
var catalog_pointer_id := -1
var catalog_pointer_origin := Vector2.ZERO
var catalog_pointer_dragged := false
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
var surface_material_cache: Dictionary = {}
var surface_texture_cache: Dictionary = {}
var production_tick_accumulator := 0.0
var visual_tick_accumulator := 0.0
var last_orbit_camera: Camera3D
var last_orbit_target := Vector3(999999.0, 999999.0, 999999.0)
var last_orbit_yaw := -9999.0
var last_orbit_pitch := -9999.0

func _input(event: InputEvent) -> void:
	if not is_catalog_open() or not is_instance_valid(catalog_scroll):
		catalog_pointer_active = false
		return
	var scroll_rect := catalog_scroll.get_global_rect()
	if event is InputEventScreenTouch:
		if event.pressed and scroll_rect.has_point(event.position):
			catalog_pointer_active = true
			catalog_pointer_is_touch = true
			catalog_pointer_id = event.index
			catalog_pointer_origin = event.position
			catalog_pointer_dragged = false
		elif not event.pressed and catalog_pointer_active and catalog_pointer_is_touch and event.index == catalog_pointer_id:
			if catalog_pointer_dragged:
				get_viewport().set_input_as_handled()
			catalog_pointer_active = false
	elif event is InputEventScreenDrag and catalog_pointer_active and catalog_pointer_is_touch and event.index == catalog_pointer_id:
		if (event.position - catalog_pointer_origin).length() >= 8.0:
			catalog_pointer_dragged = true
			catalog_scroll.scroll_vertical = maxi(0, catalog_scroll.scroll_vertical - int(round(event.relative.y)))
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and scroll_rect.has_point(event.position):
			catalog_pointer_active = true
			catalog_pointer_is_touch = false
			catalog_pointer_origin = event.position
			catalog_pointer_dragged = false
		elif not event.pressed and catalog_pointer_active and not catalog_pointer_is_touch:
			if catalog_pointer_dragged:
				get_viewport().set_input_as_handled()
			catalog_pointer_active = false
	elif event is InputEventMouseMotion and catalog_pointer_active and not catalog_pointer_is_touch and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if (event.position - catalog_pointer_origin).length() >= 8.0:
			catalog_pointer_dragged = true
			catalog_scroll.scroll_vertical = maxi(0, catalog_scroll.scroll_vertical - int(round(event.relative.y)))
			get_viewport().set_input_as_handled()

func is_catalog_open() -> bool:
	return is_instance_valid(catalog_panel) and catalog_panel.visible

func has_building_kind(kind: String) -> bool:
	for building in placed_buildings:
		if is_instance_valid(building) and str(building.get_meta("building_type", "")) == kind:
			return true
	return false

func _ready() -> void:
	process_priority = 100
	call_deferred("_attach_to_game")

func _process(delta: float) -> void:
	if not is_instance_valid(game):
		_attach_to_game()
		return
	_sync_world()
	if not bool(game.get("game_started")) or bool(game.get("paused")):
		return
	_update_orbit_from_touches()
	_update_orbit_camera()
	if is_instance_valid(build_panel):
		build_panel.visible = is_placing()
	if is_instance_valid(catalog_panel):
		catalog_panel.visible = not is_placing() and catalog_panel.visible
	if is_instance_valid(placement_preview):
		_update_placement_preview()
	production_tick_accumulator += delta
	if production_tick_accumulator >= 0.25:
		_tick_production(production_tick_accumulator)
		production_tick_accumulator = 0.0
	visual_tick_accumulator += delta
	var visual_interval := 0.14 if str(game.get("graphics_quality")) == "low" else (0.09 if str(game.get("graphics_quality")) == "balanced" else 0.05)
	if visual_tick_accumulator >= visual_interval:
		_tick_building_visuals(visual_tick_accumulator)
		visual_tick_accumulator = 0.0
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
	if game.has_method("_apply_graphics_settings"):
		game.call("_apply_graphics_settings")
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

	_make_island(Vector3(25.0, -0.22, 1.5), 7.3, 41, 8)
	_make_island(Vector3(-25.0, -0.35, 6.0), 7.0, 73, 7)
	_make_island(Vector3(2.0, -0.45, -25.0), 7.1, 97, 8)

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
	var rock_material := _get_surface_material("cliff", Color(0.42, 0.39, 0.34))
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
	var turf_material := _get_surface_material("grass", Color(0.52, 0.68, 0.39))
	turf_mesh.material = turf_material
	var beach_mesh := CylinderMesh.new()
	beach_mesh.top_radius = radius * 0.88
	beach_mesh.bottom_radius = radius * 0.88
	beach_mesh.height = 0.18
	beach_mesh.radial_segments = 16
	beach_mesh.material = _get_surface_material("sand", Color(0.78, 0.69, 0.48))
	var beach := MeshInstance3D.new()
	beach.mesh = beach_mesh
	beach.position.y = 0.105
	island.add_child(beach)

	var turf := MeshInstance3D.new()
	turf.mesh = turf_mesh
	turf.position.y = 0.19
	island.add_child(turf)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var island_plot_offsets := [Vector3.ZERO, Vector3(-3.35, 0.0, 0.0), Vector3(3.35, 0.0, 0.0), Vector3(0.0, 0.0, -3.35), Vector3(0.0, 0.0, 3.35)]
	var island_plot_centers: Array[Vector3] = []
	for plot_offset in island_plot_offsets:
		island_plot_centers.append(Vector3(plot_offset.x, 0.32, plot_offset.z))
	_add_island_build_plot_markers_batched(island, island_plot_centers, 3.15)
	var added_tree_count := 0
	var attempts := 0
	while added_tree_count < tree_count and attempts < tree_count * 8:
		attempts += 1
		var angle := rng.randf_range(0.0, TAU)
		var distance := rng.randf_range(radius * 0.18, radius * 0.72)
		var tree_pos := Vector3(cos(angle) * distance, 0.34, sin(angle) * distance)
		var near_plot := false
		for plot_offset in island_plot_offsets:
			if Vector2(tree_pos.x - plot_offset.x, tree_pos.z - plot_offset.z).length() < 2.15:
				near_plot = true
				break
		if not near_plot:
			_add_tree(island, tree_pos, rng.randf_range(0.78, 1.22), rng)
			added_tree_count += 1

	for i in range(2):
		var pebble_position := Vector3(rng.randf_range(-radius * 0.62, radius * 0.62), 0.35, rng.randf_range(-radius * 0.62, radius * 0.62))
		var pebble_near_plot := false
		for plot_offset in island_plot_offsets:
			if Vector2(pebble_position.x - plot_offset.x, pebble_position.z - plot_offset.z).length() < 2.15:
				pebble_near_plot = true
				break
		if pebble_near_plot:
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
		var low_quality := str(game.get("graphics_quality")) == "low"
		var added_rock := false if low_quality else bool(game.call("_add_nature_asset_to_parent", pebble_visual, "q-stylized-nature-rock-medium-1", Vector3.ZERO, rng.randf_range(0.38, 0.55), rng.randf_range(0.0, TAU)))
		if not added_rock:
			var fallback_pebble := MeshInstance3D.new()
			var pebble_mesh := SphereMesh.new()
			pebble_mesh.radius = 0.3
			pebble_mesh.height = 0.42
			pebble_mesh.radial_segments = 8
			pebble_mesh.rings = 4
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
	var low_quality := str(game.get("graphics_quality")) == "low"
	var packed := nature_scene_cache.get(path) as PackedScene
	if packed == null and not low_quality:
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
		for layer in range(1 if low_quality else 3):
			var crown := MeshInstance3D.new()
			var crown_mesh := CylinderMesh.new()
			crown_mesh.top_radius = 0.025 * scale_factor
			crown_mesh.bottom_radius = (0.52 - layer * 0.065) * scale_factor
			crown_mesh.height = (0.82 - layer * 0.06) * scale_factor
			crown_mesh.radial_segments = 7 if low_quality else 9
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

func _add_island_build_plot_markers_batched(parent: Node3D, centers: Array[Vector3], size: float) -> void:
	var floors: Array[Transform3D] = []
	var corners: Array[Transform3D] = []
	var strips: Array[Transform3D] = []
	var half := size * 0.5
	for center in centers:
		floors.append(Transform3D(Basis(), center + Vector3(0.0, 0.02, 0.0)))
		for corner_x in [-half, half]:
			for corner_z in [-half, half]:
				corners.append(Transform3D(Basis(), center + Vector3(corner_x, 0.12, corner_z)))
		strips.append(Transform3D(Basis().scaled(Vector3(size, 0.09, 0.12)), center + Vector3(0.0, 0.09, -half)))
		strips.append(Transform3D(Basis().scaled(Vector3(size, 0.09, 0.12)), center + Vector3(0.0, 0.09, half)))
		strips.append(Transform3D(Basis().scaled(Vector3(0.12, 0.09, size)), center + Vector3(-half, 0.09, 0.0)))
		strips.append(Transform3D(Basis().scaled(Vector3(0.12, 0.09, size)), center + Vector3(half, 0.09, 0.0)))
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(size - 0.20, 0.035, size - 0.20)
	var floor_material := _get_surface_material("stone", Color(0.68, 0.62, 0.48))
	game.call("_add_multimesh_batch", parent, floor_mesh, floor_material, floors, "Площадки спутниковых островов")
	var corner_mesh := BoxMesh.new()
	corner_mesh.size = Vector3(0.18, 0.18, 0.18)
	var border_material := game.call("_new_graphics_material") as StandardMaterial3D
	border_material.albedo_color = Color(0.77, 0.67, 0.43, 0.96)
	border_material.metallic = 0.38
	border_material.roughness = 0.62
	game.call("_add_multimesh_batch", parent, corner_mesh, border_material, corners, "Углы площадок спутников")
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3.ONE
	game.call("_add_multimesh_batch", parent, strip_mesh, border_material, strips, "Рамки площадок спутников")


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
	var target: Vector3 = game.get("camera_target")
	if candidate == last_orbit_camera and target.distance_squared_to(last_orbit_target) < 0.0001 and absf(orbit_yaw - last_orbit_yaw) < 0.01 and absf(orbit_pitch - last_orbit_pitch) < 0.01:
		return
	camera = candidate
	var yaw := deg_to_rad(orbit_yaw)
	var pitch := deg_to_rad(orbit_pitch)
	var distance := 34.0
	var offset := Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw)) * distance
	camera.global_position = target + offset
	camera.look_at(target, Vector3.UP)
	last_orbit_camera = camera
	last_orbit_target = target
	last_orbit_yaw = orbit_yaw
	last_orbit_pitch = orbit_pitch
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
	catalog_panel.anchor_top = 0.15
	catalog_panel.anchor_bottom = 0.83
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
	var categories := GridContainer.new()
	categories.columns = 3
	categories.add_theme_constant_override("h_separation", 5)
	categories.add_theme_constant_override("v_separation", 4)
	catalog_column.add_child(categories)
	var catalog_tabs := [
		{"title": "РЕСУРСЫ", "key": "Ресурсы"},
		{"title": "ПОСЕЛЕНИЕ", "key": "Поселение"},
		{"title": "ТОРГОВЛЯ", "key": "Торговля"},
		{"title": "ЗЕМЛИ", "key": "Земли"},
		{"title": "УЛУЧШЕНИЯ", "key": "Улучшения"}
	]
	for tab in catalog_tabs:
		_add_build_button(categories, str(tab.title), Callable(self, "_populate_catalog").bind(str(tab.key)), Vector2(88, 36))
	catalog_scroll = ScrollContainer.new()
	catalog_scroll.name = "CatalogDragScroll"
	catalog_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	catalog_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalog_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	catalog_scroll.custom_minimum_size = Vector2(0, 190)
	catalog_column.add_child(catalog_scroll)
	catalog_list = GridContainer.new()
	catalog_list.columns = 1
	catalog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_list.add_theme_constant_override("h_separation", 8)
	catalog_list.add_theme_constant_override("v_separation", 8)
	catalog_scroll.add_child(catalog_list)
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
	if is_instance_valid(catalog_scroll):
		catalog_scroll.scroll_vertical = 0
	if category == "Земли":
		_populate_territories_catalog()
		return
	if category == "Улучшения":
		_populate_upgrades_catalog()
		return
	var groups := {
		"Ресурсы": ["sawmill", "quarry", "farm", "workshop", "iron_mine"],
		"Поселение": ["house", "inn", "lighthouse", "herbal_garden", "observatory"],
		"Торговля": ["fishing_hut", "market_stall", "dock", "forge", "shipyard"]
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


func _upgrade_cost(current_level: int) -> Dictionary:
	if current_level <= 1:
		return {"wood": 16, "stone": 10, "iron": 0, "crystals": 0, "coins": 25}
	return {"wood": 30, "stone": 20, "iron": 3, "crystals": 1, "coins": 55}


func _can_afford_upgrade(cost: Dictionary) -> bool:
	return int(game.get("wood")) >= int(cost.wood) \
		and int(game.get("stone")) >= int(cost.stone) \
		and int(game.get("iron")) >= int(cost.iron) \
		and int(game.get("crystals")) >= int(cost.crystals) \
		and int(game.get("coins")) >= int(cost.coins)


func _populate_upgrades_catalog() -> void:
	if not is_instance_valid(catalog_list) or not is_instance_valid(game):
		return
	var found := 0
	for index in range(placed_buildings.size()):
		var building := placed_buildings[index]
		if not is_instance_valid(building):
			continue
		var kind := str(building.get_meta("building_type", ""))
		if not BUILDINGS.has(kind) or kind == "lighthouse":
			continue
		found += 1
		var data: Dictionary = BUILDINGS[kind]
		var level := clampi(int(building.get_meta("upgrade_level", 1)), 1, 3)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 112)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.075, 0.14, 0.16, 0.98)
		style.border_color = Color(0.63, 0.52, 0.32, 0.92)
		style.set_border_width_all(1)
		style.set_corner_radius_all(11)
		card.add_theme_stylebox_override("panel", style)
		catalog_list.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 3)
		card.add_child(column)
		var title := Label.new()
		title.text = "%s  •  УРОВЕНЬ %d/3" % [str(data.title), level]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.59))
		column.add_child(title)
		var status := Label.new()
		status.text = "Склад: %d/%d  •  Производство: %d за %.1f сек." % [
			int(building.get_meta("stored_output", 0)),
			int(building.get_meta("storage_capacity", data.capacity)),
			int(building.get_meta("production_amount", data.amount)),
			float(building.get_meta("production_interval", data.interval))
		]
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_font_size_override("font_size", 10)
		status.add_theme_color_override("font_color", Color(0.81, 0.88, 0.84))
		column.add_child(status)
		var detail := Label.new()
		detail.text = "Улучшение ускоряет производство и увеличивает вместимость склада."
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_font_size_override("font_size", 9)
		detail.add_theme_color_override("font_color", Color(0.72, 0.82, 0.81))
		column.add_child(detail)
		var upgrade := Button.new()
		if level >= 3:
			upgrade.text = "Максимальный уровень"
			upgrade.disabled = true
		else:
			var cost := _upgrade_cost(level)
			upgrade.text = "Улучшить  •  Д %d  К %d  Ж %d  Кр %d  М %d" % [
				int(cost.wood), int(cost.stone), int(cost.iron), int(cost.crystals), int(cost.coins)
			]
			upgrade.disabled = not _can_afford_upgrade(cost)
			upgrade.pressed.connect(Callable(self, "_upgrade_building").bind(index))
		upgrade.custom_minimum_size = Vector2(0, 30)
		upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrade.focus_mode = Control.FOCUS_NONE
		upgrade.add_theme_font_size_override("font_size", 10)
		column.add_child(upgrade)
	if found == 0:
		var empty := Label.new()
		empty.text = "Пока нечего улучшать. Сначала постройте хотя бы одно производственное здание."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 12)
		empty.add_theme_color_override("font_color", Color(0.81, 0.88, 0.84))
		catalog_list.add_child(empty)


func _upgrade_building(index: int) -> void:
	if not is_instance_valid(game) or index < 0 or index >= placed_buildings.size():
		return
	var building := placed_buildings[index]
	if not is_instance_valid(building):
		return
	var kind := str(building.get_meta("building_type", ""))
	if not BUILDINGS.has(kind):
		return
	var level := clampi(int(building.get_meta("upgrade_level", 1)), 1, 3)
	if level >= 3:
		return
	var cost := _upgrade_cost(level)
	if not _can_afford_upgrade(cost):
		game.call("_show_message", "Не хватает ресурсов для улучшения здания.")
		game.call("_play_sfx", "deny")
		return
	for resource in ["wood", "stone", "iron", "crystals", "coins"]:
		game.set(resource, int(game.get(resource)) - int(cost[resource]))
	level += 1
	_apply_building_production_stats(building, kind, level)
	_apply_upgrade_insignia(building, level)
	game.call("_show_message", "%s улучшено до %d-го уровня. Производство стало быстрее." % [str(BUILDINGS[kind].title), level])
	game.call("_play_sfx", "build")
	game.call("_update_ui")
	game.call("_save_game", false)
	_populate_catalog("Улучшения")


func _apply_building_production_stats(building: Node3D, kind: String, level: int) -> void:
	if not BUILDINGS.has(kind):
		return
	var data: Dictionary = BUILDINGS[kind]
	var safe_level := clampi(level, 1, 3)
	var base_amount := int(data.amount)
	var bonus := ceili(float(base_amount) * 0.25 * float(safe_level - 1))
	var interval := float(data.interval) * pow(0.92, float(safe_level - 1))
	var capacity := ceili(float(data.capacity) * (1.0 + 0.35 * float(safe_level - 1)))
	building.set_meta("upgrade_level", safe_level)
	building.set_meta("production_amount", base_amount + bonus)
	building.set_meta("production_interval", interval)
	building.set_meta("storage_capacity", capacity)
	building.set_meta("stored_output", clampi(int(building.get_meta("stored_output", 0)), 0, capacity))
	building.set_meta("production_progress", minf(float(building.get_meta("production_progress", 0.0)), interval * 0.99))


func _apply_upgrade_insignia(building: Node3D, level: int) -> void:
	var previous := building.get_node_or_null("UpgradeInsignia")
	if is_instance_valid(previous):
		previous.queue_free()
	if level <= 1:
		return
	var insignia := Node3D.new()
	insignia.name = "UpgradeInsignia"
	building.add_child(insignia)
	for mark in range(level - 1):
		_add_sphere_part(insignia, Vector3(-0.16 + float(mark) * 0.32, 0.34, 1.40), 0.105, Color(0.96, 0.76, 0.32), "metal")

func _populate_territories_catalog() -> void:
	if not is_instance_valid(catalog_list) or not is_instance_valid(game):
		return
	for key in ["east", "quiet", "north"]:
		var data: Dictionary = TERRITORIES[key]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 112)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color(0.07, 0.14, 0.16, 0.98)
		card_style.border_color = Color(0.63, 0.52, 0.32, 0.92)
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(11)
		card.add_theme_stylebox_override("panel", card_style)
		catalog_list.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 3)
		card.add_child(column)
		var title := Label.new()
		title.text = str(data.title)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 14)
		title.add_theme_color_override("font_color", Color(0.96, 0.84, 0.59))
		column.add_child(title)
		var description := Label.new()
		description.text = str(data.description)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.add_theme_font_size_override("font_size", 9)
		description.add_theme_color_override("font_color", Color(0.81, 0.88, 0.84))
		column.add_child(description)
		var cost := Label.new()
		cost.text = "Дерево %d • Камень %d • Кристалл %d • Монеты %d" % [int(data.wood), int(data.stone), int(data.crystals), int(data.coins)]
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost.add_theme_font_size_override("font_size", 9)
		column.add_child(cost)
		var owned := bool(game.get(str(data.flag)))
		var unlocked := int(game.get("expedition_count")) >= int(data.get("expeditions", 0))
		if bool(data.get("requires_lighthouse", false)):
			unlocked = bool(game.get("lighthouse_built"))
		var status := Label.new()
		status.text = "ТЕРРИТОРИЯ ПРИОБРЕТЕНА" if owned else ("ДОСТУПНА К ПОКУПКЕ" if unlocked else "УСЛОВИЕ: " + ("восстановить маяк" if data.get("requires_lighthouse", false) else "вернуться из %d экспедиций" % int(data.get("expeditions", 0))))
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.add_theme_font_size_override("font_size", 9)
		status.add_theme_color_override("font_color", Color(0.57, 0.83, 0.66) if owned else Color(0.82, 0.77, 0.61))
		column.add_child(status)
		var purchase := Button.new()
		purchase.text = "Земля освоена" if owned else "Купить участок архипелага"
		purchase.custom_minimum_size = Vector2(0, 30)
		purchase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		purchase.disabled = owned
		purchase.focus_mode = Control.FOCUS_NONE
		purchase.pressed.connect(Callable(self, "_buy_territory").bind(key))
		column.add_child(purchase)

func _buy_territory(key: String) -> void:
	if not TERRITORIES.has(key) or not is_instance_valid(game):
		return
	var data: Dictionary = TERRITORIES[key]
	var flag := str(data.flag)
	if bool(game.get(flag)):
		return
	var unlocked := int(game.get("expedition_count")) >= int(data.get("expeditions", 0))
	if bool(data.get("requires_lighthouse", false)):
		unlocked = bool(game.get("lighthouse_built"))
	if not unlocked:
		game.call("_show_message", "Эта земля пока недоступна. Выполните условие открытия.")
		game.call("_play_sfx", "deny")
		return
	if int(game.get("wood")) < int(data.wood) or int(game.get("stone")) < int(data.stone) or int(game.get("crystals")) < int(data.crystals) or int(game.get("coins")) < int(data.coins):
		game.call("_show_message", "Не хватает ресурсов и монет для покупки земли.")
		game.call("_play_sfx", "deny")
		return
	game.set("wood", int(game.get("wood")) - int(data.wood))
	game.set("stone", int(game.get("stone")) - int(data.stone))
	game.set("crystals", int(game.get("crystals")) - int(data.crystals))
	game.set("coins", int(game.get("coins")) - int(data.coins))
	game.set(flag, true)
	game.call("_show_message", "Земля «%s» приобретена. Открыто пять новых строительных площадок." % str(data.title))
	game.call("_play_sfx", "build")
	game.call("_update_ui")
	game.call("_save_game", false)
	_populate_catalog("Земли")

func _island_is_owned(island_name: String) -> bool:
	if island_name == "Центральный остров":
		return true
	if not is_instance_valid(game):
		return false
	match island_name:
		"Восточный мыс": return bool(game.get("territory_east_owned"))
		"Тихая бухта": return bool(game.get("territory_quiet_owned"))
		"Северный риф": return bool(game.get("territory_north_owned"))
	return false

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
	if kind == "observatory" and int(game.get("expedition_count")) < 1:
		game.call("_show_message", "Сначала откройте карту архипелага первой экспедицией.")
		game.call("_play_sfx", "deny")
		return
	if kind == "shipyard" and not bool(game.get("lighthouse_built")):
		game.call("_show_message", "Сначала восстановите маяк: верфь нужна для дальних маршрутов.")
		game.call("_play_sfx", "deny")
		return
	if kind == "lighthouse" and int(game.get("expedition_count")) < 1:
		game.call("_show_message", "Сначала отправьте первую морскую экспедицию и получите карту маршрутов.")
		game.call("_play_sfx", "deny")
		return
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
func _tick_building_visuals(delta: float) -> void:
	var visual_time := float(Time.get_ticks_msec()) * 0.001
	for building in placed_buildings:
		if not is_instance_valid(building):
			continue
		var telescope := building.get_node_or_null("ObservatoryTelescope") as Node3D
		if is_instance_valid(telescope):
			telescope.rotate_y(delta * 0.34)
		var crane := building.get_node_or_null("ShipyardCrane") as Node3D
		if is_instance_valid(crane):
			crane.rotate_y(delta * 0.16)
		var wheel := building.get_node_or_null("AnimatedWheel") as Node3D
		if is_instance_valid(wheel):
			wheel.rotate_z(delta * 1.65)
		var forge_light := building.get_node_or_null("ForgeFlickerLight") as OmniLight3D
		if is_instance_valid(forge_light):
			forge_light.light_energy = 0.72 + sin(visual_time * 7.0) * 0.12 + sin(visual_time * 13.0) * 0.07
		var beacon := building.get_node_or_null("LighthouseBeacon") as OmniLight3D
		if is_instance_valid(beacon):
			beacon.light_energy = 1.75 + sin(visual_time * 1.6) * 0.18
		for child in building.get_children():
			if child is MeshInstance3D and str(child.name).begins_with("ChimneyPuff"):
				var base_y := float(child.get_meta("base_y", child.position.y))
				var puff_phase := float(child.get_meta("phase", 0.0))
				child.position.y = base_y + sin(visual_time * 1.1 + puff_phase) * 0.10
				var fade := 0.85 + sin(visual_time * 0.8 + puff_phase) * 0.10
				child.scale = Vector3.ONE * fade

func _make_building_model(kind: String, preview: bool) -> Node3D:
	var root := Node3D.new()
	root.name = str(BUILDINGS[kind].title)
	match kind:
		"sawmill":
			_add_foundation(root, 2.85, 2.75)
			_add_box_part(root, Vector3(-0.15, 0.96, -0.02), Vector3(1.72, 1.35, 1.95), Color(0.69, 0.55, 0.37), "plaster")
			_add_frame_posts(root, 1.05, 0.98, 1.0, 0.16)
			_add_roof_pair(root, 2.65, 2.2, 1.05, 0.62, Color(0.48, 0.22, 0.16))
			_add_door(root, Vector3(-0.12, 0.78, 1.01), 0.55, 1.28)
			_add_window(root, Vector3(-0.78, 1.16, 1.01), Vector2(0.34, 0.42))
			_add_log_stack(root, Vector3(-0.92, 0.52, -0.62), 3, 0.20, 1.15)
			_add_log_stack(root, Vector3(-0.92, 0.92, -0.62), 2, 0.18, 1.15)
			_add_box_part(root, Vector3(0.80, 0.40, 0.72), Vector3(1.0, 0.15, 0.42), Color(0.48, 0.30, 0.17), "wood")
			_add_box_part(root, Vector3(0.80, 0.76, 0.72), Vector3(0.14, 0.62, 0.14), Color(0.34, 0.21, 0.12), "wood")
			var wheel := Node3D.new()
			wheel.name = "AnimatedWheel"
			wheel.position = Vector3(0.80, 0.98, 0.83)
			root.add_child(wheel)
			_add_cylinder_part(wheel, Vector3.ZERO, 0.39, 0.13, Color(0.55, 0.57, 0.56), "metal", Vector3(PI * 0.5, 0.0, 0.0))
			_add_cylinder_part(wheel, Vector3(0.0, 0.0, 0.08), 0.27, 0.10, Color(0.36, 0.39, 0.40), "metal", Vector3(PI * 0.5, 0.0, 0.0))
			for spoke in range(8):
				var angle := float(spoke) * TAU / 8.0
				_add_box_part(wheel, Vector3(cos(angle) * 0.18, sin(angle) * 0.18, 0.15), Vector3(0.055, 0.42, 0.08), Color(0.56, 0.58, 0.56), "metal", Vector3(0.0, 0.0, angle))
			_add_box_part(wheel, Vector3(0.0, 0.0, 0.20), Vector3(0.62, 0.08, 0.10), Color(0.26, 0.18, 0.12), "wood")
			_add_barrel(root, Vector3(0.98, 0.38, -0.95), 0.23, 0.58)
		"quarry":
			_add_foundation(root, 2.85, 2.75, Color(0.43, 0.45, 0.45))
			_add_box_part(root, Vector3(0.0, 0.95, -0.42), Vector3(1.75, 1.45, 1.42), Color(0.47, 0.49, 0.48), "stone")
			_add_box_part(root, Vector3(0.0, 0.80, 0.42), Vector3(1.35, 1.10, 0.18), Color(0.035, 0.045, 0.05), "metal")
			_add_box_part(root, Vector3(-0.79, 0.92, 0.46), Vector3(0.20, 1.45, 0.34), Color(0.38, 0.39, 0.37), "stone")
			_add_box_part(root, Vector3(0.79, 0.92, 0.46), Vector3(0.20, 1.45, 0.34), Color(0.38, 0.39, 0.37), "stone")
			_add_box_part(root, Vector3(0.0, 1.72, 0.46), Vector3(1.85, 0.20, 0.36), Color(0.29, 0.20, 0.13), "wood")
			_add_box_part(root, Vector3(-0.76, 1.66, 0.64), Vector3(0.13, 1.05, 0.13), Color(0.28, 0.19, 0.12), "wood")
			_add_box_part(root, Vector3(0.76, 1.66, 0.64), Vector3(0.13, 1.05, 0.13), Color(0.28, 0.19, 0.12), "wood")
			_add_cylinder_vertical(root, Vector3(0.0, 2.08, -0.28), 0.16, 0.18, Color(0.46, 0.48, 0.48), "metal")
			_add_cylinder_part(root, Vector3(0.0, 1.72, -0.28), 0.12, 0.22, Color(0.43, 0.45, 0.44), "metal", Vector3(PI * 0.5, 0.0, 0.0))
			_add_box_part(root, Vector3(0.0, 0.43, -1.02), Vector3(0.86, 0.32, 0.42), Color(0.35, 0.25, 0.16), "wood")
			_add_box_part(root, Vector3(0.0, 0.63, -1.02), Vector3(0.86, 0.06, 0.42), Color(0.50, 0.36, 0.22), "wood")
			_add_ore_pile(root, Vector3(-0.82, 0.30, -0.78), 5, Color(0.49, 0.44, 0.38))
			_add_ore_pile(root, Vector3(0.96, 0.30, -0.72), 4, Color(0.55, 0.56, 0.53))
			_add_beam_tool(root, Vector3(-0.96, 0.55, 0.15), Vector3(-0.62, 1.35, 0.15), 0.075, Color(0.30, 0.20, 0.13))
			_add_box_part(root, Vector3(-0.64, 1.38, 0.15), Vector3(0.45, 0.12, 0.14), Color(0.45, 0.48, 0.49), "metal", Vector3(0.0, 0.0, -0.42))
		"farm":
			_add_foundation(root, 2.9, 2.8, Color(0.46, 0.38, 0.24))
			for row in range(4):
				var row_z := -0.92 + float(row) * 0.58
				_add_box_part(root, Vector3(0.0, 0.20, row_z), Vector3(2.35, 0.10, 0.28), Color(0.34, 0.23, 0.13), "wood")
				for crop in range(6):
					var crop_x := -0.92 + float(crop) * 0.36
					_add_box_part(root, Vector3(crop_x, 0.43, row_z), Vector3(0.055, 0.48, 0.055), Color(0.30, 0.53, 0.22), "crop")
					_add_sphere_part(root, Vector3(crop_x + 0.06, 0.66, row_z), 0.10, Color(0.68, 0.75, 0.32), "crop")
			_add_fence(root, Vector3(-1.26, 0.35, -1.12), Vector3(1.26, 0.35, -1.12), 5)
			_add_fence(root, Vector3(-1.26, 0.35, 1.12), Vector3(1.26, 0.35, 1.12), 5)
			_add_box_part(root, Vector3(0.94, 0.40, 0.77), Vector3(0.55, 0.12, 0.46), Color(0.47, 0.31, 0.18), "wood")
			_add_box_part(root, Vector3(0.94, 0.79, 0.77), Vector3(0.55, 0.72, 0.46), Color(0.62, 0.37, 0.21), "wood")
			_add_roof_pair(root, 0.82, 1.40, 0.72, 0.27, Color(0.47, 0.24, 0.17))
			_add_barrel(root, Vector3(-0.94, 0.38, 0.76), 0.22, 0.55)
			_add_box_part(root, Vector3(-0.05, 0.65, -1.25), Vector3(0.08, 0.72, 0.08), Color(0.35, 0.24, 0.15), "wood")
			_add_box_part(root, Vector3(-0.05, 0.94, -1.25), Vector3(0.56, 0.10, 0.08), Color(0.68, 0.54, 0.31), "wood")
			_add_box_part(root, Vector3(-0.26, 0.91, -1.25), Vector3(0.12, 0.24, 0.08), Color(0.62, 0.45, 0.24), "wood")
			_add_sphere_part(root, Vector3(-0.18, 1.14, -1.25), 0.13, Color(0.72, 0.55, 0.34))
		"house":
			_add_residential_shell(root, false)
		"fishing_hut":
			_add_foundation(root, 2.85, 2.75, Color(0.40, 0.31, 0.20))
			for x in [-1.12, 1.12]:
				for z in [-1.04, 1.04]:
					_add_box_part(root, Vector3(x, 0.48, z), Vector3(0.13, 0.92, 0.13), Color(0.29, 0.20, 0.13), "wood")
			_add_box_part(root, Vector3(0.0, 0.88, 0.0), Vector3(2.25, 0.12, 2.20), Color(0.54, 0.36, 0.22), "wood")
			_add_residential_shell(root, true)
			_add_box_part(root, Vector3(-1.12, 0.85, -0.32), Vector3(0.10, 0.78, 0.10), Color(0.27, 0.18, 0.12), "wood")
			_add_box_part(root, Vector3(1.12, 0.85, -0.32), Vector3(0.10, 0.78, 0.10), Color(0.27, 0.18, 0.12), "wood")
			_add_beam_tool(root, Vector3(-1.08, 1.20, -0.32), Vector3(1.08, 1.20, -0.32), 0.07, Color(0.29, 0.19, 0.12))
			_add_box_part(root, Vector3(-0.93, 1.22, 1.25), Vector3(0.72, 0.08, 0.30), Color(0.65, 0.45, 0.28), "wood")
			_add_barrel(root, Vector3(0.95, 0.38, -1.15), 0.22, 0.58)
			_add_box_part(root, Vector3(-0.92, 1.58, 0.95), Vector3(0.42, 0.05, 0.04), Color(0.85, 0.80, 0.65), "canvas")
		"workshop":
			_add_residential_shell(root, false)
			_add_chimney(root, Vector3(-0.76, 2.1, -0.58), 0.42, 1.05, Color(0.39, 0.40, 0.39))
			_add_box_part(root, Vector3(0.70, 0.45, 0.72), Vector3(0.92, 0.16, 0.48), Color(0.35, 0.23, 0.14), "wood")
			_add_box_part(root, Vector3(0.70, 0.83, 0.72), Vector3(0.12, 0.62, 0.12), Color(0.28, 0.18, 0.11), "wood")
			_add_box_part(root, Vector3(0.70, 1.10, 0.72), Vector3(0.92, 0.10, 0.48), Color(0.42, 0.27, 0.16), "wood")
			_add_box_part(root, Vector3(0.48, 0.65, 1.01), Vector3(0.38, 0.28, 0.10), Color(0.54, 0.56, 0.55), "metal")
			_add_beam_tool(root, Vector3(-0.56, 0.60, 0.79), Vector3(-0.25, 1.27, 0.79), 0.075, Color(0.29, 0.20, 0.13))
			_add_box_part(root, Vector3(-0.20, 1.31, 0.78), Vector3(0.38, 0.10, 0.10), Color(0.58, 0.60, 0.59), "metal")
			_add_box_part(root, Vector3(0.98, 1.42, -0.80), Vector3(0.42, 0.12, 0.42), Color(0.63, 0.27, 0.12), "metal")
			_add_glow(root, Vector3(0.98, 1.42, -0.56), 0.20, Color(1.0, 0.30, 0.08))
			_add_crate(root, Vector3(-0.90, 0.34, -0.93), 0.47, Color(0.48, 0.31, 0.17))
		"iron_mine":
			_add_foundation(root, 2.9, 2.8, Color(0.40, 0.41, 0.41))
			_add_box_part(root, Vector3(0.0, 0.84, 0.55), Vector3(1.82, 1.30, 0.20), Color(0.28, 0.29, 0.28), "stone")
			_add_box_part(root, Vector3(0.0, 0.72, 0.70), Vector3(1.14, 1.0, 0.12), Color(0.025, 0.035, 0.04), "metal")
			_add_box_part(root, Vector3(-0.70, 0.92, 0.73), Vector3(0.15, 1.30, 0.18), Color(0.27, 0.19, 0.12), "wood")
			_add_box_part(root, Vector3(0.70, 0.92, 0.73), Vector3(0.15, 1.30, 0.18), Color(0.27, 0.19, 0.12), "wood")
			_add_box_part(root, Vector3(0.0, 1.55, 0.73), Vector3(1.72, 0.17, 0.25), Color(0.26, 0.18, 0.12), "wood")
			_add_beam_tool(root, Vector3(-0.75, 0.58, 0.30), Vector3(-0.75, 1.58, 0.30), 0.09, Color(0.25, 0.17, 0.11))
			_add_beam_tool(root, Vector3(0.75, 0.58, 0.30), Vector3(0.75, 1.58, 0.30), 0.09, Color(0.25, 0.17, 0.11))
			_add_cylinder_vertical(root, Vector3(0.0, 1.98, -0.12), 0.16, 0.14, Color(0.53, 0.55, 0.54), "metal")
			_add_cylinder_part(root, Vector3(0.0, 1.98, 0.01), 0.28, 0.12, Color(0.37, 0.39, 0.38), "wood", Vector3(PI * 0.5, 0.0, 0.0))
			_add_rope_line(root, Vector3(0.0, 1.96, 0.12), Vector3(0.0, 0.62, 0.74), 0.025, Color(0.70, 0.57, 0.36))
			_add_crate(root, Vector3(-0.84, 0.37, -0.78), 0.48, Color(0.49, 0.32, 0.18))
			_add_ore_pile(root, Vector3(0.82, 0.30, -0.76), 6, Color(0.55, 0.31, 0.18))
		"forge":
			_add_residential_shell(root, false)
			_add_chimney(root, Vector3(-0.72, 2.12, -0.55), 0.58, 1.28, Color(0.34, 0.34, 0.33))
			_add_box_part(root, Vector3(0.67, 0.88, 0.86), Vector3(1.0, 1.1, 0.48), Color(0.34, 0.34, 0.33), "stone")
			_add_box_part(root, Vector3(0.67, 0.72, 1.12), Vector3(0.60, 0.58, 0.08), Color(0.035, 0.028, 0.025), "metal")
			_add_glow(root, Vector3(0.67, 0.67, 1.20), 0.31, Color(1.0, 0.23, 0.045))
			_add_glow(root, Vector3(0.67, 0.94, 1.21), 0.14, Color(1.0, 0.52, 0.09))
			var forge_flicker := OmniLight3D.new()
			forge_flicker.name = "ForgeFlickerLight"
			forge_flicker.position = Vector3(0.67, 0.90, 1.30)
			forge_flicker.light_color = Color(1.0, 0.31, 0.08)
			forge_flicker.light_energy = 0.72
			forge_flicker.omni_range = 4.0
			root.add_child(forge_flicker)
			_add_box_part(root, Vector3(-0.50, 0.48, 0.87), Vector3(0.64, 0.22, 0.44), Color(0.24, 0.25, 0.25), "metal")
			_add_box_part(root, Vector3(-0.50, 0.66, 0.87), Vector3(0.30, 0.18, 0.32), Color(0.42, 0.44, 0.44), "metal")
			_add_beam_tool(root, Vector3(-0.92, 0.72, 0.70), Vector3(-0.72, 1.45, 0.70), 0.08, Color(0.34, 0.23, 0.14))
			_add_box_part(root, Vector3(-0.66, 1.50, 0.70), Vector3(0.38, 0.09, 0.10), Color(0.54, 0.57, 0.57), "metal")
			_add_ore_pile(root, Vector3(0.92, 0.28, -0.83), 5, Color(0.35, 0.31, 0.28))
		"market_stall":
			_add_foundation(root, 2.8, 2.7)
			_add_box_part(root, Vector3(0.0, 0.34, 0.0), Vector3(2.40, 0.16, 2.25), Color(0.43, 0.27, 0.15), "wood")
			for x in [-1.05, 1.05]:
				for z in [-0.92, 0.92]:
					_add_box_part(root, Vector3(x, 1.18, z), Vector3(0.12, 1.72, 0.12), Color(0.30, 0.19, 0.11), "wood")
			_add_box_part(root, Vector3(0.0, 1.98, 0.0), Vector3(2.55, 0.13, 2.30), Color(0.74, 0.40, 0.25), "canvas")
			for i in range(5):
				var stripe_x := -1.0 + float(i) * 0.50
				_add_box_part(root, Vector3(stripe_x, 2.00, 0.02), Vector3(0.25, 0.035, 2.12), Color(0.76, 0.32, 0.23) if i % 2 == 0 else Color(0.88, 0.82, 0.66), "canvas")
			_add_box_part(root, Vector3(0.0, 0.72, 0.95), Vector3(2.06, 0.12, 0.24), Color(0.29, 0.18, 0.11), "wood")
			_add_box_part(root, Vector3(0.0, 0.96, 0.95), Vector3(2.06, 0.38, 0.16), Color(0.62, 0.43, 0.27), "wood")
			_add_crate(root, Vector3(-0.78, 0.45, -0.52), 0.48, Color(0.51, 0.32, 0.18))
			_add_crate(root, Vector3(0.78, 0.45, -0.52), 0.48, Color(0.45, 0.29, 0.17))
			_add_barrel(root, Vector3(-0.96, 0.38, 0.55), 0.20, 0.58)
			for i in range(4):
				_add_sphere_part(root, Vector3(-0.60 + float(i) * 0.40, 1.20, 1.04), 0.12, [Color(0.78, 0.22, 0.12), Color(0.89, 0.66, 0.21), Color(0.36, 0.62, 0.27), Color(0.68, 0.39, 0.22)][i], "crop")
			_add_box_part(root, Vector3(0.0, 2.10, -1.12), Vector3(0.78, 0.28, 0.10), Color(0.36, 0.22, 0.13), "wood")
			_add_box_part(root, Vector3(0.0, 2.10, -1.18), Vector3(0.56, 0.14, 0.06), Color(0.89, 0.77, 0.51), "plaster")
		"inn":
			_add_residential_shell(root, true)
			_add_box_part(root, Vector3(0.0, 2.06, 1.12), Vector3(2.55, 0.16, 0.44), Color(0.37, 0.24, 0.15), "wood")
			_add_box_part(root, Vector3(0.0, 2.36, 1.12), Vector3(2.55, 0.10, 0.10), Color(0.29, 0.18, 0.11), "wood")
			for x in [-1.12, -0.56, 0.0, 0.56, 1.12]:
				_add_box_part(root, Vector3(x, 2.23, 1.28), Vector3(0.07, 0.34, 0.07), Color(0.29, 0.18, 0.11), "wood")
			_add_box_part(root, Vector3(0.0, 1.62, 1.01), Vector3(0.88, 0.12, 0.22), Color(0.43, 0.25, 0.15), "wood")
			_add_box_part(root, Vector3(0.0, 1.85, 1.05), Vector3(0.15, 0.12, 0.08), Color(0.90, 0.72, 0.44), "canvas")
			_add_box_part(root, Vector3(0.0, 2.65, 1.25), Vector3(0.80, 0.38, 0.08), Color(0.32, 0.18, 0.12), "wood")
			_add_box_part(root, Vector3(0.0, 2.65, 1.31), Vector3(0.62, 0.24, 0.04), Color(0.85, 0.68, 0.40), "plaster")
			_add_barrel(root, Vector3(1.06, 0.38, -1.05), 0.22, 0.60)
			_add_crate(root, Vector3(-1.02, 0.38, -1.00), 0.42, Color(0.48, 0.30, 0.17))
		"dock":
			_add_foundation(root, 2.95, 2.90, Color(0.38, 0.29, 0.19))
			_add_box_part(root, Vector3(0.0, 0.20, -0.25), Vector3(2.82, 0.20, 2.35), Color(0.42, 0.28, 0.17), "wood")
			for x in [-1.18, -0.40, 0.40, 1.18]:
				_add_box_part(root, Vector3(x, 0.30, -0.20), Vector3(0.14, 0.46, 2.48), Color(0.29, 0.19, 0.12), "wood")
			for z in [-1.20, 0.70]:
				for x in [-1.28, 1.28]:
					_add_box_part(root, Vector3(x, 0.12, z), Vector3(0.20, 0.72, 0.20), Color(0.25, 0.17, 0.11), "wood")
			_add_crate(root, Vector3(-0.78, 0.56, -0.66), 0.50, Color(0.48, 0.31, 0.17))
			_add_crate(root, Vector3(0.75, 0.56, -0.72), 0.50, Color(0.51, 0.33, 0.18))
			_add_barrel(root, Vector3(0.0, 0.38, 0.68), 0.23, 0.64)
			_add_box_part(root, Vector3(0.0, 0.35, 1.25), Vector3(0.72, 0.12, 0.52), Color(0.33, 0.22, 0.14), "wood")
			_add_cylinder_vertical(root, Vector3(0.0, 0.95, 1.18), 0.055, 1.35, Color(0.31, 0.20, 0.12), "wood")
			_add_box_part(root, Vector3(0.20, 1.12, 1.18), Vector3(0.42, 0.50, 0.05), Color(0.88, 0.82, 0.67), "canvas")
			_add_rope_line(root, Vector3(-1.24, 0.72, 0.78), Vector3(1.24, 0.72, 0.78), 0.025, Color(0.72, 0.59, 0.40))
		"lighthouse":
			_add_foundation(root, 2.9, 2.8, Color(0.49, 0.48, 0.43))
			_add_cylinder_vertical(root, Vector3(0.0, 1.05, 0.0), 0.82, 1.55, Color(0.80, 0.73, 0.58), "plaster")
			_add_cylinder_vertical(root, Vector3(0.0, 2.20, 0.0), 0.66, 0.95, Color(0.76, 0.24, 0.17), "plaster")
			_add_cylinder_vertical(root, Vector3(0.0, 2.94, 0.0), 0.56, 0.56, Color(0.83, 0.76, 0.61), "plaster")
			_add_cylinder_vertical(root, Vector3(0.0, 3.28, 0.0), 0.65, 0.16, Color(0.29, 0.21, 0.15), "wood")
			_add_cylinder_vertical(root, Vector3(0.0, 3.57, 0.0), 0.45, 0.48, Color(0.16, 0.22, 0.24), "glass")
			_add_cylinder_vertical(root, Vector3(0.0, 3.84, 0.0), 0.55, 0.10, Color(0.30, 0.22, 0.15), "metal")
			_add_cylinder_vertical(root, Vector3(0.0, 4.12, 0.0), 0.28, 0.52, Color(0.37, 0.24, 0.16), "roof")
			_add_box_part(root, Vector3(0.0, 1.02, 0.82), Vector3(0.32, 0.64, 0.10), Color(0.28, 0.20, 0.13), "wood")
			_add_window(root, Vector3(0.0, 2.92, 0.59), Vector2(0.35, 0.44))
			_add_glow(root, Vector3(0.0, 3.56, 0.0), 0.22, Color(0.50, 0.86, 1.0))
			var lighthouse_light := OmniLight3D.new()
			lighthouse_light.name = "LighthouseBeacon"
			lighthouse_light.position = Vector3(0.0, 3.60, 0.0)
			lighthouse_light.light_color = Color(0.48, 0.82, 1.0)
			lighthouse_light.light_energy = 2.2
			lighthouse_light.omni_range = 10.0
			root.add_child(lighthouse_light)
		"herbal_garden":
			_add_foundation(root, 3.05, 2.95, Color(0.43, 0.38, 0.27))
			for row in range(3):
				var z := -0.84 + float(row) * 0.82
				_add_box_part(root, Vector3(0.0, 0.34, z), Vector3(2.36, 0.24, 0.58), Color(0.39, 0.25, 0.15), "wood")
				_add_box_part(root, Vector3(0.0, 0.48, z), Vector3(2.18, 0.10, 0.42), Color(0.31, 0.24, 0.14), "crop")
				for plant in range(5):
					var x := -0.84 + float(plant) * 0.42
					_add_cylinder_vertical(root, Vector3(x, 0.76, z), 0.035, 0.46, Color(0.27, 0.48, 0.22), "crop")
					_add_sphere_part(root, Vector3(x - 0.10, 0.82, z), 0.12, Color(0.40, 0.62, 0.28), "crop")
					_add_sphere_part(root, Vector3(x + 0.10, 0.90, z + 0.04), 0.11, Color(0.56, 0.69, 0.33), "crop")
			for x in [-1.22, 1.22]:
				_add_box_part(root, Vector3(x, 1.24, -1.02), Vector3(0.10, 1.72, 0.10), Color(0.32, 0.22, 0.13), "wood")
				_add_box_part(root, Vector3(x, 1.24, 1.02), Vector3(0.10, 1.72, 0.10), Color(0.32, 0.22, 0.13), "wood")
			_add_beam_tool(root, Vector3(-1.22, 2.02, 0.0), Vector3(1.22, 2.02, 0.0), 0.075, Color(0.33, 0.23, 0.14))
			_add_barrel(root, Vector3(-1.08, 0.48, 0.98), 0.22, 0.58)
			_add_crate(root, Vector3(1.03, 0.48, 0.96), 0.42, Color(0.45, 0.31, 0.18))
		"observatory":
			_add_foundation(root, 3.05, 3.0, Color(0.46, 0.47, 0.45))
			_add_cylinder_vertical(root, Vector3(0.0, 1.04, 0.0), 0.94, 1.58, Color(0.72, 0.65, 0.51), "plaster")
			_add_cylinder_vertical(root, Vector3(0.0, 1.90, 0.0), 1.02, 0.18, Color(0.34, 0.28, 0.21), "wood")
			_add_cylinder_vertical(root, Vector3(0.0, 2.18, 0.0), 0.78, 0.48, Color(0.28, 0.34, 0.39), "roof")
			_add_cylinder_vertical(root, Vector3(0.0, 2.47, 0.0), 0.90, 0.12, Color(0.68, 0.57, 0.36), "metal")
			_add_window(root, Vector3(0.0, 1.12, 0.91), Vector2(0.36, 0.52))
			var telescope := Node3D.new()
			telescope.name = "ObservatoryTelescope"
			telescope.position = Vector3(0.0, 2.10, 0.0)
			root.add_child(telescope)
			_add_beam_tool(telescope, Vector3(0.0, 0.22, 0.0), Vector3(0.62, 0.72, 0.0), 0.13, Color(0.42, 0.48, 0.53))
			_add_cylinder_part(telescope, Vector3(0.62, 0.72, 0.0), 0.15, 0.54, Color(0.65, 0.69, 0.72), "metal", Vector3(0.0, 0.0, -0.76))
			_add_glow(root, Vector3(0.0, 2.70, 0.0), 0.18, Color(0.55, 0.82, 1.0))
			_add_box_part(root, Vector3(0.0, 0.48, 1.34), Vector3(0.64, 0.10, 0.10), Color(0.43, 0.29, 0.17), "wood")
		"shipyard":
			_add_foundation(root, 3.20, 3.10, Color(0.41, 0.35, 0.27))
			_add_box_part(root, Vector3(0.0, 0.30, 0.0), Vector3(2.92, 0.18, 2.80), Color(0.40, 0.27, 0.17), "wood")
			for x in [-1.16, 1.16]:
				_add_box_part(root, Vector3(x, 1.12, -0.50), Vector3(0.16, 1.82, 0.16), Color(0.30, 0.19, 0.12), "wood")
				_add_box_part(root, Vector3(x, 1.12, 0.88), Vector3(0.16, 1.82, 0.16), Color(0.30, 0.19, 0.12), "wood")
			for z in [-0.50, 0.88]:
				_add_beam_tool(root, Vector3(-1.16, 2.02, z), Vector3(1.16, 2.02, z), 0.085, Color(0.31, 0.20, 0.12))
			_add_box_part(root, Vector3(0.0, 0.56, 0.25), Vector3(1.74, 0.32, 0.74), Color(0.48, 0.30, 0.18), "wood")
			_add_box_part(root, Vector3(0.0, 0.78, 0.25), Vector3(1.34, 0.16, 0.52), Color(0.62, 0.40, 0.22), "wood")
			_add_box_part(root, Vector3(0.0, 1.16, 0.25), Vector3(0.12, 1.08, 0.12), Color(0.28, 0.18, 0.11), "wood")
			_add_box_part(root, Vector3(-0.42, 1.30, 0.25), Vector3(0.78, 0.74, 0.055), Color(0.83, 0.78, 0.65), "canvas")
			_add_box_part(root, Vector3(0.45, 1.28, 0.25), Vector3(0.76, 0.68, 0.055), Color(0.76, 0.34, 0.25), "canvas")
			var crane := Node3D.new()
			crane.name = "ShipyardCrane"
			crane.position = Vector3(0.0, 1.98, -0.52)
			root.add_child(crane)
			_add_cylinder_vertical(crane, Vector3(0.0, 0.30, 0.0), 0.12, 0.62, Color(0.35, 0.24, 0.15), "wood")
			_add_beam_tool(crane, Vector3(0.0, 0.58, 0.0), Vector3(0.72, 0.58, 0.0), 0.075, Color(0.36, 0.24, 0.15))
			_add_rope_line(crane, Vector3(0.68, 0.56, 0.0), Vector3(0.68, -0.32, 0.0), 0.025, Color(0.77, 0.66, 0.49))
			_add_cylinder_vertical(crane, Vector3(0.70, -0.40, 0.0), 0.13, 0.22, Color(0.56, 0.59, 0.58), "metal")
			_add_barrel(root, Vector3(-1.02, 0.47, -1.02), 0.21, 0.56)
			_add_crate(root, Vector3(1.03, 0.46, -1.02), 0.45, Color(0.46, 0.30, 0.17))
	if preview:
		_set_preview_material(root, Color(0.20, 0.92, 0.53, 0.48))
	return root

func _add_foundation(parent: Node3D, width: float, depth: float, color: Color = Color(0.47, 0.49, 0.47)) -> void:
	_add_box_part(parent, Vector3(0.0, 0.12, 0.0), Vector3(width, 0.22, depth), color, "stone")
	_add_box_part(parent, Vector3(0.0, 0.27, 0.0), Vector3(width - 0.12, 0.08, depth - 0.12), Color(0.40, 0.26, 0.15), "wood")
	for x in [-width * 0.5 + 0.12, width * 0.5 - 0.12]:
		for z in [-depth * 0.5 + 0.12, depth * 0.5 - 0.12]:
			_add_box_part(parent, Vector3(x, 0.34, z), Vector3(0.20, 0.18, 0.20), Color(0.39, 0.40, 0.39), "stone")

func _add_frame_posts(parent: Node3D, half_x: float, center_y: float, half_z: float, post_width: float) -> void:
	for x in [-half_x, half_x]:
		for z in [-half_z, half_z]:
			_add_box_part(parent, Vector3(x, center_y, z), Vector3(post_width, 1.55, post_width), Color(0.29, 0.18, 0.11), "wood")
	for z in [-half_z, half_z]:
		_add_box_part(parent, Vector3(0.0, center_y + 0.74, z), Vector3(half_x * 2.0 + post_width, 0.13, post_width), Color(0.29, 0.18, 0.11), "wood")

func _add_residential_shell(parent: Node3D, two_storey: bool) -> void:
	_add_foundation(parent, 2.86, 2.78)
	var wall_height := 1.62 if not two_storey else 1.95
	_add_box_part(parent, Vector3(0.0, 0.27 + wall_height * 0.5, 0.0), Vector3(2.20, wall_height, 1.95), Color(0.73, 0.63, 0.45), "plaster")
	_add_frame_posts(parent, 1.12, 1.04 if not two_storey else 1.20, 1.00, 0.14)
	_add_box_part(parent, Vector3(0.0, wall_height + 0.34, 0.0), Vector3(2.32, 0.14, 2.06), Color(0.31, 0.20, 0.13), "wood")
	_add_roof_pair(parent, 2.88, 2.40 if not two_storey else 2.72, 1.02, 0.68, Color(0.49, 0.22, 0.16))
	_add_door(parent, Vector3(0.0, 0.84, 1.02), 0.55, 1.28)
	_add_window(parent, Vector3(-0.76, 1.18, 1.02), Vector2(0.42, 0.50))
	_add_window(parent, Vector3(0.76, 1.18, 1.02), Vector2(0.42, 0.50))
	if two_storey:
		_add_window(parent, Vector3(-0.73, 2.04, 1.02), Vector2(0.40, 0.44))
		_add_window(parent, Vector3(0.73, 2.04, 1.02), Vector2(0.40, 0.44))
	_add_chimney(parent, Vector3(-0.82, 2.02 if not two_storey else 2.35, -0.60), 0.38, 0.98, Color(0.40, 0.39, 0.36))

func _add_roof_pair(parent: Node3D, width: float, ridge_y: float, half_depth: float, slope: float, roof_color: Color) -> void:
	_add_box_part(parent, Vector3(0.0, ridge_y - 0.24, -half_depth * 0.5), Vector3(width, 0.16, half_depth * 1.16), roof_color, "roof", Vector3(-slope, 0.0, 0.0))
	_add_box_part(parent, Vector3(0.0, ridge_y - 0.24, half_depth * 0.5), Vector3(width, 0.16, half_depth * 1.16), roof_color, "roof", Vector3(slope, 0.0, 0.0))
	_add_box_part(parent, Vector3(0.0, ridge_y + 0.05, 0.0), Vector3(width + 0.12, 0.13, 0.14), Color(0.30, 0.18, 0.11), "wood")
	for x in [-width * 0.5, width * 0.5]:
		_add_box_part(parent, Vector3(x, ridge_y - 0.40, 0.0), Vector3(0.12, 0.74, half_depth * 2.0), Color(0.31, 0.18, 0.11), "wood", Vector3(slope * 0.5, 0.0, 0.0))

func _add_door(parent: Node3D, center: Vector3, width: float, height: float) -> void:
	_add_box_part(parent, center + Vector3(-width * 0.5 - 0.05, height * 0.5, 0.0), Vector3(0.10, height + 0.12, 0.12), Color(0.30, 0.18, 0.11), "wood")
	_add_box_part(parent, center + Vector3(width * 0.5 + 0.05, height * 0.5, 0.0), Vector3(0.10, height + 0.12, 0.12), Color(0.30, 0.18, 0.11), "wood")
	_add_box_part(parent, center + Vector3(0.0, height + 0.04, 0.0), Vector3(width + 0.20, 0.11, 0.12), Color(0.30, 0.18, 0.11), "wood")
	_add_box_part(parent, center + Vector3(0.0, 0.0, 0.05), Vector3(width, height, 0.07), Color(0.42, 0.25, 0.15), "wood")
	for board in range(3):
		_add_box_part(parent, center + Vector3(-width * 0.31 + float(board) * width * 0.31, 0.0, 0.095), Vector3(0.025, height - 0.10, 0.015), Color(0.26, 0.15, 0.09), "wood")
	_add_sphere_part(parent, center + Vector3(width * 0.31, 0.0, 0.15), 0.055, Color(0.88, 0.67, 0.34), "metal")

func _add_window(parent: Node3D, center: Vector3, size: Vector2) -> void:
	var w := size.x
	var h := size.y
	_add_box_part(parent, center, Vector3(w, h, 0.055), Color(0.17, 0.23, 0.25), "glass")
	for x in [-w * 0.5, w * 0.5]:
		_add_box_part(parent, center + Vector3(x, 0.0, 0.045), Vector3(0.065, h + 0.12, 0.11), Color(0.31, 0.19, 0.11), "wood")
	for y in [-h * 0.5, h * 0.5]:
		_add_box_part(parent, center + Vector3(0.0, y, 0.045), Vector3(w + 0.12, 0.065, 0.11), Color(0.31, 0.19, 0.11), "wood")
	_add_box_part(parent, center + Vector3(0.0, 0.0, 0.11), Vector3(0.035, h, 0.045), Color(0.30, 0.19, 0.12), "wood")
	_add_box_part(parent, center + Vector3(0.0, 0.0, 0.11), Vector3(w, 0.035, 0.045), Color(0.30, 0.19, 0.12), "wood")

func _add_chimney(parent: Node3D, base: Vector3, width: float, height: float, color: Color) -> void:
	_add_box_part(parent, base + Vector3(0.0, height * 0.5, 0.0), Vector3(width, height, width), color, "stone")
	_add_box_part(parent, base + Vector3(0.0, height, 0.0), Vector3(width + 0.15, 0.12, width + 0.15), Color(0.34, 0.32, 0.29), "stone")
	for i in range(3):
		var puff := _add_sphere_part(parent, base + Vector3(0.05 * float(i - 1), height + 0.28 + 0.10 * float(i % 2), 0.0), 0.11, Color(0.55, 0.59, 0.60), "smoke")
		puff.name = "ChimneyPuff_%d" % i
		puff.set_meta("base_y", puff.position.y)
		puff.set_meta("phase", float(i) * 1.9)

func _add_barrel(parent: Node3D, base: Vector3, radius: float, height: float) -> void:
	_add_cylinder_vertical(parent, base + Vector3(0.0, height * 0.5, 0.0), radius, height, Color(0.47, 0.29, 0.16), "wood")
	for level in [0.18, 0.50, 0.82]:
		_add_cylinder_vertical(parent, base + Vector3(0.0, height * level, 0.0), radius * 1.04, 0.045, Color(0.30, 0.32, 0.32), "metal")
	_add_cylinder_vertical(parent, base + Vector3(0.0, height + 0.025, 0.0), radius * 0.92, 0.05, Color(0.55, 0.37, 0.22), "wood")

func _add_crate(parent: Node3D, base: Vector3, size: float, color: Color) -> void:
	_add_box_part(parent, base + Vector3(0.0, size * 0.5, 0.0), Vector3(size, size, size), color, "wood")
	_add_box_part(parent, base + Vector3(0.0, size * 0.5, size * 0.5 + 0.018), Vector3(size * 0.12, size * 0.96, 0.035), Color(0.30, 0.18, 0.10), "wood", Vector3(0.0, 0.0, 0.48))
	_add_box_part(parent, base + Vector3(0.0, size * 0.5, size * 0.5 + 0.020), Vector3(size * 0.12, size * 0.96, 0.035), Color(0.30, 0.18, 0.10), "wood", Vector3(0.0, 0.0, -0.48))

func _add_log_stack(parent: Node3D, base: Vector3, count: int, radius: float, length: float) -> void:
	for i in range(count):
		var log := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = length
		mesh.radial_segments = 10
		log.mesh = mesh
		log.material_override = _get_surface_material("wood", Color(0.57, 0.36, 0.20))
		log.position = base + Vector3(0.0, float(i) * radius * 1.8, float(i % 2) * 0.08)
		log.rotation.z = PI * 0.5
		parent.add_child(log)
		_add_cylinder_part(parent, log.position + Vector3(-length * 0.5, 0.0, 0.0), radius * 0.72, 0.035, Color(0.77, 0.59, 0.36), "wood", Vector3(PI * 0.5, 0.0, 0.0))

func _add_ore_pile(parent: Node3D, center: Vector3, count: int, color: Color) -> void:
	for i in range(count):
		var angle := float(i) * TAU / float(maxi(count, 1))
		var radius := 0.18 + float(i % 3) * 0.09
		_add_sphere_part(parent, center + Vector3(cos(angle) * radius, 0.14 + float(i % 2) * 0.10, sin(angle) * radius), 0.16 + float(i % 3) * 0.025, color, "stone")

func _add_fence(parent: Node3D, start: Vector3, finish: Vector3, sections: int) -> void:
	for i in range(sections):
		var t := float(i) / float(maxi(sections - 1, 1))
		var point := start.lerp(finish, t)
		_add_box_part(parent, point + Vector3(0.0, 0.40, 0.0), Vector3(0.10, 0.78, 0.10), Color(0.30, 0.19, 0.11), "wood")
	for y in [0.22, 0.59]:
		_add_box_part(parent, Vector3((start.x + finish.x) * 0.5, y, (start.z + finish.z) * 0.5), Vector3(absf(finish.x - start.x) + 0.08, 0.075, 0.08), Color(0.38, 0.24, 0.14), "wood")

func _add_beam_tool(parent: Node3D, start: Vector3, finish: Vector3, width: float, color: Color) -> void:
	var direction := finish - start
	var beam := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, direction.length(), width)
	beam.mesh = mesh
	beam.material_override = _get_surface_material("wood", color)
	beam.position = (start + finish) * 0.5
	beam.quaternion = Quaternion(Vector3.UP, direction.normalized())
	parent.add_child(beam)

func _add_rope_line(parent: Node3D, start: Vector3, finish: Vector3, radius: float, color: Color) -> void:
	var direction := finish - start
	var rope := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 6
	rope.mesh = mesh
	rope.material_override = _get_surface_material("rope", color)
	rope.position = (start + finish) * 0.5
	rope.quaternion = Quaternion(Vector3.UP, direction.normalized())
	parent.add_child(rope)

func _add_glow(parent: Node3D, position: Vector3, radius: float, color: Color) -> void:
	_add_sphere_part(parent, position, radius, color, "glow")
	var light := OmniLight3D.new()
	light.position = position
	light.light_color = color
	light.light_energy = 0.32
	light.omni_range = 2.4
	parent.add_child(light)

func _add_cylinder_vertical(parent: Node3D, position: Vector3, radius: float, height: float, color: Color, surface: String = "wood") -> void:
	var cylinder := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.92
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	cylinder.mesh = mesh
	cylinder.material_override = _get_surface_material(surface, color)
	cylinder.position = position
	parent.add_child(cylinder)

func _add_cylinder_part(parent: Node3D, position: Vector3, radius: float, height: float, color: Color, surface: String = "wood", rotation: Vector3 = Vector3(PI * 0.5, 0.0, 0.0)) -> void:
	var cylinder := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.92
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	cylinder.mesh = mesh
	cylinder.material_override = _get_surface_material(surface, color)
	cylinder.position = position
	cylinder.rotation = rotation
	parent.add_child(cylinder)

func _add_box_part(parent: Node3D, position: Vector3, size: Vector3, color: Color, surface: String = "auto", rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	var chosen_surface := surface
	if chosen_surface == "auto":
		var channel_min := minf(color.r, minf(color.g, color.b))
		var channel_max := maxf(color.r, maxf(color.g, color.b))
		chosen_surface = "stone" if channel_max - channel_min < 0.13 else "wood"
	part.material_override = _get_surface_material(chosen_surface, color)
	part.position = position
	part.rotation = rotation
	parent.add_child(part)
	return part

func _add_sphere_part(parent: Node3D, position: Vector3, radius: float, color: Color, surface: String = "auto") -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.35
	mesh.radial_segments = 12
	mesh.rings = 8
	part.mesh = mesh
	var chosen_surface := "stone" if surface == "auto" else surface
	part.material_override = _get_surface_material(chosen_surface, color)
	part.position = position
	parent.add_child(part)
	return part

func apply_texture_filter(filter_mode: int) -> void:
	for material_variant in surface_material_cache.values():
		if material_variant is BaseMaterial3D:
			(material_variant as BaseMaterial3D).texture_filter = filter_mode

func _get_surface_material(surface: String, color: Color) -> StandardMaterial3D:
	var key := surface + "_" + color.to_html(true)
	if surface_material_cache.has(key):
		return surface_material_cache[key] as StandardMaterial3D
	var paths := {
		"wood": "res://assets/textures/wood_planks.svg",
		"stone": "res://assets/textures/stone_blocks.svg",
		"roof": "res://assets/textures/roof_tiles.svg",
		"plaster": "res://assets/textures/plaster_stucco.svg",
		"metal": "res://assets/textures/iron_forged.svg",
		"canvas": "res://assets/textures/market_canvas.svg",
		"crop": "res://assets/textures/grass_mottled.svg",
		"grass": "res://assets/textures/grass_mottled.svg",
		"sand": "res://assets/textures/sand_silt.svg",
		"cliff": "res://assets/textures/cliff_layers.svg"
	}
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	if surface == "metal":
		material.metallic = 0.56
		material.roughness = 0.42
	elif surface == "glass":
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(color.r, color.g, color.b, 0.72)
		material.metallic = 0.15
		material.roughness = 0.14
	elif surface == "glow":
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.5
		material.roughness = 0.3
	elif surface == "smoke":
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(color.r, color.g, color.b, 0.24)
		material.roughness = 1.0
	elif surface == "rope":
		material.roughness = 0.98
	elif paths.has(surface):
		var texture_path: String = paths[surface]
		var texture := surface_texture_cache.get(texture_path) as Texture2D
		if texture == null:
			texture = load(texture_path) as Texture2D
			if texture != null:
				surface_texture_cache[texture_path] = texture
		if texture != null:
			material.albedo_texture = texture
			material.uv1_triplanar = true
			material.uv1_scale = Vector3(0.30, 0.30, 0.30)
	surface_material_cache[key] = material
	return material

func _set_preview_material(root: Node3D, tint: Color) -> void:
	if not is_instance_valid(preview_material):
		preview_material = StandardMaterial3D.new()
		preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		preview_material.no_depth_test = false
	preview_material.albedo_color = tint
	for mesh_node in root.find_children("*", "MeshInstance3D", true, false):
		mesh_node.material_override = preview_material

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
	if Vector2(point.x - 25.0, point.z - 1.5).length() <= 6.35:
		return "Восточный мыс"
	if Vector2(point.x + 25.0, point.z - 6.0).length() <= 6.10:
		return "Тихая бухта"
	if Vector2(point.x - 2.0, point.z + 25.0).length() <= 6.20:
		return "Северный риф"
	return ""

func _nearest_build_plot(point: Vector3) -> Variant:
	var nearest: Variant = null
	var best_distance := 2.85
	for plot in BUILD_PLOT_POSITIONS:
		if not _island_is_owned(_island_name_at(plot)):
			continue
		var distance := Vector2(point.x, point.z).distance_to(Vector2(plot.x, plot.z))
		if distance <= best_distance:
			best_distance = distance
			nearest = plot
	return nearest

func _is_valid_placement(point: Vector3) -> bool:
	var island_name := _island_name_at(point)
	if _nearest_build_plot(point) == null or island_name == "" or not _island_is_owned(island_name):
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
	var built_kind := placement_kind
	var data: Dictionary = BUILDINGS[built_kind]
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
	building.set_meta("stored_output", 0)
	building.set_meta("production_progress", 0.0)
	_apply_building_production_stats(building, placement_kind, 1)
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
	if built_kind == "lighthouse":
		game.set("game_won", true)
		game.call("_show_victory")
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
		"lighthouse": game.set("lighthouse_built", true)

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
			"observatory":
				game.set("crystals", mini(9999, int(game.get("crystals")) + stored))
			"herbal_garden":
				game.set("food", mini(9999, int(game.get("food")) + stored))
			"shipyard":
				game.set("coins", mini(999999, int(game.get("coins")) + stored))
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
			"production_progress": float(building.get_meta("production_progress", 0.0)),
			"upgrade_level": clampi(int(building.get_meta("upgrade_level", 1)), 1, 3)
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
		building.set_meta("stored_output", clampi(int(entry.get("stored_output", 0)), 0, int(data.capacity)))
		building.set_meta("production_progress", maxf(0.0, float(entry.get("production_progress", 0.0))))
		var saved_level := clampi(int(entry.get("upgrade_level", 1)), 1, 3)
		_apply_building_production_stats(building, kind, saved_level)
		_apply_upgrade_insignia(building, saved_level)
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
	if kind == "lighthouse":
		return "Маяк • башня восстановлена • дальние морские маршруты открыты"
	var output_resource := "древесины"
	match kind:
		"quarry": output_resource = "камня"
		"farm": output_resource = "еды"
		"iron_mine": output_resource = "железа"
		"forge", "fishing_hut", "market_stall", "inn", "dock": output_resource = "монет"
		"house": output_resource = "жителей"
		"lighthouse": output_resource = "сигнал маяка"
	var input_note := " • расходует 1 железо за цикл" if kind == "forge" else ""
	return "%s • +%d %s каждые %.0f сек.%s • запас %d/%d" % [title, amount, output_resource, interval, input_note, stored, capacity]
