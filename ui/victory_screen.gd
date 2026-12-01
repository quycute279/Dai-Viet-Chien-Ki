class_name VictoryScreen
extends Control
## Post-match Victory/Defeat modal displaying winner, reason, stats, Replay, and Main Menu buttons.

signal replay_requested
signal main_menu_requested

var _title_label: Label
var _reason_label: Label
var _stats_label: Label


func _ready() -> void:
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
	_title_label.text = "CHIEN THANG!" if player_won else "THAT BAI!"
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.30) if player_won else Color(0.92, 0.35, 0.35))
	_reason_label.text = "Phe thang: %s | Ly do: %s" % [
		"Phe A (Xanh)" if winner == GameTypes.TeamID.TEAM_A else "Phe B (Do)",
		_reason_text(reason),
	]
	_stats_label.text = (
		"Thoi gian: Ngay %d\n"
		+ "Quan so con lai — Phe A: %d | Phe B: %d\n"
		+ "Doanh trai kiem soat — Phe A: %d | Phe B: %d"
	) % [day_index, pop_a, pop_b, camps_a, camps_b]
	visible = true


func _reason_text(reason: GameTypes.MatchEndReason) -> String:
	match reason:
		GameTypes.MatchEndReason.KING_KILLED:
			return "Vua bi tieu diet"
		GameTypes.MatchEndReason.KING_CAPTURED:
			return "Kinh do that thu"
		GameTypes.MatchEndReason.ALL_ORIGINAL_CAMPS_LOST:
			return "Mat toan bo 6 doanh trai goc"
		GameTypes.MatchEndReason.POPULATION_DEPLETED:
			return "Quan so suy kiet (<= 15%)"
	return "Ket thuc"


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(480.0, 0.0)
	center.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 40)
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

	btn_row.add_child(_make_btn("Choi lai", Color(0.35, 0.9, 0.45), func() -> void:
		visible = false
		replay_requested.emit()
	))
	btn_row.add_child(_make_btn("Man hinh chinh", Color.WHITE, func() -> void:
		visible = false
		main_menu_requested.emit()
	))


func _make_btn(txt: String, tint: Color, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(190.0, 50.0)
	btn.add_theme_font_size_override("font_size", 17)
	btn.modulate = tint
	btn.text = txt
	btn.pressed.connect(cb)
	return btn
