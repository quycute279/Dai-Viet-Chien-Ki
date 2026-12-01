class_name UnitEntity
extends Node2D
## Runtime unit instance with greybox presentation decoupled from simulation state.

enum OrderState { IDLE, MOVE, ATTACK, HOLD, RETREAT }

const TEAM_COLORS: Dictionary[GameTypes.TeamID, Color] = {
	GameTypes.TeamID.TEAM_A: Color(0.22, 0.56, 0.96, 1.0),
	GameTypes.TeamID.TEAM_B: Color(0.88, 0.30, 0.30, 1.0),
	GameTypes.TeamID.NONE: Color(0.65, 0.65, 0.65, 1.0),
}

const FOOTPRINT_RADII: Dictionary[GameTypes.UnitType, float] = {
	GameTypes.UnitType.INFANTRY: 10.0,
	GameTypes.UnitType.CAVALRY: 14.0,
	GameTypes.UnitType.ELEPHANT: 22.0,
	GameTypes.UnitType.ARCHER: 10.0,
	GameTypes.UnitType.SUPPLY: 10.0,
}

var entity_id: int = -1
var army_id: int = -1
var team: GameTypes.TeamID = GameTypes.TeamID.NONE
var definition: UnitDefinition
var is_king: bool = false

var health: float = 0.0
var max_health: float = 100.0
var morale: float = 100.0
var alive: bool = false

var order_state: OrderState = OrderState.IDLE
var target_position: Vector2 = Vector2.ZERO
var target_entity_id: int = -1
var path: PackedVector2Array = PackedVector2Array()
var path_index: int = 0
var attack_cooldown: float = 0.0
var facing: Vector2 = Vector2.RIGHT

var selected: bool = false:
	set(value):
		if selected != value:
			selected = value
			queue_redraw()


func setup(
	p_entity_id: int,
	p_army_id: int,
	p_team: GameTypes.TeamID,
	p_definition: UnitDefinition,
	p_position: Vector2,
	p_is_king: bool = false
) -> void:
	entity_id = p_entity_id
	army_id = p_army_id
	team = p_team
	definition = p_definition
	is_king = p_is_king
	position = p_position
	max_health = p_definition.max_health * (2.5 if p_is_king else 1.0)
	health = max_health
	morale = p_definition.base_morale
	alive = true
	facing = Vector2.RIGHT if team == GameTypes.TeamID.TEAM_A else Vector2.LEFT
	queue_redraw()


func get_radius() -> float:
	if is_king:
		return 18.0
	if definition == null:
		return 10.0
	return FOOTPRINT_RADII.get(definition.unit_type, 10.0)


func to_view() -> UnitView:
	var view: UnitView = UnitView.new()
	view.entity_id = entity_id
	view.army_id = army_id
	view.team = team
	view.unit_type = definition.unit_type if definition != null else GameTypes.UnitType.INFANTRY
	view.position = position
	view.health = health
	view.alive = alive
	return view


func apply_damage(amount: float) -> bool:
	if not alive or amount < 0.0 or not is_finite(amount):
		return false
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		alive = false
	queue_redraw()
	return true


func clear_orders() -> void:
	order_state = OrderState.IDLE
	target_entity_id = -1
	path = PackedVector2Array()
	path_index = 0
	queue_redraw()


func _draw() -> void:
	if not alive or definition == null:
		return
	var r: float = get_radius()
	var base_color: Color = TEAM_COLORS.get(team, Color.GRAY)
	var border_color: Color = Color(1.0, 0.85, 0.2, 1.0) if is_king else Color(0.08, 0.1, 0.12, 0.9)

	if selected:
		draw_arc(Vector2.ZERO, r + 5.0, 0.0, TAU, 28, Color(0.35, 1.0, 0.45, 0.95), 2.0)

	match definition.unit_type:
		GameTypes.UnitType.INFANTRY:
			draw_circle(Vector2.ZERO, r, base_color)
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, border_color, 2.0 if is_king else 1.5)
		GameTypes.UnitType.CAVALRY:
			var angle: float = facing.angle()
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(r * 1.25, 0).rotated(angle),
				Vector2(0, r * 0.8).rotated(angle),
				Vector2(-r, 0).rotated(angle),
				Vector2(0, -r * 0.8).rotated(angle),
			])
			draw_colored_polygon(pts, base_color)
			draw_polyline(pts + PackedVector2Array([pts[0]]), border_color, 1.5)
		GameTypes.UnitType.ELEPHANT:
			var rect: Rect2 = Rect2(Vector2(-r, -r), Vector2(r * 2.0, r * 2.0))
			draw_rect(rect, base_color, true)
			draw_rect(rect, border_color, false, 2.0)
		GameTypes.UnitType.ARCHER:
			var angle: float = facing.angle()
			var pts: PackedVector2Array = PackedVector2Array([
				Vector2(r * 1.2, 0).rotated(angle),
				Vector2(-r * 0.9, r * 0.9).rotated(angle),
				Vector2(-r * 0.9, -r * 0.9).rotated(angle),
			])
			draw_colored_polygon(pts, base_color)
			draw_polyline(pts + PackedVector2Array([pts[0]]), border_color, 1.5)
		GameTypes.UnitType.SUPPLY:
			var pts: PackedVector2Array = PackedVector2Array()
			for i: int in 6:
				var a: float = TAU * float(i) / 6.0
				pts.append(Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, base_color.lightened(0.15))
			draw_polyline(pts + PackedVector2Array([pts[0]]), border_color, 1.5)
			draw_line(Vector2(-4, 0), Vector2(4, 0), Color.WHITE, 2.0)
			draw_line(Vector2(0, -4), Vector2(0, 4), Color.WHITE, 2.0)

	if is_king:
		draw_circle(Vector2.ZERO, 4.5, Color(1.0, 0.85, 0.2, 1.0))

	if health < max_health or selected:
		var bar_w: float = maxf(20.0, r * 2.2)
		var bar_h: float = 3.5
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, -r - 9.0)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.1, 0.1, 0.1, 0.85), true)
		var ratio: float = clampf(health / max_health, 0.0, 1.0)
		var fill_color: Color = Color(0.25, 0.9, 0.35) if ratio > 0.4 else Color(0.95, 0.3, 0.25)
		draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), fill_color, true)
