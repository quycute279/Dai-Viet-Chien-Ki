class_name TerrainMap
extends Node2D
## 2D prototype map (3840x2160 px, 3 lanes) with Plains, Forest, Highlands, River & Bridges + AStarGrid2D.

const MAP_SIZE: Vector2 = Vector2(3840.0, 2160.0)
const CELL_SIZE: float = 64.0

var _plains: TerrainDefinition = load("res://data/terrain/plains.tres") as TerrainDefinition
var _forest: TerrainDefinition = load("res://data/terrain/forest.tres") as TerrainDefinition
var _highlands: TerrainDefinition = load("res://data/terrain/highlands.tres") as TerrainDefinition

var _tex_grass: Texture2D = load("res://assets/runtime/terrain/terrain_plains_grass_v001.png") as Texture2D
var _tex_grass_v2: Texture2D = load("res://assets/runtime/terrain/terrain_plains_grass_v002.png") as Texture2D
var _tex_grass_v3: Texture2D = load("res://assets/runtime/terrain/terrain_plains_grass_v003.png") as Texture2D
var _tex_road: Texture2D = load("res://assets/runtime/terrain/terrain_road_dirt_v001.png") as Texture2D
var _tex_river: Texture2D = load("res://assets/runtime/terrain/terrain_river_water_v001.png") as Texture2D
var _sheet_river: Texture2D = load("res://assets/runtime/terrain/terrain_river_water_sheet_v001.png") as Texture2D
var _tex_bridge: Texture2D = load("res://assets/runtime/terrain/prop_bridge_wood_v001.png") as Texture2D
var _tex_forest: Texture2D = load("res://assets/runtime/terrain/prop_forest_cluster_v001.png") as Texture2D
var _tex_highlands: Texture2D = load("res://assets/runtime/terrain/prop_highlands_ridge_v001.png") as Texture2D
var _tex_reeds: Texture2D = load("res://assets/runtime/terrain/prop_riverbank_reeds_v001.png") as Texture2D
var _tex_rice_paddy: Texture2D = load("res://assets/runtime/terrain/prop_rice_paddy_v001.png") as Texture2D
var _tex_bamboo: Texture2D = load("res://assets/runtime/terrain/prop_bamboo_clump_v001.png") as Texture2D
var _sheet_campfire: Texture2D = load("res://assets/runtime/fx/fx_campfire_v001.png") as Texture2D

var _anim_time: float = 0.0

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


func _process(delta: float) -> void:
	_anim_time += delta
	queue_redraw()


func _draw() -> void:
	# Rich hand-painted grassy plains base (seamless v001 + feathered v002/v003 patches)
	if _tex_grass != null:
		draw_texture_rect_region(_tex_grass, get_map_rect(), get_map_rect())
		var tile_step: float = 128.0
		var cols: int = int(ceilf(MAP_SIZE.x / tile_step))
		var rows: int = int(ceilf(MAP_SIZE.y / tile_step))
		for cy: int in range(rows):
			for cx: int in range(cols):
				var variant: int = (cx * 73 + cy * 37) % 5
				var tex: Texture2D = null
				if (variant == 2 or variant == 3) and _tex_grass_v2 != null:
					tex = _tex_grass_v2
				elif variant == 4 and _tex_grass_v3 != null:
					tex = _tex_grass_v3
				if tex != null:
					var tx: float = float(cx) * tile_step
					var ty: float = float(cy) * tile_step
					draw_texture_rect(tex, Rect2(tx, ty, tile_step, tile_step), false)
	else:
		draw_rect(get_map_rect(), Color(0.24, 0.36, 0.20, 1.0), true)

	# Scattered Vietnamese rice paddies in open plains away from roads, river, forests & capitals
	if _tex_rice_paddy != null:
		var paddy_positions: Array[Vector2] = [
			Vector2(660.0, 720.0),
			Vector2(1180.0, 760.0),
			Vector2(680.0, 1360.0),
			Vector2(1240.0, 1410.0),
			Vector2(2540.0, 740.0),
			Vector2(3080.0, 700.0),
			Vector2(2560.0, 1380.0),
			Vector2(3060.0, 1420.0),
		]
		for p: Vector2 in paddy_positions:
			draw_texture_rect(_tex_rice_paddy, Rect2(p.x - 80.0, p.y - 60.0, 160.0, 120.0), false, Color(1.0, 1.0, 1.0, 0.90))

	# 3-lane compacted dirt march roads
	for lane_y: float in [330.0, 1080.0, 1830.0]:
		if _tex_road != null:
			draw_texture_rect_region(_tex_road, Rect2(200.0, lane_y - 64.0, 3440.0, 128.0), Rect2(0.0, 0.0, 3440.0, 128.0))
		else:
			draw_rect(Rect2(200.0, lane_y - 46.0, 3440.0, 92.0), Color(0.36, 0.31, 0.22, 0.65), true)
			draw_rect(Rect2(200.0, lane_y - 26.0, 3440.0, 52.0), Color(0.45, 0.39, 0.28, 0.60), true)

	# Central river dividing East & West (4-frame animated downstream flow)
	if _sheet_river != null:
		var river_frame: int = int(floorf(_anim_time * 5.0)) % 4
		var src_x: float = float(river_frame) * 192.0
		var ry: float = 0.0
		while ry < MAP_SIZE.y:
			var seg_h: float = minf(256.0, MAP_SIZE.y - ry)
			draw_texture_rect_region(
				_sheet_river,
				Rect2(1824.0, ry, 192.0, seg_h),
				Rect2(src_x, 0.0, 192.0, seg_h)
			)
			ry += 256.0
	elif _tex_river != null:
		draw_texture_rect_region(_tex_river, Rect2(1824.0, 0.0, 192.0, MAP_SIZE.y), Rect2(0.0, 0.0, 192.0, MAP_SIZE.y))
	else:
		var river_rect: Rect2 = Rect2(1875.0, 0.0, 90.0, MAP_SIZE.y)
		draw_rect(Rect2(1863.0, 0.0, 114.0, MAP_SIZE.y), Color(0.42, 0.38, 0.28, 0.8), true)
		draw_rect(river_rect, Color(0.14, 0.38, 0.56, 0.92), true)
		draw_rect(Rect2(1905.0, 0.0, 30.0, MAP_SIZE.y), Color(0.22, 0.50, 0.70, 0.45), true)

	# Riverbank reeds along banks (avoiding the 3 bridge crossings)
	if _tex_reeds != null:
		var reed_y_list: Array[float] = [110.0, 510.0, 680.0, 860.0, 1260.0, 1450.0, 1620.0, 2000.0]
		for idx: int in range(reed_y_list.size()):
			var ry_pos: float = reed_y_list[idx]
			var lx: float = 1808.0 if idx % 2 == 0 else 1818.0
			var rx: float = 1974.0 if idx % 2 == 0 else 1966.0
			draw_texture_rect(_tex_reeds, Rect2(lx - 32.0, ry_pos - 32.0, 64.0, 64.0), false)
			draw_texture_rect(_tex_reeds, Rect2(rx - 32.0, ry_pos - 16.0, 64.0, 64.0), false)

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
		# Bamboo clumps framing the forest edges
		if _tex_bamboo != null:
			var bamboo_offsets: Array[Vector2] = [
				Vector2(rect.position.x + 36.0, rect.position.y + 38.0),
				Vector2(rect.end.x - 42.0, rect.position.y + 42.0),
				Vector2(rect.position.x + 42.0, rect.end.y - 36.0),
				Vector2(rect.end.x - 36.0, rect.end.y - 38.0),
			]
			for bp: Vector2 in bamboo_offsets:
				draw_texture_rect(_tex_bamboo, Rect2(bp.x - 44.0, bp.y - 44.0, 88.0, 88.0), false)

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

	# Animated 4-frame flickering camp braziers / fires with soft radial glow
	if _sheet_campfire != null:
		var fire_frame: int = int(floorf(_anim_time * 7.0)) % 4
		var glow_alphas: Array[float] = [0.065, 0.085, 0.075, 0.060]
		var fire_spots: Array[Vector2] = [
			Vector2(345.0, 960.0),
			Vector2(345.0, 1200.0),
			Vector2(3495.0, 960.0),
			Vector2(3495.0, 1200.0),
			Vector2(1780.0, 975.0),
			Vector2(2060.0, 975.0),
		]
		for fp: Vector2 in fire_spots:
			_draw_soft_glow(fp, 62.0, Color(1.0, 0.60, 0.18, glow_alphas[fire_frame]))
			draw_texture_rect_region(
				_sheet_campfire,
				Rect2(fp.x - 24.0, fp.y - 34.0, 48.0, 48.0),
				Rect2(float(fire_frame) * 64.0, 0.0, 64.0, 64.0)
			)

	# Warm atmospheric sunlight accents across key battlefield zones
	var sun_spots: Array[Vector2] = [
		Vector2(920.0, 1080.0),
		Vector2(1920.0, 1080.0),
		Vector2(2920.0, 1080.0),
		Vector2(1920.0, 330.0),
		Vector2(1920.0, 1830.0),
	]
	for sp: Vector2 in sun_spots:
		_draw_soft_glow(sp, 340.0, Color(1.0, 0.94, 0.72, 0.022))

	# Map border
	draw_rect(get_map_rect(), Color(0.65, 0.72, 0.62, 0.9), false, 6.0)


func _draw_soft_glow(center: Vector2, radius: float, base_color: Color) -> void:
	for step_idx: int in range(5):
		var frac: float = 1.0 - float(step_idx) * 0.17
		var alpha_scale: float = 0.35 + float(step_idx) * 0.16
		draw_circle(center, radius * frac, Color(base_color.r, base_color.g, base_color.b, base_color.a * alpha_scale))
