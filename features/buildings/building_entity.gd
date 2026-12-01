class_name BuildingEntity
extends Node2D
## Runtime building instance (Capital or Camp) with detailed procedural fortress/camp visuals.

const CAPTURE_RADIUS_PIXELS: float = 96.0

const TEAM_COLORS: Dictionary[GameTypes.TeamID, Color] = {
	GameTypes.TeamID.TEAM_A: Color(0.22, 0.55, 0.95, 1.0),
	GameTypes.TeamID.TEAM_B: Color(0.88, 0.28, 0.28, 1.0),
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
		# Capture perimeter ring
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.28), 1.8)
		# Drop shadow
		draw_rect(Rect2(Vector2(-34.0, -30.0), Vector2(76.0, 76.0)), Color(0.0, 0.0, 0.0, 0.35), true)
		# Outer stone citadel wall
		draw_rect(Rect2(Vector2(-38.0, -38.0), Vector2(76.0, 76.0)), Color(0.45, 0.44, 0.42, 1.0), true)
		draw_rect(Rect2(Vector2(-38.0, -38.0), Vector2(76.0, 76.0)), Color(0.95, 0.82, 0.28, 1.0), false, 3.0)
		# 4 corner watchtowers
		for corner: Vector2 in [Vector2(-38, -38), Vector2(24, -38), Vector2(-38, 24), Vector2(24, 24)]:
			draw_rect(Rect2(corner, Vector2(14.0, 14.0)), Color(0.58, 0.56, 0.52, 1.0), true)
			draw_rect(Rect2(corner, Vector2(14.0, 14.0)), color, false, 2.0)
		# Inner royal palace roof
		draw_rect(Rect2(Vector2(-22.0, -22.0), Vector2(44.0, 44.0)), color, true)
		draw_rect(Rect2(Vector2(-12.0, -12.0), Vector2(24.0, 24.0)), Color(0.96, 0.82, 0.25, 1.0), true)
		# Flagpole + pennant
		draw_line(Vector2(0, 0), Vector2(0, -36), Color(0.9, 0.85, 0.7), 2.5)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(20, -28), Vector2(0, -20)]), color.lightened(0.2))
	else:
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 32, Color(color.r, color.g, color.b, 0.22), 1.4)
		# Shadow
		draw_circle(Vector2(3.0, 4.0), 24.0, Color(0.0, 0.0, 0.0, 0.30))
		# Wooden palisade ring
		draw_circle(Vector2.ZERO, 23.0, Color(0.38, 0.28, 0.18, 1.0))
		draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 16, Color(0.22, 0.16, 0.10, 1.0), 2.5)
		# Command tent
		draw_rect(Rect2(Vector2(-13.0, -11.0), Vector2(26.0, 22.0)), color, true)
		draw_rect(Rect2(Vector2(-13.0, -11.0), Vector2(26.0, 22.0)), Color(0.95, 0.95, 0.95, 0.85), false, 1.5)
		# Flag
		draw_line(Vector2(0, -4), Vector2(0, -24), Color.WHITE, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -24), Vector2(14, -18), Vector2(0, -13)]), color.lightened(0.25))

	if capture_progress > 0.0:
		var bar_w: float = 56.0
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, -52.0 if building_type == GameTypes.BuildingType.CAPITAL else -36.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, 6.0)), Color(0.1, 0.1, 0.1, 0.88), true)
		var cap_color: Color = Color(1.0, 0.78, 0.2) if contested else TEAM_COLORS.get(claiming_team, Color.WHITE)
		draw_rect(Rect2(bar_pos, Vector2(bar_w * clampf(capture_progress, 0.0, 1.0), 6.0)), cap_color, true)
