class_name ResourceRules
extends Resource
## Confirmed rules only. No invented initial stock, healing cost or cargo size.

@export var resource_types: Array[GameTypes.ResourceType] = [GameTypes.ResourceType.FOOD, GameTypes.ResourceType.MATERIEL]
@export var wounded_health_ratio: float = 0.85
@export var materiel_grace_days: int = 1
@export var capital_storage_unlimited: bool = true
@export var location_specific_storage: bool = true
