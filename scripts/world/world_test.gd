extends Node2D
## P1 map test scene: diamond map, visible chunk rendering and camera controls.

const MAP_WIDTH := 220
const MAP_HEIGHT := 220
const CHUNK_SIZE := 16
const TILE_SIZE := Vector2(64.0, 32.0)

const MIN_ZOOM := 0.45
const MAX_ZOOM := 2.2
const ZOOM_STEP := 0.12

var camera: Camera2D
var chunk_manager: Node2D
var _mouse_dragging := false
var _touch_dragging := false

func _ready() -> void:
	_build_world()
	_build_hud()
	_clamp_camera()

func _build_world() -> void:
	chunk_manager = Node2D.new()
	chunk_manager.name = "ChunkManager"
	chunk_manager.set_script(load("res://scripts/world/map_chunk_manager.gd"))
	chunk_manager.set("map_width", MAP_WIDTH)
	chunk_manager.set("map_height", MAP_HEIGHT)
	chunk_manager.set("chunk_size", CHUNK_SIZE)
	chunk_manager.set("tile_size", TILE_SIZE)
	add_child(chunk_manager)

	camera = Camera2D.new()
	camera.name = "WorldCamera"
	camera.position = Vector2.ZERO
	camera.zoom = Vector2.ONE
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	chunk_manager.call("set_camera", camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.045, 0.88)
	style.border_color = Color("#d5ad55")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)

	var info := Label.new()
	info.text = "P1 • ISOMETRIC MAP 220 × 220\nDrag: Move  |  Wheel / Pinch: Zoom"
	info.add_theme_color_override("font_color", Color("#f3dfb5"))
	info.add_theme_font_size_override("font_size", 13)
	panel.add_child(info)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_change_zoom(ZOOM_STEP)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_change_zoom(-ZOOM_STEP)
	elif event is InputEventMouseMotion and _mouse_dragging:
		camera.position -= event.relative / camera.zoom
		_clamp_camera()
	elif event is InputEventScreenTouch:
		_touch_dragging = event.pressed
	elif event is InputEventScreenDrag and _touch_dragging:
		camera.position -= event.relative / camera.zoom
		_clamp_camera()
	elif event is InputEventMagnifyGesture:
		camera.zoom *= event.factor
		camera.zoom = camera.zoom.clamp(Vector2(MIN_ZOOM, MIN_ZOOM), Vector2(MAX_ZOOM, MAX_ZOOM))
		_clamp_camera()

func _change_zoom(amount: float) -> void:
	var next_zoom := clampf(camera.zoom.x + amount, MIN_ZOOM, MAX_ZOOM)
	camera.zoom = Vector2(next_zoom, next_zoom)
	_clamp_camera()

func _clamp_camera() -> void:
	if not is_instance_valid(camera):
		return
	var half_width := MAP_WIDTH * TILE_SIZE.x * 0.5
	var half_height := MAP_HEIGHT * TILE_SIZE.y * 0.5
	var view_half := get_viewport_rect().size / camera.zoom * 0.5
	var inset := view_half.x / half_width + view_half.y / half_height
	var allowed_radius := maxf(0.0, 1.0 - inset)
	var normalized_radius := absf(camera.position.x) / half_width + absf(camera.position.y) / half_height
	if normalized_radius > allowed_radius and normalized_radius > 0.0:
		camera.position *= allowed_radius / normalized_radius
