class_name ArmySandboxEnemyController
extends Node
## TEST ONLY combat demonstration; one local attack-move, no strategic decisions.

var enabled: bool = true
var _army: ArmySimulation
var _session: GameSession


func initialize(army: ArmySimulation, session: GameSession) -> void:
	_army = army
	_session = session
	session.state_changed.connect(_on_state)


func engage() -> void:
	if not enabled or _session.state != GameTypes.MatchState.PLAYING:
		return
	var ids: PackedInt64Array = _army.get_unit_ids(GameTypes.TeamID.TEAM_B)
	if ids.is_empty():
		return
	var command: GameCommand = GameCommand.new()
	command.command_type = GameTypes.CommandType.MOVE
	command.issuing_team = GameTypes.TeamID.TEAM_B
	command.recipient_ids = ids
	command.target_position = Vector2(400, 720)
	_army.submit_attack_move(command)


func _on_state(previous: GameTypes.MatchState, current: GameTypes.MatchState) -> void:
	if previous == GameTypes.MatchState.PREPARATION and current == GameTypes.MatchState.PLAYING:
		engage()
