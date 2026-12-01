class_name StorageManager
extends RefCounted
## Location-specific inventory store supporting atomic transfers and capacity enforcement.

var _storages: Dictionary[int, Dictionary] = {}  # storage_id -> {owner_entity_id, team, food, materiel, food_cap, materiel_cap}
var _entity_to_storage: Dictionary[int, int] = {}
var _next_storage_id: int = 1


func register_storage(
	owner_entity_id: int,
	team: GameTypes.TeamID,
	food_cap: int,
	materiel_cap: int,
	initial_food: int = 0,
	initial_materiel: int = 0
) -> int:
	if owner_entity_id < 0 or _entity_to_storage.has(owner_entity_id):
		return _entity_to_storage.get(owner_entity_id, -1)
	var sid: int = _next_storage_id
	_next_storage_id += 1
	_storages[sid] = {
		"owner_entity_id": owner_entity_id,
		"team": team,
		"food": maxi(0, initial_food),
		"materiel": maxi(0, initial_materiel),
		"food_cap": food_cap,
		"materiel_cap": materiel_cap,
	}
	_entity_to_storage[owner_entity_id] = sid
	return sid


func update_storage_owner(storage_id: int, new_team: GameTypes.TeamID) -> void:
	if _storages.has(storage_id):
		_storages[storage_id]["team"] = new_team


func get_storage_id(owner_entity_id: int) -> int:
	return _entity_to_storage.get(owner_entity_id, -1)


func get_stock(storage_id: int, resource_type: GameTypes.ResourceType) -> int:
	if not _storages.has(storage_id):
		return -1
	var key: String = _resource_key(resource_type)
	if key.is_empty():
		return -1
	return _storages[storage_id][key]


func add_stock(storage_id: int, resource_type: GameTypes.ResourceType, amount: int) -> int:
	if not _storages.has(storage_id) or amount < 0:
		return -1
	var key: String = _resource_key(resource_type)
	var cap_key: String = _capacity_key(resource_type)
	var current: int = _storages[storage_id][key]
	var cap: int = _storages[storage_id][cap_key]
	var next_val: int = current + amount
	if cap >= 0:
		next_val = mini(cap, next_val)
	_storages[storage_id][key] = next_val
	return next_val


func consume_stock(storage_id: int, resource_type: GameTypes.ResourceType, amount: int) -> bool:
	if not _storages.has(storage_id) or amount <= 0:
		return false
	var key: String = _resource_key(resource_type)
	var current: int = _storages[storage_id][key]
	if current < amount:
		return false
	_storages[storage_id][key] = current - amount
	return true


func transfer_resource(
	from_storage: int,
	to_storage: int,
	resource_type: GameTypes.ResourceType,
	amount: int,
	requesting_team: GameTypes.TeamID
) -> bool:
	if amount <= 0 or from_storage == to_storage or not GameTypes.is_faction(requesting_team):
		return false
	if not _storages.has(from_storage) or not _storages.has(to_storage):
		return false
	var key: String = _resource_key(resource_type)
	var cap_key: String = _capacity_key(resource_type)
	if key.is_empty():
		return false

	var src: Dictionary = _storages[from_storage]
	var dst: Dictionary = _storages[to_storage]
	if src["team"] != requesting_team or dst["team"] != requesting_team:
		return false
	if src[key] < amount:
		return false
	var dst_cap: int = dst[cap_key]
	if dst_cap >= 0 and dst[key] + amount > dst_cap:
		return false

	src[key] -= amount
	dst[key] += amount
	return true


func clear() -> void:
	_storages.clear()
	_entity_to_storage.clear()
	_next_storage_id = 1


func _resource_key(resource_type: GameTypes.ResourceType) -> String:
	match resource_type:
		GameTypes.ResourceType.FOOD:
			return "food"
		GameTypes.ResourceType.MATERIEL:
			return "materiel"
	return ""


func _capacity_key(resource_type: GameTypes.ResourceType) -> String:
	match resource_type:
		GameTypes.ResourceType.FOOD:
			return "food_cap"
		GameTypes.ResourceType.MATERIEL:
			return "materiel_cap"
	return ""
