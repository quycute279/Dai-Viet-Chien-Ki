class_name MatchClock
extends Node
## Single authoritative match clock emitting daily_tick every day_duration_seconds of PLAYING time.

signal daily_tick(day_index: int)

var day_index: int = 0
var elapsed_in_day: float = 0.0

var _session: GameSession
var _rules: MatchRules


func setup(p_session: GameSession, p_rules: MatchRules) -> void:
	_session = p_session
	_rules = p_rules
	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)


func _process(delta: float) -> void:
	if _session == null or _rules == null or not _rules.is_valid():
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return
	advance(delta)


func advance(delta: float) -> void:
	if delta <= 0.0 or _rules == null or not _rules.is_valid():
		return
	elapsed_in_day += delta
	var day_len: float = _rules.day_duration_seconds
	while elapsed_in_day >= day_len:
		elapsed_in_day -= day_len
		day_index += 1
		daily_tick.emit(day_index)


func get_day_progress() -> float:
	if _rules == null or _rules.day_duration_seconds <= 0.0:
		return 0.0
	return clampf(elapsed_in_day / _rules.day_duration_seconds, 0.0, 1.0)


func _on_session_reset() -> void:
	day_index = 0
	elapsed_in_day = 0.0
