class_name SelectionController
extends Node2D
## Handles PC (box drag + right click) and Mobile (1-finger pan, Paint-style lasso select, double-tap move/attack).

enum TouchMode { SMART, LASSO, MOVE, ATTACK }

signal selection_changed(selected_ids: PackedInt64Array)
signal touch_mode_changed(mode: TouchMode)

@export var controlled_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A

## Finger jitter tolerance in viewport pixels before a touch becomes a map pan.
const TOUCH_SLOP_PX: float = 36.0

var touch_mode: TouchMode = TouchMode.SMART
var additive_mode: bool = false

var _session: GameSession
var _army_contract: ArmyContract
var _camera_controller: CameraController
var _audio: AudioManager
var _selected_ids: PackedInt64Array = PackedInt64Array()

# Pointer / Touch state
var _is_pointer_down: bool = false
var _is_touch_input: bool = false
var _is_box_dragging: bool = false
var _is_panning: bool = false
var _drag_start_world: Vector2 = Vector2.ZERO
var _drag_current_world: Vector2 = Vector2.ZERO
var _drag_start_screen: Vector2 = Vector2.ZERO
var _last_screen_pos: Vector2 = Vector2.ZERO
var _lasso_points: PackedVector2Array = PackedVector2Array()

# Double-tap state
var _last_tap_time: float = -10.0
var _last_tap_screen: Vector2 = Vector2.ZERO
var _tap_feedback: Dictionary = {}


func setup(p_session: GameSession, p_army_contract: ArmyContract, p_camera_controller: CameraController = null) -> void:
	_session = p_session
	_army_contract = p_army_contract
	_camera_controller = p_camera_controller
	if _army_contract != null and not _army_contract.unit_died.is_connected(_on_unit_died):
		_army_contract.unit_died.connect(_on_unit_died)
	if _session != null and not _session.session_reset.is_connected(_on_session_reset):
		_session.session_reset.connect(_on_session_reset)


func set_touch_mode(mode: TouchMode) -> void:
	if touch_mode != mode:
		touch_mode = mode
		_reset_pointer_state()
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


func get_selected_ids() -> PackedInt64Array:
	return _selected_ids.duplicate()


func set_audio_manager(p_audio: AudioManager) -> void:
	_audio = p_audio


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
		if _audio != null:
			_audio.play_sfx("order_attack" if cmd_type == GameTypes.CommandType.ATTACK else "order_move", 0.12)
		_tap_feedback = {
			"pos": world_pos,
			"is_attack": cmd_type == GameTypes.CommandType.ATTACK,
			"color": Color(0.95, 0.35, 0.35) if cmd_type == GameTypes.CommandType.ATTACK else Color(0.35, 0.95, 0.45),
			"ttl": 0.65,
		}
		queue_redraw()
	return ok


func _process(delta: float) -> void:
	if not _tap_feedback.is_empty():
		_tap_feedback["ttl"] -= delta
		if _tap_feedback["ttl"] <= 0.0:
			_tap_feedback.clear()
		queue_redraw()


## Touch is delivered as emulated mouse events (device -1). The InputMap "select" and
## "context_command" actions only match the physical mouse device, so read raw events.
func _is_left_press(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and (event as InputEventMouseButton).pressed


func _is_left_release(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not (event as InputEventMouseButton).pressed


func _is_right_press(event: InputEvent) -> bool:
	return event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT and (event as InputEventMouseButton).pressed


func _event_world_pos(event: InputEvent) -> Vector2:
	return (make_input_local(event) as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	if _army_contract == null or _session == null:
		return

	# Cancel active drag/lasso when a second finger touches down (pinch zoom)
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.index >= 1:
			_reset_pointer_state()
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

	if _is_left_press(event):
		var press_screen: Vector2 = (event as InputEventMouse).position
		var world_pos: Vector2 = _event_world_pos(event)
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

		_is_pointer_down = true
		_is_touch_input = (event.device == InputEvent.DEVICE_ID_EMULATION) or (OS.get_name() == "iOS" or OS.get_name() == "Android")
		_is_box_dragging = false
		_is_panning = false
		_drag_start_world = world_pos
		_drag_current_world = world_pos
		_drag_start_screen = press_screen
		_last_screen_pos = _drag_start_screen
		_lasso_points = PackedVector2Array([world_pos])
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and _is_pointer_down:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var cur_screen: Vector2 = mm.position
		var cur_world: Vector2 = _event_world_pos(event)
		_drag_current_world = cur_world

		if touch_mode == TouchMode.LASSO:
			if _lasso_points.is_empty() or _lasso_points[_lasso_points.size() - 1].distance_to(cur_world) >= 12.0:
				_lasso_points.append(cur_world)
			queue_redraw()
		elif _is_touch_input:
			# Mobile default: 1-finger drag pans the map
			if _drag_start_screen.distance_to(cur_screen) >= TOUCH_SLOP_PX or _is_panning:
				var pan_delta: Vector2 = cur_screen - _last_screen_pos
				if not _is_panning:
					pan_delta = cur_screen - _drag_start_screen
				_is_panning = true
				if _camera_controller != null:
					_camera_controller.pan_by_screen_delta(pan_delta)
		else:
			# PC default: left-drag draws box selection
			if _drag_start_screen.distance_to(cur_screen) >= 8.0:
				_is_box_dragging = true
			queue_redraw()

		_last_screen_pos = cur_screen
		return

	if _is_left_release(event) and _is_pointer_down:
		_drag_current_world = _event_world_pos(event)
		var cur_screen: Vector2 = (event as InputEventMouse).position
		var was_panning: bool = _is_panning
		var was_box: bool = _is_box_dragging
		var additive: bool = additive_mode or Input.is_action_pressed("additive_selection")
		_is_pointer_down = false
		_is_panning = false
		_is_box_dragging = false

		if touch_mode == TouchMode.LASSO:
			_finalize_lasso(additive)
			_lasso_points.clear()
			set_touch_mode(TouchMode.SMART)
			queue_redraw()
			get_viewport().set_input_as_handled()
			return

		if was_panning:
			queue_redraw()
			get_viewport().set_input_as_handled()
			return

		if was_box:
			_finalize_box_selection(additive)
			queue_redraw()
			get_viewport().set_input_as_handled()
			return

		# Single tap / click
		_handle_tap(_drag_current_world, cur_screen, additive)
		queue_redraw()
		get_viewport().set_input_as_handled()
		return

	if _is_right_press(event):
		var world_pos: Vector2 = _event_world_pos(event)
		var enemy_id: int = _find_enemy_at(world_pos)
		if enemy_id >= 0:
			issue_order_to_selection(GameTypes.CommandType.ATTACK, world_pos, enemy_id)
		else:
			issue_order_to_selection(GameTypes.CommandType.MOVE, world_pos, -1)
		get_viewport().set_input_as_handled()


func _handle_tap(world_pos: Vector2, screen_pos: Vector2, additive: bool) -> void:
	var now_s: float = float(Time.get_ticks_msec()) * 0.001
	var is_double_tap: bool = (now_s - _last_tap_time) <= 0.50 and _last_tap_screen.distance_to(screen_pos) <= 84.0
	_last_tap_time = now_s
	_last_tap_screen = screen_pos

	var friendly_id: int = _find_friendly_at(world_pos)

	# Double-tap on a friendly unit -> select whole nearby friendly squad!
	if is_double_tap and friendly_id >= 0:
		var cluster: PackedInt64Array = _army_contract.query_presence(world_pos, 260.0, controlled_team)
		var valid: PackedInt64Array = _selected_ids.duplicate() if additive else PackedInt64Array()
		for uid: int in cluster:
			var v: UnitView = _army_contract.get_unit(uid)
			if v != null and v.alive and not valid.has(uid):
				valid.append(uid)
		_set_selection(valid)
		_last_tap_time = -10.0
		return

	# Double-tap anywhere on ground/enemy -> Move/Attack selected units there!
	if is_double_tap and not _selected_ids.is_empty() and _session.state == GameTypes.MatchState.PLAYING:
		var enemy_id: int = _find_enemy_at(world_pos)
		if enemy_id >= 0:
			issue_order_to_selection(GameTypes.CommandType.ATTACK, world_pos, enemy_id)
		else:
			issue_order_to_selection(GameTypes.CommandType.MOVE, world_pos, -1)
		_last_tap_time = -10.0
		return

	# Single tap on friendly unit -> select it
	if friendly_id >= 0:
		var new_ids: PackedInt64Array = _selected_ids.duplicate() if additive else PackedInt64Array()
		if not new_ids.has(friendly_id):
			new_ids.append(friendly_id)
		_set_selection(new_ids)
		return

	# Single tap on enemy when units selected -> attack
	if not _selected_ids.is_empty() and _session.state == GameTypes.MatchState.PLAYING:
		var enemy_id: int = _find_enemy_at(world_pos)
		if enemy_id >= 0:
			issue_order_to_selection(GameTypes.CommandType.ATTACK, world_pos, enemy_id)
			return

	if not additive and not _is_touch_input:
		_set_selection(PackedInt64Array())


func _finalize_box_selection(additive: bool) -> void:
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


func _finalize_lasso(additive: bool) -> void:
	if _lasso_points.size() < 2:
		_handle_tap(_drag_current_world, _last_screen_pos, additive)
		return
	var min_p: Vector2 = _lasso_points[0]
	var max_p: Vector2 = _lasso_points[0]
	for p: Vector2 in _lasso_points:
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	var center: Vector2 = (min_p + max_p) * 0.5
	var radius: float = min_p.distance_to(max_p) * 0.5 + 48.0
	var candidates: PackedInt64Array = _army_contract.query_presence(center, radius, controlled_team)
	var new_ids: PackedInt64Array = _selected_ids.duplicate() if additive else PackedInt64Array()
	for uid: int in candidates:
		var view: UnitView = _army_contract.get_unit(uid)
		if view == null or not view.alive:
			continue
		var picked: bool = _lasso_points.size() >= 3 and Geometry2D.is_point_in_polygon(view.position, _lasso_points)
		if not picked:
			picked = _is_near_polyline(view.position, _lasso_points, 40.0)
		if picked and not new_ids.has(uid):
			new_ids.append(uid)
	_set_selection(new_ids)


func _is_near_polyline(pt: Vector2, pts: PackedVector2Array, max_dist: float) -> bool:
	var max_sq: float = max_dist * max_dist
	for i: int in range(pts.size() - 1):
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(pt, pts[i], pts[i + 1])
		if pt.distance_squared_to(closest) <= max_sq:
			return true
	return false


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


func _reset_pointer_state() -> void:
	_is_pointer_down = false
	_is_box_dragging = false
	_is_panning = false
	_lasso_points.clear()
	queue_redraw()


func _on_unit_died(entity_id: int, _team: GameTypes.TeamID, _army_id: int) -> void:
	var idx: int = _selected_ids.find(entity_id)
	if idx >= 0:
		_selected_ids.remove_at(idx)
		selection_changed.emit(_selected_ids.duplicate())


func _on_session_reset() -> void:
	touch_mode = TouchMode.SMART
	_tap_feedback.clear()
	_reset_pointer_state()
	_set_selection(PackedInt64Array())


func _draw() -> void:
	if _is_box_dragging:
		var rect: Rect2 = Rect2(_drag_start_world, _drag_current_world - _drag_start_world).abs()
		draw_rect(rect, Color(0.35, 0.9, 0.45, 0.16), true)
		draw_rect(rect, Color(0.35, 0.9, 0.45, 0.9), false, 1.5)
	if touch_mode == TouchMode.LASSO and _lasso_points.size() >= 2:
		if _lasso_points.size() >= 3:
			draw_colored_polygon(_lasso_points, Color(0.35, 0.95, 0.50, 0.18))
		draw_polyline(_lasso_points + PackedVector2Array([_lasso_points[0]]), Color(0.35, 1.0, 0.55, 0.95), 3.0)
	if not _tap_feedback.is_empty():
		var t: float = clampf(_tap_feedback["ttl"] / 0.65, 0.0, 1.0)
		var pos: Vector2 = _tap_feedback["pos"]
		var tex_marker: Texture2D = load("res://assets/runtime/fx/fx_move_marker_v001.png") as Texture2D
		if tex_marker != null:
			var sz: float = lerpf(42.0, 52.0, 1.0 - t)
			var mod_c: Color = Color(1.0, 0.6, 0.6, t) if bool(_tap_feedback.get("is_attack", false)) else Color(1.0, 1.0, 1.0, t)
			draw_texture_rect(tex_marker, Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), false, mod_c)
		else:
			var r: float = lerpf(32.0, 8.0, t)
			var c: Color = _tap_feedback["color"]
			draw_arc(pos, r, 0.0, TAU, 24, Color(c.r, c.g, c.b, t), 2.5)
