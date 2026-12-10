extends Node2D
## Reusable unit actor. Gameplay definitions and base stats are data-driven.

signal selected_changed(is_selected: bool)
signal health_changed(current_health: float, maximum_health: float)
signal died

@export var unit_id: String = "worker"
@export var civilization_id: String = "myanmar"

var unit_definition: Dictionary = {}
var is_selected := false
var is_alive := true
var max_health := 100.0
var current_health := 100.0

var attack_damage := 0.0
var attack_range_tiles := 0.0
var attack_cooldown := 0.0
var attack_type := "none"
var armor := 0.0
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
const HEALTH_BACKGROUND := Color("#352b25")
const HEALTH_GOOD := Color("#70c46b")
const HEALTH_LOW := Color("#e0a34d")
const HEALTH_CRITICAL := Color("#d85a4f")

func _ready() -> void:
	_load_definition()
	_apply_definition_health()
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
	if not is_alive:
		return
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
	return is_alive and _path_index < _move_path.size()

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
	_apply_definition_health()
	is_alive = true
	visible = true
	set_process(true)
	queue_redraw()
	return true

func _load_definition() -> bool:
	unit_definition = DataRegistry.get_definition("units", unit_id)
	if unit_definition.is_empty():
		push_warning("UnitActor: Unknown unit id: " + unit_id)
		return false
	return true

func _apply_definition_health() -> void:
	max_health = maxf(float(unit_definition.get("max_health", 100.0)), 1.0)
	current_health = max_health
	attack_damage = maxf(float(unit_definition.get("attack_damage", 0.0)), 0.0)
	attack_range_tiles = maxf(float(unit_definition.get("attack_range_tiles", 0.0)), 0.0)
	attack_cooldown = maxf(float(unit_definition.get("attack_cooldown", 0.0)), 0.0)
	attack_type = str(unit_definition.get("attack_type", "none"))
	armor = maxf(float(unit_definition.get("armor", 0.0)), 0.0)
	health_changed.emit(current_health, max_health)

## Workers and transport-only units have no attack profile.
func can_attack() -> bool:
	return is_alive and attack_damage > 0.0 and attack_range_tiles > 0.0 and attack_cooldown > 0.0 and attack_type != "none"

func get_attack_damage() -> float:
	return attack_damage

## Range is measured in map tiles, not pixels or world units.
func get_attack_range_tiles() -> float:
	return attack_range_tiles

func get_attack_cooldown() -> float:
	return attack_cooldown

func get_attack_type() -> String:
	return attack_type

func get_armor() -> float:
	return armor

func get_combat_profile() -> Dictionary:
	return {
		"can_attack": can_attack(),
		"damage": attack_damage,
		"range_tiles": attack_range_tiles,
		"cooldown": attack_cooldown,
		"attack_type": attack_type,
		"armor": armor
	}

func set_selected(value: bool) -> void:
	if is_selected == value:
		return
	is_selected = value
	selected_changed.emit(is_selected)
	queue_redraw()

## Applies positive damage. Returns the amount of health actually removed.
func apply_damage(amount: float) -> float:
	if not is_alive or amount <= 0.0:
		return 0.0
	var previous_health := current_health
	set_health(current_health - amount)
	return previous_health - current_health

## Restores health without exceeding max_health. Returns the amount restored.
func heal(amount: float) -> float:
	if not is_alive or amount <= 0.0:
		return 0.0
	var previous_health := current_health
	set_health(current_health + amount)
	return current_health - previous_health

func set_health(value: float) -> void:
	if not is_alive:
		return
	var next_health := clampf(value, 0.0, max_health)
	if is_equal_approx(next_health, current_health):
		return
	current_health = next_health
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_alive = false
		stop_moving()
		visible = false
		set_process(false)
		died.emit()
	queue_redraw()

## Compatibility helper for systems that need to toggle actor life state.
func set_alive(value: bool) -> void:
	if value:
		if not is_alive:
			is_alive = true
			current_health = max_health
			visible = true
			set_process(true)
			health_changed.emit(current_health, max_health)
			queue_redraw()
		return
	if is_alive:
		set_health(0.0)

func get_health() -> float:
	return current_health

func get_max_health() -> float:
	return max_health

func get_health_ratio() -> float:
	return current_health / max_health if max_health > 0.0 else 0.0

func get_unit_id() -> String:
	return unit_id

func get_civilization_id() -> String:
	return civilization_id

func get_display_name() -> String:
	return str(unit_definition.get("name", unit_id.capitalize()))

func _draw() -> void:
	if not is_alive:
		return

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

	var facing_angle := _facing_direction.angle() + PI * 0.5
	draw_set_transform(Vector2(0.0, bob), facing_angle, Vector2.ONE)
	var body_color := UNIT_BODY_COLOR if civilization_id == "myanmar" else Color("#b86b5d")
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -20), Vector2(8, -7), Vector2(6, 5),
			Vector2(0, 9), Vector2(-6, 5), Vector2(-8, -7)
		]),
		body_color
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

	# Keep the health bar hidden for untouched, unselected units.
	if is_selected or current_health < max_health:
		_draw_health_bar()

func _draw_health_bar() -> void:
	var bar_width := 30.0
	var bar_height := 4.0
	var bar_position := Vector2(-bar_width * 0.5, -30.0)
	var ratio := get_health_ratio()
	var fill_color := HEALTH_GOOD
	if ratio <= 0.25:
		fill_color = HEALTH_CRITICAL
	elif ratio <= 0.5:
		fill_color = HEALTH_LOW
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), HEALTH_BACKGROUND)
	if ratio > 0.0:
		draw_rect(Rect2(bar_position, Vector2(bar_width * ratio, bar_height)), fill_color)
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), UNIT_OUTLINE_COLOR, false, 1.0)
