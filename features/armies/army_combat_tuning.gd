class_name ArmyCombatTuning
extends Resource
## Provisional values; see docs/DESIGN_DECISIONS.md. Treat as immutable after injection.

@export var defense_scale: float = 100.0
@export var archer_ammunition: int = 30
@export var formation_width: int = 8
@export var formation_spacing_meters: float = 1.4
@export var arrival_meters: float = 0.15
@export var separation_radius_meters: float = 0.65
@export var separation_strength: float = 0.7
@export var yield_after_seconds: float = 1.0
@export var search_interval: float = 0.25
@export var repath_interval: float = 0.6
@export var repath_distance_meters: float = 1.0
@export var path_requests_per_tick: int = 8
@export var chase_leash_meters: float = 16.0
@export var chase_timeout_seconds: float = 15.0
@export var approach_range_ratio: float = 0.85
@export var cavalry_vulnerable_target_weight: float = 0.8
@export var spatial_cell_meters: float = 8.0
@export var shaken_threshold: float = 60.0
@export var panicked_threshold: float = 40.0
@export var routed_threshold: float = 20.0
@export var rally_threshold: float = 40.0
@export var shaken_attack: float = 0.85
@export var panicked_attack: float = 0.65
@export var shaken_speed: float = 0.95
@export var panicked_speed: float = 0.8
@export var routed_speed: float = 1.1
@export var casualty_morale_loss: float = 8.0
@export var morale_recovery_per_second: float = 0.5
@export var morale_recovery_delay: float = 8.0
@export var retreat_distance_meters: float = 12.0
@export var infantry_hold_defense: float = 1.1
@export var forest_archer_range: float = 0.65
@export var charge_enabled: bool = true
@export var charge_minimum_meters: float = 4.0
@export var charge_duration: float = 2.0
@export var charge_cooldown: float = 12.0
@export var charge_attack: float = 1.5
@export var charge_speed: float = 1.4
@export var charge_morale_loss: float = 6.0


func is_valid() -> bool:
	for property: Dictionary in get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value: Variant = get(property.name)
			if value is float and (not is_finite(value) or value < 0.0):
				return false
	return (
		defense_scale > 0.0 and search_interval > 0.0 and repath_interval > 0.0
		and spatial_cell_meters > 0.0 and formation_width > 0 and archer_ammunition >= 0
		and path_requests_per_tick > 0 and formation_spacing_meters > 0.0
		and shaken_threshold >= panicked_threshold and panicked_threshold >= routed_threshold
		and rally_threshold >= routed_threshold and rally_threshold <= 100.0
		and approach_range_ratio > 0.0 and approach_range_ratio <= 1.0
		and cavalry_vulnerable_target_weight > 0.0
	)
