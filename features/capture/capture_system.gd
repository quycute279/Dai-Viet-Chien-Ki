class_name CaptureSystem
extends Node
## Evaluates camp/capital capture using ArmyContract.query_presence during PLAYING.

const DEFAULT_CAPTURE_SECONDS: float = 60.0

var _session: GameSession
var _world_manager: WorldManager
var _army_contract: ArmyContract


func setup(p_session: GameSession, p_world_manager: WorldManager, p_army_contract: ArmyContract) -> void:
	_session = p_session
	_world_manager = p_world_manager
	_army_contract = p_army_contract


func set_army_contract(p_army_contract: ArmyContract) -> void:
	_army_contract = p_army_contract


func _process(delta: float) -> void:
	if _session == null or _world_manager == null or _army_contract == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return
	step(delta)


func step(delta: float) -> void:
	if delta <= 0.0:
		return
	for b: BuildingEntity in _world_manager.get_all_buildings():
		_update_building_capture(b, delta)


func _update_building_capture(b: BuildingEntity, delta: float) -> void:
	var present_ids: PackedInt64Array = _army_contract.query_presence(
		b.position,
		BuildingEntity.CAPTURE_RADIUS_PIXELS,
		GameTypes.TeamID.NONE
	)
	var has_a: bool = false
	var has_b: bool = false
	for uid: int in present_ids:
		var view: UnitView = _army_contract.get_unit(uid)
		if view == null or not view.alive:
			continue
		if view.unit_type == GameTypes.UnitType.SUPPLY:
			continue
		if view.team == GameTypes.TeamID.TEAM_A:
			has_a = true
		elif view.team == GameTypes.TeamID.TEAM_B:
			has_b = true

	var prev_progress: float = b.capture_progress
	var prev_contested: bool = b.contested
	var prev_claiming: GameTypes.TeamID = b.claiming_team

	if has_a and has_b:
		b.contested = true
		if not prev_contested:
			b.queue_redraw()
			_world_manager.notify_capture_progress(b.entity_id, b.claiming_team, b.capture_progress, true)
		return

	b.contested = false
	var sole_team: GameTypes.TeamID = GameTypes.TeamID.NONE
	if has_a:
		sole_team = GameTypes.TeamID.TEAM_A
	elif has_b:
		sole_team = GameTypes.TeamID.TEAM_B

	if sole_team == GameTypes.TeamID.NONE or sole_team == b.owner_team:
		if prev_contested:
			b.queue_redraw()
			_world_manager.notify_capture_progress(b.entity_id, b.claiming_team, b.capture_progress, false)
		return

	if b.claiming_team != sole_team:
		b.claiming_team = sole_team
		b.capture_progress = 0.0

	var duration: float = DEFAULT_CAPTURE_SECONDS
	if b.definition != null and b.definition.proposed_capture_seconds > 0.0:
		duration = b.definition.proposed_capture_seconds
	b.capture_progress = minf(1.0, b.capture_progress + delta / duration)
	b.queue_redraw()

	if b.capture_progress >= 1.0:
		_world_manager.set_building_owner(b.entity_id, sole_team)
		_world_manager.notify_capture_progress(b.entity_id, GameTypes.TeamID.NONE, 0.0, false)
	elif not is_equal_approx(prev_progress, b.capture_progress) or prev_claiming != b.claiming_team or prev_contested != b.contested:
		_world_manager.notify_capture_progress(b.entity_id, b.claiming_team, b.capture_progress, b.contested)
