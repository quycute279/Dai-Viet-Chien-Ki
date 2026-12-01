class_name UnitCatalog
extends RefCounted
## Loads immutable shared UnitDefinition resources indexed by GameTypes.UnitType.

const DEFINITION_PATHS: Dictionary[GameTypes.UnitType, String] = {
	GameTypes.UnitType.INFANTRY: "res://data/units/infantry.tres",
	GameTypes.UnitType.CAVALRY: "res://data/units/cavalry.tres",
	GameTypes.UnitType.ELEPHANT: "res://data/units/elephant.tres",
	GameTypes.UnitType.ARCHER: "res://data/units/archer.tres",
	GameTypes.UnitType.SUPPLY: "res://data/units/supply.tres",
}

var _definitions: Dictionary[GameTypes.UnitType, UnitDefinition] = {}


func _init() -> void:
	for unit_type: GameTypes.UnitType in DEFINITION_PATHS.keys():
		var res: UnitDefinition = load(DEFINITION_PATHS[unit_type]) as UnitDefinition
		if res != null:
			_definitions[unit_type] = res


func get_definition(unit_type: GameTypes.UnitType) -> UnitDefinition:
	return _definitions.get(unit_type, null)
