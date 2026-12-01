extends SceneTree
## CPU simulation benchmark, not rendered FPS. Run in the same engine/build as tests.


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var results: Array[Dictionary] = []
	for count: int in [10, 50, 100, 250]:
		var battle: ArmyTestBattle = ArmyTestBattle.new()
		battle.tuning.separation_strength = 0.7
		battle.tuning.formation_width = 16
		for team: GameTypes.TeamID in [GameTypes.TeamID.TEAM_A, GameTypes.TeamID.TEAM_B]:
			var center: Vector2 = Vector2(700 if team == GameTypes.TeamID.TEAM_A else 1650, 720)
			var positions: PackedVector2Array = FormationLayout.destinations(count, center, 16, 24.0)
			var ids: PackedInt64Array = PackedInt64Array()
			for index: int in count:
				ids.append(battle.spawn((index % 5) as GameTypes.UnitType, positions[index], team))
			battle.army.create_army(team, "Benchmark", ids)
		battle.start()
		for team: GameTypes.TeamID in [GameTypes.TeamID.TEAM_A, GameTypes.TeamID.TEAM_B]:
			var command: GameCommand = battle.command(battle.army.get_unit_ids(team), GameTypes.CommandType.MOVE, Vector2(1200, 660), -1, team)
			battle.army.submit_attack_move(command)
		var times: PackedFloat64Array = PackedFloat64Array()
		var total: float = 0.0
		var peak: float = 0.0
		var first_hit_tick: int = -1
		for tick: int in 1800:
			var start: int = Time.get_ticks_usec()
			battle.army.simulate(1.0 / 60.0)
			var elapsed: float = float(Time.get_ticks_usec() - start) / 1000.0
			times.append(elapsed)
			total += elapsed
			peak = maxf(peak, elapsed)
			if first_hit_tick == -1 and battle.army.get_diagnostics()[&"hits"] > 0:
				first_hit_tick = tick
		times.sort()
		var counters: Dictionary[StringName, int] = battle.army.get_diagnostics()
		var result: Dictionary = {
			"units_per_team": count, "initial_total": count * 2, "survivors": counters[&"units"],
			"ticks": 1800, "simulated_seconds": 30, "mean_ms": snappedf(total / 1800.0, 0.001),
			"p95_ms": times[1709], "max_ms": peak, "path_requests": counters[&"path_requests"],
			"target_searches": counters[&"target_searches"], "hits": counters[&"hits"],
			"first_hit_seconds": float(first_hit_tick) / 60.0 if first_hit_tick >= 0 else -1.0,
		}
		results.append(result)
		print("BENCHMARK: ", JSON.stringify(result))
		battle.dispose()
	var file: FileAccess = FileAccess.open("res://.local/army_benchmark.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(results, "\t"))
	quit()
