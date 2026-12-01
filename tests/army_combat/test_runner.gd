extends SceneTree

var _checks: int = 0
var _failures: int = 0
var _battle: ArmyTestBattle


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _new(visibility: Callable = Callable()) -> ArmyTestBattle:
	if _battle != null:
		_battle.dispose()
	_battle = ArmyTestBattle.new(visibility)
	return _battle


func _run() -> void:
	_test_units()
	_test_armies()
	_test_commands_and_selection()
	_test_movement()
	_test_combat()
	_test_advanced()
	_test_tactics_and_passage()
	_test_morale_and_interfaces()
	_test_lifecycle()
	await _test_sandbox()
	if _battle != null:
		_battle.dispose()
	print("ARMY_COMBAT: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_units() -> void:
	var b: ArmyTestBattle = _new()
	for type: GameTypes.UnitType in GameTypes.UnitType.values():
		var id: int = b.spawn(type, Vector2(200 + type * 40, 100))
		var status: UnitStatus = b.army.get_unit_status(id)
		_check(id >= 0 and status != null and status.unit.unit_type == type, "A1 spawn type %d" % type)
		_check(status.unit.team == GameTypes.TeamID.TEAM_A and status.unit.alive, "A1 owner/alive %d" % type)
		_check(status.maximum_health == b.definitions[type].max_health and status.stats.attack == b.definitions[type].attack, "A1 base definition stats %d" % type)
	_check(b.army.get_living_population(GameTypes.TeamID.TEAM_A) == 5, "A1 all types count incl supply")
	_check(b.army.get_living_population(GameTypes.TeamID.NONE) == -1 and b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == -1, "A1 unknown baseline sentinel")
	_check(b.army.get_unit(999) == null and b.army.get_team(999) == GameTypes.TeamID.NONE, "A1 missing lookup")
	_check(b.spawn(GameTypes.UnitType.INFANTRY, Vector2(-1, -1)) == -1, "A1 reject spawn outside world")
	_check(b.army.spawn_unit(b.definitions[0], GameTypes.TeamID.NONE, Vector2(100, 100)) == -1, "A1 invalid owner")
	b.start()
	_check(b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 5, "A1 freeze initial on start")
	b.army.apply_damage(0, 17.0)
	_check(b.army.get_unit(0).health == 103.0 and b.army.get_unit(1).health == 110.0, "A1 runtime health independent")
	_check(b.definitions[0].max_health == 120.0 and b.definitions[0].attack == 18.0, "A1 immutable shared definitions")
	var view: UnitView = b.army.get_unit(0)
	view.health = 0
	view.position = Vector2.ZERO
	_check(b.army.get_unit(0).health == 103.0 and b.army.get_unit(0).position != Vector2.ZERO, "A1 detached projection")
	var snapshot: UnitStatus = b.army.get_unit_status(0)
	snapshot.stats.attack = 9999
	_check(b.army.get_unit_status(0).stats.attack == 18.0, "A1 detached effective stats")
	_check(b.army.query_presence(Vector2(184, 100), 16, GameTypes.TeamID.TEAM_A) == PackedInt64Array([0]), "A1 presence inclusive boundary")
	_check(b.army.query_presence(Vector2(184, 100), 15, GameTypes.TeamID.NONE).is_empty(), "A1 presence excludes outside")
	_check(b.army.query_presence(Vector2.ZERO, INF, GameTypes.TeamID.NONE).is_empty(), "A1 invalid presence radius")
	_check(b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 5, "A1 immutable population baseline")


func _test_armies() -> void:
	var b: ArmyTestBattle = _new()
	var ids: PackedInt64Array = PackedInt64Array()
	for type: GameTypes.UnitType in GameTypes.UnitType.values():
		ids.append(b.spawn(type, Vector2(100 + type * 30, 100)))
	var enemy: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(900, 900), GameTypes.TeamID.TEAM_B)
	var army: int = b.army.create_army(GameTypes.TeamID.TEAM_A, "Vanguard", ids)
	_check(army == 0 and b.army.get_army_status(army).display_name == "Vanguard", "A4 stable army id/name")
	_check(b.army.get_army(army).composition == PackedInt32Array([1, 1, 1, 1, 1]), "A4 five-type composition")
	_check(b.army.get_army(army).daily_food_requirement == 18, "A4 daily food sum")
	_check(not b.army.add_unit_to_army(enemy, army), "A4 forbid mixed ownership")
	var split: int = b.army.split_army(army, PackedInt64Array([ids[1], ids[3]]))
	_check(split >= 0 and b.army.get_army(split).member_ids.size() == 2 and b.army.get_army(army).member_ids.size() == 3, "A4 split preserves members")
	_check(b.army.get_unit(ids[1]).army_id == split, "A4 unique membership after split")
	_check(b.army.merge_armies(army, split) and b.army.get_army(split) == null, "A4 merge/disband")
	_check(b.army.get_army(army).member_ids.size() == 5 and b.army.get_army_status(army).initial_population == 5, "A4 merge preserves count and baseline")
	var view: ArmyView = b.army.get_army(army)
	view.composition[0] = 0
	view.member_ids.clear()
	_check(b.army.get_army(army).composition[0] == 1 and b.army.get_army(army).member_ids.size() == 5, "A4 detached army arrays")
	var modifier: ExternalModifiers = ExternalModifiers.new()
	modifier.attack_multiplier = 0.7
	b.army.set_external_modifiers(army, &"food", modifier)
	split = b.army.split_army(army, PackedInt64Array([ids[0]]))
	_check(is_equal_approx(b.army.get_unit_status(ids[0]).stats.attack, 12.6), "A4 split preserves modifier policy")
	_check(b.army.merge_armies(army, split), "A4 merge equivalent policies")
	b.start()
	var events: Array[int] = []
	b.army.unit_died.connect(func(id: int, _team: int, army_id: int) -> void:
		events.append(id)
		_check(b.army.get_unit(id) == null and not b.army.get_army(army_id).member_ids.has(id), "A7 death callback sees cleaned registry/membership")
	)
	b.army.apply_damage(ids[0], 10000)
	_check(events.size() == 1 and b.army.get_army_status(army).casualties == 1, "A7 casualty exactly once")
	_check(not b.army.apply_damage(ids[0], 10000) and events.size() == 1, "A7 dead damage rejected")
	_check(b.army.get_living_population(GameTypes.TeamID.TEAM_A) == 4 and b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 5, "A7 living excludes dead initial unchanged")
	_check(b.army.get_army(army).daily_food_requirement == 16, "A4 dead food removed")
	_check(b.army.get_unit_status(ids[1]).morale == 92.0, "A8 army casualty morale loss once")
	_check(b.army.get_army_status(army).health == 590.0, "A4 combined health from living instances")
	split = b.army.split_army(army, PackedInt64Array([ids[1]]))
	_check(b.army.get_army_status(army).initial_population + b.army.get_army_status(split).initial_population == 5, "A4 split preserves historical population")
	b.army.set_army_morale_penalty(split, &"isolated", -10.0)
	_check(not b.army.merge_armies(army, split), "A4 incompatible logistics merge rejected")
	_check(b.army.despawn_unit(ids[1]) and b.army.get_army(split) == null, "A7 empty army auto disband")


func _test_commands_and_selection() -> void:
	var b: ArmyTestBattle = _new()
	var a: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	var ally: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(260, 200))
	var enemy: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(700, 200), GameTypes.TeamID.TEAM_B)
	var selection: ArmySelection = ArmySelection.new()
	selection.initialize(b.army, GameTypes.TeamID.TEAM_A)
	selection.select_units(PackedInt64Array([a, enemy, 999]))
	_check(selection.selected_ids == PackedInt64Array([a]), "A2 friendly single selection")
	selection.select_units(PackedInt64Array([ally]), true)
	_check(selection.selected_ids.size() == 2, "A2 additive selection")
	selection.select_box(Rect2(180, 180, 120, 40))
	_check(selection.selected_ids.size() == 2, "A2 box selection")
	b.army.create_army(GameTypes.TeamID.TEAM_A, "Team", PackedInt64Array([a, ally]))
	selection.select_units(PackedInt64Array([a]))
	selection.select_armies()
	_check(selection.selected_ids.size() == 2, "A2 complete army selection")
	var command: GameCommand = b.command(PackedInt64Array([a]), GameTypes.CommandType.MOVE, Vector2(600, 200))
	_check(not b.army.submit_command(command), "A2 orders forbidden in preparation")
	b.start()
	command.issuing_team = GameTypes.TeamID.TEAM_B
	_check(not b.army.submit_command(command), "A2 foreign command rejected")
	command.issuing_team = GameTypes.TeamID.TEAM_A
	command.recipient_ids = PackedInt64Array([a, enemy])
	_check(not b.army.submit_command(command) and not b.army.get_unit_status(a).moving, "A2 mixed invalid payload atomic")
	command.recipient_ids = PackedInt64Array([a, 999])
	_check(not b.army.submit_command(command), "A2 missing recipient")
	command.recipient_ids = PackedInt64Array([a, a])
	_check(not b.army.submit_command(command), "A2 duplicate recipient")
	command.recipient_ids = PackedInt64Array([a])
	_check(b.army.submit_command(command), "A2 valid move")
	command.target_position = Vector2.ZERO
	command.recipient_ids[0] = enemy
	_check(b.army.get_unit_status(a).destination == Vector2(600, 200), "A2 detached accepted payload")
	_check(not b.army.submit_command(b.command(PackedInt64Array([ally]), GameTypes.CommandType.ATTACK, Vector2.ZERO, enemy)), "A2 supply cannot explicit attack")
	_check(not b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.CAPTURE)), "A2 B-owned command rejected explicitly")
	b.army.apply_damage(a, 999)
	_check(not selection.selected_ids.has(a) and selection.selected_ids.has(ally), "A7 selection death cleanup")
	selection.clear()
	_check(selection.selected_ids.is_empty(), "A2 deselection")
	selection.free()


func _test_movement() -> void:
	for terrain_name: String in ["plains", "forest", "highlands"]:
		for type: GameTypes.UnitType in GameTypes.UnitType.values():
			var b: ArmyTestBattle = _new()
			b.world.terrain_override = load("res://data/terrain/%s.tres" % terrain_name) as TerrainDefinition
			var id: int = b.spawn(type, Vector2(100, 100))
			b.start()
			b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(900, 100)))
			b.tick(1.0)
			var expected: float = b.definitions[type].speed_meters_per_second * 16.0 * b.world.terrain_override.movement_multiplier(type)
			_check(is_equal_approx(b.army.get_unit(id).position.x - 100.0, expected), "A3 terrain speed once %s / %d" % [terrain_name, type])
	var b: ArmyTestBattle = _new()
	var id: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(300, 200)))
	b.tick(3)
	_check(b.army.get_unit(id).position.distance_to(Vector2(300, 200)) <= 2.4 and not b.army.get_unit_status(id).moving, "A3 arrival")
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(700, 200)))
	b.tick(0.5)
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.STOP))
	var stopped: Vector2 = b.army.get_unit(id).position
	b.tick(1)
	_check(b.army.get_unit(id).position == stopped, "A3 STOP cancels path")
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.RETREAT, Vector2(100, 200)))
	b.tick(1)
	_check(b.army.get_unit(id).position.x < stopped.x, "A3 retreat movement")
	b = _new()
	id = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(1000, 480))
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(1370, 480)))
	var safe: bool = true
	for index: int in 500:
		b.tick(0.05)
		if not b.world.is_navigable(b.army.get_unit(id).position, GameTypes.UnitType.INFANTRY):
			safe = false
	_check(safe and b.army.get_unit(id).position.distance_to(Vector2(1370, 480)) < 3.0, "A3 navigate around blocked cells without tunneling")
	_check(b.world.find_path_calls <= 2, "A3 no per-frame path requests")
	b = _new()
	id = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(1000, 480))
	b.world.obstacles = [Rect2(1100, 0, 72, 1440)]
	b.world.rebuild_navigation()
	b.start()
	var unreachable: Array[int] = []
	b.army.movement_finished.connect(func(entity: int, reached: bool) -> void:
		if not reached: unreachable.append(entity)
	)
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(1370, 480)))
	b.tick(2)
	_check(b.army.get_unit(id).position == Vector2(1000, 480) and unreachable == [id], "A3 unreachable path fails closed and signals")
	b.world.navigation_enabled = false
	_check(not b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(1500, 100))), "A3 missing navigation rejects order")
	b = _new()
	var ids: PackedInt64Array = PackedInt64Array()
	for index: int in 12:
		ids.append(b.spawn(GameTypes.UnitType.SUPPLY, Vector2(200, 100 + index * 25)))
	b.start()
	b.army.submit_command(b.command(ids, GameTypes.CommandType.MOVE, Vector2(700, 700)))
	var slots: Dictionary[Vector2, bool] = {}
	for member: int in ids:
		slots[b.army.get_unit_status(member).destination] = true
	_check(slots.size() == 12, "A3 distinct group formation slots")
	b.tick(0.05)
	_check(b.world.find_path_calls == b.tuning.path_requests_per_tick, "A3 path request budget")
	b.tick(0.05)
	_check(b.world.find_path_calls == 12, "A3 pending paths drain fairly")
	b.tick(20)
	var arrived: int = 0
	for member: int in ids:
		if not b.army.get_unit_status(member).moving: arrived += 1
	_check(arrived == 12, "A3 group arrives")
	b = _new()
	id = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(100, 100))
	b.start()
	for index: int in 100:
		b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(300 + index, 100)))
	_check(b.army.get_diagnostics()[&"pending_paths"] == 1, "A3 repeated retargets coalesce into one pending path")
	b.tick(0.05)
	_check(b.world.find_path_calls == 1 and b.army.get_unit_status(id).destination == Vector2(399, 100), "A3 path request uses latest destination")


func _test_combat() -> void:
	_check(is_equal_approx(CombatMath.damage(18, 16, 100), 18.0 * 100 / 116), "A5 reference damage formula")
	_check(CombatMath.damage(18, -16, 100) == 18 and CombatMath.damage(NAN, 0, 100) == 0, "A5 nonnegative finite formula")
	var b: ArmyTestBattle = _new()
	var a: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	var target: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(224, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.HOLD))
	b.tick(0.001)
	var hit: float = 18.0 * 100.0 / 105.0
	_check(is_equal_approx(b.army.get_unit(target).health, 100 - hit), "A5 exact range boundary hits")
	b.tick(0.5)
	_check(is_equal_approx(b.army.get_unit(target).health, 100 - hit), "A5 cooldown enforced")
	for index: int in 5:
		b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.ATTACK, Vector2.ZERO, target))
		b.tick(0.01)
	_check(is_equal_approx(b.army.get_unit(target).health, 100 - hit), "A5 command spam cannot reset cooldown")
	b.tick(0.46)
	_check(is_equal_approx(b.army.get_unit(target).health, 100 - 2 * hit), "A5 infantry one attack per second")
	_check(b.army.get_unit(a).health == 120, "A5 supply never attacks")
	_check(not b.army.apply_damage(a, 10, a) and not b.army.apply_damage(a, -1) and not b.army.apply_damage(a, NAN), "A5 friendly fire / invalid damage rejected")
	b = _new()
	a = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	target = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(225, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.HOLD))
	b.tick(1)
	_check(b.army.get_unit(target).health == 100 and b.army.get_unit(a).position == Vector2(200, 200), "A5 HOLD never attacks out of range or chases")
	b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.ATTACK, Vector2.ZERO, target))
	b.tick(0.4)
	_check(b.army.get_unit(target).health < 100, "A5 move into melee range")
	b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.RETREAT, Vector2(100, 200)))
	var hp: float = b.army.get_unit(target).health
	b.tick(1)
	_check(b.army.get_unit(target).health == hp, "A5 retreat interrupts attacks")
	b.army.apply_damage(target, 1000)
	_check(b.army.get_unit_status(a).target_id == -1, "A5 dead target released synchronously")
	b = _new(func(_team: int, _target: int, _from: Vector2) -> bool: return false)
	a = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	target = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(215, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.tick(1)
	_check(b.army.get_unit(target).health == 100, "A5 injected visibility filters hidden target")
	_check(not b.army.submit_command(b.command(PackedInt64Array([a]), GameTypes.CommandType.ATTACK, Vector2.ZERO, target)), "A5 cannot command hidden enemy")


func _test_advanced() -> void:
	var b: ArmyTestBattle = _new()
	var archer: int = b.spawn(GameTypes.UnitType.ARCHER, Vector2(200, 200))
	var elephant: int = b.spawn(GameTypes.UnitType.ELEPHANT, Vector2(350, 200), GameTypes.TeamID.TEAM_B)
	b.army.set_initial_ammunition(archer, 2)
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([elephant]), GameTypes.CommandType.MOVE, Vector2(350, 210), -1, GameTypes.TeamID.TEAM_B))
	b.army.submit_command(b.command(PackedInt64Array([archer]), GameTypes.CommandType.HOLD))
	b.tick(0.01)
	var damage: float = 24.0 * 100.0 / 125.0
	_check(is_equal_approx(b.army.get_unit(elephant).health, 300 - damage) and b.army.get_unit_status(archer).ammunition == 1, "A6 ranged hit and ammo consumption")
	b.tick(0.7)
	_check(is_equal_approx(b.army.get_unit(elephant).health, 300 - damage), "A6 projectile has no delayed duplicate damage")
	b.tick(0.11)
	_check(is_equal_approx(b.army.get_unit(elephant).health, 300 - 2 * damage) and b.army.get_unit_status(archer).ammunition == 0, "A6 archer ASPD cooldown 0.8s")
	b.tick(2)
	_check(is_equal_approx(b.army.get_unit(elephant).health, 300 - 2 * damage), "A6 no ammunition blocks automatic attacks")
	_check(b.army.replenish_ammunition(archer, 1000) == 30 and b.army.replenish_ammunition(archer, 1) == 0, "A6 replenishment capacity clamp")
	_check(b.army.replenish_ammunition(elephant, 2) == 0 and not b.army.set_initial_ammunition(archer, 1), "A6 ammo API type/lifecycle validation")
	b = _new()
	elephant = b.spawn(GameTypes.UnitType.ELEPHANT, Vector2(200, 200))
	var target: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(310, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([elephant]), GameTypes.CommandType.ATTACK, Vector2.ZERO, target))
	b.tick(0.1)
	_check(b.army.get_unit_status(elephant).charging, "A6 elephant charge starts on plains")
	b.tick(1.5)
	_check(b.army.get_unit(target).health < 100 and b.army.get_unit_status(target).morale < 100, "A6 charge damage and morale impact")
	b.world.terrain_override = load("res://data/terrain/forest.tres") as TerrainDefinition
	b.tick(0.01)
	_check(not b.army.get_unit_status(elephant).charging, "A6 terrain interrupts charge")
	b = _new()
	archer = b.spawn(GameTypes.UnitType.ARCHER, Vector2(200, 200))
	var mock: ArmyMockDamageable = ArmyMockDamageable.new()
	mock.position = Vector2(350, 200)
	_check(b.army.register_damageable(mock), "A5 injected building adapter registration")
	var collision: ArmyMockDamageable = ArmyMockDamageable.new()
	collision.entity_id = 10
	_check(not b.army.register_damageable(collision), "A1 reject shared entity ID block collision")
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([archer]), GameTypes.CommandType.ATTACK, Vector2.ZERO, mock.entity_id))
	b.tick(0.01)
	_check(mock.hits == 1 and is_equal_approx(mock.health, 480), "A5 building damage once through adapter")
	b.army.unregister_damageable(mock.entity_id)
	_check(b.army.get_unit_status(archer).target_id == -1, "A5 invalid building target cleanup")


func _test_tactics_and_passage() -> void:
	var b: ArmyTestBattle = _new()
	var infantry: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	var enemy: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(300, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.tick(0.2)
	_check(b.army.get_unit_status(infantry).target_id == enemy and b.army.get_unit_status(infantry).behavior == &"chasing", "A9 idle auto acquisition and chase")
	var second: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(230, 210), GameTypes.TeamID.TEAM_B)
	b.tick(0.1)
	_check(b.army.get_unit_status(infantry).target_id == enemy, "A9 retain valid target rather than thrash")
	b.army.apply_damage(enemy, 1000)
	b.tick(0.3)
	_check(b.army.get_unit_status(infantry).target_id == second, "A9 switch after target death")
	b.army.submit_command(b.command(PackedInt64Array([infantry]), GameTypes.CommandType.MOVE, Vector2(100, 100)))
	var hp: float = b.army.get_unit(second).health
	b.tick(1)
	_check(b.army.get_unit(second).health == hp and b.army.get_unit_status(infantry).target_id == -1, "A9 MOVE overrides automatic attack")
	b = _new()
	infantry = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	var building: ArmyMockDamageable = ArmyMockDamageable.new()
	building.position = Vector2(300, 200)
	b.army.register_damageable(building)
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([infantry]), GameTypes.CommandType.ATTACK, Vector2.ZERO, building.entity_id))
	b.tick(0.2)
	building.position = Vector2(1000, 200)
	b.tick(1)
	_check(b.army.get_unit_status(infantry).target_id == -1 and not b.army.get_unit_status(infantry).moving, "A9 bounded explicit chase / disengage")
	b = _new()
	var archer: int = b.spawn(GameTypes.UnitType.ARCHER, Vector2(200, 200))
	b.army.set_initial_ammunition(archer, 1)
	enemy = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(330, 200), GameTypes.TeamID.TEAM_B)
	b.start()
	b.army.submit_attack_move(b.command(PackedInt64Array([archer]), GameTypes.CommandType.MOVE, Vector2(700, 200)))
	b.tick(0.4)
	_check(b.army.get_unit_status(archer).ammunition == 0 and b.army.get_unit_status(archer).moving, "A9 empty archer resumes attack-move destination")
	b.tick(12)
	_check(b.army.get_unit(archer).position.distance_to(Vector2(700, 200)) <= 3.0, "A9 attack-move arrives without ammunition")
	b = _new()
	b.tuning.separation_strength = 0.7
	b.tuning.formation_width = 4
	var ids: PackedInt64Array = PackedInt64Array()
	for index: int in 20:
		ids.append(b.spawn((index % 5) as GameTypes.UnitType, Vector2(800 + (index / 4) * 25, 620 + (index % 4) * 26)))
	b.start()
	b.army.submit_command(b.command(ids, GameTypes.CommandType.MOVE, Vector2(1550, 660)))
	var safe: bool = true
	for index: int in 900:
		b.tick(0.05)
		for id: int in ids:
			if not b.world.is_navigable(b.army.get_unit(id).position, b.army.get_unit(id).unit_type):
				safe = false
	var arrived: int = 0
	for id: int in ids:
		if not b.army.get_unit_status(id).moving and b.army.get_unit(id).position.x > 1400:
			arrived += 1
	_check(safe and arrived == 20, "A3 mixed-speed soft avoidance traverses narrow passage without permanent deadlock")
	_check(b.world.find_path_calls < 60, "A3 narrow passage repath remains bounded")


func _test_morale_and_interfaces() -> void:
	var b: ArmyTestBattle = _new()
	var id: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(600, 720))
	var army: int = b.army.create_army(GameTypes.TeamID.TEAM_A, "Morale", PackedInt64Array([id]))
	b.start()
	b.army.change_morale(id, -41)
	_check(b.army.get_unit_status(id).morale_state == &"shaken" and is_equal_approx(b.army.get_unit_status(id).stats.attack, 18 * 0.85), "A8 shaken threshold and attack")
	b.army.change_morale(id, -20)
	_check(b.army.get_unit_status(id).morale_state == &"panicked" and is_equal_approx(b.army.get_unit_status(id).stats.speed, 56 * 0.8), "A8 panicked threshold and movement")
	b.army.change_morale(id, -20)
	_check(b.army.get_unit_status(id).morale_state == &"routed" and b.army.get_unit_status(id).behavior == &"routed", "A8 automatic routing")
	var before: Vector2 = b.army.get_unit(id).position
	b.tick(0.5)
	_check(b.army.get_unit(id).position.x < before.x, "A8 routed retreat away from enemy side")
	_check(not b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(700, 700))), "A8 routed rejects ordinary player command")
	b.army.change_morale(id, 20)
	_check(b.army.get_unit_status(id).morale_state == &"routed", "A8 rally hysteresis")
	b.army.change_morale(id, 1)
	_check(b.army.get_unit_status(id).morale_state == &"shaken", "A8 rally at 40")
	b.army.change_morale(id, 100)
	var modifier: ExternalModifiers = ExternalModifiers.new()
	modifier.attack_multiplier = 0.7
	modifier.speed_multiplier = 0.8
	_check(b.army.set_external_modifiers(army, &"food", modifier), "A8 logistics modifier")
	modifier.attack_multiplier = 0.1
	_check(is_equal_approx(b.army.get_unit_status(id).stats.attack, 12.6), "A8 external modifier copied")
	modifier.attack_multiplier = 0.7
	b.army.set_external_modifiers(army, &"food", modifier)
	_check(is_equal_approx(b.army.get_unit_status(id).stats.attack, 12.6), "A8 replace source no stacking")
	var second: ExternalModifiers = ExternalModifiers.new()
	second.attack_multiplier = 0.5
	b.army.set_external_modifiers(army, &"materiel", second)
	_check(is_equal_approx(b.army.get_unit_status(id).stats.attack, 6.3), "A8 distinct sources multiply")
	b.army.set_external_modifiers(army, &"food", null)
	b.army.set_external_modifiers(army, &"materiel", null)
	_check(b.army.get_unit_status(id).stats.attack == 18, "A8 modifier removal restores base")
	modifier.attack_multiplier = NAN
	_check(not b.army.set_external_modifiers(army, &"bad", modifier) and not b.army.set_external_modifiers(army, &"", null), "A8 invalid source/value")
	b.army.set_army_morale_penalty(army, &"camp_loss", -30)
	b.army.set_army_morale_penalty(army, &"camp_loss", -30)
	_check(b.army.get_unit_status(id).morale == 70, "A8 external morale penalty replaces source")
	b.army.change_morale(id, -10)
	b.tick(10)
	_check(b.army.get_unit_status(id).morale == 60, "A8 persistent penalty prevents free recovery")
	b.army.set_army_morale_penalty(army, &"camp_loss", 0)
	b.tick(2)
	_check(b.army.get_unit_status(id).morale > 90, "A8 configured morale recovery")
	b.army.apply_damage(id, 40)
	_check(b.army.heal_unit(id, 15) == 15 and b.army.get_unit(id).health == 95, "A7 explicit healing")
	_check(b.army.heal_unit(id, 1000) == 25 and b.army.get_unit(id).health == 120, "A7 health clamp")
	_check(b.army.heal_unit(id, -1) == 0 and b.army.heal_unit(999, 1) == 0, "A7 invalid healing")
	b.army.apply_damage(id, 40)
	b.tick(20)
	_check(b.army.get_unit(id).health == 80, "A7 no free HP regeneration")


func _test_lifecycle() -> void:
	var b: ArmyTestBattle = _new()
	var id: int = b.spawn(GameTypes.UnitType.INFANTRY, Vector2(200, 200))
	b.start()
	b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.MOVE, Vector2(800, 200)))
	b.tick(1)
	b.session.transition_to(GameTypes.MatchState.PAUSED)
	var position: Vector2 = b.army.get_unit(id).position
	b.tick(10)
	_check(b.army.get_unit(id).position == position and not b.army.apply_damage(id, 1), "A12 paused simulation/damage frozen")
	_check(not b.army.submit_command(b.command(PackedInt64Array([id]), GameTypes.CommandType.STOP)), "A12 pause command rejected")
	b.session.transition_to(GameTypes.MatchState.PLAYING)
	b.tick(1)
	_check(b.army.get_unit(id).position != position and b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 1, "A12 resume retains order and baseline")
	var recruited: int = b.spawn(GameTypes.UnitType.SUPPLY, Vector2(200, 300))
	_check(recruited > id and b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 1, "A12 recruitment API does not rewrite baseline")
	b.session.finish(GameTypes.TeamID.TEAM_A, GameTypes.MatchEndReason.KING_KILLED)
	position = b.army.get_unit(id).position
	b.tick(10)
	_check(b.army.get_unit(id).position == position, "A12 finished frozen")
	b.session.reset()
	_check(b.army.get_unit_ids().is_empty() and b.army.get_army_ids().is_empty() and b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == -1, "A12 reset clears authority")
	_check(b.army.query_presence(Vector2(200, 200), 1000, GameTypes.TeamID.NONE).is_empty(), "A12 reset clears spatial index")
	_check(b.spawn(GameTypes.UnitType.SUPPLY, Vector2(100, 100)) == 0, "A12 IDs restart only at match reset")
	b.start()
	_check(b.army.get_initial_population(GameTypes.TeamID.TEAM_A) == 1, "A12 reset baseline recaptured")


func _test_sandbox() -> void:
	# The playable prototype owns army_combat_sandbox; exercise ArmySimulation in its own lab.
	var packed: PackedScene = load("res://tests/army_combat/army_simulation_sandbox.tscn") as PackedScene
	var sandbox: Node = packed.instantiate()
	root.add_child(sandbox)
	await process_frame
	var army: ArmySimulation = sandbox.get("simulation") as ArmySimulation
	var selection: ArmySelection = sandbox.get("selection") as ArmySelection
	_check(army.get_unit_ids().size() == 20, "A12 sandbox default 10v10")
	# Same-frame buffered mouse events must retain their own positions.
	var blue: PackedInt64Array = army.get_unit_ids(GameTypes.TeamID.TEAM_A)
	var min_point: Vector2 = Vector2(INF, INF)
	var max_point: Vector2 = Vector2(-INF, -INF)
	for id: int in blue:
		var point: Vector2 = selection.get_canvas_transform() * army.get_unit(id).position
		min_point = min_point.min(point)
		max_point = max_point.max(point)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.device = InputMap.action_get_events("select")[0].device
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = min_point - Vector2(30, 30)
	selection._unhandled_input(press)
	var release: InputEventMouseButton = InputEventMouseButton.new()
	release.device = press.device
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = max_point + Vector2(30, 30)
	selection._unhandled_input(release)
	_check(selection.selected_ids.size() == 10, "A2 buffered mouse drag uses event coordinates rather than polled cursor")
	var shortcut: InputEventKey = InputEventKey.new()
	shortcut.keycode = KEY_F
	shortcut.pressed = true
	selection._unhandled_input(shortcut)
	_check(selection.targeting == &"attack_move", "A2 logical command key supports injected keyboard events")
	shortcut.keycode = KEY_G
	shortcut.physical_keycode = KEY_G
	selection.select_units(PackedInt64Array([blue[0]]))
	selection._unhandled_input(shortcut)
	_check(selection.selected_ids.size() == 10, "A2 G keyboard army expansion")
	selection.clear()
	selection.select_units(army.get_unit_ids(GameTypes.TeamID.TEAM_A))
	(sandbox.get_node("%Start") as Button).pressed.emit()
	await physics_frame
	_check((sandbox.get_node("GameSession") as GameSession).state == GameTypes.MatchState.PLAYING, "A12 sandbox starts")
	(sandbox.get_node("%Reset") as Button).pressed.emit()
	_check(army.get_unit_ids().size() == 20 and selection.selected_ids.is_empty(), "A12 reset reloads roster and clears selection")
	for count: int in [50, 100, 250]:
		sandbox.set("units_per_team", count)
		(sandbox.get_node("%Reset") as Button).pressed.emit()
		_check(army.get_living_population(GameTypes.TeamID.TEAM_A) == count and army.get_living_population(GameTypes.TeamID.TEAM_B) == count, "A12 preset %dv%d" % [count, count])
	sandbox.queue_free()
	await process_frame
