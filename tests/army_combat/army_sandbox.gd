extends "res://scenes/bootstrap/bootstrap.gd"
## TEST ONLY composition root. Keeps foundation lifecycle controls and F5 independence.

@export_range(5, 250, 5) var units_per_team: int = 10
@export var combat_tuning: ArmyCombatTuning
var simulation: ArmySimulation
var selection: ArmySelection
var world: ArmySandboxWorld
var enemy: ArmySandboxEnemyController
var mock_building: ArmyMockDamageable
var _camera: Camera2D
var _preset: OptionButton
var _scenario: OptionButton
var _scenario_index: int = 0
var _definitions: Array[UnitDefinition] = []
var _status: Label
var _display_tick: float = 0.0


func _ready() -> void:
	super._ready()
	world = ArmySandboxWorld.new()
	$WorldRoot.add_child(world)
	simulation = ArmySimulation.new()
	$SystemsRoot.add_child(simulation)
	if combat_tuning == null:
		combat_tuning = ArmyCombatTuning.new()
	if not simulation.initialize(world, session, world_scale, combat_tuning):
		push_error("Army sandbox initialization failed")
		return
	for type: String in ["infantry", "cavalry", "elephant", "archer", "supply"]:
		_definitions.append(load("res://data/units/%s.tres" % type) as UnitDefinition)
	selection = ArmySelection.new()
	$ArmyRoot.add_child(selection)
	selection.initialize(simulation, GameTypes.TeamID.TEAM_A)
	var presentation: BattlefieldPresentation = BattlefieldPresentation.new()
	$ArmyRoot.add_child(presentation)
	presentation.initialize(simulation, selection)
	enemy = ArmySandboxEnemyController.new()
	$SystemsRoot.add_child(enemy)
	enemy.initialize(simulation, session)
	_camera = $CameraRoot/Camera2D
	_camera.position = Vector2(1200, 720)
	_camera.zoom = Vector2.ONE * 0.8
	_build_ui()
	session.session_reset.connect(_spawn_roster)
	_spawn_roster()
	queue_redraw()


func _build_ui() -> void:
	# Retain the named foundation controls for regression tests and lifecycle exercises.
	var debug: PanelContainer = $UILayer/DebugPanel
	debug.offset_left = 24
	debug.offset_top = 20
	debug.offset_right = 1470
	debug.offset_bottom = 130
	configuration_label.hide()
	description_label.hide()
	title_label.text = "DAI VIET CHIEN KI  /  ARMY COMBAT LAB"
	title_label.add_theme_font_size_override("font_size", 22)
	state_label.add_theme_font_size_override("font_size", 16)
	var content: VBoxContainer = title_label.get_parent() as VBoxContainer
	content.add_theme_constant_override("separation", 5)
	var row: HBoxContainer = start_button.get_parent() as HBoxContainer
	row.add_theme_constant_override("separation", 6)
	_preset = OptionButton.new()
	_preset.focus_mode = Control.FOCUS_NONE
	for count: int in [10, 50, 100, 250]:
		_preset.add_item("%d v %d" % [count, count], count)
	row.add_child(_preset)
	_scenario = OptionButton.new()
	_scenario.focus_mode = Control.FOCUS_NONE
	for text: String in ["Mixed armies", "Infantry duel", "Cavalry vs archers", "Elephant charge", "Forest", "Narrow passage", "Ammo depletion", "Low morale"]:
		_scenario.add_item(text)
	row.add_child(_scenario)
	_button(row, "Load preset", _load_preset)
	_button(row, "Enemy engage", enemy.engage)
	var panel: ArmyPanel = ArmyPanel.new()
	$UILayer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -385
	panel.offset_right = -24
	panel.offset_top = 20
	panel.initialize(simulation, selection)
	var debug_panel: PanelContainer = PanelContainer.new()
	$UILayer.add_child(debug_panel)
	debug_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	debug_panel.offset_left = 24
	debug_panel.offset_right = 1430
	debug_panel.offset_top = -95
	debug_panel.offset_bottom = -20
	var column: VBoxContainer = VBoxContainer.new()
	debug_panel.add_child(column)
	var actions: HBoxContainer = HBoxContainer.new()
	column.add_child(actions)
	_button(actions, "Select all blue", func() -> void: selection.select_units(simulation.get_unit_ids(GameTypes.TeamID.TEAM_A)))
	_button(actions, "Mock: ammo +30", _replenish)
	_button(actions, "Mock: morale -30", _lower_morale)
	_button(actions, "Mock: starvation", func() -> void: _penalty(true))
	_button(actions, "Mock: restore supply", func() -> void: _penalty(false))
	_button(actions, "Mock: heal +30", _heal)
	_button(actions, "Center camera", func() -> void: _camera.position = Vector2(1200, 720); _camera.zoom = Vector2.ONE * 0.8)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 14)
	column.add_child(_status)


func _button(parent: Node, text: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)


func _load_preset() -> void:
	units_per_team = _preset.get_selected_id()
	_scenario_index = _scenario.selected
	session.reset()


func _spawn_roster() -> void:
	world.navigation_enabled = true
	world.terrain_override = null
	if _scenario_index == 4:
		world.terrain_override = load("res://data/terrain/forest.tres") as TerrainDefinition
	var left: Vector2 = Vector2(400, 720)
	var right: Vector2 = Vector2(1850, 720)
	if _scenario_index == 5:
		left.x = 850
		right.x = 1550
	for team: GameTypes.TeamID in [GameTypes.TeamID.TEAM_A, GameTypes.TeamID.TEAM_B]:
		var ids: PackedInt64Array = PackedInt64Array()
		var points: PackedVector2Array = FormationLayout.destinations(units_per_team, left if team == GameTypes.TeamID.TEAM_A else right, 16, 26.0)
		for index: int in units_per_team:
			var type: int = index % 5
			match _scenario_index:
				1: type = GameTypes.UnitType.INFANTRY
				2: type = GameTypes.UnitType.CAVALRY if team == GameTypes.TeamID.TEAM_A else GameTypes.UnitType.ARCHER
				3: type = GameTypes.UnitType.ELEPHANT if team == GameTypes.TeamID.TEAM_A else GameTypes.UnitType.INFANTRY
				6: type = GameTypes.UnitType.ARCHER
			var id: int = simulation.spawn_unit(_definitions[type], team, points[index])
			if id >= 0:
				ids.append(id)
		var army_id: int = simulation.create_army(team, "Blue Vanguard" if team == GameTypes.TeamID.TEAM_A else "Red Vanguard", ids)
		if _scenario_index == 7 and team == GameTypes.TeamID.TEAM_A:
			simulation.set_army_morale_penalty(army_id, &"mock_low_morale", -75.0)
		if _scenario_index == 6:
			# Test-only setup through explicit API; runtime definitions remain unchanged.
			for id: int in ids:
				simulation.set_initial_ammunition(id, 2)
	mock_building = ArmyMockDamageable.new()
	mock_building.position = Vector2(1800, 880)
	simulation.register_damageable(mock_building)
	queue_redraw()


func _replenish() -> void:
	for id: int in selection.selected_ids:
		simulation.replenish_ammunition(id, 30)


func _lower_morale() -> void:
	for id: int in selection.selected_ids:
		simulation.change_morale(id, -30.0)


func _penalty(enabled: bool) -> void:
	var armies: Dictionary[int, bool] = {}
	for id: int in selection.selected_ids:
		var unit: UnitView = simulation.get_unit(id)
		if unit != null and unit.army_id >= 0:
			armies[unit.army_id] = true
	for id: int in armies:
		var modifier: ExternalModifiers = ExternalModifiers.new()
		modifier.attack_multiplier = 0.7
		modifier.speed_multiplier = 0.8
		simulation.set_external_modifiers(id, &"mock_starvation", modifier if enabled else null)
		simulation.set_army_morale_penalty(id, &"mock_starvation", -25.0 if enabled else 0.0)
		simulation.set_army_morale_penalty(id, &"mock_low_morale", 0.0)


func _heal() -> void:
	for id: int in selection.selected_ids:
		simulation.heal_unit(id, 30.0)


func _process(delta: float) -> void:
	if _camera == null:
		return
	var direction: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	_camera.position += direction * delta * 600.0 / _camera.zoom.x
	_camera.position = _camera.position.clamp(Vector2(-300, -200), Vector2(2700, 1640))
	_display_tick -= delta
	if _display_tick <= 0.0:
		_display_tick = 0.25
		var counters: Dictionary[StringName, int] = simulation.get_diagnostics()
		_status.text = "TEST WORLD | dark blocks = obstacles, green = forest, brown = highlands | FPS %d | Units %d | Paths %d | Hits %d | Mock building HP %.0f" % [Engine.get_frames_per_second(), counters[&"units"], counters[&"path_requests"], counters[&"hits"], mock_building.health]
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if _camera == null:
		return
	if event.is_action_pressed("zoom_in"):
		_camera.zoom = Vector2.ONE * minf(2.2, _camera.zoom.x * 1.12)
	elif event.is_action_pressed("zoom_out"):
		_camera.zoom = Vector2.ONE * maxf(0.35, _camera.zoom.x / 1.12)


func _draw() -> void:
	if world == null:
		return
	draw_rect(world.bounds, Color("233d39"))
	for x: int in range(0, 2400, 80):
		draw_line(Vector2(x, 0), Vector2(x, 1440), Color(0.4, 0.6, 0.5, 0.08))
	for y: int in range(0, 1440, 80):
		draw_line(Vector2(0, y), Vector2(2400, y), Color(0.4, 0.6, 0.5, 0.08))
	draw_rect(world.forest, Color("305742"))
	draw_rect(world.highlands, Color("60564a"))
	for obstacle: Rect2 in world.obstacles:
		draw_rect(obstacle, Color("172928"))
		draw_rect(obstacle, Color("728276"), false, 2.0)
	if mock_building != null and mock_building.is_alive():
		draw_rect(Rect2(mock_building.position - Vector2(24, 24), Vector2(48, 48)), Color("b77661"))
		draw_rect(Rect2(mock_building.position + Vector2(-24, -32), Vector2(48 * mock_building.health / 500.0, 4)), Color("e7c68c"))
