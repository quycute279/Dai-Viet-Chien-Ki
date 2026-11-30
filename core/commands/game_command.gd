class_name GameCommand
extends RefCounted
## Value payload. Recipients are unit IDs, not army IDs. Positions use world pixels.

var command_type: GameTypes.CommandType = GameTypes.CommandType.STOP
var issuing_team: GameTypes.TeamID = GameTypes.TeamID.NONE
var recipient_ids: PackedInt64Array = PackedInt64Array()
var target_position: Vector2 = Vector2.ZERO
## -1 means absent. IDs are match-local nonnegative integers.
var target_entity_id: int = -1


func is_valid() -> bool:
	if not GameTypes.CommandType.values().has(command_type):
		return false
	if not GameTypes.is_faction(issuing_team) or recipient_ids.is_empty():
		return false
	if not target_position.is_finite() or target_entity_id < -1:
		return false
	var seen: Dictionary[int, bool] = {}
	for entity_id: int in recipient_ids:
		if entity_id < 0 or seen.has(entity_id):
			return false
		seen[entity_id] = true
	return true
