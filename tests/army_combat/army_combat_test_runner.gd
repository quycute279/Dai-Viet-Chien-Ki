extends SceneTree
## Headless unit tests for Phase 1A (Army & Combat).

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	await process_frame
	await _run_all()
	print("ARMY_COMBAT: %d checks, %d failures" % [_passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + label)


func _run_all() -> void:
	var rules: MatchRules = load("res://data/rules/default_match_rules.tres") as MatchRules
	var scale: WorldScale = load("res://data/rules/default_world_scale.tres") as WorldScale
	var session: GameSession = GameSession.new()
	var world: WorldContractTestAdapter = WorldContractTestAdapter.new()
	var units_root: Node2D = Node2D.new()
	var army_mgr: ArmyManager = ArmyManager.new()
	var movement: MovementSystem = MovementSystem.new()
	var combat: CombatSystem = CombatSystem.new()

	root.add_child(session)
	root.add_child(world)
	root.add_child(units_root)
	root.add_child(army_mgr)
	root.add_child(movement)
	root.add_child(combat)

	session.initialize(rules)
	army_mgr.setup(session, rules, world, scale, units_root)
	movement.setup(session, army_mgr, world, scale)
	combat.setup(session, army_mgr, world, scale)

	# 1. Spawn 5 unit types and verify initial/living population
	var army_a: int = army_mgr.create_army(GameTypes.TeamID.TEAM_A)
	var army_b: int = army_mgr.create_army(GameTypes.TeamID.TEAM_B)
	var inf_a: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.INFANTRY, Vector2(500, 500), army_a)
	var cav_a: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.CAVALRY, Vector2(520, 500), army_a)
	var ele_a: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.ELEPHANT, Vector2(540, 500), army_a)
	var arc_a: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.ARCHER, Vector2(560, 500), army_a)
	var sup_a: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.SUPPLY, Vector2(580, 500), army_a)
	var inf_b: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_B, GameTypes.UnitType.INFANTRY, Vector2(900, 500), army_b)

	_check(army_mgr.get_initial_population(GameTypes.TeamID.TEAM_A) == -1, "Initial pop -1 before Playing")
	_check(army_mgr.get_living_population(GameTypes.TeamID.TEAM_A) == 5, "Living pop counts all 5 units incl supply")
	var av: ArmyView = army_mgr.get_army(army_a)
	_check(av != null and av.member_ids.size() == 5 and av.daily_food_requirement == 18, "ArmyView composition & daily food (2+4+8+2+2=18)")

	# 2. Transition to PLAYING freezes initial_population
	session.transition_to(GameTypes.MatchState.PLAYING)
	_check(army_mgr.get_initial_population(GameTypes.TeamID.TEAM_A) == 5, "Initial pop frozen on Playing")

	# 3. Command validation & atomic rejection
	var bad_cmd: GameCommand = GameCommand.new()
	bad_cmd.command_type = GameTypes.CommandType.MOVE
	bad_cmd.issuing_team = GameTypes.TeamID.TEAM_A
	bad_cmd.recipient_ids = PackedInt64Array([inf_a, inf_b])
	bad_cmd.target_position = Vector2(700, 500)
	_check(not army_mgr.submit_command(bad_cmd), "Reject mixed-team command atomically")
	_check(army_mgr.get_unit_entity(inf_a).order_state == UnitEntity.OrderState.IDLE, "First unit unaffected on rejected command")

	var move_cmd: GameCommand = GameCommand.new()
	move_cmd.command_type = GameTypes.CommandType.MOVE
	move_cmd.issuing_team = GameTypes.TeamID.TEAM_A
	move_cmd.recipient_ids = PackedInt64Array([cav_a])
	move_cmd.target_position = Vector2(700, 500)
	_check(army_mgr.submit_command(move_cmd), "Accept valid MOVE command")
	movement._physics_process(0.5)
	_check(army_mgr.get_unit(cav_a).position.x > 520.0, "Cavalry moves along path during Playing")

	# 4. Movement speed differs by terrain (plains vs highlands)
	var fast_pos: float = army_mgr.get_unit(cav_a).position.x
	var cav_high: int = army_mgr.spawn_unit(GameTypes.TeamID.TEAM_A, GameTypes.UnitType.CAVALRY, Vector2(520, 800), army_a)
	var move_high: GameCommand = GameCommand.new()
	move_high.command_type = GameTypes.CommandType.MOVE
	move_high.issuing_team = GameTypes.TeamID.TEAM_A
	move_high.recipient_ids = PackedInt64Array([cav_high])
	move_high.target_position = Vector2(700, 800)
	army_mgr.submit_command(move_high)
	movement._physics_process(0.5)
	_check((army_mgr.get_unit(cav_high).position.x - 520.0) < (fast_pos - 520.0), "Cavalry slower on highlands than plains")

	# 5. Combat & death signal emitted once
	var death_count: Array[int] = [0]
	army_mgr.unit_died.connect(func(_id: int, _t: GameTypes.TeamID, _a: int) -> void: death_count[0] += 1)
	_check(army_mgr.apply_damage(inf_b, 999.0, ele_a), "Apply lethal damage")
	_check(not army_mgr.apply_damage(inf_b, 10.0, ele_a), "Reject damage on dead unit")
	_check(death_count[0] == 1, "unit_died emitted exactly once")
	_check(army_mgr.get_living_population(GameTypes.TeamID.TEAM_B) == 0, "Living pop updated on death")
	_check(army_mgr.get_initial_population(GameTypes.TeamID.TEAM_B) == 1, "Initial pop unchanged after death")

	# 6. Supply never attacks
	_check(not army_mgr.get_unit_entity(sup_a).definition.can_attack, "Supply cannot attack")
	_check(army_mgr.get_unit(ele_a) != null and army_mgr.get_unit(arc_a) != null, "Detached views valid")

	# 7. Reset clears all units & baselines
	session.reset()
	_check(army_mgr.get_unit(inf_a) == null and army_mgr.get_living_population(GameTypes.TeamID.TEAM_A) == 0, "Reset clears units")
	_check(army_mgr.get_initial_population(GameTypes.TeamID.TEAM_A) == -1, "Reset clears initial baseline")

	session.queue_free()
	world.queue_free()
	units_root.queue_free()
	army_mgr.queue_free()
	movement.queue_free()
	combat.queue_free()
