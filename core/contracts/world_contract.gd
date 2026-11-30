@abstract
class_name WorldContract
extends Node
## Developer B implements this boundary. No fake production implementation.

signal building_owner_changed(building_id: int, previous: GameTypes.TeamID, current: GameTypes.TeamID)
signal capture_progress_changed(building_id: int, claiming_team: GameTypes.TeamID, progress: float, contested: bool)
signal daily_tick(day_index: int)
signal storage_changed(storage_id: int, resource_type: GameTypes.ResourceType, amount: int)


@abstract
func get_terrain_at(position: Vector2) -> TerrainDefinition

## Neutral modifiers if terrain is known and has no approved numeric effects; null if unknown.
@abstract
func get_combat_modifiers(position: Vector2, unit_type: GameTypes.UnitType) -> ExternalModifiers

## Navigation polygon/path data belongs to B. Empty means unavailable/unreachable.
@abstract
func find_path(from: Vector2, to: Vector2, unit_type: GameTypes.UnitType) -> PackedVector2Array

@abstract
func is_navigable(position: Vector2, unit_type: GameTypes.UnitType) -> bool

@abstract
func get_building(entity_id: int) -> BuildingView

## NONE means all current owners; an empty array is a valid no-results response.
@abstract
func query_buildings(owner: GameTypes.TeamID, building_type: GameTypes.BuildingType) -> Array[BuildingView]

## IDs of the six ORIGINAL camps, irrespective of current ownership; empty if unavailable.
@abstract
func get_original_camp_ids(team: GameTypes.TeamID) -> PackedInt64Array

## B owns entity-to-storage registration, including A-owned supply carriers.
@abstract
func get_storage_id(owner_entity_id: int) -> int

## -1 means unknown storage/resource. Nonnegative values are location-specific stock.
@abstract
func get_stock(storage_id: int, resource_type: GameTypes.ResourceType) -> int

## Atomic all-or-nothing, same resource, no creation/loss; validates requesting team access.
@abstract
func transfer_resource(from_storage: int, to_storage: int, resource_type: GameTypes.ResourceType, amount: int, requesting_team: GameTypes.TeamID) -> bool
