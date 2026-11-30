class_name GameSession
extends Node
## Instance-owned lifecycle only. The composition root supplies rules.

signal initialized
signal session_reset
signal state_changed(previous: GameTypes.MatchState, current: GameTypes.MatchState)
signal transition_rejected(previous: GameTypes.MatchState, requested: GameTypes.MatchState)
signal match_finished(winner: GameTypes.TeamID, reason: GameTypes.MatchEndReason)

var state: GameTypes.MatchState:
	get:
		return _state
var is_initialized: bool:
	get:
		return _initialized
var winner: GameTypes.TeamID:
	get:
		return _winner
var end_reason: GameTypes.MatchEndReason:
	get:
		return _end_reason

var _state: GameTypes.MatchState = GameTypes.MatchState.PREPARATION
var _initialized: bool = false
var _winner: GameTypes.TeamID = GameTypes.TeamID.NONE
var _end_reason: GameTypes.MatchEndReason = GameTypes.MatchEndReason.NONE
var _rules: MatchRules


func initialize(rules: MatchRules) -> bool:
	if _initialized or rules == null or not rules.is_valid():
		return false
	_rules = rules
	_initialized = true
	initialized.emit()
	return true


func transition_to(next: GameTypes.MatchState) -> bool:
	var allowed: bool = (
		(_state == GameTypes.MatchState.PREPARATION and next == GameTypes.MatchState.PLAYING)
		or (_state == GameTypes.MatchState.PLAYING and next == GameTypes.MatchState.PAUSED)
		or (_state == GameTypes.MatchState.PAUSED and next == GameTypes.MatchState.PLAYING)
	)
	if not _initialized or not allowed:
		transition_rejected.emit(_state, next)
		return false
	_set_state(next)
	return true


func finish(winning_team: GameTypes.TeamID, reason: GameTypes.MatchEndReason) -> bool:
	if (
		not _initialized
		or (_state != GameTypes.MatchState.PLAYING and _state != GameTypes.MatchState.PAUSED)
		or not GameTypes.is_faction(winning_team)
		or reason == GameTypes.MatchEndReason.NONE
		or not GameTypes.MatchEndReason.values().has(reason)
	):
		transition_rejected.emit(_state, GameTypes.MatchState.FINISHED)
		return false
	_winner = winning_team
	_end_reason = reason
	_set_state(GameTypes.MatchState.FINISHED)
	match_finished.emit(winning_team, reason)
	return true


func reset() -> bool:
	if not _initialized:
		return false
	_winner = GameTypes.TeamID.NONE
	_end_reason = GameTypes.MatchEndReason.NONE
	if _state != GameTypes.MatchState.PREPARATION:
		_set_state(GameTypes.MatchState.PREPARATION)
	session_reset.emit()
	return true


func _set_state(next: GameTypes.MatchState) -> void:
	var previous: GameTypes.MatchState = _state
	_state = next
	state_changed.emit(previous, _state)
