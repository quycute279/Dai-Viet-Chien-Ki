class_name UnitHealth
extends RefCounted

var maximum: float
var current: float


func _init(maximum_health: float = 1.0) -> void:
	maximum = maximum_health
	current = maximum


func damage(amount: float) -> void:
	current = maxf(0.0, current - amount)


func heal(amount: float) -> float:
	var previous: float = current
	current = minf(maximum, current + amount)
	return current - previous


func is_alive() -> bool:
	return current > 0.0
