class_name TerrainMap
extends Node2D
## 2D prototype map (3840x2160 px, 3 lanes) with Plains, Forest, and Highlands + AStarGrid2D navigation.

const MAP_SIZE: Vector2 = Vector2(3840.0, 2160.0)
const CELL_SIZE: float = 64.0

var _plains: TerrainDefinition = load("res://data/terrain/plains.tres") as TerrainDefinition
var _forest: TerrainDefinition = load("res://data/terrain/forest.tres") as TerrainDefinition
var _highlands: TerrainDefinition = load("res://data/terrain/highlands.tres") as TerrainDefinition

var _forest_zones: Array[Rect2] = [
	Rect2(900.0, 220.0, 620.0, 380.0),
	Rect2(2320.0, 220.0, 620.0, 380.0),
	Rect2(900.0, 1560.0, 620.0, 380.0),
	Rect2(2320.0, 1560.0, 620.0, 380.0),
]

var _highlands_zones: Array[Rect2] = [
	Rect2(1580.0, 520.0, 680.0, 340.0),
	Rect2(1580.0, 1300.0, 680.0, 340.0),
]

var _astar: AStarGrid2D = AStarGrid2D.new()


func _init() -> void:
	_astar.region = Rect2i(0, 0, int(MAP_SIZE.x / CELL_SIZE), int(MAP_SIZE.y / CELL_SIZE))
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	_astar.update()


func get_map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, MAP_SIZE)


func get_terrain_at(position: Vector2) -> TerrainDefinition:
	if not position.is_finite() or not get_map_rect().has_point(position):
		return null
	for rect: Rect2 in _highlands_zones:
		if rect.has_point(position):
			return _highlands
	for rect: Rect2 in _forest_zones:
		if rect.has_point(position):
			return _forest
	return _plains


func is_navigable(position: Vector2, unit_type: GameTypes.UnitType) -> bool:
	var terrain: TerrainDefinition = get_terrain_at(position)
	if terrain == null:
		return false
	return terrain.movement_multiplier(unit_type) > 0.0


func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array:
	if not is_navigable(from, unit_type) or not is_navigable(to, unit_type):
		return PackedVector2Array()
	if from.distance_squared_to(to) <= 4.0:
		return PackedVector2Array([to])
	var start_cell: Vector2i = _world_to_cell(from)
	var end_cell: Vector2i = _world_to_cell(to)
	if start_cell == end_cell:
		return PackedVector2Array([from, to])
	var grid_path: PackedVector2Array = _astar.get_point_path(start_cell, end_cell)
	if grid_path.is_empty():
		return PackedVector2Array()
	var result: PackedVector2Array = PackedVector2Array()
	result.append(from)
	for i: int in range(1, grid_path.size() - 1):
		result.append(grid_path[i] + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5))
	result.append(to)
	return result


func _world_to_cell(pos: Vector2) -> Vector2i:
	var cx: int = clampi(int(pos.x / CELL_SIZE), 0, _astar.region.size.x - 1)
	var cy: int = clampi(int(pos.y / CELL_SIZE), 0, _astar.region.size.y - 1)
	return Vector2i(cx, cy)


func _draw() -> void:
	# Base plains
	draw_rect(get_map_rect(), Color(0.18, 0.27, 0.17, 1.0), true)

	# 3-lane subtle visual guides
	var lane_color: Color = Color(0.24, 0.33, 0.21, 0.55)
	draw_rect(Rect2(160.0, 260.0, 3520.0, 140.0), lane_color, true)
	draw_rect(Rect2(160.0, 1010.0, 3520.0, 140.0), lane_color, true)
	draw_rect(Rect2(160.0, 1760.0, 3520.0, 140.0), lane_color, true)

	# Forest zones
	for rect: Rect2 in _forest_zones:
		draw_rect(rect, Color(0.10, 0.20, 0.11, 0.95), true)
		draw_rect(rect, Color(0.16, 0.30, 0.17, 0.9), false, 2.0)

	# Highlands zones
	for rect: Rect2 in _highlands_zones:
		draw_rect(rect, Color(0.35, 0.31, 0.24, 0.95), true)
		draw_rect(rect, Color(0.50, 0.44, 0.34, 0.9), false, 2.0)

	# Map border
	draw_rect(get_map_rect(), Color(0.55, 0.62, 0.58, 0.8), false, 4.0)
