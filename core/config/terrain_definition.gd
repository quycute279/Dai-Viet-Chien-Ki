class_name TerrainDefinition
extends Resource
## Movement values are GDD proposals, pending balance approval.

@export var terrain_type: GameTypes.TerrainType = GameTypes.TerrainType.PLAINS
@export var display_name: String = ""
## Indexed by GameTypes.UnitType.
@export var movement_multipliers: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
@export var modifiers_are_provisional: bool = true
## Qualitative requirements only; no invented numeric combat/vision bonuses.
@export_multiline var design_notes: String = ""


func movement_multiplier(unit_type: GameTypes.UnitType) -> float:
	if unit_type < 0 or unit_type >= movement_multipliers.size():
		return 0.0
	return movement_multipliers[unit_type]
