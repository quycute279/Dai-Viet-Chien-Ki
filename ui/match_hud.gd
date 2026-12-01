class_name MatchHud
extends Control
## Responsive PC + Mobile HUD with Minimap, Inspector, Touch Controls, Camera D-Pad, and Recruitment.

signal recruit_requested(unit_type: GameTypes.UnitType)
signal ai_toggled(enabled: bool)
signal fog_toggled(enabled: bool)
signal pause_requested

var _session: GameSession
var _world_manager: WorldManager
var _army_manager: ArmyManager
var _selection: SelectionController
var _camera: Camera2D
var _camera_controller: CameraController
var _debug_panel: PanelContainer
var _fog_of_war: FogOfWar
var _catalog: UnitCatalog = UnitCatalog.new()

var _status_label: Label
var _food_label: Label
var _mat_label: Label
var _selection_label: Label
var _ai_button: Button
var _fog_button: Button
var _mode_buttons: Dictionary[SelectionController.TouchMode, Button] = {}
var _additive_button: Button
var _right_panel: PanelContainer
var _minimap: MinimapWidget


func setup(
	p_session: GameSession,
	p_world_manager: WorldManager,
	p_army_manager: ArmyManager,
	p_selection: SelectionController,
	p_camera: Camera2D = null,
	p_camera_controller: CameraController = null,
	p_debug_panel: PanelContainer = null,
	p_fog_of_war: FogOfWar = null
) -> void:
	_session = p_session
	_world_manager = p_world_manager
	_army_manager = p_army_manager
	_selection = p_selection
	_camera = p_camera
	_camera_controller = p_camera_controller
	_debug_panel = p_debug_panel
	_fog_of_war = p_fog_of_war
	theme = UiThemeBuilder.get_theme()
	_build_ui()
	if _selection != null and not _selection.touch_mode_changed.is_connected(_on_touch_mode_changed):
		_selection.touch_mode_changed.connect(_on_touch_mode_changed)
	_refresh_mode_buttons()


func set_mobile_controls_visible(show_controls: bool) -> void:
	if _right_panel != null:
		_right_panel.visible = show_controls


func set_ai_button_state(enabled: bool) -> void:
	if _ai_button != null:
		_ai_button.text = "AI: BẬT" if enabled else "AI: TẮT"


func _compute_safe_insets() -> Dictionary:
	var left: float = 0.0
	var right: float = 0.0
	var top: float = 0.0
	var bottom: float = 0.0
	var is_mobile: bool = (OS.get_name() == "iOS" or OS.get_name() == "Android")
	if is_mobile and DisplayServer.get_name() != "headless":
		var win_size: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var vp_size: Vector2 = get_viewport_rect().size
		if win_size.x > 0 and win_size.y > 0 and vp_size.x > 0.0 and vp_size.y > 0.0:
			var sx: float = vp_size.x / float(win_size.x)
			var sy: float = vp_size.y / float(win_size.y)
			left = maxf(0.0, float(safe.position.x) * sx)
			top = maxf(0.0, float(safe.position.y) * sy)
			right = maxf(0.0, float(win_size.x - safe.end.x) * sx)
			bottom = maxf(0.0, float(win_size.y - safe.end.y) * sy)
		left = maxf(left, 76.0)
		right = maxf(right, 76.0)
		bottom = maxf(bottom, 22.0)
	return {"left": left, "right": right, "top": top, "bottom": bottom}


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe: Dictionary = _compute_safe_insets()
	var sl: float = safe["left"]
	var sr: float = safe["right"]
	var st: float = safe["top"]
	var sb: float = safe["bottom"]

	# Top-left Minimap (leave room for 22px wooden/gold outer frame)
	_minimap = MinimapWidget.new()
	_minimap.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_minimap.offset_left = 32.0 + sl
	_minimap.offset_top = 30.0 + st
	_minimap.offset_right = 272.0 + sl
	_minimap.offset_bottom = 165.0 + st
	add_child(_minimap)
	_minimap.setup(_world_manager, _army_manager, _camera, _camera_controller, _fog_of_war)

	# Top-right status bar
	var top_panel: PanelContainer = PanelContainer.new()
	UiThemeBuilder.apply_hud_panel(top_panel)
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.offset_left = -1020.0 - sr
	top_panel.offset_top = 12.0 + st
	top_panel.offset_right = -12.0 - sr
	top_panel.offset_bottom = 72.0 + st
	add_child(top_panel)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 8)
	top_panel.add_child(top_hbox)

	var food_icon: TextureRect = _make_icon("res://assets/runtime/icons/icon_resource_food_v001.png", 26.0)
	top_hbox.add_child(food_icon)
	_food_label = Label.new()
	_food_label.add_theme_font_size_override("font_size", 15)
	_food_label.add_theme_color_override("font_color", UiThemeBuilder.OCHRE)
	_food_label.text = "0"
	top_hbox.add_child(_food_label)

	var mat_icon: TextureRect = _make_icon("res://assets/runtime/icons/icon_resource_materiel_v001.png", 26.0)
	top_hbox.add_child(mat_icon)
	_mat_label = Label.new()
	_mat_label.add_theme_font_size_override("font_size", 15)
	_mat_label.add_theme_color_override("font_color", UiThemeBuilder.IVORY)
	_mat_label.text = "0"
	top_hbox.add_child(_mat_label)

	top_hbox.add_child(VSeparator.new())

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 15)
	top_hbox.add_child(_status_label)

	_ai_button = _make_button("AI: BẬT", Vector2(92.0, 38.0), _on_ai_pressed)
	top_hbox.add_child(_ai_button)

	_fog_button = _make_button("Sương: BẬT", Vector2(106.0, 38.0), _on_fog_pressed)
	top_hbox.add_child(_fog_button)

	top_hbox.add_child(_make_button("Tạm dừng", Vector2(98.0, 38.0), func() -> void:
		pause_requested.emit()
	))

	if _debug_panel != null:
		top_hbox.add_child(_make_button("Debug", Vector2(80.0, 38.0), func() -> void:
			_debug_panel.visible = not _debug_panel.visible
		))

	# Mobile Right-side Touch Action Bar (No D-Pad needed: 1-finger drag pans map!)
	_right_panel = PanelContainer.new()
	UiThemeBuilder.apply_hud_panel(_right_panel)
	_right_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_right_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_right_panel.offset_left = -192.0 - sr
	_right_panel.offset_top = -195.0
	_right_panel.offset_right = -12.0 - sr
	_right_panel.offset_bottom = 195.0
	add_child(_right_panel)

	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 6)
	_right_panel.add_child(right_vbox)

	var btn_smart: Button = _make_button("Lia bản đồ", Vector2(158.0, 40.0), func() -> void:
		if _selection != null: _selection.set_touch_mode(SelectionController.TouchMode.SMART)
	)
	var btn_lasso: Button = _make_button("Khoanh chọn", Vector2(158.0, 42.0), func() -> void:
		if _selection != null: _selection.set_touch_mode(SelectionController.TouchMode.LASSO)
	, "res://assets/runtime/icons/icon_cmd_lasso_v001.png")
	var btn_move: Button = _make_button("Hành quân", Vector2(158.0, 40.0), func() -> void:
		if _selection != null: _selection.set_touch_mode(SelectionController.TouchMode.MOVE)
	, "res://assets/runtime/icons/icon_cmd_move_v001.png")
	var btn_attack: Button = _make_button("Tấn công", Vector2(158.0, 40.0), func() -> void:
		if _selection != null: _selection.set_touch_mode(SelectionController.TouchMode.ATTACK)
	, "res://assets/runtime/icons/icon_cmd_attack_v001.png")
	_mode_buttons[SelectionController.TouchMode.SMART] = btn_smart
	_mode_buttons[SelectionController.TouchMode.LASSO] = btn_lasso
	_mode_buttons[SelectionController.TouchMode.MOVE] = btn_move
	_mode_buttons[SelectionController.TouchMode.ATTACK] = btn_attack
	right_vbox.add_child(btn_smart)
	right_vbox.add_child(btn_lasso)
	right_vbox.add_child(btn_move)
	right_vbox.add_child(btn_attack)

	_additive_button = _make_button("Cộng dồn: TẮT", Vector2(152.0, 40.0), _on_additive_pressed)
	right_vbox.add_child(_additive_button)

	right_vbox.add_child(_make_button("Chọn tất cả", Vector2(152.0, 40.0), func() -> void:
		if _selection != null: _selection.select_all_controlled()
	))
	right_vbox.add_child(_make_button("Bỏ chọn", Vector2(152.0, 40.0), func() -> void:
		if _selection != null: _selection.clear_selection()
	))

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	right_vbox.add_child(nav_row)
	nav_row.add_child(_make_button("Về đô", Vector2(66.0, 38.0), func() -> void:
		if _camera_controller != null and _selection != null:
			var home_pos: Vector2 = Vector2(960.0, 1080.0) if _selection.controlled_team == GameTypes.TeamID.TEAM_A else Vector2(2880.0, 1080.0)
			_camera_controller.focus_on(home_pos)
	))
	nav_row.add_child(_make_button("+", Vector2(40.0, 38.0), func() -> void:
		if _camera_controller != null: _camera_controller.zoom_by(0.15)
	))
	nav_row.add_child(_make_button("-", Vector2(40.0, 38.0), func() -> void:
		if _camera_controller != null: _camera_controller.zoom_by(-0.15)
	))

	# Bottom command & recruitment bar
	var bottom_panel: PanelContainer = PanelContainer.new()
	UiThemeBuilder.apply_hud_panel(bottom_panel)
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 12.0 + sl
	bottom_panel.offset_top = -76.0 - sb
	bottom_panel.offset_right = -12.0 - sr
	bottom_panel.offset_bottom = -10.0 - sb
	add_child(bottom_panel)

	var bottom_hbox: HBoxContainer = HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 8)
	bottom_panel.add_child(bottom_hbox)

	_selection_label = Label.new()
	_selection_label.custom_minimum_size = Vector2(215.0, 0.0)
	_selection_label.add_theme_font_size_override("font_size", 14)
	_selection_label.text = "Chưa chọn đơn vị"
	bottom_hbox.add_child(_selection_label)

	for pair: Array in [
		["Giữ vị trí", GameTypes.CommandType.HOLD],
		["Rút lui", GameTypes.CommandType.RETREAT],
		["Dừng [X]", GameTypes.CommandType.STOP],
	]:
		var cmd_type: GameTypes.CommandType = pair[1]
		bottom_hbox.add_child(_make_button(pair[0], Vector2(102.0, 42.0), func() -> void:
			if _selection != null:
				var home_x: float = 260.0 if _selection.controlled_team == GameTypes.TeamID.TEAM_A else 3580.0
				var target: Vector2 = Vector2(home_x, 1080.0) if cmd_type == GameTypes.CommandType.RETREAT else Vector2.ZERO
				_selection.issue_order_to_selection(cmd_type, target)
		))

	bottom_hbox.add_child(VSeparator.new())

	var vn_names: Dictionary = {
		GameTypes.UnitType.INFANTRY: "Bộ binh",
		GameTypes.UnitType.CAVALRY: "Kỵ binh",
		GameTypes.UnitType.ELEPHANT: "Tượng binh",
		GameTypes.UnitType.ARCHER: "Cung thủ",
		GameTypes.UnitType.SUPPLY: "Tiếp vận",
	}
	for utype: GameTypes.UnitType in [
		GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.CAVALRY,
		GameTypes.UnitType.ELEPHANT,
		GameTypes.UnitType.ARCHER,
		GameTypes.UnitType.SUPPLY,
	]:
		var def: UnitDefinition = _catalog.get_definition(utype)
		var uname: String = vn_names.get(utype, def.display_name if def != null else "Quân")
		var label_txt: String = "+ %s (%dL/%dN)" % [uname, def.recruitment_food, def.recruitment_materiel] if def != null else "+ " + uname
		bottom_hbox.add_child(_make_button(label_txt, Vector2(158.0, 42.0), func() -> void:
			recruit_requested.emit(utype)
		))


func _make_icon(tex_path: String, px: float) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = load(tex_path) as Texture2D
	return tr


func _make_button(text_str: String, min_size: Vector2, callback: Callable, icon_path: String = "") -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", 14)
	btn.text = text_str
	if not icon_path.is_empty():
		var tex: Texture2D = load(icon_path) as Texture2D
		if tex != null:
			btn.icon = tex
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 20)
			btn.add_theme_constant_override("h_separation", 6)
	UiThemeBuilder.apply_hud_button(btn, false)
	btn.pressed.connect(callback)
	return btn


func _process(_delta: float) -> void:
	if _status_label == null or _world_manager == null or _army_manager == null:
		return
	var clock: MatchClock = _world_manager.get_clock()
	var day: int = clock.day_index if clock != null else 0
	var pct: int = int(roundf(clock.get_day_progress() * 100.0)) if clock != null else 0

	var p_team: GameTypes.TeamID = _selection.controlled_team if _selection != null else GameTypes.TeamID.TEAM_A
	var caps: Array[BuildingView] = _world_manager.query_buildings(p_team, GameTypes.BuildingType.CAPITAL)
	var food: int = _world_manager.get_stock(caps[0].storage_id, GameTypes.ResourceType.FOOD) if not caps.is_empty() else 0
	var mat: int = _world_manager.get_stock(caps[0].storage_id, GameTypes.ResourceType.MATERIEL) if not caps.is_empty() else 0

	var pop_a: int = _army_manager.get_living_population(GameTypes.TeamID.TEAM_A)
	var pop_b: int = _army_manager.get_living_population(GameTypes.TeamID.TEAM_B)
	var camps_a: int = _world_manager.query_buildings(GameTypes.TeamID.TEAM_A, GameTypes.BuildingType.CAMP).size()
	var camps_b: int = _world_manager.query_buildings(GameTypes.TeamID.TEAM_B, GameTypes.BuildingType.CAMP).size()

	if _food_label != null:
		_food_label.text = str(food)
	if _mat_label != null:
		_mat_label.text = str(mat)
	_status_label.text = "Ngày %d (%d%%) | Quân A:%d B:%d | Trại A:%d B:%d" % [
		day, pct, pop_a, pop_b, camps_a, camps_b
	]

	if _selection != null and _selection_label != null:
		var sel_ids: PackedInt64Array = _selection.get_selected_ids()
		if sel_ids.is_empty():
			_selection_label.text = "Chưa chọn đơn vị"
		elif sel_ids.size() == 1:
			var u: UnitEntity = _army_manager.get_unit_entity(sel_ids[0])
			if u != null and u.definition != null:
				var k_tag: String = " [VUA]" if u.is_king else ""
				_selection_label.text = "%s%s | HP %.0f/%.0f | Công %.0f" % [
					u.definition.display_name, k_tag, u.health, u.max_health, u.definition.attack
				]
		else:
			_selection_label.text = "Đã chọn: %d đơn vị" % sel_ids.size()


func _on_touch_mode_changed(_mode: SelectionController.TouchMode) -> void:
	_refresh_mode_buttons()


func _refresh_mode_buttons() -> void:
	if _selection == null:
		return
	for mode: SelectionController.TouchMode in _mode_buttons.keys():
		var btn: Button = _mode_buttons[mode]
		UiThemeBuilder.apply_hud_button(btn, _selection.touch_mode == mode)


func _on_additive_pressed() -> void:
	if _selection == null:
		return
	var next_val: bool = not _selection.additive_mode
	_selection.set_additive_mode(next_val)
	_additive_button.text = "Cộng dồn: BẬT" if next_val else "Cộng dồn: TẮT"
	UiThemeBuilder.apply_hud_button(_additive_button, next_val)


func _on_ai_pressed() -> void:
	var next_on: bool = _ai_button.text != "AI: BẬT"
	_ai_button.text = "AI: BẬT" if next_on else "AI: TẮT"
	ai_toggled.emit(next_on)


func _on_fog_pressed() -> void:
	var next_on: bool = _fog_button.text != "Sương: BẬT"
	_fog_button.text = "Sương: BẬT" if next_on else "Sương: TẮT"
	fog_toggled.emit(next_on)
