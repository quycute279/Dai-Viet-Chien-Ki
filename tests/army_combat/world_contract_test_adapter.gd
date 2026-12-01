class_name WorldContractTestAdapter
extends WorldContract
## Local Phase 1A test adapter implementing WorldContract without depending on B's world module.

@export var bounds: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)

var _plains: TerrainDefinition = load("res://data/terrain/plains.tres") as TerrainDefinition
var _forest: TerrainDefinition = load("res://data/terrain/forest.tres") as TerrainDefinition
var _highlands: TerrainDefinition = load("res://data/terrain/highlands.tres") as TerrainDefinition


func get_terrain_at(position: Vector2) -> TerrainDefinition:
	if not position.is_finite() or not bounds.has_point(position):
		return null
	if position.y < bounds.size.y * 0.33:
		return _forest
	if position.y > bounds.size.y * 0.67:
		return _highlands
	return _plains


func get_combat_modifiers(position: Vector2, _unit_type: GameTypes.UnitType) -> ExternalModifiers:
	if get_terrain_at(position) == null:
		return null
	return ExternalModifiers.new()


func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array:
	if not is_navigable(from, unit_type) or not is_navigable(to, unit_type):
		return PackedVector2Array()
	if from.distance_squared_to(to) <= 1.0:
		return PackedVector2Array([to])
	return PackedVector2Array([from, to])


func is_navigable(position: Vector2, _unit_type: GameTypes.UnitType) -> bool:
	return position.is_finite() and bounds.has_point(position)


func get_building(_entity_id: int) -> BuildingView:
	return null


func query_buildings(_owner: GameTypes.TeamID, _building_type: GameTypes.BuildingType) -> Array[BuildingView]:
	return []


func get_original_camp_ids(_team: GameTypes.TeamID) -> PackedInt64Array:
	return PackedInt64Array()


func get_storage_id(_owner_entity_id: int) -> int:
	return -1


func get_stock(_storage_id: int, _resource_type: GameTypes.ResourceType) -> int:
	return -1


func transfer_resource(
	_from_storage: int,
	_to_storage: int,
	_resource_type: GameTypes.ResourceType,
	_amount: int,
	_requesting_team: GameTypes.TeamID
) -> bool:
	return false
