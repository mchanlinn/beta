extends Node2D
## Creates and removes visible map chunks around the active camera.

const CHUNK_SCENE_SCRIPT := preload("res://scripts/world/map_chunk.gd")

@export var map_width: int = 220
@export var map_height: int = 220
@export var chunk_size: int = 16
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

var active_camera: Camera2D
var active_chunks: Dictionary = {}
var _last_min_chunk := Vector2i(-999, -999)
var _last_max_chunk := Vector2i(-999, -999)

func set_camera(camera: Camera2D) -> void:
	active_camera = camera
	_refresh_chunks()

func _process(_delta: float) -> void:
	if is_instance_valid(active_camera):
		_refresh_chunks()

func _refresh_chunks() -> void:
	if not is_instance_valid(active_camera):
		return

	var view_size := get_viewport_rect().size / active_camera.zoom
	var half_view := view_size * 0.5
	var center := active_camera.global_position
	var corners := [
		center + Vector2(-half_view.x, -half_view.y),
		center + Vector2(half_view.x, -half_view.y),
		center + Vector2(half_view.x, half_view.y),
		center + Vector2(-half_view.x, half_view.y)
	]
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF

	for point: Vector2 in corners:
		var tile_x := point.x / tile_size.x + point.y / tile_size.y + (map_width - 1) * 0.5
		var tile_y := point.y / tile_size.y - point.x / tile_size.x + (map_height - 1) * 0.5
		min_x = minf(min_x, tile_x)
		max_x = maxf(max_x, tile_x)
		min_y = minf(min_y, tile_y)
		max_y = maxf(max_y, tile_y)

	var min_tile := Vector2i(
		clampi(floori(min_x) - 2, 0, map_width - 1),
		clampi(floori(min_y) - 2, 0, map_height - 1)
	)
	var max_tile := Vector2i(
		clampi(ceili(max_x) + 2, 0, map_width - 1),
		clampi(ceili(max_y) + 2, 0, map_height - 1)
	)
	var min_chunk := Vector2i(min_tile.x / chunk_size, min_tile.y / chunk_size)
	var max_chunk := Vector2i(max_tile.x / chunk_size, max_tile.y / chunk_size)

	if min_chunk == _last_min_chunk and max_chunk == _last_max_chunk:
		return
	_last_min_chunk = min_chunk
	_last_max_chunk = max_chunk

	var wanted: Dictionary = {}
	for chunk_y in range(min_chunk.y, max_chunk.y + 1):
		for chunk_x in range(min_chunk.x, max_chunk.x + 1):
			var key := Vector2i(chunk_x, chunk_y)
			wanted[key] = true
			if not active_chunks.has(key):
				_create_chunk(key)

	for key: Vector2i in active_chunks.keys():
		if not wanted.has(key):
			var old_chunk: Node2D = active_chunks[key]
			old_chunk.queue_free()
			active_chunks.erase(key)

func _create_chunk(key: Vector2i) -> void:
	var chunk := Node2D.new()
	chunk.set_script(CHUNK_SCENE_SCRIPT)
	chunk.set("chunk_x", key.x)
	chunk.set("chunk_y", key.y)
	chunk.set("chunk_size", chunk_size)
	chunk.set("map_width", map_width)
	chunk.set("map_height", map_height)
	chunk.set("tile_size", tile_size)
	var origin_x := key.x * chunk_size
	var origin_y := key.y * chunk_size
	var centered_x := float(origin_x) - (map_width - 1) * 0.5
	var centered_y := float(origin_y) - (map_height - 1) * 0.5
	chunk.position = Vector2(
		(centered_x - centered_y) * tile_size.x * 0.5,
		(centered_x + centered_y) * tile_size.y * 0.5
	)
	add_child(chunk)
	active_chunks[key] = chunk
