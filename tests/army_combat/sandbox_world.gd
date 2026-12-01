class_name ArmySandboxWorld
extends WorldContract
## TEST ONLY. Grid navigation, terrain and combat coefficients; no B dependency.

var bounds: Rect2 = Rect2(0, 0, 2400, 1440)
var forest: Rect2 = Rect2(650, 180, 350, 420)
var highlands: Rect2 = Rect2(1450, 920, 420, 320)
var obstacles: Array[Rect2] = [Rect2(1130, 350, 120, 260), Rect2(1130, 710, 120, 300)]
var terrain_override: TerrainDefinition
var navigation_enabled: bool = true
var find_path_calls: int = 0
var _grid: AStarGrid2D = AStarGrid2D.new()
var _cell: float = 24.0
var _plains: TerrainDefinition = preload("res://data/terrain/plains.tres")
var _forest: TerrainDefinition = preload("res://data/terrain/forest.tres")
var _highlands: TerrainDefinition = preload("res://data/terrain/highlands.tres")


func _init() -> void:
	rebuild_navigation()


func rebuild_navigation() -> void:
	_grid.region = Rect2i(0, 0, ceili(bounds.size.x / _cell), ceili(bounds.size.y / _cell))
	_grid.cell_size = Vector2.ONE * _cell
	_grid.offset = Vector2.ONE * _cell * 0.5 + bounds.position
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x: int in _grid.region.size.x:
		for y: int in _grid.region.size.y:
			var id: Vector2i = Vector2i(x, y)
			var center: Vector2 = _grid.get_point_position(id)
			for obstacle: Rect2 in obstacles:
				if obstacle.grow(_cell * 0.5).has_point(center):
					_grid.set_point_solid(id)
					break


func get_terrain_at(position: Vector2) -> TerrainDefinition:
	if not position.is_finite() or not bounds.has_point(position):
		return null
	if terrain_override != null:
		return terrain_override
	if forest.has_point(position):
		return _forest
	if highlands.has_point(position):
		return _highlands
	return _plains


func get_combat_modifiers(position: Vector2, unit_type: GameTypes.UnitType) -> ExternalModifiers:
	var terrain: TerrainDefinition = get_terrain_at(position)
	if terrain == null:
		return null
	var result: ExternalModifiers = ExternalModifiers.new()
	if terrain.terrain_type == GameTypes.TerrainType.FOREST and unit_type == GameTypes.UnitType.ARCHER:
		result.attack_multiplier = 0.75
	if terrain.terrain_type == GameTypes.TerrainType.HIGHLANDS:
		result.defense_multiplier = 1.15
		result.vision_multiplier = 1.2
	return result


func _cell_at(position: Vector2) -> Vector2i:
	return Vector2i(floori((position.x - bounds.position.x) / _cell), floori((position.y - bounds.position.y) / _cell))


func is_navigable(position: Vector2, _unit_type: GameTypes.UnitType) -> bool:
	if not navigation_enabled or get_terrain_at(position) == null:
		return false
	var cell: Vector2i = _cell_at(position)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array:
	find_path_calls += 1
	if not is_navigable(from, unit_type) or not is_navigable(to, unit_type):
		return PackedVector2Array()
	if MovementMotor.segment_clear(from, to, unit_type, self, 6.0):
		return PackedVector2Array([to])
	var path: PackedVector2Array = _grid.get_point_path(_cell_at(from), _cell_at(to))
	if not path.is_empty():
		path[0] = from
		path.append(to)
	return path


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


func transfer_resource(_from_storage: int, _to_storage: int, _resource_type: GameTypes.ResourceType, _amount: int, _requesting_team: GameTypes.TeamID) -> bool:
	return false
