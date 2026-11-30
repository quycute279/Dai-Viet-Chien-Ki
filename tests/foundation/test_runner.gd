extends SceneTree
## Native, dependency-free test runner. Exit 0 = all checks passed; 1 = failure.

const ARMY_FIXTURE: Script = preload("res://tests/foundation/fixture_army.gd")
const WORLD_FIXTURE: Script = preload("res://tests/foundation/fixture_world.gd")

var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_types_and_commands()
	_test_definitions()
	_test_rules_and_scale()
	_test_session()
	_test_contracts()
	_test_project_configuration()
	await _test_scenes()
	print("FOUNDATION: %d checks, %d failures" % [_checks, _failures.size()])
	for failure: String in _failures:
		printerr("FAIL: " + failure)
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(description)


func _test_types_and_commands() -> void:
	_check(GameTypes.TeamID.size() == 3 and GameTypes.is_faction(GameTypes.TeamID.TEAM_B), "Two factions and NONE sentinel")
	_check(not GameTypes.is_faction(GameTypes.TeamID.NONE), "NONE is not a faction")
	_check(GameTypes.UnitType.size() == 5, "Five unit types")
	_check(GameTypes.TerrainType.size() == 3, "Three terrains")
	_check(GameTypes.ResourceType.size() == 2, "Two resources")
	_check(GameTypes.BuildingType.size() == 2, "Two building types")
	_check(GameTypes.MatchState.size() == 4, "Four lifecycle states")
	_check(GameTypes.MatchEndReason.size() == 5, "Four terminal reasons plus NONE")
	var command: GameCommand = GameCommand.new()
	_check(not command.is_valid(), "Default payload cannot be issued")
	command.issuing_team = GameTypes.TeamID.TEAM_A
	command.recipient_ids = PackedInt64Array([7, 8])
	command.target_position = Vector2(32.0, 64.0)
	for type: int in GameTypes.CommandType.values():
		command.command_type = type as GameTypes.CommandType
		_check(command.is_valid(), "Command payload: " + GameTypes.CommandType.find_key(type))
	_check(GameTypes.CommandType.size() == 7, "Seven requested commands")
	command.target_entity_id = 42
	_check(command.is_valid(), "Optional target entity accepted")
	command.recipient_ids = PackedInt64Array([7, 7])
	_check(not command.is_valid(), "Duplicate recipients rejected")
	command.recipient_ids = PackedInt64Array([-1])
	_check(not command.is_valid(), "Negative recipients rejected")
	command.recipient_ids = PackedInt64Array([7])
	command.target_position = Vector2(INF, 0.0)
	_check(not command.is_valid(), "Nonfinite position rejected")
	command.target_position = Vector2.ZERO
	command.target_entity_id = -2
	_check(not command.is_valid(), "Invalid optional target sentinel rejected")


func _test_definitions() -> void:
	# GDD II.2 flattened table, transcribed by row. MOR is 100 for all types.
	var names: PackedStringArray = PackedStringArray(["infantry", "cavalry", "elephant", "archer", "supply"])
	var expected: Array[Array] = [
		[120, 18, 16, 3.5, 1.0, 1.5, 100, 8, 100, 50, 2],
		[110, 26, 12, 6.5, 0.9, 2.0, 100, 10, 180, 130, 4],
		[300, 42, 25, 2.8, 0.55, 2.5, 100, 8, 350, 250, 8],
		[80, 24, 8, 3.2, 1.25, 12.0, 100, 14, 120, 100, 2],
		[100, 0, 5, 3.0, 0.0, 0.0, 100, 8, 200, 40, 2],
	]
	var fields: PackedStringArray = PackedStringArray([
		"max_health", "attack", "defense", "speed_meters_per_second", "attacks_per_second",
		"attack_range_meters", "base_morale", "vision_meters", "recruitment_food", "recruitment_materiel", "daily_food",
	])
	for index: int in names.size():
		var definition: UnitDefinition = load("res://data/units/%s.tres" % names[index]) as UnitDefinition
		_check(definition != null, "Load unit " + names[index])
		if definition == null:
			continue
		_check(definition.unit_type == index, "Unit enum " + names[index])
		for field_index: int in fields.size():
			_check(is_equal_approx(float(definition.get(fields[field_index])), float(expected[index][field_index])), "%s.%s" % [names[index], fields[field_index]])
		_check(definition.can_attack == (index != GameTypes.UnitType.SUPPLY), "Noncombat supply / combat flag " + names[index])
	var terrains: PackedStringArray = PackedStringArray(["plains", "forest", "highlands"])
	var movement: Array[Array] = [[1.0, 1.0, 1.0, 1.0, 1.0], [0.85, 0.55, 0.5, 0.8, 0.75], [0.8, 0.4, 0.35, 0.75, 0.65]]
	for index: int in terrains.size():
		var terrain: TerrainDefinition = load("res://data/terrain/%s.tres" % terrains[index]) as TerrainDefinition
		_check(terrain != null, "Load terrain " + terrains[index])
		if terrain == null:
			continue
		_check(terrain.terrain_type == index and terrain.modifiers_are_provisional, "Terrain type and provenance " + terrains[index])
		_check(terrain.movement_multipliers.size() == 5, "Five movement coefficients " + terrains[index])
		for type: int in GameTypes.UnitType.values():
			_check(is_equal_approx(terrain.movement_multiplier(type as GameTypes.UnitType), movement[index][type]), "Terrain coefficient %s/%d" % [terrains[index], type])
	var capital: BuildingDefinition = load("res://data/buildings/capital.tres") as BuildingDefinition
	var camp: BuildingDefinition = load("res://data/buildings/camp.tres") as BuildingDefinition
	_check(capital != null and camp != null, "Both building resources load")
	if capital != null and camp != null:
		_check(capital.building_type == GameTypes.BuildingType.CAPITAL, "Capital enum")
		_check(capital.food_capacity == -1 and capital.materiel_capacity == -1 and not capital.capacity_is_provisional, "Unlimited capital storage")
		_check(capital.proposed_capture_seconds == -1.0, "Capital capture not specified")
		_check(camp.building_type == GameTypes.BuildingType.CAMP, "Camp enum")
		_check(camp.food_capacity == 5000 and camp.materiel_capacity == 5000 and camp.capacity_is_provisional, "Proposed camp capacity")
		_check(camp.proposed_capture_seconds == 60.0, "Proposed capture duration")


func _test_rules_and_scale() -> void:
	var rules: MatchRules = load("res://data/rules/default_match_rules.tres") as MatchRules
	var resources: ResourceRules = load("res://data/resources/default_resource_rules.tres") as ResourceRules
	var scale: WorldScale = load("res://data/rules/default_world_scale.tres") as WorldScale
	_check(rules != null and resources != null and scale != null, "Rule resources load")
	if rules == null or resources == null or scale == null:
		return
	_check(rules.is_valid(), "Default rules valid")
	_check(rules.day_duration_seconds == 360.0, "Day = 360 seconds")
	_check(rules.camps_per_faction == 6 and rules.capitals_per_faction == 1, "Six camps / one capital per faction")
	_check(is_equal_approx(rules.population_defeat_ratio, 0.15), "Inclusive 15 percent defeat threshold configured")
	_check(rules.supply_counts_toward_defeat, "Supply included in defeat population")
	_check(resources.resource_types == [GameTypes.ResourceType.FOOD, GameTypes.ResourceType.MATERIEL], "Resource types")
	_check(resources.wounded_health_ratio == 0.85 and resources.materiel_grace_days == 1, "Wounded threshold and grace period")
	_check(resources.capital_storage_unlimited and resources.location_specific_storage, "Resources stored at individual locations")
	_check(scale.is_valid() and scale.pixels_per_meter == 16.0, "16 pixels per meter default")
	_check(scale.meters_to_pixels(6.5) == 104.0, "Speed conversion to pixels")
	_check(scale.pixels_to_meters(104.0) == 6.5, "Pixel conversion to meters")
	var position: Vector2 = Vector2(-12.5, 42.0)
	_check(scale.world_to_meters(scale.meters_to_world(position)).is_equal_approx(position), "World vector round trip")
	var custom: WorldScale = WorldScale.new()
	custom.pixels_per_meter = 32.0
	_check(custom.meters_to_pixels(2.0) == 64.0, "Scale is configurable")
	custom.pixels_per_meter = 0.0
	_check(not custom.is_valid(), "Zero scale invalid")
	custom.pixels_per_meter = INF
	_check(not custom.is_valid(), "Nonfinite scale invalid")
	var invalid: MatchRules = MatchRules.new()
	invalid.day_duration_seconds = 0.0
	_check(not invalid.is_valid(), "Invalid day rejected")


func _test_session() -> void:
	var session: GameSession = GameSession.new()
	var transitions: Array[Array] = []
	var rejections: Array[Array] = []
	var finishes: Array[Array] = []
	var resets: Array[int] = []
	var initializations: Array[int] = []
	session.state_changed.connect(func(previous: int, current: int) -> void: transitions.append([previous, current]))
	session.transition_rejected.connect(func(previous: int, requested: int) -> void: rejections.append([previous, requested]))
	session.match_finished.connect(func(winner: int, reason: int) -> void: finishes.append([winner, reason]))
	session.session_reset.connect(func() -> void: resets.append(1))
	session.initialized.connect(func() -> void: initializations.append(1))
	_check(not session.transition_to(GameTypes.MatchState.PLAYING), "Cannot start before initialization")
	_check(not session.reset() and not session.initialize(null), "Uninitialized reset and null rules rejected")
	var invalid: MatchRules = MatchRules.new()
	invalid.population_defeat_ratio = 2.0
	_check(not session.initialize(invalid), "Invalid rules rejected")
	_check(session.initialize(MatchRules.new()), "Initialize session")
	_check(initializations.size() == 1 and session.is_initialized, "Initialization signal")
	_check(not session.initialize(MatchRules.new()), "Duplicate initialization rejected")
	_check(session.state == GameTypes.MatchState.PREPARATION, "Initial preparation")
	_check(not session.transition_to(GameTypes.MatchState.PAUSED), "Preparation cannot pause")
	_check(not session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.KING_KILLED), "Preparation cannot finish")
	_check(session.transition_to(GameTypes.MatchState.PLAYING), "Preparation to playing")
	_check(not session.transition_to(GameTypes.MatchState.PLAYING), "Same state rejected")
	_check(session.transition_to(GameTypes.MatchState.PAUSED), "Playing to paused")
	_check(session.transition_to(GameTypes.MatchState.PLAYING), "Paused to playing")
	_check(not session.transition_to(GameTypes.MatchState.PREPARATION), "Use reset instead of backward transition")
	_check(not session.transition_to(GameTypes.MatchState.FINISHED), "Finish requires terminal metadata")
	_check(not session.finish(GameTypes.TeamID.NONE, GameTypes.MatchEndReason.KING_KILLED), "Missing winner rejected")
	_check(not session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.NONE), "Missing end reason rejected")
	_check(session.finish(GameTypes.TeamID.TEAM_B, GameTypes.MatchEndReason.KING_CAPTURED), "Playing can finish")
	_check(session.winner == GameTypes.TeamID.TEAM_B and session.end_reason == GameTypes.MatchEndReason.KING_CAPTURED, "Terminal metadata")
	_check(finishes == [[GameTypes.TeamID.TEAM_B, GameTypes.MatchEndReason.KING_CAPTURED]], "Finish signal metadata")
	_check(not session.transition_to(GameTypes.MatchState.PLAYING), "Finished is terminal")
	_check(not session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.KING_KILLED), "Cannot finish twice")
	_check(session.reset(), "Reset finished session")
	_check(session.state == GameTypes.MatchState.PREPARATION and session.winner == GameTypes.TeamID.NONE and session.end_reason == GameTypes.MatchEndReason.NONE, "Reset clears terminal metadata")
	_check(session.reset() and resets.size() == 2, "Preparation reset still signals")
	session.transition_to(GameTypes.MatchState.PLAYING)
	session.transition_to(GameTypes.MatchState.PAUSED)
	_check(session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.ALL_ORIGINAL_CAMPS_LOST), "Paused can finish")
	_check(transitions.size() == 8 and rejections.size() == 10, "Exact lifecycle signal counts")
	var independent: GameSession = GameSession.new()
	independent.initialize(MatchRules.new())
	_check(independent.state == GameTypes.MatchState.PREPARATION and session.state == GameTypes.MatchState.FINISHED, "Sessions have independent state")
	independent.free()
	session.free()


func _test_contracts() -> void:
	var army: ArmyContract = ARMY_FIXTURE.new() as ArmyContract
	var world: WorldContract = WORLD_FIXTURE.new() as WorldContract
	_check(army.get_unit(7).unit_type == GameTypes.UnitType.SUPPLY and army.get_team(7) == GameTypes.TeamID.TEAM_A, "Typed unit lookup and ownership")
	var detached_unit: UnitView = army.get_unit(7)
	detached_unit.health = 0.0
	_check(army.get_unit(7).health == 100.0, "Unit projection cannot mutate authority")
	_check(army.get_unit(999) == null and army.get_army(999) == null and army.get_team(999) == GameTypes.TeamID.NONE, "Missing army data")
	_check(army.get_living_population(GameTypes.TeamID.TEAM_A) == 1 and army.get_initial_population(GameTypes.TeamID.TEAM_A) == 10, "Population queries include supply")
	_check(army.get_living_population(GameTypes.TeamID.NONE) == -1, "Unknown population is not zero")
	var view: ArmyView = army.get_army(3)
	_check(view.composition[GameTypes.UnitType.SUPPLY] == 1 and view.daily_food_requirement == 2, "Composition and food requirement")
	view.composition[GameTypes.UnitType.SUPPLY] = 0
	_check(army.get_army(3).composition[GameTypes.UnitType.SUPPLY] == 1, "Army projection array is detached")
	_check(army.query_presence(Vector2.ZERO, 16.0, GameTypes.TeamID.NONE) == PackedInt64Array([7]), "Capture can query authoritative presence at boundary")
	_check(army.query_presence(Vector2.ZERO, 15.0, GameTypes.TeamID.NONE).is_empty(), "Presence radius uses pixels")
	_check(army.query_presence(Vector2.ZERO, 20.0, GameTypes.TeamID.TEAM_B).is_empty(), "Presence respects team filter")
	var command: GameCommand = GameCommand.new()
	command.issuing_team = GameTypes.TeamID.TEAM_A
	command.recipient_ids = PackedInt64Array([7])
	_check(army.submit_command(command), "Typed command submission")
	command.recipient_ids[0] = 999
	var accepted: GameCommand = army.get("accepted_command") as GameCommand
	_check(accepted.recipient_ids == PackedInt64Array([7]), "Accepted command owns a payload copy")
	command.recipient_ids = PackedInt64Array([7])
	command.issuing_team = GameTypes.TeamID.TEAM_B
	_check(not army.submit_command(command), "Reject foreign command")
	_check(army.apply_damage(7, 2.0) and not army.apply_damage(7, -1.0), "Typed resolved damage boundary")
	var modifiers: ExternalModifiers = ExternalModifiers.new()
	modifiers.speed_multiplier = 0.8
	_check(army.set_external_modifiers(3, &"logistics", modifiers), "Logistics applies external modifier")
	_check(army.set_external_modifiers(3, &"logistics", null), "Logistics removes modifier by source")
	modifiers.attack_multiplier = NAN
	_check(not modifiers.is_valid() and not army.set_external_modifiers(3, &"invalid", modifiers), "Nonfinite modifier rejected")
	_check(world.get_terrain_at(Vector2.ZERO).movement_multiplier(GameTypes.UnitType.CAVALRY) == 0.55, "Army consumes B-owned terrain")
	_check(world.get_terrain_at(Vector2(999, 999)) == null, "Unknown terrain is null")
	_check(world.get_combat_modifiers(Vector2.ZERO, GameTypes.UnitType.ARCHER).attack_multiplier == 1.0, "No invented numeric combat bonus")
	_check(world.find_path(Vector2.ZERO, Vector2.ONE, GameTypes.UnitType.INFANTRY).is_empty() and not world.is_navigable(Vector2.ZERO, GameTypes.UnitType.INFANTRY), "Missing navigation fails closed")
	_check(world.get_building(999) == null and world.query_buildings(GameTypes.TeamID.TEAM_B, GameTypes.BuildingType.CAMP).is_empty(), "Missing building / owner filter")
	_check(world.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP).size() == 1, "Building query")
	_check(world.get_building(42).owner == GameTypes.TeamID.TEAM_A and world.get_original_camp_ids(GameTypes.TeamID.TEAM_B) == PackedInt64Array([42]), "Original camp ownership survives capture")
	var detached_building: BuildingView = world.get_building(42)
	detached_building.owner = GameTypes.TeamID.NONE
	_check(world.get_building(42).owner == GameTypes.TeamID.TEAM_A, "Building projection cannot mutate ownership")
	_check(world.get_storage_id(42) == 42 and world.get_storage_id(999) == -1, "Entity to storage lookup belongs to B")
	_check(world.get_stock(999, GameTypes.ResourceType.FOOD) == -1, "Unknown storage sentinel")
	_check(world.transfer_resource(42, 43, GameTypes.ResourceType.FOOD, 5, GameTypes.TeamID.TEAM_A), "Location-specific transfer contract")
	_check(world.get_stock(42, GameTypes.ResourceType.FOOD) == 15 and world.get_stock(43, GameTypes.ResourceType.FOOD) == 5, "Transfer conserves resources")
	_check(not world.transfer_resource(42, 43, GameTypes.ResourceType.FOOD, 100, GameTypes.TeamID.TEAM_A), "Insufficient resources rejected")
	_check(world.get_stock(42, GameTypes.ResourceType.FOOD) == 15, "Failed transfer leaves stock unchanged")
	_check(not world.transfer_resource(42, 43, GameTypes.ResourceType.FOOD, 1, GameTypes.TeamID.TEAM_B), "Transfer requires team access")
	var signals: PackedStringArray = PackedStringArray()
	army.unit_died.connect(func(_id: int, _team: int, _army: int) -> void: signals.append("death"))
	world.capture_progress_changed.connect(func(_id: int, _team: int, _progress: float, _contested: bool) -> void: signals.append("capture"))
	world.daily_tick.connect(func(_day: int) -> void: signals.append("day"))
	army.unit_died.emit(7, GameTypes.TeamID.TEAM_A, 3)
	world.capture_progress_changed.emit(42, GameTypes.TeamID.TEAM_A, 0.5, true)
	world.daily_tick.emit(1)
	_check(signals == PackedStringArray(["death", "capture", "day"]), "Typed cross-module signals")
	army.free()
	world.free()


func _test_project_configuration() -> void:
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility", "Compatibility renderer")
	_check(ProjectSettings.get_setting("display/window/size/viewport_width") == 1920 and ProjectSettings.get_setting("display/window/size/viewport_height") == 1080, "1920x1080 reference")
	_check(ProjectSettings.get_setting("display/window/size/resizable"), "Resizable desktop window")
	_check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/bootstrap/main.tscn", "F5 main scene configured")
	var actions: PackedStringArray = PackedStringArray(["select", "context_command", "camera_up", "camera_left", "camera_down", "camera_right", "zoom_in", "zoom_out", "additive_selection", "cancel", "pause", "stop"])
	for action: String in actions:
		_check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(), "Input binding " + action)
	var stop_event: InputEventKey = InputMap.action_get_events("stop")[0] as InputEventKey
	_check(stop_event != null and stop_event.physical_keycode == KEY_X, "Stop X does not conflict with WASD")


func _test_scenes() -> void:
	var paths: PackedStringArray = PackedStringArray([
		"res://scenes/bootstrap/main.tscn",
		"res://tests/army_combat/army_combat_sandbox.tscn",
		"res://tests/world_strategy/world_strategy_sandbox.tscn",
		"res://tests/integration/integration_sandbox.tscn",
	])
	for path: String in paths:
		var packed: PackedScene = load(path) as PackedScene
		_check(packed != null and packed.can_instantiate(), "Load scene " + path)
		if packed == null or not packed.can_instantiate():
			continue
		var scene: Node = packed.instantiate()
		root.add_child(scene)
		await process_frame
		for child: String in ["GameSession", "WorldRoot", "ArmyRoot", "SystemsRoot", "CameraRoot", "UILayer"]:
			_check(scene.has_node(child), "Scene root " + child + " in " + path)
		var session: GameSession = scene.get_node("GameSession") as GameSession
		_check(session.is_initialized and session.state == GameTypes.MatchState.PREPARATION, "Scene initializes session " + path)
		var start: Button = scene.get_node("%Start") as Button
		var pause_button: Button = scene.get_node("%Pause") as Button
		start.pressed.emit()
		_check(session.state == GameTypes.MatchState.PLAYING and start.disabled, "Debug start " + path)
		pause_button.pressed.emit()
		_check(session.state == GameTypes.MatchState.PAUSED and pause_button.text == "Resume [Space]", "Debug pause " + path)
		pause_button.pressed.emit()
		_check(session.state == GameTypes.MatchState.PLAYING, "Debug resume " + path)
		(scene.get_node("%Finish") as Button).pressed.emit()
		_check(session.state == GameTypes.MatchState.FINISHED, "Debug finish " + path)
		(scene.get_node("%Reset") as Button).pressed.emit()
		_check(session.state == GameTypes.MatchState.PREPARATION and not start.disabled, "Debug reset " + path)
		scene.queue_free()
		await process_frame
