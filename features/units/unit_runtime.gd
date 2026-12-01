class_name UnitRuntime
extends RefCounted
## Internal authority; external consumers receive detached projections instead.

var entity_id: int
var team: GameTypes.TeamID
var definition: UnitDefinition
var position: Vector2
var army_id: int = -1
var health: UnitHealth
var morale: UnitMorale = UnitMorale.new()
var motion: UnitMotion = UnitMotion.new()
var modifiers: Dictionary[StringName, ExternalModifiers] = {}
var ammunition: int = 0
var cooldown: float = 0.0
var charge_remaining: float = 0.0
var charge_cooldown: float = 0.0
var search_remaining: float = 0.0
var since_combat: float = 1000.0
var chase_seconds: float = 0.0
var target_id: int = -1
var command: GameTypes.CommandType = GameTypes.CommandType.STOP
var attack_move: bool = false
var explicit_order: bool = false
var anchor: Vector2
var order_destination: Vector2
var state: StringName = &"idle"


func _init(id: int, owner: GameTypes.TeamID, source: UnitDefinition, point: Vector2, tuning: ArmyCombatTuning) -> void:
	entity_id = id
	team = owner
	definition = source
	position = point
	anchor = point
	order_destination = point
	health = UnitHealth.new(source.max_health)
	morale.maximum = source.base_morale
	morale.value = source.base_morale
	ammunition = tuning.archer_ammunition if source.unit_type == GameTypes.UnitType.ARCHER else 0
	search_remaining = fmod(float(id) * 0.0618, tuning.search_interval)
