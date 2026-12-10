extends Node2D
## Mobile-first isometric map test scene.

const MAP_WIDTH := 220
const MAP_HEIGHT := 220
const CHUNK_SIZE := 16
const TILE_SIZE := Vector2(64.0, 32.0)
const TARGET_FPS := 30
const PERFORMANCE_REFRESH_INTERVAL := 0.5
const UNIT_ACTOR_SCENE := preload("res://scenes/units/unit_actor.tscn")
const UNIT_TAP_RADIUS_SCREEN := 48.0
const TAP_SCREEN_THRESHOLD := 18.0

const MIN_ZOOM := 0.45
const MAX_ZOOM := 2.2
const ZOOM_STEP := 0.12

var camera: Camera2D
var chunk_manager: Node2D
var _performance_label: Label
var _selection_count_label: Label
var _performance_refresh_timer := 0.0
var _mouse_dragging := false
var _touch_points: Dictionary = {}
var _pinch_distance := 0.0
var _units: Array[Node2D] = []
var _selected_unit: Node2D
var _selected_units: Array[Node2D] = []
var _last_tap_msec := 0
var _last_tap_position := Vector2.ZERO
var _mouse_press_msec := 0
var _mouse_double_click := false
var _selection_box_start := Vector2.ZERO
var _selection_box_active := false
var _selection_box: Panel
var _mouse_press_position := Vector2.ZERO
var _touch_start_positions: Dictionary = {}
var _touch_press_times: Dictionary = {}
var _pathfinder := AStarGrid2D.new()
var _pathfinder_ready := false
var _last_obstacle_target := Vector2i(-1, -1)
var _obstacle_target_marker: Node2D
var _stop_button: Button
var _combat_target: Node2D
var _combat_cooldown_timer := 0.0
var _combat_path_target_tile := Vector2i(-1, -1)
var _enemy_patrol_timer := 0.0
var _enemy_patrol_index := 0

func _ready() -> void:
	Engine.max_fps = TARGET_FPS
	TerrainData.initialize_map(MAP_WIDTH, MAP_HEIGHT, 20261210)
	_build_world()
	_build_pathfinder()
	if not TerrainData.tile_changed.is_connected(_on_terrain_tile_changed):
		TerrainData.tile_changed.connect(_on_terrain_tile_changed)
	_spawn_test_worker()
	_spawn_test_combat_unit()
	_spawn_test_enemy()
	_build_hud()
	_clamp_camera()

func _process(delta: float) -> void:
	_process_combat(delta)
	_process_enemy_patrol(delta)

	# Keep the destination marker visible while the selected unit is travelling.
	# Hide it as soon as the unit reaches its destination or stops.
	if is_instance_valid(_obstacle_target_marker) and _obstacle_target_marker.visible:
		if not is_instance_valid(_selected_unit) or (not bool(_selected_unit.call("is_moving")) and not is_instance_valid(_combat_target)):
			_clear_obstacle_target_marker()

	_performance_refresh_timer += delta
	if _performance_refresh_timer < PERFORMANCE_REFRESH_INTERVAL:
		return

	_performance_refresh_timer = 0.0
	if not is_instance_valid(_performance_label):
		return

	var chunk_count := 0
	var active_chunks: Variant = chunk_manager.get("active_chunks")
	if active_chunks is Dictionary:
		chunk_count = active_chunks.size()
	var stats: Dictionary = chunk_manager.call("get_streaming_stats")

	_performance_label.text = "FPS: %d / %d   •   Active: %d\nPending: %d   •   Build: %.2f ms   •   Last chunk: %.2f ms" % [
		Engine.get_frames_per_second(),
		TARGET_FPS,
		chunk_count,
		int(stats.get("pending", 0)),
		float(stats.get("frame_build_ms", 0.0)),
		float(stats.get("last_chunk_build_ms", 0.0))
	]

func _build_world() -> void:
	chunk_manager = Node2D.new()
	chunk_manager.name = "ChunkManager"
	chunk_manager.set_script(load("res://scripts/world/map_chunk_manager.gd"))
	chunk_manager.set("map_width", MAP_WIDTH)
	chunk_manager.set("map_height", MAP_HEIGHT)
	chunk_manager.set("chunk_size", CHUNK_SIZE)
	chunk_manager.set("tile_size", TILE_SIZE)
	add_child(chunk_manager)

	camera = Camera2D.new()
	camera.name = "WorldCamera"
	camera.position = Vector2.ZERO
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	chunk_manager.call("set_camera", camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.045, 0.88)
	style.border_color = Color("#d5ad55")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	panel.add_child(content)

	var info := Label.new()
	info.text = "P2.15 • RTS SELECTION\nDouble tap: same unit type  •  Hold + drag: select group"
	info.add_theme_color_override("font_color", Color("#f3dfb5"))
	info.add_theme_font_size_override("font_size", 13)
	content.add_child(info)

	_selection_count_label = Label.new()
	_selection_count_label.text = "Selected: 0"
	_selection_count_label.add_theme_color_override("font_color", Color("#8fe3a2"))
	_selection_count_label.add_theme_font_size_override("font_size", 12)
	content.add_child(_selection_count_label)

	_performance_label = Label.new()
	_performance_label.text = "FPS: -- / %d   •   Chunks: --" % TARGET_FPS
	_performance_label.add_theme_color_override("font_color", Color("#a9c78a"))
	_performance_label.add_theme_font_size_override("font_size", 12)
	content.add_child(_performance_label)

	# Large touch target for immediately stopping the selected unit.
	_stop_button = Button.new()
	_stop_button.name = "StopUnitButton"
	_stop_button.text = "STOP"
	_stop_button.tooltip_text = "Stop all selected units"
	_stop_button.custom_minimum_size = Vector2(116, 52)
	_stop_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_stop_button.offset_left = -128
	_stop_button.offset_top = -68
	_stop_button.offset_right = -12
	_stop_button.offset_bottom = -12
	_stop_button.focus_mode = Control.FOCUS_NONE
	_stop_button.visible = false
	_stop_button.add_theme_font_size_override("font_size", 18)
	var stop_style := StyleBoxFlat.new()
	stop_style.bg_color = Color("#7c3028")
	stop_style.border_color = Color("#e0b65b")
	stop_style.set_border_width_all(2)
	stop_style.set_corner_radius_all(8)
	stop_style.content_margin_left = 12
	stop_style.content_margin_right = 12
	stop_style.content_margin_top = 8
	stop_style.content_margin_bottom = 8
	_stop_button.add_theme_stylebox_override("normal", stop_style)
	_stop_button.add_theme_color_override("font_color", Color("#fff0d2"))
	_stop_button.pressed.connect(_stop_selected_unit)
	layer.add_child(_stop_button)

	_selection_box = Panel.new()
	_selection_box.name = "SelectionBox"
	_selection_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_box.visible = false
	var selection_style := StyleBoxFlat.new()
	selection_style.bg_color = Color(0.35, 0.85, 0.55, 0.12)
	selection_style.border_color = Color("#8fe3a2")
	selection_style.set_border_width_all(2)
	_selection_box.add_theme_stylebox_override("panel", selection_style)
	layer.add_child(_selection_box)

## Use _input rather than _unhandled_input so Android touch gestures are
## received consistently even when the scene contains GUI controls.
func _input(event: InputEvent) -> void:
	# The HUD button is a UI control, never a world tap or camera gesture.
	if is_instance_valid(_stop_button) and _stop_button.visible:
		var pointer_position := Vector2.ZERO
		var has_pointer_position := false
		if event is InputEventMouseButton:
			pointer_position = event.position
			has_pointer_position = true
		elif event is InputEventScreenTouch:
			pointer_position = event.position
			has_pointer_position = true
		if has_pointer_position and _stop_button.get_global_rect().has_point(pointer_position):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
				_mouse_dragging = false
			if event is InputEventScreenTouch and not event.pressed:
				_touch_points.erase(event.index)
				_touch_start_positions.erase(event.index)
			return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_mouse_press_position = event.position
				_mouse_press_msec = Time.get_ticks_msec()
				_mouse_double_click = event.double_click
				_mouse_dragging = true
			else:
				_mouse_dragging = false
				if _selection_box_active:
					_finish_selection_box(event.position)
				elif event.position.distance_to(_mouse_press_position) <= TAP_SCREEN_THRESHOLD:
					_select_unit_at_screen_position(event.position, _mouse_double_click)
				_mouse_double_click = false
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change_zoom(ZOOM_STEP)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change_zoom(-ZOOM_STEP)
	elif event is InputEventMouseMotion and _mouse_dragging:
		var moved_enough: bool = event.position.distance_to(_mouse_press_position) > TAP_SCREEN_THRESHOLD
		var held_long_enough: bool = Time.get_ticks_msec() - _mouse_press_msec >= 350
		if _selection_box_active or (moved_enough and held_long_enough):
			if not _selection_box_active:
				_begin_selection_box(_mouse_press_position)
			_update_selection_box(event.position)
		elif moved_enough:
			camera.position -= event.relative / camera.zoom
			_clamp_camera()
	elif event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)
	elif event is InputEventMagnifyGesture:
		_set_zoom(camera.zoom.x * event.factor)

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touch_points[event.index] = event.position
		_touch_start_positions[event.index] = event.position
		_touch_press_times[event.index] = Time.get_ticks_msec()
		if _touch_points.size() >= 2:
			_pinch_distance = _get_pinch_distance()
	else:
		var start_position: Vector2 = _touch_start_positions.get(event.index, event.position)
		_touch_points.erase(event.index)
		_touch_start_positions.erase(event.index)
		_touch_press_times.erase(event.index)
		if _touch_points.is_empty():
			if _selection_box_active:
				_finish_selection_box(event.position)
			elif event.position.distance_to(start_position) <= TAP_SCREEN_THRESHOLD:
				var now := Time.get_ticks_msec()
				var is_double_tap := now - _last_tap_msec <= 360 and event.position.distance_to(_last_tap_position) <= 42.0
				_select_unit_at_screen_position(event.position, is_double_tap)
				_last_tap_msec = now
				_last_tap_position = event.position
		if _touch_points.size() >= 2:
			_pinch_distance = _get_pinch_distance()
		else:
			_pinch_distance = 0.0

func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if not _touch_points.has(event.index):
		return

	_touch_points[event.index] = event.position

	if _touch_points.size() >= 2:
		var next_distance := _get_pinch_distance()
		if _pinch_distance > 0.0 and next_distance > 0.0:
			_set_zoom(camera.zoom.x * (next_distance / _pinch_distance))
		_pinch_distance = next_distance
	else:
		var start_position: Vector2 = _touch_start_positions.get(event.index, event.position)
		var press_msec := int(_touch_press_times.get(event.index, Time.get_ticks_msec()))
		var moved_enough: bool = event.position.distance_to(start_position) > TAP_SCREEN_THRESHOLD
		var held_long_enough: bool = Time.get_ticks_msec() - press_msec >= 350
		if _selection_box_active or (moved_enough and held_long_enough):
			if not _selection_box_active:
				_begin_selection_box(start_position)
			_update_selection_box(event.position)
		elif moved_enough:
			camera.position -= event.relative / camera.zoom
			_clamp_camera()

func _get_pinch_distance() -> float:
	if _touch_points.size() < 2:
		return 0.0
	var points: Array = _touch_points.values()
	return points[0].distance_to(points[1])

func _change_zoom(amount: float) -> void:
	_set_zoom(camera.zoom.x + amount)

func _set_zoom(value: float) -> void:
	var next_zoom := clampf(value, MIN_ZOOM, MAX_ZOOM)
	camera.zoom = Vector2(next_zoom, next_zoom)
	_clamp_camera()

## Clamp only when the viewport can physically fit inside the diamond map.
## On tall/narrow screens, skip the clamp instead of locking the camera at 0,0.
func _clamp_camera() -> void:
	if not is_instance_valid(camera):
		return

	# Exact world-space half extents of the isometric tile diamond:
	# X depends on the larger tile-axis span; Y depends on the sum of both axes.
	# Do not use (width + height) for X: that doubles the real horizontal bounds.
	var half_width := float(maxi(MAP_WIDTH - 1, MAP_HEIGHT - 1)) * TILE_SIZE.x * 0.5
	var half_height := float(MAP_WIDTH + MAP_HEIGHT - 2) * TILE_SIZE.y * 0.5
	var view_half := get_viewport_rect().size / camera.zoom * 0.5
	var view_metric := 0.0
	for corner in [
		Vector2(-view_half.x, -view_half.y),
		Vector2(view_half.x, -view_half.y),
		Vector2(view_half.x, view_half.y),
		Vector2(-view_half.x, view_half.y)
	]:
		view_metric = maxf(
			view_metric,
			absf(corner.x) / half_width + absf(corner.y) / half_height
		)

	var allowed_radius := 1.0 - view_metric
	if allowed_radius <= 0.0:
		return

	var camera_metric := absf(camera.position.x) / half_width + absf(camera.position.y) / half_height
	if camera_metric > allowed_radius and camera_metric > 0.0:
		camera.position *= allowed_radius / camera_metric

 
func _spawn_test_worker() -> void:
	_spawn_test_worker_at(Vector2i(MAP_WIDTH / 2 - 3, MAP_HEIGHT / 2), "TestWorker")
	_spawn_test_worker_at(Vector2i(MAP_WIDTH / 2 - 5, MAP_HEIGHT / 2 + 2), "TestWorker2")

func _spawn_test_worker_at(tile: Vector2i, actor_name: String) -> void:
	var worker: Node2D = UNIT_ACTOR_SCENE.instantiate()
	if not worker.call("configure", "worker", "myanmar", chunk_manager.call("tile_to_world", tile)):
		worker.queue_free()
		return
	worker.name = actor_name
	add_child(worker)
	_units.append(worker)

func _spawn_test_enemy() -> void:
	# Temporary opposing unit for validating the first combat loop.
	var tile := Vector2i(MAP_WIDTH / 2 + 4, MAP_HEIGHT / 2)
	var enemy: Node2D = UNIT_ACTOR_SCENE.instantiate()
	if not enemy.call("configure", "swordsman", "rome", chunk_manager.call("tile_to_world", tile)):
		enemy.queue_free()
		return
	enemy.name = "TestEnemySwordsman"
	add_child(enemy)
	_units.append(enemy)

func _process_enemy_patrol(delta: float) -> void:
	# Temporary autonomous movement for the Roman test swordsman.
	var enemy: Node2D
	for unit in _units:
		if is_instance_valid(unit) and str(unit.call("get_civilization_id")) == "rome" and bool(unit.get("is_alive")):
			enemy = unit
			break
	if not is_instance_valid(enemy) or bool(enemy.call("is_moving")):
		return
	_enemy_patrol_timer += delta
	if _enemy_patrol_timer < 1.0:
		return
	_enemy_patrol_timer = 0.0
	var patrol_tiles: Array[Vector2i] = [
		Vector2i(MAP_WIDTH / 2 + 7, MAP_HEIGHT / 2 + 2),
		Vector2i(MAP_WIDTH / 2 + 4, MAP_HEIGHT / 2 - 2)
	]
	var destination: Vector2i = patrol_tiles[_enemy_patrol_index % patrol_tiles.size()]
	_enemy_patrol_index += 1
	var start_tile: Vector2i = chunk_manager.call("world_to_tile", enemy.global_position)
	if start_tile.x < 0 or not _pathfinder_ready:
		return
	var path: Array[Vector2i] = _get_path_allowing_blocked_start(start_tile, destination)
	if path.size() < 2:
		return
	var world_path := PackedVector2Array()
	var multipliers := PackedFloat32Array()
	for index in range(1, path.size()):
		var tile := path[index]
		world_path.append(chunk_manager.call("tile_to_world", tile))
		multipliers.append(TerrainData.get_movement_multiplier(tile.x, tile.y))
	enemy.call("set_move_path", world_path, multipliers)

func _spawn_test_combat_unit() -> void:
	# Worker remains available for movement tests; this allied Swordsman is the combat test actor.
	var tile := Vector2i(MAP_WIDTH / 2, MAP_HEIGHT / 2)
	var swordsman: Node2D = UNIT_ACTOR_SCENE.instantiate()
	if not swordsman.call("configure", "swordsman", "myanmar", chunk_manager.call("tile_to_world", tile)):
		swordsman.queue_free()
		return
	swordsman.name = "TestMyanmarSwordsman"
	add_child(swordsman)
	_units.append(swordsman)

func _select_unit_at_screen_position(screen_position: Vector2, is_double_tap := false) -> void:
	# Convert viewport touch coordinates to world coordinates.
	var canvas_transform := get_viewport().get_canvas_transform()
	var world_position := canvas_transform.affine_inverse() * screen_position
	var zoom_scale := maxf(camera.zoom.x, 0.01)
	var hit_radius_world := UNIT_TAP_RADIUS_SCREEN / zoom_scale
	var nearest_unit: Node2D
	var nearest_distance := hit_radius_world
	for unit in _units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		var distance := unit.global_position.distance_to(world_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_unit = unit

	# Give a directly tapped unit priority over overlapping tree/rock hit areas.
	# The tight screen-space check prevents a large unit radius from stealing
	# intentional taps on nearby environment objects.
	var unit_was_tapped := false
	if is_instance_valid(nearest_unit):
		var unit_screen_position: Vector2 = canvas_transform * nearest_unit.global_position
		unit_was_tapped = unit_screen_position.distance_to(screen_position) <= 34.0

	if unit_was_tapped and is_instance_valid(nearest_unit):
		var same_team_as_selection := (
			is_instance_valid(_selected_unit)
			and str(_selected_unit.call("get_civilization_id")) == str(nearest_unit.call("get_civilization_id"))
		)
		if is_instance_valid(_selected_unit) and nearest_unit != _selected_unit and not same_team_as_selection:
			if bool(_selected_unit.call("can_attack")):
				_set_combat_target(nearest_unit)
				return
			# Non-combat units can still switch selection to the tapped team.
			_set_selected_units([nearest_unit])
		elif is_double_tap:
			_select_all_matching_units(nearest_unit)
		else:
			_set_selected_units([nearest_unit])
		_combat_target = null
		_combat_cooldown_timer = 0.0
		_combat_path_target_tile = Vector2i(-1, -1)
		_update_stop_button_visibility()
		return

	# If no unit was tapped directly, check the rendered environment sprites.
	var object_hit: Dictionary = chunk_manager.call("get_environment_object_at_world", world_position)
	if not object_hit.is_empty():
		var object_tile: Vector2i = object_hit["tile"]
		if is_instance_valid(_selected_unit):
			if _selected_units.size() > 1:
				_issue_group_object_order(object_tile)
			else:
				_issue_move_order_to_object(object_tile)
		else:
			_last_obstacle_target = object_tile
			_update_obstacle_target_marker(object_tile)
		return

	if is_instance_valid(_selected_unit):
		if _selected_units.size() > 1:
			_issue_group_move_order(world_position)
		else:
			_issue_move_order(world_position)
	else:
		var tapped_tile: Vector2i = chunk_manager.call("world_to_tile", world_position)
		if tapped_tile.x >= 0 and _pathfinder_ready and _pathfinder.is_point_solid(tapped_tile):
			_last_obstacle_target = tapped_tile
			_update_obstacle_target_marker(tapped_tile)
		else:
			_clear_unit_selection()
			_clear_obstacle_target_marker()

func _set_combat_target(target: Node2D) -> void:
	if not is_instance_valid(_selected_unit) or not is_instance_valid(target):
		return
	if not bool(_selected_unit.call("can_attack")) or not bool(target.get("is_alive")):
		return

	# A new attack order overrides any rally/move path immediately.
	_selected_unit.call("stop_moving")
	_combat_target = target
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)
	var target_tile: Vector2i = chunk_manager.call("world_to_tile", target.global_position)
	_update_obstacle_target_marker(target_tile, true)

	var attack_range := float(_selected_unit.call("get_attack_range_tiles"))
	var attacker_tile: Vector2i = chunk_manager.call("world_to_tile", _selected_unit.global_position)
	var tile_distance := maxi(absi(attacker_tile.x - target_tile.x), absi(attacker_tile.y - target_tile.y))
	if float(tile_distance) > attack_range:
		_issue_combat_chase(target_tile, attack_range)

func _process_combat(delta: float) -> void:
	if not is_instance_valid(_combat_target):
		_combat_target = null
		_combat_path_target_tile = Vector2i(-1, -1)
		return
	if not is_instance_valid(_selected_unit) or not bool(_selected_unit.get("is_alive")):
		_combat_target = null
		_combat_path_target_tile = Vector2i(-1, -1)
		return
	if not bool(_combat_target.get("is_alive")) or not bool(_selected_unit.call("can_attack")):
		if bool(_selected_unit.call("is_moving")):
			_selected_unit.call("stop_moving")
		_combat_target = null
		_combat_path_target_tile = Vector2i(-1, -1)
		_clear_obstacle_target_marker()
		return

	var attacker_tile: Vector2i = chunk_manager.call("world_to_tile", _selected_unit.global_position)
	var target_tile: Vector2i = chunk_manager.call("world_to_tile", _combat_target.global_position)
	var tile_distance := maxi(absi(attacker_tile.x - target_tile.x), absi(attacker_tile.y - target_tile.y))
	var attack_range := float(_selected_unit.call("get_attack_range_tiles"))
	_update_obstacle_target_marker(target_tile, true)

	if float(tile_distance) > attack_range:
		_combat_cooldown_timer = 0.0
		# Repath when the enemy enters a different tile, even if the attacker
		# is still following an older pursuit route.
		if target_tile != _combat_path_target_tile:
			_selected_unit.call("stop_moving")
			_issue_combat_chase(target_tile, attack_range)
		elif not bool(_selected_unit.call("is_moving")):
			_issue_combat_chase(target_tile, attack_range)
		return

	# Reaching attack range cancels any leftover approach route so the unit
	# stops to fight instead of walking through or past the target.
	if bool(_selected_unit.call("is_moving")):
		_selected_unit.call("stop_moving")
	_combat_path_target_tile = target_tile
	_combat_cooldown_timer -= delta
	if _combat_cooldown_timer > 0.0:
		return
	var raw_damage := float(_selected_unit.call("get_attack_damage"))
	var target_armor := float(_combat_target.call("get_armor"))
	var applied_damage := maxf(raw_damage - target_armor, 1.0)
	_combat_target.call("apply_damage", applied_damage)
	_combat_cooldown_timer = float(_selected_unit.call("get_attack_cooldown"))

func _issue_combat_chase(target_tile: Vector2i, attack_range: float) -> void:
	if not is_instance_valid(_selected_unit) or not _pathfinder_ready:
		return
	_combat_path_target_tile = target_tile
	var start_tile: Vector2i = chunk_manager.call("world_to_tile", _selected_unit.global_position)
	if start_tile.x < 0:
		return
	var radius := ceili(attack_range)
	var best_path: Array[Vector2i] = []
	var best_score := INF
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var candidate := target_tile + Vector2i(x, y)
			var distance := maxi(absi(x), absi(y))
			if float(distance) > attack_range or not chunk_manager.call("is_tile_inside_map", candidate):
				continue
			if _pathfinder.is_point_solid(candidate):
				continue
			var candidate_path := _get_path_allowing_blocked_start(start_tile, candidate)
			if candidate_path.size() < 2:
				continue
			var score := float(candidate_path.size())
			if score < best_score:
				best_score = score
				best_path = candidate_path
	if best_path.is_empty():
		return
	var world_path := PackedVector2Array()
	var multipliers := PackedFloat32Array()
	for index in range(1, best_path.size()):
		var tile := best_path[index]
		world_path.append(chunk_manager.call("tile_to_world", tile))
		multipliers.append(TerrainData.get_movement_multiplier(tile.x, tile.y))
	_selected_unit.call("set_move_path", world_path, multipliers)

func _clear_unit_selection() -> void:
	_combat_target = null
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)
	_set_selected_units([])
	_update_stop_button_visibility()

func _set_selected_units(units: Array) -> void:
	for old_unit in _selected_units:
		if is_instance_valid(old_unit):
			old_unit.call("set_selected", false)
	_selected_units.clear()
	var chosen_civ := ""
	var first_unit: Node2D
	var first_combat_unit: Node2D
	for unit in units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		var unit_civ := str(unit.call("get_civilization_id"))
		if chosen_civ.is_empty():
			chosen_civ = unit_civ
		if unit_civ != chosen_civ or _selected_units.has(unit):
			continue
		_selected_units.append(unit)
		unit.call("set_selected", true)
		if not is_instance_valid(first_unit):
			first_unit = unit
		if not is_instance_valid(first_combat_unit) and bool(unit.call("can_attack")):
			first_combat_unit = unit
	# Use a combat-capable actor as the lead when the group contains one.
	# This lets a mixed Worker + Swordsman box selection issue attack orders.
	_selected_unit = first_combat_unit if is_instance_valid(first_combat_unit) else first_unit
	_update_stop_button_visibility()

func _select_all_matching_units(reference_unit: Node2D) -> void:
	var selected: Array = []
	var viewport_rect := get_viewport_rect()
	for unit in _units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		if str(unit.call("get_civilization_id")) != str(reference_unit.call("get_civilization_id")):
			continue
		if str(unit.call("get_unit_id")) != str(reference_unit.call("get_unit_id")):
			continue
		var unit_screen := get_viewport().get_canvas_transform() * unit.global_position
		if viewport_rect.has_point(unit_screen):
			selected.append(unit)
	_set_selected_units(selected)

func _begin_selection_box(screen_position: Vector2) -> void:
	_selection_box_active = true
	_selection_box_start = screen_position
	_selection_box.position = screen_position
	_selection_box.size = Vector2.ZERO
	_selection_box.show()

func _update_selection_box(screen_position: Vector2) -> void:
	if not is_instance_valid(_selection_box):
		return
	var left := minf(_selection_box_start.x, screen_position.x)
	var top := minf(_selection_box_start.y, screen_position.y)
	var right := maxf(_selection_box_start.x, screen_position.x)
	var bottom := maxf(_selection_box_start.y, screen_position.y)
	_selection_box.position = Vector2(left, top)
	_selection_box.size = Vector2(right - left, bottom - top)

func _finish_selection_box(screen_position: Vector2) -> void:
	_update_selection_box(screen_position)
	var screen_rect := Rect2(_selection_box.position, _selection_box.size)
	var canvas_inverse := get_viewport().get_canvas_transform().affine_inverse()
	var world_a := canvas_inverse * screen_rect.position
	var world_b := canvas_inverse * (screen_rect.position + screen_rect.size)
	var world_rect := Rect2(world_a, world_b - world_a).abs()
	var selected: Array = []
	var chosen_civ := ""
	# Select the team actually enclosed by this drag. Do not inherit the
	# previous selection's civilization, otherwise switching teams is blocked.
	for unit in _units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		if not world_rect.has_point(unit.global_position):
			continue
		var unit_civ := str(unit.call("get_civilization_id"))
		if chosen_civ.is_empty():
			chosen_civ = unit_civ
		if unit_civ == chosen_civ:
			selected.append(unit)
	if not selected.is_empty():
		_combat_target = null
		_combat_cooldown_timer = 0.0
		_combat_path_target_tile = Vector2i(-1, -1)
		_set_selected_units(selected)
	_selection_box_active = false
	_selection_box.hide()

func _issue_group_move_order(target_world: Vector2) -> void:
	if _selected_units.size() < 2:
		_issue_move_order(target_world)
		return
	var primary := _selected_unit
	var target_tile: Vector2i = chunk_manager.call("world_to_tile", target_world)
	if target_tile.x < 0 or not _pathfinder_ready:
		return

	_combat_target = null
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)
	var reserved_tiles: Array[Vector2i] = []
	# Do not assign a destination already occupied by a unit outside this group.
	for other_unit in _units:
		if not is_instance_valid(other_unit) or not bool(other_unit.get("is_alive")):
			continue
		if _selected_units.has(other_unit):
			continue
		var occupied: Vector2i = chunk_manager.call("world_to_tile", other_unit.global_position)
		if occupied.x >= 0:
			reserved_tiles.append(occupied)

	for unit in _selected_units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		_selected_unit = unit
		var start_tile: Vector2i = chunk_manager.call("world_to_tile", unit.global_position)
		var slot_tile := _find_group_formation_slot(start_tile, target_tile, reserved_tiles)
		if slot_tile.x < 0:
			continue
		reserved_tiles.append(slot_tile)
		_issue_move_order(chunk_manager.call("tile_to_world", slot_tile))
	_selected_unit = primary

func _find_group_formation_slot(
	start_tile: Vector2i,
	target_tile: Vector2i,
	reserved_tiles: Array[Vector2i]
) -> Vector2i:
	var best_tile := Vector2i(-1, -1)
	var best_score := INF
	# Search outward in a compact square. This finds a nearby open tile even
	# when the preferred formation slot is blocked by a rock, tree, or unit.
	for radius in range(0, 4):
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius:
					continue
				var candidate := target_tile + Vector2i(x, y)
				if not chunk_manager.call("is_tile_inside_map", candidate):
					continue
				if _pathfinder.is_point_solid(candidate) or reserved_tiles.has(candidate):
					continue
				var path := _get_path_allowing_blocked_start(start_tile, candidate)
				if path.size() < 2:
					continue
				var route_cost := float(path.size() - 1) * 100.0
				var formation_cost := float(maxi(absi(x), absi(y))) * 10.0
				var center_cost := float(abs(x) + abs(y))
				var score := route_cost + formation_cost + center_cost
				if score < best_score:
					best_score = score
					best_tile = candidate
	return best_tile

func _update_stop_button_visibility() -> void:
	if is_instance_valid(_stop_button):
		_stop_button.visible = is_instance_valid(_selected_unit)
	if is_instance_valid(_selection_count_label):
		var living_selected := 0
		for unit in _selected_units:
			if is_instance_valid(unit) and bool(unit.get("is_alive")):
				living_selected += 1
		_selection_count_label.text = "Selected: %d" % living_selected

func _stop_selected_unit() -> void:
	if not is_instance_valid(_selected_unit):
		_update_stop_button_visibility()
		return
	for unit in _selected_units:
		if is_instance_valid(unit):
			unit.call("stop_moving")
	_combat_target = null
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)
	_last_obstacle_target = Vector2i(-1, -1)
	_clear_obstacle_target_marker()

func _build_pathfinder() -> void:
	_pathfinder.region = Rect2i(0, 0, MAP_WIDTH, MAP_HEIGHT)
	_pathfinder.cell_size = Vector2.ONE
	_pathfinder.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_pathfinder.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_pathfinder.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_pathfinder.update()
	for y in range(MAP_HEIGHT):
		for x in range(MAP_WIDTH):
			_pathfinder.set_point_solid(Vector2i(x, y), not TerrainData.is_tile_walkable(x, y))
	_pathfinder_ready = true

func _issue_move_order(target_world: Vector2) -> void:
	_combat_target = null
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)
	if not _pathfinder_ready or not is_instance_valid(_selected_unit):
		return
	var start_tile: Vector2i = chunk_manager.call("world_to_tile", _selected_unit.global_position)
	var target_tile: Vector2i = chunk_manager.call("world_to_tile", target_world)
	if start_tile.x < 0 or target_tile.x < 0:
		return

	# A tap on a blocked tile is treated as an object interaction target.
	# The unit is routed to the closest reachable walkable tile beside it.
	var destination_tile := target_tile
	var tile_path: Array[Vector2i] = []
	if _pathfinder.is_point_solid(target_tile):
		destination_tile = _find_adjacent_walkable_destination(start_tile, target_tile)
		if destination_tile.x < 0:
			# No neighbor is reachable (e.g. deep inside a rocky mountain):
			# walk as close to the target as the pathfinder allows.
			tile_path = _get_path_allowing_blocked_start(start_tile, target_tile, true)
		else:
			tile_path = _get_path_allowing_blocked_start(start_tile, destination_tile)
		_last_obstacle_target = target_tile
		_update_obstacle_target_marker(target_tile)
	else:
		tile_path = _get_path_allowing_blocked_start(start_tile, destination_tile)
		_last_obstacle_target = destination_tile

	if tile_path.size() < 2:
		_clear_obstacle_target_marker()
		return

	var world_path := PackedVector2Array()
	var multipliers := PackedFloat32Array()
	for index in range(1, tile_path.size()):
		var tile := Vector2i(roundi(tile_path[index].x), roundi(tile_path[index].y))
		world_path.append(chunk_manager.call("tile_to_world", tile))
		multipliers.append(TerrainData.get_movement_multiplier(tile.x, tile.y))
	_selected_unit.call("set_move_path", world_path, multipliers)
	_update_obstacle_target_marker(destination_tile, _pathfinder.is_point_solid(target_tile))

## Treat a tapped tree/rock sprite as occupied even when its terrain tile
## (for example forest) is normally walkable. Assign each selected unit a
## different reachable adjacent tile so a group does not stack at one point.
func _issue_group_object_order(object_tile: Vector2i) -> void:
	var recipients: Array[Node2D] = []
	for unit in _selected_units:
		if is_instance_valid(unit) and bool(unit.get("is_alive")):
			recipients.append(unit)
	if recipients.is_empty() and is_instance_valid(_selected_unit):
		recipients.append(_selected_unit)
	if recipients.is_empty() or not _pathfinder_ready:
		return

	_combat_target = null
	_combat_cooldown_timer = 0.0
	_combat_path_target_tile = Vector2i(-1, -1)

	# Selected units will leave their current tiles; only outsiders reserve cells.
	var reserved_tiles: Array[Vector2i] = []
	for other_unit in _units:
		if not is_instance_valid(other_unit) or not bool(other_unit.get("is_alive")):
			continue
		if recipients.has(other_unit):
			continue
		var occupied: Vector2i = chunk_manager.call("world_to_tile", other_unit.global_position)
		if occupied.x >= 0:
			reserved_tiles.append(occupied)

	var object_was_solid := _pathfinder.is_point_solid(object_tile)
	if not object_was_solid:
		_pathfinder.set_point_solid(object_tile, true)

	for unit in recipients:
		var start_tile: Vector2i = chunk_manager.call("world_to_tile", unit.global_position)
		if start_tile.x < 0:
			continue
		var slot_tile := _find_object_approach_slot(start_tile, object_tile, reserved_tiles)
		if slot_tile.x < 0:
			continue
		var path: Array[Vector2i] = _get_path_allowing_blocked_start(start_tile, slot_tile)
		if path.size() < 2:
			continue
		var world_path := PackedVector2Array()
		var multipliers := PackedFloat32Array()
		for index in range(1, path.size()):
			var tile := path[index]
			world_path.append(chunk_manager.call("tile_to_world", tile))
			multipliers.append(TerrainData.get_movement_multiplier(tile.x, tile.y))
		unit.call("set_move_path", world_path, multipliers)
		reserved_tiles.append(slot_tile)

	if not object_was_solid:
		_pathfinder.set_point_solid(object_tile, false)
	_last_obstacle_target = object_tile
	_update_obstacle_target_marker(object_tile, true)

func _issue_move_order_to_object(object_tile: Vector2i) -> void:
	_issue_group_object_order(object_tile)

func _find_object_approach_slot(
	start_tile: Vector2i,
	object_tile: Vector2i,
	reserved_tiles: Array[Vector2i]
) -> Vector2i:
	var best_tile := Vector2i(-1, -1)
	var best_score := INF
	var object_world: Vector2 = chunk_manager.call("tile_to_world", object_tile)
	for radius in range(1, 4):
		best_tile = Vector2i(-1, -1)
		best_score = INF
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius:
					continue
				var candidate := object_tile + Vector2i(x, y)
				if not chunk_manager.call("is_tile_inside_map", candidate):
					continue
				if _pathfinder.is_point_solid(candidate) or reserved_tiles.has(candidate):
					continue
				var path := _get_path_allowing_blocked_start(start_tile, candidate)
				if path.size() < 2:
					continue
				var candidate_world: Vector2 = chunk_manager.call("tile_to_world", candidate)
				var score := float(path.size() - 1) * 1000.0 + candidate_world.distance_to(object_world)
				if score < best_score:
					best_score = score
					best_tile = candidate
		# Stop at the first reachable ring. Wider searches are only needed
		# when rocks, units, or terrain block every closer approach tile.
		if best_tile.x >= 0:
			return best_tile
	return best_tile

func _issue_single_unit_object_order(object_tile: Vector2i) -> void:
	if not _pathfinder_ready or not is_instance_valid(_selected_unit):
		return
	var start_tile: Vector2i = chunk_manager.call("world_to_tile", _selected_unit.global_position)
	if start_tile.x < 0 or not chunk_manager.call("is_tile_inside_map", object_tile):
		return

	var object_was_solid := _pathfinder.is_point_solid(object_tile)
	if not object_was_solid:
		_pathfinder.set_point_solid(object_tile, true)
	var tile_path: Array[Vector2i] = []
	var destination := _find_adjacent_walkable_destination(start_tile, object_tile)
	if destination.x >= 0:
		tile_path = _get_path_allowing_blocked_start(start_tile, destination)
	else:
		tile_path = _get_path_allowing_blocked_start(start_tile, object_tile, true)
	if not object_was_solid:
		_pathfinder.set_point_solid(object_tile, false)

	_last_obstacle_target = object_tile
	_update_obstacle_target_marker(object_tile, true)
	if tile_path.size() < 2:
		return

	var world_path := PackedVector2Array()
	var multipliers := PackedFloat32Array()
	for index in range(1, tile_path.size()):
		var tile := Vector2i(roundi(tile_path[index].x), roundi(tile_path[index].y))
		world_path.append(chunk_manager.call("tile_to_world", tile))
		multipliers.append(TerrainData.get_movement_multiplier(tile.x, tile.y))
	_selected_unit.call("set_move_path", world_path, multipliers)

func _find_adjacent_walkable_destination(start_tile: Vector2i, blocked_tile: Vector2i) -> Vector2i:
	var candidates: Array[Vector2i] = [
		blocked_tile + Vector2i(-1, 0),
		blocked_tile + Vector2i(1, 0),
		blocked_tile + Vector2i(0, -1),
		blocked_tile + Vector2i(0, 1),
		blocked_tile + Vector2i(-1, -1),
		blocked_tile + Vector2i(1, -1),
		blocked_tile + Vector2i(-1, 1),
		blocked_tile + Vector2i(1, 1)
	]
	var best_tile := Vector2i(-1, -1)
	var best_score := INF
	var object_world: Vector2 = chunk_manager.call("tile_to_world", blocked_tile)
	for candidate in candidates:
		if not chunk_manager.call("is_tile_inside_map", candidate):
			continue
		if _pathfinder.is_point_solid(candidate):
			continue
		var candidate_path := _get_path_allowing_blocked_start(start_tile, candidate)
		if candidate_path.size() < 2:
			continue
		# Prefer a short route, then the physically closest adjacent tile.
		# This avoids stopping on a farther diagonal corner when an orthogonal
		# tile beside the tapped object is reachable.
		var candidate_world: Vector2 = chunk_manager.call("tile_to_world", candidate)
		var route_cost := float(candidate_path.size() - 1) * 1000.0
		var proximity_cost := candidate_world.distance_to(object_world)
		var score := route_cost + proximity_cost
		if score < best_score:
			best_score = score
			best_tile = candidate
	return best_tile

func _get_path_allowing_blocked_start(start_tile: Vector2i, destination_tile: Vector2i, allow_partial := false) -> Array[Vector2i]:
	var start_was_solid := _pathfinder.is_point_solid(start_tile)
	if start_was_solid:
		_pathfinder.set_point_solid(start_tile, false)
	var result := _pathfinder.get_id_path(start_tile, destination_tile, allow_partial)
	if start_was_solid:
		_pathfinder.set_point_solid(start_tile, true)
	return result

func _update_obstacle_target_marker(tile: Vector2i, is_obstacle := true) -> void:
	if not is_instance_valid(_obstacle_target_marker):
		_obstacle_target_marker = Node2D.new()
		_obstacle_target_marker.name = "ObstacleTargetMarker"
		_obstacle_target_marker.set_script(load("res://scripts/world/tile_target_marker.gd"))
		add_child(_obstacle_target_marker)
	_obstacle_target_marker.position = chunk_manager.call("tile_to_world", tile)
	_obstacle_target_marker.call("set_obstacle_target", is_obstacle)
	_obstacle_target_marker.show()

func _clear_obstacle_target_marker() -> void:
	if is_instance_valid(_obstacle_target_marker):
		_obstacle_target_marker.hide()

func _on_terrain_tile_changed(tile_x: int, tile_y: int, _terrain_id: String) -> void:
	if not _pathfinder_ready:
		return
	var changed_tile := Vector2i(tile_x, tile_y)
	_pathfinder.set_point_solid(changed_tile, not TerrainData.is_tile_walkable(tile_x, tile_y))

	# Stop any unit whose current tile or remaining route has just become blocked.
	for unit in _units:
		if not is_instance_valid(unit) or not bool(unit.get("is_alive")):
			continue
		var current_tile: Vector2i = chunk_manager.call("world_to_tile", unit.global_position)
		if current_tile == changed_tile and _pathfinder.is_point_solid(changed_tile):
			unit.call("stop_moving")
			continue
		if not bool(unit.call("is_moving")):
			continue
		var remaining_path: PackedVector2Array = unit.call("get_remaining_path")
		for waypoint in remaining_path:
			var waypoint_tile: Vector2i = chunk_manager.call("world_to_tile", waypoint)
			if waypoint_tile == changed_tile and _pathfinder.is_point_solid(changed_tile):
				unit.call("stop_moving")
				break
