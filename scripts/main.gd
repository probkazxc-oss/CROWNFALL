extends Node3D

const ARENA_WIDTH := 12.0
const ARENA_LENGTH := 24.0
const STARTING_ELIXIR := 5
const MAX_ELIXIR := 10
const KNIGHT_COST := 3

var elixir := STARTING_ELIXIR
var player_units: Array[Node3D] = []
var enemy_units: Array[Node3D] = []
var bot_timer := 0.0
var elixir_timer := 0.0
var elixir_label: Label
var message_label: Label
var summon_button: Button
var arena_camera: Camera3D
var drag_active := false
var drag_origin := Vector2.ZERO

const PLAYER_DEPLOY_MIN_Z := 1.0
const PLAYER_DEPLOY_MAX_Z := 10.5
const PLAYER_DEPLOY_HALF_WIDTH := 5.2
const DRAG_THRESHOLD := 35.0

func _ready() -> void:
	_build_arena()
	_build_camera()
	_build_lighting()
	_build_ui()
	message_label.text = "Зажми карту и перетащи на свою половину арены"
	_update_ui()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_card_drag(event.position)
		elif drag_active:
			_finish_card_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_card_drag(event.position)
		elif drag_active:
			_finish_card_drag(event.position)

func _begin_card_drag(screen_position: Vector2) -> void:
	if summon_button != null and summon_button.get_global_rect().has_point(screen_position):
		drag_active = true
		drag_origin = screen_position

func _finish_card_drag(screen_position: Vector2) -> void:
	var was_dragging := drag_origin.distance_to(screen_position) >= DRAG_THRESHOLD
	drag_active = false
	if not was_dragging:
		return
	get_viewport().set_input_as_handled()
	_try_deploy_at_screen(screen_position)

func _try_deploy_at_screen(screen_position: Vector2) -> void:
	if arena_camera == null:
		return
	var ray_origin := arena_camera.project_ray_origin(screen_position)
	var ray_direction := arena_camera.project_ray_normal(screen_position)
	var hit = Plane(Vector3.UP, -0.1).intersects_ray(ray_origin, ray_direction)
	if hit == null:
		message_label.text = "Не удалось определить место размещения"
		return
	var spawn_position: Vector3 = hit
	if absf(spawn_position.x) > PLAYER_DEPLOY_HALF_WIDTH or spawn_position.z < PLAYER_DEPLOY_MIN_Z or spawn_position.z > PLAYER_DEPLOY_MAX_Z:
		message_label.text = "Размещать юнитов можно только на своей половине"
		return
	_summon_at(spawn_position)

func _process(delta: float) -> void:
	elixir_timer += delta
	if elixir_timer >= 1.8:
		elixir_timer = 0.0
		elixir = mini(elixir + 1, MAX_ELIXIR)
		_update_ui()

	bot_timer += delta
	if bot_timer >= 7.0:
		bot_timer = 0.0
		_spawn_unit(false)

	_update_units(delta)

func _build_arena() -> void:
	_add_box("Ground", Vector3(ARENA_WIDTH, 0.5, ARENA_LENGTH), Vector3(0, -0.35, 0), Color(0.25, 0.48, 0.25))
	_add_box("River", Vector3(ARENA_WIDTH, 0.12, 1.8), Vector3(0, 0.02, 0), Color(0.12, 0.48, 0.78))

	for lane_x in [-3.2, 3.2]:
		_add_box("Bridge", Vector3(2.1, 0.22, 2.4), Vector3(lane_x, 0.15, 0), Color(0.48, 0.31, 0.18))

	_add_tower("Blue King Tower", Vector3(0, 0.9, 10.0), Color(0.18, 0.42, 0.9), true)
	_add_tower("Blue Left Tower", Vector3(-3.8, 0.65, 7.0), Color(0.22, 0.52, 0.95), true)
	_add_tower("Blue Right Tower", Vector3(3.8, 0.65, 7.0), Color(0.22, 0.52, 0.95), true)

	_add_tower("Red King Tower", Vector3(0, 0.9, -10.0), Color(0.85, 0.2, 0.18), false)
	_add_tower("Red Left Tower", Vector3(-3.8, 0.65, -7.0), Color(0.95, 0.32, 0.24), false)
	_add_tower("Red Right Tower", Vector3(3.8, 0.65, -7.0), Color(0.95, 0.32, 0.24), false)

func _build_camera() -> void:
	arena_camera = Camera3D.new()
	arena_camera.position = Vector3(0, 25, 20)
	arena_camera.look_at(Vector3.ZERO, Vector3.UP)
	arena_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	arena_camera.size = 26.0
	arena_camera.current = true
	add_child(arena_camera)

func _build_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.25
	add_child(light)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.05
	panel.anchor_right = 0.95
	panel.anchor_top = 0.91
	panel.anchor_bottom = 0.99
	layer.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)

	elixir_label = Label.new()
	elixir_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elixir_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elixir_label.add_theme_font_size_override("font_size", 24)
	row.add_child(elixir_label)

	summon_button = Button.new()
	summon_button.text = "Рыцарь · 3"
	summon_button.custom_minimum_size = Vector2(190, 64)
	summon_button.pressed.connect(_on_summon_pressed)
	row.add_child(summon_button)

	message_label = Label.new()
	message_label.anchor_left = 0.05
	message_label.anchor_right = 0.95
	message_label.anchor_top = 0.84
	message_label.anchor_bottom = 0.9
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(message_label)

func _on_summon_pressed() -> void:
	if elixir < KNIGHT_COST:
		message_label.text = "Недостаточно эликсира"
		return
	message_label.text = "Рыцарь выбран. Перетащи карту на свою половину арены."

func _summon_at(spawn_position: Vector3) -> void:
	if elixir < KNIGHT_COST:
		message_label.text = "Недостаточно эликсира"
		return
	elixir -= KNIGHT_COST
	_spawn_unit(true, spawn_position)
	message_label.text = "Рыцарь вступил в бой!"
	_update_ui()

func _spawn_unit(is_player: bool, spawn_position: Vector3 = Vector3.ZERO) -> void:
	var unit := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.35
	unit.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.55, 1.0) if is_player else Color(0.95, 0.25, 0.2)
	material.roughness = 0.82
	unit.material_override = material
	if is_player:
		if spawn_position == Vector3.ZERO:
			unit.position = Vector3(randf_range(-3.5, 3.5), 0.8, 8.0)
		else:
			unit.position = Vector3(spawn_position.x, 0.8, spawn_position.z)
	else:
		unit.position = Vector3(randf_range(-3.5, 3.5), 0.8, -8.0)
	add_child(unit)
	if is_player:
		player_units.append(unit)
	else:
		enemy_units.append(unit)

func _update_units(delta: float) -> void:
	for unit in player_units:
		if is_instance_valid(unit):
			unit.position.z -= 1.4 * delta
	for unit in enemy_units:
		if is_instance_valid(unit):
			unit.position.z += 1.4 * delta

func _add_tower(tower_name: String, tower_position: Vector3, color: Color, is_player: bool) -> void:
	var tower := Node3D.new()
	tower.name = tower_name
	tower.position = tower_position
	add_child(tower)

	var body := MeshInstance3D.new()
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.8
	body_mesh.bottom_radius = 1.0
	body_mesh.height = 1.8
	body.mesh = body_mesh
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = color
	body_material.roughness = 0.75
	body.material_override = body_material
	tower.add_child(body)

	var roof := MeshInstance3D.new()
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.0
	roof_mesh.bottom_radius = 0.95
	roof_mesh.height = 1.0
	roof.mesh = roof_mesh
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.88, 0.72, 0.32)
	roof.material_override = roof_material
	roof.position.y = 1.35
	tower.add_child(roof)

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, color: Color) -> void:
	var box := MeshInstance3D.new()
	box.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = box_size
	box.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	box.material_override = material
	box.position = box_position
	add_child(box)

func _update_ui() -> void:
	if is_instance_valid(elixir_label):
		elixir_label.text = "ЭЛИКСИР: %d / %d" % [elixir, MAX_ELIXIR]
