class_name ArmyContractTestAdapter
extends ArmyContract
## Local Phase 1B test adapter implementing ArmyContract without depending on A's modules.

var _units: Dictionary[int, UnitView] = {}
var _living: Dictionary[GameTypes.TeamID, int] = {
	GameTypes.TeamID.TEAM_A: -1,
	GameTypes.TeamID.TEAM_B: -1,
}
var _initial: Dictionary[GameTypes.TeamID, int] = {
	GameTypes.TeamID.TEAM_A: -1,
	GameTypes.TeamID.TEAM_B: -1,
}


func set_mock_unit(uid: int, team: GameTypes.TeamID, unit_type: GameTypes.UnitType, pos: Vector2, alive: bool = true) -> void:
	var v: UnitView = UnitView.new()
	v.entity_id = uid
	v.army_id = 1
	v.team = team
	v.unit_type = unit_type
	v.position = pos
	v.health = 100.0 if alive else 0.0
	v.alive = alive
	_units[uid] = v


func clear_mock_units() -> void:
	_units.clear()


func set_mock_population(team: GameTypes.TeamID, initial_pop: int, living_pop: int) -> void:
	_initial[team] = initial_pop
	_living[team] = living_pop


func get_unit(entity_id: int) -> UnitView:
	return _units.get(entity_id, null)


func get_army(_army_id: int) -> ArmyView:
	return null


func get_team(entity_id: int) -> GameTypes.TeamID:
	var v: UnitView = _units.get(entity_id, null)
	return v.team if v != null else GameTypes.TeamID.NONE


func get_living_population(team: GameTypes.TeamID) -> int:
	return _living.get(team, -1)


func get_initial_population(team: GameTypes.TeamID) -> int:
	return _initial.get(team, -1)


func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array:
	var res: PackedInt64Array = PackedInt64Array()
	if radius_pixels < 0.0:
		return res
	var r_sq: float = radius_pixels * radius_pixels
	for v: UnitView in _units.values():
		if not v.alive:
			continue
		if team != GameTypes.TeamID.NONE and v.team != team:
			continue
		if v.position.distance_squared_to(center) <= r_sq:
			res.append(v.entity_id)
	return res


func submit_command(_command: GameCommand) -> bool:
	return false


func apply_damage(_entity_id: int, _amount: float, _source_entity_id: int = -1) -> bool:
	return false


func set_external_modifiers(_army_id: int, _source: StringName, _modifiers: ExternalModifiers) -> bool:
	return false
