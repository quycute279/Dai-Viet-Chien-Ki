class_name BuildingView
extends RefCounted
## Detached projection. Original owner survives capture; current owner changes.

var entity_id: int = -1
var building_type: GameTypes.BuildingType = GameTypes.BuildingType.CAMP
var owner: GameTypes.TeamID = GameTypes.TeamID.NONE
var original_owner: GameTypes.TeamID = GameTypes.TeamID.NONE
var position: Vector2 = Vector2.ZERO
var storage_id: int = -1
