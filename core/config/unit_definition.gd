class_name UnitDefinition
extends Resource
## Shared static configuration. Never write runtime state into this resource.

@export var unit_type: GameTypes.UnitType = GameTypes.UnitType.INFANTRY
@export var display_name: String = ""
@export var max_health: float = 120.0
@export var attack: float = 18.0
@export var defense: float = 16.0
@export var speed_meters_per_second: float = 3.5
@export var attacks_per_second: float = 1.0
@export var attack_range_meters: float = 1.5
@export var base_morale: float = 100.0
@export var vision_meters: float = 8.0
@export var recruitment_food: int = 100
@export var recruitment_materiel: int = 50
@export var daily_food: int = 2
@export var can_attack: bool = true
