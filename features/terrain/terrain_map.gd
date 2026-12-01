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
var _tex_bridge: Texture2D = load("res://assets/runtime/terrain/prop_bridge_wood_v001.png") as Texture2D
var _tex_forest: Texture2D = load("res://assets/runtime/terrain/prop_forest_cluster_v001.png") as Texture2D
var _tex_highlands: Texture2D = load("res://assets/runtime/terrain/prop_highlands_ridge_v001.png") as Texture2D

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
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()


func set_blocked_footprints(rects: Array[Rect2]) -> void:
	_astar.fill_solid_region(Rect2i(Vector2i.ZERO, _astar.region.size), false)
	for rect: Rect2 in rects:
		var x0: int = clampi(int(floorf(rect.position.x / CELL_SIZE)), 0, _astar.region.size.x - 1)
		var y0: int = clampi(int(floorf(rect.position.y / CELL_SIZE)), 0, _astar.region.size.y - 1)
		var x1: int = clampi(int(floorf(rect.end.x / CELL_SIZE)), 0, _astar.region.size.x - 1)
		var y1: int = clampi(int(floorf(rect.end.y / CELL_SIZE)), 0, _astar.region.size.y - 1)
		for cy: int in range(y0, y1 + 1):
			for cx: int in range(x0, x1 + 1):
				_astar.set_point_solid(Vector2i(cx, cy), true)


func _nearest_walkable_cell(cell: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(cell):
		return cell
	var best: Vector2i = cell
	var best_d: float = INF
	for r: int in range(1, 4):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				var nx: int = clampi(cell.x + dx, 0, _astar.region.size.x - 1)
				var ny: int = clampi(cell.y + dy, 0, _astar.region.size.y - 1)
				var c: Vector2i = Vector2i(nx, ny)
				if not _astar.is_point_solid(c):
					var d: float = float(dx * dx + dy * dy)
					if d < best_d:
						best_d = d
						best = c
		if best_d < INF:
			return best
	return cell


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
	var start_cell: Vector2i = _nearest_walkable_cell(_world_to_cell(from))
	var raw_end: Vector2i = _world_to_cell(to)
	var end_cell: Vector2i = _nearest_walkable_cell(raw_end)
	var final_to: Vector2 = to if end_cell == raw_end else (Vector2(end_cell) * CELL_SIZE + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5))
	if start_cell == end_cell:
		return PackedVector2Array([from, final_to])
	var grid_path: PackedVector2Array = _astar.get_point_path(start_cell, end_cell)
	if grid_path.is_empty():
		return PackedVector2Array()
	var result: PackedVector2Array = PackedVector2Array()
	result.append(from)
	for i: int in range(1, grid_path.size() - 1):
		result.append(grid_path[i] + Vector2(CELL_SIZE * 0.5, CELL_SIZE * 0.5))
	result.append(final_to)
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

	# 3 hand-painted wooden bridges across the river
	for br: Rect2 in _bridges:
		if _tex_bridge != null:
			var bw: float = 240.0
			var bh: float = 110.0
			var center: Vector2 = br.get_center()
			draw_texture_rect(_tex_bridge, Rect2(center.x - bw * 0.5, center.y - bh * 0.5 - 6.0, bw, bh), false)
		else:
			draw_rect(br, Color(0.44, 0.32, 0.20, 1.0), true)
			draw_rect(br, Color(0.28, 0.20, 0.12, 1.0), false, 3.0)

	# Forest zones with hand-painted tropical/bamboo canopy clusters
	for rect: Rect2 in _forest_zones:
		draw_rect(rect, Color(0.11, 0.21, 0.11, 0.32), true)
		draw_rect(rect, Color(0.22, 0.36, 0.20, 0.45), false, 2.0)
		if _tex_forest != null:
			var step_x: float = 155.0
			var step_y: float = 135.0
			var row_idx: int = 0
			var fy: float = rect.position.y + 85.0
			while fy < rect.end.y - 40.0:
				var fx: float = rect.position.x + 95.0 + (45.0 if row_idx % 2 == 1 else 0.0)
				while fx < rect.end.x - 50.0:
					draw_texture_rect(_tex_forest, Rect2(fx - 95.0, fy - 85.0, 190.0, 170.0), false)
					fx += step_x
				fy += step_y
				row_idx += 1
		else:
			var step: float = 68.0
			var y: float = rect.position.y + 34.0
			while y < rect.end.y - 24.0:
				var x: float = rect.position.x + 34.0 + (18.0 if int(y / step) % 2 == 1 else 0.0)
				while x < rect.end.x - 24.0:
					draw_circle(Vector2(x, y), 19.0, Color(0.10, 0.28, 0.12, 0.95))
					x += step
				y += step

	# Highlands zones with northern limestone karst ridges
	for rect: Rect2 in _highlands_zones:
		draw_rect(rect, Color(0.28, 0.27, 0.20, 0.28), true)
		draw_rect(rect, Color(0.46, 0.43, 0.33, 0.45), false, 2.0)
		if _tex_highlands != null:
			var hx: float = rect.position.x + 140.0
			while hx < rect.end.x - 70.0:
				var hy: float = rect.position.y + 150.0
				draw_texture_rect(_tex_highlands, Rect2(hx - 135.0, hy - 125.0, 270.0, 258.0), false)
				hx += 210.0
		else:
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
					y += 110.0
				x += step_x

	# Map border
	draw_rect(get_map_rect(), Color(0.65, 0.72, 0.62, 0.9), false, 6.0)
