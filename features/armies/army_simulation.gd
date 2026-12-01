class_name ArmySimulation
extends ArmyContract
## Concrete A authority. No dependency on B implementations, scenes, input, or presentation.

signal unit_spawned(entity_id: int)
signal unit_removed(entity_id: int)
signal unit_changed(entity_id: int)
signal behavior_changed(entity_id: int, previous: StringName, current: StringName)
signal command_accepted(recipient_ids: PackedInt64Array, destination: Vector2)
signal movement_finished(entity_id: int, reached: bool)
signal attack_performed(attacker_id: int, target_id: int, from: Vector2, to: Vector2, ranged: bool, damage: float)
signal damaged(entity_id: int, amount: float)
signal battlefield_reset

var _world: WorldContract
var _session: GameSession
var _scale: WorldScale
var _tuning: ArmyCombatTuning
var _units: Dictionary[int, UnitRuntime] = {}
var _armies: Dictionary[int, ArmyRecord] = {}
var _targets: Dictionary[int, DamageableTarget] = {}
var _spatial: UnitSpatialIndex = UnitSpatialIndex.new()
var _initial: PackedInt32Array = PackedInt32Array([-1, -1])
var _next_entity_id: int = 0
var _entity_id_limit: int = 0
var _first_entity_id: int = 0
var _next_army_id: int = 0
var _path_queue: Array[int] = []
var _queued_paths: Dictionary[int, bool] = {}
var _visibility: Callable
var _initialized: bool = false
var _paths_requested: int = 0
var _searches: int = 0
var _hits: int = 0


func initialize(world: WorldContract, session: GameSession, scale: WorldScale, tuning: ArmyCombatTuning, first_entity_id: int = 0, entity_id_limit: int = 1000000, visibility: Callable = Callable()) -> bool:
	if _initialized or world == null or session == null or not session.is_initialized or scale == null or not scale.is_valid() or tuning == null or not tuning.is_valid():
		return false
	if session.state != GameTypes.MatchState.PREPARATION or first_entity_id < 0 or entity_id_limit <= first_entity_id:
		return false
	_world = world
	_session = session
	_scale = scale
	_tuning = tuning
	_visibility = visibility
	_first_entity_id = first_entity_id
	_next_entity_id = first_entity_id
	_entity_id_limit = entity_id_limit
	_spatial.cell_size = scale.meters_to_pixels(tuning.spatial_cell_meters)
	session.state_changed.connect(_on_session_state)
	session.session_reset.connect(reset_battlefield)
	_initialized = true
	return true


func _physics_process(delta: float) -> void:
	simulate(delta)


func is_ready_for_integration() -> bool:
	return _initialized and is_instance_valid(_world) and is_instance_valid(_session)


func _playing() -> bool:
	return is_ready_for_integration() and _session.state == GameTypes.MatchState.PLAYING


func _mutable() -> bool:
	return is_ready_for_integration() and (_session.state == GameTypes.MatchState.PREPARATION or _playing())


func spawn_unit(definition: UnitDefinition, team: GameTypes.TeamID, position: Vector2, army_id: int = -1) -> int:
	if not _mutable() or definition == null or not GameTypes.is_faction(team) or not position.is_finite() or _next_entity_id >= _entity_id_limit:
		return -1
	if not _valid_definition(definition) or not _world.is_navigable(position, definition.unit_type) or _world.get_terrain_at(position) == null:
		return -1
	if army_id != -1 and (not _armies.has(army_id) or _armies[army_id].team != team):
		return -1
	var id: int = _next_entity_id
	_next_entity_id += 1
	var unit: UnitRuntime = UnitRuntime.new(id, team, definition, position, _tuning)
	_units[id] = unit
	_spatial.update(id, position)
	if army_id != -1:
		_assign_member(unit, _armies[army_id])
		_armies[army_id].initial_population += 1
		army_composition_changed.emit(army_id)
	unit_spawned.emit(id)
	return id


func _valid_definition(definition: UnitDefinition) -> bool:
	if not GameTypes.UnitType.values().has(definition.unit_type) or definition.max_health <= 0.0 or definition.base_morale > 100.0 or definition.daily_food < 0:
		return false
	for value: float in [definition.max_health, definition.attack, definition.defense, definition.speed_meters_per_second, definition.attacks_per_second, definition.attack_range_meters, definition.base_morale, definition.vision_meters]:
		if not is_finite(value) or value < 0.0:
			return false
	return true


func get_unit(entity_id: int) -> UnitView:
	if not _units.has(entity_id):
		return null
	var unit: UnitRuntime = _units[entity_id]
	var view: UnitView = UnitView.new()
	view.entity_id = unit.entity_id
	view.army_id = unit.army_id
	view.team = unit.team
	view.unit_type = unit.definition.unit_type
	view.position = unit.position
	view.health = unit.health.current
	view.alive = unit.health.is_alive()
	return view


func get_unit_status(entity_id: int) -> UnitStatus:
	if not _units.has(entity_id):
		return null
	var unit: UnitRuntime = _units[entity_id]
	var result: UnitStatus = UnitStatus.new()
	result.unit = get_unit(entity_id)
	result.display_name = unit.definition.display_name
	result.maximum_health = unit.health.maximum
	result.morale = unit.morale.current()
	result.maximum_morale = unit.morale.maximum
	result.morale_state = unit.morale.state(_tuning)
	result.command = unit.command
	result.attack_move = unit.attack_move
	result.behavior = unit.state
	result.ammunition = unit.ammunition
	result.ammunition_capacity = _tuning.archer_ammunition if unit.definition.unit_type == GameTypes.UnitType.ARCHER else 0
	result.daily_food = unit.definition.daily_food
	result.destination = unit.motion.destination
	result.moving = unit.motion.active
	result.velocity = unit.motion.velocity
	result.charging = unit.charge_remaining > 0.0
	result.target_id = unit.target_id
	result.stats = _effective_stats(unit)
	return result


func get_unit_ids(team: GameTypes.TeamID = GameTypes.TeamID.NONE) -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	for unit: UnitRuntime in _units.values():
		if team == GameTypes.TeamID.NONE or team == unit.team:
			result.append(unit.entity_id)
	return result


func get_team(entity_id: int) -> GameTypes.TeamID:
	return _units[entity_id].team if _units.has(entity_id) else GameTypes.TeamID.NONE


func get_living_population(team: GameTypes.TeamID) -> int:
	if not _initialized or not GameTypes.is_faction(team):
		return -1
	var count: int = 0
	for unit: UnitRuntime in _units.values():
		if unit.team == team:
			count += 1
	return count


func get_initial_population(team: GameTypes.TeamID) -> int:
	return _initial[team] if _initialized and GameTypes.is_faction(team) else -1


func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	if not _initialized or not center.is_finite() or not is_finite(radius_pixels) or radius_pixels < 0.0 or (team != GameTypes.TeamID.NONE and not GameTypes.is_faction(team)):
		return result
	for id: int in _spatial.candidates(center, radius_pixels):
		var unit: UnitRuntime = _units.get(id)
		if unit != null and (team == GameTypes.TeamID.NONE or team == unit.team) and center.distance_squared_to(unit.position) <= radius_pixels * radius_pixels:
			result.append(id)
	return result


func create_army(team: GameTypes.TeamID, display_name: String, member_ids: PackedInt64Array) -> int:
	if not _mutable() or not GameTypes.is_faction(team) or not _validate_members(member_ids, team):
		return -1
	var army: ArmyRecord = ArmyRecord.new()
	army.army_id = _next_army_id
	_next_army_id += 1
	army.team = team
	army.display_name = display_name.strip_edges()
	if army.display_name.is_empty():
		army.display_name = "Army %d" % army.army_id
	_armies[army.army_id] = army
	for id: int in member_ids:
		var unit: UnitRuntime = _units[id]
		if unit.army_id != -1:
			_detach_member(unit, true)
		_assign_member(unit, army)
	army.initial_population = member_ids.size()
	army_composition_changed.emit(army.army_id)
	return army.army_id


func _validate_members(ids: PackedInt64Array, team: GameTypes.TeamID) -> bool:
	if ids.is_empty():
		return false
	var seen: Dictionary[int, bool] = {}
	for id: int in ids:
		if not _units.has(id) or _units[id].team != team or seen.has(id):
			return false
		seen[id] = true
	return true


func _assign_member(unit: UnitRuntime, army: ArmyRecord) -> void:
	unit.army_id = army.army_id
	army.members.append(unit.entity_id)
	for source: StringName in army.morale_penalties:
		unit.morale.penalties[source] = army.morale_penalties[source]


func _detach_member(unit: UnitRuntime, transfer: bool) -> void:
	var previous: int = unit.army_id
	if not _armies.has(previous):
		unit.army_id = -1
		return
	var army: ArmyRecord = _armies[previous]
	var index: int = army.members.find(unit.entity_id)
	if index >= 0:
		army.members.remove_at(index)
	if transfer:
		army.initial_population = maxi(army.casualties, army.initial_population - 1)
	for source: StringName in army.morale_penalties:
		unit.morale.penalties.erase(source)
	unit.army_id = -1
	if army.members.is_empty():
		_armies.erase(previous)
	army_composition_changed.emit(previous)


func add_unit_to_army(entity_id: int, army_id: int) -> bool:
	if not _mutable() or not _units.has(entity_id) or not _armies.has(army_id):
		return false
	var unit: UnitRuntime = _units[entity_id]
	var army: ArmyRecord = _armies[army_id]
	if unit.team != army.team:
		return false
	if unit.army_id == army_id:
		return true
	_detach_member(unit, true)
	_assign_member(unit, army)
	army.initial_population += 1
	army_composition_changed.emit(army_id)
	return true


func remove_unit_from_army(entity_id: int) -> bool:
	if not _mutable() or not _units.has(entity_id):
		return false
	_detach_member(_units[entity_id], true)
	return true


func split_army(army_id: int, members: PackedInt64Array, display_name: String = "Split army") -> int:
	if not _mutable() or not _armies.has(army_id) or not _validate_members(members, _armies[army_id].team):
		return -1
	var source: ArmyRecord = _armies[army_id]
	if members.size() >= source.members.size():
		return -1
	for id: int in members:
		if _units[id].army_id != army_id:
			return -1
	var new_id: int = create_army(source.team, display_name, members)
	var destination: ArmyRecord = _armies[new_id]
	for key: StringName in source.modifiers:
		destination.modifiers[key] = _copy_modifiers(source.modifiers[key])
	for key: StringName in source.morale_penalties:
		destination.morale_penalties[key] = source.morale_penalties[key]
		for id: int in members:
			_units[id].morale.penalties[key] = source.morale_penalties[key]
	army_composition_changed.emit(new_id)
	return new_id


func merge_armies(destination_id: int, source_id: int) -> bool:
	if not _mutable() or destination_id == source_id or not _armies.has(destination_id) or not _armies.has(source_id):
		return false
	var destination: ArmyRecord = _armies[destination_id]
	var source: ArmyRecord = _armies[source_id]
	if destination.team != source.team or not _same_policies(destination, source):
		return false
	var members: PackedInt64Array = source.members.duplicate()
	destination.initial_population += source.initial_population
	destination.casualties += source.casualties
	for id: int in members:
		_units[id].army_id = destination_id
		destination.members.append(id)
	_armies.erase(source_id)
	army_composition_changed.emit(source_id)
	army_composition_changed.emit(destination_id)
	return true


func _same_policies(a: ArmyRecord, b: ArmyRecord) -> bool:
	if a.morale_penalties != b.morale_penalties or a.modifiers.size() != b.modifiers.size():
		return false
	for key: StringName in a.modifiers:
		if not b.modifiers.has(key):
			return false
		var x: ExternalModifiers = a.modifiers[key]
		var y: ExternalModifiers = b.modifiers[key]
		if x.attack_multiplier != y.attack_multiplier or x.speed_multiplier != y.speed_multiplier or x.defense_multiplier != y.defense_multiplier or x.vision_multiplier != y.vision_multiplier:
			return false
	return true


func get_army(army_id: int) -> ArmyView:
	if not _armies.has(army_id):
		return null
	var army: ArmyRecord = _armies[army_id]
	var result: ArmyView = ArmyView.new()
	result.army_id = army_id
	result.team = army.team
	result.member_ids = army.members.duplicate()
	for id: int in army.members:
		var unit: UnitRuntime = _units[id]
		result.composition[unit.definition.unit_type] += 1
		result.daily_food_requirement += unit.definition.daily_food
	return result


func get_army_status(army_id: int) -> ArmyStatus:
	if not _armies.has(army_id):
		return null
	var army: ArmyRecord = _armies[army_id]
	var result: ArmyStatus = ArmyStatus.new()
	result.army = get_army(army_id)
	result.display_name = army.display_name
	result.initial_population = army.initial_population
	result.casualties = army.casualties
	for id: int in army.members:
		var unit: UnitRuntime = _units[id]
		result.centroid += unit.position
		result.health += unit.health.current
		result.maximum_health += unit.health.maximum
		result.average_morale += unit.morale.current()
	if not army.members.is_empty():
		result.centroid /= army.members.size()
		result.average_morale /= army.members.size()
	return result


func get_army_ids(team: GameTypes.TeamID = GameTypes.TeamID.NONE) -> PackedInt64Array:
	var result: PackedInt64Array = PackedInt64Array()
	for army: ArmyRecord in _armies.values():
		if team == GameTypes.TeamID.NONE or army.team == team:
			result.append(army.army_id)
	return result


func submit_army_command(army_id: int, command: GameCommand) -> bool:
	if command == null or not _armies.has(army_id):
		return false
	var payload: GameCommand = _copy_command(command)
	payload.recipient_ids = _armies[army_id].members.duplicate()
	return submit_command(payload)


func submit_command(command: GameCommand) -> bool:
	return _submit(command, false)


func submit_attack_move(command: GameCommand) -> bool:
	if command == null or command.command_type != GameTypes.CommandType.MOVE:
		return false
	return _submit(command, true)


func _submit(command: GameCommand, attack_move: bool) -> bool:
	if not _playing() or command == null or not command.is_valid():
		return false
	if command.command_type not in [GameTypes.CommandType.MOVE, GameTypes.CommandType.ATTACK, GameTypes.CommandType.HOLD, GameTypes.CommandType.RETREAT, GameTypes.CommandType.STOP]:
		return false
	for id: int in command.recipient_ids:
		if not _units.has(id) or _units[id].team != command.issuing_team:
			return false
		var unit: UnitRuntime = _units[id]
		if unit.morale.routed and command.command_type not in [GameTypes.CommandType.RETREAT, GameTypes.CommandType.STOP]:
			return false
		if command.command_type == GameTypes.CommandType.ATTACK and (not _can_attack(unit) or not _valid_enemy(unit, command.target_entity_id)):
			return false
	var payload: GameCommand = _copy_command(command)
	var destinations: PackedVector2Array = PackedVector2Array()
	if payload.command_type == GameTypes.CommandType.MOVE or payload.command_type == GameTypes.CommandType.RETREAT:
		var centroid: Vector2 = Vector2.ZERO
		for id: int in payload.recipient_ids:
			centroid += _units[id].position
		centroid /= payload.recipient_ids.size()
		destinations = FormationLayout.destinations(payload.recipient_ids.size(), payload.target_position, _tuning.formation_width, _scale.meters_to_pixels(_tuning.formation_spacing_meters), payload.target_position - centroid)
		var used: PackedVector2Array = PackedVector2Array()
		for index: int in destinations.size():
			var point: Vector2 = _valid_formation_slot(destinations[index], _units[payload.recipient_ids[index]].definition.unit_type, used)
			if not point.is_finite():
				return false
			destinations[index] = point
			used.append(point)
	for index: int in payload.recipient_ids.size():
		var unit: UnitRuntime = _units[payload.recipient_ids[index]]
		unit.command = payload.command_type
		unit.attack_move = attack_move
		unit.explicit_order = true
		unit.target_id = payload.target_entity_id if payload.command_type == GameTypes.CommandType.ATTACK else -1
		unit.chase_seconds = 0.0
		unit.anchor = unit.position
		unit.motion.cancel()
		unit.charge_remaining = 0.0
		if not destinations.is_empty():
			unit.order_destination = destinations[index]
			_request_motion(unit, destinations[index])
			_set_state(unit, &"retreating" if payload.command_type == GameTypes.CommandType.RETREAT else &"moving")
		elif payload.command_type == GameTypes.CommandType.HOLD:
			_set_state(unit, &"holding")
		elif payload.command_type == GameTypes.CommandType.ATTACK:
			_set_state(unit, &"seeking")
		else:
			_set_state(unit, &"idle")
		# Cooldown deliberately survives all orders and target switches.
		unit_changed.emit(unit.entity_id)
	command_accepted.emit(payload.recipient_ids.duplicate(), payload.target_position)
	return true


func _valid_formation_slot(point: Vector2, type: GameTypes.UnitType, used: PackedVector2Array) -> Vector2:
	var spacing: float = _scale.meters_to_pixels(_tuning.formation_spacing_meters)
	for ring: int in range(0, 9):
		var samples: int = 1 if ring == 0 else ring * 8
		for index: int in samples:
			var candidate: Vector2 = point + Vector2.from_angle(TAU * float(index) / samples) * float(ring) * spacing
			if not _world.is_navigable(candidate, type) or _world.get_terrain_at(candidate) == null:
				continue
			var available: bool = true
			for other: Vector2 in used:
				if candidate.distance_squared_to(other) < spacing * spacing * 0.25:
					available = false
					break
			if available:
				return candidate
	return Vector2(INF, INF)


func _copy_command(source: GameCommand) -> GameCommand:
	var result: GameCommand = GameCommand.new()
	result.command_type = source.command_type
	result.issuing_team = source.issuing_team
	result.recipient_ids = source.recipient_ids.duplicate()
	result.target_position = source.target_position
	result.target_entity_id = source.target_entity_id
	return result


func _copy_modifiers(source: ExternalModifiers) -> ExternalModifiers:
	var result: ExternalModifiers = ExternalModifiers.new()
	result.attack_multiplier = source.attack_multiplier
	result.defense_multiplier = source.defense_multiplier
	result.speed_multiplier = source.speed_multiplier
	result.vision_multiplier = source.vision_multiplier
	return result


func set_external_modifiers(army_id: int, source: StringName, modifiers: ExternalModifiers) -> bool:
	if not _initialized or not _armies.has(army_id) or source.is_empty() or (modifiers != null and not modifiers.is_valid()):
		return false
	if modifiers == null:
		_armies[army_id].modifiers.erase(source)
	else:
		_armies[army_id].modifiers[source] = _copy_modifiers(modifiers)
	army_composition_changed.emit(army_id)
	return true


func set_unit_modifiers(entity_id: int, source: StringName, modifiers: ExternalModifiers) -> bool:
	if not _units.has(entity_id) or source.is_empty() or (modifiers != null and not modifiers.is_valid()):
		return false
	if modifiers == null:
		_units[entity_id].modifiers.erase(source)
	else:
		_units[entity_id].modifiers[source] = _copy_modifiers(modifiers)
	unit_changed.emit(entity_id)
	return true


func _effective_stats(unit: UnitRuntime) -> UnitStats:
	var result: UnitStats = UnitStats.new()
	var definition: UnitDefinition = unit.definition
	result.attack = definition.attack * unit.morale.attack_multiplier(_tuning)
	result.defense = definition.defense
	result.speed = _scale.meters_to_pixels(definition.speed_meters_per_second) * unit.morale.speed_multiplier(_tuning)
	result.attack_range = _scale.meters_to_pixels(definition.attack_range_meters)
	result.attacks_per_second = definition.attacks_per_second
	result.vision = _scale.meters_to_pixels(definition.vision_meters)
	var terrain: TerrainDefinition = _world.get_terrain_at(unit.position)
	var terrain_combat: ExternalModifiers = _world.get_combat_modifiers(unit.position, definition.unit_type)
	result.terrain_known = terrain != null and terrain_combat != null and terrain_combat.is_valid()
	if terrain != null:
		result.speed *= maxf(0.0, terrain.movement_multiplier(definition.unit_type))
		if terrain.terrain_type == GameTypes.TerrainType.FOREST and definition.unit_type == GameTypes.UnitType.ARCHER:
			result.attack_range *= _tuning.forest_archer_range
	else:
		result.speed = 0.0
	if terrain_combat != null and terrain_combat.is_valid():
		_apply_stats(result, terrain_combat)
	for modifier: ExternalModifiers in unit.modifiers.values():
		_apply_stats(result, modifier)
	if _armies.has(unit.army_id):
		for modifier: ExternalModifiers in _armies[unit.army_id].modifiers.values():
			_apply_stats(result, modifier)
	if definition.unit_type == GameTypes.UnitType.INFANTRY and unit.command == GameTypes.CommandType.HOLD:
		result.defense *= _tuning.infantry_hold_defense
	if unit.charge_remaining > 0.0:
		result.attack *= _tuning.charge_attack
		result.speed *= _tuning.charge_speed
	return result


func _apply_stats(stats: UnitStats, modifier: ExternalModifiers) -> void:
	stats.attack *= modifier.attack_multiplier
	stats.defense *= modifier.defense_multiplier
	stats.speed *= modifier.speed_multiplier
	stats.vision *= modifier.vision_multiplier


func apply_damage(entity_id: int, amount: float, source_entity_id: int = -1) -> bool:
	if not _playing() or not _units.has(entity_id) or not is_finite(amount) or amount < 0.0 or source_entity_id < -1:
		return false
	var unit: UnitRuntime = _units[entity_id]
	if source_entity_id >= 0:
		if not _target_exists(source_entity_id) or _target_team(source_entity_id) == unit.team:
			return false
	unit.health.damage(amount)
	if amount > 0.0:
		unit.since_combat = 0.0
	if not unit.health.is_alive():
		_remove_unit(entity_id, true)
	damaged.emit(entity_id, amount)
	unit_changed.emit(entity_id)
	return true


func despawn_unit(entity_id: int) -> bool:
	if not _mutable() or not _units.has(entity_id):
		return false
	_remove_unit(entity_id, false)
	return true


func _remove_unit(entity_id: int, killed: bool) -> void:
	var unit: UnitRuntime = _units[entity_id]
	var army_id: int = unit.army_id
	var survivors: PackedInt64Array = PackedInt64Array()
	if _armies.has(army_id):
		if killed:
			_armies[army_id].casualties += 1
			survivors = _armies[army_id].members.duplicate()
	unit.health.current = 0.0
	unit.motion.cancel()
	unit.target_id = -1
	_set_state(unit, &"dead")
	_units.erase(entity_id)
	_spatial.remove(entity_id)
	_detach_member(unit, not killed)
	for other: UnitRuntime in _units.values():
		if other.target_id == entity_id:
			other.target_id = -1
			other.motion.cancel()
			_set_state(other, &"seeking")
	if killed:
		for id: int in survivors:
			if _units.has(id):
				_units[id].morale.change(-_tuning.casualty_morale_loss)
				_update_routing(_units[id])
		unit_died.emit(entity_id, unit.team, army_id)
	unit_removed.emit(entity_id)


func heal_unit(entity_id: int, amount: float) -> float:
	if not _playing() or not _units.has(entity_id) or not is_finite(amount) or amount < 0.0:
		return 0.0
	var restored: float = _units[entity_id].health.heal(amount)
	unit_changed.emit(entity_id)
	return restored


func replenish_ammunition(entity_id: int, amount: int) -> int:
	if not _mutable() or not _units.has(entity_id) or amount < 0 or _units[entity_id].definition.unit_type != GameTypes.UnitType.ARCHER:
		return 0
	var unit: UnitRuntime = _units[entity_id]
	var added: int = mini(amount, _tuning.archer_ammunition - unit.ammunition)
	unit.ammunition += added
	unit_changed.emit(entity_id)
	return added


func set_initial_ammunition(entity_id: int, amount: int) -> bool:
	if not _mutable() or _session.state != GameTypes.MatchState.PREPARATION or not _units.has(entity_id) or amount < 0 or amount > _tuning.archer_ammunition:
		return false
	if _units[entity_id].definition.unit_type != GameTypes.UnitType.ARCHER:
		return false
	_units[entity_id].ammunition = amount
	return true


func change_morale(entity_id: int, amount: float) -> bool:
	if not _mutable() or not _units.has(entity_id) or not is_finite(amount):
		return false
	_units[entity_id].morale.change(amount)
	_update_routing(_units[entity_id])
	unit_changed.emit(entity_id)
	return true


func set_army_morale_penalty(army_id: int, source: StringName, amount: float) -> bool:
	if not _initialized or not _armies.has(army_id) or source.is_empty() or not is_finite(amount) or amount > 0.0:
		return false
	var army: ArmyRecord = _armies[army_id]
	if amount == 0.0:
		army.morale_penalties.erase(source)
	else:
		army.morale_penalties[source] = amount
	for id: int in army.members:
		if amount == 0.0:
			_units[id].morale.penalties.erase(source)
		else:
			_units[id].morale.penalties[source] = amount
		_update_routing(_units[id])
	army_composition_changed.emit(army_id)
	return true


func register_damageable(target: DamageableTarget) -> bool:
	if not _initialized or target == null or target.get_entity_id() < 0 or _units.has(target.get_entity_id()) or _targets.has(target.get_entity_id()):
		return false
	# Reserve A's entire allocation block, including IDs not spawned yet.
	if target.get_entity_id() >= _first_entity_id and target.get_entity_id() < _entity_id_limit:
		return false
	if not target.get_position().is_finite() or not GameTypes.is_faction(target.get_team()) or not is_finite(target.get_defense()) or target.get_defense() < 0.0:
		return false
	_targets[target.get_entity_id()] = target
	return true


func unregister_damageable(entity_id: int) -> void:
	_targets.erase(entity_id)
	for unit: UnitRuntime in _units.values():
		if unit.target_id == entity_id:
			unit.target_id = -1
			unit.motion.cancel()


func pick_damageable(point: Vector2, radius_pixels: float, enemy_of: GameTypes.TeamID) -> int:
	var result: int = -1
	var nearest: float = radius_pixels * radius_pixels
	for target: DamageableTarget in _targets.values():
		var distance: float = target.get_position().distance_squared_to(point)
		if target.is_alive() and target.get_team() != enemy_of and distance <= nearest:
			nearest = distance
			result = target.get_entity_id()
	return result


func _target_exists(id: int) -> bool:
	return _units.has(id) or (_targets.has(id) and _targets[id].is_alive())


func _target_team(id: int) -> GameTypes.TeamID:
	if _units.has(id):
		return _units[id].team
	return _targets[id].get_team() if _targets.has(id) else GameTypes.TeamID.NONE


func _target_position(id: int) -> Vector2:
	if _units.has(id):
		return _units[id].position
	return _targets[id].get_position() if _targets.has(id) else Vector2(INF, INF)


func _valid_enemy(unit: UnitRuntime, id: int) -> bool:
	if not _target_exists(id) or _target_team(id) == unit.team or not GameTypes.is_faction(_target_team(id)):
		return false
	return not _visibility.is_valid() or bool(_visibility.call(unit.team, id, unit.position))


func _can_attack(unit: UnitRuntime) -> bool:
	return unit.health.is_alive() and unit.definition.can_attack and unit.definition.unit_type != GameTypes.UnitType.SUPPLY and unit.definition.attack > 0.0 and unit.definition.attacks_per_second > 0.0 and (unit.definition.unit_type != GameTypes.UnitType.ARCHER or unit.ammunition > 0) and not unit.morale.routed


func _request_motion(unit: UnitRuntime, destination: Vector2) -> void:
	unit.motion.retarget(destination)
	if not _queued_paths.has(unit.entity_id):
		_path_queue.append(unit.entity_id)
		_queued_paths[unit.entity_id] = true


func _process_paths() -> void:
	var budget: int = _tuning.path_requests_per_tick
	while budget > 0 and not _path_queue.is_empty():
		var id: int = _path_queue.pop_front()
		_queued_paths.erase(id)
		if not _units.has(id):
			continue
		var unit: UnitRuntime = _units[id]
		if not unit.motion.active or not unit.motion.needs_path:
			continue
		budget -= 1
		_paths_requested += 1
		unit.motion.path = _world.find_path(unit.position, unit.motion.destination, unit.definition.unit_type)
		unit.motion.waypoint = 0
		unit.motion.needs_path = false
		unit.motion.repath_remaining = _tuning.repath_interval
		if unit.motion.path.is_empty():
			unit.motion.cancel()
			movement_finished.emit(id, false)


func simulate(delta: float) -> void:
	if not _playing() or not is_finite(delta) or delta <= 0.0:
		return
	_process_paths()
	# Snapshot IDs: synchronous damage/death subscribers may remove units during the tick.
	var ids: Array[int] = _units.keys()
	for id: int in ids:
		if not _units.has(id):
			continue
		var unit: UnitRuntime = _units[id]
		unit.cooldown = maxf(0.0, unit.cooldown - delta)
		unit.charge_cooldown = maxf(0.0, unit.charge_cooldown - delta)
		unit.charge_remaining = maxf(0.0, unit.charge_remaining - delta)
		if unit.charge_remaining > 0.0:
			var terrain: TerrainDefinition = _world.get_terrain_at(unit.position)
			if terrain == null or terrain.terrain_type != GameTypes.TerrainType.PLAINS:
				unit.charge_remaining = 0.0
		unit.motion.repath_remaining = maxf(0.0, unit.motion.repath_remaining - delta)
		unit.search_remaining -= delta
		unit.since_combat += delta
		if unit.since_combat > _tuning.morale_recovery_delay:
			unit.morale.recover(delta, _tuning)
		_update_routing(unit)
		var stats: UnitStats = _effective_stats(unit)
		_tactical_step(unit, stats, delta)
		if not _units.has(id):
			continue
		if unit.motion.active:
			var separation: Vector2 = _separation(unit)
			var arrived: bool = MovementMotor.advance(unit, delta, stats.speed, separation, _world, _scale, _tuning)
			_spatial.update(id, unit.position)
			if arrived:
				if unit.target_id == -1:
					_set_state(unit, &"routed" if unit.morale.routed else &"holding")
					unit.command = GameTypes.CommandType.HOLD
					unit.anchor = unit.position
					unit.attack_move = false
				movement_finished.emit(id, true)
			elif unit.motion.stalled_seconds > _tuning.yield_after_seconds * 2.0 and unit.motion.repath_remaining <= 0.0:
				_request_motion(unit, unit.motion.destination)


func _separation(unit: UnitRuntime) -> Vector2:
	var radius: float = _scale.meters_to_pixels(_tuning.separation_radius_meters)
	if radius <= 0.0:
		return Vector2.ZERO
	var steering: Vector2 = Vector2.ZERO
	for id: int in _spatial.candidates(unit.position, radius):
		if id == unit.entity_id or not _units.has(id):
			continue
		var offset: Vector2 = unit.position - _units[id].position
		var distance: float = offset.length()
		if distance < radius:
			if distance < 0.01:
				# Pair symmetry without random frame-to-frame jitter.
				offset = Vector2.UP if id > unit.entity_id else Vector2.DOWN
			steering += offset.normalized() * (1.0 - distance / radius)
	return steering.limit_length() * _tuning.separation_strength


func _update_routing(unit: UnitRuntime) -> void:
	var morale: float = unit.morale.current()
	if not unit.morale.routed and morale < _tuning.routed_threshold:
		unit.morale.routed = true
		unit.target_id = -1
		unit.command = GameTypes.CommandType.RETREAT
		unit.attack_move = false
		unit.charge_remaining = 0.0
		var threat: Vector2 = Vector2.RIGHT if unit.team == GameTypes.TeamID.TEAM_A else Vector2.LEFT
		var nearby: PackedInt64Array = query_presence(unit.position, _scale.meters_to_pixels(_tuning.chase_leash_meters), GameTypes.TeamID.NONE)
		var closest: float = INF
		for id: int in nearby:
			if _units[id].team != unit.team and unit.position.distance_squared_to(_units[id].position) < closest:
				closest = unit.position.distance_squared_to(_units[id].position)
				threat = (_units[id].position - unit.position).normalized()
		var destination: Vector2 = _valid_formation_slot(unit.position - threat * _scale.meters_to_pixels(_tuning.retreat_distance_meters), unit.definition.unit_type, PackedVector2Array())
		unit.motion.cancel()
		if destination.is_finite():
			unit.order_destination = destination
			_request_motion(unit, destination)
		_set_state(unit, &"routed")
	elif unit.morale.routed and morale >= _tuning.rally_threshold:
		unit.morale.routed = false
		unit.command = GameTypes.CommandType.HOLD
		unit.motion.cancel()
		unit.anchor = unit.position
		_set_state(unit, &"holding")


func _tactical_step(unit: UnitRuntime, stats: UnitStats, delta: float) -> void:
	if unit.morale.routed or unit.command == GameTypes.CommandType.RETREAT or (unit.command == GameTypes.CommandType.MOVE and not unit.attack_move):
		unit.target_id = -1
		return
	if not _can_attack(unit) or not stats.terrain_known:
		unit.target_id = -1
		if unit.state == &"chasing" or unit.state == &"attacking":
			unit.motion.cancel()
			_set_state(unit, &"holding")
		if unit.attack_move and not unit.motion.active:
			_request_motion(unit, unit.order_destination)
			_set_state(unit, &"moving")
		return
	if unit.target_id != -1 and not _valid_enemy(unit, unit.target_id):
		_release_target(unit)
	if unit.target_id == -1 and unit.search_remaining <= 0.0:
		unit.search_remaining = _tuning.search_interval
		_acquire_target(unit, stats)
	if unit.target_id == -1:
		if unit.attack_move and not unit.motion.active:
			_request_motion(unit, unit.order_destination)
			_set_state(unit, &"moving")
		return
	var position: Vector2 = _target_position(unit.target_id)
	var distance: float = unit.position.distance_to(position)
	if distance <= stats.attack_range:
		unit.motion.cancel()
		_set_state(unit, &"attacking")
		if unit.cooldown <= 0.0:
			_perform_attack(unit, stats)
		return
	if unit.command == GameTypes.CommandType.HOLD or unit.command == GameTypes.CommandType.STOP:
		_release_target(unit)
		return
	unit.chase_seconds += delta
	if unit.anchor.distance_to(position) > _scale.meters_to_pixels(_tuning.chase_leash_meters) or unit.chase_seconds > _tuning.chase_timeout_seconds:
		_release_target(unit)
		unit.command = GameTypes.CommandType.HOLD if not unit.attack_move else GameTypes.CommandType.MOVE
		return
	_try_charge(unit, distance)
	_set_state(unit, &"chasing")
	var approach: Vector2 = position + (unit.position - position).normalized() * stats.attack_range * _tuning.approach_range_ratio
	if (not unit.motion.active or unit.motion.destination.distance_to(approach) >= _scale.meters_to_pixels(_tuning.repath_distance_meters)) and unit.motion.repath_remaining <= 0.0:
		if _world.is_navigable(approach, unit.definition.unit_type):
			_request_motion(unit, approach)


func _acquire_target(unit: UnitRuntime, stats: UnitStats) -> void:
	_searches += 1
	var radius: float = stats.vision
	if unit.command == GameTypes.CommandType.HOLD or (unit.command == GameTypes.CommandType.STOP and unit.explicit_order):
		radius = minf(radius, stats.attack_range)
	var best: float = INF
	for id: int in query_presence(unit.position, radius, GameTypes.TeamID.NONE):
		if not _valid_enemy(unit, id):
			continue
		var score: float = unit.position.distance_squared_to(_units[id].position)
		# Distance dominates; cavalry slightly favors vulnerable ranged/logistics targets.
		if unit.definition.unit_type == GameTypes.UnitType.CAVALRY and _units[id].definition.unit_type in [GameTypes.UnitType.ARCHER, GameTypes.UnitType.SUPPLY]:
			score *= _tuning.cavalry_vulnerable_target_weight
		if score < best or (is_equal_approx(score, best) and id < unit.target_id):
			best = score
			unit.target_id = id
	if unit.target_id >= 0:
		unit.chase_seconds = 0.0
		if unit.command != GameTypes.CommandType.ATTACK or not unit.explicit_order:
			unit.anchor = unit.position
		if unit.command == GameTypes.CommandType.STOP and not unit.explicit_order:
			unit.command = GameTypes.CommandType.ATTACK
			unit.anchor = unit.position


func _release_target(unit: UnitRuntime) -> void:
	unit.target_id = -1
	unit.motion.cancel()
	unit.chase_seconds = 0.0
	_set_state(unit, &"seeking" if unit.attack_move else &"holding")


func _try_charge(unit: UnitRuntime, distance: float) -> void:
	if not _tuning.charge_enabled or unit.definition.unit_type != GameTypes.UnitType.ELEPHANT or unit.charge_cooldown > 0.0 or distance < _scale.meters_to_pixels(_tuning.charge_minimum_meters):
		return
	var terrain: TerrainDefinition = _world.get_terrain_at(unit.position)
	if terrain != null and terrain.terrain_type == GameTypes.TerrainType.PLAINS:
		unit.charge_remaining = _tuning.charge_duration
		unit.charge_cooldown = _tuning.charge_cooldown


func _perform_attack(unit: UnitRuntime, stats: UnitStats) -> void:
	var target: int = unit.target_id
	if not _can_attack(unit) or not _valid_enemy(unit, target) or unit.position.distance_to(_target_position(target)) > stats.attack_range:
		return
	var position: Vector2 = _target_position(target)
	var defense: float = _effective_stats(_units[target]).defense if _units.has(target) else _targets[target].get_defense()
	var amount: float = CombatMath.damage(stats.attack, defense, _tuning.defense_scale)
	unit.cooldown = 1.0 / stats.attacks_per_second
	unit.since_combat = 0.0
	var ranged: bool = unit.definition.unit_type == GameTypes.UnitType.ARCHER
	if ranged:
		unit.ammunition -= 1
	var applied: bool = apply_damage(target, amount, unit.entity_id) if _units.has(target) else _targets[target].receive_damage(amount, unit.entity_id)
	if applied:
		_hits += 1
		if unit.charge_remaining > 0.0 and _units.has(target):
			change_morale(target, -_tuning.charge_morale_loss)
		attack_performed.emit(unit.entity_id, target, unit.position, position, ranged, amount)
		unit_changed.emit(unit.entity_id)


func _set_state(unit: UnitRuntime, state: StringName) -> void:
	if unit.state == state:
		return
	var previous: StringName = unit.state
	unit.state = state
	behavior_changed.emit(unit.entity_id, previous, state)


func _on_session_state(previous: GameTypes.MatchState, current: GameTypes.MatchState) -> void:
	if previous == GameTypes.MatchState.PREPARATION and current == GameTypes.MatchState.PLAYING:
		for team: GameTypes.TeamID in [GameTypes.TeamID.TEAM_A, GameTypes.TeamID.TEAM_B]:
			_initial[team] = get_living_population(team)


func reset_battlefield() -> void:
	_units.clear()
	_armies.clear()
	_targets.clear()
	_spatial.clear()
	_path_queue.clear()
	_queued_paths.clear()
	_initial = PackedInt32Array([-1, -1])
	_next_entity_id = _first_entity_id
	_next_army_id = 0
	_paths_requested = 0
	_searches = 0
	_hits = 0
	battlefield_reset.emit()


func get_diagnostics() -> Dictionary[StringName, int]:
	return {&"units": _units.size(), &"armies": _armies.size(), &"path_requests": _paths_requested, &"target_searches": _searches, &"hits": _hits, &"pending_paths": _path_queue.size()}
