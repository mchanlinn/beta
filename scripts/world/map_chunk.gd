extends Node2D
## Draws one isometric chunk with batched grid lines.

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
	var grid_segments := PackedVector2Array()

	for tile_y in range(start_y, end_y):
		for tile_x in range(start_x, end_x):
			var center := Vector2(
				(float(tile_x - start_x) - float(tile_y - start_y)) * half_w,
				(float(tile_x - start_x) + float(tile_y - start_y)) * half_h
			)
			var top := center + Vector2(0.0, -half_h)
			var right := center + Vector2(half_w, 0.0)
			var bottom := center + Vector2(0.0, half_h)
			var left := center + Vector2(-half_w, 0.0)
			var points := PackedVector2Array([top, right, bottom, left])
			var tile_color := GRASS_A if (tile_x + tile_y) % 2 == 0 else GRASS_B
			draw_colored_polygon(points, tile_color)

			# Collect every edge and submit them in one draw call per chunk.
			grid_segments.append(top)
			grid_segments.append(right)
			grid_segments.append(right)
			grid_segments.append(bottom)
			grid_segments.append(bottom)
			grid_segments.append(left)
			grid_segments.append(left)
			grid_segments.append(top)

	if not grid_segments.is_empty():
		draw_multiline(grid_segments, GRID_COLOR, 1.0, true)
