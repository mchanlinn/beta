extends Node2D
## Draws one square block of the diamond-projected world grid.

@export var chunk_x: int = 0
@export var chunk_y: int = 0
@export var chunk_size: int = 16
@export var map_width: int = 220
@export var map_height: int = 220
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

const GRASS_A := Color("#526b3d")
const GRASS_B := Color("#5a7543")
const GRID_COLOR := Color(0.12, 0.18, 0.10, 0.22)

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	var start_x := chunk_x * chunk_size
	var start_y := chunk_y * chunk_size
	var end_x := mini(start_x + chunk_size, map_width)
	var end_y := mini(start_y + chunk_size, map_height)
	var half_w := tile_size.x * 0.5
	var half_h := tile_size.y * 0.5

	for tile_y in range(start_y, end_y):
		for tile_x in range(start_x, end_x):
			var center := Vector2(
				(float(tile_x - start_x) - float(tile_y - start_y)) * half_w,
				(float(tile_x - start_x) + float(tile_y - start_y)) * half_h
			)
			var points := PackedVector2Array([
				center + Vector2(0.0, -half_h),
				center + Vector2(half_w, 0.0),
				center + Vector2(0.0, half_h),
				center + Vector2(-half_w, 0.0)
			])
			var tile_color := GRASS_A if (tile_x + tile_y) % 2 == 0 else GRASS_B
			draw_colored_polygon(points, tile_color)
			var outline := PackedVector2Array(points)
			outline.append(points[0])
			draw_polyline(outline, GRID_COLOR, 1.0, true)
