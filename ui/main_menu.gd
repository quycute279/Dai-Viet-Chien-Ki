class_name MainMenu
extends Control
## Main Menu with Skirmish Setup, Unit Codex, Settings, Credits, and Quit.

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
		art_bg.modulate = Color(1.0, 1.0, 1.0, 0.24)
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
	hbox.add_theme_constant_override("separation", 48)
	margin.add_child(hbox)

	# Left column: Title + Main navigation
	var nav_vbox: VBoxContainer = VBoxContainer.new()
	nav_vbox.custom_minimum_size = Vector2(360.0, 0.0)
	nav_vbox.add_theme_constant_override("separation", 14)
	hbox.add_child(nav_vbox)

	var title: Label = Label.new()
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.35, 1.0))
	title.text = "DAI VIET CHIEN KY"
	nav_vbox.add_child(title)

	var ver: Label = Label.new()
	ver.add_theme_font_size_override("font_size", 15)
	ver.add_theme_color_override("font_color", Color(0.85, 0.78, 0.52, 1.0))
	ver.text = "Prototype by DAN9 | PC & Mobile"
	nav_vbox.add_child(ver)

	nav_vbox.add_child(HSeparator.new())

	nav_vbox.add_child(_make_nav_btn("CHOI NGAY (GIAO TRANH)", Color(0.25, 0.65, 0.38), func() -> void:
		_emit_start()
	))
	nav_vbox.add_child(_make_nav_btn("Thiet lap tran dau", Color.WHITE, func() -> void:
		_show_subpanel(_skirmish_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Cam nang binh chung", Color.WHITE, func() -> void:
		_show_subpanel(_codex_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Cai dat", Color.WHITE, func() -> void:
		_show_subpanel(_settings_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Thong tin & Dieu khien", Color.WHITE, func() -> void:
		_show_subpanel(_credits_panel)
	))
	nav_vbox.add_child(_make_nav_btn("Thoat game", Color(0.85, 0.35, 0.35), func() -> void:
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


func _make_nav_btn(label_txt: String, tint: Color, cb: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(340.0, 54.0)
	btn.add_theme_font_size_override("font_size", 18)
	btn.modulate = tint
	btn.text = label_txt
	btn.pressed.connect(cb)
	return btn


func _show_subpanel(target: PanelContainer) -> void:
	for p: PanelContainer in [_skirmish_panel, _codex_panel, _settings_panel, _credits_panel]:
		p.visible = (p == target)


func _build_skirmish_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "THIET LAP TRAN DAU")

	var team_row: HBoxContainer = HBoxContainer.new()
	team_row.add_theme_constant_override("separation", 16)
	vbox.add_child(team_row)
	var tl: Label = Label.new()
	tl.text = "Phe dieu khien:"
	tl.custom_minimum_size = Vector2(200.0, 0.0)
	team_row.add_child(tl)
	_team_option = OptionButton.new()
	_team_option.add_item("Phe A (Xanh duong - Tay)", GameTypes.TeamID.TEAM_A)
	_team_option.add_item("Phe B (Do - Dong)", GameTypes.TeamID.TEAM_B)
	_team_option.selected = 0 if _settings.player_team == GameTypes.TeamID.TEAM_A else 1
	team_row.add_child(_team_option)

	var diff_row: HBoxContainer = HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 16)
	vbox.add_child(diff_row)
	var dl: Label = Label.new()
	dl.text = "Do kho AI:"
	dl.custom_minimum_size = Vector2(200.0, 0.0)
	diff_row.add_child(dl)
	_diff_option = OptionButton.new()
	_diff_option.add_item("De (4.5s)", 0)
	_diff_option.add_item("Thuong (2.5s)", 1)
	_diff_option.add_item("Kho (1.4s)", 2)
	_diff_option.selected = _settings.ai_difficulty
	diff_row.add_child(_diff_option)

	_ai_check = CheckButton.new()
	_ai_check.button_pressed = true
	_ai_check.text = "Bat AI doi phuong"
	vbox.add_child(_ai_check)

	var info: Label = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.text = "Ban do: 3 Tuyen (3840x2160 px) | 1 Kinh do & 6 Doanh trai moi phe | 1 Ngay = 360 giay.\nDieu kien thang: Ha guc Vua / Chiem Kinh do / Chiem ca 6 Doanh trai goc / Dich con <= 15% quan so."
	vbox.add_child(info)

	var start_btn: Button = _make_nav_btn("BAT DAU TRAN DAU", Color(0.35, 0.9, 0.45), func() -> void:
		_emit_start()
	)
	vbox.add_child(start_btn)
	return panel


func _build_codex_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "CAM NANG BINH CHUNG & DIA HINH")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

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
		var lbl: Label = Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s — HP: %.0f | ATK: %.0f | DEF: %.0f | SPD: %.1fm/s | RNG: %.1fm | Tuyen: %dF / %dM | Duy tri: %dF/ngay" % [
			def.display_name, def.max_health, def.attack, def.defense,
			def.speed_meters_per_second, def.attack_range_meters,
			def.recruitment_food, def.recruitment_materiel, def.daily_food
		]
		list.add_child(lbl)

	list.add_child(HSeparator.new())
	var terrain_lbl: Label = Label.new()
	terrain_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	terrain_lbl.text = "Dia hinh: Dong bang (100% toc do) | Rung ram (giam manh Ky binh/Tuong binh) | Doi nui (giam toc do di chuyen)."
	list.add_child(terrain_lbl)
	return panel


func _build_settings_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "CAI DAT HE THONG")

	vbox.add_child(_make_slider_row("Am luong tong (Master)", _settings.master_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.master_volume = v
	))
	vbox.add_child(_make_slider_row("Nhac nen (BGM)", _settings.bgm_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.bgm_volume = v
	))
	vbox.add_child(_make_slider_row("Hieu ung am thanh (SFX)", _settings.sfx_volume, 0.0, 1.0, 0.05, func(v: float) -> void:
		_settings.sfx_volume = v
	))
	vbox.add_child(_make_slider_row("Toc do Camera", _settings.camera_speed_mult, 0.5, 2.0, 0.1, func(v: float) -> void:
		_settings.camera_speed_mult = v
	))

	var fs_check: CheckButton = CheckButton.new()
	fs_check.button_pressed = _settings.fullscreen
	fs_check.text = "Toan man hinh (Fullscreen - PC)"
	fs_check.toggled.connect(func(on: bool) -> void: _settings.fullscreen = on)
	vbox.add_child(fs_check)

	var mob_check: CheckButton = CheckButton.new()
	mob_check.button_pressed = _settings.show_mobile_controls
	mob_check.text = "Hien nut dieu khien cam ung (Mobile)"
	mob_check.toggled.connect(func(on: bool) -> void: _settings.show_mobile_controls = on)
	vbox.add_child(mob_check)

	vbox.add_child(_make_nav_btn("Luu & Ap dung", Color(0.35, 0.85, 0.45), func() -> void:
		_settings.save_settings()
		_settings.apply_display_settings()
		settings_applied.emit()
	))
	return panel


func _build_credits_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var vbox: VBoxContainer = _wrap_panel(panel, "THONG TIN & HUONG DAN DIEU KHIEN")
	var txt: Label = Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.text = (
		"Dai Viet Chien Ky — RTS 2D\n"
		+ "Engine: Godot 4.7.2 Stable (GL Compatibility)\n\n"
		+ "Dieu khien PC:\n"
		+ "- Chuot trai / Keo hop: Chon don vi (giu Shift de chon them)\n"
		+ "- Chuot phai: Di chuyen hoac Tan cong muc tieu\n"
		+ "- WASD + Cuon chuot: Di chuyen & Zoom camera\n"
		+ "- X: Dung (Stop) | Esc: Huy chon / Mo Menu | Space: Tam dung\n\n"
		+ "Dieu khien Mobile:\n"
		+ "- Dung cum nut Chon / Di chuyen / Tan cong o ben phai\n"
		+ "- Dung D-Pad o ben trai hoac cham vao Minimap de di chuyen camera"
	)
	vbox.add_child(txt)
	return panel


func _wrap_panel(panel: PanelContainer, header_text: String) -> VBoxContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var h: Label = Label.new()
	h.add_theme_font_size_override("font_size", 24)
	h.add_theme_color_override("font_color", Color(0.95, 0.82, 0.35, 1.0))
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
