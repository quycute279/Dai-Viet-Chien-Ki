class_name BuildingEntity
extends Node2D
## Runtime building instance (Capital or Camp) with decoupled greybox visuals.

const CAPTURE_RADIUS_PIXELS: float = 96.0

const TEAM_COLORS: Dictionary[GameTypes.TeamID, Color] = {
	GameTypes.TeamID.TEAM_A: Color(0.20, 0.52, 0.92, 1.0),
	GameTypes.TeamID.TEAM_B: Color(0.85, 0.28, 0.28, 1.0),
	GameTypes.TeamID.NONE: Color(0.55, 0.55, 0.55, 1.0),
}

var entity_id: int = -1
var building_type: GameTypes.BuildingType = GameTypes.BuildingType.CAMP
var owner_team: GameTypes.TeamID = GameTypes.TeamID.NONE
var original_owner: GameTypes.TeamID = GameTypes.TeamID.NONE
var storage_id: int = -1
var definition: BuildingDefinition

var claiming_team: GameTypes.TeamID = GameTypes.TeamID.NONE
var capture_progress: float = 0.0
var contested: bool = false


func setup(
	p_entity_id: int,
	p_definition: BuildingDefinition,
	p_owner: GameTypes.TeamID,
	p_position: Vector2,
	p_storage_id: int
) -> void:
	entity_id = p_entity_id
	definition = p_definition
	building_type = p_definition.building_type
	owner_team = p_owner
	original_owner = p_owner
	position = p_position
	storage_id = p_storage_id
	claiming_team = GameTypes.TeamID.NONE
	capture_progress = 0.0
	contested = false
	queue_redraw()


func set_owner_team(new_owner: GameTypes.TeamID) -> void:
	owner_team = new_owner
	claiming_team = GameTypes.TeamID.NONE
	capture_progress = 0.0
	contested = false
	queue_redraw()


func to_view() -> BuildingView:
	var view: BuildingView = BuildingView.new()
	view.entity_id = entity_id
	view.building_type = building_type
	view.owner = owner_team
	view.original_owner = original_owner
	view.position = position
	view.storage_id = storage_id
	return view


func _draw() -> void:
	var color: Color = TEAM_COLORS.get(owner_team, Color.GRAY)
	if building_type == GameTypes.BuildingType.CAPITAL:
		var half: float = 34.0
		var rect: Rect2 = Rect2(Vector2(-half, -half), Vector2(half * 2.0, half * 2.0))
		draw_rect(rect, color, true)
		draw_rect(rect, Color(1.0, 0.85, 0.25, 1.0), false, 3.0)
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 36, Color(color.r, color.g, color.b, 0.25), 1.5)
	else:
		var half: float = 20.0
		var rect: Rect2 = Rect2(Vector2(-half, -half), Vector2(half * 2.0, half * 2.0))
		draw_rect(rect, color, true)
		draw_rect(rect, Color(0.9, 0.9, 0.9, 0.85), false, 2.0)
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.2), 1.2)

	if capture_progress > 0.0:
		var bar_w: float = 52.0
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, -44.0 if building_type == GameTypes.BuildingType.CAPITAL else -32.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, 5.0)), Color(0.1, 0.1, 0.1, 0.85), true)
		var cap_color: Color = Color(1.0, 0.75, 0.2) if contested else TEAM_COLORS.get(claiming_team, Color.WHITE)
		draw_rect(Rect2(bar_pos, Vector2(bar_w * clampf(capture_progress, 0.0, 1.0), 5.0)), cap_color, true)
