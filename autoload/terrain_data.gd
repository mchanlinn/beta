extends Node
## Owns terrain definitions, deterministic map generation and editable tile overrides.

signal tile_changed(tile_x: int, tile_y: int, terrain_id: String)
signal map_initialized(map_width: int, map_height: int, map_seed: int)

const OVERRIDE_FILE_PREFIX := "user://terrain_overrides_"

var map_width: int = 0
var map_height: int = 0
var map_seed: int = 0

var _noise := FastNoiseLite.new()
var _height_noise := FastNoiseLite.new()
var _terrain_definitions: Dictionary = {}
var _overrides: Dictionary = {}

func _ready() -> void:
	_terrain_definitions = DataRegistry.get_all("terrain")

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
	_load_overrides()
	map_initialized.emit(map_width, map_height, map_seed)

func get_tile_type(tile_x: int, tile_y: int) -> String:
	if not _is_inside_map(tile_x, tile_y):
		return "water"

	var key := _tile_key(tile_x, tile_y)
	if _overrides.has(key):
		return str(_overrides[key])

	var value := _noise.get_noise_2d(float(tile_x), float(tile_y))
	if value < -0.34:
		return "water"
	if value > 0.48:
		return "mountain"
	if value > 0.12:
		return "forest"
	return "grass"

func get_tile_elevation(tile_x: int, tile_y: int) -> int:
	var terrain_id := get_tile_type(tile_x, tile_y)
	if terrain_id == "water":
		return 0

	var height_value := _height_noise.get_noise_2d(float(tile_x), float(tile_y))
	var rolling_level := clampi(int(floor((height_value + 1.0) * 1.5)), 0, 2)
	match terrain_id:
		"mountain":
			return 3 + rolling_level
		"forest":
			return 1 + int(height_value > 0.28)
		_:
			return int(height_value > 0.42)

func get_tile_color(tile_x: int, tile_y: int) -> Color:
	var terrain_id := get_tile_type(tile_x, tile_y)
	var definition: Dictionary = _terrain_definitions.get(terrain_id, {})
	return Color(str(definition.get("color", "#526b3d")))

func is_tile_walkable(tile_x: int, tile_y: int) -> bool:
	var definition: Dictionary = _terrain_definitions.get(get_tile_type(tile_x, tile_y), {})
	return bool(definition.get("walkable", false))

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
