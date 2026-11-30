class_name UnitView
extends RefCounted
## Detached read projection, not authoritative state. Consumers must not cache it.

var entity_id: int = -1
var army_id: int = -1
var team: GameTypes.TeamID = GameTypes.TeamID.NONE
var unit_type: GameTypes.UnitType = GameTypes.UnitType.INFANTRY
var position: Vector2 = Vector2.ZERO
var health: float = 0.0
var alive: bool = false
