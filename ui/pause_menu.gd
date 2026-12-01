class_name PauseMenu
extends Control
## In-game Pause Menu styled with Dai Viet 9-slice art and accented Vietnamese labels.

signal resume_requested
signal settings_requested
signal restart_requested
signal main_menu_requested


func _ready() -> void:
	theme = UiThemeBuilder.get_theme()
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
	panel.custom_minimum_size = Vector2(400.0, 0.0)
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UiThemeBuilder.OCHRE)
	title.text = "TẠM DỪNG TRẬN ĐẤU"
	vbox.add_child(title)
	vbox.add_child(HSeparator.new())

	vbox.add_child(_make_btn("Tiếp tục chiến đấu [Space]", true, func() -> void: resume_requested.emit()))
	vbox.add_child(_make_btn("Cài đặt hệ thống", false, func() -> void: settings_requested.emit()))
	vbox.add_child(_make_btn("Đánh lại trận này", false, func() -> void: restart_requested.emit()))
	vbox.add_child(_make_btn("Về Màn hình chính", false, func() -> void: main_menu_requested.emit()))


func _make_btn(txt: String, is_primary: bool, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(320.0, 54.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.text = txt
	if is_primary:
		UiThemeBuilder.apply_primary_button(btn)
	btn.pressed.connect(cb)
	return btn
