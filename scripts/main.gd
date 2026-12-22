extends Node3D

const ARENA_WIDTH := 12.0
const ARENA_LENGTH := 24.0
const STARTING_ELIXIR := 5
const MAX_ELIXIR := 10
const KNIGHT_COST := 3
const PLAYER_DEPLOY_MIN_Z := 1.5
const PLAYER_DEPLOY_MAX_Z := 10.5
const PLAYER_DEPLOY_HALF_WIDTH := 5.5
const GRID_TILE_SIZE := 1.0
const GRID_HALF_WIDTH := 6.0
const GRID_HALF_LENGTH := 12.0
const DRAG_THRESHOLD := 28.0
const UNIT_SPEED := 1.65
const UNIT_ATTACK_RANGE := 1.2
const UNIT_AGGRO_RANGE := 4.0
const UNIT_DAMAGE := 24.0
const UNIT_ATTACK_RATE := 1.2
const UNIT_FIRST_HIT := 0.5
const TOWER_RANGE := 5.8
const BASE_ELIXIR_INTERVAL := 2.8
const TOWER_DAMAGE := 16.0
const TOWER_ATTACK_RATE := 1.15

var elixir := float(STARTING_ELIXIR)
var bot_elixir := float(STARTING_ELIXIR)
var player_units: Array[Dictionary] = []
var enemy_units: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var bot_timer := 0.0
var elixir_timer := 0.0
var bot_elixir_timer := 0.0
var elixir_label: Label
var message_label: Label
var summon_button: Button
var arena_camera: Camera3D
var enemy_zone: MeshInstance3D
var deploy_marker: MeshInstance3D
var deployment_grid: Node3D
var marker_valid_material: StandardMaterial3D
var marker_invalid_material: StandardMaterial3D
var drag_active := false
var drag_origin := Vector2.ZERO
var game_over := false
var match_time_left := 180.0
var overtime_left := 120.0
var in_overtime := false
var elixir_multiplier := 1
var king_activated := {true: false, false: false}
var crowns_player := 0
var crowns_enemy := 0
var next_unit_id := 1
var crown_label: Label
var timer_label: Label
var projectiles: Array[Dictionary] = []
var sound_enabled := true

func _ready() -> void:
	_build_arena()
	_build_camera()
	_build_lighting()
	_build_ui()
	message_label.text = "Зажми карту и перетащи на свою половину"
	_update_match_clock_label()
	_update_ui()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin_card_drag(event.position)
		elif drag_active:
			_finish_card_drag(event.position)
	elif event is InputEventScreenDrag:
		if drag_active:
			_update_drag_preview(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin_card_drag(event.position)
		elif drag_active:
			_finish_card_drag(event.position)
	elif event is InputEventMouseMotion and drag_active:
		_update_drag_preview(event.position)

func _begin_card_drag(screen_position: Vector2) -> void:
	if game_over or summon_button == null:
		return
	if summon_button.get_global_rect().has_point(screen_position):
		drag_active = true
		drag_origin = screen_position
		enemy_zone.visible = true
		deploy_marker.visible = true
		deployment_grid.visible = true
		_update_drag_preview(screen_position)

func _finish_card_drag(screen_position: Vector2) -> void:
	var was_dragging := drag_origin.distance_to(screen_position) >= DRAG_THRESHOLD
	if was_dragging:
		get_viewport().set_input_as_handled()
		_try_deploy_at_screen(screen_position)
	drag_active = false
	enemy_zone.visible = false
	deploy_marker.visible = false
	deployment_grid.visible = false
	if not was_dragging:
		return

func _screen_to_arena(screen_position: Vector2) -> Variant:
	if arena_camera == null:
		return null
	var ray_origin := arena_camera.project_ray_origin(screen_position)
	var ray_direction := arena_camera.project_ray_normal(screen_position)
	return Plane(Vector3.UP, -0.1).intersects_ray(ray_origin, ray_direction)

func _update_drag_preview(screen_position: Vector2) -> void:
	var hit = _screen_to_arena(screen_position)
	if hit == null:
		deploy_marker.visible = false
		return
	var point: Vector3 = hit
	var snapped := _snap_to_deployment_tile(point)
	deploy_marker.position = Vector3(snapped.x, 0.025, snapped.z)
	var inside_arena := absf(point.x) <= GRID_HALF_WIDTH and absf(point.z) <= GRID_HALF_LENGTH
	var legal_tile := inside_arena and point.z >= 0.9 and point.z <= GRID_HALF_LENGTH
	deploy_marker.material_override = marker_valid_material if legal_tile else marker_invalid_material
	deploy_marker.visible = true

func _try_deploy_at_screen(screen_position: Vector2) -> void:
	var hit = _screen_to_arena(screen_position)
	if hit == null:
		message_label.text = "Не удалось определить место размещения"
		return
	var point: Vector3 = hit
	if absf(point.x) > GRID_HALF_WIDTH or absf(point.z) > GRID_HALF_LENGTH:
		message_label.text = "Выбери клетку внутри арены"
		return
	if point.z < 0.9:
		message_label.text = "Нельзя размещать юнита на стороне противника"
		return
	var snapped := _snap_to_deployment_tile(point)
	message_label.text = "Рыцарь размещён по клетке: X %.1f / Z %.1f" % [snapped.x, snapped.z]
	_summon_at(Vector3(snapped.x, 0.8, snapped.z))

func _process(delta: float) -> void:
	if game_over:
		return

	_update_match_clock(delta)
	if game_over:
		return
	elixir_timer += delta
	var elixir_interval := BASE_ELIXIR_INTERVAL / float(elixir_multiplier)
	while elixir_timer >= elixir_interval:
		elixir_timer -= elixir_interval
		if elixir < MAX_ELIXIR:
			elixir = minf(elixir + 1.0, float(MAX_ELIXIR))
			_update_ui()

	bot_elixir_timer += delta
	while bot_elixir_timer >= elixir_interval:
		bot_elixir_timer -= elixir_interval
		if bot_elixir < MAX_ELIXIR:
			bot_elixir = minf(bot_elixir + 1.0, float(MAX_ELIXIR))

	bot_timer += delta
	if bot_timer >= 1.0:
		bot_timer = 0.0
		_bot_think()

	_update_team_units(player_units, enemy_units, true, delta)
	if game_over:
		return
	_update_team_units(enemy_units, player_units, false, delta)
	if game_over:
		return
	_update_towers(delta)
	if game_over:
		return
	_update_projectiles(delta)
	_cleanup_dead_units()
	_cleanup_dead_towers()

func _build_arena() -> void:
	_add_box("ArenaGround", Vector3(ARENA_WIDTH, 0.5, ARENA_LENGTH), Vector3(0, -0.35, 0), Color(0.27, 0.48, 0.25))
	_add_box("BlueSideTint", Vector3(11.85, 0.018, 10.9), Vector3(0, -0.085, 6.45), Color(0.16, 0.32, 0.55, 0.16), true)
	_add_box("RedSideTint", Vector3(11.85, 0.018, 10.9), Vector3(0, -0.085, -6.45), Color(0.55, 0.16, 0.16, 0.16), true)
	_add_box("River", Vector3(ARENA_WIDTH, 0.12, 1.8), Vector3(0, -0.005, 0), Color(0.10, 0.42, 0.72))
	_add_box("RiverShimmer", Vector3(ARENA_WIDTH, 0.012, 0.12), Vector3(0, 0.061, 0), Color(0.38, 0.75, 0.92, 0.65), true)
	_add_box("LeftLaneStripeBlue", Vector3(0.06, 0.012, 9.0), Vector3(-3.2, -0.06, 5.4), Color(0.72, 0.84, 0.98, 0.32), true)
	_add_box("RightLaneStripeBlue", Vector3(0.06, 0.012, 9.0), Vector3(3.2, -0.06, 5.4), Color(0.72, 0.84, 0.98, 0.32), true)
	_add_box("LeftLaneStripeRed", Vector3(0.06, 0.012, 9.0), Vector3(-3.2, -0.06, -5.4), Color(0.98, 0.72, 0.68, 0.32), true)
	_add_box("RightLaneStripeRed", Vector3(0.06, 0.012, 9.0), Vector3(3.2, -0.06, -5.4), Color(0.98, 0.72, 0.68, 0.32), true)

	for lane_x in [-3.2, 3.2]:
		_add_box("BlueApproachPath", Vector3(2.15, 0.035, 5.2), Vector3(lane_x, -0.075, 3.45), Color(0.48, 0.40, 0.29))
		_add_box("RedApproachPath", Vector3(2.15, 0.035, 5.2), Vector3(lane_x, -0.075, -3.45), Color(0.48, 0.40, 0.29))
		_add_box("Bridge", Vector3(2.15, 0.22, 2.45), Vector3(lane_x, 0.12, 0), Color(0.48, 0.31, 0.18))
		_add_box("BridgeStripe", Vector3(0.10, 0.025, 2.2), Vector3(lane_x, 0.245, 0), Color(0.78, 0.61, 0.38))
		for rail_side in [-1.0, 1.0]:
			_add_box("BridgeRail", Vector3(0.12, 0.38, 2.35), Vector3(lane_x + rail_side * 1.05, 0.32, 0), Color(0.35, 0.24, 0.16))
	_add_box("NorthRiverBank", Vector3(12.0, 0.08, 0.18), Vector3(0, 0.02, -0.96), Color(0.48, 0.39, 0.25))
	_add_box("SouthRiverBank", Vector3(12.0, 0.08, 0.18), Vector3(0, 0.02, 0.96), Color(0.48, 0.39, 0.25))

	_add_box("LeftArenaBorder", Vector3(0.16, 0.32, 24.0), Vector3(-5.98, -0.02, 0), Color(0.34, 0.25, 0.16))
	_add_box("RightArenaBorder", Vector3(0.16, 0.32, 24.0), Vector3(5.98, -0.02, 0), Color(0.34, 0.25, 0.16))
	_add_box("TopArenaBorder", Vector3(12.0, 0.32, 0.16), Vector3(0, -0.02, -11.98), Color(0.34, 0.25, 0.16))
	_add_box("BottomArenaBorder", Vector3(12.0, 0.32, 0.16), Vector3(0, -0.02, 11.98), Color(0.34, 0.25, 0.16))

	_add_tower("Blue King Tower", Vector3(0, 0, 10.0), Color(0.18, 0.42, 0.9), true, true)
	_add_tower("Blue Left Tower", Vector3(-3.8, 0, 7.0), Color(0.22, 0.52, 0.95), true, false)
	_add_tower("Blue Right Tower", Vector3(3.8, 0, 7.0), Color(0.22, 0.52, 0.95), true, false)
	_add_tower("Red King Tower", Vector3(0, 0, -10.0), Color(0.85, 0.2, 0.18), false, true)
	_add_tower("Red Left Tower", Vector3(-3.8, 0, -7.0), Color(0.95, 0.32, 0.24), false, false)
	_add_tower("Red Right Tower", Vector3(3.8, 0, -7.0), Color(0.95, 0.32, 0.24), false, false)

	_build_arena_decorations()

	enemy_zone = MeshInstance3D.new()
	enemy_zone.name = "EnemyNoDeployZone"
	var zone_mesh := BoxMesh.new()
	zone_mesh.size = Vector3(11.85, 0.025, 10.9)
	enemy_zone.mesh = zone_mesh
	var zone_material := StandardMaterial3D.new()
	zone_material.albedo_color = Color(1.0, 0.08, 0.08, 0.30)
	zone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	enemy_zone.material_override = zone_material
	enemy_zone.position = Vector3(0, -0.045, -6.45)
	enemy_zone.visible = false
	add_child(enemy_zone)

	deployment_grid = Node3D.new()
	deployment_grid.name = "DeploymentGrid"
	deployment_grid.visible = false
	add_child(deployment_grid)
	var grid_material := StandardMaterial3D.new()
	grid_material.albedo_color = Color(0.82, 0.91, 0.98, 0.28)
	grid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x in range(-6, 7):
		var vertical := MeshInstance3D.new()
		var vertical_mesh := BoxMesh.new()
		vertical_mesh.size = Vector3(0.018, 0.008, 11.0)
		vertical.mesh = vertical_mesh
		vertical.material_override = grid_material
		vertical.position = Vector3(float(x), -0.062, 6.5)
		deployment_grid.add_child(vertical)
	for z in range(1, 13):
		var horizontal := MeshInstance3D.new()
		var horizontal_mesh := BoxMesh.new()
		horizontal_mesh.size = Vector3(12.0, 0.008, 0.018)
		horizontal.mesh = horizontal_mesh
		horizontal.material_override = grid_material
		horizontal.position = Vector3(0, -0.062, float(z))
		deployment_grid.add_child(horizontal)

	deploy_marker = MeshInstance3D.new()
	deploy_marker.name = "DeployPreview"
	var marker_mesh := BoxMesh.new()
	marker_mesh.size = Vector3(0.92, 0.035, 0.92)
	deploy_marker.mesh = marker_mesh
	marker_valid_material = StandardMaterial3D.new()
	marker_valid_material.albedo_color = Color(0.20, 0.95, 0.35, 0.72)
	marker_valid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_valid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_invalid_material = StandardMaterial3D.new()
	marker_invalid_material.albedo_color = Color(1.0, 0.12, 0.12, 0.85)
	marker_invalid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_invalid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	deploy_marker.material_override = marker_valid_material
	deploy_marker.visible = false
	add_child(deploy_marker)

func _build_arena_decorations() -> void:
	# Shared MultiMesh batches add detail without creating dozens of draw calls.
	var grass_mesh := SphereMesh.new()
	grass_mesh.radius = 0.22
	grass_mesh.height = 0.30
	grass_mesh.radial_segments = 6
	grass_mesh.rings = 3
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.35, 0.57, 0.27)
	grass_material.roughness = 1.0
	var grass_positions: Array[Vector3] = [
		Vector3(-5.35, -0.015, -9.2), Vector3(5.35, -0.015, -9.2),
		Vector3(-5.35, -0.015, -6.0), Vector3(5.35, -0.015, -6.0),
		Vector3(-5.35, -0.015, -3.0), Vector3(5.35, -0.015, -3.0),
		Vector3(-5.35, -0.015, 3.0), Vector3(5.35, -0.015, 3.0),
		Vector3(-5.35, -0.015, 6.0), Vector3(5.35, -0.015, 6.0),
		Vector3(-5.35, -0.015, 9.2), Vector3(5.35, -0.015, 9.2)
	]
	var grass_batch := MultiMesh.new()
	grass_batch.transform_format = MultiMesh.TRANSFORM_3D
	grass_batch.mesh = grass_mesh
	grass_batch.instance_count = grass_positions.size()
	for i in range(grass_positions.size()):
		var stretch := Vector3(1.0 + float(i % 3) * 0.18, 0.55 + float(i % 2) * 0.15, 0.9)
		grass_batch.set_instance_transform(i, Transform3D(Basis().scaled(stretch), grass_positions[i]))
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "ArenaGrassDetails"
	grass_instance.multimesh = grass_batch
	grass_instance.material_override = grass_material
	add_child(grass_instance)

	var stone_mesh := SphereMesh.new()
	stone_mesh.radius = 0.28
	stone_mesh.height = 0.24
	stone_mesh.radial_segments = 6
	stone_mesh.rings = 3
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.43, 0.43, 0.39)
	stone_material.roughness = 1.0
	var stone_positions: Array[Vector3] = [
		Vector3(-5.55, 0.015, -10.7), Vector3(5.55, 0.015, -10.7),
		Vector3(-5.55, 0.015, -4.5), Vector3(5.55, 0.015, -4.5),
		Vector3(-5.55, 0.015, 4.5), Vector3(5.55, 0.015, 4.5),
		Vector3(-5.55, 0.015, 10.7), Vector3(5.55, 0.015, 10.7)
	]
	var stone_batch := MultiMesh.new()
	stone_batch.transform_format = MultiMesh.TRANSFORM_3D
	stone_batch.mesh = stone_mesh
	stone_batch.instance_count = stone_positions.size()
	for i in range(stone_positions.size()):
		var stone_scale := Vector3(1.2 + float(i % 2) * 0.5, 0.55, 0.8 + float(i % 3) * 0.2)
		stone_batch.set_instance_transform(i, Transform3D(Basis().scaled(stone_scale), stone_positions[i]))
	var stone_instance := MultiMeshInstance3D.new()
	stone_instance.name = "ArenaBorderStones"
	stone_instance.multimesh = stone_batch
	stone_instance.material_override = stone_material
	add_child(stone_instance)

	var ripple_mesh := SphereMesh.new()
	ripple_mesh.radius = 0.18
	ripple_mesh.height = 0.18
	ripple_mesh.radial_segments = 8
	ripple_mesh.rings = 3
	var ripple_material := StandardMaterial3D.new()
	ripple_material.albedo_color = Color(0.55, 0.82, 0.96, 0.42)
	ripple_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ripple_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ripple_positions: Array[Vector3] = [
		Vector3(-4.5, 0.075, -0.34), Vector3(-2.4, 0.075, 0.30),
		Vector3(-0.2, 0.075, -0.28), Vector3(2.1, 0.075, 0.34),
		Vector3(4.35, 0.075, -0.32)
	]
	var ripple_batch := MultiMesh.new()
	ripple_batch.transform_format = MultiMesh.TRANSFORM_3D
	ripple_batch.mesh = ripple_mesh
	ripple_batch.instance_count = ripple_positions.size()
	for i in range(ripple_positions.size()):
		var ripple_scale := Vector3(2.0, 0.10, 0.42)
		ripple_batch.set_instance_transform(i, Transform3D(Basis().scaled(ripple_scale), ripple_positions[i]))
	var ripple_instance := MultiMeshInstance3D.new()
	ripple_instance.name = "RiverHighlights"
	ripple_instance.multimesh = ripple_batch
	ripple_instance.material_override = ripple_material
	add_child(ripple_instance)

func _snap_to_deployment_tile(point: Vector3) -> Vector3:
	var tile_x := floorf(point.x / GRID_TILE_SIZE) * GRID_TILE_SIZE + GRID_TILE_SIZE * 0.5
	var tile_z := floorf(point.z / GRID_TILE_SIZE) * GRID_TILE_SIZE + GRID_TILE_SIZE * 0.5
	tile_x = clampf(tile_x, -GRID_HALF_WIDTH + 0.5, GRID_HALF_WIDTH - 0.5)
	tile_z = clampf(tile_z, PLAYER_DEPLOY_MIN_Z, PLAYER_DEPLOY_MAX_Z)
	return Vector3(tile_x, 0.0, tile_z)

func _build_camera() -> void:
	arena_camera = Camera3D.new()
	arena_camera.name = "ArenaCamera"
	arena_camera.position = Vector3(0, 25, 21)
	arena_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	arena_camera.size = 27.0
	arena_camera.current = true
	add_child(arena_camera)
	arena_camera.look_at(Vector3(0, 0, 0), Vector3.UP)

func _build_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -25, 0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	light.shadow_bias = 0.06
	add_child(light)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.38, 0.58, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.90)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.905
	panel.anchor_bottom = 0.99
	layer.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	elixir_label = Label.new()
	elixir_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elixir_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elixir_label.add_theme_font_size_override("font_size", 20)
	row.add_child(elixir_label)

	timer_label = Label.new()
	timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.custom_minimum_size = Vector2(72, 0)
	timer_label.add_theme_font_size_override("font_size", 20)
	row.add_child(timer_label)

	summon_button = Button.new()
	summon_button.text = "Рыцарь · 3"
	summon_button.custom_minimum_size = Vector2(190, 72)
	summon_button.add_theme_font_size_override("font_size", 22)
	summon_button.pressed.connect(_on_summon_pressed)
	row.add_child(summon_button)

	crown_label = Label.new()
	crown_label.anchor_left = 0.04
	crown_label.anchor_right = 0.96
	crown_label.anchor_top = 0.015
	crown_label.anchor_bottom = 0.075
	crown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crown_label.add_theme_font_size_override("font_size", 23)
	layer.add_child(crown_label)

	message_label = Label.new()
	message_label.anchor_left = 0.04
	message_label.anchor_right = 0.96
	message_label.anchor_top = 0.835
	message_label.anchor_bottom = 0.90
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(message_label)

func _on_summon_pressed() -> void:
	if game_over:
		return
	if elixir < KNIGHT_COST:
		message_label.text = "Недостаточно эликсира"
		return
	message_label.text = "Карта выбрана. Зажми её и перетащи на арену."

func _summon_at(spawn_position: Vector3) -> void:
	if elixir < KNIGHT_COST:
		message_label.text = "Недостаточно эликсира"
		return
	elixir -= KNIGHT_COST
	_spawn_unit(true, spawn_position)
	_play_sound("spawn")
	_update_ui()

func _spawn_unit(is_player: bool, spawn_position: Vector3) -> void:
	var unit := Node3D.new()
	unit.name = "BlueKnight" if is_player else "RedRaider"
	unit.position = spawn_position
	add_child(unit)

	var team_color := Color(0.20, 0.55, 1.0) if is_player else Color(0.88, 0.22, 0.18)
	var armor_color := Color(0.58, 0.72, 0.86) if is_player else Color(0.55, 0.25, 0.20)
	var gold_color := Color(0.95, 0.72, 0.25)
	var dark_color := Color(0.12, 0.15, 0.20)

	var torso := CapsuleMesh.new()
	torso.radius = 0.31
	torso.height = 0.92
	_add_unit_part(unit, "Armor", torso, armor_color, Vector3(0, 0.88, 0))
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.42
	_add_unit_part(unit, "Head", head, Color(0.82, 0.65, 0.48), Vector3(0, 1.48, 0))
	var helmet := SphereMesh.new()
	helmet.radius = 0.245
	helmet.height = 0.28
	_add_unit_part(unit, "Helmet", helmet, team_color, Vector3(0, 1.60, 0))
	var plume := BoxMesh.new()
	plume.size = Vector3(0.10, 0.28, 0.10)
	_add_unit_part(unit, "HelmetPlume", plume, gold_color, Vector3(0, 1.82, 0))
	var shoulder := SphereMesh.new()
	shoulder.radius = 0.19
	shoulder.height = 0.30
	_add_unit_part(unit, "LeftShoulder", shoulder, team_color, Vector3(-0.34, 1.12, 0))
	_add_unit_part(unit, "RightShoulder", shoulder, team_color, Vector3(0.34, 1.12, 0))

	var shield := BoxMesh.new()
	shield.size = Vector3(0.42, 0.52, 0.14)
	_add_unit_part(unit, "Shield", shield, team_color.darkened(0.12), Vector3(-0.43, 0.91, 0.18), Vector3(0, 0, -0.08))
	var shield_mark := BoxMesh.new()
	shield_mark.size = Vector3(0.20, 0.30, 0.025)
	_add_unit_part(unit, "ShieldMark", shield_mark, gold_color, Vector3(-0.43, 0.91, 0.265))

	var sword := BoxMesh.new()
	sword.size = Vector3(0.10, 0.62, 0.055)
	_add_unit_part(unit, "SwordBlade", sword, Color(0.78, 0.86, 0.92), Vector3(0.43, 1.12, 0.04), Vector3(0, 0, -0.22))
	var hilt := BoxMesh.new()
	hilt.size = Vector3(0.28, 0.07, 0.09)
	_add_unit_part(unit, "SwordHilt", hilt, gold_color, Vector3(0.43, 0.83, 0.04))

	var bar_back := BoxMesh.new()
	bar_back.size = Vector3(0.92, 0.10, 0.05)
	_add_unit_part(unit, "HealthBarBack", bar_back, dark_color, Vector3(0, 2.08, 0))
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.84, 0.065, 0.06)
	var health_fill := _add_unit_part(unit, "HealthBarFill", bar_mesh, Color(0.18, 0.92, 0.30), Vector3(0, 2.08, 0.04))

	var unit_data: Dictionary = {
		"id": next_unit_id,
		"node": unit,
		"hp": 160.0,
		"max_hp": 160.0,
		"health_fill": health_fill,
		"team": "blue" if is_player else "red",
		"cooldown": UNIT_FIRST_HIT,
		"deploy_timer": 1.0,
		"damage": UNIT_DAMAGE,
		"speed": UNIT_SPEED,
		"dead": false,
		"age": 0.0
	}
	next_unit_id += 1
	if is_player:
		player_units.append(unit_data)
	else:
		enemy_units.append(unit_data)

func _add_unit_part(parent: Node3D, part_name: String, mesh: Mesh, color: Color, local_position: Vector3, local_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	part.material_override = material
	part.position = local_position
	part.rotation = local_rotation
	parent.add_child(part)
	return part

func _bot_think() -> void:
	if bot_elixir < KNIGHT_COST:
		return
	var lane_x := -3.2 if randf() < 0.5 else 3.2
	var nearest_distance := INF
	for data in player_units:
		if bool(data.get("dead", false)):
			continue
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			continue
		var distance := node.position.distance_to(Vector3(0, 0, -8))
		if distance < nearest_distance:
			nearest_distance = distance
			lane_x = -3.2 if node.position.x < 0.0 else 3.2
	bot_elixir -= KNIGHT_COST
	_spawn_unit(false, Vector3(lane_x, 0.8, -8.0))
	_play_sound("spawn")
	bot_timer = -2.0

func _update_team_units(own_units: Array[Dictionary], opposing_units: Array[Dictionary], is_player: bool, delta: float) -> void:
	for i in range(own_units.size()):
		var data: Dictionary = own_units[i]
		if bool(data.get("dead", false)):
			continue
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			data["dead"] = true
			own_units[i] = data
			continue

		var deploy_timer := float(data.get("deploy_timer", 0.0))
		if deploy_timer > 0.0:
			data["deploy_timer"] = maxf(deploy_timer - delta, 0.0)
			data["age"] = float(data.get("age", 0.0)) + delta
			node.position.y = 0.8 + sin(float(data["age"]) * 7.0) * 0.035
			own_units[i] = data
			continue

		data["cooldown"] = maxf(float(data["cooldown"]) - delta, 0.0)
		# Clash Royale-style target selection: choose the nearest valid enemy,
		# whether it is a troop or a tower. Re-evaluate continuously as the fight moves.
		var target_unit_index := _nearest_living_unit(opposing_units, node.position, UNIT_AGGRO_RANGE)
		var target_tower_index := _nearest_living_tower(not is_player, node.position)
		var target_is_unit := false
		var target_node: Node3D = null

		var unit_distance := INF
		if target_unit_index >= 0:
			var candidate_unit: Node3D = opposing_units[target_unit_index]["node"]
			unit_distance = _flat_distance(node.position, candidate_unit.position)

		var tower_distance := INF
		if target_tower_index >= 0:
			var candidate_tower: Node3D = towers[target_tower_index]["node"]
			tower_distance = _flat_distance(node.position, candidate_tower.position)

		if target_unit_index >= 0 and unit_distance <= tower_distance:
			target_is_unit = true
			target_node = opposing_units[target_unit_index]["node"]
		elif target_tower_index >= 0:
			target_node = towers[target_tower_index]["node"]
		else:
			own_units[i] = data
			continue

		var target_position: Vector3 = target_node.position
		var distance := _flat_distance(node.position, target_position)
		data["age"] = float(data.get("age", 0.0)) + delta
		node.position.y = 0.8 + sin(float(data["age"]) * 7.0) * 0.035
		var attack_range := UNIT_ATTACK_RANGE if target_is_unit else 1.55
		if distance <= attack_range:
			if float(data["cooldown"]) <= 0.0:
				data["cooldown"] = UNIT_ATTACK_RATE
				if target_is_unit:
					_spawn_hit_effect(target_node.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.72, 0.32))
					_play_sound("hit")
					_apply_damage_to_unit(target_node, float(data["damage"]))
				else:
					_spawn_hit_effect(target_node.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.72, 0.32))
					_play_sound("hit")
					_damage_tower(target_tower_index, float(data["damage"]))
		else:
			var movement_target := target_position
			if not target_is_unit:
				var away := Vector2(node.position.x - target_position.x, node.position.z - target_position.z)
				if away.length() < 0.01:
					away = Vector2(0.0, 1.0 if is_player else -1.0)
				var approach_offset := away.normalized() * 1.35
				movement_target = target_position + Vector3(approach_offset.x, 0.0, approach_offset.y)
			var waypoint := _movement_waypoint(node.position, movement_target)
			var direction := Vector3(waypoint.x - node.position.x, 0.0, waypoint.z - node.position.z)
			if direction.length() > 0.01:
				node.position += direction.normalized() * float(data["speed"]) * delta
				node.rotation.y = atan2(direction.x, direction.z)
		own_units[i] = data

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

func _find_unit_by_id(unit_list: Array[Dictionary], unit_id: int) -> int:
	for i in range(unit_list.size()):
		if int(unit_list[i].get("id", -1)) == unit_id and not bool(unit_list[i].get("dead", false)):
			return i
	return -1

func _find_tower_by_node(target: Node3D) -> int:
	for i in range(towers.size()):
		var data: Dictionary = towers[i]
		if not bool(data.get("dead", false)) and data.get("node") == target:
			return i
	return -1

func _nearest_living_unit(unit_list: Array[Dictionary], from_position: Vector3, max_distance: float) -> int:
	var best_index := -1
	var best_distance := max_distance
	for i in range(unit_list.size()):
		var data: Dictionary = unit_list[i]
		if bool(data.get("dead", false)):
			continue
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			continue
		var distance := Vector2(from_position.x, from_position.z).distance_to(Vector2(node.position.x, node.position.z))
		if distance < best_distance:
			best_distance = distance
			best_index = i
	return best_index

func _nearest_living_tower(is_player_tower: bool, from_position: Vector3) -> int:
	var best_index := -1
	var best_distance := INF
	for i in range(towers.size()):
		var data: Dictionary = towers[i]
		if bool(data.get("dead", false)) or bool(data["is_player"]) != is_player_tower:
			continue
		if bool(data.get("is_king", false)) and not bool(data.get("active", false)):
			continue
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			continue
		var distance := Vector2(from_position.x, from_position.z).distance_to(Vector2(node.position.x, node.position.z))
		if distance < best_distance:
			best_distance = distance
			best_index = i
	return best_index

func _damage_unit(unit_list: Array[Dictionary], index: int, damage: float) -> void:
	if index < 0 or index >= unit_list.size():
		return
	var data: Dictionary = unit_list[index]
	if bool(data.get("dead", false)):
		return
	data["hp"] = maxf(float(data["hp"]) - maxf(damage, 0.0), 0.0)
	var ratio := clampf(float(data["hp"]) / maxf(float(data["max_hp"]), 1.0), 0.0, 1.0)
	var health_fill: MeshInstance3D = data.get("health_fill")
	if is_instance_valid(health_fill):
		health_fill.scale.x = maxf(ratio, 0.001)
		health_fill.position.x = -0.42 * (1.0 - ratio)
	if float(data["hp"]) <= 0.0:
		data["dead"] = true
		var node: Node3D = data["node"]
		if is_instance_valid(node):
			node.set_meta("is_dead", true)
			var death_tween := create_tween()
			death_tween.tween_property(node, "scale", Vector3(0.05, 0.05, 0.05), 0.22)
			death_tween.tween_callback(node.queue_free)
	unit_list[index] = data

func _apply_damage_to_unit(target: Node3D, damage: float) -> void:
	if not is_instance_valid(target) or target.get_meta("is_dead", false):
		return
	for i in range(player_units.size()):
		if player_units[i]["node"] == target:
			_damage_unit(player_units, i, damage)
			return
	for i in range(enemy_units.size()):
		if enemy_units[i]["node"] == target:
			_damage_unit(enemy_units, i, damage)
			return

func _update_towers(delta: float) -> void:
	for i in range(towers.size()):
		var data: Dictionary = towers[i]
		if bool(data.get("dead", false)):
			continue
		var node: Node3D = data["node"]
		if not is_instance_valid(node):
			data["dead"] = true
			towers[i] = data
			continue
		data["cooldown"] = maxf(float(data["cooldown"]) - delta, 0.0)
		if bool(data["is_king"]) and not bool(data.get("active", false)):
			towers[i] = data
			continue
		var target_list: Array[Dictionary] = enemy_units if bool(data["is_player"]) else player_units
		var target_index := _nearest_living_unit(target_list, node.position, TOWER_RANGE)
		if target_index >= 0 and float(data["cooldown"]) <= 0.0:
			data["cooldown"] = TOWER_ATTACK_RATE
			var target_node: Node3D = target_list[target_index]["node"]
			_spawn_projectile(node.global_position + Vector3(0, 1.8, 0), target_node, TOWER_DAMAGE, Color(1.0, 0.82, 0.30))
		towers[i] = data

func _damage_tower(index: int, damage: float) -> void:
	if index < 0 or index >= towers.size():
		return
	var data: Dictionary = towers[index]
	if bool(data.get("dead", false)):
		return
	data["hp"] = maxf(float(data["hp"]) - maxf(damage, 0.0), 0.0)
	var ratio := clampf(float(data["hp"]) / float(data["max_hp"]), 0.0, 1.0)
	var bar: MeshInstance3D = data["health_fill"]
	bar.scale.x = maxf(ratio, 0.001)
	bar.position.x = -0.70 * (1.0 - ratio)
	# In Clash Royale the King Tower wakes up when it takes damage,
	# not only when a Princess/Crown Tower is destroyed.
	if bool(data["is_king"]) and float(data["hp"]) > 0.0 and not bool(data.get("active", false)):
		towers[index] = data
		_activate_king_tower(bool(data["is_player"]))
		data = towers[index]
	if float(data["hp"]) <= 0.0:
		data["dead"] = true
		_play_sound("tower")
		var tower_node: Node3D = data["node"]
		if is_instance_valid(tower_node):
			var collapse := create_tween()
			collapse.set_parallel(true)
			collapse.tween_property(tower_node, "scale", Vector3(1.15, 0.08, 1.15), 0.45)
			collapse.tween_property(tower_node, "rotation:z", 0.35, 0.45)
			collapse.chain().tween_callback(tower_node.queue_free)
		if bool(data["is_king"]):
			game_over = true
			message_label.text = "ПОБЕДА!" if not bool(data["is_player"]) else "ПОРАЖЕНИЕ"
		else:
			if bool(data["is_player"]):
				crowns_enemy += 1
			else:
				crowns_player += 1
			_activate_king_tower(bool(data["is_player"]))
			_update_ui()
			if in_overtime:
				_finish_match(not bool(data["is_player"]), "ВНЕЗАПНАЯ СМЕРТЬ")
	towers[index] = data

func _cleanup_dead_units() -> void:
	var kept_player: Array[Dictionary] = []
	for data in player_units:
		if not bool(data.get("dead", false)):
			kept_player.append(data)
	player_units = kept_player

	var kept_enemy: Array[Dictionary] = []
	for data in enemy_units:
		if not bool(data.get("dead", false)):
			kept_enemy.append(data)
	enemy_units = kept_enemy

func _cleanup_dead_towers() -> void:
	var kept: Array[Dictionary] = []
	for data in towers:
		if not bool(data.get("dead", false)):
			kept.append(data)
	towers = kept

func _add_tower(tower_name: String, tower_position: Vector3, color: Color, is_player: bool, is_king: bool) -> void:
	var tower := Node3D.new()
	tower.name = tower_name
	tower.position = tower_position
	add_child(tower)

	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 1.02
	base_mesh.bottom_radius = 1.12
	base_mesh.height = 0.28
	_add_unit_part(tower, "StoneBase", base_mesh, Color(0.34, 0.32, 0.29), Vector3(0, 0.14, 0))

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
	body.position.y = 0.9
	tower.add_child(body)

	var trim_mesh := CylinderMesh.new()
	trim_mesh.top_radius = 0.86
	trim_mesh.bottom_radius = 0.90
	trim_mesh.height = 0.16
	_add_unit_part(tower, "GoldTrim", trim_mesh, Color(0.82, 0.65, 0.30), Vector3(0, 1.62, 0))

	for battlement_x in [-0.58, 0.58]:
		for battlement_z in [-0.58, 0.58]:
			var battlement_mesh := BoxMesh.new()
			battlement_mesh.size = Vector3(0.30, 0.34, 0.30)
			_add_unit_part(tower, "Battlement", battlement_mesh, color.lightened(0.12), Vector3(battlement_x, 1.88, battlement_z))

	var roof := MeshInstance3D.new()
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.0
	roof_mesh.bottom_radius = 0.95
	roof_mesh.height = 1.0
	roof.mesh = roof_mesh
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.88, 0.72, 0.32)
	roof.material_override = roof_material
	roof.position.y = 2.3
	tower.add_child(roof)

	var health_back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(1.55, 0.11, 0.10)
	health_back.mesh = back_mesh
	var back_material := StandardMaterial3D.new()
	back_material.albedo_color = Color(0.12, 0.08, 0.08)
	health_back.material_override = back_material
	health_back.position = Vector3(0, 2.95, 0)
	tower.add_child(health_back)

	var health_fill := MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(1.45, 0.075, 0.12)
	health_fill.mesh = fill_mesh
	var fill_material := StandardMaterial3D.new()
	fill_material.albedo_color = Color(0.20, 0.90, 0.28)
	health_fill.material_override = fill_material
	health_fill.position = Vector3(0, 2.95, -0.02)
	tower.add_child(health_fill)

	var max_hp := 1400.0 if is_king else 850.0
	towers.append({
		"node": tower,
		"hp": max_hp,
		"max_hp": max_hp,
		"is_player": is_player,
		"is_king": is_king,
		"cooldown": 0.5,
		"health_fill": health_fill,
		"active": not is_king,
		"dead": false
	})

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, color: Color, transparent: bool = false) -> void:
	var box := MeshInstance3D.new()
	box.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = box_size
	box.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	if transparent or color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material_override = material
	box.position = box_position
	add_child(box)

func _update_ui() -> void:
	if is_instance_valid(elixir_label):
		var multiplier_text := " ×3" if elixir_multiplier == 3 else (" ×2" if elixir_multiplier == 2 else "")
		elixir_label.text = "ЭЛИКСИР%s: %d / %d" % [multiplier_text, int(floor(elixir)), MAX_ELIXIR]
	if is_instance_valid(crown_label):
		crown_label.text = "КОРОНЫ   %d : %d" % [crowns_player, crowns_enemy]

func _movement_waypoint(from_position: Vector3, target_position: Vector3) -> Vector3:
	var from_side := signf(from_position.z)
	var target_side := signf(target_position.z)
	if from_side != 0.0 and target_side != 0.0 and from_side != target_side:
		var bridge_x := -3.2 if absf(from_position.x + 3.2) < absf(from_position.x - 3.2) else 3.2
		if absf(from_position.z) > 0.65:
			return Vector3(bridge_x, from_position.y, signf(from_position.z) * 0.45)
		return Vector3(bridge_x, from_position.y, -signf(from_position.z) * 0.65)
	return target_position

func _spawn_projectile(start_position: Vector3, target: Node3D, damage: float, color: Color) -> void:
	if not is_instance_valid(target):
		return
	var shot := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	shot.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.8
	shot.material_override = material
	shot.global_position = start_position
	add_child(shot)
	projectiles.append({"node": shot, "target": target, "damage": damage, "speed": 12.0, "color": color})

func _update_projectiles(delta: float) -> void:
	var remaining: Array[Dictionary] = []
	for shot_data in projectiles:
		var shot: Node3D = shot_data["node"]
		var target: Node3D = shot_data["target"]
		if not is_instance_valid(shot) or not is_instance_valid(target):
			if is_instance_valid(shot):
				shot.queue_free()
			continue
		var destination := target.global_position + Vector3(0, 0.8, 0)
		var offset := destination - shot.global_position
		if offset.length() <= float(shot_data["speed"]) * delta + 0.25:
			_spawn_hit_effect(destination, shot_data["color"])
			_apply_projectile_damage(target, float(shot_data["damage"]))
			shot.queue_free()
		else:
			shot.global_position += offset.normalized() * float(shot_data["speed"]) * delta
			remaining.append(shot_data)
	projectiles = remaining

func _apply_projectile_damage(target: Node3D, damage: float) -> void:
	_apply_damage_to_unit(target, damage)

func _play_sound(kind: String) -> void:
	if not sound_enabled:
		return
	var sample_rate := 22050
	var duration := 0.16 if kind == "hit" else (0.28 if kind == "spawn" else 0.42)
	var sample_count := int(sample_rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var base_frequency := 185.0 if kind == "hit" else (420.0 if kind == "spawn" else 95.0)
	for sample_index in range(sample_count):
		var t := float(sample_index) / float(sample_rate)
		var progress := t / duration
		var frequency := base_frequency
		if kind == "spawn":
			frequency = base_frequency + 260.0 * progress
		elif kind == "tower":
			frequency = base_frequency * (1.0 - 0.55 * progress)
		var envelope := pow(maxf(1.0 - progress, 0.0), 2.0)
		var wave := sin(TAU * frequency * t) * 0.72 + sin(TAU * frequency * 2.01 * t) * 0.18
		if kind == "hit":
			wave += sin(TAU * 740.0 * t) * 0.10
		var value := int(clampf(wave * envelope * 10500.0, -32767.0, 32767.0))
		pcm.encode_s16(sample_index * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -9.0 if kind == "hit" else -5.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _spawn_hit_effect(at_position: Vector3, color: Color) -> void:
	var flash := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	flash.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	flash.material_override = material
	flash.position = at_position
	flash.scale = Vector3(0.35, 0.35, 0.35)
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3(1.6, 1.6, 1.6), 0.16)
	tween.tween_callback(flash.queue_free)

func _update_match_clock(delta: float) -> void:
	if in_overtime:
		overtime_left = maxf(overtime_left - delta, 0.0)
		if overtime_left <= 0.0:
			_finish_match_by_tower_health()
	else:
		match_time_left = maxf(match_time_left - delta, 0.0)
		if match_time_left <= 0.0:
			var player_crowns := _crown_count(true)
			var enemy_crowns := _crown_count(false)
			if player_crowns != enemy_crowns:
				_finish_match(player_crowns > enemy_crowns, "ПО КОРОНАМ")
			else:
				in_overtime = true
				overtime_left = 120.0
				message_label.text = "ДОПОЛНИТЕЛЬНОЕ ВРЕМЯ!"
	_update_elixir_phase()
	_update_match_clock_label()

func _update_elixir_phase() -> void:
	var next_multiplier := 1
	if in_overtime:
		next_multiplier = 3 if overtime_left <= 60.0 else 2
	elif match_time_left <= 60.0:
		next_multiplier = 2
	if next_multiplier != elixir_multiplier:
		elixir_multiplier = next_multiplier
		if elixir_multiplier == 2:
			message_label.text = "ДВОЙНОЙ ЭЛИКСИР!"
		elif elixir_multiplier == 3:
			message_label.text = "ТРОЙНОЙ ЭЛИКСИР!"
		_update_ui()

func _crown_count(player_side: bool) -> int:
	return crowns_player if player_side else crowns_enemy

func _finish_match(player_won: bool, reason: String) -> void:
	game_over = true
	message_label.text = ("ПОБЕДА " if player_won else "ПОРАЖЕНИЕ ") + reason

func _activate_king_tower(player_side: bool) -> void:
	if bool(king_activated[player_side]):
		return
	king_activated[player_side] = true
	for i in range(towers.size()):
		var data: Dictionary = towers[i]
		if bool(data["is_player"]) == player_side and bool(data["is_king"]):
			data["active"] = true
			data["cooldown"] = 0.0
			towers[i] = data
			var tower_node: Node3D = data["node"]
			if is_instance_valid(tower_node):
				_spawn_hit_effect(tower_node.global_position + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.25))

func _living_tower_count(player_side: bool) -> int:
	var count := 0
	for tower_data in towers:
		if bool(tower_data["is_player"]) == player_side and not bool(tower_data.get("dead", false)):
			count += 1
	return count

func _finish_match_by_tower_health() -> void:
	var player_crowns := _crown_count(true)
	var enemy_crowns := _crown_count(false)
	if player_crowns != enemy_crowns:
		_finish_match(player_crowns > enemy_crowns, "ПО КОРОНАМ")
		return
	var player_lowest_hp := INF
	var enemy_lowest_hp := INF
	for tower_data in towers:
		if bool(tower_data.get("dead", false)):
			continue
		var tower_hp := float(tower_data["hp"])
		if bool(tower_data["is_player"]):
			player_lowest_hp = minf(player_lowest_hp, tower_hp)
		else:
			enemy_lowest_hp = minf(enemy_lowest_hp, tower_hp)
	if player_lowest_hp < enemy_lowest_hp:
		_finish_match(false, "ПО ЗДОРОВЬЮ БАШЕН")
	elif enemy_lowest_hp < player_lowest_hp:
		_finish_match(true, "ПО ЗДОРОВЬЮ БАШЕН")
	else:
		game_over = true
		message_label.text = "НИЧЬЯ!"

func _update_match_clock_label() -> void:
	if not is_instance_valid(timer_label):
		return
	var seconds_left := int(ceil(overtime_left if in_overtime else match_time_left))
	var minutes := seconds_left / 60
	var seconds := seconds_left % 60
	timer_label.text = ("ДОП. " if in_overtime else "") + "%02d:%02d" % [minutes, seconds]
