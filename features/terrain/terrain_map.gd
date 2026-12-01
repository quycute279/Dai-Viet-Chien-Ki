class_name TerrainMap
extends Node2D
## 2D prototype map (3840x2160 px, 3 lanes) with Plains, Forest, Highlands, River & Bridges + AStarGrid2D.

const MAP_SIZE: Vector2 = Vector2(3840.0, 2160.0)
const CELL_SIZE: float = 64.0

var _plains: TerrainDefinition = load("res://data/terrain/plains.tres") as TerrainDefinition
var _forest: TerrainDefinition = load("res://data/terrain/forest.tres") as TerrainDefinition
var _highlands: TerrainDefinition = load("res://data/terrain/highlands.tres") as TerrainDefinition

var _tex_grass: Texture2D = load("res://assets/runtime/terrain/terrain_plains_grass_v001.png") as Texture2D
var _tex_road: Texture2D = load("res://assets/runtime/terrain/terrain_road_dirt_v001.png") as Texture2D
var _tex_river: Texture2D = load("res://assets/runtime/terrain/terrain_river_water_v001.png") as Texture2D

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

var _bridges: Array[Rect2] = [
	Rect2(1840.0, 250.0, 160.0, 160.0),
	Rect2(1840.0, 1000.0, 160.0, 160.0),
	Rect2(1840.0, 1750.0, 160.0, 160.0),
]

var _astar: AStarGrid2D = AStarGrid2D.new()


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_astar.region = Rect2i(0, 0, int(MAP_SIZE.x / CELL_SIZE), int(MAP_SIZE.y / CELL_SIZE))
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	_astar.update()


func get_map_rect() -> Rect2:
	return Rect2(Vector2.ZERO, MAP_SIZE)


func get_terrain_at(pos: Vector2) -> TerrainDefinition:
	if not pos.is_finite() or not get_map_rect().has_point(pos):
		return null
	for rect: Rect2 in _highlands_zones:
		if rect.has_point(pos):
			return _highlands
	for rect: Rect2 in _forest_zones:
		if rect.has_point(pos):
			return _forest
	return _plains


func is_navigable(pos: Vector2, unit_type: GameTypes.UnitType) -> bool:
	var terrain: TerrainDefinition = get_terrain_at(pos)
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
	# Rich hand-painted grassy plains base
	if _tex_grass != null:
		draw_texture_rect_region(_tex_grass, get_map_rect(), get_map_rect())
	else:
		draw_rect(get_map_rect(), Color(0.24, 0.36, 0.20, 1.0), true)

	# 3-lane compacted dirt march roads
	for lane_y: float in [330.0, 1080.0, 1830.0]:
		if _tex_road != null:
			draw_texture_rect_region(_tex_road, Rect2(200.0, lane_y - 64.0, 3440.0, 128.0), Rect2(0.0, 0.0, 3440.0, 128.0))
		else:
			draw_rect(Rect2(200.0, lane_y - 46.0, 3440.0, 92.0), Color(0.36, 0.31, 0.22, 0.65), true)
			draw_rect(Rect2(200.0, lane_y - 26.0, 3440.0, 52.0), Color(0.45, 0.39, 0.28, 0.60), true)

	# Central river dividing East & West
	if _tex_river != null:
		draw_texture_rect_region(_tex_river, Rect2(1824.0, 0.0, 192.0, MAP_SIZE.y), Rect2(0.0, 0.0, 192.0, MAP_SIZE.y))
	else:
		var river_rect: Rect2 = Rect2(1875.0, 0.0, 90.0, MAP_SIZE.y)
		draw_rect(Rect2(1863.0, 0.0, 114.0, MAP_SIZE.y), Color(0.42, 0.38, 0.28, 0.8), true)
		draw_rect(river_rect, Color(0.14, 0.38, 0.56, 0.92), true)
		draw_rect(Rect2(1905.0, 0.0, 30.0, MAP_SIZE.y), Color(0.22, 0.50, 0.70, 0.45), true)

	# 3 wooden/stone bridges across the river
	for br: Rect2 in _bridges:
		draw_rect(br, Color(0.44, 0.32, 0.20, 1.0), true)
		draw_rect(br, Color(0.28, 0.20, 0.12, 1.0), false, 3.0)
		for plank_x: float in range(int(br.position.x) + 16, int(br.end.x), 20):
			draw_line(Vector2(plank_x, br.position.y), Vector2(plank_x, br.end.y), Color(0.30, 0.22, 0.14, 0.7), 2.0)

	# Forest zones with stylized tree canopies
	for rect: Rect2 in _forest_zones:
		draw_rect(rect, Color(0.12, 0.24, 0.13, 0.92), true)
		draw_rect(rect, Color(0.18, 0.34, 0.18, 0.85), false, 2.5)
		var step: float = 68.0
		var y: float = rect.position.y + 34.0
		while y < rect.end.y - 24.0:
			var x: float = rect.position.x + 34.0 + (18.0 if int(y / step) % 2 == 1 else 0.0)
			while x < rect.end.x - 24.0:
				draw_circle(Vector2(x + 4.0, y + 5.0), 20.0, Color(0.06, 0.12, 0.06, 0.45))
				draw_circle(Vector2(x, y), 19.0, Color(0.10, 0.28, 0.12, 0.95))
				draw_circle(Vector2(x - 4.0, y - 4.0), 12.0, Color(0.16, 0.38, 0.17, 0.90))
				x += step
			y += step

	# Highlands zones with layered rocky ridges
	for rect: Rect2 in _highlands_zones:
		draw_rect(rect, Color(0.36, 0.32, 0.24, 0.95), true)
		draw_rect(rect, Color(0.52, 0.46, 0.34, 0.9), false, 3.0)
		var step_x: float = 110.0
		var x: float = rect.position.x + 65.0
		while x < rect.end.x - 45.0:
			var y: float = rect.position.y + 85.0
			while y < rect.end.y - 40.0:
				var pts: PackedVector2Array = PackedVector2Array([
					Vector2(x, y - 34.0),
					Vector2(x + 36.0, y + 24.0),
					Vector2(x - 36.0, y + 24.0),
				])
				draw_colored_polygon(pts, Color(0.48, 0.43, 0.33, 0.95))
				var snow_cap: PackedVector2Array = PackedVector2Array([
					Vector2(x, y - 34.0),
					Vector2(x + 14.0, y - 10.0),
					Vector2(x - 10.0, y - 12.0),
				])
				draw_colored_polygon(snow_cap, Color(0.66, 0.62, 0.54, 0.9))
				y += 110.0
			x += step_x

	# Map border
	draw_rect(get_map_rect(), Color(0.65, 0.72, 0.62, 0.9), false, 6.0)
