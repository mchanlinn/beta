extends Node2D
## Lightweight placeholder actor for the P2 unit system.
## Gameplay stats remain data-driven in data/units.json.

signal selected_changed(is_selected: bool)

@export var unit_id: String = "worker"
@export var civilization_id: String = "myanmar"

var unit_definition: Dictionary = {}
var is_selected := false
var is_alive := true

const FOOT_SHADOW_COLOR := Color(0.03, 0.04, 0.025, 0.34)
const SELECTION_COLOR := Color("#f3d36b")
const UNIT_BODY_COLOR := Color("#d8c49a")
const UNIT_OUTLINE_COLOR := Color("#443827")

func _ready() -> void:
	_load_definition()
	queue_redraw()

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
