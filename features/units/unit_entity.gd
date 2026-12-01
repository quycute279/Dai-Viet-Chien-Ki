class_name UnitEntity
extends Node2D
## Runtime unit instance with detailed procedural top-down silhouettes decoupled from simulation state.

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

var _unit_textures: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/unit_tran_infantry_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/unit_tran_archer_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/unit_tran_cavalry_v001.png") as Texture2D,
	GameTypes.UnitType.ELEPHANT: load("res://assets/runtime/units/unit_tran_elephant_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/unit_tran_supply_v001.png") as Texture2D,
}
var _tex_king: Texture2D = load("res://assets/runtime/units/unit_tran_king_v001.png") as Texture2D
var _enemy_unit_textures: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/unit_mongol_infantry_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/unit_mongol_archer_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/unit_mongol_cavalry_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/unit_mongol_supply_v001.png") as Texture2D,
}
var _tex_mongol_king: Texture2D = load("res://assets/runtime/units/unit_mongol_king_v001.png") as Texture2D
var _enemy_walk_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_mongol_infantry_walk_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_mongol_archer_walk_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_mongol_cavalry_walk_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/sheet_mongol_supply_walk_v001.png") as Texture2D,
}
var _sheet_mongol_king_walk: Texture2D = load("res://assets/runtime/units/sheet_mongol_king_walk_v001.png") as Texture2D
var _walk_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_tran_infantry_walk_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_tran_archer_walk_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_tran_cavalry_walk_v001.png") as Texture2D,
	GameTypes.UnitType.ELEPHANT: load("res://assets/runtime/units/sheet_tran_elephant_walk_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/sheet_tran_supply_walk_v001.png") as Texture2D,
}
var _sheet_king_walk: Texture2D = load("res://assets/runtime/units/sheet_tran_king_walk_v001.png") as Texture2D
var _attack_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_tran_infantry_attack_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_tran_archer_attack_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_tran_cavalry_attack_v001.png") as Texture2D,
	GameTypes.UnitType.ELEPHANT: load("res://assets/runtime/units/sheet_tran_elephant_attack_v001.png") as Texture2D,
}
var _sheet_king_attack: Texture2D = load("res://assets/runtime/units/sheet_tran_king_attack_v001.png") as Texture2D
var _enemy_attack_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_mongol_infantry_attack_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_mongol_archer_attack_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_mongol_cavalry_attack_v001.png") as Texture2D,
}
var _sheet_mongol_king_attack: Texture2D = load("res://assets/runtime/units/sheet_mongol_king_attack_v001.png") as Texture2D
var _idle_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_tran_infantry_idle_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_tran_archer_idle_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_tran_cavalry_idle_v001.png") as Texture2D,
	GameTypes.UnitType.ELEPHANT: load("res://assets/runtime/units/sheet_tran_elephant_idle_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/sheet_tran_supply_idle_v001.png") as Texture2D,
}
var _sheet_king_idle: Texture2D = load("res://assets/runtime/units/sheet_tran_king_idle_v001.png") as Texture2D
var _enemy_idle_sheets: Dictionary[GameTypes.UnitType, Texture2D] = {
	GameTypes.UnitType.INFANTRY: load("res://assets/runtime/units/sheet_mongol_infantry_idle_v001.png") as Texture2D,
	GameTypes.UnitType.ARCHER: load("res://assets/runtime/units/sheet_mongol_archer_idle_v001.png") as Texture2D,
	GameTypes.UnitType.CAVALRY: load("res://assets/runtime/units/sheet_mongol_cavalry_idle_v001.png") as Texture2D,
	GameTypes.UnitType.SUPPLY: load("res://assets/runtime/units/sheet_mongol_supply_idle_v001.png") as Texture2D,
}
var _sheet_mongol_king_idle: Texture2D = load("res://assets/runtime/units/sheet_mongol_king_idle_v001.png") as Texture2D
var _fx_dust: Texture2D = load("res://assets/runtime/fx/fx_dust_puff_v001.png") as Texture2D
var _anim_time: float = 0.0
var _idle_time: float = 0.0
var _attack_anim_timer: float = 0.0
var _prev_attack_cooldown: float = 0.0
var _move_grace_timer: float = 0.0
var _last_pos: Vector2 = Vector2.ZERO
var _is_moving: bool = false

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
	_last_pos = position
	_is_moving = false
	_idle_time = float(abs(p_entity_id) % 13) * 0.27
	queue_redraw()


func _process(delta: float) -> void:
	if not alive:
		return
	var use_mongol_atk: bool = team == GameTypes.TeamID.TEAM_B and ((is_king and _sheet_mongol_king_attack != null) or (not is_king and _enemy_attack_sheets.has(definition.unit_type)))
	var attack_sheet: Texture2D = (_sheet_mongol_king_attack if is_king else _enemy_attack_sheets.get(definition.unit_type, null)) if use_mongol_atk else (_sheet_king_attack if is_king else (null if definition == null else _attack_sheets.get(definition.unit_type, null)))
	if attack_cooldown > _prev_attack_cooldown + 0.05 and attack_sheet != null:
		_attack_anim_timer = 0.40
	_prev_attack_cooldown = attack_cooldown
	var attack_redraw: bool = false
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		attack_redraw = true

	var moved_now: bool = position.distance_squared_to(_last_pos) > 0.04 or order_state == OrderState.MOVE or order_state == OrderState.RETREAT
	_last_pos = position
	if moved_now:
		_move_grace_timer = 0.15
	elif _move_grace_timer > 0.0:
		_move_grace_timer = maxf(0.0, _move_grace_timer - delta)
	var moved: bool = _move_grace_timer > 0.0
	var has_walk: bool = false
	if definition != null:
		if team == GameTypes.TeamID.TEAM_B and ((is_king and _tex_mongol_king != null) or (not is_king and _enemy_unit_textures.has(definition.unit_type))):
			has_walk = (_sheet_mongol_king_walk != null) if is_king else (_enemy_walk_sheets.has(definition.unit_type) and _enemy_walk_sheets[definition.unit_type] != null)
		else:
			has_walk = (is_king and _sheet_king_walk != null) or (not is_king and _walk_sheets.has(definition.unit_type) and _walk_sheets[definition.unit_type] != null)
	if moved and has_walk:
		_is_moving = true
		_anim_time += delta
		queue_redraw()
	elif _is_moving:
		_is_moving = false
		_anim_time = 0.0
		queue_redraw()
	elif _attack_anim_timer <= 0.0:
		var has_idle: bool = false
		if definition != null:
			if team == GameTypes.TeamID.TEAM_B and ((is_king and _tex_mongol_king != null) or (not is_king and _enemy_unit_textures.has(definition.unit_type))):
				has_idle = (_sheet_mongol_king_idle != null) if is_king else (_enemy_idle_sheets.has(definition.unit_type) and _enemy_idle_sheets[definition.unit_type] != null)
			else:
				has_idle = (_sheet_king_idle != null) if is_king else (_idle_sheets.has(definition.unit_type) and _idle_sheets[definition.unit_type] != null)
		if has_idle:
			_idle_time += delta
			queue_redraw()
		elif attack_redraw:
			queue_redraw()
	elif attack_redraw:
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

	# Selection halo (3/4 perspective ground ellipse)
	if selected:
		draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, r + 9.0, 0.0, TAU, 32, Color(0.35, 1.0, 0.45, 0.95), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Team allegiance ground ring + soft elliptical shadow under feet
	draw_set_transform(Vector2(0.0, 3.0), 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2(1.5, 2.0), r + 3.0, Color(0.0, 0.0, 0.0, 0.34))
	draw_arc(Vector2.ZERO, r + 4.0, 0.0, TAU, 28, Color(base_color.r, base_color.g, base_color.b, 0.90), 2.8)
	if is_king:
		draw_arc(Vector2.ZERO, r + 6.5, 0.0, TAU, 28, Color(1.0, 0.85, 0.2, 0.92), 2.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var use_mongol: bool = team == GameTypes.TeamID.TEAM_B and ((is_king and _tex_mongol_king != null) or (not is_king and _enemy_unit_textures.has(definition.unit_type)))
	var tex: Texture2D = (_tex_mongol_king if is_king else _enemy_unit_textures.get(definition.unit_type, null)) if use_mongol else (_tex_king if is_king else _unit_textures.get(definition.unit_type, null))
	if tex != null:
		var sprite_size: float = 54.0
		if is_king:
			sprite_size = 66.0
		elif definition.unit_type == GameTypes.UnitType.CAVALRY:
			sprite_size = 66.0
		elif definition.unit_type == GameTypes.UnitType.ELEPHANT:
			sprite_size = 96.0
		elif definition.unit_type == GameTypes.UnitType.SUPPLY:
			sprite_size = 58.0
		var flip: bool = facing.x < -0.05
		var top_y: float = -sprite_size + 5.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		var walk_sheet: Texture2D = (_sheet_mongol_king_walk if is_king else _enemy_walk_sheets.get(definition.unit_type, null)) if use_mongol else (_sheet_king_walk if is_king else _walk_sheets.get(definition.unit_type, null))
		var attack_sheet: Texture2D = (_sheet_mongol_king_attack if is_king else _enemy_attack_sheets.get(definition.unit_type, null)) if use_mongol else (_sheet_king_attack if is_king else _attack_sheets.get(definition.unit_type, null))
		var idle_sheet: Texture2D = (_sheet_mongol_king_idle if is_king else _enemy_idle_sheets.get(definition.unit_type, null)) if use_mongol else (_sheet_king_idle if is_king else _idle_sheets.get(definition.unit_type, null))
		if _attack_anim_timer > 0.0 and attack_sheet != null:
			var atk_cell: float = 192.0 if (not is_king and definition.unit_type == GameTypes.UnitType.ELEPHANT) else 128.0
			var atk_idx: int = clampi(int(floorf((0.40 - _attack_anim_timer) * 10.0)), 0, 3)
			draw_texture_rect_region(
				attack_sheet,
				Rect2(-sprite_size * 0.5, top_y, sprite_size, sprite_size),
				Rect2(float(atk_idx) * atk_cell, 0.0, atk_cell, atk_cell)
			)
		elif _is_moving and walk_sheet != null:
			if _fx_dust != null and not is_king and (definition.unit_type == GameTypes.UnitType.CAVALRY or definition.unit_type == GameTypes.UnitType.ELEPHANT):
				var dust_idx: int = int(floorf(_anim_time * 8.0)) % 4
				var dust_sz: float = 38.0 if definition.unit_type == GameTypes.UnitType.ELEPHANT else 28.0
				draw_texture_rect_region(
					_fx_dust,
					Rect2(-sprite_size * 0.45, 5.0 - dust_sz, dust_sz, dust_sz),
					Rect2(float(dust_idx) * 64.0, 0.0, 64.0, 64.0),
					Color(1.0, 1.0, 1.0, 0.55)
				)
			var cell_px: float = 192.0 if (not is_king and definition.unit_type == GameTypes.UnitType.ELEPHANT) else 128.0
			var fps: float = 10.0 if (not is_king and definition.unit_type == GameTypes.UnitType.CAVALRY) else (6.0 if (not is_king and definition.unit_type == GameTypes.UnitType.ELEPHANT) else 7.0)
			var frame_idx: int = int(floorf(_anim_time * fps)) % 4
			draw_texture_rect_region(
				walk_sheet,
				Rect2(-sprite_size * 0.5, top_y, sprite_size, sprite_size),
				Rect2(float(frame_idx) * cell_px, 0.0, cell_px, cell_px)
			)
		elif idle_sheet != null:
			var idle_cell: float = 192.0 if (not is_king and definition.unit_type == GameTypes.UnitType.ELEPHANT) else 128.0
			var idle_idx: int = int(floorf(_idle_time * 4.0)) % 4
			draw_texture_rect_region(
				idle_sheet,
				Rect2(-sprite_size * 0.5, top_y, sprite_size, sprite_size),
				Rect2(float(idle_idx) * idle_cell, 0.0, idle_cell, idle_cell)
			)
		else:
			draw_texture_rect(tex, Rect2(-sprite_size * 0.5, top_y, sprite_size, sprite_size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_circle(Vector2.ZERO, r, base_color)

	if health < max_health or selected:
		var bar_w: float = maxf(26.0, r * 2.4)
		var bar_h: float = 3.8
		var bar_y: float = -62.0 if is_king else (-88.0 if definition.unit_type == GameTypes.UnitType.ELEPHANT else -52.0)
		var bar_pos: Vector2 = Vector2(-bar_w * 0.5, bar_y)
		draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.1, 0.1, 0.1, 0.88), true)
		var ratio: float = clampf(health / max_health, 0.0, 1.0)
		var fill_color: Color = Color(0.25, 0.9, 0.35) if ratio > 0.4 else Color(0.95, 0.3, 0.25)
		draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, bar_h)), fill_color, true)
