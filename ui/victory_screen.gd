class_name VictoryScreen
extends Control
## Post-match Victory/Defeat modal styled with Dai Viet 9-slice art and accented Vietnamese text.

signal replay_requested
signal main_menu_requested

var _title_label: Label
var _reason_label: Label
var _stats_label: Label


func _ready() -> void:
	theme = UiThemeBuilder.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func show_result(
	winner: GameTypes.TeamID,
	player_team: GameTypes.TeamID,
	reason: GameTypes.MatchEndReason,
	day_index: int,
	pop_a: int,
	pop_b: int,
	camps_a: int,
	camps_b: int
) -> void:
	var player_won: bool = (winner == player_team)
	_title_label.text = "KHẢI HOÀN CHIẾN THẮNG!" if player_won else "THẤT THỦ CHIẾN TRƯỜNG!"
	_title_label.add_theme_color_override("font_color", UiThemeBuilder.OCHRE if player_won else Color(0.92, 0.35, 0.32))
	_reason_label.text = "Phe thắng: %s | Nguyên nhân: %s" % [
		"Phe Đại Việt (Xanh)" if winner == GameTypes.TeamID.TEAM_A else "Phe Đối Phương (Đỏ)",
		_reason_text(reason),
	]
	_stats_label.text = (
		"Thời gian giao chiến: Ngày %d\n"
		+ "Quân số còn lại — Phe A: %d | Phe B: %d\n"
		+ "Doanh trại kiểm soát — Phe A: %d | Phe B: %d"
	) % [day_index, pop_a, pop_b, camps_a, camps_b]
	visible = true


func _reason_text(reason: GameTypes.MatchEndReason) -> String:
	match reason:
		GameTypes.MatchEndReason.KING_KILLED:
			return "Chủ tướng / Vua bị hạ gục"
		GameTypes.MatchEndReason.KING_CAPTURED:
			return "Kinh đô thất thủ"
		GameTypes.MatchEndReason.ALL_ORIGINAL_CAMPS_LOST:
			return "Mất toàn bộ 6 doanh trại gốc"
		GameTypes.MatchEndReason.POPULATION_DEPLETED:
			return "Quân số suy kiệt (<= 15%)"
	return "Kết thúc trận đấu"


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 34)
	vbox.add_child(_title_label)

	_reason_label = Label.new()
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason_label.add_theme_font_size_override("font_size", 18)
	vbox.add_child(_reason_label)

	vbox.add_child(HSeparator.new())

	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_stats_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	btn_row.add_child(_make_btn("Đánh lại", true, func() -> void:
		visible = false
		replay_requested.emit()
	))
	btn_row.add_child(_make_btn("Màn hình chính", false, func() -> void:
		visible = false
		main_menu_requested.emit()
	))


func _make_btn(txt: String, is_primary: bool, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(210.0, 54.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.text = txt
	if is_primary:
		UiThemeBuilder.apply_primary_button(btn)
	btn.pressed.connect(cb)
	return btn
