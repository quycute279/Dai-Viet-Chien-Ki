extends Node
## Sandbox controller for Developer B (Phase 1B): independent of Developer A's army module.

var _session: GameSession
var _rules: MatchRules
var _world_root: Node2D
var _camera_controller: CameraController
var _world_manager: WorldManager
var _army_adapter: ArmyContractTestAdapter
var _capture_system: CaptureSystem
var _defeat_evaluator: DefeatEvaluator


func _ready() -> void:
	var root: Node = get_parent().get_parent()
	_session = root.get_node("GameSession") as GameSession
	_world_root = root.get_node("WorldRoot") as Node2D
	_rules = root.get("match_rules") as MatchRules
	var cam: Camera2D = root.get_node("CameraRoot/Camera2D") as Camera2D

	_camera_controller = CameraController.new()
	_camera_controller.name = "CameraController"
	add_child(_camera_controller)
	_camera_controller.setup(cam)

	_world_manager = WorldManager.new()
	_world_manager.name = "WorldManager"
	add_child(_world_manager)
	_world_manager.setup(_session, _rules, _world_root)

	_army_adapter = ArmyContractTestAdapter.new()
	_army_adapter.name = "ArmyAdapter"
	add_child(_army_adapter)
	_army_adapter.set_mock_population(GameTypes.TeamID.TEAM_A, 100, 100)
	_army_adapter.set_mock_population(GameTypes.TeamID.TEAM_B, 100, 100)

	_capture_system = CaptureSystem.new()
	_capture_system.name = "CaptureSystem"
	add_child(_capture_system)
	_capture_system.setup(_session, _world_manager, _army_adapter)

	_defeat_evaluator = DefeatEvaluator.new()
	_defeat_evaluator.name = "DefeatEvaluator"
	add_child(_defeat_evaluator)
	_defeat_evaluator.setup(_session, _rules, _world_manager, _army_adapter)
