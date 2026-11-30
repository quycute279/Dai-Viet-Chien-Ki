extends Node2D
## Composition root for the foundation only; future concrete ports are wired here.

@export var sandbox_title: String = "DAI VIET CHIEN KI | Phase 0"
@export_multiline var sandbox_description: String = "Foundation ready. Gameplay is intentionally deferred to Phase 1."
@export var match_rules: MatchRules
@export var world_scale: WorldScale
@export var resource_rules: ResourceRules

@onready var session: GameSession = $GameSession
@onready var title_label: Label = %Title
@onready var configuration_label: Label = %Configuration
@onready var state_label: Label = %State
@onready var description_label: Label = %Description
@onready var start_button: Button = %Start
@onready var pause_button: Button = %Pause
@onready var finish_button: Button = %Finish
@onready var reset_button: Button = %Reset


func _ready() -> void:
	title_label.text = sandbox_title
	description_label.text = sandbox_description
	if match_rules == null or world_scale == null or resource_rules == null:
		push_error("Composition root requires all foundation configurations")
		return
	if not world_scale.is_valid() or not session.initialize(match_rules):
		push_error("Invalid foundation configuration")
		return
	configuration_label.text = (
		"Day: %.0f s | Camps: %d / faction | Defeat: <= %.0f%%\n"
		+ "Scale: %.0f px/m | Supply in population: %s | Local storage: %s"
	) % [
		match_rules.day_duration_seconds, match_rules.camps_per_faction,
		match_rules.population_defeat_ratio * 100.0, world_scale.pixels_per_meter,
		str(match_rules.supply_counts_toward_defeat), str(resource_rules.location_specific_storage),
	]
	session.state_changed.connect(_on_state_changed)
	start_button.pressed.connect(_start)
	pause_button.pressed.connect(_toggle_pause)
	finish_button.pressed.connect(_finish_debug)
	reset_button.pressed.connect(_reset)
	_refresh_state()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo():
		if session.state == GameTypes.MatchState.PLAYING or session.state == GameTypes.MatchState.PAUSED:
			_toggle_pause()
			get_viewport().set_input_as_handled()


func _start() -> void:
	session.transition_to(GameTypes.MatchState.PLAYING)


func _toggle_pause() -> void:
	if session.state == GameTypes.MatchState.PLAYING:
		session.transition_to(GameTypes.MatchState.PAUSED)
	elif session.state == GameTypes.MatchState.PAUSED:
		session.transition_to(GameTypes.MatchState.PLAYING)


func _finish_debug() -> void:
	# Manual lifecycle exercise, not a victory evaluator.
	session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.POPULATION_DEPLETED)


func _reset() -> void:
	session.reset()


func _on_state_changed(_previous: GameTypes.MatchState, _current: GameTypes.MatchState) -> void:
	_refresh_state()


func _refresh_state() -> void:
	state_label.text = "Session: %s" % GameTypes.MatchState.keys()[session.state]
	if session.state == GameTypes.MatchState.FINISHED:
		state_label.text += " | Debug winner: %s | %s" % [
			GameTypes.TeamID.find_key(session.winner), GameTypes.MatchEndReason.find_key(session.end_reason),
		]
	start_button.disabled = session.state != GameTypes.MatchState.PREPARATION
	var active: bool = session.state == GameTypes.MatchState.PLAYING or session.state == GameTypes.MatchState.PAUSED
	pause_button.disabled = not active
	finish_button.disabled = not active
	pause_button.text = "Resume [Space]" if session.state == GameTypes.MatchState.PAUSED else "Pause [Space]"
