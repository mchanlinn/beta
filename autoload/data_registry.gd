extends Node
## Loads static game definitions from JSON. No gameplay rules belong here.

signal data_loaded
signal data_load_failed(file_path: String, reason: String)

const DATA_FILES := {
	"game": "res://data/game_config.json",
	"civilizations": "res://data/civilizations.json",
	"units": "res://data/units.json",
	"buildings": "res://data/buildings.json",
	"terrain": "res://data/terrain_types.json",
	"environment_assets": "res://data/environment_assets.json"
}

var definitions: Dictionary = {}

func _ready() -> void:
	load_all()

func load_all() -> bool:
	var loaded: Dictionary = {}
	for key in DATA_FILES:
		var path: String = DATA_FILES[key]
		var parsed: Variant = _read_json(path)
		if parsed == null or not parsed is Dictionary:
			data_load_failed.emit(path, "Expected a valid JSON object.")
			return false
		loaded[key] = parsed
	definitions = loaded
	data_loaded.emit()
	return true

func get_definition(category: String, key: String) -> Dictionary:
	var category_data: Dictionary = definitions.get(category, {})
	var value: Variant = category_data.get(key, {})
	return value.duplicate(true) if value is Dictionary else {}

func get_all(category: String) -> Dictionary:
	return (definitions.get(category, {}) as Dictionary).duplicate(true)

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("DataRegistry: Missing data file: " + path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataRegistry: Cannot open data file: " + path)
		return null
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	if error != OK:
		push_error("DataRegistry: JSON error in %s at line %d: %s" % [path, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data
