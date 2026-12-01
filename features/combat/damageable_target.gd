@abstract
class_name DamageableTarget
extends RefCounted
## Injected adapter for B-owned buildings. No production building state lives in A.
## IDs share the match entity namespace. Implementer validates and applies resolved damage.

@abstract
func get_entity_id() -> int

@abstract
func get_team() -> GameTypes.TeamID

@abstract
func get_position() -> Vector2

@abstract
func is_alive() -> bool

@abstract
func get_defense() -> float

@abstract
func receive_damage(amount: float, source_entity_id: int) -> bool
