class_name ArmySelection
extends Node2D
## Input/presentation boundary. Simulation accepts commands independently of this node.

signal selection_changed(ids: PackedInt64Array)
signal feedback(message: String)

var local_team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A
var selected_ids: PackedInt64Array = PackedInt64Array()
var targeting: StringName = &"context"
var _army: ArmySimulation
var _dragging: bool = false
var _drag_start: Vector2
var _drag_end: Vector2
var _drag_screen: Vector2
var _additive: bool = false


func initialize(army: ArmySimulation, team: GameTypes.TeamID) -> void:
	_army = army
	local_team = team
	army.unit_removed.connect(_on_removed)
	army.battlefield_reset.connect(clear)


func select_units(ids: PackedInt64Array, additive: bool = false) -> void:
	var result: PackedInt64Array = selected_ids.duplicate() if additive else PackedInt64Array()
	for id: int in ids:
		var unit: UnitView = _army.get_unit(id)
		if unit != null and unit.alive and unit.team == local_team and not result.has(id):
			result.append(id)
	selected_ids = result
	selection_changed.emit(selected_ids.duplicate())
	queue_redraw()


func select_armies() -> void:
	var result: PackedInt64Array = selected_ids.duplicate()
	for id: int in selected_ids:
		var unit: UnitView = _army.get_unit(id)
		if unit != null and unit.army_id != -1:
			var army: ArmyView = _army.get_army(unit.army_id)
			if army != null:
				result.append_array(army.member_ids)
	select_units(result)


func clear() -> void:
	selected_ids.clear()
	_dragging = false
	targeting = &"context"
	selection_changed.emit(selected_ids.duplicate())
	feedback.emit("Selection cleared")
	queue_redraw()


func arm_command(mode: StringName) -> void:
	targeting = mode
	feedback.emit("Click battlefield: %s | Esc cancels" % mode)


func issue_simple(type: GameTypes.CommandType) -> bool:
	return issue(type, Vector2.ZERO)


func issue(type: GameTypes.CommandType, point: Vector2, target_id: int = -1, attack_move: bool = false) -> bool:
	var recipients: PackedInt64Array = selected_ids.duplicate()
	if type == GameTypes.CommandType.ATTACK:
		recipients.clear()
		for id: int in selected_ids:
			var status: UnitStatus = _army.get_unit_status(id)
			if status != null and status.stats.attacks_per_second > 0.0 and status.morale_state != &"routed" and (status.unit.unit_type != GameTypes.UnitType.ARCHER or status.ammunition > 0):
				recipients.append(id)
	var command: GameCommand = GameCommand.new()
	command.issuing_team = local_team
	command.recipient_ids = recipients
	command.command_type = type
	command.target_position = point
	command.target_entity_id = target_id
	var accepted: bool = _army.submit_attack_move(command) if attack_move else _army.submit_command(command)
	feedback.emit("Order accepted" if accepted else "Order rejected: check session, selection, target or routed morale")
	return accepted


func _pick(point: Vector2, friendly_only: bool = false) -> int:
	var best: int = -1
	var distance: float = 18.0 * 18.0
	for id: int in _army.query_presence(point, 18.0, local_team if friendly_only else GameTypes.TeamID.NONE):
		var unit: UnitView = _army.get_unit(id)
		var candidate: float = unit.position.distance_squared_to(point)
		if candidate <= distance:
			distance = candidate
			best = id
	return best


func _context(point: Vector2) -> void:
	var target: int = _pick(point)
	if target == -1:
		target = _army.pick_damageable(point, 28.0, local_team)
	if targeting == &"attack" or (targeting == &"context" and target != -1 and _army.get_team(target) != local_team):
		issue(GameTypes.CommandType.ATTACK, point, target)
	elif targeting == &"retreat":
		issue(GameTypes.CommandType.RETREAT, point)
	else:
		issue(GameTypes.CommandType.MOVE, point, -1, targeting == &"attack_move")
	targeting = &"context"


func _unhandled_input(event: InputEvent) -> void:
	if _army == null:
		return
	if event.is_action_pressed("cancel"):
		if targeting != &"context":
			targeting = &"context"
			feedback.emit("Targeting cancelled")
		else:
			clear()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("stop"):
		issue_simple(GameTypes.CommandType.STOP)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode if event.keycode != 0 else event.physical_keycode:
			KEY_H: issue_simple(GameTypes.CommandType.HOLD)
			KEY_M: arm_command(&"move")
			KEY_T: arm_command(&"attack")
			KEY_F: arm_command(&"attack_move")
			KEY_R: arm_command(&"retreat")
			KEY_G: select_armies()
	elif event.is_action_pressed("context_command"):
		if event is InputEventMouseButton:
			_context(_world_point(event.position))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.is_action_pressed("select"):
		if targeting != &"context":
			_context(_world_point(event.position))
			get_viewport().set_input_as_handled()
			return
		if event.double_click:
			var id: int = _pick(_world_point(event.position), true)
			select_units(PackedInt64Array([id]), Input.is_action_pressed("additive_selection"))
			select_armies()
			_dragging = false
		else:
			_dragging = true
			_drag_start = _world_point(event.position)
			_drag_end = _drag_start
			_drag_screen = event.position
			_additive = Input.is_action_pressed("additive_selection")
		get_viewport().set_input_as_handled()
	elif event.is_action_released("select") and _dragging:
		_drag_end = _world_point((event as InputEventMouseButton).position)
		if event is InputEventMouseButton and event.position.distance_to(_drag_screen) < 6.0:
			select_units(PackedInt64Array([_pick(_drag_end, true)]), _additive)
		else:
			select_box(Rect2(_drag_start, _drag_end - _drag_start).abs(), _additive)
		_dragging = false
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_drag_end = _world_point(event.position)
		queue_redraw()


func select_box(rectangle: Rect2, additive: bool = false) -> void:
	var ids: PackedInt64Array = PackedInt64Array()
	for id: int in _army.query_presence(rectangle.get_center(), rectangle.size.length() * 0.5, local_team):
		if rectangle.has_point(_army.get_unit(id).position):
			ids.append(id)
	select_units(ids, additive)


func _process(_delta: float) -> void:
	# A release consumed by a GUI cancels the drag rather than leaving it latched.
	if _dragging and not Input.is_action_pressed("select"):
		_dragging = false
		queue_redraw()


func _world_point(screen_point: Vector2) -> Vector2:
	# Buffered press/motion/release may arrive in one frame: use each event's position,
	# not the latest global mouse position (which already points at the release).
	return get_canvas_transform().affine_inverse() * screen_point


func _on_removed(id: int) -> void:
	var index: int = selected_ids.find(id)
	if index >= 0:
		selected_ids.remove_at(index)
		selection_changed.emit(selected_ids.duplicate())


func _draw() -> void:
	if _dragging:
		var rectangle: Rect2 = Rect2(_drag_start, _drag_end - _drag_start).abs()
		draw_rect(rectangle, Color(0.3, 0.9, 0.7, 0.12))
		draw_rect(rectangle, Color(0.4, 1.0, 0.8), false, 1.5)
