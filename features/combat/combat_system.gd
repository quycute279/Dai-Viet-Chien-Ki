class_name CombatSystem
extends Node2D
## Handles target acquisition, cooldown-based attacks, GDD damage formula, and tracer visuals.

var _session: GameSession
var _army_manager: ArmyManager
var _world: WorldContract
var _world_scale: WorldScale
var _audio: AudioManager
var _tracers: Array[Dictionary] = []

var _tex_arrow: Texture2D = load("res://assets/runtime/fx/fx_arrow_projectile_v001.png") as Texture2D
var _tex_slash: Texture2D = load("res://assets/runtime/fx/fx_melee_slash_v001.png") as Texture2D
var _tex_hit_spark: Texture2D = load("res://assets/runtime/fx/fx_hit_spark_v001.png") as Texture2D
var _tex_death_smoke: Texture2D = load("res://assets/runtime/fx/fx_death_smoke_v001.png") as Texture2D


func setup(
	p_session: GameSession,
	p_army_manager: ArmyManager,
	p_world: WorldContract,
	p_world_scale: WorldScale
) -> void:
	z_index = 20
	_session = p_session
	_army_manager = p_army_manager
	_world = p_world
	_world_scale = p_world_scale


func set_world_contract(p_world: WorldContract) -> void:
	_world = p_world


func set_audio_manager(p_audio: AudioManager) -> void:
	_audio = p_audio


func _physics_process(delta: float) -> void:
	_update_tracers(delta)
	if _session == null or _army_manager == null or _world_scale == null:
		return
	if _session.state != GameTypes.MatchState.PLAYING:
		return

	var units: Array[UnitEntity] = _army_manager.get_all_living_units()
	for attacker: UnitEntity in units:
		if not attacker.alive or attacker.definition == null:
			continue
		attacker.attack_cooldown = maxf(0.0, attacker.attack_cooldown - delta)
		if not attacker.definition.can_attack or attacker.definition.attacks_per_second <= 0.0:
			continue
		if attacker.order_state == UnitEntity.OrderState.RETREAT:
			continue
		if attacker.attack_cooldown > 0.0:
			continue

		var target: UnitEntity = _acquire_target(attacker, units)
		if target == null:
			continue
		_perform_attack(attacker, target)


func _acquire_target(attacker: UnitEntity, all_units: Array[UnitEntity]) -> UnitEntity:
	var range_px: float = _world_scale.meters_to_pixels(attacker.definition.attack_range_meters) + attacker.get_radius()
	# Prefer explicit target if alive and in range.
	if attacker.target_entity_id >= 0:
		var explicit: UnitEntity = _army_manager.get_unit_entity(attacker.target_entity_id)
		if explicit != null and explicit.alive and explicit.team != attacker.team:
			if attacker.position.distance_to(explicit.position) <= range_px + explicit.get_radius():
				return explicit

	# Do not interrupt pure MOVE orders unless idle, holding, or attacking.
	if attacker.order_state == UnitEntity.OrderState.MOVE:
		return null

	var best: UnitEntity = null
	var best_dist_sq: float = INF
	for candidate: UnitEntity in all_units:
		if not candidate.alive or candidate.team == attacker.team:
			continue
		var max_d: float = range_px + candidate.get_radius()
		var d_sq: float = attacker.position.distance_squared_to(candidate.position)
		if d_sq <= max_d * max_d and d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = candidate
	return best


func _perform_attack(attacker: UnitEntity, target: UnitEntity) -> void:
	var attacker_mods: ExternalModifiers = _army_manager.get_combined_modifiers(attacker.army_id)
	var target_mods: ExternalModifiers = _army_manager.get_combined_modifiers(target.army_id)
	var atk_world_mult: float = 1.0
	var def_world_mult: float = 1.0
	if _world != null:
		var a_mod: ExternalModifiers = _world.get_combat_modifiers(attacker.position, attacker.definition.unit_type)
		if a_mod != null:
			atk_world_mult = a_mod.attack_multiplier
		var d_mod: ExternalModifiers = _world.get_combat_modifiers(target.position, target.definition.unit_type)
		if d_mod != null:
			def_world_mult = d_mod.defense_multiplier

	var eff_atk: float = attacker.definition.attack * attacker_mods.attack_multiplier * atk_world_mult
	var eff_def: float = target.definition.defense * target_mods.defense_multiplier * def_world_mult
	# GDD proposed formula: ATK * 100 / (100 + DEF)
	var damage: float = maxf(0.0, eff_atk * 100.0 / (100.0 + maxf(0.0, eff_def)))

	var dir: Vector2 = target.position - attacker.position
	if dir.length_squared() > 0.001:
		attacker.facing = dir.normalized()
	attacker.attack_cooldown = 1.0 / attacker.definition.attacks_per_second
	_army_manager.apply_damage(target.entity_id, damage, attacker.entity_id)

	var is_ranged: bool = attacker.definition.unit_type == GameTypes.UnitType.ARCHER
	if _audio != null:
		_audio.play_sfx("bow_shoot" if is_ranged else "melee_hit", 0.08)
		if not target.alive:
			_audio.play_sfx("unit_death", 0.12)
	var ttl_val: float = 0.24 if is_ranged else 0.26
	_tracers.append({
		"kind": "tracer",
		"from": attacker.position,
		"to": target.position,
		"is_ranged": is_ranged,
		"color": Color(1.0, 0.9, 0.4, 0.9) if is_ranged else Color(1.0, 0.55, 0.3, 0.85),
		"ttl": ttl_val,
		"max_ttl": ttl_val,
	})
	_tracers.append({
		"kind": "hit_spark",
		"from": target.position,
		"to": target.position,
		"ttl": 0.28,
		"max_ttl": 0.28,
	})
	if not target.alive:
		_tracers.append({
			"kind": "death_smoke",
			"from": target.position,
			"to": target.position,
			"ttl": 0.45,
			"max_ttl": 0.45,
		})


func _update_tracers(delta: float) -> void:
	var changed: bool = not _tracers.is_empty()
	for i: int in range(_tracers.size() - 1, -1, -1):
		_tracers[i]["ttl"] -= delta
		if _tracers[i]["ttl"] <= 0.0:
			_tracers.remove_at(i)
	if changed:
		queue_redraw()


func _draw() -> void:
	for t: Dictionary in _tracers:
		var kind: String = String(t.get("kind", "tracer"))
		var from_p: Vector2 = t["from"]
		var to_p: Vector2 = t["to"]
		var max_ttl: float = float(t.get("max_ttl", 0.16))
		var ttl: float = float(t["ttl"])
		var progress: float = clampf(1.0 - ttl / maxf(0.001, max_ttl), 0.0, 1.0)
		var alpha: float = clampf(ttl / maxf(0.001, max_ttl * 0.5), 0.0, 1.0)
		if kind == "hit_spark" and _tex_hit_spark != null:
			var f_idx: int = clampi(int(floorf(progress * 4.0)), 0, 3)
			draw_texture_rect_region(
				_tex_hit_spark,
				Rect2(to_p + Vector2(-20.0, -40.0), Vector2(40.0, 40.0)),
				Rect2(float(f_idx) * 64.0, 0.0, 64.0, 64.0),
				Color(1.0, 1.0, 1.0, alpha)
			)
			continue
		if kind == "death_smoke" and _tex_death_smoke != null:
			var d_idx: int = clampi(int(floorf(progress * 4.0)), 0, 3)
			draw_texture_rect_region(
				_tex_death_smoke,
				Rect2(to_p + Vector2(-28.0, -56.0), Vector2(56.0, 56.0)),
				Rect2(float(d_idx) * 64.0, 0.0, 64.0, 64.0),
				Color(1.0, 1.0, 1.0, alpha)
			)
			continue
		var angle: float = (to_p - from_p).angle()
		if bool(t.get("is_ranged", false)) and _tex_arrow != null:
			var pos: Vector2 = from_p.lerp(to_p, progress) + Vector2(0.0, -18.0)
			draw_set_transform(pos, angle, Vector2.ONE)
			draw_texture_rect(_tex_arrow, Rect2(-22.0, -22.0, 44.0, 44.0), false, Color(1.0, 1.0, 1.0, alpha))
		elif not bool(t.get("is_ranged", false)) and _tex_slash != null:
			var hit_p: Vector2 = from_p.lerp(to_p, 0.72) + Vector2(0.0, -20.0)
			var sc: float = lerpf(0.85, 1.20, progress)
			draw_set_transform(hit_p, angle, Vector2(sc, sc))
			draw_texture_rect(_tex_slash, Rect2(-32.0, -32.0, 64.0, 64.0), false, Color(1.0, 1.0, 1.0, alpha))
		else:
			draw_line(from_p, to_p, t["color"], 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
