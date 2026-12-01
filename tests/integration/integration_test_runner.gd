extends SceneTree
## Headless integration test verifying Phase 1A + 1B + Logistics + Defeat working together.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	await process_frame
	await _run_all()
	print("INTEGRATION: %d checks, %d failures" % [_passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + label)


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/bootstrap/main.tscn") as PackedScene
	_check(packed != null and packed.can_instantiate(), "Load main.tscn")
	var main_scene: Node = packed.instantiate()
	root.add_child(main_scene)
	await process_frame

	var session: GameSession = main_scene.get_node("GameSession") as GameSession
	var match_root: MatchRoot = main_scene.get_node("SystemsRoot/MatchRoot") as MatchRoot
	_check(session != null and match_root != null, "MatchRoot mounted in main.tscn")

	var army_mgr: ArmyManager = match_root.get_node("ArmyManager") as ArmyManager
	var world_mgr: WorldManager = match_root.get_node("WorldManager") as WorldManager
	var defeat_eval: DefeatEvaluator = match_root.get_node("DefeatEvaluator") as DefeatEvaluator
	var fog: FogOfWar = main_scene.get_node("WorldRoot/FogOfWar") as FogOfWar
	_check(army_mgr.get_living_population(GameTypes.TeamID.TEAM_A) == 12, "Team A spawns 11 roster + 1 King = 12")
	_check(army_mgr.get_living_population(GameTypes.TeamID.TEAM_B) == 12, "Team B spawns 11 roster + 1 King = 12")
	_check(world_mgr.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP).size() == 12, "12 camps present")
	_check(fog != null and fog.is_position_visible(Vector2(260.0, 1080.0)), "Team A capital visible under Fog of War")
	_check(fog != null and not fog.is_position_visible(Vector2(3580.0, 1080.0)), "Team B capital hidden under Fog of War")
	var king_b_unit: UnitEntity = army_mgr.get_unit_entity(defeat_eval._king_ids[GameTypes.TeamID.TEAM_B])
	_check(king_b_unit != null and not king_b_unit.visible, "Enemy King hidden under Fog of War")

	session.transition_to(GameTypes.MatchState.PLAYING)
	_check(army_mgr.get_initial_population(GameTypes.TeamID.TEAM_A) == 12, "Initial population frozen at 12")

	# Daily tick triggers logistics upkeep
	var cap_a: BuildingView = world_mgr.query_buildings(GameTypes.TeamID.TEAM_A, GameTypes.BuildingType.CAPITAL)[0]
	var food_before: int = world_mgr.get_stock(cap_a.storage_id, GameTypes.ResourceType.FOOD)
	world_mgr.get_clock().advance(360.0)
	var food_after: int = world_mgr.get_stock(cap_a.storage_id, GameTypes.ResourceType.FOOD)
	_check(food_after != food_before, "Daily tick updates capital food via production + upkeep")

	# Killing King B triggers KING_KILLED defeat
	var king_b_id: int = defeat_eval._king_ids[GameTypes.TeamID.TEAM_B]
	army_mgr.apply_damage(king_b_id, 9999.0)
	defeat_eval.evaluate()
	_check(session.state == GameTypes.MatchState.FINISHED and session.winner == GameTypes.TeamID.TEAM_A and session.end_reason == GameTypes.MatchEndReason.KING_KILLED, "Killing King B wins match for Team A")

	# Reset restores forces
	session.reset()
	await process_frame
	_check(session.state == GameTypes.MatchState.PREPARATION, "Session reset to Preparation")
	_check(army_mgr.get_living_population(GameTypes.TeamID.TEAM_A) == 12, "Reset respawns Team A forces")

	main_scene.queue_free()
	await process_frame
