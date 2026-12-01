class_name UnitMorale
extends RefCounted
## Persistent penalties replace by source; event losses change the base value once.

var maximum: float = 100.0
var value: float = 100.0
var routed: bool = false
var penalties: Dictionary[StringName, float] = {}


func current() -> float:
	var result: float = value
	for penalty: float in penalties.values():
		result += penalty
	return clampf(result, 0.0, maximum)


func change(amount: float) -> void:
	value = clampf(value + amount, 0.0, maximum)


func state(tuning: ArmyCombatTuning) -> StringName:
	var morale: float = current()
	if routed or morale < tuning.routed_threshold:
		return &"routed"
	if morale < tuning.panicked_threshold:
		return &"panicked"
	if morale < tuning.shaken_threshold:
		return &"shaken"
	return &"stable"


func attack_multiplier(tuning: ArmyCombatTuning) -> float:
	match state(tuning):
		&"routed": return 0.0
		&"panicked": return tuning.panicked_attack
		&"shaken": return tuning.shaken_attack
	return 1.0


func speed_multiplier(tuning: ArmyCombatTuning) -> float:
	match state(tuning):
		&"routed": return tuning.routed_speed
		&"panicked": return tuning.panicked_speed
		&"shaken": return tuning.shaken_speed
	return 1.0


func recover(delta: float, tuning: ArmyCombatTuning) -> void:
	for penalty: float in penalties.values():
		if penalty < 0.0:
			return
	change(tuning.morale_recovery_per_second * delta)
