class_name ArmyPanel
extends PanelContainer
## Embeddable prototype HUD; no world resource/economy state.

var _army: ArmySimulation
var _selection: ArmySelection
var _summary: Label
var _detail: Label
var _feedback: Label
var _refresh: float = 0.0


func initialize(army: ArmySimulation, selection: ArmySelection) -> void:
	_army = army
	_selection = selection
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(360, 0)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title: Label = Label.new()
	title.text = "ARMY / COMBAT"
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	_summary = Label.new()
	column.add_child(_summary)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(320, 210)
	column.add_child(_detail)
	var orders: GridContainer = GridContainer.new()
	orders.columns = 2
	column.add_child(orders)
	_button(orders, "Move [M]", func() -> void: selection.arm_command(&"move"))
	_button(orders, "Attack [T]", func() -> void: selection.arm_command(&"attack"))
	_button(orders, "Attack Move [F]", func() -> void: selection.arm_command(&"attack_move"))
	_button(orders, "Hold [H]", func() -> void: selection.issue_simple(GameTypes.CommandType.HOLD))
	_button(orders, "Stop [X]", func() -> void: selection.issue_simple(GameTypes.CommandType.STOP))
	_button(orders, "Retreat [R]", func() -> void: selection.arm_command(&"retreat"))
	var groups: GridContainer = GridContainer.new()
	groups.columns = 2
	column.add_child(groups)
	_button(groups, "Create army", _create)
	_button(groups, "Split selected", _split)
	_button(groups, "Merge armies", _merge)
	_button(groups, "Full army [G]", selection.select_armies)
	_feedback = Label.new()
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.custom_minimum_size = Vector2(320, 60)
	column.add_child(_feedback)
	var controls: Label = Label.new()
	controls.text = "LMB / drag: select | Shift: add\nDouble click / G: entire army\nRMB: move / enemy attack\nWASD: camera | Wheel: zoom\nSpace: pause | Esc: cancel / clear\nI/C/E/A/S: infantry/cavalry/elephant/archer/supply"
	controls.add_theme_font_size_override("font_size", 14)
	column.add_child(controls)
	selection.selection_changed.connect(func(_ids: PackedInt64Array) -> void: _refresh = 0.0)
	selection.feedback.connect(func(message: String) -> void: _feedback.text = message)
	_refresh_labels()


func _button(parent: Node, text: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(154, 34)
	button.pressed.connect(action)
	parent.add_child(button)


func _process(delta: float) -> void:
	if _army == null:
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.2
		_refresh_labels()


func _refresh_labels() -> void:
	_summary.text = "Blue %d   /   Red %d   |   Selected %d" % [_army.get_living_population(GameTypes.TeamID.TEAM_A), _army.get_living_population(GameTypes.TeamID.TEAM_B), _selection.selected_ids.size()]
	if _selection.selected_ids.is_empty():
		_detail.text = "Select blue troops.\n\nPrimitive symbols show five unit types.\nGreen ring: selection\nGold dot: shaken / panic\nRed dot: routed\n\nChoose a preset and press Start."
		return
	var health: float = 0.0
	var maximum: float = 0.0
	var morale: float = 0.0
	var food: int = 0
	var ammo: int = 0
	var composition: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
	var commands: Dictionary[String, bool] = {}
	var armies: Dictionary[int, bool] = {}
	for id: int in _selection.selected_ids:
		var status: UnitStatus = _army.get_unit_status(id)
		if status == null:
			continue
		health += status.unit.health
		maximum += status.maximum_health
		morale += status.morale
		food += status.daily_food
		ammo += status.ammunition
		composition[status.unit.unit_type] += 1
		commands["Attack Move" if status.attack_move else str(GameTypes.CommandType.find_key(status.command))] = true
		if status.unit.army_id >= 0:
			armies[status.unit.army_id] = true
	_detail.text = "I %d  C %d  E %d  A %d  S %d\nHP %.0f / %.0f\nMorale %.1f / 100\nFood / day %d | Arrows %d\nOrder: %s" % [composition[0], composition[1], composition[2], composition[3], composition[4], health, maximum, morale / _selection.selected_ids.size(), food, ammo, ", ".join(commands.keys())]
	if _selection.selected_ids.size() == 1:
		var status: UnitStatus = _army.get_unit_status(_selection.selected_ids[0])
		if status != null:
			_detail.text += "\n%s #%d | %s\nATK %.1f  DEF %.1f  SPD %.1f px/s" % [status.display_name, status.unit.entity_id, status.behavior, status.stats.attack, status.stats.defense, status.stats.speed]
	if armies.size() == 1:
		var status: ArmyStatus = _army.get_army_status(armies.keys()[0])
		if status != null:
			_detail.text += "\n%s | Living %d | Initial %d\nCasualties %d | Army food/day %d" % [status.display_name, status.army.member_ids.size(), status.initial_population, status.casualties, status.army.daily_food_requirement]


func _create() -> void:
	var id: int = _army.create_army(_selection.local_team, "Selected army", _selection.selected_ids)
	_feedback.text = "Created army #%d" % id if id >= 0 else "Select friendly units to create an army"


func _split() -> void:
	if _selection.selected_ids.is_empty():
		return
	var unit: UnitView = _army.get_unit(_selection.selected_ids[0])
	var id: int = _army.split_army(unit.army_id, _selection.selected_ids)
	_feedback.text = "Split: army #%d" % id if id >= 0 else "Select a strict subset of one army, then Split"


func _merge() -> void:
	var ids: PackedInt64Array = PackedInt64Array()
	for id: int in _selection.selected_ids:
		var unit: UnitView = _army.get_unit(id)
		if unit != null and unit.army_id >= 0 and not ids.has(unit.army_id):
			ids.append(unit.army_id)
	if ids.size() < 2:
		_feedback.text = "Select units from at least two armies"
		return
	for index: int in range(1, ids.size()):
		if not _army.merge_armies(ids[0], ids[index]):
			_feedback.text = "Merge rejected: different team or logistics policies"
			return
	_feedback.text = "Armies merged"
