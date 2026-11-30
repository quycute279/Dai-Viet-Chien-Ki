class_name MatchRules
extends Resource

@export var day_duration_seconds: float = 360.0
@export var camps_per_faction: int = 6
@export var capitals_per_faction: int = 1
## Defeat at living / initial <= threshold. Initial population must be > 0.
@export var population_defeat_ratio: float = 0.15
## Phase 0 assumption explicitly requested by the implementation brief.
@export var supply_counts_toward_defeat: bool = true


func is_valid() -> bool:
	return (
		is_finite(day_duration_seconds) and day_duration_seconds > 0.0
		and camps_per_faction > 0 and capitals_per_faction > 0
		and is_finite(population_defeat_ratio)
		and population_defeat_ratio > 0.0 and population_defeat_ratio <= 1.0
	)
