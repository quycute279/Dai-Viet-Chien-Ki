class_name MovementSystem
extends Node2D
## Moves units along WorldContract paths using WorldScale and terrain/external speed modifiers.

var _session: GameSession
var _army_manager: ArmyManager
var _world: WorldContract
var _world_scale: WorldScale


func setup(
	p_session: GameSession,
	p_army_manager: ArmyManager,
	p_world: WorldContract,
	p_world_scale: WorldScale
) -> void:
	_session = p_session
	_army_manager = p_army_manager
	_world = p_world
	_world_scale = p_world_scale


func set_world_contract(p_world: WorldContract) -> void:
	_world = p_world


func _physics_process(delta: float) -> void:
	if _session == null or _army_manager == null or _world_scale == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return

	var units: Array[UnitEntity] = _army_manager.get_all_living_units()
	for unit: UnitEntity in units:
		_process_unit_movement(unit, delta)
	_apply_separation(units, delta)
	_apply_building_collision(units)
	queue_redraw()


func _process_unit_movement(unit: UnitEntity, delta: float) -> void:
	if unit.definition == null:
		return
	if unit.order_state == UnitEntity.OrderState.IDLE or unit.order_state == UnitEntity.OrderState.HOLD:
		return

	# If attacking a specific living enemy, stop moving once in attack range.
	if unit.order_state == UnitEntity.OrderState.ATTACK and unit.target_entity_id >= 0:
		var target: UnitEntity = _army_manager.get_unit_entity(unit.target_entity_id)
		if target != null and target.alive:
			var range_px: float = _world_scale.meters_to_pixels(unit.definition.attack_range_meters)
			if unit.position.distance_to(target.position) <= range_px * 0.95:
				return
			# Refresh path if target moved noticeably from current path endpoint.
			if _world != null and (unit.path.is_empty() or unit.path[unit.path.size() - 1].distance_to(target.position) > 32.0):
				unit.path = _world.find_path(unit.position, target.position, unit.definition.unit_type)
				unit.path_index = 0
		else:
			unit.target_entity_id = -1

	if unit.path.is_empty() or unit.path_index >= unit.path.size():
		if unit.order_state == UnitEntity.OrderState.MOVE or unit.order_state == UnitEntity.OrderState.RETREAT or (unit.order_state == UnitEntity.OrderState.ATTACK and unit.target_entity_id < 0):
			unit.order_state = UnitEntity.OrderState.IDLE
			unit.path = PackedVector2Array()
			unit.path_index = 0
		return

	var speed_px: float = _compute_speed_pixels(unit)
	if speed_px <= 0.0:
		return

	var remaining_step: float = speed_px * delta
	while remaining_step > 0.0 and unit.path_index < unit.path.size():
		var waypoint: Vector2 = unit.path[unit.path_index]
		var to_wp: Vector2 = waypoint - unit.position
		var dist: float = to_wp.length()
		if dist <= 1.0:
			unit.position = waypoint
			unit.path_index += 1
			continue
		if dist <= remaining_step:
			unit.position = waypoint
			unit.facing = to_wp.normalized()
			unit.path_index += 1
			remaining_step -= dist
		else:
			var dir: Vector2 = to_wp / dist
			unit.position += dir * remaining_step
			unit.facing = dir
			remaining_step = 0.0

	if unit.path_index >= unit.path.size():
		if unit.order_state == UnitEntity.OrderState.MOVE or unit.order_state == UnitEntity.OrderState.RETREAT or (unit.order_state == UnitEntity.OrderState.ATTACK and unit.target_entity_id < 0):
			unit.order_state = UnitEntity.OrderState.IDLE
			unit.path = PackedVector2Array()
			unit.path_index = 0


func _compute_speed_pixels(unit: UnitEntity) -> float:
	var base_px: float = _world_scale.meters_to_pixels(unit.definition.speed_meters_per_second)
	var terrain_mult: float = 1.0
	if _world != null:
		var terrain: TerrainDefinition = _world.get_terrain_at(unit.position)
		if terrain != null:
			terrain_mult = terrain.movement_multiplier(unit.definition.unit_type)
	var ext: ExternalModifiers = _army_manager.get_combined_modifiers(unit.army_id)
	return maxf(0.0, base_px * terrain_mult * ext.speed_multiplier)


func _apply_separation(units: Array[UnitEntity], delta: float) -> void:
	var count: int = units.size()
	for i: int in count:
		var a: UnitEntity = units[i]
		var ra: float = a.get_radius()
		for j: int in range(i + 1, count):
			var b: UnitEntity = units[j]
			var min_dist: float = ra + b.get_radius() + 2.0
			var diff: Vector2 = b.position - a.position
			var dist_sq: float = diff.length_squared()
			if dist_sq >= min_dist * min_dist:
				continue
			var dir: Vector2 = diff.normalized() if dist_sq > 0.001 else Vector2.RIGHT.rotated(float(i + j) * 0.7)
			var dist: float = sqrt(dist_sq)
			var push: float = (min_dist - dist) * minf(1.0, delta * 8.0) * 0.5
			var next_a: Vector2 = a.position - dir * push
			var next_b: Vector2 = b.position + dir * push
			if _world == null or _world.is_navigable(next_a, a.definition.unit_type):
				a.position = next_a
			if _world == null or _world.is_navigable(next_b, b.definition.unit_type):
				b.position = next_b


func _apply_building_collision(units: Array[UnitEntity]) -> void:
	if _world == null or units.is_empty():
		return
	var capitals: Array[BuildingView] = _world.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAPITAL)
	var camps: Array[BuildingView] = _world.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP)
	for unit: UnitEntity in units:
		if not unit.alive or unit.definition == null:
			continue
		var r: float = unit.get_radius()
		for cap: BuildingView in capitals:
			_push_out_of_ellipse(unit, cap.position, 76.0 + r, 54.0 + r)
		for camp: BuildingView in camps:
			_push_out_of_ellipse(unit, camp.position, 48.0 + r, 36.0 + r)


func _push_out_of_ellipse(unit: UnitEntity, center: Vector2, rx: float, ry: float) -> void:
	var d: Vector2 = unit.position - center
	var nx: float = d.x / rx
	var ny: float = d.y / ry
	var norm_sq: float = nx * nx + ny * ny
	if norm_sq >= 1.0:
		return
	var out_dir: Vector2 = Vector2(nx, ny).normalized() if norm_sq > 0.0001 else Vector2.LEFT
	var target_pos: Vector2 = center + Vector2(out_dir.x * rx, out_dir.y * ry)
	if _world == null or _world.is_navigable(target_pos, unit.definition.unit_type):
		unit.position = target_pos


func _draw() -> void:
	if _army_manager == null:
		return
	for unit: UnitEntity in _army_manager.get_all_living_units():
		if not unit.selected or unit.path.is_empty() or unit.path_index >= unit.path.size():
			continue
		var pts: PackedVector2Array = PackedVector2Array([unit.position])
		for idx: int in range(unit.path_index, unit.path.size()):
			pts.append(unit.path[idx])
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.45, 0.95, 0.55, 0.55), 1.5)
			draw_circle(pts[pts.size() - 1], 4.0, Color(0.45, 0.95, 0.55, 0.75))
