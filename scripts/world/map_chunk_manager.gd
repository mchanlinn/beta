extends Node2D
## Mobile-friendly chunk streamer with priority loading and a reusable chunk pool.

const CHUNK_SCRIPT := preload("res://scripts/world/map_chunk.gd")
const MAX_CHUNKS_PER_FRAME := 2
const CHUNK_BUILD_BUDGET_USEC := 7000
const PRELOAD_RING := 2
const MAX_POOLED_CHUNKS := 24

@export var map_width: int = 220
@export var map_height: int = 220
@export var chunk_size: int = 16
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

var active_camera: Camera2D
var active_chunks: Dictionary = {}
var _wanted_chunks: Dictionary = {}
var _visible_chunks: Dictionary = {}
var _viewport_chunks: Dictionary = {}
var _initial_view_built := false
var _last_visible_chunks: Dictionary = {}
var _pending_chunks: Array[Vector2i] = []
var _pending_set: Dictionary = {}
var _pending_head := 0
var _chunk_pool: Array[Node2D] = []
var _last_min_chunk := Vector2i(-999, -999)
var _last_max_chunk := Vector2i(-999, -999)
var _has_refresh_snapshot := false
var _last_camera_position := Vector2.ZERO
var _last_camera_zoom := Vector2.ONE
var _last_camera_rotation := 0.0
var _last_viewport_size := Vector2.ZERO
var _last_chunk_build_usec := 0
var _last_frame_build_usec := 0
var _chunks_built_this_frame := 0
var _total_chunks_built := 0

func _ready() -> void:
	if not TerrainData.tile_changed.is_connected(_on_terrain_tile_changed):
		TerrainData.tile_changed.connect(_on_terrain_tile_changed)

func set_camera(camera: Camera2D) -> void:
	active_camera = camera
	_has_refresh_snapshot = false
	_refresh_chunks()
	_build_initial_viewport_chunks()

func _process(_delta: float) -> void:
	if is_instance_valid(active_camera):
		_refresh_chunks()
	_process_pending_chunks()

func _refresh_chunks() -> void:
	if not is_instance_valid(active_camera):
		return

	var viewport_size := get_viewport_rect().size
	var camera_position := active_camera.global_position
	var camera_zoom := active_camera.zoom
	var camera_rotation := active_camera.global_rotation
	var camera_unchanged := (
		camera_position.is_equal_approx(_last_camera_position)
		and camera_zoom.is_equal_approx(_last_camera_zoom)
		and is_equal_approx(camera_rotation, _last_camera_rotation)
		and viewport_size.is_equal_approx(_last_viewport_size)
	)
	# Avoid repeating coordinate conversion and chunk/view intersection work
	# on idle frames. Pending chunk creation still runs in _process().
	if _has_refresh_snapshot and camera_unchanged:
		return

	var view_size := viewport_size / camera_zoom
	var half_view := view_size * 0.5
	var center := camera_position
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
	var visible_min := Vector2i(min_tile.x / chunk_size, min_tile.y / chunk_size)
	var visible_max := Vector2i(max_tile.x / chunk_size, max_tile.y / chunk_size)

	var range_changed := visible_min != _last_min_chunk or visible_max != _last_max_chunk
	var map_chunk_max := Vector2i(
		ceili(float(map_width) / float(chunk_size)) - 1,
		ceili(float(map_height) / float(chunk_size)) - 1
	)
	var wanted_min := Vector2i(
		maxi(0, visible_min.x - PRELOAD_RING),
		maxi(0, visible_min.y - PRELOAD_RING)
	)
	var wanted_max := Vector2i(
		mini(map_chunk_max.x, visible_max.x + PRELOAD_RING),
		mini(map_chunk_max.y, visible_max.y + PRELOAD_RING)
	)
	var viewport_world_rect := Rect2(center - half_view, view_size)

	# Keep a conservative viewport set separate from the full wanted window.
	# The viewport set drives priority; the wanted set (including preload ring)
	# remains drawable to provide edge coverage while the camera moves.
	_viewport_chunks.clear()
	for chunk_y in range(visible_min.y, visible_max.y + 1):
		for chunk_x in range(visible_min.x, visible_max.x + 1):
			_viewport_chunks[Vector2i(chunk_x, chunk_y)] = true

	_visible_chunks.clear()
	for chunk_y in range(wanted_min.y, wanted_max.y + 1):
		for chunk_x in range(wanted_min.x, wanted_max.x + 1):
			_visible_chunks[Vector2i(chunk_x, chunk_y)] = true

	if range_changed:
		_last_min_chunk = visible_min
		_last_max_chunk = visible_max
		_wanted_chunks.clear()
		_pending_chunks.clear()
		_pending_set.clear()
		_pending_head = 0

		var visible_queue: Array[Vector2i] = []
		var preload_queue: Array[Vector2i] = []
		for chunk_y in range(wanted_min.y, wanted_max.y + 1):
			for chunk_x in range(wanted_min.x, wanted_max.x + 1):
				var key := Vector2i(chunk_x, chunk_y)
				_wanted_chunks[key] = true
				if active_chunks.has(key):
					continue
				if _viewport_chunks.has(key):
					visible_queue.append(key)
				else:
					preload_queue.append(key)

		var camera_tile_x := center.x / tile_size.x + center.y / tile_size.y + (map_width - 1) * 0.5
		var camera_tile_y := center.y / tile_size.y - center.x / tile_size.x + (map_height - 1) * 0.5
		var camera_chunk := Vector2(camera_tile_x / chunk_size, camera_tile_y / chunk_size)

		visible_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return Vector2(a.x, a.y).distance_squared_to(camera_chunk) < Vector2(b.x, b.y).distance_squared_to(camera_chunk)
		)
		preload_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return Vector2(a.x, a.y).distance_squared_to(camera_chunk) < Vector2(b.x, b.y).distance_squared_to(camera_chunk)
		)

		for key in visible_queue:
			_enqueue_chunk(key)
		for key in preload_queue:
			_enqueue_chunk(key)
	elif _viewport_chunks != _last_visible_chunks:
		# The camera can move inside the same coarse chunk range. Promote chunks
		# that have just entered the viewport instead of leaving them behind
		# older preload work in the pending queue.
		_reprioritize_pending_chunks(center)

	_last_visible_chunks = _viewport_chunks.duplicate()

	# Retain nearby preload chunks without drawing them; recycle distant chunks.
	for key in active_chunks.keys():
		if not _wanted_chunks.has(key):
			_recycle_chunk(key)
		else:
			var chunk: Node2D = active_chunks[key]
			chunk.visible = _visible_chunks.has(key)

	_last_camera_position = camera_position
	_last_camera_zoom = camera_zoom
	_last_camera_rotation = camera_rotation
	_last_viewport_size = viewport_size
	_has_refresh_snapshot = true

## Test a chunk's projected world-space bounds against the camera viewport.
## Extra vertical padding accounts for tall tree sprites extending above their tile.
func _build_initial_viewport_chunks() -> void:
	if _initial_view_built:
		return
	_initial_view_built = true
	# Build only chunks intersecting the first viewport before the first frame
	# is presented. Preload-ring chunks remain queued and use the frame budget.
	for key in _viewport_chunks.keys():
		var chunk_key: Vector2i = key
		if active_chunks.has(chunk_key):
			continue
		_pending_set.erase(chunk_key)
		_create_chunk(chunk_key)

func _chunk_intersects_view(key: Vector2i, view_rect: Rect2) -> bool:
	var start_x := key.x * chunk_size
	var start_y := key.y * chunk_size
	var end_x := mini(start_x + chunk_size, map_width) - 1
	var end_y := mini(start_y + chunk_size, map_height) - 1
	var points := [
		_tile_world_unchecked(start_x, start_y),
		_tile_world_unchecked(end_x, start_y),
		_tile_world_unchecked(start_x, end_y),
		_tile_world_unchecked(end_x, end_y)
	]
	var min_point := Vector2(INF, INF)
	var max_point := Vector2(-INF, -INF)
	for point: Vector2 in points:
		min_point.x = minf(min_point.x, point.x)
		min_point.y = minf(min_point.y, point.y)
		max_point.x = maxf(max_point.x, point.x)
		max_point.y = maxf(max_point.y, point.y)
	var padding := Vector2(tile_size.x, tile_size.y * 4.0)
	var chunk_rect := Rect2(min_point - padding, max_point - min_point + padding * 2.0)
	return chunk_rect.intersects(view_rect)

func _tile_world_unchecked(tile_x: int, tile_y: int) -> Vector2:
	var centered_x := float(tile_x) - (map_width - 1) * 0.5
	var centered_y := float(tile_y) - (map_height - 1) * 0.5
	return Vector2(
		(centered_x - centered_y) * tile_size.x * 0.5,
		(centered_x + centered_y) * tile_size.y * 0.5
	)

func _on_terrain_tile_changed(tile_x: int, tile_y: int, _terrain_id: String) -> void:
	if tile_x < 0 or tile_y < 0 or tile_x >= map_width or tile_y >= map_height:
		return
	var key := Vector2i(tile_x / chunk_size, tile_y / chunk_size)
	if active_chunks.has(key):
		var chunk: Node2D = active_chunks[key]
		chunk.call("configure", key.x, key.y, chunk_size, map_width, map_height, tile_size)

func _enqueue_chunk(key: Vector2i) -> void:
	if _pending_set.has(key) or active_chunks.has(key):
		return
	_pending_set[key] = true
	_pending_chunks.append(key)

func _reprioritize_pending_chunks(camera_position: Vector2) -> void:
	var visible_queue: Array[Vector2i] = []
	var preload_queue: Array[Vector2i] = []
	for index in range(_pending_head, _pending_chunks.size()):
		var key: Vector2i = _pending_chunks[index]
		if not _wanted_chunks.has(key) or active_chunks.has(key):
			continue
		if _viewport_chunks.has(key):
			visible_queue.append(key)
		else:
			preload_queue.append(key)

	var camera_tile_x := camera_position.x / tile_size.x + camera_position.y / tile_size.y + (map_width - 1) * 0.5
	var camera_tile_y := camera_position.y / tile_size.y - camera_position.x / tile_size.x + (map_height - 1) * 0.5
	var camera_chunk := Vector2(camera_tile_x / chunk_size, camera_tile_y / chunk_size)
	visible_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a.x, a.y).distance_squared_to(camera_chunk) < Vector2(b.x, b.y).distance_squared_to(camera_chunk)
	)
	preload_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a.x, a.y).distance_squared_to(camera_chunk) < Vector2(b.x, b.y).distance_squared_to(camera_chunk)
	)

	_pending_chunks.clear()
	_pending_head = 0
	_pending_set.clear()
	for key in visible_queue:
		_enqueue_chunk(key)
	for key in preload_queue:
		_enqueue_chunk(key)

func _process_pending_chunks() -> void:
	var frame_start_usec := Time.get_ticks_usec()
	var created := 0
	_chunks_built_this_frame = 0

	while _pending_head < _pending_chunks.size() and created < MAX_CHUNKS_PER_FRAME:
		# Always allow one chunk to start so a short budget cannot starve loading.
		# After that, stop scheduling more work once this frame's time budget is used.
		if created > 0 and Time.get_ticks_usec() - frame_start_usec >= CHUNK_BUILD_BUDGET_USEC:
			break

		var key: Vector2i = _pending_chunks[_pending_head]
		_pending_head += 1
		_pending_set.erase(key)

		if _wanted_chunks.has(key) and not active_chunks.has(key):
			_create_chunk(key)
			created += 1

	if _pending_head >= _pending_chunks.size():
		_pending_chunks.clear()
		_pending_head = 0
	_last_frame_build_usec = Time.get_ticks_usec() - frame_start_usec

func _create_chunk(key: Vector2i) -> void:
	var build_start_usec := Time.get_ticks_usec()
	var chunk: Node2D
	if not _chunk_pool.is_empty():
		chunk = _chunk_pool.pop_back()
	else:
		chunk = Node2D.new()
		chunk.set_script(CHUNK_SCRIPT)

	chunk.call(
		"configure",
		key.x,
		key.y,
		chunk_size,
		map_width,
		map_height,
		tile_size
	)
	chunk.position = _get_chunk_world_position(key)
	chunk.visible = _visible_chunks.has(key)
	add_child(chunk)
	chunk.queue_redraw()
	active_chunks[key] = chunk
	_last_chunk_build_usec = Time.get_ticks_usec() - build_start_usec
	_chunks_built_this_frame += 1
	_total_chunks_built += 1

func get_streaming_stats() -> Dictionary:
	return {
		"pending": maxi(0, _pending_chunks.size() - _pending_head),
		"frame_build_ms": float(_last_frame_build_usec) / 1000.0,
		"last_chunk_build_ms": float(_last_chunk_build_usec) / 1000.0,
		"built_this_frame": _chunks_built_this_frame,
		"total_built": _total_chunks_built
	}

func _recycle_chunk(key: Vector2i) -> void:
	var chunk: Node2D = active_chunks[key]
	active_chunks.erase(key)
	remove_child(chunk)
	chunk.hide()
	if _chunk_pool.size() < MAX_POOLED_CHUNKS:
		_chunk_pool.append(chunk)
	else:
		chunk.queue_free()

## Find a rendered environment object at a world-space position.
## Active chunks are checked back-to-front; each chunk checks sprites in reverse painter order.
func get_environment_object_at_world(world_position: Vector2) -> Dictionary:
	var best_hit: Dictionary = {}
	var best_depth := -1
	var best_x := -1
	for key in active_chunks.keys():
		var chunk: Node2D = active_chunks[key]
		if not is_instance_valid(chunk) or not chunk.visible:
			continue
		var local_position := chunk.to_local(world_position)
		var hit: Dictionary = chunk.call("hit_test_environment_object", local_position)
		if hit.is_empty():
			continue
		var tile: Vector2i = hit["tile"]
		var depth := tile.x + tile.y
		# Across chunk boundaries, use the same x+y painter depth as terrain props.
		if depth > best_depth or (depth == best_depth and tile.x > best_x):
			best_hit = hit
			best_depth = depth
			best_x = tile.x
	return best_hit

## Convert a world-space point to the nearest isometric tile coordinate.
## Returns (-1, -1) when the resulting tile lies outside the map.
func world_to_tile(world_position: Vector2) -> Vector2i:
	var centered_x := world_position.x / tile_size.x + world_position.y / tile_size.y
	var centered_y := world_position.y / tile_size.y - world_position.x / tile_size.x
	var tile_x := roundi(centered_x + (map_width - 1) * 0.5)
	var tile_y := roundi(centered_y + (map_height - 1) * 0.5)
	var tile := Vector2i(tile_x, tile_y)
	if not is_tile_inside_map(tile):
		return Vector2i(-1, -1)
	return tile

## Convert a tile coordinate to its isometric world-space center.
func tile_to_world(tile: Vector2i) -> Vector2:
	if not is_tile_inside_map(tile):
		return Vector2(INF, INF)
	var centered_x := float(tile.x) - (map_width - 1) * 0.5
	var centered_y := float(tile.y) - (map_height - 1) * 0.5
	return Vector2(
		(centered_x - centered_y) * tile_size.x * 0.5,
		(centered_x + centered_y) * tile_size.y * 0.5
	)

func is_tile_inside_map(tile: Vector2i) -> bool:
	return tile.x >= 0 and tile.y >= 0 and tile.x < map_width and tile.y < map_height

func _get_chunk_world_position(key: Vector2i) -> Vector2:
	var origin_x := key.x * chunk_size
	var origin_y := key.y * chunk_size
	var centered_x := float(origin_x) - (map_width - 1) * 0.5
	var centered_y := float(origin_y) - (map_height - 1) * 0.5
	return Vector2(
		(centered_x - centered_y) * tile_size.x * 0.5,
		(centered_x + centered_y) * tile_size.y * 0.5
	)
