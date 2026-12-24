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

func _find_ground_candidates(game: Node, viewport_size: Vector2) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var y := 130
	while y < int(viewport_size.y) - 205:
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

	var viewport := game.get_viewport()
	if game.world_input_area == null or game.world_input_area.mouse_filter != Control.MOUSE_FILTER_STOP:
		push_error("GAMEPLAY TEST: world input surface is not active")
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
	var no_used_points: Array[Vector3] = []
	var zone_pair := _find_pair(game, candidates, 5000.0, no_used_points)
	if zone_pair.size() != 2:
		push_error("GAMEPLAY TEST: could not find a visible zoning rectangle")
		quit(1)
		return
	_drag_world(viewport, zone_pair[0], zone_pair[1])
	if game.zones.size() != 1:
		push_error("GAMEPLAY TEST: world-area drag did not create a zoning area")
		quit(1)
		return

	var hill_point := Vector3(10.0, game._terrain_height(10.0, -145.0), -145.0)
	if hill_point.y < 25.0:
		push_error("GAMEPLAY TEST: nearby hill was not generated")
		quit(1)
		return
	if game.camera.is_position_behind(hill_point):
		push_error("GAMEPLAY TEST: hill is behind the starting camera")
		quit(1)
		return
	var hill_screen: Vector2 = game.camera.unproject_position(hill_point)
	if hill_screen.y < 105.0 or hill_screen.y > viewport_size.y - 205.0 or hill_screen.x < 0.0 or hill_screen.x > viewport_size.x:
		push_error("GAMEPLAY TEST: hill is outside the visible map area")
		quit(1)
		return
	if not game._is_water_point(Vector3(-50.0, -8.0, -20.0)):
		push_error("GAMEPLAY TEST: nearby pond footprint is missing")
		quit(1)
		return
	if game.get_node_or_null("HUD/WorldInputArea") == null:
		push_error("GAMEPLAY TEST: GUI input surface is missing from HUD")
		quit(1)
		return

	await RenderingServer.frame_post_draw
	var preview := viewport.get_texture().get_image()
	var visible_land_pixels := 0
	for y in range(120, mini(500, int(preview.get_height())), 8):
		for x in range(30, int(preview.get_width()) - 30, 8):
			var pixel := preview.get_pixel(x, y)
			if pixel.g > pixel.r * 1.10 and pixel.g > pixel.b * 1.08 and pixel.g > 0.06:
				visible_land_pixels += 1
	if visible_land_pixels < 120:
		push_error("GAMEPLAY TEST: terrain is present in memory but the map surface is not visibly rendered")
		quit(1)
		return
	preview.save_png("/tmp/skyline-preview.png")
	print("GAMEPLAY TEST PASSED: GUI clicks, camera pan, visible terrain, road drag, two-tap road, zoning, pond and hills")
	quit(0)
