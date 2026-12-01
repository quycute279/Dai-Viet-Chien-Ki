class_name WorldManager
extends WorldContract
## Concrete WorldContract owner: terrain, navigation, buildings, location storage, and match clock.

const BUILDING_ID_START: int = 1
const CAPITAL_INITIAL_FOOD: int = 3000
const CAPITAL_INITIAL_MATERIEL: int = 2000
const CAMP_INITIAL_FOOD: int = 500
const CAMP_INITIAL_MATERIEL: int = 300

var _session: GameSession
var _rules: MatchRules
var _world_root: Node2D

var _terrain_map: TerrainMap
var _clock: MatchClock
var _storage: StorageManager = StorageManager.new()

var _capital_def: BuildingDefinition = load("res://data/buildings/capital.tres") as BuildingDefinition
var _camp_def: BuildingDefinition = load("res://data/buildings/camp.tres") as BuildingDefinition

var _buildings: Dictionary[int, BuildingEntity] = {}
var _original_camps: Dictionary[GameTypes.TeamID, PackedInt64Array] = {
	GameTypes.TeamID.TEAM_A: PackedInt64Array(),
	GameTypes.TeamID.TEAM_B: PackedInt64Array(),
}
var _next_building_id: int = BUILDING_ID_START
var _initialized: bool = false


func setup(p_session: GameSession, p_rules: MatchRules, p_world_root: Node2D) -> void:
	_session = p_session
	_rules = p_rules
	_world_root = p_world_root
	_initialized = _session != null and _rules != null and _world_root != null
	if not _initialized:
		return

	_terrain_map = TerrainMap.new()
	_terrain_map.name = "TerrainMap"
	_world_root.add_child(_terrain_map)

	_clock = MatchClock.new()
	_clock.name = "MatchClock"
	add_child(_clock)
	_clock.setup(_session, _rules)
	_clock.daily_tick.connect(_on_clock_daily_tick)

	if not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)

	_spawn_default_buildings()


func get_terrain_map() -> TerrainMap:
	return _terrain_map


func get_clock() -> MatchClock:
	return _clock


func get_building_entity(entity_id: int) -> BuildingEntity:
	return _buildings.get(entity_id, null)


func get_all_buildings() -> Array[BuildingEntity]:
	var result: Array[BuildingEntity] = []
	for b: BuildingEntity in _buildings.values():
		result.append(b)
	return result


func register_carrier_storage(entity_id: int, team: GameTypes.TeamID, capacity: int = 400) -> int:
	return _storage.register_storage(entity_id, team, capacity, capacity, 0, 0)


func set_building_owner(building_id: int, new_owner: GameTypes.TeamID) -> bool:
	if not _buildings.has(building_id):
		return false
	var b: BuildingEntity = _buildings[building_id]
	var prev: GameTypes.TeamID = b.owner_team
	if prev == new_owner:
		return false
	b.set_owner_team(new_owner)
	_storage.update_storage_owner(b.storage_id, new_owner)
	building_owner_changed.emit(building_id, prev, new_owner)
	return true


func notify_capture_progress(building_id: int, claiming_team: GameTypes.TeamID, progress: float, contested: bool) -> void:
	capture_progress_changed.emit(building_id, claiming_team, progress, contested)


func consume_stock(storage_id: int, resource_type: GameTypes.ResourceType, amount: int) -> bool:
	if not _storage.consume_stock(storage_id, resource_type, amount):
		return false
	storage_changed.emit(storage_id, resource_type, _storage.get_stock(storage_id, resource_type))
	return true


func add_stock(storage_id: int, resource_type: GameTypes.ResourceType, amount: int) -> int:
	var next_val: int = _storage.add_stock(storage_id, resource_type, amount)
	if next_val >= 0:
		storage_changed.emit(storage_id, resource_type, next_val)
	return next_val


# --- WorldContract ---

func get_terrain_at(position: Vector2) -> TerrainDefinition:
	if _terrain_map == null:
		return null
	return _terrain_map.get_terrain_at(position)


func get_combat_modifiers(position: Vector2, _unit_type: GameTypes.UnitType) -> ExternalModifiers:
	if get_terrain_at(position) == null:
		return null
	return ExternalModifiers.new()


func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array:
	if _terrain_map == null:
		return PackedVector2Array()
	return _terrain_map.find_path(from, to, unit_type)


func is_navigable(position: Vector2, unit_type: GameTypes.UnitType) -> bool:
	if _terrain_map == null:
		return false
	return _terrain_map.is_navigable(position, unit_type)


func get_building(entity_id: int) -> BuildingView:
	if not _buildings.has(entity_id):
		return null
	return _buildings[entity_id].to_view()


func query_buildings(owner: GameTypes.TeamID, building_type: GameTypes.BuildingType) -> Array[BuildingView]:
	var result: Array[BuildingView] = []
	for b: BuildingEntity in _buildings.values():
		if b.building_type != building_type:
			continue
		if owner != GameTypes.TeamID.NONE and b.owner_team != owner:
			continue
		result.append(b.to_view())
	return result


func get_original_camp_ids(team: GameTypes.TeamID) -> PackedInt64Array:
	if not _initialized or not GameTypes.is_faction(team):
		return PackedInt64Array()
	return _original_camps.get(team, PackedInt64Array()).duplicate()


func get_storage_id(owner_entity_id: int) -> int:
	return _storage.get_storage_id(owner_entity_id)


func get_stock(storage_id: int, resource_type: GameTypes.ResourceType) -> int:
	return _storage.get_stock(storage_id, resource_type)


func transfer_resource(
	from_storage: int,
	to_storage: int,
	resource_type: GameTypes.ResourceType,
	amount: int,
	requesting_team: GameTypes.TeamID
) -> bool:
	if not _storage.transfer_resource(from_storage, to_storage, resource_type, amount, requesting_team):
		return false
	storage_changed.emit(from_storage, resource_type, _storage.get_stock(from_storage, resource_type))
	storage_changed.emit(to_storage, resource_type, _storage.get_stock(to_storage, resource_type))
	return true


func _spawn_default_buildings() -> void:
	_clear_buildings()

	# Capitals (West = TEAM_A, East = TEAM_B)
	_spawn_building(_capital_def, GameTypes.TeamID.TEAM_A, Vector2(260.0, 1080.0))
	_spawn_building(_capital_def, GameTypes.TeamID.TEAM_B, Vector2(3580.0, 1080.0))

	# 6 original camps per faction across 3 lanes (North 330, Center 1080, South 1830)
	var camps_a: Array[Vector2] = [
		Vector2(820.0, 330.0), Vector2(1520.0, 330.0),
		Vector2(820.0, 1080.0), Vector2(1520.0, 1080.0),
		Vector2(820.0, 1830.0), Vector2(1520.0, 1830.0),
	]
	var camps_b: Array[Vector2] = [
		Vector2(3020.0, 330.0), Vector2(2320.0, 330.0),
		Vector2(3020.0, 1080.0), Vector2(2320.0, 1080.0),
		Vector2(3020.0, 1830.0), Vector2(2320.0, 1830.0),
	]

	for pos: Vector2 in camps_a:
		var bid: int = _spawn_building(_camp_def, GameTypes.TeamID.TEAM_A, pos)
		_original_camps[GameTypes.TeamID.TEAM_A].append(bid)
	for pos: Vector2 in camps_b:
		var bid: int = _spawn_building(_camp_def, GameTypes.TeamID.TEAM_B, pos)
		_original_camps[GameTypes.TeamID.TEAM_B].append(bid)

	if _terrain_map != null:
		var blocked: Array[Rect2] = []
		for b: BuildingEntity in _buildings.values():
			var half: Vector2 = Vector2(64.0, 44.0) if b.building_type == GameTypes.BuildingType.CAPITAL else Vector2(36.0, 26.0)
			blocked.append(Rect2(b.position - half, half * 2.0))
		_terrain_map.set_blocked_footprints(blocked)


func _spawn_building(def: BuildingDefinition, owner: GameTypes.TeamID, pos: Vector2) -> int:
	var bid: int = _next_building_id
	_next_building_id += 1
	var is_cap: bool = def.building_type == GameTypes.BuildingType.CAPITAL
	var init_food: int = CAPITAL_INITIAL_FOOD if is_cap else CAMP_INITIAL_FOOD
	var init_mat: int = CAPITAL_INITIAL_MATERIEL if is_cap else CAMP_INITIAL_MATERIEL
	var sid: int = _storage.register_storage(bid, owner, def.food_capacity, def.materiel_capacity, init_food, init_mat)

	var entity: BuildingEntity = BuildingEntity.new()
	entity.name = "Building_%d" % bid
	entity.setup(bid, def, owner, pos, sid)
	_world_root.add_child(entity)
	_buildings[bid] = entity
	return bid


func _clear_buildings() -> void:
	for b: BuildingEntity in _buildings.values():
		if is_instance_valid(b):
			b.queue_free()
	_buildings.clear()
	_storage.clear()
	_original_camps[GameTypes.TeamID.TEAM_A] = PackedInt64Array()
	_original_camps[GameTypes.TeamID.TEAM_B] = PackedInt64Array()
	_next_building_id = BUILDING_ID_START


func _on_clock_daily_tick(day_index: int) -> void:
	# Capitals generate modest daily supplies to sustain prolonged engagements.
	for b: BuildingEntity in _buildings.values():
		if b.building_type == GameTypes.BuildingType.CAPITAL and GameTypes.is_faction(b.owner_team):
			add_stock(b.storage_id, GameTypes.ResourceType.FOOD, 250)
			add_stock(b.storage_id, GameTypes.ResourceType.MATERIEL, 150)
	daily_tick.emit(day_index)


func _on_session_reset() -> void:
	_spawn_default_buildings()
