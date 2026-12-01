class_name MainMenu
extends Control
## Main Menu styled with Dai Viet hand-painted 9-slice UI art and full Vietnamese typography.

signal start_match_requested(player_team: GameTypes.TeamID, ai_difficulty: int, ai_enabled: bool)
signal settings_applied

var _settings: SettingsStore
var _catalog: UnitCatalog = UnitCatalog.new()

var _sub_panel_host: Control
var _skirmish_panel: PanelContainer
var _settings_panel: PanelContainer
var _codex_panel: PanelContainer
var _credits_panel: PanelContainer

var _team_option: OptionButton
var _diff_option: OptionButton
var _ai_check: CheckButton


func setup(p_settings: SettingsStore) -> void:
	_settings = p_settings
	theme = UiThemeBuilder.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.08, 0.09, 0.94)
	add_child(backdrop)

	var key_tex: Texture2D = load("res://assets/branding/splash_screen.png") as Texture2D
	if key_tex != null:
		var art_bg: TextureRect = TextureRect.new()
		art_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art_bg.texture = key_tex
		art_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_bg.modulate = Color(1.0, 1.0, 1.0, 0.28)
		add_child(art_bg)

	var side_pad: int = 120 if (OS.get_name() == "iOS" or OS.get_name() == "Android") else 64
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", side_pad)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_right", side_pad)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 40)
	margin.add_child(hbox)

	# Left column: Title + Main navigation
	var nav_vbox: VBoxContainer = VBoxContainer.new()
	nav_vbox.custom_minimum_size = Vector2(360.0, 0.0)
	nav_vbox.add_theme_constant_override("separation", 12)
	hbox.add_child(nav_vbox)

	var title: Label = Label.new()
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", UiThemeBuilder.OCHRE)
	var bold_f: Font = UiThemeBuilder.get_bold_font()
	if bold_f != null:
		title.add_theme_font_override("font", bold_f)
	title.text = "ĐẠI VIỆT CHIẾN KÍ"
	nav_vbox.add_child(title)

	var ver: Label = Label.new()
	ver.add_theme_font_size_override("font_size", 15)
	ver.add_theme_color_override("font_color", UiThemeBuilder.IVORY)
	ver.text = "Prototype by DAN9 | PC & Mobile"
	nav_vbox.add_child(ver)

	nav_vbox.add_child(HSeparator.new())

	nav_vbox.add_child(_make_nav_btn("CHƠI NGAY (GIAO TRANH)", true, func() -> void:
		_emit_start()
	))
	nav_vbox.add_child(_make_nav_btn("Thiết lập trận đấu", false, func() -> void:
		_show_subpanel(_skirmish_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Cẩm nang binh chủng", false, func() -> void:
		_show_subpanel(_codex_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Cài đặt hệ thống", false, func() -> void:
		_show_subpanel(_settings_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Thông tin & Điều khiển", false, func() -> void:
		_show_subpanel(_credits_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Thoát trò chơi", false, func() -> void:
		get_tree().quit()
	))

	# Right column: Sub-panels
	_sub_panel_host = Control.new()
	_sub_panel_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_panel_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_child(_sub_panel_host)

	_skirmish_panel = _build_skirmish_panel()
	_codex_panel = _build_codex_panel()
	_settings_panel = _build_settings_panel()
	_credits_panel = _build_credits_panel()

	for p: PanelContainer in [_skirmish_panel, _codex_panel, _settings_panel, _credits_panel]:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_sub_panel_host.add_child(p)

	_show_subpanel(_skirmish_panel)


func open_settings() -> void:
	visible = true
	_show_subpanel(_settings_panel)


func _make_nav_btn(label_txt: String, is_primary: bool, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(340.0, 58.0)
	btn.add_theme_font_size_override("font_size", 18)
	btn.text = label_txt
	if is_primary:
		UiThemeBuilder.apply_primary_button(btn)
	btn.pressed.connect(cb)
	return btn


func _show_subpanel(target: PanelContainer) -> void:
	for p: PanelContainer in [_skirmish_panel, _codex_panel, _settings_panel, _credits_panel]:
		p.visible = (p == target)


func _build_skirmish_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "THIẾT LẬP TRẬN ĐẤU")

	var team_row: HBoxContainer = HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 16)
	vbox.add_child(team_row)
	var tl: Label = Label.new()
	tl.text = "Phe điều khiển:"
	tl.custom_minimum_size = Vector2(200.0, 0.0)
	team_row.add_child(tl)
	_team_option = OptionButton.new()
	_team_option.custom_minimum_size = Vector2(300.0, 40.0)
	_team_option.add_item("Phe Đại Việt (Xanh - Tây)", GameTypes.TeamID.TEAM_A)
	_team_option.add_item("Phe Đối Phương (Đỏ - Đông)", GameTypes.TeamID.TEAM_B)
	_team_option.selected = 0 if _settings.player_team == GameTypes.TeamID.TEAM_A else 1
	team_row.add_child(_team_option)

	var diff_row: HBoxContainer = HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 16)
	vbox.add_child(diff_row)
	var dl: Label = Label.new()
	dl.text = "Độ khó AI:"
	dl.custom_minimum_size = Vector2(200.0, 0.0)
	diff_row.add_child(dl)
	_diff_option = OptionButton.new()
	_diff_option.custom_minimum_size = Vector2(300.0, 40.0)
	_diff_option.add_item("Dễ (nhịp 4.5s)", 0)
	_diff_option.add_item("Thường (nhịp 2.5s)", 1)
	_diff_option.add_item("Khó (nhịp 1.4s)", 2)
	_diff_option.selected = _settings.ai_difficulty
	diff_row.add_child(_diff_option)

	_ai_check = CheckButton.new()
	_ai_check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_ai_check.custom_minimum_size = Vector2(380.0, 40.0)
	_ai_check.button_pressed = true
	_ai_check.text = "Bật AI điều khiển đối phương"
	vbox.add_child(_ai_check)

	var info: Label = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "Bản đồ: 3 Tuyến (3840×2160 px) | 1 Kinh đô & 6 Doanh trại mỗi phe | 1 Ngày = 360 giây.\nĐiều kiện thắng: Hạ gục Vua / Chiếm Kinh đô / Chiếm cả 6 Doanh trại gốc / Địch còn <= 15% quân số."
	vbox.add_child(info)

	var start_btn: Button = _make_nav_btn("BẮT ĐẦU XUẤT QUÂN", true, func() -> void:
		_emit_start()
	)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	start_btn.custom_minimum_size = Vector2(380.0, 58.0)
	vbox.add_child(start_btn)
	return panel


func _build_codex_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "CẨM NANG BINH CHỦNG & ĐỊA HÌNH")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	var vn_titles: Dictionary = {
		GameTypes.UnitType.INFANTRY: "Bộ binh (Lính giáo khiên mây)",
		GameTypes.UnitType.CAVALRY: "Kỵ binh (Kỵ chiến cơ động)",
		GameTypes.UnitType.ELEPHANT: "Tượng binh (Voi chiến phá trận)",
		GameTypes.UnitType.ARCHER: "Cung thủ (Xạ thủ cung nỏ)",
		GameTypes.UnitType.SUPPLY: "Tiếp vận (Xe đẩy lương nhu)",
	}
	var bold_f: Font = UiThemeBuilder.get_bold_font()

	for utype: GameTypes.UnitType in [
		GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.CAVALRY,
		GameTypes.UnitType.ELEPHANT,
		GameTypes.UnitType.ARCHER,
		GameTypes.UnitType.SUPPLY,
	]:
		var def: UnitDefinition = _catalog.get_definition(utype)
		if def == null:
			continue
		var card: VBoxContainer = VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 3)
		list.add_child(card)

		var name_lbl: Label = Label.new()
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", UiThemeBuilder.OCHRE)
		if bold_f != null:
			name_lbl.add_theme_font_override("font", bold_f)
		name_lbl.text = "• %s" % vn_titles.get(utype, def.display_name)
		card.add_child(name_lbl)

		var stat_lbl: Label = Label.new()
		stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_lbl.add_theme_font_size_override("font_size", 15)
		stat_lbl.text = "   Sinh lực: %.0f  |  Công: %.0f  |  Thủ: %.0f  |  Tốc: %.1fm/s  |  Tầm: %.1fm  |  Tuyển: %d Lương / %d Nhu  |  Tiêu hao: %d/ngày" % [
			def.max_health, def.attack, def.defense,
			def.speed_meters_per_second, def.attack_range_meters,
			def.recruitment_food, def.recruitment_materiel, def.daily_food
		]
		card.add_child(stat_lbl)

	list.add_child(HSeparator.new())
	var terrain_lbl: Label = Label.new()
	terrain_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	terrain_lbl.add_theme_font_size_override("font_size", 15)
	terrain_lbl.text = "Địa hình: Đồng bằng (100% tốc độ) | Rừng rậm (ẩn quân trừ Tượng binh, giảm tốc Kỵ/Tượng) | Đồi núi (+25% tầm nhìn, giảm tốc cơ động)."
	list.add_child(terrain_lbl)
	return panel


func _build_settings_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "CÀI ĐẶT HỆ THỐNG")

	vbox.add_child(_make_slider_row("Âm lượng tổng (Master)", _settings.master_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.master_volume = v
	))
	vbox.add_child(_make_slider_row("Nhạc nền (BGM)", _settings.bgm_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.bgm_volume = v
	))
	vbox.add_child(_make_slider_row("Hiệu ứng âm thanh (SFX)", _settings.sfx_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.sfx_volume = v
	))
	vbox.add_child(_make_slider_row("Tốc độ trượt Camera", _settings.camera_speed_mult, 0.5, 2.0, 0.1, func(v: float) -> void:
		_settings.camera_speed_mult = v
	))

	var fs_check: CheckButton = CheckButton.new()
	fs_check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fs_check.custom_minimum_size = Vector2(380.0, 40.0)
	fs_check.button_pressed = _settings.fullscreen
	fs_check.text = "Toàn màn hình (Fullscreen - PC)"
	fs_check.toggled.connect(func(on: bool) -> void: _settings.fullscreen = on)
	vbox.add_child(fs_check)

	var mob_check: CheckButton = CheckButton.new()
	mob_check.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mob_check.custom_minimum_size = Vector2(380.0, 40.0)
	mob_check.button_pressed = _settings.show_mobile_controls
	mob_check.text = "Hiện thanh nút cảm ứng (Mobile)"
	mob_check.toggled.connect(func(on: bool) -> void: _settings.show_mobile_controls = on)
	vbox.add_child(mob_check)

	var save_btn: Button = _make_nav_btn("Lưu & Áp dụng", true, func() -> void:
		_settings.save_settings()
		_settings.apply_display_settings()
		settings_applied.emit()
	)
	save_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	save_btn.custom_minimum_size = Vector2(340.0, 58.0)
	vbox.add_child(save_btn)
	return panel


func _build_credits_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "THÔNG TIN & HƯỚNG DẪN ĐIỀU KHIỂN")
	var txt: Label = Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.text = (
		"Đại Việt Chiến Kí — RTS 2D (Prototype by DAN9)\n"
		+ "Engine: Godot 4.7.2 Stable (GL Compatibility)\n\n"
		+ "Điều khiển PC:\n"
		+ "• Chuột trái / Kéo hộp: Chọn đơn vị (giữ Shift để chọn thêm)\n"
		+ "• Chuột phải: Di chuyển hoặc Tấn công mục tiêu\n"
		+ "• WASD + Cuộn chuột: Di chuyển & Zoom camera\n"
		+ "• X: Dừng (Stop) | Esc: Bỏ chọn | Space: Tạm dừng\n\n"
		+ "Điều khiển Điện thoại:\n"
		+ "• Kéo 1 ngón: Lia bản đồ | Chụm 2 ngón: Phóng to / Thu nhỏ\n"
		+ "• Bấm nút 'Khoanh chọn': Vẽ vòng chọn quân tự do như Paint\n"
		+ "• Chạm nhanh 2 lần lên bản đồ / quân địch: Đưa quân tới hoặc Tấn công"
	)
	vbox.add_child(txt)
	return panel


func _wrap_panel(panel: PanelContainer, header_text: String) -> VBoxContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var h: Label = Label.new()
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", UiThemeBuilder.OCHRE)
	var bold_f: Font = UiThemeBuilder.get_bold_font()
	if bold_f != null:
		h.add_theme_font_override("font", bold_f)
	h.text = header_text
	vbox.add_child(h)
	vbox.add_child(HSeparator.new())
	return vbox


func _make_slider_row(label_text: String, initial: float, min_v: float, max_v: float, step_v: float, on_changed: Callable) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl: Label = Label.new()
	lbl.custom_minimum_size = Vector2(240.0, 0.0)
	lbl.text = label_text
	row.add_child(lbl)

	var slider: HSlider = HSlider.new()
	slider.custom_minimum_size = Vector2(220.0, 28.0)
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = initial
	slider.value_changed.connect(on_changed)
	row.add_child(slider)
	return row


func _emit_start() -> void:
	var team_id: GameTypes.TeamID = _team_option.get_selected_id() as GameTypes.TeamID
	var diff: int = _diff_option.get_selected_id()
	var ai_on: bool = _ai_check.button_pressed
	_settings.player_team = team_id
	_settings.ai_difficulty = diff
	_settings.save_settings()
	visible = false
	start_match_requested.emit(team_id, diff, ai_on)
