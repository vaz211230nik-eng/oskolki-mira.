extends Node3D

const DAY_SECONDS := 60.0
const SAWMILL_COST := 10
const STARTING_WOOD := 15

var wood := STARTING_WOOD
var stone := 0
var workers := 3
var day := 1
var paused := false
var day_clock := 0.0
var sawmill_built := false
var selected_label := "Выберите лесной участок или камни"

var camera: Camera3D
var hud_label: Label
var message_label: Label
var pause_button: Button
var build_button: Button
var world_root: Node3D
var audio_player: AudioStreamPlayer
var camera_target := Vector3.ZERO
var camera_dragging := false
var last_pointer := Vector2.ZERO
var pointer_moved := false
var camera_zoom := 19.0

func _ready() -> void:
	_build_world()
	_build_camera()
	_build_ui()
	_build_audio()
	_update_camera_transform()
	_update_ui()

func _process(delta: float) -> void:
	if paused:
		return
	day_clock += delta
	if day_clock >= DAY_SECONDS:
		day_clock -= DAY_SECONDS
		day += 1
		if sawmill_built and workers < 3:
			wood += 3
			_show_message("День %d: лесопилка произвела 3 дерева." % day)
		_update_ui()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.25
	add_child(sun)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.48, 0.68, 0.86)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.9
	env.environment = environment
	add_child(env)

	world_root = Node3D.new()
	world_root.name = "Island"
	add_child(world_root)

	_add_box("Остров", Vector3(0, -0.65, 0), Vector3(18, 1.2, 14), Color(0.24, 0.38, 0.27), false)
	_add_box("Скала острова", Vector3(0, -1.65, 0), Vector3(16.5, 1.2, 12.5), Color(0.28, 0.25, 0.23), false)

	for x in range(-7, 8, 2):
		for z in range(-5, 6, 2):
			if abs(x) < 2 and abs(z) < 2:
				continue
			var tile_color := Color(0.29, 0.43, 0.29) if ((x + z) % 4 == 0) else Color(0.32, 0.46, 0.31)
			_add_box("Трава", Vector3(x, 0.02, z), Vector3(1.92, 0.08, 1.92), tile_color, false)

	_add_resource("Лесной участок", Vector3(-4, 0.35, -2), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесной участок", Vector3(-5, 0.35, 2), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Лесной участок", Vector3(-2, 0.35, 4), Color(0.12, 0.36, 0.19), "forest")
	_add_resource("Каменный участок", Vector3(4, 0.3, -3), Color(0.42, 0.44, 0.48), "stone")
	_add_resource("Каменный участок", Vector3(5, 0.3, 2), Color(0.42, 0.44, 0.48), "stone")
	_add_box("Площадь поселения", Vector3(0, 0.12, 0), Vector3(3.2, 0.12, 3.2), Color(0.55, 0.43, 0.29), false)
	_add_box("Руины", Vector3(6, 0.25, 5), Vector3(1.6, 0.7, 1.2), Color(0.34, 0.34, 0.39), false)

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
	var material := StandardMaterial3D.new()
	material.albedo_color = color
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
	var visual := Node3D.new()
	body.add_child(visual)
	if kind == "forest":
		for i in range(3):
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.13
			trunk_mesh.bottom_radius = 0.18
			trunk_mesh.height = 0.8
			var trunk_mat := StandardMaterial3D.new()
			trunk_mat.albedo_color = Color(0.28, 0.16, 0.09)
			trunk_mesh.material = trunk_mat
			trunk.mesh = trunk_mesh
			trunk.position = Vector3((i - 1) * 0.42, 0.45, 0)
			visual.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 0.55
			crown_mesh.height = 1.1
			var crown_mat := StandardMaterial3D.new()
			crown_mat.albedo_color = color
			crown_mesh.material = crown_mat
			crown.mesh = crown_mesh
			crown.position = Vector3((i - 1) * 0.42, 1.15, 0)
			visual.add_child(crown)
	else:
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.65
		rock_mesh.height = 0.9
		var rock_mat := StandardMaterial3D.new()
		rock_mat.albedo_color = color
		rock_mesh.material = rock_mat
		rock.mesh = rock_mesh
		rock.position.y = 0.45
		visual.add_child(rock)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.95
	collision.shape = shape
	collision.position.y = 0.7
	body.add_child(collision)
	world_root.add_child(body)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_zoom
	camera.near = 0.1
	camera.far = 200.0
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(330, 150)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 20)
	column.add_child(hud_label)
	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.text = selected_label
	column.add_child(message_label)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	build_button = Button.new()
	build_button.text = "Построить лесопилку (10 дерева)"
	build_button.pressed.connect(_build_sawmill)
	buttons.add_child(build_button)
	pause_button = Button.new()
	pause_button.text = "Пауза"
	pause_button.pressed.connect(_toggle_pause)
	buttons.add_child(pause_button)
	var help := Label.new()
	help.text = "Нажмите на лес: +5 дерева. На камни: +2 камня."
	help.position = Vector2(20, 185)
	layer.add_child(help)

func _unhandled_input(event: InputEvent) -> void:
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
			_set_zoom(camera_zoom - 1.2)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera_zoom + 1.2)
	elif event is InputEventMouseMotion and camera_dragging:
		if (event.position - last_pointer).length() > 2.0:
			pointer_moved = true
		_pan_camera(event.position - last_pointer)
		last_pointer = event.position
	elif event is InputEventScreenTouch:
		if event.pressed:
			last_pointer = event.position
			pointer_moved = false
			camera_dragging = true
		else:
			if camera_dragging and not pointer_moved:
				_handle_world_tap(event.position)
			camera_dragging = false
	elif event is InputEventScreenDrag:
		if event.relative.length() > 2.0:
			pointer_moved = true
		_pan_camera(event.relative)
	elif event is InputEventMagnifyGesture:
		_set_zoom(camera_zoom / event.factor)

func _handle_world_tap(screen_pos: Vector2) -> void:
	if paused:
		return
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider is Node and collider.has_meta("resource_kind"):
		if collider.get_meta("depleted"):
			_show_message("Этот участок уже истощён.")
			_play_sfx("deny")
			return
		var kind: String = collider.get_meta("resource_kind")
		if kind == "forest":
			wood += 5
			_show_message("Добыто 5 дерева!")
			_spawn_feedback(collider.global_position + Vector3.UP * 2.5, "+5 ДЕРЕВА", Color(0.45, 0.9, 0.48))
			_play_sfx("wood")
		else:
			stone += 2
			_show_message("Добыто 2 камня!")
			_spawn_feedback(collider.global_position + Vector3.UP * 2.0, "+2 КАМНЯ", Color(0.72, 0.82, 1.0))
			_play_sfx("stone")
		_update_ui()

func _pan_camera(delta: Vector2) -> void:
	var scale := camera_zoom / 700.0
	camera_target += (-camera.global_transform.basis.x * delta.x + camera.global_transform.basis.z * delta.y) * scale
	camera_target.x = clampf(camera_target.x, -9.0, 9.0)
	camera_target.z = clampf(camera_target.z, -8.0, 8.0)
	_update_camera_transform()

func _set_zoom(value: float) -> void:
	camera_zoom = clampf(value, 10.0, 29.0)
	camera.size = camera_zoom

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
	audio_player = AudioStreamPlayer.new()
	audio_player.volume_db = -7.0
	add_child(audio_player)

func _play_sfx(kind: String) -> void:
	if not is_instance_valid(audio_player):
		return
	var frequency := 520.0
	var duration := 0.16
	if kind == "stone":
		frequency = 310.0
		duration = 0.2
	elif kind == "deny":
		frequency = 145.0
		duration = 0.12
	elif kind == "build":
		frequency = 420.0
		duration = 0.34
	var sample_rate := 22050
	var count := int(sample_rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / sample_rate
		var envelope := (1.0 - float(i) / count) * minf(1.0, float(i) / 80.0)
		var sample := sin(TAU * frequency * t) * envelope * 0.42
		bytes.encode_s16(i * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = bytes
	audio_player.stream = stream
	audio_player.play()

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
	if is_instance_valid(hud_label):
		hud_label.text = "ОСКОЛКИ МИРА\nДень: %d   Дерево: %d   Камень: %d\nРабочие: %d/3" % [day, wood, stone, workers]
	if is_instance_valid(build_button):
		build_button.disabled = sawmill_built or wood < SAWMILL_COST or workers <= 0
