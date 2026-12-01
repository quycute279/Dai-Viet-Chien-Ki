extends SceneTree
## Headless unit tests for Phase 1B (World & Strategy).

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	await process_frame
	await _run_all()
	print("WORLD_STRATEGY: %d checks, %d failures" % [_passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + label)


func _run_all() -> void:
	var rules: MatchRules = load("res://data/rules/default_match_rules.tres") as MatchRules
	var session: GameSession = GameSession.new()
	var world_root: Node2D = Node2D.new()
	var world_mgr: WorldManager = WorldManager.new()
	var army_adapter: ArmyContractTestAdapter = ArmyContractTestAdapter.new()
	var capture_sys: CaptureSystem = CaptureSystem.new()
	var defeat_eval: DefeatEvaluator = DefeatEvaluator.new()

	root.add_child(session)
	root.add_child(world_root)
	root.add_child(world_mgr)
	root.add_child(army_adapter)
	root.add_child(capture_sys)
	root.add_child(defeat_eval)

	session.initialize(rules)
	world_mgr.setup(session, rules, world_root)
	capture_sys.setup(session, world_mgr, army_adapter)
	defeat_eval.setup(session, rules, world_mgr, army_adapter)

	# 1. Buildings: 2 capitals, 12 camps, 6 original camps per faction
	var caps: Array[BuildingView] = world_mgr.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAPITAL)
	var camps: Array[BuildingView] = world_mgr.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP)
	var orig_a: PackedInt64Array = world_mgr.get_original_camp_ids(GameTypes.TeamID.TEAM_A)
	var orig_b: PackedInt64Array = world_mgr.get_original_camp_ids(GameTypes.TeamID.TEAM_B)
	_check(caps.size() == 2 and camps.size() == 12, "2 capitals and 12 camps spawned")
	_check(orig_a.size() == 6 and orig_b.size() == 6, "6 original camps per faction")

	# 2. Terrain & Navigation
	_check(world_mgr.get_terrain_at(Vector2(-10, 500)) == null, "Outside map returns null terrain")
	_check(not world_mgr.is_navigable(Vector2(-10, 500), GameTypes.UnitType.INFANTRY), "Outside map not navigable")
	_check(world_mgr.find_path(Vector2(260, 1080), Vector2(3580, 1080), GameTypes.UnitType.INFANTRY).size() >= 2, "Valid path across map")

	# 3. Storage & Atomic Transfer
	var cap_a_id: int = caps[0].entity_id if caps[0].owner == GameTypes.TeamID.TEAM_A else caps[1].entity_id
	var camp_a_id: int = orig_a[0]
	var cap_a_sid: int = world_mgr.get_storage_id(cap_a_id)
	var camp_a_sid: int = world_mgr.get_storage_id(camp_a_id)
	var before_cap: int = world_mgr.get_stock(cap_a_sid, GameTypes.ResourceType.FOOD)
	var before_camp: int = world_mgr.get_stock(camp_a_sid, GameTypes.ResourceType.FOOD)
	_check(world_mgr.transfer_resource(cap_a_sid, camp_a_sid, GameTypes.ResourceType.FOOD, 200, GameTypes.TeamID.TEAM_A), "Valid transfer succeeds")
	_check(world_mgr.get_stock(cap_a_sid, GameTypes.ResourceType.FOOD) == before_cap - 200, "Source deducted")
	_check(world_mgr.get_stock(camp_a_sid, GameTypes.ResourceType.FOOD) == before_camp + 200, "Dest credited")
	_check(not world_mgr.transfer_resource(cap_a_sid, camp_a_sid, GameTypes.ResourceType.FOOD, 999999, GameTypes.TeamID.TEAM_A), "Over-capacity/insufficient rejected atomically")
	_check(world_mgr.get_stock(camp_a_sid, GameTypes.ResourceType.FOOD) == before_camp + 200, "Failed transfer leaves stock unchanged")

	# 4. Clock: 359.9 no tick, 360 tick 1, 720 tick 2, reset clears
	var ticks: Array[int] = []
	world_mgr.daily_tick.connect(func(d: int) -> void: ticks.append(d))
	session.transition_to(GameTypes.MatchState.PLAYING)
	world_mgr.get_clock().advance(359.9)
	_check(ticks.is_empty(), "No tick before 360s")
	world_mgr.get_clock().advance(0.2)
	_check(ticks.size() == 1 and ticks[0] == 1, "Tick 1 at 360s")
	world_mgr.get_clock().advance(720.0)
	_check(ticks.size() == 3 and ticks[2] == 3, "Large delta emits all ticks")

	# 5. Capture: supply ignored, contested pauses, 60s completes
	var camp_b_id: int = orig_b[0]
	var camp_b_pos: Vector2 = world_mgr.get_building(camp_b_id).position
	army_adapter.set_mock_unit(1, GameTypes.TeamID.TEAM_A, GameTypes.UnitType.SUPPLY, camp_b_pos)
	capture_sys.step(30.0)
	_check(world_mgr.get_building(camp_b_id).owner == GameTypes.TeamID.TEAM_B, "Supply cannot capture")
	army_adapter.set_mock_unit(2, GameTypes.TeamID.TEAM_A, GameTypes.UnitType.INFANTRY, camp_b_pos)
	capture_sys.step(30.0)
	_check(is_equal_approx(world_mgr.get_building_entity(camp_b_id).capture_progress, 0.5), "30s = 50% capture")
	army_adapter.set_mock_unit(3, GameTypes.TeamID.TEAM_B, GameTypes.UnitType.INFANTRY, camp_b_pos)
	capture_sys.step(30.0)
	_check(world_mgr.get_building_entity(camp_b_id).contested and is_equal_approx(world_mgr.get_building_entity(camp_b_id).capture_progress, 0.5), "Contested pauses capture")
	army_adapter.set_mock_unit(3, GameTypes.TeamID.TEAM_B, GameTypes.UnitType.INFANTRY, camp_b_pos, false)
	capture_sys.step(30.0)
	_check(world_mgr.get_building(camp_b_id).owner == GameTypes.TeamID.TEAM_A, "Capture completes at 60s")
	_check(world_mgr.get_original_camp_ids(GameTypes.TeamID.TEAM_B).has(camp_b_id), "Original owner immutable after capture")

	# 6. Defeat evaluator: 16/100 alive, 15/100 defeated
	army_adapter.set_mock_population(GameTypes.TeamID.TEAM_A, 100, 16)
	army_adapter.set_mock_population(GameTypes.TeamID.TEAM_B, 100, 100)
	defeat_eval.evaluate()
	_check(session.state == GameTypes.MatchState.PLAYING, "16/100 continues playing")
	army_adapter.set_mock_population(GameTypes.TeamID.TEAM_A, 100, 15)
	defeat_eval.evaluate()
	_check(session.state == GameTypes.MatchState.FINISHED and session.winner == GameTypes.TeamID.TEAM_B and session.end_reason == GameTypes.MatchEndReason.POPULATION_DEPLETED, "15/100 triggers population defeat")

	session.reset()
	_check(world_mgr.get_clock().day_index == 0, "Reset clears clock")

	session.queue_free()
	world_root.queue_free()
	world_mgr.queue_free()
	army_adapter.queue_free()
	capture_sys.queue_free()
	defeat_eval.queue_free()
