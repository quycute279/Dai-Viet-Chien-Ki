extends Node
## Sandbox controller for Developer A (Phase 1A): independent of Developer B's world module.

var _session: GameSession
var _world_scale: WorldScale
var _rules: MatchRules
var _army_root: Node2D
var _world_adapter: WorldContractTestAdapter
var _army_manager: ArmyManager
var _movement_system: MovementSystem
var _combat_system: CombatSystem
var _selection: SelectionController


func _ready() -> void:
	var root: Node = get_parent().get_parent()
	_session = root.get_node("GameSession") as GameSession
	_army_root = root.get_node("ArmyRoot") as Node2D
	_world_scale = root.get("world_scale") as WorldScale
	_rules = root.get("match_rules") as MatchRules

	_world_adapter = WorldContractTestAdapter.new()
	_world_adapter.name = "WorldAdapter"
	add_child(_world_adapter)

	_army_manager = ArmyManager.new()
	_army_manager.name = "ArmyManager"
	add_child(_army_manager)
	_army_manager.setup(_session, _rules, _world_adapter, _world_scale, _army_root)

	_movement_system = MovementSystem.new()
	_movement_system.name = "MovementSystem"
	_army_root.add_child(_movement_system)
	_movement_system.setup(_session, _army_manager, _world_adapter, _world_scale)

	_combat_system = CombatSystem.new()
	_combat_system.name = "CombatSystem"
	_army_root.add_child(_combat_system)
	_combat_system.setup(_session, _army_manager, _world_adapter, _world_scale)

	_selection = SelectionController.new()
	_selection.name = "SelectionController"
	_army_root.add_child(_selection)
	_selection.setup(_session, _army_manager)

	_session.session_reset.connect(_spawn_demo_forces)
	_spawn_demo_forces()


func _spawn_demo_forces() -> void:
	var army_a: int = _army_manager.create_army(GameTypes.TeamID.TEAM_A)
	var army_b: int = _army_manager.create_army(GameTypes.TeamID.TEAM_B)

	var roster: Array[GameTypes.UnitType] = [
		GameTypes.UnitType.INFANTRY, GameTypes.UnitType.INFANTRY, GameTypes.UnitType.INFANTRY,
		GameTypes.UnitType.CAVALRY, GameTypes.UnitType.CAVALRY,
		GameTypes.UnitType.ELEPHANT,
		GameTypes.UnitType.ARCHER, GameTypes.UnitType.ARCHER, GameTypes.UnitType.ARCHER,
		GameTypes.UnitType.SUPPLY,
	]
	for i: int in roster.size():
		var row: int = i % 5
		var col: int = i / 5
		_army_manager.spawn_unit(GameTypes.TeamID.TEAM_A, roster[i], Vector2(460.0 + col * 50.0, 480.0 + row * 48.0), army_a)
		_army_manager.spawn_unit(GameTypes.TeamID.TEAM_B, roster[i], Vector2(1380.0 - col * 50.0, 480.0 + row * 48.0), army_b)
