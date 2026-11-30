class_name ExternalModifiers
extends RefCounted
## Neutral by default. No GDD numeric combat/vision bonuses are approved yet.

var speed_multiplier: float = 1.0
var attack_multiplier: float = 1.0
var defense_multiplier: float = 1.0
var vision_multiplier: float = 1.0


func is_valid() -> bool:
	for value: float in [speed_multiplier, attack_multiplier, defense_multiplier, vision_multiplier]:
		if not is_finite(value) or value < 0.0:
			return false
	return true
