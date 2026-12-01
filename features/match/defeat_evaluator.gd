class_name DefeatEvaluator
extends Node
## Evaluates GDD defeat conditions (King, 6 original camps, <=15% population) during PLAYING.

var _session: GameSession
var _rules: MatchRules
var _world_contract: WorldContract
var _army_contract: ArmyContract
var _king_ids: Dictionary[GameTypes.TeamID, int] = {
	GameTypes.TeamID.TEAM_A: -1,
	GameTypes.TeamID.TEAM_B: -1,
}


func setup(
	p_session: GameSession,
	p_rules: MatchRules,
	p_world_contract: WorldContract,
	p_army_contract: ArmyContract
) -> void:
	_session = p_session
	_rules = p_rules
	_world_contract = p_world_contract
	_army_contract = p_army_contract
	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)


func set_army_contract(p_army_contract: ArmyContract) -> void:
	_army_contract = p_army_contract


func register_king_id(team: GameTypes.TeamID, king_entity_id: int) -> void:
	if GameTypes.is_faction(team):
		_king_ids[team] = king_entity_id


func _process(_delta: float) -> void:
	if _session == null or _session.state != GameTypes.MatchState.PLAYING:
		return
	evaluate()


func evaluate() -> void:
	if _session == null or _rules == null or _world_contract == null or _army_contract == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return

	var defeat_a: GameTypes.MatchEndReason = _check_team_defeat(GameTypes.TeamID.TEAM_A)
	var defeat_b: GameTypes.MatchEndReason = _check_team_defeat(GameTypes.TeamID.TEAM_B)

	if defeat_a == GameTypes.MatchEndReason.NONE and defeat_b == GameTypes.MatchEndReason.NONE:
		return

	if defeat_a != GameTypes.MatchEndReason.NONE and defeat_b == GameTypes.MatchEndReason.NONE:
		_session.finish(GameTypes.TeamID.TEAM_B, defeat_a)
		return
	if defeat_b != GameTypes.MatchEndReason.NONE and defeat_a == GameTypes.MatchEndReason.NONE:
		_session.finish(GameTypes.TeamID.TEAM_A, defeat_b)
		return

	# Simultaneous defeat tie-breaker per finaly.md: higher living/initial ratio wins; tie -> TEAM_A.
	var ratio_a: float = _get_pop_ratio(GameTypes.TeamID.TEAM_A)
	var ratio_b: float = _get_pop_ratio(GameTypes.TeamID.TEAM_B)
	if ratio_b > ratio_a:
		_session.finish(GameTypes.TeamID.TEAM_B, defeat_a)
	else:
		_session.finish(GameTypes.TeamID.TEAM_A, defeat_b)


func _check_team_defeat(team: GameTypes.TeamID) -> GameTypes.MatchEndReason:
	var enemy: GameTypes.TeamID = GameTypes.TeamID.TEAM_B if team == GameTypes.TeamID.TEAM_A else GameTypes.TeamID.TEAM_A

	# 1. King killed or Capital captured
	var king_id: int = _king_ids.get(team, -1)
	if king_id >= 0:
		var king_view: UnitView = _army_contract.get_unit(king_id)
		if king_view == null or not king_view.alive:
			return GameTypes.MatchEndReason.KING_KILLED
	var capitals: Array[BuildingView] = _world_contract.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAPITAL)
	for cap: BuildingView in capitals:
		if cap.original_owner == team and cap.owner == enemy:
			return GameTypes.MatchEndReason.KING_CAPTURED

	# 2. All 6 original camps owned by enemy
	var orig_camps: PackedInt64Array = _world_contract.get_original_camp_ids(team)
	if orig_camps.size() == _rules.camps_per_faction:
		var all_lost: bool = true
		for cid: int in orig_camps:
			var b: BuildingView = _world_contract.get_building(cid)
			if b == null or b.owner != enemy:
				all_lost = false
				break
		if all_lost:
			return GameTypes.MatchEndReason.ALL_ORIGINAL_CAMPS_LOST

	# 3. Living / Initial population <= threshold (15%)
	var init_pop: int = _army_contract.get_initial_population(team)
	var living_pop: int = _army_contract.get_living_population(team)
	if init_pop > 0 and living_pop >= 0:
		if float(living_pop) / float(init_pop) <= _rules.population_defeat_ratio:
			return GameTypes.MatchEndReason.POPULATION_DEPLETED

	return GameTypes.MatchEndReason.NONE


func _get_pop_ratio(team: GameTypes.TeamID) -> float:
	var init_pop: int = _army_contract.get_initial_population(team)
	var living_pop: int = _army_contract.get_living_population(team)
	if init_pop <= 0 or living_pop < 0:
		return 0.0
	return float(living_pop) / float(init_pop)


func _on_session_reset() -> void:
	_king_ids[GameTypes.TeamID.TEAM_A] = -1
	_king_ids[GameTypes.TeamID.TEAM_B] = -1
