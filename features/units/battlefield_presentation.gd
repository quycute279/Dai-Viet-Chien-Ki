class_name BattlefieldPresentation
extends Node2D
## Replace this batched primitive renderer with sprites without changing the simulation.

var _army: ArmySimulation
var _selection: ArmySelection
var _statuses: Dictionary[int, UnitStatus] = {}
var _effects: Array[Dictionary] = []
var _refresh: float = 0.0
var _time: float = 0.0


func initialize(army: ArmySimulation, selection: ArmySelection) -> void:
	_army = army
	_selection = selection
	army.attack_performed.connect(_on_attack)
	army.damaged.connect(_on_damage)
	army.unit_died.connect(_on_death)
	army.command_accepted.connect(_on_command)
	army.battlefield_reset.connect(_on_reset)


func _on_reset() -> void:
	_statuses.clear()
	_effects.clear()
	_refresh = 0.0
	queue_redraw()


func _on_attack(_attacker: int, _target: int, from: Vector2, to: Vector2, ranged: bool, _damage: float) -> void:
	_effects.append({"kind": &"arrow" if ranged else &"hit", "from": from, "to": to, "age": 0.0, "life": 0.25})


func _on_damage(id: int, amount: float) -> void:
	if amount > 0.0 and _statuses.has(id):
		_effects.append({"kind": &"hurt", "from": _statuses[id].unit.position, "to": _statuses[id].unit.position, "age": 0.0, "life": 0.2})


func _on_death(id: int, _team: GameTypes.TeamID, _army_id: int) -> void:
	if _statuses.has(id):
		_effects.append({"kind": &"death", "from": _statuses[id].unit.position, "to": _statuses[id].unit.position, "age": 0.0, "life": 1.0})


func _on_command(_ids: PackedInt64Array, destination: Vector2) -> void:
	_effects.append({"kind": &"order", "from": destination, "to": destination, "age": 0.0, "life": 1.0})


func _process(delta: float) -> void:
	if _army == null:
		return
	_time += delta
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 1.0 / 30.0
		_statuses.clear()
		for id: int in _army.get_unit_ids():
			_statuses[id] = _army.get_unit_status(id)
	for index: int in range(_effects.size() - 1, -1, -1):
		_effects[index].age += delta
		if _effects[index].age >= _effects[index].life:
			_effects.remove_at(index)
	queue_redraw()


func _draw() -> void:
	for status: UnitStatus in _statuses.values():
		var point: Vector2 = status.unit.position
		var color: Color = Color("65c7dc") if status.unit.team == GameTypes.TeamID.TEAM_A else Color("eb806d")
		var selected: bool = _selection.selected_ids.has(status.unit.entity_id)
		var moving: bool = status.velocity.length_squared() > 1.0
		var bob: float = sin(_time * (12.0 if moving else 2.0) + status.unit.entity_id) * (1.4 if moving else 0.3)
		if selected:
			draw_arc(point, 13.0, 0.0, TAU, 20, Color("b5f5b6"), 1.8)
			if status.moving:
				draw_circle(status.destination, 3.0, Color(0.6, 0.95, 0.6, 0.5), false)
		point.y += bob
		draw_circle(point + Vector2(1, 3), 9.0, Color(0, 0, 0, 0.25))
		match status.unit.unit_type:
			GameTypes.UnitType.INFANTRY:
				draw_circle(point, 6.0, color)
				draw_line(point + Vector2(-3, -7), point + Vector2(-3, 7), Color("e8e8cd"), 2.0)
			GameTypes.UnitType.CAVALRY:
				draw_colored_polygon(PackedVector2Array([point + Vector2(10, 0), point + Vector2(-7, -7), point + Vector2(-7, 7)]), color)
			GameTypes.UnitType.ELEPHANT:
				draw_rect(Rect2(point - Vector2(9, 8), Vector2(18, 16)), color)
				draw_line(point + Vector2(8, 0), point + Vector2(15, 2), color.lightened(0.3), 4.0)
			GameTypes.UnitType.ARCHER:
				draw_circle(point, 5.0, color)
				draw_arc(point + Vector2(3, 0), 7.0, -PI / 2.0, PI / 2.0, 8, Color("f8d58b"), 2.0)
			GameTypes.UnitType.SUPPLY:
				draw_rect(Rect2(point - Vector2(7, 5), Vector2(14, 10)), color.darkened(0.15))
				draw_circle(point + Vector2(-4, 6), 2.5, Color("d6bd84"))
				draw_circle(point + Vector2(4, 6), 2.5, Color("d6bd84"))
		if status.charging:
			draw_arc(point, 18.0 + sin(_time * 20.0) * 2.0, -0.8, 0.8, 10, Color("ffe099"), 2.0)
		if selected or status.unit.health < status.maximum_health:
			draw_rect(Rect2(point + Vector2(-10, -17), Vector2(20, 3)), Color("273238"))
			draw_rect(Rect2(point + Vector2(-10, -17), Vector2(20.0 * status.unit.health / status.maximum_health, 3)), Color("98dba1"))
		if status.morale_state != &"stable":
			draw_circle(point + Vector2(0, -23), 3.0, Color("e56c61") if status.morale_state == &"routed" else Color("f4c96d"))
		if status.behavior == &"retreating" or status.behavior == &"routed":
			draw_line(point + Vector2(-12, 0), point + Vector2(-17, 0), Color("efc981"), 2.0)
	for effect: Dictionary in _effects:
		var alpha: float = 1.0 - float(effect.age) / float(effect.life)
		var from: Vector2 = effect.from
		var to: Vector2 = effect.to
		match effect.kind:
			&"arrow":
				var tip: Vector2 = from.lerp(to, 1.0 - alpha)
				draw_line(tip - (to - from).normalized() * 12.0, tip, Color(1, 0.9, 0.6, alpha), 2.0)
			&"order": draw_arc(to, 8.0 + 16.0 * (1.0 - alpha), 0, TAU, 20, Color(0.6, 1, 0.8, alpha), 2)
			&"death":
				draw_line(to - Vector2(7, 7), to + Vector2(7, 7), Color(0.8, 0.7, 0.6, alpha), 2)
				draw_line(to - Vector2(-7, 7), to + Vector2(-7, 7), Color(0.8, 0.7, 0.6, alpha), 2)
			&"hurt": draw_circle(to, 11.0, Color(1, 0.6, 0.5, alpha * 0.5))
			&"hit": draw_line(from, to, Color(1, 0.9, 0.6, alpha), 2.5)
