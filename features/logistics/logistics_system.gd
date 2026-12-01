class_name LogisticsSystem
extends Node
## Handles daily food consumption on daily_tick and starvation modifiers via contracts.

const STARVATION_SOURCE: StringName = &"starvation"

var _session: GameSession
var _world_manager: WorldManager
var _army_manager: ArmyManager


func setup(p_session: GameSession, p_world_manager: WorldManager, p_army_manager: ArmyManager) -> void:
	_session = p_session
	_world_manager = p_world_manager
	_army_manager = p_army_manager
	if _world_manager != null and not _world_manager.daily_tick.is_connected(_on_daily_tick):
		_world_manager.daily_tick.connect(_on_daily_tick)


func _on_daily_tick(_day_index: int) -> void:
	if _session == null or _world_manager == null or _army_manager == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return
	_process_team_upkeep(GameTypes.TeamID.TEAM_A)
	_process_team_upkeep(GameTypes.TeamID.TEAM_B)


func _process_team_upkeep(team: GameTypes.TeamID) -> void:
	var capitals: Array[BuildingView] = _world_manager.query_buildings(team, GameTypes.BuildingType.CAPITAL)
	var cap_sid: int = capitals[0].storage_id if not capitals.is_empty() else -1

	var total_food_needed: int = 0
	var team_army_ids: Dictionary[int, bool] = {}
	for unit: UnitEntity in _army_manager.get_all_living_units():
		if unit.team != team or unit.definition == null:
			continue
		total_food_needed += unit.definition.daily_food
		team_army_ids[unit.army_id] = true

	var fed: bool = true
	if total_food_needed > 0:
		if cap_sid >= 0 and _world_manager.get_stock(cap_sid, GameTypes.ResourceType.FOOD) >= total_food_needed:
			_world_manager.consume_stock(cap_sid, GameTypes.ResourceType.FOOD, total_food_needed)
		else:
			fed = false

	for aid: int in team_army_ids.keys():
		if fed:
			_army_manager.set_external_modifiers(aid, STARVATION_SOURCE, null)
		else:
			var penalty: ExternalModifiers = ExternalModifiers.new()
			penalty.speed_multiplier = 0.75
			penalty.attack_multiplier = 0.75
			_army_manager.set_external_modifiers(aid, STARVATION_SOURCE, penalty)
