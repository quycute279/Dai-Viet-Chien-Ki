class_name CameraController
extends Node
## Drives Camera2D with WASD, mouse wheel, and mobile/on-screen pan & zoom controls.

@export var pan_speed: float = 900.0
@export var min_zoom: float = 0.45
@export var max_zoom: float = 1.6
@export var zoom_step: float = 0.1
@export var map_bounds: Rect2 = Rect2(Vector2.ZERO, TerrainMap.MAP_SIZE)

var _camera: Camera2D
var _virtual_pan: Vector2 = Vector2.ZERO


func setup(p_camera: Camera2D) -> void:
	_camera = p_camera
	if _camera != null:
		_camera.zoom = Vector2(0.8, 0.8)
		_clamp_camera()


func set_virtual_pan(dir: Vector2) -> void:
	_virtual_pan = dir


func zoom_by(delta_zoom: float) -> void:
	if _camera == null:
		return
	var z: float = clampf(_camera.zoom.x + delta_zoom, min_zoom, max_zoom)
	_camera.zoom = Vector2(z, z)


func focus_on(world_pos: Vector2) -> void:
	if _camera == null:
		return
	_camera.position = world_pos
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


func _clamp_camera() -> void:
	_camera.position.x = clampf(_camera.position.x, map_bounds.position.x, map_bounds.end.x)
	_camera.position.y = clampf(_camera.position.y, map_bounds.position.y, map_bounds.end.y)
