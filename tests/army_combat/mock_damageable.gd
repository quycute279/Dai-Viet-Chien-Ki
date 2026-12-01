class_name ArmyMockDamageable
extends DamageableTarget
## TEST ONLY: no capture, stock, king, or strategic building implementation.

var entity_id: int = 1000000
var team: GameTypes.TeamID = GameTypes.TeamID.TEAM_B
var position: Vector2 = Vector2(1900, 720)
var health: float = 500.0
var defense: float = 20.0
var hits: int = 0


func get_entity_id() -> int:
	return entity_id


func get_team() -> GameTypes.TeamID:
	return team


func get_position() -> Vector2:
	return position


func is_alive() -> bool:
	return health > 0.0


func get_defense() -> float:
	return defense


func receive_damage(amount: float, source_entity_id: int) -> bool:
	if not is_alive() or not is_finite(amount) or amount < 0.0 or source_entity_id < 0:
		return false
	health = maxf(0.0, health - amount)
	hits += 1
	return true
