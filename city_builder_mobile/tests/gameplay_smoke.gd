extends SceneTree

func _initialize() -> void:
	call_deferred("_run_gameplay_checks")

func _run_gameplay_checks() -> void:
	var packed_scene := load("res://Main.tscn") as PackedScene
	if packed_scene == null:
		push_error("GAMEPLAY TEST: Main.tscn could not be loaded")
		quit(1)
		return
	var game := packed_scene.instantiate()
	root.add_child(game)
	await process_frame

	var viewport_size := get_root().get_visible_rect().size
	var center_screen := viewport_size * 0.5
	var center_hit: Variant = game._screen_to_ground(center_screen)
	if center_hit == null:
		push_error("GAMEPLAY TEST: camera ray did not hit the terrain at screen center")
		quit(1)
		return

	var road_start := Vector3(-35.0, game._terrain_height(-35.0, -20.0), -20.0)
	var road_end := Vector3(45.0, game._terrain_height(45.0, 25.0), 25.0)
	var road_start_screen: Vector2 = game.camera.unproject_position(road_start)
	var road_end_screen: Vector2 = game.camera.unproject_position(road_end)
	if game._is_hud_touch(road_start_screen) or game._is_hud_touch(road_end_screen):
		push_error("GAMEPLAY TEST: construction test points overlap the HUD")
		quit(1)
		return

	game.mode = 0
	game._pointer_down(0, road_start_screen)
	game._pointer_move(0, road_end_screen)
	game._pointer_up(0, road_end_screen)
	if game.roads.size() != 1:
		push_error("GAMEPLAY TEST: drag gesture did not create a road")
		quit(1)
		return

	var second_start := Vector3(-15.0, game._terrain_height(-15.0, 35.0), 35.0)
	var second_end := Vector3(55.0, game._terrain_height(55.0, 75.0), 75.0)
	var second_start_screen: Vector2 = game.camera.unproject_position(second_start)
	var second_end_screen: Vector2 = game.camera.unproject_position(second_end)
	game._pointer_down(1, second_start_screen)
	game._pointer_up(1, second_start_screen)
	game._pointer_down(1, second_end_screen)
	game._pointer_up(1, second_end_screen)
	if game.roads.size() != 2:
		push_error("GAMEPLAY TEST: two-tap road placement did not create a road")
		quit(1)
		return

	game.mode = 1
	var zone_start := Vector3(-60.0, game._terrain_height(-60.0, -80.0), -80.0)
	var zone_end := Vector3(60.0, game._terrain_height(60.0, 80.0), 80.0)
	game._pointer_down(2, game.camera.unproject_position(zone_start))
	game._pointer_move(2, game.camera.unproject_position(zone_end))
	game._pointer_up(2, game.camera.unproject_position(zone_end))
	if game.zones.size() != 1:
		push_error("GAMEPLAY TEST: zone drag did not create a zoning area")
		quit(1)
		return

	var old_distance: float = game.camera_distance
	game._zoom_camera(0.82)
	if game.camera_distance_goal >= old_distance:
		push_error("GAMEPLAY TEST: zoom control did not update target distance")
		quit(1)
		return
	await process_frame
	if game.camera_distance >= old_distance:
		push_error("GAMEPLAY TEST: smoothed camera zoom did not advance")
		quit(1)
		return
	if not game._is_water_point(Vector3(-310.0, 0.0, 140.0)):
		push_error("GAMEPLAY TEST: lake footprint check failed")
		quit(1)
		return
	if game._terrain_height(390.0, -350.0) < 20.0:
		push_error("GAMEPLAY TEST: procedural hill height is missing")
		quit(1)
		return

	print("GAMEPLAY TEST PASSED: ray hit, road drag, two-tap road, zoning, zoom, lake and hills")
	quit(0)
