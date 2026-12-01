class_name SelectionController
extends Node2D
## Handles PC (mouse) and Mobile (smart tap-to-command, double-tap cluster, drag box) selection & orders.

enum TouchMode { SMART, SELECT, MOVE, ATTACK }

signal selection_changed(selected_ids: PackedInt64Array)
signal touch_mode_changed(mode: TouchMode)

@export var controlled_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A

var touch_mode: TouchMode = TouchMode.SMART
var additive_mode: bool = false

var _session: GameSession
var _army_contract: ArmyContract
var _selected_ids: PackedInt64Array = PackedInt64Array()
var _is_dragging: bool = false
var _drag_start_world: Vector2 = Vector2.ZERO
var _drag_current_world: Vector2 = Vector2.ZERO
var _last_tap_time: float = -10.0
var _last_tap_unit_id: int = -1
var _tap_feedback: Dictionary = {}  # {pos: Vector2, color: Color, ttl: float}


func setup(p_session: GameSession, p_army_contract: ArmyContract) -> void:
	_session = p_session
	_army_contract = p_army_contract
	if _army_contract != null and not _army_contract.unit_died.is_connected(_on_unit_died):
		_army_contract.unit_died.connect(_on_unit_died)
	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)


func set_touch_mode(mode: TouchMode) -> void:
	if touch_mode != mode:
		touch_mode = mode
		_is_dragging = false
		queue_redraw()
		touch_mode_changed.emit(touch_mode)


func set_additive_mode(enabled: bool) -> void:
	additive_mode = enabled


func select_all_controlled() -> void:
	if _army_contract == null:
		return
	var all_ids: PackedInt64Array = _army_contract.query_presence(Vector2(1920.0, 1080.0), 5000.0, controlled_team)
	var valid_ids: PackedInt64Array = PackedInt64Array()
	for uid: int in all_ids:
		var v: UnitView = _army_contract.get_unit(uid)
		if v != null and v.alive:
			valid_ids.append(uid)
	_set_selection(valid_ids)


func select_cluster_near(world_pos: Vector2, radius_px: float = 280.0) -> void:
	if _army_contract == null:
		return
	var center: Vector2 = world_pos
	if not _selected_ids.is_empty():
		var first_v: UnitView = _army_contract.get_unit(_selected_ids[0])
		if first_v != null and first_v.alive:
			center = first_v.position
	var nearby: PackedInt64Array = _army_contract.query_presence(center, radius_px, controlled_team)
	var cluster: PackedInt64Array = PackedInt64Array()
	for uid: int in nearby:
		var v: UnitView = _army_contract.get_unit(uid)
		if v != null and v.alive:
			cluster.append(uid)
	_set_selection(cluster)


func get_selected_ids() -> PackedInt64Array:
	return _selected_ids.duplicate()


func clear_selection() -> void:
	_set_selection(PackedInt64Array())


func issue_order_to_selection(cmd_type: GameTypes.CommandType, world_pos: Vector2 = Vector2.ZERO, target_id: int = -1) -> bool:
	if _army_contract == null or _selected_ids.is_empty():
		return false
	var cmd: GameCommand = GameCommand.new()
	cmd.command_type = cmd_type
	cmd.issuing_team = controlled_team
	cmd.recipient_ids = _selected_ids.duplicate()
	cmd.target_position = world_pos
	cmd.target_entity_id = target_id
	var ok: bool = _army_contract.submit_command(cmd)
	if ok and (cmd_type == GameTypes.CommandType.MOVE or cmd_type == GameTypes.CommandType.ATTACK):
		_tap_feedback = {
			"pos": world_pos,
			"color": Color(0.95, 0.35, 0.35) if cmd_type == GameTypes.CommandType.ATTACK else Color(0.35, 0.95, 0.45),
			"ttl": 0.45,
		}
		queue_redraw()
	return ok


func _process(delta: float) -> void:
	if not _tap_feedback.is_empty():
		_tap_feedback["ttl"] -= delta
		if _tap_feedback["ttl"] <= 0.0:
			_tap_feedback.clear()
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _army_contract == null or _session == null:
		return

	if event is InputEventScreenTouch and (event as InputEventScreenTouch).index >= 1:
		_is_dragging = false
		queue_redraw()
		return

	if event.is_action_pressed("cancel") and not event.is_echo():
		clear_selection()
		set_touch_mode(TouchMode.SMART)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("stop") and not event.is_echo():
		if issue_order_to_selection(GameTypes.CommandType.STOP):
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("select"):
		var world_pos: Vector2 = get_global_mouse_position()
		if touch_mode == TouchMode.MOVE:
			issue_order_to_selection(GameTypes.CommandType.MOVE, world_pos, -1)
			set_touch_mode(TouchMode.SMART)
			get_viewport().set_input_as_handled()
			return
		if touch_mode == TouchMode.ATTACK:
			var enemy_id: int = _find_enemy_at(world_pos)
			issue_order_to_selection(GameTypes.CommandType.ATTACK, world_pos, enemy_id)
			set_touch_mode(TouchMode.SMART)
			get_viewport().set_input_as_handled()
			return

		_is_dragging = true
		_drag_start_world = world_pos
		_drag_current_world = world_pos
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and _is_dragging:
		_drag_current_world = get_global_mouse_position()
		queue_redraw()
		return

	if event.is_action_released("select") and _is_dragging:
		_is_dragging = false
		_drag_current_world = get_global_mouse_position()
		_finalize_pointer_action(additive_mode or Input.is_action_pressed("additive_selection"))
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("context_command"):
		var world_pos: Vector2 = get_global_mouse_position()
		var enemy_id: int = _find_enemy_at(world_pos)
		if enemy_id >= 0:
			issue_order_to_selection(GameTypes.CommandType.ATTACK, world_pos, enemy_id)
		else:
			issue_order_to_selection(GameTypes.CommandType.MOVE, world_pos, -1)
		get_viewport().set_input_as_handled()


func _finalize_pointer_action(additive: bool) -> void:
	var drag_dist: float = _drag_start_world.distance_to(_drag_current_world)
	if drag_dist >= 28.0:
		# Drag box selection
		var new_ids: PackedInt64Array = _selected_ids.duplicate() if additive else PackedInt64Array()
		var rect: Rect2 = Rect2(_drag_start_world, _drag_current_world - _drag_start_world).abs()
		var center: Vector2 = rect.get_center()
		var radius: float = rect.size.length() * 0.5 + 24.0
		var candidates: PackedInt64Array = _army_contract.query_presence(center, radius, controlled_team)
		for uid: int in candidates:
			var view: UnitView = _army_contract.get_unit(uid)
			if view != null and view.alive and rect.has_point(view.position):
				if not new_ids.has(uid):
					new_ids.append(uid)
		_set_selection(new_ids)
		return

	# Single tap / click
	var friendly_id: int = _find_friendly_at(_drag_current_world)
	if friendly_id >= 0:
		var now_s: float = float(Time.get_ticks_msec()) * 0.001
		if friendly_id == _last_tap_unit_id and (now_s - _last_tap_time) <= 0.38:
			# Double-tap selects whole nearby cluster!
			_last_tap_time = -10.0
			_last_tap_unit_id = -1
			select_cluster_near(_drag_current_world, 280.0)
			return
		_last_tap_time = now_s
		_last_tap_unit_id = friendly_id
		var new_ids: PackedInt64Array = _selected_ids.duplicate() if additive else PackedInt64Array()
		if not new_ids.has(friendly_id):
			new_ids.append(friendly_id)
		_set_selection(new_ids)
		return

	# Smart tap on enemy or ground when units are already selected
	if touch_mode == TouchMode.SMART and not _selected_ids.is_empty() and _session.state == GameTypes.MatchState.PLAYING:
		var enemy_id: int = _find_enemy_at(_drag_current_world)
		if enemy_id >= 0:
			issue_order_to_selection(GameTypes.CommandType.ATTACK, _drag_current_world, enemy_id)
		else:
			issue_order_to_selection(GameTypes.CommandType.MOVE, _drag_current_world, -1)
		return

	if not additive:
		_set_selection(PackedInt64Array())


func _find_friendly_at(world_pos: Vector2) -> int:
	var nearby: PackedInt64Array = _army_contract.query_presence(world_pos, 56.0, controlled_team)
	var best_id: int = -1
	var best_d: float = INF
	for uid: int in nearby:
		var view: UnitView = _army_contract.get_unit(uid)
		if view != null and view.alive:
			var d: float = view.position.distance_squared_to(world_pos)
			if d < best_d:
				best_d = d
				best_id = uid
	return best_id


func _find_enemy_at(world_pos: Vector2) -> int:
	var enemy_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_B if controlled_team == GameTypes.TeamID.TEAM_A else GameTypes.TeamID.TEAM_A
	var candidates: PackedInt64Array = _army_contract.query_presence(world_pos, 56.0, enemy_team)
	var best_id: int = -1
	var best_d: float = INF
	for uid: int in candidates:
		var view: UnitView = _army_contract.get_unit(uid)
		if view != null and view.alive:
			var d: float = view.position.distance_squared_to(world_pos)
			if d < best_d:
				best_d = d
				best_id = uid
	return best_id


func _set_selection(ids: PackedInt64Array) -> void:
	if _army_contract is ArmyManager:
		var mgr: ArmyManager = _army_contract as ArmyManager
		for old_id: int in _selected_ids:
			var old_u: UnitEntity = mgr.get_unit_entity(old_id)
			if old_u != null:
				old_u.selected = false
		for new_id: int in ids:
			var new_u: UnitEntity = mgr.get_unit_entity(new_id)
			if new_u != null and new_u.alive:
				new_u.selected = true
	_selected_ids = ids
	selection_changed.emit(_selected_ids.duplicate())


func _on_unit_died(entity_id: int, _team: GameTypes.TeamID, _army_id: int) -> void:
	var idx: int = _selected_ids.find(entity_id)
	if idx >= 0:
		_selected_ids.remove_at(idx)
		selection_changed.emit(_selected_ids.duplicate())


func _on_session_reset() -> void:
	_is_dragging = false
	touch_mode = TouchMode.SMART
	_tap_feedback.clear()
	_set_selection(PackedInt64Array())
	queue_redraw()


func _draw() -> void:
	if _is_dragging:
		var rect: Rect2 = Rect2(_drag_start_world, _drag_current_world - _drag_start_world).abs()
		draw_rect(rect, Color(0.35, 0.9, 0.45, 0.16), true)
		draw_rect(rect, Color(0.35, 0.9, 0.45, 0.9), false, 1.5)
	if not _tap_feedback.is_empty():
		var t: float = _tap_feedback["ttl"] / 0.45
		var r: float = lerpf(28.0, 8.0, t)
		var c: Color = _tap_feedback["color"]
		draw_arc(_tap_feedback["pos"], r, 0.0, TAU, 24, Color(c.r, c.g, c.b, t), 2.2)
