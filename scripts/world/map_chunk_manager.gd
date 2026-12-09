extends Node2D
## Streams visible map chunks over multiple frames to avoid entry-time spikes.

const CHUNK_SCRIPT := preload("res://scripts/world/map_chunk.gd")
const CHUNKS_PER_FRAME := 3

@export var map_width: int = 220
@export var map_height: int = 220
@export var chunk_size: int = 16
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

var active_camera: Camera2D
var active_chunks: Dictionary = {}
var _last_min_chunk := Vector2i(-999, -999)
var _last_max_chunk := Vector2i(-999, -999)
var _wanted_chunks: Dictionary = {}
var _pending_chunks: Array[Vector2i] = []

func set_camera(camera: Camera2D) -> void:
	active_camera = camera
	_refresh_chunks()

func _process(_delta: float) -> void:
	if is_instance_valid(active_camera):
		_refresh_chunks()
	_process_pending_chunks()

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

	_wanted_chunks.clear()
	_pending_chunks.clear()
	for chunk_y in range(min_chunk.y, max_chunk.y + 1):
		for chunk_x in range(min_chunk.x, max_chunk.x + 1):
			var key := Vector2i(chunk_x, chunk_y)
			_wanted_chunks[key] = true
			if not active_chunks.has(key):
				_pending_chunks.append(key)

	for key: Vector2i in active_chunks.keys():
		if not _wanted_chunks.has(key):
			var old_chunk: Node2D = active_chunks[key]
			old_chunk.queue_free()
			active_chunks.erase(key)

	# Build the nearest chunks first so the camera's center becomes visible early.
	var camera_tile_x := center.x / tile_size.x + center.y / tile_size.y + (map_width - 1) * 0.5
	var camera_tile_y := center.y / tile_size.y - center.x / tile_size.x + (map_height - 1) * 0.5
	var camera_chunk := Vector2(
		camera_tile_x / chunk_size,
		camera_tile_y / chunk_size
	)
	_pending_chunks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a).distance_squared_to(camera_chunk) < Vector2(b).distance_squared_to(camera_chunk)
	)

func _process_pending_chunks() -> void:
	var created := 0
	while created < CHUNKS_PER_FRAME and not _pending_chunks.is_empty():
		var key: Vector2i = _pending_chunks.pop_front()
		if _wanted_chunks.has(key) and not active_chunks.has(key):
			_create_chunk(key)
			created += 1

func _create_chunk(key: Vector2i) -> void:
	var chunk := Node2D.new()
	chunk.set_script(CHUNK_SCRIPT)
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
