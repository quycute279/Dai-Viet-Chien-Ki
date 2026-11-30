class_name ArmyView
extends RefCounted
## Detached projection; composition counts living units, indexed by UnitType.

var army_id: int = -1
var team: GameTypes.TeamID = GameTypes.TeamID.NONE
var member_ids: PackedInt64Array = PackedInt64Array()
var composition: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
## Sum of living composition * UnitDefinition.daily_food; not an inventory.
var daily_food_requirement: int = 0
