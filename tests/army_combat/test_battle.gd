class_name ArmyTestBattle
extends RefCounted
## Manual deterministic ticks; never joins SceneTree physics processing.

var world: ArmySandboxWorld = ArmySandboxWorld.new()
var session: GameSession = GameSession.new()
var army: ArmySimulation = ArmySimulation.new()
var tuning: ArmyCombatTuning = ArmyCombatTuning.new()
var scale: WorldScale = preload("res://data/rules/default_world_scale.tres")
var definitions: Array[UnitDefinition] = [preload("res://data/units/infantry.tres"), preload("res://data/units/cavalry.tres"), preload("res://data/units/elephant.tres"), preload("res://data/units/archer.tres"), preload("res://data/units/supply.tres")]


func _init(visibility: Callable = Callable()) -> void:
	tuning.separation_strength = 0.0
	session.initialize(MatchRules.new())
	army.initialize(world, session, scale, tuning, 0, 1000000, visibility)


func spawn(type: GameTypes.UnitType, point: Vector2, team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A) -> int:
	return army.spawn_unit(definitions[type], team, point)


func start() -> void:
	session.transition_to(GameTypes.MatchState.PLAYING)


func command(ids: PackedInt64Array, type: GameTypes.CommandType, point: Vector2 = Vector2.ZERO, target: int = -1, team: GameTypes.TeamID = GameTypes.TeamID.TEAM_A) -> GameCommand:
	var result: GameCommand = GameCommand.new()
	result.recipient_ids = ids
	result.command_type = type
	result.issuing_team = team
	result.target_position = point
	result.target_entity_id = target
	return result


func tick(seconds: float, delta: float = 0.05) -> void:
	var remaining: float = seconds
	while remaining > 0.000001:
		var step: float = minf(delta, remaining)
		army.simulate(step)
		remaining -= step


func dispose() -> void:
	army.free()
	session.free()
	world.free()
