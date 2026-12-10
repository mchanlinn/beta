extends Node
## Owns terrain definitions, deterministic map generation and editable tile overrides.

signal tile_changed(tile_x: int, tile_y: int, terrain_id: String)
signal map_initialized(map_width: int, map_height: int, map_seed: int)

const OVERRIDE_FILE_PREFIX := "user://terrain_overrides_"

# Compact byte codes avoid allocating tens of thousands of String-keyed Dictionary entries.
const TERRAIN_GRASS := 0
const TERRAIN_WATER := 1
const TERRAIN_MOUNTAIN := 2
const TERRAIN_FOREST := 3
const TERRAIN_DIRT := 4

var map_width: int = 0
var map_height: int = 0
var map_seed: int = 0

var _noise := FastNoiseLite.new()
var _height_noise := FastNoiseLite.new()
var _terrain_definitions: Dictionary = {}
var _overrides: Dictionary = {}
var _scenario_types := PackedByteArray()
var _mountain_blocking_rolls := PackedByteArray()

func _ready() -> void:
	_terrain_definitions = DataRegistry.get_all("terrain")
	_build_mountain_obstacle_rolls()

func initialize_map(width: int, height: int, seed_value: int) -> void:
	map_width = maxi(1, width)
	map_height = maxi(1, height)
	map_seed = seed_value
	_noise.seed = map_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.035
	_height_noise.seed = map_seed + 7919
	_height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_height_noise.frequency = 0.012
	_height_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_height_noise.fractal_octaves = 3
	_overrides.clear()
	_build_scenario_map()
	_load_overrides()
	map_initialized.emit(map_width, map_height, map_seed)

func get_tile_type(tile_x: int, tile_y: int) -> String:
	if not _is_inside_map(tile_x, tile_y):
		return "water"

	var key := _tile_key(tile_x, tile_y)
	if _overrides.has(key):
		return str(_overrides[key])
	return _terrain_id(_scenario_types[_scenario_index(tile_x, tile_y)])

func _build_scenario_map() -> void:
	# A flat byte array is substantially lighter than a Dictionary containing
	# 48,400 coordinate Strings and terrain Strings for a 220 × 220 map.
	_scenario_types.resize(map_width * map_height)
	_scenario_types.fill(TERRAIN_GRASS)

	# Start with grass, then paint only bounded regions that need another type.

	var main_river := PackedVector2Array([
		Vector2(26, -8), Vector2(42, 28), Vector2(78, 54),
		Vector2(112, 83), Vector2(146, 112), Vector2(174, 148),
		Vector2(192, 184), Vector2(218, 228)
	])
	var lower_river := PackedVector2Array([
		Vector2(-12, 166), Vector2(24, 178), Vector2(58, 190),
		Vector2(92, 204), Vector2(128, 218), Vector2(170, 232)
	])
	var paths := [
		PackedVector2Array([Vector2(4, 118), Vector2(42, 108), Vector2(82, 112), Vector2(112, 130)]),
		PackedVector2Array([Vector2(110, 28), Vector2(132, 48), Vector2(158, 58), Vector2(194, 52)]),
		PackedVector2Array([Vector2(54, 218), Vector2(80, 194), Vector2(112, 180), Vector2(142, 164)])
	]
	var forest_centers := [
		Vector3(18, 24, 18), Vector3(76, 20, 17), Vector3(122, 34, 15),
		Vector3(194, 28, 18), Vector3(20, 78, 17), Vector3(82, 82, 15),
		Vector3(166, 82, 18), Vector3(208, 112, 16), Vector3(38, 144, 18),
		Vector3(108, 146, 15), Vector3(180, 190, 18), Vector3(18, 204, 15)
	]
	var mountain_centers := [
		Vector3(62, 38, 12), Vector3(154, 24, 11), Vector3(18, 104, 10),
		Vector3(92, 118, 13), Vector3(150, 154, 12), Vector3(204, 178, 11),
		Vector3(64, 202, 10)
	]

	# Paint order preserves the original terrain priority:
	# water > mountain > forest > dirt path > grass.
	_paint_polyline(main_river, 2.35, "water", true)
	_paint_polyline(lower_river, 2.0, "water", true)

	for center_data in mountain_centers:
		_paint_ellipse(center_data, "mountain", true)
	for center_data in forest_centers:
		_paint_ellipse(center_data, "forest", true)
	for path_line in paths:
		_paint_polyline(path_line, 1.7, "dirt", false)

func _paint_ellipse(center_data: Vector3, terrain_id: String, skip_water: bool) -> void:
	var radius_x := center_data.z
	var radius_y := center_data.z * 0.72
	var min_x := maxi(0, floori(center_data.x - radius_x))
	var max_x := mini(map_width - 1, ceili(center_data.x + radius_x))
	var min_y := maxi(0, floori(center_data.y - radius_y))
	var max_y := mini(map_height - 1, ceili(center_data.y + radius_y))

	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var current := _get_scenario_type(x, y)
			if skip_water and current == "water":
				continue
			if terrain_id == "forest" and current != "grass":
				continue
			var dx := (float(x) - center_data.x) / radius_x
			var dy := (float(y) - center_data.y) / radius_y
			if dx * dx + dy * dy < 1.0:
				_set_scenario_type(x, y, terrain_id)

func _paint_polyline(line: PackedVector2Array, width: float, terrain_id: String, overwrite: bool) -> void:
	for index in range(line.size() - 1):
		var a := line[index]
		var b := line[index + 1]
		var segment := b - a
		var length_squared := segment.length_squared()
		var min_x := maxi(0, floori(minf(a.x, b.x) - width))
		var max_x := mini(map_width - 1, ceili(maxf(a.x, b.x) + width))
		var min_y := maxi(0, floori(minf(a.y, b.y) - width))
		var max_y := mini(map_height - 1, ceili(maxf(a.y, b.y) + width))

		for y in range(min_y, max_y + 1):
			for x in range(min_x, max_x + 1):
				if not overwrite and _get_scenario_type(x, y) != "grass":
					continue
				var point := Vector2(float(x), float(y))
				var factor := 0.0
				if length_squared > 0.0:
					factor = clampf((point - a).dot(segment) / length_squared, 0.0, 1.0)
				if point.distance_squared_to(a + segment * factor) <= width * width:
					_set_scenario_type(x, y, terrain_id)

func _scenario_index(tile_x: int, tile_y: int) -> int:
	return tile_y * map_width + tile_x

func _terrain_code(terrain_id: String) -> int:
	match terrain_id:
		"water": return TERRAIN_WATER
		"mountain": return TERRAIN_MOUNTAIN
		"forest": return TERRAIN_FOREST
		"dirt": return TERRAIN_DIRT
		_: return TERRAIN_GRASS

func _terrain_id(code: int) -> String:
	match code:
		TERRAIN_WATER: return "water"
		TERRAIN_MOUNTAIN: return "mountain"
		TERRAIN_FOREST: return "forest"
		TERRAIN_DIRT: return "dirt"
		_: return "grass"

func _get_scenario_type(tile_x: int, tile_y: int) -> String:
	return _terrain_id(_scenario_types[_scenario_index(tile_x, tile_y)])

func _set_scenario_type(tile_x: int, tile_y: int, terrain_id: String) -> void:
	_scenario_types[_scenario_index(tile_x, tile_y)] = _terrain_code(terrain_id)

func _inside_ellipse(point: Vector2, center_data: Vector3) -> bool:
	var dx := (point.x - center_data.x) / center_data.z
	var dy := (point.y - center_data.y) / (center_data.z * 0.72)
	return dx * dx + dy * dy < 1.0

func _distance_to_polyline(point: Vector2, line: PackedVector2Array) -> float:
	var best_distance := INF
	for index in range(line.size() - 1):
		var a: Vector2 = line[index]
		var b: Vector2 = line[index + 1]
		var segment := b - a
		var length_squared := segment.length_squared()
		var factor := 0.0
		if length_squared > 0.0:
			factor = clampf((point - a).dot(segment) / length_squared, 0.0, 1.0)
		best_distance = minf(best_distance, point.distance_to(a + segment * factor))
	return best_distance

func get_tile_elevation(tile_x: int, tile_y: int) -> int:
	var terrain_id := get_tile_type(tile_x, tile_y)
	if terrain_id == "water" or terrain_id == "dirt":
		return 0
	if terrain_id == "mountain":
		var ridge_noise := _height_noise.get_noise_2d(float(tile_x) * 0.8, float(tile_y) * 0.8)
		return 2 + clampi(int(round((ridge_noise + 1.0) * 1.5)), 0, 3)
	if terrain_id == "forest":
		return int(_height_noise.get_noise_2d(float(tile_x), float(tile_y)) > 0.45)
	return int(_height_noise.get_noise_2d(float(tile_x), float(tile_y)) > 0.72)

func get_tile_color(tile_x: int, tile_y: int) -> Color:
	var terrain_id := get_tile_type(tile_x, tile_y)
	var definition: Dictionary = _terrain_definitions.get(terrain_id, {})
	return Color(str(definition.get("color", "#526b3d")))

func is_tile_walkable(tile_x: int, tile_y: int) -> bool:
	var terrain_id := get_tile_type(tile_x, tile_y)
	if terrain_id == "water":
		return false
	if terrain_id == "mountain":
		# Match the deterministic mountain prop roll used by map_chunk.gd.
		# Rock outcrops and boulder clusters block movement; bare rocky ground
		# remains traversable.
		return not _is_rock_obstacle_tile(tile_x, tile_y)
	var definition: Dictionary = _terrain_definitions.get(terrain_id, {})
	return bool(definition.get("walkable", false))

func _build_mountain_obstacle_rolls() -> void:
	_mountain_blocking_rolls.resize(100)
	_mountain_blocking_rolls.fill(0)
	var entries: Array = DataRegistry.get_all("environment_assets").get("mountain", [])
	var cursor := 0
	for entry in entries:
		if not entry is Dictionary:
			continue
		var weight := maxi(0, int(entry.get("weight", 0)))
		var asset_id := str(entry.get("id", ""))
		if asset_id == "rock" or asset_id == "boulder_cluster":
			for roll in range(cursor, mini(cursor + weight, 100)):
				_mountain_blocking_rolls[roll] = 1
		cursor += weight

func _is_rock_obstacle_tile(tile_x: int, tile_y: int) -> bool:
	var stable_hash := posmod(tile_x * 17 + tile_y * 29 + tile_x * tile_y, 997)
	return _mountain_blocking_rolls[stable_hash % 100] == 1

func get_movement_multiplier(tile_x: int, tile_y: int) -> float:
	var definition: Dictionary = _terrain_definitions.get(get_tile_type(tile_x, tile_y), {})
	return float(definition.get("movement_multiplier", 0.0))

func set_tile_type(tile_x: int, tile_y: int, terrain_id: String) -> bool:
	if not _is_inside_map(tile_x, tile_y):
		return false
	if not _terrain_definitions.has(terrain_id):
		push_warning("TerrainData: Unknown terrain type: " + terrain_id)
		return false

	_overrides[_tile_key(tile_x, tile_y)] = terrain_id
	tile_changed.emit(tile_x, tile_y, terrain_id)
	return true

func clear_tile_override(tile_x: int, tile_y: int) -> void:
	_overrides.erase(_tile_key(tile_x, tile_y))
	tile_changed.emit(tile_x, tile_y, get_tile_type(tile_x, tile_y))

func save_overrides() -> bool:
	var payload := {
		"map_width": map_width,
		"map_height": map_height,
		"map_seed": map_seed,
		"overrides": _overrides
	}
	var file := FileAccess.open(_get_override_path(), FileAccess.WRITE)
	if file == null:
		push_error("TerrainData: Cannot save terrain overrides.")
		return false
	file.store_string(JSON.stringify(payload))
	return true

func get_terrain_definitions() -> Dictionary:
	return _terrain_definitions.duplicate(true)

func _load_overrides() -> void:
	var path := _get_override_path()
	if not FileAccess.file_exists(path):
		return

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_warning("TerrainData: Invalid terrain override file.")
		return
	if int(parsed.get("map_width", -1)) != map_width:
		return
	if int(parsed.get("map_height", -1)) != map_height:
		return

	var stored: Variant = parsed.get("overrides", {})
	if not stored is Dictionary:
		return
	for key in stored:
		var terrain_id := str(stored[key])
		if _terrain_definitions.has(terrain_id):
			_overrides[str(key)] = terrain_id

func _is_inside_map(tile_x: int, tile_y: int) -> bool:
	return tile_x >= 0 and tile_y >= 0 and tile_x < map_width and tile_y < map_height

func _tile_key(tile_x: int, tile_y: int) -> String:
	return "%d,%d" % [tile_x, tile_y]

func _get_override_path() -> String:
	return OVERRIDE_FILE_PREFIX + str(map_seed) + ".json"
