extends WorldContract
## Test double only: fixed terrain/building and two location-specific food stores.

var camp: BuildingView = BuildingView.new()
var stocks: Dictionary[int, int] = {42: 20, 43: 0}
var terrain: TerrainDefinition = preload("res://data/terrain/forest.tres")


func _init() -> void:
	camp.entity_id = 42
	camp.owner = GameTypes.TeamID.TEAM_A
	camp.original_owner = GameTypes.TeamID.TEAM_B
	camp.storage_id = 42


func get_terrain_at(position: Vector2) -> TerrainDefinition:
	return terrain if position.is_finite() and position.length() <= 512.0 else null


func get_combat_modifiers(position: Vector2, _unit_type: GameTypes.UnitType) -> ExternalModifiers:
	return ExternalModifiers.new() if get_terrain_at(position) != null else null


func find_path(_from: Vector2, _to: Vector2, _unit_type: GameTypes.UnitType) -> PackedVector2Array:
	return PackedVector2Array()


func is_navigable(_position: Vector2, _unit_type: GameTypes.UnitType) -> bool:
	return false


func get_building(entity_id: int) -> BuildingView:
	if entity_id != 42:
		return null
	var result: BuildingView = BuildingView.new()
	result.entity_id = camp.entity_id
	result.building_type = camp.building_type
	result.owner = camp.owner
	result.original_owner = camp.original_owner
	result.position = camp.position
	result.storage_id = camp.storage_id
	return result


func query_buildings(owner: GameTypes.TeamID, building_type: GameTypes.BuildingType) -> Array[BuildingView]:
	if (owner == GameTypes.TeamID.NONE or owner == camp.owner) and building_type == camp.building_type:
		return [get_building(42)]
	return []


func get_original_camp_ids(team: GameTypes.TeamID) -> PackedInt64Array:
	return PackedInt64Array([42]) if team == camp.original_owner else PackedInt64Array()


func get_storage_id(owner_entity_id: int) -> int:
	return owner_entity_id if stocks.has(owner_entity_id) else -1


func get_stock(storage_id: int, resource_type: GameTypes.ResourceType) -> int:
	return stocks.get(storage_id, -1) if resource_type == GameTypes.ResourceType.FOOD else -1


func transfer_resource(from_storage: int, to_storage: int, resource_type: GameTypes.ResourceType, amount: int, requesting_team: GameTypes.TeamID) -> bool:
	if (
		requesting_team != GameTypes.TeamID.TEAM_A or resource_type != GameTypes.ResourceType.FOOD
		or amount <= 0 or from_storage == to_storage
		or not stocks.has(from_storage) or not stocks.has(to_storage)
		or stocks[from_storage] < amount
	):
		return false
	stocks[from_storage] -= amount
	stocks[to_storage] += amount
	storage_changed.emit(from_storage, resource_type, stocks[from_storage])
	storage_changed.emit(to_storage, resource_type, stocks[to_storage])
	return true
