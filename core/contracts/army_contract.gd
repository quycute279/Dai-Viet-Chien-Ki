@abstract
class_name ArmyContract
extends Node
## Developer A implements this boundary; do not instantiate in production.
## All queries return detached projections. All IDs are match-local.

signal unit_died(entity_id: int, team: GameTypes.TeamID, army_id: int)
signal army_composition_changed(army_id: int)


@abstract
func get_unit(entity_id: int) -> UnitView

@abstract
func get_army(army_id: int) -> ArmyView

@abstract
func get_team(entity_id: int) -> GameTypes.TeamID

@abstract
func get_living_population(team: GameTypes.TeamID) -> int

@abstract
func get_initial_population(team: GameTypes.TeamID) -> int

## World pixel radius; living unit IDs only. NONE means either faction.
@abstract
func query_presence(center: Vector2, radius_pixels: float, team: GameTypes.TeamID) -> PackedInt64Array

## Implementer validates ownership, targets, lifecycle and copies accepted payloads.
@abstract
func submit_command(command: GameCommand) -> bool

## Amount is already resolved damage, nonnegative and finite; -1 source = environmental.
@abstract
func apply_damage(entity_id: int, amount: float, source_entity_id: int = -1) -> bool

## Replace by source key. Null removes that source. Owner multiplies distinct sources.
@abstract
func set_external_modifiers(army_id: int, source: StringName, modifiers: ExternalModifiers) -> bool
