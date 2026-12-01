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
		GameTypes.UnitType.ELEPHANT,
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
	var idle_ids: PackedInt64Array = PackedInt64Array()
	var center: Vector2 = Vector2.ZERO
	for unit: UnitEntity in _army_manager.get_all_living_units():
		if unit.team != controlled_team or unit.is_king:
			continue
		if unit.definition != null and unit.definition.unit_type == GameTypes.UnitType.SUPPLY:
			continue
		if unit.order_state == UnitEntity.OrderState.IDLE:
			idle_ids.append(unit.entity_id)
			center += unit.position

	if idle_ids.size() < 2:
		return
	center /= float(idle_ids.size())

	var target_pos: Vector2 = _pick_target(center)
	var cmd: GameCommand = GameCommand.new()
	cmd.command_type = GameTypes.CommandType.ATTACK
	cmd.issuing_team = controlled_team
	cmd.recipient_ids = idle_ids
	cmd.target_position = target_pos
	_army_manager.submit_command(cmd)


func _pick_target(from_pos: Vector2) -> Vector2:
	var camps: Array[BuildingView] = _world_manager.query_buildings(GameTypes.TeamID.NONE, GameTypes.BuildingType.CAMP)
	var best_pos: Vector2 = Vector2(260.0, 1080.0)
	var best_d: float = INF
	for c: BuildingView in camps:
		if c.owner != controlled_team:
			var d: float = from_pos.distance_squared_to(c.position)
			if d < best_d:
				best_d = d
				best_pos = c.position
	if best_d < INF:
		return best_pos

	var enemy_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A if controlled_team == GameTypes.TeamID.TEAM_B else GameTypes.TeamID.TEAM_B
	var enemy_caps: Array[BuildingView] = _world_manager.query_buildings(enemy_team, GameTypes.BuildingType.CAPITAL)
	if not enemy_caps.is_empty():
		return enemy_caps[0].position
	return best_pos


func _on_session_reset() -> void:
	_timer = 0.0
	_recruit_cycle = 0
