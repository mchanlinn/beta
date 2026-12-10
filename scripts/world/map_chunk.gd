extends Node2D
## Isometric terrain chunk with batched terrain, grid and environment-prop meshes.

@export var chunk_x: int = 0
@export var chunk_y: int = 0
@export var chunk_size: int = 16
@export var map_width: int = 220
@export var map_height: int = 220
@export var tile_size: Vector2 = Vector2(64.0, 32.0)

const GRID_COLOR := Color(0.12, 0.18, 0.10, 0.18)
const TREE_DENSITY_DIVISOR := 3
const ROCK_DENSITY_DIVISOR := 4
const NATURAL_ATLAS: Texture2D = preload("res://assets/terrain/natural_atlas.svg")

var _tile_mesh: ArrayMesh
var _cliff_mesh: ArrayMesh
var _ground_mesh: ArrayMesh
var _shadow_mesh: ArrayMesh
var _prop_mesh: ArrayMesh
var _detail_mesh: ArrayMesh
var _environment_assets: Dictionary = {}
var _sprite_draws: Array[Dictionary] = []
var _water_segments := PackedVector2Array()
var _grid_segments := PackedVector2Array()
var _cache_min_x := 0
var _cache_min_y := 0
var _cache_width := 0
var _cached_terrain := PackedByteArray()
var _cached_elevation := PackedInt32Array()
var _terrain_definitions: Dictionary = {}
var _terrain_colors: Dictionary = {}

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
	_environment_assets = DataRegistry.get_all("environment_assets")
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var cliff_vertices := PackedVector2Array()
	var cliff_colors := PackedColorArray()
	var cliff_indices := PackedInt32Array()
	var ground_vertices := PackedVector2Array()
	var ground_colors := PackedColorArray()
	var ground_indices := PackedInt32Array()
	var shadow_vertices := PackedVector2Array()
	var shadow_colors := PackedColorArray()
	var shadow_indices := PackedInt32Array()
	var prop_vertices := PackedVector2Array()
	var prop_colors := PackedColorArray()
	var prop_indices := PackedInt32Array()
	var detail_vertices := PackedVector2Array()
	var detail_colors := PackedColorArray()
	var detail_indices := PackedInt32Array()
	_water_segments = PackedVector2Array()
	_sprite_draws.clear()
	_grid_segments = PackedVector2Array()

	var start_x := chunk_x * chunk_size
	var start_y := chunk_y * chunk_size
	var end_x := mini(start_x + chunk_size, map_width)
	var end_y := mini(start_y + chunk_size, map_height)
	_cache_chunk_terrain(start_x, start_y, end_x, end_y)
	var half_w := tile_size.x * 0.5
	var half_h := tile_size.y * 0.5

	for tile_y in range(start_y, end_y):
		for tile_x in range(start_x, end_x):
			var ground_center := _get_local_tile_center(tile_x, tile_y)
			var elevation := _cached_elevation_at(tile_x, tile_y)
			var center := ground_center + Vector2(0.0, -float(elevation) * 10.0)
			var top := center + Vector2(0.0, -half_h)
			var right := center + Vector2(half_w, 0.0)
			var bottom := center + Vector2(0.0, half_h)
			var left := center + Vector2(-half_w, 0.0)
			var base_index := vertices.size()
			vertices.append_array(PackedVector2Array([top, right, bottom, left]))

			var tile_color := _get_tile_display_color(tile_x, tile_y, _cached_terrain_id(tile_x, tile_y))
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

			_build_cliff_faces(tile_x, tile_y, center, elevation, cliff_vertices, cliff_colors, cliff_indices)
			_build_water_and_shore_details(tile_x, tile_y, center, detail_vertices, detail_colors, detail_indices)

			_build_terrain_ground(
				tile_x,
				tile_y,
				center,
				ground_vertices,
				ground_colors,
				ground_indices
			)

	# Build natural props in isometric painter order (back to front).
	# Sorting by x+y ensures objects farther north are submitted first.
	for depth in range(start_x + start_y, end_x + end_y - 1):
		for tile_x in range(start_x, end_x):
			var tile_y := depth - tile_x
			if tile_y < start_y or tile_y >= end_y:
				continue
			var ground_center := _get_local_tile_center(tile_x, tile_y)
			var elevation := _cached_elevation_at(tile_x, tile_y)
			var center := ground_center + Vector2(0.0, -float(elevation) * 10.0)
			_build_environment_shadow(
				tile_x, tile_y, center,
				shadow_vertices, shadow_colors, shadow_indices
			)
			_build_environment_prop(
				tile_x, tile_y, center,
				prop_vertices, prop_colors, prop_indices
			)

	_tile_mesh = _create_mesh(vertices, colors, indices)
	_shadow_mesh = _create_mesh(shadow_vertices, shadow_colors, shadow_indices)
	_cliff_mesh = _create_mesh(cliff_vertices, cliff_colors, cliff_indices)
	_ground_mesh = _create_mesh(ground_vertices, ground_colors, ground_indices)
	_prop_mesh = _create_mesh(prop_vertices, prop_colors, prop_indices)
	_detail_mesh = _create_mesh(detail_vertices, detail_colors, detail_indices)

func _cache_chunk_terrain(start_x: int, start_y: int, end_x: int, end_y: int) -> void:
	# Cache a one-tile border for shoreline and cliff neighbor checks.
	_cache_min_x = start_x - 1
	_cache_min_y = start_y - 1
	_cache_width = end_x - start_x + 2
	var cache_size := _cache_width * (end_y - start_y + 2)
	_cached_terrain.resize(cache_size)
	_cached_elevation.resize(cache_size)
	_terrain_definitions = TerrainData.get_terrain_definitions()
	_terrain_colors.clear()
	for terrain_id in _terrain_definitions.keys():
		var definition: Dictionary = _terrain_definitions[terrain_id]
		_terrain_colors[terrain_id] = Color(str(definition.get("color", "#526b3d")))
	for y in range(_cache_min_y, end_y + 1):
		for x in range(_cache_min_x, end_x + 1):
			var index := _cache_index(x, y)
			var terrain_id := TerrainData.get_tile_type(x, y)
			_cached_terrain[index] = _terrain_code(terrain_id)
			_cached_elevation[index] = TerrainData.get_tile_elevation(x, y)

func _cache_index(tile_x: int, tile_y: int) -> int:
	return (tile_y - _cache_min_y) * _cache_width + tile_x - _cache_min_x

func _cached_terrain_id(tile_x: int, tile_y: int) -> String:
	match _cached_terrain[_cache_index(tile_x, tile_y)]:
		1: return "water"
		2: return "mountain"
		3: return "forest"
		4: return "dirt"
		_: return "grass"

func _cached_elevation_at(tile_x: int, tile_y: int) -> int:
	return _cached_elevation[_cache_index(tile_x, tile_y)]

func _terrain_code(terrain_id: String) -> int:
	match terrain_id:
		"water": return 1
		"mountain": return 2
		"forest": return 3
		"dirt": return 4
		_: return 0

func _get_local_tile_center(tile_x: int, tile_y: int) -> Vector2:
	return Vector2(
		(float(tile_x - chunk_x * chunk_size) - float(tile_y - chunk_y * chunk_size)) * tile_size.x * 0.5,
		(float(tile_x - chunk_x * chunk_size) + float(tile_y - chunk_y * chunk_size)) * tile_size.y * 0.5
	)

func _get_tile_display_color(tile_x: int, tile_y: int, terrain_id: String) -> Color:
	# Parse each terrain's hex color once per chunk, not once per tile.
	var base_color: Color = _terrain_colors.get(terrain_id, Color("#526b3d"))
	var variation_step := posmod(
		tile_x * 17 + tile_y * 31 + posmod(tile_x * tile_y, 13),
		7
	)
	var brightness := 0.94 + float(variation_step) * 0.02
	return base_color * brightness



func _build_water_and_shore_details(
	tile_x: int,
	tile_y: int,
	center: Vector2,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var terrain_id := _cached_terrain_id(tile_x, tile_y)
	var half_w := tile_size.x * 0.5
	var half_h := tile_size.y * 0.5

	if terrain_id == "water":
		# Small broken highlights suggest moving water without adding per-tile nodes.
		var phase := posmod(tile_x * 13 + tile_y * 7, 5)
		for band in range(2):
			var y_offset := -5.0 + float(band) * 10.0 + float(phase)
			var half_span := 7.0 + float(posmod(tile_x + tile_y + band, 4)) * 2.0
			var line_y := center.y + y_offset
			var x_limit := half_w * (1.0 - absf(y_offset) / half_h) * 0.62
			if x_limit > 2.0:
				_water_segments.append_array(PackedVector2Array([
					Vector2(center.x - minf(half_span, x_limit), line_y),
					Vector2(center.x + minf(half_span, x_limit), line_y)
				]))
		return

	var right_water := tile_x + 1 < map_width and _cached_terrain_id(tile_x + 1, tile_y) == "water"
	var bottom_water := tile_y + 1 < map_height and _cached_terrain_id(tile_x, tile_y + 1) == "water"
	var left_water := tile_x > 0 and _cached_terrain_id(tile_x - 1, tile_y) == "water"
	var top_water := tile_y > 0 and _cached_terrain_id(tile_x, tile_y - 1) == "water"

	var top := center + Vector2(0.0, -half_h)
	var right := center + Vector2(half_w, 0.0)
	var bottom := center + Vector2(0.0, half_h)
	var left := center + Vector2(-half_w, 0.0)
	var shore_color := Color("#b8a477")

	if right_water:
		_append_shore_strip(right, bottom, center, shore_color, vertices, colors, indices)
	if bottom_water:
		_append_shore_strip(bottom, left, center, shore_color.darkened(0.08), vertices, colors, indices)
	if left_water:
		_append_shore_strip(left, top, center, shore_color, vertices, colors, indices)
	if top_water:
		_append_shore_strip(top, right, center, shore_color.lightened(0.06), vertices, colors, indices)

func _append_shore_strip(
	edge_a: Vector2,
	edge_b: Vector2,
	center: Vector2,
	color: Color,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var inward := (center - (edge_a + edge_b) * 0.5).normalized() * 3.5
	var base := vertices.size()
	vertices.append_array(PackedVector2Array([
		edge_a, edge_b, edge_b + inward, edge_a + inward
	]))
	colors.append_array(PackedColorArray([
		color, color.darkened(0.06), color.lightened(0.04), color
	]))
	indices.append_array(PackedInt32Array([
		base, base + 1, base + 2,
		base, base + 2, base + 3
	]))

func _build_cliff_faces(
	tile_x: int,
	tile_y: int,
	center: Vector2,
	elevation: int,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	if elevation <= 0:
		return

	var half_w := tile_size.x * 0.5
	var half_h := tile_size.y * 0.5
	var right := center + Vector2(half_w, 0.0)
	var bottom := center + Vector2(0.0, half_h)
	var left := center + Vector2(-half_w, 0.0)

	# Only the two south-facing isometric edges receive visible cliff walls.
	# This keeps the tile's upper edges clean and avoids duplicate wall faces.
	var east_drop := elevation - _cached_elevation_at(tile_x + 1, tile_y)
	if east_drop > 0:
		_append_cliff_quad(
			right, bottom, east_drop,
			Color("#76634b"),
			vertices, colors, indices
		)

	var south_drop := elevation - _cached_elevation_at(tile_x, tile_y + 1)
	if south_drop > 0:
		_append_cliff_quad(
			bottom, left, south_drop,
			Color("#5f513f"),
			vertices, colors, indices
		)

func _append_cliff_quad(
	edge_a: Vector2,
	edge_b: Vector2,
	drop_levels: int,
	color: Color,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var drop := Vector2(0.0, float(drop_levels) * 10.0)
	var base := vertices.size()
	vertices.append_array(PackedVector2Array([
		edge_a, edge_b, edge_b + drop, edge_a + drop
	]))
	colors.append_array(PackedColorArray([
		color.lightened(0.12), color,
		color.darkened(0.12), color.darkened(0.2)
	]))
	indices.append_array(PackedInt32Array([
		base, base + 1, base + 2,
		base, base + 2, base + 3
	]))

func _build_terrain_ground(
	tile_x: int,
	tile_y: int,
	center: Vector2,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var terrain_id := _cached_terrain_id(tile_x, tile_y)
	if terrain_id != "forest" and terrain_id != "mountain":
		return

	# Inset diamond surface gives forests and mountains a visible ground layer
	# while leaving a rim of the original terrain tile visible.
	var half_w := tile_size.x * 0.34
	var half_h := tile_size.y * 0.34
	var top := center + Vector2(0.0, -half_h)
	var right := center + Vector2(half_w, 0.0)
	var bottom := center + Vector2(0.0, half_h)
	var left := center + Vector2(-half_w, 0.0)
	var base := vertices.size()
	vertices.append_array(PackedVector2Array([top, right, bottom, left]))

	if terrain_id == "forest":
		colors.append_array(PackedColorArray([
			Color("#456b3b"), Color("#365b32"),
			Color("#294b2b"), Color("#3c6034")
		]))
	else:
		colors.append_array(PackedColorArray([
			Color("#aaa69a"), Color("#77766e"),
			Color("#5e5d57"), Color("#89877e")
		]))
	indices.append_array(PackedInt32Array([
		base, base + 1, base + 2,
		base, base + 2, base + 3
	]))

func _build_environment_shadow(
	tile_x: int,
	tile_y: int,
	center: Vector2,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var terrain_id := _cached_terrain_id(tile_x, tile_y)
	var stable_hash := posmod(tile_x * 17 + tile_y * 29 + tile_x * tile_y, 997)
	var group := ""
	match terrain_id:
		"forest":
			group = "forest"
		"mountain":
			group = "mountain"
		"grass":
			group = "grass"
		_:
			return
	var asset_id := _pick_environment_asset(group, stable_hash % 100)
	if asset_id == "" or asset_id == "grass_tuft":
		return

	var radius_x := 5.0
	var radius_y := 2.2
	match asset_id:
		"broadleaf_tree":
			radius_x = 8.0
			radius_y = 3.6
		"conifer_tree":
			radius_x = 6.0
			radius_y = 2.8
		"shrub", "berry_bush":
			radius_x = 6.0
			radius_y = 2.5
		"rock":
			radius_x = 6.0
			radius_y = 2.8
		"boulder_cluster":
			radius_x = 9.0
			radius_y = 3.4

	var shadow_center := center + Vector2(1.5, 2.0)
	var shadow_color := Color(0.10, 0.12, 0.08, 0.28)
	var points := PackedVector2Array([
		shadow_center + Vector2(-radius_x, 0),
		shadow_center + Vector2(0, -radius_y),
		shadow_center + Vector2(radius_x, 0),
		shadow_center + Vector2(0, radius_y)
	])
	var base := vertices.size()
	vertices.append_array(points)
	colors.append_array(PackedColorArray([shadow_color, shadow_color, shadow_color, shadow_color]))
	indices.append_array(PackedInt32Array([
		base, base + 1, base + 2,
		base, base + 2, base + 3
	]))

func _build_environment_prop(
	tile_x: int, tile_y: int, center: Vector2,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	var terrain_id := _cached_terrain_id(tile_x, tile_y)
	var stable_hash := posmod(tile_x * 17 + tile_y * 29 + tile_x * tile_y, 997)
	var group := ""
	match terrain_id:
		"forest": group = "forest"
		"mountain": group = "mountain"
		"grass": group = "grass"
		_: return
	var asset_id := _pick_environment_asset(group, stable_hash % 100)
	if asset_id == "grass_tuft":
		return
	var source := Rect2()
	var sprite_size := Vector2(36, 32)
	var vertical_offset := 0.0
	match asset_id:
		"broadleaf_tree":
			source = Rect2(0, 0, 128, 128)
			sprite_size = Vector2(54, 58)
			vertical_offset = 3.0
		"conifer_tree":
			source = Rect2(128, 0, 128, 128)
			sprite_size = Vector2(48, 58)
			vertical_offset = 3.0
		"shrub":
			source = Rect2(256, 0, 128, 128)
			sprite_size = Vector2(38, 34)
		"rock":
			source = Rect2(384, 0, 128, 128)
			sprite_size = Vector2(38, 34)
		"berry_bush":
			source = Rect2(0, 128, 128, 128)
			sprite_size = Vector2(38, 34)
		"boulder_cluster":
			source = Rect2(128, 128, 128, 128)
			sprite_size = Vector2(44, 34)
		"grass_tuft":
			source = Rect2(256, 128, 128, 128)
			sprite_size = Vector2(28, 30)
		_: return
	_sprite_draws.append({
		"source": source,
		"position": center + Vector2(0, vertical_offset),
		"size": sprite_size,
		"tile": Vector2i(tile_x, tile_y),
		"asset_id": asset_id
	})

func _pick_environment_asset(group: String, roll: int) -> String:
	var entries: Array = _environment_assets.get(group, [])
	var cursor := 0
	for entry in entries:
		if not entry is Dictionary:
			continue
		cursor += int(entry.get("weight", 0))
		if roll < cursor:
			return str(entry.get("id", ""))
	return ""

func _append_broadleaf_tree(
	center: Vector2, variant: int,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	var scale_factor := 0.78 + float(variant % 5) * 0.09
	var trunk_height := 10.0 * scale_factor
	_append_quad(center + Vector2(-2.0, -trunk_height), center + Vector2(2.0, -trunk_height),
		center + Vector2(2.0, 1.0), center + Vector2(-2.0, 1.0),
		Color("#65472d"), vertices, colors, indices)
	var crown := center + Vector2(0.0, -trunk_height - 9.0 * scale_factor)
	var radius := 8.0 * scale_factor
	var greens := [Color("#315d32"), Color("#477b3e"), Color("#5b8a45")]
	for i in range(3):
		var offset := Vector2(float(i - 1) * radius * 0.62, float((variant + i) % 3) * 2.0)
		_append_triangle(crown + offset + Vector2(0, -radius),
			crown + offset + Vector2(-radius, radius * 0.45),
			crown + offset + Vector2(radius, radius * 0.45),
			greens[i], vertices, colors, indices)

func _append_conifer_tree(
	center: Vector2, variant: int,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	var scale_factor := 0.8 + float(variant % 4) * 0.1
	var height := 27.0 * scale_factor
	_append_quad(center + Vector2(-1.5, -8), center + Vector2(1.5, -8),
		center + Vector2(1.5, 1), center + Vector2(-1.5, 1),
		Color("#60452b"), vertices, colors, indices)
	for layer in range(3):
		var y := -height + float(layer) * height * 0.28
		var width := (5.0 + float(layer) * 3.2) * scale_factor
		var base_y := y + height * 0.48
		_append_triangle(center + Vector2(0, y),
			center + Vector2(-width, base_y),
			center + Vector2(width, base_y),
			[Color("#244b32"), Color("#32633a"), Color("#3e7440")][layer],
			vertices, colors, indices)

func _append_shrub(
	center: Vector2, variant: int, sparse: bool,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	var width := (7.0 if sparse else 10.0) + float(variant % 4)
	var height := 7.0 + float(variant % 3) * 1.5
	var color := Color("#66864a") if sparse else Color("#416d3b")
	_append_triangle(center + Vector2(0, -height), center + Vector2(-width, 0),
		center + Vector2(width, 0), color, vertices, colors, indices)
	_append_triangle(center + Vector2(0, -height * 0.7), center + Vector2(-width * 0.45, 1),
		center + Vector2(width * 0.45, 1), color.lightened(0.18), vertices, colors, indices)

func _append_berry_bush(
	center: Vector2, variant: int,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	_append_shrub(center, variant, false, vertices, colors, indices)
	for berry in range(3):
		var offset := Vector2(float(berry - 1) * 4.0, -4.0 - float((berry + variant) % 2) * 2.0)
		_append_triangle(center + offset + Vector2(0, -2), center + offset + Vector2(-1.8, 1),
			center + offset + Vector2(1.8, 1), Color("#a94332"), vertices, colors, indices)

func _append_grass_tuft(
	center: Vector2, variant: int,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	for blade in range(3):
		var x := float(blade - 1) * 3.0
		var lean := float(posmod(variant + blade, 3) - 1) * 2.0
		_append_triangle(center + Vector2(x + lean, -8.0 - float(blade % 2) * 2.0),
			center + Vector2(x - 1.0, 0), center + Vector2(x + 2.0, 0),
			[Color("#78934a"), Color("#91a957"), Color("#617d3e")][blade],
			vertices, colors, indices)

func _append_rock(
	center: Vector2,
	variant: int,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var width := 5.0 + float(variant % 4)
	var height := 8.0 + float(posmod(variant * 3, 5))
	var base := center + Vector2(0.0, 1.0)
	var peak := center + Vector2(float(posmod(variant, 3) - 1) * 2.0, -height)
	var left := center + Vector2(-width, -2.0)
	var right := center + Vector2(width, -1.0)
	var highlight := center + Vector2(-width * 0.25, -height * 0.48)

	_append_triangle(peak, left, base, Color("#aaa79a"), vertices, colors, indices)
	_append_triangle(peak, base, right, Color("#77766e"), vertices, colors, indices)
	_append_triangle(
		peak,
		highlight,
		left + Vector2(width * 0.35, -1.0),
		Color("#c2beb0"),
		vertices,
		colors,
		indices
	)

func _append_boulder_cluster(
	center: Vector2, variant: int,
	vertices: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	for rock_index in range(3):
		var offset := Vector2(float(rock_index - 1) * 6.0, float(rock_index % 2) * 2.0)
		var width := 4.0 + float(posmod(variant + rock_index, 3))
		_append_triangle(center + offset + Vector2(0, -7.0 - width),
			center + offset + Vector2(-width, 0), center + offset + Vector2(width, 0),
			Color("#99978b") if rock_index % 2 == 0 else Color("#77766e"),
			vertices, colors, indices)

func _append_triangle(
	a: Vector2,
	b: Vector2,
	c: Vector2,
	color: Color,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var base_index := vertices.size()
	vertices.append_array(PackedVector2Array([a, b, c]))
	colors.append_array(PackedColorArray([color, color, color]))
	indices.append_array(PackedInt32Array([base_index, base_index + 1, base_index + 2]))

func _append_quad(
	a: Vector2,
	b: Vector2,
	c: Vector2,
	d: Vector2,
	color: Color,
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> void:
	var base_index := vertices.size()
	vertices.append_array(PackedVector2Array([a, b, c, d]))
	colors.append_array(PackedColorArray([color, color, color, color]))
	indices.append_array(PackedInt32Array([
		base_index, base_index + 1, base_index + 2,
		base_index, base_index + 2, base_index + 3
	]))

func _create_mesh(
	vertices: PackedVector2Array,
	colors: PackedColorArray,
	indices: PackedInt32Array
) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if vertices.is_empty():
		return mesh

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		arrays,
		[],
		{},
		Mesh.ARRAY_FLAG_USE_2D_VERTICES
	)
	return mesh

## Return the front-most environment sprite under a chunk-local point.
## The sprite rectangle matches the same destination rectangle used by _draw().
## Return the nearest environment sprite under a chunk-local point.
## Expanded bounds compensate for transparent atlas padding and small mobile targets.
func hit_test_environment_object(local_position: Vector2) -> Dictionary:
	var best_result: Dictionary = {}
	var best_distance := INF
	for sprite_data in _sprite_draws:
		var sprite_position: Vector2 = sprite_data["position"]
		var sprite_size: Vector2 = sprite_data["size"]
		var destination := Rect2(
			sprite_position - Vector2(sprite_size.x * 0.5, sprite_size.y),
			sprite_size
		)
		var asset_id := str(sprite_data["asset_id"])
		# Measure from the visual center rather than the atlas rectangle's
		# bottom anchor. This is more reliable for small rock sprites.
		var visual_center := destination.get_center()
		var distance_squared := local_position.distance_squared_to(visual_center)
		var hit_radius := maxf(30.0, sprite_size.length() * 0.72)
		if asset_id == "rock" or asset_id == "boulder_cluster":
			hit_radius = maxf(hit_radius, 42.0)
		if distance_squared > hit_radius * hit_radius:
			continue
		if distance_squared < best_distance:
			best_distance = distance_squared
			best_result = {
				"tile": sprite_data["tile"],
				"object_id": asset_id,
				"hit_distance_squared": distance_squared
			}
	return best_result

func _draw() -> void:
	if _cliff_mesh != null and _cliff_mesh.get_surface_count() > 0:
		draw_mesh(_cliff_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if _tile_mesh != null and _tile_mesh.get_surface_count() > 0:
		draw_mesh(_tile_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if _detail_mesh != null and _detail_mesh.get_surface_count() > 0:
		draw_mesh(_detail_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if _ground_mesh != null and _ground_mesh.get_surface_count() > 0:
		draw_mesh(_ground_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if not _grid_segments.is_empty():
		draw_multiline(_grid_segments, GRID_COLOR, 1.0, true)
	if not _water_segments.is_empty():
		draw_multiline(_water_segments, Color("#91c9d4"), 1.4, true)
	if _shadow_mesh != null and _shadow_mesh.get_surface_count() > 0:
		draw_mesh(_shadow_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	if _prop_mesh != null and _prop_mesh.get_surface_count() > 0:
		draw_mesh(_prop_mesh, null, Transform2D.IDENTITY, Color.WHITE)
	for sprite_data in _sprite_draws:
		var sprite_position: Vector2 = sprite_data["position"]
		var sprite_size: Vector2 = sprite_data["size"]
		var destination := Rect2(sprite_position - Vector2(sprite_size.x * 0.5, sprite_size.y), sprite_size)
		draw_texture_rect_region(NATURAL_ATLAS, destination, sprite_data["source"], Color.WHITE, false, true)
