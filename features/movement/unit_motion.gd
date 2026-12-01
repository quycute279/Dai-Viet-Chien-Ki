class_name UnitMotion
extends RefCounted

var destination: Vector2
var path: PackedVector2Array = PackedVector2Array()
var waypoint: int = 0
var active: bool = false
var needs_path: bool = false
var repath_remaining: float = 0.0
var stalled_seconds: float = 0.0
var velocity: Vector2 = Vector2.ZERO


func retarget(point: Vector2) -> void:
	destination = point
	path.clear()
	waypoint = 0
	active = true
	needs_path = true
	stalled_seconds = 0.0
	velocity = Vector2.ZERO


func cancel() -> void:
	path.clear()
	waypoint = 0
	active = false
	needs_path = false
	velocity = Vector2.ZERO
