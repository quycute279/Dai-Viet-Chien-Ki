class_name PauseMenu
extends Control
## In-game Pause Menu modal with Resume, Settings, Restart, and Return to Main Menu.

signal resume_requested
signal settings_requested
signal restart_requested
signal main_menu_requested


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.35, 1.0))
	title.text = "TAM DUNG"
	vbox.add_child(title)
	vbox.add_child(HSeparator.new())

	vbox.add_child(_make_btn("Tiep tuc [Space]", Color(0.35, 0.9, 0.45), func() -> void: resume_requested.emit()))
	vbox.add_child(_make_btn("Cai dat", Color.WHITE, func() -> void: settings_requested.emit()))
	vbox.add_child(_make_btn("Choi lai", Color.WHITE, func() -> void: restart_requested.emit()))
	vbox.add_child(_make_btn("Ve Man hinh chinh", Color(0.9, 0.45, 0.45), func() -> void: main_menu_requested.emit()))


func _make_btn(txt: String, tint: Color, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(300.0, 48.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.modulate = tint
	btn.text = txt
	btn.pressed.connect(cb)
	return btn
