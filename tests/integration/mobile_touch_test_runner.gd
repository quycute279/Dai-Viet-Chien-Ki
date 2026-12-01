extends SceneTree
## Injects emulated-touch (device -1) mouse events through the real viewport GUI pipeline
## into main.tscn to verify mobile selection / pan / lasso / double-tap move end to end.

var _passed: int = 0
var _failed: int = 0
var _viewport: Viewport


func _init() -> void:
	await process_frame
	await _run_all()
	print("MOBILE_TOUCH: %d checks, %d failures" % [_passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + label)
		print("FAIL: ", label)


func _world_to_screen(world_pos: Vector2) -> Vector2:
	return _viewport.get_canvas_transform() * world_pos


func _mouse_button(screen_pos: Vector2, pressed: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = screen_pos
	ev.global_position = screen_pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_viewport.push_input(ev, true)


func _mouse_move(screen_pos: Vector2, relative: Vector2) -> void:
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.position = screen_pos
	ev.global_position = screen_pos
	ev.relative = relative
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	_viewport.push_input(ev, true)


func _tap(screen_pos: Vector2, jitter: Vector2 = Vector2.ZERO) -> void:
	_mouse_button(screen_pos, true)
	await process_frame
	if jitter != Vector2.ZERO:
		_mouse_move(screen_pos + jitter, jitter)
		await process_frame
	_mouse_button(screen_pos + jitter, false)
	await process_frame


func _run_all() -> void:
	var packed: PackedScene = load("res://scenes/bootstrap/main.tscn") as PackedScene
	var main_scene: Node = packed.instantiate()
	root.add_child(main_scene)
	_viewport = main_scene.get_viewport()
	for i: int in 4:
		await process_frame

	var session: GameSession = main_scene.get_node("GameSession") as GameSession
	var match_root: MatchRoot = main_scene.get_node("SystemsRoot/MatchRoot") as MatchRoot
	var army_mgr: ArmyManager = match_root.get_node("ArmyManager") as ArmyManager
	var selection: SelectionController = main_scene.get_node("ArmyRoot/SelectionController") as SelectionController
	var camera: Camera2D = main_scene.get_node("CameraRoot/Camera2D") as Camera2D
	_check(selection != null and army_mgr != null, "nodes exist")

	session.transition_to(GameTypes.MatchState.PLAYING)
	await process_frame

	# Pick one Team A non-king unit and find its screen position.
	var target: UnitEntity = null
	for u: UnitEntity in army_mgr.get_all_living_units():
		if u.team == GameTypes.TeamID.TEAM_A and not u.is_king:
			target = u
			break
	_check(target != null, "found team A unit")
	var screen_pos: Vector2 = _world_to_screen(target.position)
	var vp_rect: Rect2 = _viewport.get_visible_rect()
	print("unit world=", target.position, " screen=", screen_pos, " viewport=", vp_rect, " zoom=", camera.zoom)
	_check(vp_rect.has_point(screen_pos), "unit is on screen")

	# 1) Clean tap selects the unit
	await _tap(screen_pos)
	_check(selection.get_selected_ids().has(target.entity_id), "clean tap selects unit")

	# 2) Selected unit deselect, then tap with finger jitter (20px) must still select
	selection.clear_selection()
	selection._last_tap_time = -10.0
	await _tap(screen_pos, Vector2(20.0, 12.0))
	var jitter_sel: PackedInt64Array = selection.get_selected_ids()
	_check(jitter_sel.size() == 1, "tap with 20px jitter still selects a unit (not a pan)")
	var picked: UnitEntity = army_mgr.get_unit_entity(jitter_sel[0]) if jitter_sel.size() == 1 else target

	# 3) Double tap on empty ground moves selected units
	var cam_before: Vector2 = camera.position
	var ground_world: Vector2 = picked.position + Vector2(260.0, -140.0)
	var ground_screen: Vector2 = _world_to_screen(ground_world)
	await _tap(ground_screen)
	await _tap(ground_screen)
	_check(picked.order_state == UnitEntity.OrderState.MOVE or picked.path.size() > 0, "double tap ground issues MOVE order")
	_check(camera.position.distance_to(cam_before) < 1.0, "taps did not pan the camera")

	# 4) A real 1-finger drag pans the camera
	var cam_start: Vector2 = camera.position
	var drag_from: Vector2 = Vector2(1500.0, 800.0)
	_mouse_button(drag_from, true)
	await process_frame
	for step: int in 6:
		_mouse_move(drag_from + Vector2(-40.0, 0.0) * float(step + 1), Vector2(-40.0, 0.0))
		await process_frame
	_mouse_button(drag_from + Vector2(-240.0, 0.0), false)
	await process_frame
	_check(camera.position.x > cam_start.x + 50.0, "1-finger drag pans camera")

	# 5) Lasso mode selects units inside a drawn loop
	selection.clear_selection()
	selection.set_touch_mode(SelectionController.TouchMode.LASSO)
	var c: Vector2 = _world_to_screen(target.position)
	var loop: Array[Vector2] = [
		c + Vector2(-90.0, -90.0), c + Vector2(90.0, -90.0),
		c + Vector2(90.0, 90.0), c + Vector2(-90.0, 90.0), c + Vector2(-90.0, -80.0),
	]
	_mouse_button(loop[0], true)
	await process_frame
	for p: Vector2 in loop:
		_mouse_move(p, Vector2(10.0, 0.0))
		await process_frame
	_mouse_button(loop[loop.size() - 1], false)
	await process_frame
	_check(selection.get_selected_ids().size() >= 1, "lasso selects units inside loop")

	main_scene.queue_free()
	await process_frame
