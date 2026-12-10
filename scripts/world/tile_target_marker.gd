extends Node2D
## Lightweight ground marker for a tapped blocked tile.

const TILE_HALF_WIDTH := 32.0
const TILE_HALF_HEIGHT := 16.0
const MARKER_COLOR := Color("#f3c65e")

func _ready() -> void:
	z_index = 20
	queue_redraw()

func _draw() -> void:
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
		Color(0.95, 0.72, 0.24, 0.16)
	)
	draw_polyline(diamond, MARKER_COLOR, 2.0, true)
