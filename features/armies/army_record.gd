class_name ArmyRecord
extends RefCounted

var army_id: int
var team: GameTypes.TeamID
var display_name: String
var members: PackedInt64Array = PackedInt64Array()
var initial_population: int = 0
var casualties: int = 0
var modifiers: Dictionary[StringName, ExternalModifiers] = {}
var morale_penalties: Dictionary[StringName, float] = {}
