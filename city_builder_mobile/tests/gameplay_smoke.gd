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

	# Verify actual GUI button routing rather than calling button callbacks directly.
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

	_click_control(viewport, game.road_mode_button)
	await process_frame
	if game.mode != 0:
		push_error("GAMEPLAY TEST: road mode button did not activate")
		quit(1)
		return
	var road_start := Vector3(-115.0, game._terrain_height(-115.0, -55.0), -55.0)
	var road_end := Vector3(-25.0, game._terrain_height(-25.0, -15.0), -15.0)
	var road_start_screen: Vector2 = game.camera.unproject_position(road_start)
	var road_end_screen: Vector2 = game.camera.unproject_position(road_end)
	_drag_world(viewport, road_start_screen, road_end_screen)
	if game.roads.size() != 1:
		push_error("GAMEPLAY TEST: world-area drag did not create a road")
		quit(1)
		return

	var second_start := Vector3(-145.0, game._terrain_height(-145.0, 35.0), 35.0)
	var second_end := Vector3(-35.0, game._terrain_height(-35.0, 85.0), 85.0)
	var second_start_screen: Vector2 = game.camera.unproject_position(second_start)
	var second_end_screen: Vector2 = game.camera.unproject_position(second_end)
	_send_mouse(viewport, second_start_screen, true)
	_send_mouse(viewport, second_start_screen, false)
	_send_mouse(viewport, second_end_screen, true)
	_send_mouse(viewport, second_end_screen, false)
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
	var zone_start := Vector3(-180.0, game._terrain_height(-180.0, 125.0), 125.0)
	var zone_end := Vector3(-75.0, game._terrain_height(-75.0, 210.0), 210.0)
	_drag_world(viewport, game.camera.unproject_position(zone_start), game.camera.unproject_position(zone_end))
	if game.zones.size() != 1:
		push_error("GAMEPLAY TEST: world-area drag did not create a zoning area")
		quit(1)
		return

	if game._terrain_height(225.0, -170.0) < 15.0:
		push_error("GAMEPLAY TEST: nearby hill was not generated")
		quit(1)
		return
	if not game._is_water_point(Vector3(105.0, -8.0, 82.0)):
		push_error("GAMEPLAY TEST: nearby pond footprint is missing")
		quit(1)
		return
	if game.get_node_or_null("HUD/WorldInputArea") == null:
		push_error("GAMEPLAY TEST: GUI input surface is missing from HUD")
		quit(1)
		return

	await RenderingServer.frame_post_draw
	var preview := viewport.get_texture().get_image()
	preview.save_png("/tmp/skyline-preview.png")
	print("GAMEPLAY TEST PASSED: actual GUI clicks, camera pan, road drag, two-tap road, zoning, pond and hills")
	quit(0)
