class_name AIController
extends Node
## Tactical AI for TEAM_B: recruits units and dispatches idle forces to capture camps or engage enemies.

@export var enabled: bool = true
@export var controlled_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_B
@export var think_interval: float = 2.5

var _session: GameSession
var _world_manager: WorldManager
var _army_manager: ArmyManager
var _catalog: UnitCatalog = UnitCatalog.new()
var _timer: float = 0.0
var _recruit_cycle: int = 0


func setup(p_session: GameSession, p_world_manager: WorldManager, p_army_manager: ArmyManager) -> void:
	_session = p_session
	_world_manager = p_world_manager
	_army_manager = p_army_manager
	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)


func _process(delta: float) -> void:
	if not enabled or _session == null or _world_manager == null or _army_manager == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return
	_timer += delta
	if _timer < think_interval:
		return
	_timer = 0.0
	_think()


func _think() -> void:
	_try_recruit()
	_command_idle_units()


func set_difficulty(diff: int) -> void:
	match diff:
		0:
			think_interval = 4.5
		2:
			think_interval = 1.4
		_:
			think_interval = 2.5


func _try_recruit() -> void:
	var capitals: Array[BuildingView] = _world_manager.query_buildings(controlled_team, GameTypes.BuildingType.CAPITAL)
	if capitals.is_empty():
		return
	var cap: BuildingView = capitals[0]
	var order: Array[GameTypes.UnitType] = [
		GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.ARCHER,
		GameTypes.UnitType.CAVALRY,
		GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.CAVALRY,
	]
	var next_type: GameTypes.UnitType = order[_recruit_cycle % order.size()]
	var def: UnitDefinition = _catalog.get_definition(next_type)
	if def == null:
		return
	var food: int = _world_manager.get_stock(cap.storage_id, GameTypes.ResourceType.FOOD)
	var mat: int = _world_manager.get_stock(cap.storage_id, GameTypes.ResourceType.MATERIEL)
	if food < def.recruitment_food or mat < def.recruitment_materiel:
		return
	var offset_x: float = -70.0 if controlled_team == GameTypes.TeamID.TEAM_B else 70.0
	if _world_manager.consume_stock(cap.storage_id, GameTypes.ResourceType.FOOD, def.recruitment_food):
		_world_manager.consume_stock(cap.storage_id, GameTypes.ResourceType.MATERIEL, def.recruitment_materiel)
		var offset: Vector2 = Vector2(offset_x, randf_range(-90.0, 90.0))
		_army_manager.spawn_unit(controlled_team, next_type, cap.position + offset)
		_recruit_cycle += 1


func _command_idle_units() -> void:
	var idle_units: Array[UnitEntity] = []
	for unit: UnitEntity in _army_manager.get_all_living_units():
		if unit.team != controlled_team or unit.is_king:
			continue
		if unit.definition != null and unit.definition.unit_type == GameTypes.UnitType.SUPPLY:
			continue
		if unit.order_state == UnitEntity.OrderState.IDLE:
			idle_units.append(unit)

	if idle_units.size() >= 2:
		# Dispatch squads of up to 4 units across different uncaptured camps
		var squad_size: int = mini(4, maxi(2, idle_units.size() / 2)) if idle_units.size() >= 6 else idle_units.size()
		var idx: int = 0
		var camp_offset: int = 0
		while idx < idle_units.size():
			var end_idx: int = mini(idx + squad_size, idle_units.size())
			var squad_ids: PackedInt64Array = PackedInt64Array()
			var center: Vector2 = Vector2.ZERO
			for j: int in range(idx, end_idx):
				squad_ids.append(idle_units[j].entity_id)
				center += idle_units[j].position
			center /= float(squad_ids.size())
			var target_pos: Vector2 = _pick_target(center, camp_offset)
			var cmd: GameCommand = GameCommand.new()
			cmd.command_type = GameTypes.CommandType.ATTACK
			cmd.issuing_team = controlled_team
			cmd.recipient_ids = squad_ids
			cmd.target_position = target_pos
			_army_manager.submit_command(cmd)
			idx = end_idx
			camp_offset += 1

	_command_supply_and_king()


func _command_supply_and_king() -> void:
	var capitals: Array[BuildingView] = _world_manager.query_buildings(controlled_team, GameTypes.BuildingType.CAPITAL)
	if capitals.is_empty():
		return
	var cap_pos: Vector2 = capitals[0].position
	var front_center: Vector2 = Vector2.ZERO
	var front_count: int = 0
	var idle_supply: PackedInt64Array = PackedInt64Array()
	var idle_kings: PackedInt64Array = PackedInt64Array()
	for unit: UnitEntity in _army_manager.get_all_living_units():
		if unit.team != controlled_team:
			continue
		if unit.is_king:
			if unit.order_state == UnitEntity.OrderState.IDLE:
				idle_kings.append(unit.entity_id)
		elif unit.definition != null and unit.definition.unit_type == GameTypes.UnitType.SUPPLY:
			if unit.order_state == UnitEntity.OrderState.IDLE:
				idle_supply.append(unit.entity_id)
		else:
			front_center += unit.position
			front_count += 1

	if not idle_supply.is_empty():
		var supply_target: Vector2 = cap_pos + Vector2(-120.0, 0.0)
		if front_count > 0:
			front_center /= float(front_count)
			supply_target = front_center.lerp(cap_pos, 0.25)
		var scmd: GameCommand = GameCommand.new()
		scmd.command_type = GameTypes.CommandType.MOVE
		scmd.issuing_team = controlled_team
		scmd.recipient_ids = idle_supply
		scmd.target_position = supply_target
		_army_manager.submit_command(scmd)

	if not idle_kings.is_empty():
		var patrol_y: float = 110.0 if (int(Time.get_ticks_msec() / 3000) % 2 == 0) else -110.0
		var kcmd: GameCommand = GameCommand.new()
		kcmd.command_type = GameTypes.CommandType.MOVE
		kcmd.issuing_team = controlled_team
		kcmd.recipient_ids = idle_kings
		kcmd.target_position = cap_pos + Vector2(-170.0, patrol_y)
		_army_manager.submit_command(kcmd)


func _pick_target(from_pos: Vector2, rank_skip: int = 0) -> Vector2:
	# 1. Engage nearby visible/close enemies first if within 360px
	var enemy_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A if controlled_team == GameTypes.TeamID.TEAM_B else GameTypes.TeamID.TEAM_B
	var nearest_enemy_pos: Vector2 = Vector2.ZERO
	var nearest_enemy_d: float = 360.0 * 360.0
	for u: UnitEntity in _army_manager.get_all_living_units():
		if u.team == enemy_team and u.alive:
			var d: float = from_pos.distance_squared_to(u.position)
			if d < nearest_enemy_d:
				nearest_enemy_d = d
				nearest_enemy_pos = u.position
	if nearest_enemy_d < 360.0 * 360.0:
		return nearest_enemy_pos

	# 2. Sweep all unowned/enemy camps sorted by distance (spread squads across camps)
	var camps: Array[BuildingView] = _world_manager.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP)
	var candidates: Array[Dictionary] = []
	for c: BuildingView in camps:
		if c.owner != controlled_team:
			candidates.append({"pos": c.position, "d": from_pos.distance_squared_to(c.position)})
	if not candidates.is_empty():
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
		var chosen: Vector2 = candidates[mini(rank_skip, candidates.size() - 1)]["pos"]
		var approach: Vector2 = (from_pos - chosen).normalized()
		if approach.length_squared() < 0.01:
			approach = Vector2.RIGHT
		return chosen + approach * 64.0

	# 3. Once all camps are captured, march on enemy Capital
	var enemy_caps: Array[BuildingView] = _world_manager.query_buildings(enemy_team, GameTypes.BuildingType.CAPITAL)
	if not enemy_caps.is_empty():
		var cap_pos: Vector2 = enemy_caps[0].position
		var approach_cap: Vector2 = (from_pos - cap_pos).normalized()
		return cap_pos + approach_cap * 88.0
	return Vector2(260.0, 1080.0)


func _on_session_reset() -> void:
	_timer = 0.0
	_recruit_cycle = 0
