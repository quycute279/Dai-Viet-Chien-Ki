class_name UnitStatus
extends RefCounted
## Extra A-owned detached UI/integration projection; shared UnitView stays compatible.

var unit: UnitView
var display_name: String
var maximum_health: float
var morale: float
var maximum_morale: float
var morale_state: StringName
var command: GameTypes.CommandType
var attack_move: bool
var behavior: StringName
var ammunition: int
var ammunition_capacity: int
var daily_food: int
var destination: Vector2
var moving: bool
var velocity: Vector2
var charging: bool
var target_id: int
var stats: UnitStats
