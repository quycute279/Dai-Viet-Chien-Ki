class_name ArmyManager
extends ArmyContract
## Concrete ArmyContract owner: manages unit/army runtime state, population, modifiers, and orders.

const UNIT_ID_START: int = 1000
const ARMY_ID_START: int = 1

var _session: GameSession
var _rules: MatchRules
var _world: WorldContract
var _world_scale: WorldScale
var _units_parent: Node2D
var _catalog: UnitCatalog = UnitCatalog.new()

var _units: Dictionary[int, UnitEntity] = {}
var _armies: Dictionary[int, Dictionary] = {}  # army_id -> {team: TeamID, members: Array[int], modifiers: Dictionary[StringName, ExternalModifiers]}
var _initial_population: Dictionary[GameTypes.TeamID, int] = {}
var _next_unit_id: int = UNIT_ID_START
var _next_army_id: int = ARMY_ID_START
var _initialized: bool = false


func setup(
	p_session: GameSession,
	p_rules: MatchRules,
	p_world: WorldContract,
	p_world_scale: WorldScale,
	p_units_parent: Node2D
) -> void:
	_session = p_session
	_rules = p_rules
	_world = p_world
	_world_scale = p_world_scale
	_units_parent = p_units_parent
	_initialized = _session != null and _rules != null and _world_scale != null and _units_parent != null
	if _session != null:
		if not _session.state_changed.is_connected(_on_session_state_changed):
			_session.state_changed.connect(_on_session_state_changed)
		if not _session.session_reset.is_connected(_on_session_reset):
			_session.session_reset.connect(_on_session_reset)


func set_world_contract(p_world: WorldContract) -> void:
	_world = p_world


func create_army(team: GameTypes.TeamID) -> int:
	if not GameTypes.is_faction(team):
		return -1
	var aid: int = _next_army_id
	_next_army_id += 1
	_armies[aid] = {
		"team": team,
		"members": [] as Array[int],
		"modifiers": {} as Dictionary[StringName, ExternalModifiers],
	}
	return aid


func spawn_unit(
	team: GameTypes.TeamID,
	unit_type: GameTypes.UnitType,
	spawn_position: Vector2,
	army_id: int = -1,
	is_king: bool = false
) -> int:
	if not _initialized or not GameTypes.is_faction(team) or not spawn_position.is_finite():
		return -1
	var def: UnitDefinition = _catalog.get_definition(unit_type)
	if def == null:
		return -1
	var resolved_army_id: int = army_id
	if resolved_army_id >= 0:
		if not _armies.has(resolved_army_id) or _armies[resolved_army_id]["team"] != team:
			return -1
	else:
		resolved_army_id = create_army(team)

	var uid: int = _next_unit_id
	_next_unit_id += 1

	var unit: UnitEntity = UnitEntity.new()
	unit.name = "Unit_%d" % uid
	unit.setup(uid, resolved_army_id, team, def, spawn_position, is_king)
	_units_parent.add_child(unit)
	_units[uid] = unit

	var members: Array = _armies[resolved_army_id]["members"]
	members.append(uid)
	army_composition_changed.emit(resolved_army_id)
	return uid


func assign_unit_to_army(entity_id: int, new_army_id: int) -> bool:
	if not _units.has(entity_id) or not _armies.has(new_army_id):
		return false
	var unit: UnitEntity = _units[entity_id]
	if not unit.alive or unit.team != _armies[new_army_id]["team"]:
		return false
	var old_army_id: int = unit.army_id
	if old_army_id == new_army_id:
		return true
	if _armies.has(old_army_id):
		var old_members: Array = _armies[old_army_id]["members"]
		old_members.erase(entity_id)
		army_composition_changed.emit(old_army_id)
	unit.army_id = new_army_id
	var new_members: Array = _armies[new_army_id]["members"]
	new_members.append(entity_id)
	army_composition_changed.emit(new_army_id)
	return true


func get_unit_entity(entity_id: int) -> UnitEntity:
	return _units.get(entity_id, null)


func get_all_living_units() -> Array[UnitEntity]:
	var result: Array[UnitEntity] = []
	for unit: UnitEntity in _units.values():
		if unit.alive:
			result.append(unit)
	return result


func get_combined_modifiers(army_id: int) -> ExternalModifiers:
	var combined: ExternalModifiers = ExternalModifiers.new()
	if not _armies.has(army_id):
		return combined
	var mods_dict: Dictionary = _armies[army_id]["modifiers"]
	for mod: ExternalModifiers in mods_dict.values():
		combined.speed_multiplier *= mod.speed_multiplier
		combined.attack_multiplier *= mod.attack_multiplier
		combined.defense_multiplier *= mod.defense_multiplier
		combined.vision_multiplier *= mod.vision_multiplier
	return combined


func reset_all() -> void:
	for unit: UnitEntity in _units.values():
		if is_instance_valid(unit):
			unit.queue_free()
	_units.clear()
	_armies.clear()
	_initial_population.clear()
	_next_unit_id = UNIT_ID_START
	_next_army_id = ARMY_ID_START


# --- ArmyContract ---

func get_unit(entity_id: int) -> UnitView:
	if not _units.has(entity_id):
		return null
	return _units[entity_id].to_view()


func get_army(army_id: int) -> ArmyView:
	if not _armies.has(army_id):
		return null
	var army_data: Dictionary = _armies[army_id]
	var view: ArmyView = ArmyView.new()
	view.army_id = army_id
	view.team = army_data["team"]
	var members: PackedInt64Array = PackedInt64Array()
	var comp: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
	var food_req: int = 0
	for uid: int in army_data["members"]:
		var unit: UnitEntity = _units.get(uid, null)
		if unit != null and unit.alive and unit.definition != null:
			members.append(uid)
			comp[unit.definition.unit_type] += 1
			food_req += unit.definition.daily_food
	view.member_ids = members
	view.composition = comp
	view.daily_food_requirement = food_req
	return view


func get_team(entity_id: int) -> GameTypes.TeamID:
	if not _units.has(entity_id):
		return GameTypes.TeamID.NONE
	return _units[entity_id].team


func get_living_population(team: GameTypes.TeamID) -> int:
	if not _initialized or not GameTypes.is_faction(team):
		return -1
	var count: int = 0
	for unit: UnitEntity in _units.values():
		if not unit.alive or unit.team != team:
			continue
		if not _rules.supply_counts_toward_defeat and unit.definition != null and unit.definition.unit_type == GameTypes.UnitType.SUPPLY:
			continue
		count += 1
	return count


func get_initial_population(team: GameTypes.TeamID) -> int:
	if not _initialized or not GameTypes.is_faction(team):
		return -1
	return _initial_population.get(team, -1)


func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	if not _initialized or not center.is_finite() or not is_finite(radius_pixels) or radius_pixels < 0.0:
		return result
	var r_sq: float = radius_pixels * radius_pixels
	for unit: UnitEntity in _units.values():
		if not unit.alive:
			continue
		if team != GameTypes.TeamID.NONE and unit.team != team:
			continue
		if unit.position.distance_squared_to(center) <= r_sq:
			result.append(unit.entity_id)
	return result


func submit_command(command: GameCommand) -> bool:
	if not _initialized or _session.state != GameTypes.MatchState.PLAYING:
		return false
	if command == null or not command.is_valid():
		return false
	# Validate all recipients before mutating any state (atomic acceptance).
	var targets: Array[UnitEntity] = []
	for uid: int in command.recipient_ids:
		var unit: UnitEntity = _units.get(uid, null)
		if unit == null or not unit.alive or unit.team != command.issuing_team:
			return false
		targets.append(unit)

	var cmd_type: GameTypes.CommandType = command.command_type
	var target_pos: Vector2 = command.target_position
	var target_ent: int = command.target_entity_id

	for unit: UnitEntity in targets:
		_apply_command_to_unit(unit, cmd_type, target_pos, target_ent)
	return true


func apply_damage(entity_id: int, amount: float, _source_entity_id: int = -1) -> bool:
	if not _initialized or not is_finite(amount) or amount < 0.0:
		return false
	var unit: UnitEntity = _units.get(entity_id, null)
	if unit == null or not unit.alive:
		return false
	unit.apply_damage(amount)
	if not unit.alive:
		var aid: int = unit.army_id
		var u_team: GameTypes.TeamID = unit.team
		if _armies.has(aid):
			var members: Array = _armies[aid]["members"]
			members.erase(entity_id)
			army_composition_changed.emit(aid)
		unit.visible = false
		unit.selected = false
		unit_died.emit(entity_id, u_team, aid)
	return true


func set_external_modifiers(army_id: int, source: StringName, modifiers: ExternalModifiers) -> bool:
	if not _armies.has(army_id) or source == &"":
		return false
	var mods_dict: Dictionary = _armies[army_id]["modifiers"]
	if modifiers == null:
		mods_dict.erase(source)
		return true
	if not modifiers.is_valid():
		return false
	var copy: ExternalModifiers = ExternalModifiers.new()
	copy.speed_multiplier = modifiers.speed_multiplier
	copy.attack_multiplier = modifiers.attack_multiplier
	copy.defense_multiplier = modifiers.defense_multiplier
	copy.vision_multiplier = modifiers.vision_multiplier
	mods_dict[source] = copy
	return true


func _apply_command_to_unit(
	unit: UnitEntity,
	cmd_type: GameTypes.CommandType,
	target_pos: Vector2,
	target_ent: int
) -> void:
	match cmd_type:
		GameTypes.CommandType.STOP:
			unit.clear_orders()
		GameTypes.CommandType.HOLD:
			unit.clear_orders()
			unit.order_state = UnitEntity.OrderState.HOLD
		GameTypes.CommandType.MOVE, GameTypes.CommandType.CAPTURE, GameTypes.CommandType.RESUPPLY:
			unit.order_state = UnitEntity.OrderState.MOVE
			unit.target_position = target_pos
			unit.target_entity_id = target_ent
			_assign_path(unit, target_pos)
		GameTypes.CommandType.RETREAT:
			unit.order_state = UnitEntity.OrderState.RETREAT
			unit.target_position = target_pos
			unit.target_entity_id = -1
			_assign_path(unit, target_pos)
		GameTypes.CommandType.ATTACK:
			unit.order_state = UnitEntity.OrderState.ATTACK
			unit.target_position = target_pos
			unit.target_entity_id = target_ent
			var dest: Vector2 = target_pos
			if target_ent >= 0 and _units.has(target_ent) and _units[target_ent].alive:
				dest = _units[target_ent].position
			_assign_path(unit, dest)


func _assign_path(unit: UnitEntity, destination: Vector2) -> void:
	if _world == null or unit.definition == null:
		unit.path = PackedVector2Array()
		unit.path_index = 0
		return
	var computed: PackedVector2Array = _world.find_path(unit.position, destination, unit.definition.unit_type)
	unit.path = computed
	unit.path_index = 0


func _on_session_state_changed(previous: GameTypes.MatchState, current: GameTypes.MatchState) -> void:
	if previous == GameTypes.MatchState.PREPARATION and current == GameTypes.MatchState.PLAYING:
		_initial_population[GameTypes.TeamID.TEAM_A] = get_living_population(GameTypes.TeamID.TEAM_A)
		_initial_population[GameTypes.TeamID.TEAM_B] = get_living_population(GameTypes.TeamID.TEAM_B)


func _on_session_reset() -> void:
	reset_all()
