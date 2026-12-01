class_name MatchRoot
extends Node
## Full composition root wiring Phase 1A, Phase 1B, Logistics, AI, and professional UI flow.

var _session: GameSession
var _rules: MatchRules
var _world_scale: WorldScale
var _world_root: Node2D
var _army_root: Node2D
var _ui_layer: CanvasLayer
var _camera: Camera2D

var _world_manager: WorldManager
var _army_manager: ArmyManager
var _movement_system: MovementSystem
var _combat_system: CombatSystem
var _selection: SelectionController
var _capture_system: CaptureSystem
var _defeat_evaluator: DefeatEvaluator
var _camera_controller: CameraController
var _logistics_system: LogisticsSystem
var _ai_controller: AIController
var _fog_of_war: FogOfWar
var _audio_manager: AudioManager

var _settings: SettingsStore = SettingsStore.new()
var _hud: MatchHud
var _loading_overlay: LoadingOverlay
var _main_menu: MainMenu
var _pause_menu: PauseMenu
var _victory_screen: VictoryScreen
var _in_main_menu: bool = true
var _catalog: UnitCatalog = UnitCatalog.new()


func _ready() -> void:
	var root: Node = get_parent().get_parent()
	_session = root.get_node("GameSession") as GameSession
	_world_root = root.get_node("WorldRoot") as Node2D
	_army_root = root.get_node("ArmyRoot") as Node2D
	_ui_layer = root.get_node("UILayer") as CanvasLayer
	_camera = root.get_node("CameraRoot/Camera2D") as Camera2D
	_rules = root.get("match_rules") as MatchRules
	_world_scale = root.get("world_scale") as WorldScale

	_settings.load_settings()
	_settings.apply_display_settings()
	if OS.get_name() == "iOS" or OS.get_name() == "Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)

	# Keep DebugPanel accessible for tests/debug toggle, hidden by default in game
	var debug_panel: PanelContainer = _ui_layer.get_node_or_null("DebugPanel") as PanelContainer
	if debug_panel != null:
		debug_panel.offset_left = 16.0
		debug_panel.offset_top = 156.0
		debug_panel.offset_right = 680.0
		debug_panel.offset_bottom = 390.0
		debug_panel.visible = false

	_camera_controller = CameraController.new()
	_camera_controller.name = "CameraController"
	add_child(_camera_controller)
	_camera_controller.setup(_camera)
	_camera_controller.pan_speed = 900.0 * _settings.camera_speed_mult
	_camera_controller.focus_on(Vector2(720.0, 1080.0))

	_world_manager = WorldManager.new()
	_world_manager.name = "WorldManager"
	add_child(_world_manager)
	_world_manager.setup(_session, _rules, _world_root)

	_army_manager = ArmyManager.new()
	_army_manager.name = "ArmyManager"
	add_child(_army_manager)
	_army_manager.setup(_session, _rules, _world_manager, _world_scale, _army_root)

	_movement_system = MovementSystem.new()
	_movement_system.name = "MovementSystem"
	_army_root.add_child(_movement_system)
	_movement_system.setup(_session, _army_manager, _world_manager, _world_scale)

	_combat_system = CombatSystem.new()
	_combat_system.name = "CombatSystem"
	_army_root.add_child(_combat_system)
	_combat_system.setup(_session, _army_manager, _world_manager, _world_scale)

	_selection = SelectionController.new()
	_selection.name = "SelectionController"
	_army_root.add_child(_selection)
	_selection.setup(_session, _army_manager, _camera_controller)

	_capture_system = CaptureSystem.new()
	_capture_system.name = "CaptureSystem"
	add_child(_capture_system)
	_capture_system.setup(_session, _world_manager, _army_manager)

	_defeat_evaluator = DefeatEvaluator.new()
	_defeat_evaluator.name = "DefeatEvaluator"
	add_child(_defeat_evaluator)
	_defeat_evaluator.setup(_session, _rules, _world_manager, _army_manager)

	_logistics_system = LogisticsSystem.new()
	_logistics_system.name = "LogisticsSystem"
	add_child(_logistics_system)
	_logistics_system.setup(_session, _world_manager, _army_manager)

	_ai_controller = AIController.new()
	_ai_controller.name = "AIController"
	add_child(_ai_controller)
	_ai_controller.setup(_session, _world_manager, _army_manager)

	_fog_of_war = FogOfWar.new()
	_fog_of_war.name = "FogOfWar"
	_world_root.add_child(_fog_of_war)
	_fog_of_war.setup(_session, _world_manager, _army_manager, _world_scale, _settings.player_team)

	_setup_ui(debug_panel)

	_audio_manager = AudioManager.new()
	_audio_manager.name = "AudioManager"
	add_child(_audio_manager)
	_audio_manager.apply_settings(_settings)
	_audio_manager.play_bgm("menu")
	_combat_system.set_audio_manager(_audio_manager)
	_selection.set_audio_manager(_audio_manager)

	_session.state_changed.connect(_on_session_state_changed)
	_session.match_finished.connect(_on_match_finished)
	_session.session_reset.connect(_on_session_reset)
	_spawn_initial_forces()
	_fog_of_war.refresh_now()


func _setup_ui(debug_panel: PanelContainer) -> void:
	_hud = MatchHud.new()
	_hud.name = "MatchHud"
	_ui_layer.add_child(_hud)
	_hud.setup(_session, _world_manager, _army_manager, _selection, _camera, _camera_controller, debug_panel, _fog_of_war)
	_hud.set_mobile_controls_visible(_settings.show_mobile_controls)
	_hud.recruit_requested.connect(_on_recruit_requested)
	_hud.ai_toggled.connect(func(on: bool) -> void: _ai_controller.enabled = on)
	_hud.fog_toggled.connect(func(on: bool) -> void:
		_fog_of_war.enabled = on
		if on:
			_fog_of_war.refresh_now()
	)
	_hud.pause_requested.connect(_on_pause_requested)
	_hud.visible = false

	_pause_menu = PauseMenu.new()
	_pause_menu.name = "PauseMenu"
	_ui_layer.add_child(_pause_menu)
	_pause_menu.resume_requested.connect(func() -> void: _session.transition_to(GameTypes.MatchState.PLAYING))
	_pause_menu.settings_requested.connect(func() -> void:
		_pause_menu.visible = false
		_main_menu.open_settings()
	)
	_pause_menu.restart_requested.connect(_restart_match)
	_pause_menu.main_menu_requested.connect(_return_to_main_menu)

	_victory_screen = VictoryScreen.new()
	_victory_screen.name = "VictoryScreen"
	_ui_layer.add_child(_victory_screen)
	_victory_screen.replay_requested.connect(_restart_match)
	_victory_screen.main_menu_requested.connect(_return_to_main_menu)

	_main_menu = MainMenu.new()
	_main_menu.name = "MainMenu"
	_ui_layer.add_child(_main_menu)
	_main_menu.setup(_settings)
	_main_menu.start_match_requested.connect(_on_start_match_requested)
	_main_menu.settings_applied.connect(_on_settings_applied)

	_loading_overlay = LoadingOverlay.new()
	_loading_overlay.name = "LoadingOverlay"
	_ui_layer.add_child(_loading_overlay)
	if DisplayServer.get_name() == "headless":
		_loading_overlay.visible = false
		_main_menu.visible = false
		_in_main_menu = false
		_hud.visible = true
	else:
		_main_menu.visible = false
		_loading_overlay.loading_finished.connect(func() -> void: _main_menu.visible = true)


func _on_start_match_requested(player_team: GameTypes.TeamID, ai_difficulty: int, ai_enabled: bool) -> void:
	_in_main_menu = false
	_selection.controlled_team = player_team
	_fog_of_war.set_player_team(player_team)
	_ai_controller.controlled_team = GameTypes.TeamID.TEAM_B if player_team == GameTypes.TeamID.TEAM_A else GameTypes.TeamID.TEAM_A
	_ai_controller.set_difficulty(ai_difficulty)
	_ai_controller.enabled = ai_enabled
	_hud.set_ai_button_state(ai_enabled)
	_hud.visible = true

	var focus_pos: Vector2 = Vector2(560.0, 1080.0) if player_team == GameTypes.TeamID.TEAM_A else Vector2(3280.0, 1080.0)
	_camera_controller.focus_on(focus_pos)

	if _session.state != GameTypes.MatchState.PREPARATION:
		_session.reset()
		await get_tree().process_frame
	_session.transition_to(GameTypes.MatchState.PLAYING)
	if _audio_manager != null:
		_audio_manager.play_sfx("ui_click", 0.05)
		_audio_manager.play_bgm("battle")


func _on_settings_applied() -> void:
	_camera_controller.pan_speed = 900.0 * _settings.camera_speed_mult
	_hud.set_mobile_controls_visible(_settings.show_mobile_controls)
	if _audio_manager != null:
		_audio_manager.apply_settings(_settings)
	if not _in_main_menu and _session.state == GameTypes.MatchState.PAUSED:
		_main_menu.visible = false
		_pause_menu.visible = true


func _on_pause_requested() -> void:
	if _audio_manager != null:
		_audio_manager.play_sfx("ui_click", 0.05)
	if _session.state == GameTypes.MatchState.PLAYING:
		_session.transition_to(GameTypes.MatchState.PAUSED)
	elif _session.state == GameTypes.MatchState.PAUSED:
		_session.transition_to(GameTypes.MatchState.PLAYING)


func _restart_match() -> void:
	_pause_menu.visible = false
	_victory_screen.visible = false
	_session.reset()
	await get_tree().process_frame
	_session.transition_to(GameTypes.MatchState.PLAYING)
	if _audio_manager != null:
		_audio_manager.play_bgm("battle")


func _return_to_main_menu() -> void:
	_in_main_menu = true
	_pause_menu.visible = false
	_victory_screen.visible = false
	_hud.visible = false
	_session.reset()
	_main_menu.visible = true
	if _audio_manager != null:
		_audio_manager.play_bgm("menu")


func _on_session_state_changed(_previous: GameTypes.MatchState, current: GameTypes.MatchState) -> void:
	if _in_main_menu:
		return
	_pause_menu.visible = (current == GameTypes.MatchState.PAUSED)


func _on_match_finished(winner: GameTypes.TeamID, reason: GameTypes.MatchEndReason) -> void:
	if _in_main_menu:
		return
	var clock: MatchClock = _world_manager.get_clock()
	var day: int = clock.day_index if clock != null else 0
	var pop_a: int = _army_manager.get_living_population(GameTypes.TeamID.TEAM_A)
	var pop_b: int = _army_manager.get_living_population(GameTypes.TeamID.TEAM_B)
	var camps_a: int = _world_manager.query_buildings(GameTypes.TeamID.TEAM_A, GameTypes.BuildingType.CAMP).size()
	var camps_b: int = _world_manager.query_buildings(GameTypes.TeamID.TEAM_B, GameTypes.BuildingType.CAMP).size()
	_victory_screen.show_result(winner, _selection.controlled_team, reason, day, pop_a, pop_b, camps_a, camps_b)
	if _audio_manager != null:
		_audio_manager.play_sfx("victory", 0.5)
		_audio_manager.play_bgm("menu")


func _spawn_initial_forces() -> void:
	var king_a: int = _army_manager.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.INFANTRY, Vector2(260.0, 1080.0), -1, true)
	var king_b: int = _army_manager.spawn_unit(GameTypes.TeamID.TEAM_B, GameTypes.UnitType.INFANTRY, Vector2(3580.0, 1080.0), -1, true)
	_defeat_evaluator.register_king_id(GameTypes.TeamID.TEAM_A, king_a)
	_defeat_evaluator.register_king_id(GameTypes.TeamID.TEAM_B, king_b)

	var army_a: int = _army_manager.create_army(GameTypes.TeamID.TEAM_A)
	var army_b: int = _army_manager.create_army(GameTypes.TeamID.TEAM_B)
	var roster: Array[GameTypes.UnitType] = [
		GameTypes.UnitType.INFANTRY, GameTypes.UnitType.INFANTRY, GameTypes.UnitType.INFANTRY, GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.CAVALRY, GameTypes.UnitType.CAVALRY,
		GameTypes.UnitType.ELEPHANT,
		GameTypes.UnitType.ARCHER, GameTypes.UnitType.ARCHER, GameTypes.UnitType.ARCHER,
		GameTypes.UnitType.SUPPLY,
	]
	for i: int in roster.size():
		var row: int = i % 6
		var col: int = i / 6
		var uid_a: int = _army_manager.spawn_unit(GameTypes.TeamID.TEAM_A, roster[i], Vector2(480.0 + col * 48.0, 960.0 + row * 48.0), army_a)
		var type_b: GameTypes.UnitType = GameTypes.UnitType.CAVALRY if roster[i] == GameTypes.UnitType.ELEPHANT else roster[i]
		var uid_b: int = _army_manager.spawn_unit(GameTypes.TeamID.TEAM_B, type_b, Vector2(3360.0 - col * 48.0, 960.0 + row * 48.0), army_b)
		if roster[i] == GameTypes.UnitType.SUPPLY:
			_world_manager.register_carrier_storage(uid_a, GameTypes.TeamID.TEAM_A, 400)
			_world_manager.register_carrier_storage(uid_b, GameTypes.TeamID.TEAM_B, 400)


func _on_recruit_requested(unit_type: GameTypes.UnitType) -> void:
	if _session.state != GameTypes.MatchState.PLAYING:
		return
	var def: UnitDefinition = _catalog.get_definition(unit_type)
	if def == null:
		return
	var team: GameTypes.TeamID = _selection.controlled_team
	var caps: Array[BuildingView] = _world_manager.query_buildings(team, GameTypes.BuildingType.CAPITAL)
	if caps.is_empty():
		return
	var cap: BuildingView = caps[0]
	var food: int = _world_manager.get_stock(cap.storage_id, GameTypes.ResourceType.FOOD)
	var mat: int = _world_manager.get_stock(cap.storage_id, GameTypes.ResourceType.MATERIEL)
	if food < def.recruitment_food or mat < def.recruitment_materiel:
		return
	if _world_manager.consume_stock(cap.storage_id, GameTypes.ResourceType.FOOD, def.recruitment_food):
		_world_manager.consume_stock(cap.storage_id, GameTypes.ResourceType.MATERIEL, def.recruitment_materiel)
		var offset_x: float = 85.0 if team == GameTypes.TeamID.TEAM_A else -85.0
		var uid: int = _army_manager.spawn_unit(team, unit_type, cap.position + Vector2(offset_x, randf_range(-80.0, 80.0)))
		if unit_type == GameTypes.UnitType.SUPPLY:
			_world_manager.register_carrier_storage(uid, team, 400)


func _on_session_reset() -> void:
	await get_tree().process_frame
	_spawn_initial_forces()
