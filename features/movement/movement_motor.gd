class_name MovementMotor
extends RefCounted
## Path following only. Navigation topology and obstacle data stay in WorldContract.


static func segment_clear(from: Vector2, to: Vector2, type: GameTypes.UnitType, world: WorldContract, sample_pixels: float) -> bool:
	var steps: int = maxi(1, ceili(from.distance_to(to) / maxf(sample_pixels, 0.1)))
	for index: int in range(1, steps + 1):
		if not world.is_navigable(from.lerp(to, float(index) / steps), type):
			return false
	return true


static func advance(unit: UnitRuntime, delta: float, speed: float, separation: Vector2, world: WorldContract, scale: WorldScale, tuning: ArmyCombatTuning) -> bool:
	var motion: UnitMotion = unit.motion
	var previous: Vector2 = unit.position
	motion.velocity = Vector2.ZERO
	if not motion.active or motion.needs_path or motion.path.is_empty() or speed <= 0.0:
		return false
	var budget: float = speed * delta
	var tolerance: float = scale.meters_to_pixels(tuning.arrival_meters)
	var sample: float = scale.meters_to_pixels(0.25)
	while budget > 0.0 and motion.waypoint < motion.path.size():
		var point: Vector2 = motion.path[motion.waypoint]
		var distance: float = unit.position.distance_to(point)
		if distance <= tolerance:
			motion.waypoint += 1
			continue
		var travel: float = minf(budget, distance)
		var direction: Vector2 = (point - unit.position).normalized()
		var steering: Vector2 = separation
		if motion.stalled_seconds >= tuning.yield_after_seconds or distance < tolerance * 3.0:
			steering = Vector2.ZERO
		var proposed: Vector2 = unit.position + (direction + steering).limit_length() * travel
		if not segment_clear(unit.position, proposed, unit.definition.unit_type, world, sample):
			proposed = unit.position + direction * travel
		if not segment_clear(unit.position, proposed, unit.definition.unit_type, world, sample):
			motion.stalled_seconds += delta
			return false
		var progress: float = distance - proposed.distance_to(point)
		motion.stalled_seconds = motion.stalled_seconds + delta if progress < travel * 0.15 else 0.0
		unit.position = proposed
		budget -= travel
	if delta > 0.0:
		motion.velocity = (unit.position - previous) / delta
	if motion.waypoint >= motion.path.size():
		motion.cancel()
		return true
	return false
