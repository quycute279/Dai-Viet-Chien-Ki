class_name BuildingDefinition
extends Resource

@export var building_type: GameTypes.BuildingType = GameTypes.BuildingType.CAPITAL
@export var display_name: String = ""
## -1 means unlimited, never an initial stock amount.
@export var food_capacity: int = -1
@export var materiel_capacity: int = -1
@export var capacity_is_provisional: bool = false
## -1 means unresolved or not applicable. Camp value is a GDD proposal.
@export var proposed_capture_seconds: float = -1.0
