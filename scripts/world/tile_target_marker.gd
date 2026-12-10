extends Node2D
## Lightweight ground marker for a tapped blocked tile.

const TILE_HALF_WIDTH := 32.0
const TILE_HALF_HEIGHT := 16.0
const OBSTACLE_COLOR := Color("#f3c65e")
const MOVE_COLOR := Color("#83d68b")

var is_obstacle_target := true

func set_obstacle_target(value: bool) -> void:
	is_obstacle_target = value
	queue_redraw()

func _ready() -> void:
	z_index = 20
	queue_redraw()

func _draw() -> void:
	var marker_color := OBSTACLE_COLOR if is_obstacle_target else MOVE_COLOR
	var fill_color := Color(0.95, 0.72, 0.24, 0.16) if is_obstacle_target else Color(0.42, 0.82, 0.48, 0.14)
	var diamond := PackedVector2Array([
		Vector2(0, -TILE_HALF_HEIGHT),
		Vector2(TILE_HALF_WIDTH, 0),
		Vector2(0, TILE_HALF_HEIGHT),
		Vector2(-TILE_HALF_WIDTH, 0),
		Vector2(0, -TILE_HALF_HEIGHT)
	])
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -TILE_HALF_HEIGHT),
			Vector2(TILE_HALF_WIDTH, 0),
			Vector2(0, TILE_HALF_HEIGHT),
			Vector2(-TILE_HALF_WIDTH, 0)
		]),
		fill_color
	)
	draw_polyline(diamond, marker_color, 2.0, true)
