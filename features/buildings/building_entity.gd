class_name BuildingEntity
extends Node2D
## Runtime building instance (Capital or Camp) with detailed procedural fortress/camp visuals.

const CAPTURE_RADIUS_PIXELS: float = 96.0

const TEAM_COLORS: Dictionary[GameTypes.TeamID, Color] = {
	GameTypes.TeamID.TEAM_A: Color(0.22, 0.55, 0.95, 1.0),
	GameTypes.TeamID.TEAM_B: Color(0.88, 0.28, 0.28, 1.0),
	GameTypes.TeamID.NONE: Color(0.55, 0.55, 0.55, 1.0),
}

var _tex_capital: Texture2D = load("res://assets/runtime/buildings/building_tran_capital_v001.png") as Texture2D
var _tex_camp: Texture2D = load("res://assets/runtime/buildings/building_tran_camp_v001.png") as Texture2D
var _tex_mongol_capital: Texture2D = load("res://assets/runtime/buildings/building_mongol_capital_v001.png") as Texture2D
var _tex_mongol_camp: Texture2D = load("res://assets/runtime/buildings/building_mongol_camp_v001.png") as Texture2D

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
	var is_mongol_arch: bool = original_owner == GameTypes.TeamID.TEAM_B
	if building_type == GameTypes.BuildingType.CAPITAL:
		# Capture perimeter ring
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 44, Color(color.r, color.g, color.b, 0.34), 2.0)
		var cap_tex: Texture2D = _tex_mongol_capital if (is_mongol_arch and _tex_mongol_capital != null) else _tex_capital
		if cap_tex != null:
			var cw: float = 190.0
			var ch: float = 141.0
			draw_texture_rect(cap_tex, Rect2(-cw * 0.5, -ch * 0.5 - 6.0, cw, ch), false)
		else:
			draw_rect(Rect2(Vector2(-38.0, -38.0), Vector2(76.0, 76.0)), Color(0.45, 0.44, 0.42, 1.0), true)
		# Team-colored war banner on citadel keep
		draw_line(Vector2(0.0, -48.0), Vector2(0.0, -86.0), Color(0.20, 0.14, 0.10), 2.8)
		draw_colored_polygon(
			PackedVector2Array([Vector2(1.0, -86.0), Vector2(28.0, -76.0), Vector2(1.0, -66.0)]),
			color.lightened(0.15)
		)
	else:
		draw_arc(Vector2.ZERO, CAPTURE_RADIUS_PIXELS, 0.0, TAU, 36, Color(color.r, color.g, color.b, 0.26), 1.6)
		var cmp_tex: Texture2D = _tex_mongol_camp if (is_mongol_arch and _tex_mongol_camp != null) else _tex_camp
		if cmp_tex != null:
			var bw: float = 120.0
			var bh: float = 92.0
			draw_texture_rect(cmp_tex, Rect2(-bw * 0.5, -bh * 0.5 - 4.0, bw, bh), false)
		else:
			draw_circle(Vector2.ZERO, 23.0, Color(0.38, 0.28, 0.18, 1.0))
		# Team-colored pennant above commander tent
		draw_line(Vector2(0.0, -24.0), Vector2(0.0, -56.0), Color(0.20, 0.14, 0.10), 2.2)
		draw_colored_polygon(
			PackedVector2Array([Vector2(1.0, -56.0), Vector2(21.0, -48.0), Vector2(1.0, -41.0)]),
			color.lightened(0.2)
		)

	if capture_progress > 0.0:
		var bar_w: float = 64.0
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, -96.0 if building_type == GameTypes.BuildingType.CAPITAL else -64.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, 6.0)), Color(0.1, 0.1, 0.1, 0.88), true)
		var cap_color: Color = Color(1.0, 0.78, 0.2) if contested else TEAM_COLORS.get(claiming_team, Color.WHITE)
		draw_rect(Rect2(bar_pos, Vector2(bar_w * clampf(capture_progress, 0.0, 1.0), 6.0)), cap_color, true)
