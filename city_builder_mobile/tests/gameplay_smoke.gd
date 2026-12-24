extends SceneTree

func _initialize() -> void:
	call_deferred("_run_gameplay_checks")

func _send_mouse(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	viewport.push_input(event)

func _click_control(viewport: Viewport, control: Control) -> void:
	var point := control.get_global_rect().get_center()
	_send_mouse(viewport, point, true)
	_send_mouse(viewport, point, false)

func _drag_world(viewport: Viewport, start: Vector2, finish: Vector2) -> void:
	_send_mouse(viewport, start, true)
	var motion := InputEventMouseMotion.new()
	motion.position = finish
	motion.relative = finish - start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(motion)
	_send_mouse(viewport, finish, false)

func _send_touch(viewport: Viewport, position: Vector2, pressed: bool, touch_index: int = 91) -> void:
	var event := InputEventScreenTouch.new()
	event.index = touch_index
	event.position = position
	event.pressed = pressed
	viewport.push_input(event)

func _drag_touch(viewport: Viewport, start: Vector2, finish: Vector2, touch_index: int = 91) -> void:
	_send_touch(viewport, start, true, touch_index)
	var drag := InputEventScreenDrag.new()
	drag.index = touch_index
	drag.position = finish
	drag.relative = finish - start
	viewport.push_input(drag)
	_send_touch(viewport, finish, false, touch_index)

func _find_ground_candidates(game: Node, viewport_size: Vector2) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var y := 130
	while y < int(viewport_size.y) - 245:
		var x := 90
		while x < int(viewport_size.x) - 90:
			var screen := Vector2(float(x), float(y))
			var hit: Variant = game._screen_to_ground(screen)
			if hit != null and not game._is_water_point(hit):
				candidates.append({"screen": screen, "world": hit})
			x += 105
		y += 52
	return candidates

func _find_pair(game: Node, candidates: Array[Dictionary], min_area: float, used: Array[Vector3]) -> Array[Vector2]:
	for i in range(candidates.size()):
		for j in range(i + 1, candidates.size()):
			var a: Vector3 = candidates[i].world
			var b: Vector3 = candidates[j].world
			var area := absf(a.x - b.x) * absf(a.z - b.z)
			if a.distance_to(b) < 55.0 or area < min_area:
				continue
			if game._segment_crosses_water(a, b):
				continue
			var overlaps := false
			for used_point in used:
				if a.distance_to(used_point) < 35.0 or b.distance_to(used_point) < 35.0:
					overlaps = true
			if overlaps:
				continue
			return [candidates[i].screen, candidates[j].screen]
	return []

func _run_gameplay_checks() -> void:
	var packed_scene := load("res://Main.tscn") as PackedScene
	if packed_scene == null:
		push_error("GAMEPLAY TEST: Main.tscn could not be loaded")
		quit(1)
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	if game.main_menu_overlay == null or not game.main_menu_overlay.visible:
		push_error("GAMEPLAY TEST: map selection menu did not appear at startup")
		quit(1)
		return
	if game.game_controls == null or game.game_controls.visible or game.world_root.visible:
		push_error("GAMEPLAY TEST: gameplay controls were visible before a map was selected")
		quit(1)
		return
	if game.MAP_PRESETS.size() != 3:
		push_error("GAMEPLAY TEST: expected three original map presets")
		quit(1)
		return
	await RenderingServer.frame_post_draw
	var map_menu_preview := game.get_viewport().get_texture().get_image()
	map_menu_preview.save_png("/tmp/skyline-map-selection-preview.png")
	var map_preview_nodes: Array[Node] = game.main_menu_overlay.find_children("*", "TextureRect", true, false)
	var overview_count := 0
	for map_preview in map_preview_nodes:
		if not map_preview.name.begins_with("MapOverview_"):
			continue
		var map_texture := map_preview.texture as Texture2D
		if map_texture == null or map_texture.get_width() != 192 or map_texture.get_height() != 108:
			push_error("GAMEPLAY TEST: a map overview image was not generated at the expected resolution")
			quit(1)
			return
		overview_count += 1
		print("MAP PREVIEW OK: %s %dx%d" % [map_preview.name, map_texture.get_width(), map_texture.get_height()])
	if overview_count != game.MAP_PRESETS.size():
		push_error("GAMEPLAY TEST: map selection cards are missing one or more overview images")
		quit(1)
		return
	var terrain_surface := game.world_root.get_node("ProceduralTerrain") as MeshInstance3D
	var terrain_shader := terrain_surface.material_override as ShaderMaterial
	if terrain_shader == null or terrain_shader.shader.code.find("grass_detail_texture") < 0 or terrain_shader.shader.code.find("cull_disabled") < 0:
		push_error("GAMEPLAY TEST: terrain shader and procedural surface detail are missing")
		quit(1)
		return
	game._choose_map(2)
	await process_frame
	if game.active_water_bodies.size() != 2 or not game.world_root.visible:
		push_error("GAMEPLAY TEST: multi-lake map could not be loaded")
		quit(1)
		return
	game._choose_map(0)
	await process_frame
	if game.bottom_hud_panel == null or absf(game.bottom_hud_panel.offset_top + 172.0) > 0.1:
		push_error("GAMEPLAY TEST: compact road-mode HUD height was not applied")
		quit(1)
		return
	if game.active_water_bodies.size() != 1 or not game.game_controls.visible or game.main_menu_overlay.visible:
		push_error("GAMEPLAY TEST: returning to the valley map did not restore gameplay")
		quit(1)
		return

	var viewport := game.get_viewport()
	if game.world_input_area == null or game.world_input_area.mouse_filter != Control.MOUSE_FILTER_STOP:
		push_error("GAMEPLAY TEST: world input surface is not active")
		quit(1)
		return
	if game.music_player == null or game.music_player.stream == null or not game.music_player.playing:
		push_error("GAMEPLAY TEST: background music is not playing")
		quit(1)
		return
	if game.music_stream.data.size() < 11025 * 16 * 2:
		push_error("GAMEPLAY TEST: ambient soundtrack is shorter than 16 seconds")
		quit(1)
		return
	var distinct_samples := {}
	for sample_index in range(0, 11025 * 3, 37):
		distinct_samples[game.music_stream.data.decode_s16(sample_index * 2)] = true
	if distinct_samples.size() < 24:
		push_error("GAMEPLAY TEST: ambient soundtrack does not contain a changing musical waveform")
		quit(1)
		return
	if game.effects_player == null or game.ui_click_stream == null or game.road_build_stream == null or game.zone_build_stream == null:
		push_error("GAMEPLAY TEST: sound effects are not initialized")
		quit(1)
		return

	# Camera pan follows the requested inverted map-drag convention.
	var camera_before_pan: Vector3 = game.camera_target_goal
	var camera_right := Vector3(cos(game.camera_yaw), 0.0, -sin(game.camera_yaw))
	var camera_forward := Vector3(sin(game.camera_yaw), 0.0, cos(game.camera_yaw))
	game._pan_camera(Vector2(40.0, 25.0))
	var camera_delta: Vector3 = game.camera_target_goal - camera_before_pan
	if camera_delta.dot(camera_right) >= 0.0 or camera_delta.dot(camera_forward) >= 0.0:
		push_error("GAMEPLAY TEST: camera panning was not inverted")
		quit(1)
		return
	# A curved drag path is smoothed into a continuous road centerline.
	var curve_points: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(22.0, 0.0, 0.0), Vector3(22.0, 0.0, 22.0)]
	var smooth_curve: Array[Vector3] = game._smooth_road_path(curve_points)
	if smooth_curve.size() <= curve_points.size() or game._road_path_length(smooth_curve) <= 40.0:
		push_error("GAMEPLAY TEST: road corner smoothing did not generate a rounded path")
		quit(1)
		return
	if game._make_road_path_mesh(smooth_curve, 6.0, 1.0).get_surface_count() < 1:
		push_error("GAMEPLAY TEST: curved road mesh could not be generated")
		quit(1)
		return

	# New architecture uses facades, glazing, roofs and shop-specific details.
	var sample_house: Node3D = game._create_building(Vector3(210.0, 0.0, 220.0), game.ZONE_TYPES[0], 1, Vector2.RIGHT)
	var house_model := sample_house.get_node_or_null("Architecture") as Node3D
	if house_model == null or house_model.get_node_or_null("Facade") == null or house_model.get_node_or_null("WindowGrid") == null or house_model.get_node_or_null("PitchedRoof") == null:
		push_error("GAMEPLAY TEST: detached house architecture is missing its facade, windows or pitched roof")
		quit(1)
		return
	var house_facade := house_model.get_node("Facade") as MeshInstance3D
	var facade_material := house_facade.material_override as StandardMaterial3D
	if facade_material == null or facade_material.albedo_texture == null:
		push_error("GAMEPLAY TEST: procedural facade texture is missing")
		quit(1)
		return
	sample_house.queue_free()
	var sample_shop: Node3D = game._create_building(Vector3(230.0, 0.0, 220.0), game.ZONE_TYPES[3], 1, Vector2.RIGHT)
	var shop_model := sample_shop.get_node_or_null("Architecture") as Node3D
	if shop_model == null or shop_model.get_node_or_null("ShopSign") == null or shop_model.get_node_or_null("WindowGrid") == null or shop_model.get_node_or_null("ArchitecturalDetails") == null:
		push_error("GAMEPLAY TEST: commercial building is missing storefront glazing or signage")
		quit(1)
		return
	sample_shop.queue_free()

	var tree_crowns := game.world_root.get_node_or_null("TreeCrowns") as MultiMeshInstance3D
	var conifer_trees := game.world_root.get_node_or_null("TreeConifers") as MultiMeshInstance3D
	var scattered_rocks := game.world_root.get_node_or_null("ScatteredRocks") as MultiMeshInstance3D
	var low_vegetation := game.world_root.get_node_or_null("LowVegetation") as MultiMeshInstance3D
	if tree_crowns == null or tree_crowns.multimesh.instance_count < 80 or conifer_trees == null or conifer_trees.multimesh.instance_count < 30 or scattered_rocks == null or scattered_rocks.multimesh.instance_count < 35 or low_vegetation == null or low_vegetation.multimesh.instance_count < 55:
		push_error("GAMEPLAY TEST: natural map decoration instances are missing")
		quit(1)
		return
	game._reset_camera()

	# Settings are opened through the visible HUD button and saved persistently.
	_click_control(viewport, game.settings_button)
	await process_frame
	if not game.settings_overlay.visible:
		push_error("GAMEPLAY TEST: settings menu did not open")
		quit(1)
		return
	if game.graphics_quality_picker == null or game.graphics_quality_picker.item_count != 3:
		push_error("GAMEPLAY TEST: graphics quality selector does not expose low, medium and high presets")
		quit(1)
		return
	game._on_graphics_quality_selected(2)
	if game.graphics_quality != 2 or not game.sun_light.shadow_enabled:
		push_error("GAMEPLAY TEST: high graphics preset did not enable enhanced lighting")
		quit(1)
		return
	var water_probe := game.world_root.get_node("WaterBody_0") as MeshInstance3D
	if water_probe == null or not water_probe.material_override is ShaderMaterial:
		push_error("GAMEPLAY TEST: procedural water shader is missing")
		quit(1)
		return
	game._on_graphics_quality_selected(0)
	if game.sun_light.shadow_enabled or game.graphics_quality != 0:
		push_error("GAMEPLAY TEST: low graphics preset did not reduce shadow cost")
		quit(1)
		return
	game._on_graphics_quality_selected(1)
	game.sensitivity_slider.value = 4.5
	await process_frame
	if absf(game.camera_sensitivity - 4.5) > 0.001:
		push_error("GAMEPLAY TEST: expanded camera sensitivity slider did not update")
		quit(1)
		return
	if game.sensitivity_down_button == null or game.sensitivity_up_button == null:
		push_error("GAMEPLAY TEST: direct camera sensitivity controls are missing")
		quit(1)
		return
	_click_control(viewport, game.sensitivity_down_button)
	await process_frame
	if absf(game.camera_sensitivity - 4.25) > 0.001:
		push_error("GAMEPLAY TEST: camera sensitivity decrease button did not work")
		quit(1)
		return
	_click_control(viewport, game.sensitivity_up_button)
	await process_frame
	if absf(game.camera_sensitivity - 4.5) > 0.001:
		push_error("GAMEPLAY TEST: camera sensitivity increase button did not work")
		quit(1)
		return
	var saved_settings := ConfigFile.new()
	if saved_settings.load("user://settings.cfg") != OK or absf(float(saved_settings.get_value("camera", "sensitivity", 0.0)) - 4.5) > 0.001 or int(saved_settings.get_value("graphics", "quality", -1)) != 1:
		push_error("GAMEPLAY TEST: expanded camera sensitivity value was not saved")
		quit(1)
		return
	game._on_music_toggled(false)
	if game.music_player.playing:
		push_error("GAMEPLAY TEST: music toggle did not stop the music")
		quit(1)
		return
	game._on_music_toggled(true)
	if not game.music_player.playing:
		push_error("GAMEPLAY TEST: music toggle did not resume the music")
		quit(1)
		return
	game._on_effects_toggled(false)
	if game.effects_enabled:
		push_error("GAMEPLAY TEST: effects toggle did not disable effects")
		quit(1)
		return
	game._on_effects_toggled(true)
	_click_control(viewport, game.settings_close_button)
	await process_frame
	if game.settings_overlay.visible:
		push_error("GAMEPLAY TEST: settings menu did not close")
		quit(1)
		return

	# The map selector can be reopened from the revised HUD.
	_click_control(viewport, game.map_button)
	await process_frame
	if not game.main_menu_overlay.visible or game.game_controls.visible:
		push_error("GAMEPLAY TEST: map selection could not be reopened from the HUD")
		quit(1)
		return
	game._choose_map(2)
	await process_frame
	if game.active_water_bodies.size() != 2:
		push_error("GAMEPLAY TEST: map selector did not load the lake plateau")
		quit(1)
		return
	game._choose_map(0)
	await process_frame
	if game.active_water_bodies.size() != 1 or not game.game_controls.visible:
		push_error("GAMEPLAY TEST: map selector did not return to the valley")
		quit(1)
		return

	# Exercise GUI controls using real viewport mouse events.
	var initial_zoom: float = game.camera_distance_goal
	_click_control(viewport, game.zoom_in_button)
	await process_frame
	if game.camera_distance_goal >= initial_zoom:
		push_error("GAMEPLAY TEST: zoom button did not receive a GUI click")
		quit(1)
		return

	_click_control(viewport, game.camera_mode_button)
	await process_frame
	if game.mode != 2:
		push_error("GAMEPLAY TEST: camera mode button did not receive a GUI click")
		quit(1)
		return

	var camera_before: Vector3 = game.camera_target_goal
	var viewport_size := viewport.get_visible_rect().size
	var camera_start := viewport_size * 0.5
	_drag_world(viewport, camera_start, camera_start + Vector2(48.0, 20.0))
	await process_frame
	if game.camera_target_goal.distance_to(camera_before) < 0.01:
		push_error("GAMEPLAY TEST: world drag did not move the camera")
		quit(1)
		return

	_click_control(viewport, game.reset_camera_button)
	await process_frame
	await process_frame
	_click_control(viewport, game.road_mode_button)
	await process_frame
	if game.mode != 0:
		push_error("GAMEPLAY TEST: road mode button did not activate")
		quit(1)
		return

	var sensitivity_slow_delta: Vector3
	game.camera_target_goal = Vector3.ZERO
	game.camera_sensitivity = 0.5
	game._pan_camera(Vector2(50.0, 0.0))
	sensitivity_slow_delta = game.camera_target_goal
	game.camera_target_goal = Vector3.ZERO
	game.camera_sensitivity = 5.0
	game._pan_camera(Vector2(50.0, 0.0))
	if game.camera_target_goal.length() < sensitivity_slow_delta.length() * 8.5:
		push_error("GAMEPLAY TEST: camera sensitivity does not meaningfully scale camera movement")
		quit(1)
		return
	game.camera_sensitivity = 4.5
	var candidates := _find_ground_candidates(game, viewport_size)
	if candidates.size() < 4:
		push_error("GAMEPLAY TEST: could not find clear ground points inside the visible game area")
		quit(1)
		return
	var used_world: Array[Vector3] = []
	var road_pair := _find_pair(game, candidates, 1000.0, used_world)
	if road_pair.size() != 2:
		push_error("GAMEPLAY TEST: could not find a visible road test segment")
		quit(1)
		return
	var road_a: Vector3 = game._screen_to_ground(road_pair[0])
	var road_b: Vector3 = game._screen_to_ground(road_pair[1])
	_drag_world(viewport, road_pair[0], road_pair[1])
	if game.roads.size() != 1:
		push_error("GAMEPLAY TEST: world-area drag did not create a road")
		quit(1)
		return

	var first_road: Dictionary = game.roads[0]
	if not first_road.has("path") or first_road.path.size() < 2:
		push_error("GAMEPLAY TEST: roads do not retain their smoothed path geometry")
		quit(1)
		return
	if first_road.node.get_node_or_null("RoundedEndCap_0") == null or first_road.node.get_node_or_null("RoundedEndCap_1") == null:
		push_error("GAMEPLAY TEST: rounded road end caps were not generated")
		quit(1)
		return
	if first_road.node.get_node_or_null("SidewalkLeft") == null or first_road.node.get_node_or_null("SidewalkRight") == null:
		push_error("GAMEPLAY TEST: urban road sidewalks were not generated")
		quit(1)
		return
	if game._road_path_length(first_road.path) >= 32.0:
		var street_lights := first_road.node.get_node_or_null("StreetLights") as Node3D
		if street_lights == null or street_lights.get_node_or_null("LampPoles") == null or street_lights.get_node_or_null("LampHeads") == null:
			push_error("GAMEPLAY TEST: road street-light fixtures were not generated")
			quit(1)
			return
	if game.traffic_vehicles.is_empty() or game.traffic_root.get_child_count() < 1:
		push_error("GAMEPLAY TEST: moving road traffic was not spawned")
		quit(1)
		return
	var test_car: Node3D = game.traffic_vehicles[0].node
	if test_car.get_node_or_null("Body") == null or test_car.get_node_or_null("Cabin") == null or test_car.get_child_count() < 8:
		push_error("GAMEPLAY TEST: vehicle model is missing its body, cabin or wheels")
		quit(1)
		return
	var car_position_before: Vector3 = test_car.position
	game._update_traffic(0.65)
	if test_car.position.distance_to(car_position_before) < 0.1:
		push_error("GAMEPLAY TEST: vehicle traffic did not advance along the road")
		quit(1)
		return
	var road_direction: Vector2 = Vector2(first_road.end.x - first_road.start.x, first_road.end.z - first_road.start.z).normalized()
	var road_normal: Vector2 = Vector2(-road_direction.y, road_direction.x)
	var road_midpoint: Vector3 = first_road.start.lerp(first_road.end, 0.5)
	var near_road_point: Vector3 = Vector3(road_midpoint.x + road_normal.x * 10.0, 0.0, road_midpoint.z + road_normal.y * 10.0)
	var snapped_road_point: Vector3 = game._snap_to_road_network(near_road_point)
	var snap_error := absf(Vector2(snapped_road_point.x - road_midpoint.x, snapped_road_point.z - road_midpoint.z).dot(road_normal))
	if snap_error > 0.75:
		push_error("GAMEPLAY TEST: a nearby road start did not snap to the existing road")
		quit(1)
		return
	var zoning_guides := first_road.node.get_node_or_null("ZoningGuides") as Node3D
	if zoning_guides == null or zoning_guides.get_child_count() < 4:
		push_error("GAMEPLAY TEST: road-adjacent zoning parcels were not generated")
		quit(1)
		return

	# Forest composition includes visible branch structure and meadow groundcover.
	var branch_layer := game.world_root.get_node_or_null("TreeBranches") as MultiMeshInstance3D
	var flower_layer := game.world_root.get_node_or_null("Wildflowers") as MultiMeshInstance3D
	if branch_layer == null or branch_layer.multimesh == null or branch_layer.multimesh.instance_count < 900:
		push_error("GAMEPLAY TEST: tree branch structure was not generated at forest scale")
		quit(1)
		return
	if flower_layer == null or flower_layer.multimesh == null or flower_layer.multimesh.instance_count < 300:
		push_error("GAMEPLAY TEST: meadow flower groundcover was not generated")
		quit(1)
		return

	# A connected road receives a rounded asphalt junction patch.
	var fixture_node := Node3D.new()
	game.world_root.add_child(fixture_node)
	var fixture_end := Vector3(road_midpoint.x + 30.0, game._terrain_height(road_midpoint.x + 30.0, road_midpoint.z), road_midpoint.z)
	game.roads.append({"start":road_midpoint,"end":fixture_end,"path":[road_midpoint,fixture_end],"width":6.0,"color":Color(0.20,0.22,0.24),"cost":0,"node":fixture_node})
	game._refresh_road_junctions()
	var junctions := game.world_root.get_node_or_null("RoadJunctions") as Node3D
	if junctions == null or junctions.get_child_count() < 2:
		push_error("GAMEPLAY TEST: connected road did not create a rounded junction with markings")
		quit(1)
		return
	var junction_markings := junctions.get_node_or_null("JunctionMarkings_1") as Node3D
	if junction_markings == null or junction_markings.get_child_count() < 15:
		push_error("GAMEPLAY TEST: junction crosswalks and stop lines were not generated")
		quit(1)
		return
	game.roads.pop_back()
	fixture_node.queue_free()
	game._refresh_road_junctions()
	used_world.append(road_a)
	used_world.append(road_b)

	var second_pair := _find_pair(game, candidates, 1000.0, used_world)
	if second_pair.size() != 2:
		push_error("GAMEPLAY TEST: could not find a second visible road segment")
		quit(1)
		return
	_send_mouse(viewport, second_pair[0], true)
	_send_mouse(viewport, second_pair[0], false)
	_send_mouse(viewport, second_pair[1], true)
	_send_mouse(viewport, second_pair[1], false)
	if game.roads.size() != 2:
		push_error("GAMEPLAY TEST: two world-area taps did not create a road")
		quit(1)
		return

	_click_control(viewport, game.zone_mode_button)
	await process_frame
	if game.mode != 1:
		push_error("GAMEPLAY TEST: zone mode button did not activate")
		quit(1)
		return
	if absf(game.bottom_hud_panel.offset_top + 210.0) > 0.1:
		push_error("GAMEPLAY TEST: zone-mode HUD did not expand to show its extra controls")
		quit(1)
		return
	if not game.zone_tools_container.visible or not game.zone_picker.visible or game.road_picker.visible:
		push_error("GAMEPLAY TEST: contextual HUD did not show only the zoning tools")
		quit(1)
		return
	if not zoning_guides.visible:
		push_error("GAMEPLAY TEST: zoning guides did not appear when zone mode was selected")
		quit(1)
		return

	# Parcel zoning is aligned to the selected road and can be created as a separate tile.
	var parcel_probe_2d := Vector2(road_midpoint.x, road_midpoint.z) + road_normal * (float(first_road.width) * 0.5 + 9.0)
	var parcel_probe := Vector3(parcel_probe_2d.x, game._terrain_height(parcel_probe_2d.x, parcel_probe_2d.y), parcel_probe_2d.y)
	var parcel_data: Dictionary = game._find_nearest_zoning_parcel(parcel_probe)
	if parcel_data.is_empty():
		push_error("GAMEPLAY TEST: road-adjacent zoning parcel could not be selected")
		quit(1)
		return
	var parcel_direction: Vector2 = parcel_data.direction
	if absf(parcel_direction.dot(road_direction)) < 0.99:
		push_error("GAMEPLAY TEST: parcel zoning direction did not match the road")
		quit(1)
		return
	if not game._create_zoning_parcel(0, float(parcel_data.side_sign), int(parcel_data.parcel_index)):
		push_error("GAMEPLAY TEST: a snapped zoning tile could not be created")
		quit(1)
		return
	if game.zones.size() != 1 or game.zones[0].get("shape", "") != "parcel" or not game.zones[0].has("parcel_segment_index"):
		push_error("GAMEPLAY TEST: zoning tile was not stored as an individual parcel")
		quit(1)
		return

	# The original free-form zoning mode remains available and follows road orientation.
	game._set_zone_draw_style(game.ZoneDrawStyle.AREA)
	if game.zone_draw_style != game.ZoneDrawStyle.AREA:
		push_error("GAMEPLAY TEST: free-form area zoning mode could not be selected")
		quit(1)
		return

	# Free-form area selection must retain the exact touch anchor near a road.
	var near_candidates: Array[Dictionary] = []
	for candidate in candidates:
		var candidate_hit: Vector3 = game._screen_to_ground(candidate.screen)
		var alignment: Dictionary = game._nearest_road_alignment(candidate_hit)
		if not alignment.is_empty() and float(alignment.distance) < 24.0 and not game._is_water_point(candidate_hit):
			near_candidates.append(candidate)
	if near_candidates.is_empty():
		push_error("GAMEPLAY TEST: no screen point near a road was available for area-anchor testing")
		quit(1)
		return
	var area_anchor_screen: Vector2 = near_candidates[0].screen
	var area_anchor_world: Vector3 = game._screen_to_ground(area_anchor_screen)
	game._pointer_down(73, area_anchor_screen)
	if game.draw_start.distance_to(area_anchor_world) > 0.15:
		push_error("GAMEPLAY TEST: area selection anchor was shifted away from the touched ground point")
		quit(1)
		return
	game._pointer_up(73, area_anchor_screen)
	if not game.draw_armed:
		push_error("GAMEPLAY TEST: first tap did not arm two-tap area selection")
		quit(1)
		return
	var area_end_screen := Vector2.ZERO
	var area_end_found := false
	for candidate in candidates:
		var candidate_hit: Vector3 = game._screen_to_ground(candidate.screen)
		var rel := Vector2(candidate_hit.x - area_anchor_world.x, candidate_hit.z - area_anchor_world.z)
		var area_size := absf(rel.dot(game.zone_area_direction) * rel.dot(game.zone_area_normal))
		if area_size > 5000.0 and not game._is_water_point(candidate_hit):
			area_end_screen = candidate.screen
			area_end_found = true
			break
	if not area_end_found:
		push_error("GAMEPLAY TEST: no valid endpoint found for two-tap area selection")
		quit(1)
		return
	game._pointer_down(73, area_end_screen)
	game._pointer_up(73, area_end_screen)
	if game.zones.size() != 2 or game.zones[1].get("shape", "") != "oriented":
		push_error("GAMEPLAY TEST: two-tap area selection did not create an oriented zone")
		quit(1)
		return

	var no_used_points: Array[Vector3] = []
	var zone_pair := _find_pair(game, candidates, 5000.0, no_used_points)
	if zone_pair.size() != 2:
		push_error("GAMEPLAY TEST: could not find a visible zoning area")
		quit(1)
		return
	_drag_world(viewport, zone_pair[0], zone_pair[1])
	if game.zones.size() != 3 or game.zones[2].get("shape", "") != "oriented":
		push_error("GAMEPLAY TEST: road-aligned free-form zoning area was not created by drag selection")
		quit(1)
		return

	# Native touch input must create the same area selection as mouse dragging.
	var touch_pair := _find_pair(game, candidates, 4200.0, no_used_points)
	if touch_pair.size() != 2:
		push_error("GAMEPLAY TEST: could not find a second visible touch-zoning area")
		quit(1)
		return
	var zones_before_touch: int = game.zones.size()
	_drag_touch(viewport, touch_pair[0], touch_pair[1], 91)
	if game.zones.size() != zones_before_touch + 1 or game.zones.back().get("shape", "") != "oriented":
		push_error("GAMEPLAY TEST: native touch drag did not create an oriented zoning area")
		quit(1)
		return

	# Grow the road-side parcel so the preview captures the new architecture on the map.
	var visual_parcel: Dictionary = game.zones[0]
	game._spawn_zone_buildings(visual_parcel, 1)
	if visual_parcel.buildings.is_empty():
		push_error("GAMEPLAY TEST: road-side parcel did not generate building models")
		quit(1)
		return
	game.zones[0] = visual_parcel
	var rendered_building: Node3D = visual_parcel.buildings[0]
	if rendered_building.get_node_or_null("Architecture/Facade") == null or rendered_building.get_node_or_null("Architecture/WindowGrid") == null:
		push_error("GAMEPLAY TEST: generated building is missing visible architectural meshes")
		quit(1)
		return
	game._refresh_pedestrian_agents()
	if game.walking_pedestrians.is_empty() or game.pedestrian_root.get_child_count() < 1:
		push_error("GAMEPLAY TEST: residents and visitors did not appear near developed streets")
		quit(1)
		return
	var test_pedestrian: Node3D = game.walking_pedestrians[0].node
	var pedestrian_position_before: Vector3 = test_pedestrian.position
	game._update_traffic(0.65)
	if test_pedestrian.position.distance_to(pedestrian_position_before) < 0.1:
		push_error("GAMEPLAY TEST: pedestrians did not move along sidewalks")
		quit(1)
		return

	var hill_point := Vector3(55.0, game._terrain_height(55.0, -105.0), -105.0)
	if game.camera.is_position_behind(hill_point):
		push_error("GAMEPLAY TEST: hill is behind the starting camera")
		quit(1)
		return
	var hill_screen: Vector2 = game.camera.unproject_position(hill_point)
	if hill_screen.y < 105.0 or hill_screen.y > viewport_size.y - 245.0 or hill_screen.x < 0.0 or hill_screen.x > viewport_size.x:
		push_error("GAMEPLAY TEST: hill is outside the visible map area")
		quit(1)
		return
	if not game._is_water_point(Vector3(-50.0, -8.0, -20.0)):
		push_error("GAMEPLAY TEST: nearby pond footprint is missing")
		quit(1)
		return
	if game.get_node_or_null("HUD/GameControls/WorldInputArea") == null:
		push_error("GAMEPLAY TEST: GUI input surface is missing from HUD")
		quit(1)
		return

	# City utilities are required for zoning growth; municipal facilities improve service coverage.
	game._set_mode(game.Mode.SERVICE)
	if game.mode != game.Mode.SERVICE or game.service_picker == null or not game.service_picker.visible:
		push_error("GAMEPLAY TEST: city-service mode did not reveal its building catalogue")
		quit(1)
		return
	if absf(game.bottom_hud_panel.offset_top + 192.0) > 0.1:
		push_error("GAMEPLAY TEST: service-mode HUD did not reserve space for service controls")
		quit(1)
		return
	var watched_zone: Dictionary = game.zones[0]
	var growth_before_utilities: int = int(watched_zone.growth)
	game._simulate_city()
	if int(game.zones[0].growth) != growth_before_utilities:
		push_error("GAMEPLAY TEST: a district grew without electricity, water and sewage")
		quit(1)
		return
	game.cash = maxi(game.cash, 60000)
	for service_build_index in range(game.SERVICE_TYPES.size()):
		game.service_index = service_build_index
		var offset_along := float(service_build_index - 3) * 14.0
		var side_sign := 1.0 if service_build_index % 2 == 0 else -1.0
		var service_point_2d := Vector2(road_midpoint.x, road_midpoint.z) + road_normal * (20.0 * side_sign) + road_direction * offset_along
		var service_point := Vector3(service_point_2d.x, game._terrain_height(service_point_2d.x, service_point_2d.y), service_point_2d.y)
		if not game._build_service_building(service_point):
			push_error("GAMEPLAY TEST: city service %s could not be placed beside a road" % game.SERVICE_TYPES[service_build_index].name)
			quit(1)
			return
	if game.service_buildings.size() != 7:
		push_error("GAMEPLAY TEST: the full service-building catalogue was not created")
		quit(1)
		return
	for service in game.service_buildings:
		if not bool(service.get("connected", false)):
			push_error("GAMEPLAY TEST: a city service was placed without a confirmed road connection")
			quit(1)
			return
		var access_link := service.get("road_link_node") as MeshInstance3D
		if access_link == null or not access_link.visible or access_link.mesh == null:
			push_error("GAMEPLAY TEST: a city service does not have a visible road access lane")
			quit(1)
			return
	if not game._zone_has_essential_utilities(game.zones[0]):
		push_error("GAMEPLAY TEST: power, water and sewage coverage did not reach a road-side district")
		quit(1)
		return
	if game._utility_coverage_percent("power") < 25 or game._utility_coverage_percent("water") < 25 or game._utility_coverage_percent("sewage") < 25:
		push_error("GAMEPLAY TEST: utility coverage percentages were not calculated")
		quit(1)
		return
	game._simulate_city()
	if int(game.zones[0].growth) <= growth_before_utilities:
		push_error("GAMEPLAY TEST: zone growth did not resume after utility coverage was added")
		quit(1)
		return
	var service_coverage_node := game.get_node_or_null("World/Service_power_1/ServiceCoverage") as MeshInstance3D
	if service_coverage_node == null or service_coverage_node.visible:
		push_error("GAMEPLAY TEST: service coverage ranges should be hidden by default")
		quit(1)
		return
	game._toggle_service_coverage()
	if not service_coverage_node.visible or not game.service_coverage_mode:
		push_error("GAMEPLAY TEST: the separate service coverage mode did not reveal its range")
		quit(1)
		return
	game._toggle_service_coverage()
	if service_coverage_node.visible or game.service_coverage_mode:
		push_error("GAMEPLAY TEST: the separate service coverage mode did not hide its range")
		quit(1)
		return
	var connected_roads: Array[Dictionary] = game.roads.duplicate()
	game.roads.clear()
	game._refresh_service_road_connections()
	if bool(game.service_buildings[0].get("connected", true)) or game._zone_has_essential_utilities(game.zones[0]):
		push_error("GAMEPLAY TEST: services remained operational after losing all road access")
		quit(1)
		return
	game.roads = connected_roads
	game._refresh_service_road_connections()
	if not game._zone_has_essential_utilities(game.zones[0]):
		push_error("GAMEPLAY TEST: service network did not recover after road access was restored")
		quit(1)
		return
	game._set_mode(game.Mode.ROAD)
	if game.service_coverage_label.visible or game.service_picker.visible:
		push_error("GAMEPLAY TEST: service-only HUD controls remained visible outside service mode")
		quit(1)
		return

	await RenderingServer.frame_post_draw
	var preview := viewport.get_texture().get_image()
	var visible_land_pixels := 0
	for y in range(120, mini(460, int(preview.get_height())), 8):
		for x in range(30, int(preview.get_width()) - 30, 8):
			var pixel := preview.get_pixel(x, y)
			if pixel.g > pixel.r * 1.10 and pixel.g > pixel.b * 1.08 and pixel.g > 0.06:
				visible_land_pixels += 1
	if visible_land_pixels < 120:
		push_error("GAMEPLAY TEST: terrain is present in memory but the map surface is not visibly rendered")
		quit(1)
		return
	preview.save_png("/tmp/skyline-preview.png")
	print("GAMEPLAY TEST PASSED: map menu, utilities and city services, power-water-sewage growth gating, multi-water presets, inverted X camera, curved roads, new building architecture, natural vegetation, settings, melody and zoning")
	quit(0)
