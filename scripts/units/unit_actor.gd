extends Node2D
## Lightweight placeholder actor for the P2 unit system.
## Gameplay stats remain data-driven in data/units.json.

signal selected_changed(is_selected: bool)

@export var unit_id: String = "worker"
@export var civilization_id: String = "myanmar"

var unit_definition: Dictionary = {}
var is_selected := false
var is_alive := true
var _move_path: PackedVector2Array = PackedVector2Array()
var _path_multipliers: PackedFloat32Array = PackedFloat32Array()
var _path_index := 0
var move_speed := 105.0
var _facing_direction := Vector2.UP
var _walk_time := 0.0
var _was_moving := false

const WALK_BOB_HEIGHT := 1.8
const WALK_BOB_SPEED := 10.0

const FOOT_SHADOW_COLOR := Color(0.03, 0.04, 0.025, 0.34)
const SELECTION_COLOR := Color("#f3d36b")
const UNIT_BODY_COLOR := Color("#d8c49a")
const UNIT_OUTLINE_COLOR := Color("#443827")

func _ready() -> void:
	_load_definition()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_alive:
		return
	if _path_index >= _move_path.size():
		if _was_moving:
			_was_moving = false
			_walk_time = 0.0
			queue_redraw()
		return

	var target: Vector2 = _move_path[_path_index]
	var direction := target - global_position
	if direction.length_squared() > 0.01:
		_facing_direction = direction.normalized()
		_was_moving = true
		_walk_time += delta

	var multiplier := 1.0
	if _path_index < _path_multipliers.size():
		multiplier = _path_multipliers[_path_index]
	var step := move_speed * maxf(multiplier, 0.1) * delta
	var distance := global_position.distance_to(target)
	if distance <= step or distance <= 1.0:
		global_position = target
		_path_index += 1
		if _path_index >= _move_path.size():
			_move_path.clear()
			_path_multipliers.clear()
			_path_index = 0
			_was_moving = false
			_walk_time = 0.0
	else:
		global_position = global_position.move_toward(target, step)
	queue_redraw()

func set_move_path(path: PackedVector2Array, multipliers: PackedFloat32Array) -> void:
	_move_path = path
	_path_multipliers = multipliers
	_path_index = 0

func stop_moving() -> void:
	_move_path.clear()
	_path_multipliers.clear()
	_path_index = 0
	_was_moving = false
	_walk_time = 0.0
	queue_redraw()

func is_moving() -> bool:
	return _path_index < _move_path.size()

func get_remaining_path() -> PackedVector2Array:
	var remaining := PackedVector2Array()
	for index in range(_path_index, _move_path.size()):
		remaining.append(_move_path[index])
	return remaining

func configure(new_unit_id: String, new_civilization_id: String, world_position: Vector2) -> bool:
	unit_id = new_unit_id.strip_edges().to_lower()
	civilization_id = new_civilization_id.strip_edges().to_lower()
	position = world_position
	if not _load_definition():
		return false
	queue_redraw()
	return true

func _load_definition() -> bool:
	unit_definition = DataRegistry.get_definition("units", unit_id)
	if unit_definition.is_empty():
		push_warning("UnitActor: Unknown unit id: " + unit_id)
		return false
	return true

func set_selected(value: bool) -> void:
	if is_selected == value:
		return
	is_selected = value
	selected_changed.emit(is_selected)
	queue_redraw()

func set_alive(value: bool) -> void:
	is_alive = value
	visible = value
	set_process_input(value)

func get_unit_id() -> String:
	return unit_id

func get_civilization_id() -> String:
	return civilization_id

func get_display_name() -> String:
	return str(unit_definition.get("name", unit_id.capitalize()))

func _draw() -> void:
	if not is_alive:
		return

	# Temporary low-cost unit marker; replace with civilization sprites in P2.2.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, 3), Vector2(13, 9), Vector2(0, 15), Vector2(-13, 9)
		]),
		FOOT_SHADOW_COLOR
	)

	if is_selected:
		draw_arc(Vector2(0, 8), 17.0, 0.0, TAU, 32, SELECTION_COLOR, 2.0, true)

	var bob := 0.0
	if _was_moving:
		bob = -absf(sin(_walk_time * WALK_BOB_SPEED)) * WALK_BOB_HEIGHT

	# The marker points north by default; rotate it toward the current travel
	# vector. The shadow and selection ring stay aligned with the ground.
	var facing_angle := _facing_direction.angle() + PI * 0.5
	draw_set_transform(Vector2(0.0, bob), facing_angle, Vector2.ONE)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -20), Vector2(8, -7), Vector2(6, 5),
			Vector2(0, 9), Vector2(-6, 5), Vector2(-8, -7)
		]),
		UNIT_BODY_COLOR
	)
	draw_polyline(
		PackedVector2Array([
			Vector2(0, -20), Vector2(8, -7), Vector2(6, 5),
			Vector2(0, 9), Vector2(-6, 5), Vector2(-8, -7), Vector2(0, -20)
		]),
		UNIT_OUTLINE_COLOR,
		1.5,
		true
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
