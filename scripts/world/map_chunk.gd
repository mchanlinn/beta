extends Node2D
## One isometric chunk rendered as a single colored mesh plus one batched grid pass.

@export var chunk_x: int = 0
@export var chunk_y: int = 0
@export var chunk_size: int = 16
@export var map_width: int = 220
@export var map_height: int = 220
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

const GRID_COLOR := Color(0.12, 0.18, 0.10, 0.18)

var _tile_mesh: ArrayMesh
var _grid_segments := PackedVector2Array()

func configure(
	new_chunk_x: int,
	new_chunk_y: int,
	new_chunk_size: int,
	new_map_width: int,
	new_map_height: int,
	new_tile_size: Vector2
) -> void:
	chunk_x = new_chunk_x
	chunk_y = new_chunk_y
	chunk_size = new_chunk_size
	map_width = new_map_width
	map_height = new_map_height
	tile_size = new_tile_size
	_build_geometry()
	queue_redraw()

func _ready() -> void:
	if _tile_mesh == null:
		_build_geometry()
	queue_redraw()

func _build_geometry() -> void:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	_grid_segments = PackedVector2Array()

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
			var top := center + Vector2(0.0, -half_h)
			var right := center + Vector2(half_w, 0.0)
			var bottom := center + Vector2(0.0, half_h)
			var left := center + Vector2(-half_w, 0.0)
			var base_index := vertices.size()
			vertices.append_array(PackedVector2Array([top, right, bottom, left]))

			var tile_color := _get_tile_display_color(tile_x, tile_y)
			for _vertex in range(4):
				colors.append(tile_color)

			indices.append_array(PackedInt32Array([
				base_index, base_index + 1, base_index + 2,
				base_index, base_index + 2, base_index + 3
			]))

			_grid_segments.append_array(PackedVector2Array([
				top, right, right, bottom,
				bottom, left, left, top
			]))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	_tile_mesh = ArrayMesh.new()
	if not vertices.is_empty():
		_tile_mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES,
			arrays,
			[],
			{},
			Mesh.ARRAY_FLAG_USE_2D_VERTICES
		)

func _get_tile_display_color(tile_x: int, tile_y: int) -> Color:
	var base_color := TerrainData.get_tile_color(tile_x, tile_y)
	# Stable low-cost variation avoids a flat, repetitive look without textures.
	var variation_step := posmod(
		tile_x * 17 + tile_y * 31 + posmod(tile_x * tile_y, 13),
		7
	)
	var brightness := 0.94 + float(variation_step) * 0.02
	return base_color * brightness

func _draw() -> void:
	if _tile_mesh != null and _tile_mesh.get_surface_count() > 0:
		draw_mesh(_tile_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if not _grid_segments.is_empty():
		draw_multiline(_grid_segments, GRID_COLOR, 1.0, true)
