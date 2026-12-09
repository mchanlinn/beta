extends Control

const BG := Color("#100b08")
const PANEL := Color("#35120e")
const GOLD := Color("#e9bd55")
const CREAM := Color("#f0dfbd")

func _ready() -> void:
	_build_menu()

func _build_menu() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 420)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = GOLD
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 26
	style.content_margin_right = 26
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var title := _label("BURMA", 42, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := _label("— LAST KINGS —", 21, CREAM)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	var tagline := _label("HISTORICAL REAL-TIME STRATEGY", 11, GOLD)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tagline)
	var separator := HSeparator.new()
	column.add_child(separator)

	_add_button(column, "SINGLE PLAYER", _on_start)
	_add_button(column, "SETTINGS", _on_settings)
	_add_button(column, "ABOUT", _on_about)

	var footer := _label("FOUNDATION BUILD • P0", 10, CREAM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(footer)

func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _add_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_color_override("font_color", CREAM)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#6f1a12")
	normal.border_color = GOLD
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#8f291b")
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(callback)
	parent.add_child(button)

func _on_start() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "P0 FOUNDATION"
	dialog.dialog_text = "The game foundation is being built. Gameplay begins in a later milestone."
	add_child(dialog)
	dialog.popup_centered()

func _on_settings() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "SETTINGS"
	dialog.dialog_text = "Settings will be implemented in a later milestone."
	add_child(dialog)
	dialog.popup_centered()

func _on_about() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "ABOUT"
	dialog.dialog_text = "BURMA: LAST KINGS\nHistorical isometric real-time strategy."
	add_child(dialog)
	dialog.popup_centered()
