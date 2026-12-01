class_name CombatMath
extends RefCounted


static func damage(attack: float, defense: float, defense_scale: float) -> float:
	if not is_finite(attack) or not is_finite(defense) or not is_finite(defense_scale) or defense_scale <= 0.0:
		return 0.0
	return maxf(attack, 0.0) * defense_scale / (defense_scale + maxf(defense, 0.0))
