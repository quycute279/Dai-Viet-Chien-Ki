class_name CameraController
extends Node
## Drives Camera2D with WASD, mouse wheel, trackpad/mobile pinch-to-zoom, and virtual pan controls.

@export var pan_speed: float = 900.0
@export var min_zoom: float = 0.60
@export var max_zoom: float = 1.6
@export var zoom_step: float = 0.1
@export var map_bounds: Rect2 = Rect2(Vector2.ZERO, TerrainMap.MAP_SIZE)

var _camera: Camera2D
var _virtual_pan: Vector2 = Vector2.ZERO
var _touch_points: Dictionary[int, Vector2] = {}
var _last_pinch_dist: float = 0.0


func setup(p_camera: Camera2D) -> void:
	_camera = p_camera
	if _camera != null:
		var z: float = clampf(0.85, _effective_min_zoom(), max_zoom)
		_camera.zoom = Vector2(z, z)
		_clamp_camera()
		var vp: Viewport = _camera.get_viewport()
		if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
			vp.size_changed.connect(_on_viewport_size_changed)


func _on_viewport_size_changed() -> void:
	if _camera == null:
		return
	var z: float = clampf(_camera.zoom.x, _effective_min_zoom(), max_zoom)
	_camera.zoom = Vector2(z, z)
	_clamp_camera()


func set_virtual_pan(dir: Vector2) -> void:
	_virtual_pan = dir


func zoom_by(delta_zoom: float) -> void:
	if _camera == null:
		return
	var z: float = clampf(_camera.zoom.x + delta_zoom, _effective_min_zoom(), max_zoom)
	_camera.zoom = Vector2(z, z)
	_clamp_camera()


func _effective_min_zoom() -> float:
	var floor_zoom: float = min_zoom
	if _camera != null:
		var vp: Viewport = _camera.get_viewport()
		if vp != null and map_bounds.size.x > 0.0 and map_bounds.size.y > 0.0:
			var vp_size: Vector2 = vp.get_visible_rect().size
			floor_zoom = maxf(floor_zoom, maxf(vp_size.x / map_bounds.size.x, vp_size.y / map_bounds.size.y))
	return minf(floor_zoom, max_zoom)


func focus_on(world_pos: Vector2) -> void:
	if _camera == null:
		return
	_camera.position = world_pos
	_clamp_camera()


func pan_by_screen_delta(screen_delta: Vector2) -> void:
	if _camera == null:
		return
	_camera.position -= screen_delta / _camera.zoom.x
	_clamp_camera()


func _process(delta: float) -> void:
	if _camera == null:
		return
	var dir: Vector2 = _virtual_pan
	if Input.is_action_pressed("camera_up"):
		dir.y -= 1.0
	if Input.is_action_pressed("camera_down"):
		dir.y += 1.0
	if Input.is_action_pressed("camera_left"):
		dir.x -= 1.0
	if Input.is_action_pressed("camera_right"):
		dir.x += 1.0
	if dir != Vector2.ZERO:
		_camera.position += dir.normalized() * (pan_speed / _camera.zoom.x) * delta
		_clamp_camera()


func _unhandled_input(event: InputEvent) -> void:
	if _camera == null:
		return
	if event.is_action_pressed("zoom_in"):
		zoom_by(zoom_step)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("zoom_out"):
		zoom_by(-zoom_step)
		get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		zoom_by((mg.factor - 1.0) * 0.5)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = st.position
		else:
			_touch_points.erase(st.index)
			_last_pinch_dist = 0.0
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_touch_points[sd.index] = sd.position
		if _touch_points.size() == 2:
			var pts: Array = _touch_points.values()
			var dist: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			if _last_pinch_dist > 0.0:
				zoom_by((dist - _last_pinch_dist) * 0.003)
			_last_pinch_dist = dist
			get_viewport().set_input_as_handled()


func _clamp_camera() -> void:
	var half_w: float = 0.0
	var half_h: float = 0.0
	var vp: Viewport = _camera.get_viewport()
	if vp != null and _camera.zoom.x > 0.0:
		var vp_size: Vector2 = vp.get_visible_rect().size
		half_w = vp_size.x * 0.5 / _camera.zoom.x
		half_h = vp_size.y * 0.5 / _camera.zoom.y
	var min_x: float = map_bounds.position.x + half_w
	var max_x: float = map_bounds.end.x - half_w
	if min_x <= max_x:
		_camera.position.x = clampf(_camera.position.x, min_x, max_x)
	else:
		_camera.position.x = map_bounds.get_center().x
	var min_y: float = map_bounds.position.y + half_h
	var max_y: float = map_bounds.end.y - half_h
	if min_y <= max_y:
		_camera.position.y = clampf(_camera.position.y, min_y, max_y)
	else:
		_camera.position.y = map_bounds.get_center().y
