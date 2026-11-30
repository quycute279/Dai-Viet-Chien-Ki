extends ArmyContract
## Test double only. Never reference this script from production scenes.

var unit: UnitView = UnitView.new()
var army: ArmyView = ArmyView.new()
var accepted_command: GameCommand
var modifiers_by_source: Dictionary[StringName, ExternalModifiers] = {}


func _init() -> void:
	unit.entity_id = 7
	unit.army_id = 3
	unit.team = GameTypes.TeamID.TEAM_A
	unit.unit_type = GameTypes.UnitType.SUPPLY
	unit.position = Vector2(16.0, 0.0)
	unit.health = 100.0
	unit.alive = true
	army.army_id = 3
	army.team = unit.team
	army.member_ids = PackedInt64Array([7])
	army.composition = PackedInt32Array([0, 0, 0, 0, 1])
	army.daily_food_requirement = 2


func get_unit(entity_id: int) -> UnitView:
	if entity_id != 7:
		return null
	var result: UnitView = UnitView.new()
	result.entity_id = unit.entity_id
	result.army_id = unit.army_id
	result.team = unit.team
	result.unit_type = unit.unit_type
	result.position = unit.position
	result.health = unit.health
	result.alive = unit.alive
	return result


func get_army(army_id: int) -> ArmyView:
	if army_id != 3:
		return null
	var result: ArmyView = ArmyView.new()
	result.army_id = army.army_id
	result.team = army.team
	result.member_ids = army.member_ids.duplicate()
	result.composition = army.composition.duplicate()
	result.daily_food_requirement = army.daily_food_requirement
	return result


func get_team(entity_id: int) -> GameTypes.TeamID:
	return unit.team if entity_id == 7 else GameTypes.TeamID.NONE


func get_living_population(team: GameTypes.TeamID) -> int:
	return 1 if team == unit.team else -1


func get_initial_population(team: GameTypes.TeamID) -> int:
	return 10 if team == unit.team else -1


func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array:
	if radius_pixels >= 0.0 and center.distance_to(unit.position) <= radius_pixels and (team == GameTypes.TeamID.NONE or team == unit.team):
		return PackedInt64Array([7])
	return PackedInt64Array()


func submit_command(command: GameCommand) -> bool:
	if command == null or not command.is_valid() or command.issuing_team != unit.team:
		return false
	for entity_id: int in command.recipient_ids:
		if entity_id != 7:
			return false
	accepted_command = GameCommand.new()
	accepted_command.command_type = command.command_type
	accepted_command.issuing_team = command.issuing_team
	accepted_command.recipient_ids = command.recipient_ids.duplicate()
	accepted_command.target_position = command.target_position
	accepted_command.target_entity_id = command.target_entity_id
	return true


func apply_damage(entity_id: int, amount: float, source_entity_id: int = -1) -> bool:
	return entity_id == 7 and is_finite(amount) and amount >= 0.0 and source_entity_id >= -1


func set_external_modifiers(army_id: int, source: StringName, modifiers: ExternalModifiers) -> bool:
	if army_id != 3 or source.is_empty():
		return false
	if modifiers == null:
		modifiers_by_source.erase(source)
		return true
	if not modifiers.is_valid():
		return false
	modifiers_by_source[source] = modifiers
	return true
